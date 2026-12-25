"""Comprueba la pagina de los ocho candados (art/raymond/arg.html) y la copia a assets/shared/data/raymond/arg.html.

Uso: python -B tools/build_task_killer.py
La pagina no puede pedir nada a la red ni tener formularios o campos de texto (docs/specs/task-killer.md).
"""
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(REPO, 'art', 'raymond', 'arg.html')
TARGET = os.path.join(REPO, 'assets', 'shared', 'data', 'raymond', 'arg.html')


def main():
    with open(SOURCE, encoding='utf-8') as f:
        html = f.read()
    wrong = []
    if "default-src 'none'" not in html:
        wrong.append("falta default-src 'none' en la CSP")
    for pattern, what in [(r'https?://', 'una direccion de la red'), (r'<form\b', 'un formulario'), (r'<textarea\b', 'un campo de texto'),
                          (r'contenteditable', 'un campo editable'), (r'<input(?![^>]*type="range")', 'un campo que no es un deslizador'),
                          (r'\b(fetch|XMLHttpRequest|WebSocket|sendBeacon|localStorage|cookie)\b', 'una llamada o un guardado')]:
        if re.search(pattern, html):
            wrong.append('hay ' + what)
    for hole in ('{{SEED}}', '{{WORDS}}', '{{WARDEN}}', '{{LAST}}'):
        if hole not in html:
            wrong.append('falta el hueco ' + hole)
    if wrong:
        sys.exit('arg.html: ' + '; '.join(wrong))
    with open(TARGET, 'w', encoding='utf-8', newline='\n') as f:
        f.write(html)
    print('escrito', TARGET, len(html), 'caracteres')


if __name__ == '__main__':
    main()
