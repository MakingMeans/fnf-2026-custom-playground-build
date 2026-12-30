"""La página de los objetos (docs/OBJETOS.html), para que el usuario revise qué hace cada uno, de dónde sale y qué cuesta (él, 29/12/2026).

Saca del juego todo lo que puede cambiar: nombres (descriptions.json), precios y tiendas (gaster_shop/items.json), gustos de cada dueño (Shops.hx), lo que
pagan (Items.hx), los nodos que los dan (overworlds) y los dibujos (atlas). Solo están escritos aquí lo que hacen, en español (EFECTOS), y los avisos (OJO).

    python tools/items_page.py        (solo lee el juego y escribe la página)
"""
import base64
import html
import io
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / 'assets/shared/data'
OUT = ROOT / 'docs/OBJETOS.html'
sys.stdout.reconfigure(encoding='utf8')

RANGOS = ['COMMON', 'RARE', 'EPIC', 'LEGENDARY']  # backend/Ranks.hx, con sus colores
EFECTOS = {
    'one_up': 'Al ir a perder, sigues con media vida y 2 segundos en los que no puedes perderla. Una vez. Si no hace falta, no se gasta.',
    'super_mushroom': 'Escudo: el primer 25 % de la barra que perderías lo pierde él.',
    'p_balloon': 'Se usa en el mapa: eliges un nivel abierto de la lista y BF vuela hasta él.',
    'starman': 'Al bajar al 15 % de vida, 8 segundos sin perder más. Una vez por canción.',
    'skip_ticket': 'Se usa en el mapa: abre el camino de un nivel sin ganarlo. Ni EXP ni estrellas. No vale en castillos ni interruptores.',
    'star_shard': 'No va a la bolsa: suma 1 de STAR POWER para siempre.',
    'green_tea': 'Cada nota cura un 10 % más.',
    'hot_tea': 'Cada nota cura un 25 % más.',
    'red_berry': 'Cada 10 notas seguidas curan un 5 %.',
    'plaster': 'Los fallos quitan un 10 % menos.',
    'iron_plate': 'Los fallos quitan un 25 % menos.',
    'eraser': 'Los 10 primeros fallos no quitan vida, puntos, combo ni precisión, y no cuentan para las estrellas.',
    'skull': 'Los fallos quitan el cuádruple y la canción da el doble de EXP.',
    'steam_sale': 'Se usa en el mapa: tu próxima compra en cualquier tienda cuesta la mitad (los rezos no).',
    'p_switch': 'Tras tu primer fallo, durante 15 segundos cada nota da 10 EXP. Al repetir una canción ganada, el 20 % (40 % con el Garfield\'s Plush).',
    'gray_p_switch': 'Al ganar, 10 EXP por cada SICK! de los últimos 30 segundos. Al repetir, igual que el P-Switch.',
    'twitter_old': 'Al ganar, 20 EXP por cada 100 notas acertadas.',
    'plan_c': 'Al ir a perder, 30 segundos en los que no puedes morir. Después, el siguiente fallo mata.',
    'r_key': 'Al ganar, recuperas los demás objetos que gastaste en esa canción, también los únicos. Ella sí se gasta.',
    'green_berry': 'Tus 15 primeros BAD y SHIT cuentan como SICK!, también para las estrellas.',
    'pink_berry': 'Un 2 % más de precisión al final, que vale para las estrellas.',
    'two_faced_coin': 'Al ganar, a cara o cruz: el doble de EXP o nada.',
    'yoshi_egg': 'Gana 3 canciones con él en uso y se convierte en un 1-Up. No se gasta mientras tanto.',
    'question_block': 'Se abre en la bolsa y sale un objeto al azar entre once: Green Tea, Hot Tea, Plaster, Iron Plate, Lucky Penny, Gold Coin, Pocket Watch, Eraser, Energy Drink, Skip Ticket o '
                      'Two-Faced Coin (solo los que tu STAR POWER ya te deja comprar).',
    'diplopia': 'Se usa en el mapa: se convierte en una copia de un objeto de tu bolsa, también de los únicos. No copia otra Diplopia ni los key items.',
    'energy_drink': 'Empiezas la canción con la vida llena, en vez de a la mitad.',
    'fire_flower': 'Los SICK! curan el doble.',
    'cape_feather': 'Soltar antes de tiempo una nota larga no es fallo, y el resto de la nota cura igual.',
    'note_block': 'Los fallos no rompen el combo. Siguen contando como fallos y bajan la precisión.',
    'lucky_penny': 'Un 10 % más de EXP al ganar.',
    'gold_coin': 'Un 25 % más de EXP al ganar.',
    'pocket_watch': 'Suena un tic por segundo en los últimos 20 segundos de la canción. Nada más.',
    'sunky_cereal': 'Cura un 2 % de la vida cada segundo.',
    'tarnished_oil': 'Cada nota cura un 35 % más, y tienes un 10 % más de margen para acertarla.',
    'paracetamol': 'Cuando la vida baja al 20 %, sube al 60 %. Una vez.',
    'butcher_knife': 'Lo bueno de las cartas verde y amarilla a la vez, sin sus pegas.',
    'ham_sandwich': 'Lo bueno de la carta roja, sin su pega.',
    'bible': 'La carta que llevas no cobra nada: solo hace su parte buena.',
    'rosary': 'El rival no puede bajarte del 40 % de vida (los fallos sí). Las maldiciones que lleves encima no hacen nada mientras esté en uso.',
    'old_ring': 'Cada 41 notas, un anillo (3 como mucho). Cada anillo se come un fallo, que tampoco cuenta para las estrellas.',
    'task_manager': 'Los 5 primeros ataques de ESPACIO se esquivan solos.',
    'tsundere_cupcake': 'Los BAD y los SHIT cuentan como GOOD.',
    'cold_lasagna': 'La vida puede pasar del 100 %: hasta un 25 % de reserva, en naranja.',
    'dark_emerald': 'Al llegar a 200 de combo, un 5 % más de precisión al final, que vale para las estrellas.',
    'security_badge': 'Lo bueno de la carta morada, sin su pega.',
    'stale_popcorn': 'Acabar con el 90 % de vida o más da un 50 % más de EXP.',
    'glow_stick': 'Cuanto más combo, más cura cada nota: hasta un 50 % más con 200.',
    'real_like': 'El primer golpe que quitaría más del 20 % de la barra no quita nada, y el primer ataque que mata de un golpe no hace nada. Una vez cada cosa.',
    'papyrus_spaghetti': 'Lo bueno de la carta azul, sin su pega.',
    'cirno_9': 'Las 9 primeras notas malas que toques no hacen nada, y cada una suma un 0,1 % de precisión.',
    'moon_dial': 'Tienes un 20 % más de margen para acertar cada nota.',
    'pet_rock': 'Nada: te mira mientras cantas.',
    'leek': 'Las notas largas curan el doble. En las canciones donde nada cura, tus notas curan una cuarta parte de lo normal.',
    'catnip': 'Nada: un gato da vueltas al ritmo.',
    'cat_ears': 'Los avisos de los ataques de ESPACIO salen medio segundo antes, y tienes más margen para pulsar.',
    'return_by_death': 'Al ir a perder, la canción vuelve 15 segundos atrás. Una vez.',
    'wind_up_key': 'Lo bueno de la carta amarilla, sin su pega, y el contador de la canción (calor, miedo, batería...) empieza con un 25 % a tu favor.',
    'ice_flower': 'Lo bueno de la carta naranja, sin su pega. En las canciones donde nada cura, tus notas curan la mitad de lo normal.',
    'lemon': 'De adorno: un limón en la canción que, si lo tocas con el ratón, suena como la nariz de Freddy.',
    'heart_locket': 'De Gaster. Al enseñárselo, las canciones de 5 y 6 teclas se pueden jugar en 4. Uno de los cuatro que hacen falta para el final bueno.',
    'garfields_plush': 'De Spongephanes. Al enseñárselo, repetir una canción ganada da el 40 % de su EXP en vez del 20 %. Uno de los cuatro que hacen falta para el final bueno.',
    'yin_yang_orb': 'De Tetoling. Al enseñárselo, vuelas por el mapa como con un P-Balloon, sin gastarlo. Uno de los cuatro que hacen falta para el final bueno.',
    'love_letter': 'De Infemme. Al enseñársela, todas las canciones empiezan con la vida llena. Uno de los cuatro que hacen falta para el final bueno.',
    'spell_bookmark': 'Si pierdes contra la jefa de un danmaku, reintentas desde ella. No se gasta.',
    'shutdown_note': 'La nota con el código de Raymond.',
    'glitched_item': 'El objeto que se convierte en el TASK KILLER.',
    'task_killer': 'Acaba con las cinco IAs.',
}

