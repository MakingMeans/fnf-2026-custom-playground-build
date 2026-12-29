"""Para que canciones sirve cada objeto de las tiendas y cuales tiene cerca cada una (29/12/2026, docs/specs/shops.md, «Que vende cada una»).

    python tools/shop_use.py               lo que vende hoy cada tienda, con las canciones de alrededor en que sirve
    python tools/shop_use.py --medidas     cuantas canciones hay cerca de cada tienda para cada objeto
    python tools/shop_use.py --reparto     el mejor reparto con esas medidas (cada objeto, donde mas sirve; seis o siete por tienda)
    python tools/shop_use.py --tabla       la tabla de la spec

«Cerca» son los mundos a los que se llega sin cruzar mas de uno (el suyo cuenta 1; los de al lado, 0,75; los siguientes, 0,35). Lo que sirve sale de las mecanicas
(`data/freeplay.json`), de las misiones de cada nodo (`overworlds/*.json`) y de las notas del chart. Al dar o quitar una mecanica, cambia solo.
"""
import collections, glob, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from card_use import code

SHOPS = {'gaster_w3': ('world3', 'Gaster (W3 y W0)'), 'gaster_w5': ('world5', 'Infemme (W5)'), 'gaster_w6': ('world6', 'Tetoling (W6)'), 'gaster_w8': ('world8', 'Spongephanes (W8)')}
WORLDS = ['world%s' % n for n in list(range(1, 15)) + ['1x', '2x', '3x', 'l', 's']]
WEIGHT = {0: 1, 1: 0.75, 2: 0.35}
# en todas (el, 29/12/2026, «Seis fijos»), con el hueco de carta; lo que no es para una cancion; y lo que se vende una sola vez
FIXED = ['super_mushroom', 'one_up', 'p_balloon', 'starman', 'star_shard', 'skip_ticket']
OWN_LIFE = {'ursed', 'mario-sing-and-game-rythm-9', 'prey', 'hakurei-ii', 'so-sorry'}  # la barra no es la vida (itemHealRate 0, o 12 HP)


def read(path):
    with open(os.path.join(ROOT, path), encoding='utf-8') as f:
        return json.load(f)


def slug(name):
    return name.lower().replace(' ', '-')


def player_notes(song):
    """[(ms, dura)] de BF en el chart dificil."""
    files = [f for f in glob.glob(os.path.join(ROOT, 'assets', '*', '**', 'data', song, song + '*.json'), recursive=True) + glob.glob(os.path.join(ROOT, 'assets', 'shared', 'data', song, song + '*.json'))
             if 'events' not in os.path.basename(f)]
    hard = [f for f in files if f.endswith('-hard.json')] or files
    if not hard:
        return []
    with open(sorted(hard)[0], encoding='utf-8') as f:
        data = json.load(f)
    new = str(data.get('format', '')).startswith('psych_v1')
    if isinstance(data.get('song'), dict):
        data = data['song']
        new = str(data.get('format', '')).startswith('psych_v1')
    out = []
    for section in data['notes']:
        for note in section.get('sectionNotes') or []:
            if not isinstance(note[1], (int, float)) or note[1] < 0 or note[1] > 7:
                continue
            if (note[1] < 4) if new else ((note[1] < 4) == bool(section.get('mustHitSection'))):
                out.append((note[0], note[2] if len(note) > 2 and isinstance(note[2], (int, float)) else 0))
    return sorted(set(out))


def songs():
    """cancion -> lo que se sabe de ella, solo las de un nodo."""
    info, out = read('assets/shared/data/freeplay.json')['songs'], {}
    for world in WORLDS:
        for node in read('assets/shared/overworlds/%s.json' % world)['nodes']:
            if not node.get('song') or node['song'].startswith('tutorial'):  # los interruptores
                continue
            song = slug(node['song'])
            data, notes = info.get(song, {}), player_notes(song)
            last = notes[-1][0] if notes else 0
            out[song] = {'name': node['song'], 'world': world, 'level': data.get('difficulty') or 0, 'seconds': data.get('length') or 0, 'mechanics': data.get('mechanics') or [],
                         'missions': [m if isinstance(m, str) else m.get('type', '') for m in node.get('missions') or []], 'raw': json.dumps(node.get('missions') or []),
                         'notes': len(notes), 'holds': sum(n[1] > 0 for n in notes), 'last30': sum(n[0] > last - 30000 for n in notes)}
    return out


def has(song, *words):
    return any(word.lower() in m.lower() for m in song['mechanics'] for word in words)


