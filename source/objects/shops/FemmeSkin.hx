package objects.shops;

import backend.OverworldData;
import backend.Shops;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import objects.UndertaleUI;
import objects.shops.ShopSkin;

/**
 * La tienda de Femme, en W5: el bar de su cancion con la interfaz de su juego (24/12/2026; docs/specs/shops.md). El panel negro del medio, la pincelada sobre
 * lo elegido, las dos manos del jugador para contestar y la pizarra con lo que cuesta. Con los tiempos de su juego: a 24 dibujos por
 * segundo, el numero de cada PNG es el momento en que entra. La espera, la risa y la reverencia (con una espera detras) se repiten; ofrecer, asentir y brindar se hacen
 * una vez y se quedan en su ultimo dibujo hasta la siguiente cara (el usuario, 25/12/2026).
 *
 * Catorce caras mas para la espera (`FACES`): el cuerpo es el mismo y la cara va pegada encima. Ganado su duelo cambia: espera con otra cara, ofrece y asiente
 * achispada, brinda, baila, se balancea, se derrite o se te pega a la cara (`won.png` y `loose.png`, que solo se cargan entonces). Todo eso son nombres para `face` y `after` en su JSON.
 */
class FemmeSkin extends ShopSkin
{
	static inline final SERIF:String = 'femme-serif.ttf';
	static inline final THIN:String = 'femme-condensed.ttf';
	static final PINK:FlxColor = 0xFFFF3C78;
	static final GRAY:FlxColor = 0xFFB4A8B2;
	static final PALE:FlxColor = 0xFFD6CCD4;
	static final GOOD:FlxColor = 0xFF6EF096;
	static final BAD:FlxColor = 0xFFC878FF;
	/** Cuantos dibujos dura una vuelta de cada animacion. */
	static final LOOPS:Map<String, Int> = ['standby' => 48, 'blink' => 48, 'suggest' => 14, 'yes' => 8, 'win' => 12, 'bow' => 34, 'cheers' => 20, 'party' => 28, 'dance' => 24, 'shuffle' => 16,
		'pleased' => 12, 'sway' => 24, 'melted' => 24, 'close' => 6];
	/** Las que se hacen una vez y se quedan quietas al acabar. */
	static final ONCE:Array<String> = ['suggest', 'yes', 'cheers', 'party', 'pleased'];
	/** Las caras de la espera (tools/build_shops.py, FEMME_FACES). */
	static final FACES:Array<String> = ['smile', 'sly', 'wicked', 'shut', 'sad', 'shock', 'tired', 'serious', 'dark', 'aside', 'dizzy', 'tears', 'scared', 'glad'];
	/** Con cual espera cuando ya le has ganado. */
	static inline final FRIENDLY:String = 'sly';
	/** Lo que mide de ancho cada numero de la tira de la EXP. */
	static final DIGITS:Array<Int> = [24, 14, 21, 19, 23, 19, 20, 20, 21, 20];

	var back:FlxSprite;
	var girl:FlxSprite;
	var front:FlxSprite;
	var hands:FlxSprite;
	var purse:FlxGroup;
	var tone:String = 'a';
	/** La cara que va pegada encima, y la que toca a cada paso de la animacion (el indice en `faces`). */
	var mask:FlxSprite;
	var masks:Map<String, Array<Int>> = new Map();
	var face:String = null;
	/** Lo que hara al acabar la reverencia, que no se corta a medias. */
	var pending:Array<String> = null;
	var won:Bool = false;
	var shown:String = '';

