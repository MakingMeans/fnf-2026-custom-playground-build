package states.stages;

import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import objects.Character;
import objects.Note;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.HakureiHUD;
import substates.GameOverCustom;
import substates.GameOverSubstate;
import substates.HakureiPauseSubState;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

typedef HakureiLine = {step:Int, speaker:String, emotion:String};
typedef HakureiFairy = {step:Int, color:String, sx:Float, sy:Float, tx:Float, ty:Float, pattern:String};
typedef HakureiCloneMotion = {vx:Float, vy:Float, phase:Float, change:Float};

/**
 * Hakurei II (mod "Amazing!Oneshots" de OneQuart, Codename Engine; carpeta hakurei), escenario "hakurei-ii".
 * Port de data/stages/Hakurei II.hx (casi toda la cancion), sus notas (data/notes/danmaku_NOTE.hx,
 * power_NOTE.hx), la pausa (data/scripts/pause.hx: HakureiPauseSubState) y el game over (touhou_gameover.hx:
 * HakureiGameOver, abajo). La camara y los eventos de Codename los pone CodenameStage.
 *
 * Como un Touhou: camGame es un marco de 800x700 en (200, 10) y el HUD (HakureiHUD) lo tapa todo menos el
 * hueco del campo de juego. Fases (pasos del mod; a 140 BPM hasta el 1440 y a 174 despues):
 *  - Fase 1 (0-1440): fondo raymarching (shader hakurei-ii-phase1 en un sprite de 700x700), Reimu "mini"
 *    volando abajo, dialogo (0-144), rotulo EXTRA STAGE (144-176), hadas que disparan danmaku (160-1120),
 *    llega Flandre "mini" (1168) y segundo dialogo (1184-1428).
 *  - Fase 2 (1440-4400): Reimu y Flandre grandes, fondo hakurei-ii-phase2 (1700x700, se desplaza con la camara),
 *    barra de tiempo, tarjetas de hechizo Lavatein (1952), Kagome Kagome (2368) y Maze of Love (3040, con el
 *    shader de saturacion en camGame), siluetas blancas (3296, 3568), video (4080-4304).
 *  - Fase 1 otra vez (4400): camara quieta, minis cantando, Flandre vagando y Four of a Kind (4656-4912: cuatro
 *    clones que disparan). Fundido a negro al final (5040).
 * El danmaku es solo decorado, como en el mod (sin colision): tapa las notas. Se reciclan las balas.
 *
 * Vida "Lunatic" (decision del usuario, 17/11/2026): las notas normales no curan, cada fallo quita 0.2 (una
 * estrella: se empieza con 5 y 5 fallos seguidos matan); una nota larga fallada cuenta como un solo fallo
 * (Codename: SUSTAINS_AS_ONE_NOTE), tambien con las "sustains de Guitar Hero" de Psych (sin ellas, Psych cobra cada
 * trozo; con ellas, en este Psych la cabeza fallada de una nota larga no cuenta ni quita nada: noteMissCommon la
 * marca y sale antes de restar). El dano lo pone esta clase (missHealth = 0 y pressMissDamage = 0 en Psych).
 *  - danmaku_NOTE: hay que evitarla. Tocarla (a menos de 45 ms; ventana x0.3) quita 0.2 y suena; dejarla pasar
 *    no cuenta. power_NOTE: +0.2 al tocarla; dejarla pasar no cuenta. El bot no toca ninguna de las dos.
 *  - Bomba: tecla de esquivar (accion `dodge`, ESPACIO), 3 por partida. Hace lo del mod (tarjeta de Reimu, ola
 *    blanca, borra las balas y no salen nuevas durante 3 s) y, mientras dura, los fallos no quitan vida (las
 *    estrellas de vida laten). En el mod era la tecla B y no protegia. Desde el 30/12/2026 (el usuario): con su nombre,
 *    como las de Flandre; BOMB_WAIT s entre una y otra; y deathbomb: tirarla en los DEATHBOMB s de despues de un golpe
 *    devuelve la estrella (tambien la ultima: por eso la muerte espera ese momento si queda bomba).
 *  - Antes de empezar, el cartel «BEFORE YOU START» con todo esto (substates/HakureiNotice).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
@:access(flixel.FlxCamera)
class HakureiStage extends CodenameStage
{
	// marco de camGame (uiX 160 + frameX 40, frameY 10, 800x700)
	static inline final FRAME_X:Float = 200;
	static inline final FRAME_Y:Float = 10;
	static inline final FRAME_W:Int = 800;
	static inline final FRAME_H:Int = 700;
	// flechas de Reimu (strumline 0 del chart: strumLinePos 0.39, strumScale 0.85, strumPos [0, 50])
	static inline final STRUM_RATIO:Float = 0.39;
	static inline final STRUM_SCALE:Float = 0.85;
	static inline final STRUM_Y:Float = 50;
	// vida
	static inline final MISS_DAMAGE:Float = 0.2;
	static inline final DANMAKU_DAMAGE:Float = 0.2;
	static inline final POWER_HEAL:Float = 0.2;
	static inline final DANMAKU_WINDOW:Float = 45;
	static inline final DANMAKU_HIT_MULT:Float = 0.3;
	// 5 estrellas al empezar, como el mod (el usuario, 29/12/2026; del 16/12 a entonces, 7). Mas suave que el (16/12): tras perder una,
	// INVULN_TIME s en que nada quita otra (las estrellas parpadean); al perderla suena el golpe de Touhou.
	// INVULN_TIME: 1,5 s al principio; 2 s desde su respuesta del 16/12/2026 ("mas invulnerabilidad")
	public static inline final START_STARS:Int = 5;
	static inline final INVULN_TIME:Float = 2;
	// bomba
	static inline final BOMB_TIME:Float = 3;
	/** Lo que hay que esperar desde que se acaba una para tirar otra. */
	static inline final BOMB_WAIT:Float = 5;
	/** Tirarla en este tiempo despues de un golpe devuelve la estrella. */
	static inline final DEATHBOMB:Float = 0.3;
	/** Sin estrellas, esperando al deathbomb: la vida que queda (se ven cero). */
	static inline final DYING:Float = 0.001;
	// sprites del mod
	static inline final REIMU_X:Float = 260;
	static inline final REIMU_Y:Float = 500;
	static inline final FLANDRE_X:Float = 180;
	static inline final FLANDRE_Y:Float = 150;
	static inline final MINI_SCALE:Float = 0.1;
	static inline final MINI_FPS:Int = 6;
	static inline final MINI_HOLD:Float = 0.45;
	static inline final FAIRY_SCALE:Float = 0.12;
	static inline final BULLET_SCALE:Float = 0.38;
	static inline final BULLET_SPEED:Float = 180;
	static inline final PORTRAIT_SCALE:Float = 0.38;
	static inline final TEXT_SPEED:Float = 0.03;
	static inline final TITLE_STEP:Int = 144;
	static inline final TITLE_STEPS:Int = 32;
	/**
	 * El video del paso 4080: el mod lo dejaba a escala 2/3 (1080p a 720p) con x -350 / y -180 y el origen en el
	 * centro (hxvlc lo vuelve a centrar al cargar), o sea, de x -30 a 1250 y de y 0 a 720. Aqui ya es 1280x720.
	 */
	static inline final VIDEO_X:Float = -30;
	static inline final VIDEO_Y:Float = 0;

	static final SING_ANIMS:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];

	/** Cuando habla cada una y con que cara; lo que dicen, en data/game_lines.json (`hakurei`), por orden. */
	static final DIALOGUE:Array<HakureiLine> = [
		{step: 0, speaker: 'reimu', emotion: 'calm'},
		{step: 28, speaker: 'reimu', emotion: 'ops'},
		{step: 56, speaker: 'reimu', emotion: 'sad'},
		{step: 84, speaker: 'reimu', emotion: 'angry'},
		{step: 112, speaker: 'reimu', emotion: 'card'},
		{step: 1184, speaker: 'flandre', emotion: 'happy'},
		{step: 1232, speaker: 'reimu', emotion: 'angry'},
		{step: 1280, speaker: 'flandre', emotion: 'card'},
		{step: 1328, speaker: 'reimu', emotion: 'card'},
		{step: 1376, speaker: 'flandre', emotion: 'sad'}
	];

	static var fairyWaves:Array<HakureiFairy>;

	var textures:Map<String, Float>;
	var phase:Int;
	var shaderTime:Float;
	var lastStep:Int;

	// fondo
	var bg:FlxSprite;
	var phase1Shader:ErrorHandledRuntimeShader;
	var phase2Shader:ErrorHandledRuntimeShader;
	var satShader:ErrorHandledRuntimeShader;
	var darkOverlay:FlxSprite;

	// minis, hadas, clones
	var reimuFly:FlxSprite;
	var flandreFly:FlxSprite;
	var reimuHold:Float;
	var flandreHold:Float;
	var flandreArrived:Bool;
	var flandreWandering:Bool;
	var clones:Array<FlxSprite>;
	var cloneMotion:Array<HakureiCloneMotion>;
	var cloneHold:Array<Float>;
	var fourOfAKind:Bool;
	var fairies:FlxTypedGroup<FlxSprite>;
	var fairyFrames:Map<String, FlxAtlasFrames>;

	// danmaku
	var bullets:FlxTypedGroup<FlxSprite>;
	var bulletGraphics:Array<FlxGraphic>;

	// textos, dialogo, tarjetas
	var titleText:FlxText;
	var subtitleText:FlxText;
	var dialogueBox:FlxSprite;
	var dialogueText:FlxText;
	var reimuPortrait:FlxSprite;
	var flandrePortrait:FlxSprite;
	var targetText:String;
	var typedChars:Int;
	var typeTimer:Float;
	var typing:Bool;
	var topBar:FlxSprite;
	var bottomBar:FlxSprite;
	var bombWave:FlxSprite;
	var bombCutin:FlxSprite;
	var spellCutin:FlxSprite;
	var spellCutinText:FlxText;

	// bomba, camara del mod
	var bombs:Int;
	var bombTimer:Float;
	/** Lo que falta para poder tirar otra. */
	var bombWait:Float;
	/** Lo que queda para el deathbomb y lo que quito el golpe. */
	var hitTimer:Float;
	var hitLoss:Float;
	var bombCutinText:FlxText;
	var invulnTimer:Float;
	/** Las cartas con las estrellas: la azul para las balas (danmaku_NOTE) y la cafe para la que dejaria sin ninguna. */
	var cardLife:backend.CardLife;
	var itemLife:backend.ItemLife;
	var camOffsetTarget:FlxPoint;
	var camOffset:FlxPoint;

	var hud:HakureiHUD;
	#if VIDEOS_ALLOWED
	var video:FlxVideoSprite;
	static inline final VIDEO_STEP:Int = 4080;
	var videoReady:Bool;
	var videoStarted:Bool;
	#end
	var videoPlaying:Bool;

	override function create()
	{
		play.itemHealRate = 0; // ya aqui: la cuenta atras empieza antes de createPost y el Energy Drink se daba por usado
		super.create();
		playerLine = 0; // strumline 0 = Reimu (jugadora), 1 = Flandre (rival); la 2 (GF) esta vacia
		opponentLine = 1;
		cameraTarget = 0; // Codename empieza mirando a la strumline 0
		stageZoom = 1.05; // su XML no tiene zoom

		play.songCard = false; // el mod trae su rotulo (EXTRA STAGE)
		GameOverSubstate.custom = new HakureiGameOver();
		GameOverSubstate.deathSoundName = 'hakurei-ii/death';
		GameOverSubstate.loopSoundName = 'hakurei-ii/gameover';
		GameOverSubstate.endSoundName = ''; // al reintentar, solo fundido

		textures = loadTextures();
		phase = 1;
		shaderTime = 0;
		lastStep = -1;
		bombs = HakureiHUD.MAX_BOMBS;
		bombTimer = bombWait = hitTimer = hitLoss = 0;
		invulnTimer = 0;
		cardLife = new backend.CardLife();
		play.ownLife = true;
		Paths.sound('danmaku/death');
		reimuHold = flandreHold = 0;
		flandreArrived = flandreWandering = fourOfAKind = false;
		typing = false;
		targetText = '';
		typedChars = 0;
		typeTimer = 0;
		videoPlaying = false;
		#if VIDEOS_ALLOWED
		videoReady = videoStarted = false;
		#end
		camOffsetTarget = FlxPoint.get();
		camOffset = FlxPoint.get();
		if (fairyWaves == null) fairyWaves = buildFairyWaves();

		// camGame es el marco del campo de juego (antes de que PlayState centre la camara)
		camGame.setSize(FRAME_W, FRAME_H);
		camGame.setPosition(FRAME_X, FRAME_Y);

		// fondo: debajo de los personajes (insert(0) en el mod); su shader se pone en createPost
		bg = new FlxSprite();
		setBackground(1);
		add(bg);
	}

	/** data/hakurei-ii/textures.json: cuanto redujo tools/ports/hakurei.py cada imagen (su escala se divide). */
	static function loadTextures():Map<String, Float>
	{
		var out:Map<String, Float> = new Map();
		var path:String = 'data/hakurei-ii/textures.json';
		if (!Paths.fileExists(path, openfl.utils.AssetType.TEXT)) return out;
		var json:Dynamic = haxe.Json.parse(Paths.getTextFromFile(path));
		for (key in Reflect.fields(json)) out.set(key, Reflect.field(json, key));
		return out;
	}

	/**
	 * Tinte y alfa de un retrato del dialogo a la vez. FlxTween.color tambien pone el alfa del color en el sprite
	 * (y sprite.color no lleva alfa): sin esto el retrato que no habla acababa opaco en vez de al 0,6.
	 */
	function tintPortrait(portrait:FlxSprite, color:FlxColor, alpha:Float)
	{
		var from:FlxColor = portrait.color;
		from.alphaFloat = portrait.alpha;
		var to:FlxColor = color;
		to.alphaFloat = alpha;
		FlxTween.color(portrait, 0.25, from, to, {ease: FlxEase.quadOut});
	}

	/** Escala para que una imagen reducida se vea al tamano del mod. */
	function scaleFor(key:String, scale:Float):Float
	{
		var factor:Null<Float> = textures.get(key);
		return (factor == null || factor <= 0) ? scale : scale / factor;
	}

	/** El sprite del fondo en la fase 1 (700x700 fijo en pantalla) o en la 2 (1700x700, con la camara). */
	function setBackground(which:Int)
	{
		var first:Bool = which == 1;
		bg.makeGraphic(first ? 700 : 1700, 700, FlxColor.BLACK);
		bg.setPosition(first ? -50 : 0, 0);
		bg.scale.set(1, 1);
		bg.updateHitbox();
		bg.scrollFactor.set(first ? 0 : 1, first ? 0 : 1);
		bg.flipY = true;
		bg.shader = first ? phase1Shader : phase2Shader;
	}

	override function createPost()
	{
		play.trackGauge(0); // las bombas gastadas (mision 'gauge')
		super.createPost();
		// fondos raymarching (iTime = segundos) y la saturacion/contraste de Maze of Love (sin shaders: fondo negro)
		phase1Shader = makeShader('hakurei-ii-phase1', ['iTime' => 0.0]);
		phase2Shader = makeShader('hakurei-ii-phase2', ['iTime' => 0.0]);
		satShader = makeShader('hakurei-ii-saturation', ['sat' => 1.0, 'contrast' => 2.5]);
		bg.shader = phase1Shader;
		dad.visible = boyfriend.visible = false; // la fase 1 es de las minis
		GameOverSubstate.characterName = boyfriend.curCharacter; // sin personaje muerto: reusa a Reimu (oculta)
		play.pauseMenuFactory = function() return new HakureiPauseSubState();
		play.noticeFactory = (list, song) -> new substates.HakureiNotice(list, song);
		play.pressMissDamage = 0; // los fallos los cobra esta clase (noteMissPress)
		play.health = START_STARS * 2 / HakureiHUD.MAX_STARS; // 2 de vida = 10 estrellas
		// objetos (docs/specs/items.md): una estrella cada 69 s o cada 535 aciertos, sin tocar las notas de poder; el 1-Up vuelve con 5
		itemLife = new backend.ItemLife(69, 535);
		play.healthGain /= 1 + backend.Items.OIL_GAIN * backend.Items.count(backend.Items.OIL);
		play.itemHealRate = 0;
		play.cutCounter = function() // las estrellas enteras; sin tocarla si ya esta muriendo
		{
			var stars:Int = Math.round(play.health / 2 * HakureiHUD.MAX_STARS);
			if (play.health > DYING && stars > 1) play.health = Math.ceil(stars / 2) * 2 / HakureiHUD.MAX_STARS;
		};
		play.itemRevive = function()
		{
			play.health = 1;
			invulnTimer = INVULN_TIME;
		};
		setupNotes();

		// en camGame, delante de los personajes (en el orden del mod)
		fairies = new FlxTypedGroup<FlxSprite>();
		fairies.cameras = [camGame];
		add(fairies);
		fairyFrames = new Map();
		for (color in ['blue', 'green', 'pink']) fairyFrames.set(color, Paths.getSparrowAtlas('hakurei-ii/fairy/' + color));

		reimuFly = makeMini('reimu', REIMU_X, REIMU_Y);
		flandreFly = makeMini('flandre', FLANDRE_X, -400);
		flandreFly.visible = false;
		clones = [];
		cloneMotion = [];
		cloneHold = [];
		for (i in 0...4)
		{
			var clone:FlxSprite = makeMini('flandre', FLANDRE_X, FLANDRE_Y);
			clone.visible = false;
			clones.push(clone);
			cloneMotion.push({vx: 0, vy: 0, phase: 0, change: 0});
			cloneHold.push(0);
		}

		titleText = gameText(-100, 260, 800, 'EXTRA STAGE', 40, 0xFFFFCC00, 3);
		subtitleText = gameText(-100, 308, 800, 'Scarlet Devil Lunatic ~ Sister of Scarlet', 22, FlxColor.WHITE, 2);
		// en el mod iba con el desplazamiento de la camara (2000x2000 en -500): fijo tapa lo mismo y no se sale
		darkOverlay = new FlxSprite(-500, -500).makeGraphic(2000, 2000, FlxColor.BLACK);
		darkOverlay.scrollFactor.set();
		darkOverlay.cameras = [camGame];
		darkOverlay.visible = false;
		add(darkOverlay);

		// en camHUD, debajo del marco: balas, dialogo, barras de cine, bomba y tarjetas
		bullets = new FlxTypedGroup<FlxSprite>();
		bullets.cameras = [camHUD];
		add(bullets);
		bulletGraphics = [null];
		for (i in 1...17) bulletGraphics.push(Paths.image('hakurei-ii/danmaku/$i'));

		reimuPortrait = hudSprite(FRAME_X + 25, FRAME_Y + 370);
		flandrePortrait = hudSprite(FRAME_X + 260, FRAME_Y + 370);
		for (portrait in [reimuPortrait, flandrePortrait])
		{
			portrait.makeGraphic(1, 1, FlxColor.TRANSPARENT);
			portrait.visible = false;
			portrait.alpha = 0;
		}
		dialogueBox = hudSprite(FRAME_X + 50, FRAME_Y + 580).makeGraphic(500, 100, 0xD0000000);
		dialogueBox.alpha = 0;
		dialogueText = new FlxText(FRAME_X + 75, FRAME_Y + 595, 450, '', 22);
		dialogueText.setFormat(Paths.font('vcr.ttf'), 22, FlxColor.WHITE, FlxTextAlign.LEFT);
		dialogueText.alpha = 0;
		addHud(dialogueText);

		topBar = hudSprite(FRAME_X, FRAME_Y).makeGraphic(FRAME_W, 40, FlxColor.BLACK);
		bottomBar = hudSprite(FRAME_X, FRAME_Y + FRAME_H - 40).makeGraphic(FRAME_W, 40, FlxColor.BLACK);
		for (bar in [topBar, bottomBar])
		{
			bar.visible = false;
			bar.alpha = 0;
		}
		bombWave = hudSprite(FRAME_X, FRAME_Y + FRAME_H).makeGraphic(FRAME_W, 200, 0xAAFFFFFF);
		bombWave.visible = false;
		bombCutin = hudImage('hakurei-ii/dialogue/reimu_card', BOMB_X, BOMB_Y, 0.4);
		spellCutin = hudImage('hakurei-ii/dialogue/flandre_card', FRAME_X + 220, FRAME_Y + 200, 0.45);
		spellCutinText = cutinText(0xFF000088);
		bombCutinText = cutinText(0xFF8A0030);

		hud = new HakureiHUD(play); // el marco y el panel, encima de todo lo anterior
		createVideo(); // y el video encima del marco

		// camara: la de Codename, ya en su sitio
		updateCamera();
		camGame.snapToTarget();
	}

	/** Las flechas de Reimu (a la izquierda del hueco y mas pequenas), las del rival ocultas y las notas especiales. */
	function setupNotes()
	{
		for (group in [play.playerStrums, play.opponentStrums])
			for (strum in group.members)
			{
				strum.useRGBShader = false; // la piel del mod ya trae sus colores
				strum.rgbShader.enabled = false;
			}
		for (note in play.unspawnNotes)
		{
			if (note.rgbShader != null) note.rgbShader.enabled = false;
			if (!note.mustPress) continue;
			note.hitHealth = 0; // "Lunatic": tocar notas no cura
			note.missHealth = 0; // el fallo lo cobra noteMiss (una vez por nota larga)
			switch (note.noteType)
			{
				case 'danmaku_NOTE' | 'danmaku':
					note.texture = 'hakurei-ii/notes/danmaku';
					note.extraData.set('hakurei', 'danmaku');
					note.earlyHitMult = note.lateHitMult = DANMAKU_HIT_MULT;
					specialNote(note);
				case 'power_NOTE' | 'power':
					note.texture = 'hakurei-ii/notes/power';
					note.extraData.set('hakurei', 'power');
					specialNote(note);
			}
		}
		layoutStrums(play.playerStrums, true, STRUM_RATIO, STRUM_SCALE, 1, STRUM_Y);
		hideStrums(play.opponentStrums); // visible="false" en el chart
	}

	/** Notas que no hace falta tocar: sin animacion, sin fallo al dejarlas pasar (el bot tampoco las toca). */
	function specialNote(note:Note)
	{
		note.ignoreNote = true;
		note.noAnimation = note.noMissAnimation = true;
	}

	static function isNoAnimNote(type:String):Bool
	{
		if (type == null || type.length == 0) return false;
		var lower:String = type.toLowerCase();
		return lower.indexOf('no anim') != -1 || lower.indexOf('no_anim') != -1 || lower.indexOf('danmaku') != -1 || lower.indexOf('power') != -1;
	}

	// ------------------------------------------------------------------ creacion de piezas
	function makeMini(name:String, x:Float, y:Float):FlxSprite
	{
		var key:String = 'hakurei-ii/mini/$name';
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas(key);
		spr.animation.addByPrefix('idle', '${name}_fly_idle', MINI_FPS, true);
		spr.animation.addByPrefix('singLEFT', '${name}_fly_left', MINI_FPS, false);
		spr.animation.addByPrefix('singDOWN', '${name}_fly_down', MINI_FPS, false);
		spr.animation.addByPrefix('singUP', '${name}_fly_up', MINI_FPS, false);
		spr.animation.addByPrefix('singRIGHT', '${name}_fly_right', MINI_FPS, false);
		spr.animation.play('idle');
		var scale:Float = scaleFor(key, MINI_SCALE);
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.cameras = [camGame];
		add(spr);
		return spr;
	}

	function gameText(x:Float, y:Float, width:Float, text:String, size:Int, color:FlxColor, border:Float):FlxText
	{
		var txt:FlxText = new FlxText(x, y, width, text, size);
		txt.setFormat(Paths.font('vcr.ttf'), size, color, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		txt.borderSize = border;
		txt.scrollFactor.set();
		txt.cameras = [camGame];
		txt.alpha = 0;
		add(txt);
		return txt;
	}

	function addHud(spr:FlxSprite):FlxSprite
	{
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.cameras = [camHUD];
		add(spr);
		return spr;
	}

	function hudSprite(x:Float, y:Float):FlxSprite
		return addHud(new FlxSprite(x, y));

	function hudImage(key:String, x:Float, y:Float, scale:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(key));
		var s:Float = scaleFor(key, scale);
		spr.scale.set(s, s);
		spr.updateHitbox();
		spr.visible = false;
		spr.alpha = 0;
		return addHud(spr);
	}

	function createVideo()
	{
		#if VIDEOS_ALLOWED
		video = new FlxVideoSprite(VIDEO_X, VIDEO_Y);
		video.antialiasing = ClientPrefs.data.antialiasing;
		video.cameras = [camHUD];
		video.alpha = 0;
		// se precarga como en el mod: arranca mudo y se para en cuanto tiene imagen (abrirlo en el paso 4080 tardaria)
		video.bitmap.onFormatSetup.add(function()
		{
			if (video == null) return;
			if (video.bitmap.bitmapData != null)
			{
				video.setGraphicSize(FlxG.width, FlxG.height);
				video.updateHitbox();
			}
			video.setPosition(VIDEO_X, VIDEO_Y);
			// OJO: hxvlc lanza onFormatSetup con su textureMutex cogido; pausar o mover el video aqui dentro podia bloquear
			// el juego (el hilo de video de VLC espera ese mutex). Se hace al final del fotograma, fuera del mutex.
			FlxG.signals.postUpdate.addOnce(function()
			{
				if (video == null || videoStarted) return;
				video.pause();
				video.bitmap.time = 0;
			});
			videoReady = true;
		});
		video.bitmap.onEndReached.add(function()
		{
			if (video == null) return;
			video.stop();
			video.alpha = 0;
			videoPlaying = false;
		});
		if (video.load(Paths.video('hakurei-ii/video')))
		{
			video.volumeAdjust = 0;
			video.play();
		}
		else trace('hakurei-ii: no se pudo cargar videos/hakurei-ii/video');
		add(video);
		#end
	}

	static function buildFairyWaves():Array<HakureiFairy>
	{
		var out:Array<HakureiFairy> = [];
		function w(step:Int, color:String, sx:Float, sy:Float, tx:Float, ty:Float, pattern:String)
			out.push({step: step, color: color, sx: sx, sy: sy, tx: tx, ty: ty, pattern: pattern});
		w(160, 'blue', 350, -100, 350, 150, 'ring');
		w(184, 'green', 100, -100, 180, 180, 'aimed'); w(184, 'green', 600, -100, 520, 180, 'aimed');
		w(216, 'pink', 350, -100, 350, 140, 'flower');
		w(248, 'blue', 150, -100, 220, 160, 'double'); w(248, 'blue', 550, -100, 480, 160, 'double');
		w(280, 'green', -80, 150, 180, 150, 'aimed'); w(280, 'green', 780, 150, 520, 150, 'aimed');
		w(312, 'pink', 300, -100, 300, 200, 'chaos'); w(312, 'pink', 400, -100, 400, 200, 'chaos');
		w(352, 'blue', 100, -100, 160, 120, 'ring'); w(352, 'blue', 350, -100, 350, 160, 'flower'); w(352, 'blue', 600, -100, 540, 120, 'ring');
		w(392, 'green', 200, -100, 250, 220, 'double'); w(392, 'green', 500, -100, 450, 220, 'double');
		w(432, 'pink', 350, -100, 350, 180, 'chaos');
		w(472, 'blue', 120, -100, 180, 140, 'aimed'); w(472, 'green', 350, -100, 350, 180, 'flower'); w(472, 'blue', 580, -100, 500, 140, 'aimed');
		w(512, 'pink', 220, -100, 280, 200, 'double'); w(512, 'pink', 480, -100, 420, 200, 'double');
		w(552, 'green', -80, 200, 200, 200, 'chaos'); w(552, 'green', 780, 200, 500, 200, 'chaos');
		w(592, 'blue', 350, -100, 350, 150, 'flower');
		w(632, 'pink', 150, -100, 220, 160, 'aimed'); w(632, 'pink', 550, -100, 480, 160, 'aimed');
		w(672, 'green', 100, -100, 160, 120, 'double'); w(672, 'green', 350, -100, 350, 220, 'chaos'); w(672, 'green', 600, -100, 540, 120, 'double');
		w(712, 'blue', 250, -100, 250, 180, 'flower'); w(712, 'blue', 450, -100, 450, 180, 'flower');
		w(752, 'pink', 350, -100, 350, 150, 'chaos');
		w(792, 'green', 120, -100, 180, 150, 'aimed'); w(792, 'green', 580, -100, 500, 150, 'aimed');
		w(832, 'blue', 200, -100, 280, 200, 'double'); w(832, 'blue', 500, -100, 420, 200, 'double');
		w(872, 'pink', 100, -100, 160, 140, 'flower'); w(872, 'pink', 350, -100, 350, 220, 'chaos'); w(872, 'pink', 600, -100, 540, 140, 'flower');
		w(912, 'green', 250, -100, 250, 180, 'aimed'); w(912, 'green', 450, -100, 450, 180, 'aimed');
		w(952, 'blue', 350, -100, 350, 150, 'chaos');
		w(992, 'pink', 150, -100, 200, 160, 'flower'); w(992, 'pink', 550, -100, 500, 160, 'flower');
		w(1032, 'green', 200, -100, 250, 200, 'double'); w(1032, 'green', 500, -100, 450, 200, 'double');
		w(1072, 'blue', 100, -100, 180, 140, 'aimed'); w(1072, 'pink', 280, -100, 280, 220, 'chaos');
		w(1072, 'pink', 420, -100, 420, 220, 'chaos'); w(1072, 'blue', 600, -100, 520, 140, 'aimed');
		w(1120, 'green', 350, -100, 350, 180, 'chaos');
		return out;
	}

	// ------------------------------------------------------------------ pasos (stepHit del mod)
	/**
	 * Los pasos se recorren de uno en uno (Psych solo avisa del ultimo si en un fotograma pasan varios, y el paso
	 * 0 no lo avisa nunca). Si se va con mucho retraso (empezar a mitad de cancion), se aplican los cambios de fase
	 * pero no se lanzan balas, hadas ni frases antiguas.
	 */
	function runSteps()
	{
		if (!play.startedCountdown || Conductor.songPosition < 0) return;
		var step:Int = play.curStep;
		while (lastStep < step)
		{
			lastStep++;
			runStep(lastStep, step - lastStep > 8);
		}
	}

	function runStep(s:Int, catchUp:Bool)
	{
		if (!catchUp)
			for (line in DIALOGUE)
				if (line.step == s)
				{
					startDialogueLine(line);
					break;
				}

		if (s == 144 || s == 1428) endDialogue();
		if (s == 1440) startPhase2();
		if (s == 1504) fadeOverlay(0, 64);
		if (s == 1824)
			for (bar in [topBar, bottomBar])
			{
				bar.visible = true;
				FlxTween.tween(bar, {alpha: 1}, 0.5);
			}
		if (s == 1952)
		{
			for (bar in [topBar, bottomBar])
				FlxTween.tween(bar, {alpha: 0}, 0.5, {onComplete: function(_) bar.visible = false});
			spellcard('Taboo "Lavatein"');
		}
		if (!catchUp && s >= 1952 && s <= 2080 && s % 2 == 0) lavateinPattern(s);
		if (s == 2080) hud.hideSpellName();
		if (s == 2368) spellcard('Taboo "Kagome, Kagome"');
		if (!catchUp && s >= 2368 && s <= 2496 && s % 2 == 0) kagomePattern(s);
		if (s == 2496)
		{
			hud.hideSpellName();
			clearBullets();
			showOverlay(true);
		}
		if (s == 2512 || s == 2656) showOverlay(false);
		if (s == 2640) showOverlay(true);
		if (s == 2912)
		{
			showOverlay(true);
			dad.visible = boyfriend.visible = false;
			if (satShader != null) setCameraShaders(camGame, [satShader]);
			fadeOverlay(0, 128);
		}
		if (s == 3040) spellcard('Taboo "Maze of Love"');
		if (!catchUp && s >= 3040 && s <= 3296 && s % 2 == 0) mazeOfLovePattern(s);
		if (s == 3296)
		{
			hud.hideSpellName(0.4);
			clearBullets();
			setCameraShaders(camGame, null);
			silhouettes(true);
		}
		if (s == 3304 || s == 3824) silhouettes(false);
		if (s == 3552) showOverlay(true);
		if (s == 3568)
		{
			showOverlay(false);
			silhouettes(true);
		}
		if (s == VIDEO_STEP) playVideo();
		if (s == 4304) fadeVideo();
		if (s == 4400) startPhase1b();
		if (s == 4656) startFourOfAKind();
		if (!catchUp && s >= 4656 && s < 4912 && s % 2 == 0) fourOfAKindPattern(s);
		if (s == 4912) endFourOfAKind();
		if (s == 5040)
		{
			darkOverlay.visible = true;
			darkOverlay.alpha = 0;
			FlxTween.cancelTweensOf(darkOverlay);
			FlxTween.tween(darkOverlay, {alpha: 1}, stepTime(120));
		}
		if (s == TITLE_STEP)
			for (txt in [titleText, subtitleText]) FlxTween.tween(txt, {alpha: 1}, 0.5, {ease: FlxEase.cubeOut});
		if (s == TITLE_STEP + TITLE_STEPS)
			for (txt in [titleText, subtitleText]) FlxTween.tween(txt, {alpha: 0}, 0.8, {ease: FlxEase.cubeIn});
		if (s == 1168) flandreArrival();
		if (!catchUp && s >= 160 && s <= 1120)
			for (wave in fairyWaves) if (wave.step == s) spawnFairy(wave);
	}

	function startPhase2()
	{
		phase = 2;
		hud.showTimer(true);
		showOverlay(true);
		setBackground(2);
		reimuFly.visible = flandreFly.visible = false;
		dad.visible = boyfriend.visible = true;
	}

	/** Paso 4400: vuelven las minis con la camara quieta en (0, 0); Flandre vaga por arriba. */
	function startPhase1b()
	{
		phase = 1;
		flandreWandering = true;
		freezeCamera(true, 0, 0);
		camOffset.set();
		camOffsetTarget.set();
		camGame.targetOffset.set();
		hud.showTimer(false);
		setBackground(1);
		reimuFly.visible = flandreFly.visible = true;
		dad.visible = boyfriend.visible = false;
	}

	function showOverlay(show:Bool)
	{
		FlxTween.cancelTweensOf(darkOverlay);
		darkOverlay.visible = show;
		darkOverlay.alpha = show ? 1 : 0;
	}

	/** Funde la capa negra a `alpha` en N pasos (y la oculta si llega a 0). */
	function fadeOverlay(alpha:Float, steps:Float)
	{
		FlxTween.cancelTweensOf(darkOverlay);
		FlxTween.tween(darkOverlay, {alpha: alpha}, stepTime(steps), {onComplete: function(_) if (alpha <= 0) darkOverlay.visible = false});
	}

	/** Siluetas blancas sin fondo (3296, 3568) o todo normal (3304, 3824). Los dos personajes se ven en ambos casos. */
	function silhouettes(on:Bool)
	{
		bg.visible = !on;
		for (char in [dad, boyfriend])
		{
			char.visible = true;
			if (on) char.setColorTransform(0, 0, 0, 1, 255, 255, 255, 0);
			else char.setColorTransform(1, 1, 1, 1, 0, 0, 0, 0);
		}
	}

	function flandreArrival()
	{
		flandreFly.visible = true;
		flandreFly.y = -400;
		flandreArrived = false;
		FlxTween.cancelTweensOf(flandreFly);
		FlxTween.tween(flandreFly, {y: FLANDRE_Y}, 1.6, {ease: FlxEase.cubeOut, onComplete: function(_) flandreArrived = true});
	}

	// ------------------------------------------------------------------ tarjetas de hechizo y bomba
	static inline final BOMB_X:Float = FRAME_X + 40;
	static inline final BOMB_Y:Float = FRAME_Y + 200;

	function spellcard(name:String)
	{
		FlxG.sound.play(Paths.sound('hakurei-ii/spellcard'));
		hud.showSpellName(name);
		spellCutinText.text = name;
		cutin(spellCutin, FRAME_X + 220, FRAME_Y + 200);
	}

	/** El nombre de una tarjeta, sobre los pies de su dibujo. */
	function cutinText(border:FlxColor):FlxText
	{
		var txt:FlxText = new FlxText(0, 0, 320, '', 22);
		txt.setFormat(Paths.font('vcr.ttf'), 22, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, border);
		txt.borderSize = 3;
		txt.visible = false;
		addHud(txt);
		return txt;
	}

	/** El nombre sigue a su tarjeta y se va con ella. */
	function placeCutinText(txt:FlxText, card:FlxSprite, x:Float)
	{
		txt.visible = card.visible;
		if (!card.visible) return;
		txt.setPosition(card.x + x, card.y + card.height - 35);
		txt.alpha = card.alpha;
	}

	/** Entra en 0.35 s, se queda 0.4 y se va en 0.5 (las dos tarjetas del mod). */
	function cutin(spr:FlxSprite, x:Float, y:Float)
	{
		spr.visible = true;
		spr.alpha = 0;
		spr.setPosition(x, y);
		FlxTween.cancelTweensOf(spr);
		FlxTween.tween(spr, {alpha: 0.95}, 0.35, {ease: FlxEase.quadOut, onComplete: function(_)
		{
			FlxTween.tween(spr, {alpha: 0}, 0.5, {startDelay: 0.4, onComplete: function(_) spr.visible = false});
		}});
	}

	function canBomb():Bool
		return bombs > 0 && bombWait <= 0 && play.startedCountdown && !play.paused && !play.endingSong && !play.isDead && !play.inCutscene;

	function triggerBomb()
	{
		bombs--;
		play.trackGauge(HakureiHUD.MAX_BOMBS - bombs);
		hud.bombs = bombs;
		// con su nombre y su entrada, como las de Flandre (el usuario, 29/12/2026); a la izquierda, su lado en el dialogo: la de Flandre va a la derecha
		var name:String = backend.GameLines.at('hakurei_bomb', 0);
		FlxG.sound.play(Paths.sound('hakurei-ii/spellcard'));
		hud.showBombName(name, BOMB_TIME);
		bombCutinText.text = name.replace(' "', '\n"'); // el nombre entre comillas, entero en su linea
		cutin(bombCutin, BOMB_X, BOMB_Y);
		if (hitTimer > 0) // deathbomb
		{
			hitTimer = 0;
			play.health = Math.min(2, play.health + hitLoss);
			FlxG.sound.play(Paths.sound('hakurei-ii/power_up'));
			trace('HAKUREI: deathbomb, ${Math.round(play.health / 2 * HakureiHUD.MAX_STARS)} estrellas');
		}
		bombWave.visible = true;
		bombWave.y = FRAME_Y + FRAME_H;
		bombWave.alpha = 0.85;
		FlxTween.cancelTweensOf(bombWave);
		FlxTween.tween(bombWave, {y: FRAME_Y - 150, alpha: 0}, 0.85, {ease: FlxEase.quadOut, onComplete: function(_) bombWave.visible = false});
		clearBullets();
		bombTimer = BOMB_TIME;
		bombWait = BOMB_TIME + BOMB_WAIT;
	}

	// ------------------------------------------------------------------ dialogo
	function startDialogueLine(line:HakureiLine)
	{
		if (dialogueBox.alpha < 1)
		{
			FlxTween.tween(dialogueBox, {alpha: 1}, 0.3);
			FlxTween.tween(dialogueText, {alpha: 1}, 0.3);
		}
		var leftX:Float = FRAME_X + 25;
		var rightX:Float = FRAME_X + 260;
		var reimu:Bool = line.speaker == 'reimu';
		var speaker:FlxSprite = reimu ? reimuPortrait : flandrePortrait;
		var other:FlxSprite = reimu ? flandrePortrait : reimuPortrait;
		var key:String = 'hakurei-ii/dialogue/${line.speaker}_${line.emotion}';
		speaker.loadGraphic(Paths.image(key));
		var scale:Float = scaleFor(key, PORTRAIT_SCALE);
		speaker.scale.set(scale, scale);
		speaker.updateHitbox();
		speaker.visible = true;
		FlxTween.cancelTweensOf(speaker);
		speaker.x = reimu ? leftX - 25 : rightX + 25;
		FlxTween.tween(speaker, {x: reimu ? leftX : rightX}, 0.25, {ease: FlxEase.quadOut});
		tintPortrait(speaker, FlxColor.WHITE, 1);
		if (other.visible)
		{
			FlxTween.cancelTweensOf(other);
			FlxTween.tween(other, {x: reimu ? rightX + 25 : leftX - 25}, 0.25, {ease: FlxEase.quadOut});
			tintPortrait(other, 0xFF666666, 0.6);
		}
		targetText = backend.GameLines.at('hakurei', DIALOGUE.indexOf(line));
		typedChars = 0;
		typeTimer = 0;
		dialogueText.text = '';
		typing = true;
	}

	function endDialogue()
	{
		typing = false;
		var parts:Array<FlxSprite> = [dialogueBox, dialogueText, reimuPortrait, flandrePortrait];
		for (spr in parts) FlxTween.tween(spr, {alpha: 0}, 0.4);
	}

	// ------------------------------------------------------------------ hadas y danmaku
	function spawnFairy(wave:HakureiFairy)
	{
		var fairy:FlxSprite = fairies.recycle(FlxSprite);
		fairy.frames = fairyFrames.get(wave.color);
		fairy.animation.addByPrefix('fly', '', 12, true);
		fairy.animation.play('fly', true);
		var key:String = 'hakurei-ii/fairy/' + wave.color;
		var scale:Float = scaleFor(key, FAIRY_SCALE);
		fairy.scale.set(scale, scale);
		fairy.updateHitbox();
		fairy.setPosition(wave.sx, wave.sy);
		fairy.alpha = 1;
		fairy.scrollFactor.set();
		fairy.antialiasing = ClientPrefs.data.antialiasing;
		fairy.cameras = [camGame];
		FlxTween.cancelTweensOf(fairy);
		FlxTween.tween(fairy, {x: wave.tx, y: wave.ty}, 1.0, {ease: FlxEase.cubeOut, onComplete: function(_)
		{
			var cx:Float = fairy.x + fairy.width / 2;
			var cy:Float = fairy.y + fairy.height / 2;
			var c1:Int = FlxG.random.int(1, 16);
			var c2:Int = FlxG.random.int(1, 16);
			switch (wave.pattern)
			{
				case 'ring': ring(cx, cy, 12, BULLET_SPEED, c1);
				case 'double': doubleRing(cx, cy, 10, BULLET_SPEED, c1, c2);
				case 'flower': flower(cx, cy, 5, BULLET_SPEED * 1.1, c1);
				case 'aimed': aimed(cx, cy, 7, BULLET_SPEED * 1.2, c1);
				case 'chaos':
					doubleRing(cx, cy, 12, BULLET_SPEED, c1, c2);
					aimed(cx, cy, 5, BULLET_SPEED * 1.3, c1);
			}
			FlxTween.tween(fairy, {y: FRAME_H + 80, alpha: 0}, 1.4, {ease: FlxEase.cubeIn, startDelay: 0.3, onComplete: function(_) fairy.kill()});
		}});
	}

	/** Una bala en coordenadas de pantalla (camHUD). Durante la bomba no sale ninguna. */
	function bullet(x:Float, y:Float, vx:Float, vy:Float, color:Int)
	{
		if (bombTimer > 0) return;
		var b:FlxSprite = bullets.recycle(FlxSprite);
		var graphic:FlxGraphic = bulletGraphics[Std.int(FlxMath.bound(color, 1, 16))];
		if (b.graphic != graphic) b.loadGraphic(graphic);
		b.scale.set(BULLET_SCALE, BULLET_SCALE);
		b.updateHitbox();
		b.setPosition(x - 12, y - 12);
		b.velocity.set(vx, vy);
		b.scrollFactor.set();
		b.antialiasing = ClientPrefs.data.antialiasing;
		b.cameras = [camHUD];
	}

	/** Las coordenadas de los patrones son del marco (0-800, 0-700), como en el mod. */
	function ring(cx:Float, cy:Float, count:Int, speed:Float, color:Int, offsetAngle:Float = 0)
	{
		for (i in 0...count)
		{
			var angle:Float = i / count * Math.PI * 2 + offsetAngle;
			bullet(FRAME_X + cx, FRAME_Y + cy, Math.cos(angle) * speed, Math.sin(angle) * speed, color);
		}
	}

	function doubleRing(cx:Float, cy:Float, count:Int, speed:Float, color1:Int, color2:Int)
	{
		ring(cx, cy, count, speed, color1, 0);
		ring(cx, cy, count, speed * 0.6, color2, Math.PI / count);
	}

	function flower(cx:Float, cy:Float, petals:Int, speed:Float, color:Int)
	{
		var count:Int = petals * 6;
		for (i in 0...count)
		{
			var angle:Float = i / count * Math.PI * 2;
			var s:Float = speed * (0.6 + 0.4 * Math.sin(angle * petals));
			bullet(FRAME_X + cx, FRAME_Y + cy, Math.cos(angle) * s, Math.sin(angle) * s, color);
		}
	}

	/** Abanico hacia donde esta Reimu (400, 550 del marco). */
	function aimed(cx:Float, cy:Float, count:Int, speed:Float, color:Int)
	{
		var base:Float = Math.atan2(550 - cy, 400 - cx);
		for (i in 0...count)
		{
			var angle:Float = base + (count > 1 ? (i / (count - 1) - 0.5) * 0.6 : 0);
			bullet(FRAME_X + cx, FRAME_Y + cy, Math.cos(angle) * speed, Math.sin(angle) * speed, color);
		}
	}

	function lavateinPattern(step:Int)
	{
		var offset:Int = step - 1952;
		var bossX:Float = 400;
		var bossY:Float = 180;
		var sweep:Float = Math.PI * 0.1 + (offset % 32) / 32 * Math.PI * 0.9;
		for (r in 1...8)
		{
			var dist:Float = r * 28;
			var speed:Float = BULLET_SPEED * 0.9;
			bullet(FRAME_X + bossX + Math.cos(sweep) * dist, FRAME_Y + bossY + Math.sin(sweep) * dist, Math.cos(sweep) * speed,
				Math.sin(sweep) * speed, 1);
		}
		if (offset % 8 == 0)
		{
			var speed:Float = BULLET_SPEED * 1.1;
			for (d in 0...5)
				bullet(FRAME_X + 50 + d * 70, FRAME_Y + 20, Math.cos(Math.PI * 0.35) * speed, Math.sin(Math.PI * 0.35) * speed, 4);
			for (d in 0...5)
				bullet(FRAME_X + 750 - d * 70, FRAME_Y + 20, Math.cos(Math.PI * 0.65) * speed, Math.sin(Math.PI * 0.65) * speed, 2);
		}
		if (offset % 16 == 0) aimed(bossX, bossY, 7, BULLET_SPEED * 1.3, 3);
	}

	/** Una rejilla de 8x8 balas que caen despacio (y duran mucho). */
	function kagomePattern(step:Int)
	{
		if ((step - 2368) % 12 != 0) return;
		var dx:Float = FRAME_W / 8;
		var dy:Float = FRAME_H / 8;
		for (i in 0...8)
			for (j in 0...8)
				bullet(FRAME_X + i * dx + dx / 2, FRAME_Y + j * dy + dy / 2, FlxG.random.float(-8, 8), FlxG.random.float(12, 25), (i + j) % 2 == 0 ? 5 : 7);
	}

	function mazeOfLovePattern(step:Int)
	{
		var offset:Int = step - 3040;
		if (offset % 2 != 0) return;
		var bossX:Float = FRAME_W / 2 - 100;
		var bossY:Float = FRAME_H / 2;
		var base:Float = offset * 0.14;
		for (a in 0...4)
		{
			var arm:Float = base + a * (Math.PI * 2 / 4);
			for (i in 0...5)
			{
				var angle:Float = arm + i * 0.06;
				var speed:Float = BULLET_SPEED * (0.75 + i * 0.1);
				bullet(FRAME_X + bossX, FRAME_Y + bossY, Math.cos(angle) * speed, Math.sin(angle) * speed, i % 2 == 0 ? 5 : 8);
			}
		}
	}

	function fourOfAKindPattern(step:Int)
	{
		var offset:Int = step - 4656;
		for (i => clone in clones)
		{
			if (!clone.visible || clone.alpha < 0.5) continue;
			var cx:Float = clone.x + clone.width * 0.5;
			var cy:Float = clone.y + clone.height * 0.5;
			var color:Int = i * 3 + 1;
			var base:Float = offset * (i % 2 == 0 ? 0.18 : -0.18) + i * (Math.PI / 2);
			for (a in 0...4)
			{
				var angle:Float = base + a * (Math.PI * 2 / 4);
				bullet(FRAME_X + cx, FRAME_Y + cy, Math.cos(angle) * BULLET_SPEED * 1.1, Math.sin(angle) * BULLET_SPEED * 1.1, color);
			}
			if (offset % 8 == 0) ring(cx, cy, 8, BULLET_SPEED * 0.85, color + 1, offset * 0.05);
			if (offset % 12 == 0) aimed(cx, cy, 3, BULLET_SPEED * 1.35, 2);
		}
	}

	function clearBullets()
	{
		bullets.forEachAlive(function(b:FlxSprite) b.kill());
	}

	// ------------------------------------------------------------------ Four of a Kind
	function startFourOfAKind()
	{
		spellcard('Taboo "Four of a Kind"');
		fourOfAKind = true;
		var startX:Float = flandreFly.x;
		var startY:Float = flandreFly.y;
		flandreFly.visible = false;
		var targets:Array<Array<Float>> = [[80, 100], [240, 140], [420, 90], [580, 130]];
		for (i => clone in clones)
		{
			FlxTween.cancelTweensOf(clone);
			clone.setPosition(startX, startY);
			clone.visible = true;
			clone.alpha = 1;
			clone.animation.play('idle', true);
			cloneHold[i] = 0;
			var angle:Float = FlxG.random.float(0, Math.PI * 2);
			var speed:Float = FlxG.random.float(140, 220);
			cloneMotion[i] = {vx: Math.cos(angle) * speed, vy: Math.sin(angle) * speed, phase: FlxG.random.float(0, Math.PI * 2),
				change: FlxG.random.float(0.8, 2.0)};
			FlxTween.tween(clone, {x: targets[i][0], y: targets[i][1]}, 0.5, {ease: FlxEase.cubeOut});
		}
	}

	function endFourOfAKind()
	{
		hud.hideSpellName();
		fourOfAKind = false;
		var merged:Int = 0;
		for (clone in clones)
		{
			FlxTween.cancelTweensOf(clone);
			FlxTween.tween(clone, {x: FLANDRE_X, y: FLANDRE_Y, alpha: 0.1}, 0.55, {ease: FlxEase.cubeInOut, onComplete: function(_)
			{
				clone.visible = false;
				if (++merged < clones.length) return;
				flandreFly.visible = true;
				flandreFly.setPosition(FLANDRE_X, FLANDRE_Y);
			}});
		}
		flandreWandering = false;
		FlxTween.tween(flandreFly, {x: FLANDRE_X, y: FLANDRE_Y}, 0.6, {ease: FlxEase.cubeOut});
		clearBullets();
	}

	function updateClones(elapsed:Float)
	{
		for (i => clone in clones)
		{
			if (!clone.visible) continue;
			cloneHold[i] = idleAfterHold(clone, cloneHold[i], elapsed);
			var m:HakureiCloneMotion = cloneMotion[i];
			m.phase += elapsed * 3.5;
			m.change -= elapsed;
			if (m.change <= 0)
			{
				m.change = FlxG.random.float(1.0, 2.2);
				var angle:Float = Math.atan2(m.vy, m.vx) + FlxG.random.float(-0.75, 0.75);
				var speed:Float = FlxG.random.float(140, 230);
				m.vx = Math.cos(angle) * speed;
				m.vy = Math.sin(angle) * speed;
			}
			clone.x += (m.vx + Math.cos(m.phase) * 30) * elapsed;
			clone.y += (m.vy + Math.sin(m.phase) * 30) * elapsed;
			if (clone.x < 30) { clone.x = 30; m.vx = Math.abs(m.vx) + FlxG.random.float(10, 50); m.vy += FlxG.random.float(-40, 40); }
			if (clone.x > 610) { clone.x = 610; m.vx = -Math.abs(m.vx) - FlxG.random.float(10, 50); m.vy += FlxG.random.float(-40, 40); }
			if (clone.y < 30) { clone.y = 30; m.vy = Math.abs(m.vy) + FlxG.random.float(10, 50); m.vx += FlxG.random.float(-40, 40); }
			if (clone.y > 220) { clone.y = 220; m.vy = -Math.abs(m.vy) - FlxG.random.float(10, 50); m.vx += FlxG.random.float(-40, 40); }
		}
	}

	/** Las minis vuelven a "idle" a los 0.45 s de cantar (o al acabar la animacion). Devuelve el contador. */
	static function idleAfterHold(spr:FlxSprite, hold:Float, elapsed:Float):Float
	{
		var anim = spr.animation.curAnim;
		if (anim == null || anim.name == 'idle') return hold;
		hold += elapsed;
		if (hold >= MINI_HOLD || anim.finished)
		{
			spr.animation.play('idle');
			return 0;
		}
		return hold;
	}

	// ------------------------------------------------------------------ video
	function playVideo()
	{
		#if VIDEOS_ALLOWED
		if (video == null) return;
		var late:Int = play.curStep - VIDEO_STEP; // empezando a mitad, llega tarde a su paso
		videoStarted = true;
		if (late > 224) return; // ya se ha ido (fadeVideo)
		videoPlaying = true;
		FlxTween.cancelTweensOf(video);
		video.alpha = 1;
		video.volumeAdjust = 1;
		if (videoReady)
		{
			video.bitmap.time = late > 8 ? Std.int(late * Conductor.stepCrochet) : 0;
			video.resume();
		}
		#end
	}

	function fadeVideo()
	{
		#if VIDEOS_ALLOWED
		if (video == null || !videoPlaying) return;
		FlxTween.tween(video, {alpha: 0}, stepTime(32), {onComplete: function(_)
		{
			video.stop();
			videoPlaying = false;
		}});
		#end
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		runSteps();
		shaderTime += elapsed;
		play.ownScore = Math.round(play.health / 2 * HakureiHUD.MAX_STARS); // las estrellas de vida (mision 'own')

		if ((Controls.instance.justPressed('dodge') #if debug || testBomb() #end) && canBomb()) triggerBomb();
		if (bombTimer > 0)
		{
			bombTimer -= elapsed;
			clearBullets();
		}
		if (bombWait > 0) bombWait -= elapsed;
		if (hitTimer > 0)
		{
			hitTimer -= elapsed;
			if (hitTimer <= 0 && play.health <= DYING) play.health = 0; // era la ultima y no ha llegado la bomba
		}
		if (invulnTimer > 0) invulnTimer -= elapsed;
		healStars(itemLife.update(elapsed, play.health >= 2));

		var shader:ErrorHandledRuntimeShader = phase == 1 ? phase1Shader : phase2Shader;
		if (shader != null) shader.setFloat('iTime', shaderTime);

		if (phase == 1)
		{
			reimuHold = idleAfterHold(reimuFly, reimuHold, elapsed);
			flandreHold = idleAfterHold(flandreFly, flandreHold, elapsed);
			if (fourOfAKind) updateClones(elapsed);
		}

		// la camara se asoma 15 px hacia la ultima flecha y vuelve (camGame.targetOffset)
		camOffset.x += (camOffsetTarget.x - camOffset.x) * (elapsed * 10);
		camOffset.y += (camOffsetTarget.y - camOffset.y) * (elapsed * 10);
		camOffsetTarget.x -= camOffsetTarget.x * (elapsed * 5);
		camOffsetTarget.y -= camOffsetTarget.y * (elapsed * 5);
		if (!cameraFrozen) camGame.targetOffset.set(camOffset.x, camOffset.y);

		placeCutinText(spellCutinText, spellCutin, -10);
		placeCutinText(bombCutinText, bombCutin, (bombCutin.width - bombCutinText.width) / 2);

		if (reimuFly.visible) reimuFly.setPosition(REIMU_X, REIMU_Y + Math.sin(shaderTime * 3) * 6);
		if (flandreFly.visible)
		{
			if (flandreWandering)
				flandreFly.setPosition(FLANDRE_X + Math.sin(shaderTime * 1.8) * 45, FLANDRE_Y + Math.cos(shaderTime * 2.2) * 20);
			else if (flandreArrived)
				flandreFly.y = FLANDRE_Y + Math.sin((shaderTime + 1.5) * 3) * 6;
		}

		if (typing)
		{
			typeTimer += elapsed;
			if (typeTimer >= TEXT_SPEED)
			{
				typeTimer = 0;
				typedChars++;
				if (typedChars <= targetText.length) dialogueText.text = targetText.substr(0, typedChars);
				else typing = false;
			}
		}

		// fuera del marco (+30 px), la bala vuelve a la reserva
		for (b in bullets.members)
			if (b != null && b.alive
				&& (b.x < FRAME_X - 30 || b.x > FRAME_X + FRAME_W + 30 || b.y < FRAME_Y - 30 || b.y > FRAME_Y + FRAME_H + 30))
				b.kill();
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (hud == null) return;
		hud.bombs = bombs;
		hud.bombActive = bombTimer > 0;
		hud.bombReady = bombWait <= 0;
		hud.invulnerable = invulnTimer > 0;
		hud.update(elapsed);
	}

	// ------------------------------------------------------------------ notas
	/** triggerCamMove del mod: 15 px hacia la flecha (izquierda, abajo, arriba, derecha). */
	function nudgeCamera(direction:Int)
	{
		switch (direction % 4)
		{
			case 0: camOffsetTarget.set(-15, 0);
			case 1: camOffsetTarget.set(0, 15);
			case 2: camOffsetTarget.set(0, -15);
			case 3: camOffsetTarget.set(15, 0);
		}
	}

	/** Las estrellas que da un objeto. */
	function healStars(stars:Int)
	{
		if (stars > 0 && !play.isDead && play.health > DYING) play.health = Math.min(2, play.health + stars * 2 / HakureiHUD.MAX_STARS);
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		nudgeCamera(note.noteData);
		if (!note.isSustainNote) healStars(itemLife.hit(play.health >= 2));
		switch (note.extraData.get('hakurei'))
		{
			case 'danmaku':
				// el mod anulaba el golpe a mas de 45 ms (la nota se iba sin hacer nada)
				if (Math.abs(note.strumTime - Conductor.songPosition) > DANMAKU_WINDOW) return;
				FlxG.sound.play(Paths.sound('hakurei-ii/danmaku_hit'));
				if (cardLife.poison(1) > 0) loseStar(DANMAKU_DAMAGE); // carta azul: las balas no quitan nada
			case 'power':
				if (play.health > DYING) play.health += POWER_HEAL * play.healthGain;
				FlxG.sound.play(Paths.sound('hakurei-ii/power_up'));
			default:
				if (phase == 1 && !isNoAnimNote(note.noteType))
				{
					reimuFly.animation.play(SING_ANIMS[note.noteData % 4], true);
					reimuHold = 0;
				}
		}
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		nudgeCamera(note.noteData);
		if (phase != 1 || isNoAnimNote(note.noteType)) return;
		var anim:String = SING_ANIMS[note.noteData % 4];
		if (flandreFly.visible)
		{
			flandreFly.animation.play(anim, true);
			flandreHold = 0;
		}
		if (fourOfAKind)
			for (i => clone in clones)
			{
				clone.animation.play(anim, true);
				cloneHold[i] = 0;
			}
	}

	/**
	 * Un fallo quita una estrella (nada si la bomba esta activa) y una nota larga cuenta una sola vez: lo que
	 * queda de ella ya no se puede tocar ni fallar. Con las sustains de Guitar Hero, Psych no contaba el fallo de
	 * la cabeza de una nota larga (marcaba la nota y salia antes de restar): se cuenta aqui.
	 */
	override function noteMiss(note:Note)
	{
		var head:Note = (note.isSustainNote && note.parent != null) ? note.parent : note;
		if (head.extraData.exists('hakureiMissed')) return;
		head.extraData.set('hakureiMissed', true);
		for (piece in head.tail)
		{
			if (piece == note || piece.wasGoodHit) continue;
			piece.ignoreNote = piece.tooLate = piece.missed = true;
			piece.canBeHit = false;
		}
		if (play.guitarHeroSustains && !note.isSustainNote && note.tail.length > 0)
		{
			if (backend.Items.count(backend.Items.NOTE_BLOCK) < 1) play.combo = 0;
			play.songScore -= 10;
			if (!play.endingSong) play.songMisses++;
			play.totalPlayed++;
			play.RecalculateRating(true);
			play.vocals.volume = 0;
		}
		missDamage();
	}

	override function noteMissPress(direction:Int)
	{
		missDamage(); // solo llega aqui sin "ghost tapping"
	}

	function missDamage()
	{
		if (bombTimer <= 0 && !play.missSpared) loseStar(MISS_DAMAGE);
	}

	/**
	 * Pierde una estrella (16/12/2026): nada durante la invulnerabilidad; si era la ultima, la carta cafe la salva una vez. Al perderla
	 * suena el golpe de Touhou (danmaku/death, de Touhou 10) y empiezan INVULN_TIME s sin perder otra, con las estrellas parpadeando.
	 * Si se puede tirar una bomba, DEATHBOMB s para que la devuelva; la ultima no mata hasta que pasan.
	 */
	function loseStar(damage:Float)
	{
		if (invulnTimer > 0 || play.isDead || play.endingSong || play.health <= DYING) return; // ya sin estrellas
		var loss:Float = damage * play.healthLoss * backend.CardLife.roll(); // carta amarilla: nada, normal o el doble
		if (loss <= 0)
		{
			invulnTimer = INVULN_TIME;
			return;
		}
		if (play.health - loss <= 0.0001 && !play.practiceMode && cardLife.savesLife())
		{
			invulnTimer = INVULN_TIME;
			return;
		}
		var before:Float = play.health;
		play.health -= loss;
		if (canBomb())
		{
			hitTimer = DEATHBOMB;
			if (play.health <= 0.0001 && !play.practiceMode) play.health = DYING;
			hitLoss = before - Math.max(0, play.health);
		}
		if (play.health <= 0.0001) return; // la ultima: el game over trae su sonido
		invulnTimer = INVULN_TIME;
		FlxG.sound.play(Paths.sound('danmaku/death'), 0.7);
	}

	#if debug
	/** Las pruebas no pulsan teclas: `-hk-bomb 20,21,30` la intenta en esos segundos y `-hk-deathbomb`, nada mas perder una estrella. */
	var bombTimes:Array<Float>;
	function testBomb():Bool
	{
		var args:Array<String> = Sys.args();
		if (args.contains('-hk-deathbomb')) return hitTimer > 0 && hitTimer < DEATHBOMB - 0.1;
		if (bombTimes == null) bombTimes = args.contains('-hk-bomb') ? args[args.indexOf('-hk-bomb') + 1].split(',').map(t -> Std.parseFloat(t) * 1000) : [];
		if (bombTimes.length < 1 || Conductor.songPosition < bombTimes[0]) return false;
		bombTimes.shift();
		trace('HAKUREI: bomba a los ${Math.round(Conductor.songPosition / 100) / 10} s: ' + (canBomb() ? 'si' : 'todavia no'));
		return true;
	}
	#end

	// ------------------------------------------------------------------ pausa y game over
	override function openSubState(SubState:flixel.FlxSubState)
	{
		#if VIDEOS_ALLOWED
		if (video == null) return;
		if (Std.isOfType(SubState, GameOverSubstate))
		{
			video.stop();
			videoPlaying = false;
		}
		else if (videoPlaying) video.pause();
		#end
	}

	override function closeSubState()
	{
		#if VIDEOS_ALLOWED
		if (video != null && videoPlaying) video.resume();
		#end
	}

	override function destroy()
	{
		if (hud != null) hud.destroy();
		if (camOffset != null) camOffset.put();
		if (camOffsetTarget != null) camOffsetTarget.put();
		#if VIDEOS_ALLOWED
		video = null; // la destruye PlayState con los demas sprites
		#end
		super.destroy();
	}
}

/**
 * Game over de Hakurei II (data/scripts/touhou_gameover.hx del mod): sin personaje, un velo oscuro, "Game Over"
 * que baja un poco al aparecer y dos opciones (Retry, Exit to Menu) en Airnt.otf, con el sonido touhou_death y
 * su musica al 80 %. Arriba/abajo para elegir y aceptar; atras tambien sale (como el game over de Psych).
 * Reintentar: fundido a negro en 0.4 s, como en el mod.
 */
@:access(substates.GameOverSubstate)
class HakureiGameOver extends GameOverCustom
{
	static final ITEMS:Array<String> = ['Retry', 'Exit to Menu'];

	var overlayCam:FlxCamera;
	var items:Array<FlxText>;
	var curSelected:Int;

	override function create()
	{
		autoLoop = false;
		endFadeDelay = 0;
		endFadeTime = 0.4;
		curSelected = 0;
		items = [];
		sub.boyfriend.visible = false;

		overlayCam = new FlxCamera();
		overlayCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(overlayCam, false);

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF080003);
		bg.alpha = 0.82;
		bg.cameras = [overlayCam];
		sub.add(bg);

		var font:String = Paths.font('Airnt.otf');
		var title:FlxText = new FlxText(0, 180, FlxG.width, 'Game Over', 72);
		title.setFormat(font, 72, 0xFFFF2255, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		title.borderSize = 4;
		title.alpha = 0;
		title.cameras = [overlayCam];
		sub.add(title);
		FlxTween.tween(title, {alpha: 1, y: 150}, 0.5, {ease: FlxEase.cubeOut});

		for (i => name in ITEMS)
		{
			var item:FlxText = new FlxText(0, 360 + i * 65, FlxG.width, name, 40);
			item.setFormat(font, 40, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			item.borderSize = 3;
			item.alpha = 0;
			item.cameras = [overlayCam];
			sub.add(item);
			items.push(item);
		}
		for (item in [title].concat(items)) item.antialiasing = ClientPrefs.data.antialiasing;
		changeSelection(0, true);

		sub.startDeathLoop(0.8); // la musica (touhou_gameover_theme) desde ya, en bucle
	}

	override function update(elapsed:Float)
	{
		if (sub.isEnding) return;
		var controls:Controls = Controls.instance;
		if (controls.UI_UP_P) changeSelection(-1);
		if (controls.UI_DOWN_P) changeSelection(1);
		if (controls.ACCEPT && ITEMS[curSelected] == 'Exit to Menu') sub.exitToMenu();
	}

	/** Aceptar solo reintenta con "Retry" elegido (con "Exit to Menu" sale update()). */
	override function canConfirm():Bool
		return ITEMS[curSelected] == 'Retry';

	override function confirm()
	{
		overlayCam.fade(FlxColor.BLACK, 0.4, false);
	}

	function changeSelection(change:Int, silent:Bool = false)
	{
		curSelected = FlxMath.wrap(curSelected + change, 0, items.length - 1);
		for (i => item in items)
		{
			FlxTween.cancelTweensOf(item);
			FlxTween.cancelTweensOf(item.scale);
			var selected:Bool = i == curSelected;
			item.color = selected ? 0xFFFFCC00 : FlxColor.WHITE;
			FlxTween.tween(item, {alpha: selected ? 1.0 : 0.45}, 0.18, {ease: FlxEase.quadOut});
			FlxTween.tween(item.scale, {x: selected ? 1.12 : 1.0, y: selected ? 1.12 : 1.0}, 0.18, {ease: selected ? FlxEase.backOut : FlxEase.quadOut});
		}
		if (!silent) backend.MenuSfx.move();
	}

	override function leave()
	{
		if (overlayCam != null && FlxG.cameras.list.contains(overlayCam)) FlxG.cameras.remove(overlayCam);
		overlayCam = null;
	}
}
