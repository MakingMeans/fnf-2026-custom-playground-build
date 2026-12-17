"""Carpeta con los mods de origen, de donde los scripts de tools/ sacan lo que portan. Es de SOLO LECTURA: ningún
script escribe, mueve ni borra nada en ella.

Desde el 17/12/2026 vive en D:/fnf-mods, con una carpeta por mod (clubpe, dustin, field, hakurei, mamami, ogmod, ourple,
sanic, sponge, teto1 y las que se descarguen después). La variable de entorno FNF_MODS la cambia. Mientras los mods sigan
en la carpeta de antes (C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0), se usa esa.

Uso: `from mods_root import MODS` y `MODS + '/mamami/assets'` (los scripts de tools/ports añaden antes tools/ al path).
"""
import os

NEW = 'D:/fnf-mods'
OLD = 'C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0'


def _pick() -> str:
    env = os.environ.get('FNF_MODS')
    if env:
        return env.replace('\\', '/').rstrip('/')
    # la nueva vale en cuanto tenga los mods de antes (mamami es de los primeros), sueltos o dentro de la carpeta
    # QsychEngine2.0 movida entera; si no, la de siempre
    for root in (NEW, NEW + '/QsychEngine2.0/QsychEngine2.0', NEW + '/QsychEngine2.0', OLD):
        if os.path.isdir(os.path.join(root, 'mamami')):
            return root
    return NEW


MODS = _pick()

if __name__ == '__main__':
    print(MODS)
