"""Su editor de niveles de plataformas, en una pagina: niveles.bat (tools/bat) la abre.

Lee y guarda assets/shared/data/platform/<nivel>.json, los mismos que lee el juego. Antes de pisar uno deja una copia en partidas/copias_niveles/. Lo que se guarda
desde aqui lleva "edited": tools/build_platform_levels.py ya no lo vuelve a generar. «Probar» abre el juego de debug con ese nivel, en una ventana y sin tocar la
partida, y lo recarga cada vez que se guarda (PlatformState.EDITING). Las piezas y los campos: docs/specs/platforming.md. Mas en docs/guides/tools.md.
"""
import argparse
import json
import os
import re
import secrets
import shutil
import subprocess
import sys
import threading
import time
import urllib.request
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
CERROJO = threading.Lock()
LLAVE = secrets.token_urlsafe(24)
PUERTO = 8795
DATOS = ('assets', 'shared', 'data', 'platform')
LETRAS = set('.#=ygrbopnk12^<>AVLRCSBD$')
COLORES = ['yellow', 'green', 'red', 'blue', 'orange', 'purple', 'brown', 'black']
# donde sale cada uno en el juego (backend/platform/PlatformLevels)
SITIOS = {'w1': ('W1 · interruptor amarillo', 'yellow'), 'w2': ('W2 · interruptor verde', 'green'), 'w4': ('W4 · interruptor rojo', 'red'),
          'w5': ('W5 · interruptor azul', 'blue'), 'w8': ('W8 · interruptor naranja', 'orange'), 'w9': ('W9 · interruptor morado', 'purple'),
          'w10': ('W10 · interruptor marrón', 'brown'), 'wl': ('Lost World · interruptor negro', 'black'), 'uprising': ('W1X · The Uprising', None),
          'cataclysm': ('W2X · Cataclysm', None), 'chaos': ('W3X · World of Chaos', None), 'hakurei': ('Lost World · Hakurei II', None)}
# lo que lleva cada pieza: (ancho, alto) mas pequeno y mas grande, y sus campos
PIEZAS = {'slide': ((2, 5), None, ('dx', 'dy', 'period', 'phase')), 'crumble': ((2, 5), None, ()), 'log': ((2, 5), None, ()), 'fall': ((1, 12), (1, 8), ()),
          'zip': ((2, 6), None, ('dx', 'dy')), 'crystal': ((1, 1), None, ()), 'bubble': ((1, 1), None, ()), 'cloud': ((2, 2), None, ()), 'puff': ((2, 2), None, ()),
          'creep': ((1, 40), None, ()), 'feather': ((1, 1), None, ()), 'key': ((1, 1), None, ()), 'lock': ((2, 2), (2, 2), ()), 'touch': ((1, 1), None, ('group',)),
          'gate': ((1, 12), (1, 12), ('dx', 'dy', 'group')), 'mover': ((2, 6), None, ('dx',)), 'bridge': ((3, 60), None, ()), 'skewer': ((3, 3), (2, 40), ('dy', 'period', 'phase')),
          'press': ((2, 6), (2, 6), ('dx', 'dy', 'period', 'phase')), 'board': ((15, 15), (6, 6), ())}
ORDEN = ['name', 'theme', 'back', 'plank', 'front', 'goal', 'color', 'edited', 'tempo', 'beat', 'hills', 'tip', 'route', 'scene', 'limit', 'race', 'event', 'boss', 'slips', 'rows', 'things', 'winds']
ANCHO = 800  # lo mas ancho que puede ser un nivel, en casillas


class Error(Exception):
    pass


def ruta(ident, base=None):
    if not re.fullmatch(r'[a-z][a-z0-9_]{0,23}', str(ident)):
        raise Error('El nombre de archivo va en minúsculas, sin espacios ni acentos.')
    return os.path.join(base or RAIZ, *DATOS, ident + '.json')


def leer(ident):
    try:
        with open(ruta(ident), encoding='utf-8') as f:
            return json.load(f)
    except FileNotFoundError:
        raise Error('Ese nivel ya no existe.')


def escribir(donde, nivel):
    nivel = {k: nivel[k] for k in ORDEN if k in nivel}
    texto = json.dumps(nivel, ensure_ascii=False, indent='\t') + '\n'
    for intento in range(8):
        try:
            with open(donde + '.nuevo', 'w', encoding='utf-8', newline='\n') as f:
                f.write(texto)
            os.replace(donde + '.nuevo', donde)
            return
        except OSError:
            if intento == 7:
                raise
            time.sleep(0.15)


