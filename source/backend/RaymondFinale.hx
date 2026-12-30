package backend;

import backend.OverworldData.OverworldNodeFile;
import states.RaymondFinaleState;
import states.RaymondState;

/**
 * El final de la historia de Raymond (24/12/2026, docs/specs/raymond.md), lo que no se ve: por donde va, que hace falta para cada cosa y a donde se
 * pasa despues. Las escenas estan en states/RaymondFinaleState.
 *
 *  - Ganar **Broken Reality** desde el mapa -> batalla `raymond1`. Con menos de SURVIVE_STARS de star power no se puede sobrevivir (BAD ENDING 1).
 *    Sobrevivir da la mision «Survive Raymond», que es la que abre el Lost World; una vez superada, no vuelve a salir.
 *  - Ganar **Unbeatable** desde el mapa con la nota de Hellbent -> el codigo. Sin los cuatro key items (Items.SECRET_KEYS), BAD ENDING 2. Con ellos,
 *    batalla `raymond2` y You Are: con menos de WIN_STARS, le vacia la vida al final (BAD ENDING 2); con ellas se puede ganar.
 *  - Ganada, la ultima conversacion: sin el TASK KILLER, BAD ENDING 3; con el, GOOD ENDING, Daisuki y los creditos.
 *
 * **Los tres finales malos se ven al menos una vez** (el usuario, 25/12/2026): quien llega ya con lo que pide el siguiente se encuentra con que ella hace trampa
 * (`mustSee`, `cheat`), y asi no hace falta otra partida para verlos. No se dice en ningun sitio. Como ya cumplia, no repite la cancion: la escena le espera en
 * su nodo (`comeBack`).
 *
 * **Tras el final bueno, la partida queda como justo antes de el** (el usuario, 25/12/2026: «como si el ultimo save fuera antes del final definitivo, tipo como
 * funcionaban los rpgs antiguos»): ella, las otras cuatro y las almas siguen donde estaban, y el tramo final espera en el nodo de Unbeatable para quien quiera
 * repetirlo. Lo que se abre al verlo (`ended`: Daisuki en Freeplay, los creditos, el logro) se queda.
 *
 * **Dos finales malos secretos** (el usuario, 25/12/2026), que no entran en esa cuenta ni tocan `step`: el 4, perder contra Buggy tras la caida del puente de W12
 * (states/RaymondFallState), y el 5, llegar a Broken Reality con una maldicion encima (`cursedAt`): ella le toma el alma sin cantar, y no se puede entrar en ese
 * nodo hasta quitarsela.
 *
 * Tras un final malo no se pierde nada: se vuelve al mapa y hay que ganar otra vez esa cancion. `step` se guarda: si se cierra el juego en medio,
 * sigue por ahi al abrirlo, y si se sale de una batalla, el menu previo de ese nodo deja volver a ella.
 */
class RaymondFinale
{
	public static inline final SURVIVE_STARS:Int = 200;
	public static inline final WIN_STARS:Int = 350;

	static inline final FIRST_FIGHT:String = 'broken-reality';
	static inline final LAST_FIGHT:String = 'unbeatable';
	public static inline final HER_SONG:String = 'you-are';
	public static inline final LAST_SONG:String = 'daisuki';

	/** La cancion suya que se esta jugando (You Are o Daisuki), o null. */
	public static var playing:String = null;
	/** Se viene del mapa: al acabar, se vuelve a el. Si no (se cerro el juego a medias), a la portada. */
	public static var fromMap:Bool = false;

	/** Por que escena va ('survive', 'code', 'battle', 'song', 'talk', 'daisuki'), o null si no hay nada a medias. */
	public static var step(get, set):String;

	static function get_step():String
		return FlxG.save.data == null ? null : FlxG.save.data.raymondFinale;

	static function set_step(value:String):String
	{
		FlxG.save.data.raymondFinale = value;
		FlxG.save.data.raymondParked = false;
		FlxG.save.flush();
		return value;
	}

	/** Se cerro el juego en medio: al abrirlo sigue por ahi. Si se salio a proposito (la pausa), no: espera en el menu previo de su nodo. */
	public static var interrupted(get, never):Bool;

