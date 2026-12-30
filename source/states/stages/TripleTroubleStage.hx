package states.stages;

import backend.Cards;
import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.sound.FlxSound;
import flixel.text.FlxText;
import objects.Character;
import objects.Note;
import openfl.display.BlendMode;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import psychlua.LuaUtils;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.BackgroundImageLoader;
import states.stages.objects.SonicSplashes;
import states.stages.objects.SonicStartScreen;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/** Una pieza del fondo de stages/triple-trouble.hx (BackgroundSpriteAlt del mod). */
typedef TTPiece =
{
	/** Archivo dentro de triple-trouble/stage/<carpeta del grupo>/. */
	var name:String;
	var x:Float;
	var y:Float;
	/** Escala del mod (antes del x1.2 que el mod ponia a todo); por defecto 1. */
	@:optional var sx:Float;
	@:optional var sy:Float;
	/** updateHitbox tras escalar (el tercer valor de su escala; sin escala, si). Por defecto true. */
	@:optional var hitbox:Bool;
	@:optional var scroll:Float;
	/** Delante de los personajes. */
	@:optional var front:Bool;
	/** Prefijo de su animacion (los fuegos y el fondo animado de Xeno). */
	@:optional var anim:String;
	/** isFire: fuego animado, oculto hasta que arde. */
	@:optional var fire:Bool;
	/** Tiene version quemada (pathF del mod) en <carpeta>/fire/<name>. */
	@:optional var burnt:Bool;
}

/** Un grupo del fondo: sus piezas y, si las tiene, sus versiones quemadas (cada una en el mismo indice). */
class TTGroup
{
	public var folder:String;
	public var pieces:Array<TTPiece>;
	public var sprites:Array<FlxSprite> = [];
	public var burnt:Array<FlxSprite> = [];

	public function new(folder:String, pieces:Array<TTPiece>)
	{
		this.folder = folder;
		this.pieces = pieces;
	}

	/** Las imagenes de las piezas normales (sin fuegos). */
	public function baseKeys():Array<String>
		return [for (p in pieces) if (p.fire != true) TripleTroubleStage.STAGE + '$folder/${p.name}'];

	/** Las quemadas y los fuegos animados. */
	public function burntKeys():Array<String>
	{
		var keys:Array<String> = [];
		for (p in pieces)
		{
			if (p.fire == true) keys.push(TripleTroubleStage.STAGE + '$folder/${p.name}');
			else if (p.burnt == true) keys.push(TripleTroubleStage.STAGE + '$folder/fire/${p.name}');
		}
		return keys;
	}
}

/**
 * "Triple Trouble" (Vs Sonic.exe, carpeta STORY MODE), escenario "triple-trouble". Port de stages/triple-trouble.hx, de
 * data/triple-trouble/*.lua y gameOver.hx, de custom_notetypes (Ring, Static y Phantom Note) y custom_events del mod
 * (tools/ports/sonic_exe_extras.py):
 *  - Cinco fondos (bosque normal y de Xeno, cada uno con su version quemada, y los recuerdos de Tails, Knuckles y Eggman)
 *    que cambia "tripletroublebgchange" (xeno, knux, xeno2, egg, xeno3) y "flashbackstt" (entra o sale del recuerdo del
 *    rival de turno). Cada cambio cambia tambien rival, BF (el de perspectiva con Xeno) y sus posiciones.
 *  - El mod cargaba los cinco a la vez (~900 MB de imagenes). Aqui cada grupo se decodifica en otro hilo un par de fases
 *    antes (BackgroundImageLoader) y se libera cuando el mod lo destruia: nunca hay mas de dos o tres a la vez.
 *  - "Knux" (con Knuckles y Eggman): BF canta a la izquierda, las flechas cambian de lado (con su saltito en ola) y la
 *    barra de vida se da la vuelta (SonicHUD.flip). Con la carta morada las flechas no se mueven.
 *  - ringstrum.lua: quinta flecha (el anillo) entre las del jugador, que se toca con ESPACIO; las Ring Note dan anillos
 *    (contador abajo a la derecha). Con anillos, un fallo no quita vida y gasta un anillo; una Static Note fallada gasta
 *    otro (sin anillos, estatica en pantalla) y una Phantom Note pulsada gasta uno en vez de envenenar.
 *  - Phantom Note: como en You Can't Run (con su golpe en el acto, la revision del usuario del 16/12/2026), pero sin
 *    veneno mientras queden anillos; tocar un anillo le quita 2 s.
 *  - shaders.lua: ondas de calor y aberracion cromatica desde que arde el bosque (solo la aberracion en los recuerdos),
 *    glitch con "glitchtween"; las notas del Xeno tiemblan cuando canta en llamas.
 *  - Polvo que sube desde que arde (como mucho unas decenas a la vez: el mod no los quitaba nunca), viñeta roja que late,
 *    niebla ondulante en los recuerdos, estatica (TripleTStatic), sustos (Jumpscare), FlashCamera, yayfun (el HUD se
 *    mece), fadeHUD, cameracenter y el resto de eventos de camara de SonicStage.
 *  - cutscene.lua: la primera vez, BF quieto y la camara encima; a los 2 s su animacion de entrada y la camara se aleja.
 *    Despues la pantalla de inicio (StartScreen.lua) y la cancion.
 *  - gameOver.hx: un BF muerto por fase, la musica de Xeno y una frase suya con subtitulos (TripleTroubleGameOver).
 */
@:access(states.PlayState)
@:access(objects.Note)
class TripleTroubleStage extends SonicStage
{
	public static inline final STAGE:String = 'triple-trouble/stage/';
	static inline final XENO:String = 'triple-trouble-xeno';
	static inline final XENO_RIGHT:String = 'triple-trouble-xeno-right';
	static inline final KNUX:String = 'triple-trouble-knux';
	static inline final EGGMAN:String = 'triple-trouble-eggman';
	static inline final BF:String = 'you-cant-run-bf';
	static inline final BF_PERSPECTIVE:String = 'triple-trouble-bf-perspective';
	/** Phantom Note pulsada sin anillos: el golpe en el acto de You Can't Run (revision del usuario, 16/12/2026). */
	static inline final PHANTOM_HIT:Float = 0.3;
	/** El mod sacaba una mota de polvo cada 30 fotogramas (a 60 FPS, cada medio segundo). */
	static inline final PARTICLE_TIME:Float = 0.5;
	static inline final MAX_PARTICLES:Int = 48;

	var normal:TTGroup;
	var xeno:TTGroup;
	var tails:TTGroup;
	var knux:TTGroup;
	var egg:TTGroup;
	var loader:BackgroundImageLoader;
	/** Marcadores: las piezas que se crean a mitad de cancion van delante de las anteriores y detras de esto. */
	var backAnchor:FlxBasic;
	var frontAnchor:FlxBasic;

	var glow:FlxSprite;
	var overlayTails:FlxSprite;
	var vgSpr:FlxSprite;
	var fogOverlay:FlxSprite;
	var fogShader:ErrorHandledRuntimeShader;
	var flashSprite:FlxSprite;
	var staticOverlay:FlxSprite;
	var jumpscare:FlxSprite;
	var hitStatic:FlxSprite;
	var hitStaticTime:Float;

	var curBG:String;
	var isFlashback:Bool;
	var xenoFlipped:Bool;
	var fireStarted:Bool;
	var canMakeParticles:Bool;
	var hideParticles:Bool;
	var particles:Array<FlxSprite>;
	var particleTimer:Float;
	var shaderTime:Float;
	var hudSway:Bool;

