package states.stages;

import flixel.addons.display.FlxBackdrop;
import flixel.util.FlxAxes;
import objects.Character;
import objects.Note;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.DustinStage.DustinFollowCamera;

/**
 * Kinemorto (Friday Night Dustin'), escenario "snowdin_river" (data/stages/snowdin_river.xml + snowdin_river.hx,
 * songs/kinemorto/scripts/song_events.hx, song_mechanics.hx y song_modchart.hx, data/notes/STOLEN.hx y
 * data/scripts/snowing-shader.hx del mod; 17/12/2026). Papyrus (strumline 0) contra BF/Frisk (1); a 89 s Papyrus
 * explota (papyrusBLOWINGup) y entra Sans ("Change Character" de la strumline 0) con el escenario de Sans.
 *
 * Camaras: camGame (fondo), camCharacters (personajes, corazon, explosion; copia la camara del juego, como el mod) y las
 * del HUD. Shaders por camara (`applyFilters`, solo los que cambian algo en ese momento): camGame agua, aberracion,
 * bloom/contraste/saturacion de los eventos, nieve, blanco y negro, ruido, warp y desenfoque radial; camCharacters
 * niebla, "impact frames", glitch, bloom_new, bloom, saturacion, nieve, blanco y negro, ruido, warp (y la aberracion
 * desde el primer epicimpact); camHUD bloom/contraste/saturacion, agua (hasta el paso 416), blanco y negro y ruido;
 * camHUD2 la vineta con transparencia.
 *
 * Mecanicas (siempre, como el mod con "mechanics" activado):
 *  - 15 notas STOLEN (10-13 s): llegan deslizandose desde la izquierda y siempre cuentan como "bad".
 *  - Huesos que tapan las flechas (moveBones): los de Papyrus a 17 s y a 58 s, los de Sans desde 107 s.
 *  - Pasos 544-800: las flechas del jugador saltan con el pulso (modchart de Papyrus), ondulan y se ponen azules (alma
 *    azul); el corazon sigue a BF. Desde el 832 las notas largas de BF llegan tarde desde abajo y aceleran ("mecanica de
 *    Sans"); desde el 1000 tambien las normales, otra vez con el alma azul (hasta el 1572-1592).
 *  - Con la carta morada las flechas no se mueven (ni saltos ni onda).
 * En el mod el segundo `function update` de song_events.hx sustituia al primero: el temblor de los impactos y el
 * temblor de la explosion de Papyrus no se veian; aqui tampoco.
 */
@:access(states.PlayState)
@:access(flixel.FlxCamera)
class KinemortoStage extends DustinStage
{
	static inline final PATH:String = 'kinemorto/snowdin_river/';
	/**
	 * STOLEN.hx: hitWindow * 0.5 * 2.4 * 1.75, leido en cada fotograma (onNoteUpdate): para entonces ui_ratings.hx ya ha
	 * hecho `hitWindow *= .7` (250 -> 175), igual que con NOTE_undyne; empiezan a moverse 2,6 veces antes.
	 */
	static inline final STOLEN_END:Float = 175 * 0.5 * 2.4 * 1.75;
	static inline final STOLEN_START:Float = STOLEN_END * 2.6;
	/** song_modchart.hx: slowTime = hitWindow * 0.5 * 2.4 (x1.2 para las que tienen nota larga). */
	static inline final SANS_SLOW:Float = 300;
	static inline final SANS_SLOW_SUSTAIN:Float = 360;

	// camaras
	var camCharacters:DustinFollowCamera;
	var charCams:Array<FlxCamera>;
	var hiddenCams:Array<FlxCamera>;

	// escenario
	var sprites:Map<String, FlxSprite>;
	var head:FlxSprite;
	var headBops:Bool;
	var fogBackdrop:FlxBackdrop;
	var burst:FlxSprite;
	var flickerSprite:FlxSprite;
	var flickerTime:Float;
	var bones:FlxSprite;
	var bonesTween:FlxTween;
	var heart:FlxSprite;
	var papyrus:Character;

	// shaders
	var bloomNew:ErrorHandledRuntimeShader;
	var fog:ErrorHandledRuntimeShader;
	var chromWarp:ErrorHandledRuntimeShader;
	var water:ErrorHandledRuntimeShader;
	var impact:ErrorHandledRuntimeShader;
	var glitching:ErrorHandledRuntimeShader;
	var snow:ErrorHandledRuntimeShader;
	var snow2:ErrorHandledRuntimeShader;
	var blackwhite:ErrorHandledRuntimeShader;
	var oldstatic:ErrorHandledRuntimeShader;
	var warp:ErrorHandledRuntimeShader;
	var radial:ErrorHandledRuntimeShader;
	var waterOnHud:Bool;
	var chromOnChars:Bool;
	var radialOnChars:Bool;

	// tiempo y camara
	var lastStep:Int;
	var stageTime:Float;
	var snowTime:Float;
	/** endin del mod: la camara no sigue a nadie (impactos y el final con niebla). */
	var cancelCamMove:Bool;

	// modchart (song_modchart.hx)
	var strumBase:Array<Array<Float>>;
	var strumBaseScale:Float;
	var bouncing:Array<Bool>;
	var doPapModChart:Bool;
	var doSineChart:Bool;
	var doSansNormal:Bool;
	var doSansSustains:Bool;
	var sineAmount:Float;
	var sineTween:FlxTween;
	var modTime:Float;
	/** Tinte azul del alma (0-0,7); -1 = ya no se toca (la niebla del final pone a todos en negro). */
	var pluey:Float;
	var plueyTween:FlxTween;
	var ogBFColor:FlxColor;

