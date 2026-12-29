"""The Uprising (W1X), rehecho el 28/12/2026 (el: «mas largos todavia, con mas dinamicas, que no se pueda saltar una cosa porque si»). Lo llama build_platform_levels.py.

El asalto a un castillo de tres plantas, y la idea que lo une: **la puerta se ve antes que la llave, y se vuelve por otro sitio**. La planta baja se cruza hacia la derecha, la de en medio
hacia la izquierda y el tejado otra vez hacia la derecha; al final, la caida al patio donde espera Raymond. Todo el castillo es roca maciza y las salas se tallan dentro: no hay por
donde saltarse una. Papel: .claude/paralelo/plataformas/uprising.md. Pruebas: tools/platform_check/atajos.py uprising.
"""
A, B, C, HIGH = 6, 40, 66, 86      # el suelo de cada planta y el alto del nivel
EAST = 192                         # la cara de fuera del castillo


def patio(l):
    """Sin peligro: la puerta delante, y la llave de camino, si se mira arriba."""
    l.fill(0, 28, 1, A)
    l.put(3, A + 1, 'S')
    l.plank_at(7, 11, 4)
    l.key(13, 17).por('la llave, a la vista desde la salida: se coge corriendo por arriba, sin volver atras')
    l.por_suelo(7, 11, 'el escalon a la llave: desde el suelo no se llega')
    l.lock(25, A + 2).por('la primera puerta: ensena que llave y puerta van juntas')
    l.carve(24, 30, A, A + 2)
    l.sala('patio', 'llevar la llave a su puerta', (0, 34, 1, HIGH), (3, A), (28, A, 2), sky=True)


def pilares(l):
    """Tres pilares en ola: corriendo se pasan los tres seguidos si se entra con el primero."""
    l.cave(29, 70, A, 14, 1, salt=4)
    l.carve(28, 31, A, A + 4)
    l.fill(43, 52, A, 8)
    l.carve(58, 61, A - 2, A).spikes(58, A - 1, 3)
    for x, phase, drop, why in ((36, 0, 7, 'el primero: se le ve caer desde la puerta'), (46, -48, 5, 'sobre un escalon: hay que saltar entre dos golpes'),
                                (54, -92, 7, 'el tercero, con el foso detras: pasar y saltar es lo mismo')):
        l.skewer(x, 22, 9, drop, period=170, phase=phase % 170).por(why)
    l.por_suelo(58, A - 1, 'el foso del tercer pilar: no vale pasar mirando solo hacia arriba')
    l.check(66, A)
    l.sala('pilares', 'correr con la ola: el pilar avisa y el siguiente cae cuando ya has pasado', (22, 76, 1, 24), (29, A), (69, A, 4))


def vuelta(l):
    """La puerta, abajo y a la vista; la llave, arriba al fondo. Se sube de un tiron, se corre por lo que cede y se vuelve por el piso de en medio."""
    l.carve(70, 73, A, A + 4)
    l.cave(73, 106, A, 26, 1, salt=7)
    l.fill(84, 106, A, 9)
    l.carve(84, 108, A, A + 2)
    l.lock(84, A + 2).por('la puerta, delante nada mas entrar')
    l.carve(76, 80, A - 1, A)
    l.zip(76, A, 4, up=15).por('el montacargas: lo unico que llega al piso de arriba')
    l.crumble(84, 21, 4).por('cede: por aqui no se vuelve')
    l.crumble(91, 21, 4).por('cede: por aqui no se vuelve')
    l.plank_at(98, 21, 3)
    l.por_suelo(98, 21, 'donde se coge la llave')
    l.key(103, 24).por('la llave, al fondo: al cogerla se cae al piso de en medio')
    l.spikes(93, 10, 3).por_suelo(93, 10, 'la vuelta es corriendo y con salto: se ven desde arriba, al ir')
    l.spikes(86, 10, 2).por_suelo(86, 10, 'el segundo salto de la vuelta, ya encima de la puerta')
    l.sala('vuelta', 'ir por arriba y volver por en medio con la llave', (64, 112, 1, 27), (71, A), (105, A, 2), via=[(77, 21), (86, 21)])


def foso(l):
    """Carrerilla, un salto a tope, una tabla y otro salto a tope."""
    l.carve(106, 110, A, A + 2)
    l.cave(110, 152, A, 17, 2, salt=9)
    l.check(110, A)
    l.carve(125, 148, 2, A).spikes(125, 3, 23)
    l.plank_at(136, A, 4)
    l.por_suelo(136, A, 'donde se cae el primer salto, que no da para volver a coger carrerilla')
    l.por_suelo(125, 3, 'el foso: sin fondo que pisar')
    l.spikes(148, A - 1, 1, 'L').por_suelo(148, A - 1, 'el borde: quien se queda corto no sube pateando')
    l.sala('foso', 'carrerilla y salto a tope, dos seguidos', (100, 156, 1, 19), (108, A), (150, A, 4))


