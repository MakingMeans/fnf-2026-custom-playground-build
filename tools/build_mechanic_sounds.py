"""Los sonidos de las mecánicas que eligió él, de oído, en docs/SUPER_SONIDOS.html (29/12/2026; docs/SUPER_RESPUESTAS.md, «SONIDOS»): 45 cambian y 13 se quedan.

Salen en `assets/shared/sounds/mech/`, uno por sitio (varios de los de antes sonaban en sitios distintos, y para cada uno eligió otro), igualados a lo fuerte que
se oía el de antes con `loud` de `tools/sounds_page.py`: en el código solo cambia el nombre, el volumen es el mismo. Los de antes no se borran: dan la medida.

    python -B tools/build_mechanic_sounds.py        -> después, python tools/check_sounds.py assets/shared/sounds/mech
"""
import subprocess
from concurrent.futures import ThreadPoolExecutor

import sounds_page as page

NAMES = {
    'tetoris-fila': 'row', 'tetoris-borra': 'clear', 'tetoris-lleno': 'topout', 'pastilla': 'pill', 'pastilla-mala': 'pill_bad', 'mirilla-abre': 'peep_open', 'mirilla-bien': 'peep_hide',
    'mirilla-mal': 'peep_caught', 'nota-mala': 'bad_note', 'corazon': 'broken_heart', 'punto': 'point_back', 'quiz-sale': 'quiz', 'quiz-bien': 'quiz_right', 'quiz-mal': 'quiz_wrong',
    'rumor': 'rumor', 'descarrila': 'derail', 'puerro': 'leek', 'estatica': 'no_signal', 'sin-cura': 'no_heal', 'con-cura': 'heal_again', 'seis-teclas': 'six_keys', 'captcha': 'captcha',
    'captcha-bien': 'captcha_ok', 'captcha-mal': 'captcha_fail', 'despierta': 'wake', 'cuerda': 'wind', 'cuerda-bien': 'wind_ok', 'cuerda-mal': 'spring', 'mentira': 'lie', 'protesto': 'objection',
    'mentira-pasa': 'lie_passed', 'cartucho': 'pump', 'disparo': 'shot', 'trueno': 'blackout_thunder', 'cupcake': 'burnt', 'markov': 'markov', 'hud-roto': 'hud_broken', 'lasana': 'lasagna',
    'pisoton': 'stomp', 'golpe': 'hit', 'anillo-gana': 'ring', 'seta': 'mushroom_gone', 'p-switch': 'p_switch', 'suelta': 'unlock_press', 'sueltas': 'unlocked',
}
OUT = page.ROOT / 'assets/shared/sounds/mech'


def make(entry):
    id_, old, options, best = entry[0], entry[4], entry[6], entry[7]
    assert best == page.A, id_  # en todos los que cambian eligió la A
    x = page.candidate(options[0])
    need = page.loud(page.decode(page.game(old))) - page.loud(x)
    x = x * min(1, 10 ** (need / 20))
    subprocess.run([page.FFMPEG, '-v', 'error', '-y', '-f', 'f32le', '-ar', str(page.RATE), '-ac', '1', '-i', '-', '-ar', '44100', '-ac', '2', '-c:a', 'vorbis', '-strict', '-2', '-b:a', '128k',
                    str(OUT / f'{NAMES[id_]}.ogg')], input=x.astype('<f4').tobytes(), check=True)
    return f'{NAMES[id_]:18}{page.clip_id(options[0]):28}{len(x) / page.RATE:5.2f} s' + (f'   se queda {need:.1f} dB corto' if need > .5 else '')


if __name__ == '__main__':
    entries = [e for e in page.VOCALOID + page.OTRAS + page.OBJETOS if e[7] != page.HOY]
    assert {e[0] for e in entries} == set(NAMES) and len(entries) == 45, sorted({e[0] for e in entries} ^ set(NAMES))
    OUT.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(4) as pool: print('\n'.join(pool.map(make, entries)))
