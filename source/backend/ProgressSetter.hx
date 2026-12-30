package backend;

import backend.OverworldData.OverworldFile;
import backend.OverworldData.OverworldNodeFile;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

/** Lo que pide el archivo ya leido. */
typedef ProgressSpec =
{
	var worlds:Array<Int>;
	var switches:Array<Int>;
	var startAt:Int; // -1: sin decir (BF vuelve al principio del juego); 0: world0; 1-18: ese mundo
}

/**
 * Pone la partida del overworld como diga un archivo de texto (`partida.txt`, lanzado con `partida.bat`): `-setprogress <archivo>`.
 * Para probar sin tener que jugar: se elige que mundos estan superados y que interruptores (cartas) se tienen, y todo lo demas
 * queda cerrado. Se aplica sobre la partida real (`funkin.sol`) y cierra el juego; con `-mute` (copia en memoria, TestSave) no
 * escribe nada: asi se prueba. Con `-overworld` no cierra: sigue al mapa con esa partida.
 *
 * Ver docs/guides/testing.md, apartado "Editar la partida (partida.bat)".
 */
class ProgressSetter
{
	/** El numero de la lista `mundos` -> el mundo (1-14: W1..W14; 15 W1X, 16 W2X, 17 W3X, 18 el Lost World, 19 el Star Road). */
	public static final WORLDS:Array<String> = [
		'world1', 'world2', 'world3', 'world4', 'world5', 'world6', 'world7', 'world8', 'world9', 'world10', 'world11', 'world12',
		'world13', 'world14', 'world1x', 'world2x', 'world3x', 'worldl', 'worlds'
	];

	/** Donde escribe lo que ha hecho (junto al exe, que arranca en su carpeta). */
	public static inline final RESULT_FILE:String = 'partida_resultado.txt';

	/** Los mundos con tuberia a world0 (la gris de cada uno abre la suya en el mundo principal). */
	static final HUB_WORLDS:Int = 14;

	#if sys
	/** `-setprogress <archivo>` de los argumentos: lo aplica y devuelve cuantas cosas ha puesto; escribe RESULT_FILE. */
	public static function runFromArgs():Bool
	{
		var args:Array<String> = Sys.args();
		var at:Int = args.indexOf('-setprogress');
		if (at < 0) return false;

		var report:Array<String> = [];
		var ok:Bool = false;
		if (at + 1 >= args.length || !FileSystem.exists(args[at + 1]))
			report.push('ERROR: no encuentro el archivo "${at + 1 < args.length ? args[at + 1] : ''}".');
		else
		{
			var errors:Array<String> = [];
			var spec:ProgressSpec = parse(File.getContent(args[at + 1]), errors);
			if (errors.length > 0)
			{
				report.push('ERROR en ${args[at + 1]}: la partida NO se ha tocado.');
				for (error in errors) report.push('  - $error');
			}
			else
			{
				report.push('Archivo: ${args[at + 1]}');
				apply(spec, report);
				ok = true;
			}
		}

		File.saveContent(RESULT_FILE, report.join('\n') + '\n');
		return ok;
	}
	#end

