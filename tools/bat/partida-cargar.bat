@echo off
REM Pone una partida guardada con partida-guardar.bat: partida-cargar.bat minombre (sin nombre, ensena las que hay y lo pregunta).
REM Antes guarda la de ahora en partidas\guardadas\antes_de_cargar.sol, por si te arrepientes.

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

set "NAME=%~1"
if not "%NAME%"=="" goto buscar
echo Partidas guardadas:
if exist "%FNF_COPIES_DIR%\*.sol" (
  for %%F in ("%FNF_COPIES_DIR%\*.sol") do echo   %%~nF    %%~tF
) else (
  echo   ninguna. Se hacen con herramientas.bat, opcion 5
  goto mal
)
set /p "NAME=Cual quieres poner: "
if "%NAME%"=="" (
  echo No se ha tocado nada.
  goto mal
)
:buscar
set "COPY=%FNF_COPIES_DIR%\%NAME%.sol"
if not exist "%COPY%" (
  echo No hay ninguna copia que se llame "%NAME%".
  goto mal
)
if /I "%NAME%"=="antes_de_cargar" goto poner
if exist "%SAVE%" copy /y "%SAVE%" "%FNF_COPIES_DIR%\antes_de_cargar.sol" >nul
if errorlevel 1 (
  echo *** No he podido guardar la de ahora: no se ha tocado nada ***
  goto mal
)
:poner
if not exist "%FNF_SAVE_DIR%" mkdir "%FNF_SAVE_DIR%"
copy /y "%COPY%" "%SAVE%" >nul
if errorlevel 1 (
  echo *** NO se ha podido cargar ***
  goto mal
)
echo Hecho: el juego se abrira con la partida "%NAME%".
if /I not "%NAME%"=="antes_de_cargar" echo La que tenias esta en "antes_de_cargar".
if not defined FNF_NO_PAUSE pause
exit /b 0

:mal
if not defined FNF_NO_PAUSE pause
exit /b 1
