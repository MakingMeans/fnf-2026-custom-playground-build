"""Cuando sale cada dialogo del juego, para la pagina de tools/dialogos.py.

Sacado del codigo (Raymond.hx, RaymondState, RaymondCastles, RaymondFinaleState, PlayerActs, CharacterFiles, Mischief, ShopState, TetoQuizState, DanmakuState)
y de docs/specs/. Si aparece una seccion nueva en un JSON y no esta aqui, `python tools/dialogos.py --comprobar` falla.
La pagina es del autor, no del juego: aqui si se cuenta la condicion escondida de los finales.
"""

FINAL = 'heart_locket,garfields_plush,yin_yang_orb,love_letter'


def s(clave, titulo, cuando, si='', juego='', modo='seguidas', caja='', ultima=''):
    """modo: seguidas (se dicen todas), azar (una al azar), orden (una cada vez, en orden), primera (solo se usa la primera).
    caja: el cuadro en que sale (CAJAS, en la pagina). ultima: el cuadro de la ultima frase, si debajo van opciones."""
    return dict(clave=clave, titulo=titulo, cuando=cuando, si=si, juego=juego, modo=modo, caja=caja, ultima=ultima)


# ---------------------------------------------------------------------------------------------- script.json: Raymond
RAYMOND = [
    ('Primera sesión', [
        s('start', 'La voz a oscuras', 'La primera vez que se abre el juego: pantalla negra y silencio, y a los 4 segundos esta frase.', 'Solo en una partida sin empezar.', '-raymond start'),
        s('intro', 'Se presenta', 'Justo después, al encenderse la luz. En la pestaña pone «???» hasta la frase en que dice su nombre.',
          'Si su carpeta ya existía de otra partida, se salta las cinco primeras frases y antes dice «Se acuerda de otra partida».', '-raymond start'),
        s('ask', 'Te pregunta el nombre', 'Al acabar de presentarse. Con la última frase aparece el campo para escribirlo.', '', '-raymond start', ultima='opciones'),
        s('name_wait', 'Tardas en escribir tu nombre', 'Con el campo del nombre delante y sin escribir: la primera a los 10 segundos y la segunda a los 25.', '', '', 'orden', 'opciones'),
        s('name_changed', 'Borras lo que habías puesto', 'Si se escribe algo en el nombre, se borra entero y se empieza a escribir otra cosa.', '', '', 'primera', 'opciones'),
        s('banned_reimu', 'Dices que te llamas Reimu', 'El juego se cierra de golpe; esto lo dice al volver a abrirlo.', 'Al escribir «Reimu» (o su nombre entero) como nombre.'),
        s('banned_raymond', 'Dices que te llamas Raymond', 'El juego se cierra de golpe; esto lo dice al volver a abrirlo.', 'Al escribir «Raymond» como nombre.'),
        s('banned_gaster', 'Dices que te llamas Gaster', 'El juego se cierra de golpe; esto lo dice al volver a abrirlo.', 'Al escribir «Gaster» o «Alabaster» como nombre.'),
        s('banned_femme', 'Dices que te llamas Infemme', 'El juego se cierra de golpe; esto lo dice al volver a abrirlo.', 'Al escribir «Infemme» o «Femme» como nombre.'),
        s('banned_teto', 'Dices que te llamas Tetoling', 'El juego se cierra de golpe; esto lo dice al volver a abrirlo.', 'Al escribir «Tetoling», «Teto» o «Kasane Teto» como nombre.'),
        s('banned_sponge', 'Dices que te llamas Spongephanes', 'El juego se cierra de golpe; esto lo dice al volver a abrirlo.', 'Al escribir «Spongephanes» o «SpongeBob» como nombre.'),
        s('banned_again', 'Y te lo vuelve a preguntar', 'Detrás de cualquiera de las seis anteriores.', '', ultima='opciones'),
        s('sure', '¿Seguro que te llamas así?', 'Al confirmar el nombre. Con la última frase salen «Yes» y «No».', '', '-raymond start', ultima='opciones'),
        s('liar', 'Dices que no', 'Si se responde «No» a si es su nombre; vuelve a pedirlo.', '', ultima='opciones'),
        s('other_name', 'Tu PC se llama de otra forma', 'Después de confirmar el nombre.', 'Si el nombre escrito no es el de la cuenta de Windows (y esa cuenta tiene un nombre de persona, no «User»).', '-raymond pc'),
        s('same_name', 'Te llamas igual que tu PC', 'Después de confirmar el nombre.', 'Si el nombre escrito es el de la cuenta de Windows.', '-raymond pc'),
        s('keycard', 'Hace falta una Key Card', 'Tras lo del nombre. En una de las frases deja en su carpeta el archivo con los datos de la tarjeta.', '', '-raymond shop'),
        s('menu', 'Tarjeta o tienda', 'Con las dos opciones delante: «ENTER KEY CARD» y «OPEN THE SHOP».', '', '-raymond shop', ultima='opciones'),
        s('menu_wait', 'No eliges nada', 'Con esas dos opciones delante, a los 20 segundos la primera y a los 45 la segunda.', '', '', 'orden', 'opciones'),
        s('shop_again', 'Abres la tienda por tercera vez', 'Al elegir «OPEN THE SHOP» la tercera vez.', '', caja='opciones'),
        s('looked_away', 'Miras a otra ventana', 'Al volver al juego desde otra ventana mientras espera la tarjeta. No cada vez: con minuto y medio entre una y otra.', '', '', 'primera', 'opciones'),
        s('wrong', 'Tarjeta mala', 'Una por cada tarjeta equivocada, en este orden; al acabarse, vuelve a la primera.', '', '', 'orden', 'opciones'),
        s('valid', 'Tarjeta buena', 'Al meter la tarjeta correcta. Se para la música.', '', '-raymond card -raymond-type KEY'),
        s('nothing', 'No hay nada detrás', 'Cuatro segundos después, en silencio.', '', '-raymond card -raymond-type KEY'),
        s('laugh', 'Se ríe de ti', 'A continuación: era una estafa.', '', '-raymond laugh'),
        s('bet', 'La apuesta', 'Después de reírse. Algunas frases sacan los carteles con lo que está en juego.', '', '-raymond bet'),
        s('accept', '¿Aceptas?', 'Al acabar de explicar la apuesta. Salen YES y NO y se deshacen antes de poder elegir.', '', '-raymond bet', ultima='aceptas'),
        s('no_choice', 'No te deja elegir', 'Cuando YES y NO se han deshecho.', '', '-raymond bet'),
        s('scroll', 'Tus flechas', 'Antes de la primera canción pregunta si se juega con upscroll o downscroll.', 'Solo la primera vez.', '-raymond scroll', ultima='opciones'),
        s('scroll_sure', '¿Seguro?', 'Al elegir upscroll o downscroll.', '', '-raymond scroll', ultima='opciones'),
        s('scroll_again', 'Dices que no', 'Si se responde «No»: vuelve a preguntar.', '', ultima='opciones'),
        s('scroll_done', 'Guardado', 'Si se responde «Yes». Al acabar empieza TR-BK.', '', '-raymond scroll'),
        s('won', 'Has ganado TR-BK', 'Al ganar TR-BK, la primera canción.', 'Si hubo algún fallo.', '-raymond won'),
        s('won_perfect', 'Has ganado TR-BK sin fallar', 'Al ganar TR-BK, en vez de la anterior.', 'Con cero fallos.'),
        s('won_slash', 'El tajo del final', 'Después de felicitar: hace como que no sabe nada del cuchillazo que deja a BF casi sin vida en la última nota.', '', '-raymond won'),
        s('won_deal', 'Doble o nada', 'A continuación: hace como que cumple y propone jugárselo todo a otra canción.', '', '-raymond won'),
        s('accept_again', '¿Aceptas? (otra vez)', 'Al acabar de explicar el doble o nada. YES y NO se vuelven a deshacer.', '', '-raymond won', ultima='aceptas'),
        s('no_choice_again', 'Tampoco te deja elegir', 'Cuando se han deshecho. Al acabar empieza Killbind, que no se puede ganar.', '', '-raymond won'),
        s('game_over', 'Mueres en sus canciones (las primeras veces)', 'En el game over de TR-BK, una por cada muerte y en este orden.', '', '', 'orden', caja='raymond'),
        s('game_over_random', 'Mueres en sus canciones (después)', 'En el game over, cuando ya se han dicho las de arriba.', 'La que nombra {PCNAME} solo sale si la cuenta de Windows tiene un nombre.', '', 'azar', caja='raymond'),
        s('lost_laughing', 'Has perdido Killbind', 'En negro, al acabar Killbind, mientras se ríe.', '', '-raymond lost'),
        s('lost_calm', 'Se calma', 'A continuación, ya sin reírse. Después viene el susto: el juego cambia de icono, se cierra y se vuelve a abrir.', '', '-raymond lost'),
        s('after', 'Después del susto', 'Al volver a abrirse el juego, solo su voz en negro. Enseña el alma del jugador y las seis que ya tiene.', '', '-raymond after'),
    ]),
    ('Cierras el juego a mitad', [
        s('closed', 'La cerraste a mitad', 'Al volver a abrir el juego, antes de seguir por donde iba.', 'La primera vez. Después salen «La cierras otra vez» y las siguientes.', '-raymond closed -raymond-phase 2'),
        s('castle_closed', 'La cerraste en una charla de castillo', 'Al volver a abrir el juego, antes de repetir la charla del castillo.', 'La primera vez que se cierra el juego con ella hablando; después, las de «La cierras otra vez».'),
    ]),
    ('Visitas al abrir el juego', [
        s('visits', 'Una visita cualquiera', 'Al abrir el juego, una de cada cuatro veces. Una sola frase, sin repetir hasta que las ha dicho todas.', 'Con la primera sesión terminada.',
          '-raymond visit', 'azar', 'visita'),
        s('visit_days', 'Llevas días sin abrirlo', 'Al abrir el juego, en vez de una visita cualquiera.', 'Tras tres días o más sin abrirlo.', caja='visita'),
        s('visit_night', 'Es de madrugada', 'Al abrir el juego, en vez de una visita cualquiera.', 'Antes de las 5 de la mañana, la mitad de las veces.', caja='visita'),
    ]),
    ('Charlas de los castillos', [
        s(f'castle_{n}', f'{n}.º castillo',
          f'Al superar por primera vez el castillo final de un mundo, cuando ya es el {n}.º. Cuenta cuántos van, no qué mundo es: {{PLACE}} dice cuál. Al acabar deja «Carta {n}» en su carpeta.'
          + (' En esta, además, viene el susto y se lleva una carta.' if n == 7 else ''),
          'Desde el cuarto, detrás suele dejar una maldición.' if n in (4, 5, 6) or n > 7 else '',
          f'-raymond castle -raymond-world world{n} -raymond-chats {n - 1}') for n in range(1, 15)
    ]),
    ('Cartas que deja en su carpeta', [
        s(f'note_{n}', f'Carta {n}', f'El archivo de texto que deja en VERY_IMPORTANT_STUFF con la charla del {n}.º castillo. La primera línea es el nombre del archivo.',
          'Si no puede saber un dato del PC (por ejemplo {DOWNLOADS}), esa línea no se escribe.', '', 'seguidas', 'archivo') for n in range(1, 15)
    ]),
    ('Séptimo castillo', [
        s('seventh', 'Se apaga la luz', 'Tras la charla del séptimo castillo, antes del susto.', '', '-raymond castle -raymond-world world12 -raymond-chats 6'),
        s('seventh_card', 'Se queda tu carta', 'Después del susto, solo su voz.', 'Si se tiene alguna carta: se lleva la que más se ha usado.', '-raymond castle -raymond-world world12 -raymond-chats 6'),
        s('seventh_none', 'No tienes ni una carta', 'Después del susto, solo su voz.', 'Si no se tiene ninguna carta.'),
    ]),
    ('Maldiciones', [
        s('curse_first', 'Tu primera maldición', 'Detrás de la charla de un castillo, desde el cuarto.', 'La primera vez, y solo si ya hay abierta una tienda donde quitarla.', '-raymond castle -raymond-world world5 -raymond-chats 4'),
        s('curse_again', 'Otra maldición', 'Detrás de la charla de un castillo, las demás veces.', '', '', 'azar'),
    ] + [
        s(f'curse_{c}', f'Te cae: {n}', f'Justo después de anunciarla, cuando toca {n} ({que}).', '', f'-raymond castle -raymond-world world5 -raymond-chats 4 -cast {c}', 'azar')
        if c != 'robbed' else
        s('curse_robbed', 'Te cae: Robbed', 'Justo después de anunciarla, cuando toca Robbed (se queda una carta). Desde el séptimo castillo.', '', '-raymond castle -raymond-world world8 -raymond-chats 7 -cast robbed -equip red -cards all', 'azar')
        for c, n, que in [('blind', 'Blind', 'no se ve la barra de vida'), ('robbed', 'Robbed', ''), ('sick', 'Sick', 'la vida se va sola'), ('hasty', 'Hasty', 'las notas van más rápido'),
                          ('beggar', 'Beggar', 'no se pueden usar objetos'), ('injured', 'Injured', 'se empieza con poca vida'), ('indebted', 'Indebted', 'cada fallo cuesta EXP'),
                          ('wicked', 'Wicked', 'el scroll se da la vuelta'), ('deaf', 'Deaf', 'no se oyen las voces')]
    ] + [
        s('curse_help', 'Cómo se quita', 'Detrás de la primera maldición.', 'Solo la primera vez.', '-raymond castle -raymond-world world5 -raymond-chats 4'),
        s('curse_bye', 'Se despide', 'Detrás de las demás maldiciones.', '', '', 'azar'),
        s('curse_full', 'Ya las tienes todas', 'Detrás de la charla, en vez de maldecirte.', 'Si ya se llevan todas las maldiciones que puede dar.'),
    ]),
    ('Se da cuenta de que vas maldito', [
        s(f'cursed_{c}', f'Llevas {n}', 'Al empezar la charla de un castillo, antes que nada.', f'Si se llega con {n} encima (y con una o dos maldiciones como mucho).', '', 'azar')
        for c, n in [('blind', 'Blind'), ('robbed', 'Robbed'), ('sick', 'Sick'), ('hasty', 'Hasty'), ('beggar', 'Beggar'), ('injured', 'Injured'), ('indebted', 'Indebted'), ('wicked', 'Wicked'), ('deaf', 'Deaf')]
    ] + [
        s('cursed_many', 'Llevas tres o más', 'Al empezar la charla de un castillo, en vez de las anteriores.', 'Con tres maldiciones o más encima.', '', 'azar'),
    ]),
    ('Te quita la pantalla completa', [
        s('screen_first', 'Intentas quitar la pantalla completa', 'Al desactivarla en las opciones, la primera vez. Cuando la pantalla ya es suya, no deja.', ''),
        s('screen_again', 'Lo intentas otra vez', 'La segunda y la tercera vez que se intenta, una cada vez y en este orden.', '', '', 'orden'),
        s('threats', 'Amenazas', 'Desde la cuarta vez que se intenta, una cada vez y en este orden; al acabarse, vuelve a la primera.', '', '', 'orden'),
    ]),
    ('La tienda de Gaster, vacía', [
        s('iron_blue', 'Corta a Gaster', 'Cuando Gaster ayuda a girar el octavo candado del TASK KILLER en su tienda de W3: suena un tajo, él ya no está y está ella. Echa al jugador a W0.', '', '-raymond iron_blue'),
    ]),
    ('La caída del puente', [
        s('fall_closed', 'Cerraste el juego mientras caías', 'Al volver a abrirlo, antes de «Cayendo a oscuras».', '', '', caja='caida'),
        s('fall_dark', 'Cayendo a oscuras', 'Al romperse el puente de W12. Solo se ve a BF cayendo entre estrellas.', 'Pasa una sola vez.', '-raymond fall', caja='caida'),
        s('fall', 'Cayendo con ella', 'A continuación, ya con ella a la vista.', '', '-raymond fall'),
        s('fall_plan', 'Le va a quitar las estrellas', 'A continuación: se queja de que el jugador le estorba y cuenta su idea. {STARS} son las que lleva.', '', '-raymond fall'),
        s('fall_buggy', 'Llama a Buggy', 'Con la pantalla a oscuras, solo su voz. Al acabar empieza Star Gamble.', '', '-raymond fall', caja='caida'),
        s('fall_again', 'Vuelves a caer', 'En vez de todo lo anterior: solo su voz, y otra vez Star Gamble.', 'Si ya se jugó Star Gamble y se salió o se perdió.', '', caja='caida'),
        s('fall_buggy_back', 'Cerraste el juego en mitad de Star Gamble', 'Al volver a abrirlo. Después, Star Gamble desde el principio.', '', '', caja='caida'),
    ]),
    ('El incendio de W13', [
        s('world_fire', 'Se harta de que llegues tan lejos', 'En W13, al ir hacia Thermal Shock o de la estrella a Hellbent (lo que pase primero), con el volcán apagado: habla ella, sin dibujo ni nombre: solo el color de su letra y su voz. Al acabar empieza el fuego.',
          'Una sola vez, después de la caída del puente.', '-practice -overworld world13 -event ray', caja='casa'),
        s('world_fire_end', 'Ya no se apaga', 'Con el mundo entero ardiendo. Se queda así para siempre.', '', '-practice -overworld world13 -event ray', caja='casa'),
    ]),
    ('La entrada de Hakurei II (Lost World)', [
        s('platform_hakurei', 'Llega andando', 'Al final del nivel de plataformas del castillo, en el camino largo antes de la puerta: barras negras y sale ella, dibujada como en SMW. Después se va por donde vino y salta al vacío.',
          'Cada vez que se llega a ese sitio antes de cruzar la puerta. Cada frase puede llevar una postura: idle, front, back o up.', '-practice -platform hakurei -platform-at 160'),
    ]),
    ('Sales del juego (EXIT, en el menú)', [
        s('exit_first', 'La primera vez', 'Al elegir EXIT en el menú principal y decir que sí. Solo su voz; después se cierra el juego.', 'Con la primera sesión terminada.', '', caja='visita'),
        s('exit', 'Las demás veces', 'Lo mismo. Una sola frase, sin repetir hasta que las ha dicho todas.', 'Con la primera sesión terminada.', '', 'azar', 'visita'),
    ]),
    ('La luz de casa (W1)', [
        s('house_light', 'La luz de casa', 'En W1, al volver andando desde W3X: atardece, se enciende la ventana de la casa y habla ella, sin dibujo ni nombre: solo el color de su letra y su voz.',
          'Una sola vez.', '-practice -overworld world1 -event w1', caja='casa'),
    ]),
    ('Final: Broken Reality', [
        s('stranger', 'No os conocéis', 'Delante de la primera escena del final.', 'Solo en partidas antiguas que nunca pasaron por la primera sesión.'),
        s('survive', 'Le has ganado su castillo', 'Al ganar Broken Reality, la canción del castillo de W13, antes del danmaku en que hay que sobrevivir.', 'La primera vez.', '-raymond survive -raymond-phase 9 -power 200 -raymond-seen 1'),
        s('survive_again', 'La repites', 'Lo mismo, si se vuelve a ganar la canción.', 'Con el BAD ENDING 1 ya visto.'),
        s('survive_back', 'Vuelves sin cantar', 'Al entrar directamente desde el nodo, sin repetir la canción.', 'Con el BAD ENDING 1 ya visto.', '-raymond survive -raymond-phase 9 -power 200 -raymond-seen 1 -raymond-back'),
        s('survive_weak', 'No llevas bastantes estrellas', 'Detrás de cualquiera de las tres. Empieza el danmaku y es imposible: acaba en el BAD ENDING 1.', 'Con menos de 200 de star power.', '-raymond survive -raymond-phase 9 -power 0'),
        s('survive_strong', 'Llevas bastantes, pero hace trampas', 'Detrás de cualquiera de las tres. Le apaga las estrellas: acaba en el BAD ENDING 1 aunque se juegue bien.',
          'Con 200 o más, la primera vez. Es la condición escondida: cada final malo hay que verlo al menos una vez.', '-raymond survive -raymond-phase 9 -power 200'),
        s('survive_cheated', 'Ya no puede hacer trampas', 'Detrás de cualquiera de las tres. Este danmaku ya se puede ganar.', 'Con 200 o más y con el BAD ENDING 1 ya visto.', '-raymond survive -raymond-phase 9 -power 200 -raymond-seen 1'),
        s('survived', 'Has sobrevivido', 'Al ganar ese danmaku.', '', '-raymond survived'),
    ]),
    ('Final secreto: llegas maldito', [
        s('cursed', 'Llegas a Broken Reality con una maldición', 'Al entrar en el nodo del castillo de W13: no deja ni cantar. Lleva al SECRET BAD ENDING 5 y se vuelve al mapa, aún con la maldición.', 'Con cualquier maldición encima, la primera vez.',
          '-practice -overworld world13 -node castillo-bowser -cursed sick'),
        s('cursed_again', 'Vuelves a llegar maldito', 'En vez de la anterior.', 'Desde la segunda vez.'),
    ]),
    ('Final: Unbeatable y el código', [
        s('code', 'Has ganado la última canción', 'Al ganar Unbeatable.', 'La primera vez.', f'-raymond code -raymond-type KEY -power 400 -keys shutdown_note,{FINAL} -raymond-seen 12'),
        s('code_again', 'La repites', 'Al volver a ganar Unbeatable.', 'Con el BAD ENDING 2 o el 3 ya visto.'),
        s('code_back', 'Vuelves sin cantar', 'Al entrar directamente desde el nodo.', 'Con el BAD ENDING 2 o el 3 ya visto.', f'-raymond code -raymond-type KEY -power 400 -keys shutdown_note,{FINAL} -raymond-seen 12 -raymond-back'),
        s('code_nothing', 'No llevas el código', 'A continuación. Se queda tan contenta y todo sigue igual.', 'Sin la nota con el código (la da Hellbent).'),
        s('code_ask', 'Llevas el código', 'A continuación. Aparece el panel para escribirlo.', 'Con la nota del código.', f'-raymond code -power 400 -keys shutdown_note,{FINAL} -raymond-seen 12'),
        s('code_wrong', 'Código mal escrito', 'Una por cada intento fallido, en este orden; al acabarse, vuelve a la primera.', '', '', 'orden'),
        s('code_right', 'Código correcto', 'Al escribirlo bien. Empieza a apagarse hasta el 99 %.', '', f'-raymond code -raymond-type KEY -power 400 -keys shutdown_note,{FINAL} -raymond-seen 12'),
        s('code_missing', 'Te faltan sus cuatro objetos', 'El apagado se queda en el 99 % y no pasa nada. Lleva al BAD ENDING 2.', 'Si falta alguno: Heart Locket, Garfield\'s Plush, Yin-Yang Orb o Love Letter.',
          '-raymond code -raymond-type KEY -power 400 -keys shutdown_note,heart_locket -raymond-seen 1'),
        s('code_bluff', 'Los llevas, pero te engaña', 'El apagado se queda en el 99 %. Engaña al jugador para que los suelte: BAD ENDING 2.',
          'Con los cuatro, la primera vez. Es la condición escondida: cada final malo hay que verlo al menos una vez.', f'-raymond code -raymond-type KEY -power 400 -keys shutdown_note,{FINAL} -raymond-seen 1'),
        s('code_held', 'La sujetan', 'Los cuatro objetos la sujetan y empieza la última batalla.', 'Con los cuatro y con el BAD ENDING 2 ya visto.', f'-raymond code -raymond-type KEY -power 400 -keys shutdown_note,{FINAL} -raymond-seen 12'),
        s('battle_again', 'Vuelves a la última batalla', 'Al volver después de haberse salido a mitad de ella.', ''),
        s('song', 'Antes de You Are', 'Al ganar la última batalla. Después empieza You Are.', '', '-raymond song'),
    ]),
    ('Final: You Are', [
        s('drain', 'You Are, sin estrellas bastantes', 'En mitad de You Are, desde el minuto 4:00, mientras vacía la vida. Un rótulo rojo en la canción.', 'Con menos de 350 de star power.', '', 'primera', 'rotulo'),
        s('drain_cheat', 'You Are, con trampas', 'En mitad de You Are, desde el minuto 4:00, en vez de la anterior.', 'Con 350 o más, si todavía tiene pendiente hacer trampas (el final malo que falte por ver).', '', 'primera', 'rotulo'),
        s('game_over_youare', 'Mueres en You Are', 'En el game over de You Are, una por muerte y en este orden; después, al azar.', '', '', 'orden', caja='raymond'),
    ]),
    ('Final: la última charla', [
        s('talk', 'La última charla', 'Al ganar You Are. Solo su voz en negro. Al acabar aparece el botón SHUT DOWN.', '', f'-raymond talk -keys {FINAL},task_killer -raymond-seen 123'),
        s('talk_souls', 'Las seis almas te han hablado', 'Dentro de la última charla, justo antes de sus dos últimas frases.', 'Si han contestado las seis almas.', f'-raymond talk -power 400 -keys {FINAL},task_killer -raymond-seen 123 -souls-heard all'),
        s('talk_nothing', 'SHUT DOWN no hace nada', 'Al pulsar SHUT DOWN.', '', f'-raymond talk -keys {FINAL},task_killer -raymond-seen 123'),
        s('talk_killer', 'Sacas el TASK KILLER', 'A continuación. Aparece el botón END TASK. Es el camino del final bueno.', 'Con el TASK KILLER y los tres finales malos vistos.', f'-raymond talk -keys {FINAL},task_killer -raymond-seen 123'),
        s('talk_killer_again', 'Lo sacas otra vez', 'En vez de la anterior.', 'Si la vez pasada hizo trampas y el TASK KILLER salió «en uso».'),
        s('talk_locked', 'Lo sacas, pero hace trampas', 'En vez de las anteriores. Al pulsar END TASK sale «ACCESS DENIED».',
          'Con el TASK KILLER, la primera vez. Es la condición escondida: cada final malo hay que verlo al menos una vez.', f'-raymond talk -power 400 -keys {FINAL},task_killer -raymond-seen 12'),
        s('talk_in_use', '«En uso»', 'Después de «ACCESS DENIED». Lleva al BAD ENDING 3.', '', f'-raymond talk -power 400 -keys {FINAL},task_killer -raymond-seen 12'),
        s('talk_back', 'Vuelves con el TASK KILLER', 'Al volver desde el nodo de Unbeatable, sin repetir la charla.', 'Con el TASK KILLER.', f'-raymond talk -power 400 -keys {FINAL},task_killer -raymond-seen 123 -raymond-back'),
    ]),
    ('Los finales', [
        s('ending1', 'BAD ENDING 1, sus frases', 'Al perder el danmaku de Broken Reality, con una viñeta por frase, antes del rótulo.', 'Sin estrellas bastantes.', '-raymond ending1'),
        s('ending1_cheat', 'BAD ENDING 1, con trampas', 'En vez de la anterior.', 'Si había estrellas bastantes y le hizo trampas.'),
        s('ending1_card', 'BAD ENDING 1, el rótulo', 'Bajo la última viñeta: título, nombre del final, pista y la pista que sale si hizo trampas. Son siempre cuatro líneas.', '', '-raymond ending1', caja='rotulo'),
        s('ending2', 'BAD ENDING 2, sus frases', 'Al perder You Are, con una viñeta por frase, antes del rótulo.', 'Sin estrellas bastantes.', '-raymond ending2'),
        s('ending2_cheat', 'BAD ENDING 2, con trampas', 'En vez de la anterior.', 'Si lo tenía todo y le hizo trampas.'),
        s('ending2_keys', 'BAD ENDING 2, por los objetos', 'En vez de la anterior.', 'Si se llega desde el código y faltaba alguno de los cuatro objetos.'),
        s('ending2_card', 'BAD ENDING 2, el rótulo', 'Bajo la última viñeta: título, nombre del final, pista y la pista que sale si hizo trampas. Son siempre cuatro líneas.', '', '-raymond ending2', caja='rotulo'),
        s('ending3', 'BAD ENDING 3, sus frases', 'Tras la última charla, con una viñeta por frase, antes del rótulo.', 'Sin el TASK KILLER.', '-raymond ending3'),
        s('ending3_cheat', 'BAD ENDING 3, con trampas', 'En vez de la anterior.', 'Si llevaba el TASK KILLER y le hizo trampas («en uso»).'),
        s('ending3_card', 'BAD ENDING 3, el rótulo', 'Bajo la última viñeta: título, nombre del final, pista y la pista que sale si hizo trampas. Son siempre cuatro líneas.', '', '-raymond ending3', caja='rotulo'),
        s('ending4', 'SECRET BAD ENDING, Buggy', 'Al perder Star Gamble y decir que sí a GIVE UP?, con una viñeta por frase, antes del rótulo. Después BF vuelve a estar antes del puente.', 'Rendirse en Star Gamble.', '-raymond ending4'),
        s('ending4_card', 'SECRET BAD ENDING, Buggy, el rótulo', 'Bajo la última viñeta: título, nombre del final y pista. Son siempre tres líneas.', '', '-raymond ending4', caja='rotulo'),
        s('ending5', 'SECRET BAD ENDING, la maldición', 'Después de «Llegas a Broken Reality con una maldición», con una viñeta por frase, antes del rótulo.', '', '-raymond ending5'),
        s('ending5_card', 'SECRET BAD ENDING, la maldición, el rótulo', 'Bajo la última viñeta: título, nombre del final y pista. Son siempre tres líneas.', '', '-raymond ending5', caja='rotulo'),
        s('good_card', 'GOOD ENDING, el rótulo', 'Bajo la viñeta del final bueno: título, nombre y frase. Son siempre tres líneas.', '', '-raymond good', caja='rotulo'),
    ]),
]

