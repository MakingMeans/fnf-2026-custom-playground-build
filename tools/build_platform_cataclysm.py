"""Cataclysm (W2X), rehecho el 28/12/2026 (el: «mas largos todavia, con mas dinamicas, que no se pueda saltar una cosa porque si»). Lo llama build_platform_levels.py.

La idea: **nada se queda quieto**. Todo lo que se pisa se cae, arranca, se hunde, se apaga o aplasta. Se entra en el volcan por el hueco negro, se sube por la chimenea, se baja por tres
galerias (derecha, izquierda, derecha) y en el fondo Raymond le prende fuego: la huida vuelve a pedir cada cosa aprendida, una vez y sin pararse.
Papel: .claude/paralelo/plataformas/cataclysm.md. Pruebas: tools/platform_check/atajos.py cataclysm.
"""
LOW, MID, TOP, LEDGE, SHELF, HIGH = 8, 36, 64, 74, 68, 88      # los suelos de las galerias y el alto del nivel
ROCK, EAST = 112, 250                                          # donde empieza la roca del volcan y su cara de fuera


def boca(l):
    """El primero que se cae, con suelo debajo; y tres seguidos sin el."""
    l.fill(0, 13, 1, LOW).put(3, LOW + 1, 'S')
    l.fill(13, 26, 1, 3).fill(26, 36, 1, LOW)
    l.falling(18, LOW).por('libre: ensena que se caen, con suelo debajo; quien se para, baja y vuelve a subir')
    l.fill(71, 79, 1, LOW)
    l.check(33, LOW)
    l.falling(42, LOW).por('el primero de verdad: a seis casillas')
    l.falling(51, LOW + 1).por('el segundo, un escalon mas arriba')
    l.falling(61, LOW + 1).por('el tercero, a siete: hay que traer la carrera de los otros dos')
    l.sala('boca', 'pisar lo que se cae y seguir', (0, 40, 1, 30), (3, LOW), (33, LOW, 4), sky=True)
    l.sala('cadena', 'tres que se caen, sin pararse', (28, 82, 0, 30), (33, LOW), (75, LOW, 4), sky=True, via=[1, 2, 3])


def negro(l):
    """La cerradura del nivel: sin el interruptor negro no se entra en el volcan."""
    l.check(74, LOW)
    for x, h, why in ((86, LOW, 'el primero de los negros'), (96, LOW, 'el segundo')):
        l.block('k', x, h, 3)
        l.por_suelo(x, h, why + ': sin el interruptor no estan, y 27 casillas no las cruza ningun salto')
    l.spikes(105, LOW, 1, 'L').por_suelo(105, LOW, 'el borde: quedarse corto y patear no vale')
    l.sala('negro', 'los bloques del interruptor negro', (68, 116, 0, 30), (75, LOW), (108, LOW, 4), sky=True, solid=['black'], via=[(87, LOW), (97, LOW)], own=(77, 106), dir=1)


def chimenea(l):
    """Tres tirones hacia arriba, de repisa en repisa: el primero sube, el segundo tuerce a un lado y el tercero, al otro."""
    l.carve(ROCK, 118, LOW, LOW + 5)
    l.check(108, LOW)
    l.carve(118, 134, LOW, TOP + 12)
    l.fill(118, 126, 28, 30)
    l.carve(129, 132, LOW - 1, LOW)
    l.zip(129, LOW, 3, up=11).por('el tiron que sube a la repisa: de una pared a la otra hay dieciseis casillas y pateando no se llega')
    l.check(122, 30)
    l.carve(119, 122, 29, 30)
    l.zip(119, 30, 3, up=8).por('el que sube pegado a la pared: hay que salir hacia la otra repisa')
    l.fill(127, 134, 45, 47)
    l.check(130, 47)
    l.carve(131, 134, 46, 47)
    l.zip(131, 47, 3, across=-6, up=8).por('el que tuerce a la izquierda: hay que girar en el aire hacia la galeria')
    l.carve(134, 144, TOP, TOP + 9)
    l.sala('chimenea', 'saltar de lo que arranca justo cuando llega', (108, 146, 1, TOP + 14), (113, LOW), (138, TOP, 9), via=[(130, 19, 2, 1), (121, 30, 2, 1), (120, 38, 2, 1), (129, 47, 2, 1), (126, 55, 2, 1)], own=(114, 140), dir=1)


