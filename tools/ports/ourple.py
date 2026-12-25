"""Importa a Freeplay las canciones de Vs Ourple Guy (motor propio sobre Psych 0.6, VsOurpleGuy.exe).

Uso:  python tools/ports/ourple.py [carpeta del mod] [cancion ...]
      (por defecto <MODS>/vs-ourple-guy (antes ourple) y las cinco canciones)

Canciones: Lore, Midnight, Dismantle, Terminated y Bite (semana fp_ourple, solo Freeplay).
Todo va directo a las carpetas del juego (nada en mods/):
  assets/base_game/shared/data/<cancion>/     chart (<cancion>-hard.json), songcard.json y scripts de la cancion
                                              (los eventos propios del mod van aqui como event-*.lua, no en custom_events/)
  assets/base_game/shared/characters/         personajes (+ su .lua si lo tenian)
  assets/base_game/shared/stages/             ourple-<escenario>.json + .lua
  assets/base_game/shared/images/ourple/      personajes, escenarios, HUD (hud/) y las flechas normales del mod (Bite)
  assets/base_game/shared/images/pixelUI/ourple/  flechas pixel del mod (NOTE_assets, NOTE_assetsENDS)
  assets/base_game/shared/images/ourpleUI/    calificaciones y numeros: pixel (stageUI "ourple-pixel", <nombre>-pixel.png)
                                              y normales (stageUI "ourple", solo Bite)
  assets/base_game/shared/images/icons/       icon-ourple-*.png
  assets/base_game/shared/sounds/ourple/, music/ourple/, shaders/ourple-*.frag
  assets/base_game/songs/<cancion>/           Inst.ogg y Voices.ogg
  assets/videos/ourple/                       video de Dismantle
  assets/fonts/ourple-*.ttf/otf

Lo que el mod tenia compilado en el exe (HUD pixel, eventos PlayVideoSprite, tweenZoom, setNotePosition,
dismantledShader, beatsPerZoom) lo hace source/states/stages/OurpleStage.hx.

Cambios respecto al mod:
  - Escenarios con prefijo ourple- y rutas de imagen bajo ourple/; sonidos en sounds/ourple/.
  - Lua de Psych 0.6 adaptado a Psych 1.0 (clases con paquete, camFollowPos -> camFollow...).
  - Sin las versiones "-png" de Lore y Bite.
Es idempotente: se puede volver a ejecutar.
"""
import json
import os
import re
import shutil
import sys

from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = mod_dir('ourple')
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS_DIR = os.path.join(ROOT, 'assets', 'base_game', 'songs')
VIDEOS = os.path.join(ROOT, 'assets', 'videos')
FONTS = os.path.join(ROOT, 'assets', 'fonts')
LISTS = os.path.join(ROOT, 'assets', 'shared')  # weekList / stageList / characterList

WEEK = 'fp_ourple'
# iconos del mod -> nombre aqui (los pixel acaban en -pixel: HealthIcon les quita el suavizado)
ICONS = {
    'guy': 'ourple-guy-pixel',
    'mat2': 'ourple-mat',
    'prange': 'ourple-prange-pixel',
    'ourplebf': 'ourple-bf-pixel',
    'ourpgf': 'ourple-gf-pixel',
    'termin': 'ourple-henry-pixel',
    'face': 'face',
}
FONT_NAMES = {
    'DIGILF__.TTF': 'ourple-digital.ttf',
    'bite.ttf': 'ourple-bite.ttf',
    'pixel.otf': 'ourple-pixel.otf',
    'Roboto-Regular.ttf': 'ourple-roboto.ttf',
}

