"""Patrones propios de las jefas de los castillos 6 a 14 (nombres `DM_<JEFA>_...`, 23/12/2026): Youmu, Alice, Nitori, Aya, Sanae, Yuyuko,
Kaguya, Utsuho y Remilia. Ninguno calca una carta de ZUN: cada jefa ataca con lo suyo (tajos, munecas, agua, plumas...) y con ideas nuestras.
Los lee tools/danmaku_custom_patterns.py, y de ahi tools/build_danmaku.py.

Cada uno lleva ya su dibujo (`skin`, las balas de GPT de data/danmaku/bullets.json); el tipo de bala (`bullet`) manda en el choque y el giro:
  jellybean 3 y ball 4 de radio; star 6 y orb hasta 10, que encogen con el dibujo; sunflower hasta 18 (el sol de Utsuho)
Velocidades en pixeles de ToD por segundo, tiempos en segundos y angulos en radianes (0 = derecha, pi/2 = abajo).
"""
import math

PI = math.pi
TAU = PI * 2
PATTERNS = {}


def add(name, kind, bullet, skin, color='blue', scale=1, **k):
    p = {'type': kind, 'bullet': bullet, 'color': color}
    p.update({key: (round(v, 4) if isinstance(v, float) else v) for key, v in k.items()})
    if skin:
        p['skin'] = skin
        if scale != 1:
            p['skinScale'] = scale
    PATTERNS['DM_' + name] = p


def morph(kind, bullet, skin, color='blue', **k):
    p = {'type': kind, 'bullet': bullet, 'color': color}
    p.update({key: (round(v, 4) if isinstance(v, float) else v) for key, v in k.items()})
    if skin:
        p['skin'] = skin
    return p


def outline(name, shape, samples, speed, bullet, skin, turn=0.0, **k):
    """Una figura de cinco puntas o petalos que se abre: `samples` anillos de 5 balas, cada uno a la velocidad que le da `shape(angulo)`."""
    for i in range(samples):
        a = i / samples * TAU / 5
        add('%s_%d' % (name, i), 'circle', bullet, skin, count=5, speed=speed * shape(a), startAngle=a - PI / 2 + turn, **k)


def star(a):
    """El borde de una estrella de cinco puntas (1 en la punta, 0,52 en el valle), con los lados rectos."""
    inner, half = 0.52, PI / 5
    a = min(a, TAU / 5 - a)
    # la recta entre la punta (angulo 0, radio 1) y el valle (angulo half, radio inner)
    x1, y1, x2, y2 = 1.0, 0.0, inner * math.cos(half), inner * math.sin(half)
    dx, dy = x2 - x1, y2 - y1
    return (x1 * dy - y1 * dx) / (math.cos(a) * dy - math.sin(a) * dx)


def blossom(a):
    """El borde de una flor de cerezo: cinco petalos redondos con su muesca en la punta."""
    t = abs(a / (TAU / 5) - 0.5) * 2  # 0 en medio del petalo, 1 entre dos
    return 1 - 0.5 * t ** 3.2 - 0.17 * max(0, 1 - t / 0.22)


# ------------------------------------------------------------------------------------------------- castillo 6, Youmu
# tajos que salen despacio y se lanzan, petalos y los espiritus de su otra mitad
add('YOUMU_SLASH_AIM', 'volley-spread', 'ball', 'youmu_tajo', count=3, streams=2, spread=1.25, speed=66, deltaSpeed=38, cooldown=1.7, delay=0.7)
add('YOUMU_PETALS', 'circle', 'jellybean', 'youmu_petalo', 'green', count=20, speed=52, startAngle=0, rotStep=0.17, cooldown=0.6, delay=0.3)
add('YOUMU_PETALS_REV', 'circle', 'jellybean', 'youmu_petalo', 'green', count=20, speed=52, startAngle=0.1, rotStep=-0.17, cooldown=0.6, delay=0.3)
add('YOUMU_GHOSTS', 'circle', 'orb', 'youmu_fantasma', count=8, speed=34, initSpeed=120, accelTime=0.8, startAngle=0.2, rotStep=0.45, cooldown=2.6,
    delay=1.2)
