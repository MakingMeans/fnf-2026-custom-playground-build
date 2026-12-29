"""Hakurei II (Lost World), rehecho el 28/12/2026 hasta el camino en el que sale Raymond (la escena y la carrera de detras siguen). Lo llama build_platform_levels.py.

La idea: **el ultimo examen no ensena nada nuevo: junta**. Cada sala son dos piezas de dos niveles distintos que se necesitan, y ninguna pareja se repite. El santuario se recorre por tres
plantas (derecha, izquierda y derecha). Papel: .claude/paralelo/plataformas/hakurei.md. Pruebas: tools/platform_check/atajos.py hakurei.
"""
LOW, MID, TOP, HIGH = 6, 36, 75, 99
EAST = 159


def entrada(l):
    """Nube y casetes: desde el suelo no se llega a los colores; desde la nube, si, y se cae en el que este."""
    f = TOP - 12
    l.cave(1, 32, f, HIGH - 5, 2, salt=3)
    l.put(3, f + 1, 'S')
    l.cloud(10, f + 3).por('la nube: el bote llega a los colores, y saltando no')
    for x, color, why in ((17, '1', 'un color'), (20, '2', 'y el otro, al lado: se cae en el que este, sin esperar')):
        l.cas(color, x, f + 9)
        l.por_suelo(x, f + 9, why)
    l.fill(26, 32, f, TOP)
    for k in range(3, 13): l.spikes(25, f + k, 1, 'L')
    l.por_suelo(25, f + 12, 'el muro pincha: de la nube no se sube pateando')
    l.sala('entrada', 'nube y casetes: el bote, y caer en el que este', (0, 40, f - 2, HIGH), (3, f), (29, TOP, 19), via=[(11, f + 3), (20, f + 9)], own=(1, 31), dir=1)


def tiron(l):
    """Bloque que arranca y cristal: el tiron no llega solo, y sin el tampoco se llega al cristal."""
    l.carve(32, 36, TOP, TOP + 12)
    l.check(33, TOP)
    l.cave(36, 80, TOP, TOP + 15, 2, salt=5)
    l.carve(36, 81, TOP - 6, TOP).spikes(36, TOP - 5, 45)
    l.por_suelo(36, TOP - 5, 'el foso')
    l.zip(37, TOP, 3, across=8).por('el tiron: lanza hasta el cristal')
    l.crystal(61, TOP + 4).por('el cristal: el salto que le falta al tiron')
    l.spikes(80, TOP, 1, 'L').por_suelo(80, TOP, 'el borde: quedarse corto y patear no vale')
    l.sala('tiron', 'tiron y cristal: uno lleva al otro', (28, 90, TOP - 7, HIGH), (33, TOP), (83, TOP, 14), via=[(45, TOP), (61, TOP + 4)], own=(35, 81), dir=1, carries=False)  # antes de ella no hay cristales


def corriente(l):
    """Viento y burbuja: la burbuja mete en la corriente, y la corriente sube lo que falta."""
    l.check(82, TOP)
    l.carve(80, 86, TOP, TOP + 14)
    l.cave(86, 124, TOP - 6, HIGH - 4, 2, salt=7)
    l.spikes(86, TOP - 5, 38).por_suelo(86, TOP - 5, 'el foso')
    l.bubble(92, TOP + 3).por('la burbuja: hay que sacarla de lado para caer en la corriente')
    l.wind(106, TOP + 12, 4, 17, vy=-115)
    l.fill(114, 124, TOP - 6, TOP + 6)
    l.por_suelo(114, TOP + 6, 'seis por encima: solo se llega desde la corriente')
    l.sala('corriente', 'burbuja y viento: una mete en el otro', (76, 128, TOP - 7, HIGH), (82, TOP), (120, TOP + 6, 14), via=[(92, TOP + 4), (107, TOP + 6)], own=(84, 116), dir=1, carries=False)  # el cristal de antes no se puede guardar: sin gastarlo no se sale de su sala


