package states;

import backend.Cards;
import backend.Items;
import backend.MapEvents;
import backend.OverworldData;
import backend.OverworldMusic;
import backend.OverworldRegions;
import backend.OverworldTerrain;
import backend.Song;
import backend.Highscore;
import backend.WeekData;

import flixel.FlxObject;
import flixel.addons.display.FlxBackdrop;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.graphics.frames.FlxFrame;
import flixel.graphics.frames.FlxFrame.FlxFrameAngle;
import flixel.group.FlxGroup;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxText.FlxTextFormat;
import flixel.text.FlxText.FlxTextFormatMarkerPair;
import shaders.IrisShader;
import shaders.MosaicShader;
import objects.UndertaleUI;
import objects.events.MapEvent;
import openfl.filters.ShaderFilter;

/**
 * Mapa estilo Super Mario World: BF camina de nodo en nodo por caminos y entra a los niveles.
 * Los mundos se editan con OverworldEditorState y se guardan en assets/shared/overworlds/.
 */
class OverworldState extends MusicBeatState
{
	// ------------------------------------------------------------- estado global
	public static var curWorld:String = OverworldData.DEFAULT_WORLD;
	public static var curNodeId:String = null;

	/** true mientras una cancion lanzada desde aqui esta en marcha. */
	public static var fromOverworld:Bool = false;
	public static var lastLevelNode:String = null;

	/** Al volver sin empezar el danmaku de un castillo (DanmakuSelectState): su nodo, para abrir otra vez su menu previo. */
	public static var reopenMenu:String = null;

	/** true cuando se entra desde el editor: BACK devuelve al editor en vez de al menu. */
	public static var returnToEditor:Bool = false;

	/** El mundo que estaba abierto en el editor al pulsar CTRL+T: BACK vuelve a el. */
	public static var editorWorld:String = null;

	/**
	 * "Probar desde aqui" del editor: BF aparece en ese nodo aunque con la partida actual aun este
	 * cerrado (solo probando desde el editor).
	 */
	public static var testStartWorld:String = null;
	public static var testStartNode:String = null;

	static var worldStack:Array<Array<String>> = [];
	/**
	 * [mundo, nodo] completado por primera vez en la ultima cancion. Al volver al mapa, los
	 * caminos que ha abierto aparecen puntito a puntito en vez de estar ya dibujados.
	 */
	static var pendingReveal:Array<String> = null;

	/**
	 * Mundo del que viene BF por una salida con destino: aqui entra andando por la de vuelta.
	 * Publico para que Main pueda simularlo con `-from <mundo>`.
	 */
	public static var arrivingFrom:String = null;

	// ------------------------------------------------------------- posicion guardada
	/**
	 * Guarda donde esta BF (mundo, nodo y pila de submundos) en la partida, para seguir ahi la
	 * proxima vez que se abra el juego. No guarda mientras se prueba desde el editor, ni encima
	 * de una salida (solo se pisa de paso al entrar andando a un mundo).
	 */
	/** No se guarda probando desde el editor, ni en la prueba automatica, ni al hacer capturas (-shot). */
	static function canSave():Bool
	{
		#if debug
		if (OverworldPlaytest.running || Sys.args().contains('-shot')) return false;
		#end
		return !returnToEditor;
	}

	/** R: reinicia el progreso de este mundo y de sus submundos (no el de los mapas de los que vienes). */
	function resetWorldProgress()
	{
		// tambien los submundos: si no, un submundo ya superado volveria a marcar su nodo al momento
		for (world in OverworldData.worldTree(curWorld, parentWorlds()))
		{
			OverworldData.resetProgress(world);
			// y como nuevo del todo: fuera las llaves que abren algo aqui (la de Bad Day vuelve a salir en la
			// cancion) y Gaster vuelve a saludar como la primera vez. La EXP no se toca (no se vuelve a dar)
			var file:OverworldFile = OverworldData.loadCached(world);
			if (file == null) continue;
			for (node in file.nodes)
			{
				if (node.key != null && node.key.length > 0) OverworldData.takeKey(node.key);
				if (node.type == 'shop' && node.shop != null && node.shop.length > 0) backend.Shops.forget(node.shop);
			}
		}
		sfx(SFX_BACK);
		// switchState y no resetState: el primer mapa lo crea Main con los argumentos de arranque,
		// y resetState los volveria a aplicar (-from, -warp-from o la posicion guardada)
		MusicBeatState.switchState(new OverworldState());
	}

	/** Momento del primer R: el progreso solo se borra si se vuelve a pulsar enseguida. */

	// modo explorar (07/12/2026, peticion del usuario): con 'ow_explore' (C/TAB por defecto, en Controles) las
	// flechas mueven la camara por lo visible del mapa en vez de a BF; la misma tecla (o BACK) vuelve a BF
	var exploring:Bool = false;
	var exploreX:Float = 0;
	var exploreY:Float = 0;
	// sin texto: cuatro flechas en los bordes de la vista (arriba, abajo, izquierda, derecha); la de un lado se
	// esconde cuando la camara ya no puede ir mas hacia alli
	var exploreArrows:Array<FlxSprite> = [];
	var exploreTime:Float = 0;
	var exploreMin:Array<Float> = [0, 0];
	var exploreMax:Array<Float> = [0, 0];
	var shotExplored:Bool = false; // -shot -explore (solo debug)
	var exploreGoal:Array<Float> = null;
	static var shotAnims:Array<String> = []; // -shot -walk / -warp: animacion de BF en cada fotograma (solo debug; sigue de un mundo a otro)
	static inline final EXPLORE_SPEED:Float = 140; // px del mapa por segundo
	static inline final EXPLORE_ARROW_SCALE:Int = 3;
	static inline final EXPLORE_ARROW_MARGIN:Float = 10; // px de pantalla desde el borde de la vista

	// Sonidos del mapa: los del mapa de Mario's Madness (los copia tools/build_world1.py)
	static inline final SFX_MOVE:String = 'overworld/move';     // BF llega a un nodo
	static inline final SFX_UNLOCK:String = 'overworld/unlock'; // se abre un camino
	static inline final SFX_ENTER:String = 'overworld/enter';   // solo si un warp no tiene su sonido (entrar ya no suena)
	static inline final SFX_WRONG:String = 'overworld/wrong';   // no se puede: cerrado o sin destino
	static inline final SFX_BACK:String = 'overworld/back';     // salir del mapa
	public static inline final SFX_SHOP:String = 'overworld/shop_open'; // aparece una tienda

	static inline function sfx(key:String, ?volume:Float = 1):FlxSound
		return FlxG.sound.play(Paths.sound(key), volume);

	function savePosition()
	{
		if (curNodeId == null) return;
		if (!canSave())
		{
			if (Sys.args().contains('-shot') && !OverworldData.testVisited.contains(curWorld)) OverworldData.testVisited.push(curWorld);
			return;
		}

		// un nodo cerrado no se guarda: al volver, BF apareceria en un mapa sin sitio donde estar
		var node:OverworldNodeFile = OverworldData.findNode(worldFile, curNodeId);
		if (node == null || node.type == 'exit' || !OverworldData.isUnlocked(curWorld, worldFile, node)) return;

		FlxG.save.data.overworldPosition = {world: curWorld, node: curNodeId, stack: [for (entry in worldStack) entry.copy()]};
		OverworldData.setWorldVisited(curWorld); // abre su tuberia del mundo principal (OverworldData.partnerOpen)
		FlxG.save.flush();
	}

	/**
	 * Vuelve a la ultima posicion guardada (llamar despues de reset()). false si no hay ninguna
	 * o su mundo ya no existe: entonces se empieza como siempre, en el nodo inicial.
	 */
	public static function restorePosition():Bool
	{
		var pos:Dynamic = FlxG.save.data.overworldPosition;
		if (pos == null || pos.world == null || !OverworldData.exists(pos.world)) return false;

		var stack:Array<Array<String>> = [];
		var saved:Array<Dynamic> = pos.stack;
		if (saved != null)
		{
			for (entry in saved)
			{
				var pair:Array<String> = entry;
				if (pair != null && pair.length > 1 && OverworldData.exists(pair[0])) stack.push([pair[0], pair[1]]);
			}
		}

		curWorld = pos.world;
		curNodeId = pos.node;
		worldStack = stack;
		return true;
	}

	/**
	 * true cuando el menu principal se abrio con ESC desde un mapa: su BACK devuelve a ese mismo
	 * mapa y nodo (con la pila de submundos intacta) en vez de ir a la pantalla de titulo.
	 */
	public static var menuFromMap:Bool = false;

	public static function reset()
	{
		OverworldData.clearWorldCache(); // empieza una partida: los mundos se leen de nuevo
		clearSpriteCache();
		curWorld = OverworldData.DEFAULT_WORLD;
		curNodeId = null;
		fromOverworld = false;
		returnToEditor = false;
		menuFromMap = false;
		lastLevelNode = null;
		pendingReveal = null;
		arrivingFrom = null;
		arrivingByWarp = null;
		arrivingAt = null;
		crossing = null;
		editorWorld = null;
		testStartWorld = null;
		testStartNode = null;
		worldStack = [];
	}

	/** Mundo del que viene BF por un warp: aqui aparece encima de su pareja. Main lo usa con -warp-from. */
	public static var arrivingByWarp:String = null;
	/** Por que puerta de este mundo se llega (con `arrivingFrom` o `arrivingByWarp`): entre W5 y W2X hay varias. */
	static var arrivingAt:String = null;

	/** Se esta jugando el remix del nodo y no su cancion normal (lo elige el menu previo). */
	public static var playingRemix:Bool = false;
	/** Se esta jugando SOUL (backend/Souls): el alma a la que se llama, o null. Es la cancion del nodo con flechas negras. */
	public static var playingSoul:String = null;

	/** Las estrellas que se acaban de sacar (`type`), para llenarlas a la vista al volver al mapa. */
	static var newStars:Array<String> = [];
	/** La estrella del danmaku o del nivel de plataformas recien ganada (`DanmakuState.win`, `PlatformState.goToSong`): se llena a la vista al volver de la cancion del castillo, con las demas. */
	public static var gateStar:String = null;

	/** La estrella del danmaku que se pago y se ha ganado despues, con el castillo ya superado: se vuelve al mapa sin pasar por su cancion (DanmakuState.win, 30/12/2026). */
	public static function gateStarHome(id:String)
	{
		if (gateStar == null) return;
		newStars = [gateStar];
		gateStar = null;
		lastLevelNode = id;
		var file:OverworldFile = OverworldData.loadCached(curWorld);
		var node:OverworldNodeFile = OverworldData.findNode(file, id);
		if (!OverworldData.hasSecret(file, node) || OverworldData.isSecretCompleted(curWorld, id) || !OverworldData.allStars(curWorld, node)) return;
		OverworldData.setCompleted(curWorld, id + OverworldData.SECRET); // era la ultima que faltaba: abre su camino, como al ganar la cancion
		silentStar = true;
		pendingReveal = [curWorld, id + OverworldData.SECRET];
	}

	/**
	 * Llamado al terminar una cancion lanzada desde el overworld: marca el nivel como superado, da sus estrellas (`hits`: los
	 * ataques que le han dado, -1 si la cancion no tiene) y, con `misses` y `accuracy` (0-1) de la partida, su salida secreta (la sacan todas las estrellas o, sin misiones, `secretMode`).
	 * Devuelve la EXP ganada: entera la primera vez que se supera esa cancion y una parte las demas.
	 */
	public static function completeCurrentNode(?misses:Int = -1, ?accuracy:Float = 0, ?hits:Int = -1, ?space:Int = -1, ?stats:backend.OverworldData.SongStats):Int
	{
		if (!fromOverworld || lastLevelNode == null) return 0;

		var file:OverworldFile = OverworldData.loadCached(curWorld);
		var node:OverworldNodeFile = OverworldData.findNode(file, lastLevelNode);
		if (playingSoul != null) // ni estrellas ni caminos: la EXP de repetir, y al volver al mapa contesta el alma
		{
			backend.Souls.songWon(playingSoul);
			var gain:Float = Items.expMultiplier();
			if (Items.coinFlips.length > 0) FlxG.sound.play(Paths.sound(gain > 0 ? 'touhou/extend' : 'overworld/wrong'));
			var extra:Int = Items.bonusXP(node.song);
			Items.songWon();
			return OverworldData.awardLevelXP(node.song, gain, extra);
		}
		var firstTime:Bool = !OverworldData.isCompleted(curWorld, lastLevelNode);
		newStars = OverworldData.takeStars(curWorld, node, playingRemix, misses, accuracy, hits, space, stats);
		if (gateStar != null)
		{
			// solo si se vuelve del propio castillo: ganado el danmaku se puede salir de la cancion y superar despues otro nivel
			if (node.missions != null && Lambda.exists(node.missions, m -> OverworldData.starName(m) == gateStar) && !newStars.contains(gateStar)) newStars.unshift(gateStar);
			gateStar = null;
		}
		if (!playingRemix)
		{
			OverworldData.setCompleted(curWorld, lastLevelNode);
			if (firstTime) backend.RaymondCastles.beaten(curWorld, node); // el castillo final: una charla con ella antes del mapa
			backend.RaymondFinale.beaten(curWorld, node); // Broken Reality y Unbeatable: lo que viene despues (cada vez, hasta resolverlo)
		}
		else firstTime = false; // el remix solo da su estrella (y solo se juega con la normal superada)

		var byStars:Bool = node != null && node.missions != null && node.missions.length > 0;
		var secretNow:Bool = misses >= 0 && node != null && OverworldData.hasSecret(file, node)
			&& !OverworldData.isSecretCompleted(curWorld, node.id)
			&& (byStars ? OverworldData.allStars(curWorld, node) : (backend.TestKeys.fullWin || !backend.TestKeys.plainWin && OverworldData.secretAchieved(node, misses, accuracy, songSecret)));
		silentStar = false;
		if (secretNow)
		{
			OverworldData.setCompleted(curWorld, node.id + OverworldData.SECRET);
			// se abre sin aviso ni sonido, como un camino normal (20/12/2026): la estrella que lo saca se llena en silencio
			silentStar = byStars;
		}

		// repetir un nivel ya superado no abre nada nuevo: solo se anima la primera vez (o la
		// primera vez que se saca su salida secreta, y entonces solo lo que abre ella)
		// (ni ganar uno saltado con el Skip Ticket: su camino ya esta hecho)
		if (firstTime && !OverworldData.isSkipped(curWorld, lastLevelNode)) pendingReveal = [curWorld, lastLevelNode];
		else if (secretNow) pendingReveal = [curWorld, lastLevelNode + OverworldData.SECRET];

		// EXP (la moneda de las tiendas de Gaster): entera la primera vez, aunque luego se reinicie el mundo con R; despues, una parte.
		// Los objetos en uso la cambian (antes de gastarse): monedas y la de dos caras, que suena segun salga
		var multiplier:Float = Items.expMultiplier();
		if (Items.coinFlips.length > 0)
			FlxG.sound.play(Paths.sound(multiplier > 0 ? 'touhou/extend' : 'overworld/wrong'));
		var beaten:String = node == null ? null : firstPart != null ? node.nextSong : playingRemix ? node.remix : node.song;
		var bonus:Int = beaten == null ? 0 : Items.bonusXP(beaten); // P-Switch, Gray P-Switch y Old Twitter: EXP fija, aparte
		Items.songWon();
		if (node == null || node.type != 'level') return 0;
		var gained:Int = OverworldData.awardLevelXP(playingRemix ? node.remix : node.song, multiplier, bonus);
		if (firstPart != null)
		{
			gained += OverworldData.awardLevelXP(node.nextSong, multiplier);
			backend.SecondSong.mark(node, 'won');
		}
		firstPart = null;
		return gained;
	}

	// ------------------------------------------------------------------ dos canciones seguidas en un nodo (`nextSong`, 27/12/2026)
	/** Lo hecho en la primera de las dos; null: no hay ninguna a medias. Se queda al reintentar la segunda y se olvida al entrar en otro nivel. */
	static var firstPart:{next:String, stats:backend.OverworldData.SongStats, notes:Float, fair:Bool, lives:Int, switches:Int, sicks:Int, tweets:Int} = null;

	/** Se esta tocando la segunda de las dos. */
	public static inline function onSecondSong():Bool
		return firstPart != null;

	/** El nodo de la cancion que se esta tocando. */
	public static function songNode():OverworldNodeFile
		return OverworldData.findNode(OverworldData.loadCached(curWorld), lastLevelNode);

	/** La cancion que va detras de la que se esta tocando, o null. */
	public static function followUp():String
	{
		if (!fromOverworld || lastLevelNode == null || playingRemix || playingSoul != null || firstPart != null) return null;
		var node:OverworldNodeFile = songNode();
		return backend.SecondSong.has(node) ? node.nextSong : null;
	}

	/** Ganada la primera: se guarda como ha ido (`notes`: las notas que cuentan para la precision). */
	public static function firstPartDone(next:String, stats:backend.OverworldData.SongStats, notes:Float, fair:Bool)
	{
		firstPart = {next: Paths.formatToSongPath(next), stats: stats, notes: notes, fair: fair,
			lives: Items.livesUsed, switches: Items.switchXP, sicks: Items.lateSicks, tweets: Items.tweetNotes};
	}

	/** Los objetos, tambien por las dos: el 1-Up gastado en la primera ya no salva en la segunda, y la EXP fija ganada alli se cobra (Items.startSong). */
	public static function carryItems()
	{
		if (firstPart == null) return;
		Items.livesUsed = firstPart.lives;
		Items.switchXP = firstPart.switches;
		Items.lateSicks = firstPart.sicks;
		Items.tweetNotes = firstPart.tweets;
	}

	/** A la segunda, sin fundidos ni pasar por el mapa. */
	public static function playFollowUp()
	{
		backend.SecondSong.mark(songNode(), 'playing');
		Song.loadFromJson(Highscore.formatSong(firstPart.next, PlayState.storyDifficulty), firstPart.next);
		FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
		LoadingState.prepareToSong();
		LoadingState.loadAndSwitchState(new PlayState());
	}

	/** Si la primera de las dos vale para el mapa (ni practica ni bot). */
	public static inline function firstPartFair():Bool
		return firstPart == null || firstPart.fair;

	/** El resultado de las dos juntas, que es el que miran las misiones; sin primera, el mismo. */
	public static function wholeStats(now:backend.OverworldData.SongStats, notes:Float):backend.OverworldData.SongStats
	{
		if (firstPart == null) return now;
		var first = firstPart.stats;
		inline function sum(a:Int, b:Int):Int return a < 0 ? b : b < 0 ? a : a + b; // -1: esa cancion no lo tiene
		var all:Float = firstPart.notes + notes;
		return {
			misses: first.misses + now.misses,
			accuracy: all > 0 ? (first.accuracy * firstPart.notes + now.accuracy * notes) / all : now.accuracy,
			hits: sum(first.hits, now.hits),
			space: sum(first.space, now.space),
			sloppy: sum(first.sloppy, now.sloppy),
			health: now.health,
			hearts: now.hearts < 0 ? first.hearts : now.hearts,
			gearUsed: first.gearUsed || now.gearUsed,
			combo: Std.int(Math.max(first.combo, now.combo)),
			bad: first.bad + now.bad,
			lowest: Math.min(first.lowest, now.lowest),
			gauge: Math.max(first.gauge, now.gauge),
			own: Math.max(first.own, now.own),
			secret: first.secret || now.secret,
			gear: now.gear.concat([for (name in first.gear) if (!now.gear.contains(name)) name]),
			holds: first.holds + now.holds,
			ghost: first.ghost + now.ghost,
			revived: first.revived || now.revived
		};
	}

	/** Se ha sobrevivido a Raymond: al volver al mapa se llena su estrella y se abre el camino que esperaba por ella. */
	public static function raymondSurvived(world:String, id:String, star:String)
	{
		if (world != curWorld) return;
		if (!newStars.contains(star)) newStars.push(star);
		pendingReveal = [world, id];
	}

	/** Por que no vale aqui el Skip Ticket (null: vale). Solo en un nivel con cancion sin superar, que no sea castillo ni interruptor. */
	public static function skipProblem():String
	{
		var node:OverworldNodeFile = OverworldData.findNode(OverworldData.loadCached(curWorld), curNodeId);
		if (node == null || node.type != 'level' || node.song == null || node.song.length < 1) return backend.GameLines.at('map_notice', 2);
		if (OverworldData.switchCard(node) != null || OverworldData.isCastle(node)) return backend.GameLines.at('map_notice', 3);
		if (OverworldData.isCompleted(curWorld, node.id) || OverworldData.isSkipped(curWorld, node.id)) return backend.GameLines.at('map_notice', 4);
		return null;
	}

	/** Usa el Skip Ticket en el nivel donde esta BF: se apunta y el mapa se vuelve a abrir, revelando su camino. */
	public static function useSkipTicket()
	{
		#if ACHIEVEMENTS_ALLOWED Achievements.unlock('first_item'); #end
		OverworldData.setCompleted(curWorld, curNodeId + OverworldData.SKIPPED);
		pendingReveal = [curWorld, curNodeId + OverworldData.SKIPPED];
		switchToMap(true);
	}

	/** BF llega volando por el P-Balloon: baja como por una estrella. */
	static var balloonArrival:Bool = false;

	/**
	 * P-Balloon (20/12/2026, el usuario): se elige adonde en la lista de niveles (la de 'ow_levels', con los mundos ya
	 * visitados). Si se vuelve atras sin elegir, el globo se queda.
	 */
	public function chooseBalloonTarget(free:Bool = false)
	{
		freeFlight = free;
		openSubState(new substates.LevelListSubState(camHUD, curWorld, useBalloon));
	}

	/** Vuela con el Yin-Yang Orb, que no se gasta (Items.keyWorks). */
	var freeFlight:Bool = false;

	/** Usa el P-Balloon: se gasta, BF sale volando como por una estrella y baja en ese nodo (solo llega: no entra). */
	function useBalloon(world:String, node:OverworldNodeFile)
	{
		if (!freeFlight) Items.removeOne(Items.P_BALLOON);
		#if ACHIEVEMENTS_ALLOWED Achievements.unlock('first_item'); #end
		busy = true;
		var changing:Bool = world != curWorld;
		starExit(function()
		{
			if (changing)
			{
				curWorld = world;
				worldStack = []; // como un warp: las salidas sin pila encuentran solas su mapa de fuera
			}
			curNodeId = node.id;
			balloonArrival = true;
			switchToMap(true);
		});
		if (changing) new FlxTimer().start(1.3, function(_:FlxTimer) leaveMusic(world, 1.2));
	}

	/**
	 * Logros del mapa (20/12/2026): se dan al entrar si la partida ya los cumple (tambien la de antes de que existieran).
	 * Los de cada mundo (`world<N>_castle` y `_complete`) se miran para los mundos que tengan el suyo en Achievements.
	 */
	function checkAchievements()
	{
		#if ACHIEVEMENTS_ALLOWED
		backend.EventSave.settle(true); // los de una partida de eventos recien hecha, sin avisos
		var visited:Dynamic = FlxG.save.data.overworldVisited;
		if (curWorld == 'world0' || (visited != null && Std.isOfType(visited, Array) && (visited : Array<String>).contains('world0')))
			Achievements.unlock('warp_zone');
		if (Cards.owned().length > 0) Achievements.unlock('first_switch');
		for (key in OverworldData.getProgress().keys())
			if (key.endsWith(OverworldData.SECRET))
			{
				Achievements.unlock('first_secret');
				break;
			}
		for (world in [for (n in 1...15) 'world$n'].concat(['world1x', 'world2x', 'world3x', 'worldl']))
		{
			if (Achievements.isUnlocked('${world}_complete')) continue;
			var file:OverworldFile = OverworldData.loadCached(world);
			if (file == null) continue;
			for (node in file.nodes)
				// el de la torre, el que lleva danmaku: W2 y W4 tienen otro castillo antes (23/12/2026)
				if (OverworldData.isCastle(node) && (node.danmaku != null && node.danmaku.length > 0 || Std.parseInt(world.substr(5)) == null || world.endsWith('x'))
					&& Achievements.exists('${world}_castle') && OverworldData.isCompleted(world, node.id)) Achievements.unlock('${world}_castle');
			var stars:Array<Int> = OverworldData.worldStars(world, file);
			var secrets:Array<Int> = OverworldData.secretCount(world, file);
			if (stars[1] > 0 && stars[0] >= stars[1] && secrets[0] >= secrets[1]) Achievements.unlock('${world}_complete');
		}
		var power:Int = OverworldData.starPower();
		for (step in Achievements.STAR_POWER_STEPS)
			if (power >= step && Achievements.exists('star_power_$step')) Achievements.unlock('star_power_$step');
		backend.EventSave.settle(false);
		#end
	}

	/** Si el nivel que se esta jugando tiene una salida secreta sin sacar (la carta amarilla avisa). Con -card, siempre. */
	public static function secretExitPending():Bool
	{
		if (!fromOverworld || lastLevelNode == null) return #if debug Sys.args().contains('-card') #else false #end;
		var file:OverworldFile = OverworldData.loadCached(curWorld);
		var node:OverworldNodeFile = OverworldData.findNode(file, lastLevelNode);
		return node != null && OverworldData.hasSecret(file, node) && !OverworldData.isSecretCompleted(curWorld, node.id);
	}

	/**
	 * Se ha pulsado el interruptor de un nodo (PlatformState): cuenta como superarlo, asi que abre sus caminos, y da su carta.
	 * Devuelve si la carta es nueva. No da EXP: no es una cancion.
	 */
	public static function pressSwitch(world:String, nodeId:String, card:String):Bool
	{
		if (!OverworldData.isCompleted(world, nodeId))
		{
			if (Main.isTestRun() && !backend.BetaTester.on) OverworldData.testCompleted.push('$world::$nodeId'); // las pruebas no tocan la partida
			else OverworldData.setCompleted(world, nodeId);
			pendingReveal = [world, nodeId];
		}
		return Cards.give(card);
	}

	/** Vuelve al mapa desde un nivel de plataformas: el negro se aclara a saltos y salen los caminos que abre su interruptor. */
	public static function backFromPlatform()
		switchToMap(true);

	/** Al volver al mapa se avisa de que se acaba de sacar una salida secreta. */
	/** BF anda un 15 % mas rapido que lo que dice cada mundo (`walkSpeed`), sin tocar sus JSON (20/12/2026). */
	static inline final WALK_BOOST:Float = 1.15;
	/** La ultima estrella que se llena al volver es la que abre la salida secreta: se llena sin sonido (20/12/2026). */
	static var silentStar:Bool = false;

	/**
	 * Salida secreta en modo 'song': la pone a true la cancion (su escenario) cuando el jugador la
	 * consigue, p. ej. chaos al reunir las 7 esmeraldas. PlayState la vuelve a false al empezar.
	 */
	public static var songSecret:Bool = false;

	/** Llaves recogidas en la cancion que se esta jugando (p. ej. la de Bad Day): se dan al acabarla. */
	public static var songKeys:Array<String> = [];

	/**
	 * Vuelve al mapa (usado por PlayState, pausa y game over): el mapa se abre con el iris y pone su
	 * propia musica. Quien llama NO debe poner la del menu despues (sonaba unos segundos, mientras
	 * se cargaba el mapa).
	 */
	public static function backToOverworld()
	{
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		fromOverworld = false;
		fadeOpenNext = true; // Mario's Madness: el negro se aclara a saltos (antes, iris)
		FlxTransitionableState.skipNextTransOut = true;
		MusicBeatState.switchState(new OverworldState());
	}

	/**
	 * Raymond lo ha echado de Iron Blue: BF se queda donde estaba, en el nodo de la tienda, ya sin nadie (su agujero, cerrado). La mudanza se
	 * ve la primera vez que vuelva a W0 (objects.events.GasterArrives).
	 */
	public static function thrownOut()
	{
		if (curWorld != 'world3') worldStack = [];
		curWorld = 'world3';
		curNodeId = objects.events.GasterArrives.NODE;
		backToOverworld();
	}

	/** Ya se ha mirado en este mapa si toca. */
	var steamChecked:Bool = false;

	/** La primera vez en W14, Raymond va a por Steam (backend/Mischief). true: acaba de interrumpir. */
	function steamDue():Bool
	{
		if (steamChecked || curWorld != 'world14' || returnToEditor || poppingStars.length > 0) return false;
		steamChecked = true;
		if (!Main.isTestRun() && backend.Raymond.phase < backend.Raymond.DONE) return false;
		var lines = backend.Mischief.steamLines();
		if (lines == null) return false;
		openSubState(new substates.RaymondInterrupt(lines, camHUD, backend.Mischief.steamDone));
		return true;
	}

	var actTime:Float = 5;

	/** Raymond se ha dado cuenta de algo que ha hecho el jugador fuera del juego (backend/PlayerActs). true: acaba de interrumpir. */
	function actDue(elapsed:Float):Bool
	{
		if (returnToEditor || poppingStars.length > 0) return false;
		actTime -= elapsed;
		if (actTime > 0) return false;
		actTime = 3;
		var lines = backend.PlayerActs.notice();
		if (lines == null) return false;
		// si acaba de caer en la pagina de su tienda, despues abre el mapa con el camino a su castillo (el usuario, 30/12/2026)
		var road:Bool = backend.PlayerActs.marksRoad && substates.WorldMapSubState.has(curWorld);
		openSubState(new substates.RaymondInterrupt(lines, camHUD, !road ? null : () -> openSubState(new substates.WorldMapSubState(camHUD, curWorld, curNodeId))));
		return true;
	}


	/** BF parado en W0 y Gaster acaba de mudarse: se ve como llega, una vez (objects.events.GasterArrives). true: empieza. */
	function gasterDue():Bool
	{
		if (returnToEditor || poppingStars.length > 0 || !objects.events.GasterArrives.pending(curWorld)) return false;
		mapEvent = new objects.events.GasterArrives();
		mapEvent.id = objects.events.GasterArrives.ID;
		mapEvent.place(this);
		mapEvent.begin();
		return true;
	}

	/** El siguiente mapa se abre con el iris desde BF en vez del fundido de Psych. */
	public static var irisOpenNext:Bool = false;
	/** El siguiente mapa se abre con el fundido a saltos de SMW (despues de viajar en una estrella). */
	public static var fadeOpenNext:Bool = false;

	// ------------------------------------------------------------- construccion
	var worldFile:OverworldFile;

	var camGame:FlxCamera;
	var camHUD:FlxCamera;
	var camFollow:FlxObject;

	var spritesBack:FlxTypedGroup<FlxSprite>;
	var roadsGroup:FlxTypedGroup<FlxSprite>;
	var dotsGroup:FlxTypedGroup<FlxSprite>;
	var nodesGroup:FlxTypedGroup<FlxSprite>;
	var marksGroup:FlxTypedGroup<FlxSprite>;
	var spritesFront:FlxTypedGroup<FlxSprite>;

	// ---------------------------------------------------------------- orden por altura (eje Y)
	/** Lo que se ordena por altura: caminos, puntitos, nodos, decorados "por altura" y BF (sortDepth). */
	var depthGroup:FlxTypedGroup<FlxSprite>;
	/** Los decorados "por altura" (OverworldData.depthOf) y su base (la de toda su pieza, si son de una). */
	var sortedDecor:Array<FlxSprite> = [];
	var decorKeys:Map<FlxSprite, Float> = new Map<FlxSprite, Float>();
	/** Nodos que van encima de los decorados (OverworldData.isOverlayNodeImage: el vacio de la tienda). */
	var overlayNodes:Array<FlxSprite> = [];

	static inline final OVERLAY_KEY:Float = 1e6;
	/** Un puente que pasa por encima de otro camino (OverworldFile.roads.bridges) tapa a todo lo ordenado. */
	static inline final OVERPASS_KEY:Float = 1e5;
	/** Un nodo gana a los trozos de camino que lo tocan (estan en el suelo, el nodo encima). */
	static inline final NODE_BIAS:Float = 6;

