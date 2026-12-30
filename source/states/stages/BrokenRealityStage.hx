package states.stages;

import flixel.FlxBasic;
import flixel.addons.effects.FlxTrail;
import flixel.util.FlxGradient;
import objects.Character;
import objects.HoldToSkip;
import objects.Note;
import objects.StrumNote;
import openfl.display.BlendMode;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.ExtraSingers;
import states.stages.objects.ExtraSingers.ExtraSingerNote;

typedef BRFrameLock =
{
	var sprite:Character;
	var x:Float;
	var y:Float;
	var anim:String;
}

/**
 * Broken Reality (Friday Night Dustin'), escenario "hall" (data/stages/hall.xml + hall.hx, songs/broken-reality/scripts/
 * song_attacking.hx, song_events.hx y song_mechanics.hx, data/scripts/mechanics/strumDirectionChange.hx y HealthDrain.hx
 * y data/characters/bf_itsover.hx del mod; 17/11/2026). BF (strumline 1, flechas a la IZQUIERDA) contra Sans (0, a la
 * derecha, con su propia velocidad 3 aunque la cancion cambie la suya); Papyrus fantasma (strumline 3, oculta) canta
 * solo cerca de Sans; la GF de Codename (2) es invisible: solo un punto de camara con zoom 0.2. 7,6 minutos.
 *
 * Mecanicas (todas con la tecla de esquivar, ESPACIO):
 *  - Ataques (song_attacking.hx, 23 "doAttack"): sale la barra de Undertale sobre la de vida y un cursor la cruza; se
 *    pulsa cuando pasa por el centro: PERFECT (|x| <= 5,47 % del ancho), GOOD (19 %), BAD (39 %) curan 0.63 / 0.45 /
 *    0.24 (x max(1, drenaje x 0.47)); si no, MISS. BF ataca: se teletransporta junto a Sans (fotogramas de su
 *    animacion "attack"), la camara salta, shaders y sonidos. El cursor aparece 0,4 s despues del "doAttack" y cruza
 *    la barra en 0,8-1,02 s (velocidad al azar). Con botplay ataca solo (PERFECT) salvo que se pulse la tecla en ese
 *    ataque (asi el probador puede fallar a proposito con -press).
 *  - Drenaje (HealthDrain.hx): cada nota de Sans (y de Papyrus) suma 0,12 s de drenaje; mientras dura, la vida baja
 *    0.05 x drenaje por segundo (x0.65 si ya acertaste un ataque) mientras quede al menos 0.15.
 *  - Flechas que cambian de sentido (strumDirectionChange.hx, "goDownScroll"/"goUpScroll"): las de BF bajan (o suben)
 *    con su transicion (las notas se aplastan contra la flecha y salen por el otro lado), se tinen de azul un rato, el
 *    HUD se va arriba (o abajo) y las flechas tiemblan al llegar. "goLeftScroll" no existe en el mod: no hace nada.
 *
 * Pasos (120 BPM hasta 16 s, luego 180): 176 rotulo; 1664-3311 (152-289 s) Papyrus flota a 24 fps con estelas, todo
 * en rojo; 2669-3005 su cabeza orbita separada del cuerpo; 4064-4672 (352-403 s) seccion de las almas sin escenario;
 * cineHit (405-415 s): 8 imagenes a pantalla completa. Reflejos en el suelo de Sans y BF (copias volteadas).
 * Video de entrada (0 s, se salta manteniendo ESPACIO o el clic 2 s: la cancion salta a 32,9 s) y "let's go" (74 s).
 */
@:access(states.PlayState)
@:access(flixel.FlxCamera)
class BrokenRealityStage extends DustinStage
{
	static inline final PATH:String = 'broken-reality/hall/';
	static inline final SANS:String = 'broken-reality-sans';
	static inline final SANS_ALT:String = 'broken-reality-sans-alt';
	static inline final BF:String = 'broken-reality-bf';
	static inline final PAPS:String = 'broken-reality-phantom-paps';
	static inline final SKIP_TO:Float = 32901;
	/** Fotograma global 94 del atlas de bf_itsover = fotograma 0 de "attack" (indices 12..69): los efectos van por curFrame. */
	static inline final DAD_X:Float = 5170;
	static inline final DAD_Y:Float = 2700;
	static inline final BF_X:Float = 1400;
	static inline final BF_Y:Float = 2630;
	static inline final CAM_X:Float = 1828;
	static inline final CAM_Y:Float = 3061;
	static inline final GREEN_FRAC:Float = 0.0547;
	static inline final YELLOW_FRAC:Float = 0.1898;
	static inline final RED_FRAC:Float = 0.3942;
	static inline final TICK:Float = 1 / 30;
	static final CINE:Array<String> = ['pico', 'gf', 'sans', 'paps', 'undyne', 'mettaton', 'dt_extractor', 'flowey'];

	var sprites:Map<String, FlxSprite>;
	var redGradient:FlxSprite;
	var flickerSprite:FlxSprite;
	var flickerTime:Float;
	var lastStep:Int;
	var timer:Float;
	var hiddenCams:Array<FlxCamera>;

	// shaders (hall.hx y song_attacking.hx)
	var colorShader:ErrorHandledRuntimeShader;
	var lightShader:ErrorHandledRuntimeShader;
	var vig:ErrorHandledRuntimeShader;
	var dust:ErrorHandledRuntimeShader;
	var bloomNew:ErrorHandledRuntimeShader;
	var chromWarp:ErrorHandledRuntimeShader;
	var warp:ErrorHandledRuntimeShader;
	var impact:ErrorHandledRuntimeShader;
	var dustTick:Float;
	var dustTime:Float;
	var colorsForced:Bool;
	var forcedColors:Array<Float>;
	var lightColor:Array<Float>;
	var archivedBar:Array<FlxColor>;
	var dadBarColor:FlxColor;

	// reflejos en el suelo
	var dadClone:FlxSprite;
	var dadCloneChar:String;
	var bfClone:FlxSprite;
	var bfCloneChar:String;

	// Papyrus (song_events.hx)
	var papsBody:Character;
	var papsGhost:Character;
	var locks:Array<BRFrameLock>;
	var dadLock:BRFrameLock;
	var headLock:BRFrameLock;
	var circularMotion:Bool;
	var orbitTime:Float;
	var bodyStartX:Float;
	var bodyStartY:Float;
	/** bodyStartX/Y ya son el sitio real de Papyrus (paso 1664) y no los (5000, 5000) de antes. Sin valor inicial: create() lo pone. */
	var bodyStartSet:Bool;
	var trails:Array<FlxTrail>;
	var imageCine:Int;

	// ataques (song_attacking.hx)
	var target:FlxSprite;
	var targetChoice:FlxSprite;
	var targetText:FlxText;
	var inAttack:Bool;
	var attackerSpeed:Float;
	var targetFlip:Int;
	var targetX:Float;
	var choiceState:Int;
	var choiceVisible:Bool;
	var disappearFrames:Int;
	var desiredScale:Float;
	var targetY:Float;
	var desiredY:Float;
	var attackTick:Float;
	var justPressedZ:Bool;
	/** En este ataque se pulso la tecla a mano: el botplay no ataca solo. */
	var manualAttack:Bool;
	/** Cat Ears: cuando toca cada ataque (ms); la barra y su sonido salen medio segundo antes. */
	var earsTimes:Array<Float>;
	#if debug
	static var noDodge:Bool = Sys.args().contains('-nododge');
	#else
	static inline final noDodge:Bool = false;
	#end
	var lastAttackFrame:Int;
	var stealCamera:Bool;
	var camOffX:Float;
	var camOffY:Float;
	var zoomTimes:Float;
	var zoomSpeeds:Float;
	var controlDad:Bool;
	var desiredDadX:Float;
	var desiredDadY:Float;
	var attackLock:Bool;
	var didDamage:Bool;
	var barTween:FlxTween;

