"""Los disparos de los castillos 2 a 14 (27/12/2026), con el mismo estilo que la muestra de W1: los llama danmaku_shots.py, que explica las reglas.

Todo, a la dificultad Normal de Touhou (el lo decidio): se llena la pantalla, pero siempre hay hueco. Ningun ataque es de ZUN: cada uno sale de lo que hace la jefa
(y de lo que dice su nombre). `phase` arma cada ataque; `stage`, las hadas del camino con los colores del castillo.
"""
import math

PI = math.pi
TAU = PI * 2
RAINBOW = ['red', 'orange', 'yellow', 'green', 'cyan', 'blue', 'purple']
JEWELS = ['kaguya_joya_roja', 'kaguya_joya_amarilla', 'kaguya_joya_verde', 'kaguya_joya_azul', 'kaguya_joya_blanca']


def phase(bar, name, hp, time, patterns, **k):
    d = {'bar': bar}
    if name:
        d['name'] = name
    d.update(hp=hp, time=time)
    drops = k.pop('drops', {'point': 4} if name else {'point': 2, 'powermini': 6})
    d.update(k)
    if 'every' in d and 'drift' in d:
        d['keep'] = True
    d['drops'] = drops
    d['patterns'] = patterns
    return d


def two(x, y, abs=False, **k):
    """Dos sitios en espejo: a la izquierda con la mano 1 y a la derecha con la -1."""
    a = dict({'x': x, 'y': y, 'hand': 1}, **k)
    b = dict({'x': (256 - x) if abs else -x, 'y': y, 'hand': -1}, **k)
    if abs:
        a['abs'] = b['abs'] = True
    return [a, b]


TOP = [{'x': 128, 'y': -8, 'abs': True}]


def around(n, radius, turn=0.0):
    """`n` sitios en corro alrededor de quien juega: los cuchillos que Sakuya coloca con el tiempo parado."""
    return [{'x': round(math.cos(turn + TAU * i / n) * radius, 2), 'y': round(math.sin(turn + TAU * i / n) * radius, 2), 'near': True} for i in range(n)]


NIGHT = {'lanterns': 0, 'rise': 0, 'light': 74, 'grow': 150}  # la ceguera nocturna de Mystia: solo se ve alrededor de quien juega


def stage(shot, sub, k, tier, a, b, c):
    """Las hadas del castillo `k` con sus tres colores; `tier` 1 (W2-W4), 2 (W5-W9) o 3 (W10-W14). Devuelve que dispara cada una."""
    n = 'SH%d_' % k
    t = tier - 1
    shot(n + 'FAN', 'rice', a, ways=3 + 2 * (t == 2), arc=0.42 + 0.3 * (t == 2), layers=3, speed=106 + 4 * t, speedEnd=70, aim=True, delay=0.7, cooldown=1.9 + 0.3 * (t == 2))
    shot(n + 'RING', 'ball', b, ways=14 + 2 * t, layers=2, speed=80 + 3 * t, speedEnd=58, twist=0.21, aim=True, half=True, delay=0.7, cooldown=1.9)
    shot(n + 'PAIR', 'jellybean', c, ways=2, arc=0.22, layers=4 + t, speed=114, speedEnd=62, aim=True, delay=0.6, cooldown=1.7)
    shot(n + 'ARCH', 'rice', c, ways=7 + t, arc=1.9, layers=1 + (t > 0), speed=94, speedEnd=70, startAngle=PI, delay=0.6, cooldown=1.6, jitter=0.06,
         moves=[{'time': 3.0, 'pull': PI / 2, 'force': 82, 'max': 98}])
    shot(n + 'BLOOM', 'jellybean', b, ways=10 + t, layers=3, speed=122, speedEnd=84, twist=0.105, aim=True, half=True, delay=0.6, cooldown=2.6, colors=[b, b, c],
         moves=[{'time': 0.7, 'mul': 0.55}])
    shot(n + 'WHEEL', 'ball', a, ways=5 + (t > 1), layers=2, speed=90, speedEnd=70, rotStep=0.19, mirror='both', mirrorColors=[c], group=6, cooldown=0.17, rest=1.5, delay=0.8)
    shot(n + 'SPLASH', 'jellybean', a, ways=7 + t, arc=2.0, layers=2, speed=98, speedEnd=66, startAngle=PI, delay=0.7, cooldown=1.6, jitter=0.05,
         moves=[{'time': 3.0, 'pull': PI / 2, 'force': 86, 'max': 100}])
    # los espiritus que pasan: un corro; los que se quedan: dos brazos que se enroscan. Los pequenos, una fila hacia ella
    shot(n + 'WISP', 'ball', c, ways=12 + 2 * t, layers=1 + (t > 0), speed=72, speedEnd=58, twist=0.2, half=True, delay=0.5, cooldown=1.35, rotStep=0.13)
    shot(n + 'COIL', 'rice', b, ways=3 + (t > 1), speed=84, rotStep=0.23, mirror='both', mirrorColors=[a], group=12, cooldown=0.12, rest=1.1, delay=0.5,
         moves=[{'time': 1.4, 'curve': 0.45}])
    shot(n + 'SPARK', 'ball', a, ways=1, layers=3 + (t > 1), speed=96, speedEnd=64, aim=True, delay=0.5, cooldown=2.2)
    # el canon: una andanada apuntada y, detras, su corro; el que gira: un corro que rueda; el nenufar: orbes que se abren en flor
    shot(n + 'CANNON', 'ball', c, ways=3, arc=0.5, layers=5 + t, speed=132, speedEnd=66, aim=True, delay=0.9, cooldown=2.1)
    shot(n + 'SPIN', 'jellybean', b, ways=8 + t, speed=76, rotStep=0.17, delay=0.5, cooldown=0.55, mirror='shots', mirrorColors=[c])
    shot(n + 'LOTUS', 'orb', 'blue' if a in ('green', 'red') else a, ways=5, speed=84, rotStep=0.5, delay=0.6, cooldown=2.7,
         moves=[{'time': 0.8, 'to': 12}, {'time': 0.35}, {'emit': sub('rice', b, ways=8 + 2 * t, layers=1, speed=66), 'end': True}])
    # la mariposa: dos alas que se cierran
    shot(n + 'WINGS', 'rice', a, ways=7 + t, arc=1.3, layers=3, speed=108, speedEnd=66, startAngle=1.15, rotStep=-0.12, mirror='both', mirrorColors=[c], group=4, cooldown=0.24,
         rest=1.7, delay=0.7)
    fairies = [[n + 'FAN'], [n + 'RING'], [n + 'PAIR'], [n + 'ARCH']]
    return {'fairy': fairies, 'moth': [[n + 'WHEEL']], 'mandragora': [[n + 'BLOOM']], 'bubblefairy': [[n + 'SPLASH']], 'pass': [[n + 'WISP']], 'spirit': [[n + 'COIL']],
            'minispirit': [[n + 'SPARK']], 'fairycannon': [[n + 'CANNON']], 'spinning': [[n + 'SPIN']], 'nenuphar': [[n + 'LOTUS']], 'icebutterfly': [[n + 'WINGS']]}


