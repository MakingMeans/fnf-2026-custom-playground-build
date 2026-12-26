"""Su auditoria de canciones, en una pagina: canciones.bat (tools/bat) la abre.

Lee las canciones de docs/CANCIONES.md cada vez y guarda lo que escribe en docs/AUDITORIA_CANCIONES.json, al momento y nota a nota:
si Claude marca una como arreglada mientras la pagina esta abierta, no se pisan. Como la usa Claude: docs/guides/tools.md.

    python tools/auditoria.py                 la pagina
    python tools/auditoria.py --pendientes    lo que queda por arreglar, por cancion
    python tools/auditoria.py --arreglada <id> "que se ha hecho"
"""
import argparse
import json
import os
import re
import secrets
import sys
import threading
import time
import urllib.request
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
REGISTRO = os.path.join(RAIZ, 'docs', 'CANCIONES.md')
CERROJO = threading.Lock()
LLAVE = secrets.token_urlsafe(24)
PUERTO = 8785
TIPOS = ['Cámara', 'Personajes', 'Fondo', 'Flechas', 'Barra e iconos', 'Sonido', 'Vídeo', 'Mecánica', 'Alma', 'Misión', 'Dificultad', 'Textos', 'Otra cosa']
DIFICULTADES = ['Fácil', 'Normal', 'Difícil', 'Muy difícil', 'Extrema']
VEREDICTOS = ['', 'bien', 'fallos']
GENERAL = '_general'


class Error(Exception):
    pass


def canciones():
    """Las filas de las tablas del registro que tienen siete columnas, con su mundo y su nodo."""
    lista, estado, vistas = [], '', set()
    with open(REGISTRO, encoding='utf-8') as f:
        for linea in f:
            if linea.startswith('## '):
                estado = linea[3:].split(' (')[0].strip()
            c = [x.strip() for x in linea.strip().strip('|').split(' | ')]
            if not linea.startswith('| ') or len(c) != 7 or c[0] == 'Canción':
                continue
            m = re.match(r'`([^`]+)`', c[1])
            if not m or m[1] in vistas:
                continue
            vistas.add(m[1])
            sitio = re.match(r'(W\d+X?|WL) · `([^`]+)`(.*)', c[6])
            limpio = re.sub(r'[*`]', '', c[5])
            lista.append({'id': m[1], 'nombre': c[0], 'mod': c[2], 'duracion': c[3].split(' · ')[0], 'dificultad': c[4], 'mecanicas': limpio, 'estado': estado,
                          'mundo': sitio[1] if sitio else '', 'nodo': (sitio[2] + sitio[3].replace('`', '')) if sitio else re.sub(r'[*`]', '', c[6])})
    return lista


def ruta():
    return os.path.join(RAIZ, 'docs', 'AUDITORIA_CANCIONES.json')


def leer():
    try:
        with open(ruta(), encoding='utf-8') as f:
            return json.load(f)
    except FileNotFoundError:
        return {'_': 'Auditoria de canciones del autor (tools/auditoria.py). Cada nota: nueva -> arreglada (la pone Claude, con respuesta) -> confirmada, o reabierta si sigue mal.', 'tanda': 1, 'tandas': [], 'canciones': {}}


def escribir(d):
    d['canciones'] = {k: v for k, v in sorted(d['canciones'].items()) if v.get('notas') or v.get('veredicto') or v.get('dificultad')}
    texto = json.dumps(d, ensure_ascii=False, indent='\t') + '\n'
    for intento in range(8):
        try:
            with open(ruta() + '.nuevo', 'w', encoding='utf-8', newline='\n') as f:
                f.write(texto)
            os.replace(ruta() + '.nuevo', ruta())
            return
        except OSError:
            if intento == 7:
                raise
            time.sleep(0.15)


def buscar(d, nota):
    for cual, c in d['canciones'].items():
        for n in c.get('notas', []):
            if n['id'] == nota:
                return cual, c, n
    raise Error('Esa nota ya no existe.')


