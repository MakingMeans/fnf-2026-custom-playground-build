"""Datos de las mecanicas propias de W10 en adelante (24/12/2026), medidos en el chart. Escribe:
  assets/shared/data/song_extras.json   notas malas, avisos y tramos de cada cancion (las leen las clases de source/states/stages/extras/)
  assets/shared/data/song_blocks.json   anade los bloques «!» de las canciones que todavia no tienen (las que ya estan, ni se miran)
Uso: python -B tools/song_extras.py [--ver]   (--ver: solo ensena lo que saldria)
Las notas malas van en un carril con sitio (240 ms libres a cada lado), a la vez que una nota suelta y fuera de las rafagas; los bloques, en un carril
libre a 350 ms, lo mas cerca posible del segundo pedido. La semilla es fija: siempre sale lo mismo.
"""
import json
import os
import random
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHARTS = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'data')
DATA = os.path.join(ROOT, 'assets', 'shared', 'data')
charts = {}


def chart(song):
    """[(ms, mia, larga, carril, tipo)] y [(ms del paso n)] del chart mas dificil."""
    if song in charts:
        return charts[song]
    folder = os.path.join(CHARTS, song)
    names = [f for f in os.listdir(folder) if f.endswith('.json') and f.startswith(song)]
    data = json.load(open(os.path.join(folder, sorted(names, key=lambda f: ('erect' in f, 'hard' not in f))[0]), encoding='utf-8'))
    if isinstance(data.get('song'), dict):
        data = data['song']
    v1 = 'psych_v1' in str(data.get('format', ''))
    notes, bars, bpm, ms = [], [], data['bpm'], 0.0
    for section in data['notes']:
        if section.get('changeBPM'):
            bpm = section['bpm']
        beats = section.get('sectionBeats') or 4
        bars.append((ms, 15000 / bpm, int(beats * 4)))
        ms += beats * 60000 / bpm
        for n in section['sectionNotes']:
            if n[1] < 0:
                continue
            mine = (n[1] < 4) if v1 else ((n[1] < 4) == bool(section['mustHitSection']))
            hold = n[2] if isinstance(n[2], (int, float)) else 0
            notes.append((float(n[0]), mine, float(hold), int(n[1]) % 4, n[3] if len(n) > 3 and isinstance(n[3], str) else ''))
    notes.sort()
    charts[song] = (notes, bars)
    return charts[song]


def mine(song):
    return [n for n in chart(song)[0] if n[1]]


def step(song, number):
    """El ms del paso `number`, con los cambios de tempo."""
    done = 0
    for start, length, steps in chart(song)[1]:
        if number < done + steps:
            return start + (number - done) * length
        done += steps
    start, length, steps = chart(song)[1][-1]
    return start + (number - done + steps) * length


def block(song, want, taken=(), span=4000):
    """Sitio para un bloque cerca de `want` (ms): (ms, carril)."""
    m = mine(song)
    ts = sorted({n[0] for n in m})
    out = []
    for t in ts + [(a + b) / 2 for a, b in zip(ts, ts[1:]) if b - a < 1200]:
        if abs(t - want) > span:
            continue
        if not any(t - 1300 <= n[0] < t - 40 for n in m) or not any(t + 40 < n[0] <= t + 1300 for n in m):
            continue
        for lane in range(4):
            if any(n[3] == lane and n[0] - 350 <= t <= n[0] + n[2] + 350 for n in m) or any(q == lane and abs(b - t) < 500 for b, q in taken):
                continue
            out.append((abs(t - want) + sum(1 for n in m if abs(n[0] - t) <= 500) * 60, round(t, 1), lane))
    if out:
        return min(out)[1:]
    if span > 20000:
        raise SystemExit('%s: sin sitio para un bloque en %.1f s' % (song, want / 1000))
    return block(song, want, taken, span * 1.6)