	/**
	 * Ordena depthGroup por la base de cada cosa: lo de mas abajo en el mapa se dibuja despues y tapa a lo de mas
	 * arriba (BF pasa por detras de un monticulo si va por encima de el y por delante si va por debajo). Los
	 * caminos cuentan por su centro, los nodos por su base (+NODE_BIAS) y BF por sus pies; encima de un nodo, BF
	 * siempre por delante de el. Lo marcado "delante" va aparte, encima de todo.
	 */
	function sortDepth()
	{
		var items:Array<FlxSprite> = [];
		var keys:Map<FlxSprite, Float> = new Map<FlxSprite, Float>();
		inline function put(spr:FlxSprite, key:Float)
		{
			if (spr == null || !spr.exists) return;
			items.push(spr);
			keys.set(spr, key);
		}
		for (spr in sortedDecor) put(spr, decorKeys.get(spr));
		for (spr in roadsGroup.members) if (spr != null) put(spr, roadKey(spr));
		for (spr in dotsGroup.members) if (spr != null) put(spr, spr.y + spr.height * 0.5);
		for (spr in nodesGroup.members)
			if (spr != null) put(spr, overlayNodes.contains(spr) ? OVERLAY_KEY : spr.y + spr.height + NODE_BIAS);
		if (player != null)
		{
			// BF va siempre por encima de los nodos, caminos y puntitos que toca (17/11/2026: al llegar a un nodo
			// subiendo o bajando se veia un instante por debajo, porque solo se subia con su centro ya dentro)
			var feet:Float = player.y + player.height;
			var left:Float = player.x;
			var right:Float = player.x + player.width;
			var top:Float = player.y;
			var bottom:Float = player.y + player.height;
			inline function raiseOver(spr:FlxSprite)
			{
				if (spr != null && spr.exists && spr.visible && keys.exists(spr) && spr.x < right && spr.x + spr.width > left
					&& spr.y < bottom && spr.y + spr.height > top)
					feet = Math.max(feet, keys.get(spr) + 0.5);
			}
			for (spr in nodesGroup.members)
			{
				if (spr == null) continue;
				if (!overlayNodes.contains(spr)) raiseOver(spr);
				// el vacio de la tienda va encima de todo lo ordenado, menos de BF: en cuanto lo toca, BF va por encima
				// (07/12/2026, el usuario: antes solo si sus pies estaban dentro, y le tapaba la cabeza)
				else if (spr.visible && spr.x < right && spr.x + spr.width > left && spr.y < bottom && spr.y + spr.height > top)
					feet = Math.max(feet, OVERLAY_KEY + 0.5);
			}
			for (spr in roadsGroup.members) if (!isUnderpass(spr)) raiseOver(spr);
			for (spr in dotsGroup.members) raiseOver(spr);
			put(player, feet);
			for (i => spr in playerExtras) put(spr, feet + 0.01 * (i + 1));
		}
		haxe.ds.ArraySort.sort(items, function(a:FlxSprite, b:FlxSprite):Int
		{
			var ka:Float = keys.get(a);
			var kb:Float = keys.get(b);
			return ka < kb ? -1 : (ka > kb ? 1 : 0);
		});
		// sin add(): con cientos de trozos de camino, add() busca repetidos en cada uno y en cada fotograma
		@:privateAccess
		{
			depthGroup.members = items;
			depthGroup.length = items.length;
		}
	}

	/**
	 * La altura de un trozo de camino en el orden de dibujo: su centro, o encima de todo si es un paso elevado. Si es alto no pasa
	 * de su borde de arriba + NODE_BIAS: asi queda siempre debajo de los nodos que toca (13/12/2026: en W2 y W10, el camino que
	 * sale hacia abajo tapaba el borde del boton del "!").
	 */
	static function roadKey(spr:FlxSprite):Float
		return (Std.isOfType(spr, RoadPiece) && cast(spr, RoadPiece).overpass) ? OVERPASS_KEY : spr.y + Math.min(spr.height * 0.5, NODE_BIAS);

	/** Un paso elevado bajo el que pasa BF: no va por ese camino ni esta en uno de sus nodos. */
	function isUnderpass(spr:FlxSprite):Bool
	{
		if (spr == null || !Std.isOfType(spr, RoadPiece)) return false;
		var piece:RoadPiece = cast spr;
		if (!piece.overpass || piece.road == null) return false;
		return piece.road != walkPath && piece.road.a != curNodeId && piece.road.b != curNodeId;
	}

	var player:FlxSprite;
	var nodeSprites:Map<String, FlxSprite> = new Map<String, FlxSprite>();

	var nameTxt:FlxText;
	var hintTxt:FlxText;
	var errorTxt:FlxText;

	var mapWidth:Float = 0;
	var mapHeight:Float = 0;
	/** Lo que puede ensenar la camara: [x, y, ancho, alto] (ver viewArea). */
	var mapArea:Array<Float> = [0, 0, 0, 0];

	var playerX:Float = 0;
	var playerY:Float = 0;
	var facing:String = 'down';

	var walking:Bool = false;
	var walkQueue:Array<Array<Float>> = [];
	var walkTarget:OverworldNodeFile = null;
	/** Como recorre BF el camino por el que va: 'walk', 'swim' o 'climb' (campo `move` del camino). */
	var walkMove:String = 'walk';
	/** El camino por el que va es una carretera: anda, trepa o nada segun el terreno que pisa. */
	var walkRoad:Bool = false;
	/** El camino por el que va (o por el que ha llegado). */
	var walkPath:OverworldPathFile = null;
	/** Lo que hay bajo cada pixel del mapa (ver OverworldTerrain); vacio en un mapa sin tiles. */
	var terrain:OverworldTerrain;
	/** El nodo del que salio BF en su ultimo paseo (para volver de una salida que aun no lleva a nada). */
	var walkFrom:String = null;
	/** Camino recien abierto por el que BF ira solo cuando acabe de revelarse (ver buildPaths). */
	var autoWalkPath:OverworldPathFile = null;

	var busy:Bool = false;

	public function new(?world:String = null, ?node:String = null)
	{
		if (world != null) curWorld = world;
		if (node != null) curNodeId = node;
		super();
	}

	override function create()
	{
		fromOverworld = false;
		objects.events.GasterArrives.rocks = [];
		backend.Shops.dueling = null;
		// al volver de una cancion o del danmaku se suelta todo lo suyo (16/12/2026); al cruzar de mundo no, que el mapa se reutiliza
		if (Paths.freeOnNextMenu) Paths.clearAllMemory();

		#if debug
		MapEvents.prepareTest(); // -event <id>: su mundo, todo abierto y BF en el nodo del que sale
		#end

		// la pila nunca puede contener el mapa actual (p. ej. una partida guardada con una pila
		// corrupta de versiones anteriores): se recorta desde donde aparezca
		var self:Int = stackIndexOf(curWorld);
		if (self > -1) worldStack = worldStack.slice(0, self);

		// de cache: los archivos solo cambian al guardar en el editor (que la vacia), y un mundo
		// pintado tarda en leerse cada vez que BF vuelve de una cancion
		worldFile = OverworldData.loadCached(curWorld);
		if (worldFile != null && !returnToEditor) escapeClosedWorld();
		if (worldFile == null)
		{
			irisOpenNext = false;
			fadeOpenNext = false;
			FlxTransitionableState.skipNextTransOut = false;
			var msg:String = 'COULD NOT LOAD WORLD "$curWorld"\n\nassets/shared/overworlds/$curWorld.json\n\nACCEPT: open the world editor\nBACK: main menu';
			FlxTransitionableState.skipNextTransIn = true;
			MusicBeatState.switchState(new ErrorState(msg,
				function() MusicBeatState.switchState(new states.editors.OverworldEditorState(curWorld)),
				function() MusicBeatState.switchState(new MainMenuState())));
			return;
		}

		#if debug
		// en debug los avisos del grafo salen por consola cada vez que se carga un mundo
		for (problem in OverworldData.checkWorld(worldFile, curWorld)) trace('Overworld "$curWorld": $problem');
		#end

		#if debug
		// -visited <mundo,mundo...>: como si BF ya hubiera estado en ellos (solo en esta ejecucion), para ver abiertas sus puertas
		var visitedArg:Int = Sys.args().indexOf('-visited');
		if (visitedArg > -1 && visitedArg + 1 < Sys.args().length)
			for (world in Sys.args()[visitedArg + 1].split(',')) if (!OverworldData.testVisited.contains(world)) OverworldData.testVisited.push(world);
		#end

		#if debug
		// -reveal <nodo>: como si se acabara de superar ese nodo (solo en esta ejecucion, sin guardarlo), para ver como se abre
		var revealArg:Int = Sys.args().indexOf('-reveal');
		if (revealArg > -1 && revealArg + 1 < Sys.args().length && OverworldData.testCompleted.length < 1)
		{
			OverworldData.testCompleted.push('$curWorld::${Sys.args()[revealArg + 1]}');
			pendingReveal = [curWorld, Sys.args()[revealArg + 1]];
			OverworldData.testVisited.push(curWorld); // se ha superado desde dentro: este mundo ya cuenta como visitado
		}
		#end

		camGame = initPsychCamera();
		// estilo Mario's Madness: el mapa se ve por la ventana de un marco de SMW (VIEW_*), con bandas negras a los
		// lados; encima de la ventana va camFx (iris y mosaico) y encima de todo camHUD (marco, nombre, game over)
		camGame.x = VIEW_X;
		camGame.y = VIEW_Y;
		camGame.setSize(VIEW_W, VIEW_H);
		// encima del mapa, con su misma vista: la nieve y BF sobre la niebla (MapFilters)
		var camOver:FlxCamera = new FlxCamera(VIEW_X, VIEW_Y, VIEW_W, VIEW_H);
		camOver.bgColor.alpha = 0;
		camOver.pixelPerfectRender = true;
		FlxG.cameras.add(camOver, false);
		camFx = new FlxCamera(VIEW_X, VIEW_Y, VIEW_W, VIEW_H);
		camFx.bgColor.alpha = 0;
		FlxG.cameras.add(camFx, false);
		camHUD = new FlxCamera();
		camHUD.bgColor.alpha = 0;
		FlxG.cameras.add(camHUD, false);
		setupMapShaders();

		persistentUpdate = true; // con el inventario abierto, el mapa sigue moviendose
		FlxG.mouse.visible = false;
		tutorialDue = returnToEditor ? 0 : (Main.isTestRun() && !backend.BetaTester.on ? testTutorial() : substates.OverworldTutorialSubState.due());
		if (!returnToEditor) checkAchievements();

		#if DISCORD_ALLOWED
		DiscordClient.changePresence('Overworld', worldFile.displayName);
		#end

		buildMap();
		buildHUD();
		buildIris();
		// los filtros de W1X, W2X y W3X (con los shaders apagados no hay, como el mosaico)
		if (mosaic != null) add(mapFilters = new objects.MapFilters(curWorld, camGame, camOver, player, crossing != null));
		if (storm != null) add(storm);

		// si BF esta entrando andando por una salida, se guarda al llegar al primer nodo
		if (!walking) savePosition();
		else if (!returnToEditor)
		{
			// los eventos del camino por el que se llega (La luz de casa). El de Raymond, no: ese, con el mapa ya abierto
			walkFrom = curNodeId;
			prepareEvent(walkQueue, true);
		}

		camGame.zoom = worldFile.zoom;
		// dibujo ajustado al pixel: con la camara en una posicion fraccionaria, entre tile y tile
		// pintado se veian rayitas del fondo
		camGame.pixelPerfectRender = true;
		applyCameraBounds();
		camGame.follow(camFollow, LOCKON, 0.12);
		if (crossing == null) camGame.snapToTarget();
		else
		{
			// de un mundo a otro de la misma region: todo sigue donde estaba (camara, olas y paso de BF)
			camGame.scroll.set(crossing.scrollX, crossing.scrollY);
			if (backdrop != null && backdrop.animation.curAnim != null)
				backdrop.animation.curAnim.curFrame = crossing.seaFrame % backdrop.animation.curAnim.numFrames;
			if (walking && walkQueue.length > 0)
			{
				updateFacing(walkQueue[0][0] - playerX, walkQueue[0][1] - playerY);
				if (player.animation.curAnim != null && player.animation.curAnim.name == crossing.playerAnim)
					player.animation.curAnim.curFrame = crossing.playerFrame;
			}
			#if debug trace('cruce a $curWorld: ${Math.round((haxe.Timer.stamp() - crossing.time) * 1000)} ms'); #end
			crossing = null;
		}

		// Llegando por un warp: de una estrella BF baja volando mientras se abre la pantalla; de una
		// tuberia sale con la pantalla ya abierta
		var entrance:Void->Void = null;
		if (warpEntrance == 'star') starArrival();
		else if (warpEntrance == 'pipe') entrance = pipeArrival;

		if (fadeOpenNext)
		{
			fadeOpenNext = false;
			irisOpenNext = false;
			var fadeTime:Float = fadeSteps() * FADE_STEP_TIME; // antes de abrir: fadeOpen deja el fundido corto para la siguiente vez
			fadeOpen(entrance);
			if (revealing) revealTimer += fadeTime;
			if (quaking) quakeTime -= fadeTime;
		}
		else if (irisOpenNext)
		{
			irisOpenNext = false;
			irisOpen(entrance);
			if (revealing) revealTimer += IRIS_OPEN_TIME; // los caminos nuevos salen con el iris ya abierto
			if (quaking) quakeTime -= IRIS_OPEN_TIME;
		}
		else if (entrance != null) entrance();

		OverworldMusic.play(objects.events.WorldFire.music(curWorld, worldFile.music));

		super.create();
		#if debug objects.platform.PlatformRecorder.start(() -> ''); #end // -platform-record <carpeta> <segundos>: video sin ventana, tambien del mapa
	}

	/**
	 * Un mapa sin ningun nodo abierto dejaria a BF atrapado para siempre (p. ej. la posicion
	 * guardada en el mundo central despues de reiniciar el mundo que abria su tuberia): se vuelve
	 * al mapa de fuera o, si no hay, al mundo por defecto. Probando desde el editor no, alli se
	 * quiere ver el aviso.
	 */
	function escapeClosedWorld()
	{
		var tries:Int = 0;
		while (worldFile != null && !Lambda.exists(worldFile.nodes, n -> OverworldData.isUnlocked(curWorld, worldFile, n)) && tries++ < 8)
		{
			if (worldStack.length > 0)
			{
				var parent:Array<String> = worldStack.pop();
				curWorld = parent[0];
				curNodeId = parent[1];
			}
			else if (curWorld != OverworldData.DEFAULT_WORLD && OverworldData.exists(OverworldData.DEFAULT_WORLD))
			{
				curWorld = OverworldData.DEFAULT_WORLD;
				curNodeId = null;
			}
			else return;

			arrivingFrom = null;
			arrivingByWarp = null;
			arrivingAt = null;
			worldFile = OverworldData.loadCached(curWorld);
		}
	}

	/**
	 * Sprites del fondo ya colocados. Si el mundo tiene bgTile, se repite en mosaico hasta
	 * cubrir todo lo que ocupen nodos y decorados (util para un fondo de mar).
	 */
	public static function buildBackgroundSprites(file:OverworldFile):Array<FlxSprite>
	{
		var result:Array<FlxSprite> = [];
		if (file.bg == null || file.bg.length < 1) return result;

		var first:FlxSprite = buildSprite(file.bg, file.bgAnim, file.bgFps);
		first.setPosition(0, 0);
		result.push(first);

		if (!file.bgTile || first.width < 8 || first.height < 8) return result;

		var size:Array<Float> = tiledMapSize(file, first.width, first.height);
		var columns:Int = Std.int(Math.min(12, Math.round(size[0] / first.width)));
		var rows:Int = Std.int(Math.min(12, Math.round(size[1] / first.height)));

		for (row in 0...rows)
		{
			for (column in 0...columns)
			{
				if (row == 0 && column == 0) continue;

				var tile:FlxSprite = buildSprite(file.bg, file.bgAnim, file.bgFps);
				tile.setPosition(column * first.width, row * first.height);
				result.push(tile);
			}
		}
		return result;
	}

	/**
	 * Tamaño del mapa cuando el fondo va en mosaico: lo que ocupan nodos y decorados (y como
	 * minimo un tile), redondeado a tiles enteros. Devuelve [ancho, alto].
	 */
	public static function tiledMapSize(file:OverworldFile, tileWidth:Float, tileHeight:Float):Array<Float>
	{
		var targetWidth:Float = tileWidth;
		var targetHeight:Float = tileHeight;

		for (node in file.nodes)
		{
			// las salidas pueden quedar fuera del mapa a proposito: BF se va andando de la pantalla
			if (node.type == 'exit') continue;
			if (node.x + 32 > targetWidth) targetWidth = node.x + 32;
			if (node.y + 32 > targetHeight) targetHeight = node.y + 32;
		}
		for (spr in file.sprites)
		{
			// lo que ocupa el dibujo: su fotograma por la escala (64 si la imagen no se puede leer).
			// Antes se suponian siempre 64 px, y un mapa de tiles de 8 pintado hasta el borde crecia
			// un fondo entero de mar vacio por la derecha y por abajo
			// (el fotograma de su animacion, no el primero del atlas: en una biblioteca de decorados cambian de tamaño)
			var size:Array<Int> = (spr.image != null && spr.image.length > 0) ? OverworldData.frameSize(spr.image, spr.anim) : null;
			var scale:Float = spr.scale > 0 ? spr.scale : 1;
			var right:Float = spr.x + ((size != null && size[0] > 0) ? size[0] * scale : 64);
			var bottom:Float = spr.y + ((size != null && size[1] > 0) ? size[1] * scale : 64);
			if (right > targetWidth) targetWidth = right;
			if (bottom > targetHeight) targetHeight = bottom;
		}

		return [Math.ceil(targetWidth / tileWidth) * tileWidth, Math.ceil(targetHeight / tileHeight) * tileHeight];
	}

	/** El mar en mosaico, si el mundo lo lleva. */
	var backdrop:FlxBackdrop = null;

