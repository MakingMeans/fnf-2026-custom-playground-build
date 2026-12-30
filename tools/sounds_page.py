"""La página de los sonidos (docs/SUPER_SONIDOS.html), para que el usuario oiga los de nuestras mecánicas y elija entre el de ahora y otros de Sonic 3 (él, 29/12/2026).

Lleva dentro el audio: el que suena hoy, los candidatos (de `.claude/s3k/zip/`, local) y, para la tecla del medio, un trozo de dos canciones con cada sonido
mezclado en el momento exacto de sus notas (CLAPS de ExecutionClapStage y CHORUS de FantasyGirlStage).

**El volumen**: cada candidato se iguala al de ahora por lo fuerte que se oye (`loud`: la décima de segundo más alta, con el filtro K de la norma BS.1770), no por
el volumen medio de `tools/build_s3k_sounds.py`. Al poner uno en el juego, usar esta misma medida para que suene como en la página.

    python tools/sounds_page.py            (solo lee el juego y escribe la página)
    python tools/sounds_page.py --medir    (además, lo que dura cada uno y a cuáles les falta fuerza para igualar al de ahora)
"""
import base64
import html
import json
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'docs/SUPER_SONIDOS.html'
SOUNDS = [ROOT / 'assets/shared/sounds', ROOT / 'assets/base_game/shared/sounds']
SONGS = ROOT / 'assets/base_game/songs'
S3K = ROOT / '.claude/s3k/zip'
FFMPEG = r'C:\Program Files\Krita (x64)\bin\ffmpeg.exe'
RATE = 48000
sys.stdout.reconfigure(encoding='utf8')

# Cómo se llaman los de Sonic 3 (los nombres de su código, en español; orientan) y los que ya hay en el proyecto.
NOMBRES = {
    '33': 'Anillo', '35': 'La muerte de Sonic', '37': 'Pinchos', '38': 'Burbuja de aire', '39': 'Chapuzón', '3A': 'Escudo', '3B': 'Ahogarse', '3D': 'Reventar a un enemigo',
    '40': 'Escudo sin usar', '42': 'Ataque rápido', '43': 'Ataque de fuego', '44': 'Rebote de burbuja', '45': 'Ataque eléctrico', '46': 'Silbato', '49': 'Golpe sordo', '4A': 'Agarrarse',
    '4B': 'Cascada', '4E': 'Misil que explota', '50': 'Se activa un jefe', '52': 'Se mueven los pinchos', '55': 'Cinta que avanza', '57': 'Géiser', '58': 'Cierre', '59': 'Derrumbe',
    '5B': 'Interruptor', '5D': 'Pisotón corto', '5F': 'Choque', '61': 'Jefe contra el suelo', '62': 'Salto', '63': 'Poste de control', '65': 'Esfera azul', '6B': 'Bloque que se activa',
    '6E': 'Golpe a un jefe', '70': 'Bola de lava', '76': 'Trampilla', '78': 'Máquina de gravedad', '7B': 'Rebote pequeño', '7D': 'Bombeo', '7E': 'Resbalón', '7F': 'Soplo helado',
    '80': 'Pinchos de hielo', '83': 'Se cae un puente', '84': 'Sube la energía', '85': 'Se va la energía', '86': 'Alarma', '87': 'Seta que rebota', '88': 'Polea', '8A': 'Muelle blando',
    '8F': 'Se abre una puerta', '91': 'Se cierra una puerta', '92': 'Aparece un fantasma', '94': 'Tictac de cadena', '96': 'Cae una pieza de metal', '99': 'Toque agudo',
    '9B': 'Golpe de un jefe', '9C': 'Superesmeralda', '9D': 'Apuntar', '9E': 'Golpe metálico', 'A1': 'Presagio', 'A5': 'Subida', 'A8': 'Chispazo', 'A9': 'Campana', 'AE': 'Palanca de pinball',
    'AF': 'Entrar en la fase especial', 'B1': 'Muelle', 'B2': 'Error', 'B3': 'Anillo gigante', 'B4': 'Explosión', 'B6': 'Carrera', 'B7': 'Tragaperras',
    'hitsound': 'El toque de Psych Engine', 'platform/smw_kick': 'La patada de Super Mario World', 'danmaku/graze': 'El roce de Touhou', 'overworld/thunder_near': 'El trueno de Super Mario World',
}

# La tecla del medio: (sonido, cómo es).
ANILLO = [
    ('B4', 'Como la caja de una batería: seco al entrar y con un poco de cola. No tiene nota, así que no desafina con ninguna canción.'),
    ('9E', 'Metálico, con cuerpo. Es el que más se oye por encima de Fantasy Girl.'),
    ('4A', 'Un toque de caja muy corto, sin cola. El más discreto de Sonic 3: en Fantasy Girl se pierde un poco.'),
    ('3D', 'El «pop» de los enemigos al reventar. Tiene algo de nota.'),
    ('65', 'Musical y alegre. Tiene nota propia: puede chocar con la melodía.'),
    ('hitsound', 'El clic de los juegos de ritmo, agudo y limpio.'),
    ('platform/smw_kick', 'Dos toques muy juntos, graves.'),
    ('danmaku/graze', 'Un roce de aire, como un platillo cerrado. Flojito.'),
]
ANILLO_CANCIONES = 'execution-clap fantasy-girl-01 future-sound'

