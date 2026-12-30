package states.stages;

import backend.Cards;
import objects.Character;
import objects.HealthIcon;
import objects.Note;
import objects.StrumNote;
import flixel.tweens.FlxTween.FlxTweenType;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import psychlua.LuaUtils;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.SonicSplashes;
import states.stages.objects.SonicSplashes.SonicSplashStyle;
import states.stages.objects.SonicStartScreen;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * "You Can't Run" (Vs Sonic.exe, carpeta STORY MODE), escenario "you-cant-run". Port de stages/you-cant-run.hx y de
 * data/you-cant-run/*.lua y *.hx del mod (tools/ports/sonic_exe_extras.py):
 *  - Fondo de rocas (yrc/...) con tres variantes: normal, pixel (pasos 528-800, la cueva a x4 sin suavizado, GF flotando
 *    con su trozo de suelo) y cristal (desde el paso 800). El evento "ycrEvents stageMode PixelMode/CrystalMode" cambia
 *    de variante: personajes pixel a x4, puntos de camara, zoom fijo a 1 en la parte pixel, PlayState.stageUI pixel y
 *    las flechas y notas recargadas con la skin pixel (pixelUI/sonic_exe/NOTE_assets).
 *  - "ycrEvents vignetteMode" (viñeta roja en camOther: slow, none, 1beat, 2beat), "ycrEvents tweenCamHUDAlpha" y
 *    "ycrEvents dadAnimSuffix" (el "Set Property dad.animSuffix" del mod: sufijo de las animaciones del rival, en sus notas y en
 *    los eventos Play Animation: la risa de 2:19 es la enfadada).
 *  - shaders.hx: aberracion cromatica y glitch en la camara del juego (solo mientras no valen 0), con los eventos
 *    chromFlash y glitchFlash. FlashCamera: destello de color con su fundido.
 *  - Phantom Note: nota del rival en la fila del jugador (textura de Dani); el bot no la toca y no cuenta como fallo,
 *    pero pulsarla quita 0,3 de vida en el acto (nuestro: mas castigo) y otra vez vida durante 10 s (se acumula). Con
 *    la carta azul no quita nada.
 *  - sonicHUD.lua: en la parte pixel, HUD pixel (puntos, tiempo, fallos y vida de los dos con iconos pixel).
 *  - "Swap Pixel Combo": splashes de sangre pixel y vuelta a los normales.
 *  - En los pasos 528-800 las flechas del rival no se ven; desde el 800 tiemblan y su icono se enfada; en 1192-1418 las
 *    flechas giran cada pocos pasos (ni tiemblan ni giran con la carta morada).
 *  - video.lua: la primera vez, el video YRC antes de la cancion; al acabar, siempre, el de Triple Trouble.
 *  - StartScreen.lua (tipo slide) y su game over (YouCantRunGameOver).
 */
@:access(states.PlayState)
@:access(states.stages.objects.SonicSplashes)
class YouCantRunStage extends SonicStage
{
	static inline final STAGE:String = 'you-cant-run/stage/';
	static inline final BF_PIXEL:String = 'you-cant-run-bf-pixel';
	static inline final DAD_PIXEL:String = 'you-cant-run-xeno-pixel';
	static inline final GF_PIXEL:String = 'you-cant-run-gf-pixel';
	static inline final ANGRY_ICON:String = 'you-cant-run-xeno-angry';
	/** El rival se enfada (icono, flechas que tiemblan) desde este paso; antes, desde el 528, sus flechas no se ven. */
	/**
	 * Phantom Note pulsada: vida que quita en el acto (revision del usuario, 16/12/2026: "mas penalizable"), ademas del
	 * drenaje de 10 s del mod (0,3 por nota, acumulable). Con la carta azul, nada.
	 */
	static inline final PHANTOM_HIT:Float = 0.3;
	static inline final HIDE_STEP:Int = 528;
	static inline final ANGRY_STEP:Int = 800;

	var normalBG:Array<FlxSprite>;
	var pixelBG:Array<FlxSprite>;
	var crystalBG:Array<FlxSprite>;
	var pixelFloorRight:FlxSprite;
	var glow:FlxSprite;
	var frontSprites:Array<FlxSprite>;
	var vignette:FlxSprite;
	var vignetteMode:String;
	var flashSprite:FlxSprite;

	var pixel:Bool;
	var crystal:Bool;
	var canGFFloat:Bool;
	var floatTimer:Float;
	var shakeIntensity:Float;
	var dadSuffix:String;
	var oppHidden:Bool;
	var angry:Bool;
	var strumShake:Array<FlxPoint>;
	var pixelHUD:YouCantRunPixelHUD;
	var pixelSplashes:Bool;

	var phantomDrop:Float;
	var phantomTime:Float;

	var chrom:ErrorHandledRuntimeShader;
	var glitch:ErrorHandledRuntimeShader;
	var shaderFilters:Map<ErrorHandledRuntimeShader, ShaderFilter>;
	var chromValue:Float;
	var glitchValue:Float;
	var glitchTime:Float;
	var chromTween:FlxTween;
	var glitchTween:FlxTween;

