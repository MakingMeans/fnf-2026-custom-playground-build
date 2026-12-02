"""Importa "Prey" (Vs Sonic.exe, carpeta STARVED) a este juego.

Uso:  python tools/ports/prey.py [carpeta sanic] [--debug-floors=<carpeta>]
      (por defecto C:/Users/david/Downloads/QsychEngine2.0/QsychEngine2.0/sanic)
      --debug-floors: ademas guarda en esa carpeta una imagen de cada suelo con la linea deducida.
Necesita Pillow y numpy. Usa las piezas de tools/ports/sonic_exe.py (lectura del exe, recortes de las .webp).

Prey es un "runner": BF (Sonic pixel) corre por la pista de Stardust Speedway mientras canta, salta con la tecla
de esquivar (accion `dodge`, ESPACIO), los anillos son su vida y salen peligros al azar. En el mod casi todo iba
en scripts (stages/prey.hx, data/prey/*.lua, custom_events/preyEvent.lua...), pero lo mas importante para jugar
(SongFloors: la altura de cada suelo y sus rampas) iba compilado en el exe sin datos legibles. Aqui:
  - El perfil de cada suelo se DEDUCE de los pixeles de su imagen (floor-variants/N/floor1, 6 variantes): se
    sigue la pista principal (una banda opaca de 32 px que empieza en la fila 416) columna a columna, se ignoran
    los adornos que hay encima (barandillas, arcos, postes) y se limpian los niveles (cada nivel son 64 px de
    textura: 416 = nivel 0, 352 = nivel 1, 480 = nivel -1). Sale data/prey/floors.json: puntos del perfil, tramos
    llanos, rampas y huecos libres para los pinchos. PreyStage hace que BF siga ese perfil.
  - Los dos sombreadores que iban compilados (LightsShader de MapLights y ParadeShader de SkyParade) estan como
    texto GLSL dentro del exe: se copian a shaders/prey-lights.frag y shaders/prey-parade.frag.
La logica va en Haxe: source/states/stages/PreyStage.hx (y PreyObjects.hx).
Es idempotente: se puede volver a ejecutar. NO toca weekList/stageList/characterList ni la semana: las lineas
que hay que anadir las imprime al final.
"""
import io
import json
import os
import re
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sonic_exe as S  # noqa: E402  (lee sys.argv para la carpeta del mod: mismo primer argumento)

SONG = 'prey'
STARVED = 'contents/STARVED/'
MINI = 'assets/shared/images/minigame/preymini/'
MINI_SOUNDS = 'assets/shared/sounds/minigame/preymini/'

CHARACTERS = {  # personaje del mod -> aqui
    'sonicprey': 'prey-sonic',
    'furnace': 'prey-furnace',
    'starved-pixel': 'prey-starved',
    'sonic-dead': 'prey-sonic-dead',
}
CHARACTER_IMAGES = {  # imagen del personaje en el mod -> aqui (todas Sparrow pixel, escala 6)
    'characters/sonicprey': 'characters/prey/sonic',
    'characters/newfurnace': 'characters/prey/furnace',
    'characters/starved_sheet': 'characters/prey/starved',
    'characters/game-over': 'characters/prey/sonic-dead',
}
ICONS = {'sonicprey': 'prey-sonic', 'furnace': 'prey-furnace', 'starver': 'prey-starved'}

