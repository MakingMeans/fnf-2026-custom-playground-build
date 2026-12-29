package states.stages.extras;

import states.stages.objects.SpaceCues;

/**
 * Monitoring y su remix (W12): el ojo de la mirilla se abre a los dos lados y hay que pulsar ESPACIO para esconderse antes de que te vea; si no, quita
 * vida. Los avisos, en `PlayState.attackHits` (mision 'dodge').
 */
class MonitoringExtra extends SongExtra
{
	static inline final Y:Float = 220;

	var cues:SpaceCues;
	var eyes:Array<FlxSprite> = [];
	var dark:FlxSprite;
	var red:FlxSprite;
	/** Lo que lleva abierto (s); -1, cerrado. `after`: lo que queda de la mirada de pillado o de cerrarse. */
	var open:Float = -1;
	var after:Float = 0;
	var caught:Bool = false;

	override function createPost()
	{
		dark = cover(FlxColor.BLACK);
		red = cover(0xFFFF1030);
		for (i in 0...2)
		{
			var eye:FlxSprite = new FlxSprite().loadGraphic(Paths.image('w12/eye'), true, 300, 190);
			for (f in 0...6) eye.animation.add('$f', [f], 0, false);
			eye.antialiasing = ClientPrefs.data.antialiasing;
			eye.scrollFactor.set();
			eye.cameras = [camOther];
			eye.setPosition(i == 0 ? 34 : FlxG.width - 334, Y);
			eye.flipX = i == 1;
			eye.visible = false;
			add(eye);
			eyes.push(eye);
		}
		for (sound in ['w12/open', 'w12/hide', 'w12/caught']) Paths.sound(sound);
		cues = new SpaceCues(play, SongExtras.times(songName, 'eyes'), 'TO HIDE!', Y + 216);
		cues.window = 1.35;
		cues.damage = 1; // la mitad de la barra (el usuario, 29/12/2026)
		cues.onShow = function(_)
		{
			open = 0;
			after = 0;
			caught = false;
			FlxG.sound.play(Paths.sound('w12/open'), 0.8);
		};
		cues.onSafe = function(_)
		{
			after = 0.45;
			dark.alpha = 0.6;
			FlxG.sound.play(Paths.sound('w12/hide'), 0.9);
		};
		cues.onFail = function(_)
		{
			after = 0.75;
			caught = true;
			red.alpha = ClientPrefs.data.flashing ? 0.45 : 0.2;
			FlxG.sound.play(Paths.sound('w12/caught'), 0.9);
		};
	}

	function cover(color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		spr.color = color;
		spr.scale.set(FlxG.width, FlxG.height);
		spr.updateHitbox();
		spr.scrollFactor.set();
		spr.cameras = [camOther];
		spr.alpha = 0;
		add(spr);
		return spr;
	}

	override function update(elapsed:Float)
	{
		if (cues == null || paused) return;
		cues.update(elapsed);
		dark.alpha = Math.max(0, dark.alpha - elapsed * 1.5);
		red.alpha = Math.max(0, red.alpha - elapsed * 0.7);
		if (open >= 0) open += elapsed;
		if (after > 0 && (after -= elapsed) <= 0 || !playing()) open = -1;
		var frame:Int = 0;
		if (cues.current >= 0) frame = Std.int(Math.min(4, open * 9)); // se abre
		else if (caught) frame = 5;
		else frame = Std.int(Math.max(0, after * 9)); // se cierra
		for (i => eye in eyes)
		{
			eye.visible = open >= 0;
			if (!eye.visible) continue;
			eye.animation.play('$frame');
			var pop:Float = Math.min(1, open * 6);
			eye.scale.set(1, FlxEase.backOut(pop));
			eye.x = (i == 0 ? 34 : FlxG.width - 334) + (caught && cues.current < 0 ? FlxG.random.float(-5, 5) : 0);
		}
	}
}
