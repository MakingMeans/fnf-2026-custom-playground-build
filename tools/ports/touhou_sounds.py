"""Los efectos del danmaku que faltaban, de Touhou 11 (25/12/2026, pedido por el usuario): carga de la jefa, laseres, canon, sellos, Master Spark, vida extra...

Uso:  python -B tools/ports/touhou_sounds.py

Los coge de `Descargas/sonidos-touhou-06-a-11` (los efectos de sus juegos, en ogg; solo lectura) y los deja en `assets/shared/sounds/danmaku/` y en las builds que
existan. Los demas del combate ya salian de su copia de Touhou 11 (`touhou_danmaku_th11.py` y `touhou_bullet_sounds.py`). Quien usa cada uno y a que volumen, el de
la tabla de `th11.exe`: source/objects/danmaku/DmSound.hx. Despues, `python tools/check_sounds.py assets/shared/sounds/danmaku`.
"""
import os
import shutil

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SOURCE = os.path.expanduser('~/Downloads/sonidos-touhou-06-a-11/TH11-Subterranean-Animism/efectos-ogg')
# nuestro -> el suyo
SOUNDS = {
    'charge': 'ch00',        # la jefa junta fuerza al empezar un ataque
    'break': 'enep02',       # se rompe un ataque o una carta
    'beam': 'lazer00',       # un laser empieza a quemar
    'beam_sweep': 'lazer01', # el que barre
    'cannon_shot': 'gun00',
    'spark': 'nep00',        # Master Spark
    'seal_go': 'ch01',       # cada sello de Reimu al salir disparado
    'sprout': 'kira00',      # la mandragora
    'turn': 'kira01',        # balas que cambian a mitad de camino
    'life': 'extend',
    'bomb_item': 'bonus2',
    'shield': 'power1',
    'talk': 'select00',
}

if __name__ == '__main__':
    homes = [ROOT] + [os.path.join(ROOT, 'export', kind, 'windows', 'bin') for kind in ('debug', 'release')]
    for home in homes:
        folder = os.path.join(home, 'assets', 'shared', 'sounds', 'danmaku')
        if not os.path.isdir(folder):
            continue
        for name, original in SOUNDS.items():
            shutil.copyfile(os.path.join(SOURCE, original + '.ogg'), os.path.join(folder, name + '.ogg'))
        print(len(SOUNDS), '->', folder)
