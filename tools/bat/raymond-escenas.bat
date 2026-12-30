@echo off
REM Todas las escenas de Raymond, una a una y con sonido. No toca la partida: trabaja sobre una copia en memoria, no abre el navegador
REM y los archivos que deja ella van a raymond_test\, junto al exe. Hace falta la compilacion de debug (herramientas.bat, opcion 1).
REM Sin nada, sale el menu. Con una opcion la abre directamente: raymond-escenas.bat c4   (lo de detras se le pasa al juego tal cual)

setlocal EnableDelayedExpansion
set "BIN=%~dp0..\..\export\debug\windows\bin"
set "EXE=FNF2026Playground.exe"
REM si la compilacion de pruebas es mas nueva, esa
set "NEW=%~dp0..\..\export\pruebas\bin"
if exist "%NEW%\%EXE%" xcopy "%NEW%\%EXE%" "%BIN%\" /D /L /Y 2>nul | findstr /i /c:"%EXE%" >nul && set "BIN=%NEW%"
if not exist "%BIN%\%EXE%" (
  echo No esta la compilacion de debug: compilala antes con herramientas.bat.
  pause
  exit /b 1
)

set "SECRET=heart_locket,garfields_plush,yin_yang_orb,love_letter"
set "PICK=%~1"
set "MORE="
set "DIRECT="
if "%PICK%"=="" goto menu
set "DIRECT=1"
shift
:more
if "%~1"=="" goto open
set "MORE=%MORE% %1"
shift
goto more