	public function new(owner:ShopOwner)
	{
		super(owner);
		back = art(this, 'back', 0, 0);
		won = Shops.won(owner.id);
		girl = new FlxSprite();
		girl.frames = Paths.getMultiAtlas(['shops/femme/femme', 'shops/femme/more'].concat(won ? ['shops/femme/won', 'shops/femme/loose'] : []));
		girl.antialiasing = ClientPrefs.data.antialiasing;
		girl.scrollFactor.set();
		var calm:Array<Int> = timed(girl, 'standby');
		var wait:Array<Int> = timed(girl, 'blink').concat(calm); // una vuelta parpadeando y otra no
		girl.animation.add('idle', wait, 24, true);
		girl.animation.add('calm', calm.concat(calm), 24, true); // la de las caras: a la vez que la otra
		girl.animation.add('bow', timed(girl, 'bow').concat(wait), 24, true);
		for (name in ['win', 'suggest', 'yes', 'shuffle', 'pleased'].concat(won ? ['cheers', 'party', 'dance', 'sway', 'melted', 'close'] : [])) girl.animation.add(name, timed(girl, name), 24, !ONCE.contains(name));
		add(girl);
		mask = new FlxSprite();
		mask.frames = Paths.getSparrowAtlas('shops/femme/faces');
		mask.antialiasing = girl.antialiasing;
		mask.scrollFactor.set();
		for (name in FACES)
		{
			var one:Array<Int> = timed(mask, name, 'standby');
			masks.set(name, one.concat(one));
		}
		for (name in ['suggest', 'yes']) for (kind in ['B', 'C']) masks.set(name + kind, timed(mask, name + kind, name));
		masks.set('purr', timed(mask, 'purr', 'pleased'));
		// las que sonrien parpadean, una vuelta si y otra no
		for (name in ['smile', 'sly']) for (tick in 88...92) masks.get(name)[tick] = masks.get('shut')[tick];
		add(mask);
		act('bow');
		front = art(this, 'front', 0, 0);
		// rezar: las manos del jugador, juntas, y el muneco de la barra
		hands = new FlxSprite().loadGraphic(Paths.image('shops/femme/pray'), true, 1280, 720);
		hands.animation.add('idle', [for (i in 0...7) i], 8, true);
		hands.animation.play('idle');
		hands.antialiasing = ClientPrefs.data.antialiasing;
		hands.scrollFactor.set();
		hands.visible = false;
		add(hands);
		purse = new FlxGroup();
		add(purse);
		add(page);
		wallet();
	}

	/** Los indices de una vuelta: cada dibujo se repite hasta que entra el siguiente. `like`: dura lo que esa. */
	function timed(spr:FlxSprite, name:String, ?like:String):Array<Int>
	{
		var starts:Array<Int> = [];
		var at:Array<Int> = [];
		for (i => frame in spr.frames.frames)
			if (frame.name.startsWith(name))
			{
				starts.push(Std.parseInt(frame.name.substr(name.length)));
				at.push(i);
			}
		var out:Array<Int> = [];
		for (tick in 1...LOOPS.get(like != null ? like : name) + 1)
		{
			var now:Int = at[0];
			for (i in 0...starts.length) if (starts[i] <= tick) now = at[i];
			out.push(now);
		}
		return out;
	}

	/** Una de sus animaciones o una de sus caras. */
	function act(name:String)
	{
		var with:String = null;
		if (name == 'purr') // satisfecha, pero hablando: el mismo cuerpo con otra cara
		{
			with = name;
			name = 'pleased';
		}
		if (!FACES.contains(name) && girl.animation.getByName(name) == null) name = 'idle';
		if (name == 'idle' && won) name = FRIENDLY;
		if (FACES.contains(name))
		{
			with = name;
			name = 'calm';
		}
		else if (name == 'suggest' || name == 'yes') with = tone == 'c' ? name + 'C' : won ? name + 'B' : null;

		var now:String = girl.animation.curAnim != null ? girl.animation.curAnim.name : '';
		var waits:Bool = name == 'idle' || name == 'calm';
		pending = null;
		if (now == 'bow' && waits) pending = [name, with];
		else
		{
			// de una espera a otra, el cuerpo sigue por donde iba
			if (now != name) girl.animation.play(name, true, false, waits && (now == 'idle' || now == 'calm') ? girl.animation.curAnim.curFrame : 0);
			face = with;
		}
		dress();
	}

	/** Pone la cara que toca en este dibujo. */
	function dress()
	{
		mask.visible = girl.visible && face != null;
		if (mask.visible) mask.animation.frameIndex = masks.get(face)[girl.animation.curAnim.curFrame];
	}

	override public function update(elapsed:Float)
	{
		super.update(elapsed);
		#if debug
		// -shop-pose <nombre>: quieta en esa animacion o esa cara, para las capturas
		var at:Int = Sys.args().indexOf('-shop-pose');
		if (at > -1) act(Sys.args()[at + 1]);
		#end
		if (pending != null)
		{
			var past:Int = girl.animation.curAnim.curFrame - LOOPS.get('bow');
			if (past >= 0) // ha acabado de saludar
			{
				girl.animation.play(pending[0], true, false, past);
				face = pending[1];
				pending = null;
			}
		}
		dress();
	}

	override public function say(line:ShopLine)
	{
		super.say(line);
		tone = line.voice != null ? line.voice : 'a';
		var look:String = won && line.after != null ? line.after : line.face;
		if (view == null) return;
		if (view.screen == 'talk') act(look != null ? look : 'idle');
		else if (view.screen == 'main' && look != null) act(look); // lo que suelta mientras eliges
	}

	override public function voice()
		FlxG.sound.play(Paths.sound('shops/femme/voice_$tone' + FlxG.random.int(0, 3)), 0.55);

