package backend;

import backend.Raymond.RaymondLine;
#if sys
import sys.FileSystem;
#end

/**
 * Las charlas con Raymond al superar el castillo final de cada mundo (24/12/2026, docs/specs/raymond.md): que castillo queda por comentar, lo
 * que dice (script.json, `castle_<mundo>`) y el txt que deja en su carpeta (`note_<mundo>`: el nombre del archivo y sus lineas).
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
		if (Raymond.phase != Raymond.DONE || RaymondFinale.ended || !OverworldData.isCastle(node) || OverworldData.danmakuStar(node) == null) return;
		if (talked().contains(world) || Raymond.lines('castle_$world').length < 1) return;
		FlxG.save.data.raymondCastle = world;
		FlxG.save.flush();
		fromMap = true;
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

	/** Lo que dice de ese mundo; si se cerro el juego antes de acabar, con una pega delante. */
	public static function lines():Array<RaymondLine>
	{
		var world:Array<RaymondLine> = Raymond.lines('castle_$pending');
		return fromMap ? world : Raymond.lines('castle_closed').concat(world);
	}

	/** Dicho todo: no se repite. */
	public static function done()
	{
		var list:Array<String> = talked();
		if (pending != null && !list.contains(pending)) list.push(pending);
		FlxG.save.data.raymondChats = list;
		FlxG.save.data.raymondCastle = null;
		FlxG.save.flush();
		fromMap = false;
	}

	/** Escribe el txt de ese mundo. Una linea con algo que este PC no dice (la bateria de un sobremesa) se queda fuera. */
	public static function leaveNote()
	{
		var note:Array<RaymondLine> = Raymond.lines('note_$pending');
		if (note.length < 2) return;
		var content:Array<String> = [];
		for (line in note.slice(1))
		{
			var text:String = withFacts(line.text);
			if (text != null) content.push(Raymond.fill(text));
		}
		Raymond.leave(note[0].text, content.join('\r\n') + '\r\n');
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
