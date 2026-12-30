#!/usr/bin/env python3
"""Dificultad 1-10 de cada canción del juego, calculada del chart Hard y de las mecánicas de `docs/CANCIONES.md`.

Es una PROPUESTA reproducible: no toca ningún mundo ni el código del juego. Escribe (con `--write`) el archivo
`assets/shared/data/freeplay.json` que lee el Freeplay nuevo: grupos (mods), orden, dificultad, duración y mecánicas.

Uso:
    python tools/song_difficulty.py              # imprime la tabla y la fórmula
    python tools/song_difficulty.py --write      # además escribe assets/shared/data/freeplay.json
    python tools/song_difficulty.py --write --pisar   # aunque cambie lo que ya hay de una canción (sin --pisar, no escribe)
    python tools/song_difficulty.py --orden      # en ese archivo, solo el orden de los grupos y de sus canciones
    python tools/song_difficulty.py --csv ruta   # además guarda la tabla en CSV

Qué se mide (todo del chart `<canción>-hard.json`, formato Psych; el jugador son las notas con columna < 4, como en
`PlayState.hx`; Barnacles, que aún no está portada, se lee del chart de Codename del mod original, solo lectura):

    notas       notas del jugador SIN las que no hay que tocar (veneno, fantasma, Markov, Flandre...: `TRAMPA`)
    activa      segundos entre la primera y la última nota del jugador (los vídeos de entrada no cuentan)
    dens        notas / activa                   (la «Notas/s de media» de CANCIONES.md)
    pico5       máximo de notas en una ventana deslizante de 5 s, por segundo (la «Ráfaga máxima»)
    rapidas     proporción de notas a menos de 170 ms de la anterior (≥ ~6 notas/s instantáneas: streams)
    jacks       proporción de notas en la misma columna que la anterior a menos de 200 ms
    sostenidas  proporción de notas largas (≥ 200 ms)
    duracion    segundos del Inst.ogg (lo que dura la canción para el jugador y para la EXP)

Fórmula (puntuación bruta → se redondea y se recorta a 1-10):

    base   = 1 + 1,5·(dens − 1,7)            si dens < 3          (1,7 → 1;  3 → 2,95)
           = 3 + 2,0·(dens − 3)              si 3 ≤ dens < 5      (3 → 3;    4 → 5;    5 → 7)
           = 7 + 1,5·(dens − 5)              si dens ≥ 5          (6 → 8,5;  7 → 10)
    pico   = clip(0,35·(pico5 − 8,5), −0,8, +1,5)                  ráfagas de 11+ notas/s suben, las de ≤ 6 bajan
    tecnica= 2·(rapidas − 0,30) + 1·(jacks − 0,10), recortado a ±0,6 (streams y jacks puntúan más que las lentas)
    sost   = −0,6·sostenidas                                      (las largas aflojan el ritmo)
    largo  = clip(0,4·(duracion/60 − 4), 0, 1,5)                  (resistencia: a partir de 4 min, hasta +1,5 a los 7:45)
    mecan  = 1,4 · suma de la penalización de las mecánicas (tabla MECANICAS), tope 3
    bruta  = base + pico + tecnica + sost + largo + mecan
    final  = bruta                           si bruta ≤ 8
           = 8 + 2·(1 − e^(−(bruta − 8)/3,5)) si bruta > 8      (curva que se aplana: 10 solo para lo desmesurado)

Calibrado para que las etiquetas de 5 niveles de CANCIONES.md caigan en: Fácil 1-3, Normal 3-5, Difícil 5-7,
Muy difícil 7-9, Extrema 9-10 (la tabla final lo comprueba: media de la dificultad por etiqueta).
"""
import csv
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
from mods_root import mod_dir  # noqa: E402

DATA = os.path.join(ROOT, 'assets', 'base_game', 'shared', 'data')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
OUT = os.path.join(ROOT, 'assets', 'shared', 'data', 'freeplay.json')

