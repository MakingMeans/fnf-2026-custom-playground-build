package states.stages.objects;

import objects.Note;

/**
 * Los carteles de acierto del motor de Gorefield (comboGroup, displayRating y displayCombo de Codename 0.1.0), 29/12/2026: van en el mundo y no en el
 * HUD, en el sitio que diga el escenario del mod, con sus propios dibujos (Lasagna, Pooky, Nermal, Jon). El combo y sus cifras, desde 10. Saltan un
 * poco, caen y se van en 0,2 s un pulso despues. Los de Psych se apagan.
 */
@:access(states.PlayState)
class CodenameRatings extends FlxTypedGroup<FlxSprite>
{
	/** Donde lo crea PlayState en el motor; cada escenario lo corre. */
	public static inline final START_X:Float = 704;
	public static inline final START_Y:Float = 300;
	static inline final RATING_SCALE:Float = 0.7;
	static inline final NUM_SCALE:Float = 0.5;
	static inline final POOL:Int = 25; // comboGroup.maxSize

	public var x:Float = START_X;
	public var y:Float = START_Y;

	var play:PlayState;
	var folder:String;

	/** `folder`: donde estan sick, good, bad y shit. */
	public function new(play:PlayState, folder:String)
	{
		super();
		this.play = play;
		this.folder = folder;
		for (i in 0...POOL)
		{
			var spr:FlxSprite = new FlxSprite();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.kill();
			add(spr);
		}
		play.showRating = play.showComboNum = play.showCombo = false;
		for (name in ['sick', 'good', 'bad', 'shit']) Paths.image(folder + name);
		Paths.image('combo');
		for (i in 0...10) Paths.image('num$i');
	}

	/** recycleLoop: el mas viejo pasa delante de todos. */
	function spawn(image:String, atX:Float, atY:Float, scale:Float, wait:Float):FlxSprite
	{
		var spr:FlxSprite = members.shift();
		members.push(spr);
		FlxTween.cancelTweensOf(spr);
		spr.reset(atX, atY);
		spr.loadGraphic(Paths.image(image));
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		spr.alpha = 1;
		spr.acceleration.set();
		FlxTween.tween(spr, {alpha: 0}, 0.2 / play.playbackRate, {startDelay: wait / play.playbackRate, onComplete: function(_) spr.kill()});
		return spr;
	}

	/** Se llama desde `goodNoteHit`, con la nota ya calificada y el combo ya subido. */
	public function pop(note:Note)
	{
		if (note == null || note.isSustainNote || note.ratingDisabled || Curses.hudHidden()) return;
		var beat:Float = Conductor.crochet * 0.001;
		if (play.combo >= 10)
		{
			var word:FlxSprite = spawn('combo', x, y, RATING_SCALE, beat);
			word.acceleration.y = 600;
			word.velocity.set(FlxG.random.int(1, 10), -150);
			var digits:String = Std.string(play.combo).lpad('0', 3);
			for (i in 0...digits.length)
			{
				var num:FlxSprite = spawn('num' + digits.charAt(i), x + 43 * i - 90, y + 80, NUM_SCALE, beat * 2);
				num.acceleration.y = FlxG.random.int(200, 300);
				num.velocity.set(FlxG.random.float(-5, 5), -FlxG.random.int(140, 160));
			}
		}
		var name:String = ['sick', 'good', 'bad', 'shit'].contains(note.rating) ? note.rating : 'sick';
		var rating:FlxSprite = spawn(folder + name, x - 40, y - 60, RATING_SCALE, beat);
		rating.acceleration.y = 550;
		rating.velocity.set(-FlxG.random.int(0, 10), -FlxG.random.int(140, 175));
	}
}