	var firstPlay:Bool;
	var endVideoDone:Bool;
	var gameOver:YouCantRunGameOver;

	override function create()
	{
		super.create();
		// mas de 600 MB de imagenes (rocas de 3603x2155, atlas de Xeno y BF): solo en la grafica
		Paths.forceGPUCaching = true;
		splashStyle = SonicSplashes.blood();
		hudFrame = 'sonic_exe/hud/hud_general'; // customHealthBar.lua
		hudFrameOffset.set(-190, -65);
		play.songCard = false; // su pantalla de inicio (StartScreen)
		firstPlay = !PlayState.seenCutscene;
		if (!firstPlay) play.skipCountdown = true; // StartScreen.lua: al reintentar, ni titulo ni espera
		endVideoDone = false;
		pixel = crystal = canGFFloat = false;
		cueAt(144, restZoom); // events.json suelta aqui (15,4 s) el "Tween Camera Zoom" a 1,2: vuelve al plano de 0,65
		floatTimer = 0;
		shakeIntensity = 0.005;
		vignetteMode = 'none';
		dadSuffix = '';
		oppHidden = angry = pixelSplashes = false;
		phantomDrop = phantomTime = 0;
		chromValue = glitchValue = glitchTime = 0;
		shaderFilters = new Map();
		gameOver = new YouCantRunGameOver();
		GameOverSubstate.custom = gameOver;

		// generalBG
		add(bgSprite('vc', -420, -745, 1.2, 1.2, 0.85, 0.85));
		add(bgSprite('sky', -650, -520, 1.1, 1.1, 0.87, 0.87));
		add(bgSprite('backBackRocks', -754, -644, 1, 1.6, 0.9, 0.9));
		add(bgSprite('middleRocks', -1120, -740, 1, 1.05, 0.92, 0.92));
		add(bgSprite('middleRocks', -1650, -740, 1, 1, 0.95, 0.95));
		add(bgSprite('middleRocks', -650, -740, 1, 1, 0.965, 0.965));
		// normalBG, pixelBG y crystalBG (los de delante van en createPost, encima de los personajes)
		normalBG = [bgSprite('backRocks', -900, -520, 0.9, 1, 0.98, 0.98), bgSprite('floor', -850, -520)];
		pixelBG = [
			bgSprite('caverna', 520, -250, 4, 4, 1, 1, 'caverna_gif', true),
			bgSprite('fondocaberna', 0, -260, 4, 4, 0.9, 0.9, null, true),
			pixelFloorRight = bgSprite('piso2', 790, 330, 4, 4, 0.9, 0.9, null, true),
			bgSprite('piso', 340, 430, 4, 4, 1, 1, 'piso_gif', true)
		];
		crystalBG = [bgSprite('backRocksCrystal', -900, -520, 0.9, 1, 0.98, 0.98), bgSprite('floorCrystal', -850, -520)];
		for (spr in normalBG) add(spr);
		for (spr in pixelBG)
		{
			spr.visible = false;
			add(spr);
		}
		for (spr in crystalBG)
		{
			spr.visible = false;
			add(spr);
		}
		var frontRocks:FlxSprite = bgSprite('frontRocks', -850, -680, 1, 1, 0.8, 1);
		normalBG.push(frontRocks);
		var frontCrystal:FlxSprite = bgSprite('frontRocksCrystal', -850, -680, 1, 1, 0.8, 1);
		frontCrystal.visible = false;
		glow = bgSprite('glow', 100, 500, 2.5, 1.5, 1.2, 1.2);
		glow.visible = false;
		crystalBG.push(frontCrystal);
		crystalBG.push(glow);
		frontSprites = [frontRocks, frontCrystal, glow];

		setStartCallback(introVideo);
		setEndCallback(endVideo);
	}

