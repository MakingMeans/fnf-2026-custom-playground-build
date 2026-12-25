package objects.shops;

import backend.OverworldData;
import backend.Shops.ShopOwner;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import objects.UndertaleUI;
import objects.shops.ShopSkin;

/**
 * La tienda de Spongephanes, en W8 (24/12/2026; docs/specs/shops.md): su puesto de Bikini Horrors con las medidas de su mod. El menu va pintado en el lienzo del
 * caballete; en el marco del fondo sale lo elegido, y su cuadro de bambu lo explica.
 */
class PhanesSkin extends ShopSkin
{
	static inline final FONT:String = 'bikini-krabbypatty.otf';
	static final INK:FlxColor = 0xFF1A0E18;
	static final PURPLE:FlxColor = 0xFFB626A6;
	static final CREAM:FlxColor = 0xFFFFF6DC;
	static final RED:FlxColor = 0xFFC8203C;
	static final BROWN:FlxColor = 0xFF6E5446;
	static final DULL:FlxColor = 0xFF7A6A64;
	static final PAINT:Array<FlxColor> = [0xFFFFC428, 0xFF78D678, 0xFFD278F0, 0xFF6EBEFF, 0xFFFF7882];
	/** El lienzo del caballete y el marco del fondo. */
	static inline final LEFT:Int = 84;
	static inline final RIGHT:Int = 470;
	static inline final MIDDLE:Int = 277;
	static inline final FRAME_X:Int = 970;
	static inline final FRAME_Y:Int = 254;

	var frame:FlxGroup;
	var shadow:FlxSprite;
	var phanes:FlxSprite;
	var purse:FlxGroup;

	public function new(owner:ShopOwner)
	{
		super(owner);
		maxRows = 6;
		sideways = false;
		var canvas:FlxSprite = new FlxSprite(790, 110).makeGraphic(360, 280, 0xFFEADEC4);
		canvas.scrollFactor.set();
		add(canvas);
		frame = new FlxGroup();
		add(frame);
		art(this, 'back', 0, 0);
		art(this, 'easel', 50, 0);
		add(page);
		shadow = new FlxSprite(10, 8);
		phanes = new FlxSprite();
		for (spr in [shadow, phanes])
		{
			spr.frames = Paths.getSparrowAtlas('shops/phanes/phanes');
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.scrollFactor.set();
			add(spr);
		}
		shadow.color = FlxColor.BLACK;
		shadow.alpha = 0.3;
		act('wave');
		purse = new FlxGroup();
		add(purse);
		art(this, 'textbox', 462, 498);
		speech = paragraph(this, 500, 534, 410, '', FONT, 30, INK, 6);
		wallet();
	}

	function act(name:String)
	{
		pose(phanes, name, 10);
		if (phanes.animation.curAnim == null || phanes.animation.curAnim.name != name) return;
		pose(shadow, name, 10);
		shadow.animation.curAnim.curFrame = phanes.animation.curAnim.curFrame;
	}

	override public function say(line:ShopLine)
	{
		super.say(line);
		act(line.face != null ? line.face : 'default_talk');
	}

	/** En las listas de objetos el cuadro explica lo elegido. */
	override public function speaks():Bool
		return view != null && !['buy', 'sell', 'pray'].contains(view.screen);

	override public function voice()
		FlxG.sound.play(Paths.sound('shops/phanes/voice' + FlxG.random.int(0, 3)), 0.5);

	override public function sfx(name:String)
	{
		if (name == 'move') FlxG.sound.play(Paths.sound('shops/phanes/splat'), 0.45);
		else super.sfx(name);
	}

	override public function wallet()
	{
		purse.forEach(piece -> piece.destroy());
		purse.clear();
		splat(purse, 631, 53, 206, 70, PAINT[0]);
		label(purse, 631, 52, OverworldData.getXP() + ' EXP', FONT, 31, INK, 'm', null, 0, 180);
	}

	/** Un pegote de pintura, centrado ahi. */
	function splat(group:FlxGroup, x:Float, y:Float, width:Float, height:Float, color:FlxColor, shape:Int = 1):FlxSprite
	{
		var spr:FlxSprite = art(group, 'splat$shape', 0, 0, width, height);
		spr.color = color;
		spr.setPosition(x - width / 2, y - height / 2);
		return spr;
	}

	override function clearPage()
	{
		super.clearPage();
		frame.forEach(piece -> piece.destroy());
		frame.clear();
	}

	override public function open(next:ShopView)
	{
		super.open(next);
		switch (view.screen)
		{
			case 'talk':
				title('ON STAGE');
				splat(page, MIDDLE, 330, 330, 220, PAINT[1]);
				label(page, MIDDLE, 330, 'ME!', FONT, 120, INK, 'm');
				welcome();
			case 'main':
				title('TODAY');
				welcome();
				menu();
			case 'topics':
				title('GOSSIP');
				welcome();
				menu(52);
			case 'buy': shelf('PRICES');
			case 'sell': shelf('I BUY');
			case 'pray': shelf('PRAY');
			default: question();
		}
	}

	function title(word:String)
		label(page, MIDDLE, 112, word, FONT, 50, PURPLE, 'm', null, 0, 360);