def copias(ident):
    carpeta = os.path.join(RAIZ, 'partidas', 'copias_niveles', ident)
    hay = os.listdir(carpeta) if os.path.isdir(carpeta) else []
    return carpeta, sorted(hay, key=lambda f: ('' if f == 'original.json' else f), reverse=True)  # las ultimas delante y, al final, como era


def apartar(ident, mas=''):
    """Una copia de como esta ahora, sin pisar otra del mismo segundo."""
    carpeta, hechas = copias(ident)
    os.makedirs(carpeta, exist_ok=True)
    with open(os.path.join(os.path.dirname(carpeta), '.gitignore'), 'w') as f:
        f.write('*\n')
    nombre, k = 'original' if not hechas and not mas else time.strftime('%Y-%m-%d_%H-%M-%S') + mas, 2
    while nombre + '.json' in hechas:
        nombre, k = time.strftime('%Y-%m-%d_%H-%M-%S') + f'-{k}' + mas, k + 1
    shutil.copyfile(ruta(ident), os.path.join(carpeta, nombre + '.json'))


def copiar(ident):
    """Como estaba antes de cambiarlo. Seguido, una cada cinco minutos: si no, habria cientos."""
    carpeta, hechas = copias(ident)
    if len(hechas) < 2 or time.time() - os.path.getmtime(os.path.join(carpeta, hechas[0])) > 300:
        apartar(ident)


def entero(v, que, menos, mas):
    if isinstance(v, bool) or not isinstance(v, (int, float)) or v != int(v) or not menos <= v <= mas:
        raise Error(f'{que}: tiene que ser un número entero entre {menos} y {mas}.')
    return int(v)