	// shaders.lua
	var heatwave:ErrorHandledRuntimeShader;
	var chrom:ErrorHandledRuntimeShader;
	var glitch:ErrorHandledRuntimeShader;
	var shaderFilters:Map<ErrorHandledRuntimeShader, ShaderFilter>;
	var heatOn:Bool;
	var chromOn:Bool;
	var glitchValue:Float;
	var glitchTween:FlxTween;
	var filterState:Int;
	var noteShake:Float;

	// ringstrum.lua
	var ringStrum:FlxSprite;
	var ringSplash:states.stages.objects.RingSplash;
	var ringCounter:FlxSprite;
	var ringText:FlxText;
	var rings:Int;
	var ringReset:Float;
	var ringHeld:Bool;
	var swapped:Bool;
	var strumHome:Array<FlxPoint>;

	// Phantom Note
	var phantomDrop:Float;
	var phantomTime:Float;

	/** Los pasos en los que la camara salta de golpe (los pone el exe; el chart repite casi todos con "cameraSpeed"). */
	static final SNAP_STEPS:Array<Int> = [1296, 2828, 2912, 2928, 2944, 3232, 3236, 3240, 3244, 3296, 3300, 3304, 3308];

	// cutscene.lua
	var firstPlay:Bool;
	var introHold:Bool;
	var introPlaying:Bool;
	var introSnap:Bool;

	var gameOver:TripleTroubleGameOver;

	override function create()
	{
		super.create();
		// cientos de MB de fondos: solo en la grafica (como You Can't Run)
		Paths.forceGPUCaching = true;
		splashStyle = SonicSplashes.blood(); // noteSplashGlobal.lua: la sangre por defecto
		hudFrame = 'sonic_exe/hud/hud_general'; // customHealthBar.lua
		hudFrameOffset.set(-190, -65);
		play.songCard = false; // su pantalla de inicio (StartScreen)
		firstPlay = !PlayState.seenCutscene;
		// TripleTroubleStage.onStepHit del exe
		stepSpeed = function(step:Int):Float return step >= 1168 && step < 1264 ? 10 : (SNAP_STEPS.contains(step) ? 100000 : 1);
		cueAt(448, function() bfCam.y = 950);
		cueAt(1360, function() dadCam.set(1150, 850));
		// en create: PlayState llama a startCallback antes que a createPost
		setStartCallback(startIntro);
		if (!firstPlay) play.skipCountdown = true; // StartScreen.lua: sin cuenta atras cuando ya se vio
		pauseMini = 'triple-trouble';
		curBG = 'tails';
		isFlashback = xenoFlipped = fireStarted = canMakeParticles = hideParticles = hudSway = false;
		particles = [];
		particleTimer = shaderTime = 0;
		heatOn = chromOn = false;
		glitchValue = noteShake = 0;
		filterState = 0;
		shaderFilters = new Map();
		play.ownScore = rings = 0;
		ringReset = 0;
		ringHeld = swapped = false;
		phantomDrop = phantomTime = 0;
		hitStaticTime = 0;
		introHold = introPlaying = introSnap = false;
		loader = new BackgroundImageLoader();
		gameOver = new TripleTroubleGameOver();
		GameOverSubstate.custom = gameOver;
		setGameOver('triple-trouble-bf-dead-tails', 'triple-trouble/dead', 't');

		normal = new TTGroup('bgn', [
			{name: 'bg', x: -600, y: -300, sx: 1.1, sy: 1.1, hitbox: false, scroll: 0.3, burnt: true},
			{name: 'trees4', x: -600, y: -300, scroll: 0.3, burnt: true},
			{name: 'trees3', x: -900, y: -200, scroll: 0.55, burnt: true},
			{name: 'fire/FIRE 2', x: -1000, y: -2700, scroll: 0.55, sx: 6, sy: 10, anim: 'fire instancia 1', fire: true},
			{name: 'trees2', x: -800, y: -200, scroll: 0.7, burnt: true},
			{name: 'fire/fire', x: -600, y: 100, scroll: 0.85, sx: 3, sy: 3, anim: 'fuego true instancia 1', fire: true},
			{name: 'trees1', x: -600, y: -200, scroll: 0.85, burnt: true},
			{name: 'fire/fire', x: -800, y: 400, scroll: 0.925, sx: 3, sy: 3, anim: 'fuego true instancia 1', fire: true},
			{name: 'floor', x: -600, y: -200, burnt: true},
			{name: 'foreground', x: -600, y: -200, scroll: 1.2, front: true, burnt: true},
			{name: 'fire/FIRE 2', x: -800, y: 100, scroll: 1.2, front: true, sx: 6, sy: 6, anim: 'fire instancia 1', fire: true}
		]);
		xeno = new TTGroup('bgx', [
			{name: 'bg', x: -1000, y: -1000, scroll: 0.3, burnt: true},
			{name: 'trees4', x: -800, y: -800, scroll: 0.3, burnt: true},
			{name: 'trees3', x: -700, y: -600, scroll: 0.55, burnt: true},
			{name: 'fire/FIRE 2', x: -1000, y: -700, scroll: 0.55, sx: 6, sy: 10, anim: 'fire instancia 1', fire: true},
			{name: 'trees2', x: -600, y: -600, scroll: 0.7, burnt: true},
			{name: 'NewTitleMenuBG', x: -300, y: -200, scroll: 0.85, sx: 6, sy: 6, anim: 'TitleMenuSSBG instance 1'},
			{name: 'fire/FIRE', x: -600, y: 2250, scroll: 0.85, sx: 3, sy: 3, anim: 'fuego true instancia 1', fire: true},
			{name: 'trees1', x: -600, y: -200, scroll: 0.9, burnt: true},
			{name: 'fire/FIRE', x: -800, y: 2400, scroll: 0.9, sx: 3, sy: 3, anim: 'fuego true instancia 1', fire: true},
			{name: 'crystals', x: -400, y: 600, burnt: true},
			{name: 'floor', x: -600, y: -800, burnt: true},
			{name: 'foreground2', x: -600, y: -200, scroll: 1.2, front: true, burnt: true},
			{name: 'fire/FIRE 2', x: -800, y: 2300, scroll: 1.2, front: true, sx: 6, sy: 6, anim: 'fire instancia 1', fire: true},
			{name: 'foreground', x: -1700, y: 1300, scroll: 1.3, front: true, burnt: true}
		]);
		tails = new TTGroup('tails', [
			{name: 'bg5', x: -650, y: -900, scroll: 0.3},
			{name: 'bg4', x: -450, y: -850, scroll: 0.55},
			{name: 'bg3', x: -450, y: -850, scroll: 0.6},
			{name: 'bg2', x: -450, y: -850, scroll: 0.65},
			{name: 'bg1', x: -450, y: -850, scroll: 0.7},
			{name: 'floor', x: -1850, y: -2350}
		]);
		knux = new TTGroup('knux', [
			{name: 'bg', x: -780, y: -500, scroll: 0.4},
			{name: 'platform3', x: -780, y: -600, scroll: 0.5},
			{name: 'fog2', x: -780, y: -700, scroll: 0.5},
			{name: 'platform2', x: -810, y: -660, scroll: 0.6},
			{name: 'platform', x: -780, y: -550, scroll: 0.7},
			{name: 'fog', x: -780, y: -600, scroll: 0.8},
			{name: 'floor', x: -730, y: -350}
		]);
		egg = new TTGroup('egg', [
			{name: 'sky', x: -680, y: -850, scroll: 0.3},
			{name: 'bg1', x: -630, y: -770, scroll: 0.45},
			{name: 'bg2', x: -580, y: -670, scroll: 0.65},
			{name: 'bg3', x: -520, y: -600, scroll: 0.8},
			{name: 'floor', x: -500, y: -650},
			{name: 'overlay', x: -500, y: -650, front: true}
		]);

		// lo de delante de los personajes va en createPost; lo que se crea despues, delante de esto y detras de backAnchor
		buildBase(normal, true, false);
		buildBase(tails, false, false);
		backAnchor = new FlxBasic();
		add(backAnchor);
		// la siguiente fase (Xeno, a los 106 s), ya decodificandose
		loader.request(xeno.baseKeys());
	}