# secciones de script.json con un numero fijo de lineas: no se pueden anadir ni borrar
FIJAS = {'ending1_card', 'ending2_card', 'ending3_card', 'ending4_card', 'ending5_card', 'good_card'}

# ---------------------------------------------------------------------------------------------- acts.json
ACTOS = [
    ('Cierras el juego a mitad', [
        s('cut', 'Se apagó de golpe', 'Al volver a abrir el juego, en vez de regañar.', 'Si el juego no se cerró bien: un corte de luz, un fallo o el Administrador de tareas.', '-raymond closed -raymond-phase 2 -left cut'),
        s('closed_2', 'La cierras otra vez', 'Al volver a abrir el juego, antes de seguir la escena.', 'La segunda vez que se cierra con ella hablando.'),
        s('closed_3', 'Y otra', 'Al volver a abrir el juego, antes de seguir la escena.', 'La tercera vez.'),
        s('closed_more', 'Y siempre', 'Al volver a abrir el juego, antes de seguir la escena. Una, sin repetir hasta decirlas todas.', 'Desde la cuarta vez.', '', 'azar'),
        s('closed_curse', 'Cerraste para librarte de la maldición', 'Al volver a abrir el juego. La maldición cae igual.', 'Si se cerró cuando ya la estaba anunciando.', '-raymond castle -raymond-world world8 -raymond-chats 7 -cast sick -left curse'),
        s('closed_seventh', 'Cerraste para que no cogiera la carta', 'Al volver a abrir el juego. La coge igual.', 'Si se cerró en la charla del séptimo castillo.', '-raymond castle -raymond-world world12 -raymond-chats 6 -left seventh'),
        s('finale_closed', 'Cerraste en su final', 'Al volver a abrir el juego, antes de seguir.', 'Si se cerró en Broken Reality, el código, la última batalla o antes de You Are.', '-raymond song -left finale'),
        s('talk_closed', 'Cerraste en la última charla', 'Al volver a abrir el juego, solo su voz, antes de repetir la última charla.', ''),
        s('left_song', 'Te fuiste a mitad de una canción', 'Viene de visita al abrir el juego. Una, sin repetir hasta decirlas todas.', 'Si se cerró el juego en una canción del mapa: la primera vez siempre y después una de cada tres.',
          '-raymond visit -raymond-phase 9 -left song:Weathergirl', 'azar', 'visita'),
        s('left_fight', 'Te fuiste a mitad de un danmaku', 'Viene de visita al abrir el juego.', 'Si se cerró el juego en un danmaku: la primera vez siempre y después una de cada tres.', '-raymond visit -raymond-phase 9 -left fight', 'azar', 'visita'),
        s('left_visit', 'Le cerraste la puerta', 'Vuelve a visitar al abrir el juego.', 'Si se cerró durante una visita suya, la primera vez.', '', caja='visita'),
        s('left_visit_again', 'Le cerraste la puerta otra vez', 'Vuelve a visitar al abrir el juego.', 'Desde la segunda vez.', '', caja='visita'),
        s('left_fire', 'Cerraste mientras ardía W13', 'Viene de visita al abrir el juego. El evento se repetirá.', 'Si se cerró durante el incendio de W13.', '', caja='visita'),
        s('box_closed_shop', 'Cierras su programa (Key Card)', 'En el momento, mientras espera la Key Card.', '', '', 'primera', 'opciones'),
        s('box_closed_code', 'Cierras su programa (código)', 'En el momento, mientras espera el código que la apaga.', '', '', 'primera'),
    ]),
    ('Primera sesión', [
        s('intro_before', 'Se acuerda de otra partida', 'Al empezar una partida nueva, antes de presentarse: finge que no conoce al jugador.', 'Si su carpeta sigue en Documentos de una partida anterior.', '-raymond start -left before'),
    ]),
    ('Tocas sus archivos', [
        s('folder_deleted', 'Borras la carpeta entera', 'Al abrir el juego, en vez de la intro. Vuelve todo menos las cartas.', '', '-practice -raymond-phase 9 -title -intro-seen -files -file-chat folder_deleted', caja='archivos'),
        s('all_deleted', 'Borras a todos menos a ella', 'Al abrir el juego, en vez de la intro.', '', '-practice -raymond-phase 9 -title -intro-seen -files -file-chat all_deleted', caja='archivos'),
        s('raymond_deleted_again', 'La borras otra vez', 'Al abrir el juego, en vez de la intro.', 'Desde la segunda vez que se borra su archivo.', '-practice -raymond-phase 9 -title -intro-seen -files -file-chat raymond_deleted_again', caja='archivos'),
        s('file_edited', 'Escribes en su archivo', 'En el mapa, con BF parado. Lee lo escrito ({WORDS}) y lo deja como estaba.', '', '-practice -raymond-phase 9 -overworld world2 -act file_edited'),
        s('file_erased', 'Le borras una parte', 'En el mapa, con BF parado.', 'Si a su archivo le falta texto en vez de sobrarle.', '-practice -raymond-phase 9 -overworld world2 -act file_erased'),
        s('copied', 'Haces una copia de ella', 'En el mapa, con BF parado.', 'Si hay otra copia de raymond.ray.', '-practice -raymond-phase 9 -overworld world2 -act copied'),
        s('gift', 'Dejas algo en su carpeta', 'En el mapa, con BF parado. No lo abre ni lo nombra.', '', '-practice -raymond-phase 9 -overworld world2 -act gift'),
        s('letters_gone', 'Tiras sus cartas', 'En el mapa, con BF parado. {MISSING} son las que faltan.', 'Si se borran las cartas que deja en los castillos.', '-practice -raymond-phase 9 -overworld world2 -act letters_gone'),
        s('shop_gone', 'Tiras su programa', 'En el mapa, con BF parado. Lo vuelve a poner.', 'Si desaparece OfferingBox.exe (o lo aparta el antivirus).', '-practice -raymond-phase 9 -overworld world2 -act shop_gone'),
        s('desk_clean', 'Recoges el escritorio', 'En el mapa, con BF parado. Una vez.', 'Si se borran las notas que dejó en el escritorio.', '-practice -raymond-phase 9 -overworld world2 -act desk_clean'),
        s('picture_gone', 'Quitas su fondo de pantalla', 'En el mapa, con BF parado. Una vez.', 'Si se cambia el fondo que puso ella.', '-practice -raymond-phase 9 -overworld world2 -act picture_gone'),
        s('undone', 'Usas UNDO_EVERYTHING', 'En el mapa, con BF parado.', 'Si se ejecuta UNDO_EVERYTHING.bat cuando ya había tocado algo.', '-practice -raymond-phase 9 -overworld world2 -act undone'),
        s('undone_early', 'Lo usas antes de tiempo', 'En el mapa, con BF parado.', 'Si se ejecuta antes de que ella haya tocado nada.', '-practice -raymond-phase 9 -overworld world2 -act undone_early'),
        s('steam_back', 'Vuelves a abrir Steam', 'En el mapa, con BF parado. Una vez.', 'Si Steam vuelve a estar abierto después de que lo cerrara.', '-practice -raymond-phase 9 -overworld world2 -act steam_back'),
    ]),
]