# ---------------------------------------------------------------------------------------------------------------
# Grupos de Freeplay: (id, nombre que se ve, [(canción, mod de origen)]). El orden es el de la semana de cada mod
# (assets/base_game/shared/weeks/fp_*.json); las de la semana vieja `world1` van con su mod de verdad.
# ---------------------------------------------------------------------------------------------------------------
MM = "Mario's Madness V2"
SONIC = 'Vs Sonic.exe'
DUSTIN = "Friday Night Dustin'"
VOC = 'Vocaloid Pack'
MIKU = "Hatsune Miku: Project Funkin'"
COVERS = 'Vocaloid Cover Mod'
DDTO = 'Doki Doki Takeover Plus'
# Las canciones de cada grupo van en el orden de su mod (la lista de sus semanas o de su Freeplay), con los remixes pegados a la suya
# (él, 24/12/2026). De dónde sale cada orden: docs/specs/freeplay.md, «Orden». El de los grupos no es el de aquí: lo pone `ordenar`.
GROUPS = [
    ('mario_madness', "Mario's Madness", [
        (s, MM) for s in (
        'mario-sing-and-game-rythm-9', 'last-course', 'bad-day', 'dictator', 'golden-land', 'no-party', 'paranoia', 'demise',
        'abandoned', 'unbeatable')]),
    ('sonic_exe', 'Vs Sonic.exe', [
        (s, SONIC) for s in (
        'too-slow', 'you-cant-run', 'triple-trouble', 'hellbent', 'endless-us', 'endless-jp', 'vanilla-milk', 'chocolate-milk',
        'chaos', 'godspeed', 'fatality', 'prey', 'fight-or-flight', 'found-you', 'yourself', 'fate', 'gotta-go')]),
    ('dustin', "Friday Night Dustin'", [
        (s, DUSTIN) for s in (
        'perseverance', 'kinemorto', 'cornered', 'heatwave', 'avulsion', 'broken-reality', 'the-uprising', 'you-are',
        'thermal-shock', 'bonetravaganza')]),
    ('gorefield', 'Gorefield', [
        (s, 'Gorefield') for s in ('cat-patella', 'mondaylovania', 'ultra-field', 'cataclysm')]),
    ('ourple_guy', 'Vs Ourple Guy', [
        (s, 'Vs Ourple Guy') for s in ('dismantle', 'midnight', 'terminated', 'lore', 'bite')]),
    ('bikini_horrors', 'Bikini Horrors', [
        (s, 'Bikini Horrors') for s in (
        'paracetamol', 'powerscaling', 'barnacles', 'steamunlocked', 'flintstone', 'sorry-missclick', 'pop-a-corn',
        'miles-de-likes', 'rempalago', 'trick-or-trouble', 'pool-parti')]),
    ('vocaloid', 'Vocaloid Pack', [(s, VOC) for s in (
        'mesmerizer', 'teto-the-31st', 'looping-the-rooms', 'young-girl-a', 'baumkuchen-end-credits', 'kyu-kurarin',
        'kyu-kurarin-sekai', 'retry-now', 'butcher-vanity', 'bake-no-hana', 'bake-no-hana-sekai', 'bad-apple',
        'bad-apple-sekai', 'popipo', 'monitoring', 'monitoring-best-friend-remix', 'weathergirl', 'static', 'spoken-for',
        'human', 'ego-renegade-boy', 'tetoris', 'hito-mania', 'medicine', 'birdbrain', 'machine-love', 'so-sorry',
        'ievan-polkka', 'ievan-polkka-bf-mix', 'toxic-gossip-train', 'split-dance', 'rabbit-hole', 'rabbit-hole-metal', 'miku', 'rolling-girl',
        'world-is-mine', 'konton-boogie', 'konton-boogie-sekai', 'im-talking-to-you', 'rot-for-clout', 'execution-clap',
        'override', 'override-sekai', 'larping-the-rooms')]),
    ('ddto', 'Doki Doki Takeover', [(s, DDTO) for s in (
        'high-school-conflict', 'your-demise', 'your-reality', 'poems-n-thorns', 'crucify-(yuri-mix)', 'beathoven-(natsuki-mix)',
        "its-complicated-(sayori-mix)", 'glitcher-(monika-mix)', 'epiphany', 'epiphany-(lyrics)')]
        + [('markov', 'Doki Doki Takeover: Bad Ending')]),
    ('whitty', 'V.S. Whitty', [
        (s, 'V.S. Whitty X-PANSION') for s in ('lo-fight', 'lo-fight-erect', 'overhead', 'overhead-erect', 'ballistic')]),
    ('mid_fight_masses', 'Mid-Fight Masses', [
        (s, 'Mid-Fight Masses') for s in ('parish', 'worship', 'zavodila', 'gospel', 'casanova')]),
    ('pibby', 'Pibby: Apocalypse', [
        (s, 'Pibby: Apocalypse') for s in ('suffering-siblings', 'suffering-siblings-v3', 'no-hero-remix')]),
    ('entity', 'Entity', [(s, 'Entity') for s in ('shotgun-shell', 'parasite', 'godrays', 'promenade')]),
    ('hit_single', 'Hit Single', [(s, 'Hit Single') for s in ('ursed', 'let-there-be-light', 'silly-billy')]),
    ('touhou_funkin', "Touhou Funkin'", [
        (s, "Touhou Funkin'") for s in ('lunadial', 'flowering-night', 'night-of-nights', 'scarlet')]),
    ('crossed_out', 'Indie Cross: Crossed Out', [
        (s, 'Indie Cross: Crossed Out') for s in ('choma',)]),
    ('vamp', 'VS VAMP', [(s, 'VS VAMP') for s in ('vamp', 'violent', 'vivacious')]),
    ('funky_murder_night', 'Funky Murder Night', [
        (s, 'Funky Murder Night') for s in ('space-girl', 'mortal-dash', 'red-terror')]),
    ('mew_mew', 'Mew4Mew', [(s, 'Mew4Mew') for s in ('mew-4-mew', 'mew-4-mew-(meaner-mix)', 'cutie-mew-mew-magic')]),
    # con TR-BK y Killbind (Raymond) ya son tres: sale de Extras (24/12/2026, decisión suya)
    # la del duelo de Femme (24/12/2026): un mod de una canción, pero con su portada
    ('goddess_femme', 'Goddess Reflux Funkin', [('swings-hell-tequilla', 'Goddess Reflux Funkin')]),
    ('evil_bk', 'Evil B01-K1LL3R', [(s, 'Evil B01-K1LL3R') for s in ('tr-bk', 'killbind', 'launch-sequence')]),
    # la de Buggy (25/12/2026): un mod de una canción, pero con su portada
    ('power_star', 'Petrifying Plumbers', [('star-gamble', 'Petrifying Plumbers')]),
    ('animania', 'ANIMANIA!', [('dad-battle', 'ANIMANIA!'), ('winter-horrorland', 'ANIMANIA!')]),
    # Un grupo por cada mod de verdad, aunque sea de una canción (él, 30/12/2026): ya no hay ni «FNF 2024 Copy-Paste», que era una recopilación
    # sin créditos, ni «Extras», que queda en el juego solo para lo que aún no se haya colocado. De dónde sale cada una: docs/CREDITS.md.
    ('miku_funkin', "Miku: Project Funkin'", [('future-sound', MIKU), ('fantasy-girl-01', MIKU)]),
    ('vocaloid_cover', 'Vocaloid Cover Mod', [('yararara', COVERS), ('ochame-kinou', COVERS), ('happy-ending', COVERS)]),
    ('vs_hex', 'VS Hex', [('glitcher', 'VS Hex'), ('glitcher-2026-ver', 'VS Hex')]),
    ('twinsomnia', 'Twinsomnia', [('power-hour', 'Twinsomnia')]),
    ('chavo', 'El Chavo del 8 T2', [('su-vecindad', 'FNF El Chavo del 8 T2')]),
    ('nonstop_debate', 'Non-Stop Debate', [('blackened', 'FNF: Non-Stop Debate')]),
    ('trollge', 'The Trollge Files', [('daisuki', 'The Blueballs Incident 2.0')]),
    ('broken_moon', 'FNF Broken Moon', [('night-of-nights-(classic)', 'FNF Broken Moon')]), # probable
    ('cirno_rappin', "Cirno's Funky Rappin'", [('perfect-math', "Cirno's Funky Rappin'")]),
    ('club_p', 'The Club P Literature', [('world-of-chaos', 'The Club P Literature')]),
    ('downtown_philly', 'FNF Downtown Philly', [('laughing-fit', 'FNF Downtown Philly')]), # muy probable; la copia sale del pack Vocaloid
    ('qt', 'QT Mod', [('termination', 'QT Mod')]),
    ('akage', 'AKAGE: Reimagined', [('akage-reimagined', 'AKAGE: Reimagined')]),
    ('oneshots', 'Amazing!Oneshots', [('hakurei-ii', 'Amazing!Oneshots')]),
    ('oeea', 'VS OEEA Cat', [('oeea', 'VS OEEA Cat')]),
    ('ghost_train', 'Ghost Train', [('ghost-train', 'Ghost Train')]),
    ('atrocity', 'Atrocity Fan Sprites', [('atrocity', 'Atrocity Fan Sprites')]), # la canción es suelta, de Saster
]