	/** createSprite() del mod: la escala va sin updateHitbox (crece desde el centro). */
	function bgSprite(name:String, x:Float, y:Float, scaleX:Float = 1, scaleY:Float = 1, scrollX:Float = 1, scrollY:Float = 1,
			?anim:String, pixelArt:Bool = false):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		if (anim != null)
		{
			spr.frames = Paths.getSparrowAtlas(STAGE + name);
			spr.animation.addByPrefix('idle', anim, 24, true);
			spr.animation.play('idle', true);
		}
		else spr.loadGraphic(Paths.image(STAGE + name));
		spr.scale.set(scaleX, scaleY);
		spr.scrollFactor.set(scrollX, scrollY);
		spr.antialiasing = pixelArt ? false : ClientPrefs.data.antialiasing;
		return spr;
	}

	override function createPost()
	{
		// Phantom Note (antes de super.createPost: los splashes miran noteSplashData.disabled)
		for (note in play.unspawnNotes)
		{
			if (note.noteType != 'Phantom Note') continue;
			note.badNote = true;
			note.texture = 'you-cant-run/phantom';
			note.noteSplashData.disabled = true;
			note.ignoreNote = true;
			note.noAnimation = true;
			note.hitHealth = 0;
			note.ratingDisabled = true;
		}
		super.createPost();

		vignette = new FlxSprite().loadGraphic(Paths.image('sonic_exe/VG'));
		vignette.color = 0xFFFF0000;
		vignette.alpha = 0;
		vignette.cameras = [camOther];
		add(vignette);
		for (spr in frontSprites) add(spr);

		// onCreatePost del escenario: HUD oculto hasta "tweenCamHUDAlpha", camara apartada y muy cerca
		camHUD.alpha = 0;
		camGame.targetOffset.set(-500, 0);
		play.defaultCamZoom = camGame.zoom = 1.4;
		if (gf != null) gf.scrollFactor.set(1, 1);
		if (!firstPlay) camGame.snapToTarget();

		pixelHUD = new YouCantRunPixelHUD(play);
		// lo que sale a mitad de cancion, ya cargado
		SonicSplashes.precache('BloodSplashPixel', 'BloodSplashPixelHOLD');
		for (part in ['sick', 'good', 'bad', 'shit', 'combo']) Paths.image('pixelUI/$part-pixel');
		for (i in 0...10) Paths.image('pixelUI/num$i-pixel');
		Paths.image('pixelUI/sonic_exe/NOTE_assets');
		Paths.image('pixelUI/sonic_exe/NOTE_assetsENDS');
		Paths.image('icons/icon-$ANGRY_ICON');
		Paths.sound('you-cant-run/phantom');
		SonicStartScreen.precache('you-cant-run/StartScreen');

		if (ClientPrefs.data.shaders)
		{
			glitch = play.createRuntimeShader('you-cant-run-glitchChromatic');
			glitch.setFloat('iTime', 0);
			glitch.setFloat('GLITCH', 0);
			chrom = play.createRuntimeShader('you-cant-run-ChromaticAbberation');
			chrom.setFloat('amount', 0);
			for (shader in [glitch, chrom]) shaderFilters.set(shader, new ShaderFilter(shader));
		}
	}

	// ---------------------------------------------------------------- videos y pantalla de inicio (video.lua)
	function introVideo()
	{
		var video = firstPlay ? play.startVideo('you-cant-run/YRC') : null;
		if (video == null)
		{
			startCountdown();
			return;
		}
		camGame.visible = camHUD.visible = false;
		// al acabar (o saltarlo) empieza la cuenta atras: con ella, la pantalla de inicio
		var onEnd:Void->Void = video.finishCallback;
		video.finishCallback = video.onSkip = function()
		{
			camGame.visible = camHUD.visible = true;
			camGame.snapToTarget();
			SonicStartScreen.slide(play, 'you-cant-run/StartScreen');
			onEnd();
		};
	}

	function endVideo()
	{
		if (!endVideoDone)
		{
			endVideoDone = true;
			play.endingSong = true; // al acabar el video, startAndEnd() termina la cancion
			if (play.startVideo('you-cant-run/tripletrouble') != null)
			{
				camGame.visible = camHUD.visible = false;
				return;
			}
		}
		endSong();
	}

	// ---------------------------------------------------------------- cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (glitch != null)
		{
			glitchTime += elapsed / 1000; // asi en el mod
			glitch.setFloat('iTime', glitchTime);
		}
		// Phantom Note: quita vida mientras dure (a 120 fps, healthDrop por fotograma)
		if (phantomTime > 0)
		{
			phantomTime -= elapsed;
			if (!play.isDead) play.drainHealth(phantomDrop * elapsed * 120);
			if (phantomTime <= 0) phantomDrop = phantomTime = 0;
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		floatTimer += elapsed;
		if (canGFFloat && gf != null)
		{
			gf.setPosition(580 + FlxMath.fastCos(floatTimer * 0.5) * 10, 60 + FlxMath.fastSin(floatTimer) * 10);
			if (pixelFloorRight != null) pixelFloorRight.setPosition(gf.x + 150, gf.y + 100);
		}
		if (pixel)
		{
			play.camZooming = false;
			camGame.zoom = 1;
		}
		syncNotes();

		if (strumShake != null)
			for (i => strum in play.opponentStrums.members)
				if (strum != null && i < strumShake.length)
				{
					strum.x = strumShake[i].x + FlxG.random.float(-2.75, 2.75);
					strum.y = strumShake[i].y + FlxG.random.float(-2.75, 2.75);
				}

		var showPixelHUD:Bool = curBeat >= 132 && curBeat < 200;
		if (pixelHUD != null)
		{
			if (showPixelHUD != pixelHUD.shown)
			{
				pixelHUD.show(showPixelHUD);
				if (hud != null) for (part in hud.healthParts()) part.alpha = showPixelHUD ? 0 : 1;
			}
			pixelHUD.update();
		}
		if (curStep >= HIDE_STEP && curStep < ANGRY_STEP && !oppHidden) hideOpponent(true);
		if (curStep >= ANGRY_STEP && !angry) getAngry();
		// game over: BF pixel en la parte pixel
		gameOver.pixel = curStep >= HIDE_STEP && curStep < ANGRY_STEP;
		GameOverSubstate.characterName = gameOver.pixel ? 'you-cant-run-bf-dead-pixel' : 'you-cant-run-bf-dead';
	}

	/**
	 * Las notas normales con la skin de ahora (el onSpawnNote del mod) y, en la parte pixel, el arreglo del mod para el
	 * largo de las notas largas (su motor no las reescalaba al cambiar de skin).
	 */
	function syncNotes()
	{
		var ui:String = PlayState.stageUI;
		for (note in play.notes.members)
		{
			if (note == null || !note.exists) continue;
			if (!note.mustPress && !note.wasGoodHit)
			{
				// playAnim del mod anade dad.animSuffix a lo que le pidan. Las cuatro "Alt Animation" que caen con la ultima risa (2:19) piden
				// "singDOWN-alt-alt", que no existe: no mueven al rival y se ve la risa (aqui la tapaban, 30/12/2026)
				if (!note.extraData.exists('ycrSuffix')) note.extraData.set('ycrSuffix', note.animSuffix);
				var own:String = note.extraData.get('ycrSuffix');
				if (own.length > 0) note.noAnimation = dadSuffix.length > 0;
				note.animSuffix = dadSuffix.length > 0 ? dadSuffix : own;
			}
			if (note.noteType != '') continue;
			var noteUI:String = note.extraData.exists('ycrUI') ? note.extraData.get('ycrUI') : 'normal';
			if (noteUI != ui) refreshNote(note);
			if (pixel && note.isSustainNote)
			{
				var end:Bool = note.animation.curAnim != null && note.animation.curAnim.name.endsWith('end');
				note.scale.y = end ? 6 : Conductor.stepCrochet / 100 * 1.05 * 1.19 * PlayState.daPixelZoom * play.songSpeed;
				note.updateHitbox();
				note.offset.x -= 10;
				note.offset.y -= 10;
			}
		}
	}

	function refreshNote(note:Note)
	{
		if (note.isSustainNote && !note.extraData.exists('ycrScaleY')) note.extraData.set('ycrScaleY', note.scale.y);
		note.reloadNote();
		note.antialiasing = pixel ? false : ClientPrefs.data.antialiasing;
		if (!pixel && note.isSustainNote && note.extraData.exists('ycrScaleY'))
		{
			note.scale.y = note.extraData.get('ycrScaleY');
			note.updateHitbox();
		}
		note.extraData.set('ycrUI', PlayState.stageUI);
	}

	function reloadStrums()
	{
		for (strum in play.strumLineNotes.members)
		{
			if (strum == null) continue;
			strum.reloadNote();
			strum.antialiasing = pixel ? false : ClientPrefs.data.antialiasing;
		}
	}

	/** Pasos 528-800: el rival no tiene flechas ni notas a la vista. */
	function hideOpponent(hide:Bool)
	{
		oppHidden = hide;
		for (strum in play.opponentStrums.members) if (strum != null) strum.visible = !hide;
		for (note in play.unspawnNotes) if (note != null && !note.mustPress) note.visible = !hide;
		for (note in play.notes.members) if (note != null && !note.mustPress) note.visible = !hide;
	}

	/** Paso 800: vuelven las flechas del rival, que tiemblan sin parar, y su icono se enfada. */
	function getAngry()
	{
		angry = true;
		hideOpponent(false);
		setAngryIcon();
		pauseMini = 'you-cant-run-2';
		if (Cards.on('purple')) return;
		strumShake = [for (strum in play.opponentStrums.members) FlxPoint.get(strum.x, strum.y)];
	}

	function setAngryIcon()
	{
		if (hud != null && dad != null && dad.curCharacter == 'you-cant-run-xeno') hud.iconOpp.changeIcon(ANGRY_ICON);
	}

	override function stepHit()
	{
		if (curStep == 520 || curStep == 1176)
		{
			camHUD.shake(0.036, 1);
			camGame.shake(0.026, 1);
		}
		var offset:Int = (curStep - 1184) % 32;
		if (curStep >= 1192 && curStep <= 1418 && (offset == 8 || offset == 12)) spinStrums();
	}

	function spinStrums()
	{
		if (Cards.on('purple')) return;
		for (strum in play.strumLineNotes.members)
		{
			if (strum == null) continue;
			FlxTween.cancelTweensOf(strum, ['angle']);
			strum.angle = 0;
			FlxTween.tween(strum, {angle: 360}, 0.3, {ease: FlxEase.circOut});
		}
	}

	override function beatHit()
	{
		super.beatHit();
		if (vignetteMode == '1beat' || (vignetteMode == '2beat' && curBeat % 2 == 0))
			FlxTween.num(0.6, 0, 0.6, null, function(v:Float) vignette.alpha = v);
		if (pixelHUD != null) pixelHUD.beatHit(curBeat);
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (note.noteType == 'Phantom Note' && !note.isSustainNote)
		{
			FlxG.sound.play(Paths.sound('you-cant-run/phantom'), 0.35);
			if (!play.isDead) play.drainHealth(PHANTOM_HIT); // el golpe en el acto (no lo tenia el mod)
			phantomDrop += 0.00025;
			phantomTime = 10;
		}
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		camGame.shake(shakeIntensity, 0.05);
	}

	// ---------------------------------------------------------------- eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		switch (eventName)
		{
			case 'ycrEvents':
				var split:Array<String> = value2.split(',');
				switch (value1.trim())
				{
					case 'stageMode':
						switch (split[0].trim())
						{
							case 'PixelMode': pixelMode();
							case 'CrystalMode': crystalMode();
						}
					case 'vignetteMode':
						setVignetteMode(split[0].trim());
					case 'tweenCamHUDAlpha':
						var alpha:Float = Std.parseFloat(split[0].trim());
						var time:Float = split.length > 1 ? Std.parseFloat(split[1].trim()) : 0;
						if (Math.isNaN(alpha)) return;
						FlxTween.cancelTweensOf(camHUD, ['alpha']);
						if (Math.isNaN(time) || time <= 0) camHUD.alpha = alpha;
						else FlxTween.tween(camHUD, {alpha: alpha}, time / play.playbackRate);
					case 'dadAnimSuffix':
						dadSuffix = value2.trim();
				}

			case 'Play Animation':
				// lo mismo con los eventos: la risa de 2:19 es la enfadada (laugh-alt)
				if (dadSuffix.length > 0 && value2.trim().toLowerCase() == 'dad' && dad.hasAnimation(value1 + dadSuffix))
				{
					dad.playAnim(value1 + dadSuffix, true);
					dad.specialAnim = true;
				}

			case 'Change Character':
				if (angry) setAngryIcon();

			case 'Swap Pixel Combo':
				// noteSplashGlobal.lua: la sangre pixel (x6, sin suavizado) y vuelta a la normal
				pixelSplashes = !pixelSplashes;
				if (splashes != null)
				{
					splashes.style = pixelSplashes ? pixelSplashStyle() : SonicSplashes.blood();
					splashes.loadHolds();
				}

			case 'FlashCamera':
				// v1 = "color, alpha", v2 = "segundos, blend"; el sprite se crea con el color del primero (como el mod)
				if (!ClientPrefs.data.flashing) return;
				var v1:Array<String> = value1.split(',');
				var v2:Array<String> = value2.split(',');
				if (flashSprite == null)
				{
					flashSprite = new FlxSprite().makeGraphic(1980, 720, CoolUtil.colorFromString(v1[0].trim()));
					flashSprite.cameras = [camOther];
					add(flashSprite);
				}
				FlxTween.cancelTweensOf(flashSprite);
				var alpha:Float = v1.length > 1 ? Std.parseFloat(v1[1].trim()) : 1;
				var time:Float = Std.parseFloat(v2[0].trim());
				flashSprite.alpha = Math.isNaN(alpha) ? 1 : alpha;
				flashSprite.blend = v2.length > 1 ? LuaUtils.blendModeFromString(v2[1].trim()) : NORMAL;
				FlxTween.tween(flashSprite, {alpha: 0}, Math.isNaN(time) ? 1 : time / play.playbackRate);

			case 'chromFlash' | 'glitchFlash':
				// shaders.hx: v1 = "desde, hasta", v2 = "segundos, ease"
				var shader:ErrorHandledRuntimeShader = eventName == 'chromFlash' ? chrom : glitch;
				if (shader == null) return;
				var values:Array<String> = value1.split(',');
				var opts:Array<String> = value2.split(',');
				var from:Float = Std.parseFloat(values[0]);
				var to:Float = values.length > 1 ? Std.parseFloat(values[1]) : Math.NaN;
				var time:Float = Std.parseFloat(opts[0]);
				if (Math.isNaN(from) || Math.isNaN(to) || Math.isNaN(time)) return;
				var ease = LuaUtils.getTweenEaseByString(opts.length > 1 ? opts[1].trim() : '');
				if (eventName == 'chromFlash')
				{
					if (chromTween != null) chromTween.cancel();
					chromTween = FlxTween.num(from, to, time / play.playbackRate, {ease: ease}, function(v:Float) setShader('chrom', v));
				}
				else
				{
					if (glitchTween != null) glitchTween.cancel();
					glitchTween = FlxTween.num(from, to, time / play.playbackRate, {ease: ease}, function(v:Float) setShader('glitch', v));
				}
		}
	}

	static function pixelSplashStyle():SonicSplashStyle
	{
		return {
			skin: 'BloodSplashPixel',
			holdSkin: 'BloodSplashPixelHOLD',
			anims: ['Squirt'],
			offsetX: -78,
			offsetY: -36,
			scale: 6,
			life: 0.5,
			holdScale: 6,
			holdOffsetX: -102,
			holdOffsetY: -42,
			holdStart: ['sustain cover intro'],
			holdLoop: ['sustain cover loop'],
			holdEnd: ['sustain cover end'],
			antialiasing: false
		};
	}

	function setShader(key:String, value:Float)
	{
		if (key == 'chrom')
		{
			chromValue = value;
			chrom.setFloat('amount', value);
		}
		else
		{
			glitchValue = value;
			glitch.setFloat('GLITCH', value);
		}
		// el FilterPruner del mod: cada filtro, solo mientras no vale 0
		var list:Array<BitmapFilter> = [];
		if (glitchValue != 0 && shaderFilters.exists(glitch)) list.push(shaderFilters[glitch]);
		if (chromValue != 0 && shaderFilters.exists(chrom)) list.push(shaderFilters[chrom]);
		camGame.filters = list.length > 0 ? list : null;
	}

	function setVignetteMode(mode:String)
	{
		vignetteMode = mode;
		switch (mode)
		{
			case 'slow':
				FlxTween.cancelTweensOf(vignette);
				FlxTween.tween(vignette, {alpha: 1}, 1, {type: FlxTweenType.PINGPONG});
			case 'none':
				FlxTween.cancelTweensOf(vignette);
				vignette.alpha = 0;
		}
	}

	// ---------------------------------------------------------------- las tres partes
	function pixelMode()
	{
		if (pixel) return;
		pixel = true;
		destroySprites(normalBG);
		normalBG = [];
		for (spr in pixelBG) spr.visible = true;
		setVignetteMode('none');
		shakeIntensity = 0.001;

		// los personajes pixel (los del mapa: este evento puede llegar antes o despues de "Change Character")
		inline function pixelChar(char:Character, dx:Float, dy:Float)
		{
			if (char == null) return;
			char.setPosition(char.x + dx, char.y + dy);
			char.scale.set(4, 4);
		}
		pixelChar(play.boyfriendMap.get(BF_PIXEL), -780, -420);
		pixelChar(play.dadMap.get(DAD_PIXEL), -525, -450);
		var gfPixel:Character = play.gfMap.get(GF_PIXEL);
		pixelChar(gfPixel, -105, -230);
		if (gfPixel != null) gfPixel.scrollFactor.set(0.9, 0.9);
		canGFFloat = true;

		bfCam.set(900, 120);
		dadCam.set(600, 120);
		middleCam.set(850, 110);
		middleZoom = 0.65;
		offsetBF = offsetDad = 5;
		play.camZooming = false;

		PlayState.stageUI = 'pixel';
		reloadStrums();
		syncNotes();
	}

	function crystalMode()
	{
		if (crystal) return;
		crystal = true;
		pixel = false;
		destroySprites(normalBG);
		normalBG = [];
		destroySprites(pixelBG);
		pixelBG = [];
		pixelFloorRight = null;
		for (spr in crystalBG) spr.visible = true;
		glow.alpha = 0.5;
		canGFFloat = false;

		bfCam.set(1200, 590);
		dadCam.set(650, 590);
		middleCam.set(930, 530);
		ogZoom = 0.7;
		middleZoom = 0.65;
		offsetBF = offsetDad = 25;
		play.camZooming = true;

		PlayState.stageUI = 'normal';
		reloadStrums();
		syncNotes();
		setAngryIcon();
	}

	function destroySprites(list:Array<FlxSprite>)
	{
		for (spr in list)
		{
			remove(spr, true);
			spr.destroy();
		}
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		// el game over no lleva los sombreadores de la camara
		if (Std.isOfType(SubState, GameOverSubstate)) camGame.filters = null;
	}

	override function destroy()
	{
		Paths.forceGPUCaching = false;
		if (strumShake != null) for (point in strumShake) point.put();
		if (pixelHUD != null) pixelHUD.destroy();
		super.destroy();
	}
}

