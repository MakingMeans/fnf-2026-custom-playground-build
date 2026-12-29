"""Importa "Ultra Field", "Mondaylovania", "Cataclysm" y "Cat Patella" (Gorefield, mod de Codename Engine 0.1.0, carpeta
field) a este juego.

Uso:  python tools/ports/gorefield.py [carpeta del mod] [--only=ultra-field|mondaylovania|cataclysm|cat-patella]
      (por defecto <MODS>/gorefield (antes field)/mods/gorefield)
Necesita Pillow y el ffmpeg de Krita (tools/ports/codename.py).

Gorefield (V2) es un mod de Codename Engine 0.1.0: la mayor parte de lo que se ve lo hacen sus scripts globales
(songs/ui_healthbar.hx, stage_cammovement.hx, stage_camzooming.hx, stage_noteSkins.hx, intro_title_cards.hx...),
su pausa y su game over (data/states/) y sus eventos y tipos de nota (data/events/, data/notes/). Todo eso esta en
Haxe en states/stages/GorefieldStage.hx (base comun, tambien para Cataclysm) y cada cancion en su escenario
(UltraFieldStage.hx, MondaylovaniaStage.hx). Este script solo pone los archivos:

  Piezas comunes (images/gorefield/, sounds/gorefield/, music/gorefield/, data/gorefield/):
    healthbar/healthbar_<color>, filler_left/right     la barra de vida (ui_healthbar.hx)
    icons/                                             iconos del HUD (animados: Sparrow con idle/losing)
    pause/                                             botones y dibujo de Garfield de la pausa (+ Harbinger_Caps.otf)
    notes/<piel>, notes/types/<tipo>                   pieles de flechas (sans, guitar-note, default) y tipos de nota
                                                       con los nombres de animacion de Psych (purple0, blue0...)
    stages/patella/                                    marco, viñeta y huesos de los escenarios de Sansfield
    title-cards/<cancion>                              el rotulo del principio (intro_title_cards.hx)
    data/gorefield/icons.json                          icono de cada personaje en el HUD (iconoffsetx/y, iconScale,
                                                       animatedIcon, noLosingIcon del XML del mod)
    data/gorefield/gameover.json                       camara, zoom y sonido del game over de cada personaje
                                                       (data/states/GameOverSubstate.hx y stage_gameovers.hx)
    shaders/gorefield-*.frag                           glow, chromaticWarp, warp, drunk
  Por cancion:
    data/<cancion>/<cancion>-hard.json, intro-title-card.json (y extra-singers.json en Mondaylovania: la GF)
    characters/<cancion>-*.json + images/characters/<cancion>/
    stages/gorefield-ultrasansfield.json, gorefield-sans.json
    songs/<cancion>/Inst.ogg, Voices.ogg
  weeks/fp_gorefield.json (semana solo de Freeplay). No toca weekList.txt (la semana la registra quien compila).

Texturas (regla del 17/11/2026: nunca por debajo de la resolucion a la que se ven): en las dos canciones la camara
llega a zoom 1,5-1,75 con todo a escala 1, asi que ningun atlas se puede reducir. Solo se recorta la parte del atlas
que no usa ningun fotograma (sin perdida): los 8192x4096 de Ultra Sansfield usan 8174x2321, etc.

Cataclysm (escenario god del mod -> gorefield-god, logica en states/stages/CataclysmStage.hx), 17/11/2026:
  - 19 personajes + el del game over (godnermaldeath -> cataclysm-death). Ninguno se precarga con el "Change
    Character" de Psych (que los cargaria todos al empezar: ~1,5 GB): los "Change Character" del chart, tambien los de
    BF y el rival, van como "CNE Change Character" y el escenario carga cada fase en segundo plano y libera la anterior.
  - Zoom maximo a la vista por personaje (CHAR_ZOOM, con los fundidos a negro de los cambios de fase): solo se reducen
    nermal-fall y nermal-messiah-trans (se ven a zoom 0,7-0,75); el resto solo se recorta.
  - Escenario: imagenes por fase en images/gorefield/stages/god/; BG_GOD y ANGEL_BG reducidas (se ven a zoom <= 0,77)
    con su tamano original en data/cataclysm/stage-textures.json (el escenario compensa escala y offset). La lista
    "preload" del JSON del escenario (fase 1) la carga LoadingState en hilos antes de empezar.
  - Los 4 angeles (strumlines ocultas 2-5) salen en data/cataclysm/extra-singers.json.
  - Flechas "god" y chispazos gorefield_god (images/gorefield/splashes/god + .json de Psych), shader particles.frag
    arreglado para GLSL estricto, sonidos y musica del game over de Godfield, los 3 videos (ya son 720p a 24 fps: se
    copian tal cual; un video de mas de 720p se recodificaria con codename.reencode_video).
  - Fallo del mod que se mantiene: a los 105,8 s "Play Animation [0, transition]" llegaba antes que el cambio a
    godfield-alto y se aplicaba a jippi (que no la tiene): la transicion no se veia. Se quita ese evento.
  - Solo historia (no se porta): cutscene.mp4 y los creditos del final.

Cat Patella (escenario patella del mod -> gorefield-patella, logica en states/stages/CatPatellaStage.hx), 15/12/2026:
  - sansfield contra bf-sb, con jon-black en la strumline oculta 2 (la GF de Psych; canta con extra-singers.json).
  - A los 80 s el escenario pasa a ser el de Mondaylovania y los dos cambian a sansfield-black y bf-black: sus JSON
    (cat-patella-sansfield-black, cat-patella-bf-black, con la camara del hueco de patella, como hacia el "Change
    Character" del mod) usan los atlas de images/characters/mondaylovania/ (image_from): hay que portar antes
    Mondaylovania. bf-black es tambien el gameOverChar de bf-sb.
  - bf-sb (8192x8192) solo se ve hasta los 80 s, con la camara a <= 0.72: se reduce a 0.75 (char_zoom). El resto, solo
    recortes. Shader saturation.frag (set_sat de change_stage.hx) con los enteros pasados a float.
  - Solo historia (no se porta): cutscene.mp4. Tampoco la pantalla de carga ni el easter egg de los cuadros.
Es idempotente.
"""
import json
import os
import re
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import codename as cn  # noqa: E402
import texture_fit as tf  # noqa: E402
from PIL import Image  # noqa: E402
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
args = list(sys.argv[1:])
ONLY = None
for a in list(args):
    if a.startswith('--only='):
        ONLY = a.split('=', 1)[1]
        args.remove(a)
