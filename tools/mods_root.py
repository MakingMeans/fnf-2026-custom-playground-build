"""Carpeta con los mods de origen, de donde los scripts de tools/ sacan lo que portan. Es de SOLO LECTURA: ningún
script escribe, mueve ni borra nada en ella.

Desde el 17/12/2026 vive en D:/fnf-mods, con una carpeta por mod. La variable de entorno FNF_MODS la cambia. Si D: no
tuviera los mods, prueba la carpeta de antes (C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0).

Las carpetas de los mods que ya estaban tenían nombres cortos (mamami, sanic...); el 17/12/2026 el usuario aprobó
renombrarlas (tabla RENAMED, la misma que usa tools/unpack_mods.ps1 -RenameOld). mod_dir() encuentra cada mod con el
nombre nuevo o con el viejo, así que los scripts funcionan antes y después de renombrar.

Uso: `from mods_root import mod_dir` y `mod_dir('mamami') + '/assets'` (los scripts de tools/ports añaden antes tools/
al path). Inventario de cada carpeta: docs/MODS_ORIGEN.md.
"""
import os

NEW = 'D:/fnf-mods'
OLD = 'C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0'

# nombre viejo -> nombre nuevo (tools/unpack_mods.ps1 -RenameOld; docs/MODS_ORIGEN.md)
RENAMED = {
    'mamami': 'marios-madness-v2',
    'sanic': 'vs-sonic-exe',
    'field': 'gorefield',
    'dustin': 'friday-night-dustin',
    'sponge': 'bikini-horrors',
    'ourple': 'vs-ourple-guy',
    'teto1': 'qsych-teto-pack',
    'clubpe': 'clubp-literature',
    'hakurei': 'hakurei-ii',
    'ogmod': 'fnf-2024-copy-paste',
}


def _pick() -> str:
    env = os.environ.get('FNF_MODS')
    if env:
        return env.replace('\\', '/').rstrip('/')
    # vale la primera que tenga Mario's Madness (de los primeros mods), con su nombre viejo o el nuevo; los mods pueden
    # estar sueltos o dentro de la carpeta QsychEngine2.0 movida entera; si ninguna, la de D:
    for root in (NEW, NEW + '/QsychEngine2.0/QsychEngine2.0', NEW + '/QsychEngine2.0', OLD):
        if any(os.path.isdir(os.path.join(root, name)) for name in ('mamami', RENAMED['mamami'])):
            return root
    return NEW


MODS = _pick()


def mod_dir(name: str) -> str:
    """Carpeta del mod `name` (nombre viejo o nuevo): la que exista, primero la del nombre nuevo."""
    new = RENAMED.get(name, name)
    for folder in (new, name):
        path = MODS + '/' + folder
        if os.path.isdir(path):
            return path
    return MODS + '/' + new


if __name__ == '__main__':
    print(MODS)
    for old in RENAMED:
        print('  %-8s -> %s' % (old, mod_dir(old)))
