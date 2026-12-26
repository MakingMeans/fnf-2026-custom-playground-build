package backend;

import backend.OverworldData;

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
	static inline final GIVE_UP:Int = 4;
	/** Notas que se pueden dejar pasar pero son buenas: las esmeraldas de Chaos, el hielo de Thermal Shock y las estrellas de Star Gamble. */
	static final WORTH:Array<String> = ['emerald', 'Ice Arrow', 'SG Star'];
	/** Y tras tantas en total se le da por superada, para poder seguir: es lo que hay que mirar. */
	static inline final HOPELESS:Int = 9;
	/** Cuantas veces repite un nivel para sacarle las estrellas que le faltan. */
	static inline final STAR_TRIES:Int = 2;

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
		if (sys.FileSystem.exists(path))
		{
			note('--- sigue');
			return haxe.Unserializer.run(sys.io.File.getContent(path));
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
		FlxG.autoPause = false;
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
		var speed:Float = Std.isOfType(FlxG.state, states.DanmakuState) ? Math.min(SPEED, 2) : SPEED;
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
		save.curseWins = null;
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
		note('LAB ${trial.join('|')} -> $why a los ${Math.round(playedTo / 1000)} s, ${Math.round(mark * 10) / 10}%, $fails fallos, vida ${Math.round(life * 100)}% (minimo ${Math.round(lowest * 100)}%), golpes ${play == null ? -1 : play.attackHits}, '
			+ 'activas ${Cards.active.join('+')} ${Items.active.join('+')} ${Curses.active.join('+')}, ${fails > 0 && fails < 12 ? 'fallos en ' + failsAt.join(' ') + ', ' : ''}${stops.length > 0 && stops.length < 15 ? 'parones ' + stops.join(' ') + ', ' : stops.length > 0 ? stops.length + ' parones, ' : ''}quedan ${[for (item in Items.bag()) item.id + (item.on ? '+' : '')].join(',')}');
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
		}
		cool -= FlxG.elapsed;
		var stuck:Float = Sys.time() - since;
		if (stuck > (name == 'DanmakuState' ? 900 : name == 'PlayState' ? 420 : 150))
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
			case 'PlatformState':
				(cast top : states.PlatformState).skip(); // saltar bien no es lo suyo: que se puede pasar lo prueba tools/platform_check
				press('ow_accept', 1);
			case 'SoulNoteSubState': press('ow_accept', 1.5);
			case 'ItemGetSubState': press(stuck > 12 ? 'ow_back' : 'ow_accept', 0.8);
			case 'ShopState': shop(cast top);
			case 'TetoQuizState':
				if (FlxG.random.bool(55)) press('ow_down', 0.4);
				else press('ow_accept', 0.7);
			case 'DanmakuState': danmaku(cast top);
			case 'MainMenuState', 'TitleState', 'FlashingState': press('accept', 1);
			default:
				if (deathScreen(name)) lost();
				else
				{
					press('accept', 0.9);
					press(stuck > 40 ? 'ow_back' : 'ow_accept', 0.9);
				}
		}
	}

	/** El menu de antes de la cancion: si lo que falta es el remix, el remix. */
	static function preSong(menu:substates.PreSongSubState)
	{
		@:privateAccess
		if (menu.hasRemix && menu.remixOpen && !menu.raymond && !menu.remix && !OverworldData.hasStar(menu.world, menu.node, Lambda.find(OverworldData.stars(menu.node), star -> star.type == 'remix')))
		{
			press('ow_down', 0.6);
			return;
		}
		press('ow_accept', 2);
	}

	/** Una escena antes de la cancion: ENTER y mantener ESPACIO. */
	@:access(states.PlayState)
	static function scene(play:PlayState)
	{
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
		if (play.startingSong || play.paused) frameAt = 0;
		else
		{
			if (frameAt > 0 && clock - frameAt > 0.15)
				stops.push('${Math.round((clock - frameAt) * 1000)}ms@${Math.round(Conductor.songPosition / 100) / 10}(cuentas ${Math.round(updateTook * 1000)} dibujo ${Math.round(drawTook * 1000)}${loads.length > 0 ? ' ' + loads.slice(0, 4).join(' ') : ''})');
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
		note('  muere en $songLast a los $deadAt de ${Math.round(songLength())} s, ${Math.round(mark * 10) / 10}%, $fails fallos (van ${remembered('deaths', songLast)})');
	}

	static function songLength():Float
		return times.length > 0 ? times[times.length - 1] / 1000 : 0;

	static function lost()
	{
		var tired:Bool = remembered('row', songLast) >= GIVE_UP;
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
				var can:Array<Int> = [for (i => row in state.view.rows) if (row.stars == null && Std.parseInt(row.price.split(' ')[0].split(',').join('')) <= money * 0.7) i];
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

	static function enterShop()
	{
		shopSteps = 0;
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

		var goal:Array<backend.MapRoute.RouteStep> = null;
		var stage:Int = -1;
		while (goal == null && ++stage < 4) goal = search(world, here, stage);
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
			gear(node, deaths);
			states.OverworldState.reopenMenu = null;
		}
		state.enterNode();
		cool = 1;
		return true;
	}

	/** Con dos muertes gasta un objeto; con una, prueba otra carta. */
	static function gear(node:OverworldNodeFile, deaths:Int)
	{
		var cards:Array<String> = Cards.owned();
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

	/** El sitio mas cercano que le sirva. `stage`: 0, lo que le falta por superar o ver; 1, lo que dejo por dificil; 2, estrellas que abren o dan algo; 3, las demas. */
	@:access(backend.MapRoute)
	static function search(world:String, from:String, stage:Int):Array<backend.MapRoute.RouteStep>
	{
		var start:String = '$world/$from';
		var came:Map<String, {before:String, step:backend.MapRoute.RouteStep}> = [];
		var queue:Array<String> = [start];
		var seen:Map<String, Bool> = [start => true];
		while (queue.length > 0)
		{
			var at:String = queue.shift();
			var w:String = at.split('/')[0];
			var id:String = at.split('/')[1];
			var node:OverworldNodeFile = OverworldData.findNode(OverworldData.loadCached(w), id);
			if (node != null && wants(w, node, stage))
			{
				var route:Array<backend.MapRoute.RouteStep> = [];
				while (at != start)
				{
					route.unshift(came.get(at).step);
					at = came.get(at).before;
				}
				return route;
			}
			for (step in backend.MapRoute.stepsFrom(w, id))
			{
				var to:String = (step.next != null ? step.next : w) + '/' + step.to;
				if (step.lock != null || seen.exists(to)) continue;
				seen.set(to, true);
				came.set(to, {before: at, step: step});
				queue.push(to);
			}
		}
		return null;
	}

	static function wants(world:String, node:OverworldNodeFile, stage:Int):Bool
	{
		var key:String = '$world/${node.id}';
		switch (node.type)
		{
			case 'level':
				if (OverworldData.switchCard(node) != null) return !OverworldData.isCompleted(world, node.id) && stage == 0;
				if (node.song == null || node.song.length < 1) return false;
				if (!OverworldData.isCompleted(world, node.id))
				{
					var row:Int = remembered('row', Paths.formatToSongPath(node.song));
					if (stage == 0) return row < GIVE_UP;
					if (stage > 1) return false;
					remember('row', Paths.formatToSongPath(node.song), 0); // vuelve a intentarlo
					return true;
				}
				if (stage < 2 || remembered('stars', key) >= STAR_TRIES || OverworldData.allStars(world, node)) return false;
				var prize:Bool = OverworldData.hasSecret(OverworldData.loadCached(world), node) || node.keyItem != null || node.item != null || node.note != null;
				return prize || stage == 3;
			case 'shop':
				if (stage != 0) return false;
				var last:Int = remembered('shopAt', key);
				var now:Int = songsDone().length;
				if (remembered('shops', key) < 1) return true;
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
