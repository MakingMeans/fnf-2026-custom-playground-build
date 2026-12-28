package objects;

import openfl.text.AntiAliasType;

/**
 * Cuadros, textos y cartas al estilo de los menus de Undertale: negro con borde blanco y sus dos letras. Los usan el
 * inventario, la sala de los interruptores y la tienda de Gaster.
 */
@:access(flixel.text.FlxText)
class UndertaleUI
{
	public static inline final BORDER:Int = 6;
	/** La de los dialogos (8bitoperator). */
	public static inline final FONT:String = '8bit-jve.ttf';
	/** La del marcador: nombre, LV, HP... solo mayusculas. */
	public static inline final HUD_FONT:String = 'DTM-Mono.ttf';
	public static final GRAY:FlxColor = 0xFF8C8C9A;
	public static final YELLOW:FlxColor = 0xFFFFFF40;

	public static function box(x:Float, y:Float, width:Int, height:Int):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(width, height, FlxColor.WHITE, false, 'undertale_box_${width}_$height');
		spr.pixels.fillRect(new openfl.geom.Rectangle(BORDER, BORDER, width - BORDER * 2, height - BORDER * 2), FlxColor.BLACK);
		spr.dirty = true;
		spr.scrollFactor.set();
		return spr;
	}

	/** `size` multiplo de 16 para que la letra caiga en pixeles enteros. */
	public static function text(x:Float, y:Float, width:Float, content:String = '', color:FlxColor = FlxColor.WHITE, align:flixel.text.FlxText.FlxTextAlign = LEFT, size:Int = 32, font:String = FONT):FlxText
	{
		var txt:FlxText = new FlxText(x, y, width, content, size);
		txt.setFormat(Paths.font(font), size, color, align);
		if (font == FONT) spaceLetters(txt, 2);
		txt.textField.antiAliasType = AntiAliasType.ADVANCED;
		txt.textField.sharpness = 400;
		txt.antialiasing = false;
		txt.scrollFactor.set();
		return txt;
	}

	/** Separacion entre letras (FlxText de esta version de flixel no la tiene a mano). */
	public static function spaceLetters(txt:FlxText, spacing:Float)
	{
		txt._defaultFormat.letterSpacing = spacing;
		txt.updateDefaultFormat();
	}

	/** Separacion entre renglones. */
	public static function leading(txt:FlxText, space:Int)
	{
		txt._defaultFormat.leading = space;
		txt.updateDefaultFormat();
	}

	/** Un sprite del atlas de cartas (tools/build_cards.py): una carta, 'back', 'locked', 'slot' o 'chain'. */
	public static function card(x:Float, y:Float, name:String, scale:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas('cards/cards');
		spr.antialiasing = false;
		spr.scrollFactor.set();
		setCard(spr, name);
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		return spr;
	}

	public static function setCard(spr:FlxSprite, name:String)
	{
		if (spr.animation.getByName(name) == null) spr.animation.addByPrefix(name, name + '0', 1, false);
		spr.animation.play(name);
	}

	/** El triangulito de «sigue» al final de un cuadro (el de los dialogos de Raymond). En los menus no se dice que tecla es cada cosa (24/12/2026). */
	public static function arrow(x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(20, 12, FlxColor.TRANSPARENT, false, 'undertale_arrow');
		for (i in 0...6) spr.pixels.fillRect(new openfl.geom.Rectangle(i * 2 - (i > 4 ? 1 : 0), i * 2, 20 - i * 4 + (i > 4 ? 2 : 0), 2), FlxColor.WHITE);
		spr.dirty = true;
		spr.scrollFactor.set();
		return spr;
	}

	/** Su parpadeo. */
	public static inline function blink(time:Float):Bool
		return time % 0.8 < 0.5;

	public static function heart(scale:Float):FlxSprite
		return picture(0, 0, 'cards/heart', scale);

	/** Un objeto del inventario (backend/Items.hx), de 16x15 sin ampliar. */
	public static function item(x:Float, y:Float, id:String, scale:Float):FlxSprite
		return frameOf('items/items', x, y, id, scale);

	/** Una estrella de 11x11: map_full y map_empty (cabecera del mapa), menu_full y menu_empty (cuadros negros). */
	public static function star(x:Float, y:Float, name:String, scale:Float):FlxSprite
		return frameOf('items/stars', x, y, name, scale);

	/** Cambia el dibujo de un `item` o una `star`. */
	public static function setFrame(spr:FlxSprite, name:String)
	{
		if (spr.animation.getByName(name) == null) spr.animation.addByPrefix(name, name + '0', 1, false);
		spr.animation.play(name);
	}

	static function frameOf(atlas:String, x:Float, y:Float, name:String, scale:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas(atlas);
		setFrame(spr, name);
		return pixelated(spr, scale);
	}

	/** El color de una dificultad de 1 a 10: verde con 1, amarillo a la mitad y rojo con 10. */
	public static function difficultyColor(level:Float):FlxColor
		return FlxColor.fromHSB((1 - (level - 1) / 9) * 122.4, 0.82, 0.95 - 0.08 * (level - 1) / 9);

	/** La barra de dificultad del menu previo: diez cuadros de un solo color. `step`: de uno al siguiente. */
	public static function difficultyBar(x:Float, y:Float, level:Float, ?color:FlxColor, step:Int = 20, width:Int = 15, height:Int = 17):Array<FlxSprite>
	{
		if (color == null) color = difficultyColor(level);
		return [for (i in 0...10)
		{
			var square:FlxSprite = new FlxSprite(x + i * step, y).makeGraphic(width, height, i < Math.round(level) ? color : 0xFF2C2C36);
			square.scrollFactor.set();
			square;
		}];
	}

	/** Una imagen entera, ampliada sin suavizar. */
	public static function picture(x:Float, y:Float, image:String, scale:Float):FlxSprite
		return pixelated(new FlxSprite(x, y).loadGraphic(Paths.image(image)), scale);

	/** El tajo del cuchillo de Undertale (spr_strike), con su sonido: cae sobre (x, y). `scale` 2, el tamano de un alma de 32 px. */
	public static function slash(x:Float, y:Float, scale:Float = 2):FlxSprite
	{
		FlxG.sound.play(Paths.sound('dustin/undertale/snd_laz'));
		var cut:FlxSprite = new FlxSprite().loadGraphic(Paths.image('raymond/slash'), true, 26, 110);
		cut.antialiasing = false;
		cut.scrollFactor.set();
		cut.animation.add('cut', [for (i in 0...6) i], 14, false);
		cut.scale.set(scale, scale);
		cut.updateHitbox();
		cut.setPosition(x - 13 * scale, y - 72 * scale); // lo mas largo del tajo, a esa altura
		cut.animation.finishCallback = _ -> cut.visible = false;
		cut.animation.play('cut');
		return cut;
	}

	static function pixelated(spr:FlxSprite, scale:Float):FlxSprite
	{
		spr.antialiasing = false;
		spr.scrollFactor.set();
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		return spr;
	}
}
