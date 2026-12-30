"""En que canciones del mapa sirve cada carta, y cuantos bloques y estrellas hay (docs/specs/cards.md, «Cuanto sirve cada una»).

    python tools/card_use.py            tablas por carta y por mundo
    python tools/card_use.py --todas    ademas, cancion a cancion
    python tools/card_use.py --html     docs/CARTAS_Y_BLOQUES.html, el reporte para leerlo
    python tools/card_use.py --json     assets/shared/data/card_songs.json: carta -> canciones donde sirve (backend/Items.idle)

USE se saco del codigo el 25/12/2026 (Cards.on, drainHealth, noHealing, distractionsHidden, autoDodge, badNote, ArrowMods...). Al dar o quitar una
mecanica a una cancion se cambia aqui a mano. Letras: a amarilla, v verde, r roja, z azul, n naranja, m morada, c cafe.
Vale si la carta quita algo de esa cancion; no cuenta lo que solo mueve las flechas de sitio al empezar.
"""
import collections, html, json, random, re, sys
sys.path.insert(0, 'tools')
import world_graph

NAMES = {'a': 'amarilla', 'v': 'verde', 'r': 'roja', 'z': 'azul', 'n': 'naranja', 'm': 'morada', 'c': 'café', 'k': 'negra'}
BLOCK = {'yellow': 'a', 'green': 'v', 'red': 'r', 'blue': 'z', 'orange': 'n', 'purple': 'm', 'brown': 'c', 'black': 'k'}
ORDER = ['world%s' % n for n in list(range(1, 15)) + ['1x', '2x', 's', '3x', 'l']]
# por orden: W1X es el cruce que lleva a W4, y W2X el que lleva a W14
RANK = ['world%s' % n for n in (0, 1, 2, 3, '1x', 4, 5, 6, 7, 8, 9, 10, 11, 12, 's', 13, '2x', 14, 'l', '3x')]
USE = dict(line.split('=') for line in '''
lo-fight=|lo-fight-erect=|parish=|poems-n-thorns=z|weathergirl=vm|chocolate-milk=zv|vanilla-milk=zv|ochame-kinou=|no-party=|ursed=an|bad-day=vrm|high-school-conflict=|red-terror=zm
vamp=z|your-reality=|promenade=v|paracetamol=m|violent=zc|vivacious=zc|godrays=v|flintstone=v
glitcher-(monika-mix)=m|glitcher-2026-ver=m|cutie-mew-mew-magic=m|cat-patella=m|mortal-dash=nm|machine-love=c|space-girl=m|butcher-vanity=m|birdbrain=vm|avulsion=mc
atrocity=c|teto-the-31st=n|execution-clap=c|crucify-(yuri-mix)=v|rot-for-clout=av|bite=n|heatwave=rm|gospel=zv|paranoia=vc|your-demise=rv
mario-sing-and-game-rythm-9=a|kyu-kurarin=m|kyu-kurarin-sekai=m|launch-sequence=a|fight-or-flight=azm|split-dance=m|cornered=m|found-you=n|prey=azc
casanova=m|bake-no-hana=v|bake-no-hana-sekai=v|beathoven-(natsuki-mix)=r|bad-apple=v|bad-apple-sekai=v|worship=z|mondaylovania=rm
last-course=zc|dismantle=m|im-talking-to-you=z|endless-us=zm|endless-jp=zm|rolling-girl=nm|chaos=zc|midnight=vm|silly-billy=znm
barnacles=nc|larping-the-rooms=vr|powerscaling=zn|rempalago=zcm|pop-a-corn=m|static=r
looping-the-rooms=vr|sorry-missclick=nm|tetoris=a|fatality=azm|zavodila=zv|fantasy-girl-01=c|konton-boogie=r|konton-boogie-sekai=r|power-hour=mc|terminated=nm
golden-land=zn|perseverance=mc|miles-de-likes=v|hito-mania=av|abandoned=az|dictator=r|steamunlocked=ar
parasite=z|baumkuchen-end-credits=vn|kinemorto=vm|its-complicated-(sayori-mix)=v|perfect-math=rm|young-girl-a=r|bonetravaganza=v
override=r|override-sekai=r|monitoring=c|monitoring-best-friend-remix=c|ultra-field=rm|trick-or-trouble=rc|lunadial=r|godspeed=nmv
yararara=z|lore=c|medicine=rn|laughing-fit=m|thermal-shock=an|suffering-siblings=za|suffering-siblings-v3=za|blackened=c|shotgun-shell=ac|let-there-be-light=mc|hellbent=znm|broken-reality=zmc
akage-reimagined=zn|no-hero-remix=rz|toxic-gossip-train=av|you-cant-run=rzm|markov=vr|termination=rzmc|ballistic=ac|mesmerizer=m|epiphany-(lyrics)=rz|epiphany=rz|demise=zm|triple-trouble=rzmavc|unbeatable=vrzm
su-vecindad=z|overhead=c|overhead-erect=c|retry-now=vn|the-uprising=n
ego-renegade-boy=av|flowering-night=r|choma=vr|scarlet=rm|too-slow=vzm|ievan-polkka=mc|ievan-polkka-bf-mix=mc|cataclysm=vrzm
so-sorry=ar|mew-4-mew=m|mew-4-mew-(meaner-mix)=m|world-of-chaos=vrm|future-sound=ac
ghost-train=vm|oeea=m|night-of-nights=r|night-of-nights-(classic)=rzm|rabbit-hole=rm|rabbit-hole-metal=rm|hakurei-ii=ar
yourself=zm|dad-battle=vzm|winter-horrorland=vzc|happy-ending=|fate=zmc|gotta-go=zm
'''.replace('\n', '|').strip('|').split('|'))


