package backend;

import haxe.Int32;
import haxe.io.Path;
import states.RaymondState;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

/** Una frase de Raymond (data/raymond/script.json): la cara, el texto, el tono ('', 'laugh' o 'creepy') y lo que pasa al empezarla. */
typedef RaymondLine =
{
	var face:String;
	var text:String;
	var tone:String;
	var act:String;
}

/**
 * Raymond, lo que no se ve (24/12/2026): por donde va su historia en la partida, lo que sabe del PC, los archivos que deja, su tienda
 * y el cambio de titulo e icono. Las escenas estan en states/RaymondState y la historia, en docs/specs/raymond.md.
 *
 * Todo pasa en este PC: no se envia nada a ningun sitio. La tarjeta es inventada (empieza por 0000 y no cumple Luhn) y solo se escribe
 * en `Documentos/VERY_IMPORTANT_STUFF` y en la carpeta de datos del juego. El nombre del usuario de Windows no sale de la partida.
 * En la historia ella **no** sabe los numeros: el txt es un archivo protegido que no puede leer, y los consigue cuando se escriben en su pagina
 * (la key card buena solo sale con los datos buenos). Las charlas de los castillos estan en backend/RaymondCastles.
 */
class Raymond
{
	/** Por donde va la primera sesion (`raymondPhase`). */
	public static inline final NONE:Int = 0; // no ha salido
	public static inline final MET:Int = 1; // se ha presentado; falta el nombre
	public static inline final SHOP:Int = 2; // pide la key card
	public static inline final BET:Int = 3; // key card aceptada; la apuesta
	public static inline final SONG:Int = 4; // jugando la primera cancion, que se puede ganar
	public static inline final WON:Int = 5; // ganada; el todo o nada
	public static inline final LAST_SONG:Int = 6; // jugando Killbind, que no
	public static inline final LOST:Int = 7; // perdida; se rie
	public static inline final SCARED:Int = 8; // ya paso el susto: titulo e icono nuevos; falta que hable a oscuras
	public static inline final DONE:Int = 9; // acabada

	/** Las dos canciones de la apuesta, las dos de Evil B01-K1LL3R y en su orden (el usuario, 24/12/2026). */
	static inline final FIRST_SONG:String = 'tr-bk';
	static inline final FINAL_SONG:String = 'killbind';
	public static inline final TITLE:String = 'FNF 2027 Raymonds Revenge';
	static inline final FOLDER:String = 'VERY_IMPORTANT_STUFF';
	static inline final CARD_FILE:String = 'your_card_info.txt';
	static inline final SHOP_FILE:String = 'offering_box.html';
	/** Las letras de la key card y del codigo: sin I, O, 0 ni 1. La pagina usa las mismas. */
	static inline final ABC:String = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
	/** Nombres de cuenta que no son de nadie. */
	static final GENERIC:Array<String> = ['', 'user', 'usuario', 'admin', 'administrator', 'administrador', 'owner', 'pc', 'windows', 'guest', 'invitado', 'default'];

	/** Una de sus dos canciones se esta jugando dentro de su historia: sin salir, sin botplay ni modificadores. */
	public static var playing:Bool = false;
	/** Dias enteros desde la vez anterior que se abrio el juego. */
	static var daysAway:Int = 0;
	/** Prueba (-raymond-swap): el cambio de icono de verdad, sobre el exe de debug. */
	static final SWAP_TEST:Bool = #if debug Sys.args().contains('-raymond-swap') #else false #end;
	/** Lo ultimo que ha contestado a si juega con las flechas hacia arriba o hacia abajo. */
	public static var scroll:String = '';
	/** Ya ha salido (o se ha decidido que no) desde que se abrio el juego. */
	static var booted:Bool = false;

	#if debug
	/** Pruebas (-raymond <escena>, -raymond-type <texto>, -raymond-pc <nombre>): ver Main. */
	public static var debugScene:String = null;
	/** Prueba (-raymond-bot): sus canciones, en botplay. */
	public static final BOT:Bool = Sys.args().contains('-raymond-bot');
	public static var debugType:String = null;
	public static var debugPC:String = null;
	public static var debugAt:Float = 0;
	#end

	// ------------------------------------------------------------------ la partida

	public static var phase(get, set):Int;