	// drenaje (HealthDrain.hx)
	var drainTimer:Float;
	var drainEnabled:Bool;
	var drainAmount:Float;
	var ghostNotes:Array<ExtraSingerNote>;
	var ghostNext:Int;

	// flechas que cambian de sentido (strumDirectionChange.hx)
	var negMultY:Float;
	var desiredMultY:Float;
	var strumShift:Float;
	var strumTarget:Float;
	var turned:Bool = false; // las flechas estan (o van) al otro lado
	var negTween:FlxTween;
	var shiftTween:FlxTween;
	var shakeTween:FlxTween;
	var shakeX:Float;
	var shakeY:Float;
	var shakePosX:Float;
	var shakePosY:Float;
	var shakeTick:Float;
	var hudY:Float;
	var hudOffY:Float;
	var hudTween:FlxTween;
	var pluey:Float;
	var doingPlu:Bool;
	var hudFlashTween:FlxTween;
	var homeX:Array<Float>;
	var homeY:Array<Float>;
	var awayY:Array<Float>;

	// video de entrada que se puede saltar
	var skipper:HoldToSkip;
	var skipShown:Bool;
	var skipDone:Bool;

	override function create()
	{
		super.create();
		playerLine = 1; // BF, a la izquierda
		opponentLine = 0; // Sans, a la derecha
		cameraTarget = 1;
		lastStep = -1;
		replaySteps = true;
		timer = FlxG.random.float(100, 1000);
		flickerTime = 0;
		hiddenCams = [];
		dustTick = dustTime = 0;
		colorsForced = false;
		forcedColors = [-1, -1, -1, -1];
		lightColor = [255, 241, 255];
		archivedBar = null;
		locks = [];
		dadLock = headLock = null;
		circularMotion = false;
		orbitTime = 0;
		// dadBody.start del mod: (5000, 5000) hasta el paso 1664 (la camara de Papyrus se compensa desde ahi)
		bodyStartX = bodyStartY = 5000;
		bodyStartSet = false;
		trails = [];
		imageCine = 0;
		earsTimes = [];
		inAttack = choiceVisible = justPressedZ = manualAttack = stealCamera = attackLock = didDamage = false;
		attackerSpeed = 1;
		targetFlip = -1;
		targetX = 0;
		choiceState = -1;
		disappearFrames = 26;
		desiredScale = 0;
		targetY = desiredY = 15;
		attackTick = 0;
		lastAttackFrame = -1;
		camOffX = -90;
		camOffY = 213;
		zoomTimes = zoomSpeeds = 1;
		controlDad = true;
		desiredDadX = DAD_X;
		desiredDadY = DAD_Y;
		drainTimer = 0;
		drainEnabled = true;
		drainAmount = 1.2;
		ghostNext = 0;
		negMultY = desiredMultY = 1;
		strumShift = strumTarget = 0;
		turned = false;
		shakeX = shakeY = shakePosX = shakePosY = shakeTick = 0;
		hudY = 564;
		hudOffY = 0;
		pluey = 0;
		doingPlu = false;
		skipShown = skipDone = false;
		vals = ['chrom' => 0.0, 'warp' => 0.0, 'impact' => -1.0, 'light' => 1.0, 'dust' => 10.0, 'bnBright' => 1.78, 'bnSize' => 20.0];

		// hall.xml: lo de detras de los personajes
		sprites = new Map();
		addSprite('back', 'back', 2133, 1201, 2.5, 0.8, 1, 1.01);
		var ground:FlxSprite = addSprite('ground', 'ground', 0, 0);
		ground.color = 0xFFB7ACE4;
	}

	function addSprite(tag:String, image:String, x:Float, y:Float, scale:Float = 1, scrollX:Float = 1, scrollY:Float = 1, ?zoomFactor:Float):FlxSprite
	{
		var spr:FlxSprite = stageSprite(PATH + image, x, y, scale, scrollX, scrollY, null, zoomFactor);
		sprites.set(tag, spr);
		add(spr);
		return spr;
	}

	override function buildStageShaders()
	{
		colorShader = makeShader('dustin-forceColor');
		if (colorShader != null)
		{
			colorShader.setBool('forceColors', false);
			colorShader.setFloatArray('colors', [-1, -1, -1, -1]);
		}
		bloomNew = makeShader('dustin-bloom_new', ['size' => 20.0, 'brightness' => 1.78, 'directions' => 16.0, 'threshold' => 0.75]);
		if (bloomNew != null) bloomNew.setInt('quality', 5);
		vig = makeShader('dustin-vig', ['amount' => 0.45, 'radius' => 0.8, 'softness' => 0.4]);
		lightShader = makeShader('dustin-light_preprocess', ['threshold' => 0.5, 'time' => 0.0, 'bright' => 1.0]);
		if (lightShader != null) lightShader.setFloatArray('lightcol', lightColor);
		dust = makeShader('dustin-dust', ['time' => 0.0, 'OPACITY' => 1.0, 'DEPTH' => 0.9, 'WIDTH' => 0.01, 'SPEED' => 0.3, 'BRIGHT' => 10.0,
			'Wzoom' => 1.0, 'cameraZoom' => camGame.zoom]);
		if (dust != null)
		{
			dust.setBool('flipY', true);
			dust.setBool('pixely', false);
			dust.setFloatArray('cameraPosition', [camGame.scroll.x, camGame.scroll.y]);
			dust.setFloatArray('res', [FlxG.width, FlxG.height]);
			dust.setInt('LAYERS', 10);
			dust.setInt('STARTING_LAYERS', 4);
		}
		chromWarp = makeShader('dustin-chromaticWarp', ['distortion' => 0.0]);
		warp = makeShader('dustin-warp', ['distortion' => 0.0]);
		impact = makeShader('dustin-impact_frames', ['threshold' => -1.0]);
	}

