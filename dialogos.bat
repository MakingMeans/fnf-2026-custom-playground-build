@echo off
REM La pagina para revisar los dialogos de todos los personajes: quien lo dice, cuando sale, y cambiarlo, borrarlo o anadir.
REM Guarda en los JSON de assets y en las builds, con una copia antes en partidas\copias_dialogos. Mas en docs\guides\tools.md.
REM   dialogos.bat --comprobar   dice si falta el contexto de alguna seccion

setlocal
title Dialogos
set "PY="
where py >nul 2>nul && set "PY=py -3"
if not defined PY where python >nul 2>nul && set "PY=python"
if not defined PY goto nopython
%PY% -c "import sys; sys.exit(sys.version_info < (3, 9))" >nul 2>nul
if errorlevel 1 goto nopython

%PY% -I "%~dp0tools\dialogos.py" %*
set "FIN=%errorlevel%"
if not "%FIN%"=="0" pause
exit /b %FIN%

:nopython
echo.
echo  Hace falta Python 3.9 o mas nuevo: https://www.python.org/downloads/
echo  Al instalarlo, marca "Add python.exe to PATH".
echo.
pause
exit /b 1
