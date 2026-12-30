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
 * se para sin foco. El orden, siempre (25/12/2026): primero fuera de la pantalla completa, se comprueba que la ventana ya lo esta y entonces se abre.
 * Al cerrar el juego se cierra con el (el usuario, 25/12/2026): lo mira el programa, y ademas se le avisa.
 * Solo existe mientras hace falta (el usuario, 26/12/2026): el juego pone dos mutex. Con WANTED el programa puede abrirse y seguir abierto; sin el, abrirlo a
 * mano da un error y el que estuviera abierto se cierra solo. Con HELD (algo se esta esperando de el) no se deja cerrar. Al cerrarse el juego se van todos.
 * Desde el 29/12/2026 (el usuario: que la tienda sirva tambien para explicar los objetos) hay un tercero, GUIDE: acabada la primera sesion con Raymond, abrirlo
 * a mano con el juego abierto ensena la guia de objetos (backend/ItemGuide) y se queda hasta que el jugador lo cierre o se cierre el juego. El que abre el
 * juego no lo mira: se sigue cerrando solo en cuanto no hace falta.
 * Si no puede abrirse (sin WebView2, o porque un antivirus lo aparta), la misma pagina se abre en el navegador y todo se puede seguir desde el juego.
 */
class OfferingBox
{
	public static inline final EXE:String = 'OfferingBox.exe';
	static inline final INSIDE:String = 'offering_box';
	static inline final MUTEX:String = 'FNF2026_OfferingBox'; // el de tools/offering_box/OfferingBox.cpp
	static inline final WANTED:String = 'FNF2026_OfferingBox_Wanted'; // los dos, tambien en OfferingBox.cpp
	static inline final HELD:String = 'FNF2026_OfferingBox_Held';
	static inline final GUIDE:String = 'FNF2026_OfferingBox_Guide';
	/** Lo que tarda en saberse si se ha abierto. */
	static inline final START_TIME:Float = 4;
	/** Lo mas que se espera a que la ventana salga de pantalla completa (si Windows no contestara, no se queda sin abrir). */
	static inline final WAIT_LIMIT:Float = 3;

	/** Lo que queda por hacer en cuanto el juego este en ventana: abrirlo, o ponerlo delante. */
	static var waiting:Void->Void = null;
	static var waitedSince:Float = 0;
	static var framesInWindow:Int = 0;

	static var launchedAt:Float = -100;
	static var clock:Float = 0;
	static var polledAt:Float = 0;
	static var readAt:Int = 0;
	/** Su ventana esta abierta (se mira dos veces por segundo). */
	public static var up(default, null):Bool = false;
	/** La pantalla de ahora lo ha abierto, y la que se ha quedado esperando algo de el: se olvida al salir de ella. */
	static var asked:Bool = false;
	static var waitedOn:Bool = false;

	/** Las pruebas solo lo abren con -box. */
	static inline function allowed():Bool
		return !Main.isTestRun() || Sys.args().contains('-box');

	static inline function now():Float
		return haxe.Timer.stamp();

	/**
	 * Hace falta: lo ha abierto esta pantalla, Raymond esta pidiendo la key card, o el TASK KILLER esta a medias (sus notas mandan abrirlo a mano
	 * para llegar a los candados).
	 */
	static function wanted():Bool
		return asked || waitedOn || Raymond.phase == Raymond.SHOP || TaskKiller.started() && !TaskKiller.done();

	/** Algo se esta esperando de el: el codigo, el anillo de Gaster o la key card. */
	static function held():Bool
		return waitedOn || Raymond.phase == Raymond.SHOP && Std.isOfType(FlxG.state, RaymondState);

	static function signal()
	{
		if (!allowed()) return; // una prueba sin -box no toca el que pueda tener abierto el jugador
		Native.holdMutex(WANTED, wanted());
		Native.holdMutex(HELD, held());
		Native.holdMutex(GUIDE, ItemGuide.ready());
	}

	/** La pantalla se queda esperando algo de el (o deja de esperar): mientras, no se deja cerrar. */
	public static function hold(on:Bool = true)
	{
		waitedOn = on;
		signal();
	}

	/** Ya no hace falta: se cierra. */
	public static function close()
	{
		asked = waitedOn = false;
		waiting = null;
		send('quit');
		signal();
	}

	static inline function path(name:String):String
		return Path.join([Raymond.place(), INSIDE, name]);

	/** Main, al arrancar. */
	public static function boot()
	{
		#if sys
		// si la partida ha avanzado desde la ultima vez (o es de antes del programa), sus paginas al dia
		if (!Main.isTestRun() && (FileSystem.exists(path('shop.html')) || TaskKiller.started()) && FlxG.save.data.offeringBox != stamp()) write();
		try readAt = FileSystem.exists(path('out.txt')) ? File.getContent(path('out.txt')).length : 0 catch (e:Dynamic) {} // lo que dijo la otra vez ya no cuenta
		#end
		FlxG.signals.preUpdate.add(watch);
		// lo abierto en una pantalla no pasa a la siguiente (la intro, despues de la primera sesion): el programa se cierra solo
		FlxG.signals.preStateSwitch.add(function()
		{
			asked = waitedOn = false;
			waiting = null;
			signal();
			refresh();
		});
		// abierto con doble clic no sabe de que juego es: se le dice
		FlxG.stage.window.onClose.add(function() if (up) send('quit'));
		lime.app.Application.current.onExit.add(function(_) if (up) send('quit'));
	}

