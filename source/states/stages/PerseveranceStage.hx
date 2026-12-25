package states.stages;

import objects.Character;
import objects.Note;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.DustinStage.DustinFollowCamera;

/**
 * Perseverance (Friday Night Dustin'), escenario "ruins_exit" (data/stages/ruins_exit.xml + ruins_exit.hx,
 * songs/perseverance/scripts/song_events.hx y song_mechanics.hx, data/scripts/snowing-shader.hx, data/notes/pixel.hx y
 * data/characters/sans_pixel.hx del mod; 17/11/2026). Sans (strumline 0, izquierda) contra BF/Frisk (1, derecha); la GF
 * fantasma (strumline 2, oculta y sin notas) es la GF de Psych y flota al final.
 *
 * Camaras (como el mod, cinco): camGame (fondo del bosque, PILLARS, "PRESS SPACE"), camCharacters (personajes, Gaster
 * Blaster e impactos) y camForeground (BG4) copian la camara del juego (DustinFollowCamera) y cada una lleva sus shaders;
 * safetyCam (negro a media transparencia en los impactos), camHUD y camHUD2 (overlayCam).
 *
 * Shaders (el mod los pone y quita de cada camara por pasos; aqui `applyFilters()` arma las listas en cada fotograma y
 * deja fuera los que no hacen nada en ese momento): blanco y negro, ruido "static", pixelado, bloom_new, niebla y
 * degradado (siguen a la camara), nieve (dos capas), aberracion, agua, "impact frames", glitch, vineta, siluetas negras
 * de los personajes al principio (iconshader).
 *
 * Pasos (120 BPM; 200 desde 64 s, 172 a 73,6 s, 200 a 75 s, 120 a 185,4 s, 200 a 201,4 s):
 *  - Hasta el 128: todo oscuro, personajes en silueta; 128: el escenario aparece.
 *  - 645-656: el color vuelve (fuera el blanco y negro y el ruido).
 *  - 1168-1696 (113,4-153 s): seccion pixel: la camara gira -120 grados y se pixela; solo se ven PILLARS y Sans pixel
 *    (BF invisible), flechas y notas pixel (17x17 a x6, "Change Strum Skin" + tipo de nota "pixel").
 *  - 2128: otra vez gris; 2192-2281 (193,4-203,3 s): el Gaster Blaster. Se esquiva con la tecla de esquivar (ESPACIO)
 *    entre el paso 2192 y el 2281: el esquive dura 0,8 s y en el paso 2281 (203,27 s), si no se esta esquivando, la vida
 *    baja a 0.05. Con botplay esquiva solo en el paso 2278 (203,05 s) salvo que se haya pulsado la tecla a mano.
 *  - 2280: el disparo (impactos, pantalla a negro 0,06 s, bloom) y la GF fantasma aparece flotando.
 *  - 2536-2860: las flechas ondulan.
 * "HScript Call": pixelbump, epicbump, epicimpact (en el mod estaba en dos scripts y se ejecutaba dos veces: aqui una, con
 * lo de los dos) y swagbump. El executeEvent("ScreenCoverer") mal escrito del mod no hacia nada: no se hace.
 */
@:access(states.PlayState)
@:access(flixel.FlxCamera)
class PerseveranceStage extends DustinStage
{
	static inline final PATH:String = 'perseverance/ruins_exit/';
	static inline final PIXEL_SKIN:String = 'dustin/notes/default_pixel';
	static inline final PIXEL_SANS:String = 'perseverance-sans-pixel';
	/** song_mechanics.hx: se puede esquivar desde el paso 2192; en el 2281 se mira si se esquivo (pasos en runStep). */
	static inline final DODGE_TIME:Float = 0.8;
	static inline final DODGE_COOLDOWN:Float = 0.2;
	static inline final NO_FOG:Float = 9999999;

	// camaras
	var camCharacters:DustinFollowCamera;
	var camForeground:DustinFollowCamera;
	var safetyCam:FlxCamera;
	var charCams:Array<FlxCamera>;
	var hiddenCams:Array<FlxCamera>;

	// escenario
	var sprites:Map<String, FlxSprite>;
	var blackOverlay:FlxSprite;
	var blackOverlayHUD:FlxSprite;
	var flickerSprite:FlxSprite;
	var flickerTime:Float;
	var blaster:FlxSprite;
	var space:FlxSprite;

	// shaders
	var water:ErrorHandledRuntimeShader;
	var chromWarp:ErrorHandledRuntimeShader;
	var blackwhite:ErrorHandledRuntimeShader;
	var oldstatic:ErrorHandledRuntimeShader;
	var pixel:ErrorHandledRuntimeShader;
	var impact:ErrorHandledRuntimeShader;
	var glitching:ErrorHandledRuntimeShader;
	var vignette2:ErrorHandledRuntimeShader;
	var bloomNew:ErrorHandledRuntimeShader;
	var gradient:ErrorHandledRuntimeShader;
	var fog:ErrorHandledRuntimeShader;
	var snow:ErrorHandledRuntimeShader;
	var snow2:ErrorHandledRuntimeShader;
	var silhouette:ErrorHandledRuntimeShader;
	// en que camara esta cada shader (lo que el mod hacia con addShader / removeShader)
	var vignetteCam:String;
	var vignette2On:Bool;
	var bloomOnChars:Bool;
	var waterOnHud:Bool;
	var snowOnGame:Bool;
	var snow2Cam:String;
	var pixelOnGame:Bool;
	var pixelOnOthers:Bool;
	var bloomNewOnGame:Bool;
	var snowLayers:Int;
	var snow2Layers:Int;
	var snow2Pixely:Bool;
	var snow2Melts:Bool;
	var snow2Rect:Array<Float>;
	var fogY:Float;

	// tiempo y camara
	var lastStep:Int;
	var stageTime:Float;
	var staticTime:Float;
	var snowTime:Float;
	var shakeTime:Float;
	var cancelCamMove:Bool;
	var angleTween:FlxTween;
	var camShakeTween:FlxTween;

