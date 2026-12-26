@echo off
REM Guarda una copia de tu partida con el nombre que digas: partida-guardar.bat minombre (sin nombre, lo pregunta).
REM Las copias van a partidas\guardadas\ (no se suben al repo). Para volver a una: partida-cargar.bat minombre.

setlocal
for %%I in ("%~dp0..\..") do set "ROOT=%%~fI\"
set "EXE=FNF2026Playground.exe"
if not defined FNF_SAVE_DIR set "FNF_SAVE_DIR=%APPDATA%\MakingMeans\FNF2026Playground"
if not defined FNF_COPIES_DIR set "FNF_COPIES_DIR=%ROOT%partidas\guardadas"
set "SAVE=%FNF_SAVE_DIR%\funkin.sol"

tasklist /FI "IMAGENAME eq %EXE%" 2>nul | "%SystemRoot%\System32\find.exe" /I "%EXE%" >nul
if not errorlevel 1 (
  echo El juego esta abierto: cierralo y vuelve a ejecutar esto.
  goto mal
)

if not exist "%SAVE%" (
  echo No hay ninguna partida que guardar en "%FNF_SAVE_DIR%".
  goto mal
)
set "NAME=%~1"
if "%NAME%"=="" set /p "NAME=Nombre para la copia: "
if "%NAME%"=="" (
  echo Sin nombre no se guarda nada.
  goto mal
)
set "COPY=%FNF_COPIES_DIR%\%NAME%.sol"
if not exist "%FNF_COPIES_DIR%" mkdir "%FNF_COPIES_DIR%"
if not exist "%COPY%" goto copiar
echo Ya hay una copia que se llama "%NAME%".
set "YES="
set /p "YES=Escribe SI para cambiarla por la partida de ahora: "
if /I not "%YES%"=="SI" (
  echo No se ha tocado nada.
  goto mal
)
:copiar
copy /y "%SAVE%" "%COPY%" >nul
if errorlevel 1 (
  echo *** NO se ha podido guardar ***
  goto mal
)
echo Guardada: partidas\guardadas\%NAME%.sol
echo Para volver a ella: herramientas.bat, opcion 6, y escribe %NAME%
if not defined FNF_NO_PAUSE pause
exit /b 0

:mal
if not defined FNF_NO_PAUSE pause
exit /b 1
