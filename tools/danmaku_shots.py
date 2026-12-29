"""Patrones al estilo de los Touhou de verdad (27/12/2026; el los pidio: los de antes se sentian flojos).

Que hace buenos a los de ZUN, visto en los ataques de Touhou 10 y 11 (solo para aprender: ninguno se calca):
  - cada disparo es una figura entera: 30 a 130 balas en 2 a 8 capas de distinta velocidad, torcidas unas respecto a otras;
  - dos manos: la misma figura en espejo, y donde se cruzan esta el dibujo;
  - ritmo: rafaga, descanso y otra vez del reves, para poder leerla y colocarse;
  - dos cosas a la vez: una fija, que hace las paredes, y otra apuntada, que obliga a moverse;
  - las balas no van siempre rectas: frenan, curvan, caen, se paran y vuelven a apuntar.

Los tipos `shot` y `moves` los explica source/objects/danmaku/DmPattern.hx (DmVolley y DmMove). Aqui estan los disenos y que castillo los usa.
Velocidades en pixeles de ToD por segundo (campo de 256 x 280), tiempos en segundos y angulos en radianes desde abajo (o desde ella con `aim`).

  python tools/danmaku_shots.py            comprueba y dice que cambiaria
  python tools/danmaku_shots.py --poner    ya no escribe nada (29/12/2026): los castillos se cambian en su JSON

**Esto es historia desde el 29/12/2026**: las cartas nuevas, la dificultad (entre Easy y Normal), las bombas y los nombres que ha cambiado el estan solo en
assets/shared/data/danmaku. Los disenos de aqui son los de partida, en Normal, y todavia traen las jefas intermedias, que ya no existen.
"""
import json
import math
import os
import sys

PI = math.pi
TAU = PI * 2
DATA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'shared', 'data', 'danmaku')
PATTERNS = {}


def shot(name, bullet, color, **k):
    assert name not in PATTERNS, 'dos patrones con el mismo nombre: ' + name
    PATTERNS[name] = dict({'type': 'shot', 'bullet': bullet, 'color': color}, **{a: (round(v, 4) if isinstance(v, float) else v) for a, v in k.items()})


def sub(bullet, color, **k):
    return dict({'type': 'shot', 'bullet': bullet, 'color': color}, **k)


# ------------------------------------------------------------------------------------------------- hadas de los caminos (cualquier castillo)
# las hadas pequenas: un abanico corto de dos capas; las que bajan rectas, un anillo doble torcido, con hueco para quien juega
shot('SH_FAIRY_FAN_BLUE', 'rice', 'blue', ways=3, arc=0.42, layers=3, speed=104, speedEnd=70, aim=True, delay=0.7, cooldown=1.9)
shot('SH_FAIRY_FAN_RED', 'rice', 'red', ways=3, arc=0.42, layers=3, speed=104, speedEnd=70, aim=True, delay=0.7, cooldown=1.9)
shot('SH_FAIRY_PAIR_GREEN', 'jellybean', 'green', ways=2, arc=0.2, layers=4, speed=112, speedEnd=64, aim=True, delay=0.6, cooldown=1.7)
shot('SH_FAIRY_RING_RED', 'ball', 'red', ways=14, layers=2, speed=78, speedEnd=58, twist=0.224, aim=True, half=True, delay=0.7, cooldown=1.8)
shot('SH_FAIRY_RING_BLUE', 'ball', 'blue', ways=14, layers=2, speed=78, speedEnd=58, twist=-0.224, aim=True, half=True, delay=0.7, cooldown=1.8)
# la mandragora: al asomar, una flor de tres capas que se abre y se frena
shot('SH_MANDRAGORA_BLOOM', 'jellybean', 'purple', ways=10, layers=3, speed=120, speedEnd=84, twist=0.105, aim=True, half=True, delay=0.6, cooldown=2.6,
     colors=['purple', 'purple', 'yellow'], moves=[{'time': 0.7, 'mul': 0.55}])
# la polilla: rueda de cuatro brazos en las dos manos, cinco tiros y descanso
shot('SH_MOTH_WHEEL', 'ball', 'yellow', ways=5, layers=2, speed=88, speedEnd=70, rotStep=0.19, mirror='both', mirrorColors=['orange'], group=6, cooldown=0.17,
     rest=1.5, delay=0.8)
# el hada de las burbujas: gotas que suben y caen
shot('SH_BUBBLE_SPLASH', 'jellybean', 'cyan', ways=7, arc=2.0, layers=2, speed=96, speedEnd=66, startAngle=PI, delay=0.7, cooldown=1.6, jitter=0.05,
     moves=[{'time': 3.0, 'pull': round(PI / 2, 4), 'force': 86, 'max': 100}])

# ------------------------------------------------------------------------------------------------- castillo 1, Suwako
# 1, sin carta: ranas y hojas de arroz en dos manos, siete tiros y descanso; en el descanso, un tiro de ranas a por ella
shot('SH_SUWAKO_WEAVE', 'rice', 'green', ways=6, layers=3, speed=92, speedEnd=68, twist=0.07, rotStep=0.15, mirror='both', mirrorColors=['yellow'], group=8,
     cooldown=0.2, rest=1.7, groupStep=0.3, delay=0.6)
