package states.stages;

import objects.Note;

/**
 * World is Mine (pack Vocaloid V10, W1; 23/12/2026, mecanica elegida por el usuario: docs/PLAN_W4_EN_ADELANTE.md, seccion 16; el mod no tiene
 * nada de esto): **notas con corona**. Acertar una cura el triple y fallarla quita el doble. Una de cada diez notas del jugador, mas en los
 * estribillos (`CHORUS`, medidos en su musica), y siempre las mismas en cada partida: se eligen sin azar, sumando 1/8 por nota en el
 * estribillo y 1/12 fuera, y lleva corona la que hace llegar a 1. La corona (`world-is-mine/crown`, dibujo propio) va encima de la nota.
 */
@:access(states.PlayState)
class WorldIsMineStage extends VocaloidVideoStage
{
	static final CHORUS:Array<Array<Float>> = [[65, 90], [145, 183], [207, 231]];
	static inline final POOL:Int = 12;
	static inline final CROWN_SCALE:Int = 4;

	var crowns:Array<FlxSprite>;

	override function createPost()
	{
		super.createPost();
		var heads:Array<Note> = [
			for (note in play.unspawnNotes)
				if (note.mustPress && !note.isSustainNote && !note.ignoreNote && !note.hitCausesMiss && note.blockColor.length < 1) note
		];
		heads.sort(function(a:Note, b:Note) return a.strumTime < b.strumTime ? -1 : a.strumTime > b.strumTime ? 1 : a.noteData - b.noteData);
		var sum:Float = 0;
		for (note in heads)
		{
			var t:Float = note.strumTime / 1000;
			var chorus:Bool = false;
			for (r in CHORUS) if (t >= r[0] && t < r[1]) chorus = true;
			sum += chorus ? 1 / 8 : 1 / 12;
			if (sum < 1) continue;
			sum -= 1;
			note.extraData.set('crown', true);
			note.hitHealth *= 3;
			note.missHealth *= 2;
			for (tail in note.tail)
			{
				tail.hitHealth *= 3;
				tail.missHealth *= 2;
			}
		}
		#if debug
		trace('World is Mine: ${[for (n in heads) if (n.extraData.exists('crown')) n].length} coronas de ${heads.length} notas');
		#end

		crowns = [];
		for (i in 0...POOL)
		{
			var crown:FlxSprite = new FlxSprite().loadGraphic(Paths.image('world-is-mine/crown'));
			crown.scale.set(CROWN_SCALE, CROWN_SCALE);
			crown.updateHitbox();
			crown.antialiasing = false;
			crown.scrollFactor.set();
			crown.cameras = [camHUD];
			crown.visible = false;
			play.add(crown); // encima de las notas
			crowns.push(crown);
		}
	}

	/** Despues de que PlayState haya colocado las notas. */
	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (crowns == null) return;
		var used:Int = 0;
		for (note in play.notes.members)
		{
			if (used >= crowns.length) break;
			if (note == null || !note.alive || !note.visible || note.wasGoodHit || note.isSustainNote || !note.mustPress
				|| !note.extraData.exists('crown')) continue;
			var crown:FlxSprite = crowns[used++];
			crown.visible = true;
			crown.alpha = note.alpha;
			crown.setPosition(note.x + (note.width - crown.width) / 2, note.y - crown.height * 0.45);
		}
		for (i in used...crowns.length) crowns[i].visible = false;
	}
}
