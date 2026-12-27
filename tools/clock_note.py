"""La nota del reloj de Sakuya: el reloj de Trick or Trouble (Bikini Horrors), que eligio el usuario el 26/12/2026.
Cambia solo las cuatro cabezas de touhou-funkin/NOTE_clock.png; lo demas de la hoja, del mod de Touhou. El dibujo no se toca: se reduce entero a lo que mide
la nota y su brillo se pone dos veces, que a ese tamano se perdia sobre los fondos oscuros. Uso: python tools/clock_note.py [salida.png]"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mods_root import MODS

SHEET = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'base_game', 'shared', 'images', 'touhou-funkin', 'NOTE_clock.png')
CLOCK = os.path.join(MODS, 'bikini-horrors', 'mods', 'bikini-horrors', 'images', 'stages', 'tot', 'reloj.png')
CELL = (148, 140)
HEADS = ((296, 0), (0, 0), (148, 0), (0, 140))  # izquierda, abajo, arriba y derecha


def clock():
    art = Image.open(CLOCK).convert('RGBA')
    art = art.crop(art.getbbox())
    scale = min(CELL[0] / art.width, CELL[1] / art.height)
    art = art.resize((round(art.width * scale), round(art.height * scale)), Image.LANCZOS)
    cell = Image.new('RGBA', CELL)
    for _ in range(2):
        cell.alpha_composite(art, ((CELL[0] - art.width) // 2, (CELL[1] - art.height) // 2))
    return cell


if __name__ == '__main__':
    sheet = Image.open(SHEET).convert('RGBA')
    for place in HEADS:
        sheet.paste(clock(), place)
    sheet.save(sys.argv[1] if len(sys.argv) > 1 else SHEET)