def worlds():
    """mundo -> [(nodo, cancion, remix o None, estrellas, es interruptor)]"""
    out = {}
    for world in ORDER:
        rows = []
        for node in json.load(open('assets/shared/overworlds/%s.json' % world, encoding='utf-8'))['nodes']:
            switch = 'smw_switch' in (node.get('image') or '')
            if node['type'] == 'level' and (switch or node.get('song')):
                rows.append((node['id'], None if switch else node['song'], node.get('remix'), 1 if switch else 1 + len(node.get('missions') or []), node.get('anim') if switch else None))
                if node.get('nextSong'):  # Fate - Gotta Go: dos canciones en un nodo
                    rows.append((node['id'], node['nextSong'], None, 0, None))
        out[world] = rows
    return out


EFFECT = {'a': ('Los contadores no bajan la mitad de las veces', 'Yellow'), 'v': ('Quita lo que tapa la pantalla', 'Green'), 'r': ('Las notas malas no hacen nada', 'Red'),
          'z': ('El rival no quita vida al cantar', 'Blue'), 'n': ('Donde no se cura, los fallos quitan la mitad', 'Orange'), 'm': ('Las flechas no se mueven', 'Purple'),
          'c': ('Los ataques de ESPACIO se esquivan solos', 'Brown'), 'k': ('Deja pulsar las flechas negras', 'Black')}
COLOR = {'a': '#f2c230', 'v': '#3fbf5c', 'r': '#e5484d', 'z': '#3f8cf2', 'n': '#f08a2c', 'm': '#a066e0', 'c': '#a8703f', 'k': '#777'}


def code(world):
    return {'worldl': 'Lost World', 'worlds': 'Star Road'}.get(world, 'W' + world[5:].upper())