PIERDE = 'No devuelve lo que cuesta. '
OJO = {
    'lucky_penny': PIERDE + 'Una canción del mapa da 221 EXP de media, así que son unos 22 más; en la que más da (Unbeatable, 954), 95.',
    'gold_coin': PIERDE + 'De media son unos 55 EXP más; en Unbeatable, 239.',
    'green_berry': 'Ayuda a la precisión.',
    'pink_berry': 'Ayuda a la precisión.',
    'twitter_old': PIERDE + 'Harían falta 1250 notas en una canción.',
    'p_switch': 'Lo pagas con 35 notas en esos 15 segundos, la primera vez que ganas la canción.',
    'two_faced_coin': 'De media te quedas igual, menos los 200 que cuesta.',
    'skull': 'Compensa en las canciones que dan más de 200 EXP, y solo la primera vez que se ganan: al repetir dan una quinta parte.',
    'gray_p_switch': 'Con 50 SICK! al final ya lo pagas, la primera vez que ganas la canción.',
    'diplopia': 'Lo mejor que puede copiar es un único: no hay otra forma de tener dos.',
    'pocket_watch': 'Solo avisa del final. Casi no ayuda.',
    'lemon': 'Es de adorno, a propósito.',
    'pet_rock': 'Es de adorno, a propósito.',
    'catnip': 'Es de adorno, a propósito.',
    'r_key': 'Con un único puesto, lo recuperas al ganar: así se puede usar muchas veces.',
    'steam_sale': 'Compensa si lo siguiente que compras pasa de 1000 EXP.',
    'tsundere_cupcake': 'Ayuda a la precisión.',
    'moon_dial': 'Ayuda a la precisión.',
    'eraser': 'Ayuda a la precisión.',
    'cape_feather': 'Ayuda a la precisión en las canciones con notas largas.',
}
UNA_VEZ = {'card_pocket', 'glitched_item', 'spell_bookmark'}
KEYS_DE = {'glitched_item': 'Sale a la venta al tener la Shutdown Note.', 'task_killer': 'Sale del objeto glitcheado, al resolver su carpeta de ocho candados con la ayuda de Gaster.'}
CURSES = {
    'blind': 'Sin HUD: solo las flechas', 'robbed': 'Tu carta más usada, bajo llave', 'sick': 'Veneno: 0,4 % de la barra por segundo, hasta el 5 %', 'hasty': 'Las notas bajan un 15 % más rápido',
    'beggar': 'Los objetos no se usan ni hacen nada', 'injured': 'Un tajo por canción que deja la vida al mínimo', 'indebted': '5 EXP menos por cada fallo',
    'wicked': 'A media canción, las flechas pasan de arriba abajo o al revés', 'deaf': 'No se oyen las voces'}
