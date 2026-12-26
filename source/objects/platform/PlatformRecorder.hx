package objects.platform;

#if debug
/**
 * Video de un nivel sin ventanas (26/12/2026): `-platform-record <carpeta> <segundos>` guarda 30 fotogramas por segundo (`f00001.jpg`...) con su hora en
 * `horas.txt` y cierra el juego. Se graba desde dentro porque en el escritorio aparte Windows no deja capturar la ventana (backend/SelfShots).
 * El sonido sale de `-recsound`; lo monta tools/platform_check/video.py.
 */
class PlatformRecorder
{
	static var folder:String;
	static var times:sys.io.FileOutput;
	static var count:Int = 0;
	static var last:Float = 0;
	static var end:Float = 0;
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

	/** Acabar dentro de `seconds` (el nivel ya esta pasado), si no acaba antes. */
	public static function wrap(seconds:Float):Void
		if (folder != null) end = Math.min(end, Sys.time() + seconds);

	static function look():Void
	{
		var now:Float = Sys.time();
		if (now >= end)
		{
			times.close();
			Sys.exit(0);
		}
		if (now - last < 1 / 31) return;
		last = now;
		var shot:lime.graphics.Image = lime.app.Application.current.window.readPixels();
		var bytes:haxe.io.Bytes = shot.encode(JPEG, 92);
		if (bytes == null) return;
		sys.io.File.saveBytes('$folder/f${StringTools.lpad('${++count}', '0', 5)}.jpg', bytes);
		times.writeString('${Math.fround(now * 1000)} ${where()}\n');
		times.flush();
	}
}
#end