	override function create()
	{
		super.create();
		playerLine = 1; // BF
		opponentLine = 0; // Papyrus / Sans
		cameraTarget = 0;
		lastStep = -1;
		replaySteps = true;
		stageTime = flickerTime = modTime = 0;
		snowTime = FlxG.random.float(100, 1000);
		cancelCamMove = false;
		hiddenCams = [];
		headBops = true;
		waterOnHud = true;
		chromOnChars = radialOnChars = false;
		doPapModChart = doSineChart = doSansNormal = doSansSustains = false;
		sineAmount = pluey = 0;
		bouncing = [false, false, false, false];
		idleSpeed = 0.5;
		vals = [
			'water' => 0.0, 'chrom' => 0.0, 'warp' => 0.0, 'radial' => 0.0, 'gray' => 0.0, 'static' => 0.0, 'impact' => -1.0,
			'glitch' => 0.0, 'bnBright' => 0.0, 'bnSize' => 10.0, 'fogIntensity' => 1.0, 'snowBright' => 1.0,
			'snow2Bright' => 1.0, 'snowSpeed' => 1.6, 'flicker' => 0.0
		];

		// snowdin_river.xml: lo de Papyrus y, oculto hasta switchToSans, lo de Sans (precache-sans)
		sprites = new Map();
		addSprite('BG', 'back', -600, -480, 1.5, 0.5, 1, null, 1.2);
		addSprite('cliffP', 'papyrus_cliff', -790, -330, 1.5, 0.93, 1, null, 1.05);
		addSprite('groundP', 'papyrus_front', -795, -500, 1.7);
		addSprite('treesP', 'papyrus_trees', -800, -490, 1.5);
		addSprite('cliffS', 'sans_cliff', -790, -330, 1.5, 0.93, 1, null, 1.05).visible = false;
		addSprite('smoke', 'sans_smoke', -790, -330, 1.5, 0.9, 1, null, 1.05).visible = false;
		addSprite('groundS', 'sans_front', -795, -500, 1.5).visible = false;
		// song_events.hx: la niebla del final, debajo de la cabeza
		fogBackdrop = new FlxBackdrop(Paths.image(PATH + 'fog_bg'));
		fogBackdrop.scale.set(3, 3);
		fogBackdrop.scrollFactor.set();
		fogBackdrop.velocity.x = 80;
		fogBackdrop.antialiasing = ClientPrefs.data.antialiasing;
		fogBackdrop.alpha = 0;
		fogBackdrop.visible = false;
		add(fogBackdrop);
		head = addSprite('head', 'paps_head', -150, 320, 1, 1, 1, [['idle', 'PAPS_HEAD', 24, false], ['dies', 'fucking_dies', 24, false]]);
		head.visible = false;
	}

	function addSprite(tag:String, image:String, x:Float, y:Float, scale:Float = 1, scrollX:Float = 1, scrollY:Float = 1,
			?anims:Array<Array<Dynamic>>, ?zoomFactor:Float):FlxSprite
	{
		var spr:FlxSprite = stageSprite(PATH + image, x, y, scale, scrollX, scrollY, anims, zoomFactor);
		sprites.set(tag, spr);
		add(spr);
		return spr;
	}

	// ------------------------------------------------------------------ camaras y shaders
	override function extraGameCameras():Array<FlxCamera>
	{
		camCharacters = new DustinFollowCamera(camGame);
		charCams = [camCharacters];
		return [camCharacters];
	}

	override function buildStageShaders()
	{
		// snowdin_river.hx
		bloomNew = makeShader('dustin-bloom_new', ['size' => 10.0, 'brightness' => 0.0, 'directions' => 16.0, 'threshold' => 0.5]);
		if (bloomNew != null) bloomNew.setInt('quality', 3);
		fog = makeShader('dustin-fog', ['time' => 0.0, 'ZOOM' => 4.0, 'INTENSITY' => 1.0, 'applyY' => 770.0, 'applyRange' => 1100.0]);
		if (fog != null)
		{
			fog.setFloatArray('res', [FlxG.width, FlxG.height]);
			fog.setFloatArray('FOG_COLOR', [166 / 255, 185 / 255, 189 / 255]);
			fog.setFloatArray('BG', [0, 0, 0]);
			fog.setInt('OCTAVES', 12);
			fog.setInt('FEATHER', 180);
		}
		chromWarp = makeShader('dustin-chromaticWarp', ['distortion' => 0.0]);
		water = makeShader('dustin-waterDistortion', ['time' => 0.0, 'strength' => 0.0]);
		impact = makeShader('dustin-impact_frames', ['threshold' => -1.0]);
		glitching = makeShader('dustin-glitching2', ['time' => 0.0, 'glitchAmount' => 0.0]);
		// snowing-shader.hx (con el snowMeltRect de snowdin_river.hx)
		snow = makeSnow(14, 7, 1.2, 0.6);
		snow2 = makeSnow(13, 1, 1.5, 0.3);
		// song_events.hx
		blackwhite = makeShader('dustin-blackwhite', ['grayness' => 0.0]);
		oldstatic = makeShader('dustin-static', ['time' => 0.0, 'strength' => 0.0]);
		warp = makeShader('dustin-warp', ['distortion' => 0.0]);
		radial = makeShader('dustin-radial', ['blur' => 0.0]);
		if (radial != null) radial.setFloatArray('center', [0.5, 0.5]);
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
		shader.setFloatArray('snowMeltRect', [-700, 460, 1500, 100]);
		shader.setInt('LAYERS', layers);
		shader.setInt('STARTING_LAYERS', starting);
		return shader;
	}

