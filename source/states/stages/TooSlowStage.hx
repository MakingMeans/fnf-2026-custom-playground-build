package states.stages;

import backend.Cards;
import flixel.FlxCamera;
import flixel.FlxObject;
import objects.Note;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import psychlua.LuaUtils;
import states.stages.objects.SonicStartScreen;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Too Slow (Vs Sonic.exe, STORY MODE): port de stages/tooslow.hx, data/too-slow (songScript.lua, lyrics.lua, video.lua,
 * gameOver.hx) y de sus eventos y el tipo de nota "Static Note".
 *  - Green Hill de noche; el video de entrada, la primera vez.
 *  - Arranca en negro, sin HUD ni flechas: salen con los eventos revealNotes/revealHUD.
 *  - Las flechas se mecen un poco (notesMovement; con la carta morada o su bloqueo, quietas).
 *  - tooSlowEvents: oscurecer el fondo, recuerdo en blanco y negro con ondas, velo rojo y tweens sueltos.
 *  - EXEJumpscare/EXEJumscareBIG/TooSlowStatic/FlashCamera: sustos y estatica (con destellos activados).
 *  - Split Screen: dos camaras, el rival a la izquierda y BF a la derecha.
 *  - Static Note: al fallarla, estatica en pantalla, sonido y temblor.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class TooSlowStage extends SonicStage
{
	static final PATH:String = 'too-slow/stage/';

	var firstPlay:Bool;

	var sceneFront:FlxSprite;
	var tailsEyes:FlxSprite;
	var eggman:FlxSprite;
	var sceneBack:Array<FlxSprite>;
	var flashbackBack:Array<FlxSprite>;
	var flashbackFront:FlxSprite;

	var blackGame:FlxSprite;
	var blackBehind:FlxSprite;
	var redGame:FlxSprite;

	var hudShown:Bool;
	/** Desplazamiento de cada flecha del receptor mientras no ha salido. */
	var reveal:Array<{y:Float}>;
	var baseX:Array<Float>;
	var waveMode:String;
	var waveIntensity:Float;
	var waveSpeed:Float;

	var getcha:FlxSprite;
	var godText:FlxSprite;
	var bars:Array<FlxSprite>;
	var flashSprite:FlxSprite;
	var screenStatic:FlxSprite;
	var hitStatic:FlxSprite;
	var staticTimer:FlxTimer;

	var camLeft:FlxCamera;
	var camRight:FlxCamera;
	var followLeft:FlxObject;
	var followRight:FlxObject;
	var split:Bool;
	var splitZoomLeft:Float;
	var splitZoomRight:Float;
	var splitOffsets:Array<Float>;
	static final BF_SIZE:Array<Float> = [517, 480]; // el recuadro de todo su atlas por su escala (AnimateBounds, tools/ports/sonic_exe.py)

	var wave:ErrorHandledRuntimeShader;
	var gray:ErrorHandledRuntimeShader;
	var shaderTime:Float;
	var waveAmount:Float;

	override function create()
	{
		super.create();
		firstPlay = !PlayState.seenCutscene;
		if (!firstPlay) play.skipCountdown = true; // StartScreen.lua: al reintentar, ni titulo ni espera
		splashStyle = states.stages.objects.SonicSplashes.blood();
		hudFrame = 'too-slow/hud';
		hudFrameOffset.set(-190, -65); // es la misma hoja que hud_general: a -75, el marco tapaba el relleno
		play.songCard = false;
		hudShown = false;
		reveal = [];
		baseX = [];
		waveMode = '';
		waveIntensity = 0.2;
		waveSpeed = 250;
		split = false;
		splitZoomLeft = splitZoomRight = 1;
		splitOffsets = [0, 0, 0, 0];
		shaderTime = 0;
		waveAmount = 0;

		flashbackBack = [];
		if (!ClientPrefs.data.lowQuality)
		{
			var noise:FlxSprite = animated('flashback/static-flashback', -950, 450, 'static', true);
			noise.scale.set(3, 1.5);
			noise.updateHitbox();
			flashbackBack.push(noise);
			// el mod guarda estos dos encogidos (el septimo dato de image_trims.json): la escala de su script, por lo que encogieron
			flashbackBack.push(still('flashback/idk', -651, 338, 0.3602 * 2.7762));
			flashbackBack.push(still('flashback/plants', -400, 730, 0.5257 * 1.7119));
			flashbackBack.push(still('flashback/ground', -1000, 974, 1.4));
			for (spr in flashbackBack)
			{
				spr.alpha = 0;
				add(spr);
			}
		}

		sceneBack = [still('fondo', -950, -400, 1.4), still('bg3', -950, -150, 1.4)];
		var mountains:FlxSprite = animated('montains', -820, -95, 'rio', true, 12);
		mountains.scale.set(1.4, 1.39);
		mountains.updateHitbox();
		sceneBack.push(mountains);
		sceneBack.push(still('bg2', -950, -700, 1.4));
		sceneBack.push(still('bg1', -950, -700, 1.4));
		for (spr in sceneBack) add(spr);

		setStartCallback(introVideo);
		GameOverSubstate.custom = new TooSlowGameOver();
	}

	function still(name:String, x:Float, y:Float, scale:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(PATH + name));
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function animated(name:String, x:Float, y:Float, prefix:String, loop:Bool, fps:Int = 24):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas(PATH + name);
		spr.animation.addByPrefix('idle', prefix, fps, loop);
		spr.animation.play('idle');
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	override function createPost()
	{
		play.attackHits = 0; // las Static Note falladas (mision 'dodge')
		for (note in play.unspawnNotes)
		{
			if (note.noteType != 'Static Note') continue;
			note.texture = 'too-slow/static_notes';
		}
		super.createPost();
		if (gf != null) gf.scrollFactor.set(1, 1);

		if (flashbackBack.length > 0)
		{
			flashbackFront = still('flashback/pico_ded', 370, 900, 0.6);
			flashbackFront.alpha = 0;
			add(flashbackFront);
		}
		sceneFront = still('b1_front', -950, -700, 1.4);
		add(sceneFront);
		tailsEyes = animated('ojos_tails', 350, 1000, 'Símbolo 10 instancia', true);
		tailsEyes.scale.set(1.5, 1.5);
		tailsEyes.updateHitbox();
		add(tailsEyes);
		eggman = still('eggman', 1800, 1500, 1.4);
		add(eggman);

		blackBehind = screenBlock(FlxColor.BLACK, camGame);
		blackBehind.alpha = 0;
		addBehindDad(blackBehind);
		redGame = screenBlock(FlxColor.RED, camGame);
		redGame.blend = ADD;
		redGame.alpha = 0;
		addBehindGF(redGame); // Graphics.lua ("front = false"): tiñe el fondo, no a los personajes
		blackGame = screenBlock(FlxColor.BLACK, camGame);
		add(blackGame);

		bars = [for (y in [-350, 720])
		{
			var bar:FlxSprite = new FlxSprite(-110, y).makeGraphic(1500, 350, FlxColor.BLACK);
			bar.cameras = [camOther];
			add(bar);
			bar;
		}];

		screenStatic = overlay('screenstatic', 'screenSTATIC', true);
		screenStatic.alpha = 0.5;
		hitStatic = overlay('hitStatic', 'staticANIMATION', true);
		hitStatic.cameras = [camHUD];
		remove(hitStatic, true);
		insert(0, hitStatic); // detras de la barra, las flechas y las notas (Static Note.lua: addLuaSprite sin "true")

		getcha = animated('dialogue', 0, 0, 'idle', false, 25);
		getcha.antialiasing = false;
		getcha.scale.set(5, 5);
		getcha.screenCenter();
		getcha.x -= 25;
		getcha.y -= 90;
		getcha.cameras = [camOther];
		getcha.visible = false;
		add(getcha);

		godText = new FlxSprite();
		godText.frames = Paths.getSparrowAtlas(PATH + 'lyricgod');
		for (part in ['i', 'am', 'god']) godText.animation.addByPrefix(part, part, 0, false);
		godText.animation.play('god');
		godText.antialiasing = ClientPrefs.data.antialiasing;
		godText.screenCenter(X);
		godText.y = FlxG.height * (ClientPrefs.data.downScroll ? 0.6 : 0.2);
		godText.cameras = [camOther];
		godText.visible = false;
		add(godText);

		if (hud != null)
			for (part in hud.healthParts()) part.alpha = 0;

		for (sound in ['staticBUZZ', 'hitStatic1', 'simplejumpsound', 'jumpscareSound']) Paths.sound('too-slow/$sound');
		Paths.getSparrowAtlas('too-slow/jumpscare');
		Paths.image(PATH + 'simplejump');
		SonicStartScreen.precache('too-slow/StartScreen');
		Paths.music('you-cant-run/gameOver');

		makeSplitCameras();

		if (ClientPrefs.data.shaders && !ClientPrefs.data.lowQuality)
		{
			wave = play.createRuntimeShader('too-slow-wavyDistortion');
			wave.setFloat('amount', 0);
			wave.setFloat('iTime', 0);
			gray = play.createRuntimeShader('too-slow-blackwhite');
			gray.setFloat('grayness', 0);
		}
	}

	/** Un color que tapa la vista de una camara de juego, sea cual sea su zoom. */
	function screenBlock(color:FlxColor, cam:FlxCamera):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, color);
		spr.scale.set(FlxG.width * 4, FlxG.height * 4);
		spr.updateHitbox();
		spr.screenCenter();
		spr.scrollFactor.set();
		// los de juego se quedan con las camaras por defecto: con la pantalla partida, tambien las dos mitades (Split Screen.hx)
		if (cam != camGame) spr.cameras = [cam];
		return spr;
	}

	function overlay(name:String, prefix:String, loop:Bool):FlxSprite
	{
		var spr:FlxSprite = animated(name, 0, 0, prefix, loop);
		spr.setGraphicSize(FlxG.width, FlxG.height);
		spr.updateHitbox();
		spr.cameras = [camOther];
		spr.visible = false;
		add(spr);
		return spr;
	}

	// ---------------------------------------------------------------- entrada (video.lua)
	function introVideo()
	{
		var video = firstPlay ? play.startVideo('too-slow/tooslow') : null;
		if (video == null)
		{
			if (firstPlay) SonicStartScreen.slide(play, 'too-slow/StartScreen');
			startCountdown();
			return;
		}
		camGame.visible = camHUD.visible = false;
		var onEnd:Void->Void = video.finishCallback;
		video.finishCallback = video.onSkip = function()
		{
			camGame.visible = camHUD.visible = true;
			camGame.snapToTarget();
			SonicStartScreen.slide(play, 'too-slow/StartScreen');
			onEnd();
		};
	}

	override function startSong()
	{
		FlxTween.tween(blackGame, {alpha: 0}, 4 / play.playbackRate);
	}

	// ---------------------------------------------------------------- cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (wave != null && waveAmount > 0)
		{
			shaderTime += elapsed;
			wave.setFloat('iTime', shaderTime);
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		moveStrums();
		if (split) followSplit();
		else if (camLeft.visible && camLeft.x <= -camLeft.width && camRight.x >= FlxG.width) showSplit(false);
		if (camLeft.visible && play.camZooming)
		{
			var lerp:Float = zoomDecay(elapsed * 2);
			camLeft.zoom = FlxMath.lerp(splitZoomLeft, camLeft.zoom, lerp);
			camRight.zoom = FlxMath.lerp(splitZoomRight, camRight.zoom, lerp);
		}
	}

	/** songScript.lua: las flechas entran desde fuera y se mecen. */
	function moveStrums()
	{
		var strums = play.strumLineNotes.members;
		if (strums.length < 8) return;
		var down:Bool = ClientPrefs.data.downScroll;
		var baseY:Float = down ? FlxG.height - 150 : 50;
		var still:Bool = Cards.on('purple') || play.blockOn('purple');
		for (i => strum in strums)
		{
			if (strum == null) continue;
			if (reveal[i] == null)
			{
				reveal[i] = {y: down ? 800 - baseY : -400 - baseY};
				baseX[i] = strum.x;
			}
			var x:Float = 0;
			var y:Float = 0;
			if (!still && waveMode != '')
			{
				var angle:Float = Conductor.songPosition / waveSpeed + i;
				if (waveMode == 'y') y = Math.sin(angle) * waveIntensity * 30;
				else x = Math.cos(angle) * waveIntensity * 30;
			}
			strum.x = baseX[i] + x;
			strum.y = baseY + reveal[i].y + y;
		}
	}

	// ---------------------------------------------------------------- notas
	/** Split Screen.hx: el golpe de cada compas, tambien en las dos mitades. */
	override function sectionHit()
	{
		super.sectionHit();
		if (!camLeft.visible || !play.camZooming || !ClientPrefs.data.camZooms || FlxG.camera.zoom >= 1.35) return;
		for (cam in [camLeft, camRight]) cam.zoom += 0.015 * play.camZoomingMult;
	}

	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		if (note.noteType != 'Static Note' || note.isSustainNote) return;
		play.attackHits++;
		if (play.distractionsHidden()) return; // carta o bloque verde: sin estatica ni temblor
		FlxG.sound.play(Paths.sound('too-slow/hitStatic1'), FlxG.random.float(0.4, 0.8));
		camGame.shake(0.005, 0.005);
		if (!ClientPrefs.data.flashing) return;
		hitStatic.visible = true;
		hitStatic.animation.play('idle', true);
		if (staticTimer != null) staticTimer.cancel();
		staticTimer = new FlxTimer().start(0.35, function(_) hitStatic.visible = false);
	}

	// ---------------------------------------------------------------- eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		switch (eventName)
		{
			case 'tooSlowEvents':
				slowEvent(value1.trim(), value2);

			case 'exeProp':
				var value:Float = Std.parseFloat(value2);
				if (Math.isNaN(value)) return;
				switch (value1)
				{
					case 'cameraSpeed': play.cameraSpeed = value;
					case 'camZoomingMult': play.camZoomingMult = value;
					case 'camZoomingDecay': play.camZoomingDecay = value;
					case 'BlackGraphicGame.alpha': setAlpha(blackGame, value);
					case 'BlackGraphicBehind.alpha': setAlpha(blackBehind, value);
					case 'b1_front.alpha': setAlpha(sceneFront, value);
					case 'ojos_tails.alpha': setAlpha(tailsEyes, value);
					case 'eggman.alpha': setAlpha(eggman, value);
					case 'camGame.alpha': camGame.alpha = value;
				}

			case 'Set customCamera Position':
				var pos:Array<String> = value2.split(',');
				var x:Float = Std.parseFloat(pos[0]);
				var y:Float = pos.length > 1 ? Std.parseFloat(pos[1]) : Math.NaN;
				if (Math.isNaN(x) || Math.isNaN(y)) return;
				if (value1.trim() == 'bf') bfCam.set(x, y);
				else dadCam.set(x, y);

			case 'TooSlowStatic':
				if (!ClientPrefs.data.flashing || play.distractionsHidden()) return; // la verde quita la estatica y los sustos (24/12/2026)
				screenStatic.visible = true;
				screenStatic.animation.play('idle', true);
				FlxG.sound.play(Paths.sound('too-slow/staticBUZZ'), 1, false, null, true, function() screenStatic.visible = false);

			case 'EXEJumscareBIG':
				if (play.distractionsHidden()) return;
				FlxG.sound.play(Paths.sound('too-slow/simplejumpsound'));
				if (!ClientPrefs.data.flashing) return;
				var big:FlxSprite = still('simplejump', 0, 0, 0.8);
				big.screenCenter();
				big.cameras = [camOther];
				add(big);
				new FlxTimer().start(0.1, function(_)
				{
					play.remove(big, true);
					big.destroy();
				});

			case 'EXEJumpscare':
				jumpscare();

			case 'Cinematics (With HUD)':
				var time:Float = Std.parseFloat(value1);
				var distance:Float = Std.parseFloat(value2);
				if (Math.isNaN(time) || Math.isNaN(distance)) return;
				for (i => bar in bars)
				{
					FlxTween.cancelTweensOf(bar, ['y']);
					var to:Float = i == 0 ? -350 + distance : 720 - distance;
					FlxTween.tween(bar, {y: to}, Math.max(0.001, time / play.playbackRate), {ease: distance > 0 ? FlxEase.quadOut : FlxEase.quadIn});
				}

			case 'FlashCamera':
				if (!ClientPrefs.data.flashing) return;
				var v1:Array<String> = value1.split(',');
				if (flashSprite == null)
				{
					flashSprite = new FlxSprite().makeGraphic(1980, 720, FlxColor.WHITE);
					flashSprite.cameras = [camOther];
					add(flashSprite);
				}
				FlxTween.cancelTweensOf(flashSprite);
				flashSprite.color = CoolUtil.colorFromString(v1[0].trim());
				var alpha:Float = v1.length > 1 ? Std.parseFloat(v1[1].trim()) : 1;
				var time:Float = Std.parseFloat(value2.split(',')[0]);
				flashSprite.alpha = Math.isNaN(alpha) ? 1 : alpha;
				FlxTween.tween(flashSprite, {alpha: 0}, Math.isNaN(time) ? 1 : time / play.playbackRate);

			case 'tooslowlyric':
				switch (value1.trim())
				{
					case 'xd':
						getcha.visible = true;
						getcha.animation.play('idle', true);
					case 'i' | 'am' | 'god':
						getcha.visible = false;
						godText.visible = true;
						godText.alpha = 1;
						godText.animation.play(value1.trim(), true);
						godText.updateHitbox();
						godText.screenCenter(X);
					case 'endlyrics':
						FlxTween.tween(godText, {alpha: 0}, Conductor.crochet / 250 / play.playbackRate);
				}

			case 'Split Screen':
				splitScreen(value1, value2);

			case 'Add Camera Zoom':
				if (camLeft.visible && ClientPrefs.data.camZooms)
				{
					var zoom:Float = flValue1 != null ? flValue1 : 0.015;
					camLeft.zoom += zoom;
					camRight.zoom += zoom;
				}
		}
	}

	function setAlpha(obj:Dynamic, value:Float)
	{
		FlxTween.cancelTweensOf(obj, ['alpha']);
		obj.alpha = value;
	}

	function fade(obj:Dynamic, to:Float, time:Float)
	{
		FlxTween.cancelTweensOf(obj, ['alpha']);
		FlxTween.tween(obj, {alpha: to}, Math.max(0.001, time / play.playbackRate));
	}

	function slowEvent(what:String, value2:String)
	{
		var args:Array<String> = [for (part in value2.split(',')) part.trim()];
		switch (what)
		{
			case 'tweenObject':
				var target:Dynamic = switch (args[0])
				{
					case 'camHUD': camHUD;
					case 'camGame': camGame;
					case 'BlackGraphicGame': blackGame;
					case 'BlackGraphicBehind': blackBehind;
					case 'b1_front': sceneFront;
					case 'ojos_tails': tailsEyes;
					case 'eggman': eggman;
					default: null;
				}
				var alpha:Float = Std.parseFloat(args[1]);
				var time:Float = Std.parseFloat(args[2]);
				if (target != null && !Math.isNaN(alpha) && !Math.isNaN(time)) fade(target, alpha, time);

			case 'darkBG':
				var dark:Bool = args[0] == 'true';
				var time:Float = dark ? 0.9 : 0.5;
				for (spr in [sceneFront, tailsEyes, eggman]) fade(spr, dark ? 0.4 : 1, time);
				fade(blackBehind, dark ? 0.7 : 0, time);

			case 'revealHUD':
				if (hud != null)
					for (part in hud.healthParts()) fade(part, 1, 0.5);

			case 'revealNotes':
				var first:Int = args[0] == 'player' ? 4 : 0;
				for (i in 0...4)
				{
					var offset = reveal[first + i];
					if (offset == null) continue;
					FlxTween.tween(offset, {y: 0}, (FlxG.random.float(2, 4) + i * 0.1) / play.playbackRate, {ease: FlxEase.smootherStepOut});
				}

			case 'notesMovement':
				if (args[0] == 'x' && waveMode == 'y') // de subir y bajar a mecerse de lado: la altura vuelve en 0,9 s
					for (i => strum in play.strumLineNotes.members)
					{
						if (strum == null || reveal[i] == null) continue;
						FlxTween.cancelTweensOf(reveal[i]);
						reveal[i].y = strum.y - (ClientPrefs.data.downScroll ? FlxG.height - 150 : 50);
						FlxTween.tween(reveal[i], {y: 0}, 0.9 / play.playbackRate, {ease: FlxEase.circOut});
					}
				waveMode = args[0];

			case 'setModchartSettings':
				var intensity:Float = Std.parseFloat(args[0]);
				var speed:Float = args.length > 1 ? Std.parseFloat(args[1]) : Math.NaN;
				if (!Math.isNaN(intensity)) waveIntensity = intensity;
				if (!Math.isNaN(speed) && speed > 0) waveSpeed = speed;

			case 'redGraphicTween':
				var on:Bool = args[0] == 'true';
				fade(redGame, on ? (ClientPrefs.data.flashing ? 0.8 : 0.35) : 0, on ? 5 : 0.5);

			case 'flashBack':
				flashBack(args[0] != 'fade');
		}
	}

	/** El recuerdo: el escenario se cambia por el de Pico, en gris y con ondas. */
	function flashBack(on:Bool)
	{
		if (flashbackBack.length == 0) return;
		var time:Float = on ? 2 : 4;
		for (spr in flashbackBack) fade(spr, on ? 1 : 0, time);
		fade(flashbackFront, on ? 1 : 0, time);
		for (spr in sceneBack) fade(spr, on ? 0 : 1, time);
		fade(sceneFront, on ? 0 : 1, time);
		fade(eggman, on ? 0 : 1, time);
		if (gf != null) fade(gf, on ? 0 : 1, time);
		if (wave == null) return;
		if (on) camGame.filters = [new ShaderFilter(wave), new ShaderFilter(gray)];
		FlxTween.num(waveAmount, on ? 0.5 : 0, time / play.playbackRate, {
			onComplete: function(_)
			{
				if (!on) camGame.filters = [];
			}
		}, function(v:Float)
		{
			waveAmount = v;
			wave.setFloat('amount', v);
			gray.setFloat('grayness', v);
		});
	}

	function jumpscare()
	{
		if (play.distractionsHidden()) return;
		FlxG.sound.play(Paths.sound('too-slow/jumpscareSound'));
		play.cameraSpeed = 1;
		if (!ClientPrefs.data.flashing) return;
		var face:FlxSprite = new FlxSprite(0, -200);
		face.frames = Paths.getSparrowAtlas('too-slow/jumpscare');
		face.animation.addByPrefix('jum', 'jum', 24, false);
		face.animation.play('jum');
		face.antialiasing = ClientPrefs.data.antialiasing;
		face.cameras = [camHUD];
		var zooming:Bool = play.camZooming;
		play.camZooming = false;
		add(face);
		face.animation.finishCallback = function(_)
		{
			face.visible = false;
			play.camZooming = zooming;
		};
	}

	// ---------------------------------------------------------------- pantalla partida (custom_events/Split Screen.hx)
	function makeSplitCameras()
	{
		camLeft = new FlxCamera(0, 0, Std.int(FlxG.width / 2), FlxG.height);
		camRight = new FlxCamera(Std.int(FlxG.width / 2), 0, Std.int(FlxG.width / 2), FlxG.height);
		// por debajo del HUD
		FlxG.cameras.remove(camHUD, false);
		FlxG.cameras.remove(camOther, false);
		for (cam in [camLeft, camRight])
		{
			FlxG.cameras.add(cam, false);
			cam.visible = false;
		}
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camOther, false);
		camLeft.x = -camLeft.width;
		camRight.x = FlxG.width;
		followLeft = new FlxObject();
		followRight = new FlxObject();
	}

	/** Al morir con la pantalla partida: sin las dos camaras, que taparian el game over. */
	override function openSubState(SubState:flixel.FlxSubState)
	{
		if (!Std.isOfType(SubState, substates.GameOverSubstate) || !camLeft.visible) return;
		FlxTween.cancelTweensOf(camLeft);
		FlxTween.cancelTweensOf(camRight);
		split = false;
		showSplit(false);
	}

	/** Las dos camaras dibujan (o dejan de dibujar) lo mismo que la de juego. */
	function showSplit(on:Bool)
	{
		for (cam in [camLeft, camRight])
		{
			cam.visible = on;
			FlxG.cameras.setDefaultDrawTarget(cam, on);
		}
	}

	function splitScreen(value1:String, value2:String)
	{
		var first:Array<String> = [for (part in value1.split(',')) part.trim()];
		var second:Array<String> = [for (part in value2.split(',')) part.trim()];
		inline function num(list:Array<String>, i:Int, fallback:Float):Float
		{
			var value:Float = list.length > i ? Std.parseFloat(list[i]) : Math.NaN;
			return Math.isNaN(value) ? fallback : value;
		}
		var time:Float = Math.max(0.001, num(first, 0, 0.001) / play.playbackRate);
		var ease = LuaUtils.getTweenEaseByString(first.length > 1 ? first[1] : '');
		split = !split;
		FlxTween.cancelTweensOf(camLeft);
		FlxTween.cancelTweensOf(camRight);
		if (split)
		{
			splitZoomLeft = num(first, 2, defaultCamZoom);
			splitZoomRight = num(first, 3, defaultCamZoom);
			splitOffsets = [for (i in 0...4) num(second, i, 0)];
			camLeft.zoom = splitZoomLeft;
			camRight.zoom = splitZoomRight;
			showSplit(true);
			followSplit();
		}
		FlxTween.tween(camLeft, {x: split ? 0 : -camLeft.width}, time, {ease: ease});
		FlxTween.tween(camRight, {x: split ? FlxG.width / 2 : FlxG.width}, time, {ease: ease});
	}

	function followSplit()
	{
		var mid = middle(dad);
		followLeft.setPosition(mid.x + 150 + dad.cameraPosition[0] + splitOffsets[0], mid.y - 100 + dad.cameraPosition[1] + splitOffsets[1]);
		mid.put();
		mid = middle(boyfriend);
		followRight.setPosition(mid.x - 100 - boyfriend.cameraPosition[0] + splitOffsets[2],
			mid.y - 100 + boyfriend.cameraPosition[1] + splitOffsets[3]);
		mid.put();
		camLeft.focusOn(followLeft.getPosition());
		camRight.focusOn(followRight.getPosition());
	}

	/**
	 * El centro de un personaje como lo da el mod. El suyo (flixel-animate) mide lo que su dibujo; aqui, un personaje de atlas mide 0, y la mitad derecha
	 * apuntaba a la esquina de BF: se veia a GF (el usuario, 30/12/2026).
	 */
	function middle(who:objects.Character):flixel.math.FlxPoint
	{
		var at = who.getMidpoint();
		if (who == boyfriend && who.isAnimateAtlas) at.add(BF_SIZE[0] / 2, BF_SIZE[1] / 2);
		return at;
	}
}

/** gameOver.hx: el BF muerto en el centro de la pantalla, sin camara que se mueva; al reintentar, fogonazo rojo. */
class TooSlowGameOver extends GameOverCustom
{
	var confirmed:Bool;
	var flashed:Bool;

	public function new()
	{
		super();
		lateEnd = wholeLastFrame = true;
	}

	override function create()
	{
		confirmed = flashed = false;
		sub.boyfriend.scrollFactor.set();
		sub.boyfriend.setPosition(320, 200);
		FlxG.camera.follow(null);
		FlxG.camera.scroll.set();
		FlxG.camera.targetOffset.set();
		FlxG.camera.zoom = 0.7;
	}

	override function update(elapsed:Float)
	{
		if (!confirmed || flashed || sub.boyfriend.getAnimationName() != 'deathConfirm' || !sub.animationOver()) return;
		flashed = true;
		if (ClientPrefs.data.flashing) FlxG.camera.flash(0xFFFF0000, 1, null, true);
		sub.boyfriend.visible = false;
		sub.playEnd();
	}

	override function confirm() confirmed = true;
}
