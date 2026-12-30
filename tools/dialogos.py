#!/usr/bin/env python3
"""Pagina para revisar y cambiar los dialogos de todos los personajes (dialogos.bat).

    python tools/dialogos.py [--raiz <carpeta>] [--puerto 8765] [--sin-navegador] [--mudo]
    python tools/dialogos.py --comprobar      falla si hay una seccion sin contexto, o si guardar sin cambios cambiaria algun archivo

Solo escucha en 127.0.0.1. Guarda en los JSON de assets/ (y en las builds, si existen), con una copia antes en partidas/copias_dialogos/.
Lo revisado y las notas para Claude, en docs/REVISION_DIALOGOS.json. Cuando sale cada cosa, en tools/dialogos/contexto.py.
`--raiz`: otra carpeta con assets/ (para probar sin tocar los de verdad); alli «Ver en el juego» solo dice lo que abriria.
"""
import argparse
import hashlib
import json
import os
import re
import secrets
import shutil
import struct
import subprocess
import sys
import threading
import time
import urllib.request
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from json.decoder import scanstring
from urllib.parse import unquote, urlsplit

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, 'dialogos'))
import contexto as C  # noqa: E402
import paginas as P  # noqa: E402

REPO = os.path.dirname(AQUI)
RAIZ = REPO
R = 'assets/shared/data/raymond/'
T = 'assets/shared/data/gaster_shop/'
D = 'assets/shared/data/danmaku/'
CODES = 'assets/base_game/shared/data/codes.json'
HINTS = 'assets/shared/data/overworld_hints.json'
ROLL = 'assets/shared/data/staff_roll.json'
LINES = 'assets/shared/data/game_lines.json'
DESC = 'assets/shared/data/descriptions.json'
REVISION = 'docs/REVISION_DIALOGOS.json'
EXE = 'export/debug/windows/bin/FNF2026Playground.exe'
FUENTES = ['femme-serif.ttf', 'femme-condensed.ttf', 'bikini-krabbypatty.otf', 'ddto-riffic.ttf', 'touhou-biolinum.otf', 'vcr.ttf']
CERROJO = threading.Lock()


# ------------------------------------------------------------------------------------------------------ los JSON, sin tocar lo que no cambia
def leer(ruta):
    with open(os.path.join(RAIZ, ruta), encoding='utf-8', newline='') as f:
        return f.read()


def salta(t, i):
    while t[i] in ' \t\r\n':
        i += 1
    return i


def ubicar(t, ruta):
    """Donde empieza y acaba, en el texto, el valor de esa ruta (claves e indices)."""
    leer_valor = json.JSONDecoder().raw_decode
    i = salta(t, 0)
    for clave in ruta:
        lista = t[i] == '['
        i, n = salta(t, i + 1), 0
        while True:
            if lista:
                esta = n == clave
            else:
                nombre, i = scanstring(t, i + 1)
                i = salta(t, salta(t, i) + 1)
                esta = nombre == clave
            if esta:
                break
            i = salta(t, leer_valor(t, i)[1])
            if t[i] != ',':
                raise KeyError(clave)
            i, n = salta(t, i + 1), n + 1
    return i, leer_valor(t, i)[1]


def suelto(o):
    return not any(isinstance(x, (dict, list)) for x in (o.values() if isinstance(o, dict) else o))


def escribir(o, estilo, nivel=0):
    sangria, hojas, fondo = estilo
    if not isinstance(o, (dict, list)) or not o or nivel >= fondo or (hojas and suelto(o)):
        return json.dumps(o, ensure_ascii=False)
    dentro, a, b = (([json.dumps(k, ensure_ascii=False) + ': ' + escribir(v, estilo, nivel + 1) for k, v in o.items()], '{', '}') if isinstance(o, dict)
                    else ([escribir(v, estilo, nivel + 1) for v in o], '[', ']'))
    margen = sangria * (nivel + 1)
    return a + '\n' + ',\n'.join(margen + d for d in dentro) + '\n' + sangria * nivel + b


ESTILOS = {}


def estilo(t):
    """El formato con el que esta escrito ese archivo: (sangria, si lo que no lleva nada dentro va en una linea, a partir de que nivel va todo en una linea)."""
    t = t.replace('\r\n', '\n').rstrip('\n')
    clave = hashlib.sha1(t.encode('utf-8')).hexdigest()
    if clave not in ESTILOS:
        o, ESTILOS[clave] = json.loads(t), (' ', False, 99) if t.startswith('{\n "') else ('\t', True, 99)
        for posible in [(s, h, f) for s in ('\t', ' ') for h in (True, False) for f in (1, 2, 3, 4, 5, 99)]:
            if escribir(o, posible) == t:
                ESTILOS[clave] = posible
                break
    return ESTILOS[clave]


def poner(t, ruta, valor):
    ini, fin = ubicar(t, ruta)
    nuevo = escribir(valor, estilo(t), len(ruta))
    return t[:ini] + (nuevo.replace('\n', '\r\n') if '\r\n' in t else nuevo) + t[fin:]


def sacar(o, ruta):
    for clave in ruta:
        o = o[clave]
    return o


def vinetas(final):
    """Los dibujos que puede llevar una frase de un final, los suyos primero (images/raymond/vignettes)."""
    todos = sorted(f[:-4] for f in os.listdir(os.path.join(REPO, 'assets/shared/images/raymond/vignettes')) if f.endswith('.png'))
    return [v for v in todos if v.startswith(final + '_')] + [v for v in todos if not v.startswith(final + '_')]


def firma(valor):
    return hashlib.sha1(json.dumps(valor, ensure_ascii=False, sort_keys=True).encode('utf-8')).hexdigest()[:12]


# ------------------------------------------------------------------------------------------------------ de cada formato a frases, y vuelta
# una frase: o (su sitio en el archivo; None si es nueva), q quien habla, c cara, t texto, v tono, a accion, x fija (no se toca), et rotulo
def a_frases(formato, valor):
    lista = valor if isinstance(valor, list) and formato != 'par1' else [valor]
    out = []
    for i, x in enumerate(lista):
        f = {'o': i, 'q': '', 'c': '', 't': '', 'v': '', 'a': ''}
        if x is None:
            f['x'] = True
        elif isinstance(x, str):
            f['t'] = x
        elif formato == 'raymond':
            f['c'], f['t'] = x[0], x[1]
            f['v'], f['a'] = (x[2] if len(x) > 2 else ''), (x[3] if len(x) > 3 else '')
        elif formato == 'tienda':
            f['t'], f['c'] = x['text'], x.get('face') or ''
            f['mas'] = {k: v for k, v in x.items() if k not in ('text', 'face')}
        elif formato in ('par', 'par1'):
            f['c'], f['t'] = x[0] or '', x[1]
        elif formato == 'charla':
            f['q'], f['c'], f['t'] = x[0], x[1] or '', x[2]
            f['v'], f['a'] = (x[3] if len(x) > 3 else ''), (x[4] if len(x) > 4 else '')  # el tono y la postura: solo entre Raymond y MariSAD
        elif formato == 'danmaku':
            f['q'], f['c'], f['t'] = x['who'], x.get('face', ''), x['text']
        elif formato == 'creditos':
            f['q'], f['t'] = x[0], x[1]
        out.append(f)
    return out


def a_item(formato, f, viejo):
    if f.get('x'):
        return None
    texto = f['t']
    if formato == 'raymond':
        cola = [f['v'], f['a']]
        if isinstance(viejo, str) and not f['c'] and not any(cola):
            return texto
        if viejo is None and formato == 'raymond' and f.get('solo') and not f['c'] and not any(cola):
            return texto
        if isinstance(viejo, list) and (viejo[2:] + ['', ''])[:2] == cola:
            return [f['c'], texto] + viejo[2:]
        while cola and not cola[-1]:
            cola.pop()
        return [f['c'], texto] + cola
    if formato == 'tienda':
        nuevo = dict(viejo) if isinstance(viejo, dict) else {}
        nuevo['text'] = texto
        if f['c']:
            nuevo['face'] = f['c']
        else:
            nuevo.pop('face', None)
        return nuevo
    if formato in ('par', 'par1', 'charla'):
        cara = f['c']
        if not cara and viejo is not None:
            cara = viejo[len(viejo) - 2 if formato != 'charla' else 1]
            cara = '' if cara else cara
        elif not cara and f.get('nula'):
            cara = None
        cola = [f['v'], f['a']] if formato == 'charla' else []
        while cola and not cola[-1]:
            cola.pop()
        return ([f['q']] if formato == 'charla' else []) + [cara, texto] + cola
    if formato == 'danmaku':
        nuevo = dict(viejo) if isinstance(viejo, dict) else {}
        nuevo.update({'who': f['q'], 'face': f['c'], 'text': texto})
        return nuevo
    if formato == 'creditos':
        return [f['q'], texto]
    return texto


def a_valor(escena, frases, viejo):
    formato = escena['formato']
    if formato == 'par1':
        return a_item(formato, frases[0], viejo)
    antes = viejo if isinstance(viejo, list) else [viejo]
    solo = bool(antes) and all(isinstance(x, str) for x in antes)
    nulas = bool(antes) and all(isinstance(x, list) and x[0] is None for x in antes)
    lista = []
    for f in frases:
        o = f.get('o')
        f = dict(f, solo=solo, nula=nulas)
        lista.append(a_item(formato, f, antes[o] if isinstance(o, int) and 0 <= o < len(antes) else None))
    # en las tiendas, una sola frase puede ir sin lista: se deja como estaba
    return lista[0] if not isinstance(viejo, list) and len(lista) == 1 else lista


