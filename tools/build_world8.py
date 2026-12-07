"""Genera W8, el infierno (`world8`), segun el boceto del usuario ("Hell", 07/12/2026; reestructuracion de mundos).

Uso:  python tools/build_world8.py [vista_previa.png] [--dry-run] [--force]
Necesita Pillow, numpy y scipy (world_kit.py). Si world8.json se ha guardado desde el editor, no lo sobrescribe salvo
con --force.

Escribe:
  assets/shared/overworlds/world8.json
  assets/shared/images/overworld/world8/tiles.*        el terreno troceado en 8x8
  assets/shared/images/overworld/backgrounds/lava_sea.* el mar de lava (el del mundo 1 recoloreado)
  assets/shared/music/overworld/world8.ogg             solo si falta: provisional, la del mundo "I Hate You" de MM
y lo copia a las builds que existan (export/*/...).

Tierra de ceniza (paleta 'ash') sobre un mar de lava. El boceto, de izquierda a derecha:
  - Una meseta alta que se estrecha hacia abajo (sus lados en diagonal son paredes): arriba el castillo clasico y, en
    la parte estrecha, un nivel. Por su pared de abajo baja una escalera (los cuadrados) hasta la tienda de Gaster.
  - De la tienda, el camino va a la derecha y sube por la pared de un bloque hasta el nivel donde empieza todo; debajo
    de ese nivel, por otra escalera, la tuberia verde por la que se llega de W3 (en un pilar que baja hasta abajo). La
    gris a W0 (el boceto no la trae: va en todos los mundos) va a su lado, abierta desde que se llega.
  - De ese nivel sale a la derecha un puente a la meseta de abajo a la derecha: un nivel y el palacio del "!" (el
    interruptor de SMW, rojo).
  - Arriba, un puente largo (con un nivel en medio) va del castillo clasico a la meseta de arriba a la derecha: un
    nivel, el castillo final (torre con el cartel del 8) y, arriba a la derecha, la estrella a W9.
Orden: tuberia verde -> w8-1 -> tienda y w8-3 (por la izquierda) y w8-2 (por el puente de abajo) -> palacio; w8-3 ->
castillo -> w8-4 (en el puente) -> w8-5 -> castillo final -> estrella. Niveles de prueba de 3 s (tutorial1..5).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_world1 as w1  # noqa: E402
import world_kit as k  # noqa: E402
from build_world3 import rounded  # noqa: E402

MM_MUSIC = 'C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/mamami/assets/music/warpzone/2B.ogg'
SONGS = ['tutorial1', 'tutorial2', 'tutorial3', 'tutorial4', 'tutorial5']
LAVA_SEA = [(120, 16, 8), (176, 32, 8), (216, 64, 16), (248, 120, 32), (248, 216, 96)]

W, H = 448, 288
X_LEFT = 94          # la meseta de la izquierda: castillo clasico, w8-3, la escalera y la tienda
X_PIPE = 207         # w8-1 y, debajo, la tuberia verde
X_RAMP = 153         # por donde sube el camino de la tienda al bloque de w8-1
Y_TOP = 70           # el puente de arriba y la fila del castillo final
Y_MID = 160          # w8-1 y el puente de abajo
Y_LOW = 254          # la tienda
Y_PIPES = 250


def song(i):
    return SONGS[i % len(SONGS)]


def title(i):
    return 'Tutorial %d' % (i % len(SONGS) + 1)


def build():
    bg = k.recolor_sea(LAVA_SEA, 'lava_sea')
    w = k.World('world8', W, H, 'ash', 'World 8', 'overworld/world8', bg, start='tuberia-w3')
    # lo bajo primero (las paredes de lo alto caen encima): el suelo de la tienda, el pilar de la tuberia, la tierra de
    # abajo a la derecha y el saliente de la izquierda
    w.layer(w.land(w.rect(52, 214, 172, 282, 8)), 10, seed=1)
    w.layer(w.land(w.rect(176, 206, 252, 300, 8)), 0, seed=2)
    w.layer(w.land(w.rect(372, 216, 470, 300, 10)), 0, seed=3)
    w.layer(w.land(w.rect(-12, 76, 26, 156, 8)), 26, seed=4)
    # la meseta de la izquierda: ancha arriba y estrechandose hacia abajo (sus lados en diagonal dejan ver la pared)
    w.layer(w.land(w.rect(28, 34, 159, 120, 10), w.trapezoid(110, 202, 30, 156, 70, 120)), 30, seed=5)
    # el bloque de w8-1 (su pared cae sobre el pilar y el suelo de la tienda) y las dos mesetas de la derecha
    w.layer(w.land(w.rect(140, 134, 255, 188, 8)), 24, seed=6)
    w.layer(w.land(w.rect(329, 136, 470, 188, 10)), 26, seed=7)
    w.layer(w.land(w.rect(313, 36, 470, 98, 10), w.rect(364, -20, 470, 60, 10)), 34, seed=8)
    # los dos puentes sobre la lava los pinta el juego en sus caminos (el de piedra de SMW; se revelan con el camino)

    w.node('tuberia-w3', X_PIPE, Y_PIPES, 'To World 3', kind='warp', look=w1.PIPE_LOOK, world='world3', unlocked=True)
    w.node('tuberia', X_PIPE + 30, Y_PIPES, 'Warp Zone', kind='warp', look=k.PIPE_GRAY, world='world0', unlocked=True)
    w.node('w8-1', X_PIPE, Y_MID, title(0), song=song(0), look=k.LEVEL_MID, unlocked=True, unlocks=['tienda', 'w8-3', 'w8-2'])
    w.node('tienda', X_LEFT, Y_LOW, "Gaster's Shop", kind='shop', look=dict(w1.SHOP_LOOK))
    w.nodes[-1]['shop'] = 'gaster_w8'
    w.node('w8-3', X_LEFT, 176, title(1), song=song(1), unlocks=['castillo'])
    w.node('castillo', X_LEFT, Y_TOP, 'Ash Castle', song=song(2), look=k.CLASSIC_CASTLE, unlocks=['w8-4'])
    w.node('w8-4', 234, Y_TOP, title(3), song=song(3), look=k.LEVEL_MID, unlocks=['w8-5'])  # en medio del puente (pequeno)
    w.node('w8-5', 337, Y_TOP, title(4), song=song(4), look=k.LEVEL_MID, unlocks=['castillo-final'])
    w.node('castillo-final', 388, Y_TOP, 'Inferno Castle', song=song(0), look=k.smw_castle(8, 'l'), danmaku='drum',
           unlocks=['estrella'])
    w.node('estrella', 415, 36, 'To World 9', kind='warp', look=k.STAR, world='world9')
    w.node('w8-2', 361, Y_MID, title(1), song=song(1), unlocks=['palacio'])
    w.node('palacio', 415, Y_MID, 'Red Switch', song=song(2), look=k.switch('red'))

    w.path('tuberia-w3', 'tuberia')
    w.path('tuberia-w3', 'w8-1')  # por la escalera de la pared del bloque
    # a la izquierda y abajo por la pared del bloque hasta la tienda (curvas suaves, como el boceto)
    w.path('w8-1', 'tienda', rounded([[X_PIPE, Y_MID], [X_RAMP, Y_MID], [X_RAMP, Y_LOW], [X_LEFT, Y_LOW]], r=10))
    w.path('tienda', 'w8-3')        # sube la escalera de la meseta
    w.path('w8-3', 'castillo')
    w.path('castillo', 'w8-4')      # el puente de arriba
    w.path('w8-4', 'w8-5')
    w.path('w8-5', 'castillo-final')
    w.path('castillo-final', 'estrella', rounded([[388, Y_TOP], [415, Y_TOP], [415, 36]], r=8))
    w.path('w8-1', 'w8-2')  # el puente de abajo
    w.path('w8-2', 'palacio')

    w.block_graph()
    # el vacio de la tienda (78x60) va encima de todo: sin decorados debajo
    w.blocked[Y_LOW - 44:Y_LOW + 30, X_LEFT - 42:X_LEFT + 42] = True
    # torres en ruinas de Mario's Madness y la marca de Bowser, rocas de ceniza y pinchos
    for atlas, name, x, y in (('mm_castle', 'tower_gray', 40, 40), ('mm_castle', 'tower_tan', 132, 44),
                              ('mm_castle', 'tower_tan', 430, 4), ('mm_castle', 'bowser_mark', 196, 140),
                              ('mm_castle', 'tower_gray', 410, 222), ('smw_cave', 'spike_tall', 330, 40),
                              ('smw_cave', 'spike_tall', 52, 126), ('smw_cave', 'spike_small', 376, 140),
                              ('smw_cave', 'spike_small', 438, 140), ('smw_cave', 'rock_mound', 0, 96),
                              ('smw_cave', 'spike_small', 228, 214)):
        w.place(atlas, name, x, y, overlap=False, edge=2)
    w.fill([('mm_castle', 'ash_rock'), ('smw_cave', 'spike_small'), ('mm_castle', 'ash_rock'), ('smw_cave', 'rock_dome')], 12,
           seed=8, overlap=False, chance=0.6)
    return w


def main(args):
    dry = '--dry-run' in args
    files = [a for a in args if not a.startswith('--')]
    w = build()
    if not dry and '--force' not in args and w.edited_by_hand():
        raise SystemExit('world8.json se ha editado (en el editor o a mano): usa --force para sobrescribirlo.')
    if files:
        w.preview(files[0])
        print('vista previa -> ' + files[0])
    if dry:
        return
    w.write(MM_MUSIC)


if __name__ == '__main__':
    main(sys.argv[1:])
