package states.stages.objects;

import objects.Note;

/**
 * Las notas fantasma de Crucify (Yuri Mix) (W4; 23/12/2026): una de cada tres se vuelve transparente a mitad de camino y hay que acordarse
 * de ella. Siempre son las mismas. Con la carta o el bloque verde se ven enteras. Las largas nunca lo son.
 */
@:access(states.PlayState)
class GhostNotes
{
	/** Pixeles hasta la flecha donde empieza a borrarse y donde ya no se ve. */
	static inline final FAR:Float = 430;
	static inline final NEAR:Float = 290;
	static inline final LEFT:Float = 0.05;

	var play:PlayState;

	public function new(play:PlayState, every:Int, skip:Note->Bool)
	{
		this.play = play;
		var i:Int = 0;
		var last:Float = -1;
		for (note in play.unspawnNotes)
		{
			if (!note.mustPress || note.isSustainNote || note.tail.length > 0 || skip(note)) continue;
			if (note.strumTime - last > 1) i++; // los acordes, enteros
			last = note.strumTime;
			if (i % every == 0) note.extraData.set('ghost', true);
		}
	}

	public function update(elapsed:Float)
	{
		var seen:Bool = play.distractionsHidden();
		for (note in play.notes.members)
		{
			if (note == null || !note.exists || note.extraData.get('ghost') != true) continue;
			var strum = play.playerStrums.members[note.noteData];
			if (strum == null) continue;
			var far:Float = Math.abs(note.y - strum.y);
			note.multAlpha = seen ? 1 : FlxMath.bound((far - NEAR) / (FAR - NEAR), LEFT, 1);
		}
	}
}
