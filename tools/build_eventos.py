"""La partida de los eventos (docs/specs/event-saves.md): escribe `assets/shared/data/save_events.json` y el menu `eventos.bat`.

    python tools/build_eventos.py

Cada evento es una partida preparada justo antes de el (o dentro, si antes habria que jugar una cancion entera). La lista esta aqui abajo. Copia el JSON a
las builds que haya, para no tener que compilar. backend/EventSave dice que hace cada campo.
"""
import json
import os
import shutil

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = 'assets/shared/data/save_events.json'


def upto(n):
    return ['world%d' % i for i in range(1, n + 1)]


ALL = upto(14) + ['world1x', 'world2x', 'world3x', 'worldl', 'worlds']
MID = upto(9) + ['world1x']
CASTLES = {1: 'castillo-final', 2: 'castillo-final', 3: 'castillo-final', 4: 'castillo-final', 5: 'castillo', 6: 'castillo', 7: 'castillo', 8: 'castillo-final',
           9: 'castillo-final', 10: 'castillo-final', 11: 'castillo-final', 12: 'castillo', 13: 'castillo-final', 14: 'castillo-14'}
SECRET = ['heart_locket', 'garfields_plush', 'yin_yang_orb', 'love_letter']
NO_KILLER = ['glitched_item', 'task_killer']

# (id, titulo del menu, que hacer, datos)
EVENTS = []


def group(title):
    EVENTS.append(title)


def event(id, title, do, **data):
    EVENTS.append((id, title, do, data))


group('EL PRINCIPIO')
event('inicio', 'Primera vez: aviso y Raymond', 'Nada: sale el aviso del PC y luego ella.', boot='title', fresh=True)
event('apuesta', 'La apuesta (TR-BK)', 'Habla con ella y elige. Despues se juega TR-BK.', boot='scene:bet', phase=3)
event('doble', 'Doble o nada (Killbind)', 'Acepta el doble o nada. Despues se juega Killbind.', boot='scene:won', phase=5)
event('susto', 'El susto', 'Nada: se rie, el susto, y el juego se cierra y se abre solo.', boot='scene:lost', phase=7)
event('oscuras', 'Hablando a oscuras', 'Hablale. Al acabar empieza el juego normal.', boot='scene:after', phase=8)

group('CHARLAS DE CASTILLO (justo despues de ganarlo)')
notes = {1: 'La primera charla y su carta en la carpeta.', 4: 'La primera maldicion.', 5: 'Llena el escritorio de notas.', 7: 'El septimo: se queda con tu carta mas usada.', 14: 'La ultima: cuenta su plan.'}
for n in range(1, 15):
    extra = {}
    if n == 12:
        extra = dict(set={'raymondFall': None, 'prankWallpaper': None})
    event('c%d' % n, 'Castillo de W%d' % n, notes.get(n, 'Hablale; despues sales al mapa.'), boot='castle', castle='world%d' % n, worlds=upto(n) + (['world1x'] if n >= 8 else []),
          at='world%d::%s' % (n, CASTLES[n]), **extra)

group('TIENDAS, KEY ITEMS Y DUELOS')
event('t1', 'Primera vez en la de Gaster (W3)', 'ENTER en la tienda.', worlds=upto(3), at='world3::tienda', shops=['gaster_w3'])
event('t2', 'Primera vez en la de Infemme (W5)', 'Baja a la tienda: por el camino sale su mano.', worlds=upto(5), at='world5::w5-7', shops=['gaster_w5'], event='w5')
event('t3', 'Primera vez en la de Tetoling (W6)', 'Baja a la tienda: por el camino salen sus taladros.', worlds=upto(6), at='world6::w6-4', shops=['gaster_w6'], event='w6')
event('t4', 'Primera vez en la de Spongephanes (W8)', 'ENTER en la tienda.', worlds=upto(8) + ['world1x'], at='world8::tienda', shops=['gaster_w8'])
event('r1', 'Gaster reconoce el Heart Locket', 'ENTER en la tienda.', worlds=ALL, at='world3::tienda', keepsakes=['gaster'], noKeys=NO_KILLER)
event('r2', 'Infemme reconoce la Love Letter', 'ENTER en la tienda.', worlds=ALL, at='world5::tienda', keepsakes=['femme'], noKeys=NO_KILLER)
event('r3', 'Tetoling reconoce el Yin-Yang Orb', 'ENTER en la tienda.', worlds=ALL, at='world6::tienda', keepsakes=['tetoling'], noKeys=NO_KILLER)
event('r4', "Spongephanes reconoce el peluche", 'ENTER en la tienda.', worlds=ALL, at='world8::tienda', keepsakes=['phanes'], noKeys=NO_KILLER)
event('d2', 'El duelo de Infemme', 'ENTER en la tienda: te reta.', worlds=upto(8), at='world5::tienda', duel='femme')
event('d3', 'El quiz de Tetoling', 'ENTER en la tienda: te propone el quiz.', worlds=ALL, at='world6::tienda', duel='tetoling')
event('d4', 'El duelo de Spongephanes', 'ENTER en la tienda: te reta.', worlds=upto(8) + ['world1x'], at='world8::tienda', duel='phanes')

