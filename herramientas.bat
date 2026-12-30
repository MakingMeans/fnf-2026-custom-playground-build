@echo off
REM Lo que se usa de vez en cuando, en un menu. Los .bat de verdad estan en tools\bat\.
setlocal EnableExtensions
title Herramientas
set "HERE=%~dp0"
set "BAT=%~dp0tools\bat\"

:menu
cls
echo.
echo  HERRAMIENTAS
echo.
echo   Para jugar estan aparte: play.bat, partida-limpia.bat, partida-100.bat, eventos.bat y dialogos.bat
echo.
echo   COMPILAR
echo    1  Compilar y abrir el juego (debug)
echo    2  Compilar la de repartir (release)
echo.
echo   VER COSAS
echo    3  Escenas de Raymond, maldiciones, almas y su programa, una a una
echo    4  Abrir directamente una cancion, un mundo o el editor de mundos
echo   16  Friday Night Dustin': comparar sus canciones como estan ahora y como estaban antes
echo.
echo   TU AUDITORIA
echo   12  La pagina de tus correcciones de canciones, y abrir la release
echo.
echo   TU PARTIDA
echo    5  Guardar una copia con un nombre
echo    6  Volver a una copia guardada
echo    7  Partida a medida: los mundos e interruptores que diga partidas\partida.txt
echo.
echo   MAPAS
echo   15  Ver como esta organizado el mapa y el Star Road, y apuntar cambios
echo    8  Copiar al proyecto los mundos guardados en el editor
echo    9  Copiar a lo compilado los dibujos nuevos del mapa
echo   13  Editar los niveles de plataformas, o hacer uno nuevo
echo   14  Jugar los niveles de plataformas
echo.
echo   SI ALGO FALLA
echo   10  Comprobar e instalar lo que hace falta para compilar
echo   11  Borrar todo lo compilado y empezar limpio
echo.
set "PICK="
set /p "PICK= Cual? (ENTER para salir) "
if "%PICK%"=="" exit /b 0
if "%PICK%"=="1" call "%BAT%run.bat"
if "%PICK%"=="2" call "%BAT%build-release.bat"
if "%PICK%"=="3" call "%BAT%raymond-escenas.bat"
if "%PICK%"=="4" goto direct
if "%PICK%"=="5" call "%BAT%partida-guardar.bat"
if "%PICK%"=="6" call "%BAT%partida-cargar.bat"
if "%PICK%"=="7" goto custom
if "%PICK%"=="8" call "%BAT%sync-overworlds.bat"
if "%PICK%"=="9" call "%BAT%sync-overworld-art.bat"
if "%PICK%"=="10" call "%BAT%check-dependencies.bat"
if "%PICK%"=="11" call "%BAT%clean.bat"
if "%PICK%"=="13" start "Niveles de plataformas" cmd /c ""%BAT%niveles.bat""
if "%PICK%"=="14" call "%BAT%plataformas.bat"
if "%PICK%"=="15" call "%BAT%mapa.bat"
if "%PICK%"=="16" call "%BAT%dustin-comparar.bat"
if "%PICK%"=="12" start "Correcciones de canciones" cmd /c ""%BAT%canciones.bat" jugar"
color
title Herramientas
goto menu

:direct
echo.
echo   Escribe  song yararara   una cancion
echo            world world5    un mundo
echo            editor world5   el editor con ese mundo
set "A="
set "B="
set /p "LINE= "
for /f "tokens=1,2" %%a in ("%LINE%") do (
  set "A=%%a"
  set "B=%%b"
)
if /I "%A%"=="song" call "%HERE%play.bat" -song %B%
if /I "%A%"=="world" call "%HERE%play.bat" -overworld %B%
if /I "%A%"=="editor" call "%HERE%play.bat" -overworld-editor %B%
goto menu

:custom
start "" /wait notepad "%HERE%partidas\partida.txt"
call "%BAT%partida.bat"
goto menu
