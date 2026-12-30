package objects.shops;

import backend.OverworldData;
import backend.DanmakuData;
import backend.Items;
import backend.Shops.ShopOwner;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import objects.UndertaleUI;
import objects.shops.ShopSkin;
import openfl.display.BlendMode;

/**
 * La tienda de Gaster, en W3: la de Friday Night Dustin' (su data/states/ShopState.hx, rehecha aqui): el fondo, la luz, sus caras y un cuadro de Undertale con el
 * texto letra a letra, con su eco en wingdings detras y sus susurros. El cuadro de dialogo es tambien el de la lista, con el corazon de cursor.
 */
class GasterSkin extends ShopSkin
{
	/** Las caras de su atlas (todas en bucle, a 12 fps como en el mod). */
	static final FACES:Array<String> = ['idle', 'talk', 'focus', 'surprised', 'scary', 'goofy'];
	static inline final FONT:String = '8bit-jve.ttf';
	static inline final ROW_HEIGHT:Int = 36;
	/** El cuadro de dialogo, y lo que crece con la lista abierta (12 px por arriba y 24 por abajo). */
	static inline final BOX_X:Int = 515;
	static inline final BOX_Y:Int = 470;
	static inline final BOX_W:Int = 700;
	static inline final BOX_H:Int = 210;
	static inline final LIST_Y:Int = 458;
	static inline final LIST_H:Int = 246;
	static final GOOD:FlxColor = 0xFF60FF80;
	static final BAD:FlxColor = 0xFFC88CFF;

	var gaster:FlxSprite;
	var border:FlxSprite;
	var fill:FlxSprite;
	var echo:FlxText;
	var purse:FlxGroup;
	var words:FlxGroup;
	var detail:FlxText;
	var names:Array<FlxText> = [];
	var glitchTime:Float = 0;
	var going:Bool = false;
	var gone:Bool = false;
	var light:FlxSprite;

	public function new(owner:ShopOwner)
	{
		super(owner);
		letterTime = 0.08; // la de sus dialogos en el mod
		chatty = false;
		sideways = false;

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('gaster_shop/background_gaster'));
		bg.scrollFactor.set();
		bg.screenCenter();
		add(bg);
		light = new FlxSprite(485, -100).loadGraphic(Paths.image('gaster_shop/light'));
		light.alpha = 0.75;
		light.blend = BlendMode.ADD;
		add(light);
		gaster = new FlxSprite(650, 85);
		gaster.frames = Paths.getSparrowAtlas('gaster_shop/gaster');
		for (face in FACES) gaster.animation.addByPrefix(face, face, 12, true);
		gaster.animation.play('idle');
		add(gaster);

