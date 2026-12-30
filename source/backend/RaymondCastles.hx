package backend;

import backend.Raymond.RaymondLine;
#if sys
import sys.FileSystem;
#end

/**
 * Las charlas con Raymond al superar el castillo final de cada mundo (24/12/2026, docs/specs/raymond.md): que castillo queda por comentar, lo
 * que dice (script.json, `castle_<n>`) y el txt que deja en su carpeta (`note_<n>`: el nombre del archivo y sus lineas). Van por **cuantos castillos se
 * llevan** y no por cual se acaba de vencer (los mundos se hacen en desorden), y ninguna frase se repite (`Raymond.fresh`).
 *
 * Los txt presumen de lo que se ve del PC: **solo cantidades** (cuantas cosas hay en el escritorio, espacio libre, horas encendido...), nunca
 * nombres de archivos ni lo que tienen dentro. No se guardan ni salen del PC: solo se escriben en ese txt.
 */
class RaymondCastles
{
	static inline final WORLDS:Int = 14;

	/** El mundo de la charla que queda por hacer. Se apunta al superar el castillo: si se cierra el juego antes, sale al volver a abrirlo. */
	public static var pending(get, never):String;

	static function get_pending():String
		return FlxG.save.data.raymondCastle;

	/** Se acaba de superar: al terminar la charla se vuelve al mapa. */
	public static var fromMap:Bool = false;

	/** Superado un nodo del mapa por primera vez. Solo cuenta el castillo final de un mundo (el del danmaku), con la primera sesion ya acabada. */
	public static function beaten(world:String, node:backend.OverworldData.OverworldNodeFile)
	{
		if (Raymond.phase != Raymond.DONE || !OverworldData.isCastle(node) || OverworldData.danmakuStar(node) == null) return;
		if (talked().contains(world) || Raymond.lines('castle_${number()}').length < 1) return;
		// si ya habia otra esperando (se cerro a mitad y ese dia hablaron los archivos), primero esa; esta, la vez siguiente
		if (pending != null && pending != world) FlxG.save.data.raymondCastleNext = world;
		else FlxG.save.data.raymondCastle = world;
		FlxG.save.flush();
		fromMap = true;
	}

	/** El nombre de ese mundo, sin su numero («W3 Iron Blue» -> «Iron Blue»). */
	public static function place():String
	{
		var file:backend.OverworldData.OverworldFile = pending == null ? null : OverworldData.loadCached(pending);
		return file == null || file.displayName == null ? 'that place' : ~/^W\w+ /.replace(file.displayName, '');
	}

	static function talked():Array<String>
		return FlxG.save.data.raymondChats == null ? [] : FlxG.save.data.raymondChats;

	/** Del final del nivel (PlayState) a la charla o, si no la hay, al mapa. */
	public static function backToMap()
	{
		if (RaymondFinale.step != null && RaymondFinale.fromMap) // Broken Reality o Unbeatable: la historia sigue
		{
			RaymondFinale.open();
			return;
		}
		if (!fromMap)
		{
			states.OverworldState.backToOverworld();
			return;
		}
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		MusicBeatState.switchState(new states.RaymondState('castle'));
	}

	/** Que encuentro es el que toca (el primero, 1): cuenta las charlas de castillos ya acabadas. */
	public static function number():Int
		return talked().length + 1;

	/** Desde este encuentro, cada charla deja una maldicion (backend/Curses), siempre (el usuario, 29/12/2026). */
	static inline final FIRST_CURSE:Int = 4;
	/** En este se harta, da un susto y se queda con la carta mas usada (RaymondState.seventh); si no hay ninguna, deja otra maldicion. */
	public static inline final SEVENTH:Int = 7;

	/** La maldicion que cae al acabar la charla que toca; null si ninguna. */
	public static var curse:String = null;

