"""Genera W5, W6 y W7: copias de tres mundos de Mario's Madness (07/12/2026; reestructuracion de mundos).

Uso:  python tools/build_mm_worlds.py [world5|world6|world7 ...] [--preview carpeta] [--dry-run] [--force]
Sin nombres, los tres. Necesita Pillow, numpy y scipy. Si un mundo se ha guardado desde el editor, no lo sobrescribe
salvo con --force. Solo lee la carpeta del mod (no la toca).

  W5 (`world5`) = su mundo 2, el bosque del lago (assets/images/warpzone/2 del mod)
  W6 (`world6`) = su mundo 3, el camino de estrellas con arcoiris (warpzone/3)
  W7 (`world7`) = su mundo 5, la torre del castillo sobre la lava (warpzone/5)

Escribe, por mundo:
  assets/shared/overworlds/<mundo>.json
  assets/shared/images/overworld/<mundo>/tiles.*    sus capas tal cual, troceadas en 8x8
  assets/shared/images/overworld/<mundo>/...        lo que va delante de BF (las nubes del bosque, el muro del
                                                    balcon de la torre)
  assets/shared/images/overworld/backgrounds/...    el negro de fondo o el cielo animado de las estrellas
  assets/shared/music/overworld/<mundo>.ogg         la de ese mundo del mod (solo si falta)
y lo copia a las builds que existan (export/*/...).

Como se copian (el codigo publico de Mario's Madness, WarpState.hx y WarpData.hx, dice donde va cada cosa): en el mod
cada mundo es un dibujo de 256x249 a escala 3 centrado en la pantalla, y un pixel del dibujo es un pixel de nuestro
mapa. Los nodos van donde estan sus puntos (getPos) y los caminos siguen los suyos (path.png, el ultimo fotograma, con
todo abierto). Lo que se ha tenido que cambiar:
  - En el bosque los caminos los pone el juego (franja beis y, por el lago, a nado), como en el mod, que los
    descubre poco a poco. En las estrellas y la torre el camino es parte del dibujo (los arcoiris, la alfombra roja):
    va pintado entero desde el principio y nuestros caminos son invisibles (BF anda por encima).
  - Cada mundo lleva su tuberia gris a W0 y su salida al siguiente, que el mod no tiene; en el bosque se abre un claro
    para cada una (se borran los arbustos y arbolitos que tapan).
  - La estrella de salida de la torre sube 14 px (en el mod esta al borde de abajo: aqui el mapa crecia).
  - No se copian el Bowser que vuela por el cielo de la torre ni sus rayos (nuestros decorados no se mueven), ni las
    capas del mundo "I Hate You" (el lago rojo).
Niveles de prueba de 3 s (tutorial1..5), como en W2-W9.
"""
import os
import shutil
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_world1 as w1  # noqa: E402
import world_kit as k  # noqa: E402

MM = 'C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/mamami/assets'
WZ = MM + '/images/warpzone/'
SONGS = ['tutorial1', 'tutorial2', 'tutorial3', 'tutorial4', 'tutorial5']
LEVEL = k.LEVEL
BIG = k.LEVEL_MID  # el punto grande del mod ("big")
HIDDEN = dict(w1.HIDDEN_LOOK)  # el nivel escondido del lago (en el mod es invisible)
GRASS = (120, 184, 64)


def song(i):
    return SONGS[i % len(SONGS)]


def title(i):
    return 'Tutorial %d' % (i % len(SONGS) + 1)


def layer(path, crop=None):
    img = Image.open(path).convert('RGBA')
    return img.crop(crop) if crop else img


def stack(size, *layers):
    """Las capas del mod una encima de otra (cada una con su sitio), en un lienzo transparente."""
    out = Image.new('RGBA', size)
    for img, (x, y) in layers:
        out.alpha_composite(img, (x, y))
    return out


def set_canvas(w, img, dy=0):
    """El dibujo del mod como terreno del mundo, desplazado `dy` px (recortes del mapa)."""
    a = np.array(img)
    if dy < 0:
        a = a[-dy:]
    h = min(w.H, a.shape[0])
    w.canvas[:h, :a.shape[1]] = a[:h, :w.W]


def clearing(w, x0, y0, x1, y1, small=900):
    """Un claro en el bosque: los arbustos y arbolitos (manchas de menos de `small` px que no son hierba) que tocan el
    rectangulo se borran enteros; de lo grande (los arboles en fila) solo lo que cae dentro. Se rellena de hierba."""
    rgb = w.canvas[..., :3]
    grass = np.all(rgb == GRASS, axis=-1)  # las matitas (TUFT) cuentan como mancha: el verde claro de los arbolitos es ese
    solid = (w.canvas[..., 3] > 0) & ~grass
    labels, count = ndimage.label(solid, structure=np.ones((3, 3)))
    box = np.zeros_like(solid)
    box[y0:y1, x0:x1] = True
    erase = box & solid
    for lab in np.unique(labels[box & solid]):
        comp = labels == lab
        if comp.sum() <= small:
            erase |= comp
    w.canvas[erase, :3] = GRASS
    w.canvas[erase, 3] = 255


