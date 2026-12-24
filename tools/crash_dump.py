"""Lee un volcado de un cierre del juego (Windows lo guarda en %LOCALAPPDATA%\\CrashDumps) y dice donde fallo.

    python tools/crash_dump.py            -> el volcado mas reciente de FNF2026Playground.exe
    python tools/crash_dump.py archivo.dmp
    python tools/crash_dump.py --colgado       -> el juego esta abierto y no responde: saca un volcado (en la carpeta temporal) y dice en
                                                  que esta parado cada hilo. Con un numero detras, ese proceso. No lo cierra.

Saca el codigo de la excepcion, el hilo (0 = el principal), si habia un video abierto (VLC) y la pila del momento del fallo,
traducida a funciones con el .pdb de export/debug/windows/obj. Si el exe se ha vuelto a compilar desde el cierre, las funciones
de Haxe pueden salir corridas (las de hxcpp suelen seguir bien): lo avisa. La pila sale de leer la memoria del hilo, no de
desenrollarla, asi que lleva ruido: las lineas con archivo y numero son las que valen. Solo lee; no toca el volcado.
"""
import ctypes
import glob
import os
import struct
import sys
from ctypes import wintypes

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXE = os.path.join(REPO, 'export', 'debug', 'windows', 'bin', 'FNF2026Playground.exe')
PDB_DIR = os.path.join(REPO, 'export', 'debug', 'windows', 'obj')


def newest_dump():
    dumps = glob.glob(os.path.join(os.environ.get('LOCALAPPDATA', ''), 'CrashDumps', 'FNF2026Playground.exe.*.dmp'))
    return max(dumps, key=os.path.getmtime) if dumps else None


class Dump:
    def __init__(self, path):
        self.f = open(path, 'rb').read()
        sig, _, nstreams, dirrva = struct.unpack_from('<4sIII', self.f, 0)
        if sig != b'MDMP':
            raise SystemExit('no es un volcado de Windows: ' + path)
        self.streams = {}
        for i in range(nstreams):
            kind, size, rva = struct.unpack_from('<III', self.f, dirrva + i * 12)
            self.streams[kind] = (size, rva)
        self.mods = []
        n = struct.unpack_from('<I', self.f, self.streams[4][1])[0]
        for i in range(n):
            o = self.streams[4][1] + 4 + i * 108
            base, size, _, stamp, name_rva = struct.unpack_from('<QIIII', self.f, o)
            self.mods.append((base, size, self.string(name_rva).split('\\')[-1], stamp))

    def string(self, rva):
        n = struct.unpack_from('<I', self.f, rva)[0]
        return self.f[rva + 4:rva + 4 + n].decode('utf-16le')

    def module_of(self, addr):
        for base, size, name, _ in self.mods:
            if base <= addr < base + size:
                return name, addr - base
        return None, None

    def exe_module(self):
        for m in self.mods:
            if m[2].lower() == 'fnf2026playground.exe':
                return m
        return None


def pe_stamp(path):
    data = open(path, 'rb').read(4096)
    pe = struct.unpack_from('<I', data, 0x3C)[0]
    return struct.unpack_from('<I', data, pe + 8)[0]