group('EVENTOS DEL MAPA')
event('luz', 'La luz de casa (W1)', 'Sube hasta W1 y, alli, sigue subiendo: habla Raymond.', worlds=ALL, at='world3x::x3-3', event='w1')
event('mano', 'La mano de Infemme (W5)', 'Baja hacia la tienda.', worlds=upto(5), at='world5::w5-7', event='w5')
event('taladros', 'Los taladros de Tetoling (W6)', 'Baja hacia la tienda.', worlds=upto(6), at='world6::w6-4', event='w6')
event('ojos', 'Los ojos del bosque (W7)', 'Ve a la derecha, hacia Midnight.', worlds=upto(7), at='world7::w7-6', event='w7')
event('carton', 'El decorado de carton (W8)', 'Baja hacia Powerscaling.', worlds=upto(8) + ['world1x'], at='world8::w8-2', event='w8')
event('temblor', 'El temblor del pantano (W10)', 'Baja hacia Abandoned.', worlds=upto(10) + ['world1x'], at='world10::w10-3', event='w10')
event('pasos', 'Los pasos en la nieve (W11)', 'Ve a la izquierda, hacia Young Girl A.', worlds=upto(11) + ['world1x'], at='world11::w11-4', event='w11')
event('puente', 'La caida del puente (W12)', 'Ve a la derecha, por el puente. En esta cambia tu fondo de pantalla. Despues, Buggy y Star Gamble.', worlds=upto(12) + ['world1x', 'world2x'], at='world12::w12-5',
      set={'raymondFall': None, 'prankWallpaper': None})
event('buggy', 'Buggy: Star Gamble', 'Nada: es la partida que se cerro a mitad de esa cancion.', boot='title', worlds=upto(12) + ['world1x', 'world2x'], at='world12::w12-5', set={'raymondFall': 3})
event('incendio', 'El incendio (W13)', 'Ve a la izquierda, hacia Thermal Shock. Se queda ardiendo para siempre.', worlds=upto(13) + ['world1x', 'world2x'], at='world13::w13-4', event='ray')
event('isla', 'El incendio, camino de Fate - Gotta Go (W13)', 'Ve a la derecha, hacia Fate - Gotta Go. Es el mismo: si ya ha saltado, no se repite.', worlds=upto(12) + ['world1x', 'world2x', 'worlds'], at='world13::estrella', event='ray')
event('teatro', 'El teatro de MariSAD: los 38 dibujos (W14)', 'Ve a la derecha, hacia Mesmerizer.', worlds=ALL, at='world14::w14-6', event='w14-show')
event('steam', 'Raymond cierra Steam (W14)', 'Nada: sale al llegar.', worlds=ALL, at='world14::w14-1', set={'prankSteam': None})
event('suerte', 'Las estrellas de la suerte (Lost World)', 'Sube, hacia el castillo.', worlds=ALL, at='worldl::wl-4', event='lw')

group('PLATAFORMAS')
event('boton', 'El interruptor amarillo (W1)', 'ENTER en el interruptor.', worlds=['world1'], but=['world1::palacio'], at='world1::palacio')
event('uprising', 'The Uprising: Raymond presenta a MariSAD, y la carrera (W1X)', 'ENTER en el castillo. Raymond y MariSAD estan al final del nivel, detras de la ultima puerta con llave.', worlds=MID,
      but=['world1x::x1-4'], at='world1x::x1-4')