	override function barsHidden():Bool
		return play.distractionsHidden();

	override function createPost()
	{
		super.createPost();
		papyrus = dad;
		if (vignette != null) vignette.setBool('transperency', true); // snowdin_river.hx: la vineta va en camHUD2
		if (hud.titleCard != null) hud.titleCard.speedy = true;

		// los personajes en su camara (snowdin_river.hx, en cada fotograma)
		for (group in [gfGroup, dadGroup, boyfriendGroup]) if (group != null) group.cameras = charCams;

		// song_events.hx: la explosion de Papyrus (siempre a 0.68 en pantalla, centrada) encima de los personajes
		burst = stageSprite(PATH + 'papyrus_blowing_up', 0, 0, 0.68, 0, 0, [['burstin', 'pop off girl', 13, false]], 0);
		burst.offset.set(0, 0);
		burst.screenCenter();
		burst.cameras = charCams;
		burst.visible = false;
		burst.animation.stop(); // stageSprite la arranca: acababa sola, sin verse, y dejaba el telon negro puesto hasta el segundo 5
		burst.animation.finishCallback = function(name:String)
		{
			burst.visible = false;
			// empezando a mitad (practica), la explosion se ve tarde y el suceso que quita este negro (paso 872) ya ha pasado
			if (curStep < 872) screenCoverer([false, 0xFF000000, 1, 4, 'linear', 'In', 'camHUD', 'back']);
		};
		add(burst);

		// song_modchart.hx: el corazon que sigue a BF (48 px, sin suavizado)
		heart = new FlxSprite().loadGraphic(Paths.image(PATH + 'heart'));
		heart.scale.set(48 / 1024, 48 / 1024);
		heart.updateHitbox();
		heart.antialiasing = false;
		heart.cameras = charCams;
		heart.visible = false;
		add(heart);
		ogBFColor = hud.barColor(1);
		Paths.sound('dustin/soul_transformation'); // precarga

		// song_events.hx: parpadeo negro del HUD (FlxFlicker cada 0,05 s); sin destellos, no
		if (ClientPrefs.data.flashing)
		{
			flickerSprite = screenVeil(FlxColor.BLACK, camHUD); // zoomFactor 0: toda la pantalla aunque el HUD se aleje
			flickerSprite.visible = false;
			add(flickerSprite);
		}

		// song_mechanics.hx: los huesos que tapan las flechas, encima de las notas y debajo de las barras
		bones = new FlxSprite();
		bones.frames = Paths.getMultiAtlas([PATH + 'strum_covering_bones1', PATH + 'strum_covering_bones2']);
		bones.animation.addByPrefix('paps', 'bone', 18, true);
		bones.animation.addByPrefix('sans', 'evil', 18, true);
		bones.animation.play('paps');
		bones.updateHitbox();
		bones.antialiasing = ClientPrefs.data.antialiasing;
		bones.cameras = [camHUD];
		bones.scrollFactor.set();
		bones.x = FlxG.width + bones.width;
		bones.visible = false; // fuera de pantalla hasta el primer moveBones
		var index:Int = play.members.indexOf(play.noteGroup);
		if (index >= 0) play.insert(index + 1, bones);
		else add(bones);

		// STOLEN.hx: siempre "bad" (overrideRating; PlayState.popUpScore)
		for (note in play.unspawnNotes) if (note.noteType == 'STOLEN') note.extraData.set('overrideRating', 'bad');

		// posiciones de las flechas del jugador (normalStrumPoses)
		strumBase = [for (strum in play.playerStrums.members) [strum.x, strum.y]];
		strumBaseScale = play.playerStrums.members.length > 0 ? play.playerStrums.members[0].scale.x : 0.65;
		applyFilters();
		for (tag => spr in sprites) zoomWatch.set(tag, spr); // pruebas: escala en pantalla (dustin_perf.txt)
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
			water.setFloat('time', stageTime);
		}
		if (chromWarp != null) chromWarp.setFloat('distortion', val('chrom'));
		if (warp != null) warp.setFloat('distortion', val('warp'));
		if (radial != null)
		{
			radial.setFloat('blur', val('radial'));
			radial.setFloatArray('center', [0.5 + 0.15 * Math.sin(stageTime), 0.5 + 0.15 * Math.cos(stageTime)]);
		}
		if (blackwhite != null) blackwhite.setFloat('grayness', val('gray'));
		if (oldstatic != null)
		{
			oldstatic.setFloat('strength', val('static'));
			oldstatic.setFloat('time', stageTime);
		}
		if (impact != null) impact.setFloat('threshold', val('impact'));
		if (glitching != null)
		{
			glitching.setFloat('glitchAmount', val('glitch'));
			glitching.setFloat('time', stageTime);
		}
		if (bloomNew != null)
		{
			bloomNew.setFloat('brightness', val('bnBright'));
			bloomNew.setFloat('size', val('bnSize'));
		}
		if (fog != null)
		{
			fog.setFloat('time', stageTime);
			fog.setFloat('cameraZoom', zoom);
			fog.setFloatArray('cameraPosition', [sx, sy]);
			fog.setFloat('INTENSITY', val('fogIntensity'));
		}
		for (i => shader in [snow, snow2])
		{
			if (shader == null) continue;
			shader.setFloat('time', snowTime * 3);
			shader.setFloat('cameraZoom', zoom);
			shader.setFloatArray('cameraPosition', [sx, sy]);
			shader.setFloat('BRIGHT', val(i == 0 ? 'snowBright' : 'snow2Bright'));
		}
	}

	inline function on(key:String, idle:Float):Bool
		return Math.abs(val(key) - idle) > 0.0005;

	/** Los filtros de cada camara (sin los shaders que ahora no cambian nada). */
	function applyFilters()
	{
		if (camCharacters == null) return;
		var bloomOn:Bool = bloom != null && fxValues.get('bloom') > 1.0005;
		var contrastOn:Bool = contrast != null && Math.abs(fxValues.get('contrast') - 1) > 0.0005;
		var satOn:Bool = saturation != null && Math.abs(fxValues.get('saturation') - 1) > 0.0005;
		var grayOn:Bool = on('gray', 0);
		var staticOn:Bool = on('static', 0);
		var warpOn:Bool = on('warp', 0);
		var chromOn:Bool = on('chrom', 0);
		var radialOn:Bool = val('radial') > 0;

		var game:Array<ErrorHandledRuntimeShader> = [];
		if (on('water', 0)) game.push(water);
		if (chromOn) game.push(chromWarp);
		if (bloomOn) game.push(bloom);
		if (contrastOn) game.push(contrast);
		if (satOn) game.push(saturation);
		game.push(snow);
		if (grayOn) game.push(blackwhite);
		if (staticOn) game.push(oldstatic);
		if (warpOn) game.push(warp);
		if (radialOn) game.push(radial);
		setFiltersIfChanged(camGame, camGame.visible ? valid(game) : []);

		var chars:Array<ErrorHandledRuntimeShader> = [fog];
		if (on('impact', -1)) chars.push(impact);
		if (on('glitch', 0)) chars.push(glitching);
		if (val('bnBright') > 0 && val('bnSize') > 0) chars.push(bloomNew);
		// sin bloom ni saturacion: snowdin_river.hx los pone en create(), antes de que existan (los personajes siguen en color
		// cuando el fondo se queda gris; visto en el video, 28/12)
		chars.push(snow2);
		if (grayOn) chars.push(blackwhite);
		if (staticOn) chars.push(oldstatic);
		if (warpOn) chars.push(warp);
		if (chromOnChars && chromOn) chars.push(chromWarp);
		if (radialOnChars && radialOn) chars.push(radial);
		setFiltersIfChanged(camCharacters, camCharacters.visible ? valid(chars) : []);

		var hudList:Array<ErrorHandledRuntimeShader> = [];
		if (bloomOn) hudList.push(bloom);
		if (contrastOn) hudList.push(contrast);
		if (satOn) hudList.push(saturation);
		if (waterOnHud && on('water', 0)) hudList.push(water);
		if (grayOn) hudList.push(blackwhite);
		if (staticOn) hudList.push(oldstatic);
		setFiltersIfChanged(camHUD, valid(hudList));

		setFiltersIfChanged(overlayCam, vignette != null && fxValues.get('vigAmount') > 0.0005 ? [vignette] : []);
	}

	/** Sin shaders (opcion) makeShader devuelve null: fuera de las listas. */
	inline function valid(list:Array<ErrorHandledRuntimeShader>):Array<ErrorHandledRuntimeShader>
		return [for (s in list) if (s != null) s];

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

	function runStep(step:Int)
	{
		switch (step)
		{
			case 2:
				hud.titleFadesHealth = false; // doHealthbarFade = false: la barra no vuelve al irse el rotulo
			case 49:
				specialAnim(dad, 'intro'); // y despues "intro2" (updateAnimChains)
			case 96:
				setFollowLerp(0.06);
			case 106:
				setFollowLerp(0.04);
			case 312 | 672:
				tweenVal('water', 0.3, 0, 6, FlxEase.cubeIn);
				tweenVal('chrom', 0.2, 0, 6, FlxEase.cubeIn);
				tweenVal('bnBright', 1.3, 0, 8, FlxEase.quadOut);
				tweenVal('bnSize', 35, 10, 8, FlxEase.quadOut);
			case 384:
				tweenVal('water', 0.3, 0, 16, FlxEase.cubeIn);
				tweenVal('chrom', 0.2, 0, 8, FlxEase.cubeIn);
			case 416:
				setVal('flicker', 0.012);
				tweenVal('radial', 0, 0.001, 12, FlxEase.cubeIn);
				tweenVal('water', 0, 0.3, 12, FlxEase.cubeIn);
				tweenVal('static', 0, 0.8, 4, FlxEase.quadOut);
				tweenVal('gray', 0, 0.25, 1, FlxEase.quadOut);
				tweenVal('snowSpeed', 1.6, 0.6, 4, FlxEase.quadOut);
				tweenVal('snow2Bright', 1, 2.8, 4, FlxEase.quadOut);
				tweenVal('snowBright', 1, 2.4, 4, FlxEase.quadOut);
				waterOnHud = false;
				tweenVal('bnBright', 0, 0.44, 8, FlxEase.quadOut);
				tweenVal('bnSize', 10, 13, 8, FlxEase.quadOut);
				tweenVal('fogIntensity', 1, 1.7, 8, FlxEase.quadOut);
			case 544: // YEA!! -bf
				setVal('flicker', 0);
				tweenVal('radial', 0.087, 0.001, 6, FlxEase.cubeOut);
				tweenVal('water', 0.3, 0, 12, FlxEase.cubeIn);
				tweenVal('static', 0.8, 0, 4, FlxEase.quadOut);
				tweenVal('gray', 0.25, 0.15, 1, FlxEase.quadOut);
				tweenVal('snowSpeed', 0.6, 2.2, 4, FlxEase.quadOut);
				tweenVal('snow2Bright', 2.8, 1.6, 4, FlxEase.quadOut);
				tweenVal('snowBright', 2.4, 1.6, 4, FlxEase.quadOut);
				tweenVal('bnBright', 0.44, 0, 8, FlxEase.quadOut);
				tweenVal('bnSize', 13, 10, 8, FlxEase.quadOut);
				tweenVal('fogIntensity', 1.7, 1.6, 8, FlxEase.quadOut);
				hudZoomMult = 0.94;
				// song_modchart.hx: el alma azul
				modTime = 0;
				doPapModChart = doSineChart = true;
				tweenSine(0, 1, 32);
				tweenPluey(0, 0.7, 4);
				soulHeart(0xFF003CFF);
			case 726:
				hudZoomMult = 1;
			case 736:
				specialAnim(dad, 'stoopidDeath'); // y "stoopidDeath2" y "stoopidDeath3"
			case 800:
				papyrusBursts();
				doPapModChart = doSineChart = false;
				if (plueyTween != null) plueyTween.cancel();
				pluey = 0;
				soulHeart(0xFFFF0000);
			case 832:
				setVal('snow2Bright', 2);
				setVal('snowBright', 2);
				setVal('fogIntensity', 1.3);
				hudZoomMult = 1;
				setVal('radial', 0.019);
				idleSpeed = 0.2;
				setVal('snowSpeed', 1.5);
				setVal('static', 2);
				setVal('gray', 0.7);
				setVal('bnBright', 1.2);
				setVal('water', 0.2);
				doSansSustains = true;
			case 872:
				setVal('radial', 0.03);
				setVal('static', 3);
				setVal('flicker', 0.02);
			case 912:
				tweenVal('static', 3, 2, 4, FlxEase.quadOut);
				tweenVal('radial', 0.03, 0.019, 4, FlxEase.cubeIn);
			case 936:
				setFollowLerp(0.17);
				camMoveOffset = 30;
			case 942:
				setFollowLerp(0.04);
				camMoveOffset = 15;
			case 1000:
				tweenVal('snowSpeed', 1.5, 3, 4, FlxEase.quadOut);
				tweenVal('snow2Bright', 2, 1.5, 4, FlxEase.quadOut);
				tweenVal('snowBright', 2, 1.5, 4, FlxEase.quadOut);
				tweenVal('radial', 0.087, 0.001, 12, FlxEase.cubeOut);
				tweenVal('bnBright', 1.2, 0, 8, FlxEase.quadOut);
				tweenVal('water', 0.2, 0, 12, FlxEase.cubeIn);
				tweenVal('static', 2, 0, 4, FlxEase.quadOut);
				tweenVal('gray', 0.7, 0, 1, FlxEase.quadOut);
				setVal('flicker', 0);
				doSineChart = doSansNormal = true;
				tweenSine(0, 1.3, 6);
				tweenPluey(0, 0.7, 4);
				soulHeart(0xFF003CFF);
			case 1006 | 1012 | 1018 | 1032 | 1038 | 1044 | 1088:
				tweenVal('radial', 0.02, 0.001, 3.4, FlxEase.cubeOut);
				tweenVal('warp', 0.2, 0, 3.4, FlxEase.quadOut);
				tweenVal('chrom', 0.3, 0, 3.4, FlxEase.cubeOut);
				tweenVal('glitch', 1, 0, 3.4, FlxEase.cubeOut);
			case 1128:
				tweenVal('static', 0, 4.6, 1, FlxEase.quadOut);
				tweenVal('gray', 0, 0.4, 1, FlxEase.quadOut);
				setVal('flicker', 0.03);
				tweenVal('bnBright', 0, 1.3, 6, FlxEase.quadOut);
				tweenVal('chrom', 0, 0.05, 6, FlxEase.cubeIn);
				tweenVal('water', 0, 0.07, 6, FlxEase.cubeIn);
				tweenVal('snow2Bright', 1.5, 2, 4, FlxEase.quadOut);
				tweenVal('snowBright', 1.5, 2, 4, FlxEase.quadOut);
				tweenVal('radial', 0, 0.01, 12, FlxEase.cubeOut);
				tweenVal('snowSpeed', 3, 1.7, 4, FlxEase.quadOut);
			case 1384:
				chromOnChars = true;
				tweenVal('gray', 0.4, 0.7, 1, FlxEase.quadOut);
				tweenVal('water', 0.07, 0.1, 12, FlxEase.cubeIn);
				tweenVal('radial', 0.087, 0.015, 6, FlxEase.cubeOut);
				tweenVal('chrom', 0.02, 0.01, 6, FlxEase.cubeIn);
				tweenVal('snow2Bright', 2, 2.3, 4, FlxEase.quadOut);
				tweenVal('snowBright', 2, 2.3, 4, FlxEase.quadOut);
				tweenVal('snowSpeed', 1.7, 2.6, 4, FlxEase.quadOut);
			case 1385:
				tweenVal('bnBright', 1.3, 1.8, 6, FlxEase.quadOut);
				tweenVal('bnSize', 10, 15, 8, FlxEase.quadOut);
			case 1572:
				soulHeart(0xFFFF0000);
				tweenSine(1.3, 0, 6);
				tweenPluey(0.7, 0, 8);
			case 1592:
				heart.setColorTransform();
				FlxTween.tween(heart, {alpha: 0}, stepTime(6), {ease: FlxEase.sineInOut});
				doSansNormal = doSansSustains = false;
		}

		// "please dont slime me out for this fnf coder twitter -lunar": cada 4 pasos del 552 al 795
		if (step >= 552 && step <= 795 && step % 4 == 0)
		{
			tweenVal('radial', 0.01, 0.001, 4, FlxEase.cubeOut);
			tweenVal('warp', 0.5, 0, 4, FlxEase.quadIn);
			tweenVal('chrom', 0.14, 0, 4, FlxEase.cubeIn);
		}
	}

	function specialAnim(char:Character, anim:String)
	{
		if (char == null || !char.hasAnimation(anim)) return;
		char.playAnim(anim, true);
		char.specialAnim = true;
	}

	/**
	 * Las animaciones que encadena el mod con finishCallback (intro -> intro2, stoopidDeath -> 2 -> 3) y la de Sans que
	 * Codename deja en su "-loop" (voiceline -> voiceline-loop). Va antes de Character.update, que si no volveria al idle.
	 */
	function updateAnimChains()
	{
		if (dad == null || !dad.specialAnim || !dad.isAnimationFinished()) return;
		var next:String = switch (dad.getAnimationName())
		{
			case 'intro': 'intro2';
			case 'stoopidDeath': 'stoopidDeath2';
			case 'stoopidDeath2': 'stoopidDeath3';
			case 'voiceline': 'voiceline-loop';
			default: null;
		}
		if (next != null) specialAnim(dad, next);
	}

	/** Paso 800: todo en negro 0,08 s y la explosion de Papyrus; al acabar, la pantalla en negro (debajo del HUD). */
	function papyrusBursts()
	{
		hideAllCameras();
		new FlxTimer().start(0.08, function(_)
		{
			restoreCameras();
			burst.visible = true;
			burst.animation.play('burstin', true);
			camCharacters.shake(0.015, 0.14);
		});
	}

	/** Se suman: con un tiron caben dos impactos en un fotograma y el segundo perdia la lista (HUD y personajes ocultos). */
	function hideAllCameras()
	{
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
			case 'moveBones':
				moveBones(args == 'appear');
			case 'changeToSans':
				bones.x = FlxG.width + bones.width;
				bones.animation.play('sans');
			case 'switchToSans':
				// solo lo de Sans y el fondo
				for (tag => spr in sprites) spr.visible = tag == 'BG' || tag == 'cliffS' || tag == 'smoke' || tag == 'groundS' || tag == 'head';
			case 'epicimpact':
				epicImpact();
			case 'bgFog':
				bgFog();
			case 'papsDies':
				head.animation.play('dies', true);
				head.offset.set(0, 140); // offset de la animacion "dies" en el XML
				headBops = false;
			// mortoZoom: no existe en los scripts del mod (no hacia nada)
		}
	}

	/** song_mechanics.hx: los huesos entran por la derecha (32 pasos) o se van (14). */
	function moveBones(appear:Bool)
	{
		if (bonesTween != null) bonesTween.cancel();
		var isPaps:Bool = bones.animation.name == 'paps';
		if (isPaps) bones.screenCenter(Y);
		else bones.y = ClientPrefs.data.downScroll ? -bones.height / 1.5 : -100;
		bones.visible = true;
		var target:Float = appear ? FlxG.width - bones.width * (isPaps ? 0.78 : 0.95) : FlxG.width + bones.width;
		bonesTween = FlxTween.tween(bones, {x: target}, stepTime(appear ? 32 : 14), {ease: FlxEase.sineInOut});
	}

	/**
	 * epicimpact: todo en negro 0,08 s; luego 0,093 s sin el fondo, con "impact frames", glitch y desenfoque radial en
	 * los personajes; despues bloom y la aberracion pasa a los personajes. (El "ScreenCoverer" mal escrito del mod no
	 * hacia nada.)
	 */
	function epicImpact()
	{
		if (!ClientPrefs.data.shaders) return;
		hideAllCameras();
		new FlxTimer().start(0.08, function(_)
		{
			cancelCamMove = true;
			lerpCamZoom = false;
			bones.visible = false;
			restoreCameras();
			camGame.visible = false;
			setVal('bnBright', 0.5);
			setVal('snowBright', 1.4);
			setVal('snow2Bright', 1.4);
			setVal('fogIntensity', 1.56);
			radialOnChars = true;
			chromOnChars = false;
			setVal('chrom', 0);
			setVal('impact', 0.12);
			setVal('glitch', 2.6);
			new FlxTimer().start(0.093, function(_)
			{
				cancelCamMove = false;
				lerpCamZoom = true;
				bones.visible = true;
				camGame.visible = true;
				setVal('impact', -1);
				setVal('snowBright', 2);
				setVal('snow2Bright', 2);
				setVal('fogIntensity', 1.3);
				radialOnChars = false;
				chromOnChars = true;
				codenameEvent('Bloom Effect', [false, 1.3, 4, 'linear', 'In'], 0);
				codenameEvent('Bloom Effect', [true, 1, 2, 'quad', 'Out'], 0);
				tweenVal('glitch', 1, 0, 4, FlxEase.cubeIn);
				tweenVal('bnBright', 1.8, 1.3, 12, FlxEase.quadOut);
			});
		});
	}

	/** bgFog: la niebla entra, todos a negro en 5 s y la camara se queda en la cabeza de Papyrus. */
	function bgFog()
	{
		cancelCamMove = true;
		pluey = -1;
		if (plueyTween != null) plueyTween.cancel();
		fogBackdrop.visible = true;
		FlxTween.tween(fogBackdrop, {alpha: 1}, 5, {ease: FlxEase.sineInOut});
		for (spr in [dad, boyfriend, head])
			if (spr != null) FlxTween.color(spr, 5, FlxColor.WHITE, FlxColor.BLACK, {ease: FlxEase.sineInOut});
		var mid:FlxPoint = head.getGraphicMidpoint();
		camFollow.setPosition(mid.x + 175, mid.y - 50);
		mid.put();
		play.cameraSpeed /= 5;
		head.cameras = charCams;
	}

	// ------------------------------------------------------------------ modchart (song_modchart.hx)
	function tweenSine(from:Float, to:Float, steps:Float)
	{
		if (sineTween != null) sineTween.cancel();
		sineAmount = from;
		sineTween = FlxTween.num(from, to, stepTime(steps), {ease: FlxEase.sineInOut, startDelay: stepTime(1)}, function(v:Float) sineAmount = v);
	}

	function tweenPluey(from:Float, to:Float, steps:Float)
	{
		if (plueyTween != null) plueyTween.cancel();
		pluey = from;
		plueyTween = FlxTween.num(from, to, stepTime(steps), {ease: FlxEase.sineInOut, startDelay: stepTime(1)}, function(v:Float) pluey = v);
	}

	/** El corazon de un color liso (colorTransform.color del mod) y el sonido del alma azul. */
	function soulHeart(color:FlxColor)
	{
		heart.setColorTransform(0, 0, 0, 1, color.red, color.green, color.blue, 0);
		if (color == 0xFF003CFF)
		{
			heart.visible = true;
			FlxG.sound.play(Paths.sound('dustin/soul_transformation'), 0.75);
		}
	}

	override function beatHit()
	{
		super.beatHit();
		// la cabeza de Papyrus (beatInterval 2)
		if (headBops && head.visible && curBeat % 2 == 0) head.animation.play('idle', true);
		if (!doPapModChart || backend.Cards.on('purple')) return;
		var even:Bool = curBeat % 2 == 0;
		for (i => strum in play.playerStrums.members)
		{
			if (strum == null || i >= strumBase.length) continue;
			if ((even && (i == 0 || i == 2)) || (!even && (i == 1 || i == 3))) continue;
			var base:Array<Float> = strumBase[i];
			FlxTween.cancelTweensOf(strum, ['x', 'y', 'angle']);
			FlxTween.cancelTweensOf(strum.scale);
			strum.y = base[1];
			strum.scale.set(strumBaseScale, strumBaseScale);
			strum.angle = 0;
			bouncing[i] = true;
			var big:Float = strumBaseScale * 0.7475 / 0.646; // finalNotesScale * 1.15 frente a 0.646
			var quarter:Float = Conductor.crochet / 4 / 1000;
			FlxTween.tween(strum.scale, {x: big, y: big}, quarter, {ease: FlxEase.circOut, onComplete: function(_)
			{
				FlxTween.tween(strum.scale, {x: strumBaseScale, y: strumBaseScale}, quarter, {ease: FlxEase.circIn, startDelay: 0.2});
			}});
			var third:Float = Conductor.crochet / 3 / 1000;
			FlxTween.tween(strum, {x: base[0], y: base[1] - FlxG.random.int(38, 42), angle: -20 * (even ? -1 : 1)}, third, {ease: FlxEase.circOut,
				onComplete: function(_)
				{
					FlxTween.tween(strum, {x: base[0], y: base[1], angle: 0}, third, {ease: FlxEase.circIn, startDelay: 0.1,
						onComplete: function(_) bouncing[i] = false});
				}});
		}
	}

	/** Antes de que las notas sigan a sus flechas: posicion de base, onda y saltos de las flechas del jugador. */
	function updateStrums()
	{
		if (strumBase == null || backend.Cards.on('purple')) return;
		var step:Float = Conductor.stepCrochet / 1000;
		for (i => strum in play.playerStrums.members)
		{
			if (strum == null || i >= strumBase.length || bouncing[i]) continue;
			var base:Array<Float> = strumBase[i];
			strum.x = base[0];
			strum.y = base[1];
			strum.angle = 0;
			if (doSineChart && sineAmount != 0)
			{
				var phase:Float = modTime * 3 + step * (i * 2) * 4;
				strum.x += 10 * Math.cos(phase) * sineAmount;
				strum.y += 8 * Math.sin(phase) * sineAmount;
				strum.angle += 8 * Math.sin(phase) * sineAmount;
			}
		}
	}

	/** El tinte azul del alma en las flechas, notas, icono, barra de vida y BF. */
	function updatePluey()
	{
		if (pluey == -1) return;
		var tint:FlxColor = FlxColor.interpolate(FlxColor.WHITE, 0xFF2C61FF, pluey);
		for (strum in play.playerStrums.members) if (strum != null) strum.color = tint;
		for (note in play.notes.members) if (note != null && note.mustPress) note.color = tint;
		hud.iconP1.color = tint;
		boyfriend.color = tint;
		hud.setBarColor(1, FlxColor.interpolate(ogBFColor, 0xFF062792, pluey * 1.3));
	}

	/** Despues de que Psych coloque las notas: STOLEN, la mecanica de Sans y el giro de las notas (noteAngle). */
	function updateNotes()
	{
		var songPos:Float = Conductor.songPosition;
		var downscroll:Bool = ClientPrefs.data.downScroll;
		for (note in play.notes.members)
		{
			if (note == null || !note.alive || !note.mustPress) continue;
			var strum:StrumNote = play.playerStrums.members[note.noteData];
			if (strum == null) continue;
			if (note.copyAngle) note.angle = strum.direction - 90 + strum.angle * 0.3 + note.offsetAngle;

			// STOLEN.hx: llegan desde la izquierda (media pantalla) entre 1365 y 525 ms antes
			if (note.noteType == 'STOLEN')
			{
				var headNote:Note = note.isSustainNote && note.parent != null ? note.parent : note;
				var until:Float = headNote.strumTime - songPos;
				var progress:Float = until >= STOLEN_START ? 0 : (until <= STOLEN_END ? 1 : FlxEase.circInOut(1 - (until - STOLEN_END) / (STOLEN_START - STOLEN_END)));
				if (progress < 1) note.x -= (FlxG.width * 0.5) * (1 - progress);
				continue;
			}

			// mecanica de Sans: la cabeza de la nota llega tarde desde abajo (las colas van normales, como el mod)
			if (note.isSustainNote) continue;
			var hasTail:Bool = note.tail != null && note.tail.length > 0;
			if (!((doSansSustains && hasTail) || (doSansNormal && !hasTail))) continue;
			var slow:Float = hasTail ? SANS_SLOW_SUSTAIN : SANS_SLOW;
			if (note.strumTime <= songPos + slow) continue;
			var progress:Float = FlxMath.bound(1 - (note.strumTime - (songPos + slow)) / 2000, 0, 1);
			var from:Float = hasTail ? 3200 : 5300;
			if (downscroll) from = FlxG.height - from; // en downscroll, desde arriba
			note.y = FlxMath.lerp(from, note.y, FlxEase.quadIn(progress));
		}
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		stageTime += elapsed;
		modTime += elapsed;
		snowTime += elapsed * val('snowSpeed');
		updateAnimChains();
		updateStrums();

		// parpadeo negro del HUD (FlxFlicker cada 0,05 s) con la transparencia de cada momento
		if (flickerSprite != null)
		{
			var a:Float = val('flicker');
			if (a <= 0) flickerSprite.visible = false;
			else
			{
				flickerSprite.alpha = a;
				flickerTime += elapsed;
				if (flickerTime >= 0.05)
				{
					flickerTime %= 0.05;
					flickerSprite.visible = !flickerSprite.visible;
				}
			}
		}

		// los huesos se transparentan mientras las flechas ondulan (lerp 1/50 por fotograma)
		// (con la carta o el bloque verde, los huesos que tapan las flechas no se ven)
		if (bones.visible) bones.alpha = play.distractionsHidden() ? 0 : FlxMath.lerp(bones.alpha, doSineChart ? 0.75 : 1, Math.min(1, elapsed * 60 / 50));
	}

	override function updateCamera()
	{
		if (cancelCamMove) return; // onCameraMove cancelado (endin)
		super.updateCamera();
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		for (char in [dad, boyfriend, gf]) if (char != null && char.cameras != charCams) char.cameras = charCams;
		updateNotes();
		updatePluey();

		// el corazon sigue a BF (y se mueve hacia la flecha que canta)
		if (heart.visible)
		{
			var lag:Float = Conductor.stepCrochet / 1000;
			// el boyfriend.x/y de Codename no lleva el x/y del XML del personaje (BF Frisk: y 310); el de Psych si
			heart.x = boyfriend.x - boyfriend.positionArray[0] + 160 + 3 * Math.cos(modTime * 1.3 + lag);
			heart.y = boyfriend.y - boyfriend.positionArray[1] + 525 + 4 * Math.sin(modTime * 2 + lag);
			switch (boyfriend.getAnimationName())
			{
				case 'singLEFT' | 'singLEFTmiss': heart.x -= 110; heart.y -= 15;
				case 'singDOWN' | 'singDOWNmiss': heart.x -= 65; heart.y += 85;
				case 'singUP' | 'singUPmiss': heart.x += 30; heart.y -= 65;
				case 'singRIGHT' | 'singRIGHTmiss': heart.x += 110; heart.y += 5;
			}
		}

		pushUniforms();
		applyFilters();
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		// Papyrus se queda en el grupo con alpha 0.00001 (Psych): que no se dibuje mas
		if (eventName == 'Change Character' && papyrus != null && dad != papyrus)
		{
			papyrus.visible = false;
			papyrus = null;
		}
	}

	override function closeSubState()
	{
		super.closeSubState();
		applyFilters();
	}
}