shot('SH_SUWAKO_CROAK', 'arrowhead', 'green', skin='suwako_rana', skinScale=1.2, ways=3, arc=0.66, layers=3, speed=112, speedEnd=76, aim=True, delay=2.35, cooldown=3.1)

# 2, «Puddle Jumping Season»: ranas que saltan de charco en charco (se paran, la miran y saltan otra vez) y salpican al caer
SPLASH = sub('jellybean', 'cyan', ways=6, layers=1, speed=58, half=True)
HOP = [{'time': 0.62, 'mul': 0.05}, {'time': 0.28, 'emit': SPLASH}, {'aim': True, 'jitter': 0.32, 'setMul': 1.0, 'time': 0.62, 'mul': 0.05},
       {'time': 0.28, 'emit': SPLASH}, {'aim': True, 'jitter': 0.32, 'setMul': 0.9, 'time': 0.62, 'mul': 0.05}, {'time': 0.28, 'emit': SPLASH},
       {'turn': 0, 'setMul': 0.6}]
shot('SH_SUWAKO_HOPPERS', 'arrowhead', 'green', skin='suwako_rana', skinScale=1.5, ways=7, speed=170, jitter=0.12, aim=True, delay=0.5, cooldown=2.9, moves=HOP)
shot('SH_SUWAKO_DRIZZLE', 'rice', 'blue', ways=2, arc=0.5, speed=60, speedJitter=10, jitter=0.12, delay=0.3, cooldown=0.24,
     origins=[{'x': 24, 'y': -8, 'abs': True}, {'x': 232, 'y': -8, 'abs': True}])

# 3, sin carta: dos charcos a los lados; sus ondas se cruzan y el dibujo sale de ahi
shot('SH_SUWAKO_RIPPLES', 'ball', 'cyan', ways=18, layers=1, speed=70, rotStep=0.0873, cooldown=0.42, delay=0.6, mirrorColors=['green'],
     origins=[{'x': -66, 'y': 8, 'hand': 1}, {'x': 66, 'y': 8, 'hand': -1}], group=7, rest=1.3)
shot('SH_SUWAKO_RINGS', 'sunflower', 'yellow', skin='suwako_aro', skinScale=0.9, ways=5, arc=1.7, layers=2, speed=112, speedEnd=66, radius=18, aim=True, delay=2.9, cooldown=3.82)

# 4, la carta del final: brazos que se curvan en las dos manos y cierran petalos de nenufar, y el coro: un corro de ranas que se para y arranca hacia ella
shot('SH_SUWAKO_LILY', 'rice', 'green', ways=9, layers=1, speed=96, rotStep=0.055, mirror='both', mirrorColors=['purple'], group=14, cooldown=0.1, rest=1.6,
     groupStep=0.39, delay=0.6, moves=[{'time': 1.5, 'curve': 1.05}, {'time': 0.8, 'mul': 0.8}])
shot('SH_SUWAKO_CHOIR', 'arrowhead', 'yellow', skin='suwako_rana', skinScale=1.5, ways=16, layers=1, speed=150, delay=2.4, cooldown=5.8, groupStep=0.2,
     moves=[{'time': 0.75, 'mul': 0.0}, {'time': 0.7}, {'aim': True, 'jitter': 0.5, 'set': 10, 'time': 1.6, 'to': 96}])

CASTLES = {
    'castle1': {
        'waves': {'S2_FAIRY_AIMED_CYAN_NORMAL': {'fairy_blue': 'SH_FAIRY_FAN_BLUE', 'fairy_red': 'SH_FAIRY_FAN_RED', 'fairy_green': 'SH_FAIRY_PAIR_GREEN'},
                  'S3_FAIRY_AIMED_GREEN_E': 'SH_FAIRY_PAIR_GREEN', 'S3_MANDRAGORA_N': 'SH_MANDRAGORA_BLOOM', 'S1_MOTH_ORB_EASY': 'SH_MOTH_WHEEL',
                  'S3_BUBBLEFAIRY_EN': 'SH_BUBBLE_SPLASH', 'S3_CIRCLE_BALL_PURPLE_EN': 'SH_FAIRY_RING_BLUE', 'S3_CIRCLE_BALL_GREEN_EN': 'SH_FAIRY_RING_RED'},
        'phases': [
            {'bar': 0, 'hp': 330, 'time': 30, 'drift': 60, 'every': 3.1, 'moveAt': 2.1, 'keep': True, 'drops': {'point': 2, 'powermini': 6}, 'patterns': ['SH_SUWAKO_WEAVE', 'SH_SUWAKO_CROAK']},
            {'bar': 0, 'name': 'Earth Sign "Puddle Jumping Season"', 'hp': 340, 'time': 35, 'drift': 50, 'every': 2.9, 'moveAt': 1.0, 'keep': True, 'drops': {'point': 4, 'life': 1},
             'patterns': ['SH_SUWAKO_HOPPERS', 'SH_SUWAKO_DRIZZLE']},
            {'bar': 1, 'hp': 330, 'time': 30, 'drift': 36, 'every': 3.82, 'moveAt': 3.15, 'keep': True, 'drops': {'point': 2, 'powermini': 6}, 'patterns': ['SH_SUWAKO_RIPPLES', 'SH_SUWAKO_RINGS']},
            {'bar': 1, 'name': 'Frog Sign "Choir Under the Lily Pads"', 'hp': 400, 'time': 40, 'drift': 44, 'every': 2.9, 'moveAt': 2.05, 'keep': True, 'drops': {'point': 6},
             'patterns': ['SH_SUWAKO_LILY', 'SH_SUWAKO_CHOIR']},
        ],
    },
}


