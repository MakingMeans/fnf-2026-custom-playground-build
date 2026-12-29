"""La pagina para revisar como esta organizado el mapa: docs/MAPA_DE_MUNDOS.html (la abre tools/bat/mapa.bat).

    python tools/map_page.py            la escribe con los datos de hoy
    python tools/map_page.py --abrir    y ademas la abre en el navegador

Todo sale de assets/shared/overworlds/*.json con las reglas de world_graph.py: que hay en cada nodo, quien lo abre, sus estrellas y a donde lleva cada
puerta. Los dibujos son los de art/world_previews/ (tools/world_preview.py), que van dentro de la pagina: es un solo archivo y no necesita internet.
Sus notas se guardan en el navegador; el boton las copia para pegarlas en el chat. Solo lee: no cambia ningun mundo.
"""
import base64
import io
import json
import os
import sys
import webbrowser

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import world_graph as G  # noqa: E402

ROOT = G.ROOT
DATA = os.path.join(ROOT, 'assets', 'shared', 'data')
ART = os.path.join(ROOT, 'art', 'world_previews')
OUT = os.path.join(ROOT, 'docs', 'MAPA_DE_MUNDOS.html')
TEMPLATE = os.path.join(ROOT, 'tools', 'map_page', 'plantilla.html')
# por donde se pasa la primera vez; los del final son los de fuera del camino principal
ORDER = ['world1', 'world2', 'world3', 'world1x', 'world4', 'world5', 'world2x', 'world6', 'world7', 'world8', 'world9', 'world10', 'world11', 'world12', 'worlds', 'world13', 'world14', 'worldl', 'world3x', 'world0']
CARDS = {'yellow': 'amarilla', 'green': 'verde', 'red': 'roja', 'blue': 'azul', 'orange': 'naranja', 'purple': 'morada', 'brown': 'café', 'black': 'negra', 'joker': 'JOKER'}
OWNERS = {'gaster_w3': 'Gaster', 'gaster_w5': 'Infemme', 'gaster_w6': 'Tetoling', 'gaster_w8': 'Spongephanes', 'gaster_w0': 'Gaster'}
TOP = 70  # lo que sobra por arriba en la carta del juego


def load(name):
    with open(os.path.join(DATA, name), encoding='utf-8') as f:
        return json.load(f)


def number(value):
    return str(int(value)) if float(value) == int(value) else str(value)


def star_text(star, node):
    """La mision, en espanol. Las que son de una cancion concreta llevan su texto del juego."""
    kind, value = star['type'], star.get('value', 0)
    if kind in ('dodge', 'own', 'gauge', 'space', 'secret', 'steady') and star.get('text'):
        return star['text']
    return {
        'remix': lambda: 'Superar el remix: ' + title(node.get('remix') or '?'),
        'accuracy': lambda: 'Más del %s %% de precisión' % number(value),
        'misses': lambda: 'Menos de %s fallos' % number(value) if value > 1 else 'Ni un fallo',
        'key': lambda: 'Encontrar la llave secreta',
        'dodge': lambda: 'Esquivar: %s golpes como mucho' % number(value),
        'space': lambda: 'ESPACIO: fallar %s como mucho' % number(value),
        'fc': lambda: 'Combo completo',
        'hearts': lambda: 'Ganar con %s corazones o menos' % number(value),
        'sloppy': lambda: 'Bad, Shit y fallos: %s como mucho' % number(value),
        'nogear': lambda: 'Sin cartas ni objetos',
        'health': lambda: 'Acabar con más del %s %% de vida' % number(value),
        'nohit': lambda: 'Ni un fallo ni un golpe',
        'danmaku': lambda: 'Vencer el danmaku',
        'platform': lambda: 'Pasar el nivel de plataformas',
        'raymond': lambda: 'Sobrevivir a Raymond',
        'combo': lambda: 'Un combo de %s' % number(value),
        'bad': lambda: '%s notas malas como mucho' % number(value) if value >= 1 else 'Ni una nota mala',
        'steady': lambda: 'No bajar nunca del %s %% de vida' % number(value),
        'gauge': lambda: 'Que el medidor no pase del %s %%' % number(value),
        'own': lambda: 'Acabar con %s o más' % number(value),
        'secret': lambda: 'Encontrar el secreto de la canción',
        'with': lambda: 'Ganar con la carta ' + CARDS.get(star.get('key'), star.get('key') or '?'),
        'holds': lambda: 'Soltar %s flechas largas como mucho' % number(value),
        'ghost': lambda: 'No pulsar en vacío',
        'revive': lambda: 'Ganar después de que te salve un 1-Up',
    }.get(kind, lambda: star.get('text') or kind)()


TITLES = {}


