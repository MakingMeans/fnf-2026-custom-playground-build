"""Importa "Last Course", "Bad Day", "Golden Land", "No Party", "Dictator", "Demise" y "Paranoia" de Mario's Madness V2 (carpeta
mamami) a este juego.

Uso:  python tools/ports/mario_madness.py [carpeta assets del mod] [--pause] [--only=<cancion>] [--fonts=<carpeta>]
      (por defecto <MODS>/marios-madness-v2 (antes mamami)/assets)
      --pause: solo copia lo del menu de pausa (substates/MarioPauseSubState.hx), sin rehacer las canciones
      --only=no-party: solo esa cancion (y lo que comparte: piezas comunes, fuentes, su escenario, semana y listas)
      --fonts=<carpeta>: busca ahi las fuentes (assets/fonts de una copia del repo del mod) antes de descargarlas
      Necesita Pillow (el chispazo gris de Golden Land y el marco DS de No Party se generan aqui).

El mod esta hecho sobre Psych 0.4.2 y casi toda su logica esta escrita en su PlayState.hx. Aqui los
archivos van directos a las carpetas del juego (nada en mods/) y la logica va en Haxe:
  source/states/stages/MarioStage.hx     lo comun de Mario's Madness (camara, HUD, rotulo, eventos)
  source/states/stages/TurmoilSweep.hx   Last Course (ataques de la lengua, esquivar)
  source/states/stages/SuperBad.hx       Bad Day (caparazones, setas, notas veneno, game over)
  source/states/stages/LandStage.hx      Golden Land (fase .EXE, barra de tiempo trucada, game over)
  source/states/stages/PiracyStage.hx    No Party (vista DS vertical, HUD, disparadores, game over)
  source/states/stages/SecretStage.hx    Dictator (dialogo con subtitulos, balas Bill, camara en la GF, game over)
  source/states/stages/DemiseStage.hx    Demise (carrera con fondos que se repiten, subterraneo, cinematica, barra
                                         de tiempo trucada; personajes en tres piezas)
  source/states/stages/objects/DSWriting.hx   No Party: "Write DS" (calcar palabras con el raton y su nota)
  source/shaders/RippleShader.hx         distorsion de Bad Day
  source/shaders/VCRBorderShader.hx      pantalla curvada de Golden Land y Demise (con TVStaticShader o VCRMario85Shader)
  source/shaders/VCRMario85Shader.hx     lineas y colores corridos de televisor de Demise

Destino de los archivos:
  assets/base_game/shared/data/<cancion>/<cancion>-hard.json   chart convertido a psych_v1
  assets/base_game/shared/characters/<cancion>-*.json          personajes
  assets/base_game/shared/stages/turmoilsweep.json, superbad.json, landstage.json, piracy.json, secretbg.json,
  demiseport.json
  assets/base_game/shared/images/{last-course,bad-day,golden-land,no-party,dictator,demise,mario_madness}/   escenarios, HUD,
  flechas
  assets/base_game/shared/images/characters/<cancion>/                 atlas de personajes
  assets/base_game/shared/images/pixelUI/golden-land/, golden-landUI/  flechas pixel y calificaciones de Golden Land
  assets/base_game/shared/images/pixelUI/no-party/, no-partyUI/        flechas DS y calificaciones de No Party
  assets/base_game/shared/images/no-party/ds_frame.png   marco de consola DS alrededor de la columna de 480x720
                                                          (generado aqui: la ventana del juego no se toca)
  assets/base_game/shared/sounds/<cancion>/, music/<cancion>/, music/mario_madness/
  assets/base_game/songs/<cancion>/   Inst.ogg y Voices.ogg
  assets/base_game/shared/weeks/world1.json (Last Course, Bad Day), fp_mario_madness.json (Golden Land, No Party:
  solo Freeplay; la crea este script si no existe)
  assets/fonts/mariones.ttf, mario2.ttf, BIOSNormal.ttf, arial-rounded-mt-bold.ttf  (del repo del mod: el juego
  compilado las lleva dentro)
  assets/shared/sounds/freeplay/scroll.ogg, start.ogg   los sonidos de su Freeplay
  assets/base_game/shared/images/mario_madness/pause/, music/mario_madness/breakfast1-3.ogg,
  sounds/mario_madness/restart.ogg, data/<cancion>/desc.txt   su menu de pausa (PauseSubState.hx del mod)

Conversion del chart (Psych 0.4.2 -> psych_v1):
  - Los eventos iban como notas en el carril -1: pasan a la lista "events". La lista "events" que traiga
    el chart se descarta (el mod no la leia: Golden Land traia un "Change Scroll Speed" que nunca sonaba).
  - Los carriles eran relativos a mustHitSection: pasan a 0-3 jugador / 4-7 rival.
  - "player3" (la GF de verdad del mod) pasa a "gfVersion"; "Change Character" usa los nombres nuevos.
  - Si la seccion 0 cambia el BPM, ese es el BPM de la cancion (Psych 0.4.2 lo aplicaba en el primer
    pulso; Psych 1.0 nunca llama a sectionHit para la seccion 0). Golden Land: 174 -> 148.
  - Flechas y chispazos de Mario's Madness, sin el tinte RGB de Psych 1.0.
Es idempotente: se puede volver a ejecutar.
"""
import json
import os
import shutil
import sys
import urllib.request
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # tools/, para mods_root
from mods_root import mod_dir  # noqa: E402  (carpeta de los mods de origen, solo lectura)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = next((a for a in sys.argv[1:] if not a.startswith('--')), mod_dir('mamami') + '/assets')
ONLY = next((a.split('=', 1)[1] for a in sys.argv[1:] if a.startswith('--only=')), None)
LOCAL_FONTS = next((a.split('=', 1)[1] for a in sys.argv[1:] if a.startswith('--fonts=')), None)
SHARED = os.path.join(ROOT, 'assets', 'base_game', 'shared')
SONGS = os.path.join(ROOT, 'assets', 'base_game', 'songs')
FONTS = os.path.join(ROOT, 'assets', 'fonts')
LISTS = os.path.join(ROOT, 'assets', 'shared')  # weekList / stageList / characterList
# Las fuentes no estan en la carpeta del mod (van dentro del exe): se bajan del repo del codigo fuente.
FONT_URL = 'https://raw.githubusercontent.com/Dewott2501/Mario-Madness/main/assets/fonts/'

# Piezas comunes de Mario's Madness: origen (relativo a assets/ del mod) -> destino (relativo a shared/)
COMMON_FILES = {
    'images/Mario_NOTE_assets.png': 'images/mario_madness/Mario_NOTE_assets.png',
    'images/Mario_NOTE_assets.xml': 'images/mario_madness/Mario_NOTE_assets.xml',
    'shared/images/badMario_NOTE_assets.png': 'images/mario_madness/badMario_NOTE_assets.png',
    'shared/images/badMario_NOTE_assets.xml': 'images/mario_madness/badMario_NOTE_assets.xml',
    'shared/images/noteSplashes.png': 'images/mario_madness/noteSplashes.png',
    'shared/images/noteSplashes.xml': 'images/mario_madness/noteSplashes.xml',
    'shared/images/healthBarNEW.png': 'images/mario_madness/healthBarNEW.png',
    'shared/music/gameOverNew.ogg': 'music/mario_madness/gameOverNew.ogg',
    'shared/music/gameOverEndNew.ogg': 'music/mario_madness/gameOverEndNew.ogg',
}
# Cuenta atras, calificaciones y numeros del combo de Mario's Madness (los de FNF clasico, no los de
# Psych 1.0). Los escenarios los usan con "stageUI": "mario_madness" -> images/mario_madnessUI/.
COMMON_FILES.update({'shared/images/%s.png' % name: 'images/mario_madnessUI/%s.png' % name
                     for name in ('ready', 'set', 'go')})
COMMON_FILES.update({'shared/images/rating/%s.png' % name: 'images/mario_madnessUI/%s.png' % name
                     for name in ('sick', 'good', 'bad', 'shit', 'combo')})
COMMON_FILES.update({'images/numbers/num%d.png' % i: 'images/mario_madnessUI/num%d.png' % i for i in range(10)})
FONT_FILES = ['mariones.ttf', 'mario2.ttf', 'BIOSNormal.ttf', 'arial-rounded-mt-bold.ttf', 'ModernDOS.ttf']
# Sonidos del Freeplay de Mario's Madness (su CustomFreeplayState): cambiar de cancion y elegirla.
# Van en assets/shared (son del menu, no de una cancion); los usa states/FreeplayState.hx
MENU_SOUNDS = {
    'sounds/scrollMenu.ogg': 'sounds/freeplay/scroll.ogg',
    'sounds/FREEPLAY_START.ogg': 'sounds/freeplay/start.ogg',
}

