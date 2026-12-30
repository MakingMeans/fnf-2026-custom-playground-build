package backend;

import backend.OverworldData;

private typedef Walk = {order:Array<String>, came:Map<String, {before:String, step:backend.MapRoute.RouteStep}>}

/**
 * El beta tester (25/12/2026, docs/PLAN_NOCHE.md): se pasa el modo historia solo, sobre una partida en memoria, jugando como alguien «medianamente bueno
 * tirando para malo». Solo en debug:
 *
 *   -beta <archivo> [-beta-skill 0.5] [-beta-speed 4] [-beta-minutes 40] -mute
 *
 * Con `-beta-lab <lista>`, en vez de jugar el modo historia prueba combinaciones: cada renglon es `cancion|inicio|segundos|cartas|objetos|maldiciones`
 * (`-`, nada), y apunta como acaba cada una.
 *
 * `<archivo>` guarda SU partida (nunca la del jugador) de una sesion a otra; si no existe, empieza de cero con Raymond ya conocida. Al lado escribe
 * `<archivo>.diario.txt`. No simula ninguna tecla: las notas entran por PlayState.keyPressed, y los menus, por Controls.testPresses.
 *
 *  - Las notas: un retraso al azar, y mas fallos cuanto mas seguidas van, en los acordes, en la misma flecha repetida y al final de una cancion larga.
 *  - Las mecanicas: usan la ayuda del bot de siempre solo mientras esta atento (`reacts`).
 *  - El mapa: va al nivel abierto mas cercano; si se atasca, prueba con objetos y cartas, sigue por otro lado y acaba apuntandolo.
 *
 * Dos estrategias (26/12/2026, docs/guides/testing.md): con `-beta-route <lista>` va derecho al final por esos niveles (`mundo/nodo` por renglon, y `#secret` si
 * hacen falta todas sus estrellas), sin mirar nada mas; con `-beta-all`, lo explora todo, lleva lo que pide cada mision, resuelve los candados del TASK KILLER,
 * escribe los codigos de las notas y busca el final bueno. `-beta-demos <carpeta>`: juega los niveles de plataformas con esas soluciones. `-beta-film`:
 * backend/BetaFilm.
 *
 * `-beta-curious` (28/12/2026): ademas, toquetea los menus como alguien que mira: ofrece objetos por las maldiciones, abre la lista de niveles y el mapa en cada
 * mundo nuevo y pulsa cosas al azar, y a veces para una cancion y la sigue, la repite o se sale.
 */
class BetaTester
{
	public static final on:Bool = #if debug Sys.args().contains('-beta') #else false #end;

	#if debug
	static final SKILL:Float = number('-beta-skill', 0.5);
	/** Con habilidad 1 o mas no falla nada: para comprobar que todas las estrellas se pueden sacar. */
	static final ACE:Bool = SKILL >= 1;
	static final SPEED:Float = number('-beta-speed', 4);
	static final MINUTES:Float = number('-beta-minutes', 40);
	/** Tras tantas muertes seguidas en una cancion la deja y prueba otra cosa. */
	static final GIVE_UP:Int = Std.int(number('-beta-giveup', 4));
	/** Notas que se pueden dejar pasar pero son buenas: las esmeraldas de Chaos y las estrellas de Star Gamble. */
	static final WORTH:Array<String> = ['emerald', 'SG Star'];
	/** Y tras tantas en total se le da por superada, para poder seguir: es lo que hay que mirar. */
	static final CUT:Bool = Sys.args().contains('-beta-cut');
	static final HOPELESS:Int = Std.int(number('-beta-hopeless', 9));
	/** Cuantas veces repite un nivel para sacarle las estrellas que le faltan. */
	static inline final STAR_TRIES:Int = 2;
	/** Derecho al final: los niveles por los que va y, de ellos, los que tiene que dejar con todas las estrellas. */
	static var route:Array<String> = null;
	/** Lo explora todo. */
	static final ALL:Bool = Sys.args().contains('-beta-all');
	/** Toquetea los menus, las ofrendas y la pausa. */
	static final CURIOUS:Bool = Sys.args().contains('-beta-curious');
	/** Con estas ya puede con ella: no busca mas. */
	static inline final ENOUGH:Int = 362;

	static function arg(name:String):String
	{
		var at:Int = Sys.args().indexOf(name);
		return at > -1 && at + 1 < Sys.args().length ? Sys.args()[at + 1] : null;
	}

	static function number(name:String, normal:Float):Float
	{
		var text:String = arg(name);
		return text == null ? normal : Std.parseFloat(text);
	}

	// ------------------------------------------------------------------ su partida y su diario
	static var started:Float = 0;
	/** Lo que se apunta entre sesiones: muertes por nivel, intentos por estrellas, lo que ha dejado por imposible... */
	static var memory(get, never):Dynamic;

	static function get_memory():Dynamic
	{
		if (FlxG.save.data.beta == null) FlxG.save.data.beta = {};
		return FlxG.save.data.beta;
	}

	static function remembered(what:String, key:String):Int
	{
		var table:Dynamic = Reflect.field(memory, what);
		var value:Null<Int> = table == null ? null : Reflect.field(table, key);
		return value == null ? 0 : value;
	}

	static function remember(what:String, key:String, value:Int)
	{
		if (Reflect.field(memory, what) == null) Reflect.setField(memory, what, {});
		Reflect.setField(Reflect.field(memory, what), key, value);
	}

	/** Al abrir el juego, con la copia de la partida ya aislada (TestSave): la suya de antes o una nueva. */
	public static function open(copy:Dynamic):Dynamic
	{
		var path:String = arg('-beta');
		started = Sys.time();
		Raymond.debugPC = 'Sam'; // lo que ve ella del PC, inventado: esto se graba
		if (arg('-beta-route') != null) route = [for (line in sys.io.File.getContent(arg('-beta-route')).split('\n')) if (line.trim().length > 0) line.trim()];
		if (sys.FileSystem.exists(path))
		{
			note('--- sigue');
			var before:Dynamic = haxe.Unserializer.run(sys.io.File.getContent(path));
			if (arg('-beta-undo') != null) undo(before, arg('-beta-undo').split(';'));
			return before;
		}
		// lo que ha hecho el jugador de verdad, para comparar
		var marks:Map<String, Float> = copy.songRating;
		var misses:Map<String, Int> = copy.songMisses;
		if (marks != null)
			note('Partida del jugador: ' + [for (song => mark in marks) if (mark > 0) '$song ${Math.round(mark * 1000) / 10}%' + (misses != null && misses.exists(song) ? ' ${misses.get(song)}f' : '')].join(', '));
		ProgressSetter.wipeStory(copy);
		for (field in ['songScores', 'songRating', 'songMisses', 'weekScores', 'achievementsUnlocked', 'achievementsVariables', 'codesUsed']) Reflect.deleteField(copy, field);
		copy.raymondPhase = Raymond.DONE;
		copy.raymondName = 'Sam';
		copy.introSeen = true;
		copy.fullscreen = false;
		note('--- partida nueva, habilidad $SKILL');
		fresh = true;
		return copy;
	}

	/** `-beta-undo "world2x/castillo;~cataclysm;world14/*;>world2x/x2-4"`: como si no hubiera ganado esos nodos (`*`, el mundo entero, ni pisado); con `~`, un nivel de plataformas, y con `>`, donde esta BF. Una vez. */
	static function undo(copy:Dynamic, what:Array<String>)
	{
		var once:String = '${arg('-beta')}.deshecho.txt';
		if (sys.FileSystem.exists(once)) return;
		sys.io.File.saveContent(once, what.join(';'));
		var progress:Map<String, Bool> = copy.overworldProgress;
		for (entry in what)
		{
			if (entry.startsWith('~'))
			{
				(copy.platformsDone : Array<String>).remove(entry.substr(1));
				continue;
			}
			var world:String = entry.replace('>', '').split('/')[0];
			var id:String = entry.split('/')[1];
			if (entry.startsWith('>'))
			{
				copy.overworldPosition = {world: world, node: id, stack: []};
				continue;
			}
			for (key in [for (key in progress.keys()) key])
				if (key.startsWith('$world::') && (id == '*' || key == '$world::$id' || key.startsWith('$world::$id#'))) progress.remove(key);
			if (id == '*' && copy.overworldVisited != null) (copy.overworldVisited : Array<String>).remove(world);
		}
		note('--- deshecho: ' + what.join(' '));
	}

	static var fresh:Bool = false;

	/**
	 * `-beta-start "1-4;1-3;5;4000"`: una partida nueva que empieza mas alla: mundos superados, interruptores, mundo en el que esta BF y EXP
	 * (los numeros de partida.txt). Con sus llaves y objetos clave y, de las misiones, algo mas de la mitad, como quien no las saca todas.
	 */
	static function startLater(text:String)
	{
		var parts:Array<String> = text.split(';');
		var report:Array<String> = [];
		var spec = ProgressSetter.parse('mundos = ${parts[0]}\ninterruptores = ${parts[1]}\nempezar_en = ${parts[2]}', report);
		ProgressSetter.apply(spec, report);
		for (n in spec.worlds)
		{
			var world:String = ProgressSetter.WORLDS[n - 1];
			for (node in OverworldData.loadCached(world).nodes)
			{
				if (node.keyItem != null && node.keyItem.length > 0) Items.giveKey(node.keyItem);
				for (star in OverworldData.stars(node))
				{
					if (star.type == 'normal' || star.type == 'danmaku') continue;
					if (star.type == 'key') OverworldData.giveKey(star.key);
					else if (FlxG.random.bool(45)) OverworldData.setCompleted(world, OverworldData.starKey(node, star), false, false);
				}
			}
		}
		FlxG.save.data.overworldXP = Std.parseInt(parts[3]);
		note('--- empieza con los mundos ${parts[0]} hechos, en ${parts[2]}, EXP ${OverworldData.getXP()}, estrellas ${OverworldData.starPower()}');
	}

	/** Guarda la suya. */
	static function keep()
		sys.io.File.saveContent(arg('-beta'), haxe.Serializer.run(FlxG.save.data));

