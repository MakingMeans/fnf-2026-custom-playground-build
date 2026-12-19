"""Busca y baja los videos originales del pack Vocaloid en mejor calidad (docs/VIDEOS_VOCALOID_HQ.md).

Usa el yt-dlp y el ffmpeg que el usuario ya tiene (C:/Users/david/Documents/Playlist/mp3Converter). Solo baja la
imagen (nunca el audio). Pasos:

  python tools/vocaloid_hq.py buscar      busca en YouTube cada cancion (no baja nada): candidatos.json y candidatos.txt
                                          (hasta 4 por cancion, que duren como el video del mod y sin letras de relleno)
  python tools/vocaloid_hq.py descargar   por cada cancion que falte, baja sus candidatos a 240p uno a uno, los compara
                                          con el video del mod y, del primero que sea el mismo video, baja la imagen a
                                          720p como <carpeta>.<ext>. Resumen en descarga.txt
  python tools/vocaloid_hq.py comprobar   vuelve a comparar los ya bajados con los del mod (comprobacion.txt)

Hace falta un yt-dlp reciente (YouTube cambia a menudo: el de marzo de 2026 ya da 403 en diciembre) y Node instalado
(yt-dlp lo usa para el reto en JavaScript que pide YouTube).
Para forzar un video: una linea "carpeta URL" en elegidos.txt (se comprueba igual). Para repetir uno, borrar su archivo.
Como compara: miniaturas de 16x9 en gris a 5 por segundo, correlacionadas con cada desfase; el desfase es el segundo del
video nuevo cuando el del mod esta en 0.

Opciones: --salida CARPETA (por defecto D:/fnf-mods/vocaloid-hq), --solo a,b (solo esas canciones).

Como busca: el video tiene que durar como el del mod (assets/videos/vocaloid/<carpeta>.mp4) o algo mas (de 2 s menos a
75 s mas: intros y creditos se recortan luego); se descartan covers, nightcore, versiones de FNF, chiptune, horas en
bucle, etc.; suma si el canal o el titulo son del autor. La busqueda solo ordena: lo que decide es la comparacion.
"""
import json
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = 'C:/Users/david/Documents/Playlist/mp3Converter'
YTDLP = os.environ.get('YTDLP', TOOLS + '/download/yt-dlp.exe')
FFMPEG_DIR = os.environ.get('FFMPEG_DIR', TOOLS + '/ffmpeg-8.0-essentials_build/bin')
MOD_VIDEOS = os.path.join(ROOT, 'assets', 'videos', 'vocaloid')
DEFAULT_OUT = 'D:/fnf-mods/vocaloid-hq'
MAX_CANDIDATES = 4
# YouTube pide resolver un reto en JavaScript para dar los datos del video (sin el, error 403). yt-dlp solo busca deno;
# Node vale igual y el usuario lo tiene instalado.
JS_ARGS = ['--js-runtimes', 'node'] if shutil.which('node') else []
forbidden = []  # descargas que YouTube rechazo con 403 (yt-dlp desfasado)

