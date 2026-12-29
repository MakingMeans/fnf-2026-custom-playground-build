"""La guia de objetos de la tienda de Raymond (el usuario, 29/12/2026; docs/specs/offering-box.md): lo que la pagina no puede sacar sola.

    python tools/offering_box/guia.py             escribe assets/shared/data/raymond/item_guide.json
    python tools/offering_box/guia.py --comprobar solo mira que este al dia y que los textos digan los numeros de Items.hx

De donde sale cada cosa:
  - Que objetos hay, su orden y si son unicos: `TABLE` y `KEY_IDS` de source/backend/Items.hx. Un objeto nuevo entra solo; si le falta el texto, avisa.
  - Su dibujo: el atlas del juego (assets/shared/images/items). Que nivel lo da: los mundos (assets/shared/overworlds).
  - Precios, tiendas, nombre y descripcion no estan aqui: el juego los lee en el momento (backend/ItemGuide), y asi no se pueden separar.
  - Lo escrito a mano (que hace con numeros y como usarlo): assets/shared/data/raymond/item_guide_text.json, que se cambia en dialogos.bat.
Hay que ejecutarlo al anadir un objeto, cambiarle el dibujo o moverlo de nivel.
"""
import base64
import glob
import io
import json
import os
import re
import sys

from PIL import Image

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
DATOS = os.path.join(RAIZ, 'assets', 'shared', 'data')
SALIDA = os.path.join(DATOS, 'raymond', 'item_guide.json')
TEXTOS = os.path.join(DATOS, 'raymond', 'item_guide_text.json')
# los de la historia de Raymond: ella no sabe que se tienen (el glitcheado se compra a escondidas de ella), asi que en su tienda ni salen
SECRETOS = {'shutdown_note', 'glitched_item', 'task_killer'}
# se compran y no van a la bolsa
APARTE = ['star_shard']


def leer(*ruta):
    with open(os.path.join(RAIZ, *ruta), encoding='utf-8') as f:
        return f.read()


def objetos():
    """[(id, clase)] y las constantes de Items.hx: common, unique, extra (no va a la bolsa) o key."""
    t = leer('source', 'backend', 'Items.hx')
    nombres = dict(re.findall(r'static inline final (\w+):String = \'([^\']+)\'', t))
    numeros = {k: float(v) for k, v in re.findall(r'static inline final (\w+):(?:Float|Int) = ([\d.]+);', t)}
    tabla = t[t.index('static final TABLE'):]
    tabla = tabla[:tabla.index('];')]
    lista = [(nombres[c], 'unique' if 'unique: true' in resto else 'common') for c, resto in re.findall(r'\{id: (\w+)([^}]*)\}', tabla)]
    llaves = t[t.index('static final KEY_IDS'):]
    llaves = llaves[llaves.index('[') + 1:llaves.index('];')]
    claves = [a or nombres[b] for a, b in re.findall(r"'(\w+)'|\b([A-Z_]+)\b", llaves)]
    return lista + [(i, 'extra') for i in APARTE] + [(i, 'key') for i in claves if i not in SECRETOS], numeros


def dibujos():
    hoja = Image.open(os.path.join(RAIZ, 'assets/shared/images/items/items.png')).convert('RGBA')
    fuera = {}
    for m in re.finditer(r'<SubTexture ([^>]*)>', leer('assets/shared/images/items/items.xml')):
        a = dict(re.findall(r'(\w+)="([^"]*)"', m[1]))
        if not a['name'].endswith('0000'):
            continue
        x, y, w, h = (int(a[k]) for k in ('x', 'y', 'width', 'height'))
        memoria = io.BytesIO()
        hoja.crop((x, y, x + w, y + h)).save(memoria, 'PNG', optimize=True)
        fuera[a['name'][:-4]] = 'data:image/png;base64,' + base64.b64encode(memoria.getvalue()).decode()
    return fuera


def niveles():
    """Que nodo da cada uno con todas sus estrellas: {id: [[mundo, nodo, nombre]]}."""
    fuera = {}
    for ruta in sorted(glob.glob(os.path.join(RAIZ, 'assets/shared/overworlds/*.json'))):
        mundo = os.path.basename(ruta)[:-5]
        if mundo.startswith('zz_') or mundo.startswith('test'):
            continue
        with open(ruta, encoding='utf-8') as f:
            for nodo in json.load(f).get('nodes', []):
                for id in (nodo.get('item'), nodo.get('keyItem')):
                    if id:
                        fuera.setdefault(id, []).append([mundo, nodo['id'], nodo.get('name') or nodo.get('song') or ''])
    return fuera


def numero(x):
    return re.sub(r'\.?0+$', '', f'{x:.2f}')