def tirones(l):
    """De un tiron a otro, sin pisar suelo: el segundo se coge en el aire."""
    l.check(138, TOP)
    l.cave(144, 182, TOP, LEDGE + 9, 2, salt=5)
    l.carve(144, 182, TOP - 6, TOP).spikes(144, TOP - 5, 38)
    l.por_suelo(144, TOP - 5, 'el fondo de la galeria: no hay donde pararse')
    l.zip(145, TOP, 3, across=8).por('hacia delante: es lo unico que llega al segundo')
    l.zip(168, TOP, 3, across=3, up=4).por('hacia arriba: se coge volando y lanza a la repisa')
    l.carve(182, 188, LEDGE, LEDGE + 8).carve(188, 196, SHELF, SHELF + 10)
    l.sala('tirones', 'coger el segundo tiron volando desde el primero', (134, 194, TOP - 7, HIGH), (138, TOP), (184, LEDGE, 9), via=[(153, TOP), (173, TOP + 4)], own=(141, 180), dir=1)


def casetes(l):
    """Los dos colores, y entre ellos algo que no espera al compas."""
    l.check(191, SHELF)
    l.cave(196, 228, SHELF, SHELF + 12, 2, salt=8)
    l.carve(196, 228, SHELF - 6, SHELF).spikes(196, SHELF - 5, 32)
    l.por_suelo(196, SHELF - 5, 'el foso de los casetes')
    l.cas('1', 201, SHELF)
    l.por_suelo(201, SHELF, 'el primer color')
    l.crumble(210, SHELF).por('cede: aqui no se espera a que cambie, hay que salir contando')
    l.cas('2', 219, SHELF)
    l.por_suelo(219, SHELF, 'el otro color: sale mientras se cruza lo que cede')
    l.spikes(227, SHELF, 1, 'L').por_suelo(227, SHELF, 'el borde: quedarse corto y patear no vale')
    l.carve(228, 234, SHELF, SHELF + 10)
    l.sala('casetes', 'un color, lo que cede y el otro color', (182, 238, SHELF - 7, HIGH), (191, SHELF), (230, SHELF, 10), via=[(202, SHELF), (211, SHELF), (220, SHELF)], own=(192, 228), dir=1)


def bajada(l):
    """Dejarse caer sobre uno que se tira en picado hacia el otro lado."""
    l.check(230, SHELF)
    l.carve(234, 248, MID - 3, SHELF + 10)
    l.carve(209, 248, MID - 3, MID + 11)
    l.spikes(209, MID - 2, 39)
    l.por_suelo(209, MID - 2, 'el fondo del pozo y de la galeria de en medio')
    l.zip(238, MID + 14, 3, across=-9, up=-11).por('se cae sobre el, baja en picado y lanza hacia la izquierda: la galeria no se cruza de otra forma')
    l.sala('bajada', 'caer sobre el que baja en picado y saltar cuando llega', (196, 250, MID - 5, HIGH), (231, SHELF), (206, MID, 11), via=[(239, MID + 14), (230, MID + 3)], own=(208, 248), dir=1)


def flecha(l):
    """El bloque con flecha por la garganta: abajo, arriba y, donde BF no cabe, saltando por encima mientras el bloque pasa por debajo."""
    l.carve(203, 209, MID, MID + 11)
    l.cave(164, 203, MID, MID + 14, 2, salt=11)
    l.carve(164, 203, MID - 9, MID).spikes(164, MID - 8, 39)
    l.por_suelo(164, MID - 8, 'el fondo de la garganta')
    l.check(206, MID)
    l.mover(199, MID, -34, 4).por('el bloque con flecha: la garganta mide treinta y nueve casillas')
    l.fill(190, 193, MID + 2, MID + 15).spikes(190, MID + 1, 3, 'V').por_suelo(190, MID + 1, 'obliga a bajar')
    l.fill(178, 181, MID - 8, MID).spikes(178, MID + 1, 3).por_suelo(178, MID + 1, 'y ahora a subir')
    l.fill(169, 171, MID + 3, MID + 3).spikes(169, MID + 4, 2).por_suelo(169, MID + 4, 'aqui BF no cabe y el bloque si: se salta por encima y se vuelve a caer en el')
    l.fill(175, 177, MID + 6, MID + 15).spikes(175, MID + 5, 2, 'V').por_suelo(175, MID + 5, 'cuelga justo antes: de un salto largo no se llega a la roca, hay que ir en el bloque hasta ella')
    l.por_suelo(175, MID + 6, 'estorbo: la piedra de esos pinchos')
    l.por_suelo(169, MID + 3, 'estorbo: lo que obliga a soltar el bloque y volver a el')
    l.spikes(171, MID + 3, 1, 'R').por_suelo(171, MID + 3, 'y no se patea: si no, el ultimo tercio de la garganta se hacia sin el bloque')
    l.sala('flecha', 'dirigir el bloque, y saltar de el y volver', (158, 228, MID - 11, MID + 17), (206, MID), (160, MID, 11), via=[(191, MID - 2), (179, MID + 2), (170, MID + 6)], own=(163, 206), dir=-1)