A, B, C, HOY = 'A', 'B', 'C', 'hoy'
SIN_CURA = 'rolling-girl baumkuchen-end-credits retry-now golden-land the-uprising thermal-shock hellbent barnacles sorry-missclick silly-billy terminated'
# (id, nombre, canciones, cuándo suena, el de ahora, su volumen en el juego, candidatos [número o (número, segundos como mucho)], cuál pondría yo, por qué)
VOCALOID = [
    ('tetoris-fila', 'Cae una fila gris', 'tetoris', 'Con cada fallo.', 'w9/row', .7, ['5D', '49', ('96', .5)], A, 'Igual de corto y grave que el de ahora, con más golpe.'),
    ('tetoris-borra', 'Se borra una fila', 'tetoris', 'Cada 20 notas seguidas.', 'w9/clear', .6, ['63', '33', '65'], A, 'Dos campanadas claras: se entiende que es un premio.'),
    ('tetoris-lleno', 'El tablero se llena', 'tetoris', 'Con 12 filas, al perder.', 'w9/topout', .9, ['35', '59', '3B'], A, 'Es el de perder de Sonic, y dura menos que los otros dos.'),
    ('medidor', 'El contador está en rojo', 'hito-mania ego-renegade-boy toxic-gossip-train future-sound thermal-shock ballistic',
     'Un pitido que se repite mientras estás a punto de perder. También con poca vida y la carta naranja.', 'danmaku/timeout', .4, ['99', '94', '5B'], HOY,
     'El 26/12 ya preferiste dejar este. Los de aquí son más cortos que los de entonces.'),
    ('pastilla', 'Coges una pastilla buena', 'medicine', 'Al tocarla: es lo único que cura.', 'w13/pill', .7, ['38', '65', '33'], A, 'Es Sonic tragándose una burbuja de aire: pega con una pastilla.'),
    ('pastilla-mala', 'Coges una pastilla mala', 'medicine', 'Al tocar una morada.', 'w13/pill-bad', .9, ['44', ('B2', .5), '37'], A, 'Grave y blando: hace pareja con el de la buena.'),
    ('mirilla-abre', 'Se abre la mirilla', 'monitoring monitoring-best-friend-remix', 'Justo cuando hay que esconderse. Barnacles también lo llevará.', 'w12/open', .8, ['76', '8F', '92'], A,
     'Dos golpes de cerrojo: suena a mirilla de puerta.'),
    ('mirilla-bien', 'Te escondes a tiempo', 'monitoring monitoring-best-friend-remix', 'Al pulsar ESPACIO.', 'w12/hide', .9, ['42', '7E', '62'], A, 'Un soplido corto, como el de ahora.'),
    ('mirilla-mal', 'Te ve', 'monitoring monitoring-best-friend-remix', 'Si no te escondes: media barra menos.', 'w12/caught', .9, ['37', '86', 'B2'], A, 'Es el de clavarse unos pinchos: se nota que duele.'),
    ('nota-mala', 'Tocas una nota mala', 'override override-sekai young-girl-a world-of-chaos unbeatable', 'Las notas con error, las tachadas, las de Markov de World of Chaos y los patos de Unbeatable.',
     'w12/error', .6, [('B2', .5), '45', ('A8', .7)], A, 'El zumbido de error de Sonic 3: dice lo mismo que el de ahora.'),
    ('corazon', 'Tocas un corazón roto', 'rabbit-hole rabbit-hole-metal so-sorry', 'Al tocarlo por error.', 'wl/break', .8, ['3D', '80', 'B4'], A, 'Suena a algo que revienta, y es corto.'),
    ('punto', 'Recuperas un punto', 'so-sorry shotgun-shell', 'Cada 20 notas seguidas en So Sorry y cada 25 en Shotgun Shell.', 'w10/recharge', .5, ['33', '63', '65'], A, 'Un anillo es justo eso: algo que te protege.'),
    ('quiz-sale', 'Sale una pregunta', 'mesmerizer', 'Al empezar cada Quiz Time.', 'w14/quiz', .8, ['A9', 'B7', 'AF'], A, 'Una campanada sola, como en un concurso.'),
    ('quiz-bien', 'Aciertas la pregunta', 'mesmerizer', 'Con el CORRECT!', 'w14/right', .9, ['63', ('9C', 1.0), 'B3'], A, 'Claro y corto: no pisa la canción cuando vuelve.'),
    ('quiz-mal', 'Fallas la pregunta', 'mesmerizer', 'Con el WRONG!, o si se acaba el tiempo.', 'w14/wrong', .9, ['B2', '37', '35'], A, 'Dos bocinazos: el «mal» de los concursos.'),
    ('rumor', 'Llega un rumor', 'toxic-gossip-train', 'Con cada mensaje que tapa las notas; al final, casi uno por segundo.', 'w14/message', .45, ['38', '99', '65'], A, 'Dos gotas suaves, como un bocadillo que sale. No cansa al repetirse.'),
    ('descarrila', 'El tren descarrila', 'toxic-gossip-train', 'Con 30 rumores, al perder.', 'w14/derail', .9, ['59', '9B', '61'], A, 'Un derrumbe largo. Es el mismo que cuando cae el puente de W12.'),
    ('puerro', 'Giras el puerro', 'ievan-polkka ievan-polkka-bf-mix', 'Con cada nota de ESPACIO, que aquí es un puerro. Si quieres el mismo que elijas arriba, ponlo en la nota.', 'w2x/leek', .7,
     ['42', '62', 'B4'], A, 'Un soplido, como algo que gira, y sin nota que desafine.'),
    ('risa', 'Ataque de risa', 'laughing-fit', 'Seis veces, cuando tiemblan las flechas.', 'w13/laugh', .8, ['87', '8A', '7B'], HOY, 'En Sonic 3 no hay ninguna risa: estos son muelles y rebotes.'),
    ('estatica', 'Tocas una nota sin señal', 'static', 'Al tocarla por error.', 'w8/nosignal', .7, ['45', ('A8', .7), '40'], A, 'Eléctrico y áspero: sigue sonando a avería.'),
    ('sin-cura', 'Se acaba la cura', SIN_CURA, 'Con el aviso NO HEALING!', 'w7/noheal', .8, [('85', 1.0), ('91', 1.0), '92'], A, 'La energía que se apaga. Hace pareja con el siguiente.'),
    ('con-cura', 'Vuelve la cura', SIN_CURA, 'Con el aviso YOU CAN HEAL AGAIN.', 'w7/heal', .8, [('84', 1.0), '3A', '63'], A, 'La misma energía, subiendo.'),
    ('seis-teclas', 'Vienen las 6 teclas', 'miku butcher-vanity paracetamol casanova pop-a-corn', 'Con el aviso, justo antes de que salgan.', 'cards/equip', .7, ['AF', 'AE', ('9C', 1.0)], A,
     'Es el de entrar en la fase especial: avisa de que el juego cambia.'),
    ('captcha', 'Sale el captcha', 'machine-love', 'Diez veces en la canción.', 'cards/move', .8, ['99', '5B', 'A9'], A, 'Un toque corto y agudo, que llama la atención sin molestar.'),
    ('captcha-bien', 'Marcas el captcha', 'machine-love', 'Con el VERIFIED.', 'cards/equip', .6, ['63', '33', '65'], A, 'Dos campanadas de «hecho».'),
    ('captcha-mal', 'Se te pasa el captcha', 'machine-love', 'Cuando se bloquean las flechas.', 'danmaku/boss_hit_low', .7, [('B2', .5), '37', '49'], A, 'Se entiende que has fallado; el de ahora es un golpe de danmaku.'),
    ('notificacion', 'Llega una notificación', 'rot-for-clout', 'Con cada aviso del móvil.', 'w4/notice', .5, [('A9', .6), '99', '38'], HOY, 'Imita el aviso de un móvil, que es lo que se ve.'),
]
OTRAS = [
    ('sueno', 'Te entra el sueño', 'power-hour', 'Nueve veces, cuando se apaga la pantalla.', 'w9/yawn', .8, [('3B', 1.3), '92', '85'], HOY, 'Es un bostezo y se entiende. En Sonic 3 no hay nada parecido.'),
    ('despierta', 'Te despiertas', 'power-hour', 'Al conseguirlo con ESPACIO.', 'w9/wake', .7, ['46', 'B1', '63'], A, 'Un silbato: te despierta de golpe.'),
    ('cuerda', 'Das cuerda al traje', 'lore', 'Cada vez que pulsas ESPACIO.', 'w13/wind', .7, ['94', '5B', '88'], A, 'Es una cadena que avanza un diente.'),
    ('cuerda-bien', 'Le das cuerda a tiempo', 'lore', 'Al llegar a las pulsaciones que pide.', 'w10/recharge', .6, ['63', '33', ('84', 1.0)], A, 'Dos campanadas de «hecho».'),
    ('cuerda-mal', 'Salta el resorte', 'lore', 'Si no llegas: quita vida.', 'w13/spring', 1, ['37', 'B1', '5F'], A, 'Pinchos que se clavan, que es lo que hace ese traje. El muelle de Sonic suena demasiado alegre.'),
    ('mentira', 'Sale una mentira', 'blackened', 'Cuando aparece la frase.', 'w13/lie', .8, ['50', '8F', ('A1', 1.2)], A, 'Grave y serio: anuncia que viene algo.'),
    ('protesto', 'Protestas a tiempo', 'blackened', 'Con el sello de OBJECTION.', 'w13/objection', .9, ['5F', '6E', '61'], A, 'Un choque con peso, para el golpe del sello.'),
    ('mentira-pasa', 'Se te pasa la mentira', 'blackened', 'Si no protestas: quita vida.', 'w12/caught', .8, ['B2', '37', '35'], A, 'Es un fallo, no un golpe: le va mejor el de error.'),
    ('cartucho', 'Cargan la escopeta', 'shotgun-shell', 'Al avisar de un disparo y al perder un cartucho.', 'w13/pump', .9, ['76', '52', '58'], A, 'Dos golpes seguidos, como cargar una escopeta.'),
    ('disparo', 'El escopetazo', 'shotgun-shell', 'Te dé o no.', 'w13/shot', .7, ['B4', '5F', ('57', 1.2)], A, 'Entra de golpe y se apaga, como un tiro.'),
    ('trueno', 'El relámpago del apagón', 'midnight', 'Cuando vuelve la luz.', 'w7/thunder', .75, ['overworld/thunder_near', '4E', '9B'], A, 'El trueno que ya elegiste para W14. En Sonic 3 no hay truenos.'),
    ('cupcake', 'Tocas un cupcake quemado', 'beathoven-(natsuki-mix)', 'Al tocarlo por error.', 'w6/burnt', .7, ['70', '43', '7F'], A, 'Un golpe y un siseo: suena a quemado.'),
    ('markov', 'Tocas una nota de Markov', 'markov', 'Al tocarla por error: casi media barra menos.', 'w12/caught', .9, ['37', '6E', '35'], A, 'Quita mucha vida, y este suena a daño de verdad.'),
    ('hud-roto', 'Se rompe el marcador', 'world-of-chaos', 'Cuando los números se vuelven locos.', 'w12/error', .5, [('A8', .7), '45', '78'], A, 'Un chispazo de aparato averiado.'),
    ('lasana', 'La lasaña', 'cataclysm', 'Al tocar una mala y cuando un trozo tapa la pantalla.', 'w2x/splat', .8, [('39', .9), '44', ('4B', .7)], A, 'Un chapuzón: suena mojado, como el de ahora.'),
    ('pisoton', 'El pisotón', 'demise', 'Cuando cae al suelo. Vale también para los pisotones nuevos de Mario.', 'w14/stomp', .9, ['61', '5D', '5F'], A, 'Es un jefe que cae al suelo, con sus rebotes.'),
    ('monika', 'Monika borra una flecha', 'your-demise', 'Cuando desaparece.', 'badnoise1', .4, [('A8', .7), '45', '5B'], HOY, 'Es un ruido del propio Friday Night Funkin\' y ya suena a fallo de ordenador.'),
    ('espejo-grieta', 'Se agrieta el espejo', 'yourself', 'Con cada fallo.', 'yourself/crack', .65, ['80', '3D', '55'], HOY, 'Es cristal de verdad: el del espejo de Silly Billy.'),
    ('espejo-roto', 'Se rompe el espejo', 'yourself', 'Con el séptimo fallo.', 'yourself/shatter', .8, ['59', '83', '80'], HOY, 'El mismo espejo, entero.'),
    ('aviso', 'Aviso de ESPACIO', 'let-there-be-light lore blackened monitoring monitoring-best-friend-remix shotgun-shell ballistic split-dance', 'Antes de cada ataque. También con las Cat Ears.', 'qt/alert', .7,
     [('9D', .9), 'A9', '86'], HOY, 'Lo llevan todas igual y ya lo tienes aprendido. Es el del mod de QT.'),
    ('esquiva', 'Esquivas un ataque', 'let-there-be-light shotgun-shell ballistic atrocity paranoia overhead overhead-erect', 'Al pulsar ESPACIO.', 'qt/dodge01', .8, ['42', '62', ('B6', .6)], HOY,
     'También es del mod de QT, y suena bien.'),
    ('golpe', 'Te da un ataque', 'let-there-be-light shotgun-shell ballistic atrocity paranoia overhead overhead-erect', 'Si no lo esquivas.', 'qt/sawbladeHit', .8, ['6E', '37', '5F'], A,
     'El de ahora es de una sierra, y aquí te dan rayos, huesos, balas y caparazones.'),
]
OBJETOS = [
    ('salva', 'Te salva un objeto', '', '1-Up, Plan C, Paracetamol, Butcher\'s Knife y Real Like.', 'touhou/extend', 1, ['B3', '3A', ('9C', 1.0)], HOY, 'Es la vida extra de Touhou, y se reconoce al momento.'),
    ('anillo-gana', 'Ganas un anillo', '', 'Con el Old Ring, cada 50 notas.', 'danmaku/item', .6, ['33', '65', '63'], A, 'Al perderlo ya suena el de Sonic 3; al ganarlo, todavía no.'),
    ('bloque', 'Tocas un bloque «!»', '', 'También con la Red Berry y Old Twitter.', 'danmaku/item', .8, ['65', '99', '6B'], HOY, 'Es cortísimo y no tapa la canción.'),
    ('seta', 'Se gasta la Super Mushroom', '', 'Cuando ya no para más golpes.', 'danmaku/damage', .7, ['3D', '7D', '49'], A, 'El de ahora es un golpe de danmaku y se confunde con la canción.'),
    ('p-switch', 'Empieza el P-Switch', '', 'Con tu primer fallo.', 'danmaku/power', 1, ['AE', ('84', 1.0), '5B'], A, 'Suena a algo que se acciona.'),
    ('suelta', 'Sueltas las flechas, pulsación a pulsación', '', 'Con la carta café y en Machine Love. Rempalago también lo llevará.', 'cards/move', .6, ['5B', '55', '94'], A,
     'Un clic muy corto: no se amontona al pulsar deprisa.'),
    ('sueltas', 'Las flechas quedan sueltas', '', 'Con la última pulsación.', 'cards/equip', .6, ['3D', '8F', 'AE'], A, 'Algo que revienta: el candado se rompe.'),
    ('rebobina', 'La canción vuelve atrás', '', 'Con Return by Death.', 'items/rewind', .9, ['A5', '78', 'B6'], HOY, 'Suena a cinta que rebobina, y en Sonic 3 no hay nada así.'),
]
# Los de la elección del 26/12: solo para oírlos.
YA = [
    ('La batería se recarga', 'hito-mania', 's3k/recharge', .35), ('El móvil se apaga', 'hito-mania', 's3k/shutdown', .8), ('Se va la luz', 'midnight', 's3k/bolt', .7),
    ('Una bomba explota o el contador se llena', 'ballistic overhead overhead-erect thermal-shock', 's3k/boom', .9),
    ('Devuelves la bomba', 'ballistic', 's3k/bumper', .9), ('Empieza la estrella (Starman)', '', 's3k/super', 1), ('Pierdes un anillo (Old Ring)', '', 's3k/ring_loss', .5),
]
QUIETOS = [
    ('Hojas de dibujo', 'weathergirl teto-the-31st bake-no-hana terminated ievan-polkka-bf-mix', 'Los trajiste tú.',
     [('Sale la hoja', 'sketch/page', .7), ('Bien', 'sketch/good', .7), ('Muy bien', 'sketch/great', .7), ('Mal', 'sketch/bad', .7)]),
    ('Caja del corazón', '', 'Son los de Undertale.', [('Escudo', 'soul/bell', .45), ('Golpe', 'soul/impact', .6), ('Se rompe', 'soul/break1', .5)]),
    ('Dark Emerald y Security Badge', '', 'El 26/12 lo dejaste como estaba.', [('Se activa', 'danmaku/spell', 1)]),
    ('Pinchos', 'konton-boogie konton-boogie-sekai', 'Se van con las notas nuevas que pediste.', [('Pincho', 'w9/spike', .7)]),
]