def traps(song, gap, seed, avoid=(), only=None, dense=7, free=240):
    """Notas malas cada `gap` ms mas o menos. `avoid` y `only`: tramos [desde, hasta] en segundos."""
    m = mine(song)
    rnd = random.Random(seed)
    blocks = [(b['time'], b['lane']) for b in BLOCKS_NOW.get(song, [])]
    out, last, lane = [], -1e9, -1
    for n in m:
        t = n[0]
        if t - m[0][0] < 6000 or m[-1][0] - t < 1500 or t - last < gap * rnd.uniform(.8, 1.25):
            continue
        if any(a * 1000 <= t <= b * 1000 for a, b in avoid) or (only and not any(a * 1000 <= t <= b * 1000 for a, b in only)):
            continue
        if sum(1 for o in m if abs(o[0] - t) < 60) > 1 or sum(1 for o in m if abs(o[0] - t) <= 500) > dense:
            continue
        if not any(t - 900 <= o[0] < t - 60 for o in m) or not any(t + 60 < o[0] <= t + 900 for o in m):
            continue
        lanes = [l for l in range(4) if not any(o[3] == l and (abs(o[0] - t) <= free or o[0] - free <= t <= o[0] + o[2] + free) for o in m)
                 and not any(q == l and abs(b - t) < 500 for b, q in blocks)]
        if not lanes:
            continue
        lane = rnd.choice([l for l in lanes if l != lane] or lanes)
        out.append([round(t), lane])
        last = t
    return out


# las azules de Konton Boogie: el sitio que tenian los pinchos hasta el 30/12/2026 (.claude/lineas/mundos/trampas.py)
KONTON = [[6711, 0], [9408, 3], [12000, 2], [14303, 0], [17013, 2], [20039, 0], [31237, 3], [34066, 2], [36895, 0], [39316, 1], [42329, 3],
          [45263, 2], [48671, 0], [51500, 3], [54658, 2], [57500, 3], [61250, 1], [64789, 3], [67237, 0], [70487, 3], [73250, 3], [75671, 2],
          [78750, 1], [91921, 0], [94421, 2], [97224, 3], [100447, 0], [102961, 3], [106737, 2], [109237, 3], [112434, 1], [116461, 3], [118882, 1],
          [122211, 3], [125039, 1], [127579, 0], [130461, 1]]
KONTON_SEKAI = [[7079, 0], [9776, 3], [11921, 1], [14671, 0], [17079, 1], [20145, 3], [26526, 0], [29013, 1], [31579, 2], [34487, 3], [37132, 1],
                [39382, 0], [41829, 0], [44882, 3], [47829, 3], [50500, 1], [52908, 3], [55908, 0], [58605, 3], [60803, 0], [63158, 1], [65776, 3],
                [68211, 0], [70961, 2], [73711, 3], [76763, 1], [79276, 2], [82395, 3], [85316, 1], [87500, 3], [90474, 0], [93474, 1], [96079, 0],
                [98618, 3], [101566, 2], [104224, 0], [106789, 3]]


def orange(song, gap, blue, seed=7):
    """Notas de BF que pasan a naranjas (no se pueden fallar), una cada `gap` ms mas o menos: sueltas, sin ser largas, fuera de las rafagas y a mas de
    0,5 s de una azul, para que se lean de una en una (Konton Boogie, 30/12/2026)."""
    m = mine(song)
    rnd = random.Random(seed)
    blocks = [(b['time'], b['lane']) for b in BLOCKS_NOW.get(song, [])]
    out, last = [], -1e9
    for n in m:
        t = n[0]
        if t - m[0][0] < 3000 or m[-1][0] - t < 1500 or t - last < gap * rnd.uniform(.8, 1.25) or n[2] > 0 or n[4]:
            continue
        if any(abs(b[0] - t) < 500 for b in blue) or any(abs(b - t) < 500 for b, _ in blocks):
            continue
        if sum(1 for o in m if abs(o[0] - t) < 60) > 1 or sum(1 for o in m if abs(o[0] - t) <= 500) > 7:
            continue
        out.append([round(t), n[3]])
        last = t
    return out


def quiet(song, wants, room=0.0, span=2500):
    """El momento con menos notas mias alrededor (de 300 ms antes a `room` despues) cerca de cada segundo pedido, en ms."""
    m = mine(song)
    out = []
    for want in wants:
        best = min(range(int(want * 1000 - span), int(want * 1000 + span), 50),
                   key=lambda t: (sum(1 for n in m if t - 300 <= n[0] + n[2] and n[0] <= t + room * 1000), abs(t - want * 1000)))
        out.append(best)
    return out


def beats(song, wants):
    """Los pulsos mas cercanos a esos segundos, en ms."""
    out = []
    for want in wants:
        out.append(round(min((step(song, 4 * k) for k in range(4000)), key=lambda t: abs(t - want * 1000))))
    return out


