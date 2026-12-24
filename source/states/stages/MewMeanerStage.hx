package states.stages;

import states.stages.objects.MewMods;

/**
 * Mew 4 Mew, Meaner Mix (Mew4Mew): el colegio de noche, con un tramo de dia. Port de su camera movements.hx, modchart.hx,
 * make it night.hx y los tintes de shaders.hx. El selector de personaje no se porta: se juega con Maddie.
 */
@:access(states.PlayState)
class MewMeanerStage extends MewStage
{
	static inline final DARK:FlxColor = 0xFF929AAD;
	static inline final LIGHT:FlxColor = 0xFFCEDBE6;

	var night:FlxSprite;
	var day:FlxSprite;
	var wave:Float;
	var spins:Array<Float>;
	var direction:Int;
	var charTint:FlxColor;

	override function create()
	{
		super.create();
		wave = 0;
		spins = [0, 0, 0];
		direction = 1;
		charTint = DARK;
		night = image('schoolNight', -7, 0);
		add(night);
		day = image('school', 750, 500, 2);
		day.visible = false;
		add(day);
	}

	override function center():FlxPoint
	{
		var bg:FlxSprite = day.visible ? day : night;
		return FlxPoint.get(bg.x + bg.frameWidth / 2, bg.y + bg.frameHeight / 2);
	}

	override function songInfo():{title:String, composer:String}
		return {title: 'Mew 4 Mew [Meaner Mix]', composer: 'LunarzNova & adnerryee'};

	override function tint():FlxColor
		return charTint;

	function tintTo(color:FlxColor, time:Float)
	{
		charTint = color;
		for (char in singers())
		{
			if (time <= 0) char.color = color;
			else FlxTween.color(char, time, char.color, color);
		}
	}

	override function createPost()
	{
		super.createPost();
		tintTo(DARK, 0);
		snapCenter();
		setZoom(0.35);
		blackBack.alpha = 0.5;
		black.alpha = 1;
		play.camZooming = false;
	}

	override function plan()
	{
		at(32, function()
		{
			fade(black, 0, 0.5);
			free();
			zoomTo(0.5, beats(1.33), FlxEase.cubeOut);
		});
		at(152, function() fade(black, 1, beats(2)));
		at(160, function()
		{
			fade(black, 0, beats(2));
			silhouettes();
			setZoom(0.35);
			snapCenter();
		});
		var s:Int = 160;
		while (s < 271)
		{
			var length:Float = s < 224 ? 4 : (s < 256 ? 2 : 1);
			at(s, function() zoomTo(camGame.zoom + 0.01, beats(length), FlxEase.cubeOut));
			s += s < 224 ? 16 : (s < 256 ? 8 : 4);
		}
		at(288, function() fade(black, 1, beats(4)));
		at(320, function()
		{
			charTint = LIGHT;
			colorsBack(0);
			tintTo(LIGHT, 0);
			fade(black, 0, beats(1));
			free();
			zoomTo(0.5, beats(1), FlxEase.cubeOut);
			chromaHit(0.01, beats(2));
		});
		at(432, function()
		{
			glideCenter(beats(2), FlxEase.quartInOut);
			fade(blackBack, 0.25, beats(1));
			zoomTo(0.5, beats(2), FlxEase.quartOut);
		});
		at(444, function()
		{
			zoomTo(1.5, beats(1), FlxEase.cubeIn);
			spin(beats(2));
		});
		at(448, function()
		{
			cameraBounce = true;
			zoomTo(0.4, beats(2), FlxEase.cubeOut);
			fade(blackBack, 0, beats(1));
			turn(['blurBeat'], true);
		});
		at(569, function() cameraBounce = false);
		at(572, function()
		{
			zoomTo(0.55, beats(1), FlxEase.backIn);
			fade(black, 1, beats(1));
			turn(['blurBeat'], false);
		});
		at(576, function()
		{
			if (!ClientPrefs.data.lowQuality)
			{
				night.visible = false;
				day.visible = true;
				tintTo(FlxColor.WHITE, 0);
			}
			snapCenter();
			zoomTo(0.45, beats(2), FlxEase.quartOut);
			fade(black, 0, beats(1));
		});
		at(824, function() black.alpha = 1);
		at(832, function()
		{
			fade(black, 0, beats(1));
			free();
			zoomTo(0.55, beats(2), FlxEase.quartOut);
		});
		at(944, function()
		{
			black.alpha = 1;
			play.isCameraOnForcedPos = true;
			cameraBounce = true;
		});
		at(960, function()
		{
			fade(black, 0, beats(1));
			zoomTo(0.4, beats(2), FlxEase.quartOut);
			night.visible = true;
			day.visible = false;
			tintTo(LIGHT, 0);
			snapCenter();
		});
		at(1072, function()
		{
			cameraBounce = false;
			free();
			zoomTo(0.5, beats(2), FlxEase.quartOut);
		});
		at(1080, function() zoomTo(0.75, beats(2), FlxEase.cubeIn));
		at(1088, function() zoomTo(0.45, beats(2), FlxEase.quartOut));
		at(1200, function() black.alpha = 1);
		at(1215, function()
		{
			snapCenter();
			cameraBounce = true;
		});
		at(1216, function()
		{
			zoomTo(0.4, beats(2), FlxEase.quartOut);
			fade(black, 0, 0.5);
		});
		at(1336, function() fade(black, 1, beats(2)));
		at(1343, function()
		{
			cameraBounce = false;
			free();
		});
		at(1344, function()
		{
			fade(black, 0, beats(2));
			silhouettes();
			snapCenter();
			zoomTo(0.45, beats(2), FlxEase.cubeOut);
		});
		at(1600, function() black.alpha = 1);
	}