	#if sys
	/** Lo que es del modo historia en la partida. Lo demas (records, logros, codigos, opciones, la intro) no se toca. */
	static final STORY_FIELDS:Array<String> = [
		'overworldProgress', 'overworldVisited', 'overworldPosition', 'overworldXP', 'overworldXPGiven', 'overworldKeys', 'overworldTutorial',
		'cards', 'cardsEquipped', 'items', 'itemsGiven', 'keyItems', 'codeNotes', 'soulsHeard', 'gasterItems', 'gasterShops', 'danmakuDone', 'danmakuCleared', 'danmakuSeen',
		'danmakuHiScore', 'danmakuPlayer', 'danmakuUses', 'danmakuPaid', 'danmakuLosses', 'overworldTutorials', 'starShards', 'scenesSeen', // estos dos, desde el 20/12/2026
		'itemsSeen', 'guideTold', // la guia de objetos de la tienda de Raymond (backend/ItemGuide, 29/12/2026)
		'steamSale', // la rebaja que espera a la proxima compra (backend/Items, 29/12/2026)
		// la historia de Raymond (24/12/2026, backend/Raymond): una partida nueva empieza por ella
		'raymondPhase', 'raymondMood', 'raymondName', 'raymondCard', 'raymondCode', 'raymondWrong', 'raymondTries', 'raymondBanned', 'raymondVisit', 'raymondLastBoot',
		'raymondPerfect', 'raymondCastle', 'raymondCastleNext', 'raymondChats', 'raymondSaid', 'raymondFall', 'raymondCursedAt', 'starGambleSeen', 'raymondExits', // las charlas de los castillos (backend/RaymondCastles)
		'raymondFinale', 'raymondParked', 'raymondBad1', 'raymondBad2', 'raymondBad3', 'raymondBad4', 'raymondBad5', 'raymondGood', 'raymondCheated', 'raymondYouAre', 'raymondTriesYouAre', 'creditsSeen', // su final (backend/RaymondFinale)
		'platformsDone', 'platformEvents', 'platformKeys', // los niveles de plataformas de los castillos, lo que hace Raymond en ellos y las teclas ya explicadas
		'secondSongs', // Gotta Go, detras de Fate (backend/SecondSong)
		'showTries', // las veces que ha empezado el encuentro de W14 (backend/DrawingShow)
		'mapEvents', 'mapHints', 'mapHintsClear', 'mapFlag', // los eventos vistos, las pistas dadas (y las explicadas) y la banderita del mapa (25/12/2026)
		'curses', 'curseWins', 'curseLast', 'offeringTold', 'cursedCard', 'cardUses', 'shopWon', 'shopVisits', 'shopAsked', 'shopKeepsake', 'shopChapters', // las maldiciones y las cuatro tiendas (24/12/2026)
		'characterFiles', 'fileHurt', 'fileGrudge', // los archivos de personaje (25/12/2026, backend/CharacterFiles)
		// lo que hace el jugador por su cuenta (backend/PlayerActs)
		'leftAt', 'leftShop', 'raymondClosed', 'leftSongs', 'leftVisits', 'raymondLetters', 'raymondCopies', 'raymondGifts', 'deskSeen', 'deskGone', 'pictureSeen',
		'pictureGone', 'boxSeen', 'boxGone', 'steamShut', 'steamBack', 'fileInk', 'fileWritten', 'offeringBox',
		'prankDesktop', 'prankWallpaper', 'prankSteam', // lo que toca del PC, una vez por partida (backend/Mischief)
		'raymondFooled', 'raymondRoad', 'code_page_said', 'code_page_late_said', // el codigo, probado en la pagina de su tienda (30/12/2026)
		'mechanicsSeen', 'mechanicsCount', // las mecanicas ya avisadas (backend/MechanicsGuide, 30/12/2026)
		'taskKillerNumber', 'taskKillerSeed', 'taskKillerStep' // los dos codigos del TASK KILLER (backend/TaskKiller)
	];

	/** Quita de `data` (la partida o una copia) lo del modo historia. Devuelve los campos que tenia. */
	public static function wipeStory(data:Dynamic):Array<String>
	{
		var gone:Array<String> = [for (field in STORY_FIELDS) if (Reflect.field(data, field) != null) field];
		for (field in Reflect.fields(data)) if (~/^(deleted|shop_left|shop_ran)_/.match(field)) gone.push(field); // uno por dueno
		for (field in gone) Reflect.deleteField(data, field);
		data.overworldNumbering = 2; data.songsMoved = data.pathsForward = data.itemsMoved = true;
		return gone;
	}

	/** Lo que se queda en una partida nueva ademas de las opciones (`ClientPrefs.data`): el volumen y el numero de version del mapa. */
	static final NEW_GAME_KEEPS:Array<String> = ['volume', 'mute', 'fullscreen', 'overworldNumbering', 'pcNotice'];

	/**
	 * `-newgame` (partida-limpia.bat): todo de cero **menos las opciones** (21/12/2026, el usuario; antes se quedaban tambien los
	 * records, los logros, los codigos y la intro vista). Las teclas van en otro archivo y no se tocan. La copia de antes la hace el
	 * .bat. Escribe RESULT_FILE.
	 */
	public static function newGame():Bool
	{
		var data:Dynamic = FlxG.save.data;
		var report:Array<String> = ['Borrado de la partida:'];
		for (field in wipeStory(data)) report.push('  $field');
		var options:Array<String> = Reflect.fields(ClientPrefs.data).concat(NEW_GAME_KEEPS);
		for (field in Reflect.fields(data))
			if (!options.contains(field))
			{
				Reflect.deleteField(data, field);
				report.push('  $field');
			}
		FlxG.save.flush();
		var kept:Array<String> = Reflect.fields(data);
		kept.sort(Reflect.compare);
		report.push('');
		report.push('Se quedan (las opciones): ${kept.join(', ')}');
		if (Main.isTestRun()) report.push('(prueba con -mute: la partida real NO se ha escrito)');
		File.saveContent(RESULT_FILE, report.join('\n') + '\n');
		return true;
	}

