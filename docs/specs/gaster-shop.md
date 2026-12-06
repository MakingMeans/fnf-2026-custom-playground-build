# Tienda de Gaster, llaves y EXP

> Estado: hecho, pendiente de la prueba del usuario · Última revisión: 05/12/2026
> Detalle largo: `docs/OVERWORLD.md`, secciones "Puertas con llave y tiendas" y "EXP"

Las canciones dan **llaves** que abren caminos del mapa, y superar niveles da **EXP**, la moneda de las tiendas. La
tienda es la de Gaster de Friday Night Dustin' (diálogos nuestros, en inglés). Hoy solo existe la del mundo 1
(`gaster_w1`), que todavía no vende nada: enseña la EXP y habla.

## Archivos

| Archivo | Papel |
|---|---|
| `source/states/GasterShopState.hx` | La tienda: Gaster (idle, talk, focus, surprised, scary, goofy), diálogo letra a letra con wingdings, cuadro "EXP:", entrada y salida con fundidos. `forgetVisit(tienda)` |
| `source/backend/OverworldData.hx` | Llaves (`hasKey/giveKey/takeKey`, `isKeyed`), EXP (`getXP/addXP`, `awardLevelXP`, `XP_PER_LEVEL` = 500) |
| `source/states/OverworldState.hx` | `syncKeyNodes`, `syncDoorNodes`, `keyedOpen`, `playArrivalUnlocks`, `backFromShop`, ENTER en un nodo `shop` |
| `source/states/stages/SuperBad.hx` | Bad Day: `spawnKey` deja la llave dorada en el disparador 14 (62,4 s); clic = `songKeys` |
| `source/states/PlayState.hx` | `endSong` entrega las llaves de la canción (no con `chartingMode`); `showExpGain` (pantalla de EXP de Dustin') |
| `assets/shared/data/gaster_shop/<tienda>.json` | Diálogos: `first` (primera visita) y `return` |
| `assets/shared/images/gaster_shop/` | Gaster, fondo, luz, llaves; `sounds/gaster_shop/` (`key_get`, `levelup`...) |
| `tools/ports/gaster_shop.py` | Copia lo del mod (`dustin`) y escribe el JSON de diálogos |

## Datos

- Nodo `shop`: campo `shop` (id de la tienda). Aspecto por defecto `overworld/gb_void`.
- Nodo con `key` (cualquier tipo salvo `door`): cerrado, con sus caminos ocultos, hasta tener esa llave.
- Nodo `door` (ya no se usa en ningún mundo): paso cerrado con `key`; se completa solo al volver con la llave.
- Partida: `overworldKeys` (inventario de llaves), `overworldXP`, `overworldXPGiven` (`"mundo::nodo"` que ya dieron
  EXP), visitas de tiendas, y en `overworldProgress` la marca `"mundo::nodo#key"` (nodo con llave ya abierto).

## Comportamiento

- **Mundo 1**: `tienda` (364,136) lleva `key: world1_key`. Su camino sale de Bad Day: `bad-day` → (296,168) →
  (296,136) → tienda.
- La llave sale en Bad Day (cae junto al jarrón; ratón visible; clic para cogerla, con sonido `key_get`). No vuelve a
  salir si ya se tiene.
- Al volver al mapa con la llave, el camino crece hacia la tienda y, cuando la oleada llega, el vacío GB hace `unlock`
  (parpadea y la estática se junta en un punto) y queda `open`. Sin camino visible hasta ella, sigue blanca.
- ENTER en la tienda: se entra como a un nivel (mosaico y fundido), la sala se aclara desde negro con su música. Al
  salir: se va Gaster, luego el cuadro, negro, y el mapa se aclara a saltos.
- Gaster habla un wingding por letra a volumen 0,7.
- **EXP**: 500 por cada nivel superado **por primera vez** desde el mapa. Sale la pantalla "+ 500 EXP" (2,6 s) y luego
  el mapa. Repetir un nivel no da nada. R no borra la EXP ni la lista de los que ya la dieron.
- El código LASAGNA de la pantalla de códigos da +500 EXP; CATNIP da la llave `catnip_key`.
- R dos veces en un mundo quita las llaves que abren algo en él y olvida sus tiendas.

## Invariantes (no romper)

- Lo que ve el jugador va en inglés ("YOU HAVE FOUND A PATH").
- Probar la tienda sin `remember=false` apunta la visita en la partida del usuario: usar `-gaster-shop <t>` (no
  apunta) y `-forget` para borrar la marca.
- Capturar con `-test-key` reinicia el progreso del mundo capturado: usar una copia `zz_`, nunca `world1`. No
  capturar `world1` mientras el usuario tenga la llave sin haber vuelto al mapa (se perdería la animación).

## Cómo se prueba

`-gaster-shop <tienda> [-forget] [-shop-leave]`, `-overworld <mundo> -test-key <llave>` (la llave solo en esa
ejecución), `run_songtest.ps1 -Song <canción> -Exp <s>` (pantalla de EXP sin sumarla).

## Historial

| Fecha | Cambio |
|---|---|
| 15/11/2026 | Nodos `door` y `shop`, llave en Bad Day, tienda de Gaster |
| 16/11/2026 | Diálogos en inglés; sin puerta: la llave abre el camino (`isKeyed`, vacío GB); EXP |
| 05/12/2026 | Entrada y salida de la tienda al estilo Mario's Madness |