def torre(l):
    """De la planta baja a la de en medio, pateando de una pared a la otra. Sin repisas: la patada que falla cuesta la subida y no una vida."""
    l.carve(150, 156, A, A + 4)
    l.check(153, A)
    l.carve(156, 162, A, 28)
    l.carve(162, 168, 23, 28)
    l.carve(168, 174, 23, B + 6)
    l.check(164, 23)
    for k in range(3): l.spikes(173, 33 + k, 1, 'L')
    l.por_suelo(173, 33, 'quitan un trozo de pared: en el segundo pozo ya no vale patear de cualquier manera')
    l.sala('torre', 'subir pateando de pared en pared, y descansar en medio', (146, 180, 1, 52), (152, A), (152, B, 6), via=[(158, 17), (165, 23), (171, 34)], own=(154, 176), kick=True, dir=1)


def interruptores(l):
    """La compuerta, al fondo. Se baja por la trampilla a por uno, y el montacargas de abajo dispara hasta el otro."""
    l.carve(150, 168, B, B + 6)
    l.cave(112, 150, B, B + 15, 2, salt=12)
    l.carve(120, 144, B - 11, B - 3)
    l.check(150, B)
    l.carve(138, 142, B - 3, B).plank_at(138, B, 4)
    l.por_suelo(138, B, 'la trampilla: se baja agachado y saltando')
    l.carve(125, 129, B - 3, B).plank_at(125, B, 4)
    l.por_suelo(125, B, 'por donde sale disparado el montacargas, y donde se vuelve a caer')
    l.touch(121, B - 9).por('el de abajo, al fondo: se ve al bajar')
    l.spikes(132, B - 10, 3).por_suelo(132, B - 10, 'para que por abajo tambien se corra')
    l.carve(125, 129, B - 12, B - 11)
    l.zip(125, B - 11, 4, up=9).por('el montacargas que devuelve arriba y dispara hasta el segundo')
    l.touch(127, B + 10).por('el de arriba: solo se llega saltando del montacargas en marcha')
    l.carve(108, 112, B, B + 3)
    l.gate(110, B + 3, 2, 3, up=3).por('la compuerta, al otro lado: se ve al salir de la trampilla')
    l.sala('interruptores', 'bajar a por uno y salir disparado a por el otro', (100, 158, B - 13, B + 18), (153, B), (106, B, 3), via=[(139, B - 9)])


def muerde(l):
    """Solo se pisa una vez. Son tres y hay que ir y volver: el que se salta al ir es el que queda para volver."""
    l.carve(104, 108, B, B + 5)
    l.cave(54, 104, B, B + 12, 1, salt=15)
    l.check(106, B)
    l.carve(98, 104, B - 7, B)                     # el pozo de la entrada
    l.carve(52, 98, B - 7, B - 4)                     # el paso de abajo
    l.fill(96, 98, B - 4, B - 4)
    l.lock(96, B - 5).por('la puerta, en el pozo de la entrada: se ve al llegar, y lleva por debajo de todo')
    l.carve(73, 91, B - 2, B).spikes(73, B - 1, 18)
    l.por_suelo(73, B - 1, 'el foso: lo unico que se pisa son los tres')
    for x, why in ((85, 'el primero de los cortos: si se pisa al ir, no se vuelve por el'), (80, 'el de en medio: a carrera se llega desde los dos lados'),
                   (75, 'el segundo de los cortos: si se pisa al ir, no se vuelve por el')):
        w = 4 if x == 80 else 3     # al de en medio se llega de un salto largo por los dos lados: siete casillas
        l.fill(x, x + w, B - 1, B)
        l.creep(x, B, w).por(why)
    l.key(57, B + 2).por('la llave, al fondo y con sitio para la carrerilla de vuelta')
    for x in (84, 68): l.spikes(x, B - 6, 2).por_suelo(x, B - 6, 'el paso de abajo, a la carrera')
    l.sala('muerde', 'ir y volver pisando cada bloque una sola vez', (48, 112, B - 9, B + 14), (106, B), (52, B - 7, 3), dir=-1, own=(54, 106), via=[(94, B)])


def montacargas(l):
    """La gran sala: dos montacargas que se cruzan y, arriba, uno que arranca y dispara hasta el tejado."""
    l.carve(28, 52, B-11, C)
    l.fill(46, 52, B-11, B-7)
    l.check(50, B-7)
    l.spikes(28, B-10, 18)
    l.por_suelo(28, B-10, 'el fondo: de un montacargas a otro no hay donde esperar')
    l.slide(39, B-8, 3, up=11, period=240).por('sube hasta cruzarse con el otro')
    l.slide(32, B+13, 3, up=-11, period=240, phase=0).por('baja mientras el primero sube: se cambia cuando se cruzan')
    l.zip(42, B+14, 3, up=6).por('dispara hasta el tejado: ni saltando ni pateando se llega')
    l.sala('montacargas', 'cambiar de montacargas cuando se cruzan, y saltar del que arranca', (24, 68, B-13, HIGH), (49, B-7), (54, C, 4), dir=-1, own=(26, 54), sky=True, via=[(40, B+2), (33, B+10), (43, B+14)])