/**
 * sonicHUD.lua: el HUD pixel de la parte pixel (pulsos 132-200), en lugar de la barra del mod. Rotulos SCORE, TIME y
 * MISSES abajo a la izquierda (arriba con downscroll) con cifras de pixelUI/numbers, y arriba a la izquierda los iconos
 * pixel de BF y del rival con el porcentaje de vida de cada uno. Todo a x3 sin suavizado; MISSES parpadea con fallos.
 */
@:access(states.PlayState)
class YouCantRunPixelHUD
{
	static inline final PATH:String = 'you-cant-run/pixelHUD/';
	static inline final SCALE:Float = 3;
	static inline final INITIAL_Y:Float = 18; // 6 * 3

	public var shown(default, null):Bool = false;
	var play:PlayState;
	var parts:Array<FlxSprite> = [];
	var scoreLabel:FlxSprite;
	var timeLabel:FlxSprite;
	var missesLabel:FlxSprite;
	var missesAlt:FlxSprite;
	var iconBF:HealthIcon;
	var iconOpp:HealthIcon;
	var healthBF:FlxSprite;
	var healthOpp:FlxSprite;
	var scoreDigits:Array<FlxSprite> = [];
	var missDigits:Array<FlxSprite> = [];
	var timeDigits:Array<FlxSprite> = [];
	var bfDigits:Array<FlxSprite> = [];
	var oppDigits:Array<FlxSprite> = [];