	function welcome()
	{
		splat(frame, FRAME_X, FRAME_Y, 270, 190, PAINT[4]);
		label(frame, FRAME_X, FRAME_Y, 'OPEN', FONT, 84, INK, 'm');
	}

	function menu(small:Int = 46)
	{
		var count:Int = view.rows.length;
		var step:Float = count > 5 ? 370 / count : count > 4 ? 74 : 82;
		var y:Float = (count > 4 ? 172 : 190) + 27;
		for (i => row in view.rows)
		{
			var on:Bool = i == view.row;
			var size:Int = Std.int(Math.min(on ? 58 : small, step - 6));
			var spot:FlxSprite = on ? splat(page, MIDDLE, y, 100, Math.min(84, step + 12), PAINT[i % PAINT.length]) : null;
			var word:FlxText = label(page, MIDDLE, y, row.name, FONT, size, on ? INK : BROWN, 'm', null, 0, 340);
			if (spot != null)
			{
				spot.scale.x = Math.min(400, word.width + 100) / spot.frameWidth;
				spot.updateHitbox();
				spot.x = MIDDLE - spot.width / 2;
			}
			y += step;
		}
	}

	/** En las listas, el cuadro de bambu explica lo elegido (sin escribirlo letra a letra: se pasa rapido). */
	function explain(row:ShopRow)
	{
		speech.text = row.text + (row.remark != null && row.remark.length > 0 ? '\n' + row.remark : '');
	}

	function shelf(word:String)
	{
		title(word);
		var y:Float = 152;
		for (i in 0...Std.int(Math.min(maxRows, view.rows.length)))
		{
			var row:ShopRow = view.rows[view.top + i];
			var on:Bool = view.top + i == view.row;
			if (on) splat(page, MIDDLE, y + 23, 378, 64, PAINT[0]);
			var price:FlxText = null;
			if (row.price.length > 0)
			{
				price = label(page, RIGHT - 18, y + 22, row.price, FONT, row.gray == true ? 25 : 36, row.gray == true ? DULL : moodColor(row, RED, 0xFF147832, 0xFF781896), 'r');
				if (row.stars != null)
				{
					var star:FlxSprite = UndertaleUI.star(price.x - 26, y + 22, 'menu_empty', 2);
					star.y -= star.height / 2;
					page.add(star);
				}
			}
			var room:Float = price != null ? price.x : RIGHT - 10;
			if (row.was != null) room = struck(page, price.x - 6, y + 24, row.was, FONT, 21, 0xFF6E5A5A, RED).x;
			label(page, LEFT + 20, y + 22, row.name, FONT, 33, row.gray == true ? DULL : INK, 'l', null, 0, room - LEFT - 24);
			y += 58;
		}
		var row:ShopRow = view.rows[view.row];
		if (view.rows.length > maxRows) label(page, RIGHT - 14, 118, '${view.row + 1}/${view.rows.length}', FONT, 24, BROWN, 'r');
		framed(row.picture, PAINT[view.row % PAINT.length]);
		if (row.facts != null) label(page, 560, 470, [for (fact in row.facts) if (fact[0] == 'YOURS') 'you have ${fact[1]}' else if (fact[0] == 'BAG') 'bag ${fact[1]}'].join('   '), FONT, 28, CREAM, 'l', INK, 3);
		explain(row);
	}

	function framed(id:String, color:FlxColor)
	{
		if (id == null) return welcome();
		splat(frame, FRAME_X, FRAME_Y, 250, 206, color, 2);
		if (picture(frame, id, FRAME_X, FRAME_Y, 144) == null) label(frame, FRAME_X, FRAME_Y, '?', FONT, 120, INK, 'm');
	}

	function question()
	{
		title(view.title);
		if (view.screen == 'duel')
		{
			splat(frame, FRAME_X, FRAME_Y, 320, 240, 0xFFFF5A78);
			label(frame, FRAME_X, FRAME_Y - 44, 'POOL', FONT, 84, CREAM, 'm', INK, 5);
			label(frame, FRAME_X, FRAME_Y + 42, 'PARTI', FONT, 84, 0xFFFFE43C, 'm', INK, 5);
			label(page, MIDDLE, 230, 'Beat me on stage\nand I will tell you\nwhat I know.', FONT, 38, INK, 'm');
		}
		else
		{
			framed(view.picture, PAINT[1]);
			label(page, MIDDLE, 180, view.name, FONT, 44, INK, 'm', null, 0, 350);
			if (view.qty != null) label(page, MIDDLE, 244, '<  ${view.qty}  >', FONT, 60, PURPLE, 'm');
			if (view.price != null) label(page, MIDDLE, view.qty != null ? 298 : 250, view.price + ' EXP', FONT, 44, RED, 'm');
		}
		// la de si, arriba; la de no, abajo
		for (i in 0...2)
		{
			var word:String = view.options[1 - i];
			var on:Bool = view.choice == 1 - i;
			var y:Float = i == 0 ? 382 : 474;
			if (on) splat(page, MIDDLE, y, 340, 88, i == 0 ? PAINT[1] : PAINT[4]);
			label(page, MIDDLE, y, word, FONT, on ? 46 : 40, on ? INK : BROWN, 'm', null, 0, 330);
		}
	}
}