# acts.json, uno por tendero: clave -> (titulo, cuando, condicion)
ACTOS_TIENDA = {
    'shop_left': ('Cerraste el juego en su tienda', 'Al volver a entrar en su tienda, en vez del saludo.', 'Si se cerró el juego dentro. Una sola vez.'),
    'shop_ran': ('Huiste de su reto', 'Al volver a entrar en su tienda, en vez del saludo.', 'Si se cerró el juego en mitad de su duelo o de su quiz. Una sola vez.'),
    'shop_edited': ('Escribiste en su archivo', 'Al volver a entrar en su tienda, en vez del saludo.', 'Si se ha cambiado el texto de su archivo.'),
    'shop_again': ('Borraste su archivo otra vez', 'Al volver a entrar en su tienda, en vez del saludo.', 'Desde la segunda vez que se borra su archivo.'),
}
CHARLA_OTRA_VEZ = ('Cerraste en mitad de una charla de archivos', 'Al volver a abrir el juego: si es quien recibe, lo dice antes de repetir la charla.', 'Si se cerró el juego en mitad de una charla entre dos archivos.')

# ---------------------------------------------------------------------------------------------- mischief.json
# la carrera del final de Hakurei II (data/raymond/marisa.json)
MARISA = [
    s('race_challenge', 'Marisa te reta', 'Después de Raymond, al llegar a la puerta: le salen alas, se va volando y cae Marisa del cielo. Al acabar empieza la carrera. Cada frase puede llevar una postura: idle, front, back, up, duck o point.',
      'Una vez por visita al nivel: al caer o perder no se repite.', '-practice -platform hakurei -platform-race scene', caja='voz'),
    s('race_lost', 'Marisa gana la carrera', 'Ya con la puerta aplastada. Una sola frase, que pasa sola al segundo y medio, y se vuelve a la salida.', 'Cada vez que ella llega antes. No repite hasta que las ha dicho todas.',
      '-practice -platform hakurei -platform-race', 'azar', 'voz'),
]