def pozo(l):
    """Caida larga hasta la planta de en medio, y la primera vez que la pared y el pilar van juntos."""
    l.carve(124, 136, MID, TOP + 18)
    l.check(121, TOP + 6)
    l.sala('caida', 'dejarse caer', (112, 138, MID - 2, HIGH), (121, TOP + 6), (130, MID, 8), dir=1, own=(120, 136), sky=True)


def pared(l):
    """Pared y pilar con puas: se sube pateando, entre golpe y golpe."""
    l.check(130, MID)
    l.carve(112, 124, MID, MID + 5)
    l.carve(108, 114, MID, MID + 22)
    l.skewer(110, MID + 28, 9, 9, period=150).por('el pilar cae por el pozo: se patea entre golpe y golpe')
    l.carve(96, 108, MID + 14, MID + 22)
    l.sala('pared', 'pared y pilar: patear entre golpe y golpe', (92, 138, MID - 2, MID + 25), (130, MID), (103, MID + 14, 8), dir=-1, own=(106, 126), kick=True, sky=True)


def campanas(l):
    """Plumas e interruptores: se vuela tocando los dos, y la segunda pluma se coge antes de que se acabe la primera."""
    f = MID + 14
    l.check(103, f)
    l.cave(52, 96, MID, MID + 23, 2, salt=9)
    l.spikes(52, MID + 1, 44).por_suelo(52, MID + 1, 'el suelo de la gran sala: aqui se vuela')
    l.feather(96, f + 3).por('la pluma, en el borde: la sala mide cuarenta y cuatro casillas')
    l.fill(76, 79, MID + 12, MID + 23).fill(64, 67, MID, MID + 12)
    l.por_suelo(76, MID + 12, 'obliga a volar por abajo')
    l.spikes(64, MID + 13, 3).por_suelo(64, MID + 13, 'y ahora por arriba, sin posarse')
    n = len(l.things)
    l.touch(83, MID + 9).por('una campana, abajo')
    l.feather(73, MID + 9).por('la segunda pluma: con una sola no se llega a la otra orilla')
    l.touch(70, MID + 16).por('la otra, arriba')
    l.carve(44, 52, f, f + 6)
    l.gate(49, f + 6, 2, 6, up=6).por('la compuerta: se ve al echar a volar')
    l.sala('campanas', 'plumas e interruptores: tocar los dos volando', (42, 110, MID - 2, MID + 26), (103, f), (46, f, 6), dir=-1, own=(50, 100), via=[(96, f + 4), n, n + 1, n + 2])


def viaje(l):
    """Llave y bloque con flecha: hay que dirigirlo hasta la llave, y la puerta esta al salir."""
    f = MID + 14
    l.check(46, f)
    l.cave(15, 44, MID, MID + 23, 2, salt=11)
    l.carve(12, 15, f, f + 8)     # la repisa de la puerta: con la puerta en el borde habia que abrirla en el aire
    l.spikes(15, MID + 1, 29).por_suelo(15, MID + 1, 'el fondo')
    l.mover(41, f, -23).por('el bloque con flecha: el foso mide veintinueve casillas')
    l.fill(32, 35, f + 2, MID + 23).spikes(32, f + 1, 3, 'V').por_suelo(32, f + 1, 'obliga a bajar')
    l.fill(23, 26, MID, f - 3).spikes(23, f - 2, 3).por_suelo(23, f - 2, 'obliga a subir, y no se pisa: de el a la puerta se llegaba de un salto, sin el bloque')
    l.key(24, f + 6).por('la llave: hay que ir por arriba y saltar a cogerla sin perder el bloque')
    l.carve(4, 12, f, f + 3)
    l.fill(10, 12, f + 3, f + 3)
    l.lock(10, f + 2).por('la puerta: se ve desde el otro lado')
    l.sala('viaje', 'llave y bloque con flecha: llevarlo hasta ella', (2, 52, MID - 2, MID + 26), (46, f), (6, f - 4, 4), dir=-1, own=(6, 48), via=[(33, f - 3), (24, f + 3)], fall=True, sky=True)


