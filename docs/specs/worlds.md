# Catálogo de mundos

> Estado: reestructuración en curso (W0, W1 y W2 hechos, sin probar; world4 = el bosque renombrado) · Última revisión: 07/12/2026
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
| W4 `world4` | Bosque (antes `world2`) | `build_world4.py` | Renombrado; falta retocar (curvas, cruce sin círculo, tienda, tubería gris) |
| W5, W6, W7 | Bosque, estrellas y castillo de MM, copias exactas | `warpzone/2`, `3`, `5` del mod | Falta |
| W8 | Lava ("Hell") | boceto del usuario | Falta |
| W9 | Fortaleza ("finale") | boceto del usuario | Falta |
| W10 | Final, sin definir | — | Solo su tubería en W0 (pendiente) |

Flujo: W1 → W2 → W3 → W8 → W9 → W10 y W1 → W4 → W5 → W6 → W7 → W10 (W1 sale a W4 a nado por el norte y a W2
por la estrella). El castillo final de cada mundo es la torre de SMW con el cartel de su número; los demás, el castillo clásico gris.
Cada mundo tiene **exactamente una tubería gris**, la que va a W0; las verdes llevan a otros
mundos (la gris, abierta nada más llegar). Los `world3`-`world7` y `star_world` de antes se borraron el 07/12/2026.

## Mapa de mundos (hoy)

```
world0 (hub) tuberia-N ◀──▶ tubería gris de worldN      (de momento solo world1 tiene la suya)
world1 ──estrella──▶ world2.estrella (pareja: se vuelve por ella)
world2 ──tubería verde──▶ world3.tuberia-w2 (pareja) · tubería gris ◀──▶ world0.tuberia-2 · tienda gaster_w2
world3 ──tubería verde──▶ world8 (pendiente) · tubería gris ◀──▶ world0.tuberia-3 · tienda gaster_w3
  │ salida-norte (a nado) ◀──▶ world4.salida-sur
  └ tienda de Gaster (llave de Bad Day)
world4 ──estrella──▶ world3 (pendiente: pasará a world5) · tubería verde ──▶ world2_secret (pendiente: pasará a gris → world0)
```

## Mundos de juego

| Mundo | Tema | Niveles | Castillo (danmaku) | Generador | ¿Editado a mano? |
|---|---|---|---|---|---|
| `world0` | Mundo principal, hub de Mario's Madness (432x224) | — (10 tuberías grises, `tuberia-1`..`tuberia-10` → `world1`..`world10`) | — | `build_world0.py` | No |
| `world1` | Isla de Mario's Madness (416x224, una pantalla) | yararara, bad-day, chaos (secreto: 7 esmeraldas), last-course, endless-us | World of Chaos (`conch`), torre `r1` | `build_world1.py` | **Sí: no regenerar** |
| `world2` | Desierto (288x480, vertical: meseta, tierra y cañón con puente) | `tutorial1..5` en `w2-1..4` (el del centro, rojo, sin salida secreta por ahora) | Sand Castle (castillo clásico, sin jefe) y Cliff Castle (final: `turntable`, torre `l2`) | `build_world2.py` | No |
| `world3` | Subterráneo (448x320: columnas y pilares sobre el vacío, puentes de tablones) | `tutorial1..5` en `w3-1..5` | Cave Castle (castillo clásico, sin jefe) y Crystal Castle (final: `crystal`, torre `l3`) | `build_world3.py` | No |
| `world4` | Bosque (416x256; antes `world2`) | `tutorial1..5` en `w2-1..6` | Tutorial 2 (`sentinel`), torre `l2` | `build_world4.py` | No |

- Los niveles de W2-W9 son de prueba (`tutorialN` con `quick-end.lua`: acaban solos a los 3 s y cuentan sin
  fallos, así los rojos abren también su secreto). IDs neutros para cambiar las canciones sin renombrar.
- Música: world0 la del hub de MM (provisional, el usuario la deja), world1 TH07 n.º 1, world4 TH10 n.º 1.
  `music/overworld/star_world.ogg` (TH08 n.º 1) queda sin usar.
- Jefes de danmaku sin castillo desde que se borraron world3-7: `metronome`, `amp`, `drum`, `maestro`
  (`turntable` ya está en el Cliff Castle de world2 y `crystal` en el Crystal Castle de world3) (siguen en Extras, que usa la lista fija `DanmakuData.LIST`). Se reparten en los mundos nuevos.
- Avisos esperados de `-check-worlds` mientras dura la reestructuración: tuberías de world0 sin pareja (mundos que
  aún no existen o sin su gris), world4 hacia `world3` y `world2_secret`, world3 hacia `world8`.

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
