@echo off
REM La pagina para revisar como esta organizado el mapa y el Star Road (tools\map_page.py). La rehace con los mundos de hoy y la abre.
REM Solo lee los mundos: no cambia nada. Mas en docs\guides\tools.md.

setlocal
title El mapa y el Star Road
for %%I in ("%~dp0..\..") do set "ROOT=%%~fI\"
set "PY="
where py >nul 2>nul && set "PY=py -3"
if not defined PY where python >nul 2>nul && set "PY=python"
if not defined PY goto page
%PY% -c "import PIL" >nul 2>nul
if errorlevel 1 goto page
%PY% "%ROOT%tools\map_page.py"

:page
start "" "%ROOT%docs\MAPA_DE_MUNDOS.html"
exit /b