AYUDA = {'gaster': 'nada: ayuda desde el principio', 'femme': 'ganarle Swing\'s Hell Tequilla', 'tetoling': 'ganar 8 canciones de Vocaloid y su quiz', 'phanes': 'ganarle Pool-Parti'}
SHOPS = [('gaster_w3', 'gaster', 'Gaster', 'W3, y luego W0'), ('gaster_w5', 'femme', 'Infemme', 'W5'), ('gaster_w6', 'tetoling', 'Tetoling', 'W6'), ('gaster_w8', 'phanes', 'Spongephanes', 'W8')]


def load(path):
    return json.loads(Path(path).read_text(encoding='utf8'))


def code():
    """Los id, lo que se paga y los gustos de los dueños, del código."""
    items = (ROOT / 'source/backend/Items.hx').read_text(encoding='utf8')
    ids = dict(re.findall(r"static inline final (\w+):String = '(\w+)'", items))
    table = {ids[k]: (int(sell), 'unique: true' in rest) for k, sell, rest in re.findall(r'\{id: (\w+), sell: (\d+)([^}]*)\}', items)}
    others = (ROOT / 'source/backend/Ranks.hx').read_text(encoding='utf8')
    ranks = {ids[k]: int(r) for k, r in re.findall(r'\{id: (\w+), sell: \d+, rank: (\d)', items)}
    ranks |= {k.strip("'") if "'" in k else ids[k[6:]]: int(r) for k, r in re.findall(r"('\w+'|Items\.\w+) => (\d)", others)}
    prayer = int(re.search(r'PRAYER:Int = (\d+)', (ROOT / 'source/backend/Curses.hx').read_text(encoding='utf8')).group(1))
    shops = (ROOT / 'source/backend/Shops.hx').read_text(encoding='utf8')
    owners = {}
    for block in re.findall(r"\{id: '\w+', name:.*?\n?.*?dislikes: \[[^\]]*\]", shops, re.S):
        who = re.search(r"id: '(\w+)'", block).group(1)
        owners[who] = {}
        for field in ('heals', 'cheap', 'dear', 'wants', 'dislikes'):
            raw = re.search(field + r': \[([^\]]*)\]', block).group(1)
            owners[who][field] = [ids[x[6:]] if x.startswith('Items.') else x.strip("'") for x in re.split(r',\s*', raw) if x]
    assert len(owners) == 4, owners.keys()
    return table, owners, prayer, ranks