	function buildMap()
	{
		var bgWidth:Float = FlxG.width;
		var bgHeight:Float = FlxG.height;

		if (worldFile.bgTile && OverworldData.imageExists(worldFile.bg))
		{
			// Mosaico infinito: si el mapa es mas pequeño que la pantalla, la camara lo centra
			// y el fondo sigue llenando los lados en vez de dejar bandas negras.
			backdrop = new FlxBackdrop();
			buildSprite(worldFile.bg, worldFile.bgAnim, worldFile.bgFps, true, backdrop);
			add(backdrop);
			// en una region, las olas casan con las del resto de mundos (se pasa de uno a otro sin transicion)
			var regionArea:Array<Float> = OverworldRegions.area(curWorld);
			if (regionArea != null) backdrop.setPosition(regionArea[0], regionArea[1]);

			var size:Array<Float> = tiledMapSize(worldFile, backdrop.width, backdrop.height);
			bgWidth = size[0];
			bgHeight = size[1];
		}
		else
		{
			var bgTiles:Array<FlxSprite> = buildBackgroundSprites(worldFile);
			for (tile in bgTiles) add(tile);

			if (bgTiles.length > 0)
			{
				var last:FlxSprite = bgTiles[bgTiles.length - 1];
				bgWidth = last.x + last.width;
				bgHeight = last.y + last.height;
			}
		}
		// el rayo, entre el cielo y el terreno; lo demas de la tormenta, en create
		if (objects.map.MapStorm.over(curWorld))
		{
			storm = new objects.map.MapStorm(curWorld, () -> subState != null || mapEvent != null || busy || entering);
			add(storm.bolt);
		}

		spritesBack = new FlxTypedGroup<FlxSprite>();
		roadsGroup = new FlxTypedGroup<FlxSprite>();
		dotsGroup = new FlxTypedGroup<FlxSprite>();
		nodesGroup = new FlxTypedGroup<FlxSprite>();
		spritesFront = new FlxTypedGroup<FlxSprite>();

		marksGroup = new FlxTypedGroup<FlxSprite>();
		depthGroup = new FlxTypedGroup<FlxSprite>();
		sortedDecor = [];
		decorKeys = new Map<FlxSprite, Float>();
		overlayNodes = [];

		// el suelo (tiles del terreno) debajo de todo; luego, ordenado por altura cada fotograma (sortDepth), lo
		// que se tapa entre si: caminos, puntitos, nodos, los decorados "por altura" y BF. roadsGroup, dotsGroup y
		// nodesGroup no se anaden: solo los guardan (y depthGroup los dibuja y actualiza una vez)
		add(eventsUnder = new FlxGroup());
		neighbourGroup = new FlxTypedGroup<FlxSprite>();
		add(neighbourGroup); // los demas mundos de la region (buildNeighbours), debajo de todo lo de este
		add(spritesBack);
		add(eventsLow = new FlxGroup());
		add(depthGroup);
		add(marksGroup);

		// antes de dibujar nada: un nodo 'world' recien superado cambia los nodos y los caminos, y lo que se abre, los decorados
		revealList = collectRevealNodes();

		// lo que hay bajo cada pixel (suelo, acantilado, agua), antes de juntar los tiles en imagenes
		quakeRises = [];
		terrain = buildLand(curWorld, worldFile, spritesBack, spritesFront, sortedDecor, decorKeys, prepareRise);
		bakeStillSprites(spritesBack);
		bakeStillSprites(spritesFront);
		buildPaths(revealList);
		prepareQuake();
		buildNeighbours();

		// Los nodos se dibujan siempre, estén o no accesibles: lo que se revela al
		// desbloquear es el camino, igual que en Super Mario World.
		for (node in worldFile.nodes)
		{
			var completed:Bool = OverworldData.isCompleted(curWorld, node.id);
			var hasDoneAnim:Bool = node.animDone != null && node.animDone.length > 0;
			// una puerta que se acaba de abrir sale cerrada y hace su animacion 'unlock' (si su imagen la tiene)
			var opening:Bool = hasDoneAnim && doorsOpening.contains(node.id) && hasUnlockAnim(node.image);
			var onArrival:Bool = false;
			if (showsWhenOpen(node))
			{
				// un nodo con llave se ve abierto (animDone) cuando, ademas de tener la llave, ya se ve un camino
				// hasta el; si eso pasa ahora, hace 'unlock' cuando el camino que se revela llega a el. Las tiendas
				// sin llave (07/12/2026: las abre superar el nivel anterior), igual pero sin llave
				var before:Bool = keyedOpen(curWorld, worldFile, node, revealList);
				var now:Bool = keyedOpen(curWorld, worldFile, node, null);
				opening = hasDoneAnim && now && !before && hasUnlockAnim(node.image);
				onArrival = opening;
				completed = before || (now && !opening);
			}
			// la tienda de Iron Blue, desde que Gaster se fue, se queda cerrada
			var gone:Bool = backend.TaskKiller.left(node.shop);
			if (gone) opening = false;
			var anim:String = (completed && hasDoneAnim && !opening && !gone) ? node.animDone : node.anim;

			var spr:FlxSprite = buildSprite(node.image, anim, node.fps);
			placeNodeSprite(spr, node);
			// un nodo sin sprite no se ve (una salida fuera de la pantalla, un cruce de caminos): solo su camino
			if (node.image == null || node.image.length < 1) spr.visible = false;
			// la de Gaster en W0 aparece en su escena
			else if (node.id == objects.events.GasterArrives.NODE && objects.events.GasterArrives.pending(curWorld)) spr.visible = false;
			// en medio de un puente: no se ve hasta que el puente llega a el
			else if (onBridge(worldFile, node, terrain) && !keyedOpen(curWorld, worldFile, node, revealList))
			{
				spr.visible = false;
				if (keyedOpen(curWorld, worldFile, node, null)) bridgeNodes.push({sprite: spr, id: node.id});
			}
			nodesGroup.add(spr);
			nodeSprites.set(node.id, spr);
			if (OverworldData.isOverlayNodeImage(node.image)) overlayNodes.push(spr);
			if (opening) doorUnlocks.push({sprite: spr, node: node, onArrival: onArrival});
			// un nivel superado sin animDone se queda igual, como en SMW (el usuario no quiere
			// marcas encima): lo dicen los caminos abiertos y el HUD (SUPERADO)
		}
		buildPathRocks();
		// nada que revelar: se abren en cuanto se abre el iris (si no, la animacion pasaria sin verse)
		if (!revealing && doorUnlocks.length > 0)
			new FlxTimer().start(IRIS_OPEN_TIME + REVEAL_DELAY, function(_) playDoorUnlocks(true));

		// jugador
		player = new FlxSprite();
		loadPlayerGraphic();
		add(spritesFront);
		add(eventsHigh = new FlxGroup());

		// llegando por un warp: BF aparece encima de su pareja (ver starArrival / pipeArrival)
		var warpDoor:OverworldNodeFile = warpArrival();
		if (warpDoor != null)
		{
			curNodeId = warpDoor.id;
			warpEntrance = OverworldData.isStarWarp(warpDoor) ? 'star' : 'pipe';
		}

		// llegando por una transicion: BF aparece en la salida de vuelta (fuera de la pantalla)
		var arrival:Array<Dynamic> = arrivalPlan();
		if (arrival != null)
		{
			var door:OverworldNodeFile = arrival[0];
			curNodeId = door.id;
		}

		var start:OverworldNodeFile = getCurrentNode();
		if (start == null)
		{
			errorTxt = new FlxText(0, 0, FlxG.width, 'This world has no unlocked nodes', 20);
			errorTxt.setFormat(Paths.font('vcr.ttf'), 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			errorTxt.screenCenter();
			errorTxt.cameras = [camHUD];
			add(errorTxt);
		}
		else
		{
			curNodeId = start.id;
			playerX = start.x;
			playerY = start.y;
		}

		updatePlayerPosition();
		idleAnim();
		placeEvents();
		sortDepth();
		// sale con su animacion al abrirse la pantalla (si no, se le veria de pie antes de tiempo)
		if (warpEntrance != null && start != null && start.id == warpDoor.id) player.visible = false;
		else warpEntrance = null;
		// llegando por el P-Balloon: baja como por una estrella
		if (balloonArrival && start != null && warpEntrance == null)
		{
			warpEntrance = 'star';
			player.visible = false;
		}
		balloonArrival = false;

		// ...y entra andando hasta el primer nodo en cuanto termina la transicion de pantalla
		if (arrival != null && start != null && start.id == curNodeId)
		{
			walkQueue = arrival[2];
			walkTarget = arrival[1];
			var arrivalTarget:OverworldNodeFile = arrival[1];
			var arrivalPath:OverworldPathFile = pathBetween(curNodeId, arrivalTarget == null ? null : arrivalTarget.id);
			walkPath = arrivalPath;
			walkMove = arrivalPath != null ? arrivalPath.move : 'walk';
			walkRoad = arrivalPath != null && arrivalPath.road;
			walking = true;
			// entra ya andando, nunca de frente: no se le ve girar hasta salir del agujero (punto 9, 21/12/2026)
			if (walkQueue.length > 0) updateFacing(walkQueue[0][0] - playerX, walkQueue[0][1] - playerY);
		}

		camFollow = new FlxObject(playerX, playerY, 1, 1);
		add(camFollow);

		mapWidth = bgWidth;
		mapHeight = bgHeight;
		mapArea = viewArea(worldFile, curWorld);
	}

	/** Los terrenos ya pintados, por mundo: ver paintedTerrain. */
	static var paintedTerrains:Map<String, {file:OverworldFile, terrain:OverworldTerrain}> = [];

	/**
	 * El terreno de un mundo (todos sus tiles sueltos) en una sola imagen, que se guarda de una pantalla a otra: cada
	 * cruce entre mundos vecinos vuelve a montar la region entera, y crear miles de tiles cada vez se notaba como un
	 * tiron. null si no se puede juntar sin cambiar lo que tapa a que (un tile con otra profundidad, transparente o de
	 * otro tamano, o algo del suelo entre medias): entonces se monta tile a tile.
	 */
	static function paintedTerrain(world:String, file:OverworldFile):OverworldTerrain
	{
		var cached = paintedTerrains.get(world);
		if (cached != null)
		{
			if (cached.file == file) return cached.terrain;
			paintedTerrains.remove(world); // el mundo se ha vuelto a leer (guardado en el editor...)
			cached.terrain.destroy();
		}

		var tiles:Array<OverworldSpriteFile> = [];
		var interrupted:Bool = false;
		for (data in file.sprites)
		{
			if (data.front) continue;
			var ground:Bool = OverworldData.depthOf(data) == 'ground';
			if (!OverworldData.isLooseTile(data))
			{
				if (ground && tiles.length > 0) interrupted = true;
				continue;
			}
			if (!ground || interrupted || data.alpha != 1 || data.scale != 1) return null;
			tiles.push(data);
		}
		if (tiles.length < BAKE_MIN) return null;

		var sprites:Array<FlxSprite> = [];
		for (data in tiles)
		{
			var spr:FlxSprite = buildSprite(data.image, data.anim, data.fps);
			spr.setPosition(data.x, data.y);
			spr.flipX = data.flipX;
			spr.flipY = data.flipY;
			sprites.push(spr);
		}
		var painted:OverworldTerrain = new OverworldTerrain(sprites, file.terrain);
		for (spr in sprites) spr.destroy();
		if (painted.empty) return null;
		painted.shared = true;
		paintedTerrains.set(world, {file: file, terrain: painted});
		return painted;
	}

	/** Monta el terreno y los decorados de un mundo en esos grupos (ver buildDecor) y devuelve que hay bajo cada pixel. */
	static function buildLand(world:String, file:OverworldFile, ground:FlxTypedGroup<FlxSprite>, front:FlxTypedGroup<FlxSprite>,
			sorted:Array<FlxSprite>, keys:Map<FlxSprite, Float>, ?onHidden:(FlxSprite, OverworldNodeFile) -> Void):OverworldTerrain
	{
		var painted:OverworldTerrain = paintedTerrain(world, file);
		var tiles:Array<FlxSprite> = buildDecor(world, file, ground, front, sorted, keys, painted, onHidden);
		var land:OverworldTerrain = painted != null ? painted : new OverworldTerrain(tiles, file.terrain);
		if (land.rising == null) land.rising = risingLand(file);
		return land;
	}

	/** El suelo que sale del mar en un mundo (OverworldTerrain.rising), o null si no hay. */
	static function risingLand(file:OverworldFile):OverworldTerrain
	{
		var sprites:Array<FlxSprite> = [];
		for (data in file.sprites)
		{
			if (data.opensWith == null || data.opensWith.length < 1 || data.depth != 'ground') continue;
			var spr:FlxSprite = buildSprite(data.image, data.anim, data.fps);
			spr.setPosition(data.x, data.y);
			sprites.push(spr);
		}
		if (sprites.length < 1) return null;
		var land:OverworldTerrain = new OverworldTerrain(sprites, file.terrain);
		for (spr in sprites) spr.destroy();
		return land;
	}

	/**
	 * Un decorado que se quita al abrirse un nodo (`closesWith`). Si ese nodo es del mundo donde esta BF y el decorado, de uno
	 * vecino, se queda: lo que sale del mar aqui se dibuja por encima (el islote de W3X, delante de la costa de W1).
	 */
	static function decorGone(world:String, data:OverworldSpriteFile):Bool
	{
		if (data.closesWith == null || data.closesWith.length < 1) return false;
		if (objects.events.GasterArrives.blocked(world, data)) return false; // las rocas de W0, hasta que se le ve llegar
		var closer = OverworldData.closerOf(world, data);
		if (closer == null || (world != curWorld && closer.world == curWorld)) return false;
		return OverworldData.isUnlocked(closer.world, OverworldData.loadCached(closer.world), closer.node);
	}

	/**
	 * Crea los decorados de un mundo y los reparte: el suelo en `ground`, lo de delante en `front` y lo demas (que se
	 * ordena por altura) en `sorted`, con su base en `keys` (la de toda su pieza, si son de una). Devuelve los tiles
	 * del terreno (para OverworldTerrain). Con `painted` (paintedTerrain), los tiles van ya juntos en su imagen.
	 * Los que salen al abrirse un nodo (`opensWith`) no se crean si esta cerrado; si esta abierto, se avisa a `onHidden`.
	 */
	static function buildDecor(world:String, file:OverworldFile, ground:FlxTypedGroup<FlxSprite>, front:FlxTypedGroup<FlxSprite>, sorted:Array<FlxSprite>,
			keys:Map<FlxSprite, Float>, ?painted:OverworldTerrain, ?onHidden:(FlxSprite, OverworldNodeFile) -> Void):Array<FlxSprite>
	{
		var terrainSprites:Array<FlxSprite> = [];
		var paintedPlaced:Bool = false;
		var pieceOf:Map<FlxSprite, String> = new Map<FlxSprite, String>();
		for (data in file.sprites)
		{
			if (painted != null && !data.front && OverworldData.isLooseTile(data))
			{
				if (!paintedPlaced) ground.add(painted.toSprite());
				paintedPlaced = true;
				continue;
			}
			var opener:OverworldNodeFile = null;
			if (data.opensWith != null && data.opensWith.length > 0)
			{
				opener = OverworldData.findNode(file, data.opensWith);
				if (opener == null || !OverworldData.isUnlocked(world, file, opener)) continue;
			}
			if (decorGone(world, data)) continue;
			var spr:FlxSprite = buildSprite(data.image, data.anim, data.fps);
			if (objects.events.GasterArrives.blocked(world, data)) objects.events.GasterArrives.rocks.push(spr);
			spr.setPosition(data.x, data.y);
			spr.flipX = data.flipX;
			spr.flipY = data.flipY;
			spr.alpha = data.alpha;
			if (data.scale != 1)
			{
				spr.scale.set(data.scale, data.scale);
				spr.updateHitbox();
				spr.setPosition(data.x, data.y);
			}
			if (opener != null && onHidden != null) onHidden(spr, opener);

			switch (OverworldData.depthOf(data))
			{
				case 'front': front.add(spr);
				case 'ground': ground.add(spr);
				default:
					sorted.push(spr);
					keys.set(spr, spr.y + spr.height);
					if (data.piece != null && data.piece.length > 0) pieceOf.set(spr, data.piece);
			}
			if (!data.front && OverworldData.isLooseTile(data)) terrainSprites.push(spr);
		}
		// una pieza (una montana hecha de tiles...) se ordena entera, por la base de su trozo mas bajo
		var pieceBottom:Map<String, Float> = new Map<String, Float>();
		for (spr => piece in pieceOf)
			pieceBottom.set(piece, Math.max(pieceBottom.exists(piece) ? pieceBottom.get(piece) : -1e9, keys.get(spr)));
		for (spr => piece in pieceOf) keys.set(spr, pieceBottom.get(piece));
		return terrainSprites;
	}

	/** Las tiendas y los nodos con llave que no son niveles se ven con `animDone` al abrirse; los demas, al superarlos. */
	static function showsWhenOpen(node:OverworldNodeFile):Bool
		return node.type == 'shop' || (OverworldData.isKeyed(node) && node.type != 'level');

	// ------------------------------------------------------------- los demas mundos de la region
	/** Los otros mundos del mapa principal (OverworldRegions), dibujados en su sitio alrededor de este. */
	var neighbourGroup:FlxTypedGroup<FlxSprite>;

	/**
	 * Dibuja los demas mundos de la region como estan ahora (caminos abiertos, niveles superados), quietos: BF solo anda
	 * por el suyo, pero con la camara se ven todos. Van debajo de todo lo de este mundo.
	 */
	function buildNeighbours()
	{
		for (entry in OverworldRegions.neighbours(curWorld)) buildNeighbour(entry.world, entry.x, entry.y);
	}

	function buildNeighbour(world:String, dx:Float, dy:Float)
	{
		var file:OverworldFile = OverworldData.loadCached(world);
		if (file == null) return;

		var ground:FlxTypedGroup<FlxSprite> = new FlxTypedGroup<FlxSprite>();
		var front:FlxTypedGroup<FlxSprite> = new FlxTypedGroup<FlxSprite>();
		var items:Array<FlxSprite> = [];
		var keys:Map<FlxSprite, Float> = new Map<FlxSprite, Float>();
		var land:OverworldTerrain = buildLand(world, file, ground, front, items, keys);
		bakeStillSprites(ground);
		bakeStillSprites(front);

		// los caminos abiertos. El que sale hacia otro mundo de la region solo se ve si de alli tambien se puede salir; y
		// si el que viene hasta aqui se acaba de abrir, se revela detras del de este lado, como si fuera uno solo
		var joining:Array<Array<FlxSprite>> = [];
		var joiningPaths:Array<OverworldPathFile> = [];
		for (pth in file.paths)
		{
			if (!pth.road || !pathOpen(world, file, pth)) continue;
			var nodeA:OverworldNodeFile = OverworldData.findNode(file, pth.a);
			var nodeB:OverworldNodeFile = OverworldData.findNode(file, pth.b);
			var exit:OverworldNodeFile = nodeA.type == 'exit' ? nodeA : (nodeB.type == 'exit' ? nodeB : null);
			var joins:Bool = false;
			if (exit != null && OverworldRegions.same(world, exit.world))
			{
				if (!exitBackOpen(world, exit)) continue;
				joins = revealing && exit.world == curWorld && !exitBackOpen(world, exit, revealList);
			}

			var ends:Array<Bool> = [nodeOnBridgeH(file, nodeA, land), nodeOnBridgeH(file, nodeB, land)];
			var pieces:Array<FlxSprite> = buildRoadPieces(pth, nodeA, nodeB, null, land, ends, null, file.roads);
			if (joins)
			{
				if (exit == nodeB) pieces.reverse();
				for (piece in pieces)
				{
					piece.visible = false;
					ground.add(piece);
				}
				joining.push(pieces);
				joiningPaths.push(pth);
				continue;
			}
			for (piece in pieces)
			{
				items.push(piece);
				keys.set(piece, roadKey(piece));
			}
		}
		var rocks:Array<PathRock> = findPathRocks(world, file, land, null);
		// lo que tapaba el camino de alli que se abre ahora sigue en pie hasta que el revelado llega a el (los arboles de W7)
		var falling:Array<PathRock> = [];
		if (joiningPaths.length > 0)
			for (rock in findPathRocks(world, file, land, null, joiningPaths))
				if (!Lambda.exists(rocks, other -> other.x == rock.x && other.y == rock.y)) falling.push(rock);
		var hidden:Array<OverworldNodeFile> = [for (node in file.nodes) if (onBridge(file, node, land) && !keyedOpen(world, file, node, null)) node];
		if (!land.shared) land.destroy();
		if (joining.length > 0)
		{
			revealWaves.push(joining);
			waveTargets.push([]);
		}

		for (node in file.nodes)
		{
			if (node.image == null || node.image.length < 1 || hidden.contains(node)) continue;
			var done:Bool = node.animDone != null && node.animDone.length > 0
				&& (showsWhenOpen(node) ? keyedOpen(world, file, node, null) : OverworldData.isCompleted(world, node.id));
			var spr:FlxSprite = buildSprite(node.image, done ? node.animDone : node.anim, node.fps);
			placeNodeSprite(spr, node);
			items.push(spr);
			keys.set(spr, OverworldData.isOverlayNodeImage(node.image) ? OVERLAY_KEY : spr.y + spr.height + NODE_BIAS);
			for (rock in rocks) if (rock.node == node) rock.nodeKey = keys.get(spr);
		}
		for (rock in rocks)
		{
			var spr:FlxSprite = rockSprite(file, rock);
			items.push(spr);
			keys.set(spr, rockKey(rock, spr));
		}
		haxe.ds.ArraySort.sort(items, function(a:FlxSprite, b:FlxSprite):Int
		{
			var ka:Float = keys.get(a);
			var kb:Float = keys.get(b);
			return ka < kb ? -1 : (ka > kb ? 1 : 0);
		});
		var sorted:FlxTypedGroup<FlxSprite> = new FlxTypedGroup<FlxSprite>();
		for (spr in items) sorted.add(spr);
		bakeStillSprites(sorted);

		for (group in [ground, sorted, front])
			for (spr in group.members)
			{
				if (spr == null) continue;
				spr.x += dx;
				spr.y += dy;
				neighbourGroup.add(spr);
			}
		for (rock in falling)
		{
			rock.sprite = rockSprite(file, rock);
			rock.sprite.x += dx;
			rock.sprite.y += dy;
			rock.x += dx;
			rock.y += dy;
			rock.joining = true;
			neighbourGroup.add(rock.sprite);
			neighbourRocks.push(rock);
		}
	}

	/**
	 * Si los dos mundos estan unidos por `exit` (de `world`): la salida del otro que vuelve aqui esta abierta y alli hay un
	 * camino abierto hasta ella (a W8 se nada desde una isla de W1X a la que solo se llega por la estrella de W12).
	 */
	static function exitBackOpen(world:String, exit:OverworldNodeFile, ?ignore:Array<String>):Bool
	{
		var back:OverworldNodeFile = OverworldData.partnerOf(world, exit);
		if (back == null) return false;
		var file:OverworldFile = OverworldData.loadCached(exit.world);
		return Lambda.exists(file.paths, pth -> (pth.a == back.id || pth.b == back.id) && pathOpen(exit.world, file, pth, ignore));
	}

	/** Tramos de menos decorados quietos que esto se quedan como sprites sueltos. */
	static inline final BAKE_MIN:Int = 8;

	/**
	 * Junta en una sola imagen cada tramo seguido de decorados quietos (un fotograma, sin escala,
	 * giro ni transparencia: los tiles pintados). Un mapa pintado entero son miles de sprites de 8x8
	 * y actualizarlos y dibujarlos uno a uno bajaba los FPS. Los animados se quedan como sprites
	 * entre los tramos, asi que el orden de dibujo no cambia. Solo en el juego: el editor necesita
	 * los sprites sueltos para editarlos.
	 */
	/** Cuanto se suben las tuberias, castillos y estrellas: BF tapa la mitad de arriba de su dibujo, y asi el
	 * medio de lo que se ve queda en sus pies (en el centro del nodo). */
	public static inline final STAND_ON_RAISE:Float = 3;

	/**
	 * Imagenes compuestas en las que el nodo (los pies de BF) no va en el centro del dibujo: el punto del fotograma
	 * que se pone en el nodo (17/11/2026, tools/build_node_sprites.py). La torre de castillo de SMW lleva el sitio
	 * de su cartel a los dos lados (52x32, torre en x 18..34, se ve de y 8 a 32): BF en el medio de la torre y
	 * STAND_ON_RAISE mas arriba, como las demas. El castillo de Bowser (72x64): BF al pie de la escalera.
	 */
	public static final NODE_ANCHORS:Map<String, Array<Float>> = [
		'overworld/nodes/smw_castle' => [26, 20 + STAND_ON_RAISE],
		'overworld/nodes/smw_bowser_castle' => [32, 56],
		'overworld/nodes/smw_bowser_castle_dark' => [32, 56],
		'overworld/nodes/smw_sunk_castle' => [22, 15], // el de W2X, hundido: centrado, BF en la linea del agua (23/12/2026)
	];

	/**
	 * Pone el sprite de un nodo en su sitio: centrado en el nodo. Las tuberias, castillos y estrellas (BF se
	 * pone encima, como en SMW) van con su cuerpo, sin la sombra negra de la derecha, centrado bajo BF y
	 * STAND_ON_RAISE px mas arriba (15/11/2026, a peticion del usuario). Las estructuras (tuberias, castillos,
	 * casas y palacios) van mas arriba: lo de abajo del todo de su dibujo, justo bajo los pies de BF (07/12/2026,
	 * el usuario: BF de pie delante de ellas, como en SMW). Lo usan el juego y el editor.
	 */
	public static function placeNodeSprite(spr:FlxSprite, node:OverworldNodeFile)
	{
		var structure:Bool = isStructureImage(node.image) && spr.frameHeight > 0;
		// los pies de BF ocupan la fila del nodo: el borde de abajo de la estructura, en la de debajo
		var structureY:Float = structure ? node.y + 1 - bodyBottom(spr) * (spr.height / spr.frameHeight) : 0;
		var anchor:Array<Float> = node.image != null ? NODE_ANCHORS.get(node.image) : null;
		if (anchor != null && spr.frameWidth > 0)
		{
			var sx:Float = spr.width / spr.frameWidth;
			var sy:Float = spr.height / spr.frameHeight;
			spr.setPosition(node.x - anchor[0] * sx, structure ? structureY : node.y - anchor[1] * sy);
			return;
		}
		var x:Float = node.x - spr.width * 0.5;
		var y:Float = node.y - spr.height * 0.5;
		if (isStandOnImage(node.image))
		{
			x += bodyShiftX(spr);
			y -= STAND_ON_RAISE;
		}
		spr.setPosition(x, structure ? structureY : y);
	}

	/** Las estructuras sobre las que BF se pone delante, con su base a sus pies: tuberias, castillos (menos el de
	 * Bowser, con su escalera), casas y palacios del "!". Las estrellas, puertas y los puntos de nivel no. */
	public static function isStructureImage(image:String):Bool
	{
		if (image == null) return false;
		var lower:String = image.toLowerCase();
		if (lower.indexOf('bowser') > -1 || lower.indexOf('sunk') > -1) return false;
		for (word in ['pipe', 'castle', 'house', 'switch'])
			if (lower.indexOf(word) > -1) return true;
		return false;
	}

	static var bodyBottomCache:Map<String, Int> = new Map<String, Int>();

	/** La fila mas baja con algo opaco del fotograma que lleva el sprite (contorno y sombra incluidos). */
	static function bodyBottom(spr:FlxSprite):Int
	{
		if (spr.frame == null || spr.frame.parent == null) return spr.frameHeight - 1;
		var key:String = spr.frame.parent.key + ':' + spr.frame.name;
		if (bodyBottomCache.exists(key)) return bodyBottomCache.get(key);
		if (spr.frame.parent.bitmap == null || spr.frame.parent.bitmap.image == null) return spr.frameHeight - 1; // solo en la grafica

		var pixels:openfl.display.BitmapData = spr.updateFramePixels();
		var bottom:Int = pixels.height - 1;
		var found:Bool = false;
		while (bottom >= 0 && !found)
		{
			for (px in 0...pixels.width)
				if (((pixels.getPixel32(px, bottom) >>> 24) & 0xFF) >= 128)
				{
					found = true;
					break;
				}
			if (!found) bottom--;
		}
		if (bottom < 0) bottom = spr.frameHeight - 1;
		bodyBottomCache.set(key, bottom);
		return bottom;
	}

	/** Las imagenes de nodo sobre las que BF se pone de pie: tuberias, castillos, casas, interruptores, estrellas y
	 * puertas (las de overworld/ y las de SMW de overworld/nodes/). */
	public static function isStandOnImage(image:String):Bool
	{
		if (image == null) return false;
		var lower:String = image.toLowerCase();
		for (word in ['pipe', 'castle', 'house', 'switch', 'star', 'door'])
			if (lower.indexOf(word) > -1) return true;
		return false;
	}

	static var bodyShiftCache:Map<String, Float> = new Map<String, Float>();

	/**
	 * Cuanto hay que mover en horizontal el sprite para que el objeto en si (lo opaco que no es casi negro: sin
	 * la sombra de la derecha) quede centrado en el nodo, bajo BF. Se calcula una vez por fotograma.
	 */
	static function bodyShiftX(spr:FlxSprite):Float
	{
		if (spr.frame == null || spr.frame.parent == null) return 0;
		var key:String = spr.frame.parent.key + ':' + spr.frame.name;
		if (bodyShiftCache.exists(key)) return bodyShiftCache.get(key);
		if (spr.frame.parent.bitmap == null || spr.frame.parent.bitmap.image == null) return 0; // solo en la grafica

		var pixels:openfl.display.BitmapData = spr.updateFramePixels();
		var minX:Int = pixels.width;
		var maxX:Int = -1;
		for (py in 0...pixels.height)
			for (px in 0...pixels.width)
			{
				var argb:Int = pixels.getPixel32(px, py);
				var bright:Int = Std.int(Math.max(Math.max((argb >> 16) & 0xFF, (argb >> 8) & 0xFF), argb & 0xFF));
				if (((argb >>> 24) & 0xFF) >= 128 && bright >= 60)
				{
					if (px < minX) minX = px;
					if (px > maxX) maxX = px;
				}
			}
		var shift:Float = maxX < 0 ? 0 : Math.round(spr.frameWidth * 0.5 - (minX + maxX + 1) * 0.5);
		bodyShiftCache.set(key, shift);
		return shift;
	}

	override function destroy()
	{
		if (mapEvent != null) mapEvent.abort();
		if (terrain != null && !terrain.shared) terrain.destroy();
		terrain = null;
		super.destroy();
	}

	static function bakeStillSprites(group:FlxTypedGroup<FlxSprite>)
	{
		var result:Array<FlxSprite> = [];
		var run:Array<FlxSprite> = [];

		function flush()
		{
			if (run.length >= BAKE_MIN)
			{
				result.push(bakeRun(run));
				for (spr in run) spr.destroy();
			}
			else
				for (spr in run) result.push(spr);
			run = [];
		}

		for (spr in group.members)
		{
			if (spr == null) continue;
			if (isStill(spr)) run.push(spr);
			else
			{
				flush();
				result.push(spr);
			}
		}
		flush();

		group.clear();
		for (spr in result) group.add(spr);
	}

	static function isStill(spr:FlxSprite):Bool
	{
		if (spr.frame == null || spr.frame.angle != FlxFrameAngle.ANGLE_0) return false;
		if (spr.alpha != 1 || spr.scale.x != 1 || spr.scale.y != 1 || spr.angle != 0) return false;
		return spr.animation.curAnim == null || spr.animation.curAnim.numFrames < 2;
	}

	static function bakeRun(run:Array<FlxSprite>):FlxSprite
	{
		var minX:Float = Math.POSITIVE_INFINITY;
		var minY:Float = Math.POSITIVE_INFINITY;
		var maxX:Float = Math.NEGATIVE_INFINITY;
		var maxY:Float = Math.NEGATIVE_INFINITY;
		for (spr in run)
		{
			minX = Math.min(minX, Math.floor(spr.x));
			minY = Math.min(minY, Math.floor(spr.y));
			maxX = Math.max(maxX, spr.x + spr.frameWidth);
			maxY = Math.max(maxY, spr.y + spr.frameHeight);
		}

		var bitmap:openfl.display.BitmapData = new openfl.display.BitmapData(Math.ceil(maxX - minX), Math.ceil(maxY - minY), true, 0);
		var point:openfl.geom.Point = new openfl.geom.Point();
		for (spr in run)
		{
			point.setTo(Math.floor(spr.x) - minX, Math.floor(spr.y) - minY);
			if (spr.flipX || spr.flipY) spr.frame.paintRotatedAndFlipped(bitmap, point, FlxFrameAngle.ANGLE_0, spr.flipX, spr.flipY, true);
			else spr.frame.paint(bitmap, point, true);
		}

		// sin cache: es de este mapa y se libera con el sprite al salir
		var baked:FlxSprite = new FlxSprite(minX, minY);
		baked.loadGraphic(flixel.graphics.FlxGraphic.fromBitmapData(bitmap, false, null, false));
		baked.antialiasing = false;
		return baked;
	}

	/**
	 * Limita el scroll al mapa. Si el mapa cabe entero en pantalla por un eje, ese eje se centra
	 * (con los limites "normales" flixel lo empujaria a una esquina).
	 */
	function applyCameraBounds()
	{
		if (mapArea[2] <= 0 || mapArea[3] <= 0) return;
		camGame.setScrollBoundsRect(mapArea[0], mapArea[1], mapArea[2], mapArea[3]);
	}

	/**
	 * Zona del mundo que la camara puede llegar a enseñar: [x, y, ancho, alto]. Lo que quede fuera no se ve nunca
	 * (ahi van las salidas "fuera de pantalla"). Es toda la region (en el mapa principal se ven los demas mundos), lo
	 * que diga el campo `camera` del mundo (una pantalla fija) o el mapa entero. Lo usan el juego y el editor.
	 */
	public static function viewArea(file:OverworldFile, world:String):Array<Float>
	{
		var region:Array<Float> = OverworldRegions.area(world);
		if (region != null) return fitView(region[0], region[1], region[2], region[3], file.zoom);
		if (file.camera != null && file.camera.length > 3) return fitView(file.camera[0], file.camera[1], file.camera[2], file.camera[3], file.zoom);
		var size:Array<Float> = mapSize(file);
		return fitView(0, 0, size[0], size[1], file.zoom);
	}

	/** Una zona menor que lo que se ve por la ventana del marco se centra y sobresale por los dos lados. */
	static function fitView(x:Float, y:Float, width:Float, height:Float, zoom:Float):Array<Float>
	{
		var viewWidth:Float = VIEW_W / zoom;
		var viewHeight:Float = VIEW_H / zoom;
		if (width < viewWidth)
		{
			x += (width - viewWidth) * 0.5;
			width = viewWidth;
		}
		if (height < viewHeight)
		{
			y += (height - viewHeight) * 0.5;
			height = viewHeight;
		}
		return [x, y, width, height];
	}

	/**
	 * Tamaño del mapa calculado como lo hace el juego, pero sin crear sprites (para el editor):
	 * el fondo, o con fondo en mosaico, lo que ocupan nodos y decorados en tiles enteros.
	 */
	public static function mapSize(file:OverworldFile):Array<Float>
	{
		if (file.bg == null || file.bg.length < 1 || !OverworldData.imageExists(file.bg)) return [FlxG.width, FlxG.height];

		var info:OverworldImageInfo = OverworldData.imageInfo(file.bg);
		if (file.bgTile) return tiledMapSize(file, info.frameWidth, info.frameHeight);
		return [info.frameWidth, info.frameHeight];
	}

	/**
	 * Dibuja los caminos abiertos. Si se acaba de completar un nivel por primera vez, los caminos
	 * que ha abierto se crean ocultos y prepareReveal() los hace aparecer puntito a puntito.
	 */
	function buildPaths(revealNodes:Array<String>)
	{
		var newPaths:Array<OverworldPathFile> = [];
		for (pth in worldFile.paths)
		{
			if (!isPathOpen(pth) || objects.events.GasterArrives.hides(curWorld, pth)) continue;

			if (revealNodes.length > 0 && !isPathOpen(pth, revealNodes)) newPaths.push(pth);
			else buildPathDots(pth);
		}

		if (newPaths.length > 0)
		{
			prepareReveal(newPaths, revealNodes);
			autoWalkPath = pickAutoWalk(newPaths);
		}
	}

	/**
	 * Al superar un nivel, BF va solo por el camino que se acaba de abrir desde el (como en Mario's
	 * Madness). Si se abren varios, el de su salida normal antes que el de la secreta.
	 */
	function pickAutoWalk(newPaths:Array<OverworldPathFile>):OverworldPathFile
	{
		var here:OverworldNodeFile = OverworldData.findNode(worldFile, curNodeId);
		if (here == null) return null;

		var best:OverworldPathFile = null;
		var bestRank:Int = 99;
		for (pth in newPaths)
		{
			if (pth.a != here.id && pth.b != here.id) continue;
			var other:String = pth.a == here.id ? pth.b : pth.a;
			var otherNode:OverworldNodeFile = OverworldData.findNode(worldFile, other);
			if (otherNode == null || otherNode.type == 'exit') continue; // una salida se coge a mano
			var rank:Int = here.unlocks.contains(other) ? 0 : (here.secretUnlocks.contains(other) ? 1 : 2);
			if (rank < bestRank)
			{
				bestRank = rank;
				best = pth;
			}
		}
		return best;
	}

	/** El paseo automatico tras superar un nivel (la prueba jugable lo apaga salvo en su paso propio). */
	public static var autoWalk:Bool = true;

	/** El paseo que espera a que se cierre el premio del nodo (objeto o nota) para salir. */
	var walkAfterPrize:OverworldPathFile = null;

	/**
	 * Lanza el paseo automatico pendiente (al acabar de revelarse los caminos nuevos). Si el nivel que se acaba de superar
	 * tiene un premio esperando (todas sus estrellas de una vez), primero el premio y luego el paseo (21/12/2026: BF se iba
	 * andando y el objeto o la nota no salian hasta volver a pisar el nivel).
	 */
	function startAutoWalk()
	{
		var pth:OverworldPathFile = autoWalkPath;
		autoWalkPath = null;
		if (pth == null || busy || !autoWalk) return;
		if (checkNodeItem())
		{
			walkAfterPrize = pth;
			return;
		}
		walkAlong(pth, OverworldData.findNode(worldFile, curNodeId));
	}

	/**
	 * Lo que se acaba de superar y cuyos caminos hay que animar: el nivel de la ultima cancion
	 * y los nodos 'world' cuyo mundo ha quedado superado (lo normal: BF acaba de volver de el).
	 */
	function collectRevealNodes():Array<String>
	{
		doorsOpening = syncDoorNodes();
		var keyed:Array<String> = syncKeyNodes();
		// "id#key": isUnlocked lo ignora para saber como estaba antes de tener la llave (y "id#stars", antes del star power)
		var result:Array<String> = syncWorldNodes().concat(doorsOpening).concat([for (id in keyed) id + OverworldData.KEYED])
			.concat([for (id in syncStarNodes()) id + OverworldData.STARS_OPEN]);
		if (pendingReveal != null && pendingReveal[0] == curWorld && !result.contains(pendingReveal[1]))
			result.push(pendingReveal[1]);
		pendingReveal = null;
		return result;
	}

	/** Posicion de un mundo en la pila de submundos, o -1 si no esta. */
	static function stackIndexOf(world:String):Int
	{
		for (i in 0...worldStack.length)
			if (worldStack[i][0] == world) return i;
		return -1;
	}

	/** Los mundos por encima del actual en la pila: un nodo que lleve a ellos es una salida. */
	function parentWorlds():Array<String>
		return [for (entry in worldStack) entry[0]];

	/**
	 * Abre las puertas cuya llave ya se tiene (se ha ganado en una cancion): las marca como completadas y
	 * devuelve sus ids, asi lo que abren se revela como al superar un nivel y la puerta sale abierta.
	 */
	function syncDoorNodes():Array<String>
	{
		var newly:Array<String> = [];
		for (node in worldFile.nodes)
		{
			if (node.type != 'door' || !OverworldData.hasKey(node.key) || OverworldData.isCompleted(curWorld, node.id)) continue;
			OverworldData.setCompleted(curWorld, node.id);
			newly.push(node.id);
		}
		return newly;
	}

	/**
	 * Abre los nodos que piden star power (`needStars`, 20/12/2026) en cuanto se tiene y lo demas ya los abriria: los apunta como
	 * "id#stars" (asi no se cierran aunque luego baje, al reiniciar un mundo) y devuelve sus ids, para revelar sus caminos.
	 */
	function syncStarNodes():Array<String>
	{
		var newly:Array<String> = [];
		var power:Int = -1;
		for (node in worldFile.nodes)
		{
			if (node.needStars == null || node.needStars <= 0 || OverworldData.isCompleted(curWorld, node.id + OverworldData.STARS_OPEN)) continue;
			if (power < 0) power = OverworldData.starPower();
			if (power < node.needStars || !OverworldData.openedNormally(curWorld, worldFile, node)) continue;
			OverworldData.setCompleted(curWorld, node.id + OverworldData.STARS_OPEN);
			newly.push(node.id);
		}
		return newly;
	}

	/**
	 * Abre los nodos con llave (que no son puertas, p. ej. la tienda de Gaster del mundo 1) cuya llave ya se tiene:
	 * los apunta como "id#key" y devuelve sus ids, asi sus caminos se revelan y su sprite hace 'unlock'.
	 */
	function syncKeyNodes():Array<String>
	{
		var newly:Array<String> = [];
		for (node in worldFile.nodes)
		{
			if (!OverworldData.isKeyed(node) || !OverworldData.hasKey(node.key)) continue;
			if (OverworldData.isCompleted(curWorld, node.id + OverworldData.KEYED)) continue;
			OverworldData.setCompleted(curWorld, node.id + OverworldData.KEYED);
			newly.push(node.id);
		}
		return newly;
	}

	/**
	 * Las puertas abiertas al volver al mapa y los nodos con llave que se acaban de ver abiertos, con sus sprites:
	 * hacen su animacion 'unlock' al revelarse (las puertas con el primer "boom"; los nodos con llave, `onArrival`,
	 * cuando el camino que se revela llega a ellos).
	 */
	var doorsOpening:Array<String> = [];
	var doorUnlocks:Array<{sprite:FlxSprite, node:OverworldNodeFile, onArrival:Bool}> = [];

	/** Lo que se ha superado o abierto al volver al mapa (collectRevealNodes): "como estaba antes" para isUnlocked. */
	var revealList:Array<String> = [];

	/** Los nodos de en medio de un puente que se ven cuando el puente que se esta revelando llegue a ellos. */
	var bridgeNodes:Array<{sprite:FlxSprite, id:String}> = [];

	/**
	 * Un nivel en medio de un puente (13/12/2026, el usuario, por el rojo de W12): no hay suelo debajo ni se llega nadando, asi
	 * que sin su camino se veria flotando en el aire o en el agua. Igual uno que esta en algo que sale del mar con el
	 * (`opensWith`): el del islote de W3X.
	 */
	static function onBridge(file:OverworldFile, node:OverworldNodeFile, land:OverworldTerrain):Bool
	{
		if (land == null || land.empty || node.image == null || node.image.length < 1) return false;
		if (isStandOnImage(node.image) || OverworldData.isOverlayNodeImage(node.image)) return false;
		if (Lambda.exists(file.sprites, data -> data.opensWith == node.id)) return true;
		if (land.kindAt(node.x, node.y) != OverworldTerrain.NONE) return false;
		var roads:Bool = false;
		for (pth in file.paths)
		{
			if (pth.a != node.id && pth.b != node.id) continue;
			if (pth.move == 'swim') return false;
			if (pth.road) roads = true;
		}
		return roads;
	}

	/** El puente ha llegado: salen los niveles que hay en medio de el (`ids` = null: todos los que falten). */
	function showBridgeNodes(ids:Array<String>)
	{
		for (entry in bridgeNodes.copy())
		{
			if (ids != null && !ids.contains(entry.id)) continue;
			bridgeNodes.remove(entry);
			entry.sprite.visible = true;
			puff(entry.sprite.x + entry.sprite.width * 0.5, entry.sprite.y + entry.sprite.height * 0.5);
		}
	}

	/** Un nodo con llave se ve abierto si se tiene su llave (ya apuntada) y se ve algun camino hasta el. */
	static function keyedOpen(world:String, file:OverworldFile, node:OverworldNodeFile, ignore:Array<String>):Bool
	{
		if (!OverworldData.isUnlocked(world, file, node, ignore)) return false;
		for (pth in file.paths)
			if ((pth.a == node.id || pth.b == node.id) && pathOpen(world, file, pth, ignore)) return true;
		return false;
	}

	/** Si la imagen tiene la animacion de abrirse ("unlock0000"...; p. ej. overworld/gb_void). */
	static function hasUnlockAnim(image:String):Bool
		return image != null && image.length > 0 && OverworldData.hasAtlas(image) && atlasFrames(image).getByName('unlock0000') != null;

	/**
	 * Las puertas recien abiertas pasan de cerradas a abiertas con su animacion 'unlock' (una vez). `all`: tambien
	 * los nodos con llave que esperan a su camino (al saltarse el revelado o si no hay nada que revelar).
	 */
	function playDoorUnlocks(?all:Bool = false)
	{
		for (entry in doorUnlocks.copy())
			if (all || !entry.onArrival) startUnlock(entry);
	}

	/** Los nodos con llave a los que acaba de llegar un camino revelado (ids de la oleada terminada). */
	function playArrivalUnlocks(ids:Array<String>)
	{
		for (entry in doorUnlocks.copy())
			if (entry.onArrival && ids.contains(entry.node.id)) startUnlock(entry);
	}

	function startUnlock(entry:{sprite:FlxSprite, node:OverworldNodeFile, onArrival:Bool})
	{
		doorUnlocks.remove(entry);
		var spr:FlxSprite = entry.sprite;
		var fps:Int = entry.node.fps > 0 ? entry.node.fps : 6;
		spr.animation.addByPrefix('unlock', 'unlock', fps, false);
		spr.animation.addByPrefix('open', entry.node.animDone, fps, true);
		spr.animation.finishCallback = function(name:String) if (name == 'unlock') spr.animation.play('open');
		spr.animation.play('unlock');
		if (entry.node.type != 'shop') return;
		// una tienda que se abre suena como la Golden Land del mapa de Mario's Madness (GBSpawn; el, 27/12/2026): sin musica mientras, como alli
		sfx(SFX_SHOP, 0.9);
		OverworldMusic.duck(0.1, 0.3);
		new FlxTimer().start(1.6, _ -> OverworldMusic.duck(1, 1.5)); // solo el ultimo de sus cuatro golpes (el, 29/12/2026)
	}

	/** Marca como superados los nodos 'world' cuyo mundo ya esta completo y devuelve sus ids. */
	function syncWorldNodes():Array<String>
	{
		var chain:Array<String> = parentWorlds().concat([curWorld]);
		var newly:Array<String> = [];
		for (node in worldFile.nodes)
		{
			if (node.type != 'world' || !OverworldData.canBeCompleted(node)) continue;
			if (OverworldData.isCompleted(curWorld, node.id)) continue;
			if (!OverworldData.isWorldCleared(node.world, chain)) continue;

			OverworldData.setCompleted(curWorld, node.id);
			newly.push(node.id);
		}
		return newly;
	}

	/** Un camino se ve (y se puede andar) cuando sus dos extremos estan accesibles. */
	inline function isPathOpen(pth:OverworldPathFile, ?ignoreCompleted:Array<String>):Bool
		return pathOpen(curWorld, worldFile, pth, ignoreCompleted);

	static function pathOpen(world:String, file:OverworldFile, pth:OverworldPathFile, ?ignoreCompleted:Array<String>):Bool
	{
		var nodeA:OverworldNodeFile = OverworldData.findNode(file, pth.a);
		var nodeB:OverworldNodeFile = OverworldData.findNode(file, pth.b);
		if (nodeA == null || nodeB == null) return false;

		return OverworldData.isUnlocked(world, file, nodeA, ignoreCompleted)
			&& OverworldData.isUnlocked(world, file, nodeB, ignoreCompleted)
			&& OverworldData.isPathUnlocked(world, file, pth, ignoreCompleted);
	}

	/**
	 * Crea los puntitos de un camino, de `a` hacia `b`, y los devuelve en ese orden. Un camino con
	 * `road` se dibuja como carretera: sus trozos van en roadsGroup y se revelan igual.
	 */
	function buildPathDots(pth:OverworldPathFile, ?hidden:Bool = false):Array<FlxSprite>
	{
		var result:Array<FlxSprite> = [];

		var nodeA:OverworldNodeFile = OverworldData.findNode(worldFile, pth.a);
		var nodeB:OverworldNodeFile = OverworldData.findNode(worldFile, pth.b);
		if (nodeA == null || nodeB == null) return result;

		if (pth.road)
		{
			var ends:Array<Bool> = [nodeOnBridgeH(worldFile, nodeA, terrain), nodeOnBridgeH(worldFile, nodeB, terrain)];
			for (piece in buildRoadPieces(pth, nodeA, nodeB, isLandAt, terrain, ends, markBridge, worldFile.roads))
			{
				piece.visible = !hidden;
				roadsGroup.add(piece);
				result.push(piece);
			}
			return result;
		}
		if (pth.dots == null || pth.dots.length < 1) return result;

		for (point in getDotPositions(pth, nodeA, nodeB))
		{
			var dot:FlxSprite = buildSprite(pth.dots, pth.dotAnim, 6);
			dot.setPosition(point[0] - dot.width * 0.5, point[1] - dot.height * 0.5);
			dot.visible = !hidden;
			dotsGroup.add(dot);
			result.push(dot);
		}
		return result;
	}

	/** Pixeles de la linea de los caminos que van por un puente (y los de al lado): ahi BF anda, aunque pise acantilado. */
	var bridgeCells:Map<Int, Bool> = new Map<Int, Bool>();

	function markBridge(x:Int, y:Int)
	{
		for (dy in -1...2)
			for (dx in -1...2)
				bridgeCells.set((y + dy) * 65536 + (x + dx), true);
	}

	function onBridgeAt(x:Float, y:Float):Bool
		return bridgeCells.exists(Math.floor(y) * 65536 + Math.floor(x));

	/**
	 * El nodo esta sobre un puente horizontal: no hay suelo bajo el y sale de el en horizontal algun camino de
	 * carretera que no es a nado (un puente vertical que llega a el se para por debajo del horizontal).
	 */
	public static function nodeOnBridgeH(world:OverworldFile, node:OverworldNodeFile, terrain:OverworldTerrain):Bool
	{
		if (world == null || node == null || terrain == null || terrain.empty || world.paths == null) return false;
		var kind:Int = terrain.kindAt(node.x, node.y);
		if (OverworldTerrain.isPlain(kind)) return false;
		for (pth in world.paths)
		{
			if (pth == null || !pth.road || pth.move == 'swim' || (pth.a != node.id && pth.b != node.id)) continue;
			var other:OverworldNodeFile = OverworldData.findNode(world, pth.a == node.id ? pth.b : pth.a);
			if (other == null) continue;
			// el primer tramo desde este nodo
			var next:Array<Float> = [other.x, other.y];
			if (pth.points != null && pth.points.length > 0)
			{
				var point:Array<Float> = pth.a == node.id ? pth.points[0] : pth.points[pth.points.length - 1];
				if (point != null && point.length > 1) next = point;
			}
			if (Math.abs(next[0] - node.x) >= Math.abs(next[1] - node.y)) return true;
		}
		return false;
	}

	// ------------------------------------------------------------- revelar caminos
	static inline final REVEAL_DELAY:Float = 0.4;     // pausa al volver al mapa antes de empezar
	static inline final REVEAL_DOT_TIME:Float = 0.07; // segundos entre puntito y puntito

	/** Oleadas de caminos por revelar; cada camino es su lista de puntitos en orden de aparicion. */
	var revealWaves:Array<Array<Array<FlxSprite>>> = [];
	/** Los nodos a los que llega cada oleada (para los nodos con llave que se abren al llegarles su camino). */
	var waveTargets:Array<Array<String>> = [];
	var revealStep:Int = 0;
	var revealTimer:Float = 0;
	var revealing:Bool = false;

	/**
	 * Ordena los caminos nuevos para que crezcan desde lo que ya estaba abierto: primero los que
	 * salen de un nodo accesible, despues los que continuan desde esos, etc. Los caminos de una
	 * misma oleada crecen a la vez (una bifurcacion se abre por los dos lados).
	 */
	function prepareReveal(newPaths:Array<OverworldPathFile>, revealNodes:Array<String>)
	{
		var known:Map<String, Bool> = new Map<String, Bool>();
		for (node in worldFile.nodes)
			// un nodo con llave solo cuenta si ya se veia abierto: asi su camino crece hacia el, no desde el
			if (OverworldData.isKeyed(node) ? keyedOpen(curWorld, worldFile, node, revealNodes) : OverworldData.isUnlocked(curWorld, worldFile, node, revealNodes))
				known.set(node.id, true);

		var pending:Array<OverworldPathFile> = newPaths.copy();
		while (pending.length > 0)
		{
			var wave:Array<Array<FlxSprite>> = [];
			var reachedNow:Array<String> = [];

			for (pth in pending.copy())
			{
				var fromA:Bool = known.exists(pth.a);
				if (!fromA && !known.exists(pth.b)) continue;

				pending.remove(pth);
				var dots:Array<FlxSprite> = buildPathDots(pth, true);
				if (!fromA) dots.reverse(); // que crezca desde el extremo que ya estaba abierto
				wave.push(dots);
				reachedNow.push(fromA ? pth.b : pth.a);
			}

			// caminos sin contacto con nada abierto (desbloqueos a distancia): todos a la vez
			if (wave.length < 1)
			{
				for (pth in pending)
				{
					wave.push(buildPathDots(pth, true));
					reachedNow.push(pth.a);
					reachedNow.push(pth.b);
				}
				pending = [];
			}

			for (id in reachedNow) known.set(id, true);
			revealWaves.push(wave);
			waveTargets.push(reachedNow);
		}

		revealing = true;
		revealStep = 0;
		revealTimer = REVEAL_DELAY;
	}

	function updateReveal(elapsed:Float)
	{
		if (controls.ACCEPT || controls.BACK)
		{
			finishReveal(); // saltarse la animacion
			return;
		}

		revealTimer -= elapsed;
		while (revealing && revealTimer <= 0)
		{
			var shown:Bool = false;
			for (dots in revealWaves[0])
			{
				if (revealStep >= dots.length) continue;
				popDot(dots[revealStep]);
				shown = true;
			}

			if (shown)
			{
				// como en Mario's Madness: un "boom" al abrirse cada tanda de caminos
				if (revealStep == 0)
				{
					sfx(SFX_UNLOCK);
					playDoorUnlocks(); // la puerta se abre con el primer "boom"
				}
				revealStep++;
				revealTimer += REVEAL_DOT_TIME;
				continue;
			}

			// oleada terminada: la siguiente sale tras una pausa de un puntito
			revealWaves.shift();
			var arrived:Array<String> = waveTargets.shift();
			if (arrived != null)
			{
				playArrivalUnlocks(arrived);
				showBridgeNodes(arrived);
			}
			revealStep = 0;
			revealTimer += REVEAL_DOT_TIME;
			if (revealWaves.length < 1)
			{
				revealing = false;
				breakOpenRocks();
				showBridgeNodes(null);
				playDoorUnlocks(true); // lo que quedara por abrir
				endRevealFocus();
				startAutoWalk();
			}
		}
	}

	// ------------------------------------------------------------- terremoto: algo sale del mar
	// 13/12/2026, el usuario: la isla de Bowser de W2X no se ve hasta abrir el camino a su cueva, y entonces sale del mar con
	// un pequeno terremoto, despacio. Primero las rocas de alrededor, una a una, y al final la isla; despues, el camino.
	// Los tiempos son los de sounds/overworld/quake.ogg (tools/build_quake_sound.py): si cambian, cambiar los dos.
	static inline final SFX_QUAKE:String = 'overworld/quake';
	/** Lo que se espera con el mapa ya a la vista. */
	static inline final QUAKE_DELAY:Float = 0.8;
	/** Cuando empieza a salir la primera roca y en cuanto tiempo han empezado todas. */
	static inline final QUAKE_ROCKS_AT:Float = 2.0;
	static inline final QUAKE_ROCKS_TIME:Float = 3.0;
	static inline final QUAKE_ROCK_RISE:Float = 0.6;
	/** Cuando empieza a salir lo grande y lo que tarda. */
	static inline final QUAKE_MAIN_AT:Float = 5.6;
	static inline final QUAKE_MAIN_RISE:Float = 4.6;
	/** El golpe final y el silencio de despues, antes de que se abra el camino. */
	static inline final QUAKE_END_AT:Float = 10.2;
	static inline final QUAKE_TOTAL:Float = 11.6;
	/** Lo mas que se mueve el mapa, en pixeles suyos, mientras salen las rocas, lo grande y en el golpe. */
	static final QUAKE_SHAKE:Array<Float> = [1, 2, 3];

	var quakeRises:Array<QuakeRise> = [];
	var quaking:Bool = false;
	var quakeTime:Float = 0;
	var quakeFocus:Array<Float> = null;
	var quakeSplash:Float = 0;
	var quakeStep:Float = 0;
	var shakeX:Int = 0;
	var shakeY:Int = 0;

	/** Un decorado que no se veia: si el nodo que lo saca se acaba de abrir, espera debajo del agua (buildDecor). */
	function prepareRise(spr:FlxSprite, opener:OverworldNodeFile)
	{
		if (revealList.length < 1 || OverworldData.isUnlocked(curWorld, worldFile, opener, revealList)) return;
		quakeRises.push({sprite: spr, y: spr.y, height: Std.int(spr.height), start: 0, time: 0, shown: 0});
	}

	/** Reparte los tiempos: los pequenos, de abajo arriba (el cerco se cierra por detras), y los grandes, al final. */
	function prepareQuake()
	{
		if (quakeRises.length < 1) return;
		var tallest:Int = 0;
		for (rise in quakeRises) if (rise.height > tallest) tallest = rise.height;
		var small:Array<QuakeRise> = [for (rise in quakeRises) if (rise.height < tallest) rise];
		haxe.ds.ArraySort.sort(small, (a, b) -> a.y == b.y ? Std.int(a.sprite.x - b.sprite.x) : Std.int(b.y - a.y));

		var min:Array<Float> = [1e9, 1e9];
		var max:Array<Float> = [-1e9, -1e9];
		for (rise in quakeRises)
		{
			var index:Int = small.indexOf(rise);
			rise.start = index < 0 ? (small.length < 1 ? QUAKE_ROCKS_AT : QUAKE_MAIN_AT) : QUAKE_ROCKS_AT + QUAKE_ROCKS_TIME * index / Math.max(1, small.length - 1);
			rise.time = index < 0 ? QUAKE_END_AT - rise.start : QUAKE_ROCK_RISE;
			min = [Math.min(min[0], rise.sprite.x), Math.min(min[1], rise.y)];
			max = [Math.max(max[0], rise.sprite.x + rise.sprite.width), Math.max(max[1], rise.y + rise.height)];
			rise.sprite.visible = false;
		}
		quakeFocus = [(min[0] + max[0]) * 0.5, (min[1] + max[1]) * 0.5];
		quakeTime = -QUAKE_DELAY;
		quaking = true;
	}

	function updateQuake(elapsed:Float)
	{
		var before:Float = quakeTime;
		quakeTime += elapsed;
		if (quakeTime < 0) return;
		if (before < 0)
		{
			sfx(SFX_QUAKE, 0.85);
			OverworldMusic.duck(0.12, 1.2);
			// BF se gira a mirar
			if (quakeFocus[1] < playerY)
				playAnim((inWater(getCurrentNode()) && player.animation.getByName('swim_up') != null) ? 'swim_up' : 'walk_up');
		}

		// cuanto tiembla: empieza flojo, crece al salir lo grande y acaba con un golpe que se apaga
		var strength:Float = 0;
		if (quakeTime < QUAKE_MAIN_AT) strength = QUAKE_SHAKE[0] * Math.min(1, quakeTime / 0.6);
		else if (quakeTime < QUAKE_END_AT) strength = QUAKE_SHAKE[1];
		else strength = QUAKE_SHAKE[2] * Math.max(0, 1 - (quakeTime - QUAKE_END_AT) / 0.7);
		quakeStep -= elapsed;
		if (quakeStep <= 0)
		{
			quakeStep = 0.04;
			var range:Int = Math.round(strength);
			shakeX = range < 1 ? 0 : FlxG.random.int(-range, range);
			shakeY = range < 1 ? 0 : FlxG.random.int(-range, range);
		}

		quakeSplash -= elapsed;
		var splash:Bool = quakeSplash <= 0;
		if (splash) quakeSplash = 0.07;
		for (rise in quakeRises)
		{
			if (quakeTime < rise.start) continue;
			var done:Float = Math.min(1, (quakeTime - rise.start) / rise.time);
			var shown:Int = Std.int(Math.max(1, Math.round(rise.height * done)));
			if (rise.shown < 1) puff(rise.sprite.x + rise.sprite.width * 0.5, rise.y + rise.height - 3);
			if (shown != rise.shown) showRisen(rise, shown);
			if (!splash || done >= 1) continue;
			// lo grande levanta mas agua, con espuma en toda su base
			var big:Bool = rise.time > QUAKE_ROCK_RISE;
			for (i in 0...(big ? 3 : 1)) splashAt(rise.sprite.x + FlxG.random.float(0, rise.sprite.width), rise.y + rise.height, true);
			if (big) for (i in 0...9) splashAt(rise.sprite.x + FlxG.random.float(2, rise.sprite.width - 3), rise.y + rise.height + FlxG.random.int(-1, 1), false);
		}

		if (before < QUAKE_END_AT && quakeTime >= QUAKE_END_AT)
		{
			sfx(SFX_UNLOCK);
			for (rise in quakeRises)
				if (rise.time > QUAKE_ROCK_RISE)
					for (i in 0...5) puff(rise.sprite.x + rise.sprite.width * i / 4, rise.y + rise.height - 4);
			OverworldMusic.duck(1, 2.5);
		}
		if (quakeTime >= QUAKE_TOTAL) endQuake();
	}

	/** Deja ver los `shown` pixeles de arriba: lo demas sigue debajo del agua, que llega a la altura de su base. */
	function showRisen(rise:QuakeRise, shown:Int)
	{
		var spr:FlxSprite = rise.sprite;
		rise.shown = shown;
		spr.visible = true;
		// clipRect vuelve a coger el fotograma por su numero, y buildSprite puede haberlo puesto a mano
		var index:Int = spr.frames.frames.indexOf(spr.frame);
		if (index > -1 && spr.animation.frameIndex != index) spr.animation.frameIndex = index;
		if (shown >= rise.height)
		{
			spr.clipRect = null;
			spr.y = rise.y;
			return;
		}
		spr.clipRect = flixel.math.FlxRect.get(0, 0, spr.frameWidth, shown * spr.frameHeight / rise.height);
		spr.y = rise.y + rise.height - shown;
	}

	/** Las gotas y la espuma del terremoto, que se van reutilizando. */
	var quakeDrops:FlxTypedGroup<FlxSprite> = null;

	/** Una gota que salta del agua y vuelve a caer (`jump`) o un poco de espuma que se queda un momento. */
	function splashAt(x:Float, y:Float, jump:Bool)
	{
		if (quakeDrops == null)
		{
			quakeDrops = new FlxTypedGroup<FlxSprite>();
			insert(members.indexOf(marksGroup), quakeDrops);
		}
		var drop:FlxSprite = quakeDrops.recycle(FlxSprite, () -> new FlxSprite().makeGraphic(1, 1, ROAD_WATER_COLOR));
		drop.setGraphicSize(FlxG.random.bool(45) ? 2 : 1, jump ? 2 : 1);
		drop.updateHitbox();
		drop.setPosition(Math.round(x), Math.round(y) - 1);
		drop.velocity.set(jump ? FlxG.random.float(-14, 14) : 0, jump ? FlxG.random.float(-46, -24) : 0);
		drop.acceleration.y = jump ? 130 : 0;
		new FlxTimer().start(jump ? FlxG.random.float(0.35, 0.6) : FlxG.random.float(0.1, 0.25), function(_:FlxTimer) drop.kill());
	}

	/** Todo quieto: ahora se abre el camino, con la camara aun alli, y al acabar vuelve a BF. */
	function endQuake()
	{
		for (rise in quakeRises) showRisen(rise, rise.height);
		quakeRises = [];
		quaking = false;
		shakeX = shakeY = 0;
		idleAnim();
		revealFocus = quakeFocus;
		if (revealing) revealTimer = 0;
		else endRevealFocus();
	}

	// ------------------------------------------------------------- la caida del puente de W12 (objects/BridgeFall, RaymondFallState)
	static inline final FALL_WORLD:String = 'world12';
	static inline final FALL_FROM:String = 'w12-5'; // Godspeed
	static inline final FALL_TO:String = 'estrella-w2x';
	static inline final FALL_BACK:String = 'w12-1'; // donde aparece BF despues
	/** El primer tablon, cuantos hay y donde se para BF, en pixeles del mapa. */
	static inline final FALL_PLANKS_X:Int = 112;
	static inline final FALL_PLANKS:Int = 6;
	static inline final FALL_STOP_X:Float = 124;

	var bridgeFall:objects.BridgeFall = null;

	// ------------------------------------------------------------- los eventos cortos (backend/MapEvents, objects/events, 25/12/2026)
	/** Sus capas: bajo la tierra (se ve solo en el agua), sobre el suelo, por encima de todo el mapa y en la pantalla. */
	/** Los truenos de W14; null en los demas. */
	var storm:objects.map.MapStorm = null;
	var eventsUnder:FlxGroup;
	var eventsLow:FlxGroup;
	var eventsHigh:FlxGroup;
	var eventsHud:FlxGroup;
	/** El que esta pasando, el que espera en el camino que lleva BF y los que han dejado algo. */
	var mapEvent:MapEvent = null;
	var eventAhead:MapEvent = null;
	var eventsLeft:Array<MapEvent> = [];
	/** Pixeles que lleva BF en este paseo, y lo deprisa que va (1, lo normal). */
	var walked:Float = 0;
	var walkHurry:Float = 1;
	/** Lo que lleva BF encima (los taladros de W6): se dibuja justo despues de el. */
	var playerExtras:Array<FlxSprite> = [];

	/** Lo que dejaron los ya vistos, en este mundo y en los que se ven desde el. */
	function placeEvents()
	{
		if (returnToEditor) return;
		MapEvents.entered(curWorld);
		var around:Array<{world:String, x:Float, y:Float}> = [{world: curWorld, x: 0, y: 0}];
		for (entry in OverworldRegions.neighbours(curWorld)) around.push({world: entry.world, x: entry.x, y: entry.y});
		for (spot in around)
			for (event in MapEvents.leftIn(spot.world))
			{
				event.place(this, spot.x, spot.y);
				event.remains();
				eventsLeft.push(event);
			}
		if (objects.events.WorldFire.asleep(curWorld)) objects.events.WorldFire.dress(this); // W13, antes de arder
	}

	/** BF echa a andar: si en ese camino toca uno, va avisado. */
	function prepareEvent(line:Array<Array<Float>>, ?arriving:Bool = false)
	{
		walked = 0;
		eventAhead = MapEvents.dueFor(curWorld, walkFrom, walkTarget);
		if (arriving && eventAhead != null && eventAhead.id == objects.events.WorldFire.ID) eventAhead = null;
		if (eventAhead == null) return;
		eventAhead.place(this);
		eventAhead.walk([[playerX, playerY]].concat([for (point in line) point.copy()]));
	}

	function startEvent()
	{
		mapEvent = eventAhead;
		eventAhead = null;
		walking = false;
		mapEvent.begin();
	}

	function stepEvent(elapsed:Float)
	{
		mapEvent.step(elapsed);
		shakeX = mapEvent.shakeX;
		shakeY = mapEvent.shakeY;
		if (!mapEvent.over) return;
		var done:MapEvent = mapEvent;
		mapEvent = null;
		shakeX = shakeY = 0;
		MapEvents.add(done.id);
		done.remains();
		eventsLeft.push(done);
		setHurry(done.hurry);
		done.resume();
	}

	/** Cambia lo deprisa que anda BF, con sus pies a juego. */
	function setHurry(value:Float)
	{
		if (walkHurry == value) return;
		walkHurry = value;
		for (name in player.animation.getNameList())
		{
			var anim = player.animation.getByName(name);
			if (anim != null) anim.frameRate = value > 1 ? BF_FPS * 2 : BF_FPS;
		}
	}

	/** La primera vez que BF anda de Godspeed a la estrella por el camino normal, si Raymond ya ha salido. */
	function fallDue():Bool
	{
		if (curWorld != FALL_WORLD || walkFrom != FALL_FROM || walkTarget == null || walkTarget.id != FALL_TO || playerX < FALL_STOP_X) return false;
		#if debug
		if (Sys.args().contains('-bridge-fall')) return true;
		#end
		if (returnToEditor || backend.Raymond.phase == backend.Raymond.NONE) return false;
		return FlxG.save.data.raymondFall == null || FlxG.save.data.raymondFall == 0;
	}

	function startFall()
	{
		var node:OverworldNodeFile = OverworldData.findNode(worldFile, FALL_FROM);
		var road:Array<FlxSprite> = [for (spr in roadsGroup.members) if (Std.isOfType(spr, RoadPiece) && cast(spr, RoadPiece).road == walkPath) spr];
		walking = false;
		walkQueue = [];
		walkTarget = null;
		playAnim('walk_right');
		player.animation.pause();
		// apuntado antes de que empiece: si se cierra el juego, al abrirlo se sigue cayendo
		curNodeId = FALL_BACK;
		savePosition();
		if (canSave())
		{
			FlxG.save.data.raymondFall = RaymondFallState.FALLING;
			FlxG.save.flush();
		}
		backend.Mischief.changeWallpaper(); // mientras cae, cuelga un retrato suyo detras de todo
		OverworldMusic.duck(0, 0.6);
		bridgeFall = new objects.BridgeFall(FALL_PLANKS_X, node.y - BRIDGE_H_HALF, FALL_PLANKS, worldFile.roads.bridge, road, player, eventsUnder, function()
		{
			FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new RaymondFallState());
		});
		insert(members.indexOf(depthGroup), bridgeFall); // sobre la tierra y debajo de BF (roadsGroup no esta en la pantalla: sus caminos los dibuja depthGroup)
	}