def spaces(song, gap, zones=None, grid=4, room=140):
    """Notas de ESPACIO: en el pulso, sin otra nota mia a menos de `room` ms (una a la vez, si). `zones`: solo ahi (segundos)."""
    m = [n[0] for n in mine(song)]
    out, k = [], 0
    while True:
        t = step(song, k * grid)
        k += 1
        if t > m[-1] - 1500:
            return out
        if t < m[0] + 4000 or (zones and not any(a * 1000 <= t <= b * 1000 for a, b in zones)) or (out and t - out[-1] < gap):
            continue
        near = [abs(x - t) for x in m if abs(x - t) < room]
        if any(x > 25 for x in near) or len(near) > 1:
            continue
        out.append(round(t))


def backbeat(song, choruses, bar=4, clap=3, fill=2.5, room=140):
    """Palmas en la caja, una por compas (30/12/2026, Future Sound: el usuario pidio colocarlas mejor, como las de Fantasy Girl 01). `choruses`: de que
    compas a cual; `clap`: el pulso del compas donde suena; `fill`: el del ultimo de cada cuatro, que lleva un redoble. Solo si cabe: a la vez que una
    nota suelta mia, si; pegada a otra, no."""
    m = [n[0] for n in mine(song)]
    out = []
    for first, last in choruses:
        for i in range(first, last):
            t = step(song, 4 * (i * bar + (fill if (i - first) % 4 == 3 else clap)))
            near = [abs(x - t) for x in m if abs(x - t) < room]
            if len(near) < 2 and not any(x > 25 for x in near):
                out.append(round(t))
    return out


def snares(song, choruses, bar=8, room=140):
    """Fantasy Girl 01 (30/12/2026, el usuario: que encajen con la cancion, el chart y la palmada). La caja suena en los contratiempos del compas de
    2,4 s (los pasos 2, 6, 10 y 14, medido); las de antes caian en el 5 y el 13, donde no suena. Una por compas, en la ultima caja (o en la de antes, si
    ahi no cabe) y, en uno de cada dos, tambien la segunda. Solo si cabe: a la vez que una nota suelta mia, si; pegada a otra, no."""
    m = [n[0] for n in mine(song)]

    def fits(t):
        near = [abs(x - t) for x in m if abs(x - t) < room]
        return len(near) < 2 and not any(x > 25 for x in near)
    out = []
    for first, last in choruses:
        for i in range(first, last):
            at = lambda beat: step(song, 4 * (i * bar + beat))
            here = [next((b for b in (7, 5) if fits(at(b))), None)]
            if (i - first) % 2 == 1:
                here.insert(0, next((b for b in (3, 1) if fits(at(b))), None))
            out += [round(at(b)) for b in here if b is not None]
    return out


def singing(song, every, first, last, notes=8):
    """Momentos con bastantes notas mias en los tres segundos que siguen, cada `every` segundos mas o menos."""
    m = [n[0] / 1000 for n in mine(song)]
    out, t = [], first
    while t < last:
        if sum(1 for x in m if t <= x < t + 3) >= notes:
            out.append(round(t * 1000))
            t += every
        else:
            t += .5
    return out


def every_note(song, each):
    """Una de cada `each` notas mias (sin las largas), en ms."""
    m = sorted({int(n[0] + .5) for n in mine(song) if n[2] <= 0})
    return m[3::each]


ms = lambda *seconds: [round(s * 1000) for s in seconds]
sec = lambda *zones: [[round(a * 1000), round(b * 1000)] for a, b in zones]

