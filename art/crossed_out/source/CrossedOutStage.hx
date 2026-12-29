package states.stages;

import flixel.FlxBasic;
import flixel.system.FlxAssets.FlxShader;
import objects.Character;
import objects.Note;
#if VIDEOS_ALLOWED
#end
import openfl.filters.ShaderFilter;
import states.stages.objects.BackgroundImageLoader;
import states.stages.extras.FogShader;
import states.stages.extras.IndieHud;
import states.stages.objects.IndieGameOvers;
import substates.GameOverSubstate;
import states.stages.objects.LazyCharacters;
import states.stages.objects.SyncedVideo;

/**
 * Crossed Out (Indie Cross: Crossed Out, GameBanana 633697), escenario "crossed-out". El mod corre en un fork del motor
 * de Indie Cross sin codigo publicado: esto sale de descifrar su exe (ruta normal, songType 0, mecanicas "standard") con
 * el PlayState de Indie Cross (brightfyregit/Indie-Cross-Public) de guia. Detalle en `docs/SONG_PORTS.md` (Crossed Out).
 *  - Ocho actos por pasos: Cuphead (y Cuphead enfadado con lluvia), el pasillo de Sans, la batalla, el pasillo otra vez,
 *    la cascada (con Cuphead), la guitarra, Bendy y el final con los tres en version pesadilla.
 *  - Personajes a demanda (LazyCharacters con una lista propia) y fondos a demanda (BackgroundImageLoader): cada acto se
 *    carga en otro hilo ~12 s antes y se suelta al acabar.
 *  - Mecanicas: disparos de Cuphead (se paran con la carta del parry y Shift), balas verdes, hadoken y huesos que se
 *    esquivan con Espacio, notas azules/naranjas, tinta de Bendy, recortes y los portales del final.
 *  - HUD del fork: barras con su marco por acto (la de Sans con KR), iconos de ataque y esquiva, carta de Cuphead.
 * Fuera (ver la spec): la ruta genocida (atacar a Sans), los carniceros de Bendy y el resto de variantes del mod.
 */
@:access(states.PlayState)
@:access(objects.Character)
class CrossedOutStage extends BaseStage
{
	static inline final IMG:String = 'crossedout/';
	static inline final NOTES:String = 'crossedout/UI/noteData/notes/';
	static inline final SPLASHES:String = 'crossedout/UI/noteData/splashes/';
	static inline final SND:String = 'crossedout/';

	/** Factor al que se redujo cada textura (tools/ports/crossed_out.py): se dibuja a escala/factor. */
	static inline final F_CUP:Float = 0.671;
	static inline final F_BENDY:Float = 0.644;
	static inline final F_SAMMY:Float = 0.7084;

	/** Barra de vida del fork (healthBarBG = bars/timeBar a 620x28; la barra, 612x20 dentro). */
	static inline final BAR_X:Float = 330;
	static inline final BAR_Y:Float = 648;
	static inline final BAR_Y_DOWN:Float = 45;

	// ------------------------------------------------------------------ imagenes por acto (claves de Paths.image)
	static final CUP_IMAGES:Array<String> = [
		'cup/BG-00', 'cup/BG-01', 'cup/Foreground', 'cup/CUpheqdshid', 'cup/bull/Cuphead Hadoken', 'cup/bull/Cupheadshoot',
		'cup/bull/GreenShit', 'cup/Cardcrap', 'cup/cardempty', 'UI/bars/cuphealthbar'
	];
	static final ANGRY_IMAGES:Array<String> = [
		'cup/angry/CH-RN-00', 'cup/angry/CH-RN-01', 'cup/angry/CH-RN-02', 'cup/angry/NewRAINLayer01', 'cup/angry/NewRainLayer02'
	];
	static final SANS_IMAGES:Array<String> = ['sans/hall', 'sans/Mechs/BoneAttacks', 'sans/Mechs/DodgeAnims', 'UI/bars/sanshealthbar'];
	static final BATTLE_IMAGES:Array<String> = ['sans/battleUI/battle'];
	static final WF_IMAGES:Array<String> = ['sans/Waterfall'];
	static final GUITAR_IMAGES:Array<String> = [
		'sans/battleUI/GUITAR', 'UI/guitarOverlays/green', 'UI/guitarOverlays/blue', 'UI/guitarOverlays/purple', 'UI/guitarOverlays/red'
	];
	static final BENDY_IMAGES:Array<String> = [
		'bendy/BACKBACKgROUND', 'bendy/BackgroundwhereDEEZNUTSfitINYOmOUTH', 'bendy/third/SammyBg', 'bendy/MidGrounUTS',
		'bendy/ForegroundEEZNUTS', 'bendy/third/Butchergang_Bg', 'UI/bars/bendyhealthbar', 'bendy/Damage01', 'bendy/Damage02',
		'bendy/Damage03', 'bendy/Damage04'
	];
	static final CUTOUT_IMAGES:Array<String> = ['bendy/Cutouts/BendyCutouts'];
	static final FINALE_IMAGES:Array<String> = [
		'finale/BGs/BG', 'hidden/portals/portalRed', 'hidden/portals/portalYellow', 'hidden/portals/portalPink',
		'hidden/portals/portalBlue', 'images/menus/title/SansCircle', 'images/menus/title/CupCircle',
		'images/menus/title/BendyCircle', 'finale/FX/daPoof'
	];

	/** Cambios de personaje (paso, quien, personaje), como los updateChars/updateDad del fork. */
	static final CHAR_CHANGES:Array<Array<Dynamic>> = [
		[766, '0', 'co-bfRain'], [766, 'dad', 'co-cuphead-mad'],
		[1024, '0', 'co-bfSans'], [1024, 'dad', 'co-sans'],
		[1278, '0', 'co-bfbattle'], [1278, 'dad', 'co-sansbattle'],
		[1535, '0', 'co-bfSans2'], [1535, 'dad', 'co-sans2'],
		[1786, '0', 'co-bfWF'], [1786, 'dad', 'co-sansWfPac'],
		[2046, '0', 'co-bfGuitarNormal'],
		[2306, '0', 'co-bfBendy'], [2306, 'dad', 'co-bendy'],
		[3075, '0', 'co-bfPov'], [3075, 'dad', 'co-cupheadNightmare']
	];

	/** Pasos con algo (el fork los lanza en stepHit). */
	static final PEW_STEPS:Array<Int> = [576, 704, 859, 981];
	static final CUTOUT_STEPS:Array<Int> = [2378, 2458, 2595, 2739, 2877, 2995];
	static final CUTOUT_POS:Array<Array<Float>> = [[655, 197], [41, -159], [159, -131], [-19, -378]];
	/** Rojos del final (StageBG 'finale'): 50, sin escalar. */
	static final RED_PORTAL_X:Array<Float> = [
		375, 115, 365, 40, -220, -165, 135, 720, 615, 680, 405, 820, 915, 1020, 1255, 1075, 1395, 1455, 1360, 1585, -245, -465, -480,
		-710, -745, -510, -835, -935, -935, -935, 1700, 1800, 1800, 2115, 2020, 1585, 1120, 595, 80, -465, -1085, -1310, -1310, -1290,
		2255, 2330, 2030, 2310, 2440, 2110
	];
	static final RED_PORTAL_Y:Array<Float> = [
		260, 75, -100, -290, -45, 265, 470, 470, 135, -215, -465, -480, -30, 295, 15, -315, -510, -210, 405, 220, -560, -300, 150, -135,
		380, 530, -590, -320, 140, 675, 555, -65, -485, -310, 270, -780, -780, -780, -695, -835, -825, -500, -35, 460, -10, -675, -845,
		365, 600, 600
	];

	/** Plan de carga de fondos: [paso en que se pide, claves]. */
	var imagePlan:Array<{step:Int, keys:Array<String>}>;
	var nextPlan:Int = 0;
	/** Pasos a los que hacen falta (para subirlas aunque haya notas cerca). */
	var needSteps:Array<Int> = [766, 1024, 1278, 1786, 2046, 2306, 2370, 2816, 3075];

	var loader:BackgroundImageLoader;
	var lazyChars:LazyCharacters;
	var noteTimes:Array<Float> = [];
	var noteIndex:Int = 0;
	var stepMs:Float = 0;
	var lastStep:Int = -1;

	var camAura:FlxCamera;
	var camOverlay:FlxCamera;
	var chromBright:CrossedOutShader;
	var chromFilter:ShaderFilter;
	var filtersOn:Bool = false;
	/** La niebla gris del final (solo delante de camGame). */
	var fog:FogShader;
	var fogFilter:ShaderFilter;
	var indieHud:IndieHud;
	public var chromVal:Float = 0;
	var defaultBrightVal:Float = 0;
	var brightSpeed:Float = 0;
	var brightMagnitude:Float = 0;
	var nightmareChrom:Bool = false;
	var nightmareShake:Bool = false;

	var bgLayer:FlxTypedGroup<FlxBasic>;
	var midLayer:FlxTypedGroup<FlxBasic>;
	var fgLayer:FlxTypedGroup<FlxBasic>;

	// Cuphead
	var cupBG:Array<FlxSprite> = [];
	var cupFront:FlxSprite;
	var cupRain:Array<FlxSprite> = [];
	var hadoken:FlxSprite;
	var hadokenHsp:Float = 0;
	var pewMode:Bool = false;
	var pewTimer:Float = 0;
	var pewHits:Int = 0;
	var pewScale:Float = 1;
	var pewOrder:Int = 0;
	var canHeal:Bool = true;
	var parryOn:Bool = false;
	var cupheadAssets:Bool = true;
	/** Nightmare: la lluvia se queda (oculta) para la cascada; no se destruye al entrar Sans. */
	var keepRain:Bool = false;
	var card:FlxSprite;
	var cardMeter:FlxSprite;
	var attackIcon:FlxSprite;
	var dodgeIcon:FlxSprite;
	var cupBarOverlay:FlxSprite;
	/** Disparos, destellos y balas verdes en vuelo (fuera al entrar Sans, antes de soltar sus imagenes). */
	var liveBullets:Array<FlxSprite> = [];

