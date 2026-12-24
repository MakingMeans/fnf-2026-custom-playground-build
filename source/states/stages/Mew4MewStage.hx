package states.stages;

import states.stages.objects.MewMods;

/**
 * Mew 4 Mew (Mew4Mew): el patio del colegio. Port de su camera movements.hx, modchart.hx y shaders.hx. El selector de
 * personaje no se porta: se juega con Maddie.
 */
@:access(states.PlayState)
class Mew4MewStage extends MewStage
{
	var school:FlxSprite;
	var wave:Float;

	override function create()
	{
		super.create();
		wave = 0;
		school = image('school', 0, 0, 2);
		add(school);
	}

	override function center():FlxPoint
		return FlxPoint.get(school.x + school.frameWidth / 2, school.y + school.frameHeight / 2);

	override function songInfo():{title:String, composer:String}
		return {title: 'Mew 4 Mew', composer: 'adnerryee'};

	override function reverseTarget():Float
		return ClientPrefs.data.downScroll ? 84 : -50;

	override function tint():FlxColor
		return 0xFFFFFFFF;

	override function createPost()
	{
		super.createPost();
		if (pink != null) for (char in singers()) char.color = 0xFFA4A4A4;
		snapCenter();
		camGame.zoom = play.defaultCamZoom;
		blackBack.alpha = 0.5;
		black.alpha = 1;
		play.camZooming = false;
	}

	function greyTo(color:FlxColor)
		for (char in singers()) FlxTween.color(char, beats(1), char.color, color);

	override function plan()
	{
		at(32, function()
		{
			fade(black, 0, 0.5);
			zoomTo(0.5, beats(1.33), FlxEase.cubeInOut);
			free();
			chromaHit(0.01, beats(1));
		});
		at(156, function() glideCenter(beats(1.33), FlxEase.backInOut));
		at(272, function() zoomTo(0.55, beats(1), FlxEase.backOut));
		at(278, function() zoomTo(0.6, beats(1), FlxEase.backOut));
		at(284, function()
		{
			black.alpha = 1;
			blackBack.alpha = 0;
		});
		at(288, function()
		{
			free();
			fade(black, 0, 0.5);
			zoomTo(0.45, beats(2), FlxEase.backOut);
			chromaHit(0.005, beats(1));
			if (pink != null) greyTo(FlxColor.WHITE);
		});
		at(416, function()
		{
			glideCenter(beats(2), FlxEase.quartInOut);
			fade(blackBack, 0.25, beats(1));
			zoomTo(0.5, beats(2), FlxEase.quartOut);
		});
		at(428, function()
		{
			zoomTo(1.5, beats(1.33), FlxEase.cubeIn);
			spin(beats(2));
			fade(blackBack, 0, beats(1));
		});
		at(432, function()
		{
			cameraBounce = true;
			zoomTo(0.4, beats(2), FlxEase.cubeOut);
			chromaHit(0.01, beats(1));
			pinkTo(1, beats(1));
		});
		at(532, function() fade(black, 1, beats(2)));
		at(543, function() cameraBounce = false);
		at(544, function()
		{
			fade(black, 0, beats(4));
			snapCenter();
			setZoom(0.4);
			shadowAlpha = 0;
			chromaHit(0.01, beats(2));
			pinkTo(0, beats(2));
			if (pink != null) for (char in singers()) char.color = 0xFFA4A4A4;
		});
		at(800, function()
		{
			free();
			zoomTo(0.6, beats(2), FlxEase.cubeOut);
			fadeShadows(0.5, beats(1));
			chromaHit(0.005, beats(2));
			if (pink != null) greyTo(FlxColor.WHITE);
		});
		at(912, function()
		{
			snapOn(dad);
			setZoom(1);
		});
		at(915, function() snapOn(boyfriend));
		at(918, function() snapOn(dad));
		at(921, function() snapOn(boyfriend));
		at(924, function()
		{
			snapCenter();
			setZoom(0.5);
			zoomTo(1.5, beats(1.33), FlxEase.cubeIn);
			spin(beats(2));
			fade(blackBack, 0, beats(1));
		});
		at(928, function()
		{
			cameraBounce = true;
			zoomTo(0.4, beats(2), FlxEase.cubeOut);
			turn(['blurBeat'], true);
			pinkTo(1, beats(1));
		});
		at(1184, function()
		{
			black.alpha = 1;
			cameraBounce = false;
			turn(['blurBeat'], false);
			pinkTo(0, beats(1));
		});
	}

	override function modchart()
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var base:Float = MewMods.scrollY();
		var rad:Float = Math.PI / 180;

		// quien se ve (transparencyModchart)
		mods.at(-64, 'alpha', 0);
		mods.to(16, 24, 'alpha', 1, 'linear', 0);
		mods.to(32, 40, 'alpha', 1);
		mods.to(424, 432, 'alpha', 0.1, 'linear', 1);
		mods.to(544, 552, 'alpha', 0.25, 'linear', 1);
		mods.to(796, 804, 'alpha', 1);
		mods.to(920, 928, 'alpha', 0.1, 'linear', 1);
		mods.to(1184, 1188, 'alpha', 1);
		for (i => x in [-350.0, -325.0, 325.0, 350.0]) mods.to(544, 552, 'transform${i}X', x, 'cubeOut', 1);
		for (i in 0...4) mods.to(790, 800, 'transform${i}X', 0, 'quartInOut');