	// esquive del Gaster Blaster
	var canDodge:Bool;
	var dodging:Bool;
	var dodgeTimer:Float;
	var dodgeCooldown:Float;
	/** Se pulso la tecla a mano: el botplay ya no esquiva solo (asi el probador puede fallar a proposito con -press). */
	var manualDodge:Bool;

	// flechas que ondulan (2536-2860)
	var arrowSine:Bool;
	var sineAmount:Float;
	var sineTime:Float;
	var sineBase:Array<Array<Float>>;

	override function create()
	{
		super.create();
		playerLine = 1; // BF
		opponentLine = 0; // Sans
		cameraTarget = 0;
		lastStep = -1;
		replaySteps = true;
		stageTime = staticTime = shakeTime = flickerTime = 0;
		snowTime = FlxG.random.float(100, 1000);
		cancelCamMove = false;
		canDodge = dodging = manualDodge = false;
		dodgeTimer = dodgeCooldown = 0;
		arrowSine = false;
		sineAmount = sineTime = 0;
		sineBase = null;
		hiddenCams = [];
		vals = [
			'water' => 0.0, 'chrom' => 0.3, 'gray' => 1.0, 'static' => 1.2, 'pixel' => 1.0, 'impact' => -1.0, 'glitch' => 0.0,
			'bnBright' => 1.4, 'bnSize' => 10.0, 'snowSpeed' => 7.0, 'snowBright' => 1.0, 'snow2Bright' => 1.0,
			'fogIntensity' => 1.0, 'gfAlpha' => 0.0, 'silRatio' => 1.0
		];
		vignetteCam = 'game';
		vignette2On = true;
		bloomOnChars = false;
		waterOnHud = true;
		snowOnGame = true;
		snow2Cam = 'chars';
		pixelOnGame = pixelOnOthers = bloomNewOnGame = false;
		snowLayers = 14;
		snow2Layers = 13;
		snow2Pixely = false;
		snow2Melts = true;
		snow2Rect = [1000, 1220, 1500, 100];
		fogY = 1520;

		// ruins_exit.xml: el bosque en camGame (BG1 y BG2 con zoomFactor 1.05), PILLARS pixel (oculto hasta el paso 1184)
		sprites = new Map();
		addSprite('BG1', 'background_back', -60, 0, 1, 0.7, 1, null, 1.05);
		addSprite('BG2', 'background_front', -40, 0, 1, 0.9, 1, null, 1.05);
		addSprite('BG3', 'middleground', 0, 0);
		var pillars:FlxSprite = addSprite('PILLARS', 'pillars', 1950, 900, 7);
		pillars.antialiasing = false;
		pillars.visible = false;
	}

	function addSprite(tag:String, image:String, x:Float, y:Float, scale:Float = 1, scrollX:Float = 1, scrollY:Float = 1,
			?anims:Array<Array<Dynamic>>, ?zoomFactor:Float):FlxSprite
	{
		var spr:FlxSprite = stageSprite(PATH + image, x, y, scale, scrollX, scrollY, anims, zoomFactor);
		sprites.set(tag, spr);
		add(spr);
		return spr;
	}

	// ------------------------------------------------------------------ camaras
	override function extraGameCameras():Array<FlxCamera>
	{
		camCharacters = new DustinFollowCamera(camGame);
		camForeground = new DustinFollowCamera(camGame);
		safetyCam = new FlxCamera(); // util_coolshit.hx: negro, para los destellos de los impactos
		safetyCam.bgColor = FlxColor.BLACK;
		safetyCam.alpha = 0;
		charCams = [camCharacters];
		return [camCharacters, camForeground, safetyCam];
	}

	override function buildStageShaders()
	{
		// ruins_exit.hx
		bloomNew = makeShader('dustin-bloom_new', ['size' => 10.0, 'brightness' => 1.4, 'directions' => 16.0, 'threshold' => 0.5]);
		if (bloomNew != null) bloomNew.setInt('quality', 3);
		fog = makeShader('dustin-fog', ['time' => 0.0, 'ZOOM' => 3.0, 'INTENSITY' => 1.0, 'applyY' => 1520.0, 'applyRange' => 900.0]);
		if (fog != null)
		{
			fog.setFloatArray('res', [FlxG.width, FlxG.height]);
			fog.setFloatArray('FOG_COLOR', [166 / 255, 185 / 255, 189 / 255]);
			fog.setFloatArray('BG', [0, 0, 0]);
			fog.setInt('OCTAVES', 4);
			fog.setInt('FEATHER', 100);
		}
		gradient = makeShader('dustin-gradient', ['applyY' => 1520.0, 'applyRange' => 1000.0]);
		if (gradient != null) gradient.setFloatArray('res', [FlxG.width, FlxG.height]);
		vignette2 = makeShader('dustin-coloredVignette', ['strength' => 1.0, 'amount' => 1.0]);
		if (vignette2 != null)
		{
			vignette2.setBool('transperency', true);
			vignette2.setFloatArray('color', [0, 0, 0]);
		}
		chromWarp = makeShader('dustin-chromaticWarp', ['distortion' => 0.3]);
		water = makeShader('dustin-waterDistortion', ['time' => 0.0, 'strength' => 0.0]);
		impact = makeShader('dustin-impact_frames', ['threshold' => -1.0]);
		glitching = makeShader('dustin-glitching2', ['time' => 0.0, 'glitchAmount' => 0.0]);
		// snowing-shader.hx: dos capas de nieve (la de camGame y la de los personajes)
		snow = makeSnow(14, 7, 1.2, 0.6);
		snow2 = makeSnow(13, 1, 1.5, 0.3);
		// song_events.hx
		blackwhite = makeShader('dustin-blackwhite', ['grayness' => 1.0]);
		oldstatic = makeShader('dustin-static', ['time' => 0.0, 'strength' => 1.2]);
		pixel = makeShader('dustin-pixel', ['blockSize' => 5.0]);
		if (pixel != null) pixel.setFloatArray('res', [FlxG.width, FlxG.height]);
		// las siluetas negras del principio (un iconshader por personaje en el mod: todos iguales)
		silhouette = makeShader('dustin-iconshader', ['minBrightness' => 0.01, 'ratio' => 1.0]);
		if (silhouette != null) silhouette.setFloatArray('color', [0.01, 0.01, 0.01]);
	}