	public function new(play:PlayState)
	{
		this.play = play;
		var down:Bool = ClientPrefs.data.downScroll;
		scoreLabel = label('score', 20, 0);
		timeLabel = label('time', 20, 0);
		missesLabel = label('misses', 20, 0);
		missesAlt = label('misses-alt', 20, 0);
		var h:Float = scoreLabel.height;
		scoreLabel.y = down ? INITIAL_Y : FlxG.height - h - INITIAL_Y - (h * 2 + INITIAL_Y);
		timeLabel.y = down ? INITIAL_Y + h + INITIAL_Y / 2 : FlxG.height - h - INITIAL_Y - (h + INITIAL_Y / 2);
		missesLabel.y = missesAlt.y = down ? INITIAL_Y + h * 2 + INITIAL_Y : FlxG.height - h - INITIAL_Y;
		missesAlt.visible = false;

		var iconOffset:Float = 75 * 0.5;
		iconBF = icon('you-cant-run-bf-pixel', -iconOffset + INITIAL_Y,
			-iconOffset + (down ? -INITIAL_Y + FlxG.height - 75 : INITIAL_Y));
		healthBF = label('health', iconBF.x + iconOffset + 72 + 12, iconBF.y + iconOffset + 6);
		iconOpp = icon('you-cant-run-xeno-pixel', -iconOffset + INITIAL_Y,
			-iconOffset + (down ? -(INITIAL_Y / 2) + FlxG.height - 75 - (75 + INITIAL_Y / 2) : INITIAL_Y + 75));
		healthOpp = label('health', iconOpp.x + iconOffset + 72 + 12, iconOpp.y + iconOffset + 6);
		for (part in parts) part.alpha = 0;
	}