def title(song):
    """El titulo de la cancion, como lo tiene su chart."""
    if song not in TITLES:
        name = ''
        for base in ('base_game/shared', 'shared'):
            path = os.path.join(ROOT, 'assets', base, 'data', song, song + '-hard.json')
            if os.path.exists(path):
                with open(path, encoding='utf-8') as f:
                    chart = json.load(f)
                chart = chart['song'] if isinstance(chart.get('song'), dict) else chart
                name = chart.get('song') or ''
                break
        if not name or name == song or name.islower():
            name = song.replace('-', ' ').title()
        TITLES[song] = name
    return TITLES[song]


def kind_of(node):
    image = node.get('image') or ''
    if node['type'] == 'shop':
        return 'tienda'
    if node['type'] == 'empty':
        return 'cruce'
    if node['type'] in ('warp', 'exit'):
        return 'estrella' if 'star' in image else 'pie' if node['type'] == 'exit' else 'gris' if 'pipegray' in image else 'tuberia'
    if 'switch' in image:
        return 'interruptor'
    return 'castillo' if 'castle' in image else 'nivel'


def picture(name, shrink=3, crop=None):
    """El dibujo del mundo a su tamano de verdad (los de art/world_previews van a x3; la region, a x2). `crop`: solo ese trozo."""
    img = Image.open(os.path.join(ART, name + '.png')).convert('RGB')
    img = img.resize((img.width // shrink, img.height // shrink), Image.NEAREST)
    if crop:
        img = img.crop(crop)
    data = io.BytesIO()
    img.quantize(256, dither=Image.Dither.NONE).save(data, 'PNG', optimize=True)
    return {'src': 'data:image/png;base64,' + base64.b64encode(data.getvalue()).decode('ascii'), 'w': img.width, 'h': img.height}


def build():
    game, free, chart, regions = G.Game(), load('freeplay.json')['songs'], load('overworld_chart.json'), load('overworld_regions.json')['main']
    region = {w['world']: (w['x'], w['y']) for w in regions['worlds']}
    names = {w: game.file[w]['displayName'].split(' ', 1)[-1] for w in G.WORLDS}

    def label(key):
        """Como se nombra un nodo en las explicaciones."""
        node = game.node[key]
        if node['type'] == 'level' and kind_of(node) != 'interruptor' and node.get('song') == 'tutorial':
            shown = [n['id'] for n in game.file[key[0]]['nodes'] if kind_of(n) != 'cruce']  # el numero que lleva en el dibujo
            return 'el nodo %d' % (shown.index(node['id']) + 1)
        return node.get('name') or node['id']

    def opened_by(key, seen=()):
        """Quien abre un nodo, en una frase. None si no lo abre nadie de su mundo."""
        node = game.node[key]
        if node.get('needs') == 'gaster_moved':
            return 'cuando Raymond le quita a Gaster la tienda de W3'
        if node.get('needLevels'):
            levels = sum(1 for n in game.file[key[0]]['nodes'] if n['type'] == 'level')
            return ('al ganar los %d niveles de este mundo' if levels == node['needLevels'] else 'al ganar %d niveles de este mundo') % node['needLevels']
        ways = []
        for world, i in game.openers.get(key, []):
            secret = i.endswith(G.SECRET)
            who = (world, i.replace(G.SECRET, ''))
            ways.append(('con todas las estrellas de ' if secret else 'al ganar ') + label(who))
        back = [p for p in game.file[key[0]]['paths'] if p.get('secretFrom') and key[1] in (p['a'], p['b']) and p['secretFrom'] != key[1]]
        if back:  # se llega por los dos lados; desde un nodo rojo, con todas sus estrellas (29/12/2026)
            return 'con todas las estrellas de %s, o llegando por el otro lado' % label((key[0], back[0]['secretFrom']))
        if node['unlocked'] and not game.doors.get(key):
            return 'desde que se llega al mundo'
        return ' o '.join(ways) if ways else None

    worlds, doors, total = [], [], 0
    for world in ORDER:
        file, rows, stars = game.file[world], [], 0
        for node in file['nodes']:
            key, kind = (world, node['id']), kind_of(node)
            row = {'id': node['id'], 'x': node['x'], 'y': node['y'], 'k': kind, 'n': node.get('name') or ''}
            if node['type'] == 'level':
                filler = node.get('song') == 'tutorial' or not node.get('song')
                if kind == 'interruptor':
                    row['s'], row['n'] = ['Pulsar el interruptor'], node['name']
                elif filler:
                    row['f'] = True  # todavia sin cancion
                    row['s'] = []
                else:
                    info = free.get(node['song'], {})
                    row['c'] = title(node['song']) if row['n'].lower() != title(node['song']).lower() else ''
                    row['d'] = info.get('difficulty')
                    if node.get('together'):  # la del nodo, si no es la de su cancion
                        row['d'], row['c'] = node['together'], ''
                    elif node.get('nextSong'):  # dos canciones seguidas: la mayor dificultad de las dos
                        row['d'] = max(info.get('difficulty') or 0, free.get(node['nextSong'], {}).get('difficulty') or 0)
                        row['c'] = ''
                    if node.get('remix'):
                        row['r'] = title(node['remix'])
                        row['rd'] = free.get(node['remix'], {}).get('difficulty')
                    missions = node.get('missions') or []
                    gates = [m for m in missions if m['type'] in ('danmaku', 'platform')]
                    row['s'] = [star_text(m, node) for m in gates] + ['Superar la canción'] + [star_text(m, node) for m in missions if m not in gates]
                stars += len(row['s'])
                for field, sign in (('item', 'i'), ('keyItem', 'ki')):
                    if node.get(field):
                        row[sign] = node[field].replace('_', ' ')
                if node.get('note'):
                    row['no'] = node['note']
                row['go'] = [label((world, t)) for t in node.get('unlocks') or []]
                row['sg'] = [label((world, t)) for t in node.get('secretUnlocks') or []] + [
                    label((world, p['b'] if p['a'] == node['id'] else p['a'])) for p in file['paths'] if p.get('secretFrom') == node['id']]
            if node['type'] == 'shop':
                row['ow'] = OWNERS.get(node.get('shop'), '')
            row['by'] = opened_by(key)
            other = game.doors.get(key)
            if other:
                here, there = opened_by(key), opened_by(other)
                row['to'] = other[0]
                row['tn'] = other[1]
                if not here:
                    row['by'] = ('desde %s, %s' % (G.code(other[0]), there)) if there else 'nadie: hoy no se abre'
                row['side'] = 'los dos lados' if here and there else 'este lado' if here else 'el otro lado'
                pair = tuple(sorted((key, other)))
                if pair not in [d['p'] for d in doors]:
                    doors.append({'p': pair, 'k': kind, 'a': key, 'b': other, 'oa': here, 'ob': there})
            elif node['type'] in ('warp', 'exit'):
                row['by'] = 'hoy no lleva a ningún sitio'
            rows.append(row)
        pic, base, left, top = picture(world), region.get(world), 0, 0
        doors_here = [r for r in rows if r['k'] not in ('pie', 'cruce')]
        if base and doors_here and (min(r['x'] for r in doors_here) < 0 or min(r['y'] for r in doors_here) < 0):
            # un islote que se sale por la izquierda o por arriba (W2X, la estrella de Scarlet): su dibujo, del mapa principal entero
            left, top = min(0, min(r['x'] for r in doors_here) - 28), min(0, min(r['y'] for r in doors_here) - 28)
            pic = picture('region_main', 2, (base[0] + left, base[1] + top, base[0] + pic['w'], base[1] + pic['h']))
            for r in rows:
                r['x'], r['y'] = r['x'] - left, r['y'] - top
        place = (chart['region'][0] + base[0] * chart['scale'], chart['region'][1] + base[1] * chart['scale']) if base else chart['worlds'][world]
        worlds.append({'id': world, 'code': G.code(world), 'name': names[world], 'pic': pic, 'nodes': rows, 'stars': stars,
                       'x': place[0] + left * chart['scale'], 'y': place[1] - TOP + top * chart['scale'], 'main': bool(base),
                       'paths': [[p['a'], p['b']] for p in file['paths']]})
        total += stars
    seen = {k for k in game.play()[2]}
    lost = sorted(set(game.node) - seen)
    for d in doors:
        d['gray'] = 'world0' in (d['a'][0], d['b'][0])
        del d['p']
    return {'worlds': worlds, 'doors': doors, 'total': total, 'scale': chart['scale'], 'region': {'pic': picture('region_main', 2), 'x': chart['region'][0], 'y': chart['region'][1] - TOP},
            'lost': [{'w': w, 'n': i, 't': label((w, i))} for w, i in lost]}


def main(args):
    data = build()
    with open(TEMPLATE, encoding='utf-8') as f:
        page = f.read()
    text = json.dumps(data, ensure_ascii=False, separators=(',', ':')).replace('</', '<\\/')
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(page.replace('/*DATOS*/null', text))
    levels = sum(1 for w in data['worlds'] for n in w['nodes'] if 's' in n)
    print('docs/MAPA_DE_MUNDOS.html: %d mundos, %d niveles, %d estrellas, %d uniones' % (len(data['worlds']), levels, data['total'], len(data['doors'])))
    if '--abrir' in args:
        webbrowser.open('file:///' + OUT.replace(os.sep, '/'))


if __name__ == '__main__':
    main(sys.argv[1:])
