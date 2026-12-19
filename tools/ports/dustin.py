"""Importa canciones de Friday Night Dustin' (mod de Codename Engine, carpeta dustin) y las piezas comunes del mod.

Uso:  python tools/ports/dustin.py [carpeta mods/dustin del mod] [--only=thermal-shock,cornered] [--screen-scale 1.5]
      (por defecto <MODS>/friday-night-dustin (antes dustin)/mods/dustin)
Necesita Pillow y el ffmpeg de Krita (tools/ports/codename.py). Es idempotente.

Hoy: Thermal Shock, Cornered, Perseverance, Broken Reality, Bonetravaganza, Kinemorto, Avulsion, You Are, The Uprising y
Heatwave (charts/hard.json, NO las variantes "Final Hours"). La
logica va en Haxe:
  source/states/stages/DustinStage.hx          lo comun del mod (camara, zoom por personaje, HUD, eventos, shaders,
                                               letras, videos, pausa UndertalePause y game over gameOverUndertale)
  source/states/stages/objects/DustinHUD.hx    barra de vida/tiempo, textos, calificaciones y rotulo Undertale
  source/substates/DustinPauseSubState.hx      la pausa
  source/states/stages/ThermalShockStage.hx    escenario "core"
  source/states/stages/CorneredStage.hx        escenario "waterfall"
  source/states/stages/PerseveranceStage.hx    escenario "ruins_exit" (Gaster Blaster, seccion pixel)
  source/states/stages/BrokenRealityStage.hx   escenario "hall" (ataques con barra, flechas que cambian de sentido)
  source/states/stages/BonetravaganzaStage.hx  escenario "bone_stage" (la tele que ensena otra camara, guitarra)
  source/states/stages/KinemortoStage.hx       escenario "snowdin_river" (notas robadas, huesos, alma azul, Sans)
  source/states/stages/AvulsionStage.hx        escenario "lab" (Papyrus cantando en su camara, vida que baja)
  source/states/stages/YouAreStage.hx          escenario "youare" (un fondo por tramo cargado poco antes, reflejo, estelas)
  source/states/stages/UprisingStage.hx        escenario "surface" (fondo con calor, fantasmas con agua, sombras)
  source/states/stages/HeatwaveStage.hx        escenario "hotland" (Mettaton, la batalla de Undertale con el alma)
Una cancion nueva: anadir una entrada a SONGS (con su funcion de escenario) y lo que necesite de comun a COMMON_*
(shaders, pieles de barra y de notas...).

Lo que escribe:
  Comun (images/dustin/, sounds/dustin/, shaders/dustin-*.frag, assets/fonts/dustin-*.ttf):
    images/dustin/ui/healthbar_<piel>(+fill), timebar_<piel>, timebar_fill_<piel>  pieles de las barras
    images/dustin/ratings                                                          calificaciones (sick, good...)
    images/dustin/notes/<piel>, notes/types/NOTE_undyne                            flechas
    images/dustin/gameover/                                                       corazon, corazon roto, "GAME OVER"
    images/dustin/pause/<nombre>                                                  dibujos de la pausa
    sounds/dustin/  (letra a letra, menu, rotura del corazon, voces "talk/")
  Por cancion:
    data/<cancion>/<cancion>-hard.json   chart (Codename -> psych_v1; eventos como "CNE <nombre>" [params JSON])
    data/<cancion>/extra-singers.json     strumlines ocultas que cantan (ExtraSingers.hx): "line2", "line3"...
    data/<cancion>/dustin.json            configuracion que lee DustinStage (rotulo, color, pieles, zoom por linea,
                                          puntos de camara, pausa, game over, eventos usados, texturas reducidas...)
    characters/<cancion>-*.json + images/characters/<cancion>/   personajes (reducidos si se puede)
    stages/<escenario>.json + images/<cancion>/                 escenario
    songs/<cancion>/ (Inst, Voices-Player, Voices-Opponent), music/<cancion>/gameover, sounds/<cancion>/gameover-retry
    assets/videos/<cancion>/
  Semana: weeks/fp_dustin.json (solo Freeplay). Anade escenarios y personajes a stageList/characterList. No toca
  weekList.txt (la semana la registra quien compila).

Texturas (regla del usuario, 17/11/2026): cada atlas se reduce como mucho hasta la resolucion a la que se ve (escala
del sprite x zoom maximo de la camara mientras se ve; texture_fit.py). Los zooms maximos van comentados en SONGS.
"""
import json
import os
import re
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import codename as cn  # noqa: E402
import atlas_tools as at  # noqa: E402
import texture_fit as tf  # noqa: E402
from PIL import Image  # noqa: E402
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)

Image.MAX_IMAGE_PIXELS = None

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS_DIR = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')
FONTS = os.path.join(ROOT, 'assets', 'fonts')
VIDEOS = os.path.join(ROOT, 'assets', 'videos')

args = sys.argv[1:]
SCREEN_SCALE = 1.0
if '--screen-scale' in args:
    i = args.index('--screen-scale')
    SCREEN_SCALE = float(args[i + 1])
    del args[i:i + 2]
ONLY = None
for a in list(args):
    if a.startswith('--only='):
        ONLY = [s.strip() for s in a[len('--only='):].split(',') if s.strip()]
        args.remove(a)
SRC = args[0] if args else mod_dir('dustin') + '/mods/dustin'

copied = []
report = []


def src(*parts):
    return os.path.join(SRC, *parts)


def dst(rel):
    return rel if os.path.isabs(rel) else os.path.join(SHARED, *rel.split('/'))


def copy(source, rel):
    path = dst(rel)
    cn.copy_file(source, path)
    copied.append(path)
    return path


def write_json(rel, value):
    path = dst(rel)
    cn.write_json(path, value)
    copied.append(path)


# ------------------------------------------------------------------ comun del mod
#: Pieles de barra de vida/tiempo (atributo healthBarSkin/timeBarSkin del escenario; "snowdin" si no tiene).
COMMON_BAR_SKINS = ['snowdin', 'waterfall', 'br', 'br_monotone', 'psychopath', 'avulsion', 'uprising', 'heatwave']
#: Pieles de flechas (noteSkin del escenario; "default" si no tiene). Las "_pixel" son de 17x17 (Change Strum Skin).
COMMON_NOTE_SKINS = ['default', 'cornered', 'br', 'notes_psychopath', 'guitar', 'avulsion', 'youare', 'uprising', 'heatwave']
COMMON_PIXEL_NOTE_SKINS = ['default_pixel']
COMMON_NOTE_TYPES = ['NOTE_undyne']
#: Shaders que usa la base (eventos y game over) y los de las canciones de aqui. Se copian como dustin-<nombre>.frag
#: con arreglos para el GLSL de Psych (fix_shader y SHADER_FIXES).
COMMON_SHADERS = ['bloom', 'saturation', 'coloredVignette', 'iconshader', 'glitching',
                  'warp', 'heatwave', 'impact_frames', 'tapenoise', 'waterDistortion', 'blue',
                  # Perseverance
                  'blackwhite', 'static', 'pixel', 'bloom_new', 'fog', 'gradient', 'chromaticWarp', 'glitching2', 'snow',
                  # Broken Reality
                  'forceColor', 'vig', 'light_preprocess', 'dust',
                  # Kinemorto
                  'radial',
                  # Avulsion
                  'lab_dust', 'static2', 'DropShadow', 'avulsion_dark', 'coloredVignette_clip',
                  # The Uprising
                  'darkenbutlights', 'shadowProcess',
                  # Heatwave
                  'coresparks', 'firething', 'roaring_flame', 'wi', 'heatlight']