	static function get_interrupted():Bool
		return step != null && FlxG.save.data.raymondParked != true;

	/** Ya se vio el final bueno. No cambia nada en el mapa: solo abre lo suyo y deja repetir el tramo final desde el nodo de Unbeatable. */
	public static var ended(get, never):Bool;

	static function get_ended():Bool
		return FlxG.save.data != null && FlxG.save.data.raymondGood == true;

	/** Cuantas veces se ha visto ese final malo (1 a 3, y los secretos: 4 y 5). */
	public static function seen(ending:Int):Int
	{
		var value:Null<Int> = Reflect.field(FlxG.save.data, 'raymondBad$ending');
		return value == null ? 0 : value;
	}

	// ------------------------------------------------------------------ los finales, todos

	/** Ese final malo no se ha visto todavia: toca, aunque se tenga lo que pide el siguiente. */
	public static inline function mustSee(ending:Int):Bool
		return seen(ending) < 1;

	/** La escena a la que se vuelve desde el nodo tras un final malo que no tocaba (ella hizo trampa), o null. */
	static var comeBack:String = null;

	/** Ella hace trampa para que salga ese final. `back`: la escena que esperara en el nodo. */
	public static function cheat(ending:Int, back:String)
	{
		FlxG.save.data.raymondCheated = cheats() | (1 << ending);
		comeBack = back;
		FlxG.save.flush();
	}

	static function cheats():Int
	{
		var value:Null<Int> = FlxG.save.data.raymondCheated;
		return value == null ? 0 : value;
	}

	/** Ese final salio con trampas. */
	public static function cheated(ending:Int):Bool
		return cheats() & (1 << ending) != 0;

	/** Con una maldicion encima, el nodo de Broken Reality es suyo; y desde el 30/12/2026 (el usuario), tambien el de Unbeatable. */
	public static function cursedAt(node:OverworldNodeFile):Bool
		return node.song != null && [FIRST_FIGHT, LAST_FIGHT].contains(Paths.formatToSongPath(node.song)) && Curses.mine().length > 0 && !states.OverworldState.returnToEditor;

	/** Lo que dice alli: en Unbeatable no es lo mismo que en su castillo. */
	public static function cursedScene(node:OverworldNodeFile):String
		return Paths.formatToSongPath(node.song) == LAST_FIGHT ? 'cursed_last' : 'cursed';

	/** Se ve un final malo: se cuenta. Si fue con trampas (devuelve si lo fue), su escena espera en el nodo; si no, hay que ganar otra vez esa cancion. */
	public static function badEnding(ending:Int):Bool
	{
		Raymond.count('raymondBad$ending');
		Raymond.mood = 'happy'; // su cara en el icono, desde la proxima vez que se abra el juego
		if (ending > 3) return false; // los secretos no tocan por donde va lo demas
		var trick:Bool = comeBack != null;
		step = comeBack;
		if (trick)
		{
			FlxG.save.data.raymondParked = true;
			FlxG.save.data.raymondRoad = step == 'survive' ? FIRST_FIGHT : LAST_FIGHT; // al volver al mapa, el camino para intentarlo otra vez (el usuario, 30/12/2026)
		}
		comeBack = null;
		FlxG.save.flush();
		return trick;
	}

	/** Se ha vuelto desde el menu previo del nodo, sin repetir la cancion. */
	public static var returning(default, null):Bool = false;

	// ------------------------------------------------------------------ lo que hace falta

	public static function canSurvive():Bool
		return OverworldData.starPower() >= SURVIVE_STARS;

	public static function canWin():Bool
		return OverworldData.starPower() >= WIN_STARS;

	/** Los key items del secreto que no la sujetan: los que faltan y los que su dueno aun no ha visto, que sin su voto no valen (el usuario, 30/12/2026). */
	public static function missingKeys():Array<String>
		return Items.SECRET_KEYS.filter(id -> !Items.keyWorks(id));

	/** Los que se llevan, con el voto de su dueno o sin el. */
	public static function keysHeld():Int
		return Items.SECRET_KEYS.filter(Items.hasKey).length;

	// ------------------------------------------------------------------ cuando empieza