# carpeta -> (busqueda, palabras del autor o la version que suman si salen en canal o titulo)
SONGS = {
    'mesmerizer': ('32ki メズマライザー Mesmerizer', ['32ki']),
    'teto-the-31st': ('HalloCel 重音テト 31st', ['hallocel', 'はろける']),
    'looping-the-rooms': ('rusion Looping the Rooms 初音ミク', ['rusion']),
    'young-girl-a': ('siinamota 少女A', ['siinamota', '椎名もた']),
    'baumkuchen-end-credits': ('Amala バウムクーヘンエンドロール', ['amala']),
    'kyu-kurarin': ('いよわ きゅうくらりん', ['iyowa', 'いよわ']),
    'retry-now': ('いますぐ輪廻 NAKISO 初音ミク', ['nakiso']),
    'butcher-vanity': ('FLAVOR FOLEY Butcher Vanity', ['flavor foley', 'vane lily']),
    'bake-no-hana': ('NAKISO 化けの花', ['nakiso']),
    'bad-apple': ('東方 Bad Apple!! PV 影絵', ['影絵', 'shadow']),
    'popipo': ('ぽっぴっぽー 初音ミク ラマーズP', ['ラマーズ', 'lamaze']),
    'monitoring': ('DECO*27 モニタリング feat. 初音ミク', ['deco*27']),
    'weathergirl': ('FLAVOR FOLEY Weathergirl', ['flavor foley']),
    'static': ('FLAVOR FOLEY Static Hatsune Miku', ['flavor foley']),
    'spoken-for': ('FLAVOR FOLEY Spoken For Kasane Teto', ['flavor foley']),
    'human': ('FLAVOR FOLEY Human Miki', ['flavor foley']),
    'ego-renegade-boy': ('FLAVOR FOLEY Ego Renegade Boy', ['flavor foley']),
    'tetoris': ('柊マグネタイト テトリス', ['柊マグネタイト', 'hiiragi']),
    'hito-mania': ('原口沙輔 人マニア', ['原口沙輔', 'sasuke']),
    'medicine': ('原口沙輔 メディスン', ['原口沙輔', 'sasuke']),
    'birdbrain': ('JamieP Birdbrain Kasane Teto', ['jamiep']),
    'machine-love': ('JamieP Machine Love', ['jamiep', 'jamie paige']),
    'so-sorry': ('ePiaeon So Sorry', ['epiaeon']),
    'ievan-polkka': ('Ievan Polkka Project DIVA PV', ['diva', 'pv']),
    'toxic-gossip-train': ('Snappydoodle Toxic Gossip Train Kasane Teto', ['snappydoodle']),
    'split-dance': ('えいぷ スプリットダンス 初音ミク 重音テト', ['えいぷ', 'eipu']),
    'rabbit-hole': ('Rabbit Hole DECO*27 romaji lyrics', ['deco*27', 'lyrics video']),
    'miku': ('Anamanaguchi Miku ft. Hatsune Miku', ['anamanaguchi', 'hatsune miku']),
    'rolling-girl': ('Rolling Girl feat. Hatsune Miku Project DIVA Arcade Future Tone', ['radart']),
    'world-is-mine': ('World is Mine Project DIVA PV lyrics romaji', ['diva', 'romaji']),
    'konton-boogie': ('jon-YAKITORY 混沌ブギ', ['yakitory']),
    'im-talking-to-you': ("Pinata I'm Talking to You Kasane Teto", ['pinata']),
    'rot-for-clout': ('JamieP Rot for Clout Kasane Teto', ['jamiep']),
    'execution-clap': ('TRAP CHICK 処刑拍手 重音テト', ['trap chick', 'trap_chick']),
    'override': ('吉田夜世 オーバーライド 重音テト', ['吉田夜世', 'yoshida']),
    'larping-the-rooms': ('Larping the Rooms', ['larping']),
    'kyu-kurarin-sekai': ('きゅうくらりん MORE MORE JUMP! 2DMV プロセカ', ['プロジェクトセカイ', 'more more jump', '2dmv']),
    'bake-no-hana-sekai': ('化けの花 25時、ナイトコードで。 プロセカ', ['プロジェクトセカイ', 'ナイトコード', '2dmv']),
    'bad-apple-sekai': ('Bad Apple!! 25時、ナイトコードで。 プロセカ', ['プロジェクトセカイ', 'ナイトコード', '2dmv']),
    'konton-boogie-sekai': ('混沌ブギ ワンダーランズ×ショウタイム 3DMV プロセカ', ['プロジェクトセカイ', 'ワンダーランズ', '3dmv']),
    'override-sekai': ('オーバーライド MORE MORE JUMP! 3DMV プロセカ', ['プロジェクトセカイ', 'more more jump', '3dmv']),
    'monitoring-best-friend-remix': ('DECO*27 モニタリング Best Friend Remix', ['deco*27', 'best friend']),
    'rabbit-hole-metal': ('YABOiMATOi Rabbit Hole metal', ['matoi']),
}