		// cuadro de dialogo de Undertale: negro con borde blanco de 5 px
		border = new FlxSprite();
		fill = new FlxSprite();
		add(border);
		add(fill);
		purse = new FlxGroup();
		add(purse);
		words = new FlxGroup();
		add(words);
		echo = new FlxText(550, 510, 670, '', 32);
		echo.setFormat(Paths.font('pixel-wingdings.otf'), 32, FlxColor.WHITE, LEFT);
		UndertaleUI.spaceLetters(echo, 8);
		echo.alpha = 0.2;
		words.add(echo);
		speech = new FlxText(540, 490, 670, '', 40);
		speech.setFormat(Paths.font(FONT), 40, FlxColor.WHITE, LEFT);
		UndertaleUI.spaceLetters(speech, 8);
		words.add(speech);
		add(page);
		box(BOX_Y, BOX_H);
	}

	override public function update(elapsed:Float)
	{
		super.update(elapsed);
		// la camara centrada en Gaster, como en el mod mientras habla (Psych la recoloca al crear el estado)
		FlxG.camera.scroll.set(gaster.x + gaster.frameWidth * 0.5 - FlxG.width * 0.5, 0);
		// el eco en wingdings tiembla un poco, como el del mod
		echo.offset.set(FlxG.random.int(-1, 1), FlxG.random.int(-1, 1));
		glitch(elapsed);
	}

	/** Raymond lo ha echado de W3: queda el sitio, a oscuras, y lo que se ve en el. */
	override public function desert()
	{
		gone = true;
		gaster.visible = echo.visible = purse.visible = false;
		light.alpha = 0.2;
		letterTime = 0.04;
	}

	/** El cuadro a esa altura, y el de la EXP encima. */
	function box(y:Float, height:Int)
	{
		if (border.graphic != null && border.y == y && border.height == height) return;
		border.setPosition(BOX_X, y);
		border.makeGraphic(BOX_W, height, FlxColor.WHITE);
		fill.setPosition(BOX_X + 5, y + 5);
		fill.makeGraphic(BOX_W - 10, height - 10, FlxColor.BLACK);
		wallet();
	}

	// ------------------------------------------------------------------ hablar
	override public function say(line:ShopLine)
	{
		super.say(line);
		echo.text = '';
		if (line.face != null && gaster.animation.getByName(line.face) != null) gaster.animation.play(line.face, true);
	}

	override public function type(shown:String)
		speech.text = echo.text = shown;

	override public function speaks():Bool
		return view != null && view.rows == null; // el cuadro es el de la lista

	/** La voz de Gaster: uno de sus siete "wingdings" por cada letra que aparece, a 0,7, como su ShopState.hx en Friday Night Dustin'. */
	override public function voice()
		if (!gone) FlxG.sound.play(Paths.sound('gaster_shop/wingding' + FlxG.random.int(1, 7)), 0.7);

	/** La EXP que se tiene, en su cuadro encima del de dialogo como el "EXP:" del mod, y a su izquierda el star power (20/12/2026). */
	override public function wallet()
	{
		purse.forEach(piece -> piece.destroy());
		purse.clear();
		var xp:FlxText = new FlxText(0, 0, 0, 'EXP: ' + OverworldData.getXP(), 40);
		xp.setFormat(Paths.font(FONT), 40, FlxColor.WHITE, LEFT);
		var width:Int = Std.int(Math.max(200, xp.width + 40)); // crece hacia la izquierda si el numero no cabe
		var x:Float = BOX_X + BOX_W - width;
		var y:Float = border.y - 65;
		frameAt(purse, x, y, width, 55);
		xp.setPosition(Math.floor(x + (width - xp.width) / 2), Math.floor(y + (55 - xp.height) / 2));
		purse.add(xp);

		var power:FlxText = new FlxText(0, 0, 0, '' + OverworldData.starPower(), 40);
		power.setFormat(Paths.font(FONT), 40, UndertaleUI.YELLOW, LEFT);
		var star:FlxSprite = UndertaleUI.star(0, 0, 'map_full', 3);
		star.scrollFactor.set(1, 1);
		var wide:Int = Std.int(star.width + power.width + 34);
		x -= wide + 10;
		frameAt(purse, x, y, wide, 55);
		star.setPosition(x + 12, Math.floor(y + (55 - star.height) / 2));
		power.setPosition(star.x + star.width + 8, Math.floor(y + (55 - power.height) / 2));
		purse.add(star);
		purse.add(power);
	}

	function frameAt(group:FlxGroup, x:Float, y:Float, width:Int, height:Int)
	{
		group.add(new FlxSprite(x, y).makeGraphic(width, height, FlxColor.WHITE));
		group.add(new FlxSprite(x + 5, y + 5).makeGraphic(width - 10, height - 10, FlxColor.BLACK));
	}

	function menuText(x:Float, y:Float, width:Float, content:String, color:FlxColor = FlxColor.WHITE, right:Bool = false, size:Int = 40):FlxText
	{
		var txt:FlxText = new FlxText(x, y, width, content, size);
		txt.setFormat(Paths.font(FONT), size, color, right ? RIGHT : LEFT);
		UndertaleUI.spaceLetters(txt, size < 40 ? 2 : 4);
		page.add(txt);
		return txt;
	}

	// ------------------------------------------------------------------ las pantallas
	override public function open(next:ShopView)
	{
		super.open(next);
		names = [];
		detail = null;
		var asking:Bool = view.options != null;
		words.visible = view.screen == 'talk' || asking;
		box(view.screen == 'talk' ? BOX_Y : LIST_Y, view.screen == 'talk' ? BOX_H : LIST_H);
		if (view.screen == 'talk') return;
		if (asking) question();
		else
		{
			gaster.animation.play('idle');
			list();
		}
	}

	function list()
	{
		for (i in 0...Std.int(Math.min(maxRows, view.rows.length)))
		{
			var row:ShopRow = view.rows[view.top + i];
			var on:Bool = view.top + i == view.row;
			var y:Float = LIST_Y + 12 + i * ROW_HEIGHT;
			var color:FlxColor = on ? UndertaleUI.YELLOW : row.gray == true ? UndertaleUI.GRAY : FlxColor.WHITE;
			names.push(menuText(590, y, 590, row.name, color));
			var price:FlxText = menuText(590, y, 590, row.price, on || row.gray == true ? color : moodColor(row, FlxColor.WHITE, GOOD, BAD), true);
			var left:Float = price.x + price.width - price.textField.textWidth;
			if (row.stars != null)
			{
				var star:FlxSprite = UndertaleUI.star(0, y + 6, 'menu_empty', 3);
				star.scrollFactor.set(1, 1);
				star.x = left - star.width - 18;
				page.add(star);
			}
			if (row.was != null)
			{
				// el precio normal, tachado, a la izquierda
				var was:FlxText = menuText(590, y + 8, left - 590 - 14, row.was, UndertaleUI.GRAY, true, 28);
				var bar:FlxSprite = new FlxSprite(left - 18 - was.textField.textWidth, y + 24).makeGraphic(Std.int(was.textField.textWidth + 8), 2, moodColor(row, FlxColor.WHITE, GOOD, BAD));
				page.add(bar);
			}
			if (on) heart(546, y + (price.height - 32) / 2);
		}
		detail = menuText(550, LIST_Y + 12 + maxRows * ROW_HEIGHT + 4, 650, view.rows[view.row].text, UndertaleUI.GRAY);
		show(view.rows[view.row].picture);
	}

	function heart(x:Float, y:Float)
	{
		var spr:FlxSprite = UndertaleUI.heart(2);
		spr.scrollFactor.set(1, 1);
		spr.setPosition(x, y);
		page.add(spr);
	}

	override public function hint(text:String)
		if (detail != null) detail.text = text;

	/** A la derecha, el dibujo de lo elegido. */
	function show(id:String)
	{
		if (id == null) return;
		var x:Float = BOX_X + BOX_W + 14;
		frameAt(page, x, LIST_Y, BOX_H, LIST_H);
		var spr:FlxSprite = ShopSkin.pictureOf(id, id.startsWith('outfit_') ? 128 : id.startsWith('curse:') || Items.info(id) != null || Items.keyInfo(id) != null || id == Items.STAR_SHARD ? 128 : 144);
		if (spr == null)
		{
			var mark:FlxText = new FlxText(0, 0, 0, '?', 80);
			mark.setFormat(Paths.font(FONT), 80, UndertaleUI.GRAY, CENTER);
			spr = mark;
		}
		spr.scrollFactor.set(1, 1);
		spr.setPosition(x + (BOX_H - spr.width) / 2, LIST_Y + (LIST_H - spr.height) / 2);
		page.add(spr);
		var tier:FlxText = rank(page, id, x + BOX_H / 2, LIST_Y + 30, FONT, 24, 0);
		if (tier != null) tier.scrollFactor.set(1, 1);
	}

	/** Las preguntas: YES y NO (la de si, a la izquierda), y el precio al otro lado. */
	function question()
	{
		show(view.picture);
		var y:Float = LIST_Y + LIST_H - 62;
		if (view.price != null) menuText(560, y, 640, view.price + ' EXP', UndertaleUI.GRAY, true);
		if (view.screen == 'ask' && view.name != null)
		{
			// el nombre, debajo del dibujo
			var name:FlxText = menuText(BOX_X + BOX_W + 14, LIST_Y + LIST_H - 40, 0, view.name, FlxColor.WHITE, false, 24);
			name.x = Math.floor(BOX_X + BOX_W + 14 + (BOX_H - name.width) / 2);
		}
		for (i in 0...2)
		{
			var on:Bool = view.choice == 1 - i;
			var word:FlxText = menuText(i == 0 ? 640 : 900, y, 250, view.options[1 - i], on ? UndertaleUI.YELLOW : FlxColor.WHITE);
			if (on) heart(word.x - 44, y + (word.height - 32) / 2);
		}
	}

	/** El objeto glitcheado (backend/TaskKiller) no se esta quieto: su nombre parpadea en la lista. */
	function glitch(elapsed:Float)
	{
		glitchTime += elapsed;
		if (glitchTime < 0.09 || names.length < 1) return;
		glitchTime = 0;
		for (i => txt in names)
		{
			var row:ShopRow = view.rows[view.top + i];
			if (row.picture != Items.GLITCHED) continue;
			var letters:Array<String> = row.name.split('');
			if (FlxG.random.bool(55))
				for (n in 0...FlxG.random.int(1, 3)) letters[FlxG.random.int(0, letters.length - 1)] = FlxG.random.getObject(['#', '1', '3', '?', '%', '0', '/', '_']);
			txt.text = letters.join('');
			txt.offset.x = FlxG.random.bool(15) ? FlxG.random.float(-5, 5) : 0;
		}
	}

	/** Gaster se desvanece y despues su cuadro de texto. */
	override public function leave(done:Void->Void)
	{
		if (going) return;
		going = true;
		open({screen: 'talk'});
		gaster.animation.play('idle', true);
		FlxG.sound.play(Paths.sound('gaster_shop/vanish'), 0.5);
		FlxTween.tween(gaster, {alpha: 0}, 1.2, {
			ease: FlxEase.quadIn,
			onComplete: function(_)
			{
				for (group in [purse, words]) for (piece in group.members) if (piece != null) FlxTween.tween(piece, {alpha: 0}, 0.4);
				for (spr in [border, fill]) FlxTween.tween(spr, {alpha: 0}, 0.4);
				new FlxTimer().start(0.4, _ -> done());
			}
		});
	}
}