for _side, _a in (('L', PI / 2 + 0.62), ('R', PI / 2 - 0.62)):
    add('YOUMU_CROSS_' + _side, 'fixed', 'ball', 'youmu_tajo', count=4, spread=1.0, startAngle=_a, speed=150,
        speedProfile=[{'speed': 14, 'duration': 0.5}, {'speed': 14, 'duration': 0.35}, {'speed': 175, 'duration': 0.7}], cooldown=1.3, delay=0.2)
# los que tira su otra mitad (la acompanante)
add('YOUMU_HALF_RING', 'circle', 'orb', 'youmu_fantasma', count=9, speed=44, startAngle=0, rotStep=0.3, cooldown=2.0, delay=0.8)

# ------------------------------------------------------------------------------------------------- castillo 7, Alice
# las munecas salen, se paran y sueltan sus lanzas; los hilos son anillos de bolas
add('ALICE_DOLLS', 'circle', 'orb', 'alice_muneca', count=7, speed=0, initSpeed=88, accelTime=1.5, startAngle=0.2, rotStep=0.45, cooldown=2.7, delay=0.4,
    morphDelay=1.75, morphDeactivate=True, morphConfig=morph('circle', 'rice', 'alice_lanza', 'red', count=7, speed=78, startAngle=0.2, rotStep=0.3))
add('ALICE_DOLLS_AIM', 'circle', 'orb', 'alice_muneca', count=6, speed=0, initSpeed=62, accelTime=1.4, startAngle=0.7, rotStep=0.52, cooldown=2.7, delay=1.6,
    morphDelay=1.7, morphDeactivate=True, morphConfig=morph('aimed', 'rice', 'alice_lanza', 'red', speed=150, initSpeed=0, accelTime=1.1))
add('ALICE_THREADS', 'circle', 'ball', '', 'purple', count=18, speed=54, startAngle=0, rotStep=0.14, cooldown=0.95, delay=0.6)
add('ALICE_THREADS_REV', 'circle', 'ball', '', 'cyan', count=18, speed=54, startAngle=0.17, rotStep=-0.14, cooldown=0.95, delay=1.05)
# el desfile a oscuras: munecas en corro, despacio, entre los faroles
add('ALICE_PARADE', 'circle', 'orb', 'alice_muneca', count=7, speed=40, startAngle=0.3, rotStep=0.4, cooldown=2.4, delay=0.8)
# lo que tiran las dos munecas gigantes
add('ALICE_GIANT_FAN', 'spread', 'rice', 'alice_lanza', 'red', count=5, spread=1.0, speed=96, cooldown=1.5, delay=0.8)
add('ALICE_GIANT_FAN_LATE', 'spread', 'rice', 'alice_lanza', 'red', count=5, spread=1.0, speed=96, cooldown=1.5, delay=1.55)
add('ALICE_GIANT_RING', 'circle', 'rice', 'alice_lanza', 'red', count=12, speed=62, startAngle=0, rotStep=0.2, cooldown=2.2, delay=1.2)

# ------------------------------------------------------------------------------------------------- castillo 8, Nitori
# agua: el surtidor, burbujas que revientan en gotas, goteras y chorros a presion (los laseres azules)
add('NITORI_FOUNTAIN', 'gravity', 'ball', 'nitori_gota', count=11, speed=92, spread=2.5, gravity=72, cooldown=0.5, delay=0.2)
add('NITORI_BUBBLES', 'circle', 'orb', 'nitori_burbuja', count=8, speed=38, startAngle=0.2, rotStep=0.39, cooldown=2.3, delay=0.9)
add('NITORI_SQUIRT', 'volley-spread', 'ball', 'nitori_gota', count=3, streams=4, spread=0.7, speed=78, deltaSpeed=13, cooldown=1.8, delay=1.3)
add('NITORI_VALVE', 'circle', 'orb', 'nitori_burbuja', count=6, speed=0, initSpeed=105, accelTime=1.4, startAngle=0.1, rotStep=0.55, cooldown=2.4, delay=0.4,
    morphDelay=1.8, morphDeactivate=True, morphConfig=morph('circle', 'ball', 'nitori_gota', count=12, speed=60, startAngle=0, rotStep=0.13))