class Symbols:
    """dbghelp de Windows con el .pdb del juego."""

    def __init__(self):
        self.ok = False
        if not os.path.exists(EXE):
            return
        self.dbg = ctypes.WinDLL('dbghelp.dll', use_last_error=True)
        k32 = ctypes.WinDLL('kernel32')
        k32.GetCurrentProcess.restype = wintypes.HANDLE
        self.proc = k32.GetCurrentProcess()
        self.dbg.SymInitializeW.argtypes = [wintypes.HANDLE, ctypes.c_wchar_p, wintypes.BOOL]
        self.dbg.SymLoadModuleExW.restype = ctypes.c_uint64
        self.dbg.SymLoadModuleExW.argtypes = [wintypes.HANDLE, wintypes.HANDLE, ctypes.c_wchar_p, ctypes.c_wchar_p, ctypes.c_uint64,
                                              wintypes.DWORD, ctypes.c_void_p, wintypes.DWORD]
        self.dbg.SymFromAddrW.argtypes = [wintypes.HANDLE, ctypes.c_uint64, ctypes.c_void_p, ctypes.c_void_p]
        self.dbg.SymGetLineFromAddrW64.argtypes = [wintypes.HANDLE, ctypes.c_uint64, ctypes.c_void_p, ctypes.c_void_p]
        self.dbg.SymSetOptions(0x2 | 0x10)  # nombres sin decorar y lineas
        if not self.dbg.SymInitializeW(self.proc, PDB_DIR, False):
            return
        self.base = self.dbg.SymLoadModuleExW(self.proc, None, EXE, None, 0x140000000, 0, None, 0)
        self.ok = self.base != 0

    def name(self, offset):
        class SymbolInfo(ctypes.Structure):
            _fields_ = [('SizeOfStruct', wintypes.ULONG), ('TypeIndex', wintypes.ULONG), ('Reserved', ctypes.c_uint64 * 2),
                        ('Index', wintypes.ULONG), ('Size', wintypes.ULONG), ('ModBase', ctypes.c_uint64), ('Flags', wintypes.ULONG),
                        ('Value', ctypes.c_uint64), ('Address', ctypes.c_uint64), ('Register', wintypes.ULONG), ('Scope', wintypes.ULONG),
                        ('Tag', wintypes.ULONG), ('NameLen', wintypes.ULONG), ('MaxNameLen', wintypes.ULONG), ('Name', ctypes.c_wchar * 1024)]

        class Line(ctypes.Structure):
            _fields_ = [('SizeOfStruct', wintypes.DWORD), ('Key', ctypes.c_void_p), ('LineNumber', wintypes.DWORD),
                        ('FileName', ctypes.c_wchar_p), ('Address', ctypes.c_uint64)]

        addr = self.base + offset
        si = SymbolInfo()
        si.SizeOfStruct = 88
        si.MaxNameLen = 1024
        disp = ctypes.c_uint64(0)
        if not self.dbg.SymFromAddrW(self.proc, addr, ctypes.byref(disp), ctypes.byref(si)):
            return None
        text = '%s +0x%x' % (si.Name, disp.value)
        ln = Line()
        ln.SizeOfStruct = ctypes.sizeof(Line)
        d2 = wintypes.DWORD(0)
        if self.dbg.SymGetLineFromAddrW64(self.proc, addr, ctypes.byref(d2), ctypes.byref(ln)) and ln.FileName:
            parts = ln.FileName.replace('\\', '/').split('/')
            text += '  (%s:%d)' % ('/'.join(parts[-2:]), ln.LineNumber)
        return text


def stack_lines(d, syms, thread, limit):
    f = d.f
    _, _, _, _, _, stk_start, stk_size, stk_rva, _, ctx_rva = thread
    rsp = struct.unpack_from('<Q', f, ctx_rva + 0x98)[0]
    lines = []
    for k in range(max(0, rsp - stk_start), stk_size - 7, 8):
        value = struct.unpack_from('<Q', f, stk_rva + k)[0]
        mod, rel = d.module_of(value)
        if not mod or not mod.lower().startswith('fnf') or rel < 0x1000:
            continue
        text = syms.name(rel) if syms.ok else None
        if text and '(' in text:
            lines.append(text)
            if len(lines) >= limit:
                break
    return lines


def hung(pid):
    import subprocess
    import tempfile
    if pid is None:
        out = subprocess.run(['tasklist', '/fi', 'imagename eq FNF2026Playground.exe', '/fo', 'csv', '/nh'], capture_output=True).stdout.decode('latin-1')
        ids = [int(l.split('","')[1]) for l in out.splitlines() if l.startswith('"FNF')]
        if not ids:
            raise SystemExit('no hay ningun FNF2026Playground.exe abierto')
        pid = ids[0]
    k32 = ctypes.WinDLL('kernel32', use_last_error=True)
    k32.OpenProcess.restype = wintypes.HANDLE
    k32.CreateFileW.restype = wintypes.HANDLE
    k32.CreateFileW.argtypes = [ctypes.c_wchar_p, wintypes.DWORD, wintypes.DWORD, ctypes.c_void_p, wintypes.DWORD, wintypes.DWORD, wintypes.HANDLE]
    k32.CloseHandle.argtypes = [wintypes.HANDLE]
    proc = k32.OpenProcess(0x0400 | 0x0010 | 0x0040, False, pid)
    path = os.path.join(tempfile.gettempdir(), 'fnf-colgado-%d.dmp' % pid)
    out = k32.CreateFileW(path, 0x40000000, 0, None, 2, 0x80, None)
    write = ctypes.WinDLL('dbghelp.dll', use_last_error=True).MiniDumpWriteDump
    write.argtypes = [wintypes.HANDLE, wintypes.DWORD, wintypes.HANDLE, wintypes.DWORD, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p]
    ok = write(proc, pid, out, 0, None, None, None)
    k32.CloseHandle(out)
    k32.CloseHandle(proc)
    if not ok:
        raise SystemExit('no se pudo sacar el volcado (error %d)' % ctypes.get_last_error())
    all_threads(path)


