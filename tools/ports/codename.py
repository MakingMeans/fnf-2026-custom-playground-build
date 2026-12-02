"""Conversor de Codename Engine a Psych 1.0: piezas comunes de los ports de mods de Codename.

Lo usan tools/ports/hakurei.py y lo usaran los de Gorefield y Friday Night Dustin'. Se parte de lo que ya se
probo con World of Chaos (tools/ports/world_of_chaos.py, que no se toca y sigue funcionando por su cuenta) y se
generaliza:
  - Chart (charts/<dificultad>.json + events.json + meta.json) -> psych_v1: varios cambios de BPM, tipos de nota
    por indice, cualquier numero de strumlines (se elige cual es la del jugador y cual la del rival; las demas
    salen aparte para cantantes extra: ver write_extra_singers y source/states/stages/objects/ExtraSingers.hx),
    eventos convertibles con un gancho y descarte de los que caen despues del final de la cancion.
  - Escenario XML: posiciones, escala, desplazamientos de camara y "volteado" de cada hueco (read_stage).
  - Personaje XML -> JSON de Psych con las cuentas de Codename (convert_character), multiatlas incluido
    (sprite="a,b" o nodos <spritesheet>/<sheet>) y reduccion de textura opcional (tools/ports/texture_fit.py).
  - Audio y video: duracion, .ogg que en realidad son WAV -> OGG Vorbis de verdad, video a 720p 60 fps. Usan el
    ffmpeg de Krita (el unico que hay; no se pueden instalar paquetes): variable de entorno FFMPEG para otro.

Indices de strumline: los eventos de Codename ("Camera Movement", "Alt Animation Toggle", "Play Animation"...)
nombran strumlines por su indice del chart de Codename. Se guardan tal cual y el escenario (states/stages/
CodenameStage.hx) los traduce con `playerLine` / `opponentLine` (y sus cantantes extra).
"""
import json
import os
import re
import shutil
import subprocess
import xml.etree.ElementTree as ET

import texture_fit

FFMPEG = os.environ.get('FFMPEG', 'C:/Program Files/Krita (x64)/bin/ffmpeg.exe')
FFPROBE = os.environ.get('FFPROBE', os.path.join(os.path.dirname(FFMPEG), 'ffprobe.exe'))

SING = ('singLEFT', 'singDOWN', 'singUP', 'singRIGHT')


# ------------------------------------------------------------------ utilidades
def write_json(path, value):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(json.dumps(value, indent='\t', ensure_ascii=False) + '\n')


def read_json(path):
    with open(path, encoding='utf-8-sig') as f:
        return json.load(f)


