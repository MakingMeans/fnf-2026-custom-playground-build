@echo off
REM Empieza el juego de cero: borra el mapa, las estrellas, la EXP, las cartas, los objetos, las llaves, lo de Gaster, el danmaku,
REM los records de las canciones, los logros, los codigos y la intro vista. Solo se quedan las opciones (y las teclas).
REM Antes guarda tu partida en partidas\guardadas\antes_de_empezar.sol (y, si ya habia una, con un numero).

setlocal
set "ROOT=%~dp0"
set "EXE=FNF2026Playground.exe"
if not defined FNF_SAVE_DIR set "FNF_SAVE_DIR=%APPDATA%\MakingMeans\FNF2026Playground"
if not defined FNF_COPIES_DIR set "FNF_COPIES_DIR=%ROOT%partidas\guardadas"
set "SAVE=%FNF_SAVE_DIR%\funkin.sol"

tasklist /FI "IMAGENAME eq %EXE%" 2>nul | "%SystemRoot%\System32\find.exe" /I "%EXE%" >nul
if not errorlevel 1 (
  echo El juego esta abierto: cierralo y vuelve a ejecutar esto.
  goto mal
)

set "BIN=%ROOT%export\debug\windows\bin"
if not exist "%BIN%\%EXE%" set "BIN=%ROOT%export\release\windows\bin"
if defined FNF_BIN set "BIN=%FNF_BIN%"
if not exist "%BIN%\%EXE%" (
  echo No hay ningun juego compilado. Ejecuta run.bat una vez.
  goto mal
)
echo Vas a empezar el mapa de cero. Se guarda antes una copia de tu partida.
if defined FNF_YES goto copia
set "YES="
set /p "YES=Escribe SI para seguir: "
if /I not "%YES%"=="SI" (
  echo No se ha tocado nada.
  goto mal
)
:copia
set "NAME=antes_de_empezar"
set /a N=1
:libre
if not exist "%FNF_COPIES_DIR%\%NAME%.sol" goto copiar
set /a N+=1
set "NAME=antes_de_empezar_%N%"
goto libre
:copiar
if not exist "%FNF_COPIES_DIR%" mkdir "%FNF_COPIES_DIR%"
if exist "%SAVE%" (
  copy /y "%SAVE%" "%FNF_COPIES_DIR%\%NAME%.sol" >nul
  if errorlevel 1 (
    echo *** No he podido guardar la copia: no se ha tocado nada ***
    goto mal
  )
  echo Copia hecha: partidas\guardadas\%NAME%.sol
)
if exist "%BIN%\partida_resultado.txt" del "%BIN%\partida_resultado.txt"
start "" /wait /D "%BIN%" "%BIN%\%EXE%" -newgame %FNF_GAME_ARGS%
set "CODE=%ERRORLEVEL%"
if not exist "%BIN%\partida_resultado.txt" set "CODE=1"
echo.
if exist "%BIN%\partida_resultado.txt" type "%BIN%\partida_resultado.txt"
echo.
if not "%CODE%"=="0" (
  echo *** NO se ha aplicado ***
  goto mal
)
echo Hecho. Abre el juego con play.bat.
echo Para volver a la de antes: partida-cargar.bat %NAME%
if not defined FNF_NO_PAUSE pause
exit /b 0

:mal
if not defined FNF_NO_PAUSE pause
exit /b 1