def design(shot, sub):
    C = {}

    # --------------------------------------------------------------------------------------------- castillo 2, Satori (y Rumia a mitad)
    shot('SH2_RUMIA_DUSK', 'ball', 'purple', ways=18, layers=2, speed=84, speedEnd=62, twist=0.17, mirror='shots', rotStep=0.09, group=6, cooldown=0.34, rest=1.3,
         mirrorColors=['blue'], delay=0.5)
    shot('SH2_RUMIA_MOONS', 'orb', 'yellow', ways=3, arc=0.9, layers=2, speed=104, speedEnd=74, aim=True, delay=2.35, cooldown=3.0)
    # 1: dos ojos a los lados que barren al reves y, entre medias, un latido de corazones hacia ella
    shot('SH2_GAZE', 'rice', 'purple', ways=5, arc=0.9, layers=4, speed=98, speedEnd=62, startAngle=-0.36, rotStep=0.17, group=5, cooldown=0.26, rest=1.76, delay=0.6,
         origins=two(-58, -4), mirrorColors=['red'])
    shot('SH2_HEARTBEAT', 'star', 'yellow', skin='satori_corazon', ways=5, arc=1.3, layers=2, speed=92, speedEnd=70, aim=True, delay=2.2, cooldown=2.8)
    # 2: las balas salen, se paran a la vez y unas van a donde ella esta; las otras, a donde estaba pensando ir
    think = [{'time': 0.85, 'sync': 0.16, 'to': 0}, {'time': 0.5}]
    shot('SH2_THOUGHT_READ', 'ball', 'purple', ways=11, speed=140, group=3, cooldown=0.16, rotStep=0.19, rest=2.6, groupStep=0.3, delay=0.5,
         moves=think + [{'aim': True, 'jitter': 0.14, 'color': 'red', 'set': 16, 'time': 0.9, 'to': 104}])
    shot('SH2_THOUGHT_GUESS', 'ball', 'purple', ways=11, half=True, speed=140, group=3, cooldown=0.16, rotStep=0.19, rest=2.6, groupStep=0.3, delay=0.5,
         moves=think + [{'aim': True, 'jitter': 0.95, 'color': 'blue', 'set': 16, 'time': 0.9, 'to': 78}])
    shot('SH2_MURMUR', 'rice', 'blue', ways=3, speed=64, rotStep=0.21, cooldown=0.16, mirror='both', mirrorColors=['purple'], delay=0.4)
    # 3: corazones enteros que crecen, uno a cada lado de donde ella esta, y dos remolinos
    shot('SH2_BIG_HEARTS', 'ball', 'red', heart=True, ways=30, layers=2, speed=98, speedEnd=74, colors=['red', 'purple'], aim=True, startAngle=0.34, mirror='groups',
         group=2, cooldown=0.34, rest=1.9, delay=0.7)
    shot('SH2_SWIRL', 'jellybean', 'purple', ways=4, speed=78, rotStep=0.17, mirror='both', mirrorColors=['yellow'], group=11, cooldown=0.13, rest=0.94, delay=0.4,
         moves=[{'time': 1.6, 'curve': -0.35}])
    shot('SH2_PANG', 'rice', 'red', ways=2, arc=0.1, layers=4, speed=118, speedEnd=82, aim=True, delay=1.5, cooldown=2.24)
    # 4: terceros ojos que flotan y pestanean anillos, su mirada, de laser, y lo que recuerda (`recall`)
    blink = {'emit': sub('ball', 'red', ways=11, half=True, speed=62)}
    shot('SH2_EYES', 'orb', 'purple', skin='satori_tercer_ojo', ways=5, speed=56, half=True, rotStep=0.55, delay=0.5, cooldown=3.4,
         moves=[{'time': 1.0}, blink, {'time': 1.0}, blink, {'time': 1.0}, blink])
    shot('SH2_STARE', 'laser', 'purple', ways=5, arc=1.9, aim=True, delay=2.4, cooldown=3.4, warnDuration=1.0, activeDuration=0.45)
    # lo que recuerda (cartas de otras jefas, versiones suyas): el viento de Aya, las estrellas de Sanae, los munecos de Alice y el agua de Nitori
    shot('SH2_MEMORY_WIND', 'rice', 'red', skin='aya_pluma', ways=7, arc=0.9, layers=3, speed=138, speedEnd=88, aim=True, group=3, cooldown=0.3, rest=1.6, rotStep=0.16, delay=0.8)
    shot('SH2_MEMORY_LEAVES', 'ball', 'green', skin='aya_hoja', ways=14, speed=72, rotStep=0.19, mirror='shots', cooldown=0.8, delay=0.5, moves=[{'time': 1.5, 'curve': 0.4}])
    shot('SH2_MEMORY_STARS', 'star', 'blue', skin='sanae_estrella_azul', mirrorSkin='sanae_estrella_verde', ways=20, poly=5, speed=96, rotStep=0.21, mirror='shots', cooldown=1.1, delay=0.6)
    shot('SH2_MEMORY_WISH', 'star', 'green', skin='sanae_estrella_verde', ways=3, arc=0.5, layers=3, speed=118, speedEnd=78, aim=True, cooldown=2.2, delay=1.5)
    shot('SH2_MEMORY_DOLLS', 'orb', 'blue', skin='alice_muneca', ways=6, speed=92, rotStep=0.5, cooldown=2.6, delay=0.6,
         moves=[{'time': 0.8, 'to': 0}, {'time': 0.3}, {'emit': sub('rice', 'blue', ways=5, arc=0.8, layers=3, speed=104, speedEnd=70, aim=True)}, {'time': 0.4}, {'end': True}])
    shot('SH2_MEMORY_THREADS', 'rice', 'purple', ways=10, speed=70, rotStep=0.12, mirror='both', mirrorColors=['blue'], cooldown=0.62, delay=0.5)
    shot('SH2_MEMORY_BUBBLES', 'orb', 'blue', skin='nitori_burbuja', ways=5, speed=70, rotStep=0.6, half=True, cooldown=2.4, delay=0.6,
         moves=[{'time': 1.5}, {'emit': sub('ball', 'blue', skin='nitori_gota', ways=9, speed=70), 'end': True}])
    shot('SH2_MEMORY_RAIN', 'ball', 'blue', skin='nitori_gota', ways=9, arc=2.0, startAngle=PI, speed=108, jitter=0.08, cooldown=0.9, delay=0.4,
         moves=[{'time': 5, 'pull': PI / 2, 'force': 82, 'max': 108}])
    memory = lambda who, *patterns: {'who': who, 'patterns': list(patterns)}
    C['castle2'] = {
        'stage': stage(shot, sub, 2, 1, 'red', 'purple', 'yellow'),
        'midboss': [phase(0, 'Dark Sign "Dusk on Demand"', 260, 25, ['SH2_RUMIA_DUSK', 'SH2_RUMIA_MOONS'], drift=60, every=3.0, moveAt=2.2, drops={'point': 3, 'powermini': 4, 'bomb': 1})],
        'phases': [
            phase(0, None, 320, 30, ['SH2_GAZE', 'SH2_HEARTBEAT'], drift=50, every=2.8, moveAt=1.7),
            phase(0, 'Mind Sign "Draft Folder of the Heart"', 330, 34, ['SH2_THOUGHT_READ', 'SH2_THOUGHT_GUESS', 'SH2_MURMUR'], drift=40, every=5.84, moveAt=2.9, drops={'point': 4, 'life': 1}),
            phase(1, None, 330, 30, ['SH2_BIG_HEARTS', 'SH2_SWIRL', 'SH2_PANG'], drift=44, every=4.48, moveAt=1.4),
            phase(1, 'Third Eye "You Were About to Go Left"', 400, 40, ['SH2_EYES', 'SH2_STARE'], drift=36, every=6.8, moveAt=3.0, drops={'point': 6, 'bomb': 1},
                  recall={'reimu0': memory('Aya Shameimaru', 'SH2_MEMORY_WIND', 'SH2_MEMORY_LEAVES'), 'reimu1': memory('Sanae Kochiya', 'SH2_MEMORY_STARS', 'SH2_MEMORY_WISH'),
                          'marisa0': memory('Alice Margatroid', 'SH2_MEMORY_DOLLS', 'SH2_MEMORY_THREADS'), 'marisa1': memory('Nitori Kawashiro', 'SH2_MEMORY_BUBBLES', 'SH2_MEMORY_RAIN')}),
        ]}

    # --------------------------------------------------------------------------------------------- castillo 3, Cirno
    # 1: dos manos de carambanos que se abren y, en el descanso, un punado de granizo
    shot('SH3_SPRAY', 'rice', 'blue', skin='cirno_carambano', ways=4, arc=0.5, layers=4, speed=112, speedEnd=66, startAngle=0.2, rotStep=0.19, mirror='both', group=7, cooldown=0.2,
         rest=1.5, delay=0.5)
    shot('SH3_HAIL', 'ball', 'cyan', ways=18, layers=2, aim=True, speed=92, speedEnd=62, twist=0.175, jitter=0.1, speedJitter=9, delay=2.0, cooldown=2.7)
    # 2: carambanos que salen de sus alas, se quedan quietos en el aire y van a por ella uno detras de otro
    shot('SH3_ICICLES', 'rice', 'blue', skin='cirno_carambano', skinScale=1.4, ways=8, arc=1.9, layers=1, speed=125, origins=two(-34, 0), startAngle=0.75, rotStep=0.11, group=5,
         cooldown=0.24, rest=1.9, delay=0.5, moves=[{'time': 0.7, 'to': 0}, {'time': 0.45}, {'aim': True, 'jitter': 0.2, 'set': 24, 'time': 0.8, 'to': 122}])
    shot('SH3_SNOWFALL', 'ball', 'gray', ways=1, speed=50, speedJitter=12, jitter=0.3, origins=TOP, scatterX=128, cooldown=0.12, delay=0.3)
    shot('SH3_FLAKES', 'orb', 'cyan', skin='cirno_copo', ways=1, speed=44, jitter=0.25, origins=TOP, scatterX=110, cooldown=1.3, delay=0.8)
    # 3: cubos que rebotan en las paredes de la cueva y corros torcidos
    shot('SH3_CUBES', 'icecube', 'blue', skin='cirno_cubito', ways=7, arc=2.6, speed=112, bounces=2, delay=0.5, cooldown=1.9, rotStep=0.17, mirror='shots',
         moves=[{'time': 1.2, 'mul': 0.62}])
    shot('SH3_RINGS', 'ball', 'cyan', ways=22, layers=2, speed=84, speedEnd=66, twist=0.14, mirror='shots', mirrorColors=['blue'], rotStep=0.06, cooldown=0.88, delay=0.9)
    # 4: la reja de escarcha: dos caras de carambanos que se cruzan en rombos, y copos que se abren; cuando esta entera, la congela (`frost`) y se derrite cada uno por su lado
    shot('SH3_WINDOW', 'rice', 'blue', skin='cirno_carambano', ways=1, speed=62, startAngle=0.4, mirror='both', group=9, cooldown=0.36, rest=3.5, delay=0.4,
         origins=[{'x': x, 'y': -8, 'abs': True} for x in range(-88, 350, 48)])
    shot('SH3_STARFLAKE', 'orb', 'cyan', skin='cirno_copo', ways=3, arc=1.5, aim=True, speed=66, delay=1.6, cooldown=6.38,
         moves=[{'time': 1.3}, {'emit': sub('ball', 'gray', ways=6, speed=50), 'end': True}])
    C['castle3'] = {
        'stage': stage(shot, sub, 3, 1, 'cyan', 'blue', 'cyan'),
        'phases': [
            phase(0, None, 340, 30, ['SH3_SPRAY', 'SH3_HAIL'], drift=46, every=2.7, moveAt=1.75, drops={'point': 2, 'powermini': 6, 'life': 1}),
            phase(0, 'Ice Sign "Nobody Leaves Without an Icicle"', 360, 36, ['SH3_ICICLES', 'SH3_SNOWFALL', 'SH3_FLAKES'], drift=44, every=2.86, moveAt=1.6, drops={'point': 3, 'bomb': 1}),
            phase(1, None, 360, 32, ['SH3_CUBES', 'SH3_RINGS'], drift=40, every=3.8, moveAt=2.0),
            phase(1, 'Frost Sign "Window With a Terrible View"', 420, 42, ['SH3_WINDOW', 'SH3_STARFLAKE'], drift=40, every=6.38, moveAt=4.6, drops={'point': 5, 'bomb': 1},
                  frost={'every': 6.38, 'at': 3.9, 'time': 1.0, 'to': 54}),
        ]}

    # --------------------------------------------------------------------------------------------- castillo 4, Rin
    # 1: lenguas de fuego que cambian de mano y el carro, que viene de frente y se frena
    shot('SH4_FLAMES', 'rice', 'red', ways=8, layers=4, speed=102, speedEnd=60, twist=0.06, colors=['red', 'red', 'orange', 'orange'], mirror='groups', rotStep=0.13, group=6,
         cooldown=0.24, rest=1.5, delay=0.5)
    shot('SH4_CART', 'orb', 'orange', skin='rin_rueda', ways=3, arc=0.8, aim=True, speed=122, delay=2.0, cooldown=2.7, moves=[{'time': 0.9, 'mul': 0.6}])
    # 2: espiritus que andan en zigzag, como un gato que no se decide, y el zarpazo
    zig = [{'time': 0.5}, {'turn': 1.1, 'time': 0.55}] + [{'turn': s * 2.2, 'time': 0.55} for s in (-1, 1, -1, 1, -1)] + [{'turn': 1.1}]
    shot('SH4_ZIGZAG', 'ball', 'cyan', skin='rin_espiritu', ways=15, speed=88, mirror='both', group=3, cooldown=0.22, rest=1.9, groupStep=0.24, delay=0.5, moves=zig)
    shot('SH4_POUNCE', 'jellybean', 'orange', ways=3, arc=0.34, layers=5, speed=134, speedEnd=70, aim=True, delay=1.7, cooldown=2.34)
    # 3: ruedas que suben, caen y ruedan, entre chispas en dos manos
    shot('SH4_TOSS', 'orb', 'orange', skin='rin_rueda', ways=5, arc=1.5, startAngle=PI, speed=118, delay=1.9, cooldown=2.6, moves=[{'time': 4, 'pull': PI / 2, 'force': 88, 'max': 112}])
    shot('SH4_SPARKS', 'jellybean', 'red', ways=6, layers=2, speed=88, speedEnd=70, twist=0.12, rotStep=0.15, mirror='both', mirrorColors=['orange'], group=8, cooldown=0.18,
         rest=1.34, delay=0.4)
    # 4: brazos de brasas y sus hadas: caen, sueltan un corro de almas que se para a mirarla y al rato se levantan otra vez
    shot('SH4_EMBERS', 'ball', 'orange', ways=6, speed=78, rotStep=0.13, mirror='both', mirrorColors=['red'], group=13, cooldown=0.17, rest=1.4, groupStep=0.4, delay=0.6,
         moves=[{'time': 2.4, 'curve': 0.5}])
    shot('SH4_ZOMBIE', 'ball', 'cyan', ways=3, arc=0.6, layers=2, speed=92, speedEnd=66, aim=True, delay=1.0, cooldown=2.4)
    shot('SH4_GRUDGE', 'ball', 'cyan', skin='rin_espiritu', skinScale=1.2, ways=12, speed=96, aim=True, half=True,
         moves=[{'time': 0.7, 'to': 10}, {'time': 0.35}, {'aim': True, 'jitter': 0.5, 'set': 10, 'time': 1.4, 'to': 84}])
    C['castle4'] = {
        'stage': stage(shot, sub, 4, 1, 'red', 'orange', 'yellow'),
        'phases': [
            phase(0, None, 320, 30, ['SH4_FLAMES', 'SH4_CART'], drift=56, every=2.7, moveAt=1.75, drops={'point': 2, 'powermini': 6, 'bomb': 1}),
            phase(0, 'Cat Sign "The Long Way Round the Bowl"', 340, 34, ['SH4_ZIGZAG', 'SH4_POUNCE'], drift=44, every=4.68, moveAt=1.5, drops={'point': 3, 'life': 1}),
            phase(1, None, 340, 32, ['SH4_TOSS', 'SH4_SPARKS'], drift=50, every=2.6, moveAt=1.7),
            phase(1, 'Cart Sign "Last Run of the Night Shift"', 380, 42, ['SH4_EMBERS'], move='ellipse', drops={'point': 5, 'bomb': 1},
                  partners=[{'frames': 'fairy_%s_' % c, 'x': x, 'y': y, 'spin': 0.55, 'hp': 16, 'revive': 3.2, 'last': 'SH4_GRUDGE', 'spirit': 'rin_espiritu_', 'patterns': ['SH4_ZOMBIE']}
                            for c, x, y in (('red', 62, 0), ('blue', 0, 62), ('red', -62, 0), ('blue', 0, -62))]),
        ]}

    # --------------------------------------------------------------------------------------------- castillo 5, Sakuya (y Meiling a mitad)
    shot('SH5_RAINBOW', 'rice', 'red', ways=13, layers=7, speed=118, speedEnd=58, twist=0.07, colors=RAINBOW, mirror='shots', rotStep=0.11, cooldown=1.2, delay=0.5)
    shot('SH5_PETALKICK', 'star', 'yellow', skin='meiling_flor', ways=3, arc=0.7, layers=2, speed=112, speedEnd=80, aim=True, delay=1.7, cooldown=2.4)
    # 1: abanicos de cuchillos, uno con cada mano, y un corro que marca los segundos
    shot('SH5_KNIVES', 'rice', 'blue', skin='sakuya_cuchillo_azul', mirrorSkin='sakuya_cuchillo_rojo', ways=5, arc=0.75, layers=4, speed=128, speedEnd=80, aim=True, lock=True,
         startAngle=0.42, mirror='shots', rotStep=-0.07, group=6, cooldown=0.21, rest=1.45, delay=0.5)
    shot('SH5_SECONDS', 'ball', 'blue', ways=22, speed=62, rotStep=0.143, cooldown=0.625, delay=0.3)
    # 2: el tiempo se para con los cuchillos en el aire; al volver, unos se cierran sobre si mismos y otros la buscan
    # (`stop` en la fase: tambien quien juega) y, mientras, coloca un corro de cuchillos a su alrededor, que salen despacio: hay que irse por un hueco
    stop = [{'time': 1.1, 'sync': 0.13, 'mul': 0.6}]
    wait = [{'time': 0.45, 'to': 14}, {'skin': 'sakuya_cuchillo_rojo', 'time': 0.7, 'to': 112}]
    for i in range(3):
        shot('SH5_PLACED_%d' % i, 'rice', 'blue', skin='sakuya_cuchillo_plata', ways=1, speed=4, aim=True, delay=0.18 + 0.24 * i, cooldown=99, origins=around(5, 82, TAU * i / 15), moves=wait)
        shot('SH5_TABLE_%d' % i, 'rice', 'blue', skin='sakuya_cuchillo_verde', ways=1, speed=4, startAngle=-PI / 2, delay=0.15 + 0.22 * i, cooldown=99, moves=[{'time': 0.4, 'to': 10}, {'time': 0.7, 'to': 88}],
             origins=[o for y in range(22 + 18 * i, 270, 108) for o in ({'x': 8, 'y': y, 'abs': True, 'hand': 1}, {'x': 248, 'y': y + 54, 'abs': True, 'hand': -1})])
    shot('SH5_STOPPED', 'rice', 'blue', skin='sakuya_cuchillo_plata', ways=18, radius=8, speed=125, rotStep=0.058, group=6, cooldown=0.13, rest=3.75, groupStep=0.17, mirror='groups',
         delay=0.5, moves=stop + [{'turn': 2.05, 'skin': 'sakuya_cuchillo_azul', 'set': 16, 'time': 0.8, 'to': 92}])
    shot('SH5_RESUMED', 'rice', 'blue', skin='sakuya_cuchillo_plata', ways=7, half=True, radius=8, speed=104, rotStep=0.3, group=4, cooldown=0.13, rest=4.01, delay=0.5,
         moves=stop + [{'aim': True, 'jitter': 0.26, 'skin': 'sakuya_cuchillo_rojo', 'set': 16, 'time': 0.8, 'to': 118}])
    shot('SH5_STEAM', 'ball', 'blue', ways=4, speed=56, rotStep=0.29, cooldown=0.24, delay=0.4)
    # 3: cuchillos que entran por los lados y barren hacia abajo, y los que tira ella
    shot('SH5_SIDES', 'rice', 'blue', skin='sakuya_cuchillo_verde', ways=3, arc=0.5, layers=2, speed=96, speedEnd=78, startAngle=-1.62, rotStep=0.115, group=12, cooldown=0.18, rest=1.1,
         delay=0.5, origins=two(-6, 22, abs=True))
    shot('SH5_THROW', 'rice', 'blue', skin='sakuya_cuchillo_rojo', ways=3, arc=0.34, layers=5, speed=142, speedEnd=84, aim=True, cooldown=1.54, delay=1.2)
    # 4: la vajilla entera: dos ruedas de plata y relojes que dan la hora en cuchillos
    chime = {'emit': sub('rice', 'blue', skin='sakuya_cuchillo_verde', ways=10, speed=72)}
    shot('SH5_SILVER', 'rice', 'blue', skin='sakuya_cuchillo_plata', mirrorSkin='sakuya_cuchillo_azul', ways=7, layers=2, speed=98, speedEnd=80, twist=0.11, rotStep=0.085,
         mirror='both', group=10, cooldown=0.19, rest=1.4, groupStep=0.22, delay=0.5)
    shot('SH5_CLOCKS', 'orb', 'blue', skin='sakuya_reloj', ways=4, speed=54, rotStep=0.78, half=True, cooldown=3.11, delay=2.3,
         moves=[{'time': 1.2}, chime, {'time': 1.2}, chime])
    C['castle5'] = {
        'stage': stage(shot, sub, 5, 2, 'blue', 'red', 'cyan'),
        'midboss': [phase(0, 'Rainbow Sign "Morning Stretch at the Gate"', 340, 30, ['SH5_RAINBOW', 'SH5_PETALKICK'], drift=56, every=4.8, moveAt=2.0,
                          drops={'point': 3, 'powermini': 4, 'life': 1})],
        'phases': [
            phase(0, None, 340, 30, ['SH5_KNIVES', 'SH5_SECONDS'], drift=56, every=2.5, moveAt=1.6),
            phase(0, 'Time Sign "Tea Is Served at No O\'Clock"', 370, 38, ['SH5_STOPPED', 'SH5_RESUMED', 'SH5_STEAM'], drift=48, every=4.4, moveAt=3.0, drops={'point': 4, 'bomb': 1},
                  stop={'every': 4.4, 'at': 1.6, 'time': 1.25, 'patterns': ['SH5_PLACED_0', 'SH5_PLACED_1', 'SH5_PLACED_2']}),
            phase(1, None, 350, 30, ['SH5_SIDES', 'SH5_THROW'], drift=50, every=3.08, moveAt=2.5),
            phase(1, 'Maid Sign "Silver Service for Two Hundred"', 430, 42, ['SH5_SILVER', 'SH5_CLOCKS'], drift=50, every=3.11, moveAt=2.2, drops={'point': 6, 'life': 1},
                  stop={'every': 6.22, 'at': 2.6, 'time': 1.2, 'hop': 62, 'patterns': ['SH5_TABLE_0', 'SH5_TABLE_1', 'SH5_TABLE_2']}),
        ]}
    _five(shot, sub, C)
    _last(shot, sub, C)
    return C


