"""Los textos de las dos paginas de Raymond (shop.html y arg.html), para verlos y cambiarlos en dialogos.bat.

De cada pagina salen sus trozos de texto, por orden: los que van entre etiquetas y las frases que su programa escribe despues. Solo se cambia el texto: ni
etiquetas, ni codigo, ni huecos, ni los avisos de seguridad (FIJOS), que se quedan como estan.
"""
import html
import re

# por pagina: el archivo de siempre (sin los dibujos) y el que lee el juego
ARCHIVOS = {'shop.html': ('art/raymond/shop.html', 'assets/shared/data/raymond/shop.html'), 'arg.html': ('art/raymond/arg.html', 'assets/shared/data/raymond/arg.html')}

# avisos y piezas que no se tocan desde aqui
FIJOS = ('This shop is part of a video game', 'This page is part of a video game', 'Offering rejected.', 'A B C D E F G', 'THE FIRST SEAL IS', 'NOTHING ELSE GOES')
# cadenas del programa que no son frases
NO_SON = re.compile(r"^(use strict|\d+px | Hz|rgba?\(|fmt |data |typing |code |page |open |held |http|flame|ring |sheet |[a-z#.\[\] -]*$)|[<>{}=]|\.html$")
FRASE_SUELTA = {'...', 'Fine.'}
LISTAS = ('STAFF', 'STEPS', 'LAUGHS', 'FLED', 'OPENED', 'ALONE', 'PAGES')


def _js(t, ini, fin):
    """Las cadenas entre comillas simples del programa que son frases: las de sus listas y cualquier otra con espacios."""
    dentro = {}
    for m in re.finditer(r'\bvar (%s) = ' % '|'.join(LISTAS), t[ini:fin]):
        a = ini + m.end()
        dentro[(a, t.index(';\n', a))] = m[1]
    for m in re.finditer(r"//[^\n]*|/(?:[^/\\\n*]|\\.)+/[gi]*(?=[.,)])|'((?:[^'\\\n]|\\.)*)'", t[ini:fin]):
        if m[1] is None:
            continue
        a, b = ini + m.start(1), ini + m.end(1)
        texto = re.sub(r"\\(.)", r'\1', m[1])
        lista = next((n for (x, y), n in dentro.items() if x <= a < y), None)
        if '\\' in m[1].replace("\\'", '') or not re.search('[A-Za-z]{2}', texto) and texto not in FRASE_SUELTA:
            continue
        if lista == 'ALONE' or lista in ('STAFF', 'PAGES') and re.match('[A-Z]', texto) or ' ' in texto and not NO_SON.search(texto) or texto in FRASE_SUELTA:
            yield a, b, texto


def trozos(t):
    """[(donde, inicio, fin, 'html' o 'js', texto)], por orden."""
    cuerpo, guion = t.index('<body'), t.index('<script>', t.index('<body'))
    seccion, out = 'marco', []
    for m in re.finditer(r'<(/?)(\w+)([^>]*)>([^<]*)', t[cuerpo:guion]):
        if m[2] == 'section':
            seccion = 'marco' if m[1] else re.search(r'id="p-(\w+)"', m[3])[1]
        crudo = m[4]
        limpio = crudo.strip()
        if '{{' in limpio or not re.search('[A-Za-z]{2}', html.unescape(limpio)):
            continue
        a = cuerpo + m.start(4) + crudo.index(limpio)
        out.append((seccion, a, a + len(limpio), 'html', re.sub(r'\s+', ' ', html.unescape(limpio))))
    for a, b, texto in _js(t, guion, len(t)):
        out.append(('programa', a, b, 'js', texto))
    return [x for x in out if not any(f in x[4] for f in FIJOS) and not re.fullmatch('[IVX]+', x[4])]


def cambiar(t, nuevos):
    """El mismo archivo con esos textos: {numero de trozo: texto}."""
    todos = trozos(t)
    for i in sorted(nuevos, reverse=True):
        _, a, b, clase, viejo = todos[i]
        # los espacios de los extremos (lo une a un numero o a otra frase) se conservan solos
        texto = viejo[:len(viejo) - len(viejo.lstrip())] + nuevos[i].strip() + viejo[len(viejo.rstrip()):]
        if re.search('[<>]|\\{\\{', texto) or '\n' in texto:
            raise ValueError('En esta página no se pueden escribir los signos < y >, dobles llaves ni saltos de línea.')
        t = t[:a] + (html.escape(texto, quote=False) if clase == 'html' else texto.replace('\\', '\\\\').replace("'", "\\'")) + t[b:]
    return t
