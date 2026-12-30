"""El grafo del juego: por donde se anda, quien abre cada camino y si hay donde quedarse atrapado (docs/specs/world-graph.md).

Uso:  python tools/world_graph.py            resumen y uniones entre mundos
      python tools/world_graph.py --caminos  ademas, los caminos de cada mundo que no abre un nivel de una sola de sus puntas

Lee los mundos de assets/shared/overworlds/ y aplica las reglas de OverworldData (isUnlocked, isPathUnlocked, partnerOpen...).
Dos comprobaciones: desde W1 se llega a todo, y partidas al azar en las que nunca se pierde el camino de vuelta.
La salida secreta de un nivel (todas sus estrellas) cuenta como un paso aparte, despues de superarlo: `<nodo>#secret`.
"""
import json
import os
import random
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLDS = ['world%d' % i for i in range(15)] + ['world1x', 'world2x', 'world3x', 'worldl', 'worlds']
START = ('world1', 'w1-2')
SECRET = '#secret'


def code(world):
    return 'W' + world[len('world'):].upper()


def ends_of(world, path):
    """Con '*', lo que lo abre desde cada punta: superarla o, si es secreto desde ella (`secretFrom`), su salida secreta."""
    return [(world, end + SECRET if path.get('secretFrom') == end else end) for end in (path['a'], path['b'])]


def by_of(path):
    """Quien abre un camino con condicion: un nodo, su salida secreta o '*' (cualquiera de sus puntas)."""
    by = path['unlockedBy']
    return by + SECRET if by and path.get('secret') else by