# Canciones de la base o de pruebas que Freeplay no debe enseñar nunca (Test, desde que se quitó su código, 19/12/2026).
OCULTAS = ['test', 'tutorial', 'tutorial1', 'tutorial2', 'tutorial3', 'tutorial4', 'tutorial5']

# Las que no llevan nodo y se abren en Freeplay al superar su gemela. Son tres de las 18 de la propuesta (docs/PROPUESTA_MUNDOS.md,
# 19/12/2026); las demás se apuntan aquí cuando él la apruebe. El juego aún no lee `unlocksWith`.
SIN_NODO = {'glitcher-2026-ver': 'glitcher', 'kyu-kurarin-sekai': 'kyu-kurarin', 'bake-no-hana-sekai': 'bake-no-hana'}

# Canciones que no se leen del repositorio sino de su mod (aún no están portadas o están a medio cambiar).
# 'atrocity': el mod nuevo (skeletons-vs-jellybean) sustituye a las dos Atrocity de hoy. 'barnacles': Bikini Horrors.
EXTERNAS = {
    'atrocity': ('skeletons-vs-jellybean', 'data/atrocity/atrocity-hard.json', 'songs/atrocity/Inst.ogg', 'psych'),
    'barnacles': ('bikini-horrors', 'mods/bikini-horrors/songs/barnacles/charts/hard.json',
                  'mods/bikini-horrors/songs/barnacles/song/Inst.ogg', 'codename'),
}

# Tipos de nota que NO hay que tocar (o que no son del ritmo normal): no cuentan como notas del jugador.
TRAMPA = {'Bad Poison', 'Phantom Note', 'Ring Note', 'Glitch', 'GlitchAltSing', 'DDTO Markov', 'GhostNote',
          'HorrorNote', 'danmaku_NOTE', 'power_NOTE', 'Flandre Note', 'Hurt Note', 'Blue Note', 'Dodge Note',
          'Attack Note', 'Glitch Note', 'Second Char Glitch', 'Sword', 'Bullet Bill', 'Bullet2', 'STOLEN', 'emerald',
          'Extra Lane', 'opponentMiss', 'Ink', 'Blue', 'Sin'}