def revisar(n):
    """Lo que el juego necesita para abrirlo; devuelve el nivel limpio."""
    if not isinstance(n, dict) or not isinstance(n.get('rows'), list) or not n['rows']:
        raise Error('El nivel está vacío.')
    filas, ancho = n['rows'], len(n['rows'][0])
    if not 11 <= len(filas) <= 120 or not 20 <= ancho <= ANCHO or len(filas) * ancho > 40000:
        raise Error(f'Mide de 20 a {ANCHO} casillas de ancho y de 11 a 120 de alto.')
    if any(not isinstance(f, str) or len(f) != ancho or set(f) - LETRAS for f in filas):
        raise Error('Hay casillas que no conozco.')
    todo = ''.join(filas)
    if todo.count('S') != 1:
        raise Error('Falta el sitio donde empieza BF.')
    meta = n.get('goal')
    if meta not in ('switch', 'door'):
        raise Error('La meta es una puerta o un interruptor.')
    if todo.count('B' if meta == 'switch' else 'D') != 1 or todo.count('D' if meta == 'switch' else 'B') != 0:
        raise Error('Falta la meta: el botón del interruptor.' if meta == 'switch' else 'Falta la meta: la puerta.')
    limpio = {k: str(n.get(k) or '')[:60] for k in ('name', 'theme', 'back', 'plank', 'front')}
    temas = set(listas()['temas'])
    if limpio['theme'] not in temas or limpio['back'] not in temas or limpio['plank'] not in ('wood', 'grey', 'mush') or limpio['front'] not in ('', 'lava', 'water', 'swamp', 'clouds'):
        raise Error('Ese aspecto no existe.')
    limpio.update(goal=meta, rows=filas, things=[])
    if meta == 'switch':
        if n.get('color') not in COLORES:
            raise Error('Falta el color del interruptor.')
        limpio['color'] = n['color']
    for t in n.get('things', []):
        if t.get('kind') not in PIEZAS:
            raise Error('Hay una pieza que no conozco.')
        anchos, altos, campos = PIEZAS[t['kind']]
        una = {'kind': t['kind'], 'x': entero(t.get('x'), 'x', -40, ANCHO), 'y': entero(t.get('y'), 'y', -60, 160), 'w': entero(t.get('w'), 'ancho', *anchos)}
        if altos:
            una['h'] = entero(t.get('h', 1), 'alto', *altos)
        for c in campos:
            una[c] = entero(t.get(c, 0), c, *{'dx': (-120, 120), 'dy': (-120, 120), 'period': (30, 3600), 'phase': (0, 3600), 'group': (1, 20)}[c])
        limpio['things'].append(una)
    for clave, campos in (('hills', {'x': (-40, ANCHO), 'y': (0, 160), 'w': (2, 120)}),
                          ('winds', {'x': (-40, ANCHO), 'y': (-60, 160), 'w': (1, 500), 'h': (1, 160), 'vx': (-600, 600), 'vy': (-600, 600)})):
        lista = []
        for c in n.get(clave) or []:
            una = {k: entero(c.get(k), k, *v) for k, v in campos.items()}
            if clave == 'winds' and c.get('period'):
                una['period'] = entero(c['period'], 'cada cuánto sopla', 30, 3600)
                una['on'] = entero(c.get('on', 0), 'cuánto sopla', 1, 3600)
            lista.append(una)
        if lista:
            limpio[clave] = lista
    if '1' in todo or '2' in todo or n.get('tempo'):
        limpio['tempo'] = entero(n.get('tempo') or 120, 'compás', 30, 300)
        limpio['beat'] = entero(n.get('beat') or 0, 'desfase', 0, 5000)
    for c in ('scene', 'limit'):
        if n.get(c) is not None:
            limpio[c] = entero(n[c], c, 0, ANCHO)
    if n.get('boss') is not None:  # la pelea contra MariSAD delante del interruptor: entre que columnas; la fila, la del boton
        if n.get('goal') != 'switch':
            raise Error('La pelea contra MariSAD va delante de un interruptor.')
        fila = next((y for y, f in enumerate(filas) if 'B' in f), None)
        if fila is None:
            raise Error('Para la pelea hace falta el botón.')
        x, w, boton = entero(n['boss'].get('x'), 'donde empieza la pelea', 2, ANCHO), entero(n['boss'].get('w'), 'lo que mide la pelea', 12, 30), filas[fila].index('B')
        aparte = not x <= boton < x + w  # la pelea en su sala, con el boton fuera
        if not aparte and not x + 7 <= boton <= x + w - 3:
            raise Error('En la pelea, el botón va fuera de la sala o en su mitad derecha: a siete casillas o más de la pared izquierda y a tres o más de la derecha.')
        limpio['boss'] = {'x': x, 'y': fila, 'w': w}
        for c in range(x - 1, x + w + 1):
            if c >= ancho or filas[fila + 1][c] != '#':
                raise Error('El sitio de la pelea tiene que ser suelo llano, a la altura del botón.')
            puerta = aparte and c in (x - 1, x + w)  # en una sala, por los lados basta con el hueco de la puerta
            if any(filas[y][c] == '#' for y in range(max(0, fila - (2 if puerta else 9)), fila + 1)):
                raise Error('En el sitio de la pelea hacen falta diez casillas de alto sin tierra.')
    if n.get('race') is not None:  # hakurei: la puerta que se va volando. Con `event` (The Uprising), la salida. Detras, la carrera contra MariSAD
        limpio['race'] = {'x': entero(n['race'].get('x'), 'la puerta que se va', 0, ANCHO), 'y': entero(n['race'].get('y'), 'la puerta que se va', 0, 160)}
    if n.get('event') is not None:  # lo que hace Raymond al llegar a esa columna: cortar el puente, el incendio o encender las trampas
        if n['event'].get('kind') not in ('bridge', 'fire', 'engine'):
            raise Error('No conozco eso que hace Raymond.')
        if n['event']['kind'] == 'bridge' and not any(t['kind'] == 'bridge' for t in limpio['things']):
            raise Error('Para que Raymond corte el puente hace falta un puente de tablas.')
        limpio['event'] = {'kind': n['event']['kind'], 'at': entero(n['event'].get('at'), 'donde salta lo de Raymond', 0, ANCHO)}
        if n['event']['kind'] == 'fire':
            limpio['event']['speed'] = entero(n['event'].get('speed') or 420, 'lo que corre el fuego', 100, 500)
    if n.get('slips'):  # donde MariSAD puede tropezar (marisa.py): columna y altura
        limpio['slips'] = [[entero(a, 'tropiezo', 0, ANCHO), entero(b, 'tropiezo', 0, 160)] for a, b in n['slips']]
    if isinstance(n.get('tip'), list) and len(n['tip']) == 2:
        limpio['tip'] = [entero(v, 'pista', 0, ANCHO) for v in n['tip']]
    return limpio


