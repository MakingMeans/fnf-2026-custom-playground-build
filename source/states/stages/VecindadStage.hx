package states.stages;

import objects.Note;

/**
 * Su Vecindad (FNF 2024 Copy-Paste; tools/ports/copy_paste_songs.py), el patio de la vecindad. De sus scripts:
 *  - vecindad.lua y el evento XD: el patio con Quico y GF detras, o el primer plano del barril (valor 1 = "2"), en el que BF
 *    no se ve.
 *  - script.lua: Quico no sale hasta el paso 895 (hasta entonces baila detras); dos barras negras del 895 al 1439, tres
 *    destellos y el final a oscuras.
 *  - aaa.lua: cada nota de los rivales quita 0,014 de vida si queda mas de 0,4.
 * El resto (zooms, golpes de camara, asomarse 12,5 px), en CopyPasteStage.
 */
@:access(states.PlayState)
class VecindadStage extends CopyPasteStage
{
	static inline final BAR_HEIGHT:Int = 100;
	static inline final BARS_IN:Int = 895;
	static inline final BARS_OUT:Int = 1439;

	var yard:FlxSprite;
	var yardPov:FlxSprite;
	var quicoBack:FlxSprite;
	var gfBack:FlxSprite;
	var top:FlxSprite;
	var bottom:FlxSprite;

	override function create()
	{
		super.create();
		lean = 12.5;
		replaySteps = true;
		boomEvery = 4;
		add(yard = sprite('vecindad/yard', -600, 200));
		add(quicoBack = animated('vecindad/quico-bg', 'Quico_Background Idle', -700, 200, 15));
		add(gfBack = animated('vecindad/gf-bg', 'GF Idle', 600, 800, 15));
		add(yardPov = sprite('vecindad/yard-pov', -600, 200));
		yardPov.visible = false;
		top = hudBox(0, -BAR_HEIGHT, FlxG.width, BAR_HEIGHT);
		bottom = hudBox(0, FlxG.height, FlxG.width, BAR_HEIGHT);
	}

	override function createPost()
	{
		super.createPost();
		gf.visible = false;
		hudFont('copypaste-despair.ttf', [play.scoreTxt, play.botplayTxt, play.timeTxt]);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (play.paused || curStep < BARS_IN) return;
		// en el mod se relanzaba un tween de 1 s en cada paso: se acercan cada vez mas despacio
		var inside:Bool = curStep < BARS_OUT;
		var move:Float = 1 - Math.exp(-elapsed * play.playbackRate);
		top.y = FlxMath.lerp(top.y, inside ? -30 : -BAR_HEIGHT - 5, move);
		bottom.y = FlxMath.lerp(bottom.y, inside ? FlxG.height - 70 : FlxG.height + 5, move);
	}

	override function stepHit()
	{
		switch (curStep)
		{
			case 640 | 1439:
				flash();
			case BARS_IN:
				flash();
				gf.visible = boyfriend.visible = true;
			case 1824:
				FlxTween.tween(camHUD, {alpha: 0}, 1.1);
			case 1954:
				camGame.visible = false;
		}
	}

	function flash() if (ClientPrefs.data.flashing) camHUD.flash(FlxColor.WHITE, 1.6, null, true);

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName != 'XD') return;
		var close:Bool = value1 == '2';
		yardPov.visible = close;
		yard.visible = gfBack.visible = !close;
		quicoBack.visible = false; // al volver, Quico ya esta delante
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (play.health > 0.4) play.drainHealth(0.014);
	}
}
