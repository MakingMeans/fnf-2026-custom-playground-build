package states.stages;

import flixel.addons.effects.FlxTrail;
import flixel.sound.FlxSound;
import openfl.display.BlendMode;
import objects.Character;
import objects.Note;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.DustinStage.DustinFollowCamera;
import states.stages.objects.DustinHUD.DustinIconGroup;
import substates.GameOverSubstate;

/**
 * Heatwave (Friday Night Dustin', semana "Softlock"), escenario "hotland" (data/stages/hotland.xml + hotland.hx y
 * songs/heatwave/scripts/song_events.hx, song_mechanics.hx, song_attack.hx y song_ui.hx del mod; 18/12/2026). Sans
 * (strumline 0) contra BF (1); Mettaton (2, la GF del escenario, oculto hasta el paso 1088) canta su linea oculta.
 *
 * Camaras: camGame (fondo y Mettaton), camCharacters (Sans y BF, los impactos del nucleo; copia la camara del juego, como el
 * mod), las del HUD y, encima de todo salvo camOther, camUndertale y camBones (la batalla). Shaders por camara, solo los
 * que cambian algo en ese momento (`applyFilters`): camGame calor, aberracion, agua, estatica, warp, ruido de cinta, "wi",
 * los de los eventos, glitch y desenfoque radial; camCharacters calor, estatica, niebla, warp, "wi", bloom, contraste,
 * saturacion, desenfoque, glitch y los rayos de luz ("heatlight", pasos 1088-1216); camHUD "wi", los de los eventos, el
 * calor del HUD (384-1728) y el agua (desde el 768). Las chispas, el humo y las llamas son cajas transparentes con su
 * shader (coresparks, firething y roaring_flame).
 *
 * La batalla de Undertale (siempre, como el mod con "mechanics"): tutorial de 0,5 a 13 s (el alma se mueve con las flechas
 * y la amarilla dispara a una bomba con la tecla de esquivar, ESPACIO, como las demas almas amarillas; en el mod, Z) y ataque de 229 a 254 s (muros de huesos que ondulan, racimos de bombas que
 * caen por la ola del muro izquierdo y Gaster Blasters). Va a 30 tics por segundo (el mod: entre 20 y 30 segun los FPS).
 * Golpes: bomba 0,1, explosion 0,1, rayo 0,3 y hueso 0,1, con 0,7 s de invulnerabilidad. Con el bot no quitan vida (no
 * mueve el alma). Cartas: la azul anula los golpes (lo que no hay que tocar), la roja los reduce y la cafe para el que
 * mataria (como SteamUnlocked).
 */
@:access(states.PlayState)
@:access(flixel.FlxCamera)
class HeatwaveStage extends DustinStage
{
	static inline final PATH:String = 'heatwave/hotland/';
	static inline final UT:String = 'dustin/undertale/';
	static inline final SANS:String = 'heatwave-sans';

	// battle (song_mechanics.hx)
	static inline final TICK:Float = 1 / 30;
	static inline final SOUL_SPEED:Float = 5.89;
	static inline final INVIS_TIME:Float = 2 / 3;
	static inline final BOMB_DAMAGE:Float = 0.3; // los golpes, mas fuertes que en el mod (0,1, y el Blaster 0,3) desde el 25/12/2026: lo pidio el usuario
	static inline final BOMB_BLAST_DAMAGE:Float = 0.3;
	static inline final BLASTER_DAMAGE:Float = 0.5;
	static inline final BONE_WALL_DAMAGE:Float = 0.3;
	static inline final BONE_FORGIVENESS:Float = 2;
	static inline final BULLET_SPEED:Float = 17;
	static inline final BULLET_COOLDOWN:Float = 1 / 3;
	public static inline final SOUL_RED:FlxColor = 0xFFFF0000;
	public static inline final SOUL_YELLOW:FlxColor = 0xFFFFFF00;

	// camaras
	var camCharacters:DustinFollowCamera;
	var charCams:Array<FlxCamera>;
	var camUndertale:FlxCamera;
	var camBones:FlxCamera;

	// escenario (hotland.xml); stageSprites: los que recorren los pasos 761, 768, 1088 y 1092 (stage.stageSprites del mod)
	var sprites:Map<String, FlxSprite>;
	var stageSprites:Array<FlxSprite>;
	var sansShadow:FlxSprite;
	/** Desplazamiento de la textura reducida (stageSprite); las animaciones suman el suyo (x la escala del XML). */
	var shadowBase:Map<FlxSprite, FlxPoint> = new Map();
	var bfShadow:FlxSprite;
	var lastSansAnim:String;
	var lastBFAnim:String;
	var mttTrail:FlxTrail;
	var flickerSprite:FlxSprite;
	var flickerTime:Float;
	var mttIcons:DustinIconGroup;

	// shaders
	var heat:ErrorHandledRuntimeShader;
	var heatLava:ErrorHandledRuntimeShader;
	var heatHud:ErrorHandledRuntimeShader;
	var embers:ErrorHandledRuntimeShader;
	var embers2:ErrorHandledRuntimeShader;
	var flames:ErrorHandledRuntimeShader;
	var fog:ErrorHandledRuntimeShader;
	var chromWarp:ErrorHandledRuntimeShader;
	var water:ErrorHandledRuntimeShader;
	var glitching:ErrorHandledRuntimeShader;
	var oldstatic:ErrorHandledRuntimeShader;
	var warp:ErrorHandledRuntimeShader;
	var radial:ErrorHandledRuntimeShader;
	var wi:ErrorHandledRuntimeShader;
	var tapeNoise:ErrorHandledRuntimeShader;
	var lightShader:ErrorHandledRuntimeShader;
	/** Los que el mod anade a cada camara despues de crearla (addShader/removeShader), en su orden. */
	var gameLate:Array<ErrorHandledRuntimeShader>;
	var charsLate:Array<ErrorHandledRuntimeShader>;
	var hudLate:Array<ErrorHandledRuntimeShader>;
	var wiOnGame:Bool;
	var wiWorking:Bool;
	var fogEarly:Bool;
	var heatStrength:Float;
	var heatSpeed:Float;

	// tiempo, camara y Mettaton
	var lastStep:Int;
	var totalTimer:Float;
	var coolTimer:Float;
	var cancelCamMove:Bool;
	var mttIdle:Bool;
	var mttXOffset:Float;
	var mttFrameName:String;
	var mttCameraNormalizer:Float;
	var mttOnChars:Bool;
	var arrowSine:Bool;
	var strumBase:Array<Array<Float>>;

	// batalla
	var battleOn:Bool;
	var tickTime:Float;
	var justPressedShot:Bool;
	var battleBox:HeatwaveBattleBox;
	var idealBoxWidth:Float;
	var idealBoxHeight:Float;
	var idealBoxAngle:Float;
	var soulSprite:FlxSprite;
	var soulX:Float;
	var soulY:Float;
	var soulMode:FlxColor;
	var soulBlink:Int;
	var arrowKey:FlxSprite;
	var invisTimer:Float;
	var allowSoulDamage:Bool;
	var bombs:Array<FlxSprite>;
	var clusters:Array<HeatwaveCluster>;
	var bullets:Array<HeatwaveBullet>;
	var blasters:Array<HeatwaveBlaster>;
	var damagers:Array<HeatwaveDamager>;
	var nextDamagerID:Int;
	var boneWall:HeatwaveBoneWall;
	public var boneScrollTimer:Float;
	public var boneAppearLeft:Float;
	public var boneAppearRight:Float;
	var bulletCooldown:Float;
	var shakeIntensity:Float;
	var hudShakeX:Float;
	var hudShakeY:Float;
	var bombTimer:FlxTimer;
	var blasterTimer:FlxTimer;
	var cancelBlasters:Bool;
	var hudDarkTween:FlxTween;
	var oldGhost:Bool;
	var ghostForced:Bool;
	var cardLife:backend.CardLife = new backend.CardLife();
	var sndHurt:FlxSound;
	var sndHeartShot:FlxSound;
	var sndPreBomb:FlxSound;
	var sndBomb:FlxSound;
	var sndSegaPower:FlxSound;
	var sndRainbowBeam:FlxSound;
	var preBombWasPaused:Bool;

	override function create()
	{
		super.create();
		playerLine = 1; // BF
		opponentLine = 0; // Sans
		cameraTarget = 0;
		lastStep = -1;
		replaySteps = true;
		totalTimer = FlxG.random.float(100, 1000);
		coolTimer = flickerTime = 0;
		cancelCamMove = mttOnChars = arrowSine = false;
		mttIdle = true;
		mttXOffset = mttCameraNormalizer = 0;
		mttFrameName = '';
		wiOnGame = true;
		wiWorking = false;
		fogEarly = true;
		heatStrength = 0.12;
		heatSpeed = 4;
		gameLate = [];
		charsLate = [];
		hudLate = [];
		autoTitleCard = false; // song_attack.hx: el rotulo sale en el paso 128 (song_events.hx)
		vals = [
			'static' => 1.3, 'water' => 0.0, 'chrom' => 0.0, 'glitch' => 0.0, 'warp' => 0.0, 'radial' => 0.0, 'tape' => 0.0,
			'fogIntensity' => 2.5, 'flames' => 0.0, 'heatHud' => 0.08, 'mttY' => 0.0, 'flicker' => 0.0
		];

		// batalla
		battleOn = false;
		tickTime = shakeIntensity = hudShakeX = hudShakeY = boneScrollTimer = boneAppearLeft = boneAppearRight = 0;
		bulletCooldown = invisTimer = 0;
		justPressedShot = cancelBlasters = ghostForced = false;
		allowSoulDamage = true;
		play.attackHits = 0;
		soulMode = SOUL_RED;
		soulBlink = nextDamagerID = 0;
		idealBoxWidth = idealBoxHeight = 50;
		idealBoxAngle = 0;
		bombs = [];
		clusters = [];
		bullets = [];
		blasters = [];
		damagers = [];
		oldGhost = ClientPrefs.data.ghostTapping;

		// hotland.xml, hasta la GF (lo de delante de ella va en createPost, cuando ya estan los personajes)
		sprites = new Map();
		stageSprites = [];
		addSprite('bg', 'bg', -526.074713082182, -796.580388884839, 1, 0.5, 0.5);
		addSprite('mountains', 'moutains', -678.072047768378, -605.213287965931, 1, 0.8, 0.7);
		// sin <anim>: Codename les pone una "idle" con todos sus fotogramas en bucle a 24 fps (XMLUtil.loadSpriteFromXML)
		addSprite('lavaPT2', 'lava_part_2', -475, 10, 1, 0.95, 1, [['idle', 'lava part 2', 24, true]]);
		addSprite('core', 'core_part', -70, -1010, 1, 0.95, 1, [['idle', 'machine part', 24, true]]);
		addSprite('core_broken', 'core_part_broken', -70, -1010, 1, 0.95, 1, [['idle', 'machine part', 24, true]]).visible = false;
		addSprite('lavaPT1', 'lava_part_1', -240, -190, 1, 0.98, 1, [['idle', 'lava part 1', 24, true]]);
		addBox('embershit2', -300, -400, 2320, 1080);
		addBox('embershit', -300, -100, 2320, 580).flipY = true;
	}

