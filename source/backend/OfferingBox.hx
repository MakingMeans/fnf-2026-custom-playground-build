package backend;

import haxe.io.Path;
import states.RaymondState;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
 * El programa de Raymond (el usuario, 25/12/2026; docs/specs/offering-box.md): su tienda y los ocho candados del TASK KILLER, en un exe de verdad que se deja
 * en `VERY_IMPORTANT_STUFF`. Se escribe en C++ (tools/offering_box) y habla con el juego por dos archivos de `offering_box/`: `in.txt` (del juego a la
 * pagina) y `out.txt` (al reves), un mensaje por linea. Nada sale del PC. Mientras esta abierto, el juego va en ventana (tambien en mitad de una cancion) y no
 * se para sin foco; al cerrar el juego se cierra con el (el usuario, 25/12/2026): lo mira el programa, y ademas se le avisa.
 * Si no puede abrirse (sin WebView2, o porque un antivirus lo aparta), la misma pagina se abre en el navegador y todo se puede seguir desde el juego.
 */
class OfferingBox
{
	public static inline final EXE:String = 'OfferingBox.exe';
	static inline final INSIDE:String = 'offering_box';
	static inline final MUTEX:String = 'FNF2026_OfferingBox'; // el de tools/offering_box/OfferingBox.cpp
	/** Lo que tarda en saberse si se ha abierto. */
	static inline final START_TIME:Float = 4;

	static var launchedAt:Float = -100;
	static var clock:Float = 0;
	static var polledAt:Float = 0;
	static var readAt:Int = 0;
	/** Su ventana esta abierta (se mira dos veces por segundo). */
	public static var up(default, null):Bool = false;

	/** Las pruebas solo lo abren con -box. */
	static inline function allowed():Bool
		return !Main.isTestRun() || Sys.args().contains('-box');

	static inline function now():Float
		return haxe.Timer.stamp();

	static inline function path(name:String):String
		return Path.join([Raymond.place(), INSIDE, name]);

	/** Main, al arrancar. */
	public static function boot()
	{
		#if sys
		// si la partida ha avanzado desde la ultima vez (o es de antes del programa), sus paginas al dia
		if (!Main.isTestRun() && (FileSystem.exists(path('shop.html')) || TaskKiller.started()) && FlxG.save.data.offeringBox != stamp()) write();
		#end
		FlxG.signals.preUpdate.add(watch);
		// abierto con doble clic no sabe de que juego es: se le dice
		FlxG.stage.window.onClose.add(function() if (up) send('quit'));
		lime.app.Application.current.onExit.add(function(_) if (up) send('quit'));
	}

	static function watch()
	{
		clock += FlxG.elapsed;
		if (clock < 0.4) return;
		clock = 0;
		var there:Bool = allowed() && alive();
		if (there) FlxG.autoPause = false; // si no, al mirar el programa el juego se quedaria parado
		if (there == up) return;
		up = there;
		if (up) ScreenGrip.release('box');
		else
		{
			ScreenGrip.take('box');
			if (!Std.isOfType(FlxG.state, RaymondState)) FlxG.autoPause = ClientPrefs.data.autoPause && !Main.isTestRun();
		}
	}

	/** Esta abierto (o abriendose). */
	public static function alive():Bool
		return Native.hasMutex(MUTEX) || now() - launchedAt < START_TIME && launchedAt > 0;

	/** El programa sigue en su carpeta (true si nunca se llego a dejar). */
	public static function installed():Bool
	{
		#if sys
		return FlxG.save.data.offeringBox == null || FileSystem.exists(Path.join([Raymond.place(), EXE]));
		#else
		return true;
		#end
	}

	/** Con que version de la historia se escribieron las paginas. */
	static function stamp():String
		return '1|${Raymond.phase >= Raymond.SCARED}|${TaskKiller.version()}';

	/** Deja el programa y sus dos paginas en su carpeta. */
	public static function write()
	{
		#if sys
		Raymond.leave('$INSIDE/shop.html', Raymond.shopPage());
		var locks:String = TaskKiller.page();
		if (locks != null) Raymond.leave('$INSIDE/locks.html', locks);
		for (old in ['offering_box.html', 'eight_locks.html']) Raymond.drop(old); // las de antes del programa
		FlxG.save.data.offeringBox = stamp();
		try
		{
			var from:String = Paths.getPath('data/raymond/$EXE', BINARY), to:String = Path.join([Raymond.place(), EXE]);
			if (!FileSystem.exists(to) || File.getBytes(to).compare(File.getBytes(from)) != 0) File.copy(from, to); // el tamano no basta: va de 512 en 512
		}
		catch (e:Dynamic) trace('No se pudo copiar $EXE (abierto, o apartado por un antivirus)');
		#end
	}

	/** Lo abre en esa pagina («shop», «shop#shutdown», «locks#l8»...) o, si ya esta, lo lleva a ella. false: ha tenido que ser en el navegador (o es una prueba). */
	public static function open(page:String):Bool
	{
		#if sys
		write();
		if (!allowed()) return false;
		Native.allowFront();
		if (Native.hasMutex(MUTEX))
		{
			send('page $page');
			send('front');
			return true;
		}
		try
		{
			for (name in ['in.txt', 'out.txt']) File.saveContent(path(name), '');
			readAt = 0;
			var folder:String = FileSystem.absolutePath(Raymond.place()).replace('/', '\\');
			if (FileSystem.exists('$folder\\$EXE') && Native.launch('$folder\\$EXE', folder, '"$folder" ${Native.pid()} $page'))
			{
				launchedAt = now();
				return true;
			}
			Native.openFile('$folder\\$INSIDE\\${page.split('#')[0]}.html');
		}
		catch (e:Dynamic) trace('No se pudo abrir $EXE');
		#end
		return false;
	}

	/** Un mensaje para la pagina: espera a que este lista. */
	public static function send(message:String)
	{
		#if sys
		if (!alive()) return;
		try
		{
			var out = File.append(path('in.txt'), true);
			out.writeString(message + '\n');
			out.close();
		}
		catch (e:Dynamic) {}
		#end
	}

	/** Lo que ha dicho desde la ultima vez. */
	public static function poll():Array<String>
	{
		#if sys
		if (now() - polledAt < 0.1 || launchedAt < 0 && !up) return [];
		polledAt = now();
		try
		{
			var text:String = File.getContent(path('out.txt'));
			var end:Int = text.lastIndexOf('\n') + 1;
			if (end < readAt) readAt = 0;
			if (end == readAt) return [];
			var fresh:String = text.substring(readAt, end);
			readAt = end;
			return [for (line in fresh.split('\n')) if (line != '') line];
		}
		catch (e:Dynamic) {}
		#end
		return [];
	}
}