# lo que hace Raymond en los castillos de plataformas (data/raymond/castles.json): de momento solo en los niveles de prueba
CASTILLOS = [
    s('engine', 'Enciende las trampas', 'The Uprising, cuando esté su nivel: colgada de la cuerda del motor, antes de tirar.', 'Una vez por partida.', '-practice -platform test_engine', caja='voz'),
    s('fire', 'El incendio', 'Cataclysm, cuando esté su nivel: antes de tirar la antorcha.', 'Una vez por partida.', '-practice -platform test_fire', caja='voz'),
    s('bridge', 'Corta el puente', 'World of Chaos, cuando esté su nivel: al otro lado del puente, antes de cortarlo.', 'Una vez por partida.', '-practice -platform test_bridge', caja='voz'),
]

TRAVESURAS = [
    s('desktop_lines', 'Te decora el escritorio', 'Al final de la charla del castillo de W5: deja diez notas en el escritorio.', 'Una vez por partida.', '-raymond castle -raymond-world world5 -raymond-chats 4 -pranks'),
    s('desktop_done', 'Te decora el escritorio (sin usar)', 'No sale: ningún archivo del código la pide.', 'Sin usar.'),
    s('wallpaper_lines', 'Te cambia el fondo', 'Al final de la caída del puente de W12.', 'Una vez por partida.', '-raymond fall -pranks'),
    s('steam_closed', 'Te cierra Steam', 'La primera vez que se entra en W14, en el mapa.', 'Si Steam está abierto y sin ningún juego en marcha.', '-practice -raymond-phase 9 -overworld world14 -pranks -steam on'),
    s('steam_off', 'Steam ya estaba cerrado', 'La primera vez que se entra en W14, en el mapa.', 'Si Steam está cerrado.', '-practice -raymond-phase 9 -overworld world14 -pranks -steam off'),
    s('steam_game', 'Tienes un juego de Steam abierto', 'La primera vez que se entra en W14, en el mapa. No lo cierra: se burla de {GAME}.', 'Si hay un juego de Steam en marcha.', '-practice -raymond-phase 9 -overworld world14 -pranks -steam Goose_Game'),
    s('steam_game_unknown', 'Un juego que no reconoce', 'La primera vez que se entra en W14, en el mapa.', 'Si hay un juego de Steam en marcha pero no puede saber cuál.'),
]