	/** Se ha ganado un nodo del mapa (cada vez, no solo la primera). */
	public static function beaten(world:String, node:OverworldNodeFile)
	{
		if (node == null || node.song == null) return;
		var song:String = Paths.formatToSongPath(node.song);
		if (ended && song == LAST_FIGHT) return; // visto el bueno, no salta solo: se entra desde el nodo (waiting)
		if (song == FIRST_FIGHT && OverworldData.raymondStar(node) != null && !survived(world, node)) step = 'survive';
		else if (song == LAST_FIGHT) step = step == null || step == 'survive' ? 'code' : step; // si esperaba mas adelante (You Are), sigue por ahi
		else return;
		fromMap = true;
	}

	static function survived(world:String, node:OverworldNodeFile):Bool
		return OverworldData.hasStar(world, node, OverworldData.raymondStar(node));

	/** Ya se le ha sobrevivido alguna vez, en el mapa de verdad. */
	public static function hasSurvived():Bool
		return Lambda.exists(OverworldData.listWorlds(), function(world:String)
		{
			var file = world.startsWith('zz_') ? null : OverworldData.loadCached(world);
			return file != null && Lambda.exists(file.nodes, node -> node.song != null && Paths.formatToSongPath(node.song) == FIRST_FIGHT
				&& OverworldData.raymondStar(node) != null && survived(world, node));
		});

	// ------------------------------------------------------------------ el camino que marca ella en el mapa

	/** Tras caer en la pagina de su tienda (backend/PlayerActs), el mapa se abre con el camino a su castillo puesto: Broken Reality o, si ya se le ha sobrevivido, Unbeatable. */
	public static function markRoad()
	{
		FlxG.save.data.raymondRoad = hasSurvived() ? LAST_FIGHT : FIRST_FIGHT;
		FlxG.save.flush();
	}

	public static function dropRoad()
	{
		if (FlxG.save.data.raymondRoad == null) return;
		FlxG.save.data.raymondRoad = null;
		FlxG.save.flush();
	}

	/** Adonde lleva ese camino, o null. Se borra solo al sobrevivirle alli, al ver el final bueno, al llegar o al quitarlo en el mapa. */
	public static function road():{world:String, node:OverworldNodeFile}
	{
		var song:String = FlxG.save.data.raymondRoad;
		if (song == null) return null;
		if (ended || song == FIRST_FIGHT && hasSurvived())
		{
			dropRoad();
			return null;
		}
		for (world in OverworldData.listWorlds())
		{
			if (world.startsWith('zz_')) continue;
			var file = OverworldData.loadCached(world);
			if (file == null) continue;
			for (node in file.nodes) if (node.song != null && Paths.formatToSongPath(node.song) == song) return {world: world, node: node};
		}
		return null;
	}

	/** Ha sobrevivido: la mision de su nodo, este donde este. */
	public static function survive()
	{
		Raymond.mood = 'angry';
		for (world in OverworldData.listWorlds())
		{
			if (world.startsWith('zz_') && world != states.OverworldState.curWorld) continue; // copias de prueba
			var file = OverworldData.loadCached(world);
			if (file == null) continue;
			for (node in file.nodes)
			{
				var star:String = OverworldData.takeRaymondStar(world, node);
				if (star != null) states.OverworldState.raymondSurvived(world, node.id, star);
			}
		}
	}

	/** Se salio de una batalla a medias y es la de este nodo, o es el del tramo final y ya se vio el bueno: el menu previo deja entrar en ella. */
	public static function waiting(node:OverworldNodeFile):Bool
	{
		if (node == null || node.song == null) return false;
		if (step == null) return ended && Paths.formatToSongPath(node.song) == LAST_FIGHT;
		return Paths.formatToSongPath(node.song) == (step == 'survive' ? FIRST_FIGHT : LAST_FIGHT);
	}

	/** A la escena que toca. Sin nada a medias (repetir el final ya visto), desde el codigo. */
	public static function open(?scene:String)
	{
		// los finales secretos no tocan lo que ella tuviera esperando en un nodo: al acabar sigue alli (`afterCredits`)
		var aside:Bool = scene != null && ['cursed', 'cursed_last', 'ending4', 'ending5'].contains(scene);
		returning = !aside && FlxG.save.data.raymondParked == true;
		if (!aside) FlxG.save.data.raymondParked = false;
		FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		MusicBeatState.switchState(scene0(scene != null ? scene : step != null ? step : 'code'));
	}