	static function note(text:String)
	{
		trace('BETA $text');
		var out = sys.io.File.append(arg('-beta') + '.diario.txt', false);
		out.writeString(DateTools.format(Date.now(), '%H:%M:%S') + ' $text\n');
		out.close();
	}

	static function quit(why:String, code:Int = 0)
	{
		note('--- $why');
		keep();
		Sys.exit(code);
	}

	// ------------------------------------------------------------------ las pantallas
	static var cool:Float = 0;
	static var where:String = '';
	static var since:Float = 0;
	static var deadAt:String = null;
	static var songLast:String = null;

	public static function init()
	{
		// la consola de flixel se abre con cada aviso (una animacion que falta) y tapa el juego
		flixel.system.debug.log.LogStyle.WARNING.openConsole = flixel.system.debug.log.LogStyle.ERROR.openConsole = false;
		FlxG.autoPause = false;
		BetaFilm.start();
		FlxG.signals.preUpdate.add(tick);
		FlxG.signals.postUpdate.add(hurry);
		// de que va un parón: lo que tardan las cuentas, el dibujo y lo demas (la tarjeta, la musica), y lo que se ha cargado entonces
		FlxG.signals.preUpdate.add(function()
		{
			clockAt = Sys.time();
			if (PlayState.instance == null || PlayState.instance.cpuControlled) frameAt = 0; // la cancion toca sola (Mondaylovania): no se cuentan fotogramas
		});
		FlxG.signals.postUpdate.add(function() updateTook += Sys.time() - clockAt);
		FlxG.signals.preDraw.add(function() clockAt = Sys.time());
		FlxG.signals.postDraw.add(function() drawTook += Sys.time() - clockAt);
		if (fresh && arg('-beta-start') != null) startLater(arg('-beta-start'));
		var list:String = arg('-beta-lab');
		if (list != null) lab = [for (line in sys.io.File.getContent(list).split('\n')) if (line.trim().length > 0 && line.charAt(0) != '#') line.trim().split('|')];
	}

	/** Todo va mas deprisa, y el sonido con ello. */
	static function hurry()
	{
		var speed:Float = BetaFilm.rolling ? 1 : Std.isOfType(FlxG.state, states.DanmakuState) ? Math.min(SPEED, 2) : SPEED;
		FlxG.timeScale = speed;
		FlxG.autoPause = false;
		#if FLX_PITCH
		if (FlxG.sound.music != null && FlxG.sound.music.playing) @:privateAccess if (FlxG.sound.music._pitch != speed) FlxG.sound.music.pitch = speed;
		for (sound in FlxG.sound.list.members) if (sound != null && sound.playing) @:privateAccess if (sound._pitch != speed) sound.pitch = speed;
		#end
	}

	static function press(action:String, wait:Float = 0.6)
	{
		Controls.testPresses.push(action);
		cool = wait;
	}

	// ------------------------------------------------------------------ las combinaciones
	static var lab:Array<Array<String>> = null;
	static var trial:Array<String> = null;
	static var trialAt:Float = 0;
	static var trialNode:{world:String, node:OverworldNodeFile} = null;

	static function find(song:String):{world:String, node:OverworldNodeFile}
	{
		for (world in OverworldData.listWorlds())
			for (node in OverworldData.loadCached(world).nodes)
				if (node.type == 'level' && node.song != null && Paths.formatToSongPath(node.song) == song) return {world: world, node: node};
		return null;
	}

	/** El game over de siempre, o la pantalla de fallo de Star Gamble. */
	static function deathScreen(name:String):Bool
		return name.indexOf('GameOver') > -1 || name == 'StarGambleOver';

	static function nextTrial()
	{
		if (lab.length < 1) quit('laboratorio acabado', 4);
		if (sys.FileSystem.exists(arg('-beta') + '.para') || (Sys.time() - started) / 60 > MINUTES) quit('turno acabado, quedan ${lab.length}');
		trial = lab.shift();
		sys.io.File.saveContent(arg('-beta-lab'), [for (one in lab) one.join('|')].join('\n'));
		note('LAB> ${trial.join('|')}'); // si se cierra el juego, el ultimo es el culpable
		var some = (text:String) -> text == null || text == '-' || text == '' ? [] : text.split(',');
		var save:Dynamic = FlxG.save.data;
		save.cards = [for (card in Cards.ALL) card.id];
		save.gasterItems = {};
		Cards.giveItem(Cards.POCKET);
		save.cardsEquipped = some(trial[3]);
		save.items = [for (id in some(trial[4])) {id: id, on: true}];
		save.curses = [];
		for (id in some(trial[5])) Curses.give(id);
		PlayState.startOnTime = 0;
		trialNode = find(trial[0]);
		if (trialNode != null)
		{
			states.OverworldState.curWorld = trialNode.world;
			var error:String = states.OverworldState.prepareSong(trialNode.node);
			if (error != null) note('LAB error $error');
		}
		else if (!states.QuickSongState.prepare(trial[0])) // las que no tienen nodo, como en Freeplay
		{
			note('LAB ${trial[0]}: no existe');
			nextTrial();
			return;
		}
		PlayState.startOnTime = Std.parseFloat(trial[1]) * 1000;
		LoadingState.prepareToSong();
		flixel.addons.transition.FlxTransitionableState.skipNextTransIn = true;
		flixel.addons.transition.FlxTransitionableState.skipNextTransOut = true;
		trialAt = Sys.time();
		stops = [];
		frameAt = 0;
		LoadingState.loadAndSwitchState(new PlayState());
		cool = 2;
	}

	static function endTrial(why:String)
	{
		var play:PlayState = PlayState.instance;
		note('LAB ${trial.join('|')} -> $why a los ${Math.round(playedTo / 1000)} s, ${Math.round(mark * 10) / 10}%, $fails fallos, vida ${Math.round(life * 100)}% (minimo ${Math.round(lowest * 100)}%), golpes ${play == null ? -1 : play.attackHits}, ${states.SongTester.memoryReport()}, '
			+ 'activas ${Cards.active.join('+')} ${Items.active.join('+')} ${Curses.active.join('+')}, ${fails > 0 && fails < 12 ? 'fallos en ' + failsAt.join(' ') + ', ' : ''}$cleanings limpiezas de memoria (la mayor, ${Math.round(slowest)} ms), ${stops.length > 0 && stops.length < 15 ? 'parones ' + stops.join(' ') + ', ' : stops.length > 0 ? stops.length + ' parones, ' : ''}quedan ${[for (item in Items.bag()) item.id + (item.on ? '+' : '')].join(',')}');
		trial = null;
		cool = 0.5;
	}

	/** El laboratorio lleva las canciones una detras de otra. Devuelve si se ocupa el. */
	static function experiment(name:String):Bool
	{
		if (lab == null) return false;
		if (trial == null)
		{
			if (cool <= 0) nextTrial();
			return true;
		}
		var whole:Bool = trial[2] == 'todo'; // la cancion entera, y que estrellas da
		if (Sys.time() - trialAt > (whole ? 420 : 150)) endTrial('ATASCADO en $name');
		else if (deathScreen(name)) endTrial('MUERE');
		else if (name == 'ErrorState') endTrial('ERROR');
		else if (name == 'PlayState')
		{
			var play:PlayState = cast FlxG.state;
			if (whole && !play.endingSong) scene(play);
			else if (whole && trialNode == null) endTrial('acaba');
			else if (whole)
			{
				var stats = play.songStats();
				OverworldData.takeStars(trialNode.world, trialNode.node, false, stats.misses, stats.accuracy, stats.hits, stats.space, stats);
				endTrial('acaba: ' + [for (star in OverworldData.stars(trialNode.node)) (OverworldData.hasStar(trialNode.world, trialNode.node, star) ? '[x] ' : '[ ] ') + substates.PreSongSubState.describe(star)].join(' · ')
					+ ' (golpes ${stats.hits}, espacio ${stats.space}, malas ${stats.bad}, contador ${stats.gauge}, propio ${stats.own}, combo ${stats.combo}, precision ${stats.accuracy})');
			}
			else if (Conductor.songPosition / 1000 > Std.parseFloat(trial[1]) + Std.parseFloat(trial[2])) endTrial('aguanta');
			else if (play.endingSong) endTrial('acaba');
			else scene(play);
		}
		else if (name != 'LoadingState')
		{
			press('accept', 0);
			press('ow_accept', 0.9);
		}
		return true;
	}

	static function tick()
	{
		Controls.testPresses = [];
		var top:flixel.FlxState = FlxG.state;
		if (top == null) return;
		while (top.subState != null) top = top.subState;
		var name:String = Type.getClassName(Type.getClass(top)).split('.').pop();
		if (lab != null)
		{
			cool -= FlxG.elapsed;
			experiment(name);
			return;
		}
		if (name != where)
		{
			where = name;
			since = Sys.time();
			cool = 0.6;
			if (name == 'ErrorState') note('ERROR en pantalla: ${songLast}');
			if (deathScreen(name)) died();
			changed(name);
		}
		if (BetaFilm.on) direct(name, top);
		cool -= FlxG.elapsed;
		var stuck:Float = Sys.time() - since;
		if (stuck > (name == 'DanmakuState' || name.startsWith('Raymond') ? 900 : name == 'PlayState' || name == 'StaffRollState' ? 420 : BetaFilm.on ? 240 : 150))
		{
			note('ATASCADO en $name ($songLast), segundo ${Math.round(Conductor.songPosition / 1000)}');
			if (songLast != null) remember('deaths', songLast, HOPELESS);
			quit('sale por estar atascado', 3);
		}
		if (cool > 0) return;
		switch (name)
		{
			case 'OverworldState', 'LoadingState': // el mapa pregunta el mismo (`map`)
			case 'PlayState': scene(cast top);
			case 'PreSongSubState': preSong(cast top);
			case 'PlatformState': platform(cast top);
			case 'RaymondState', 'RaymondFinaleState', 'RaymondFallState': raymond(cast top);
			case 'CodesState': codes(cast top);
			case 'FreeplayState': // al acabar la cancion que abre un codigo: a por el siguiente, o al mapa (con ACEPTAR repetia siempre la primera de la lista)
				cool = 3;
				MusicBeatState.switchState(typing.length > 0 ? new states.CodesState() : new states.OverworldState());
			case 'StaffRollState': if (!BetaFilm.rolling) press('accept', 1.5);
			case 'SoulNoteSubState': press('ow_accept', 1.5);
			case 'ItemGetSubState': press(stuck > 12 ? 'ow_back' : 'ow_accept', 0.8);
			case 'ShopState': shop(cast top);
			case 'InventorySubState' if (CURIOUS): inventory(cast top);
			case 'LevelListSubState' | 'WorldMapSubState' if (CURIOUS): poke(name);
			case 'PauseSubState' if (CURIOUS): pause();
			case 'TetoQuizState':
				if (FlxG.random.bool(55)) press('ow_down', 0.4);
				else press('ow_accept', 0.7);
			case 'DanmakuState': danmaku(cast top);
			case 'MainMenuState', 'TitleState', 'FlashingState': press('accept', 1);
			case 'OverworldTutorialSubState' | 'RaymondInterrupt' | 'FileChatState' if (BetaFilm.rolling): press(name == 'OverworldTutorialSubState' ? 'ow_accept' : 'accept', 2.6);
			default:
				if (deathScreen(name)) lost();
				else
				{
					press('accept', 0.9);
					press(stuck > 40 ? 'ow_back' : 'ow_accept', 0.9);
				}
		}
	}

