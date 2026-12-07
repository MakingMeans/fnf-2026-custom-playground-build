"""Genera W3, el subterraneo (`world3`), segun el boceto del usuario (07/12/2026; reestructuracion de mundos).

Uso:  python tools/build_world3.py [vista_previa.png] [--dry-run] [--force]
Necesita Pillow, numpy y scipy (world_kit.py). Si world3.json se ha guardado desde el editor, no lo sobrescribe salvo
con --force. La vista previa buena (la del juego) la saca tools/world_preview.py.

Escribe:
  assets/shared/overworlds/world3.json
  assets/shared/images/overworld/world3/tiles.*     el terreno troceado en 8x8
  assets/shared/images/overworld/backgrounds/cave_dark.*  el fondo: oscuridad con motitas
  assets/shared/music/overworld/world3.ogg          solo si falta: provisional, la del mundo 4 de Mario's Madness
y lo copia a las builds que existan (export/*/...).

El boceto es apaisado (mapa de 448x320: la camara sigue a BF), con la paleta 'cave' de world_kit sobre el vacio. Se
lee como el de W2: las rayas onduladas son el borde de cada superficie (debajo empieza su pared), los cuadrados de la
pared de la izquierda son la escalera y lo rayado en cuadricula son puentes (los pinta el juego en los caminos que van
por el aire: el de piedra de SMW en horizontal y el de peldanos en vertical; BF anda por ellos).
  - En el centro, un pilar con la tuberia verde por la que llega BF de W2; un puente sube de el al arco (w3-1).
  - El arco se apoya en tres pilares de la fortaleza (el de la tapa clara de W9, tal cual; correccion del usuario sobre
    su maqueta): uno en cada esquina y otro bajo w3-1. Entre ellos, puentes.
  - El puente en arco baja por la izquierda (w3-2) hasta el bloque de abajo, de donde sale la escalera de la pared de
    la columna alta (con el castillo clasico arriba), y por la derecha (w3-3) hasta el bloque con la tienda de Gaster.
  - Arriba, otro puente de la columna del castillo a la de la derecha (w3-4), y en esta: w3-5 con la tuberia gris a
    W0 a su derecha y, por caminos rectos con curvas suaves (correccion del usuario), el castillo final (con su matorral, la torre
    del 3) y la tuberia verde a W8.
Orden: tuberia de W2 -> w3-1 -> w3-2 (y w3-3 -> tienda) -> escalera -> castillo -> w3-4 -> w3-5 (tuberia gris) ->
castillo final -> tuberia verde a W8. Niveles de prueba de 3 s (tutorial1..5).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_world1 as w1  # noqa: E402
import world_kit as k  # noqa: E402

MM_MUSIC = 'C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/mamami/assets/music/warpzone/4.ogg'
SONGS = ['tutorial1', 'tutorial2', 'tutorial3', 'tutorial4', 'tutorial5']

W, H = 448, 320  # la camara ensena 320 de alto: las paredes llegan hasta abajo
# las superficies (x0, y0, x1, y1) y lo que cae su pared
COLUMN = (24, 20, 95, 70)        # la columna del castillo clasico (su pared baja hasta el bloque de abajo)
BLOCK = (12, 196, 136, 252)      # el bloque de abajo a la izquierda: aqui llega BF
PILLAR = (150, 146, 206, 200)    # el pilar del centro, con la tuberia gris
SHOP_BLOCK = (258, 204, 318, 256)  # el bloque de la tienda
RIGHT = (345, 18, 470, 352)      # la columna de la derecha (sigue fuera del mapa por la derecha y por abajo)

X_STAIRS = 52                    # la escalera de la columna y el castillo clasico
X_ARCH_L, X_ARCH_R = 120, 288    # las dos patas del puente en arco (con un pilar de la fortaleza en cada esquina)
Y_ARCH = 100                     # su lado de arriba
X_PILLAR = 176                   # el pilar del centro (w3-1 encima, en otro pilar de la fortaleza)
# los pilares de la fortaleza del arco: tapas de 32 px centradas en las esquinas y en w3-1; entre tapa y tapa, el puente
# de piedra justo de pilares enteros (de x = 8n a x = 8m + 7: cada tapa empieza en un multiplo de 8)
TOWER = ('mm_fortress', 'tower_glow_tall')
TOWER_CAP = 32                   # filas de la tapa (lo de debajo es la columna)
TOWER_ROW = 40                   # una fila de la columna, que se repite hasta el fondo del mapa
# la columna, con su gris de siempre (el usuario la prefiere asi, no a juego con W3) pero un punto mas azul: el juego
# la toma por aire (OverworldTerrain.BACKDROP_COLORS) y los puentes pasan por encima, no una escalera
TOWER_SHAFT = (88, 88, 89)
Y_TOP = 46                       # el puente de arriba, el castillo clasico y w3-5
X_RIGHT = 388                    # la columna de la derecha
# la tuberia gris, a la derecha de w3-5 (un nodo a menos de 32 px del borde agranda el mapa hasta el siguiente
# multiplo del fondo: OverworldState.tiledMapSize)
X_PIPE_GRAY = 416


def song(i):
    return SONGS[i % len(SONGS)]


def title(i):
    return 'Tutorial %d' % (i % len(SONGS) + 1)


def rounded(points, r=6, steps=4):
    """Una linea quebrada (de nodo a nodo) con las esquinas redondeadas (radio r): tramos rectos unidos por curvas.
    Devuelve solo los puntos de en medio (los extremos son los nodos)."""
    out = []
    for i in range(1, len(points) - 1):
        p0, p1, p2 = points[i - 1], points[i], points[i + 1]
        d0 = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
        d1 = math.hypot(p2[0] - p1[0], p2[1] - p1[1])
        a = [p1[0] + (p0[0] - p1[0]) * min(r, d0 / 2) / d0, p1[1] + (p0[1] - p1[1]) * min(r, d0 / 2) / d0]
        b = [p1[0] + (p2[0] - p1[0]) * min(r, d1 / 2) / d1, p1[1] + (p2[1] - p1[1]) * min(r, d1 / 2) / d1]
        for j in range(steps + 1):
            t = j / steps  # curva de Bezier con el vertice de control
            out.append([round((1 - t) ** 2 * a[c] + 2 * (1 - t) * t * p1[c] + t * t * b[c], 1) for c in (0, 1)])
    return out


def tower_pillar(w, cx, cy):
    """Un pilar de la fortaleza (el de la tapa clara de W9, eleccion del usuario) pintado en el terreno con la tapa
    centrada en (cx, cy): la tapa es suelo (camino beis encima) y va sobre todo; la columna baja por detras de lo que ya
    hay pintado hasta el fondo del mapa."""
    frame = k.prop_frame(*TOWER)
    x0, y0 = cx - frame.width // 2, cy - TOWER_CAP // 2
    for y in range(max(0, y0), w.H):
        ty = y - y0
        row = ty if ty < frame.height - 12 else TOWER_ROW
        for tx in range(frame.width):
            r, g, b, a = frame.getpixel((tx, row))
            x = x0 + tx
            if a < 128 or not 0 <= x < w.W:
                continue
            if (r, g, b) == (88, 88, 88):  # el gris de la columna
                (r, g, b) = TOWER_SHAFT
            if ty >= TOWER_CAP and w.canvas[y, x, 3] > 0:
                continue  # por detras de las islas
            w.setpx(x, y, (r, g, b))
            w.blocked[y, x] = True
        if ty < TOWER_CAP:
            w.ground[y, max(0, x0):x0 + frame.width] = True


def build():
    bg = k.flat_bg((8, 8, 16), 'cave_dark', specks=[(24, 24, 40), (40, 40, 64)])
    w = k.World('world3', W, H, 'cave', 'World 3', 'overworld/world3', bg, bg_fps=0, start='tuberia-w2')
    # el terreno: primero la columna (su pared llega hasta el bloque de abajo, que se pinta encima), luego lo demas
    w.layer(w.land(w.rect(*COLUMN, 8)), BLOCK[1] - COLUMN[3] + 2, seed=1)
    w.layer(w.land(w.rect(*BLOCK, 8)), 80, seed=2)
    w.layer(w.land(w.rect(*PILLAR, 8)), 130, seed=3)
    w.layer(w.land(w.rect(*SHOP_BLOCK, 8)), 80, seed=4)
    w.layer(w.land(w.rect(*RIGHT, 10)), 0, seed=5)
    # los pilares de la fortaleza en el arco (correccion del usuario sobre su maqueta: mejor que curvas de tablones)
    for x in (X_ARCH_L, X_PILLAR, X_ARCH_R):
        tower_pillar(w, x, Y_ARCH)

    # los puentes los pinta el juego en los caminos que van por el aire (07/12/2026): el de piedra de SMW en los tramos
    # horizontales y el de peldanos en los verticales; se revelan con el camino. En el arco van de pilar a pilar

    # BF llega de W2 por la tuberia verde del pilar del centro (07/12/2026, correccion del usuario: la gris va arriba a
    # la derecha, junto a w3-5)
    w.node('tuberia-w2', X_PILLAR, 178, 'To World 2', kind='warp', look=w1.PIPE_LOOK, world='world2', unlocked=True)
    w.node('w3-1', X_PILLAR, Y_ARCH, title(0), song=song(0), look=k.LEVEL_MID, unlocked=True, unlocks=['w3-2', 'w3-3'])
    w.node('w3-2', X_ARCH_L, 168, title(1), song=song(1), look=k.LEVEL_MID, unlocks=['castillo'])
    w.node('w3-3', X_ARCH_R, 150, title(2), song=song(2), look=k.LEVEL_MID, unlocks=['tienda'])
    w.node('tienda', X_ARCH_R, 234, "Gaster's Shop", kind='shop', look=dict(w1.SHOP_LOOK))
    w.nodes[-1]['shop'] = 'gaster_w3'
    w.node('castillo', X_STAIRS, Y_TOP, 'Cave Castle', song=song(3), look=k.CLASSIC_CASTLE, unlocks=['w3-4'])
    w.node('w3-4', 218, Y_TOP, title(4), song=song(4), look=k.LEVEL_MID, unlocks=['w3-5'])
    w.node('w3-5', X_RIGHT, Y_TOP, title(0), song=song(0), look=k.LEVEL_MID, unlocks=['castillo-final'])
    w.node('tuberia', X_PIPE_GRAY, Y_TOP, 'Warp Zone', kind='warp', look=k.PIPE_GRAY, world='world0', unlocked=True)
    w.node('castillo-final', X_RIGHT, 140, 'Crystal Castle', song=song(1), look=k.smw_castle(3, 'l'), danmaku='crystal',
           unlocks=['tuberia-verde'])
    w.node('tuberia-verde', X_RIGHT, 236, 'To World 8', kind='warp', look=w1.PIPE_LOOK, world='world8')

    # el arco (por puentes; BF anda por ellos)
    w.path('tuberia-w2', 'w3-1')
    w.path('w3-1', 'w3-2', [[X_ARCH_L, Y_ARCH]])
    w.path('w3-1', 'w3-3', [[X_ARCH_R, Y_ARCH]])
    w.path('w3-3', 'tienda')
    # de la pata izquierda, por el bloque de abajo, a la escalera de la pared de la columna (el juego la pinta sola y
    # BF trepa) hasta el castillo clasico; luego el puente de arriba
    w.path('w3-2', 'castillo', rounded([[X_ARCH_L, 168], [X_ARCH_L, 228], [X_STAIRS, 228], [X_STAIRS, Y_TOP]], r=8))
    w.path('castillo', 'w3-4')
    w.path('w3-4', 'w3-5')
    # la columna de la derecha: tramos rectos con curvas suaves, simetricos (correccion del usuario)
    w.path('w3-5', 'tuberia')
    w.path('w3-5', 'castillo-final', rounded([[X_RIGHT, Y_TOP], [X_RIGHT, 54], [X_RIGHT - 12, 66], [X_RIGHT - 12, 100],
                                               [X_RIGHT, 112], [X_RIGHT, 140]]))
    w.path('castillo-final', 'tuberia-verde', rounded([[X_RIGHT, 140], [X_RIGHT + 24, 140], [X_RIGHT + 36, 152],
                                                        [X_RIGHT + 36, 166], [X_RIGHT + 24, 178], [X_RIGHT + 12, 178],
                                                        [X_RIGHT, 190], [X_RIGHT, 236]]))

    w.block_graph()
    # el vacio de la tienda (78x60) va encima de todo: sin decorados debajo
    w.blocked[234 - 44:234 + 30, X_ARCH_R - 42:X_ARCH_R + 42] = True
    # tuberias que suben desde el fondo del vacio (entre las rocas, no por delante de ellas ni de los puentes)
    for name, x in (('pipe_tall', 220), ('pipe_giant', 238), ('pipe_mid', 140), ('pipe_stub', 328), ('pipe_tall', 206),
                    ('pipe_mid', 100), ('pipe_stub', 254)):
        frame = k.prop_frame('mm_pipes', name)
        y = w.H - frame.height
        area = (slice(y, w.H), slice(x, x + frame.width))
        if not w.ground[area].any() and not w.cliffs[area].any() and not w.blocked[area].any():
            w.put('mm_pipes', name, x, y)
    for name, x, y in (('spike_tall', 72, 22), ('spike_small', 26, 50), ('rock_mound', 410, 84), ('pond_round', 360, 214),
                       ('spike_tall', 360, 96), ('rock_dome', 356, 250), ('spike_small', 20, 226), ('rock_mound', 152, 152),
                       ('spike_small', 196, 186), ('rock_dome', 312, 210), ('spike_tall', 424, 252), ('rock_mound', 360, 176)):
        w.place('smw_cave', name, x, y, overlap=False, edge=2)
    w.fill([('smw_cave', 'rock_dome'), ('smw_cave', 'spike_small'), ('smw_cave', 'bush_small'), ('smw_cave', 'grass_tuft')],
           10, seed=6, overlap=False, chance=0.6)
    # destellos en la oscuridad
    for name, x, y in (('star_cross_gray', 150, 20), ('star_cross_big', 300, 64), ('star_cross_gold', 240, 160),
                       ('star_cross_gray', 110, 270), ('star_cross_big', 20, 150), ('star_cross_gray', 330, 150),
                       ('star_cross_gold', 236, 20)):
        frame = k.prop_frame('smw_cave', name)
        area = (slice(y, y + frame.height), slice(x, x + frame.width))
        if not w.ground[area].any() and not w.cliffs[area].any() and not w.blocked[area].any():
            w.put('smw_cave', name, x, y)
    return w


def main(args):
    dry = '--dry-run' in args
    files = [a for a in args if not a.startswith('--')]
    w = build()
    if not dry and '--force' not in args and w.edited_by_hand():
        raise SystemExit('world3.json se ha editado (en el editor o a mano): usa --force para sobrescribirlo.')
    if files:
        w.preview(files[0])
        print('vista previa -> ' + files[0])
    if dry:
        return
    w.write(MM_MUSIC)


if __name__ == '__main__':
    main(sys.argv[1:])