def exe():
    """El juego de debug mas reciente (el normal o el de pruebas): solo ese sabe abrir un nivel suelto."""
    hay = [p for p in (os.path.join(RAIZ, 'export', c, 'bin', 'FNF2026Playground.exe') for c in (os.path.join('debug', 'windows'), 'pruebas')) if os.path.isfile(p)]
    return max(hay, key=os.path.getmtime) if hay else None


def builds():
    """Las compilaciones que ya entienden estas piezas: las hechas despues del ultimo cambio del movimiento."""
    codigo = os.path.getmtime(os.path.join(AQUI, '..', 'source', 'backend', 'platform', 'PlatformWorld.hx'))
    for cual in ('debug', 'release'):
        bin_ = os.path.join(RAIZ, 'export', cual, 'windows', 'bin')
        juego = os.path.join(bin_, 'FNF2026Playground.exe')
        if os.path.isfile(juego) and os.path.getmtime(juego) > codigo and os.path.isdir(os.path.join(bin_, *DATOS)):
            yield bin_


def listas():
    arte = os.path.join(RAIZ, 'assets', 'shared', 'images', 'platform')
    fondos = sorted(f[:-8] for f in os.listdir(os.path.join(arte, 'backs')) if f.endswith('_sky.png'))
    return {'temas': [f for f in fondos if os.path.isfile(os.path.join(arte, f + '.png'))]}


def niveles():
    lista = []
    for f in sorted(os.listdir(os.path.dirname(ruta('x')))):
        if not f.endswith('.json'):
            continue
        ident = f[:-5]
        try:
            n = leer(ident)
            lista.append({'id': ident, 'nombre': n.get('name', ident), 'sitio': SITIOS.get(ident, ('',))[0], 'editado': bool(n.get('edited')), 'copias': len(copias(ident)[1])})
        except (ValueError, Error):
            pass
    orden = list(SITIOS)
    return sorted(lista, key=lambda n: (orden.index(n['id']) if n['id'] in orden else 99, n['id']))


def guardar(ident, nivel):
    nivel = revisar(nivel)
    if SITIOS.get(ident, (0, None))[1]:
        if nivel['goal'] != 'switch' or nivel['color'] != SITIOS[ident][1]:
            raise Error('Este sale en un interruptor del mapa: la meta tiene que ser su botón, y de su color.')
    elif ident in SITIOS and nivel['goal'] != 'door':
        raise Error('Este sale en un castillo del mapa: la meta tiene que ser la puerta.')
    copiar(ident)
    nivel['edited'] = True
    escribir(ruta(ident), nivel)
    for b in builds():
        escribir(ruta(ident, b), nivel)