def front_sprite(w, name, x, y, fps=0, anim=''):
    w.extra_sprites.append({'image': 'overworld/%s/%s' % (w.name, name), 'anim': anim, 'fps': fps, 'x': x, 'y': y,
                            'flipX': False, 'flipY': False, 'scale': 1, 'alpha': 1, 'front': True})


def copy_atlas(w, src_base, dst_base):
    for ext in ('.png', '.xml'):
        if os.path.exists(src_base + ext):
            w.extra_files.append((src_base + ext, dst_base + ext))


def silent(w, a, b, points=None):
    """Un camino que ya esta dibujado en el mapa (arcoiris, alfombra): ni franja ni puntitos."""
    w.paths.append(w1.path(a, b, points, road=False, dots=''))


# ------------------------------------------------------------------------------------------ W5: el bosque
DY5 = -32  # el mapa empieza en la fila 32 del dibujo (la franja negra de arriba sobra)


def build_world5():
    w = k.World('world5', 256, 192, 'snow', 'World 5', 'overworld/world5', k.flat_bg((0, 0, 0), 'mm_black'),
                start='estrella')
    set_canvas(w, layer(WZ + '2/bg1.png'), DY5)

    def at(x, y):
        return x, y + DY5

    # los claros de los dos nodos que el mod no tiene
    clearing(w, 25, 138 + DY5, 43, 160 + DY5)
    clearing(w, 194, 78 + DY5, 219, 102 + DY5)

    w.node('estrella', *at(33, 130), 'To World 4', kind='warp', look=k.STAR, world='world4', unlocked=True)
    w.node('tuberia', *at(33, 152), 'Warp Zone', kind='warp', look=k.PIPE_GRAY, world='world0', unlocked=True)
    w.node('w5-1', *at(66, 130), title(0), song=song(0), look=LEVEL, unlocked=True, unlocks=['w5-2', 'w5-4'])
    w.node('w5-2', *at(113, 99), title(1), song=song(1), look=HIDDEN, unlocks=['castillo'])  # el remolino del lago
    w.node('castillo', *at(113, 70), 'Lake Castle', song=song(2), look=k.CLASSIC_CASTLE)
    w.node('w5-4', *at(113, 163), title(3), song=song(3), look=LEVEL, unlocks=['w5-5'])
    w.node('w5-5', *at(152, 188), title(4), song=song(4), look=LEVEL, unlocks=['w5-6'])
    w.node('w5-6', *at(181, 139), title(5), song=song(5), look=LEVEL, unlocks=['w5-7'])
    w.node('w5-7', *at(181, 90), title(6), song=song(6), look=BIG, unlocks=['estrella-w6'])
    w.node('estrella-w6', *at(206, 90), 'To World 6', kind='warp', look=k.STAR, world='world6')

    def pts(*p):
        return [list(at(x, y)) for x, y in p]

    w.path('estrella', 'w5-1')
    w.path('estrella', 'tuberia')
    # el arco de la izquierda y, desde sus puntas, a nado por el lago
    w.path('w5-1', 'w5-2', pts((66, 118), (67, 109), (71, 101), (77, 96), (86, 94)), move='swim')
    w.path('w5-1', 'w5-4', pts((66, 142), (67, 151), (71, 159), (77, 163), (88, 164)), move='swim')
    w.path('w5-2', 'castillo', move='swim')
    w.path('w5-2', 'w5-4', move='swim')
    w.path('w5-4', 'w5-5', pts((113, 188)), move='swim')
    w.path('w5-5', 'w5-6', pts((172, 188), (178, 184), (181, 177)))
    w.path('w5-6', 'w5-7')
    w.path('w5-7', 'estrella-w6')

    # las nubes de los bordes, delante de BF (su bg3: 6 fotogramas a 6 fps)
    copy_atlas(w, WZ + '2/bg3', 'overworld/world5/clouds')
    front_sprite(w, 'clouds', 15, 43 + DY5, fps=6, anim='idle')
    return w, MM + '/music/warpzone/2.ogg'