	// ------------------------------------------------------------------ el curioso
	static var pokes:Int = 0;
	static var paused:Int = -1;

	/** En el mapa, antes de decidir adonde va: true si ha abierto algo. */
	@:access(states.OverworldState)
	static function curious(state:states.OverworldState, world:String):Bool
	{
		if (!CURIOUS) return false;
		var played:Int = Lambda.count(songsDone());
		if (Curses.mine().length > 0 && Curses.offerings().length > 0 && remembered('poked', 'ofrenda $played') < 4) // hasta cuatro seguidas: con una maldicion, Raymond no canta
		{
			remember('poked', 'ofrenda $played', remembered('poked', 'ofrenda $played') + 1);
			note('  va a ofrecer algo: lleva ${Curses.mine().join(', ')} y ${[for (item in Items.bag()) item.id].join(', ')}');
			offering = null;
			state.openSubState(new substates.InventorySubState(state.camHUD));
			cool = 1;
			return true;
		}
		var seen:Int = remembered('poked', world);
		if (seen > 1) return false;
		remember('poked', world, seen + 1);
		pokes = FlxG.random.int(10, 18);
		if (seen < 1) state.openSubState(new substates.LevelListSubState(state.camHUD, world));
		else if (substates.WorldMapSubState.has(world)) state.openSubState(new substates.WorldMapSubState(state.camHUD, world, states.OverworldState.curNodeId));
		else return false;
		cool = 1;
		return true;
	}

	/** Teclas al azar en la lista de niveles o en el mapa, y al final, atras. */
	static function poke(name:String)
	{
		if (pokes-- > 0) press(FlxG.random.getObject(['ow_down', 'ow_up', 'ow_left', 'ow_right', 'ow_accept', 'ow_down', 'ow_right', name == 'WorldMapSubState' ? 'ow_explore' : 'ow_accept']), 0.3);
		else press('ow_back', 0.5);
	}

	/** En la pausa: seguir, repetir o salirse, con las teclas. */
	@:access(substates.PauseSubState)
	static function pause()
	{
		var menu:substates.PauseSubState = Std.downcast(FlxG.state.subState, substates.PauseSubState);
		if (menu == null) return press('accept', 0.8);
		if (menu.confirming != null) return press('accept', 1.5);
		if (paused < 0) paused = FlxG.random.int(0, 2);
		var want:String = ['Resume', 'Restart Song', 'Exit to menu'][paused];
		if (!menu.menuItems.contains(want)) want = 'Resume';
		if (menu.menuItems[menu.curSelected] != want) return press('ui_down', 0.3);
		note('  en la pausa de $songLast: $want');
		press('accept', 1.5);
	}

	static var offering:String = null;

	/** Una ofrenda entera por el inventario, con las mismas teclas que el jugador; uno corriente si lo hay, y si no, el unico. */
	@:access(substates.InventorySubState)
	static function inventory(menu:substates.InventorySubState)
	{
		if (Curses.mine().length < 1 && menu.focus != 'offer_done') return press('ow_back', 0.5);
		switch (menu.focus)
		{
			case 'tabs':
				if (offering != null) press('ow_back', 0.5);
				else press(menu.onCurses ? 'ow_accept' : 'ow_down', 0.4);
			case 'list': press(offering != null ? 'ow_back' : 'ow_accept', 0.5);
			case 'offer':
				var bag = Items.bag();
				var common:Int = Lambda.findIndex(Curses.offerings(), slot -> Curses.failOf(bag[slot].id) > 0);
				if (menu.curOffer != (common < 0 ? 0 : common)) press('ow_down', 0.3);
				else press('ow_accept', 0.6);
			case 'offer_ask':
				if (menu.saidNo) return press('ow_left', 0.4);
				offering = bagId(menu);
				note('  ofrece $offering por ${Curses.mine()[substates.InventorySubState.curCurse]} (falla el ${Curses.failOf(offering)} %)');
				press('ow_accept', 0.6);
			case 'offer_wait': cool = 0.3;
			case 'offer_done':
				note('  la ofrenda ${menu.lifted ? 'funciona' : 'falla'}: le quedan ${Curses.mine().join(', ')}');
				press('ow_accept', 0.8);
			default: press('ow_back', 0.6);
		}
	}

	@:access(substates.InventorySubState)
	static function bagId(menu:substates.InventorySubState):String
		return Items.bag()[Curses.offerings()[menu.curOffer]].id;

	/** El menu de antes de la cancion: si lo que falta es el remix, el remix. */
	static function preSong(menu:substates.PreSongSubState)
	{
		@:privateAccess var second = Lambda.find(OverworldData.stars(menu.node), star -> star.type == 'remix'); // con SOUL no hay ninguna
		@:privateAccess
		if (second != null && menu.hasRemix && menu.remixOpen && !menu.raymond && !menu.remix && !OverworldData.hasStar(menu.world, menu.node, second))
		{
			press('ow_down', 0.6);
			return;
		}
		@:privateAccess
		if (menu.soul != null && soulLeft(menu.world, menu.node) && menu.remixOpen)
		{
			if (!menu.remix) return press('ow_down', 0.6);
			note('  va a por el alma ${menu.soul.soul} (SOUL)');
			remember('soul', menu.soul.soul, remembered('soul', menu.soul.soul) + 1);
		}
		press('ow_accept', 2);
	}

	/** Le falta hablar con el alma de ese nodo: SOUL, con la carta negra puesta. */
	static function soulLeft(world:String, node:OverworldNodeFile):Bool
	{
		var soul = ALL && Cards.slotOpen() ? Souls.at(node) : null;
		return soul != null && !Souls.heard(soul.soul) && OverworldData.isCompleted(world, node.id) && remembered('soul', soul.soul) < 4;
	}

	/** Una escena antes de la cancion: ENTER y mantener ESPACIO. */
	@:access(states.PlayState)
	static function scene(play:PlayState)
	{
		#if VIDEOS_ALLOWED
		if (CUT && play.videoCutscene != null) return play.videoCutscene.skip(); // cortar un video antes de que acabe de abrirse
		#end
		if (CURIOUS && play.startedCountdown && !play.inCutscene && !play.startingSong && !play.endingSong && !play.isDead && songLast != null
			&& Conductor.songPosition > 15000 && remembered('paused', songLast) < 1)
		{
			remember('paused', songLast, 1);
			if (FlxG.random.bool(30))
			{
				paused = -1;
				play.openPauseMenu();
				cool = 0.8;
				return;
			}
		}
		if (play.endingSong && play.betweenSongs != null) return press('accept', 0.5); // el cuadro de Raymond entre dos canciones seguidas (Fate y Gotta Go)
		if (play.startedCountdown && !play.inCutscene) return;
		if (songLast == 'ursed' && Conductor.songPosition > 0) return; // su derrota tarda medio segundo en salir: pulsar ahi la aceptaba al abrirse
		press('accept', 0);
		press('dodge', 0);
		cool = 0;
	}

	// ------------------------------------------------------------------ jugar
	/** Cuando toca la nota que esta pulsando, para juzgarla ahi y no en el fotograma. */
	public static var hitTime:Null<Float> = null;
	static var held:Array<Float> = [];
	static var times:Array<Float> = [];
	static var attentive:Bool = true;
	static var nextRoll:Float = 0;
	static var mark:Float = 0;
	static var fails:Int = 0;
	static var failsAt:Array<String> = []; // en que segundo cada uno
	static var stops:Array<String> = []; // parones de mas de 150 ms de reloj, y en que segundo
	/** Los shaders que se compilan con la cancion en marcha (`ShaderWarmup` los tendria que haber compilado al cargar): sus uniforms, para saber cual es. */
	@:access(openfl.display3D.Context3D)
	static function newPrograms()
	{
		var context = FlxG.stage.context3D;
		if (context == null || context.__programs == null) return;
		var late:Bool = frameAt > 0 && Conductor.songPosition > 1500;
		for (key in context.__programs.keys())
		{
			if (programs.exists(key)) continue;
			programs.set(key, true);
			if (!late) continue;
			var names:Array<String> = [for (line in key.split('\n')) if (line.contains('uniform') && !line.contains('openfl_') && !line.contains('bitmap')) line.trim()];
			stops.push('SHADER@${Math.round(Conductor.songPosition / 100) / 10}[${names.slice(names.length > 3 ? 3 : 0, 8).join(' ')}]');
			if (names.length == 0 && arg('-beta-lab') != null) sys.io.File.saveContent('${arg('-beta-lab')}.shader-${Math.round(Conductor.songPosition / 100) / 10}.txt', key);
		}
	}