	// Sans
	var hall:FlxSprite;
	var waterfall:FlxSprite;
	var battle:FlxSprite;
	var alarm:FlxSprite;
	var bfDodge:FlxSprite;
	var sansBar:FlxSpriteGroup;
	var sansBarHp:FlxSprite;
	var sansBarKr:FlxSprite;
	var sansBarOverlay:FlxSprite;
	var kr:Float = 2;
	var battleMode:Bool = false;
	var faceOpponent:Bool = false;
	/** nightmareFocus: en el final la camara no deja a BF y solo cambia el zoom segun de quien sea el turno. */
	var nightmareFocus:Bool = false;
	/**
	 * Punto fijo al que mira la camara en el turno de BF (getBFCamPos del mod, leido del exe). Los que no estan
	 * (la batalla de Undertale) usan la formula de siempre.
	 */
	static final BF_CAMERA:Map<String, Array<Float>> = [
		'co-bfNormal' => [859.5, 461], 'co-bfRain' => [859.5, 461],
		'co-bfSans' => [571.8, 425.1], 'co-bfSans2' => [571.8, 425.1], 'co-bfNMS' => [571.8, 425.1],
		'co-bfWF' => [611.8, 425.1], 'co-bfDuo' => [358.5, 745], 'co-bfGuitarNormal' => [348.1, 1240],
		'co-bfBendy' => [586.5, 839.5], 'co-bfwhoareyou' => [586.5, 839.5], 'co-bfBendyNM' => [505, 567.5],
		'co-bfNMC' => [761, 984.5], 'co-bfPov' => [608, 567], 'co-BfPovNM' => [608, 567]
	];
	var cupheadWF:Character;
	var guitarOverlay:FlxSprite;
	var guitarOverlayOn:Bool = false;
	var guitarColor:Int = 0;
	static final GUITAR_COLORS:Array<String> = ['green', 'blue', 'purple', 'red'];

	// Bendy
	var bendyLayers:Array<FlxSprite> = [];
	var bendyFront:Array<FlxSprite> = [];
	var bendyBarOverlay:FlxSprite;
	var bendyGang:FlxSprite;
	var bendySammy:FlxSprite;
	var inkObj:FlxSprite;
	var inkProg:Int = 0;
	var inkTimer:FlxTimer;
	var inkTween:FlxTween;
	var cutout:FlxSprite;

	// Final
	var finaleBG:Array<FlxSprite> = [];
	var portals:Array<FlxSprite> = []; // amarillo (Bendy), rosa (Cuphead), azul (Sans)
	var circles:Array<FlxSprite> = []; // Sans, Cuphead, Bendy
	var poofFx:FlxSprite;
	var nmSans:Character;
	var nmBendy:Character;

	// esquivas
	var dodgeEvent:Bool = false;
	var dodgeType:String = '';
	var pressedSpace:Bool = false;
	/** Pasos de las esquivas de esta cancion y las ya lanzadas (con las Cat Ears empiezan un poco antes de su paso). */
	static final CUP_DODGES:Array<Int> = [843, 971];
	static final SANS_DODGES:Array<Int> = [1041, 1191];
	var dodgesDone:Array<Int> = [];
	#if debug
	static var noDodge:Bool = Sys.args().contains('-nododge');
	#else
	static inline final noDodge:Bool = false;
	#end
	var canPressSpace:Bool = false;

	var bumpRate:Int = 8;
	var bumpForce:Float = 1;
	var camMove:FlxTween;
	var baseFollow:FlxPoint = FlxPoint.get();
	var healthTweenObj:FlxTween;
	var zoomTween:FlxTween;
	#if VIDEOS_ALLOWED
	/** El video de mitad de cancion que se esta viendo, y el que espera abierto y quieto (abierto en su paso entraba 0,36 s tarde: 28/12/2026). */
	var video:SyncedVideo;
	var videoName:String;
	var nextVideo:SyncedVideo;
	var nextVideoName:String;
	#end
	/** Con cuantos pasos de antelacion se abre (unos 3 s). */
	static inline final VIDEO_LEAD:Int = 32;
	function videoPlan():Array<{step:Int, name:String}>
		return [{step: 501, name: 'doubleDown'}, {step: 3075, name: 'finaleOne'}, {step: 3587, name: 'finalScream'}];
	var keepMsBefore:Float;
	var leadMsBefore:Float;

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	/** El game over de cada acto, como lo elige el mod al morir: [paso desde el que vale, cual de `IndieGameOver`]. */
	function gameOverPlan():Array<{step:Int, kind:String}>
		return [
			{step: 0, kind: 'cuphead'}, {step: 766, kind: 'cupheadMad'}, {step: 1024, kind: 'hall'}, {step: 1278, kind: 'soul'},
			{step: 1535, kind: 'hall'}, {step: 2306, kind: 'bendy'}, {step: 3075, kind: 'black'}
		];

	var gameOverKind:String = '';

	function setGameOver()
	{
		var kind:String = '';
		for (part in gameOverPlan()) if (lastStep >= part.step) kind = part.kind;
		if (kind == gameOverKind || kind == '') return;
		gameOverKind = kind;
		GameOverSubstate.custom = IndieGameOver.make(kind);
	}

	/** Tras el game over de Bendy, el video del portal antes de empezar otra vez. */
	function portalVideo()
	{
		var video = play.startVideo('crossedout/bendyDeath');
		if (video == null) startCountdown();
	}

	override function create()
	{
		stepMs = 60000 / PlayState.SONG.bpm / 4;
		replaySteps = true;
		setGameOver();
		if (BendyGameOver.portal)
		{
			BendyGameOver.portal = false;
			setStartCallback(portalVideo);
		}
		loader = new BackgroundImageLoader();

		// camaras del fork: camGame, camAura (lluvia, videos, guitarra), camHUD, camOVERLAY (motas), camOther
		camAura = new FlxCamera();
		camAura.bgColor.alpha = 0;
		camOverlay = new FlxCamera();
		camOverlay.bgColor.alpha = 0;
		FlxG.cameras.remove(camHUD, false);
		FlxG.cameras.remove(camOther, false);
		FlxG.cameras.add(camAura, false);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camOverlay, false);
		FlxG.cameras.add(camOther, false);

		bgLayer = new FlxTypedGroup<FlxBasic>();
		add(bgLayer);
		midLayer = new FlxTypedGroup<FlxBasic>();
		add(midLayer);
		buildCup();

		imagePlan = makeImagePlan();