# imagenes sueltas de STARVED (con .xml si son atlas): ruta del mod sin extension -> aqui
IMAGES = {
    'characters/sonicpreyintro': 'prey/sonic-intro',   # el Sonic grande de la intro (intro.lua)
    'characters/starvfinal': 'prey/starved-hit',       # Starved golpeado al final (intro.lua / preyEvent.lua)
    'prey/ring': 'prey/ring',
    'prey/sonic-jump': 'prey/sonic-jump',
    'prey/spike': 'prey/spike',
    'prey/warning': 'prey/warning',
    'prey/bg/fg-pilar-anim': 'prey/bg/fg-pilar-anim',
    'prey/bg/sky15-lightning-anim': 'prey/bg/sky15-lightning-anim',
    'prey/bg/bg-lq': 'prey/bg/bg-lq',
    'ui/score': 'prey/ui/score',
    'ui/time': 'prey/ui/time',
    'ui/rings-normal': 'prey/ui/rings-normal',
    'ui/rings-alt': 'prey/ui/rings-alt',
    'ui/numbers': 'prey/ui/numbers',
    'ui/card/cardBar': 'prey/ui/cardBar',
    'ui/card/cardText': 'prey/ui/cardText',
}
IMAGES.update({'prey/bg/bg%d' % i: 'prey/bg/bg%d' % i for i in range(1, 16)})
FLOOR_COUNT = 6
# enemigos del minijuego PreyMini que usa la cancion (mechanic.lua y SkyParade)
ENEMIES = ['Badnik_1', 'Badnik_2', 'Badnik_3', 'Fire_Box', 'Explosion', 'Animal_Burning', 'Animal_Burning2']
SOUNDS = {  # sonido del mod -> sounds/prey/<nombre>
    STARVED + 'sounds/Ringer.ogg': 'Ringer',
    STARVED + 'sounds/hit.ogg': 'hit',
    STARVED + 'sounds/loseRings.ogg': 'loseRings',
    STARVED + 'sounds/prey-death.ogg': 'prey-death',
    STARVED + 'sounds/sonicJump.ogg': 'sonicJump',
    STARVED + 'sounds/warnin.ogg': 'warnin',
    MINI_SOUNDS + 'badnickfast.ogg': 'badnickfast',
    MINI_SOUNDS + 'breakbadnik.ogg': 'breakbadnik',
    MINI_SOUNDS + 'dropbox.ogg': 'dropbox',
    MINI_SOUNDS + 'hit.ogg': 'mini-hit',      # el "hit" del minijuego (distinto del de STARVED)
    MINI_SOUNDS + 'warning.ogg': 'warning',
}
MUSIC = {STARVED + 'music/gameOverPrey.ogg': 'gameOverPrey', STARVED + 'music/gameOverPreyEnd.ogg': 'gameOverPreyEnd'}


def port_image(mod, src_noext, dst_noext):
    S.port_image(mod, src_noext, dst_noext)


# ---------------------------------------------------------------- chart, escenario y personajes
def port_chart(mod):
    chart = mod.json(STARVED + 'data/prey/prey.json')
    chart = chart.get('song', chart) if isinstance(chart.get('song'), dict) else chart
    chart['player1'] = CHARACTERS[chart['player1']]
    chart['player2'] = CHARACTERS[chart['player2']]
    chart['gfVersion'] = CHARACTERS[chart['gfVersion']]
    chart['stage'] = SONG
    chart['arrowSkin'] = 'prey/NOTE_assets'  # pixelUI/prey/NOTE_assets(ENDS).png (la skin pixel de STARVED)
    chart['splashSkin'] = None
    chart['disableNoteRGB'] = True
    chart['format'] = 'psych_v1'  # el mod ya la guardaba con los carriles de Psych 1.0 (psych_v1_convert)
    chart.pop('validScore', None)
    # data/prey/gameOver.hx: sonic-dead, prey-death y la musica gameOverPrey (la normal la callaba)
    chart.update({'gameOverChar': 'prey-sonic-dead', 'gameOverSound': 'prey/prey-death',
                  'gameOverLoop': 'prey/gameOverPrey', 'gameOverEnd': 'prey/gameOverPreyEnd'})
    events = 0
    for ev in chart.get('events', []):
        for e in ev[1]:
            events += 1
            if e[0] == 'Change Character' and e[2] in CHARACTERS:
                e[2] = CHARACTERS[e[2]]
    S.write_json('data/%s/%s-hard.json' % (SONG, SONG), chart)
    notes = sum(len(sec['sectionNotes']) for sec in chart['notes'])
    return notes, events


def port_stage():
    # stages/prey.json del mod + stageUI pixel (calificaciones de pixelUI/) y sin camara por personaje
    S.write_json('stages/%s.json' % SONG, {
        'directory': '', 'defaultZoom': 0.5, 'isPixelStage': True, 'stageUI': 'pixel',
        'boyfriend': [0, 420], 'opponent': [-1500, -100], 'girlfriend': [450, 0], 'hide_girlfriend': False,
        'camera_boyfriend': [0, 0], 'camera_opponent': [0, 0], 'camera_girlfriend': [0, 0], 'camera_speed': 1,
    })