# ---------------------------------------------------------------------------------------------- tiendas: `lines` de cada JSON
# clave -> (momento, titulo, cuando, condicion, modo)
TIENDA = {
    'keepsake': ('Al entrar', 'Reconoce su objeto', 'Al entrar llevando su key item, en vez del saludo (en la primera visita, después de presentarse).', 'Una sola vez.', 'seguidas'),
    'offer': ('Menú principal', '¿Qué quieres?', 'Con el menú principal delante, al llegar.', 'Sin maldiciones encima.', 'azar'),
    'offer_cursed': ('Menú principal', 'Vas maldito y puede quitarla', 'En vez de la anterior.', 'Si se lleva una maldición de las que quita.', 'azar'),
    'offer_smell': ('Menú principal', 'Vas maldito y no puede quitarla', 'En vez de la anterior.', 'Si solo se llevan maldiciones que quita otro.', 'azar'),
    'idle': ('Menú principal', 'Vuelves al menú', 'Al volver al menú principal desde otra lista.', '', 'azar'),
    'leave': ('Menú principal', 'Se despide', 'Al elegir LEAVE.', '', 'azar'),
    'buy': ('Comprar', 'Mientras miras lo que vende', 'Al abrir BUY.', '', 'azar'),
    'nothing': ('Vender', 'No llevas nada', 'Al abrir SELL.', 'Con la bolsa vacía.', 'azar'),
    'not_yet': ('Comprar', 'Te falta star power', 'Al elegir algo que pide más star power del que se tiene.', '', 'azar'),
    'poor': ('Comprar', 'No te llega la EXP', 'Al elegir algo sin EXP bastante.', '', 'azar'),
    'full': ('Comprar', 'Bolsa llena', 'Al comprar sin sitio en la bolsa. Ofrece vender algo.', '', 'azar'),
    'bought': ('Comprar', 'Has comprado algo', 'Al pagar.', '', 'azar'),
    'bought_glitched': ('Comprar', 'Has comprado el objeto glitcheado', 'Al pagar el objeto glitcheado: cuenta para qué sirve el TASK KILLER.', '', 'seguidas'),
    'sell': ('Vender', 'Mientras miras qué vender', 'Al abrir SELL.', '', 'azar'),
    'pure': ('Rezar', 'No llevas ninguna maldición', 'Al abrir PRAY.', 'Si ya ha caído alguna alguna vez, pero ahora no se lleva ninguna.', 'azar'),
    'ask_sell': ('Vender', '¿Seguro que lo vendes?', 'Antes de vender algo.', '', 'azar'),
    'sold': ('Vender', 'Has vendido algo', 'Al vender.', '', 'azar'),
    'pray': ('Rezar', 'Mientras eliges qué quitar', 'Al abrir PRAY.', 'Si se lleva alguna maldición de las que quita.', 'azar'),
    'pray_none': ('Rezar', 'No tiene nada que quitarte', 'Al abrir PRAY, o al elegir una maldición que no es de las suyas.', 'Si no se lleva ninguna de las que quita.', 'azar'),
    'pray_first': ('Rezar', 'Primero hay que ganarse su ayuda', 'Al pedirle que quite una maldición. Lleva a su reto.', 'Si todavía no se ha superado su reto.', 'seguidas'),
    'ask_pray': ('Rezar', '¿Seguro que rezas?', 'Antes de pagar por quitar una maldición.', '', 'azar'),
    'poor_pray': ('Rezar', 'No te llega para rezar', 'Al elegir una maldición sin EXP bastante.', '', 'azar'),
    'prayed': ('Rezar', 'Una menos', 'Al quitar una maldición.', 'Si todavía queda alguna.', 'azar'),
    'prayed_all': ('Rezar', 'Limpio del todo', 'Al quitar una maldición.', 'Si era la última.', 'azar'),
    'talk': ('Hablar', 'Mientras eliges tema', 'Al abrir TALK.', '', 'azar'),
    'hints_further': ('Hablar', 'Pistas: más adelante', 'Al pedirle una pista.', 'Si le quedan, pero de mundos a los que aún no se ha llegado.', 'azar'),
    'hints_none': ('Hablar', 'Pistas: no quedan', 'Al pedirle una pista.', 'Si ya las ha dado todas.', 'azar'),
    'challenge': ('Su reto', 'Propone el reto', 'La segunda vez que se entra (o antes, si se lleva una maldición de las suyas).', 'La primera vez que lo propone.', 'seguidas'),
    'songs': ('Su reto', 'Te faltan canciones', 'Al ir a hacer el quiz.', 'Con menos de 8 canciones de Vocaloid ganadas.', 'azar'),
    'quiz': ('Su reto', 'Ya puedes hacer el quiz', 'Al ir a hacer el quiz, la primera vez que ya se puede. {DONE} son las canciones ganadas.', 'Con 8 canciones de Vocaloid o más.', 'seguidas'),
    'ask_duel': ('Su reto', '¿Aceptas?', 'Al ofrecer el reto, con las dos opciones delante.', '', 'azar'),
    'refused': ('Su reto', 'Dices que no', 'Al rechazar el reto.', '', 'azar'),
    'won': ('Su reto', 'Le has ganado', 'Al volver a la tienda después de ganar su reto.', '', 'seguidas'),
    'lost': ('Su reto', 'Has perdido', 'Al volver a la tienda después de perder o de salirse del reto.', '', 'seguidas'),
    'seven_first': ('El octavo candado', 'Todavía te faltan candados', 'Al entrar en su tienda de W3, en vez del saludo.', 'Con los candados del TASK KILLER empezados y menos de siete resueltos.', 'seguidas'),
    'help': ('El octavo candado', 'Te ayuda', 'Al entrar en su tienda de W3 con siete candados resueltos, en vez del saludo.', '', 'seguidas'),
    'turning': ('El octavo candado', 'Gira los anillos', 'Mientras el jugador aguanta el candado en el programa.', '', 'azar'),
    'held': ('El octavo candado', 'Aguantas bien', 'Mientras el jugador aguanta el candado en el programa, en vez de la anterior.', '', 'azar'),
    'alone': ('El octavo candado', 'Sin el programa', 'En vez de girar los anillos con el jugador.', 'Si el programa no se abre o se cierra: la historia sigue sola.', 'seguidas'),
    'deserted': ('El octavo candado', 'La tienda de W3, vacía', 'Al entrar en la tienda de W3 cuando Raymond ya lo ha echado. Es un texto, no habla nadie.', '', 'seguidas'),
    'second_half': ('El octavo candado', 'La otra mitad', 'La primera vez que se entra en su tienda de W0: dice las tres filas que faltan.', '', 'seguidas'),
    'five_names': ('El octavo candado', 'Los cinco nombres', 'A continuación de la anterior.', '', 'seguidas'),
}
MOMENTOS_TIENDA = ['Al entrar', 'Menú principal', 'Hablar', 'Comprar', 'Vender', 'Rezar', 'Su reto', 'El octavo candado']
DUENOS = {'gaster': 'Gaster', 'femme': 'Infemme', 'tetoling': 'Tetoling', 'phanes': 'Spongephanes'}
# archivo -> (dueno, mundo, se usa)
TIENDAS = {'gaster_w3': ('gaster', 'W3', True), 'gaster_w0': ('gaster', 'W0', True), 'gaster_w5': ('femme', 'W5', True), 'gaster_w6': ('tetoling', 'W6', True), 'gaster_w8': ('phanes', 'W8', True),
           'gaster_w1': ('gaster', 'W1', False), 'gaster_w2': ('gaster', 'W2', False), 'gaster_w4': ('gaster', 'W4', False)}