	function makeSnow(layers:Int, starting:Int, depth:Float, speed:Float):ErrorHandledRuntimeShader
	{
		var shader:ErrorHandledRuntimeShader = makeShader('dustin-snow', ['time' => 0.0, 'DEPTH' => depth, 'WIDTH' => 0.13, 'SPEED' => speed,
			'BRIGHT' => 1.0, 'cameraZoom' => camGame.zoom]);
		if (shader == null) return null;
		shader.setBool('flipY', true);
		shader.setBool('snowMelts', true);
		shader.setBool('pixely', false);
		shader.setFloatArray('cameraPosition', [camGame.scroll.x, camGame.scroll.y]);
		shader.setFloatArray('res', [FlxG.width, FlxG.height]);
		shader.setFloatArray('snowMeltRect', [1000, 1220, 1500, 100]);
		shader.setInt('LAYERS', layers);
		shader.setInt('STARTING_LAYERS', starting);
		return shader;
	}

	override function createPost()
	{
		play.attackHits = 0; // el blaster (mision 'dodge')
		super.createPost();
		bopStrength = 0; // camZoomingStrength = 0 hasta el primer "Camera Modulo Change"
		setFollowLerp(0.007);

		// ruins_exit.xml (lo que va delante de los personajes) y song_mechanics.hx
		blaster = addSprite('BLASTER', 'gasterblaster', 720 - 900, 920 - 600, 1.2, 1, 1,
			[['idle', 'blaster_idle', 24, true], ['blast', 'blaster_blast', 24, false]]);
		blaster.cameras = charCams;
		blaster.visible = false;
		space = addSprite('PRESS_SPACE', 'space_press', 1400, 920, 1, 0.95, 0.9, [['idle', 'space', 24, true]], 0);
		space.alpha = 0;
		for (i => p in [[430.0, 510.0, 1.0], [425.0, 510.0, 0.9]])
		{
			var spr:FlxSprite = addSprite('BLASTER_IMPACT' + (i + 1), 'blasterimpact' + (i + 1), p[0], p[1], p[2]);
			spr.alpha = 0;
			spr.cameras = charCams;
		}
		var fg:FlxSprite = addSprite('BG4', 'foreground', 15, -104, 0.82, 0.8, 0.8);
		fg.cameras = [camForeground];
		fg.color = 0xFF1B1B1B;

		blackOverlay = new FlxSprite(-2000, -500).makeGraphic(4000, 1500, FlxColor.WHITE);
		blackOverlay.color = 0xFF1B1B1B;
		blackOverlay.scrollFactor.set();
		blackOverlay.cameras = [camGame];
		add(blackOverlay);

		// los personajes en su camara (y con su silueta negra hasta el paso 128)
		for (group in [gfGroup, dadGroup, boyfriendGroup]) if (group != null) group.cameras = charCams;
		for (char in [dad, boyfriend, gf]) if (char != null) char.shader = silhouette;

		// las notas "pixel" (data/notes/pixel.hx): ya nacen en pixel; las largas de Sans pixel no reinician la animacion
		for (note in play.unspawnNotes)
		{
			if (note.noteType != 'pixel') continue;
			pixelNote(note, PIXEL_SKIN);
			if (note.isSustainNote && !note.mustPress) note.noAnimation = true;
		}

		// song_events.hx: parpadeo negro (sin destellos: no), HUD invisible, tapa negra del HUD hasta que empieza
		if (ClientPrefs.data.flashing)
		{
			flickerSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
			flickerSprite.scrollFactor.set();
			flickerSprite.alpha = 0.05;
			flickerSprite.cameras = [camHUD];
			add(flickerSprite);
		}
		for (e in hudAlphaElements())
		{
			FlxTween.cancelTweensOf(e, ['alpha']); // la entrada de las flechas de Psych (startCountdown va antes que esto)
			e.alpha = 0;
		}
		blackOverlayHUD = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		blackOverlayHUD.scrollFactor.set();
		blackOverlayHUD.cameras = [camHUD];
		add(blackOverlayHUD);
		applyFilters();
	}

	override function startSong()
	{
		super.startSong();
		FlxTween.tween(blackOverlayHUD, {alpha: 0}, 7, {onComplete: function(_) blackOverlayHUD.visible = false});
	}

	/** FlxG.camera.followLerp del mod (Psych la recalcula en cada fotograma con cameraSpeed). */
	inline function setFollowLerp(value:Float)
		play.cameraSpeed = value / 0.04;