# Paranoia: lo que tienen dibujado los fondos de 3840x2160 del escenario "virtual" (izquierda, arriba, derecha, abajo).
# ParanoiaStage.hx tiene las mismas esquinas (CROPS).
PARANOIA_CROPS = {
    'wall-bg': (1167, 0, 2568, 1369),
    'back-pipes': (447, 753, 3330, 1325),
    'back-platform': (1076, 1206, 2689, 1610),
    'front-pipes': (0, 684, 3840, 1735),
    'main-platform': (310, 1431, 3447, 2160),
    'corner-pipes': (0, 0, 1787, 438),
    'platform': (132, 845, 3679, 1767),
}

SONG_DATA = {
    'last-course': {
        'title': 'Last Course',
        'week_icon': 'last-course-turmoil',
        'week_color': [220, 58, 133],
        'stage': 'turmoilsweep',
        # personaje del mod -> personaje aqui
        'characters': {'bf-goomba': 'last-course-bf', 'turmoil1': 'last-course-turmoil', 'gf': 'gf'},
        # el game over usa una copia del jugador: asi aparece donde estaba en pantalla, como en el mod
        'extra_characters': {'last-course-bf-dead': 'bf-goomba'},
        'images': {
            'characters/BF_Goomba': 'characters/last-course/BF_Goomba',
            'characters/Turmoil_stand': 'characters/last-course/Turmoil_stand',
        },
        'icons': {'gbf': 'last-course-bf', 'turmoil': 'last-course-turmoil'},
        'files': {
            'shared/images/mario/Turmoil/ThirdBGTrees.png': 'images/last-course/ThirdBGTrees.png',
            'shared/images/mario/Turmoil/SecondBGTrees.png': 'images/last-course/SecondBGTrees.png',
            'shared/images/mario/Turmoil/MainFloorAndTrees.png': 'images/last-course/MainFloorAndTrees.png',
            'shared/images/mario/Turmoil/TreeLeaves.png': 'images/last-course/TreeLeaves.png',
            'shared/images/mario/Turmoil/TreesForeground.png': 'images/last-course/TreesForeground.png',
            'shared/images/mario/Turmoil/Turmoil_HARHARHARHAR.png': 'images/last-course/warning.png',
            'shared/images/mario/Turmoil/button.png': 'images/last-course/button.png',
            'shared/images/mario/Turmoil/button.xml': 'images/last-course/button.xml',
            'images/modstuff/126.png': 'images/last-course/vignette.png',
            'shared/sounds/warningT2.ogg': 'sounds/last-course/warningT2.ogg',
            'shared/sounds/TURMOIL-LENGUETAZO.ogg': 'sounds/last-course/TURMOIL-LENGUETAZO.ogg',
            'shared/sounds/turmoil_death1.ogg': 'sounds/last-course/turmoil_death1.ogg',
        },
        'game_over': {
            'gameOverChar': 'last-course-bf-dead',
            'gameOverSound': 'last-course/turmoil_death1',
            'gameOverLoop': 'mario_madness/gameOverNew',
            'gameOverEnd': 'mario_madness/gameOverEndNew',
        },
    },
    'bad-day': {
        'title': 'Bad Day',
        'week_icon': 'bad-day-mario',
        'week_color': [248, 64, 112],
        'stage': 'superbad',
        'characters': {'bfbad': 'bad-day-bf', 'badmario': 'bad-day-mario', 'gfbad': 'bad-day-gf',
                       'bfbaddeath': 'bad-day-bf-dead'},
        'extra_characters': {},
        'images': {
            'characters/bf_Bad_Day_Assets': 'characters/bad-day/bf_Bad_Day_Assets',
            'characters/gf_Bad_Day_Assets': 'characters/bad-day/gf_Bad_Day_Assets',
            'characters/badmario': 'characters/bad-day/badmario',
            'characters/BF_BadDay_DEAD_Assets': 'characters/bad-day/BF_BadDay_DEAD_Assets',
        },
        # el BF de Mario's Madness tiene su propio icono (distinto del de Psych)
        'icons': {'bad': 'bad-day-mario', 'bf': 'bad-day-bf'},
        'files': dict({
            'shared/images/mario/BadMario/lumpy.png': 'images/bad-day/lumpy.png',
            'shared/images/mario/BadMario/couch.png': 'images/bad-day/couch.png',
            'shared/images/mario/BadMario/sideBar.png': 'images/bad-day/sideBar.png',
            'shared/images/mario/BadMario/poisonVG.png': 'images/bad-day/poisonVG.png',
            'shared/images/mario/BadMario/HUD_Mario.png': 'images/bad-day/HUD_Mario.png',
            'shared/images/mario/BadMario/HUD_Mario.xml': 'images/bad-day/HUD_Mario.xml',
            'shared/images/mario/BadMario/HUD_Mario_Blue.png': 'images/bad-day/HUD_Mario_Blue.png',
            'shared/images/mario/BadMario/HUD_Mario_Blue.xml': 'images/bad-day/HUD_Mario_Blue.xml',
            'shared/images/mario/BadMario/shell.png': 'images/bad-day/shell.png',
            'shared/images/mario/BadMario/shroom.png': 'images/bad-day/shroom.png',
            'images/modstuff/bye.png': 'images/bad-day/bye.png',
            'images/modstuff/bye.xml': 'images/bad-day/bye.xml',
            'shared/sounds/fnf_loss_sfx2.ogg': 'sounds/bad-day/fnf_loss_sfx2.ogg',
            'shared/sounds/fnf_loss_sfx3.ogg': 'sounds/bad-day/fnf_loss_sfx3.ogg',
            'shared/music/badover.ogg': 'music/bad-day/badover.ogg',
            'shared/music/badoverEND.ogg': 'music/bad-day/badoverEND.ogg',
        }, **{'shared/sounds/bad-day/%s.ogg' % name: 'sounds/bad-day/%s.ogg' % name for name in (
            'line1', 'line2', 'line3', 'line4', 'line5', 'line6', 'smw_break_block', 'smw_item_reserve',
            'smw_jump', 'smw_scroll', 'smw_shell_kick', 'smw_spinjump', 'smw_stomp', 'smw_stomp2', 'smw_thud')}),
        'game_over': {
            'gameOverChar': 'bad-day-bf-dead',
            'gameOverSound': 'bad-day/fnf_loss_sfx2',
            'gameOverLoop': 'bad-day/badover',
            'gameOverEnd': 'bad-day/badoverEND',
        },
    },
    'golden-land': {
        'title': 'Golden Land',
        'week': 'fp_mario_madness',  # de momento solo en Freeplay
        'week_icon': 'golden-land-mario',
        'week_color': [148, 148, 148],
        'stage': 'landstage',
        'characters': {'bfgbv2': 'golden-land-bf', 'gbv2': 'golden-land-mario', 'gbv2evil': 'golden-land-mario-evil',
                       'gfland': 'golden-land-gf'},
        'extra_characters': {},
        'images': {
            'characters/BFLand_v2': 'characters/golden-land/BFLand_v2',
            'characters/GB_Phase1': 'characters/golden-land/GB_Phase1',
            'characters/GB_Phase2': 'characters/golden-land/GB_Phase2',
            'characters/gfland': 'characters/golden-land/gfland',
        },
        'icons': {'bf-land2': 'golden-land-bf', 'gb': 'golden-land-mario'},
        # Escenario pixel ("stageUI": "golden-land-pixel"): Psych busca las flechas en pixelUI/<arrowSkin> y las
        # calificaciones en golden-landUI/<nombre>-pixel (LandStage las devuelve al tamano del mod)
        'chart': {'arrowSkin': 'golden-land/GB_NOTE_assets', 'splashSkin': 'golden-land/noteSplashes'},
        'files': dict({
            'shared/images/mario/EXE2/old/Mario_Phase2_Background_Assets_Static.png': 'images/golden-land/static.png',
            'shared/images/mario/EXE2/old/Mario_Phase2_Background_Assets_Static.xml': 'images/golden-land/static.xml',
            'images/modstuff/Mario_Phase2_Background_Assets_Overlay.png': 'images/golden-land/overlay.png',
            'images/modstuff/Mario_Phase2_Background_Assets_Overlay.xml': 'images/golden-land/overlay.xml',
            'images/modstuff/gameovers/golden_land_gameover.png': 'images/golden-land/gameover.png',
            'shared/images/GBhealthBarNEW.png': 'images/golden-land/GBhealthBarNEW.png',
            'images/pixelUI/GB_NOTE_assets.png': 'images/pixelUI/golden-land/GB_NOTE_assets.png',
            'images/pixelUI/GB_NOTE_assetsENDS.png': 'images/pixelUI/golden-land/GB_NOTE_assetsENDS.png',
            'shared/sounds/GBdeath.ogg': 'sounds/golden-land/GBdeath.ogg',
            'shared/music/GBgameover.ogg': 'music/golden-land/GBgameover.ogg',
            'shared/music/GBconfirm.ogg': 'music/golden-land/GBconfirm.ogg',
            'shared/music/GBchuckle.ogg': 'music/golden-land/GBchuckle.ogg',
        }, **{'shared/images/mario/EXE2/%s/%d.png' % (phase, i): 'images/golden-land/%s/%d.png' % (phase, i)
              for phase in ('normal', 'bad') for i in range(1, 5)},
           **{'shared/images/rating/gb%s.png' % name: 'images/golden-landUI/%s-pixel.png' % name
              for name in ('sick', 'good', 'bad', 'shit', 'combo')},
           **{'images/numbers/gbnum%d.png' % i: 'images/golden-landUI/num%d-pixel.png' % i for i in range(10)}),
        # En el mod todas las notas de Golden Land llevaban saturacion -100 (ColorSwap) y sus chispazos la
        # heredaban: se guarda una copia gris del chispazo del mod (ver port_gray_splash)
        'gray_splash': ('shared/images/noteSplashes', 'images/golden-land/noteSplashes'),
        'game_over': {
            # BF se oculta: el game over es una imagen (LandGameOver en LandStage.hx). Con el mismo nombre que
            # el jugador, GameOverSubstate reutiliza el BF de la partida en vez de cargar otro.
            'gameOverChar': 'golden-land-bf',
            'gameOverSound': 'golden-land/GBdeath',
            'gameOverLoop': 'golden-land/GBgameover',
            'gameOverEnd': 'golden-land/GBconfirm',
        },
    },
    'no-party': {
        'title': 'No Party',
        'week': 'fp_mario_madness',  # de momento solo en Freeplay
        'week_icon': 'no-party-hallyboo',
        'week_color': [42, 85, 170],
        'stage': 'piracy',
        'characters': {'djbf': 'no-party-bf', 'djmario': 'no-party-hallyboo', 'gf': 'gf'},
        'extra_characters': {},
        'images': {
            'characters/DJ_Hallyboo_BF_Assetsa': 'characters/no-party/DJ_Hallyboo_BF_Assetsa',
            'characters/DJ_Hallyboo_Assetsa': 'characters/no-party/DJ_Hallyboo_Assetsa',
        },
        'icons': {'bfhally': 'no-party-bf', 'hally': 'no-party-hallyboo'},
        # Escenario pixel ("stageUI": "no-party-pixel"): flechas DS en pixelUI/no-party/ (PiracyStage pone
        # PlayState.daPixelZoom a 2.6, como el mod) y calificaciones en no-partyUI/<nombre>-pixel
        'chart': {'arrowSkin': 'no-party/DS_NOTE_assets', 'splashSkin': 'no-party/noteSplashes'},
        'files': dict({
            'shared/images/mario/piracy/%s.png' % name: 'images/no-party/%s.png' % name for name in (
                'HallyBG1', 'HallyBG2', 'HallyBG3', 'HallyBG4', 'bgbottom', 'paper', 'start', 'Finish', 'bfspotlight',
                'spotlight')}, **{
            'images/modstuff/bar1.png': 'images/no-party/bar1.png',  # barra de vida: vacia (morada)
            'images/modstuff/bar2.png': 'images/no-party/bar2.png',  # y llena (azul)
            'images/modstuff/gameovers/hallyboodeath.png': 'images/no-party/gameover.png',  # clic = reintentar
            'images/modstuff/gameovers/hallyboodeath2.png': 'images/no-party/gameover_text.png',
            'images/cursor.png': 'images/no-party/cursor.png',
            'images/pixelUI/DS_NOTE_assets.png': 'images/pixelUI/no-party/DS_NOTE_assets.png',
            'images/pixelUI/DS_NOTE_assetsENDS.png': 'images/pixelUI/no-party/DS_NOTE_assetsENDS.png',
            'shared/sounds/lightOn.ogg': 'sounds/no-party/lightOn.ogg',
            'shared/sounds/finish.ogg': 'sounds/no-party/finish.ogg',
            'shared/sounds/hallyboostart.ogg': 'sounds/no-party/hallyboostart.ogg',
            'shared/music/hallyboogameover.ogg': 'music/no-party/hallyboogameover.ogg',
            'shared/music/hallybooretry.ogg': 'music/no-party/hallybooretry.ogg',
        }, **{'sounds/piracy/line%d.ogg' % i: 'sounds/no-party/line%d.ogg' % i for i in range(1, 7)},
           # las calificaciones normales de Mario's Madness (el escenario las deja a 0.3, como el mod); los numeros
           # no se ven, pero Psych los precarga
           **{'shared/images/rating/%s.png' % name: 'images/no-partyUI/%s-pixel.png' % name
              for name in ('sick', 'good', 'bad', 'shit', 'combo')},
           **{'images/numbers/num%d.png' % i: 'images/no-partyUI/num%d-pixel.png' % i for i in range(10)}),
        # Los chispazos de siempre del mod, a su color y sin pixelar (en un escenario pixel Psych los pixelaria)
        'color_splash': ('shared/images/noteSplashes', 'images/no-party/noteSplashes'),
        'ds_frame': 'images/no-party/ds_frame',
        'game_over': {
            # BF se oculta: el game over son dos imagenes (PiracyGameOver en PiracyStage.hx). Con el mismo nombre que
            # el jugador, GameOverSubstate reutiliza el BF de la partida en vez de cargar otro.
            'gameOverChar': 'no-party-bf',
            'gameOverSound': 'no-party/hallyboostart',
            'gameOverLoop': 'no-party/hallyboogameover',
            'gameOverEnd': 'no-party/hallybooretry',
        },
    },
    'dictator': {
        'title': 'Dictator',
        'week': 'fp_mario_madness',  # de momento solo en Freeplay
        'week_icon': 'dictator-mario',
        'week_color': [57, 88, 127],
        'stage': 'secretbg',
        # Mario empieza de espaldas (secretmario-dialogue, solo para el dialogo) y en el paso 128 pasa a secretmario
        'characters': {'bfsecret': 'dictator-bf', 'secretmario-dialogue': 'dictator-mario-dialogue',
                       'secretmario': 'dictator-mario', 'gfsecret': 'dictator-gf', 'bfsecretgameover': 'dictator-bf-dead'},
        'extra_characters': {},
        'images': {
            'characters/Secret_Histories_BF_Assets': 'characters/dictator/Secret_Histories_BF_Assets',
            'characters/mashedmario_dialogue': 'characters/dictator/mashedmario_dialogue',
            'characters/mashedmario': 'characters/dictator/mashedmario',
            'characters/Secret_Histories_GF_Assets': 'characters/dictator/Secret_Histories_GF_Assets',
            'characters/Secret_Histories_Gameover': 'characters/dictator/Secret_Histories_Gameover',
        },
        'icons': {'bfsecret': 'dictator-bf', 'secret': 'dictator-mario'},
        # El mod ponia al BF del game over en la posicion de pantalla del jugador menos (600, 360), sin su
        # "position"; GameOverSubstate suma la diferencia de "position" entre los dos: [0 - 600, 350 - 360]
        'char_fix': {'dictator-bf-dead': {'position': [-600, -10]}},
        'files': {
            **{'shared/images/mario/secret/%s.png' % name: 'images/dictator/%s.png' % name
               for name in ('SkyBox', 'BackTrees', 'WallAndFloor', 'BushesForeground')},
            **{'shared/images/mario/secret/%s.%s' % (name, ext): 'images/dictator/%s.%s' % (name, ext)
               for name in ('SECRETEXPLOSION', 'BulletBill_Warning') for ext in ('png', 'xml')},
            # notas "Bullet Bill" / "Bullet2" (y su explosion, el prefijo "notesplash" del mismo atlas)
            **{'shared/images/BulletBillMario_NOTE_assets.%s' % ext: 'images/dictator/BulletBillMario_NOTE_assets.%s' % ext
               for ext in ('png', 'xml')},
            **{'shared/sounds/%s.ogg' % name: 'sounds/dictator/%s.ogg' % name
               for name in ('SHbulletmiss', 'SHbullethit', 'SHtalk', 'SHdeath', 'fnf_loss_sfx2')},
            'shared/music/SHgameover.ogg': 'music/dictator/SHgameover.ogg',
        },
        'game_over': {
            # GameOverSubstate.hx del mod: fnf_loss_sfx2 (el goodbye_old_friend del escenario lo pisaba), SHgameover
            # y el final de siempre
            'gameOverChar': 'dictator-bf-dead',
            'gameOverSound': 'dictator/fnf_loss_sfx2',
            'gameOverLoop': 'dictator/SHgameover',
            'gameOverEnd': 'mario_madness/gameOverEndNew',
        },
    },
    'demise': {
        'title': 'Demise',
        'week': 'fp_mario_madness',  # de momento solo en Freeplay (el video de entrada era del modo historia)
        'week_icon': 'demise-mx',
        'week_color': [120, 16, 8],
        'stage': 'demiseport',
        # bf_demise / mx_demise corren en la superficie; en el subterraneo (disparadores 1 y 2) pasan a los *UG.
        # Cada uno va en tres piezas del mismo atlas (cuerpo, piernas y brazo): las monta DemiseStage
        'characters': {'bf_demise': 'demise-bf', 'mx_demise': 'demise-mx', 'bf_demiseUG': 'demise-bf-ug',
                       'mx_demiseUG': 'demise-mx-ug', 'bf_demisedeath': 'demise-bf-dead', 'none': 'gf'},
        'extra_characters': {},
        'images': {
            'characters/Demise_BF_Assets': 'characters/demise/Demise_BF_Assets',
            'characters/MX_Demise_Assets': 'characters/demise/MX_Demise_Assets',
            'characters/Demise_BF_Assets_Underground': 'characters/demise/Demise_BF_Assets_Underground',
            'characters/MX_Demise_Assets_Underground': 'characters/demise/MX_Demise_Assets_Underground',
            'characters/MX_DEMISE_GameOver_Assets': 'characters/demise/MX_DEMISE_GameOver_Assets',
        },
        'icons': {'bfdemise': 'demise-bf', 'MXdemise': 'demise-mx'},
        # GameOverSubstate.hx del mod: el BF del game over en la posicion de pantalla del jugador menos (600, 150), sin
        # su "position"; aqui se suma la diferencia de "position" entre los dos: [-30 - 600, 230 - 150]
        'char_fix': {'demise-bf-dead': {'position': [-630, 80]}},
        # El mod cambiaba de personajes 2 pulsos despues de los disparadores 1 (al subterraneo) y 2 (vuelta arriba).
        # Aqui van como "Bikini Change Character" (objects/LazyCharacters.hx): cada pareja se carga poco antes y se
        # suelta al dejar de usarse, en vez de tener los cuatro atlas (dos de 8192x8192) cargados toda la cancion.
        'lazy_changes': {
            'beats_after': 2,
            '1': [['1', 'demise-mx-ug'], ['0', 'demise-bf-ug']],
            '2': [['1', 'demise-mx'], ['0', 'demise-bf']],
        },
        'files': {
            **{'shared/images/mario/MX/demise/1/%s.png' % name: 'images/demise/1/%s.png' % name
               for name in ('Demise_BG_BG1', 'Demise_BG_BG2', 'Demise_BG_BGCaca', 'Demise_BG_Foreground1',
                            'Demise_BG_Foreground2', 'Demise_BG_Foreground3', 'Demise_BG_Foreground4', 'transition')},
            **{'shared/images/mario/MX/demise/2/%s.png' % name: 'images/demise/2/%s.png' % name
               for name in ('Demise_BG2_BG1', 'Demise_BG2_BG2', 'Demise_BG2_Foreground1', 'Demise_BG2_Foreground2')},
            # en el mod se llamaban "*.png.png"
            **{'shared/images/mario/MX/demise/2/%s.png.png' % name: 'images/demise/2/%s.png' % name
               for name in ('Demise_BG2_Mountains', 'Demise_BG2_BGLower')},
            **{'shared/images/mario/MX/demise/%s.%s' % (name, ext): 'images/demise/%s.%s' % (name, ext)
               for name in ('1/Demise_BG_suelo', '2/Demise_BG2_suelo', '2/Demise_BG2_techo', 'cutscene/DemiseBF_Cutscene1',
                            'cutscene/DemiseBF_Cutscene2', 'cutscene/DemiseBF_Cutscene3', 'cutscene/DemiseBF_Cutscene4')
               for ext in ('png', 'xml')},
            'shared/images/mario/MX/demise/cutscene/MXJump.png': 'images/demise/cutscene/MXJump.png',
            'shared/sounds/MXdeathdemise.ogg': 'sounds/demise/MXdeathdemise.ogg',
            'shared/music/MXgameover.ogg': 'music/demise/MXgameover.ogg',
            'shared/music/MXconfirm.ogg': 'music/demise/MXconfirm.ogg',
        },
        # Atlas con mucho hueco vacio a la derecha o abajo: se recortan (sin tocar las coordenadas de los fotogramas,
        # asi que se ven igual). El suelo de la superficie pasa de 8192x8192 a 8192x4119: la mitad de memoria grafica.
        'crop_atlases': ['images/demise/1/Demise_BG_suelo', 'images/demise/2/Demise_BG2_suelo',
                         'images/demise/2/Demise_BG2_techo'] +
                        ['images/demise/cutscene/DemiseBF_Cutscene%d' % i for i in range(1, 5)] +
                        ['images/characters/demise/' + name for name in (
                            'Demise_BF_Assets', 'Demise_BF_Assets_Underground', 'MX_Demise_Assets',
                            'MX_Demise_Assets_Underground', 'MX_DEMISE_GameOver_Assets')],
        # Fotogramas con mucho borde transparente (la cinematica: Cutscene3 son 225 MB de recuadros con 37 MB de dibujo):
        # se recortan uno a uno y se reempaquetan, sin perder nada (16/12/2026, memoria de Demise)
        'repack_atlases': ['images/demise/cutscene/DemiseBF_Cutscene%d' % i for i in range(1, 5)],
        'game_over': {
            'gameOverChar': 'demise-bf-dead',
            'gameOverSound': 'demise/MXdeathdemise',
            'gameOverLoop': 'demise/MXgameover',
            'gameOverEnd': 'demise/MXconfirm',
        },
    },
    'paranoia': {
        'title': 'Paranoia',
        'week': 'fp_mario_madness',  # de momento solo en Freeplay
        'week_icon': 'paranoia-mrv',
        'week_color': [150, 16, 16],
        'stage': 'virtual',
        # Mr. Virtual (mrv2) pasa a su dialogo (vDialog2) a los 99,5 s, a la GF poseida (vGF2, mismo atlas que mrv2) a
        # los 107,6 s y vuelve a ser mrv2 a los 139,4 s. La GF de verdad la creaba invisible: aqui no se crea.
        'characters': {'vBF': 'paranoia-bf', 'mrv2': 'paranoia-mrv', 'vDialog2': 'paranoia-mrv-dialogue',
                       'vGF2': 'paranoia-mrv-gf', 'gf': 'gf'},
        'extra_characters': {},
        'images': {
            'characters/MRV_Boyfriend_Assets': 'characters/paranoia/MRV_Boyfriend_Assets',
            'characters/Mr_Virtual_V2_Assets': 'characters/paranoia/Mr_Virtual_V2_Assets',
            'characters/Mr_Virtual_V2_DIALOGUE': 'characters/paranoia/Mr_Virtual_V2_DIALOGUE',
        },
        # bfvsad: el de BF desde los 106 s. El fondo «TOO LATE» (images/paranoia/too-late.png) sale a mano de images/toolate.bmp, a 64 colores
        'icons': {'bfv': 'paranoia-bf', 'v': 'paranoia-mrv', 'gfv': 'paranoia-mrv-gf', 'bfvsad': 'paranoia-bf-sad'},
        # Escenario pixel ("stageUI": "paranoia-pixel"): flechas de Virtual Boy en pixelUI/paranoia/ (ParanoiaStage pone
        # PlayState.daPixelZoom a 3.5, como el mod) y calificaciones en paranoiaUI/<nombre>-pixel
        'chart': {'arrowSkin': 'paranoia/Virtual_NOTE_assets', 'splashSkin': 'paranoia/noteSplashes'},
        # Los "Change Character" pasan a "Bikini Change Character" (LazyCharacters): el dialogo (un atlas de 8192x8192)
        # solo se carga poco antes de salir y se suelta al acabar, en vez de estar cargado toda la cancion
        'lazy_chars': True,
        'files': dict({
            'shared/images/mario/virtual/%s.png' % name: 'images/paranoia/%s.png' % new for name, new in (
                ('Wall Bg', 'wall-bg'), ('Back Pipes', 'back-pipes'), ('Back Platform', 'back-platform'),
                ('Front Pipes', 'front-pipes'), ('Main Platform', 'main-platform'),
                ('Corner top Left Pipes', 'corner-pipes'), ('headbg', 'headbg'), ('Platform', 'platform'),
                ('MrVGameover1', 'gameover-bf'), ('MrVGameover2', 'gameover-head'), ('MrVGameover3', 'gameover-hand'),
                ('MrVGameover4', 'gameover-continue'))}, **{
            'shared/images/mario/virtual/v_koopa_thorny.%s' % ext: 'images/paranoia/koopa.%s' % ext for ext in ('png', 'xml')}, **{
            'shared/images/characters/Mr_Virtual_Girlfriend_Assets_jaj.%s' % ext: 'images/paranoia/gf-taken.%s' % ext
            for ext in ('png', 'xml')}, **{
            'images/pixelUI/Virtual_NOTE_assets.png': 'images/pixelUI/paranoia/Virtual_NOTE_assets.png',
            'images/pixelUI/Virtual_NOTE_assetsENDS.png': 'images/pixelUI/paranoia/Virtual_NOTE_assetsENDS.png',
            'images/modstuff/luigi/luigiV.png': 'images/paranoia/luigiV.png',
            'shared/sounds/virtualintro.ogg': 'sounds/paranoia/virtualintro.ogg',
            'shared/music/mrvover.ogg': 'music/paranoia/mrvover.ogg',
        }, **{'sounds/virtual/line%d.ogg' % i: 'sounds/paranoia/line%d.ogg' % i for i in range(1, 6)},
           # las calificaciones normales de Mario's Madness (en rojo: lo hace el escenario)
           **{'shared/images/rating/%s.png' % name: 'images/paranoiaUI/%s-pixel.png' % name
              for name in ('sick', 'good', 'bad', 'shit', 'combo')},
           **{'images/numbers/num%d.png' % i: 'images/paranoiaUI/num%d-pixel.png' % i for i in range(10)}),
        # Fondos de 3840x2160 casi vacios: se recortan a lo que tienen (ParanoiaStage suma la esquina a su posicion)
        'crop_images': {'images/paranoia/' + name: box for name, box in PARANOIA_CROPS.items()},
        # el dialogo reempaquetado no cabe en 8192x8192 (sale 8192x8786): solo se recorta
        'crop_atlases': ['images/characters/paranoia/Mr_Virtual_V2_DIALOGUE'],
        'repack_atlases': ['images/characters/paranoia/' + name for name in ('MRV_Boyfriend_Assets', 'Mr_Virtual_V2_Assets')]
                          + ['images/paranoia/gf-taken', 'images/paranoia/koopa'],
        # el chispazo rojo para las cuatro direcciones, como en el mod (sin pixelar)
        'red_splash': ('shared/images/noteSplashes', 'images/paranoia/noteSplashes'),
        'game_over': {
            # BF no se ve: el game over son las imagenes de Mr. Virtual con su cuenta atras (ParanoiaGameOver). Con el
            # mismo nombre que el jugador, GameOverSubstate reutiliza el BF de la partida en vez de cargar otro.
            'gameOverChar': 'paranoia-bf',
            'gameOverSound': 'fnf_loss_sfx',
            'gameOverLoop': 'paranoia/mrvover',
            'gameOverEnd': 'mario_madness/gameOverEndNew',
        },
    },
}

