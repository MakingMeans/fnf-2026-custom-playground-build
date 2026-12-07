# Catálogo de mundos

> Estado: reestructuración hecha de W0 a W9, sin probar (W10 sin definir) · Última revisión: 07/12/2026
> Detalle de cada mundo (nodos, arte, decisiones): `docs/OVERWORLD.md`

Qué mapas existen, cómo se unen y quién los genera. Story Mode abre `OverworldData.DEFAULT_WORLD` = **`world1`**.
Imágenes de cada mapa con todo abierto: `art/world_previews/<mundo>.png`.

## Reestructuración en curso (desde el 07/12/2026)

El usuario renumeró los mundos; se hacen **uno a uno, de W0 a W9**, con su prueba entre medias. Archivo
`worldN.json` para WN.

| Nuevo | Tema | Origen | Estado |
|---|---|---|---|
| W0 `world0` | Mundo principal: hub de Mario's Madness con 10 tuberías grises (una por mundo) | `build_world0.py` | Hecho, sin probar |
| W1 `world1` | Isla de pasto (el actual) | editado a mano | Hecho, sin probar: tubería gris abierta → W0, estrella → `world2`, salida norte → `world4` |
| W2 `world2` | Desierto | `build_world2.py` (boceto del usuario) | Hecho, sin probar |
| W3 `world3` | Subterráneo | `build_world3.py` (boceto del usuario) | Hecho, sin probar |
| W4 `world4` | Bosque (antes `world2`) | `build_world4.py` | Hecho, sin probar (anillo del lago con curvas, cruce sin círculo, tienda, tubería gris, torre `l4`) |
| W5 `world5` | Bosque del lago de MM, copia | `build_mm_worlds.py` (`warpzone/2` del mod) | Hecho, sin probar |
| W6 `world6` | Camino de estrellas de MM, copia | `build_mm_worlds.py` (`warpzone/3`) | Hecho, sin probar |
| W7 `world7` | Torre del castillo de MM, copia | `build_mm_worlds.py` (`warpzone/5`) | Hecho, sin probar |
| W8 `world8` | Lava ("Hell") | `build_world8.py` (boceto del usuario) | Hecho, sin probar |
| W9 `world9` | Fortaleza ("finale") | `build_world9.py` (boceto del usuario) | Hecho, sin probar |
| W10 | Final, sin definir | — | Solo su tubería en W0 y las estrellas de W7 y W9 (a `world10`, que no existe) |

Flujo: W1 → W2 → W3 → W8 → W9 → W10 y W1 → W4 → W5 → W6 → W7 → W10 (W1 sale a W4 a nado por el norte y a W2
por la estrella). El castillo final de cada mundo es la torre de SMW con el cartel de su número; los demás, el castillo clásico gris.
Cada mundo tiene **exactamente una tubería gris**, la que va a W0; las verdes llevan a otros
mundos (la gris, abierta nada más llegar). Los `world3`-`world7` y `star_world` de antes se borraron el 07/12/2026.

## Mapa de mundos (hoy)

```
world0 (hub) tuberia-N ◀──▶ tubería gris de worldN      (todos de W1 a W9; tuberia-10 sin pareja)
world1 ──estrella──▶ world2.estrella · salida-norte (a nado) ◀──▶ world4.salida-sur · tienda gaster_w1 (llave de Bad Day)
world2 ──tubería verde──▶ world3.tuberia-w2 · tienda gaster_w2
world3 ──tubería verde──▶ world8.tuberia-w3 · tienda gaster_w3
world4 ──estrella──▶ world5.estrella · tienda gaster_w4
world5 ──estrella──▶ world6.estrella
world6 ──estrella──▶ world7.estrella
world7 ──estrella──▶ world10 (no existe)
world8 ──estrella──▶ world9.tuberia-w8 · tienda gaster_w8
world9 ──estrella──▶ world10 (no existe) · tienda gaster_w9 (en la columna de la tubería gris: solo se llega desde W0)
(cada mundo, además, su tubería gris ◀──▶ world0.tuberia-N)
```

## Mundos de juego