	/** Tras perder contra Buggy o salir de su cancion: BF, en el nodo de Godspeed, antes del puente. */
	public static function putBeforeFall()
		putAt(FALL_WORLD, FALL_FROM);

	/** BF, en ese nodo la proxima vez que se abra el mapa. */
	public static function putAt(world:String, node:String)
	{
		var stack:Array<Array<String>> = worldStack;
		curWorld = world;
		curNodeId = node;
		if (Main.isTestRun()) return;
		var saved:Dynamic = FlxG.save.data.overworldPosition;
		FlxG.save.data.overworldPosition = {world: world, node: node, stack: saved != null && saved.stack != null ? saved.stack : [for (entry in stack) entry.copy()]};
	}

	/** El temblor mueve solo el dibujo, en pixeles enteros del mapa: la camara sigue donde estaba. */
	override function draw()
	{
		if (shakeX == 0 && shakeY == 0)
		{
			super.draw();
			return;
		}
		camGame.scroll.add(shakeX, shakeY);
		super.draw();
		camGame.scroll.subtract(shakeX, shakeY);
	}

	/** Cuantos trozos se han revelado: cada pocos sale una nubecita de humo, como en Mario's Madness. */
	var revealPuffs:Int = 0;

	function popDot(dot:FlxSprite)
	{
		dot.visible = true;
		breakRocksUnder(dot);
		// la carretera crece trozo a trozo; los puntitos salen con un saltito
		if (!Std.isOfType(dot, RoadPiece))
		{
			dot.scale.set(0.2, 0.2);
			FlxTween.tween(dot.scale, {x: 1, y: 1}, 0.2, {ease: FlxEase.backOut});
		}
		if (revealPuffs++ % 2 == 0) puff(dot.x + dot.width * 0.5, dot.y + dot.height * 0.5);
	}

	/** Una nubecita de humo que se deshace (overworld/smoke_overworld, del mapa de Mario's Madness). */
	function puff(x:Float, y:Float)
	{
		if (!OverworldData.imageExists('overworld/smoke_overworld')) return;
		var smoke:FlxSprite = buildSprite('overworld/smoke_overworld', 'idle', 12, false);
		smoke.setPosition(x - smoke.width * 0.5, y - smoke.height * 0.5);
		smoke.animation.finishCallback = function(_) smoke.kill();
		marksGroup.add(smoke);
	}

	// ------------------------------------------------------------- rocas (o arboles) sobre los caminos cerrados
	/** Cada cuantos pixeles de camino va una roca (miden 16 de ancho: se tocan, sin dejar ver el camino). */
	static inline final ROCK_SPACING:Float = 13;
	/** Lo que se aparta una roca de un camino abierto o de un nodo a la vista, en horizontal y en vertical. */
	static inline final ROCK_CLEAR_X:Float = 12;
	static inline final ROCK_CLEAR_Y:Float = 10;
	/** Lo mismo alrededor de una tuberia, un castillo, una casa... (se ven aunque esten cerrados) y lo que suben. */
	static inline final ROCK_STRUCTURE_X:Float = 17;
	static inline final ROCK_STRUCTURE_UP:Float = 20;
	static inline final ROCK_TOWER_UP:Float = 28;

	/** Las rocas de este mundo que siguen en pie, con su sitio. */
	var pathRocks:Array<PathRock> = [];
	/** Las de un mundo de al lado cuyo camino hasta aqui se abre ahora (buildNeighbour). */
	var neighbourRocks:Array<PathRock> = [];

	/**
	 * Donde van las rocas de un mundo (OverworldFile.rocks; 13/12/2026, el usuario: rocas en W2 y W4, arboles en W7): encima de cada nivel
	 * cerrado y a lo largo de cada camino cerrado, sin pisar los caminos abiertos ni las estructuras. De los caminos que salen
	 * del mundo, solo llevan los que abre un nivel de aqui (el de W7 a W8). `ignoreCompleted`: como estaba todo antes de
	 * superar esos nodos (lo que se va a revelar). `stillClosed`: caminos ya abiertos que todavia no se ven.
	 */
	static function findPathRocks(world:String, file:OverworldFile, land:OverworldTerrain, ignoreCompleted:Array<String>,
			?stillClosed:Array<OverworldPathFile>):Array<PathRock>
	{
		var rocks:Array<PathRock> = [];
		if (file.rocks == null || land == null || land.empty || !OverworldData.imageExists(file.rocks.image)) return rocks;
		var spacing:Float = file.rocks.spacing != null && file.rocks.spacing > 4 ? file.rocks.spacing : ROCK_SPACING;

		var closed:Array<Array<Array<Float>>> = [];
		var open:Array<Array<Array<Float>>> = [];
		for (pth in file.paths)
		{
			var nodeA:OverworldNodeFile = OverworldData.findNode(file, pth.a);
			var nodeB:OverworldNodeFile = OverworldData.findNode(file, pth.b);
			if (nodeA == null || nodeB == null) continue;
			var samples:Array<Array<Float>> = sampleLine(buildLine(pth, nodeA, nodeB));
			var exit:OverworldNodeFile = nodeA.type == 'exit' ? nodeA : (nodeB.type == 'exit' ? nodeB : null);
			if (pathOpen(world, file, pth, ignoreCompleted) && (stillClosed == null || !stillClosed.contains(pth))) open.push(samples);
			else if (exit == null || OverworldData.anyoneUnlocks(file, exit.id)) closed.push(samples);
		}

		/** Pone una roca ahi si cabe. */
		function add(x:Float, y:Float, ?node:OverworldNodeFile):Bool
		{
			x = Math.round(x);
			y = Math.round(y);
			if (file.rocks.skip != null)
				for (zone in file.rocks.skip)
					if (zone.length > 3 && x >= zone[0] && y >= zone[1] && x < zone[0] + zone[2] && y < zone[1] + zone[3]) return false;
			var water:Bool = false;
			var apart:Float = spacing * 0.7; // lo que se separa de las demas
			if (!OverworldTerrain.isPlain(land.kindAt(x, y)))
			{
				for (dx in [-6, 0, 6]) if (land.kindAt(x + dx, y) != OverworldTerrain.NONE) return false; // una pared o una orilla
				if (file.rocks.water == null || file.rocks.water.length < 1) return false;
				water = true;
			}
			else
			{
				for (side in [-1, 1]) // entera en tierra: en la orilla se mete hacia dentro, para no asomar sobre el agua o la lava
				{
					var moved:Int = 0;
					while (moved++ < 8 && land.kindAt(x + side * 8, y) == OverworldTerrain.NONE) x -= side;
					if (moved > 1) apart = spacing * 0.45; // mas junta, para no dejar un hueco en la orilla
				}
				var lifted:Int = 0; // los pies, tambien en el suelo: al borde de una pared se sube un poco
				while (lifted++ < 6 && !OverworldTerrain.isPlain(land.kindAt(x, y + 7))) y--;
			}
			for (rock in rocks) if (Math.abs(rock.x - x) < apart && Math.abs(rock.y - y) < apart) return false;
			for (samples in open) if (rockOverLine(x, y, samples)) return false;
			for (other in file.nodes)
			{
				if (other.image == null || other.image.length < 1) continue;
				var dx:Float = Math.abs(other.x - x);
				var up:Float = other.y - y;
				if (isStandOnImage(other.image) || OverworldData.isOverlayNodeImage(other.image))
				{
					var height:Float = other.image.indexOf('smw_castle') > -1 ? ROCK_TOWER_UP : ROCK_STRUCTURE_UP;
					if (dx < ROCK_STRUCTURE_X && up < height && up > -ROCK_CLEAR_Y) return false;
				}
				else if (dx < ROCK_CLEAR_X + 2 && Math.abs(up) < ROCK_CLEAR_Y && nodeShown(world, file, other, ignoreCompleted, stillClosed)) return false;
			}
			rocks.push({x: x, y: y, water: water, node: node, nodeKey: 0, sprite: null, joining: false});
			return true;
		}

		for (node in file.nodes)
			if (node.image != null && node.image.length > 0 && node.type != 'exit' && !isStandOnImage(node.image)
				&& !OverworldData.isOverlayNodeImage(node.image) && !nodeShown(world, file, node, ignoreCompleted, stillClosed))
				add(node.x, node.y, node);
		for (samples in closed)
		{
			var count:Int = Std.int(Math.max(1, Math.round(samples.length / spacing)));
			for (i in 0...count + 1)
			{
				var s:Array<Float> = samples[Std.int(Math.min(samples.length - 1, Math.round(i * samples.length / count)))];
				// un poco mas arriba o mas abajo, para que no queden en una fila perfecta
				var shift:Int = posMod(Std.int(s[0]) * 5 + Std.int(s[1]) * 3, 3) * 2 - 2;
				if (!add(s[0], s[1] + shift)) add(s[0], s[1]);
			}
		}
		return rocks;
	}

	/**
	 * Si un nodo esta a la vista, sin rocas. Uno al que se llega por dos sitios empieza abierto aunque aqui tambien lo abra
	 * otro (el nivel rojo de W7, al que se llega a nado desde W8): ese sigue tapado hasta que se ve un camino hasta el.
	 */
	static function nodeShown(world:String, file:OverworldFile, node:OverworldNodeFile, ?ignoreCompleted:Array<String>,
			?stillClosed:Array<OverworldPathFile>):Bool
	{
		if (!OverworldData.isUnlocked(world, file, node, ignoreCompleted)) return false;
		if (!node.unlocked || !OverworldData.anyoneUnlocks(file, node.id)) return true;
		return Lambda.exists(file.paths, pth -> (pth.a == node.id || pth.b == node.id)
			&& (stillClosed == null || !stillClosed.contains(pth)) && pathOpen(world, file, pth, ignoreCompleted));
	}

