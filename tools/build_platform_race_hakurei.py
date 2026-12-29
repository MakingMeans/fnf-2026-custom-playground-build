"""La carrera de Hakurei II, con la filosofia de los niveles (papel: .claude/paralelo/plataformas/carreras.md): de dos en dos, y a la vez. La llama build_platform_levels.py.

Cada sala junta dos piezas del nivel, y casi todas en dos pisos: una va por arriba y la otra por abajo. El llano, seguro; el fino, que ahorra tiempo.
Todo va con el reloj o esta quieto (el cristal y la burbuja vuelven solos): ella y BF no comparten nivel. Los fosos tienen suelo: caerse cuesta tiempo.
`slip`: donde MariSAD puede meter la pata, a la vista del otro camino."""
from build_platform_race_uprising import cubrir

F, T = 6, 18       # el suelo de abajo y el de arriba


def techo(l, x0, x1, low, salt):
    """Roca por encima de todo, mellada: nunca por debajo de `low`, y hasta dos mas alta, en escalones."""
    up = 1
    for i, x in enumerate(range(x0, x1)):
        if i % 3 == 0: up = max(0, min(2, up + l.noise(i, salt) % 3 - 1))
        l.fill(x, x + 1, low + up, l.height)


def salto(l):
    """El precipicio en el que salta Raymond, y una zanja partida en dos: dos saltos, o uno largo si se llega a tope."""
    l.gap(5).land(15, F).w()
    l.trench(4, 3).land(3, F)
    l.trench(4, 3).slip(-2, F - 3)
    l.land(12, F).w()


def cristal(l):
    """Pinchos y cristal, en dos pisos: por abajo, cuatro que suben y bajan; por arriba no hay ninguno, pero solo se llega con un cristal y solo se sigue con otro."""
    o = l.x
    l.land(56, F)
    techo(l, o + 4, o + 56, F + 18, 21)
    l.fill(o + 10, o + 24, F + 6, F + 9).fill(o + 35, o + 49, F + 6, F + 9)      # el piso de arriba, con los pinchos guardados dentro
    for k, x in enumerate((13, 19, 38, 44)):
        l.carve(o + x, o + x + 3, F + 5, F + 8)
        l.skewer(x - 56, F + 8, 3, 5, period=150, phase=(75 * k) % 150)
    l.crystal(6 - 56, F + 4).crystal(29 - 56, F + 13)
    l.slip(27 - 56, F)
    l.mark(o + 53, F).w()


def pilar(l):
    """Pared y pilar: la chimenea se sube pateando, entre golpe y golpe. A mitad, un hueco donde esperar; o de una vez, si se entra justo tras el golpe."""
    o = l.x
    l.land(24, F)
    l.fill(o, o + 24, F + 1, l.height)
    l.carve(o, o + 9, F, F + 4)
    l.carve(o + 4, o + 9, F, T + 14)
    l.carve(o + 1, o + 4, F + 6, F + 9)
    l.skewer(5 - 24, T + 14, 7, 9, period=160)
    l.carve(o + 9, o + 24, T, T + 7)
    l.slip(6 - 24, F)
    l.mark(o + 20, T).w()
    l.h = T
    l.check(-4, T)


def viento(l):
    """Tabla y viento: de tabla en tabla, o soltarse en plena racha y planear hasta la orilla."""
    o = l.x
    l.trench(40, 6)
    techo(l, o, o + 40, T + 14, 22)
    with l.at(o):
        l.slide(2, T + 1, 3, across=8, period=200)
        l.slide(18, T + 2, 3, across=8, period=200, phase=100)
        l.slide(33, T + 1, 3)
        l.wind(4, T + 13, 34, 18, vx=170, period=200, on=110)
        l.fill(o + 35, o + 40, 1, T - 3)
        l.spikes(10, T - 5, 4).spikes(24, T - 5, 4)
        l.slip(16, T - 6)
    l.land(8, T).w()


