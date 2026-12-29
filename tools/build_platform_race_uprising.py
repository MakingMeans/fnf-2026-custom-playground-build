"""La carrera de The Uprising, con la filosofia de los niveles (papel: .claude/paralelo/plataformas/carreras.md): el castillo que se acaba de asaltar, despierto. La llama build_platform_levels.py.

Cada sala, una pieza del nivel y dos caminos que la usan los dos: el llano, seguro, y el fino, que ahorra tiempo. Todo va con el reloj o esta quieto: ella y BF no comparten nivel.
Los fosos tienen suelo, y de ellos se sale en dos saltos: caerse cuesta tiempo. `slip`: donde MariSAD puede meter la pata, a la vista del otro camino."""
B, U = 6, 18       # el suelo del patio y el de arriba


def salida(l):
    """Tres parejas de zanjas. Un salto por zanja, o la pareja entera de un salto largo, si se llega a tope."""
    l.land(18, B)
    for wide, mid, after in ((4, 3, 14), (5, 2, 12), (4, 4, 10)):
        l.trench(wide, 3).land(mid, B)
        l.trench(wide, 3).slip(-wide // 2, B - 3)
        l.land(after, B).w(0)


def pinchos(l):
    """Cuatro pilares con puas, en ola: el que no frena los pasa seguidos; el que duda, espera a cada uno."""
    o = l.x
    l.land(46, B)
    top = l.height
    for x in range(o, o + 46): l.fill(x, x + 1, B + 6 + (1 if (x - o) % 9 < 4 else 0), top)
    for k, x in enumerate((8, 17, 26, 35)):
        l.carve(o + x, o + x + 3, B, B + 14)
        l.skewer(x - 46, B + 15, 8, 7, period=170, phase=(-46 * k) % 170)
    l.slip(-46 + 22, B)
    l.mark(o + 43, B).w()
    l.check(-3, B)


def montacargas(l):
    """Tres tablas que se cruzan sobre un foso hondo. De una en una, o saltando de cada una cuando arranca."""
    o = l.x
    l.trench(34, 5)
    l.fill(o, o + 34, B + 13, l.height)
    with l.at(o):
        l.slide(1, B + 1, 3, across=6, period=170)
        l.slide(18, B + 3, 3, across=-6, period=170, phase=85).slide(20, B + 2, 3, across=6, period=170, phase=30)
        l.spikes(9, B - 4, 3).spikes(20, B - 4, 3)
        l.fill(o + 29, o + 34, 1, B - 3)
        l.slip(15, B - 5)
    l.land(6, B).w()


def torre(l):
    """Doce casillas hacia arriba. A la izquierda, la escalera de repisas; a la derecha, la chimenea a patadas, que sale justo delante. Se juntan arriba."""
    o = l.x
    l.land(26, B)
    l.fill(o, o + 26, B + 1, l.height)
    l.carve(o, o + 18, B, B + 3)                 # se entra por debajo de las dos
    l.carve(o + 2, o + 12, B, U)                 # la escalera: de una pared a la otra
    l.fill(o + 2, o + 4, B + 4, B + 4).fill(o + 10, o + 12, B + 8, B + 8)
    l.carve(o + 14, o + 18, B, U)                # la chimenea: cuatro de hueco
    l.carve(o + 2, o + 26, U, U + 6)
    l.mark(o + 23, U).w()
    l.slip(-10, B)
    l.h = U
    l.check(-3, U)


def prensas(l):
    """Tres parejas de prensas. Una en cada golpe, o las dos en el mismo golpe."""
    o = l.x
    l.land(62, U)
    l.fill(o, o + 62, U + 9, l.height)
    with l.at(o):
        for x, phase in ((8, 0), (14, 30), (26, 85), (32, 115), (44, 0), (50, 30)): l.press(x, U + 8, 3, 3, 5, period=170, phase=phase)
        l.slip(20, U)
        l.way((20, U), (38, U), (59, U))


def llave(l):
    """La llave, entre las burbujas. Por arriba, de una a otra cogiendola al vuelo; por el foso, con un escalon para alcanzarla."""
    o = l.x
    l.trench(43, 5)
    l.fill(o, o + 43, U + 11, l.height)
    with l.at(o):
        l.bubble(3, U + 2).bubble(12, U + 3).bubble(21, U + 2).bubble(30, U + 3)
        l.key(8, U + 2)
        l.fill(o + 6, o + 11, 1, U - 3)
        l.spikes(15, U - 4, 4)
        l.fill(o + 21, o + 25, 1, U - 3).spikes(29, U - 4, 5)
        l.fill(o + 38, o + 43, 1, U - 2)
        l.slip(13, U - 5)
    l.land(8, U).w()
    l.check(-6, U)


def puerta(l):
    """La puerta, y detras, la caida al patio: se abre en marcha y se sale volando."""
    o = l.x
    l.land(16, U)
    l.fill(o, o + 16, U + 5, l.height)
    with l.at(o): l.shut(8, U)
    l.mark(o + 14, U).w()


def recta(l):
    """Las almenas, cada vez mas juntas y con pinchos en una de cada tres: de una en una, o de dos en dos con la carrera a tope."""
    l.land(22, B).w(4)
    for k, gap in enumerate((5, 5, 5, 4, 4, 4, 3, 3, 3, 3, 3)):
        l.land(2, B + 2).w()
        o = l.x
        l.land(gap, B)
        if k % 3 == 1: l.spikes(-gap, B + 1, gap)
        if k == 8: l.slip(-gap - 1, B + 2)
    l.land(2, B + 2)
    l.land(18, B)
    l.put(l.x - 5, B + 1, 'D')


def cubrir(l, x0, x1, salt=1):
    """Techo donde falta, de x0 a x1: entre sala y sala quedaba una rendija hasta arriba del todo. Mellado, y mas alto que el de los lados."""
    rock = lambda x, k: l.cells.get((x, l.height - k)) == '#'
    def low(x):
        k = l.height
        while k > 1 and rock(x, k - 1): k -= 1
        return k
    x = x0
    while x < x1:
        if rock(x, l.height): x += 1; continue
        end = x
        while end < x1 and not rock(end, l.height): end += 1
        base, up, salt = max(low(x - 1), low(end)) + 3, 1, salt + 1     # el azar, por su orden y no por su sitio: la carrera suelta sale igual que en el nivel
        for i, at in enumerate(range(x, end)):
            if i % 3 == 0: up = max(0, min(2, up + l.noise(i, salt) % 3 - 1))
            l.fill(at, at + 1, base + up, l.height)
        x = end


def carrera(l):
    salida(l)
    x = l.x
    for room in (pinchos, montacargas, torre, prensas, llave, puerta): room(l)
    cubrir(l, x + 1, l.x)
    recta(l)
