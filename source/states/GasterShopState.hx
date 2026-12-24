package states;

import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import backend.OverworldData;
import backend.Cards;
import backend.Items;
import objects.UndertaleUI;
import openfl.display.BlendMode;

/** Una linea de Gaster: el texto y la cara con la que la dice. */
typedef GasterLine =
{
	var text:String;
	var face:String;
}

/**
 * Algo que vende (data/gaster_shop/items.json). Lo que es un objeto del inventario (backend/Items.hx) va al inventario y se puede
 * comprar siempre; lo demas se compra una vez y se apunta en la partida (Cards.giveItem).
 */
typedef GasterItem =
{
	var id:String;
	var name:String;
	var price:Int;
	var text:String;
	@:optional var shop:Dynamic; // solo en esa tienda (un texto) o en esas (una lista); sin el, en todas
	@:optional var stars:Int;   // el star power que hace falta para comprarlo (20/12/2026); sin el, nada
}

/** Un tema de TALK. De sus versiones se dice la ultima cuyo requisito se cumple (sin ninguno, siempre). */
typedef GasterTopic =
{
	var name:String;
	var variants:Array<GasterVariant>;
}

typedef GasterVariant =
{
	var lines:Array<GasterLine>;
	@:optional var stars:Int;     // al menos este star power
	@:optional var cards:Int;     // al menos estas cartas
	@:optional var beaten:String; // ese nivel superado ("mundo::nodo")
}

/** Una fila de la lista: lo que pone, el precio, la ayuda de abajo, el dibujo del cuadro de la derecha y lo que hace. */
typedef GasterRow =
{
	var name:String;
	var price:String;
	var text:String;
	var picture:String;
	var pick:Void->Void;
	@:optional var stars:Int; // cerrado hasta tener ese star power: sale como ? ? ? con una estrella
}

/**
 * La tienda de Gaster, de Friday Night Dustin' (su data/states/ShopState.hx de Codename Engine, rehecha
 * aqui): el fondo, la luz, Gaster con sus caras, su musica y un cuadro de dialogo con el texto letra a
 * letra, con su eco en wingdings detras y sus susurros. Cada mundo tiene la suya: lo que dice esta en
 * data/gaster_shop/<tienda>.json ("first" la primera vez y "return" las siguientes; los copia
 * tools/ports/gaster_shop.py). Al acabar de hablar ensena lo que vende por EXP: en todas, el segundo hueco de cartas, 1-Up y los
 * objetos genericos (20/12/2026); en cada una, un traje del danmaku (19/12/2026). Antes de comprar pregunta (empieza en NO) y lo que
 * pide mas star power del que se tiene sale como ? ? ? (20/12/2026). Tambien compra los objetos del inventario (SELL). Al salir,
 * Gaster se desvanece y se vuelve al mapa, al mismo nodo.
 *
 * Desde el 23/12/2026, tras el saludo sale un menu (BUY, SELL, TALK, LEAVE) y los objetos solo se ven al elegir BUY o SELL (BACK vuelve
 * al menu). TALK abre los temas de esa tienda ("talk" de data/gaster_shop/<tienda>.json). Cada tienda vende lo suyo (`shop`) y muchos
 * objetos piden star power (`stars`).
 */
class GasterShopState extends MusicBeatState
{
	/** Las caras de su atlas (todas en bucle, a 12 fps como en el mod). */
	static final FACES:Array<String> = ['idle', 'talk', 'focus', 'surprised', 'scary', 'goofy'];
	/** Segundos por letra (la velocidad de sus dialogos en el mod). */
	static inline final LETTER_TIME:Float = 0.08;

	var shopId:String;
	var lines:Array<GasterLine> = [];
	var lineIndex:Int = -1;

	var gaster:FlxSprite;
	var boxBorder:FlxSprite;
	var boxFill:FlxSprite;
	var text:FlxText;
	var echo:FlxText;

	var fullText:String = '';
	var shown:Int = 0;
	var letterTimer:Float = 0;
	var leaving:Bool = false;

	/** Apuntar en la partida que ya se ha visitado (las pruebas con -gaster-shop no lo apuntan). */
	var remember:Bool;

	public function new(shopId:String, ?remember:Bool = true)
	{
		super();
		this.shopId = shopId;
		this.remember = remember;
	}

	/** Olvida que se visito una tienda (la siguiente vez Gaster vuelve a decir lo de la primera). */
	public static function forgetVisit(shopId:String)
	{
		var visited:Dynamic = FlxG.save.data.gasterShops;
		if (visited == null || !Reflect.hasField(visited, shopId)) return;
		Reflect.deleteField(visited, shopId);
		FlxG.save.flush();
	}

	override function create()
	{
		FlxG.camera.bgColor = FlxColor.BLACK;

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('gaster_shop/background_gaster'));
		bg.scrollFactor.set();
		bg.screenCenter();
		add(bg);

		var light:FlxSprite = new FlxSprite(485, -100).loadGraphic(Paths.image('gaster_shop/light'));
		light.alpha = 0.75;
		light.blend = BlendMode.ADD;
		add(light);

