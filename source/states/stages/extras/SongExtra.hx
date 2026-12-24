package states.stages.extras;

import backend.BaseStage;
import objects.Note;

/**
 * Una mecanica propia puesta encima de una cancion portada (24/12/2026, W10 en adelante). Es un BaseStage mas: convive con el escenario de la cancion,
 * que no se toca, y recibe los mismos avisos. La crea `SongExtras.make` justo despues del escenario, cuando todavia no existen BF ni el rival: todo lo
 * que necesite flechas, notas o personajes, en `createPost`.
 * Los datos medidos en el chart (notas malas, avisos, tramos) estan en `data/song_extras.json`, que escribe tools/song_extras.py.
 */
class SongExtra extends BaseStage
{
	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	/** Donde va el corazon tachado de los tramos sin cura: a la derecha de la barra de vida que tenga la cancion. */
	function healZones(zones:Array<Array<Float>>, ?bannerY:Null<Float>):states.stages.objects.NoHealZones
	{
		// con las flechas en medio, el SICK!! y el combo salen a la izquierda: el aviso, debajo (como en Rolling Girl)
		if (bannerY == null) bannerY = play.playerStrums.length > 0 && play.playerStrums.members[0].x < 500 ? 480 : 300;
		return new states.stages.objects.NoHealZones(play, zones, 24, bannerY, play.healthBar.x + play.healthBar.width + 44, play.healthBar.y + play.healthBar.height / 2);
	}

	/** El ms de la cancion cae en uno de estos tramos. */
	static function within(ms:Float, zones:Array<Array<Float>>):Bool
	{
		for (zone in zones)
			if (ms >= zone[0] && ms < zone[1]) return true;
		return false;
	}

	/** El rival quita vida al cantar, sin matar: nunca baja de `floor` (la barra entera es 2). Lo paran la carta y el bloque azules. */
	function drain(amount:Float, floor:Float)
	{
		if (play.health > floor && !play.isDead) play.drainHealth(Math.min(amount, play.health - floor));
	}

	function playing():Bool
		return !play.isDead && !play.endingSong && !play.startingSong;

	/** Una nota buena del jugador (no las largas, ni los bloques ni las malas). */
	static function counts(note:Note):Bool
		return !note.isSustainNote && note.blockColor.length < 1 && !note.hitCausesMiss && !note.ignoreNote;
}
