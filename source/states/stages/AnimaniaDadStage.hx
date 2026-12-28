package states.stages;

import backend.ArrowMods;
import backend.Cards;
import flixel.FlxBasic;
import flixel.FlxObject;
import flixel.addons.display.FlxBackdrop;
import flixel.sound.FlxSound;
import flixel.util.FlxAxes;
import objects.Character;
import objects.Note;
import objects.StrumNote;
import openfl.display.BlendMode;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import shaders.RainShader;
import states.stages.DustinStage.DustinZoomSprite;
import substates.GameOverSubstate;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

/**
 * El callejon de servicio de Dad Battle de ANIMANIA! v0.6 (serviceEnterance + data/songs/dadbattle/*.script; portada el
 * 27/12/2026). Encima de lo comun (AnimaniaStage):
 *  - El decorado que el conversor no pasa (cielo, ciudad, niebla, lluvia, cajas, capa de abajo), los coches que cruzan con
 *    su sonido, el ruido de la lluvia, la camara que se mece, el reflejo de los dos en el suelo y la lluvia (shader).
 *  - La fila del rival no esta en el HUD: esta en el mundo, detras de su padre, grande, medio transparente y moviendose
 *    (su modchart). La del jugador entra en el pulso 37 y se mueve despues del solo.
 *  - Las notas del solo ("solotime"): aparecen ya cerca, fallarlas no cuesta nada y acertarlas da 800 puntos.
 *  - En el pulso 223 el video del solo tapa el juego; al acabar BF deja de estar enfadado, el padre pasa a su otra pose,
 *    la luz roja se apaga, entran unos rayos de luz y (con los shaders) los dos se iluminan por detras hacia el final.
 * Lo que no esta: el borde de luz de V-Slice (DropShadowShader) es aqui un halo detras de cada uno, porque sus dibujos son
 * atlas de Animate. Los campos, sin valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
@:access(flixel.FlxBasic)
class AnimaniaDadStage extends AnimaniaStage
{
	static inline final ALLEY:String = 'animania/alley/';
	/** Donde esta la fila del rival (su yOffset) antes del pulso 31 y despues. */
	static inline final DAD_Y:Float = -100;
	static inline final SOLO_BEAT:Int = 223;

	var redOverlay:FlxSprite;
	var mists:Array<FlxBackdrop>;
	var vending:FlxSprite;
	var fgMist:FlxSprite;
	var cars:FlxSprite;
	var carsBack:FlxSprite;
	var timer:Float;
	var flickerTime:Float;
	var flickerTarget:Float;

	var rain:RainShader;
	var rainMult:Float;
	var rainSound:FlxSound;
	var carSound:FlxSound;
	var ride:Array<FlxSound>;
	var carFree:Array<Bool>;
	var lightChange:Int;
	var gfSpot:FlxObject;

	var holyShader:ErrorHandledRuntimeShader;
	var holy:HolyValue;
	var godrays:AnimaniaParallax;
	var godShader:ErrorHandledRuntimeShader;
	var danger:FlxSprite;
	var dangerShader:ErrorHandledRuntimeShader;
	var dangerTime:Float;

	var bfRim:AnimaniaEcho;
	var dadRim:AnimaniaEcho;

	var line:AnimaniaWorldStrums;
	var lineBusy:Bool;
	var lineTween:FlxTween;
	var mods:ArrowMods;

	var camVideo:FlxCamera;
	#if VIDEOS_ALLOWED
	var video:FlxVideoSprite;
	#end
	var videoOn:Bool;
	var soloDone:Bool;
	var black:FlxSprite;

	override function create()
	{
		super.create();
		replaySteps = true;
		mists = [];
		ride = [];
		carFree = [true, true];
		timer = flickerTime = dangerTime = 0;
		flickerTarget = 1;
		rainMult = 1;
		lightChange = 0;
		videoOn = soloDone = lineBusy = false;
		kindSuffixes.set('fresh', '-fresh');
		kindSuffixes.set('blush', '-blush');

		// en el centro, con el zoom de la muerte del mod (el del escenario x 1,1): el punto de camara del mod no vale con su atlas aqui
		GameOverSubstate.centeredZoom = 0.5;
		GameOverSubstate.deathSoundName = 'animania/loss';
		GameOverSubstate.loopSoundName = 'animania/gameOver';
		GameOverSubstate.endSoundName = 'animania/gameOverEnd';
		Paths.sound('animania/loss');
		Paths.sound('animania/car');
		Paths.music('animania/gameOver');
		Paths.music('animania/gameOverEnd');

		if (ClientPrefs.data.shaders)
		{
			// la capa de luz de despues del solo: "overlay", que OpenFL no tiene en GPU
			holyShader = play.createRuntimeShader('vslice-overlay');
			var graphic = Paths.image(ALLEY + 'holygrad');
			if (holyShader != null && graphic != null)
			{
				holy = new HolyValue();
				holyShader.setSampler2D('overlayTex', graphic.bitmap);
				holyShader.setFloatArray('imgRect', [-500, -200, 2464, 1126]);
				holyShader.setFloat('blendMode', 0);
				holyShader.setFloat('overlayAlpha', 0);
				addFilter(holyShader);
			}
		}
	}

	// ------------------------------------------------------------------ montaje
	function place(obj:FlxBasic, z:Float)
	{
		add(obj);
		propZ.set(obj, z);
	}

	function parallax(image:String, x:Float, y:Float, sx:Float, sy:Float, scroll:Float, zoomFactor:Float, initialZoom:Float):AnimaniaParallax
	{
		var spr = new AnimaniaParallax(x, y);
		spr.loadGraphic(Paths.image(ALLEY + image));
		spr.scale.set(sx, sy);
		spr.updateHitbox();
		spr.scrollFactor.set(scroll, scroll);
		spr.zoomFactor = zoomFactor;
		spr.initialZoom = initialZoom;
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	/** Un prop que es un atlas de Animate: el simbolo entero (o el tramo de una etiqueta), en bucle. */
	function atlas(folder:String, symbol:String, x:Float, y:Float, ?label:String):FlxAnimate
	{
		var spr = new FlxAnimate(x, y);
		Paths.loadAnimateAtlas(spr, ALLEY + folder);
		if (label != null) spr.anim.addByFrameLabel('a', label, 24, true);
		else AnimaniaStage.exactAnim(spr, 'a', symbol, true);
		spr.anim.play('a', true);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function buildScenery()
	{
		var low:Bool = ClientPrefs.data.lowQuality;
		var clear:Bool = play.distractionsHidden();
		place(parallax('skybox', -1250, -750, 3610 / 2527, 2197 / 1538, 0.5, 0.6, 0.7), -1);
		var city = atlas('city far', 'city far', -1700, -1300);
		city.scrollFactor.set(0.6, 0.7);
		place(city, 2);
		var bottom = parallax('bottom_overlay', -1500, 500, 2, 2.5, 1, 0.4, 0.5);
		bottom.blend = BlendMode.MULTIPLY;
		place(bottom, 37);
		if (low) return;

		var pillar = atlas('pillar', 'pillar', -1320, -350);
		pillar.scrollFactor.set(0.9, 0.9);
		place(pillar, 9);
		if (!clear)
		{
			var boxes = atlas('fg boxes', 'fg boxes', 400, 520, 'ass');
			boxes.scrollFactor.set(1.1, 1.1);
			place(boxes, 30);
			var drops = atlas('rain spritemap', 'rain spritemap', -1650, 270);
			drops.scrollFactor.set(1.1, 1.1);
			place(drops, 22);
		}

		// imagen, x, y, scroll, zIndex, alpha, velocidad, escala
		var data:Array<Array<Dynamic>> = [
			['mistMid', -650, 340, 1.2, 1000, 0.6, 172, 1.0],
			['mistMid', -650, 305, 1.1, 1000, 0.6, 150, 1.0],
			['mistBack', -650, 315, 1.2, 1001, 0.8, -80, 1.0],
			['mistMid', -650, 320, 0.95, 30, 0.5, -50, 0.8],
			['mistBack', -650, -250, 0.8, 5, 1.0, 40, 0.7],
			['mistMid', -650, -400, 0.5, 7, 1.0, 20, 1.1]
		];
		for (i in 0...data.length)
		{
			var d = data[i];
			var mist = new FlxBackdrop(Paths.image(ALLEY + d[0]), FlxAxes.X);
			mist.setPosition(d[1], d[2]);
			mist.scrollFactor.set(d[3], d[3]);
			mist.blend = BlendMode.ADD;
			mist.color = 0xFF5C5C5C;
			mist.alpha = d[5];
			mist.velocity.x = d[6];
			// las texturas estan a la mitad
			mist.scale.set(d[7] * 2, d[7] * 2);
			mist.updateHitbox();
			mist.setPosition(d[1], d[2]);
			mist.antialiasing = ClientPrefs.data.antialiasing;
			mists.push(mist);
			// la carta verde quita la niebla que va por delante de los dos
			if (clear && d[4] > 23) mist.visible = false;
			place(mist, d[4]);
		}
	}

	override function createPost()
	{
		buildScenery();
		redOverlay = props.get('fgRedOverlay');
		vending = props.get('vendingLight');
		fgMist = props.get('fgMist');
		cars = props.get('phillyCars');
		carsBack = props.get('phillyCars2');
		var shadersOn:Bool = ClientPrefs.data.shaders;

		if (shadersOn && !ClientPrefs.data.lowQuality)
		{
			place(new AnimaniaEcho(boyfriend, true, 900), 21);
			place(new AnimaniaEcho(dad, true, 885), 21);
		}
		if (shadersOn)
		{
			bfRim = new AnimaniaEcho(boyfriend, false, 0);
			bfRim.rimColor = 0xFFFFF56D;
			dadRim = new AnimaniaEcho(dad, false, 0);
			bfRim.strength = dadRim.strength = 0;
			place(bfRim, 21.5);
			place(dadRim, 21.5);

			godrays = new AnimaniaParallax((FlxG.width - FlxG.width * 1.5) / 2, 0);
			godrays.makeGraphic(Std.int(FlxG.width * 1.5), FlxG.height, FlxColor.BLACK);
			godShader = play.createRuntimeShader('animania-godlight');
			if (godShader != null)
			{
				godShader.setFloatArray('rayColor', [1.3, 1.2, 0.9]);
				godShader.setFloatArray('resolution', [godrays.width, godrays.height]);
				godShader.setFloat('iTime', 0);
				godrays.shader = godShader;
			}
			godrays.scrollFactor.set(1, 0);
			godrays.zoomFactor = 0;
			godrays.blend = BlendMode.ADD;
			godrays.alpha = 0;
			godrays.visible = godShader != null;
			place(godrays, 898);
		}

		line = new AnimaniaWorldStrums();
		line.baseY = ClientPrefs.data.downScroll ? FlxG.height - Note.swagWidth - 24 : 24;
		line.yOff = lineRest() - 50;
		place(line, 21);

		super.createPost();

		if (shadersOn)
		{
			for (char in [boyfriend, dad])
			{
				var s = play.createRuntimeShader('woc-adjustColor');
				if (s == null) continue;
				s.setFloat('brightness', -5);
				s.setFloat('hue', -26);
				s.setFloat('contrast', 0);
				s.setFloat('saturation', -16);
				char.shader = s;
			}
			if (!play.distractionsHidden())
			{
				rain = new RainShader();
				rain.scale = FlxG.height / 300;
				rain.intensity = 0.1;
				rain.setRainColor(0xFF5DD19B);
				var filters:Array<openfl.filters.BitmapFilter> = camGame.filters != null ? camGame.filters : [];
				filters.push(new ShaderFilter(rain));
				camGame.filters = filters;
			}
		}
		gfSpot = new FlxObject(1870, 490);
		rainSound = loop('animania/rainAmbience', 0);
		carSound = loop('animania/carAmbience', 0.1);
		for (i in 0...2)
		{
			var s = FlxG.sound.load(Paths.sound('animania/car'), 0, true);
			s.proximity(-1750, 450, gfSpot, 1000, true);
			ride.push(s);
		}
		resetCars();
		if (redOverlay != null) FlxTween.tween(redOverlay, {alpha: 0.5}, 2, {ease: FlxEase.sineInOut, type: PINGPONG});

		tweenBar(0, 40, 0, null, null);
		tweenBar(1, 40, 0, null, null);
		boyfriend.idleSuffix = '-angry';
		boyfriend.recalculateDanceIdle();
		boyfriend.dance();

		play.healthBar.alpha = 0;
		iconBf.alpha = iconDad.alpha = 0;
		buildDanger();
		buildSoloNotes();
		buildMods();
		buildVideo();

		black = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		black.setGraphicSize(FlxG.width, FlxG.height);
		black.updateHitbox();
		black.cameras = [camOther];
		black.scrollFactor.set();
		black.alpha = 0;
		add(black);
	}

	function loop(key:String, volume:Float):FlxSound
	{
		var s = FlxG.sound.load(Paths.sound(key), volume, true);
		s.play(false, FlxG.random.float(0, Math.max(0, s.length - 100)));
		return s;
	}

	/** El degradado rojo que late sobre la barra de vida. */
	function buildDanger()
	{
		if (!ClientPrefs.data.shaders) return;
		dangerShader = play.createRuntimeShader('animania-danger');
		if (dangerShader == null) return;
		dangerTime = -300;
		danger = new FlxSprite().loadGraphic(Paths.image('animania/hud/whitebar'));
		danger.shader = dangerShader;
		danger.flipY = ClientPrefs.data.downScroll;
		danger.antialiasing = ClientPrefs.data.antialiasing;
		danger.visible = hudShown();
		var at:Int = play.uiGroup.members.indexOf(play.healthBar);
		play.uiGroup.insert(at + 1, danger);
		dangerShader.setFloat('cutoff', 0.5);
		dangerShader.setFloat('fadeSize', 0.5);
		dangerShader.setFloat('gradientAlpha', 0);
	}

	function buildSoloNotes()
	{
		play.ownScore = 0; // las notas del solo acertadas (mision 'own')
		for (note in play.unspawnNotes)
		{
			if (note == null || note.noteType != 'solotime') continue;
			note.texture = 'animania/notes/solotime';
			note.rgbShader.enabled = false;
			note.noteSplashData.disabled = true;
			note.noAnimation = note.noMissAnimation = true;
			note.missHealth = 0;
			note.ratingDisabled = true;
			note.ignoreNote = true; // fallarla no cuenta
			note.copyAlpha = false;
			note.alpha = 0;
			note.extraData.set('solo', true);
		}
	}

	/** El modchart de la fila del jugador (pasos = pulsos x 4). */
	function buildMods()
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var hard:Bool = backend.Difficulty.getString(null, false).toLowerCase() == 'hard';
		mods = new ArrowMods(play);
		if (Cards.on('green'))
		{
			mods.disabled.set('drunk', true);
			mods.disabled.set('tipsy', true);
		}
		if (hard) mods.set(0, 'drunk', 0.15);
		mods.set(0, 'x', 50);
		mods.set(0, 'y', 50);
		mods.setLine(0, 'alpha', 0, 0);
		for (lane in 0...4) mods.setLine(0, 'alpha$lane', 1, 0);
		mods.ease(148, 156, 'x', 0, 'circOut');
		mods.ease(148, 152, 'y', 0, 'circOut');
		for (lane in 0...4) mods.easeLine(148 + lane * 0.8, 152 + lane * 0.8, 'alpha$lane', 0, 'quadOut', 0);
		mods.easeLine(SOLO_BEAT * 4, SOLO_BEAT * 4 + 4, 'alpha', 1, 'circOut', 0);
		// despues del video, las flechas se quedan bailando
		var after:Float = SOLO_BEAT * 4 + 500 / Conductor.stepCrochet;
		mods.ease(after, after + 6500 / Conductor.stepCrochet, 'tipsy', 0.3, 'circOut');
		mods.ease(after, after + 6500 / Conductor.stepCrochet, 'drunk', hard ? 0.3 : 0.2, 'circOut');
		mods.easeLine(284 * 4, 284 * 4 + 7, 'alpha', 0, 'sineInOut', 0);
		var beat:Int = 284;
		while (beat < 384)
		{
			mods.setLine(beat * 4, 'grow', 0.1, 0);
			mods.easeLine(beat * 4, beat * 4 + 4, 'grow', -0.05, 'sineOut', 0);
			beat += 2;
		}
		mods.easeLine(384 * 4, 385 * 4, 'alpha', 1, 'sineIn', 0);
		mods.ease(384 * 4, 385 * 4, 'y', down ? 30 : -30, 'sineIn');
		mods.start(false);
	}

	function buildVideo()
	{
		#if VIDEOS_ALLOWED
		camVideo = new FlxCamera();
		camVideo.bgColor = 0;
		insertCamera(camVideo, camGame);
		video = new FlxVideoSprite();
		video.antialiasing = ClientPrefs.data.antialiasing;
		video.cameras = [camVideo];
		video.scrollFactor.set();
		video.visible = false;
		video.bitmap.onFormatSetup.add(function()
		{
			if (video == null || video.bitmap == null || video.bitmap.bitmapData == null) return;
			video.setGraphicSize(FlxG.width, FlxG.height);
			video.updateHitbox();
			video.screenCenter();
			// OJO (ver DustinStage): pausar dentro de onFormatSetup podia bloquear el juego; al final del fotograma
			FlxG.signals.postUpdate.addOnce(function()
			{
				if (video == null || video.bitmap == null || videoOn) return;
				video.pause();
				video.bitmap.time = 0;
			});
		});
		video.bitmap.onEndReached.add(function() FlxG.signals.postUpdate.addOnce(endSolo));
		if (video.load(Paths.video('animania/dadbattle-solo')))
		{
			video.volumeAdjust = 0; // el video no tiene que sonar: la musica sigue
			video.play();
		}
		else trace('animania: no se pudo cargar videos/animania/dadbattle-solo');
		add(video);
		#end
	}

	// ------------------------------------------------------------------ el solo
	function startSolo()
	{
		if (soloDone || videoOn) return;
		videoOn = true;
		FlxTween.tween(play.timeBar, {alpha: 0}, 1, {ease: FlxEase.sineIn});
		FlxTween.tween(play.timeTxt, {alpha: 0}, 1, {ease: FlxEase.sineIn});
		setHealthVisible(false);
		#if VIDEOS_ALLOWED
		if (video == null) return;
		var at:Int = play.videoAt(video);
		if (at < 0)
		{
			endSolo(); // empezando a mitad: ya habria acabado
			return;
		}
		video.stop();
		video.visible = true;
		video.play();
		video.volumeAdjust = 0;
		video.bitmap.time = at;
		video.bitmap.rate = play.playbackRate;
		#end
	}

	function endSolo()
	{
		if (soloDone || !videoOn) return;
		soloDone = true;
		videoOn = false;
		#if VIDEOS_ALLOWED
		if (video != null)
		{
			video.visible = false;
			video.stop();
		}
		#end
		if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 1);
		setHealthVisible(true);
		boyfriend.idleSuffix = '';
		boyfriend.recalculateDanceIdle();
		dad.idleSuffix = '-alt';
		dad.recalculateDanceIdle();
		if (redOverlay != null)
		{
			FlxTween.cancelTweensOf(redOverlay);
			FlxTween.tween(redOverlay, {alpha: 0}, 8, {startDelay: 1, ease: FlxEase.sineInOut});
		}
		if (holy != null)
		{
			FlxTween.tween(holy, {value: 0.6}, 3, {startDelay: 2, ease: FlxEase.sineInOut});
			FlxTween.tween(holy, {value: 0}, 6, {startDelay: 20.75, ease: FlxEase.sineInOut});
		}
		if (godrays != null)
		{
			FlxTween.tween(godrays, {alpha: 0.1}, 3, {startDelay: 2, ease: FlxEase.sineInOut});
			FlxTween.tween(godrays, {alpha: 0}, 6, {startDelay: 20.75, ease: FlxEase.sineInOut});
		}
		FlxTween.tween(play.timeBar, {alpha: 0.8}, 1, {ease: FlxEase.sineOut});
		FlxTween.tween(play.timeTxt, {alpha: 0.8}, 1, {ease: FlxEase.sineOut});
	}

	function setHealthVisible(on:Bool)
	{
		var shown:Bool = on && hudShown();
		play.healthBar.visible = shown;
		iconBf.visible = iconDad.visible = shown;
		if (danger != null) danger.visible = shown;
	}

	// ------------------------------------------------------------------ pulsos
	override function songBeat(beat:Int)
	{
		if (!ClientPrefs.data.lowQuality && !play.paused)
		{
			if (FlxG.random.bool(15) && beat != lightChange + 8 && carFree[0]) drive(0);
			if (FlxG.random.bool(15) && beat != lightChange + 8 && carFree[1]) drive(1);
		}
		if (beat == lightChange + 8) lightChange = beat;
		if (beat > 222 && beat < 250 && play.vocals != null) play.vocals.volume = 1;
		switch (beat)
		{
			case 31:
				var alpha:Float = ClientPrefs.data.healthBarAlpha;
				for (obj in ([play.healthBar, iconBf, iconDad] : Array<Dynamic>))
					FlxTween.tween(obj, {alpha: alpha}, 0.75 / play.playbackRate, {ease: FlxEase.backOut});
				if (!ClientPrefs.data.lowQuality)
				{
					var half:Float = Conductor.crochet / 2000 / play.playbackRate;
					FlxTween.tween(line, {alphaLine: 0.5}, half, {ease: FlxEase.quadOut});
					FlxTween.tween(line, {yOff: lineRest()}, half, {ease: FlxEase.circOut});
				}
			case SOLO_BEAT:
				startSolo();
			case 284:
				endSolo(); // por si el video no ha avisado
				rainMult = 0.4;
				rim(0.33, 3, 2);
			case 348:
				rim(0, 4, 0);
			case 384:
				FlxTween.tween(play.healthBar, {y: play.healthBar.y + 50, alpha: 0}, 0.6 / play.playbackRate, {ease: FlxEase.sineIn});
				for (icon in [iconBf, iconDad]) FlxTween.tween(icon, {alpha: 0}, 0.6 / play.playbackRate, {ease: FlxEase.sineIn});
				if (danger != null) FlxTween.tween(danger, {alpha: 0}, 0.6 / play.playbackRate, {ease: FlxEase.sineIn});
				FlxTween.tween(play.timeBar, {alpha: 0}, 1, {ease: FlxEase.sineIn});
				FlxTween.tween(play.timeTxt, {alpha: 0}, 1, {ease: FlxEase.sineIn});
			case 392:
				FlxTween.tween(black, {alpha: 1}, 2.5 / play.playbackRate, {ease: FlxEase.sineOut});
		}
	}

	/** El halo de luz: 0 apagado; 0.33 como el del mod. */
	function rim(to:Float, time:Float, delay:Float)
	{
		for (echo in [bfRim, dadRim])
			if (echo != null) FlxTween.tween(echo, {strength: to}, time, {startDelay: delay, ease: FlxEase.sineInOut});
	}

	// ------------------------------------------------------------------ iconos del padre
	override function dadIconScale():Float
		return 1.1;

	override function dadBopEvery():Int
	{
		return switch (iconDad.animation.name)
		{
			case 'win' | 'basic': 4;
			case 'predeath': 0;
			default: 8;
		}
	}

	/** Sus umbrales: a punto de morir < 0.4, perdiendo < 0.6, ganando > 1.6 (de su vida, 2 - la de BF). */
	override function dadIconState(health:Float)
		iconState(iconDad, health, 0.4, 0.6);

	override function moveIcons(elapsed:Float)
	{
		super.moveIcons(elapsed);
		if (iconDad != null && iconDad.animation.name == 'predeath' && !play.paused)
		{
			iconDad.x += FlxG.random.float(-2, 2);
			iconDad.y += FlxG.random.float(-2, 2);
		}
	}

	// ------------------------------------------------------------------ notas
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (note.extraData.exists('solo'))
		{
			soloHit(note);
			return;
		}
		// BF enfadado: sus propias poses, tambien en las del tipo "mom" (-alt)
		if (boyfriend.idleSuffix != '-angry' || note.noAnimation || note.gfNote) return;
		if (note.noteType != null && note.noteType != '' && note.noteType != 'Alt Animation') return;
		var anim:String = play.singAnimations[note.noteData % 4] + (note.animSuffix == '-alt' ? '-alt-angry' : '-angry');
		if (boyfriend.hasAnimation(anim))
		{
			boyfriend.playAnim(anim, true);
			boyfriend.holdTimer = 0;
		}
	}

	/** Una nota del solo: 800 puntos, sin contar para la precision ni el combo, y su propia salpicadura. */
	function soloHit(note:Note)
	{
		if (note.isSustainNote) return;
		play.ownScore++;
		var given:Int = 0;
		for (r in play.ratingsData) if (r.name == note.rating) given = r.score;
		if (!play.cpuControlled || backend.TestKeys.used) play.songScore += 800 - given;
		play.totalNotesHit -= note.ratingMod;
		if (play.combo > 0) play.combo--;
		var strum = play.playerStrums.members[note.noteData];
		if (strum == null || strum.alpha * strum.colorTransform.alphaMultiplier < 0.05) return;
		var color:String = note.noteData == 0 || note.noteData == 3 ? 'red' : 'yellow';
		var splash = new FlxSprite();
		splash.frames = Paths.getSparrowAtlas('animania/notes/solotime-splash');
		splash.animation.addByPrefix('a', 'note $color splash ${FlxG.random.int(1, 2)}', 24, false);
		splash.animation.play('a');
		splash.scale.set(0.7, 0.7);
		splash.updateHitbox();
		splash.setPosition(strum.x + strum.width / 2 - splash.width / 2, strum.y + strum.height / 2 - splash.height / 2);
		splash.cameras = [camHUD];
		splash.antialiasing = ClientPrefs.data.antialiasing;
		splash.animation.finishCallback = function(_) splash.kill();
		add(splash);
	}

	/** El bot no toca las notas que se pueden ignorar: las del solo, a mano. */
	function updateSoloNotes()
	{
		var hits:Array<Note> = [];
		for (note in play.notes.members)
		{
			if (note == null || !note.alive || !note.extraData.exists('solo')) continue;
			var near:Float = 1 - (note.strumTime - Conductor.songPosition) / 500;
			var strum = play.playerStrums.members[note.noteData];
			note.alpha = FlxMath.bound(FlxMath.bound(near, 0, 1) * 3 - 0.25, 0, 1) * (strum == null ? 1 : strum.alpha) * (note.isSustainNote ? 0.6 : 1);
			if (!play.cpuControlled || note.wasGoodHit || !note.ignoreNote || !note.canBeHit) continue;
			if (note.isSustainNote ? note.prevNote.wasGoodHit : note.strumTime <= Conductor.songPosition) hits.push(note);
		}
		for (note in hits)
		{
			note.ignoreNote = false;
			play.goodNoteHit(note);
		}
	}

	// ------------------------------------------------------------------ la fila del rival
	function lineRest():Float
		return ClientPrefs.data.downScroll ? -600 : DAD_Y;

	override function opponentSplash(direction:Int)
		line.splash(direction);

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (ClientPrefs.data.lowQuality) return;
		if (play.health > 0.1)
		{
			var drain:Float = note.isSustainNote ? 0.075 * Conductor.stepCrochet / 1000 : 0.0125;
			play.drainHealth(drain * (boyfriend.idleSuffix == '' ? 1 : Math.max(1, play.health * 0.85)));
		}
		if (note.isSustainNote) return;
		lineBusy = true;
		var x:Float = -200;
		var y:Float = lineRest();
		switch (note.noteData % 4)
		{
			case 0: x -= 25;
			case 1: y += 20;
			case 2: y -= 45;
			case 3: x += 35;
		}
		for (lane in 0...4) line.shake[lane] = 0.05;
		line.shake[note.noteData % 4] = 0.75;
		moveLine(x, y, 0.1);
	}

	function moveLine(x:Float, y:Float, time:Float)
	{
		if (lineTween != null) lineTween.cancel();
		lineTween = FlxTween.tween(line, {xOff: x, yOff: y}, time / play.playbackRate, {ease: FlxEase.circOut});
	}

	// ------------------------------------------------------------------ coches
	function resetCars()
	{
		for (i in 0...2)
		{
			var car = i == 0 ? cars : carsBack;
			if (car == null) continue;
			FlxTween.cancelTweensOf(car);
			car.setPosition(-1750, 450);
			car.angle = -20;
			carFree[i] = true;
		}
	}

	/** Un coche que cruza: 0 el de delante, hacia la derecha; 1 el del fondo, hacia la izquierda. */
	function drive(i:Int)
	{
		var car = i == 0 ? cars : carsBack;
		if (car == null) return;
		carFree[i] = false;
		FlxTween.cancelTweensOf(car);
		var variant:Int = FlxG.random.int(1, 4);
		car.animation.play('car$variant');
		var offset:Array<Array<Float>> = [[0.0, 120.0], [30.0, 65.0], [30.0, 60.0], [10.0, 120.0]];
		var range:Array<Float> = [[1.0, 1.7], [1.6, 2.4], [1.8, 2.5], [0.6, 1.9]][variant - 1];
		var time:Float = FlxG.random.float(range[0], range[1]) * 1.5 / play.playbackRate;
		car.offset.set(offset[variant - 1][0], offset[variant - 1][1]);
		var path:Array<FlxPoint> = i == 0 ? [FlxPoint.get(-1750, 550), FlxPoint.get(-1550, 330), FlxPoint.get(950, 360)]
			: [FlxPoint.get(950, 360), FlxPoint.get(-1550, 350), FlxPoint.get(-1750, 550)];
		if (i == 0) FlxTween.angle(car, -20, -1, time * 0.7);
		else FlxTween.angle(car, -1, -20, time * 0.75, {startDelay: time * 0.25});
		var sound = ride[i];
		sound.volume = 0;
		sound.play(true);
		sound.fadeIn(time * 0.5, 0, 0.9);
		FlxTween.quadPath(car, path, time, true, {onComplete: function(_)
		{
			sound.fadeOut(time * 0.5, 0, function(_)
			{
				sound.stop();
				carFree[i] = true;
			});
		}});
	}

	// ------------------------------------------------------------------ bucle
	override function cameraDrift(elapsed:Float)
		drift.set(Math.sin(timer * 0.15) * 25, Math.sin(timer * 0.05) * 10);

	override function updatePost(elapsed:Float)
	{
		if (!play.paused)
		{
			timer += elapsed;
			// la aberracion sigue a la luz roja
			if (redOverlay != null) chromaStrength = redOverlay.alpha / 8;
		}
		super.updatePost(elapsed);
		if (mods != null) mods.update(elapsed);
		hideOpponentLine();
		if (play.paused) return;
		updateSoloNotes();

		if (lineBusy && dad.getAnimationName().startsWith('idle'))
		{
			lineBusy = false;
			for (lane in 0...4) line.shake[lane] = 0.05;
			moveLine(-200, lineRest() - (dad.idleSuffix == '' ? 0 : 50), 0.25);
		}

		if (mists.length > 0)
		{
			var base:Array<Float> = [480, 460, 476, 470, -120, -280];
			var speed:Array<Float> = [0.35, 0.3, 0.4, 0.3, 0.35, 0.08];
			var reach:Array<Float> = [70, 80, 60, 70, 50, 100];
			for (i in 0...mists.length) mists[i].y = base[i] + Math.sin(timer * speed[i]) * reach[i];
			if (fgMist != null) fgMist.x = -1650 + Math.sin(timer * 0.85) * 15;
		}
		if (vending != null && !ClientPrefs.data.lowQuality)
		{
			flickerTime += Math.min(elapsed, 0.1);
			if (flickerTime > 0.05)
			{
				flickerTarget = FlxG.random.float(0.75, 1.2);
				flickerTime -= 0.05;
			}
			if (FlxG.game.ticks % 100 > 50) vending.alpha = FlxMath.lerp(vending.alpha, flickerTarget, 0.9);
		}
		if (rain != null)
		{
			var pos:Float = Conductor.songPosition;
			rain.intensity = pos > 0 && play.songLength > 0 ? 0.1 + 0.2 * Math.min(1, pos / play.songLength) : 0.1;
			rain.updateViewInfo(FlxG.width, FlxG.height, camGame);
			rain.update(elapsed * rainMult);
			if (rainSound != null) rainSound.volume = Math.min(0.1, rain.intensity);
		}
		for (i in 0...ride.length)
		{
			var car = i == 0 ? cars : carsBack;
			if (car == null) continue;
			ride[i].x = car.x;
			ride[i].y = car.y;
		}
		if (dangerShader != null)
		{
			dangerTime += elapsed * healthLerp;
			dangerShader.setFloat('cutoff', 1 - healthLerp / 2);
			dangerShader.setFloat('fadeSize', healthLerp / 2 * 0.9);
			dangerShader.setFloat('gradientAlpha', Math.cos(FlxEase.sineInOut(dangerTime)));
			danger.setPosition(play.healthBar.x + 24, play.healthBar.y + 3);
		}
		if (godShader != null) godShader.setFloat('iTime', FlxG.game.ticks / 1000);
		if (holyShader != null && holy != null)
		{
			holyShader.setFloatArray('camSize', [camGame.width, camGame.height]);
			holyShader.setFloatArray('camScroll', [0, 0]);
			holyShader.setFloat('camZoom', 0.5 + 0.5 * camGame.zoom);
			holyShader.setFloat('overlayAlpha', holy.value);
		}
	}

	/** La fila del rival no se ve en el HUD: la dibuja `line` en el mundo. */
	function hideOpponentLine()
	{
		for (strum in play.opponentStrums.members)
			if (strum != null)
			{
				strum.visible = false;
				strum.downScroll = true;
			}
		for (note in play.notes.members)
		{
			if (note == null || note.mustPress) continue;
			note.visible = false;
			if (note.isSustainNote) note.flipY = true;
		}
	}

	// ------------------------------------------------------------------ pausa y fin
	function sounds():Array<FlxSound>
		return [rainSound, carSound].concat(ride);

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		var dead:Bool = Std.isOfType(SubState, GameOverSubstate);
		for (s in sounds())
		{
			if (s == null) continue;
			if (dead) s.stop();
			else s.pause();
		}
		if (dead)
		{
			boyfriend.shader = null;
			if (camVideo != null) camVideo.visible = false;
		}
		#if VIDEOS_ALLOWED
		if (video != null && videoOn) video.pause();
		#end
	}

	override function closeSubState()
	{
		super.closeSubState();
		for (s in [rainSound, carSound]) if (s != null) s.resume();
		for (i in 0...ride.length) if (!carFree[i]) ride[i].resume();
		#if VIDEOS_ALLOWED
		if (video != null && videoOn) video.resume();
		#end
	}

	override function destroy()
	{
		for (s in sounds()) if (s != null) s.stop();
		if (mods != null) mods.stop();
		if (lineTween != null) lineTween.cancel();
		super.destroy();
	}
}

