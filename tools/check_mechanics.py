"""Las fichas de mecanicas y sus avisos (docs/specs/mechanics-notices.md): que cada ficha tenga aviso, y cada aviso su texto, su dibujo y su sitio.

    python tools/check_mechanics.py           lo que esta mal, y cuantas fichas quedan sin aviso
    python tools/check_mechanics.py --faltan  ademas, cuales y en que canciones
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace('\\', '/') + '/'
DATA = ROOT + 'assets/shared/data/'
KINDS, TAGS = ('arrows', 'meters', 'health', 'space'), ('good', 'bad', 'keep', 'space', 'move')


def read(path):
    with open(path, encoding='utf8') as file:
        return json.load(file)


def main():
    if hasattr(sys.stdout, 'reconfigure'):
        sys.stdout.reconfigure(encoding='utf8')
    file = read(DATA + 'mechanics.json')
    without = file['without']
    notices, lines, names = file['list'], read(DATA + 'game_lines.json'), read(DATA + 'descriptions.json')
    songs = read(DATA + 'freeplay.json')['songs']
    used = {}
    for song, info in songs.items():
        for label in info.get('mechanics') or []:
            used.setdefault(label, []).append(song)
    for path in glob.glob(ROOT + 'assets/shared/overworlds/world*.json'):
        for node in read(path)['nodes']:
            for label in node.get('mechanics') or []:
                used.setdefault(label, []).append(f'{node.get("song")} ({os.path.basename(path)[:-5]})')

    wrong, owner = [], {}
    for one in notices:
        name = one['id']
        words = lines.get('mech_' + name)
        if not words or len(words) != 3:
            wrong.append(f'{name}: le faltan sus tres textos (mech_{name} en game_lines.json)')
        elif len(words[2]) > 100:
            wrong.append(f'{name}: su frase tiene {len(words[2])} letras, y en el cuadro caben dos renglones (unas 95)')
        if not os.path.exists(ROOT + f'assets/shared/images/mechanics/{name}.png'):
            wrong.append(f'{name}: sin dibujo (tools/build_mechanics_icons.py)')
        if one['kind'] not in KINDS or one['tag'] not in TAGS:
            wrong.append(f'{name}: kind o tag que no existe')
        for thing in (one.get('helps') or []) + ([one['off']] if one.get('off') else []):
            if thing not in names['cards'] and thing not in names['items']:
                wrong.append(f'{name}: ayuda algo que no existe, {thing}')
        for label in one['labels']:
            if label in owner:
                wrong.append(f'{label}: en dos avisos, {owner[label]} y {name}')
            owner[label] = name
            if label not in used:
                wrong.append(f'{name}: ninguna cancion lleva la ficha «{label}»')
    for key in lines:
        if re.fullmatch(r'mech_\w+', key) and key[5:] not in [one['id'] for one in notices]:
            wrong.append(f'{key}: un texto sin aviso')
    for song, info in songs.items():
        many = {owner[label] for label in info.get('mechanics') or [] if label in owner} - {one['id'] for one in notices if song in (one.get('not') or [])}
        if len(many) > 6:
            wrong.append(f'{song}: {len(many)} avisos de golpe')

    for one in notices:
        for song in one.get('not') or []:
            if song not in songs:
                wrong.append(f'{one["id"]}: no hay ninguna cancion {song}')
    for label in without:
        if label in owner or label not in used:
            wrong.append(f'{label}: esta en `without`, pero {"tiene aviso" if label in owner else "ninguna cancion la lleva"}')

    for text in wrong:
        print('FALLO', text)
    missing = {label: where for label, where in used.items() if label not in owner and label not in without}
    print(f'{len(notices)} avisos, {len(used)} fichas ({len(without)} no lo necesitan), {len(missing)} fichas sin aviso, {len(wrong)} fallos.')
    if '--faltan' in sys.argv:
        for label, where in sorted(missing.items(), key=lambda pair: (-len(pair[1]), pair[0])):
            print(f'  {label}: {", ".join(where)}')
    sys.exit(1 if wrong else 0)


if __name__ == '__main__':
    main()