	static var programs:Map<String, Bool> = [];
	static var frameAt:Float = 0;
	static var clockAt:Float = 0;
	static var updateTook:Float = 0;
	static var drawTook:Float = 0;
	/** Las limpiezas de memoria del motor en esta cancion y lo que tardo la mayor (ms). Un objeto que nadie usa las delata: tras una, ya no esta. */
	static var cleanings:Int = 0;
	static var slowest:Float = 0;
	static var canary:cpp.vm.WeakRef<Dynamic>;
	static function collected():Bool
	{
		if (canary != null && canary.get() != null) return false;
		canary = new cpp.vm.WeakRef<Dynamic>({alive: true});
		return true;
	}
	/** Imagenes y sonidos leidos del disco desde el ultimo fotograma (`Paths`). */
	public static var loads:Array<String> = [];
	static var life:Float = 1;
	static var lowest:Float = 2;
	/** Hasta donde ha llegado (ms): al morir, Conductor ya va por otro lado. */
	static var playedTo:Float = 0;
	static var before:Float = 0; // playedTo del fotograma anterior

	/** Un evento del chart que tarda en hacerse: lo que para la cancion. */
	public static function took(event:String, seconds:Float)
		if (seconds > 0.06) stops.push('$event ${Math.round(seconds * 1000)}ms');

	/** Reparte lo que tarda algo entre sus trozos: apunta los que pasan de 40 ms desde la marca anterior (sin nombre, solo pone el reloj a cero). */
	public static function split(?what:String)
	{
		if (!on) return;
		if (what != null && Sys.time() - splitAt > 0.04) stops.push('$what ${Math.round((Sys.time() - splitAt) * 1000)}ms');
		splitAt = Sys.time();
	}

	static var splitAt:Float = 0;

	public static function holding(lane:Int):Bool
		return on && lane < held.length && held[lane] > before;

	/** Si en este momento le sale la mecanica (el bot la hace por el). */
	public static function reacts():Bool
	{
		if (!on) return false;
		if (Math.abs(Conductor.songPosition - nextRoll) > 6000 || Conductor.songPosition >= nextRoll)
		{
			nextRoll = Conductor.songPosition + FlxG.random.float(700, 2200);
			attentive = ACE || FlxG.random.bool(64 + 32 * SKILL);
		}
		return attentive;
	}

	/** Lo que saca en una hoja de dibujo, de 0 a 100. */
	public static function drawing():Float
		return ACE ? 100 : FlxG.random.float(35 + 50 * SKILL, 100);

	public static function newSong(play:PlayState)
	{
		held = [for (lane in 0...play.playerStrums.length) 0];
		nextRoll = 0;
		cleanings = 0;
		slowest = 0;
		lowest = 2;
		songLast = Song.loadedSongName;
		times = [for (note in play.unspawnNotes) if (note.mustPress && !note.isSustainNote && !note.ignoreNote) note.strumTime];
		times.sort((a, b) -> a < b ? -1 : a > b ? 1 : 0);
	}

	/** Notas por segundo alrededor de ese momento. */
	static function pace(time:Float):Float
	{
		var low:Int = 0;
		var high:Int = times.length;
		while (low < high)
		{
			var mid:Int = (low + high) >> 1;
			if (times[mid] < time - 700) low = mid + 1;
			else high = mid;
		}
		var count:Int = 0;
		while (low < times.length && times[low] <= time + 700)
		{
			low++;
			count++;
		}
		return count / 1.4;
	}

	static function plan(play:PlayState, note:objects.Note):{at:Float, lane:Int, done:Bool}
	{
		var time:Float = note.strumTime;
		var skip:Bool = note.ignoreNote && !WORTH.contains(note.noteType); // dejarla pasar no cuesta: casi siempre, porque es mala
		if (ACE)
		{
			var bad:Bool = skip || note.hitCausesMiss || (note.blockColor.length > 0 && !Cards.has(note.blockColor));
			return {at: time + gauss() * 5, lane: bad ? -1 : note.noteData, done: false};
		}
		if (skip || note.hitCausesMiss) // una mala: a veces se le va el dedo
			return {at: time + gauss() * 30, lane: FlxG.random.bool(9 - 8 * SKILL) ? note.noteData : -1, done: false};
		if (note.blockColor.length > 0 && !Cards.has(note.blockColor)) return {at: time, lane: -1, done: false};

		var fast:Float = pace(time);
		var tired:Float = 1 + Conductor.songPosition / 60000 * 0.05;
		var known:Float = Math.max(0.6, Math.pow(0.93, remembered('tries', songLast))); // cada intento le sale algo mejor
		var miss:Float = 0.012 + 0.6 / (1 + Math.exp(-(fast * tired - (5 + 9 * SKILL)) / 1.0));
		var near:Int = 0;
		var jack:Bool = false;
		for (other in play.notes.members)
			if (other != null && other != note && other.mustPress && !other.isSustainNote)
			{
				if (Math.abs(other.strumTime - time) < 4) near++;
				else if (other.noteData == note.noteData && Math.abs(other.strumTime - time) < 140) jack = true;
			}
		if (near > 0) miss += 0.015 * near;
		if (jack) miss += 0.04;
		if (play.playerStrums.members[note.noteData] != null && play.playerStrums.length > 4) miss += 0.03; // seis teclas
		miss *= known;
		var spread:Float = (34 - 14 * SKILL + 4 * Math.max(0, fast - 4)) * known;
		if (FlxG.random.float() < miss) return {at: time + gauss() * spread, lane: FlxG.random.bool(45) ? (note.noteData + FlxG.random.int(1, 3)) % 4 : -1, done: false};
		return {at: time + 5 + FlxMath.bound(gauss() * spread, -130, 130), lane: note.noteData, done: false};
	}

	static function gauss():Float
		return Math.sqrt(-2 * Math.log(Math.max(1e-9, FlxG.random.float()))) * Math.cos(2 * Math.PI * FlxG.random.float());

	/** Un fotograma de cancion (PlayState.update, antes de mirar las notas). */
	@:access(states.PlayState)
	public static function frame(play:PlayState)
	{
		var clock:Float = Sys.time();
		var cleaned:Bool = collected();
		if (cleaned && frameAt > 0)
		{
			cleanings++;
			slowest = Math.max(slowest, (clock - frameAt) * 1000);
		}
		if (play.startingSong || play.paused) frameAt = 0;
		else
		{
			if (frameAt > 0 && clock - frameAt > 0.15)
				stops.push('${Math.round((clock - frameAt) * 1000)}ms@${Math.round(Conductor.songPosition / 100) / 10}(cuentas ${Math.round(updateTook * 1000)} dibujo ${Math.round(drawTook * 1000)}${cleaned ? ' limpieza de memoria' : ''}${loads.length > 0 ? ' ' + loads.slice(0, 4).join(' ') : ''})');
			frameAt = clock;
		}
		updateTook = drawTook = 0;
		if (loads.length > 0) loads = [];
		newPrograms();
		mark = play.ratingPercent * 100;
		if (play.songMisses > fails) failsAt.push('${Math.round(Conductor.songPosition / 100) / 10}');
		else if (play.songMisses < fails) failsAt = [];
		fails = play.songMisses;
		life = play.health / 2;
		if (play.paused || play.endingSong || play.startingSong || !play.generatedMusic) return;
		lowest = Math.min(lowest, life);
		before = playedTo; // suelta las largas un fotograma tarde: a x4, con pocos FPS, la cola se quedaba sin tocar
		var now:Float = playedTo = Conductor.songPosition;
		if (before > now || now - before > 1000) before = now;
		for (lane in 0...play.playerStrums.length)
			if (held[lane] > 0 && before >= held[lane])
			{
				held[lane] = 0;
				play.keyReleased(lane);
			}
		for (note in play.notes.members.copy())
		{
			if (note == null || !note.exists || !note.alive || !note.mustPress || note.isSustainNote || note.wasGoodHit || note.tooLate) continue;
			var todo:{at:Float, lane:Int, done:Bool} = note.extraData.get('beta');
			if (todo == null) note.extraData.set('beta', todo = plan(play, note));
			if (todo.done || todo.at > now) continue;
			todo.done = true;
			if (todo.lane < 0) continue;
			// a x4, un tiron del ordenador son muchos ms de cancion: la nota pasaba de largo sin que nadie la viera a tiempo
			var off:Float = todo.at - note.strumTime;
			if (off > -Conductor.safeZoneOffset * note.earlyHitMult && off < Conductor.safeZoneOffset * note.lateHitMult) note.canBeHit = true;
			hitTime = todo.at;
			play.keyPressed(todo.lane);
			hitTime = null;
			var early:Float = !ACE && note.sustainLength > 500 && FlxG.random.bool(12 - 9 * SKILL) ? FlxG.random.float(0.2, 0.6) * note.sustainLength : 0;
			held[todo.lane] = Math.max(now, note.strumTime + note.sustainLength - early) + 60;
		}
	}

	// ------------------------------------------------------------------ perder y ganar
	static function died()
	{
		deadAt = '${Math.round(playedTo / 1000)} s';
		remember('deaths', songLast, remembered('deaths', songLast) + 1);
		remember('tries', songLast, remembered('tries', songLast) + 1);
		remember('row', songLast, remembered('row', songLast) + 1);
		if (remembered('deaths', songLast) < 2 && ('' + songLast) != 'null') BetaFilm.take('muerte', '${place()} · muere (${Math.round(mark)} %, $fails fallos)', 3.5);
		note('  muere en $songLast a los $deadAt de ${Math.round(songLength())} s, ${Math.round(mark * 10) / 10}%, $fails fallos (van ${remembered('deaths', songLast)}), ${states.SongTester.memoryReport()}');
	}

	static function songLength():Float
		return times.length > 0 ? times[times.length - 1] / 1000 : 0;

