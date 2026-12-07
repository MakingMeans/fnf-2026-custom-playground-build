"""Genera W9, la fortaleza del final (`world9`), segun el boceto del usuario ("finale", 07/12/2026; reestructuracion de
mundos).

Uso:  python tools/build_world9.py [vista_previa.png] [--dry-run] [--force]
Necesita Pillow, numpy y scipy (world_kit.py). Si world9.json se ha guardado desde el editor, no lo sobrescribe salvo
con --force.

Escribe:
  assets/shared/overworlds/world9.json
  assets/shared/images/overworld/world9/tiles.*            el terreno troceado en 8x8
  assets/shared/images/overworld/backgrounds/fortress_sea.* el agua oscura (el mar del mundo 1 recoloreado)
  assets/shared/music/overworld/world9.ogg                 solo si falta: provisional, la del mundo 4 de MM
y lo copia a las builds que existan (export/*/...).

Piedra de fortaleza (paleta 'fortress') sobre agua oscura. El boceto:
  - A la izquierda, una columna aislada: la tienda de Gaster arriba y, abajo, la tuberia gris de W0 (solo se llega a
    la tienda por ella; la abre el primer nivel). Una rampa en diagonal (decorado) la une a la meseta de arriba.
  - Abajo en el centro, un anillo: BF llega de W8 por la tuberia verde de abajo a la izquierda; a la derecha y arriba
    w9-1, a la izquierda w9-2 y, bajando, el castillo clasico. Dentro del anillo, un bloque alto.
  - Del castillo, a la izquierda hasta w9-3, en un saliente con una escalera que baja al palacio del "!" (el
    interruptor de SMW, azul).
  - De w9-3, una rampa en diagonal sube a la meseta de arriba: w9-4, el escalon de la meseta, w9-5 y el castillo
    final (torre con el cartel del 9), con la estrella a W10 encima.
Niveles de prueba de 3 s (tutorial1..5).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_world1 as w1  # noqa: E402
import world_kit as k  # noqa: E402
from build_world3 import rounded  # noqa: E402

MM_MUSIC = 'C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/mamami/assets/music/warpzone/4.ogg'
SONGS = ['tutorial1', 'tutorial2', 'tutorial3', 'tutorial4', 'tutorial5']
DARK_SEA = [(8, 16, 56), (16, 32, 96), (32, 56, 128), (72, 96, 168), (200, 208, 232)]

W, H = 448, 288
X_COLUMN = 36        # la columna de la izquierda: tienda y tuberia gris
X_A = 127            # w9-3, su escalera y el palacio
Y_A = 153
X_RAMP = 160         # la rampa llega arriba por aqui
X_RING_L, X_RING_R = 283, 364   # el anillo: w9-2 y el castillo a la izquierda, w9-1 a la derecha
Y_RING_TOP, Y_RING_BOTTOM = 135, 218
Y_CASTLE = 185
Y_TOP = 31           # la meseta de arriba: w9-4
Y_STEP = 66          # su escalon: w9-5 y el castillo final
X_STEP = 266


def song(i):
    return SONGS[i % len(SONGS)]


def title(i):
    return 'Tutorial %d' % (i % len(SONGS) + 1)


def build():
    bg = k.recolor_sea(DARK_SEA, 'fortress_sea')
    w = k.World('world9', W, H, 'fortress', 'World 9', 'overworld/world9', bg, start='tuberia-w8')
    # lo bajo primero (las paredes de lo alto caen encima): la columna de la izquierda con la rampa (sin camino) que la
    # une a la meseta, el suelo del palacio y la tierra de abajo a la derecha
    w.layer(w.land(w.rect(-10, -10, 70, 201, 8), w.capsule(60, 112, 140, 46, 14)), 58, seed=10)
    w.layer(w.land(w.rect(95, 226, 168, 300, 8)), 0, seed=1)
    w.layer(w.land(w.rect(388, 222, 470, 300, 10)), 0, seed=2)
    w.layer(w.land(w.rect(386, 140, 470, 196, 10)), 26, seed=3)
    # el anillo (con el bloque alto dentro) y la franja que lo une al saliente de w9-3
    w.layer(w.land(w.rect(244, 109, 392, 250, 10)), 30, seed=4)
    w.layer(w.land(w.rect(305, 147, 344, 173, 6)), 21, seed=5)
    w.layer(w.land(w.rect(150, 140, 247, 168, 8)), 18, seed=6)
    # el saliente de w9-3 (su pared, con la escalera, cae sobre el suelo del palacio) y la rampa que sube de el
    w.layer(w.land(w.rect(95, 112, 170, 181, 8), w.capsule(X_A, 118, X_RAMP, 86, 15)), 46, seed=7)
    # la meseta de arriba con su escalon y el pilar alto que asoma por debajo de ella
    w.layer(w.land(w.rect(137, 6, 268, 80, 10), w.rect(262, 22, 292, 80, 8), w.rect(286, 44, 360, 80, 8),
                   w.rect(354, -20, 470, 80, 10)), 15, seed=8)
    w.layer(w.land(w.rect(192, 56, 242, 78, 6)), 66, seed=9)

    w.node('tuberia-w8', X_RING_L - 2, Y_RING_BOTTOM, 'To World 8', kind='warp', look=w1.PIPE_LOOK, world='world8',
           unlocked=True)
    w.node('w9-1', X_RING_R, 173, title(0), song=song(0), look=k.LEVEL_MID, unlocked=True, unlocks=['w9-2', 'tienda'])
    w.node('w9-2', X_RING_L, Y_RING_TOP, title(1), song=song(1), unlocks=['castillo'])
    w.node('castillo', X_RING_L, Y_CASTLE, 'Iron Castle', song=song(2), look=k.CLASSIC_CASTLE, unlocks=['w9-3'])
    w.node('w9-3', X_A, Y_A, title(3), song=song(3), unlocks=['palacio', 'w9-4'])
    w.node('palacio', X_A, 248, 'Blue Switch', song=song(4), look=k.switch('blue'))
    w.node('w9-4', 216, Y_TOP, title(4), song=song(4), unlocks=['w9-5'])
    w.node('w9-5', 319, Y_STEP, title(0), song=song(0), look=k.LEVEL_MID, unlocks=['castillo-final'])
    w.node('castillo-final', 396, Y_STEP, 'Final Fortress', song=song(1), look=k.smw_castle(9, 'l'), danmaku='amp',
           unlocks=['estrella'])
    w.node('estrella', 396, 24, 'To World 10', kind='warp', look=k.STAR, world='world10')
    # la columna de la izquierda: solo se llega por la tuberia gris
    w.node('tuberia', X_COLUMN, 168, 'Warp Zone', kind='warp', look=k.PIPE_GRAY, world='world0', unlocked=True)
    w.node('tienda', X_COLUMN, 56, "Gaster's Shop", kind='shop', look=dict(w1.SHOP_LOOK))
    w.nodes[-1]['shop'] = 'gaster_w9'

    # el anillo (tramos rectos con curvas, como el boceto)
    w.path('tuberia-w8', 'w9-1', rounded([[X_RING_L - 2, Y_RING_BOTTOM], [X_RING_R, Y_RING_BOTTOM], [X_RING_R, 173]], r=14))
    w.path('w9-1', 'w9-2', rounded([[X_RING_R, 173], [X_RING_R, Y_RING_TOP], [X_RING_L, Y_RING_TOP]], r=14))
    w.path('w9-2', 'castillo')
    w.path('castillo', 'w9-3', rounded([[X_RING_L, Y_CASTLE], [250, Y_CASTLE], [250, Y_A], [X_A, Y_A]], r=12))
    w.path('w9-3', 'palacio')  # por la escalera
    w.path('w9-3', 'w9-4', rounded([[X_A, Y_A], [X_A, 120], [X_RAMP, 88], [X_RAMP, Y_TOP], [216, Y_TOP]], r=10))
    w.path('w9-4', 'w9-5', rounded([[216, Y_TOP], [X_STEP, Y_TOP], [X_STEP, Y_STEP], [319, Y_STEP]], r=10))
    w.path('w9-5', 'castillo-final')
    w.path('castillo-final', 'estrella')
    w.path('tuberia', 'tienda')

    w.block_graph()
    # el vacio de la tienda (78x60) va encima de todo: sin decorados debajo
    w.blocked[56 - 44:56 + 30, max(0, X_COLUMN - 42):X_COLUMN + 42] = True
    # las torres con luz de Mario's Madness y montones de piedras
    # (dentro del mapa: un decorado que se sale lo agranda, OverworldState.tiledMapSize)
    for name, x, y in (('tower_glow_tall', 412, 96), ('tower_flat', 396, 190)):
        w.put('mm_fortress', name, x, y)
    for name, x, y in (('rock_wedge_pair', 300, 6), ('pebble_pile', 100, 236), ('rock_wedge_single', 420, 236),
                       ('rock_wedge_single', 196, 8), ('rock_wedge_pair', 8, 108), ('pebble_pile', 316, 182)):
        w.place('mm_fortress', name, x, y, overlap=False)
    w.fill([('mm_fortress', 'pebble_light'), ('mm_fortress', 'pebble_dark'), ('mm_fortress', 'ground_tuft')], 14, seed=7,
           overlap=False, chance=0.45)
    return w


def main(args):
    dry = '--dry-run' in args
    files = [a for a in args if not a.startswith('--')]
    w = build()
    if not dry and '--force' not in args and w.edited_by_hand():
        raise SystemExit('world9.json se ha editado (en el editor o a mano): usa --force para sobrescribirlo.')
    if files:
        w.preview(files[0])
        print('vista previa -> ' + files[0])
    if dry:
        return
    w.write(MM_MUSIC)


if __name__ == '__main__':
    main(sys.argv[1:])
