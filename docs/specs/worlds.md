# Catálogo de mundos

> Estado: world1 probado; world2-7 y star_world pendientes de la prueba del usuario · Última revisión: 05/12/2026
> Detalle de cada mundo (nodos, arte, decisiones): `docs/OVERWORLD.md`

Qué mapas existen, cómo se unen y quién los genera. Story Mode abre `OverworldData.DEFAULT_WORLD` = **`world1`**.
Imágenes de cada mapa con todo abierto: `art/world_previews/<mundo>.png`.

## Mapa de mundos

```
world1 ──estrella──▶ world2 ──estrella──▶ world3 ──▶ world4 ──▶ world5 ──▶ world6 ──▶ world7 ──estrella──▶ (pendiente)
  │ salida-norte (a nado) ◀──▶ world2.salida-sur
  │ tubería gris ◀──▶ star_world.tuberia          world3..7: tubería gris ◀──▶ star_world.estrella-N
  └ tienda de Gaster (llave de Bad Day)            world2: tubería verde ──▶ world2_secret (pendiente)
```

## Mundos de juego

| Mundo | Tema | Niveles | Castillo (danmaku) | Generador | ¿Editado a mano? |
|---|---|---|---|---|---|
| `world1` | Isla de Mario's Madness (416x224, una pantalla) | yararara, bad-day, chaos (secreto: 7 esmeraldas), last-course, endless-us | World of Chaos (`conch`), torre `r1` | `build_world1.py` | **Sí: no regenerar** |
| `world2` | Bosque (416x256) | `tutorial1..5` en `w2-1..6` | Tutorial 2 (`sentinel`), torre `l2` | `build_world2.py` | No |
| `world3` | Nieve | `tutorial1..5` | `metronome`, torre 3 | `build_worlds.py` + `world_kit.py` | No |
| `world4` | Desierto | `tutorial1..5` | `turntable`, torre 4 | ídem | No |
| `world5` | Subterráneo | `tutorial1..5` | `crystal`, torre 5 | ídem | No |
| `world6` | Fortaleza | `tutorial1..5` | `amp`, torre 6 | ídem | No |
| `world7` | Lava | `tutorial1..5` | `drum` (torre 7) y `maestro` (Bowser) | ídem | No |
| `star_world` | Star Road: viaje rápido | — (6 estrellas-warp a world2..7, tubería a world1) | — | `build_star_world.py` | No |

- Los niveles de world2-7 son de prueba (`tutorialN` con `quick-end.lua`: acaban solos a los 3 s y cuentan sin
  fallos, así los rojos abren también su secreto). IDs neutros para cambiar las canciones sin renombrar.
- Cada nivel rojo tiene salida secreta "sin fallos" (palacios de interruptor, ruinas, cueva).
- Música: world1 TH07 n.º 1, world2 TH10 n.º 1, star_world TH08 n.º 1; world3-7 provisional de Mario's Madness.
- Avisos esperados de `-check-worlds`: pendientes hacia `world2_secret` y el mundo 8; world2 sin warp de vuelta a
  star_world (no se tocó por estar ya probado); los mundos de prueba no se alcanzan desde world1.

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