# Semanas que crea este script si no existen (solo Freeplay: ocultas en el modo historia). world1 ya existe.
NEW_WEEKS = {
    'fp_mario_madness': "Mario's Madness",
}

# Escenarios en formato Psych 1.0. Las posiciones de camara fijas de Mario's Madness (los valores
# 3-6 de cada personaje en el JSON del mod) van en las clases de los escenarios.
STAGES = {
    'turmoilsweep': {
        'directory': '',
        'defaultZoom': 0.9,
        'isPixelStage': False,
        'boyfriend': [870, 120],
        'girlfriend': [500, 50],
        'opponent': [-100, 130],
        'hide_girlfriend': True,  # el mod la creaba invisible
        'stageUI': 'mario_madness',
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    },
    'superbad': {
        'directory': '',
        'defaultZoom': 1.1,
        'isPixelStage': False,
        'boyfriend': [570, 50],
        'girlfriend': [600, 320],
        'opponent': [90, -190],
        'hide_girlfriend': False,
        'stageUI': 'mario_madness',
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    },
    'landstage': {
        'directory': '',
        'defaultZoom': 0.8,  # el JSON del mod decia 1, pero su PlayState lo ponia a 0.8
        'isPixelStage': True,
        'boyfriend': [869, 133],
        'girlfriend': [400, 100],
        'opponent': [-21, 103],
        'hide_girlfriend': False,
        # termina en -pixel: escenario pixel (flechas de Game Boy) con su carpeta golden-landUI/
        'stageUI': 'golden-land-pixel',
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    },
    # stages/piracy.json del mod: boyfriend [355, -90, 1300, 600, 1, 5], opponent [600, 100, 1300, 600, 1, 15].
    # Con upscroll PiracyStage baja a BF (y 280) y a Hallyboo (y 470), como el mod.
    'piracy': {
        'directory': '',
        'defaultZoom': 1,
        'isPixelStage': True,
        'boyfriend': [355, -90],
        'girlfriend': [922, 283],
        'opponent': [600, 100],
        'hide_girlfriend': True,  # el mod la creaba invisible
        'stageUI': 'no-party-pixel',
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    },
    # stages/secretbg.json del mod: boyfriend [1070, 220, 950, 550, 0.9, 45], girlfriend [567, 247, 670, 450, 0.7, 60],
    # opponent [-50, 200, 220, 350, 0.9, 45]
    'secretbg': {
        'directory': '',
        'defaultZoom': 0.9,
        'isPixelStage': False,
        'boyfriend': [1070, 220],
        'girlfriend': [567, 247],
        'opponent': [-50, 200],
        'hide_girlfriend': False,
        'stageUI': 'mario_madness',
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    },
    # stages/demiseport.json del mod: boyfriend [0, 100, 380, 350, 0.6, 60], girlfriend [400, 100, ...],
    # opponent [1900, 100, 1220, 0, 0.4, 60]
    'demiseport': {
        'directory': '',
        'defaultZoom': 0.6,
        'isPixelStage': False,
        'boyfriend': [0, 100],
        'girlfriend': [400, 100],
        'opponent': [1900, 100],
        'hide_girlfriend': True,  # el mod la ocultaba (y el chart no trae)
        'stageUI': 'mario_madness',
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    },
    # stages/virtual.json del mod: boyfriend [1100, 100, 1220, 550, 0.7, 30], girlfriend [870, 100],
    # opponent [100, 200, 260, 270, 0.45, 30]
    'virtual': {
        'directory': '',
        'defaultZoom': 0.6,
        'isPixelStage': True,
        'boyfriend': [1100, 100],
        'girlfriend': [870, 100],
        'opponent': [100, 200],
        'hide_girlfriend': True,  # el mod la creaba invisible
        'stageUI': 'paranoia-pixel',
        'camera_boyfriend': [0, 0],
        'camera_opponent': [0, 0],
        'camera_girlfriend': [0, 0],
        'camera_speed': 1,
    },
}