class Game:
    def __init__(self):
        self.file = {}
        for world in WORLDS:
            with open(os.path.join(ROOT, 'assets', 'shared', 'overworlds', world + '.json'), encoding='utf-8') as f:
                self.file[world] = json.load(f)
        self.node = {(w, n['id']): n for w in WORLDS for n in self.file[w]['nodes']}
        self.paths = [(w, p) for w in WORLDS for p in self.file[w]['paths']]
        self.openers = {}  # nodo -> los niveles que lo abren
        for (w, i), n in self.node.items():
            for field, suffix in (('unlocks', ''), ('secretUnlocks', SECRET)):
                for target in n.get(field) or []:
                    self.openers.setdefault((w, target), []).append((w, i + suffix))
        self.levels = {k for k, n in self.node.items() if n['type'] == 'level'}
        self.secrets = {o for openers in self.openers.values() for o in openers if o[1].endswith(SECRET)}
        self.secrets |= {(w, by_of(p)) for w, p in self.paths if p['unlockedBy'] and p.get('secret')}
        self.secrets |= {(w, p['secretFrom'] + SECRET) for w, p in self.paths if p.get('secretFrom')}
        self.edges = {}
        for w, p in self.paths:
            self.edges.setdefault((w, p['a']), []).append((w, p, (w, p['b'])))
            self.edges.setdefault((w, p['b']), []).append((w, p, (w, p['a'])))
        self.closed = set()  # puertas que se han podido cruzar hacia un sitio cerrado: no deberia haber ninguna
        self.doors = {}
        for key in self.node:
            other = self.partner(key)
            if other:
                self.doors[key] = other

    def partner(self, key):
        """La puerta del otro mundo con la que esta unida (OverworldData.partnerOf)."""
        world, node = key[0], self.node[key]
        if node['type'] not in ('warp', 'exit') or node.get('world') not in self.file:
            return None
        if node.get('pair'):
            return (node['world'], node['pair'])
        for other in self.file[node['world']]['nodes']:
            if other['type'] == node['type'] and other.get('world') == world and other.get('pair') in (None, '', node['id']):
                return (node['world'], other['id'])
        return None

    # ------------------------------------------------------------ que esta abierto con lo superado `done` y lo visitado `seen`
    def opened_here(self, key, done):
        need = self.node[key].get('needLevels') or 0  # la montana del Star Road: cuantos niveles de su mundo hay que haber superado
        if need and sum(1 for w, i in done if w == key[0] and not i.endswith(SECRET)) >= need:
            return True
        return self.node[key]['unlocked'] or any(o in done for o in self.openers.get(key, []))

    def open_node(self, key, done, seen):
        if self.opened_here(key, done):
            return True
        node, other = self.node[key], self.doors.get(key)
        if other is None or other[0] not in seen or not self.opened_here(other, done):
            return False
        if node['type'] == 'warp':
            return True
        if not self.door_reached(other, done, seen):
            return False
        return key not in self.openers or (not self.node[other]['unlocked'] and other in self.openers)

    def door_reached(self, door, done, seen):
        """Si en su mundo hay un camino abierto hasta esa salida."""
        for world, path, end in self.edges.get(door, []):
            by = by_of(path)
            if by and not (any(k in done for k in ends_of(world, path)) if by == '*' else (world, by) in done):
                continue
            if self.opened_here(end, done) or (self.node[end]['type'] == 'warp' and self.open_node(end, done, seen)):
                return True
        return False

    def open_path(self, world, path, done, seen):
        a, b, by = (world, path['a']), (world, path['b']), by_of(path)
        if not self.open_node(a, done, seen) or not self.open_node(b, done, seen):
            return False
        return not by or (any(k in done for k in ends_of(world, path)) if by == '*' else (world, by) in done)

    def reach(self, start, done, seen, cut=None):
        """Todo a lo que se llega andando desde `start`. `cut`: un camino o una union por los que no se pasa."""
        found, pending = {start}, [start]
        while pending:
            here = pending.pop()
            following = [other for w, p, other in self.edges.get(here, []) if p is not cut and self.open_path(w, p, done, seen)]
            other = self.doors.get(here)
            if other and cut != frozenset((here, other)) and self.open_node(here, done, seen):
                arrived = seen | {here[0]}
                reached = self.door_reached(other, done, arrived)
                if not reached:
                    self.closed.add((here, other))
                if self.open_node(other, done, arrived) and (reached or self.node[other]['type'] == 'warp'):
                    following.append(other)
            for key in following:
                if key not in found:
                    found.add(key)
                    pending.append(key)
        return found

    def to_do(self, found, done):
        """Los niveles a los que se llega y las salidas secretas de los que ya se han superado."""
        return {k for k in found if k in self.levels} | {s for s in self.secrets if (s[0], s[1][:-len(SECRET)]) in done & found}

    def play(self, cut=None, skip=()):
        """Se juega todo lo que se puede (menos los niveles de `skip`). Devuelve lo superado, lo visitado y adonde se llega."""
        done, seen = set(), {START[0]}
        while True:
            found = self.reach(START, done, seen, cut)
            now = {k for k in self.to_do(found, done) if k not in skip}
            worlds = {k[0] for k in found}
            if now == done and worlds <= seen:
                return done, seen, found
            done, seen = done | now, seen | worlds

    def random_play(self, rng):
        """Una partida en la que se supera cada vez un nivel cualquiera de los que se alcanzan, sin perder nunca el camino de
        vuelta a nada de lo anterior. Devuelve en cuantos pasos se completa."""
        done, seen, before, here, steps = set(), {START[0]}, set(), START, 0
        while True:
            found = self.reach(here, done, seen)
            seen |= {k[0] for k in found}
            found = self.reach(here, done, seen)
            assert before <= found, ('sin vuelta a', before - found, 'desde', here)
            before = found
            left = sorted(self.to_do(found, done) - done)
            if not left:
                return steps, found
            here = rng.choice(left)
            done.add(here)
            here = (here[0], here[1].replace(SECRET, ''))
            steps += 1

    # ------------------------------------------------------------ quien abre que
    def path_kind(self, world, path):
        """Quien abre un camino: 'uno' (superar el nivel de una punta abre la otra), 'dos' (cualquiera de las dos), 'lejos' (un nivel
        que no esta en ninguna punta), 'vecino' (se abre desde el otro mundo) o 'entrada' (nadie: ya esta abierto)."""
        a, b, by = (world, path['a']), (world, path['b']), path['unlockedBy']
        opened = lambda end: [(w, i.replace(SECRET, '')) for w, i in self.openers.get(end, [])]
        forward, back = a in opened(b), b in opened(a)
        if by == '*' or (forward and back):
            return 'dos'
        if forward or back or by in (path['a'], path['b']):
            return 'uno'
        closed = [end for end in (a, b) if not self.node[end]['unlocked']]
        if not closed and not by:
            return 'entrada'
        return 'lejos' if by or any(self.openers.get(end) for end in closed) else 'vecino'

    def union_sides(self, one, two):
        """Lo mismo con una union entre dos mundos: sin cruzarla, desde cual de los dos se abre."""
        cut = frozenset((one, two))
        done, seen, _ = self.play(cut)
        sides = []
        for door, other in ((one, two), (two, one)):
            # solo con lo de este lado: lo superado al otro lado de la union no cuenta
            mine = {k for k in done if k[0] != other[0]} if door[0] != other[0] else done
            near = self.reach(START, done, seen, cut)
            ways = [(w, p, k) for w, p, k in self.edges.get(door, []) if k in near and self.open_path(w, p, mine, seen - {other[0]})]
            if self.open_node(door, mine, seen - {other[0]}) and ways:
                sides.append(door)
        return sides


