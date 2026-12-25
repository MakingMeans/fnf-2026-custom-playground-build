"""Busca sonidos que cierran el juego: los .ogg que, al descodificarlos, dan mas muestras de las que dice su cabecera.

    python tools/check_sounds.py                 -> todos los de assets/
    python tools/check_sounds.py carpeta|archivo ...
    python tools/check_sounds.py --fix [...]     -> ademas les corrige lo que dicen que duran, sin tocar el sonido (copia en .claude/sonidos-antes/)

lime (8.1.2) reserva la memoria con `ov_pcm_total` y luego lee hasta que se acaba: si salen mas, escribe fuera y el juego se cierra
(0xc0000374, a veces mucho despues). Pasa con los .ogg cortados sin volver a codificar. Aparecio el 25/12/2026 al morir en Found You.
Usa la libvorbisfile de Krita, la misma cuenta que hace lime. Pasarlo despues de portar sonidos de un mod.
"""
import ctypes
import glob
import os
import shutil
import sys
from concurrent.futures import ProcessPoolExecutor

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KRITA = r'C:\Program Files\Krita (x64)\bin'
CHUNK = 4096


def library():
    os.add_dll_directory(KRITA)
    lib = ctypes.CDLL(os.path.join(KRITA, 'libvorbisfile.dll'))
    lib.ov_pcm_total.restype = ctypes.c_longlong
    lib.ov_pcm_total.argtypes = [ctypes.c_void_p, ctypes.c_int]
    lib.ov_info.restype = ctypes.POINTER(ctypes.c_int)  # version, canales, frecuencia...
    lib.ov_info.argtypes = [ctypes.c_void_p, ctypes.c_int]
    lib.ov_read.restype = ctypes.c_long
    lib.ov_read.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.POINTER(ctypes.c_int)]
    lib.ov_fopen.argtypes = [ctypes.c_char_p, ctypes.c_void_p]
    lib.ov_clear.argtypes = [ctypes.c_void_p]
    return lib


def measure(path):
    """(archivo, muestras que dice, muestras que salen) o (archivo, None, error)."""
    lib = library()
    handle = ctypes.create_string_buffer(4096)  # OggVorbis_File ocupa menos
    code = lib.ov_fopen(path.encode('mbcs'), handle)
    if code != 0:
        return path, None, code
    total = lib.ov_pcm_total(handle, -1)
    frame = lib.ov_info(handle, -1)[1] * 2
    buffer = ctypes.create_string_buffer(CHUNK)
    section = ctypes.c_int(0)
    read = 0
    while True:
        got = lib.ov_read(handle, buffer, CHUNK, 0, 2, 1, ctypes.byref(section))
        if got <= 0:
            break
        read += got
    lib.ov_clear(handle)
    return path, total, read // frame


def crc_table():
    table = []
    for i in range(256):
        value = i << 24
        for _ in range(8):
            value = ((value << 1) ^ 0x04c11db7) & 0xffffffff if value & 0x80000000 else value << 1
        table.append(value)
    return table


def lengthen(data, extra):
    """Suma `extra` a la posicion de la ultima pagina del .ogg (y rehace su suma de control): el sonido no se toca, solo lo que dice que dura."""
    last = data.rindex(b'OggS')
    page = bytearray(data[last:])
    size = 27 + page[26] + sum(page[27:27 + page[26]])
    page = page[:size]
    page[6:14] = (int.from_bytes(page[6:14], 'little') + extra).to_bytes(8, 'little')
    page[22:26] = bytes(4)
    table, crc = crc_table(), 0
    for byte in page:
        crc = ((crc << 8) & 0xffffffff) ^ table[(crc >> 24) ^ byte]
    page[22:26] = crc.to_bytes(4, 'little')
    return data[:last] + bytes(page) + data[last + size:]


def fix(path, extra):
    keep = os.path.join(REPO, '.claude', 'sonidos-antes', os.path.relpath(path, REPO))
    os.makedirs(os.path.dirname(keep), exist_ok=True)
    if not os.path.exists(keep):
        shutil.copy2(path, keep)
    with open(path, 'rb') as file:
        data = file.read()
    with open(path, 'wb') as file:
        file.write(lengthen(data, extra))


def main():
    args = [a for a in sys.argv[1:] if a != '--fix']
    paths = []
    for where in args or [os.path.join(REPO, 'assets')]:
        paths += glob.glob(os.path.join(where, '**', '*.ogg'), recursive=True) if os.path.isdir(where) else [where]
    with ProcessPoolExecutor(6) as pool:
        rows = list(pool.map(measure, paths, chunksize=4))
    bad = [r for r in rows if r[1] is None or r[2] > r[1]]
    for path, total, read in bad:
        name = os.path.relpath(path, REPO)
        print(f'NO SE ABRE ({read})  {name}' if total is None else f'SOBRAN {read - total:6} muestras  {name}')
    print(f'{len(rows)} sonidos, {len(bad)} malos')
    if '--fix' in sys.argv:
        for path, total, read in bad:
            before = read
            for _ in range(40):
                if total is None or read <= total:
                    break
                fix(path, read - total)
                _, total, read = measure(path)
            print(f'{"bien     " if total is not None and read <= total else "SIGUE MAL"} {before} -> {read} de {total}  {os.path.relpath(path, REPO)}')
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
