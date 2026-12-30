package objects.shops;

import backend.OverworldData;
import backend.Shops.ShopOwner;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import objects.UndertaleUI;
import objects.shops.ShopSkin;

/**
 * La tienda de Tetoling, en W6 (24/12/2026; docs/specs/shops.md): el local de Juan Jose de Bikini Horrors, el menu en barras de pan y la lista en el cartel de
 * la pared. Tetoling es otra Teto en cada cuadro de dialogo, siempre al azar y nunca la de antes; mientras dura el cuadro no cambia (el usuario, 24/12).
 */
class TetolingSkin extends ShopSkin
{
	public static inline final FONT:String = 'ddto-riffic.ttf';
	public static final RED:FlxColor = 0xFFD61E4A;
	public static final INK:FlxColor = 0xFF28101C;
	public static final CREAM:FlxColor = 0xFFFFF6E8;
	static final DARK_RED:FlxColor = 0xFF781428;
	static final DULL:FlxColor = 0xFF685854;
	/** El pan sin elegir y su letra. */
	public static final OFF:FlxColor = 0xFF8A7468;
	public static final OFF_TEXT:FlxColor = 0xFFCDB8A6;
	/** Lo que sobresale el cerco de lo elegido. */
	public static inline final RING:Int = 14;
	/** El cartel de la pared: izquierda, arriba, derecha, abajo. */
	static inline final LEFT:Int = 100;
	static inline final TOP:Int = 111;
	static inline final RIGHT:Int = 414;
	static inline final BOTTOM:Int = 549;
	/** La lamina son 10 por 10. La que va sin ropa, tapada con helado, no sale. */
	static final SKIP:Array<String> = ['9_8'];

	static var last:String = null;

	var shadow:FlxSprite;
	var teto:FlxSprite;
	var bubble:FlxSprite;
	var purse:FlxGroup;

	public function new(owner:ShopOwner)
	{
		super(owner);
		maxRows = 6;
		art(this, 'back', 0, 0);
		shadow = new FlxSprite();
		teto = new FlxSprite();
		for (spr in [shadow, teto])
		{
			spr.scrollFactor.set();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			add(spr);
		}
		shadow.color = FlxColor.BLACK;
		shadow.alpha = 0.35;
		art(this, 'front', 0, 0);
		bubble = art(this, 'bubble', 800, 160);
		purse = new FlxGroup();
		add(purse);
		add(page);
		speech = new FlxText(890, 170, 340, '', 27);
		speech.setFormat(Paths.font(FONT), 27, INK, CENTER);
		UndertaleUI.leading(speech, 3);
		speech.antialiasing = ClientPrefs.data.antialiasing;
		speech.scrollFactor.set();
		add(speech);
		dress();
		wallet();
	}

	/** Otra Teto al azar. */
	public static function another():String
	{
		var next:String = null;
		while (next == null || next == last || SKIP.contains(next)) next = FlxG.random.int(0, 9) + '_' + FlxG.random.int(0, 9);
		return last = next;
	}

	/** La pone en `spr`, con los pies en `floor`, centrada en `x` y con ese alto. */
	public static function wear(spr:FlxSprite, look:String, x:Float, floor:Float, height:Float)
	{
		spr.loadGraphic(Paths.image('shops/tetoling/tetos/$look'));
		spr.scale.set(height / 440, height / 440);
		spr.updateHitbox();
		spr.setPosition(Math.round(x - spr.width / 2), Math.round(floor - spr.height));
	}

	function dress()
	{
		var look:String = another();
		wear(teto, look, 690, 607, 430);
		wear(shadow, look, 700, 615, 430);
	}

	override public function say(line:ShopLine)
	{
		super.say(line);
		dress(); // otro cuadro, otro traje
		speech.y = Math.round(229 - (full.split('\n').length * 34) / 2) - 1;
	}

	override public function type(shown:String)
	{
		super.type(shown);
		bubble.visible = full.length > 0;
	}

	override public function voice()
		FlxG.sound.play(Paths.sound('shops/tetoling/voice' + FlxG.random.int(0, 3)), 0.5);

	override public function wallet()
	{
		purse.forEach(piece -> piece.destroy());
		purse.clear();
		art(purse, 'exp', 104, 596);
		label(purse, 132, 623, 'EXP', FONT, 24, RED);
		label(purse, 350, 623, '' + OverworldData.getXP(), FONT, 28, INK, 'r', null, 0, 150);
	}

	override public function open(next:ShopView)
	{
		super.open(next);
		switch (view.screen)
		{
			case 'talk': sign();
			case 'main':
				sign();
				buttons([for (row in view.rows) row.name], view.row);
			case 'buy': poster('PRICES');
			case 'sell': poster('I BUY');
			case 'pray': poster('PRAY');
			case 'topics': poster('CHAT');
			default: question();
		}
	}