def main(args):
    game = Game()
    done, seen, found = game.play()
    levels = sorted(game.levels)
    unions = sorted({tuple(sorted(pair)) for pair in game.doors.items()})
    print('%d mundos, %d nodos (%d niveles, %d con salida secreta), %d caminos y %d uniones entre mundos'
          % (len(WORLDS), len(game.node), len(levels), len(game.secrets), len(game.paths), len(unions)))
    missing = set(game.node) - found
    # la regla del usuario (29/12/2026): un nodo rojo tiene un camino normal, que se abre al ganar, y otro secreto, con todas sus estrellas
    red = [k for k in levels if 'red' in (game.node[k].get('anim') or '') and 'switch' not in (game.node[k].get('image') or '')]
    wrong = [k for k in red if (k[0], k[1] + SECRET) not in game.secrets]
    print('%d nodos rojos, %s' % (len(red), 'todos con su salida secreta' if not wrong else 'SIN SALIDA SECRETA: %s' % wrong))
    print('Se llega a todo desde %s de %s: %s' % (START[1], code(START[0]), 'si' if not missing else 'NO, falta %s' % sorted(missing)))
    rng = random.Random(int(args[args.index('--semilla') + 1]) if '--semilla' in args else 1)  # con otra, otras partidas: se reparten entre procesos
    many = int(args[args.index('--partidas') + 1]) if '--partidas' in args else 300
    for _ in range(many):
        steps, reached = game.random_play(rng)
        assert steps == len(levels) + len(game.secrets) and reached == found
    print('%d partidas en orden al azar: todas acaban con los %d niveles y siempre hay vuelta atras' % (many, len(levels)))
    if '--corto' in args:
        return

    for level in levels:  # sin superar cada uno de los niveles, por si algun atajo lleva a una puerta que abre el
        game.play(skip={level, (level[0], level[1] + SECRET)})
    print('Puertas que llevan a un sitio cerrado: %s' % (', '.join('%s %s -> %s' % (code(a[0]), a[1], code(b[0])) for a, b in sorted(game.closed)) or 'ninguna'))

    grey = [u for u in unions if 'world0' in (u[0][0], u[1][0])]
    print('\nUNIONES ENTRE MUNDOS (aparte, %d tuberias grises de W0)' % len(grey))
    for one, two in unions:
        if (one, two) in grey:
            continue
        sides = game.union_sides(one, two)
        arrow = '<->' if len(sides) == 2 else ('-->' if sides == [one] else ('<--' if sides == [two] else '???'))
        print('  %-4s %-16s %s %-16s %s' % (code(one[0]), one[1], arrow, two[1], code(two[0])))

    kinds = {}
    for world, path in game.paths:
        kinds.setdefault(game.path_kind(world, path), []).append('%s %s - %s' % (code(world), path['a'], path['b']))
    print('\nQUIEN ABRE LOS CAMINOS DE DENTRO DE LOS MUNDOS')
    for kind, text in (('uno', 'el nivel de una de sus puntas (un solo sentido)'), ('dos', 'el nivel de cualquiera de las dos puntas'),
                       ('lejos', 'un nivel que no esta en sus puntas'), ('vecino', 'el otro mundo: es la puerta por la que se llega'),
                       ('entrada', 'nadie: abiertos de entrada')):
        items = kinds.get(kind, [])
        print('  %4d %s' % (len(items), text))
        if '--caminos' in args and kind != 'uno':
            for item in items:
                print('         ' + item)


if __name__ == '__main__':
    main(sys.argv[1:])
