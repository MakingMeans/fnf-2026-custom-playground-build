package backend;

#if debug
/**
 * La camara de los beta testers (26/12/2026, docs/guides/testing.md): `-beta-film <carpeta>`, con `-beta`. Mientras graba, la partida va a velocidad normal; el
 * resto, a la de `-beta-speed`. Cada toma es una carpeta con sus fotogramas (`f00001.jpg`...), su hora (`horas.txt`), lo que sonaba (`sonidos.txt`, SoundLog)
 * y sus rotulos (`rotulos.txt`). La lista, en `tomas.txt`. Lo monta tools/video/partida.py.
 *
 * Graba desde dentro (como objects/platform/PlatformRecorder): en el escritorio aparte Windows no deja capturar la ventana.
 */
class BetaFilm
{
	public static var on(default, null):Bool = false;
	/** Hay una toma en marcha. */
	public static var rolling(get, never):Bool;

	static inline function get_rolling():Bool return folder != null;

	static var root:String;
	static var folder:String;
	static var times:sys.io.FileOutput;
	static var frames:Int = 0;
	static var last:Float = 0;
	static var until:Float = 0;
	static var born:Float = 0;
	/** Lo mas que puede durar la toma, aunque se siga pidiendo mas. */
	static var most:Float = 0;
	static var count:Int = 0;
	/** Segundos grabados en total. */
	public static var total(default, null):Float = 0;

	public static function start():Void
	{
		var at:Int = Sys.args().indexOf('-beta-film');
		if (at < 0 || root != null) return;
		on = true;
		root = Sys.args()[at + 1];
		sys.FileSystem.createDirectory(root);
		while (sys.FileSystem.exists('$root/${name(count + 1)}')) count++; // sigue donde lo dejo la sesion de antes
		lime.app.Application.current.window.onRender.add(_ -> look(), false, -1000);
	}

	static inline function name(n:Int):String
		return StringTools.lpad('$n', '0', 4);

	/**
	 * Graba `seconds` segundos mas desde ahora, con ese rotulo. Si ya hay una toma, sigue en ella (hasta `max` segundos en total).
	 * `kind`: de que es ('mapa', 'cancion', 'raymond'...), para elegir al montar.
	 */
	public static function take(kind:String, text:String, seconds:Float, max:Float = 40):Void
	{
		if (!on) return;
		var now:Float = Sys.time();
		if (Main.fpsVar != null) Main.fpsVar.visible = false;
		if (folder == null)
		{
			count++;
			what = kind;
			folder = '$root/${name(count)}';
			sys.FileSystem.createDirectory(folder);
			times = sys.io.File.write('$folder/horas.txt', false);
			SoundLog.open('$folder/sonidos.txt');
			frames = 0;
			born = now;
			until = 0;
			most = 0;
			line('$root/tomas.txt', '${name(count)}\t$kind\t$text');
			line('$folder/rotulos.txt', '${Math.fround(now * 1000)}\t$text');
			lastText = text;
		}
		else say(text);
		most = Math.max(most, born + max);
		until = Math.min(Math.max(until, now + seconds), most);
	}

	static var lastText:String;
	/** De que es la toma en marcha. */
	public static var what(default, null):String = '';

	/** Se acaba ya, en ese rato: viene un fundido a negro. */
	public static function soon(seconds:Float):Void
		if (folder != null) until = Math.min(until, Sys.time() + seconds);

	/** Cambia el rotulo de la toma en marcha. */
	public static function say(text:String):Void
	{
		if (folder == null || text == null || text == lastText) return;
		lastText = text;
		line('$folder/rotulos.txt', '${Math.fround(Sys.time() * 1000)}\t$text');
	}

	/** Un cartel entre dos tomas: lo que pasa fuera del juego y no se puede grabar. */
	public static function card(title:String, text:String):Void
	{
		if (!on) return;
		cut();
		line('$root/tomas.txt', '-\tcartel\t$title\t${text.split('\n').join(' / ')}');
	}

	public static function cut():Void
	{
		if (folder == null) return;
		total += Sys.time() - born;
		times.close();
		SoundLog.close();
		line('$root/tomas.txt', '=\t${name(count)}\t$frames\t${Math.round((Sys.time() - born) * 10) / 10}');
		folder = null;
	}

	static function line(path:String, text:String):Void
	{
		var out = sys.io.File.append(path, false);
		out.writeString(text + '\n');
		out.close();
	}

	static var photos:Map<String, Bool> = [];
	static var waiting:Array<{name:String, at:Float}> = [];

	/** Una foto suelta de esa pantalla, la primera vez que sale en esta sesion: para revisar la interfaz. */
	public static function photo(name:String, after:Float = 1.4):Void
	{
		if (!on || photos.exists(name)) return;
		photos.set(name, true);
		waiting.push({name: name, at: Sys.time() + after});
	}

	static function look():Void
	{
		var now:Float = Sys.time();
		if (waiting.length > 0 && now >= waiting[0].at)
		{
			var one = waiting.shift();
			sys.FileSystem.createDirectory('$root/fotos');
			var bytes = lime.app.Application.current.window.readPixels().encode(JPEG, 92);
			var path:String = '$root/fotos/${one.name}.jpg';
			if (bytes != null && !sys.FileSystem.exists(path)) sys.io.File.saveBytes(path, bytes);
		}
		if (folder == null) return;
		if (now >= until)
		{
			cut();
			return;
		}
		if (now - last < 1 / 31) return;
		last = now;
		var bytes:haxe.io.Bytes = lime.app.Application.current.window.readPixels().encode(JPEG, 88);
		if (bytes == null) return;
		sys.io.File.saveBytes('$folder/f${StringTools.lpad('${++frames}', '0', 5)}.jpg', bytes);
		times.writeString('${Math.fround(now * 1000)}\n');
		times.flush();
	}
}
#end