	function sign()
	{
		label(page, 257, 210, "TETOLING'S\nCLOSET", FONT, 42, CREAM, 'm', DARK_RED, 4);
		label(page, 257, 330, 'fresh fits,\nstale bread', FONT, 24, INK, 'm');
		label(page, 257, 470, view.screen == 'main' ? view.rows[view.row].text : '', FONT, 21, INK, 'm', null, 0, 290);
	}

	/** Las barras de pan de abajo: la elegida, recien hecha, mas grande y con su cerco rojo; las demas, apagadas (el usuario, 25/12/2026). */
	function buttons(names:Array<String>, on:Int)
	{
		var x:Float = 452 + (5 - names.length) * 81;
		for (i => name in names)
		{
			if (i == on) art(page, 'button_on', x - RING, 584 - RING);
			else art(page, 'button', x, 600).color = OFF;
			label(page, x + 76, i == on ? 611 : 627, name, FONT, i == on ? 31 : 23, i == on ? FlxColor.WHITE : OFF_TEXT, 'm', i == on ? RED : 0xFF2C1410, i == on ? 4 : 2, i == on ? 140 : 124);
			x += 162;
		}
	}

	function poster(title:String)
	{
		label(page, 257, TOP + 34, title, FONT, 30, CREAM, 'm', DARK_RED, 3);
		var y:Float = TOP + 70;
		for (i in 0...Std.int(Math.min(maxRows, view.rows.length)))
		{
			var row:ShopRow = view.rows[view.top + i];
			var on:Bool = view.top + i == view.row;
			if (on) art(page, 'row', LEFT + 10, y - 3);
			var color:FlxColor = on ? CREAM : row.gray == true ? DULL : INK;
			var price:FlxText = null;
			if (row.price.length > 0)
			{
				price = label(page, RIGHT - 20, y + 17, row.price, FONT, row.gray == true ? 18 : 22, on ? CREAM : row.gray == true ? DULL : moodColor(row, 0xFF961032, 0xFF166E28, 0xFF542296), 'r');
				if (row.stars != null)
				{
					var star:FlxSprite = UndertaleUI.star(price.x - 26, y + 17, 'menu_empty', 2);
					star.y -= star.height / 2;
					page.add(star);
				}
			}
			var room:Float = price != null ? price.x : RIGHT - 16;
			if (row.was != null) room = struck(page, price.x - 6, y + 18, row.was, FONT, 15, on ? 0xFFFFD2D2 : 0xFF6E463C, on ? FlxColor.WHITE : price.color).x;
			label(page, LEFT + 22, y + 17, row.name, FONT, 21, color, 'l', null, 0, room - LEFT - 26);
			y += 42;
		}
		var row:ShopRow = view.rows[view.row];
		var help:String = row.text + (row.remark != null && row.remark.length > 0 ? '\n' + row.remark : '');
		var tip:FlxText = paragraph(page, LEFT + 12, BOTTOM - 104, RIGHT - LEFT - 24, help, FONT, 19, INK, 0, true);
		if (tip.height > 98) tip.size = 17;
		if (view.rows.length > maxRows) label(page, 374, 146, '${view.row + 1}/${view.rows.length}', FONT, 19, INK, 'r');
		plate(row.picture, row.facts);
	}

	/** El plato de la derecha, con lo elegido y lo que se tiene. */
	function plate(id:String, facts:Array<Array<String>>)
	{
		if (id == null) return;
		art(page, 'plate', 960, 340);
		if (picture(page, id, 1045, 425, 110) == null) label(page, 1045, 425, '?', FONT, 80, RED, 'm');
		rank(page, id, 1045, 352, FONT, 24);
		if (facts == null) return;
		var y:Float = 528;
		for (fact in facts)
		{
			if (fact[0] == 'PRICE' || fact[0] == 'PAYS') continue;
			label(page, 1045, y, fact[0] == 'YOURS' ? 'you have ${fact[1]}' : 'bag ${fact[1]}', FONT, 22, CREAM, 'm', INK, 3);
			y += 28;
		}
	}

	function question()
	{
		label(page, 257, TOP + 34, view.title, FONT, 30, CREAM, 'm', DARK_RED, 3, 300);
		label(page, 257, TOP + 104, view.name, FONT, 30, INK, 'm', null, 0, 290);
		if (view.price != null) label(page, 257, TOP + 170, view.price + ' EXP', FONT, 34, 0xFF961032, 'm');
		plate(view.picture, view.facts);
		buttons(view.options, view.choice);
	}

	override public function keepsakeSpot():Array<Float>
		return [1010, 400];
}