	override function modchart()
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var base:Float = MewMods.scrollY();
		var rad:Float = Math.PI / 180;
		var all:Array<String> = ['wiggle', 'drunkTwo', 'miniBeat', 'bounceZ', 'reverseY'];

		mods.at(-64, 'alpha', 0);
		mods.to(16, 24, 'alpha', 1, 'linear', 0);
		mods.to(32, 40, 'alpha', 1, 'linear', 1);
		mods.to(1080, 1088, 'alpha', 0.15, 'linear', 1);
		mods.to(1216, 1220, 'alpha', 0, 'linear', 1);
		mods.to(1332, 1336, 'alpha', 0, 'linear', 1);
		mods.to(1348, 1380, 'alpha', 1, 'linear', 1);

		mods.at(1, 'opponentSwap', 0.5);
		mods.at(1, 'suddenOffset', 0.5);
		mods.to(32, 38, 'opponentSwap', 0, 'cubeOut');
		mods.to(32, 38, 'tipsy', 0.25, 'cubeOut');
		mods.at(32, 'squish', 1);
		mods.to(32, 36, 'squish', 0, 'cubeOut');
		mods.to(32, 38, 'drunk', 0.2, 'cubeOut');
		mods.to(160, 172, 'drunk', 0, 'cubeOut');
		mods.to(152, 160, 'sudden', 1, 'quartInOut');
		mods.to(160, 166, 'boost', 0.75, 'quartInOut');
		mods.to(152, 166, 'spiralY', 1, 'quartInOut');
		mods.to(286, 314, 'spiralY', 0, 'quartInOut');
		mods.to(286, 314, 'boost', 0, 'quartOut');
		mods.to(314, 316, 'sudden', 0, 'quartOut');
		mods.to(310, 330, 'localrotateX', (down ? -360 : 360) * rad, 'expoInOut');
		mods.at(330, 'localrotateX', 0);