# --------------------------------------------------------------------------- bloques: {cancion: (color, segundos)...}
BLOCKS = {
    # W10
    'golden-land': [('orange', 70.0)],
    'perseverance': [('brown', 192)],
    'miles-de-likes': [('green', 21.3), ('green', 266.4)],
    'hito-mania': [('yellow', 50), ('yellow', 92)],
    'abandoned': [('yellow', 136)],
    'dictator': [('red', 66), ('red', 124)],
    'steamunlocked': [('yellow', 120), ('yellow', 250)],
    # W11
    'parasite': [('blue', 58)],
    'baumkuchen-end-credits': [('orange', 63)],
    'kinemorto': [('green', 17.6), ('purple', 56), ('purple', 105.5)],
    'its-complicated-(sayori-mix)': [('green', 96)],
    'perfect-math': [('red', 30)],
    'young-girl-a': [('red', 75)],
    'bonetravaganza': [('green', 41), ('green', 97), ('green', 318)],
    # W12
    'override': [('red', 45)],
    'monitoring': [('brown', 28.5), ('brown', 113)],
    'ultra-field': [('red', 31), ('red', 88)],
    'trick-or-trouble': [('red', 151), ('red', 164), ('brown', 328), ('brown', 420)],
    'lunadial': [('red', 12), ('red', 84)],
    'godspeed': [('orange', 60), ('orange', 170), ('orange', 290)],
    # W13
    'yararara': [('blue', 113)],
    'lore': [('brown', 33), ('brown', 120)],
    'medicine': [('orange', 30), ('red', 74)],
    'laughing-fit': [('purple', 83)],
    'thermal-shock': [('yellow', 72), ('orange', 103), ('yellow', 160)],
    'suffering-siblings': [('blue', 155), ('blue', 262)],
    'blackened': [('brown', 99), ('brown', 192)],
    'shotgun-shell': [('yellow', 62), ('brown', 84)],
    'hellbent': [('blue', 46), ('orange', 128), ('blue', 166)],
    'broken-reality': [('blue', 57), ('purple', 84), ('blue', 298), ('purple', 320)],
    # W14
    'akage-reimagined': [('blue', 59.5), ('orange', 66), ('blue', 122)],  # los golpes: de 60,3 a 69,7 y en 124
    'no-hero-remix': [('red', 28), ('blue', 76)],
    'toxic-gossip-train': [('yellow', 60), ('yellow', 118)],
    'you-cant-run': [('red', 92), ('red', 136)],
    'markov': [('red', 62), ('red', 152)],
    'termination': [('brown', 47), ('purple', 89), ('purple', 106), ('brown', 210)],
    'ballistic': [('yellow', 50), ('brown', 76), ('yellow', 114)],
    'mesmerizer': [('purple', 42), ('purple', 122)],
    'epiphany': [('red', 50), ('red', 118)],
    'demise': [('purple', 65), ('purple', 147)],  # antes del segundo y del cuarto pisoton
    'triple-trouble': [('red', 178), ('blue', 252), ('red', 282), ('blue', 400), ('red', 470)],
    'unbeatable': [('green', 508), ('red', 534), ('blue', 562), ('purple', 590)],
    # W1X
    'su-vecindad': [('blue', 50), ('blue', 108)],
    'retry-now': [('orange', 65)],
    'the-uprising': [('orange', 182)],
    'overhead': [('brown', 79)],
    # W2X
    'ego-renegade-boy': [('yellow', 112)],
    'flowering-night': [('red', 78), ('red', 92)],
    'choma': [('red', 116.8), ('green', 228), ('red', 301.4)],  # antes de las notas de Sans, de la tinta y de todo junto (29/12/2026)
    'scarlet': [('red', 22), ('red', 56), ('red', 92)],
    'ievan-polkka': [('brown', 48), ('purple', 83)],
    'too-slow': [('purple', 120)],
    'cataclysm': [('purple', 34), ('blue', 178), ('green', 214), ('red', 236)],
    # Lost World
    'ghost-train': [('green', 42), ('green', 104)],
    'oeea': [('purple', 36), ('purple', 78)],
    'night-of-nights': [('red', 60), ('red', 97), ('red', 114)],
    'rabbit-hole': [('red', 58), ('red', 112)],
    'hakurei-ii': [('red', 104), ('red', 268)],
}
BLOCKS_NOW = json.load(open(os.path.join(DATA, 'song_blocks.json'), encoding='utf-8'))


def place_blocks():
    new = {}
    for song, wanted in BLOCKS.items():
        if song in BLOCKS_NOW:
            continue
        taken = []
        for color, second in wanted:
            taken.append(block(song, second * 1000, taken))
        new[song] = [{'time': t, 'lane': lane, 'color': color} for (t, lane), (color, _) in zip(taken, wanted)]
        BLOCKS_NOW[song] = new[song]
    return new


def pages(*list):
    """Hojas para calcar: de, a (s) y el dibujo (tools/build_sketches.py)."""
    return [[round(a * 1000), round(b * 1000), name] for a, b, name in list]


