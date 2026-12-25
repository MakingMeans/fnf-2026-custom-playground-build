"""Las pistas de los tenderos (docs/specs/world-map.md): saca la tabla de docs/PLAN_MAPA_Y_EVENTOS.md a assets/shared/data/overworld_hints.json
y pone en cada tienda la fila y las frases de cuando no queda ninguna. Se puede repetir: no pisa las frases que ya esten."""
import json
import re

ROWS = {'gaster': 'SECRETS', 'femme': 'Rumors', 'tetoling': 'Gossip!', 'phanes': 'Spoilers'}
SHOPS = {'gaster': 'gaster_w3', 'femme': 'gaster_w5', 'tetoling': 'gaster_w6', 'phanes': 'gaster_w8'}
NONE = {'gaster': 'NOTHING LEFT.\nSTOP ASKING.', 'femme': 'Dry, sugar.\nYou drank it all.', 'tetoling': 'Nothing left!\nI checked every pocket!',
        'phanes': "That's all, folks!\nNo more secrets tonight!"}
FURTHER = {'gaster': 'GO FURTHER.\nTHEN ASK.', 'femme': 'Come back better travelled,\nsugar.', 'tetoling': 'Go see more places first!',
           'phanes': 'Stay tuned!\nExplore more!'}

hints = []
for line in open('docs/PLAN_MAPA_Y_EVENTOS.md', encoding='utf-8'):
    cells = [c.strip() for c in line.strip().strip('|').split('|')]
    if len(cells) != 5 or cells[1] not in ('Gaster', 'Femme', 'Tetoling', 'Spongephanes'):
        continue
    world, node = re.findall(r'`([^`]+)`', cells[2])
    texts = re.findall(r'`([^`]+)`', cells[4])
    hints.append({'id': cells[0].strip('`'), 'owner': {'Spongephanes': 'phanes'}.get(cells[1], cells[1].lower()), 'world': world, 'node': node, 'to': re.findall(r'`([^`]+)`', cells[3])[0],
                  'lines': ['\n'.join(texts[i:i + 2]) for i in range(0, len(texts), 2)]})
assert len(hints) == 10, len(hints)
for h in hints:
    ids = {n['id']: n for n in json.load(open('assets/shared/overworlds/%s.json' % h['world'], encoding='utf-8'))['nodes']}
    assert h['node'] in ids and h['to'] in ids, h
    print(h['id'], h['owner'], ids[h['node']].get('name') or ids[h['node']].get('song'), '->', h['to'], ids[h['to']]['type'], h['lines'])
with open('assets/shared/data/overworld_hints.json', 'w', encoding='utf-8', newline='\n') as f:
    json.dump({'hints': hints}, f, ensure_ascii=False, indent='\t')
    f.write('\n')
for owner, shop in SHOPS.items():
    path = 'assets/shared/data/gaster_shop/%s.json' % shop
    raw = open(path, encoding='utf-8', newline='').read()
    data = json.loads(raw)
    data['words'].setdefault('hints', ROWS[owner])
    data['lines'].setdefault('hints_none', [{'text': NONE[owner]}])
    data['lines'].setdefault('hints_further', [{'text': FURTHER[owner]}])
    text = json.dumps(data, ensure_ascii=False, indent='\t') + '\n'
    with open(path, 'w', encoding='utf-8', newline='') as f:
        f.write(text.replace('\n', '\r\n') if '\r\n' in raw else text)