	override function createPost()
	{
		play.attackHits = 0; // los ataques fallados (mision 'dodge')
		super.createPost();
		autoTitleCard = false; // sale en el paso 176
		for (event in play.eventNotes)
			if (event.event == 'CNE HScript Call' && event.value1.indexOf('doAttack') >= 0) earsTimes.push(event.strumTime);
		hud.titleFadesHealth = false; // doHealthbarFade = false
		hud.setReverse(true);
		hud.hurtColor = 0xFFFF0000;
		hud.setHurtTint(1, 0, 0);
		hudZoomMult = 0.965;
		camMoveOffset = 22;
		play.cameraSpeed = 0.03 / 0.04;
		dadBarColor = hud.barColor(0);

		// lo de delante de los personajes: degradado rojo, luz (con su shader de rayos; sin shaders, fuera), columnas e
		// imagenes "cine" a pantalla completa
		redGradient = FlxGradient.createGradientFlxSprite(1, 520, [0x00000000, 0xA0510F0F, 0xA0510F0F, 0xC4650E0E, 0xA9FF0000, 0xFFFF0000,
			0xFFFF0000, 0xFFFF0000, 0xFFFF0000], 1, -90, true);
		redGradient.scale.x = FlxG.width;
		redGradient.updateHitbox();
		redGradient.scale.set(9000, 8);
		redGradient.flipY = true;
		redGradient.updateHitbox();
		redGradient.setPosition(DAD_X - 4900, DAD_Y - 1000);
		redGradient.blend = BlendMode.ADD;
		redGradient.color = 0xFF7A0B0B;
		redGradient.alpha = 0;
		add(redGradient);
		if (lightShader != null)
		{
			var light:FlxSprite = addSprite('light', 'light', 0, 0);
			light.shader = lightShader;
		}
		for (tag in ['fg_left', 'fg_right'])
		{
			var fg:FlxSprite = addSprite(tag, 'fg_split', tag == 'fg_left' ? 831 : 5796, 800, 1.67, 2, 1);
			fg.color = 0xFFB7ACE4;
		}
		for (i => name in CINE)
		{
			var cine:FlxSprite = addSprite('cine' + (i + 1), 'cine_' + name, 0, 0, 1, 0, 0, 0);
			cine.alpha = 0;
		}
		sprites.get('back').shader = colorShader;

		// Papyrus fantasma (strumline 3): detras de Sans, invisible hasta el paso 976; su cuerpo separado (paso 2669)
		papsGhost = lineChars.get(3);
		if (papsGhost != null)
		{
			remove(papsGhost, true);
			insert(members.indexOf(dadGroup), papsGhost);
			papsGhost.alpha = 0;
		}
		papsBody = new Character(0, 0, PAPS + '-body');
		setCn(papsBody, cnX(dad) - 50, cnY(dad));
		papsBody.scale.set(1.3, 1.3);
		papsBody.visible = false;
		insert(members.indexOf(dadGroup), papsBody);
		ghostNotes = ExtraSingers.load(songName).get('line3');
		if (ghostNotes == null) ghostNotes = [];

		// los colores forzados (forceColor) en Sans y BF y sus reflejos
		for (group in [dadGroup, boyfriendGroup])
			for (spr in group.members)
			{
				var char:Character = Std.downcast(spr, Character);
				if (char != null && [SANS, SANS_ALT, BF].contains(char.curCharacter)) char.shader = colorShader;
			}
		createDadClone();
		createBFClone();

		createAttackHUD();
		createSkipPrompt();
		if (ClientPrefs.data.flashing)
		{
			flickerSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
			flickerSprite.scrollFactor.set();
			flickerSprite.alpha = 0;
			flickerSprite.cameras = [overlayCam];
			add(flickerSprite);
		}

		// strumDirectionChange.hx: las flechas de BF (sitio de arriba y de abajo, por el centro)
		homeX = [];
		homeY = [];
		awayY = [];
		for (strum in play.playerStrums.members)
		{
			var cy:Float = strum.y + strum.height / 2;
			homeX.push(strum.x + strum.width / 2);
			homeY.push(cy);
			awayY.push(FlxG.height - cy); // en espejo
		}

		// hall.hx: todo tapado de negro hasta el primer evento
		screenCoverer([false, FlxColor.BLACK, 1, 4, 'linear', 'In', 'camHUD', 'front']);
		applyFilters();
	}

	// ------------------------------------------------------------------ utilidades
	/** Posicion "de Codename" (la del hueco, sin el x/y del JSON del personaje). */
	inline function cnX(c:Character):Float
		return c.x - c.positionArray[0];

	inline function cnY(c:Character):Float
		return c.y - c.positionArray[1];

	inline function setCn(c:Character, x:Float, y:Float)
		c.setPosition(x + c.positionArray[0], y + c.positionArray[1]);

	inline function setFollowLerp(value:Float)
		play.cameraSpeed = value / 0.04;