def trampolines(l):
    """Muelles y llave: por el fondo, de muelle en muelle; o de pilar en pilar, cogiendo la llave al vuelo."""
    o = l.x
    l.trench(42, 6)
    techo(l, o, o + 42, T + 14, 23)
    with l.at(o):
        l.spring(5, T - 5).spring(17, T - 5).spring(30, T - 5)
        l.fill(o + 9, o + 12, 1, T + 1).fill(o + 21, o + 24, 1, T + 2)
        l.key(22, T + 6).w(0, -1)      # por ahi pasa el camino: los pies, una por debajo
        l.fill(o + 37, o + 42, 1, T - 3)
        l.slip(14, T - 6)
    l.land(8, T).w()
    l.check(-6, T)


def puerta(l):
    """Puerta y pinchos: se abre en marcha, y detras hay dos que suben y bajan."""
    o = l.x
    l.land(32, T)
    l.fill(o, o + 32, T + 5, l.height)
    with l.at(o):
        l.shut(6, T)
        for x, phase in ((15, 0), (23, 75)):
            l.carve(o + x, o + x + 3, T, T + 12)
            l.skewer(x, T + 13, 8, 7, period=150, phase=phase)
    l.mark(o + 30, T).w()


def ascensor(l):
    """Prensa y pared: se cae al patio, y para volver arriba se sube uno a la prensa cuando ha golpeado. O se patea por su hueco, sin esperarla."""
    l.land(14, F).w(3)
    o = l.x
    l.land(26, F)
    l.fill(o + 2, o + 26, F + 1, l.height)
    l.carve(o + 2, o + 13, F, F + 5)
    l.carve(o + 7, o + 13, F, T + 9)
    l.carve(o + 13, o + 26, T, T + 9)
    l.press(9 - 26, T + 3, 3, 3, 12, period=130)
    l.slip(6 - 26, F)
    l.h = T
    l.mark(o + 23, T).w()


def burbujas(l):
    """Burbujas y pared. Por arriba, de una a otra por encima del muro; por el foso, el muro se sube a patadas."""
    o = l.x
    l.trench(44, 6)
    techo(l, o, o + 44, T + 16, 24)
    with l.at(o):
        l.bubble(4, T + 3).bubble(14, T + 7).bubble(27, T + 4).bubble(35, T + 3)
        l.fill(o + 12, o + 15, T - 2, T + 2)
        l.fill(o + 19, o + 22, 1, T + 4)
        l.fill(o + 39, o + 44, 1, T - 3)
        l.spikes(27, T - 5, 4)
        l.slip(17, T - 6)
    l.land(8, T).w()
    l.check(-6, T)


def todo(l):
    """Todo a la vez: tabla, cristal, burbuja y pared. Entero y sin parar, o por las repisas de en medio."""
    o = l.x
    l.trench(50, 6)
    techo(l, o, o + 50, T + 16, 25)
    with l.at(o):
        l.slide(3, T + 1, 3, across=5, period=160)
        l.crystal(15, T + 5)
        l.fill(o + 15, o + 18, 1, T - 2)
        l.bubble(26, T + 4)
        l.fill(o + 26, o + 29, 1, T - 2)
        l.slide(33, T + 1, 3, across=5, period=160, phase=80)
        l.fill(o + 45, o + 50, 1, T - 3)
        l.spikes(9, T - 5, 4).spikes(20, T - 5, 4).spikes(31, T - 5, 5)
        l.slip(12, T - 6).slip(23, T - 6)
    l.land(6, T).w()


def recta(l):
    """La puerta que se va: abajo, zanjas cada vez mas anchas, sueltas y de dos en dos como al salir: gana quien no pierde la carrera."""
    l.land(16, F).w(4)
    for wide, mid, more, after in ((5, 0, 0, 12), (4, 3, 4, 13), (6, 0, 0, 12), (4, 3, 5, 14), (7, 0, 0, 24)):
        l.trench(wide, 3)
        if mid: l.land(mid, F).trench(more, 3)
        l.land(after, F).w()
    l.put(l.x - 5, F + 1, 'D')


def carrera(l):
    salto(l)
    x = l.x
    for room in (cristal, pilar, viento, trampolines, puerta, ascensor, burbujas, todo): room(l)
    cubrir(l, x + 5, l.x - 6)      # entre sala y sala; tras la ultima ya se ve el cielo
    recta(l)