		mods.at(1, 'opponentSwap', 0.5);
		mods.to(32, 38, 'tipsy', 0.2, 'backOut');
		mods.to(32, 38, 'opponentSwap', 0, 'quartOut');
		mods.at(32, 'squish', 1);
		mods.to(32, 36, 'squish', 0, 'cubeOut');
		mods.at(32, 'drunk', 1);
		mods.to(32, 38, 'drunk', 0.2, 'cubeOut');
		mods.to(288, 292, 'beat', 0.5, 'cubeOut');
		at(287, function() turn(['reverseY', 'mini'], true));
		at(415, function() turn(['reverseY', 'mini'], false));
		at(432, function() turn(['reverseY', 'wiggle', 'mini', 'drunkTwo', 'rotate'], true));
		mods.to(412, 416, 'beat', 0, 'quartInOut');
		mods.to(416, 432, 'transformX', 0, 'quartInOut');
		mods.to(428, 432, 'opponentSwap', 0.5, 'backIn');
		mods.to(432, 440, 'confusion', 360, 'cubeOut', 0);
		mods.to(432, 440, 'confusion', -360, 'cubeOut', 1);
		mods.at(448, 'confusion', 0);
		mods.at(432, 'localrotateY', -360 * rad);
		mods.to(432, 436, 'localrotateY', 0, 'circOut');
		at(543, function() turn(['reverseY', 'wiggle', 'mini', 'drunkTwo', 'rotate'], false));
		mods.to(544, 552, 'tipsy', 0.2, 'backOut', 1);
		mods.to(544, 552, 'localrotateZ', 0, 'cubeOut');
		mods.to(544, 552, 'transformY', base, 'cubeOut');
		mods.to(540, 548, 'transformX', 0, 'cubeOut');
		mods.to(540, 548, 'sudden', 0.75, 'quartInOut', 0);
		mods.to(540, 548, 'suddenOffset', 2, 'quartInOut', 0);
		mods.to(790, 800, 'opponentSwap', 0, 'quartInOut');
		mods.to(790, 800, 'sudden', 0, 'quartInOut', 0);
		mods.to(800, 804, 'tipsy', 0.2, 'backOut', 0);
		for (i in 0...8)
		{
			var s:Int = 800 + i * 8;
			mods.at(s, 'drunk', 1);
			mods.to(s, s + 8, 'drunk', 0, 'cubeOut');
		}
		for (i in 0...12)
		{
			var s:Int = 864 + i * 4;
			mods.at(s, 'drunk', 1);
			mods.to(s, s + 4, 'drunk', 0, 'backOut');
			mods.at(s, 'tipsy', 0.5);
			mods.to(s, s + 4, 'tipsy', 0, 'cubeOut');
		}
		mods.to(924, 928, 'opponentSwap', 0.5, 'backIn');
		mods.to(924, 928, 'localrotateX', down ? 0 : 180 * rad, 'cubeIn');
		mods.at(924, 'localrotateY', -360 * rad);
		mods.to(924, 928, 'localrotateY', 0, 'circOut');
		mods.to(928, 932, 'localrotateX', (down ? -55 : 125) * rad, 'backOut');
		mods.to(928, 932, 'sudden', 1, 'backOut');
		mods.to(928, 932, 'suddenOffset', 2.5, 'backOut');
		mods.to(928, 932, 'drunk', 0.5, 'backOut');
		mods.to(928, 932, 'tipsy', 0.1, 'backOut');
		mods.to(928, 932, 'boost', 0.05, 'backOut');
		mods.to(928, 932, 'beat', 0.25, 'backOut');
		mods.to(928, 932, 'confusion', 360, 'cubeOut', 0);
		mods.to(928, 932, 'confusion', -360, 'cubeOut', 1);
		mods.at(932, 'confusion', 0);
		mods.at(1056, 'localrotateY', -360 * rad);
		mods.to(1056, 1060, 'localrotateY', 0, 'circOut');
		mods.to(1056, 1060, 'confusion', 360, 'cubeOut', 0);
		mods.to(1056, 1060, 'confusion', -360, 'cubeOut', 1);
		mods.at(1060, 'confusion', 0);
		at(927, function() turn(['miniBeat', 'rotate'], true));
		mods.to(1184, 1192, 'opponentSwap', 0, 'backOut');
		mods.to(1184, 1192, 'transformX', 0, 'backOut');
		mods.to(1184, 1192, 'transformY', base, 'quartOut');
		mods.to(1184, 1192, 'localrotateZ', 0, 'backOut');
		mods.to(1184, 1192, 'drunk', 0, 'backOut');
		mods.to(1184, 1192, 'localrotateX', down ? 0 : 360 * rad, 'backOut');
		mods.to(1184, 1188, 'beat', 0, 'backOut');
		mods.to(1184, 1192, 'confusion', 360, 'cubeOut', 0);
		mods.to(1184, 1192, 'confusion', -360, 'cubeOut', 1);
		mods.at(1192, 'confusion', 0);
		mods.at(1192, 'localrotateX', 0);
		at(1185, function() turn(['miniBeat', 'rotate'], false));
	}

	override function update(elapsed:Float)
	{
		var step:Float = Conductor.songPosition / Conductor.stepCrochet;
		var first:Bool = step >= 432 && step < 543;
		var second:Bool = step >= 928 && step < 1184;
		if (mods != null && (first || second) && !play.paused)
		{
			wave += elapsed * 2;
			var swing:Float = Math.sin(wave * 2);
			var turnZ:Float = first ? 0.1 : 0.25;
			mods.live('transformX', swing * -67, 0);
			mods.live('transformX', swing * 67, 1);
			mods.live('localrotateZ', swing * -turnZ, 0);
			mods.live('localrotateZ', swing * turnZ, 1);
			if (second) mods.live('transformY', MewMods.scrollY() + swing * (ClientPrefs.data.downScroll ? -30 : 30));
		}
		super.update(elapsed);
	}
}
