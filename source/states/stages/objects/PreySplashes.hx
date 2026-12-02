package states.stages.objects;

import objects.Note;

/**
 * Los splashes de Prey: la entrada "BloodSplashPixel" del noteSplashGlobal.lua de Vs Sonic.exe (el mismo sistema
 * que SonicSplashes, con la sangre pixel a x6). En lugar de los de Psych:
 *  - Un chorro de sangre ("Squirt", 0,5 s) en cada nota "sick" del jugador, en (flecha.x - 78, flecha.y - 36).
 *  - Una funda por carril del jugador mientras se mantiene una nota larga (sustain cover intro/loop/end a 24 fps,
 *    en (flecha.x - 102, flecha.y - 42)). Se esconde si pasa 1,5 pasos sin acertar trozos o si la flecha no se ve.
 * Las flechas del rival estan fuera de la pantalla (x = -3000): sus fundas no se crean.
 */
@:access(states.PlayState)
class PreySplashes
{
	static inline final PATH:String = 'prey/splashes/';
	static inline final PIXEL:Float = 6;

	var play:PlayState;
	var splashes:FlxTypedGroup<PreySplash>;
	var holds:Array<FlxSprite> = [];
	var holdTimers:Array<Float> = [];
	var holdEnds:Array<Float> = [];

	public function new(play:PlayState)
	{
		this.play = play;
		for (note in play.unspawnNotes)
		{
			note.extraData.set('preySplash', !note.noteSplashData.disabled);
			note.noteSplashData.disabled = true;
		}

		splashes = new FlxTypedGroup<PreySplash>();
		play.noteGroup.insert(play.noteGroup.members.indexOf(play.strumLineNotes) + 1, splashes);
		var frames = Paths.getSparrowAtlas(PATH + 'BloodSplashPixelHOLD');
		for (lane in 0...4)
		{
			var hold:FlxSprite = new FlxSprite();
			hold.frames = frames;
			hold.animation.addByPrefix('start', 'sustain cover intro', 24, false);
			hold.animation.addByPrefix('hold', 'sustain cover loop', 24, true);
			hold.animation.addByPrefix('end', 'sustain cover end', 24, false);
			hold.animation.play('hold', true);
			hold.scale.set(PIXEL, PIXEL);
			hold.updateHitbox();
			hold.antialiasing = false;
			hold.visible = false;
			holds.push(hold);
			holdTimers.push(0);
			holdEnds.push(-1);
			play.noteGroup.add(hold);
		}
		Paths.getSparrowAtlas(PATH + 'BloodSplashPixel'); // precarga
	}

	/** Nota del jugador acertada. */
	public function noteHit(note:Note)
	{
		if (!note.mustPress) return;
		var lane:Int = note.noteData;
		if (lane < 0 || lane >= holds.length) return;
		if (note.isSustainNote)
		{
			holdTimers[lane] = 0;
			return;
		}

		if (note.tail.length > 0)
		{
			holdTimers[lane] = 0;
			holdEnds[lane] = note.strumTime + note.sustainLength;
			var strum = play.playerStrums.members[lane];
			if (strum != null && strum.visible)
			{
				holds[lane].visible = true;
				holds[lane].animation.play('start', true);
			}
		}

		if (note.extraData.get('preySplash') == true && note.rating == 'sick')
		{
			var strum = play.playerStrums.members[lane];
			if (strum != null)
			{
				var splash:PreySplash = splashes.recycle(PreySplash);
				splash.start(PATH + 'BloodSplashPixel', strum.x - 78, strum.y - 36, 0.5 / play.playbackRate);
			}
		}
	}

	/** Nota del jugador fallada: si era un trozo de nota larga, fuera su funda. */
	public function noteMiss(note:Note)
	{
		if (!note.isSustainNote || !note.mustPress) return;
		var lane:Int = note.noteData;
		if (lane >= 0 && lane < holds.length)
		{
			holds[lane].visible = false;
			holdEnds[lane] = -1;
		}
	}

	public function update(elapsed:Float)
	{
		var limit:Float = Conductor.stepCrochet * 1.5 / 1000;
		for (lane => hold in holds)
		{
			var strum = play.playerStrums.members[lane];
			if (strum == null) continue;

			if (holdEnds[lane] >= 0 && Conductor.songPosition >= holdEnds[lane])
			{
				holdEnds[lane] = -1;
				if (hold.visible) hold.animation.play('end', true);
			}

			hold.alpha = strum.alpha;
			if (!strum.visible || strum.alpha <= 0) hold.visible = false;
			if (!hold.visible) continue;

			var anim:String = hold.animation.name;
			holdTimers[lane] += elapsed * play.playbackRate;
			if (holdTimers[lane] > limit && anim != 'end') hold.visible = false;
			if (hold.animation.finished)
			{
				if (anim == 'start') hold.animation.play('hold', true);
				else if (anim == 'end')
				{
					hold.visible = false;
					holdTimers[lane] = 0;
				}
			}
			hold.setPosition(strum.x - 102, strum.y - 42);
		}
	}
}

/** Un chorro de sangre: se mata solo al acabar su tiempo (el mod lo borraba a los 0,5 s). */
class PreySplash extends FlxSprite
{
	var life:Float = 0;
	var skin:String;

	public function start(skin:String, x:Float, y:Float, life:Float)
	{
		if (this.skin != skin)
		{
			this.skin = skin;
			frames = Paths.getSparrowAtlas(skin);
			animation.addByPrefix('splash', 'Squirt', 24, false);
			scale.set(6, 6);
			updateHitbox();
			antialiasing = false;
		}
		setPosition(x, y);
		animation.play('splash', true);
		this.life = life;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		life -= elapsed;
		if (life <= 0) kill();
	}
}