	/**
	 * `-fullgame` (partida-100.bat, el usuario, 25/12/2026): todo hecho, como tras el final bueno. Es la partida del evento f10 (data/save_events.json: mundos,
	 * estrellas, cartas, key items, almas, tiendas y duelos) mas lo que se consigue fuera del mapa: los finales malos, los codigos, las canciones escondidas, los
	 * niveles de plataformas y los logros. Los records de las canciones, sin tocar. La copia de antes la hace el .bat. Escribe RESULT_FILE.
	 */
	@:access(backend.EventSave)
	public static function fullGame():Bool
	{
		var data:Dynamic = FlxG.save.data;
		EventSave.fill('f10');
		data.overworldXP = 99999;
		data.soulsHeard = [for (soul in Souls.ALL) soul.id];
		for (i in 1...6) Reflect.setField(data, 'raymondBad$i', 1);
		data.starGambleSeen = true;
		data.platformsDone = backend.platform.PlatformLevels.castles();
		for (entry in states.CodesState.loadCodes())
		{
			var code:String = states.CodesState.normalize(Std.string(entry.code));
			if (!states.CodesState.gottenCodes().contains(code)) data.gottenCodes = states.CodesState.gottenCodes().concat([code]);
			if (entry.action == 'song' && entry.value != null) states.CodesState.unlockCodeSong(Std.string(entry.value));
		}
		Achievements.load();
		data.achievementsUnlocked = Achievements.achievementsUnlocked = [for (name in Achievements.achievements.keys()) name];
		Reflect.deleteField(data, 'overworldPosition'); // en W1
		FlxG.save.flush();
		var report:Array<String> = ['Partida al 100 %:', '  star power ${OverworldData.starPower()}', '  cartas ${(data.cards : Array<String>).length}, key items ${(data.keyItems : Array<String>).length}, almas ${Souls.found().length}',
			'  codigos ${states.CodesState.gottenCodes().length}, logros ${(data.achievementsUnlocked : Array<String>).length}',
			'  canciones aun cerradas en Freeplay: ${Raymond.lockedSongs().concat(Shops.lockedSongs()).concat(StarGamble.lockedSongs()).concat(states.CodesState.lockedCodeSongs())}'];
		if (Main.isTestRun()) report.push('(prueba con -mute: la partida real NO se ha escrito)');
		File.saveContent(RESULT_FILE, report.join('\n') + '\n');
		return true;
	}
	#end

	// ------------------------------------------------------------------ el archivo

	/** Lee `mundos = 1, 2`, `interruptores = 1-3`, `empezar_en = 5`. Los `#` empiezan un comentario. Errores en `errors`. */
	public static function parse(text:String, errors:Array<String>):ProgressSpec
	{
		var spec:ProgressSpec = {worlds: [], switches: [], startAt: -1};
		if (text.charCodeAt(0) == 0xFEFF) text = text.substr(1); // Notepad guarda con BOM
		var number:Int = 0;
		for (raw in text.split('\n'))
		{
			number++;
			var line:String = raw;
			var hash:Int = line.indexOf('#');
			if (hash > -1) line = line.substr(0, hash);
			line = StringTools.trim(line);
			if (line.length < 1) continue;

			var eq:Int = line.indexOf('=');
			if (eq < 0)
			{
				errors.push('linea $number: falta el "=" ($line)');
				continue;
			}
			var key:String = StringTools.trim(line.substr(0, eq)).toLowerCase();
			var value:String = StringTools.trim(line.substr(eq + 1));
			switch (key)
			{
				case 'mundos': spec.worlds = numbers(value, 1, WORLDS.length, number, errors);
				case 'interruptores': spec.switches = numbers(value, 1, Cards.ALL.length, number, errors);
				case 'empezar_en':
					var list:Array<Int> = numbers(value, 0, WORLDS.length, number, errors);
					if (list.length > 1) errors.push('linea $number: empezar_en admite un solo numero');
					else if (list.length == 1) spec.startAt = list[0];
				default: errors.push('linea $number: no conozco "$key" (solo mundos, interruptores y empezar_en)');
			}
		}
		return spec;
	}