# ---------------------------------------------------------------------------------------------------------------
# Mecánicas: canción -> [(etiqueta para el jugador, penalización a la dificultad)]. Salen de docs/CANCIONES.md.
# Las etiquetas van todas al freeplay.json, en este orden; la suma de las penalizaciones (tope 2,5)
# entra en la fórmula. Una penalización 0 es una etiqueta informativa. No se anotan cosas que no son de jugar
# («saltar el vídeo con ESPACIO», decorados, filtros...).
# ---------------------------------------------------------------------------------------------------------------
MECANICAS = {
    'star-gamble': [('Dodge with SPACE', 1), ('STAR POWER drain', 1.2), ('Moving arrows', 0.5)],
    'dad-battle': [('Moving arrows', 0.5), ('Health drain', 0.3)],
    'winter-horrorland': [('Dodge with SPACE', 1), ('Half health', 0.6), ('Hidden enemy arrows', 0.1)],
    'pool-parti': [('Four phases', 0.6), ('Moving arrows', 0.5), ('Videos', 0)],
    'swings-hell-tequilla': [('Misses x2', 0.6), ('Health drain', 0.4), ('Moving arrows', 0.5)],
    'fatality': [('Mouse popups', 1.2), ('Moving window', 0.5)],
    'avulsion': [('Misses x2', 0.6), ('Health drain', 0.4)],
    'bonetravaganza': [('Misses x2', 0.6), ('Bones cover arrows', 0.5)],
    'kinemorto': [('Misses x2', 0.6), ('Bouncing arrows', 0.8), ('Stolen notes', 0.4)],
    'you-are': [('Misses x2', 0.6), ('Hidden enemy arrows', 0.1)],
    'the-uprising': [('Misses x2', 0.6)],
    'heatwave': [('Misses x2', 0.6), ('Undertale battle', 0.8), ('Wavy arrows', 0.3)],
    'oeea': [('Video covers screen', 0.8), ('Bouncing arrows', 0.8)],
    'ghost-train': [('Video covers screen', 0.6), ('Invisible arrows', 0.8)],
    'lunadial': [('Middlescroll', 0.3), ('Knife notes', 0.5), ('Clocks stop time', 0.3)],
    'flowering-night': [('Middlescroll', 0.3), ('Knife notes', 0.5), ('Clocks stop time', 0.3)],
    'night-of-nights': [('Middlescroll', 0.3), ('Knife notes', 0.5), ('Clocks stop time', 0.3), ("Don't hit Flandre", 0.5)],
    'scarlet': [('Middlescroll', 0.3), ("Don't hit Flandre", 0.5)],
    'ursed': [('Heart health', 0.4)],
    'your-demise': [('Deadly Markov notes', 0.8)],
    'epiphany': [('Deadly Markov notes', 1.0), ('Health drain', 0.2), ('Jump scares', 0.2)],
    'epiphany-(lyrics)': [('Deadly Markov notes', 1.0), ('Health drain', 0.2)],
    'suffering-siblings': [('Sword notes', 0.8), ('Health drain', 0.4)],
    'no-hero-remix': [('Sword notes', 0.8), ('Glitch notes', 0.5), ('Health drain', 0.3)],
    'suffering-siblings-v3': [('Sword notes', 0.8), ('Health drain', 0.4), ('Dark sections', 0.4)],
    'paranoia': [('Mirrored screen', 0.5), ('Flashing lights', 0.0)],
    'triple-trouble': [('Phantom notes', 0.6), ('Ring notes: SPACE', 0.5), ('Health drain', 0.4)],
    'violent': [('Middle notes', 0.5)],
    'vivacious': [('Middle notes', 0.5)],
    'gospel': [('Health drain', 0.3)],
    'akage-reimagined': [('Health hits', 0.6), ('Health frozen', 0.4)],
    'let-there-be-light': [('Dodge with SPACE', 0.8), ('Swapped sides', 0.2), ('Middlescroll phase', 0.2)],
    'red-terror': [('Health drain', 0.3), ('Moving arrows', 0.3)],
    'silly-billy': [('Health drain', 0.3), ('Mirrored arrows', 0.3)],
    'termination': [('Dodge with SPACE', 1.4), ('Hurt arrows', 0.5), ('Health drain', 0.4)],
    'hakurei-ii': [('Star health', 0.8), ('Danmaku notes', 0.4), ('Bomb with SPACE', 0.3)],
    'perseverance': [('Misses x2', 0.6), ('Dodge with SPACE', 0.3)],
    'broken-reality': [('Misses x2', 0.6), ('Attacks with SPACE', 0.3), ('Flipping arrows', 0.5)],
    'cornered': [('Misses x2', 0.6), ('Spinning notes', 0.3), ('Health drain', 0.3)],
    'thermal-shock': [('Misses x2', 0.6), ('Weak healing', 0.2)],
    'terminated': [('Swapping sides', 0.2)],
    'rempalago': [('6 keys', 0.8), ('Health drain', 0.3)],
    'trick-or-trouble': [('Dodge with SPACE', 0.6), ('Trap notes', 0.5), ('Traffic light', 0.2)],
    'steamunlocked': [('Bullet-hell battle', 0.7), ('5 hearts', 0.3)],
    'endless-jp': [('Spinning arrows', 0.6)],
    'prey': [('Jump with SPACE', 0.6), ('Ring health', 0.4)],
    'you-cant-run': [('Phantom notes', 0.6), ('Pixel section', 0.0)],
    'fight-or-flight': [('Fear meter', 0.7)],
    'chaos': [('Dodge laser: SPACE', 1.0), ('Hidden emeralds', 0.0)],
    'no-party': [('Mouse tracing', 0.8)],
    'dictator': [('Bullet notes', 0.8)],
    'last-course': [('Dodge with SPACE', 0.6), ('Health drain', 0.3)],
    'bad-day': [('Poison notes', 0.4), ('Hidden key', 0.0)],
    'ultra-field': [('Blue and Orange notes', 0.7)],
    'mondaylovania': [('Blue and Orange notes', 0.6), ('Forced botplay', 0.0)],
    'glitcher-(monika-mix)': [('Pixel flips', 0.0)],
    'launch-sequence': [('Middlescroll', 0.0)],
    'night-of-nights-(classic)': [('Health drain', 0.3), ('Clocks stop time', 0.3)],
    'su-vecindad': [('Health drain', 0.2)],
    'daisuki': [('Starts almost dead', 0.3), ('Hidden HUD', 0.0)],
    'power-hour': [('Tilting screen', 0.3)],
    'perfect-math': [("Don't hit the ice", 0.4), ('Tilting HUD', 0.2)],
    'godspeed': [('No healing', 0.8)],
    'mario-sing-and-game-rythm-9': [('Ring health', 0.4)],
    'abandoned': [('Rising flood', 0.5), ('Water notes', 0.0)],
    'unbeatable': [('No-miss section', 0.6), ('Health hits', 0.4)],
    'sorry-missclick': [('Bouncing arrows', 0.5)],
    'flintstone': [('Mud on screen', 0.5)],
    'cutie-mew-mew-magic': [('Swapped sides', 0.2)],
    'too-slow': [('Static notes', 0.0)],
}

# Las que ha decidido el usuario (W1, 19/12/2026): mandan sobre la cuenta.
DECIDIDAS = {
    'lo-fight': 1, 'lo-fight-erect': 3, 'parish': 2, 'poems-n-thorns': 2, 'miku': 1, 'chocolate-milk': 2, 'vanilla-milk': 4,
    'world-is-mine': 2, 'ochame-kinou': 3, 'let-there-be-light': 6, 'ursed': 4, 'bad-day': 5, 'high-school-conflict': 2, 'red-terror': 4,
}  # el 20/12/2026 subió Let There Be Light (3 → 6), Ursed y Red Terror (3 → 4)
# W2 y W3 (21/12/2026, sus correcciones: PLAN_CORRECCIONES_W1_W3.md, puntos 7 y 10-16)
DECIDIDAS.update({
    'vamp': 2, 'your-reality': 1, 'promenade': 3, 'paracetamol': 4, 'violent': 3, 'vivacious': 4, 'godrays': 3, 'flintstone': 5,
    'glitcher-(monika-mix)': 3, 'glitcher-2026-ver': 5, 'weathergirl': 2, 'cat-patella': 4, 'mortal-dash': 6, 'machine-love': 2,
    'space-girl': 4, 'butcher-vanity': 4, 'birdbrain': 3,
})

# Lote de canciones del 23/12/2026 (bloque grande)
DECIDIDAS.update({'cutie-mew-mew-magic': 6, 'mew-4-mew': 6, 'mew-4-mew-(meaner-mix)': 7, 'too-slow': 4, 'hellbent': 6})