def page(data, blocks, songs, rows):
    names = dict((m[2], m[1]) for m in re.finditer(r'^\| ([^|]+?) \| `([^`]+)` \|', open('docs/CANCIONES.md', encoding='utf-8').read(), re.M))
    chip = lambda c, text: '<i style="background:%s">%s</i>' % (COLOR[c], text)
    clock = lambda ms: '%d:%02d' % divmod(int(ms / 1000), 60)
    out = ['<!DOCTYPE html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Cartas y bloques</title><style>'
           'body{background:#15161c;color:#e8e8ee;font:15px/1.45 system-ui,sans-serif;margin:0 auto;max-width:1000px;padding:20px 16px 60px}h1{font-size:24px;margin:0 0 4px}h2{font-size:18px;margin:34px 0 8px}'
           'p{color:#b6b8c6;margin:6px 0 12px}.w{overflow-x:auto}table{border-collapse:collapse;width:100%}th,td{padding:7px 9px;border-bottom:1px solid #2b2d38;text-align:left;vertical-align:top}'
           'th{color:#9a9db0;font-weight:600;font-size:13px}td.n,th.n{text-align:right;font-variant-numeric:tabular-nums;white-space:nowrap}td.z{color:#565968}i{font-style:normal;color:#111;font-weight:700;'
           'font-size:12px;border-radius:4px;padding:1px 6px;margin:0 4px 4px 0;display:inline-block;white-space:nowrap}small{color:#9a9db0}</style>',
           '<h1>Cartas y bloques</h1><p>%d canciones en el mapa (%d normales y %d remixes), %d bloques en %d canciones y %d estrellas.</p>' % (len(songs), sum(not s[2] for s in songs.values()), sum(s[2] for s in songs.values()),
               sum(len(blocks.get(s, [])) for s in songs), sum(bool(blocks.get(s)) for s in songs), sum(r[3] for world in data.values() for r in world)),
           '<h2>Por carta</h2><p>«Sirve» es que anula algo de esa canción. «Quedan» son las canciones normales en las que sirve y que aún no has jugado al conseguirla, yendo por los mundos en orden.</p><div class="w"><table>'
           '<tr><th>Carta</th><th>Dónde</th><th>Qué hace</th><th class="n">Sirve en</th><th class="n">Solo ella</th><th class="n">Quedan</th><th class="n">Bloques</th><th class="n">Sirve y no tiene bloque</th></tr>']
    for card, world, total, only, left, normal, put, inside, bare in rows:
        out.append('<tr><td>%s</td><td>%s</td><td>%s</td><td class="n">%d <small>(%d %%)</small></td><td class="n">%d</td><td class="n">%.0f de %d</td><td class="n">%d <small>en %d</small></td><td class="n">%d</td></tr>' % (chip(card, NAMES[card].capitalize()), code(world), EFFECT[card][0], total, round(100 * total / len(songs)), only, left, normal, put, inside, bare))
    head = ''.join('<th class="n">%s</th>' % chip(c, NAMES[c][:4].capitalize()) for c in 'avrznmc')
    out.append('</table></div><h2>Por mundo</h2><p>Cada casilla: en cuántas canciones sirve la carta y, después de la barra, cuántos bloques suyos hay.</p><div class="w"><table><tr><th>Mundo</th><th class="n">Canciones</th><th class="n">Estrellas</th><th class="n">Bloques</th>' + head + '</tr>')
    for world, nodes in data.items():
        mine = [s for s in songs if songs[s][0] == world]
        use = collections.Counter(c for s in mine for c in USE[s]); put = collections.Counter(BLOCK[b['color']] for s in mine for b in blocks.get(s, []))
        out.append('<tr><td>%s</td><td class="n">%d</td><td class="n">%d</td><td class="n">%d</td>%s</tr>' % (code(world), len(mine), sum(r[3] for r in nodes), sum(put.values()), ''.join('<td class="n%s">%d / %d</td>' % ('' if use[c] else ' z', use[c], put[c]) for c in 'avrznmc')))
    out.append('</table></div><h2>Canción a canción</h2><p>En los bloques, el segundo en que sale cada uno.</p><div class="w"><table><tr><th>Mundo</th><th>Canción</th><th>Cartas que sirven</th><th>Bloques</th></tr>')
    for song, (world, node, remix) in songs.items():
        times = collections.defaultdict(list)
        for b in sorted(blocks.get(song, []), key=lambda b: b['time']): times[BLOCK[b['color']]].append(clock(b['time']))
        out.append('<tr><td>%s</td><td>%s%s</td><td%s</td><td%s</td></tr>' % (code(world), html.escape(names.get(song, song)), ' <small>remix</small>' if remix else '', '>' + ''.join(chip(c, NAMES[c].capitalize()) for c in USE[song]) if USE[song] else ' class="z">ninguna',
                   '>' + '<br>'.join(chip(c, len(t)) + ' '.join(t) for c, t in times.items()) if times else ' class="z">ninguno'))
    out.append('</table></div></html>')
    open('docs/CARTAS_Y_BLOQUES.html', 'w', encoding='utf-8', newline='\n').write('\n'.join(out))
    print('sin nombre en CANCIONES.md:', [s for s in songs if s not in names])


