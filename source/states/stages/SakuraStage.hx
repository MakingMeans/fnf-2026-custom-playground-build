package states.stages;

/**
 * Daisuki (FNF 2024 Copy-Paste; tools/ports/copy_paste_songs.py), el bosque de cerezos. De sus scripts (sakura.lua, sCRIPT.lua
 * y los eventos quitarhud, volverhud, Image Flash e Image FlashD):
 *  - Empieza en negro, que tarda 16 s en irse, sin HUD hasta los 23 s y casi sin vida (0,01 de 2).
 *  - Al final, negro y la carta de los dos en cinco pantallas.
 * El resto (zooms, Cinematics, asomarse 12,5 px), en CopyPasteStage.
 */
@:access(states.PlayState)
class SakuraStage extends CopyPasteStage
{
	var curtain:FlxSprite;
	/** La carta del final, encima de todo: una imagen por evento. */
	var words:FlxSprite;

	override function create()
	{
		replaySteps = true; // la cortina negra se va en el paso 1
		super.create();
		lean = 12.5;
		add(sprite('sakura/forest', -500, -160));
		useCinematics();
	}

	override function createPost()
	{
		super.createPost();
		var overlay:FlxSprite = sprite('sakura/overlay', -500, -160);
		overlay.scale.set(5, 5);
		overlay.updateHitbox();
		add(overlay);

		curtain = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		curtain.scale.set(FlxG.width, FlxG.height);
		curtain.updateHitbox();
		words = sprite('sakura/words1', 0, 0, 0);
		words.visible = false;
		for (spr in [curtain, words])
		{
			spr.scrollFactor.set();
			spr.cameras = [camOther];
			add(spr);
		}

		camHUD.alpha = 0;
		play.health = 0.01;
		hudFont('copypaste-despair.ttf', [play.scoreTxt, play.botplayTxt, play.timeTxt]);
		for (i in 2...6) Paths.image('${CopyPasteStage.KEY}/sakura/words$i');
	}

	override function stepHit()
	{
		if (curStep == 1) FlxTween.tween(curtain, {alpha: 0}, 16);
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		switch (eventName)
		{
			case 'quitarhud' | 'volverhud':
				FlxTween.cancelTweensOf(camHUD, ['alpha']);
				FlxTween.tween(camHUD, {alpha: eventName == 'volverhud' ? 1 : 0}, 0.1);
			case 'Image Flash': // "negro"
				FlxTween.cancelTweensOf(curtain);
				curtain.alpha = 1;
			case 'Image FlashD': // "pereba1" a "pereba5"
				words.loadGraphic(Paths.image('${CopyPasteStage.KEY}/sakura/words${value1.charAt(value1.length - 1)}'));
				words.visible = true;
		}
	}
}