SCREEN_SCALE = 1.0
if '--screen-scale' in args:
    i = args.index('--screen-scale')
    SCREEN_SCALE = float(args[i + 1])
    del args[i:i + 2]
SRC = args[0] if args else mod_dir('field') + '/mods/gorefield'
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
LISTS = os.path.join(ROOT, 'assets', 'shared')
FONTS = os.path.join(ROOT, 'assets', 'fonts')

#: Piel de flechas del mod -> imagen aqui (images/gorefield/notes/<slug>)
NOTE_SKINS = {'sans': 'sans', 'Guitar Note': 'guitar-note', 'default': 'default', 'god': 'god'}
#: Tipos de nota con imagen propia (data/notes/<tipo>.hx + images/game/notes/types/<tipo>): los que solo tienen la
#: punta (Blue/Orange) se renombran a las animaciones de Psych; Guitar Note es la piel guitar-note entera.
NOTE_TYPES = {'Blue Note': 'blue-note', 'Orange Note': 'orange-note'}

copied = []
report = []
icons = {}      # personaje aqui -> datos del icono del HUD
gameovers = {}  # personaje aqui -> camara / zoom / sonido del game over


def src(*parts):
    return os.path.join(SRC, *parts)


def dst(rel):
    return rel if os.path.isabs(rel) else os.path.join(SHARED, *rel.split('/'))


def copy(source, rel):
    path = dst(rel)
    cn.copy_file(source, path)
    copied.append(path)


def write_json(rel, value):
    path = dst(rel)
    cn.write_json(path, value)
    copied.append(path)


def slug(name):
    return re.sub(r'[^a-z0-9]+', '-', name.lower()).strip('-')


# ------------------------------------------------------------------ canciones
class Song:
    def __init__(self, folder, name, title, stage, stage_xml, characters, max_zoom, extra_rename=None,
                 player_line=1, opponent_line=0, gf=None, char_zoom=None, stage_zoom=None, note_skin='sans',
                 splash=None, hide_gf=None, preload=None, week_icon=None, all_char_events=False, drop_events=None,
                 no_icon=None, game_over_char=None, extras=None, image_from=None, reverse_ties=False):
        self.folder = folder            # songs/<folder> del mod
        self.name = name                # nombre aqui (formatToSongPath del titulo)
        self.title = title
        self.stage = stage              # escenario aqui
        self.stage_xml = stage_xml      # data/stages/<x>.xml del mod
        self.characters = characters    # {personaje del mod: (nombre aqui, hueco, va de jugador en Psych)}
        self.max_zoom = max_zoom        # zoom maximo de camGame en la cancion (reduccion de texturas)
        self.extra_rename = extra_rename or {}
        self.player_line = player_line
        self.opponent_line = opponent_line
        self.gf = gf
        # --- opcionales (Cataclysm); sin ellos, como Ultra Field y Mondaylovania
        self.char_zoom = char_zoom or {}    # {personaje del mod: zoom maximo al que se ve} (si no, max_zoom)
        self.stage_zoom = stage_zoom or {}  # {sprite del XML: zoom maximo al que se ve} (si no, max_zoom en atlas y nada)
        self.note_skin = note_skin          # piel de flechas del escenario (noteSkin del XML)
        self.splash = splash                # chispazos propios: {'skin': data/splashes/<skin>.xml del mod, 'out': nombre}
        self.hide_gf = hide_gf              # None = segun el XML (si tiene <gf>)
        self.preload = preload or []        # imagenes (images/...) que LoadingState carga antes de empezar
        self.week_icon = week_icon          # icono del mod para Freeplay si meta.json no trae
        self.all_char_events = all_char_events  # todos los "Change Character" como CNE (los hace el escenario)
        self.drop_events = drop_events or []    # [(ms, nombre, parametros)] que se quitan del chart
        self.no_icon = set(no_icon or [])   # personajes sin icono de HUD (el del game over)
        self.game_over_char = game_over_char  # gameOverChar del chart (personaje aqui)
        self.extras = extras                # funcion(song) con lo propio de la cancion (videos, sonidos...)
        # {personaje del mod: cancion aqui}: el JSON usa los atlas ya portados de images/characters/<cancion>/ (sin copiarlos)
        self.image_from = image_from or {}
        # los eventos del mismo instante, del ultimo al primero, como los lanza Codename (Mondaylovania, 81,3 s: dos "Camera
        # Bop" a la vez y se queda el que el chart trae primero). Las otras tres no tienen ninguno que choque
        self.reverse_ties = reverse_ties