# Menu de pausa de Mario's Madness (su PauseSubState.hx): panel con estatica de TV, botones de Mario, musica
# breakfast 1-3 al azar y el sonido de reiniciar. Cada cancion pone su descripcion y creditos en desc.txt
# (linea 1: descripcion, linea 2: creditos; los espacios de mas hacen de salto de linea en su cuadro de 700 px).
PAUSE_FILES = {'images/modstuff/pause/momichi.png': 'images/mario_madness/pause/momichi.png'}
PAUSE_FILES.update({'images/mainmenu/pause/Mario_pause_%s.%s' % (name, ext): 'images/mario_madness/pause/%s.%s' % (name.lower(), ext)
                    for name in ('Resume', 'Restart', 'Botplay', 'Exit') for ext in ('png', 'xml')})
PAUSE_FILES.update({'shared/music/breakfast%d.ogg' % i: 'music/mario_madness/breakfast%d.ogg' % i for i in range(1, 4)})
PAUSE_FILES['sounds/RESTART.ogg'] = 'sounds/mario_madness/restart.ogg'

copied = []


def src(rel):
    return os.path.join(SRC, *rel.split('/'))


def copy(from_rel, to_abs):
    os.makedirs(os.path.dirname(to_abs), exist_ok=True)
    shutil.copyfile(src(from_rel), to_abs)
    copied.append(to_abs)