def comprobaciones(n):
    """Lo que tiene que decir el texto de cada uno, sacado de las constantes: si cambian alli, aqui salta."""
    por = lambda x: numero(x * 100) + '%'
    vida = lambda x: numero(x * 50) + '%'  # la barra va de 0 a 2
    return {
        'one_up': ['50%'], 'sunky_cereal': [vida(n['CEREAL_HEAL'])], 'tarnished_oil': [por(n['OIL_GAIN'])], 'paracetamol': [vida(n['PARA_HEALTH']), vida(n['PARA_TO'])],
        'butcher_knife': [f'{numero(n["KNIFE_MISSES"])} misses', vida(n['KNIFE_HEALTH']), f'{numero(n["KNIFE_SAVES"])} times'], 'ham_sandwich': [vida(n['SANDWICH_HEAL'])],
        'rosary': [vida(n['ROSARY_FLOOR'])], 'old_ring': [numero(n['RING_NOTES']) + ' notes', 'up to ' + numero(n['MAX_RINGS'])], 'task_manager': [f'first {numero(n["TASKS"])} SPACE'],
        'cold_lasagna': [numero(100 + n['LASAGNA_EXTRA'] * 50) + '%'], 'dark_emerald': [f'reaches {numero(n["EMERALD_COMBO"])}', f'{numero(n["EMERALD_SECONDS"])} seconds'],
        'security_badge': [f'{numero(n["BADGE_SECONDS"])} seconds'], 'stale_popcorn': [vida(n['POPCORN_HEALTH']), por(n['POPCORN_EXP'] - 1)], 'glow_stick': [por(n['GLOW_GAIN']), f'from {numero(n["GLOW_COMBO"])} on'],
        'real_like': [vida(n['LIKE_HIT'])], 'papyrus_spaghetti': [vida(n['SPAGHETTI_HEAL'])], 'cirno_9': [f'first {numero(n["CIRNO_NOTES"])} bad'], 'moon_dial': [por(n['DIAL_WINDOW'] - 1)],
        'return_by_death': [f'{numero(n["RETURN_SECONDS"])} seconds'], 'wind_up_key': [por(n['WIND_SHARE'])], 'green_tea': [por(n['GREEN_TEA_GAIN'])], 'hot_tea': [por(n['HOT_TEA_GAIN'])],
        'plaster': [por(n['PLASTER_CUT'])], 'iron_plate': [por(n['IRON_PLATE_CUT'])], 'lucky_penny': [por(n['LUCKY_PENNY_EXP'])], 'gold_coin': [por(n['GOLD_COIN_EXP'])],
        'pocket_watch': [f'{numero(n["WATCH_SECONDS"])} seconds'], 'eraser': [f'first {numero(n["ERASER_MISSES"])} misses'], 'super_mushroom': [vida(n['MUSHROOM_SHIELD'])],
        'starman': [vida(n['STAR_HEALTH']), f'{numero(n["STAR_SECONDS"])} seconds'], 'p_switch': [f'{numero(n["P_SWITCH_SECONDS"])} seconds', f'{numero(n["P_SWITCH_EXP"])} EXP'],
        'yoshi_egg': [f'after {numero(n["EGG_WINS"])} '], 'red_berry': [f'{numero(n["RED_BERRY_COMBO"])} notes', vida(n['RED_BERRY_HEAL'])], 'pink_berry': [f'{numero(n["PINK_BERRY_COMBO"])} notes'],
        'green_berry': [f'{numero(n["GREEN_BERRY_EXP"])} EXP'], 'gray_p_switch': [f'{numero(n["GRAY_EXP"])} EXP', f'{numero(n["GRAY_SECONDS"])} seconds'],
        'plan_c': [f'{numero(n["PLAN_SECONDS"])} seconds'], 'twitter_old': [f'{numero(n["TWEET_EXP"])} EXP', f'{numero(n["TWEET_NOTES"])} notes'],
    }


def main():
    lista, numeros = objetos()
    pinturas, de = dibujos(), niveles()
    textos = json.loads(open(TEXTOS, encoding='utf-8').read())['items']
    fichas = json.loads(open(os.path.join(DATOS, 'descriptions.json'), encoding='utf-8').read())
    fallos = []
    conocidos = {i for i, _ in lista}
    for i, clase in lista:
        if i not in pinturas:
            fallos.append(f'{i}: sin dibujo en el atlas de objetos')
        if i not in textos:
            fallos.append(f'{i}: sin texto en item_guide_text.json (saldra solo con su descripcion)')
        if i not in fichas['keys' if clase == 'key' else 'items'] and clase != 'extra':
            fallos.append(f'{i}: sin nombre en descriptions.json')
    fallos += [f'{i}: tiene texto y ya no existe' for i in textos if i not in conocidos]
    cartas = {c + '_card' for c in fichas['cards']}
    for i, t in textos.items():
        todo = ' '.join([t['does']] + t['tips'])
        fallos += [f'{i}: {{{h}}} no es ni un objeto ni una carta' for h in re.findall(r'\{(\w+)\}', todo) if h not in conocidos and h not in cartas]
        if '{' in t['does']:
            fallos.append(f'{i}: lo que hace no puede nombrar otro objeto (se veria sin tenerlo); eso va en un consejo')
    for i, piden in comprobaciones(numeros).items():
        fallos += [f'{i}: su texto ya no dice «{p}», que es lo que hay en Items.hx' for p in piden if i in textos and p not in textos[i]['does']]
    guia = {'_': 'Lo escribe tools/offering_box/guia.py: no se cambia a mano. Lo lee backend/ItemGuide.',
            'items': [{'id': i, 'kind': clase, 'icon': pinturas.get(i, ''), 'from': de.get(i, [])} for i, clase in lista]}
    texto = json.dumps(guia, ensure_ascii=False, indent='\t') + '\n'
    viejo = open(SALIDA, encoding='utf-8').read() if os.path.exists(SALIDA) else ''
    if '--comprobar' in sys.argv:
        if texto != viejo:
            fallos.append('item_guide.json no esta al dia: python tools/offering_box/guia.py')
    elif texto != viejo:
        with open(SALIDA, 'w', encoding='utf-8', newline='\n') as f:
            f.write(texto)
    print(f'{len(lista)} objetos: ' + ', '.join(f'{sum(c == k for _, c in lista)} {k}' for k in ('common', 'unique', 'extra', 'key')) + f'; {len(texto) // 1024} KB')
    for f in fallos:
        print('FALLO', f)
    return 1 if fallos else 0


if __name__ == '__main__':
    sys.exit(main())