def texto(p, clave, largo):
    v = p.get(clave, '')
    if not isinstance(v, str) or len(v) > largo:
        raise Error('Texto demasiado largo.')
    return v.strip()


def hacer(p):
    d, que, ahora = leer(), p.get('que'), time.strftime('%Y-%m-%d %H:%M')
    if que in ('nota', 'cancion'):
        cual = p.get('cancion')
        if cual != GENERAL and cual not in {c['id'] for c in canciones()}:
            raise Error('No conozco esa canción.')
        c = d['canciones'].setdefault(cual, {})
    if que == 'nota':
        t = texto(p, 'texto', 6000)
        if not t:
            raise Error('La nota está vacía.')
        tipos = [x for x in p.get('tipos', []) if x in TIPOS]
        # la misma nota reenviada tras un corte no se apunta dos veces
        ident = p.get('id') if re.fullmatch(r'[a-z0-9]{8,20}', str(p.get('id'))) else secrets.token_hex(5)
        if not any(n['id'] == ident for n in c.get('notas', [])):
            c.setdefault('notas', []).append({'id': ident, 'texto': t, 'minuto': texto(p, 'minuto', 20), 'tipos': tipos, 'estado': 'nueva', 'tanda': d['tanda'], 'fecha': ahora})
            if cual != GENERAL:
                c['veredicto'] = 'fallos'
    elif que == 'cancion':
        if 'veredicto' in p:
            if p['veredicto'] not in VEREDICTOS:
                raise Error('Eso no vale.')
            c['veredicto'] = p['veredicto']
            c['probada'] = ahora if p['veredicto'] else ''
        if 'dificultad' in p:
            if p['dificultad'] not in [''] + DIFICULTADES:
                raise Error('Eso no vale.')
            c['dificultad'] = p['dificultad']
    elif que == 'editar':
        _, _, n = buscar(d, p.get('id'))
        t = texto(p, 'texto', 6000)
        if not t:
            raise Error('La nota está vacía.')
        n['texto'], n['minuto'] = t, texto(p, 'minuto', 20)
    elif que == 'borrar':
        _, c, n = buscar(d, p.get('id'))
        c['notas'].remove(n)
    elif que in ('confirmar', 'reabrir'):
        _, _, n = buscar(d, p.get('id'))
        n['estado'] = 'confirmada' if que == 'confirmar' else 'reabierta'
        if que == 'reabrir':
            n['tanda'] = d['tanda']
            t = texto(p, 'texto', 6000)
            if t:
                n['texto'] += f'\n[{ahora}, sigue mal] {t}'
    elif que == 'tanda':
        cuantas = sum(n['tanda'] == d['tanda'] for c in d['canciones'].values() for n in c.get('notas', []))
        if not cuantas:
            raise Error('Esta tanda aún no tiene ninguna corrección.')
        d['tandas'].append({'n': d['tanda'], 'correcciones': cuantas, 'terminada': ahora})
        d['tanda'] += 1
    else:
        raise Error('No sé hacer eso.')
    escribir(d)
    return leer()