# ------------------------------------------------------------------------------------------------------ las escenas
class Escenas:
    def __init__(self):
        self.lista, self.fallos, self.textos = [], [], {}
        for hacer in (self.raymond, self.tiendas, self.archivos, self.danmaku, self.almas, self.mapa, self.resto, self.guia, self.lineas, self.descripciones, self.codigo):
            hacer()
        self.por_id = {e['id']: e for e in self.lista}
        if len(self.por_id) < len(self.lista):
            vistos = set()
            self.fallos += ['id repetido: ' + e['id'] for e in self.lista if e['id'] in vistos or vistos.add(e['id'])]

    def json(self, ruta):
        if ruta not in self.textos:
            self.textos[ruta] = json.loads(leer(ruta))
        return self.textos[ruta]

    def mete(self, grupo, momento, archivo, ruta, formato, ctx, **mas):
        """`ruta`: la lista (o la frase) que se edita. `campos`: en vez de una lista, textos sueltos [(ruta, rotulo, opcional)]."""
        e = {'id': archivo.split('/')[-1].replace('.json', '') + '/' + '/'.join(map(str, ruta)), 'grupo': grupo, 'momento': momento, 'archivo': archivo, 'ruta': ruta, 'formato': formato,
             'titulo': ctx['titulo'], 'cuando': ctx['cuando'], 'si': ctx.get('si', ''), 'modo': ctx.get('modo', 'seguidas'), 'caja': ctx.get('caja', ''), 'ultima': ctx.get('ultima', ''),
             'juego': ctx.get('juego', ''), 'quien': '', 'fija': False, 'aviso': ''}
        e.update(mas)
        datos = self.json(archivo)
        if 'campos' in e:
            e['fija'] = True
            campos = [c if len(c) > 2 else (*c, False) for c in e['campos']]
            e['campos'] = campos
            e['frases'] = []
            for i, (r, rotulo, opcional) in enumerate(campos):
                try:
                    texto = sacar(datos, r)
                except (KeyError, IndexError):
                    if not opcional:
                        raise
                    texto = ''
                e['frases'].append({'o': i, 'q': '', 'c': '', 't': texto, 'v': '', 'a': '', 'et': rotulo})
            e['firma'] = firma([f['t'] for f in e['frases']])
        else:
            valor = sacar(datos, ruta)
            e['frases'] = a_frases(formato, valor)
            e['firma'] = firma(valor)
        self.lista.append(e)

    def faltan(self, archivo, claves, conocidas):
        self.fallos += [f'{archivo}: «{k}» no tiene contexto (ponlo en tools/dialogos/contexto.py)' for k in claves if k not in conocidas]
        self.fallos += [f'{archivo}: contexto.py habla de «{k}», que ya no existe' for k in conocidas if k not in claves]

    # -------------------------------------------------- Raymond
    def raymond(self):
        guion, actos, juegos = self.json(R + 'script.json'), self.json(R + 'acts.json'), self.json(R + 'mischief.json')
        actos_por_momento = dict(C.ACTOS)
        usadas = []

        def acto(momento):
            for c in actos_por_momento.get(momento, []):
                if c['clave'] in actos:
                    self.mete('raymond', momento, R + 'acts.json', [c['clave']], 'raymond', c, quien='raymond')

        for momento, escenas in C.RAYMOND:
            for c in escenas:
                usadas.append(c['clave'])
                if c['clave'] not in guion:
                    continue
                fija = c['clave'] in C.FIJAS
                final = re.match(r'ending\d', c['clave']) if not fija else None
                self.mete('raymond', momento, R + 'script.json', [c['clave']], 'raymond', c, quien='raymond', fija=fija, **({'vinetas': vinetas(final[0])} if final else {}),
                          aviso='Las tres primeras líneas de este rótulo son las que elegiste para los finales.' if c['clave'] in ('ending1_card', 'ending2_card') else '')
            if momento.startswith('La entrada de Hakurei II'):
                for c in C.MARISA:
                    self.mete('raymond', momento, R + 'marisa.json', [c['clave']], 'raymond', c, quien='marisad')
                self.faltan('marisa.json', list(self.json(R + 'marisa.json')), [c['clave'] for c in C.MARISA])
                duo = self.json(R + 'duet.json')
                for c in C.DUETO:
                    valor = duo.get(c['clave'], [])
                    varias = valor and isinstance(valor[0][0], list)
                    for i in range(len(valor)) if varias else [None]:
                        self.mete('raymond', momento, R + 'duet.json', [c['clave']] + ([] if i is None else [i]), 'charla',
                                  dict(c, titulo=c['titulo'] + (f' ({i + 1} de {len(valor)})' if varias and len(valor) > 1 else '')), quien='marisad', hablan=['marisad', 'raymond'])
                self.faltan('duet.json', list(duo), [c['clave'] for c in C.DUETO])
                for c in C.CASTILLOS:
                    self.mete('raymond', momento, R + 'castles.json', [c['clave']], 'raymond', c, quien='raymond')
            acto(momento)
            if momento == 'Cierras el juego a mitad':
                acto('Tocas sus archivos')
                for c in C.TRAVESURAS:
                    if c['clave'] in juegos:
                        self.mete('raymond', 'Toca tu PC', R + 'mischief.json', [c['clave']], 'raymond', c, quien='raymond')
                for i, nota in enumerate(juegos['desktop']):
                    self.mete('raymond', 'Toca tu PC', R + 'mischief.json', ['desktop', i], 'texto',
                              C.s('', f'Nota {i + 1} del escritorio: {nota[0]}', 'Una de las diez que deja en el escritorio tras la charla del castillo de W5. La primera línea es el nombre del archivo.', modo='seguidas', caja='archivo'), quien='raymond')
                self.mete('raymond', 'Toca tu PC', R + 'mischief.json', ['mark'], 'texto', C.s('', 'La firma de las notas', 'Al final de cada nota del escritorio. UNDO_EVERYTHING.bat la busca para saber cuáles borrar.', caja='archivo'),
                          quien='raymond', campos=[(['mark'], 'Firma')], aviso='No cambies la parte que empieza por «-- R.» sin dejar una nota: el .bat reconoce las notas por ella.')
        teatro = self.json(R + 'drawing.json')
        for c in C.TEATRO:
            self.mete('raymond', 'El teatro de MariSAD (W14)', R + 'drawing.json', [c['clave']], 'charla', c, quien='marisad', hablan=['marisad', 'raymond'])
        self.faltan('drawing.json', list(teatro), [c['clave'] for c in C.TEATRO])
        self.faltan('script.json', list(guion), usadas)
        conocidas = [c['clave'] for _, l in C.ACTOS for c in l] + list(C.ACTOS_TIENDA)
        self.faltan('acts.json', [k for k in actos if k not in C.IGNORAR['acts.json']], conocidas)
        self.faltan('mischief.json', [k for k in juegos if k not in C.IGNORAR['mischief.json']], [c['clave'] for c in C.TRAVESURAS])

    # -------------------------------------------------- las tiendas
    def condicion(self, v):
        partes = []
        for k, x in v.items():
            if k == 'lines':
                continue
            if k == 'beaten':
                mundo, nodo = x.split('::')
                partes.append(f'con {self.nodo(mundo, nodo)} superado')
            elif k in ('stars', 'cards'):
                partes.append(f'con {x} {"de star power" if k == "stars" else "cartas"} o más')
            else:
                que = {'won': 'si ya se ha superado su reto', 'keepsake': 'si ya ha reconocido su key item', 'all': 'si los cuatro tenderos han reconocido su key item', 'fell': 'si ya se ha caído del puente de W12',
                       'cursed': 'si ya ha caído alguna maldición'}.get(k)
                if que is None:
                    self.fallos.append(f'condicion de tienda sin explicar: {k}')
                partes.append(que or k)
        return ' y '.join(partes)

    def nodo(self, mundo, nodo):
        corto = 'W' + mundo[5:].upper()
        if nodo.startswith('castillo'):
            return f'el castillo final de {corto}'
        try:
            for n in self.json(f'assets/shared/overworlds/{mundo}.json')['nodes']:
                if n['id'] == nodo:
                    return f'{n["name"] or nodo} ({corto})'
        except (OSError, ValueError, KeyError):
            pass
        return f'{nodo} ({corto})'

    def tiendas(self):
        actos, fichas = self.json(R + 'acts.json'), self.json(R + 'characters.json')
        en_disco = [f[:-5] for f in os.listdir(os.path.join(RAIZ, T)) if f.startswith('gaster_') and f.endswith('.json')]
        self.faltan('gaster_shop/', en_disco, list(C.TIENDAS))
        for tienda, (dueno, mundo, usada) in C.TIENDAS.items():
            if tienda not in en_disco:
                continue
            datos, archivo = self.json(T + tienda + '.json'), T + tienda + '.json'
            self.fallos += [f'{tienda}.json: campo «{k}» sin contexto' for k in datos if k not in C.IGNORAR['tienda']]
            juego = f'-practice -raymond-phase 9 -gaster-shop {tienda}'
            sitio = f' en {mundo}' if dueno == 'gaster' else ''
            if not usada:
                for k in ('first', 'return'):
                    self.mete('resto', 'Sin usar', archivo, [k], 'tienda', C.s('', f'Tienda vieja de Gaster en {mundo}: {"primera visita" if k == "first" else "vuelves"}', 'No sale: esa tienda ya no está en el mapa.', 'Sin usar.', caja='gaster'), quien='gaster')
                continue
            m = f'{mundo}: ' if dueno == 'gaster' else ''
            self.mete(dueno, m + 'Al entrar', archivo, ['first'], 'tienda', C.s('', 'Se presenta' + sitio, f'La primera vez que se entra en su tienda{sitio}.', '', juego + ' -shop-visits 0'), quien=dueno)
            if 'return' in datos:
                self.mete(dueno, m + 'Al entrar', archivo, ['return'], 'tienda', C.s('', 'Vuelves' + sitio, f'Cada vez que se vuelve a entrar en su tienda{sitio}.', '', juego + ' -shop-visits 2'), quien=dueno)
            lineas = datos.get('lines', {})
            self.fallos += [f'{tienda}.json: la frase «{k}» no tiene contexto' for k in lineas if k not in C.TIENDA]
            for parte in C.MOMENTOS_TIENDA:
                if parte == 'Hablar':
                    self.temas(dueno, m, archivo, datos, juego, tienda)
                for k, (momento, titulo, cuando, si, modo) in C.TIENDA.items():
                    if momento != parte or k not in lineas:
                        continue
                    ver = {'Comprar': '-shop-menu', 'Vender': '-shop-sell', 'Rezar': '-shop-pray', 'Hablar': '-shop-talk'}.get(parte, '')
                    ver = {'keepsake': '-shop-keepsake', 'offer': '-shop-main', 'idle': '-shop-main', 'ask_duel': '-shop-duel', 'leave': '-shop-leave'}.get(k, ver)
                    if k == 'keepsake' or parte in ('Su reto', 'El octavo candado') and k != 'ask_duel':
                        ver = None
                    especial = {'deserted': '-practice -raymond-phase 9 -gaster-shop gaster_w3 -tk-step 1', 'second_half': '-practice -raymond-phase 9 -gaster-shop gaster_w0 -tk-step 1'}.get(k, '')
                    if parte == 'Rezar' and ver:
                        ver += ' 0 -xp 2000 -cursed ' + {'gaster': 'blind', 'femme': 'sick', 'tetoling': 'deaf', 'phanes': 'wicked'}[dueno]
                    # las preguntas de Infemme salen en otro cuadro, mas estrecho
                    caja = 'femme_ask' if dueno == 'femme' and k.startswith('ask_') or dueno == 'femme' and k == 'full' else 'gaster_ask' if dueno == 'gaster' and k.startswith('ask_') else dueno
                    self.mete(dueno, m + parte, archivo, ['lines', k], 'tienda', C.s(k, titulo, cuando, si, especial or (juego + ' ' + ver if ver else ''), modo, caja), quien=dueno)
            # lo que hace cada objeto, contado por quien lo vende, al confirmar la compra
            vende = [i for i in self.json(T + 'items.json')['items'] if tienda != 'gaster_w0' and (i.get('shop') is None or tienda in (i['shop'] if isinstance(i['shop'], list) else [i['shop']]))]
            explica = datos.get('items', {})
            self.fallos += [f'{tienda}.json: no explica «{i["id"]}» (en `items`)' for i in vende if i['id'] not in explica]
            for fila, i in enumerate(vende):
                if i['id'] in explica:
                    si = 'Cuando ya se ha ganado su ayuda.' if dueno in i.get('help', []) else f'Con {i["stars"]} de star power.' if i.get('stars') else ''
                    self.mete(dueno, m + 'Comprar: qué hace cada cosa', archivo, ['items', i['id']], 'tienda',
                              C.s('', i['name'].title() if i['id'] != 'glitched_item' else 'El objeto glitcheado', 'Al confirmar la compra: cuenta qué hace, a su manera. El nombre y el precio ya salen al lado.', si, juego + ' -shop-menu', 'azar', {'femme': 'femme_ask', 'gaster': 'gaster_ask'}.get(dueno, dueno)), quien=dueno)
            if dueno != 'gaster' or tienda == 'gaster_w3':
                for k, (titulo, cuando, si) in C.ACTOS_TIENDA.items():
                    ver = {('shop_left', 'femme'): '-left shop:femme', ('shop_ran', 'phanes'): '-left duel:phanes'}.get((k, dueno), '')
                    self.mete(dueno, 'Lo que haces por tu cuenta', R + 'acts.json', [k, dueno], 'par', C.s('', titulo, cuando, si, juego + ' ' + ver if ver else ''), quien=dueno)
                self.mete(dueno, 'Lo que haces por tu cuenta', R + 'characters.json', ['shop', dueno], 'par',
                          C.s('', 'Borraste su archivo', 'Al volver a entrar en su tienda, en vez del saludo.', 'Si se ha borrado su archivo, la primera vez.' + ('' if dueno == 'gaster' else ' Además sube los precios un 25 % hasta superar una canción, y no lo dice.')), quien=dueno)
            palabras = datos.get('words', {})
            if palabras:
                self.fallos += [f'{tienda}.json: el rótulo «{k}» no tiene contexto' for k in palabras if k not in C.ROTULOS]
                self.mete(dueno, m + 'Rótulos de los menús', archivo, ['words'], 'campos', C.s('', 'Rótulos de los menús', 'Los textos de los botones y las listas de su tienda.', '', juego + ' -shop-main'), quien='nadie',
                          campos=[(['words', k], C.ROTULOS.get(k, k)) for k in palabras])
        for i, p in enumerate(self.json(T + 'quiz.json')['questions']):
            campos = [(['questions', i, 'ask'], 'Pregunta')] + [(['questions', i, 'answers', n], 'Respuesta buena' if n == 0 else 'Respuesta mala') for n in range(len(p['answers']))]
            self.mete('tetoling', 'Quiz: las preguntas', T + 'quiz.json', ['questions', i], 'campos',
                      C.s('', f'Pregunta {i + 1}' + (' (de broma)' if p.get('joke') else ''), 'En el quiz: cinco al azar de todas, con las respuestas barajadas.', 'Como mucho sale una de broma.' if p.get('joke') else ''), quien='tetoling',
                      campos=campos + [(['questions', i, 'say'], 'Lo que dice con esta pregunta (opcional)', True)])
        lineas = self.json(T + 'quiz.json')['lines']
        self.faltan('quiz.json', list(lineas), list(C.QUIZ))
        for k, (titulo, cuando, modo) in C.QUIZ.items():
            self.mete('tetoling', 'Quiz: lo que dice', T + 'quiz.json', ['lines', k], 'texto', C.s('', titulo, cuando, '', '', modo, 'quiz'), quien='tetoling')

    def temas(self, dueno, m, archivo, datos, juego, tienda):
        for i, tema in enumerate(datos.get('talk', [])):
            varias, capitulos = len(tema['variants']) > 1, tema.get('chapters') is True
            for n, v in enumerate(tema['variants']):
                si = self.condicion(v)
                if capitulos:
                    titulo, cuando = f'«{tema["name"]}», capítulo {n + 1}', f'En TALK, al elegir «{tema["name"]}»: cuenta un capítulo cada vez, en orden, y al acabarlos vuelve al primero.'
                else:
                    titulo = f'«{tema["name"]}»' + (f', versión {n + 1}' if varias else '')
                    cuando = f'En TALK, al elegir «{tema["name"]}».' + (' De sus versiones, sale la última que se cumpla.' if varias else '')
                si = (si[:1].upper() + si[1:] + '.') if si else ('Mientras no se cumpla la siguiente versión.' if varias and not capitulos else '')
                fila = i + (1 if 'hints' in datos.get('words', {}) else 0) if tienda != 'gaster_w0' else 0
                extra = f' -shop-chapter {n}' if capitulos else ''
                self.mete(dueno, m + 'Hablar', archivo, ['talk', i, 'variants', n, 'lines'], 'tienda', C.s('', titulo, cuando, si, f'{juego} -shop-talk {fila}{extra}'), quien=dueno)

    # -------------------------------------------------- los personajes como archivos
    def archivos(self):
        f, a = self.json(R + 'characters.json'), self.json(R + 'acts.json')
        self.fallos += [f'characters.json: «{k}» no tiene contexto' for k in f if k not in C.IGNORAR['characters.json']]
        n = R + 'characters.json'
        nombres = dict(raymond='Raymond', **C.DUENOS)
        base = '-practice -raymond-phase 9 -title -intro-seen -files -file-chat '
        for par in f['chats']:
            uno, otro = par.split('+')
            self.mete('archivos', 'Charlas entre dos', n, ['chats', par], 'charla',
                      C.s('', f'{nombres[uno]} y {nombres[otro]}', 'Al abrir el juego después de mover el archivo de uno a la carpeta del otro, en vez de la intro. Antes van el saludo de quien recibe y la respuesta de quien llega.', '', f'{base}{otro}>{uno}', caja='archivos'),
                      quien=uno, hablan=[uno, otro])
        for quien, nombre in nombres.items():
            self.mete('archivos', 'Saludos de esas charlas', n, ['host', quien], 'par1', C.s('', f'{nombre} recibe a alguien', 'La primera frase de cualquier charla en su carpeta.', caja='archivos'), quien=quien, fija=True)
            self.mete('archivos', 'Saludos de esas charlas', n, ['guest', quien], 'par1', C.s('', f'{nombre} llega a otra carpeta', 'La segunda frase de cualquier charla en la carpeta de otro.', caja='archivos'), quien=quien, fija=True)
            titulo, cuando, si = C.CHARLA_OTRA_VEZ
            self.mete('archivos', 'Saludos de esas charlas', R + 'acts.json', ['chat_again', quien], 'par1', C.s('', f'{nombre}: {titulo[0].lower() + titulo[1:]}', cuando, si, caja='archivos'), quien=quien, fija=True)
        self.mete('raymond', 'Tocas sus archivos', n, ['raymond_deleted'], 'raymond', C.s('', 'Borras su archivo', 'Al abrir el juego, en vez de la intro: vuelve riéndose.', 'La primera vez que se borra raymond.ray (con el juego cerrado).', base + 'raymond_deleted', caja='archivos'), quien='raymond')
        for quien, nombre in nombres.items():
            self.mete('archivos', 'Lo que hay escrito dentro', n, ['files', quien], 'texto', C.s('', f'El archivo de {nombre}', 'Al abrir su archivo con el Bloc de notas, en VERY_IMPORTANT_STUFF.', caja='archivo'), quien=quien)
            if quien in f['back']:
                self.mete('archivos', 'Lo que hay escrito dentro', n, ['back', quien], 'texto', C.s('', f'Lo que se añade al de {nombre}', 'Al final de su archivo cuando vuelve después de que lo borren.', caja='archivo'), quien=quien)

    # -------------------------------------------------- danmaku
    def danmaku(self):
        for archivo in sorted((f for f in os.listdir(os.path.join(RAIZ, D)) if re.fullmatch(r'(castle|raymond)\d+\.json', f)), key=lambda f: (f[0], int(re.search(r'\d+', f)[0]))):
            d, nivel = self.json(D + archivo), archivo[:-5]
            n = int(re.search(r'\d+', archivo)[0])
            suyo = nivel.startswith('raymond')
            jefa = 'Raymond' if suyo else C.JEFAS.get(n)
            if jefa is None:
                self.fallos.append(f'{archivo}: no se quién es la jefa (contexto.py, JEFAS)')
                jefa = d['name']
            momento = {'raymond1': 'Broken Reality: Raymond', 'raymond2': 'Última batalla: Raymond'}[nivel] if suyo else f'W{n}: {jefa}'
            sitio = {'raymond1': 'Tras ganar Broken Reality', 'raymond2': 'Tras el código que apaga a Raymond'}[nivel] if suyo else f'En el castillo final de W{n}'
            for clave, titulo, cuando in [('dialogue', 'Antes de pelear', f'{sitio}, al aparecer {jefa}, antes de la pelea.'), ('win', 'Después de ganar', f'{sitio}, al ganarle, antes de ' + ('fundirse a negro.' if suyo else 'la tarjeta de resultados. En EXTRAS también.'))]:
                for quien, nombre in [('reimu', 'Reimu'), ('marisa', 'Marisa')]:
                    if quien in d.get(clave, {}):
                        self.mete('danmaku', momento, D + archivo, [clave, quien], 'danmaku', C.s('', f'{titulo}, con {nombre}', cuando, f'Jugando con {nombre}.', f'-practice -raymond-phase 9 -danmaku {nivel} -dm-player {quien}' if clave == 'dialogue' else ''),
                                  quien=d['boss'], hablan=['boss', 'player'], jefa=d['boss'], jugadora=quien, caja='danmaku')
            if 'doomLines' in d:
                self.mete('danmaku', momento, D + archivo, ['doomLines'], 'raymond', C.s('', 'Te ha alcanzado', 'Al perder el danmaku imposible, sobre negro.', 'Sin estrellas bastantes, o si hizo trampas: lleva al BAD ENDING 1.', '-practice -raymond-phase 9 -danmaku raymond1 -dm-doomed', caja='alma'), quien='raymond')
            campos = [([k], r) for k, r in C.DANMAKU_CAMPOS if d.get(k)]
            campos += [(['phases', i, 'name'], 'Nombre de su carta') for i, p in enumerate(d['phases']) if p.get('name')]
            if d.get('midboss'):
                campos += [(['midboss', 'name'], 'Nombre de la de mitad de camino')] + [(['midboss', 'phases', i, 'name'], 'Nombre de la carta de mitad de camino') for i, p in enumerate(d['midboss']['phases']) if p.get('name')]
            self.mete('danmaku', momento, D + archivo, ['rotulos'], 'campos', C.s('', 'Rótulos y nombres de las cartas', 'Lo que sale escrito durante el danmaku y en EXTRAS.'), quien='nadie', campos=campos)

    # -------------------------------------------------- almas
    def almas(self):
        donde = {}
        for mundo in sorted(f[:-5] for f in os.listdir(os.path.join(REPO, 'assets/shared/overworlds')) if re.fullmatch(r'world\w+\.json', f)):
            with open(os.path.join(REPO, 'assets/shared/overworlds', mundo + '.json'), encoding='utf-8') as f:
                for n in json.load(f)['nodes']:
                    if n.get('note'):
                        donde.setdefault(n['note'], f'{n["name"]} (W{mundo[5:].upper()})')
        codigos = self.json(CODES)['codes']
        orden = list(C.ALMAS)
        for i, c in sorted(enumerate(codigos), key=lambda x: orden.index(x[1]['soul']) if x[1].get('soul') in orden else 99):
            if not c.get('note') and not c.get('soul'):
                continue # codigos libres: solo encienden la tele, no hay texto que revisar
            if c.get('soul') not in orden or c['code'] not in donde:
                self.fallos.append(f'codes.json: el código {c["code"]} no es de ningún alma, o su nota no está en el mapa')
                continue
            alma, sitio = C.ALMAS[c['soul']], donde[c['code']]
            self.mete('almas', f'Alma de la {alma}', CODES, ['codes', i, 'text'], 'campos', C.s('', f'Su nota: {alma}', f'Al superar {sitio}, en un papel, con el código {c["code"]} al dorso. Se relee en KEY ITEMS. Cada línea es un renglón del papel.', '', f'-practice -overworld world2 -soulnote "{c["code"]}"'),
                      quien='alma', alma=c['soul'], caja='nota', campos=[(['codes', i, 'text'], 'La nota')])
            if c.get('says'):
                self.mete('almas', f'Alma de la {alma}', CODES, ['codes', i, 'says'], 'campos', C.s('', f'Lo que contesta: {alma}', f'Al volver al mapa después de ganar {sitio} en SOUL. Cada línea es un cuadro, con la voz lenta.', 'Con la carta JOKER puesta y 5 flechas negras falladas como mucho.'),
                          quien='alma', alma=c['soul'], caja='alma', campos=[(['codes', i, 'says'], 'Lo que dice')])

    # -------------------------------------------------- el mapa
    def mapa(self):
        nombres = {}
        for i, h in enumerate(self.json(HINTS)['hints']):
            duena = {'gaster': 'gaster', 'femme': 'femme', 'tetoling': 'tetoling', 'phanes': 'phanes'}[h['owner']]
            nombres.setdefault(duena, []).append(i)
            self.mete('mapa', f'Pistas de {C.DUENOS[duena]}', HINTS, ['hints', i, 'lines'], 'lineas',
                      C.s('', f'Pista: {self.nodo(h["world"], h["node"])}', f'En su tienda, en TALK, al elegir «{self.json(T + dict(gaster="gaster_w3", femme="gaster_w5", tetoling="gaster_w6", phanes="gaster_w8")[duena] + ".json")["words"]["hints"]}»: una pista gratis cada vez, y {"ese nivel queda marcado" if "item" in h else "el camino queda marcado"} en el mapa.',
                          f'Si ya se conoce {"W" + h["world"][5:].upper()} y ' + ('aún no se ha conseguido lo que da ese nivel: ' + h['item'] + '.' if 'item' in h else 'ese camino secreto sigue cerrado.'), caja=duena), quien=duena)
            if h.get('clear'):
                self.mete('mapa', f'Pistas de {C.DUENOS[duena]}', HINTS, ['hints', i, 'clear'], 'lineas',
                          C.s('', f'Pista explicada: {self.nodo(h["world"], h["node"])}', 'Al volver a preguntarle, si aún no se ha conseguido: la misma pista, explicada del todo.', 'Después de la adivinanza de arriba.', caja=duena), quien=duena)

    # -------------------------------------------------- lo demas
    def resto(self):
        roll = self.json(ROLL)
        self.faltan('staff_roll.json', [k for k in roll if k not in C.IGNORAR['staff_roll.json']], [c['clave'] for c in C.CREDITOS] + [k for k, _ in C.CREDITOS_SUELTOS])
        for c in C.CREDITOS:
            self.mete('resto', 'Créditos largos', ROLL, [c['clave']], 'texto', dict(c, caja='creditos'), quien='raymond' if c['clave'] in ('bad', 'each', 'good') else 'nadie', fija=c['clave'] in C.CREDITOS_FIJOS)
        self.mete('resto', 'Créditos largos', ROLL, ['sueltos'], 'campos', C.s('', 'Saludo y despedida', 'Antes y después de la carta, al final de los créditos largos.', '', '-practice -credits 1', caja='creditos'), quien='nadie',
                  campos=[([k], r) for k, r in C.CREDITOS_SUELTOS])
        self.mete('resto', 'Créditos cortos', R + 'credits.json', ['lines'], 'creditos', C.s('', 'Los créditos cortos', 'En CREDITS, en el menú principal. «ella» es lo que dice Raymond entre los nombres.', '', '-practice -credits short', caja='creditos'), quien='nadie',
                  aviso='Este archivo lo rehace una herramienta (build_raymond_credits.py). Si cambias algo aquí, deja también una nota para que no se pierda.')
        self.mete('resto', 'Avisos del móvil', 'assets/shared/data/rot_notices.json', ['notices'], 'lineas', C.s('', 'Los avisos de Rot for Clout (W4)', 'Caen sobre las flechas durante la canción, en este orden, y vuelven a empezar. Cada línea es «Quién | mensaje» (la raya | separa los dos). En el mensaje caben unos 45 caracteres.', '', '-practice -song rot-for-clout -at 24', caja='rotulo'), quien='nadie')
        objetos = self.json(T + 'items.json')['items']
        self.mete('resto', 'Objetos de las tiendas', T + 'items.json', ['items'], 'campos', C.s('', 'Lo que pone de cada objeto', 'En BUY, al pasar por cada cosa. En mayúsculas como habla Gaster; en las otras tiendas el juego lo escribe normal.', '', '-practice -raymond-phase 9 -gaster-shop gaster_w3 -shop-menu'), quien='nadie',
                  campos=[(['items', i, 'text'], o['name']) for i, o in enumerate(objetos)])

    # -------------------------------------------------- la guia de objetos de la tienda de Raymond
    def guia(self):
        textos, clases = self.json(R + 'item_guide_text.json'), self.json(R + 'item_guide.json')['items']
        nombres = {i: v[0] for g in ('items', 'keys') for i, v in self.json(DESC)[g].items()}
        sin = [i for i in textos['items'] if i not in {c['id'] for c in clases}]
        self.fallos += [f'item_guide_text.json: «{i}» no sale en la guía (python tools/offering_box/guia.py)' for i in sin]
        for clase, (titulo, cuando) in C.GUIA.items():
            ids = [c['id'] for c in clases if c['kind'] == clase and c['id'] in textos['items']]
            self.mete('raymond', 'Guía de objetos', R + 'item_guide_text.json', ['items'], 'campos', C.s('', titulo, cuando, C.GUIA_SI, caja='archivo'), quien='raymond', id=f'item_guide_text/{clase}',
                      campos=[c for i in ids for c in [(['items', i, 'does'], nombres.get(i, i) + ': qué hace')] + [(['items', i, 'tips', n], nombres.get(i, i) + f': consejo {n + 1}') for n in range(len(textos['items'][i]['tips']))]])
        self.faltan('item_guide_text.json', list(textos['words']), list(C.GUIA_ROTULOS))
        self.mete('raymond', 'Guía de objetos', R + 'item_guide_text.json', ['words'], 'campos', C.s('', 'Los rótulos de la guía', 'En Item guide. Lo que va entre llaves lo pone el juego.', '', caja='archivo'), quien='raymond', id='item_guide_text/words',
                  campos=[(['words', k], C.GUIA_ROTULOS.get(k, k)) for k in textos['words']])
        self.mete('raymond', 'Guía de objetos', R + 'item_guide_text.json', ['rules'], 'campos', C.s('', 'Lo que se lee antes de elegir uno', 'En Item guide, a la derecha, al abrirla.', '', caja='archivo'), quien='raymond', id='item_guide_text/rules',
                  campos=[(['rules', n], f'Regla {n + 1}') for n in range(len(textos['rules']))] + [([k], r) for k, r in C.GUIA_SUELTOS])

    # -------------------------------------------------- descriptions.json: cartas, objetos, key items, maldiciones y logros
    def descripciones(self):
        todo = self.json(DESC)
        self.faltan('descriptions.json', list(todo), list(dict.fromkeys(x[0] for x in C.DESCRIPCIONES)))
        puestos = {}
        for grupo, momento, titulo, cuando, si, juego, caja, cuales in C.DESCRIPCIONES:
            ids = [i for i in todo.get(grupo, {}) if (cuales is None or re.match(cuales, i)) and (grupo, i) not in puestos]
            if not ids:
                self.fallos.append(f'descriptions.json: «{titulo}» se queda sin nada')
                continue
            puestos.update(dict.fromkeys((grupo, i) for i in ids))
            self.mete('resto', momento, DESC, [grupo], 'campos', C.s('', titulo, cuando, si, juego, caja=caja), quien='nadie', id=f'descriptions/{grupo}/{ids[0]}',
                      campos=[([grupo, i, n], f'{todo[grupo][i][0]}: ' + ('qué hace' if n else 'nombre')) for i in ids for n in (0, 1)])
        self.fallos += [f'descriptions.json: «{g}/{i}» no sale en ninguna escena' for g, de in todo.items() for i in de if (g, i) not in puestos]

    # -------------------------------------------------- game_lines.json: tutoriales, eventos cortos, objetos, ofrendas...
    def lineas(self):
        todo = self.json(LINES)
        self.faltan('game_lines.json', list(todo), [x[0] for x in C.LINEAS])
        for clave, grupo, momento, titulo, quien, cuando, si, juego, como in C.LINEAS:
            if clave not in todo:
                continue
            ctx = C.s('', titulo, cuando, si, juego, caja='archivo' if como == 'carta' or clave == 'notice' else '')
            if como == 'quiz':
                rotulos = [(f'Dibujo {i // 3 + 1}, pregunta {i % 3 + 1}' if k == 0 else 'ABC'[k - 1]) for i in range(len(todo[clave])) for k in range(4)]
                self.mete(grupo, momento, LINES, [clave], 'campos', ctx, quien=quien, campos=[([clave, n // 4, n % 4], r) for n, r in enumerate(rotulos)])
            elif isinstance(como, list):
                if len(como) != len(todo[clave]):
                    self.fallos.append(f'game_lines.json: «{clave}» tiene {len(todo[clave])} líneas y {len(como)} rótulos')
                self.mete(grupo, momento, LINES, [clave], 'campos', ctx, quien=quien, campos=[([clave, i], r) for i, r in enumerate(como)])
            else:
                self.mete(grupo, momento, LINES, [clave], 'lineas', ctx, quien=quien, fija=como in (None, 'letras'), letras=como == 'letras')

    # -------------------------------------------------- lo que esta en el codigo: se ensena y ya
    def codigo(self):
        for grupo, momento, titulo, quien, cuando, si, archivo, que, juego in C.CODIGO:
            trozos = sacar_del_codigo('source/' + archivo, que)
            if not trozos or not all(t[1] for t in trozos):
                self.fallos.append(f'{archivo}: ya no encuentro sus textos ({que})')
            for nombre, textos in trozos:
                self.lista.append({'id': f'codigo/{os.path.basename(archivo)}/{nombre or que}', 'grupo': grupo, 'momento': momento, 'titulo': nombre or titulo, 'cuando': cuando, 'si': si, 'modo': 'seguidas', 'archivo': 'source/' + archivo,
                                   'ruta': [], 'formato': 'codigo', 'caja': '', 'ultima': '', 'juego': juego, 'quien': quien, 'fija': True, 'aviso': '', 'firma': firma(textos),
                                   'frases': [{'o': i, 'q': '', 'c': '', 't': t, 'v': v, 'a': '', 'linea': l} for i, (t, l, v) in enumerate(textos)]})
        for nombre, (quien, momento, partes) in C.PAGINAS.items():
            todos = P.trozos(leer(P.ARCHIVOS[nombre][0]))
            if [x[4] for x in todos] != [x[4] for x in P.trozos(leer(P.ARCHIVOS[nombre][1]))]:
                self.fallos.append(f'{nombre}: la de art/raymond y la del juego no dicen lo mismo (tools/build_raymond.py o build_task_killer.py)')
            self.faltan(nombre, dict.fromkeys(x[0] for x in todos), partes)
            for parte, (titulo, cuando) in partes.items():
                suyos = [i for i, x in enumerate(todos) if x[0] == parte]
                textos = [todos[i][4].strip() for i in suyos]
                self.lista.append({'id': f'pagina/{nombre}/{parte}', 'grupo': 'raymond' if quien == 'raymond' else 'resto', 'momento': momento, 'titulo': titulo, 'cuando': cuando + ' Trozos sueltos, por orden: cada uno se cambia en su sitio.', 'si': '', 'modo': 'seguidas',
                                   'archivo': P.ARCHIVOS[nombre][0], 'ruta': [], 'formato': 'lineas', 'caja': 'archivo', 'ultima': '', 'juego': '', 'quien': quien, 'fija': True, 'aviso': '', 'pagina': nombre, 'trozos': suyos,
                                   'firma': firma(textos), 'frases': a_frases('lineas', textos)})


def literales(t, i=0, hasta=None):
    """Los textos entre comillas de un trozo de Haxe, con su sitio; se salta los comentarios."""
    out = []
    while i < (len(t) if hasta is None else hasta):
        if t.startswith('//', i):
            i = t.find('\n', i) if '\n' in t[i:] else len(t)
        elif t.startswith('/*', i):
            i = t.find('*/', i) + 2
        elif t[i] in '\'"':
            fin, j, letras = t[i], i + 1, []
            while t[j] != fin:
                if t[j] == '\\':
                    letras.append({'n': '\n', 't': '\t'}.get(t[j + 1], t[j + 1]))
                    j += 2
                else:
                    letras.append(t[j])
                    j += 1
            out.append((''.join(letras), i, j + 1))
            i = j + 1
        else:
            i += 1
    return out


def cierre(t, i):
    """El corchete que cierra al que hay en `i`."""
    fondo, textos = 0, {a: b for _, a, b in literales(t, i)}
    while i < len(t):
        if i in textos:
            i = textos[i]
            continue
        fondo += {'[': 1, ']': -1}.get(t[i], 0)
        if fondo == 0:
            return i
        i += 1
    return len(t)


def sacar_del_codigo(ruta, que):
    """[(nombre, [(texto, linea, tono)])]. `que`: 'line' (line(speech, X)), 'for' (for (text in [X, Y])), 'say' (say(X, tono)), 'lista:<nombre>' (el primer [...] que le siga)
    o 'casos' (las hojas de los tutoriales)."""
    try:
        with open(os.path.join(REPO, ruta), encoding='utf-8') as f:
            t = f.read()
    except OSError:
        return []

    def fila(i):
        return t.count('\n', 0, i) + 1

    if que == 'casos':
        titulos = {}
        i = t.index('TITLES')
        for m in re.finditer(r"'([\w-]+)' => \['(.*?)', '(.*?)'\]", t[i:]):
            titulos[m[1]] = f'{m[2]} {m[3]}'.strip()
        casos = [(m[1], m.end()) for m in re.finditer(r"case '([\w-]+)':", t) if m[1] in titulos]
        out = []
        for n, (nombre, ini) in enumerate(casos):
            fin = casos[n + 1][1] if n + 1 < len(casos) else t.find('\n\t}', ini)
            textos = [(re.sub(r'\$\{.*?\}', '[tecla]', x), fila(a), '') for x, a, _ in literales(t, ini, fin) if ' ' in x and re.search('[a-z]', x) and '/' not in x]
            out.append((titulos[nombre], textos))
        return out
    if que.startswith('lista:'):
        i = t.find(que[6:])
        i = t.find('[', t.find('=', i)) if i >= 0 else -1
        return [('', [(x, fila(a), '') for x, a, _ in literales(t, i, cierre(t, i))])] if i >= 0 else []
    out = []
    for m in re.finditer({'line': r'\bline\(speech, ', 'for': r'for \(text in \[', 'say': r'\bsay\((?=[\'"])'}[que], t):
        if que == 'for':
            i = m.end() - 1
            out += [(x, fila(a), '') for x, a, _ in literales(t, i, cierre(t, i))]
        else:
            x, a, b = literales(t, m.end(), m.end() + 1)[0]
            tono = re.match(r", '(\w+)'\)", t[b:])
            out.append((x, fila(a), tono[1] if tono else ''))
    return [('', out)]


# ------------------------------------------------------------------------------------------------------ las caras
def medida(png):
    with open(png, 'rb') as f:
        return struct.unpack('>II', f.read(24)[16:24])


def anchos(ttf):
    """Lo que ocupa cada letra, en partes del tamaño. Para 8bit-jve: su tabla de letras señala una que no existe y el navegador rechaza la fuente entera."""
    with open(os.path.join(REPO, 'assets/fonts', ttf), 'rb') as f:
        b = f.read()
    n16 = lambda i: struct.unpack_from('>H', b, i)[0]
    n32 = lambda i: struct.unpack_from('>I', b, i)[0]
    tabla = {b[12 + 16 * i:16 + 16 * i]: n32(20 + 16 * i) for i in range(n16(4))}
    em, medidas, cmap = n16(tabla[b'head'] + 18), n16(tabla[b'hhea'] + 34), tabla[b'cmap']
    s = next(cmap + n32(cmap + 8 + 8 * i) for i in range(n16(cmap + 2)) if n16(cmap + n32(cmap + 8 + 8 * i)) == 4)
    x2, out = n16(s + 6), {}
    for i in range(0, x2, 2):
        fin, ini, delta, salto = n16(s + 14 + i), n16(s + 16 + x2 + i), n16(s + 16 + 2 * x2 + i), n16(s + 16 + 3 * x2 + i)
        for c in range(ini, min(fin, 0x24FF) + 1):
            g = c if not salto else n16(s + 16 + 3 * x2 + i + salto + 2 * (c - ini))
            g = (g + delta) & 0xFFFF if g or not salto else 0
            if g:
                out[chr(c)] = round(n16(tabla[b'hmtx'] + 4 * min(g, medidas - 1)) / em, 4)
    return out


def hoja(nombre):
    """Los dibujos de una hoja de Sparrow: nombre -> [x, y, ancho, alto, donde cae en su lienzo (x, y)]."""
    with open(os.path.join(REPO, 'assets/shared/images', nombre + '.xml'), encoding='utf-8-sig') as f:
        t = f.read()
    out = {}
    for m in re.finditer(r'<SubTexture ([^>]*)', t):
        a = dict(re.findall(r'(\w+)="([^"]*)"', m[1]))
        out[a['name']] = [int(float(a[k])) for k in ('x', 'y', 'width', 'height')] + [-int(float(a.get('frameX', 0))), -int(float(a.get('frameY', 0)))]
    return out


def primero(dibujos, prefijo):
    return next(v for k, v in dibujos.items() if re.fullmatch(re.escape(prefijo) + r'\d+', k))


def caras():
    """persona -> cara -> {capas: [[png, x, y, ancho, alto, dx, dy]], ver: [x, y, ancho, alto] del lienzo}."""
    base = os.path.join(REPO, 'assets/shared/images')
    out = {'raymond': {}, 'gaster': {}, 'femme': {}, 'phanes': {}, 'tetoling': {}, 'gf': {}}
    nueve = ['neutral', 'happy', 'angry', 'confident', 'confused', 'surprised', 'worried', 'determined', 'defeated']
    for c in nueve + ['smug', 'mocking', 'innocent', 'grin', 'fedup', 'puzzled', 'sinister', 'stare', 'crazed', 'gasp', 'shocked', 'furious', 'grab', 'fumo', 'shadow', 'shadow_eyes']:
        out['raymond'][c] = {'capas': [[f'raymond/{c}.png', 0, 0, 604, 604, 0, 0]], 'ver': [95, 0, 340, 340]}
    g = hoja('gaster_shop/gaster')
    for c in ['idle', 'talk', 'focus', 'surprised', 'goofy', 'scary']:
        out['gaster'][c] = {'capas': [['gaster_shop/gaster.png', *primero(g, c)]], 'ver': [75, 25, 250, 250]}
    p = hoja('shops/phanes/phanes')
    for c in ['default_talk', 'up_talk', 'left_talk', 'triste_talk', 'cool', 'excited', 'feelings', 'sad_wave', 'wave', 'worried']:
        d = primero(p, c)
        lado = min(d[2], d[3])
        out['phanes'][c] = {'capas': [['shops/phanes/phanes.png', *d]], 'ver': [d[4], d[5], lado, lado]}
    hojas = {n: hoja('shops/femme/' + n) for n in ('femme', 'more', 'won', 'loose', 'faces')}
    cuerpo = primero(hojas['femme'], 'standby')
    for c in ['idle', 'smile', 'sly', 'wicked', 'shut', 'sad', 'shock', 'tired', 'serious', 'dark', 'aside', 'dizzy', 'tears', 'scared', 'glad']:
        capas = [['shops/femme/femme.png', *cuerpo]] + ([] if c == 'idle' else [['shops/femme/faces.png', *primero(hojas['faces'], c)]])
        out['femme'][c] = {'capas': capas, 'ver': [470, 50, 340, 340]}
    out['femme']['purr'] = {'capas': [['shops/femme/more.png', *primero(hojas['more'], 'pleased')], ['shops/femme/faces.png', *primero(hojas['faces'], 'purr')]], 'ver': [470, 50, 340, 340]}
    for h, nombres in [('femme', ['suggest', 'yes', 'win', 'bow']), ('more', ['shuffle', 'pleased']), ('won', ['cheers', 'party', 'dance']), ('loose', ['sway', 'melted', 'close'])]:
        for c in nombres:
            d = primero(hojas[h], c)
            out['femme'][c] = {'capas': [[f'shops/femme/{h}.png', *d]], 'ver': [d[4], d[5], d[2], d[2]] if c in ('melted', 'close') else [430, 50, 400, 400], 'ganada': h in ('won', 'loose')}
    out['tetoling'][''] = {'capas': [['shops/tetoling/tetos/0_0.png', 0, 0, *medida(f'{base}/shops/tetoling/tetos/0_0.png'), 0, 0]], 'ver': None}
    d = hoja('dialogue/GF_Dialogue')['GF0000']
    out['gf'][''] = {'capas': [['dialogue/GF_Dialogue.png', *d]], 'ver': [0, 0, 293, 293]}
    retratos = f'{base}/danmaku/portraits'
    for quien in os.listdir(retratos):
        if not os.path.isdir(f'{retratos}/{quien}') or '_' in quien:
            continue
        suyas = {f[:-4] for f in os.listdir(f'{retratos}/{quien}') if f.endswith('.png')}
        out['dm_' + quien] = {}
        for c in [c for c in nueve if c in suyas] + sorted(suyas - set(nueve)):
            w, h = medida(f'{retratos}/{quien}/{c}.png')
            lado = round(min(w, h) * 0.72)
            out['dm_' + quien][c] = {'capas': [[f'danmaku/portraits/{quien}/{c}.png', 0, 0, w, h, 0, 0]], 'ver': [round((w - lado) / 2), 0, lado, lado]}
    for persona in out.values():
        for c in persona.values():
            if c['ver'] is None:
                _, _, _, w, h, _, _ = c['capas'][0]
                c['ver'] = [0, 0, w, w]
    return out


# ------------------------------------------------------------------------------------------------------ guardar
class Error(Exception):
    pass


def revision():
    try:
        with open(os.path.join(RAIZ, REVISION), encoding='utf-8') as f:
            return json.load(f)
    except FileNotFoundError:
        return {'_': 'Lo que el autor ha revisado en dialogos.bat (tools/dialogos.py). Por escena: revisada, nota (para Claude), quitar (quiere que desaparezca entera) y antes (como estaba la primera vez que la cambio).', 'escenas': {}}


def a_disco(ruta, texto):
    """Entero o nada: se escribe al lado y se cambia por el de antes."""
    entera = os.path.join(RAIZ, ruta)
    os.makedirs(os.path.dirname(entera), exist_ok=True)
    for intento in range(6):
        try:
            with open(entera + '.nuevo', 'w', encoding='utf-8', newline='') as f:
                f.write(texto)
            os.replace(entera + '.nuevo', entera)
            return
        except OSError:
            if intento == 5:
                raise
            time.sleep(0.2)  # el antivirus o el juego lo tienen cogido un momento


def guardar_revision(datos):
    datos['escenas'] = {k: v for k, v in sorted(datos['escenas'].items()) if v.get('revisada') or v.get('nota') or v.get('quitar') or 'antes' in v}
    a_disco(REVISION, json.dumps(datos, ensure_ascii=False, indent='\t') + '\n')


def ficha(datos, e):
    f = datos['escenas'].setdefault(e['id'], {})
    f.update({'titulo': e['titulo'], 'archivo': e['archivo'], 'ruta': e['ruta']})
    return f


def copia(ruta):
    """Una copia de como estaba, una carpeta por guardado; esa carpeta no va al repositorio."""
    casa = os.path.join(RAIZ, 'partidas', 'copias_dialogos')
    os.makedirs(casa, exist_ok=True)
    if not os.path.exists(os.path.join(casa, '.gitignore')):
        with open(os.path.join(casa, '.gitignore'), 'w', encoding='utf-8') as f:
            f.write('*\n')
    destino = os.path.join(casa, time.strftime('%Y-%m-%d_%H-%M-%S'), ruta)
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    if not os.path.exists(destino):
        shutil.copy2(os.path.join(RAIZ, ruta), destino)


def a_las_builds(ruta):
    """El mismo archivo en las builds que haya: el juego lo lee de alli, y asi se ve sin compilar."""
    dentro = re.sub(r'^assets/(base_game/)?', 'assets/', ruta)
    hechas = []
    for build in ('debug', 'release'):
        destino = os.path.join(RAIZ, 'export', build, 'windows', 'bin', dentro)
        if os.path.exists(destino):
            shutil.copyfile(os.path.join(RAIZ, ruta), destino)
            hechas.append(build)
    return hechas


def revisar_frase(e, f, caras_):
    if not isinstance(f, dict) or not isinstance(f.get('t', ''), str):
        raise Error('Frase mal formada.')
    limpia = {'o': f.get('o') if isinstance(f.get('o'), int) else None, 'q': str(f.get('q') or ''), 'c': str(f.get('c') or ''), 't': f.get('t', '').replace('\r', ''), 'v': str(f.get('v') or ''), 'a': str(f.get('a') or '')}
    if f.get('x'):
        limpia['x'] = True
        return limpia
    if len(limpia['t']) > 4000 or re.search('[\x00-\x08\x0b-\x1f]', limpia['t']):
        raise Error(f'«{e["titulo"]}»: hay un texto demasiado largo o con caracteres raros.')
    if e['formato'] in ('raymond', 'charla', 'danmaku') or e['formato'] == 'texto' and e['caja'] == 'archivo':
        limpia['t'] = limpia['t'].replace('\n', ' ')
    if e['id'].startswith('game_lines/tutorial_'):  # la letra de Mario de los tutoriales solo sabe dibujar esto
        limpia['t'] = limpia['t'].replace("'", '’')
        raro = re.search('[^A-Za-z0-9 !#()\\-.?’{}\n]', limpia['t'])
        if raro:
            raise Error(f'«{e["titulo"]}»: la letra de los tutoriales no tiene el signo {raro[0]} (ni comas ni dos puntos).')
    if 'pagina' in e:
        limpia['t'] = limpia['t'].replace('\n', ' ')
    vacio_vale = e['caja'] in ('archivo', 'creditos') or 'campos' in e  # en las cartas y en los creditos, una linea vacia es un hueco
    if not limpia['t'].strip() and not vacio_vale:
        raise Error(f'«{e["titulo"]}»: hay una frase vacía. Escríbela o bórrala.')
    if limpia['v'] not in ('', 'laugh', 'creepy'):
        raise Error(f'Tono desconocido: {limpia["v"]}')
    if 'vinetas' in e:  # en los finales, la accion es el dibujo: `art:nombre`, o `art:una,otra` si alguna pasa antes sin texto
        if not limpia['a'].startswith('art:') or any(v not in e['vinetas'] for v in limpia['a'][4:].split(',')):
            raise Error(f'«{e["titulo"]}»: cada frase tiene que llevar una de las imágenes de los finales.')
    elif limpia['a'] and limpia['a'] not in C.ACCIONES:
        raise Error(f'Acción desconocida: {limpia["a"]}')
    if 'hablan' in e and limpia['q'] not in e['hablan']:
        raise Error(f'«{e["titulo"]}»: ahí no habla {limpia["q"]}.')
    quien = limpia['q'] if e['formato'] == 'charla' else 'dm_' + (e['jefa'] if limpia['q'] == 'boss' else e['jugadora']) if e['formato'] == 'danmaku' else e['quien']
    if limpia['c'] and limpia['c'] not in caras_.get(quien, {}):
        raise Error(f'«{e["titulo"]}»: no existe la cara {limpia["c"]}.')
    return limpia


def guardar(cambios):
    """[{id, firma, frases}]: todo o nada. Devuelve los ids guardados y las builds en las que se ha puesto."""
    todas, caras_, datos = Escenas(), CARAS, revision()
    textos, antes = {}, {}
    for cambio in cambios:
        e = todas.por_id.get(cambio.get('id'))
        if e is None or e['formato'] == 'codigo':
            raise Error('Esa escena ya no existe. Recarga la página.')
        if e['firma'] != cambio.get('firma'):
            raise Error(f'«{e["titulo"]}» ha cambiado fuera de esta página. Recárgala para verla como está ahora (copia antes lo que hayas escrito).')
        vieja = datos['escenas'].get(e['id'], {}).get('antes') if cambio.get('restaurar') is True else None
        if vieja is not None and 'campos' not in e and 'pagina' not in e:  # tal cual estaba, con lo que la pagina no ensena
            t = textos.setdefault(e['archivo'], leer(e['archivo']))
            antes[e['id']] = (e, sacar(json.loads(t), e['ruta']))
            textos[e['archivo']] = poner(t, e['ruta'], vieja)
            continue
        if vieja is not None:
            cambio = {'frases': [{'t': x} for x in vieja]}
        frases = [revisar_frase(e, f, caras_) for f in cambio.get('frases') or []]
        if not frases:
            raise Error(f'«{e["titulo"]}» se queda sin frases. Para que desaparezca, marca «Pedir a Claude que quite la escena entera»: el juego la espera y hay que quitarla en el código.')
        archivo = e['archivo']
        t = textos.setdefault(archivo, leer(archivo))
        if 'pagina' in e:  # el mismo cambio en la de art/ y en la del juego
            if len(frases) != len(e['trozos']):
                raise Error(f'«{e["titulo"]}» lleva siempre {len(e["trozos"])} trozos.')
            cambia = {i: f['t'] for i, f, v in zip(e['trozos'], frases, e['frases']) if f['t'].strip() != v['t']}
            if any(not x.strip() for x in cambia.values()):
                raise Error(f'«{e["titulo"]}»: hay un trozo vacío.')
            for uno in P.ARCHIVOS[e['pagina']]:
                try:
                    textos[uno] = P.cambiar(textos.setdefault(uno, leer(uno)), cambia)
                except ValueError as x:
                    raise Error(f'«{e["titulo"]}»: {x}')
            antes[e['id']] = (e, [f['t'] for f in e['frases']])
            continue
        if 'campos' in e:
            if len(frases) != len(e['campos']):
                raise Error('Faltan campos.')
            valor = [f['t'] for f in e['frases']]
            for f, (ruta, rotulo, opcional) in zip(frases, e['campos']):
                nuevo, padre = f['t'], sacar(json.loads(t), ruta[:-1])
                if opcional and (not nuevo.strip() or ruta[-1] not in padre):
                    padre = {k: v for k, v in padre.items() if k != ruta[-1]}
                    if nuevo.strip():
                        padre[ruta[-1]] = nuevo
                    if padre != sacar(json.loads(t), ruta[:-1]):
                        t = poner(t, ruta[:-1], padre)
                elif not nuevo.strip():
                    raise Error(f'«{e["titulo"]}»: «{rotulo}» no puede quedar vacío.')
                elif padre[ruta[-1]] != nuevo:
                    t = poner(t, ruta, nuevo)
        else:
            valor = sacar(json.loads(leer(archivo)), e['ruta'])
            if e['fija'] and len(frases) != len(e['frases']):
                raise Error(f'«{e["titulo"]}» lleva siempre {len(e["frases"])} líneas.')
            nuevo = a_valor(e, frases, valor)
            if e.get('letras') and any(a[:1] != b[:1] for a, b in zip(valor, nuevo)):
                raise Error(f'«{e["titulo"]}»: la primera letra de cada frase no puede cambiar, con ella se lee el mensaje.')
            if nuevo != valor:
                t = poner(t, e['ruta'], nuevo)
        json.loads(t)
        textos[archivo], antes[e['id']] = t, (e, valor)
    builds = set()
    for archivo, t in textos.items():
        if t == leer(archivo):
            continue
        copia(archivo)
        a_disco(archivo, t)
        builds.update(a_las_builds(archivo))
    ahora = Escenas()
    for i, (e, valor) in antes.items():
        f, nueva = ficha(datos, e), ahora.por_id[i]
        f.setdefault('antes', valor)
        actual = [x['t'] for x in nueva['frases']] if 'campos' in nueva or 'pagina' in nueva else sacar(ahora.json(e['archivo']), e['ruta'])
        if f['antes'] == actual:
            del f['antes']
        f['cambiada'] = time.strftime('%Y-%m-%d %H:%M')
        if f.get('revisada'):
            f['firma'] = nueva['firma']
    guardar_revision(datos)
    return {'escenas': [publica(ahora.por_id[i], datos) for i in antes], 'builds': sorted(builds)}


def marcar(p):
    e = Escenas().por_id.get(p.get('id'))
    if e is None:
        raise Error('Esa escena ya no existe. Recarga la página.')
    datos = revision()
    f = ficha(datos, e)
    if 'revisada' in p:
        f['revisada'] = p['revisada'] is True
        f['firma'] = e['firma']
        f['fecha'] = time.strftime('%Y-%m-%d %H:%M')
        if not f['revisada']:
            for k in ('firma', 'fecha', 'revisada'):
                f.pop(k)
    if 'nota' in p:
        f['nota'] = str(p['nota'])[:8000]
        if not f['nota'].strip():
            del f['nota']
    if 'quitar' in p:
        f['quitar'] = p['quitar'] is True
        if not f['quitar']:
            del f['quitar']
    guardar_revision(datos)
    return {'escenas': [publica(e, datos)]}


def publica(e, datos):
    """Lo que ve la pagina de una escena."""
    f = datos['escenas'].get(e['id'], {})
    fuera = {k: v for k, v in e.items() if k not in ('campos', 'juego')}
    fuera.update({'jugable': bool(e['juego']), 'revisada': bool(f.get('revisada')), 'pasada': bool(f.get('revisada')) and f.get('firma') != e['firma'], 'nota': f.get('nota', ''), 'quitar': bool(f.get('quitar')),
                  'antes': None if 'antes' not in f else a_frases(e['formato'], f['antes']) if 'campos' not in e else [dict(x, t=t) for x, t in zip(e['frases'], f['antes'])]})
    return fuera


JUEGO = None


def jugar(p):
    global JUEGO
    e = Escenas().por_id.get(p.get('id'))
    if e is None or not e['juego']:
        raise Error('Esa escena no se puede abrir sola.')
    args = [a.strip('"') for a in re.findall(r'"[^"]*"|\S+', e['juego'])] + (['-mute'] if MUDO else [])
    exe = os.path.join(REPO, EXE)
    if RAIZ != REPO:
        return {'orden': args}
    if not os.path.exists(exe):
        raise Error('No está la compilación de debug: compilala antes con herramientas.bat.')
    if JUEGO is not None and JUEGO.poll() is None:
        raise Error('Ya hay un juego abierto desde aquí. Ciérralo antes.')
    JUEGO = subprocess.Popen([exe] + args, cwd=os.path.dirname(exe), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return {'orden': args}


# ------------------------------------------------------------------------------------------------------ el servidor
LLAVE = secrets.token_urlsafe(24)
CARAS, PUERTO, MUDO = {}, 8765, False


class Servidor(BaseHTTPRequestHandler):
    server_version = 'dialogos'
    protocol_version = 'HTTP/1.1'

    def log_message(self, *_):
        pass

    def manda(self, codigo, cuerpo, tipo='application/json; charset=utf-8', guarda=False):
        if not isinstance(cuerpo, bytes):
            cuerpo = json.dumps(cuerpo, ensure_ascii=False).encode('utf-8')
        self.send_response(codigo)
        self.send_header('Content-Type', tipo)
        self.send_header('Content-Length', str(len(cuerpo)))
        self.send_header('Cache-Control', 'private, max-age=3600' if guarda else 'no-store')
        self.send_header('X-Content-Type-Options', 'nosniff')
        self.send_header('Referrer-Policy', 'no-referrer')
        self.send_header('Cross-Origin-Resource-Policy', 'same-origin')
        if tipo.startswith('text/html'):
            self.send_header('Content-Security-Policy', "default-src 'none'; img-src 'self' data:; font-src 'self'; connect-src 'self'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'")
        self.end_headers()
        self.wfile.write(cuerpo)

    def de_casa(self):
        """Solo esta pagina, abierta en este ordenador."""
        sitios = {f'127.0.0.1:{PUERTO}', f'localhost:{PUERTO}'}
        origen = self.headers.get('Origin')
        return self.headers.get('Host') in sitios and (origen is None or origen in {'http://' + s for s in sitios})

    def do_GET(self):
        if not self.de_casa():
            return self.manda(403, {'error': 'No.'})
        ruta = unquote(urlsplit(self.path).path)
        try:
            if ruta == '/':
                with open(os.path.join(AQUI, 'dialogos', 'index.html'), encoding='utf-8') as f:
                    return self.manda(200, f.read().replace('{{LLAVE}}', LLAVE).encode('utf-8'), 'text/html; charset=utf-8')
            if ruta == '/quien':
                return self.manda(200, {'soy': 'dialogos', 'raiz': os.path.basename(RAIZ)})
            if ruta == '/datos':
                with CERROJO:
                    todas, datos = Escenas(), revision()
                return self.manda(200, {'escenas': [publica(e, datos) for e in todas.lista], 'fallos': todas.fallos, 'caras': CARAS, 'anchos': {'8bit-jve': anchos('8bit-jve.ttf')}, 'acciones': C.ACCIONES, 'huecos': C.HUECOS, 'prueba': RAIZ != REPO})
            m = re.fullmatch(r'/(img|fuente)/([\w./-]+)', ruta)
            if m and '..' not in m[2]:
                archivo = os.path.join(REPO, 'assets/fonts' if m[1] == 'fuente' else 'assets/shared/images', m[2])
                if (m[2] in FUENTES if m[1] == 'fuente' else m[2].endswith('.png')) and os.path.isfile(archivo):
                    with open(archivo, 'rb') as f:
                        return self.manda(200, f.read(), 'image/png' if m[1] == 'img' else 'font/' + m[2][-3:], True)
            self.manda(404, {'error': 'No existe.'})
        except ConnectionError:
            pass
        except Exception as e:  # un JSON a medias no puede dejar la pagina muda
            self.manda(500, {'error': f'{type(e).__name__}: {e}'})

    def do_POST(self):
        largo = int(self.headers.get('Content-Length') or 0)
        if not self.de_casa() or not secrets.compare_digest(self.headers.get('X-Dialogos') or '', LLAVE) or largo > 8_000_000:
            self.close_connection = True
            return self.manda(403, {'error': 'No.'})
        try:
            p = json.loads(self.rfile.read(largo))
            hacer = {'/guardar': lambda: guardar(p['cambios']), '/revision': lambda: marcar(p), '/jugar': lambda: jugar(p)}.get(self.path)
            if hacer is None:
                return self.manda(404, {'error': 'No existe.'})
            with CERROJO:
                self.manda(200, hacer())
        except Error as e:
            self.manda(409, {'error': str(e)})
        except ConnectionError:
            pass
        except Exception as e:
            self.manda(500, {'error': f'{type(e).__name__}: {e}'})


# ------------------------------------------------------------------------------------------------------ comprobar y arrancar
def comprobar():
    todas = Escenas()
    fallos = list(todas.fallos)
    bat = open(os.path.join(REPO, 'tools', 'bat', 'raymond-escenas.bat'), encoding='utf-8').read()
    guia = open(os.path.join(REPO, 'docs/guides/testing.md'), encoding='utf-8').read() + open(os.path.join(REPO, 'docs/specs/shops.md'), encoding='utf-8').read() + open(os.path.join(REPO, 'docs/specs/map-events.md'), encoding='utf-8').read() + bat
    huecos, acciones = set(), set()
    for e in todas.lista:
        if not e['cuando'].strip() or not e['titulo'].strip():
            fallos.append(e['id'] + ': sin título o sin «cuándo sale»')
        if e['juego'] and not re.match(r'-(practice|raymond)\b', e['juego']):
            fallos.append(f'{e["id"]}: «Ver en el juego» abriría su partida (falta -practice)')
        for arg in re.findall(r'(?:^|\s)(-[a-z][\w-]*)', e['juego']):
            if arg not in guia:
                fallos.append(f'{e["id"]}: el argumento {arg} no está en la guía de pruebas')
        for f in e['frases']:
            huecos.update(re.findall(r'\{([A-Z]+)\}', f['t']))
            if f['a']:
                acciones.add(f['a'])
            quien = e['quien'] if e['formato'] != 'charla' else f['q']
            if e['formato'] == 'danmaku':
                quien = 'dm_' + (e['jefa'] if f['q'] == 'boss' else e['jugadora'])
            if f['c'] and f['c'] not in CARAS.get(quien, {}):
                fallos.append(f'{e["id"]}: no encuentro el dibujo de {quien} «{f["c"]}»')
        if e['formato'] == 'codigo':
            continue
        # guardar sin cambios no puede cambiar ni una letra
        t = leer(e['archivo'])
        if 'pagina' in e:
            igual = P.cambiar(t, {i: f['t'] for i, f in zip(e['trozos'], e['frases'])})
            if [x[4] for x in P.trozos(igual)] != [x[4] for x in P.trozos(t)]:
                fallos.append(e['id'] + ': guardar sin cambios cambiaría la página')
            continue
        if 'campos' in e:
            for ruta, _, opcional in e['campos']:
                try:
                    igual = poner(t, ruta, sacar(json.loads(t), ruta)) == t
                except KeyError:
                    igual = opcional
                if not igual:
                    fallos.append(f'{e["id"]}: guardar sin cambios cambiaria {ruta}')
        else:
            valor = sacar(json.loads(t), e['ruta'])
            if a_valor(e, a_frases(e['formato'], valor), valor) != valor:
                fallos.append(e['id'] + ': al leerla y volver a escribirla sale otra cosa')
            if poner(t, e['ruta'], valor) != t:
                fallos.append(e['id'] + ': su formato no es el del archivo')
    fallos += ['acción sin explicar: ' + a for a in sorted(acciones - set(C.ACCIONES)) if not a.startswith('art:')]
    editables = [e for e in todas.lista if e['formato'] != 'codigo']
    print(f'{len(editables)} escenas y {sum(len(e["frases"]) for e in editables)} frases que se pueden cambiar; {len(todas.lista) - len(editables)} escenas y {sum(len(e["frases"]) for e in todas.lista if e["formato"] == "codigo")} frases, solo lectura.')
    # las que el autor dio por revisadas: ninguna puede cambiar por otro lado sin que se note
    fichas = revision()['escenas']
    for i, f in fichas.items():
        if i not in todas.por_id and f.get('quitar'): continue # la quito el, y ya no esta (29/12/2026)
        if i not in todas.por_id:
            fallos.append(f'{i}: tiene notas o revisión suya y la escena ya no existe')
        elif f.get('revisada') and f.get('firma') != todas.por_id[i]['firma']:
            print(f'AVISO {i}: la dio por revisada el {f.get("fecha")} y ha cambiado fuera de la página')
    for f in fallos:
        print('FALLO', f)
    print('Todo bien.' if not fallos else f'{len(fallos)} fallos.')
    return 1 if fallos else 0


def main():
    global RAIZ, CARAS, PUERTO, MUDO
    for salida in (sys.stdout, sys.stderr):
        salida.reconfigure(encoding='utf-8', errors='replace')
    a = argparse.ArgumentParser(description='Los dialogos de todos los personajes, en una pagina.')
    a.add_argument('--raiz', default=REPO)
    a.add_argument('--puerto', type=int, default=8765)
    a.add_argument('--sin-navegador', action='store_true')
    a.add_argument('--mudo', action='store_true', help='abre el juego con -mute')
    a.add_argument('--comprobar', action='store_true')
    o = a.parse_args()
    RAIZ, PUERTO, MUDO = os.path.abspath(o.raiz), o.puerto, o.mudo
    CARAS = caras()
    if o.comprobar:
        return comprobar()
    for PUERTO in range(o.puerto, o.puerto + 10):
        try:
            with urllib.request.urlopen(f'http://127.0.0.1:{PUERTO}/quien', timeout=0.6) as r:
                otro = json.load(r)
            if otro.get('soy') == 'dialogos' and otro.get('raiz') == os.path.basename(RAIZ):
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
    print(f'\n  Los diálogos: http://127.0.0.1:{PUERTO}/\n\n  Deja esta ventana abierta mientras los revisas. Para acabar, ciérrala.\n')
    if not o.sin_navegador:
        webbrowser.open(f'http://127.0.0.1:{PUERTO}/')
    try:
        servidor.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == '__main__':
    sys.exit(main())