def _five(shot, sub, C):
    # --------------------------------------------------------------------------------------------- castillo 6, Youmu (y Mystia a mitad)
    shot('SH6_WINGBEAT', 'arrowhead', 'purple', ways=6, arc=1.25, layers=2, speed=106, speedEnd=72, startAngle=1.15, rotStep=-0.12, mirror='both', mirrorColors=['green'], group=5,
         cooldown=0.28, rest=1.58, delay=0.5, moves=[{'time': 1.5, 'curve': -0.3}])
    shot('SH6_CHIRP', 'ball', 'green', ways=16, layers=2, speed=96, speedEnd=70, twist=0.19, aim=True, half=True, delay=1.9, cooldown=2.7)
    # 1: petalos en anillos que cambian de mano y el tajo, que llega detras
    shot('SH6_PETALS', 'jellybean', 'blue', skin='youmu_petalo', ways=13, layers=3, speed=98, speedEnd=62, twist=0.09, mirror='shots', rotStep=0.13, group=5, cooldown=0.31, rest=1.5,
         delay=0.5)
    shot('SH6_SLASH', 'ball', 'blue', skin='youmu_tajo', ways=3, arc=0.95, aim=True, speed=158, delay=2.2, cooldown=2.74)
    # 2: el corte se dibuja primero (una fila de petalos quietos de lado a lado) y despues se abre; una diagonal con cada espada
    cut = [{'time': 0.85}, {'set': 14, 'time': 0.9, 'to': 88}]
    shot('SH6_CUT_LONG', 'jellybean', 'blue', skin='youmu_petalo', ways=4, arc=2.6, speed=3, cooldown=2.6, delay=0.5, moves=cut,
         origins=[{'x': 26 + 16 * i, 'y': 18 + 9 * i, 'abs': True} for i in range(13)])
    shot('SH6_CUT_SHORT', 'rice', 'green', ways=4, arc=2.6, speed=3, cooldown=2.6, delay=1.8, moves=cut,
         origins=[{'x': 230 - 16 * i, 'y': 18 + 9 * i, 'abs': True} for i in range(13)])
    # lo que queda de un espiritu partido por el corte (`slow`)
    shot('SH6_PARTED', 'jellybean', 'blue', skin='youmu_petalo', ways=10, speed=30, half=True, moves=[{'time': 0.5}, {'time': 1.0, 'to': 78}])
    shot('SH6_GHOSTS', 'orb', 'blue', skin='youmu_fantasma', ways=2, arc=0.5, aim=True, speed=92, cooldown=1.3, delay=1.1)
    # 3: petalos que casi se paran, giran y aceleran: el dibujo se hace al doblar
    shot('SH6_DRAFT', 'jellybean', 'blue', skin='youmu_petalo', ways=7, layers=2, speed=112, speedEnd=88, twist=0.1, rotStep=0.09, mirror='both', mirrorColors=['green'], group=10, cooldown=0.15, rest=1.35, groupStep=0.3,
         delay=0.5, moves=[{'time': 0.75, 'mul': 0.22}, {'turn': 1.15, 'time': 0.8, 'mul': 0.95}])
    shot('SH6_QUICKDRAW', 'ball', 'blue', skin='youmu_tajo', ways=2, arc=0.3, layers=2, aim=True, speed=165, speedEnd=128, delay=1.9, cooldown=2.7)
    # 4: las dos mitades hacen lo mismo en espejo; su mitad fantasma da vueltas a su alrededor
    half = dict(ways=8, layers=2, speed=92, speedEnd=70, twist=0.12, rotStep=0.14, group=8, cooldown=0.3, rest=1.0, delay=0.6)
    shot('SH6_WHOLE', 'jellybean', 'blue', skin='youmu_petalo', **half)
    shot('SH6_OTHER', 'rice', 'cyan', origins=[{'x': 0, 'y': 0, 'hand': -1}], **half)
    shot('SH6_CROSS', 'ball', 'blue', skin='youmu_tajo', ways=5, arc=1.7, aim=True, speed=140, delay=2.75, cooldown=3.1)
    C['castle6'] = {
        'stage': stage(shot, sub, 6, 2, 'green', 'cyan', 'purple'),
        'midboss': [phase(0, 'Night Sign "Chorus of the Closed Window"', 340, 30, ['SH6_WINGBEAT', 'SH6_CHIRP'], drift=56, every=2.7, moveAt=1.8, veil=NIGHT, drops={'point': 2, 'powermini': 6, 'bomb': 1})],
        'phases': [
            phase(0, None, 340, 30, ['SH6_PETALS', 'SH6_SLASH'], drift=56, every=2.74, moveAt=1.85, drops={'point': 3, 'powermini': 4, 'life': 1}),
            phase(0, 'Sword Sign "The Cut Arrives Before the Sword"', 380, 36, ['SH6_CUT_LONG', 'SH6_CUT_SHORT', 'SH6_GHOSTS'], drift=40, every=5.2, moveAt=1.6, drops={'point': 4, 'bomb': 1},
                  slow={'every': 5.2, 'at': 3.95, 'time': 0.9, 'to': 0.35, 'dash': 84, 'cut': 'SH6_PARTED'}),
            phase(1, None, 360, 32, ['SH6_DRAFT', 'SH6_QUICKDRAW'], drift=50, every=2.7, moveAt=1.9),
            phase(1, 'Half-Ghost Sign "One Gardener, Two Shifts"', 440, 42, ['SH6_WHOLE', 'SH6_CROSS'], drift=36, every=6.2, moveAt=2.8,
                  partners=[{'boss': 'ghosthalf', 'frames': 'youmu_fantasma_', 'x': 46, 'y': 0, 'spin': 1.1, 'patterns': ['SH6_OTHER']}], drops={'point': 6, 'bomb': 1},
                  slow={'every': 6.2, 'at': 2.85, 'time': 0.8, 'to': 0.4}),
        ]}

    # --------------------------------------------------------------------------------------------- castillo 7, Alice (y la sombra de Rumia a mitad)
    shot('SH7_GLOOM', 'ball', 'purple', ways=28, petals=4, depth=0.45, layers=2, speed=94, speedEnd=76, rotStep=0.2, mirror='shots', mirrorColors=['blue'], cooldown=0.85, delay=0.5)
    shot('SH7_BITE', 'rice', 'red', ways=3, arc=0.5, layers=4, speed=120, speedEnd=78, aim=True, cooldown=1.7, delay=1.3)
    # 1: munecas que salen, se colocan y tiran lanzas tres veces, entre los hilos
    jab = {'emit': sub('rice', 'red', skin='alice_lanza', ways=3, arc=0.6, layers=2, speed=108, speedEnd=84, aim=True)}
    shot('SH7_DOLLS', 'orb', 'yellow', skin='alice_muneca', ways=6, speed=108, rotStep=0.52, cooldown=3.1, delay=0.5,
         moves=[{'time': 0.7, 'to': 5}, {'time': 0.3}, jab, {'time': 0.4}, jab, {'time': 0.4}, jab, {'set': 44}])
    shot('SH7_THREADS', 'jellybean', 'cyan', ways=6, speed=72, rotStep=0.08, mirror='both', mirrorColors=['yellow'], cooldown=0.27, delay=0.4)
    # 2: a oscuras: el desfile cruza de lado a lado y cada muneca va dejando caer lo suyo
    crumb = [{'time': 0.62}, {'emit': sub('rice', 'blue', ways=3, arc=0.7, startAngle=PI / 2, speed=60)}]
    shot('SH7_PARADE', 'orb', 'yellow', skin='alice_muneca', ways=1, speed=62, startAngle=-PI / 2, cooldown=1.15, delay=0.4, moves=crumb * 6,
         origins=[{'x': -8, 'y': 26, 'abs': True, 'hand': 1}, {'x': 264, 'y': 48, 'abs': True, 'hand': -1}])
    shot('SH7_LAMPLIGHT', 'ball', 'yellow', ways=16, speed=66, rotStep=0.2, cooldown=1.5, delay=1.0)
    # 3: munecas con laser: apuntan, avisan, queman y se deshacen en lanzas
    shot('SH7_GUNNERS', 'orb', 'yellow', skin='alice_muneca', ways=5, arc=2.9, speed=104, cooldown=3.3, delay=0.5,
         moves=[{'time': 0.75, 'to': 0}, {'time': 0.15}, {'emit': sub('laser', 'cyan', ways=1, aim=True, warnDuration=0.95, activeDuration=0.4)}, {'time': 1.35},
                {'emit': sub('rice', 'red', skin='alice_lanza', ways=10, layers=2, speed=88, speedEnd=66, twist=0.31), 'end': True}])
    shot('SH7_LACE', 'jellybean', 'red', ways=9, layers=3, speed=92, speedEnd=62, twist=0.1, colors=['red', 'yellow', 'cyan'], mirror='shots', rotStep=0.1, cooldown=0.55, delay=0.9)
    # 4: las dos gigantes barren cada una con su mano y ella va tirando de los hilos
    shot('SH7_GIANT_L', 'rice', 'red', skin='alice_lanza', ways=5, arc=0.9, layers=4, speed=112, speedEnd=70, startAngle=0.75, rotStep=-0.2, group=6, cooldown=0.24, rest=1.7, delay=0.6)
    shot('SH7_GIANT_R', 'rice', 'blue', ways=5, arc=0.9, layers=4, speed=112, speedEnd=70, startAngle=0.75, rotStep=-0.2, group=6, cooldown=0.24, rest=1.7, delay=0.6,
         origins=[{'x': 0, 'y': 0, 'hand': -1}])
    shot('SH7_STRINGS', 'jellybean', 'yellow', ways=20, speed=112, delay=2.2, cooldown=2.9, rotStep=0.157,
         moves=[{'time': 0.8, 'to': 0}, {'time': 0.35}, {'turn': 1.7, 'color': 'cyan', 'set': 12, 'time': 0.9, 'to': 76}])
    C['castle7'] = {
        'stage': stage(shot, sub, 7, 2, 'blue', 'yellow', 'red'),
        'midboss': [phase(0, 'Dark Sign "The Shape Under the Bed"', 350, 32, ['SH7_GLOOM', 'SH7_BITE'], drift=70, every=5.1, moveAt=2.0, drops={'point': 2, 'powermini': 6, 'bomb': 1})],
        'phases': [
            phase(0, None, 350, 32, ['SH7_DOLLS', 'SH7_THREADS'], drift=45, every=3.1, moveAt=2.4),
            phase(0, 'Puppet Sign "Small Lights on Long Strings"', 400, 40, ['SH7_PARADE', 'SH7_LAMPLIGHT'], drift=60, every=4.6, moveAt=2.0,
                  veil={'lanterns': 3, 'ring': 17, 'ringSpeed': 40, 'balls': 3, 'rise': 0, 'bossLight': 50}, drops={'point': 3, 'life': 1}),
            phase(1, None, 360, 32, ['SH7_GUNNERS', 'SH7_LACE'], drift=40, every=3.3, moveAt=2.6),
            phase(1, 'Grand Puppet "Two Giants, One Pair of Hands"', 450, 44, ['SH7_STRINGS'], drift=30, every=5.8, moveAt=2.0,
                  partners=[{'boss': 'alicedoll', 'x': -72, 'y': 14, 'patterns': ['SH7_GIANT_L']}, {'boss': 'alicedoll', 'x': 72, 'y': 14, 'mirror': True, 'patterns': ['SH7_GIANT_R']}],
                  drops={'point': 6, 'bomb': 1}),
        ]}

    # --------------------------------------------------------------------------------------------- castillo 8, Nitori (y Daiyousei a mitad)
    shot('SH8_VINES', 'jellybean', 'green', ways=7, speed=84, rotStep=0.1, mirror='both', mirrorColors=['yellow'], group=16, cooldown=0.11, rest=1.35, groupStep=0.3, delay=0.5,
         moves=[{'time': 2.0, 'curve': 0.35}])
    shot('SH8_NECTAR', 'ball', 'yellow', ways=3, arc=0.5, layers=4, speed=112, speedEnd=70, aim=True, delay=2.2, cooldown=3.0)
    # 1: dos mangueras que barren la laguna y pompas que se quedan flotando
    shot('SH8_HOSES', 'ball', 'blue', skin='nitori_gota', ways=4, arc=0.9, layers=2, speed=122, speedEnd=112, startAngle=1.35, rotStep=-0.07, mirror='both', group=14, cooldown=0.125, rest=1.3, delay=0.5,
         moves=[{'time': 2.6, 'pull': PI / 2, 'force': 34, 'max': 128}])
    shot('SH8_BUBBLES', 'orb', 'blue', skin='nitori_burbuja', ways=5, arc=2.1, aim=True, speed=88, delay=1.9, cooldown=2.925, moves=[{'time': 1.2, 'mul': 0.55}])
    # 2: la valvula: pompas que aguantan la presion hasta que revientan, y la fuga
    shot('SH8_VALVE', 'orb', 'blue', skin='nitori_burbuja', ways=6, speed=104, rotStep=0.52, cooldown=2.1, delay=0.4,
         moves=[{'time': 0.9, 'to': 6}, {'time': 0.55}, {'emit': sub('ball', 'blue', skin='nitori_gota', ways=11, layers=2, speed=84, speedEnd=62, twist=0.285), 'end': True}])
    shot('SH8_LEAK', 'ball', 'cyan', ways=1, layers=6, speed=128, speedEnd=76, aim=True, cooldown=1.05, delay=1.0)
    # 3: surtidores a los lados que se cruzan en el aire y el corro de siempre
    shot('SH8_GEYSERS', 'ball', 'blue', skin='nitori_gota', ways=7, arc=1.0, layers=2, speed=132, speedEnd=104, startAngle=-2.72, group=5, cooldown=0.42, rest=1.3, delay=0.5, jitter=0.03,
         origins=two(24, 84, abs=True), moves=[{'time': 5, 'pull': PI / 2, 'force': 84, 'max': 120}])
    shot('SH8_SONAR', 'ball', 'cyan', ways=20, layers=2, speed=86, speedEnd=66, twist=0.157, aim=True, half=True, cooldown=1.49, delay=1.0)
    # 4: la riada: cortinas de agua que ondean de lado a lado con sus carriles, y pompas a la deriva
    sway = [{'time': 0.5}, {'curve': 1.35, 'time': 0.75}] + [{'curve': s * 1.35, 'time': 1.5} for s in (-1, 1, -1)]
    shot('SH8_FLOOD', 'ball', 'blue', skin='nitori_gota', ways=1, speed=82, group=8, cooldown=0.17, rest=0.8, delay=0.4, moves=sway,
         origins=[{'x': x, 'y': -8, 'abs': True} for x in range(-28, 300, 31)])
    shot('SH8_FLOATS', 'orb', 'blue', skin='nitori_burbuja', ways=1, aim=True, jitter=0.12, speed=74, cooldown=1.99, delay=1.7)
    shot('SH8_SPILL', 'rice', 'cyan', ways=2, arc=0.26, layers=2, speed=108, speedEnd=88, aim=True, cooldown=1.99, delay=2.6)
    C['castle8'] = {
        'stage': stage(shot, sub, 8, 2, 'cyan', 'blue', 'green'),
        'midboss': [phase(0, 'Fairy Sign "Vines With Nowhere to Be"', 350, 30, ['SH8_VINES', 'SH8_NECTAR'], move='warp', every=3.0, drops={'point': 2, 'powermini': 6, 'bomb': 1})],
        'phases': [
            phase(0, None, 360, 32, ['SH8_HOSES', 'SH8_BUBBLES'], drift=50, every=2.925, moveAt=2.3),
            phase(0, 'Water Sign "Do Not Turn This Valve"', 400, 38, ['SH8_VALVE', 'SH8_LEAK'], drift=44, every=4.2, moveAt=1.4, drops={'point': 3, 'life': 1}),
            phase(1, None, 370, 32, ['SH8_GEYSERS', 'SH8_SONAR'], drift=40, every=2.98, moveAt=2.2, cloak={'every': 5.96, 'at': 1.2, 'time': 2.8}),
            phase(1, 'Kappa Sign "Warranty Void If Submerged"', 460, 44, ['SH8_FLOOD', 'SH8_FLOATS', 'SH8_SPILL'], drift=36, every=5.97, moveAt=2.0, drops={'point': 6, 'bomb': 1}),
        ]}

    # --------------------------------------------------------------------------------------------- castillo 9, Aya (y Cirno a mitad)
    shot('SH9_RHOMBS', 'ball', 'cyan', poly=4, ways=28, layers=2, speed=104, speedEnd=78, rotStep=0.22, mirror='shots', mirrorColors=['blue'], cooldown=0.95, delay=0.5)
    shot('SH9_SHARDS', 'rice', 'blue', skin='cirno_carambano', ways=4, arc=0.7, layers=3, speed=122, speedEnd=82, aim=True, cooldown=1.9, delay=1.4)
    # 1: no para quieta: en cada sitio deja un abanico de plumas y un corro de hojas
    shot('SH9_FANS', 'feather', 'blue', skin='aya_pluma', ways=7, arc=1.35, layers=6, speed=156, speedEnd=78, aim=True, cooldown=1.35, delay=0.55)
    shot('SH9_LEAVES', 'star', 'yellow', skin='aya_hoja', ways=16, speed=66, rotStep=0.196, cooldown=0.45, delay=0.2)
    # 2: el tifon: dos espirales de hojas que se enroscan al reves, y la racha
    shot('SH9_TYPHOON', 'star', 'yellow', skin='aya_hoja', ways=4, speed=92, rotStep=0.2, mirror='both', group=18, cooldown=0.14, rest=1.0, delay=0.4, moves=[{'time': 2.6, 'curve': 0.72}])
    shot('SH9_HEADLINE', 'feather', 'blue', skin='aya_pluma', ways=3, arc=0.32, layers=6, speed=168, speedEnd=92, aim=True, cooldown=1.69, delay=1.1)
    shot('SH9_CONFETTI', 'rice', 'orange', ways=22, layers=2, speed=88, speedEnd=70, twist=0.14, rotStep=0.07, cooldown=1.13, delay=0.9)
    # 3: el viento cambia de lado: las plumas salen en corro y se van todas con el
    for side, pull, wait in (('R', 0.0, 0.5), ('L', PI, 2.0)):
        shot('SH9_GUST_' + side, 'feather', 'blue', skin='aya_pluma', ways=20, layers=3, speed=112, speedEnd=78, twist=0.105, cooldown=3.0, delay=wait, rotStep=0.1,
             moves=[{'time': 0.55}, {'time': 1.5, 'pull': pull, 'force': 62, 'max': 120}])
    shot('SH9_DRIFTERS', 'star', 'yellow', skin='aya_hoja', ways=1, speed=62, speedJitter=14, jitter=0.35, origins=TOP, scatterX=128, cooldown=0.13, delay=0.4)
    # 4: la foto: todo se queda quieto un momento y, al soltarse, cada pluma tira para donde quiere
    click = [{'time': 1.05, 'sync': 0.17, 'mul': 0.62}, {'set': 0, 'time': 0.7}]
    shot('SH9_POSE', 'feather', 'blue', skin='aya_pluma', ways=19, speed=148, rotStep=0.083, group=5, cooldown=0.17, rest=2.7, groupStep=0.2, mirror='groups', delay=0.5,
         moves=click + [{'turn': -0.85, 'setMul': 0.72}])
    shot('SH9_CANDID', 'star', 'yellow', skin='aya_hoja', ways=8, half=True, speed=112, rotStep=0.2, group=3, cooldown=0.17, rest=3.04, delay=0.5,
         moves=[{'time': 1.05, 'sync': 0.17, 'mul': 0.62}, {'set': 0, 'time': 0.7}, {'aim': True, 'jitter': 0.4, 'set': 20, 'time': 0.8, 'to': 104}])
    shot('SH9_CAPTION', 'rice', 'orange', ways=5, speed=62, rotStep=0.25, cooldown=0.22, delay=0.4)
    # 5: cruza la portada de lado a lado, cada vez mas deprisa: las hojas se quedan un momento donde ha pasado y caen; alguna pluma va a por quien mira. Entre carrera y carrera, posa
    shot('SH9_WAKE', 'star', 'yellow', skin='aya_hoja', ways=2, speed=24, speedJitter=16, jitter=3.1, cooldown=0.034, moves=[{'time': 0.5}, {'time': 3.0, 'pull': PI / 2, 'force': 56, 'max': 116}])
    shot('SH9_SCOOP', 'feather', 'blue', skin='aya_pluma', ways=1, speed=30, startAngle=PI, cooldown=0.12, delay=0.05,
         moves=[{'time': 0.7, 'to': 0}, {'aim': True, 'jitter': 0.12, 'set': 16, 'time': 0.7, 'to': 128}])
    shot('SH9_POSTER', 'feather', 'blue', skin='aya_pluma', ways=26, layers=2, speed=118, speedEnd=84, twist=0.12, rotStep=0.08, mirror='shots', cooldown=0.8, delay=0.5)
    shot('SH9_BYLINE', 'rice', 'orange', ways=5, arc=0.7, layers=4, speed=132, speedEnd=80, aim=True, cooldown=1.6, delay=0.9)
    C['castle9'] = {
        'stage': stage(shot, sub, 9, 2, 'orange', 'cyan', 'yellow'),
        'midboss': [phase(0, 'Ice Sign "Second Place Snowflake"', 380, 30, ['SH9_RHOMBS', 'SH9_SHARDS'], drift=46, every=3.8, moveAt=1.8, drops={'point': 2, 'powermini': 6, 'bomb': 1})],
        'phases': [
            phase(0, None, 380, 32, ['SH9_FANS', 'SH9_LEAVES'], move='stops', stops=[[128, 60], [52, 50], [204, 80], [96, 44], [166, 86], [64, 76]], every=1.35, moveTime=0.4,
                  drops={'point': 3, 'powermini': 4, 'life': 1}),
            phase(0, 'Wind Sign "Extra Edition From the Eye of the Storm"', 420, 40, ['SH9_TYPHOON', 'SH9_HEADLINE', 'SH9_CONFETTI'], drift=40, every=6.76, moveAt=3.0, drops={'point': 4, 'bomb': 1}),
            phase(1, None, 380, 32, ['SH9_GUST_R', 'SH9_GUST_L', 'SH9_DRIFTERS'], drift=60, every=3.0, moveAt=1.4, drops={'point': 3, 'powermini': 4, 'life': 1}),
            phase(1, 'Tengu Sign "Nobody Blinks on the Front Page"', 480, 44, ['SH9_POSE', 'SH9_CANDID', 'SH9_CAPTION'], drift=50, every=3.38, moveAt=2.5, drops={'point': 4, 'life': 1}),
            phase(2, 'Gale Sign "Tomorrow\'s News, Delivered Yesterday"', 430, 46, ['SH9_POSTER', 'SH9_BYLINE'], at=[128, 60],
                  rush={'at': 3.4, 'every': 12.4, 'step': 1.0, 'times': [0.83, 0.75, 0.67, 0.58, 0.5, 0.42, 0.33, 0.27], 'high': 80, 'low': 160, 'patterns': ['SH9_WAKE', 'SH9_SCOOP']}, drops={'point': 6}),
        ]}

    # --------------------------------------------------------------------------------------------- castillo 10, Sanae (y Mystia a mitad)
    wave10 = [{'curve': 1.5, 'time': 0.45}] + [{'curve': s * 1.5, 'time': 0.9} for s in (-1, 1, -1, 1)]
    shot('SH10_MELODY', 'ball', 'purple', ways=5, speed=84, rotStep=0.0, mirror='both', mirrorColors=['cyan'], group=9, cooldown=0.12, rest=0.9, groupStep=0.31, delay=0.5, moves=wave10)
    shot('SH10_REFRAIN', 'arrowhead', 'purple', ways=7, arc=1.1, layers=4, speed=116, speedEnd=80, aim=True, cooldown=1.86, delay=1.4)
    # 1: estrellas en dos manos, cinco brazos cada una, y un viento de tres capas
    shot('SH10_STARS', 'star', 'yellow', skin='sanae_estrella_verde', mirrorSkin='sanae_estrella_azul', ways=5, speed=92, rotStep=0.1, mirror='both', group=14, cooldown=0.13, rest=1.3,
         groupStep=0.25, delay=0.5)
    shot('SH10_BREEZE', 'rice', 'green', ways=22, layers=3, speed=108, speedEnd=74, twist=0.095, mirror='shots', rotStep=0.1, cooldown=1.0, delay=0.9)
    # 2: dos estrellas dibujadas linea a linea que luego se abren (`stars`), y los deseos, que caen
    # los pasos de cada bala del trazo: se queda quieta hasta que la estrella esta entera (`sync`, un paso de los 45) y entonces crecen todas a la vez
    shot('SH10_STROKE', 'star', 'yellow', skin='sanae_estrella_verde', mirrorSkin='sanae_estrella_azul', ways=1, speed=88,
         moves=[{'set': 0, 'time': 1.15, 'sync': 0.02}, {'time': 0.9, 'mul': 1.0}])
    shot('SH10_WISHES', 'star', 'yellow', skin='sanae_estrella_azul', ways=1, speed=64, speedJitter=14, jitter=0.16, origins=TOP, scatterX=128, cooldown=0.17, delay=0.6)
    shot('SH10_ANSWER', 'rice', 'yellow', ways=3, arc=0.4, layers=4, speed=124, speedEnd=84, aim=True, cooldown=2.62, delay=2.0)
    # 3: serpientes que ondulan en las dos manos y ranas que saltan hacia ella
    shot('SH10_SNAKES', 'ball', 'gray', skin='sanae_serpiente', ways=6, speed=92, mirror='both', group=9, cooldown=0.11, rest=1.7, groupStep=0.36, delay=0.5,
         moves=[{'curve': 2.1, 'time': 0.32}] + [{'curve': s * 2.1, 'time': 0.64} for s in (-1, 1, -1, 1, -1)])
    hop = [{'time': 0.6, 'mul': 0.05}, {'time': 0.25}, {'aim': True, 'jitter': 0.35, 'setMul': 1.0}]
    shot('SH10_FROGS', 'arrowhead', 'green', skin='sanae_rana', skinScale=1.2, ways=9, half=True, speed=165, jitter=0.1, aim=True, cooldown=2.58, delay=1.3,
         moves=hop + hop + [{'time': 0.6, 'mul': 0.05}, {'time': 0.25}, {'setMul': 0.5}])
    shot('SH10_DRIZZLE', 'rice', 'green', ways=16, layers=2, speed=84, speedEnd=62, twist=0.196, rotStep=0.09, mirror='shots', mirrorColors=['yellow'], cooldown=0.86, delay=0.7)
    # 4: cambia el tiempo: pilares que caen del cielo, corros de estrellas y, al final, las ranas
    shot('SH10_PILLARS', 'jellybean', 'yellow', ways=1, layers=9, speed=142, speedEnd=94, origins=TOP, scatterX=122, cooldown=0.4, delay=0.5)
    shot('SH10_HALO', 'star', 'yellow', skin='sanae_estrella_verde', mirrorSkin='sanae_estrella_azul', ways=18, speed=74, rotStep=0.12, mirror='shots', cooldown=0.5, delay=0.7)
    shot('SH10_LATE_FROGS', 'arrowhead', 'green', skin='sanae_rana', skinScale=1.2, ways=7, half=True, speed=160, jitter=0.12, aim=True, cooldown=3.1, delay=2.2,
         moves=hop + [{'time': 0.6, 'mul': 0.05}, {'time': 0.25}, {'setMul': 0.55}])
    C['castle10'] = {
        'stage': stage(shot, sub, 10, 3, 'green', 'blue', 'yellow'),
        'midboss': [phase(0, 'Song Sign "Requests Are Not Accepted"', 380, 30, ['SH10_MELODY', 'SH10_REFRAIN'], drift=60, every=3.72, moveAt=1.5, veil=NIGHT, drops={'point': 2, 'powermini': 6, 'bomb': 1})],
        'phases': [
            phase(0, None, 380, 32, ['SH10_STARS', 'SH10_BREEZE'], drift=50, every=2.99, moveAt=2.3, drops={'point': 3, 'bomb': 1}),
            phase(0, 'Miracle Sign "Rated Five Stars by the Local Frogs"', 430, 40, ['SH10_WISHES', 'SH10_ANSWER'],
                  stars={'at': 0.4, 'every': 2.62, 'time': 0.9, 'size': 42, 'steps': 45, 'spots': [[-62, 8], [62, 8]], 'pattern': 'SH10_STROKE'},
                  drops={'point': 3, 'powermini': 4, 'life': 1}),
            phase(1, None, 390, 32, ['SH10_SNAKES', 'SH10_FROGS', 'SH10_DRIZZLE'], drift=50, every=2.58, moveAt=1.5),
            phase(1, 'Divine Sign "Forecast: Frogs, Then Faith"', 480, 44, ['SH10_PILLARS', 'SH10_HALO', 'SH10_LATE_FROGS'], drift=50, every=3.1, moveAt=1.6, drops={'point': 6, 'life': 1}),
        ]}