def write_json(to_abs, data):
    os.makedirs(os.path.dirname(to_abs), exist_ok=True)
    with open(to_abs, 'w', encoding='utf-8', newline='\n') as f:
        f.write(json.dumps(data, indent='\t', ensure_ascii=False) + '\n')
    copied.append(to_abs)


def read_json(rel):
    with open(src(rel), encoding='utf-8-sig') as f:
        return json.load(f)


def add_to_list(list_file, entry):
    path = os.path.join(LISTS, *list_file.split('/'))
    with open(path, encoding='utf-8') as f:
        lines = [line.strip() for line in f.read().splitlines()]
    if entry in lines:
        return
    lines = [line for line in lines if line] + [entry]
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')


def port_chart(song, info):
    chart = read_json('data/songData/%s/%s.json' % (song, song))['song']
    if info.get('events_file'):
        # el mod cargaba ademas un events.json aparte (PlayState.generateSong): sus eventos pasan al chart
        for section in read_json(info['events_file'])['song']['notes']:
            chart['notes'][0]['sectionNotes'].extend(n for n in section['sectionNotes'] if n[1] < 0)
    names = info['characters']
    chart['player1'] = names[chart['player1']]
    chart['player2'] = names[chart['player2']]
    # Psych 0.4.2 sacaba la GF de "player3"; "gfVersion" era un campo viejo sin uso
    chart['gfVersion'] = names[chart.pop('player3', None) or chart.get('gfVersion') or 'gf']
    # Psych 0.4.2 aplicaba el BPM de la seccion 0 en el primer pulso; Psych 1.0 no lo aplica nunca (no llama
    # a sectionHit para la seccion 0), asi que pasa a ser el BPM de la cancion
    first = chart['notes'][0] if chart['notes'] else {}
    if first.get('changeBPM') and first.get('bpm') and first['bpm'] != chart['bpm']:
        chart['bpm'] = first['bpm']

    events = {}
    notes_kept = 0
    for section in chart['notes']:
        must_hit = section.get('mustHitSection', True)
        beats = section.get('sectionBeats')
        if not isinstance(beats, (int, float)):
            steps = section.get('lengthInSteps') or 16
            beats = steps / 4
        section['sectionBeats'] = beats
        for key in ('lengthInSteps', 'typeOfSection'):
            section.pop(key, None)
        if section.get('gfSection') is None:
            section['gfSection'] = False
        new_notes = []
        for note in section['sectionNotes']:
            if note[1] < 0:
                # evento guardado como nota del carril -1: [tiempo, -1, nombre, valor1, valor2]
                value1 = note[3] if len(note) > 3 else ''
                value2 = note[4] if len(note) > 4 else ''
                if note[2] == 'Change Character':
                    value2 = names.get(value2, value2)
                events.setdefault(note[0], []).append([note[2], str(value1), str(value2)])
                continue
            player = must_hit if note[1] < 4 else not must_hit
            lane = note[1] % 4 + (0 if player else 4)
            new_note = [note[0], lane, note[2]]
            if len(note) > 3 and isinstance(note[3], str) and note[3]:
                new_note.append(note[3])
            new_notes.append(new_note)
            notes_kept += 1
        section['sectionNotes'] = new_notes

    # cambios de personaje que el mod hacia desde un disparador (Demise): eventos "Bikini Change Character"
    lazy = info.get('lazy_changes')
    if lazy:
        delay = lazy['beats_after'] * 60000 / chart['bpm']
        for time, items in list(events.items()):
            for item in items:
                if item[0] == 'Triggers Universal' and item[1].strip() in lazy:
                    for target, name in lazy[item[1].strip()]:
                        events.setdefault(round(time + delay, 3), []).append(['Bikini Change Character', target, name])

    if info.get('lazy_chars'):
        for items in events.values():
            for item in items:
                if item[0] == 'Change Character':
                    item[0] = 'Bikini Change Character'

    chart['events'] = [[time, events[time]] for time in sorted(events)]
    chart['format'] = 'psych_v1'
    chart['arrowSkin'] = 'mario_madness/Mario_NOTE_assets'
    chart['splashSkin'] = 'mario_madness/noteSplashes'
    chart.update(info.get('chart', {}))
    chart['disableNoteRGB'] = True
    chart['offset'] = 0
    chart['stage'] = info['stage']
    chart.pop('validScore', None)
    chart.update(info['game_over'])
    write_json(os.path.join(SHARED, 'data', song, '%s-hard.json' % song), chart)
    return notes_kept, sum(len(e) for e in events.values())