	// ------------------------------------------------------------------ shaders
	function pushUniforms()
	{
		var zoom:Float = camGame.zoom;
		var sx:Float = camGame.scroll.x;
		var sy:Float = camGame.scroll.y;
		if (water != null)
		{
			water.setFloat('strength', val('water'));
			if (!cancelCamMove) water.setFloat('time', stageTime);
		}
		if (chromWarp != null) chromWarp.setFloat('distortion', val('chrom'));
		if (blackwhite != null) blackwhite.setFloat('grayness', val('gray'));
		if (oldstatic != null)
		{
			oldstatic.setFloat('strength', val('static'));
			oldstatic.setFloat('time', staticTime);
		}
		if (pixel != null) pixel.setFloat('blockSize', val('pixel'));
		if (impact != null) impact.setFloat('threshold', val('impact'));
		if (glitching != null)
		{
			glitching.setFloat('glitchAmount', val('glitch'));
			if (!cancelCamMove) glitching.setFloat('time', stageTime);
		}
		if (bloomNew != null)
		{
			bloomNew.setFloat('brightness', val('bnBright'));
			bloomNew.setFloat('size', val('bnSize'));
		}
		for (shader in [fog, gradient])
		{
			if (shader == null) continue;
			shader.setFloat('cameraZoom', zoom);
			shader.setFloatArray('cameraPosition', [sx, sy]);
			shader.setFloat('applyY', fogY);
		}
		if (fog != null)
		{
			if (!cancelCamMove) fog.setFloat('time', stageTime);
			fog.setFloat('INTENSITY', val('fogIntensity'));
		}
		for (i => shader in [snow, snow2])
		{
			if (shader == null) continue;
			shader.setFloat('time', snowTime * 3);
			shader.setFloat('cameraZoom', zoom);
			shader.setFloatArray('cameraPosition', [sx, sy]);
			shader.setFloat('BRIGHT', val(i == 0 ? 'snowBright' : 'snow2Bright'));
			shader.setInt('LAYERS', i == 0 ? snowLayers : snow2Layers);
		}
		if (snow2 != null)
		{
			snow2.setBool('pixely', snow2Pixely);
			snow2.setBool('snowMelts', snow2Melts);
			snow2.setFloatArray('snowMeltRect', snow2Rect);
		}
		if (silhouette != null) silhouette.setFloat('ratio', val('silRatio'));
	}

	inline function on(key:String, idle:Float):Bool
		return Math.abs(val(key) - idle) > 0.0005;

	/** Los filtros de cada camara segun en que paso va la cancion (sin los shaders que ahora no cambian nada). */
	function applyFilters()
	{
		if (camCharacters == null) return;
		var bloomOn:Bool = bloom != null && fxValues.get('bloom') > 1.0005;
		var satOn:Bool = saturation != null && Math.abs(fxValues.get('saturation') - 1) > 0.0005;
		var waterOn:Bool = on('water', 0);
		var grayOn:Bool = on('gray', 0);
		var staticOn:Bool = on('static', 0);
		var pixelActive:Bool = val('pixel') > 1.0005;
		var bnOn:Bool = val('bnBright') > 0 && val('bnSize') > 0;
		var snowOn:Bool = snowLayers > 7;
		var snow2On:Bool = snow2Layers > 1;
		var fogOn:Bool = fogY < NO_FOG;

		var game:Array<ErrorHandledRuntimeShader> = [];
		if (bloomOn) game.push(bloom);
		if (satOn) game.push(saturation);
		if (vignetteCam == 'game') game.push(vignette);
		if (waterOn) game.push(water);
		if (on('chrom', 0)) game.push(chromWarp);
		if (snowOnGame && snowOn) game.push(snow);
		if (grayOn) game.push(blackwhite);
		if (staticOn) game.push(oldstatic);
		if (pixelOnGame && pixelActive) game.push(pixel);
		if (bloomNewOnGame && bnOn) game.push(bloomNew);
		setFiltersIfChanged(camGame, game);

		var chars:Array<ErrorHandledRuntimeShader> = [];
		if (on('impact', -1)) chars.push(impact);
		if (on('glitch', 0)) chars.push(glitching);
		if (vignette2On) chars.push(vignette2);
		if (bnOn) chars.push(bloomNew);
		if (fogOn) chars.push(gradient);
		if (satOn) chars.push(saturation);
		if (fogOn) chars.push(fog);
		if (snow2Cam == 'chars' && snow2On) chars.push(snow2);
		if (grayOn) chars.push(blackwhite);
		if (staticOn) chars.push(oldstatic);
		if (bloomOnChars && bloomOn) chars.push(bloom);
		if (pixelOnOthers && pixelActive) chars.push(pixel);
		setFiltersIfChanged(camCharacters, chars);

		var fore:Array<ErrorHandledRuntimeShader> = [];
		if (satOn) fore.push(saturation);
		if (bloomOn) fore.push(bloom);
		if (grayOn) fore.push(blackwhite);
		if (staticOn) fore.push(oldstatic);
		if (vignetteCam == 'foreground') fore.push(vignette);
		if (pixelOnOthers && pixelActive) fore.push(pixel);
		if (snow2Cam == 'foreground' && snow2On) fore.push(snow2);
		setFiltersIfChanged(camForeground, fore);

		var hudList:Array<ErrorHandledRuntimeShader> = [];
		if (bloomOn) hudList.push(bloom);
		if (satOn) hudList.push(saturation);
		if (waterOnHud && waterOn) hudList.push(water);
		if (grayOn) hudList.push(blackwhite);
		if (staticOn) hudList.push(oldstatic);
		if (bloomNewOnGame && bnOn) hudList.push(bloomNew);
		if (snow2Cam == 'hud' && snow2On) hudList.push(snow2);
		setFiltersIfChanged(camHUD, hudList);

		setFiltersIfChanged(overlayCam, vignetteCam == 'hud2' ? [vignette] : []);
	}

	override function refreshFilters()
		applyFilters();

	// ------------------------------------------------------------------ pasos
	/** Psych solo avisa del ultimo paso si en un fotograma pasan varios: se recorren de uno en uno. */
	override function stepHit()
	{
		while (lastStep < curStep)
		{
			lastStep++;
			runStep(lastStep);
		}
	}

	function hudFade(alpha:Float, steps:Float, ease:Float->Float)
	{
		for (e in hudAlphaElements())
		{
			FlxTween.cancelTweensOf(e, ['alpha']);
			FlxTween.tween(e, {alpha: alpha}, stepTime(steps), {ease: ease});
		}
	}

	/** strumLines.members[0].notes: las notas de Sans (tambien las que aun no han salido). */
	function setOpponentNotesVisible(visible:Bool)
	{
		for (list in [play.unspawnNotes, play.notes.members])
			for (note in list)
				if (note != null && !note.mustPress) note.visible = visible;
	}

	function setCamerasVisible(game:Bool, others:Bool)
	{
		camGame.visible = game;
		camCharacters.visible = camForeground.visible = camHUD.visible = others;
	}

	function setStageVisible(pixelOnly:Bool)
	{
		for (tag => spr in sprites) spr.visible = (tag == 'PILLARS') == pixelOnly;
	}