	function addSprite(tag:String, image:String, x:Float, y:Float, scale:Float = 1, scrollX:Float = 1, scrollY:Float = 1,
			?anims:Array<Array<Dynamic>>, ?addIt:Bool = true):FlxSprite
	{
		var spr:FlxSprite = stageSprite(PATH + image, x, y, scale, scrollX, scrollY, anims);
		sprites.set(tag, spr);
		stageSprites.push(spr);
		if (addIt) add(spr);
		return spr;
	}

	/** <box> de Codename: makeGraphic del tamano pedido (transparente), para dibujar encima con un shader. */
	function addBox(tag:String, x:Float, y:Float, w:Int, h:Int, ?addIt:Bool = true):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(w, h, 0x00000000, true, 'heatwave-box-' + tag);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		sprites.set(tag, spr);
		stageSprites.push(spr);
		if (addIt) add(spr);
		return spr;
	}

	// ------------------------------------------------------------------ camaras y shaders
	override function extraGameCameras():Array<FlxCamera>
	{
		camCharacters = new DustinFollowCamera(camGame);
		charCams = [camCharacters];
		return [camCharacters];
	}

	override function createCameras()
	{
		super.createCameras();
		// song_mechanics.hx: camUndertale y camBones encima del HUD (camHUD.bgColor oscurece lo de debajo)
		camUndertale = new FlxCamera();
		camUndertale.bgColor = FlxColor.TRANSPARENT;
		camUndertale.pixelPerfectRender = true;
		camUndertale.visible = false;
		camBones = new FlxCamera();
		camBones.bgColor = FlxColor.TRANSPARENT;
		camBones.pixelPerfectRender = true;
		camBones.visible = false;
		FlxG.cameras.remove(camOther, false);
		FlxG.cameras.add(camUndertale, false);
		FlxG.cameras.add(camBones, false);
		FlxG.cameras.add(camOther, false);
	}

	override function buildStageShaders()
	{
		// hotland.hx
		heat = makeHeat(0.12, 4, false);
		heatLava = makeHeat(0.12, 4, false);
		oldstatic = makeShader('dustin-static', ['time' => 0.0, 'strength' => 1.3]);
		embers = makeShader('dustin-coresparks', ['time' => 0.0, 'speed' => 1.0, 'strength' => 1.0, 'zoom' => 1.0]);
		embers2 = makeShader('dustin-firething', ['ALPHA_MOD' => 0.2, 'SIZE_MOD' => 1.4, 'iTime' => 0.0]);
		if (embers2 != null)
		{
			embers2.setInt('LAYERS_COUNT', 7);
			embers2.setFloatArray('res', [FlxG.width, FlxG.height]);
		}
		fog = makeShader('dustin-fog', ['time' => 0.0, 'ZOOM' => 3.0, 'INTENSITY' => 2.5, 'cameraZoom' => camGame.zoom, 'applyRange' => 1500.0]);
		if (fog != null)
		{
			fog.setFloatArray('res', [FlxG.width, FlxG.height]);
			fog.setFloatArray('FOG_COLOR', [41 / 255, 21 / 255, 7 / 255]);
			fog.setFloatArray('BG', [0.1, 0, 0]);
			fog.setInt('OCTAVES', 5); // el mod, 8: las tres ultimas cambian menos de 2/255 y a pantalla completa pesan (27/12/2026)
			fog.setInt('FEATHER', 200);
		}
		chromWarp = makeShader('dustin-chromaticWarp', ['distortion' => 0.0]);
		water = makeShader('dustin-waterDistortion', ['time' => 0.0, 'strength' => 0.0]);
		glitching = makeShader('dustin-glitching2', ['time' => 0.0, 'glitchAmount' => 0.0]);
		flames = makeShader('dustin-roaring_flame', ['time' => 0.0, 'intensitiy' => 0.0, 'zoom' => 1.0]);
		// song_events.hx
		warp = makeShader('dustin-warp', ['distortion' => 0.0]);
		radial = makeShader('dustin-radial', ['blur' => 0.0]);
		if (radial != null) radial.setFloatArray('center', [0.5, 0.5]);
		heatHud = makeHeat(0.08, 6, true);
		wi = makeShader('dustin-wi', ['iTime' => 0.0, 'timeMulti' => 1.0, 'glitchModifier' => 0.2, 'fullglitch' => 0.6, 'effectMulti' => 0.3]);
		if (wi != null)
		{
			wi.setBool('moveScreenFullX', true);
			wi.setBool('moveScreenX', true);
			wi.setBool('moveScreenFullY', true);
			wi.setBool('working', false);
		}
		tapeNoise = makeShader('dustin-tapenoise', ['time' => 0.0, 'strength' => 0.0]);
		if (tapeNoise != null) tapeNoise.setFloatArray('res', [FlxG.width, FlxG.height]);
		lightShader = makeShader('dustin-heatlight', ['threshold' => 0.14, 'time' => 0.0]); // time: el mod nunca lo pone
	}

	function makeHeat(strength:Float, speed:Float, even:Bool):ErrorHandledRuntimeShader
	{
		var s:ErrorHandledRuntimeShader = makeShader('dustin-heatwave', ['time' => 0.0, 'speed' => speed, 'strength' => strength]);
		if (s != null) s.setBool('even', even);
		return s;
	}

	override function createPost()
	{
		super.createPost();

		// hotland.xml: lo que va entre la GF y Sans, entre Sans y BF, y delante de todos
		var rflames:FlxSprite = addBox('rflames', -500, -800, 2720, 1480, false);
		rflames.flipY = true;
		insert(members.indexOf(dadGroup), rflames);
		var bgForw:FlxSprite = addSprite('bgForw', 'bg_forward_part', -849.766308534023, -132.418382708615, 1, 1, 1, null, false);
		insert(members.indexOf(dadGroup), bgForw);
		sansShadow = addSprite('sansShadow', 'sans_shadow', 40, 610, 0.8, 1, 1, shadowAnims(), false);
		sansShadow.blend = BlendMode.MULTIPLY;
		shadowBase.set(sansShadow, FlxPoint.get(sansShadow.offset.x, sansShadow.offset.y));
		insert(members.indexOf(dadGroup), sansShadow);
		bfShadow = addSprite('bfShadow', 'bf_shadow', 1130, 610, 0.85, 1, 1, shadowAnims(), false);
		bfShadow.blend = BlendMode.MULTIPLY;
		shadowBase.set(bfShadow, FlxPoint.get(bfShadow.offset.x, bfShadow.offset.y));
		insert(members.indexOf(boyfriendGroup), bfShadow);
		for (name in ['impact_1', 'impact_2'])
		{
			var spr:FlxSprite = addSprite(name, name, 170, -420, 1.87);
			spr.antialiasing = false;
			spr.visible = false;
			spr.cameras = charCams;
		}
		shadowAnim(sansShadow, dad.getAnimationName(), true);
		shadowAnim(bfShadow, boyfriend.getAnimationName(), true);
		lastSansAnim = dad.getAnimationName();
		lastBFAnim = boyfriend.getAnimationName();

		// shaders de los sprites (hotland.hx)
		if (heatLava != null) sprites.get('lavaPT2').shader = heatLava;
		if (embers != null) sprites.get('embershit').shader = embers;
		if (embers2 != null) sprites.get('embershit2').shader = embers2;
		if (flames != null) rflames.shader = flames;

		// los personajes en su camara (hotland.hx, en cada fotograma); Mettaton en camGame, casi invisible
		for (group in [dadGroup, boyfriendGroup]) if (group != null) group.cameras = charCams;
		if (gf != null) gf.alpha = 0.00000001;

		// song_events.hx: la estela de Mettaton (rosa, detras de el), oculta hasta el paso 1600
		mttTrail = new FlxTrail(gf, null, 32, 11, 0.35, 0.045);
		mttTrail.visible = false;
		mttTrail.color = 0xFFFBB8FF;
		insert(members.indexOf(gfGroup), mttTrail);

		// song_events.hx: parpadeo negro en camHUD2 (FlxFlicker cada 0,04 s); sin destellos, no
		if (ClientPrefs.data.flashing)
		{
			flickerSprite = screenVeil(FlxColor.BLACK, overlayCam);
			flickerSprite.visible = false;
			add(flickerSprite);
		}

		createBattle();
		applyFilters();
		for (tag => spr in sprites) zoomWatch.set(tag, spr); // pruebas: escala en pantalla (dustin_perf.txt)
	}

	static function shadowAnims():Array<Array<Dynamic>>
		return [['idle', 'shadowidle', 24, false], ['singDOWN', 'shadowdown', 24, false], ['singUP', 'shadowup', 24, false],
			['singLEFT', 'shadowleft', 24, false], ['singRIGHT', 'shadowright', 24, false]];

	/** Animacion de una sombra con su desplazamiento del XML (Codename lo multiplica por la escala). */
	function shadowAnim(spr:FlxSprite, name:String, forced:Bool)
	{
		if (spr == null || name == null || spr.animation.getByName(name) == null) return;
		if (!forced && spr.animation.name == name && !spr.animation.finished) return;
		spr.animation.play(name, forced);
		var off:Array<Float> = spr == sansShadow ? (switch (name)
		{
			case 'singLEFT': [100, 0];
			default: [0, 0];
		}) : (switch (name)
		{
			case 'singDOWN': [49, 3];
			case 'singUP': [-63, 0];
			case 'singLEFT': [70, 0];
			case 'singRIGHT': [0, -30];
			default: [0, 0];
		});
		var base:FlxPoint = shadowBase.get(spr);
		spr.offset.set(base.x + off[0] * (spr == sansShadow ? 0.8 : 0.85), base.y + off[1] * (spr == sansShadow ? 0.8 : 0.85));
	}

	/** FlxG.camera.followLerp del mod (Psych la recalcula en cada fotograma con cameraSpeed). */
	inline function setFollowLerp(value:Float)
		play.cameraSpeed = value / 0.04;

	inline function cnX(c:Character):Float
		return c.x - c.positionArray[0];

	inline function cnY(c:Character):Float
		return c.y - c.positionArray[1];

	inline function setCn(c:Character, x:Float, y:Float)
		c.setPosition(x + c.positionArray[0], y + c.positionArray[1]);

	// ------------------------------------------------------------------ shaders cada fotograma
	function pushUniforms()
	{
		for (s in [heat, heatLava])
		{
			if (s == null) continue;
			s.setFloat('time', totalTimer);
			s.setFloat('strength', heatStrength);
			s.setFloat('speed', heatSpeed);
		}
		if (heatHud != null)
		{
			heatHud.setFloat('time', coolTimer);
			heatHud.setFloat('strength', val('heatHud'));
		}
		var ratio:Float = FlxG.stage.window.width / FlxG.width;
		if (embers != null)
		{
			embers.setFloat('time', totalTimer);
			embers.setFloat('zoom', Math.max(0.96, 1 / ratio));
		}
		if (embers2 != null)
		{
			embers2.setFloat('iTime', totalTimer);
			embers2.setFloat('SIZE_MOD', 1.4 / ratio); // hotland.hx lo pone en cada fotograma (pisa el 1.1 del paso 1216)
		}
		if (flames != null)
		{
			flames.setFloat('time', totalTimer);
			flames.setFloat('zoom', 1 / ratio);
			flames.setFloat('intensitiy', val('flames'));
		}
		if (fog != null)
		{
			fog.setFloat('time', totalTimer);
			fog.setFloat('cameraZoom', camGame.zoom);
			fog.setFloatArray('cameraPosition', [camGame.scroll.x, camGame.scroll.y]);
			fog.setFloat('applyY', cnY(boyfriend) + 770); // el boyfriend.y de Codename no lleva el y del XML (310): 720 y no 1030
			fog.setFloat('INTENSITY', val('fogIntensity'));
		}
		if (oldstatic != null)
		{
			oldstatic.setFloat('time', totalTimer);
			oldstatic.setFloat('strength', val('static'));
		}
		if (water != null)
		{
			water.setFloat('time', totalTimer);
			water.setFloat('strength', val('water'));
		}
		if (glitching != null)
		{
			glitching.setFloat('time', totalTimer);
			glitching.setFloat('glitchAmount', val('glitch'));
		}
		if (chromWarp != null) chromWarp.setFloat('distortion', val('chrom'));
		if (warp != null) warp.setFloat('distortion', val('warp'));
		if (radial != null) radial.setFloat('blur', val('radial'));
		if (tapeNoise != null)
		{
			tapeNoise.setFloat('time', coolTimer);
			tapeNoise.setFloat('strength', val('tape'));
		}
		if (wi != null) wi.setFloat('iTime', Math.floor(coolTimer * 40) / 40);
	}

	inline function on(key:String):Bool
		return val(key) > 0.0005;

	/** Los filtros de cada camara en el orden del mod, sin los que ahora no cambian nada. */
	function applyFilters()
	{
		if (camCharacters == null) return;
		var bloomOn:Bool = bloom != null && fxValues.get('bloom') > 1.0005;
		var contrastOn:Bool = contrast != null && Math.abs(fxValues.get('contrast') - 1) > 0.0005;
		var satOn:Bool = saturation != null && Math.abs(fxValues.get('saturation') - 1) > 0.0005;
		var vigOn:Bool = vignette != null && fxValues.get('vigAmount') > 0.0005;
		var fogOn:Bool = fog != null && val('fogIntensity') > 0;

		var game:Array<ErrorHandledRuntimeShader> = [heat];
		if (on('chrom')) game.push(chromWarp);
		if (on('water')) game.push(water);
		if (on('static')) game.push(oldstatic);
		if (on('warp')) game.push(warp);
		if (on('tape')) game.push(tapeNoise);
		if (wiOnGame && wiWorking) game.push(wi);
		if (bloomOn) game.push(bloom);
		if (contrastOn) game.push(contrast);
		if (satOn) game.push(saturation);
		if (vigOn) game.push(vignette);
		for (s in gameLate) if (lateOn(s)) game.push(s);
		setFiltersIfChanged(camGame, camGame.visible ? valid(game) : []);

		var chars:Array<ErrorHandledRuntimeShader> = [heat];
		if (on('static')) chars.push(oldstatic);
		if (fogEarly && fogOn) chars.push(fog);
		if (on('warp')) chars.push(warp);
		if (wiWorking) chars.push(wi);
		if (bloomOn) chars.push(bloom); // hotland.hx (postCreate): bloom y contraste; song_attack.hx (postCreate): saturacion
		if (contrastOn) chars.push(contrast);
		if (satOn) chars.push(saturation);
		for (s in charsLate) if (s == fog ? fogOn : lateOn(s)) chars.push(s);
		setFiltersIfChanged(camCharacters, camCharacters.visible ? valid(chars) : []);

		var hudList:Array<ErrorHandledRuntimeShader> = [];
		if (wiWorking) hudList.push(wi);
		if (bloomOn) hudList.push(bloom);
		if (contrastOn) hudList.push(contrast);
		if (satOn) hudList.push(saturation);
		for (s in hudLate) if (lateOn(s)) hudList.push(s);
		setFiltersIfChanged(camHUD, valid(hudList));
	}

	function lateOn(s:ErrorHandledRuntimeShader):Bool
	{
		if (s == null) return false;
		if (s == radial) return val('radial') > 0; // el shader no hace nada con blur 0
		if (s == glitching) return on('glitch');
		if (s == water) return on('water');
		if (s == heatHud) return on('heatHud');
		return true; // lightShader
	}

	inline function valid(list:Array<ErrorHandledRuntimeShader>):Array<ErrorHandledRuntimeShader>
		return [for (s in list) if (s != null) s];

	override function refreshFilters()
		applyFilters();

	static inline function addLate(list:Array<ErrorHandledRuntimeShader>, s:ErrorHandledRuntimeShader)
	{
		if (s == null) return;
		list.remove(s);
		list.push(s);
	}

	// ------------------------------------------------------------------ pasos
	/** Psych solo avisa del ultimo paso si en un fotograma pasan varios: se recorren de uno en uno. */
	override function stepHit()
	{
		while (lastStep < curStep)
		{
			lastStep++;
			runStep(lastStep);
			attackStep(lastStep);
			uiStep(lastStep);
		}
	}

	/** countdown(n) de Codename con lo del mod (game/ui/3, 2, 1, go en camHUD2 y sus sonidos). */
	function countdown(n:Int)
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('dustin/countdown/' + ['3', '2', '1', 'go'][n]));
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.screenCenter();
		spr.cameras = [overlayCam];
		add(spr);
		FlxTween.tween(spr, {y: spr.y + 100, alpha: 0}, Conductor.crochet / 1000, {ease: FlxEase.cubeInOut, onComplete: function(_)
		{
			remove(spr, true);
			spr.destroy();
		}});
		FlxG.sound.play(Paths.sound('dustin/' + ['intro3', 'intro2', 'intro1', 'introGo'][n]), 0.6);
	}

	function stageAlpha(value:Float, ?except:FlxSprite)
	{
		for (spr in stageSprites) if (spr != except)
		{
			FlxTween.cancelTweensOf(spr, ['alpha']);
			spr.alpha = value;
		}
	}

	function stageAlphaTween(except:FlxSprite)
	{
		for (spr in stageSprites) if (spr != except)
		{
			var target:FlxSprite = spr;
			FlxTween.cancelTweensOf(target, ['alpha']);
			FlxTween.num(0.1, 1, stepTime(4), {ease: FlxEase.cubeOut}, function(v:Float) target.alpha = v);
		}
	}

	function flashChars(color:FlxColor, steps:Float)
	{
		if (ClientPrefs.data.flashing) camCharacters.flash(color, stepTime(steps));
	}

	function setWi(working:Bool)
	{
		wiWorking = working;
		if (wi != null) wi.setBool('working', working);
	}

	/** song_events.hx (stepHit). */
	function runStep(step:Int)
	{
		var bgForw:FlxSprite = sprites.get('bgForw');
		switch (step)
		{
			case 128:
				if (hud != null) hud.showTitleCard();
			case 376:
				tweenVal('static', 1.3, 6, 4, FlxEase.cubeOut);
				tweenVal('water', 0, 0.7, 4, FlxEase.cubeOut);
				tweenVal('chrom', 0, 0.3, 4, FlxEase.cubeIn);
			case 384:
				heatStrength = 0.25;
				heatSpeed = 6;
				addLate(charsLate, radial);
				addLate(gameLate, radial);
				addLate(charsLate, glitching);
				addLate(hudLate, heatHud);
				tweenVal('static', 8, 2.3, 4, FlxEase.cubeOut);
				tweenVal('water', 0.8, 0, 4, FlxEase.cubeOut);
				codenameEvent('Bloom Effect', [false, 1.6, 4, 'linear', 'In'], 0);
				codenameEvent('Bloom Effect', [true, 1.1, 12, 'quad', 'Out'], 0);
				codenameEvent('Screen Coverer', [false, 0xFF000000, 0, 4, 'quad', 'Out', 'camHUD', 'back'], 0);
				tweenVal('glitch', 0.4, 0, 6, FlxEase.cubeIn);
				tweenVal('radial', 0.07, 0.002, 8, FlxEase.cubeIn);
				tweenVal('chrom', 0.3, 0, 4, FlxEase.cubeIn);
				tweenVal('fogIntensity', 2.5, 3.5, 4, FlxEase.cubeOut);
			case 452 | 640:
				tweenVal('radial', 0.055, 0.002, 4, FlxEase.cubeIn);
				tweenVal('glitch', 1, 0, 4, FlxEase.cubeIn);
			case 516:
				camMoveOffset = camAngleOffset = 0;
				tweenVal('radial', 0.055, 0.002, 4, FlxEase.cubeIn);
				tweenVal('glitch', 1, 0, 4, FlxEase.cubeIn);
			case 576:
				camMoveOffset = 15;
				camAngleOffset = 0.3;
				tweenVal('radial', 0.055, 0.002, 4, FlxEase.cubeIn);
				tweenVal('glitch', 1, 0, 4, FlxEase.cubeIn);
			case 639:
				setFollowLerp(0.08);
			case 672 | 912 | 928 | 960 | 976 | 992:
				tweenVal('glitch', 1, 0, 4, FlxEase.cubeOut);
			case 708:
				tweenVal('radial', 0.025, 0.002, 4, FlxEase.cubeIn);
				tweenVal('glitch', 1, 0, 4, FlxEase.cubeIn);
			case 761:
				stageAlpha(0.2);
				camGame.zoom = 0.7;
				hudZoomMult = camHUD.zoom = 0.875;
				charsLate.remove(radial);
				setFollowLerp(0.17);
				setWi(true);
				tweenVal('static', 30, 10, 8, FlxEase.cubeOut);
				tweenVal('radial', 0.002, 0.016, 4, FlxEase.cubeIn);
				tweenVal('tape', 3, 2.5, 4, FlxEase.cubeIn);
				setVal('warp', 1.8);
				setVal('glitch', 1.2);
				setVal('flicker', 0.3);
			case 764:
				cancelCamMove = true;
				setFollowLerp(0.03);
			case 768:
				addLate(hudLate, water);
				stageAlphaTween(null);
				cancelCamMove = false;
				setVal('flicker', 0.08);
				zoomLerpMult = hudZoomMult = 1;
				setWi(false);
				tweenVal('radial', 0.016, 0.008, 4, FlxEase.cubeIn);
				tweenVal('glitch', 1.3, 0, 4, FlxEase.cubeOut);
				tweenVal('warp', 1.8, 0, 8, FlxEase.cubeOut);
				tweenVal('water', 0, 0.15, 8, FlxEase.cubeOut);
				tweenVal('chrom', 0, 0.6, 4, FlxEase.cubeIn);
			case 832:
				setFollowLerp(0.1);
			case 836:
				setFollowLerp(0.04);
			case 896:
				addLate(charsLate, radial);
				setVal('flicker', 0.02);
				tweenVal('water', 0.15, 0.1, 8, FlxEase.cubeOut);
				tweenVal('chrom', 0.6, 0, 4, FlxEase.cubeIn);
				tweenVal('static', 10, 2, 8, FlxEase.cubeOut);
				tweenVal('tape', 1, 0, 2, FlxEase.cubeIn);
				tweenVal('radial', 0.055, 0.002, 2, FlxEase.cubeIn); // el segundo del mod (pisa al de .008)
				tweenVal('glitch', 1.4, 0, 2, FlxEase.cubeIn);
			case 1012:
				setFollowLerp(0.02);
			case 1024:
				coreImpact();
			case 1088:
				camGame.zoom = 0.6;
				hudZoomMult = camHUD.zoom = 0.85;
				setVal('flicker', 0.1);
				setWi(true);
				if (wi != null) wi.setBool('moveScreenFullY', false);
				tweenVal('static', 30, 0, 12, FlxEase.cubeOut);
				tweenVal('radial', 0.002, 0.001, 12, FlxEase.cubeIn);
				tweenVal('tape', 3, 0, 12, FlxEase.cubeIn);
				setVal('warp', 1.8);
				setVal('glitch', 2);
				stageAlpha(0.2, bgForw);
				mttOnChars = true;
				bgForw.cameras = charCams;
				FlxTween.cancelTweensOf(bgForw, ['alpha']);
				bgForw.alpha = 1;
				bgForw.setColorTransform(0, 0, 0, 1, 0, 0, 0, 0); // silueta negra
				if (gf != null) gf.alpha = 1;
				mttCameraNormalizer = 1;
				mttIdle = false;
				addLate(charsLate, lightShader);
				setVal('fogIntensity', 0);
				camGame.visible = false;
				tweenVal('mttY', 1000, 0, 16 * 7.25);
			case 1092:
				setVal('flicker', 0);
				hudZoomMult = 0.85;
				tweenVal('glitch', 0.4, 0.2, 48, FlxEase.cubeOut);
				tweenVal('tape', 3, 0, 48, FlxEase.cubeOut);
				tweenVal('warp', 1.8, 0, 48, FlxEase.cubeOut);
				tweenVal('radial', 0.055, 0, 4, FlxEase.cubeOut);
				tweenVal('chrom', 2, 1, 4, FlxEase.cubeIn);
				setWi(false);
				if (wi != null) wi.setBool('moveScreenFullY', true);
				stageAlphaTween(bgForw);
			case 1200: countdown(0);
			case 1204: countdown(1);
			case 1208: countdown(2);
			case 1212: countdown(3);
			case 1216:
				camGame.visible = true;
				setVal('fogIntensity', 2);
				charsLate.remove(lightShader);
				mttOnChars = false;
				bgForw.cameras = [camGame];
				bgForw.setColorTransform();
				hudZoomMult = 0.95;
				mttIdle = true;
				coolTimer = mttCameraNormalizer = 0;
				setVal('flames', 0.05);
				if (embers != null)
				{
					embers.setFloat('strength', 2);
					embers.setFloat('speed', 1.4);
				}
				if (fog != null) fog.setInt('FEATHER', 400);
				sprites.get('embershit').y -= 50; // (su "height += 50" no cambia lo que se ve)
				sprites.get('embershit2').y -= 300;
				if (embers2 != null)
				{
					embers2.setFloat('ALPHA_MOD', 0.8);
					embers2.setInt('LAYERS_COUNT', 10);
				}
				setVal('heatHud', 0.06);
				gameLate.remove(radial);
				addLate(gameLate, glitching);
				addLate(gameLate, radial);
				setVal('glitch', 0);
				setVal('chrom', 0);
				wiOnGame = false;
			case 1348:
				setFollowLerp(0.06);
			case 1248 | 1256 | 1264 | 1296 | 1312 | 1328 | 1520 | 1528 | 1616 | 1648:
				tweenVal('glitch', 1, 0, 6, FlxEase.cubeIn);
				tweenVal('chrom', 0.9, 0, 4, FlxEase.cubeOut);
			case 1344 | 1360 | 1376 | 1384 | 1392 | 1412 | 1440 | 1448 | 1472 | 1584 | 1720:
				tweenVal('radial', 0.01, 0, 4, FlxEase.cubeIn);
				tweenVal('glitch', 0.9, 0, 6, FlxEase.cubeIn);
				tweenVal('chrom', 0.9, 0, 4, FlxEase.cubeOut);
			case 1600:
				mttTrail.visible = true;
				heatStrength = 0.5;
				heatSpeed = 10;
				setVal('heatHud', 0.04);
				tweenVal('flames', 0, 0.35, 24, FlxEase.quadOut);
				flashChars(0xFFFF0000, 12);
			case 1728:
				hudZoomMult = 0.9;
				// el mod toma las posiciones en postCreate; aqui las flechas se crean con la cuenta atras y no se mueven antes
				strumBase = [for (strum in play.strumLineNotes.members) [strum.x, strum.y]];
				arrowSine = true;
				hudLate.remove(heatHud);
				flashChars(0xFFF100FF, 8);
			case 1984:
				for (strum in play.strumLineNotes.members)
				{
					var s = strum;
					FlxTween.cancelTweensOf(s, ['alpha']);
					FlxTween.num(1, 0, stepTime(12), {ease: FlxEase.quadInOut}, function(v:Float) s.alpha = v);
				}
			case 2224:
				for (strum in play.strumLineNotes.members)
				{
					FlxTween.cancelTweensOf(strum, ['alpha']);
					strum.alpha = 1;
				}
				setFollowLerp(0.02);
				setVal('fogIntensity', 0);
				if (gf != null) gf.alpha = 0;
				camMoveOffset = camAngleOffset = 0;
				mttTrail.visible = false;
				setVal('tape', 2);
				setVal('radial', 0);
				setVal('static', 4);
				setVal('flicker', 0.07);
			case 2607:
				for (cam in FlxG.cameras.list) cam.visible = false;
		}
		if (step >= 1096 && step <= 1176 && step % 4 == 0)
		{
			tweenVal('radial', 0.01, 0, 4, FlxEase.cubeOut);
			tweenVal('warp', 0.5, 0, 4, FlxEase.quadOut);
		}
		if (step >= 1096 && step <= 1172 && step % 4 == 0) tweenVal('chrom', 0.45, 0.4, 4, FlxEase.cubeOut);
	}

	/** Paso 1024: el nucleo se rompe (todo en negro 0,06 s, dos fotogramas de impacto y vuelta con el telon negro). */
	function coreImpact()
	{
		setFollowLerp(0.04);
		sprites.get('core').visible = false;
		sprites.get('core_broken').visible = true;
		var cams:Array<FlxCamera> = FlxG.cameras.list.copy();
		for (cam in cams) cam.visible = false;
		var impact1:FlxSprite = sprites.get('impact_1');
		var impact2:FlxSprite = sprites.get('impact_2');
		new FlxTimer().start(0.06, function(_)
		{
			camCharacters.shake(0.01, 0.3);
			camCharacters.visible = true;
			charsLate.remove(fog);
			fogEarly = false;
			impact1.visible = true;
			new FlxTimer().start(0.07, function(_)
			{
				impact1.visible = false;
				impact2.visible = true;
				new FlxTimer().start(0.05, function(_)
				{
					impact2.visible = false;
					codenameEvent('Screen Coverer', [false, 0xFF000000, 1, 4, 'linear', 'In', 'camHUD', 'front'], 0);
					codenameEvent('Bloom Effect', [false, 1, 12, 'quad', 'Out'], 0);
					for (cam in cams) cam.visible = true;
					camUndertale.visible = camBones.visible = battleOn;
					addLate(charsLate, fog); // vuelve, ahora al final
				});
			});
		});
	}

	/** song_ui.hx: del paso 1214 al 2262 los iconos de Sans y Mettaton van juntos (Mettaton siempre delante, Sans gris detras). */
	function uiStep(step:Int)
	{
		if (hud == null) return;
		switch (step)
		{
			case 1214:
				if (mttIcons == null && gf != null)
				{
					// song_ui.hx pone updateTarget = false: el grupo nunca cambia de foco y se queda como lo deja newIconGroup
					// (updateIcons con progreso 1): el de Sans (strumline 0, el primero) detras y gris, el de Mettaton delante.
					// Con lines sin la 0 ni la 2, DustinIconGroup.focus deja siempre delante al ultimo (Mettaton).
					mttIcons = new DustinIconGroup(hud.iconP2, [dad.healthIcon, gf.healthIcon], [-99, -99], hud);
					hud.iconGroup = mttIcons;
				}
			case 2262:
				if (mttIcons != null)
				{
					mttIcons.visible = false;
					hud.iconGroup = null;
					hud.iconP2.visible = true;
				}
		}
	}

	// ------------------------------------------------------------------ camara
	override function updateCamera()
	{
		if (cancelCamMove) return; // onCameraMove cancelado (song_events.hx)
		super.updateCamera();
	}

	override function targetPoint(line:Int):FlxPoint
	{
		var pos:FlxPoint = super.targetPoint(line);
		// hotland.hx (onCameraMove): con Mettaton la camara no le sigue del todo
		if (pos != null && gf != null && charOfLine(line) == gf)
		{
			pos.x -= (cnX(gf) - 100) * FlxMath.lerp(0.8, 1, mttCameraNormalizer);
			pos.y -= (cnY(gf) + 380) * FlxMath.lerp(0.7, 1, mttCameraNormalizer);
		}
		return pos;
	}

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		totalTimer += elapsed;
		coolTimer += elapsed;

		// song_events.hx: cada copia de la estela crece y encoge a su ritmo
		if (mttTrail != null && mttTrail.visible)
		{
			var sc:Float = Conductor.stepCrochet / 1000;
			for (i => trail in mttTrail.members)
			{
				if (trail == null) continue;
				var scale:Float = Math.max(0.9, 1 + 0.11 * FlxMath.fastSin(coolTimer + i * FlxG.random.float(sc * 0.5, sc * 1.2)));
				trail.scale.set(scale, scale);
			}
		}

		// parpadeo negro del HUD (FlxFlicker cada 0,04 s) con la transparencia de cada momento
		if (flickerSprite != null)
		{
			var a:Float = val('flicker');
			if (a <= 0) flickerSprite.visible = false;
			else
			{
				flickerSprite.alpha = a;
				flickerTime += elapsed;
				if (flickerTime >= 0.04)
				{
					flickerTime %= 0.04;
					flickerSprite.visible = !flickerSprite.visible;
				}
			}
		}

		updateShadows();
		updateMettaton();
		updateArrowSine();
		updateBattle(elapsed);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		for (char in [dad, boyfriend]) if (char != null && char.cameras != charCams) char.cameras = charCams;
		if (gf != null)
		{
			var wanted:Array<FlxCamera> = mttOnChars ? charCams : [camGame];
			if (gf.cameras[0] != wanted[0]) gf.cameras = wanted;
		}
		pushUniforms();
		applyFilters();
	}

	/** hotland.hx: las sombras repiten lo que hacen Sans (solo el normal) y BF. */
	function updateShadows()
	{
		var anim:String = dad.getAnimationName();
		if (lastSansAnim != anim)
		{
			lastSansAnim = anim;
			if (anim == 'idle') shadowAnim(sansShadow, 'idle', true);
		}
		anim = boyfriend.getAnimationName();
		if (lastBFAnim != anim)
		{
			lastBFAnim = anim;
			if (anim == 'idle') shadowAnim(bfShadow, 'idle', true);
		}
	}

	/** hotland.hx: Mettaton se mueve a saltos, solo cuando cambia el fotograma de su animacion (sin el aire de FNF). */
	function updateMettaton()
	{
		if (gf == null) return;
		var frame:String = gf.animation.frameName;
		var yOffset:Float = val('mttY');
		if (mttIdle && mttFrameName != frame)
			setCn(gf, 100 + Math.sin(coolTimer) * 204 + mttXOffset, -380 + (Math.sin(coolTimer * 2) / 2) * 102 + yOffset);
		else if (!mttIdle) setCn(gf, 100 + mttXOffset, -380 + yOffset);
		mttFrameName = frame;
	}

	/** song_events.hx: desde el paso 1728 las flechas ondulan (lerp 0,6 por fotograma). Con la carta morada, no. */
	function updateArrowSine()
	{
		if (!arrowSine || strumBase == null || backend.Cards.on('purple')) return;
		var sc:Float = Conductor.stepCrochet / 1000;
		for (i => strum in play.strumLineNotes.members)
		{
			if (strum == null || i >= strumBase.length) continue;
			var k:Int = i % 4;
			var wave:Float = coolTimer * 3 + sc * (k * 2) * 4;
			strum.x = FlxMath.lerp(strum.x, strumBase[i][0] + 3 * FlxMath.fastCos(wave) + 20, 0.6);
			strum.y = FlxMath.lerp(strum.y, strumBase[i][1] + 13 * FlxMath.fastSin(wave), 0.6);
		}
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (dad.curCharacter == SANS) shadowAnim(sansShadow, play.singAnimations[note.noteData % 4], true);
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		shadowAnim(bfShadow, play.singAnimations[note.noteData % 4], true);
	}

	override function beatHit()
	{
		super.beatHit();
		if (curBeat % dad.danceEveryNumBeats == 0 && dad.getAnimationName() == 'idle') shadowAnim(sansShadow, 'idle', false);
		if (curBeat % boyfriend.danceEveryNumBeats == 0 && boyfriend.getAnimationName() == 'idle') shadowAnim(bfShadow, 'idle', false);
	}

	// ================================================================== la batalla (song_mechanics.hx y song_attack.hx)
	function createBattle()
	{
		battleBox = new HeatwaveBattleBox(270, 240, 8);
		battleBox.cameras = [camUndertale];
		battleBox.alpha = 0;
		add(battleBox);

		soulSprite = new FlxSprite().loadGraphic(Paths.image(UT + 'spr_heart_0'));
		soulSprite.scale.set(1.5, 1.5);
		soulSprite.updateHitbox();
		soulSprite.antialiasing = false;
		soulSprite.cameras = [camUndertale];
		soulSprite.alpha = 0;
		add(soulSprite);
		setSoulMode(SOUL_RED);

		arrowKey = new FlxSprite().loadGraphic(Paths.image(UT + 'arrow_key'));
		arrowKey.scale.set(1.6, 1.6);
		arrowKey.updateHitbox();
		arrowKey.antialiasing = false;
		arrowKey.cameras = [camUndertale];
		arrowKey.visible = false;
		add(arrowKey);

		sndHurt = loadSound('snd_hurt1', 0.8);
		sndHeartShot = loadSound('snd_heartshot', 0.8);
		sndPreBomb = loadSound('snd_mtt_prebomb', 0.9, true);
		sndBomb = loadSound('snd_bomb', 0.9);
		sndSegaPower = loadSound('mus_sfx_segapower', 0.5);
		sndSegaPower.pitch = 1.2;
		sndRainbowBeam = loadSound('mus_sfx_rainbowbeam_1', 0.5);
		// precarga
		for (name in ['spr_plusbomb', 'spr_plusbomb_coreblast', 'spr_plusbomb_horblast', 'spr_gasterblaster', 'spr_yellowbullet_pl'])
			Paths.getSparrowAtlas(UT + name);
		Paths.image(UT + 'spr_s_bonewall_wide');
	}

	function loadSound(name:String, volume:Float, looped:Bool = false):FlxSound
	{
		var snd:FlxSound = FlxG.sound.load(Paths.sound('dustin/undertale/' + name), volume, looped);
		snd.persist = false;
		return snd;
	}

	function setSoulMode(mode:FlxColor)
	{
		soulMode = mode;
		soulSprite.flipY = mode == SOUL_YELLOW;
		tintSoul(mode);
	}

	inline function tintSoul(c:FlxColor)
		soulSprite.setColorTransform(0, 0, 0, 1, c.red, c.green, c.blue, 0);

	/** camHUD.bgColor de 0 a 0x82000000 (o al reves) en 10 escalones. */
	function darkenHud(from:Float, to:Float, time:Float)
	{
		if (hudDarkTween != null) hudDarkTween.cancel();
		hudDarkTween = FlxTween.num(from, to, time, null, function(v:Float)
			camHUD.bgColor = FlxColor.interpolate(0x00000000, 0x82000000, Math.floor(v * 10) / 10));
	}

	function forceGhost(on:Bool)
	{
		ghostForced = on;
		ClientPrefs.data.ghostTapping = on ? true : oldGhost;
	}

	function boxOpen()
	{
		forceGhost(true);
		battleOn = true;
		camUndertale.visible = camBones.visible = true;
		FlxTween.cancelTweensOf(soulSprite, ['alpha']);
		FlxTween.num(0, 1, 1, null, function(v:Float) soulSprite.alpha = Math.floor(v * 10) / 10);
		FlxTween.cancelTweensOf(battleBox, ['alpha']);
		battleBox.bWidth = battleBox.bHeight = 50;
		battleBox.alpha = 1;
		idealBoxWidth = 270;
		idealBoxHeight = 240;
		idealBoxAngle = 0;
		battleBox.angle = 90;
		placeBox();
		soulX = FlxG.width / 2 - 8;
		soulY = FlxG.height * 0.525 - 8;
		placeSoul();
	}

	function boxClose()
	{
		FlxTween.cancelTweensOf(soulSprite, ['alpha']);
		FlxTween.num(1, 0, 0.2, null, function(v:Float) soulSprite.alpha = Math.floor(v * 10) / 10);
		idealBoxWidth = idealBoxHeight = 40;
		idealBoxAngle = 90;
		new FlxTimer().start(0.67, function(_)
		{
			FlxTween.tween(battleBox, {alpha: 0}, 0.4);
			battleOn = false;
			camUndertale.visible = camBones.visible = false;
			forceGhost(false);
		});
	}

	inline function placeBox()
	{
		battleBox.x = FlxG.width / 2 - battleBox.bWidth / 2;
		battleBox.y = FlxG.height * 0.525 - battleBox.bHeight / 2;
	}

	/** update_battlebox: los cuatro muros inmoviles de FlxG.collide dejan el alma (16x16) dentro del borde de 8 px. */
	function clampSoul()
	{
		var b:Float = battleBox.border;
		soulX = Math.max(battleBox.x + b, Math.min(soulX, battleBox.x + battleBox.bWidth - b - 16));
		soulY = Math.max(battleBox.y + b, Math.min(soulY, battleBox.y + battleBox.bHeight - b - 16));
	}

	inline function placeSoul()
	{
		soulSprite.x = soulX + 8 - soulSprite.width / 2;
		soulSprite.y = soulY + 8 - soulSprite.height / 2;
	}

	/** song_attack.hx: el tutorial y el ataque. */
	function attackStep(step:Int)
	{
		switch (step)
		{
			case 0:
				darkenHud(0, 1, 1);
			case 4:
				boxOpen();
				idealBoxWidth = 220;
				idealBoxHeight = 200;
				lyrics.event(['Set Size', '32', 0xFFFFFFFF, false]);
				lyrics.event(['Add Text', 'BE PREPARED TO PROTECT YOUR SOUL.', 0xFFFFFFFF, false]);
			case 8:
				arrowKey.visible = true;
			case 62:
				lyrics.event(['Enable text history (On, Off)', '32', 0xFFFFFFFF, false]);
				var press:String = 'PRESS ' + backend.InputFormatter.actionName('soul_shoot').toUpperCase();
				lyrics.event(['Set Color', press, 0xFFFFFF00, false]);
				lyrics.event(['Add Text', press, 0xFFFFFF00, false]);
			case 63:
				arrowKey.visible = false;
				setSoulMode(SOUL_YELLOW);
				spawnBomb(FlxG.width / 2 - 18, 200);
			case 112:
				for (bomb in bombs) bomb.ID = 0; // que exploten
				boxClose();
				darkenHud(1, 0, 2);
			case 1984:
				game.sawMechanic('soul');
				darkenHud(0, 1, 1);
				attack();
				invisTimer = INVIS_TIME * 3;
			case 2180:
				if (bombTimer != null) bombTimer.cancel();
				if (blasterTimer != null) blasterTimer.cancel();
				allowSoulDamage = false;
				FlxTween.num(1, 0, 1, {ease: FlxEase.circOut}, function(v:Float) boneAppearRight = Math.floor(v * 70) / 70);
				FlxTween.num(1, 0, 1, {ease: FlxEase.circOut, startDelay: 0.2}, function(v:Float) boneAppearLeft = Math.floor(v * 70) / 70);
				for (bomb in bombs) bomb.ID = 0;
			case 2200:
				cancelBlasters = true;
			case 2204:
				boxClose();
				darkenHud(1, 0, 1);
		}
	}

	function attack()
	{
		boxOpen();
		if (boneWall == null)
		{
			boneWall = new HeatwaveBoneWall(this, battleBox);
			boneWall.cameras = [camBones];
			add(boneWall);
		}
		FlxTween.num(0, 1, 3.1, {ease: FlxEase.circOut}, function(v:Float) boneAppearRight = Math.floor(v * 70) / 70);
		FlxTween.num(0, 1, 3.1, {ease: FlxEase.circOut, startDelay: 0.2}, function(v:Float) boneAppearLeft = Math.floor(v * 70) / 70);
		bombTimer = new FlxTimer().start(1.5, function(_)
		{
			switch (FlxG.random.int(0, 2))
			{
				case 2: spawnCluster(4, 4, 8);
				case 1: spawnCluster(3, 12, 16);
				default: spawnCluster(2, 60, 8);
			}
		}, 9999);
		blasterLoop();
	}

	/** doblaster_timer: un blaster a los 6,9 pasos y otra vez 25,1 pasos despues, hasta el paso 2200. */
	function blasterLoop()
	{
		if (cancelBlasters) return;
		if (blasterTimer == null) blasterTimer = new FlxTimer();
		blasterTimer.start(Conductor.stepCrochet / 1000 * 6.9, function(_)
		{
			var right:Bool = FlxG.random.bool();
			spawnBlaster((right ? 960 : 300) + FlxG.random.float(-30, 30), FlxG.random.float(100, 340), right ? 90 : -90,
				FlxG.random.float(2.5, 3.1), FlxG.random.int(0, 7));
			new FlxTimer().start(Conductor.stepCrochet / 1000 * 1.1, function(_)
				new FlxTimer().start(Conductor.stepCrochet / 1000 * 24, function(_) blasterLoop()));
		});
	}

	function updateBattle(elapsed:Float)
	{
		if (!battleOn) return;
		if (Controls.instance.justPressed('soul_shoot')) justPressedShot = true;
		// el indicador de las flechas sigue al alma hasta que se pulsa una
		if (arrowKey.visible)
		{
			var c:Controls = Controls.instance;
			if (c.justPressed('soul_left') || c.justPressed('soul_right') || c.justPressed('soul_up') || c.justPressed('soul_down'))
				arrowKey.visible = false;
			arrowKey.x = soulX - 15;
			arrowKey.y = soulY - 8;
		}
		tickTime += elapsed;
		var ticks:Int = 0;
		while (tickTime >= TICK && ticks < 4)
		{
			tickTime -= TICK;
			ticks++;
			tick();
			justPressedShot = false;
		}
		if (ticks == 4) tickTime = 0;
	}

	/** undertale_update del mod, una vez por tic (1/30 s). */
	function tick()
	{
		battleBox.bWidth = FlxMath.lerp(battleBox.bWidth, idealBoxWidth, 1 / 6);
		battleBox.bHeight = FlxMath.lerp(battleBox.bHeight, idealBoxHeight, 1 / 6);
		battleBox.angle = FlxMath.lerp(battleBox.angle, idealBoxAngle, 1 / 6);
		placeBox();

		// camBones: el interior de la caja (el mod solo le quita un borde por la derecha y por abajo)
		var b:Float = battleBox.border;
		camBones.x = battleBox.x + b;
		camBones.y = battleBox.y + b - 1;
		camBones.width = Std.int(Math.max(1, battleBox.bWidth - b));
		camBones.height = Std.int(Math.max(1, battleBox.bHeight - b));
		camBones.angle = battleBox.angle;

		var c:Controls = Controls.instance;
		if (!play.paused)
		{
			if (c.pressed('soul_left')) soulX -= SOUL_SPEED;
			if (c.pressed('soul_right')) soulX += SOUL_SPEED;
			if (c.pressed('soul_up')) soulY -= SOUL_SPEED;
			if (c.pressed('soul_down')) soulY += SOUL_SPEED;
			#if debug if (allowSoulDamage && backend.BetaTester.reacts()) testSoul(); #end
		}
		clampSoul();
		placeSoul();

		updateBullets();
		updateBlasters();

		shakeIntensity = Math.max(shakeIntensity - 0.5, 0);
		updateShake();

		updateBones();

		tintSoul(soulMode);
		if (invisTimer > 0)
		{
			soulBlink++;
			if (soulBlink > 2)
			{
				tintSoul(soulMode == SOUL_YELLOW ? 0xFFFFC90E : 0xFF7F0006);
				if (soulBlink > 4) soulBlink = 0;
			}
		}
		else
		{
			soulBlink = 0;
			damageCollisions();
		}
		invisTimer -= TICK;

		updateClusters();
	}

	#if debug
	/** Pasos y casillas con los que mira el beta tester: cada paso son dos tics. */
	static inline final LOOK:Int = 19;
	var testLeast:Float = 0;

	/**
	 * El alma del beta tester (26/12/2026): mira 1,2 s por delante donde van a estar las bombas, las cruces, los rayos y los huesos, y va por donde se lleva menos
	 * golpes. Si no hay hueco, se pone debajo de una bomba y le dispara mientras esta arriba. Es lo mejor que se puede jugar: lo que le de es inevitable, o casi.
	 */
	function testSoul()
	{
		var step:Float = SOUL_SPEED * 2;
		var rects:Array<Array<Float>> = []; // desde, hasta (en tics), x, y, ancho y alto
		// la ola de los huesos dentro de `t` tics, que es la que mueve tambien las bombas
		inline function wave(drawY:Float, t:Float):Float
		{
			var time:Float = boneScrollTimer + t * TICK;
			return Math.sin(drawY / 30 + time * 2) + Math.sin(drawY / 80 - time * 1.5) * 25;
		}
		for (cl in clusters) for (n => bomb in cl.bombs)
		{
			if (!bomb.exists) continue;
			var fuse:Int = bomb.ID < 0 ? LOOK * 2 : Std.int(Math.max(0, 5 - bomb.ID));
			var x:Float = 0, y:Float = 0;
			for (t in 1...fuse + 1)
			{
				y = cl.y + 11 * t;
				x = camBones.x + (boneWall == null ? 0 : FlxMath.lerp(-30, 60, boneAppearLeft) + wave(y - camBones.y * 2 - boneWall.height - (boneScrollTimer + t * TICK) * 40, t)) + n * (32 + cl.gap) + cl.xoff;
				rects.push([t, t, x, y, bomb.width, bomb.height]);
			}
			if (bomb.ID < 0) continue;
			rects.push([fuse, fuse + 9, x + bomb.frameWidth / 2 - 12, -FlxG.height, 24, FlxG.height * 3]);
			rects.push([fuse, fuse + 9, -FlxG.width, y + bomb.frameHeight / 2 - 12, FlxG.width * 3, 24]);
		}
		for (d in damagers)
			if (!Lambda.exists(blasters, bl -> bl.damager == d)) rects.push([0, 8, d.x, d.y, d.w, d.h]);
		for (bl in blasters)
		{
			var thick:Float = Math.floor(35 * bl.sprite.scale.x / 4) * 3;
			var left:Float = bl.phase < 7 ? 7 - Math.max(bl.phase, 0) : 0;
			var over:Float = left + 5 + bl.stay + 8 - (bl.phase < 7 ? 0 : bl.bbsiner);
			if (over > 0) rects.push([left, over, -FlxG.width, bl.idealY + bl.sprite.height / 2 - thick / 2 - 12, FlxG.width * 3, thick + 24]);
		}
		// casillas alrededor del alma; `ahead` es el menor numero de tics malos desde cada una hasta el final de lo que mira
		var minX:Float = battleBox.x + battleBox.border;
		var maxX:Float = battleBox.x + battleBox.bWidth - battleBox.border - 16;
		var minY:Float = battleBox.y + battleBox.border;
		var maxY:Float = battleBox.y + battleBox.bHeight - battleBox.border - 16;
		var i0:Int = Math.ceil((minX - soulX) / step), i1:Int = Math.floor((maxX - soulX) / step);
		var j0:Int = Math.ceil((minY - soulY) / step), j1:Int = Math.floor((maxY - soulY) / step);
		var w:Int = i1 - i0 + 1, h:Int = j1 - j0 + 1;
		if (w < 1 || h < 1) return;
		var ahead:Array<Float> = [for (_ in 0...w * h) 0];
		var t:Int = LOOK;
		while (t >= 1)
		{
			var now:Array<Float> = [];
			for (j in 0...h)
				for (i in 0...w)
				{
					var x:Float = soulX + (i + i0) * step, y:Float = soulY + (j + j0) * step;
					var bad:Float = 0;
					for (r in rects)
						if (t * 2 >= r[0] && t * 2 - 1 <= r[1] && x + 17 > r[2] && x - 1 < r[2] + r[4] && y + 17 > r[3] && y - 1 < r[3] + r[5]) bad = 1;
					if (boneWall != null)
					{
						var row:Float = boneWall.height + 10;
						var edge:Float = wave(-boneWall.height - (((boneScrollTimer + t * 2 * TICK) * 40) % row) + Math.ceil((y - camBones.y) / row) * row, t * 2);
						var localX:Float = x - camBones.x;
						if (FlxMath.lerp(-30, 60, boneAppearLeft) + edge > localX || battleBox.bWidth - FlxMath.lerp(-30, 60, boneAppearRight) + edge < localX + 16) bad = 1;
					}
					var best:Float = Math.POSITIVE_INFINITY;
					for (dj in -1...2) for (di in -1...2)
					{
						var ni:Int = i + di, nj:Int = j + dj;
						if (ni < 0 || nj < 0 || ni >= w || nj >= h) continue;
						best = Math.min(best, ahead[nj * w + ni] + (di == 0 && dj == 0 ? 0 : 0.001));
					}
					now.push(bad + best);
				}
			ahead = now;
			t--;
		}
		// la bomba de abajo que aun esta alta: si no hay hueco, a por ella
		var prey:FlxSprite = null;
		for (bomb in bombs)
			if (bomb.exists && bomb.ID < 0 && bomb.y > -90 && bomb.y < soulY - 190
				&& (prey == null || bomb.y > prey.y + 1 || (Math.abs(bomb.y - prey.y) <= 1 && Math.abs(bomb.x + 10 - soulX) < Math.abs(prey.x + 10 - soulX)))) prey = bomb;
		var goX:Int = 0, goY:Int = 0;
		var least:Float = Math.POSITIVE_INFINITY;
		for (dj in -1...2) for (di in -1...2)
		{
			if (di < i0 || di > i1 || dj < j0 || dj > j1) continue;
			var cost:Float = ahead[(dj - j0) * w + di - i0] + (di == 0 && dj == 0 ? 0 : 0.0005) + Math.abs(soulY + dj * step - (minY + maxY) / 2) * 0.00001;
			if (cost < least)
			{
				least = cost;
				goX = di;
				goY = dj;
			}
		}
		testLeast = least;
		if (least >= 1 && prey != null)
		{
			var off:Float = prey.x + prey.width / 2 - (soulX + 8);
			if (Math.abs(off) < prey.width / 2 + 4) justPressedShot = true;
			else
			{
				var di:Int = off > 0 ? 1 : -1;
				if (di >= i0 && di <= i1 && ahead[-j0 * w + di - i0] < least + 3) goX = di;
			}
		}
		soulX += goX * SOUL_SPEED;
		soulY += goY * SOUL_SPEED;
	}
	#end

	// ------------------------------------------------------------------ golpes
	inline function rectHit(x:Float, y:Float, w:Float, h:Float):Bool
		return soulX + 16 > x && soulX < x + w && soulY + 16 > y && soulY < y + h;

	function damageCollisions()
	{
		if (!allowSoulDamage) return;
		for (bomb in bombs)
			if (bomb.exists && rectHit(bomb.x, bomb.y, bomb.width, bomb.height))
			{
				dealDamage(BOMB_DAMAGE);
				return;
			}
		for (d in damagers)
			if (d.w > 0 && rectHit(d.x, d.y, d.w, d.h))
			{
				dealDamage(d.damage);
				return;
			}
	}

	function dealDamage(damage:Float)
	{
		if (!allowSoulDamage) return;
		invisTimer = INVIS_TIME + TICK;
		#if debug
		if (backend.BetaTester.reacts()) // al beta tester el golpe le cuenta para la mision, pero no le quita vida: la dificultad de aqui se mide aparte
		{
			play.attackHits++;
			trace('GOLPE ${Math.round(Conductor.songPosition)} ${damage == BLASTER_DAMAGE ? 'rayo' : 'bomba, cruz o hueso'} alma ${Math.round(soulX - camBones.x)},${Math.round(soulY - battleBox.y)} huesos '
				+ (boneWall == null ? '-' : '${Math.round(boneEdge(soulY, true))}-${Math.round(boneEdge(soulY, false))}') + ' malos $testLeast bombas '
				+ [for (b in bombs) if (b.exists) '${Math.round(b.x - camBones.x)},${Math.round(b.y - battleBox.y)}${b.ID < 0 ? '' : '!'}'].join(' ') + ' zonas '
				+ [for (d in damagers) '${Math.round(d.x - camBones.x)},${Math.round(d.y - battleBox.y)},${Math.round(d.w)},${Math.round(d.h)}'].join(' '));
			return;
		}
		#end
		sndHurt.play(true);
		if (play.cpuControlled) return; // el bot no mueve el alma: sin dano en las pruebas
		// cartas (docs/specs/cards.md): los golpes de la batalla son lo que no hay que tocar (azul: nada), la roja los reduce
		// y la cafe para el que dejaria sin vida
		if (cardLife.poison(1) == 0) return;
		play.attackHits++; // mision 'dodge' (W4): los golpes de la batalla final
		var loss:Float = damage * play.healthLoss;
		if (play.health - loss <= 0.0001 && cardLife.savesLife()) return;
		play.health -= loss;
	}

	function newDamager(id:Int, damage:Float):HeatwaveDamager
	{
		var d:HeatwaveDamager = {id: id, damage: damage, x: 0, y: 0, w: 0, h: 0};
		damagers.push(d);
		return d;
	}

	function removeDamagers(id:Int)
	{
		var i:Int = damagers.length - 1;
		while (i >= 0)
		{
			if (damagers[i].id == id) damagers.splice(i, 1);
			i--;
		}
	}

	// ------------------------------------------------------------------ temblor
	function updateShake()
	{
		var xMod:Float = FlxG.random.float(-1, 1) * shakeIntensity;
		var yMod:Float = FlxG.random.float(-1, 1) * shakeIntensity;
		camUndertale.scroll.set(xMod, yMod);
		camGame.scroll.x += xMod;
		camGame.scroll.y += yMod;
		// el mod lo sumaba a camHUD sin devolverlo (el HUD se iba desplazando): aqui va y vuelve
		camHUD.scroll.x += xMod - hudShakeX;
		camHUD.scroll.y += yMod - hudShakeY;
		hudShakeX = xMod;
		hudShakeY = yMod;
	}

	// ------------------------------------------------------------------ huesos
	/** Borde de los muros en la fila de `y` (get_bone_wave_x_left/right del mod, en coordenadas de camBones). */
	function boneEdge(y:Float, left:Bool):Float
	{
		var h:Float = boneWall.height;
		var drawY:Float = (-h - ((boneScrollTimer * 40) % (h + 10))) + Math.ceil((y - camBones.y) / (h + 10)) * (h + 10);
		var wave:Float = Math.sin(drawY / 30 + boneScrollTimer * 2) * 1 + Math.sin(drawY / 80 - boneScrollTimer * 1.5) * 25;
		return left ? FlxMath.lerp(-30, 60, boneAppearLeft) + wave : battleBox.bWidth - FlxMath.lerp(-30, 60, boneAppearRight) + wave;
	}

	/** get_bone_wave_x_left_smooth (por donde bajan los racimos de bombas). */
	function boneEdgeSmooth(y:Float):Float
	{
		var drawY:Float = (-boneWall.height - boneScrollTimer * 40) + (y - camBones.y);
		var wave:Float = Math.sin(drawY / 30 + boneScrollTimer * 2) * 1 + Math.sin(drawY / 80 - boneScrollTimer * 1.5) * 25;
		return FlxMath.lerp(-30, 60, boneAppearLeft) + wave;
	}

	function updateBones()
	{
		boneScrollTimer += TICK;
		camBones.x -= camUndertale.scroll.x;
		camBones.y -= camUndertale.scroll.y;
		if (boneWall == null || invisTimer > 0) return;
		var localX:Float = soulX - camBones.x;
		if (boneEdge(soulY, true) - BONE_FORGIVENESS > localX || boneEdge(soulY, false) + BONE_FORGIVENESS < localX + 16)
			dealDamage(BONE_WALL_DAMAGE);
	}

	// ------------------------------------------------------------------ bombas de Mettaton
	function spawnBomb(x:Float, y:Float):FlxSprite
	{
		var bomb:FlxSprite = new FlxSprite();
		bomb.frames = Paths.getSparrowAtlas(UT + 'spr_plusbomb');
		bomb.scale.set(1.5, 1.5);
		bomb.updateHitbox();
		bomb.antialiasing = false;
		bomb.cameras = [camUndertale];
		bomb.setPosition(x, y);
		bomb.animation.frameIndex = 0;
		bomb.ID = -1; // viva (y solo hace dano si se toca)
		add(bomb);
		bombs.push(bomb);
		return bomb;
	}

	function killSprite(spr:FlxSprite)
	{
		remove(spr, true);
		spr.destroy();
	}

	function spawnCluster(amount:Int, xoff:Float, gap:Float)
		clusters.push({xoff: xoff, gap: gap, y: -100, bombs: [for (i in 0...amount) spawnBomb(-999, -999)]});

	/** undertale_update de song_attack.hx: los racimos bajan 11 px por tic siguiendo la ola del muro izquierdo. */
	function updateClusters()
	{
		var i:Int = clusters.length - 1;
		while (i >= 0)
		{
			var cl:HeatwaveCluster = clusters[i];
			i--;
			cl.y += 11;
			var x:Float = camBones.x + (boneWall != null ? boneEdgeSmooth(cl.y - camBones.y) : 0);
			for (j => bomb in cl.bombs) if (bomb.exists) bomb.setPosition(x + j * (32 + cl.gap) + cl.xoff, cl.y);
			if (cl.y >= FlxG.height + 24)
			{
				clusters.remove(cl);
				for (bomb in cl.bombs) if (bomb.exists)
				{
					bombs.remove(bomb);
					killSprite(bomb);
				}
			}
		}
	}

	function explode(bomb:FlxSprite)
	{
		var blast:FlxSprite = new FlxSprite();
		blast.frames = Paths.getSparrowAtlas(UT + 'spr_plusbomb_coreblast');
		blast.animation.addByPrefix('blast', 'spr_plusbomb_coreblast', 30, false);
		blast.scale.set(1.5, 1.5);
		blast.updateHitbox();
		blast.antialiasing = false;
		blast.cameras = [camUndertale];
		var cross:HeatwaveCrossBlast = new HeatwaveCrossBlast();
		cross.frames = Paths.getSparrowAtlas(UT + 'spr_plusbomb_horblast');
		cross.animation.addByPrefix('blast', 'spr_plusbomb_horblast', 30, false);
		cross.scale.set(1.5, 1.5);
		cross.updateHitbox();
		cross.antialiasing = false;
		cross.cameras = [camUndertale];
		blast.x = cross.x = bomb.x + (bomb.frameWidth / 2 - blast.frameWidth / 2);
		blast.y = cross.y = bomb.y + (bomb.frameHeight / 2 - blast.frameHeight / 2);
		add(blast);
		add(cross);
		var id:Int = nextDamagerID++;
		var v:HeatwaveDamager = newDamager(id, BOMB_BLAST_DAMAGE);
		v.x = blast.x;
		v.y = blast.y - FlxG.height;
		v.w = blast.frameWidth;
		v.h = blast.frameHeight + FlxG.height * 2;
		var h:HeatwaveDamager = newDamager(id, BOMB_BLAST_DAMAGE);
		h.x = blast.x - FlxG.width;
		h.y = blast.y;
		h.w = blast.frameWidth + FlxG.width * 2;
		h.h = blast.frameHeight;
		blast.animation.finishCallback = function(_)
		{
			removeDamagers(id);
			killSprite(blast);
		};
		cross.animation.finishCallback = function(_) killSprite(cross);
		blast.animation.play('blast');
		cross.animation.play('blast');
		sndPreBomb.stop(); // en pausa lo revivia lo que reanude los sonidos
		sndBomb.play(true);
		shakeIntensity = 4;
	}

	// ------------------------------------------------------------------ disparos del alma amarilla
	function updateBullets()
	{
		bulletCooldown -= TICK;
		if (soulMode == SOUL_YELLOW && justPressedShot && bulletCooldown <= 0)
		{
			shoot();
			bulletCooldown = BULLET_COOLDOWN;
		}
		var live:Array<FlxSprite> = [for (bomb in bombs) if (bomb.ID < 0) bomb];
		var i:Int = 0;
		while (i < bullets.length)
		{
			var bullet:HeatwaveBullet = bullets[i];
			if (bullet.y < -100)
			{
				bullets.splice(i, 1);
				killSprite(bullet);
				continue;
			}
			bullet.ticks++;
			bullet.y -= (BULLET_SPEED + 0.2 * bullet.ticks) * 1.6;
			bullet.scale.y = 1.6 + 0.34 * bullet.ticks;
			for (bomb in live)
			{
				if (Math.abs(bullet.x - bomb.x) > 100 || Math.abs(bullet.y - bomb.y) > 100) continue;
				if (bullet.x + bullet.width > bomb.x && bullet.x < bomb.x + bomb.width && bullet.y + bullet.height > bomb.y
					&& bullet.y < bomb.y + bomb.height)
				{
					bomb.ID = 0; // cuenta atras
					if (!play.isDead) sndPreBomb.play(true); // el golpe que mata abre el game over a mitad del tic: que no quede el aviso en bucle
					break;
				}
			}
			i++;
		}
		// cuenta atras de las bombas tocadas: 5 tics parpadeando y explotan
		i = 0;
		while (i < bombs.length)
		{
			var bomb:FlxSprite = bombs[i];
			if (bomb.ID >= 0)
			{
				bomb.animation.frameIndex = bomb.ID % 2;
				if (bomb.ID >= 5)
				{
					explode(bomb);
					bombs.splice(i, 1);
					killSprite(bomb);
					continue;
				}
				bomb.ID++;
			}
			i++;
		}
	}

	function shoot()
	{
		var bullet:HeatwaveBullet = new HeatwaveBullet();
		bullet.frames = Paths.getSparrowAtlas(UT + 'spr_yellowbullet_pl');
		bullet.animation.addByPrefix('shot', 'spr_yellowbullet_pl', 20, false);
		bullet.scale.set(1.6, 1.6);
		bullet.updateHitbox();
		bullet.antialiasing = false;
		bullet.cameras = [camUndertale];
		bullet.x = soulX + (8 - bullet.width / 2);
		bullet.y = (soulY - bullet.height) + (soulSprite.height - 16) + BULLET_SPEED * 0.75;
		insert(members.indexOf(soulSprite), bullet);
		bullets.push(bullet);
		bullet.animation.play('shot', true);
		sndHeartShot.play(true);
	}

	// ------------------------------------------------------------------ Gaster Blasters (de la decompilacion de Undertale)
	function spawnBlaster(x:Float, y:Float, rot:Float, scale:Float, stay:Int)
	{
		var sprite:FlxSprite = new HeatwaveBlasterSprite();
		sprite.frames = Paths.getSparrowAtlas(UT + 'spr_gasterblaster');
		sprite.scale.set(1.6 * scale, 1.6 * scale);
		sprite.updateHitbox();
		sprite.antialiasing = false;
		sprite.cameras = [camUndertale];
		sprite.animation.frameIndex = 0;
		sprite.angle = -rot;
		// entra desde fuera de la pantalla, por el lado de su sitio
		sprite.x = x > FlxG.width / 2 ? FlxG.width + sprite.frameWidth + FlxG.random.float(10, 100) : -sprite.frameWidth - FlxG.random.float(10, 100);
		sprite.y = y > FlxG.height / 2 ? FlxG.height + sprite.frameHeight + FlxG.random.float(7, 70) : -sprite.frameHeight - FlxG.random.float(7, 70);
		var line:HeatwaveBeam = new HeatwaveBeam();
		line.makeGraphic(1, 1, FlxColor.WHITE);
		line.antialiasing = false;
		line.cameras = [camUndertale];
		line.visible = false;
		add(sprite);
		add(line);
		blasters.push({phase: 0, bbsiner: 0, bt: 0, stay: stay, idealX: x, idealY: y, idealRot: rot, sprite: sprite, line: line,
			id: nextDamagerID++, damager: null});
		sndSegaPower.play(true);
	}

	function updateBlasters()
	{
		var k:Int = blasters.length - 1;
		var list:Array<HeatwaveBlaster> = blasters.copy();
		for (bl in list)
		{
			var s:FlxSprite = bl.sprite;
			switch (bl.phase)
			{
				case 0:
					s.x += Math.floor((bl.idealX - s.x) / 3);
					s.y += Math.floor((bl.idealY - s.y) / 3);
					if (s.x < bl.idealX) s.x += 1;
					if (s.y < bl.idealY) s.y += 1;
					if (s.x > bl.idealX) s.x -= 1;
					if (s.y > bl.idealY) s.y -= 1;
					if (Math.abs(s.x - bl.idealX) < 3) s.x = bl.idealX;
					if (Math.abs(s.y - bl.idealY) < 3) s.y = bl.idealY;
					s.angle += Math.floor((bl.idealRot - s.angle) / 3);
					if (s.angle < bl.idealRot) s.angle += 1;
					if (s.angle > bl.idealRot) s.angle -= 1;
					if (Math.abs(s.angle - bl.idealRot) < 3) s.angle = bl.idealRot;
					if (Math.abs(s.x - bl.idealX) < 0.1 && Math.abs(s.y - bl.idealY) < 0.1 && Math.abs(bl.idealRot - s.angle) < 0.01)
						bl.phase = 4;
				case 4 | 5:
					bl.phase++;
				case 6:
					bl.phase++;
					s.animation.frameIndex++;
				case 7:
					var flip:Bool = bl.idealX > FlxG.width / 2;
					var line:HeatwaveBeam = bl.line;
					line.flipX = flip;
					if (!line.visible)
					{
						sndRainbowBeam.play(true);
						shakeIntensity += 5 * 1.6;
					}
					line.visible = true;
					bl.bbsiner++;
					var f:Int = s.animation.frameIndex;
					s.animation.frameIndex = f == 4 ? 5 : (f == 5 ? 4 : f + 1);
					if (bl.bbsiner < 4)
					{
						bl.bt += Math.floor((35 * s.scale.x) / 4);
						s.x -= (1.5 * 1.2 * (bl.bt / 4)) * (flip ? -1 : 1);
					}
					else s.x -= 4.5 * 1.4 * (bl.bt / 6) * (flip ? -1 : 1);
					if (bl.bbsiner > 5 + bl.stay)
					{
						bl.bt *= 0.8;
						s.alpha -= 0.1 * 0.65;
						line.alpha -= 0.1 * 0.65;
						if (line.alpha <= 0)
						{
							blasters.remove(bl);
							removeDamagers(bl.id);
							killSprite(s);
							killSprite(line);
							continue;
						}
					}
					line.x = flip ? 0 : s.x + 135;
					line.y = s.y + s.height / 2 - line.scale.y / 2 + (s.animation.frameIndex == 4 ? -2 : 0);
					line.scale.x = flip ? s.x : FlxG.width - line.x;
					line.scale.y = bl.bt + Math.sin(bl.bbsiner / 1.5) / 4;
					line.updateHitbox();
					if (bl.damager == null) bl.damager = newDamager(bl.id, BLASTER_DAMAGE);
					bl.damager.x = line.x - FlxG.width;
					bl.damager.y = line.y;
					bl.damager.w = line.scale.x + FlxG.width * 2;
					bl.damager.h = line.scale.y;
			}
		}
	}

	// ------------------------------------------------------------------ pausa, game over y fin
	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (Std.isOfType(SubState, GameOverSubstate))
		{
			cancelBlasters = true;
			if (bombTimer != null) bombTimer.cancel();
			if (blasterTimer != null) blasterTimer.cancel();
			for (sound in [sndPreBomb, sndSegaPower, sndRainbowBeam]) sound.stop();
		}
		else
		{
			preBombWasPaused = !sndPreBomb.playing;
			sndPreBomb.pause();
		}
		if (ghostForced) ClientPrefs.data.ghostTapping = oldGhost; // las opciones de la pausa ven la de verdad
	}

	override function closeSubState()
	{
		super.closeSubState();
		if (!preBombWasPaused) sndPreBomb.resume();
		if (ghostForced) ClientPrefs.data.ghostTapping = true;
	}

	override function destroy()
	{
		ClientPrefs.data.ghostTapping = oldGhost;
		if (sndPreBomb != null) sndPreBomb.stop();
		camHUD.bgColor = FlxColor.TRANSPARENT;
		super.destroy();
	}
}