add('NITORI_LEAK', 'rain', 'ball', 'nitori_gota', count=2, speed=74, rainDriftMax=12, cooldown=0.32, delay=0.6)
add('NITORI_JETS', 'laser-circle', 'ball', '', 'blue', count=13, startAngle=0.3, rotStep=0.52, warnDuration=1.0, activeDuration=0.55, laserWidth=18,
    maxFireDelay=0.4, cooldown=2.6, delay=0.8)
add('NITORI_FLOOD', 'rain', 'ball', 'nitori_gota', count=4, speed=64, rainDriftMax=16, cooldown=0.36, delay=0.2)
add('NITORI_FLOATS', 'spread', 'orb', 'nitori_burbuja', count=3, spread=1.0, speed=50, cooldown=2.6, delay=2.0)

# ------------------------------------------------------------------------------------------------- castillo 9, Aya
# las orbitas, a menos de 0,4 radianes por segundo, como las de ToD: mas deprisa, lejos de la jefa cruzan el campo de lado y no se pueden seguir
# plumas y hojas: abanicos entre carrera y carrera, el remolino, las rafagas de lado y la foto, que lo para todo un momento
add('AYA_FAN', 'volley-spread', 'feather', 'aya_pluma', count=7, streams=3, spread=1.7, speed=92, deltaSpeed=20, cooldown=0.95, delay=0.05)
add('AYA_LEAVES', 'circle', 'star', 'aya_hoja', 'yellow', count=14, speed=52, startAngle=0, rotStep=0.21, cooldown=1.25, delay=0.4)
add('AYA_TYPHOON_CW', 'orbit', 'star', 'aya_hoja', 'yellow', count=8, angularVel=0.4, radialVel=54, startAngle=0, rotStep=0.21, cooldown=0.55, delay=0.3)
add('AYA_TYPHOON_CCW', 'orbit', 'feather', 'aya_pluma', count=8, angularVel=-0.4, radialVel=60, startAngle=0.3, rotStep=-0.21, cooldown=0.55, delay=0.6)
add('AYA_SCOOP', 'volley', 'feather', 'aya_pluma', count=5, speed=96, deltaSpeed=15, cooldown=1.9, delay=1.5)
add('AYA_GUST_R', 'rain', 'feather', 'aya_pluma', count=4, speed=112, rainAngle=1.05, rainXMin=-140, rainXMax=236, noBoundsTime=2.5, cooldown=0.26, delay=0.2)
add('AYA_GUST_L', 'rain', 'feather', 'aya_pluma', count=4, speed=112, rainAngle=PI - 1.05, rainXMin=20, rainXMax=396, noBoundsTime=2.5, cooldown=0.26, delay=0.2)
add('AYA_SHUTTER', 'circle', 'feather', 'aya_pluma', count=34, speed=150, speedProfile=[{'speed': 0, 'duration': 0.75}, {'speed': 0, 'duration': 0.45},
    {'speed': 92, 'duration': 0.6}], startAngle=0, rotStep=0.07, cooldown=1.7, delay=0.2)
add('AYA_CAPTION', 'circle', 'star', 'aya_hoja', 'yellow', count=10, speed=0, initSpeed=105, accelTime=1.1, startAngle=0.2, rotStep=0.4, cooldown=3.4, delay=0.9,
    morphDelay=1.5, morphDeactivate=True, morphConfig=morph('aimed', 'star', 'aya_hoja', 'yellow', speed=104, initSpeed=0, accelTime=1.4))

# ------------------------------------------------------------------------------------------------- castillo 10, Sanae
# estrellas (una figura de cinco puntas que se abre), ranas que saltan y rebotan y serpientes que bajan zigzagueando
add('SANAE_ARMS_GREEN', 'helix', 'star', 'sanae_estrella_verde', 'yellow', count=3, startAngle=0, angleStep=0.21, speed=72, cooldown=0.16, delay=0.2)
add('SANAE_ARMS_BLUE', 'helix', 'star', 'sanae_estrella_azul', 'yellow', count=3, startAngle=0.5, angleStep=-0.21, speed=72, cooldown=0.16, delay=0.28)
add('SANAE_FROGS', 'circle', 'icecube_bounce', 'sanae_rana', count=9, speed=40, initSpeed=80, accelTime=2, startAngle=0, rotStep=0.39, cooldown=1.9, delay=1.2)
add('SANAE_SNAKES', 'rain', 'musicnote', 'sanae_serpiente', count=5, speed=66, rainAngle=1.33, rainEven=True, cooldown=1.15, delay=0.5)
outline('SANAE_STAR_GREEN', star, 9, 78, 'star', 'sanae_estrella_verde', color='yellow', cooldown=1.9, delay=0.4, rotStep=0.31)
outline('SANAE_STAR_BLUE', star, 9, 78, 'star', 'sanae_estrella_azul', turn=PI / 5, color='yellow', cooldown=1.9, delay=1.35, rotStep=0.31)
add('SANAE_WISH', 'spread', 'star', 'sanae_estrella_azul', 'yellow', count=3, spread=0.5, speed=118, initSpeed=0, accelTime=1.2, cooldown=2.2, delay=1.0)