	static function get_phase():Int
		return FlxG.save.data == null || FlxG.save.data.raymondPhase == null ? NONE : FlxG.save.data.raymondPhase;

	static function set_phase(value:Int):Int
	{
		FlxG.save.data.raymondPhase = value;
		FlxG.save.flush();
		return value;
	}

	/** Desde el susto, el juego se llama de otra manera. */
	public static var renamed(get, never):Bool;

	static function get_renamed():Bool
		return phase >= SCARED;

	/** El nombre que le dijo el jugador. */
	public static var player(get, set):String;

	static function get_player():String
		return FlxG.save.data.raymondName == null ? 'you' : FlxG.save.data.raymondName;

	static function set_player(value:String):String
	{
		FlxG.save.data.raymondName = value;
		FlxG.save.flush();
		return value;
	}

	/** Gano la primera cancion sin fallar ninguna nota. */
	public static var perfect(get, never):Bool;

	static function get_perfect():Bool
		return FlxG.save.data.raymondPerfect == true;

	/** Suma uno a un contador de la partida y lo devuelve: `raymondWrong` (key cards falladas) y `raymondTries` (muertes en sus canciones). */
	public static function count(name:String):Int
	{
		var value:Int = counted(name) + 1;
		Reflect.setField(FlxG.save.data, name, value);
		FlxG.save.flush();
		return value;
	}

	static function counted(name:String):Int
	{
		var value:Null<Int> = Reflect.field(FlxG.save.data, name);
		return value == null ? 0 : value;
	}

	/** Si hay que empezar por ella en vez de por la intro: la primera sesion, a medias o sin empezar, o una visita. */
	public static function due():Bool
	{
		if (booted) return false;
		booted = true;
		#if debug
		if (debugScene != null) return true;
		#end
		if (Main.isTestRun()) return false;
		if (RaymondFinale.interrupted) return true; // se cerro el juego en medio de su final
		if (RaymondFinale.ended) return false; // ya no esta
		return phase == NONE ? !hasStory() : phase < DONE || RaymondCastles.pending != null || visitDue();
	}

	/** La escena con la que empieza al abrir el juego. */
	public static function firstScene():String
	{
		#if debug
		if (debugScene != null) return debugScene;
		#end
		if (RaymondFinale.interrupted) return RaymondFinale.step;
		return switch (phase)
		{
			case NONE: 'start';
			case LOST: 'lost';
			case SCARED: 'after';
			case DONE: RaymondCastles.pending != null ? 'castle' : 'visit';
			default: 'closed';
		}
	}

	/** Una partida con el modo historia ya empezado no pasa por la primera sesion. */
	static function hasStory():Bool
	{
		var data:Dynamic = FlxG.save.data;
		var progress:Map<String, Bool> = data.overworldProgress;
		if (progress != null) for (key in progress.keys()) return true;
		return data.overworldXP != null && data.overworldXP > 0 || Cards.owned().length > 0;
	}

	static function visitDue():Bool
		return daysAway >= 3 || FlxG.random.bool(25);

	/** Lo que dice en una visita: los dias sin abrir el juego, la hora o, casi siempre, una de las demas (nunca la de la vez anterior). */
	public static function visitLines():Array<RaymondLine>
	{
		if (daysAway >= 3) return lines('visit_days');
		if (Date.now().getHours() < 5 && FlxG.random.bool(50)) return lines('visit_night');
		var all:Array<RaymondLine> = lines('visits');
		var last:Null<Int> = FlxG.save.data.raymondVisit;
		var pick:Int = FlxG.random.int(0, all.length - 1, last == null ? [] : [last]);
		FlxG.save.data.raymondVisit = pick;
		FlxG.save.flush();
		return [all[pick]];
	}

	// ------------------------------------------------------------------ lo que dice

	static var script:Dynamic = null;

	/** Las frases de esa escena de data/raymond/script.json; ninguna si no la tiene. */
	public static function lines(name:String):Array<RaymondLine>
	{
		if (script == null) script = haxe.Json.parse(Paths.getTextFromFile('data/raymond/script.json'));
		var list:Array<Dynamic> = Reflect.field(script, name) ?? [];
		return [
			for (entry in list)
			{
				var bits:Array<String> = Std.isOfType(entry, String) ? ['', entry] : entry;
				{face: bits[0], text: bits[1], tone: bits.length > 2 ? bits[2] : '', act: bits.length > 3 ? bits[3] : ''};
			}
		];
	}