def port_characters(info):
    sources = dict((old, new) for old, new in info['characters'].items() if new != 'gf')
    for new, old in info['extra_characters'].items():
        sources[old + '>' + new] = new
    for key, new in sources.items():
        old = key.split('>')[0]
        data = read_json('characters/%s.json' % old)
        data['image'] = info['images'][data['image']]
        data['healthicon'] = info['icons'].get(data['healthicon'], data['healthicon'])
        data.update(info.get('char_fix', {}).get(new, {}))
        write_json(os.path.join(SHARED, 'characters', new + '.json'), data)
    for old, new in info['images'].items():
        for ext in ('.png', '.xml'):
            copy('shared/images/' + old + ext, os.path.join(SHARED, 'images', *new.split('/')) + ext)
    for old, new in info['icons'].items():
        copy('images/icons/icon-%s.png' % old, os.path.join(SHARED, 'images', 'icons', 'icon-%s.png' % new))


def port_files(files):
    for old, new in files.items():
        copy(old, os.path.join(SHARED, *new.split('/')))


def crop_atlas(rel):
    """Recorta lo que sobra a la derecha y abajo de un atlas Sparrow ya copiado (rel: relativo a shared/, sin .png).

    Las coordenadas de los fotogramas no cambian (se corta desde la esquina de arriba a la izquierda), asi que se ve
    igual y ocupa menos en la grafica. Devuelve (ancho, alto) antes y despues."""
    import xml.etree.ElementTree as ET
    from PIL import Image
    png = os.path.join(SHARED, *rel.split('/')) + '.png'
    right = bottom = 0
    for sub in ET.parse(png[:-4] + '.xml').getroot().iter('SubTexture'):
        if sub.get('rotated') == 'true':
            return None  # no pasa en estos atlas; con giro habria que cambiar ancho por alto
        right = max(right, int(float(sub.get('x'))) + int(float(sub.get('width'))))
        bottom = max(bottom, int(float(sub.get('y'))) + int(float(sub.get('height'))))
    with Image.open(png) as img:
        before = img.size
        if right >= img.width and bottom >= img.height:
            return before, before
        cropped = img.crop((0, 0, min(right, img.width), min(bottom, img.height)))
    cropped.save(png)
    return before, cropped.size


def crop_image(rel, box):
    """Recorta una imagen ya copiada (rel: relativo a shared/, sin .png) a la caja (izquierda, arriba, derecha, abajo)."""
    from PIL import Image
    png = os.path.join(SHARED, *rel.split('/')) + '.png'
    with Image.open(png) as img:
        before = img.size
        if before == (box[2] - box[0], box[3] - box[1]):
            return before, before  # ya recortada
        cropped = img.crop(box)
    cropped.save(png, optimize=True)
    return before, cropped.size


def port_red_splash(from_rel, to_rel):
    """Paranoia: el chispazo rojo de siempre ("note splash red 1/2") en las cuatro direcciones, como el mod."""
    dst = os.path.join(SHARED, *to_rel.split('/'))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    copy(from_rel + '.png', dst + '.png')
    copy(from_rel + '.xml', dst + '.xml')
    animations = {}
    for num in (1, 2):
        for data, color in enumerate(('purple', 'blue', 'green', 'red')):
            name = color if num == 1 else color + str(num)
            animations[name] = {'prefix': 'note splash red %d' % num, 'fps': [22, 26], 'offsets': [0, 0],
                                'indices': [], 'name': name, 'noteData': data + (num - 1) * 4}
    write_json(dst + '.json', {'animations': animations, 'scale': 1, 'allowRGB': False, 'allowPixel': False,
                               'rgb': None})