# Dificultades y mecánicas del bloque grande (23/12/2026): W4 y W5 (docs/PLAN_W4_EN_ADELANTE.md, sección 5), correcciones de W1 y W3 (sección 16)
# y las portadas. La dificultad la decidió él; las etiquetas no suman a la cuenta (penalización 0).
DECIDIDAS.update({
    'paranoia': 5, 'prey': 5, 'fight-or-flight': 7, 'bite': 6, 'teto-the-31st': 4, 'split-dance': 7, 'execution-clap': 5, 'your-demise': 7,
    'crucify-(yuri-mix)': 5, 'let-there-be-light': 7, 'atrocity': 5, 'launch-sequence': 6,
    'rolling-girl': 6,  # W7
})
# Su repaso de W1 a W5 (25/12/2026): Mortal Dash se queda en 6
DECIDIDAS.update({'avulsion': 4, 'cutie-mew-mew-magic': 5, 'found-you': 7, 'cornered': 5})
# Y de W6 a W10, el mismo dia
DECIDIDAS.update({'mondaylovania': 6, 'chaos': 5, 'silly-billy': 6, 'terminated': 4, 'steamunlocked': 6})
# Y de W11 a Lost World
DECIDIDAS.update({'perfect-math': 5, "its-complicated-(sayori-mix)": 4, 'shotgun-shell': 4, 'broken-reality': 10, 'unbeatable': 10})
# Las dos Erect de Whitty, al pasar al chart nightmare (26/12/2026, por ahora)
DECIDIDAS.update({'lo-fight-erect': 4, 'overhead-erect': 9})
# De sus pruebas de la release (26/12/2026, REVISION RELEASE DEF)
DECIDIDAS.update({'chocolate-milk': 3, 'vanilla-milk': 5})
# (26/12/2026) suya, al darla por lista
DECIDIDAS.update({'bad-day': 6})
# (27/12/2026) suyas, al cerrar W1
DECIDIDAS.update({'red-terror': 5, 'no-party': 5, 'high-school-conflict': 3})
# (28/12/2026) suyas, de sus pruebas de la release (docs/PLAN_NOCHE_2026-12-28.md)
DECIDIDAS.update({'flowering-night': 10, 'winter-horrorland': 5, 'yourself': 4, 'mario-sing-and-game-rythm-9': 5,
                  'launch-sequence': 5, 'cornered': 6, 'found-you': 8, 'fate': 6})
# (29 y 30/12/2026) suyas, de W14 (docs/PLAN_SUPER_2026-12-29.md)
DECIDIDAS.update({'epiphany': 9, 'epiphany-(lyrics)': 9, 'mesmerizer': 7, 'akage-reimagined': 7, 'toxic-gossip-train': 7, 'termination': 10})
MECANICAS['paranoia'] = [('Closing darkness', 0.0), ('Jump shells: SPACE', 0.0), ('Mirrored screen', 0.5)]
MECANICAS['glitcher-(monika-mix)'] = [('Swapping sides', 0.0), ('Pixel flips', 0.0)]
MECANICAS['cutie-mew-mew-magic'] = [('Moving arrows', 0.0), ('Swapped sides', 0.2)]
for _s, _tags in {
    # el drenaje de VS VAMP lo pidió él (21/12/2026); estaba puesto a mano en el JSON y al regenerarlo se perdía
    'vamp': ['Health drain'], 'violent': ['Health drain'], 'vivacious': ['Health drain'],
    'atrocity': ['Dodge bones: SPACE'], 'your-demise': ['Vanishing arrows'], 'teto-the-31st': ['Only holds heal'],
    'execution-clap': ['Middle notes'], 'crucify-(yuri-mix)': ['Ghost notes', 'Empty presses hurt'],
    'rot-for-clout': ['Pop-up notices', 'Followers counter'], 'bite': ['Power drain'], 'gospel': ['Burning screen'],
    'kyu-kurarin': ['Beating arrows'], 'kyu-kurarin-sekai': ['Beating arrows'], 'launch-sequence': ['Overheating'],
    'split-dance': ['Split arrows', 'Mirrored arrows', 'Heavy holds'], 'found-you': ['No healing'],
    'weathergirl': ['Rain and wind'], 'world-is-mine': ['Crown notes'], 'machine-love': ['Captcha: SPACE'], 'birdbrain': ['Moving arrows'],
    'space-girl': ['Moving arrows'], 'glitcher-2026-ver': ['Moving arrows'], 'cat-patella': ['Soul battle'], 'avulsion': ['Moving arrows'],
    'mew-4-mew': ['Moving arrows', 'Invisible arrows'], 'mew-4-mew-(meaner-mix)': ['Moving arrows', 'Invisible arrows'],
    'too-slow': ['Moving arrows'], 'hellbent': ['Forced botplay'],
    'poems-n-thorns': ['Health drain'],  # lo pidió él (24/12/2026)
    'tr-bk': ['Health drain'], 'killbind': ['Health drain', 'Rigged ending'],  # las de Raymond (24/12/2026)
    # W6 y W7 (23/12/2026)
    'bake-no-hana': ['Eyed petals'],
    'bake-no-hana-sekai': ['Eyed petals'],
    'beathoven-(natsuki-mix)': ['Burnt cupcakes'],
    'bad-apple': ['Silhouette notes', 'Ghost notes'],
    'bad-apple-sekai': ['Silhouette notes', 'Ghost notes'],
    'worship': ['Health drain'],
    'im-talking-to-you': ['Silence drains health'],
    'endless-us': ['Health drain'],
    'rolling-girl': ['No healing in choruses', 'Rolling arrows'],
    'midnight': ['Blackouts', 'Moving arrows'],
    'dismantle': ['Moving arrows'],
    'silly-billy': ['No healing at the end'],
    # W8 y W9 (23/12/2026)
    'barnacles': ['Hide with SPACE', 'No healing at the end'],
    'larping-the-rooms': ['Ink notes'],
    'powerscaling': ['No healing in parts', 'Health drain in parts'],
    'rempalago': ['Locked arrows: SPACE'],
    'static': ['Dead-signal notes'],
    'looping-the-rooms': ['Ink notes'],
    'sorry-missclick': ['No-heal sabotage'],
    'tetoris': ['Rising board'],
    'zavodila': ['Health drain', 'Ghost notes', 'Empty presses hurt'],
    'fantasy-girl-01': ['Middle notes'],
    'konton-boogie': ['Blue and Orange notes', 'Misses x2'],
    'konton-boogie-sekai': ['Blue and Orange notes', 'Misses x2'],
    'power-hour': ['Falling asleep'],
    'terminated': ['No healing in fire'],
}.items():
    MECANICAS[_s] = MECANICAS.get(_s, []) + [(_t, 0.0) for _t in _tags]
# las tres del Star Road (27/12/2026)
for _s, _tags in {'yourself': ['Misses crack the mirror', 'Moving arrows', 'Swapped sides'], 'happy-ending': ['Golden notes count double'], 'fate': ['Dodge with SPACE', 'Moving arrows'], 'gotta-go': ['Fake notes', 'Moving arrows']}.items():
    MECANICAS[_s] = [(_t, 0.0) for _t in _tags]