# Cada cancion: chart, escenario, personajes, imagenes de escenario, scripts, eventos propios usados, sonidos...
SONGS = {
    'lore': {
        'title': 'Lore',
        'chart': 'mods/data/lore/lore-hard.json',
        'audio': 'mods/songs/lore',
        'stage': ('lore', 'ourple-lore'),
        'characters': ['playguy', 'matpat2', 'phone'],
        'stage_images': ['lore'],
        'events': [],
        'sounds': ['ourple_death'],
        'music': ['wind'],
        'credits': 'mods/data/lore/credits.json',
        'color': [111, 61, 183],
        'icon': 'ourple-mat',
    },
    'midnight': {
        'title': 'Midnight',
        'chart': 'mods/data/midnight/midnight-hard.json',
        'audio': 'mods/songs/midnight',
        'stage': ('jrs', 'ourple-jrs'),
        'characters': ['bf_ourple', 'prange', 'gf_ourple', 'prangealt', 'bfalt'],
        'stage_images': ['midnight'],
        'events': ['Object Play Animation', 'Alter Visibility'],
        'credits': 'mods/data/midnight/credits.json',
        'color': [138, 96, 32],
        'icon': 'ourple-prange-pixel',
    },
    'dismantle': {
        'title': 'Dismantle',
        'chart': 'mods/data/dismantle/dismantle-hard.json',
        'audio': 'mods/songs/dismantle',
        'stage': ('dismantle', 'ourple-dismantle'),
        'characters': ['dismantlebf', 'dismantleguy', 'gf_ourple'],
        'stage_images': ['dismantle'],
        'events': ['Add Alpha', 'Alter Visibility', 'Cinema', 'Flash Camera', 'Object Play Animation', 'Set CamZoom'],
        'videos': ['dismantle'],
        'credits': 'mods/data/dismantle/credits.json',
        'color': [163, 73, 164],
        'icon': 'ourple-guy-pixel',
    },
    'terminated': {
        'title': 'Terminated',
        'chart': 'mods/data/terminated/terminated-hard.json',
        'audio': 'mods/songs/terminated',
        'stage': ('terminated', 'ourple-terminated'),
        'characters': ['terminatedbf', 'henry', 'terminatedgf', 'terminatedbf2', 'henry2', 'retrobf', 'retrohenry',
                       'retrogf', 'bf_ourple', 'henry1', 'gf_ourple'],
        'stage_images': ['terminated'],
        'extra_images': ['stage/scanline.png'],
        'events': ['Add Alpha', 'Object Play Animation'],
        'scripts': {'mods/data/terminated/game over.lua': 'game-over.lua'},
        'sounds': ['termingameover'],
        'credits': 'mods/data/terminated/credits.json',
        'color': [60, 60, 60],
        'icon': 'ourple-henry-pixel',
    },
    'bite': {
        'title': 'Bite',
        'chart': 'assets/data/bite/bite-hard.json',
        'audio': 'assets/songs/bite',
        'stage': ('bite', 'ourple-bite'),
        'characters': ['mark', 'markflipped', 'freddy', 'bonnie', 'goldenfreddy', 'foxy'],
        'stage_images': ['bite'],
        'extra_images': ['stage/terminated/static.png', 'stage/terminated/static.xml'],
        'events': [],
        'sounds': ['bBoop', 'bBlocked', 'bDoordown', 'bDoorup', 'bitedeath'],
        'credits': 'assets/data/bite/credits.json',
        'color': [94, 61, 30],
        'icon': 'face',  # en el mod, Freddy y Mark no tienen icono propio (y en Bite no se ven)
        # en el mod Bite no es pixel (bite.json: isPixelStage false): flechas y calificaciones normales del mod
        'stage_ui': 'ourple',
    },
}
ORDER = ['lore', 'midnight', 'dismantle', 'terminated', 'bite']

copied = []


def src(*parts):
    return os.path.join(SRC, *parts)


def find_src(*candidates):
    for rel in candidates:
        if os.path.exists(src(rel)):
            return rel
    raise SystemExit('No encuentro en el mod: %s' % ' / '.join(candidates))


def copy(from_rel, to_abs):
    os.makedirs(os.path.dirname(to_abs), exist_ok=True)
    shutil.copyfile(src(from_rel), to_abs)
    copied.append(to_abs)


def read_text(rel):
    with open(src(rel), encoding='utf-8-sig', newline='') as f:
        return f.read().replace('\r\n', '\n')