# ------------------------------------------------------------------------------------------------- castillo 11, Yuyuko
# mariposas que se paran y siguen, almas que arrancan despacio y la flor de cerezo que se abre
for _c, _tag, _s, _d in (('rosa', 'PINK', 1, 0.3), ('cian', 'CYAN', -1, 0.75)):
    add('YUYUKO_RING_' + _tag, 'circle', 'star', 'yuyuko_mariposa_' + _c, 'yellow', count=20, speed=84, speedProfile=[{'speed': 16, 'duration': 0.8},
        {'speed': 74, 'duration': 1.1}], startAngle=0.15 * (_s < 0), rotStep=0.13 * _s, cooldown=0.95, delay=_d)
    add('YUYUKO_WALTZ_' + _tag, 'orbit', 'star', 'yuyuko_mariposa_' + _c, 'yellow', count=5, angularVel=0.3 * _s, radialVel=50, startAngle=0.0, rotStep=0.2 * _s,
        cooldown=0.46, delay=_d)
    outline('YUYUKO_BLOOM_' + _tag, blossom, 8, 72, 'star', 'yuyuko_mariposa_' + _c, turn=0 if _s > 0 else PI / 5, color='yellow', cooldown=2.6,
            delay=0.3 if _s > 0 else 1.6, rotStep=0.25 * _s)
add('YUYUKO_SOULS', 'spread', 'orb', 'yuyuko_hitodama', count=5, spread=1.3, speed=112, initSpeed=8, accelTime=1.5, cooldown=1.9, delay=0.9)
add('YUYUKO_SOUL_RAIN', 'rain', 'orb', 'yuyuko_hitodama', count=1, speed=48, rainDriftMax=8, cooldown=1.3, delay=0.6)

# ------------------------------------------------------------------------------------------------- castillo 12, Kaguya
# los cinco colores de sus joyas, intercalados en un anillo que gira, y bambu que baja en columnas
JEWELS = ['roja', 'azul', 'verde', 'amarilla', 'blanca']
for _i, _c in enumerate(JEWELS):
    for _tag, _s in (('CW', 1), ('CCW', -1)):
        add('KAGUYA_RING_%s_%s' % (_tag, _c.upper()), 'circle', 'ball', 'kaguya_joya_' + _c, count=5, speed=66, startAngle=_i * TAU / 25 * _s,
            rotStep=0.1 * _s, cooldown=0.62, delay=0.2)
add('KAGUYA_BAMBOO_AIM', 'spread', 'jellybean', 'kaguya_bambu', 'green', count=3, spread=0.75, speed=118, initSpeed=16, accelTime=1.1, cooldown=1.9, delay=1.0)
add('KAGUYA_GROVE_A', 'rain', 'jellybean', 'kaguya_bambu', 'green', count=6, rainEven=True, rainAngle=PI / 2, speed=66, rainXMin=0, rainXMax=256, cooldown=1.5,
    delay=0.2)
add('KAGUYA_GROVE_B', 'rain', 'jellybean', 'kaguya_bambu', 'green', count=6, rainEven=True, rainAngle=PI / 2, speed=66, rainXMin=21, rainXMax=277, cooldown=1.5,
    delay=0.95)