# los castillos 2 a 14, en danmaku_shots_castles.py: mismas reglas, con sus hadas (`stage`), su jefa intermedia y sus ataques
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import danmaku_shots_castles  # noqa: E402
CASTLES.update(danmaku_shots_castles.design(shot, sub))


def restage(table, waves):
    """Cada enemigo, con lo suyo; las hadas pequenas van cambiando de dos en dos oleadas (la pareja que entra por los dos lados dispara igual)."""
    seen = 0
    for wave in waves:
        kind = wave['enemy'].split('_')[0]
        if kind == 'fairy':
            options = table['fairy']
            wave['patterns'] = list(options[seen // 2 % len(options)])
            seen += 1
            continue
        if kind == 'spirit' and wave['path'].startswith('pass'):
            kind = 'pass'
        wave['patterns'] = list(table[kind][0])


def swap(rule, wave):
    return rule[wave['enemy']] if isinstance(rule, dict) else rule


def main():
    if '--poner' in sys.argv:
        sys.exit('no: pisaria la dificultad, las cartas y los nombres de ahora. Los castillos se cambian en assets/shared/data/danmaku/castleN.json')
    write = False
    known_path = os.path.join(DATA, 'patterns.json')
    known = json.load(open(known_path, encoding='utf-8'))
    known.update({n: p for n, p in PATTERNS.items()})
    levels = {}
    for f in sorted(os.listdir(DATA)):
        if not (f.startswith('castle') or f.startswith('raymond')) or not f.endswith('.json'):
            continue
        name = f[:-5]
        level = levels[name] = json.load(open(os.path.join(DATA, f), encoding='utf-8'))
        plan = CASTLES.get(name)
        if not plan:
            continue
        if 'stage' in plan:
            restage(plan['stage'], level['waves'])
        for wave in level['waves']:
            wave['patterns'] = [swap(plan['waves'][n], wave) if n in plan.get('waves', {}) else n for n in wave.get('patterns', [])]
        if 'phases' in plan:
            level['phases'] = plan['phases']
        print(name, len(level['waves']), 'oleadas y', len(level['phases']), 'fases')
        if write:
            save_level(os.path.join(DATA, f), level)
    used = set()

    def walk(x):
        if isinstance(x, dict):
            for k, v in x.items():
                if k in ('patterns', 'doom') and isinstance(v, list):
                    used.update(n for n in v if isinstance(n, str))
                walk(v)
        elif isinstance(x, list):
            for v in x:
                walk(v)
    for level in levels.values():
        walk(level)
    lost = sorted(n for n in used if n not in known)
    assert not lost, lost
    # los nuestros (SH_) que ya no usa nadie se quitan; los demas de patterns.json, ni tocarlos: los lleva build_danmaku.py
    keep = {n: p for n, p in known.items() if n in used or not n.startswith('SH_')}
    print(len([n for n in keep if n.startswith('SH_')]), 'patrones SH_ de', len(PATTERNS))
    if write:
        with open(known_path, 'w', encoding='utf-8', newline='\n') as f:
            f.write('{\n' + ',\n'.join('\t%s: %s' % (json.dumps(n), json.dumps(keep[n])) for n in sorted(keep)) + '\n}\n')
        print('escrito')


def save_level(path, level):
    """Con el mismo aspecto que tenia: una linea por oleada y por fase."""
    old = open(path, encoding='utf-8').read()
    data = json.loads(old)
    text = old
    if data.get('midboss') != level.get('midboss'):
        start = text.index('"midboss"')
        start = text.index('{', start)
        _, size = json.JSONDecoder().raw_decode(text[start:])
        m = level['midboss']
        head = json.dumps({k: v for k, v in m.items() if k != 'phases'}, ensure_ascii=False)[:-1]
        text = text[:start] + head + ', "phases": [\n' + ',\n'.join('\t\t' + json.dumps(x, ensure_ascii=False) for x in m['phases']) + '\n\t]}' + text[start + size:]
    for key in ('waves', 'phases'):
        if data[key] == level[key]:
            continue
        start = text.rindex('"%s"' % key)  # la ultima: `phases` sale antes dentro de la jefa intermedia
        start = text.index('[', start)
        _, size = json.JSONDecoder().raw_decode(text[start:])
        text = text[:start] + '[\n' + ',\n'.join('\t\t' + json.dumps(x, ensure_ascii=False) for x in level[key]) + '\n\t]' + text[start + size:]
    assert json.loads(text) == level
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


if __name__ == '__main__':
    main()
