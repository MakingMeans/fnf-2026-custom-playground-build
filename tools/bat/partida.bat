@echo off
REM Edita la partida del overworld segun partidas\partida.txt (o el archivo que digas: partida.bat todo / partida.bat nada / partida.bat ruta.txt).
REM Lo que no este en las listas queda cerrado. SIN copia de seguridad: toca la partida real.
REM Usa lo ya compilado (debug si existe, si no release), como play.bat. El juego tiene que estar cerrado.

setlocal
for %%I in ("%~dp0..\..") do set "ROOT=%%~fI\"
set "DEBUG=%ROOT%export\debug\windows\bin"
set "RELEASE=%ROOT%export\release\windows\bin"
set "EXE=FNF2026Playground.exe"

set "SPEC=%~1"
if "%SPEC%"=="" set "SPEC=%ROOT%partidas\partida.txt"
if not exist "%SPEC%" if exist "%ROOT%partidas\%~1.txt" set "SPEC=%ROOT%partidas\%~1.txt"
if not exist "%SPEC%" (
  echo No encuentro el archivo "%SPEC%".
  pause
  exit /b 1
)

tasklist /FI "IMAGENAME eq %EXE%" 2>nul | find /I "%EXE%" >nul
if not errorlevel 1 (
  echo El juego esta abierto: cierralo y vuelve a ejecutar esto.
  pause
  exit /b 1
)

if exist "%DEBUG%\%EXE%" (
  set "BIN=%DEBUG%"
) else if exist "%RELEASE%\%EXE%" (
  set "BIN=%RELEASE%"
) else (
  echo No compiled build found.
  echo Compile it first from herramientas.bat.
  pause
  exit /b 1
)

if exist "%BIN%\partida_resultado.txt" del "%BIN%\partida_resultado.txt"
echo Aplicando %SPEC% ...
start "" /wait /D "%BIN%" "%BIN%\%EXE%" -setprogress "%SPEC%"
set "CODE=%ERRORLEVEL%"
echo.
if exist "%BIN%\partida_resultado.txt" (
  type "%BIN%\partida_resultado.txt"
) else (
  echo El juego no ha escrito el resultado: algo ha fallado.
  set "CODE=1"
)
echo.
if not "%CODE%"=="0" (
  echo *** NO se ha aplicado ***
) else (
  echo Hecho. Abre el juego con play.bat.
)
pause
exit /b %CODE%
