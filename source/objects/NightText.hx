package objects;

import openfl.display.BitmapData;
import openfl.filters.BlurFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Point;
import flixel.text.FlxText.FlxTextAlign;

/**
 * Texto de la portada, el menu principal y los logros: letra Palatino (P052) con un resplandor suave alrededor, que FlxText no
 * sabe hacer (solo bordes duros). Se dibuja una vez en una imagen al crearlo o al cambiarle el texto. `x`, `y` y el tamano son los
 * de las letras: el resplandor sobresale `PAD` por cada lado.
 */
class NightText extends FlxSprite
{
	public static inline var BOLD:String = 'P052-Bold.ttf';
	public static inline var ITALIC:String = 'P052-Italic.ttf';
	public static inline var BOLD_ITALIC:String = 'P052-BoldItalic.ttf';
	/** El resplandor oscuro de siempre, para que se lea sobre el cielo. */
	public static inline var SHADE:FlxColor = 0xFF2A0B3C;

	static inline var PAD:Int = 20;

	public var text(default, set):String;

	var style:String;
	var size:Int;
	var ink:FlxColor;
	var glow:FlxColor;
	var strength:Int;
	var field:Float;
	var align:FlxTextAlign;

	/** `field`: ancho para partir en lineas y alinear (0 = el que ocupe). `strength`: cuantas veces se echa el resplandor. */
	public function new(x:Float, y:Float, text:String, size:Int, ?style:String, color:FlxColor = FlxColor.WHITE, glow:FlxColor = SHADE, strength:Int = 2,
			field:Float = 0, ?align:FlxTextAlign)
	{
		super(x, y);
		this.size = size;
		this.style = style == null ? BOLD : style;
		ink = color;
		this.glow = glow;
		this.strength = strength;
		this.field = field;
		this.align = align == null ? LEFT : align;
		antialiasing = ClientPrefs.data.antialiasing;
		scrollFactor.set();
		moves = false;
		this.text = text;
	}

	function set_text(value:String):String
	{
		if (value == null) value = '';
		if (value == text) return value;
		text = value;

		var label:FlxText = new FlxText(0, 0, field, value.length < 1 ? ' ' : value, size);
		label.setFormat(Paths.font(style), size, ink, align);
		@:privateAccess label.regenGraphic();
		var letters:BitmapData = label.graphic.bitmap;

		var out:BitmapData = new BitmapData(letters.width + PAD * 2, letters.height + PAD * 2, true, 0);
		if (strength > 0)
		{
			var halo:BitmapData = out.clone();
			halo.copyPixels(letters, letters.rect, new Point(PAD, PAD));
			halo.applyFilter(halo, halo.rect, new Point(), new BlurFilter(9, 9, 2));
			halo.colorTransform(halo.rect, new ColorTransform(0, 0, 0, 1, glow.red, glow.green, glow.blue, 0));
			for (i in 0...strength) out.draw(halo);
			halo.dispose();
		}
		out.copyPixels(letters, letters.rect, new Point(PAD, PAD), null, null, true);
		label.destroy();

		var angle:Float = this.angle;
		loadGraphic(out, false, 0, 0, true);
		setSize(out.width - PAD * 2, out.height - PAD * 2);
		offset.set(PAD, PAD);
		this.angle = angle;
		return value;
	}
}