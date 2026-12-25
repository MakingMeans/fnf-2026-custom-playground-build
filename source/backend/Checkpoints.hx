package backend;

import states.PlayState;
import substates.RewindSubState;

/**
 * Puntos de control en una cancion muy larga (24/12/2026; el duelo de Spongephanes, Pool-Parti: docs/specs/shops.md). El escenario avisa al empezar cada
 * parte (`reach`); al reintentar tras perder, se vuelve a ella con los puntos y fallos que se llevaban y media vida por lo menos. Es lo mismo que hace la
 * jeringa de Return by Death (`RewindSubState`): se crea la partida empezando en ese segundo. Reiniciar desde la pausa empieza de cero.
 */
@:access(states.PlayState)
@:access(substates.RewindSubState)
class Checkpoints
{
	static var song:String = null;
	static var snap:RewindSnap = null;
	static var gear:RewindGear = null;
	/** Las jeringas gastadas hasta el punto: al reintentar vuelven, como los demas objetos. */
	static var used:Int = 0;

	/** Empieza una parte: aqui se volvera. `time`, en ms. Repasando pasos (se acaba de volver) no se guarda nada. */
	public static function reach(play:PlayState, time:Float)
	{
		if (play.replaying || play.isDead) return;
		var id:String = Paths.formatToSongPath(PlayState.SONG.song);
		if (song == id && snap != null && snap.time >= time) return;
		song = id;
		snap = RewindSubState.snapshot(play, time);
		snap.health = Math.max(1, snap.health);
		snap.debt = 0; // la EXP de Curse of the Indebted ya se cobra al perder
		gear = RewindSubState.gearOf(play);
		used = RewindSubState.used;
	}

	/** Se reintenta tras perder: deja la partida nueva empezando en el ultimo punto. False si no hay ninguno. */
	public static function retry():Bool
	{
		if (snap == null || PlayState.SONG == null || song != Paths.formatToSongPath(PlayState.SONG.song)) return false;
		RewindSubState.pending = snap;
		RewindSubState.gear = gear;
		RewindSubState.used = used;
		PlayState.startOnTime = Math.max(1, snap.time);
		PlayState.seenCutscene = true;
		return true;
	}

	public static function forget()
	{
		song = null;
		snap = null;
		gear = null;
	}
}
