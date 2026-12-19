package objects;

import flixel.group.FlxGroup;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
 * El fondo de los menus de Hakurei II (portada, Freeplay, menu principal y logros): su shader, shaders/hakurei-menu.frag, a pantalla completa, y
 * un velo negro encima. El reloj del shader y lo oscuro del velo pasan de una pantalla a la siguiente, asi que de la portada al menu y de este a
 * los logros (y al volver) se cambia sin fundido y el fondo sigue donde iba. Sin shaders, el tono del fondo.
 */
class HakureiBackground extends FlxGroup
{
	/** El reloj del shader, comun a todas las pantallas. */
	static var time:Float = 14;
	/** Lo oscuro que estaba el velo en la ultima pantalla (-1, ninguna todavia). */
	static var lastDark:Float = -1;

	/** Lo oscuro que tiene que quedar el velo (0 a 1): llega en unas decimas. */
	public var darkness:Float;

	var dark:FlxSprite;
	var shader:ErrorHandledRuntimeShader;

	/** `seamless`: se viene de otra pantalla con este fondo, y el velo empieza como estaba alli. */
	public function new(darkness:Float, seamless:Bool = false)
	{
		super();
		this.darkness = darkness;

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE);
		bg.scrollFactor.set();
		bg.flipY = true;
		shader = load('hakurei-menu');
		if (shader != null)
		{
			bg.shader = shader;
			shader.setFloat('iTime', time);
		}
		else bg.color = 0xFF2A0520; // sin shaders: el tono del fondo
		add(bg);

		dark = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		dark.scrollFactor.set();
		dark.alpha = seamless && lastDark >= 0 ? lastDark : darkness;
		add(dark);
	}

	/** Pone el velo de golpe (la intro lo lleva a ritmo con la musica). */
	public function put(darkness:Float)
		this.darkness = dark.alpha = darkness;

	override function update(elapsed:Float)
	{
		time += elapsed;
		if (shader != null) shader.setFloat('iTime', time);
		dark.alpha = FlxMath.lerp(darkness, dark.alpha, Math.exp(-elapsed * 9));
		lastDark = dark.alpha;
		super.update(elapsed);
	}

	/** Un shader de shaders/<nombre>.frag (null si los shaders estan desactivados o no esta el archivo). */
	public static function load(name:String):ErrorHandledRuntimeShader
	{
		if (!ClientPrefs.data.shaders) return null;
		#if sys
		var path:String = Paths.getSharedPath('shaders/$name.frag');
		if (!FileSystem.exists(path)) return null;
		try
		{
			return new ErrorHandledRuntimeShader(name, File.getContent(path), null);
		}
		catch (e:Dynamic)
		{
			trace('No se pudo cargar el shader $name: $e');
			return null;
		}
		#else
		return null;
		#end
	}
}
