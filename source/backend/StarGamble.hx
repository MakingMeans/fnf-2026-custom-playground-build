package backend;

import states.stages.StarGambleStage;

/**
 * Star Gamble (Petrifying Plumbers, 25/12/2026; docs/PLAN_BUGGY.md y docs/specs/songs.md): la cancion de Buggy, la mascota de Raymond que se come el star
 * power. Dos maneras de jugarla:
 *  - En la historia, en la caida del puente de W12: `begin(estrellas)`. Se empieza con las estrellas del jugador, sin cartas, objetos, maldiciones,
 *    botplay ni modificadores, y no apunta record ni logros. Se puede repetir siempre, desde la pausa o al perder (su pantalla pregunta si se rinde), con las
 *    mismas estrellas. Al ganar o rendirse llama a `onEnd` (true si se gana) y al salir desde la pausa, a `onQuit`: el estado siguiente y la partida son
 *    cosa de quien los puso. Al ganar se queda en pantalla el ultimo fotograma.
 *  - En Freeplay, con `FREE_STARS` como en el mod. Alli sale cerrada («? ? ?») hasta haberla empezado en la historia (`starGambleSeen`).
 * Se pierde con la vida o con las estrellas a cero. Lo demas (fases, robo, manos), en StarGambleStage.
 */
class StarGamble
{
	public static inline final SONG:String = 'star-gamble';
	/** Las del mod: con las que se empieza fuera de la historia. */
	public static inline final FREE_STARS:Int = 100;

	/** Se esta jugando en la historia (`begin`). Vuelve a false al acabar o salir. */
	public static var story:Bool = false;
	/** Con cuantas estrellas se empieza en la historia. */
	public static var startStars:Int = FREE_STARS;
	/** Que hacer al acabar en la historia: true, ganada; false, se ha rendido en la pantalla de ERROR. Sin el, a Freeplay. */
	public static var onEnd:Bool->Void = null;
	/** Que hacer al salir desde la pausa en la historia. Sin el, a Freeplay. */
	public static var onQuit:Void->Void = null;
	/** El escenario que hay puesto ahora, o null. */
	public static var stage:StarGambleStage = null;

	#if debug
	/** -sg-bot: la de la historia, con el bot (pruebas). */
	public static final BOT:Bool = Sys.args().contains('-sg-bot');
	#end

	/** Con cuantas se empieza esta vez. */
	public static function stars():Int
	{
		#if debug
		var args:Array<String> = Sys.args();
		var at:Int = args.indexOf('-sg-stars');
		if (at > -1 && at + 1 < args.length) return Std.parseInt(args[at + 1]);
		#end
		return story ? startStars : FREE_STARS;
	}

	/** La batalla de la historia, ya. `stars`: el star power del jugador (al menos 1). */
	public static function begin(stars:Int):Void
	{
		startStars = stars < 1 ? 1 : stars;
		story = true;
		FlxG.save.data.starGambleSeen = true;
		FlxG.save.flush();
		states.OverworldState.fromOverworld = false;
		if (!states.QuickSongState.prepare(SONG))
		{
			songOver(true); // sin la cancion no se puede perder
			return;
		}
		PlayState.chartingMode = false;
		PlayState.deathCounter = 0;
		PlayState.seenCutscene = false;
		states.LoadingState.loadAndSwitchState(new PlayState());
	}

	/** Se acabo la de la historia: lo que diga `onEnd`. */
	public static function songOver(won:Bool):Void
	{
		#if debug trace('ESTRELLAS acabada en la historia: ' + (won ? 'ganada' : 'se rinde')); #end
		var next:Bool->Void = onEnd;
		reset();
		if (next != null) next(won);
		else toFreeplay();
	}

	/** «Exit to menu» en la pausa de la historia. */
	public static function quit():Void
	{
		var next:Void->Void = onQuit;
		reset();
		if (next != null) next();
		else toFreeplay();
	}

	static function reset():Void
	{
		story = false;
		onEnd = null;
		onQuit = null;
		PlayState.deathCounter = 0;
		PlayState.seenCutscene = false;
		PlayState.changedDifficulty = false;
	}

	public static function toFreeplay():Void
	{
		MusicBeatState.switchState(new states.FreeplayState());
		FlxG.sound.playMusic(Paths.music('freakyMenu'));
	}

	/** Lo que Freeplay ensena cerrado: la cancion, hasta jugarla contra Buggy en la historia. */
	public static function lockedSongs():Array<String>
		return FlxG.save.data.starGambleSeen == true ? [] : [SONG];
}
