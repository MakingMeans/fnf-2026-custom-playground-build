"""Patrones propios del danmaku (nombres `DM_...`), hechos con las piezas que ya hay (circle, rain, volley-spread, aimed) y sin calcar nada de
los juegos de ZUN. Los lee tools/build_danmaku.py (all_patterns) junto a los de Touhou Tales of Danmaku. Solo usan balas que ya estan en el
atlas (ball, rice, orb, icecube, feather, musicnote, arrowhead), asi que no hace falta rehacer sprites.png.

Bloque 6 de docs/PLAN_CORRECCIONES_W1_W3.md (22/12/2026): la ultima fase de cada castillo es siempre una carta. Faltaban en los castillos 3, 6 y 13.
"""
import math

TAU = math.pi * 2
RAINBOW = ['red', 'orange', 'yellow', 'green', 'cyan', 'blue', 'purple']

PATTERNS = {
    # castillo 3, Cirno: `Frost Sign "Lattice of Winter"`. Dos anillos de arroz que giran en sentidos contrarios y se cruzan como una reja,
    # nieve que cae despacio y cubitos que arrancan quietos y salen hacia ella
    'DM_CIRNO_LATTICE_A': {'type': 'circle', 'bullet': 'rice', 'color': 'cyan', 'count': 18, 'speed': 58, 'startAngle': 0, 'rotStep': 0.175,
                           'cooldown': 0.95, 'delay': 0.5},
    'DM_CIRNO_LATTICE_B': {'type': 'circle', 'bullet': 'rice', 'color': 'blue', 'count': 18, 'speed': 58, 'startAngle': 0.175, 'rotStep': -0.175,
                           'cooldown': 0.95, 'delay': 1.0},
    'DM_CIRNO_LATTICE_SNOW': {'type': 'rain', 'bullet': 'ball', 'color': 'cyan', 'count': 2, 'speed': 46, 'rainXMin': 0, 'rainXMax': 256,
                              'rainDriftMax': 14, 'cooldown': 0.6, 'delay': 0.3},
    'DM_CIRNO_LATTICE_CUBES': {'type': 'spread', 'bullet': 'icecube', 'count': 3, 'spread': 0.5, 'speed': 150, 'initSpeed': 0, 'accelTime': 1.3,
                               'cooldown': 1.7, 'delay': 1.0},

    # castillo 6, Mystia: `Song Sign "Nocturne of Falling Feathers"`. Un anillo de plumas que gira y vuelve, notas que bajan en diagonal y
    # abanicos de bolas moradas que se frenan y siguen
    'DM_MYSTIA_NOCTURNE_FEATHERS': {'type': 'circle', 'bullet': 'feather', 'count': 24, 'speed': 70, 'startAngle': 0, 'rotStep': 0.21,
                                    'cooldown': 0.6, 'delay': 0.4},
    'DM_MYSTIA_NOCTURNE_FEATHERS_REV': {'type': 'circle', 'bullet': 'feather', 'count': 24, 'speed': 70, 'startAngle': 0.1, 'rotStep': -0.21,
                                        'cooldown': 0.6, 'delay': 0.4},
    'DM_MYSTIA_NOCTURNE_NOTES': {'type': 'rain', 'bullet': 'musicnote', 'count': 5, 'speed': 70, 'rainAngle': 1.4, 'rainEven': True,
                                 'rainXMin': 0, 'rainXMax': 256, 'cooldown': 0.9, 'delay': 0.5},
    'DM_MYSTIA_NOCTURNE_ORBS': {'type': 'volley-spread', 'bullet': 'orb', 'color': 'purple', 'count': 5, 'streams': 3, 'spread': 1.1, 'speed': 85,
                                'deltaSpeed': 22, 'speedProfile': [{'speed': 0, 'duration': 0.5}], 'cooldown': 1.3, 'delay': 0.8},
}

# castillo 13, Meiling: `Furnace Sign "Ember Mandala"`. Un anillo de 42 bolas con los siete colores intercalados que gira (a un lado y luego
# al otro), y la pared de chi y el enjambre de bordes que ya tenia el castillo
for _i, _c in enumerate(RAINBOW):
    for _tag, _sign in (('CW', 1), ('CCW', -1)):
        PATTERNS['DM_MEILING_MANDALA_%s_%s' % (_tag, _c.upper())] = {
            'type': 'circle', 'bullet': 'ball', 'color': _c, 'count': 6, 'speed': 70, 'startAngle': round(_i * TAU / 42 * _sign, 4),
            'rotStep': round(0.09 * _sign, 4), 'cooldown': 0.9, 'delay': 0.3}
PATTERNS['DM_MEILING_MANDALA_RAIN'] = {'type': 'rain', 'bullet': 'rice', 'color': 'orange', 'count': 4, 'speed': 85, 'rainXMin': 0,
                                       'rainXMax': 256, 'rainDriftMax': 20, 'cooldown': 0.7, 'delay': 0.5}

# castillos 6 a 14 (23/12/2026): los de Youmu, Alice, Nitori, Aya, Sanae, Yuyuko, Kaguya, Utsuho y Remilia, en su propio archivo
from danmaku_boss_patterns import PATTERNS as _BOSSES  # noqa: E402

PATTERNS.update(_BOSSES)

# las dos batallas de Raymond (24/12/2026)
from danmaku_raymond import PATTERNS as _RAYMOND  # noqa: E402

PATTERNS.update(_RAYMOND)

# los de estilo Touhou, con capas y espejo (27/12/2026)
from danmaku_shots import PATTERNS as _SHOTS  # noqa: E402

PATTERNS.update(_SHOTS)
