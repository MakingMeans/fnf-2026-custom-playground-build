"""Graba, mezcla y une los clips de un guion.

    python hacer.py <guion.json> <carpeta de trabajo> <carpeta de salida> [video ...] [--solo clip,clip] [--sin-grabar]

El guion: {"video": {"titulo": "...", "clips": [{"id", "args", "desde", "segundos", "rotulos": [[seg, "texto"]]}, ...]}}. Cada clip abre el juego
una vez (con el candado de siempre). El ffmpeg, en FNF_FFMPEG.
"""
import json, os, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))


def record(clip, work):
    inner = ['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', os.path.join(HERE, 'grabar.ps1'), '-Name', clip['id'], '-ArgLine', clip['args'],
             '-From', str(clip['desde']), '-Seconds', str(clip['segundos']), '-Out', work]
    done = subprocess.run([shutil.which('bash'), '.claude/candado.sh', 'principal video ' + clip['id']] + inner, cwd=ROOT, stdin=subprocess.DEVNULL, capture_output=True, text=True, encoding='utf-8', errors='replace')
    print((done.stdout.strip().splitlines() or [done.stderr[-400:]])[-1], flush=True)


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    only = next((sys.argv[i + 1].split(',') for i, a in enumerate(sys.argv) if a == '--solo'), None)
    if only: args.remove(','.join(only))
    script, work, out = args[:3]
    plan = json.load(open(script, encoding='utf-8'))
    os.makedirs(out, exist_ok=True)
    for name in args[3:] or plan:
        video, parts = plan[name], []
        for clip in video['clips']:
            part = f"{work}/{clip['id']}.mp4"
            parts.append(part)
            if only and clip['id'] not in only:
                continue
            if '--sin-grabar' not in sys.argv:
                record(clip, work)
            notes = f"{work}/{clip['id']}.rotulos.json"
            json.dump({'titulo': video['titulo'], 'corte': clip.get('corte'), 'crf': video.get('crf'), 'rotulos': clip['rotulos']}, open(notes, 'w', encoding='utf-8'), ensure_ascii=False)
            if subprocess.run([sys.executable, os.path.join(HERE, 'mezclar.py'), work, clip['id'], part, notes]).returncode != 0: # sigue con los demas
                print('FALLO', clip['id'], flush=True)
        if all(os.path.exists(p) for p in parts):
            listing = f'{work}/{name}.txt'
            open(listing, 'w', encoding='utf-8').write(''.join(f"file '{os.path.abspath(p)}'\n".replace('\\', '/') for p in parts))
            target = f'{out}/{name}.mp4'
            subprocess.run([os.environ['FNF_FFMPEG'], '-v', 'error', '-y', '-f', 'concat', '-safe', '0', '-i', listing, '-c', 'copy', '-movflags', '+faststart', target], check=True)
            print('VIDEO', target, round(os.path.getsize(target) / 1e6, 1), 'MB', flush=True)


main()