event('negro', 'El interruptor negro: la pelea contra MariSAD (Lost World)', 'ENTER en el interruptor. Con los otros siete colores ya puestos. MariSAD esta al final.', worlds=ALL, but=['worldl::palacio'], at='worldl::palacio')
event('muro', 'Cataclysm sin el negro (W2X)', 'ENTER en el castillo: no se puede pasar. ESC para salir.', worlds=ALL, but=['worldl::palacio', 'world2x::castillo'], at='world2x::castillo')
event('cataclysm', 'Cataclysm con el negro (W2X)', 'ENTER en el castillo. Pasado una vez, ya no vuelve a salir.', worlds=ALL, but=['world2x::castillo'], at='world2x::castillo')
event('hakurei', 'Hakurei II, con Raymond y la carrera contra MariSAD al final (Lost World)', 'ENTER en el castillo.', worlds=ALL, but=['worldl::castillo'], at='worldl::castillo')

group('LAS SEIS ALMAS')
event('nota', 'La nota de un alma', 'Nada: te da la nota de Your Demise.', worlds=upto(9) + ['world1x'], at='world4::w4-8', noNotes=['ALREADY TAKEN'])
event('soul', 'Hablar con un alma (SOUL)', 'ENTER en Your Demise y elige SOUL. Si la ganas, contesta.', worlds=ALL, at='world4::w4-8', equip='black', noKeys=NO_KILLER)
event('sexta', 'La ultima de las seis', 'ENTER en Your Demise y elige SOUL. Si la ganas, contestan todas.', worlds=ALL, at='world4::w4-8', equip='black', noKeys=NO_KILLER,
      heard=['patience', 'integrity', 'perseverance', 'bravery', 'justice'])

group('EL TASK KILLER')
event('k1', 'Gaster vende el Glitched Item', 'ENTER en la tienda y BUY. Su descripcion da el primer codigo, que se escribe en CODES.', worlds=ALL, at='world3::tienda', noKeys=NO_KILLER)
event('k2', 'Los ocho candados', 'Abre la carpeta (opcion C): OfferingBox.exe trae los candados, y el .env se rellena alli.', worlds=ALL, at='world3::w3-5', lock='found', noKeys=['task_killer'])
event('k3', 'Raymond echa a Gaster', 'ENTER en la tienda: los siete primeros ya estan puestos.', worlds=ALL, at='world3::tienda', lock='seven', noKeys=['task_killer'])
event('k4', 'Gaster abre en W0', 'ENTER en su tienda nueva.', worlds=ALL, at='world0::tienda', lock='cut', noKeys=['task_killer'])
event('k5', 'El segundo codigo', 'build_ritual.txt, en la carpeta (opcion C), explica el codigo. Se escribe en CODES, en el menu principal.', worlds=ALL, at='world0::tienda', lock='eight', noKeys=['task_killer'])

event('fate', 'Fate y Gotta Go, con Raymond entre medias (W13)', 'ENTER en el castillo. Al acabar Fate habla Raymond, y sigue Gotta Go.', worlds=ALL, but=['world13::castillo-isla'], at='world13::castillo-isla')

group('EL FINAL')
LATE = [w for w in ALL if w != 'worldl']
event('f1', 'Antes de Broken Reality', 'ENTER en el castillo. Al ganarla, ella.', worlds=LATE, but=['world13::castillo-bowser', 'world14::castillo-final'], at='world13::castillo-bowser', noKeys=NO_KILLER)
event('maldito', 'Llegar maldito a Broken Reality: secreto', 'ENTER en el castillo: ni te deja cantar.', worlds=LATE, but=['world13::castillo-bowser', 'world14::castillo-final'],
      at='world13::castillo-bowser', noKeys=NO_KILLER, set={'curses': ['sick']})
event('f2', 'Sobrevivir a Raymond: final malo 1', 'La primera vez ella hace trampa.', boot='finale:survive', worlds=LATE, but=['world13::castillo-bowser', 'world14::castillo-final'],
      at='world13::castillo-bowser', noKeys=NO_KILLER)