def repack_atlas(rel, max_width=8192, padding=2):
    """Recorta el borde transparente de cada fotograma de un atlas Sparrow ya copiado y lo vuelve a empaquetar.

    Sin perder nada: cada fotograma guarda su tamano original (frameWidth/frameHeight) y frameX/frameY dicen donde va
    lo recortado, asi que flixel lo dibuja en el mismo sitio. Los fotogramas repetidos (mismo recuadro) se guardan una
    vez. Devuelve (ancho, alto) antes y despues, o None si el atlas tiene fotogramas girados."""
    import xml.etree.ElementTree as ET
    from PIL import Image
    png = os.path.join(SHARED, *rel.split('/')) + '.png'
    tree = ET.parse(png[:-4] + '.xml')
    subs = list(tree.getroot().iter('SubTexture'))
    if any(sub.get('rotated') == 'true' for sub in subs):
        return None
    img = Image.open(png).convert('RGBA')
    alpha = img.getchannel('A')
    pieces = {}  # recuadro original -> (recorte dentro del recuadro, imagen recortada)
    for sub in subs:
        box = tuple(int(float(sub.get(k))) for k in ('x', 'y', 'width', 'height'))
        if box in pieces:
            continue
        x, y, w, h = box
        bbox = alpha.crop((x, y, x + w, y + h)).getbbox() or (0, 0, 1, 1)
        pieces[box] = (bbox, img.crop((x + bbox[0], y + bbox[1], x + bbox[2], y + bbox[3])))
    # estanterias: de mas alto a mas bajo, con el ancho de un cuadrado de la misma area (como mucho max_width)
    area = sum((p.width + padding) * (p.height + padding) for _, p in pieces.values())
    width = min(max_width, max(max(p.width for _, p in pieces.values()) + padding, int(area ** 0.5 * 1.1)))
    placed, cx, cy, shelf = {}, 0, 0, 0
    for box in sorted(pieces, key=lambda b: -pieces[b][1].height):
        piece = pieces[box][1]
        if cx + piece.width > width:
            cx, cy, shelf = 0, cy + shelf + padding, 0
        placed[box] = (cx, cy)
        cx += piece.width + padding
        shelf = max(shelf, piece.height)
    out = Image.new('RGBA', (width, cy + shelf), (0, 0, 0, 0))
    for box, (px, py) in placed.items():
        out.paste(pieces[box][1], (px, py))
    for sub in subs:
        box = tuple(int(float(sub.get(k))) for k in ('x', 'y', 'width', 'height'))
        bbox, piece = pieces[box]
        frame_x = int(float(sub.get('frameX', 0)))
        frame_y = int(float(sub.get('frameY', 0)))
        frame_w = sub.get('frameWidth', str(box[2]))
        frame_h = sub.get('frameHeight', str(box[3]))
        sub.set('x', str(placed[box][0]))
        sub.set('y', str(placed[box][1]))
        sub.set('width', str(piece.width))
        sub.set('height', str(piece.height))
        sub.set('frameX', str(frame_x - bbox[0]))
        sub.set('frameY', str(frame_y - bbox[1]))
        sub.set('frameWidth', frame_w)
        sub.set('frameHeight', frame_h)
    before = img.size
    out.save(png)
    tree.write(png[:-4] + '.xml', encoding='utf-8', xml_declaration=True)
    return before, out.size


def port_audio(song):
    for name in ('Inst.ogg', 'Voices.ogg'):
        copy('songs/%s/%s' % (song, name), os.path.join(SONGS, song, name))


def port_fonts():
    os.makedirs(FONTS, exist_ok=True)
    for name in FONT_FILES:
        path = os.path.join(FONTS, name)
        if os.path.exists(path):
            continue
        if LOCAL_FONTS and os.path.isfile(os.path.join(LOCAL_FONTS, name)):
            shutil.copyfile(os.path.join(LOCAL_FONTS, name), path)
            copied.append(path)
            continue
        print('descargando', FONT_URL + name)
        with urllib.request.urlopen(FONT_URL + name, timeout=60) as response:
            data = response.read()
        with open(path, 'wb') as f:
            f.write(data)
        copied.append(path)


def new_week(name):
    """Semana solo de Freeplay, con la misma forma que world1.json."""
    return {
        'songs': [],
        'weekCharacters': ['', 'bf', 'gf'],
        'weekBackground': 'stage',
        'storyName': name,
        'weekBefore': '',
        'weekName': name,
        'startUnlocked': True,
        'difficulties': '',
        'hideStoryMode': True,
        'hideFreeplay': False,
    }


def selected_songs():
    """Las canciones que toca importar (todas, o solo la de --only=)."""
    if ONLY is None:
        return dict(SONG_DATA)
    if ONLY not in SONG_DATA:
        raise SystemExit('Cancion desconocida en --only: %s (hay: %s)' % (ONLY, ', '.join(SONG_DATA)))
    return {ONLY: SONG_DATA[ONLY]}


def port_week_and_lists():
    weeks = {}
    songs_now = selected_songs()
    for song, info in songs_now.items():
        weeks.setdefault(info.get('week', 'world1'), []).append((song, info))
    for week_name, songs in weeks.items():
        week_path = os.path.join(SHARED, 'weeks', week_name + '.json')
        old_text = None
        if os.path.exists(week_path):
            with open(week_path, encoding='utf-8') as f:
                old_text = f.read()
            week = json.loads(old_text)
        else:
            week = new_week(NEW_WEEKS[week_name])
        for song, info in songs:
            if not any(entry[0].lower().replace(' ', '-') == song for entry in week['songs']):
                week['songs'].append([info['title'], info['week_icon'], info['week_color']])
        text = json.dumps(week, indent='\t', ensure_ascii=False) + '\n'
        if text != old_text:  # sin cambios no se reescribe
            with open(week_path, 'w', encoding='utf-8', newline='\n') as f:
                f.write(text)
            copied.append(week_path)
    # (una semana nueva hay que anadirla a mano a assets/shared/weeks/weekList.txt)
    for stage in STAGES:
        if any(info['stage'] == stage for info in songs_now.values()):
            add_to_list('data/stageList.txt', stage)
    for info in songs_now.values():
        for name in list(info['characters'].values()) + list(info['extra_characters']):
            if name != 'gf':
                add_to_list('data/characterList.txt', name)


def port_gray_splash(from_rel, to_rel, gray=True):
    """Copia en gris de un chispazo (atlas Sparrow), como lo pintaba el mod con saturacion -100.

    El ColorSwap del mod pasaba a HSV, ponia la saturacion a 0 y volvia a RGB: cada pixel queda con el
    valor de su canal mas alto. Con el .xml va un .json para el NoteSplash de Psych 1.0: las mismas
    animaciones que sin .json, pero sin tinte RGB y sin pixelar (en un escenario pixel Psych pixela los
    chispazos ×6; los del mod se veian en alta resolucion). Con gray=False se copia a su color (No Party)."""
    from PIL import Image, ImageChops  # solo hace falta para esto

    dst = os.path.join(SHARED, *to_rel.split('/'))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if gray:
        image = Image.open(src(from_rel + '.png')).convert('RGBA')
        r, g, b, a = image.split()
        gray_channel = ImageChops.lighter(ImageChops.lighter(r, g), b)  # el canal mas alto de cada pixel
        Image.merge('RGBA', (gray_channel, gray_channel, gray_channel, a)).save(dst + '.png', optimize=True)
        copied.append(dst + '.png')
    else:
        copy(from_rel + '.png', dst + '.png')
    copy(from_rel + '.xml', dst + '.xml')

    animations = {}
    for num in (1, 2):
        for data, color in enumerate(('purple', 'blue', 'green', 'red')):
            name = color if num == 1 else color + str(num)
            animations[name] = {'prefix': 'note splash %s %d' % (color, num), 'fps': [22, 26], 'offsets': [0, 0],
                                'indices': [], 'name': name, 'noteData': data + (num - 1) * 4}
    write_json(dst + '.json', {'animations': animations, 'scale': 1, 'allowRGB': False, 'allowPixel': False,
                               'rgb': None})


def port_pause():
    port_files(PAUSE_FILES)
    for song in selected_songs():
        copy('data/songData/%s/desc.txt' % song, os.path.join(SHARED, 'data', song, 'desc.txt'))


# Marco de No Party. El mod cambiaba la ventana del juego a 512x768 (vista vertical de Nintendo DS); aqui la
# ventana no se toca: la vista va en una columna de 480x720 en el centro (x 400-880, lo que se veia de cada camara
# en el mod) y a los lados se ve el cuerpo de una consola DS. Las camaras del juego siguen midiendo 1280 de ancho
# (asi el zoom y todas las coordenadas del mod salen igual) y este marco, en una camara por encima de ellas, tapa
# lo que quede fuera de la columna: tiene que ser opaco fuera de ella y transparente dentro.
DS_COLUMN = (400, 880)


