package states.stages.extras;

import objects.Note;
import states.stages.objects.NoHealZones;
import states.stages.objects.SongMeter;

/** Golden Land (W10): desde que Mario se vuelve malo (0:45), ratos en los que nada cura. */
class GoldenLandExtra extends SongExtra
{
	var zones:NoHealZones;

	override function createPost()
		zones = healZones(SongExtras.zones('golden-land', 'noHeal'));

	override function update(elapsed:Float)
		if (zones != null) zones.update(elapsed);
}

/**
 * Hito Mania (W10): la bateria del movil. Cada fallo la baja un 7 % y cada 12 notas seguidas la suben un 4 %; a 0 % se apaga y se pierde. Con menos del
 * 20 % la pantalla se oscurece a ratos (con la verde, no).
 */
class HitoManiaExtra extends SongExtra
{
	static inline final MISS:Float = 7;
	static inline final STREAK:Int = 12;
	static inline final CHARGE:Float = 4;
	static inline final LOW:Float = 80;

	var battery:SongMeter;
	var dark:FlxSprite;
	var run:Int = 0;

	override function createPost()
	{
		dark = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		dark.scale.set(FlxG.width, FlxG.height);
		dark.updateHitbox();
		dark.scrollFactor.set();
		dark.cameras = [camOther];
		dark.alpha = 0;
		add(dark);
		battery = new SongMeter(play, 'green', 'battery', false, false);
		battery.onFull = function() FlxG.sound.play(Paths.sound('s3k/shutdown'), 0.8);
	}

	override function goodNoteHit(note:Note)
	{
		if (!SongExtra.counts(note) || ++run % STREAK != 0) return;
		if (battery.level > 0) FlxG.sound.play(Paths.sound('s3k/recharge'), 0.35);
		battery.improve(CHARGE);
	}

	override function noteMiss(note:Note) lost();
	override function noteMissPress(direction:Int) lost();

	function lost()
	{
		run = 0;
		if (!play.missSpared) battery.worsen(MISS);
	}

	override function update(elapsed:Float)
	{
		if (battery == null) return;
		battery.update(elapsed);
		var want:Float = 0;
		if (battery.level > LOW && playing() && !play.distractionsHidden())
			want = 0.45 + 0.3 * Math.sin(Conductor.songPosition / 260) + (FlxG.random.bool(4) ? 0.2 : 0); // el brillo del movil, que se va
		dark.alpha += (want - dark.alpha) * Math.min(1, elapsed * 8);
	}
}
