package states.stages.objects;

/**
 * Los apagones de Midnight (W7, 23/12/2026): la luz parpadea y se va; solo se ve alrededor de tus flechas (`ClosingDark`), hasta que un
 * relampago la devuelve. Los tramos los da el escenario ([desde, hasta] en ms de cancion), siempre los mismos y nunca en una rafaga densa.
 * Con la carta o el bloque verde no hay ninguno (`PlayState.distractionsHidden`, que lo mira ClosingDark). Sonidos propios (images y sounds w7).
 */
@:access(states.PlayState)
class Blackouts
{
	/** Lo que dura el parpadeo de antes, en ms. */
	static inline final FLICKER:Float = 420;

	var play:PlayState;
	var dark:ClosingDark;
	var spans:Array<Array<Float>>;
	var next:Int = 0;
	var stage:Int = 0; // del siguiente: 0 esperando, 1 parpadeando, 2 a oscuras

	public function new(play:PlayState, spans:Array<Array<Float>>)
	{
		this.play = play;
		this.spans = spans;
		dark = new ClosingDark(play);
		for (sound in ['s3k/bolt', 'mech/blackout_thunder']) Paths.sound(sound);
	}

	public function update(elapsed:Float)
	{
		var pos:Float = Conductor.songPosition;
		while (next < spans.length && pos >= spans[next][1]) // el relampago (o se ha saltado entero)
		{
			if (stage == 2 && !play.isDead) lightning();
			dark.force(0);
			stage = 0;
			next++;
		}
		if (next < spans.length && !play.startingSong && !play.isDead)
		{
			var left:Float = spans[next][0] - pos;
			if (left <= FLICKER && stage == 0) stage = 1;
			if (stage == 1)
			{
				// dos bajones de luz y se va
				dark.force(left > FLICKER * 0.72 || (left < FLICKER * 0.45 && left > FLICKER * 0.2) ? 0.6 : 0);
				if (left <= 0)
				{
					stage = 2;
					dark.force(1);
					if (!play.distractionsHidden()) FlxG.sound.play(Paths.sound('s3k/bolt'), 0.7);
				}
			}
		}
		dark.update(elapsed);
	}

	function lightning()
	{
		if (play.distractionsHidden()) return;
		FlxG.sound.play(Paths.sound('mech/blackout_thunder'), 0.75);
		if (ClientPrefs.data.flashing) play.camGame.flash(0xDDFFFFFF, 0.55, null, true); // detras de las notas
		play.camGame.shake(0.004, 0.3);
	}
}
