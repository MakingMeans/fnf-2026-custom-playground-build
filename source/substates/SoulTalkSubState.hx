package substates;

import backend.BlackNotes;
import backend.Souls;
import objects.RaymondDialogue;

/**
 * Se vuelve de jugar SOUL (25/12/2026, docs/specs/souls.md): todo a oscuras, el alma en medio y lo que dice, letra a letra y con ENTER. No se libera: sigue
 * siendo de Raymond. Con mas de BlackNotes.LIMIT negras falladas no llega a decir nada (`answer` null).
 */
class SoulTalkSubState extends MusicBeatSubstate
{
	static inline final SIZE:Float = 5;

	var soul:String;
	var lines:Array<String>;
	var heart:FlxSprite;
	var voice:RaymondDialogue;
	var time:Float = 0;
	var closing:Bool = false;
	var lost:Bool;

	public function new(camera:FlxCamera, soul:String, answer:String)
	{
		super();
		cameras = [camera];
		this.soul = soul;
		lost = answer == null;
		lines = lost ? ['...', 'The voice broke up. You missed ${BlackNotes.missed} black arrows.', 'Up to ${BlackNotes.LIMIT}, and it can still hear you.'] : answer.split('\n');
	}

	override function create()
	{
		super.create();
		var shade:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		shade.scale.set(FlxG.width, FlxG.height);
		shade.updateHitbox();
		shade.scrollFactor.set();
		add(shade);
		heart = Souls.heart(lost ? 0xFF55555E : Souls.color(soul), SIZE);
		heart.setPosition(Math.round((FlxG.width - heart.width) / 2), 170);
		heart.alpha = 0;
		FlxTween.tween(heart, {alpha: 1}, 0.9);
		add(heart);
		add(voice = new RaymondDialogue(140, 330, 1000, 160, false));
		voice.pitch = 1.3 + 0.1 * Lambda.findIndex(Souls.ALL, entry -> entry.id == soul); // cada una, con la suya
		FlxG.sound.play(Paths.sound(lost ? 'raymond/snd_noise' : 'raymond/snd_bell'), 0.7);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		var beat:Float = SIZE * (1 + 0.06 * Math.max(0, Math.sin(time * 3)));
		if (!lost) heart.scale.set(beat, beat);
		if (closing || time < 1.1) return;
		if (voice.finished && !started) next();
		else if (controls.ACCEPT || controls.justPressed('ow_accept'))
		{
			if (!voice.finished) voice.finish();
			else next();
		}
	}

	var started:Bool = false;

	function next()
	{
		started = true;
		if (lines.length > 0)
		{
			voice.say(lines.shift(), 'creepy');
			return;
		}
		closing = true;
		voice.empty();
		FlxTween.tween(heart, {alpha: 0}, 0.5, {onComplete: _ -> close()});
	}
}
