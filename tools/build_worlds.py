"""Genera los mundos 3 a 7 (05/12/2026, pedidos por el usuario como prueba de diseno de mundos): nieve, desierto,
subterraneo, fortaleza y lava, con los estilos que faltaban (los bocetos de tools/build_prototypes.py) y el kit de
tools/world_kit.py.

Uso:  python tools/build_worlds.py [world3 ...] [--preview=<carpeta>] [--dry-run] [--force]
Sin nombres, los cinco. No sobrescribe un mundo guardado desde el editor salvo con --force.

Comun a todos:
  - se llega con la estrella del mundo anterior (BF aparece en el nodo inicial);
  - el castillo es la torre de SMW con el cartel del numero del mundo (world7 acaba en el castillo de Bowser);
  - el castillo abre la estrella al mundo siguiente y una tuberia gris a la Star Road (star_world, su pareja es la
    estrella-N de alli, que se abre con ella);
  - una salida secreta (nivel rojo, sin fallos) abre un nivel extra (palacio de interruptor, castillo clasico...);
  - canciones de relleno: tutorial1..tutorial5 (semana test_levels); el usuario las cambiara;
  - musica provisional: las de los mapas de Mario's Madness que ya no usan los mundos 1 a 3.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import world_kit as k  # noqa: E402
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)

MM_MUSIC = mod_dir('mamami') + '/assets/music/warpzone/'
SONGS = ['tutorial1', 'tutorial2', 'tutorial3', 'tutorial4', 'tutorial5']


def song(i):
    return SONGS[i % len(SONGS)]


def title(i):
    return 'Tutorial %d' % (i % len(SONGS) + 1)


def exits(w, number, castle_id, star_at, pipe_at, star_path=None, pipe_path=None):
    """La estrella al mundo siguiente y la tuberia gris a la Star Road, las dos abiertas por el castillo."""
    unlocks = []
    if star_at:
        w.node('estrella', star_at[0], star_at[1], 'To World %d' % (number + 1), kind='warp', look=k.STAR, world='world%d' % (number + 1))
        w.path(castle_id, 'estrella', star_path)
        unlocks.append('estrella')
    w.node('tuberia', pipe_at[0], pipe_at[1], 'To Star Road', kind='warp', look=k.PIPE_GRAY, world='star_world')
    w.path(pipe_path[0] if pipe_path else castle_id, 'tuberia', pipe_path[1] if pipe_path else None)
    unlocks.append('tuberia')
    return unlocks


# ------------------------------------------------------------------------------------------ mundo 3: nieve
def world3():
    """Nieve (el Star World de SMW de noche): una meseta baja de hielo menta y otra encima, bajo un cielo con luna."""
    w = k.World('world3', 416, 224, 'snow', 'World 3', 'overworld/world3', 'overworld/backgrounds/star_sky', bg_fps=2)
    w.layer(w.land(w.rect(16, 104, 400, 190, 12)), 16, seed=1)
    w.layer(w.land(w.rect(136, 22, 376, 92, 10)), 16, seed=2)

    w.node('inicio', 40, 160, 'Start', kind='empty', look=k.START, unlocked=True, unlocks=[])
    w.node('w3-1', 104, 160, title(0), song=song(0), look=k.LEVEL_MID, unlocked=True, unlocks=['w3-2'])
    w.node('w3-2', 176, 160, title(1), song=song(1), look=k.SECRET, unlocks=['w3-3'], secret=['palacio'])
    w.node('w3-3', 248, 160, title(2), song=song(2), unlocks=['w3-4'])
    w.node('w3-4', 248, 56, title(3), song=song(3), look=k.LEVEL_MID, unlocks=['castillo'])
    w.node('castillo', 312, 56, 'Castle 3', song=song(4), look=k.smw_castle(3), danmaku='metronome')
    w.node('palacio', 176, 120, 'Blue Switch', song=song(2), look=k.switch('blue'))
    w.path('inicio', 'w3-1')
    w.path('w3-1', 'w3-2')
    w.path('w3-2', 'w3-3')
    w.path('w3-3', 'w3-4')  # escalera del risco
    w.path('w3-4', 'castillo')
    w.path('w3-2', 'palacio')
    by_id = {n['id']: n for n in w.nodes}
    by_id['castillo']['unlocks'] = exits(w, 3, 'castillo', (360, 56), (360, 160), pipe_path=('w3-3', None))

    w.put('smw_snow', 'moon_crescent', 28, 18)
    for name, x, y in (('sparkle_gold', 96, 40), ('sparkle_cyan', 390, 30), ('twinkle_big', 70, 76), ('twinkle_gold', 112, 14),
                       ('twinkle_small', 396, 96), ('sparkle_cyan', 24, 200), ('twinkle_big', 380, 206), ('twinkle_gold', 300, 206)):
        w.put('smw_snow', name, x, y)
    w.block_graph()
    for name, x, y in (('hill_eyes_big', 300, 112), ('hill_eyes_small', 168, 30), ('spike_tall', 210, 30), ('spike_small', 228, 38)):
        w.place('smw_snow', name, x, y, overlap=False)
    w.fill([('smw_snow', 'tree_round'), ('smw_snow', 'ice_mound'), ('smw_snow', 'tree_round'), ('smw_snow', 'bush_tall')], 18, seed=3)
    w.fill([('smw_snow', 'bush_small'), ('smw_snow', 'pebbles'), ('smw_snow', 'rock_small')], 13, seed=4, overlap=False, chance=0.5)
    return w, MM_MUSIC + '2B.ogg'


# ------------------------------------------------------------------------------------------ mundo 4: desierto
def world4():
    """Desierto de SMW: una isla de arena con colinas con ojos, un oasis y una mesa elevada con el castillo."""
    w = k.World('world4', 416, 224, 'desert', 'World 4', 'overworld/world4', 'overworld/backgrounds/world1_sea')
    w.layer(w.land(w.rect(12, 16, 404, 196, 12)), 14, seed=1)
    w.layer(w.land(w.rect(216, 24, 396, 84, 10)), 14, seed=2)

    w.node('inicio', 40, 168, 'Start', kind='empty', look=k.START, unlocked=True)
    w.node('w4-1', 112, 168, title(1), song=song(1), unlocked=True, unlocks=['w4-2'])
    w.node('w4-2', 112, 112, title(2), song=song(2), look=k.SECRET, unlocks=['w4-3'], secret=['oasis'])
    w.node('w4-3', 200, 112, title(3), song=song(3), look=k.LEVEL_MID, unlocks=['w4-4'])
    w.node('w4-4', 296, 120, title(4), song=song(4), unlocks=['w4-5'])
    w.node('w4-5', 296, 48, title(0), song=song(0), look=k.LEVEL_MID, unlocks=['castillo'])
    w.node('castillo', 352, 48, 'Castle 4', song=song(1), look=k.smw_castle(4), danmaku='turntable')
    w.node('oasis', 48, 72, 'Desert Ruins', song=song(3), look=k.DIRT)
    w.path('inicio', 'w4-1')
    w.path('w4-1', 'w4-2')
    w.path('w4-2', 'w4-3')
    w.path('w4-3', 'w4-4', [[296, 112]])
    w.path('w4-4', 'w4-5')  # escalera de la mesa
    w.path('w4-5', 'castillo')
    w.path('w4-2', 'oasis', [[48, 112]])
    by_id = {n['id']: n for n in w.nodes}
    by_id['castillo']['unlocks'] = exits(w, 4, 'castillo', (384, 48), (368, 168), pipe_path=('w4-4', [[368, 120]]))

    w.block_graph()
    for atlas, name, x, y in (('smw_desert', 'hill_eyes_big', 36, 22), ('smw_desert', 'hill_eyes_big', 140, 36), ('smw_desert', 'pond_round', 216, 150),
                              ('smw_desert', 'hill_eyes_small', 176, 150), ('smw_desert', 'rock_mound', 252, 168), ('smw_desert', 'rock_wedge', 330, 92)):
        w.place(atlas, name, x, y, overlap=False)
    w.fill([('smw_desert', 'rock_small'), ('smw_desert', 'pebbles'), ('smw_desert', 'stone_post'), ('smw_desert', 'bush_small'),
            ('smw_desert', 'rock_wedge')], 15, seed=5, overlap=False, chance=0.55)
    return w, MM_MUSIC + '1.ogg'


# ------------------------------------------------------------------------------------------ mundo 5: subterraneo
def world5():
    """Subterraneo (mundo 6 de Mario's Madness): islas de roca de cueva sobre el vacio, puentes entre ellas y tuberias
    verdes que suben desde abajo."""
    bg = k.flat_bg((8, 8, 16), 'cave_dark', specks=[(24, 24, 40), (40, 40, 64)])
    w = k.World('world5', 416, 224, 'cave', 'World 5', 'overworld/world5', bg, bg_fps=0)
    w.layer(w.land(w.rect(12, 128, 160, 182, 8)), 16, seed=1)
    w.layer(w.land(w.rect(184, 84, 300, 140, 8)), 16, seed=2)
    w.layer(w.land(w.rect(312, 24, 404, 112, 8)), 16, seed=3)
    w.layer(w.land(w.rect(24, 24, 144, 76, 8)), 16, seed=4)

    w.node('inicio', 40, 160, 'Start', kind='empty', look=k.START, unlocked=True)
    w.node('w5-1', 112, 160, title(2), song=song(2), unlocked=True, unlocks=['w5-2'])
    w.node('w5-2', 216, 112, title(3), song=song(3), look=k.LEVEL_MID, unlocks=['w5-3'])
    w.node('w5-3', 272, 112, title(4), song=song(4), look=k.SECRET, unlocks=['w5-4'], secret=['cueva'])
    w.node('w5-4', 336, 88, title(0), song=song(0), unlocks=['castillo'])
    w.node('castillo', 376, 88, 'Castle 5', song=song(1), look=k.smw_castle(5, 'r'), danmaku='crystal')
    w.node('cueva', 80, 48, 'Hidden Cave', song=song(2), look=k.CLASSIC_CASTLE)
    w.path('inicio', 'w5-1')
    w.path('w5-1', 'w5-2', [[168, 160], [168, 112]])        # puente sobre el vacio
    w.path('w5-2', 'w5-3')
    w.path('w5-3', 'w5-4', [[304, 112], [304, 88]])         # otro puente
    w.path('w5-4', 'castillo')
    w.path('w5-1', 'cueva', [[112, 104], [80, 104]])        # puente hacia la roca de arriba (secreta)
    by_id = {n['id']: n for n in w.nodes}
    by_id['castillo']['unlocks'] = exits(w, 5, 'castillo', (376, 48), (336, 48), pipe_path=('w5-4', None))

    w.block_graph()
    # tuberias que suben desde abajo, en los huecos entre las rocas (no por delante de ellas)
    for name, x in (('pipe_tall', 164), ('pipe_giant', 304), ('pipe_mid', 2), ('pipe_stub', 150), ('pipe_mid', 392), ('pipe_tall', 240),
                    ('pipe_stub', 60)):
        frame = k.prop_frame('mm_pipes', name)
        y = w.H - frame.height
        area = (slice(y, w.H), slice(x, x + frame.width))
        if not w.ground[area].any() and not w.cliffs[area].any() and not w.blocked[area].any():
            w.put('mm_pipes', name, x, y)
    for name, x, y in (('spike_tall', 136, 132), ('spike_small', 20, 136), ('rock_mound', 236, 120), ('pond_round', 186, 90),
                       ('spike_tall', 388, 28), ('rock_dome', 320, 60), ('spike_small', 110, 28)):
        w.place('smw_cave', name, x, y, overlap=False, edge=2)
    w.fill([('smw_cave', 'rock_dome'), ('smw_cave', 'spike_small'), ('smw_cave', 'bush_small'), ('smw_cave', 'grass_tuft')], 10, seed=6, overlap=False, chance=0.7)
    for name, x, y in (('star_cross_gray', 170, 30), ('star_cross_big', 300, 160), ('star_cross_gold', 60, 200), ('star_cross_gray', 220, 196)):
        w.put('smw_cave', name, x, y)
    return w, MM_MUSIC + '0.ogg'


# ------------------------------------------------------------------------------------------ mundo 6: fortaleza
def world6():
    """Fortaleza (mundo 4 de Mario's Madness): un anillo de piedra con torres sobre agua oscura y un islote dentro."""
    bg = k.recolor_sea([(8, 16, 56), (16, 32, 96), (32, 56, 128), (72, 96, 168), (200, 208, 232)], 'fortress_sea')
    w = k.World('world6', 416, 224, 'fortress', 'World 6', 'overworld/world6', bg)
    outer = w.land(w.rect(24, 16, 392, 196, 22))
    inner = w.land(w.rect(112, 66, 304, 140, 14))
    w.layer(outer & ~inner, 18, seed=1)
    w.layer(w.land(w.rect(184, 92, 232, 120, 8)), 8, seed=2)

    w.node('inicio', 64, 176, 'Start', kind='empty', look=k.START, unlocked=True)
    w.node('w6-1', 64, 112, title(3), song=song(3), unlocked=True, unlocks=['w6-2'])
    w.node('w6-2', 64, 40, title(4), song=song(4), look=k.LEVEL_MID, unlocks=['w6-3'])
    w.node('w6-3', 208, 40, 'Haunted Hall', song=song(0), look=k.CLASSIC_CASTLE, unlocks=['w6-4'])
    w.node('w6-4', 336, 40, title(1), song=song(1), look=k.SECRET, unlocks=['w6-5'], secret=['islote'])
    w.node('w6-5', 336, 112, title(2), song=song(2), unlocks=['castillo'])
    w.node('castillo', 336, 176, 'Castle 6', song=song(3), look=k.smw_castle(6), danmaku='amp')
    w.node('islote', 208, 104, 'Red Switch', song=song(4), look=k.switch('red'))
    w.path('inicio', 'w6-1')
    w.path('w6-1', 'w6-2')
    w.path('w6-2', 'w6-3')
    w.path('w6-3', 'w6-4')
    w.path('w6-4', 'w6-5')
    w.path('w6-5', 'castillo')
    w.path('w6-3', 'islote', move='swim')  # por la escalera abajo y a nado
    by_id = {n['id']: n for n in w.nodes}
    by_id['castillo']['unlocks'] = exits(w, 6, 'castillo', (272, 176), (144, 176), pipe_path=('estrella', None))

    w.block_graph()
    # las torres con luz de Mario's Madness, en las esquinas del anillo (la copa asoma sobre el agua)
    for name, x, y in (('tower_glow_tall', 22, 40), ('tower_glow_tall', 356, 40)):
        w.put('mm_fortress', name, x, y)
    for name, x, y in (('rock_wedge_pair', 96, 150), ('pebble_pile', 176, 150), ('rock_wedge_single', 288, 24), ('rock_wedge_single', 120, 24)):
        w.place('mm_fortress', name, x, y, overlap=False)
    w.fill([('mm_fortress', 'pebble_light'), ('mm_fortress', 'pebble_dark'), ('mm_fortress', 'ground_tuft')], 17, seed=7, overlap=False, chance=0.35)
    return w, MM_MUSIC + '4.ogg'


# ------------------------------------------------------------------------------------------ mundo 7: lava
def world7():
    """Lava (mundo 5 de Mario's Madness): tierra de ceniza sobre un mar de lava, lagos de lava, torres en ruinas y, al
    final, el castillo de Bowser."""
    bg = k.recolor_sea([(120, 16, 8), (176, 32, 8), (216, 64, 16), (248, 120, 32), (248, 216, 96)], 'lava_sea')
    w = k.World('world7', 416, 224, 'ash', 'World 7', 'overworld/world7', bg)
    w.layer(w.land(w.rect(8, 64, 280, 200, 14), w.rect(192, 10, 408, 124, 14)), 14, seed=1)
    w.pool(176, 120, 34, 26, [(248, 216, 96), (200, 40, 16)])  # un lago de lava (con su orilla clara)
    w.pool(56, 120, 22, 16, [(248, 216, 96), (200, 40, 16)])

    w.node('inicio', 40, 176, 'Start', kind='empty', look=k.START, unlocked=True)
    w.node('w7-1', 112, 176, title(4), song=song(4), look=k.SECRET, unlocked=True, unlocks=['w7-2'], secret=['ruinas'])
    w.node('w7-2', 184, 176, title(0), song=song(0), unlocks=['w7-3'])
    w.node('w7-3', 240, 176, title(1), song=song(1), look=k.LEVEL_MID, unlocks=['w7-4'])
    w.node('w7-4', 240, 96, title(2), song=song(2), unlocks=['castillo'])
    w.node('castillo', 312, 96, 'Castle 7', song=song(3), look=k.smw_castle(7), danmaku='drum', unlocks=['w7-5'])
    w.node('w7-5', 312, 64, title(4), song=song(4), look=k.LEVEL_MID, unlocks=['bowser'])
    w.node('bowser', 376, 64, "Bowser's Castle", song=song(0), look=k.BOWSER, danmaku='maestro')
    w.node('ruinas', 112, 96, 'Yellow Switch', song=song(1), look=k.switch('yellow'))
    w.path('inicio', 'w7-1')
    w.path('w7-1', 'w7-2')
    w.path('w7-2', 'w7-3')
    w.path('w7-3', 'w7-4')
    w.path('w7-4', 'castillo')
    w.path('castillo', 'w7-5')
    w.path('w7-5', 'bowser')
    w.path('w7-1', 'ruinas')
    by_id = {n['id']: n for n in w.nodes}
    by_id['bowser']['unlocks'] = exits(w, 7, 'bowser', None, (376, 96), pipe_path=('castillo', None))

    w.block_graph()
    w.put('mm_castle', 'tower_gray', 204, 18)
    w.put('mm_castle', 'tower_tan', 264, 30)
    w.put('mm_castle', 'bowser_mark', 200, 136)
    w.fill([('mm_castle', 'ash_rock'), ('smw_cave', 'spike_small'), ('mm_castle', 'ash_rock'), ('smw_cave', 'rock_dome')], 14, seed=8,
           overlap=False, chance=0.55)
    return w, MM_MUSIC + '5.ogg'


WORLDS = {'world3': world3, 'world4': world4, 'world5': world5, 'world6': world6, 'world7': world7}


def main(args):
    names = [a for a in args if not a.startswith('--')] or list(WORLDS)
    preview = next((a.split('=', 1)[1] for a in args if a.startswith('--preview=')), None)
    for name in names:
        w, music = WORLDS[name]()
        if preview:
            os.makedirs(preview, exist_ok=True)
            w.preview(os.path.join(preview, name + '.png'))
        if '--dry-run' in args:
            print('%s: vista previa' % name)
            continue
        if '--force' not in args and w.edited_by_hand():
            print('%s se ha editado desde el editor o a mano: no se regenera (usa --force)' % name)
            continue
        w.write(music)


if __name__ == '__main__':
    main(sys.argv[1:])