def extras():
    EYES = beats('monitoring', (13, 31, 45.5, 60, 74, 88, 103, 116, 135.5, 147.5, 158))
    return {
        # W10. Desde que Mario se vuelve malo (0:45), un rato de cada estrofa
        'golden-land': {'noHeal': sec((47.6, 56), (71, 79.5), (94, 102), (119.3, 126.5))},
        # W11
        'baumkuchen-end-credits': {'noHeal': sec((0, 14.2), (62, 77), (137, 141.6))},  # las partes grises del video
        'its-complicated-(sayori-mix)': {'clouds': beats('its-complicated-(sayori-mix)', (28, 38, 47, 56, 64, 72, 97, 105, 113, 121, 130))},
        'young-girl-a': {'traps': traps('young-girl-a', 3400, 11)},
        # W12
        'override': {'traps': traps('override', 2800, 12)},
        'override-sekai': {'traps': traps('override-sekai', 2800, 13)},
        'monitoring': {'eyes': EYES},
        'monitoring-best-friend-remix': {'eyes': EYES},
        # W13
        'yararara': {'drain': sec((44.6, 76), (113.5, 143.8))},  # los estribillos
        'lore': {'wind': ms(36.2, 71.5, 106.5, 122.8, 141.5, 167, 194)},  # cuando canta el rival
        'medicine': {'pills': every_note('medicine', 6), 'traps': traps('medicine', 2900, 21)},
        'laughing-fit': {'laughs': sec((27, 31), (40, 44), (50, 54), (60, 64), (84, 88), (94, 98))},
        'thermal-shock': {'noHeal': sec((101.8, 131.1)), 'soul': sec((46.5, 57), (178, 190))},
        'blackened': {'lies': ms(102, 105, 115.6, 118.4, 195, 198, 208, 211), 'soul': sec((85.9, 91.2), (139.2, 146.6), (168, 173.3))},
        'shotgun-shell': {'shots': ms(22.6, 35, 49.4, 65.2, 77.6, 88, 102.8, 118.6)},
        # el infierno empieza en 99,7: sin cura los tramos de mas notas, no entero (con el drenaje, tres fallos de cada cien mataban)
        'hellbent': {'noHeal': sec((99.7, 117), (129, 145), (159, 173))},
        # W14
        'markov': {'traps': traps('markov', 3200, 31), 'eyes': singing('markov', 13, 24, 222)},
        'ballistic': {'bombs': ms(13.2, 22.3, 31.4, 40.4, 45.1, 77, 81.6, 95.3, 99.8, 131.8, 136.3, 145.4)},
        'mesmerizer': {'spirals': sec((42, 66), (99, 120), (123, 143)), 'quiz': ms(73.6, 78.7)},
        'demise': {'stomps': ms(26.526, 67.579, 111.79, 150.35)},  # cuando cae MX, en los descansos que marco el (29/12/2026)
        'unbeatable': {'traps': traps('unbeatable', 3000, 32, only=((506, 622),)),
                       # los que anade Raymond en el solo (30/12/2026): elegidos a mano entre los sitios que da traps(), a mas de un segundo de los de antes
                       'more': [[582674, 1], [583963, 1], [586723, 2], [590220, 3], [595466, 2], [598410, 2], [601355, 0], [604392, 1], [607337, 3], [612858, 1]]},
        # W1X
        'retry-now': {'dark': sec((11.5, 51.5), (64, 96), (109, 120)), 'magic': sec((0, 11), (51.5, 62), (96, 108.5))},
        'the-uprising': {'noHeal': sec((182.1, 201.8), (251, 272)), 'soul': sec((54.7, 62.9), (116, 122.2), (135.2, 141.8), (254.2, 260.2))},
        'overhead': {'bombs': ms(17.9, 28.6, 39.2, 49.8, 60.5, 83.5, 97.7, 108.3), 'bars': sec((66.6, 70.6), (85.2, 89.4), (110, 115))},
        'overhead-erect': {'bombs': ms(27.1, 32.1, 77.6, 82.7, 99.2, 118, 122.9, 148.4, 153.4),
                           'bars': sec((54, 59), (101, 106), (125, 130), (162, 167))},
        # W2X
        'ievan-polkka': {'leeks': spaces('ievan-polkka', 2900, None, 2, 100), 'choruses': sec((34.3, 50.4), (82.7, 98.9), (114.9, 131))},
        # sin puerros mientras se dibuja: ESPACIO entrega la hoja
        'ievan-polkka-bf-mix': {'leeks': [t for t in spaces('ievan-polkka-bf-mix', 2900, None, 2, 110) if not 49000 < t < 81000],
                                'choruses': sec((34.3, 50), (98.8, 115)), 'sketch': pages((49.4, 63.6, ['fumo_interview', 'code_best_movie', 'icon_valorant', 'meme_circus', 'meme_tele_abrazo']), (65.2, 79.4, ['fumo_id_card', 'code_3_forms', 'icon_reimu', 'meme_cirno', 'meme_sombrero_ojos']))},
        'cataclysm': {
            'moves': sec((14, 90), (108, 157), (381, 399), (434, 447)),            # cielo; y luego, el rayo
            'drain': sec((165, 209), (399, 411), (428, 447)),                       # castigo
            'chunks': sec((211, 251), (411, 426), (438, 447)),                      # lasana
            'traps': traps('cataclysm', 2700, 41, only=((211, 251), (411, 426)), dense=9, free=170),
            'soul': sec((259.5, 274.5), (284.5, 290.6), (347, 361), (374.4, 379.4)),  # Undertale
        },
        # Lost World
        'rabbit-hole': {'traps': traps('rabbit-hole', 2900, 51), 'choruses': sec((39.5, 66), (98.5, 134))},
        'rabbit-hole-metal': {'traps': traps('rabbit-hole-metal', 2900, 52), 'choruses': sec((39.5, 66), (98.5, 134))},
        # W3X
        'so-sorry': {'traps': traps('so-sorry', 4200, 61)},
        'world-of-chaos': {'traps': traps('world-of-chaos', 4200, 62), 'breaks': singing('world-of-chaos', 17, 26, 236, 6),
                           'soul': sec((94.8, 104.5), (168.7, 179.7))},
        # solo una seccion de dibujo, en huecos sin notas del jugador (24/12/2026)
        'weathergirl': {'sketch': pages((137, 159.5, ['code_carried_away_1', 'code_carried_away_2', 'fumo_standing', 'code_good_end', 'meme_kitasan']), (161.5, 185, ['fumo_classic', 'code_fatherson', 'code_fernfern', 'code_happy_crima', 'meme_fusion']))},
        'teto-the-31st': {'sketch': pages((59.8, 81.4, ['fumo_kart', 'code_carried_away_3', 'icon_troll', 'meme_evolution', 'meme_terraria', 'meme_platino_undertale']))},
        'bake-no-hana': {'sketch': pages((53.8, 64.2, ['fumo_gohei', 'code_carried_away_4', 'icon_vbuck', 'meme_ciervo_chibi', 'meme_ciervo_saludo']))},
        'terminated': {'sketch': pages((124.6, 135.8, ['fumo_office', 'code_crima_again', 'icon_lol', 'code_carried_away_5', 'meme_number', 'meme_wifi_sakuya']))},
        # solo una seccion de alma, en los huecos sin notas del jugador (24/12/2026)
        'cornered': {'soul': sec((163.4, 176.4), (190.4, 198.2))},
        'kinemorto': {'soul': sec((87.6, 99.1))},
        'birdbrain': {'soul': sec((178.4, 197.4), (200.4, 219))},
        'perseverance': {'soul': sec((66.7, 83.4))},
        'mondaylovania': {'soul': sec((50.5, 64.6))},
        'konton-boogie': {'blue': KONTON, 'orange': orange('konton-boogie', 1800, KONTON)},
        'konton-boogie-sekai': {'blue': KONTON_SEKAI, 'orange': orange('konton-boogie-sekai', 1800, KONTON_SEKAI)},
        'fantasy-girl-01': {'claps': snares('fantasy-girl-01', ((19, 28), (36, 42), (65, 73), (78, 82)))},
        'future-sound': {'claps': backbeat('future-sound', ((16, 31), (80, 91), (96, 111), (120, 135)))},
    }