	function setHealthBarVisible(visible:Bool)
	{
		for (spr in [hud.healthBG, hud.iconP1, hud.iconP2, hud.timeBG]) spr.visible = visible;
		// los rellenos siguen a sus marcos (DustinHUD); el texto del tiempo no se ocultaba en el mod
		for (txt in [hud.scoreTxt, hud.missesTxt, hud.accuracyTxt]) txt.y += visible ? 10 : -10;
	}

	function runStep(step:Int)
	{
		switch (step)
		{
			case 0:
				staticTime = 0;
			case 96:
				FlxTween.num(0, 1, stepTime(32), {ease: FlxEase.quadInOut}, function(v:Float) blackOverlay.color = FlxColor.interpolate(0xFF1B1B1B, 0xFF5F5F5F, v));
			case 128:
				FlxTween.tween(blackOverlay, {alpha: 0}, 3.6, {onComplete: function(_) blackOverlay.visible = false});
				tweenVal('silRatio', 1, 0, 12, FlxEase.quadInOut, clearSilhouette);
				tweenVal('snowSpeed', 7, 1.3, 8, FlxEase.quadOut);
				var fg:FlxSprite = sprites.get('BG4');
				FlxTween.num(0, 1, stepTime(8), {ease: FlxEase.quadOut}, function(v:Float) fg.color = FlxColor.interpolate(0xFF1B1B1B, FlxColor.WHITE, v));
				setFollowLerp(0.02);
			case 240:
				hudFade(1, 16, FlxEase.quadOut);
			case 254:
				setOpponentNotesVisible(false);
			case 255:
				setOpponentNotesVisible(true);
			case 512:
				hudFade(0, 32, FlxEase.quadOut);
			case 544:
				// FlxG.camera.shake(0.000001, 999999) que va creciendo hasta 0.0009
				camGame.shake(0.000001, 999999);
				camShakeTween = FlxTween.num(0.000001, 0.0009, stepTime(100), null, function(v:Float) camGame._fxShakeIntensity = v);
			case 564:
				tweenVal('water', 0, 0.1, 50, FlxEase.sineIn);
			case 645:
				// vuelve el color
				tweenVal('water', 0.1, 0, 4, FlxEase.cubeOut);
				tweenVal('static', 1.3, 0, 4, FlxEase.quadOut);
				tweenVal('gray', 1.3, 0, 4, FlxEase.quadOut);
				tweenVal('bnBright', 1.4, 1, 2, FlxEase.quadOut);
				tweenVal('bnSize', 10, 25, 8, FlxEase.quadOut);
				tweenVal('chrom', 5, 0.7, 4, FlxEase.circOut);
				if (flickerSprite != null) flickerSprite.alpha = 0;
				if (camShakeTween != null) camShakeTween.cancel();
				camGame.stopFX();
				if (ClientPrefs.data.flashing) camGame.flash(0x7619A2F2, stepTime(4), null, true);
			case 656:
				hudFade(1, 4, FlxEase.quadIn);
				if (vignette != null) vignette.setBool('transperency', true);
				vignetteCam = 'foreground';
				vignette2On = false;
				bloomOnChars = true;
				tweenVal('bnBright', 1, 0, 8, FlxEase.quadOut);
				tweenVal('chrom', 0.7, 0, 4, FlxEase.quadOut);
				setFollowLerp(0.035);
			case 752 | 760 | 768 | 880 | 888 | 896:
				tweenVal('water', 0.3, 0, 6, FlxEase.cubeIn);
				tweenVal('chrom', 0.4, 0, 6, FlxEase.cubeIn);
				tweenVal('bnBright', 1.3, 0, 8, FlxEase.quadOut);
				tweenVal('bnSize', 35, 10, 8, FlxEase.quadOut);
			case 976 | 1104:
				tweenVal('water', 0.4, 0, 16, FlxEase.cubeOut);
				tweenVal('chrom', 0.5, 0, 12, FlxEase.cubeIn);
			case 1000:
				camMoveOffset = camAngleOffset = 0;
			case 1040 | 1167:
				camMoveOffset = 15;
				camAngleOffset = 0.3;
			case 1136:
				camMoveOffset = camAngleOffset = 0;
				tweenVal('water', 0, 0.3, 4, FlxEase.cubeOut);
				tweenVal('chrom', 0, 0.3, 4, FlxEase.cubeIn);
				waterOnHud = false;
				// los personajes se oscurecen un poco antes de la seccion pixel
				if (silhouette != null)
				{
					silhouette.setFloatArray('color', [0.2, 0.2, 0.2]);
					for (char in [dad, boyfriend, gf]) if (char != null) char.shader = silhouette;
				}
				tweenVal('silRatio', 0, 0.1, 20, FlxEase.quintIn);
			case 1168:
				setOpponentNotesVisible(false);
				pixelOnGame = pixelOnOthers = true;
				tweenVal('pixel', 1, 16, 8, FlxEase.circOut);
				camAngleChars = false;
				if (angleTween != null) angleTween.cancel();
				angleTween = FlxTween.tween(camGame, {angle: -120}, stepTime(15), {ease: FlxEase.circIn});
			case 1180:
				setCamerasVisible(false, false);
			case 1182:
				setCamerasVisible(true, true);
			case 1184:
				pixelSectionStart();
			case 1432 | 1568:
				snow2Layers = 0;
			case 1440 | 1572:
				snow2Layers = 7;
			case 1664:
				tweenVal('water', 0, 0.5, 4, FlxEase.cubeOut);
				tweenVal('chrom', 0, 0.3, 4, FlxEase.cubeIn);
			case 1688:
				pixelOnGame = pixelOnOthers = true;
				tweenVal('pixel', 1, 16, 7.7, FlxEase.circOut);
				camAngleChars = false;
				if (angleTween != null) angleTween.cancel();
				angleTween = FlxTween.num(0, -60, stepTime(7.7), {ease: FlxEase.circIn}, function(v:Float) camGame.angle = v);
			case 1696:
				pixelSectionEnd();
			case 1840:
				tweenVal('bnBright', 0.6, 0.4, 12, FlxEase.quadOut);
				tweenVal('bnSize', 15, 30, 12, FlxEase.quadOut);
				tweenVal('chrom', 0.4, 0.05, 8, FlxEase.cubeIn);
				pixelOnGame = false;
				setVal('water', 0);
				snow2Layers = 30;
				snowLayers = 31;
				tweenVal('snowSpeed', 3, 2.7, 32, FlxEase.quadOut);
				tweenVal('snow2Bright', 1, 2.8, 34, FlxEase.quadOut);
				tweenVal('snowBright', 1, 2.4, 34, FlxEase.quadOut);
				tweenVal('fogIntensity', 1, 1.8, 8, FlxEase.quadOut);
				snow2Melts = false;
				vignetteCam = 'hud2';
				snow2Cam = 'hud';
			case 1936 | 1952 | 1968 | 2064 | 2080 | 2096:
				tweenVal('water', 0.35, 0, 6, FlxEase.cubeIn);
				tweenVal('chrom', 0.3, 0.05, 6, FlxEase.cubeIn);
				tweenVal('bnBright', 1.3, 0.4, 8, FlxEase.quadOut);
				tweenVal('bnSize', 32, 15, 8, FlxEase.quadOut);
			case 2128:
				// otra vez gris y con ruido: llega el Gaster Blaster
				vignetteCam = 'foreground';
				snow2Cam = 'chars';
				snow2Melts = true;
				setVal('bnSize', 10);
				setVal('bnBright', 1.4);
				setVal('snowSpeed', 0.7);
				setVal('snow2Bright', 1);
				setVal('snowBright', 1);
				setVal('gray', 1);
				setVal('static', 4);
				if (flickerSprite != null) flickerSprite.alpha = 0.1;
				camGame.zoom = 0.6;
			case 2192:
				canDodge = true;
			case 2236:
				tweenVal('gray', 1, 0.3, 4, FlxEase.quadOut);
			case 2252:
				// Cat Ears: el cartel de ESPACIO sale, y suena, medio segundo antes (cuatro pasos: aqui va a 120 BPM)
				if (play.warnAhead() > 0)
				{
					play.earsCue();
					FlxTween.tween(space, {alpha: 1}, 0.25, {ease: FlxEase.quadOut});
				}
			case 2256:
				hudFade(0, 4, FlxEase.quadOut);
				if (play.warnAhead() <= 0) FlxTween.tween(space, {alpha: 1}, stepTime(8), {ease: FlxEase.quadOut});
				blaster.visible = true;
				FlxTween.tween(blaster, {y: 920}, stepTime(10), {ease: FlxEase.sineInOut});
				FlxTween.tween(blaster, {x: 1080}, stepTime(13), {ease: FlxEase.cubeOut});
			case 2278:
				if (!manualDodge && !dodging && (play.autoMechanics || play.autoDodge()))
				{
					startDodge(); // carta o bloque cafe
					if (!play.cpuControlled && play.cardDodgedLast) play.attackHits++; // la carta esquiva sola, pero la mision lo cuenta
				}
			case 2279:
				if (flickerSprite != null) flickerSprite.alpha = 0;
			case 2280:
				blasterShot();
				tweenVal('gfAlpha', 0, 0.7, 8, FlxEase.quadOut);
			case 2281:
				// "makes it where you can actually press space on beat now"
				if (!dodging) play.attackHits++;
				if (!dodging && !play.cardSavesLife()) play.health = 0.05;
				canDodge = false;
			case 2284:
				hudFade(1, 4, FlxEase.quadOut);
			case 2288:
				setVal('snow2Bright', 3.5);
				setVal('snowBright', 2.8);
				setVal('snowSpeed', 4);
				tweenVal('fogIntensity', 1.8, 1.85, 4, FlxEase.quadOut);
				tweenVal('chrom', 0, 0.13, 9, FlxEase.cubeIn);
				tweenVal('water', 0, 0.1, 6, FlxEase.cubeIn);
				tweenVal('bnBright', 1.4, 0.6, 4, FlxEase.quadOut);
				tweenVal('bnSize', 10, 50, 4, FlxEase.quadOut);
				tweenVal('static', 3, 1.9, 1, FlxEase.quadOut);
				tweenVal('gray', 0.3, 0.5, 1, FlxEase.quadOut);
			case 2528:
				if (ClientPrefs.data.flashing) camGame.flash(0xEFFA0000, stepTime(4), null, true);
				setFollowLerp(2);
				camGame.zoom = 0.8;
				tweenVal('glitch', 1, 0, 7, FlxEase.cubeIn);
				tweenVal('bnBright', 1.8, 0.6, 6, FlxEase.quadOut);
				tweenVal('bnSize', 10, 50, 6, FlxEase.quadOut);
				tweenVal('chrom', 1, 0.13, 8, FlxEase.cubeIn);
			case 2536:
				hudZoomMult = 0.9;
				startArrowSine();
				setFollowLerp(0.04);
				setVal('snowSpeed', 7);
				setVal('snow2Bright', 4);
				setVal('snowBright', 2.9);
				tweenVal('static', 1.9, 3, 1, FlxEase.quadOut);
				tweenVal('gray', 0.5, 0.8, 1, FlxEase.quadOut);
				tweenVal('bnBright', 1.8, 0.6, 26, FlxEase.quadOut);
				tweenVal('bnSize', 10, 50, 26, FlxEase.quadOut);
			case 2808:
				camGame.visible = camCharacters.visible = camForeground.visible = false;
				waterOnHud = false;
			case 2836:
				hudFade(0, 16, FlxEase.quadOut);
			case 2860:
				arrowSine = false;
		}
	}

