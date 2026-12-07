"""Genera W2, el desierto (`world2`), segun el boceto del usuario (07/12/2026; reestructuracion de mundos).

Uso:  python tools/build_world2.py [vista_previa.png] [--dry-run] [--force]
Necesita Pillow y numpy (world_kit.py). Si world2.json se ha guardado desde el editor, no lo sobrescribe salvo con
--force. (Hasta el 07/12/2026 `world2` era el bosque: ahora es `world4`, tools/build_world4.py.)

Escribe:
  assets/shared/overworlds/world2.json
  assets/shared/images/overworld/world2/tiles.*   el terreno troceado en 8x8
  assets/shared/music/overworld/world2.ogg        solo si falta: provisional, la del mundo 1 de Mario's Madness
y lo copia a las builds que existan (export/*/...).

El boceto es vertical (mapa de 288x480: la camara sigue a BF), en arena de SMW (paleta 'desert' de world_kit). Lo que
el usuario rayo en morado en su segunda revision (07/12/2026) son las paredes de los acantilados, no suelo:
  - Arriba, una meseta con el castillo final (con el cartel del 2) y, a su derecha, la tuberia verde a W3. Su pared
    es alta y, por la derecha, cae hasta el mar. Se sube por una escalera (los cuadrados del boceto).
  - Debajo, la tierra: el nivel del centro, a su izquierda la tuberia gris a W0 (en un saliente) y a su derecha la
    tienda de Gaster. Mas abajo, el anillo (con curvas): por la derecha dos niveles y el castillo clasico (Sand
    Castle); por la izquierda un puente de madera que cruza el canon (con un nivel encima). No hay sprite de puente:
    lo dibuja World.bridge (world_kit); su madera es terreno de puente en el juego (ni franja ni escalera; BF anda).
  - El canon corta la tierra por la izquierda (su pared al norte, agua al fondo, abierto al mar por el oeste).
  - Abajo, la estrella que vuelve a W1 (BF llega por ella), colgando del anillo.
Orden: estrella -> w2-1 -> w2-2 -> castillo (o w2-3 por el puente) -> w2-4 (centro) -> tienda, tuberia gris,
castillo final -> tuberia verde a W3. Niveles de prueba de 3 s (tutorial1..5).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_world1 as w1  # noqa: E402
import world_kit as k  # noqa: E402

MM_MUSIC = 'C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/mamami/assets/music/warpzone/1.ogg'
SONGS = ['tutorial1', 'tutorial2', 'tutorial3', 'tutorial4', 'tutorial5']

W, H = 288, 480
TOP_CLIFF = 40         # pared de la meseta de arriba sobre la tierra del medio
LAND_CLIFF = 28        # pared de la tierra sobre el agua (el mar y el canon)
X_MID = 113            # el nivel del centro, la subida a la meseta y el cruce de arriba del anillo
X_LEFT, X_RIGHT = 50, 217  # los dos lados del anillo (el de la izquierda cruza el canon por el puente)
X_SEA = 246            # a partir de aqui no hay tierra del medio: la pared de la meseta cae hasta el mar
Y_TOP = 40             # la meseta del castillo final
Y_MID = 152            # el nivel del centro, la tuberia gris y la tienda
Y_RING_TOP = 223       # el lado de arriba del anillo (con el castillo)
Y_RIM = 252            # borde norte del canon (empieza su pared)
Y_SHORE = 330          # orilla sur del canon
Y_RING_BOTTOM = 372    # el lado de abajo
R = 14                 # radio de las curvas del anillo


def song(i):
    return SONGS[i % len(SONGS)]


def title(i):
    return 'Tutorial %d' % (i % len(SONGS) + 1)


def corner(cx, cy, dx, dy, r=R, steps=4):
    """Esquina redondeada en (cx, cy): se llega en horizontal desde el lado `dx` (-1 izquierda, 1 derecha) y se sale
    en vertical hacia `dy` (-1 arriba, 1 abajo). Devuelve los puntos del arco, en orden."""
    pts = []
    for i in range(steps + 1):
        a = math.pi / 2 * i / steps
        # el arco tiene su centro en (cx + dx*r, cy + dy*r)
        pts.append([int(round(cx + dx * r - dx * r * math.sin(a))), int(round(cy + dy * r - dy * r * math.cos(a)))])
    return pts


def build():
    w = k.World('world2', W, H, 'desert', 'World 2', 'overworld/world2', 'overworld/backgrounds/world1_sea', start='estrella')
    # la tierra (una sola altura): el saliente de la izquierda, la parte de arriba, el lado derecho que baja hasta
    # abajo y la parte de abajo; el canon (abierto al mar por el oeste) queda entre medias, con su pared al norte
    w.layer(w.land(w.rect(8, 92, 64, Y_RIM, 8), w.rect(56, 100, X_SEA, Y_RIM, 8), w.rect(152, 100, X_SEA, 440, 8),
                   w.rect(8, Y_SHORE, X_SEA, 440, 10)), LAND_CLIFF, seed=1)
    # la meseta de arriba: su pared cae sobre la tierra del medio y, por la derecha, hasta el mar
    w.layer(w.land(w.rect(58, 8, 278, 72, 10)), lambda x: TOP_CLIFF if x < X_SEA else TOP_CLIFF + LAND_CLIFF, seed=3)
    # el puente sobre el canon (de la tierra de arriba a la orilla de abajo) lo pinta el juego en el camino: el de
    # peldanos de SMW, que se revela con el camino (07/12/2026)

    w.node('estrella', 118, 420, 'To World 1', kind='warp', look=k.STAR, world='world1', unlocked=True)
    w.node('cruce-sur', 118, Y_RING_BOTTOM, 'Crossing', kind='empty', look=w1.HIDDEN_LOOK, unlocked=True)
    w.node('w2-1', X_RIGHT, 334, title(0), song=song(0), unlocked=True, unlocks=['w2-2'])
    w.node('w2-2', 180, 284, title(1), song=song(1), look=k.LEVEL_MID, unlocks=['castillo'])
    w.node('castillo', 180, Y_RING_TOP, 'Sand Castle', song=song(2), look=k.CLASSIC_CASTLE, unlocks=['cruce-norte', 'w2-4'])
    w.node('cruce-norte', X_MID, Y_RING_TOP, 'Crossing', kind='empty', look=w1.HIDDEN_LOOK)
    w.node('w2-3', X_LEFT, 296, title(3), song=song(3), look=k.LEVEL_MID, unlocked=True)  # en el puente (pequeno)
    w.node('w2-4', X_MID, Y_MID, title(4), song=song(4), look=k.SECRET, unlocks=['tienda', 'castillo-final'])
    w.node('tuberia', 34, Y_MID - 12, 'Warp Zone', kind='warp', look=k.PIPE_GRAY, world='world0', unlocked=True)
    w.node('tienda', 172, Y_MID, "Gaster's Shop", kind='shop', look=dict(w1.SHOP_LOOK))
    w.nodes[-1]['shop'] = 'gaster_w2'
    w.node('castillo-final', 160, Y_TOP, 'Cliff Castle', song=song(0), look=k.smw_castle(2, 'l'), danmaku='turntable',
           unlocks=['tuberia-verde'])
    w.node('tuberia-verde', 250, Y_TOP, 'To World 3', kind='warp', look=w1.PIPE_LOOK, world='world3')

    # el anillo: de la estrella al cruce de abajo; por la derecha w2-1, w2-2 y el castillo; por la izquierda el
    # puente con w2-3
    w.path('estrella', 'cruce-sur')
    w.path('cruce-sur', 'w2-1', [[X_RIGHT - R, Y_RING_BOTTOM]] + corner(X_RIGHT, Y_RING_BOTTOM, -1, -1)[1:])
    w.path('w2-1', 'w2-2', [[X_RIGHT, 284 + R]] + list(reversed(corner(X_RIGHT, 284, -1, 1)))[1:])
    w.path('w2-2', 'castillo')
    w.path('castillo', 'cruce-norte')
    w.path('cruce-norte', 'w2-3', [[X_LEFT + R, Y_RING_TOP]] + corner(X_LEFT, Y_RING_TOP, 1, 1)[1:])
    w.path('w2-3', 'cruce-sur', [[X_LEFT, Y_RING_BOTTOM - R]] + list(reversed(corner(X_LEFT, Y_RING_BOTTOM, 1, -1)))[1:])
    # el centro y lo que abre
    w.path('cruce-norte', 'w2-4')
    w.path('w2-4', 'tuberia', [[34, Y_MID]])
    w.path('w2-4', 'tienda')
    w.path('w2-4', 'castillo-final', [[X_MID, Y_TOP]])  # sube la pared de la meseta por la escalera
    w.path('castillo-final', 'tuberia-verde')

    w.block_graph()
    # el vacio de la tienda (78x60) va encima de todo: sin decorados debajo, que asomarian por delante de el
    shop_x, shop_y = 172, Y_MID
    w.blocked[shop_y - 44:shop_y + 30, shop_x - 42:shop_x + 42] = True
    # montones de rocas por la meseta y la tierra (los cuadrados del boceto junto a la subida son la escalera)
    for x, y in ((70, 46), (90, 52), (196, 50), (228, 58), (76, 112), (232, 112), (172, 196), (238, 176),
                 (30, 120), (178, 352), (36, 404)):
        w.place('smw_desert', 'rock_mound', x - 8, y - 7, overlap=False)
    # rocas en el agua del canon y en el mar
    for x, y in ((92, 300), (132, 292), (20, 304), (270, 200)):
        w.put('smw_desert', 'rock_sea', x - 8, y - 8)
    for atlas, name, x, y in (('smw_desert', 'hill_eyes_big', 164, 306), ('smw_desert', 'hill_eyes_small', 66, 176),
                              ('smw_desert', 'hill_eyes_big', 208, 196), ('smw_desert', 'pond_round', 204, 248),
                              ('smw_desert', 'hill_eyes_small', 22, 388), ('smw_desert', 'rock_wedge', 160, 398),
                              ('smw_desert', 'hill_eyes_big', 208, 14), ('smw_desert', 'rock_wedge', 72, 20),
                              ('smw_desert', 'hill_eyes_small', 60, 346), ('smw_desert', 'rock_mound', 224, 404)):
        w.place(atlas, name, x, y, overlap=False)
    w.fill([('smw_desert', 'rock_small'), ('smw_desert', 'pebbles'), ('smw_desert', 'stone_post'), ('smw_desert', 'bush_small'),
            ('smw_desert', 'rock_wedge')], 15, seed=5, overlap=False, chance=0.5)
    return w


def main(args):
    dry = '--dry-run' in args
    files = [a for a in args if not a.startswith('--')]
    w = build()
    if not dry and '--force' not in args and w.edited_by_hand():
        raise SystemExit('world2.json se ha editado (en el editor o a mano): usa --force para sobrescribirlo.')
    if files:
        w.preview(files[0])
        print('vista previa -> ' + files[0])
    if dry:
        return
    w.write(MM_MUSIC)


if __name__ == '__main__':
    main(sys.argv[1:])