/** Un numero que se puede mover con un tween (la fuerza de la capa de luz). */
class HolyValue
{
	public var value:Float = 0;

	public function new() {}
}

/** `zoomFactor` con el `initialZoom` de los props del mod: la escala va de initialZoom al zoom de la camara segun zoomFactor. */
class AnimaniaParallax extends DustinZoomSprite
{
	public var initialZoom:Float = 1;

	override function drawComplex(camera:FlxCamera):Void
	{
		if (initialZoom == 1 || zoomFactor == 1)
		{
			super.drawComplex(camera);
			return;
		}
		_frame.prepareMatrix(_matrix, flixel.graphics.frames.FlxFrame.FlxFrameAngle.ANGLE_0, checkFlipX(), checkFlipY());
		_matrix.translate(-origin.x, -origin.y);
		_matrix.scale(scale.x, scale.y);
		getScreenPosition(_point, camera).subtractPoint(offset);
		_point.add(origin.x, origin.y);
		_matrix.translate(_point.x, _point.y);
		var z:Float = camera.scaleX == 0 ? 1 : camera.scaleX;
		var s:Float = Math.max(0, initialZoom * (1 - zoomFactor) / z + zoomFactor);
		var ox:Float = camera.width * 0.5;
		var oy:Float = camera.height * 0.5;
		_matrix.setTo(_matrix.a * s, _matrix.b * s, _matrix.c * s, _matrix.d * s, (_matrix.tx - ox) * s + ox, (_matrix.ty - oy) * s + oy);
		camera.drawPixels(_frame, framePixels, _matrix, colorTransform, blend, antialiasing, shader);
	}
}