	/** Quita la silueta de todos los personajes (tambien los de "Change Character" que esperan en su grupo). */
	function clearSilhouette()
	{
		for (group in [gfGroup, dadGroup, boyfriendGroup])
			if (group != null)
				for (spr in group.members)
					if (spr != null && spr.shader == silhouette) spr.shader = null;
	}

	/** Paso 1184: dentro de la seccion pixel (Sans pixel y las flechas pixel llegan por sus eventos a la vez). */
	function pixelSectionStart()
	{
		setVal('water', 0);
		setVal('chrom', 0);
		setVal('silRatio', 0);
		clearSilhouette();
		setOpponentNotesVisible(true);
		tweenVal('pixel', 32, 1, 24, FlxEase.circOut, function() pixelOnOthers = false);
		if (angleTween != null) angleTween.cancel();
		camGame.angle = 0;
		vignetteCam = 'hud2';
		snowOnGame = false;
		bloomNewOnGame = true;
		fogY = NO_FOG;
		snow2Pixely = true;
		snow2Layers = 7;
		snow2Rect = [1000, 1430, 1700, 70];
		setVal('snowSpeed', 1.3);
		setStageVisible(true);
		setHealthBarVisible(false);
		boyfriend.alpha = 0;
	}

	/** Paso 1696: fuera de la seccion pixel. */
	function pixelSectionEnd()
	{
		setVal('snowSpeed', 3);
		tweenVal('pixel', 16, 1, 8, FlxEase.circOut, function() pixelOnGame = pixelOnOthers = false);
		camAngleChars = false;
		if (angleTween != null) angleTween.cancel();
		angleTween = FlxTween.num(-10, 0, stepTime(8), {ease: FlxEase.circOut, onComplete: function(_) camAngleChars = true}, function(v:Float) camGame.angle = v);
		setStageVisible(false); // como el mod, tambien el Gaster Blaster (fuera de pantalla hasta el paso 2256)
		vignetteCam = 'foreground';
		snowOnGame = true;
		bloomNewOnGame = false;
		fogY = 1520;
		snow2Pixely = false;
		snow2Layers = 13;
		snow2Rect = [1000, 1220, 1500, 100];
		boyfriend.alpha = 1;
		setVal('water', 0);
		setHealthBarVisible(true);
		waterOnHud = true;
	}

