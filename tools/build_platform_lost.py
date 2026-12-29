"""Black Switch (Lost World), rehecho el 28/12/2026 hasta la puerta de la sala de MariSAD (la sala, la pelea y el boton no se tocan). Lo llama build_platform_levels.py.

La idea: **el suelo lleva el ritmo y el cristal es el contratiempo**. Los casetes se turnan cada cuatro pulsos (dos segundos y medio): en cada turno caben dos saltos a la carrera, y todo esta
medido asi, para que quien ya lo conoce no se pare. Tres plantas: derecha, izquierda y derecha. Papel: .claude/paralelo/plataformas/wl.md. Pruebas: tools/platform_check/atajos.py wl.
"""
LOW, MID, TOP, HIGH = 9, 34, 66, 88     # el suelo de cada planta y el alto del nivel; LOW es el de la sala de MariSAD
EAST = 136                               # donde acaba el palacio y empieza su sala


def compas(l):
    """Sobre suelo firme: dos escalones que se turnan. Solo hay que oirlo."""
    l.cave(1, 34, TOP - 9, HIGH - 6, 2, salt=3)
    l.put(3, TOP - 8, 'S')
    h = TOP - 9
    l.cas('1', 13, h + 4)
    l.por_suelo(13, h + 4, 'el primer color, con suelo debajo: caerse no cuesta nada')
    l.cas('2', 20, h + 9)
    l.por_suelo(20, h + 9, 'el segundo sale cuando el primero se va: se oye y se ve')
    l.fill(26, 34, h, TOP + 4)
    l.por_suelo(26, TOP + 4, 'trece casillas por encima del suelo: sin los dos colores no se llega')
    for k in range(h + 2, TOP + 5): l.spikes(25, k, 1, 'L')
    l.por_suelo(25, TOP + 3, 'el muro pincha: entre el y el segundo color no se sube pateando')
    l.sala('compas', 'los dos colores se turnan', (0, 38, h - 2, HIGH), (3, h), (30, TOP + 4, 14), via=[(14, h + 4), (21, h + 9)], own=(1, 32), dir=1)


def cuatro(l):
    """Dos y dos: en cada turno, dos saltos cortos, bajo un techo que no deja darlos largos."""
    l.carve(34, 42, TOP, HIGH - 8)
    l.check(37, TOP)
    l.cave(42, 80, TOP, TOP + 14, 2, salt=5)
    l.fill(43, 79, TOP + 5, TOP + 17)
    l.por_suelo(43, TOP + 5, 'estorbo: el techo bajo; con el, un salto no llega a pasar por encima de ninguno')
    l.carve(42, 78, TOP - 6, TOP).spikes(42, TOP - 5, 36)
    l.por_suelo(42, TOP - 5, 'el foso')
    for x, color, w, why in ((44, '1', 6, 'el primero del turno, pegado al borde: se entra andando'), (53, '1', 5, 'el segundo del mismo turno'), (61, '2', 5, 'el primero del turno siguiente'), (69, '2', 5, 'y su segundo')):
        l.cas(color, x, TOP, w)
        l.por_suelo(x, TOP, why)
    l.spikes(77, TOP, 1, 'L').por_suelo(77, TOP, 'el borde: quedarse corto y patear no vale')
    l.sala('cuatro', 'dos saltos cortos en cada turno', (28, 88, TOP - 7, HIGH), (37, TOP), (82, TOP, 1), via=[(47, TOP), (55, TOP), (63, TOP), (71, TOP)], own=(41, 79), dir=1, beam=2500)


