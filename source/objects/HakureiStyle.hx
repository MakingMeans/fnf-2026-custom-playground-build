package objects;

import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextFormat;
import flixel.text.FlxText.FlxTextFormatMarkerPair;
import flixel.util.FlxSpriteUtil;

/**
 * El estilo de los menus de Hakurei II (18/12/2026), comun a la portada, al Freeplay, al menu principal y a los logros: colores, letras, barras y el
 * brillo rosa de lo elegido. El fondo es HakureiBackground. Maquetas en .claude/maquetas-freeplay/ y .claude/maquetas-menus-hk/ (locales).
 */
class HakureiStyle
{
	public static inline final PINK:FlxColor = 0xFFFF21B3;
	public static inline final LIGHT:FlxColor = 0xFFFFA8DB;
	public static inline final BAR_DARK:FlxColor = 0xFF0A0114;
	public static inline final BAR_DARK2:FlxColor = 0xFF12021F;
	public static inline final LINE:FlxColor = 0xFF82105C;
	public static inline final DIM:FlxColor = 0xFF5E3A55;

	/** La de Hakurei II, sin sus ligaduras (juntaba las letras repetidas) y con los signos que no traia: tools/build_menu_font.py. */
	public static inline final FONT:String = 'Airnt.otf';
	/** La de las descripciones, las duraciones y los records. */
	public static inline final FONT_ALT:String = 'EurostileTBla.ttf';
	/** Lo poco que Airnt sigue sin tener, ademas de lo que pasa del codigo 126 (menos AIRNT_EXTRA). */
	static final AIRNT_MISSING:String = '$&*@\\^`{}~';
	static final AIRNT_EXTRA:String = '\u00B7\u2013\u2018\u2019';

	public static function text(x:Float, y:Float, width:Float, text:String, size:Int, color:FlxColor):FlxText
	{
		var t:FlxText = new FlxText(x, y, width, '', size);
		t.setFormat(Paths.font(FONT), size, color, LEFT);
		t.scrollFactor.set();
		t.antialiasing = ClientPrefs.data.antialiasing;
		setText(t, text);
		return t;
	}

	/** Con la letra de las descripciones (Eurostile), que lo tiene todo. */
	public static function plain(x:Float, y:Float, width:Float, text:String, size:Int, color:FlxColor):FlxText
	{
		var t:FlxText = new FlxText(x, y, width, text, size);
		t.setFormat(Paths.font(FONT_ALT), size, color, LEFT);
		t.scrollFactor.set();
		t.antialiasing = ClientPrefs.data.antialiasing;
		return t;
	}

	/** Pone el texto en Airnt; solo los signos que no tiene van con la otra letra, nunca el texto entero. */
	public static function setText(t:FlxText, text:String)
	{
		if (text == null) text = '';
		if (t.text == text) return; // sin cambios: no rehace la imagen del texto
		t.clearFormats();
		t.text = text;
		var alt:FlxTextFormat = null;
		for (i in 0...text.length)
		{
			var missing:Bool = text.charCodeAt(i) > 126 ? AIRNT_EXTRA.indexOf(text.charAt(i)) < 0 : AIRNT_MISSING.indexOf(text.charAt(i)) > -1;
			if (!missing) continue;
			if (alt == null)
			{
				alt = new FlxTextFormat();
				var path:String = Paths.font(FONT_ALT); // como FlxText.font: el nombre de la letra, no su ruta
				@:privateAccess alt.format.font = openfl.utils.Assets.exists(path, openfl.utils.AssetType.FONT) ? openfl.utils.Assets.getFont(path).fontName : path;
			}
			t.addFormat(alt, i, i + 1);
		}
	}

	/**
	 * Pone el texto centrado en alto en un hueco fijo (de `y` a `y + height`): asi lo que va debajo no se mueve. Si no cabe, o si una palabra
	 * se partiria en dos lineas, encoge la letra.
	 */
	public static function fitBox(t:FlxText, text:String, size:Int, y:Float, height:Float)
	{
		if (t.size != size) t.size = size;
		setText(t, text);
		while (t.size > 12 && (t.height > height || breaksWord(t))) t.size--;
		t.y = y + (height - t.height) / 2;
	}

	static function breaksWord(t:FlxText):Bool
	{
		for (i in 0...t.textField.numLines - 1)
		{
			var line:String = t.textField.getLineText(i);
			if (line.length > 0 && !' -\n\r'.contains(line.charAt(line.length - 1))) return true;
		}
		return false;
	}

	/** Texto con trozos en rosa entre almohadillas: "#arrows# move". */
	public static function setMarkup(t:FlxText, markup:String)
	{
		setText(t, markup.replace('#', ''));
		t.applyMarkup(markup, [new FlxTextFormatMarkerPair(new FlxTextFormat(PINK), '#')]);
	}

	/** Lo que baja la segunda linea del logo respecto a la primera. */
	public static inline final LOGO_STEP:Float = 52;

	/** El logo, en dos lineas: la portada lo deja en medio y el menu lo lleva a su esquina. Raymond le cambia el nombre (docs/specs/raymond.md). */
	public static function logo():Array<FlxText>
	{
		return [text(0, 0, 0, "Friday Night Funkin'", 40, FlxColor.WHITE), text(0, 0, 0, backend.Raymond.renamed ? '♪ Raymonds Revenge 2027' : '♪ Playground 2026', 24, PINK)];
	}

	/** Una barra oscura de lado a lado con su raya: arriba (rosa, por debajo) o abajo (granate, por encima). */
	public static function bar(y:Float, height:Int, top:Bool):Array<FlxSprite>
	{
		var back:FlxSprite = new FlxSprite(0, y).makeGraphic(FlxG.width, height, BAR_DARK);
		back.alpha = 0.95;
		var line:FlxSprite = top ? new FlxSprite(0, y + height - 2).makeGraphic(FlxG.width, 2, PINK) : new FlxSprite(0, y).makeGraphic(FlxG.width, 1, LINE);
		return [back, line];
	}

	/** Brillo rosa alrededor de un cuadro de `width` x `height`: lo que sobra por cada lado es `spread`. */
	public static function glow(width:Int, height:Int, spread:Int = 30):FlxSprite
	{
		var steps:Int = Std.int(spread / 2);
		var spr:FlxSprite = new FlxSprite().makeGraphic(width + spread * 2, height + spread * 2, FlxColor.TRANSPARENT, true);
		for (i in 0...steps)
			FlxSpriteUtil.drawRect(spr, i * 2, i * 2, spr.width - i * 4, spr.height - i * 4, FlxColor.TRANSPARENT,
				{thickness: 2, color: FlxColor.fromRGBFloat(1, 0.13, 0.7, 0.012 + Math.pow(i / steps, 2) * 0.24)});
		return spr;
	}

	/** Estrella de cinco puntas rosa, de `size` de lado (la de la barra de los logros: Airnt no tiene la de texto). */
	public static function star(size:Int):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(size, size, FlxColor.TRANSPARENT, true);
		var points:Array<flixel.math.FlxPoint> = [];
		for (i in 0...10)
		{
			var r:Float = (i % 2 == 0 ? 0.5 : 0.21) * size, a:Float = -Math.PI / 2 + i * Math.PI / 5;
			points.push(flixel.math.FlxPoint.get(size / 2 + Math.cos(a) * r, size / 2 + 0.04 * size + Math.sin(a) * r));
		}
		FlxSpriteUtil.drawPolygon(spr, points, PINK);
		for (p in points) p.put();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}
}