	/**
	 * Lo que dice en este encuentro; si se cerro el juego antes de acabar, con una pega delante. Si llega con alguna maldicion encima, lo primero es
	 * reirse de eso; y desde el cuarto encuentro se despide con otra. La que ya ha caido en esta charla (se cerro el juego despues) no se repite.
	 */
	public static function lines():Array<RaymondLine>
		return chat().concat(Mischief.castleLines(pending)); // tras la de W5, el escritorio

	static function chat():Array<RaymondLine>
	{
		casting = false;
		// abierta suelta para verla (`-raymond castle`), como si viniera del mapa; la de haber cerrado a mitad, con `-left`
		var loose:Bool = Main.isTestRun() && Sys.args().contains('-raymond-world') && !Sys.args().contains('-left');
		var out:Array<RaymondLine> = fromMap || loose ? [] : PlayerActs.closedLines('castle_closed');
		var mine:Array<String> = Curses.mine();
		if (mine.length > 0 && !cursedHere())
			out = out.concat(mine.length > 2 ? one('cursed_many') : one('cursed_' + FlxG.random.getObject(mine)));
		out = out.concat(withPlace(Raymond.lines('castle_${number()}')));
		curse = null;
		return cursedHere() || number() < FIRST_CURSE || number() == SEVENTH ? out : out.concat(castLines());
	}

	/** En esta charla ya ha caido la suya (se cerro el juego despues). */
	public static function cursedHere():Bool
		return FlxG.save.data.raymondCursedAt == pending;

	/**
	 * Elige la maldicion y devuelve lo que dice al echarla. Lo que pasa (que caiga, que se quite el cartel) no depende de la frase que toque: si lo llevaba
	 * solo alguna, con las demas la anunciaba y no caia nada (lo vio el usuario, 29/12/2026: la primera de `curse_blind`, escrita despues, no lo tenia).
	 */
	public static function castLines():Array<RaymondLine>
	{
		curse = Curses.next(number() > SEVENTH);
		if (curse == null) return Raymond.lines('curse_full');
		var first:Bool = FlxG.save.data.raymondCursedAt == null;
		var before:Array<RaymondLine> = first ? Raymond.lines('curse_first') : one('curse_again');
		if (before.length > 0) before = doing([before[0]], 'cast').concat(before.slice(1));
		return before.concat(doing(one('curse_$curse'), 'curse')).concat(doing(one(first ? 'curse_help' : 'curse_bye'), 'curse_off'));
	}

	/** Esas frases, con esa accion al empezar cada una. */
	static function doing(lines:Array<RaymondLine>, act:String):Array<RaymondLine>
		return [for (line in lines) {face: line.face, text: line.text, tone: line.tone, act: act}];

	/** En estas charlas, lo del castillo va tras la segunda frase, para no cortarle la idea. */
	static final AFTER_TWO:Array<Int> = [2, 4, 6, 7, 8];

	/** Y en esta, detras, por que las que guardan los castillos son las de Touhou (`castle_touhou`; el usuario, 29/12/2026). */
	static inline final TOUHOU:Int = 2;

	/** Mete en la charla lo que dice del castillo que se acaba de ganar (`castle_at_<mundo>`; el usuario, 28/12/2026). */
	static function withPlace(talk:Array<RaymondLine>):Array<RaymondLine>
	{
		var own:Array<RaymondLine> = pending == null ? [] : Raymond.lines('castle_at_$pending');
		if (number() == TOUHOU) own = own.concat(Raymond.lines('castle_touhou'));
		var at:Int = Std.int(Math.min(talk.length, AFTER_TWO.contains(number()) ? 2 : 1));
		return talk.slice(0, at).concat(own).concat(talk.slice(at));
	}

	/** Ya la esta anunciando: si se cierra el juego ahora, es para librarse (backend/PlayerActs). */
	public static var casting:Bool = false;

	/** Una frase de esa escena que no haya dicho todavia. */
	static function one(name:String):Array<RaymondLine>
	{
		var line:RaymondLine = Raymond.fresh(name);
		return line == null ? [] : [line];
	}