class Servidor(BaseHTTPRequestHandler):
    server_version = 'auditoria'
    protocol_version = 'HTTP/1.1'

    def log_message(self, *_):
        pass

    def manda(self, codigo, cuerpo, tipo='application/json; charset=utf-8'):
        if not isinstance(cuerpo, bytes):
            cuerpo = json.dumps(cuerpo, ensure_ascii=False).encode('utf-8')
        self.send_response(codigo)
        for k, v in (('Content-Type', tipo), ('Content-Length', str(len(cuerpo))), ('Cache-Control', 'no-store'), ('X-Content-Type-Options', 'nosniff'), ('Referrer-Policy', 'no-referrer'),
                     ('Content-Security-Policy', "default-src 'none'; connect-src 'self'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'")):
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
        donde = urlsplit(self.path).path
        try:
            if donde == '/':
                with open(os.path.join(AQUI, 'auditoria', 'index.html'), encoding='utf-8') as f:
                    return self.manda(200, f.read().replace('{{LLAVE}}', LLAVE).encode('utf-8'), 'text/html; charset=utf-8')
            if donde == '/quien':
                return self.manda(200, {'soy': 'auditoria', 'raiz': RAIZ})
            if donde == '/datos':
                with CERROJO:
                    return self.manda(200, {'canciones': canciones(), 'datos': leer(), 'tipos': TIPOS, 'dificultades': DIFICULTADES, 'llave': LLAVE if self.headers.get('X-Llave') else ''})
            self.manda(404, {'error': 'No existe.'})
        except ConnectionError:
            pass
        except Exception as e:
            self.manda(500, {'error': f'{type(e).__name__}: {e}'})

    def do_POST(self):
        largo = int(self.headers.get('Content-Length') or 0)
        if not self.de_casa() or not secrets.compare_digest(self.headers.get('X-Llave') or '', LLAVE) or largo > 200_000 or self.path != '/hacer':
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


def pendientes():
    d, nombres = leer(), {c['id']: c for c in canciones()}
    total = 0
    for cual, c in d['canciones'].items():
        notas = [n for n in c.get('notas', []) if n['estado'] in ('nueva', 'reabierta')]
        if not notas:
            continue
        s = nombres.get(cual)
        print(f'\n{s["nombre"]} ({cual}, {s["mundo"]} {s["nodo"]})' if s else '\nGENERAL')
        for n in notas:
            total += 1
            print(f'  [{n["id"]}] tanda {n["tanda"]}{", REABIERTA" if n["estado"] == "reabierta" else ""}{" · " + n["minuto"] if n["minuto"] else ""}{" · " + ", ".join(n["tipos"]) if n["tipos"] else ""}: {n["texto"]}')
    print(f'\n{total} por arreglar. Tanda abierta: {d["tanda"]}.')
    return 0


def main():
    global RAIZ, PUERTO
    for salida in (sys.stdout, sys.stderr):
        salida.reconfigure(encoding='utf-8', errors='replace')
    a = argparse.ArgumentParser(description='Su auditoria de canciones.')
    a.add_argument('--raiz', default=RAIZ, help='otra carpeta donde guardar, para pruebas')
    a.add_argument('--puerto', type=int, default=PUERTO)
    a.add_argument('--sin-navegador', action='store_true')
    a.add_argument('--pendientes', action='store_true')
    a.add_argument('--arreglada', nargs=2, metavar=('ID', 'RESPUESTA'))
    o = a.parse_args()
    RAIZ = os.path.abspath(o.raiz)
    if o.pendientes:
        return pendientes()
    if o.arreglada:
        d = leer()
        cual, _, n = buscar(d, o.arreglada[0])
        n['estado'], n['respuesta'], n['arreglada'] = 'arreglada', o.arreglada[1], time.strftime('%Y-%m-%d %H:%M')
        escribir(d)
        print(f'{cual}: arreglada')
        return 0
    for PUERTO in range(o.puerto, o.puerto + 10):
        try:
            with urllib.request.urlopen(f'http://127.0.0.1:{PUERTO}/quien', timeout=0.6) as r:
                otro = json.load(r)
            if otro.get('soy') == 'auditoria' and otro.get('raiz') == RAIZ:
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
    print(f'\n  Tus correcciones: http://127.0.0.1:{PUERTO}/\n\n  Se guarda solo en docs\\AUDITORIA_CANCIONES.json. Deja esta ventana abierta mientras escribes; para acabar, ciérrala.\n')
    if not o.sin_navegador:
        webbrowser.open(f'http://127.0.0.1:{PUERTO}/')
    try:
        servidor.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == '__main__':
    sys.exit(main())