	static function lost()
	{
		// en las canciones de Raymond no hay BACK: se repiten hasta que salgan
		var tired:Bool = remembered('row', songLast) >= GIVE_UP && (!Raymond.playing || RaymondFinale.canLeave());
		trace('BETA lost ${songLast}: seguidas ${remembered('row', songLast)}, ${tired ? 'vuelve al mapa' : 'reintenta'}');
		var gamble:substates.StarGambleOver = Std.downcast(FlxG.state.subState, substates.StarGambleOver);
		if (gamble != null && StarGamble.story && tired) // ahi no hay BACK: se rinde
		{
			if (!gamble.givingUp) return press('ui_right', 0.5);
			remember('row', songLast, 0);
			note('  se rinde en Star Gamble');
			return press('accept', 2.5);
		}
		press(tired ? 'back' : 'accept', 2.5);
	}

	/** De vuelta en el mapa: como ha ido. */
	static function report(world:String, node:String)
	{
		if (songLast == null) return;
		var won:Bool = OverworldData.isCompleted(world, node);
		var file = OverworldData.loadCached(world);
		var level = OverworldData.findNode(file, node);
		var stars:Array<String> = [];
		if (level != null && level.type == 'level')
			for (star in OverworldData.stars(level)) stars.push((OverworldData.hasStar(world, level, star) ? '[x] ' : '[ ] ') + substates.PreSongSubState.describe(star));
		note('$world/$node $songLast: ${won ? 'superada' : 'sin superar'}, ${Math.round(mark * 10) / 10}%, $fails fallos, vida ${Math.round(life * 100)}% (minimo ${Math.round(lowest * 100)}%), muertes ${remembered('deaths', songLast)}, '
			+ 'EXP ${OverworldData.getXP()}, estrellas ${OverworldData.starPower()} | ${stars.join(' · ')}');
		remember('tries', songLast, remembered('tries', songLast) + 1);
		if (won) remember('row', songLast, 0);
		songLast = null;
	}

	// ------------------------------------------------------------------ el danmaku
	@:access(states.DanmakuState)
	static function danmaku(state:states.DanmakuState)
	{
		states.DanmakuState.bot = true;
		songLast = 'danmaku ' + state.levelId;
		filmDanmaku(state);
		if (state.phase == 'over')
		{
			if (!danmakuTold)
			{
				danmakuTold = true;
				remember('deaths', songLast, remembered('deaths', songLast) + 1);
				note('  pierde en $songLast, segundo ${Math.round(state.stageTime)}, ataque ${state.attackIndex} (van ${remembered('deaths', songLast)})');
			}
			press('accept', 1.5);
			return;
		}
		danmakuTold = false;
		if (state.menuMode == 'pause') press('accept', 1);
		if (state.phase == 'clear') press('accept', 1.5);
	}

	static var danmakuTold:Bool = false;
	static var slowUntil:Float = 0;
	static var asleep:Float = 0;

	/** El bot del danmaku se despista de vez en cuando: durante un momento no se mueve. */
	public static function distracted(elapsed:Float):Bool
	{
		if (!on) return false;
		asleep -= elapsed;
		if (asleep < -FlxMath.lerp(2, 6, SKILL)) asleep = FlxG.random.float(0.1, 0.55);
		return asleep > 0;
	}

	// ------------------------------------------------------------------ la tienda
	static var shopSteps:Int = 0;
	static var shopWish:Array<String> = [];

	@:access(states.ShopState)
	static function shop(state:states.ShopState)
	{
		if (state.view == null || state.leaving) return;
		var screen:String = state.view.screen;
		if (BetaFilm.rolling && (screen == 'talk' || state.typing())) // que se pueda leer
		{
			if (state.typing())
			{
				cool = 0.15;
				readFrom = Sys.time();
				return;
			}
			if (Sys.time() - readFrom < 1.3) return;
		}
		BetaFilm.photo('tienda-${state.owner.id}-$screen', 0.7);
		if (++shopSteps > 160)
		{
			press('ow_back', 0.7);
			return;
		}
		switch (screen)
		{
			case 'main':
				var wish:String = shopWish.shift();
				var row:Int = wish == null ? -1 : Lambda.findIndex(state.view.rows, one -> one.name.toLowerCase().indexOf(wish) > -1);
				if (wish == null) press('ow_back', 1);
				else if (row < 0) cool = 0.1;
				else
				{
					state.moveTo(row);
					press('ow_accept', 0.8);
				}
			case 'topics':
				state.moveTo(FlxG.random.int(0, state.view.rows.length - 1));
				if (topicsLeft-- > 0) press('ow_accept', 0.9);
				else press('ow_back', 0.9);
			case 'buy':
				var money:Int = OverworldData.getXP();
				var list:Array<String> = wishes();
				var want:Int = Lambda.findIndex(state.view.rows, row -> row.stars == null && row.picture != null && list.contains(row.picture) && Std.parseInt(row.price.split(' ')[0].split(',').join('')) <= money);
				if (want > -1 && wishesLeft-- > 0)
				{
					state.moveTo(want);
					note('  tienda: necesita ${state.view.rows[want].picture} (${state.view.rows[want].price}), tiene $money');
					press('ow_accept', 0.9);
					return;
				}
				var can:Array<Int> = saving() ? [] : [for (i => row in state.view.rows) if (row.stars == null && Std.parseInt(row.price.split(' ')[0].split(',').join('')) <= money * 0.7) i];
				if (buysLeft-- > 0 && can.length > 0)
				{
					state.moveTo(can[FlxG.random.int(0, can.length - 1)]);
					note('  tienda: quiere ${state.view.rows[state.view.row].name} (${state.view.rows[state.view.row].price}), tiene $money');
					press('ow_accept', 0.9);
				}
				else press('ow_back', 0.9);
			case 'sell': press('ow_back', 0.9);
			case 'pray':
				if (prayed || !Curses.canPray()) press('ow_back', 0.9);
				else
				{
					prayed = true;
					note('  reza: ${state.view.rows[state.view.row].name}, lleva ${Curses.mine().join(', ')}, EXP ${OverworldData.getXP()}');
					press('ow_accept', 0.9);
				}
			case 'talk': press('ow_accept', 0.5);
			default: // una pregunta
				if (state.typing()) press('ow_accept', 0.4);
				else if (state.view.choice == 0) press('ow_right', 0.4);
				else press('ow_accept', 0.8);
		}
	}

	static var topicsLeft:Int = 0;
	static var buysLeft:Int = 0;
	static var prayed:Bool = false;

	/** Lo que quiere comprar antes que nada: el hueco de carta, el objeto glitcheado y lo que pide la mision que le falta. */
	static function wishes():Array<String>
	{
		var list:Array<String> = [];
		if (!Cards.slotOpen()) list.push(Cards.POCKET);
		if (route != null && Items.freeSlots() > 0)
			for (id in ['one_up', 'super_mushroom', 'energy_drink']) if (!hasItem(id)) list.push(id); // el que va derecho compra vidas
		if (!ALL) return list;
		if (Items.hasKey(Items.NOTE_OF_CODE) && !Items.hasKey(Items.GLITCHED) && !TaskKiller.done()) list.push(Items.GLITCHED);
		if (Items.freeSlots() > 1)
			for (id in ['skull', 'gold_coin'])
				if (!hasItem(id) && needed(id)) list.push(id);
		return list;
	}

	static inline function hasItem(id:String):Bool
		return Lambda.exists(Items.bag(), item -> item.id == id);

	/** Alguna mision de «llevando» que le falta pide ese objeto. */
	static function needed(id:String):Bool
	{
		for (world in OverworldData.listWorlds())
			for (node in OverworldData.loadCached(world).nodes)
				if (OverworldData.isCompleted(world, node.id) && Lambda.exists(OverworldData.stars(node), star -> star.type == 'with' && star.key == id && !OverworldData.hasStar(world, node, star))) return true;
		return false;
	}

	/** El objeto glitcheado cuesta 6767: con la nota en la mano, no gasta en otra cosa. */
	static function saving():Bool
		return ALL && Items.hasKey(Items.NOTE_OF_CODE) && !Items.hasKey(Items.GLITCHED) && !TaskKiller.done();

	static var wishesLeft:Int = 0;
	static var readFrom:Float = 0;

	static function enterShop()
	{
		shopSteps = 0;
		wishesLeft = 3;
		topicsLeft = 3;
		buysLeft = 2;
		prayed = false;
		shopWish = Curses.mine().length > 0 && Curses.canPray() ? ['pray', 'talk', 'buy'] : ['talk', 'buy'];
	}

	// ------------------------------------------------------------------ el mapa
	static var level:String = null;
	static var lastSpot:String = '';
	static var laps:Map<String, Int> = [];

	/** BF esta parado y se puede mover (OverworldState.updateInput). Devuelve true: las teclas de verdad no cuentan. */
	@:access(states.OverworldState)
	@:access(backend.MapRoute)
	public static function map(state:states.OverworldState):Bool
	{
		if (!on) return false;
		if (cool > 0 || lab != null) return true;
		cool = 0.25;
		var world:String = states.OverworldState.curWorld;
		var here:String = states.OverworldState.curNodeId;
		var node:OverworldNodeFile = state.getCurrentNode();
		if (node == null) return true;
		if (songLast != null && level != null) report(level.split('/')[0], level.split('/')[1]);
		if (songLast == null) level = null;
		keep();
		if (sys.FileSystem.exists(arg('-beta') + '.para')) quit('pausa'); // hay que compilar
		if ((Sys.time() - started) / 60 > MINUTES) quit('fin de la sesion en $world/$here: ${done()}');
		if (RaymondCastles.pending != null) // se cerro el juego antes de la charla
		{
			RaymondCastles.fromMap = true;
			RaymondCastles.backToMap();
			cool = 3;
			return true;
		}

		if (ALL && RaymondFinale.ended) quit('FINAL BUENO visto: ${done()}', 4);
		if (ALL && quest(state)) return true;
		if (curious(state, world)) return true;
		if (route != null && RaymondFinale.seen(2) + RaymondFinale.seen(3) > 0 || OverworldData.isCompleted('world14', 'castillo-final') && route != null && RaymondFinale.step == null)
			quit('ha llegado al final: ${done()}', 4);

		var goal:Array<backend.MapRoute.RouteStep> = null;
		var stage:Int = -1;
		var walk = explore('$world/$here');
		lacking = poor();
		while (goal == null && ++stage < 4) goal = search(walk, stage);
		if (lacking && remembered('filmed', 'pobre') < 1)
		{
			remember('filmed', 'pobre', 1);
			note('le faltan estrellas para Raymond (${OverworldData.starPower()} de ${RaymondFinale.SURVIVE_STARS}): vuelve a por mas');
		}
		if (goal == null)
		{
			quit('no le queda nada que hacer: ${done()}', 4);
			return true;
		}
		var spot:String = '$world/$here';
		laps.set(spot, (laps.exists(spot) ? laps.get(spot) : 0) + 1);
		if (laps.get(spot) > 60)
		{
			note('DA VUELTAS en $spot');
			quit('sale por dar vueltas', 5);
		}

		if (goal.length < 1) return enter(state, world, node);
		var step = goal[0];
		if (step.next != null)
		{
			state.enterNode();
			cool = 1;
			return true;
		}
		// por la tecla que tendria que pulsar un jugador
		for (dir in [[-1, 0], [1, 0], [0, -1], [0, 1]])
		{
			state.tryWalk(dir[0], dir[1]);
			if (!state.walking) continue;
			if (state.walkPath == step.path) return true;
			state.walking = false;
			state.walkQueue = [];
			state.walkTarget = null;
			state.eventAhead = null;
		}
		if (remembered('nokey', '$spot>${step.to}') < 1)
		{
			remember('nokey', '$spot>${step.to}', 1);
			note('SIN TECLA para ir de $spot a ${step.to}');
		}
		state.walkAlong(step.path, node);
		return true;
	}

