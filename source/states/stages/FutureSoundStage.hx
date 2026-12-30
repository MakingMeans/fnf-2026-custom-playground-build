package states.stages;

import backend.Cards;

/**
 * Future Sound (Hatsune Miku: Project Funkin, escenario concert2): canta solo Miku, sin rival ni barra de vida, con las
 * flechas del jugador hacia la izquierda y tres pantallas que entran en el HUD (stages/concert2.lua).
 * La cancion no trae voces aparte.
 */
@:access(states.PlayState)
class FutureSoundStage extends ProjectFunkinStage
{
	/** Lo que el Lua mueve las flechas a la izquierda. */
	static inline final STRUM_SHIFT:Float = -465;

	var crowd:FlxSprite;
	var screenOne:FlxSprite;
	var screenTwo:FlxSprite;
	var screenThree:FlxSprite;
	var strumsPlaced:Bool;

	override function create()
	{
		super.create();
		strumsPlaced = false;

		add(crowd = sprite('fs-crowd', -104, -104, 0.8, 1, 1, 'crowd'));
		add(sprite('fs-front', -109, 990, 1.1));
		addBars();

		// las tres pantallas, en el HUD y por detras de las flechas
		add(screenOne = hudScreen('fs-one', -1400, 1020, 'miku_event_one', false));
		add(screenTwo = hudScreen('fs-two', 1460, -40, 'eventtwo', false));
		add(screenThree = hudScreen('fs-three', 1480, -40, 'eventthree', true));
	}

	function hudScreen(name:String, x:Float, y:Float, prefix:String, loop:Bool):FlxSprite
	{
		var spr:FlxSprite = sprite(name, x, y, 1, 0.8, 0.8, prefix, loop);
		spr.cameras = [camHUD];
		return spr;
	}

	override function createPost()
	{
		add(makeGradient());
		add(endBlack = cover(FlxColor.BLACK, 0, camOther));

		dad.visible = dad.active = false;
		boyfriend.scrollFactor.set(1.1, 1.1);

		play.healthBar.alpha = play.iconP1.alpha = play.iconP2.alpha = 0;
		play.scoreTxt.size = 27;
		play.scoreTxt.y -= 25;
		// donde estara al empezar; sin GF, Psych la dejaba en el (0, 0), muy arriba (el usuario, 30/12/2026)
		moveCamera(false);
		camGame.snapToTarget();
	}

	override function startSong() moveCamera(false);

	override function updatePost(elapsed:Float)
	{
		if (!strumsPlaced && play.playerStrums.length > 0) placeStrums();
	}

	/** onCountdownStarted del Lua: las del rival no se ven y las del jugador van a la izquierda (no con las flechas en medio). */
	function placeStrums()
	{
		strumsPlaced = true;
		for (strum in play.opponentStrums) strum.visible = false;
		if (ClientPrefs.data.middleScroll || Cards.on('purple')) return;
		for (strum in play.playerStrums) strum.x += STRUM_SHIFT;
	}

	override function beatHit()
	{
		screenOne.animation.play('loop', true);
		if (curBeat % 2 != 0) return;
		crowd.animation.play('loop', true);
		screenTwo.animation.play('loop', true);
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'screenScream': // entra por la izquierda, destella el HUD y a los 2 s se va
				slide(screenOne, -150, 20, 1.5);
				new FlxTimer().start(0.2, function(_) flash(camHUD, 1));
				new FlxTimer().start(2, function(_) slide(screenOne, -1400, 1020, 3));
			case 'tweenScreenR':
				slide(value1 == 'screenR2' ? screenThree : screenTwo, flValue2, null, 1.5);
			case 'bye':
				new FlxTimer().start(0.1, function(_) slide(screenTwo, 1460, null, 1.5));
			default:
				super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		}
	}

	function slide(spr:FlxSprite, x:Float, ?y:Float, duration:Float)
	{
		FlxTween.cancelTweensOf(spr);
		FlxTween.tween(spr, y == null ? {x: x} : {x: x, y: y}, duration, {ease: FlxEase.cubeOut});
	}
}