	override function createPost()
	{
		// las notas especiales (antes de super.createPost: los splashes miran noteSplashData.disabled)
		for (note in play.unspawnNotes)
		{
			switch (note.noteType)
			{
				case 'Phantom Note':
					note.badNote = true; // carta roja
					note.texture = 'you-cant-run/phantom';
					note.noteSplashData.disabled = true;
					note.ignoreNote = true;
					note.noAnimation = true;
					note.hitHealth = 0;
					note.ratingDisabled = true;
				case 'Ring Note':
					note.texture = 'triple-trouble/ring';
					note.noteSplashData.disabled = true;
					note.ignoreNote = true;
					note.blockHit = true;
					note.copyX = false;
					note.copyAlpha = false;
				case 'Static Note':
					note.texture = 'triple-trouble/static';
			}
		}
		super.createPost();

		frontAnchor = new FlxBasic();
		add(frontAnchor);
		for (i => p in normal.pieces) if (p.front == true && normal.sprites[i] != null) insert(members.indexOf(frontAnchor), normal.sprites[i]);
		glow = new FlxSprite(-700, 500).loadGraphic(Paths.image(STAGE + 'bgn/glow'));
		glow.alpha = 0.3;
		glow.scrollFactor.set(1.2, 1.2);
		glow.scale.set(2.5, 2.5);
		glow.updateHitbox();
		glow.blend = BlendMode.ADD;
		glow.antialiasing = ClientPrefs.data.antialiasing;
		add(glow);

		overlayTails = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFFFF7100);
		overlayTails.blend = BlendMode.ADD;
		overlayTails.cameras = [camHUD];
		overlayTails.alpha = 0.3;
		overlayTails.visible = false;
		insert(0, overlayTails);

		vgSpr = new FlxSprite().loadGraphic(Paths.image('sonic_exe/VG'));
		vgSpr.screenCenter();
		vgSpr.color = 0xFFFF0000;
		vgSpr.cameras = [camOther];
		vgSpr.visible = false;
		add(vgSpr);

		fogOverlay = new FlxSprite().loadGraphic(Paths.image('triple-trouble/fog'));
		fogOverlay.screenCenter();
		fogOverlay.cameras = [camOther];
		fogOverlay.alpha = 0.4;
		fogOverlay.visible = false;
		add(fogOverlay);
		if (!ClientPrefs.data.lowQuality && ClientPrefs.data.shaders)
		{
			fogShader = play.createRuntimeShader('triple-trouble-wavyDistortion');
			fogShader.setFloat('amount', 2);
			fogShader.setFloat('iTime', 0);
			fogOverlay.shader = fogShader;
		}

		// TripleTStatic.lua, Static Note.lua y Jumpscare.lua
		staticOverlay = new FlxSprite();
		staticOverlay.frames = Paths.getSparrowAtlas('triple-trouble/Phase3Static');
		staticOverlay.animation.addByPrefix('static', 'Phase3Static instance 1', 24, false);
		staticOverlay.scale.set(4, 4);
		staticOverlay.updateHitbox();
		staticOverlay.cameras = [camHUD];
		staticOverlay.alpha = 0.6;
		staticOverlay.visible = false;
		insert(0, staticOverlay); // detras de la barra, las flechas y las notas (addLuaSprite sin "true")
		hitStatic = new FlxSprite();
		hitStatic.frames = Paths.getSparrowAtlas('triple-trouble/hitStatic');
		hitStatic.animation.addByPrefix('static', 'staticANIMATION', 24, true);
		hitStatic.animation.play('static', true);
		hitStatic.cameras = [camHUD];
		hitStatic.visible = false;
		insert(0, hitStatic);
		jumpscare = new FlxSprite().loadGraphic(Paths.image('triple-trouble/jump/Tails'));
		jumpscare.cameras = [camOther];
		jumpscare.scale.set(1.25, 1.25);
		jumpscare.updateHitbox();
		jumpscare.screenCenter();
		jumpscare.alpha = 0.001;
		jumpscare.blend = BlendMode.MULTIPLY;
		add(jumpscare);
		for (name in ['Knuckles', 'Eggman']) Paths.image('triple-trouble/jump/$name');
		for (name in ['TailsScream', 'KnucklesScream', 'EggmanScream', 'Ringer', 'hitStatic1']) Paths.sound('triple-trouble/$name');
		Paths.sound('you-cant-run/phantom');
		for (i in 1...7) Paths.image('triple-trouble/particles/dust$i');

		// el contador de anillos (ringstrum.lua)
		ringCounter = new FlxSprite().loadGraphic(Paths.image('triple-trouble/Counter'));
		ringCounter.scale.set(0.67, 0.67);
		ringCounter.updateHitbox();
		ringCounter.cameras = [camHUD];
		ringCounter.antialiasing = ClientPrefs.data.antialiasing;
		ringCounter.setPosition(FlxG.width - ringCounter.width - 40, ClientPrefs.data.downScroll ? 10 : FlxG.height - ringCounter.height - 10);
		add(ringCounter);
		ringText = new FlxText(ringCounter.x + 76, ringCounter.y - 6, 0, '0', 60);
		ringText.setFormat(Paths.font('EurostileTBla.ttf'), 60, 0xFFFDC93A, LEFT, OUTLINE, 0xFF862800);
		ringText.borderSize = 3;
		ringText.antialiasing = ClientPrefs.data.antialiasing;
		ringText.cameras = [camHUD];
		add(ringText);
		keepRings();
		ratings.shift.set(-502, 520); // el mod mueve su comboGroup: queda abajo a la izquierda, encima del icono del rival

		// shaders.lua
		if (ClientPrefs.data.shaders)
		{
			heatwave = play.createRuntimeShader('triple-trouble-HeatwaveShader');
			heatwave.setFloat('iTime', 0);
			var distort:flixel.graphics.FlxGraphic = Paths.image('triple-trouble/heatwave', null, false);
			if (distort != null) heatwave.setSampler2D('distortTexture', distort.bitmap);
			chrom = play.createRuntimeShader('triple-trouble-chromabber');
			chrom.setFloat('amount', 0.225);
			glitch = play.createRuntimeShader('triple-trouble-glitchChromatic');
			glitch.setFloat('iTime', 0);
			glitch.setFloat('GLITCH', 0);
			for (shader in [heatwave, chrom, glitch]) shaderFilters.set(shader, new ShaderFilter(shader));
		}