	/** Cae: queda apuntado en que charla, para que no caigan dos si se cierra el juego. */
	public static function giveCurse(id:String)
	{
		casting = false;
		Curses.give(id);
		FlxG.save.data.raymondCursedAt = pending;
		FlxG.save.flush();
	}

	/** Dicho todo: no se repite. */
	public static function done()
	{
		var list:Array<String> = talked();
		if (pending != null && !list.contains(pending)) list.push(pending);
		FlxG.save.data.raymondChats = list;
		FlxG.save.data.raymondCastle = FlxG.save.data.raymondCastleNext;
		FlxG.save.data.raymondCastleNext = null;
		FlxG.save.flush();
		fromMap = false;
	}

	/** Escribe el txt de este encuentro. Una linea con algo que este PC no dice (la bateria de un sobremesa) se queda fuera. */
	public static function leaveNote()
	{
		var note:Array<RaymondLine> = Raymond.lines('note_${number()}');
		if (note.length < 2) return;
		var content:Array<String> = [];
		for (line in note.slice(1))
		{
			var text:String = withFacts(line.text);
			if (text != null) content.push(Raymond.fill(text));
		}
		Raymond.leave(note[0].text, content.join('\r\n') + '\r\n');
		PlayerActs.letter(note[0].text);
	}

	// ------------------------------------------------------------------ lo que se ve del PC

	/** Cambia `{ALGO}` por su dato; null si el PC no lo dice. */
	static function withFacts(text:String):String
	{
		for (name => fact in FACTS)
		{
			if (text.indexOf('{$name}') < 0) continue;
			var value:String = fact();
			if (value == null) return null;
			text = text.replace('{$name}', value);
		}
		return text;
	}

	static final FACTS:Map<String, Void->String> = [
		'DESKTOP' => () -> many(countIn(lime.system.System.desktopDirectory)),
		'DOWNLOADS' => () -> many(countIn('${lime.system.System.userDirectory}/Downloads')),
		'PICTURES' => () -> many(countIn('${lime.system.System.userDirectory}/Pictures')),
		'BIN' => () -> many(Native.pcFact('bin')),
		'DISK' => () -> many(Native.pcFact('disk')),
		'UPTIME' => () -> uptime(Native.pcFact('uptime')),
		'CORES' => () -> many(Native.pcFact('cores')),
		'PROCESSES' => () -> many(Native.pcFact('processes')),
		'BATTERY' => () -> many(Native.pcFact('battery')),
		'WINDOWS' => () -> many(Native.pcFact('windows')),
		'SCREEN' => () -> {
			var mode = lime.system.System.getDisplay(0).currentMode;
			'${mode.width}x${mode.height}';
		},
		'HZ' => () -> many(lime.system.System.getDisplay(0).currentMode.refreshRate),
		'PC' => Raymond.machine
	];

	/** Una cantidad; null si es 0 o no se sabe (presumir de cero no tiene gracia). */
	static inline function many(value:Int):String
		return value > 0 ? '$value' : null;

	static function uptime(minutes:Int):String
	{
		if (minutes < 2) return null;
		if (minutes < 120) return '$minutes minutes';
		return minutes < 2880 ? '${Std.int(minutes / 60)} hours' : '${Std.int(minutes / 1440)} days';
	}

	/** Cuantas cosas hay en una carpeta. Solo la cuenta: los nombres no se miran. */
	static function countIn(folder:String):Int
	{
		#if sys
		try
			return FileSystem.exists(folder) ? FileSystem.readDirectory(folder).filter(file -> file != 'desktop.ini').length : 0
		catch (e:Dynamic) {}
		#end
		return 0;
	}

	/** Los castillos finales superados, de los catorce. */
	public static function count():Int
	{
		var total:Int = 0;
		for (i in 1...WORLDS + 1)
		{
			var file:backend.OverworldData.OverworldFile = OverworldData.loadCached('world$i');
			if (file != null && Lambda.exists(file.nodes, node -> OverworldData.isCastle(node) && OverworldData.danmakuStar(node) != null
				&& OverworldData.isCompleted('world$i', node.id))) total++;
		}
		return total;
	}
}