/** Vuelve a dibujar un personaje cambiado: su reflejo en el suelo o el halo de luz que lo rodea. */
class AnimaniaEcho extends FlxBasic
{
	public var strength:Float = 1;
	public var rimColor:FlxColor = FlxColor.WHITE;

	var char:Character;
	var reflection:Bool;
	/** Donde pisa: sobre ahi se refleja. */
	var floor:Float;

	public function new(char:Character, reflection:Bool, floor:Float)
	{
		super();
		this.char = char;
		this.reflection = reflection;
		this.floor = floor;
	}

	override function draw()
	{
		if (char == null || !char.visible || char.alpha <= 0 || strength <= 0.005) return;
		var x:Float = char.x;
		var y:Float = char.y;
		var scaleY:Float = char.scale.y;
		var alpha:Float = char.alpha;
		var color:FlxColor = char.color;
		var shader = char.shader;
		if (reflection)
		{
			var pivot:Float = char.y - char.offset.y + char.origin.y;
			char.scale.y = -0.75 * scaleY;
			char.y += (floor - pivot) * 1.75;
			char.alpha = alpha * 0.3 * strength;
			char.color = 0xFF6A6A84;
		}
		else
		{
			// 20 px hacia arriba y a la izquierda (los 115 grados del mod), detras de su dibujo
			char.x -= 8.5;
			char.y -= 18;
			char.shader = null;
			char.setColorTransform(0, 0, 0, alpha * strength, rimColor.red, rimColor.green, rimColor.blue, 0);
		}
		char.draw();
		if (!reflection) char.setColorTransform(1, 1, 1, alpha, 0, 0, 0, 0);
		char.x = x;
		char.y = y;
		char.scale.y = scaleY;
		char.alpha = alpha;
		char.color = color;
		char.shader = shader;
	}
}