	/** Si una roca en (x, y) pisaria ese camino. */
	static function rockOverLine(x:Float, y:Float, samples:Array<Array<Float>>):Bool
	{
		for (s in samples) if (Math.abs(s[0] - x) < ROCK_CLEAR_X && Math.abs(s[1] - y) < ROCK_CLEAR_Y) return true;
		return false;
	}

	static function rockSprite(file:OverworldFile, rock:PathRock):FlxSprite
	{
		var looks:Array<String> = rock.water ? file.rocks.water : file.rocks.land;
		var seed:Int = Std.int(rock.x) * 7 + Std.int(rock.y) * 13; // siempre la misma en el mismo sitio
		var spr:FlxSprite = buildSprite(file.rocks.image, looks[posMod(seed, looks.length)], 0);
		spr.flipX = posMod(Std.int(seed / 3), 2) == 1;
		spr.setPosition(rock.x - Math.round(spr.width * 0.5), rock.y - Math.round(spr.height * 0.5));
		return spr;
	}

	/** Se ordena por su base, como los decorados; la que tapa un nodo, justo por encima de el. */
	static function rockKey(rock:PathRock, spr:FlxSprite):Float
		return Math.max(spr.y + spr.height, rock.node != null ? rock.nodeKey + 0.25 : 0);

	function buildPathRocks()
	{
		pathRocks = findPathRocks(curWorld, worldFile, terrain, revealList);
		for (rock in pathRocks)
		{
			rock.sprite = rockSprite(worldFile, rock);
			if (rock.node != null)
			{
				var under:FlxSprite = nodeSprites.get(rock.node.id);
				if (under != null) rock.nodeKey = under.y + under.height + NODE_BIAS;
			}
			sortedDecor.push(rock.sprite);
			decorKeys.set(rock.sprite, rockKey(rock, rock.sprite));
		}
	}

	/** El camino llega hasta aqui: las rocas que hay encima de este trozo se deshacen en humo. */
	function breakRocksUnder(piece:FlxSprite)
	{
		for (rock in pathRocks.concat(neighbourRocks))
			if (rock.x > piece.x - ROCK_CLEAR_X + ROAD_RADIUS && rock.x < piece.x + piece.width + ROCK_CLEAR_X - ROAD_RADIUS
				&& rock.y > piece.y - ROCK_CLEAR_Y + ROAD_RADIUS && rock.y < piece.y + piece.height + ROCK_CLEAR_Y - ROAD_RADIUS)
				breakRock(rock);
	}

	/** Al acabar de revelarse (o al saltarselo), fuera las que queden encima de algo abierto. */
	function breakOpenRocks()
	{
		for (rock in neighbourRocks.copy()) breakRock(rock);
		if (pathRocks.length < 1) return;
		var lines:Array<Array<Array<Float>>> = [];
		for (pth in worldFile.paths)
			if (isPathOpen(pth)) lines.push(sampleLine(buildLine(pth, OverworldData.findNode(worldFile, pth.a), OverworldData.findNode(worldFile, pth.b))));
		for (rock in pathRocks.copy())
		{
			var over:Bool = rock.node != null && nodeShown(curWorld, worldFile, rock.node);
			for (samples in lines) if (!over) over = rockOverLine(rock.x, rock.y, samples);
			if (over) breakRock(rock);
		}
	}

	function breakRock(rock:PathRock)
	{
		if (rock.joining) neighbourRocks.remove(rock);
		else pathRocks.remove(rock);
		sortedDecor.remove(rock.sprite);
		rock.sprite.kill();
		puff(rock.x, rock.y);
	}

	#if debug
	var shotTimer:Float = 0;
	var shotWalked:Bool = false;
	static var shotWarped:Bool = false;
	var fullMapReady:Bool = false;
	var shotArea:Array<Float> = [0, 0, 0, 0];

	/** Lo que captura -fullmap: este mundo (o su pantalla fija) o, con -region, la region entera. Lo que no cabe en la ventana
	 * se saca en otra captura, con -from-row <fila>. */
	function fullMapArea(region:Bool):Array<Float>
	{
		var area:Array<Float> = [0, 0, mapWidth, mapHeight];
		if (region && OverworldRegions.area(curWorld) != null) area = OverworldRegions.area(curWorld);
		else if (worldFile.camera != null && worldFile.camera.length > 3) area = worldFile.camera;
		var rowArg:Int = Sys.args().indexOf('-from-row');
		var row:Float = rowArg > -1 && rowArg + 1 < Sys.args().length ? Std.parseFloat(Sys.args()[rowArg + 1]) : 0;
		if (Math.isNaN(row)) row = 0;
		return [area[0], area[1] + row, area[2], Math.max(1, Math.min(FlxG.height, area[3] - row))];
	}
	#end

	/** Adonde mira la camara mientras se abre un camino. Solo tras un terremoto, que ya la llevo alli: al abrirse un camino normal, secreto o doble se queda con BF
		(el usuario, 21/12 y 26/12/2026). */
	var revealFocus:Array<Float> = null;

	function finishReveal()
	{
		for (wave in revealWaves)
			for (dots in wave)
				for (dot in dots) dot.visible = true;

		revealWaves = [];
		waveTargets = [];
		revealing = false;
		breakOpenRocks();
		showBridgeNodes(null);
		playDoorUnlocks(true); // si se salto el revelado antes de que llegaran
		endRevealFocus();
		startAutoWalk();
	}

	/** Al acabar el revelado, la camara se queda un momento mirando y vuelve a BF. */
	function endRevealFocus()
	{
		if (revealFocus == null) return;
		new FlxTimer().start(0.5, function(_:FlxTimer) revealFocus = null);
	}

	/** Posiciones de los puntitos repartidos a lo largo de la polilinea del camino. */
	public static function getDotPositions(pth:OverworldPathFile, nodeA:OverworldNodeFile, nodeB:OverworldNodeFile):Array<Array<Float>>
	{
		var result:Array<Array<Float>> = [];
		var spacing:Float = pth.dotSpacing;
		if (spacing < 2) spacing = 16;

		var line:Array<Array<Float>> = buildLine(pth, nodeA, nodeB);
		var total:Float = 0;
		for (i in 0...line.length - 1)
			total += distance(line[i], line[i + 1]);

		if (total <= spacing) return result;

		var travelled:Float = spacing;
		var segment:Int = 0;
		var segmentStart:Float = 0;

		while (travelled < total - spacing * 0.5 && segment < line.length - 1)
		{
			var segLength:Float = distance(line[segment], line[segment + 1]);
			if (travelled > segmentStart + segLength)
			{
				segmentStart += segLength;
				segment++;
				continue;
			}

			var ratio:Float = segLength > 0 ? (travelled - segmentStart) / segLength : 0;
			result.push([
				line[segment][0] + (line[segment + 1][0] - line[segment][0]) * ratio,
				line[segment][1] + (line[segment + 1][1] - line[segment][1]) * ratio
			]);
			travelled += spacing;
		}
		return result;
	}

	public static function buildLine(pth:OverworldPathFile, nodeA:OverworldNodeFile, nodeB:OverworldNodeFile):Array<Array<Float>>
	{
		var line:Array<Array<Float>> = [[nodeA.x, nodeA.y]];
		if (pth.points != null)
			for (point in pth.points)
				if (point != null && point.length > 1) line.push([point[0], point[1]]);
		line.push([nodeB.x, nodeB.y]);
		return line;
	}

	/** Los puntos de una linea cada 1 px (y el ultimo). */
	static function sampleLine(line:Array<Array<Float>>):Array<Array<Float>>
	{
		var samples:Array<Array<Float>> = [];
		for (i in 0...line.length - 1)
		{
			var length:Float = distance(line[i], line[i + 1]);
			var steps:Int = Std.int(Math.max(1, Math.ceil(length)));
			for (s in 0...steps)
			{
				var t:Float = s / steps;
				samples.push([line[i][0] + (line[i + 1][0] - line[i][0]) * t, line[i][1] + (line[i + 1][1] - line[i][1]) * t]);
			}
		}
		samples.push(line[line.length - 1]);
		return samples;
	}

	static function distance(a:Array<Float>, b:Array<Float>):Float
	{
		var dx:Float = b[0] - a[0];
		var dy:Float = b[1] - a[1];
		return Math.sqrt(dx * dx + dy * dy);
	}

	// ------------------------------------------------------------- carreteras (caminos de SMW)
	/** El color de las carreteras de los mapas de Mario's Madness (beis liso, sin contorno). */
	public static inline final ROAD_COLOR:FlxColor = 0xFFF8E8B0;
	/** Media anchura de la carretera (8 px de ancho) y radio de la plataforma de cada nodo. */
	static inline final ROAD_RADIUS:Float = 4;
	static inline final ROAD_PAD_RADIUS:Float = 7;
	/** Largo de cada trozo: al revelarse, la carretera crece de trozo en trozo. */
	static inline final ROAD_PIECE:Float = 8;

	/** En el agua la carretera es una fila de puntitos blancos (por ahi se va nadando). */
	public static inline final ROAD_WATER_COLOR:FlxColor = 0xFFF0F0F0;
	static inline final ROAD_WATER_SPACING:Int = 6;

	/** La escalera (en el acantilado) y el puente (en el aire o sobre el agua): largueros y peldanos. */
	static inline final LADDER_DARK:FlxColor = 0xFF0D0C0D;
	static inline final LADDER_RAIL:FlxColor = 0xFFD89860;
	static inline final LADDER_RUNG:FlxColor = 0xFFF8E8B0;
	static inline final LADDER_SHADE:FlxColor = 0xFFB87848;
	/** Cada cuantos pixeles hay un peldano. */
	static inline final LADDER_PERIOD:Int = 6;

	/**
	 * Una carretera de `a` hacia `b` en trozos de ROAD_PIECE px, en ese orden, como los caminos de Mario's
	 * Madness (y de SMW). Con `terrain` (el del mapa) cada tramo se pone solo segun lo que tiene debajo:
	 * - suelo: franja beis de 8 px con los extremos redondos y una plataforma en cada nodo, recortada a
	 *   la hierba (no se sale por el borde);
	 * - acantilado: una escalera (BF trepa por ella);
	 * - nada (agua, lava o aire): puntitos blancos si el camino es a nado (`move: 'swim'`) y, si no, un puente de
	 *   SMW (07/12/2026): el de piedra si el camino va en horizontal y el de peldanos si va en vertical. Un tramo sin
	 *   suelo que tenga algo de agua o aire es puente entero (tambien lo que pase por el acantilado); uno que solo
	 *   cruza acantilado es escalera. Asi el puente se revela con el camino, trozo a trozo;
	 * - un puente de tablones dibujado en el terreno (OverworldTerrain.BRIDGE) o una enredadera (VINE): nada (BF anda
	 *   por el primero y trepa por la segunda), salvo que el mundo pinte la enredadera con el camino (`roads.vine`).
	 * Sin `terrain` (un mapa sin tiles) hace como antes: `isLand` dice que es tierra (franja) y que agua
	 * (puntitos); sin ninguno de los dos, todo es franja.
	 * `bridgeEnds`: si el nodo de `a` / el de `b` esta sobre un puente horizontal (un puente vertical que llega ahi se
	 * para antes, por debajo de el). `onBridge`: cada pixel de la linea que va por un puente (BF anda, no trepa).
	 * `style`: el aspecto de los caminos del mundo (OverworldFile.roads): colores, piezas y puentes por encima del suelo.
	 */
	public static function buildRoadPieces(pth:OverworldPathFile, nodeA:OverworldNodeFile, nodeB:OverworldNodeFile, ?isLand:Float->Float->Bool,
			?terrain:OverworldTerrain, ?bridgeEnds:Array<Bool>, ?onBridge:Int->Int->Void, ?style:OverworldRoadStyle):Array<FlxSprite>
	{
		var line:Array<Array<Float>> = buildLine(pth, nodeA, nodeB);
		var total:Float = 0;
		for (i in 0...line.length - 1) total += distance(line[i], line[i + 1]);

		// para pintar circulos seguidos
		var samples:Array<Array<Float>> = sampleLine(line);

		// lo que hay bajo cada muestra
		var useTerrain:Bool = terrain != null && !terrain.empty;
		var kinds:Array<Int> = useTerrain ? terrain.kindsAlong(samples)
			: [for (s in samples) (isLand == null || isLand(s[0], s[1])) ? OverworldTerrain.GROUND : OverworldTerrain.NONE];
		var swim:Bool = pth.move == 'swim';
		// arcoiris (la Star Road de Mario's Madness): franjas de colores por todo el camino, sin mirar el terreno
		var rainbow:Bool = pth.style == 'rainbow';
		// sobre un puente de tablones (BRIDGE) no se pinta nada: ni franja, ni escalera, ni puntitos. Cada tramo sin
		// suelo es puente (si tiene agua o aire) o escalera (si solo es acantilado); a nado, el agua es de puntitos
		var ladder:Array<Bool> = [for (k in kinds) false];
		var bridge:Array<Bool> = [for (k in kinds) false];
		if (swim) for (i in 0...kinds.length) ladder[i] = kinds[i] == OverworldTerrain.CLIFF;
		else if (useTerrain)
		{
			var i:Int = 0;
			while (i < kinds.length)
			{
				if (OverworldTerrain.isPlain(kinds[i]))
				{
					i++;
					continue;
				}
				var j:Int = i;
				var open:Bool = false;
				while (j < kinds.length && !OverworldTerrain.isPlain(kinds[j]))
				{
					if (kinds[j] == OverworldTerrain.NONE) open = true;
					j++;
				}
				for (k in i...j)
				{
					if (open) bridge[k] = true;
					else ladder[k] = true;
				}
				i = j;
			}
		}
		// el contorno negro de la orilla no es puente (kindsAlong le da lo de antes): si no, al llegar desde el puente se
		// contaba como puente y salia un pilar de mas encima de la orilla
		if (useTerrain)
		{
			var k:Int = 0;
			while (k < samples.length)
			{
				if (!bridge[k])
				{
					k++;
					continue;
				}
				var e:Int = k;
				while (e + 1 < samples.length && bridge[e + 1]) e++;
				var lo:Int = k;
				var hi:Int = e;
				while (lo <= hi && (lo > 0) && terrain.rawAt(samples[lo][0], samples[lo][1]) == OverworldTerrain.EDGE)
				{
					bridge[lo] = false;
					kinds[lo] = OverworldTerrain.GROUND;
					lo++;
				}
				while (hi >= lo && (hi < samples.length - 1) && terrain.rawAt(samples[hi][0], samples[hi][1]) == OverworldTerrain.EDGE)
				{
					bridge[hi] = false;
					kinds[hi] = OverworldTerrain.GROUND;
					hi--;
				}
				k = e + 1;
			}
		}
		// los puentes que pasan por encima del suelo (un paso elevado): solo los caminos en horizontal
		var over:Array<Bool> = [for (i in 0...samples.length) !swim && style != null && inZones(style.bridges, samples[i]) && sampleAcross(samples, i)];
		for (i in 0...samples.length)
			if (over[i])
			{
				bridge[i] = true;
				ladder[i] = false;
				kinds[i] = OverworldTerrain.NONE;
			}
		var bridgeH:Array<Bool> = [for (i in 0...samples.length) bridge[i] && sampleAcross(samples, i)];
		if (onBridge != null)
			for (i in 0...samples.length)
				if (bridge[i]) onBridge(Math.floor(samples[i][0]), Math.floor(samples[i][1]));

		// cada tramo de escalera: de donde a donde va (en y, o en x si va de lado) y si la pared es de piedra gris
		var climbs:Array<ClimbRun> = [for (i in 0...samples.length) null];
		var ci:Int = 0;
		while (ci < samples.length)
		{
			if (!ladder[ci])
			{
				ci++;
				continue;
			}
			var cj:Int = ci;
			while (cj + 1 < samples.length && ladder[cj + 1]) cj++;
			var vertical:Bool = Math.abs(samples[cj][1] - samples[ci][1]) >= Math.abs(samples[cj][0] - samples[ci][0]);
			var axis:Int = vertical ? 1 : 0;
			var lo:Int = pix(Math.min(samples[ci][axis], samples[cj][axis]));
			var hi:Int = pix(Math.max(samples[ci][axis], samples[cj][axis]));
			// un mundo con agarres propios los lleva en todas sus paredes; los demas, en la piedra y donde diga `roads.stone`
			var stone:Bool = useTerrain && ((style != null && (style.holds != null || inZones(style.stone, samples[ci]))) || terrain.isStoneCliff([for (k in ci...cj + 1) samples[k]]));
			var info:ClimbRun = {lo: lo, hi: hi, vertical: vertical, stone: stone};
			for (k in ci...cj + 1) climbs[k] = info;
			ci = cj + 1;
		}

		// peldano de cada muestra de escalera (cuenta desde el principio de su tramo) y puntitos del agua
		var phase:Array<Int> = [];
		var dot:Array<Bool> = [];
		var run:Int = 0;
		var waterRun:Int = 0;
		for (i in 0...samples.length)
		{
			run = (i > 0 && ladder[i - 1] && ladder[i]) ? run + 1 : 0;
			phase.push(run);
			var water:Bool = kinds[i] == OverworldTerrain.NONE && !ladder[i] && !bridge[i];
			dot.push(water && waterRun++ % ROAD_WATER_SPACING == 0);
			if (!water) waterRun = 0;
		}

		var first:Array<Float> = line[0];
		var last:Array<Float> = line[line.length - 1];
		var pieces:Array<FlxSprite> = [];
		var count:Int = Std.int(Math.max(1, Math.ceil(total / ROAD_PIECE)));
		var perPiece:Int = Std.int(Math.ceil(samples.length / count));
		var start:Int = 0;
		while (start < samples.length)
		{
			var end:Int = Std.int(Math.min(samples.length - 1, start + perPiece));
			var circles:Array<RoadCircle> = [];
			for (i in start...end + 1)
			{
				var s:Array<Float> = samples[i];
				if (rainbow) addRainbowSlice(circles, samples, i);
				else if (kinds[i] == OverworldTerrain.GROUND) circles.push({x: s[0], y: s[1], r: ROAD_RADIUS, color: roadColor(style, s[0], s[1]), mask: useTerrain});
				else if (kinds[i] == OverworldTerrain.VINE) addVineSlice(circles, s, style);
				else if (bridge[i]) addBridgeSlice(circles, samples, i, bridge, bridgeH, bridgeEnds, style);
				else if (ladder[i]) addClimbSlice(circles, samples, i, phase[i], climbs[i], style);
				else if (dot[i]) circles.push({x: s[0], y: s[1], r: 1.2, color: ROAD_WATER_COLOR});
			}
			// la plataforma redonda de cada nodo; las tuberias, castillos, casas y palacios, rodeados enteros por la suya,
			// centrada en su dibujo (07/12/2026, el usuario: como los puntos de nivel)
			if (start == 0 && kinds[0] == OverworldTerrain.GROUND && !rainbow) addNodePad(circles, nodeA, useTerrain, style);
			if (end == samples.length - 1 && kinds[samples.length - 1] == OverworldTerrain.GROUND && !rainbow)
				addNodePad(circles, nodeB, useTerrain, style);
			if (circles.length > 0)
			{
				var piece:RoadPiece = drawRoadPiece(circles, useTerrain ? terrain : null);
				piece.road = pth;
				for (i in start...end + 1) if (over[i]) piece.overpass = true;
				pieces.push(piece);
			}
			if (end >= samples.length - 1) break;
			start = end + 1;
		}
		return pieces;
	}

	static function addNodePad(circles:Array<RoadCircle>, node:OverworldNodeFile, mask:Bool, ?style:OverworldRoadStyle)
	{
		var color:FlxColor = roadColor(style, node.x, node.y);
		if (isStructurePad(node))
			circles.push({x: node.x, y: node.y + STRUCTURE_PAD_DY, r: STRUCTURE_PAD_RADIUS, color: color, mask: mask});
		else circles.push({x: node.x, y: node.y, r: ROAD_PAD_RADIUS, color: color, mask: mask});
	}

	/** El color de los caminos de un mundo en un punto: el de su zona, el del mundo o el de siempre. */
	static function roadColor(style:OverworldRoadStyle, x:Float, y:Float):FlxColor
	{
		if (style == null) return ROAD_COLOR;
		if (style.zones != null)
			for (zone in style.zones)
				if (x >= zone.x && y >= zone.y && x < zone.x + zone.w && y < zone.y + zone.h) return parseColor(zone.color);
		return style.color != null ? parseColor(style.color) : ROAD_COLOR;
	}

	/** 'RRGGBB' a color opaco (si no se entiende, el de siempre). */
	static function parseColor(text:String):FlxColor
	{
		var value:Null<Int> = text == null ? null : Std.parseInt('0x$text');
		return value == null ? ROAD_COLOR : (value & 0xFFFFFF) | 0xFF000000;
	}

	/** El punto cae en alguno de los rectangulos [x, y, ancho, alto] (roads.bridges, roads.stone). */
	static function inZones(zones:Array<Array<Float>>, point:Array<Float>):Bool
	{
		if (zones == null) return false;
		var x:Int = pix(point[0]);
		var y:Int = pix(point[1]);
		for (zone in zones)
			if (zone != null && zone.length > 3 && x >= zone[0] && y >= zone[1] && x < zone[0] + zone[2] && y < zone[1] + zone[3]) return true;
		return false;
	}

	/** Una pieza de camino: la propia del mundo, si la tiene, o la de siempre. */
	static function stylePiece(own:String, base:String):openfl.display.BitmapData
	{
		var piece:openfl.display.BitmapData = own == null || own.length < 1 ? null : bridgePixels(own);
		return piece != null ? piece : bridgePixels(base);
	}

	/**
	 * La plataforma redonda de una estructura (tuberia, castillo, casa, palacio; 07/12/2026, opcion B de su maqueta):
	 * del tamano de la de un punto de nivel, un poco mayor y 2 px mas arriba de los pies de BF, para que asome
	 * alrededor de su base.
	 */
	static inline final STRUCTURE_PAD_RADIUS:Float = 9;
	static inline final STRUCTURE_PAD_DY:Float = -2;

	static function isStructurePad(node:OverworldNodeFile):Bool
		return node != null && isStructureImage(node.image) && OverworldData.imageExists(node.image);

	/** Las piezas de SMW de los caminos (tools/build_road_sprites.py): un pilar del puente de piedra (8x16, el camino en
	 * la fila 8), dos peldanos del puente vertical (14x6, el camino en la columna 7), un peldano de la escalera de la
	 * pared marron (14x8, columna 7) y dos agarres de la de piedra (10x8, columna 5). Se repiten a lo largo del camino. */
	static inline final BRIDGE_H_IMAGE:String = 'overworld/smw_bridge_h';
	static inline final BRIDGE_V_IMAGE:String = 'overworld/smw_bridge_v';
	static inline final LADDER_IMAGE:String = 'overworld/smw_ladder';
	static inline final HOLDS_IMAGE:String = 'overworld/smw_holds';
	/** Media altura del puente horizontal (lo que tapa por encima y por debajo del camino) y media anchura del vertical. */
	static inline final BRIDGE_H_HALF:Int = 8;
	static inline final BRIDGE_V_HALF:Int = 7;
	/** Cada cuantas filas acaba un peldano del puente vertical (peldano, sombra y junta). */
	static inline final BRIDGE_V_RUNG:Int = 3;

	/** Pixeles de las piezas, leidos del archivo (las imagenes de Paths pueden estar solo en la GPU). */
	static var bridgePixelCache:Map<String, openfl.display.BitmapData> = new Map<String, openfl.display.BitmapData>();

	static function bridgePixels(key:String):openfl.display.BitmapData
	{
		if (bridgePixelCache.exists(key)) return bridgePixelCache.get(key);
		var bitmap:openfl.display.BitmapData = null;
		#if sys
		var file:String = Paths.getPath('images/$key.png', IMAGE);
		if (sys.FileSystem.exists(file)) bitmap = openfl.display.BitmapData.fromFile(file);
		#end
		bridgePixelCache.set(key, bitmap);
		return bitmap;
	}

	/** El camino va mas en horizontal que en vertical en la muestra `i` (mirando 2 px a cada lado). */
	static function sampleAcross(samples:Array<Array<Float>>, i:Int):Bool
	{
		var a:Array<Float> = samples[Std.int(Math.max(0, i - 2))];
		var b:Array<Float> = samples[Std.int(Math.min(samples.length - 1, i + 2))];
		return Math.abs(b[0] - a[0]) >= Math.abs(b[1] - a[1]);
	}

	static inline function posMod(value:Int, by:Int):Int
		return ((value % by) + by) % by;

	/** El pixel de una coordenada de la linea del camino: las muestras salen con error de coma flotante (125 puede ser
	 * 124,99999) y un floor a secas repetia una fila y se saltaba otra (agarres y peldanos rotos). */
	static inline function pix(value:Float):Int
		return Math.floor(value + 0.001);

	/** Hacia donde va el camino en la muestra `i` en x (`axis` 0) o en y (1): 1 o -1. */
	static function travelSign(samples:Array<Array<Float>>, i:Int, axis:Int):Int
	{
		var a:Array<Float> = samples[Std.int(Math.max(0, i - 1))];
		var b:Array<Float> = samples[Std.int(Math.min(samples.length - 1, i + 1))];
		return b[axis] >= a[axis] ? 1 : -1;
	}

	/**
	 * Un trozo de puente de SMW en la muestra `i`, alineado con el mapa (dos caminos sobre el mismo puente casan).
	 * En horizontal, la columna del pilar que toca en esa x; donde el puente se apoya en el suelo sigue hasta acabar el
	 * pilar (nunca queda un tronco cortado: como mucho pisa un poco la orilla), igual que debajo de un nivel que esta en medio, y, donde el camino gira a vertical, sigue
	 * 7 px mas y acaba el pilar, por encima del vertical. En vertical, la fila de peldanos que toca en esa y; donde se
	 * apoya en el suelo acaba el peldano y pone una fila negra entera; cerca de un tramo horizontal (o de un nodo sobre
	 * un puente horizontal) no se pinta, asi el horizontal queda por encima en las esquinas y los cruces.
	 */
	static function addBridgeSlice(circles:Array<RoadCircle>, samples:Array<Array<Float>>, i:Int, bridge:Array<Bool>, bridgeH:Array<Bool>,
			?bridgeEnds:Array<Bool>, ?style:OverworldRoadStyle)
	{
		var cx:Int = pix(samples[i][0]);
		var cy:Int = pix(samples[i][1]);
		var last:Int = samples.length - 1;
		var groundAfter:Bool = i < last && !bridge[i + 1];
		var groundBefore:Bool = i > 0 && !bridge[i - 1];
		if (bridgeH[i])
		{
			var piece:openfl.display.BitmapData = stylePiece(style == null ? null : style.bridge, BRIDGE_H_IMAGE);
			if (piece == null)
			{
				addLadderSlice(circles, samples, i, i);
				return;
			}
			function column(x:Int)
			{
				var col:Int = posMod(x, piece.width);
				for (row in 0...piece.height)
				{
					var color:Int = piece.getPixel32(col, row);
					if ((color >>> 24) < 0x80) continue;
					circles.push({x: x + 0.5, y: cy - BRIDGE_H_HALF + row + 0.5, r: 0.5, color: color, over: true});
				}
			}
			// sigue `min` columnas hacia `step` y despues hasta el borde del pilar
			function extend(step:Int, min:Int)
			{
				var x:Int = cx;
				var k:Int = 0;
				while (k < min || posMod(x, piece.width) != (step > 0 ? piece.width - 1 : 0))
				{
					x += step;
					k++;
					column(x);
				}
			}
			column(cx);
			var dir:Int = travelSign(samples, i, 0);
			if (groundAfter) extend(dir, 0);
			if (groundBefore) extend(-dir, 0);
			// un nivel en medio del puente: el pilar de debajo, entero aunque el otro lado no este abierto (Overhead; el, 27/12/2026)
			if (bridgeEnds != null)
			{
				if (i == last && bridgeEnds[1]) extend(dir, 0);
				if (i == 0 && bridgeEnds[0]) extend(-dir, 0);
			}
			// donde el camino sigue en vertical por el puente, se alarga por encima del vertical
			for (side in [-1, 1])
			{
				var j:Int = i + side;
				if (j < 0 || j > last || !bridge[j] || bridgeH[j]) continue;
				// hacia donde iba el tramo horizontal, pasado el giro
				var back:Int = Std.int(Math.max(0, Math.min(last, i - side * 3)));
				extend(samples[i][0] >= samples[back][0] ? 1 : -1, BRIDGE_V_HALF);
			}
			return;
		}

		var piece:openfl.display.BitmapData = bridgePixels(BRIDGE_V_IMAGE);
		if (piece == null)
		{
			addLadderSlice(circles, samples, i, i);
			return;
		}
		// bajo un tramo horizontal (en este camino o en el nodo de un extremo) no se pinta: las filas que tapa el
		// horizontal van de BRIDGE_H_HALF por encima de su linea a BRIDGE_H_HALF - 1 por debajo
		inline function underH(y:Float):Bool
		{
			var dy:Int = cy - pix(y);
			return dy >= -BRIDGE_H_HALF && dy < BRIDGE_H_HALF;
		}
		for (k in Std.int(Math.max(0, i - BRIDGE_H_HALF - 1))...Std.int(Math.min(last, i + BRIDGE_H_HALF + 1)) + 1)
			if (bridgeH[k] && underH(samples[k][1])) return;
		if (bridgeEnds != null && ((bridgeEnds[0] == true && underH(samples[0][1])) || (bridgeEnds[1] == true && underH(samples[last][1]))))
			return;
		// donde se apoya en el suelo: hasta acabar el peldano y una fila negra entera (no en un nodo del medio del
		// puente, donde lo sigue otro camino)
		var rows:Array<Int> = [cy];
		var caps:Array<Int> = [];
		function finish(step:Int)
		{
			var y:Int = cy;
			if (step > 0)
			{
				while (posMod(y, BRIDGE_V_RUNG) != BRIDGE_V_RUNG - 1)
				{
					y++;
					rows.push(y);
				}
				caps.push(y);
			}
			else
			{
				while (posMod(y, BRIDGE_V_RUNG) != 0)
				{
					y--;
					rows.push(y);
				}
				rows.push(y - 1);
				caps.push(y - 1);
			}
		}
		var dirY:Int = travelSign(samples, i, 1);
		if (groundAfter) finish(dirY);
		if (groundBefore) finish(-dirY);
		for (y in rows)
		{
			var cap:Bool = caps.contains(y);
			for (col in 0...piece.width)
			{
				var color:Int = cap ? FlxColor.BLACK : piece.getPixel32(col, posMod(y, piece.height));
				if ((color >>> 24) < 0x80) continue;
				circles.push({x: cx - BRIDGE_V_HALF + col + 0.5, y: y + 0.5, r: 0.5, color: color});
			}
		}
	}

	/**
	 * Una fila de escalera de SMW en la muestra `i` (07/12/2026): en una pared marron, la de largueros y peldanos; en
	 * una de piedra gris, agarres a un lado y a otro. Van centrados en el tramo (el mismo hueco arriba y abajo) y solo
	 * enteros. Una escalera que cruza de lado (rara) o sin las imagenes: la de antes.
	 */
	static function addClimbSlice(circles:Array<RoadCircle>, samples:Array<Array<Float>>, i:Int, step:Int, run:ClimbRun, ?style:OverworldRoadStyle)
	{
		var piece:openfl.display.BitmapData = run == null || !run.vertical ? null
			: (run.stone ? stylePiece(style == null ? null : style.holds, HOLDS_IMAGE) : bridgePixels(LADDER_IMAGE));
		if (piece == null)
		{
			addLadderSlice(circles, samples, i, step);
			return;
		}
		var cx:Int = pix(samples[i][0]);
		var cy:Int = pix(samples[i][1]);
		var s:Int = cy - run.lo;
		var length:Int = run.hi - run.lo + 1;
		// peldanos (4 filas, cada 8) o agarres (3 filas, cada 4, uno a cada lado) centrados en el tramo: el mismo hueco
		// arriba y abajo (07/12/2026, su maqueta), al menos una fila
		var part:Int = run.stone ? 3 : 4;
		var unit:Int = run.stone ? 4 : 8;
		var gap:Int = unit - part;
		var count:Int = Std.int(Math.max(0, Math.floor((length - 2 + gap) / unit)));
		// los agarres van siempre por parejas (13/12/2026, el usuario): si el ultimo queda suelto, se pone el que le falta
		// aunque llegue hasta el borde de la pared y, si ni asi cabe, se quita (salvo que sea el unico)
		if (run.stone && count % 2 == 1) count += ((count + 1) * unit - gap <= length || count == 1) ? 1 : -1;
		var top:Int = Std.int(Math.floor((length - (count * unit - gap)) / 2));
		var k:Int = s - top;
		var inPart:Bool = k >= 0 && k < count * unit - gap && posMod(k, unit) < part;
		// fila de la pieza: peldano 0-3 y hueco 4-7; agarre izquierdo 0-2, derecho 4-6 y huecos 3 y 7
		var row:Int = !inPart ? (run.stone ? 3 : 4) : (run.stone ? (Std.int(k / unit) % 2) * 4 + posMod(k, unit) : posMod(k, unit));
		var half:Int = Std.int(piece.width / 2);
		for (col in 0...piece.width)
		{
			var color:Int = piece.getPixel32(col, row);
			if ((color >>> 24) < 0x80) continue;
			circles.push({x: cx - half + col + 0.5, y: cy + 0.5, r: 0.5, color: color});
		}
	}