def madera(l):
    """Suelo que muerde y bloque que cae: uno no espera y el otro no deja volver."""
    l.carve(4, 10, LOW, MID + 14)
    l.check(12, LOW)        # fuera del pozo: cayendo pegado a la pared no se dejaba atras sin tocarla
    l.carve(10, 18, LOW, LOW + 12)
    l.cave(18, 60, LOW, LOW + 15, 2, salt=13)
    l.carve(18, 55, 0, LOW)
    l.falling(25, LOW).por('se cae: no espera')
    l.plank_at(35, LOW, 3)
    l.por_suelo(35, LOW, 'la tabla del que muerde: sin costados, que por ellos se pateaba sin pisarlo')
    l.creep(35, LOW).por('muerde: se pisa una vez, y se sigue')
    l.falling(45, LOW + 1).por('se cae, y a la orilla hay siete')
    l.spikes(54, LOW, 1, 'L').por_suelo(54, LOW, 'el borde: quedarse corto y patear no vale')
    l.sala('madera', 'el que cae y el que muerde, sin pararse', (1, 64, 0, MID + 16), (8, LOW), (58, LOW, 13), dir=1, own=(16, 55), via=[(26, LOW), (36, LOW), (46, LOW + 1)], sky=True)


def prensa(l):
    """Prensa y suelo que cede: se cruza por encima de la prensa cuando esta abajo."""
    l.carve(60, 66, LOW, LOW + 13)
    l.check(58, LOW)
    l.cave(66, 107, LOW, LOW + 17, 2, salt=15)
    l.carve(66, 103, 0, LOW)
    l.crumble(73, LOW, 3).por('cede: se espera aqui un momento, y solo uno')
    l.press(83, LOW + 6, 3, 2, 6, period=130).por('la prensa: abajo, es el suelo que falta')
    l.fill(83, 86, LOW + 7, LOW + 18).por_suelo(83, LOW + 7, 'libre: la guia de la prensa: sube hasta el techo, y encima no se puede quedar nadie')
    l.fill(86, 103, LOW + 9, LOW + 18).por_suelo(86, LOW + 9, 'libre: techo bajo tras la prensa: subida, lanza; sin el, desde su costado se volaba hasta la orilla')
    l.crumble(93, LOW, 3).por('cede: el salto a la orilla')
    l.spikes(102, LOW, 1, 'L').por_suelo(102, LOW, 'el borde: quedarse corto y patear no vale')
    l.sala('prensa', 'prensa y suelo que cede: pisarla cuando baja', (54, 111, 0, LOW + 20), (59, LOW), (105, LOW, 14), dir=1, own=(64, 103), monta=True, via=[(74, LOW), (84, LOW), (94, LOW)])


def santuario(l):
    """Todo: la puerta se ve al entrar, y la llave pide casetes, pared, burbuja y un interruptor."""
    l.carve(107, 155, LOW, LOW + 24)
    l.check(109, LOW)
    l.carve(155, EAST, LOW, LOW + 3)
    l.lock(155, LOW + 2).por('la puerta del santuario: se ve al entrar')
    l.spikes(121, LOW + 1, 22).por_suelo(121, LOW + 1, 'el patio del santuario')
    l.fill(155, 157, LOW + 3, LOW + 3)
    l.cas('1', 117, LOW + 4)
    l.por_suelo(117, LOW + 4, 'el primer escalon')
    l.cas('2', 111, LOW + 8)
    l.por_suelo(111, LOW + 8, 'el segundo, al otro lado')
    l.stone(119, LOW + 12, LOW + 12, 7)
    l.por_suelo(119, LOW + 12, 'la repisa de la burbuja')
    l.bubble(130, LOW + 15).por('la burbuja: de lado, hasta la llave')
    l.key(141, LOW + 14).por('la llave: al cogerla se cae al lado de la puerta')
    l.sala('santuario', 'casetes, burbuja y llave: todo lo del santuario', (101, 163, LOW - 3, LOW + 27), (111, LOW), (157, LOW, 2), dir=1, own=(108, 157), via=[(118, LOW + 4), (112, LOW + 8), (122, LOW + 12), (130, LOW + 16)], beam=1500)


def build(l):
    l.fill(0, EAST, 1, HIGH)
    for room in (entrada, tiron, corriente, pozo, pared, campanas, viaje, madera, prensa, santuario): room(l)