#: Arreglos de un shader concreto (el GLSL de escritorio de Psych no convierte int en float por su cuenta).
SHADER_FIXES = {
    'snow': [('((LAYERS-i)*.2)', '(float(LAYERS-i)*.2)'), ('flixelColor.a == 0 &&', 'flixelColor.a == 0.0 &&')],
    'dust': [('((LAYERS-i)*.2)', '(float(LAYERS-i)*.2)'), ('flixelColor.a == 0 &&', 'flixelColor.a == 0.0 &&')],
    'fog': [('col.a == 0 &&', 'col.a == 0.0 &&'), ('applyY+FEATHER', 'applyY+float(FEATHER)'),
            ('(dist / FEATHER)', '(dist / float(FEATHER))'),
            # optimizacion sin cambio visible: fuera de la franja de la niebla no se calcula el ruido (12 octavas en Kinemorto)
            ('    vec2 motion = vec2(fractal_brownian_motion(',
             '    if (worldCoord.y > applyY + float(FEATHER) || worldCoord.y < applyY - applyRange) { gl_FragColor = col; return; }\n'
             '    vec2 motion = vec2(fractal_brownian_motion(')],
    'gradient': [('gradientCol*2,', 'gradientCol*2.0,')],
    'radial': [('if (blur <= 0) {', 'if (blur <= 0.0) {')],
    'lab_dust': [('((LAYERS-i)*.2)', '(float(LAYERS-i)*.2)'), ('flixelColor.a == 0 &&', 'flixelColor.a == 0.0 &&'),
                 ('melt = 0;', 'melt = 0.0;'),
                 # optimizacion sin cambio visible: con BRIGHT 0 o por debajo de dustFade (melt 0) el polvo no suma nada y
                 # lo unico que tocaria (el alfa de los pixeles transparentes, en negro) cae sobre el fondo negro
                 ('    vec2 st = worldCoord.xy / res.xy;',
                  '    if (BRIGHT <= 0.0 || worldCoord.y > dustFade) { gl_FragColor = flixel_texture2D(bitmap, openfl_TextureCoordv.xy); return; }\n'
                  '    vec2 st = worldCoord.xy / res.xy;')],
    # el alfa del sprite (y su colorTransform) cuentan: en el mod el charColor que lo imitaba no llegaba a ponerse
    # (error de su script); las sombras de Sans y BF se desvanecen con ellos
    'DropShadow': [('  vec4 col = texture2D(bitmap, openfl_TextureCoordv);\n\n  col.rgba += charColor.rgba;',
                    '  vec4 col = flixel_texture2D(bitmap, openfl_TextureCoordv);\n\n  col.rgba += charColor.rgba;')],
    # GLSL 1.20: comparar un int con un float y dividir int entre float no compilan
    # UprisingStage: applyFlixelEffects es de la cabecera de Codename; boldPasses = las pasadas que daba skewWidth en la
    # textura original (aqui las texturas van reducidas y skewWidth llega en sus pixeles)
    'shadowProcess': [('for (int pass = 0; pass < num; pass++) {', 'for (int pass = 0; pass < int(num); pass++) {'),
                      ('float v = pass / num;', 'float v = float(pass) / num;'),
                      ('float num = floor((skewWidth / 8.0) + 0.5);', 'float num = boldPasses;'),
                      ('uniform bool boldSkewWidth;', 'uniform bool boldSkewWidth;\nuniform float boldPasses;\n\n'
                       'vec4 applyFlixelEffects(vec4 color) {\n'
                       '\tif (!hasTransform) return color;\n'
                       '\tif (color.a == 0.0) return vec4(0.0);\n'
                       '\tif (!hasColorTransform) return color * openfl_Alphav;\n'
                       '\tcolor = vec4(color.rgb / color.a, color.a);\n'
                       '\tcolor = clamp(openfl_ColorOffsetv + color * openfl_ColorMultiplierv, 0.0, 1.0);\n'
                       '\tif (color.a > 0.0) return vec4(color.rgb * color.a * openfl_Alphav, color.a * openfl_Alphav);\n'
                       '\treturn vec4(0.0);\n'
                       '}')],
    # noise1 es la funcion de ruido de GLSL (obsoleta): todos los drivers corrientes devuelven 0; asi queda igual en todos
    'firething': [('return vec2(noise1(FUCK.x), noise1(FUCK.y));', 'return vec2(0.0);'),
                  ('return (noise1(FUCK.x) * noise1(FUCK.y)) / 2;', 'return 0.0;'),
                  ('vec4(col, float(col))', 'vec4(col, col.r)')],
    'wi': [('(fullglitch * 130)', '(fullglitch * 130.0)'), ('(glitchModifier*2)', '(glitchModifier*2.0)')],
    'heatlight': [('float(flixel_texture2D(bitmap, uv).rgb)', 'flixel_texture2D(bitmap, uv).r'),
                  ('cos(time+.32/2)', 'cos(time+.32/2.0)'), ('sin(time/2)', 'sin(time/2.0)')],
    'light_preprocess': [('((1.0-bright)/20)', '((1.0-bright)/20.0)'), ('cos(time+.32/2)', 'cos(time+.32/2.0)'),
                         ('sin(time/2)', 'sin(time/2.0)'), ('col *= 1;', 'col *= 1.0;')],
}
#: Sonidos de Undertale (sounds/undertale/ del mod -> sounds/dustin/undertale/): ataques de Broken Reality.
COMMON_UNDERTALE_SOUNDS = ['snd_b', 'snd_laz', 'snd_laz_c', 'snd_noise', 'snd_damage_c', 'snd_break2', 'snd_spearrise',
                           'snd_hurt1',
                           # la batalla de Heatwave
                           'snd_heartshot', 'snd_mtt_prebomb', 'snd_bomb', 'mus_sfx_segapower', 'mus_sfx_rainbowbeam_1']
#: Fuentes nuevas (las de la tienda de Gaster, 8bit-jve y DTM-Mono, ya estan con su nombre).
COMMON_FONTS = {'fallen-down.ttf': 'dustin-fallen-down.ttf', 'japan.ttf': 'dustin-japan.ttf',
                'papyrus.ttf': 'dustin-papyrus.ttf', 'pixel-comic.ttf': 'dustin-pixel-comic.ttf',
                'comic.ttf': 'dustin-comic.ttf', '8bit-jve.ttf': '8bit-jve.ttf', 'DTM-Mono.ttf': 'DTM-Mono.ttf'}


def fix_shader(text):
    """Arreglos para el GLSL 1.20 de Psych: las funciones de camara de Codename (getCamPos/textureCam: aqui la textura
    del filtro ya es la camara), divisiones float/int y comparaciones con enteros."""
    helpers = []
    if 'getCamPos' in text and 'vec2 getCamPos' not in text:
        helpers.append('vec2 getCamPos(vec2 uv) { return uv; }')
    if 'textureCam' in text and 'vec4 textureCam' not in text:
        helpers.append('vec4 textureCam(sampler2D tex, vec2 uv) { return flixel_texture2D(tex, uv); }')
    if helpers:
        text = text.replace('#pragma header', '#pragma header\n' + '\n'.join(helpers), 1)
    text = text.replace('1.0 / quality', '1.0 / float(quality)').replace('(i / quality)', '(i / float(quality))')
    text = text.replace('threshold == -1)', 'threshold == -1.0)')
    text = text.replace('float(col.rgb)', 'col.r')
    text = text.replace('uvCentered.y *= -1;', 'uvCentered.y *= -1.0;')
    text = text.replace('meltiness = 0;', 'meltiness = 0.0;')
    return text