def almenas(l):
    """Al aire: correr por lo que cede. Los huecos crecen, y despues suben."""
    l.check(55, C)
    l.carve(60, 87, C - 6, C).spikes(60, C - 5, 27)
    l.por_suelo(60, C - 5, 'el foso de las almenas: lo que cede no espera')
    l.crumble(66, C, 3).por('cede: a seis casillas')
    l.crumble(76, C, 3).por('cede: a siete, y ocho hasta la almena')
    l.carve(91, 115, C - 6, C).spikes(91, C - 5, 24)
    l.por_suelo(91, C - 5, 'el foso de las almenas que suben')
    l.crumble(96, C + 2, 3).por('cede: ahora, ademas, hacia arriba')
    l.crumble(104, C + 5, 3).por('cede: el mas alto, desde el se ve el bloque que arranca')
    l.fill(115, 122, C, C + 2)
    l.sala('almenas', 'correr por lo que cede sin pararse', (48, 124, C - 7, HIGH), (56, C), (117, C + 2, 4), sky=True, dir=1)


def salto(l):
    """El tiron del bloque, hacia delante: se llega a una pared, y hay que patearla."""
    l.check(117, C + 2)
    l.carve(122, 152, C - 6, C).spikes(122, C - 5, 30)
    l.por_suelo(122, C - 5, 'el foso del gran salto')
    l.zip(123, C + 2, 3, across=9, up=2).por('el bloque que arranca: saltando de el en marcha se llega al torreon; sin el, no')
    l.fill(152, 157, C, C + 9)
    l.sala('salto', 'saltar con el tiron del bloque y patear la pared', (108, 160, C - 7, HIGH), (117, C + 2), (154, C + 9, 4), sky=True, dir=1, own=(114, 150))


def ultima(l):
    """Todo junto: dos interruptores abren la reja, detras esta la llave, y la puerta es el suelo de la otra punta."""
    l.fill(188, EAST, C, HIGH)
    l.check(158, C)
    l.carve(161, 176, C - 5, C).spikes(161, C - 4, 15)
    l.por_suelo(161, C - 4, 'el foso: se cruza tres veces, y siempre a la carrera')
    l.crumble(167, C, 3).por('cede y vuelve: hay que cruzarlo tres veces')
    l.touch(168, C + 5, 2).por('el primero, de paso: saltando desde lo que cede')
    l.touch(186, C + 8, 2).por('el segundo, sobre la puerta: hay que patear la pared del fondo')
    l.carve(153, 157, C, C + 3)
    l.gate(155, C + 3, 2, 3, up=3, group=2).por('la reja de la llave: se ve nada mas bajar')
    l.key(154, C + 2).por('la llave, detras de la reja')
    l.carve(179, 181, C - 2, C)
    l.lock(179, C).por('la ultima puerta es el suelo: al abrirse, se cae')
    l.sala('ultima', 'dos interruptores, la llave y la puerta: correr, patear y volver', (150, EAST, C - 7, HIGH), (155, C + 9), (179, C - 4, 2), sky=True, dir=1, own=(155, 188), fall=True)


def caida(l):
    """Hacia abajo, de tabla en tabla: agachado y saltando, y mirando de que lado estan las puas de la siguiente."""
    l.carve(178, 188, A, C - 2)
    for k, h in enumerate(range(C - 9, A + 6, -7)):
        l.plank_at(178, h, 10)
        l.por_suelo(178, h, 'libre: va de pared a pared, no se rodea; frena la caida para ver la siguiente')
        x = 178 if k % 2 else 183
        l.spikes(x, h + 1, 5).por_suelo(x, h + 1, 'cambian de lado: se baja por donde no estan')
    l.carve(188, EAST + 1, A, A + 3)
    l.sala('caida', 'bajar por las tablas eligiendo el lado', (174, 198, 1, C + 2), (179, C - 3), (190, A, 3), dir=1, sky=True)


def build(l):
    """El castillo. Deja el cursor en el patio de fuera, donde Raymond enciende las trampas (columnas por las que no se ha pasado en ninguna planta)."""
    l.fill(28, EAST, 1, C)
    l.fill(24, 28, A + 3, C)
    for room in (patio, pilares, vuelta, foso, torre, interruptores, muerde, montacargas, almenas, salto, ultima, caida): room(l)
    l.trip()
    l.x = EAST
    l.land(28, A)
    l.check(-24, A)
