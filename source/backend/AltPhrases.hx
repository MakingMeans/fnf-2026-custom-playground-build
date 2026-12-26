package backend;

import objects.Note;

/**
 * De vez en cuando, el BF de Mario's Madness canta una frase entera con sus otras poses (las COOL de su hoja: singLEFT-alt...), en las canciones de
 * data/alt_phrases.json, que dice cada cuantas frases. Siempre las mismas: salen del chart, no del azar. Quien no tenga esas poses canta como siempre, y las
 * notas no cambian: solo el dibujo (docs/SONG_PORTS.md, «Las otras poses de BF»; pedido por el, 26/12/2026).
 */
class AltPhrases
{
	/** Un silencio de tantos pasos acaba la frase; y una que no calla se parte cada tantos. */
	static inline final REST:Float = 6;
	static inline final LONG:Float = 64;

	/** Marca las notas del jugador (con sus colas) de una de cada `n` frases. */
	public static function mark(song:String, notes:Array<Note>)
	{
		var list:Dynamic = haxe.Json.parse(Paths.getTextFromFile('data/alt_phrases.json') ?? '{}');
		var every:Null<Int> = Reflect.field(list, Paths.formatToSongPath(song));
		if (every == null || every < 2) return;

		var mine:Array<Note> = [for (note in notes) if (note.mustPress && !note.isSustainNote && !note.gfNote && !note.hitCausesMiss) note];
		mine.sort((a, b) -> a.strumTime < b.strumTime ? -1 : a.strumTime > b.strumTime ? 1 : 0);
		var phrase:Int = -1, start:Float = 0, end:Float = Math.NEGATIVE_INFINITY;
		for (note in mine)
		{
			var step:Float = Conductor.getBPMFromSeconds(note.strumTime).stepCrochet;
			if (note.strumTime - end > REST * step || note.strumTime - start > (LONG - 0.5) * step)
			{
				phrase++;
				start = note.strumTime;
			}
			end = Math.max(end, note.strumTime + note.sustainLength);
			if (phrase % every != every - 1) continue;
			note.altPhrase = true;
			for (tail in note.tail) tail.altPhrase = true;
		}
	}
}
