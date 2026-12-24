package states.stages;

/**
 * I'm Talking to You (pack Vocaloid V10, W7; 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md): **si callas, la vida baja sola**. Pasados `QUIET` segundos sin
 * acertar una nota baja un 8 % de la barra por segundo, hasta la siguiente que se acierte. Nunca mata: se para en el 5 % y, en los descansos
 * de la cancion (sin notas durante mas de `REST` segundos: de 0:33 a 0:44 y de 1:27 a 1:38), en el 45 %. La quita con `play.drainHealth`: con la carta azul no baja
 * y con su bloque cura. La barra de vida es la de VocaloidHUD; al bajar sale un aviso a su izquierda.
 */
@:access(states.PlayState)
class TalkingStage extends VocaloidVideoStage
{
	static inline final QUIET:Float = 0.45;
	/** Por segundo, de 0 a 2. */
	static inline final RATE:Float = 0.16;
	static inline final REST:Float = 1.6;
	static inline final REST_FLOOR:Float = 0.9;
	static inline final FLOOR:Float = 0.1;

	/** ms de mis notas, en orden, y la siguiente que falta por llegar. */
	var times:Array<Float>;
	var next:Int;
	var lastHit:Float;
	var warning:FlxText;

	override function createPost()
	{
		super.createPost();
		next = 0;
		lastHit = -1;
		times = [for (note in play.unspawnNotes) if (note.mustPress && !note.isSustainNote && note.blockColor.length < 1) note.strumTime];
		times.sort(function(a:Float, b:Float) return a < b ? -1 : (a > b ? 1 : 0));

		warning = new FlxText(20, 0, 300, 'SAY SOMETHING!', 28);
		warning.setFormat(Paths.font('vcr.ttf'), 28, 0xFFFF5A5A, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		warning.borderSize = 3;
		warning.y = play.healthBar.y + play.healthBar.height / 2 - warning.height / 2;
		warning.scrollFactor.set();
		warning.cameras = [camHUD];
		warning.alpha = 0;
		play.add(warning);
	}

	override function goodNoteHit(note:objects.Note)
	{
		super.goodNoteHit(note);
		if (!note.hitCausesMiss) lastHit = Conductor.songPosition;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (times == null || times.length < 1) return;
		var pos:Float = Conductor.songPosition;
		while (next < times.length && times[next] < pos) next++;
		// la cancion habla desde su primera nota hasta la ultima
		var on:Bool = !play.startingSong && !play.endingSong && !play.isDead && !play.paused && next > 0 && next < times.length;
		if (lastHit < times[0]) lastHit = times[0];
		var falling:Bool = false;
		if (on && pos - lastHit > QUIET * 1000)
		{
			var rest:Bool = times[next] - times[next - 1] > REST * 1000;
			var floor:Float = rest ? REST_FLOOR : FLOOR;
			if (play.health > floor || play.blockOn('blue'))
			{
				play.drainHealth(Math.min(RATE * elapsed, play.blockOn('blue') ? 1 : play.health - floor));
				falling = !backend.Cards.on('blue') && !play.blockOn('blue');
			}
			warning.text = rest ? 'SILENCE...' : 'SAY SOMETHING!';
		}
		var target:Float = falling ? 0.75 + 0.25 * Math.sin(pos / 70) : 0;
		warning.alpha += (target - warning.alpha) * Math.min(1, elapsed * 12);
	}
}
