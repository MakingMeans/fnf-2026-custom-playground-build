package states.stages.objects;

import objects.Note;

/**
 * Las calificaciones de Vs Sonic.exe, en lugar de las de Psych: el letrero (Sick!!, Good!, Bad, Shit) entre las dos filas de flechas y,
 * encima, el combo, con los dibujos del mod (images/sonic_exe/ratings). No caen: cada acierto quita los de antes, salen un 10 % mas
 * grandes, vuelven a su tamano en 0,15 s y, un pulso despues, se apagan en 0,2 s.
 * Lo hace el motor del mod (compilado en su exe) en todas sus canciones: sitio, tamano y tiempos, medidos en sus videos (28/12/2026).
 * En una parte pixelada (`PlayState.isPixelStage`) usa los dibujos de ratings/pixel. El mod tiene el hueco entre las flechas 8 px mas a la
 * derecha, porque separa las suyas algo mas que Psych; aqui va en el centro del nuestro.
 */
@:access(states.PlayState)
class SonicRatings
{
	static inline final IMG:String = 'sonic_exe/ratings/';
	static final NAMES:Array<String> = ['sick', 'good', 'bad', 'shit'];
	static inline final SCALE:Float = 0.6;
	static inline final POP:Float = 1.1;
	static inline final POP_TIME:Float = 0.15;
	static inline final FADE_TIME:Float = 0.2;
	static inline final PIXEL_SCALE:Float = 3.7;
	/** El centro de los dos, respecto al de la camara, y lo que hay de un numero a otro. */
	static inline final CENTER_X:Float = -6;
	static inline final DIGIT_GAP:Float = 50;
	/** La altura del letrero y de los numeros: con las flechas arriba, los numeros van encima; con las flechas abajo, debajo. */
	static inline final WORD_Y:Float = 140;
	static inline final DIGITS_Y:Float = 70;
	static inline final WORD_Y_DOWN:Float = 597;
	static inline final DIGITS_Y_DOWN:Float = 667;
	/** Con las tuyas en el centro, por debajo (o por encima) de ellas: cosa nuestra. */
	static inline final MIDDLE:Float = 130;

	/** Lo que alguna cancion los mueve, con las flechas arriba; con las flechas abajo, `y` va al reves. */
	public var shift:FlxPoint;

	var play:PlayState;
	/** El letrero y hasta cuatro numeros: siempre los mismos, delante de donde irian los de Psych. */
	var word:FlxSprite;
	var digits:Array<FlxSprite>;

	public function new(play:PlayState)
	{
		this.play = play;
		shift = FlxPoint.get();
		// los de Psych, fuera: los crea igual, pero sin verse
		play.showRating = play.showComboNum = play.showCombo = false;
		// tambien es de su motor: sin barra de tiempo, y las notas largas no se transparentan
		play.timeBar.visible = play.timeTxt.visible = false;
		for (note in play.unspawnNotes) if (note.isSustainNote && note.multAlpha == 0.6) note.multAlpha = 1;
		for (name in NAMES) Paths.image(IMG + name);
		for (i in 0...10) Paths.image(IMG + 'num$i');
		word = blank();
		digits = [for (i in 0...4) blank()];
	}

	function blank():FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.cameras = [play.camHUD];
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.visible = false;
		play.insert(play.members.indexOf(play.comboGroup), spr);
		return spr;
	}

	/** El acierto de una nota (no de los trozos de las largas), con el combo que lleva. */
	public function hit(note:Note)
	{
		if (note.isSustainNote || !NAMES.contains(note.rating) || Curses.hudHidden()) return;
		var down:Bool = ClientPrefs.data.downScroll;
		var x:Float = play.camHUD.width / 2 + CENTER_X + shift.x;
		var y:Float = shift.y + (ClientPrefs.data.middleScroll ? MIDDLE : 0);
		if (down) y = -y;
		var offset:Array<Int> = ClientPrefs.data.comboOffset;
		show(word, note.rating, x + offset[0], (down ? WORD_Y_DOWN : WORD_Y) + y - offset[1]);
		var combo:String = Std.string(play.combo).lpad('0', 2);
		for (i => spr in digits)
			if (i < combo.length)
				show(spr, 'num' + combo.charAt(i), x + (i - (combo.length - 1) / 2) * DIGIT_GAP + offset[2], (down ? DIGITS_Y_DOWN : DIGITS_Y) + y - offset[3]);
			else spr.visible = false;
	}

	/** Una imagen con el centro en ese punto, desde que sale hasta que se apaga. */
	function show(spr:FlxSprite, name:String, x:Float, y:Float)
	{
		FlxTween.cancelTweensOf(spr);
		FlxTween.cancelTweensOf(spr.scale);
		var pixel:Bool = PlayState.isPixelStage;
		var scale:Float = pixel ? PIXEL_SCALE : SCALE;
		spr.loadGraphic(Paths.image(IMG + (pixel ? 'pixel/' : '') + name));
		spr.antialiasing = !pixel && ClientPrefs.data.antialiasing;
		spr.setPosition(x - spr.width / 2, y - spr.height / 2);
		spr.scale.set(scale * POP, scale * POP);
		spr.alpha = 1;
		spr.visible = true;
		FlxTween.tween(spr.scale, {x: scale, y: scale}, POP_TIME / play.playbackRate, {ease: FlxEase.quadOut});
		FlxTween.tween(spr, {alpha: 0}, FADE_TIME / play.playbackRate, {startDelay: Conductor.crochet * 0.001 / play.playbackRate});
	}
}
