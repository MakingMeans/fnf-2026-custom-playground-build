package states.stages;

import backend.Cards;
import flixel.FlxCamera;
import flixel.addons.display.FlxBackdrop;
import objects.Note;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Gotta Go (Vs Sonic.exe, LORD X): port de stages/gottago.hx, data/gotta-go/transition.hx y el tipo de nota FakeNote.
 *  - El fondo pasa corriendo en su propia camara, por detras de la de juego y con ojo de pez; delante, el anillo y Red Glove. BF no sale.
 *  - Las flechas del rival van en esa camara, giradas y en rojo, y viajan con el fondo. Las de BF, repartidas en el centro.
 *    Con la carta morada (o su bloqueo), las dos filas van normales.
 *  - A mitad "se cuelga": todo parado, en azul y gris, repitiendose como una ventana atascada, y se toca solo hasta que vuelve.
 *  - Despues, la letra se escribe en pantalla, en la puntuacion y en el titulo de la ventana.
 *  - La primera vez, antes de empezar, el pantallazo azul con su porcentaje (dentro de la ventana, sin tocar la pantalla completa).
 *  - "bloomFlash" no hace nada: en el mod lee los numeros con parseInt, y 0.8 y 0.6 se quedan en 0.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class GottaGoStage extends SonicStage
{
	static final PATH:String = 'gotta-go/';
	/** Velocidad del fondo a la que las notas del rival van a su velocidad normal (`threshold` del guion). */
	static inline final THRESHOLD:Float = 1550;

	var bgCamera:FlxCamera;
	var bg:FlxBackdrop;
	var vignette:FlxSprite;
	var illegal:FlxSprite;
	var lyricSprite:FlxSprite;

	var pixel:ErrorHandledRuntimeShader;
	var clones:ErrorHandledRuntimeShader;
	var glitch:ErrorHandledRuntimeShader;
	var blocks:ErrorHandledRuntimeShader;
	var filterOf:Map<String, BitmapFilter>;
	var pixelSize:Float;
	var glitchChance:Float;
	var blockSize:Float;
	var frozen:Bool;
	var frozenTime:Float;
	var iconScale:Float;
	var textScale:Float;
	var pixelTween:FlxTween;
	/** Cada cuantos pulsos cambia el dibujo del glitch ("speed"). */
	var glitchEvery:Int;

	var modded:Bool;
	var strumsReady:Bool;
	var ghostBefore:Null<Bool>;
	var windowTitle:String;

	// ---- pantallazo azul
	var firstPlay:Bool;
	var blueCam:FlxCamera;
	var strumCam:FlxCamera;
	var blueScreen:FlxSprite;
	var percentText:FlxText;
	var blueGlitch:ErrorHandledRuntimeShader;
	var percent:Int;
	var percentTimer:Float;
	var counting:Bool;
	var blueTime:Float;
	var blueBase:Float;
	var blueBurst:Float;

	override function create()
	{
		super.create();
		splashStyle = states.stages.objects.SonicSplashes.blood();
		hudFrame = 'hellbent/hud';
		play.songCard = false;
		firstPlay = !PlayState.seenCutscene;
		if (!firstPlay) play.skipCountdown = true; // StartScreen.lua: al reintentar, ni titulo ni espera
		pixelSize = glitchChance = blockSize = 0;
		frozen = false;
		frozenTime = 0;
		glitchEvery = 1;
		strumsReady = false;
		counting = false;
		percent = 0;
		filterOf = [];

		bgCamera = cameraBehind();
		camGame.bgColor = FlxColor.TRANSPARENT;

		bg = new FlxBackdrop(Paths.image(PATH + 'bg'), X);
		bg.scale.set(0.9, 0.9);
		bg.updateHitbox();
		bg.y = -600;
		bg.scrollFactor.set(0.6, 0.6);
		bg.antialiasing = false;
		bg.velocity.x = -1500;
		bg.cameras = [bgCamera];
		add(bg);

		setStartCallback(blueIntro);
		GameOverSubstate.custom = new GottaGoGameOver();
		GameOverSubstate.loopSoundName = '';
	}

	override function createPost()
	{
		modded = !Cards.on('purple') && !play.blockOn('purple');
		for (note in play.unspawnNotes)
		{
			if (note.mustPress)
			{
				if (note.noteType == 'FakeNote')
				{
					note.ignoreNote = true;
					note.blockHit = true;
					note.ratingDisabled = true;
				}
				continue;
			}
			if (!modded) continue;
			var tail = note.isSustainNote && note.parent != null ? note.parent.tail : null;
			var last:Bool = tail != null && tail[tail.length - 1] == note;
			note.scale.set(1.5, note.isSustainNote && !last ? note.scale.y : 1.5);
			if (note.isSustainNote) note.offsetY = last ? 57.5 : 55;
			if (last) note.offsetX = -3;
			note.copyAngle = false;
			note.angle = 90;
			note.color = 0xFF721111;
			note.cameras = [bgCamera];
			note.scrollFactor.set(1, 1);
			note.noteSplashData.disabled = true;
		}
		noteSpeed();
		super.createPost();

		var ring:FlxSprite = new FlxSprite(-1100, -310).loadGraphic(Paths.image(PATH + 'ring'));
		ring.scale.set(0.65, 0.65);
		ring.updateHitbox();
		ring.antialiasing = ClientPrefs.data.antialiasing;
		addBehindDad(ring);

		vignette = new FlxSprite().loadGraphic(Paths.image('sonic_exe/VG'));
		vignette.setGraphicSize(FlxG.width, FlxG.height);
		vignette.updateHitbox();
		vignette.color = FlxColor.BLACK;
		vignette.alpha = 0.5;
		vignette.cameras = [camHUD];
		play.insert(play.members.indexOf(play.noteGroup), vignette);

		illegal = illegalPicture(camOther);
		illegal.visible = false;
		add(illegal);

		lyricSprite = new FlxSprite(-280, 0);
		lyricSprite.frames = Paths.getSparrowAtlas(PATH + 'gottagolyrics');
		lyricSprite.animation.addByPrefix('idle', 'gottagolyrics', 10, false);
		lyricSprite.antialiasing = false;
		lyricSprite.cameras = [camOther];
		lyricSprite.scale.set(1.8, 1.8);
		lyricSprite.updateHitbox();
		lyricSprite.visible = false;
		add(lyricSprite);

		boyfriend.alpha = 0;
		play.addCharacterToList('gotta-go-go', 1);

		if (ClientPrefs.data.shaders)
		{
			pixel = shader('pixel');
			clones = shader('CloneImageError');
			clones.setFloat('interval', Conductor.stepCrochet / 1000);
			clones.setFloat('iTime', 0);
			glitch = shader('glitch');
			glitch.setFloat('time', 0);
			glitch.setFloat('intensityChromatic', 0);
			blocks = shader('individualGlitches');
			shader('AntiPiracyShader');
			shader('fisheye').setFloat('amount', -0.4);
			refreshFilters();
		}
	}

	/** "Illegal Instruction", en un sitio al azar de la mitad izquierda de abajo. */
	public static function illegalPicture(cam:FlxCamera, down:Float = 0):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(PATH + 'illegalinstruction'));
		spr.scale.set(3, 3);
		spr.updateHitbox();
		spr.antialiasing = false;
		spr.scrollFactor.set();
		spr.cameras = [cam];
		spr.setPosition(FlxG.random.float(100, Math.max(101, FlxG.width / 2 - spr.width)),
			FlxG.random.float(FlxG.height / 2 + down, FlxG.height - spr.height - 100));
		return spr;
	}

	function shader(name:String):ErrorHandledRuntimeShader
	{
		var s = play.createRuntimeShader('gotta-go-$name');
		filterOf.set(name, new ShaderFilter(s));
		return s;
	}

	/** Los filtros de las tres camaras, solo los que hacen algo ahora (FilterPruner del mod). */
	function refreshFilters()
	{
		if (pixel == null) return;
		var list:Array<BitmapFilter> = [];
		if (frozen)
		{
			list.push(filterOf['AntiPiracyShader']);
			list.push(filterOf['CloneImageError']);
		}
		if (pixelSize > 0) list.push(filterOf['pixel']);
		if (glitchChance > 0 && !play.distractionsHidden()) list.push(filterOf['glitch']); // la carta verde lo quita
		if (blockSize > 0) list.push(filterOf['individualGlitches']);
		pixel.setFloat('pixelsize', pixelSize);
		glitch.setFloat('prob', glitchChance);
		blocks.setFloat('binaryIntensity', blockSize);
		camGame.filters = list;
		camHUD.filters = list.copy();
		bgCamera.filters = [filterOf['fisheye']].concat(list);
	}

	/** Las notas del rival van con el fondo. */
	function noteSpeed()
	{
		if (!modded) return;
		var speed:Float = Math.abs(bg.velocity.x) / THRESHOLD;
		for (note in play.unspawnNotes) if (!note.mustPress) note.multSpeed = speed;
		play.notes.forEachAlive(function(note:Note) if (!note.mustPress) note.multSpeed = speed);
	}

	/** onCountdownStarted. */
	function setupStrums()
	{
		strumsReady = true;
		if (modded)
		{
			for (i => strum in play.opponentStrums.members)
			{
				strum.downScroll = true;
				strum.scale.set(1.5, 1.5);
				strum.x = -strum.width - 1000;
				strum.y = -190 + (strum.height + 150) * i;
				strum.direction = 180;
				strum.angle = 90;
				strum.cameras = [bgCamera];
				strum.scrollFactor.set(1, 1);
			}
			for (i => strum in play.playerStrums.members)
			{
				strum.x = SonicStage.SPREAD_X[i];
				strum.y += ClientPrefs.data.downScroll ? 10 : -10;
			}
		}
		if (blueCam != null) dropStrums();
	}

	// ---------------------------------------------------------------- el pantallazo azul (transition.hx)
	function blueIntro()
	{
		if (!firstPlay || play.replaying)
		{
			startCountdown();
			return;
		}
		play.skipArrowStartTween = true; // las flechas caen opacas sobre el azul: con el fundido de Psych no se las veia caer
		blueCam = new FlxCamera();
		blueCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(blueCam, false);
		strumCam = new FlxCamera();
		strumCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(strumCam, false);

		var before:Int = LoadingState.takeBlue(); // detras de Fate, en el Star Road: la cuenta ya viene empezada
		percent = Std.int(Math.max(0, before));
		var picture:Array<FlxSprite> = LoadingState.bluePicture(percent);
		for (spr in picture)
		{
			spr.cameras = [blueCam];
			add(spr);
		}
		blueScreen = picture[0];
		percentText = cast picture[1];
		if (ClientPrefs.data.shaders)
		{
			blueGlitch = play.createRuntimeShader('gotta-go-bsodGlitch');
			blueGlitch.setFloat('uTime', 0);
			blueGlitch.setFloat('uIntensity', 0);
			blueCam.filters = [new ShaderFilter(blueGlitch)];
		}
		percentTimer = before >= 0 ? 0.2 : 0.8;
		blueTime = blueBase = blueBurst = 0;
		counting = true;
	}

	function updateBlue(elapsed:Float)
	{
		if (counting)
		{
			if (Controls.instance.ACCEPT && percent < 100)
			{
				percent = 100;
				percentText.text = '100% complete';
				percentTimer = 0.2;
			}
			percentTimer -= elapsed;
			if (percentTimer <= 0)
			{
				if (percent >= 100)
				{
					counting = false;
					blueBase = 0.35;
					blueBurst = 1;
					blueCam.shake(0.01, 0.25);
					startCountdown();
				}
				else
				{
					percent = Std.int(Math.min(100, percent + FlxG.random.int(2, 14)));
					percentText.text = '$percent% complete';
					percentTimer = percent >= 100 ? 0.6 : FlxG.random.bool(15) ? FlxG.random.float(0.5, 0.9) : FlxG.random.float(0.08, 0.3);
				}
			}
		}
		if (blueGlitch == null || (blueBase <= 0 && blueBurst <= 0)) return;
		blueTime += elapsed;
		blueBurst = Math.max(0, blueBurst - elapsed * 2.5);
		blueGlitch.setFloat('uTime', blueTime);
		blueGlitch.setFloat('uIntensity', Math.max(blueBase, blueBurst));
	}

	/** Las flechas de BF caen por delante del azul. */
	function dropStrums()
	{
		for (i => strum in play.playerStrums.members)
		{
			var home:Float = strum.y;
			strum.cameras = [strumCam];
			strum.y = -strum.height - 60;
			FlxTween.tween(strum, {y: home}, 0.7, {ease: FlxEase.backOut, startDelay: 0.12 * i});
		}
	}

	override function startSong()
	{
		if (blueCam == null) return;
		blueBase = 0;
		blueBurst = 1;
		blueCam.shake(0.015, 0.3);
		FlxTween.tween(blueCam, {alpha: 0}, 0.4, {onComplete: function(_) endBlue()});
	}

	function endBlue()
	{
		if (blueCam == null) return;
		for (strum in play.playerStrums.members) strum.cameras = [camHUD];
		for (spr in [blueScreen, percentText])
		{
			play.remove(spr, true);
			spr.destroy();
		}
		FlxG.cameras.remove(blueCam);
		FlxG.cameras.remove(strumCam);
		blueCam = strumCam = null;
		blueGlitch = null;
	}

	// ---------------------------------------------------------------- cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (blueCam != null) updateBlue(elapsed);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (!strumsReady && play.strumLineNotes.length >= 8) setupStrums();
		bgCamera.zoom = camGame.zoom;
		bgCamera.scroll.copyFrom(camGame.scroll);
		if (!frozen) return;
		frozenTime += elapsed;
		if (clones != null) clones.setFloat('iTime', frozenTime);
		if (hud != null)
		{
			hud.iconBF.scale.set(iconScale, iconScale);
			hud.iconOpp.scale.set(iconScale, iconScale);
			hud.scoreText.scale.set(textScale, textScale);
		}
		stopMotion(true);
	}

	function stopMotion(on:Bool)
	{
		dad.animPaused = on;
		for (strum in play.strumLineNotes.members)
			if (strum != null && strum.animation.curAnim != null) strum.animation.curAnim.paused = on;
	}

	override function beatHit()
	{
		super.beatHit();
		if (glitch != null && curBeat % glitchEvery == 0) glitch.setFloat('time', FlxG.random.float(0, 50));
	}

	// ---------------------------------------------------------------- eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName == 'gottaEvents') gottaEvent(value1.trim(), value2);
	}

	function gottaEvent(what:String, value2:String)
	{
		switch (what)
		{
			case 'fadeout':
				if (pixelTween != null) pixelTween.cancel();
				pixelTween = FlxTween.num(0, 200, Conductor.crochet / 1000 / play.playbackRate, {ease: FlxEase.cubeIn}, function(v:Float)
				{
					pixelSize = v;
					refreshFilters();
				});

			case 'fadeback':
				if (pixelTween != null) pixelTween.cancel();
				if (ClientPrefs.data.flashing) camHUD.flash(0x55FF0000, 1, null, true);
				pixelSize = 0;
				glitchChance = 0.15;
				bg.velocity.x = -2000;
				noteSpeed();
				refreshFilters();

			case 'XD':
				if (ghostBefore == null) ghostBefore = ClientPrefs.data.ghostTapping;
				ClientPrefs.data.ghostTapping = true;

			case 'pauseshit':
				hang();

			case 'blackshit':
				illegal.visible = false;
				vignette.alpha = 0.75;
				frozen = false;
				blockSize = 0;
				refreshFilters();
				bgCamera.visible = camGame.visible = camHUD.visible = false;

			case 'resumeshit':
				resume();

			case 'glitchness':
				FlxTween.tween(vignette, {alpha: 1}, 10 / play.playbackRate);
				glitchChance = 0.4;
				refreshFilters();

			case 'speed':
				var every:Null<Int> = Std.parseInt(value2);
				glitchEvery = every == null || every < 1 ? 1 : every;

			case 'end':
				bgCamera.visible = camHUD.visible = camGame.visible = false;

			case 'lyricslol':
				lyricSprite.visible = true;
				lyricSprite.animation.play('idle', true);

			default:
				lyric(what);
		}
	}

	/** "pauseshit": el juego se queda colgado. */
	function hang()
	{
		illegal.visible = true;
		glitchChance = 0.5;
		blockSize = 6;
		frozen = true;
		frozenTime = 0;
		iconScale = hud != null ? hud.iconBF.scale.x : 1;
		textScale = hud != null ? hud.scoreText.scale.x : 1;
		cpuAssist(true);
		play.camZoomingDecay = 0;
		play.cameraSpeed = 0;
		bg.velocity.x = 0;
		play.noteKillOffset = 9999999999;
		notesStill(true);
		refreshFilters();
	}

	/** "resumeshit": vuelve de golpe, y mas deprisa. */
	function resume()
	{
		glitchChance = 0.3;
		bg.velocity.x = -2500;
		noteSpeed();
		play.cameraSpeed = 1.15;
		play.camZoomingDecay = 1;
		giveGhostBack();
		play.noteKillOffset = Math.max(Conductor.stepCrochet, 350 / play.songSpeed * play.playbackRate);
		new FlxTimer().start(1.3 / play.playbackRate, function(_) cpuAssist(false));
		stopMotion(false);
		bgCamera.visible = camGame.visible = camHUD.visible = true;
		notesStill(false);
		refreshFilters();
	}

	function notesStill(on:Bool)
	{
		for (note in play.unspawnNotes) note.copyY = !on;
		play.notes.forEachAlive(function(note:Note) note.copyY = !on);
	}

	/** La letra en la puntuacion y en el titulo de la ventana ("l0" a "l12"). */
	function lyric(what:String)
	{
		if (hud == null) return;
		switch (what)
		{
			case 'l1': hud.takenText = 'It\'s: ${play.songScore} | Misses: ${play.songMisses}';
			case 'l2': hud.takenText = 'It\'s: gone | Misses: ${play.songMisses}';
			case 'l3': hud.takenText = 'It\'s: gone | to: ${play.songMisses}';
			case 'l4': hud.takenText = 'It\'s: gone | to: plan?';
			case 'l5': title('Now');
			case 'l6': title('Now You\'ll');
			case 'l7': title('Now You\'ll see...');
			case 'l8': hud.takenText = 'Come | to: plan?';
			case 'l9': hud.takenText = 'Come With: plan?';
			case 'l10': hud.takenText = 'Come With Me...';
			case 'l11':
				hud.takenText = 'FAS';
				title('FAS');
				lyricSprite.x += 80;
			case 'l12':
				hud.takenText = 'FASTER!';
				title('FASTER!');
			case 'l0':
				hud.takenText = null;
				title(null);
		}
	}

	/** El titulo de la ventana; null = el que tenia. */
	function title(text:String)
	{
		var window = lime.app.Application.current.window;
		if (window == null) return;
		if (text == null)
		{
			if (windowTitle != null) window.title = windowTitle;
			windowTitle = null;
			return;
		}
		if (windowTitle == null) windowTitle = window.title;
		window.title = text;
	}

	function giveGhostBack()
	{
		if (ghostBefore != null) ClientPrefs.data.ghostTapping = ghostBefore;
		ghostBefore = null;
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		if (!Std.isOfType(SubState, GameOverSubstate)) return;
		giveGhostBack();
		title(null);
		bgCamera.visible = false;
		camGame.visible = true;
		illegal.visible = lyricSprite.visible = false;
		if (blueCam != null) blueCam.visible = strumCam.visible = false;
	}

	override function destroy()
	{
		giveGhostBack();
		title(null);
		super.destroy();
	}
}