	/** Lo que dice en el game over de sus canciones: las primeras en orden y, despues, al azar. */
	public static function gameOverLine(tries:Int):String
	{
		var first:Array<RaymondLine> = lines('game_over');
		if (tries <= first.length) return fill(first[tries - 1].text);
		var pool:Array<RaymondLine> = lines('game_over_random').filter(line -> pcName() != '' || line.text.indexOf('{PCNAME}') < 0);
		return fill(FlxG.random.getObject(pool).text);
	}

	/** Lo que va en cada hueco `{NOMBRE}` de una frase. Solo se mira el que sale: contar castillos lee los catorce mundos. */
	static final BLANKS:Map<String, Void->String> = [
		'PLAYER' => () -> player,
		'PCNAME' => () -> pcName() == '' ? player : pcName(),
		'TIME' => time,
		'RAM' => ram,
		'TRIES' => () -> '${counted('raymondTries')}',
		'N' => () -> '${counted('raymondWrong')}',
		'DAYS' => () -> '$daysAway',
		'FOLDER' => () -> inDocuments ? 'In your Documents.' : 'Right next to the game.',
		'SCROLL' => () -> scroll,
		'STARS' => () -> '${OverworldData.starPower()}',
		'CASTLES' => () -> '${RaymondCastles.count()}',
		'HAVE' => () -> '${4 - RaymondFinale.missingKeys().length}'
	];

	/** Rellena los huecos de una frase. */
	public static function fill(text:String):String
	{
		if (text.indexOf('{') < 0) return text;
		for (name => value in BLANKS)
			if (text.indexOf('{$name}') > -1) text = text.replace('{$name}', value());
		return text;
	}

	static function time():String
	{
		var now:Date = Date.now();
		var hour:Int = now.getHours();
		return '${hour % 12 == 0 ? 12 : hour % 12}:${StringTools.lpad('${now.getMinutes()}', '0', 2)} ${hour < 12 ? 'AM' : 'PM'}';
	}

	public static function ram():String
	{
		var gb:Int = Native.installedRam();
		return gb > 0 ? '$gb' : 'your';
	}

	// ------------------------------------------------------------------ el nombre del ordenador

	/** El nombre de pila de la cuenta de Windows; vacio si es uno generico. Solo se usa en pantalla y en su txt. */
	public static function pcName():String
	{
		#if debug
		if (debugPC != null) return debugPC.split(' ')[0];
		#end
		for (name in [Native.displayName().trim().split(' ')[0], env('USERNAME')])
			if (!GENERIC.contains(name.toLowerCase())) return name.charAt(0).toUpperCase() + name.substr(1);
		return '';
	}

	static function env(name:String):String
	{
		var value:String = #if sys Sys.getEnv(name) #else null #end;
		return value == null ? '' : value.trim();
	}

	/** Como se llama el PC en la red; null si no se sabe. */
	public static function machine():String
	{
		#if debug
		if (debugPC != null) return '${pcName().toUpperCase()}-PC';
		#end
		var name:String = env('COMPUTERNAME');
		return name == '' ? null : name;
	}

	/** El titular de la tarjeta: el nombre entero de la cuenta. */
	static function holder():String
	{
		#if debug
		if (debugPC != null) return debugPC.toUpperCase();
		#end
		var full:String = Native.displayName().trim();
		if (GENERIC.contains(full.toLowerCase())) full = pcName();
		return (full == '' ? player : full).toUpperCase();
	}