event('f3', 'Sobrevivir a Raymond, de verdad', 'Aguanta hasta el final. Abre el Lost World.', boot='finale:survive', worlds=LATE, but=['world13::castillo-bowser', 'world14::castillo-final'],
      at='world13::castillo-bowser', bad='1', noKeys=NO_KILLER)
event('f4', 'Antes de Unbeatable', 'ENTER en el castillo. Al ganarla, el codigo.', worlds=ALL, but=['world14::castillo-final'], at='world14::castillo-final', bad='1', noKeys=NO_KILLER)
event('f5', 'El codigo sin los key items: final malo 2', 'Elige PASTE: pone el codigo de la nota.', boot='finale:code', worlds=ALL, at='world14::castillo-final', bad='1',
      noKeys=NO_KILLER + SECRET)
event('f6', 'El codigo con los key items: su batalla', 'Elige PASTE: pone el codigo de la nota. Despues, la batalla y You Are.', boot='finale:code', worlds=ALL, at='world14::castillo-final', bad='1',
      noKeys=NO_KILLER)
event('f7', 'You Are', 'La primera vez te vacia la vida: final malo 2.', boot='finale:song', worlds=ALL, at='world14::castillo-final', bad='1', noKeys=NO_KILLER)
event('f8', 'La ultima charla sin TASK KILLER: malo 3', 'Hablale.', boot='finale:talk', worlds=ALL, at='world14::castillo-final', bad='12', noKeys=NO_KILLER)
event('f9', 'La ultima charla: final bueno', 'Hablale. Despues, Daisuki y los creditos.', boot='finale:talk', worlds=ALL, at='world14::castillo-final', bad='123',
      noKeys=['glitched_item'], keys=['task_killer'])
event('f10', 'Despues del final bueno', 'Todo sigue como antes; RAYMOND espera en Unbeatable.', worlds=ALL, at='world14::castillo-final', bad='123', noKeys=['glitched_item'], keys=['task_killer'],
      set={'raymondGood': True, 'raymondYouAre': True})

group('ARCHIVOS Y CIERRES')
event('archivos', 'Tocar los archivos de los personajes', 'Cierra, opcion C, mueve o borra uno, y opcion R.', worlds=MID, at='world9::w9-1')
event('salir', 'Salir del juego', 'En el menu principal, baja hasta EXIT y di que si.', boot='title', worlds=MID, at='world9::w9-1')
event('visita', 'Raymond viene a quejarse', 'Nada: cerraste a mitad de Weathergirl.', boot='title', worlds=MID, at='world9::w9-1', set={'leftAt': 'song|Weathergirl', 'openNow': False})


def write(path, text, encoding, newline):
    with open(os.path.join(REPO, path), 'w', encoding=encoding, newline=newline) as f:
        f.write(text)


def main():
    events = [e for e in EVENTS if isinstance(e, tuple)]
    assert len({e[0] for e in events}) == len(events)
    rows = [json.dumps(dict(id=e[0], **e[3]), ensure_ascii=False) for e in events]
    write(OUT, '{"events": [\n\t' + ',\n\t'.join(rows) + '\n]}\n', 'utf-8', '\n')
    for build in ('debug', 'release'):
        folder = os.path.join(REPO, 'export', build, 'windows/bin', os.path.dirname(OUT))
        if os.path.isdir(folder):
            shutil.copy(os.path.join(REPO, OUT), folder)

    menu, groups, picks, number = [], [], [], 0
    for e in EVENTS:
        if isinstance(e, str):
            number += 1
            title = e.replace('(', '^(').replace(')', '^)')
            menu.append('echo   %d  %s' % (number, title))
            groups += ([] if number == 1 else ['goto choose']) + ['', ':group%d' % number, 'cls', 'echo  %s' % title, 'echo.']
            continue
        groups.append('echo   %-9s %s' % (e[0], e[1]))
        picks.append('if /i "%%PICK%%"=="%s" set "DO=%s"' % (e[0], e[2]))
    groups.append('goto choose')
    text = TEMPLATE.replace('@MENU@', '\n'.join(menu)).replace('@GROUPS@', '\n'.join(groups)).replace('@PICKS@', '\n'.join(picks)).replace('@LAST@', str(number))
    text.encode('ascii')
    write('eventos.bat', text, 'ascii', '\r\n')
    print(len(events), 'eventos')