	override public function sfx(name:String)
	{
		FlxG.sound.play(Paths.sound('shops/femme/' + switch (name)
		{
			case 'move': view != null && view.options != null ? 'hand' : 'move';
			case 'back': 'open';
			case 'wrong': 'error';
			case 'sell': 'coins';
			case 'buy': 'lose';
			case 'pray': 'pray';
			default: 'pick';
		}), 0.7);
	}

	override public function wallet()
	{
		purse.forEach(piece -> piece.destroy());
		purse.clear();
		art(purse, 'money', -40, 96);
		var figures:Array<Int> = [for (c in Std.string(OverworldData.getXP()).split('')) Std.parseInt(c)];
		var x:Float = 186;
		for (n in figures) x -= DIGITS[n] - 3;
		label(purse, x - 10, 133, 'EXP', THIN, 22, 0xFFE63C6E, 'r');
		for (n in figures)
		{
			var digit:FlxSprite = new FlxSprite(x, 116).loadGraphic(Paths.image('shops/femme/digits'), true, 24, 34);
			digit.animation.frameIndex = n;
			digit.scrollFactor.set();
			purse.add(digit);
			x += DIGITS[n] - 3;
		}
	}

	// ------------------------------------------------------------------ las pantallas
	override public function open(next:ShopView)
	{
		super.open(next);
		var praying:Bool = view.screen == 'pray';
		girl.visible = front.visible = !praying;
		hands.visible = praying;
		back.color = praying ? 0xFF8C8C8C : FlxColor.WHITE;
		dress();
		speech = null;
		var entered:Bool = shown != view.screen; // al cambiar de fila se rehace la misma pantalla: el gesto no se repite
		shown = view.screen;
		switch (view.screen)
		{
			case 'talk':
				art(page, 'panel_talk', 330, 500);
				label(page, 640, 528, owner.name, THIN, 22, GRAY, 'm');
				speech = paragraph(page, 340, 548, 600, '', SERIF, 27, FlxColor.WHITE, 3, true);
			case 'main':
				if (entered) act('idle');
				menu();
			case 'topics':
				act('idle');
				topics();
			case 'buy' | 'sell':
				if (entered) act('suggest');
				shelf();
			case 'pray': prayers();
			default:
				if (view.screen == 'duel') act('win');
				else if (entered) act('yes');
				question();
		}
	}

	function brush(x:Float, y:Float, width:Float, height:Float)
		art(page, 'brush', x, y, width, height);

	function menu()
	{
		art(page, 'panel_main', 330, 474);
		label(page, 640, 500, owner.name, THIN, 22, GRAY, 'm');
		brush(360, 516, 560, 46);
		speech = paragraph(page, 340, 518, 600, '', SERIF, 26, FlxColor.WHITE, 0, true);
		var words:Array<FlxText> = [];
		var wide:Float = 0;
		for (i => row in view.rows)
		{
			var word:FlxText = label(page, 0, 613, row.name, THIN, 34, i == view.row ? FlxColor.WHITE : GRAY);
			words.push(word);
			wide += word.width + 40;
		}
		var x:Float = 640 - wide / 2 + 20;
		for (i => word in words)
		{
			word.x = x;
			if (i == view.row)
			{
				page.remove(word, true);
				brush(x - 14, 588, word.width + 28, 50);
				page.add(word);
			}
			x += word.width + 40;
		}
		label(page, 640, 670, view.rows[view.row].text, THIN, 24, PINK, 'm');
	}

	/** Los temas de TALK: una columna corta en el panel de las listas. */
	function topics()
	{
		art(page, 'panel_list', 300, 438);
		rowsAt(458, 620, 24, SERIF);
	}

	function shelf()
	{
		art(page, 'panel_list', 300, 438);
		rowsAt(458, 620, 24, SERIF);
		var row:ShopRow = view.rows[view.row];
		if (row.facts == null) return;
		art(page, 'board', 960, 150);
		var y:Float = 188;
		if (picture(page, row.picture, 1075, 236, 96) != null) y = 314;
		rank(page, row.picture, 1075, 172, SERIF, 20, 2);
		for (fact in row.facts)
		{
			label(page, 982, y, fact[0], THIN, 24, 0xFFBEB0BA);
			label(page, 1168, y, fact[1], SERIF, 22, fact[0] == 'PRICE' || fact[0] == 'PAYS' ? moodColor(row, FlxColor.WHITE, GOOD, BAD) : FlxColor.WHITE, 'r');
			y += 32;
		}
	}