	/** Un nombre sin mayusculas, espacios ni signos, para compararlo. */
	static function clean(name:String):String
		return ~/[ ._'\-]/g.replace(name.toLowerCase(), '');

	public static function isPCName(name:String):Bool
	{
		var own:Array<String> = [pcName()];
		if (#if debug debugPC == null #else true #end) own = own.concat([env('USERNAME'), Native.displayName(), env('COMPUTERNAME')]);
		for (other in own) if (clean(other) != '' && clean(other) == clean(name)) return true;
		return false;
	}

	/** Los nombres que cierran el juego: 'reimu', 'raymond' o 'gaster'; null, cualquier otro. */
	public static function banned(name:String):String
	{
		return switch (clean(name))
		{
			case 'reimu' | 'reimuhakurei' | 'hakureireimu': 'reimu';
			case 'raymond': 'raymond';
			case 'gaster' | 'wdgaster': 'gaster';
			default: null;
		}
	}

	// ------------------------------------------------------------------ la tarjeta, la key card y el codigo

	/** Los datos inventados de esta partida: `number`, `expiry` (MMAA), `cvv` y la sal de las cuentas. */
	static function card():{number:String, expiry:String, cvv:String, salt:String}
	{
		if (FlxG.save.data.raymondCard == null)
		{
			var number:String = '0000' + digits(12);
			if (luhn(number)) number = number.substr(0, 15) + (Std.parseInt(number.charAt(15)) + 1) % 10; // nunca puede pasar por una tarjeta
			FlxG.save.data.raymondCard = {
				number: number,
				expiry: StringTools.lpad('${FlxG.random.int(1, 12)}', '0', 2) + FlxG.random.int(29, 32),
				cvv: digits(3),
				salt: [for (i in 0...8) StringTools.hex(FlxG.random.int(0, 15)).toLowerCase()].join('')
			};
			FlxG.save.flush();
		}
		return FlxG.save.data.raymondCard;
	}

	static function digits(length:Int):String
		return [for (i in 0...length) FlxG.random.int(0, 9)].join('');

	static function luhn(number:String):Bool
	{
		var total:Int = 0;
		for (i in 0...number.length)
		{
			var d:Int = Std.parseInt(number.charAt(number.length - 1 - i));
			if (i % 2 == 1) d = d > 4 ? d * 2 - 9 : d * 2;
			total += d;
		}
		return total % 10 == 0;
	}

	/** El codigo de 32 caracteres que la apaga, distinto en cada partida. Lo dara Hellbent (docs/PLAN_RAYMOND.md). */
	public static function code():String
	{
		if (FlxG.save.data.raymondCode == null)
		{
			FlxG.save.data.raymondCode = [for (i in 0...32) ABC.charAt(FlxG.random.int(0, ABC.length - 1))].join('');
			FlxG.save.flush();
		}
		return FlxG.save.data.raymondCode;
	}

	/** FNV-1a de 32 bits: la misma cuenta que hace la pagina. */
	static function fnv1a(text:String):Int
	{
		var h:Int32 = 0x811C9DC5;
		for (i in 0...text.length) h = (h ^ (StringTools.fastCodeAt(text, i) & 0xFF)) * 0x01000193;
		return h;
	}

	static function hash(what:String, value:String):String
		return StringTools.hex(fnv1a('${card().salt}|$what|$value')).toLowerCase();

	static function cardText():String
		return '${card().number}|${card().expiry}|${card().cvv}';

	/** Los 16 caracteres que da la pagina con los datos buenos, sin guiones. */
	static function keyCard():String
		return [for (i in 0...16) ABC.charAt(fnv1a('${card().salt}|$i|${cardText()}') >>> 27)].join('');

	public static function isKeyCard(value:String):Bool
		return value.replace('-', '') == keyCard();

	#if debug
	public static function debugKeyCard():String
		return keyCard();
	#end

	// ------------------------------------------------------------------ sus archivos

	/** Si la carpeta esta en Documentos; si Windows no deja escribir ahi, junto al juego. */
	static var inDocuments:Bool = true;

	/** La carpeta de datos del juego (la pagina va ahi) o, en las pruebas, una junto al exe. */
	static function storage():String
		return Main.isTestRun() ? 'raymond_test/' : Path.addTrailingSlash(lime.system.System.applicationStorageDirectory);

	/** Escribe en su carpeta: Documentos o, si falla, junto al juego. */
	public static function leave(name:String, content:String)
	{
		#if sys
		var places:Array<String> = Main.isTestRun() ? ['raymond_test/Documents'] : [lime.system.System.documentsDirectory, '.'];
		for (i => place in places)
		{
			if (place == null || place == '') continue;
			try
			{
				var folder:String = Path.join([place, FOLDER]);
				if (!FileSystem.exists(folder)) FileSystem.createDirectory(folder);
				File.saveContent(Path.join([folder, name]), content);
				inDocuments = i == 0;
				return;
			}
			catch (e:Dynamic) trace('Raymond no ha podido escribir en ${i == 0 ? 'Documentos' : 'la carpeta del juego'}');
		}
		#end
	}

	/** El txt con los datos de la tarjeta falsa: un archivo protegido que ella ha encontrado y no puede leer. */
	public static function leaveCard()
	{
		var number:String = card().number;
		leave(CARD_FILE, [
			'*** PROTECTED FILE ***',
			'',
			'Only the person sitting in front of this screen can read this.',
			'Anything that lives INSIDE this computer just sees ################.',
			'',
			'CARD HOLDER : ${holder()}',
			'CARD NUMBER : ' + [for (i in 0...4) number.substr(i * 4, 4)].join(' '),
			'EXPIRES     : ${card().expiry.substr(0, 2)}/${card().expiry.substr(2)}',
			'CVV         : ${card().cvv}',
			'',
			'KEEP IT THAT WAY.',
			'Never type any of this into a page that someone else opened for you.',
			''
		].join('\r\n'));
	}

	/** Escribe «The Offering Box» y la abre en el navegador. Desde el susto lleva el boton de apagarla y queda una copia en su carpeta. */
	public static function openShop()
	{
		#if sys
		var later:Bool = phase >= SCARED;
		var html:String = Paths.getTextFromFile('data/raymond/shop.html');
		var values:Map<String, String> = [
			'PHASE' => later ? 'shutdown' : 'shop',
			'SALT' => card().salt,
			'CHECK' => hash('check', cardText()),
			'SHUTDOWN' => hash('off', code()),
			'BUBBLE' => later ? 'Back for another one? The first one still works. I would know. &#9834;' : 'Welcome, welcome! Type slowly. I want to enjoy every digit. &#9834;',
			'TICKER' => later ? '*** YOU CAN\'T DELETE ME *** YOU CAN\'T DELETE ME *** YOU CAN\'T DELETE ME ***' : '*** NEW!! 100% GENUINE KEY CARDS *** NO REFUNDS *** YOU ARE VISITOR #000001 ***'
		];
		for (key => value in values) html = html.replace('{{$key}}', value);

		try
		{
			var folder:String = storage() + 'shop';
			if (!FileSystem.exists(folder)) FileSystem.createDirectory(folder);
			var path:String = FileSystem.absolutePath('$folder/$SHOP_FILE');
			File.saveContent(path, html);
			if (later) leave(SHOP_FILE, html);
			if (Main.isTestRun()) return; // las pruebas solo la escriben
			if (!Native.openFile(path)) FlxG.openURL('file:///' + path.replace('\\', '/'));
		}
		catch (e:Dynamic) trace('No se pudo abrir la tienda de Raymond');
		#end
	}

	// ------------------------------------------------------------------ sus dos canciones

	/** Carga la que toca segun la fase, TR-BK o Killbind. Despues, `LoadingState.loadAndSwitchState(new PlayState())`. */
	public static function prepareSong():Bool
	{
		playing = true;
		states.OverworldState.fromOverworld = false;
		if (!states.QuickSongState.prepare(phase == LAST_SONG ? FINAL_SONG : FIRST_SONG))
		{
			playing = false;
			return false;
		}
		PlayState.chartingMode = false;
		PlayState.deathCounter = 0;
		return true;
	}

	/**
	 * Las suyas que Freeplay aun ensena cerradas («? ? ?»): TR-BK, hasta ganarla; Killbind, hasta perderla. En una partida que ya estaba empezada
	 * cuando llego Raymond no hay historia que destripar: abiertas.
	 */
	public static function lockedSongs():Array<String>
	{
		var finale:Array<String> = RaymondFinale.lockedSongs(); // You Are y Daisuki, en cualquier partida
		if (phase == NONE && hasStory()) return finale;
		return finale.concat([for (song in [FIRST_SONG, FINAL_SONG]) if (phase < (song == FIRST_SONG ? WON : LOST)) song]);
	}

	/** Se acabo la cancion: la primera, ganada (`perfect`: sin un solo fallo); Killbind, siempre perdida. Se vuelve con ella. */
	public static function songOver(perfect:Bool)
	{
		if (RaymondFinale.playing != null)
		{
			RaymondFinale.songOver(true);
			return;
		}
		playing = false;
		if (phase == SONG) FlxG.save.data.raymondPerfect = perfect;
		phase = phase == LAST_SONG ? LOST : WON;
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		MusicBeatState.switchState(new RaymondState(phase == LOST ? 'lost' : 'won'));
	}

	// ------------------------------------------------------------------ el titulo y el icono

	static inline function icon(after:Bool):String
		return FileSystem.absolutePath(Paths.getPath('data/raymond/icon_${after ? 'after' : 'before'}.ico', BINARY));

	/** Al arrancar: borra el exe viejo que dejo el cambio de icono y, si el icono no es el que toca (recien compilado, o partida nueva), lo cambia. */
	public static function boot()
	{
		if (Main.isTestRun() && !SWAP_TEST) return;
		var last:Null<Float> = FlxG.save.data.raymondLastBoot;
		if (last != null) daysAway = Std.int((Date.now().getTime() - last) / 86400000);
		FlxG.save.data.raymondLastBoot = Date.now().getTime();
		FlxG.save.flush();

		#if (cpp && windows)
		sys.thread.Thread.create(function()
		{
			for (i in 0...40) // el juego de antes puede tardar un poco en cerrarse del todo
			{
				if (!deleteOld()) break;
				Sys.sleep(0.25);
			}
		});
		var exe:String = Sys.programPath();
		if (Native.hasIcon(exe, icon(true)) != renamed) swapIcon(exe, renamed);
		#end
	}

	/** El titulo y el icono de la ventana, segun la partida. */
	public static function dressWindow()
	{
		#if desktop
		if (!renamed) return;
		var window = lime.app.Application.current.window;
		window.title = TITLE;
		try
		{
			window.setIcon(lime.graphics.Image.fromFile(Paths.getPath('images/raymond/icon_after.png', IMAGE)));
		}
		catch (e:Dynamic) {}
		#end
	}

	#if (cpp && windows)
	/** Borra los `.old` que quedan del cambio de icono. true: todavia queda alguno. */
	static function deleteOld():Bool
	{
		var exe:String = Path.normalize(Sys.programPath());
		var left:Bool = false;
		try
		{
			for (file in FileSystem.readDirectory(Path.directory(exe)))
			{
				if (!file.startsWith(Path.withoutDirectory(exe) + '.old')) continue;
				try FileSystem.deleteFile(Path.join([Path.directory(exe), file])) catch (e:Dynamic) left = true;
			}
		}
		catch (e:Dynamic) {}
		return left;
	}

	/** Cambia el icono del `.exe` que esta abierto: Windows no deja escribir en el, pero si renombrarlo y poner otro en su sitio. */
	static function swapIcon(exe:String, after:Bool):Bool
	{
		var fresh:String = exe + '.new', old:String = exe + '.old';
		var n:Int = 1;
		while (FileSystem.exists(old)) old = exe + '.old' + n++;
		try
		{
			File.copy(exe, fresh);
			if (!Native.setIcon(fresh, icon(after)))
			{
				FileSystem.deleteFile(fresh);
				return false;
			}
			FileSystem.rename(exe, old);
			try FileSystem.rename(fresh, exe) catch (e:Dynamic)
			{
				FileSystem.rename(old, exe);
				throw e;
			}
			Native.refreshIcons();
			return true;
		}
		catch (e:Dynamic)
		{
			trace('No se pudo cambiar el icono del juego');
			try if (FileSystem.exists(fresh)) FileSystem.deleteFile(fresh) catch (e:Dynamic) {}
			return false;
		}
	}
	#end

	/** Tras el susto: cambia el icono del `.exe`, vuelve a abrir el juego y cierra este. Si no se puede, se queda y cambia solo la ventana. */
	public static function redecorate()
	{
		#if (cpp && windows)
		if (!Main.isTestRun() || SWAP_TEST)
		{
			FlxG.save.flush();
			var exe:String = Sys.programPath();
			if ((Native.hasIcon(exe, icon(true)) || swapIcon(exe, true)) && Native.launch(exe, Path.directory(exe), SWAP_TEST ? '-raymond after -raymond-pc Alex -raymond-swap -mute' : '')) Native.quit();
		}
		#end
		dressWindow();
	}
}