:menu
cls
echo.
echo  RAYMOND                                          (no toca tu partida)
echo.
echo  PRIMERA SESION
echo   1  Empieza: la voz a oscuras y tu nombre      9  Doble o nada: el pergamino
echo   2  Sabe como se llama tu PC                  10  Killbind
echo   3  La tienda y la key card                   11  El final de Killbind
echo   4  Le das la key card (ya escrita)           12  Has perdido
echo   5  Se rie de ti                              13  El susto
echo   6  La apuesta                                14  Lo que dice despues
echo   7  TR-BK                                     15  Vuelves tras cerrar el juego
echo   8  Ganas TR-BK                               16  Una visita suya al abrir el juego
echo.
echo  CASTILLOS   c1 a c14: su charla al ganar cada mundo
echo              (desde c4 deja una maldicion; en c7, el susto y tu carta)
echo.
echo  MALDICIONES
echo   m1  Blind    m2  Robbed   m3  Sick       m4  Hasty    m5  Beggar
echo   m6  Injured  m7  Indebted  m8  Wicked    m9  Deaf      (la charla en que cae)
echo   j1 a j9  jugar una cancion con esa maldicion
echo   inv  el inventario con tres encima       pre  el menu de antes de la cancion
echo   rezar  la tienda, para quitarlas
echo.
echo  EL FINAL
echo   f1  Sobrevive (con estrellas)     f5  La ultima batalla     f9   Final malo 2
echo   f2  Sobrevive (sin ellas)         f6  You Are               f10  Final malo 3
echo   f3  Has sobrevivido               f7  La ultima charla      f11  Final bueno
echo   f4  El codigo (ya escrito)        f8  Final malo 1          f12  Daisuki
echo   f13 La charla de la caida del puente      f14 La caida, en el mapa (andar a la derecha desde Godspeed)
echo   f15 Despues del final bueno: RAYMOND espera en el nodo de Unbeatable (arriba, para pasar de NORMAL a RAYMOND)
echo   f16 Buggy: Star Gamble con 250 estrellas  f17 El incendio de W13 (BF anda solo)
echo   f18 Broken Reality con una maldicion      f19 Final secreto de Buggy    f20 Final secreto maldito
echo   f21 Final bueno, con las seis almas        f22 Lo de despues de Daisuki (el lazo)
echo   f26 Lo ultimo del final bueno (MariSAD y Buggy)        f27, f28, f29 Finales malos 1, 2 y 3 con trampa
echo   f23 El incendio de W13 llegando por la estrella (BF anda solo)
echo   f24 Entre Fate y Gotta Go (juega el bot)   f25 Los idiomas (Options, Language: elige otro)
echo   s1  El teatro de MariSAD (W14)   s2  La segunda vez   s3  El ultimo acto   s4  Sin estrellas   s5  Ganar   s6  Desde el mapa
echo   t1 a t3  sus trampas: la primera vez, aunque lo tengas todo, sale ese final malo
echo   v1 a v3  y la vuelta desde el nodo, cuando ya no puede
echo.
echo  PLATAFORMAS   w1 w2 w4 w5 w8 w9 w10 wl  los interruptores
echo                uprising  cataclysm  chaos  hakurei  los castillos       camino  Raymond, al final de hakurei
echo                (con los colores puestos: pon "all" detras, por ejemplo cataclysm all)
echo.
echo  LAS ALMAS     14 (Hablando tras el susto) las ensena     n1 a n6  la nota de cada una
echo   notas  las seis en el inventario (KEY ITEMS, Soul Notes, READ)
echo   soul   el menu de Weathergirl con la JOKER puesta (arriba, para pasar de NORMAL a SOUL)
echo   seis   la ultima charla cuando han contestado las seis
echo.
echo  SU PROGRAMA Y EL PC (nada de esto toca tu PC: escribe en raymond_test)
echo   aviso  el del principio        i1  Iron Blue ya es suyo      i2  la tienda de W3, vacia
echo   i3  Gaster abre en W0          i4  su tienda de W0
echo   pc1 las cartas del escritorio  pc2 Steam cerrado             pc3 con un juego de Steam abierto
echo   p0  has borrado a Raymond      p1 a p10  dos personajes en la misma carpeta
echo.
echo  LO QUE HACES POR TU CUENTA
echo   Cerrar el juego a mitad de...  x1  se apago de golpe         x2  la maldicion que venia
echo   x3  el septimo castillo        x4  su final                  x5  una cancion
echo   x6  un danmaku                 x7  la tienda de Infemme      x8  el duelo de Spongephanes
echo   x9  empezar otra partida con su carpeta todavia ahi
echo   Tocar los archivos...          d1  escribir en el suyo       d2  borrarle una parte
echo   d3  hacer una copia de ella    d4  dejarle algo              d5  tirar sus cartas
echo   d6  usar UNDO_EVERYTHING       d7  volver a abrir Steam      d8  tirar su programa
echo   d9  recoger el escritorio      d10 quitar su fondo           d11 borrar la carpeta entera
echo   d12 borrar a todos menos a ella                              d13 borrarla otra vez
echo.
set "PICK="
set /p "PICK= Cual? (ENTER para salir) "
if "%PICK%"=="" exit /b 0
set "MORE="

:open
set "ARGS="
if /i "%PICK%"=="1" set "ARGS=-raymond start"
if /i "%PICK%"=="2" set "ARGS=-raymond pc"
if /i "%PICK%"=="3" set "ARGS=-raymond shop"
if /i "%PICK%"=="4" set "ARGS=-raymond card -raymond-type KEY"
if /i "%PICK%"=="5" set "ARGS=-raymond laugh"
if /i "%PICK%"=="6" set "ARGS=-raymond bet"
if /i "%PICK%"=="7" set "ARGS=-raymond leave -raymond-phase 3"
if /i "%PICK%"=="8" set "ARGS=-raymond won"
if /i "%PICK%"=="9" set "ARGS=-raymond scroll"
if /i "%PICK%"=="10" set "ARGS=-raymond leave -raymond-phase 5"
if /i "%PICK%"=="11" set "ARGS=-raymond end"
if /i "%PICK%"=="12" set "ARGS=-raymond lost"
if /i "%PICK%"=="13" set "ARGS=-raymond scare"
if /i "%PICK%"=="14" set "ARGS=-raymond after"
if /i "%PICK%"=="15" set "ARGS=-raymond closed -raymond-phase 2"
if /i "%PICK%"=="16" set "ARGS=-raymond visit"

REM en las charlas de los castillos, tantas ya habladas como mundos por detras
for /l %%w in (1,1,14) do if /i "%PICK%"=="c%%w" (
  set /a "TALKS=%%w-1"
  set "ARGS=-raymond castle -raymond-world world%%w -raymond-chats !TALKS!"
)