def all_threads(path):
    d = Dump(path)
    print('volcado:', path)
    syms = Symbols()
    o = d.streams[3][1]
    n = struct.unpack_from('<I', d.f, o)[0]
    groups = {}
    for i in range(n):
        lines = tuple(stack_lines(d, syms, struct.unpack_from('<IIIIQQIIII', d.f, o + 4 + i * 48), 60 if i == 0 else 24))
        groups.setdefault(lines[:8], []).append((i, lines))
    for same in groups.values():
        print('\nhilos %s%s' % (', '.join(str(i) for i, _ in same), ' (el principal)' if same[0][0] == 0 else ''))
        for line in same[0][1]:
            print('  ', line)


def main():
    if len(sys.argv) > 1 and sys.argv[1] == '--colgado':
        return hung(int(sys.argv[2]) if len(sys.argv) > 2 else None)
    if len(sys.argv) > 2 and sys.argv[1] == '--hilos':
        return all_threads(sys.argv[2])
    path = sys.argv[1] if len(sys.argv) > 1 else newest_dump()
    if not path:
        raise SystemExit('no hay volcados de FNF2026Playground.exe en %LOCALAPPDATA%\\CrashDumps')
    d = Dump(path)
    f = d.f
    print('volcado:', path)

    er = d.streams[6][1]
    tid = struct.unpack_from('<I', f, er)[0]
    code, _, _, addr = struct.unpack_from('<IIQQ', f, er + 8)
    nparams = struct.unpack_from('<I', f, er + 8 + 24)[0]
    params = struct.unpack_from('<%dQ' % nparams, f, er + 8 + 32) if nparams else ()
    where, off = d.module_of(addr)
    print('excepcion 0x%08x en %s +0x%x' % (code, where, off or 0), ' '.join(hex(p) for p in params))

    o = d.streams[3][1]
    nthreads = struct.unpack_from('<I', f, o)[0]
    threads = [struct.unpack_from('<IIIIQQIIII', f, o + 4 + i * 48) for i in range(nthreads)]
    index = [t[0] for t in threads].index(tid)
    print('hilo %d de %d%s' % (index, nthreads, ' (el principal)' if index == 0 else ''))
    names = [m[2].lower() for m in d.mods]
    print('video abierto (VLC):', any('avcodec' in n or 'mp4_plugin' in n for n in names))

    exe = d.exe_module()
    syms = Symbols()
    if not syms.ok:
        print('sin simbolos: falta', EXE)
    elif exe and exe[3] != pe_stamp(EXE):
        print('OJO: el exe se ha compilado despues del cierre; las funciones de Haxe pueden salir corridas')

    # pila en el momento de la excepcion (el contexto de la excepcion, no el del hilo al volcar)
    _, ctx_rva = struct.unpack_from('<II', f, er + 8 + 152)
    rsp = struct.unpack_from('<Q', f, ctx_rva + 0x98)[0]
    _, _, _, _, _, stk_start, stk_size, stk_rva, _, _ = threads[index]
    print('pila (de arriba abajo):')
    if syms.ok and where and where.lower().startswith('fnf'):
        print('  ', syms.name(off))
    shown = 0
    for k in range(max(0, rsp - stk_start), stk_size - 7, 8):
        value = struct.unpack_from('<Q', f, stk_rva + k)[0]
        mod, rel = d.module_of(value)
        if not mod or rel < 0x100000:
            continue
        if mod.lower().startswith('fnf') and syms.ok:
            text = syms.name(rel)
            if text and '(' in text:  # con archivo y linea: codigo de verdad, no datos
                print('  ', text)
                shown += 1
        elif not mod.lower().startswith('fnf'):
            print('   [%s +0x%x]' % (mod, rel))
            shown += 1
        if shown >= 40:
            break


if __name__ == '__main__':
    main()