	static function watch()
	{
		if (waiting != null) openWhenInWindow();
		clock += FlxG.elapsed;
		if (clock < 0.4) return;
		clock = 0;
		signal();
		var there:Bool = allowed() && alive();
		if (there) FlxG.autoPause = false; // si no, al mirar el programa el juego se quedaria parado
		// lo que diga la pagina cuando no la espera ninguna pantalla: ha probado el codigo en ella y ha visto como falla
		if (there && !waitedOn && poll().contains('fooled')) PlayerActs.fooled();
		// en ventana mientras se abre y mientras esta abierto (tambien si lo abre el jugador con doble clic)
		if (there || waiting != null) ScreenGrip.release('box');
		else ScreenGrip.take('box');
		if (there == up) return;
		up = there;
		if (up) refresh(); // abierto a mano: que la guia lleve lo de ahora mismo
		#if debug
		SelfShots.note('caja: ${up ? 'abierta' : 'cerrada'}, se necesita ${wanted()}, no se deja cerrar ${held()}');
		#end
		if (!up && !Std.isOfType(FlxG.state, RaymondState)) FlxG.autoPause = ClientPrefs.data.autoPause && !Main.isTestRun();
	}

	/** Con el juego ya en ventana dos fotogramas seguidos, lo que esperaba a eso. */
	static function openWhenInWindow()
	{
		framesInWindow = ScreenGrip.inWindow() ? framesInWindow + 1 : 0;
		if (framesInWindow < 2 && now() - waitedSince < WAIT_LIMIT) return;
		var run:Void->Void = waiting;
		waiting = null;
		run();
	}

	/** Sale de la pantalla completa y deja eso para cuando la ventana ya lo este. */
	static function afterWindow(run:Void->Void)
	{
		ScreenGrip.release('box');
		waiting = run;
		waitedSince = now();
		framesInWindow = 0;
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

	/** Los datos de la guia la ultima vez que se miro. */
	static var told:String = null;

	/** La guia de objetos, la de mecanicas y los dibujos de MariSAD, al dia: si se ha conocido algo desde que se escribio la pagina, se escribe otra vez y se le dice a la que este abierta. */
	static function refresh()
	{
		#if sys
		if (!allowed() || !ItemGuide.ready() || !FileSystem.exists(path('shop.html'))) return; // si ha tirado la carpeta, no se le devuelve por esto
		try
		{
			var now:String = '${ItemGuide.json()}|${MechanicsGuide.known()}|${DrawingGallery.on()}';
			if (now == told) return;
			told = now;
			var page:String = Raymond.shopPage();
			if (File.getContent(path('shop.html')) == page) return;
			File.saveContent(path('shop.html'), page);
			if (up) send('items');
		}
		catch (e:Dynamic) trace('No se pudo poner al dia la guia de objetos: $e');
		#end
	}

	/** Con que version de la historia se escribieron las paginas. */
	static function stamp():String
		return '5|${Raymond.phase >= Raymond.SCARED}|${TaskKiller.version()}'; // el primer numero sube al cambiar el programa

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

	/**
	 * Lo abre en esa pagina («shop», «shop#shutdown», «locks#l8»...) o, si ya esta, lo lleva a ella. Se abre en cuanto el juego esta en ventana (`launch`); si no
	 * puede, la pagina va al navegador. false: es una prueba y no se hace nada.
	 */
	public static function open(page:String):Bool
	{
		#if sys
		write();
		// las pruebas sin -box no lo abren, pero con -grip hacen todo lo de la pantalla (y lo apuntan)
		if (!allowed() && !Sys.args().contains('-grip')) return false;
		asked = true;
		signal();
		if (Native.hasMutex(MUTEX))
		{
			send('page $page');
			afterWindow(function()
			{
				Native.allowFront();
				send('front');
			});
			return true;
		}
		try
		{
			if (waiting == null) for (name in ['in.txt', 'out.txt']) File.saveContent(path(name), '');
			readAt = 0;
		}
		catch (e:Dynamic) trace('No se pudo preparar $EXE');
		launchedAt = now(); // ya cuenta como abriendose: lo que se le mande a partir de aqui le espera
		afterWindow(launch.bind(page));
		return true;
		#else
		return false;
		#end
	}

	/** El juego ya esta en ventana: ahora si. */
	static function launch(page:String)
	{
		#if sys
		#if debug
		SelfShots.note('caja: se abre «$page», pantalla completa ${FlxG.fullscreen}, con barra de titulo ${Native.hasCaption()}, a los ${Std.int((now() - waitedSince) * 1000)} ms');
		#end
		if (!allowed() || !wanted()) // una prueba de la pantalla (-grip): hasta aqui. O ya se ha salido de donde hacia falta
		{
			launchedAt = -100;
			return;
		}
		try
		{
			FlxG.autoPause = false; // el programa se pone delante: que el juego no se pare
			Native.allowFront();
			var folder:String = FileSystem.absolutePath(Raymond.place()).replace('/', '\\');
			if (FileSystem.exists('$folder\\$EXE') && Native.launch('$folder\\$EXE', folder, '"$folder" ${Native.pid()} $page'))
			{
				launchedAt = now();
				return;
			}
			Native.openFile('$folder\\$INSIDE\\${page.split('#')[0]}.html');
		}
		catch (e:Dynamic) trace('No se pudo abrir $EXE');
		launchedAt = -100;
		#end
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