	/** Una fila de la enredadera del mundo (`roads.vine`), si la lleva: casa con las de al lado por su altura en el mapa. */
	static function addVineSlice(circles:Array<RoadCircle>, sample:Array<Float>, ?style:OverworldRoadStyle)
	{
		var piece:openfl.display.BitmapData = (style == null || style.vine == null) ? null : bridgePixels(style.vine);
		if (piece == null) return;
		var left:Int = pix(sample[0]) - Std.int(piece.width / 2);
		var y:Int = pix(sample[1]);
		for (col in 0...piece.width)
		{
			var color:Int = piece.getPixel32(col, posMod(y, piece.height));
			if ((color >>> 24) >= 0x80) circles.push({x: left + col + 0.5, y: y + 0.5, r: 0.5, color: color});
		}
	}

	/**
	 * Una fila de escalera (o de puente) en la muestra `i`: dos largueros negros con su marron y, cada
	 * LADDER_PERIOD px, un peldano (raya negra, beis y sombra), como la escalera del mundo 1. Va de lado
	 * si el camino va mas en horizontal (un puente).
	 */
	static function addLadderSlice(circles:Array<RoadCircle>, samples:Array<Array<Float>>, i:Int, step:Int)
	{
		var a:Array<Float> = samples[i > 0 ? i - 1 : i];
		var b:Array<Float> = samples[i < samples.length - 1 ? i + 1 : i];
		var across:Bool = Math.abs(b[0] - a[0]) > Math.abs(b[1] - a[1]); // camino en horizontal: puente
		var cx:Int = Math.floor(samples[i][0]);
		var cy:Int = Math.floor(samples[i][1]);
		function px(offset:Int, color:FlxColor)
		{
			var x:Int = across ? cx : cx + offset;
			var y:Int = across ? cy + offset : cy;
			circles.push({x: x + 0.5, y: y + 0.5, r: 0.5, color: color});
		}
		px(-7, LADDER_DARK);
		px(-6, LADDER_RAIL);
		px(5, LADDER_RAIL);
		px(6, LADDER_DARK);
		var rung:Null<FlxColor> = switch (step % LADDER_PERIOD)
		{
			case 2: LADDER_DARK;
			case 3: LADDER_RUNG;
			case 4: LADDER_SHADE;
			default: null;
		}
		if (rung != null) for (offset in -5...5) px(offset, rung);
	}

	/** Los colores del arcoiris de la Star Road de Mario's Madness, de un borde al otro (2 px cada uno) y su sombra. */
	static final RAINBOW_COLORS:Array<FlxColor> = [0xFFFF2626, 0xFFFF2626, 0xFFF8D800, 0xFFF8D800, 0xFF00C800, 0xFF00C800, 0xFF00D8F8, 0xFF00D8F8];
	static inline final RAINBOW_SHADOW:FlxColor = 0xFF8078D0;

	/** Una fila del arcoiris en la muestra `i`: rojo, amarillo, verde y cian de lado a lado, y la sombra debajo. */
	static function addRainbowSlice(circles:Array<RoadCircle>, samples:Array<Array<Float>>, i:Int)
	{
		var a:Array<Float> = samples[i > 0 ? i - 1 : i];
		var b:Array<Float> = samples[i < samples.length - 1 ? i + 1 : i];
		var across:Bool = Math.abs(b[0] - a[0]) > Math.abs(b[1] - a[1]); // en horizontal: franjas una encima de otra
		var cx:Int = Math.floor(samples[i][0]);
		var cy:Int = Math.floor(samples[i][1]);
		for (k in 0...RAINBOW_COLORS.length + 1)
		{
			var offset:Int = k - 4;
			var color:FlxColor = k < RAINBOW_COLORS.length ? RAINBOW_COLORS[k] : RAINBOW_SHADOW;
			var x:Int = across ? cx : cx + offset;
			var y:Int = across ? cy + offset : cy;
			circles.push({x: x + 0.5, y: y + 0.5, r: 0.5, color: color});
		}
	}

	/** Pinta circulos pixelados en un sprite del tamano justo (los de `mask`, solo sobre el suelo de `terrain`). */
	static function drawRoadPiece(circles:Array<RoadCircle>, ?terrain:OverworldTerrain):RoadPiece
	{
		var minX:Float = Math.POSITIVE_INFINITY;
		var minY:Float = Math.POSITIVE_INFINITY;
		var maxX:Float = Math.NEGATIVE_INFINITY;
		var maxY:Float = Math.NEGATIVE_INFINITY;
		for (c in circles)
		{
			minX = Math.min(minX, Math.floor(c.x - c.r));
			minY = Math.min(minY, Math.floor(c.y - c.r));
			maxX = Math.max(maxX, Math.ceil(c.x + c.r));
			maxY = Math.max(maxY, Math.ceil(c.y + c.r));
		}
		var width:Int = Std.int(maxX - minX) + 1;
		var height:Int = Std.int(maxY - minY) + 1;
		var bitmap:openfl.display.BitmapData = new openfl.display.BitmapData(width, height, true, 0);
		bitmap.lock();
		// primero lo de abajo y despues lo marcado `over` (el puente horizontal tapa al vertical en las esquinas)
		var ordered:Array<RoadCircle> = [for (c in circles) if (c.over != true) c];
		for (c in circles) if (c.over == true) ordered.push(c);
		for (c in ordered)
		{
			// circulo pixelado: los pixeles cuyo centro cae dentro del radio
			var cx:Float = c.x - minX;
			var cy:Float = c.y - minY;
			var r:Float = c.r;
			var color:FlxColor = c.color;
			var masked:Bool = c.mask == true && terrain != null;
			for (py in Std.int(Math.floor(cy - r))...Std.int(Math.ceil(cy + r)) + 1)
				for (px in Std.int(Math.floor(cx - r))...Std.int(Math.ceil(cx + r)) + 1)
				{
					var dx:Float = px + 0.5 - cx;
					var dy:Float = py + 0.5 - cy;
					if (dx * dx + dy * dy > r * r || px < 0 || py < 0 || px >= width || py >= height) continue;
					if (masked && terrain.rawAt(px + minX, py + minY) != OverworldTerrain.GROUND) continue;
					bitmap.setPixel32(px, py, color);
				}
		}
		bitmap.unlock();

		var piece:RoadPiece = new RoadPiece(minX, minY);
		piece.loadGraphic(flixel.graphics.FlxGraphic.fromBitmapData(bitmap, false, null, false));
		piece.antialiasing = false;
		return piece;
	}

	/** Crea un sprite a partir de una clave de imagen y (opcionalmente) un prefijo de animacion. */
	public static function buildSprite(image:String, anim:String, fps:Int, ?loop:Bool = true, ?target:FlxSprite):FlxSprite
	{
		// `target` permite cargar la imagen en un sprite ya creado (por ejemplo un FlxBackdrop)
		var spr:FlxSprite = target != null ? target : new FlxSprite();
		spr.antialiasing = false;

		if (image == null || image.length < 1 || !OverworldData.imageExists(image))
		{
			spr.makeGraphic(16, 16, FlxColor.MAGENTA);
			return spr;
		}

		if (anim != null && anim.length > 0 && OverworldData.hasAtlas(image))
		{
			var atlas:FlxAtlasFrames = atlasFrames(image);
			spr.frames = atlas;

			// un fotograma concreto ("tile0042", lo que pinta la paleta): se coge directamente.
			// addByPrefix recorreria todos los fotogramas del atlas (2188) por cada tile.
			var exact:FlxFrame = atlas.getByName(anim);
			if (exact != null && !hasLongerName(atlas, anim)) spr.frame = exact;
			else
			{
				spr.animation.addByPrefix('idle', anim, fps > 0 ? fps : 6, loop);
				if (spr.animation.getByName('idle') != null) spr.animation.play('idle');
				else spr.loadGraphic(Paths.image(image, null, false));
			}
		}
		else spr.loadGraphic(Paths.image(image, null, false));

		spr.antialiasing = false;
		spr.updateHitbox();
		return spr;
	}

	/**
	 * Fotogramas de cada atlas, leidos una vez por pantalla (el grafico vive mientras dure la
	 * pantalla; Psych lo libera al cambiar). Paths.getSparrowAtlas comprueba el disco en cada
	 * llamada, y con miles de tiles se notaba al volver al mapa y en el editor.
	 */
	static var framesCache:Map<String, FlxAtlasFrames> = new Map<String, FlxAtlasFrames>();

	/** Olvida los atlas guardados: llamar al crear cada pantalla que use buildSprite. */
	public static function clearSpriteCache()
		framesCache.clear();

	static function atlasFrames(image:String):FlxAtlasFrames
	{
		// PlayState libera las imagenes del mapa al empezar cada cancion. Una imagen destruida
		// conserva su `bitmap` (flixel ignora el null), asi que se mira que siga registrada en
		// FlxG.bitmap con su clave y sin destruir; si no, se vuelve a cargar.
		var cached:FlxAtlasFrames = framesCache.get(image);
		if (cached != null && cached.frames != null && cached.parent != null && !cached.parent.isDestroyed
			&& cached.parent.key != null && FlxG.bitmap.get(cached.parent.key) == cached.parent)
			return cached;

		var atlas:FlxAtlasFrames = Paths.getSparrowAtlas(image, null, false); // con sus pixeles: terreno y bodyBottom
		framesCache.set(image, atlas);
		return atlas;
	}

	/** Hay otro fotograma cuyo nombre empieza por `name` (entonces `name` es un prefijo, no un tile suelto). */
	static function hasLongerName(atlas:FlxAtlasFrames, name:String):Bool
	{
		// los tiles van numerados con 4 cifras: basta con mirar si existe "name0" .. "name9"
		for (digit in 0...10)
			if (atlas.getByName(name + digit) != null) return true;
		return false;
	}

	function loadPlayerGraphic()
	{
		var key:String = worldFile.player;
		if (key == null || key.length < 1 || !OverworldData.imageExists(key))
		{
			player.makeGraphic(16, 20, FlxColor.LIME);
			return;
		}

		if (!OverworldData.hasAtlas(key))
		{
			player.loadGraphic(Paths.image(key, null, false));
			player.antialiasing = false;
			return;
		}

		player.frames = Paths.getSparrowAtlas(key, null, false); // bodyCenter lee sus pixeles
		player.antialiasing = false;

		var anims:Array<String> = OverworldData.listAnimations(key);
		addPlayerAnim('walk_down', anims, 'walk down');
		addPlayerAnim('walk_up', anims, 'walk up');
		addPlayerAnim('walk_left', anims, 'walk left');
		addPlayerAnim('walk_right', anims, 'walk right');
		addPlayerAnim('enter', anims, 'level start');
		addPlayerAnim('warp', anims, 'warp');
		// caminos para nadar (move: 'swim') y para trepar (move: 'climb')
		addPlayerAnim('swim_down', anims, 'swim down');
		addPlayerAnim('swim_up', anims, 'swim up');
		addPlayerAnim('swim_left', anims, 'swim left');
		addPlayerAnim('swim_right', anims, 'swim right');
		addPlayerAnim('enter_swim', anims, 'enter level swim');
		addPlayerAnim('climb', anims, 'climb');

		if (player.animation.getByName('walk_down') == null && anims.length > 0)
			player.animation.addByPrefix('walk_down', anims[0], BF_FPS, true);

		// un jugador sin animacion de warp propia (dead_overworld_bf): gira sobre si mismo con el
		// primer fotograma de cada direccion, que es lo que hace la de overworld_bf
		if (player.animation.getByName('warp') == null)
		{
			var spin:Array<Int> = [];
			for (dir in ['walk_down', 'walk_right', 'walk_up', 'walk_left'])
			{
				var walk = player.animation.getByName(dir);
				if (walk != null && walk.frames.length > 0) spin.push(walk.frames[0]);
			}
			if (spin.length == 4) player.animation.add('warp', spin, BF_FPS, true);
		}

		player.animation.play('walk_down');
		player.animation.pause();
		player.updateHitbox();
	}

	function addPlayerAnim(name:String, anims:Array<String>, needle:String)
	{
		var lower:String = needle.toLowerCase();
		for (anim in anims)
		{
			if (anim.toLowerCase().indexOf(lower) < 0) continue;
			player.animation.addByPrefix(name, anim, BF_FPS, true);
			return;
		}
	}

	/** Las animaciones de BF en el mapa van a 6 fps, como en Mario's Madness. */
	static inline final BF_FPS:Int = 6;

	function buildHUD()
	{
		// bandas negras a los lados del marco (la "pantalla de SNES" mide 256 px x3 = 768)
		for (bandX in [0.0, FRAME_X + FRAME_SIZE])
		{
			var band:FlxSprite = new FlxSprite(bandX, 0).makeGraphic(Std.int(FRAME_X) + 2, FlxG.height, FlxColor.BLACK);
			band.scrollFactor.set();
			band.cameras = [camHUD];
			add(band);
		}

		// el marco de SMW de Mario's Madness (warpzone/overworld_overlay): borde beige, BF arriba con "x00" y la ventana
		frame = new FlxSprite();
		frame.frames = Paths.getSparrowAtlas('overworld/overworld_overlay');
		frame.animation.addByPrefix('idle', 'overworld overlay idle', 6, true);
		frame.animation.play('idle');
		frame.antialiasing = false;
		frame.setGraphicSize(FRAME_SIZE);
		frame.updateHitbox();
		frame.setPosition(FRAME_X, FRAME_Y);
		frame.scrollFactor.set();
		frame.cameras = [camHUD];
		add(frame);

		// el nombre del nivel arriba, en negro con la fuente de SMW (screenText de WarpState)
		nameTxt = new FlxText(515, 70, 430, '', 24);
		nameTxt.setFormat(Paths.font(MAP_FONT), 24, FlxColor.BLACK, LEFT);
		nameTxt.antialiasing = false;
		nameTxt.cameras = [camHUD];
		add(nameTxt);

		// las ayudas de teclas ya no se ven (como en MM); el objeto se queda por si algo lo toca
		var backHint:String = returnToEditor ? 'BACK: back to the editor' : 'BACK: menu';
		hintTxt = new FlxText(0, 0, 10, 'ACCEPT: enter    $backHint    R twice: reset this world and its subworlds', 14);
		hintTxt.visible = false;

		// abajo en el borde del marco, pequenos y en negro (MM no los tiene): a la izquierda, el nombre del mundo
		// (13/12/2026, los que eligio el usuario) y, a la derecha, el progreso y los secretos
		var worldName:String = worldFile.displayName != null ? worldFile.displayName : '';
		var nameWidth:Float = worldName.length > 0 ? addBorderText(worldName.toUpperCase(), LEFT) : 0;
		var parts:Array<String> = [];
		var count:Array<Int> = OverworldData.levelCount(curWorld, worldFile, parentWorlds());
		if (count[1] > 0) parts.push('CLEARED ${count[0]}/${count[1]}');
		var secrets:Array<Int> = OverworldData.secretCount(curWorld, worldFile);
		if (secrets[1] > 0) parts.push('SECRETS ${secrets[0]}/${secrets[1]}');
		// con un nombre de mundo largo no caben las dos cuentas (W1): se queda la de niveles
		if (parts.length > 0) addBorderText(parts.join('   '), RIGHT, nameWidth, parts[0]);

		updateNameText();
		startNewStars();
		add(eventsHud = new FlxGroup());
	}

	// ------------------------------------------------------------------ estrellas del nivel (19/12/2026, peticion del usuario)
	static inline final STAR_STEP:Float = 36;
	/** Lo que tienen entre el nombre y sus estrellas, desde donde empieza el nombre hasta el borde del papel. */
	static inline final NAME_ROOM:Float = 505;
	static inline final STAR_POP_TIME:Float = 0.4;
	var starSprites:Array<FlxSprite> = [];
	/** Las que se acaban de sacar: se llenan de una en una al volver al mapa, antes de abrirse los caminos. */
	var poppingStars:Array<FlxSprite> = [];
	var starTimer:Float = 0;

	/** Las estrellas del nodo en el que esta BF, llenas o vacias, detras de su nombre. */
	function updateStars(node:OverworldNodeFile)
	{
		for (star in starSprites)
		{
			FlxTween.cancelTweensOf(star);
			FlxTween.cancelTweensOf(star.scale);
			remove(star, true);
			star.destroy();
		}
		starSprites = [];
		poppingStars = [];
		if (node == null || !OverworldData.isUnlocked(curWorld, worldFile, node)) return;

		var x:Float = Math.round(nameTxt.x + nameTxt.textField.textWidth + 14);
		for (mission in OverworldData.stars(node))
		{
			var full:Bool = OverworldData.hasStar(curWorld, node, mission);
			var pop:Bool = full && newStars.contains(OverworldData.starName(mission)) && node.id == lastLevelNode;
			var star:FlxSprite = UndertaleUI.star(x, 61, full && !pop ? 'map_full' : 'map_empty', 3);
			star.cameras = [camHUD];
			// junto al nombre y no al final de todo: asi el fundido, que va encima, tambien las tapa (19/12)
			insert(members.indexOf(nameTxt) + 1, star);
			starSprites.push(star);
			if (pop) poppingStars.push(star);
			x += STAR_STEP;
		}
	}

	/** Al volver de una cancion con estrellas nuevas: los caminos esperan a que se llenen. */
	function startNewStars()
	{
		wonStars = newStars.length > 0;
		newStars = [];
		if (poppingStars.length < 1) return;
		starTimer = (fadeOpenNext ? fadeSteps() * FADE_STEP_TIME : 0) + 0.35;
		if (revealing) revealTimer += poppingStars.length * STAR_POP_TIME + 0.3;
		if (quaking) quakeTime -= poppingStars.length * STAR_POP_TIME + 0.3;
	}

	var starSound:FlxSound = null;

	function updateNewStars(elapsed:Float)
	{
		starTimer -= elapsed;
		if (starTimer > 0) return;
		starTimer += STAR_POP_TIME;
		var star:FlxSprite = poppingStars.shift();
		UndertaleUI.setFrame(star, 'map_full');
		star.scale.set(5, 5);
		FlxTween.tween(star.scale, {x: 3, y: 3}, 0.3, {ease: FlxEase.backOut});
		if (silentStar && poppingStars.length < 1) silentStar = false;
		else
		{
			// el de entrar en un cuadro de Super Mario 64, que trajo el (27/12/2026): dura mas que una estrella, y la siguiente lo corta
			if (starSound != null) starSound.stop();
			starSound = sfx('overworld/star', 0.8);
		}
		if (poppingStars.length < 1) starSound = null;
	}

	// ------------------------------------------------------------------ el objeto de un nivel
	/** Se vuelve de sacar una estrella: si el objeto no cabe, se dice una vez. */
	var wonStars:Bool = false;
	/** El nodo en el que ya se ha mirado si espera un objeto. */
	var itemCheckedAt:String = null;

	/** Al pisar un nodo con todas sus estrellas que aun no ha dado su objeto, lo da (si cabe) y lo ensena. */
	function checkNodeItem():Bool
	{
		// su dueno ha reconocido un key item: lo que hace desde ahora
		if (backend.Shops.woken != null && !returnToEditor)
		{
			openSubState(new substates.ItemGetSubState(camHUD, backend.Shops.woken, true, false, substates.ItemGetSubState.WOKE));
			backend.Shops.woken = null;
			return true;
		}
		// un Yoshi Egg se ha abierto al ganar: su 1-Up ya esta en el inventario
		if (Items.hatched > 0 && !returnToEditor)
		{
			Items.hatched--;
			openSubState(new substates.ItemGetSubState(camHUD, Items.ONE_UP, true, false, Items.YOSHI_EGG));
			return true;
		}
		if (backend.Souls.calling != null && !returnToEditor)
		{
			var note = Lambda.find(backend.Souls.found(), entry -> entry.soul == backend.Souls.calling);
			openSubState(new substates.SoulTalkSubState(camHUD, backend.Souls.calling, note == null || !backend.BlackNotes.connected() ? null : note.says));
			backend.Souls.calling = null;
			return true;
		}
		if (itemCheckedAt == curNodeId) return false;
		itemCheckedAt = curNodeId;
		var node:OverworldNodeFile = getCurrentNode();
		if (!returnToEditor && OverworldData.waitingNote(curWorld, node))
		{
			CodesState.findNote(node.note);
			var soul = backend.Souls.note(node.note);
			if (soul != null) openSubState(new substates.SoulNoteSubState(camHUD, [soul]));
			else openSubState(new substates.ItemGetSubState(camHUD, node.note, true, true));
			return true;
		}
		var key:String = returnToEditor ? null : OverworldData.waitingKeyItem(curWorld, node);
		if (key != null)
		{
			// no ocupa sitio: se da aunque la bolsa este llena. Despues se vuelve a mirar el nodo, por si ademas da un objeto
			Items.giveKey(key);
			itemCheckedAt = null;
			openSubState(new substates.ItemGetSubState(camHUD, key, true, false, substates.ItemGetSubState.KEY));
			return true;
		}
		var item:String = returnToEditor ? null : OverworldData.waitingItem(curWorld, node);
		if (item == null) return false;
		var got:Bool = Items.giveFromNode(curWorld, node.id, item);
		if (!got && !wonStars) return false;
		wonStars = false; // una vez: si se deja el premio, abrir el inventario no vuelve a preguntarlo
		// bolsa llena: la cuadricula para elegir que tirar (o dejar el premio aqui); ella misma da el objeto si se cambia
		openSubState(new substates.ItemGetSubState(camHUD, item, got, false, null, curWorld, node.id));
		if (got && (!Main.isTestRun() || backend.BetaTester.on)) tutorialDue = substates.OverworldTutorialSubState.due(); // el de los objetos, si es el primero
		return true;
	}

	/** Un texto en el borde de abajo del marco. mario2.ttf (la del HUD de Mario's Madness): la de SMW no tiene "/". */
	/** Devuelve lo que ocupa. `taken`: lo que ya ocupa el otro lado; si no caben los dos, se escribe `short`. */
	function addBorderText(text:String, side:FlxTextAlign, taken:Float = 0, ?short:String):Float
	{
		var txt:FlxText = new FlxText(VIEW_X, VIEW_Y + VIEW_H + 14, 0, text, 16);
		txt.setFormat(Paths.font('mario2.ttf'), 16, FlxColor.BLACK, side);
		txt.antialiasing = false;
		if (short != null && taken + txt.width + 24 > VIEW_W) txt.text = short;
		if (side == RIGHT) txt.x = VIEW_X + VIEW_W - txt.width;
		txt.cameras = [camHUD];
		add(txt);
		return txt.width;
	}

	static inline final SECRET_COLOR:FlxColor = 0xFFFFD84A;

	static inline final DONE_COLOR:FlxColor = 0xFF66FF66;
	static final DONE_MARKUP:Array<FlxTextFormatMarkerPair> = [
		new FlxTextFormatMarkerPair(new FlxTextFormat(DONE_COLOR), '<g>'),
		new FlxTextFormatMarkerPair(new FlxTextFormat(SECRET_COLOR), '<y>')
	];

