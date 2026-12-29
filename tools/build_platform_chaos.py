"""World of Chaos (W3X), rehecho el 28/12/2026 (el: «mas largos todavia, con mas dinamicas, que no se pueda saltar una cosa porque si»). Lo llama build_platform_levels.py.

La idea: **aqui no hay suelo, hay aire**. La puerta se ve nada mas llegar, al otro lado del puente; Raymond lo pisa, se cae entero y hay que volver a ella subiendo por dentro de la torre.
Cada piso ensena una forma de ir por el aire (nube, nube rosa, corriente, racha, burbuja y pluma), le da la vuelta y se la pasa al siguiente. Se sale por el tejado y se cae sobre la puerta.
Debajo del puente, nada hasta el fondo del todo (lo pidio el). Papel: .claude/paralelo/plataformas/chaos.md. Pruebas: tools/platform_check/atajos.py chaos.
"""
BX, TOP, HIGH = 66, 104, 164          # donde empieza el puente, el suelo de la puerta y el alto del nivel
T0, T1 = BX + 24, BX + 84             # las dos caras de la torre (90 y 150)
ROOF = 122                            # el tejado de la torre
FLOOR = 4                             # el fondo, debajo del puente


def llegada(l):
    """El paseo hasta el puente: una nube, un muelle y lo que cede, con suelo debajo. Quien falla pierde tiempo y no la vida."""
    l.fill(0, 14, 1, TOP - 8).put(3, TOP - 7, 'S')
    l.cloud(8, TOP - 5).por('la primera nube: se ve subir y bajar antes de necesitarla')
    l.fill(14, 24, 1, TOP + 2)
    l.por_suelo(14, TOP + 2, 'diez casillas: saltando no se llega, desde la nube que sube si')
    l.fill(24, 40, 1, TOP - 14).fill(24, 26, TOP - 14, TOP - 6)
    l.crumble(30, TOP + 2, 3).por('cede, con suelo debajo: caerse cuesta volver a empezar el salto')
    l.spring(28, TOP - 13).por_suelo(28, TOP - 13, 'libre: por aqui se sale del foso si se cae')
    l.spring(25, TOP - 5).por_suelo(25, TOP - 5, 'libre: el segundo muelle, de vuelta al borde')
    l.spikes(39, TOP + 2, 1, 'L').por_suelo(39, TOP + 2, 'el borde: quedarse corto y patear no vale')
    l.fill(40, 48, 1, TOP + 2)
    l.hill(18, TOP + 8, 5).hill(41, TOP + 6, 6)
    l.fill(48, 56, 1, TOP - 4)
    l.plank_at(50, TOP - 1, 4)
    l.por_suelo(50, TOP - 1, 'libre: el escalon para bajar y volver a subir sin perder la carrera')
    l.fill(56, BX, 1, TOP)
    l.check(BX - 6, TOP)
    l.sala('llegada', 'el bote de la nube', (0, 28, TOP - 12, HIGH), (3, TOP - 8), (18, TOP + 2, 5), sky=True, via=[(9, TOP - 5)])
    l.sala('foso', 'correr por lo que cede, con suelo debajo', (16, BX + 2, TOP - 16, HIGH), (20, TOP + 2), (BX - 4, TOP, 5), sky=True)


def puente(l):
    """La puerta, ahi mismo. Raymond pisa el puente y BF cae hasta abajo, sin peligro."""
    l.extra['event'] = dict(kind='bridge', at=BX + 6)
    l.bridge(BX, TOP, 14).por('el puente: Raymond lo tira')
    l.fill(BX, BX + 14, 1, FLOOR)
    l.fill(BX + 14, T1, 1, TOP)
    l.fill(T0, T1, TOP, ROOF)
    l.put(BX + 18, TOP + 1, 'D')
    l.carve(BX + 14, T0, FLOOR, FLOOR + 5)
    l.check(BX + 12, FLOOR)
    l.paso('puente', (BX, TOP), (BX + 16, FLOOR, 4))


def pie(l):
    """El pie del castillo: lo ultimo que se pisa con calma."""
    l.cave(T0, 138, FLOOR, 17, 2, salt=3)
    l.carve(98, 126, 1, FLOOR).spikes(98, 2, 28)
    l.por_suelo(98, 2, 'el foso del pie de la torre')
    l.crumble(105, FLOOR + 1, 3).por('cede: a siete casillas')
    l.crumble(115, FLOOR + 1, 3).por('cede: a otras siete, y ocho hasta la orilla')
    l.spikes(125, FLOOR, 1, 'L').por_suelo(125, FLOOR, 'el borde: quedarse corto y patear no vale')
    l.sala('pie', 'correr por lo que cede, sin pararse', (BX + 14, 142, 0, 19), (T0 - 6, FLOOR), (133, FLOOR, 4), via=[(106, 5), (116, 5)], own=(94, 126), dir=1)