def port_common():
    ui = src('images', 'game', 'ui')
    for skin in COMMON_BAR_SKINS:
        for kind in ('healthbar_', 'healthbar_fill_', 'timebar_', 'timebar_fill_'):
            p = os.path.join(ui, kind + skin + '.png')
            if os.path.exists(p):
                copy(p, 'images/dustin/ui/%s%s.png' % (kind, skin))
    copy(src('images', 'game', 'ratings.png'), 'images/dustin/ratings.png')
    cn.copy_xml(src('images', 'game', 'ratings.xml'), dst('images/dustin/ratings.xml'), 'ratings.png')
    copied.append(dst('images/dustin/ratings.xml'))
    for skin in COMMON_NOTE_SKINS:
        copy(src('images', 'game', 'notes', skin + '.png'), 'images/dustin/notes/%s.png' % skin)
        cn.copy_xml(src('images', 'game', 'notes', skin + '.xml'), dst('images/dustin/notes/%s.xml' % skin), skin + '.png')
        copied.append(dst('images/dustin/notes/%s.xml' % skin))
    for skin in COMMON_PIXEL_NOTE_SKINS:
        copy(src('images', 'game', 'notes', skin + '.png'), 'images/dustin/notes/%s.png' % skin)
        ends = src('images', 'game', 'notes', skin + '_ENDs.png')
        if os.path.exists(ends):
            copy(ends, 'images/dustin/notes/%s_ENDs.png' % skin)
    for kind in COMMON_NOTE_TYPES:
        copy(src('images', 'game', 'notes', 'types', kind + '.png'), 'images/dustin/notes/types/%s.png' % kind)
        cn.copy_xml(src('images', 'game', 'notes', 'types', kind + '.xml'), dst('images/dustin/notes/types/%s.xml' % kind), kind + '.png')
        copied.append(dst('images/dustin/notes/types/%s.xml' % kind))
    for name in ('gay_over', 'heart', 'heart_broken', 'monster_heart', 'monster_heart_broken'):
        copy(src('images', 'game', 'gameover', name + '.png'), 'images/dustin/gameover/%s.png' % name)
    # dibujos de la pausa (pequenos: se copian todos para las canciones que vengan)
    pause_dir = src('images', 'game', 'ui', 'pause', 'characterIcons')
    for f in sorted(os.listdir(pause_dir)):
        if f.lower().endswith('.png'):
            copy(os.path.join(pause_dir, f), 'images/dustin/pause/%s' % f.lower())
    # sonidos
    # umano: el game over de Kinemorto, 1 de cada 10 veces (gameOverUndertale.hx)
    for name, out in (('default_text', 'default_text'), ('startBreak', 'start_break'), ('endBreak', 'end_break'),
                      ('umano', 'umano')):
        convert_sound(src('sounds', name + '.ogg'), 'sounds/dustin/%s.ogg' % out)
    for name in ('scroll', 'select'):
        convert_sound(src('sounds', 'menu', name + '.ogg'), 'sounds/dustin/menu_%s.ogg' % name)
    talk = src('sounds', 'talk')
    for f in sorted(os.listdir(talk)):
        if f.endswith('.ogg'):
            convert_sound(os.path.join(talk, f), 'sounds/dustin/talk/%s' % f.replace('_talk', ''))
    for name in COMMON_SHADERS:
        text = fix_shader(open(src('shaders', name + '.frag'), encoding='utf-8-sig').read())
        for old, new in SHADER_FIXES.get(name, []):
            if old not in text:
                raise SystemExit('shader %s: no se encuentra "%s" (ha cambiado el mod?)' % (name, old))
            text = text.replace(old, new)
        path = dst('shaders/dustin-%s.frag' % name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(text)
        copied.append(path)
    # barra de ataque de Undertale y circulo de "mantener para saltar" (Broken Reality)
    und = src('images', 'game', 'undertale')
    copy(os.path.join(und, 'spr_target.png'), 'images/dustin/undertale/spr_target.png')
    copy(os.path.join(und, 'spr_targetchoice.png'), 'images/dustin/undertale/spr_targetchoice.png')
    cn.copy_xml(os.path.join(und, 'spr_targetchoice.xml'), dst('images/dustin/undertale/spr_targetchoice.xml'), 'spr_targetchoice.png')
    copied.append(dst('images/dustin/undertale/spr_targetchoice.xml'))
    copy(src('images', 'menus', 'holdCircle.png'), 'images/dustin/hold_circle.png')
    cn.copy_xml(src('images', 'menus', 'holdCircle.xml'), dst('images/dustin/hold_circle.xml'), 'hold_circle.png')
    copied.append(dst('images/dustin/hold_circle.xml'))
    # cuenta atras del mod (songs/ui_countdown.hx: game/ui/3, 2, 1, go y sus sonidos; Bonetravaganza la saca a mitad)
    for name in ('3', '2', '1', 'go'):
        copy(src('images', 'game', 'ui', name + '.png'), 'images/dustin/countdown/%s.png' % name)
    for name in ('intro3', 'intro2', 'intro1', 'introGo'):
        convert_sound(src('sounds', name + '.ogg'), 'sounds/dustin/%s.ogg' % name)
    for name in COMMON_UNDERTALE_SOUNDS:
        convert_sound(src('sounds', 'undertale', name + '.ogg'), 'sounds/dustin/undertale/%s.ogg' % name)
    for name, out in COMMON_FONTS.items():
        path = os.path.join(FONTS, out)
        if not os.path.exists(path):
            cn.copy_file(src('fonts', name), path)
        copied.append(path)


def convert_sound(source, rel):
    if os.path.exists(dst(rel)) and not cn.is_real_ogg_vorbis(source):
        # ya convertido: ffmpeg pone un numero de serie al azar en cada OGG, y convertirlo otra vez cambiaria el archivo
        # (y el commit) sin cambiar el sonido
        copied.append(dst(rel))
        return
    how = cn.convert_audio(source, dst(rel))
    copied.append(dst(rel))
    if how != 'copiado':
        report.append('%s: %s a OGG Vorbis' % (rel, how))


# ------------------------------------------------------------------ chart
def load_chart(song_dir, difficulty='hard'):
    """codename.load_chart sin fallar con un events.json que tiene "events": null (Thermal Shock)."""
    chart = cn.read_json(os.path.join(song_dir, 'charts', difficulty + '.json'))
    events = list(chart.get('events') or [])
    events_path = os.path.join(song_dir, 'events.json')
    if os.path.exists(events_path):
        extra = cn.read_json(events_path)
        events += (extra.get('events') or []) if isinstance(extra, dict) else (extra or [])
    meta_path = os.path.join(song_dir, 'meta.json')
    meta = cn.read_json(meta_path) if os.path.exists(meta_path) else {}
    events.sort(key=lambda e: e['time'])
    return chart, events, meta


def make_event_hook(char_names, lines, lazy=False):
    """Gancho para convert_chart. "Change Character" ([strumline, personaje, ...], el evento propio del mod) pasa al de
    Psych si la strumline es bf/dad/gf (`lines` = {indice: 'bf'|'dad'|'gf'}); si es otra (una strumline oculta que
    canta), queda como "CNE Change Character" con [indice, personaje nuevo] para el escenario. Los personajes que no
    existen (los eventos basura de despues del final de Thermal Shock) se descartan. Lo demas, como Codename."""
    names = {k.lower(): v for k, v in char_names.items()}

    def hook(e):
        p = e['params']
        if e['name'] == 'Change Character' and len(p) >= 2:
            # "nombre@linea": el mismo personaje del mod en otro hueco (You Are: "player" de rival y de jugador)
            char = names.get('%s@%d' % (str(p[1]).lower(), int(p[0]))) or names.get(str(p[1]).lower())
            if char is None:
                return []
            target = lines.get(int(p[0]))
            if target is not None:
                # lazy_chars: Psych no lo precarga; LazyCharacters carga cada personaje poco antes y suelta los viejos
                return [['Bikini Change Character' if lazy else 'Change Character', target, char]]
            return [['CNE Change Character', json.dumps([int(p[0]), char]), '']]
        return None
    return hook


def port_chart(song):
    song_dir = src('songs', song['folder'])
    chart, events, meta = load_chart(song_dir)
    length = cn.probe(os.path.join(song_dir, 'song', 'Inst.ogg'))['duration'] * 1000
    # todo lo de despues del final (cambios de BPM y personajes inexistentes de Thermal Shock) fuera
    dropped = [e for e in events if e['time'] > length]
    events = [e for e in events if e['time'] <= length]
    lines = {song['player']: 'bf', song['opponent']: 'dad'}
    if song.get('gf_line') is not None:
        lines[song['gf_line']] = 'gf'
    out, extras, stats = cn.convert_chart(
        chart, events, song=song['title'], player=song['player'], opponent=song['opponent'],
        bpm=meta.get('bpm', chart.get('bpm', 120)), stage=song['stage'], player1=song['player1'],
        player2=song['player2'], gf=song.get('gf', 'gf'), note_types=song.get('note_types', {}),
        event_hook=make_event_hook(song['char_names'], lines, song.get('lazy_chars', False)), end_time=length,
        extra={'arrowSkin': 'dustin/notes/' + song['note_skin'], 'splashSkin': '', 'disableNoteRGB': True})
    name = song['name']
    write_json('data/%s/%s-hard.json' % (name, name), out)
    rename = {i: 'line%d' % i for i in extras}
    singers = cn.write_extra_singers(dst('data/%s/extra-singers.json' % name), extras, rename)
    if singers:
        copied.append(dst('data/%s/extra-singers.json' % name))
    used = sorted({e['name'] for e in events})
    stats['dropped_after_end'] = len(dropped)
    stats['singers'] = {k: len(v) for k, v in (singers or {}).items()}
    return stats, used, meta, length


# ------------------------------------------------------------------ personajes
def fix_descending_indices(root, data):
    """Rangos al reves en indices="11..0" (attack_back de bf_itsover, Broken Reality): Codename los recorre hacia atras;
    codename.parse_indices los deja vacios (y Psych tocaria la animacion entera hacia delante)."""
    wanted = {}
    for node in root.findall('anim'):
        text = node.get('indices') or ''
        if '..' not in text:
            continue
        out = []
        for part in text.split(','):
            part = part.strip()
            if '..' in part:
                a, b = (int(x) for x in part.split('..'))
                out.extend(range(a, b + 1) if a <= b else range(a, b - 1, -1))
            elif part:
                out.append(int(part))
        wanted[(node.get('name'), node.get('anim'))] = out
    for anim in data['animations']:
        indices = wanted.get((anim['anim'], anim['name']))
        if indices is not None and indices != anim['indices']:
            anim['indices'] = indices
            report.append('%s: indices de "%s" al reves (%d..%d)' % (root.get('icon'), anim['anim'], indices[0], indices[-1]))


def clean_sheet_name(path):
    base = path.replace('\\', '/').rstrip('/').split('/')
    return '_'.join(p for p in base if p not in ('..', 'characters'))[-60:].replace(' ', '_').lower()


def port_character(song, mod_name, info, stage, tmp):
    """Copia el XML del mod a una carpeta temporal con los atlas renombrados (rutas "../characters/..." y carpetas de
    atlas como bf_cornered/1, bf_cornered/2) y lo convierte con codename.convert_character."""
    out_name, slot_name, psych_player, max_zoom = info[:4]
    mod_name = info[4] if len(info) > 4 else mod_name  # "nombre@linea": otro hueco del mismo XML
    xml_path = src('data', 'characters', mod_name + '.xml')
    root = ET.parse(xml_path).getroot()
    atlas_root = src('images', 'characters')
    sheets = []
    for sheet in cn.character_sheets(root, mod_name):
        full = os.path.normpath(os.path.join(atlas_root, sheet))
        if os.path.isdir(full):  # carpeta con varios atlas (Codename los junta)
            for f in sorted(os.listdir(full)):
                if f.endswith('.xml'):
                    sheets.append(os.path.join(full, f[:-4]))
        else:
            sheets.append(full)
    atlas_dir = os.path.join(tmp, out_name)
    os.makedirs(atlas_dir, exist_ok=True)
    names = []
    # atlas_tools: solo los fotogramas de las animaciones del XML, cada uno recortado a lo que se ve (sin perdida)
    keep = [node.get('anim') for node in root.findall('anim') if node.get('anim')] if song.get('repack') else None
    for full in sheets:
        rel = os.path.relpath(full, atlas_root)
        name = clean_sheet_name(rel)
        if keep:
            info = at.repack_sparrow(full + '.png', full + '.xml', os.path.join(atlas_dir, name + '.png'),
                                     os.path.join(atlas_dir, name + '.xml'), keep=keep, compress_level=1)
            report.append('%s (%s): %s' % (out_name, mod_name, at.describe(name, info)))
        else:
            shutil.copyfile(full + '.png', os.path.join(atlas_dir, name + '.png'))
            cn.copy_xml(full + '.xml', os.path.join(atlas_dir, name + '.xml'))
        names.append(name)
    root.set('sprite', ','.join(names))
    for node in list(root):
        if node.tag in ('spritesheet', 'sheet'):
            root.remove(node)
    if root.get('icon'):
        root.set('icon', root.get('icon').replace('\\', '/').split('/')[-1])
    else:
        root.set('icon', mod_name)
    xml_tmp = os.path.join(tmp, out_name + '.xml')
    ET.ElementTree(root).write(xml_tmp, encoding='utf-8')
    # None = personaje que crea un script sin hueco del escenario (new Character(x, y, nombre)): sin escala de hueco
    slot = stage['slots'][slot_name] if slot_name is not None else dict(
        cn.DEFAULT_SLOTS['dad'], scale=[1.0, 1.0], camxoffset=0.0, camyoffset=0.0, alpha=1.0, node=None)
    scale = float(root.get('scale', 1)) * slot['scale'][0]
    factor = tf.fit_factor(scale, max_zoom, SCREEN_SCALE)
    data, conv = cn.convert_character(
        xml_tmp, atlas_dir, image_prefix='characters/%s/' % song['name'], slot=slot, psych_player=psych_player,
        icon_names=song['icons'], texture_factor=factor, out_images_dir=os.path.join(SHARED, 'images'))
    fix_descending_indices(root, data)
    write_json('characters/%s.json' % out_name, data)
    for sheet, fit in conv['texture']:
        copied.append(dst('images/characters/%s/%s.png' % (song['name'], sheet)))
        copied.append(dst('images/characters/%s/%s.xml' % (song['name'], sheet)))
        report.append('%s (%s): %s' % (out_name, mod_name, tf.describe(sheet, fit)))
    # camx/camy del XML + desplazamiento del hueco: lo que Codename guarda en cameraOffset (los scripts lo pisan)
    cam_offset = [float(root.get('camx', 0)) + slot['camxoffset'], float(root.get('camy', 0)) + slot['camyoffset']]
    return out_name, cam_offset


# ------------------------------------------------------------------ imagenes
def fit_image(source, key, display_scale, zoom, textures):
    """Imagen suelta reducida a images/<key>.png (factor en textures, que lee el escenario)."""
    f = tf.fit_factor(display_scale, zoom, SCREEN_SCALE)
    info = tf.fit_image(source, dst('images/%s.png' % key), f)
    copied.append(dst('images/%s.png' % key))
    if info['factor'] < 1:
        textures[key] = round(info['factor'], 6)
        report.append(tf.describe(key, info))


def fit_atlas(source_png, source_xml, key, display_scale, zoom, textures):
    f = tf.fit_factor(display_scale, zoom, SCREEN_SCALE)
    info = tf.fit_sparrow(source_png, source_xml, dst('images/%s.png' % key), dst('images/%s.xml' % key), f)
    copied.extend([dst('images/%s.png' % key), dst('images/%s.xml' % key)])
    if info['factor'] < 1:
        textures[key] = round(info['factor'], 6)
        report.append(tf.describe(key, info))


def copy_icon(mod_icon, new_name):
    path = src('images', 'icons', mod_icon + '.png')
    if not os.path.exists(path):
        return None
    im = Image.open(path).convert('RGBA')
    if im.size[0] > im.size[1] * 2:  # Psych: 2 cuadros
        im = im.crop((0, 0, im.size[1] * 2, im.size[1]))
    out = dst('images/icons/icon-%s.png' % new_name)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    im.save(out)
    copied.append(out)
    offsets = None
    xml = src('images', 'icons', mod_icon + '.xml')
    if os.path.exists(xml):
        r = ET.parse(xml).getroot()
        offsets = [float(r.get('offsetX', 0) or 0), float(r.get('offsetY', 0) or 0)]
    return offsets


# ------------------------------------------------------------------ escenarios
def stage_core(song, textures):
    """Thermal Shock, escenario "core" (data/stages/core.xml). Zoom maximo: 0.8 hasta el paso 950 y entre el 1224
    y el 1718 (+ los "bops"), 1.2 en la fase homicida (pasos 950-1224) y 0.45 en la plataforma (1718-final)."""
    img = lambda *p: src('images', 'stages', 'core', *p)  # noqa: E731
    for layer in ('back', 'core', 'lights', 'tube', 'floor'):  # solo fuera de la fase homicida: 0.85
        fit_image(img(layer + '.png'), 'thermal-shock/core/' + layer, 1, 0.85, textures)
    fit_image(img('bg.png'), 'thermal-shock/core/bg', 1, 1.25, textures)
    fit_atlas(img('bg_spark.png'), img('bg_spark.xml'), 'thermal-shock/core/bg_spark', 1, 1.25, textures)
    fit_image(img('impact.png'), 'thermal-shock/core/impact', 2.3, 0.5, textures)
    fit_atlas(img('rotate.png'), img('rotate.xml'), 'thermal-shock/core/rotate', 0.7, 1.05, textures)
    for name in ('fondo', 'pilares'):
        fit_atlas(img('tense', name + '.png'), img('tense', name + '.xml'), 'thermal-shock/core/' + name, 2.3, 0.5, textures)
    for name in ('platform', 'light'):
        fit_image(img('tense', name + '.png'), 'thermal-shock/core/' + name, 2.3, 0.5, textures)


def stage_waterfall(song, textures):
    """Cornered, escenario "waterfall": todo se ve a escala >= 1 con zoom hasta 1.15: solo se copia (los atlas
    recortan lo que no usan). El bf_cornered.png que el mod dejo en la carpeta del escenario no se usa: fuera."""
    img = lambda *p: src('images', 'stages', 'waterfall', *p)  # noqa: E731
    for name in ('rest_of_the_bg_2', 'rest_of_the_bg_2_END', 'rest_of_the_bg_1', 'walls_part_1', 'walls_part_2',
                 'Bridge_part', 'cracks', 'BlueBones', 'glow_shards_purple', 'ilumination_end',
                 'undyneimpact1', 'undyneimpact2', 'undyneimpact3', 'impact1', 'impact2', 'impact3'):
        fit_image(img(name + '.png'), 'cornered/waterfall/' + name.lower(), 1, 1.15, textures)
    fit_atlas(img('attackbutton.png'), img('attackbutton.xml'), 'cornered/waterfall/attackbutton', 1.2, 1.15, textures)
    copy(src('images', 'particle_cornered.png'), 'images/cornered/waterfall/particle.png')
    # boneHealth.hx: el hueso sobre la barra de vida de la fase de Undyne la Inmortal (62x1577, a escala 1: solo se copia)
    copy(src('images', 'game', 'mechanics', 'bone_assets.png'), 'images/cornered/waterfall/bone_assets.png')
    cn.copy_xml(src('images', 'game', 'mechanics', 'bone_assets.xml'), dst('images/cornered/waterfall/bone_assets.xml'),
                'bone_assets.png')
    copied.append(dst('images/cornered/waterfall/bone_assets.xml'))


def stage_ruins_exit(song, textures):
    """Perseverance, escenario "ruins_exit": capas del bosque a escala 1 (el BG4 a 0.82) con zoom hasta 1.0 (paso 1168 y
    los "Add Camera Zoom"), el Gaster Blaster a 1.2 y los impactos a pantalla completa: nada se ve por debajo de su
    resolucion, solo se copia (los atlas recortan lo que no usan). PILLARS es pixel art (x7, sin suavizado)."""
    img = lambda *p: src('images', 'stages', 'ruins_exit', *p)  # noqa: E731
    for name in ('background_back', 'background_front', 'middleground', 'foreground'):
        fit_image(img('forest', name + '.png'), 'perseverance/ruins_exit/' + name, 1, 1.05, textures)
    copy(img('pixel', 'pillars.png'), 'images/perseverance/ruins_exit/pillars.png')
    fit_atlas(img('mechanics', 'gasterblaster.png'), img('mechanics', 'gasterblaster.xml'), 'perseverance/ruins_exit/gasterblaster',
              1.2, 1.05, textures)
    fit_atlas(img('mechanics', 'space_press.png'), img('mechanics', 'space_press.xml'), 'perseverance/ruins_exit/space_press',
              1, 1, textures)  # zoomFactor 0: siempre a escala 1 en pantalla
    for name in ('blasterimpact1', 'blasterimpact2'):
        fit_image(img('mechanics', name + '.png'), 'perseverance/ruins_exit/' + name, 1, 1.05, textures)


def stage_hall(song, textures):
    """Broken Reality, escenario "hall". El suelo y la luz (7111x4000, 113 MB de grafica cada uno) van a escala 1 con
    scrollFactor 1: se ven a la escala del zoom de camGame. Ese zoom llega como mucho a ~0.82 (revision del 16/12/2026):
      - base: 0.455-0.525; las lineas de zoom de los eventos llegan a 0.68 (pasos de 342,7 a 367,5 s);
      - "Add Camera Zoom" (+0.2 una vez a 40,7 s con base 0.46; +0.05 las demas) y los bops de Camera Modulo Change (+0.015 x
        fuerza <= 1.4);
      - los ataques (attackFrame 13): camGame.zoom += 0.35 con la camara ya en 0.40-0.43 (stealCamera: 0.575 x 0.7) = ~0.8;
      - cineHit: +0.12 sobre ~0.5.
    Se redondea a 0.85 (con margen): 6044x3400, 82 MB cada una, y a ese zoom se ve a 1:1. Con la pantalla a 1280x720 (los
    filtros de camGame ya renderizan a esa resolucion). Las demas imagenes, a escala 1: solo se copian. Las imagenes "cine"
    son de pantalla completa (zoomFactor 0). BrokenRealityStage las compensa con `textures` (DustinStage.stageSprite)."""
    img = lambda *p: src('images', 'stages', 'hall', *p)  # noqa: E731
    for name, zoom in (('back', 1.0), ('ground', HALL_MAX_ZOOM), ('light', HALL_MAX_ZOOM), ('fg_split', 1.0)):
        fit_image(img(name + '.png'), 'broken-reality/hall/' + name.lower(), 1, zoom, textures)
    for name in ('pico', 'gf', 'sans', 'paps', 'Undyne', 'mettaton', 'dt_extractor', 'flowey'):
        fit_image(img('cine', name + '.png'), 'broken-reality/hall/cine_' + name.lower(), 1, 1.0, textures)


def stage_bone_stage(song, textures):
    """Bonetravaganza, escenario "bone_stage" (data/stages/bone_stage.xml): todo a escala 1. No se reduce nada: la tele
    (stage_closeup.hx) vuelve a dibujar camGame con zoom 1-1.1 por el tamano de la tele en pantalla (zoom de camGame /
    0.45), asi que todo se ve a 1:1 o mas grande. Los atlas recortan lo que no usan. El corazon (1024x1024 a escala 0.1,
    tambien en la tele) se ve como mucho a ~200 px: zoom 2."""
    img = lambda *p: src('images', 'stages', 'bonetravaganza', *p)  # noqa: E731
    for name in ('room', 'lights'):
        fit_image(img(name + '.png'), 'bonetravaganza/bone_stage/' + name, 1, 1.0, textures)
    for name in ('tenna', 'guitar_background', 'guitar_foreground', 'ghosts', 'bg_char'):
        fit_atlas(img(name + '.png'), img(name + '.xml'), 'bonetravaganza/bone_stage/' + name, 1, 1.0, textures)
    fit_image(src('images', 'game', 'monster_heart.png'), 'bonetravaganza/bone_stage/monster_heart', 0.1, 2.0, textures)


def stage_snowdin_river(song, textures):
    """Kinemorto, escenario "snowdin_river": fondos de 1920x1080 a escala 1.5-1.7 (ya se ven mas grandes que su
    resolucion): solo se copian. La cabeza de Papyrus (Sans/paps_head) a escala 1. La explosion de Papyrus
    (papyrusBLOWINGup, zoomFactor 0: siempre a 0.68 en pantalla) se reduce a eso. Los huesos que tapan las flechas
    (strum_covering_bones, dos atlas: "bone" y "evil") van en camHUD a escala 1: se copian."""
    img = lambda *p: src('images', 'stages', 'snowdin_river', *p)  # noqa: E731
    out = 'kinemorto/snowdin_river/'
    fit_image(img('back.png'), out + 'back', 1.5, 1.0, textures)
    for folder in ('Papyrus', 'Sans'):
        for name in ('cliff', 'front', 'trees', 'smoke'):
            if os.path.exists(img(folder, name + '.png')):
                fit_image(img(folder, name + '.png'), out + '%s_%s' % (folder.lower(), name), 1.5, 1.0, textures)
    fit_atlas(img('Sans', 'paps_head.png'), img('Sans', 'paps_head.xml'), out + 'paps_head', 1, 1.0, textures)
    cut = lambda *p: src('images', 'game', 'cutscenes', 'kinemorto', *p)  # noqa: E731
    fit_atlas(cut('papyrusBLOWINGup.png'), cut('papyrusBLOWINGup.xml'), out + 'papyrus_blowing_up', 0.68, 1.0, textures)
    copy(cut('fogBG.png'), 'images/' + out + 'fog_bg.png')
    bones = src('images', 'game', 'mechanics', 'strum_covering_bones')
    for name in ('1', '2'):
        fit_atlas(os.path.join(bones, name + '.png'), os.path.join(bones, name + '.xml'), out + 'strum_covering_bones' + name, 1, 1.0, textures)
    copy(src('images', 'game', 'heart.png'), 'images/' + out + 'heart.png')  # pixel art sin suavizado: tal cual
    convert_sound(src('sounds', 'soul_transformation.ogg'), 'sounds/dustin/soul_transformation.ogg')


#: Zoom de referencia de camGame en Avulsion ("Change Stage Zoom" de 0.4 a 0.85 y "Add Camera Zoom" de hasta 0.1; medido:
#: hasta 1.05 con el rotulo). Con 0.95 o 1.05 nada se reduce (menos del 25 %): todo va a tamano original salvo LAB_ZOOMS.
LAB_MAX_ZOOM = 0.95
#: Zoom mas alto (medido, con margen) mientras se ven: dtOVER solo desde el paso 1812, wireBACK arriba del todo.
LAB_ZOOMS = {'dtOVER': 0.72, 'wireBACK': 0.61}
#: Zoom mas alto de camPaps con Papyrus a la vista (0.40 cantando; 0.65 al irse, paso 2084).
LAB_PAPYRUS_ZOOM = 0.66


def stage_lab(song, textures):
    """Avulsion, escenario "lab" (lab.xml): el laboratorio y el extractor de DT. Casi todo se ve a escala ~1 (camGame llega
    a 1.05): se copia tal cual (fit_image no reduce si se ahorra menos del 25 %). Zooms medidos con el probador
    (dustin_perf.txt, "escala", 17/12/2026): dtOVER solo se ve con zoom de hasta 0.70 y wireBACK hasta 0.59
    (LAB_ZOOMS). lowerGLOW y g_OVER2 no se traen (lab.hx los deja a alfa 0 en cada fotograma), ni bg_particle ni dtLIGHT.
    La letra de Papyrus (atlas de Animate de 8183x5074, 158 MB) se dibuja a 2.2 (escala del personaje) x 1.28 (la mayor
    de sus simbolos) x 0.178 (la mayor de sus piezas) x 0.65 (zoom mas alto de camPaps con el a la vista: 0.40 mientras
    canta, 0.65 al irse) = 0.33: atlas_tools.fit_animate la reduce a eso."""
    img = lambda *p: src('images', 'stages', 'lab', *p)  # noqa: E731
    out = 'avulsion/lab/'
    for name, scale in (('TL_room', 1), ('TL_floor_Back', 1), ('DTextractor', 0.955), ('DTextractorLIGHTS', 0.955),
                        ('DTextractorEYES', 1.01), ('TL_floor', 1), ('wireBACK', 1), ('dtOVER', 1.08), ('wireFRONT', 1.1),
                        ('bg_light2', 1), ('bg_light3', 1), ('g_OVER', 1), ('bg_start', 1), ('drakOVER', 1)):
        fit_image(img(name + '.png'), out + name.lower(), scale, LAB_ZOOMS.get(name, LAB_MAX_ZOOM), textures)
    fit_atlas(img('bg_monitor.png'), img('bg_monitor.xml'), out + 'bg_monitor', 1, LAB_MAX_ZOOM, textures)
    factor = tf.fit_factor(2.2 * 1.28 * 0.178, LAB_PAPYRUS_ZOOM)
    atlas_dir = dst('images/avulsion/papyrus_lyrics')
    info = at.fit_animate(src('images', 'characters', 'avulsion', 'lyrics-atlas'), atlas_dir, factor)
    copied.extend(os.path.join(atlas_dir, f) for f in ('Animation.json', 'spritemap1.json', 'spritemap1.png'))
    report.append('papyrus_lyrics (x%.3f): %s' % (factor, at.describe('spritemap1', info)))


#: Zoom mas alto de camGame (con margen para los "Add Camera Zoom" y los bops) en cada tramo de You Are: el de BF
#: (0-66 s y 113-138 s, 0.35-0.6), el de Papyrus (66-89 s, hasta 1.2), la puerta (89-113 s, 0.5-0.6), los estilos
#: (138-201 s, 0.35-0.6) y el final de Sans (230 s-fin, 0.6-0.75).
YOUARE_ZOOMS = {'player': 0.8, 'paps': 1.3, 'door': 0.75, 'styles': 0.75, 'sans': 0.85, 'title': 0.7}


def stage_youare(song, textures):
    """You Are, escenario "youare" (youare.xml + youare.hx): un fondo por tramo (BF, Papyrus, la puerta, los cinco
    estilos, Sans). YouAreStage carga cada uno poco antes de que salga y suelta el anterior (pasa de 1,5 GB todo junto).
    Las imagenes se reducen a la escala a la que se ven (escala del XML x zoom maximo de su tramo, YOUARE_ZOOMS); el
    rotulo (atlas de 8192x8192, 256 MB) se reempaqueta recortado. pixel_bg es pixel art: solo se recorta."""
    img = lambda *p: src('images', 'stages', 'youare', *p)  # noqa: E731
    out = 'you-are/youare/'
    z = YOUARE_ZOOMS
    for name, scale, zoom in (('bg_player', 1, z['player']), ('tv_player', 1, z['player']),
                              ('ground_player', 1, z['player']), ('light_player', 1, z['paps']),
                              ('kinemorto', 1, z['paps']), ('door', 1.25, z['door']),
                              ('flowers', 0.7, z['styles']), ('waterfall', 0.7, z['styles']), ('lab', 0.7, z['styles']),
                              ('sans_bg', 0.7, z['sans']), ('sans_fg', 0.6, z['sans']), ('heart', 0.08, z['sans'])):
        fit_image(img(name + '.png'), out + name.lower(), scale, zoom, textures)
    fit_atlas(img('HOTLANDFINALE.png'), img('HOTLANDFINALE.xml'), out + 'hotlandfinale', 0.7, z['styles'], textures)
    fit_atlas(img('pixel_bg.png'), img('pixel_bg.xml'), out + 'pixel_bg', 1, 1.0, textures)
    fit_atlas(img('YOUAREtitlecard.png'), img('YOUAREtitlecard.xml'), out + 'youaretitlecard', 1, z['title'], textures)
    # las particulas de corazon (game/monster_heart, a escala 0.04-0.08)
    fit_image(src('images', 'game', 'monster_heart.png'), out + 'monster_heart', 0.08, z['player'], textures)


def stage_surface(song, textures):
    """The Uprising, escenario "surface" (surface.xml + surface.hx): el sol, las montanas, la ciudad y la hierba ya son
    versiones al 50 % (y el halo al 25 %) que se ven a escala 2-3.5: se copian. El suelo y su mascara (6465x1625) a escala
    1 con zoom hasta ~0.8 (0.3-0.7 + bops): a 0.8. Los dos rotulos (text_appear, text_appear2), tal cual."""
    img = lambda *p: src('images', 'stages', 'surface', *p)  # noqa: E731
    out = 'the-uprising/surface/'
    for name in ('sun_underlay_25p', 'sun_50p', 'mountain_50p', 'city_50p', 'grass_50p', 'text_appear', 'text_appear2'):
        copy(img(name + '.png'), 'images/' + out + name.lower() + '.png')
    for name in ('ground', 'ground_mask'):
        fit_image(img(name + '.png'), out + name.lower(), 1, 0.8, textures)


#: Zoom mas alto de camGame en Heatwave: "Change Stage Zoom" hasta 1.2 (pasos 248 y 1720) mas los bops.
HOTLAND_MAX_ZOOM = 1.3


def stage_hotland(song, textures):
    """Heatwave, escenario "hotland" (hotland.xml + hotland.hx). Con zoom hasta 1.2 (+ bops) todo se ve a escala >= 1: nada
    se reduce (fit_* solo copia). Core_part, Core_part_broken y Lava_part_1/2 no tienen <anim> en el XML: Codename les pone
    una animacion "idle" con todos sus fotogramas en bucle a 24 fps (XMLUtil.loadSpriteFromXML; los sprites de escenario son
    LOOP), asi que van enteros. heaven.png no lo usa ninguna capa: no se copia. Las piezas de la batalla de Undertale
    (game/undertale/) van a images/dustin/undertale/ (pixel art: tal cual)."""
    img = lambda *p: src('images', 'stages', 'hotland', *p)  # noqa: E731
    out = 'heatwave/hotland/'
    for name, scale in (('bg', 1), ('moutains', 1), ('BG_forward_part', 1), ('IMPACT_1', 1.87), ('IMPACT_2', 1.87)):
        fit_image(img(name + '.png'), out + name.lower(), scale, HOTLAND_MAX_ZOOM, textures)
    for name, scale in (('Core_part', 1), ('Core_part_broken', 1), ('Lava_part_1', 1), ('Lava_part_2', 1),
                        ('sans_shadow', 0.8), ('bf_shadow', 0.85)):
        fit_atlas(img(name + '.png'), img(name + '.xml'), out + name.lower(), scale, HOTLAND_MAX_ZOOM, textures)
    und = src('images', 'game', 'undertale')
    for name in ('spr_heart_0', 'spr_s_bonewall_wide', 'arrow_key'):
        copy(os.path.join(und, name + '.png'), 'images/dustin/undertale/%s.png' % name)
    for name in ('spr_plusbomb', 'spr_plusbomb_coreblast', 'spr_plusbomb_horblast', 'spr_gasterblaster', 'spr_yellowbullet_pl'):
        copy(os.path.join(und, name + '.png'), 'images/dustin/undertale/%s.png' % name)
        cn.copy_xml(os.path.join(und, name + '.xml'), dst('images/dustin/undertale/%s.xml' % name), name + '.png')
        copied.append(dst('images/dustin/undertale/%s.xml' % name))


#: Zoom maximo de camGame en Broken Reality con el suelo y la luz a la vista (ver stage_hall).
HALL_MAX_ZOOM = 0.85


# ------------------------------------------------------------------ canciones
#: personaje del mod -> (nombre aqui, hueco del escenario, va en el hueco del jugador de Psych, zoom maximo mientras se ve)
SONGS = [
    {
        'name': 'thermal-shock', 'title': 'Thermal Shock', 'folder': 'thermal-shock', 'stage': 'core',
        'stage_xml': 'core', 'stage_func': stage_core, 'note_skin': 'cornered',
        'player': 1, 'opponent': 0, 'gf_line': None, 'hide_gf': True,
        'player1': 'thermal-shock-papyrus', 'player2': 'thermal-shock-chara', 'gf': 'gf',
        'voices': {'Voices_Boyfriend.ogg': 'Voices-Player.ogg', 'Voices_Opponent.ogg': 'Voices-Opponent.ogg'},
        'characters': {
            'chara': ('thermal-shock-chara', 'dad', False, 0.85),
            'chara_red': ('thermal-shock-chara-red', 'dad', False, 0.5),
            'swapPapsPlay': ('thermal-shock-papyrus', 'boyfriend', True, 0.85),  # tambien la copia de la linea 3
            'swapPapsPlayRed': ('thermal-shock-papyrus-red', 'boyfriend', True, 0.5),
            'swapSansPlay': ('thermal-shock-phantom-sans', 'boyfriend', True, 0.75),  # jugador 131-184 s, linea 3 al final
            'papyrus_homiecide_play': ('thermal-shock-papyrus-homiecide', 'boyfriend', True, 1.25),
            'homiecide_phantom': ('thermal-shock-homiecide-phantom', 'dad', False, 1.25),
        },
        'icons': {'swapcharaicons': 'thermal-shock-chara', 'dustswap-paps': 'thermal-shock-papyrus',
                  'dustswap-sans': 'thermal-shock-sans'},
        'week_icon': 'thermal-shock-chara', 'week_color': [146, 113, 253],
        # la strumline 3 (oculta) canta sola: copia de Papyrus y, tras el video, Phantom Sans
        'extra_lines': {'3': {'slot': 'boyfriend', 'player': True, 'visible': False,
                              'characters': ['thermal-shock-papyrus', 'thermal-shock-phantom-sans']}},
        'video': ('thermalshock.mp4', 'thermal-shock/thermalshock'),
        'gameover_voice': 'swapsans',
    },
    {
        'name': 'cornered', 'title': 'Cornered', 'folder': 'cornered', 'stage': 'waterfall',
        'stage_xml': 'waterfall', 'stage_func': stage_waterfall, 'note_skin': 'cornered',
        'player': 1, 'opponent': 0, 'gf_line': 2, 'hide_gf': False,
        'player1': 'cornered-bf', 'player2': 'cornered-sans', 'gf': 'cornered-undyne',
        'voices': {'Voices_BF.ogg': 'Voices-Player.ogg', 'Voices_Opponent.ogg': 'Voices-Opponent.ogg'},
        'note_types': {'No Anim Note': 'No Animation'},  # NOTE_undyne se queda con su nombre (CorneredStage)
        'characters': {
            # zoom maximo de la cancion: 1.1 (pasos 124, 592, 615) + "bops" de 0.024 => 1.15
            'sans_cornered': ('cornered-sans', 'dad', False, 1.15),
            'sans_cornered_mad': ('cornered-sans-mad', 'dad', False, 1.15),
            'sans_cornered_worried': ('cornered-sans-worried', 'dad', False, 0.95),  # 193,7 s-final: 0.9
            'phantom_paps': ('cornered-phantom-paps', 'dad', False, 0.65),  # 95-138 s: zoom 0.6
            'bf_cornered': ('cornered-bf', 'boyfriend', True, 1.15),
            'undyne': ('cornered-undyne', 'girlfriend', False, 1.15),
            'undyne_hurt': ('cornered-undyne-hurt', 'girlfriend', False, 1.05),  # 164-193 s: hasta 1.0
            'undyne_undying': ('cornered-undyne-undying', 'girlfriend', False, 0.95),  # 193-273 s: hasta 0.9
            'undyne_dying': ('cornered-undyne-dying', 'girlfriend', False, 0.65),  # 273 s-final: 0.6
            'LightBeameye': ('cornered-light-beam', 'girlfriend', False, 0.95),
            # undyne_hurt_white (otra copia de 176 MB) no se trae: CorneredStage tine de blanco la normal
        },
        'icons': {'cornered-sans': 'cornered-sans',
                   'phantompaps': 'cornered-phantom-paps', 'undyne': 'cornered-undyne',
                  'undying': 'cornered-undying', 'bf_cornered': 'cornered-bf', 'genocides-sans': 'cornered-genocides-sans'},  # antes pisaba a cornered-sans (18/11/2026)
        'week_icon': 'cornered-sans', 'week_color': [32, 36, 127],
        'extra_lines': {'2': {'gf': True}},
        'gameover_voice': 'gf',
    },
    {
        # Sans (strumline 0, izquierda) contra BF/Frisk (1); la GF fantasma (2, oculta y sin notas) flota al final
        'name': 'perseverance', 'title': 'Perseverance', 'folder': 'perseverance', 'stage': 'ruins_exit',
        'stage_xml': 'ruins_exit', 'stage_func': stage_ruins_exit, 'note_skin': 'default',
        'player': 1, 'opponent': 0, 'gf_line': 2, 'hide_gf': False,
        'player1': 'perseverance-bf', 'player2': 'perseverance-sans', 'gf': 'perseverance-gf',
        'voices': {'Voices_Boyfriend.ogg': 'Voices-Player.ogg', 'Voices_Opponent.ogg': 'Voices-Opponent.ogg'},
        'note_types': {'pixel': 'pixel'},  # las 223 notas de la seccion pixel (PerseveranceStage las pinta a pixel)
        'characters': {
            # zoom maximo: 1.0 (jugador, paso 1168) + "bops" y "Add Camera Zoom"
            'sans_perseverance': ('perseverance-sans', 'dad', False, 1.05),
            'sans_pixel': ('perseverance-sans-pixel', 'dad', False, 1.05),
            'bf_frisk': ('perseverance-bf', 'boyfriend', True, 1.05),
            'gf_phantom': ('perseverance-gf', 'girlfriend', False, 0.9),  # solo desde el paso 2280 (zoom <= 0.8)
        },
        'icons': {'perseverance-sans': 'perseverance-sans', 'bf': 'dustin-bf'},
        'week_icon': 'perseverance-sans', 'week_color': [146, 113, 253],
        'extra_lines': {'2': {'gf': True}},
    },
    {
        # BF (strumline 1, IZQUIERDA) contra Sans (0, derecha, con su propia velocidad 3); Papyrus fantasma (3) canta
        # solo; la GF de Codename (2) es invisible: solo punto de camara (zoom 0.2)
        'name': 'broken-reality', 'title': 'Broken Reality', 'folder': 'broken-reality', 'stage': 'hall',
        'stage_xml': 'hall', 'stage_func': stage_hall, 'note_skin': 'br',
        'player': 1, 'opponent': 0, 'gf_line': None, 'hide_gf': True,
        'player1': 'broken-reality-bf', 'player2': 'broken-reality-sans', 'gf': 'gf',
        'voices': {'Voices-bf.ogg': 'Voices-Player.ogg', 'Voices-opponents.ogg': 'Voices-Opponent.ogg'},
        'note_types': {'No Animation': 'No Animation'},
        'characters': {
            # zoom de la camara 0.455-0.68; los ataques suman 0.35 mirando a Sans
            'sans_br': ('broken-reality-sans', 'dad', False, 0.95),
            'sans_br_alt': ('broken-reality-sans-alt', 'dad', False, 0.95),
            'bf_itsover': ('broken-reality-bf', 'boyfriend', True, 0.95),
            'phantom_paps_br': ('broken-reality-phantom-paps', 'dad', False, 0.9),  # rival (143 s) y la strumline 3
            'phantom_paps_br_head': ('broken-reality-phantom-paps-head', 'dad', False, 0.9),
            'phantom_paps_br_body': ('broken-reality-phantom-paps-body', None, False, 0.9),  # lo crea el script
            'bf_soul': ('broken-reality-bf-soul', 'boyfriend', True, 0.75),  # 342-395 s: zoom 0.58-0.68
            'gf_soul': ('broken-reality-gf-soul', 'dad', False, 0.72),  # ahi el rival se ve a 0.48-0.525
        },
        'icons': {'br-sans': 'broken-reality-sans', 'bf-br': 'broken-reality-bf', 'bf-br-red': 'broken-reality-bf-red',
                  'phantompaps-br': 'broken-reality-phantom-paps', 'bf': 'dustin-bf'},
        'week_icon': 'broken-reality-sans', 'week_color': [27, 16, 59],
        'extra_lines': {'3': {'slot': 'dad', 'player': False, 'characters': ['broken-reality-phantom-paps']}},
        # el de la entrada ya es 1080p (8 MB): tal cual; el de "let's go" es 4K (1,9 s, 10 MB): a 1080p
        'videos': [('br_opening.mp4', 'broken-reality/br_opening', None),
                   ('br-letsgo.mp4', 'broken-reality/br-letsgo', (1920, 1080, 24))],
    },
    {
        # Papyrus (0) contra BF (1); Sans (2) y Undyne (3) cantan ocultos hasta que salen; la GF del escenario (4, sin
        # notas) cambia 20 veces entre tres atlas (sin fuego, fuego rojo, fuego azul): los tres precargados
        'name': 'bonetravaganza', 'title': 'Bonetravaganza', 'folder': 'bonetravaganza', 'stage': 'bone_stage',
        'stage_xml': 'bone_stage', 'stage_func': stage_bone_stage, 'note_skin': 'default', 'repack': True,
        'player': 1, 'opponent': 0, 'gf_line': None, 'hide_gf': True,
        'player1': 'bonetravaganza-bf', 'player2': 'bonetravaganza-paps', 'gf': 'gf',
        'voices': {'Voices_Boyfriend.ogg': 'Voices-Player.ogg', 'Voices_Opponent.ogg': 'Voices-Opponent.ogg'},
        'characters': {
            # zoom de camGame 0.4-0.8 hasta la guitarra (311 s; luego 0.8-1.1 con solo BF guitarrista), pero la tele los
            # vuelve a dibujar a 1-1.1 x (zoom / 0.45): todos a su tamano (los atlas solo se reempaquetan)
            'paps_bonetravaganza': ('bonetravaganza-paps', 'dad', False, 1.0),
            'bf_bonetravaganza': ('bonetravaganza-bf', 'boyfriend', True, 1.0),
            'bf_guitar': ('bonetravaganza-bf-guitar', 'boyfriend', True, 1.15),
            'sans_bonetravaganza': ('bonetravaganza-sans', 'dad', False, 1.0),
            'undyne_bonetravaganza': ('bonetravaganza-undyne', 'dad', False, 1.0),
            'gf_stage_nofire': ('bonetravaganza-gf', 'girlfriend', False, 1.0),
            'gf_stage_redfire': ('bonetravaganza-gf-red', 'girlfriend', False, 1.0),
            'gf_stage_bluefire': ('bonetravaganza-gf-blue', 'girlfriend', False, 1.0),
        },
        'icons': {'bonetravaganza-paps': 'bonetravaganza-paps', 'bonetravanganza-bf': 'bonetravaganza-bf'},
        'week_icon': 'bonetravaganza-paps', 'week_color': [208, 96, 47],
        'extra_lines': {'2': {'slot': 'dad', 'player': False, 'characters': ['bonetravaganza-sans']},
                        '3': {'slot': 'dad', 'player': False, 'characters': ['bonetravaganza-undyne']},
                        '4': {'slot': 'girlfriend', 'player': False,
                              'characters': ['bonetravaganza-gf', 'bonetravaganza-gf-red', 'bonetravaganza-gf-blue']}},
        # 1080p y pequenos (2,5 / 4,9 / 9,1 MB): tal cual
        'videos': [('intro_b.mp4', 'bonetravaganza/intro_b', None),
                   ('averagesansreaction.mp4', 'bonetravaganza/averagesansreaction', None),
                   ('special_attack.mp4', 'bonetravaganza/special_attack', None)],
    },
    {
        # Papyrus (0) contra BF/Frisk (1); a 89 s Papyrus explota y entra Sans (Change Character de la strumline 0)
        'name': 'kinemorto', 'title': 'Kinemorto', 'folder': 'kinemorto', 'stage': 'snowdin_river',
        'stage_xml': 'snowdin_river', 'stage_func': stage_snowdin_river, 'note_skin': 'default', 'repack': True,
        'player': 1, 'opponent': 0, 'gf_line': None, 'hide_gf': True,
        'player1': 'kinemorto-bf', 'player2': 'kinemorto-papyrus', 'gf': 'gf',
        'voices': {'Voices_Boyfriend.ogg': 'Voices-Player.ogg', 'Voices_Opponent.ogg': 'Voices-Opponent.ogg'},
        'note_types': {'STOLEN': 'STOLEN'},  # las 15 notas robadas (KinemortoStage: llegan desde la izquierda, "bad")
        'characters': {
            # Papyrus (6 atlas de 8192, 1280 MB): solo hasta 89 s, con zoom 0.55-0.76 (0.86 cuando la camara va a BF) y
            # "Add Camera Zoom" de hasta 0.1: a 0.86 (y reempaquetado: solo lo que usan sus animaciones, recortado)
            'papyrus_kinemorto': ('kinemorto-papyrus', 'dad', False, 0.86),
            # desde 89 s: zoom 0.82-0.9 (+0.1 de "Add Camera Zoom"); BF hasta 1.2 (106 s)
            'sans_kinemorto': ('kinemorto-sans', 'dad', False, 1.0),
            'bf_frisk': ('kinemorto-bf', 'boyfriend', True, 1.3),
        },
        'icons': {'kinemorto-paps': 'kinemorto-papyrus', 'kinemorto-sans': 'kinemorto-sans', 'bf': 'dustin-bf'},
        'week_icon': 'kinemorto-papyrus', 'week_color': [146, 113, 253],
        'gameover_voice': 'gf',
    },
    {
        # Sans (0) contra BF (1); Papyrus (2, sin notas) canta la letra en su camara encima del HUD (AvulsionStage)
        'name': 'avulsion', 'title': 'Avulsion', 'folder': 'avulsion', 'stage': 'lab',
        'stage_xml': 'lab', 'stage_func': stage_lab, 'note_skin': 'avulsion', 'repack': True,
        'player': 1, 'opponent': 0, 'gf_line': None, 'hide_gf': True,
        'player1': 'avulsion-bf', 'player2': 'avulsion-sans', 'gf': 'gf',
        # la voz de Papyrus va aparte (AvulsionStage la suena sincronizada con la cancion)
        'voices': {'Voices_Boyfriend.ogg': 'Voices-Player.ogg', 'Voices_Opponent.ogg': 'Voices-Opponent.ogg',
                   'Voices_Papyrus.ogg': 'Voices-Papyrus.ogg'},
        'characters': {
            # zoom de 0.4 a 0.85 (+0.1 de "Add Camera Zoom"): sin reducir, solo reempaquetados
            'sans_avulsion': ('avulsion-sans', 'dad', False, LAB_MAX_ZOOM),
            'bf_avulsion': ('avulsion-bf', 'boyfriend', True, LAB_MAX_ZOOM),
        },
        'icons': {'sans_avulsion': 'avulsion-sans', 'bf_avulsion': 'avulsion-bf'},
        'week_icon': 'avulsion-sans', 'week_color': [61, 60, 69],
    },
    {
        # BF (strumline 1) contra su reflejo (0, flechas ocultas); los dos cambian 13 veces de personaje y de escenario
        # (LazyCharacters: cada uno se carga poco antes y se sueltan los que no vuelven). "player@0": el mismo XML del mod
        # en el hueco del rival
        'name': 'you-are', 'title': 'You Are', 'folder': 'you-are', 'stage': 'youare',
        'stage_xml': 'youare', 'stage_func': stage_youare, 'note_skin': 'youare', 'repack': True, 'lazy_chars': True,
        'player': 1, 'opponent': 0, 'gf_line': None, 'hide_gf': True,
        'player1': 'you-are-player', 'player2': 'you-are-player-opp', 'gf': 'gf',
        'voices': {'Voices.ogg': 'Voices.ogg'},
        'note_types': {'No Anim Note': 'No Animation'},
        'characters': {
            # zoom maximo de cada tramo (YOUARE_ZOOMS)
            'player': ('you-are-player', 'boyfriend', True, YOUARE_ZOOMS['player']),
            'player@0': ('you-are-player-opp', 'dad', False, YOUARE_ZOOMS['player'], 'player'),
            'papyrus_corrupted': ('you-are-papyrus-corrupted', 'dad', False, YOUARE_ZOOMS['paps']),
            'player_playble': ('you-are-player-playable', 'boyfriend', True, YOUARE_ZOOMS['paps']),
            'papyrus_finale': ('you-are-papyrus-finale', 'dad', False, YOUARE_ZOOMS['door']),
            'player_bf': ('you-are-player-bf', 'boyfriend', True, YOUARE_ZOOMS['door']),
            'player_copy': ('you-are-player-copy', 'boyfriend', True, YOUARE_ZOOMS['styles']),
            'player_flowers': ('you-are-player-flowers', 'dad', False, YOUARE_ZOOMS['styles']),
            'player-waterfall': ('you-are-player-waterfall', 'dad', False, YOUARE_ZOOMS['styles']),
            'player-hotland': ('you-are-player-hotland', 'dad', False, YOUARE_ZOOMS['styles']),
            'player-lab': ('you-are-player-lab', 'dad', False, YOUARE_ZOOMS['styles']),
            'player_pixel': ('you-are-player-pixel', 'dad', False, 1.0),  # pixel art: sin reducir
            'sans_finale': ('you-are-sans', 'dad', False, YOUARE_ZOOMS['sans']),
            'player_finale': ('you-are-player-finale', 'boyfriend', True, YOUARE_ZOOMS['sans']),
        },
        'icons': {'player': 'you-are-player', 'kinemorto-paps': 'kinemorto-papyrus',
                  'phantompaps-br': 'broken-reality-phantom-paps', 'sans-finale': 'you-are-sans'},
        'week_icon': 'you-are-player', 'week_color': [18, 30, 66],
        'videos': [('youare-intro.mp4', 'you-are/youare-intro', None), ('youare_end.mp4', 'you-are/youare_end', None)],
    },
    {
        # Tankman (0) contra BF (1); Pico (2) y los fantasmas (3 Tankman, 4 Steve, 5 el bateria) cantan ocultos en el hueco
        # de la GF, y Steve (6) en el del rival. player_uprising lo crea el escenario (repite los aciertos del jugador)
        'name': 'the-uprising', 'title': 'The Uprising', 'folder': 'the-uprising', 'stage': 'surface',
        'stage_xml': 'surface', 'stage_func': stage_surface, 'note_skin': 'uprising', 'repack': True,
        'player': 1, 'opponent': 0, 'gf_line': None, 'hide_gf': True,
        'player1': 'the-uprising-bf', 'player2': 'the-uprising-tankman', 'gf': 'gf',
        # la voz de Pico va aparte (UprisingStage la suena sincronizada con la cancion)
        'voices': {'Voices-bf.ogg': 'Voices-Player.ogg', 'Voices-tankman.ogg': 'Voices-Opponent.ogg',
                   'Voices-pico.ogg': 'Voices-Pico.ogg'},
        'characters': {
            # zoom de camGame 0.3-0.7 (+ "bops"): todos a 0.8
            'tankman': ('the-uprising-tankman', 'dad', False, 0.8),
            'bf_uprising': ('the-uprising-bf', 'boyfriend', True, 0.8),
            'pico': ('the-uprising-pico', 'girlfriend', False, 0.8),
            'tankman_ghost': ('the-uprising-tankman-ghost', 'girlfriend', False, 0.8),
            'steve_ghost': ('the-uprising-steve-ghost', 'girlfriend', False, 0.8),
            'drums': ('the-uprising-drummer-ghost', 'girlfriend', False, 0.8),
            'steve': ('the-uprising-steve', 'dad', False, 0.8),
            'player_uprising': ('the-uprising-player', None, True, 0.8),
        },
        'icons': {'tankman-uprising': 'the-uprising-tankman', 'bf_uprising': 'the-uprising-bf',
                  'pico-uprising': 'the-uprising-pico'},
        'week_icon': 'the-uprising-tankman', 'week_color': [242, 139, 60],
        'extra_lines': {'2': {'slot': 'girlfriend', 'player': False, 'characters': ['the-uprising-pico']},
                        '3': {'slot': 'girlfriend', 'player': False, 'characters': ['the-uprising-tankman-ghost']},
                        '4': {'slot': 'girlfriend', 'player': False, 'characters': ['the-uprising-steve-ghost']},
                        '5': {'slot': 'girlfriend', 'player': False, 'characters': ['the-uprising-drummer-ghost']},
                        '6': {'slot': 'dad', 'player': False, 'characters': ['the-uprising-steve']}},
    },
    {
        # Sans (0) contra BF (1); Mettaton (2, la GF del escenario) canta oculto desde los 139 s. Sin notas en el tutorial
        # (0,5-13 s) ni en el ataque (229-254 s): la batalla de Undertale (HeatwaveStage)
        'name': 'heatwave', 'title': 'Heatwave', 'folder': 'heatwave', 'stage': 'hotland',
        'stage_xml': 'hotland', 'stage_func': stage_hotland, 'note_skin': 'heatwave', 'repack': True,
        'player': 1, 'opponent': 0, 'gf_line': 2, 'hide_gf': False,
        'player1': 'heatwave-bf', 'player2': 'heatwave-sans', 'gf': 'heatwave-mtt',
        'voices': {'voices-bf.ogg': 'Voices-Player.ogg', 'voices-opponent.ogg': 'Voices-Opponent.ogg'},
        'characters': {
            # todos se ven a escala >= 1 con el zoom de la cancion (hasta 1.2 + bops): sin reducir, solo reempaquetados
            'sans_heatwave': ('heatwave-sans', 'dad', False, HOTLAND_MAX_ZOOM),
            'sans_heatwave_2': ('heatwave-sans-2', 'dad', False, HOTLAND_MAX_ZOOM),
            'bf_heatwave': ('heatwave-bf', 'boyfriend', True, HOTLAND_MAX_ZOOM),
            'mtt': ('heatwave-mtt', 'girlfriend', False, HOTLAND_MAX_ZOOM),
        },
        'icons': {'sans_heat': 'heatwave-sans', 'bf_heat': 'heatwave-bf', 'mtt': 'heatwave-mtt'},
        'week_icon': 'heatwave-sans', 'week_color': [168, 35, 0],
        'extra_lines': {'2': {'gf': True}},
    },
]


def port_song(song):
    name = song['name']
    stage = cn.read_stage(src('data', 'stages', song['stage_xml'] + '.xml'))
    stage_root = stage['root']
    textures = {}
    char_map = {}
    cam_offsets = {}
    with tempfile.TemporaryDirectory(prefix='dustin_') as tmp:
        for mod_name, info in song['characters'].items():
            out_name, cam_offset = port_character(song, mod_name, info, stage, tmp)
            char_map[mod_name] = out_name
            cam_offsets[out_name] = cam_offset
    icon_offsets = {}
    for mod_icon, new in song['icons'].items():
        off = copy_icon(mod_icon, new)
        if off:
            icon_offsets[new] = off
    song['char_names'] = char_map
    stats, used_events, meta, length = port_chart(song)
    song['stage_func'](song, textures)

    def pos(slot):
        s = stage['slots'][slot]
        return [s['x'], s['y']]
    write_json('stages/%s.json' % song['stage'], {
        'directory': '', 'defaultZoom': stage['zoom'], 'isPixelStage': False, 'stageUI': 'normal',
        'hide_girlfriend': song['hide_gf'], 'boyfriend': pos('boyfriend'), 'opponent': pos('dad'),
        'girlfriend': pos('girlfriend'), 'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0], 'camera_speed': 1,
    })

    # audio, musica y sonido del game over, video
    song_dir = src('songs', song['folder'], 'song')
    for f, out in [('Inst.ogg', 'Inst.ogg')] + list(song['voices'].items()):
        cn.convert_audio(os.path.join(song_dir, f), os.path.join(SONGS_DIR, name, out))
        copied.append(os.path.join(SONGS_DIR, name, out))
    convert_sound(src('music', 'gameovers', name + '.ogg'), 'music/%s/gameover.ogg' % name)
    convert_sound(src('sounds', 'gameovers', name + '.ogg'), 'sounds/%s/gameover-retry.ogg' % name)
    videos = {}
    if song.get('video'):
        file, key = song['video']
        out = os.path.join(VIDEOS, *(key + '.mp4').split('/'))
        cn.copy_file(src('videos', file), out)  # 1744x1062 a 24 fps, 1,4 MB: tal cual
        copied.append(out)
        videos[os.path.splitext(file)[0]] = key
    for file, key, size in song.get('videos', []):
        out = os.path.join(VIDEOS, *(key + '.mp4').split('/'))
        if size is None:
            cn.copy_file(src('videos', file), out)
        else:
            before, after = cn.reencode_video(src('videos', file), out, size[0], size[1], size[2], bitrate='8M', maxrate='12M')
            report.append('video %s: %.1f -> %.1f MB (%dx%d)' % (file, before / 1048576, after / 1048576, size[0], size[1]))
        copied.append(out)
        videos[os.path.splitext(file)[0]] = key

    # configuracion para DustinStage (data/<cancion>/dustin.json)
    cv = meta.get('customValues') or {}
    go = cv.get('gameover') or {}

    def zoom_attr(attr):
        v = stage_root.get(attr)
        return float(v) if v is not None else -1
    line_points = {}
    if song['hide_gf']:
        # la GF oculta del mod (la de Codename, sin camx/camy) sigue siendo un punto de camara ("Camera Movement" 2):
        # centro del primer fotograma de GF_assets (703x657) + (150, -100), en el hueco del escenario
        g = stage['slots']['girlfriend']
        line_points['2'] = [round(g['x'] + 703 / 2 + 150 + g['camxoffset'], 2), round(g['y'] + 657 / 2 - 100 + g['camyoffset'], 2)]
    config = {
        'title': cv.get('customName', song['title']),
        'subtitle': cv.get('titleCardSubtext', '* Someone made this song/pause(0.5)/\n  but you dont know who'),
        'color': cv.get('mainColor', '#FFFFFF'),
        'stageZoom': stage['zoom'],
        'lineZooms': {'0': zoom_attr('opponentZoom'), '1': zoom_attr('playerZoom'), '2': zoom_attr('gfZoom')},
        'linePoints': line_points,
        'skins': {'health': stage_root.get('healthBarSkin', 'snowdin'), 'time': stage_root.get('timeBarSkin', 'snowdin'),
                  'notes': stage_root.get('noteSkin', 'default'), 'splash': stage_root.get('splashSkin')},
        'strumRatios': {str(i): line.get('strumLinePos', 0.25) for i, line in enumerate(cn.read_json(
            os.path.join(src('songs', song['folder']), 'charts', 'hard.json'))['strumLines'])},
        'pause': {'character': cv.get('character') or name, 'x': cv.get('characterX') or 0, 'y': cv.get('characterY') or 0,
                  'stats': cv.get('stats', '* GASTER - ?? ATK ?? DEF\n* Dark, yet darker.\n* You are not supposed to see this.'),
                  'isMonster': go.get('isMonster')},
        'gameOver': {'isMonster': go.get('isMonster'), 'quote': go.get('quote', "Don't lose hope!"),
                     'voice': go.get('sound', 'default'), 'music': '%s/gameover' % name, 'retry': '%s/gameover-retry' % name},
        'events': used_events,
        'videos': videos,
        'extraLines': song.get('extra_lines', {}),
        'camOffsets': cam_offsets,
        'iconOffsets': icon_offsets,
        'textures': textures,
        'songLength': round(length),
    }
    write_json('data/%s/dustin.json' % name, config)
    cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), song['stage'])
    for out_name in char_map.values():
        if out_name != 'cornered-light-beam':
            cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), out_name)
    return stats


def port_week(songs):
    write_json('weeks/fp_dustin.json', {
        'songs': [[s['title'], s['week_icon'], s['week_color']] for s in songs],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': "Friday Night Dustin'",
        'weekBefore': '',
        'weekName': "Friday Night Dustin'",
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No existe la carpeta del mod: ' + SRC)
    port_common()
    songs = [s for s in SONGS if ONLY is None or s['name'] in ONLY]
    for song in songs:
        stats = port_song(song)
        print('%s: %d notas (%s), %d eventos (%d descartados tras el final), BPM %s, %d secciones, cantantes extra %s' % (
            song['title'], stats['notes'], ', '.join('%s %d' % kv for kv in sorted(stats['types'].items())) or 'normales',
            stats['events'], stats['skipped_events'] + stats['dropped_after_end'], stats['bpm_changes'],
            stats['sections'], stats['singers']))
    port_week(SONGS)  # la semana siempre con todas
    for line in report:
        print('  ' + line)
    total = sum(os.path.getsize(p) for p in set(copied) if os.path.exists(p))
    print('%d archivos, %.1f MB' % (len(set(copied)), total / 1048576))


if __name__ == '__main__':
    main()
