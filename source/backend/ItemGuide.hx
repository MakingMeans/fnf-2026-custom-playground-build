package backend;

import backend.Items.ItemInfo;
import backend.Shops.ShopOwner;

/**
 * La guia de objetos de la tienda de Raymond (el usuario, 29/12/2026: «que la utilidad de esa tienda tambien sea para dar una explicacion mas tecnica de todos
 * los items»; docs/specs/offering-box.md). La pagina es una seccion de shop.html y los datos se le meten al escribirla (`Raymond.shopPage`), como lo demas.
 *  - Que hay, su dibujo y que nivel lo da: data/raymond/item_guide.json (lo escribe tools/offering_box/guia.py).
 *  - Lo escrito a mano, data/raymond/item_guide_text.json. El nombre, la descripcion, los precios y quien lo vende se leen de donde los lee el juego.
 * Sin destripar: de lo que no se ha tenido ni visto a la venta solo va el dibujo (la pagina lo ensena en silueta), y un consejo que nombra algo que no se conoce
 * sale cerrado. Lo visto se guarda en `itemsSeen` de la partida, para que gastarlo no lo borre. Solo sabe cosas de la partida: nada del PC ni del jugador.
 */
class ItemGuide
{
	/** Las tiendas de los cuatro. La de Gaster en W0 vende lo mismo que la de W3. */
	static final SHOPS:Map<String, String> = ['gaster_w3' => 'world3', 'gaster_w5' => 'world5', 'gaster_w6' => 'world6', 'gaster_w8' => 'world8'];
	static final SHOP_ORDER:Array<String> = ['gaster_w3', 'gaster_w5', 'gaster_w6', 'gaster_w8'];

	static var guide:Array<Dynamic> = null;
	static var texts:Dynamic = null;
	static var goods:Array<Dynamic> = null;
	/** El star power de ahora: contarlo recorre toda la partida, asi que una vez por repaso. */
	static var power:Int = 0;

	static function load()
	{
		if (guide != null) return;
		texts = haxe.Json.parse(Paths.getTextFromFile('data/raymond/item_guide_text.json'));
		goods = haxe.Json.parse(Paths.getTextFromFile('data/gaster_shop/items.json')).items;
		guide = haxe.Json.parse(Paths.getTextFromFile('data/raymond/item_guide.json')).items;
	}

	/** Se puede leer: despues de la primera sesion con ella, que antes la pagina es para la key card. */
	public static function ready():Bool
		return Raymond.phase >= Raymond.DONE;

	// ------------------------------------------------------------------ lo que se conoce
	static function good(id:String):Dynamic
		return Lambda.find(goods, item -> item.id == id);

	/** Esa tienda lo ensena con su nombre: se ha entrado, lo vende ella y se tiene el star power (y la confianza) que pide. */
	static function onShow(shop:String, item:Dynamic):Bool
	{
		var who:ShopOwner = Shops.ownerOf(shop);
		var help:Array<String> = item.help;
		return Shops.visited(who.id) && sells(shop, item) && (help == null || !help.contains(who.id) || Shops.won(who.id)) && (item.stars == null || item.stars <= power);
	}

	static function sells(shop:String, item:Dynamic):Bool
	{
		var where:Dynamic = item.shop;
		return where == null || (Std.isOfType(where, Array) ? (where : Array<String>).contains(shop) : where == shop);
	}

	/** Los objetos que el jugador ha tenido o visto a la venta. Apunta los nuevos en la partida. */
	public static function seen():Array<String>
	{
		load();
		power = OverworldData.starPower();
		var saved:Dynamic = Reflect.field(FlxG.save.data, 'itemsSeen');
		var known:Array<String> = saved != null && Std.isOfType(saved, Array) ? (saved : Array<String>).copy() : [];
		var before:Int = known.length;
		function learn(id:String) if (!known.contains(id)) known.push(id);
		for (item in Items.bag()) learn(item.id);
		for (id in Items.keys()) learn(id);
		for (item in guide)
		{
			if (known.contains(item.id)) continue;
			if (Lambda.exists((item.from : Array<Array<String>>), node -> Items.nodeGave(node[0], node[1]))) learn(item.id);
			else
			{
				var sold:Dynamic = good(item.id);
				if (sold != null && Lambda.exists(SHOP_ORDER, shop -> onShow(shop, sold))) learn(item.id);
			}
		}
		if (known.length > before)
		{
			Reflect.setField(FlxG.save.data, 'itemsSeen', known);
			FlxG.save.flush();
		}
		return known;
	}