SONG_LIST = [
    # Ultra Field: zoom 0.8 del escenario, +0.9 al empezar (1.7, vuelve en 248 pasos), +0.3 de "Add Camera Zoom" y
    # bops de hasta 2.6 x 0.015: hasta unos 1.75.
    Song('ultra field', 'ultra-field', 'Ultra Field', 'gorefield-ultrasansfield', 'ultrasansfield',
         {'ultrafield': ('ultra-field-sansfield', 'dad', False), 'bf-black2': ('ultra-field-bf', 'boyfriend', True)},
         1.75),
    # Mondaylovania: "Change Stage Zoom" lleva el zoom del rival a 1.5 al principio (y "Add Camera Zoom" +0.08/0.2),
    # la GF a 1.1 y el final a 1.2: hasta unos 1.6.
    Song('mondaylovania', 'mondaylovania', 'Mondaylovania', 'gorefield-sans', 'sans',
         {'sansfield-black': ('mondaylovania-sansfield', 'dad', False), 'bf-black': ('mondaylovania-bf', 'boyfriend', True),
          'gf-black': ('mondaylovania-gf', 'girlfriend', False)},
         1.6, extra_rename={2: 'gf'}, gf='mondaylovania-gf', reverse_ties=True),
    # Cataclysm: zoom del escenario 0.33 (BF 0.44), 0.7 en las fases 3 y 5, 0.9/1.2 en la 2, hasta 1.6 con los angeles,
    # y al entrar en cada fase la camara viene de 1.4-1.75 mientras se va el negro: todo lo que se ve a escala >= 1 se
    # queda como esta. Los dos primeros de cada hueco son los del principio (player1/player2 del chart).
    Song('cataclysm', 'cataclysm', 'Cataclysm', 'gorefield-god', 'god', {
        'jippi': ('cataclysm-jippi', 'dad', False),
        'god-nermal': ('cataclysm-nermal', 'boyfriend', True),
        'godfield-alto': ('cataclysm-godfield-alto', 'dad', False),
        'god-gorefield-phase-0': ('cataclysm-gorefield', 'dad', False),
        'god-jon-player': ('cataclysm-jon', 'boyfriend', True),
        'god-lasagnacat': ('cataclysm-lasagnacat', 'dad', False),
        'god-lasagnaboy': ('cataclysm-lasagnaboy', 'boyfriend', True),
        'god-sansfield': ('cataclysm-sansfield', 'dad', False),
        'god-novio-negro': ('cataclysm-bf', 'boyfriend', True),
        'god-ultragodfield-fall': ('cataclysm-ultragodfield-fall', 'dad', False),
        'god-nermal-fall': ('cataclysm-nermal-fall', 'boyfriend', True),
        'nermal-messiah-trans': ('cataclysm-messiah-trans', 'boyfriend', True),
        'god-ultragodfield': ('cataclysm-ultragodfield', 'dad', False),
        'nermal-messiah-player': ('cataclysm-messiah', 'boyfriend', True),
        'nermal-messiah-end': ('cataclysm-messiah-end', 'boyfriend', True),
        'angelgarfield': ('cataclysm-angel', 'dad', False),
        'angelgarfield2': ('cataclysm-angel2', 'dad', False),
        'angelgarfieldflip': ('cataclysm-angel-flip', 'dad', False),
        'angelgarfieldflip2': ('cataclysm-angel-flip2', 'dad', False),
        'godnermaldeath': ('cataclysm-death', 'boyfriend', True),  # gameOverChar de todos los BF de la cancion
    }, 1.6,
        extra_rename={2: 'cataclysm-angel', 3: 'cataclysm-angel2', 4: 'cataclysm-angel-flip', 5: 'cataclysm-angel-flip2'},
        # fase 5: forceDefaultCamZoom a 0.7 (+ bops de 2.3 x 0.015): nermal-fall y la crucifixion se ven a <= 0.75
        char_zoom={'god-nermal-fall': 0.75, 'nermal-messiah-trans': 0.75},
        # fase 1: zoom 0.33-0.49; los fundidos a 0.7/1.2 van con el fondo a 0.15 o con mas de medio negro encima
        stage_zoom={'BG': 0.77, 'BG2': 0.77, 'ALO': 0.77, 'ALO2': 0.77, 'viento': 0.75, 'RAYO_DIVISOR': 0.75},
        note_skin='god', splash={'skin': 'gorefield_god', 'out': 'god'},
        hide_gf=True, week_icon='GODFIELD_TRUE_FORM', all_char_events=True,
        drop_events=[(105800, 'Play Animation', [0, 'transition'])],
        no_icon=['godnermaldeath'], game_over_char='cataclysm-death',
        preload=['gorefield/stages/god/BG_GOD', 'gorefield/stages/god/ANGEL_BG', 'gorefield/stages/god/ALO',
                 'gorefield/stages/god/black_vignette', 'gorefield/icons/1_FORM_GODFIELD', 'gorefield/icons/NERMAL_GODFIELD'],
        extras=lambda song: port_cataclysm_extras(song)),
    # Cat Patella: zoom del escenario 0.55 (+0.6 al empezar, bajo el negro que se va), rival y BF 0.55-0.8, Jon hasta 1.2
    # (+0.4 en el paso 944) y BF 1.15 al final (paso 1136, ya bf-black), con bops de hasta 2.4 x 0.015: hasta unos 1.25.
    # bf-sb solo se ve hasta los 80 s (BF a 0.6-0.65 y bops): a 0.75 no pierde nada.
    Song('cat patella', 'cat-patella', 'Cat Patella', 'gorefield-patella', 'patella', {
        'sansfield': ('cat-patella-sansfield', 'dad', False),
        'bf-sb': ('cat-patella-bf', 'boyfriend', True),
        'jon-black': ('cat-patella-jon', 'girlfriend', False),
        'sansfield-black': ('cat-patella-sansfield-black', 'dad', False),
        'bf-black': ('cat-patella-bf-black', 'boyfriend', True),  # gameOverChar de bf-sb
    }, 1.3, extra_rename={2: 'gf'}, gf='cat-patella-jon', char_zoom={'bf-sb': 0.75},
        image_from={'sansfield-black': 'mondaylovania', 'bf-black': 'mondaylovania'},
        game_over_char='cat-patella-bf-black', extras=lambda song: port_cat_patella_extras(song)),
]