	/** Entra en el nodo donde esta. */
	@:access(states.OverworldState)
	static function enter(state:states.OverworldState, world:String, node:OverworldNodeFile):Bool
	{
		level = '$world/${node.id}';
		if (node.type == 'shop')
		{
			enterShop();
			remember('shops', level, remembered('shops', level) + 1);
			remember('shopAt', level, Lambda.count(songsDone()));
			note('entra en la tienda $level (visita ${remembered('shops', level)}), EXP ${OverworldData.getXP()}');
			state.enterNode();
			cool = 1;
			return true;
		}
		if (node.type == 'level' && node.song != null && node.song.length > 0)
		{
			var beaten:Bool = OverworldData.isCompleted(world, node.id);
			var deaths:Int = remembered('deaths', Paths.formatToSongPath(node.song));
			if (!beaten && deaths >= HOPELESS)
			{
				note('IMPOSIBLE para el: $level (${node.song}); se le da por superada');
				OverworldData.setCompleted(world, node.id);
				states.OverworldState.switchToMap(true);
				cool = 2;
				return true;
			}
			if (beaten) remember('stars', level, remembered('stars', level) + 1);
			if (!outfit(world, node)) gear(node, deaths);
			remember('visits', level, remembered('visits', level) + 1);
			if (remembered('visits', level) == 1) BetaFilm.take('mapa', '${where0(world)} · ${node.name}', 3.2);
			filmFrom = -1;
			states.OverworldState.reopenMenu = null;
		}
		state.enterNode();
		cool = 1;
		return true;
	}

	/** Lo que pide la mision que falta (una carta, un objeto o ir sin nada). true: ya va vestido para ella. */
	static function outfit(world:String, node:OverworldNodeFile):Bool
	{
		if (!ALL) return false;
		var missing:Array<OverworldMission> = [for (star in OverworldData.stars(node)) if (!OverworldData.hasStar(world, node, star)) star];
		for (id in Cards.equipped().copy()) Cards.toggle(id);
		for (item in Items.bag()) item.on = false;
		if (soulLeft(world, node))
		{
			Cards.toggle('black');
			return true;
		}
		for (star in missing)
		{
			if (star.type != 'with') continue;
			if (Cards.info(star.key) != null)
			{
				if (!Cards.has(star.key) || !Cards.slotOpen()) continue;
				Cards.toggle(star.key);
				note('  lleva la carta ${star.key} por la mision');
				return true;
			}
			var bag = Items.bag();
			for (i in 0...bag.length)
				if (bag[i].id == star.key && Items.use(i))
				{
					note('  lleva ${star.key} por la mision');
					return true;
				}
		}
		if (world == 'world3x' && Cards.has('black') && Cards.slotOpen()) // sin ella no se pueden pulsar las flechas negras: ni full combo ni Love Letter
		{
			Cards.toggle('black');
			note('  lleva la carta black por las flechas negras');
			return true;
		}
		if (node.song == 'gospel' && Cards.has('blue') && Cards.slotOpen()) Cards.toggle('blue');
		return true;
	}

	/** Si volviendo a jugarla puede sacar algo de lo que le falta. */
	static function doable(world:String, node:OverworldNodeFile):Bool
	{
		for (star in OverworldData.stars(node))
		{
			if (OverworldData.hasStar(world, node, star)) continue;
			switch (star.type)
			{
				case 'with':
					if (Cards.info(star.key) != null ? Cards.has(star.key) && Cards.slotOpen() : hasItem(star.key)) return true;
				case 'revive' | 'hearts' if (ACE): // para esas hay que hacerlo mal
				case 'raymond':
				default:
					if (remembered('stars', '$world/${node.id}') < STAR_TRIES) return true;
			}
		}
		return false;
	}

	/** Con dos muertes gasta un objeto; con una, prueba otra carta. */
	static function gear(node:OverworldNodeFile, deaths:Int)
	{
		var cards:Array<String> = Cards.owned();
		if (route != null && deaths == 0 && cards.length > 0 && Cards.slotOpen() && Cards.equipped().length < 1)
		{
			// el que va derecho se pone siempre la que mas ayuda de las que tiene
			var best:String = Lambda.find(['brown', 'blue', 'yellow', 'orange', 'purple'], id -> cards.contains(id));
			if (best != null) Cards.toggle(best);
			if (best != null) note('  se pone la carta $best');
		}
		if (deaths > 0 && cards.length > 0 && Cards.slotOpen())
		{
			for (id in Cards.equipped().copy()) Cards.toggle(id);
			var pick:String = cards[FlxG.random.int(0, cards.length - 1)];
			Cards.toggle(pick);
			note('  se pone la carta $pick');
		}
		if (deaths < 2) return;
		var bag = Items.bag();
		for (i in 0...bag.length)
			if (!bag[i].on && Items.use(i))
			{
				note('  usa ${bag[i].id}');
				break;
			}
	}

	static function songsDone():Array<String>
		return [for (key => value in (FlxG.save.data.overworldProgress : Map<String, Bool>) ?? new Map<String, Bool>()) if (value && key.indexOf('#') < 0) key];

	static function done():String
		return '${songsDone().length} niveles, ${OverworldData.starPower()} estrellas, EXP ${OverworldData.getXP()}, logros ${Achievements.achievementsUnlocked.length}, '
			+ 'objetos ${[for (item in Items.bag()) item.id].join('+')}, llaves ${Items.keys().join('+')}, cartas ${Cards.owned().join('+')}, maldiciones ${Curses.mine().join('+')}';

	// ------------------------------------------------------------------ los candados del TASK KILLER y los codigos
	static var typing:Array<String> = [];
	static var letter:Int = 0;

	/** Lo que se hace fuera del mapa: la pantalla de codigos y, fuera del juego, los ocho candados (backend/TaskKiller). true: se ha ido a ello. */
	@:access(backend.TaskKiller)
	static function quest(state:states.OverworldState):Bool
	{
		if (Items.hasKey(Items.GLITCHED) && !TaskKiller.done())
		{
			if (!TaskKiller.started()) return typeCodes(['ARG_SYBER_' + TaskKiller.number()]);
			if (remembered('quest', 'locks') < 1)
			{
				remember('quest', 'locks', 1);
				BetaFilm.card('FUERA DEL JUEGO', 'El código deja una carpeta en Documentos con una página de ocho candados: cifrados, morse, un espectrograma...\nEl tester resuelve los siete primeros y apunta las palabras en un archivo. El octavo viene partido en dos.');
				solve(7);
			}
			if (TaskKiller.step >= TaskKiller.TOLD)
			{
				if (remembered('quest', 'locks') < 2)
				{
					remember('quest', 'locks', 2);
					BetaFilm.card('FUERA DEL JUEGO', 'Con la mitad que ha contado Gaster, el octavo candado se abre. Ya están las ocho palabras.');
					solve(8);
				}
				if (remembered('quest', 'verify') < 3)
				{
					remember('quest', 'verify', remembered('quest', 'verify') + 1);
					return typeCodes(['VERIFY_BUILD_' + TaskKiller.verifyNumber()]);
				}
			}
		}
		// las seis notas: cada codigo es de una de las seis almas
		var notes:Array<String> = states.CodesState.notes();
		if (notes.length >= 6 && !Souls.heardAll() && remembered('quest', 'souls') < 1)
		{
			remember('quest', 'souls', remembered('quest', 'souls') + 1);
			return typeCodes(notes.copy());
		}
		return false;
	}

	/** Las palabras de los candados, en el `.env` de su carpeta (en una prueba, raymond_test). */
	@:access(backend.TaskKiller)
	static function solve(count:Int)
	{
		var right:Array<String> = TaskKiller.answers(TaskKiller.seed());
		Raymond.leave(TaskKiller.ENV_FILE, [for (i => key in TaskKiller.KEYS) '$key=${i < count ? right[i] : ''}'].join('\r\n') + '\r\n');
		note('resuelve $count candados: ${right.slice(0, count).join(' ')}');
	}

	static function typeCodes(list:Array<String>):Bool
	{
		typing = list;
		letter = 0;
		note('va a la pantalla de codigos: ${list.join(', ')}');
		MusicBeatState.switchState(new states.CodesState());
		cool = 3;
		return true;
	}