# ------------------------------------------------------------------ el sonido
def decode(path, start=None, seconds=None, stereo=False):
    cmd = [FFMPEG, '-v', 'error'] + (['-ss', str(start), '-t', str(seconds)] if start is not None else []) + ['-i', str(path)]
    if stereo:  # como lo carga el juego: 16 bits, recortado en el tope
        raw = subprocess.run(cmd + ['-ac', '2', '-ar', str(RATE), '-f', 's16le', '-'], capture_output=True, check=True).stdout
        return np.frombuffer(raw, '<i2').astype(float).reshape(-1, 2).mean(1) / 32768
    raw = subprocess.run(cmd + ['-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.clip(np.frombuffer(raw, '<f4').astype(float), -1, 1)


def loud(x):
    """Lo fuerte que se oye (dB): la décima de segundo más alta, con el filtro K de la BS.1770 (coeficientes de 48 kHz)."""
    x = np.pad(x, (0, RATE // 5))
    z = np.exp(-2j * np.pi * np.fft.rfftfreq(len(x), 1 / RATE) / RATE)
    k = (1.53512485958697 - 2.69169618940638 * z + 1.19839281085285 * z * z) / (1 - 1.69065929318241 * z + 0.73248077421585 * z * z)
    k *= (1 - 2 * z + z * z) / (1 - 1.99004745483398 * z + 0.99007225036621 * z * z)
    y = np.fft.irfft(np.fft.rfft(x) * k, len(x)) ** 2
    total = np.concatenate(([0], np.cumsum(y)))
    n = RATE // 10
    return 10 * np.log10(((total[n:] - total[:-n]) / n).max() + 1e-12)


def game(key):
    for folder in SOUNDS:
        if (folder / f'{key}.ogg').exists():
            return folder / f'{key}.ogg'
    raise FileNotFoundError(key)


def split(cand):
    return cand if isinstance(cand, tuple) else (cand, None)


def clip_id(cand):
    code, seconds = split(cand)
    return code + (f'@{seconds}' if seconds else '')


def candidate(cand):
    """Un candidato, sin el silencio de los lados, cortado si es largo y con el pico al 97 %."""
    code, seconds = split(cand)
    x = decode(S3K / f'S3K_{code}.wav' if re.fullmatch('[0-9A-F]{2}', code) else game(code))
    on = np.where(np.abs(x) > np.abs(x).max() * .01)[0]
    x = x[on[0]:on[-1] + 1].copy()
    if seconds and len(x) > seconds * RATE:
        x = x[:int(seconds * RATE)]
        fade = int(min(.3, seconds / 2) * RATE)
        x[-fade:] *= np.linspace(1, 0, fade)
    return x * .97 / np.abs(x).max()


def mp3(x, rate='96k'):
    done = subprocess.run([FFMPEG, '-v', 'error', '-f', 'f32le', '-ar', str(RATE), '-ac', '1', '-i', '-', '-c:a', 'libmp3lame', '-b:a', rate, '-f', 'mp3', '-'],
                          input=x.astype('<f4').tobytes(), capture_output=True, check=True)
    return done.stdout


def claps():
    """Los momentos de las notas del medio (ms), del código: Execution Clap, antes del primer estribillo; Fantasy Girl 01, en el primero."""
    code = (ROOT / 'source/states/stages/ExecutionClapStage.hx').read_text(encoding='utf8')
    beat, offset = 60000 / 137, 50
    assert '60000 / 137' in code and 'OFFSET:Float = 50' in code
    bars = json.loads('[' + re.search(r'CLAPS:Array<Array<Int>> = \[(.*?)\];', code, re.S).group(1) + ']')
    execution = [(bar[0] * 4 + half / 2) * beat + offset for bar in bars for half in bar[1:]]
    code = (ROOT / 'source/states/stages/FantasyGirlStage.hx').read_text(encoding='utf8')
    number = lambda name: float(re.search(name + r':Float = (\d+)', code).group(1))
    fantasy = []
    for first, last in json.loads(re.search(r'CHORUS:Array<Array<Int>> = (\[\[.*?\]\]);', code).group(1)):
        for bar in range(first, last):
            if (bar - first) % 2 == 1:
                fantasy.append(bar * number('BAR') + number('CLAP_EXTRA'))
            fantasy.append(bar * number('BAR') + number('CLAP'))
    return execution, fantasy


def middle(ring, sounds):
    """Los dos trozos de canción con cada sonido puesto en sus notas, a volumen 1 como en el juego (`SpaceNotes.strike`)."""
    execution, fantasy = claps()
    out, notes = {}, {}
    for name, files, start, length, times in (('fantasy', ['fantasy-girl-01/Inst.ogg', 'fantasy-girl-01/Voices.ogg'], 48.1, 9.9, fantasy),
                                              ('execution', ['execution-clap/Inst.ogg'], 50.2, 10.3, execution)):
        song = sum(decode(SONGS / f, start, length, True) for f in files)
        spots = [int((t / 1000 - start) * RATE) for t in times if start < t / 1000 < start + length - .2]
        notes[name] = len(spots)
        mixes = {}
        for key, x in [('hoy', ring)] + sounds:
            mix = song.copy()
            for i in spots:
                part = x[:len(mix) - i]
                mix[i:i + len(part)] += part
            mixes[key] = mix
        top = max(np.abs(m).max() for m in mixes.values())
        fade = np.minimum(1, np.minimum(np.arange(len(song)), np.arange(len(song))[::-1]) / (.12 * RATE))
        for key, mix in mixes.items():
            out[f'{name}:{key}'] = mix * fade * .97 / top
    return out, notes


# ------------------------------------------------------------------ la página
def worlds():
    """Nombre y mundo de cada canción, de docs/CANCIONES.md."""
    out = {}
    for line in (ROOT / 'docs/CANCIONES.md').read_text(encoding='utf8').splitlines():
        row = [c.strip() for c in line.strip('| ').split('|')]
        if len(row) > 6 and re.fullmatch(r'`[^`]+`', row[1]):
            spot = re.match(r'(W\w+) · `', row[-1])
            where = {'WS': 'Star Road', 'WL': 'Lost World'}.get(spot.group(1), spot.group(1)) if spot else 'con código'
            out[row[1].strip('`')] = (row[0], where)
    return out


def main():
    table = worlds()
    entries = [('vocaloid', e) for e in VOCALOID] + [('otras', e) for e in OTRAS] + [('objetos', e) for e in OBJETOS]
    ids = [e[0] for _, e in entries]
    assert len(ids) == len(set(ids)), 'id repetido'
    now = {e[4] for _, e in entries} | {y[2] for y in YA} | {s[1] for q in QUIETOS for s in q[3]} | {'ring_note'}
    cands = {clip_id(c): c for _, e in entries for c in e[6]} | {c: c for c, _ in ANILLO}
    with ThreadPoolExecutor(4) as pool:
        wave_now = dict(zip(now, pool.map(lambda k: decode(game(k)), now)))
        wave_cand = dict(zip(cands, pool.map(candidate, cands.values())))
        level_now = {k: loud(x) for k, x in wave_now.items()}
        level_cand = {k: loud(x) for k, x in wave_cand.items()}
        ring = wave_now['ring_note']
        gain = {c: min(1, 10 ** ((level_now['ring_note'] - level_cand[c]) / 20)) for c, _ in ANILLO}
        mixes, notes = middle(ring, [(c, wave_cand[c] * gain[c]) for c, _ in ANILLO])
        audio = {'hoy:' + k: x for k, x in wave_now.items()} | {'s:' + k: x for k, x in wave_cand.items()}
        names = list(audio) + list(mixes)
        files = dict(zip(names, pool.map(lambda k: mp3(audio[k] if k in audio else mixes[k], '128k' if k in mixes else '96k'), names)))

    def length(x):
        return f'{max(.1, len(x) / RATE):.1f} s'.replace('.', ',')

    def play(key, volume, label, text=''):
        return f'<button type="button" class="play" data-s="{html.escape(key)}" data-v="{volume:.3f}" aria-label="{html.escape(label)}"><i></i>{text}</button>'

    def songs(ids_):
        return ', '.join(f'{html.escape(table[s][0])} ({table[s][1]})' for s in ids_.split())

    weak = []

    def option(entry, value, label, buttons, best, detail='', copy=''):
        tag = ' <em>La que pondría yo</em>' if best else ''
        return (f'<div class="op">{buttons}<label><input type="radio" autocomplete="off" name="{entry}" value="{value}" data-copy="{html.escape(copy)}"><span><b>{label}</b>{tag}'
                + (f'<small>{detail}</small>' if detail else '') + '</span></label></div>')

    def article(e):
        id_, name, where, when, key, volume, options, best, why = e
        rows = [option(id_, HOY, 'Dejar el de ahora', play('hoy:' + key, volume, f'Oír el de ahora de {name}'), best == HOY, length(wave_now[key]), f'dejar el de ahora ({key})')]
        for letter, cand in zip('ABC', options):
            c, code = clip_id(cand), split(cand)[0]
            want = 10 ** ((level_now[key] + 20 * np.log10(volume) - level_cand[c]) / 20)
            if want > 1.12:
                weak.append(f'{id_} {letter} {code}: le faltan {20 * np.log10(want):.0f} dB')
            title = NOMBRES[code]
            file = f'S3K_{code}' if re.fullmatch('[0-9A-F]{2}', code) else code
            rows.append(option(id_, letter, f'{letter} · {title}', play('s:' + c, min(1, want), f'Oír {title}'), best == letter, length(wave_cand[c]), f'{letter}, {title} ({file})'))
        assert 2 <= len(options) <= 3 and best in ('A', 'B', 'C', HOY)
        one = where.split()
        copy = name + (f' ({table[one[0]][0]})' if 0 < len(one) < 3 else '')
        return (f'<article data-id="{id_}" data-name="{html.escape(copy)}"><div><h3>{name}</h3>' + (f'<p class="songs">{songs(where)}</p>' if where else '')
                + f'<p>{when}</p><p class="why">{why}</p></div><div class="ops" role="radiogroup" aria-label="{html.escape(name)}">{"".join(rows)}</div>'
                f'<textarea rows="1" autocomplete="off" aria-label="Tu nota para {html.escape(name)}" placeholder="Tu nota"></textarea></article>')

    def ring_row(value, label, key, volume, detail, best, copy):
        mix = 'hoy' if value == HOY else key[2:]
        buttons = '<span class="three">' + play(key, volume, f'Oír {label}, solo', 'Solo') + play('fantasy:' + mix, 1, f'Oír {label} en Fantasy Girl 01', 'Fantasy Girl') \
            + play('execution:' + mix, 1, f'Oír {label} en Execution Clap', 'Execution Clap') + '</span>'
        return option('anillo', value, label, buttons, best, detail, copy)

    rows = [ring_row(HOY, 'Dejar la de ahora', 'hoy:ring_note', 1, 'La palmada que elegiste el 25/12.', False, 'dejar la de ahora (ring_note)')]
    for letter, (code, text) in zip('ABCDEFGH', ANILLO):
        file = f'S3K_{code}' if re.fullmatch('[0-9A-F]{2}', code) else code
        origin = 'Sonic 3. ' if file.startswith('S3K') else ''
        rows.append(ring_row(letter, f'{letter} · {NOMBRES[code]}', 's:' + code, gain[code], origin + text, letter == 'A', f'{letter}, {NOMBRES[code]} ({file})'))
    middle_part = ('<article class="wide" data-id="anillo" data-name="La tecla del medio"><div class="ops" role="radiogroup" aria-label="La tecla del medio">' + ''.join(rows)
                   + '</div><textarea rows="1" autocomplete="off" aria-label="Tu nota para la tecla del medio" placeholder="Tu nota"></textarea></article>')

    fixed = ''.join(f'<li>{play("hoy:" + key, volume, "Oír " + name)}<span><b>{html.escape(name)}</b>' + (f' <small>{songs(where)}</small>' if where else '') + '</span></li>' for name, where, key, volume in YA)
    still = ''.join(f'<div class="still"><p><b>{name}</b> <span>{why}</span>' + (f' <small>{songs(where)}</small>' if where else '') + '</p><div class="row">'
                    + ''.join(play('hoy:' + key, volume, f'Oír {name}: {part}', part) for part, key, volume in parts) + '</div></div>' for name, where, why, parts in QUIETOS)
    store = json.dumps({k: base64.b64encode(v).decode() for k, v in files.items()})
    total = len(entries) + 1
    text = TEMPLATE
    for key, value in {'MIDDLE': middle_part, 'RING_SONGS': songs(ANILLO_CANCIONES), 'VOCALOID': ''.join(article(e) for s, e in entries if s == 'vocaloid'),
                       'OTRAS': ''.join(article(e) for s, e in entries if s == 'otras'), 'OBJETOS': ''.join(article(e) for s, e in entries if s == 'objetos'),
                       'NV': str(len(VOCALOID)), 'NO': str(len(OTRAS)), 'NB': str(len(OBJETOS)), 'NY': str(len(YA)), 'YA': fixed, 'QUIETOS': still, 'TOTAL': str(total), 'AUDIO': store}.items():
        text = text.replace(f'%{key}%', value)
    assert not re.search(r'%[A-Z_]{2,}%', text[:text.index('const S=')])
    OUT.write_text(text, encoding='utf8', newline='\n')
    print(f'{OUT.relative_to(ROOT)}: {len(text.encode()) / 1e6:.1f} MB, {len(files)} audios, {total} elecciones, {len(YA)} que ya son de Sonic 3; notas en los trozos: {notes}')
    if '--medir' in sys.argv:
        print('\n'.join(weak))
        for c, _ in ANILLO:
            print(f'{c}: {length(wave_cand[c])}, {20 * np.log10(gain[c]):+.1f} dB; frente a la de ahora, {level_cand[c] + 20 * np.log10(gain[c]) - level_now["ring_note"]:+.1f} dB')


TEMPLATE = '''<!DOCTYPE html>
<html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Los sonidos de las mecánicas</title>
<style>
body{background:#15161c;color:#e8e8ee;font:15px/1.5 system-ui,sans-serif;margin:0 auto;max-width:1120px;padding:20px 16px 110px}
h1{font-size:26px;margin:0 0 8px}h2{font-size:19px;margin:38px 0 8px}h2 small{color:#9a9db0;font-weight:400}h3{font-size:16px;margin:0}
p{margin:4px 0}ul{margin:6px 0;padding-left:20px}.sub,.intro{color:#b6b8c6}
article{display:grid;grid-template-columns:minmax(0,1.25fr) minmax(0,1.35fr) minmax(0,.8fr);gap:6px 20px;padding:14px 0;border-top:1px solid #2b2d38;align-items:start}
article.wide{grid-template-columns:minmax(0,1fr)}
.songs{color:#c3c5d2;font-size:14px}.why{color:#ffb27a;font-size:14px}
.op{display:flex;gap:10px;align-items:center;padding:3px 0}
.op label{display:flex;gap:9px;align-items:flex-start;flex:1;min-width:0;padding:5px 8px;border-radius:6px;cursor:pointer}
.op label:hover{background:#1f212b}.op label:has(:checked){background:#2a2a24;box-shadow:inset 0 0 0 1px #ffd75e}
.op b{font-weight:500}.op input{accent-color:#ffd75e;width:16px;height:16px;margin:3px 0 0;flex:none}
.op small{color:#9a9db0;font-size:13px;margin-left:7px}.op em{color:#ffd75e;font-style:normal;font-size:13px;margin-left:7px;white-space:nowrap}
.wide .op{padding:6px 0;border-top:1px solid #22242e}.wide .op:first-child{border:0}.wide .op small{display:block;margin:0;font-size:14px;color:#b6b8c6}
.play{font:inherit;font-size:14px;font-weight:500;background:#2b2d3a;color:#e8e8ee;border:1px solid #3a3d4c;border-radius:6px;min-width:36px;height:34px;padding:0 10px;display:inline-flex;gap:7px;align-items:center;justify-content:center;cursor:pointer;flex:none}
.play:hover{border-color:#6a6e85}.play i{width:0;height:0;border-left:10px solid currentColor;border-top:6px solid transparent;border-bottom:6px solid transparent}
.play.on{background:#ffd75e;color:#15161c;border-color:#ffd75e}.play.on i{width:10px;height:10px;border:0;background:currentColor}
.three{display:flex;gap:6px;flex:none}
.fixed{list-style:none;padding:0;display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,330px),1fr));gap:8px 20px}.fixed li{display:flex;gap:10px;align-items:center}
.fixed b,.still b{font-weight:500}.fixed small,.still small{color:#9a9db0;font-size:13px}.still{padding:10px 0;border-top:1px solid #2b2d38}.still span{color:#b6b8c6}.row{display:flex;flex-wrap:wrap;gap:6px}
textarea{font:inherit;font-size:14px;background:#1f212b;color:inherit;border:1px solid #3a3d4c;border-radius:6px;padding:7px 9px;width:100%;box-sizing:border-box;resize:vertical;min-height:40px}
textarea.on{border-color:#ffd75e}textarea:focus-visible,button:focus-visible,input:focus-visible{outline:2px solid #8ab4ff;outline-offset:1px}
footer{position:fixed;left:0;right:0;bottom:0;background:#1b1d26;border-top:1px solid #3a3d4c;padding:12px 16px;display:flex;gap:14px;justify-content:center;align-items:center}
#copy{font:inherit;font-weight:600;background:#ffd75e;color:#15161c;border:0;border-radius:6px;padding:9px 16px;cursor:pointer}#copy:disabled{opacity:.45;cursor:default}
@media(max-width:820px){article{grid-template-columns:minmax(0,1fr)}.wide .op{flex-direction:column;align-items:stretch;gap:4px}.three .play{flex:1 1 auto;padding:0 8px}.three .play:first-child{flex:0 1 auto}footer{flex-wrap:wrap;gap:4px 14px;padding:10px 12px}}
</style>
<h1>Los sonidos de las mecánicas</h1>
<div class="intro">
<p>Los que lleva hoy el juego en lo que hemos añadido a las canciones, y con qué se podrían cambiar. Oye, marca uno en cada cosa y, al acabar, pulsa el botón de abajo y pégamelo en el chat. Lo que no marques se queda como está.</p>
<ul>
<li>Cada uno suena al volumen que tiene en el juego, y los nuevos están igualados al de ahora.</li>
<li>Los nuevos son de Sonic 3 &amp; Knuckles; donde hay uno de otro sitio, lo pone.</li>
<li>Los he escogido por lo que duran y cómo son, sin poder oírlos. Lo que marco en amarillo es una propuesta: manda tu oído.</li>
<li>No están los sonidos que trae el mod de cada canción, ni los de menús, tiendas o danmakus.</li>
</ul>
</div>
<section><h2>La tecla del medio</h2>
<p class="sub">La nota del anillo, la que se toca con ESPACIO: %RING_SONGS%. Triple Trouble y Vamp llevan la de su mod. Cada sonido, solo y puesto en las notas de dos canciones: el primer estribillo de Fantasy Girl 01 y lo de antes del estribillo en Execution Clap.</p>
%MIDDLE%</section>
<section><h2>Canciones de Vocaloid <small>%NV%</small></h2><p class="sub">Si otra canción usa el mismo sonido para lo mismo, va en la misma ficha.</p>%VOCALOID%</section>
<section><h2>Las demás canciones <small>%NO%</small></h2>%OTRAS%</section>
<section><h2>Objetos y cartas, durante la canción <small>%NB%</small></h2>%OBJETOS%</section>
<section><h2>Estos ya son de Sonic 3 <small>%NY%</small></h2>
<p class="sub">Los elegiste el 26/12. Hay cuatro más fuera de las canciones: el temblor de W10, el puente de W12, los ojos de W7 y vender en las tiendas.</p><ul class="fixed">%YA%</ul></section>
<section><h2>Estos no los toco</h2><p class="sub">Están para que los oigas. Si quieres cambiar alguno, dímelo en el chat.</p>%QUIETOS%</section>
<footer><button id="copy" type="button" disabled>Copiar mis respuestas (0 de %TOTAL%)</button><span id="count" role="status"></span></footer>
<script>
const S=%AUDIO%;
const KEY='fnf-super-sonidos',cards=[...document.querySelectorAll('article')],copy=document.getElementById('copy'),count=document.getElementById('count');
let saved={};try{saved=JSON.parse(localStorage.getItem(KEY))||{}}catch(e){}
let sound=null,button=null;
function stop(){if(sound){sound.pause();sound=null}if(button){button.classList.remove('on');button=null}}
document.addEventListener('click',e=>{const b=e.target.closest('.play');if(!b)return;const same=b===button;stop();if(same)return;
const a=new Audio('data:audio/mpeg;base64,'+S[b.dataset.s]);a.volume=+b.dataset.v;sound=a;button=b;b.classList.add('on');a.onended=()=>{if(sound===a)stop()};a.play().catch(()=>{if(sound===a)stop()})});
const picked=c=>c.querySelector('input:checked'),note=c=>c.querySelector('textarea').value.trim();
function answers(){return cards.filter(c=>picked(c)||note(c)).map(c=>c.dataset.name+': '+(picked(c)?picked(c).dataset.copy:'sin elegir')+(note(c)?'. Nota: '+note(c):''))}
function show(){copy.disabled=!answers().length;copy.textContent='Copiar mis respuestas ('+cards.filter(picked).length+' de '+cards.length+')';count.textContent='';cards.forEach(c=>c.querySelector('textarea').classList.toggle('on',!!note(c)))}
function save(c){saved[c.dataset.id]={o:picked(c)?picked(c).value:'',n:c.querySelector('textarea').value};try{localStorage.setItem(KEY,JSON.stringify(saved))}catch(e){}show()}
cards.forEach(c=>{const s=saved[c.dataset.id];if(s){const r=[...c.querySelectorAll('input')].find(i=>i.value===s.o);if(r)r.checked=true;c.querySelector('textarea').value=s.n||''}
c.addEventListener('input',()=>save(c))});
copy.addEventListener('click',async()=>{const text='SONIDOS\\n'+answers().join('\\n');
try{await navigator.clipboard.writeText(text)}catch(e){const t=document.createElement('textarea');t.value=text;document.body.append(t);t.select();document.execCommand('copy');t.remove()}
count.textContent='Copiado: pégalo en el chat'});
show();
</script></html>
'''

if __name__ == '__main__':
    main()