typedef HeatwaveDamager =
{
	var id:Int;
	var damage:Float;
	var x:Float;
	var y:Float;
	var w:Float;
	var h:Float;
}

typedef HeatwaveCluster =
{
	var xoff:Float;
	var gap:Float;
	var y:Float;
	var bombs:Array<FlxSprite>;
}

typedef HeatwaveBlaster =
{
	var phase:Int;
	var bbsiner:Int;
	var bt:Float;
	var stay:Int;
	var idealX:Float;
	var idealY:Float;
	var idealRot:Float;
	var sprite:FlxSprite;
	var line:HeatwaveBeam;
	var id:Int;
	var damager:Null<HeatwaveDamager>;
}

/** Disparo del alma amarilla: cuenta los tics (bullet.health en el mod). */
class HeatwaveBullet extends FlxSprite
{
	public var ticks:Int = 0;
}

/** DialogueBoxBG del mod: rectangulo blanco de bWidth x bHeight y dentro uno negro con `border` px de borde. */
class HeatwaveBattleBox extends FlxSprite
{
	public var bWidth:Float;
	public var bHeight:Float;
	public var border:Float;

	public function new(w:Float, h:Float, border:Float)
	{
		super();
		makeGraphic(1, 1, FlxColor.WHITE);
		bWidth = w;
		bHeight = h;
		this.border = border;
		antialiasing = false;
	}