	function prepare(spr:FlxSprite)
	{
		spr.cameras = [play.camHUD];
		spr.antialiasing = false;
		spr.moves = false;
		spr.visible = !Curses.hudHidden();
		spr.alpha = shown ? 1 : 0;
		play.insert(play.members.indexOf(play.comboGroup), spr);
		parts.push(spr);
	}

	function label(name:String, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(PATH + name));
		spr.scale.set(SCALE, SCALE);
		spr.updateHitbox();
		prepare(spr);
		return spr;
	}

	function icon(name:String, x:Float, y:Float):HealthIcon
	{
		var spr:HealthIcon = new HealthIcon(name, false);
		spr.scale.set(0.5, 0.5);
		spr.updateHitbox();
		spr.setPosition(x, y);
		prepare(spr);
		spr.antialiasing = false;
		return spr;
	}

	function digit(x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(PATH + 'numbers'), true, 10, 11);
		spr.scale.set(SCALE, SCALE);
		spr.updateHitbox();
		prepare(spr);
		return spr;
	}

	/** Pone `text` con cifras: de derecha a izquierda desde x (reverse) o de izquierda a derecha. */
	function write(digits:Array<FlxSprite>, text:String, x:Float, y:Float, reverse:Bool)
	{
		var chars:Array<String> = text.split('');
		if (reverse) chars.reverse();
		while (digits.length < chars.length) digits.push(digit(0, y));
		for (i => spr in digits)
		{
			if (i >= chars.length)
			{
				spr.alpha = 0;
				continue;
			}
			spr.setPosition(reverse ? x - i * 24 : x + i * 24, y);
			spr.animation.frameIndex = switch (chars[i])
			{
				case ':': 10;
				case '-' | ';': 11;
				case '%': 12;
				default: Std.parseInt(chars[i]);
			}
			spr.alpha = shown ? 1 : 0;
		}
	}

	public function show(value:Bool)
	{
		shown = value;
		for (part in parts) part.alpha = value ? 1 : 0;
		update();
	}

	public function update()
	{
		if (!shown) return;
		write(scoreDigits, Std.string(play.songScore), 308, scoreLabel.y, true);
		write(missDigits, Std.string(play.songMisses), 308, missesLabel.y, true);
		var health:Float = play.health;
		write(bfDigits, Std.int(FlxMath.bound(health * 50, 0, 100)) + '%', 129, healthBF.y + 15, false);
		write(oppDigits, Std.int(FlxMath.bound((2 - health) * 50, 0, 100) + 0.5) + '%', 129, healthOpp.y + 15, false);
		var ms:Float = FlxMath.bound(Conductor.songPosition - ClientPrefs.data.noteOffset, 0, play.songLength);
		var seconds:Int = Math.floor(ms / 1000);
		write(timeDigits, Std.int(seconds / 60) % 60 + ':' + StringTools.lpad(Std.string(seconds % 60), '0', 2), 164, timeLabel.y, false);
		if (iconBF.animation.curAnim != null) iconBF.animation.curAnim.curFrame = health < 0.4 ? 1 : 0;
		if (iconOpp.animation.curAnim != null) iconOpp.animation.curAnim.curFrame = health > 1.6 ? 1 : 0;
	}

	public function beatHit(beat:Int)
	{
		if (play.songMisses < 1 || Curses.hudHidden()) return;
		missesLabel.visible = beat % 2 == 0;
		missesAlt.visible = beat % 2 == 1;
	}

	public function destroy()
	{
		parts = [];
	}
}