def useful(key, s):
    """Los objetos que en esa cancion sirven de verdad."""
    out, own = set(), key in OWN_LIFE
    drains = has(s, 'health drain', 'power drain', 'drains health', 'weak healing', 'burning screen', 'health hits', 'half health') and not own
    dry = has(s, 'no healing', 'no-heal', 'only holds heal', 'only the pills', 'health frozen') and not own
    kinds = s['missions']
    if drains and s['level'] <= 5: out.add('green_tea')
    if drains and s['level'] >= 5: out |= {'hot_tea', 'fire_flower'}
    if (drains or 'combo' in kinds) and not own: out.add('red_berry')
    heavy = has(s, 'misses x2', 'health hits') or dry
    if heavy and s['level'] <= 5: out.add('plaster')
    if heavy and s['level'] >= 5: out.add('iron_plate')
    if not own and (dry or any(k in ('health', 'steady') for k in kinds)): out.add('energy_drink')
    if any(k in ('misses', 'fc', 'sloppy') for k in kinds): out.add('eraser')
    if 'combo' in kinds: out |= {'note_block', 'pink_berry'}
    if s['holds'] >= 100 or 'holds' in kinds or has(s, 'heavy holds', 'only holds heal'): out.add('cape_feather')
    rate = s['notes'] / max(1, s['seconds'])
    if rate >= 4: out.add('p_switch')
    if s['last30'] >= 150: out.add('gray_p_switch')
    if s['seconds'] <= 130: out.add('green_berry')
    if s['seconds'] >= 240: out.add('lucky_penny')
    if s['seconds'] >= 300 or 'gold_coin' in s['raw']: out.add('gold_coin')
    if s['level'] <= 3 and s['seconds'] >= 180: out.add('two_faced_coin')
    if 'skull' in s['raw'] or s['level'] <= 2: out.add('skull')
    if has(s, 'at the end', 'broken hud', 'blackouts', 'video covers', 'closing darkness'): out.add('pocket_watch')
    if s['level'] <= 3: out.add('yoshi_egg')
    if s['level'] >= 7: out.add('plan_c')
    if len(kinds) >= 2 and s['level'] >= 5: out.add('r_key')
    if s['notes'] >= 840: out.add('twitter_old')
    return out


def distances(start):
    near = collections.defaultdict(set)
    for world in WORLDS:
        for node in read('assets/shared/overworlds/%s.json' % world)['nodes']:
            if node.get('world') in WORLDS:
                near[world].add(node['world'])
                near[node['world']].add(world)
    out, queue = {start: 0}, [start]
    for world in queue:
        for other in sorted(near[world]):
            if other not in out:
                out[other] = out[world] + 1
                queue.append(other)
    return out


def measure():
    """objeto -> tienda -> (puntos, [canciones de alrededor en que sirve, las mas cercanas primero])"""
    data, out = songs(), collections.defaultdict(dict)
    uses = {key: useful(key, s) for key, s in data.items()}
    for shop, (world, _) in SHOPS.items():
        far = distances(world)
        for item in sorted(set().union(*uses.values())):
            mine = sorted((far[data[k]['world']], k) for k in data if item in uses[k] and far.get(data[k]['world'], 9) in WEIGHT)
            out[item][shop] = (sum(WEIGHT[d] for d, _ in mine), [(k, d) for d, k in mine])
    return out, data, uses


def sold():
    items = read('assets/shared/data/gaster_shop/items.json')['items']
    return {shop: [i for i in items if i.get('shop') is None or shop in (i['shop'] if isinstance(i['shop'], list) else [i['shop']])] for shop in SHOPS}


def main():
    table, data, uses = measure()
    names = read('assets/shared/data/descriptions.json')['items']
    with open(os.path.join(ROOT, 'docs', 'CANCIONES.md'), encoding='utf-8') as f:
        titles = {m[2]: m[1] for m in re.finditer(r'^\| ([^|]+?) \| `([^`]+)` \|', f.read(), re.M)}
    if '--medidas' in sys.argv:
        print('%-16s' % 'objeto' + ''.join('%22s' % s for s in SHOPS) + '   total')
        for item, row in sorted(table.items()):
            print('%-16s' % item + ''.join('%14.2f (%3d)  ' % (row[s][0], len(row[s][1])) for s in SHOPS) + '%6d' % sum(item in u for u in uses.values()))
        return
    if '--reparto' in sys.argv:
        from scipy.optimize import linear_sum_assignment
        items, seats = sorted(table), [s for s in SHOPS for _ in range(6)]
        score = lambda i, s: table[i][s][0] / max(0.01, max(table[i][t][0] for t in SHOPS))  # cada uno, contra lo mejor que tiene: si no, los que sirven en todo mandan
        rows, cols = linear_sum_assignment([[-score(i, s) for s in seats] for i in items])
        for shop in SHOPS:
            print(SHOPS[shop][1] + ': ' + ', '.join('%s (%.2f)' % (items[r], score(items[r], shop)) for r, c in zip(rows, cols) if seats[c] == shop))
        return
    for shop, goods in sold().items():
        print('\n### ' + SHOPS[shop][1] + ('\n\n| Objeto | Precio | Star power | Para qué canciones de alrededor |\n|---|---|---|---|' if '--tabla' in sys.argv else ''))
        for item in goods:
            if item['id'] in FIXED or item['id'] == 'card_pocket' or item['id'].startswith('outfit_'):
                continue
            near = table.get(item['id'], {}).get(shop, (0, []))[1]
            text = ', '.join('%s (%s)' % (titles.get(k, data[k]['name']), code(data[k]['world'])) for k, _ in near[:6]) + (' y %d más' % (len(near) - 6) if len(near) > 6 else '') if near else 'No es para una canción'
            name = names[item['id']][0] if item['id'] in names else item['name']
            print(('| %s | %d | %s | %s |' if '--tabla' in sys.argv else '%-18s %5d %4s  %s') % (name, item['price'], item.get('stars', '—' if '--tabla' in sys.argv else ''), text))


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    main()