def port_characters(mod):
    for old, new in CHARACTER_IMAGES.items():
        port_image(mod, STARVED + 'images/' + old, new)
    for old, new in CHARACTERS.items():
        data = mod.json(STARVED + 'characters/%s.json' % old)
        data['image'] = CHARACTER_IMAGES[data['image']]
        data['healthicon'] = ICONS.get(data['healthicon'], data['healthicon'])
        data.pop('_editor_isPlayer', None)
        S.write_json('characters/%s.json' % new, data)
    for old, new in ICONS.items():
        S.write('images/icons/icon-%s.png' % new, mod.image(STARVED + 'images/icons/icon-' + old))


def port_images(mod):
    for old, new in IMAGES.items():
        port_image(mod, STARVED + 'images/' + old, new)
    for floor in range(1, FLOOR_COUNT + 1):
        for part in ('floor1', 'floor2'):
            port_image(mod, STARVED + 'images/prey/floor-variants/%d/%s' % (floor, part), 'prey/floor-variants/%d/%s' % (floor, part))
    for name in ENEMIES:
        port_image(mod, MINI + 'characters/enemys/' + name, 'prey/enemies/' + name)
    port_image(mod, MINI + 'hud/warning/chevron', 'prey/chevron')
    # skin de notas pixel de STARVED (con escenario pixel Psych las busca en pixelUI/)
    port_image(mod, STARVED + 'images/pixelUI/noteSkins/NOTE_assets', 'pixelUI/prey/NOTE_assets')
    port_image(mod, STARVED + 'images/pixelUI/noteSkins/NOTE_assetsENDS', 'pixelUI/prey/NOTE_assetsENDS')
    # splashes de sangre pixel (noteSplashGlobal.lua: "BloodSplashPixel" para prey)
    port_image(mod, 'contents/images/exeSplashes/BloodSplashPixel', 'prey/splashes/BloodSplashPixel')
    port_image(mod, 'contents/images/exeSplashes/holds/BloodSplashPixelHOLD', 'prey/splashes/BloodSplashPixelHOLD')
    # el Sonic en miniatura de la pausa (SonicPauseSubState busca sonic_exe/pause/mini/<cancion>)
    port_image(mod, 'assets/exe/pause/mini-sonics/prey', 'sonic_exe/pause/mini/prey')


def port_sounds(mod):
    for src, name in SOUNDS.items():
        S.write('sounds/prey/%s.ogg' % name, mod.read(src))
    for src, name in MUSIC.items():
        S.write('music/prey/%s.ogg' % name, mod.read(src))
    S.port_audio(mod, 'STARVED', SONG, ['Inst.ogg', 'Voices.ogg'])
    # letras (custom_events/Lyrics.lua usaba sonichud.ttf); las fuentes del mod estan en disco
    with open(os.path.join(mod.root, 'assets', 'fonts', 'sonichud.ttf'), 'rb') as f:
        S.write(os.path.join(S.ROOT, 'assets', 'fonts', 'sonichud.ttf'), f.read())
    S.write('data/%s/lyrics.json' % SONG, mod.read(STARVED + 'data/prey/lyrics.json'))


# ---------------------------------------------------------------- sombreadores
def port_shaders(mod):
    S.write('shaders/prey-replaceColor.frag', mod.read(STARVED + 'shaders/replaceColor.frag'))
    data = mod.exe.data
    for marker, name in ((b'uniform vec3 src0;', 'prey-lights'), (b'uniform vec3 haze;', 'prey-parade')):
        at = data.find(marker)
        if at < 0:
            raise SystemExit('No encuentro el GLSL de %s en el exe' % name)
        start = data.rfind(b'#pragma header', 0, at)
        end = at
        while end < len(data) and (32 <= data[end] < 127 or data[end] in (9, 10, 13)):
            end += 1
        text = data[start:end].decode('ascii').replace('\r\n', '\n')
        text = '\n'.join(line[2:] if line.startswith('\t\t') else line for line in text.split('\n')).strip() + '\n'
        source = 'LightsShader (minigames/preymini/map/Shader.hx)' if name == 'prey-lights' else 'ParadeShader (minigames/preymini/map/SkyParade.hx)'
        S.write('shaders/%s.frag' % name, '// %s de Vs Sonic.exe: texto GLSL sacado del exe (tools/ports/prey.py)\n%s' % (source, text))