	/** El estado de una escena de Raymond, sea de la primera sesion o de estas. */
	public static function scene0(scene:String):flixel.FlxState
	{
		if (scene == 'show') return new states.DrawingShowState(); // el encuentro de W14 (backend/DrawingShow), solo desde las pruebas
		if (scene == 'fall')
		{
			return new states.RaymondFallState(states.RaymondFallState.unfinished);
		}
		return RaymondFinaleState.SCENES.contains(scene) ? new RaymondFinaleState(scene) : new RaymondState(scene);
	}

	/** Tras los creditos: al mapa, sin tocar lo que ella haya dejado esperando en el nodo. */
	public static inline function afterCredits()
		leave(step != null && FlxG.save.data.raymondParked == true);

	/** Se acabo por ahora: al mapa o, si se abrio el juego a medias, a la portada. `keep`: lo que quedaba sigue esperando (salir de una batalla o de You Are). */
	public static function leave(keep:Bool = false)
	{
		if (!keep) step = null;
		else
		{
			FlxG.save.data.raymondParked = true;
			FlxG.save.flush();
		}
		playing = null;
		Raymond.playing = false;
		FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
		if (fromMap)
		{
			fromMap = false;
			states.OverworldState.backToOverworld();
		}
		else MusicBeatState.switchState(new states.TitleState());
	}

	// ------------------------------------------------------------------ sus dos canciones

	/** Carga You Are o Daisuki. Despues, `LoadingState.loadAndSwitchState(new PlayState())`. */
	public static function prepareSong(song:String):Bool
	{
		if (!states.QuickSongState.prepare(song)) return false;
		playing = song;
		Raymond.playing = true;
		states.OverworldState.fromOverworld = false;
		PlayState.chartingMode = false;
		PlayState.deathCounter = 0;
		if (song == HER_SONG) FlxG.save.data.raymondYouAre = true; // ya se ha jugado contra ella: abierta en Freeplay
		FlxG.save.flush();
		#if debug if (Raymond.debugAt > 0) PlayState.startOnTime = Raymond.debugAt * 1000; #end
		return true;
	}

	/** De You Are se puede salir y volver otro dia; de Daisuki no hace falta: no se puede perder. */
	public static function canLeave():Bool
		return playing == HER_SONG;

	/** Lo que cambia en PlayState con una de las suyas (se llama al crear los escenarios). */
	public static function setUp(play:PlayState)
	{
		if (playing == LAST_SONG) play.noDeath = true; // nada que ganar ni que perder
		else if (playing == HER_SONG && (!canWin() || mustSee(2))) new states.stages.objects.RaymondDrain(); // la segunda, si se llego aqui sin ver ese final
	}

	/** Se acabo la cancion. */
	public static function songOver(won:Bool)
	{
		var song:String = playing;
		playing = null;
		Raymond.playing = false;
		if (song == LAST_SONG)
		{
			step = null;
			FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new RaymondFinaleState('bow')); // se queda solo; despues, los creditos
			return;
		}
		if (won) step = 'talk';
		else if (canWin()) cheat(2, 'song');
		open(won ? 'talk' : 'ending2');
	}

	/** Lo que suelta en el game over de You Are. */
	public static function gameOverLine():String
	{
		var tries:Int = Raymond.count('raymondTriesYouAre');
		var lines = Raymond.lines('game_over_youare');
		return Raymond.fill(lines[tries <= lines.length ? tries - 1 : FlxG.random.int(0, lines.length - 1)].text);
	}

	/** Las que Freeplay ensena cerradas: You Are, hasta jugarla contra ella; Daisuki, hasta el final bueno. */
	public static function lockedSongs():Array<String>
	{
		var list:Array<String> = [];
		if (FlxG.save.data.raymondYouAre != true) list.push(HER_SONG);
		if (!ended) list.push(LAST_SONG);
		return list;
	}
}
