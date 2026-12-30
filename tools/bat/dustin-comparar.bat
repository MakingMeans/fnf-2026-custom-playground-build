@echo off
REM Friday Night Dustin': jugar cualquiera de sus diez canciones como estan ahora (a la velocidad de su mod) o como estaban antes del 28/12/2026, para compararlas.
REM No toca tu partida (-practice). Directo: dustin-comparar.bat broken-reality antes
setlocal EnableExtensions EnableDelayedExpansion
title Friday Night Dustin', ahora y antes
set "EXE=FNF2026Playground.exe"
set "BIN=%~dp0..\..\export\release\windows\bin"
if not exist "%BIN%\%EXE%" set "BIN=%~dp0..\..\export\debug\windows\bin"
if not exist "%BIN%\%EXE%" (
  echo No hay ningun juego compilado: compilalo antes con herramientas.bat.
  pause
  exit /b 1
)
set "SONG=%~1"
set "HOW=%~2"
if not "%SONG%"=="" goto open

:menu
cls
echo.
echo  FRIDAY NIGHT DUSTIN'                             (no toca tu partida)
echo.
echo    1  Perseverance          6  Broken Reality
echo    2  Kinemorto             7  You Are
echo    3  Cornered              8  Thermal Shock
echo    4  Heatwave              9  Bonetravaganza
echo    5  Avulsion             10  The Uprising
echo.
echo   Solo el numero: como estan ahora, a la velocidad de su mod.
echo   Con "a" detras: como estaban antes.  Por ejemplo:  6 a
echo.
set "PICK="
set "LINE="
set /p "LINE= Cual? (ENTER para salir) " || exit /b 0
set "HOW="
for /f "tokens=1,2" %%a in ("!LINE!") do (
  set "PICK=%%a"
  if /i "%%b"=="a" set "HOW=antes"
)
if "%PICK%"=="" exit /b 0
set "SONG="
set "I=0"
for %%s in (perseverance kinemorto cornered heatwave avulsion broken-reality you-are thermal-shock bonetravaganza the-uprising) do (
  set /a I+=1
  if "!I!"=="%PICK%" set "SONG=%%s"
)
if "%SONG%"=="" goto menu

:open
set "OLD="
if /i "%HOW%"=="antes" set "OLD=-dustinold"
start "" /D "%BIN%" "%BIN%\%EXE%" -song %SONG% -practice %OLD%
if not "%~1"=="" exit /b 0
goto menu