# plan del 24/12/2026: almas, hojas de dibujo, 6 teclas a mitad y Bite sin cura
for _tag, _list in {
    'Soul battle': 'cornered kinemorto world-of-chaos birdbrain perseverance mondaylovania',
    'Tracing pages': 'weathergirl teto-the-31st bake-no-hana ievan-polkka-bf-mix terminated',
    '6 keys halfway': 'scarlet casanova miku paracetamol pop-a-corn',  # las que las tienen (docs/specs/song-sections.md)
    'No healing': 'bite',
}.items():
    for _s in _list.split():
        MECANICAS[_s] = MECANICAS.get(_s, []) + [(_tag, 0.0)]

# Lo que había en freeplay.json el 27/12/2026 y aquí no, por retoques hechos a mano sobre el JSON: manda el JSON.
DECIDIDAS.update({
    'the-uprising': 5, 'paracetamol': 5, 'flintstone': 6, 'retry-now': 4, 'birdbrain': 4, 'machine-love': 3,
    'glitcher-(monika-mix)': 4, 'overhead': 5, 'overhead-erect': 8, 'night-of-nights-(classic)': 5, 'su-vecindad': 5,
    'cutie-mew-mew-magic': 6,
})
# (30/12/2026) suyas, del superplan (docs/PLAN_SUPER_2026-12-29.md): las demás canciones
DECIDIDAS.update({'chaos': 6, 'silly-billy': 7, 'the-uprising': 6, 'tetoris': 6, 'zavodila': 4, 'konton-boogie': 4, 'konton-boogie-sekai': 4})
# Segundos puestos a mano; las demás, los de su Inst.ogg
LARGOS = {'pool-parti': 528}
# La lista entera de etiquetas, tal cual sale en Freeplay (puede llevar cuatro). El castigo de cada canción no cambia.
for _s, _tags in {
    'ballistic': ['Burning fuse', 'Dodge bombs: SPACE'],
    'baumkuchen-end-credits': ['No healing in the rain', 'Misses x2'],
    'blackened': ['Object with SPACE', 'Soul battle'],
    'cataclysm': ['Moving arrows', 'Health drain', 'Bad lasagna', 'Soul battle'],
    'cornered': ['Misses x2', 'Spinning notes', 'Health drain', 'Soul battle'],
    'demise': ['Stomps flip arrows'],
    'ego-renegade-boy': ['Ego meter'],
    'future-sound': ['Applause', 'Middle notes'],
    'golden-land': ['No healing'],
    'hellbent': ['Forced botplay', 'Health drain', 'No healing'],
    'hito-mania': ['Phone battery'],
    'ievan-polkka': ['Middle notes', 'Circling arrows'],
    'ievan-polkka-bf-mix': ['Middle notes', 'Circling arrows', 'Tracing pages'],
    'its-complicated-(sayori-mix)': ['Rain clouds'],
    'kinemorto': ['Misses x2', 'Bouncing arrows', 'Stolen notes', 'Soul battle'],
    'laughing-fit': ['Shaking arrows'],
    'lore': ['Wind up with SPACE'],
    'markov': ['Markov notes', 'Covering eyes'],
    'medicine': ['Only the pills heal', 'Double miss damage'],
    'mesmerizer': ['Hypnosis', 'Quiz Time'],
    'monitoring': ['Hide with SPACE'],
    'monitoring-best-friend-remix': ['Hide with SPACE'],
    'overhead': ['Dodge bombs: SPACE'],
    'overhead-erect': ['Dodge bombs: SPACE'],
    'override': ['Error notes'],
    'override-sekai': ['Error notes'],
    'parasite': ['Health drain'],
    'rabbit-hole': ['Broken hearts', 'Circling arrows'],
    'rabbit-hole-metal': ['Broken hearts', 'Circling arrows'],
    'retry-now': ['Hidden notes', 'No healing'],
    'shotgun-shell': ['6 shells', 'Dodge with SPACE'],
    'so-sorry': ['12 HP', 'Broken hearts'],
    'swings-hell-tequilla': ['Health drain', 'Moving notes', 'Double miss damage'],
    'the-uprising': ['Misses x2', 'No healing', 'Soul battle'],
    'thermal-shock': ['Misses x2', 'Weak healing', 'Thermometer', 'Soul battle'],
    'toxic-gossip-train': ['Rumors'],
    'unbeatable': ['No-miss section', 'Health hits', 'Everything at once'],
    'world-of-chaos': ['Markov notes', 'Broken HUD', 'Soul battle'],
    'yararara': ['Health drain'],
    'young-girl-a': ['Crossed-out notes'],
}.items():
    _pen = sum(p for _, p in MECANICAS.get(_s, []))
    MECANICAS[_s] = [(_t, 0.0 if _i else _pen) for _i, _t in enumerate(_tags)]

ETIQUETAS = ['Fácil', 'Normal', 'Difícil', 'Muy difícil', 'Extrema']


def clip(x, lo, hi):
    return max(lo, min(hi, x))


def ogg_len(path):
    """Segundos de un .ogg Vorbis sin librerías: tasa de la cabecera y posición de la última página."""
    import struct
    with open(path, 'rb') as f:
        data = f.read()
    i = data.find(b'\x01vorbis')
    rate = struct.unpack('<I', data[i + 12:i + 16])[0]
    j = data.rfind(b'OggS')
    gran = struct.unpack('<q', data[j + 6:j + 14])[0]
    return gran / rate


def psych_notes(path):
    """Notas del jugador de un chart Psych: [(ms, columna, largo ms, tipo)] con columna < 4 (como PlayState.hx)."""
    with open(path, encoding='utf-8') as f:
        j = json.load(f)
    s = j['song'] if isinstance(j.get('song'), dict) else j
    # PlayState: un chart cuyo `format` empieza por psych_v1 va tal cual (jugador = columna < 4); los demás los convierte
    # Song.convert() con mustHitSection (jugador = columna < 4 en secciones mustHit, columna >= 4 en las otras)
    directo = str(s.get('format') or 'unknown').startswith('psych_v1')
    out = []
    for sec in s['notes']:
        for n in sec['sectionNotes']:
            lane = int(n[1])
            if (lane < 4) if directo else ((lane < 4) == bool(sec.get('mustHitSection'))):
                typ = n[3] if len(n) > 3 and isinstance(n[3], str) else ''
                out.append((float(n[0]), lane, float(n[2] or 0), typ))
    return out


