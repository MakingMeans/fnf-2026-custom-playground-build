package states.stages.objects;

import objects.Note;

/**
 * Notas malas que un escenario mete entre las del jugador (23/12/2026, W8 y W9), como los cupcakes quemados de Beathoven (DDTOStage): caen por un
 * carril con sitio, no hay que tocarlas y dejarlas pasar no cuesta nada. Tocar una cuenta como fallo y quita un 15 % (o `damage`). Se pueden quitar con la carta
 * roja (`PlayState.cardIgnoresBadNote`), un bloque rojo o Cirno's 9, y las cuenta la mision 'bad'. El bot no las toca (con `-hit <tipo>`, si).
 * Son notas del jugador: no hay nada del rival que ensenar en las canciones que lo esconden.
 */
@:access(states.PlayState)
class TrapNotes
{
	/** Lo que quita tocar una (la barra entera es 2). */
	static inline final DAMAGE:Float = 0.3;

	/** `list`: ms y carril (0 a 3) de cada una. `image`: un atlas con las cuatro notas (purple0, blue0, green0 y red0). `damage`: lo que quita tocar una. */
	public static function add(play:PlayState, type:String, image:String, list:Array<Array<Int>>, damage:Float = DAMAGE):Array<Note>
	{
		var out:Array<Note> = [];
		for (data in list)
		{
			var note:Note = new Note(data[0], data[1], null);
			note.mustPress = true;
			note.scrollFactor.set();
			note.x += FlxG.width / 2;
			note.noteType = type;
			note.texture = image;
			note.rgbShader.enabled = false; // dibujo con su color: fuera de los videos de Vocaloid las flechas si llevan RGB
			note.offsetX -= (note.width - Note.swagWidth) / 2; // puede ser mayor que una flecha: centrada en su carril
			note.offsetY -= (note.height - Note.swagWidth) / 2;
			note.hitCausesMiss = true;
			note.ignoreNote = true;
			note.hitHealth = 0;
			note.missHealth = damage;
			note.lateHitMult = 0.5; // hay que darle bien para tocarla
			note.earlyHitMult = 0.5;
			note.copyAngle = false;
			note.noteSplashData.disabled = true;
			play.unspawnNotes.push(note);
			out.push(note);
		}
		play.unspawnNotes.sort(PlayState.sortByTime);
		return out;
	}

	/**
	 * Lo contrario: esas notas de BF (ms y carril, de las sueltas) pasan a ser de las que no se pueden fallar. Son las mismas, en su sitio; solo cambian
	 * el dibujo y lo que quita fallarlas (30/12/2026, Konton Boogie). Las que lleven otro tipo o un bloque «!» se quedan como estan.
	 */
	public static function turn(play:PlayState, type:String, image:String, list:Array<Array<Int>>, damage:Float):Void
	{
		for (at in list)
			for (note in play.unspawnNotes)
			{
				if (!note.mustPress || note.isSustainNote || note.noteData != at[1] || Math.abs(note.strumTime - at[0]) > 3) continue;
				if (note.noteType != '' || note.blockColor.length > 0) continue;
				note.noteType = type;
				note.texture = image;
				note.rgbShader.enabled = false;
				note.offsetX -= (note.width - Note.swagWidth) / 2;
				note.offsetY -= (note.height - Note.swagWidth) / 2;
				note.copyAngle = false;
				note.missHealth = damage;
				break;
			}
	}

	/** En esta cancion los fallos quitan `times` veces mas: los de las notas de BF y pulsar de mas. Antes de meter las notas malas, que llevan su cuenta. */
	public static function harder(play:PlayState, times:Float):Void
	{
		for (note in play.unspawnNotes) if (note.mustPress) note.missHealth *= times;
		play.pressMissDamage *= times;
	}
}
