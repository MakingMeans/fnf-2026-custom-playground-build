# Freeplay

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 18/12/2026
> Maquetas: `.claude/maquetas-freeplay/` (local; las elegidas, `capturas/hk_1b.png` sin la lista de abajo y `hk_2a.png`)

El Freeplay al estilo del mod Hakurei II (pedido el 18/12/2026). Primero se elige el mod de origen en un carrusel de
portadas oficiales y luego la canción en una tabla con su portada, duración, dificultad (1-10, en estrellas), récord y
mecánicas. Arriba, cuántas canciones hay desbloqueadas de cuántas. Lo aún cerrado en el mapa sale como «? ? ?».

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/FreeplayState.hx` | Las dos pantallas, el buscador, escuchar (MusicPlayer) y la salida al jugar |
| `source/objects/MusicPlayer.hx` | El panel de «escuchando» (ESPACIO), abajo de la tabla |
| `assets/shared/data/freeplay.json` | Grupos, su orden y los datos de cada canción (lo genera `tools/song_difficulty.py`) |
| `assets/shared/images/freeplay/covers/<grupo>.png` | Portada de cada mod (400×400): logo oficial sobre arte del mod, o su álbum |
| `assets/shared/images/freeplay/covers/extras/<mod>.png` | Portadas sueltas de los mods de Extras (aún sin usar) |
| `assets/shared/images/freeplay/songs/<id>.png` | Portada de cada canción (300×300): arte oficial o captura de su escenario |
| `assets/shared/images/freeplay/ui/locked.png` | La portada «?» de lo cerrado (`covers/stacks239` de Hakurei II) |
| `assets/base_game/shared/shaders/hakurei-menu.frag` | El fondo de Hakurei II (luna, niebla, pétalos), sin cambios |
| `assets/shared/sounds/touhou/menu_*.ogg` | Mover, aceptar, volver y «no se puede» (Touhou 11, `tools/ports/touhou_menu_sfx.py`) |
| `tools/build_freeplay_art.py` | Rehace las portadas desde los mods (`--no-copy`, `--sheets DIR`) |
| `tools/freeplay_stage_shots.ps1`, `tools/freeplay_stage_covers.py` | Portadas de las canciones sin arte oficial, a partir de una captura de su escenario sin HUD |

## Datos

`data/freeplay.json`:

```json
{
  "groups": [{"id": "dustin", "name": "Friday Night Dustin'", "songs": ["thermal-shock", "cornered"]}],
  "hidden": ["tutorial", "tutorial1"],
  "songs": {"cornered": {"mod": "Friday Night Dustin'", "difficulty": 5, "length": 307, "mechanics": ["Misses x2"]}}
}
```

- `groups`: en el orden del carrusel. `id` = nombre de su portada; `songs` = ids de canción (`Paths.formatToSongPath`).
- Una canción de las semanas que no esté en ningún grupo ni en `hidden` va a `extras` (así no se pierde una nueva).
- `songs.<id>`: `difficulty` 1-10 (0 o sin poner = sin estrellas), `length` en segundos (también la usa la EXP del mapa,
  `SongRewards.seconds`), `mechanics` (en inglés, lo ve el jugador) y `mod` (el mod de origen, el «from» del panel).
- Sin `freeplay.json`, un grupo por semana (su `storyName`).
- No escribe nada en la partida.

## Comportamiento

- Pantalla de mods: carrusel infinito (izquierda/derecha, rueda); la elegida grande con marco y brillo rosa, las demás
  más pequeñas, inclinadas y oscurecidas. Debajo, el nombre y «X / Y songs unlocked» con su barra. ENTER abre el mod;
  un mod sin ninguna canción abierta sale como «? ? ?» con la portada «?» y no se abre (sonido de «no se puede»).
- Pantalla de canciones: tabla de 10 filas con barra de desplazamiento; la elegida, en rosa con fondo y un rombo.
  Panel izquierdo: nombre, «from» (el mod de origen), portada (la de la canción o, si no tiene, la del mod), duración,
  récord (acierto y letra: S ≥ 95, A ≥ 90, B ≥ 80, C ≥ 70, D), dificultad de Psych si hay más de una y mecánicas.
- Una canción cerrada: «? ? ?», portada «?» y «unlock it on the map» (o «enter its code to unlock it» si es de código).
- Teclas: flechas, ENTER jugar, ESPACIO escuchar, CTRL modificadores, RESET borrar récord (vacío por defecto), ESC volver.
- F abre el buscador (en las dos pantallas): lo que se escribe filtra por nombre de canción o de mod entre las abiertas
  de todos los mods; con el buscador abierto, las letras escriben (y las teclas de volumen no suenan); flechas, ENTER y ESC.
- Al volver de una canción se vuelve a la misma lista (mod o búsqueda) con esa canción elegida.
- Letra Airnt (la de Hakurei II); el texto con signos que Airnt no tiene (`:`, `%`, `-`, `(`...) va en Eurostile.
- Salida al jugar, la de Mario's Madness: destello, su sonido, la fila elegida se queda, zoom y fundido en 3 s.

## Invariantes (no romper)

- Solo salen abiertas las canciones de niveles ya abiertos en el mapa (`OverworldData.lockedSongs()`) y las de códigos
  conseguidos (`CodesState.lockedCodeSongs()`); las demás cuentan en el total y se ven como «? ? ?» (decisión del 18/12).
- Extras = los mods de una y dos canciones (decisión del 18/12); Markov va con Doki Doki Takeover.
- MusicPlayer usa `songs`, `curSelected` y `holdTime` del estado: si se renombran, cambiarlo también allí.

## Cómo se prueba

- `-freeplay -mute` (debug): abre el Freeplay y escribe `freeplay_songs.txt` (grupo, canción, id, abierta, dificultad,
  duración, mod). Con `-fp-group <id>`, `-fp-song <id>` o `-fp-search <texto>` (guion bajo = espacio) abre esa pantalla.
- Capturas: `-snap 2,4` (internas); con `-press "ui_right@2,accept@3"` se mueve sin teclas simuladas.
  Las internas no pintan el fondo (shader): para verlo, capturar la ventana (PrintWindow). `-fp-lockdemo` (solo debug) cierra
  los grupos impares y una de cada tres canciones de los demás, para ver «? ? ?» sin tocar la partida. `-fp-listen` (con `-fp-group`) pone
  a sonar la canción elegida a los 1,5 s, para ver el panel del MusicPlayer.
- La partida de las pruebas es una copia aislada (`-mute`): ahí casi todo sale cerrado salvo lo que no está en el mapa.

## Historial

| Fecha | Cambio |
|---|---|
| 18/12/2026 | Freeplay nuevo al estilo de Hakurei II: carrusel de mods, tabla de canciones, buscador, portadas oficiales |