def codename_notes(path):
    """Notas del jugador de un chart de Codename Engine: la línea de tipo 1 (boyfriend)."""
    with open(path, encoding='utf-8') as f:
        j = json.load(f)
    out = []
    for sl in j['strumLines']:
        if sl.get('type') == 1:
            for n in sl['notes']:
                out.append((float(n['time']), int(n['id']) % 4, float(n.get('sLen') or 0), ''))
    return out


def metrics(notes):
    """Métricas del chart (ver docstring del módulo)."""
    real = sorted(n for n in notes if n[3] not in TRAMPA)
    t = [n[0] / 1000 for n in real]
    if len(t) < 2:
        return dict(notas=len(real), activa=0, dens=0, pico5=0, rapidas=0, jacks=0, sostenidas=0, trampas=len(notes) - len(real))
    activa = max(t[-1] - t[0], 1.0)
    pico = 0
    lo = 0
    for hi in range(len(t)):
        while t[hi] - t[lo] > 5:
            lo += 1
        pico = max(pico, hi - lo + 1)
    rap = sum(1 for a, b in zip(t, t[1:]) if b - a < 0.17) / (len(t) - 1)
    jack = sum(1 for a, b in zip(real, real[1:]) if a[1] == b[1] and 0 < b[0] - a[0] < 200) / (len(t) - 1)
    sost = sum(1 for n in real if n[2] >= 200) / len(real)
    return dict(notas=len(real), activa=activa, dens=len(real) / activa, pico5=pico / 5, rapidas=rap, jacks=jack,
                sostenidas=sost, trampas=len(notes) - len(real))


def puntuar(m, duracion, pen):
    """Puntuación bruta (sin redondear) y sus partes."""
    d = m['dens']
    if d < 3:
        base = 1 + 1.5 * (d - 1.7)
    elif d < 5:
        base = 3 + 2.0 * (d - 3)
    else:
        base = 7 + 1.5 * (d - 5)
    pico = clip(0.35 * (m['pico5'] - 8.5), -0.8, 1.5)
    tec = clip(2 * (m['rapidas'] - 0.30) + 1 * (m['jacks'] - 0.10), -0.6, 0.6)
    sost = -0.6 * m['sostenidas']
    largo = clip(0.4 * (duracion / 60 - 4), 0, 1.5)
    return dict(base=base, pico=pico, tec=tec, sost=sost, largo=largo, mecan=pen,
                bruta=base + pico + tec + sost + largo + pen)


def suave(x):
    """Por encima de 8 la puntuación se aplana hacia 10 (un 10 es lo desmesurado, no todo lo de 'muy difícil')."""
    import math
    return x if x <= 8 else 8 + 2 * (1 - math.exp(-(x - 8) / 3.5))


def cargar(song):
    """(notas, duración s) de una canción, del repositorio o de su mod si está en EXTERNAS."""
    if song in EXTERNAS:
        mod, chart, inst, fmt = EXTERNAS[song]
        base = mod_dir(mod)
        notes = (codename_notes if fmt == 'codename' else psych_notes)(os.path.join(base, chart))
        return notes, ogg_len(os.path.join(base, inst))
    chart = os.path.join(DATA, song, song + '-hard.json')
    if not os.path.exists(chart):  # Crossed Out, su Nightmare y Choma: un solo chart sin sufijo de dificultad
        chart = os.path.join(DATA, song, song + '.json')
    notes = psych_notes(chart)
    return notes, ogg_len(os.path.join(SONGS, song, 'Inst.ogg'))


def etiqueta_doc():
    """Etiqueta de 5 niveles de cada canción en docs/CANCIONES.md (columna Dificultad de las tablas), por id."""
    out = {}
    with open(os.path.join(ROOT, 'docs', 'CANCIONES.md'), encoding='utf-8') as f:
        for line in f:
            c = [x.strip() for x in line.split('|')]
            if len(c) > 7 and c[5] in ETIQUETAS:
                out[c[2].strip('`')] = c[5]
    return out


def notas_doc():
    """Notas del jugador de cada canción según la tabla de medidas de docs/CANCIONES.md (para contrastar con `--check`)."""
    names, out = {}, {}
    with open(os.path.join(ROOT, 'docs', 'CANCIONES.md'), encoding='utf-8') as f:
        for line in f:
            c = [x.strip() for x in line.split('|')]
            if len(c) > 7 and c[5] in ETIQUETAS:
                names[c[1]] = c[2].strip('`')
            elif len(c) == 7 and c[1] in names and re.match(r'^[\d.]+', c[2]):
                out[names[c[1]]] = int(c[2].split()[0].replace('.', ''))
    return out


def comprobar(res):
    """Diferencias entre las notas contadas aquí y las de la tabla de CANCIONES.md (>3 %)."""
    doc = notas_doc()
    print('\nNotas distintas de CANCIONES.md (canción: aquí / doc):')
    for s, n in doc.items():
        if s in res and abs(res[s]['m']['notas'] - n) > 0.03 * n:
            print('  %-30s %5d / %5d' % (s, res[s]['m']['notas'], n))


def calcular():
    docs = etiqueta_doc()
    res = {}
    for gid, gname, songs in GROUPS:
        for s, mod in songs:
            notes, dur = cargar(s)
            m = metrics(notes)
            pen = min(3.0, 1.4 * sum(p for _, p in MECANICAS.get(s, [])))
            p = puntuar(m, dur, pen)
            res[s] = dict(group=gid, mod=mod, dur=dur, m=m, p=p, diff=DECIDIDAS.get(s) or int(clip(round(suave(p['bruta'])), 1, 10)),
                          tags=[t for t, _ in MECANICAS.get(s, [])], doc=docs.get(s, ''))
    return res