set "N=0"
for %%c in (blind robbed sick hasty beggar injured indebted wicked deaf) do (
  set /a "N+=1"
  if /i "%PICK%"=="m!N!" set "ARGS=-raymond castle -raymond-world world5 -raymond-chats 4 -cast %%c"
  if /i "%PICK%"=="j!N!" set "ARGS=-practice -song overhead -curse %%c"
)
REM la de la carta solo cae en el septimo encuentro o despues, y en la cancion no se nota: se ve en el inventario
if /i "%PICK%"=="m2" set "ARGS=-raymond castle -raymond-world world8 -raymond-chats 7 -cast robbed -equip red -cards all"
if /i "%PICK%"=="j2" set "ARGS=-practice -overworld world1 -inventory curse:1 -cards all -equip red -cursed robbed"
if /i "%PICK%"=="inv" set "ARGS=-practice -overworld world1 -inventory curse:1 -cards all -equip red -cursed robbed,sick,wicked"
if /i "%PICK%"=="pre" set "ARGS=-practice -overworld world1 -presong -cards all -equip red -cursed robbed,sick,wicked"
if /i "%PICK%"=="rezar" set "ARGS=-practice -gaster-shop gaster_w3 -shop-pray 0 -xp 2000 -cards all -equip red -cursed robbed,sick,wicked"