/**
 * La fila del rival de Dad Battle, dibujada en el mundo: coge las receptoras y las notas del juego (que en el HUD no se
 * ven), las coloca donde las tiene el mod (mas grandes, con su vaiven) y las devuelve como estaban.
 */
@:access(flixel.FlxBasic)
class AnimaniaWorldStrums extends FlxBasic
{
	static inline final SCALE:Float = 1.15;
	static inline final SPACING:Float = 128.8;

	public var xOff:Float = -200;
	public var yOff:Float = -150;
	public var baseY:Float = 24;
	public var alphaLine:Float = 0;
	public var shake:Array<Float> = [0.05, 0.05, 0.05, 0.05];

	var splashes:Array<FlxSprite> = [];

	public function new()
	{
		super();
		for (i in 0...4)
		{
			var s = new FlxSprite();
			s.frames = Paths.getSparrowAtlas('animania/notes/amtake-splash');
			s.animation.addByPrefix('a', 'note splash ${Note.colArray[i]} 1', 24, false);
			s.antialiasing = ClientPrefs.data.antialiasing;
			s.visible = false;
			s.animation.finishCallback = function(_) s.visible = false;
			splashes.push(s);
		}
	}

	public function splash(direction:Int)
	{
		var s = splashes[direction % 4];
		s.visible = true;
		s.animation.play('a', true);
		s.updateHitbox();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		for (s in splashes) if (s.visible) s.update(elapsed);
	}