		// los vaivenes de cada compas
		function swing(from:Int, until:Int, every:Int, side:Float, angle:Float, mini:Bool)
		{
			var s:Int = from;
			while (s < until)
			{
				direction *= -1;
				if (side != 0)
				{
					mods.at(s, 'transformX', side * direction);
					mods.to(s, s + every, 'transformX', 0, 'cubeOut');
				}
				if (angle != 0)
				{
					mods.at(s, 'localrotateZ', angle * rad * direction);
					mods.to(s, s + every, 'localrotateZ', 0, 'cubeOut');
				}
				if (mini)
				{
					for (mod in ['miniX', 'miniY'])
					{
						mods.at(s, mod, -0.1);
						mods.to(s + 1, s + every, mod, 0, 'cubeOut');
					}
				}
				s += every;
			}
		}
		swing(160, 223, 16, 0, 10, true);
		swing(224, 255, 8, 0, 10, true);
		swing(256, 271, 4, 0, 10, true);
		mods.to(268, 272, 'beat', 0, 'quartInOut');
		mods.to(256, 272, 'tipsy', 0, 'quartInOut');
		mods.to(320, 324, 'tipsy', 0.5, 'cubeOut');
		mods.to(320, 324, 'drunk', 0.25, 'cubeOut');
		mods.to(320, 324, 'beat', 0.25, 'cubeOut');
		at(319, function() turn(['reverseY'], true));
		at(431, function() turn(['reverseY'], false));
		mods.to(398, 432, 'beat', 0, 'cubeInOut');
		mods.to(432, 447, 'drunk', 0, 'cubeIn');
		mods.to(432, 447, 'tipsy', 0, 'cubeIn');
		at(447, function() turn(all, true));
		swing(448, 576, 4, 100, 0, false);
		at(575, function() turn(all, false));
		mods.to(448, 452, 'beat', 0.5, 'cubeOut');
		mods.to(576, 580, 'transformY', base, 'cubeOut');
		mods.to(576, 580, 'beat', 0, 'cubeOut');
		mods.to(572, 576, 'sudden', 1, 'quartInOut');
		mods.at(572, 'suddenOffset', 0.75);
		mods.at(572, 'spiralXPeriod', -0.5);
		mods.to(576, 582, 'boost', 0.75, 'backOut');
		mods.at(824, 'sudden', 0);
		mods.at(824, 'spiralX', 0);
		mods.at(824, 'boost', 0);
		swing(832, 895, 16, 100, 5, true);
		swing(896, 927, 8, 100, 5, true);
		at(959, function() turn(all, true));
		at(1071, function() turn(all, false));
		at(1087, function() turn(['wiggle', 'drunkTwo', 'miniBeat', 'reverseY'], true));
		mods.to(1080, 1088, 'opponentSwap', 0.5, 'expoIn');
		mods.to(1072, 1080, 'localrotateZ', 0, 'cubeInOut');
		mods.to(1088, 1094, 'localrotateY', 360 * rad, 'cubeOut');
		at(1199, function() turn(all, false));
		mods.to(1212, 1216, 'localrotateZ', 0, 'backIn');
		mods.to(1212, 1216, 'transformX', 0, 'backIn');
		mods.to(1216, 1220, 'confusion', 360, 'cubeOut', 0);
		mods.to(1216, 1220, 'confusion', -360, 'cubeOut', 1);
		mods.to(1216, 1220, 'drunk', 0, 'backOut');
		mods.at(1216, 'localrotateY', 0);
		mods.to(1216, 1220, 'sudden', 1, 'cubeOut');
		mods.to(1216, 1220, 'suddenOffset', 0.8, 'cubeOut');
		mods.to(1216, 1220, 'tipsy', 0.1, 'backOut');
		mods.to(1216, 1220, 'boost', 0.05, 'backOut');
		at(1343, function() turn(all, false));
		mods.to(1336, 1348, 'opponentSwap', 0, 'quartInOut');
		mods.to(1336, 1348, 'localrotateX', 0, 'quartInOut');
		mods.to(1336, 1348, 'localrotateY', 0, 'quartInOut');
		mods.to(1336, 1348, 'localrotateZ', 0, 'quartInOut');
		mods.to(1336, 1348, 'transformY', base, 'quartInOut');
		mods.to(1336, 1344, 'sudden', 0, 'quartInOut');
		mods.to(1344, 1348, 'drunk', 0.2, 'backOut');
		mods.to(1344, 1348, 'tipsy', 0.5, 'backOut');
		mods.at(1348, 'confusion', 0);
	}

	override function update(elapsed:Float)
	{
		var step:Float = Conductor.songPosition / Conductor.stepCrochet;
		if (mods != null && !play.paused)
		{
			if (step >= 1092 && step < 1200)
			{
				wave += elapsed * 2;
				var swing:Float = Math.sin(wave * 2);
				mods.live('transformX', swing * -67, 0);
				mods.live('transformX', swing * 67, 1);
				mods.live('localrotateZ', swing * -0.1, 0);
				mods.live('localrotateZ', swing * 0.1, 1);
			}
			else if (step >= 1216 && step < 1336)
			{
				// los dos campos dando vueltas (el mod sumaba por fotograma a 60)
				var full:Float = Math.PI * 2;
				spins[0] = (spins[0] + 1.5 * elapsed) % full;
				spins[1] = (spins[1] + 0.6 * elapsed) % full;
				spins[2] = (spins[2] - 0.6 * elapsed) % full;
				mods.live('localrotateX', spins[0], 0);
				mods.live('localrotateZ', spins[1] * 2, 1);
				mods.live('localrotateX', spins[2] * 2, 1);
			}
		}
		super.update(elapsed);
	}
}