	@:access(states.CodesState)
	static function codes(state:states.CodesState)
	{
		if (typing.length < 1)
		{
			press('back', 1.6);
			return;
		}
		if (!state.canMove) // ha contestado algo
		{
			press('accept', 1.6);
			return;
		}
		if (state.tvFiles != null)
		{
			press('back', 1.2);
			return;
		}
		var code:String = typing[0];
		if (letter == 0)
		{
			state.codesText.text = '';
			state.codesText.alpha = 1;
			state.caretPos = 0;
			state.focused = false;
			state.startTyping();
		}
		if (letter < code.length)
		{
			state.typeText(code.charAt(letter++));
			cool = 0.07;
			return;
		}
		typing.shift();
		letter = 0;
		note('  escribe $code');
		state.submit();
		cool = 2.6;
	}

	// ------------------------------------------------------------------ Raymond
	static var keyFor:Dynamic = null;
	static var keyAt:Float = 0;
	static var optionTimes:Int = 0;
	static var closedOnce:Bool = false;

	/** Lee, elige y escribe como un jugador; grabando, sin prisa. */
	@:access(states.RaymondState)
	@:access(states.RaymondFinaleState)
	static function raymond(state:states.RaymondState)
	{
		var calm:Bool = BetaFilm.rolling;
		var finale:states.RaymondFinaleState = Std.downcast(state, states.RaymondFinaleState);
		if (Raymond.phase == Raymond.SCARED && !closedOnce) // en las pruebas no se cierra: sigue sobre negro
		{
			closedOnce = true;
			BetaFilm.card('FUERA DEL JUEGO', 'Un susto a pantalla completa, y el juego se cierra y se vuelve a abrir solo,\nya con su nombre y su icono cambiados.');
		}
		if (finale != null && finale.typing) // el codigo de 32
		{
			var code:String = Raymond.code();
			if (finale.typed.length < code.length)
			{
				finale.addLetters(code.charAt(finale.typed.length));
				cool = 0.09;
			}
			else
			{
				finale.submit();
				cool = 1.5;
			}
			return;
		}
		if (finale != null && finale.waitKey != null) // un boton, una vineta sin texto o el rotulo del final
		{
			if (keyFor != finale.waitKey)
			{
				keyFor = finale.waitKey;
				keyAt = Sys.time();
			}
			if (Sys.time() - keyAt > (calm ? 4.2 : 0.4)) press('accept', 0.5);
			return;
		}
		switch (Std.string(state.mode))
		{
			case RAYMOND_NAME: typeInto(state, 'Sam');
			case RAYMOND_CARD: typeInto(state, Raymond.debugKeyCard());
			case RAYMOND_OPTIONS:
				var first:String = state.options.length > 0 ? state.options[0].text : '';
				if (first == 'ENTER KEY CARD' && state.shopOpened < 1) // antes, a por la key card
				{
					if (state.row == 0) return press('ui_right', 0.8);
					BetaFilm.card('FUERA DEL JUEGO', 'Se abre su programa, The Offering Box, con una tienda inventada donde se compra la key card.\nLa tarjeta también es inventada: empieza por 0000 y no sale nada del PC.');
				}
				else if (first == 'ENTER KEY CARD' && state.row != 0) return press('ui_left', 0.8);
				press('accept', 1);
			case RAYMOND_TALK:
				if (state.speaker == null) return press('accept', 0.6);
				if (!state.speaker.finished)
				{
					readFrom = Sys.time();
					if (!calm) press('accept', 0.12);
				}
				else if (!calm || Sys.time() - readFrom > 1.5) press('accept', 0.15);
			default: cool = 0.1;
		}
	}

	// el modo de RaymondState es privado de su archivo: por su numero
	static inline final RAYMOND_TALK:String = '1';
	static inline final RAYMOND_OPTIONS:String = '3';
	static inline final RAYMOND_NAME:String = '2';
	static inline final RAYMOND_CARD:String = '4';

	@:access(states.RaymondState)
	static function typeInto(state:states.RaymondState, text:String)
	{
		if (state.cool > 0) return;
		var now:String = state.value.split('-').join('');
		var all:String = text.split('-').join('');
		if (now.length < all.length)
		{
			state.type(all.charAt(now.length));
			cool = 0.13;
		}
		else press('accept', 1.2);
	}

	// ------------------------------------------------------------------ los niveles de plataformas
	static var platformAt:Float = 0;
	static var platformFor:states.PlatformState = null;

	/** La solucion grabada de ese nivel (`-beta-demos <carpeta>`); con mas de tres cartas, la que pasa por los bloques puestos. null si no hay. */
	public static function solution(level:String):{hold:Int, acts:Array<Int>}
	{
		var folder:String = arg('-beta-demos');
		if (folder == null) return null;
		var files:Array<String> = ['$folder/$level.json'];
		if (Cards.owned().length > 3) files.unshift('$folder/${level}_todos.json');
		for (file in files)
			if (sys.FileSystem.exists(file)) return haxe.Json.parse(sys.io.File.getContent(file));
		return null;
	}

	/** Con la solucion de tools/platform_check, si la hay; si no llega, se salta (que se puede pasar lo prueba esa herramienta). */
	@:access(states.PlatformState)
	static function platform(state:states.PlatformState)
	{
		if (platformFor != state)
		{
			platformFor = state;
			platformAt = Sys.time();
			songLast = null;
			note('nivel de plataformas ${state.level}${state.demo == null ? ', sin solucion: se lo salta' : ''}');
			cool = 0.5;
			return;
		}
		if (state.finished || state.leaving)
		{
			press('ow_accept', 1.2);
			return;
		}
		var spent:Bool = state.demo != null && state.demoAt > (state.demo.acts.length + 30) * state.demo.hold;
		if (state.demo == null || spent || Sys.time() - platformAt > 110)
		{
			if (!state.locked && state.demo != null)
			{
				note('  la solucion de ${state.level} no llega: se lo salta');
				state.demo = null;
			}
			state.skip();
			press('ow_accept', 1);
			return;
		}
		cool = 0.3;
	}

	// ------------------------------------------------------------------ la camara (backend/BetaFilm)
	static var filmFrom:Float = -1;
	static var filmFor:Float = 0;
	static var bossSeen:String = '';

	static function where0(world:String):String
		return 'W' + world.substr(5).toUpperCase();

	/** El sitio y la cancion, para los rotulos. */
	static function place():String
	{
		if (level == null) return songLast == null ? '' : songLast.split('-').join(' ');
		if (songLast == 'you-are' || songLast == 'daisuki') return songLast == 'daisuki' ? 'W14 · Daisuki' : 'W14 · You Are'; // las del final, en el nodo de Unbeatable
		var node = OverworldData.findNode(OverworldData.loadCached(level.split('/')[0]), level.split('/')[1]);
		return '${where0(level.split('/')[0])} · ${node == null ? level : node.name}';
	}

	/** Ha cambiado de pantalla. */
	static function changed(name:String)
	{
		if (!BetaFilm.on) return;
		var world:String = states.OverworldState.curWorld;
		BetaFilm.photo(switch (name)
		{
			case 'OverworldState': 'mapa-$world';
			case 'PlayState': 'cancion-$songLast';
			case 'PreSongSubState' | 'LoadingState' | 'ShopState': '$name-$world';
			default: name;
		}, name == 'PlayState' ? 20 : name == 'LoadingState' ? 0.3 : 1.4);
		switch (name)
		{
			case 'LoadingState': BetaFilm.cut();
			case 'CustomFadeTransition': if (['mapa', 'final', 'cancion', 'muerte'].contains(BetaFilm.what)) BetaFilm.soon(0.35);
			case 'PlatformState': BetaFilm.take('plataformas', '${where0(world)} · Nivel de plataformas', 6, 90);
			case 'ShopState': if (remembered('shops', '$world/${states.OverworldState.curNodeId}') < 2 || ALL && TaskKiller.working()) BetaFilm.take('tienda', '${where0(world)} · Tienda', 8, 75);
			case 'StaffRollState': BetaFilm.take('creditos', 'Créditos', 14, 14);
			case 'CodesState': BetaFilm.take('codigos', 'Pantalla de códigos', 10, 90);
			case 'ItemGetSubState': if (!BetaFilm.rolling) BetaFilm.take('premio', '${where0(world)} · Premio', 3);
			case 'TetoQuizState': BetaFilm.take('tienda', 'El examen de Tetoling', 20, 40);
			case 'TitleState' | 'MainMenuState': BetaFilm.take('menu', 'Menú principal', 5, 12);
			default:
		}
	}

	/** En cada fotograma: lo que merece seguir grabandose. */
	@:access(states.OverworldState)
	static function direct(name:String, top:flixel.FlxState)
	{
		var world:String = states.OverworldState.curWorld;
		switch (name)
		{
			case 'RaymondState' | 'RaymondFinaleState' | 'RaymondFallState': BetaFilm.take('raymond', Curses.mine().length > 0 ? 'Raymond · maldiciones: ${[for (id in Curses.mine()) Curses.info(id).name].join(', ')}' : 'Raymond', 3, 240);
			case 'RaymondInterrupt' | 'FileChatState' | 'StarGambleErrorState': BetaFilm.take('raymond', 'Raymond', 2, 90);
			case 'PlatformState' | 'CodesState' | 'ShopState': if (BetaFilm.rolling) BetaFilm.take(name, null, 2, 90);
			case 'OverworldState':
				var map:states.OverworldState = cast top;
				if (map.mapEvent != null) BetaFilm.take('evento', '${where0(world)} · Evento del mapa', 1.5, 60);
				else if (remembered('filmed', 'mundo $world') < 1) // el primer paseo por cada mundo
				{
					remember('filmed', 'mundo $world', 1);
					BetaFilm.take('mapa', OverworldData.loadCached(world).displayName, 6.5);
				}
			case 'PlayState': filmSong(cast top);
			default:
		}
	}