# ---------------------------------------------------------------- suelos: perfil deducido de los pixeles
LEVEL0_ROW = 416   # fila de la superficie del nivel 0 (prey.hx: suelo en y = -1912, x6 -> 584 en el mundo)
LEVEL_STEP = 64    # filas de textura por nivel (updateBFY del mod: 64 * 6)
BAND = 28          # la pista es una banda opaca de 32 filas (28 para tolerar huecos de 1-2 px)
WIN = 3            # cuanto puede cambiar la altura de una columna a la siguiente (las rampas: ~0,5)
ON_LEVEL = 16      # a menos de esto de un nivel se considera "en el nivel" (los adornos de encima no pasan de 10)
SPIKE_ROWS = 34    # alto de los pinchos (32 de textura) + 2: hueco libre que necesitan encima de la pista
CLEAR_MARGIN = 4


def trace_track(a):
    """Sigue la pista desde la fila 416 de la columna 0. Devuelve la fila de la superficie y el estado de cada
    columna: 0 = superficie limpia, 1 = tapada por un adorno (barandilla, poste...), 2 = sin pista."""
    h, w = a.shape
    prof = np.zeros(w)
    state = np.zeros(w, int)
    cur, slope, held, hist = float(LEVEL0_ROW), 0.0, 0, []
    for c in range(w):
        col = a[:, c]
        pred = cur + slope * held if held else cur
        win = WIN + min(24, held * 0.6)
        lo, hi = int(np.floor(pred - win)), int(np.ceil(pred + win))
        cands = [y for y in range(max(1, lo), min(h - BAND, hi) + 1) if col[y:y + BAND].all()]
        tops = [y for y in cands if not col[y - 1]]
        if tops:
            y = min(tops, key=lambda t: (abs(t - pred), t))
            hist = (hist + [(c, y)])[-24:]
            if len(hist) >= 6:
                xs = np.array([p[0] for p in hist], float)
                ys = np.array([p[1] for p in hist], float)
                slope = max(-1.0, min(1.0, float(np.polyfit(xs, ys, 1)[0])))
            cur, held = float(y), 0
            state[c] = 0
            prof[c] = y
        else:
            held += 1
            state[c] = 1 if cands else 2
            prof[c] = pred
    good = np.nonzero(state == 0)[0]
    if len(good):
        prof = np.interp(np.arange(w), good, prof[good])
    return prof, state


def level_row(level):
    return LEVEL0_ROW - LEVEL_STEP * level


