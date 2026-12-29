@echo off
REM Jugar los niveles de plataformas sueltos, con sonido y sin tocar tu partida (-practice). Abre el juego de debug mas nuevo: el normal o el de pruebas.
REM Sin nada, sale el menu. Directo: plataformas.bat chaos   (con "all" detras, con todos los bloques de colores puestos)
setlocal EnableExtensions EnableDelayedExpansion
title Plataformas
set "EXE=FNF2026Playground.exe"
set "BIN=%~dp0..\..\export\debug\windows\bin"
set "NEW=%~dp0..\..\export\pruebas\bin"
if exist "%NEW%\%EXE%" if not exist "%BIN%\%EXE%" set "BIN=%NEW%"
if exist "%NEW%\%EXE%" xcopy "%NEW%\%EXE%" "%BIN%\" /D /L /Y 2>nul | findstr /i /c:"%EXE%" >nul && set "BIN=%NEW%"
if not exist "%BIN%\%EXE%" (
  echo No hay ningun juego de debug compilado: compilalo antes con herramientas.bat, 1.
  pause
  exit /b 1
)
set "PICK=%~1"
set "ALL=%~2"
if not "%PICK%"=="" goto open

:menu
cls
echo.
echo  PLATAFORMAS                                      (no toca tu partida)
echo.
echo   INTERRUPTORES                       CASTILLOS
echo    1  W1  amarillo                     9  The Uprising
echo    2  W2  verde                       10  Cataclysm       (sin el negro no se puede)
echo    3  W4  rojo                        11  World of Chaos  (la pluma)
echo    4  W5  azul                        12  Hakurei II      (Raymond, al final)
echo    5  W8  naranja                     13  El final de Hakurei II, directo a Raymond
echo    6  W9  morado
echo    7  W10 marron                      14  MariSAD y la puerta con alas, y la carrera
echo    8  Lost World  negro               15  Directo a la carrera
echo.
echo   MARISAD
echo   20  Se presenta (The Uprising)     21  La pelea del interruptor negro
echo   24  Directo a la carrera de The Uprising (la 15 es la de Hakurei II)
echo.
echo   16  Editar los niveles o hacer uno nuevo
echo.
echo   LOS SUCESOS EN SU CASTILLO, desde el punto de control de antes
echo   22  El incendio de Cataclysm       23  El puente de World of Chaos
echo.
echo   PRUEBAS DE RAYMOND, sueltas (empiezan pegadas al suceso)
echo   17  El motor y las trampas          18  El incendio          19  El puente que se corta
echo.
echo   Con "all" detras, con los bloques de colores llenos: 10 all
echo.
echo   A y D o las flechas  moverse        Espacio  saltar (tambien contra una pared)
echo   Mayusculas  correr                  Arriba   entrar en la puerta y mirar      Retroceso  salir
echo.
set "PICK="
set "ALL="
set /p "LINE= Cual? (ENTER para salir) " || exit /b 0
for /f "tokens=1,2" %%a in ("!LINE!") do (
  set "PICK=%%a"
  set "ALL=%%b"
)
set "LINE="
if "%PICK%"=="" exit /b 0
set "MENU=1"

:open
set "LEVEL="
set "MORE="
set "N=0"
for %%c in (w1 w2 w4 w5 w8 w9 w10 wl uprising cataclysm chaos hakurei) do (
  set /a "N+=1"
  if /i "%PICK%"=="%%c" set "LEVEL=%%c"
  if "%PICK%"=="!N!" set "LEVEL=%%c"
)
if "%PICK%"=="13" (
  set "LEVEL=hakurei"
  set "MORE=-platform-at 160"
)
if "%PICK%"=="14" (
  set "LEVEL=hakurei"
  set "MORE=-platform-race scene"
)
if "%PICK%"=="15" (
  set "LEVEL=hakurei"
  set "MORE=-platform-race"
)
if "%PICK%"=="16" (
  start "Niveles de plataformas" cmd /c ""%~dp0niveles.bat""
  if defined MENU goto menu
  exit /b 0
)
if "%PICK%"=="17" set "LEVEL=test_engine"
if "%PICK%"=="18" set "LEVEL=test_fire"
if "%PICK%"=="19" set "LEVEL=test_bridge"
if "%PICK%"=="20" (
  set "LEVEL=uprising"
  set "MORE=-platform-at 194"
)
if "%PICK%"=="21" (
  set "LEVEL=wl"
  set "MORE=-platform-at 136"
)
if "%PICK%"=="22" (
  set "LEVEL=cataclysm"
  set "MORE=-platform-at 248 -platform-solid black"
)
if "%PICK%"=="24" (
  set "LEVEL=uprising"
  set "MORE=-platform-race"
)
if "%PICK%"=="23" (
  set "LEVEL=chaos"
  set "MORE=-platform-at 58"
)
if not defined LEVEL (
  echo No hay ningun nivel que se llame "%PICK%".
  pause
  if defined MENU goto menu
  exit /b 1
)
if /i "%ALL%"=="all" set "MORE=%MORE% -platform-solid all"
pushd "%BIN%"
if defined PLATAFORMAS_PRUEBA (
  echo %BIN% -practice -platform %LEVEL% %MORE%
) else (
  start "" "%EXE%" -practice -platform %LEVEL% %MORE%
)
popd
if defined MENU goto menu
exit /b 0