/**
 * Game over de You Can't Run (data/you-cant-run/gameOver.hx): BF muerto quieto en pantalla con la camara a 0.7; en la
 * parte pixel, el BF pixel con CONTINUE, dos estrellas y una cuenta atras de 10 s. Si llega a 0 sin reintentar, se funde
 * a negro y se vuelve al mapa (o a Freeplay): en el mod se cerraba el juego. Al confirmar, cuando acaba la animacion,
 * destello rojo, BF desaparece y suena gameOverEnd.
 */
class YouCantRunGameOver extends GameOverCustom
{
	/** Lo pone el escenario cada fotograma: si se muere en la parte pixel. */
	public var pixel:Bool = false;

	var looping:Bool = false;
	var confirmed:Bool = false;
	var flashed:Bool = false;
	var caught:Bool = false;
	var secondsLeft:Int = 10;
	var countdown:FlxTimer;
	var countdownText:FlxText;
	var pixelParts:Array<FlxSprite> = [];

	public function new()
	{
		super();
		lateEnd = wholeLastFrame = true; // la musica sigue hasta que acaba la animacion de confirmar
	}

	override function create()
	{
		var bf:Character = sub.boyfriend;
		bf.scrollFactor.set();
		if (pixel) bf.setPosition(600, 500);
		else bf.setPosition(320, 200);
		FlxG.camera.follow(null);
		FlxG.camera.scroll.set();
		FlxG.camera.targetOffset.set();
		FlxG.camera.zoom = 0.7;
	}