		// los personajes que salen despues (onCreate del escenario)
		play.addCharacterToList(XENO, 1);
		play.addCharacterToList(XENO_RIGHT, 1);
		play.addCharacterToList(KNUX, 1);
		play.addCharacterToList(EGGMAN, 1);
		play.addCharacterToList(BF_PERSPECTIVE, 0);
		play.addCharacterToList(BF, 0); // el del principio no esta en la lista: al volver a el se cargaba en plena cancion (25/12/2026)
		SonicStartScreen.precache('triple-trouble/StartScreen');

	}

	// ---------------------------------------------------------------- piezas del fondo
	function makePiece(p:TTPiece, key:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(p.x, p.y);
		if (p.anim != null) // las piezas animadas no tienen version quemada
		{
			spr.frames = Paths.getSparrowAtlas(key);
			spr.animation.addByPrefix('idle', p.anim, 24, true);
			spr.animation.play('idle', true);
		}
		else spr.loadGraphic(Paths.image(key));
		var scroll:Float = p.scroll != null ? p.scroll : 1;
		spr.scrollFactor.set(scroll, scroll);
		var sx:Float = p.sx != null ? p.sx : 1;
		var sy:Float = p.sy != null ? p.sy : 1;
		// "fuck myself why i need to do this": todo a x1.2
		spr.scale.set(sx * 1.2, sy * 1.2);
		if (p.hitbox != false) spr.updateHitbox();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	/** Lo que el mod hacia despues de crear cada grupo: los fuegos del bosque normal mas chicos, todo Xeno x1.25. */
	function adjust(group:TTGroup, p:TTPiece, spr:FlxSprite)
	{
		if (group == normal && p.fire == true)
		{
			spr.scale.x /= 1.25;
			spr.scale.y /= 1.25;
			spr.updateHitbox();
		}
		else if (group == xeno)
		{
			spr.scale.x *= 1.25;
			spr.scale.y *= 1.25;
			spr.updateHitbox();
			if (p.fire == true)
			{
				spr.scale.x /= 1.5;
				spr.scale.y /= 1.5;
				spr.updateHitbox();
			}
		}
	}

	/** Las piezas normales (sin fuegos) de un grupo. Las de delante, en su sitio si ya existe frontAnchor. */
	function buildBase(group:TTGroup, show:Bool, flipped:Bool)
	{
		loader.ensure(group.baseKeys());
		for (i => p in group.pieces)
		{
			if (p.fire == true) continue;
			var spr:FlxSprite = makePiece(p, STAGE + '${group.folder}/${p.name}');
			adjust(group, p, spr);
			spr.visible = show;
			spr.flipX = flipped;
			group.sprites[i] = spr;
			place(spr, p.front == true);
		}
	}

	/** Las quemadas y los fuegos de un grupo (ocultos). */
	function buildBurnt(group:TTGroup, flipped:Bool)
	{
		loader.ensure(group.burntKeys());
		for (i => p in group.pieces)
		{
			var spr:FlxSprite;
			if (p.fire == true)
			{
				spr = makePiece(p, STAGE + '${group.folder}/${p.name}');
				adjust(group, p, spr);
				group.sprites[i] = spr;
			}
			else if (p.burnt == true)
			{
				spr = makePiece(p, STAGE + '${group.folder}/fire/${p.name}');
				adjust(group, p, spr);
				spr.flipX = flipped;
				group.burnt[i] = spr;
			}
			else continue;
			spr.visible = false;
			place(spr, p.front == true);
		}
	}

	function place(spr:FlxSprite, front:Bool)
	{
		if (front)
		{
			if (frontAnchor != null) insert(members.indexOf(frontAnchor), spr);
			// en create (aun sin personajes) las de delante esperan a createPost
		}
		else if (backAnchor != null) insert(members.indexOf(backAnchor), spr);
		else add(spr);
	}

	function destroyList(list:Array<FlxSprite>)
	{
		for (i in 0...list.length)
		{
			var spr:FlxSprite = list[i];
			if (spr == null) continue;
			FlxTween.cancelTweensOf(spr);
			remove(spr, true);
			spr.destroy();
			list[i] = null;
		}
	}

	function destroyBase(group:TTGroup)
	{
		for (i => p in group.pieces)
			if (p.fire != true && group.sprites[i] != null)
			{
				var spr:FlxSprite = group.sprites[i];
				remove(spr, true);
				spr.destroy();
				group.sprites[i] = null;
			}
		loader.free(group.baseKeys());
	}

	function destroyAll(group:TTGroup)
	{
		destroyList(group.sprites);
		destroyList(group.burnt);
		loader.free(group.baseKeys());
		loader.free(group.burntKeys());
	}

	function setVisible(list:Array<FlxSprite>, value:Bool, ?fire:Null<Bool>, ?pieces:Array<TTPiece>)
	{
		for (i => spr in list)
			if (spr != null && (fire == null || (pieces[i].fire == true) == fire)) spr.visible = value;
	}

	// ---------------------------------------------------------------- inicio (cutscene.lua y StartScreen.lua)
	function startIntro()
	{
		// StartScreen.lua ("postOnlySongs"): su titulo va antes de la entrada de BF, y se funde cuando el empieza a moverse
		if (firstPlay) SonicStartScreen.slide(play, 'triple-trouble/StartScreen');
		// cutscene.lua: BF quieto en su entrada hasta que empiece (sin su animacion o empezando a mitad, empieza ya)
		if (!firstPlay || PlayState.startOnTime > 0 || !boyfriend.hasAnimation('ttintro'))
		{
			beginSong();
			return;
		}
		introHold = true;
		boyfriend.playAnim('ttintro', true);
		camHUD.alpha = 0;
		camGame.targetOffset.set(890 - 300, 100);
		camGame.zoom = 1;
		new FlxTimer().start(2, function(_)
		{
			introHold = false;
			introPlaying = true;
			boyfriend.playAnim('ttintro', true);
			introSnap = true;
			FlxTween.tween(camGame, {zoom: 0.6}, 1.7, {ease: FlxEase.cubeInOut, onComplete: function(_) introSnap = false});
			FlxTween.tween(camGame.targetOffset, {x: 0, y: 0}, 1.7, {ease: FlxEase.cubeInOut});
		});
	}

	function beginSong()
	{
		introHold = introPlaying = false;
		if (firstPlay)
		{
			FlxTween.tween(camHUD, {alpha: 1}, 1);
			boyfriend.dance();
			dad.dance();
		}
		startCountdown();
		setupStrums();
	}

	// ---------------------------------------------------------------- flechas (ringstrum.lua)
	function setupStrums()
	{
		strumHome = [for (strum in play.strumLineNotes.members) FlxPoint.get(strum.x, strum.y)];
		// las del jugador se apartan 56 px para dejar sitio al anillo en medio
		for (i in 0...4)
		{
			var strum = play.playerStrums.members[i];
			if (strum != null) strum.x = playerHomeX(i) + (i < 2 ? -56 : 56);
		}
		play.sawMechanic('5k');
		ringStrum = new FlxSprite();
		ringStrum.frames = Paths.getSparrowAtlas('triple-trouble/ring');
		ringStrum.animation.addByPrefix('pressed', 'note circle', 24, false);
		ringStrum.animation.addByPrefix('confirm', 'ring confirm', 18, false);
		ringStrum.animation.addByPrefix('static', 'arrowRING', 24, false);
		ringStrum.scale.set(0.7, 0.7);
		ringStrum.updateHitbox();
		ringStrum.antialiasing = ClientPrefs.data.antialiasing;
		ringStrum.cameras = [camHUD];
		ringStrum.setPosition(playerHomeX(1) + 50, strumHome[4 + 2].y);
		ringAnim('static');
		play.noteGroup.insert(play.noteGroup.members.indexOf(play.strumLineNotes) + 1, ringStrum);
		if (play.skipArrowStartTween) ringStrum.alpha = 1;
		else
		{
			ringStrum.alpha = 0;
			FlxTween.tween(ringStrum, {alpha: 1}, 1, {ease: FlxEase.circOut});
		}
		ringSplash = new states.stages.objects.RingSplash(ringStrum); // el de las demas canciones con tecla del medio (30/12/2026)
		play.noteGroup.add(ringSplash);
	}

	inline function playerHomeX(i:Int):Float return strumHome[4 + i].x;
	inline function opponentHomeX(i:Int):Float return strumHome[i].x;

	function ringAnim(anim:String, time:Float = 0)
	{
		ringStrum.animation.play(anim, true);
		ringReset = time;
		var extra:Float = switch (anim)
		{
			case 'pressed': 2;
			case 'confirm': 20;
			default: 0;
		}
		ringStrum.offset.set(22.5 + extra, 22.5 + extra);
	}

	/** Return by Death Syringe: vuelve con los anillos que tenia. */
	function keepRings()
	{
		play.saveCounter = function():Dynamic return rings;
		play.loadCounter = function(v:Dynamic) setRings(v);
	}

	function setRings(value:Int)
	{
		play.ownScore = rings = Std.int(FlxMath.bound(value, 0, 99)); // mision 'own': acabar con 30 anillos o mas (el usuario, 30/12/2026)
		ringText.text = Std.string(rings);
	}

	function updateRings(elapsed:Float)
	{
		if (ringStrum == null) return;
		// carta cafe (26/12/2026): los anillos se cogen solos, como las palmadas; mientras las teclas esten bloqueadas por ella, no se cogen a mano
		var brown:Bool = Cards.on('brown');
		var bot:Bool = play.autoMechanics || brown;
		var pressed:Bool = !bot && !play.lockAte && (FlxG.keys.justPressed.SPACE || Controls.instance.justPressed('dodge'));
		var i:Int = play.notes.length - 1;
		while (i >= 0)
		{
			var note:Note = play.notes.members[i];
			i--;
			if (note == null || !note.alive || note.noteType != 'Ring Note') continue;
			note.x = ringStrum.x;
			if (note.active && note.strumTime - Conductor.safeZoneOffset * (bot ? 0 : 0.7 * play.spaceMargin()) <= Conductor.songPosition && (pressed || bot))
			{
				ringSplash.splash();
				ringAnim('confirm', bot ? Conductor.stepCrochet * 1.25 / 1000 / play.playbackRate : 0);
				ringHeld = true;
				FlxG.sound.play(Paths.sound('triple-trouble/Ringer'), 0.5);
				setRings(rings + 1);
				if (brown && play.cardHud != null) play.cardHud.use('brown');
				phantomTime = Math.max(phantomTime - 2, 0);
				note.wasGoodHit = true;
				note.active = note.visible = false;
				play.invalidateNote(note);
			}
		}
		if (!bot)
		{
			if (pressed && ringStrum.animation.name != 'confirm')
			{
				ringAnim('pressed');
				ringHeld = true;
			}
			if (!FlxG.keys.pressed.SPACE && !Controls.instance.pressed('dodge') && ringHeld)
			{
				ringAnim('static');
				ringHeld = false;
			}
		}
		if (ringReset > 0)
		{
			ringReset -= elapsed;
			if (ringReset <= 0)
			{
				ringAnim('static');
				ringReset = 0;
			}
		}
	}

	/** "Knux": BF a la izquierda (o de vuelta), las flechas cambian de lado con su saltito y la barra se da la vuelta. */
	function knuxSwap()
	{
		swapped = !swapped;
		if (hud != null) hud.flip();
		if (strumHome == null || ClientPrefs.data.middleScroll || Cards.on('purple')) return;
		for (i in 0...4)
		{
			var player = play.playerStrums.members[i];
			var opponent = play.opponentStrums.members[i];
			var playerX:Float = swapped ? opponentHomeX(i) : playerHomeX(i);
			if (player != null) player.x = playerX + (i < 2 ? -56 : 56);
			if (opponent != null) opponent.x = swapped ? playerHomeX(i) : opponentHomeX(i);
		}
		if (ringStrum != null) ringStrum.x = (swapped ? opponentHomeX(1) : playerHomeX(1)) + 50;
		// runTimer('danote', 0.15, 10): las cinco (anillo en medio) suben 30 px una detras de otra y luego bajan
		var wave:Array<FlxSprite> = [];
		for (i in 0...2) wave.push(play.playerStrums.members[i]);
		wave.push(ringStrum);
		for (i in 2...4) wave.push(play.playerStrums.members[i]);
		new FlxTimer().start(0.15, function(timer:FlxTimer)
		{
			var done:Int = timer.elapsedLoops;
			var spr:FlxSprite = wave[(done - 1) % 5];
			if (spr == null) return;
			FlxTween.cancelTweensOf(spr, ['y']);
			FlxTween.tween(spr, {y: strumHome[4].y + (done < 6 ? -30 : 0)}, 1.1, {ease: FlxEase.cubeInOut});
		}, 10);
	}

	// ---------------------------------------------------------------- cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		loader.update();
		if (introHold) boyfriend.playAnim('ttintro', true); // quieto en el primer fotograma
		else if (introPlaying && boyfriend.getAnimationName() == 'ttintro' && boyfriend.isAnimationFinished()) beginSong();
		if (introSnap) camGame.snapToTarget();

		// Phantom Note: veneno mientras dure (a 120 fps, healthDrop por fotograma), parado mientras haya anillos
		if (phantomTime > 0 && rings <= 0)
		{
			phantomTime -= elapsed;
			if (!play.isDead) play.drainHealth(phantomDrop * elapsed * 120);
			if (phantomTime <= 0) phantomDrop = phantomTime = 0;
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		updateRings(elapsed);
		shaderTime += elapsed * play.playbackRate;
		if (fogShader != null && fogOverlay.visible) fogShader.setFloat('iTime', shaderTime);
		if (heatwave != null && heatOn) heatwave.setFloat('iTime', shaderTime);
		if (glitch != null && glitchValue != 0) glitch.setFloat('iTime', shaderTime);
		updateFilters();

		// las notas tiemblan cuando el Xeno canta en llamas
		if (noteShake > 0)
		{
			noteShake = FlxMath.lerp(noteShake, -0.01, Math.min(elapsed * 3.15 * play.playbackRate, 1));
			if (noteShake <= 0) noteShake = 0;
			for (note in play.notes.members)
				if (note != null && note.alive) note.angle = noteShake > 0 ? FlxG.random.float(-1, 1) * noteShake * 1000 : 0;
		}

		if (staticOverlay.visible && staticOverlay.animation.finished) staticOverlay.visible = false;
		if (hitStaticTime > 0)
		{
			hitStaticTime -= elapsed;
			if (hitStaticTime <= 0) hitStatic.visible = false;
		}

		if (hudSway)
		{
			var beat:Float = Conductor.songPosition / Conductor.crochet;
			camHUD.y = -Math.abs(Math.sin(beat * Math.PI)) * 5;
			camHUD.x = Math.cos(beat * Math.PI + Math.PI / 4) * 10;
			camHUD.angle = Math.cos(beat * Math.PI + Math.PI / 4) / 2;
		}

		updateParticles(elapsed);
	}

	/** Cada filtro, solo mientras hace algo (y solo se reasignan al cambiar: reasignarlos rehace sus texturas). */
	function updateFilters()
	{
		if (shaderFilters == null || heatwave == null) return;
		var state:Int = (heatOn ? 1 : 0) | (chromOn ? 2 : 0) | (glitchValue != 0 ? 4 : 0);
		if (state == filterState) return;
		filterState = state;
		var list:Array<BitmapFilter> = [];
		if (heatOn) list.push(shaderFilters[heatwave]);
		if (chromOn) list.push(shaderFilters[chrom]);
		if (glitchValue != 0) list.push(shaderFilters[glitch]);
		camGame.filters = list.length > 0 ? list : null;
	}

	// ---------------------------------------------------------------- polvo (spawnParticle)
	function updateParticles(elapsed:Float)
	{
		var i:Int = particles.length - 1;
		while (i >= 0)
		{
			var p:FlxSprite = particles[i];
			// ya muy arriba (sube acelerando): fuera
			if (p.y < -3500)
			{
				particles.splice(i, 1);
				remove(p, true);
				p.destroy();
			}
			i--;
		}
		if (!canMakeParticles || ClientPrefs.data.lowQuality) return;
		particleTimer += elapsed;
		if (particleTimer < PARTICLE_TIME) return;
		particleTimer -= PARTICLE_TIME;
		if (particles.length >= MAX_PARTICLES) return;
		var p:FlxSprite = new FlxSprite(FlxG.random.int(0, 2000), 1500).loadGraphic(Paths.image('triple-trouble/particles/dust' + FlxG.random.int(1, 6)));
		var scale:Float = FlxG.random.float(0.6, 1.3);
		var scroll:Float = FlxG.random.float(0.8, 1.2);
		p.scale.set(scale, scale);
		p.updateHitbox();
		p.scrollFactor.set(scroll, scroll);
		p.acceleration.set(FlxG.random.float(-300, 50), FlxG.random.float(-400, -100));
		p.antialiasing = ClientPrefs.data.antialiasing;
		p.angularVelocity = FlxG.random.float(25, 240);
		p.alpha = hideParticles ? 0 : 1;
		if (FlxG.random.bool()) add(p);
		else insert(members.indexOf(LuaUtils.getLowestCharacterGroup()), p);
		particles.push(p);
	}

	// ---------------------------------------------------------------- notas
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (note.noteType == 'Phantom Note' && !note.isSustainNote)
		{
			if (rings > 0)
			{
				setRings(rings - 1);
				return;
			}
			FlxG.sound.play(Paths.sound('you-cant-run/phantom'), 0.35);
			if (!play.isDead) play.drainHealth(PHANTOM_HIT);
			phantomDrop += 0.00025;
			phantomTime = 10;
		}
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (fireStarted && dad != null && dad.curCharacter.startsWith(XENO))
		{
			camGame.shake(0.003, 0.25);
			camHUD.shake(0.0009, 0.25);
			if (!Cards.on('purple')) noteShake = 0.0095;
		}
	}

	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		if (play.ignoredLong(note) || play.missSpared) return; // no es un fallo (o se lo ha comido un objeto): ni gasta anillo ni hay vida que devolver
		var cost:Int = note.isSustainNote ? 0 : backend.CardLife.roll(); // carta amarilla: los anillos son un contador en pantalla
		// Static Note.lua va antes: gasta otro anillo (con uno solo, el fallo ya quita vida) y, si no hay, sale la estatica
		var staticHit:Bool = !note.isSustainNote && note.noteType == 'Static Note';
		var noRings:Bool = rings < 1;
		if (staticHit && !noRings) setRings(rings - cost);
		// ringstrum.lua: con anillos el fallo no quita vida (devuelve lo que quito el motor del mod) y gasta un anillo
		if (rings > 0) play.health += 0.1 * play.healthLoss;
		if (cost < 1) return;
		setRings(rings - cost);
		if (staticHit)
		{
			if (!noRings) return;
			if (play.distractionsHidden()) return; // carta verde
			hitStatic.visible = true;
			hitStaticTime = 0.35;
			FlxG.sound.play(Paths.sound('triple-trouble/hitStatic1'), FlxG.random.float(0.4, 0.8));
			camGame.shake(0.005, 0.005);
		}
	}

	override function noteMissPress(direction:Int)
	{
		super.noteMissPress(direction);
		if (knuxAnims() && boyfriend != null) boyfriend.playAnim(play.singAnimations[direction] + 'miss-knux', true);
	}

	inline function knuxAnims():Bool return curBG == 'knux' || curBG == 'xeno2';

	/** goodNoteHitPre del escenario: con Knuckles (y en xeno2) BF canta con sus animaciones -knux. */
	function setKnuxSuffix()
	{
		var knuxOn:Bool = knuxAnims();
		inline function fix(note:Note)
			if (note.mustPress) note.animSuffix = knuxOn ? '-knux' : (note.noteType == 'Alt Animation' ? '-alt' : '');
		for (note in play.unspawnNotes) fix(note);
		for (note in play.notes.members) if (note != null) fix(note);
	}

	// ---------------------------------------------------------------- pulsos
	override function beatHit()
	{
		super.beatHit();
		if (curBeat >= 1284) return; // el final
		if (curBG != 'xeno3')
		{
			if (curBeat % 2 == 0 && vgSpr.visible)
			{
				FlxTween.cancelTweensOf(vgSpr);
				FlxTween.tween(vgSpr, {alpha: curBeat % 4 == 0 ? 1 : 0}, Conductor.crochet / 1000 * 2);
			}
		}
		else
		{
			FlxTween.cancelTweensOf(vgSpr);
			vgSpr.alpha = 0.7;
			FlxTween.tween(vgSpr, {alpha: 0}, Conductor.crochet / 750);
		}
		if (curBG.startsWith('xeno') && curBeat % 2 == 0)
		{
			if (dad.getAnimationName() == 'idle') dad.playAnim('idle', true);
			var idle:String = 'idle' + (curBG == 'xeno2' ? '-knux' : '');
			if (boyfriend.getAnimationName() == idle) boyfriend.playAnim(idle, true);
		}
	}

	// ---------------------------------------------------------------- eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		switch (eventName)
		{
			case 'tripletroublebgchange':
				changeBG(value1.trim());
			case 'flashbackstt':
				toggleFlashback();
			case 'Knux':
				knuxSwap();
			case 'ttfirestart':
				fireStart();
			case 'fadeHUD':
				FlxTween.tween(camHUD, {alpha: 0}, 2.8);
			case 'camSnapToTarget':
				camGame.snapToTarget();
			case 'yayfun':
				if (hudSway)
				{
					camHUD.y = 0;
					camHUD.angle = 0;
				}
				hudSway = !hudSway;
				if (Cards.on('purple')) hudSway = false;
			case 'glitchtween':
				if (glitch == null) return;
				var to:Float = Std.parseFloat(value1);
				var opts:Array<String> = value2.split(',');
				var time:Float = Std.parseFloat(opts[0]);
				if (Math.isNaN(to) || Math.isNaN(time)) return;
				if (glitchTween != null) glitchTween.cancel();
				glitchTween = FlxTween.num(glitchValue, to, time, {ease: LuaUtils.getTweenEaseByString(opts.length > 1 ? opts[1].trim() : '')},
					function(v:Float)
					{
						glitchValue = v;
						glitch.setFloat('GLITCH', v);
					});
			case 'TripleTStatic':
				if (!ClientPrefs.data.flashing || play.distractionsHidden()) return; // con la carta verde no sale lo que tapa las notas
				staticOverlay.animation.play('static', true);
				staticOverlay.animation.curAnim.frameRate = Math.floor(24 * (Conductor.bpm / PlayState.SONG.bpm));
				staticOverlay.visible = true;
			case 'Jumpscare':
				if (!ClientPrefs.data.flashing || play.distractionsHidden()) return;
				var target:String = value1.trim().length > 0 ? value1.trim() : 'Tails';
				jumpscare.loadGraphic(Paths.image('triple-trouble/jump/$target'));
				jumpscare.scale.set(1.25, 1.25);
				jumpscare.updateHitbox();
				jumpscare.screenCenter();
				FlxG.sound.play(Paths.sound('triple-trouble/${target}Scream'), FlxG.random.float(0.2, 0.25));
				camGame.shake(0.01, 0.3);
				FlxTween.cancelTweensOf(jumpscare);
				jumpscare.alpha = 1;
				FlxTween.tween(jumpscare, {alpha: 0}, 0.5, {ease: FlxEase.cubeIn});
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
		}
	}

	function changeCharacters(dadName:String, bfName:String)
	{
		play.triggerEvent('Change Character', 'dad', dadName, Conductor.songPosition);
		play.triggerEvent('Change Character', 'bf', bfName, Conductor.songPosition);
	}

	/** Quien mata a BF en cada fase (gameOver.hx) y la miniatura de la pausa. */
	function setGameOver(character:String, sound:String, line:String)
	{
		GameOverSubstate.characterName = character;
		GameOverSubstate.deathSoundName = sound;
		gameOver.line = line;
	}

	/**
	 * Adonde mira la camara en cada escena (con Knuckles y en el segundo Xeno, BF esta a la izquierda). No esta en los
	 * scripts del mod: lo cambia su exe (GameplayCamera.onEvent, "tripletroublebgchange"), que ademas suelta el zoom.
	 * Con Knuckles los dos puntos empiezan en BF y el suyo llega en el paso 1360; en xeno2 y xeno3 el zoom va con quien canta.
	 */
	function sceneCamera(bg:String)
	{
		switch (bg)
		{
			case 'egg': bfCam.set(1200, 850); dadCam.set(700, 850);
			case 'knux': bfCam.set(650, 850); dadCam.set(650, 850);
			case 'xeno2': bfCam.set(650, 1000); dadCam.set(1200, 850);
			case 'xeno', 'xeno3': bfCam.set(1250, 1000); dadCam.set(850, 850);
			default: return;
		}
		if (bg != 'xeno') sectionZoom = bg.startsWith('xeno') ? [0.75, 0.6] : null;
		restZoom();
	}

	function changeBG(bg:String)
	{
		curBG = bg;
		sceneCamera(bg);
		switch (bg)
		{
			case 'xeno':
				toggleFlashback();
				buildBase(xeno, true, false);
				destroyAll(tails);
				glow.visible = true;
				remove(overlayTails, true);
				overlayTails.destroy();
				overlayTails = null;
				changeCharacters(XENO, BF_PERSPECTIVE);
				dad.setPosition(350, 680);
				boyfriend.setPosition(1200, 950);
				setGameOver('you-cant-run-bf-dead', 'fnf_loss_sfx', 'xeno');
				pauseMini = 'triple-trouble-7';
				loader.request(knux.baseKeys()); // el recuerdo de Knuckles (a los 172 s)

			case 'knux':
				play.triggerEvent('Knux', '', '', Conductor.songPosition);
				setVisible(xeno.sprites, false);
				destroyPiece(xeno, 5); // el fondo animado de Xeno no vuelve
				for (i => p in normal.pieces)
					if (p.fire != true && normal.sprites[i] != null)
					{
						normal.sprites[i].visible = true;
						normal.sprites[i].flipX = true;
					}
				normal.sprites[1].x += 150;
				normal.sprites[2].x += 50;
				normal.sprites[4].x += 500;
				normal.sprites[6].x += 100;
				changeCharacters(KNUX, BF);
				dad.setPosition(1248, 900);
				boyfriend.setPosition(110, 768);
				setIdleSuffix('-knux');
				setGameOver('triple-trouble-bf-dead-knux', 'triple-trouble/dead', 'k');
				pauseMini = 'triple-trouble-3';

			case 'xeno2':
				if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 1, null, true);
				toggleFlashback();
				xenoFlipped = true;
				for (i => spr in xeno.sprites)
					if (spr != null && xeno.pieces[i].fire != true)
					{
						spr.visible = true;
						spr.flipX = true;
					}
				destroyAll(knux);
				glow.visible = true;
				changeCharacters(XENO_RIGHT, BF_PERSPECTIVE);
				// reflejado con la escala, como en la muerte de Fate: con flipX, flxanimate se guia por el ancho del fotograma anterior y salia unos 700 px a la derecha
				if (dad.flipX)
				{
					dad.flipX = false;
					dad.scale.x = -dad.scale.x;
				}
				dad.setPosition(1435, 695);
				boyfriend.setPosition(130, 950);
				setIdleSuffix('-knux');
				setGameOver('you-cant-run-bf-dead', 'fnf_loss_sfx', 'xeno');
				pauseMini = 'triple-trouble-7';
				loader.request(normal.burntKeys()); // el bosque normal quemado (a los 290 s)

			case 'xeno3':
				vgSpr.visible = true;
				hideParticles = false;
				toggleFlashback();
				xenoFlipped = false;
				for (i => p in xeno.pieces)
				{
					var burnt:FlxSprite = xeno.burnt[i];
					if (burnt != null)
					{
						burnt.visible = true;
						burnt.flipX = false;
					}
					if (p.fire == true && xeno.sprites[i] != null) xeno.sprites[i].visible = true;
				}
				destroyAll(egg);
				glow.visible = true;
				changeCharacters(XENO, BF_PERSPECTIVE);
				setIdleSuffix('');
				dad.setPosition(350, 680);
				boyfriend.setPosition(1200, 950);
				setGameOver('you-cant-run-bf-dead', 'fnf_loss_sfx', 'xeno');
				pauseMini = 'triple-trouble-7';
				// sin ondas de calor: shaders.lua las enciende aqui, pero el "flashbackstt" de su escenario las apaga justo despues

			case 'egg':
				vgSpr.visible = false;
				play.triggerEvent('Knux', '', '', Conductor.songPosition);
				setVisible(xeno.sprites, false);
				setVisible(xeno.burnt, false);
				buildBurnt(normal, false);
				setVisible(normal.burnt, true);
				setVisible(normal.sprites, true, true, normal.pieces);
				changeCharacters(EGGMAN, BF);
				setIdleSuffix('');
				dad.setPosition(315, 815);
				boyfriend.setPosition(1045, 777);
				setGameOver('triple-trouble-bf-dead-egg', 'triple-trouble/dead', 'e');
				pauseMini = 'triple-trouble-5';
		}
		setKnuxSuffix();
	}

	function destroyPiece(group:TTGroup, i:Int)
	{
		var spr:FlxSprite = group.sprites[i];
		if (spr == null) return;
		remove(spr, true);
		spr.destroy();
		group.sprites[i] = null;
		loader.free([STAGE + '${group.folder}/${group.pieces[i].name}']);
	}

	function setIdleSuffix(suffix:String)
	{
		boyfriend.idleSuffix = suffix;
		boyfriend.recalculateDanceIdle();
	}

	function toggleFlashback()
	{
		isFlashback = !isFlashback;
		glow.visible = !isFlashback;
		fogOverlay.visible = isFlashback;
		// shaders.lua: en los recuerdos (ya ardiendo) solo la aberracion
		if (fireStarted)
		{
			heatOn = false;
			chromOn = true;
		}
		if (isFlashback)
		{
			setVisible(normal.sprites, false);
			setVisible(normal.burnt, false);
		}
		if (!isFlashback) return;
		switch (curBG)
		{
			case 'tails':
				setVisible(tails.sprites, true);
				overlayTails.visible = true;
				pauseMini = 'triple-trouble-2';
			case 'knux':
				buildBase(knux, true, false);
				destroyBase(normal);
				pauseMini = 'triple-trouble-4';
				loader.request(xeno.burntKeys()); // el bosque de Xeno quemado (a los 264 s)
			case 'egg':
				if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 1, null, true);
				buildBase(egg, true, false);
				destroyAll(normal);
				hideParticles = true;
				for (p in particles) p.alpha = 0;
				pauseMini = 'triple-trouble-6';
		}
	}

	/** ttfirestart: arde el bosque de Xeno (el evento esta dos veces en el chart: la segunda no hace nada). */
	function fireStart()
	{
		if (fireStarted) return;
		fireStarted = true;
		camGame.flash(0xFFCE2BFF, 1, null, true);
		vgSpr.visible = true;
		buildBurnt(xeno, xenoFlipped);
		destroyBase(xeno);
		setVisible(xeno.burnt, true);
		setVisible(xeno.sprites, true, true, xeno.pieces);
		var fireDur:Float = Conductor.crochet / (1000 / 2) / play.playbackRate;
		inline function rise(i:Int, y:Float, highQuality:Bool)
			if (xeno.sprites[i] != null && (!highQuality || !ClientPrefs.data.lowQuality))
				FlxTween.tween(xeno.sprites[i], {y: y}, fireDur, {ease: FlxEase.cubeOut});
		rise(3, -2700, false);
		rise(6, 250, true);
		rise(8, 400, false);
		rise(12, 300, true);
		canMakeParticles = true;
		heatOn = chromOn = true;
		loader.request(egg.baseKeys()); // el recuerdo de Eggman (a los 348 s)
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		// el game over no lleva los sombreadores de la camara
		if (Std.isOfType(SubState, GameOverSubstate))
		{
			camGame.filters = null;
			filterState = -1;
		}
	}

	override function destroy()
	{
		Paths.forceGPUCaching = false;
		if (loader != null) loader.destroy();
		if (strumHome != null) for (point in strumHome) point.put();
		super.destroy();
	}
}