def cristal(l):
    """El salto de mas cruza lo que el casete no."""
    l.carve(79, 84, TOP, TOP + 12)
    l.check(82, TOP)        # al borde: mas atras, quien enlaza los saltos la pasaba por encima
    l.cave(84, 122, TOP, TOP + 14, 2, salt=7)
    l.carve(84, 119, TOP - 6, TOP).spikes(84, TOP - 5, 35)
    l.por_suelo(84, TOP - 5, 'el foso')
    l.crystal(92, TOP + 3).por('el primer cristal: el salto de mas, a mitad del vuelo')
    l.cas('2', 100, TOP, 4)
    l.por_suelo(100, TOP, 'a dieciseis casillas: sin el cristal no se llega')
    l.crystal(111, TOP + 3).por('el segundo, al salir: a la orilla hay otras quince')
    l.spikes(118, TOP, 1, 'L').por_suelo(118, TOP, 'el borde: quedarse corto y patear no vale')
    l.sala('cristal', 'el cristal, a mitad del salto', (64, 126, TOP - 7, HIGH), (81, TOP), (120, TOP, 13), via=[(101, TOP)], own=(83, 119), dir=1, beam=2500, sky=True, carries=False)  # el salto de mas no se trae de ninguna sala: sin gastarlo no se sale de la suya


def pozo(l):
    """La caida a la planta de en medio: un respiro, y desde abajo ya se oye el turno."""
    l.check(120, TOP)
    l.carve(122, 132, MID, TOP + 12)
    l.sala('pozo', 'dejarse caer', (114, 134, MID - 2, HIGH), (120, TOP), (129, MID, 8), dir=1, own=(120, 134), sky=True)


def escalera(l):
    """Hacia arriba, dos y dos, y de un lado al otro. La pared es de puas: aqui no se patea."""
    l.check(129, MID)
    l.cave(100, 122, MID, MID + 24, 1, salt=9)
    l.fill(100, 101, MID, MID + 17).fill(120, 122, MID + 6, TOP - 1)     # el muro del pozo: de su color no se salta a los de aqui
    for k in range(MID + 1, MID + 17): l.spikes(101, k, 1, 'R')
    l.por_suelo(101, MID + 5, 'la pared, de puas: subir es cosa de los colores')
    for k in range(MID + 6, MID + 18): l.spikes(120, k, 1, 'L')
    l.por_suelo(120, MID + 6, 'y la de enfrente, igual: si no, de una patada se salta el segundo color')
    for x, up, color, why in ((114, 4, '1', 'el primero'), (106, 8, '1', 'el segundo del mismo turno, hacia el otro lado'), (113, 12, '2', 'el tercero: hay que girar en el aire y que ya haya cambiado'),
                              (106, 16, '2', 'el cuarto, y a la repisa')):
        l.cas(color, x, MID + up)
        l.por_suelo(x, MID + up, why)
    l.carve(90, 101, MID + 18, MID + 24)
    l.sala('escalera', 'subir de color en color girando en el aire', (86, 134, MID - 2, MID + 27), (129, MID), (96, MID + 18, 6), dir=-1, own=(101, 130), via=[(115, MID + 4), (107, MID + 8), (114, MID + 12), (107, MID + 16)], sky=True, beam=2000)


def pasillo(l):
    """El pasillo que se enciende: se corre por donde estaban los bloques, y en cada turno se cierra el trozo de antes."""
    f = MID + 14
    l.check(96, MID + 18)
    l.carve(88, 92, f, MID + 24)
    l.carve(48, 88, f, f + 3)
    for x, color, why in ((71, '1', 'cortina: el primer trozo: se entra cuando se va y se sale justo cuando vuelve'), (51, '2', 'cortina: el segundo: abre cuando se cierra el primero, si se ha corrido')):
        for k in range(3): l.cas(color, x, f + 1 + k, 15)
        l.por_suelo(x, f + 1, why)
    l.sala('pasillo', 'correr por donde estaban los bloques', (44, 101, f - 2, MID + 26), (95, MID + 18), (49, f, 3), dir=-1, own=(50, 92))