def copy_file(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copyfile(src, dst)


def copy_xml(src, dst, image_name=None):
    """Copia un XML quitandole el BOM (el parser de Haxe puede atascarse con el) y, si se pide, cambiando el
    imagePath del atlas al nombre nuevo."""
    text = open(src, encoding='utf-8-sig').read()
    if image_name is not None:
        text = re.sub(r'imagePath="[^"]*"', 'imagePath="%s"' % image_name, text, count=1)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


def parse_indices(text):
    """CoolUtil.parseNumberRange de Codename: "0..9" o "1,2,5..7"."""
    out = []
    for part in str(text).split(','):
        part = part.strip()
        if '..' in part:
            a, b = part.split('..')
            out.extend(range(int(a), int(b) + 1))
        elif part:
            out.append(int(part))
    return out


def sparrow_frames(xml_path):
    """[(nombre, ancho de origen, alto de origen)] de un atlas Sparrow, en orden."""
    return [(s['name'], int(float(s.get('frameWidth', s['width']))), int(float(s.get('frameHeight', s['height']))))
            for s in texture_fit.read_sparrow(xml_path)]


# ------------------------------------------------------------------ escenario
#: Huecos por defecto de Codename (Stage.getDefaultPos): x, y, scroll, volteado. "Volteado" decide si el
#: personaje se crea como jugador (Character(..., isPlayer = stage.isCharFlipped(hueco, tipo == 1))).
DEFAULT_SLOTS = {
    'boyfriend': {'x': 770.0, 'y': 100.0, 'scroll': 1.0, 'flip': True},
    'girlfriend': {'x': 400.0, 'y': 130.0, 'scroll': 0.95, 'flip': False},
    'dad': {'x': 100.0, 'y': 100.0, 'scroll': 1.0, 'flip': False},
}
_SLOT_NAMES = {'boyfriend': 'boyfriend', 'bf': 'boyfriend', 'player': 'boyfriend', 'girlfriend': 'girlfriend',
               'gf': 'girlfriend', 'dad': 'dad', 'opponent': 'dad'}


def read_stage(xml_path):
    """Escenario XML de Codename -> {'zoom', 'startCam', 'slots': {hueco: {...}}, 'root': Element}.
    Cada hueco: x, y, scroll, flip, scale (x, y), camxoffset, camyoffset, alpha. Los que no salen en el XML
    llevan los valores por defecto de Codename (zoom por defecto 1.05)."""
    root = ET.parse(xml_path).getroot()

    def num(node, name, default):
        try:
            return float(node.get(name)) if node.get(name) is not None else default
        except ValueError:
            return default

    slots = {}
    for name, base in DEFAULT_SLOTS.items():
        slots[name] = dict(base, scale=[1.0, 1.0], camxoffset=0.0, camyoffset=0.0, alpha=1.0, node=None)
    for node in root:
        slot = _SLOT_NAMES.get(node.tag)
        if slot is None:
            continue
        s = slots[slot]
        s['node'] = node
        s['x'], s['y'] = num(node, 'x', s['x']), num(node, 'y', s['y'])
        s['camxoffset'], s['camyoffset'] = num(node, 'camxoffset', 0), num(node, 'camyoffset', 0)
        s['alpha'] = num(node, 'alpha', 1)
        if node.get('flip') is not None or node.get('flipX') is not None:
            s['flip'] = node.get('flip') == 'true' or node.get('flipX') == 'true'
        if node.get('scale') is not None:
            s['scale'] = [num(node, 'scale', 1)] * 2
        s['scale'] = [num(node, 'scalex', s['scale'][0]), num(node, 'scaley', s['scale'][1])]
        s['scroll'] = num(node, 'scroll', s['scroll'])
    return {
        'zoom': num(root, 'zoom', 1.05),
        'startCam': [num(root, 'startCamPosX', 0), num(root, 'startCamPosY', 0)],
        'slots': slots,
        'root': root,
    }


# ------------------------------------------------------------------ personajes
def character_sheets(xml_root, default_name):
    """Atlas de un personaje: el de sprite= (o el nombre del personaje) y los de <spritesheet>/<sheet>.
    Admite tambien sprite="a,b" (forma de Psych)."""
    sprite = xml_root.get('sprite', default_name)
    sheets = [p.strip() for p in sprite.split(',') if p.strip()]
    for node in xml_root:
        if node.tag in ('spritesheet', 'sheet'):
            path = node.get('path') or (node.text or '').strip()
            if path:
                if path.startswith('characters/'):
                    path = path[len('characters/'):]
                if path not in sheets:
                    sheets.append(path)
    return sheets


def convert_character(xml_path, atlas_dir, *, image_prefix, slot=None, codename_player=None, psych_player=False,
                      icon_names=None, texture_factor=1.0, out_images_dir=None, swap_variants=None, extra=None):
    """XML de personaje de Codename -> (JSON de Psych, info).

    Parametros:
      xml_path        data/characters/<nombre>.xml del mod
      atlas_dir       carpeta images/characters/ del mod
      image_prefix    ruta en images/ del juego donde iran los atlas, p. ej. 'characters/hakurei-ii/'
      slot            hueco del escenario (de read_stage): posicion, escala, camxoffset/camyoffset y volteado
      codename_player lo que Codename pasa como isPlayer al crear el personaje: el volteado del hueco
                      (por defecto el de slot; sin slot, psych_player)
      psych_player    va en el hueco del jugador de Psych (boyfriend)
      icon_names      {icono del mod: icono aqui}
      texture_factor  reduce los atlas (texture_fit) y compensa escala y offsets
      out_images_dir  carpeta images/ del juego (si se da, copia o reduce los atlas ahi)
      swap_variants   variantes de singLEFT/singRIGHT que se intercambian al voltear (None = todas las que
                      tenga, como el Codename actual; ('', 'miss') = como el Codename 1.1.0 de World of Chaos)
      extra           campos extra para el JSON

    Las cuentas (las de world_of_chaos.py, generalizadas). Codename dibuja el personaje en P (posicion del hueco)
    con offset = -G (G = x/y del XML; +G.x si sus offsets van "volteados"), el offset de cada animacion F va ANTES
    de la escala (frameOffset) y la escala total es la del XML por la del hueco (s). Si isPlayer != isPlayer del
    XML (rev), lo dibuja volteado dos veces (flipX y escala negativa) e intercambia singLEFT/singRIGHT. Psych pone
    los offsets despues de la escala y no hace nada de eso. Con o = centro del primer fotograma del atlas y
    W = ancho de origen de los fotogramas de la animacion:
      normal: posicion ( G.x, G.y), offset (s * F.x, s * F.y)
      rev:    posicion (-G.x, G.y), offset (-s * (F.x + 2 * o.x - W), s * F.y)
    El volteado visible en Codename es flipX(XML) xor isPlayer; Psych voltea al jugador por su cuenta, asi que
    flip_x = flipX(XML) xor isPlayer(Codename) xor isPlayer(Psych).
    Camara de Codename: centro del primer fotograma SIN escalar (Codename pone la escala antes de cargar el atlas;
    al cargarlo el ancho vuelve al del fotograma) + (-100 jugador / 150 si no, -100) + G + camx/camy del XML +
    camxoffset/camyoffset del hueco. Va en camera_position: el escenario la suma a la posicion del personaje
    (char.x - positionArray[0] + cameraPosition[0]; ver CodenameStage.codenameCamPos).
    """
    name = os.path.splitext(os.path.basename(xml_path))[0]
    root = ET.parse(xml_path).getroot()
    att = root.attrib
    gx, gy = float(att.get('x', 0)), float(att.get('y', 0))
    slot_scale = slot['scale'] if slot else [1.0, 1.0]
    xml_scale = float(att.get('scale', 1))
    scale = xml_scale * slot_scale[0]  # Psych solo tiene una escala: se usa la X
    flip = att.get('flipX') == 'true'
    player_offsets = att.get('isPlayer') == 'true'
    if codename_player is None:
        codename_player = slot['flip'] if slot else psych_player
    rev = codename_player != player_offsets
    hold = float(att.get('holdTime', 4))
    sheets = character_sheets(root, name)

    frames = []
    for sheet in sheets:
        frames += sparrow_frames(os.path.join(atlas_dir, sheet + '.xml'))
    first_w, first_h = frames[0][1], frames[0][2]

    def frame_width(prefix):
        for f in frames:
            if f[0].startswith(prefix):
                return f[1]
        return first_w

    anims = []
    for node in root.findall('anim'):
        a = node.attrib
        anims.append({
            'anim': a['name'], 'name': a['anim'], 'fps': float(a.get('fps', att.get('defFps', 24))),
            'loop': a.get('loop') == 'true' or a.get('type', '').lower() == 'loop',
            'indices': parse_indices(a['indices']) if 'indices' in a else [],
            'x': float(a.get('x', 0)), 'y': float(a.get('y', 0)),
        })

    if rev:  # swapLeftRightAnimations()
        by_name = {a['anim']: a for a in anims}
        variants = swap_variants
        if variants is None:
            variants = [''] + [a['anim'][len('singRIGHT'):] for a in anims
                               if a['anim'].startswith('singRIGHT') and a['anim'] != 'singRIGHT']
        for v in variants:
            left, right = by_name.get('singLEFT' + v), by_name.get('singRIGHT' + v)
            if left is not None:
                left['anim'] = 'singRIGHT' + v
            if right is not None:
                right['anim'] = 'singLEFT' + v

    out_anims = []
    for a in anims:
        if rev:
            off_x = -scale * (a['x'] + 2 * (first_w * 0.5) - frame_width(a['name']))
        else:
            off_x = scale * a['x']
        out_anims.append({'anim': a['anim'], 'name': a['name'], 'fps': round(a['fps']), 'loop': a['loop'],
                          'indices': a['indices'], 'offsets': [off_x, scale * a['y']]})
    # con "-alt" activo Psych pide singXmiss-alt; Codename usaba la normal si no existia
    names = {a['anim'] for a in out_anims}
    for d in ('LEFT', 'DOWN', 'UP', 'RIGHT'):
        miss = next((a for a in out_anims if a['anim'] == 'sing%smiss' % d), None)
        if miss is not None and 'sing%s-alt' % d in names and 'sing%smiss-alt' % d not in names:
            out_anims.append(dict(miss, anim='sing%smiss-alt' % d))
    out_anims.sort(key=lambda a: a['anim'])

    cam_x = first_w * 0.5 + (-100 if codename_player else 150) + gx + float(att.get('camx', 0)) + (slot['camxoffset'] if slot else 0)
    cam_y = first_h * 0.5 - 100 + gy + float(att.get('camy', 0)) + (slot['camyoffset'] if slot else 0)

    # reduccion de textura: escala / f y offsets corregidos (texture_fit.compensate_offset)
    info = {'sheets': sheets, 'texture': []}
    factor = float(texture_factor)
    new_first = (first_w, first_h)
    if out_images_dir is not None:
        for i, sheet in enumerate(sheets):
            src_png = os.path.join(atlas_dir, sheet + '.png')
            src_xml = os.path.join(atlas_dir, sheet + '.xml')
            dst_png = os.path.join(out_images_dir, *(image_prefix + sheet + '.png').split('/'))
            dst_xml = os.path.join(out_images_dir, *(image_prefix + sheet + '.xml').split('/'))
            fit = texture_fit.fit_sparrow(src_png, src_xml, dst_png, dst_xml, factor)
            info['texture'].append((sheet, fit))
            if i == 0:
                new_first = fit['first_frame_after']
    if factor < 1:
        origin_old = (first_w * 0.5, first_h * 0.5)
        origin_new = (new_first[0] * 0.5, new_first[1] * 0.5)
        for a in out_anims:
            a['offsets'] = texture_fit.compensate_offset(a['offsets'], origin_old, origin_new, scale, factor)
    for a in out_anims:
        a['offsets'] = [round(a['offsets'][0], 2), round(a['offsets'][1], 2)]

    icon = att.get('icon', name)
    color = att.get('color', '#A1A1A1').lstrip('#')
    if len(color) == 8:
        color = color[2:]  # #AARRGGBB
    data = {
        'animations': out_anims,
        'no_antialiasing': att.get('antialiasing') == 'false',
        'image': ','.join(image_prefix + s for s in sheets),
        'position': [-gx if rev else gx, gy],
        'healthicon': (icon_names or {}).get(icon, icon),
        'flip_x': (flip != codename_player) != psych_player,
        'healthbar_colors': [int(color[i:i + 2], 16) for i in (0, 2, 4)],
        'camera_position': [round(cam_x, 2), round(cam_y, 2)],
        'sing_duration': round(hold / 1.1, 3),  # Codename: holdTime pasos; Psych: 1.1 pasos por unidad
        'scale': round(scale / factor, 6) if factor < 1 else scale,
        'vocals_file': '',
    }
    if extra:
        data.update(extra)
    info.update({'scale': scale, 'factor': factor, 'rev': rev, 'codename_player': codename_player})
    return data, info


# ------------------------------------------------------------------ chart
def load_chart(song_dir, difficulty):
    """(chart, eventos, meta) de songs/<cancion>/ de Codename. Los eventos son los del chart mas los de
    events.json, ordenados por tiempo (estable: a la vez, en el orden en que venian)."""
    chart = read_json(os.path.join(song_dir, 'charts', difficulty + '.json'))
    events = list(chart.get('events', []))
    events_path = os.path.join(song_dir, 'events.json')
    if os.path.exists(events_path):
        extra = read_json(events_path)
        events += extra['events'] if isinstance(extra, dict) else extra
    meta_path = os.path.join(song_dir, 'meta.json')
    meta = read_json(meta_path) if os.path.exists(meta_path) else {}
    events.sort(key=lambda e: e['time'])
    return chart, events, meta


def tempo_changes(start_bpm, events):
    """[(tiempo ms, bpm)] empezando en 0. Lee "BPM Change" ([bpm]). "Continuous BPM Change" no esta en Psych:
    se aplica de golpe al empezar (aviso)."""
    out = [(0.0, float(start_bpm))]
    for e in events:
        if e['name'] in ('BPM Change', 'Continuous BPM Change'):
            if e['name'] != 'BPM Change':
                print('aviso: "%s" en %.0f ms se aplica de golpe' % (e['name'], e['time']))
            bpm = float(e['params'][0])
            if e['time'] <= 0.5:
                out[0] = (0.0, bpm)
            elif bpm != out[-1][1]:
                out.append((float(e['time']), bpm))
    return out


def build_sections(changes, end_time, beats=4):
    """Secciones de psych_v1 que cuadran con los cambios de BPM.

    Psych solo cambia el BPM al empezar una seccion, pero admite secciones de cualquier numero entero de pasos
    (sectionBeats en cuartos de pulso: Conductor.mapBPMChanges redondea a pasos). Cada cambio se redondea al paso
    mas cercano (como mucho medio paso de diferencia: lo avisa si pasa de 1 ms) y la seccion de antes se acorta
    para que el cambio caiga justo al empezar la siguiente. Devuelve [{'start', 'bpm', 'steps', 'change'}]."""
    sections = []
    t = 0.0
    bpm = changes[0][1]
    pending = list(changes[1:])
    full = beats * 4
    changed = False
    while t < end_time + 4000 or not sections:
        # los cambios que caen al empezar esta seccion (redondeados al paso)
        while pending and int(round((pending[0][0] - t) / (60000.0 / bpm / 4))) <= 0:
            ct, cbpm = pending.pop(0)
            if abs(t - ct) > 1:
                print('aviso: el cambio a %g BPM de %.1f ms queda en %.1f ms (%+.1f ms)' % (cbpm, ct, t, t - ct))
            bpm = cbpm
            changed = True
        step_ms = 60000.0 / bpm / 4
        steps = full
        if pending:
            steps = min(full, int(round((pending[0][0] - t) / step_ms)))  # > 0 por el bucle de arriba
        sections.append({'start': t, 'bpm': bpm, 'steps': steps, 'change': changed})
        changed = False
        t += steps * step_ms
    return sections


def section_index(sections, time):
    """Indice de la seccion donde cae un tiempo (con medio ms de margen)."""
    lo, hi = 0, len(sections) - 1
    while lo < hi:
        mid = (lo + hi + 1) // 2
        if sections[mid]['start'] <= time + 0.5:
            lo = mid
        else:
            hi = mid - 1
    return lo


def default_event(e, prefix='CNE '):
    """Evento de Codename tal cual: [prefijo + nombre, parametros en JSON, '']. Los lee CodenameStage."""
    return [[prefix + e['name'], json.dumps(e['params'], separators=(',', ':'), ensure_ascii=False), '']]


def character_change_hook(names, player, opponent, prefix='CNE ', other=None):
    """Gancho de eventos para convert_chart: el "Character Change" de Codename ([strumline, indice del personaje,
    personaje nuevo, ...]) pasa al "Change Character" de Psych si es de la strumline del jugador o del rival
    (names = {personaje del mod: nombre aqui}). Lo demas, como default_event (o lo que devuelva `other(e)`)."""
    def hook(e):
        p = e['params']
        line = char = None
        if e['name'] == 'Character Change' and len(p) >= 3:
            line, char = p[0], p[2]
        elif e['name'] == 'Change Character' and len(p) >= 2:  # el de algunos mods: [strumline, personaje]
            line, char = p[0], p[1]
        if line in (player, opponent) and char in names:
            return [['Change Character', 'bf' if line == player else 'dad', names[char]]]
        out = other(e) if other else None
        return out if out is not None else default_event(e, prefix)
    return hook


def convert_chart(chart, events, *, song, player, opponent, bpm, stage, player1, player2, gf='gf',
                  speed=None, note_types=None, event_hook=None, event_prefix='CNE ', end_time=None,
                  camera_event='Camera Movement', extra=None):
    """Chart de Codename -> (chart psych_v1, cantantes extra, resumen).

      player / opponent  indice de la strumline de Codename que va a los carriles 0-3 (jugador) / 4-7 (rival)
      bpm                BPM inicial (el de meta.json)
      note_types         {nombre de Codename: nombre de Psych}, p. ej. {'No Anim Note': 'No Animation'}. Los tipos
                         van por indice: 0 = normal, N = chart['noteTypes'][N - 1]
      event_hook(e)      None = como default_event; si devuelve una lista de [nombre, v1, v2] se usa esa (vacia =
                         se descarta). "BPM Change" ya va en las secciones y nunca llega al gancho
      end_time           se descartan los eventos de despues (ms; por defecto el final de la ultima nota)
      extra              campos extra para el chart (arrowSkin, splashSkin, disableNoteRGB...)

    Las strumlines que no son ni jugador ni rival salen en `extras` ({indice: {'name', 'type', 'position',
    'visible', 'notes': [[ms, direccion 0-3, duracion ms, tipo]]}}) para write_extra_singers."""
    lines = chart['strumLines']
    type_names = chart.get('noteTypes', []) or []
    note_types = note_types or {}

    def type_of(n):
        idx = int(n.get('type', 0) or 0)
        if idx <= 0 or idx > len(type_names):
            return ''
        raw = type_names[idx - 1]
        return note_types.get(raw, raw)

    last_note = 0.0
    for line in lines:
        for n in line.get('notes', []):
            last_note = max(last_note, n['time'] + n.get('sLen', 0))
    if end_time is None:
        end_time = last_note
    changes = tempo_changes(bpm, events)
    sections_info = build_sections(changes, max(last_note, end_time))

    cam_events = [e for e in events if e['name'] == camera_event]
    sections = []
    for i, s in enumerate(sections_info):
        target = player
        for e in cam_events:
            if e['time'] <= s['start'] + 1:
                target = e['params'][0]
        sections.append({
            'sectionNotes': [], 'sectionBeats': s['steps'] / 4, 'mustHitSection': target == player,
            'gfSection': False, 'altAnim': False, 'changeBPM': s['change'], 'bpm': s['bpm'],
        })

    stats = {'notes': 0, 'events': 0, 'skipped_events': 0, 'types': {}}
    extras = {}
    for index, line in enumerate(lines):
        notes = line.get('notes', [])
        if index == player or index == opponent:
            base = 0 if index == player else 4
            for n in notes:
                kind = type_of(n)
                note = [n['time'], int(n['id']) % 4 + base, n.get('sLen', 0) or 0]
                if kind:
                    note.append(kind)
                    stats['types'][kind] = stats['types'].get(kind, 0) + 1
                sections[section_index(sections_info, n['time'])]['sectionNotes'].append(note)
                stats['notes'] += 1
        else:
            chars = line.get('characters') or []
            extras[index] = {
                'name': chars[0] if chars else 'line%d' % index, 'characters': chars, 'type': line.get('type'),
                'position': line.get('position'), 'visible': line.get('visible', True),
                'notes': sorted([[n['time'], int(n['id']) % 4, n.get('sLen', 0) or 0, type_of(n)] for n in notes]),
            }
    for section in sections:
        section['sectionNotes'].sort(key=lambda note: (note[0], note[1]))

    psych_events = {}
    for e in events:
        if e['name'] in ('BPM Change', 'Continuous BPM Change'):
            continue
        if e['time'] > end_time:
            stats['skipped_events'] += 1
            continue
        out = event_hook(e) if event_hook else None
        if out is None:
            out = default_event(e, event_prefix)
        for entry in out:
            psych_events.setdefault(e['time'], []).append(entry)
            stats['events'] += 1

    out = {
        'song': song, 'notes': sections, 'events': [[t, psych_events[t]] for t in sorted(psych_events)],
        'bpm': changes[0][1], 'speed': speed if speed is not None else chart.get('scrollSpeed', 1),
        'needsVoices': True, 'player1': player1, 'player2': player2, 'gfVersion': gf, 'stage': stage,
        'format': 'psych_v1', 'offset': 0, 'arrowSkin': '', 'splashSkin': '',
    }
    if extra:
        out.update(extra)
    stats['bpm_changes'] = [(round(t, 1), b) for t, b in changes]
    stats['sections'] = len(sections)
    return out, extras, stats


def extra_singers_data(extras, rename=None):
    """{nombre: [[ms, direccion, duracion, tipo], ...]} de las strumlines extra (vacias fuera). El nombre es el
    del primer personaje de la strumline (o rename[indice] / rename[personaje]); si se repite, -2, -3..."""
    rename = rename or {}
    out = {}
    for index in sorted(extras):
        line = extras[index]
        if not line['notes']:
            continue
        name = rename.get(index, rename.get(line['name'], line['name']))
        base, k = name, 2
        while name in out:
            name = '%s-%d' % (base, k)
            k += 1
        out[name] = line['notes']
    return out


def write_extra_singers(path, extras, rename=None):
    """Escribe data/<cancion>/extra-singers.json para states/stages/objects/ExtraSingers.hx (tipos de nota: ''
    normal, 'Alt Animation' y 'No Animation' se entienden). Devuelve el diccionario escrito (o None si no habia
    ninguna strumline extra con notas: entonces borra un archivo viejo si lo hubiera)."""
    data = extra_singers_data(extras, rename)
    if not data:
        if os.path.exists(path):
            os.remove(path)
        return None
    write_json(path, data)
    return data


# ------------------------------------------------------------------ audio y video
def _run(args):
    return subprocess.run(args, capture_output=True, text=True, encoding='utf-8', errors='replace')


def probe(path):
    """{'duration', 'codec', 'format'} del primer flujo (ffprobe)."""
    r = _run([FFPROBE, '-v', 'error', '-show_entries', 'format=duration,format_name:stream=codec_name',
              '-of', 'json', path])
    data = json.loads(r.stdout or '{}')
    streams = data.get('streams') or [{}]
    fmt = data.get('format') or {}
    return {'duration': float(fmt.get('duration', 0) or 0), 'codec': streams[0].get('codec_name'),
            'format': fmt.get('format_name')}


def is_real_ogg_vorbis(path):
    with open(path, 'rb') as f:
        head = f.read(4)
    return head == b'OggS' and probe(path)['codec'] == 'vorbis'


def convert_audio(src, dst):
    """Copia un .ogg si es OGG Vorbis de verdad; si no (WAV con extension .ogg, opus...), lo pasa a OGG Vorbis con
    el codificador de ffmpeg (el nativo, que solo hace estereo: se fuerza a 2 canales y 44,1 kHz).
    Devuelve 'copiado' o 'convertido'."""
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if is_real_ogg_vorbis(src):
        shutil.copyfile(src, dst)
        return 'copiado'
    r = _run([FFMPEG, '-hide_banner', '-loglevel', 'error', '-y', '-i', src, '-c:a', 'vorbis', '-strict', '-2',
              '-ac', '2', '-ar', '44100', '-b:a', '128k', dst])
    if r.returncode != 0:
        raise RuntimeError('ffmpeg no pudo convertir %s: %s' % (src, r.stderr))
    return 'convertido'


def reencode_video(src, dst, width=1280, height=720, fps=60, bitrate='5M', maxrate='8M'):
    """Video a width x height y fps (H.264 de OpenH264, el que trae el ffmpeg de Krita, perfil High) con el
    audio tal cual. Devuelve (bytes antes, bytes despues)."""
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    r = _run([FFMPEG, '-hide_banner', '-loglevel', 'error', '-y', '-i', src,
              '-vf', 'fps=%d,scale=%d:%d:flags=lanczos' % (fps, width, height),
              '-c:v', 'libopenh264', '-profile:v', 'high', '-rc_mode', 'bitrate', '-b:v', bitrate, '-maxrate', maxrate,
              '-g', str(fps * 2), '-c:a', 'copy', '-movflags', '+faststart', dst])
    if r.returncode != 0:
        raise RuntimeError('ffmpeg no pudo recodificar %s: %s' % (src, r.stderr))
    return os.path.getsize(src), os.path.getsize(dst)


# ------------------------------------------------------------------ listas de Psych
def add_to_list(path, entry):
    """Anade una linea a una lista de assets/shared (stageList.txt, characterList.txt) si no estaba."""
    with open(path, encoding='utf-8') as f:
        lines = [line.strip() for line in f.read().splitlines()]
    if entry in lines:
        return False
    lines = [line for line in lines if line] + [entry]
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')
    return True
