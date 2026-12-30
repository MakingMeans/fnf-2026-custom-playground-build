# Los personajes son archivos

> Estado: programado, pendiente de la prueba del usuario · Última revisión: 25/12/2026

Al estilo de *Doki Doki Literature Club* (idea suya): cada IA es un archivo dentro de su carpeta, en `VERY_IMPORTANT_STUFF`. Moverlos o borrarlos con el Explorador importa.

```
raymond\raymond.ray   alabaster\alabaster.alb   infemme\infemme.ifm   tetoling\tetoling.tet   spongephanes\spongephanes.spg
```

## Archivos

| Archivo | Papel |
|---|---|
| `source/backend/CharacterFiles.hx` | Pone, vigila y devuelve los archivos; rencor y quejas |
| `source/states/FileChatState.hx`, `source/objects/FileActor.hx` | La charla de dos, en vez de la intro |
| `assets/shared/data/raymond/characters.json` | Lo que hay dentro de cada archivo, las quejas y las diez charlas (**textos de ejemplo**) |

## Datos

Partida: `characterFiles` (los que ya están puestos), `fileHurt` (tienen algo que decir en su tienda) y `fileGrudge` (han subido los precios).

## Comportamiento

- El de Raymond aparece cuando se presenta; el de cada tendero, al entrar por primera vez en su tienda.
- **Mover** el de uno a la carpeta de otro: la siguiente vez que se abre el juego charlan los dos y después vuelve a su casa. Hay charla para las diez parejas. Dos como mucho.
- **Ese arranque es de ellos** (él, 30/12/2026): Raymond no sale antes ni después. La charla de un castillo que tuviera pendiente queda para la vez siguiente. Solo la primera sesión sin acabar va por delante.
- **Borrar** el de un tendero: vuelve al momento. Gaster solo aconseja no repetirlo; los otros tres suben sus precios un **25 %** (decisión suya) hasta superar una canción, y no lo dicen.
- **Raymond no se deja**: con el juego abierto su archivo está en uso y Windows no lo borra ni lo mueve. Con el juego cerrado sí se borra: al abrirlo, vuelve riéndose.
- En esas charlas Infemme sale con las poses `close` y `melted` de su tienda (suyo).

## Invariantes (no romper)

- El juego solo toca estos cinco archivos y sus carpetas.
- La carpeta se mira cada 2 s y nunca durante una canción.

## Cómo se prueba

`-files` activa todo esto en las pruebas (sobre `raymond_test/`); `-file-chat "<invitado>><casa>"` o `-file-chat raymond_deleted` abren una escena.

## Historial

| Fecha | Cambio |
|---|---|
| 30/12/2026 | Con un encuentro de archivos, Raymond no sale en ese arranque |
| 25/12/2026 | Se da cuenta si escriben en un archivo, si hay copias o si se borra la carpeta entera, y la segunda vez que se borra a alguien dice otra cosa (`player-acts.md`) |
| 25/12/2026 | Primera versión |