def nodes():
    out = {}
    for path in sorted((ROOT / 'assets/shared/overworlds').glob('world*.json')):
        name = path.stem[5:].upper()
        world = {'S': 'Star Road', 'L': 'Lost World'}.get(name, 'W' + name)
        for node in load(path)['nodes']:
            for field in ('item', 'keyItem'):
                if node.get(field):
                    out.setdefault(node[field], []).append((node['name'], world))
    return out


def icons():
    sheet = Image.open(ROOT / 'assets/shared/images/items/items.png').convert('RGBA')
    out = {}
    for sub in ET.parse(ROOT / 'assets/shared/images/items/items.xml').getroot():
        name = re.sub(r'\d{4}$', '', sub.get('name'))  # los cuatro ultimos numeros son el fotograma: cirno_90000
        x, y, w, h = (int(float(sub.get(k))) for k in ('x', 'y', 'width', 'height'))
        if name not in out:
            data = io.BytesIO()
            sheet.crop((x, y, x + w, y + h)).save(data, 'PNG')
            out[name] = base64.b64encode(data.getvalue()).decode()
    return out


def main():
    table, owners, prayer, ranks = code()
    text = load(DATA / 'descriptions.json')
    sold = {i['id']: i for i in load(DATA / 'gaster_shop/items.json')['items'] if not i['id'].startswith('outfit_')}
    places, art = nodes(), icons()
    names = {k: v[0] for part in ('items', 'keys') for k, v in text[part].items()} | {'star_shard': 'Star Shard', 'card_pocket': 'Hueco de carta'}
    EFECTOS['card_pocket'] = 'Sin él no se puede llevar ninguna carta en el mapa. Hay un solo hueco.'
    left = [i for i in list(text['items']) + list(text['keys']) + list(sold) if i not in EFECTOS]
    assert not left, f'sin explicar: {left}'

    def price(who, item, base):
        mood = owners[who]
        return round(base * 0.85) if item in mood['cheap'] else round(base * 1.2) if item in mood['dear'] else base

    def buys(item):
        """Cuánto da la tienda por uno, y quién da más o menos."""
        if item not in table:
            return ''
        base = table[item][0]
        more = [n for _, w, n, _ in SHOPS if item in owners[w]['wants']]
        less = [n for _, w, n, _ in SHOPS if item in owners[w]['dislikes']]
        out = f'Al venderlo te dan {base}'
        if more:
            out += f'; {" y ".join(more)}, {round(base * 1.5)}'
        if less:
            out += f'; {" y ".join(less)}, solo {max(1, int(base * .5))}'
        return out

    def cost(item):
        if item not in sold:
            return ''
        row = sold[item]
        where = [s for s in SHOPS if 'shop' not in row or s[0] == row['shop'] or s[0] in row['shop'] and isinstance(row['shop'], list)]
        out = f'<b>{row["price"]} EXP</b>'
        if row.get('stars'):
            out += f' · pide {row["stars"]} de STAR POWER'
        special = [f'{n} pide {price(w, item, row["price"])}' for _, w, n, _ in where if price(w, item, row['price']) != row['price']]
        if special:
            out += '<br>' + '; '.join(special)
        if row.get('help'):
            out += '<br>Hay que ganarse antes su ayuda'
        if item in UNA_VEZ:
            out += '<br>Se compra una vez'
        return out

    def origin(item):
        out = []
        for song, world in places.get(item, []):
            out.append(f'{html.escape(song)} ({world}), con todas sus estrellas')
        if item == 'one_up':
            out.append('de un Yoshi Egg')
        return '; '.join(out)

    def card(item):
        pic = f'<img alt="" src="data:image/png;base64,{art[item]}">' if item in art else '<span class="noimg"></span>'
        get = origin(item)
        lines = [x for x in (cost(item), ('Lo da ' if item in table and table[item][1] or item in text['keys'] else 'También lo da ') + get if get else '', KEYS_DE.get(item), buys(item)) if x]
        note = f'<p class="ojo">{OJO[item]}</p>' if item in OJO else ''
        name = html.escape(names[item])
        rank = f' <span class="r{ranks[item]}">{RANGOS[ranks[item]]}</span>' if item in ranks else ''
        return (f'<article data-id="{item}" data-name="{name}">{pic}<div><h3>{name}{rank}</h3><p>{EFECTOS[item]}</p>{note}</div><div class="meta">{"<br>".join(lines)}</div>'
                f'<textarea rows="1" aria-label="Tu nota para {name}" placeholder="Tu nota: qué quieres que haga"></textarea></article>')

    everywhere = [i for i, r in sold.items() if 'shop' not in r]
    parts = [('En las cuatro tiendas', 'Siempre a la venta en todas.', everywhere)]
    for shop, who, name, world in SHOPS:
        own = [i for i, r in sold.items() if r.get('shop') == shop]
        parts.append((f'Solo en la tienda de {name} ({world})', '', own))
    uniques = [i for i in text['items'] if table[i][1]]
    parts.append(('Los que dan las canciones', 'Uno por partida: al gastarlo, venderlo o tirarlo no vuelve (salvo con la R Key).', uniques))
    parts.append(('Key items', 'No ocupan bolsa ni se gastan.', [i for i in text['keys'] if i not in sold]))
    shown = [i for p in parts for i in p[2]]
    missing = [i for i in list(text['items']) + list(text['keys']) if i not in shown]
    assert not missing and len(shown) == len(set(shown)), (missing, len(shown), len(set(shown)))

    body = []
    for title, sub, ids in parts:
        body.append(f'<section><h2>{title} <small>{len(ids)}</small></h2>' + (f'<p class="sub">{sub}</p>' if sub else '') + ''.join(map(card, ids)) + '</section>')
    cures = ''.join(
        f'<tr><td><b>{html.escape(text["curses"][c][0])}</b></td><td>{CURSES[c]}</td><td>{next(n for _, w, n, _ in SHOPS if c in owners[w]["heals"])}</td></tr>' for c in CURSES)
    help_rows = ''.join(f'<li><b>{n}</b>: {AYUDA[w]}.</li>' for _, w, n, _ in SHOPS)
    page = TEMPLATE.replace('%BODY%', '\n'.join(body)).replace('%CURES%', cures).replace('%HELP%', help_rows).replace('%PRAYER%', str(prayer)).replace('%N%', str(len(text['items'])))
    OUT.write_text(page, encoding='utf8', newline='\n')
    print(f'{OUT.relative_to(ROOT)}: {len(shown)} fichas, sin dibujo: {[i for i in shown if i not in art]}')