	// ------------------------------------------------------------------ Gaster Blaster (song_mechanics.hx)
	function startDodge()
	{
		dodging = true;
		dodgeTimer = DODGE_TIME;
		if (boyfriend.hasAnimation('dodge'))
		{
			boyfriend.playAnim('dodge', true);
			boyfriend.specialAnim = true;
		}
	}

	function updateDodge(elapsed:Float)
	{
		if (play.paused || !play.startedCountdown) return;
		var pressed:Bool = Controls.instance.justPressed('dodge');
		if (pressed && canDodge) manualDodge = true;
		if (!dodging && dodgeCooldown <= 0 && canDodge && pressed) startDodge();
		if (dodging && dodgeTimer <= 0)
		{
			dodging = false;
			dodgeCooldown = DODGE_COOLDOWN;
			if (boyfriend.getAnimationName() == 'dodge')
			{
				boyfriend.specialAnim = false;
				boyfriend.dance();
			}
		}
		dodgeTimer -= elapsed;
		dodgeCooldown -= elapsed;
	}

	/** Paso 2280: el disparo (pantalla en negro 0,06 s, impactos y bloom) y la nieve pasa delante. */
	function blasterShot()
	{
		space.visible = false;
		blaster.animation.play('blast', true);
		blaster.offset.set(900 * 1.2, 0); // offset x="900" de la animacion (Codename lo aplica antes de la escala)
		hideAllCameras();
		new FlxTimer().start(0.06, function(_)
		{
			shakeTime = 0.57;
			cancelCamMove = true;
			lerpCamZoom = false;
			restoreCameras();
			if (vignetteCam == 'foreground') vignetteCam = '';
			camForeground.visible = false;
			sprites.get('BLASTER_IMPACT1').alpha = 1;
			new FlxTimer().start(0.08, function(_)
			{
				sprites.get('BLASTER_IMPACT1').alpha = 0;
				sprites.get('BLASTER_IMPACT2').alpha = 1;
				new FlxTimer().start(0.09, function(_)
				{
					cancelCamMove = false;
					lerpCamZoom = true;
					camForeground.visible = true;
					sprites.get('BLASTER_IMPACT2').alpha = 0;
					codenameEvent('Bloom Effect', [false, 2, 4, 'linear', 'In'], 0);
					codenameEvent('Bloom Effect', [true, 1, 2, 'quad', 'Out'], 0);
					var time:Float = stepTime(6) - 0.24;
					tweenVal('bnBright', 7, 1.4, 0, FlxEase.quadOut, null, time);
					tweenVal('bnSize', 60, 10, 0, FlxEase.quadOut, null, time);
					snow2Layers = 36;
					snowLayers = 37;
					snow2Cam = 'foreground';
					snow2Melts = false;
					vignetteCam = 'hud2';
				});
			});
		});
	}

	function hideAllCameras()
	{
		hiddenCams = [];
		for (cam in FlxG.cameras.list)
			if (cam.visible)
			{
				cam.visible = false;
				hiddenCams.push(cam);
			}
	}

	function restoreCameras()
	{
		for (cam in hiddenCams) cam.visible = true;
		hiddenCams = [];
	}

	// ------------------------------------------------------------------ "HScript Call"
	override function scriptCall(func:String, args:String)
	{
		switch (func)
		{
			case 'pixelbump':
				if (!ClientPrefs.data.shaders) return;
				tweenVal('pixel', 4, 1, 8, FlxEase.quadOut);
				tweenVal('water', 0.4, 0, 6, FlxEase.cubeIn);
				tweenVal('bnBright', 1.6, 0, 8, FlxEase.quadOut);
				tweenVal('bnSize', 20, 10, 8, FlxEase.quadOut);
				tweenVal('chrom', 0.05, 0, 8, FlxEase.quadOut);
			case 'epicbump':
				if (!ClientPrefs.data.shaders) return;
				tweenVal('water', 0.5, 0.2, 12, FlxEase.cubeIn);
				tweenVal('chrom', 0.6, 0.4, 8, FlxEase.cubeIn);
				tweenVal('bnBright', 1.3, 0.6, 12, FlxEase.quadOut);
				tweenVal('bnSize', 20, 15, 12, FlxEase.quadOut);
			case 'epicimpact':
				epicImpact();
			case 'swagbump':
				tweenVal('water', 0.3, 0.1, 4, FlxEase.cubeOut);
		}
	}

