package states;

import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import backend.OverworldData;
import backend.Cards;
import objects.UndertaleUI;
import openfl.display.BlendMode;

/** Una linea de Gaster: el texto y la cara con la que la dice. */
typedef GasterLine =
{
	var text:String;
	var face:String;
}

/** Algo que vende (data/gaster_shop/items.json): al comprarlo se apunta su id en la partida (Cards.giveItem). */
typedef GasterItem =
{
	var id:String;
	var name:String;
	var price:Int;
	var text:String;
}

/**
 * La tienda de Gaster, de Friday Night Dustin' (su data/states/ShopState.hx de Codename Engine, rehecha
 * aqui): el fondo, la luz, Gaster con sus caras, su musica y un cuadro de dialogo con el texto letra a
 * letra, con su eco en wingdings detras y sus susurros. Cada mundo tiene la suya: lo que dice esta en
 * data/gaster_shop/<tienda>.json ("first" la primera vez y "return" las siguientes; los copia
 * tools/ports/gaster_shop.py). Al acabar de hablar ensena lo que vende por EXP, igual en todas (14/12/2026: el segundo
 * hueco de cartas); sin nada que comprar, o al salir, Gaster se desvanece y se vuelve al mapa, al mismo nodo.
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
		boxBorder = new FlxSprite(515, 470).makeGraphic(700, 210, FlxColor.WHITE);
		add(boxBorder);
		boxFill = new FlxSprite(520, 475).makeGraphic(690, 200, FlxColor.BLACK);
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
	/** Que pasa al acabar de decir las lineas que quedan: ensenar lo que vende o irse. */
	var onLinesEnd:Void->Void;

	/** Lo que todavia no se ha comprado, y la frase con la que acaba de hablar segun quede algo o no. */
	function loadItems()
	{
		try
		{
			var data:Dynamic = haxe.Json.parse(Paths.getTextFromFile('data/gaster_shop/items.json'));
			itemLines = data.lines;
			items = [for (item in (data.items : Array<GasterItem>)) if (!Cards.hasItem(item.id)) item];
		}
		catch (e:Dynamic) items = [];

		var last:GasterLine = itemLine(items.length > 0 ? 'offer' : 'soldout');
		if (last != null) lines.push(last);
		onLinesEnd = items.length > 0 ? openMenu : leave;
	}

	function itemLine(name:String):GasterLine
		return itemLines != null ? Reflect.field(itemLines, name) : null;

	/** Dice una frase (null: nada) y despues hace `then`. */
	function speak(name:String, then:Void->Void)
	{
		closeMenu();
		var line:GasterLine = itemLine(name);
		lines = line != null ? [line] : [];
		lineIndex = -1;
		onLinesEnd = then;
		nextLine();
	}

	/** En el cuadro de dialogo, lo que vende con su precio y LEAVE; el corazon rojo es el cursor, como en las tiendas de Undertale. */
	function openMenu()
	{
		closeMenu();
		choosing = true;
		text.text = echo.text = fullText = '';
		shown = 0;
		gaster.animation.play('idle', true);

		for (i => name in [for (item in items) item.name].concat(['LEAVE']))
		{
			var y:Float = 490 + i * 44;
			rows.push(menuText(590, y, 590, name, LEFT));
			prices.push(menuText(590, y, 590, i < items.length ? items[i].price + ' EXP' : '', RIGHT));
		}
		detail = menuText(550, 618, 640, '', LEFT);
		detail.color = UndertaleUI.GRAY;
		heart = UndertaleUI.heart(2);
		heart.scrollFactor.set(1, 1);
		add(heart);
		row = Std.int(Math.min(row, rows.length - 1));
		moveRow(0);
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
		choosing = false;
		var parts:Array<FlxSprite> = [detail, heart];
		for (txt in rows.concat(prices)) parts.push(txt);
		for (spr in parts)
		{
			if (spr == null) continue;
			remove(spr, true);
			spr.destroy();
		}
		rows = [];
		prices = [];
		detail = null;
		heart = null;
	}

	function moveRow(by:Int)
	{
		row = FlxMath.wrap(row + by, 0, rows.length - 1);
		if (by != 0) FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		heart.setPosition(546, rows[row].y + (rows[row].height - heart.height) / 2);
		for (i in 0...rows.length) rows[i].color = prices[i].color = i == row ? UndertaleUI.YELLOW : FlxColor.WHITE;
		detail.text = row < items.length ? items[row].text : '';
	}

	function updateMenu()
	{
		if (controls.justPressed('ow_back')) speak('leave', leave);
		else if (controls.justPressed('ow_up')) moveRow(-1);
		else if (controls.justPressed('ow_down')) moveRow(1);
		else if (controls.justPressed('ow_accept')) choose();
	}

	function choose()
	{
		if (row >= items.length)
		{
			speak('leave', leave);
			return;
		}
		var item:GasterItem = items[row];
		if (OverworldData.getXP() < item.price)
		{
			FlxG.sound.play(Paths.sound('overworld/wrong'));
			speak('poor', openMenu);
			return;
		}
		OverworldData.addXP(-item.price);
		Cards.giveItem(item.id);
		items.remove(item);
		FlxG.sound.play(Paths.sound('cards/equip'));
		addExpBox();
		speak('bought', items.length > 0 ? openMenu : leave);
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
		var right:Int = 515 + 700; // el borde derecho del cuadro de dialogo
		var border:FlxSprite = new FlxSprite(right - width, 405).makeGraphic(width, 55, FlxColor.WHITE);
		var fill:FlxSprite = new FlxSprite(border.x + 5, border.y + 5).makeGraphic(width - 10, 45, FlxColor.BLACK);
		expText.setPosition(Math.floor(border.x + (width - expText.width) / 2), Math.floor(border.y + (55 - expText.height) / 2));
		for (spr in [border, fill, expText])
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
		// -shop-menu: directa a lo que vende; -shop-buy: ademas compra lo primero al cabo de 2 s
		if (!debugMenu && (Sys.args().contains('-shop-menu') || Sys.args().contains('-shop-buy')))
		{
			debugMenu = true;
			if (items.length > 0) openMenu();
		}
		if (debugMenu && choosing && debugTime > 2 && Sys.args().contains('-shop-buy')) choose();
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

		if (controls.justPressed('ow_back'))
		{
			leave();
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
