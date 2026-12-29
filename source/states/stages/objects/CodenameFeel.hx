package states.stages.objects;

import backend.Items;
import objects.Character;
import objects.Note;

/** Lo que cambia de un mod de Codename a otro (su version del motor y lo que tocan sus guiones). */
typedef CodenameRules =
{
	/** hitWindow, en ms: hasta cuando se puede tocar tarde (antes, la mitad: earlyPressWindow 0.5). */
	var window:Float;
	/** Calificacion -> [parte de la ventana, precision]; fuera de todas, "shit". */
	var ratings:Map<String, Array<Float>>;
	/** Vida por acierto (la nota y cada trozo de su larga) y por fallo (lo mismo). */
	var heal:Float;
	var hurt:Float;
	/** earlyPressWindow: que parte de la ventana vale para tocar antes de tiempo. */
	var early:Float;
	/**
	 * Vida por soltar una larga en los mods que la cuentan como una sola nota (API_VERSION 2 o mas): se pierde entera. 0: el motor antiguo, donde se
	 * suelta y se vuelve a coger, y sus trozos valen tambien antes de tiempo (soltarla un poco pronto no es fallar).
	 */
	var drop:Float;
	/** Calificacion -> por cuanto se multiplica `heal`; null, todas curan igual. */
	var ratingHeal:Map<String, Float>;
	/** Vida que quita un "shit", que ademas cuenta como fallo y rompe el combo (1.1); 0, nada. */
	var shit:Float;
	/** Motor 0.1.0: la vuelta al reposo, solo en el pulso (y un baile en cada uno). Si no, como en Psych. */
	var beatRest:Bool;
}

/**
 * Como se siente jugar en Codename Engine y no en Psych (29/12/2026): ventanas, calificaciones, vida, notas largas, reloj, brillo de las flechas y
 * vuelta al reposo. Es lo mismo que `DustinStage.setupFeel`, con los numeros de cada mod; lo usan Gorefield y Bikini Horrors. Las tablas, en
 * docs/SONG_PORTS.md. `-oldfeel` (pruebas): como antes, para comparar.
 *
 *  - Las notas con vida propia, las flechas negras y lo de cada carta u objeto se quedan como estan.
 *  - Suyo: la larga que se deja pasar entera no cuenta, y soltarla cuenta un solo fallo (`PlayState.looseHolds`).
 *  - Gorefield es Codename 0.1.0 (15/03/2024) y Bikini Horrors, 1.1.0-rc1 con API_VERSION 3.
 *  - El reposo (0.1.0): quien ha cantado no vuelve a el hasta un pulso, y solo si ya han pasado sus pasos de espera (tryDance del motor); BF, ademas, con
 *    ninguna flecha pulsada. En Psych vuelven en cuanto pasan. Y bailan cada pulso, no cada dos.
 */
@:access(states.PlayState)
class CodenameFeel
{
	/** Para que Psych no los devuelva al reposo por su cuenta. */
	static inline final FOREVER:Float = 1000000;
	/** sing_duration de Psych = holdTime de Codename / 1.1 (los conversores). */
	static inline final HOLD_SCALE:Float = 1.1;

	/** Codename pone las filas centradas en 1/4 y 3/4 de la pantalla (x 96 y 736); Psych, 4 px antes. */
	public static inline final STRUM_SHIFT:Float = 4;

	public static var old:Bool = Sys.args().contains('-oldfeel');

	var play:PlayState;
	var rules:CodenameRules;
	var holds:Map<Character, Float> = new Map();

	public function new(play:PlayState, rules:CodenameRules)
	{
		this.play = play;
		this.rules = rules;
		// FunkinGame.switchState de Codename: lo que ha tardado en cargar no cuenta como un salto en el primer fotograma
		@:privateAccess FlxG.game._total = FlxG.game.getTicks();
		play.guitarHeroSustains = play.sustainsHeal = rules.drop > 0;
		play.looseHolds = rules.drop <= 0;
		play.musicClock = true;
		play.ratingHeal = rules.ratingHeal;
		var dial:Float = Items.count(Items.MOON_DIAL) > 0 ? Items.DIAL_WINDOW : 1;
		for (rating in play.ratingsData)
		{
			var mine:Array<Float> = rules.ratings.get(rating.name);
			if (mine == null) continue;
			rating.hitWindow = rules.window * mine[0] * dial;
			rating.ratingMod = mine[1];
		}
		for (note in play.unspawnNotes) if (note.mustPress && !note.isSustainNote) setupNote(note);
		keepWindow();
	}

