package states.stages.extras;

import backend.Curses;
import objects.Note;
import shaders.RGBPalette;

// Las dos canciones del Star Road que no traian mecanica (el usuario, 28/12/2026). Los dibujos, de tools/build_star_road_songs.py.

/**
 * Yourself: el espejo. Mientras BF canta ante el (hasta que se rompe), cada fallo lo agrieta un poco mas. Con siete grietas, siete anos de mala suerte:
 * las notas curan la mitad el resto de la cancion. Las grietas van a `gaugePeak` (mision «Don't crack the mirror»).
 */
@:access(states.PlayState)
@:access(states.stages.YourselfStage)
class MirrorExtra extends SongExtra
{
	static inline final CRACKS:Int = 7;
	static inline final HEAL:Float = 0.5;
	static inline final STAY:Float = 3;

	var stage:YourselfStage;
	var pieces:Array<FlxSprite> = [];
	var count:Int = 0;
	var unlucky:Bool = false;
	var heart:FlxSprite;
	var heartShown:Float = 0;
	var banner:FlxText;
	var time:Float = -1;

	override function createPost()
	{
		for (other in play.stages) if (Std.isOfType(other, YourselfStage)) stage = cast other;
		if (stage == null) return;
		var glass:FlxSprite = stage.pieces['broken2'];
		var at:Int = play.members.indexOf(glass);
		for (i in 0...CRACKS)
		{
			var crack:FlxSprite = new FlxSprite(glass.x, glass.y);
			crack.frames = Paths.getSparrowAtlas('yourself/stage/cracks');
			crack.animation.addByPrefix('on', 'crack${i + 1}', 24, false);
			crack.animation.play('on');
			crack.antialiasing = ClientPrefs.data.antialiasing;
			crack.visible = false;
			play.insert(++at, crack);
			pieces.push(crack);
		}
		for (sound in ['yourself/crack', 'yourself/shatter']) Paths.sound(sound);

		heart = new FlxSprite().loadGraphic(Paths.image('w7/half-heal'));
		heart.antialiasing = ClientPrefs.data.antialiasing;
		heart.scale.set(0.6, 0.6);
		heart.updateHitbox();
		heart.setPosition(play.healthBar.x + play.healthBar.width + 44 - heart.width / 2, play.healthBar.y + (play.healthBar.height - heart.height) / 2);
		heart.scrollFactor.set();
		heart.cameras = [camHUD];
		heart.visible = false;
		add(heart);

		var luck:String = backend.GameLines.at('bad_luck', 0);
		banner = new FlxText(0, 300, FlxG.width, luck + '\n' + backend.GameLines.at('bad_luck', 1), 26);
		banner.setFormat(Paths.font('vcr.ttf'), 26, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		banner.addFormat(new flixel.text.FlxTextFormat(0xFF9FB4FF), 0, luck.length);
		banner.borderSize = 3;
		banner.scrollFactor.set();
		banner.cameras = [camOther];
		banner.alpha = 0;
		add(banner);

		play.trackGauge(0);
		play.saveCounter = function():Dynamic return count;
		play.loadCounter = function(v:Dynamic) setCount(v);
	}

	/** El espejo sigue entero y BF canta delante. */
	inline function facing():Bool
		return stage != null && curBeat < YourselfStage.MIRROR_UNTIL && stage.pieces['broken2'].alpha <= 0;

	override function noteMiss(note:Note) if (!play.ignoredLong(note)) crack();
	override function noteMissPress(direction:Int) crack();

	function crack()
	{
		if (!facing() || play.missSpared || count >= CRACKS || !playing()) return;
		setCount(count + 1);
		play.trackGauge(count);
		FlxG.sound.play(Paths.sound(unlucky ? 'yourself/shatter' : 'yourself/crack'), unlucky ? 0.8 : 0.65);
		camGame.shake(unlucky ? 0.012 : 0.004, unlucky ? 0.35 : 0.12);
		if (unlucky) time = 0;
	}

	/** Deja el espejo con esas grietas (tambien al volver atras con un objeto). */
	function setCount(value:Int)
	{
		count = value;
		for (i => crack in pieces) crack.visible = i < count;
		var bad:Bool = count >= CRACKS;
		if (bad == unlucky) return;
		unlucky = bad;
		play.healthGain *= bad ? HEAL : 1 / HEAL;
		if (!bad) time = -1;
	}

	override function update(elapsed:Float)
	{
		if (stage == null) return;
		// se quedan hasta que el espejo se rompe del todo (81,6 s): desde ahi, el dibujo del mod ya trae sus trozos
		if (count > 0 && stage.pieces['broken2'].alpha > 0) for (crack in pieces) crack.visible = false;
		heartShown = objects.SoftShow.step(heartShown, unlucky && !Curses.hudHidden(), elapsed, 0.25);
		heart.visible = heartShown > 0;
		var size:Float = 0.6 * objects.SoftShow.pop(heartShown, 0);
		heart.scale.set(size, size);
		heart.alpha = 0.85 + 0.15 * Math.sin(Conductor.songPosition / 130);
		if (time >= 0) time += elapsed;
		if (time > STAY + 0.4 || play.isDead || play.endingSong) time = -1;
		banner.alpha = time < 0 ? 0 : Math.min(1, Math.min(time / 0.2, (STAY + 0.4 - time) / 0.4));
	}
}

/** Happy Ending: las notas que cantan BF y GF a la vez van doradas; curan el doble y, si se fallan, quitan el doble. */
@:access(states.PlayState)
class DuetExtra extends SongExtra
{
	static inline final TYPE:String = 'GFBF Character Sing';

	var missed:Int = 0;

	override function createPost()
	{
		var gold:RGBPalette = new RGBPalette();
		gold.r = 0xFFFFB92E;
		gold.g = 0xFFFFFFFF;
		gold.b = 0xFF7A3E00;
		for (note in unspawnNotes)
		{
			if (!note.mustPress || note.noteType != TYPE) continue;
			note.hitHealth *= 2;
			note.missHealth *= 2;
			if (PlayState.SONG.disableNoteRGB) continue;
			note.rgbShader = new RGBShaderReference(note, gold); // la misma para todas: son casi doscientas
			note.noteSplashData.r = gold.r;
			note.noteSplashData.g = gold.g;
			note.noteSplashData.b = gold.b;
		}
		play.trackGauge(0); // las falladas (mision «Never miss a duet note»)
	}

	override function noteMiss(note:Note)
		if (note.noteType == TYPE && !play.missSpared && !play.ignoredLong(note)) play.trackGauge(++missed);
}