# Los comprobados el 18/12/2026 (el mismo video que el del mod): se prueban antes que lo que salga en la busqueda.
KNOWN = {
    'mesmerizer': 'https://www.youtube.com/watch?v=19y8YTbvri8',
    'teto-the-31st': 'https://www.youtube.com/watch?v=uWMr16O_Aso',
    'looping-the-rooms': 'https://www.youtube.com/watch?v=icBDYkfxpMs',
    'young-girl-a': 'https://www.youtube.com/watch?v=AqI97zHMoQw',
    'baumkuchen-end-credits': 'https://www.youtube.com/watch?v=Dz5rALpx06M',
    'kyu-kurarin': 'https://www.youtube.com/watch?v=2b1IexhKPz4',
    'retry-now': 'https://www.youtube.com/watch?v=3iUgKH8c7p4',
    'butcher-vanity': 'https://www.youtube.com/watch?v=vjBFftpQxxM',
    'bake-no-hana': 'https://www.youtube.com/watch?v=jaSJ4t2ITW8',
    'bad-apple': 'https://www.youtube.com/watch?v=FtutLA63Cp8',
    'popipo': 'https://www.youtube.com/watch?v=iym0rIg_JnU',
    'monitoring': 'https://www.youtube.com/watch?v=kbNdx0yqbZE',
    'weathergirl': 'https://www.youtube.com/watch?v=M7VSEZOQIlg',
    'static': 'https://www.youtube.com/watch?v=KlTNKOnfXFk',
    'spoken-for': 'https://www.youtube.com/watch?v=LvYL8u4p-aM',
    'human': 'https://www.youtube.com/watch?v=hbuNxmAXdNk',
    'ego-renegade-boy': 'https://www.youtube.com/watch?v=OSYmTw6_bjc',
    'tetoris': 'https://www.youtube.com/watch?v=Soy4jGPHr3g',
    'hito-mania': 'https://www.youtube.com/watch?v=HTxwOxFt5d4',
    'medicine': 'https://www.youtube.com/watch?v=F38EuG2dAyM',
    'birdbrain': 'https://www.youtube.com/watch?v=0iVlSNpq8i8',
    'machine-love': 'https://www.youtube.com/watch?v=sqK-jh4TDXo',
    'so-sorry': 'https://www.youtube.com/watch?v=5LbpDCPKen0',
    'ievan-polkka': 'https://www.youtube.com/watch?v=UyezZVAgnxw',
    'toxic-gossip-train': 'https://www.youtube.com/watch?v=BA-Q_82U2Io',
    'split-dance': 'https://www.youtube.com/watch?v=R401j1QAvEg',
    'rabbit-hole': 'https://www.youtube.com/watch?v=yl8lQyaQdGU',
    'miku': 'https://www.youtube.com/watch?v=_-2dIuV34cs',
    'rolling-girl': 'https://www.youtube.com/watch?v=vPlFkyXY6L0',
    'world-is-mine': 'https://www.youtube.com/watch?v=NY__VTIUsiU',
    'konton-boogie': 'https://www.youtube.com/watch?v=1Swg-aBO9eY',
    'im-talking-to-you': 'https://www.youtube.com/watch?v=V4elF7---KQ',
    'rot-for-clout': 'https://www.youtube.com/watch?v=_AjJZEcMdww',
    'execution-clap': 'https://www.youtube.com/watch?v=YcxhmHEykPg',
    'override': 'https://www.youtube.com/watch?v=LLjfal8jCYI',
    'larping-the-rooms': 'https://www.youtube.com/watch?v=S6_pO9xj4iM',
    'kyu-kurarin-sekai': 'https://www.youtube.com/watch?v=vdqVZq-6EbI',
    'bake-no-hana-sekai': 'https://www.youtube.com/watch?v=UFRIsspP9UE',
    'bad-apple-sekai': 'https://www.youtube.com/watch?v=v-fc1zv31zE',
    'konton-boogie-sekai': 'https://www.youtube.com/watch?v=aVXjUksitHU',
    'override-sekai': 'https://www.youtube.com/watch?v=4EWCnotH7vI',
    'monitoring-best-friend-remix': 'https://www.youtube.com/watch?v=C-CYwNz3z8w',
    'rabbit-hole-metal': 'https://www.youtube.com/watch?v=S0TkNGMgbbU',
}

# en el titulo: resubidas con otra imagen, covers y versiones que no son el video del mod
BAD_WORDS = ['lyric', 'lyrics', 'letra', 'subtitulado', 'sub español', 'cover', 'nightcore', 'slowed', 'sped up', 'speed up', 'reverb',
             'hour', 'hours', '1時間', '耐久', 'loop', 'karaoke', 'カラオケ', 'instrumental', 'off vocal', 'fnf', 'funkin',
             'reaction', 'piano', 'guitar cover', 'drum cover', '歌ってみた', '踊ってみた', 'english ver', 'spanish', 'español',
             'mashup', 'animatic', 'fan made', 'fanmade', 'meme', 'shorts', 'trailer', 'teaser', 'xfd', 'live', 'concert',
             'マジカルミライ', 'magical mirai', 'tutorial', '#shorts', 'mmd', 'osu', 'roblox', 'minecraft',
             'nes', 'vrc7', 'fds', '8-bit', '8bit', 'chiptune', 'famitracker', 'sand', '砂絵', 'arrange', 'アレンジ',
             '打ち込んで', 'コマ撮り', 'thai ver', 'на русском', 'diffsinger', 'tiktok', 'mad']


