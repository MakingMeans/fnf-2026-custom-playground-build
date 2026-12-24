"""Saca de Touhou 11 (la copia del usuario, solo lectura) los otros dos sonidos de bala: `bullet_ring` (corros) y `bullet_small` (hadas). 23/12/2026.

Uso:  python -B tools/ports/touhou_bullet_sounds.py
Quien los usa y a que volumen: source/objects/danmaku/DmSound.hx y docs/ANALISIS_AUDIO_DANMAKU.md.
"""
import touhou_danmaku_th11 as th11

if __name__ == '__main__':
    th11.SOUNDS = {'bullet_ring': 'se_tan01.wav', 'bullet_small': 'se_tan02.wav'}
    th11.main()