def write_text(to_abs, text):
    os.makedirs(os.path.dirname(to_abs), exist_ok=True)
    with open(to_abs, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    copied.append(to_abs)


def write_json(to_abs, data):
    write_text(to_abs, json.dumps(data, indent='\t', ensure_ascii=False) + '\n')


def replace_once(text, old, new, what):
    if text.count(old) < 1:
        raise SystemExit('No encuentro en %s: %r' % (what, old))
    return text.replace(old, new)


def add_to_list(list_file, entry):
    path = os.path.join(LISTS, *list_file.split('/'))
    with open(path, encoding='utf-8') as f:
        lines = [line.strip() for line in f.read().splitlines()]
    if entry in lines:
        return
    lines = [line for line in lines if line] + [entry]
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')


def fix_lua(text):
    """Lua de Psych 0.6 (el del mod) -> Psych 1.0 con las rutas de este juego."""
    for cls, full in (('GameOverSubstate', 'substates.GameOverSubstate'), ('Conductor', 'backend.Conductor'),
                      ('PlayState', 'states.PlayState')):
        text = re.sub(r"(FromClass\(\s*)(['\"])%s\2" % cls, r"\1\g<2>%s\2" % full, text)
    # ClientPrefs.algo -> backend.ClientPrefs, data.algo
    text = re.sub(r"(FromClass\(\s*)(['\"])ClientPrefs\2(\s*,\s*)(['\"])", r"\1\2backend.ClientPrefs\2\3\4data.", text)
    # imagenes del mod bajo ourple/
    text = re.sub(r"(['\"])(stage|characters|dialogue)/", r"\1ourple/\2/", text)
    # sonidos del mod en sounds/ourple/
    text = re.sub(r"\b(playSound|precacheSound)\(\s*(['\"])(?=[^'\"])", r"\1(\2ourple/", text)
    # Psych 1.0 ya no tiene camFollowPos: la camara sigue a camFollow
    text = text.replace('camFollowPos', 'camFollow')
    for old, new in FONT_NAMES.items():
        text = text.replace('"%s"' % old, '"%s"' % new).replace("'%s'" % old, "'%s'" % new)
    return text


# ---------------------------------------------------------------- comun (HUD, fuentes, musica de game over)

def port_common():
    hud = 'assets/shared/images/'
    # flechas pixel del mod (4x4 casillas de 14 px: quieta, nota, pulsada, acierto) al formato pixel de Psych
    # (4x5: quieta, nota/pulsada 1, pulsada 2, acierto 1, acierto 2)
    notes = Image.open(src(hud + 'pixelHUD/NOTE_assets.png')).convert('RGBA')
    cell = notes.width // 4
    out = Image.new('RGBA', (cell * 4, cell * 5), (0, 0, 0, 0))
    for row_out, row_in in enumerate([0, 1, 2, 3, 3]):
        out.paste(notes.crop((0, row_in * cell, cell * 4, (row_in + 1) * cell)), (0, row_out * cell))
    dest = os.path.join(SHARED, 'images', 'pixelUI', 'ourple', 'NOTE_assets.png')
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    out.save(dest)
    copied.append(dest)
    copy(hud + 'pixelHUD/NOTE_assetsENDS.png', os.path.join(SHARED, 'images', 'pixelUI', 'ourple', 'NOTE_assetsENDS.png'))
    # calificaciones y numeros (stageUI "ourple-pixel": images/ourpleUI/<nombre>-pixel.png)
    for name in ['sick', 'good', 'bad', 'shit', 'combo'] + ['num%d' % i for i in range(10)]:
        copy(hud + 'pixelHUD/%s-pixel.png' % name, os.path.join(SHARED, 'images', 'ourpleUI', '%s-pixel.png' % name))
    # las normales del mod (stageUI "ourple", Bite): flechas images/ourple/NOTE_assets y calificaciones images/ourpleUI/
    for ext in ('.png', '.xml'):
        copy(hud + 'NOTE_assets' + ext, os.path.join(SHARED, 'images', 'ourple', 'NOTE_assets' + ext))
    for name in ['sick', 'good', 'bad', 'shit', 'combo']:
        copy(hud + '%s.png' % name, os.path.join(SHARED, 'images', 'ourpleUI', '%s.png' % name))
    for i in range(10):
        copy('assets/images/num%d.png' % i, os.path.join(SHARED, 'images', 'ourpleUI', 'num%d.png' % i))
    for name in ('hpbar', 'pizzaL', 'pizzaR', 'stars'):
        copy(hud + 'pixelHUD/%s.png' % name, os.path.join(SHARED, 'images', 'ourple', 'hud', name + '.png'))
    copy(hud + 'timeBars/blank.png', os.path.join(SHARED, 'images', 'ourple', 'hud', 'timebars', 'blank.png'))
    for old, new in FONT_NAMES.items():
        rel = find_src('assets/fonts/' + old, 'mods/fonts/' + old)
        copy(rel, os.path.join(FONTS, new))
    # musica de game over del mod (no es la de Psych)
    copy('assets/shared/music/gameOver.ogg', os.path.join(SHARED, 'music', 'ourple', 'gameOver.ogg'))
    # shaders que usa OurpleStage: el mosaico de Dismantle y la pantalla CRT del evento dismantledShader
    for name in ('mosaic', 'crtmatrix'):
        copy('mods/shaders/%s.frag' % name, os.path.join(SHARED, 'shaders', 'ourple-%s.frag' % name))


# ---------------------------------------------------------------- por cancion

def char_id(name):
    """Nombre del personaje en este juego: prefijo ourple- (nombres unicos; freddy, foxy... chocarian con otro port)."""
    return 'ourple-' + name.replace('_ourple', '')


def all_characters():
    return {name for cfg in SONGS.values() for name in cfg['characters']}


def rename_characters(lua, label):
    """Cambia los nombres de personaje del mod por los nuestros solo donde son personajes (no los sprites de Dismantle
    que se llaman freddy, bonnie... ni los valores de los eventos '' de Bite)."""
    alt = '|'.join(sorted((re.escape(n) for n in all_characters()), key=len, reverse=True))
    sub = lambda m: m.group(1) + m.group(2) + char_id(m.group(3)) + m.group(2)
    contexts = [
        r"(characterName['\"]\s*,\s*)",
        r"(addCharacterToList\(\s*)",
        r"(Change Character['\"]\s*,\s*['\"]\w*['\"]\s*,\s*)",
        r"((?:dadName|boyfriendName|gfName)\s*[=~]=\s*)",
        r"(== 'Change Character' and v2 == )",
    ]
    for ctx in contexts:
        lua = re.sub(ctx + r"(['\"])(%s)\2" % alt, sub, lua)
    # Bite: el bloque del evento Change Character compara v2 con los nombres (y su "or 'mark'")
    start = lua.find("if name == 'Change Character' then")
    if start >= 0:
        end = lua.index("\n\tif name == '' then", start)
        block = re.sub(r"()(['\"])(%s)\2" % alt, sub, lua[start:end])
        lua = lua[:start] + block + lua[end:]
    left = re.findall(r"(?:characterName['\"]\s*,\s*|addCharacterToList\(\s*|Change Character['\"]\s*,\s*['\"]\w*['\"]\s*,\s*)"
                      r"['\"](%s)['\"]" % alt, lua)
    if left:
        raise SystemExit('%s: quedan nombres sin prefijo: %s' % (label, left))
    return lua


def port_chart(song, cfg):
    data = json.loads(read_text(cfg['chart']))
    chart = data['song']
    chars = all_characters()
    for key in ('player1', 'player2', 'gfVersion'):
        if chart.get(key) in chars:
            chart[key] = char_id(chart[key])
    for event in chart.get('events', []):
        for sub_event in event[1]:
            if sub_event[0] == 'Change Character' and sub_event[2] in chars:
                sub_event[2] = char_id(sub_event[2])
    for section in chart['notes']:
        for note in section['sectionNotes']:
            if note[1] < 0 and len(note) > 4 and note[2] == 'Change Character' and note[4] in chars:
                note[4] = char_id(note[4])
    chart['song'] = cfg['title']
    chart['stage'] = cfg['stage'][1]
    chart['arrowSkin'] = 'ourple/NOTE_assets'  # pixelUI/ourple/NOTE_assets
    chart.pop('splashSkin', None)  # sin salpicaduras: las apaga OurpleStage nota a nota
    chart['disableNoteRGB'] = True  # las flechas del mod ya traen su color
    chart.pop('player3', None)
    write_json(os.path.join(SHARED, 'data', song, song + '-hard.json'), data)


def port_character(name):
    rel = find_src('mods/characters/%s.json' % name, 'assets/characters/%s.json' % name)
    data = json.loads(read_text(rel))
    image = data['image']
    data['image'] = 'ourple/' + image
    data['healthicon'] = ICONS.get(data['healthicon'], data['healthicon'])
    write_json(os.path.join(SHARED, 'characters', char_id(name) + '.json'), data)
    for ext in ('.png', '.xml', '.txt'):
        img = None
        for base in ('mods/images/', 'assets/shared/images/', 'assets/images/'):
            if os.path.exists(src(base + image + ext)):
                img = base + image + ext
                break
        if img:
            copy(img, os.path.join(SHARED, 'images', 'ourple', *image.split('/')) + ext)
    lua = rel[:-5] + '.lua'
    if os.path.exists(src(lua)):
        text = fix_lua(read_text(lua))
        if name == 'playguy':
            # El mod queria la muerte (el traje de resorte) fija en pantalla, pero su setScrollFactor no hacia nada y
            # la camara del game over de Psych 1.0 se va con su camera_position (820, -570): aqui queda donde la puso
            # el mod (850, 500), fija en pantalla y a 0.8 de zoom (el de Lore)
            text = replace_once(text, "\tsetScrollFactor(getPropertyFromClass('substates.GameOverSubstate', 'boyfriend'), 0, 0)\n"
                                "\tsetProperty('boyfriend.x', 850)\n\tsetProperty('boyfriend.y', 500)\n",
                                "\tsetScrollFactor('boyfriend', 0, 0)\n\tsetProperty('boyfriend.x', 850)\n\tsetProperty('boyfriend.y', 500)\n"
                                "\tsetPropertyFromClass('flixel.FlxG', 'camera.zoom', 0.8)\n", 'playguy.lua')
            text = replace_once(text, "'loopSoundName', 'wind'", "'loopSoundName', 'ourple/wind'", 'playguy.lua')
            text = replace_once(text, "'deathSoundName', 'ourple_death'", "'deathSoundName', 'ourple/ourple_death'", 'playguy.lua')
        write_text(os.path.join(SHARED, 'characters', char_id(name) + '.lua'), rename_characters(text, name + '.lua'))


def port_icon(mod_icon):
    new = ICONS[mod_icon]
    if new == 'face':
        return
    rel = find_src('mods/images/icons/icon-%s.png' % mod_icon, 'assets/images/icons/%s.png' % mod_icon,
                   'assets/images/icons/icon-%s.png' % mod_icon, 'assets/shared/images/icons/icon-%s.png' % mod_icon)
    copy(rel, os.path.join(SHARED, 'images', 'icons', 'icon-%s.png' % new))


def port_stage(song, cfg):
    old, new = cfg['stage']
    stage = json.loads(read_text('mods/stages/%s.json' % old))
    stage['directory'] = ''
    stage.pop('isPixelStage', None)
    # flechas, calificaciones y numeros del mod: pixel ("ourple-pixel") o normales ("ourple", Bite)
    stage['stageUI'] = cfg.get('stage_ui', 'ourple-pixel')
    write_json(os.path.join(SHARED, 'stages', new + '.json'), stage)
    lua = fix_lua(STAGE_FIXES.get(song, lambda t: t)(read_text('mods/stages/%s.lua' % old)))
    lua = rename_characters(lua, old + '.lua')
    # en el game over los Lua apuntan al GameOverSubstate (sin defaultCamZoom, camGame...): el escenario no se toca
    lua = re.sub(r"(?m)^(function (?:onUpdate|onUpdatePost)\([^)]*\)[ \t]*\n)", r"\1\tif inGameOver then return end\n", lua)
    header = '-- %s (Vs Ourple Guy), adaptado a Psych 1.0 por tools/ports/ourple.py\n' % cfg['title']
    write_text(os.path.join(SHARED, 'stages', new + '.lua'), header + lua)
    for folder in cfg['stage_images']:
        base = src('mods/images/stage', folder)
        for dirpath, _, files in os.walk(base):
            for file in files:
                rel = os.path.relpath(os.path.join(dirpath, file), src())
                sub = os.path.relpath(os.path.join(dirpath, file), base)
                copy(rel, os.path.join(SHARED, 'images', 'ourple', 'stage', folder, sub))
    for rel in cfg.get('extra_images', []):
        for ext in ('', '.xml'):
            path = rel if not ext else rel[:-4] + ext
            if os.path.exists(src('mods/images', path)):
                copy('mods/images/' + path, os.path.join(SHARED, 'images', 'ourple', *path.split('/')))


# Psych 0.6 fijaba la camara con camFollowPos; aqui se pone camFollow y se pide a OurpleStage que la coloque ya
SNAP = "\ttriggerEvent('ourpleSnapCamera', '', '')\n"


def fix_dismantle(lua):
    # el mosaico lo pone OurpleStage (lee la x del sprite "pixel"); Psych 1.0 no tiene game.addShader
    start = lua.index('\trunHaxeCode([[')
    end = lua.index(']])\n', start) + 4
    lua = lua[:start] + lua[end:]
    lua = replace_once(lua, "\tsetShaderFloat('tempShader0', 'pixel', 0.0001)\n", '', 'dismantle.lua')
    lua = replace_once(lua, "\tsetShaderFloat('tempShader0', 'pixel', getProperty('pixel.x'))\n", '', 'dismantle.lua')
    lua = replace_once(lua, 'makeLuaSprite("pixel", 0.0001, 0.0001)', 'makeLuaSprite("pixel", \'\', 0.0001, 0.0001)', 'dismantle.lua')
    return lua


def fix_terminated(lua):
    # (antes de fix_lua) cada vez que el mod fijaba camFollowPos.y, la camara salta ya a su sitio
    lua, count = re.subn(r"(?m)^(\s*)(setProperty\('camFollowPos\.y', [^\n]*\n)",
                         lambda m: m.group(1) + m.group(2) + m.group(1) + SNAP.strip('\t'), lua)
    if count < 5:
        raise SystemExit('terminated.lua: esperaba 5 camFollowPos.y, hay %d' % count)
    # a los del final se vuelve en pov3 y no estaban en la lista: se cargaban en plena cancion
    lua = replace_once(lua, "\taddCharacterToList('retrogf', 'gf')\n",
                       "\taddCharacterToList('retrogf', 'gf')\n\taddCharacterToList('bf_ourple', 'boyfriend')\n\taddCharacterToList('gf_ourple', 'gf')\n", 'terminated.lua')
    # el shader VHS no se usa en ningun sitio del mod (y su .frag no viene): sin el aviso de shader que falta
    lua = replace_once(lua, "\tinitLuaShader('VHS')\n", '', 'terminated.lua')
    # fallos del mod que solo dejaban avisos: al final funde "empty" (la tele vacia es "emptytv") y en "scary"
    # funde el fuego, que ya se quito en pov2 (no hacia nada)
    lua = replace_once(lua, "doTweenAlpha('FUCKING7','empty',0,2.83)", "doTweenAlpha('FUCKING7','emptytv',0,2.83)", 'terminated.lua')
    return replace_once(lua, "\t\tdoTweenAlpha('asdds','fire',1,5.3,'sineinout')\n", '', 'terminated.lua')


BITE_HELPERS = '''
-- (port) El exe del mod tenia mouseOverlaps/mouseOverlap; Psych 1.0 no: lo mismo en Lua
function mouseOverlaps(tag, cam)
	local c = cam or 'game'
	local mx, my = getMouseX(c), getMouseY(c)
	if c == 'game' then
		mx = mx + getProperty('camGame.scroll.x') * getProperty(tag .. '.scrollFactor.x')
		my = my + getProperty('camGame.scroll.y') * getProperty(tag .. '.scrollFactor.y')
	end
	local x, y = getProperty(tag .. '.x'), getProperty(tag .. '.y')
	return mx >= x and mx <= x + getProperty(tag .. '.width') and my >= y and my <= y + getProperty(tag .. '.height')
end
mouseOverlap = mouseOverlaps

local function formatTime(s)
	return string.format('%d:%02d', math.floor(s / 60), s % 60)
end

'''


def fix_bite(lua):
    # sin rotulo: Bite tiene su intro (portada, periodico, "12:00 AM")
    lua = replace_once(lua, "function onCreate()\n", "function onCreate()\n\taddCharacterToList('mark', 'boyfriend')\n\tsetProperty('songCard', false)\n", 'bite.lua')  # a Mark se vuelve al final: sin esto se carga en plena cancion
    # sin cuenta atras en este juego: los sprites de la cuenta atras no existen
    lua = re.sub(r"\tsetProperty\('countdown(Go|Ready|Set|Onyourmarks)\.visible',false\)\n", '', lua)
    lua = replace_once(lua, "\tsetProperty('mutedIntroSounds',true)\n", '', 'bite.lua')
    lua = replace_once(lua, "\trunHaxeCode(\"game.setNotePosition('middle');\")\n",
                       "\ttriggerEvent('setNotePosition', 'middle', '')\n", 'bite.lua')
    # barra de YouTube: el mod estiraba el timeBar (FlxBar de Psych 0.6); aqui son dos sprites propios
    start = lua.index('\trunHaxeCode([[\n\t\tgame.timeBar.alpha = 1;')
    end = lua.index("\tsetProperty('timeBar.y',684)\n", start) + len("\tsetProperty('timeBar.y',684)\n")
    lua = lua[:start] + (
        "\tmakeLuaSprite('ytBarBG', '', 0, 684)\n"
        "\tmakeGraphic('ytBarBG', 1280, 4, '808080')\n"
        "\tsetObjectCamera('ytBarBG', 'other')\n"
        "\taddLuaSprite('ytBarBG', true)\n"
        "\tmakeLuaSprite('ytBar', '', 0, 684)\n"
        "\tmakeGraphic('ytBar', 1, 4, 'FF0000')\n"
        "\tsetProperty('ytBar.origin.x', 0)\n"
        "\tsetProperty('ytBar.scale.x', 0)\n"
        "\tsetObjectCamera('ytBar', 'other')\n"
        "\taddLuaSprite('ytBar', true)\n"
        "\tsetPropertyFromClass('flixel.FlxG', 'mouse.visible', true)\n"
        "\tsetPropertyFromClass('flixel.FlxG', 'mouse.useSystemCursor', true)\n") + lua[end:]
    lua = lua.replace("getProperty('timeBar.y') + 10", '694').replace("getProperty('timeBar.y') + 12", '696')
    lua = replace_once(lua, '\taddHaxeLibrary("FlxStringUtil", \'flixel.util\')\n\taddHaxeLibrary("Math")\n', '', 'bite.lua')
    # 'space' no es una accion de Psych 1.0: la intro se salta con Esquivar (ESPACIO por defecto)
    lua = replace_once(lua, "keyJustPressed('space')", "keyJustPressed('dodge')", 'bite.lua')
    # la Bar de Psych 1.0 da el porcentaje con decimales: "Power left" en enteros, como en FNAF
    lua = replace_once(lua, 'setTextString("powerHP", getProperty("healthBar.percent"))',
                       'setTextString("powerHP", tostring(math.floor(getProperty("healthBar.percent"))))', 'bite.lua')
    # al salir, el raton lo oculta OurpleStage
    start = lua.index('function onDestroy()')
    end = lua.index('end\n', lua.index(']])', start)) + 4
    lua = lua[:start] + lua[end:]
    # al empezar la cancion, la cuenta (en el mod, la marca 4 de la cuenta atras) y el tiempo en Lua puro
    start = lua.index('\tif startingnow then\n\t\trunHaxeCode([[')
    end = lua.index(']])\t\n\tend\n', start) + len(']])\t\n\tend\n')
    lua = lua[:start] + ("\tif startingnow then\n"
                         "\t\tsetTextString('youtubeTime', formatTime(math.floor(getSongPosition() / 1000)) .. ' / ' .. formatTime(math.floor(songLength / 1000)))\n"
                         "\t\tsetProperty('ytBar.scale.x', 1280 * math.min(1, math.max(0, getSongPosition() / songLength)))\n"
                         "\tend\n") + lua[end:]
    # saltar: solo la intro (sin los +10 s del mod)
    start = lua.index('\t\telse\n\t\t\t\n\t\t\trunHaxeCode([[\n         \t   game.setSongTime(Conductor.songPosition + 10000);')
    end = lua.index(']])\n', start) + 4
    lua = lua[:start] + lua[end:]
    lua = replace_once(lua, '\t\trunHaxeCode([[\n\t\t\tgame.getLuaObject("static",false).animation.pause();\n\t\t]])\n',
                       "\t\tsetProperty('static.animation.paused', true)\n", 'bite.lua')
    lua = replace_once(lua, 'addAnimationByIndicesLoop("freddie", "wiggle", "FredJUMPSCARE", "47,48,49,50,51,52,53", 24)',
                       'addAnimationByIndices("freddie", "wiggle", "FredJUMPSCARE", "47,48,49,50,51,52,53", 24, true)', 'bite.lua')
    # en Psych 1.0 setProperty('boyfriend...') apunta al de PlayState aun en el game over: se oculta el muerto (bf-dead)
    start = lua.index('function onGameOverStart()')
    old = 'setProperty("boyfriend.visible",false)'
    at = lua.index(old, start)
    lua = lua[:at] + "setPropertyFromClass('substates.GameOverSubstate', 'instance.boyfriend.visible', false)" + lua[at + len(old):]
    return BITE_HELPERS + lua


def fix_cinema(lua):
    # en el game over los Lua apuntan al GameOverSubstate, que no tiene camZooming (error en cada fotograma)
    return replace_once(lua, 'function onUpdate(elapsed)\n', 'function onUpdate(elapsed)\n\tif inGameOver then return end\n', 'Cinema.lua')


EVENT_FIXES = {'Cinema': fix_cinema}


STAGE_FIXES = {'dismantle': fix_dismantle, 'terminated': fix_terminated, 'bite': fix_bite}


def fix_terminated_game_over(lua):
    # el runHaxeCode del mod usaba variables sueltas de Psych 0.6: lo mismo en Lua
    start = lua.index('\t\trunHaxeCode([[')
    end = lua.index(']])\n', start) + 4
    return lua[:start] + ("\t\tsetPropertyFromClass('flixel.FlxG', 'sound.music.volume', 0)\n"
                          "\t\tsetProperty('opponentVocals.volume', 0)\n"
                          "\t\tsetProperty('isCameraOnForcedPos', true)\n") + lua[end:]


SCRIPT_FIXES = {'game-over.lua': fix_terminated_game_over}


def port_song_files(song, cfg):
    out = os.path.join(SHARED, 'data', song)
    for event in cfg['events']:
        lua = fix_lua(EVENT_FIXES.get(event, lambda t: t)(read_text('mods/custom_events/%s.lua' % event)))
        write_text(os.path.join(out, 'event-%s.lua' % event.lower().replace(' ', '-')), lua)
    for rel, name in cfg.get('scripts', {}).items():
        write_text(os.path.join(out, name), fix_lua(SCRIPT_FIXES.get(name, lambda t: t)(read_text(rel))))
    for sound in cfg.get('sounds', []):
        rel = find_src('mods/sounds/%s.ogg' % sound, 'assets/shared/sounds/%s.ogg' % sound, 'assets/sounds/%s.ogg' % sound)
        copy(rel, os.path.join(SHARED, 'sounds', 'ourple', sound + '.ogg'))
    for music in cfg.get('music', []):
        rel = find_src('mods/music/%s.ogg' % music, 'assets/shared/music/%s.ogg' % music)
        copy(rel, os.path.join(SHARED, 'music', 'ourple', music + '.ogg'))
    # audio: Inst + Voices (el mod tenia una sola pista de voces)
    audio = cfg['audio']
    for name in os.listdir(src(audio)):
        low = name.lower()
        if low in ('inst.ogg', 'voices.ogg'):
            copy(audio + '/' + name, os.path.join(SONGS_DIR, song, 'Inst.ogg' if low == 'inst.ogg' else 'Voices.ogg'))
    for video in cfg.get('videos', []):
        copy('mods/videos/%s.mp4' % video, os.path.join(VIDEOS, 'ourple', video + '.mp4'))
    # rotulo (sin cuenta atras): titulo y los musicos de su credits.json
    credits = json.loads(read_text(cfg['credits']))
    write_json(os.path.join(out, 'songcard.json'), {
        'title': cfg['title'],
        'subtitle': 'Music: ' + ', '.join(credits.get('music', [])),
        'style': 'banner',
        'font': 'ourple-pixel.otf',
        'titleSize': 48,
        'color': '#1A0F2E',
        'accent': '#B05CFF',
        'textColor': '#FFFFFF',
        'subtitleColor': '#D8B8FF',
    })
    timebar = 'assets/shared/images/timeBars/%s.png' % song
    if os.path.exists(src(timebar)):
        copy(timebar, os.path.join(SHARED, 'images', 'ourple', 'hud', 'timebars', song + '.png'))


def port_song(song):
    cfg = SONGS[song]
    port_chart(song, cfg)
    icons = set()
    for name in cfg['characters']:
        port_character(name)
        rel = find_src('mods/characters/%s.json' % name, 'assets/characters/%s.json' % name)
        icons.add(json.loads(read_text(rel))['healthicon'])
    for icon in icons:
        port_icon(icon)
    port_stage(song, cfg)
    port_song_files(song, cfg)


def port_week_and_lists(songs):
    week_path = os.path.join(SHARED, 'weeks', WEEK + '.json')
    week = {
        'songs': [],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': 'Vs Ourple Guy',
        'weekBefore': '',
        'weekName': 'Vs Ourple Guy',
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    }
    if os.path.exists(week_path):
        with open(week_path, encoding='utf-8') as f:
            week['songs'] = json.load(f)['songs']
    done = {s[0].lower() for s in week['songs']}
    for song in songs:
        cfg = SONGS[song]
        if cfg['title'].lower() not in done:
            week['songs'].append([cfg['title'], cfg['icon'], cfg['color']])
    order = {SONGS[s]['title'].lower(): i for i, s in enumerate(ORDER) if s in SONGS}
    week['songs'].sort(key=lambda s: order.get(s[0].lower(), 99))
    write_json(week_path, week)
    add_to_list('weeks/weekList.txt', WEEK)
    for song in songs:
        cfg = SONGS[song]
        add_to_list('data/stageList.txt', cfg['stage'][1])
        for name in cfg['characters']:
            add_to_list('data/characterList.txt', char_id(name))
    remove_old_characters()


def remove_old_characters():
    """Hasta el 15/12/2026 los personajes iban con el nombre del mod (freddy, mark...): fuera de assets/, de la lista
    y de las builds (compilar no borra lo viejo)."""
    old = {name for cfg in SONGS.values() for name in cfg['characters']}
    path = os.path.join(LISTS, 'data', 'characterList.txt')
    with open(path, encoding='utf-8') as f:
        lines = f.read().splitlines()
    kept = [line for line in lines if line.strip() not in old]
    if len(kept) != len(lines):
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join(line for line in kept if line) + '\n')
    folders = [os.path.join(SHARED, 'characters')]
    for build in ('debug', 'release'):
        folders.append(os.path.join(ROOT, 'export', build, 'windows', 'bin', 'assets', 'shared', 'characters'))
    for folder in folders:
        for name in old:
            for ext in ('.json', '.lua'):
                p = os.path.join(folder, name + ext)
                if os.path.exists(p):
                    os.remove(p)
                    print('borrado (nombre viejo):', p)