	/**
	 * epicimpact (ruins_exit.hx y song_events.hx a la vez): todo en negro 0,06 s, luego 0,08 s sin el fondo, con el
	 * "impact frames" y el glitch en los personajes y la pantalla medio oscura; despues bloom y un fundido desde negro.
	 */
	function epicImpact()
	{
		if (!ClientPrefs.data.shaders) return;
		hideAllCameras();
		new FlxTimer().start(0.06, function(_)
		{
			safetyCam.alpha = ClientPrefs.data.flashing ? 0.5 : 0.25;
			shakeTime = 0.26;
			cancelCamMove = true;
			lerpCamZoom = false;
			setVal('gfAlpha', 0);
			restoreCameras();
			camGame.visible = false;
			setVal('chrom', 0);
			setVal('impact', 0.1);
			setVal('glitch', 3);
			new FlxTimer().start(0.08, function(_)
			{
				cancelCamMove = false;
				lerpCamZoom = true;
				setVal('gfAlpha', 0.7);
				camGame.visible = true;
				setVal('impact', -1);
				setVal('chrom', 0.13);
				codenameEvent('Bloom Effect', [false, 1.3, 4, 'linear', 'In'], 0);
				codenameEvent('Bloom Effect', [true, 1, 2, 'quad', 'Out'], 0);
				safetyCam.alpha = 0;
				camGame.fade(FlxColor.BLACK, stepTime(4), true, null, true);
				tweenVal('glitch', 1, 0, 6, FlxEase.cubeIn);
				tweenVal('bnBright', 1.8, 0.6, 6, FlxEase.quadOut);
				tweenVal('bnSize', 10, 50, 6, FlxEase.quadOut);
			});
		});
	}

	// ------------------------------------------------------------------ flechas que ondulan (2536-2860)
	function startArrowSine()
	{
		if (backend.Cards.on('purple')) return; // la carta morada las deja quietas
		arrowSine = true;
		sineTime = 0;
		sineBase = [];
		for (group in [play.opponentStrums, play.playerStrums])
			for (strum in group.members) sineBase.push([strum.x, strum.y]);
	}

	function updateArrowSine(elapsed:Float)
	{
		sineTime += elapsed;
		// lerp(.6) por fotograma del mod hacia la onda (o de vuelta a su sitio)
		sineAmount = FlxMath.lerp(sineAmount, arrowSine ? 1 : 0, Math.min(1, 0.6 * 60 * elapsed));
		if (sineBase == null) return;
		var i:Int = 0;
		for (group in [play.opponentStrums, play.playerStrums])
			for (k => strum in group.members)
			{
				var base:Array<Float> = sineBase[i++];
				if (base == null) continue;
				var phase:Float = sineTime * 3 + Conductor.stepCrochet / 1000 * (k * 2) * 4;
				strum.x = base[0] + sineAmount * (10 * Math.cos(phase) + 20);
				strum.y = base[1] + sineAmount * (8 * Math.sin(phase));
			}
		if (!arrowSine && sineAmount < 0.001)
		{
			i = 0;
			for (group in [play.opponentStrums, play.playerStrums])
				for (strum in group.members)
				{
					var base:Array<Float> = sineBase[i++];
					strum.setPosition(base[0], base[1]);
				}
			sineBase = null;
		}
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		stageTime += elapsed;
		staticTime += elapsed;
		snowTime += elapsed * val('snowSpeed');
		updateDodge(elapsed);
		updateArrowSine(elapsed);

		// temblor de los impactos (shaketime): +-1 px por fotograma en el juego, el HUD y el rotulo
		if (shakeTime > 0)
		{
			shakeTime -= elapsed;
			var dx:Float = FlxG.random.float(-1, 1);
			var dy:Float = FlxG.random.float(-1, 1);
			camGame.scroll.add(dx, dy);
			if (shakeTime > 0)
			{
				camHUD.scroll.set(dx, dy);
				overlayCam.scroll.set(dx, dy);
			}
			else
			{
				camHUD.scroll.set();
				overlayCam.scroll.set();
			}
		}

		// parpadeo negro del HUD (FlxFlicker cada 0,05 s)
		if (flickerSprite != null)
		{
			flickerTime += elapsed;
			if (flickerTime >= 0.05)
			{
				flickerTime %= 0.05;
				flickerSprite.visible = !flickerSprite.visible;
			}
		}
	}

	override function updateCamera()
	{
		if (cancelCamMove) return; // onCameraMove cancelado durante los impactos
		super.updateCamera();
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		// la GF fantasma flota (ruins_exit.hx: 1397 + sin * 24, 850 + sin(2t) / 2 * 12)
		if (gf != null)
		{
			gf.x = play.GF_X + gf.positionArray[0] + Math.sin(stageTime) * 24;
			gf.y = play.GF_Y + gf.positionArray[1] + (Math.sin(stageTime * 2) / 2) * 12;
			gf.alpha = (0.7 + Math.sin(stageTime) * 0.04) * val('gfAlpha');
		}
		for (char in [dad, boyfriend, gf]) if (char != null && char.cameras != charCams) char.cameras = charCams;
		pushUniforms();
		applyFilters();
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		// sans_pixel.hx: en las notas largas no se reinicia la animacion (las notas "pixel" largas no la tocan)
		if (note.isSustainNote && note.noteType == 'pixel' && dad.curCharacter == PIXEL_SANS) dad.holdTimer = 0;
	}

	override function closeSubState()
	{
		super.closeSubState();
		applyFilters();
	}
}