	// ------------------------------------------------------------- bucle
	override function update(elapsed:Float)
	{
		#if debug
		updateTestPresses(elapsed);
		#end
		if (worldFile == null)
		{
			super.update(elapsed);
			return;
		}

		if (poppingStars.length > 0) updateNewStars(elapsed);

		if (subState != null) {} // el inventario o el tutorial, encima: el mapa sigue vivo pero no se toca
		else if (exploring) updateExplore(elapsed);
		else if (bridgeFall != null)
		{
			bridgeFall.step(elapsed);
			shakeX = bridgeFall.shakeX;
			shakeY = bridgeFall.shakeY;
		}
		else if (mapEvent != null) stepEvent(elapsed);
		else if (quaking) updateQuake(elapsed);
		else if (revealing) updateReveal(elapsed);
		else if (walking) updateWalk(elapsed);
		else if (!busy && !entering)
		{
			// el aviso, cuando ya se han llenado las estrellas nuevas
			if (tutorialDue < 1) tutorialDue = castleTutorial();
			if (tutorialDue > 0 && poppingStars.length < 1) openTutorial();
			else if (walkAfterPrize != null && poppingStars.length < 1)
			{
				// puede quedar otro premio: el del huevo que se abre y el del nivel, en la misma victoria
				if (!checkNodeItem())
				{
					var pth:OverworldPathFile = walkAfterPrize;
					walkAfterPrize = null;
					walkAlong(pth, OverworldData.findNode(worldFile, curNodeId));
				}
			}
			else if (gasterDue() || steamDue() || actDue(elapsed)) {}
			else if (poppingStars.length < 1 && !checkNodeItem()) updateInput();
		}

		// mientras se revela un camino fuera de pantalla, la camara va a mirarlo
		if (camFollow != null)
		{
			if (exploring) camFollow.setPosition(exploreX, exploreY);
			else if (quaking)
			{
				// va despacio de BF a lo que esta saliendo
				var t:Float = FlxEase.sineInOut(Math.max(0, Math.min(1, quakeTime / QUAKE_ROCKS_AT)));
				camFollow.setPosition(playerX + (quakeFocus[0] - playerX) * t, playerY + (quakeFocus[1] - playerY) * t);
			}
			else if (revealFocus != null) camFollow.setPosition(revealFocus[0], revealFocus[1]);
			else if (mapEvent != null && mapEvent.focus != null) camFollow.setPosition(mapEvent.focus[0], mapEvent.focus[1]);
			else camFollow.setPosition(playerX, playerY);
		}

		super.update(elapsed);
		// BF se recoloca cada fotograma: al cambiar de animacion (llegar a un nodo, girar) el centro de su dibujo
		// sigue en el mismo punto. Antes solo se hacia andando y al pararse se quedaba con el ajuste de la animacion
		// de andar hasta volver a moverse (y entonces se recolocaba de golpe). Solo X: las salidas por tuberia y
		// estrella mueven la Y a mano.
		if (player != null && player.exists) player.x = Math.floor(playerX - bodyCenterX(player));
		for (event in eventsLeft) event.idle(elapsed);
		sortDepth();

		#if debug
		// -shot: a los 3 s (o a los de -shotat) guarda una captura del mapa en world_shot.png y cierra
		// (para revisar un mundo sin depender de capturar la ventana desde fuera). Con -walk <direccion>,
		// a los 0,5 s BF echa a andar por codigo (para ver como nada o trepa sin simular teclas).
		if (shotTimer >= 0 && Sys.args().contains('-shot'))
		{
			var args:Array<String> = Sys.args();
			shotTimer += elapsed;
			var walkArg:Int = args.indexOf('-walk');
			if (!shotWalked && shotTimer >= 0.5 && walkArg > -1 && walkArg + 1 < args.length)
			{
				shotWalked = true;
				switch (args[walkArg + 1])
				{
					case 'left': tryWalk(-1, 0);
					case 'right': tryWalk(1, 0);
					case 'up': tryWalk(0, -1);
					default: tryWalk(0, 1);
				}
			}
			// -walk: apunta la animacion de BF y lo que pisa en cada fotograma (world_shot_anims.txt al capturar)
			if ((shotWalked || args.contains('-warp')) && player != null && player.animation.curAnim != null)
				shotAnims.push('$curWorld ${Math.round(shotTimer * 1000)} ms: ${player.animation.curAnim.name} (${Math.round(playerX)},${Math.round(playerY)}) '
					+ 'terreno ${terrain != null ? terrain.kindAt(playerX, playerY) : -1} move $walkMove musica ${OverworldMusic.describe()}');
			// -warp: a los 0,5 s entra por la tuberia o la estrella donde esta BF (una vez: al llegar no vuelve)
			if (!shotWarped && shotTimer >= 0.5 && args.contains('-warp'))
			{
				shotWarped = true;
				warpTo(OverworldData.findNode(worldFile, curNodeId));
			}
			// -explore: a los 0,5 s entra en el modo explorar y lleva la camara hacia arriba (para capturarlo)
			if (!shotExplored && shotTimer >= 0.5 && args.contains('-explore'))
			{
				shotExplored = true;
				setExploring(true);
				var goal:Int = args.indexOf('-exploreto'); // -exploreto x,y (px del mapa de este mundo): va hasta ahi a la velocidad de la tecla
				if (goal > -1) exploreGoal = [for (part in args[goal + 1].split(',')) Std.parseFloat(part)];
				else exploreY -= 400;
				clampExplore();
			}
			var atArg:Int = args.indexOf('-shotat');
			var at:Float = atArg > -1 && atArg + 1 < args.length ? Std.parseFloat(args[atArg + 1]) : 3;
			if (Math.isNaN(at)) at = 3;
			// -fullmap: el mapa entero a escala 1, sin HUD, sin marco y sin BF (para ver como queda un mundo)
			var fullMap:Bool = args.contains('-fullmap');
			if (fullMap && !fullMapReady && shotTimer > at - 0.4)
			{
				fullMapReady = true;
				if (mapFilters != null)
				{
					mapFilters.kill(); // el mapa entero, sin filtro
					camGame.filters = [];
				}
				for (cam in FlxG.cameras.list) if (cam != camGame) cam.visible = false;
				player.visible = false;
				if (Main.fpsVar != null) Main.fpsVar.visible = false;
				camGame.follow(null);
				camGame.setScrollBounds(null, null, null, null);
				camGame.zoom = 1;
				camGame.setPosition(0, 0);
				shotArea = fullMapArea(args.contains('-region'));
				neighbourGroup.visible = args.contains('-region');
				camGame.setSize(Std.int(Math.ceil(shotArea[2])), Std.int(Math.ceil(shotArea[3])));
				camGame.scroll.set(shotArea[0], shotArea[1]);
			}
			if (shotTimer > at)
			{
				shotTimer = -1;
				if (shotAnims.length > 0) sys.io.File.saveContent('world_shot_anims.txt', shotAnims.join('
'));
				var bmp:openfl.display.BitmapData = new openfl.display.BitmapData(FlxG.stage.stageWidth, FlxG.stage.stageHeight, false, 0xFF000000);
				bmp.draw(FlxG.stage);
				if (fullMap)
				{
					var s:Float = FlxG.scaleMode.scale.x; // con la ventana mas grande que 1280x720, el mapa sale ampliado: abajo se deja a escala 1
					var w:Int = Std.int(Math.ceil(shotArea[2]) * s);
					var h:Int = Std.int(Math.ceil(shotArea[3]) * s);
					var crop:openfl.display.BitmapData = new openfl.display.BitmapData(w, h, false, 0xFF000000);
					crop.copyPixels(bmp, new openfl.geom.Rectangle(FlxG.game.x, FlxG.game.y, w, h), new openfl.geom.Point(0, 0));
					bmp = crop;
					if (s != 1)
					{
						bmp = new openfl.display.BitmapData(Std.int(Math.ceil(shotArea[2])), Std.int(Math.ceil(shotArea[3])), false, 0xFF000000);
						bmp.draw(crop, new openfl.geom.Matrix(1 / s, 0, 0, 1 / s), null, null, null, false);
					}
				}
				sys.io.File.saveBytes('world_shot.png', bmp.encode(bmp.rect, new openfl.display.PNGEncoderOptions()));
				// con -test-key, lo que se ha abierto en este mundo (de prueba) no se queda en la partida
				if (OverworldData.testKeys.length > 0) OverworldData.resetProgress(curWorld);
				Sys.exit(0);
			}
		}
		#end

		if (iris != null && iris.visible)
		{
			var center:Array<Float> = irisCenter();
			irisShader.setIris(center[0], center[1], irisRadius);
		}
	}

	#if debug
	var testPresses:Array<{time:Float, action:String}> = null; // -press y -inventory, lo que queda por pulsar
	var testTime:Float = 0;
	var itemFullShown:Bool = false;

	/**
	 * -shot -press "ow_inventory@1.5,ow_right@2": esas acciones cuentan como recien pulsadas en un fotograma entero, el del mapa y el
	 * de lo que tenga abierto encima, como una tecla de verdad (Controls.testPresses; no se simula ninguna). -inventory [n] es
	 * pulsar la del inventario a los 1,5 s.
	 */
	function updateTestPresses(elapsed:Float)
	{
		var args:Array<String> = Sys.args();
		if (!args.contains('-shot') && !args.contains('-practice')) return; // -practice: tools/bat/raymond-escenas.bat
		if (testPresses == null)
		{
			testPresses = [];
			if (args.contains('-inventory')) testPresses.push({time: 1.5, action: 'ow_inventory'});
			if (args.contains('-levels')) testPresses.push({time: 1.5, action: 'ow_levels'});
			if (args.contains('-map')) testPresses.push({time: 1.5, action: 'ow_map'});
			if (args.contains('-presong')) testPresses.push({time: 1.5, action: 'ow_accept'});
			var at:Int = args.indexOf('-press');
			if (at > -1 && at + 1 < args.length)
				for (part in args[at + 1].split(','))
				{
					var bits:Array<String> = part.trim().split('@');
					testPresses.push({time: Std.parseFloat(bits[1]), action: bits[0]});
				}
		}
		testTime += elapsed;
		// -soulnote <codigo>: a los 1,5 s, la nota de esa alma, como al ganarla
		var soulAt:Int = args.indexOf('-soulnote');
		if (soulAt > -1 && soulAt + 1 < args.length && !itemFullShown && testTime >= 1.5)
		{
			itemFullShown = true;
			openSubState(new substates.SoulNoteSubState(camHUD, [backend.Souls.note(args[soulAt + 1])]));
		}
		// -itemfull <objeto>: a los 1,5 s, el cuadro de un premio con la bolsa llena (hay que llenarla con -items); el nodo es de mentira
		var full:Int = args.indexOf('-itemfull');
		if (full > -1 && full + 1 < args.length && !itemFullShown && testTime >= 1.5)
		{
			itemFullShown = true;
			// un key item: el cuadro al conseguirlo o, con -woke, el de despues de ensenarselo a su dueno
			var from:String = backend.Items.keyInfo(args[full + 1]) == null ? null : args.contains('-woke') ? substates.ItemGetSubState.WOKE : substates.ItemGetSubState.KEY;
			openSubState(new substates.ItemGetSubState(camHUD, args[full + 1], from != null, false, from, curWorld, 'zz-itemfull'));
		}
		Controls.testPresses = [for (press in testPresses) if (testTime >= press.time) press.action];
		testPresses = testPresses.filter(press -> testTime < press.time);
	}

	var eventWait:Float = 0;

	/** -event <id>: BF echa a andar solo por el camino de ese evento cuando lleva un segundo en el mapa. */
	function testEvent():Bool
	{
		var entry = MapEvents.testEntry();
		if (entry == null || curWorld != entry.world) return false; // con `-event-from`, BF esta aun en el otro mundo
		FlxG.autoPause = false;
		eventWait += FlxG.elapsed;
		var isle:Bool = Sys.args().contains('-event-isle'); // el incendio de W13, de la estrella a Fate - Gotta Go
		var from:String = isle ? 'estrella' : entry.from;
		if (eventWait > 1) walkAlong(pathBetween(from, isle ? 'castillo-isla' : entry.to), OverworldData.findNode(worldFile, from));
		return true;
	}

	static var enterTimes:Int = -1; // -enter [n]: las veces que falta por entrar solo en el nodo donde esta BF
	var enterWait:Float = 0;

	/** -enter [n]: BF entra solo en su nodo cuando lleva 1,5 s parado en el mapa, n veces (al volver, otra vez). Para pruebas sin teclas. */
	function testEnter():Bool
	{
		var at:Int = Sys.args().indexOf('-enter');
		if (at < 0 || enterTimes == 0) return false;
		if (enterTimes < 0) enterTimes = Std.parseInt(Sys.args()[at + 1]) ?? 1;
		FlxG.autoPause = false;
		enterWait += FlxG.elapsed;
		if (enterWait < 1.5) return false;
		enterWait = 0;
		enterTimes--;
		enterNode();
		return true;
	}
	#end

	function updateInput()
	{
		#if debug
		if (testEnter() || testEvent() || backend.BetaTester.map(this)) return;
		#end

		// tras un revelado, cualquier tecla devuelve la camara a BF sin esperar
		if (revealFocus != null && Lambda.exists(MAP_ACTIONS, action -> controls.justPressed(action)))
			revealFocus = null;

		if (controls.justPressed('ow_back'))
		{
			sfx(SFX_BACK);
			goBack();
			return;
		}

		if (controls.justPressed('ow_explore'))
		{
			setExploring(true);
			return;
		}

		if (controls.justPressed('ow_inventory'))
		{
			itemCheckedAt = null; // si se hace sitio, el nodo puede dar ya su objeto
			openSubState(new substates.InventorySubState(camHUD));
			return;
		}

		if (controls.justPressed('ow_levels'))
		{
			openSubState(new substates.LevelListSubState(camHUD, curWorld));
			return;
		}

		if (controls.justPressed('ow_map') && substates.WorldMapSubState.has(curWorld))
		{
			openSubState(new substates.WorldMapSubState(camHUD, curWorld, curNodeId));
			return;
		}

		if (controls.justPressed('ow_accept') || (reopenMenu != null && reopenMenu == curNodeId))
		{
			enterNode();
			return;
		}

		// 21/12/2026 (el usuario): fuera el borrado del mundo con R dos veces; resetWorldProgress queda para OverworldPlaytest

		var dirX:Float = 0;
		var dirY:Float = 0;
		if (controls.justPressed('ow_left')) dirX = -1;
		else if (controls.justPressed('ow_right')) dirX = 1;
		else if (controls.justPressed('ow_up')) dirY = -1;
		else if (controls.justPressed('ow_down')) dirY = 1;

		if (dirX != 0 || dirY != 0) tryWalk(dirX, dirY);
	}

	/** Las teclas del mapa para mover a BF, entrar y volver (14/12/2026, peticion del usuario: con las suyas en Controles, no las de los menus). */
	static final MAP_ACTIONS:Array<String> = ['ow_accept', 'ow_back', 'ow_left', 'ow_right', 'ow_up', 'ow_down'];

	/**
	 * El aviso que toca ensenar (OverworldTutorialSubState, 1 a 4; 0: ninguno): el del mapa la primera vez que se entra y, desde el
	 * 20/12/2026, el de las canciones y estrellas, el de las cartas y bloques y el de los objetos, la primera vez que hacen falta.
	 */
	var tutorialDue:Int = 0;

	function openTutorial()
	{
		var set:Int = tutorialDue;
		tutorialDue = 0;
		openSubState(new substates.OverworldTutorialSubState(camHUD, set));
	}

	/** El de los castillos, al pararse en el primero que tenga danmaku. */
	function castleTutorial():Int
	{
		if (castleTold || returnToEditor || Main.isTestRun() && !backend.BetaTester.on) return 0;
		if (substates.OverworldTutorialSubState.seen(substates.OverworldTutorialSubState.CASTLES))
		{
			castleTold = true;
			return 0;
		}
		var node:OverworldNodeFile = OverworldData.findNode(worldFile, curNodeId);
		if (node == null || node.danmaku == null || node.danmaku.length < 1) return 0;
		castleTold = true;
		return substates.OverworldTutorialSubState.CASTLES;
	}

	var castleTold:Bool = false;

	/** Pruebas: -tutorial [hoja] saca el del mapa, o el de -tutorial-set <1 a 11>. */
	static function testTutorial():Int
	{
		if (!Sys.args().contains('-tutorial')) return 0;
		var at:Int = Sys.args().indexOf('-tutorial-set');
		var set:Null<Int> = at > -1 && at + 1 < Sys.args().length ? Std.parseInt(Sys.args()[at + 1]) : null;
		return set != null ? set : 1;
	}

	/**
	 * ESC nunca saca de un submundo (para eso estan los nodos 'exit'): abre el menu principal,
	 * y al salir de el se vuelve a este mismo sitio. Probando desde el editor, vuelve al editor.
	 */
	function goBack()
	{
		if (returnToEditor)
		{
			// vuelve al mundo que se estaba editando, aunque se haya pasado a otro por el camino
			var edited:String = editorWorld != null ? editorWorld : (worldStack.length > 0 ? worldStack[0][0] : curWorld);
			editorWorld = null;
			returnToEditor = false;
			worldStack = [];
			MusicBeatState.switchState(new states.editors.OverworldEditorState(edited));
			return;
		}

		menuFromMap = true;
		MusicBeatState.switchState(new MainMenuState());
	}

	/**
	 * BF ha llegado a un nodo 'exit'.
	 * - Con "Mundo destino": pasa a ese mundo de lado (una transicion, no un submundo: la pila no
	 *   cambia) y alli entra andando desde la salida que apunta de vuelta a este.
	 * - Sin destino: vuelve al mapa del que se entro a este submundo, encima de su nodo 'world'.
	 */
	function leaveWorld(exit:OverworldNodeFile)
	{
		busy = true;

		if (exit.world != null && exit.world.length > 0)
		{
			if (!OverworldData.exists(exit.world))
			{
				failExit('This way leads to another world ("${exit.world}") that does not exist yet');
				return;
			}

			arriveFrom(curWorld, exit);

			// de lado hacia un mapa de mas arriba en la cadena: lo de debajo de el ya no vale
			var ancestor:Int = stackIndexOf(exit.world);
			if (ancestor > -1) worldStack = worldStack.slice(0, ancestor);
			else
			{
				// de lado hacia un submundo de otro mapa: la pila de aqui no vale alli, y su salida
				// sin destino llevaria al castillo equivocado. Se rehace desde sus castillos.
				var parents:Array<Array<String>> = OverworldData.parentsOf(exit.world);
				var top:String = worldStack.length > 0 ? worldStack[worldStack.length - 1][0] : null;
				if (parents.length > 0 && !Lambda.exists(parents, p -> p[0] == top))
					worldStack = OverworldData.parentChain(exit.world);
			}

			var lateral:String = exit.world;
			if (OverworldRegions.same(curWorld, lateral) && exitBackOpen(curWorld, exit))
			{
				crossTo(lateral);
				return;
			}
			// punto 9 (21/12/2026): un camino que acaba en otro lugar se cruza sin iris, con un fundido de dos saltos de 0,1 s (como un
			// corte): BF llega aqui andando y sale andando alli
			leaveMusic(lateral, 0.3);
			quickFade = true;
			fadeClose(function()
			{
				curWorld = lateral;
				curNodeId = null;
				switchToMap(true);
			});
			return;
		}

		var target:Array<String> = worldStack.length > 0 ? worldStack.pop() : OverworldData.findParentWorld(curWorld);
		if (target == null)
		{
			failExit('This exit does not lead to any map:\nset its target world in the editor or make a "world" node lead here');
			return;
		}

		// se vuelve encima del castillo por el que se entro; si se llego aqui de lado desde otro
		// submundo, ese castillo lleva al otro, y la puerta correcta es la que lleva a este
		var parentFile:OverworldFile = OverworldData.loadCached(target[0]);
		var door:OverworldNodeFile = null;
		if (parentFile != null)
		{
			var entered:OverworldNodeFile = OverworldData.findNode(parentFile, target[1]);
			if (entered != null && entered.type == 'world' && entered.world == curWorld) door = entered;
			else door = Lambda.find(parentFile.nodes, n -> n.type == 'world' && n.world == curWorld);
		}

		var backNode:String = door != null ? door.id : target[1];
		leaveMusic(target[0], IRIS_CLOSE_TIME);
		irisClose(function()
		{
			curWorld = target[0];
			curNodeId = backNode;
			switchToMap();
		});
	}

	/** Como estaba todo al pasar andando a otro mundo de la misma region, para seguir igual alli (ver crossTo). */
	static var crossing:{scrollX:Float, scrollY:Float, seaFrame:Int, playerAnim:String, playerFrame:Int, time:Float} = null;

	/**
	 * Pasa andando a otro mundo de la misma region (el mapa principal), sin iris ni fundido: los dos ya se veian, asi
	 * que el mapa nuevo se abre con la camara, las olas y BF como estaban y este sigue andando por la otra mitad del camino.
	 */
	function crossTo(world:String)
	{
		var region:OverworldRegion = OverworldRegions.of(curWorld);
		var from:Array<Float> = OverworldRegions.offsetOf(region, curWorld);
		var to:Array<Float> = OverworldRegions.offsetOf(region, world);
		var anim = player.animation.curAnim;
		crossing = {
			scrollX: camGame.scroll.x + from[0] - to[0],
			scrollY: camGame.scroll.y + from[1] - to[1],
			seaFrame: (backdrop != null && backdrop.animation.curAnim != null) ? backdrop.animation.curAnim.curFrame : 0,
			playerAnim: anim == null ? '' : anim.name,
			playerFrame: anim == null ? 0 : anim.curFrame,
			time: haxe.Timer.stamp()
		};
		curWorld = world;
		curNodeId = null;
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		MusicBeatState.switchState(new OverworldState());
	}

	function failExit(message:String)
	{
		busy = false;
		sfx(SFX_WRONG);
		showError(message);
		updateNameText();

		// una salida que aun no lleva a ningun sitio (suele estar fuera de la pantalla): BF vuelve por
		// donde ha venido en vez de quedarse alli
		var here:OverworldNodeFile = OverworldData.findNode(worldFile, curNodeId);
		var back:OverworldNodeFile = OverworldData.findNode(worldFile, walkFrom);
		if (here != null && here.type == 'exit' && back != null) walkAlong(pathBetween(here.id, back.id), here);
	}

	/**
	 * Al llegar por una transicion desde `arrivingFrom`, BF aparece en la salida de este mundo que
	 * apunta de vuelta y entra andando por su camino hasta el primer nodo. Devuelve el plan
	 * [salida, nodo al que llega, linea a recorrer], o null si no hay por donde entrar (entonces
	 * BF aparece en el nodo inicial de siempre).
	 */
	function arrivalPlan():Array<Dynamic>
	{
		var from:String = arrivingFrom;
		var at:String = arrivingAt;
		arrivingFrom = null;
		arrivingAt = null;
		if (from == null) return null;

		for (door in worldFile.nodes)
		{
			if (door.type != 'exit' || door.world != from || (at != null && door.id != at) || !OverworldData.isUnlocked(curWorld, worldFile, door)) continue;

			for (pth in worldFile.paths)
			{
				if (pth.a != door.id && pth.b != door.id) continue;

				var nodeA:OverworldNodeFile = OverworldData.findNode(worldFile, pth.a);
				var nodeB:OverworldNodeFile = OverworldData.findNode(worldFile, pth.b);
				if (nodeA == null || nodeB == null || nodeA == nodeB) continue;

				var other:OverworldNodeFile = (pth.a == door.id) ? nodeB : nodeA;
				if (other.type == 'exit' || !OverworldData.isUnlocked(curWorld, worldFile, other)) continue;
				if (!OverworldData.isPathUnlocked(curWorld, worldFile, pth)) continue;

				var line:Array<Array<Float>> = buildLine(pth, nodeA, nodeB);
				if (pth.b == door.id) line.reverse();
				line.shift();
				return [door, other, line];
			}
		}
		return null;
	}


	function tryWalk(dirX:Float, dirY:Float)
	{
		var current:OverworldNodeFile = getCurrentNode();
		if (current == null) return;

		// Los caminos bloqueados estan ocultos, asi que no pueden quitarle la direccion a uno
		// visible: primero se busca entre los accesibles y solo si no hay ninguno suena el cancel.
		var bestLine:Array<Array<Float>> = null;
		var bestTarget:OverworldNodeFile = null;
		var bestPath:OverworldPathFile = null;
		var bestScore:Float = MIN_DIRECTION_SCORE;
		var lockedAhead:Bool = false;
		var needAhead:OverworldNodeFile = null;

		for (pth in worldFile.paths)
		{
			if (pth.a != current.id && pth.b != current.id) continue;

			var nodeA:OverworldNodeFile = OverworldData.findNode(worldFile, pth.a);
			var nodeB:OverworldNodeFile = OverworldData.findNode(worldFile, pth.b);
			if (nodeA == null || nodeB == null || nodeA == nodeB) continue;

			var line:Array<Array<Float>> = buildLine(pth, nodeA, nodeB);
			if (pth.b == current.id) line.reverse();
			var other:OverworldNodeFile = (pth.a == current.id) ? nodeB : nodeA;

			var score:Float = directionScore(line, dirX, dirY);
			if (score <= MIN_DIRECTION_SCORE) continue;

			// un camino con condicion propia que aun no se ha abierto no se ve: es como si no estuviera
			if (!OverworldData.isPathUnlocked(curWorld, worldFile, pth)) continue;

			if (!OverworldData.isUnlocked(curWorld, worldFile, other))
			{
				lockedAhead = true;
				if (other.needLevels > 0) needAhead = other;
				continue;
			}
			if (score <= bestScore) continue;

			bestScore = score;
			bestLine = line;
			bestTarget = other;
			bestPath = pth;
		}

		if (bestLine == null)
		{
			if (lockedAhead) sfx(SFX_WRONG);
			// un nodo de "N superados": se dice cuantos faltan
			if (needAhead != null)
				showError(backend.GameLines.at('map_notice', 1, ['N' => '${needAhead.needLevels}', 'HAVE' => '${OverworldData.completedCount(curWorld, worldFile)}']));
			return;
		}

		bestLine.shift(); // el primer punto es donde ya esta el jugador
		walkFrom = current.id;
		walkQueue = bestLine;
		walkTarget = bestTarget;
		walkMove = bestPath.move;
		walkRoad = bestPath.road;
		walkPath = bestPath;
		walking = true;
		prepareEvent(bestLine);
	}

	/** Minimo parecido (producto escalar) entre la direccion pulsada y la salida del camino. */
	static inline final MIN_DIRECTION_SCORE:Float = 0.35;

	/**
	 * Cuanto se parece la salida de un camino a la direccion pulsada (1 = identica).
	 * La salida es el primer punto que de verdad se separa del nodo: un punto de curva
	 * puesto encima del propio nodo no cuenta, o el camino quedaria sin direccion.
	 */
	static function directionScore(line:Array<Array<Float>>, dirX:Float, dirY:Float):Float
	{
		var origin:Array<Float> = line[0];
		for (i in 1...line.length)
		{
			var dx:Float = line[i][0] - origin[0];
			var dy:Float = line[i][1] - origin[1];
			var length:Float = Math.sqrt(dx * dx + dy * dy);
			if (length < 1) continue;

			return (dx / length) * dirX + (dy / length) * dirY;
		}
		return -1;
	}

	function updateWalk(elapsed:Float)
	{
		var budget:Float = worldFile.walkSpeed * WALK_BOOST * walkHurry * elapsed;
		walked += budget;

		while (budget > 0 && walkQueue.length > 0)
		{
			var point:Array<Float> = walkQueue[0];
			var dx:Float = point[0] - playerX;
			var dy:Float = point[1] - playerY;
			var dist:Float = Math.sqrt(dx * dx + dy * dy);

			if (dist > 0.001) updateFacing(dx, dy);

			if (dist <= budget)
			{
				playerX = point[0];
				playerY = point[1];
				budget -= dist;
				walkQueue.shift();
			}
			else
			{
				playerX += (dx / dist) * budget;
				playerY += (dy / dist) * budget;
				budget = 0;
			}
		}

		updatePlayerPosition();
		if (fallDue())
		{
			startFall();
			return;
		}
		if (eventAhead != null)
		{
			eventAhead.approach(walked);
			if (walked >= eventAhead.at)
			{
				startEvent();
				return;
			}
		}

		if (walkQueue.length < 1)
		{
			walking = false;
			setHurry(1);
			var arrived:OverworldNodeFile = walkTarget;
			if (arrived != null) curNodeId = arrived.id;
			walkTarget = null;
			// al pasar a otro mundo (un camino que acaba en otro lugar), BF sigue andando: no se vuelve de frente (21/12/2026)
			if (arrived == null || arrived.type != 'exit' || arrived.world == null || arrived.world.length < 1) idleAnim();

			if (arrived != null && arrived.type == 'exit')
			{
				leaveWorld(arrived);
				return;
			}
			sfx(SFX_MOVE);

			savePosition();
			updateNameText();
		}
	}

	function updateFacing(dx:Float, dy:Float)
	{
		var newFacing:String = facing;
		if (Math.abs(dx) >= Math.abs(dy)) newFacing = dx < 0 ? 'left' : 'right';
		else newFacing = dy < 0 ? 'up' : 'down';

		facing = newFacing;
		playAnim(moveAnim());
	}

	/**
	 * La animacion de ir por el camino actual: trepa en uno de 'climb' y, en uno de 'swim', nada
	 * donde no hay suelo debajo (y anda en lo que pisa de tierra), como BF en los mapas de Mario's
	 * Madness. Si el sprite no trae esa animacion, anda.
	 */
	function moveAnim():String
	{
		if (walkMove == 'climb' && player.animation.getByName('climb') != null) return 'climb';
		// por una carretera, segun lo que pisa: trepa por la escalera del acantilado y nada en el agua
		if (walkRoad && terrain != null && !terrain.empty)
		{
			var kind:Int = terrain.kindAt(playerX, playerY);
			// trepa solo por la escalera del acantilado; por un puente (de SMW o de tablones) anda, como por el suelo
			if (onBridgeAt(playerX, playerY)) return 'walk_$facing';
			if ((kind == OverworldTerrain.CLIFF || kind == OverworldTerrain.VINE) && player.animation.getByName('climb') != null) return 'climb';
			if (kind == OverworldTerrain.NONE && walkMove == 'swim' && player.animation.getByName('swim_$facing') != null) return 'swim_$facing';
			return 'walk_$facing';
		}
		if (walkMove == 'swim' && player.animation.getByName('swim_$facing') != null && !isLandAt(playerX, playerY)) return 'swim_$facing';
		return 'walk_$facing';
	}

	/**
	 * Hay suelo en ese punto si algun decorado de detras (los tiles del terreno) tiene ahi un pixel
	 * visible. Lo transparente es el fondo: el mar.
	 */
	function isLandAt(x:Float, y:Float):Bool
	{
		// con terreno de tiles: el suelo y el acantilado son tierra (los decorados no cuentan)
		if (terrain != null && !terrain.empty) return terrain.kindAt(x, y) != OverworldTerrain.NONE;
		if (spritesBack == null) return true;
		var point:FlxPoint = FlxPoint.get(x, y);
		var land:Bool = false;
		for (spr in spritesBack.members)
		{
			if (spr == null || !spr.visible || !spr.overlapsPoint(point)) continue;
			if (spr.pixelsOverlapPoint(point, 0x80, camGame))
			{
				land = true;
				break;
			}
		}
		point.put();
		return land;
	}

	/** BF echa a andar solo por un camino, desde `from` hasta su otro extremo. */
	function walkAlong(pth:OverworldPathFile, from:OverworldNodeFile):Bool
	{
		if (pth == null || from == null || walking) return false;
		var nodeA:OverworldNodeFile = OverworldData.findNode(worldFile, pth.a);
		var nodeB:OverworldNodeFile = OverworldData.findNode(worldFile, pth.b);
		if (nodeA == null || nodeB == null) return false;

		var line:Array<Array<Float>> = buildLine(pth, nodeA, nodeB);
		if (pth.b == from.id) line.reverse();
		line.shift(); // el primer punto es donde ya esta el jugador
		walkFrom = from.id;
		walkQueue = line;
		walkTarget = (pth.a == from.id) ? nodeB : nodeA;
		walkMove = pth.move;
		walkRoad = pth.road;
		walkPath = pth;
		walking = true;
		prepareEvent(line);
		return true;
	}

	/** El camino que une dos nodos, si lo hay. */
	function pathBetween(a:String, b:String):OverworldPathFile
	{
		if (a == null || b == null) return null;
		for (pth in worldFile.paths)
			if ((pth.a == a && pth.b == b) || (pth.a == b && pth.b == a)) return pth;
		return null;
	}

	/** BF esta en el agua: en un nodo al que se llega nadando y que no tiene suelo debajo. */
	function inWater(node:OverworldNodeFile):Bool
	{
		if (node == null) return false;
		// sobre un puente no hay agua para BF aunque no haya suelo debajo (Cat Patella, 21/12/2026)
		if (onBridgeAt(node.x, node.y) || nodeOnBridgeH(worldFile, node, terrain)) return false;
		for (pth in worldFile.paths)
			if ((pth.a == node.id || pth.b == node.id) && pth.move == 'swim') return !isLandAt(node.x, node.y);
		return false;
	}

	/** La animacion de entrar a un nivel (o a una tuberia): nadando si el nodo esta en el agua. */
	function enterAnim():String
	{
		var node:OverworldNodeFile = OverworldData.findNode(worldFile, curNodeId);
		return (inWater(node) && player.animation.getByName('enter_swim') != null) ? 'enter_swim' : 'enter';
	}

	function playAnim(name:String)
	{
		if (player.animation.getByName(name) == null) return;
		player.animation.play(name);
		player.animation.resume();
	}

	/**
	 * Parado en un nodo, BF mira a camara y camina en el sitio, como Mario en el mapa de SMW (o nada en
	 * el sitio, si el nodo esta en el agua).
	 */
	function idleAnim()
	{
		facing = 'down';
		var node:OverworldNodeFile = OverworldData.findNode(worldFile, curNodeId);
		playAnim((inWater(node) && player.animation.getByName('swim_down') != null) ? 'swim_down' : 'walk_down');
	}

	function updatePlayerPosition()
	{
		// el dibujo de BF no esta centrado en su fotograma de 25 px (va 0,5-2 px a la derecha segun la animacion):
		// se centra lo que se ve, no el recuadro, y en pixeles enteros como los nodos (05/12/2026)
		player.setPosition(Math.floor(playerX - bodyCenterX(player)), playerY - player.height + 4);
	}

	static var bodyCenterCache:Map<String, Float> = new Map<String, Float>();

	/**
	 * Centro (en pixeles del fotograma, ya escalado) de lo opaco de la animacion que lleva el sprite: el de todos
	 * sus fotogramas juntos, asi no tiembla al cambiar de fotograma. Sin animacion, la mitad del fotograma.
	 * `vertical` = el centro en Y en vez de en X. Lo usa tambien el minijuego danmaku.
	 */
	public static function bodyCenterX(spr:FlxSprite):Float return bodyCenter(spr, false);

	public static function bodyCenterY(spr:FlxSprite):Float return bodyCenter(spr, true);

	static function bodyCenter(spr:FlxSprite, vertical:Bool):Float
	{
		var anim = spr.animation.curAnim;
		var half:Float = vertical ? spr.height * 0.5 : spr.width * 0.5;
		if (anim == null || spr.frames == null || spr.frame == null || spr.frame.parent == null) return half;
		var key:String = spr.frame.parent.key + ':' + anim.name + ':' + spr.flipX + ':' + spr.flipY + ':' + vertical;
		if (bodyCenterCache.exists(key)) return bodyCenterCache.get(key);

		var minV:Float = 99999;
		var maxV:Float = -99999;
		for (index in anim.frames)
		{
			var frame:flixel.graphics.frames.FlxFrame = spr.frames.frames[index];
			if (frame == null || frame.parent == null || frame.parent.bitmap == null || frame.parent.bitmap.image == null) continue;
			var bmp:openfl.display.BitmapData = frame.parent.bitmap;
			var fx:Int = Std.int(frame.frame.x);
			var fy:Int = Std.int(frame.frame.y);
			for (py in 0...Std.int(frame.frame.height))
				for (px in 0...Std.int(frame.frame.width))
					if (((bmp.getPixel32(fx + px, fy + py) >>> 24) & 0xFF) >= 128)
					{
						var local:Float = vertical ? py + frame.offset.y : px + frame.offset.x;
						if (local < minV) minV = local;
						if (local + 1 > maxV) maxV = local + 1;
					}
		}
		var size:Float = vertical ? spr.frameHeight : spr.frameWidth;
		var center:Float = maxV < minV ? size * 0.5 : (minV + maxV) * 0.5;
		if (vertical ? spr.flipY : spr.flipX) center = size - center;
		center *= vertical ? spr.scale.y : spr.scale.x;
		bodyCenterCache.set(key, center);
		return center;
	}

	function getCurrentNode():OverworldNodeFile
	{
		var node:OverworldNodeFile = OverworldData.findNode(worldFile, curNodeId);
		if (node != null && OverworldData.isUnlocked(curWorld, worldFile, node)) return node;
		if (node != null && returnToEditor && curWorld == testStartWorld && node.id == testStartNode) return node;

		node = OverworldData.findNode(worldFile, worldFile.startNode);
		if (node != null && OverworldData.isUnlocked(curWorld, worldFile, node)) return node;

		// mejor no en una salida: suelen estar fuera de pantalla (y una invisible ni se ve)
		for (other in worldFile.nodes)
			if (other.type != 'exit' && OverworldData.isUnlocked(curWorld, worldFile, other)) return other;
		for (other in worldFile.nodes)
			if (OverworldData.isUnlocked(curWorld, worldFile, other)) return other;

		return null;
	}

	function updateNameText()
	{
		if (nameTxt == null) return;

		var node:OverworldNodeFile = getCurrentNode();
		if (node == null)
		{
			nameTxt.text = '';
			updateStars(null);
			return;
		}

		// BF solo pisa una salida al entrar andando por ella: su nombre confundiria ("Hacia X" viniendo de X)
		if (node.type == 'exit')
		{
			nameTxt.text = '';
			updateStars(null);
			return;
		}

		// como el screenText de Mario's Madness: solo el nombre, en mayusculas; cambia de golpe al llegar al nodo
		var text:String = backend.MapRoute.nameOf(node);
		if (!OverworldData.isUnlocked(curWorld, worldFile, node)) text = '????';
		nameTxt.text = text.toUpperCase();
		// un nombre largo (o con muchas estrellas) no cabe en la cabecera: la letra, mas pequena, y siempre en una linea (23/12/2026)
		nameTxt.wordWrap = false;
		nameTxt.size = 24;
		nameTxt.y = 70;
		var stars:Int = OverworldData.isUnlocked(curWorld, worldFile, node) ? OverworldData.stars(node).length : 0;
		if (nameTxt.textField.textWidth > 430 || nameTxt.textField.textWidth + 14 + stars * STAR_STEP > NAME_ROOM)
		{
			nameTxt.size = 16;
			nameTxt.y = 75;
		}
		updateStars(node);
	}

	// ------------------------------------------------------------- entrar
	function enterNode()
	{
		var node:OverworldNodeFile = getCurrentNode();
		reopenMenu = null;
		if (node == null) return;

		switch (node.type)
		{
			case 'world':
				if (node.world == null || node.world.length < 1 || !OverworldData.exists(node.world))
				{
					// sin sonido de error: no es un nivel (07/12/2026, el usuario)
					showError('World "${node.world}" does not exist');
					return;
				}

				busy = true;

				// Si el destino ya esta en la cadena (un nodo que vuelve a un mapa de mas arriba),
				// se vuelve a el recortando la pila: apilarlo otra vez la corrompia (el castillo
				// dejaba de superarse y R dejaba de reiniciar).
				var target:String = node.world;
				leaveMusic(target, IRIS_CLOSE_TIME);
				irisClose(function()
				{
					var ancestor:Int = stackIndexOf(target);
					if (ancestor > -1)
					{
						curNodeId = worldStack[ancestor][1];
						worldStack = worldStack.slice(0, ancestor);
					}
					else
					{
						worldStack.push([curWorld, curNodeId]);
						curNodeId = null;
					}
					curWorld = target;
					switchToMap();
				});

			case 'level':
				var card:String = OverworldData.switchCard(node);
				if (card != null)
				{
					enterPlatform(node, backend.platform.PlatformLevels.ofSwitch(card), card); // un interruptor no lleva cancion: se pulsa su boton
					return;
				}
				if (node.song == null || node.song.length < 1)
				{
					sfx(SFX_WRONG);
					showError('This level has no song assigned');
					return;
				}
				openPreSong(node);

			case 'warp':
				warpTo(node);

			case 'door':
				// sin sonido: lo que no es un nivel no suena al pulsar ENTER (07/12/2026, el usuario)
				if (!OverworldData.isCompleted(curWorld, node.id)) showError(backend.GameLines.at('map_notice'));

			case 'shop':
				enterShop(node);

			default:
				// un cruce o un punto de paso: ENTER no hace nada, ni suena
		}
	}

	/** Broken Reality o Unbeatable con una maldicion encima: Raymond le toma el alma sin cantar (backend/RaymondFinale). */
	function meetCursed(node:OverworldNodeFile)
	{
		busy = true;
		playAnim(enterAnim());
		savePosition();
		lastLevelNode = node.id;
		if (FlxG.sound.music != null && FlxG.sound.music.playing) FlxG.sound.music.fadeOut(0.7, 0);
		mosaicClose(function()
		{
			backend.RaymondFinale.fromMap = true;
			backend.RaymondFinale.open(backend.RaymondFinale.cursedScene(node));
		});
	}

	/** Tienda (con ENTER): se cierra el iris y se abre la tienda; al salir se vuelve aqui. */
	function enterShop(node:OverworldNodeFile)
	{
		if (node.shop == null || node.shop.length < 1)
		{
			// sin sonido de error: no es un nivel (07/12/2026, el usuario)
			showError('This shop node has no shop assigned');
			return;
		}
		busy = true;
		playAnim(enterAnim());
		savePosition();
		if (FlxG.sound.music != null && FlxG.sound.music.playing) FlxG.sound.music.fadeOut(0.7, 0);
		var shop:String = node.shop;
		mosaicClose(function() // como entrar a un nivel; la tienda se aclara despues desde negro
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new ShopState(shop));
		});
	}