	override function update(elapsed:Float)
	{
		var bf:Character = sub.boyfriend;
		var anim:String = bf.getAnimationName();
		if (!looping && anim == 'deathLoop')
		{
			looping = true;
			if (pixel) addPixelStuff();
		}
		if (confirmed && !flashed && anim == 'deathConfirm' && sub.animationOver())
		{
			flashed = true;
			FlxG.camera.flash(0xFFFF0000, 1, null, true);
			bf.visible = false;
			sub.playEnd();
			clearPixelStuff();
		}
	}

	override function canConfirm():Bool return !caught;

	function addPixelStuff()
	{
		var w:Float = FlxG.width;
		var h:Float = FlxG.height;
		inline function part(name:String, x:Float, y:Float)
		{
			// como en el mod: x3 sin updateHitbox y con la camara del game over (zoom 0.7)
			var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('you-cant-run/gameover/' + name));
			spr.antialiasing = false;
			spr.scale.set(3, 3);
			pixelParts.push(spr);
		}
		part('continue', w / 2 - 40, h / 2 - 50);
		part('star', w / 2 - 40, h / 2 + 40);
		part('star', w / 2 + 50, h / 2 + 40);
		countdownText = new FlxText(w / 2 - 10, h / 2 + 20, 0, '10', 36);
		countdownText.setFormat(Paths.font('SonicCD.ttf'), 36, FlxColor.WHITE);
		countdownText.scrollFactor.set();
		pixelParts.push(countdownText);
		for (spr in pixelParts)
		{
			spr.alpha = 0;
			sub.add(spr);
			FlxTween.tween(spr, {alpha: 1}, 1);
		}
		countdown = new FlxTimer().start(1, tick);
	}

	function tick(timer:FlxTimer)
	{
		secondsLeft--;
		if (countdownText != null)
		{
			countdownText.text = Std.string(secondsLeft);
			countdownText.x = FlxG.width / 2 + 2;
			var left:Float = secondsLeft / 10; // de blanco a rojo
			countdownText.color = FlxColor.fromRGB(255, Std.int(255 * left), Std.int(255 * left));
		}
		if (secondsLeft > 0) timer.reset(1);
		else if (!confirmed) timeUp();
	}

	/** skillIssue() del mod: todo en silencio y fundido a negro; en el mod, Sys.exit. */
	function timeUp()
	{
		caught = true;
		for (sound in FlxG.sound.list) if (sound != null && sound.playing) sound.volume = 0;
		if (FlxG.sound.music != null) FlxG.sound.music.volume = 0;
		FlxG.camera.fade(FlxColor.BLACK, 3, false, function() sub.exitToMenu());
	}

	function clearPixelStuff()
	{
		if (countdown != null) countdown.cancel();
		for (spr in pixelParts)
		{
			FlxTween.cancelTweensOf(spr);
			sub.remove(spr, true);
			spr.destroy();
		}
		pixelParts = [];
		countdownText = null;
	}

	override function confirm()
	{
		confirmed = true;
		if (countdown != null) countdown.cancel();
	}

	override function leave()
	{
		confirmed = true;
		clearPixelStuff();
	}
}