if /i "%PICK%"=="f1" set "ARGS=-raymond survive -raymond-phase 9 -power 200 -raymond-seen 1"
if /i "%PICK%"=="f2" set "ARGS=-raymond survive -raymond-phase 9 -power 0"
if /i "%PICK%"=="f3" set "ARGS=-raymond survived"
if /i "%PICK%"=="f4" set "ARGS=-raymond code -raymond-type KEY -power 400 -keys shutdown_note,%SECRET% -shop-keepsake -raymond-seen 12"
if /i "%PICK%"=="f5" set "ARGS=-raymond battle -power 400"
if /i "%PICK%"=="f6" set "ARGS=-raymond song"
if /i "%PICK%"=="f7" set "ARGS=-raymond talk -keys %SECRET%,task_killer -shop-keepsake -raymond-seen 123"
if /i "%PICK%"=="f8" set "ARGS=-raymond ending1"
if /i "%PICK%"=="f9" set "ARGS=-raymond ending2"
if /i "%PICK%"=="f10" set "ARGS=-raymond ending3"
if /i "%PICK%"=="f11" set "ARGS=-raymond good"
if /i "%PICK%"=="f12" set "ARGS=-raymond daisuki"
if /i "%PICK%"=="f21" set "ARGS=-raymond good -souls-heard all"
if /i "%PICK%"=="f22" set "ARGS=-raymond bow"
if /i "%PICK%"=="f26" set "ARGS=-raymond friends"
if /i "%PICK%"=="f27" set "ARGS=-raymond ending1 -raymond-trick"
if /i "%PICK%"=="f28" set "ARGS=-raymond ending2 -raymond-trick"
if /i "%PICK%"=="f29" set "ARGS=-raymond ending3 -raymond-trick"
if /i "%PICK%"=="f13" set "ARGS=-raymond fall"
if /i "%PICK%"=="f14" set "ARGS=-overworld world12 -node w12-5 -bridge-fall"
if /i "%PICK%"=="f15" set "ARGS=-practice -overworld world14 -stars world14::castillo-14,world14::castillo-final -node castillo-final -raymond-good -raymond-seen 123 -keys %SECRET%,shutdown_note,task_killer -shop-keepsake -power 420"
if /i "%PICK%"=="f16" set "ARGS=-practice -star-gamble 250"
if /i "%PICK%"=="f17" set "ARGS=-practice -overworld world13 -node w13-4 -event ray"
if /i "%PICK%"=="f18" set "ARGS=-practice -overworld world13 -node castillo-bowser -cursed sick"
if /i "%PICK%"=="f19" set "ARGS=-raymond ending4"
if /i "%PICK%"=="f20" set "ARGS=-raymond ending5"
if /i "%PICK%"=="f23" set "ARGS=-practice -overworld world13 -event ray -event-isle"
if /i "%PICK%"=="f24" set "ARGS=-practice -song fate -level worlds::ws-5 -at 262 -botplay"
if /i "%PICK%"=="f25" set "ARGS=-practice -options -raymond-phase 9"
for %%c in (w1 w2 w4 w5 w8 w9 w10 wl uprising cataclysm chaos hakurei) do (
  if /i "%PICK%"=="%%c" set "ARGS=-practice -platform %%c"
  if /i "%PICK%"=="%%c all" set "ARGS=-practice -platform %%c -platform-solid all"
)
if /i "%PICK%"=="camino" set "ARGS=-practice -platform hakurei -platform-at 160"
if /i "%PICK%"=="s1" set "ARGS=-raymond show"
if /i "%PICK%"=="s2" set "ARGS=-raymond show -show-tries 1"
if /i "%PICK%"=="s3" set "ARGS=-raymond show -show-from 30"
if /i "%PICK%"=="s4" set "ARGS=-raymond show -show-from 1 -show-stars 40"
if /i "%PICK%"=="s5" set "ARGS=-raymond show -show-win"
if /i "%PICK%"=="s6" set "ARGS=-practice -overworld world14 -event w14-show -show-tries 0"
if /i "%PICK%"=="t1" set "ARGS=-raymond survive -raymond-phase 9 -power 200"
if /i "%PICK%"=="t2" set "ARGS=-raymond code -raymond-type KEY -power 400 -keys shutdown_note,%SECRET% -shop-keepsake -raymond-seen 1"
if /i "%PICK%"=="t3" set "ARGS=-raymond talk -power 400 -keys %SECRET%,task_killer -shop-keepsake -raymond-seen 12"
if /i "%PICK%"=="v1" set "ARGS=-raymond survive -raymond-phase 9 -power 200 -raymond-seen 1 -raymond-back"
if /i "%PICK%"=="v2" set "ARGS=-raymond code -raymond-type KEY -power 400 -keys shutdown_note,%SECRET% -shop-keepsake -raymond-seen 12 -raymond-back"
if /i "%PICK%"=="v3" set "ARGS=-raymond talk -power 400 -keys %SECRET%,task_killer -shop-keepsake -raymond-seen 123 -raymond-back"
set "N=0"
for %%c in ("TEAL TWINTAILS" "ALREADY TAKEN" "NOT A ROBOT" "BLUE SCREEN" "NUMBER ONE" "PIPIPI CRIES") do (
  set /a "N+=1"
  if /i "%PICK%"=="n!N!" set "ARGS=-practice -overworld world2 -soulnote %%c"
)
if /i "%PICK%"=="notas" set ARGS=-practice -overworld world2 -inventory key:0 -notes "TEAL TWINTAILS,ALREADY TAKEN,NOT A ROBOT,BLUE SCREEN,NUMBER ONE,PIPIPI CRIES"