	/** El palacio de un interruptor (con ENTER): la sala con el boton, que se pulsa con el raton (14/12/2026, peticion del usuario). */
	/** A un nivel de plataformas (PlatformState): el de un interruptor, que da su carta, o el de la entrada de un castillo. */
	function enterPlatform(node:OverworldNodeFile, level:String, ?card:String)
	{
		busy = true;
		playAnim(enterAnim());
		savePosition();
		OverworldMusic.duck(0.3, 0.7);
		mosaicClose(function()
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new PlatformState(level, curWorld, node.id, card));
		});
	}

	/** Vuelve al mapa desde una tienda o desde la pantalla de elegir del danmaku (al mismo nodo): el negro se aclara a saltos, como al volver de un nivel. */
	public static function backFromShop()
	{
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		switchToMap(true);
	}

	/**
	 * Warp (con ENTER): BF viaja al warp del otro mundo que apunta de vuelta a este (o a su nodo
	 * inicial si no hay). Es un paso de lado, no un submundo: la pila no cambia. Como en el mapa de
	 * Mario's Madness: en una estrella BF gira y sale volando (y la pantalla se funde a saltos); en
	 * una tuberia salta y se mete dentro (y se cierra el iris).
	 */
	function warpTo(node:OverworldNodeFile)
	{
		if (node.world == null || node.world.length < 1 || !OverworldData.exists(node.world))
		{
			// sin sonido de error: no es un nivel (07/12/2026, el usuario)
			showError(node.world != null && node.world.length > 0 ? 'This world does not exist yet' : 'This warp does not lead anywhere');
			return;
		}

		busy = true;
		var from:String = curWorld;
		var target:String = node.world;
		var star:Bool = OverworldData.isStarWarp(node);
		var go:Void->Void = function()
		{
			arriveFrom(from, node);
			curWorld = target;
			curNodeId = null;
			// un warp es un salto global (p. ej. al mundo central): la pila de submundos de donde
			// se venia ya no vale. Las salidas sin pila encuentran su mapa de fuera solas.
			worldStack = [];
			switchToMap(star);
		};
		if (star) starExit(go);
		else pipeExit(go);
		// se apaga mientras BF se va: acaba con la pantalla ya cerrada
		if (star) new FlxTimer().start(1.3, function(_:FlxTimer) leaveMusic(target, 1.2));
		else leaveMusic(target, 1.5);
	}

	/** Empieza a apagar la musica porque se pasa a otro mundo (si la suya es otra): alli entra la nueva poco a poco. */
	function leaveMusic(world:String, time:Float)
	{
		var file:OverworldFile = OverworldData.loadCached(world);
		if (file != null) OverworldMusic.leaveFor(objects.events.WorldFire.music(world, file.music), time);
	}

	// ------------------------------------------------------------- viajes: estrella y tuberia
	/** Como ha llegado BF por un warp ('star' o 'pipe'; null = no ha llegado por uno). */
	var warpEntrance:String = null;
	/** Mientras BF sale de su warp no se le puede mover. */
	var entering:Bool = false;
	var playerClip:flixel.math.FlxRect;

	static inline final STAR_SOUND:String = 'overworld/smw_feather_get';

	/** El sonido de la estrella (sin el archivo, el de entrar a un nivel). Las tuberias no suenan (07/12/2026, el usuario). */
	function playStarSound()
	{
		if (Paths.fileExists('sounds/$STAR_SOUND.${Paths.SOUND_EXT}', openfl.utils.AssetType.SOUND)) FlxG.sound.play(Paths.sound(STAR_SOUND));
		else sfx(SFX_ENTER);
	}

	/** Estrella (como en Mario's Madness): BF gira con el sonido de la pluma, sale volando hacia arriba y la pantalla se funde. */
	function starExit(onGone:Void->Void)
	{
		playAnim('warp');
		playStarSound();
		FlxTween.tween(player, {y: camGame.viewTop - player.height - 8}, 0.5, {startDelay: 0.5, ease: FlxEase.quadIn});
		new FlxTimer().start(2, function(_:FlxTimer) fadeClose(onGone));
	}

	/** Llegando por una estrella: BF baja girando desde lo alto y se posa en ella. */
	function starArrival()
	{
		entering = true;
		var standY:Float = player.y;
		player.y = camGame.viewTop - player.height - 8;
		player.visible = true;
		playAnim('warp');
		FlxTween.tween(player, {y: standY}, 0.6, {startDelay: 0.2, ease: FlxEase.quadOut, onComplete: function(_:FlxTween)
		{
			new FlxTimer().start(0.25, function(_:FlxTimer)
			{
				idleAnim();
				entering = false;
			});
		}});
	}

	/**
	 * La boca de la tuberia del nodo actual: la raya del borde de delante del agujero negro (a un tercio
	 * de su alto, como la de overworld/pipe). Lo que queda de BF por debajo se recorta: asi parece que se
	 * mete por el agujero y no por delante de la tuberia. Sin sprite, a la altura de los pies.
	 */
	function pipeMouthY():Float
	{
		var pipe:FlxSprite = nodeSprites.get(curNodeId);
		if (pipe == null || !pipe.visible) return player.y + player.height;
		return pipe.y + Math.round(pipe.height * PIPE_MOUTH);
	}

	/** Donde esta el borde de delante del agujero, en fraccion del alto del sprite de la tuberia. */
	static inline final PIPE_MOUTH:Float = 0.32;

	/**
	 * Tuberia (como la de vuelta de Mario's Madness): BF salta encima, cae en el agujero y se hunde en el
	 * (recortado por el borde de delante); despues se cierra el iris.
	 */
	function pipeExit(onGone:Void->Void)
	{
		playAnim('enter');
		var mouthY:Float = pipeMouthY();
		var inHoleY:Float = mouthY - player.height + 2; // de pie dentro del agujero: los pies, bajo el borde
		FlxTween.tween(player, {y: inHoleY - 8}, 0.16, {ease: FlxEase.quadOut, onComplete: function(_:FlxTween)
		{
			FlxTween.tween(player, {y: inHoleY}, 0.12, {
				ease: FlxEase.quadIn,
				onUpdate: function(_:FlxTween) clipPlayerAbove(mouthY),
				onComplete: function(_:FlxTween)
				{
					FlxTween.tween(player, {y: mouthY}, 0.5, {
						startDelay: 0.12,
						ease: FlxEase.quadIn,
						onUpdate: function(_:FlxTween) clipPlayerAbove(mouthY),
						onComplete: function(_:FlxTween)
						{
							player.visible = false;
							new FlxTimer().start(0.15, function(_:FlxTimer) irisClose(onGone));
						}
					});
				}
			});
		}});
	}

	/** Llegando por una tuberia: BF sale del agujero (recortado por su borde) y salta delante de ella. */
	function pipeArrival()
	{
		entering = true;
		var standY:Float = player.y;
		var mouthY:Float = pipeMouthY();
		var inHoleY:Float = mouthY - player.height + 2;
		player.y = mouthY;
		clipPlayerAbove(mouthY);
		player.visible = true;
		playAnim('enter');
		FlxTween.tween(player, {y: inHoleY}, 0.5, {
			ease: FlxEase.quadOut,
			onUpdate: function(_:FlxTween) clipPlayerAbove(mouthY),
			onComplete: function(_:FlxTween)
			{
				// del agujero, de un saltito, a su sitio delante de la tuberia
				FlxTween.tween(player, {y: inHoleY - 8}, 0.16, {
					startDelay: 0.1,
					ease: FlxEase.quadOut,
					onUpdate: function(_:FlxTween) clipPlayerAbove(mouthY),
					onComplete: function(_:FlxTween)
					{
						player.clipRect = null;
						FlxTween.tween(player, {y: standY}, 0.16, {ease: FlxEase.quadIn, onComplete: function(_:FlxTween)
						{
							idleAnim();
							entering = false;
						}});
					}
				});
			}
		});
	}

	/** Recorta a BF por debajo de `lineY` (la boca de la tuberia): asi parece que entra o sale de ella. */
	function clipPlayerAbove(lineY:Float)
	{
		if (playerClip == null) playerClip = flixel.math.FlxRect.get();
		var visible:Float = Math.max(0, Math.min(player.frameHeight, (lineY - player.y) / player.scale.y));
		player.clipRect = playerClip.set(0, 0, player.frameWidth, visible);
	}

	// ------------------------------------------------------------- fundido a saltos (estrellas)
	static inline final FADE_STEPS:Int = 5;
	static inline final FADE_STEP_TIME:Float = 0.1;

	var fade:FlxSprite;

	/** Cruce de un camino que acaba en otro lugar: el fundido que cierra y el que abre en el mapa nuevo son de solo dos saltos (0,2 s). */
	static var quickFade:Bool = false;
	static inline final QUICK_FADE_STEPS:Int = 2;

	/** Los saltos del fundido de ahora (5, o 2 al cruzar un camino que acaba en otro lugar). */
	static inline function fadeSteps():Int
		return quickFade ? QUICK_FADE_STEPS : FADE_STEPS;

	/** Fundido a negro en 5 saltos, como en SMW y en el mapa de Mario's Madness; despues `onDone`. */
	function fadeClose(onDone:Void->Void)
	{
		busy = true;
		fade.visible = true;
		fade.alpha = 0;
		var steps:Int = fadeSteps();
		var quick:Bool = quickFade;
		new FlxTimer().start(FADE_STEP_TIME, function(tmr:FlxTimer)
		{
			fade.alpha = tmr.elapsedLoops / steps;
			if (tmr.loopsLeft == 0)
			{
				if (quick) onDone(); // sin la pausa de despues: el corte es directo
				else new FlxTimer().start(0.12, function(_:FlxTimer) onDone());
			}
		}, steps);
	}

	function fadeOpen(?onDone:Void->Void)
	{
		busy = true;
		fade.visible = true;
		fade.alpha = 1;
		var steps:Int = fadeSteps();
		quickFade = false; // vale para este mapa y se acaba aqui
		new FlxTimer().start(FADE_STEP_TIME, function(tmr:FlxTimer)
		{
			fade.alpha = 1 - tmr.elapsedLoops / steps;
			if (tmr.loopsLeft == 0)
			{
				fade.visible = false;
				busy = false;
				if (onDone != null) onDone();
			}
		}, steps);
	}

	/** Llegando por un warp: el warp de este mundo que apunta de vuelta (su pareja), o null. */
	function warpArrival():OverworldNodeFile
	{
		var from:String = arrivingByWarp;
		if (from == null) return null;
		var at:String = arrivingAt;
		arrivingByWarp = null;
		arrivingAt = null;

		for (node in worldFile.nodes)
			if (node.type == 'warp' && node.world == from && (at == null || node.id == at) && OverworldData.isUnlocked(curWorld, worldFile, node)) return node;
		return null;
	}

	/**
	 * Apunta como se llega al otro mundo al entrar por `node` (de `from`): por la puerta de alli que hace pareja con esta
	 * (OverworldData.partnerOf), encima de ella si es un warp o andando desde ella si es una salida.
	 */
	static function arriveFrom(from:String, node:OverworldNodeFile)
	{
		var partner:OverworldNodeFile = OverworldData.partnerOf(from, node);
		var type:String = partner == null ? node.type : partner.type;
		arrivingByWarp = type == 'warp' ? from : null;
		arrivingFrom = type == 'exit' ? from : null;
		arrivingAt = partner == null ? null : partner.id;
	}

	/** El menu previo a una cancion (19/12/2026, peticion del usuario): sus datos, sus estrellas y si se juega la normal o el remix. */
	function openPreSong(node:OverworldNodeFile)
	{
		var menu:substates.PreSongSubState = null;
		menu = new substates.PreSongSubState(camHUD, curWorld, node, function(remix:Bool)
		{
			menu.close();
			if (backend.RaymondFinale.cursedAt(node)) // con una maldicion encima no se llega a cantar Broken Reality; el menu ya lo ha avisado (el, 30/12/2026)
			{
				meetCursed(node);
				return;
			}
			if (menu.raymond && remix) // se salio de su batalla a medias: vuelta a ella
			{
				lastLevelNode = node.id;
				backend.RaymondFinale.fromMap = true;
				if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.3);
				backend.RaymondFinale.open();
				return;
			}
			// el danmaku de un castillo, o su nivel de plataformas (el, 27/12/2026: el mismo orden), va antes de su cancion, solo hasta ganarlo
			var gate:String = backend.platform.PlatformLevels.pending(curWorld, node.id);
			if (menu.danmaku) startDanmaku(node); // pagado a Raymond, y ahora se quiere ganar
			else if (!remix && gate != null) enterPlatform(node, gate);
			else if (!remix && backend.DanmakuData.pendingFor(node, curWorld)) startDanmaku(node);
			else startLevel(node, remix, remix && menu.soul != null ? menu.soul.soul : null);
		});
		openSubState(menu);
	}

	/** `soul`: jugar SOUL, con esa alma (la cancion es la normal). */
	function startLevel(node:OverworldNodeFile, ?remix:Bool = false, ?soul:String)
	{
		var error:String = prepareSong(node, remix && soul == null);
		playingSoul = soul;
		if (error != null)
		{
			sfx(SFX_WRONG);
			showError(error);
			return;
		}

		busy = true;
		// sin sonido al entrar (lo pidio el usuario el 05/12/2026; el mapa nuevo de MM tampoco pone ninguno)
		playAnim(enterAnim());
		// la musica del mapa se apaga mientras se cierra la pantalla, como en Mario's Madness
		if (FlxG.sound.music != null && FlxG.sound.music.playing) FlxG.sound.music.fadeOut(0.7, 0);

		mosaicClose(function()
		{
			FlxTransitionableState.skipNextTransIn = true; // ya se ha cerrado con el mosaico y el negro
			goToSong();
		});
	}

	/**
	 * Deja lista la cancion de un nivel (semana, dificultad, chart) y apunta el nodo como el que se esta jugando.
	 * Devuelve el error si no se puede cargar. La usa tambien el minijuego del castillo (DanmakuState) al ganarlo.
	 */
	public static function prepareSong(node:OverworldNodeFile, ?remix:Bool = false):String
	{
		var songName:String = Paths.formatToSongPath(remix ? node.remix : node.song);

		WeekData.reloadWeekFiles(false);
		var weekIndex:Int = (node.week != null) ? WeekData.weeksList.indexOf(node.week) : -1;
		if (weekIndex > -1)
		{
			var week:WeekData = WeekData.weeksLoaded.get(node.week);
			PlayState.storyWeek = weekIndex;
			WeekData.setDirectoryFromWeek(week);
			Difficulty.loadFromWeek(week);
		}
		else
		{
			Mods.currentModDirectory = '';
			Difficulty.resetList();
		}

		// Esta build tiene una sola dificultad global, asi que siempre es la primera de la lista.
		Difficulty.resetList();
		var diff:Int = 0;

		try
		{
			Song.loadFromJson(Highscore.formatSong(songName, diff), songName);
		}
		catch (e:haxe.Exception)
		{
			return 'Could not load "$songName":
${e.message}';
		}

		PlayState.isStoryMode = false;
		PlayState.storyDifficulty = diff;
		fromOverworld = true;
		lastLevelNode = node.id;
		curNodeId = node.id;
		playingRemix = remix;
		playingSoul = null;
		firstPart = null;
		return null;
	}

	/** La cancion preparada es el duelo de una tienda (backend/Shops): valen la carta, los objetos y las maldiciones, pero no es de ningun nodo. */
	public static function duelStarts()
	{
		fromOverworld = true;
		lastLevelNode = null;
		playingRemix = false;
		playingSoul = null;
		firstPart = null;
	}

	/** Cambia a la cancion preparada con `prepareSong`. */
	public static function goToSong()
	{
		@:privateAccess
		if (PlayState._lastLoadedModDirectory != Mods.currentModDirectory) Paths.freeGraphicsFromMemory();

		LoadingState.prepareToSong();
		LoadingState.loadAndSwitchState(new PlayState());
		#if !SHOW_LOADING_SCREEN if (FlxG.sound.music != null) FlxG.sound.music.stop(); #end
		OverworldMusic.forget();
		FreeplayState.destroyFreeplayVocals();

		#if (MODS_ALLOWED && DISCORD_ALLOWED)
		DiscordClient.loadModRPC();
		#end
	}

	/** Castillo con danmaku pendiente: se elige jugable, se juega y, al ganarlo, su cancion. */
	function startDanmaku(node:OverworldNodeFile)
	{
		busy = true;
		lastLevelNode = node.id;
		curNodeId = node.id;
		savePosition();
		playAnim(enterAnim());
		if (FlxG.sound.music != null && FlxG.sound.music.playing) FlxG.sound.music.fadeOut(0.7, 0);
		mosaicClose(function()
		{
			FlxTransitionableState.skipNextTransIn = true;
			OverworldMusic.forget();
			MusicBeatState.switchState(new DanmakuSelectState(node.danmaku, true));
		});
	}

	// ------------------------------------------------------------- iris (transicion de SMW)
	static inline final IRIS_CLOSE_TIME:Float = 0.5;
	static inline final IRIS_OPEN_TIME:Float = 0.6;
	static inline final IRIS_MAX_RADIUS:Float = 1500; // mas que la diagonal de la pantalla

	var iris:FlxSprite;
	var irisShader:IrisShader;
	var irisRadius:Float = 0;

	function buildIris()
	{
		irisShader = new IrisShader();
		// el iris solo tapa la ventana del marco (el borde sigue a la vista, como en SMW)
		iris = new FlxSprite().makeGraphic(VIEW_W, VIEW_H, FlxColor.BLACK);
		iris.scrollFactor.set();
		iris.cameras = [camFx];
		iris.shader = irisShader;
		iris.visible = false;
		add(iris);

		fade = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		fade.scrollFactor.set();
		fade.cameras = [camHUD];
		fade.visible = false;
		add(fade);
	}

	// ------------------------------------------------------------- estilo Mario's Madness (marco, CRT, mosaico)
	/** La ventana del marco en pantalla (interior de warpzone/overworld_overlay a x3, centrado). */
	public static inline final VIEW_X:Int = 307;
	public static inline final VIEW_Y:Int = 99;
	public static inline final VIEW_W:Int = 666;
	public static inline final VIEW_H:Int = 498;
	static inline final FRAME_SIZE:Int = 768;
	static inline final FRAME_X:Float = 256;
	static inline final FRAME_Y:Float = -24;
	/** La fuente de los textos del mapa (smwWORLDS.TTF del repo de Mario's Madness). */
	public static inline final MAP_FONT:String = 'smwWORLDS.ttf';

	var camFx:FlxCamera;
	var frame:FlxSprite;
	var mosaic:MosaicShader;
	var mapFilters:objects.MapFilters;

	/**
	 * El mosaico de entrar a un nivel. Sin filtro CRT (el de MM difuminaba el pixel art; el usuario lo quito el
	 * 05/12/2026) y el mosaico solo se pone en la camara al entrar a un nivel: el resto del tiempo el mapa va sin filtros.
	 */
	function setupMapShaders()
	{
		if (!ClientPrefs.data.shaders #if debug || Sys.args().contains('-noshaders') #end) return;
		mosaic = new MosaicShader();
	}

	/**
	 * Entrar a un nivel como en Mario's Madness: mosaico de 1 a 20 en 0,7 s y fundido a negro a saltos (opaco a los
	 * 0,4 s); a los 1 s, la cancion.
	 */
	function mosaicClose(onDone:Void->Void)
	{
		busy = true;
		if (mosaic != null)
		{
			camGame.filters = [new ShaderFilter(mosaic)];
			if (mapFilters != null)
			{
				mapFilters.locked = true; // el mosaico va encima del filtro del mundo
				if (mapFilters.mapFilter() != null) camGame.filters = [mapFilters.mapFilter(), camGame.filters[0]];
			}
			FlxTween.num(1, 20, 0.7, null, function(v:Float) mosaic.setStrength(v, v));
		}
		fade.visible = true;
		fade.alpha = 0;
		new FlxTimer().start(FADE_STEP_TIME, function(tmr:FlxTimer) fade.alpha = Math.min(1, tmr.elapsedLoops * 0.25), 4);
		new FlxTimer().start(1, function(_:FlxTimer) onDone());
	}

	/** Donde esta BF en la pantalla (el centro del circulo), dentro de los bordes. */
	function irisCenter():Array<Float>
	{
		// en pixeles de la ventana (el iris va en camFx, del tamano de la ventana)
		var x:Float = (playerX - camGame.viewLeft) * camGame.zoom;
		var y:Float = (playerY - 8 - camGame.viewTop) * camGame.zoom;
		return [Math.max(0, Math.min(VIEW_W, x)), Math.max(0, Math.min(VIEW_H, y))];
	}

	/** El circulo se cierra sobre BF y despues se ejecuta `onDone` (el cambio de pantalla). */
	function irisClose(onDone:Void->Void)
	{
		busy = true;
		if (revealFocus != null)
		{
			// el circulo se cierra sobre BF: la camara tiene que estar mirandole
			revealFocus = null;
			camFollow.setPosition(playerX, playerY);
			camGame.snapToTarget();
		}
		iris.visible = true;
		irisRadius = IRIS_MAX_RADIUS;
		FlxTween.num(IRIS_MAX_RADIUS, 0, IRIS_CLOSE_TIME, {
			ease: FlxEase.quadIn,
			onComplete: function(_:FlxTween) new FlxTimer().start(0.12, function(_:FlxTimer) onDone())
		}, function(value:Float) irisRadius = value);
	}

	function irisOpen(?onDone:Void->Void)
	{
		busy = true;
		iris.visible = true;
		irisRadius = 0;
		FlxTween.num(0, IRIS_MAX_RADIUS, IRIS_OPEN_TIME, {
			ease: FlxEase.quadOut,
			startDelay: 0.1,
			onComplete: function(_:FlxTween)
			{
				iris.visible = false;
				busy = false;
				if (onDone != null) onDone();
			}
		}, function(value:Float) irisRadius = value);
	}

	/**
	 * Cambia a otro mapa sin el fundido de Psych: este se ha cerrado con el iris y el otro se abre
	 * igual (o con el fundido a saltos, si `fade`: viajando en estrella).
	 */
	static function switchToMap(?fade:Bool = false)
	{
		if (fade) fadeOpenNext = true;
		else irisOpenNext = true;
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		MusicBeatState.switchState(new OverworldState());
	}

	var errorTimer:FlxTimer;

	/** Lo que tiene que poder moverse la camara (px del mapa) para que valga la pena explorar: dos casillas. */
	static inline final EXPLORE_MIN_ROOM:Float = 16;

	/** Si el mapa es mas grande que lo que ensena la ventana. */
	function canExplore():Bool
		return mapArea[2] - camGame.width / camGame.zoom > EXPLORE_MIN_ROOM || mapArea[3] - camGame.height / camGame.zoom > EXPLORE_MIN_ROOM;

	/** Entra o sale del modo explorar. Al entrar, la camara empieza donde esta mirando ahora. */
	function setExploring(on:Bool)
	{
		// en un mundo que ya se ve entero no hay nada que explorar: la tecla no hace nada (13/12/2026, el usuario)
		if (on && !canExplore()) return;
		exploring = on;
		if (!on && mapFilters != null) mapFilters.look = null;
		if (on)
		{
			exploreX = camGame.scroll.x + camGame.width * 0.5;
			exploreY = camGame.scroll.y + camGame.height * 0.5;
			clampExplore();
			revealFocus = null;
			exploreTime = 0;
		}
		if (exploreArrows.length < 1) buildExploreArrows();
		placeExploreArrows();
		sfx(SFX_MOVE, 0.6);
	}

	/**
	 * Una flecha pixelada (blanca con contorno negro, como los textos del mapa) apuntando hacia arriba; las otras
	 * tres son la misma girada. Orden: arriba, abajo, izquierda, derecha.
	 */
	function buildExploreArrows()
	{
		var w:Int = 15;
		var h:Int = 10;
		var bmp:openfl.display.BitmapData = new openfl.display.BitmapData(w, h, true, 0);
		var white:Array<Array<Bool>> = [for (y in 0...h) [for (x in 0...w) false]];
		// la punta (un triangulo de 7 filas) y un rabito de 3 px de ancho debajo
		for (r in 0...6)
			for (x in 7 - r...8 + r) white[r + 1][x] = true;
		for (y in 7...9)
			for (x in 6...9) white[y][x] = true;
		for (y in 0...h)
			for (x in 0...w)
			{
				if (white[y][x]) bmp.setPixel32(x, y, 0xFFFFFFFF);
				else
				{
					var edge:Bool = false;
					for (d in [[1, 0], [-1, 0], [0, 1], [0, -1]])
					{
						var nx:Int = x + d[0];
						var ny:Int = y + d[1];
						if (nx >= 0 && ny >= 0 && nx < w && ny < h && white[ny][nx]) edge = true;
					}
					if (edge) bmp.setPixel32(x, y, 0xFF000000);
				}
			}
		var graphic = flixel.graphics.FlxGraphic.fromBitmapData(bmp, false, 'overworld_explore_arrow');
		for (angle in [0, 180, 270, 90])
		{
			var arrow:FlxSprite = new FlxSprite().loadGraphic(graphic);
			arrow.antialiasing = false;
			arrow.scale.set(EXPLORE_ARROW_SCALE, EXPLORE_ARROW_SCALE);
			arrow.updateHitbox();
			arrow.angle = angle;
			arrow.cameras = [camHUD];
			arrow.visible = false;
			add(arrow);
			exploreArrows.push(arrow);
		}
	}

	/** Las flechas en el centro de cada borde de la vista, con un vaiven hacia fuera; solo las de los lados a los que aun se puede ir. */
	function placeExploreArrows()
	{
		if (exploreArrows.length < 4) return;
		var bob:Float = Math.round(Math.sin(exploreTime * 6) * 1.5) * EXPLORE_ARROW_SCALE;
		var cx:Float = VIEW_X + VIEW_W * 0.5;
		var cy:Float = VIEW_Y + VIEW_H * 0.5;
		var size:Float = exploreArrows[0].width; // 15x10 escalado; girada ocupa lo mismo alrededor de su centro
		var depth:Float = exploreArrows[0].height;
		var m:Float = EXPLORE_ARROW_MARGIN;
		var centers:Array<Array<Float>> = [
			[cx, VIEW_Y + m + depth * 0.5 - bob],
			[cx, VIEW_Y + VIEW_H - m - depth * 0.5 + bob],
			[VIEW_X + m + depth * 0.5 - bob, cy],
			[VIEW_X + VIEW_W - m - depth * 0.5 + bob, cy]
		];
		var room:Array<Bool> = [
			exploreY > exploreMin[1] + 0.5, exploreY < exploreMax[1] - 0.5,
			exploreX > exploreMin[0] + 0.5, exploreX < exploreMax[0] - 0.5
		];
		for (i in 0...4)
		{
			var arrow:FlxSprite = exploreArrows[i];
			arrow.x = Math.round(centers[i][0] - size * 0.5);
			arrow.y = Math.round(centers[i][1] - depth * 0.5);
			arrow.visible = exploring && room[i];
		}
	}

	/** Las flechas mueven el punto que mira la camara, sin salirse de lo que la camara puede enseñar. */
	function updateExplore(elapsed:Float)
	{
		if (controls.justPressed('ow_explore') || controls.justPressed('ow_back'))
		{
			setExploring(false);
			return;
		}
		var step:Float = EXPLORE_SPEED * elapsed;
		if (controls.pressed('ow_left')) exploreX -= step;
		if (controls.pressed('ow_right')) exploreX += step;
		if (controls.pressed('ow_up')) exploreY -= step;
		if (controls.pressed('ow_down')) exploreY += step;
		#if debug
		if (exploreGoal != null)
		{
			exploreX += FlxMath.bound(exploreGoal[0] - exploreX, -step, step);
			exploreY += FlxMath.bound(exploreGoal[1] - exploreY, -step, step);
		}
		#end
		clampExplore();
		if (mapFilters != null) mapFilters.look = [exploreX, exploreY];
		exploreTime += elapsed;
		placeExploreArrows();
	}

	function clampExplore()
	{
		var area:Array<Float> = mapArea;
		var halfW:Float = camGame.width / camGame.zoom * 0.5;
		var halfH:Float = camGame.height / camGame.zoom * 0.5;
		// lo que puede mirar la camara (un mapa mas pequeno que la vista: solo su centro)
		exploreMin = [area[0] + halfW, area[1] + halfH];
		exploreMax = [area[0] + area[2] - halfW, area[1] + area[3] - halfH];
		if (area[2] <= halfW * 2) exploreMin[0] = exploreMax[0] = area[0] + area[2] * 0.5;
		if (area[3] <= halfH * 2) exploreMin[1] = exploreMax[1] = area[1] + area[3] * 0.5;
		exploreX = FlxMath.bound(exploreX, exploreMin[0], exploreMax[0]);
		exploreY = FlxMath.bound(exploreY, exploreMin[1], exploreMax[1]);
	}

	function showError(text:String, ?color:FlxColor = FlxColor.RED)
	{
		if (errorTxt == null)
		{
			errorTxt = new FlxText(VIEW_X, VIEW_Y + 14, VIEW_W, '', 24);
			errorTxt.setFormat(Paths.font(MAP_FONT), 24, FlxColor.RED, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			errorTxt.borderSize = 2;
			errorTxt.antialiasing = false;
			errorTxt.cameras = [camHUD];
			add(errorTxt);
		}

		errorTxt.color = color;
		errorTxt.text = text;
		errorTxt.visible = true;

		if (errorTimer != null) errorTimer.cancel();
		errorTimer = new FlxTimer().start(4, function(_:FlxTimer) if (errorTxt != null) errorTxt.visible = false);
	}
}

/** Un trozo de carretera (camino con `road`): se revela sin el saltito de los puntitos. */
class RoadPiece extends FlxSprite
{
	/** El camino del que es. */
	public var road:OverworldPathFile = null;
	/** Puente que pasa por encima de otro camino: tapa a lo que pasa por debajo (OverworldState.sortDepth). */
	public var overpass:Bool = false;
}

/** Una roca sobre un camino cerrado (OverworldState.findPathRocks): su centro, si sale del agua y el nodo que tapa. */
typedef PathRock =
{
	var x:Float;
	var y:Float;
	var water:Bool;
	var node:OverworldNodeFile;
	var nodeKey:Float;
	var sprite:FlxSprite;
	var joining:Bool; // de un mundo de al lado: su camino se abre a la vez que el de aqui
}

/** Un decorado que sale del mar en el terremoto: de donde, cuando y cuanto tarda. */
typedef QuakeRise =
{
	var sprite:FlxSprite;
	var y:Float;        // donde acaba
	var height:Int;     // lo que mide: sale entero de debajo del agua
	var start:Float;    // segundo del terremoto en que empieza a salir
	var time:Float;
	var shown:Int;      // pixeles ya fuera
}

/** Un tramo de escalera de un camino: de `lo` a `hi` (en y si es `vertical`, si no en x) y si la pared es de piedra. */
typedef ClimbRun =
{
	var lo:Int;
	var hi:Int;
	var vertical:Bool;
	var stone:Bool;
}

/** Un circulo de una carretera: centro, radio y color. */
typedef RoadCircle =
{
	var x:Float;
	var y:Float;
	var r:Float;
	var color:FlxColor;
	/** Solo se pinta sobre el suelo del terreno (la franja no se sale por el borde de la hierba). */
	@:optional var mask:Bool;
	/** Se pinta despues que el resto del trozo (el puente horizontal, por encima del vertical). */
	@:optional var over:Bool;
}