TEMPLATE = r'''@echo off
REM Abre el juego en una partida preparada justo antes de cada evento de la historia. Tu partida NO se toca: se juega en otra
REM (funkin_eventos.sol), con tus opciones y tus records. Suelta: eventos.bat puente. Lo escribe tools\build_eventos.py.
setlocal EnableExtensions
set "ROOT=%~dp0"
set "EXE=FNF2026Playground.exe"
set "BIN=%ROOT%export\debug\windows\bin"
if not exist "%BIN%\%EXE%" set "BIN=%ROOT%export\release\windows\bin"
set "NEW=%ROOT%export\pruebas\bin"
if exist "%NEW%\%EXE%" xcopy "%NEW%\%EXE%" "%BIN%\" /D /L /Y 2>nul | findstr /i /c:"%EXE%" >nul && set "BIN=%NEW%"
if not exist "%BIN%\%EXE%" (
  echo No hay ningun juego compilado. Compilalo antes con herramientas.bat.
  pause
  exit /b 1
)
set "REAL="
set "DIRECT="
set "PICK=%~1"
if not "%PICK%"=="" (
  set "DIRECT=1"
  set "REAL=%~2"
  goto open
)

:menu
cls
echo  EVENTOS: cada uno abre una partida aparte justo antes. La tuya no se toca.
echo.
@MENU@
echo.
echo  R  seguir la partida de eventos como la dejaste, o ver que pasa al volver a abrir el juego
echo  C  abrir la carpeta donde Raymond deja sus cosas en estas partidas
if defined REAL (
  echo  T  travesuras DE VERDAD: SI. Llena tu escritorio, cambia tu fondo y cierra tu Steam. Se deshace con U.
) else (
  echo  T  travesuras de verdad: NO. Las notas del escritorio van a la carpeta de la opcion C
)
echo  U  deshacer las travesuras
echo.
set "PICK="
set /p "PICK= Que grupo? (o el nombre de un evento; ENTER para salir) "
if "%PICK%"=="" exit /b 0
for /l %%n in (1,1,@LAST@) do if "%PICK%"=="%%n" goto group%%n
goto open
@GROUPS@

:choose
echo.
set "PICK="
set /p "PICK= Cual? (ENTER para volver) "
if "%PICK%"=="" goto menu

:open
set "STUFF=%BIN%\eventos\Documents\VERY_IMPORTANT_STUFF"
if /i "%PICK%"=="T" (
  if defined REAL ( set "REAL=" ) else ( set "REAL=-de-verdad" )
  goto back
)
if /i "%PICK%"=="C" (
  if exist "%BIN%\eventos" ( start "" explorer "%BIN%\eventos" ) else ( echo Aun no hay: abre antes un evento. & pause )
  goto back
)
if /i "%PICK%"=="U" (
  if exist "%STUFF%\UNDO_EVERYTHING.bat" ( call "%STUFF%\UNDO_EVERYTHING.bat" ) else ( echo No hay nada que deshacer. & pause )
  goto back
)
"%SystemRoot%\System32\tasklist.exe" /FI "IMAGENAME eq %EXE%" 2>nul | "%SystemRoot%\System32\find.exe" /I "%EXE%" >nul
if not errorlevel 1 (
  echo El juego esta abierto: cierralo antes.
  if defined DIRECT exit /b 1
  pause
  goto menu
)
set "DO="
if /i "%PICK%"=="R" (
  set "PICK=seguir"
  set "DO=La partida de eventos, como la dejaste."
)
@PICKS@
if not defined DO (
  echo Ese no esta: "%PICK%".
  if defined DIRECT exit /b 1
  pause
  goto menu
)
echo.
echo  QUE HACER: %DO%
REM /D: el juego busca assets\ en la carpeta desde la que se abre
start "" /D "%BIN%" "%BIN%\%EXE%" -evento %PICK% %REAL%
if defined DIRECT exit /b 0
echo  Cuando acabes, vuelve aqui.
pause
goto menu

:back
if defined DIRECT exit /b 0
goto menu
'''

if __name__ == '__main__':
    main()