	/** alpha de los chispazos del mod (alpha del XML de su chispa: "modAlpha" en el .json de images/<mod>/splashes). */
	public static function splashAlpha():Float
	{
		var skin:String = PlayState.SONG.splashSkin;
		if (skin == null || skin.length == 0) return 1;
		var text:String = Paths.getTextFromFile('images/$skin.json');
		var json:Dynamic = text != null ? (try haxe.Json.parse(text) catch (e:Dynamic) null) : null;
		return json != null && json.modAlpha != null ? json.modAlpha : 1;
	}

	/** Una nota del jugador y los trozos de su larga. */
	function setupNote(note:Note)
	{
		note.earlyHitMult *= rules.early;
		var share:Float = pieceShare(note);
		life(note, rules.heal, rules.hurt);
		for (part in note.tail)
		{
			life(part, rules.heal * share, rules.drop > 0 ? rules.drop : rules.hurt * share);
			if (rules.drop <= 0) part.earlyHitMult = rules.early;
		}
	}

	function life(note:Note, heal:Float, hurt:Float)
	{
		if (note.hitHealth == 0.02)
		{
			note.hitHealth = heal;
			if (rules.ratingHeal != null && !note.isSustainNote) note.extraData.set('judged', true);
		}
		if (note.missHealth == 0.1 && note.noteType != Note.BLACK_NOTE) note.missHealth = hurt;
	}

	/** Tras cada acierto (`goodNoteHit` del escenario): un "shit" de Codename 1.1 es tambien un fallo. No cuenta dos veces en la precision. */
	public function judged(note:Note)
	{
		if (rules.shit <= 0 || note.isSustainNote || note.rating != 'shit' || note.extraData.get('judged') != true || play.cpuControlled) return;
		var played:Int = play.totalPlayed;
		play.stageMiss(note.hitHealth < 0 ? 0 : rules.shit * play.healthLoss, 0); // una nota trampa ya ha quitado lo suyo
		play.totalPlayed = played;
		play.RecalculateRating(true);
	}

	/**
	 * En cuantos trozos parte Codename una nota larga (StrumLine.generate): con el BPM del principio aunque luego cambie, y ninguno si dura menos de
	 * tres cuartos de paso.
	 */
	static function modPieces(length:Float):Int
	{
		var step:Float = 15000 / PlayState.SONG.bpm;
		return length > step * 0.75 ? Math.ceil((length - 10) / step) : 0;
	}

	/** Cuanto vale cada trozo nuestro de esa larga en trozos del mod. */
	static function pieceShare(head:Note):Float
		return head.tail.length > 0 ? modPieces(head.sustainLength) / head.tail.length : 0;

	/** Cada fotograma: PlayState las vuelve a calcular al cambiar la velocidad de la cancion o la de las notas. */
	public function keepWindow()
		Conductor.safeZoneOffset = play.noteKillOffset = rules.window * play.playbackRate;

	/** Strum.update del motor: la flecha del rival se apaga a medio pulso de su nota. Se llama desde `opponentNoteHit`. */
	public function rivalGlow(note:Note)
	{
		var strum = play.opponentStrums.members[note.noteData % play.opponentStrums.length];
		if (strum != null) strum.resetAnim = Conductor.crochet * 0.5 / 1000 / play.playbackRate;
	}

	// ------------------------------------------------------------------ reposo
	/** Cada pulso, con los personajes que esten en escena. */
	public function beat(chars:Array<Character>)
	{
		if (!rules.beatRest) return;
		for (char in holds.keys()) if (!chars.contains(char)) holds.remove(char);
		for (char in chars)
		{
			if (char == null || !char.exists) continue;
			if (!holds.exists(char)) take(char);
			if (char.stunned || !char.getAnimationName().startsWith('sing')) continue; // lo demas ya lo hace Psych en este mismo pulso
			if (char == play.boyfriend && !play.cpuControlled && keyHeld()) continue;
			if (char.holdTimer * 1000 * play.playbackRate <= Conductor.stepCrochet * holds.get(char)) continue;
			char.dance();
			char.holdTimer = 0;
		}
	}

	public function take(char:Character)
	{
		if (char == null || holds.exists(char)) return;
		holds.set(char, char.singDuration * HOLD_SCALE);
		char.singDuration = FOREVER;
		char.danceEveryNumBeats = 1;
	}

	function keyHeld():Bool
	{
		for (key in play.keysArray) if (Controls.instance.pressed(key)) return true;
		return false;
	}
}
