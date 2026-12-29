package objects.platform;

#if debug
/**
 * Video de un nivel sin ventanas (26/12/2026): `-platform-record <carpeta> <segundos>` guarda 30 fotogramas por segundo (`f00001.jpg`...) con su hora en
 * `horas.txt` y cierra el juego. Se graba desde dentro porque en el escritorio aparte Windows no deja capturar la ventana (backend/SelfShots).
 * El sonido sale de `-recsound`; lo monta tools/platform_check/video.py.
 * `-film <carpeta> <desde> <segundos>` (27/12/2026) graba cualquier pantalla, contando desde que se abre el juego: tools/video/revision.py.
 */
class PlatformRecorder
{
	static var folder:String;
	static var times:sys.io.FileOutput;
	static var count:Int = 0;
	static var last:Float = 0;
	/** El paso del mundo del ultimo fotograma guardado. */
	static var step:Int = -9;
	static var end:Float = 0;
	/** Hasta esa hora no guarda nada (`-film`). */
	static var from:Float = 0;
	/** `-film`: los fotogramas seguidos, sin comprimir y boca abajo (hacer un JPG de cada uno dejaba el juego a 16 por segundo). */
	static var raw:sys.io.FileOutput;
	static var pixels:lime.utils.UInt8Array;
	/** Lo que se apunta junto a la hora: el paso del mundo y donde esta BF, para comparar con tools/platform_check/camera.py. */
	static var where:Void->String;

	public static function start(where:Void->String):Void
	{
		var args:Array<String> = Sys.args();
		var at:Int = args.indexOf('-platform-record');
		if (at < 0 || folder != null) return;
		PlatformRecorder.where = where;
		folder = args[at + 1];
		sys.FileSystem.createDirectory(folder);
		times = sys.io.File.write('$folder/horas.txt', false);
		end = Sys.time() + Std.parseFloat(args[at + 2]);
		// despues de que OpenFL pinte y antes de que la imagen pase a la ventana
		lime.app.Application.current.window.onRender.add(_ -> look(), false, -1000);
	}

	/** `-film`: junto a la hora, el paso (siempre 0), el ms de la cancion y la pantalla. */
	public static function film():Void
	{
		var args:Array<String> = Sys.args();
		var at:Int = args.indexOf('-film');
		if (at < 0 || folder != null) return;
		where = function()
		{
			if (FlxG.state == null) return '0 0 -';
			var sub:String = FlxG.state.subState != null ? '+' + Type.getClassName(Type.getClass(FlxG.state.subState)).split('.').pop() : '';
			return '0 ${Math.fround(Conductor.songPosition)} ${Type.getClassName(Type.getClass(FlxG.state)).split('.').pop()}$sub';
		};
		folder = args[at + 1];
		sys.FileSystem.createDirectory(folder);
		// guardar cada fotograma baja los FPS, y con el paso fijo de flixel el juego iria a camara lenta: el paso, el de verdad
		FlxG.signals.preGameStart.addOnce(function()
		{
			sys.io.File.saveContent('$folder/paso.txt', 'paso fijo al arrancar: ${FlxG.fixedTimestep}, FPS puestos: ${FlxG.updateFramerate}');
			if (!args.contains('-film-fixed')) FlxG.fixedTimestep = false;
		});
		times = sys.io.File.write('$folder/horas.txt', false);
		raw = sys.io.File.write('$folder/todo.raw', true);
		from = Sys.time() + Std.parseFloat(args[at + 2]);
		end = from + Std.parseFloat(args[at + 3]);
		lime.app.Application.current.window.onRender.add(_ -> look(), false, -1000);
	}

	/** Acabar dentro de `seconds` (el nivel ya esta pasado), si no acaba antes. */
	public static function wrap(seconds:Float):Void
		if (folder != null && raw == null) end = Math.min(end, Sys.time() + seconds);

	static function look():Void
	{
		var now:Float = Sys.time();
		if (now >= end)
		{
			if (raw != null) raw.close();
			times.close();
			Sys.exit(0);
		}
		if (now < from || now - last < 1 / 31) return;
		if (raw == null)
		{
			// uno de cada dos pasos, que son los 30 por segundo del video: hacer el JPG es lo que frena el juego, y asi se graba en casi la mitad de tiempo (29/12/2026)
			var here:Int = Std.parseInt(where()) ?? 0;
			if (here == step + 1) return;
			step = here;
		}
		last = now;
		if (raw != null)
		{
			var window:lime.ui.Window = lime.app.Application.current.window;
			var wide:Int = Std.int(window.width * window.scale), high:Int = Std.int(window.height * window.scale);
			if (pixels == null)
			{
				pixels = new lime.utils.UInt8Array(wide * high * 4);
				sys.io.File.saveContent('$folder/medidas.txt', '$wide $high');
			}
			if (pixels.length != wide * high * 4) return; // ha cambiado de tamano: no se graba
			lime.graphics.opengl.GL.readPixels(0, 0, wide, high, lime.graphics.opengl.GL.RGBA, lime.graphics.opengl.GL.UNSIGNED_BYTE, pixels);
			raw.writeFullBytes(pixels.buffer, 0, pixels.length);
			times.writeString('${Math.fround(now * 1000)} ${where()}\n');
			times.flush();
			return;
		}
		var shot:lime.graphics.Image = lime.app.Application.current.window.readPixels();
		var bytes:haxe.io.Bytes = shot.encode(JPEG, 92);
		if (bytes == null) return;
		sys.io.File.saveBytes('$folder/f${StringTools.lpad('${++count}', '0', 5)}.jpg', bytes);
		times.writeString('${Math.fround(now * 1000)} ${where()}\n');
		times.flush();
	}
}
#end