# ------------------------------------------------------------------------------------------ W6: las estrellas
def build_world6():
    # el cielo (bg1, animado: las estrellas parpadean) es el fondo; las plataformas y los arcoiris, el terreno
    copy_atlas_bg = (WZ + '3/bg1', 'overworld/backgrounds/mm_star_road')
    for ext in ('.png', '.xml'):
        out = os.path.join(k.IMAGES, *copy_atlas_bg[1].split('/')) + ext
        os.makedirs(os.path.dirname(out), exist_ok=True)
        shutil.copyfile(copy_atlas_bg[0] + ext, out)
    w = k.World('world6', 256, 249, 'snow', 'World 6', 'overworld/world6', copy_atlas_bg[1], bg_fps=6, start='estrella')
    rainbows = layer(WZ + '3/path.png', (0, 0, 169, 177))  # "path 5": todos abiertos (en su sitio: +42, +44)
    set_canvas(w, stack((256, 249), (layer(WZ + '3/bg2.png'), (0, 0)), (rainbows, (42, 44))))

    w.node('estrella', 127, 126, 'To World 5', kind='warp', look=k.STAR, world='world5', unlocked=True)
    w.node('tuberia', 147, 124, 'Warp Zone', kind='warp', look=k.PIPE_GRAY, world='world0', unlocked=True)
    w.node('w6-1', 78, 187, title(0), song=song(0), look=LEVEL, unlocked=True, unlocks=['w6-2'])
    w.node('w6-2', 180, 187, title(1), song=song(1), look=LEVEL, unlocks=['w6-3'])
    w.node('w6-3', 207, 109, title(2), song=song(2), look=LEVEL, unlocks=['w6-4'])
    w.node('w6-4', 128, 70, title(3), song=song(3), look=LEVEL, unlocks=['w6-5'])
    w.node('w6-5', 49, 109, title(4), song=song(4), look=LEVEL, danmaku='metronome', unlocks=['estrella-w7'])
    w.node('estrella-w7', 29, 107, 'To World 7', kind='warp', look=k.STAR, world='world7')

    silent(w, 'estrella', 'tuberia')
    # por encima de los arcoiris (su linea del medio)
    silent(w, 'estrella', 'w6-1', [[118, 132], [106, 127], [96, 126], [86, 129], [78, 136], [72, 147], [68, 159],
                                   [65, 171], [66, 180]])
    silent(w, 'w6-1', 'w6-2', [[92, 194], [166, 194]])
    silent(w, 'w6-2', 'w6-3', [[175, 179], [177, 167], [181, 152], [185, 140], [190, 130], [196, 121]])
    silent(w, 'w6-3', 'w6-4', [[193, 104], [187, 93], [179, 85], [168, 78], [156, 74], [144, 74]])
    silent(w, 'w6-4', 'w6-5', [[112, 74], [100, 74], [89, 78], [79, 84], [71, 92], [66, 100]])
    silent(w, 'w6-5', 'estrella-w7')
    return w, MM + '/music/warpzone/3.ogg'


# ------------------------------------------------------------------------------------------ W7: la torre
def build_world7():
    w = k.World('world7', 256, 256, 'snow', 'World 7', 'overworld/world7', k.flat_bg((0, 0, 0), 'mm_black'),
                start='estrella')
    carpet = layer(WZ + '5/path.png', (0, 506, 44, 759))  # "path 3": la alfombra entera (en su sitio: +106, -2)
    set_canvas(w, stack((256, 249), (layer(WZ + '5/bg1.png'), (0, 0)), (layer(WZ + '5/bg2.png'), (0, 0)), (carpet, (106, -2))))

    w.node('estrella', 128, 216, 'To World 6', kind='warp', look=k.STAR, world='world6', unlocked=True)
    w.node('w7-1', 128, 166, title(0), song=song(0), look=LEVEL, unlocked=True, unlocks=['w7-2'])
    w.node('w7-2', 128, 96, title(1), song=song(1), look=LEVEL, unlocks=['w7-3'])
    w.node('tuberia', 92, 96, 'Warp Zone', kind='warp', look=k.PIPE_GRAY, world='world0', unlocked=True)
    w.node('w7-3', 128, 26, title(2), song=song(2), look=BIG, danmaku='maestro', unlocks=['estrella-w10'])
    w.node('estrella-w10', 164, 96, 'To World 10', kind='warp', look=k.STAR, world='world10')

    silent(w, 'estrella', 'w7-1')
    silent(w, 'w7-1', 'w7-2')
    silent(w, 'w7-2', 'w7-3')
    silent(w, 'w7-2', 'tuberia')
    silent(w, 'w7-2', 'estrella-w10')

    # el muro del balcon de abajo va delante de BF (su bg3)
    w.extra_files.append((WZ + '5/bg3.png', 'overworld/world7/front.png'))
    front_sprite(w, 'front', 0, 0)
    return w, MM + '/music/warpzone/5.ogg'


BUILDERS = {'world5': build_world5, 'world6': build_world6, 'world7': build_world7}


def main(args):
    dry = '--dry-run' in args
    preview_dir = None
    if '--preview' in args:
        preview_dir = args[args.index('--preview') + 1]
    names = [a for a in args if a in BUILDERS] or list(BUILDERS)
    for name in names:
        w, music = BUILDERS[name]()
        if not dry and '--force' not in args and w.edited_by_hand():
            raise SystemExit('%s.json se ha editado (en el editor o a mano): usa --force para sobrescribirlo.' % name)
        if preview_dir:
            out = os.path.join(preview_dir, name + '.png')
            w.preview(out)
            print('vista previa -> ' + out)
        if not dry:
            w.write(music)


if __name__ == '__main__':
    main(sys.argv[1:])
