@echo off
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
echo   1  EL PRINCIPIO
echo   2  CHARLAS DE CASTILLO ^(justo despues de ganarlo^)
echo   3  TIENDAS, KEY ITEMS Y DUELOS
echo   4  EVENTOS DEL MAPA
echo   5  PLATAFORMAS
echo   6  LAS SEIS ALMAS
echo   7  EL TASK KILLER
echo   8  EL FINAL
echo   9  ARCHIVOS Y CIERRES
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
for /l %%n in (1,1,9) do if "%PICK%"=="%%n" goto group%%n
goto open

:group1
cls
echo  EL PRINCIPIO
echo.
echo   inicio    Primera vez: aviso y Raymond
echo   apuesta   La apuesta (TR-BK)
echo   doble     Doble o nada (Killbind)
echo   susto     El susto
echo   oscuras   Hablando a oscuras
goto choose

:group2
cls
echo  CHARLAS DE CASTILLO ^(justo despues de ganarlo^)
echo.
echo   c1        Castillo de W1
echo   c2        Castillo de W2
echo   c3        Castillo de W3
echo   c4        Castillo de W4
echo   c5        Castillo de W5
echo   c6        Castillo de W6
echo   c7        Castillo de W7
echo   c8        Castillo de W8
echo   c9        Castillo de W9
echo   c10       Castillo de W10
echo   c11       Castillo de W11
echo   c12       Castillo de W12
echo   c13       Castillo de W13
echo   c14       Castillo de W14
goto choose

:group3
cls
echo  TIENDAS, KEY ITEMS Y DUELOS
echo.
echo   t1        Primera vez en la de Gaster (W3)
echo   t2        Primera vez en la de Infemme (W5)
echo   t3        Primera vez en la de Tetoling (W6)
echo   t4        Primera vez en la de Spongephanes (W8)
echo   r1        Gaster reconoce el Heart Locket
echo   r2        Infemme reconoce la Love Letter
echo   r3        Tetoling reconoce el Yin-Yang Orb
echo   r4        Spongephanes reconoce el peluche
echo   d2        El duelo de Infemme
echo   d3        El quiz de Tetoling
echo   d4        El duelo de Spongephanes
goto choose

:group4
cls
echo  EVENTOS DEL MAPA
echo.
echo   luz       La luz de casa (W1)
echo   mano      La mano de Infemme (W5)
echo   taladros  Los taladros de Tetoling (W6)
echo   ojos      Los ojos del bosque (W7)
echo   carton    El decorado de carton (W8)
echo   temblor   El temblor del pantano (W10)
echo   pasos     Los pasos en la nieve (W11)
echo   puente    La caida del puente (W12)
echo   buggy     Buggy: Star Gamble
echo   incendio  El incendio (W13)
echo   isla      El incendio, camino de Fate - Gotta Go (W13)
echo   teatro    El teatro de MariSAD: los 38 dibujos (W14)
echo   steam     Raymond cierra Steam (W14)
echo   suerte    Las estrellas de la suerte (Lost World)
goto choose

:group5
cls
echo  PLATAFORMAS
echo.
echo   boton     El interruptor amarillo (W1)
echo   uprising  The Uprising: Raymond presenta a MariSAD, y la carrera (W1X)
echo   negro     El interruptor negro: la pelea contra MariSAD (Lost World)
echo   muro      Cataclysm sin el negro (W2X)
echo   cataclysm Cataclysm con el negro (W2X)
echo   hakurei   Hakurei II, con Raymond y la carrera contra MariSAD al final (Lost World)
goto choose

:group6
cls
echo  LAS SEIS ALMAS
echo.
echo   nota      La nota de un alma
echo   soul      Hablar con un alma (SOUL)
echo   sexta     La ultima de las seis
goto choose

:group7
cls
echo  EL TASK KILLER
echo.
echo   k1        Gaster vende el Glitched Item
echo   k2        Los ocho candados
echo   k3        Raymond echa a Gaster
echo   k4        Gaster abre en W0
echo   k5        El segundo codigo
echo   fate      Fate y Gotta Go, con Raymond entre medias (W13)
goto choose