def horno(l):
    """Dos interruptores: uno arriba, pateando, y otro al que solo llevan los casetes. La compuerta, al fondo."""
    l.carve(158, 164, MID, MID + 11)
    l.cave(142, 158, MID, MID + 17, 1, salt=14)
    l.check(161, MID)
    l.fill(156, 158, MID + 5, MID + 17)
    l.touch(155, MID + 14).por('el de la chimenea: de pared en pared')
    l.fill(150, 152, MID + 6, MID + 17)
    l.cas('1', 147, MID + 4)
    l.por_suelo(147, MID + 4, 'el primer escalon del otro')
    l.cas('2', 142, MID + 8)
    l.por_suelo(142, MID + 8, 'el segundo: sale cuando el primero se va')
    l.touch(146, MID + 14).por('el de los casetes: catorce casillas, y solo se sube de color en color')
    for k in range(MID + 7, MID + 18): l.spikes(149, k, 1, 'L')
    for k in range(MID + 10, MID + 18): l.spikes(142, k, 1, 'R')
    l.por_suelo(149, MID + 10, 'aqui no se patea: este lado va al compas')
    l.por_suelo(142, MID + 12, 'ni en esta')
    l.carve(138, 142, MID, MID + 3)
    l.gate(140, MID + 3, 2, 3, up=3).por('la compuerta, al fondo: se ve al entrar')
    l.sala('horno', 'un interruptor pateando y otro al compas', (134, 168, MID - 2, MID + 19), (161, MID), (138, MID - 2, 4), own=(140, 163), dir=-1, kick=True, fall=True, sky=True)


def prensas(l):
    """Los que se caen, y encima uno que aplasta: ni se puede esperar ni se puede llegar tarde."""
    l.carve(138, 142, LOW, MID)
    l.check(142, LOW)
    l.carve(142, 146, LOW, LOW + 6)
    l.cave(146, 178, LOW, LOW + 12, 1, salt=17)
    l.carve(146, 178, 0, LOW)
    for x, phase, why in ((152, 0, 'a seis casillas'), (161, 60, 'a seis, y el de arriba cae a contrapie del anterior'), (170, 0, 'a seis, y otras cinco hasta la orilla')):
        l.falling(x, LOW).por('se cae: %s' % why)
        l.press(x, LOW + 12, 3, 3, 9, period=120, phase=phase).por('estorbo: aplasta lo que se quede encima del que se cae; bajar con el bloque y volver a subir la esquiva, pero no ahorra nada')
    l.spikes(177, LOW, 1, 'L').por_suelo(177, LOW, 'el borde: quedarse corto y patear no vale')
    l.sala('prensas', 'caer, y salir antes de que aplasten', (130, 184, 0, MID + 4), (140, LOW), (180, LOW, 7), via=[(153, LOW), (162, LOW), (171, LOW)], own=(144, 178, 0, MID - 6), dir=1, sky=True)  # mas arriba, lo del horno


def horno_abajo(l):
    """Todo lo de las galerias, seguido: troncos que se hunden, un tiron y la llave."""
    l.carve(178, 186, LOW, LOW + 7)
    l.check(181, LOW)
    l.cave(186, 232, LOW, LOW + 16, 2, salt=19)
    l.carve(186, 232, 0, LOW)
    l.log(192, LOW).por('el tronco se hunde con BF encima: cuanto mas se tarda, mas bajo se salta')
    l.cas('1', 201, LOW + 1)
    l.por_suelo(201, LOW + 1, 'el color: se espera, si acaso, en el tronco, y ahi se paga')
    l.zip(210, LOW, 3, across=4, up=2).por('el tiron, lo ultimo: lleva a la orilla')
    l.carve(232, EAST, LOW, LOW + 7)
    l.sala('todo', 'el tronco que se hunde, el color y el tiron', (174, 240, 0, LOW + 18), (181, LOW), (236, LOW, 7), via=[(193, LOW), (202, LOW + 1), (214, LOW + 2)], own=(184, 232), dir=1)


# ------------------------------------------------------------------ la huida, en columnas por las que no se ha pasado en ninguna galeria
def h_salida(l):
    """Un tramo sin peligro, el punto de control y Raymond con la antorcha."""
    l.x = EAST
    l.land(16, LOW)
    l.check(-13, LOW)
    l.extra['event'] = dict(kind='fire', at=l.x - 11, speed=420)
    l.paso('fuego', (EAST, LOW), (l.x - 5, LOW, 5))