def chimenea(l):
    """Patear hacia arriba: a la derecha hay un hueco para coger aire y, a la izquierda, a la pared le falta un trozo."""
    l.check(133, FLOOR)
    l.carve(136, 141, FLOOR, 27)
    l.fill(134, 136, FLOOR + 5, 22)
    l.por_suelo(134, FLOOR + 5, 'la pared de la izquierda: se pasa por debajo')
    l.carve(141, 143, 12, 14)
    l.por_suelo(141, 12, 'libre: a media subida, un hueco donde coger aire: con puas en los dos lados, el jugador simulado mas torpe no la acababa')
    l.spikes(136, 18, 1, 'R')
    l.por_suelo(136, 18, 'a la pared de la izquierda le falta un trozo: hay que cambiar el ritmo')
    l.carve(128, 136, 22, 31)
    l.sala('chimenea', 'patear de una pared a la otra', (126, 146, 1, 30), (133, FLOOR), (131, 22, 5), wide=5, via=[(139, 14)], own=(134, 144), kick=True, dir=1)


def nubes(l):
    """El bote: solo se llega saltando cuando la nube sube. La primera, sobre el suelo; la segunda, sobre las puas."""
    l.check(131, 22)
    l.cave(100, 128, 22, 42, 2, salt=6)
    l.carve(92, 100, 29, 42)
    l.fill(116, 122, 22, 32)
    l.cloud(125, 25).por('la primera, sobre el suelo: diez casillas arriba no se llega sin ella')
    for k in range(23, 33): l.spikes(122, k, 1, 'R')
    l.por_suelo(122, 31, 'el muro pincha: entre el y el de enfrente no se sube pateando')
    l.carve(100, 116, 18, 32).spikes(100, 19, 16)
    l.por_suelo(100, 19, 'el foso de la segunda nube')
    l.cloud(104, 26).por('la segunda, sobre las puas: se cae en ella de lejos y se sale cuando sube')
    l.fill(92, 100, 22, 33)
    for k in range(24, 34): l.spikes(100, k, 1, 'R')
    l.por_suelo(100, 32, 'y este otro, igual: el bote o nada')
    l.por_suelo(99, 33, 'siete por encima de la segunda')
    l.sala('nubes', 'saltar cuando la nube sube', (88, 144, 16, 44), (131, 22), (96, 33, 5), via=[(125, 25), (105, 26)], own=(95, 128, 16, 34), dir=-1, sky=True)


def rosas(l):
    """Una vez cada una, en zigzag y hacia arriba; la tercera deja debajo de un techo y hay que volver."""
    l.check(99, 33)         # en el filo por el que se llega
    l.carve(90, 106, 33, 60)
    l.puff(100, 36).por('la primera rosa: aguanta una vez')
    l.puff(94, 40).por('la segunda, al otro lado')
    l.puff(100, 45).por('la tercera, debajo del techo: hacia arriba no hay salida')
    l.puff(93, 50).por('la cuarta: de lado, por debajo del techo, y de ella arriba')
    l.carve(100, 106, 33, 33)
    for k in range(34, 58): l.spikes(90, k, 1, 'R')
    for k in range(34, 53): l.spikes(105, k, 1, 'L')
    l.por_suelo(90, 57, 'aqui no se sube pateando: de nube en nube')
    l.por_suelo(105, 52, 'ni por este lado')
    l.fill(96, 106, 54, 55)
    l.por_suelo(100, 55, 'libre: el techo de la tercera y el suelo del piso siguiente: se rodea por la izquierda')
    l.sala('rosas', 'de nube en nube, una vez cada una', (86, 110, 31, 62), (96, 33), (103, 55, 5), via=[(101, 36), (95, 40), (101, 45), (94, 50)], own=(90, 106, 33, 56), sky=True)


def corriente(l):
    """La primera sube a la repisa; en la segunda hay puas arriba, y se baja pulsando abajo. La tercera es el ascensor al piso siguiente."""
    l.check(103, 55)
    l.cave(106, 148, 55, 71, 2, salt=9)
    l.carve(106, 140, 50, 55).spikes(106, 51, 34)
    l.por_suelo(106, 51, 'el foso de las corrientes')
    l.wind(109, 67, 4, 16, vy=-110)          # sube a la repisa: sin ella son nueve casillas mas arriba y once mas alla
    l.fill(116, 121, 51, 64)
    l.por_suelo(118, 64, 'la repisa entre las dos')
    l.wind(127, 69, 6, 18, vy=-110)
    l.fill(125, 136, 69, 73).spikes(125, 68, 11, 'V').por_suelo(125, 68, 'arriba, puas: hay que salir de la corriente a tiempo, o bajar')
    l.fill(140, 148, 50, 57)
    l.sala('corriente', 'dejarse subir y salir a tiempo', (100, T1, 49, 74), (103, 55), (142, 57, 13), via=[(110, 63), (120, 64), (130, 62)], own=(105, 141, 49, 74), dir=1, sky=True)