def clean_profile(prof):
    """Tramos en un nivel (adornos aplastados) y rampas entre ellos (la linea seguida, suavizada y monotona)."""
    w = len(prof)
    levels = np.round((LEVEL0_ROW - prof) / LEVEL_STEP).astype(int)
    on = np.abs(prof - (LEVEL0_ROW - LEVEL_STEP * levels)) <= ON_LEVEL
    runs = []  # [x0, x1, level] (x1 incluido)
    c = 0
    while c < w:
        if not on[c]:
            c += 1
            continue
        s, lv = c, levels[c]
        while c < w and on[c] and levels[c] == lv:
            c += 1
        runs.append([s, c - 1, int(lv)])
    runs = [r for r in runs if r[1] - r[0] >= 8 or r[0] == 0 or r[1] == w - 1]
    # juntar tramos seguidos del mismo nivel (lo de en medio era un adorno alto)
    merged = []
    for r in runs:
        if merged and merged[-1][2] == r[2]:
            merged[-1][1] = r[1]
        else:
            merged.append(r)
    runs = merged
    # encoger los bordes que dan a una rampa hasta donde la linea esta justo en el nivel
    for i, r in enumerate(runs):
        row = level_row(r[2])
        if i > 0:
            while r[0] < r[1] and abs(prof[r[0]] - row) > 1:
                r[0] += 1
        if i < len(runs) - 1:
            while r[1] > r[0] and abs(prof[r[1]] - row) > 1:
                r[1] -= 1
    smooth = np.convolve(np.pad(prof, 7, mode='edge'), np.ones(15) / 15, mode='valid')
    out = prof.copy()
    for r in runs:
        out[r[0]:r[1] + 1] = level_row(r[2])
    ramps = []
    for a, b in zip(runs, runs[1:]):
        x0, x1 = a[1], b[0]
        ra, rb = level_row(a[2]), level_row(b[2])
        seg = np.clip(smooth[x0:x1 + 1], min(ra, rb), max(ra, rb))
        seg = np.maximum.accumulate(seg) if rb > ra else np.minimum.accumulate(seg)
        seg[0], seg[-1] = ra, rb
        out[x0:x1 + 1] = seg
        ramps.append([int(x0), int(x1), a[2], b[2]])
    if runs:  # antes del primer tramo / despues del ultimo (no deberia pasar: todas empiezan y acaban en el 0)
        out[:runs[0][0]] = level_row(runs[0][2])
        out[runs[-1][1] + 1:] = level_row(runs[-1][2])
    return out, runs, ramps


def simplify(points, tol):
    """Ramer-Douglas-Peucker sobre [(x, y)]."""
    if len(points) < 3:
        return points
    (x0, y0), (x1, y1) = points[0], points[-1]
    best, index = -1.0, 0
    for i in range(1, len(points) - 1):
        x, y = points[i]
        d = abs(y - (y0 + (y1 - y0) * (x - x0) / (x1 - x0))) if x1 != x0 else abs(y - y0)
        if d > best:
            best, index = d, i
    if best <= tol:
        return [points[0], points[-1]]
    return simplify(points[:index + 1], tol)[:-1] + simplify(points[index:], tol)


def clear_spans(a, state, runs):
    """Huecos de los tramos llanos donde caben pinchos: superficie limpia y nada encima en SPIKE_ROWS filas."""
    w = a.shape[1]
    spans = []
    for x0, x1, lv in runs:
        row = level_row(lv)
        free = np.zeros(w, bool)
        cols = np.arange(x0, x1 + 1)
        top = max(0, row - SPIKE_ROWS)
        free[cols] = (state[cols] == 0) & ~a[top:row - 1, cols].any(axis=0) & a[row, cols]
        c = x0
        while c <= x1:
            if not free[c]:
                c += 1
                continue
            s = c
            while c <= x1 and free[c]:
                c += 1
            s2, e2 = s + CLEAR_MARGIN, c - 1 - CLEAR_MARGIN
            if e2 - s2 >= 24:
                spans.append([int(s2), int(e2)])
    return spans


def analyze_floors(mod, debug_dir=None):
    floors = []
    report = []
    for fid in range(1, FLOOR_COUNT + 1):
        img = Image.open(io.BytesIO(mod.image(STARVED + 'images/prey/floor-variants/%d/floor1' % fid))).convert('RGBA')
        a = np.array(img)[..., 3] > 0
        h, w = a.shape
        raw, state = trace_track(a)
        prof, runs, ramps = clean_profile(raw)
        points = simplify([(float(x), float(prof[x])) for x in range(w)], 0.5)
        clear = clear_spans(a, state, runs)
        floors.append({
            'id': fid, 'width': w, 'height': h,
            'profile': [[int(round(x)), round(y, 2)] for x, y in points],
            'flats': [[int(r[0]), int(r[1]), r[2]] for r in runs],
            'ramps': ramps,
            'clear': clear,
        })
        bumps = int((np.abs(raw - prof) > 2).sum())
        report.append('suelo %d (%dx%d): %d tramos llanos (niveles %s), %d rampas (largos %s), %d huecos para pinchos, '
                      '%d columnas con adorno encima, %d sin pista, %d aplanadas' % (
                          fid, w, h, len(runs), sorted(set(r[2] for r in runs)), len(ramps),
                          [r[1] - r[0] for r in ramps], len(clear), int((state == 1).sum()), int((state == 2).sum()), bumps))
        if debug_dir:
            debug_floor(img, raw, prof, state, runs, ramps, clear, os.path.join(debug_dir, 'floor%d.png' % fid))
    S.write_json('data/%s/floors.json' % SONG, {
        '_comment': 'Deducido de los pixeles de images/prey/floor-variants/N/floor1 por tools/ports/prey.py. '
                    'Coordenadas en pixeles de textura (x6 en el mundo). profile = puntos [x, fila de la superficie]; '
                    'flats = [x0, x1, nivel]; ramps = [x0, x1, nivel de, nivel a]; clear = [x0, x1] donde caben pinchos. '
                    'Nivel n = fila 416 - 64 n.',
        'levelRow': LEVEL0_ROW, 'levelStep': LEVEL_STEP, 'floors': floors})
    return report


