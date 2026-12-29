package states.stages;

import objects.Note;
import states.stages.objects.GhostNotes;

/**
 * Bad Apple!!, el video y la version de Project Sekai (pack Vocaloid V10, W6; 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md): **notas en silueta**. En los
 * estribillos y en la mitad de los puentes, las notas pierden el color y se quedan en una sombra con borde, como los dibujos del video:
 * blancas donde el video va sobre negro y negras donde va sobre blanco. Hay que leerlas por la forma y el carril. Con la carta o el bloque
 * verde llevan su color. Dibujo: images/w6/silhouette-white y -black (tools/build_w6_w7_art.py, de las flechas de siempre).
 * Desde el 29/12/2026 (pedido por el), tambien las **notas fantasma** de Crucify (Yuri Mix), las mismas (GhostNotes): una de cada tres se borra a
 * mitad de camino. Con la carta o el bloque verde se ven enteras.
 */
@:access(states.PlayState)
class BadAppleStage extends VocaloidVideoStage
{
	/** Segundos de la primera nota en la del video. Los tramos salen de sus secciones (138 pulsos por minuto, 8 compases = 13,9 s). */
	static inline final FIRST_NOTE:Float = 1.3;
	static final WHITE:Array<Array<Float>> = [[57, 84.8], [98.7, 112.6], [140.4, 154.3], [182.1, 196]];
	static final BLACK:Array<Array<Float>> = [[154.3, 168.2]];

	var shift:Float;
	var ghosts:GhostNotes;

	override function createPost()
	{
		super.createPost();
		shift = firstNote() - FIRST_NOTE;
		for (name in ['w6/silhouette-white', 'w6/silhouette-black']) Paths.getSparrowAtlas(name);
		for (note in play.unspawnNotes)
		{
			if (!note.mustPress || note.blockColor.length > 0) continue;
			// una larga entera lleva la de su cabeza
			var skin:String = skinAt(note.isSustainNote && note.parent != null ? note.parent.strumTime : note.strumTime);
			if (skin == null) continue;
			note.extraData.set('silhouette', skin);
			if (!play.distractionsHidden()) note.texture = skin;
		}
		ghosts = new GhostNotes(play, 3, note -> note.badNote || note.blockColor.length > 0);
	}

	function skinAt(ms:Float):String
	{
		var time:Float = ms / 1000 - shift;
		for (part in WHITE) if (time >= part[0] - 0.05 && time < part[1] - 0.05) return 'w6/silhouette-white';
		for (part in BLACK) if (time >= part[0] - 0.05 && time < part[1] - 0.05) return 'w6/silhouette-black';
		return null;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (ghosts != null) ghosts.update(elapsed);
		// el bloque verde les devuelve el color mientras dura
		var hidden:Bool = play.distractionsHidden();
		for (note in play.notes.members)
		{
			if (note == null || !note.alive || !note.extraData.exists('silhouette')) continue;
			var skin:String = hidden ? '' : note.extraData.get('silhouette');
			if (note.texture == skin) continue;
			note.texture = skin;
			note.rgbShader.enabled = hidden; // la silueta va sin color; al volver, el de su carril
		}
	}
}