def main():
    data = worlds()
    blocks = json.load(open('assets/shared/data/song_blocks.json', encoding='utf-8'))
    songs = {song: (world, node, song == remix) for world, rows in data.items() for node, main_song, remix, _, _ in rows for song in (main_song, remix) if song}
    assert set(songs) == set(USE), (set(songs) ^ set(USE))
    for song in songs:
        for block in blocks.get(song, []):
            assert BLOCK[block['color']] in USE[song], (song, block['color'], USE[song])  # un bloque de un color que ahi no sirve
    print('canciones %d (%d normales y %d remixes), estrellas %d' % (len(songs), sum(not s[2] for s in songs.values()), sum(s[2] for s in songs.values()), sum(r[3] for rows in data.values() for r in rows)))
    home = {BLOCK[r[4]]: world for world, rows in data.items() for r in rows if r[4]}
    count = collections.Counter(b for song in songs for b in USE[song])
    placed = collections.Counter(BLOCK[b['color']] for song in songs for b in blocks.get(song, []))
    withb = collections.Counter(c for song in songs for c in {BLOCK[b['color']] for b in blocks.get(song, [])})
    alone = collections.Counter(USE[song] for song in songs if len(USE[song]) == 1)
    # cuantas quedan por jugar al pulsar el interruptor, sin contar los remixes: la media de 30 partidas jugando los mundos por orden (`order`)
    game = world_graph.Game()
    left = collections.defaultdict(list); when = collections.defaultdict(list)
    rng, sung = random.Random(7), {(w, r[0]) for w, rows in data.items() for r in rows if r[1]}
    for _ in range(30):
        done = []
        order(game, rng, done)
        at = {key: i for i, key in enumerate(done)}
        for card, world in home.items():
            spot = at[(world, 'palacio')]
            left[card].append(sum(at[songs[s][:2]] > spot for s in songs if not songs[s][2] and card in USE[s])); when[card].append(sum(k in sung for k in done[:spot]))
    print('%-9s %-7s %9s %8s %6s %8s %9s %12s %14s' % ('carta', 'mundo', 'canciones', '%', 'unica', 'bloques', 'en cuantas', 'ya jugadas', 'quedan (norm.)'))
    rows = []
    for card in 'avrznmck':
        total = sum(card in USE[s] and not songs[s][2] for s in songs)
        mean = lambda values: sum(values) / len(values) if values else 0
        print('%-9s %-7s %9d %7d%% %6d %8d %9d %12.0f %8.1f de %d' % (NAMES[card], home[card], count[card], round(100 * count[card] / len(songs)), alone[card], placed[card], withb[card], mean(when[card]), mean(left[card]), total))
        rows.append((card, home[card], count[card], alone[card], mean(left[card]), total, placed[card], withb[card], sum(card in USE[s] and not any(BLOCK[b['color']] == card for b in blocks.get(s, [])) for s in songs)))
    if '--html' in sys.argv: return page(data, blocks, songs, rows)
    none = [s for s in songs if not USE[s]]
    print('sin ninguna carta util: %d: %s' % (len(none), ', '.join(none)))
    print('\n%-8s %5s %5s %5s   %s   | bloques %s' % ('mundo', 'canc', 'estr', 'bloq', ' '.join('%3s' % NAMES[c][:3] for c in 'avrznmc'), ' '.join('%3s' % NAMES[c][:3] for c in 'avrznmc')))
    for world, rows in data.items():
        mine = [s for s in songs if songs[s][0] == world]
        use = collections.Counter(c for s in mine for c in USE[s]); put = collections.Counter(BLOCK[b['color']] for s in mine for b in blocks.get(s, []))
        print('%-8s %5d %5d %5d   %s   |         %s' % (world, len(mine), sum(r[3] for r in rows), sum(put.values()), ' '.join('%3d' % use[c] for c in 'avrznmc'), ' '.join('%3d' % put[c] for c in 'avrznmc')))
    if '--todas' in sys.argv:
        for song, (world, node, remix) in songs.items():
            print('%-8s %-16s %-32s %-28s %s' % (world, node, song + (' (remix)' if remix else ''), ', '.join(NAMES[c] for c in USE[song]) or '-', ' '.join('%s %d' % (NAMES[BLOCK[k]], v) for k, v in collections.Counter(b['color'] for b in blocks.get(song, [])).items())))


def order(game, rng, out):
    """Una partida por orden: agota el mundo en el que esta (secretos incluidos) y luego va al primero de RANK que tenga algo abierto."""
    done, seen, here = set(), {world_graph.START[0]}, world_graph.START
    while True:
        found = game.reach(here, done, seen)
        seen |= {k[0] for k in found}
        found = game.reach(here, done, seen)
        left = sorted(game.to_do(found, done) - done)
        if not left: return
        near = [k for k in left if k[0] == here[0]] or [k for k in left if k[0] == min(left, key=lambda k: RANK.index(k[0]))[0]]
        pick = rng.choice(near)
        done.add(pick)
        here = (pick[0], pick[1].replace(world_graph.SECRET, ''))
        if pick == here: out.append(here)


def write_json():
    """Que canciones aprovechan cada carta: los objetos que prestan una avisan en el menu previo donde no sirven."""
    names = {letter: color for color, letter in BLOCK.items()}
    # dos canciones seguidas en un nodo se miran por la primera, que es la del menu previo
    use = {song: set(USE[song]) for song in USE}
    use['fate'] |= use['gotta-go']
    rows = ['\t"%s": %s' % (names[card], json.dumps(sorted(song for song in use if card in use[song]))) for card in 'avrznmck']
    open('assets/shared/data/card_songs.json', 'w', encoding='utf-8', newline='\n').write('{\n' + ',\n'.join(rows) + '\n}\n')
    print({names[card]: sum(card in use[song] for song in use) for card in 'avrznmck'})


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    if '--json' in sys.argv: write_json()
    else: main()