		gaster = new FlxSprite(650, 85);
		gaster.frames = Paths.getSparrowAtlas('gaster_shop/gaster');
		for (face in FACES) gaster.animation.addByPrefix(face, face, 12, true);
		gaster.animation.play('idle');
		add(gaster);


		// cuadro de dialogo de Undertale: negro con borde blanco de 5 px
		boxBorder = new FlxSprite(BOX_X, BOX_Y).makeGraphic(BOX_W, BOX_H, FlxColor.WHITE);
		add(boxBorder);
		boxFill = new FlxSprite(BOX_X + 5, BOX_Y + 5).makeGraphic(BOX_W - 10, BOX_H - 10, FlxColor.BLACK);
		add(boxFill);

		echo = new FlxText(550, 510, 670, '', 32);
		echo.setFormat(Paths.font('pixel-wingdings.otf'), 32, FlxColor.WHITE, LEFT);
		UndertaleUI.spaceLetters(echo, 8);
		echo.alpha = 0.2;
		add(echo);

		text = new FlxText(540, 490, 670, '', 40);
		text.setFormat(Paths.font('8bit-jve.ttf'), 40, FlxColor.WHITE, LEFT);
		UndertaleUI.spaceLetters(text, 8);
		add(text);

		addExpBox();
		loadLines();
		loadItems();
		// se entra desde negro (el mapa se cierra con mosaico y fundido) y la musica entra en fundido
		FlxG.sound.playMusic(Paths.music('gaster_shop'), 0);
		FlxG.sound.music.fadeIn(1, 0, 0.7);
		super.create();
		FlxG.camera.fade(FlxColor.BLACK, 1, true);
		nextLine();
	}

	// ------------------------------------------------------------------ lo que vende
	var items:Array<GasterItem> = [];
	var itemLines:Dynamic = null;
	var rows:Array<FlxText> = [];
	var prices:Array<FlxText> = [];
	var detail:FlxText;
	var heart:FlxSprite;
	var row:Int = 0;
	var choosing:Bool = false;
	/** La lista abierta (la de comprar o la de vender) y la primera fila que se ve: caben MAX_ROWS. */
	var list:Array<GasterRow> = [];
	var topRow:Int = 0;
	/** Que lista es: 'main' (BUY, SELL, TALK, LEAVE), 'buy', 'sell' o 'talk'. */
	var screen:String = 'main';
	var mainRow:Int = 0;
	var talkRow:Int = 0;
	var topics:Array<GasterTopic> = [];
	/** La fila que espera el segundo ENTER para venderse; -1, ninguna. */
	var asked:Int = -1;
	var lastBuy:Int = 0;
	var previewParts:Array<FlxSprite> = [];
	var preview:FlxSprite;
	var rowStars:Array<FlxSprite> = [];

	static inline final MAX_ROWS:Int = 5;
	static inline final ROW_HEIGHT:Int = 36;
	/** El cuadro de dialogo, y lo que crece con la lista abierta (12 px por arriba y 24 por abajo). */
	static inline final BOX_X:Int = 515;
	static inline final BOX_Y:Int = 470;
	static inline final BOX_W:Int = 700;
	static inline final BOX_H:Int = 210;
	static inline final LIST_Y:Int = 458;
	static inline final LIST_H:Int = 246;
	/** Que pasa al acabar de decir las lineas que quedan: ensenar lo que vende o irse. */
	var onLinesEnd:Void->Void;
	/** Si aun esta saludando: ahi, volver atras es irse. En cualquier otra frase, saltarsela. */
	var greeting:Bool = true;

	/** Lo que vende esta tienda y todavia no se ha comprado, y la frase con la que acaba de hablar. */
	function loadItems()
	{
		try
		{
			var data:Dynamic = haxe.Json.parse(Paths.getTextFromFile('data/gaster_shop/items.json'));
			itemLines = data.lines;
			items = [
				for (item in (data.items : Array<GasterItem>))
					if (!Cards.hasItem(item.id) && !Items.hasKey(item.id) && soldHere(item.shop) && backend.TaskKiller.forSale(item.id)) item
			];
		}
		catch (e:Dynamic) items = [];

		var last:GasterLine = itemLine('offer');
		if (last != null) lines.push(last);
		onLinesEnd = openMain;
	}

	function soldHere(shop:Dynamic):Bool
	{
		if (shop == null) return true;
		return Std.isOfType(shop, Array) ? (shop : Array<String>).contains(shopId) : shop == shopId;
	}

	// ------------------------------------------------------------------ el menu de la tienda
	/** BUY, SELL, TALK y LEAVE: los objetos solo se ven al elegir (23/12/2026). */
	function openMain()
	{
		screen = 'main';
		row = mainRow;
		showList([
			{name: 'BUY', price: '', text: 'SEE WHAT HE SELLS.', picture: null, pick: function()
			{
				mainRow = row;
				lastBuy = 0;
				openMenu();
			}},
			{name: 'SELL', price: '', text: 'GASTER BUYS STRANGE THINGS.', picture: null, pick: function()
			{
				mainRow = row;
				if (Items.bag().length < 1) speak('nothing', openMain);
				else
				{
					row = 0;
					openSell();
				}
			}},
			{name: 'TALK', price: '', text: 'HE HAS TIME. TOO MUCH.', picture: null, pick: function()
			{
				mainRow = row;
				talkRow = 0;
				openTalk();
			}},
			{name: 'LEAVE', price: '', text: '', picture: null, pick: speak.bind('leave', leave)}
		]);
	}

	function backToMain()
	{
		FlxG.sound.play(Paths.sound('overworld/back'), 0.7);
		openMain();
	}

	function openTalk()
	{
		screen = 'talk';
		row = talkRow;
		var rows:Array<GasterRow> = [
			for (topic in topics)
				{name: topic.name, price: '', text: '', picture: null, pick: talk.bind(topic)}
		];
		rows.push({name: 'BACK', price: '', text: '', picture: null, pick: backToMain});
		showList(rows);
	}

	/** Dice lo que toque de ese tema, segun el progreso, y vuelve a los temas. */
	function talk(topic:GasterTopic)
	{
		talkRow = row;
		var said:GasterVariant = null;
		for (variant in topic.variants)
			if (meets(variant)) said = variant;
		if (said == null) return;
		closeMenu();
		lines = [for (line in said.lines) {text: line.text, face: line.face != null ? line.face : 'talk'}];
		lineIndex = -1;
		onLinesEnd = openTalk;
		nextLine();
	}

	function meets(variant:GasterVariant):Bool
	{
		if (variant.stars != null && OverworldData.starPower() < variant.stars) return false;
		if (variant.cards != null && Cards.owned().length < variant.cards) return false;
		if (variant.beaten != null)
		{
			var bits:Array<String> = variant.beaten.split('::');
			if (!OverworldData.isCompleted(bits[0], bits[1])) return false;
		}
		return true;
	}

	function itemLine(name:String):GasterLine
		return itemLines != null ? Reflect.field(itemLines, name) : null;

	/** Dice una frase (null: nada) y despues hace `then`. */
	function speak(name:String, then:Void->Void)
		say(itemLine(name), then);

	/** Dice una frase hecha aqui (null: nada) y despues hace `then`. */
	function say(line:GasterLine, then:Void->Void)
	{
		closeMenu();
		lines = line != null ? [line] : [];
		lineIndex = -1;
		onLinesEnd = then;
		nextLine();
	}

	/** En el cuadro de dialogo, lo que vende con su precio y BACK; el corazon rojo es el cursor, como en las tiendas de Undertale. */
	function openMenu()
	{
		screen = 'buy';
		row = lastBuy;
		var power:Int = OverworldData.starPower();
		var rows:Array<GasterRow> = [
			for (item in items)
			{
				var need:Int = needsStars(item);
				need > power ? {name: '? ? ?', price: '$need', text: 'NEEDS $need STAR POWER.', picture: '?', pick: notYet.bind(need), stars: need}
					: {name: item.name, price: item.price + ' EXP', text: item.text, picture: item.id, pick: buy.bind(item)};
			}
		];
		rows.push({name: 'BACK', price: '', text: '', picture: null, pick: backToMain});
		showList(rows);
	}

	/** Lo que se lleva en el inventario, hueco a hueco, con lo que paga por cada cosa. */
	function openSell()
	{
		screen = 'sell';
		var rows:Array<GasterRow> = [
			for (i => have in Items.bag())
			{
				var info:ItemInfo = Items.info(have.id);
				{name: info.name.toUpperCase(), price: info.sell + ' EXP',
					text: have.on ? 'YOU ARE USING IT RIGHT NOW.' : info.unique ? 'THERE IS NO OTHER LIKE IT.' : 'HE SELLS THEM FOR MUCH MORE.', picture: have.id, pick: sell.bind(i)};
			}
		];
		rows.push({name: 'BACK', price: '', text: '', picture: null, pick: backToMain});
		showList(rows);
	}

	function showList(list:Array<GasterRow>)
	{
		greeting = false;
		var at:Int = row;
		closeMenu();
		this.list = list;
		choosing = true;
		text.text = echo.text = fullText = '';
		shown = 0;
		gaster.animation.play('idle', true);
		placeBox(LIST_Y, LIST_H);

		for (i in 0...Std.int(Math.min(MAX_ROWS, list.length)))
		{
			var y:Float = LIST_Y + 12 + i * ROW_HEIGHT;
			rows.push(menuText(590, y, 590, '', LEFT));
			prices.push(menuText(590, y, 590, '', RIGHT));
			var star:FlxSprite = UndertaleUI.star(0, y + 6, 'menu_empty', 3);
			star.scrollFactor.set(1, 1);
			rowStars.push(star);
			add(star);
		}
		detail = menuText(550, LIST_Y + 12 + MAX_ROWS * ROW_HEIGHT + 4, 650, '', LEFT);
		detail.color = UndertaleUI.GRAY;
		heart = UndertaleUI.heart(2);
		heart.scrollFactor.set(1, 1);
		add(heart);

		// a la derecha, el dibujo de lo elegido
		var border:FlxSprite = new FlxSprite(BOX_X + BOX_W + 14, LIST_Y).makeGraphic(BOX_H, LIST_H, FlxColor.WHITE);
		var fill:FlxSprite = new FlxSprite(border.x + 5, border.y + 5).makeGraphic(BOX_H - 10, LIST_H - 10, FlxColor.BLACK);
		previewParts = [border, fill];
		for (spr in previewParts) add(spr);
		row = Std.int(Math.min(at, list.length - 1));
		moveRow(0);
	}

	/** El cuadro de dialogo a esa altura, y el de la EXP encima. */
	function placeBox(y:Float, height:Int)
	{
		boxBorder.setPosition(BOX_X, y);
		boxBorder.makeGraphic(BOX_W, height, FlxColor.WHITE);
		boxFill.setPosition(BOX_X + 5, y + 5);
		boxFill.makeGraphic(BOX_W - 10, height - 10, FlxColor.BLACK);
		addExpBox();
	}

	function menuText(x:Float, y:Float, width:Float, content:String, align:FlxTextAlign):FlxText
	{
		var txt:FlxText = new FlxText(x, y, width, content, 40);
		txt.setFormat(Paths.font('8bit-jve.ttf'), 40, FlxColor.WHITE, align);
		UndertaleUI.spaceLetters(txt, 4);
		add(txt);
		return txt;
	}

	function closeMenu()
	{
		if (choosing) placeBox(BOX_Y, BOX_H);
		choosing = false;
		asked = -1;
		var parts:Array<FlxSprite> = [detail, heart, preview].concat(previewParts).concat(rowStars);
		for (txt in rows.concat(prices)) parts.push(txt);
		for (spr in parts)
		{
			if (spr == null) continue;
			remove(spr, true);
			spr.destroy();
		}
		rows = [];
		prices = [];
		rowStars = [];
		previewParts = [];
		detail = null;
		heart = preview = null;
	}

	function moveRow(by:Int)
	{
		row = FlxMath.wrap(row + by, 0, list.length - 1);
		asked = -1;
		if (by != 0) FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		topRow = Std.int(FlxMath.bound(topRow, Math.max(0, row - rows.length + 1), Math.min(row, list.length - rows.length)));
		for (i in 0...rows.length)
		{
			rows[i].text = list[topRow + i].name;
			prices[i].text = list[topRow + i].price;
			rows[i].color = prices[i].color = topRow + i == row ? UndertaleUI.YELLOW : FlxColor.WHITE;
			rows[i].offset.x = 0;
			var locked:Bool = list[topRow + i].stars != null && list[topRow + i].stars > 0;
			rowStars[i].visible = locked;
			if (locked) rowStars[i].x = prices[i].x + prices[i].width - prices[i].textField.textWidth - rowStars[i].width - 18;
		}
		var at:FlxText = rows[row - topRow];
		heart.setPosition(546, at.y + (at.height - heart.height) / 2);
		detail.text = list[row].text;
		showPicture(list[row].picture);
	}

	/** El dibujo de un objeto, del hueco de las cartas o de un traje del danmaku (con su animacion). */
	function showPicture(id:String)
	{
		if (preview != null)
		{
			remove(preview, true);
			preview.destroy();
			preview = null;
		}
		for (spr in previewParts) spr.visible = id != null;
		if (id == null) return;
		if (id == '?')
		{
			var mark:FlxText = new FlxText(0, 0, 0, '?', 40);
			mark.setFormat(Paths.font('8bit-jve.ttf'), 80, UndertaleUI.GRAY, CENTER);
			preview = mark;
		}
		else if (Items.info(id) != null || Items.keyInfo(id) != null || id == Items.STAR_SHARD) preview = UndertaleUI.item(0, 0, id, 8);
		else if (id.startsWith('outfit_'))
		{
			preview = new FlxSprite();
			preview.frames = Paths.getSparrowAtlas(backend.DanmakuData.art('sprites'));
			preview.animation.addByPrefix('idle', id.substr(7) + '_', 8, true);
			preview.animation.play('idle');
			preview.antialiasing = !backend.DanmakuData.originalArt;
			var k:Float = backend.DanmakuData.originalArt ? 2 : 2.4; // los dibujos de las jugadoras miden 53x80 y los de antes, 96x104
			preview.scale.set(k, k);
			preview.updateHitbox();
		}
		else preview = UndertaleUI.card(0, 0, 'slot', 3);
		preview.scrollFactor.set(1, 1);
		preview.setPosition(previewParts[0].x + (BOX_H - preview.width) / 2, previewParts[0].y + (LIST_H - preview.height) / 2);
		add(preview);
	}

	var glitchTime:Float = 0;

	/** El objeto glitcheado de W5 (backend/TaskKiller) no se esta quieto: su nombre parpadea en la lista. */
	function glitchRows(elapsed:Float)
	{
		glitchTime += elapsed;
		if (glitchTime < 0.09) return;
		glitchTime = 0;
		for (i in 0...rows.length)
		{
			var entry:GasterRow = list[topRow + i];
			if (entry.picture != Items.GLITCHED) continue;
			var letters:Array<String> = entry.name.split('');
			if (FlxG.random.bool(55))
				for (n in 0...FlxG.random.int(1, 3))
					letters[FlxG.random.int(0, letters.length - 1)] = FlxG.random.getObject(['#', '1', '3', '?', '%', '0', '/', '_']);
			rows[i].text = letters.join('');
			rows[i].offset.x = FlxG.random.bool(15) ? FlxG.random.float(-5, 5) : 0;
		}
	}

	function updateMenu()
	{
		glitchRows(FlxG.elapsed);
		if (controls.justPressed('ow_back'))
		{
			if (screen == 'main') speak('leave', leave);
			else backToMain();
		}
		else if (controls.justPressed('ow_up')) moveRow(-1);
		else if (controls.justPressed('ow_down')) moveRow(1);
		else if (controls.justPressed('ow_accept')) list[row].pick();
	}

	/** El star power que pide (con -shop-need <n>, en las pruebas, lo que cuesta 1500 o mas pide n). */
	function needsStars(item:GasterItem):Int
	{
		#if debug
		var at:Int = Sys.args().indexOf('-shop-need');
		if (at > -1 && at + 1 < Sys.args().length && item.price >= 1500) return Std.parseInt(Sys.args()[at + 1]);
		#end
		return item.stars != null ? item.stars : 0;
	}

	/** Lo cerrado: Gaster dice cuanto falta. */
	function notYet(need:Int)
	{
		lastBuy = row;
		FlxG.sound.play(Paths.sound('overworld/wrong'));
		say({text: '* NOT YET.\n* COME BACK WITH\n  $need STAR POWER.', face: 'focus'}, openMenu);
	}

	function buy(item:GasterItem)
	{
		lastBuy = row;
		var bagItem:Bool = Items.info(item.id) != null;
		if (OverworldData.getXP() < item.price)
		{
			FlxG.sound.play(Paths.sound('overworld/wrong'));
			speak('poor', openMenu);
			return;
		}
		if (bagItem && !Items.hasRoom())
		{
			// bolsa llena (21/12/2026): Gaster se niega y ofrece vender (o volver)
			FlxG.sound.play(Paths.sound('overworld/wrong'));
			askFull(item);
			return;
		}
		askBuy(item);
	}

	/** Ya pagado: al inventario, a la partida (lo que se compra una vez) o, el fragmento de estrella, al star power. `qty` unidades. */
	function pay(item:GasterItem, qty:Int = 1)
	{
		OverworldData.addXP(-item.price * qty);
		if (item.id == Items.STAR_SHARD)
		{
			for (i in 0...qty) OverworldData.addStarShard();
		}
		else if (Items.info(item.id) != null)
		{
			for (i in 0...qty) Items.give(item.id);
		}
		else
		{
			// los key items van a su pagina del inventario
			if (!Items.giveKey(item.id)) Cards.giveItem(item.id);
			items.remove(item);
		}
		addExpBox();
		FlxG.sound.play(Paths.sound('cards/equip'));
		speak(item.id == Items.GLITCHED ? 'bought_glitched' : 'bought', openMenu);
	}

	// ------------------------------------------------------------------ la pregunta antes de comprar (20/12/2026)
	/** Cuantos se pueden comprar de una vez, como mucho (21/12/2026). */
	static inline final MAX_QTY:Int = 8;
	/** Lo que se va a comprar mientras Gaster pregunta; null si no pregunta. */
	var confirmItem:GasterItem = null;
	var confirmYes:Bool = false;
	/** Que se esta preguntando: 0, YES o NO a comprar; 1, cuantos; 2, la bolsa llena (SELL o BACK). */
	var confirmMode:Int = 0;
	var confirmQty:Int = 1;
	var confirmMax:Int = 1;
	var answers:Array<FlxText> = [];
	var confirmHeart:FlxSprite;
	var qtyParts:Array<FlxText> = [];

	/**
	 * Cuantos caben: lo que se puede repetir (los objetos de la bolsa y la Star Shard) tiene un tope de MAX_QTY, lo que da la EXP y, los de la
	 * bolsa, los huecos libres. Lo que se compra una vez es siempre 1.
	 */
	function maxQuantity(item:GasterItem):Int
	{
		var bagItem:Bool = Items.info(item.id) != null;
		if (!bagItem && item.id != Items.STAR_SHARD) return 1;
		var most:Int = Std.int(Math.min(MAX_QTY, Std.int(OverworldData.getXP() / Math.max(1, item.price))));
		if (bagItem) most = Std.int(Math.min(most, Items.freeSlots()));
		return Std.int(Math.max(1, most));
	}

	/** La caja grande con el dibujo de lo elegido a la derecha, que usan las tres preguntas. */
	function openPrompt(item:GasterItem)
	{
		closeMenu();
		confirmItem = item;
		confirmYes = false; // empieza en NO
		placeBox(LIST_Y, LIST_H);
		var border:FlxSprite = new FlxSprite(BOX_X + BOX_W + 14, LIST_Y).makeGraphic(BOX_H, LIST_H, FlxColor.WHITE);
		var fill:FlxSprite = new FlxSprite(border.x + 5, border.y + 5).makeGraphic(BOX_H - 10, LIST_H - 10, FlxColor.BLACK);
		previewParts = [border, fill];
		for (spr in previewParts) add(spr);
		showPicture(item.id);
	}

	function addAnswers(first:String, second:String)
	{
		for (i => word in [first, second])
		{
			var answer:FlxText = menuText(i == 0 ? 640 : 900, LIST_Y + LIST_H - 62, 250, word, LEFT);
			answer.visible = false;
			answers.push(answer);
		}
		confirmHeart = UndertaleUI.heart(2);
		confirmHeart.scrollFactor.set(1, 1);
		confirmHeart.visible = false;
		add(confirmHeart);
	}

	function say2(line:GasterLine)
	{
		lines = [line];
		lineIndex = -1;
		onLinesEnd = openMenu;
		nextLine();
	}

	/** Comprar: primero cuantos (si caben varios) y luego YES o NO. */
	function askBuy(item:GasterItem, qty:Int = 0)
	{
		confirmMax = maxQuantity(item);
		if (qty < 1 && confirmMax > 1)
		{
			askQuantity(item);
			return;
		}
		qty = Std.int(Math.max(1, qty));
		openPrompt(item);
		confirmMode = 0;
		confirmQty = qty;
		addAnswers('YES', 'NO');
		say2({text: qty > 1 ? '* $qty x THE ${item.name}.\n* FOR ${item.price * qty} EXP.\n* ARE YOU SURE?' : '* THE ${item.name}.\n* FOR ${item.price} EXP.\n* ARE YOU SURE?', face: 'talk'});
	}

	/** "< N >": se cambia con las cuatro flechas. */
	function askQuantity(item:GasterItem)
	{
		openPrompt(item);
		confirmMode = 1;
		confirmQty = 1;
		addAnswers('', '');
		for (answer in answers) answer.visible = false;
		qtyParts = [menuText(560, LIST_Y + LIST_H - 62, 250, '', LEFT)];
		var side:FlxText = new FlxText(800, LIST_Y + LIST_H - 74, 400, '', 24);
		side.setFormat(Paths.font('8bit-jve.ttf'), 24, UndertaleUI.GRAY, LEFT);
		UndertaleUI.spaceLetters(side, 2);
		add(side);
		qtyParts.push(side);
		for (part in qtyParts) part.visible = false;
		say2({text: '* THE ${item.name}.\n* ${item.price} EXP EACH.\n* HOW MANY?', face: 'talk'});
	}

	/** La bolsa llena: Gaster dice que no y deja elegir entre vender o volver. */
	function askFull(item:GasterItem)
	{
		openPrompt(item);
		confirmMode = 2;
		addAnswers('SELL', 'BACK');
		var full:GasterLine = itemLine('full');
		say2(full != null ? full : {text: 'YOUR POCKETS ARE\nFULL, KID.\nSELL OR DROP SOMETHING.', face: 'focus'});
	}

	function updateConfirm()
	{
		if (confirmMode == 1)
		{
			updateQuantity();
			return;
		}
		for (answer in answers) answer.visible = true;
		confirmHeart.visible = true;
		if (controls.justPressed('ow_left') || controls.justPressed('ow_right'))
		{
			confirmYes = !confirmYes;
			FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		}
		for (i => answer in answers) answer.color = (i == 0) == confirmYes ? UndertaleUI.YELLOW : FlxColor.WHITE;
		var at:FlxText = answers[confirmYes ? 0 : 1];
		confirmHeart.setPosition(at.x - confirmHeart.width - 12, at.y + (at.height - confirmHeart.height) / 2);

		var item:GasterItem = confirmItem;
		var qty:Int = confirmQty;
		var mode:Int = confirmMode;
		if (controls.justPressed('ow_accept') && confirmYes)
		{
			closeConfirm();
			if (mode == 2) // SELL
			{
				lastBuy = row;
				row = 0;
				openSell();
			}
			else pay(item, qty);
		}
		else if (controls.justPressed('ow_back') || controls.justPressed('ow_accept'))
		{
			closeConfirm();
			FlxG.sound.play(Paths.sound('overworld/back'));
			openMenu();
		}
	}

	function updateQuantity()
	{
		var item:GasterItem = confirmItem;
		var by:Int = (controls.justPressed('ow_right') || controls.justPressed('ow_up') ? 1 : 0) - (controls.justPressed('ow_left') || controls.justPressed('ow_down') ? 1 : 0);
		if (by != 0)
		{
			confirmQty = Std.int(FlxMath.bound(confirmQty + by, 1, confirmMax));
			FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		}
		for (part in qtyParts) part.visible = true;
		qtyParts[0].text = '< $confirmQty >';
		qtyParts[0].color = UndertaleUI.YELLOW;
		var bagItem:Bool = Items.info(item.id) != null;
		qtyParts[1].text = (bagItem ? 'FREE SPACE: ${Items.freeSlots()}\n' : '') + 'TOTAL: ${item.price * confirmQty} EXP';

		if (controls.justPressed('ow_accept'))
		{
			var qty:Int = confirmQty;
			closeConfirm();
			askBuy(item, qty);
		}
		else if (controls.justPressed('ow_back'))
		{
			closeConfirm();
			FlxG.sound.play(Paths.sound('overworld/back'));
			openMenu();
		}
	}

	function closeConfirm()
	{
		confirmItem = null;
		var parts:Array<FlxSprite> = [confirmHeart, preview].concat(previewParts);
		for (answer in answers) parts.push(answer);
		for (part in qtyParts) parts.push(part);
		for (spr in parts)
		{
			if (spr == null) continue;
			remove(spr, true);
			spr.destroy();
		}
		answers = [];
		qtyParts = [];
		previewParts = [];
		confirmHeart = preview = null;
		placeBox(BOX_Y, BOX_H);
		text.text = echo.text = fullText = '';
	}

	/** Lo que se vende no vuelve: hay que pulsar ENTER dos veces. */
	function sell(index:Int)
	{
		if (asked != row)
		{
			asked = row;
			FlxG.sound.play(Paths.sound('cards/move'), 0.7);
			detail.text = 'PRESS AGAIN TO SELL IT FOR GOOD.';
			return;
		}
		OverworldData.addXP(Items.info(Items.remove(index)).sell);
		FlxG.sound.play(Paths.sound('cards/equip'));
		speak('sold', Items.bag().length > 0 ? openSell : openMain);
	}

	var expParts:Array<FlxSprite> = [];

	/**
	 * La EXP que se tiene (la moneda de la tienda; se gana superando niveles), en su cuadro encima del de
	 * dialogo como el "EXP:" del mod. El cuadro crece hacia la izquierda si el numero no cabe.
	 */
	function addExpBox()
	{
		for (spr in expParts)
		{
			remove(spr, true);
			spr.destroy();
		}
		expParts = [];
		var expText:FlxText = new FlxText(0, 0, 0, 'EXP: ' + OverworldData.getXP(), 40);
		expText.setFormat(Paths.font('8bit-jve.ttf'), 40, FlxColor.WHITE, LEFT);
		var width:Int = Std.int(Math.max(200, expText.width + 40));
		var right:Int = BOX_X + BOX_W; // el borde derecho del cuadro de dialogo
		var border:FlxSprite = new FlxSprite(right - width, boxBorder.y - 65).makeGraphic(width, 55, FlxColor.WHITE);
		var fill:FlxSprite = new FlxSprite(border.x + 5, border.y + 5).makeGraphic(width - 10, 45, FlxColor.BLACK);
		expText.setPosition(Math.floor(border.x + (width - expText.width) / 2), Math.floor(border.y + (55 - expText.height) / 2));
		for (spr in [border, fill, expText])
		{
			add(spr);
			expParts.push(spr);
		}

		// a su izquierda, el star power (20/12/2026)
		var powerText:FlxText = new FlxText(0, 0, 0, '' + OverworldData.starPower(), 40);
		powerText.setFormat(Paths.font('8bit-jve.ttf'), 40, UndertaleUI.YELLOW, LEFT);
		var star:FlxSprite = UndertaleUI.star(0, 0, 'map_full', 3);
		star.scrollFactor.set(1, 1);
		var powerWidth:Int = Std.int(star.width + powerText.width + 34);
		var powerBorder:FlxSprite = new FlxSprite(border.x - powerWidth - 10, border.y).makeGraphic(powerWidth, 55, FlxColor.WHITE);
		var powerFill:FlxSprite = new FlxSprite(powerBorder.x + 5, powerBorder.y + 5).makeGraphic(powerWidth - 10, 45, FlxColor.BLACK);
		star.setPosition(powerBorder.x + 12, Math.floor(powerBorder.y + (55 - star.height) / 2));
		powerText.setPosition(star.x + star.width + 8, Math.floor(powerBorder.y + (55 - powerText.height) / 2));
		for (spr in [powerBorder, powerFill, star, powerText])
		{
			add(spr);
			expParts.push(spr);
		}
	}

	/** Lo que dice esta tienda: "first" la primera vez, "return" despues (se apunta en la partida). */
	function loadLines()
	{
		var data:Dynamic = null;
		try
		{
			data = haxe.Json.parse(Paths.getTextFromFile('data/gaster_shop/$shopId.json'));
		}
		catch (e:Dynamic) {}
		if (data == null)
		{
			lines = [{text: '...', face: 'idle'}];
			return;
		}

		var visited:Dynamic = FlxG.save.data.gasterShops;
		var seen:Bool = visited != null && Reflect.field(visited, shopId) == true;
		var key:String = (seen && Reflect.hasField(data, 'return')) ? 'return' : 'first';
		var list:Array<Dynamic> = Reflect.field(data, key);
		topics = data.talk != null ? data.talk : [];
		lines = [for (line in (list != null ? list : [])) {text: Std.string(line.text), face: line.face != null ? Std.string(line.face) : 'talk'}];
		if (lines.length < 1) lines = [{text: '...', face: 'idle'}];

		if (!seen && remember)
		{
			if (FlxG.save.data.gasterShops == null) FlxG.save.data.gasterShops = {};
			Reflect.setField(FlxG.save.data.gasterShops, shopId, true);
			FlxG.save.flush();
		}
	}

	function nextLine()
	{
		lineIndex++;
		if (lineIndex >= lines.length)
		{
			onLinesEnd();
			return;
		}
		var line:GasterLine = lines[lineIndex];
		if (gaster.animation.getByName(line.face) != null) gaster.animation.play(line.face, true);
		fullText = line.text;
		shown = 0;
		letterTimer = 0;
		text.text = '';
		echo.text = '';
	}

	#if debug
	var debugTime:Float = 0;
	var debugMenu:Bool = false;
	var debugBought:Bool = false;
	#end

	inline function typing():Bool
		return shown < fullText.length;

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// la camara centrada en Gaster, como en el mod mientras habla (Psych la recoloca al crear el estado)
		FlxG.camera.scroll.set(gaster.x + gaster.frameWidth * 0.5 - FlxG.width * 0.5, 0);
		if (leaving) return;
		#if debug
		// -shop-leave: sale sola a los 3 s (para capturar la salida sin teclas simuladas)
		debugTime += elapsed;
		if (debugTime > 3 && Sys.args().contains('-shop-leave'))
		{
			leave();
			return;
		}
		// -shop-main [fila] y -shop-talk [fila]: el menu de la tienda y los temas; -shop-menu [fila]: directa a lo que vende; -shop-sell [fila], a lo que compra; -shop-buy [fila]: ademas la elige a los 2 s (y,
		// si hay que confirmar, otra vez)
		for (arg in ['-shop-main', '-shop-talk', '-shop-sell', '-shop-menu', '-shop-buy'])
		{
			var at:Int = Sys.args().indexOf(arg);
			if (at < 0 || debugMenu) continue;
			debugMenu = true;
			row = at + 1 < Sys.args().length && Std.parseInt(Sys.args()[at + 1]) != null ? Std.parseInt(Sys.args()[at + 1]) : 0;
			if (arg == '-shop-sell') openSell();
			else if (arg == '-shop-main')
			{
				mainRow = row;
				openMain();
			}
			else if (arg == '-shop-talk')
			{
				talkRow = row;
				openTalk();
			}
			else
			{
				lastBuy = row;
				openMenu();
			}
		}
		if (choosing && debugTime > 2 && !debugBought && Sys.args().contains('-shop-buy'))
		{
			debugBought = screen != 'sell' || asked == row;
			list[row].pick();
		}
		#end

		if (choosing)
		{
			updateMenu();
			return;
		}

		if (typing())
		{
			letterTimer += elapsed;
			while (letterTimer >= LETTER_TIME && typing())
			{
				letterTimer -= LETTER_TIME;
				shown++;
				var letter:String = fullText.charAt(shown - 1);
				if (letter != ' ' && letter != '\n') whisper();
			}
			text.text = fullText.substr(0, shown);
			echo.text = text.text;
		}
		// el eco en wingdings tiembla un poco, como el del mod
		echo.offset.set(FlxG.random.int(-1, 1), FlxG.random.int(-1, 1));

		// la pregunta antes de comprar: YES y NO salen al acabar de escribirla
		if (confirmItem != null)
		{
			if (!typing()) updateConfirm();
			else if (controls.justPressed('ow_accept'))
			{
				shown = fullText.length;
				text.text = echo.text = fullText;
			}
			return;
		}

		if (controls.justPressed('ow_back'))
		{
			if (greeting) leave();
			else
			{
				shown = fullText.length;
				text.text = echo.text = fullText;
				onLinesEnd();
			}
			return;
		}
		if (controls.justPressed('ow_accept'))
		{
			if (typing())
			{
				shown = fullText.length;
				text.text = echo.text = fullText;
			}
			else nextLine();
		}
	}

	/** La voz de Gaster: uno de sus siete "wingdings" por cada letra que aparece (no en espacios ni saltos), a 0,7,
	 * como su ShopState.hx en Friday Night Dustin'. */
	function whisper()
		FlxG.sound.play(Paths.sound('gaster_shop/wingding' + FlxG.random.int(1, 7)), 0.7);

	/** Gaster se desvanece, despues su cuadro de texto, la sala se funde a negro y se vuelve al mapa. */
	function leave()
	{
		if (leaving) return;
		leaving = true;
		closeMenu();
		gaster.animation.play('idle', true);
		FlxG.sound.play(Paths.sound('gaster_shop/vanish'), 0.5);
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(2.1, 0);
		FlxTween.tween(gaster, {alpha: 0}, 1.2, {
			ease: FlxEase.quadIn,
			onComplete: function(_)
			{
				for (spr in [boxBorder, boxFill, text, echo].concat(expParts)) FlxTween.tween(spr, {alpha: 0}, 0.4);
				new FlxTimer().start(0.4, function(_) FlxG.camera.fade(FlxColor.BLACK, 0.5, false, OverworldState.backFromShop));
			}
		});
	}
}