	function sound(name:String, volume:Float, pitch:Float = 1)
	{
		var snd:FlxSound = FlxG.sound.play(Paths.sound('dustin/undertale/' + name), volume);
		if (snd != null && pitch != 1) snd.pitch = pitch;
	}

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
		for (cam in hiddenCams)
		{
			if (cam == camGame && videoPlaying) camWasVisible = true; // la escena vuelve cuando acabe el video que hay puesto
			else cam.visible = true;
		}
		hiddenCams = [];
	}

	// ------------------------------------------------------------------ shaders
	function applyFilters()
	{
		var bloomOn:Bool = bloom != null && fxValues.get('bloom') > 1.0005;
		var satOn:Bool = saturation != null && Math.abs(fxValues.get('saturation') - 1) > 0.0005;
		var game:Array<ErrorHandledRuntimeShader> = [];
		if (bloomOn) game.push(bloom);
		if (satOn) game.push(saturation);
		game.push(vignette);
		game.push(vig);
		if (val('dust') > 0) game.push(dust);
		if (val('impact') > -0.5) game.push(impact);
		if (Math.abs(val('warp')) > 0.0005) game.push(warp);
		if (Math.abs(val('chrom')) > 0.0005) game.push(chromWarp);
		if (val('bnBright') > 0 && val('bnSize') > 0) game.push(bloomNew);
		setFiltersIfChanged(camGame, game);
		var hudList:Array<ErrorHandledRuntimeShader> = [];
		if (bloomOn) hudList.push(bloom);
		if (satOn) hudList.push(saturation);
		hudList.push(vig);
		setFiltersIfChanged(camHUD, hudList);
	}

	override function refreshFilters()
		applyFilters();

	function pushUniforms(elapsed:Float)
	{
		if (lightShader != null)
		{
			lightShader.setFloat('time', timer);
			lightShader.setFloat('bright', val('light'));
			lightShader.setFloatArray('lightcol', lightColor);
		}
		if (dust != null)
		{
			// hall.hx: el tiempo del polvo avanza a 30 fps
			dustTick += elapsed;
			if (dustTick > TICK)
			{
				dustTick = 0;
				dustTime = timer * 0.7;
			}
			dust.setFloat('time', dustTime);
			dust.setFloat('BRIGHT', val('dust'));
			dust.setFloat('cameraZoom', camGame.zoom);
			dust.setFloatArray('cameraPosition', [camGame.scroll.x, camGame.scroll.y]);
			dust.setFloat('Wzoom', Math.max(0.9, 1 / (FlxG.stage.window.width / FlxG.width)));
		}
		if (chromWarp != null) chromWarp.setFloat('distortion', val('chrom'));
		if (warp != null) warp.setFloat('distortion', val('warp'));
		if (impact != null) impact.setFloat('threshold', val('impact'));
		if (bloomNew != null)
		{
			bloomNew.setFloat('brightness', val('bnBright'));
			bloomNew.setFloat('size', val('bnSize'));
		}
	}

	/** changeColors de hall.hx: fuerza canales (-1 = deja el canal) en el escenario, Sans, BF, sus reflejos y la luz. */
	function changeColors(r:Float, g:Float, b:Float, a:Float)
	{
		if (!colorsForced) archivedBar = [hud.barColor(0), hud.barColor(1)];
		colorsForced = true;
		for (side in 0...2)
		{
			var c:FlxColor = archivedBar[side];
			if (r != -1) c.red = Std.int(FlxMath.bound(r, 0, 255));
			if (g != -1) c.green = Std.int(FlxMath.bound(g, 0, 255));
			if (b != -1) c.blue = Std.int(FlxMath.bound(b, 0, 255));
			hud.setBarColor(side, c);
		}
		forcedColors = [r, g, b, a];
		if (colorShader != null)
		{
			colorShader.setBool('forceColors', true);
			colorShader.setFloatArray('colors', forcedColors);
		}
		for (tag in ['ground', 'fg_left', 'fg_right']) sprites.get(tag).shader = colorShader;
		lightColor = [(r == -1 ? 1 : r) * 255, (g == -1 ? 1 : g) * 255, (b == -1 ? 1 : b) * 255];
	}

	function resetColors()
	{
		colorsForced = false;
		if (archivedBar != null)
			for (side in 0...2) hud.setBarColor(side, archivedBar[side]);
		if (colorShader != null)
		{
			colorShader.setBool('forceColors', false);
			colorShader.setFloatArray('colors', [-1, -1, -1, -1]);
		}
		for (tag in ['ground', 'fg_left', 'fg_right']) sprites.get(tag).shader = null;
		lightColor = [255, 241, 255];
	}

	// ------------------------------------------------------------------ reflejos
	function makeClone(char:Character, behind:FlxBasic):FlxSprite
	{
		var clone:FlxSprite = new FlxSprite();
		clone.frames = char.frames;
		clone.flipY = true;
		clone.alpha = 0.3;
		clone.antialiasing = char.antialiasing;
		clone.shader = colorShader;
		insert(members.indexOf(behind), clone);
		return clone;
	}

	/** createDadClone de hall.hx: copia de Sans volteada 670 px mas abajo (en el suelo pulido). */
	function createDadClone()
	{
		if (dadClone != null)
		{
			remove(dadClone, true);
			dadClone.destroy();
		}
		dadClone = makeClone(dad, dadGroup);
		dadCloneChar = dad.curCharacter;
		dad.shader = colorShader;
	}

	/** createBFClone de hall.hx: el reflejo de BF se queda en el suelo (y = 2630 + 620) aunque BF salte. */
	function createBFClone()
	{
		if (bfClone != null)
		{
			remove(bfClone, true);
			bfClone.destroy();
		}
		bfClone = makeClone(boyfriend, boyfriendGroup);
		bfCloneChar = boyfriend.curCharacter;
		boyfriend.shader = colorShader;
	}

	function syncClone(clone:FlxSprite, char:Character, cloneChar:String, y:Float, offsetYMult:Float)
	{
		if (clone == null || !clone.visible) return;
		// solo mientras el personaje es el mismo del que se hizo la copia (comparten fotogramas)
		var same:Bool = char.curCharacter == cloneChar && char.frame != null;
		clone.alpha = same ? 0.3 * char.alpha : 0;
		if (!same) return;
		clone.frame = char.frame;
		clone.scale.copyFrom(char.scale);
		clone.origin.copyFrom(char.origin);
		clone.flipX = char.flipX;
		clone.offset.set(char.offset.x, char.offset.y * offsetYMult);
		clone.setPosition(char.x, y);
		clone.scrollFactor.copyFrom(char.scrollFactor);
	}

	// ------------------------------------------------------------------ pasos (song_events.hx)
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
			case 176:
				if (!skipDone) hud.showTitleCard();
			case 849 | 3330:
				createDadClone();
			case 1664:
				papsPhaseStart();
			case 2669:
				// la cabeza orbita y el cuerpo sigue balanceandose: en el mod "dad24FPS = lock24FPS[papsBODY]" indexa el array
				// con un objeto, que en hxcpp vale 0, asi que dad24FPS es el del cuerpo (el primero de la lista)
				papsBody.visible = true;
				circularMotion = true;
				setCn(dad, bodyStartX, 300);
				orbitTime = 0;
				locks = [];
				dadLock = {sprite: papsBody, x: bodyStartX, y: bodyStartY, anim: papsBody.animation.frameName};
				locks.push(dadLock);
				headLock = {sprite: dad, x: bodyStartX, y: bodyStartY, anim: dad.animation.frameName};
				locks.push(headLock);
				clearTrails();
				spawnTrail(dad);
				spawnTrail(papsBody);
			case 3005:
				papsBody.visible = false;
				circularMotion = false;
				locks = [];
				headLock = null;
				clearTrails();
				spawnTrail(dad);
				dadLock = {sprite: dad, x: bodyStartX, y: bodyStartY, anim: dad.animation.frameName};
				locks.push(dadLock);
				FlxTween.tween(dad, {x: bodyStartX + dad.positionArray[0], y: bodyStartY + dad.positionArray[1]}, 1, {ease: FlxEase.quadInOut});
			case 3311:
				papsPhaseEnd();
			case 4052:
				dad.alpha = 0;
			case 4064:
				soulsStart();
			case 4320:
				FlxTween.tween(dad, {alpha: 1}, 5, {ease: FlxEase.quadInOut});
			case 4672:
				soulsEnd();
			case 976 | 1320 | 4834 | 5186:
				if (papsGhost != null)
				{
					spawnTrail(papsGhost); // el mod le pasa 0.2, pero su spawnPapsTrail no lo usa: siempre 0.3
					FlxTween.tween(papsGhost, {alpha: 0.56}, 2, {ease: FlxEase.quadInOut});
				}
				FlxTween.tween(redGradient, {alpha: 0.27}, 2, {ease: FlxEase.quadOut});
			case 1104 | 1360 | 4928:
				clearTrails();
				if (papsGhost != null) FlxTween.tween(papsGhost, {alpha: 0}, 0.5, {ease: FlxEase.quadInOut});
				FlxTween.tween(redGradient, {alpha: 0}, 1.3, {ease: FlxEase.quadIn});
		}
	}

	/** Paso 1664: Papyrus (ya el rival) flota a 24 fps con estelas; todo en rojo; BF con su icono rojo. */
	function papsPhaseStart()
	{
		setVal('light', 0.2);
		setVal('dust', 0);
		if (dadClone != null) dadClone.visible = false;
		remove(dadGroup, true);
		insert(members.indexOf(sprites.get('fg_right')), dadGroup);
		hud.loadIcon(hud.iconP1, boyfriend.healthIcon + '-red', true);
		changeColors(-1, 0, 0, -1);
		hud.setBarColor(0, archivedBar[0]);
		bodyStartX = cnX(dad);
		bodyStartY = cnY(dad);
		bodyStartSet = true;
		dadLock = {sprite: dad, x: bodyStartX, y: bodyStartY, anim: dad.animation.frameName};
		locks.push(dadLock);
		spawnTrail(dad);
		controlDad = false;
		hud.timeColors = [0xFFFF0000, 0xFF000000];
	}

	/** Paso 3311: vuelve Sans a su sitio, los colores y los reflejos. */
	function papsPhaseEnd()
	{
		locks = [];
		dadLock = headLock = null;
		clearTrails();
		controlDad = true;
		lightColor = [255, 241, 255];
		setVal('light', 1);
		setVal('dust', 10);
		remove(dadGroup, true);
		insert(members.indexOf(sprites.get('fg_right')), dadGroup);
		resetColors();
		hud.loadIcon(hud.iconP1, boyfriend.healthIcon, true);
		createBFClone();
		if (dadClone != null) dadClone.visible = true;
		hud.timeColors = null;
	}

	/** Paso 4064: las almas, sin escenario. */
	function soulsStart()
	{
		if (bfClone != null) bfClone.visible = false;
		hud.setBarColor(0, FlxColor.TRANSPARENT);
		hud.iconP1Shift = hud.iconP1.width / 2;
		if (barTween != null) barTween.cancel(); // si el ultimo ataque acaba justo aqui, que la barra no le devuelva el icono al rival
		for (spr in [hud.healthBG, hud.healthFills[0], hud.healthFills[1], hud.iconP1]) spr.alpha = 1;
		hud.iconP2.alpha = 0;
		setVal('dust', 0);
		for (spr in sprites) spr.visible = false;
		camMoveOffset = 0;
		// el alma de la GF detras de la de BF (revision del usuario: en el mod el rival seguia delante, donde lo dejo el
		// paso 3311, y la GF fantasma tapaba a BF)
		remove(dadGroup, true);
		insert(members.indexOf(boyfriendGroup), dadGroup);
	}

	function soulsEnd()
	{
		if (bfClone != null) bfClone.visible = true;
		hud.iconP1Shift = 0;
		hud.setBarColor(0, dadBarColor);
		hud.iconP2.alpha = 1;
		hud.iconP2.visible = true;
		setVal('dust', 10);
		for (spr in sprites) spr.visible = true;
		camMoveOffset = 5;
		remove(dadGroup, true);
		insert(members.indexOf(sprites.get('fg_right')), dadGroup);
	}

	function spawnTrail(sprite:FlxSprite, alpha:Float = 0.3)
	{
		if (sprite == null) return;
		var trail:FlxTrail = new FlxTrail(sprite, null, 32, 11, alpha, 0.045);
		trail.color = FlxColor.WHITE;
		var index:Int = members.indexOf(sprite);
		if (index == -1 && dadGroup.members.contains(sprite)) index = members.indexOf(dadGroup);
		insert(index == -1 ? members.length : index, trail);
		trails.push(trail);
	}

	function clearTrails()
	{
		for (trail in trails)
		{
			remove(trail, true);
			trail.destroy();
		}
		trails = [];
	}

	/** updateBody de song_events.hx: Papyrus se mueve a saltos (solo cuando cambia su fotograma), su cabeza orbita. */
	function updatePapyrus(elapsed:Float)
	{
		for (lock in locks)
		{
			var name:String = lock.sprite.animation.frameName;
			if (name != lock.anim)
			{
				setCn(lock.sprite, lock.x, lock.y);
				lock.anim = name;
			}
		}
		if (dadLock != null)
		{
			var wave:Float = timer * 3;
			dadLock.x = bodyStartX + Math.sin(wave) * 50 - (circularMotion ? 50 : 0);
			dadLock.y = bodyStartY + Math.cos(wave * 0.8) * 40 + Math.sin(wave * 1.5) * 10;
		}
		if (headLock != null)
		{
			orbitTime += elapsed * 1.5;
			var speed:Float = orbitTime * 1.7;
			var t:Float = (Math.sin(speed * 0.8) * 0.5) + 0.5;
			t += Math.sin(speed * 0.5) * 0.15;
			t += Math.cos(speed * 1.7) * 0.1;
			var eased:Float = Math.sin(t * Math.PI * 0.5);
			var arc:Float = Math.sin(t * Math.PI) * -150 * 1.6;
			var tilt:Float = Math.cos(speed * 1.2) * 25;
			var sway:Float = Math.sin(speed * 3.5) * 15;
			var pulse:Float = Math.sin(speed * 0.5) * 10;
			headLock.x = FlxMath.lerp(bodyStartX, 1000, eased) + tilt + pulse;
			headLock.y = 300 + arc + sway + pulse + tilt;
		}
		for (trail in trails)
			for (i => spr in trail.members)
			{
				if (spr == null) continue;
				var s:Float = FlxMath.bound(1.5 + 0.2 * Math.sin(timer + i * FlxG.random.float(Conductor.stepCrochet / 1000 * 0.5, Conductor.stepCrochet / 1000 * 1.2)), 0.9, 999);
				spr.scale.set(s, s);
				if (circularMotion) spr.centerOrigin();
			}
		if (circularMotion) dad.centerOrigin();
	}

	// ------------------------------------------------------------------ ataques (song_attacking.hx)
	function createAttackHUD()
	{
		target = new FlxSprite().loadGraphic(Paths.image('dustin/undertale/spr_target'));
		target.cameras = [camHUD];
		target.scale.x = 0;
		target.alpha = 0;
		target.updateHitbox();
		target.antialiasing = false;
		add(target);

		targetChoice = new FlxSprite();
		targetChoice.frames = Paths.getSparrowAtlas('dustin/undertale/spr_targetchoice');
		targetChoice.animation.addByPrefix('choice', 'spr_targetchoice', 8, true);
		targetChoice.animation.play('choice');
		targetChoice.animation.stop();
		targetChoice.animation.frameIndex = 0;
		targetChoice.cameras = [camHUD];
		targetChoice.scale.set(0.9, 0.9);
		targetChoice.updateHitbox();
		targetChoice.antialiasing = false;
		targetChoice.visible = false;
		add(targetChoice);

		targetText = new FlxText(0, 0, 0, backend.InputFormatter.withDodge('PRESS SPACE!'));
		targetText.setFormat(Paths.font('DTM-Mono.ttf'), 16, DustinStage.songColor, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		targetText.borderSize = 2;
		targetText.textField.antiAliasType = openfl.text.AntiAliasType.ADVANCED;
		targetText.textField.sharpness = 400;
		targetText.antialiasing = false;
		targetText.alpha = 0;
		targetText.cameras = [camHUD];
		add(targetText);
	}

	function doAttack()
	{
		if (inAttack || play.startedMid && Conductor.songPosition - callTime > 2000) return; // empezando a mitad, los ataques que ya habian pasado no salen (el mod, igual en su editor)
		inAttack = true;
		manualAttack = false;
		attackerSpeed = FlxG.random.float(0.98, 1.25);
		targetFlip *= -1;
		targetX = -0.5;
		choiceVisible = false;
		targetChoice.visible = false;
		targetChoice.animation.stop();
		targetChoice.animation.frameIndex = 0;
		choiceState = -1;
		targetChoice.alpha = 1;
		targetText.text = backend.InputFormatter.withDodge('PRESS SPACE!');
		targetText.color = FlxColor.WHITE;
		desiredScale = 1;
		desiredY = 0;
		sound('snd_b', 0.35);
		new FlxTimer().start(0.4, function(_)
		{
			if (!inAttack) return;
			choiceVisible = true;
			targetChoice.visible = true;
		});
		boyfriend.playAnim('attack_prep', true);
		stealCamera = true;
		fadeHealthBar(1, 0, 2);
		setFollowLerp(0.06);
		camGame.shake(0.0012, 999999);
		attackLock = true;
		boyfriend.skipDance = true;
	}

	function endAttack()
	{
		inAttack = false;
		desiredScale = 0;
		desiredY = 15;
		choiceState = -1;
		choiceVisible = false;
		targetChoice.visible = false;
		stealCamera = false;
		setFollowLerp(0.04);
		fadeHealthBar(0, 1, 4);
		camGame.stopFX();
		if (flickerSprite != null) flickerSprite.alpha = 0;
		setVal('chrom', 0);
		setVal('warp', 0);
		setVal('light', 1);
		setVal('dust', 10);
		setVal('impact', -1);
		restoreCameras();
		setCn(boyfriend, BF_X, BF_Y);
		camOffX = -90;
		camOffY = 213;
		attackLock = false; // "boyfriend.health = 1; // free him"
		boyfriend.skipDance = false;
	}

	function fadeHealthBar(from:Float, to:Float, steps:Float)
	{
		if (barTween != null) barTween.cancel();
		barTween = FlxTween.num(from, to, stepTime(steps), {ease: FlxEase.quadOut}, function(v:Float)
		{
			for (spr in [hud.healthBG, hud.healthFills[0], hud.healthFills[1], hud.iconP1, hud.iconP2]) spr.alpha = v;
		});
	}

	/** 2 = PERFECT, 1 = GOOD, 0 = BAD, -1 = fuera. */
	function judgeInput():Int
	{
		// el cursor esta a x * ancho de la barra del centro (la barra no recalcula su caja: su ancho sigue en 0)
		var d:Float = Math.abs(target.frameWidth * targetX);
		var w:Float = target.frameWidth * target.scale.x * play.spaceMargin();
		if (d <= w * GREEN_FRAC) return 2;
		if (d <= w * YELLOW_FRAC) return 1;
		if (d <= w * RED_FRAC) return 0;
		return -1;
	}

	function judgeHealth(rating:Int)
	{
		var mult:Float = Math.max(1, drainAmount * 0.47);
		switch (rating)
		{
			case 2: play.health += 0.63 * mult;
			case 1: play.health += 0.45 * mult;
			case 0: play.health += 0.24 * mult;
		}
	}

	/** undertale_update del mod: a 30 fps (la barra, el cursor y Sans se mueven a saltos de Undertale). */
	function attackTickUpdate(elapsed:Float)
	{
		if (choiceVisible && choiceState == -1)
		{
			var judgement:Int = judgeInput();
			targetText.color = switch (judgement)
			{
				case 2: 0xFFA8FFA8;
				case 1: 0xFFFFFFAE;
				case 0: 0xFFFFC7C7;
				default: 0xFFFFE6E6;
			}
			targetX += attackerSpeed * elapsed;
			// botplay: ataca solo cuando el cursor pasa por el centro (salvo que en este ataque se haya pulsado a mano)
			if (play.autoMechanics && !manualAttack && !noDodge && judgement == 2) justPressedZ = true;
			// carta o bloque cafe: el ESPACIO del ataque se pulsa solo en el centro (si no se ha pulsado antes)
			if (!justPressedZ && judgement == 2 && play.autoDodge()) justPressedZ = true;
			if (justPressedZ && judgement != -1)
			{
				didDamage = true;
				disappearFrames = 50;
				targetChoice.animation.play('choice', true);
				choiceState++;
				sound('snd_laz', 1);
				judgeHealth(judgement);
				#if debug
				trace('BROKEN REALITY: ataque a ${Math.round(Conductor.songPosition) / 1000}s, nota $judgement');
				#end
				targetText.text = switch (judgement)
				{
					case 2: 'PERFECT!';
					case 1: 'GOOD!';
					default: 'BAD...';
				}
				new FlxTimer().start(0.2, function(_)
				{
					if (!inAttack) return;
					lastAttackFrame = -1;
					boyfriend.playAnim('attack', true);
				});
				camGame.shake(0.0024, 999999);
			}
			else if (targetX >= 0.5)
			{
				disappearFrames = 16;
				choiceState++;
				boyfriend.playAnim('attack_back', true);
				targetText.text = 'MISS...';
				play.attackHits++;
				targetText.color = 0xFFFF0000;
				targetChoice.alpha = 0.00001;
				camGame.stopFX();
			}
		}
		else if (choiceVisible)
		{
			choiceState++;
			if (choiceState > disappearFrames) endAttack();
		}

		if (controlDad)
		{
			var f:Float = FlxEase.sineIn(0.46);
			setCn(dad, FlxMath.lerp(cnX(dad), desiredDadX, f), FlxMath.lerp(cnY(dad), desiredDadY, f));
		}
		var f2:Float = FlxEase.sineIn(0.42);
		target.scale.x = FlxMath.lerp(target.scale.x, desiredScale, f2);
		target.alpha = FlxMath.lerp(target.alpha, desiredScale, f2);
		targetText.alpha = target.alpha;
		targetY = FlxMath.lerp(targetY, desiredY, f2);

		zoomLerpMult = stealCamera ? 0.3 * zoomSpeeds : 1;
		play.defaultCamZoom = stealCamera ? 0.575 * zoomTimes : 0.525;
		hudOffY = 30 * Math.abs(Math.min(0, negMultY)) * target.alpha;
	}

	/** Posicion de la barra de ataque: encima de la de vida (debajo en downscroll: Codename volteaba el HUD). */
	function placeAttackHUD()
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var bar:FlxSprite = hud.healthFills[0];
		var barY:Float = down ? FlxG.height - bar.y - bar.height : bar.y;
		var y:Float = barY - 89.5 + targetY;
		target.x = FlxG.width / 2 - target.width / 2;
		target.y = down ? FlxG.height - y - target.frameHeight : y;
		targetChoice.x = target.x + target.frameWidth * (targetX * targetFlip) - targetChoice.width / 2;
		targetChoice.y = target.y;
		targetText.x = target.x - targetText.width / 2;
		var textY:Float = y - 20;
		targetText.y = down ? FlxG.height - textY - targetText.height : textY;
	}

	/** Lo que pasa en cada fotograma de la animacion "attack" de BF (frameIndex 94-140 del mod = curFrame 0-46). */
	function attackFrame(frame:Int)
	{
		switch (frame)
		{
			case 0 | 4 | 33:
				hideAllCameras();
		}
		switch (frame)
		{
			case 1 | 5 | 34:
				restoreCameras();
				setVal('chrom', 0.1);
				setVal('light', 0);
				setVal('dust', 0);
				setVal('impact', 0.4);
			case 2 | 7 | 35:
				setVal('chrom', 0);
				setVal('warp', 0);
				setVal('light', 1);
				setVal('dust', 10);
				setVal('impact', -1);
		}
		switch (frame)
		{
			case 1 | 2:
				if (flickerSprite != null) flickerSprite.alpha = 0.3;
				sound('snd_noise', 0.25, 1.3);
			case 3:
				if (flickerSprite != null) flickerSprite.alpha = 0;
				camOffX = 3260;
				camOffY = -140;
				setFollowLerp(1);
				zoomTimes = 0.7;
				zoomSpeeds = 6;
				sound('snd_laz_c', 0.8);
			case 5: // se teletransporta junto a Sans
				sound('snd_noise', 0.35);
				setCn(boyfriend, 4060, 2300);
			case 9:
				desiredDadX = DAD_X + 200;
				desiredDadY = DAD_Y + 70;
			case 13:
				camGame.zoom += 0.35;
				setVal('chrom', 0.3);
				setVal('warp', 0.2);
				sound('snd_damage_c', 0.6);
				sound('snd_break2', 0.75);
				camGame.shake(0.08, 0.3);
			case 16:
				setVal('chrom', 0.1);
				setVal('warp', 0.1);
			case 31:
				if (flickerSprite != null) flickerSprite.alpha = 0.3;
				camOffX = 3000;
			case 33:
				sound('snd_noise', 0.3, 1.3);
			case 34: // y vuelve
				desiredDadX = DAD_X;
				desiredDadY = DAD_Y;
				if (flickerSprite != null) flickerSprite.alpha = 0;
				sound('snd_noise', 0.3, 1.3);
				setCn(boyfriend, BF_X, BF_Y);
				stealCamera = false;
				camOffX = -90;
				camOffY = 213;
				setFollowLerp(0.17);
				zoomTimes = 1;
				setVal('chrom', 0);
				setVal('warp', 0);
			case 46:
				setFollowLerp(0.04);
		}
	}

	function updateAttack(elapsed:Float)
	{
		if (play.paused) return;
		while (earsTimes.length > 0 && Conductor.songPosition >= earsTimes[0] - play.warnAhead() * 1000)
		{
			var late:Bool = Conductor.songPosition >= earsTimes.shift();
			if (late || inAttack || play.warnAhead() <= 0) continue;
			targetText.text = backend.InputFormatter.withDodge('PRESS SPACE!');
			targetText.color = FlxColor.WHITE;
			desiredScale = 1;
			desiredY = 0;
			sound('snd_b', 0.35);
		}
		if (Controls.instance.justPressed('dodge') && !justPressedZ)
		{
			justPressedZ = true;
			if (inAttack) manualAttack = true;
		}
		attackTick += elapsed;
		if (attackTick > TICK)
		{
			attackTickUpdate(attackTick);
			attackTick = 0;
			justPressedZ = false;
		}
		// efectos por fotograma de "attack" (todos, aunque se salte alguno con pocos FPS)
		if (inAttack && boyfriend.getAnimationName() == 'attack' && boyfriend.animation.curAnim != null)
		{
			var cur:Int = boyfriend.animation.curAnim.curFrame;
			while (lastAttackFrame < cur)
			{
				lastAttackFrame++;
				attackFrame(lastAttackFrame);
			}
		}
	}

	// ------------------------------------------------------------------ drenaje (HealthDrain.hx)
	function updateDrain(elapsed:Float)
	{
		if (play.paused || !play.startedCountdown) return;
		// las notas de Papyrus fantasma (strumline 3) tambien drenan: 0,12 s por nota y por paso de nota larga
		while (ghostNext < ghostNotes.length && ghostNotes[ghostNext].time <= Conductor.songPosition)
		{
			var note:ExtraSingerNote = ghostNotes[ghostNext++];
			if (Conductor.songPosition - note.time > 1000) continue; // empezando a mitad: las que ya habian pasado no drenan
			drainTimer += 0.12 * (1 + DustinStage.modPieces(note.length));
		}
		if (drainEnabled && drainTimer > 0)
		{
			if (play.health >= 0.15) play.drainHealth(0.05 * (drainAmount * (didDamage ? 0.65 : 1)) * elapsed);
			drainTimer -= elapsed;
		}
	}

	// ------------------------------------------------------------------ flechas que cambian de sentido
	/** Carta morada (o su bloque): las flechas no cambian de lado, y con ellas se queda el HUD (el, 26/12/2026: «la gracia de la morada es evitar eso»). */
	function stays():Bool
	{
		if (!backend.Cards.on('purple')) return false;
		if (play.cardHud != null) play.cardHud.use('purple');
		return true;
	}

	function goDownScroll()
	{
		if (stays()) return;
		pluOut();
		desiredMultY = -1;
		turned = true;
		strumTarget = 1;
		flashHud();
		moveHud(564 + 300, -400, 50);
		tweenNotes();
	}

	function goUpScroll()
	{
		if (!turned && backend.Cards.on('purple')) return; // con la morada no habian cambiado de lado
		turned = false;
		pluOut();
		desiredMultY = 1;
		strumTarget = 0;
		tweenNotes();
		flashHud();
		moveHud(-400, 564 + 300, 564);
	}

	function moveHud(first:Float, from:Float, to:Float)
	{
		if (hudTween != null) hudTween.cancel();
		var time:Float = stepTime(4.5);
		hudTween = FlxTween.num(hudY, first, time, {ease: FlxEase.circInOut, onComplete: function(_)
		{
			hudTween = FlxTween.num(from, to, time, {ease: FlxEase.circInOut}, function(v:Float) hudY = v);
		}}, function(v:Float) hudY = v);
	}

	function tweenNotes()
	{
		FlxG.sound.play(Paths.sound('dustin/undertale/snd_spearrise'), 0.5);
		sound('snd_noise', 0.45);
		if (negMultY == desiredMultY && strumShift == strumTarget) return;
		for (t in [negTween, shiftTween, shakeTween]) if (t != null) t.cancel();
		shakeX = shakeY = 0;
		var first:Float = stepTime(2.25);
		var second:Float = stepTime(1.75);
		var goal:Float = desiredMultY;
		// en el mod la segunda mitad se crea a la vez que la primera, asi que sale del valor de antes y no del 0.35: las flechas dan un respingo
		var before:Float = negMultY;
		var beforeShift:Float = strumShift;
		negTween = FlxTween.num(negMultY, goal * 0.35, first, {ease: FlxEase.sineIn, onComplete: function(_)
		{
			negTween = FlxTween.num(before, goal, second, {ease: FlxEase.circOut}, function(v:Float) negMultY = v);
		}}, function(v:Float) negMultY = v);
		var shiftGoal:Float = strumTarget;
		shiftTween = FlxTween.num(strumShift, shiftGoal * 0.35, first, {ease: FlxEase.sineIn, onComplete: function(_)
		{
			shiftTween = FlxTween.num(beforeShift, shiftGoal, second, {ease: FlxEase.circOut, onComplete: function(_) shakeNotes()},
				function(v:Float) strumShift = v);
		}}, function(v:Float) strumShift = v);
	}

	function shakeNotes()
	{
		sound('snd_hurt1', 0.3);
		if (backend.Cards.on('purple')) return; // carta morada: sin temblor de flechas
		shakeTween = FlxTween.num(1, 0, stepTime(2), null, function(v:Float)
		{
			shakeX = FlxG.random.float(-15, 15) * v;
			shakeY = FlxG.random.float(-15, 15) * v;
		});
	}

	/** pluOUT: las flechas de BF se tinen de azul 16 pasos. */
	function pluOut()
	{
		if (doingPlu) return;
		doingPlu = true;
		var step:Float = stepTime(1);
		FlxTween.num(0, 0.9, stepTime(2), {ease: FlxEase.sineInOut, startDelay: step}, function(v:Float) pluey = v);
		new FlxTimer().start(stepTime(16), function(_)
		{
			FlxTween.num(0.9, 0, stepTime(4), {ease: FlxEase.sineInOut, startDelay: step}, function(v:Float) pluey = v);
			new FlxTimer().start(stepTime(4), function(_) doingPlu = false);
		});
	}

	/** flashCamera del mod: el HUD se pone blanco y vuelve en 0,5 s (sin destellos: no). */
	function flashHud()
	{
		if (!ClientPrefs.data.flashing || camHUD.canvas == null) return;
		if (hudFlashTween != null) hudFlashTween.cancel();
		hudFlashTween = FlxTween.num(255, 0, 0.5, null, function(v:Float)
		{
			var ct:openfl.geom.ColorTransform = camHUD.canvas.transform.colorTransform;
			ct.redOffset = ct.greenOffset = ct.blueOffset = v;
			camHUD.canvas.transform.colorTransform = ct;
		});
	}

	function fadeSansStrums(value:String)
	{
		var alpha:Float = Std.parseFloat(value);
		if (Math.isNaN(alpha)) return;
		for (strum in play.opponentStrums.members)
		{
			FlxTween.cancelTweensOf(strum, ['alpha']);
			FlxTween.tween(strum, {alpha: alpha}, stepTime(16), {ease: FlxEase.circInOut});
		}
	}

	/** Coloca las flechas de BF, el sentido de sus notas (aplastadas a mitad de transicion) y el HUD. */
	function updateDirection(elapsed:Float)
	{
		shakeTick += elapsed;
		if (shakeTick > TICK)
		{
			shakeTick = 0;
			shakePosX = shakeX;
			shakePosY = shakeY;
		}
		var flipped:Bool = negMultY < 0;
		var down:Bool = ClientPrefs.data.downScroll != flipped;
		var tint:FlxColor = FlxColor.interpolate(FlxColor.WHITE, 0xFF83A2FF, pluey);
		for (i => strum in play.playerStrums.members)
		{
			if (i >= homeX.length) break;
			strum.x = homeX[i] - strum.width / 2 + shakePosX;
			strum.y = FlxMath.lerp(homeY[i], awayY[i], strumShift) - strum.height / 2 + shakePosY;
			strum.downScroll = down;
			strum.color = tint;
		}
		var squash:Float = Math.max(0.05, Math.abs(negMultY));
		for (note in play.notes.members)
		{
			if (note == null || !note.alive || !note.mustPress) continue;
			if (Math.abs(note.multSpeed - squash) > 0.0001) note.multSpeed = squash;
			if (note.isSustainNote) note.flipY = down;
			note.color = tint;
		}
		var y:Float = hudY + hudOffY - 564;
		hud.offsetY = ClientPrefs.data.downScroll ? -y : y;
	}

	/** Sans tiene su propia velocidad (3) aunque "Change Scroll Speed" cambie la de la cancion (la de BF). */
	function updateOpponentSpeed()
	{
		var speed:Float = play.songSpeedType == 'constant' ? play.songSpeed : 3 * ClientPrefs.getGameplaySetting('scrollspeed');
		var mult:Float = play.songSpeed > 0 ? speed / play.songSpeed : 1;
		for (note in play.notes.members)
			if (note != null && note.alive && !note.mustPress && Math.abs(note.multSpeed - mult) > 0.0001) note.multSpeed = mult;
	}

	// ------------------------------------------------------------------ video de entrada que se puede saltar
	/**
	 * El video de entrada (br_opening, 0-32,9 s) va con la cancion ya sonando, pero es una cinematica: se salta con el
	 * HoldToSkip comun (mantener Esquivar 1 s) en vez del aviso propio del mod (2 s, ESPACIO o clic).
	 */
	function createSkipPrompt()
	{
		skipper = new HoldToSkip(skipVideo, videoCam);
		skipper.fades = true;
		skipper.visible = skipper.active = false;
		add(skipper);
	}

	function updateSkip(elapsed:Float)
	{
		if (skipDone || !skipShown) return;
		if (Conductor.songPosition >= SKIP_TO) finishSkip();
		else if (skipper != null)
		{
			// siempre encima de lo que se haya anadido despues (como el insert(9999) del mod)
			if (members[members.length - 1] != skipper)
			{
				remove(skipper, true);
				add(skipper);
			}
		}
	}

	/** skipCutscene: la cancion (y el video) saltan a 32,9 s. */
	function skipVideo()
	{
		if (Conductor.songPosition < SKIP_TO)
		{
			play.setSongTime(SKIP_TO);
			play.clearNotesBefore(SKIP_TO);
			#if VIDEOS_ALLOWED
			if (curVideo != null && curVideo.bitmap != null) curVideo.bitmap.time = Std.int(SKIP_TO);
			#end
		}
		finishSkip();
	}

	function finishSkip()
	{
		skipDone = true;
		if (hud.titleCard != null) hud.titleCard.hide(); // titleCard.visible = false del mod
		if (skipper != null) skipper.finish();
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName == 'Change Character')
		{
			// el evento del mod pone al nuevo donde estaba el viejo (que puede andar flotando o teletransportado)
			var key:String = switch (value1.toLowerCase().trim())
			{
				case 'dad' | 'opponent' | '1': 'dad';
				case 'gf' | 'girlfriend' | '2': 'gf';
				default: 'bf';
			}
			var old:Character = prevChars.get(key);
			var now:Character = charOf(key);
			if (old != null && now != null && old != now) setCn(now, cnX(old), cnY(old));
		}
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
	}

	override function codenameEvent(name:String, p:Array<Dynamic>, strumTime:Float)
	{
		if (name == 'Video Cutscene' && Std.string(p[0]) == 'br_opening' && !skipDone)
		{
			skipShown = true;
			if (skipper != null) skipper.visible = skipper.active = true;
		}
		super.codenameEvent(name, p, strumTime);
	}

	override function scriptCall(func:String, args:String)
	{
		switch (func)
		{
			case 'doAttack': doAttack();
			case 'goDownScroll': goDownScroll();
			case 'goUpScroll': goUpScroll();
			case 'goLeftScroll': {} // no existe en el mod: sus 4 llamadas no hacen nada
			case 'fadeSansStrums': fadeSansStrums(args);
			case 'changeDrainAmount':
				var v:Float = Std.parseFloat(args);
				if (!Math.isNaN(v)) drainAmount = v;
			case 'enableDrain':
				drainEnabled = true;
				drainTimer = 0;
			case 'disableDrain':
				drainEnabled = false;
				drainTimer = 0;
			case 'changeAttackerSpeed':
				var v:Float = Std.parseFloat(args);
				if (!Math.isNaN(v)) attackerSpeed = v;
			case 'cineHit': cineHit();
		}
	}

	/** cineHit: una de las 8 imagenes a pantalla completa, que se encoge y se apaga en 10 pasos. */
	function cineHit()
	{
		imageCine++;
		var spr:FlxSprite = sprites.get('cine' + imageCine);
		if (spr == null) return;
		FlxTween.cancelTweensOf(spr);
		FlxTween.cancelTweensOf(spr.scale);
		spr.alpha = 1;
		spr.scale.set(1, 1);
		spr.y = 17;
		if (ClientPrefs.data.camZooms)
		{
			camGame.zoom += 0.12;
			camHUD.zoom += 0.06;
		}
		var time:Float = stepTime(10);
		FlxTween.tween(spr, {alpha: 0, y: 0}, time, {ease: FlxEase.quadOut});
		FlxTween.tween(spr.scale, {x: 0.9, y: 0.9}, time, {ease: FlxEase.quadOut});
	}

	// ------------------------------------------------------------------ camara
	override function targetPoint(line:Int):FlxPoint
	{
		var pos:FlxPoint = super.targetPoint(line);
		// song_events.hx (onCameraMove): con Papyrus (no su cabeza) la camara no le sigue del todo; como en el mod, desde que
		// entra hasta que vuelve Sans (paso 3320). Pero el mod la compensaba tambien entre su entrada (paso 1652, 143 s) y el
		// paso 1664 (144 s), cuando dadBody.start aun vale (5000, 5000): la camara salia disparada hacia abajo con la pantalla
		// en negro y volvia al aclararse (fallo del mod, arreglado el 16/12/2026): hasta el 1664 no se compensa.
		if (pos != null && bodyStartSet && line == opponentLine && dad.curCharacter == PAPS)
		{
			pos.x -= (cnX(dad) - bodyStartX) * FlxMath.lerp(0.8, 1, 0.1);
			pos.y -= (cnY(dad) - bodyStartY) * FlxMath.lerp(0.7, 1, 0.1);
		}
		return pos;
	}

	override function updateCamera()
	{
		if (stealCamera)
		{
			camFollow.setPosition(CAM_X + camOffX, CAM_Y + camOffY);
			return;
		}
		super.updateCamera();
	}

	override function targetZoom():Float
		return stealCamera ? play.defaultCamZoom : super.targetZoom(); // forceDefaultCamZoom durante los ataques

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		timer += elapsed;
		updateAttack(elapsed);
		updateDrain(elapsed);
		updateDirection(elapsed);
		updateOpponentSpeed();
		updateSkip(elapsed);
		camAngleOffset = (curStep >= 1664 && curStep <= 3308 && cameraTarget == 0) ? 0.6 : 0.3;
		if (flickerSprite != null)
		{
			flickerTime += elapsed;
			if (flickerTime >= 0.01)
			{
				flickerTime %= 0.01;
				flickerSprite.visible = !flickerSprite.visible;
			}
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		updatePapyrus(elapsed);
		placeAttackHUD();
		// Papyrus fantasma (strumline 3) flota junto a Sans (hall.hx postUpdate)
		if (papsGhost != null)
		{
			var wave:Float = timer * 2.1;
			setCn(papsGhost, cnX(dad) + 500 + Math.sin(wave) * 50, cnY(dad) - 60 + Math.cos(wave * 0.8) * 40 + Math.sin(wave * 1.5) * 10);
		}
		syncClone(dadClone, dad, dadCloneChar, dad.y + 670, 1);
		syncClone(bfClone, boyfriend, bfCloneChar, BF_Y + 620 + boyfriend.positionArray[1], -0.3);
		pushUniforms(elapsed);
		applyFilters();
	}

	override function updateLockedNotes()
	{
		super.updateLockedNotes();
		// bf_itsover.hx: mientras ataca (health = -1) no canta ni falla con animacion
		for (note in play.notes.members)
		{
			if (note == null || !note.alive || !note.mustPress) continue;
			if (attackLock)
			{
				if (!note.extraData.exists('brNoAnim')) note.extraData.set('brNoAnim', [note.noAnimation, note.noMissAnimation]);
				note.noAnimation = note.noMissAnimation = true;
			}
			else if (note.extraData.exists('brNoAnim'))
			{
				var orig:Array<Bool> = note.extraData.get('brNoAnim');
				note.noAnimation = orig[0];
				note.noMissAnimation = orig[1];
				note.extraData.remove('brNoAnim');
			}
		}
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		drainTimer += 0.12 * (note.isSustainNote ? DustinStage.pieceShare(note.parent) : 1); // HealthDrain.hx onDadHit: por nota y por trozo
		if (papsBody != null && papsBody.visible && !note.noAnimation)
			papsBody.playAnim(['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'][note.noteData % 4], true);
	}

	override function closeSubState()
	{
		super.closeSubState();
		applyFilters();
	}

	override function destroy()
	{
		clearTrails();
		super.destroy();
	}
}
