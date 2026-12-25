package states.stages;

/**
 * Daisuki (FNF 2024 Copy-Paste; tools/ports/copy_paste_songs.py), el bosque de cerezos. De sus scripts (sakura.lua, sCRIPT.lua
 * y los eventos quitarhud, volverhud, Image Flash e Image FlashD):
 *  - Empieza en negro, que tarda 16 s en irse, sin HUD hasta los 23 s y casi sin vida (0,01 de 2).
 *  - Al final, negro y la carta de los dos en cinco pantallas.
 * Comparada con el juego de verdad (*Blueball's Incident*, 24/12/2026): la rival va en el sitio de GF, y GF, escondida; y sus flechas son negras, con las notas en
 * cuatro colores apagados.
 * El resto (zooms, Cinematics, asomarse 12,5 px), en CopyPasteStage.
 */
@:access(states.PlayState)
class SakuraStage extends CopyPasteStage
{
	var curtain:FlxSprite;
	/** La carta del final, encima de todo: una imagen por evento. */
	var words:FlxSprite;
	/** Los colores de las cuatro notas, y el que deja casi negras las flechas quietas (su dibujo es gris azulado). */
	static final COLORS:Array<FlxColor> = [0xFFC23C94, 0xFF3AA5AC, 0xFF38A32C, 0xFFA82A2A];
	static inline final DARK:FlxColor = 0xFF8C6A67;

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
		// en el mod se llama `gf-post`, y Psych pone a un rival «gf...» en el sitio de la novia y la esconde a ella; aqui, `cp-gf-post`, y no lo hacia
		dad.setPosition(play.GF_X, play.GF_Y);
		dad.scrollFactor.set(0.95, 0.95);
		dad.danceEveryNumBeats = 2;
		if (gf != null) gf.visible = false;
		for (note in play.unspawnNotes)
			if (note.rgbShader != null && note.rgbShader.enabled && note.blockColor.length < 1)
			{
				var color:FlxColor = COLORS[note.noteData % 4];
				note.rgbShader.r = note.noteSplashData.r = color;
				note.rgbShader.g = note.noteSplashData.g = FlxColor.interpolate(color, FlxColor.WHITE, 0.25);
				note.rgbShader.b = note.noteSplashData.b = 0xFF120A10;
			}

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

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		for (group in [play.opponentStrums, play.playerStrums]) for (lane => strum in group.members)
		{
			if (!strum.useRGBShader) continue;
			strum.rgbShader.r = strum.rgbShader.g = 0xFF120A10; // al pulsar: negra con el borde de su color
			strum.rgbShader.b = COLORS[lane % 4];
			strum.color = strum.animation.curAnim == null || strum.animation.curAnim.name == 'static' ? DARK : FlxColor.WHITE;
		}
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