ROTULOS = {  # `words` de cada tienda: donde sale
    'buy': 'Bajo BUY, en el menú', 'sell': 'Bajo SELL, en el menú', 'pray': 'Bajo PRAY, en el menú', 'talk': 'Bajo TALK, en el menú', 'leave': 'Bajo LEAVE, en el menú',
    'cheap': 'Al comprar algo que le gusta (más barato)', 'dear': 'Al comprar algo que no le gusta (más caro)', 'wants': 'Al vender algo que quiere', 'dislikes': 'Al vender algo que no quiere',
    'sell_on': 'Al vender algo que se lleva puesto', 'sell_unique': 'Al vender algo que no se repite', 'sell_again': 'Al vender, para confirmar',
    'not_mine': 'En PRAY, junto a una maldición que no quita', 'ask': 'En PRAY, a quién hay que ir por esa maldición', 'no': 'La opción «no»', 'yes': 'La opción «sí»', 'no_back': 'La opción de volver',
    'yes_sell': 'Con la bolsa llena, ir a vender', 'hints': 'El tema de las pistas, en TALK', 'buy_it': 'Título de «¿lo compras?»', 'sell_it': 'Título de «¿lo vendes?»',
    'pray_it': 'Título de «¿rezas?»', 'full': 'Título de «bolsa llena»', 'duel_title': 'Título del reto', 'duel_name': 'Nombre del reto', 'duel_no': 'Rechazar el reto',
    'duel_yes': 'Aceptar el reto', 'challenge': 'El tema del reto, en TALK', 'challenge_text': 'Bajo el tema del reto, en TALK',
}
QUIZ = {'ask': ('Hace una pregunta', 'Con cada pregunta que no lleva comentario propio.', 'azar'), 'right': ('Aciertas', 'Al acertar una pregunta.', 'azar'), 'wrong': ('Fallas', 'Al fallar una pregunta.', 'azar'),
        'won': ('Apruebas', 'Al acabar el quiz con cuatro bien o más.', 'azar'), 'lost': ('Suspendes', 'Al acabar el quiz con menos de cuatro bien.', 'azar')}

