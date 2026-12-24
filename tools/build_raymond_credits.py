"""Los creditos del final de Raymond (24/12/2026, provisionales): data/raymond/credits.json. python tools/build_raymond_credits.py
Los mods y cuantas canciones hay de cada uno salen de data/freeplay.json; lo demas, de aqui. Cada linea: ["titulo" | "nombre" | "nota" | "ella", texto]."""
import collections, json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, 'assets', 'shared', 'data')
songs = json.load(open(os.path.join(DATA, 'freeplay.json'), encoding='utf-8'))
count = collections.Counter(v['mod'] for v in songs['songs'].values() if isinstance(v, dict) and 'mod' in v)

out = []
def part(title, *names):
    out.append(['title', title])
    for n in names: out.append(['note', n[1:]] if n.startswith('~') else ['name', n])

part('A GAME MADE BY', 'MakingMeans', '~and a friend who has to play all of it')
part('BUILT ON', 'Psych Engine', '~by Shadow Mario and Riveren', "Friday Night Funkin'", '~by The Funkin\' Crew')
out.append(['ella', 'Built ON? I live here. Say it properly.'])
out.append(['title', '%d SONGS FROM' % sum(count.values())])
for mod, n in sorted(count.items(), key=lambda x: (-x[1], x[0].lower())):
    out += [['name', mod], ['note', '%d song%s' % (n, '' if n == 1 else 's')]]
out.append(['ella', 'I liked the ones where you died.'])
part('WORLDS AND THINGS FROM', 'Super Mario World', '~by Nintendo', 'UNDERTALE', '~by Toby Fox', 'Touhou Project', '~by Team Shanghai Alice',
     'Touhou 12.3 and 13.5', '~by Twilight Frontier', 'touhou-tales', '~by Nyux')
part('SHRINE MAIDENS', 'Reimu Hakurei', 'Marisa Kirisame')
part('AND', 'Raymond', '~as herself')
out.append(['ella', 'Read that last one again.'])
out.append(['end', ''])
json.dump({'lines': out}, open(os.path.join(DATA, 'raymond', 'credits.json'), 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent='\t')
print(len(out), 'lineas')