def fmt_t(sec):
    return '%d:%02d' % (sec // 60, sec % 60)


def tabla(res):
    print('%-30s %-16s %5s %5s %5s %4s %4s %4s %5s %5s | %s' % (
        'canción', 'grupo', 'dur', 'notas', 'dens', 'pico', 'rap', 'jack', 'bruta', 'DIFF', 'etiqueta doc'))
    for gid, _, songs in GROUPS:
        for s, _ in songs:
            r = res[s]
            m = r['m']
            print('%-30s %-16s %5s %5d %5.2f %4.1f %4.2f %4.2f %5.2f %5d | %s' % (
                s[:30], gid[:16], fmt_t(round(r['dur'])), m['notas'], m['dens'], m['pico5'], m['rapidas'], m['jacks'],
                r['p']['bruta'], r['diff'], r['doc']))


def resumen(res):
    print('\nMedia de la dificultad por etiqueta de CANCIONES.md (objetivo: Fácil 1-3, Normal 3-5, Difícil 5-7, '
          'Muy difícil 7-9, Extrema 9-10):')
    for e in ETIQUETAS:
        v = [r['diff'] for r in res.values() if r['doc'] == e]
        if v:
            print('  %-12s %3d canciones  media %.1f  rango %d-%d' % (e, len(v), sum(v) / len(v), min(v), max(v)))
    print('\nReparto de la dificultad (%d canciones):' % len(res))
    for d in range(1, 11):
        n = sum(1 for r in res.values() if r['diff'] == d)
        print('  %2d  %3d  %s' % (d, n, '#' * n))


def llegada():
    """Canción -> (niveles que hay que pasar antes de su nodo, pasos andando desde el primero de W1). Va por oleadas: en cada una se
    supera todo lo que ya se alcanza, con las reglas de `world_graph.py`."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import world_graph as wg
    game = wg.Game()
    pasos, cola = {wg.START: 0}, [wg.START]
    for aqui in cola:
        for otro in [o for _, _, o in game.edges.get(aqui, [])] + ([game.doors[aqui]] if aqui in game.doors else []):
            if otro not in pasos:
                pasos[otro] = pasos[aqui] + 1
                cola.append(otro)
    hechos, vistos, ola, n = set(), {wg.START[0]}, {}, 0
    while True:
        alcanza = game.reach(wg.START, hechos, vistos)
        ahora, mundos = game.to_do(alcanza, hechos), {k[0] for k in alcanza}
        if ahora == hechos and mundos <= vistos:
            break
        ola.update({k: n for k in ahora - hechos})
        hechos, vistos, n = hechos | ahora, vistos | mundos, n + 1
    res = {}
    for k, nodo in game.node.items():
        for s in (nodo.get('song'), nodo.get('remix')):
            if s and k in ola:
                res[s] = min(res.get(s, (999, 999)), (ola[k], pasos[k]))
    return res


def ordenar():
    """Los grupos por lo pronto que sale en el mapa su primera canción (él, 24/12/2026). Evil B01 abre la lista, porque TR-BK se juega
    con Raymond antes de llegar al mapa, y Extras la cierra; dentro de Extras, lo mismo con cada mod."""
    cuando = llegada()
    primera = lambda songs: min(cuando.get(s, (999, 999)) for s, _ in songs)
    grupos = []
    for gid, gname, songs in GROUPS:
        if gid == 'extras':
            mods = {}
            for s, mod in songs:
                mods.setdefault(mod, []).append((s, mod))
            songs = [x for grupo in sorted(mods.values(), key=primera) for x in grupo]
        grupos.append((gid, gname, songs))
    return sorted(grupos, key=lambda g: (g[0] != 'evil_bk', g[0] == 'extras', primera(g[2])))


def grupos_json():
    return [{'id': gid, 'name': gname, 'songs': [s for s, _ in songs]} for gid, gname, songs in ordenar()]


def reordenar():
    """Solo el orden: los datos de cada canción se quedan como están."""
    with open(OUT, encoding='utf-8') as f:
        data = json.load(f)
    antes = sorted(s for g in data['groups'] for s in g['songs'])
    data['groups'] = grupos_json()
    assert antes == sorted(s for g in data['groups'] for s in g['songs']), 'el Freeplay no tiene las mismas canciones que GROUPS'
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write('\n')
    for g in data['groups']:
        print('%-24s %s' % (g['name'], ', '.join(g['songs'])))


def cambios(nuevo):
    """Lo que al escribir cambiaría o desaparecería de las canciones que ya están en freeplay.json."""
    if not os.path.exists(OUT):
        return []
    with open(OUT, encoding='utf-8') as f:
        antes = json.load(f)['songs']
    out = []
    for s, a in antes.items():
        n = nuevo.get(s)
        if n is None:
            out.append('  %s: desaparecería' % s)
        else:
            out += ['  %s, %s: %r -> %r' % (s, k, a.get(k), n.get(k)) for k in sorted(set(a) | set(n)) if a.get(k) != n.get(k)]
    return out


def escribir(res):
    data = {'hidden': OCULTAS, 'groups': grupos_json(), 'songs': {}}
    for gid, _, songs in GROUPS:
        for s, _ in songs:
            r = res[s]
            data['songs'][s] = {'mod': r['mod'], 'difficulty': r['diff'], 'length': LARGOS.get(s) or int(round(r['dur'])),
                                'mechanics': r['tags']}
            if s in SIN_NODO:  # campo opcional: se desbloquea al superar la canción gemela (ver PROPUESTA_MUNDOS.md)
                data['songs'][s]['unlocksWith'] = SIN_NODO[s]
    pisado = cambios(data['songs'])
    if pisado and '--pisar' not in sys.argv:
        raise SystemExit('\nNO escrito. Esto cambiaría lo que ya hay en freeplay.json:\n%s\n'
                         'Si es un retoque a mano del JSON, pásalo a las tablas del script; si el cambio es el que '
                         'quieres, repite con --write --pisar.' % '\n'.join(pisado))
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write('\n')
    print('\nEscrito', OUT)


def main():
    if '--orden' in sys.argv:
        return reordenar()
    res = calcular()
    tabla(res)
    resumen(res)
    if '--check' in sys.argv:
        comprobar(res)
    if '--write' in sys.argv:
        escribir(res)
    if '--csv' in sys.argv:
        path = sys.argv[sys.argv.index('--csv') + 1]
        with open(path, 'w', encoding='utf-8', newline='') as f:
            w = csv.writer(f)
            w.writerow(['song', 'group', 'mod', 'length', 'notes', 'dens', 'peak5', 'raw', 'difficulty', 'doc_label'])
            for s, r in res.items():
                w.writerow([s, r['group'], r['mod'], round(r['dur']), r['m']['notas'], round(r['m']['dens'], 2),
                            round(r['m']['pico5'], 1), round(r['p']['bruta'], 2), r['diff'], r['doc']])


if __name__ == '__main__':
    main()