/**
 * gameOver.hx de Triple Trouble: el BF muerto de cada fase (lo pone el escenario), la musica de Xeno (gameOverXeno, que baja
 * a la mitad mientras habla) y una frase suya con subtitulos al empezar el bucle; al confirmar, destello rojo, BF fuera y
 * gameOverEndXeno al acabar su animacion.
 */
class TripleTroubleGameOver extends GameOverCustom
{
	static final SUBTITLES:Map<String, String> = [
		'1' => "You've entered hell, and I'm not talking about Michigan.",
		'2' => "After all that, I'm quite disappointed.",
		'3' => "Out of rings, out of luck, and now out of time.",
		't' => "What's the matter? Caught by the Tails?",
		'k' => "Seems like you couldn't handle my Knuckles. Too bad!",
		'e' => "I AM THE EGGMAN!"
	];

	/** La frase de la fase: t, k, e o xeno (una de las tres suyas al azar). Lo pone el escenario. */
	public var line:String = 't';

	var looping:Bool = false;
	var confirmed:Bool = false;
	var flashed:Bool = false;
	var voice:FlxSound;
	var hudCam:FlxCamera;
	var subtitle:FlxText;
	var subtitleBG:FlxSprite;

	public function new()
	{
		super();
		lateEnd = wholeLastFrame = true; // la musica sigue hasta que acaba la animacion de confirmar
	}