if __name__ == '__main__':
    new = place_blocks()
    data = extras()
    for song, blocks in new.items():
        print('bloques', song, [(b['color'], round(b['time'] / 1000, 1), b['lane']) for b in blocks])
    for song, lists in data.items():
        print(song, {k: len(v) for k, v in lists.items()}, {k: v[:3] for k, v in lists.items()})
    if '--ver' in sys.argv:
        sys.exit()
    if new:
        path = os.path.join(DATA, 'song_blocks.json')
        raw = open(path, encoding='utf-8', newline='').read()
        text = raw.rstrip()[:-2]
        for song, blocks in new.items():
            text += ',\n\t"%s": %s' % (song, json.dumps(blocks, indent='\t').replace('\n', '\n\t'))
        text += '\n}' + raw[len(raw.rstrip()):]
        assert json.loads(text) == BLOCKS_NOW
        open(path, 'w', encoding='utf-8', newline='').write(text)
    with open(os.path.join(DATA, 'song_extras.json'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('{\n' + ',\n'.join('\t%s: {\n%s\n\t}' % (json.dumps(s), ',\n'.join('\t\t%s: %s' % (json.dumps(k), json.dumps(v)) for k, v in lists.items()))
                                    for s, lists in data.items()) + '\n}\n')
    print('hecho')