def hacer(p):
    que, ident = p.get('que'), p.get('id')
    donde = ruta(ident)
    if que == 'guardar':
        if not os.path.isfile(donde):
            raise Error('Ese nivel ya no existe.')
        guardar(ident, p.get('nivel'))
    elif que == 'nuevo':
        if os.path.exists(donde):
            raise Error('Ya hay un nivel con ese nombre.')
        de = p.get('de')
        if de:
            nivel = leer(de)
            nivel['name'] = str(p.get('nombre') or ident)[:60]
            nivel.pop('scene', None)
            nivel.pop('limit', None)
            nivel.pop('race', None)
        else:
            filas = ['.' * 60 for _ in range(19)] + ['#' * 60 for _ in range(5)]
            filas[18] = '...S' + '.' * 51 + 'D....'
            nivel = {'name': str(p.get('nombre') or ident)[:60], 'theme': 'w1', 'back': 'w1', 'plank': 'wood', 'front': '', 'goal': 'door', 'rows': filas, 'things': []}
        nivel['edited'] = True
        nivel.pop('route', None)
        escribir(donde, {**revisar(nivel), 'edited': True})
    elif que == 'poner':
        # un nivel suyo, en el sitio de uno del mapa
        sitio = p.get('sitio')
        if sitio not in SITIOS or ident == sitio:
            raise Error('Ese sitio no existe.')
        nivel, color = leer(ident), SITIOS[sitio][1]
        if color:
            if nivel['goal'] != 'switch':
                raise Error('Ese sitio es un interruptor: cambia antes la meta del nivel a «interruptor» y ponle su botón.')
            nivel['color'] = color
        elif nivel['goal'] != 'door':
            raise Error('Ese sitio es un castillo: cambia antes la meta del nivel a «puerta» y ponla.')
        apartar(sitio)  # siempre: se cambia entero
        guardar(sitio, nivel)
    elif que == 'borrar':
        if ident in SITIOS:
            raise Error('Ese sale en el mapa: no se puede borrar. Puedes volver a una copia.')
        leer(ident)
        apartar(ident, '_borrado')
        os.remove(donde)
    elif que == 'volver':
        carpeta, hechas = copias(ident)
        if p.get('copia') not in hechas:
            raise Error('Esa copia ya no está.')
        with open(os.path.join(carpeta, p['copia']), encoding='utf-8') as f:
            nivel = json.load(f)
        apartar(ident)
        escribir(donde, nivel)
        for b in builds():
            escribir(ruta(ident, b), nivel)
    elif que == 'marisa':
        # ella corre con una solucion grabada: si cambia el tramo, hay que buscarle otra
        if not leer(ident).get('race'):
            raise Error('Este nivel no tiene carrera.')
        hecho = subprocess.run([sys.executable, os.path.join(AQUI, 'platform_check', 'marisa.py'), ident], cwd=RAIZ, capture_output=True, text=True, encoding='utf-8', errors='replace',
                               env={**os.environ, 'PYTHONIOENCODING': 'utf-8'})
        if hecho.returncode:
            raise Error('MariSAD no encuentra cómo llegar a la meta: ese tramo no se puede pasar tal y como está.' if 'No llega' in hecho.stderr else 'No se ha podido buscar: ' + hecho.stderr.strip()[-200:])
        for b in builds():
            os.makedirs(os.path.join(b, *DATOS, 'race'), exist_ok=True)
            shutil.copyfile(os.path.join(RAIZ, *DATOS, 'race', ident + '.json'), os.path.join(b, *DATOS, 'race', ident + '.json'))
        return {'niveles': niveles(), 'dice': hecho.stdout.strip().splitlines()[-2:]}
    elif que == 'probar':
        juego = exe()
        if not juego:
            raise Error('No está compilado el juego de debug: herramientas.bat, opción 1.')
        if os.path.getmtime(juego) < os.path.getmtime(os.path.join(AQUI, '..', 'source', 'backend', 'platform', 'PlatformWorld.hx')):
            raise Error('El juego compilado es más viejo que las piezas de este editor: hay que compilarlo (herramientas.bat, opción 1).')
        leer(ident)
        llenos = [c for c in p.get('llenos', []) if c in COLORES]
        orden = [juego, '-practice', '-platform', ident, '-platform-file', donde, '-platform-edit', '-platform-solid', ','.join(llenos) or '-', '-raymond-pc', 'Sam']
        if p.get('columna') is not None:
            orden += ['-platform-at', str(entero(p['columna'], 'columna', 0, ANCHO))]
        global JUEGO
        if JUEGO is not None and JUEGO.poll() is None:  # el que abrio esta pagina, y ningun otro
            JUEGO.terminate()
            JUEGO.wait(5)
        JUEGO = subprocess.Popen(orden, cwd=os.path.dirname(juego), stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    else:
        raise Error('No sé hacer eso.')
    return {'niveles': niveles()}


JUEGO = None


class Servidor(BaseHTTPRequestHandler):
    server_version = 'niveles'
    protocol_version = 'HTTP/1.1'

    def log_message(self, *_):
        pass

    def manda(self, codigo, cuerpo, tipo='application/json; charset=utf-8'):
        if not isinstance(cuerpo, bytes):
            cuerpo = json.dumps(cuerpo, ensure_ascii=False).encode('utf-8')
        self.send_response(codigo)
        for k, v in (('Content-Type', tipo), ('Content-Length', str(len(cuerpo))), ('Cache-Control', 'no-store'), ('X-Content-Type-Options', 'nosniff'), ('Referrer-Policy', 'no-referrer'),
                     ('Content-Security-Policy', "default-src 'none'; connect-src 'self'; img-src 'self'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'")):
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(cuerpo)

    def de_casa(self):
        sitios = {f'127.0.0.1:{PUERTO}', f'localhost:{PUERTO}'}
        origen = self.headers.get('Origin')
        return self.headers.get('Host') in sitios and (origen is None or origen in {'http://' + s for s in sitios})

    def do_GET(self):
        if not self.de_casa():
            return self.manda(403, {'error': 'No.'})
        partes = urlsplit(self.path)
        donde, pregunta = partes.path, parse_qs(partes.query)
        try:
            if donde == '/':
                with open(os.path.join(AQUI, 'niveles', 'index.html'), encoding='utf-8') as f:
                    return self.manda(200, f.read().replace('{{LLAVE}}', LLAVE).encode('utf-8'), 'text/html; charset=utf-8')
            if donde == '/quien':
                return self.manda(200, {'soy': 'niveles', 'raiz': RAIZ})
            if donde == '/datos':
                return self.manda(200, {'niveles': niveles(), 'colores': COLORES, 'sitios': {k: {'nombre': v[0], 'color': v[1]} for k, v in SITIOS.items()}, **listas()})
            if donde == '/nivel':
                ident = pregunta.get('id', [''])[0]
                with CERROJO:
                    return self.manda(200, {'nivel': leer(ident), 'copias': copias(ident)[1]})
            m = re.fullmatch(r'/arte/((?:platform/(?:backs/)?|cards/)[a-z0-9_]+)\.(png|xml)', donde)
            if m:
                archivo = os.path.join(RAIZ, 'assets', 'shared', 'images', *m[1].split('/')) + '.' + m[2]
                if os.path.isfile(archivo):
                    with open(archivo, 'rb') as f:
                        return self.manda(200, f.read(), 'image/png' if m[2] == 'png' else 'text/xml; charset=utf-8')
            self.manda(404, {'error': 'No existe.'})
        except ConnectionError:
            pass
        except Error as e:
            self.manda(409, {'error': str(e)})
        except Exception as e:
            self.manda(500, {'error': f'{type(e).__name__}: {e}'})

    def do_POST(self):
        largo = int(self.headers.get('Content-Length') or 0)
        if not self.de_casa() or not secrets.compare_digest(self.headers.get('X-Llave') or '', LLAVE) or largo > 1_000_000 or self.path != '/hacer':
            self.close_connection = True
            return self.manda(403, {'error': 'Recarga la página: es de otra vez que se abrió.'})
        try:
            p = json.loads(self.rfile.read(largo))
            with CERROJO:
                self.manda(200, hacer(p))
        except Error as e:
            self.manda(409, {'error': str(e)})
        except ConnectionError:
            pass
        except Exception as e:
            self.manda(500, {'error': f'{type(e).__name__}: {e}'})


def main():
    global RAIZ, PUERTO
    for salida in (sys.stdout, sys.stderr):
        salida.reconfigure(encoding='utf-8', errors='replace')
    a = argparse.ArgumentParser(description='Su editor de niveles de plataformas.')
    a.add_argument('--raiz', default=RAIZ, help='otra carpeta, para pruebas')
    a.add_argument('--puerto', type=int, default=PUERTO)
    a.add_argument('--sin-navegador', action='store_true')
    o = a.parse_args()
    RAIZ = os.path.abspath(o.raiz)
    for PUERTO in range(o.puerto, o.puerto + 10):
        try:
            with urllib.request.urlopen(f'http://127.0.0.1:{PUERTO}/quien', timeout=0.6) as r:
                otro = json.load(r)
            if otro.get('soy') == 'niveles' and otro.get('raiz') == RAIZ:
                print('Ya estaba abierta: la enseño otra vez.')
                if not o.sin_navegador:
                    webbrowser.open(f'http://127.0.0.1:{PUERTO}/')
                return 0
            continue
        except (OSError, ValueError):
            pass
        try:
            servidor = ThreadingHTTPServer(('127.0.0.1', PUERTO), Servidor)
            break
        except OSError:
            continue
    else:
        print('No encuentro un puerto libre.')
        return 1
    servidor.daemon_threads = True
    print(f'\n  Tus niveles: http://127.0.0.1:{PUERTO}/\n\n  Deja esta ventana abierta mientras editas; para acabar, ciérrala.\n')
    if not o.sin_navegador:
        webbrowser.open(f'http://127.0.0.1:{PUERTO}/')
    try:
        servidor.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == '__main__':
    sys.exit(main())