		keepMsBefore = LazyCharacters.KEEP_MS;
		leadMsBefore = LazyCharacters.LEAD_MS;
		LazyCharacters.KEEP_MS = 1000; // ninguno vuelve: fuera en cuanto se cambia
	}

	/** Fondos de cada acto: [paso en que se piden, claves] (Nightmare tiene los suyos). */
	function makeImagePlan():Array<{step:Int, keys:Array<String>}>
	{
		return [
			{step: 640, keys: ANGRY_IMAGES},
			{step: 890, keys: SANS_IMAGES},
			{step: 1150, keys: BATTLE_IMAGES},
			{step: 1650, keys: WF_IMAGES},
			{step: 1910, keys: GUITAR_IMAGES},
			{step: 2170, keys: BENDY_IMAGES.concat(CUTOUT_IMAGES)},
			{step: 2960, keys: FINALE_IMAGES}
		];
	}

	/** Cambios de personaje (paso, quien, personaje) y los de mas (paso, personaje) que se cargan a demanda. */
	function charChanges():Array<Array<Dynamic>> return CHAR_CHANGES;

	function extraChanges():Array<Array<Dynamic>>
		return [[1786, 'co-cupheadWF'], [3075, 'co-NMSans'], [3075, 'co-nmBendyFinal']];

	override function createPost()
	{
		play.attackHits = 0; // los ataques de los jefes (mision 'dodge')
		// el fork pinta al rival delante de BF
		var dadIndex:Int = members.indexOf(dadGroup);
		if (dadIndex >= 0)
		{
			remove(dadGroup, true);
			insert(members.indexOf(boyfriendGroup) + 1, dadGroup);
		}
		fgLayer = new FlxTypedGroup<FlxBasic>();
		insert(members.indexOf(dadGroup) + 1, fgLayer);

		buildCupFront();
		buildHud();
		setupNotes();
		for (strum in play.strumLineNotes) strum.texture = NOTES + 'CUPNOTE_assets';

		var list:Array<LazyChange> = [];
		for (c in charChanges()) list.push({time: (c[0] : Int) * stepMs, target: c[1], name: c[2]});
		for (e in extraChanges()) list.push({time: (e[0] : Int) * stepMs, target: 'extra', name: e[1]});
		lazyChars = LazyCharacters.fromList(play, list);
		for (note in play.unspawnNotes) if (note.mustPress && !note.ignoreNote) noteTimes.push(note.strumTime);
		noteTimes.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));

		if (ClientPrefs.data.shaders)
		{
			chromBright = new CrossedOutShader();
			chromFilter = new ShaderFilter(chromBright);
		}

		// el golpe de camara es el de bumprates.json (setBumpRate), no el de cada seccion de Psych
		play.camZoomingMult = 0;
		play.camZooming = true;
	}

	// ------------------------------------------------------------------ construccion de cada acto
	/** Escala y caja como el sprite original sin updateHitbox, con una textura reducida al factor f. */
	function fitNoHitbox(spr:FlxSprite, f:Float, scale:Float = 1)
	{
		spr.scale.set(scale / f, scale / f);
		spr.width = spr.frameWidth / f;
		spr.height = spr.frameHeight / f;
		spr.offset.set(spr.frameWidth / 2 * (1 - 1 / f), spr.frameHeight / 2 * (1 - 1 / f));
	}

	/** Claves de Paths.image (las listas de arriba van sin la carpeta crossedout/: el cargador las quiere enteras). */
	function img(keys:Array<String>):Array<String>
		return [for (k in keys) IMG + k];

	function makeSprite(key:String, x:Float = 0, y:Float = 0):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(IMG + key));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function makeAtlas(key:String, anim:String, prefix:String, fps:Int = 24, loop:Bool = false):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas(IMG + key);
		spr.animation.addByPrefix(anim, prefix, fps, loop);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	/** StageBG 'cuphead' ('field' de Indie Cross): fondos x2,8 y delante x3,6. */
	function cupKeys():Array<String> return ['cup/BG-00', 'cup/BG-01', 'cup/Foreground'];

	function buildCup()
	{
		var keys:Array<String> = cupKeys();
		var scales:Array<Float> = [0.7 * 4, 0.7 * 4, 0.9 * 4];
		var scrolls:Array<Float> = [0.2, 0.45, 1];
		for (i in 0...3)
		{
			var spr:FlxSprite = makeSprite(keys[i]);
			spr.setGraphicSize(Std.int(spr.width * scales[i]));
			spr.updateHitbox();
			spr.screenCenter();
			if (i == 1) spr.x -= 75;
			if (i == 2)
			{
				spr.x -= 100;
				spr.y -= 200;
			}
			spr.scrollFactor.set(scrolls[i], scrolls[i]);
			bgLayer.add(spr);
			cupBG.push(spr);
		}
	}

	/** StageFG 'cuphead' (motas en camOVERLAY) y 'cupheadMad' (lluvia en camAura, oculta hasta el 766); balas. */
	function buildCupFront()
	{
		cupFront = makeAtlas('cup/CUpheqdshid', 'play', 'Cupheadshit_gif instance 1', 24, true);
		cupFront.animation.play('play');
		cupFront.setGraphicSize(FlxG.width);
		cupFront.updateHitbox();
		cupFront.screenCenter();
		cupFront.scrollFactor.set();
		cupFront.cameras = [camOverlay];
		fgLayer.add(cupFront);

		hadoken = makeAtlas('cup/bull/Cuphead Hadoken', 'fire', 'Hadolen instance 1', 24, false);
		hadoken.scale.set(1 / F_CUP, 1 / F_CUP);
		hadoken.offset.set(hadoken.frameWidth / 2, hadoken.frameHeight / 2);
		hadoken.alpha = 0.0001;
		fgLayer.add(hadoken);
	}

	/** 766: Cuphead se enfada (StageBG.changeMad: los fondos de lluvia) y llueve. */
	function cupMad()
	{
		loader.ensure(img(ANGRY_IMAGES));
		var keys:Array<String> = ['cup/angry/CH-RN-00', 'cup/angry/CH-RN-01', 'cup/angry/CH-RN-02'];
		for (i in 0...3) cupBG[i].loadGraphic(Paths.image(IMG + keys[i]));
		// los mismos tamanos y sitios que los de antes (las imagenes miden lo mismo)
		var scales:Array<Float> = [0.7 * 4, 0.7 * 4, 0.9 * 4];
		for (i in 0...3)
		{
			var spr:FlxSprite = cupBG[i];
			spr.setGraphicSize(Std.int(spr.frameWidth * scales[i]));
			spr.updateHitbox();
			spr.screenCenter();
			if (i == 1) spr.x -= 75;
			if (i == 2)
			{
				spr.x -= 100;
				spr.y -= 200;
			}
		}
		buildRain();
		if (ClientPrefs.data.flashing) camAura.flash(FlxColor.WHITE, 0.25);
	}

	/** StageFG 'cupheadMad': las dos capas de lluvia en camAura. */
	function buildRain()
	{
		for (key in ['cup/angry/NewRAINLayer01', 'cup/angry/NewRainLayer02'])
		{
			var rain:FlxSprite = makeAtlas(key, 'play', 'RainFirstlayer instance 1', 24, true);
			rain.animation.play('play');
			rain.setGraphicSize(FlxG.width);
			rain.updateHitbox();
			rain.screenCenter();
			rain.scrollFactor.set();
			rain.cameras = [camAura];
			fgLayer.add(rain);
			cupRain.push(rain);
		}
	}

	function buildHud()
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var hb = play.healthBar;
		hb.bg.loadGraphic(Paths.image(IMG + 'UI/bars/timeBar'));
		hb.bg.setGraphicSize(620, 28);
		hb.bg.updateHitbox();
		hb.bg.alpha = 0;
		hb.barOffset.set(4, 0);
		hb.barWidth = 612;
		hb.barHeight = 20;
		hb.setPosition(BAR_X, down ? BAR_Y_DOWN : BAR_Y);
		hb.regenerateClips();
		play.iconP1.y = hb.y - 75;
		play.iconP2.y = hb.y - 75;
		play.scoreTxt.y = hb.y + 44;
		play.timeBar.setColors(0xffab164a, 0xff808080);

		var index:Int = play.uiGroup.members.indexOf(hb) + 1;
		cupBarOverlay = makeSprite('UI/bars/cuphealthbar');
		cupBarOverlay.screenCenter(X);
		cupBarOverlay.y = down ? 30 : FlxG.height * 0.8565 + 15;
		cupBarOverlay.visible = !Curses.hudHidden();
		play.uiGroup.insert(index, cupBarOverlay);

		// HudStuff de Cuphead: iconos de ataque y esquiva a la izquierda, carta del parry y su medidor abajo a la derecha
		attackIcon = makeHudIcon('attack');
		attackIcon.setPosition(6, 235);
		dodgeIcon = makeHudIcon('dodge');
		dodgeIcon.setPosition(6, attackIcon.height + 145);
		cardMeter = makeSprite('cup/cardempty');
		cardMeter.setPosition(BAR_X + 670, hb.y + 15);
		card = new FlxSprite();
		card.frames = Paths.getSparrowAtlas(IMG + 'cup/Cardcrap');
		card.animation.addByPrefix('parry', 'PARRY Card Pop out  instance 1', 24, false);
		card.animation.addByPrefix('pop', 'Card Normal Pop out instance 1', 24, false);
		card.animation.addByPrefix('use', 'Card Used instance 1', 24, false);
		card.animation.play('pop');
		card.antialiasing = ClientPrefs.data.antialiasing;
		card.setPosition(BAR_X + 665, hb.y - 67 - 66.66666666666667 + 5);
		card.alpha = 0.0001;
		for (spr in [attackIcon, dodgeIcon, cardMeter, card])
		{
			spr.scrollFactor.set();
			spr.cameras = [camHUD];
			spr.visible = !Curses.hudHidden();
			add(spr);
		}
		attackIcon.alpha = 0.6;
		dodgeIcon.alpha = 0.6;
		indieHud = new IndieHud(play);
	}

	/** HudIcon de Indie Cross (setZoom 0.5, alpha 0.6, offsets por animacion x0.5). */
	function makeHudIcon(type:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas(IMG + 'UI/HudIcons');
		if (type == 'attack')
		{
			spr.animation.addByPrefix('idle', 'Attack instance 1', 24, false);
			spr.animation.addByPrefix('use', 'Attack Click instance 1', 24, false);
		}
		else
		{
			spr.animation.addByPrefix('idle', 'Dodge instance 1', 24, false);
			spr.animation.addByPrefix('use', 'Dodge click instance 1', 24, false);
		}
		spr.animation.play('idle');
		spr.scale.set(0.5, 0.5);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.animation.finishCallback = function(name:String)
		{
			if (name == 'use')
			{
				spr.animation.play('idle');
				spr.offset.set(0, 0);
			}
		};
		return spr;
	}

	function useHudIcon(spr:FlxSprite)
	{
		if (spr == null) return;
		spr.animation.play('use', true);
		if (spr == attackIcon) spr.offset.set(-12 * 0.5, -8 * 0.5);
		else spr.offset.set(-10 * 0.5, -10 * 0.5);
	}

	function setIcons(alpha:Float)
	{
		if (attackIcon != null) attackIcon.alpha = alpha;
		if (dodgeIcon != null) dodgeIcon.alpha = alpha;
	}

	/** Texturas y efectos de cada tipo de nota (goodNoteHit del fork); las de la ruta genocida, normales. */
	function setupNotes()
	{
		for (note in play.unspawnNotes)
		{
			var skin:String = null;
			var splash:String = null;
			switch (note.noteType)
			{
				case 'CupNote':
					skin = 'CUPNOTE_assets';
				case 'Blue':
					// las azules (de Sans) no se tocan: quitan 0,8 de vida
					skin = 'BLUENOTE_assets';
					splash = 'blueSplashes';
					note.ignoreNote = note.mustPress;
					note.hitCausesMiss = true;
					note.missHealth = 0.8;
				case 'Orange':
					// las naranjas hay que darlas
					skin = 'ORANGENOTE_assets';
					splash = 'orangeSplashes';
					note.missHealth = 0.1;
				case 'BounceO':
					skin = 'bounceONOTE_assets';
					splash = 'bounceSplashes';
				case 'Parry':
					skin = 'PARRYNOTE_assets';
					splash = 'parrySplashes';
				case 'Ink':
					// la tinta mancha la pantalla (cinco seguidas matan)
					skin = 'INKNOTE_assets';
					splash = 'sinSplashes';
					note.ignoreNote = note.mustPress;
					note.hitCausesMiss = true;
					note.missHealth = 0;
				case 'Sin':
					skin = 'SINNOTE_assets';
					splash = 'sinSplashes';
					note.ignoreNote = note.mustPress;
					note.hitCausesMiss = true;
					note.missHealth = 0.8;
				case 'cupSing' | 'nmSSing' | 'nmBSing':
					// las canta otro (Cuphead de la cascada, Sans y Bendy pesadilla)
					note.noAnimation = true;
			}
			if (skin != null) note.texture = NOTES + skin;
			if (splash != null) note.noteSplashData.texture = SPLASHES + splash;
		}
	}

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		updateVideo(elapsed);
		if (play == null || play.endingSong) return;

		var pos:Float = Conductor.songPosition;
		if (lazyChars != null) lazyChars.update();
		while (nextPlan < imagePlan.length && imagePlan[nextPlan].step * stepMs <= pos)
			loader.request(img(imagePlan[nextPlan++].keys));
		if (quiet(pos) || urgent(pos)) loader.update();

		// disparos de Cuphead: mientras esta en idle-alt, uno cada 0,15 s
		if (pewMode && dad != null && dad.getAnimationName().startsWith('idle-alt'))
		{
			pewTimer += elapsed;
			if (pewTimer >= 0.15)
			{
				pewTimer = 0;
				shootOnce();
			}
		}
		if (hadoken != null && hadokenHsp != 0) hadoken.x += hadokenHsp * elapsed * 120;

		var controls:Controls = Controls.instance;
		if (!play.cpuControlled && !play.paused)
		{
			if (canPressSpace && controls.justPressed('dodge') && dodgeIcon != null && dodgeIcon.alpha > 0.001)
			{
				pressedSpace = true;
				canPressSpace = false;
				useHudIcon(dodgeIcon);
			}
			if (controls.justPressed('attack') && cupheadAssets && parryOn) attackCup();
		}
		else if (play.cpuControlled && cupheadAssets && parryOn && pewMode) attackCup();
		#if debug if (backend.BetaTester.on && cupheadAssets && parryOn && pewMode && play.autoMechanics) attackCup(); #end

		if (battleMode && boyfriend != null)
			boyfriend.y = 1248.7 + Math.sin((pos / 1000) * (Conductor.bpm / 60) * 2.5) * 20;
		if (nmSans != null)
			nmSans.y = Math.sin((pos / 1000) * (Conductor.bpm / 60) * 2.5) * 20 - 95;

		updateSansBar(elapsed);
		if (fog != null) fog.advance(elapsed);
		updateFilters(pos);
		if (faceOpponent && dad != null) aimCamera(true);
	}

	function quiet(pos:Float):Bool
	{
		while (noteIndex < noteTimes.length && noteTimes[noteIndex] < pos - 150) noteIndex++;
		return noteIndex >= noteTimes.length || noteTimes[noteIndex] > pos + 400;
	}

	function urgent(pos:Float):Bool
	{
		for (s in needSteps)
		{
			var t:Float = s * stepMs - pos;
			if (t > 0 && t < 1500) return true;
		}
		return false;
	}

	/** Cromatica (chromVal) y brillo (bendy): solo con el shader puesto cuando hace algo. */
	function updateFilters(pos:Float)
	{
		if (chromBright == null) return;
		var bright:Float = defaultBrightVal;
		if (brightSpeed != 0) bright = defaultBrightVal + Math.sin((pos / 1000) * (Conductor.bpm / 60) * brightSpeed) * brightMagnitude;
		var want:Bool = chromVal > 0.00001 || bright != 0;
		chromBright.rOffset.value = [chromVal];
		chromBright.bOffset.value = [-chromVal];
		chromBright.brightness.value = [bright];
		if (want != filtersOn)
		{
			filtersOn = want;
			applyFilters();
		}
	}

	function applyFilters()
	{
		for (cam in [camGame, camHUD, camOverlay]) cam.filters = filtersOn ? [chromFilter] : null;
		if (fogFilter != null) camGame.filters = filtersOn ? [chromFilter, fogFilter] : [fogFilter];
	}

	/** 3075: el fork le pone a camGame la cromatica, el brillo y la niebla, en ese orden. */
	function startFog()
	{
		if (chromBright == null || fog != null) return;
		fog = new FogShader();
		fogFilter = new ShaderFilter(fog);
		applyFilters();
	}

	/** En el final no hay barra de vida, ni su marco, ni iconos: solo el marcador y el tiempo. */
	function hideHealthBar()
	{
		play.healthBar.visible = false;
		play.iconP1.visible = play.iconP2.visible = false;
		if (bendyBarOverlay != null) bendyBarOverlay.visible = false;
	}

	// ------------------------------------------------------------------ pasos
	override function stepHit()
	{
		// con un paron se pueden saltar pasos: se hacen todos los que falten, en orden
		if (curStep <= lastStep) return;
		var from:Int = lastStep + 1;
		lastStep = curStep;
		for (s in from...curStep + 1) doStep(s);
		if (!play.replaying)
			for (plan in videoPlan()) if (curStep >= plan.step - VIDEO_LEAD && from <= plan.step - VIDEO_LEAD) prepareVideo(plan.name);
		setGameOver();
	}

	function doStep(s:Int)
	{
		if (PEW_STEPS.contains(s)) startCupheadShoot();
		if (CUTOUT_STEPS.contains(s)) triggerJumpscare();
		dodgeAt(s, CUP_DODGES, function(lead) startDodge('cuphead', lead));
		dodgeAt(s, SANS_DODGES, function(lead) startDodge('sans', lead));
		switch (s)
		{
			case 501:
				playVideo('doubleDown');
				subtitle('I Double Down!', 0.75);
			case 766:
				changeChars(s);
				cupMad();
			case 1023:
				setCams(false);
				FlxG.sound.play(Paths.sound(SND + 'sans/countdown'), 0.75);
				defaultCamZoom = 0.9;
			case 1024:
				sansAct();
			case 1025:
				snapCamera(true);
				setCams(true);
				FlxG.sound.play(Paths.sound(SND + 'sans/countdown'), 0.75);
				// los dos, como en el fork (atacar a Sans abre alli la genocida; aqui no hace nada)
				setIcons(1);
				placeSansMechs();
			case 1265:
				faceOpponent = true;
				if (hall != null) FlxTween.tween(hall, {alpha: 0}, 0.75);
			case 1269:
				if (dad.hasAnimation('snap')) dad.playAnim('snap', true);
				dad.specialAnim = true;
			case 1273:
				if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.1);
				tweenZoom(defaultCamZoom + 0.2, 0.1);
				setIcons(0);
			case 1277 | 1534:
				camGame.visible = false;
				camHUD.visible = false;
				FlxG.sound.play(Paths.sound(SND + 'sans/countdown'), 0.75);
			case 1278:
				battleAct();
			case 1281:
				FlxG.sound.play(Paths.sound(SND + 'sans/countdown'), 0.75);
				snapCamera(true);
				setCams(true);
			case 1527:
				tweenZoom(defaultCamZoom + 0.1, 0.1);
			case 1535:
				hallAgain();
			case 1537:
				setCams(true);
				FlxG.sound.play(Paths.sound(SND + 'sans/countdown'), 0.75);
				setIcons(1);
			case 1786:
				waterfallAct();
			case 2044:
				camGame.visible = false;
				if (sansBar != null) sansBar.visible = false;
			case 2046:
				guitarAct();
			case 2050:
				camGame.visible = true;
				guitarOverlayOn = true;
			case 2306:
				bendyAct();
				setIcons(1);
			case 3050:
				// el ultimo recorte ya paso: fuera antes del final
				freeCutouts();
			case 3075:
				finaleAct();
			case 3135:
				if (ClientPrefs.data.flashing) camGame.flash(FlxColor.BLACK, 0.2);
				camHUD.visible = true;
				canPause = true;
			case 3331:
				nightmareChrom = true;
				nightmareShake = true;
				if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.25);
				if (nmSans != null) nmSans.alpha = 1;
				if (portals.length > 2) portals[2].visible = false;
				if (circles.length > 0) circles[0].alpha = 1;
				FlxG.sound.play(Paths.sound(SND + 'sans/ping'), 0.6);
			case 3363:
				if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.25);
				if (nmBendy != null) nmBendy.alpha = 1;
				if (circles.length > 2) circles[2].alpha = 1;
				if (portals.length > 0) portals[0].visible = false;
				FlxG.sound.play(Paths.sound(SND + 'bendy/flash'), 0.45);
			case 3379:
				dad.visible = true;
				dad.setPosition(-406, 234);
				if (portals.length > 1) portals[1].visible = false;
				if (circles.length > 1) circles[1].alpha = 1;
				if (poofFx != null)
				{
					poofFx.alpha = 1;
					poofFx.setPosition(dad.x - 350, dad.y);
					poofFx.animation.play('play', true);
				}
				FlxG.sound.play(Paths.sound(SND + 'cup/poof'), 0.8);
			case 3587:
				// el grito del final: tapa la escena (camGame fuera) y tiembla
				nightmareChrom = false;
				camGame.visible = false;
				playVideo('finalScream');
				if (ClientPrefs.data.flashing)
				{
					camAura.shake(0.01, 1);
					camHUD.shake(0.01, 1);
				}
			case 3604:
				FlxTween.tween(camHUD, {alpha: 0}, 0.5);
		}
	}

	function setCams(visible:Bool)
	{
		camGame.visible = visible;
		camHUD.visible = visible;
		camAura.visible = visible;
		camOverlay.visible = visible;
	}

	/** La camara, de golpe a su sitio: el del rival, el de BF o (sin decirlo) el del turno. */
	function snapCamera(?isDad:Null<Bool>)
	{
		if (isDad == null) aimSection();
		else
		{
			aimCamera(isDad);
			baseFollow.set(camFollow.x, camFollow.y);
		}
		camGame.zoom = defaultCamZoom;
		camGame.snapToTarget();
	}

	function tweenZoom(to:Float, time:Float)
	{
		if (zoomTween != null) zoomTween.cancel();
		zoomTween = FlxTween.tween(play, {defaultCamZoom: to}, time);
	}

	/** Cambia a los personajes de este paso (LazyCharacters los tiene ya cargados). */
	function changeChars(step:Int)
	{
		for (c in charChanges())
			if ((c[0] : Int) == step)
			{
				lazyChars.change(c[1], c[2], Conductor.songPosition);
				plainAlts(step, c[1]);
			}
	}

	/** Las notas "alt" de quien no tiene esas poses (los pesadilla) las canta con las suyas, como en el fork: sin esto se queda quieto. */
	function plainAlts(step:Int, who:String)
	{
		var char:Character = who == 'dad' ? dad : boyfriend;
		if (char == null || char.hasAnimation('singUP-alt')) return;
		var until:Float = Math.POSITIVE_INFINITY;
		for (c in charChanges())
			if (c[1] == who && (c[0] : Int) > step) until = Math.min(until, (c[0] : Int) * stepMs);
		for (note in play.notes.members.concat(play.unspawnNotes))
			if (note != null && note.animSuffix == '-alt' && note.mustPress == (who != 'dad') && note.strumTime < until) note.animSuffix = '';
	}

	/** Uno de los personajes de mas (Cuphead de la cascada, Sans y Bendy pesadilla), detras de BF. */
	function makeExtra(name:String):Character
	{
		loader.ensure(lazyChars.imagesOf(name));
		var char:Character = new Character(0, 0, name);
		char.x += char.positionArray[0];
		char.y += char.positionArray[1];
		midLayer.add(char);
		return char;
	}

	// ------------------------------------------------------------------ actos
	function sansAct()
	{
		cupheadAssets = false;
		pewMode = false;
		parryOn = false;
		chromVal = 0;
		changeChars(1024);
		loader.ensure(img(SANS_IMAGES));

		// fuera Cuphead: fondos, motas, lluvia, balas, su HUD
		for (spr in cupBG.concat(keepRain ? [] : cupRain).concat([cupFront, hadoken, card, cardMeter]))
			destroySprite(spr);
		cupBG = [];
		if (!keepRain) cupRain = [];
		cupFront = hadoken = card = cardMeter = null;
		if (cupBarOverlay != null)
		{
			play.uiGroup.remove(cupBarOverlay, true);
			cupBarOverlay.destroy();
			cupBarOverlay = null;
		}
		attackIcon.alpha = 0;
		dodgeIcon.alpha = 0;
		attackIcon.animation.play('idle');
		attackIcon.offset.set(0, 0);
		// las balas verdes vuelven en la cascada (cupSing): esas se quedan
		for (spr in liveBullets.copy()) destroySprite(spr);
		liveBullets = [];
		loader.free(img(CUP_IMAGES.filter(function(k) return k != 'cup/bull/GreenShit')
			.concat(keepRain ? ANGRY_IMAGES.slice(0, 3) : ANGRY_IMAGES)));

		// las flechas del jugador pasan a las normales; las del rival siguen con las de Cuphead
		for (strum in play.playerStrums) strum.texture = NOTES + 'NOTE_assets';
		dad.idleSuffix = '-alt';
		dad.recalculateDanceIdle();
		dad.dance();

		hall = makeSprite('sans/hall');
		hall.setGraphicSize(Std.int(hall.width * 1.5));
		hall.screenCenter();
		hall.x -= 300;
		bgLayer.add(hall);

		play.timeBar.setColors(0xff254b78, 0xff7e7e7e);
		play.healthBar.visible = false;
		play.iconP1.visible = false;
		play.iconP2.visible = false;
		buildSansBar();

		if (alarm == null) buildSansMechs();
	}

	/** La alarma de huesos de Sans y el BF que esquiva (Nightmare los crea al empezar, como el fork). */
	function buildSansMechs()
	{
		alarm = new FlxSprite();
		alarm.frames = Paths.getSparrowAtlas(IMG + 'sans/Mechs/BoneAttacks');
		alarm.animation.addByPrefix('play', 'Alarm instance 1', 24, false);
		alarm.animation.addByPrefix('DIE', 'Bones boi instance 1', 24, false);
		alarm.setGraphicSize(Std.int(alarm.width * 2));
		alarm.updateHitbox();
		alarm.antialiasing = ClientPrefs.data.antialiasing;
		alarm.alpha = 0.0001;
		fgLayer.add(alarm);
		bfDodge = new FlxSprite();
		bfDodge.frames = Paths.getSparrowAtlas(IMG + 'sans/Mechs/DodgeAnims');
		bfDodge.animation.addByPrefix('Dodge', 'Dodge instance 1', 24, false);
		bfDodge.updateHitbox();
		bfDodge.antialiasing = ClientPrefs.data.antialiasing;
		bfDodge.alpha = 0.0001;
		fgLayer.add(bfDodge);
	}

	function placeSansMechs()
	{
		if (alarm != null) alarm.setPosition(boyfriend.x - 175, boyfriend.y - 100);
		if (bfDodge != null) bfDodge.setPosition(boyfriend.x, boyfriend.y);
	}

	/** Barra de Sans: fondo rojo, KR magenta y vida amarilla de izquierda a derecha, con su marco. */
	function buildSansBar()
	{
		var down:Bool = ClientPrefs.data.downScroll;
		sansBar = new FlxSpriteGroup(350, down ? 50 : 648);
		sansBar.add(new FlxSprite().makeGraphic(612, 20, 0xffff0000));
		sansBarKr = new FlxSprite().makeGraphic(1, 20, 0xffff00ff);
		sansBarKr.origin.set(0, 0);
		sansBar.add(sansBarKr);
		sansBarHp = new FlxSprite().makeGraphic(1, 20, 0xffffff00);
		sansBarHp.origin.set(0, 0);
		sansBar.add(sansBarHp);
		sansBar.scrollFactor.set();
		sansBar.visible = !Curses.hudHidden();
		var index:Int = play.uiGroup.members.indexOf(play.healthBar) + 1;
		play.uiGroup.insert(index, sansBar);
		sansBarOverlay = makeSprite('UI/bars/sanshealthbar');
		sansBarOverlay.screenCenter(X);
		sansBarOverlay.x += 5;
		sansBarOverlay.y = down ? 35 : 633.68;
		sansBarOverlay.visible = !Curses.hudHidden();
		play.uiGroup.insert(index + 1, sansBarOverlay);
		kr = play.health;
	}

	function updateSansBar(elapsed:Float)
	{
		if (sansBar == null || !sansBar.visible) return;
		var hp:Float = FlxMath.bound(play.health, 0, 2);
		// KR: lo perdido se queda en magenta y baja poco a poco hasta la vida
		if (hp > kr) kr = hp;
		if (kr > 2) kr = 2;
		if (kr > hp) kr = Math.max(hp, kr - elapsed * 0.35);
		sansBarKr.scale.x = Math.max(0.0001, 612 * kr / 2);
		sansBarHp.scale.x = Math.max(0.0001, 612 * hp / 2);
	}

	function destroySansBar()
	{
		for (spr in [sansBar, sansBarOverlay])
		{
			if (spr == null) continue;
			play.uiGroup.remove(spr, true);
			spr.destroy();
		}
		sansBar = null;
		sansBarOverlay = null;
	}

	/** La caja de Undertale y la de la guitarra, en el fork (0x5b7f00). */
	static inline final BATTLE_X:Float = -600;
	static inline final BATTLE_Y:Float = -200;

	function battleAct()
	{
		defaultCamZoom = 0.35;
		faceOpponent = false;
		changeChars(1278);
		loader.ensure(img(BATTLE_IMAGES));
		battleMode = true;
		battle = makeSprite('sans/battleUI/battle');
		battle.setPosition(BATTLE_X, BATTLE_Y);
		battle.setGraphicSize(Std.int(battle.width * 2));
		battle.updateHitbox();
		bgLayer.add(battle);
	}

	function hallAgain()
	{
		if (hall != null) hall.alpha = 1;
		defaultCamZoom = 0.9;
		battleMode = false;
		destroySprite(battle);
		battle = null;
		loader.free(img(BATTLE_IMAGES));
		changeChars(1535);
		snapCamera(true);
	}

	function waterfallAct()
	{
		if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.75);
		defaultCamZoom = 0.9;
		battleMode = false;
		loader.ensure(img(WF_IMAGES));
		destroySprite(hall);
		hall = null;
		waterfall = makeSprite('sans/Waterfall');
		waterfall.setGraphicSize(Std.int(waterfall.width * 1.75));
		waterfall.screenCenter();
		waterfall.x -= 300;
		waterfall.y += 100;
		bgLayer.add(waterfall);
		cupheadWF = makeExtra('co-cupheadWF');
		changeChars(1786);
		snapCamera(true);
		// ya no hay huesos
		destroySprite(alarm);
		destroySprite(bfDodge);
		alarm = bfDodge = null;
		boyfriend.alpha = 1; // si se corta esquivando, nadie mas lo devuelve
		loader.free(img(['sans/hall', 'sans/Mechs/BoneAttacks', 'sans/Mechs/DodgeAnims']));
	}

	function guitarAct()
	{
		loader.ensure(img(GUITAR_IMAGES));
		destroySprite(waterfall);
		waterfall = null;
		if (cupheadWF != null)
		{
			midLayer.remove(cupheadWF, true);
			cupheadWF.destroy();
			cupheadWF = null;
		}
		dad.alpha = 0;
		changeChars(2046);
		destroySansBar();
		loader.free(img(['sans/Waterfall', 'UI/bars/sanshealthbar']).concat(lazyChars.imagesOf('co-cupheadWF')));
		battle = makeSprite('sans/battleUI/GUITAR');
		battle.setPosition(BATTLE_X, BATTLE_Y);
		battle.setGraphicSize(Std.int(battle.width * 2));
		battle.updateHitbox();
		bgLayer.add(battle);
		defaultCamZoom = 0.35;
		snapCamera();

		guitarOverlay = makeSprite('UI/guitarOverlays/green');
		guitarOverlay.setGraphicSize(Std.int(guitarOverlay.width * 2));
		guitarOverlay.updateHitbox();
		guitarOverlay.screenCenter();
		guitarOverlay.scrollFactor.set();
		guitarOverlay.alpha = 0.0001;
		guitarOverlay.cameras = [camAura];
		fgLayer.add(guitarOverlay);
	}

	/** bpmFade: en cada beat de la guitarra, el siguiente color a 0,2. */
	function bpmFade()
	{
		if (guitarOverlay == null) return;
		guitarColor = (guitarColor + 1) % GUITAR_COLORS.length;
		guitarOverlay.loadGraphic(Paths.image(IMG + 'UI/guitarOverlays/' + GUITAR_COLORS[guitarColor]));
		guitarOverlay.setGraphicSize(Std.int(guitarOverlay.frameWidth * 2));
		guitarOverlay.alpha = 0.2;
		guitarOverlay.updateHitbox();
		guitarOverlay.screenCenter();
	}

	function bendyAct()
	{
		if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.35);
		loader.ensure(img(BENDY_IMAGES));
		defaultBrightVal = -0.08;
		brightSpeed = 0.5;
		brightMagnitude = 0.05;
		destroySprite(battle);
		battle = null;
		guitarOverlayOn = false;
		destroySprite(guitarOverlay);
		guitarOverlay = null;
		loader.free(img(GUITAR_IMAGES));
		defaultCamZoom = 0.56;

		// StageBG 'bendy' (x2) y StageFG 'bendy'
		var back:FlxSprite = makeSprite('bendy/BACKBACKgROUND');
		back.setGraphicSize(Std.int(back.width * 2));
		back.updateHitbox();
		back.screenCenter();
		back.x -= 200;
		back.y -= 160;
		back.scrollFactor.set(0.8, 0.8);
		var bg:FlxSprite = makeSprite('bendy/BackgroundwhereDEEZNUTSfitINYOmOUTH');
		bg.setGraphicSize(Std.int(bg.width * 2));
		bg.updateHitbox();
		bg.screenCenter();
		bg.scrollFactor.set(0.91, 0.91);
		var sammy:FlxSprite = makeAtlas('bendy/third/SammyBg', 'sam', 'Sam instance', 24, false);
		sammy.setPosition(180, 225);
		fitNoHitbox(sammy, F_SAMMY, 1.1);
		sammy.animation.play('sam');
		var mid:FlxSprite = makeSprite('bendy/MidGrounUTS');
		mid.setGraphicSize(Std.int(mid.width * 2));
		mid.updateHitbox();
		mid.screenCenter();
		mid.scrollFactor.set(0.95, 0.95);
		for (spr in [back, bg, sammy, mid])
		{
			bgLayer.add(spr);
			bendyLayers.push(spr);
		}
		var fore:FlxSprite = makeSprite('bendy/ForegroundEEZNUTS');
		fore.updateHitbox();
		fore.screenCenter();
		fore.x += 1000;
		fore.scrollFactor.set(1.1, 1.1);
		// los carniceros en sombra, abajo (como en Last Reel de Indie Cross): bailan en cada pulso
		var gang:FlxSprite = makeAtlas('bendy/third/Butchergang_Bg', 'dance', 'Symbol 1 instance 1', 24, false);
		gang.setPosition(-1450, 655);
		gang.setGraphicSize(Std.int(gang.width * 3));
		gang.updateHitbox();
		gang.scrollFactor.set(0.95, 0.95);
		gang.animation.play('dance');
		bendyGang = gang;
		bendySammy = sammy;
		for (spr in [fore, gang])
		{
			fgLayer.add(spr);
			bendyFront.push(spr);
		}

		play.timeBar.setColors(0xff1e1e1e, 0xff7e7e7e);
		changeChars(2306);
		dad.alpha = 1;
		boyfriend.setPosition(700, 710);
		dad.setPosition(-340, 170);
		snapCamera(true);

		var hb = play.healthBar;
		hb.visible = !Curses.hudHidden();
		play.iconP1.visible = play.iconP2.visible = !Curses.hudHidden();
		bendyBarOverlay = makeSprite('UI/bars/bendyhealthbar');
		bendyBarOverlay.screenCenter(X);
		bendyBarOverlay.y = ClientPrefs.data.downScroll ? -35 : FlxG.height * 0.8565 - 49;
		bendyBarOverlay.visible = !Curses.hudHidden();
		play.uiGroup.insert(play.uiGroup.members.indexOf(hb) + 1, bendyBarOverlay);

		// la tinta y los recortes, en el HUD
		inkObj = new FlxSprite();
		inkObj.scrollFactor.set();
		inkObj.alpha = 0;
		inkObj.cameras = [camHUD];
		add(inkObj);
		buildCutout();
	}

	/** triggerJumpscare: uno de los cuatro recortes al azar, con su sonido. */
	function triggerJumpscare()
	{
		buildCutout();
		FlxG.sound.play(Paths.sound(SND + 'bendy/cutout'), 0.45);
		var i:Int = FlxG.random.int(0, 3);
		cutout.setPosition(CUTOUT_POS[i][0], CUTOUT_POS[i][1]);
		if (play.distractionsHidden()) return; // carta o bloque verde: suena, pero no tapa nada
		cutout.alpha = 1;
		cutout.animation.play('cut$i', true);
	}

	/** Los recortes (128 MB): se crean al entrar Bendy, con el destello, a alpha 0,0001 (se dibujan: la textura sube
	 * a la grafica ahi y no en el primer susto). */
	function buildCutout()
	{
		if (cutout == null)
		{
			loader.ensure(img(CUTOUT_IMAGES));
			cutout = new FlxSprite();
			cutout.frames = Paths.getSparrowAtlas(IMG + 'bendy/Cutouts/BendyCutouts');
			for (i in 0...4) cutout.animation.addByPrefix('cut$i', '0${i + 1} instance 1', 24, false);
			// setGraphicSize(FlxG.width / 2) sobre el primer fotograma del atlas (304 de ancho)
			cutout.scale.set(640 / 304, 640 / 304);
			cutout.animation.play('cut0');
			cutout.animation.stop();
			@:privateAccess cutout.frame = cutout.frames.frames[0];
			cutout.updateHitbox();
			cutout.scrollFactor.set();
			cutout.antialiasing = ClientPrefs.data.antialiasing;
			cutout.cameras = [camHUD];
			cutout.alpha = 0.0001;
			cutout.animation.finishCallback = function(_) cutout.alpha = 0.0001;
			cutout.setPosition(CUTOUT_POS[0][0], CUTOUT_POS[0][1]);
			add(cutout);
		}
	}

	function freeCutouts()
	{
		if (cutout != null)
		{
			remove(cutout, true);
			cutout.destroy();
			cutout = null;
		}
		loader.free(img(CUTOUT_IMAGES));
	}

	function finaleAct()
	{
		loader.ensure(img(FINALE_IMAGES));
		defaultCamZoom = 0.56;
		camHUD.visible = false;
		canPause = false;
		playVideo('finaleOne');
		defaultBrightVal = brightSpeed = brightMagnitude = 0;

		// fuera Bendy
		for (spr in bendyLayers.concat(bendyFront)) destroySprite(spr);
		bendyLayers = [];
		bendyFront = [];
		bendyGang = bendySammy = null;
		if (inkObj != null)
		{
			remove(inkObj, true);
			inkObj.destroy();
			inkObj = null;
		}
		loader.free(img(BENDY_IMAGES.filter(function(k) return k != 'UI/bars/bendyhealthbar')));

		// StageBG 'finale': el fondo x3,5 y 50 portales rojos; FinaleFG: los tres portales y sus circulos
		var bg:FlxSprite = makeSprite('finale/BGs/BG');
		bg.updateHitbox();
		bg.screenCenter();
		bg.scale.set(3.5, 3.5);
		bgLayer.add(bg);
		finaleBG.push(bg);
		for (i in 0...RED_PORTAL_X.length)
		{
			var red:FlxSprite = makeAtlas('hidden/portals/portalRed', 'play', 'Idle i', 24, true);
			red.animation.play('play', true, false, FlxG.random.int(0, 8));
			red.setPosition(RED_PORTAL_X[i], RED_PORTAL_Y[i] + 85);
			red.scale.set(1 / F_BENDY, 1 / F_BENDY);
			red.updateHitbox();
			red.x = RED_PORTAL_X[i];
			red.y = RED_PORTAL_Y[i] + 85;
			bgLayer.add(red);
			finaleBG.push(red);
		}
		var colors:Array<String> = ['Yellow', 'Pink', 'Blue'];
		for (i in 0...3)
		{
			var portal:FlxSprite = makeAtlas('hidden/portals/portal' + colors[i], 'play', 'Idle i', 24, true);
			portal.animation.play('play');
			portal.screenCenter();
			switch (i)
			{
				case 0:
					portal.y -= 250;
					portal.x -= 75;
					portal.scale.set(3.5, 3.5);
				case 1:
					portal.x -= 950;
					portal.scale.set(2, 2);
				case 2:
					portal.scale.set(2, 2);
					portal.x += 850;
			}
			bgLayer.add(portal);
			portals.push(portal);
		}
		var who:Array<String> = ['Sans', 'Cup', 'Bendy'];
		var at:Array<FlxSprite> = [portals[2], portals[1], portals[0]];
		for (i in 0...3)
		{
			var circle:FlxSprite = makeSprite('images/menus/title/${who[i]}Circle');
			circle.setGraphicSize(Std.int(circle.width / 1.196));
			circle.updateHitbox();
			circle.x = at[i].x - (i == 2 ? 180 : 135);
			circle.y = at[i].y - 75;
			var s:Float = i == 2 ? 2 : 1.5;
			circle.scale.set(s, s);
			circle.alpha = 0;
			FlxTween.angle(circle, 0, -360, 6, {type: PINGPONG});
			bgLayer.add(circle);
			circles.push(circle);
		}
		poofFx = makeAtlas('finale/FX/daPoof', 'play', 'poof', 24, false);
		poofFx.scale.set(1 / F_BENDY, 1 / F_BENDY);
		poofFx.updateHitbox();
		poofFx.alpha = 0.0001;
		poofFx.animation.finishCallback = function(_) poofFx.alpha = 0.0001;
		fgLayer.add(poofFx);

		nmBendy = makeExtra('co-nmBendyFinal');
		nmBendy.alpha = 0.0001;
		nmSans = makeExtra('co-NMSans');
		nmSans.alpha = 0.0001;
		changeChars(3075);
		dad.visible = false;
		nightmareFocus = true;
		hideHealthBar();
		startFog();
		snapCamera(false);
	}

	function killBullet(spr:FlxSprite)
	{
		liveBullets.remove(spr);
		destroySprite(spr);
	}

	function destroySprite(spr:FlxSprite)
	{
		if (spr == null) return;
		FlxTween.cancelTweensOf(spr);
		for (group in [bgLayer, midLayer, fgLayer]) if (group != null) group.remove(spr, true);
		remove(spr, true);
		spr.destroy();
	}

	// ------------------------------------------------------------------ Cuphead
	/** startCupheadShoot: Cuphead se pone a disparar (idle-alt) hasta que le atacan. */
	function startCupheadShoot()
	{
		if (!cupheadAssets || dad == null) return;
		if (!dad.getAnimationName().contains('hit'))
		{
			dad.playAnim('idle-alt', true);
			dad.idleSuffix = '-alt';
			dad.dance();
		}
		pewMode = true;
		healing(false);
	}

	/** Sin curarse mientras Cuphead dispara (canheal): alli actuan la carta naranja, su bloque y la Ice Flower, como donde nunca se cura. */
	function healing(on:Bool)
	{
		canHeal = on;
		play.healsOff = play.noHealing = !on;
	}

	function shootOnce()
	{
		var mid:FlxPoint = dad.getMidpoint();
		var flash:FlxSprite = makeAtlas('cup/bull/Cupheadshoot', 'fire', 'BulletFlashFX instance 1');
		flash.scale.set(1 / F_CUP, 1 / F_CUP);
		flash.offset.set(flash.frameWidth / 2, flash.frameHeight / 2);
		flash.setPosition(mid.x + 324 - 5, mid.y - 27);
		flash.animation.play('fire');
		flash.animation.finishCallback = function(_) killBullet(flash);
		fgLayer.add(flash);
		liveBullets.push(flash);

		var shot:FlxSprite = makeAtlas('cup/bull/Cupheadshoot', 'fire', 'BulletFX_H-Tween_02 instance 1');
		shot.scale.set(1 / F_CUP, 1 / F_CUP);
		var realY:Float = pewOrder == 1 ? 25 : (pewOrder == 2 ? -40 : 0);
		pewOrder = (pewOrder + 1) % 3;
		shot.offset.set(shot.frameWidth / 2, shot.frameHeight / 2 + realY);
		shot.setPosition(mid.x + 760 - 55, mid.y - 40 - 85);
		shot.animation.play('fire');
		var hit:Bool = false;
		shot.animation.callback = function(name:String, frame:Int, index:Int)
		{
			if (frame == 6 && !hit)
			{
				hit = true;
				if (!play.cpuControlled)
				{
					healthTween(-0.0475 * pewScale);
					if (pewHits >= 10) pewScale += 0.15;
					pewHits++;
				}
			}
		};
		shot.animation.finishCallback = function(_) killBullet(shot);
		fgLayer.add(shot);
		liveBullets.push(shot);
		mid.put();
		FlxG.sound.play(Paths.sound(SND + 'cup/attacks/pea' + FlxG.random.int(0, 5)), 0.45);
	}

	/** Bala verde (pewpewMothaFucka: Cuphead; cupSing: el de la cascada): quita 0,035 si queda vida de sobra. */
	function chaser(from:Character, minPercent:Float, volume:Float)
	{
		if (from == null) return;
		var mid:FlxPoint = from.getMidpoint();
		var bullet:FlxSprite = new FlxSprite();
		bullet.frames = Paths.getSparrowAtlas(IMG + 'cup/bull/GreenShit');
		bullet.animation.addByPrefix('fire', 'GreenShit0' + FlxG.random.int(1, 2), 24, false);
		bullet.antialiasing = ClientPrefs.data.antialiasing;
		bullet.animation.play('fire');
		bullet.offset.set(bullet.frameWidth / 2, bullet.frameHeight / 2);
		bullet.setPosition(mid.x + 707, mid.y - 19);
		mid.put();
		var hit:Bool = false;
		bullet.animation.callback = function(name:String, frame:Int, index:Int)
		{
			if (frame == 12 && !hit)
			{
				hit = true;
				if (play.health / 2 * 100 > minPercent) healthTween(play.rosaryStops(play.health, play.health - 0.035) - play.health);
			}
		};
		bullet.animation.finishCallback = function(_) killBullet(bullet);
		fgLayer.add(bullet);
		liveBullets.push(bullet);
		FlxG.sound.play(Paths.sound(SND + 'cup/attacks/chaser' + FlxG.random.int(0, 4)), volume);
	}

	/** attackHandler('cup'): con la carta, Shift; a los 0,3 s Cuphead recibe y deja de disparar. */
	function attackCup()
	{
		parryOn = false;
		if (boyfriend.hasAnimation('attack'))
		{
			boyfriend.playAnim('attack', true);
			boyfriend.specialAnim = true;
		}
		useHudIcon(attackIcon);
		if (card != null)
		{
			card.animation.play('use', true);
			card.animation.finishCallback = function(name:String)
			{
				if (name != 'use') return;
				card.alpha = 0.0001;
				if (cardMeter != null) cardMeter.alpha = 1;
			};
		}
		new FlxTimer().start(0.3, function(_)
		{
			if (dad == null || !cupheadAssets) return;
			chromPulse(0.01, 0.001, 0.3);
			dad.idleSuffix = '';
			dad.specialAnim = false;
			healthTween(0.5);
			if (dad.hasAnimation('hit'))
			{
				dad.playAnim('hit', true);
				dad.specialAnim = true;
			}
			else dad.dance();
			FlxG.sound.play(Paths.sound(SND + 'cup/hurt'), 0.75);
			pewMode = false;
			healing(true);
			pewHits = 0;
			pewScale = 1;
		});
	}

	function chromPulse(from:Float, to:Float, time:Float)
	{
		FlxTween.cancelTweensOf(this, ['chromVal']);
		chromVal = from;
		FlxTween.tween(this, {chromVal: to}, time);
	}

	function healthTween(amount:Float)
	{
		if (healthTweenObj != null) healthTweenObj.cancel();
		healthTweenObj = play.smoothHealth(amount, 0.1, FlxEase.cubeInOut);
	}

	// ------------------------------------------------------------------ esquivas
	/**
	 * Lanza las esquivas de `steps` al llegar su paso. Con las Cat Ears, medio segundo antes (o en cuanto acabe la anterior o el cambio de
	 * acto, si caen en medio): `start` recibe los segundos que faltan hasta su sitio, y el golpe llega cuando siempre.
	 */
	function dodgeAt(s:Int, steps:Array<Int>, start:Float->Void)
	{
		var early:Int = Math.round(play.warnAhead() * 1000 / Conductor.stepCrochet);
		for (at in steps)
		{
			if (at < s || at > s + early || dodgeEvent || dodgesDone.contains(at)) continue;
			if (at > s && Lambda.exists(needSteps, act -> act >= s && act <= at)) continue;
			dodgesDone.push(at);
			start((at - s) * Conductor.stepCrochet / 1000);
		}
	}

	/** Si el ataque se esquiva: se ha pulsado, lo hace el bot (con `-nododge`, no) o lo hacen la carta o el bloque cafe. */
	function dodgesIt():Bool
	{
		var dodged:Bool = pressedSpace || (play.autoMechanics && !noDodge) || play.autoDodge();
		if (!dodged) play.attackHits++;
		#if debug
		trace('ESQUIVA $dodgeType a ${Math.round(Conductor.songPosition) / 1000}s: ${dodged ? 'si' : 'NO'}');
		#end
		return dodged;
	}

	/** dodgeAttackEvent: el hadoken de Cuphead o los huesos de Sans; Espacio a tiempo (o bot) y se esquiva. */
	function startDodge(type:String, lead:Float = 0)
	{
		if (dodgeEvent) return;
		if (type == 'cuphead' && !cupheadAssets) return;
		dodgeEvent = true;
		dodgeType = type;
		pressedSpace = false;
		canPressSpace = true;
		canPause = false;
		var waitTime:Float = 1;
		if (type == 'sans')
		{
			FlxG.sound.play(Paths.sound(SND + 'sans/notice'), 0.6);
			if (alarm != null)
			{
				alarm.alpha = 1;
				alarm.animation.play('play', true);
			}
			waitTime = Conductor.crochet / 500 + lead;
		}
		else
		{
			waitTime = 0.7 + lead;
			if (lead > 0) play.earsCue();
			later(lead, function()
			{
				if (!dad.hasAnimation('attack2')) return;
				dad.playAnim('attack2', true);
				dad.specialAnim = true;
			});
			new FlxTimer().start(0.5 + lead, function(_)
			{
				if (hadoken == null) return;
				var mid:FlxPoint = dad.getMidpoint();
				hadoken.setPosition(mid.x, mid.y);
				mid.put();
				hadoken.alpha = 1;
				hadoken.animation.play('fire', true);
				hadokenHsp = 12;
				chromPulse(0.01, 0.001, 0.3);
				FlxG.sound.play(Paths.sound(SND + 'cup/shoot'));
			});
		}
		new FlxTimer().start(waitTime, function(_) endDodge());
	}

	/** En `time` segundos; con 0, ya. */
	function later(time:Float, action:Void->Void)
	{
		if (time > 0) new FlxTimer().start(time, function(_) action());
		else action();
	}

	function endDodge()
	{
		var type:String = dodgeType;
		canPressSpace = false;
		if (type == 'sans' && alarm != null)
		{
			alarm.alpha = 1;
			alarm.animation.play('DIE', true);
			alarm.animation.finishCallback = function(_) alarm.alpha = 0.0001;
			FlxG.sound.play(Paths.sound(SND + 'sans/sansattack'));
		}
		if (dodgesIt())
		{
			FlxG.sound.play(Paths.sound(SND + (type == 'sans' ? 'sans/dodge' : 'cup/dodge')));
			chromPulse(0.002, 0, 0.3);
			if (type == 'sans' && bfDodge != null)
			{
				bfDodge.setPosition(boyfriend.x, boyfriend.y);
				bfDodge.alpha = 1;
				bfDodge.animation.play('Dodge', true);
				boyfriend.alpha = 0.0001;
				bfDodge.animation.finishCallback = function(_)
				{
					bfDodge.alpha = 0.0001;
					boyfriend.alpha = 1;
				};
			}
			else if (boyfriend.hasAnimation('dodge'))
			{
				boyfriend.playAnim('dodge', true);
				boyfriend.specialAnim = true;
			}
		}
		else
		{
			if (type == 'sans')
			{
				healthTween(-1.0);
				if (boyfriend.hasAnimation('singUPmiss')) boyfriend.playAnim('singUPmiss', true);
				FlxG.sound.play(Paths.sound(SND + 'sans/hurt'));
			}
			else
			{
				healthTween(-1.4);
				if (boyfriend.hasAnimation('hurt'))
				{
					boyfriend.playAnim('hurt', true);
					boyfriend.specialAnim = true;
				}
				FlxG.sound.play(Paths.sound(SND + 'cup/hurt'));
			}
			camGame.shake(0.005);
		}
		new FlxTimer().start(0.6, function(_)
		{
			dodgeEvent = false;
			canPause = true;
			if (hadoken != null)
			{
				hadoken.alpha = 0.0001;
				hadokenHsp = 0;
			}
		});
	}

	// ------------------------------------------------------------------ notas
	override function goodNoteHit(note:Note)
	{
		switch (note.noteType)
		{
			case 'Parry':
				if (!note.isSustainNote && cupheadAssets)
				{
					parryOn = true;
					FlxG.sound.play(Paths.sound(SND + 'cup/parry'));
					if (card != null)
					{
						card.alpha = 1;
						card.animation.play('parry', true);
					}
					if (cardMeter != null) cardMeter.alpha = 0.0001;
				}
			case 'Ink':
				if (!note.isSustainNote) updateInkProg(1);
		}
		indieHud.hit(note);
		if (focusOnBF()) nudgeCamera(note.noteData);
	}

	override function opponentNoteHit(note:Note)
	{
		var sustain:Bool = note.isSustainNote;
		switch (note.noteType)
		{
			case 'pewpewMothaFucka':
				if (!sustain && cupheadAssets) chaser(dad, 35, 0.7);
			case 'cupSing':
				singExtra(cupheadWF, note);
				if (!sustain) chaser(cupheadWF, 25, 0.5);
			case 'nmSSing':
				singExtra(nmSans, note);
				idleBF('-alt');
			case 'nmBSing':
				singExtra(nmBendy, note);
				idleBF('-alt2');
			case 'BendyP':
				lightPortal(0);
			case 'CupP':
				lightPortal(1);
			case 'SansP':
				lightPortal(2);
			default:
				idleBF('');
		}
		if (nightmareShake)
		{
			camGame.shake(0.015, 0.1);
			camHUD.shake(0.005, 0.1);
		}
		if (!focusOnBF() && !dodgeEvent) nudgeCamera(note.noteData);
	}

	override function noteMissPress(direction:Int)
	{
		if (focusOnBF()) nudgeCamera(direction);
	}

	function singExtra(char:Character, note:Note)
	{
		if (char == null) return;
		var anim:String = play.singAnimations[Std.int(Math.abs(Math.min(play.singAnimations.length - 1, note.noteData)))];
		if (note.isSustainNote && char.getAnimationName() == anim) return;
		char.playAnim(anim, true);
		char.holdTimer = 0;
	}

	function idleBF(suffix:String)
	{
		if (boyfriend == null || boyfriend.idleSuffix == suffix) return;
		if (suffix != '' && !boyfriend.hasAnimation('idle' + suffix)) return;
		boyfriend.idleSuffix = suffix;
	}

	/** BendyP/CupP/SansP: el portal de quien canta a 1 y los otros a 0,5. */
	function lightPortal(index:Int)
	{
		for (i in 0...portals.length) portals[i].alpha = i == index ? 1 : 0.5;
	}

	/** updateInkProg: tinta en la pantalla (cuatro manchas) y a la quinta, muerte; a los 2 s se va. */
	function updateInkProg(num:Int)
	{
		FlxG.sound.play(Paths.sound(SND + 'bendy/inked'), 0.45);
		camGame.shake(0.03, 0.05);
		if (inkTimer != null) inkTimer.cancel();
		if (inkTween != null) inkTween.cancel();
		if (inkObj != null)
		{
			inkObj.alpha = play.distractionsHidden() ? 0 : 1; // carta o bloque verde: no se ve (la quinta mata igual)
			if (inkProg < 4)
			{
				inkObj.loadGraphic(Paths.image(IMG + 'bendy/Damage0' + (inkProg + 1)));
				inkObj.setGraphicSize(FlxG.width, FlxG.height);
				inkObj.updateHitbox();
				inkObj.screenCenter();
			}
		}
		inkProg += num;
		if (inkProg >= 5) healthTween(-2.0);
		inkTimer = new FlxTimer().start(2, function(_)
		{
			if (inkObj != null) inkTween = FlxTween.tween(inkObj, {alpha: 0}, 1.2);
			inkProg = 0;
		});
	}

	// ------------------------------------------------------------------ camara
	/** moveCamera del mod: la del rival es la de siempre; la de BF, un punto fijo por personaje (BF_CAMERA). */
	function aimCamera(isDad:Bool)
	{
		moveCamera(isDad);
		if (isDad) return;
		var point:Array<Float> = bfCamera();
		if (point != null) camFollow.setPosition(point[0], point[1]);
	}

	function bfCamera():Array<Float>
		return boyfriend == null ? null : BF_CAMERA.get(boyfriend.curCharacter);

	/** moveCameraSection del mod. */
	function aimSection()
	{
		var section = PlayState.SONG.notes[curSection];
		var opponentTurn:Bool = section != null && !section.mustHitSection;
		if (faceOpponent) aimCamera(true);
		else if (play.isCameraOnForcedPos) aimCamera(false);
		else if (nightmareFocus)
		{
			defaultCamZoom = opponentTurn ? 0.5 : 0.56;
			aimCamera(false);
		}
		else aimCamera(opponentTurn);
		baseFollow.set(camFollow.x, camFollow.y);
	}

	function focusOnBF():Bool
	{
		if (faceOpponent) return false;
		if (play.isCameraOnForcedPos || nightmareFocus) return true;
		var section = PlayState.SONG.notes[curSection];
		return section != null && section.mustHitSection;
	}

	/** triggerCamMovement: la camara se va 20 px hacia la flecha del que canta (el que enfoca). */
	function nudgeCamera(data:Int)
	{
		if (!ClientPrefs.data.camZooms && ClientPrefs.data.flashing == false) return;
		if (camMove != null) camMove.cancel();
		var tx:Float = baseFollow.x;
		var ty:Float = baseFollow.y;
		switch (data % 4)
		{
			case 0: tx -= 20;
			case 1: ty += 20;
			case 2: ty -= 20;
			case 3: tx += 20;
		}
		camMove = FlxTween.tween(camFollow, {x: tx, y: ty}, Conductor.crochet / 10000, {ease: FlxEase.circIn});
	}

	override function sectionHit()
	{
		if (camMove != null) camMove.cancel();
		aimSection();
	}

	override function beatHit()
	{
		// el mod vuelve a apuntar en cada pulso: el empujon hacia la flecha dura eso
		if (camMove != null) camMove.cancel();
		aimSection();
		if (bumpRate > 0 && curBeat % bumpRate == 0 && ClientPrefs.data.camZooms && camGame.zoom < 1.35)
		{
			camGame.zoom += 0.015 * bumpForce;
			camHUD.zoom += 0.015 * bumpForce;
		}
		if (guitarOverlayOn) bpmFade();
		if (bendySammy != null) bendySammy.animation.play('sam');
		if (bendyGang != null) bendyGang.animation.play('dance', true);
		if (nightmareChrom)
		{
			FlxTween.cancelTweensOf(this, ['chromVal']);
			chromVal = 0.015;
			FlxTween.tween(this, {chromVal: 0}, FlxG.random.float(0.05, 0.12));
		}
		for (char in [cupheadWF, nmSans, nmBendy])
			if (char != null && curBeat % char.danceEveryNumBeats == 0 && !char.getAnimationName().startsWith('sing') && !char.stunned)
				char.dance();
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName != 'setBumpRate') return;
		// v1 = cada cuantos beats ('42323' y parecidos: nunca); v2 = fuerza, si viene
		var rate:Null<Int> = Std.parseInt(value1);
		bumpRate = rate == null ? 0 : rate;
		if (flValue2 != null && !Math.isNaN(flValue2)) bumpForce = flValue2;
	}

	override function countdownTick(count:Countdown, num:Int)
	{
		if (num == 0) snapCamera();
	}

	// ------------------------------------------------------------------ video y subtitulos
	function prepareVideo(name:String)
	{
		#if VIDEOS_ALLOWED
		if (nextVideoName == name) return;
		if (!FileSystem.exists(Paths.video('crossedout/' + name)))
		{
			trace('crossed-out: no esta videos/crossedout/$name.mp4');
			return;
		}
		dropVideo(nextVideo);
		nextVideoName = name;
		nextVideo = new SyncedVideo('crossedout/' + name, camAura, function(v)
		{
			v.setGraphicSize(FlxG.width);
			v.updateHitbox();
			v.screenCenter();
		});
		#end
	}

	function playVideo(name:String)
	{
		#if VIDEOS_ALLOWED
		prepareVideo(name);
		if (nextVideo == null || nextVideo.sprite == null) return;
		dropVideo(video);
		video = nextVideo;
		videoName = name;
		nextVideo = null;
		nextVideoName = null;
		canPause = false;
		add(video.sprite);
		video.start(curStep * stepMs);
		#end
	}

	function updateVideo(elapsed:Float)
	{
		#if VIDEOS_ALLOWED
		if (video == null) return;
		video.update(elapsed);
		if (!video.ended) return;
		dropVideo(video);
		video = null;
		if (videoName == 'doubleDown') canPause = true;
		#end
	}

	#if VIDEOS_ALLOWED
	function dropVideo(old:SyncedVideo)
	{
		if (old == null) return;
		var spr = old.sprite;
		old.stop();
		old.destroy();
		if (spr == null) return;
		remove(spr, true);
		spr.destroy();
	}
	#end

	/** pushSubtitle (isInGame): texto abajo en el centro que entra y sale en 0,25 s. */
	function subtitle(text:String, endTime:Float)
	{
		var txt:FlxText = new FlxText(0, FlxG.height - 64 - 140, 0, text, 32);
		txt.setFormat(Paths.font('vcr.ttf'), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		txt.borderSize = 1.5;
		txt.scrollFactor.set();
		txt.screenCenter(X);
		txt.cameras = [camOther];
		txt.alpha = 0;
		add(txt);
		FlxTween.tween(txt, {alpha: 1}, 0.25, {ease: FlxEase.quadInOut});
		new FlxTimer().start(endTime, function(_)
		{
			FlxTween.tween(txt, {alpha: 0}, 0.25, {ease: FlxEase.quadInOut, onComplete: function(_)
			{
				remove(txt, true);
				txt.destroy();
			}});
		});
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		#if VIDEOS_ALLOWED
		for (v in [video, nextVideo]) if (v != null) v.onSubState(true, SubState);
		#end
	}

	override function closeSubState()
	{
		#if VIDEOS_ALLOWED
		for (v in [video, nextVideo]) if (v != null) v.onSubState(false);
		#end
	}

	override function destroy()
	{
		#if VIDEOS_ALLOWED
		dropVideo(nextVideo); // este no esta en la escena: PlayState no lo destruiria
		if (video != null) video.destroy();
		video = nextVideo = null;
		#end
		LazyCharacters.KEEP_MS = keepMsBefore;
		LazyCharacters.LEAD_MS = leadMsBefore;
		if (lazyChars != null) lazyChars.destroy();
		if (loader != null) loader.destroy();
		baseFollow.put();
		super.destroy();
	}
}

/** Aberracion cromatica (Shaders.ChromaticAberration de Indie Cross) y brillo (Bright), en una pasada. */
class CrossedOutShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header

		uniform float rOffset;
		uniform float bOffset;
		uniform float brightness;

		void main()
		{
			vec4 col = vec4(1.0);
			col.r = texture2D(bitmap, openfl_TextureCoordv - vec2(rOffset, 0.0)).r;
			col.ga = texture2D(bitmap, openfl_TextureCoordv).ga;
			col.b = texture2D(bitmap, openfl_TextureCoordv - vec2(bOffset, 0.0)).b;
			col.rgb = col.rgb + brightness * col.a;
			gl_FragColor = col;
		}')
	public function new()
	{
		super();
		rOffset.value = [0.0];
		bOffset.value = [0.0];
		brightness.value = [0.0];
	}
}