def debug_floor(img, raw, prof, state, runs, ramps, clear, out):
    """La textura del suelo sobre azul, a la mitad. Rojo: linea final; naranja: lo seguido en bruto donde difiere;
    verde: tramos llanos; magenta: rampas; amarillo: huecos para pinchos; blanco: columnas sin pista."""
    os.makedirs(os.path.dirname(out), exist_ok=True)
    k = 2
    base = Image.new('RGBA', img.size, (30, 70, 130, 255))
    base.alpha_composite(img)
    base = base.resize((img.width // k, img.height // k), Image.NEAREST)
    d = ImageDraw.Draw(base)
    for x0, x1, lv in runs:
        y = level_row(lv) / k + 18
        d.line([(x0 / k, y), (x1 / k, y)], fill=(0, 230, 0, 255), width=2)
        d.text((x0 / k + 2, y + 2), 'nivel %d' % lv, fill=(0, 230, 0, 255))
    for x0, x1, a, b in ramps:
        y = (level_row(a) + level_row(b)) / 2 / k + 18
        d.line([(x0 / k, y), (x1 / k, y)], fill=(255, 0, 255, 255), width=2)
        d.text((x0 / k, y + 3), '%d px' % (x1 - x0), fill=(255, 0, 255, 255))
    for x0, x1 in clear:
        y = min(prof[x0], prof[x1]) / k - 20
        d.line([(x0 / k, y), (x1 / k, y)], fill=(255, 230, 0, 255), width=3)
    diff = [(x / k, raw[x] / k - 3) for x in range(len(raw)) if abs(raw[x] - prof[x]) > 2]
    for p in diff:
        d.point(p, fill=(255, 150, 0, 255))
    for x in range(len(state)):
        if state[x] == 2:
            d.point((x / k, prof[x] / k - 6), fill=(255, 255, 255, 255))
    d.line([(x / k, prof[x] / k - 1) for x in range(len(prof))], fill=(255, 30, 30, 255), width=2)
    base.convert('RGB').save(out)


# ---------------------------------------------------------------- todo
def main():
    if not os.path.isdir(S.SRC):
        raise SystemExit('No existe la carpeta del mod: ' + S.SRC)
    debug_dir = next((a.split('=', 1)[1] for a in sys.argv[1:] if a.startswith('--debug-floors=')), None)
    mod = S.Mod(S.SRC)
    notes, events = port_chart(mod)
    port_stage()
    port_characters(mod)
    port_images(mod)
    port_sounds(mod)
    port_shaders(mod)
    for line in analyze_floors(mod, debug_dir):
        print(line)
    total = sum(os.path.getsize(path) for path in set(S.copied))
    print('prey: %d notas, %d eventos; %d archivos, %.1f MB' % (notes, events, len(set(S.copied)), total / 1048576))
    print('Falta (no lo toca este script): weekList.txt -> fp_sonic_exe (si no esta); stageList.txt -> prey; '
          'characterList.txt -> %s; fp_sonic_exe.json -> ["Prey", "prey-furnace", [146, 113, 253]]' % ', '.join(CHARACTERS.values()))


if __name__ == '__main__':
    main()