	override function create()
	{
		var bf:Character = sub.boyfriend;
		bf.scrollFactor.set();
		bf.setPosition(320, 200);
		FlxG.camera.follow(null);
		FlxG.camera.scroll.set();
		FlxG.camera.targetOffset.set();
		FlxG.camera.zoom = 0.7;

		var key:String = line == 'xeno' ? Std.string(FlxG.random.int(1, 3)) : line;
		hudCam = new FlxCamera();
		hudCam.bgColor = 0x0;
		hudCam.alpha = 0;
		FlxG.cameras.add(hudCam, false);
		subtitle = new FlxText(0, Std.int(FlxG.height * 0.8), Std.int(FlxG.width * 0.75), SUBTITLES.get(key));
		subtitle.setFormat(Paths.font('vcr.ttf'), 25, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		subtitle.borderSize = 2;
		subtitle.cameras = [hudCam];
		subtitle.screenCenter(X);
		subtitleBG = new FlxSprite(0, Std.int(FlxG.height * 0.8)).makeGraphic(Std.int(subtitle.textField.textWidth + 8), Std.int(subtitle.height + 2), FlxColor.BLACK);
		subtitleBG.screenCenter(X);
		subtitleBG.alpha = 0.6;
		subtitleBG.cameras = [hudCam];
		sub.add(subtitleBG);
		sub.add(subtitle);

		voice = new FlxSound().loadEmbedded(Paths.sound('triple-trouble/voicelines/ttxeno-$key'));
		voice.onComplete = function()
		{
			if (!confirmed && FlxG.sound.music != null) FlxG.sound.music.fadeIn(1, 0.5, 1);
			clearSubtitle();
		};
		FlxG.sound.list.add(voice);
	}

	override function update(elapsed:Float)
	{
		var bf:Character = sub.boyfriend;
		var anim:String = bf.getAnimationName();
		if (!looping && anim == 'deathLoop')
		{
			looping = true;
			if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(1, 0.5);
			voice.play();
			if (hudCam != null) hudCam.alpha = 1;
		}
		if (confirmed && !flashed && anim == 'deathConfirm' && sub.animationOver())
		{
			flashed = true;
			FlxG.camera.flash(0xFFFF0000, 1, null, true);
			bf.visible = false;
			sub.playEnd();
		}
	}

	function clearSubtitle()
	{
		for (spr in [subtitleBG, subtitle])
			if (spr != null)
			{
				sub.remove(spr, true);
				spr.destroy();
			}
		subtitle = null;
		subtitleBG = null;
		if (hudCam != null)
		{
			FlxG.cameras.remove(hudCam, true);
			hudCam = null;
		}
	}

	override function confirm()
	{
		confirmed = true;
		if (voice != null) voice.stop();
		clearSubtitle();
	}

	override function leave()
	{
		confirmed = true;
		if (voice != null) voice.stop();
		clearSubtitle();
	}
}