def tramo(l, name, asks, o, h0, h1, via=(), **more):
    """Una sala de la huida: de la orilla de antes a la suya. Sin techo: por arriba no hay nada que rodear."""
    l.sala(name, asks, (o - 12, l.x + 2, 0, more.pop('hi', 34)), (o - 5, h0), (l.x - 3, h1, 5), sky=True, via=via, own=(o - 1, l.x - 6), dir=1, **more)


def h_derrumbe(l):
    """La cadena, otra vez y mas larga."""
    o = l.x
    l.gap(43)
    for dx, up in ((6, 0), (15, 1), (25, 1), (34, 2)):
        with l.at(o): l.falling(dx, LOW + up).por('la cadena, ahora con el fuego detras: una vez cada uno')
    l.land(12, LOW + 1)
    l.check(-8, LOW + 1)
    tramo(l, 'derrumbe', 'la cadena de lo que se cae, corriendo', o, LOW, LOW + 1, via=[(o + 7, LOW), (o + 16, LOW + 1), (o + 26, LOW + 1), (o + 35, LOW + 2)])


def h_garganta(l):
    """Techo bajo y puas: hay que saltar corto. Y el segundo hueco negro."""
    o = l.x
    l.land(26, LOW + 1)
    with l.at(o):
        l.rock(1, 22, LOW + 7, 2, salt=36)
        for dx, w in ((7, 2), (16, 3)):
            l.spikes(dx, LOW + 2, w).por_suelo(o + dx, LOW + 2, 'con este techo, saltar a tope es caer en lo siguiente')
    b = l.x
    l.gap(27)
    for dx, up in ((7, 1), (17, 1)):
        l.block('k', dx - 27, LOW + up, 3)
        l.por_suelo(b + dx, LOW + up, 'el segundo hueco del interruptor negro: hacen falta los dos')
    l.spikes(-1, LOW, 1, 'L').por_suelo(l.x - 1, LOW, 'el borde: quedarse corto y patear no vale')
    l.land(11, LOW)
    l.check(-7, LOW)
    tramo(l, 'garganta', 'saltar corto bajo el techo, y los negros', o, LOW + 1, LOW, solid=['black'], via=[(o + 23, LOW + 1), (b + 8, LOW + 1), (b + 18, LOW + 1)])


def h_lanzado(l):
    """El muelle deja justo en el que arranca, ese lanza hasta otro que arranca, y el otro, a la orilla: todo sin pisar suelo."""
    o = l.x
    l.gap(62)
    l.spring(-63, LOW + 1).por_suelo(o - 1, LOW + 1, 'el muelle: al bloque de arriba no se llega saltando')
    with l.at(o):
        l.zip(6, LOW + 8, 3, across=10).por('el tiron: se cae en el desde el muelle y lanza hasta el siguiente')
        l.zip(32, LOW + 7, 4, across=10).por('el segundo tiron: se coge volando, y lanza hasta la otra orilla')
    l.land(11, LOW + 2)
    l.check(-7, LOW + 2)
    tramo(l, 'lanzado', 'del muelle a un tiron, de ese al otro, y a la orilla', o, LOW, LOW + 2, via=[(o + 7, LOW + 8, 2, 1), (o + 17, LOW + 8, 2, 1), (o + 33, LOW + 7, 2, 1), (o + 43, LOW + 7, 2, 1)])


def h_chimenea(l):
    """Lo unico que no es correr: el aire caliente sube, y la pared del fondo no se salta. (Una chimenea a patadas no cabe aqui: el fuego va a ocho casillas y alcanzaba hasta al que no fallaba.)"""
    o = l.x
    l.land(9, LOW + 2)
    l.wind(-7, LOW + 14, 7, 12, vy=-115)    # el aire caliente que empuja el fuego: saltar dentro, y arriba sin soltar la carrera
    l.land(12, LOW + 12)
    l.check(-8, LOW + 12)
    l.por_suelo(o + 9, LOW + 12, 'la pared: diez casillas, que solo se suben con el aire')
    tramo(l, 'subida', 'saltar dentro del aire caliente sin perder la carrera', o, LOW + 2, LOW + 12)