TEMPLATE = '''<!DOCTYPE html>
<html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Los objetos del juego</title>
<style>
body{background:#15161c;color:#e8e8ee;font:15px/1.5 system-ui,sans-serif;margin:0 auto;max-width:1120px;padding:20px 16px 110px}
h1{font-size:26px;margin:0 0 8px}h2{font-size:19px;margin:38px 0 8px}h2 small{color:#9a9db0;font-weight:400}h3{font-size:16px;margin:0}
p{margin:4px 0}ul{margin:6px 0;padding-left:20px}.sub,.intro{color:#b6b8c6}
article{display:grid;grid-template-columns:48px minmax(0,1.6fr) minmax(0,1fr) minmax(0,1fr);gap:4px 16px;padding:12px 0;border-top:1px solid #2b2d38;align-items:start}
article img,.noimg{width:48px;height:48px;object-fit:contain;image-rendering:pixelated}
.meta{color:#c3c5d2;font-size:14px}.meta b{color:#ffd75e}
.ojo{color:#ffb27a;font-size:14px}
h3 span{font-size:12px;letter-spacing:.04em;margin-left:6px}.r0{color:#b4b4be}.r1{color:#5aa8ff}.r2{color:#be78ff}.r3{color:#ffc832}
textarea{font:inherit;font-size:14px;background:#1f212b;color:inherit;border:1px solid #3a3d4c;border-radius:6px;padding:7px 9px;width:100%;box-sizing:border-box;resize:vertical;min-height:40px}
textarea.on{border-color:#ffd75e}textarea:focus-visible,button:focus-visible{outline:2px solid #8ab4ff;outline-offset:1px}
table{border-collapse:collapse;width:100%}td,th{padding:7px 10px 7px 0;border-top:1px solid #2b2d38;text-align:left;vertical-align:top}th{color:#9a9db0;font-size:13px;border:0}
.w{overflow-x:auto}
footer{position:fixed;left:0;right:0;bottom:0;background:#1b1d26;border-top:1px solid #3a3d4c;padding:12px 16px;display:flex;gap:14px;justify-content:center;align-items:center}
button{font:inherit;font-weight:600;background:#ffd75e;color:#15161c;border:0;border-radius:6px;padding:9px 16px;cursor:pointer}button:disabled{opacity:.45;cursor:default}
@media(max-width:760px){article{grid-template-columns:40px minmax(0,1fr)}article img,.noimg{width:40px;height:40px}.meta,textarea{grid-column:2}}
</style>
<h1>Los objetos del juego</h1>
<div class="intro">
<p>Los %N% objetos de la bolsa y los key items, como están hoy en la release. Escribe al lado de cada uno lo que quieras cambiar y, al acabar, pulsa el botón de abajo y pégamelo en el chat.</p>
<ul>
<li><b>Las tiendas no sortean nada.</b> Cada una vende siempre lo mismo, sin límite, desde que se abre. Algunos objetos piden además STAR POWER o haberte ganado la ayuda del dueño: donde es así, lo pone.</li>
<li>Caben 8 en la bolsa y se usan 3 a la vez. Se gastan al ganar; al perder no se gasta nada. Solo valen en las canciones del mapa.</li>
<li>En las canciones que cuentan corazones, anillos o estrellas en vez de barra (Ursed, SteamUnlocked, Prey, Hakurei II...), de los que curan solo valen 1-Up, Sunky's Cereal y Tarnished Oil.</li>
<li>En naranja, lo que creo que te conviene mirar.</li>
</ul>
</div>
%BODY%
<section><h2>Quién quita cada maldición</h2>
<p class="sub">Un rezo cuesta hoy %PRAYER% EXP. También se quita cualquiera ofreciendo un objeto en el inventario: uno corriente falla el 20 % de las veces; uno único, nunca.</p>
<div class="w"><table><tr><th>Maldición</th><th>Qué hace</th><th>La quita</th></tr>%CURES%</table></div>
<p>Para que recen por ti, antes hay que ganarse su ayuda:</p><ul>%HELP%</ul></section>
<footer><button id="copy" disabled>Copiar mis notas</button><span id="count" role="status">Sin notas todavía</span></footer>
<script>
const KEY='fnf-objetos',areas=[...document.querySelectorAll('textarea')],copy=document.getElementById('copy'),count=document.getElementById('count');
let saved={};try{saved=JSON.parse(localStorage.getItem(KEY))||{}}catch(e){}
const notes=()=>areas.filter(a=>a.value.trim()).map(a=>a.parentNode.dataset.name+': '+a.value.trim());
function show(){const n=notes().length;copy.disabled=!n;count.textContent=n?n+(n===1?' nota':' notas'):'Sin notas todavía';areas.forEach(a=>a.classList.toggle('on',!!a.value.trim()))}
areas.forEach(a=>{const id=a.parentNode.dataset.id;a.value=saved[id]||'';a.addEventListener('input',()=>{saved[id]=a.value;try{localStorage.setItem(KEY,JSON.stringify(saved))}catch(e){}show()})});
copy.addEventListener('click',async()=>{const text='CAMBIOS DE OBJETOS\\n'+notes().join('\\n');
try{await navigator.clipboard.writeText(text)}catch(e){const t=document.createElement('textarea');t.value=text;document.body.append(t);t.select();document.execCommand('copy');t.remove()}
count.textContent='Copiado: pégalo en el chat'});
show();
</script></html>
'''

if __name__ == '__main__':
    main()