# ---------------------------------------------------------------------------------------------- creditos largos (staff_roll.json)
CREDITOS = [
    s('intro', 'Primeros nombres', 'Al empezar los créditos largos, que salen tras cualquier final. «=» es un título, «*» una nota pequeña, «!» lo dice Raymond y una línea vacía es un hueco.', 'Lo de «!» no sale en el final bueno.', '-practice -credits 1'),
    s('tail', 'Últimos nombres', 'Detrás de las canciones de todos los mundos.', 'Lo de «!» no sale en el final bueno.', '-practice -credits 1'),
    s('bad', 'La carta de los finales malos', 'Al final de los créditos: la escribe Raymond.', 'Tras un final malo. El párrafo de {DIED} solo sale con dos muertes o más.', '-practice -credits 1'),
    s('each', 'El párrafo de cada final malo', 'Dentro de esa carta, en su sitio: el primero en el BAD ENDING 1, el segundo en el 2 y el tercero en el 3. Son siempre tres.', '', '-practice -credits 2'),
    s('good', 'La carta del final bueno', 'Al final de los créditos: la que dejó escrita Raymond.', 'Tras el final bueno.', '-practice -credits 4'),
]
CREDITOS_FIJOS = {'each'}
CREDITOS_SUELTOS = [('greeting', 'El saludo, con su nombre'), ('greetingNoName', 'El saludo, si no hay nombre'), ('once', 'El párrafo de las muertes, si murió una vez o ninguna'), ('end', 'Penúltima línea'),
                    ('thanks', 'Última línea'), ('soon', 'Debajo (solo en los malos)')]

# ---------------------------------------------------------------------------------------------- danmaku
JEFAS = {1: 'Suwako', 2: 'Satori', 3: 'Cirno', 4: 'Rin', 5: 'Sakuya', 6: 'Youmu', 7: 'Alice', 8: 'Nitori', 9: 'Aya', 10: 'Sanae', 11: 'Yuyuko', 12: 'Kaguya', 13: 'Utsuho', 14: 'Remilia'}
DANMAKU_CAMPOS = [('place', 'El sitio, en su rótulo'), ('subtitle', 'Bajo el título de la fase'), ('intro', 'La frase de entrada'), ('name', 'Nombre de la jefa'), ('epithet', 'Su apodo'), ('notice', 'Aviso al empezar'), ('rearmed', 'Aviso al recuperar los disparos')]

