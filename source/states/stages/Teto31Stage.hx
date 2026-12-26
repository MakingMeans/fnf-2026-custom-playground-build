package states.stages;

import backend.Cards;

/**
 * Teto the 31st (pack Vocaloid V10, W4; 23/12/2026). El escenario de las canciones de video, pero solo curan las notas largas: las cortas
 * no dan vida, y las largas la dan al empezar y mientras se aguantan. 249 de sus 408 notas son largas.
 */
@:access(states.PlayState)
class Teto31Stage extends VocaloidVideoStage
{
	/** Lo que da la cabeza de una larga y cada trozo (la barra entera es 2; una nota normal, 0,02). */
	static inline final HEAD:Float = 0.02;
	static inline final PIECE:Float = 0.011;

	override function createPost()
	{
		super.createPost();
		play.sustainsHeal = true;
		play.scarceHealing = true; // carta naranja: aqui casi no se cura, y los fallos quitan la mitad (el, 26/12/2026)
		for (note in play.unspawnNotes)
			note.hitHealth = note.isSustainNote ? PIECE : (note.tail.length > 0 ? HEAD : 0);
	}
}