def _last(shot, sub, C):
    # --------------------------------------------------------------------------------------------- castillo 11, Yuyuko (y Cirno a mitad)
    shot('SH11_FLURRY', 'rice', 'blue', skin='cirno_carambano', ways=16, layers=3, speed=112, speedEnd=68, twist=0.13, mirror='shots', rotStep=0.12, cooldown=0.72, delay=0.5)
    shot('SH11_CUBES', 'icecube', 'blue', skin='cirno_cubito', ways=5, arc=1.5, aim=True, speed=96, bounces=1, cooldown=2.16, delay=1.4)
    # 1: dos alas de mariposas que se van cerrando y las almas, detras
    shot('SH11_BUTTERFLIES', 'star', 'yellow', skin='yuyuko_mariposa_rosa', mirrorSkin='yuyuko_mariposa_cian', ways=6, arc=1.6, layers=2, speed=94, speedEnd=66, startAngle=1.05, rotStep=-0.13,
         mirror='both', group=6, cooldown=0.33, rest=1.35, delay=0.5, moves=[{'time': 2.5, 'curve': -0.14}])
    shot('SH11_SOULS', 'orb', 'blue', skin='yuyuko_hitodama', ways=4, arc=1.3, aim=True, speed=86, cooldown=3.0, delay=2.3)
    shot('SH11_INCENSE', 'jellybean', 'purple', ways=18, layers=2, speed=80, speedEnd=62, twist=0.174, rotStep=0.07, mirror='shots', mirrorColors=['cyan'], cooldown=1.0, delay=0.8)
    # 2: almas que pasean en curva y dejan petalos quietos; al rato, los petalos echan a andar
    petal = {'emit': sub('jellybean', 'purple', ways=2, startAngle=PI / 2, speed=3, moves=[{'time': 1.25}, {'color': 'cyan', 'set': 8, 'time': 1.4, 'to': 62}])}
    shot('SH11_STROLL', 'orb', 'blue', skin='yuyuko_hitodama', ways=5, speed=94, mirror='both', rotStep=0.42, cooldown=2.8, delay=0.5,
         moves=[x for _ in range(9) for x in ({'time': 0.24, 'curve': 0.55}, petal)])
    shot('SH11_ESCORT', 'star', 'yellow', skin='yuyuko_mariposa_rosa', ways=14, speed=70, aim=True, half=True, cooldown=1.4, delay=1.2)
    # 3: el vals: mariposas que salen con una mano, se quedan en el aire y vuelven con la otra
    waltz = [{'time': 1.0, 'curve': 0.7, 'mul': 0.3}, {'turn': -1.2, 'time': 1.0, 'curve': -0.5, 'mul': 0.85}]
    shot('SH11_WALTZ', 'star', 'yellow', skin='yuyuko_mariposa_cian', mirrorSkin='yuyuko_mariposa_rosa', ways=9, speed=112, rotStep=0.12, mirror='both', group=5, cooldown=0.28, rest=1.6,
         groupStep=0.2, delay=0.5, moves=waltz)
    shot('SH11_SLEEVE', 'rice', 'purple', ways=5, arc=0.55, layers=5, speed=132, speedEnd=78, aim=True, cooldown=2.72, delay=1.9)
    # 4: el cerezo: una flor de cinco petalos que se abre capa a capa, y los que se le caen
    shot('SH11_CHERRY', 'star', 'yellow', skin='yuyuko_mariposa_rosa', mirrorSkin='yuyuko_mariposa_cian', ways=30, petals=5, depth=0.5, speed=104, rotStep=0.105, speedStep=-3,
         mirror='groups', group=5, cooldown=0.26, rest=1.75, delay=0.5)
    shot('SH11_FALLING', 'jellybean', 'purple', ways=1, speed=48, speedJitter=14, jitter=0.4, origins=TOP, scatterX=128, cooldown=0.09, delay=0.4)
    shot('SH11_LAST_GUESTS', 'orb', 'blue', skin='yuyuko_hitodama', ways=3, arc=0.9, aim=True, speed=96, cooldown=2.79, delay=2.0)
    # 5: ya no se le puede dar; hay que quedarse hasta que caiga el ultimo petalo (`survive`), y cada vez cae uno mas
    shot('SH11_STAY', 'star', 'yellow', skin='yuyuko_mariposa_rosa', mirrorSkin='yuyuko_mariposa_cian', ways=16, speed=66, rotStep=0.13, mirror='shots', cooldown=0.62, delay=0.5)
    shot('SH11_REMEMBER', 'orb', 'blue', skin='yuyuko_hitodama', ways=7, speed=88, half=True, rotStep=0.4, cooldown=2.9, delay=1.2,
         moves=[{'time': 0.9, 'to': 6}, {'time': 0.4}, {'emit': sub('ball', 'purple', ways=8, speed=64), 'end': True}])
    shot('SH11_GOODBYE', 'rice', 'purple', ways=5, arc=0.7, layers=4, speed=124, speedEnd=76, aim=True, cooldown=2.3, delay=1.0)
    C['castle11'] = {
        'stage': stage(shot, sub, 11, 3, 'cyan', 'purple', 'blue'),
        'midboss': [phase(0, 'Ice Sign "Still Not a Snowman"', 330, 28, ['SH11_FLURRY', 'SH11_CUBES'], drift=50, every=4.32, moveAt=2.0, drops={'point': 3, 'powermini': 6, 'bomb': 1})],
        'phases': [
            phase(0, None, 390, 32, ['SH11_BUTTERFLIES', 'SH11_SOULS', 'SH11_INCENSE'], drift=50, every=3.0, moveAt=2.2, drops={'point': 3, 'powermini': 4, 'bomb': 1}),
            phase(0, 'Soul Sign "An Evening Walk, One Way"', 430, 40, ['SH11_STROLL', 'SH11_ESCORT'], drift=40, every=5.6, moveAt=2.4, drops={'point': 3, 'life': 1, 'bomb': 1}),
            phase(1, None, 400, 32, ['SH11_WALTZ', 'SH11_SLEEVE'], drift=46, every=2.72, moveAt=1.8),
            phase(1, 'Blossom Sign "The Tree That Blooms for Nobody"', 540, 48, ['SH11_CHERRY', 'SH11_FALLING', 'SH11_LAST_GUESTS'], drift=36, every=5.58, moveAt=1.7, drops={'point': 6, 'life': 1}),
            phase(2, 'Farewell Sign "Stay Until the Last Petal"', 100, 34, ['SH11_STAY', 'SH11_REMEMBER', 'SH11_GOODBYE'], at=[128, 76], survive=True,
                  cycle=[['SH11_STAY'], ['SH11_STAY', 'SH11_REMEMBER'], ['SH11_STAY', 'SH11_REMEMBER', 'SH11_GOODBYE']], cycleTime=[9.0, 12.0, 14.0], drops={'point': 8}),
        ]}

    # --------------------------------------------------------------------------------------------- castillo 12, Kaguya (y Rumia a mitad)
    shot('SH12_ECLIPSE', 'ball', 'purple', ways=24, layers=2, speed=96, speedEnd=70, twist=0.13, rotStep=0.1, mirror='shots', mirrorColors=['red'], group=4, cooldown=0.42, rest=1.2, delay=0.5)
    shot('SH12_FANGS', 'orb', 'purple', ways=2, arc=0.55, layers=3, speed=118, speedEnd=82, aim=True, cooldown=2.46, delay=1.8)
    # 1: las joyas de los cinco colores, una capa de cada, torcidas; y el bambu, apuntado
    shot('SH12_JEWELS', 'ball', 'blue', skins=JEWELS, ways=11, layers=5, speed=108, speedEnd=62, twist=0.115, mirror='shots', rotStep=0.17, cooldown=0.95, delay=0.5)
    shot('SH12_SPLINTERS', 'jellybean', 'green', skin='kaguya_bambu', ways=4, arc=0.5, layers=4, speed=136, speedEnd=84, aim=True, cooldown=1.9, delay=1.4)
    # 2: el bambusal: brotes que asoman por arriba y crecen de golpe hacia abajo, y la luna
    grow = [{'time': 0.8, 'mul': 0.12}, {'time': 0.7, 'mul': 1.0}]
    for tag, x0, wait in (('A', 10, 0.4), ('B', 32, 1.45)):
        shot('SH12_GROVE_' + tag, 'jellybean', 'green', skin='kaguya_bambu', ways=1, layers=6, speed=128, speedEnd=74, cooldown=2.1, delay=wait, moves=grow,
             origins=[{'x': x0 + 44 * i, 'y': 0, 'abs': True} for i in range(6)])
    shot('SH12_MOON', 'ball', 'blue', skin='kaguya_joya_blanca', ways=22, layers=2, speed=82, speedEnd=64, twist=0.143, rotStep=0.09, cooldown=1.4, delay=0.9)
    shot('SH12_GOLD', 'rice', 'yellow', ways=3, arc=0.4, layers=3, speed=120, speedEnd=86, aim=True, cooldown=2.1, delay=2.0)
    # 3: corros de joyas que se paran a la vez, cambian de color y siguen de lado, cada mano al suyo
    trade = [{'time': 0.95, 'sync': 0.2, 'mul': 0.4}, {'set': 0, 'time': 0.55}]
    shot('SH12_TRADE_A', 'ball', 'blue', skin='kaguya_joya_roja', ways=20, speed=132, rotStep=0.08, group=4, cooldown=0.2, rest=2.0, groupStep=0.15, delay=0.5,
         moves=trade + [{'turn': 1.25, 'skin': 'kaguya_joya_amarilla', 'set': 14, 'time': 0.8, 'to': 82}])
    shot('SH12_TRADE_B', 'ball', 'blue', skin='kaguya_joya_azul', ways=20, half=True, speed=132, rotStep=0.08, group=4, cooldown=0.2, rest=2.0, groupStep=0.15, delay=0.5,
         origins=[{'x': 0, 'y': 0, 'hand': -1}], moves=trade + [{'turn': 1.25, 'skin': 'kaguya_joya_verde', 'set': 14, 'time': 0.8, 'to': 82}])
    # 4: cinco encargos, uno detras de otro, cada uno con su joya
    shot('SH12_GIFT_FIRE', 'ball', 'red', skin='kaguya_joya_roja', ways=9, arc=1.5, layers=6, speed=138, speedEnd=66, aim=True, cooldown=1.1, delay=0.2)
    shot('SH12_GIFT_DRAGON', 'ball', 'blue', skin='kaguya_joya_azul', ways=5, speed=104, mirror='both', cooldown=0.1, delay=0.2, rotStep=0.03,
         moves=[{'curve': 1.7, 'time': 0.5}, {'curve': -1.7, 'time': 1.0}, {'curve': 1.7, 'time': 1.0}])
    shot('SH12_GIFT_BOWL', 'ball', 'green', skin='kaguya_joya_verde', ways=20, layers=3, speed=98, speedEnd=66, twist=0.105, rotStep=0.12, mirror='shots', cooldown=0.62, delay=0.2)
    shot('SH12_GIFT_SHELL', 'ball', 'yellow', skin='kaguya_joya_amarilla', ways=8, arc=1.2, layers=3, speed=116, speedEnd=74, startAngle=-1.25, rotStep=0.22, cooldown=0.42, delay=0.2,
         origins=two(8, 30, abs=True))
    shot('SH12_GIFT_BRANCH', 'ball', 'gray', skins=JEWELS, ways=14, layers=5, speed=118, speedEnd=62, twist=0.224, rotStep=0.2, mirror='shots', cooldown=0.85, delay=0.2)
    # 5: la noche que no se acaba: los corros salen, se paran, vuelven por donde han venido, cruzan el centro y se van por el otro lado
    back = [{'time': 1.15, 'to': 0}, {'time': 0.3}, {'turn': PI - 0.42, 'skin': 'kaguya_joya_azul', 'set': 8, 'time': 0.9, 'mul': 0.62}]
    shot('SH12_ETERNAL', 'ball', 'blue', skin='kaguya_joya_blanca', ways=18, speed=126, rotStep=0.0, mirror='both', group=3, cooldown=0.34, rest=2.3, groupStep=0.17, delay=0.5, moves=back)
    shot('SH12_MINUTES', 'jellybean', 'green', skin='kaguya_bambu', ways=6, speed=72, rotStep=0.13, mirror='shots', cooldown=0.22, delay=0.6)
    shot('SH12_SECOND_HAND', 'ball', 'red', skin='kaguya_joya_roja', ways=3, arc=0.34, layers=4, speed=128, speedEnd=82, aim=True, cooldown=2.98, delay=2.2)
    C['castle12'] = {
        'stage': stage(shot, sub, 12, 3, 'purple', 'yellow', 'cyan'),
        'midboss': [phase(0, 'Moon Sign "Who Ate the Other Half"', 400, 30, ['SH12_ECLIPSE', 'SH12_FANGS'], drift=60, every=4.92, moveAt=1.8, drops={'point': 2, 'powermini': 6, 'bomb': 1})],
        'phases': [
            phase(0, None, 420, 32, ['SH12_JEWELS', 'SH12_SPLINTERS'], drift=50, every=3.8, moveAt=1.8, drops={'point': 3, 'powermini': 4, 'life': 1}),
            phase(0, 'Impossible Request "Bamboo, but Upside Down"', 460, 40, ['SH12_GROVE_A', 'SH12_GROVE_B', 'SH12_MOON', 'SH12_GOLD'], drift=30, every=4.2, moveAt=2.0, drops={'point': 3, 'bomb': 1}),
            phase(1, None, 420, 32, ['SH12_TRADE_A', 'SH12_TRADE_B', 'SH12_GOLD'], drift=44, every=2.6, moveAt=1.3),
            phase(1, 'Impossible Request "Five Gifts and One Refund"', 500, 45, ['SH12_GIFT_FIRE', 'SH12_GIFT_DRAGON', 'SH12_GIFT_BOWL', 'SH12_GIFT_SHELL', 'SH12_GIFT_BRANCH'],
                  move='stops', stops=[[128, 56], [92, 56], [128, 56], [164, 56], [128, 56]], every=3.0, moveTime=0.6,
                  cycle=[['SH12_GIFT_FIRE'], ['SH12_GIFT_DRAGON'], ['SH12_GIFT_BOWL'], ['SH12_GIFT_SHELL'], ['SH12_GIFT_BRANCH']], cycleTime=3.0, drops={'point': 3, 'life': 1, 'bomb': 1}),
            phase(2, 'Eternal Sign "One More Minute of Moonlight"', 580, 55, ['SH12_ETERNAL', 'SH12_MINUTES', 'SH12_SECOND_HAND'], at=[128, 72], last=True, drops={'point': 6}),
        ]}

    # --------------------------------------------------------------------------------------------- castillo 13, Utsuho (y Meiling a mitad)
    shot('SH13_COLORS', 'ball', 'red', ways=11, layers=7, speed=116, speedEnd=62, twist=0.082, colors=RAINBOW, mirror='shots', rotStep=0.14, cooldown=1.05, delay=0.5)
    shot('SH13_KICK', 'star', 'yellow', skin='meiling_flor', ways=5, arc=0.8, layers=2, speed=118, speedEnd=88, aim=True, cooldown=2.1, delay=1.5)
    # 1: chispas en dos manos y un sol que viene de frente
    shot('SH13_SPARKS', 'ball', 'orange', ways=9, layers=3, speed=106, speedEnd=70, twist=0.12, colors=['yellow', 'orange', 'red'], mirror='shots', rotStep=0.16, group=8, cooldown=0.24,
         rest=1.1, delay=0.4)
    shot('SH13_FIREBALL', 'sunflower', 'yellow', skin='utsuho_sol', ways=1, aim=True, speed=112, cooldown=2.78, delay=1.9)
    # 2: soles pequenos que se pasean soltando llamaradas
    puff = {'emit': sub('ball', 'orange', ways=10, half=True, speed=66)}
    shot('SH13_SUNLETS', 'sunflower', 'yellow', skin='utsuho_sol', skinScale=0.8, ways=5, speed=44, rotStep=0.63, cooldown=3.6, delay=0.4, moves=[x for _ in range(4) for x in ({'time': 0.9}, puff)])
    shot('SH13_FEEDING', 'star', 'yellow', skin='utsuho_chispa', ways=5, arc=1.0, layers=3, speed=122, speedEnd=82, aim=True, cooldown=1.8, delay=1.2)
    # 3: brasas que suben y llueven, y anillos de ascuas
    shot('SH13_ERUPTION', 'ball', 'red', ways=11, arc=2.1, layers=2, speed=128, speedEnd=92, startAngle=PI, colors=['red', 'yellow'], jitter=0.07, speedJitter=8, group=4, cooldown=0.3, rest=1.2,
         delay=0.5, moves=[{'time': 5, 'pull': PI / 2, 'force': 78, 'max': 112}])
    shot('SH13_ASH', 'rice', 'orange', ways=20, layers=2, speed=88, speedEnd=66, twist=0.157, aim=True, mirror='shots', cooldown=1.05, delay=1.0)
    # 4: las barras de control: laseres que avisan, y el calor, que sale entre ellas
    shot('SH13_RODS', 'laser', 'orange', ways=8, half=True, rotStep=0.26, mirror='shots', cooldown=2.4, delay=0.5, warnDuration=1.1, activeDuration=0.6)
    shot('SH13_HEAT', 'ball', 'red', ways=24, petals=8, depth=0.3, layers=2, speed=96, speedEnd=74, colors=['red', 'orange'], rotStep=0.13, cooldown=0.8, delay=0.8)
    shot('SH13_STEAM', 'star', 'yellow', skin='utsuho_chispa', ways=3, arc=0.6, layers=2, aim=True, speed=112, speedEnd=88, cooldown=2.4, delay=2.0)
    # 5: todo cae hacia dentro: corros que nacen fuera de la pantalla y se cierran sobre el horno; lo que traga, lo escupe
    shot('SH13_INTAKE', 'ball', 'red', ways=30, radius=236, skew=PI - 0.16, speed=78, mirror='shots', mirrorColors=['yellow'], rotStep=0.07, cooldown=0.62, delay=0.2, noBoundsTime=3.2,
         moves=[{'time': 2.95}, {'end': True}])
    shot('SH13_EXHAUST', 'star', 'yellow', skin='utsuho_chispa', ways=13, speed=72, rotStep=0.21, mirror='shots', cooldown=1.24, delay=1.4)
    # 6: soles que rebotan por todo el horno y protuberancias que se curvan en dos manos
    shot('SH13_LOOSE_SUNS', 'sunflower', 'yellow', skin='utsuho_sol', skinScale=0.8, ways=2, arc=1.7, startAngle=0.25, speed=74, bounces=2, mirror='shots', cooldown=3.6, delay=0.5)
    shot('SH13_FLARES', 'ball', 'orange', ways=6, layers=3, speed=104, speedEnd=76, twist=0.09, colors=['yellow', 'orange', 'red'], rotStep=0.11, mirror='both', group=7, cooldown=0.24, rest=1.4,
         groupStep=0.26, delay=0.5, moves=[{'time': 1.8, 'curve': 0.55}])
    shot('SH13_NOON', 'star', 'yellow', skin='utsuho_chispa', ways=18, speed=78, aim=True, half=True, cooldown=2.84, delay=2.2)
    C['castle13'] = {
        'stage': stage(shot, sub, 13, 3, 'orange', 'red', 'yellow'),
        'midboss': [phase(0, 'Color Sign "Overtime in Seven Shades"', 380, 32, ['SH13_COLORS', 'SH13_KICK'], drift=60, every=4.2, moveAt=2.0, drops={'point': 4})],
        'phases': [
            phase(0, None, 390, 30, ['SH13_SPARKS', 'SH13_FIREBALL'], drift=50, every=2.78, moveAt=2.1, drops={'point': 2, 'powermini': 6, 'bomb': 1}),
            phase(0, 'Fusion Sign "Somebody Fed the Sun"', 450, 38, ['SH13_SUNLETS', 'SH13_FEEDING'], drift=36, every=7.2, moveAt=3.0, drops={'point': 3, 'life': 1}),
            phase(1, None, 410, 30, ['SH13_ERUPTION', 'SH13_ASH'], drift=50, every=4.2, moveAt=1.6, drops={'point': 3, 'powermini': 4, 'bomb': 1}),
            phase(1, 'Reactor Sign "Please Do Not Lean on the Rods"', 480, 42, ['SH13_RODS', 'SH13_HEAT', 'SH13_STEAM'], at=[128, 56], drops={'point': 3, 'bomb': 1}),
            phase(2, 'Furnace Sign "Every Road Ends at the Chimney"', 500, 42, ['SH13_INTAKE', 'SH13_EXHAUST'], at=[128, 64], drops={'point': 3, 'life': 1}),
            phase(3, 'Sun Sign "The Day Nobody Turned Off"', 540, 50, ['SH13_LOOSE_SUNS', 'SH13_FLARES', 'SH13_NOON'], drift=40, every=5.68, moveAt=1.9, pull={'force': 34}, drops={'point': 6, 'life': 1}),
        ]}

    # --------------------------------------------------------------------------------------------- castillo 14, los invitados y Remilia
    # Daiyousei: dos ramas de hojas que florecen a mitad
    shot('SH14_SPRIGS', 'jellybean', 'green', ways=6, speed=96, rotStep=0.14, mirror='both', mirrorColors=['yellow'], group=8, cooldown=0.17, rest=1.4, groupStep=0.3, delay=0.5,
         moves=[{'time': 1.1, 'curve': 0.5}, {'emit': sub('rice', 'yellow', ways=2, arc=1.0, speed=74), 'setMul': 0.8}])
    shot('SH14_CURTSY', 'ball', 'green', ways=4, arc=0.6, layers=4, speed=116, speedEnd=74, aim=True, cooldown=2.59, delay=1.9)
    # Rumia: llega con la luz apagada: dos lunas menguantes que se cierran
    shot('SH14_CRESCENT', 'ball', 'purple', ways=11, arc=2.0, layers=3, speed=112, speedEnd=72, startAngle=1.3, rotStep=-0.2, mirror='both', mirrorColors=['red'], group=4, cooldown=0.34, rest=1.5,
         delay=0.5, moves=[{'time': 1.6, 'curve': -0.28}])
    shot('SH14_DARK_ORBS', 'orb', 'purple', ways=8, speed=62, rotStep=0.2, cooldown=1.26, delay=0.9)
    # Cirno: todos los colores sueltos, se congelan a la vez y se derriten cada uno por su lado
    shot('SH14_SNOWGLOBE', 'ball', 'red', ways=14, speed=106, speedJitter=34, jitter=0.2, rotStep=0.31, colors=['red'], group=8, cooldown=0.1, rest=3.4, delay=0.4)
    shot('SH14_SNOWGLOBE_2', 'ball', 'yellow', ways=8, speed=88, speedJitter=34, jitter=0.2, rotStep=0.47, group=8, cooldown=0.1, rest=3.4, delay=0.4)
    shot('SH14_COLD_SHOULDER', 'rice', 'blue', skin='cirno_carambano', ways=5, arc=0.8, layers=5, speed=136, speedEnd=82, aim=True, cooldown=2.05, delay=2.5)
    # Mystia: la banda: notas en ondas y, en el estribillo, un abanico
    wave = [{'curve': 1.7, 'time': 0.4}] + [{'curve': s * 1.7, 'time': 0.8} for s in (-1, 1, -1, 1)]
    shot('SH14_BASSLINE', 'ball', 'purple', ways=7, speed=86, mirror='both', mirrorColors=['cyan'], group=8, cooldown=0.13, rest=0.95, groupStep=0.24, delay=0.4, moves=wave)
    shot('SH14_CHORUS', 'arrowhead', 'green', ways=9, arc=1.5, layers=4, speed=126, speedEnd=78, aim=True, cooldown=1.86, delay=1.2)
    # Meiling: el muro de siete colores, que gira
    shot('SH14_WALL', 'rice', 'red', ways=10, layers=7, speed=122, speedEnd=66, twist=-0.09, colors=RAINBOW, mirror='both', rotStep=0.1, cooldown=1.3, delay=0.5)
    shot('SH14_PALM', 'star', 'yellow', skin='meiling_flor', ways=12, speed=80, aim=True, half=True, cooldown=1.95, delay=1.3)
    # Remilia 1: murcielagos en dos bandadas que se cruzan y gotas grandes
    shot('SH14_BATS', 'star', 'yellow', skin='remilia_murcielago', ways=4, arc=1.05, speed=98, startAngle=1.05, rotStep=-0.15, mirror='both', group=7, cooldown=0.24, rest=1.18,
         delay=0.4, moves=[{'time': 2, 'curve': -0.3}])
    shot('SH14_DROPS', 'orb', 'red', skin='remilia_bala_roja', ways=11, speed=84, aim=True, half=True, cooldown=2.62, delay=1.9)
    shot('SH14_RUBIES', 'rice', 'red', ways=16, layers=2, speed=84, speedEnd=66, twist=0.19, rotStep=0.1, mirror='shots', cooldown=0.87, delay=0.7)
    # Remilia 2: copas que se quedan en la mesa y se derraman hacia ella
    shot('SH14_GLASSES', 'orb', 'red', skin='remilia_bala_roja', ways=7, speed=112, rotStep=0.45, cooldown=2.6, delay=0.4,
         moves=[{'time': 0.8, 'to': 4}, {'time': 0.4}, {'emit': sub('ball', 'red', ways=5, arc=0.9, layers=4, speed=116, speedEnd=68, aim=True), 'end': True}])
    shot('SH14_TOAST', 'jellybean', 'purple', ways=8, speed=74, rotStep=0.11, mirror='both', mirrorColors=['red'], cooldown=0.44, delay=0.5)
    # Remilia 3: el telon: dos cortinas que se cierran, lanzas, laseres y la reverencia
    shot('SH14_CURTAIN', 'rice', 'red', ways=8, layers=3, speed=106, speedEnd=70, twist=0.075, rotStep=0.09, mirror='both', mirrorColors=['purple'], group=6, cooldown=0.27, rest=1.65,
         groupStep=0.2, delay=0.4, moves=[{'time': 1.6, 'curve': 0.4}])
    shot('SH14_LANCES', 'ball', 'blue', skin='remilia_lanza', ways=5, arc=1.3, aim=True, speed=30, cooldown=3.0, delay=1.9, moves=[{'time': 0.7}, {'time': 0.5, 'to': 215}])
    shot('SH14_FOOTLIGHTS', 'laser', 'red', ways=9, half=True, rotStep=0.21, mirror='shots', cooldown=3.0, delay=0.5, warnDuration=1.1, activeDuration=0.5)
    # balas grandes que van dejando gotas; las gotas se quedan donde estan y, al rato, echan a andar de lado
    stain = {'emit': sub('ball', 'red', ways=1, speed=52, moves=[{'set': 0, 'time': 1.7}, {'turn': 1.35, 'jitter': 0.35, 'time': 1.0, 'mul': 1.0}])}
    shot('SH14_ENCORE', 'orb', 'red', skin='remilia_bala_roja', ways=11, speed=116, rotStep=0.285, mirror='shots', cooldown=1.9, delay=0.3, moves=[{'time': 0.24}, stain] * 10)
    shot('SH14_BOUQUET', 'star', 'yellow', skin='remilia_murcielago', ways=12, speed=112, rotStep=0.26, cooldown=1.5, delay=0.9,
         moves=[{'time': 0.8, 'to': 0}, {'time': 0.35}, {'aim': True, 'jitter': 0.5, 'set': 20, 'time': 0.8, 'to': 104}])
    look = lambda boss, who=None: dict({'boss': boss}, **({'who': who} if who else {}))
    C['castle14'] = {
        'stage': stage(shot, sub, 14, 3, 'red', 'purple', 'blue'),
        'phases': [
            phase(0, 'Fairy Sign "First on the Guest List"', 390, 30, ['SH14_SPRIGS', 'SH14_CURTSY'], move='warp', every=2.59, drops={'point': 2, 'powermini': 2}, **look('daiyousei', 'Daiyousei')),
            phase(1, 'Dark Sign "Arriving With the Lights Off"', 400, 32, ['SH14_CRESCENT', 'SH14_DARK_ORBS'], drift=44, every=2.52, moveAt=1.6, veil={'lanterns': 0, 'rise': 0, 'light': 62, 'bossLight': 58, 'grow': 170}, drops={'point': 2, 'bomb': 1}, **look('rumia', 'Rumia')),
            phase(2, 'Freeze Sign "Fashionably Cold"', 430, 36, ['SH14_SNOWGLOBE', 'SH14_SNOWGLOBE_2', 'SH14_COLD_SHOULDER'], drift=50, every=4.1, moveAt=2.9, drops={'point': 2, 'life': 1}, frost={'every': 4.1, 'at': 1.75, 'time': 0.9, 'to': 60},
                  **look('cirno', 'Cirno')),
            phase(3, 'Song Sign "House Band at Midnight"', 450, 38, ['SH14_BASSLINE', 'SH14_CHORUS'], drift=56, every=3.72, moveAt=1.4, veil=NIGHT, drops={'point': 2, 'bomb': 1}, **look('mystia', 'Mystia Lorelei')),
            phase(4, 'Color Sign "The Gatekeeper\'s Night Off"', 470, 40, ['SH14_WALL', 'SH14_PALM'], drift=40, every=3.9, moveAt=1.9, drops={'point': 3, 'bomb': 1}, **look('meiling', 'Hong Meiling')),
            phase(5, None, 430, 34, ['SH14_BATS', 'SH14_DROPS', 'SH14_RUBIES'], drift=56, every=2.62, moveAt=1.8, drops={'point': 3, 'life': 1}, **look('remilia', 'Remilia Scarlet')),
            phase(5, 'Blood Sign "A Toast to Whoever Is Left"', 480, 42, ['SH14_GLASSES', 'SH14_TOAST'], drift=44, every=5.2, moveAt=2.3, drops={'point': 3, 'powermini': 2, 'bomb': 1}, **look('remilia')),
            phase(6, 'Scarlet Sign "The Hostess Bows Last"', 600, 60, ['SH14_CURTAIN', 'SH14_LANCES', 'SH14_FOOTLIGHTS', 'SH14_ENCORE', 'SH14_BOUQUET'], at=[128, 60],
                  cycle=[['SH14_CURTAIN', 'SH14_LANCES'], ['SH14_ENCORE', 'SH14_FOOTLIGHTS'], ['SH14_CURTAIN', 'SH14_BOUQUET']], cycleTime=[6.0, 6.0, 6.0], drops={'point': 6}, **look('remilia')),
        ]}