def h_cuesta(l):
    """Cuesta abajo, de zancada en zancada."""
    o, h = l.x, LOW + 12
    l.gap(36)
    with l.at(o):
        l.crumble(6, h - 1, 3).por('cede')
        l.falling(16, h - 3).por('se cae')
        l.crumble(26, h - 5, 3).por('cede: el ultimo antes de la orilla')
    l.spikes(-1, h - 8, 1, 'L').por_suelo(l.x - 1, h - 8, 'el borde: quedarse corto y patear no vale')
    l.land(11, h - 8)
    l.check(-7, h - 8)
    tramo(l, 'cuesta', 'cuesta abajo por lo que cede y lo que se cae', o, h, h - 8, via=[(o + 7, h - 1), (o + 17, h - 3), (o + 27, h - 5)])


def h_interruptores(l):
    """Los dos interruptores del horno, ahora de paso: uno arriba y otro abajo, y la compuerta se abre justo cuando se llega."""
    o, h = l.x, LOW + 4
    l.gap(9)
    with l.at(o): l.touch(5, h + 6, 2).por('el de arriba: salto entero, y se coge en lo mas alto')
    l.land(7, h)
    l.land(10, h - 4)
    with l.at(o): l.touch(21, h - 3, 2).por('el de abajo: saltar la zanja es lo facil, pero hay que bajar a por el')
    l.por_suelo(o + 21, h - 4, 'la zanja: se cruza de un salto, y ese es el error')
    l.land(20, h)
    with l.at(o):
        l.stone(35, h + 4, h + 18, 2)
        l.gate(35, h + 3, 2, 3, up=3, group=2).por('la compuerta: se abre en lo que se tarda en llegar desde la zanja')
    l.por_suelo(o + 35, h + 8, 'estorbo: la roca que sujeta la compuerta; por arriba no se pasa')
    l.check(-7, h)
    tramo(l, 'interruptores', 'uno arriba y otro abajo, sin frenar', o, h, h)


def h_escalones(l):
    """Subir a la carrera por escalones que ceden."""
    o, h = l.x, LOW + 4
    l.gap(32)
    with l.at(o):
        for k, why in enumerate(('el primer escalon: cede', 'el segundo', 'el tercero', 'el ultimo: de aqui, a la orilla')): l.crumble(4 + 7 * k, h + 3 * (k + 1), 3).por(why)
    l.spikes(-1, h + 14, 1, 'L').por_suelo(l.x - 1, h + 14, 'el borde: quedarse corto y patear no vale')
    l.land(11, h + 14)
    l.check(-7, h + 14)
    tramo(l, 'escalones', 'subir por lo que cede, sin pararse en ninguno', o, h, h + 14, hi=46, via=[(o + 5 + 7 * k, h + 3 * (k + 1)) for k in range(4)])


def h_salto(l):
    """El salto largo: catorce casillas de caida. No hay que acertar, hay que atreverse: quien se asoma andando cae en las puas del pie."""
    o, h = l.x, LOW + 18
    l.land(24, h - 14)
    l.spikes(-24, h - 13, 5).por_suelo(o, h - 13, 'el pie del barranco: dejarse caer pegado a la pared no vale, hay que saltar')
    l.check(-7, h - 14)
    tramo(l, 'salto', 'saltar el barranco a la carrera', o, h, h - 14, hi=46)


def h_recta(l):
    """Lo ultimo, y de todo: lo que se cae, lo que cede y el que arranca, que lanza hasta la orilla de la puerta."""
    o, h = l.x, LOW + 4
    l.gap(54)
    with l.at(o):
        l.falling(6, h).por('se cae')
        l.crumble(16, h + 1, 3).por('cede')
        l.zip(26, h + 1, 3, across=8).por('arranca, y su lanzamiento es lo unico que llega a la orilla de la puerta')
    l.spikes(-1, h + 1, 1, 'L').por_suelo(l.x - 1, h + 1, 'el borde: quedarse corto y patear no vale')
    h += 1
    l.land(20, h)
    with l.at(l.x - 20): l.spikes(7, h + 1, 2).por_suelo(l.x + 7, h + 1, 'el ultimo salto, a la carrera y con la puerta delante')
    tramo(l, 'recta', 'lo que se cae, lo que cede y lo que arranca, y la puerta', o, h - 1, h, via=[(o + 7, h - 1), (o + 17, h), (o + 27, h, 2, 1), (o + 35, h, 2, 1)])
    l.h = h
    l.door(16, h)


def build(l):
    l.fill(106, ROCK, 1, LOW)
    l.fill(ROCK, EAST, 1, HIGH)
    for room in (boca, negro, chimenea, tirones, casetes, bajada, flecha, horno, prensas, horno_abajo, h_salida, h_derrumbe, h_garganta, h_lanzado, h_chimenea, h_cuesta, h_interruptores, h_escalones, h_salto, h_recta): room(l)