def port_ds_frame(to_rel):
    from PIL import Image, ImageDraw, ImageFilter, ImageFont

    width, height = 1280, 720
    left, right = DS_COLUMN

    def font(size):
        path = os.path.join(FONTS, 'arial-rounded-mt-bold.ttf')
        return ImageFont.truetype(path, size) if os.path.exists(path) else ImageFont.load_default()

    # fondo: morado oscuro (la sala de Hallyboo) hacia negro, con un resplandor detras de la consola
    img = Image.new('RGBA', (width, height))
    d = ImageDraw.Draw(img)
    for y in range(height):
        t = y / (height - 1)
        d.line([(0, y), (width, y)], fill=(int(24 - 14 * t), int(15 - 9 * t), int(36 - 24 * t), 255))
    glow = Image.new('L', (width, height), 0)
    ImageDraw.Draw(glow).ellipse([160, -160, 1120, 880], fill=110)
    glow = glow.filter(ImageFilter.GaussianBlur(110))
    img = Image.composite(Image.new('RGBA', (width, height), (78, 44, 120, 255)), img, glow)
    d = ImageDraw.Draw(img)

    # cuerpo (negro onix), mas alto que la ventana: las pantallas llenan todo el alto
    bx0, bx1 = 128, 1152
    d.rounded_rectangle([bx0 + 4, -60, bx1 + 4, height + 60], radius=56, fill=(6, 5, 9, 255))  # sombra
    d.rounded_rectangle([bx0, -60, bx1, height + 60], radius=56, fill=(34, 32, 41, 255))
    for i, color in enumerate([(12, 11, 16), (18, 17, 23), (50, 47, 60), (60, 57, 72), (52, 49, 62), (42, 40, 51)]):
        d.line([(bx0 + i, 0), (bx0 + i, height)], fill=color + (255,))
        d.line([(bx1 - i, 0), (bx1 - i, height)], fill=color + (255,))

    # bisagra a la altura del cambio de pantalla (y 360)
    hy0, hy1 = 334, 386
    d.rectangle([bx0, hy0, bx1, hy1], fill=(22, 21, 28, 255))
    for y, color in ((hy0, (8, 8, 11)), (hy0 + 1, (8, 8, 11)), (hy0 + 6, (70, 66, 84)), (hy0 + 7, (58, 55, 70)),
                     (hy0 + 12, (40, 38, 49)), (hy1 - 6, (14, 13, 18)), (hy1 - 1, (8, 8, 11)), (hy1, (8, 8, 11))):
        d.line([(bx0, y), (bx1, y)], fill=color + (255,))
    # luces de encendido y de carga en el extremo derecho de la bisagra
    led_glow = Image.new('L', (width, height), 0)
    ImageDraw.Draw(led_glow).ellipse([1104, 342, 1132, 370], fill=150)
    led_glow = led_glow.filter(ImageFilter.GaussianBlur(6))
    img = Image.composite(Image.new('RGBA', (width, height), (60, 230, 90, 255)), img, led_glow)
    d = ImageDraw.Draw(img)
    d.ellipse([1114, 352, 1122, 360], fill=(150, 255, 160, 255))
    d.ellipse([1114, 366, 1122, 374], fill=(70, 46, 24, 255))

    # cristal alrededor de cada pantalla
    for y0, y1 in ((-40, hy0 - 6), (hy1 + 6, height + 40)):
        d.rounded_rectangle([left - 34, y0, right + 34, y1], radius=18, fill=(12, 11, 16, 255),
                            outline=(62, 59, 75, 255), width=2)

    # altavoces junto a la pantalla de arriba
    for cx in (248, 1032):
        for row in range(5):
            for col in range(5):
                x, y = cx + (col - 2) * 15, 170 + (row - 2) * 15
                d.ellipse([x - 3, y - 2, x + 3, y + 4], fill=(56, 53, 67, 255))
                d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(9, 8, 12, 255))

    def raised(shape, box, radius=0):
        shadow = [box[0] + 3, box[1] + 4, box[2] + 3, box[3] + 4]
        if shape == 'ellipse':
            d.ellipse(shadow, fill=(8, 7, 11, 255))
            d.ellipse(box, fill=(24, 23, 30, 255), outline=(74, 70, 88, 255), width=2)
        else:
            d.rounded_rectangle(shadow, radius=radius, fill=(8, 7, 11, 255))
            d.rounded_rectangle(box, radius=radius, fill=(24, 23, 30, 255), outline=(74, 70, 88, 255), width=2)

    # cruceta junto a la pantalla de abajo
    cx, cy, arm, half = 248, 540, 66, 21
    raised('rect', [cx - arm, cy - half, cx + arm, cy + half], 6)
    raised('rect', [cx - half, cy - arm, cx + half, cy + arm], 6)
    d.rectangle([cx - half + 2, cy - half + 2, cx + half - 2, cy + half - 2], fill=(24, 23, 30, 255))
    d.ellipse([cx - 11, cy - 11, cx + 11, cy + 11], fill=(17, 16, 22, 255))
    tri = (64, 61, 77, 255)
    d.polygon([(cx, cy - arm + 10), (cx - 9, cy - arm + 24), (cx + 9, cy - arm + 24)], fill=tri)
    d.polygon([(cx, cy + arm - 10), (cx - 9, cy + arm - 24), (cx + 9, cy + arm - 24)], fill=tri)
    d.polygon([(cx - arm + 10, cy), (cx - arm + 24, cy - 9), (cx - arm + 24, cy + 9)], fill=tri)
    d.polygon([(cx + arm - 10, cy), (cx + arm - 24, cy - 9), (cx + arm - 24, cy + 9)], fill=tri)
    d.text((cx, 664), 'NO PARTY', font=font(17), fill=(66, 62, 80, 255), anchor='mm')

    # botones A B X Y
    cx, cy, gap, radius = 1032, 540, 56, 25
    for label, ox, oy in (('X', 0, -gap), ('A', gap, 0), ('B', 0, gap), ('Y', -gap, 0)):
        x, y = cx + ox, cy + oy
        raised('ellipse', [x - radius, y - radius, x + radius, y + radius])
        d.text((x, y + 1), label, font=font(22), fill=(96, 92, 112, 255), anchor='mm')
    # SELECT y START
    for label, x in (('SELECT', 994), ('START', 1070)):
        raised('rect', [x - 22, 652, x + 22, 666], 7)
        d.text((x, 684), label, font=font(11), fill=(86, 82, 100, 255), anchor='mm')

    # la columna del juego, transparente (con un filo oscuro a cada lado)
    px = img.load()
    for x in range(left - 2, right + 2):
        for y in range(height):
            px[x, y] = (0, 0, 0, 0) if left <= x < right else (4, 4, 6, 255)

    dst = os.path.join(SHARED, *to_rel.split('/')) + '.png'
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    img.save(dst, optimize=True)
    copied.append(dst)


def main():
    if not os.path.isdir(SRC):
        raise SystemExit('No existe la carpeta del mod: ' + SRC)
    port_pause()
    if '--pause' in sys.argv:
        print("Mario's Madness: pausa, %d archivos" % len(set(copied)))
        return
    port_files(COMMON_FILES)
    for old, new in MENU_SOUNDS.items():
        copy(old, os.path.join(ROOT, 'assets', 'shared', *new.split('/')))
    port_fonts()
    songs = selected_songs()
    for stage, data in STAGES.items():
        if any(info['stage'] == stage for info in songs.values()):
            write_json(os.path.join(SHARED, 'stages', stage + '.json'), data)
    for song, info in songs.items():
        notes, events = port_chart(song, info)
        port_characters(info)
        port_files(info['files'])
        for rel in info.get('crop_atlases', []):
            sizes = crop_atlas(rel)
            if sizes and sizes[0] != sizes[1]:
                print('  recortado %s: %dx%d -> %dx%d' % ((rel.split('/')[-1],) + sizes[0] + sizes[1]))
        for rel, box in info.get('crop_images', {}).items():
            sizes = crop_image(rel, box)
            if sizes[0] != sizes[1]:
                print('  recortado %s: %dx%d -> %dx%d' % ((rel.split('/')[-1],) + sizes[0] + sizes[1]))
        for rel in info.get('repack_atlases', []):
            sizes = repack_atlas(rel)
            if sizes:
                print('  reempaquetado %s: %dx%d -> %dx%d' % ((rel.split('/')[-1],) + sizes[0] + sizes[1]))
        if 'gray_splash' in info:
            port_gray_splash(*info['gray_splash'])
        if 'color_splash' in info:
            port_gray_splash(*info['color_splash'], gray=False)
        if 'red_splash' in info:
            port_red_splash(*info['red_splash'])
        if 'ds_frame' in info:
            port_ds_frame(info['ds_frame'])
        port_audio(song)
        print('%s: %d notas, %d eventos' % (song, notes, events))
    port_week_and_lists()
    total = sum(os.path.getsize(path) for path in set(copied))
    print('Mario\'s Madness: %d archivos, %.1f MB' % (len(set(copied)), total / 1048576))


if __name__ == '__main__':
    main()
