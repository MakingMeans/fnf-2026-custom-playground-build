@echo off
REM La pagina para apuntar tus correcciones de canciones (tools\auditoria.py). Se guardan solas en docs\AUDITORIA_CANCIONES.json,
REM por tandas. Con  canciones.bat jugar  abre ademas la release. Mas en docs\guides\tools.md.

setlocal
title Correcciones de canciones
for %%I in ("%~dp0..\..") do set "ROOT=%%~fI\"
set "BIN=%ROOT%export\release\windows\bin"
if /I "%~1"=="jugar" if exist "%BIN%\FNF2026Playground.exe" start "" /D "%BIN%" "%BIN%\FNF2026Playground.exe"
set "PY="
where py >nul 2>nul && set "PY=py -3"
if not defined PY where python >nul 2>nul && set "PY=python"
if not defined PY goto nopython
%PY% -c "import sys; sys.exit(sys.version_info < (3, 9))" >nul 2>nul
if errorlevel 1 goto nopython

%PY% -I "%ROOT%tools\auditoria.py" %2
if errorlevel 1 pause
exit /b

:nopython
echo.
echo  Hace falta Python 3.9 o mas nuevo: https://www.python.org/downloads/
echo  Al instalarlo, marca "Add python.exe to PATH".
echo.
pause
exit /b 1