	override function draw()
	{
		var ox:Float = x;
		var oy:Float = y;
		color = FlxColor.WHITE;
		scale.set(bWidth, bHeight);
		updateHitbox();
		super.draw();
		color = FlxColor.BLACK;
		scale.set(bWidth - border * 2, bHeight - border * 2);
		updateHitbox();
		x = ox + border;
		y = oy + border;
		super.draw();
		x = ox;
		y = oy;
		color = FlxColor.WHITE;
	}
}

/** spr_s_bonewall_wide: filas de huesos a los dos lados de la caja que suben y ondulan (onDraw de spawn_bonewalls). */
class HeatwaveBoneWall extends FlxSprite
{
	var stage:HeatwaveStage;
	var box:HeatwaveBattleBox;

	public function new(stage:HeatwaveStage, box:HeatwaveBattleBox)
	{
		super();
		this.stage = stage;
		this.box = box;
		loadGraphic(Paths.image('dustin/undertale/spr_s_bonewall_wide'));
		scale.set(1.5, 1.5);
		updateHitbox();
		antialiasing = false;
	}

	override function draw()
	{
		var t:Float = stage.boneScrollTimer;
		var leftX:Float = -width + FlxMath.lerp(-30, 60, stage.boneAppearLeft);
		var rightX:Float = box.bWidth - FlxMath.lerp(-30, 60, stage.boneAppearRight);
		var startY:Float = -height - (t * 40) % (height + 10);
		var rows:Int = Math.ceil(box.bHeight / (height + 10)) + 2;
		for (i in 0...rows)
		{
			var drawY:Float = startY + i * (height + 10);
			var wave:Float = Math.sin(drawY / 30 + t * 2) * 1 + Math.sin(drawY / 80 - t * 1.5) * 25;
			y = drawY;
			x = leftX + wave;
			super.draw();
			x = rightX + wave;
			super.draw();
		}
	}
}