if /i "%PICK%"=="soul" set ARGS=-practice -overworld world4 -node w4-8 -stars world4::w4-8 -notes "ALREADY TAKEN" -cards black -equip black -presong
if /i "%PICK%"=="seis" set "ARGS=-raymond talk -power 400 -keys %SECRET%,task_killer -shop-keepsake -raymond-seen 123 -souls-heard all"
if /i "%PICK%"=="aviso" set "ARGS=-practice -title -notice"
if /i "%PICK%"=="i1" set "ARGS=-raymond iron_blue"
if /i "%PICK%"=="i2" set "ARGS=-practice -raymond-phase 9 -gaster-shop gaster_w3 -tk-step 1"
if /i "%PICK%"=="i3" set "ARGS=-practice -raymond-phase 9 -overworld world0 -tk-step 1"
if /i "%PICK%"=="i4" set "ARGS=-practice -raymond-phase 9 -gaster-shop gaster_w0 -tk-step 2 -keys shutdown_note,glitched_item -xp 2000"
if /i "%PICK%"=="pc1" set "ARGS=-raymond castle -raymond-world world5 -raymond-chats 4 -pranks"
if /i "%PICK%"=="pc2" set "ARGS=-practice -raymond-phase 9 -overworld world14 -pranks -steam on"
if /i "%PICK%"=="pc3" set "ARGS=-practice -raymond-phase 9 -overworld world14 -pranks -steam Goose_Game"
if /i "%PICK%"=="p0" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat raymond_deleted"
if /i "%PICK%"=="p1" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat gaster^>raymond"
if /i "%PICK%"=="p2" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat femme^>raymond"
if /i "%PICK%"=="p3" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat tetoling^>raymond"
if /i "%PICK%"=="p4" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat phanes^>raymond"
if /i "%PICK%"=="p5" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat femme^>gaster"
if /i "%PICK%"=="p6" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat tetoling^>gaster"
if /i "%PICK%"=="p7" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat phanes^>gaster"
if /i "%PICK%"=="p8" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat tetoling^>femme"
if /i "%PICK%"=="p9" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat phanes^>femme"
if /i "%PICK%"=="p10" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat phanes^>tetoling"

if /i "%PICK%"=="x1" set "ARGS=-raymond closed -raymond-phase 2 -left cut"
if /i "%PICK%"=="x2" set "ARGS=-raymond castle -raymond-world world8 -raymond-chats 7 -cast sick -left curse"
if /i "%PICK%"=="x3" set "ARGS=-raymond castle -raymond-world world12 -raymond-chats 6 -left seventh"
if /i "%PICK%"=="x4" set "ARGS=-raymond song -left finale"
if /i "%PICK%"=="x5" set "ARGS=-raymond visit -raymond-phase 9 -left song:Weathergirl"
if /i "%PICK%"=="x6" set "ARGS=-raymond visit -raymond-phase 9 -left fight"
if /i "%PICK%"=="x7" set "ARGS=-practice -raymond-phase 9 -gaster-shop gaster_w5 -left shop:femme"
if /i "%PICK%"=="x8" set "ARGS=-practice -raymond-phase 9 -gaster-shop gaster_w8 -left duel:phanes"
if /i "%PICK%"=="x9" set "ARGS=-raymond start -left before"
if /i "%PICK%"=="d1" set "ARGS=-practice -raymond-phase 9 -overworld world2 -act file_edited"
if /i "%PICK%"=="d2" set "ARGS=-practice -raymond-phase 9 -overworld world2 -act file_erased"
if /i "%PICK%"=="d3" set "ARGS=-practice -raymond-phase 9 -overworld world2 -act copied"
if /i "%PICK%"=="d4" set "ARGS=-practice -raymond-phase 9 -overworld world2 -act gift"
if /i "%PICK%"=="d5" set "ARGS=-practice -raymond-phase 9 -overworld world2 -act letters_gone"
if /i "%PICK%"=="d6" set "ARGS=-practice -raymond-phase 9 -overworld world2 -act undone"
if /i "%PICK%"=="d7" set "ARGS=-practice -raymond-phase 9 -overworld world2 -act steam_back"
if /i "%PICK%"=="d8" set "ARGS=-practice -raymond-phase 9 -overworld world2 -act shop_gone"
if /i "%PICK%"=="d9" set "ARGS=-practice -raymond-phase 9 -overworld world2 -act desk_clean"
if /i "%PICK%"=="d10" set "ARGS=-practice -raymond-phase 9 -overworld world2 -act picture_gone"
if /i "%PICK%"=="d11" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat folder_deleted"
if /i "%PICK%"=="d12" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat all_deleted"
if /i "%PICK%"=="d13" set "ARGS=-practice -raymond-phase 9 -title -intro-seen -files -file-chat raymond_deleted_again"

if not defined ARGS (
  echo Esa no esta: "%PICK%".
  if defined DIRECT exit /b 1
  pause
  goto menu
)
REM /D: el juego busca assets\ en la carpeta desde la que se abre
start "" /D "%BIN%" "%BIN%\%EXE%" %ARGS% %MORE%
if not defined DIRECT goto menu
exit /b 0