def llave(l):
    """La puerta, abajo y a la vista; la llave, arriba, entre unas paredes que solo estan dos segundos y medio."""
    f = MID + 14
    l.carve(44, 49, MID, f + 3)
    l.check(49, f)     # a la salida del pasillo: abajo, cayendo con carrera se pasaba por encima sin tocarlo
    l.cave(14, 44, MID, MID + 20, 1, salt=11)
    for x in (27, 32):
        l.cas('1', x, MID + 10, 1, 8)
        l.cas('2', x, MID + 18, 1, 8)
    l.por_suelo(27, MID + 10, 'las paredes de abajo: se patea entre ellas mientras estan')
    l.por_suelo(32, MID + 10, 'la de enfrente')
    l.por_suelo(27, MID + 18, 'las de arriba salen cuando se van las de abajo: se cambia sin soltar el ritmo')
    l.por_suelo(32, MID + 18, 'la de enfrente')
    l.key(29, MID + 18).por('la llave, arriba del todo')
    l.carve(4, 14, MID, MID + 3)
    l.fill(12, 14, MID + 3, MID + 3)
    l.lock(12, MID + 2).por('la puerta: se ve antes que la llave')
    l.sala('llave', 'patear entre los colores, y volver a la puerta', (2, 56, MID - 6, MID + 23), (47, MID), (7, MID - 4, 4), dir=-1, own=(8, 50), via=[(30, MID + 10), (30, MID + 17)], beam=2000, fall=True, sky=True)


def contratiempo(l):
    """Cristal, color, cristal, color: cada salto dura un turno entero."""
    l.carve(4, 12, LOW, MID)
    l.check(13, LOW)        # fuera del pozo, por donde pasa todo el mundo
    l.carve(12, 16, LOW, LOW + 12)
    l.cave(16, 72, LOW, LOW + 15, 2, salt=13)
    l.carve(16, 70, LOW - 6, LOW).spikes(16, LOW - 5, 54)
    l.por_suelo(16, LOW - 5, 'el foso')
    for x, why in ((21, 'el primer cristal'), (43, 'el segundo: se coge con el siguiente color aun apagado'), (62, 'el tercero, hacia la orilla')): l.crystal(x, LOW + 3).por(why)
    l.cas('1', 30, LOW, 6)
    l.por_suelo(30, LOW, 'un color: a catorce casillas, y sin el cristal no se llega')
    l.cas('2', 51, LOW, 4)
    l.por_suelo(51, LOW, 'el otro: sale mientras se vuela')
    l.spikes(69, LOW, 1, 'L').por_suelo(69, LOW, 'el borde: quedarse corto y patear no vale')
    l.sala('contratiempo', 'un salto con cristal por turno', (1, 78, LOW - 7, MID + 1), (8, LOW), (72, LOW, 13), dir=1, own=(14, 70), via=[(33, LOW), (52, LOW)], beam=2500, sky=True, carries=False)


def cortinas(l):
    """Lo ultimo: dos saltos por turno, y el segundo, justo cuando cambia. La cortina que se cruza es del color que se deja."""
    l.check(73, LOW)
    l.carve(72, 80, LOW, LOW + 13)
    l.cave(80, 132, LOW, LOW + 15, 1, salt=15)
    l.carve(80, 129, LOW - 6, LOW).spikes(80, LOW - 5, 49)
    l.por_suelo(80, LOW - 5, 'el foso de las cortinas')
    for x, color, why in ((87, '1', 'se pisa con su color'), (97, '1', 'el segundo del turno: de aqui se salta al cambiar'), (108, '2', 'se cae en el otro color, que acaba de salir'), (118, '2', 'y otra vez, al reves')):
        l.cas(color, x, LOW, 5 if x in (97, 118) else 4)     # las de esperar el cambio, mas anchas
        l.por_suelo(x, LOW, why)
    for x, color, why in ((105, '1', 'cortina: del color que se deja: hay que saltar justo antes de que cambie'), (126, '2', 'cortina: la segunda, al reves')):
        for k in range(15): l.put(x, LOW + 1 + k, color); l.put(x + 1, LOW + 1 + k, color)
        l.por_suelo(x, LOW + 1, why)
    l.spikes(128, LOW, 1, 'L').por_suelo(128, LOW, 'el borde: quedarse corto y patear no vale')
    l.carve(132, EAST, LOW, LOW + 13)
    l.sala('cortinas', 'dos saltos por turno, y el segundo, al cambiar', (68, 138, LOW - 7, LOW + 18), (74, LOW), (131, LOW, 13), dir=1, carries=False, own=(78, 129), via=[(88, LOW), (98, LOW), (109, LOW), (119, LOW)], beam=2500)


def build(l):
    l.fill(0, EAST, 1, HIGH)
    for room in (compas, cuatro, cristal, pozo, escalera, pasillo, llave, contratiempo, cortinas): room(l)