add('KAGUYA_MOONLIGHT', 'circle', 'ball', 'kaguya_joya_blanca', count=15, speed=56, startAngle=0, rotStep=0.23, cooldown=1.15, delay=0.5)
add('KAGUYA_GOLD', 'spread', 'ball', 'kaguya_joya_amarilla', count=5, spread=0.8, speed=92, cooldown=1.6, delay=1.2)
# los cinco regalos, uno detras de otro
add('KAGUYA_GIFT_RED', 'volley-circle', 'ball', 'kaguya_joya_roja', count=12, streams=5, speed=46, deltaSpeed=15, startAngle=0, rotStep=0.13, cooldown=1.1, delay=0.2)
add('KAGUYA_GIFT_BLUE', 'orbit', 'star', 'kaguya_joya_azul', 'yellow', count=12, angularVel=0.4, radialVel=62, startAngle=0, rotStep=0.16, cooldown=0.42, delay=0.2)
add('KAGUYA_GIFT_GREEN', 'gravity', 'ball', 'kaguya_joya_verde', count=15, speed=96, spread=2.8, gravity=70, cooldown=0.36, delay=0.1)
add('KAGUYA_GIFT_YELLOW', 'spread', 'ball', 'kaguya_joya_amarilla', count=11, spread=1.9, speed=96, cooldown=0.5, delay=0.2)
add('KAGUYA_GIFT_WHITE', 'circle', 'ball', 'kaguya_joya_blanca', count=30, speed=130, speedProfile=[{'speed': 10, 'duration': 0.8}, {'speed': 86, 'duration': 1.0}],
    startAngle=0, rotStep=0.1, cooldown=0.85, delay=0.1)
# la noche que no acaba: dos orbitas de joyas contrarias, un anillo blanco que se para y bambu en corro
add('KAGUYA_ORBIT_RED', 'orbit', 'star', 'kaguya_joya_roja', 'yellow', count=6, angularVel=0.36, radialVel=46, startAngle=0, rotStep=0.23, cooldown=0.62, delay=0.2)
add('KAGUYA_ORBIT_BLUE', 'orbit', 'star', 'kaguya_joya_azul', 'yellow', count=6, angularVel=-0.36, radialVel=46, startAngle=0.4, rotStep=-0.23, cooldown=0.62, delay=0.5)
add('KAGUYA_STILL', 'circle', 'ball', 'kaguya_joya_blanca', count=26, speed=120, speedProfile=[{'speed': 0, 'duration': 0.9}, {'speed': 0, 'duration': 0.9},
    {'speed': 84, 'duration': 0.9}], startAngle=0, rotStep=0.12, cooldown=2.6, delay=0.8)
add('KAGUYA_BAMBOO_RING', 'circle', 'jellybean', 'kaguya_bambu', 'green', count=11, speed=58, startAngle=0.1, rotStep=0.28, cooldown=2.6, delay=2.0)

# ------------------------------------------------------------------------------------------------- castillo 13, Utsuho
# chispas y soles: brazos que giran, soles que cruzan despacio, el nucleo que se calienta (laseres), chispas que entran por los bordes
# hacia el centro y los soles que rebotan
add('UTSUHO_ARMS_CW', 'helix', 'star', 'utsuho_chispa', 'yellow', count=4, startAngle=0, angleStep=0.17, speed=78, cooldown=0.15, delay=0.2)
add('UTSUHO_ARMS_CCW', 'helix', 'star', 'utsuho_chispa', 'yellow', count=4, startAngle=0.4, angleStep=-0.17, speed=78, cooldown=0.15, delay=0.2)
add('UTSUHO_SUN_AIM', 'aimed', 'sunflower', 'utsuho_sol', speed=56, cooldown=2.6, delay=1.0)
add('UTSUHO_SUNS', 'circle', 'sunflower', 'utsuho_sol', count=5, speed=36, startAngle=0.3, rotStep=0.5, cooldown=3.2, delay=0.5)
add('UTSUHO_FLARE', 'circle', 'star', 'utsuho_chispa', 'yellow', count=22, speed=82, startAngle=0, rotStep=0.12, cooldown=0.95, delay=0.9)
add('UTSUHO_VOLLEY', 'volley-circle', 'star', 'utsuho_chispa', 'yellow', count=14, streams=4, speed=52, deltaSpeed=15, startAngle=0, rotStep=0.14, cooldown=1.4,
    delay=0.3)
