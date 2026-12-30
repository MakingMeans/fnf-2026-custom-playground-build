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
    ('Lo que dice de cada castillo', [
        s(f'castle_at_world{n}', f'{lugar}: {jefa}', f'Dentro de la charla de ese castillo (sea el número que sea): tras su '
          'primera frase (en la 2.ª, 4.ª, 6.ª, 7.ª y 8.ª charla, tras la segunda).', f'Si el castillo que se acaba de ganar es el de W{n}: {jefa}, con {cancion}.',
          f'-raymond castle -raymond-world world{n} -raymond-chats {n - 1}')
        for n, (lugar, jefa, cancion) in enumerate([('W1', 'Suwako', 'No Party'), ('W2', 'Satori', 'Flintstone'), ('W3', 'Cirno', 'Avulsion'), ('W4', 'Rin', 'Paranoia'),
          ('W5', 'Sakuya', 'Found You'), ('W6', 'Youmu', 'Mondaylovania'), ('W7', 'Alice', 'Silly Billy'), ('W8', 'Nitori', 'Rempalago'), ('W9', 'Aya', 'Terminated'),
          ('W10', 'Sanae', 'SteamUnlocked'), ('W11', 'Yuyuko', 'Bonetravaganza'), ('W12', 'Kaguya', 'Trick or Trouble'), ('W13', 'Utsuho', 'Let There Be Light'),
          ('W14', 'Remilia', 'Triple Trouble')], 1)
    ] + [
        s('castle_touhou', 'Por qué guardan los castillos', 'En la charla del segundo castillo que se gane, sea cual sea, detrás de lo que dice de él.', 'Una sola vez.', '-raymond castle -raymond-world world2 -raymond-chats 1'),
    ]),
    ('Cartas que deja en su carpeta', [
        s(f'note_{n}', f'Carta {n}', f'El archivo de texto que deja en VERY_IMPORTANT_STUFF con la charla del {n}.º castillo. La primera línea es el nombre del archivo.',
          'Si no puede saber un dato del PC (por ejemplo {DOWNLOADS}), esa línea no se escribe.', '', 'seguidas', 'archivo') for n in range(1, 15)
    ]),
    ('Séptimo castillo', [
        s('seventh', 'Se apaga la luz', 'Tras la charla del séptimo castillo, antes del susto.', '', '-raymond castle -raymond-world world12 -raymond-chats 6'),
        s('seventh_card', 'Se queda tu carta', 'Después del susto, solo su voz.', 'Si se tiene alguna carta: se lleva la que más se ha usado.', '-raymond castle -raymond-world world12 -raymond-chats 6'),
        s('seventh_none', 'No tienes ni una carta', 'Después del susto, solo su voz.', 'Si no se tiene ninguna carta. Después vuelve la luz y cae otra maldición, como en los demás castillos.'),
    ]),
    ('Maldiciones', [
        s('curse_first', 'Tu primera maldición', 'Detrás de la charla de un castillo, desde el cuarto.', 'La primera vez. Es siempre Blind.', '-raymond castle -raymond-world world5 -raymond-chats 4'),
        s('curse_again', 'Otra maldición', 'Detrás de la charla de cada castillo, desde el cuarto: siempre cae una que no se lleve ya.', 'Las demás veces.', '', 'azar'),
    ] + [
        s(f'curse_{c}', f'Te cae: {n}', f'Justo después de anunciarla, cuando toca {n} ({que}).', '', f'-raymond castle -raymond-world world5 -raymond-chats 4 -cast {c}', 'azar')
        if c != 'robbed' else
        s('curse_robbed', 'Te cae: Robbed', 'Justo después de anunciarla, cuando toca Robbed (se queda una carta). Desde el séptimo castillo.', 'También en el primer castillo al que se llega si el séptimo se pasó sin que se llevara ninguna.', '-raymond castle -raymond-world world8 -raymond-chats 7 -cast robbed -equip red -cards all', 'azar')
        for c, n, que in [('blind', 'Blind', 'no se ve la barra de vida'), ('robbed', 'Robbed', ''), ('sick', 'Sick', 'la vida se va sola'), ('hasty', 'Hasty', 'las notas van más rápido'),
                          ('beggar', 'Beggar', 'no se pueden usar objetos'), ('injured', 'Injured', 'se empieza con poca vida'), ('indebted', 'Indebted', 'cada fallo cuesta EXP'),
                          ('wicked', 'Wicked', 'el scroll se da la vuelta'), ('deaf', 'Deaf', 'no se oyen las voces')]
    ] + [
        s('curse_help', 'Cómo se quita', 'Detrás de la primera maldición. Sale una de estas.', 'Solo la primera vez.', '-raymond castle -raymond-world world5 -raymond-chats 4', 'azar'),
        s('curse_bye', 'Se despide', 'Detrás de las demás maldiciones.', '', '', 'azar'),
        s('curse_full', 'Ya las tienes todas', 'Detrás de la charla, en vez de maldecirte.', 'Solo si se llevan puestas todas las maldiciones a la vez.'),
    ]),
    ('Se da cuenta de que vas maldito', [
        s(f'cursed_{c}', f'Llevas {n}', 'Al empezar la charla de un castillo, antes que nada.', f'Si se llega con {n} encima (y con una o dos maldiciones como mucho).', '', 'azar')
        for c, n in [('blind', 'Blind'), ('robbed', 'Robbed'), ('sick', 'Sick'), ('hasty', 'Hasty'), ('beggar', 'Beggar'), ('injured', 'Injured'), ('indebted', 'Indebted'), ('wicked', 'Wicked'), ('deaf', 'Deaf')]
    ] + [
        s('cursed_many', 'Llevas tres o más', 'Al empezar la charla de un castillo, en vez de las anteriores.', 'Con tres maldiciones o más encima.', '', 'azar'),
    ]),
    ('Te quita la pantalla completa y el idioma', [
        s('lang_first', 'Intentas cambiar el idioma', 'Al elegir en Opciones un idioma que no sea el inglés, la primera vez. No deja, y la lista vuelve al inglés. {LANGUAGE} es el que se ha elegido, en inglés.', 'Las amenazas de después de estas son las mismas que las de la pantalla completa.', '-practice -raymond-phase 9 -options language'),
        s('lang_again', 'Pruebas con otro idioma', 'De la segunda a la quinta vez que se intenta, una cada vez y en este orden.', '', '', 'orden'),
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
        s('world_fire', 'Se harta de que llegues tan lejos', 'En W13, al ir hacia Thermal Shock, con el volcán apagado: habla ella, sin dibujo ni nombre: solo el color de su letra y su voz. Al acabar empieza el fuego.',
          'Una sola vez, después de la caída del puente.', '-practice -overworld world13 -event ray', caja='casa'),
        s('world_fire_isle', 'Entras por la estrella, sin el incendio', 'En W13, si se llega por el Star Road y se va de la estrella a Fate - Gotta Go con el volcán apagado: cree que haces trampa. Va en vez de «Se harta de que llegues tan lejos»; después, el mismo fuego.',
          'Una sola vez, y solo si el incendio no ha pasado aún.', '-practice -overworld world13 -event ray -event-isle', caja='casa'),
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
        s('house_souls', 'Las almas y las flechas negras', 'En el mismo sitio, detrás de «La luz de casa»: en qué canciones hay un alma y flechas negras.',
          'Con la carta negra. Si se consigue después de haber visto la luz, al volver a pasar por ahí: atardece otra vez y dice solo esto. Una sola vez.', '-practice -overworld world1 -event w1-souls -cards black', caja='casa'),
    ]),
    ('Entre Fate y Gotta Go (W13)', [
        s('fate_troll', 'No te escapas de esta', 'Al ganar Fate por primera vez en su castillo de W13, sobre el falso pantallazo azul: solo el cuadro de texto, sin ella. Detrás va «La primera vez, detrás». Al cerrarlo suena la vida extra de Touhou, la cuenta sube y empieza Gotta Go.',
          'Solo la primera vez; en Freeplay no sale.', '-practice -song fate -level world13::castillo-isla -at 262 -botplay', caja='voz'),
        s('fate_first', 'La primera vez, detrás', 'Seguido de «No te escapas de esta».', 'Solo la primera vez.', '-practice -song fate -level world13::castillo-isla -at 262 -botplay', caja='voz'),
        s('fate_closed', 'La última vez cerraste el juego ahí', 'En ese mismo sitio, al volver a ganar Fate.', 'Si se cerró el juego con su cuadro delante.', '', caja='voz'),
        s('fate_lost', 'Perdiste Gotta Go', 'En ese mismo sitio, al volver a ganar Fate.', 'Si se perdió Gotta Go o se salió de ella.', '', caja='voz'),
        s('fate_won', 'Ya le ganaste', 'En ese mismo sitio, al volver a ganar Fate.', 'Si ya se ganó Gotta Go.', '', caja='voz'),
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
        s('cursed_last', 'Llegas a Unbeatable con una maldición', 'Al entrar en el último nodo de W14: igual que en Broken Reality, no deja ni cantar. Lleva al mismo SECRET BAD ENDING 5.', 'Con cualquier maldición encima, si aún no se había visto ese final en Broken Reality.',
          '-practice -overworld world14 -node castillo-final -cursed sick'),
        s('cursed_last_again', 'Vuelves a llegar maldito a Unbeatable', 'En vez de la anterior.', 'Con ese final ya visto, en Unbeatable o en Broken Reality.', '-raymond cursed_last -raymond-seen 5'),
    ]),
    ('Dentro de Unbeatable: el último minuto', [
        s('taunt_first', 'Se mete en la canción', 'En Unbeatable, en el solo de BF, a un minuto del final: asoma por la izquierda con un cuadro pequeño. Con la segunda frase echa más interferencias, con la tercera más patos y con la cuarta cada nota del rival quita vida. Pasan solas, cada 5 segundos: cortas.',
          'La primera vez que se llega ahí. También en Freeplay.', '-practice -song unbeatable -at 562 -botplay -taunt first', caja='taunt'),
        s('taunt_again', 'Vuelves a llegar', 'En el mismo sitio.', 'Si la última vez se salió de la canción después de que hablara.', '-practice -song unbeatable -at 562 -botplay -taunt again', caja='taunt'),
        s('taunt_lost_1', 'La última vez perdiste', 'En el mismo sitio.', 'Si la última vez se murió después de que hablara. Se turna con la siguiente.', '-practice -song unbeatable -at 562 -botplay -taunt lost_1', caja='taunt'),
        s('taunt_lost_2', 'La última vez perdiste (la otra)', 'En el mismo sitio.', 'Igual que la anterior: una vez una y otra vez otra.', '-practice -song unbeatable -at 562 -botplay -taunt lost_2', caja='taunt'),
        s('taunt_won', 'Ya la ganaste', 'En el mismo sitio.', 'Si ya se ganó la canción con ella dentro.', '-practice -song unbeatable -at 562 -botplay -taunt won', caja='taunt'),
    ]),
    ('Final: Unbeatable y el código', [
        s('code', 'Has ganado la última canción', 'Al ganar Unbeatable.', 'La primera vez.', f'-raymond code -raymond-type KEY -power 400 -keys shutdown_note,{FINAL} -shop-keepsake -raymond-seen 12'),
        s('code_again', 'La repites', 'Al volver a ganar Unbeatable.', 'Con el BAD ENDING 2 o el 3 ya visto.'),
        s('code_back', 'Vuelves sin cantar', 'Al entrar directamente desde el nodo.', 'Con el BAD ENDING 2 o el 3 ya visto.', f'-raymond code -raymond-type KEY -power 400 -keys shutdown_note,{FINAL} -shop-keepsake -raymond-seen 12 -raymond-back'),
        s('code_nothing', 'No llevas el código', 'A continuación. Se queda tan contenta y todo sigue igual.', 'Sin la nota con el código (la da Fate - Gotta Go, en la isla de W13).'),
        s('code_ask', 'Llevas el código', 'A continuación. Aparece el panel para escribirlo.', 'Con la nota del código.', f'-raymond code -power 400 -keys shutdown_note,{FINAL} -shop-keepsake -raymond-seen 12'),
        s('code_wrong', 'Código mal escrito', 'Una por cada intento fallido, en este orden; al acabarse, vuelve a la primera.', '', '', 'orden'),
        s('code_right', 'Código correcto', 'Al escribirlo bien. Empieza a apagarse hasta el 99 %.', '', f'-raymond code -raymond-type KEY -power 400 -keys shutdown_note,{FINAL} -shop-keepsake -raymond-seen 12'),
        s('code_missing', 'Te faltan sus cuatro objetos', 'El apagado se queda en el 99 % y no pasa nada. Lleva al BAD ENDING 2.', 'Si falta alguno: Heart Locket, Garfield\'s Plush, Yin-Yang Orb o Love Letter.',
          '-raymond code -raymond-type KEY -power 400 -keys shutdown_note,heart_locket -raymond-seen 1'),
        s('code_unblessed', 'Los llevas, pero su dueño no los ha visto', 'El apagado se queda en el 99 % y no pasa nada. Lleva al BAD ENDING 2. {VOTES} son los vendedores que ya han reconocido el suyo.', 'Con los cuatro objetos, si a alguno de los cuatro vendedores aún no se le ha enseñado el suyo.',
          f'-raymond code -raymond-type KEY -power 400 -keys shutdown_note,{FINAL} -raymond-seen 1'),
        s('code_bluff', 'Los llevas, pero te engaña', 'El apagado se queda en el 99 %. Engaña al jugador para que los suelte: BAD ENDING 2.',
          'Con los cuatro, la primera vez. Es la condición escondida: cada final malo hay que verlo al menos una vez.', f'-raymond code -raymond-type KEY -power 400 -keys shutdown_note,{FINAL} -shop-keepsake -raymond-seen 1'),
        s('code_held', 'La sujetan', 'Los cuatro objetos la sujetan y empieza la última batalla.', 'Con los cuatro y con el BAD ENDING 2 ya visto.', f'-raymond code -raymond-type KEY -power 400 -keys shutdown_note,{FINAL} -shop-keepsake -raymond-seen 12'),
        s('battle_again', 'Vuelves a la última batalla', 'Al volver después de haberse salido a mitad de ella.', ''),
        s('song', 'Antes de You Are', 'Al ganar la última batalla. Después empieza You Are.', '', '-raymond song'),
    ]),
    ('Final: You Are', [
        s('drain', 'You Are, sin estrellas bastantes', 'En mitad de You Are, desde el minuto 4:00, mientras vacía la vida. Un rótulo rojo en la canción.', 'Con menos de 350 de star power.', '', 'primera', 'rotulo'),
        s('drain_cheat', 'You Are, con trampas', 'En mitad de You Are, desde el minuto 4:00, en vez de la anterior.', 'Con 350 o más, si todavía tiene pendiente hacer trampas (el final malo que falte por ver).', '', 'primera', 'rotulo'),
        s('game_over_youare', 'Mueres en You Are', 'En el game over de You Are, una por muerte y en este orden; después, al azar.', '', '', 'orden', caja='raymond'),
    ]),
    ('Final: la última charla', [
        s('talk', 'La última charla', 'Al ganar You Are. Solo su voz en negro. Al acabar aparece el botón SHUT DOWN.', '', f'-raymond talk -keys {FINAL},task_killer -shop-keepsake -raymond-seen 123'),
        s('talk_souls', 'Las seis almas te han hablado', 'Dentro de la última charla, justo antes de sus dos últimas frases.', 'Si han contestado las seis almas.', f'-raymond talk -power 400 -keys {FINAL},task_killer -shop-keepsake -raymond-seen 123 -souls-heard all'),
        s('talk_nothing', 'SHUT DOWN no hace nada', 'Al pulsar SHUT DOWN.', '', f'-raymond talk -keys {FINAL},task_killer -shop-keepsake -raymond-seen 123'),
        s('talk_killer', 'Sacas el TASK KILLER', 'A continuación. Aparece el botón END TASK. Es el camino del final bueno.', 'Con el TASK KILLER y los tres finales malos vistos.', f'-raymond talk -keys {FINAL},task_killer -shop-keepsake -raymond-seen 123'),
        s('talk_killer_again', 'Lo sacas otra vez', 'En vez de la anterior.', 'Si la vez pasada hizo trampas y el TASK KILLER salió «en uso».'),
        s('talk_locked', 'Lo sacas, pero hace trampas', 'En vez de las anteriores. Al pulsar END TASK sale «ACCESS DENIED».',
          'Con el TASK KILLER, la primera vez. Es la condición escondida: cada final malo hay que verlo al menos una vez.', f'-raymond talk -power 400 -keys {FINAL},task_killer -shop-keepsake -raymond-seen 12'),
        s('talk_in_use', '«En uso»', 'Después de «ACCESS DENIED». Lleva al BAD ENDING 3.', '', f'-raymond talk -power 400 -keys {FINAL},task_killer -shop-keepsake -raymond-seen 12'),
        s('talk_back', 'Vuelves con el TASK KILLER', 'Al volver desde el nodo de Unbeatable, sin repetir la charla.', 'Con el TASK KILLER.', f'-raymond talk -power 400 -keys {FINAL},task_killer -shop-keepsake -raymond-seen 123 -raymond-back'),
    ]),
    ('Los finales', [
        s('ending1', 'BAD ENDING 1, sus frases', 'Al perder el danmaku de Broken Reality, con sus viñetas: cada una puede llevar varias frases, antes del rótulo.', 'Sin estrellas bastantes.', '-raymond ending1', caja='vineta'),
        s('ending1_cheat', 'BAD ENDING 1, con trampas', 'En vez de la anterior.', 'Si había estrellas bastantes y le hizo trampas.', caja='vineta'),
        s('ending1_card', 'BAD ENDING 1, el rótulo', 'Bajo la última viñeta: título, nombre del final, pista, la pista que sale si hizo trampas y, debajo, que lo intente otra vez. Son siempre cinco líneas.', '', '-raymond ending1', caja='rotulo'),
        s('ending2', 'BAD ENDING 2, sus frases', 'Al perder You Are, con sus viñetas: cada una puede llevar varias frases, antes del rótulo.', 'Sin estrellas bastantes.', '-raymond ending2', caja='vineta'),
        s('ending2_cheat', 'BAD ENDING 2, con trampas', 'En vez de la anterior.', 'Si lo tenía todo y le hizo trampas.', caja='vineta'),
        s('ending2_keys', 'BAD ENDING 2, por los objetos', 'En vez de la anterior.', 'Si se llega desde el código y faltaba alguno de los cuatro objetos o el voto de su dueño.', caja='vineta'),
        s('ending2_card', 'BAD ENDING 2, el rótulo', 'Bajo la última viñeta: título, nombre del final, pista, la pista que sale si hizo trampas y, debajo, que lo intente otra vez. Son siempre cinco líneas.', '', '-raymond ending2', caja='rotulo'),
        s('ending3', 'BAD ENDING 3, sus frases', 'Tras la última charla, con sus viñetas: cada una puede llevar varias frases, antes del rótulo.', 'Sin el TASK KILLER.', '-raymond ending3', caja='vineta'),
        s('ending3_cheat', 'BAD ENDING 3, con trampas', 'En vez de la anterior.', 'Si llevaba el TASK KILLER y le hizo trampas («en uso»).', caja='vineta'),
        s('ending3_card', 'BAD ENDING 3, el rótulo', 'Bajo la última viñeta: título, nombre del final, pista, la pista que sale si hizo trampas y, debajo, que lo intente otra vez. Son siempre cinco líneas.', '', '-raymond ending3', caja='rotulo'),
        s('ending4', 'SECRET BAD ENDING, Buggy', 'Al perder Star Gamble y decir que sí a GIVE UP?, con sus viñetas: cada una puede llevar varias frases, antes del rótulo. Después BF vuelve a estar antes del puente.', 'Rendirse en Star Gamble.', '-raymond ending4', caja='vineta'),
        s('ending4_card', 'SECRET BAD ENDING, Buggy, el rótulo', 'Bajo la última viñeta: título, nombre del final y pista. Son siempre tres líneas.', '', '-raymond ending4', caja='rotulo'),
        s('ending5', 'SECRET BAD ENDING, la maldición', 'Después de «Llegas a Broken Reality con una maldición», con sus viñetas: cada una puede llevar varias frases, antes del rótulo.', '', '-raymond ending5', caja='vineta'),
        s('ending5_card', 'SECRET BAD ENDING, la maldición, el rótulo', 'Bajo la última viñeta: título, nombre del final y pista. Son siempre tres líneas.', '', '-raymond ending5', caja='rotulo'),
        s('friends_dark', 'MariSAD y Buggy la buscan: a oscuras', 'Lo último del final bueno, después de los créditos: habla MariSAD, con todo en negro.', '', '-raymond friends'),
        s('friends_wait', 'MariSAD y Buggy la esperan', 'Han llegado delante de la casa azul de W1, de noche.', '', '-raymond friends'),
        s('friends_light', 'Se enciende la ventana', 'Después entran los dos en la casa y se acaba el juego.', '', '-raymond friends'),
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
        s('item_guide', 'Te cuenta que su tienda explica los objetos', 'En el mapa, con BF parado. Una vez.', 'Acabada la primera sesión, cuando ya se han visto tres objetos o más.', '-practice -raymond-phase 9 -overworld world2 -act item_guide'),
        s('code_page', 'Pegas su código en la página del programa', 'En el mapa, con BF parado, cuando la barra de la página ya ha fallado (si se está en una canción, al volver). Después se abre el mapa con el camino a Broken Reality marcado.', 'Con el código bueno, antes de sobrevivirle en Broken Reality. Una vez.', '-practice -raymond-phase 9 -overworld world2 -act code_page'),
        s('code_page_late', 'Lo pegas después de Broken Reality', 'En el mapa, con BF parado. Después se abre el mapa con el camino a Unbeatable marcado.', 'Con el código bueno, cuando ya se le ha sobrevivido. Una vez.', '-practice -raymond-phase 9 -overworld world2 -act code_page_late'),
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
# MariSAD (data/raymond/marisa.json): las dos carreras y la pelea. Lo que dice al verte va por encuentros, no por niveles: a Hakurei II se puede llegar sin pasar por The Uprising
MARISA = [
    s('meet_uprising', 'MariSAD se presenta', 'The Uprising, antes del castillo de W1X: Raymond acaba de decir que ha hecho a alguien, y ella cae del cielo. Cada frase puede llevar una postura: idle, front, back, up, duck o point.',
      'Si aún no la has visto en ningún otro nivel.', '-practice -platform uprising -platform-at 194 -marisad 0', caja='voz'),
    s('remote_take', 'Le coge el mando a Raymond', 'The Uprising, la primera vez: después de presentarse, se gira hacia Raymond.', 'Si aún no la has visto en ningún otro nivel.', '-practice -platform uprising -platform-at 194 -marisad 0 -suit black', caja='voz'),
    s('remote_keep', 'Y no se lo devuelve', 'The Uprising, la primera vez: contesta a Raymond.', 'Si aún no la has visto en ningún otro nivel.', '-practice -platform uprising -platform-at 194 -marisad 0 -suit black', caja='voz'),
    s('engine_go', 'A sus marcas', 'The Uprising: con las trampas ya encendidas y Raymond fuera. Después empieza la carrera.', 'En cada visita al nivel.', '-practice -platform uprising -platform-at 194 -marisad 0', caja='voz'),
    s('meet_hakurei', 'MariSAD se presenta en Hakurei II', 'Al caer del cielo, delante de «MariSAD te reta».', 'Si llegas a Hakurei II sin haberla visto en The Uprising.', '-practice -platform hakurei -platform-race scene -marisad 0', caja='voz'),
    s('meet_again', 'Ya os conocéis', 'Al caer del cielo, en la segunda carrera (la que toque), en vez de presentarse.', 'Si ya la has visto en otro nivel y no la has vencido.', '-practice -platform hakurei -platform-race scene -marisad 1', caja='voz'),
    s('meet_after', 'Una carrera después de vencerla', 'Al caer del cielo, en vez de presentarse.', 'Si ya la has vencido en el Black Switch.', '-practice -platform uprising -platform-at 194 -marisad 2', caja='voz'),
    s('race_challenge', 'MariSAD te reta', 'Hakurei II, después de Raymond, al llegar a la puerta: le salen alas, se va volando y cae MariSAD del cielo. Al acabar empieza la carrera. Cada frase puede llevar una postura: idle, front, back, up, duck o point.',
      'Una vez por visita al nivel: al caer o perder no se repite.', '-practice -platform hakurei -platform-race scene', caja='voz'),
    s('race_lost', 'MariSAD gana la carrera', 'Ya con la puerta aplastada. Una sola frase, que pasa sola al segundo y medio, y se vuelve a la salida.', 'Cada vez que ella llega antes. No repite hasta que las ha dicho todas.',
      '-practice -platform hakurei -platform-race', 'azar', 'voz'),
    s('boss_take', 'Coge el interruptor', 'Black Switch, al llegar: con el interruptor encima de la cabeza, antes de tirarlo.', 'Una vez por visita al nivel, hasta vencerla. Si pierdes la pelea, no se repite.', '-practice -platform test_boss', caja='voz'),
    s('boss_start', 'Empieza la pelea', 'Black Switch: ya lo ha tirado. Al acabar caen los pilares y suena su música.', 'Si ella nunca te ha ganado una carrera.', '-practice -platform test_boss -suit black', caja='voz'),
    s('boss_start_score', 'Empieza la pelea (con sus cuentas)', 'Black Switch: en vez de la anterior. {N} son las carreras que lleváis y {M} las que ha ganado ella.', 'Si te ha ganado alguna carrera.', '-practice -platform test_boss -suit black', caja='voz'),
    s('boss_got', 'Te da un golpe', 'En la pelea, encima de ella, sin parar nada.', 'Más o menos la mitad de las veces que te toca. Una al azar.', '-practice -platform test_boss -suit black', 'azar'),
    s('boss_eat', 'Se come la seta', 'En la pelea, encima de ella.', 'Cuando la alcanza antes que tú. Una al azar.', '-practice -platform test_boss -suit black', 'azar'),
    s('boss_half', 'A media vida', 'En la pelea, encima de ella.', 'Al quinto pisotón. Una al azar.', '-practice -platform test_boss -suit black', 'azar'),
    s('boss_retry', 'Vuelves a intentarlo', 'En la pelea, encima de ella, al volver a empezar. {N} son las veces que has caído ante ella.', 'Después de perder. Una al azar.', '-practice -platform test_boss -suit black', 'azar'),
    s('boss_beaten', 'La has vencido', 'Black Switch: quemada, antes de irse corriendo a entrenar. Posturas: burnt, hat, idle, front, back, duck o point.', 'Una vez: después el interruptor vuelve a caer.', '-practice -platform test_boss', caja='voz'),
]

# lo que se dicen Raymond y MariSAD (data/raymond/duet.json, 28/12/2026). Las que llevan varias versiones, una escena por version: sale una cada vez, por turnos
_PELEA = '-practice -platform test_boss -suit black'
DUETO = [
    s('boss_watch', 'Raymond viene a mirar', 'Black Switch: MariSAD ya ha tirado el interruptor. Raymond aparece de golpe en una nube, se lo dicen, y sigue «Empieza la pelea». Posturas de Raymond: idle, front, back, up; de MariSAD: idle, front, point, lift, burnt.', 'Una vez por visita al nivel.', _PELEA, caja='voz'),
    s('boss_after', 'Después de vencerla', 'Black Switch: MariSAD ya se ha sacudido el hollín, y antes de irse corriendo.', 'Una vez.', _PELEA, caja='voz'),
    s('race_again', 'Se conocen de sobra', 'The Uprising: después de que MariSAD te salude y antes de que Raymond le mande encender las trampas.', 'Si ya la habías visto en otro nivel.', '-practice -platform uprising -platform-at 194 -marisad 1', caja='voz'),
    s('race_gloat', 'Raymond le contesta', 'Las dos carreras: después de lo que dice MariSAD al ganarte. Pasan solas.', 'Solo la primera vez que pierdes en cada visita.', '-practice -platform hakurei -platform-race', caja='voz'),
    s('fight_spark', 'Le ha salido el Master Spark', 'En la pelea, encima de cada una, sin parar nada: al acabar el rayo de lado.', 'Una vez por intento.', _PELEA),
    s('fight_meteor', 'Le ha salido el de arriba', 'En la pelea: al acabar el rayo que dispara desde el aire.', 'Una vez por intento.', _PELEA),
    s('fight_food', 'Le tira una seta', 'En la pelea: cuando Raymond le tira la seta desde la nube.', 'Una vez por intento.', _PELEA),
    s('fight_stars', 'Lo llena todo de estrellas', 'En la pelea: con las estrellas que botan o las que llueven.', 'Una vez por intento.', _PELEA),
    s('fight_blaze', 'Embiste en la escoba', 'En la pelea.', 'Una vez por intento.', _PELEA),
    s('fight_orbs', 'Saca los cuatro orbes', 'En la pelea.', 'Una vez por intento.', _PELEA),
    s('fight_half', 'A media vida, entre las dos', 'En la pelea, al quinto pisotón.', 'La mitad de las veces, en vez de «A media vida».', _PELEA),
    s('fight_got', 'Te da un golpe, entre las dos', 'En la pelea.', 'De vez en cuando, en vez de «Te da un golpe».', _PELEA),
    s('fight_retry', 'Vuelves, entre las dos', 'En la pelea, al volver a empezar.', 'La mitad de las veces, en vez de «Vuelves a intentarlo».', _PELEA),
    s('fight_final', 'Va a usar el último', 'En la pelea, mientras carga el rayo que se le estropea. Hay sitio para tres frases cortas.', 'Con un solo pisotón por dar.', _PELEA),
    s('fight_broken', 'Se le ha estropeado', 'En la pelea: el rayo se apaga, se queda todo en silencio y a los tres segundos le explota. Hay sitio para tres frases cortas.', 'Con un solo pisotón por dar.', _PELEA),
]

# lo que hace Raymond en los castillos de plataformas (data/raymond/castles.json). El fuego y el puente, de momento solo en los niveles de prueba
CASTILLOS = [
    s('engine_race', 'Presenta a MariSAD', 'The Uprising: aparece de golpe delante de BF. Después cae ella y se presenta.', 'Si aún no has visto a MariSAD.', '-practice -platform uprising -platform-at 194 -marisad 0', caja='voz'),
    s('engine_race_again', 'Trae otra vez a MariSAD', 'The Uprising: en vez de la anterior.', 'Si ya la has visto en Hakurei II o la has vencido.', '-practice -platform uprising -platform-at 194 -marisad 1', caja='voz'),
    s('suit_hakurei', 'No os conocíais', 'Hakurei II, si es la primera vez que la ves: Raymond vuelve a aparecer, extrañada, antes de dejarte elegir el traje.', 'Si no la has visto en The Uprising.', '-practice -platform hakurei -platform-race scene -marisad 0', caja='voz'),
    s('suit_offer', 'Te deja elegirle el traje', 'El primer encuentro (The Uprising o Hakurei II): delante de los cinco trajes.', 'Una sola vez por partida.', '-practice -platform uprising -platform-at 194 -marisad 0', caja='voz'),
    s('suit_sure', 'Pregunta si estás seguro', 'Al señalar un traje. Debajo, YES y NO.', 'Una sola vez por partida (otra, si dices que no).', '-practice -platform uprising -platform-at 194 -marisad 0', caja='voz'),
    s('engine_remote', 'Contesta a MariSAD', 'The Uprising, la primera vez: cuando ella dice que le ha cogido el mando.', 'Si aún no la has visto en ningún otro nivel.', '-practice -platform uprising -platform-at 194 -marisad 0 -suit black', caja='voz'),
    s('engine_order', 'Le manda encender las trampas', 'The Uprising: después de lo que dice MariSAD. Ella se cuelga de la cuerda del motor.', 'En cada visita al nivel.', '-practice -platform uprising -platform-at 194', caja='voz'),
    s('fire', 'El incendio', 'Cataclysm, cuando esté su nivel: antes de tirar la antorcha.', 'Una vez por partida.', '-practice -platform test_fire', caja='voz'),
    s('bridge', 'Corta el puente', 'World of Chaos, cuando esté su nivel: al otro lado del puente, antes de cortarlo.', 'Una vez por partida.', '-practice -platform test_bridge', caja='voz'),
]

# ---------------------------------------------------------------------------------------------- drawing.json: el teatro de MariSAD en W14 (28/12/2026). Hablan las dos
# Posturas de Raymond: idle, front, back, up, burnt; de MariSAD: idle, front, point, fall, gasp, wave, lift, burnt.
_MAPA14 = '-practice -overworld world14 -event w14-show -show-tries '
TEATRO = [
    s('map_first', 'MariSAD cae del cielo', 'W14, de Ballistic a Mesmerizer: BF se para, cae ella y lo entretiene.', 'La primera vez.', _MAPA14 + '0', caja='vineta'),
    s('map_orders', 'Las cuatro órdenes', 'Mueve el jugador, con las flechas. Cada frase va con su orden, y tienen que ser cuatro: izquierda, abajo, un poco arriba y un poco al frente. No se pasan: se quitan al llegar.', 'La primera vez.', _MAPA14 + '0', caja='vineta'),
    s('map_still', 'Ya está en su sitio', 'Justo antes del rayo.', 'La primera vez.', _MAPA14 + '0', caja='vineta'),
    s('map_second', 'Segunda vez', 'En el mapa. Se queda en el cuadro hasta que BF llega a la cruz.', 'Si ya lo has intentado una vez.', _MAPA14 + '1', caja='vineta'),
    s('map_again', 'Tercera y siguientes', 'En el mapa, como la anterior.', 'Si ya lo has intentado dos veces o más.', _MAPA14 + '2', caja='vineta'),
    s('open', 'Se encienden los focos', 'BF despierta en la cápsula, y MariSAD lo presenta al público.', 'La primera vez.', '-raymond show', caja='vineta'),
    s('raymond_in', 'Aparece Raymond', 'De golpe, en la tarima. Después sube MariSAD.', 'La primera vez.', '-raymond show', caja='vineta'),
    s('buggy_new', 'Presenta a Buggy', 'Se ilumina el otro extremo de la cuerda.', 'La primera vez, si nunca has visto a Buggy.', '-raymond show', caja='vineta'),
    s('buggy_known', 'Te recuerda a Buggy', 'En vez de la anterior.', 'La primera vez, si ya has jugado Star Gamble.', '-raymond show', caja='vineta'),
    s('cup', 'Para qué es la cápsula', 'Después de Buggy.', 'La primera vez.', '-raymond show', caja='vineta'),
    s('why', 'Por qué dibujar', 'Raymond empieza por las carreras.', 'La primera vez.', '-raymond show', caja='vineta'),
    s('race_one', 'Perdió una carrera', 'MariSAD contesta a lo de las carreras.', 'La primera vez, si no has pasado The Uprising (solo te ha corrido en Hakurei II).', '-raymond show', caja='vineta'),
    s('race_both', 'Perdió las dos', 'En vez de la anterior.', 'La primera vez, si has pasado The Uprising.', '-raymond show', caja='vineta'),
    s('why_after', 'Lo que se le da bien', 'Siguen con el danmaku, la pelea y los dibujos.', 'La primera vez.', '-raymond show', caja='vineta'),
    s('rules', 'Las reglas', 'Lo último antes del primer dibujo.', 'La primera vez.', '-raymond show', caja='vineta'),
    s('second', 'Segunda vez, en el teatro', 'Ya están las dos. Después, las reglas en corto.', 'Si ya lo has intentado una vez.', '-raymond show -show-tries 1', caja='vineta'),
    s('again', 'Tercera y siguientes, en el teatro', 'En vez de la anterior.', 'Si ya lo has intentado dos veces o más.', '-raymond show -show-tries 2', caja='vineta'),
    s('rules_again', 'Las reglas, en corto', 'Justo después.', 'Cada vez que lo repites.', '-raymond show -show-tries 1', caja='vineta'),
    s('act_2', 'Segundo acto', 'Tras el dibujo 10.', '', '-raymond show -show-from 10', caja='vineta'),
    s('act_3', 'Tercer acto', 'Tras el dibujo 20.', '', '-raymond show -show-from 20', caja='vineta'),
    s('act_4', 'Último acto', 'Tras el dibujo 29. La abuela es el último de todos.', '', '-raymond show -show-from 29', caja='vineta'),
    s('quip_bad', 'Un dibujo por debajo del 80 %', 'Encima de quien la dice, sin parar nada, mientras Buggy bebe.', 'Seis de cada diez fallos.', '-raymond show -show-from 1', modo='azar', caja='teatro'),
    s('quip_good', 'Un dibujo bien', 'Encima de quien la dice, sin parar nada.', 'Tres de cada diez.', '-raymond show -show-from 1', modo='azar', caja='teatro'),
    s('quip_last', 'Quedan 40 estrellas o menos', 'Encima de quien la dice, al bajar de 40 estrellas.', 'Cuando otra nota de las peores ya es perder.', '-raymond show -show-from 1 -show-stars 80', modo='azar', caja='teatro'),
    s('empty', 'Sin una estrella', 'Has perdido: después se apagan las luces, Buggy va a por ti y sale el final de Star Gamble.', '', '-raymond show -show-from 1 -show-stars 40', caja='vineta'),
    s('win_full', 'Buggy no puede más', 'Has acabado los 38: lo ha soltado todo y la cápsula ha reventado. MariSAD está llena de hollín.', 'Al ganar.', '-raymond show -show-win', caja='vineta'),
    s('win_fridge', 'La nevera', 'Al acabar, Raymond se va.', 'Al ganar.', '-raymond show -show-win', caja='vineta'),
    s('win_bye', 'MariSAD se despide', 'Sola en la tarima. Después se va corriendo.', 'Al ganar.', '-raymond show -show-win', caja='vineta'),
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
TIENDAS = {'gaster_w3': ('gaster', 'W3', True), 'gaster_w0': ('gaster', 'W0', True), 'gaster_w5': ('femme', 'W5', True), 'gaster_w6': ('tetoling', 'W6', True), 'gaster_w8': ('phanes', 'W8', True)}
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

# ---------------------------------------------------------------------------------------------- game_lines.json: lo que antes estaba escrito en el codigo
# (clave, grupo, momento, titulo, quien habla, cuando, condicion, para verlo, como). `como`: None, siempre las mismas lineas; 'libre', se pueden anadir y quitar;
# una lista, lo que es cada una (tambien fijas)
AYUDA = ['El mapa', 'Canciones y estrellas', 'Cartas y bloques', 'Objetos', 'Castillos', 'Maldiciones', 'Tiendas', 'Key items', 'Lista de niveles', 'Remixes', 'Mapa del mundo']
_TUTO = 'En el mapa, en el tutorial de {}, la primera vez que hace falta. Se relee en HELP. Esta letra no tiene comas ni dos puntos, y los saltos de línea son los que se ven.'
def _hoja(clave, titulo, tuto, set_, n):
    return ('tutorial_' + clave, 'resto', 'Tutoriales del mapa', titulo, 'nadie', _TUTO.format(tuto), '', f'-practice -overworld world1 -tutorial-set {set_} -tutorial {n}', None)
def _pieza(clave, titulo, n):
    return ('piece_' + clave, 'resto', 'Plataformas: cada pieza, la primera vez', titulo, 'nadie', 'Un cuadro al acercarte a la primera, en el nivel que sea. Se va al usarla bien. La lista entera, en la pausa.',
            'Una vez por partida (otra, si caes tres veces en ella).', '', ['Nombre', 'La frase', 'Junto a las teclas'][:n])

def _mecanica(clave, titulo):
    return ('mech_' + clave, 'resto', 'Mecánicas: el aviso de cada una', titulo, 'nadie', 'Antes de la cuenta atrás de una canción que la lleve, en el mapa o en Freeplay. Se quita con ENTER. Después queda en The Offering Box, en Mechanics.',
            'Siempre o solo la primera vez, según OPTIONS.', '-practice -song lo-fight -notices ' + clave, ['Nombre', 'La etiqueta de color', 'Lo que pasa (dos renglones, unas 95 letras)'])

# ---------------------------------------------------------------------------------------------- descriptions.json: nombre y descripcion de cada cosa (28/12/2026)
# (grupo, momento, titulo, cuando, si, juego, caja, que ids: los que casen y no esten ya en una de antes)
_DOS = ' Primero el nombre y debajo lo que hace. Los saltos de línea son los que se ven.'
_LOGRO = 'En ACHIEVEMENTS, y en el aviso de arriba al conseguirlo (ahí el juego parte solo las líneas).' + _DOS
_VER = '-practice -achievements -all'
DESCRIPCIONES = [
    ('cards', 'Cartas, objetos y maldiciones', 'Las ocho cartas', 'En CARDS, en el inventario del mapa; en Freeplay, y al pulsar su interruptor.' + _DOS, 'Solo describe la carta: lo que hace de verdad está en el juego.', '', 'carta', None),
    ('items', 'Cartas, objetos y maldiciones', 'Los objetos únicos', 'En ITEMS y al recibirlos: los que da un nivel, uno de cada.' + _DOS, 'Solo describe el objeto: lo que hace de verdad está en el juego.', '', 'objeto',
     'one_up|sunky|tarnished|paracetamol|tsundere|butcher|ham_|bible|rosary|old_ring|task_|cold_|dark_|security|stale|glow|real_|papyrus|cirno|moon_|pet_|leek|catnip|cat_ears|return|wind_|ice_|lemon'),
    ('items', 'Cartas, objetos y maldiciones', 'Los objetos de las tiendas', 'En ITEMS y al recibirlos: los que se compran una y otra vez. Lo que pone al comprarlos es otro texto (Objetos de las tiendas).' + _DOS,
     'Solo describe el objeto: lo que hace de verdad está en el juego.', '', 'objeto', None),
    ('keys', 'Cartas, objetos y maldiciones', 'Los key items', 'En KEY ITEMS, en el inventario del mapa, y al recibirlos.' + _DOS, '', '', 'objeto', None),
    ('curses', 'Cartas, objetos y maldiciones', 'Las maldiciones', 'En CURSES, en el inventario; cuando te cae, y en PRAY, en las tiendas (ahí «Curse of the Blind» sale como «The Blind»).' + _DOS, '', '-practice -overworld world1 -cursed blind -inventory curse:0', 'maldicion', None),
    ('achievements', 'Logros', 'Los de cada mundo', _LOGRO, 'Castillo, todas las estrellas, danmaku sin que te den y todas las cartas del danmaku capturadas.', _VER, 'logro', 'world'),
    ('achievements', 'Logros', 'Star power', _LOGRO, 'El número tiene que ser el de siempre: es el que pide.', _VER, 'logro', 'star_power'),
    ('achievements', 'Logros', 'Morir', _LOGRO, 'El número tiene que ser el de siempre: es el que pide.', _VER, 'logro', 'death_|vocaloid_'),
    ('achievements', 'Logros', 'Raymond y los finales', _LOGRO, 'Escondidos hasta que se consiguen.', _VER, 'logro', 'raymond_'),
    ('achievements', 'Logros', 'Canciones, mapa y lo demás', _LOGRO, '', _VER, 'logro', None),
]

LINEAS = [
    ('soul_notes', 'resto', 'Inventario', 'Las notas de las almas', 'nadie', 'En KEY ITEMS, el último renglón. {N} son las encontradas y {ALL}, las que hay.', 'Con alguna nota encontrada.', '', ['El nombre', 'Lo que dice']),
    ('ask_beggar', 'resto', 'Inventario', 'Los bolsillos cosidos', 'nadie', 'Al querer usar un objeto con la maldición del mendigo.', 'Con esa maldición.', '-practice -overworld world1 -cursed beggar -items green_tea -inventory item:0', ['El aviso']),
    ('curse_lift', 'resto', 'Maldiciones y ofrendas', 'Quién la quita', 'nadie', 'En CURSES, debajo de la maldición. {WHO} es quien la quita y {EXP}, lo que cuesta rezar.', '', '-practice -overworld world1 -cursed blind -inventory curse:0', ['Si aún no conoces a quien la quita', 'Si le has ganado su reto', 'Si aún no']),
    ('buggy_error', 'raymond', 'Buggy', 'La ventana de error, tras Star Gamble', 'nadie', 'En una ventana de Windows de las de antes, mientras se cuentan las estrellas. {N} y {ALL} son números.', 'Después de Star Gamble.', '', ['El aviso', 'Debajo', 'Mientras cuenta', 'Si va bien', 'Si se pierde un Star Shard', 'Si se pierden varios', 'Al final, si se han perdido', 'El botón']),
    ('code_unknown', 'resto', 'Avisos', 'Un código que aún no toca', 'nadie', 'En CODES, al escribir el código de una nota que no se ha encontrado.', '', '', ['El aviso']),
    ('glitch_windows', 'danmaku', 'Raymond', 'Las ventanas de error del fondo', 'nadie', 'En la última batalla de Raymond: ventanitas de error detrás de las balas, una al azar cada vez. Caben unas 17 letras.', '', '', 'libre'),
    ('drawing_grade', 'raymond', 'El teatro de MariSAD (W14)', 'La nota de cada dibujo', 'nadie', 'En grande, encima de la hoja, debajo del porcentaje. En el teatro y en las canciones con hojas de dibujo.', '', '-raymond show -show-from 1', ['Sin una sola línea', 'Menos del 60 %', 'Del 60 al 70 %', 'Del 70 al 80 %', 'Del 80 al 90 %', 'Del 90 al 97 %', '97 % o más']),
    ('drawing_tiers', 'raymond', 'El teatro de MariSAD (W14)', 'Lo que quita cada nota', 'nadie', 'La tabla de la derecha mientras se dibuja: a cada nota, las estrellas que quita. {N} es el porcentaje.', '', '-raymond show -show-from 1', ['El título', 'Cada renglón', 'El último']),
    ('drawing_pause', 'raymond', 'El teatro de MariSAD (W14)', 'La pausa', 'nadie', 'Al pulsar ESC en el teatro.', '', '-raymond show', ['Seguir', 'Irse (vuelve a Ballistic)', 'En gris, debajo']),
    ('event_cherry', 'mapa', 'Eventos del mapa', 'La cereza', 'femme', 'En W5, al ir de Prey al bar: el mundo se tambalea y la mano de Infemme levanta a BF creyendo que es una cereza.', 'Una sola vez.', '-practice -overworld world5 -event w5', 'libre'),
    ('map_hint', 'mapa', 'Pistas en el mapa', 'De quién es la marca', 'nadie', 'En el mapa de la M, a la derecha, al ponerse en un nivel que ha marcado un tendero. Debajo va su pista. {OWNER} es su nombre.', 'Cuando ya te ha contado esa pista.', '-practice -overworld world8 -hints stale-popcorn -map-in world8 w8-4', ['El título']),
    ('event_tremor', 'mapa', 'Eventos del mapa', 'El terremoto del agua', 'raymond', 'En W10, nadando de Hito Mania a Abandoned: el mapa tiembla, el agua burbujea y, al calmarse, habla sin dibujo ni nombre. Después BF nada más deprisa.', 'Una sola vez. Si ella aún no ha salido, no habla nadie.', '-practice -overworld world10 -event w10', 'libre'),
    ('event_forest', 'mapa', 'Eventos del mapa', 'El bosque te mira', 'tetoling', 'En W7, entre Chaos y Midnight: se va la luz, los árboles abren los ojos y, al volver la luz, habla ella.', 'Una sola vez.', '-practice -overworld world7 -event w7', 'libre'),
    ('event_snow', 'mapa', 'Eventos del mapa', 'No estás andando solo', 'gaster', 'En W11, entre Perfect Math y Young Girl A: unas huellas descalzas siguen a BF y lo adelantan. Habla al acabar.', 'Una sola vez.', '-practice -overworld world11 -event w11', 'libre'),
    ('event_luck', 'mapa', 'Eventos del mapa', 'GOOD LUCK', 'marisad', 'En Lost World, de Rabbit Hole al castillo: las estrellas del letrero escriben GOOD LUCK y habla ella.', 'Una sola vez. Si aún no la has visto en ningún nivel, no habla nadie.', '-practice -overworld worldl -event lw -marisad 1', 'libre'),
    ('event_gaster', 'mapa', 'Eventos del mapa', 'La mudanza de Gaster', 'gaster', 'En W0, la primera vez que vuelves después de que Raymond le quite su tienda: se abre el agujero, crece el camino y se le oye.', 'Una sola vez.', '-practice -overworld world0 -tk-step 1', 'libre'),
    ('event_dress', 'mapa', 'Eventos del mapa', 'Código de vestimenta', 'tetoling', 'En W6, al ir de Bad Apple a la tienda: Tetoling pone taladros a los árboles, al castillo y a BF. Los pone después de la segunda.', 'Una sola vez.', '-practice -overworld world6 -event w6', 'libre'),
    ('event_cardboard', 'mapa', 'Eventos del mapa', 'Los decorados', 'phanes', 'En W8, al pasar de Larping the Rooms: las palmeras caen como cartón, Spongephanes grita y todo se levanta.', 'Una sola vez.', '-practice -overworld world8 -event w8', 'libre'),
    ('soul_lost', 'almas', 'Lo que contestan', 'La voz se corta', 'alma', 'Al volver al mapa después de ganar una canción en SOUL.', 'Si se fallaron más flechas negras de la cuenta.', '', 'libre'),
    ('soul_menu', 'almas', 'Lo que contestan', 'En el menú de antes de la canción', 'nadie', 'En la hoja SOUL del menú previo de una canción con alma.', '', '', ['Título', 'La misión', 'Sin la carta negra puesta', 'Si ya contestó', 'Si aún no ha contestado']),
    ('soul_help', 'almas', 'Avisos en pantalla', 'Cómo se mueve cada alma', 'nadie', 'Encima de la caja del corazón, la primera vez que sale cada color en una canción. {MOVE} y {SHOOT} son las teclas. Lo que va entre ~ sale en amarillo; entre @, en azul, y entre #, en naranja.', '', '-practice -song heatwave -botplay', ['La roja', 'La azul', 'La verde', 'La amarilla', 'La morada', 'Debajo de la caja, con huesos de colores']),
    ('soul_paper', 'almas', 'Avisos en pantalla', 'En el papel de un alma', 'nadie', 'En gris, en la nota de un alma.', '', '', ['Encima de lo que contestó', 'Encima del código']),
    ('song_prompts', 'resto', 'Avisos en canciones', 'Qué tecla pulsar', 'nadie', 'En grande, durante la canción, los primeros segundos o los primeros ataques. {KEY} es la tecla de esquivar.', '', '-practice -song atrocity -botplay', ['Esquivar un ataque', 'Blackened: protestar', 'Los ojos: esconderse', 'Quedarse dormido', 'Las hojas de dibujo', 'Medicine: las pastillas']),
    ('map_notice', 'mapa', 'Avisos en pantalla', 'Por qué no se puede', 'nadie', 'En el mapa, al intentar algo que aún no se puede. Los tres últimos, al usar el Skip Ticket desde el inventario.', '', '', ['Una puerta con llave', 'Un camino que pide niveles ({N}, los que pide; {HAVE}, los que hay)', 'Skip Ticket fuera de un nivel', 'Skip Ticket en un castillo o un interruptor', 'Skip Ticket en un nivel ya abierto']),
    ('danmaku_play', 'danmaku', 'Avisos en pantalla', 'Mientras se juega', 'nadie', 'En el campo o en el panel de la derecha de un danmaku.', '', '-practice -danmaku castle1', ['En el panel, sin vidas de repuesto', 'Al salir de la pausa', 'En el panel, mientras hablan', 'En una carta que hay que aguantar', 'En la última carta de algunas jefas', 'Cuando una jefa recuerda un ataque ajeno', 'Carta capturada', 'Carta perdida: te han dado o has tirado una bomba', 'Carta perdida: te han dado', 'Carta perdida: se acabó el tiempo']),
    ('danmaku_help', 'danmaku', 'Avisos en pantalla', 'Las ayudas', 'nadie', 'Las dos primeras, bajo el rótulo del primer danmaku; las demás, la primera vez que te dan. {KEY} es la tecla.', 'Una sola vez cada una.', '-practice -danmaku castle1', ['La tecla de ir despacio', 'La tecla de la bomba', 'Al primer golpe', 'Debajo, si ya se ha ido despacio', 'Debajo, si no']),
    ('danmaku_results', 'danmaku', 'Avisos en pantalla', 'Los resultados', 'nadie', 'La tabla del game over y la del STAGE CLEAR.', '', '-practice -danmaku castle1 -dm-menu over 1', ['Puntos del nivel', 'Cartas capturadas', 'Balas rozadas', 'Vidas perdidas', 'Bombas', 'Tiempo', 'Puntos en total']),
    ('danmaku_select', 'danmaku', 'Avisos en pantalla', 'Elegir heroína y traje', 'nadie', 'En la pantalla de antes de un danmaku. {WHO} es la tienda.', '', '', ['Reimu, sin haber ganado un castillo', 'Sobre la muestra del disparo', 'Lo mismo, con un traje sin comprar', 'Quién lo vende', 'Debajo', 'Lo que da el traje: una vida más', 'Más daño', 'El margen de Touhou 8']),
    ('platform_keys', 'resto', 'Plataformas', 'Lo que hace cada tecla', 'nadie', 'Al lado de cada tecla: sobre la cabeza de BF hasta que se hace una vez y, las cortas, en la pausa.', '', '-practice -platform w1', ['Andar', 'Saltar', 'Correr', 'Saltar en la pared', 'Salir de una burbuja', 'Volar', 'Llevar un bloque', 'Bajar por el viento', 'Entrar', 'Bajar de una tabla', 'En la pausa: saltar', 'En la pausa: correr', 'En la pausa: agacharse']),
    ('platform_list', 'resto', 'Plataformas', 'PLATFORMING, en el menú principal', 'nadie', 'Debajo de la imagen de cada nivel.', '', '', ['Un nivel ya superado', 'Uno sin superar']),
    ('notice', 'resto', 'Avisos', 'BEFORE YOU START', 'nadie', 'Antes que nada, la primera vez que se abre el juego: aceptar o cerrar. Las vacías separan. Tiene que seguir diciendo la verdad de lo que hace el juego.', 'Una sola vez.', '-practice -title -notice', None),
    ('help', 'resto', 'Tutoriales del mapa', 'Lo que dice HELP de cada uno', 'nadie', 'En el inventario del mapa, en HELP, al pasar por cada tutorial ya visto.', '', '', AYUDA),
    ('help_unseen', 'resto', 'Tutoriales del mapa', 'HELP: el que no se ha visto', 'nadie', 'En HELP, al pasar por un tutorial que aún no ha salido.', '', '', None),
    _hoja('welcome', 'El mapa, 1: bienvenida', 'EL MAPA', 1, 0), _hoja('controls', 'El mapa, 2: las teclas', 'EL MAPA', 1, 1), _hoja('map', 'El mapa, 3: los niveles', 'EL MAPA', 1, 2), _hoja('explore', 'El mapa, 4: explorar e inventario', 'EL MAPA', 1, 3),
    _hoja('before', 'Estrellas, 1: antes de una canción', 'CANCIONES Y ESTRELLAS', 2, 0), _hoja('stars', 'Estrellas, 2', 'CANCIONES Y ESTRELLAS', 2, 1),
    ('tutorial_power', 'resto', 'Tutoriales del mapa', 'Estrellas, 3: star power', 'nadie', _TUTO.format('CANCIONES Y ESTRELLAS'), '', '-practice -overworld world1 -tutorial-set 2 -tutorial 2', ['Primera', 'Segunda', 'Tercera, si ya se conoce a Raymond', 'Tercera, si no']),
    _hoja('cards', 'Cartas', 'CARTAS Y BLOQUES', 3, 0), _hoja('blocks', 'Bloques', 'CARTAS Y BLOQUES', 3, 1), _hoja('items', 'Objetos', 'OBJETOS', 4, 0), _hoja('castles', 'Castillos', 'CASTILLOS', 5, 0), _hoja('curses', 'Maldiciones', 'MALDICIONES', 6, 0),
    _hoja('shops', 'Tiendas', 'TIENDAS', 7, 0), _hoja('keys', 'Key items', 'KEY ITEMS', 8, 0), _hoja('levels', 'La lista de niveles', 'LISTA DE NIVELES', 9, 0), _hoja('remixes', 'Remixes', 'REMIXES', 10, 0),
    _hoja('atlas', 'El mapa del mundo, 1', 'MAPA DEL MUNDO', 11, 0), _hoja('atlas_keys', 'El mapa del mundo, 2: las teclas', 'MAPA DEL MUNDO', 11, 1), _hoja('atlas_route', 'El mapa del mundo, 3: la ruta', 'MAPA DEL MUNDO', 11, 2), _hoja('atlas_marks', 'El mapa del mundo, 4: las marcas', 'MAPA DEL MUNDO', 11, 3),
    _pieza('walljump', 'Salto en la pared', 3),
    _pieza('plank', 'Plataforma que se atraviesa', 3),
    _pieza('spring', 'Muelle', 3),
    _pieza('wallspring', 'Muelle de pared', 3),
    _pieza('check', 'Punto de control', 2),
    _pieza('key', 'Llave y puerta', 2),
    _pieza('touch', 'Círculos y compuerta', 2),
    _pieza('crystal', 'Cristal', 3),
    _pieza('bubble', 'Burbuja', 3),
    _pieza('feather', 'Pluma', 3),
    _pieza('zip', 'Bloque de inercia', 3),
    _pieza('mover', 'Bloque con flecha', 3),
    _pieza('cloud', 'Nube azul', 3),
    _pieza('puff', 'Nube rosa', 3),
    _pieza('crumble', 'Suelo que se cae', 2),
    _pieza('creep', 'Zarzas negras', 2),
    _pieza('fall', 'Bloque que cae', 2),
    _pieza('log', 'Tronco', 2),
    _pieza('skewer', 'Pilar de pinchos', 2),
    _pieza('press', 'Bloque con cara', 2),
    _pieza('beat', 'Bloques con la música', 3),
    _pieza('switch', 'Bloques de interruptor', 2),
    _pieza('wind', 'Corriente de aire', 3),
    ('platform_rows', 'resto', 'Plataformas', 'El menú de pausa', 'nadie', 'La pausa de un nivel de plataformas.', 'En cada pausa.', '-practice -platform w1 -platform-pause 2', ['Seguir', 'Al principio', 'La lista de piezas', 'Salir']),
    ('platform_labels', 'resto', 'Plataformas', 'Dos títulos', 'nadie', 'El de la lista de piezas (en la pausa) y el del selector de traje de MariSAD.', '', '', ['La lista de piezas', 'El traje']),
    ('suit_names', 'resto', 'Plataformas', 'Los trajes de MariSAD', 'nadie', 'El nombre, en grande y en su color, del traje que se está mirando en el selector.', 'La primera vez que sale MariSAD.', '', ['El negro', 'El blanco', 'El verde', 'El morado', 'El azul oscuro']),
    ('marisad_cards', 'resto', 'Plataformas', 'Las cartas de MariSAD', 'nadie', 'En la pelea del Black Switch, abajo a la derecha mientras dura cada ataque suyo, como en los danmakus. Con las tres primeras y la quinta sale además el retrato de Marisa.', 'Cada vez que usa ese ataque.', '-practice -platform test_boss -suit black',
     ['El Master Spark de lado', 'El que dispara desde el aire', 'El que se le estropea', 'Embiste en la escoba', 'Llueven estrellas', 'Columnas de luz', 'Filas de estrellas', 'Los cuatro orbes']),
    ('switch_done', 'resto', 'Plataformas', 'El interruptor ya pulsado', 'nadie', 'Al volver a un nivel de plataformas cuyo interruptor ya pulsaste. {CARD} es la carta.', 'En cada visita.', '-practice -platform w1 -platform-again', ['El cuadro', 'Debajo']),
    ('switch_got', 'resto', 'Plataformas', 'Al pulsar el interruptor', 'nadie', 'El cuadro de la carta que da. {CARD} es la carta; en medio va su descripción.', 'La primera vez, la primera línea; si ya la tenías, la segunda.', '-practice -platform w1 -platform-win 3', ['Si es nueva', 'Si ya la tenías', 'Abajo']),
    ('platform_notice', 'resto', 'Plataformas', 'El cartel de Cataclysm', 'nadie', 'Cataclysm, delante del cartel que hay antes de los primeros bloques negros, si no has pulsado el interruptor negro.', 'Cada vez que se pasa por delante.', '-practice -platform cataclysm', ['El aviso']),
    ('platform_black', 'resto', 'Plataformas', 'Los bloques negros huecos', 'nadie', 'Cataclysm, a la segunda caída si no tienes puesto el interruptor negro.', 'Cada vez.', '-practice -platform cataclysm', ['El aviso']),
    ('got_note', 'resto', 'Cuadros de los objetos', 'Encuentras una nota', 'nadie', 'Al volver al mapa con una nota de código.', '', '', ['Título', 'Texto']),
    ('got_key', 'resto', 'Cuadros de los objetos', 'Recibes un key item', 'nadie', 'Al volver al mapa con un key item.', '', '', ['Título', 'Texto']),
    ('got_item', 'resto', 'Cuadros de los objetos', 'Recibes un objeto', 'nadie', 'Al volver al mapa con el premio de una canción.', '', '', ['Título', 'Texto']),
    ('got_full', 'resto', 'Cuadros de los objetos', 'El objeto te espera', 'nadie', 'Al ganar un objeto con la bolsa llena y dejarlo en el nodo.', '', '', ['Título', 'Texto']),
    ('got_egg', 'resto', 'Cuadros de los objetos', 'El huevo de Yoshi se abre', 'nadie', 'Al ganar la tercera canción con el huevo puesto.', '', '', ['Título', 'Texto']),
    ('bag_full', 'resto', 'Cuadros de los objetos', 'La bolsa está llena', 'nadie', 'Al ganar un objeto con ocho en la bolsa: elegir cuál se tira.', '', '-practice -overworld world1 -itemfull green_tea', ['Título', 'Debajo', 'La pregunta', 'Bajo la pregunta', 'Bajo el premio']),
    ('bag_empty', 'resto', 'Inventario', 'La bolsa está vacía', 'nadie', 'En ITEMS, sin objetos.', '', '', ['Título', 'Texto']),
    ('no_keys', 'resto', 'Inventario', 'Sin key items', 'nadie', 'En KEY ITEMS, sin ninguno.', '', '', ['Título', 'Texto']),
    ('card_foot', 'resto', 'Inventario', 'Al pie de las cartas', 'nadie', 'En CARDS.', '', '', ['Una carta que aún no se tiene', 'La que se quedó Raymond (sigue quién la devuelve)', 'Sin el hueco de carta comprado']),
    ('item_foot', 'resto', 'Inventario', 'Al pie de un objeto', 'nadie', 'En ITEMS, al pasar por un objeto.', '', '', ['Si es único', 'Lo que vale', 'Con la maldición del mendigo', 'El huevo de Yoshi, puesto', 'Un objeto puesto']),
    ('ask_use', 'resto', 'Inventario', 'Usar un objeto', 'nadie', 'Al elegir un objeto de canción.', '', '', ['La pregunta', 'Debajo', 'Tras el aviso de un objeto con pega']),
    ('ask_egg', 'resto', 'Inventario', 'Usar el huevo de Yoshi', 'nadie', 'Al elegir el huevo.', '', '', ['La pregunta', 'Debajo']),
    ('ask_open', 'resto', 'Inventario', 'Abrir el bloque «?»', 'nadie', 'Al elegir el bloque.', '', '', ['La pregunta', 'Debajo', 'Lo que había']),
    ('ask_balloon', 'resto', 'Inventario', 'Usar el globo P', 'nadie', 'Al elegir el globo.', '', '', ['La pregunta', 'Debajo']),
    ('ask_copy', 'resto', 'Inventario', 'Usar la Diplopia', 'nadie', 'Al elegirla: el corazón pasa a la bolsa para escoger qué copia. {LOUD} es el objeto que se está mirando.', '', '-practice -overworld world1 -items diplopia,green_tea,starman -inventory item:0:use:do:1', ['La pregunta', 'Debajo', 'Si no hay nada que copiar', 'Ya copiado']),
    ('ask_sale', 'resto', 'Inventario', 'Usar la Steam Sale', 'nadie', 'Al elegirla en ITEMS.', '', '-practice -overworld world1 -items steam_sale,green_tea -inventory item:0:use:do', ['La pregunta', 'Debajo', 'Si ya hay una rebaja en marcha', 'Al decir que sí', 'Debajo de ese']),
    ('freeplay_cards', 'resto', 'Freeplay', 'Las cartas y los key items', 'nadie', 'En Freeplay, tecla C: con confirmar, cada carta pasa de quitada a FULL (con sus desventajas) y a NO NERF (solo lo bueno), y se pueden llevar varias. Debajo, el efecto de los key items. FULL o NO NERF salen también arriba, en la lista de canciones, si se lleva una sola carta.', 'Siempre.', '-practice -freeplay -fp-group whitty -fp-cards', ['El rótulo', 'Con sus pegas', 'Solo lo bueno', 'Debajo, con pegas', 'Debajo, sin pegas', 'Un key item puesto', 'Un key item quitado', 'Una carta que aún no se tiene', 'Las teclas, sin key items', 'Las teclas, con key items']),
    ('key_effects', 'resto', 'Key items', 'Lo que hace cada uno', 'nadie', 'Al volver al mapa después de enseñárselo a su dueño, en KEY ITEMS del inventario y en Freeplay.', 'Desde que su dueño lo reconoce.', '-practice -overworld world1 -key-on heart_locket -inventory key:0', ['Heart Locket (Gaster)', "Garfield's Plush (Spongephanes)", 'Yin-Yang Orb (Tetoling)', 'Love Letter (Infemme)']),
    ('key_owner', 'resto', 'Key items', 'A quién llevárselo', 'nadie', 'Al conseguir uno de los cuatro key items de los tenderos, y en KEY ITEMS del inventario hasta que se lo enseñas.', '', '', ['Si ya conoces su tienda (él)', 'Si ya conoces su tienda (ella)', 'Si aún no la conoces']),
    ('key_woke', 'resto', 'Key items', 'Empieza a funcionar', 'nadie', 'Al volver al mapa después de enseñárselo a su dueño; debajo va lo que hace.', '', '', ['Título']),
    ('key_shop', 'resto', 'Mapa (tecla M)', 'La tienda que espera un key item', 'nadie', 'En el mapa de la M, al pasar por la tienda de quien aún no ha visto el key item que llevas.', '', '', ['El aviso']),
    ('item_ranks', 'resto', 'Objetos', 'Los rangos', 'nadie', 'En el inventario, en las tiendas y al conseguir un objeto.', '', '', ['Gris', 'Azul', 'Morado', 'Dorado']),
    ('four_keys', 'resto', 'Antes de una canción', 'Las canciones en 4 teclas', 'nadie', 'En el menú de antes de la canción, donde se elige NORMAL o REMIX.', 'Solo con el Heart Locket ya enseñado a Gaster.', '', ['La canción en 4 teclas', 'Su remix en 4 teclas', 'Bajo las estrellas que en 4 teclas no se dan']),
    ('steam_sale', 'tiendas', 'Todas las tiendas', 'Con la Steam Sale puesta', 'nadie', 'En BUY, junto a lo que hace cada cosa, en vez de lo que dicen de sus precios; Gaster lo pone en mayúsculas.', 'Hasta que se compra algo.', '-practice -gaster-shop gaster_w5 -shop-menu 1 -sale', ['Debajo de cada cosa']),
    ('ask_here', 'resto', 'Inventario', 'Usar un objeto del mapa', 'nadie', 'Al elegir un objeto que se gasta en el mapa.', '', '', ['La pregunta', 'Debajo']),
    ('ask_drop', 'resto', 'Inventario', 'Tirar un objeto', 'nadie', 'Al querer tirarlo.', '', '', ['La pregunta', 'Detrás, si está puesto', 'Debajo, si está puesto', 'Debajo, si es único', 'Debajo, si es corriente']),
    ('item_warning', 'resto', 'Inventario', 'Avisos antes de ponerse uno', 'nadie', 'En ITEMS, al ir a usar un objeto que no va a servir o que va a doler. Una línea cada uno.', 'Solo con esa carta puesta, o con dos o más Skull.', '', ['Varios Skull', 'Lo tapa la morada', 'Paracetamol con la morada', 'Ya lo hace la café', 'Ya lo hace la roja', 'Ya lo hace la azul', 'Ya lo hace otra carta (con su nombre)', 'Ya lo hace la Love Letter']),
    ('no_use', 'resto', 'Inventario', 'No se puede usar', 'nadie', 'Al elegir un objeto que ahora no vale.', '', '', ['Aquí no', 'Ya está puesto', 'Debajo de ese', 'Ya hay tres', 'Debajo de ese']),
    ('curse_foot', 'resto', 'Maldiciones y ofrendas', 'Al pie de una maldición', 'nadie', 'En CURSES, al pasar por una maldición.', '', '-practice -overworld world1 -cursed blind -inventory curse:0', ['La del ladrón: qué carta tiene', 'Cómo se quita con una ofrenda']),
    ('offer_none', 'resto', 'Maldiciones y ofrendas', 'Nada que ofrecer', 'nadie', 'Al ofrecer con la bolsa vacía.', '', '', ['Título', 'Texto']),
    ('offer_item', 'resto', 'Maldiciones y ofrendas', 'Al elegir la ofrenda', 'nadie', 'Al pasar por cada objeto que se puede ofrecer.', '', '-practice -overworld world1 -cursed blind -items green_tea,cold_lasagna -inventory curse:0:offer', ['Si es legendario', 'Si es único y no legendario', 'Los demás', 'Al pie, con su rango y lo que acierta', 'Si está puesto']),
    ('offer_ask', 'resto', 'Maldiciones y ofrendas', 'La pregunta de la ofrenda', 'nadie', 'Antes de entregarlo.', '', '-practice -overworld world1 -cursed blind -items cold_lasagna -inventory curse:0:ask', ['La pregunta', 'Si es legendario', 'Si es único, en azul', 'Los que pueden fallar', 'Si es único y puede fallar']),
    ('offer_end', 'resto', 'Maldiciones y ofrendas', 'Cómo acaba la ofrenda', 'nadie', 'Después de entregarlo.', '', '-practice -overworld world1 -cursed blind -items green_tea -inventory curse:0:do', ['Mientras se espera', 'Sale bien', 'Debajo de ese', 'Sale mal', 'Debajo de ese', 'Si quedan objetos', 'Si no quedan']),
    ('curse_hint', 'raymond', 'Maldiciones', 'Bajo la maldición que cae', 'nadie', 'En la ficha de la maldición, cuando Raymond la echa.', '', '', None),
    ('phanes_dare', 'tiendas', 'Spongephanes · W8', 'Su reto, en el escenario', 'phanes', 'En el cartel de su reto, hasta que se le gana.', '', '', None),
    ('quiz_again', 'tiendas', 'Tetoling · W6', 'Su examen, suspendido', 'tetoling', 'Al acabar el examen sin llegar a las que hacen falta.', '', '', None),
    ('blackened_lies', 'resto', 'En las canciones', 'Las mentiras de Blackened (W13)', 'nadie', 'En los dos debates en rojo, una cada vez, por orden: hay que responder con ESPACIO.', '', '-practice -song blackened -botplay', 'libre'),
    ('blackened_soul', 'resto', 'En las canciones', 'Lo que se mata en la caja del alma de Blackened (W13)', 'nadie', 'Las frases que caen en sus tres peleas del corazón: hay que dispararles con ESPACIO. Memes de Among Us, cortas y en mayúsculas.', '', '-practice -song blackened -botplay', 'libre'),
    ('mesmerizer', 'resto', 'En las canciones', 'Las preguntas de Mesmerizer (W14)', 'nadie', 'Salen dos: una al azar de las tres primeras (el vídeo enseña el sombrero y la goma) y otra de las tres últimas (el limón y la molécula). La respuesta buena es siempre la del mismo sitio.', '', '-practice -song mesmerizer -botplay', 'quiz'),
    ('choma_notes', 'resto', 'Avisos en canciones', 'Choma: las notas nuevas', 'nadie', 'En el centro de la pantalla, con el dibujo de cada nota al lado, cuando entra Sans (huesos) y cuando entra Bendy (tinta). Caben unas 32 letras.', '', '-practice -song choma', ['La nota azul', 'La nota naranja', 'La nota de tinta']),
    ('choma_yellow', 'resto', 'Avisos en canciones', 'Choma: el alma amarilla', 'nadie', 'Encima y debajo de la caja, cada vez que sale. Lo que va entre ~ sale en amarillo y lo que va entre @, en azul.', '', '-practice -song choma', ['Encima (dos líneas)', 'Debajo, por la bola azul de Cuphead']),
    ('health_drain', 'resto', 'Avisos en canciones', 'Powerscaling: la vida que baja sola', 'nadie', 'A la izquierda, al entrar y al salir de cada tramo en el que baja la vida.', '', '-practice -song powerscaling', ['Al entrar, en grande', 'Al entrar, debajo', 'Al salir, en grande', 'Al salir, debajo']),
    ('bad_luck', 'resto', 'En las canciones', 'El espejo roto de Yourself (Star Road)', 'nadie', 'Al séptimo fallo ante el espejo: el rótulo de arriba, unos segundos.', '', '-practice -song yourself', None),
    ('hakurei', 'resto', 'En las canciones', 'Reimu y Flandre en Hakurei II', 'nadie', 'Durante la canción, en los cuadros de las dos. Los textos son los del mod original.', '', '-practice -song hakurei-ii -botplay', ['Reimu', 'Reimu', 'Reimu', 'Reimu', 'Reimu', 'Flandre', 'Reimu', 'Flandre', 'Reimu', 'Flandre']),
    ('card_file_top', 'raymond', 'Archivos que deja en el PC', 'El archivo de la tarjeta, arriba', 'nadie', 'En VERY_IMPORTANT_STUFF, encima de los datos de la tarjeta (que son inventados y no se cambian aquí). La «A.» es Gaster: los encontró sueltos y los guardó bajo llave.', '', '', 'carta'),
    ('card_file_end', 'raymond', 'Archivos que deja en el PC', 'El archivo de la tarjeta, abajo', 'nadie', 'Debajo de los datos de la tarjeta.', '', '', 'carta'),
    ('page_bubble', 'raymond', 'Archivos que deja en el PC', 'Su tienda: el bocadillo', 'raymond', 'En The Offering Box, junto a ella.', '', '', ['La primera vez', 'Después del susto']),
    ('page_ticker', 'raymond', 'Archivos que deja en el PC', 'Su tienda: el rótulo que pasa', 'raymond', 'En The Offering Box, arriba.', '', '', ['La primera vez', 'Después del susto']),
    ('gallery_words', 'raymond', 'Archivos que deja en el PC', 'Su tienda: los dibujos de MariSAD', 'raymond', 'En The Offering Box, en la página de los treinta y ocho dibujos.', 'Solo después de ganar el teatro de MariSAD (W14).', '', ['El nombre de la página', 'Debajo del título', 'Lo que dice ella al abrirla']),
    ('gallery_titles', 'raymond', 'Archivos que deja en el PC', 'Los títulos de los dibujos de MariSAD', 'marisad', 'Debajo de cada dibujo, en The Offering Box, en el orden en que salen en el teatro.', 'Solo después de ganar el teatro de MariSAD (W14).', '', 'libre'),
    ('map_road', 'raymond', 'Final: la última charla', 'El camino que marca ella en el mapa', 'nadie', 'En el mapa, en la columna de la derecha, si el camino a su castillo pasa por un mundo en el que aún no se ha estado.', 'Después de caer en la trampa de su página.', '', None),
    ('cursed_castle', 'raymond', 'Maldiciones', 'Broken Reality con una maldición encima', 'nadie', 'En el menú previo de su castillo, en el sitio de las estrellas, cada vez que se abre llevando una maldición.', '', '-practice -overworld world13 -node castillo-bowser -cursed blind -enter', ['Con una', 'Con más de una ({COUNT})', 'Qué hacer, con una', 'Qué hacer, con más de una', 'Debajo, en gris']),
    ('danmaku_offer', 'danmaku', 'Raymond ofrece saltárselo', 'La oferta', 'raymond', 'Al perder por quinta vez el danmaku de un castillo desde el mapa y, después, al elegir «Pay 800 EXP & Move On» en el game over. {PRICE} son 800, {LOSSES} las veces que se ha perdido y {HAVE} la EXP que se tiene.', 'A quien aún no la conoce le habla sin nombre ni cara.', '-practice -raymond-phase 9 -danmaku castle1 -dm-map world1 castillo-final -dm-losses 4 -dm-menu over 1', ['La primera vez (dos cuadros)', 'La primera vez, el segundo', 'Las demás veces, desde el menú', 'Respuesta: pagar', 'Respuesta: que no', 'Encima de las respuestas', 'Si se paga', 'Si no llega la EXP', 'Si se dice que no']),
    ('danmaku_choice', 'resto', 'Menú de antes de la canción', 'Danmaku o canción', 'nadie', 'En el menú previo de un castillo cuyo danmaku se pagó, en el sitio de NORMAL y REMIX, hasta sacar su estrella.', '', '-practice -overworld world1 -node castillo-final -dm-paid castle1 -presong danmaku -enter', ['El danmaku', 'La canción', 'Su mejor puntuación', 'Sus cartas', 'Las veces que se ha jugado', 'Sin puntuación']),
    ('guide_button', 'resto', 'Inventario', 'El botón de la guía', 'nadie', 'En ITEMS, al lado de USE y DROP, y en HELP: abre la guía de The Offering Box. Una palabra corta.', 'Acabada la primera sesión con Raymond.', '-practice -raymond-phase 9 -overworld world1 -items green_tea -inventory item:0:guide', None),
    ('mechanics_notice', 'resto', 'Mecánicas: el aviso de cada una', 'El título del aviso', 'nadie', 'Antes de empezar una canción con alguna mecánica, en grande.', 'Siempre o solo la primera vez, según OPTIONS.', '-practice -song night-of-nights -notices', ['Si sale una, sin haberla visto', 'Si salen varias, sin haberlas visto', 'En Hakurei II, que lleva su propio cartel', 'Si sale una ya vista', 'Si salen varias, alguna ya vista']),
    ('mechanics_page', 'raymond', 'Archivos que deja en el PC', 'Su tienda: la página de las mecánicas', 'raymond', 'En The Offering Box, en Mechanics. Los huecos entre llaves los llena el juego.', 'Acabada la primera sesión con Raymond.', '',
        ['El nombre de la página', 'Debajo del título', 'Cuántas se conocen', 'Filtro: todas', 'Filtro: flechas', 'Filtro: medidores', 'Filtro: vida', 'Filtro: ESPACIO', 'Filtro: tutoriales del mapa', 'Filtro: piezas de las plataformas',
         'Encima de lo que hace', 'Encima de lo que ayuda', 'Encima de dónde salió', 'Una que aún no se conoce', 'Si además ayuda algo que aún no se tiene', 'Si nada ayuda', 'Una carta que ayuda', 'Dónde salió, en el mapa', 'Dónde salió, en Freeplay', 'Lo que dice ella al abrirla']),
    _mecanica('drain', 'La vida que quita el rival'),
    _mecanica('noheal', 'No se cura'),
    _mecanica('misses', 'Los fallos quitan el doble'),
    _mecanica('soul', 'Batalla de alma'),
    _mecanica('sketch', 'Hojas de dibujo'),
    _mecanica('dodge', 'Ataques con ESPACIO'),
    _mecanica('moving', 'Flechas que se mueven'),
    _mecanica('swap', 'Los lados cambiados'),
    _mecanica('flip', 'Los pisotones de Demise (W14)'),
    _mecanica('middle', 'Las flechas en el centro'),
    _mecanica('invisible', 'Flechas que desaparecen'),
    _mecanica('sixkeys', 'Seis teclas'),
    _mecanica('ghost', 'Notas fantasma'),
    _mecanica('knife', 'Cuchillo de Sakuya'),
    _mecanica('clock', 'Reloj de Sakuya'),
    _mecanica('flandre', 'La nota de Flandre'),
    _mecanica('vanish', 'Flechas que se apagan (Ghost Train)'),
    _mecanica('hearts12', 'Los 12 corazones de So Sorry'),
    _mecanica('broken_heart', 'Corazón roto (Rabbit Hole y So Sorry)'),
    _mecanica('ink', 'Notas de tinta (Choma, Larping y Looping the Rooms)'),
    _mecanica('sans_bones', 'Choma: los huesos azules y naranjas'),
    _mecanica('scares', 'Sustos (Choma y Epiphany)'),
    _mecanica('hide', 'Los ojos (Monitoring y Barnacles)'),
    _mecanica('locks', 'Rempalago: los candados'),
    _mecanica('leaks', 'Powerscaling: la vida que baja sola'),
    _mecanica('hearts5', 'SteamUnlocked: los cinco corazones'),
    _mecanica('rooms', 'SteamUnlocked: la batalla'),
    _mecanica('mud', 'Flintstone: el barro'),
    _mecanica('traffic', 'Trick or Trouble: el semáforo'),
    _mecanica('trick', 'Trick or Trouble: las notas trampa'),
    _mecanica('space', 'Notas de ESPACIO por el medio (Execution Clap, Violent, Vivacious, Ievan Polkka, Fantasy Girl y Future Sound)'),
    _mecanica('captcha', 'Machine Love: el captcha'),
    _mecanica('object', 'Blackened: las mentiras'),
    _mecanica('windup', 'Lore: dar cuerda'),
    _mecanica('wake', 'Power Hour: quedarse dormido'),
    _mecanica('attack', 'Broken Reality: los ataques'),
    _mecanica('half', 'Winter Horrorland: la media barra'),
    _mecanica('ringnotes', 'Triple Trouble: los anillos'),
    _mecanica('badnotes', 'Notas malas (Override, Young Girl A, Static, Beathoven, Perfect Math, No Hero Remix y Termination)'),
    _mecanica('markov', 'Notas de Markov (Markov y World of Chaos)'),
    _mecanica('markov_dead', 'Notas de Markov que matan (Your Demise y Epiphany)'),
    _mecanica('phantom', 'Notas fantasma de Sonic.exe (You Can\'t Run y Triple Trouble)'),
    _mecanica('poison', 'Bad Day: las setas venenosas'),
    _mecanica('lasagna', 'Cataclysm: la lasaña'),
    _mecanica('fakes', 'Gotta Go: las notas falsas'),
    _mecanica('colors', 'Notas azules y naranjas (Mondaylovania, Ultra Field y Konton Boogie)'),
    _mecanica('sword', 'Las espadas de Pibby (Suffering Siblings y No Hero Remix)'),
    _mecanica('bullets', 'Dictator: las balas'),
    _mecanica('gold', 'Notas que valen más (World is Mine y Happy Ending)'),
    _mecanica('static', 'Too Slow: las notas de estática'),
    _mecanica('stolen', 'Kinemorto: las notas robadas'),
    _mecanica('silhouette', 'Bad Apple: las siluetas'),
    _mecanica('near', 'Retry Now: las notas escondidas'),
    _mecanica('spinning', 'Cornered: las notas de Undyne'),
    _mecanica('holds', 'Split Dance: las notas largas'),
    _mecanica('split', 'Split Dance: la pantalla partida'),
    _mecanica('mirrored', 'Split Dance: las flechas en espejo'),
    _mecanica('direction', 'Broken Reality: las flechas que cambian de sentido'),
    _mecanica('tilt', 'La pantalla que se mueve (Perfect Math, Power Hour y Fatality)'),
    _mecanica('wind', 'Weathergirl: la lluvia y el viento'),
    _mecanica('botplay', 'El tramo que toca el juego (Hellbent y Mondaylovania)'),
    _mecanica('empty', 'Pulsar sin nota (Crucify y Zavodila)'),
    _mecanica('covers', 'Lo que tapa las notas (Bake no Hana, Markov, It\'s Complicated, Rot for Clout y Bonetravaganza)'),
    _mecanica('blackouts', 'Midnight: los apagones'),
    _mecanica('closing', 'Paranoia: la oscuridad'),
    _mecanica('broken_hud', 'World of Chaos: el HUD que se rompe'),
    _mecanica('flames', 'Gospel: las llamas'),
    _mecanica('meter', 'Lo que se vacía con los fallos (Hito Mania, Ego Renegade Boy, Future Sound y Ballistic)'),
    _mecanica('rising', 'Lo que sube solo (Toxic Gossip Train y Thermal Shock)'),
    _mecanica('fear', 'Fight or Flight: el miedo'),
    _mecanica('heat', 'Launch Sequence: el calor'),
    _mecanica('board', 'Tetoris: el tablero'),
    _mecanica('followers', 'Rot for Clout: los seguidores'),
    _mecanica('starpower', 'Star Gamble: las estrellas'),
    _mecanica('shells', 'Shotgun Shell: los cartuchos'),
    _mecanica('rings', 'Los anillos como vida (MARIO SING AND GAME RYTHM 9 y Prey)'),
    _mecanica('hearts3', 'Ursed: los tres corazones'),
    _mecanica('hits', 'Golpes a tiempo fijo (Unbeatable y AKAGE)'),
    _mecanica('nomiss', 'Unbeatable: el tramo sin fallos'),
    _mecanica('everything', 'Unbeatable: la mezcla final'),
    _mecanica('holdsheal', 'Teto the 31st: solo curan las largas'),
    _mecanica('pills', 'Medicine: las pastillas'),
    _mecanica('weak', 'Thermal Shock: se cura menos'),
    _mecanica('almost_dead', 'Daisuki: el principio'),
    _mecanica('mirror', 'Yourself: el espejo'),
    _mecanica('power', 'Bite: la energía'),
    _mecanica('silence', 'I\'m Talking to You: el silencio'),
    _mecanica('flood', 'Abandoned: la inundación'),
    _mecanica('quiz', 'Mesmerizer: las preguntas'),
    _mecanica('popups', 'Fatality: las ventanas de error'),
    _mecanica('write', 'No Party: escribir la palabra'),
    _mecanica('hk_power', 'Hakurei II: la flecha de poder'),
    _mecanica('hk_bullet', 'Hakurei II: la flecha de bala'),
    _mecanica('hk_bomb', 'Hakurei II: las bombas'),
    _mecanica('hk_deathbomb', 'Hakurei II: el deathbomb'),
    ('hakurei_bomb', 'resto', 'En las canciones', 'La bomba de Reimu en Hakurei II', 'nadie', 'El nombre de su tarjeta de hechizo, al tirar una bomba: sobre su dibujo y arriba a la derecha del hueco.', '', '-practice -song hakurei-ii -hk-bomb 20', None),
    ('code_help', 'raymond', 'Final: Unbeatable y el código', 'Debajo de los botones del código', 'nadie', 'En pequeño y en gris (la última, en rojo un momento). {N} son las letras que faltan. Corta: cabe en un renglón.', '', '-raymond code -power 400 -keys shutdown_note', ['Mientras falta', 'Cuando está entero', 'Al darle a SHUT DOWN sin acabarlo']),
    ('taunt_tags', 'raymond', 'Dentro de Unbeatable: el último minuto', 'Lo que va echando encima', 'nadie', 'En Unbeatable, sobre las flechas y con letras grandes, a la vez que ella dice la frase que lo enciende.', '', '-practice -song unbeatable -at 562 -botplay -taunt first', ['Más interferencias', 'Más patos', 'Las notas del rival quitan vida']),
    ('task_in_use', 'raymond', 'Final: la última charla', 'No se deja cerrar', 'nadie', 'En la lista de tareas, al intentar cerrarla sin los cuatro objetos.', '', '', None),
    ('credits_thanks', 'resto', 'Créditos cortos', 'La última línea', 'nadie', 'Al final de los créditos cortos.', '', '-practice -credits short', ['Tras el final bueno', 'Si no']),
    ('tk_says', 'resto', 'TASK KILLER', 'Lo que contesta el juego', 'nadie', 'En el inventario (la primera) y en la pantalla de códigos (las demás).', '', '', ['El objeto glitcheado (sigue el código)', 'No se pudo escribir la carpeta', 'La primera vez (sigue la carpeta)', 'Otra vez (sigue la carpeta)', 'Falta el .env', 'Solo falla la octava']),
    ('tk_ritual_head', 'resto', 'TASK KILLER', 'build_ritual.txt: arriba del todo', 'nadie', 'El archivo de los ocho candados. La almohadilla de cada línea la pone el juego.', '', '', 'carta'),
    ('tk_ritual_top', 'resto', 'TASK KILLER', 'build_ritual.txt: antes de las órdenes', 'nadie', 'Explica dónde están los candados: sin eso no se puede resolver.', '', '', 'carta'),
    ('tk_ritual_end', 'resto', 'TASK KILLER', 'build_ritual.txt: al final', 'nadie', 'Dice qué hacer con las ocho palabras y cuál es el segundo código: sin eso no se puede resolver.', '', '', 'carta'),
    ('tk_env', 'resto', 'TASK KILLER', 'El archivo .env', 'nadie', 'Encima de las ocho claves.', '', '', 'carta'),
    ('tk_page', 'resto', 'TASK KILLER', 'Las hojas rotas: principio y final', 'nadie', 'En los cuatro torn_page. La última línea es la pista de cómo se leen.', '', '', ['Arriba', 'Abajo']),
    ('tk_night', 'resto', 'TASK KILLER', 'Las hojas rotas: el diario', 'nadie', 'Las frases de las hojas, dos por cada letra de la A a la Z. **La primera letra no puede cambiar**: con ella se lee el mensaje.', '', '', 'letras'),
    ('indie_cuphead', 'resto', 'Game over de canciones', 'Choma: la carta de Cuphead', 'nadie', 'En la carta que sale al morir en el acto de Cuphead (y en toda Choma). Son las del mod; las comillas las pone el juego.', 'Una al azar.', '', 'libre'),
]
CODIGO = []
# las dos paginas de Raymond (tools/dialogos/paginas.py): por pagina y trozo, titulo y cuando
_PISTA = 'Es la pista de un candado: si cambia lo que dice, puede que ya no se pueda resolver.'
# la guia de objetos de su tienda (item_guide_text.json): clase de item_guide.json -> titulo y cuando
GUIA = {
    'common': ('Los objetos de las tiendas', 'En Item guide, al pulsar cada uno.'), 'unique': ('Los objetos únicos', 'En Item guide, al pulsar cada uno.'),
    'extra': ('Lo que se compra y no va a la bolsa', 'En Item guide, al pulsarlo.'), 'key': ('Los key items', 'En Item guide, al pulsar cada uno.'),
}
GUIA_SI = ('Solo lo que el jugador ya ha tenido o visto a la venta. Entre llaves, el nombre de otro objeto o de una carta ({hot_tea}, {red_card}): el consejo que nombra algo que aún no se conoce sale cerrado. '
           'Los números tienen que seguir siendo los del juego.')
GUIA_ROTULOS = {
    'title': 'El nombre de la página', 'intro': 'Debajo del título', 'seen': 'Cuántos ha visto', 'all': 'Botón: todos', 'common': 'Botón: comunes', 'unique': 'Botón: únicos', 'key': 'Botón: key items',
    'first': 'Título de las reglas', 'click': 'Debajo de las reglas', 'tag_common': 'Etiqueta de uno común', 'tag_unique': 'Etiqueta de uno único', 'tag_extra': 'Etiqueta de lo que solo se compra', 'tag_key': 'Etiqueta de un key item',
    'tag_map': 'Etiqueta de los que se usan en el mapa', 'does': 'Título: qué hace', 'tips': 'Título: consejos', 'from': 'Título: de dónde sale', 'stars': 'Qué nivel lo da', 'sold_by': 'Tabla: quién', 'where': 'Tabla: dónde',
    'price': 'Tabla: cuánto', 'cost': 'Tabla: el precio', 'asks': 'Tabla: qué pide', 'power': 'Tabla: el star power', 'elsewhere': 'También en una tienda sin visitar', 'nowhere': 'Ni nivel ni tienda conocidos', 'sells': 'Lo que pagan las tiendas',
    'pays': 'El tendero que paga más o menos', 'hello': 'Lo que dice ella al abrir la guía',
}
GUIA_SUELTOS = [('curse', 'Regla de las ofrendas (si ya ha caído alguna maldición)'), ('unknown', 'Lo que pone en uno que no se ha visto'), ('locked_tip', 'Un consejo que nombra algo que no se conoce')]

PAGINAS = {
    'shop.html': ('raymond', 'Su tienda (la página)', {
        'marco': ('Lo que se ve siempre', 'El marco de la ventana, el menú, la alerta de arriba y el aviso al salir.'), 'home': ('Portada', 'En Home.'), 'shop': ('Key Cards', 'Donde se escriben los datos inventados de la tarjeta. Los avisos de seguridad no se tocan.'),
        'help': ('Ayuda', 'En Help.'), 'gallery': ('Galería de fumos', 'En Fumo gallery.'), 'guestbook': ('Libro de visitas', 'En Guestbook. Lo que escribe ella sola después está en «Lo que va diciendo».'), 'about': ('Sobre nosotros', 'En About us.'),
        'shutdown': ('El botón de apagarla', 'En Shut down, desde que asusta al jugador.'), 'programa': ('Lo que va diciendo', 'Por orden: los nombres de los fumos y de las páginas, avisos, el apagado falso, sus risas al fallar el código, lo que dice al cerrar o al abrir cada página y lo que escribe en el libro si nadie hace nada.')}),
    'arg.html': ('gaster', 'Los ocho candados (la página)', {
        'marco': ('Lo que se ve siempre', 'El título, el rótulo y el botón de salir.'), 'start': ('Cómo funciona', 'Al abrirla. Explica qué hacer con las ocho palabras.'), 'l1': ('I. El sello', _PISTA), 'l2': ('II. El asa', _PISTA), 'l3': ('III. El pulso', _PISTA), 'l4': ('IV. El guardián', _PISTA),
        'l5': ('V. El cristal', _PISTA), 'l6': ('VI. El eco', _PISTA), 'l7': ('VII. El orden', _PISTA), 'l8': ('VIII. La última palabra', _PISTA), 'programa': ('Lo que va diciendo', 'Rótulos y lo que dice Gaster mientras se aguanta la segunda mitad del octavo candado.')}),
}

# campos que no son dialogos, para que la comprobacion no los eche en falta
IGNORAR = {'staff_roll.json': {'_', 'offMap', 'raymond'}, 'mischief.json': {'mark', 'desktop'}, 'acts.json': {'chat_again'}, 'characters.json': {'files', 'back', 'shop', 'raymond_deleted', 'host', 'guest', 'chats'},
           'tienda': {'owner', 'base', 'music', 'volume', 'first', 'return', 'talk', 'lines', 'words', 'items'}}

# lo que hace cada accion que puede llevar una frase
ACCIONES = {
    'static': 'empiezan las interferencias (Unbeatable)', 'ducks': 'salen los patos (Unbeatable)', 'drain': 'empieza a quitar vida (Unbeatable)',
    'known': 'desde aquí la pestaña pone «Raymond» y el juego recuerda que os conocéis', 'folder': 'crea su carpeta con el archivo de la tarjeta', 'laugh_on': 'empieza a reírse', 'laugh_off': 'deja de reírse',
    'stakes': 'saca el cartel THE STAKES', 'stake_card': 'añade la tarjeta al cartel', 'stake_ram': 'añade la RAM al cartel', 'stake_soul': 'añade el alma al cartel', 'stakes_off': 'quita el cartel',
    'double': 'saca el cartel del doble o nada', 'stake_win': 'añade lo que se gana', 'stake_lose': 'añade lo que se pierde', 'soul_red': 'enseña el alma del jugador', 'soul_six': 'enseña las seis almas',
    'souls_off': 'esconde las almas', 'open_shop': 'abre su web', 'note': 'deja la carta en su carpeta', 'close_box': 'cierra la ventana de los candados', 'curse': 'enseña la maldición que cae',
    'curse_off': 'quita la ficha de la maldición', 'snatch': 'alarga la mano y se queda con la carta', 'desktop': 'deja las notas en el escritorio', 'steam': 'cierra Steam', 'cast': 'desde aquí la maldición ya cae aunque se cierre el juego',
    'idle': 'se queda de perfil, mirando a BF', 'front': 'mira hacia la pantalla', 'back': 'se pone de espaldas', 'up': 'mira hacia arriba', 'point': 'señala (MariSAD)', 'fall': 'encoge los brazos (MariSAD)', 'leap': 'salta con los brazos abiertos (MariSAD)', 'gasp': 'abre la boca del susto (MariSAD)', 'wave': 'saluda con la mano (MariSAD)', 'duck': 'se agacha', 'lift': 'levanta el interruptor sobre la cabeza (MariSAD)', 'burnt': 'quemada', 'cry': 'sale la imagen de la Marisa que llora (MariSAD)', 'cry?': 'a veces sale la imagen de la Marisa que llora (MariSAD)',
}

# los huecos: que ponen y lo mas largo que pueden llegar a ser (para medir si cabe)
HUECOS = {
    'PLAYER': ('el nombre del jugador', 'MMMMMMMMMMMM'), 'PCNAME': ('el nombre de la cuenta de Windows', 'Christopher'), 'TIME': ('la hora', '12:59 AM'), 'RAM': ('la RAM del PC', '128'), 'TRIES': ('veces que ha muerto en sus canciones', '999'),
    'N': ('tarjetas equivocadas', '99'), 'DAYS': ('días sin abrir el juego', '365'), 'FOLDER': ('dónde está su carpeta', 'Right next to the game.'), 'SCROLL': ('Upscroll o Downscroll', 'Downscroll'), 'STARS': ('el star power', '420'),
    'LANGUAGE': ('el idioma que se ha elegido', 'Spanish'), 'CASTLES': ('castillos finales superados', '14'), 'PLACE': ('el nombre del mundo', "Night Sparrow's Woods"), 'CARD': ('el color de la carta que se queda', 'orange'), 'CURSES': ('cuántas maldiciones lleva', '8'),
    'AGAIN': ('qué intento es, en el teatro de W14', '12'),
    'HAVE': ('cuántos de los cuatro objetos lleva', '3'), 'SONG': ('la canción que dejó a medias', "It's Complicated (Sayori Mix)"), 'WORDS': ('lo que ha escrito en el archivo', 'lo que haya escrito, recortado'), 'MISSING': ('cartas que faltan', '14'),
    'CLOSED': ('veces que ha cerrado el juego', '99'), 'DELETED': ('veces que la ha borrado', '99'), 'GAME': ('el juego de Steam abierto', 'Goose Game'), 'ITEM': ('el objeto', 'Two-Faced Coin'), 'PRICE': ('el precio', '6767'),
    'QTY': ('cuántos', '8'), 'WHO': ('quién quita esa maldición', 'Spongephanes'), 'DONE': ('canciones de Vocaloid ganadas', '7'), 'NEED': ('las que hacen falta', '8'),
    'MOVE': ('las teclas de mover el alma', 'THE ARROW KEYS'), 'MISSED': ('flechas negras falladas', '99'), 'LIMIT': ('las que se pueden fallar', '5'), 'SOUL': ('el nombre del alma', 'Perseverance'), 'KEY': ('la tecla de entrar', 'ENTER'), 'LOUD': ('el objeto, en mayúsculas', 'TWO-FACED COIN'), 'MINE': ('el objeto que se tira, en mayúsculas', 'TWO-FACED COIN'),
    'CURSE': ('la maldición', 'Curse of the Banished'), 'WORKS': ('de cada cien, las que salen bien', '80'), 'FAILS': ('de cada cien, las que fallan', '20'), 'EXE': ('el nombre de su programa', 'OfferingBox.exe'), 'NUMBER': ('las cuatro cifras', '1234'),
}
