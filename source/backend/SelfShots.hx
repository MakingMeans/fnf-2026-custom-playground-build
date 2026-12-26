package backend;

#if debug
/**
 * El juego se hace fotos a si mismo (25/12/2026): `-selfshots <carpeta/nombre> -selfshots-at <s,s,s>` deja `nombre-<s>.png` en cada segundo desde que arranca.
 * `-selfshots-size 1920x1080`: con la ventana de ese tamano, como a pantalla completa (ahi un punto del mapa son 4,5 pixeles y salen fallos que a 1280x720 no).
 * `-selfshots-song`: los segundos son los de la cancion, para comparar con un video del mod.
 * Es para las pruebas en un escritorio aparte (.claude/lineas/oculta.ps1), que ni se ven ni quitan el foco: alli Windows no deja capturar la ventana por fuera.
 */
class SelfShots
{
	static var path:String;
	static var times:Array<String>;
	static var from:Float;
	/** `-selfshots-song`: los segundos son los de la cancion, no los del reloj. */
	static var bySong:Bool;

	public static function start():Void
	{
		var args:Array<String> = Sys.args();
		var at:Int = args.indexOf('-selfshots');
		var when:Int = args.indexOf('-selfshots-at');
		if (at < 0 || when < 0) return;
		path = args[at + 1];
		times = args[when + 1].split(',');
		from = Sys.time();
		bySong = args.contains('-selfshots-song');
		// despues de que OpenFL pinte (prioridad mas baja) y antes de que la imagen pase a la ventana
		var window = lime.app.Application.current.window;
		var size:Int = args.indexOf('-selfshots-size');
		if (size > -1 && window != null)
		{
			var side:Array<String> = args[size + 1].split('x');
			window.resize(Std.parseInt(side[0]), Std.parseInt(side[1]));
		}
		note('empieza: ${window == null ? 'sin ventana' : '${window.context.type} ${window.width}x${window.height}'}');
		window.onRender.add(_ -> look(), false, -1000);
	}

	static function now():Float
	{
		if (!bySong) return Sys.time() - from;
		var play = states.PlayState.instance;
		return play == null || play.startingSong ? -1 : Conductor.songPosition / 1000;
	}

	static function look():Void
	{
		if (times.length < 1 || now() < Std.parseFloat(times[0])) return;
		var name:String = times.shift();
		try
		{
			var shot:lime.graphics.Image = lime.app.Application.current.window.readPixels();
			var bytes:haxe.io.Bytes = shot.encode(PNG);
			note('$name: ${shot.width}x${shot.height}, ${bytes == null ? 'sin PNG' : '${bytes.length} bytes'}');
			if (bytes != null) sys.io.File.saveBytes('$path-$name.png', bytes);
		}
		catch (e:Dynamic) note('$name: $e');
	}

	/** Donde ha fallado, si `what` falla (antes de que el juego este montado, nadie mas lo dice). */
	public static function watch<T>(what:Void->T):T
	{
		try return what()
		catch (e:haxe.Exception)
		{
			if (path != null) note('${e.message}${haxe.CallStack.toString(e.stack)}');
			throw e;
		}
	}

	/** En `<carpeta/nombre>.txt`, por si no salen. */
	public static function note(text:String):Void
	{
		if (path == null) return;
		var old:String = sys.FileSystem.exists('$path.txt') ? sys.io.File.getContent('$path.txt') : '';
		sys.io.File.saveContent('$path.txt', '$old$text\n');
	}
}
#end