add('UTSUHO_SUN_RAIN', 'rain', 'sunflower', 'utsuho_sol', count=1, speed=46, rainXMin=20, rainXMax=236, rainYSpawn=-24, noBoundsTime=1, cooldown=1.5, delay=0.8)
add('UTSUHO_RODS', 'laser-circle', 'ball', '', 'orange', count=20, startAngle=0.2, rotStep=0.52, warnDuration=0.9, activeDuration=0.5, laserWidth=20,
    maxFireDelay=0.35, cooldown=1.8, delay=0.5)
add('UTSUHO_HEAT', 'circle', 'star', 'utsuho_chispa', 'yellow', count=16, speed=54, startAngle=0, rotStep=0.2, cooldown=0.9, delay=0.2)
add('UTSUHO_DRILL', 'edge-swarm', 'star', 'utsuho_chispa', 'yellow', count=3, speed=54, startAngle=0, rotStep=0.26, spawnMargin=10, noBoundsTime=5, cooldown=0.32, delay=0)
add('UTSUHO_CORE', 'circle', 'ball', '', 'orange', count=16, speed=72, startAngle=0, rotStep=0.16, cooldown=1.4, delay=0.7)
add('UTSUHO_BOUNCE', 'circle', 'sunflower_bounce', 'utsuho_sol', count=6, speed=42, startAngle=0.25, rotStep=0.5, cooldown=6.5, delay=0.3)
add('UTSUHO_PROMINENCE', 'gravity', 'star', 'utsuho_chispa', 'yellow', count=13, speed=112, spread=2.6, gravity=66, cooldown=0.6, delay=0.6)
add('UTSUHO_RAYS', 'volley-circle', 'star', 'utsuho_chispa', 'yellow', count=9, streams=5, speed=42, deltaSpeed=14, startAngle=0, rotStep=0.2, cooldown=1.3, delay=0.2)

# ------------------------------------------------------------------------------------------------- castillo 14, Remilia
# murcielagos, balas de sangre que revientan y lanzas que se quedan quietas un momento antes de salir
add('REMILIA_BATS', 'circle', 'star', 'remilia_murcielago', 'yellow', count=20, speed=70, startAngle=0, rotStep=0.16, cooldown=0.62, delay=0.2)
add('REMILIA_BLOOD', 'volley-spread', 'orb', 'remilia_bala_roja', count=3, streams=3, spread=0.95, speed=58, deltaSpeed=24, cooldown=1.7, delay=0.8)
add('REMILIA_GUESTS', 'circle', 'orb', 'remilia_bala_roja', count=8, speed=0, initSpeed=108, accelTime=1.4, startAngle=0.1, rotStep=0.4, cooldown=2.7, delay=0.4,
    morphDelay=1.7, morphDeactivate=True, morphConfig=morph('circle', 'rice', '', 'red', count=14, speed=70, startAngle=0, rotStep=0.11))
add('REMILIA_FLOCK', 'rain', 'musicnote', 'remilia_murcielago', count=5, speed=74, rainAngle=1.33, rainEven=True, cooldown=1.0, delay=0.5)
add('REMILIA_LANCES', 'spread', 'ball', 'remilia_lanza', count=5, spread=1.5, speed=205, initSpeed=6, accelTime=1.3, cooldown=1.9, delay=0.5)
add('REMILIA_WALTZ_CW', 'orbit', 'star', 'remilia_murcielago', 'yellow', count=7, angularVel=0.3, radialVel=54, startAngle=0, rotStep=0.2, cooldown=0.62, delay=0.2)
add('REMILIA_WALTZ_CCW', 'orbit', 'star', 'remilia_murcielago', 'yellow', count=7, angularVel=-0.3, radialVel=54, startAngle=0.3, rotStep=-0.2, cooldown=0.62, delay=0.2)
add('REMILIA_CURTAIN', 'circle', 'orb', 'remilia_bala_roja', count=12, speed=50, startAngle=0, rotStep=0.22, cooldown=1.4, delay=0.3)
add('REMILIA_NEEDLES', 'circle', 'rice', '', 'red', count=28, speed=88, startAngle=0, rotStep=0.09, cooldown=1.2, delay=0.7)
add('REMILIA_LASERS', 'laser-circle', 'ball', '', 'red', count=15, startAngle=0.2, rotStep=0.5, warnDuration=0.9, activeDuration=0.5, laserWidth=20,
    maxFireDelay=0.35, cooldown=2.3, delay=0.8)