| Mundo | Tema | Niveles | Castillo (danmaku) | Generador | ¿Editado a mano? |
|---|---|---|---|---|---|
| `world0` | Mundo principal, hub de Mario's Madness (432x224) | — (10 tuberías grises, `tuberia-1`..`tuberia-10` → `world1`..`world10`) | — | `build_world0.py` | No |
| `world1` | Isla de Mario's Madness (416x224, una pantalla) | yararara, bad-day, chaos (secreto: 7 esmeraldas), last-course, endless-us | World of Chaos (`conch`), torre `r1` | `build_world1.py` | **Sí: no regenerar** |
| `world2` | Desierto (288x480, vertical: meseta, tierra y cañón con puente) | `tutorial1..5` en `w2-1..4` (el del centro, rojo, sin salida secreta por ahora) | Sand Castle (castillo clásico, sin jefe) y Cliff Castle (final: `turntable`, torre `l2`) | `build_world2.py` | No |
| `world3` | Subterráneo (448x320: columnas y pilares sobre el vacío, puentes de SMW; el arco, sobre tres pilares de la fortaleza) | `tutorial1..5` en `w3-1..5` | Cave Castle (castillo clásico, sin jefe) y Crystal Castle (final: `crystal`, torre `l3`) | `build_world3.py` | No |
| `world4` | Bosque (416x256; antes `world2`) | `tutorial1..5` en `w4-1..5` | Forest Castle (final: `sentinel`, torre `l4`) | `build_world4.py` | No |
| `world5` | Bosque del lago de MM (256x192) | `tutorial1..5` en `w5-1..7` (`w5-2`, invisible, en el remolino del lago, como en el mod) | Lake Castle (castillo de MM, **sin jefe**: hay 8 jefes y 9 mundos con castillo) | `build_mm_worlds.py` | No |
| `world6` | Camino de estrellas de MM (256x249) | `tutorial1..5` en `w6-1..5` | sin castillo: el jefe (`metronome`) va en el último nivel, `w6-5` | `build_mm_worlds.py` | No |
| `world7` | Torre del castillo de MM (256x256) | `tutorial1..3` en `w7-1..3` | sin castillo: el jefe (`maestro`) va en lo alto de la torre, `w7-3` | `build_mm_worlds.py` | No |
| `world8` | Infierno: ceniza sobre lava (448x288) | `tutorial1..5` en `w8-1..5` y el palacio rojo | Ash Castle (castillo clásico, sin jefe) e Inferno Castle (final: `drum`, torre `l8`) | `build_world8.py` | No |
| `world9` | Fortaleza sobre agua oscura (448x288) | `tutorial1..5` en `w9-1..5` y el palacio azul | Iron Castle (castillo clásico, sin jefe) y Final Fortress (final: `amp`, torre `l9`) | `build_world9.py` | No |

- Los niveles de W2-W9 son de prueba (`tutorialN` con `quick-end.lua`: acaban solos a los 3 s y cuentan sin
  fallos, así los rojos abren también su secreto). IDs neutros para cambiar las canciones sin renombrar.
- Música: world0 la del hub de MM (provisional, el usuario la deja), world1 TH07 n.º 1, world4 TH10 n.º 1. Las
  demás, provisionales de MM: world2 `warpzone/1`, world3 `4`, world5 `2`, world6 `3`, world7 `5`, world8 `2B`,
  world9 `4`. `music/overworld/star_world.ogg` (TH08 n.º 1) queda sin usar.
- Jefes de danmaku: `conch` W1, `turntable` W2, `crystal` W3, `sentinel` W4, `metronome` W6 (adaptado: Star
  Metronome, campo `stars`), `maestro` W7, `drum` W8, `amp` W9. W5 se queda sin jefe. Extras los lista en ese orden
  (`DanmakuData.LIST`).
- Palacios del "!" (W8 rojo, W9 azul): niveles con el aspecto del interruptor de SMW; de momento no hacen nada más.
- Avisos esperados de `-check-worlds`: la `tuberia-10` de world0 y las estrellas de world7 y world9 hacia `world10`.

## Mundos de prueba (no borrar por separado)

| Mundo | Para qué |
|---|---|
| `test_graph` | Grafo de pruebas del editor (autoprueba) |
| `test_subworld` | Interior del castillo de `test_graph` |
| `test_world2` | Vecino lateral por la meta de `test_graph` |
| `test_hub` | Mundo central con warps (pareja de estrellas con `test_world2`) |
| `pilot_island` | Isla de muestra con tiles de SMW, sin niveles |

Falta decidir si se borran (también de `export/*/...`: compilar no borra archivos viejos).

## Reglas

- Un mundo guardado desde el editor no se regenera: su generador se niega salvo con `--force`. Cambiarlo a mano.
- Al borrar un mundo, borrarlo también de `export/*/windows/bin/assets/shared/overworlds/`.
- Paletas nuevas: `OverworldTerrain.classify` reconoce suelos y acantilados por color (`GROUND_COLORS`,
  `CLIFF_COLORS`); si cambia una paleta en `world_kit.py`, cambiarla allí.
- Un fondo en mosaico necesita fotogramas sin recortar y de tamaño múltiplo del periodo de su patrón.
- Prototipos de mundos futuros (solo imágenes): `art/world_prototypes/` (`build_prototypes.py`). Conservarlos.