	/** Una lista como "1, 2, 5-7", "todos" o vacia. */
	static function numbers(value:String, min:Int, max:Int, line:Int, errors:Array<String>):Array<Int>
	{
		var out:Array<Int> = [];
		value = value.toLowerCase();
		if (value == 'todos' || value == 'todo' || value == 'all')
		{
			for (i in (min < 1 ? 1 : min)...max + 1) out.push(i);
			return out;
		}
		if (value == 'ninguno' || value == 'ninguna' || value == 'nada') return out;

		for (part in value.split(',').join(' ').split(';').join(' ').split(' '))
		{
			part = StringTools.trim(part);
			if (part.length < 1) continue;
			var dash:Int = part.indexOf('-');
			var from:Null<Int> = Std.parseInt(dash > 0 ? part.substr(0, dash) : part);
			var to:Null<Int> = dash > 0 ? Std.parseInt(part.substr(dash + 1)) : from;
			if (from == null || to == null || from > to || (dash > 0 && part.substr(dash + 1).indexOf('-') > -1))
			{
				errors.push('linea $line: "$part" no es un numero ni un rango (1-5)');
				continue;
			}
			for (i in from...to + 1)
			{
				if (i < min || i > max) errors.push('linea $line: $i fuera de rango ($min a $max)');
				else if (!out.contains(i)) out.push(i);
			}
		}
		out.sort((a, b) -> a - b);
		return out;
	}

	// ------------------------------------------------------------------ aplicar

