"""Saca de Touhou 11 (la copia del usuario) los sonidos del menu: mover, aceptar y cancelar (pedido del 18/12/2026).

Uso:  python tools/ports/touhou_menu_sfx.py

Touhou 11 (Subterranean Animism) es el juego de la musica del menu (freakyMenu). Los efectos van como .wav dentro de
th11.dat (formato THA1, tools/ports/thdat.py); se pasan a OGG Vorbis con el ffmpeg de Krita a
assets/shared/sounds/touhou/<nombre>.ogg y se copian a las builds que existan. Los usan las pantallas al estilo de
Touhou: la portada (TitleState), el menu principal (MainMenuState), los logros (AchievementsMenuState), el Freeplay y la
pausa (PauseSubState).
"""
import os
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import thdat  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, 'assets', 'shared', 'sounds', 'touhou')
BUILDS = [os.path.join(ROOT, 'export', b, 'windows', 'bin', 'assets', 'shared', 'sounds', 'touhou') for b in ('debug', 'release')]
GAME = os.path.expanduser('~/Documents/Touhou Lib/Touhou Danmakus/TH11 ~ Subterranean Animism')
DAT = 'th11.dat'
FFMPEG = 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe'

# nombre en el juego -> archivo de Touhou 11
SOUNDS = {
    'menu_select': 'se_select00.wav',  # mover el cursor
    'menu_ok': 'se_ok00.wav',          # aceptar
    'menu_cancel': 'se_cancel00.wav',  # volver
    'menu_invalid': 'se_invalid.wav',  # algo que no se puede elegir (bloqueado)
    'extend': 'se_extend.wav',         # vida extra: el 1-Up del inventario (19/12/2026)
    'pause': 'se_pause.wav',           # abrir el menu de pausa (PauseSubState, 20/12/2026)
}


def main():
    raw = open(os.path.join(GAME, DAT), 'rb').read()
    entries = {e[0].lower(): e for e in thdat.th95_entries(raw)}
    os.makedirs(OUT, exist_ok=True)
    for name, src in SOUNDS.items():
        data = thdat.th95_read(raw, entries[src])
        tmp = tempfile.NamedTemporaryFile(suffix='.wav', delete=False)
        tmp.write(data)
        tmp.close()
        dst = os.path.join(OUT, name + '.ogg')
        # el vorbis nativo de este ffmpeg solo hace estereo
        subprocess.run([FFMPEG, '-y', '-hide_banner', '-loglevel', 'error', '-i', tmp.name, '-ac', '2',
                        '-c:a', 'vorbis', '-strict', '-2', '-b:a', '128k', dst], check=True)
        os.remove(tmp.name)
        print('%-13s <- %s' % (name, src))
    for build in BUILDS:
        if os.path.isdir(os.path.dirname(build)):
            os.makedirs(build, exist_ok=True)
            for name in SOUNDS:
                shutil.copy(os.path.join(OUT, name + '.ogg'), build)


if __name__ == '__main__':
    main()
