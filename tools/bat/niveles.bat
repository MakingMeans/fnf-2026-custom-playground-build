@echo off
REM El editor de niveles de plataformas (tools\niveles.py): se cambian los doce del juego o se hacen nuevos, y Probar los abre en el juego sin tocar la partida.
REM Guarda en assets\shared\data\platform, con una copia antes en partidas\copias_niveles. Mas en docs\guides\tools.md.

setlocal
title Niveles de plataformas
for %%I in ("%~dp0..\..") do set "ROOT=%%~fI\"
set "PY="
where py >nul 2>nul && set "PY=py -3"
if not defined PY where python >nul 2>nul && set "PY=python"
if not defined PY goto nopython
%PY% -c "import sys; sys.exit(sys.version_info < (3, 9))" >nul 2>nul
if errorlevel 1 goto nopython

%PY% -I "%ROOT%tools\niveles.py" %*
if errorlevel 1 pause
exit /b

:nopython
echo.
echo  Hace falta Python 3.9 o mas nuevo: https://www.python.org/downloads/
echo  Al instalarlo, marca "Add python.exe to PATH".
echo.
pause
exit /b 1