/** spr_plusbomb_horblast: la cruz de la explosion repetida hasta los bordes de la pantalla (no en el centro). */
class HeatwaveCrossBlast extends FlxSprite
{
	override function draw()
	{
		var ox:Float = x;
		var oy:Float = y;
		centerOrigin();
		for (i in 0...Math.ceil(x / width))
		{
			x -= width;
			super.draw();
		}
		x = ox;
		y = oy;
		for (i in 0...Math.ceil((FlxG.width - (x + width)) / width))
		{
			x += width;
			super.draw();
		}
		x = ox;
		y = oy;
		angle += 90;
		for (i in 0...Math.ceil(y / height))
		{
			y -= height;
			super.draw();
		}
		x = ox;
		y = oy;
		for (i in 0...Math.ceil((FlxG.height - (y + height)) / height))
		{
			y += height;
			super.draw();
		}
		x = ox;
		y = oy;
		angle -= 90;
	}
}

/** onDraw del Gaster Blaster del mod: centra el origen en el fotograma de cada momento (miden entre 38 y 43 px de ancho). */
class HeatwaveBlasterSprite extends FlxSprite
{
	override function draw()
	{
		centerOrigin();
		super.draw();
	}
}

/** El rayo del Gaster Blaster: el rectangulo entero (18 px adelantado) y dos barras de 9 px mas finas en la boca. */
class HeatwaveBeam extends FlxSprite
{
	override function draw()
	{
		var ox:Float = x;
		var oy:Float = y;
		var osx:Float = scale.x;
		var osy:Float = scale.y;
		var dir:Float = flipX ? -1 : 1;
		x += 18 * dir;
		super.draw();
		scale.y *= 0.8;
		scale.x = 9;
		updateHitbox();
		if (flipX) x += osx - scale.x;
		x -= 9 * dir;
		y = oy + osy / 2 - scale.y / 2;
		super.draw();
		scale.y *= 0.8;
		scale.x = 9;
		updateHitbox();
		x -= 9 * dir;
		y = oy + osy / 2 - scale.y / 2;
		super.draw();
		scale.set(osx, osy);
		x = ox;
		y = oy;
		updateHitbox();
	}
}