def has_word(title, word):
    """Palabra suelta si es de letras latinas ('loop' no salta con 'Looping'); en japones, tal cual."""
    if word.isascii():
        return re.search(r'(?<![a-z0-9])' + re.escape(word) + r'(?![a-z0-9])', title) is not None
    return word in title


def mod_duration(folder):
    probe = os.path.join(FFMPEG_DIR, 'ffprobe.exe')
    r = subprocess.run([probe, '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0',
                        os.path.join(MOD_VIDEOS, folder + '.mp4')], capture_output=True, text=True)
    return float(r.stdout.strip())


def search(query, count=12):
    r = subprocess.run([YTDLP, '--flat-playlist', '-J', '--no-warnings', '--no-update', f'ytsearch{count}:{query}'],
                       capture_output=True, text=True, encoding='utf-8', errors='replace')
    if r.returncode != 0:
        raise RuntimeError(r.stderr.strip()[-300:])
    return json.loads(r.stdout).get('entries') or []


def score(entry, folder, duration, keys):
    """None si no vale; si vale, cuanto mejor mas alto."""
    title = (entry.get('title') or '').lower()
    channel = (entry.get('channel') or entry.get('uploader') or '').lower()
    d = entry.get('duration')
    if d is None:
        return None
    diff = d - duration
    if diff < -2 or diff > 75:
        return None
    allowed = set()
    if 'remix' in folder:
        allowed.add('remix')
    if 'metal' in folder:
        allowed |= {'guitar cover', 'cover', 'metal'}
    if folder in ('ievan-polkka', 'rolling-girl', 'world-is-mine'):
        allowed.add('mmd')
    if folder in ('miku', 'rabbit-hole', 'world-is-mine'):  # los del mod son videos con la letra
        allowed |= {'lyric', 'lyrics'}
    for word in BAD_WORDS:
        if word not in allowed and has_word(title, word):
            return None
    s = -abs(diff) - (3 if diff < 0 else 0)
    s += sum(8 for k in keys if k in channel) + sum(4 for k in keys if k in title)
    s += min((entry.get('view_count') or 0) / 1e6, 10) * 0.5  # a igualdad, el mas visto (el oficial suele serlo)
    return s