#: Game over por personaje del mod (data/states/GameOverSubstate.hx: la camara va a x/y del personaje + esto, con ese
#: zoom; stage_gameovers.hx: el sonido). bf-black y bf-black2 usan "snapCam" (la camara salta, sin deslizarse).
GAME_OVERS = {
    'bf-black': {'camera': [170, 500], 'zoom': 0.7, 'snap': True, 'sound': 'gorefield/gameover_sansfield'},
    'bf-black2': {'camera': [100, 400], 'zoom': 0.7, 'snap': True, 'sound': 'gorefield/gameover_sansfield'},
    # Cataclysm: el sonido de Godfield solo lo ponia stage_gameovers.hx con god-nermal (ver CataclysmStage)
    'godnermaldeath': {'camera': [530, 900], 'zoom': 0.75, 'snap': True, 'sound': 'gorefield/gameover_god'},
}


# ------------------------------------------------------------------ personajes
def icon_entry(xml_root, icon_key):
    """Lo que ui_healthbar.hx lee del XML del personaje para su icono."""
    att = xml_root.attrib
    return {
        'icon': icon_key,
        'animated': att.get('animatedIcon') == 'true',
        'losing': 'noLosingIcon' not in att,
        'scale': float(att.get('iconScale', 1)),
        'offset': [float(att.get('iconoffsetx', 0)), float(att.get('iconoffsety', 0))],
        'antialiasing': att.get('antialiasing') != 'false',
    }