	function rowsAt(y:Float, middle:Float, size:Int, font:String)
	{
		for (i in 0...Std.int(Math.min(maxRows, view.rows.length)))
		{
			var row:ShopRow = view.rows[view.top + i];
			var on:Bool = view.top + i == view.row;
			if (on) brush(316, y - 2, 608, 40);
			label(page, 340, y + 18, row.name, font, size, on ? FlxColor.WHITE : row.gray == true ? 0xFF847A82 : PALE, 'l', null, 0, 400);
			priceOf(row, 900, y + 18, on);
			y += 39;
		}
		var row:ShopRow = view.rows[view.row];
		var paged:Bool = view.rows.length > maxRows;
		var about:FlxText = label(page, middle, 678, row.remark != null && row.remark.length > 0 ? row.text + ' ' + row.remark : row.text, THIN, 25, PINK, 'm', null, 0, paged ? 540 : 610);
		if (!paged) return;
		var count:FlxText = label(page, 906, 678, '${view.row + 1}/${view.rows.length}', THIN, 20, GRAY, 'r');
		about.x = Math.min(about.x, count.x - 8 - about.width); // una descripcion larga no pisa el contador
	}

	function priceOf(row:ShopRow, right:Float, y:Float, on:Bool)
	{
		if (row.price == null || row.price.length < 1) return;
		var color:FlxColor = on ? FlxColor.WHITE : row.gray == true ? 0xFF847A82 : moodColor(row, PINK, GOOD, BAD);
		var price:FlxText = label(page, right, y, row.price, row.gray == true ? THIN : SERIF, row.gray == true ? 23 : 24, color, 'r');
		if (row.stars != null) star(price.x - 26, y);
		if (row.was != null) struck(page, price.x - 10, y + 1, row.was, SERIF, 16, on ? 0xFFFFC8D8 : GRAY, color);
	}

	function star(x:Float, y:Float)
	{
		var spr:FlxSprite = UndertaleUI.star(x, y, 'menu_empty', 2);
		spr.y -= spr.height / 2;
		page.add(spr);
	}

	function prayers()
	{
		art(page, 'panel_pray', 790, 446);
		label(page, 1005, 470, 'Pray', THIN, 22, GRAY, 'm');
		var y:Float = 488;
		for (i in 0...Std.int(Math.min(4, view.rows.length)))
		{
			var first:Int = Std.int(Math.max(0, Math.min(view.row - 3, view.rows.length - 4)));
			var row:ShopRow = view.rows[first + i];
			var on:Bool = first + i == view.row;
			if (on) brush(814, y, 382, 42);
			label(page, 838, y + 21, row.name, SERIF, 24, row.gray == true ? 0xFF847A82 : on ? FlxColor.WHITE : PALE, 'l', null, 0, 240);
			priceOf(row, 1172, y + 21, on && row.gray != true);
			y += 40;
		}
		label(page, 1005, 664, view.rows[view.row].text, THIN, 25, PINK, 'm', null, 0, 400);
	}

	function question()
	{
		art(page, 'panel_ask', 370, 474);
		label(page, 640, 502, view.title, THIN, 24, GRAY, 'm');
		brush(384, 518, 512, 54);
		label(page, 640, 545, view.name, SERIF, 30, FlxColor.WHITE, 'm', null, 0, 490);
		speech = paragraph(page, 380, 588, 520, '', THIN, 27, PINK, 2, true);
		for (i => word in view.options) hand(i, word, i == 1 ? view.price : null, view.choice == i);
		if (view.picture != null)
		{
			art(page, 'board', 960, 150);
			picture(page, view.picture, 1075, 236, 96);
			rank(page, view.picture, 1075, 172, SERIF, 20, 2);
			var y:Float = 314;
			for (fact in (view.facts != null ? view.facts : []))
			{
				label(page, 982, y, fact[0], THIN, 24, 0xFFBEB0BA);
				label(page, 1168, y, fact[1], SERIF, 22, FlxColor.WHITE, 'r');
				y += 32;
			}
		}
	}

	/** Una de las dos manos del jugador, con su tira: a la izquierda, la de no. */
	function hand(side:Int, word:String, price:String, on:Bool)
	{
		var name:String = side == 0 ? 'left' : 'right';
		var x:Float = side == 0 ? -14 : 994;
		art(page, 'hand_$name', side == 0 ? -70 : 1049, 430);
		art(page, 'band_${name}_' + (on ? 'focus' : 'normal'), x, 572);
		var tilt:Float = side == 0 ? 4 : -4;
		label(page, x + 150, price != null ? 606 : 624, word, THIN, 36, FlxColor.WHITE, 'm').angle = tilt;
		if (price == null) return;
		art(page, 'coin', x + 92, 632).angle = tilt;
		label(page, x + 134, 648, price, THIN, 30, on ? FlxColor.WHITE : 0xFFF02864).angle = tilt;
	}

	override public function keepsakeSpot():Array<Float>
		return [1040, 400];
}
