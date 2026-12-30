package states.stages;

import backend.ArrowMods;
import objects.Note;

/**
 * Split Dance (pack Vocaloid V10, W5; 23/12/2026). El escenario de las canciones de video con tres cosas:
 *  - Pantalla partida: en los estribillos, dos flechas a cada lado.
 *  - Espejo: el orden de los carriles se da la vuelta (las teclas son las mismas) con un aviso un compas antes, al ir y al volver.
 *  - Soltar una nota larga cuesta el doble (397 de sus 667 notas son largas).
 * Las dos primeras, quietas con la carta o el bloque morado (`ArrowMods`).
 */
@:access(states.PlayState)
class SplitDanceStage extends VocaloidVideoStage
{
	/** En compases de 1,297 s (desde, hasta). */
	static final SPLIT:Array<Array<Int>> = [[18, 30], [64, 75], [80, 100]];
	static final MIRROR:Array<Array<Int>> = [[36, 44], [56, 62], [70, 76], [90, 100]];
	static inline final BAR:Int = 16;

	var mods:ArrowMods;
	var line:FlxSprite;
	var warning:FlxSprite;
	var warnings:Array<Int>;
	var warnTime:Float;
	var lost:Int;

	override function createPost()
	{
		super.createPost();
		lost = 0;
		warnTime = 0;
		warnings = [];
		mods = new ArrowMods(play);
		mods.start(false);
		for (part in SPLIT)
		{
			mods.ease(part[0] * BAR - 4, part[0] * BAR + 4, 'split', 1, 'quartInOut');
			mods.ease(part[1] * BAR - 4, part[1] * BAR + 4, 'split', 0, 'quartInOut');
		}
		for (part in MIRROR)
		{
			mods.ease(part[0] * BAR - 4, part[0] * BAR + 4, 'mirror', 1, 'quartInOut');
			mods.ease(part[1] * BAR - 4, part[1] * BAR + 4, 'mirror', 0, 'quartInOut');
			warnings.push((part[0] - 1) * BAR);
			warnings.push((part[1] - 1) * BAR);
		}

		line = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		line.scale.set(4, FlxG.height);
		line.updateHitbox();
		line.screenCenter();
		line.cameras = [camHUD];
		line.alpha = 0;
		play.insert(play.members.indexOf(play.uiGroup), line);

		warning = new FlxSprite().loadGraphic(Paths.image('w5/mirror'));
		warning.antialiasing = ClientPrefs.data.antialiasing;
		warning.cameras = [camOther];
		warning.screenCenter();
		warning.visible = false;
		add(warning);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (mods == null || play.paused) return;
		mods.update(elapsed);
		var step:Float = Conductor.songPosition / Conductor.stepCrochet;
		var split:Float = mods.valueAt('split', step) * mods.strength;
		line.alpha = split * 0.6;
		play.comboSide = split > 0.5 ? 0 : -1; // con la pantalla partida, el SICK!! va en medio

		while (warnings.length > 0 && step >= warnings[0])
		{
			// con las flechas quietas no hay nada que avisar
			if (step < warnings[0] + 8 && mods.strength > 0)
			{
				warnTime = Conductor.stepCrochet * 12 / 1000;
				FlxG.sound.play(Paths.sound('qt/alert'), 0.5);
			}
			warnings.shift();
		}
		warnTime -= elapsed;
		warning.visible = warnTime > 0 && mods.strength > 0;
		if (warning.visible)
		{
			var beat:Float = step / 4;
			var size:Float = 1 + 0.18 * Math.pow(1 - (beat - Math.floor(beat)), 3);
			var age:Float = Conductor.stepCrochet * 12 / 1000 - warnTime;
			size *= objects.SoftShow.pop(Math.min(1, age / 0.2));
			warning.scale.set(size, size);
			warning.alpha = Math.min(1, Math.min(age / 0.12, warnTime * 5));
		}
	}

	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		var dropped:Bool = play.holdsLost > lost;
		lost = play.holdsLost; // con la Cape Feather sube sin pasar por aqui: que no lo pague otra nota
		if (!dropped || !note.isSustainNote || play.missSpared) return;
		play.health -= note.missHealth * play.healthLoss; // soltar una larga: el doble
	}

	override function destroy()
	{
		if (mods != null) mods.stop();
		super.destroy();
	}
}