def crop_atlases():
    """Recorta lo que no usa ningun fotograma (sin escalar: las coordenadas no cambian). El mod trae atlas de 8192 px
    con bordes vacios (animatronics, guy...): en memoria son ~90 MB menos."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import texture_fit as tf
    for png in sorted(set(copied)):
        xml = png[:-4] + '.xml'
        if not png.endswith('.png') or not os.path.exists(xml):
            continue
        with Image.open(png) as img:
            size = img.size
        used = tf.used_size(tf.read_sparrow(xml))
        if used[0] < size[0] or used[1] < size[1]:
            tf.fit_sparrow(png, xml, png, xml, 1.0)


def main():
    global SRC
    args = sys.argv[1:]
    if args and os.path.isdir(args[0]):
        SRC = args.pop(0)
    if not os.path.isdir(SRC):
        raise SystemExit('No existe la carpeta del mod: ' + SRC)
    songs = [s.lower() for s in args] or [s for s in ORDER if s in SONGS]
    for song in songs:
        if song not in SONGS:
            raise SystemExit('Cancion desconocida: %s (hay: %s)' % (song, ', '.join(SONGS)))
    port_common()
    for song in songs:
        port_song(song)
    port_week_and_lists(songs)
    crop_atlases()
    total = sum(os.path.getsize(path) for path in set(copied))
    print('ourple: %s - %d archivos, %.1f MB' % (', '.join(songs), len(set(copied)), total / 1048576))


if __name__ == '__main__':
    main()