# ---------------------------------------------------------------------------------------------- almas (codes.json)
ALMAS = {'patience': 'Paciencia', 'kindness': 'Amabilidad', 'integrity': 'Integridad', 'perseverance': 'Perseverancia', 'bravery': 'Valentía', 'justice': 'Justicia'}

# ---------------------------------------------------------------------------------------------- escrito en el codigo: solo lectura
# (grupo, momento, titulo, quien habla, cuando, condicion, archivo .hx, que textos, para verlo). `que`: ver sacar_del_codigo en tools/dialogos.py
CODIGO = [
    ('mapa', 'Eventos del mapa', 'La cereza', 'femme', 'En W5, al ir de Prey al bar: el mundo se tambalea y la mano de Infemme levanta a BF creyendo que es una cereza.', 'Una sola vez.', 'objects/events/CherryHand.hx', 'for', '-practice -overworld world5 -event w5'),
    ('mapa', 'Eventos del mapa', 'Código de vestimenta', 'tetoling', 'En W6, al ir de Bad Apple a la tienda: Tetoling pone taladros a los árboles, al castillo y a BF.', 'Una sola vez.', 'objects/events/DressCode.hx', 'line', '-practice -overworld world6 -event w6'),
    ('mapa', 'Eventos del mapa', 'Los decorados', 'phanes', 'En W8, al pasar de Larping the Rooms: las palmeras caen como cartón, Spongephanes grita y todo se levanta.', 'Una sola vez.', 'objects/events/CardboardSet.hx', 'for', '-practice -overworld world8 -event w8'),
    ('almas', 'Lo que contestan', 'La voz se corta', 'alma', 'Al volver al mapa después de ganar una canción en SOUL.', 'Si se fallaron más de 5 flechas negras.', 'substates/SoulTalkSubState.hx', 'lista:lines = lost', ''),
    ('resto', 'Avisos', 'BEFORE YOU START', 'nadie', 'Antes que nada, la primera vez que se abre el juego: aceptar o cerrar.', 'Una sola vez.', 'states/NoticeState.hx', 'lista:TEXT', '-practice -title -notice'),
    ('resto', 'Tutoriales del mapa', 'Los once tutoriales', 'nadie', 'En el mapa, cada uno la primera vez que hace falta (el mapa, estrellas, cartas, objetos, castillos, maldiciones, tiendas, key items, lista de niveles, remixes y mapa del mundo). Se releen en HELP.', '', 'substates/OverworldTutorialSubState.hx', 'casos', '-practice -overworld world1 -tutorial 1'),
    ('resto', 'Tutoriales del mapa', 'Lo que dice HELP de cada uno', 'nadie', 'En el inventario del mapa, en HELP, al pasar por cada tutorial ya visto.', '', 'substates/OverworldTutorialSubState.hx', 'lista:ABOUT', ''),
]
PAGINAS = [
    ('La web de Raymond', 'raymond', 'Al abrir su tienda desde el juego: portada, tarjetas, ayuda, galería, libro de visitas y «about us».', 'art/raymond/shop.html'),
    ('Los ocho candados', 'gaster', 'Al resolver los candados del TASK KILLER, dentro del programa de Raymond.', 'art/raymond/arg.html'),
    ('build_ritual.txt y las hojas rotas', 'gaster', 'Los archivos que aparecen en VERY_IMPORTANT_STUFF al escribir el código ARG_SYBER.', 'source/backend/TaskKiller.hx'),
]

# campos que no son dialogos, para que la comprobacion no los eche en falta
IGNORAR = {'staff_roll.json': {'_', 'offMap', 'raymond'}, 'mischief.json': {'mark', 'desktop'}, 'acts.json': {'chat_again'}, 'characters.json': {'files', 'back', 'shop', 'raymond_deleted', 'host', 'guest', 'chats'},
           'tienda': {'owner', 'base', 'music', 'volume', 'first', 'return', 'talk', 'lines', 'words', 'items'}}

# lo que hace cada accion que puede llevar una frase
ACCIONES = {
    'known': 'desde aquí la pestaña pone «Raymond» y el juego recuerda que os conocéis', 'folder': 'crea su carpeta con el archivo de la tarjeta', 'laugh_on': 'empieza a reírse', 'laugh_off': 'deja de reírse',
    'stakes': 'saca el cartel THE STAKES', 'stake_card': 'añade la tarjeta al cartel', 'stake_ram': 'añade la RAM al cartel', 'stake_soul': 'añade el alma al cartel', 'stakes_off': 'quita el cartel',
    'double': 'saca el cartel del doble o nada', 'stake_win': 'añade lo que se gana', 'stake_lose': 'añade lo que se pierde', 'soul_red': 'enseña el alma del jugador', 'soul_six': 'enseña las seis almas',
    'souls_off': 'esconde las almas', 'open_shop': 'abre su web', 'note': 'deja la carta en su carpeta', 'close_box': 'cierra la ventana de los candados', 'curse': 'enseña la maldición que cae',
    'curse_off': 'quita la ficha de la maldición', 'snatch': 'alarga la mano y se queda con la carta', 'desktop': 'deja las notas en el escritorio', 'steam': 'cierra Steam', 'cast': 'desde aquí la maldición ya cae aunque se cierre el juego',
    'idle': 'se queda de perfil, mirando a BF', 'front': 'mira hacia la pantalla', 'back': 'se pone de espaldas', 'up': 'mira hacia arriba', 'point': 'señala (Marisa)', 'duck': 'se agacha',
}

# los huecos: que ponen y lo mas largo que pueden llegar a ser (para medir si cabe)
HUECOS = {
    'PLAYER': ('el nombre del jugador', 'MMMMMMMMMMMM'), 'PCNAME': ('el nombre de la cuenta de Windows', 'Christopher'), 'TIME': ('la hora', '12:59 AM'), 'RAM': ('la RAM del PC', '128'), 'TRIES': ('veces que ha muerto en sus canciones', '999'),
    'N': ('tarjetas equivocadas', '99'), 'DAYS': ('días sin abrir el juego', '365'), 'FOLDER': ('dónde está su carpeta', 'Right next to the game.'), 'SCROLL': ('Upscroll o Downscroll', 'Downscroll'), 'STARS': ('el star power', '420'),
    'CASTLES': ('castillos finales superados', '14'), 'PLACE': ('el nombre del mundo', "Night Sparrow's Woods"), 'CARD': ('el color de la carta que se queda', 'orange'), 'CURSES': ('cuántas maldiciones lleva', '8'),
    'HAVE': ('cuántos de los cuatro objetos lleva', '3'), 'SONG': ('la canción que dejó a medias', "It's Complicated (Sayori Mix)"), 'WORDS': ('lo que ha escrito en el archivo', 'lo que haya escrito, recortado'), 'MISSING': ('cartas que faltan', '14'),
    'CLOSED': ('veces que ha cerrado el juego', '99'), 'DELETED': ('veces que la ha borrado', '99'), 'GAME': ('el juego de Steam abierto', 'Goose Game'), 'ITEM': ('el objeto', 'Two-Faced Coin'), 'PRICE': ('el precio', '6767'),
    'QTY': ('cuántos', '8'), 'WHO': ('quién quita esa maldición', 'Spongephanes'), 'DONE': ('canciones de Vocaloid ganadas', '7'), 'NEED': ('las que hacen falta', '8'),
}