	// ------------------------------------------------------------------ los textos
	/** El nombre de un objeto (la Star Shard no va a la bolsa y solo lo tiene en la tienda). */
	static function nameOf(id:String, kind:String):String
	{
		if (kind == 'key') return Descriptions.name('keys', id);
		if (kind == 'extra') return Shops.title(good(id).name);
		return Descriptions.name('items', id);
	}

	static function quoteOf(id:String, kind:String):String
		return (kind == 'extra' ? Shops.soft(good(id).text) : Descriptions.text(kind == 'key' ? 'keys' : 'items', id)).replace('\n', ' ');

	/** Un consejo con los nombres puestos («{hot_tea}», «{red_card}»), o null si nombra algo que aun no se conoce. */
	static function fill(tip:String, known:Array<String>):String
	{
		var hidden:Bool = false;
		var out:String = ~/\{(\w+)\}/g.map(tip, function(found)
		{
			var id:String = found.matched(1);
			if (id.endsWith('_card'))
			{
				var card:String = id.substr(0, id.length - 5);
				if (Cards.has(card)) return Shops.title(Descriptions.name('cards', card));
			}
			else if (known.contains(id)) return Descriptions.name('items', id);
			hidden = true;
			return '';
		});
		return hidden ? null : out;
	}

	/** Una ficha entera, solo de lo conocido. */
	static function sheet(item:Dynamic, known:Array<String>):Dynamic
	{
		var id:String = item.id, kind:String = item.kind;
		var info:ItemInfo = Items.info(id);
		var out:Dynamic = {u: id, i: item.icon, k: kind, n: nameOf(id, kind), q: quoteOf(id, kind)};
		if (info != null && info.onMap == true) out.m = 1;
		var rank:Int = Ranks.of(id);
		if (rank > -1) out.r = ([rank, Ranks.name(rank)] : Array<Dynamic>);
		var written:Dynamic = Reflect.field(texts.items, id);
		if (written != null)
		{
			var tips:Array<String> = [for (tip in (written.tips : Array<String>)) fill(tip, known)];
			out.d = written.does;
			out.t = tips.filter(tip -> tip != null);
			if (tips.contains(null)) out.x = 1;
		}
		// de donde sale: los niveles que ya lo han dado (los que dan una llave no lo apuntan: si se tiene, salio de ahi)
		out.f = [for (node in (item.from : Array<Array<String>>)) if (Items.nodeGave(node[0], node[1]) || kind == 'key') [node[2], MapRoute.worldName(node[0])]];
		var sold:Dynamic = good(id);
		if (sold != null)
		{
			out.s = [
				for (shop in SHOP_ORDER) if (sells(shop, sold) && Shops.visited(Shops.ownerOf(shop).id))
					([Shops.ownerOf(shop).name, MapRoute.worldName(SHOPS.get(shop)), Shops.price(Shops.ownerOf(shop), id, sold.price), sold.stars == null ? 0 : sold.stars] : Array<Dynamic>)
			];
			if (Lambda.exists(SHOP_ORDER, shop -> sells(shop, sold) && !Shops.visited(Shops.ownerOf(shop).id))) out.o = 1; // y en otra a la que aun no se ha entrado
		}
		if (info != null)
		{
			out.v = info.sell;
			out.b = [for (who in Shops.OWNERS) if (Shops.visited(who.id) && Shops.pays(who, id) != info.sell) ([who.name, Shops.pays(who, id)] : Array<Dynamic>)];
		}
		return out;
	}

	/** Los datos de la pagina, listos para ir dentro de su programa. */
	public static function json():String
	{
		if (!ready()) return '{"on":0,"items":[]}';
		var known:Array<String> = seen();
		var items:Array<Dynamic> = [];
		for (item in guide)
		{
			if (known.contains(item.id)) items.push(sheet(item, known));
			else if (item.kind != 'key' || Items.SECRET_KEYS.contains(item.id)) items.push({i: item.icon, k: item.kind}); // como en KEY ITEMS: los demas, solo cuando se tienen
		}
		var rules:Array<String> = (texts.rules : Array<String>).copy();
		if (Curses.everCursed()) rules.push(texts.curse);
		return safe({on: 1, items: items, rules: rules, words: texts.words, unknown: texts.unknown, locked: texts.locked_tip});
	}

	/** Unos datos para ir dentro de un `<script>` de la pagina: ni una etiqueta ni un salto de linea raro pueden salirse de su cadena. */
	public static function safe(data:Dynamic):String
		return haxe.Json.stringify(data).replace('<', '\\u003c').replace('{{', '{ {').replace(String.fromCharCode(0x2028), ' ').replace(String.fromCharCode(0x2029), ' ');
}