:group8
cls
echo  EL FINAL
echo.
echo   f1        Antes de Broken Reality
echo   maldito   Llegar maldito a Broken Reality: secreto
echo   f2        Sobrevivir a Raymond: final malo 1
echo   f3        Sobrevivir a Raymond, de verdad
echo   f4        Antes de Unbeatable
echo   f5        El codigo sin los key items: final malo 2
echo   f6        El codigo con los key items: su batalla
echo   f7        You Are
echo   f8        La ultima charla sin TASK KILLER: malo 3
echo   f9        La ultima charla: final bueno
echo   f10       Despues del final bueno
goto choose

:group9
cls
echo  ARCHIVOS Y CIERRES
echo.
echo   archivos  Tocar los archivos de los personajes
echo   salir     Salir del juego
echo   visita    Raymond viene a quejarse
goto choose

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
if /i "%PICK%"=="inicio" set "DO=Nada: sale el aviso del PC y luego ella."
if /i "%PICK%"=="apuesta" set "DO=Habla con ella y elige. Despues se juega TR-BK."
if /i "%PICK%"=="doble" set "DO=Acepta el doble o nada. Despues se juega Killbind."
if /i "%PICK%"=="susto" set "DO=Nada: se rie, el susto, y el juego se cierra y se abre solo."
if /i "%PICK%"=="oscuras" set "DO=Hablale. Al acabar empieza el juego normal."
if /i "%PICK%"=="c1" set "DO=La primera charla y su carta en la carpeta."
if /i "%PICK%"=="c2" set "DO=Hablale; despues sales al mapa."
if /i "%PICK%"=="c3" set "DO=Hablale; despues sales al mapa."
if /i "%PICK%"=="c4" set "DO=La primera maldicion."
if /i "%PICK%"=="c5" set "DO=Llena el escritorio de notas."
if /i "%PICK%"=="c6" set "DO=Hablale; despues sales al mapa."
if /i "%PICK%"=="c7" set "DO=El septimo: se queda con tu carta mas usada."
if /i "%PICK%"=="c8" set "DO=Hablale; despues sales al mapa."
if /i "%PICK%"=="c9" set "DO=Hablale; despues sales al mapa."
if /i "%PICK%"=="c10" set "DO=Hablale; despues sales al mapa."
if /i "%PICK%"=="c11" set "DO=Hablale; despues sales al mapa."
if /i "%PICK%"=="c12" set "DO=Hablale; despues sales al mapa."
if /i "%PICK%"=="c13" set "DO=Hablale; despues sales al mapa."
if /i "%PICK%"=="c14" set "DO=La ultima: cuenta su plan."
if /i "%PICK%"=="t1" set "DO=ENTER en la tienda."
if /i "%PICK%"=="t2" set "DO=Baja a la tienda: por el camino sale su mano."
if /i "%PICK%"=="t3" set "DO=Baja a la tienda: por el camino salen sus taladros."
if /i "%PICK%"=="t4" set "DO=ENTER en la tienda."
if /i "%PICK%"=="r1" set "DO=ENTER en la tienda."
if /i "%PICK%"=="r2" set "DO=ENTER en la tienda."
if /i "%PICK%"=="r3" set "DO=ENTER en la tienda."
if /i "%PICK%"=="r4" set "DO=ENTER en la tienda."
if /i "%PICK%"=="d2" set "DO=ENTER en la tienda: te reta."
if /i "%PICK%"=="d3" set "DO=ENTER en la tienda: te propone el quiz."
if /i "%PICK%"=="d4" set "DO=ENTER en la tienda: te reta."
if /i "%PICK%"=="luz" set "DO=Sube hasta W1 y, alli, sigue subiendo: habla Raymond."
if /i "%PICK%"=="mano" set "DO=Baja hacia la tienda."
if /i "%PICK%"=="taladros" set "DO=Baja hacia la tienda."
if /i "%PICK%"=="ojos" set "DO=Ve a la derecha, hacia Midnight."
if /i "%PICK%"=="carton" set "DO=Baja hacia Powerscaling."
if /i "%PICK%"=="temblor" set "DO=Baja hacia Abandoned."
if /i "%PICK%"=="pasos" set "DO=Ve a la izquierda, hacia Young Girl A."
if /i "%PICK%"=="puente" set "DO=Ve a la derecha, por el puente. En esta cambia tu fondo de pantalla. Despues, Buggy y Star Gamble."
if /i "%PICK%"=="buggy" set "DO=Nada: es la partida que se cerro a mitad de esa cancion."
if /i "%PICK%"=="incendio" set "DO=Ve a la izquierda, hacia Thermal Shock. Se queda ardiendo para siempre."
if /i "%PICK%"=="isla" set "DO=Ve a la derecha, hacia Fate - Gotta Go. Es el mismo: si ya ha saltado, no se repite."
if /i "%PICK%"=="teatro" set "DO=Ve a la derecha, hacia Mesmerizer."
if /i "%PICK%"=="steam" set "DO=Nada: sale al llegar."
if /i "%PICK%"=="suerte" set "DO=Sube, hacia el castillo."
if /i "%PICK%"=="boton" set "DO=ENTER en el interruptor."
if /i "%PICK%"=="uprising" set "DO=ENTER en el castillo. Raymond y MariSAD estan al final del nivel, detras de la ultima puerta con llave."
if /i "%PICK%"=="negro" set "DO=ENTER en el interruptor. Con los otros siete colores ya puestos. MariSAD esta al final."
if /i "%PICK%"=="muro" set "DO=ENTER en el castillo: no se puede pasar. ESC para salir."
if /i "%PICK%"=="cataclysm" set "DO=ENTER en el castillo. Pasado una vez, ya no vuelve a salir."
if /i "%PICK%"=="hakurei" set "DO=ENTER en el castillo."
if /i "%PICK%"=="nota" set "DO=Nada: te da la nota de Your Demise."
if /i "%PICK%"=="soul" set "DO=ENTER en Your Demise y elige SOUL. Si la ganas, contesta."
if /i "%PICK%"=="sexta" set "DO=ENTER en Your Demise y elige SOUL. Si la ganas, contestan todas."
if /i "%PICK%"=="k1" set "DO=ENTER en la tienda y BUY. Su descripcion da el primer codigo, que se escribe en CODES."
if /i "%PICK%"=="k2" set "DO=Abre la carpeta (opcion C): OfferingBox.exe trae los candados, y el .env se rellena alli."
if /i "%PICK%"=="k3" set "DO=ENTER en la tienda: los siete primeros ya estan puestos."
if /i "%PICK%"=="k4" set "DO=ENTER en su tienda nueva."
if /i "%PICK%"=="k5" set "DO=build_ritual.txt, en la carpeta (opcion C), explica el codigo. Se escribe en CODES, en el menu principal."
if /i "%PICK%"=="fate" set "DO=ENTER en el castillo. Al acabar Fate habla Raymond, y sigue Gotta Go."
if /i "%PICK%"=="f1" set "DO=ENTER en el castillo. Al ganarla, ella."
if /i "%PICK%"=="maldito" set "DO=ENTER en el castillo: ni te deja cantar."
if /i "%PICK%"=="f2" set "DO=La primera vez ella hace trampa."
if /i "%PICK%"=="f3" set "DO=Aguanta hasta el final. Abre el Lost World."
if /i "%PICK%"=="f4" set "DO=ENTER en el castillo. Al ganarla, el codigo."
if /i "%PICK%"=="f5" set "DO=Elige PASTE: pone el codigo de la nota."
if /i "%PICK%"=="f6" set "DO=Elige PASTE: pone el codigo de la nota. Despues, la batalla y You Are."
if /i "%PICK%"=="f7" set "DO=La primera vez te vacia la vida: final malo 2."
if /i "%PICK%"=="f8" set "DO=Hablale."
if /i "%PICK%"=="f9" set "DO=Hablale. Despues, Daisuki y los creditos."
if /i "%PICK%"=="f10" set "DO=Todo sigue como antes; RAYMOND espera en Unbeatable."
if /i "%PICK%"=="archivos" set "DO=Cierra, opcion C, mueve o borra uno, y opcion R."
if /i "%PICK%"=="salir" set "DO=En el menu principal, baja hasta EXIT y di que si."
if /i "%PICK%"=="visita" set "DO=Nada: cerraste a mitad de Weathergirl."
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