def fmt_time(seconds):
    return '%d:%04.1f' % (seconds // 60, seconds % 60)


def url_of(entry):
    return entry.get('url') or 'https://www.youtube.com/watch?v=' + entry['id']


def read_chosen(out):
    """elegidos.txt: "carpeta URL" puesto a mano (manda sobre la busqueda)."""
    path = os.path.join(out, 'elegidos.txt')
    chosen = {}
    if os.path.exists(path):
        for line in open(path, encoding='utf-8'):
            parts = line.split()
            if len(parts) == 2 and not line.startswith('#'):
                chosen[parts[0]] = parts[1]
    return chosen


def cmd_buscar(out, only):
    os.makedirs(out, exist_ok=True)
    path = os.path.join(out, 'candidatos.json')
    data = json.load(open(path, encoding='utf-8')) if os.path.exists(path) else {}
    lines = []
    for folder, (query, keys) in SONGS.items():
        if only and folder not in only:
            continue
        duration = mod_duration(folder)
        try:
            entries = search(query)
        except Exception as e:  # noqa: BLE001 (un fallo de red no para las demas)
            print(f'{folder}: error al buscar ({e})')
            continue
        scored = [(score(e, folder, duration, keys), e) for e in entries]
        good = sorted([x for x in scored if x[0] is not None], key=lambda x: -x[0])[:MAX_CANDIDATES]
        data[folder] = [{'url': url_of(e), 'title': e.get('title'), 'channel': e.get('channel') or e.get('uploader'),
                         'duration': e.get('duration')} for _, e in good]
        print(f'{folder}: {len(good)} candidatos' + (f" (el primero: {good[0][1].get('title')})" if good else ''))
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
    for folder in SONGS:
        if folder in data:
            lines.append(f'## {folder}  (mod {fmt_time(mod_duration(folder))})')
            lines += [f"   {fmt_time(c['duration'])}  {c['title']}  [{c['channel']}]  {c['url']}" for c in data[folder]]
            if not data[folder]:
                lines.append('   NINGUNO: buscarlo a mano y ponerlo en elegidos.txt')
            lines.append('')
    with open(os.path.join(out, 'candidatos.txt'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')
    print(f'Escrito {out}/candidatos.txt ({len(data)} de {len(SONGS)} canciones buscadas).')


def ytdlp_video(url, target, fmt):
    """Baja solo la imagen. Devuelve la ruta del archivo o None."""
    for f in os.listdir(os.path.dirname(target)):
        if f.startswith(os.path.basename(target) + '.') and not f.endswith(('.part', '.ytdl')):
            os.remove(os.path.join(os.path.dirname(target), f))
    r = subprocess.run([YTDLP, '--no-playlist', '--no-warnings', '--no-update', *JS_ARGS, '--ffmpeg-location', FFMPEG_DIR, '-f', fmt,
                        '-o', target + '.%(ext)s', url], capture_output=True, text=True, encoding='utf-8', errors='replace')
    files = [f for f in os.listdir(os.path.dirname(target))
             if f.startswith(os.path.basename(target) + '.') and not f.endswith(('.part', '.ytdl'))]
    if r.returncode != 0 or not files:
        print('   yt-dlp: ' + (r.stderr.strip().splitlines() or ['sin salida'])[-1][:200])
        if '403' in r.stderr:
            forbidden.append(url)
        return None
    return os.path.join(os.path.dirname(target), files[0])


def verdict(similar, covered):
    # 18/12: los buenos dieron 0,92-1,00; otras grabaciones del mismo PV de Project DIVA (misma camara, otro traje),
    # 0,49-0,61
    if similar >= 0.85 and covered >= 0.9:
        return 'OK'
    if similar >= 0.85:
        return 'mismo video, pero le falta un trozo'
    if similar >= 0.45:
        return 'DUDOSO (otra grabacion o edicion?)'
    return 'NO es el mismo video'


def cmd_descargar(out, only):
    """Por cada cancion sin video: prueba sus candidatos en baja calidad (240p) hasta dar con el que es el mismo video
    que el del mod, y solo de ese baja la imagen a 720p."""
    path = os.path.join(out, 'candidatos.json')
    data = json.load(open(path, encoding='utf-8')) if os.path.exists(path) else {}
    chosen = read_chosen(out)
    trial_dir = os.path.join(out, '_prueba')
    os.makedirs(trial_dir, exist_ok=True)
    report = []
    for folder in SONGS:
        if only and folder not in only:
            continue
        if any(f.startswith(folder + '.') and not f.endswith(('.txt', '.part', '.ytdl', '.json')) for f in os.listdir(out)):
            print(f'{folder}: ya esta')
            continue
        urls = [chosen[folder]] if folder in chosen else \
            list(dict.fromkeys(([KNOWN[folder]] if folder in KNOWN else []) + [c['url'] for c in data.get(folder, [])]))
        if not urls:
            report.append(f'{folder} | - | sin candidatos: buscarlo a mano (elegidos.txt)')
            print(report[-1])
            continue
        mod = signature(os.path.join(MOD_VIDEOS, folder + '.mp4'))
        found = None
        for url in urls:
            print(f'{folder}: pruebo {url}')
            trial = ytdlp_video(url, os.path.join(trial_dir, folder), 'bv*[height<=240]/wv*')
            if trial is None:
                continue
            offset, similar, covered = match(mod, signature(trial))
            os.remove(trial)
            print(f'   parecido {similar:.2f}, cubre {covered:.0%}, desfase {offset:+.1f} s: {verdict(similar, covered)}')
            if verdict(similar, covered) == 'OK':  # un trozo suelto que se parece no basta (Ievan Polkka, 18/12)
                found = (url, offset, similar, covered)
                break
        if found is None:
            report.append(f'{folder} | - | ningun candidato es el mismo video: buscarlo a mano (elegidos.txt)')
            print(report[-1])
            continue
        url, offset, similar, covered = found
        # solo imagen (sin audio), 720p como mucho; H.264 si lo hay (menos CPU al decodificar), si no VP9 o AV1
        final = None
        for fmt in ('bv*[height<=720][vcodec^=avc1]/bv*[height<=720]', 'bv*[height<=720]'):  # a veces un 403 suelto
            final = final or ytdlp_video(url, os.path.join(out, folder), fmt)
        report.append(f'{folder} | {url} | ' + (f'bajado ({os.path.basename(final)}); desfase {offset:+.1f} s, parecido '
                                              f'{similar:.2f}, cubre {covered:.0%}: {verdict(similar, covered)}'
                                              if final else 'FALLO al bajarlo en 720p'))
        print(report[-1])
    with open(os.path.join(out, 'descarga.txt'), 'a', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(report) + '\n')
    print(f'Resumen en {out}/descarga.txt')
    if forbidden:
        print(f'\nYouTube rechazo {len(forbidden)} descargas con 403: casi seguro el yt-dlp esta desfasado ({YTDLP}).'
              '\nCambiarlo por el ultimo yt-dlp.exe de https://github.com/yt-dlp/yt-dlp/releases/latest y repetir.')


def signature(path, fps=5):
    """Miniaturas de 16x9 en gris, fps por segundo, normalizadas cada una (media 0, desviacion 1)."""
    import numpy as np
    r = subprocess.run([os.path.join(FFMPEG_DIR, 'ffmpeg.exe'), '-v', 'error', '-i', path, '-an',
                        '-vf', f'fps={fps},scale=16:9:flags=area,format=gray', '-f', 'rawvideo', '-'], capture_output=True)
    frames = np.frombuffer(r.stdout, dtype=np.uint8).reshape(-1, 144).astype(np.float32)
    frames -= frames.mean(axis=1, keepdims=True)
    norm = np.linalg.norm(frames, axis=1, keepdims=True)
    return np.where(norm > 1e-3, frames / np.maximum(norm, 1e-3), 0)


def match(mod, new, fps=5):
    """(desfase en s, parecido de 0 a 1, parte del video del mod cubierta) del mejor desfase."""
    import numpy as np
    best = (0.0, -1.0, 0.0)
    for k in range(-len(mod) + fps * 10, len(new) - fps * 10):
        a0, b0 = max(0, -k), max(0, k)
        n = min(len(mod) - a0, len(new) - b0)
        if n < fps * 10:
            continue
        a, b = mod[a0:a0 + n], new[b0:b0 + n]
        valid = (np.abs(a).sum(axis=1) > 0) & (np.abs(b).sum(axis=1) > 0)
        if valid.sum() < fps * 5:
            continue
        c = float((a[valid] * b[valid]).sum(axis=1).mean())
        if c > best[1]:
            best = (k / fps, c, n / len(mod))
    return best


def cmd_comprobar(out, only):
    probe = os.path.join(FFMPEG_DIR, 'ffprobe.exe')
    lines = ['carpeta | archivo | resolucion | desfase (s) | parecido | del mod cubierto | veredicto']
    for folder in SONGS:
        if only and folder not in only:
            continue
        files = [f for f in os.listdir(out) if f.startswith(folder + '.') and not f.endswith(('.txt', '.part', '.ytdl', '.json'))]
        if not files:
            continue
        path = os.path.join(out, files[0])
        r = subprocess.run([probe, '-v', 'error', '-select_streams', 'v:0', '-show_entries', 'stream=width,height,codec_name',
                            '-of', 'csv=p=0', path], capture_output=True, text=True)
        info = r.stdout.strip().replace(',', ' ')
        offset, similar, covered = match(signature(os.path.join(MOD_VIDEOS, folder + '.mp4')), signature(path))
        lines.append(f'{folder} | {files[0]} | {info} | {offset:+.1f} | {similar:.2f} | {covered:.0%} | '
                     f'{verdict(similar, covered)}')
        print(lines[-1])
    with open(os.path.join(out, 'comprobacion.txt'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')
    print(f'Escrito {out}/comprobacion.txt')


def main():
    sys.stdout.reconfigure(encoding='utf-8', errors='replace')  # titulos en japones en la consola de Windows
    args = sys.argv[1:]
    if not args or args[0] not in ('buscar', 'descargar', 'comprobar'):
        raise SystemExit(__doc__)
    out = DEFAULT_OUT
    only = set()
    if '--salida' in args:
        out = args[args.index('--salida') + 1]
    if '--solo' in args:
        only = set(args[args.index('--solo') + 1].split(','))
    if not os.path.exists(YTDLP):
        raise SystemExit(f'No encuentro yt-dlp en {YTDLP} (variable YTDLP para cambiarlo)')
    {'buscar': cmd_buscar, 'descargar': cmd_descargar, 'comprobar': cmd_comprobar}[args[0]](out, only)


if __name__ == '__main__':
    main()