def port_icon(mod_icon):
    """Icono del mod -> images/gorefield/icons/<icono> (tal cual, para el HUD) y images/icons/icon-gorefield-<slug>.png
    (dos fotogramas iguales en ancho, el formato de Psych: Freeplay, editor de personajes). Devuelve el nombre de Psych."""
    base = src('images', 'icons', mod_icon)
    psych = 'gorefield-' + slug(mod_icon.replace('icon-', ''))
    copy(base + '.png', 'images/gorefield/icons/%s.png' % mod_icon)
    out = dst('images/icons/icon-%s.png' % psych)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    if os.path.exists(base + '.xml'):  # animado: primer fotograma de idle y de losing, cada uno en su celda
        cn.copy_xml(base + '.xml', dst('images/gorefield/icons/%s.xml' % mod_icon), mod_icon + '.png')
        copied.append(dst('images/gorefield/icons/%s.xml' % mod_icon))
        sheet = Image.open(base + '.png').convert('RGBA')
        cells = []
        for prefix in ('idle', 'losing'):
            sub = next((s for s in tf.read_sparrow(base + '.xml') if s['name'].startswith(prefix)), None)
            if sub is None:
                sub = tf.read_sparrow(base + '.xml')[0]
            x, y, w, h = (int(float(sub[k])) for k in ('x', 'y', 'width', 'height'))
            fw, fh = int(float(sub.get('frameWidth', w))), int(float(sub.get('frameHeight', h)))
            frame = Image.new('RGBA', (fw, fh), (0, 0, 0, 0))
            frame.paste(sheet.crop((x, y, x + w, y + h)), (-int(float(sub.get('frameX', 0))), -int(float(sub.get('frameY', 0)))))
            cells.append(frame)
        cw, ch = max(c.size[0] for c in cells), max(c.size[1] for c in cells)
        cw = max(cw, ch)  # Psych reparte el ancho entre round(ancho / alto) fotogramas
        out_img = Image.new('RGBA', (cw * 2, ch), (0, 0, 0, 0))
        for i, cell in enumerate(cells):
            out_img.paste(cell, (i * cw + (cw - cell.size[0]) // 2, (ch - cell.size[1]) // 2))
        out_img.save(out)
    else:
        cn.copy_file(base + '.png', out)
    copied.append(out)
    return psych


def port_characters(song, stage):
    names = []
    # data/events/Change Character.hx del mod guarda los iconos por nombre de icono: el primer personaje con ese icono
    # decide como se ve (nermal-messiah-trans no dice animatedIcon, pero sale el animado de god-nermal)
    first_icon = {}
    for mod_name, (new_name, slot_name, psych_player) in song.characters.items():
        xml = src('data', 'characters', mod_name + '.xml')
        root = ET.parse(xml).getroot()
        slot = stage['slots'][slot_name]
        mod_icon = root.get('icon', mod_name)
        psych_icon = 'face' if mod_name in song.no_icon else port_icon(mod_icon)
        zoom = song.char_zoom.get(mod_name, song.max_zoom)
        factor = tf.fit_factor(float(root.get('scale', 1)) * slot['scale'][0], zoom, SCREEN_SCALE)
        other = song.image_from.get(mod_name)
        if other is not None:
            # atlas de otra cancion ya portada (solo recortados: factor 1); aqui solo el JSON con el hueco de esta
            missing = [s for s in cn.character_sheets(root, mod_name)
                       if not os.path.exists(dst('images/characters/%s/%s.png' % (other, s)))]
            if missing:
                raise SystemExit('%s: faltan los atlas %s de %s (porta antes --only=%s)' % (song.title, missing, other, other))
            data, info = cn.convert_character(
                xml, src('images', 'characters'), image_prefix='characters/%s/' % other, slot=slot,
                psych_player=psych_player, icon_names={mod_icon: psych_icon}, texture_factor=1.0, out_images_dir=None)
        else:
            data, info = cn.convert_character(
                xml, src('images', 'characters'), image_prefix='characters/%s/' % song.name, slot=slot,
                psych_player=psych_player, icon_names={mod_icon: psych_icon}, texture_factor=factor,
                out_images_dir=os.path.join(SHARED, 'images'))
        write_json('characters/%s.json' % new_name, data)
        for sheet, fit in info['texture']:
            copied.append(dst('images/characters/%s/%s.png' % (song.name, sheet)))
            copied.append(dst('images/characters/%s/%s.xml' % (song.name, sheet)))
            line = tf.describe('%s/%s' % (song.name, sheet), fit)
            if line not in report:  # los 4 angeles comparten atlas
                report.append(line)
        if mod_name not in song.no_icon:
            if mod_icon not in first_icon:
                first_icon[mod_icon] = icon_entry(root, 'gorefield/icons/' + mod_icon)
            icons[new_name] = first_icon[mod_icon]
        if mod_name in GAME_OVERS:
            gameovers[new_name] = GAME_OVERS[mod_name]
        names.append(new_name)
    return names


# ------------------------------------------------------------------ chart
def event_hook(names, player, opponent, all_lines=False, drop=None):
    """"Change Character" de Gorefield ([strumline, personaje]): el de BF y el rival pasa al de Psych
    (codename.character_change_hook); el de las strumlines extra se queda como "CNE Change Character" con el nombre del
    personaje ya traducido (lo hace GorefieldStage.changeLineCharacter). Lo demas, "CNE <nombre>" con sus parametros.
    all_lines: tambien los de BF y el rival como "CNE Change Character" (Psych no los precarga: lo hace el escenario).
    drop: [(ms, nombre, parametros)] que se quitan (con 1 ms de margen)."""
    def dropped(e):
        return any(abs(e['time'] - t) <= 1 and e['name'] == n and list(e['params'])[:len(p)] == p for t, n, p in drop or [])

    def other(e):
        if e['name'] == 'Change Character' and len(e['params']) >= 2:
            params = list(e['params'])
            params[1] = names.get(params[1], params[1])
            return cn.default_event(dict(e, params=params))
        return None
    hook = cn.character_change_hook(names, player, opponent, other=other)

    def full(e):
        if dropped(e):
            return []
        if all_lines:
            out = other(e)
            if out is not None:
                return out
        return hook(e)
    return full


def port_chart(song):
    song_dir = src('songs', song.folder)
    chart, events, meta = cn.load_chart(song_dir, 'hard')
    if song.reverse_ties:
        events.reverse()
        events.sort(key=lambda e: e['time'])
    length = cn.probe(os.path.join(song_dir, 'song', 'Inst.ogg'))['duration'] * 1000
    names = {mod: new for mod, (new, _, _) in song.characters.items()}
    player1 = next(new for mod, (new, slot, pl) in song.characters.items() if pl)
    player2 = next(new for mod, (new, slot, pl) in song.characters.items() if slot == 'dad')
    # flechas del escenario (con sus colores: GorefieldStage les quita el tinte RGB y deja el de los chispazos)
    extra = {'arrowSkin': 'gorefield/notes/' + NOTE_SKINS[song.note_skin]}
    if song.splash:
        extra['splashSkin'] = 'gorefield/splashes/' + song.splash['out']
    if song.game_over_char:
        extra['gameOverChar'] = song.game_over_char
    out, extras, stats = cn.convert_chart(
        chart, events, song=song.title, player=song.player_line, opponent=song.opponent_line, bpm=meta.get('bpm', 100),
        stage=song.stage, player1=player1, player2=player2, gf=song.gf or 'gf', speed=chart.get('scrollSpeed'),
        event_hook=event_hook(names, song.player_line, song.opponent_line, song.all_char_events, song.drop_events),
        # los eventos de despues del final no hacen nada (en Mondaylovania hay hasta el segundo 271 de 188)
        end_time=length, extra=extra)
    write_json('data/%s/%s-hard.json' % (song.name, song.name), out)
    path = dst('data/%s/extra-singers.json' % song.name)
    if cn.write_extra_singers(path, extras, song.extra_rename):
        copied.append(path)
    # rotulo del principio (intro_title_cards.hx): la imagen pasa a images/gorefield/title-cards/<cancion>
    card_path = os.path.join(song_dir, 'intro-title-card.json')
    if os.path.exists(card_path):
        card = cn.read_json(card_path)
        copy(src('images', 'intro-title-cards', card['image'] + '.png'), 'images/gorefield/title-cards/%s.png' % song.name)
        card['image'] = 'gorefield/title-cards/' + song.name
        write_json('data/%s/intro-title-card.json' % song.name, card)
    cn.convert_audio(os.path.join(song_dir, 'song', 'Inst.ogg'), os.path.join(SONGS, song.name, 'Inst.ogg'))
    cn.convert_audio(os.path.join(song_dir, 'song', 'Voices.ogg'), os.path.join(SONGS, song.name, 'Voices.ogg'))
    copied.extend([os.path.join(SONGS, song.name, 'Inst.ogg'), os.path.join(SONGS, song.name, 'Voices.ogg')])
    return stats, out


def port_stage(song, stage):
    def pos(slot):
        s = stage['slots'][slot]
        return [s['x'], s['y']]
    root = stage['root']
    has_gf = any(node.tag in ('girlfriend', 'gf') for node in root)
    data = {
        'directory': '', 'defaultZoom': stage['zoom'], 'isPixelStage': False, 'stageUI': 'normal',
        'hide_girlfriend': (not has_gf) if song.hide_gf is None else song.hide_gf,
        'boyfriend': pos('boyfriend'), 'opponent': pos('dad'), 'girlfriend': pos('girlfriend'),
        'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1,
    }
    if song.preload:  # LoadingState las carga en hilos antes de empezar
        data['preload'] = {'images/' + key: -1 for key in song.preload}
    write_json('stages/%s.json' % song.stage, data)
    # sprites del XML (los coloca el escenario en Haxe): carpeta stages/patella/ del mod
    folder = root.get('folder', '')
    resized = {}  # imagenes sueltas reducidas: su tamano original (el escenario compensa escala y offset)
    for node in root:
        sprite = node.get('sprite')
        if node.tag != 'sprite' or not sprite:
            continue
        base = src('images', *(folder + sprite).split('/'))
        key = 'gorefield/%s%s' % (folder, sprite)
        scale = float(node.get('scale', 1))
        if os.path.exists(base + '.xml'):  # atlas animado (bones): se recorta lo que no se usa
            zoom = song.stage_zoom.get(node.get('name'), song.max_zoom)
            info = tf.fit_sparrow(base + '.png', base + '.xml', dst('images/%s.png' % key), dst('images/%s.xml' % key),
                                  tf.fit_factor(scale if song.stage_zoom else 1, zoom, SCREEN_SCALE))
            copied.extend([dst('images/%s.png' % key), dst('images/%s.xml' % key)])
            line = tf.describe(key, info)
            if line not in report:  # ALO y ALO2 son el mismo atlas
                report.append(line)
        elif node.get('name') in song.stage_zoom:
            factor = tf.fit_factor(scale, song.stage_zoom[node.get('name')], SCREEN_SCALE)
            info = tf.fit_image(base + '.png', dst('images/%s.png' % key), factor)
            copied.append(dst('images/%s.png' % key))
            report.append(tf.describe(key, info))
            if info['factor'] < 1:
                resized[key] = list(info['before'])
        else:
            copy(base + '.png', 'images/%s.png' % key)
    if song.stage_zoom:
        write_json('data/%s/stage-textures.json' % song.name, resized)


# ------------------------------------------------------------------ piezas comunes
def remap_type_atlas(src_png, src_xml, rel_png, rel_xml):
    """Atlas de un tipo de nota que solo trae la punta ("blue arrow LEFT", "orange arrow up"...) -> nombres de Psych
    (purple0000, blue0000, green0000, red0000), para cargarlo con note.texture."""
    colors = {'left': 'purple', 'down': 'blue', 'up': 'green', 'right': 'red'}
    subs = tf.read_sparrow(src_xml)
    for sub in subs:
        m = re.match(r'.*?\b(left|down|up|right)\s*(\d*)$', sub['name'], re.I)
        if m:
            sub['name'] = colors[m.group(1).lower()] + (m.group(2) or '0000')
    copy(src_png, rel_png)
    tf.write_sparrow(dst(rel_xml), os.path.basename(rel_png), subs)
    copied.append(dst(rel_xml))


def port_ratings():
    """Los carteles de acierto del mod (Lasagna, Pooky, Nermal, Jon; las cifras y "combo" son las de siempre) y la chispa por defecto del motor
    (splashSkin="default" de los escenarios de Sansfield), que esta en assets/ y no en el mod (29/12/2026)."""
    for name in ('sick', 'good', 'bad', 'shit'):
        copy(src('images', 'game', 'score', name + '.png'), 'images/gorefield/score/%s.png' % name)
    port_splash('default', 'default', 'sans', os.path.join(os.path.dirname(os.path.dirname(SRC)), 'assets'))


def port_common():
    img = lambda *p: src('images', *p)  # noqa: E731
    # barra de vida (ui_healthbar.hx): marco por color del escenario (healthBarColor) y los dos rellenos
    for name in ('healthbar_gray', 'healthbar_orange', 'healthbar_green', 'filler_left', 'filler_right'):
        copy(img('game', 'healthbar', name + '.png'), 'images/gorefield/healthbar/%s.png' % name)
    # pausa (data/states/PauseSubState.hx)
    for name, out in (('RESUME', 'resume'), ('RESTART', 'restart'), ('controls', 'controls'), ('OPTIONS', 'options'),
                      ('EXIT', 'exit'), ('GOREFIELD_PAUSE', 'garfield')):
        copy(img('game', 'pause', name + '.png'), 'images/gorefield/pause/%s.png' % out)
    port_ratings()
    cn.copy_file(src('fonts', 'Harbinger_Caps.otf'), os.path.join(FONTS, 'Harbinger_Caps.otf'))
    copied.append(os.path.join(FONTS, 'Harbinger_Caps.otf'))
    # pieles de flechas (stage_noteSkins.hx: noteSkin del escenario; Change Strum Skin) y tipos de nota
    for mod_name, out in NOTE_SKINS.items():
        copy(img('game', 'notes', mod_name + '.png'), 'images/gorefield/notes/%s.png' % out)
        cn.copy_xml(img('game', 'notes', mod_name + '.xml'), dst('images/gorefield/notes/%s.xml' % out), out + '.png')
        copied.append(dst('images/gorefield/notes/%s.xml' % out))
    for mod_name, out in NOTE_TYPES.items():
        remap_type_atlas(img('game', 'notes', 'types', mod_name + '.png'), img('game', 'notes', 'types', mod_name + '.xml'),
                         'images/gorefield/notes/types/%s.png' % out, 'images/gorefield/notes/types/%s.xml' % out)
    # shaders (glow.frag no compila en GLSL estricto: "float quality = 4;" y max(..., 1) con enteros)
    for name in ('glow', 'chromaticWarp', 'warp', 'drunk'):
        text = open(src('shaders', name + '.frag'), encoding='utf-8-sig').read()
        if name == 'glow':
            text = text.replace('float quality = 4;', 'float quality = 4.0;')
            text = text.replace('(directions - 1.0), 1)', '(directions - 1.0), 1.0)')
        path = dst('shaders/gorefield-%s.frag' % name)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(text)
        copied.append(path)
    # sonidos y musica: notas Blue/Orange, menu, game over de Sansfield (stage_gameovers.hx, sans.hx)
    for source, out in ((('sounds', 'mechanics', 'Arrow_Sansfield_Sound.ogg'), 'sounds/gorefield/arrow_sansfield.ogg'),
                        (('sounds', 'menu', 'scrollMenu.ogg'), 'sounds/gorefield/scrollMenu.ogg'),
                        (('sounds', 'gameOverSFXsansfield.ogg'), 'sounds/gorefield/gameover_sansfield.ogg'),
                        (('music', 'breakfast.ogg'), 'music/gorefield/breakfast.ogg'),
                        (('music', 'gameOvers', 'sansfield', 'gameover_sansfield_loop.ogg'), 'music/gorefield/gameover_sansfield_loop.ogg'),
                        # Psych toca el sonido de reintentar con Paths.music
                        (('sounds', 'gameOvers', 'sansfield', 'gameover_sansfield_end.ogg'), 'music/gorefield/gameover_sansfield_end.ogg')):
        how = cn.convert_audio(src(*source), dst(out))
        copied.append(dst(out))
        if how != 'copiado':
            report.append('%s: %s a OGG Vorbis' % ('/'.join(source), how))


def week_entry(song):
    meta = cn.read_json(src('songs', song.folder, 'meta.json'))
    color = meta.get('color', '#6967e6').lstrip('#')
    icon = 'gorefield-' + slug(meta.get('icon', song.week_icon or 'face').replace('icon-', ''))
    return [song.title, icon, [int(color[i:i + 2], 16) for i in (0, 2, 4)]]


def port_week(songs, names, stages):
    week = dst('weeks/fp_gorefield.json')
    if ONLY is not None and os.path.exists(week):
        # con --only no se quitan las demas canciones: se anade o se actualiza la suya, en el orden de SONG_LIST
        data = cn.read_json(week)
        by_title = {entry[0]: entry for entry in data.get('songs', [])}
        for song in songs:
            by_title[song.title] = week_entry(song)
        order = [s.title for s in SONG_LIST]
        data['songs'] = sorted(by_title.values(), key=lambda e: order.index(e[0]) if e[0] in order else len(order))
        write_json('weeks/fp_gorefield.json', data)
        return
    entries = [week_entry(song) for song in songs]
    write_json('weeks/fp_gorefield.json', {
        'songs': entries,
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': 'Gorefield',
        'weekBefore': '',
        'weekName': 'Gorefield',
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    })


# ------------------------------------------------------------------ Cataclysm
#: Videos de songs/cataclysm/scripts/song_events.hx (VideoHandler.load): nombre del mod -> assets/videos/cataclysm/<x>
CATACLYSM_VIDEOS = (('GODFIELD_INTRO', 'intro'), ('CINEMATIC_LAYER', 'cinematic-1'), ('GODFIELD_CINEMATIC_2', 'cinematic-2'))


def video_info(path):
    """(ancho, alto, fps) del primer flujo de video."""
    r = cn._run([cn.FFPROBE, '-v', 'error', '-select_streams', 'v:0', '-show_entries', 'stream=width,height,r_frame_rate',
                 '-of', 'json', path])
    stream = (json.loads(r.stdout or '{}').get('streams') or [{}])[0]
    num, _, den = str(stream.get('r_frame_rate', '60/1')).partition('/')
    fps = float(num) / float(den or 1) if float(den or 1) else 60.0
    return int(stream.get('width', 0)), int(stream.get('height', 0)), fps


def port_video(source, out_rel):
    """Un video a assets/videos/<out_rel>.mp4: si pasa de 720p se recodifica a 1280x720 (como mucho a 60 fps); si no,
    se copia tal cual (recodificarlo solo perderia calidad)."""
    out = os.path.join(ROOT, 'assets', 'videos', *out_rel.split('/')) + '.mp4'
    width, height, fps = video_info(source)
    if height > 720:
        before, after = cn.reencode_video(source, out, 1280, 720, int(round(min(fps, 60))))
        report.append('video %s: %dx%d -> 1280x720 (%.1f -> %.1f MB)' % (out_rel, width, height, before / 1048576, after / 1048576))
    else:
        cn.copy_file(source, out)
        report.append('video %s: %dx%d a %g fps, copiado tal cual (%.1f MB)' % (out_rel, width, height, fps,
                                                                              os.path.getsize(out) / 1048576))
    copied.append(out)


def fix_particles_shader(text):
    """particles.frag del mod -> GLSL estricto: mat2x2 -> mat2, 1-x -> 1.0-x, bucles con un maximo fijo y break (los
    limites con uniform int / parametro no valen en GLSL ES 1.0) y variables sin iniciar."""
    text = text.replace('mat2x2(', 'mat2(')
    text = text.replace('vec2(uv.x, 1-uv.y)', 'vec2(uv.x, 1.0 - uv.y)')
    text = text.replace('vec3 particles = vec3(0);', 'vec3 particles = vec3(0.0);')
    text = text.replace('    vec2 offset;\n', '    vec2 offset = vec2(0.0);\n')
    text = text.replace('for (int i = 0; i < layers; i++)\n    {',
                        'for (int i = 0; i < MAX_LAYERS; i++)\n    {\n        if (i >= layers) break;')
    text = text.replace('#define PI 3.1415927', '#define MAX_LAYERS 16\n#define PI 3.1415927')
    for bad in ('mat2x2', ' < layers;', '1-uv'):
        if bad in text:
            raise SystemExit('particles.frag: no se pudo arreglar "%s"' % bad)
    return text


def port_splash(skin, out, strum_skin=None, base_dir=None):
    """data/splashes/<skin>.xml del mod (sprite, alpha y un <anim> por flecha) -> images/gorefield/splashes/<out>.png/.xml
    y el .json de Psych 1.0 (objects/NoteSplash.hx). Offsets: Codename centra el chispazo en la flecha y le resta el x/y
    del <anim>; Psych lo pone en (flecha - 0.95 * 112, flecha - 112) y le resta (10, 10) + el offset del json. La flecha
    mide su fotograma estatico (arrowLEFT...) x 0.7. El alpha del mod va en el json ("modAlpha", lo aplica el escenario).
    `strum_skin`: la piel (nombre del mod) con que se miden las flechas; `base_dir`: assets/ del motor en vez del mod."""
    where = src if base_dir is None else lambda *parts: os.path.join(base_dir, *parts)
    root = ET.parse(where('data', 'splashes', skin + '.xml')).getroot()
    sprite = root.get('sprite')
    base = where('images', *sprite.split('/'))
    rel = 'images/gorefield/splashes/%s' % out
    copy(base + '.png', rel + '.png')
    cn.copy_xml(base + '.xml', dst(rel + '.xml'), out + '.png')
    copied.append(dst(rel + '.xml'))
    subs = tf.read_sparrow(base + '.xml')
    strum_subs = tf.read_sparrow(src('images', 'game', 'notes', (strum_skin or NOTE_SKINS_SRC[out]) + '.xml'))
    statics = ('arrowLEFT', 'arrowDOWN', 'arrowUP', 'arrowRIGHT')
    colors = ('purple', 'blue', 'green', 'red')
    animations = {}
    for strum in root.findall('strum'):
        data = int(strum.get('id'))
        for k, anim in enumerate(strum.findall('anim')):
            prefix = anim.get('anim')
            frame = next(s for s in subs if s['name'].startswith(prefix))
            fw, fh = tf._frame_size(frame)
            arrow = next(s for s in strum_subs if s['name'].startswith(statics[data]))
            sw, sh = (v * 0.7 for v in tf._frame_size(arrow))
            ax, ay = float(anim.get('x', 0)), float(anim.get('y', 0))
            name = colors[data] + ('' if k == 0 else str(k + 1))
            fps = int(float(anim.get('fps', 24)))
            animations[name] = {
                'noteData': data + 4 * k, 'prefix': prefix, 'name': name, 'indices': [], 'fps': [fps, fps],
                'offsets': [round((fw - sw) / 2 + ax - 0.95 * 112 - 10, 2), round((fh - sh) / 2 + ay - 112 - 10, 2)],
            }
    write_json(rel + '.json', {'animations': animations, 'allowRGB': False, 'allowPixel': False, 'scale': 1,
                               'modAlpha': float(root.get('alpha', 1))})


#: Piel de flechas aqui -> nombre en images/game/notes/ del mod (para medir las flechas al colocar los chispazos)
NOTE_SKINS_SRC = {v: k for k, v in NOTE_SKINS.items()}


def port_cataclysm_extras(song):
    for name, out in CATACLYSM_VIDEOS:
        port_video(src('videos', name + '.mp4'), 'cataclysm/' + out)
    # game over (stage_gameovers.hx / god.hx): sonido de god-nermal, musica (BPM 81 en su .ini) y reintentar (Psych lo
    # toca con Paths.music)
    for source, out in ((('sounds', 'gameOverSFXgod.ogg'), 'sounds/gorefield/gameover_god.ogg'),
                        (('music', 'gameOvers', 'godfield', 'gameover_godfield_loop.ogg'), 'music/gorefield/gameover_godfield_loop.ogg'),
                        (('sounds', 'gameOvers', 'godfield', 'gameover_godfield_end.ogg'), 'music/gorefield/gameover_godfield_end.ogg')):
        how = cn.convert_audio(src(*source), dst(out))
        copied.append(dst(out))
        if how != 'copiado':
            report.append('%s: %s a OGG Vorbis' % ('/'.join(source), how))
    path = dst('shaders/gorefield-particles.frag')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(fix_particles_shader(open(src('shaders', 'particles.frag'), encoding='utf-8-sig').read()))
    copied.append(path)
    port_splash(song.splash['skin'], song.splash['out'])


# ------------------------------------------------------------------ Cat Patella
def fix_saturation_shader(text):
    """saturation.frag: enteros sueltos (vec3(sat, 0, 0), mat4(..., 0, ..., 1)) a float, para GLSL estricto."""
    return re.sub(r'(?<![\w.])(\d+)(?![\w.])', r'\1.0', text)


def port_cat_patella_extras(song):
    path = dst('shaders/gorefield-saturation.frag')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(fix_saturation_shader(open(src('shaders', 'saturation.frag'), encoding='utf-8-sig').read()))
    copied.append(path)


def merge_json(rel, values):
    """data/gorefield/*.json comparten las canciones (y Cataclysm): se mezclan con lo que ya hubiera."""
    path = dst(rel)
    old = cn.read_json(path) if os.path.exists(path) else {}
    old.update(values)
    write_json(rel, dict(sorted(old.items())))


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No existe la carpeta del mod: ' + SRC)
    songs = [s for s in SONG_LIST if ONLY is None or s.name == ONLY]
    if not songs:
        raise SystemExit('Cancion desconocida: %s (hay: %s)' % (ONLY, ', '.join(s.name for s in SONG_LIST)))
    port_common()
    all_names, stages = [], []
    for song in songs:
        stage = cn.read_stage(src('data', 'stages', song.stage_xml + '.xml'))
        names = port_characters(song, stage)
        stats, chart = port_chart(song)
        port_stage(song, stage)
        if song.extras is not None:
            song.extras(song)
        all_names += names
        stages.append(song.stage)
        print('%s: %d notas (%s), %d eventos (%d descartados tras el final), BPM %s, velocidad %s, %d secciones' % (
            song.title, stats['notes'], ', '.join('%s %d' % kv for kv in sorted(stats['types'].items())) or 'sin tipos',
            stats['events'], stats['skipped_events'], stats['bpm_changes'], chart['speed'], stats['sections']))
    merge_json('data/gorefield/icons.json', icons)
    merge_json('data/gorefield/gameover.json', gameovers)
    port_week(songs, all_names, stages)
    for stage in stages:
        cn.add_to_list(os.path.join(LISTS, 'data', 'stageList.txt'), stage)
    for name in all_names:
        cn.add_to_list(os.path.join(LISTS, 'data', 'characterList.txt'), name)
    for line in report:
        print('  ' + line)
    total = sum(os.path.getsize(p) for p in set(copied) if os.path.exists(p))
    print('%d archivos, %.1f MB' % (len(set(copied)), total / 1048576))


if __name__ == '__main__':
    main()