	/**
	 * Reescribe `overworldProgress`, `overworldVisited`, `cards` y `cardsEquipped` de la partida y quita la posicion de BF (o la pone en
	 * `startAt`). No toca la EXP, las llaves, lo de Gaster, el tutorial ni los records. Guarda (en la copia de las pruebas, no escribe).
	 */
	public static function apply(spec:ProgressSpec, report:Array<String>)
	{
		OverworldData.clearWorldCache();
		var data:Dynamic = FlxG.save.data;
		var progress:Map<String, Bool> = OverworldData.getProgress();
		progress.clear(); // todo lo que no se nombre, cerrado

		var listed:Array<String> = [for (n in spec.worlds) WORLDS[n - 1]];
		var cards:Array<String> = [for (n in spec.switches) Cards.ALL[n - 1].id];

		// 1) los mundos de la lista: todos sus niveles superados (y su salida secreta y sus llaves, si las hay)
		for (name in listed)
		{
			var file:OverworldFile = OverworldData.loadCached(name);
			if (file == null)
			{
				report.push('AVISO: el mundo $name no se puede leer; se deja sin superar.');
				continue;
			}
			for (node in file.nodes)
			{
				if (OverworldData.switchCard(node) != null) continue; // los interruptores mandan ellos (abajo)
				if (OverworldData.canBeCompleted(node) && node.type == 'level')
				{
					OverworldData.setCompleted(name, node.id, true, false);
					if (OverworldData.hasSecret(file, node)) OverworldData.setCompleted(name, node.id + OverworldData.SECRET, true, false);
					for (star in OverworldData.stars(node)) // y todas sus estrellas (su objeto lo da el mapa al pisar el nodo)
						if (star.type != 'normal') OverworldData.setCompleted(name, OverworldData.starKey(node, star), true, false);
				}
				// una puerta o un nodo con llave se abre si se tiene su llave (las llaves no se tocan)
				if (node.key != null && node.key.length > 0 && OverworldData.hasKey(node.key))
					OverworldData.setCompleted(name, node.type == 'door' ? node.id : node.id + OverworldData.KEYED, true, false);
			}
		}

		// 2) los interruptores: la lista de interruptores gana a la de mundos (un interruptor es un nivel)
		var switchLines:Array<String> = [];
		for (i in 0...Cards.ALL.length)
		{
			var card:String = Cards.ALL[i].id;
			var given:Bool = cards.contains(card);
			var where:String = 'no encontrado en ningun mundo';
			for (name in OverworldData.listWorlds())
			{
				var file:OverworldFile = OverworldData.loadCached(name);
				if (file == null) continue;
				for (node in file.nodes)
				{
					if (OverworldData.switchCard(node) != card) continue;
					OverworldData.setCompleted(name, node.id, given, false);
					where = '$name::${node.id}';
					if (given && !listed.contains(name)) report.push('AVISO: el interruptor ${i + 1} (${card}) esta puesto pero su mundo $name no: solo ese nodo queda superado.');
					if (!given && listed.contains(name)) report.push('AVISO: $name esta superado pero su interruptor ${i + 1} (${card}) no: ese nodo queda sin pulsar y puede frenar lo que abre.');
				}
			}
			switchLines.push('  ${i + 1} ${Cards.ALL[i].name}: ${given ? 'SI (carta dada)' : 'no'}  [$where]');
		}
		data.cards = cards;
		var equipped:Array<String> = data.cardsEquipped;
		data.cardsEquipped = equipped == null || !Std.isOfType(equipped, Array) ? [] : [for (id in equipped) if (cards.contains(id)) id];

		// 3) mundos pisados: los de la lista (y el principal, si hay alguno con tuberia hasta el), para que se abran sus tuberias
		var visited:Array<String> = listed.copy();
		if (Lambda.exists(spec.worlds, n -> n <= HUB_WORLDS)) visited.push('world0');
		data.overworldVisited = visited;
		data.overworldNumbering = 2; data.songsMoved = data.pathsForward = data.itemsMoved = true; // los nombres que escribe son los numeros de ahora (OverworldData.updateNumbering)

		// 4) donde esta BF: o empieza el juego, o en el nodo inicial del mundo pedido
		Reflect.deleteField(data, 'overworldPosition');
		var startText:String = 'al principio del juego (W1)';
		if (spec.startAt >= 0)
		{
			var world:String = spec.startAt == 0 ? 'world0' : WORLDS[spec.startAt - 1];
			var file:OverworldFile = OverworldData.loadCached(world);
			var node:OverworldNodeFile = file == null ? null : OverworldData.findNode(file, file.startNode);
			if (node == null || node.type == 'exit' || !OverworldData.isUnlocked(world, file, node))
				report.push('AVISO: el nodo inicial de $world esta cerrado con esta partida; BF empieza al principio del juego.');
			else
			{
				data.overworldPosition = {world: world, node: node.id, stack: []};
				startText = '$world::${node.id}';
			}
		}

		FlxG.save.flush();

		// ---- lo que ha quedado, leido de la partida
		report.push('');
		report.push('MUNDOS (${listed.length} en la lista)');
		for (i in 0...WORLDS.length)
		{
			var name:String = WORLDS[i];
			var file:OverworldFile = OverworldData.loadCached(name);
			if (file == null) continue;
			var levels:Int = 0;
			var done:Int = 0;
			for (node in file.nodes)
			{
				if (!(OverworldData.canBeCompleted(node) && node.type == 'level')) continue;
				levels++;
				if (OverworldData.isCompleted(name, node.id)) done++;
			}
			report.push('  ${i + 1} $name: ${listed.contains(name) ? 'en la lista' : 'cerrado    '}  niveles $done/$levels  isWorldCleared=${OverworldData.isWorldCleared(name)}');
		}
		report.push('INTERRUPTORES (${cards.length} en la lista)');
		for (line in switchLines) report.push(line);
		report.push('');
		report.push('TUBERIAS del mundo principal (world0) abiertas con esta partida:');
		var hub:OverworldFile = OverworldData.loadCached('world0');
		if (hub != null)
		{
			var open:Array<String> = [];
			var shut:Array<String> = [];
			for (node in hub.nodes)
				if (node.type == 'warp') (OverworldData.isUnlocked('world0', hub, node) ? open : shut).push('${node.id}->${node.world}');
			report.push('  abiertas: ${open.join(', ')}');
			report.push('  cerradas: ${shut.join(', ')}');
		}
		report.push('');
		report.push('Cartas: ${cards.length > 0 ? cards.join(', ') : '(ninguna)'}');
		report.push('BF empieza: $startText');
		report.push('Sin tocar: EXP, llaves, objetos, tienda de Gaster, tutorial, records, codigos y el danmaku.');
		#if sys
		if (Main.isTestRun()) report.push('(prueba con -mute: la partida real NO se ha escrito)');
		#end
	}
}