	override function draw()
	{
		var play = PlayState.instance;
		if (alphaLine <= 0.005 || !ClientPrefs.data.opponentStrums || play.opponentStrums.length < 4) return;
		var time:Float = Conductor.songPosition / 1000;
		var hop:Float = Math.abs(Math.sin(Conductor.songPosition / Conductor.crochet * Math.PI)) * 1.3;
		var hudX:Array<Float> = [];
		var hudY:Array<Float> = [];
		var worldX:Array<Float> = [];
		var worldY:Array<Float> = [];
		for (i in 0...4)
		{
			var strum = play.opponentStrums.members[i];
			hudX.push(strum.x);
			hudY.push(strum.y);
			var jitter:Float = shake[i] * 14;
			var x:Float = 48 + i * SPACING + Note.swagWidth * SCALE / 2 + xOff + FlxG.random.float(-jitter, jitter);
			var y:Float = baseY + yOff + Note.swagWidth * SCALE / 2 + 7.5 * Math.cos(time * 3.4 + i * 1.8) - hop + FlxG.random.float(-jitter, jitter);
			worldX.push(x - strum.width / 2);
			worldY.push(y - strum.height / 2);
		}
		for (i in 0...4)
		{
			var strum = play.opponentStrums.members[i];
			drawAt(strum, worldX[i], worldY[i], SCALE, SCALE, alphaLine);
		}
		// las largas debajo de sus cabezas
		for (sustain in [true, false])
			for (note in play.notes.members)
			{
				if (note == null || !note.alive || note.mustPress || note.isSustainNote != sustain) continue;
				var i:Int = note.noteData % 4;
				drawAt(note, worldX[i] + (note.x - hudX[i]), worldY[i] + (note.y - hudY[i]), SCALE, sustain ? 1 : SCALE, alphaLine * note.alpha);
			}
		for (i in 0...4)
		{
			var s = splashes[i];
			if (!s.visible) continue;
			var strum = play.opponentStrums.members[i];
			s.alpha = alphaLine;
			s.setPosition(worldX[i] + strum.width / 2 - s.width / 2, worldY[i] + strum.height / 2 - s.height / 2);
			s.draw();
		}
	}

	function drawAt(spr:FlxSprite, x:Float, y:Float, sx:Float, sy:Float, alpha:Float)
	{
		var old = spr._cameras;
		var oldX:Float = spr.x;
		var oldY:Float = spr.y;
		var oldScaleX:Float = spr.scale.x;
		var oldScaleY:Float = spr.scale.y;
		var oldAlpha:Float = spr.alpha;
		var scrollX:Float = spr.scrollFactor.x;
		var scrollY:Float = spr.scrollFactor.y;
		var visible:Bool = spr.visible;
		spr.cameras = [PlayState.instance.camGame];
		spr.setPosition(x, y);
		spr.scale.set(oldScaleX * sx, oldScaleY * sy);
		spr.alpha = alpha;
		spr.scrollFactor.set(1, 1);
		spr.visible = true;
		spr.draw();
		spr._cameras = old;
		spr.setPosition(oldX, oldY);
		spr.scale.set(oldScaleX, oldScaleY);
		spr.alpha = oldAlpha;
		spr.scrollFactor.set(scrollX, scrollY);
		spr.visible = visible;
	}
}