/** La muerte de stages/gottago.hx: la misma escena en azul, con Red Glove burlandose; todo pixelado al entrar y con glitch. */
@:access(states.PlayState)
class GottaGoGameOver extends GameOverCustom
{
	var pixel:ErrorHandledRuntimeShader;
	var glitch:ErrorHandledRuntimeShader;
	var blocks:ErrorHandledRuntimeShader;
	var glitchTimer:Float;

	public function new()
	{
		super();
		wholeLastFrame = true;
	}

	override function create()
	{
		var play:PlayState = PlayState.instance;
		var cam:FlxCamera = FlxG.camera;
		cam.bgColor = FlxColor.BLACK;
		glitchTimer = 0.5;

		var bg:FlxBackdrop = new FlxBackdrop(Paths.image('gotta-go/gameover/bg'), X);
		bg.scale.set(0.9, 0.9);
		bg.updateHitbox();
		bg.y = -600;
		bg.scrollFactor.set(0.6, 0.6);
		bg.antialiasing = false;
		var ring:FlxSprite = new FlxSprite(-1100, -310).loadGraphic(Paths.image('gotta-go/gameover/ring'));
		ring.scale.set(0.65, 0.65);
		ring.updateHitbox();
		ring.antialiasing = ClientPrefs.data.antialiasing;
		sub.insert(0, ring);
		sub.insert(0, bg);
		sub.boyfriend.setPosition(play.dadGroup.x - 330, play.dadGroup.y - 30);
		sub.add(GottaGoStage.illegalPicture(play.camOther, 100));

		cam.follow(null);
		cam.targetOffset.set();
		cam.zoom = 0.6;
		cam.scroll.set(play.camFollow.x - FlxG.width / 2, play.camFollow.y - FlxG.height / 2);
		FlxG.sound.music.loadEmbedded(Paths.music('gotta-go/gameOver'), true);
		FlxG.sound.music.volume = 1;
		FlxG.sound.music.play(true);

		if (!ClientPrefs.data.shaders) return;
		pixel = play.createRuntimeShader('gotta-go-pixel');
		glitch = play.createRuntimeShader('gotta-go-glitch');
		glitch.setFloat('prob', 0.45);
		glitch.setFloat('time', 0);
		glitch.setFloat('intensityChromatic', 0);
		blocks = play.createRuntimeShader('gotta-go-individualGlitches');
		blocks.setFloat('binaryIntensity', 0);
		pixel.setFloat('pixelsize', 15);
		cam.filters = [new ShaderFilter(pixel), new ShaderFilter(glitch), new ShaderFilter(blocks)];
		FlxTween.num(15, 0, Conductor.crochet / 250, {ease: FlxEase.cubeOut}, function(v:Float) pixel.setFloat('pixelsize', v));
	}

	override function update(elapsed:Float)
	{
		if (glitch == null || (glitchTimer -= elapsed) > 0) return;
		glitchTimer = 0.5;
		glitch.setFloat('time', FlxG.random.float(0, 50));
	}

	override function confirm()
	{
		if (ClientPrefs.data.flashing) FlxG.camera.flash(0x811414FF, 1, null, true);
		// el mod corta a negro de golpe a 1,7 s, sin esperar al fundido
		new FlxTimer().start(1.7, function(_) for (cam in FlxG.cameras.list) cam.alpha = 0);
		if (glitch == null) return;
		glitch.setFloat('prob', 0.8);
		blocks.setFloat('binaryIntensity', 0.1);
		var steps:Array<Array<Float>> = [[0.2, 6], [0.3, 5], [0.6, 8], [0.7, 2], [1, 5], [1.2, 1], [1.3, 7], [1.5, 6]];
		for (step in steps) new FlxTimer().start(step[0], function(_) blocks.setFloat('binaryIntensity', step[1]));
	}
}
