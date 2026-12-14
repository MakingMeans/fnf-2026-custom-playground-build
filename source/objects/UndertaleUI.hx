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

	public static function heart(scale:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('cards/heart'));
		spr.antialiasing = false;
		spr.scrollFactor.set();
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		return spr;
	}
}