def rachas(l):
    """El viento, de lado y a ratos: el foso solo se cruza cuando sopla."""
    l.check(141, 57)
    l.carve(142, 148, 57, 90)
    l.wind(143, 80, 5, 23, vy=-120)          # el ascensor
    l.cave(94, 142, 76, 87, 1, salt=13)
    l.carve(104, 130, 73, 76).spikes(104, 74, 26)
    l.por_suelo(104, 74, 'el foso de las rachas: veintiseis casillas, y un salto da doce')
    l.wind(102, 86, 28, 12, vx=-420, period=170, on=110)
    l.plank_at(116, 76, 3)
    l.por_suelo(116, 76, 'la tabla de en medio: se cae en ella con la racha y se sale con la misma, si no se para')
    l.sala('rachas', 'saltar con la racha a favor', (92, T1, 56, 90), (142, 57), (99, 76, 9), via=[(138, 76), (117, 76)], own=(103, 146, 70, 88), dir=-1, sky=True)


def burbujas(l):
    """Apuntar la salida: hacia arriba, en diagonal y de lado."""
    l.check(99, 76)
    l.carve(92, 98, 76, 102)
    l.carve(92, 148, 91, 103)
    l.fill(98, 140, 88, 91).spikes(98, 92, 30).por_suelo(98, 92, 'el suelo de la galeria de las burbujas')
    l.bubble(95, 82).por('la primera, hacia arriba: dieciseis casillas no se saltan')
    l.bubble(95, 91).por('la segunda: hay que sacarla en diagonal, hacia la galeria')
    l.bubble(104, 96).por('la tercera, de lado: abajo hay puas')
    l.bubble(112, 95).por('la cuarta, en diagonal')
    l.bubble(120, 97).por('la quinta, de lado, hasta la repisa')
    l.fill(128, 148, 88, 95)     # las burbujas, a ocho casillas: a nueve habia que clavarlas
    l.sala('burbujas', 'apuntar cada burbuja', (90, T1, 74, 106), (99, 76), (141, 95, 8), via=[(95, 83), (95, 92), (104, 97), (112, 96), (120, 98)], own=(91, 129, 77, 103), ajeno=['aire'], dir=1, sky=True)


def pluma(l):
    """Volar por dentro de la torre: a la derecha, a la izquierda y al tejado. La segunda pluma da el tiempo que falta."""
    l.check(143, 95)
    l.carve(141, 148, 95, 112)
    l.feather(145, 98).por('la pluma: es lo unico que sube por aqui')
    l.carve(112, 141, 106, 112)
    l.fill(128, 131, 112, 112).spikes(128, 111, 3, 'V').por_suelo(128, 111, 'por abajo; el hueco, de tres casillas: con dos, el jugador simulado mas torpe se mataba casi siempre ahi')
    l.spikes(112, 107, 29).por_suelo(112, 107, 'el suelo, puas: aqui no se anda')
    l.fill(121, 124, 107, 107).spikes(121, 108, 3).por_suelo(121, 108, 'y por arriba')
    l.feather(132, 108).por('la segunda: sin ella se acaba el vuelo antes del tejado; desde arriba no se vuelve a por ella')
    l.carve(112, 118, 107, ROOF)
    for k in range(111, ROOF + 1): l.spikes(112, k, 1, 'R').spikes(117, k, 1, 'L')
    l.por_suelo(112, ROOF - 1, 'el hueco del tejado, forrado: pateando no se sube')
    l.por_suelo(117, ROOF - 1, 'ni por este lado')
    l.sala('pluma', 'volar entre las puas', (104, T1, 93, HIGH), (142, 95), (120, ROOF, 6), via=[(145, 99), (132, 109), (129, 107)], own=(110, 148, 98, ROOF), sky=True, dir=-1)


def cima(l):
    """Por el tejado y al aire: nube, burbuja y pluma, seguidas, y se cae sobre la puerta."""
    l.check(110, ROOF)      # a la izquierda del hueco: por ahi pasa todo el mundo, tambien quien sale volando
    l.fill(100, 104, ROOF, ROOF + 14)
    for k in range(ROOF + 1, ROOF + 15): l.spikes(104, k, 1, 'R')
    l.por_suelo(104, ROOF + 6, 'la primera torre: aqui no se patea, se va por el aire')
    l.cloud(107, ROOF + 3).por('la nube: el bote llega a la burbuja, y saltando no')
    l.bubble(107, ROOF + 12).por('la burbuja: hacia arriba y a la izquierda, por encima de la torre')
    l.fill(90, 94, ROOF, ROOF + 30).spikes(94, ROOF + 1, 6)
    l.por_suelo(94, ROOF + 1, 'entre las dos torres no hay donde pararse')
    l.por_suelo(92, ROOF + 30, 'la segunda torre: dieciseis casillas mas, y es la unica que tapa la puerta')
    l.feather(98, ROOF + 15).por('la pluma: lo unico que pasa por encima de la segunda torre')
    l.sala('cima', 'nube, burbuja y pluma, seguidas', (68, 130, TOP - 2, HIGH), (121, ROOF), (84, TOP, 5), via=[(107, ROOF + 3), (107, ROOF + 13), (98, ROOF + 16), (92, ROOF + 31)], own=(82, 121, ROOF, HIGH), sky=True, dir=-1)


def build(l):
    for room in (llegada, puente, pie, chimenea, nubes, rosas, corriente, rachas, burbujas, pluma, cima): room(l)
