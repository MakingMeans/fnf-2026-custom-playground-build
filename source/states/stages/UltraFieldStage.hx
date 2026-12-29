package states.stages;

import objects.Note;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.GorefieldStage.GorefieldColor;

/**
 * Ultra Field (Gorefield; escenario "gorefield-ultrasansfield", el ultrasansfield del mod), 17/11/2026. Port de
 * data/stages/ultrasansfield.xml/.hx y de songs/ultra field/scripts/modchart_ultra.hx (song_mechanic.hx y lo comun de
 * Gorefield estan en GorefieldStage).
 *
 *  - Escenario (en el orden del XML): viñeta (zoomFactor 0, detras de todo, se tine con las flechas del rival), Ultra
 *    Sansfield, la caja negra de la batalla, BF, el marco cuadro_ULTRA y un negro a pantalla completa que se funde en
 *    298 pasos.
 *  - La gracia: una camara `ultraCam` de 1280x1280 girada 90 grados POR DEBAJO de camGame (que pasa a fondo
 *    transparente). Las flechas del rival y sus notas viven en ella: sus flechas quedan en el borde derecho, en
 *    vertical, y sus notas cruzan la pantalla de izquierda a derecha por detras del escenario. Siempre en upscroll
 *    dentro de la camara (en el mod el downscroll volteaba camHUD, no esta camara). Con "flechas del rival"
 *    desactivado en las opciones no se ven.
 *  - Shaders (sin ellos si estan desactivados): ultraCam con warp 3 + glow 20 que laten en cada compas; camGame con
 *    warp 1.25 + aberracion cromatica (cada 2 pulsos en los pasos 384-768 y 1024-1681, mas fuerte en 1152-1408) + glow
 *    que destella en cada pulso en 1152-1408 y 1552-1681; camHUD con ese mismo glow.
 *  - Entrada: zoom +0.9 que vuelve en 248 pasos, HUD oculto hasta el paso 252, la camara un poco mas abajo en BF y
 *    mas arriba en el rival hasta entonces. HUD balanceandose (1024-1681), zooms y paneos del modchart, final a negro.
 *  - Rotulo Ultra-Field a los 23 s (intro-title-card.json).
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
@:access(flixel.FlxCamera)
class UltraFieldStage extends GorefieldStage
{
	static inline final IMAGES:String = 'gorefield/stages/patella/';

	var ultraCam:FlxCamera;
	var overlay:FlxSprite;
	var blackBox:FlxSprite;
	var frame:FlxSprite;
	var black:FlxSprite;
	var overlayColor:GorefieldColor;

	// shaders (modchart_ultra.hx)
	var warpUltra:ErrorHandledRuntimeShader; // chromaticWarpShader
	var warpGame:ErrorHandledRuntimeShader; // chromaticWarpShader2
	var chromatic:ErrorHandledRuntimeShader;
	var glowUltra:ErrorHandledRuntimeShader; // glowShader
	var glowGame:ErrorHandledRuntimeShader; // glowShader2
	var measureTweens:Array<FlxTween>;
	var beatTweens:Array<FlxTween>;
	var aberrationTween:FlxTween;

	var doUltraFlashes:Bool;
	var glowThingy:Bool;
	var aberrationStuff:Bool;
	var totalTime:Float;
	var coolSineMulti:Float;
	var coolSineX:Bool;
	var coolSineY:Bool;

	override function create()
	{
		super.create();
		stageZoom = 0.8;
		healthBarColor = 'gray';
		gameOverMusic = 'gorefield/gameover_sansfield_loop';
		gameOverEnd = 'gorefield/gameover_sansfield_end';
		gameOverBpm = 148;
		// revision del usuario (16/12/2026): las Blue y Orange castigan el doble que en el mod (solo aqui)
		specialDamageMult = 2;

		measureTweens = [];
		beatTweens = [];
		doUltraFlashes = true;
		glowThingy = aberrationStuff = coolSineX = coolSineY = false;
		totalTime = 0;
		coolSineMulti = 0.8;
		overlayColor = new GorefieldColor(FlxColor.WHITE);

		// ultraCam por debajo de camGame (el mod quitaba camGame y camHUD, anadia la suya y los volvia a poner)
		ultraCam = new FlxCamera(0, Std.int(FlxG.height / 2 - FlxG.width / 2), FlxG.width, FlxG.width);
		ultraCam.angle = 90;
		FlxG.cameras.add(ultraCam, false);
		FlxG.game.setChildIndex(ultraCam.flashSprite, FlxG.game.getChildIndex(camGame.flashSprite));
		camGame.bgColor = FlxColor.TRANSPARENT;

		// viñeta: primera del XML (detras del rival), zoomFactor 0
		overlay = stageSprite(IMAGES + 'pure_vignette', 0, 0, 0);
		keepScreenSize(overlay);
		add(overlay);
	}

	override function createPost()
	{
		super.createPost();
		// en el orden del XML: rival, caja negra, BF, marco, negro a pantalla completa
		blackBox = solid(40, 60, 820, 350, FlxColor.BLACK);
		addBehindBF(blackBox);
		frame = stageSprite(IMAGES + 'cuadro_ULTRA', 0, 0);
		add(frame);
		black = solid(-640, -360, 2560, 1440, FlxColor.BLACK, 0);
		add(black);
		addRatings();

		ultraNotes();
		camHUD.alpha = 0;
		moveCamOffset(dad, 0, -100);
		moveCamOffset(boyfriend, 0, 100);

		warpUltra = makeShader('gorefield-warp', ['distortion' => 3.0]);
		warpGame = makeShader('gorefield-warp', ['distortion' => 1.25]);
		chromatic = makeShader('gorefield-chromaticWarp', ['distortion' => 0.0]);
		glowUltra = makeShader('gorefield-glow', ['size' => 20.0, 'dim' => 0.6]);
		glowGame = makeShader('gorefield-glow', ['size' => 0.0, 'dim' => 2.2]);
		setCameraShaders(ultraCam, [warpUltra, glowUltra]);
		setCameraShaders(camGame, [warpGame, chromatic, glowGame]);
		setCameraShaders(camHUD, [glowGame]);
	}

	/** ultraNotes() del mod: las flechas del rival en ultraCam, centradas y arriba (borde derecho al girarla). */
	function ultraNotes()
	{
		var visible:Bool = ClientPrefs.data.opponentStrums;
		for (i => strum in play.opponentStrums.members)
		{
			FlxTween.cancelTweensOf(strum);
			strum.x = (FlxG.width / 2 - Note.swagWidth * 2) + Note.swagWidth * i;
			strum.y = 0;
			strum.downScroll = false;
			strum.alpha = visible ? 1 : 0;
			strum.cameras = [ultraCam];
		}
		for (note in play.unspawnNotes)
		{
			if (note.mustPress) continue;
			note.cameras = [ultraCam];
			if (note.isSustainNote) note.flipY = false; // Psych las voltea con downscroll
		}
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		totalTime += elapsed;
		var k:Float = Math.min(1, 0.25 * 60 * elapsed);
		var play:PlayState = PlayState.instance;
		// el HUD entero se mece, y con el las flechas: con la carta o el bloque morado, quieto
		var sway:Float = backend.Cards.on('purple') || play.blockOn('purple') ? 0 : coolSineMulti;
		camHUD.angle += ((coolSineY ? 3 * sway * FlxMath.fastSin(totalTime * 2) : 0) - camHUD.angle) * k;
		camHUD.y += ((coolSineY ? FlxMath.fastSin(totalTime * 1.6 + Math.PI * 2) * (9 * sway) : 0) - camHUD.y) * k;
		camHUD.x += ((coolSineX ? FlxMath.fastCos(totalTime * 2 + Math.PI * 2) * (12 * sway) : 0) - camHUD.x) * k;

		// la viñeta se tine con la flecha del rival y aparece mientras canta (mas fuerte desde el paso 1152)
		var anim:String = dad.getAnimationName();
		var singing:Bool = anim == 'singLEFT' || anim == 'singDOWN' || anim == 'singUP' || anim == 'singRIGHT';
		var target:FlxColor = switch (anim)
		{
			case 'singLEFT': 0xFFF122A9;
			case 'singDOWN': 0xFF00FFFF;
			case 'singUP': 0xFF12FA05;
			case 'singRIGHT': 0xFFF9393F;
			default: FlxColor.WHITE;
		}
		overlayColor.fpsLerpTo(target, 1 / 4, elapsed);
		overlay.color = overlayColor.color;
		// el mod multiplicaba la proporcion por elapsed * 32 (y su lerp otra vez por elapsed): a 60 FPS, x 32 / 60
		var ratio:Float = (singing ? 1 / 4 : 1 / 22) * 32 / 60;
		var alpha:Float = singing ? (play.curStep >= 1152 ? 1 : 0.6) : 0;
		overlay.alpha += (alpha - overlay.alpha) * Math.min(1, ratio * 60 * elapsed);
	}

	override function measureEvent(measure:Int)
	{
		if (!doUltraFlashes) return;
		for (tween in measureTweens) if (tween != null) tween.cancel();
		measureTweens = [];
		var step:Float = Conductor.stepCrochet / 1000;
		if (glowUltra != null)
		{
			measureTweens.push(FlxTween.num(0.2, 0.7, step * 4, {ease: FlxEase.quadOut}, function(v:Float) glowUltra.setFloat('dim', v)));
			measureTweens.push(FlxTween.num(40, 20, step * 2, {ease: FlxEase.quadOut}, function(v:Float) glowUltra.setFloat('size', v)));
		}
		if (warpUltra != null)
			measureTweens.push(FlxTween.num(4.5, 3, step * 8, {ease: FlxEase.quadOut}, function(v:Float) warpUltra.setFloat('distortion', v)));
	}

	override function beatEvent(beat:Int)
	{
		var step:Float = Conductor.stepCrochet / 1000;
		if (glowThingy && glowGame != null)
		{
			for (tween in beatTweens) if (tween != null) tween.cancel();
			beatTweens = [
				FlxTween.num(1, 2.2, step * 4, {ease: FlxEase.quadOut}, function(v:Float) glowGame.setFloat('dim', v)),
				FlxTween.num(10, 0, step * 2, {ease: FlxEase.quadOut}, function(v:Float) glowGame.setFloat('size', v))
			];
		}
		if (aberrationStuff && beat % 2 == 0 && chromatic != null)
		{
			if (aberrationTween != null) aberrationTween.cancel();
			var from:Float = (play.curStep >= 1152 && play.curStep < 1408) ? 1.4 : 1.2;
			aberrationTween = FlxTween.num(from, 0, step * 8, {ease: FlxEase.quadOut}, function(v:Float) chromatic.setFloat('distortion', v));
		}
	}

	override function stepEvent(step:Int)
	{
		var stepSec:Float = Conductor.stepCrochet / 1000;
		switch (step)
		{
			case 0:
				lerpCam = false;
				camGame.zoom += 0.9;
				FlxTween.tween(camGame, {zoom: camGame.zoom - 0.9}, stepSec * 248);
				FlxTween.tween(black, {alpha: 0}, stepSec * 298);
			case 252:
				lerpCam = true;
				moveCamOffset(dad, 0, 100);
				moveCamOffset(boyfriend, 0, -100);
				FlxTween.tween(camHUD, {alpha: 1}, stepSec * 4);
			case 384 | 1024:
				aberrationStuff = true;
				if (step == 1024) coolSineX = coolSineY = true;
			case 768 | 1681:
				aberrationStuff = false;
				if (step == 1681)
				{
					coolSineX = coolSineY = glowThingy = false;
					defaultHudZoom += 0.3;
				}
			case 896:
				camFollowChars = false;
				camFollow.y = -100;
				hud.tweenAlpha(0, stepSec * 8);
				play.defaultCamZoom -= 0.25;
			case 906:
				FlxTween.tween(camGame, {zoom: camGame.zoom - 0.2}, stepSec * 109);
				FlxTween.num(defaultHudZoom, 0.85, stepSec * 109, {ease: FlxEase.circOut}, function(v:Float) defaultHudZoom = v);
			case 1016:
				camFollowChars = true;
				hud.tweenAlpha(1, stepSec * 8);
				play.defaultCamZoom += 0.25;
				defaultHudZoom = 1;
			case 1152 | 1552:
				glowThingy = true;
			case 1408:
				camHUD.alpha = 0;
				hud.tweenAlpha(0.3, stepSec * 2);
				glowThingy = false;
			case 1420:
				FlxTween.tween(camHUD, {alpha: 1}, stepSec * 4);
			case 1424:
				coolSineMulti = 1.3;
				defaultHudZoom -= 0.3;
			case 1648:
				play.defaultCamZoom += 0.4;
				moveCamOffset(boyfriend, 0, 120);
			case 1692:
				play.defaultCamZoom -= 0.4;
				moveCamOffset(boyfriend, 0, -120);
			case 1696:
				camFollowChars = false;
				zoomDisabled = true;
				camFollow.y = -100;
				FlxTween.tween(camHUD, {alpha: 0}, stepSec * 4);
				FlxTween.tween(camGame, {zoom: camGame.zoom - 0.6}, stepSec * 128);
			case 1824:
				camGame.visible = camHUD.visible = ultraCam.visible = false;
		}
	}

	override function destroy()
	{
		if (ultraCam != null && FlxG.cameras.list.contains(ultraCam)) FlxG.cameras.remove(ultraCam);
		ultraCam = null;
		super.destroy();
	}
}
