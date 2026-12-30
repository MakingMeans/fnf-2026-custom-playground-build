package states.stages.objects;

import objects.Note;

/**
 * La tinta de Bendy (sacada de ChomaMechanics el 30/12/2026, cuando el la pidio tambien para Larping y Looping the Rooms). Tocar una de sus notas no quita vida: mancha
 * la pantalla, cada vez mas, y a la quinta sin limpiarse mata. Se limpia sola a los 2 s de la ultima. Como en Crossed Out, de donde son los dibujos y el sonido.
 * Con la carta o el bloque verdes la mancha no se ve, pero la quinta mata igual; con la roja, la nota no hace nada (`PlayState.cardIgnoresBadNote`).
 */
@:access(states.PlayState)
class InkSplats
{
	public static inline final TYPE:String = 'Ink Drop';
	static inline final IMG:String = 'crossedout/bendy/Damage0';
	static inline final NOTE:String = 'crossedout/UI/noteData/notes/INKNOTE_choma';
	static inline final SPLASH:String = 'crossedout/UI/noteData/splashes/sinSplashes';
	static inline final SOUND:String = 'crossedout/bendy/inked';
	/** Lo que tarda en limpiarse desde la ultima (s) y la que mata. */
	static inline final CLEAN:Float = 2;
	static inline final DEATH:Int = 5;

	var play:PlayState;
	var ink:FlxSprite;
	var count:Int = 0;
	var timer:FlxTimer;
	var tween:FlxTween;

	/** `list`: ms y carril de cada nota de tinta. */
	public function new(play:PlayState, list:Array<Array<Int>>)
	{
		this.play = play;
		for (note in TrapNotes.add(play, TYPE, NOTE, list, 0))
		{
			note.noteSplashData.disabled = false;
			note.noteSplashData.texture = SPLASH;
		}
		ink = new FlxSprite();
		ink.scrollFactor.set();
		ink.cameras = [play.camHUD];
		ink.alpha = 0;
		play.add(ink);
		for (i in 1...DEATH) Paths.image(IMG + i);
		Paths.sound(SOUND);
	}

	/** El escenario se lo pasa todo: solo mira las suyas (llegan aqui porque tocarlas cuenta como fallo). */
	public function noteMiss(note:Note)
		if (note.noteType == TYPE && !note.isSustainNote) splat();

	/** Una mancha mas; a la quinta antes de que se limpie, muerte. */
	function splat()
	{
		FlxG.sound.play(Paths.sound(SOUND), 0.45);
		play.camGame.shake(0.03, 0.05);
		if (timer != null) timer.cancel();
		if (tween != null) tween.cancel();
		if (count < DEATH - 1)
		{
			ink.loadGraphic(Paths.image(IMG + (count + 1)));
			ink.setGraphicSize(FlxG.width, FlxG.height);
			ink.updateHitbox();
			ink.screenCenter();
		}
		ink.alpha = play.distractionsHidden() ? 0 : 1;
		if (++count >= DEATH && !play.killHit()) count = 0; // le ha salvado un objeto: de esa se empieza otra vez
		timer = new FlxTimer().start(CLEAN, function(_)
		{
			tween = FlxTween.tween(ink, {alpha: 0}, 1.2);
			count = 0;
		});
	}

	/** Con la cancion en pausa no se limpia. */
	public function pause(on:Bool)
		if (timer != null) timer.active = !on;

	public function destroy()
	{
		if (timer != null) timer.cancel();
		if (tween != null) tween.cancel();
		play = null;
	}
}