	/** De cada cancion, unos segundos de su parte con mas notas; mas en los castillos y en las de la historia. */
	@:access(states.PlayState)
	static function filmSong(play:PlayState)
	{
		var now:Float = Conductor.songPosition;
		if (play.startingSong) return;
		if (play.endingSong)
		{
			if (filmFrom > -2) BetaFilm.take('final', '${place()} · ${Math.round(mark * 10) / 10} %, $fails fallos', 4.5);
			filmFrom = -3;
			return;
		}
		if (filmFrom == -1)
		{
			filmFrom = -2;
			var key:String = songLast + (play.cpuControlled ? '' : '');
			if (remembered('filmed', key) > 0) return;
			var node = level == null ? null : OverworldData.findNode(OverworldData.loadCached(level.split('/')[0]), level.split('/')[1]);
			filmFor = RaymondFinale.playing != null || Raymond.playing ? 45 : ['broken-reality', 'unbeatable', 'star-gamble', 'cataclysm', 'hellbent'].contains(songLast) ? 32 : node != null && OverworldData.isCastle(node) ? 18 : ALL ? 7 : 9;
			var best:Float = -1, most:Float = -1;
			var length:Float = songLength() * 1000;
			var at:Float = Math.max(now + 4000, 12000);
			while (at < length * 0.82 - filmFor * 1000)
			{
				var thick:Float = 0;
				for (i in 0...5) thick += pace(at + filmFor * 200 * i);
				if (thick > most)
				{
					most = thick;
					best = at;
				}
				at += 3000;
			}
			filmFrom = best;
		}
		if (filmFrom > 0 && now >= filmFrom && now < filmFrom + filmFor * 1000)
		{
			remember('filmed', songLast, 1);
			filmFrom = -2;
			var gearNow:Array<String> = Cards.active.concat(Items.active).concat(Curses.active);
			BetaFilm.take('cancion', place() + (gearNow.length > 0 ? ' · lleva ${gearNow.join(', ')}' : ''), filmFor);
		}
	}

	@:access(states.DanmakuState)
	static function filmDanmaku(state:states.DanmakuState)
	{
		if (!BetaFilm.on) return;
		var key:String = state.levelId + '/' + (state.phase == 'over' ? 'over' : state.phase == 'clear' ? 'clear' : state.attackIndex > 0 ? 'jefa' : 'nivel');
		if (key == bossSeen) return;
		bossSeen = key;
		if (remembered('filmed', key) > 0) return;
		remember('filmed', key, 1);
		var tale:Bool = state.levelId.startsWith('raymond');
		BetaFilm.take('danmaku', '${tale ? 'Raymond' : where0(states.OverworldState.curWorld)} · Danmaku${state.phase == 'over' ? ' · pierde' : state.phase == 'clear' ? ' · superado' : ''}', key.endsWith('jefa') ? (tale ? 40 : 16) : key.endsWith('nivel') ? 7 : 5, 45);
	}

	/** El sitio mas cercano que le sirva. `stage`: 0, lo que le falta por superar o ver; 1, lo que dejo por dificil; 2, estrellas que abren o dan algo; 3, las demas. */
	@:access(backend.MapRoute)
	static function search(walk:Walk, stage:Int):Array<backend.MapRoute.RouteStep>
	{
		for (at in walk.order)
		{
			var w:String = at.split('/')[0];
			var node:OverworldNodeFile = OverworldData.findNode(OverworldData.loadCached(w), at.split('/')[1]);
			if (node == null || !wants(w, node, stage)) continue;
			var route:Array<backend.MapRoute.RouteStep> = [];
			while (walk.came.exists(at))
			{
				route.unshift(walk.came.get(at).step);
				at = walk.came.get(at).before;
			}
			return route;
		}
		return null;
	}

	/** Todo a lo que se llega desde ahi, de lo mas cerca a lo mas lejos. Una vez para las cuatro etapas: recorrer los mundos son segundos y cientos de MB. */
	@:access(backend.MapRoute)
	static function explore(start:String):Walk
	{
		var walk:Walk = {order: [start], came: []};
		var seen:Map<String, Bool> = [start => true];
		var next:Int = 0;
		while (next < walk.order.length)
		{
			var at:String = walk.order[next++];
			var w:String = at.split('/')[0];
			for (step in backend.MapRoute.stepsFrom(w, at.split('/')[1]))
			{
				var to:String = (step.next != null ? step.next : w) + '/' + step.to;
				if (step.lock != null || seen.exists(to)) continue;
				seen.set(to, true);
				walk.came.set(to, {before: at, step: step});
				walk.order.push(to);
			}
		}
		return walk;
	}

	/** Los nodos de la historia (Broken Reality y Unbeatable), y la ruta del que va derecho. null: como siempre. */
	static function story(world:String, node:OverworldNodeFile, stage:Int):Null<Bool>
	{
		var key:String = '$world/${node.id}';
		var song:String = Paths.formatToSongPath(node.song);
		var beaten:Bool = OverworldData.isCompleted(world, node.id);
		var cursed:Bool = Curses.mine().length > 0;
		if (song == 'broken-reality')
		{
			// con una maldicion no se canta: el que explora se la quita antes; el que va derecho entra igual, una vez
			if (cursed && (ALL || RaymondFinale.seen(5) > 0)) return false;
			if (stage == 0 && RaymondFinale.waiting(node)) return remembered('visits', key) < 14;
			if (stage == 0 && beaten && !RaymondFinale.hasSurvived())
			{
				if (!RaymondFinale.canSurvive() && RaymondFinale.seen(1) > 0) return false; // visto el final malo, a por estrellas (`poor`)
				if (remembered('deaths', song) >= HOPELESS) // se le dio por superada: la batalla le espera igual
				{
					RaymondFinale.step = 'survive';
					FlxG.save.data.raymondParked = true;
				}
				return remembered('visits', key) < 14;
			}
		}
		else if (song == 'unbeatable')
		{
			if (stage == 0 && RaymondFinale.waiting(node) && !RaymondFinale.ended) return remembered('visits', key) < 16;
			// para el final bueno, primero todo lo que ella no quiere que lleve
			if (ALL && !(RaymondFinale.canWin() && RaymondFinale.missingKeys().length < 1 && Items.hasKey(Items.NOTE_OF_CODE))) return stage == 3 && !beaten;
			if (ALL && stage == 0 && !RaymondFinale.ended) return remembered('visits', key) < 16;
		}
		if (route == null || lacking) return null;
		if (stage > 1) return false;
		if (beaten) return route.contains(key + '#secret') && !OverworldData.allStars(world, node) && remembered('stars', key) < 8;
		if (!route.contains(key)) return false;
		return null;
	}

	/** El que va derecho ha perdido contra Raymond por falta de estrellas: hasta tener las que pide, juega como el que explora. */
	/** `poor`, contado una vez por decision: contar las estrellas son 10 ms, y se pregunta por cada nodo. */
	static var lacking:Bool = false;

	static function poor():Bool
		return route != null && RaymondFinale.seen(1) > 0 && !RaymondFinale.hasSurvived() && !RaymondFinale.canSurvive();

	static function wants(world:String, node:OverworldNodeFile, stage:Int):Bool
	{
		var key:String = '$world/${node.id}';
		switch (node.type)
		{
			case 'level':
				if (OverworldData.switchCard(node) != null) return !OverworldData.isCompleted(world, node.id) && stage == 0 && (route == null || lacking || route.contains(key));
				if (node.song == null || node.song.length < 1) return false;
				// sus plataformas no se pasan sin el interruptor negro
				if (backend.platform.PlatformLevels.pending(world, node.id) == 'cataclysm' && !Cards.has('black')) return false;
				var told:Null<Bool> = story(world, node, stage);
				if (told != null) return told;
				if (!OverworldData.isCompleted(world, node.id))
				{
					var row:Int = remembered('row', Paths.formatToSongPath(node.song));
					if (stage == 0) return row < GIVE_UP;
					if (stage > 1) return false;
					remember('row', Paths.formatToSongPath(node.song), 0); // vuelve a intentarlo
					return true;
				}
				if (soulLeft(world, node)) return stage == 1;
				// con las estrellas del final bueno, primero los key items que ella no quiere que lleve
				if (ALL && stage == 1 && RaymondFinale.canWin() && Items.SECRET_KEYS.contains(node.keyItem) && !Items.hasKey(node.keyItem) && remembered('stars', key) < 5) return true;
				if (ALL)
				{
					if (stage < 2 || remembered('stars', key) >= 5 || OverworldData.allStars(world, node) || !doable(world, node)) return false;
					var gives:Bool = OverworldData.hasSecret(OverworldData.loadCached(world), node) || node.keyItem != null || node.note != null;
					return gives || OverworldData.starPower() < ENOUGH;
				}
				if (stage < 2 || remembered('stars', key) >= STAR_TRIES || OverworldData.allStars(world, node)) return false;
				var prize:Bool = OverworldData.hasSecret(OverworldData.loadCached(world), node) || node.keyItem != null || node.item != null || node.note != null;
				return prize || stage == 3;
			case 'shop':
				if (stage != 0) return false;
				var last:Int = remembered('shopAt', key);
				var now:Int = songsDone().length;
				if (ALL)
				{
					if (key == 'world0/tienda') return TaskKiller.step == TaskKiller.CUT || remembered('shops', key) < 1 && TaskKiller.moved();
					if (key == 'world3/tienda' && (TaskKiller.ready() || saving() && OverworldData.getXP() >= 6767)) return true;
					if (TaskKiller.left(node.shop)) return false;
					if (Shops.recognises(Shops.ownerOf(node.shop))) return true; // sin su voto, el key item no vale al final
					if (now > last && Lambda.exists(wishes(), id -> id != Items.GLITCHED && OverworldData.getXP() >= 700)) return true;
				}
				if (remembered('shops', key) < 1) return true;
				if (Curses.mine().length > 0 && Curses.canPray() && OverworldData.getXP() >= 400 && now > last && ALL) return true;
				if (now - last < 4) return false;
				return now - last > 18 || Curses.mine().length > 0 && Curses.canPray();
			case 'exit', 'warp', 'world':
				return stage == 0 && node.world != null && node.world.length > 0 && OverworldData.exists(node.world) && !OverworldData.isWorldVisited(node.world);
			default:
				return false;
		}
	}
	#else
	public static var hitTime:Null<Float> = null;
	public static inline function distracted(elapsed:Float):Bool return false;
	public static inline function holding(lane:Int):Bool return false;
	public static inline function reacts():Bool return false;
	#end
}
