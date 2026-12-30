package states.stages;

import objects.Character;
import objects.Note;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.DustinStage.DustinZoomSprite;
import states.stages.objects.BikiniHUD;
import states.stages.objects.CodenameFeel;
import states.stages.objects.DustinHUD.DustinLyrics;
import states.stages.objects.ExtraSingers;
import states.stages.objects.ExtraSingers.ExtraSinger;
import states.stages.objects.ExtraSingers.ExtraSingerNote;
import states.stages.objects.LazyCharacters;
import substates.BikiniPauseSubState;
import substates.GameOverCustom;
import substates.GameOverSubstate;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

/**
 * Base de las canciones de Bikini Horrors (mod de Codename Engine, carpeta sponge; 15/12/2026). Hereda la camara y los
 * eventos de Codename de CodenameStage y anade lo que el mod hacia en sus scripts globales. Las canciones heredan de
 * aqui (PowerscalingStage, ParacetamolStage, RempalagoStage, TrickOrTroubleStage, SteamUnlockedStage, BarnaclesStage y,
 * desde el 18/12/2026, MilesDeLikesStage, PopACornStage, SorryMissclickStage y FlintstoneStage).
 *
 * Configuracion: data/<cancion>/bikini.json (lo escribe tools/ports/bikini_horrors.py): titulo de la ventana,
 * descripcion de la pausa, zoom del escenario, transparencia de los huecos, eventos usados, videos, texturas recortadas
 * o reducidas, game over, strumlines que cantan sin ser jugador ni rival ("extraLines"), camx/camy de cada personaje y
 * personajes con "holdNoteAnim".
 *
 * Lo que hace (por script del mod):
 *  - songs/PlayScripts.hx: HUD (BikiniHUD: textos KrabbyPatty, calificaciones que encogen); la camara se asoma 15 px
 *    hacia la flecha que canta el personaje enfocado y se inclina (0,3 grados a izquierda/derecha, la mitad arriba/
 *    abajo) con un lerp de 1/10 por fotograma; "Stop Play Tweens" lo para. Flechas y notas a 0.7 (Note.swagWidth 112,
 *    lo de Psych) con la piel images/bikini/notes/default y sin tinte.
 *  - songs/holdNoteAnim.hx: los personajes con holdNoteAnim="true" no repiten la animacion en cada trozo de nota larga.
 *  - data/events/: Bloom/Contrast/Saturation Effect (shaders bikini-bloom y bikini-saturation en camGame y camHUD, solo si
 *    la cancion usa el evento), Screen Vignette (la imagen vignette en negro sobre camHUD, no un shader), Screen
 *    Coverer, Cinematic Bars (ojo: en el mod "camHUD" las pone en camGame y al reves), Change HUD Alpha (barra, iconos,
 *    textos y flechas), Lyrics (KrabbyPatty a 34, 50 px mas abajo), VideoSprite (videos precargados, ajustados a la
 *    pantalla, en una camara bajo el HUD), Set Default Cam Zoom (camGame o camHUD), CameraSpeed (followLerp de
 *    Codename), Change Character (tambien de strumlines que no son ni jugador ni rival), Stop Play Tweens y HScript Call
 *    (funciones del script de la cancion: `scriptCall`).
 *  - data/states/pauseMenu.hx: BikiniPauseSubState. data/scripts/customGameOver.hx: el game over normal de Codename con
 *    el personaje "gameOverChar" del jugador y la musica y sonidos del mod; con customGameOver en meta.json, un video a
 *    pantalla completa que al acabar reintenta (BikiniVideoGameOver).
 *  - songs/<cancion>/scripts/events.hx: el titulo de la ventana ("windowTitle"); al salir de la cancion vuelve el del juego.
 * Sin cuenta atras: al entrar sale la tarjeta de episodio del mod (objects/EpisodeIntro) y, al empezar, el rotulo de siempre (SongCard).
 *
 * Ojo: nada de campos con valor inicial (create() se llama desde el constructor de BaseStage). Las subclases llaman a
 * super.create() / super.createPost().
 */
@:access(states.PlayState)
@:access(flixel.FlxCamera)
class BikiniStage extends CodenameStage
{
	/**
	 * Codename 1.1.0-rc1 con API_VERSION 3 (RatingManager, StrumLine, PlayState.noteMiss): ventanas de Etterna, un "shit" es un fallo y soltar una larga
	 * la pierde entera con un solo fallo, tres veces mas caro (29/12/2026, objects/CodenameFeel).
	 */
	static final RULES:CodenameRules = {
		window: 180,
		ratings: ['sick' => [0.21, 1], 'good' => [0.42, 0.75], 'bad' => [0.63, 0.45], 'shit' => [0, 0.25]],
		heal: 0.023,
		hurt: 0.0475,
		early: 1,
		drop: 0.1425,
		ratingHeal: ['good' => 0.015 / 0.023, 'bad' => 0, 'shit' => 0],
		shit: 0.05,
		beatRest: false
	};
	/** camGame.followLerp de Codename por defecto: "CameraSpeed" lo cambia (Psych: 0.04 * cameraSpeed). */
	static inline final CODENAME_FOLLOW:Float = 0.04;
	/** La chispa del motor, sin tinte y medio transparente (hasta el 29/12/2026 salia la de Psych). */
	static inline final SPLASH:String = 'bikini/splashes/default';
	/** Titulo de la ventana antes de la cancion: vuelve al salir. */
	static var savedTitle:String = null;

	var config:Dynamic;
	var textures:Map<String, Dynamic>;
	var hud:BikiniHUD;
	/** null con `-oldfeel` (pruebas: como antes del 29/12/2026). */
	var feel:CodenameFeel;
	var videoCam:FlxCamera;
	var lyrics:DustinLyrics;
	var singers:ExtraSingers;
	var linePool:Map<Int, Map<String, Character>>;
	var lineSlots:Map<Int, FlxPoint>;
	/** Strumlines cuyo personaje es la GF de Psych (siguen a la GF nueva tras su "Change Character"). */
	var gfLines:Array<Int>;
	/** Strumlines con "posed": sus personajes van a su pose y los cambios no heredan el alfa (ver setupExtraLines). */
	var posedLines:Array<Int>;
	/** bf, dad y gf antes del ultimo "Change Character" (el nuevo se pone donde estaba el viejo). */
	var prevChars:Map<String, Character>;
	/** "Bikini Change Character" (personajes sin precargar, ver objects/LazyCharacters); null si no hay. */
	var lazyChars:LazyCharacters;
	/** cameraPosition de cada personaje sin el cameraOffset de Codename (camOffsetBase). */
	var camBases:Map<Character, Array<Float>>;
	var holdChars:Array<String>;
	/** Escala de Codename puesta con setCnScale y lo que movio la camara (su updateHitbox): [escala, dx, dy]. */
	var cnScaled:Map<Character, Array<Float>>;
	/**
	 * Personajes como las instancias precargadas del evento del mod (16/12/2026, SteamUnlocked): cada nombre vuelve con
	 * la escala, el sitio (si tiene pose) y la camara con que se fue, aunque LazyCharacters lo haya rehecho. Apagado:
	 * el que vuelve va a su pose a su escala.
	 */
	var persistentChars:Bool;
	var charMemory:Map<String, Array<Float>>;
	/** persistentChars: el shader con que se fue cada uno (el Cristobal grande vuelve al final con su interferencia). */
	var charShaders:Map<String, flixel.system.FlxAssets.FlxShader>;

	// --- camara (onCameraMove y postUpdate de PlayScripts.hx)
	var camMoveOffset:Float;
	var camAngleOffset:Float;
	var tilt:Float;
	var stopPlayTweens:Bool;
	/** Si no es null, el giro de la camara parte de este angulo en cada fotograma (escenarios que fijan camGame.angle). */
	var angleBase:Null<Float>;
	/** camZooming de Codename: los "bops" y el lerp del zoom empiezan con la primera nota. */
	var zooming:Bool;
	/**
	 * Golpes de zoom de Codename 1.1 (camZoomingMult sin su 1): no suman al zoom, lo multiplican, y solo al dibujar (zoomMultiplier de las camaras). Con
	 * los de antes, por encima de 1,35 no habia ninguno: ni en Trick or Trouble (1,7) ni en Flintstone (2) (29/12/2026).
	 */
	var bopMult:Float;
	/** Mientras se dibuja: camaras con el golpe puesto y su zoom de verdad. */
	var bopped:Array<{cam:FlxCamera, zoom:Float}>;
	/** defaultHudZoom de Codename ("Set Default Cam Zoom" en camHUD). */
	var hudZoom:Float;
	/** Ultimo paso que ha visto songStep (Psych se salta pasos si un fotograma tarda mas que un paso). */
	var lastStep:Int;

	// --- efectos de pantalla
	var bloom:ErrorHandledRuntimeShader;
	var contrast:ErrorHandledRuntimeShader;
	var saturation:ErrorHandledRuntimeShader;
	/** Shaders del escenario (van antes que los de los eventos). */
	var stageGameShaders:Array<ErrorHandledRuntimeShader>;
	var stageHudShaders:Array<ErrorHandledRuntimeShader>;
	/** Shaders que el script de la cancion pone en camGame a mitad (van despues de los de los eventos). */
	var lateGameShaders:Array<ErrorHandledRuntimeShader>;
	var fxValues:Map<String, Float>;
	var fxTweens:Map<String, FlxTween>;
	var vignetteSpr:FlxSprite;
	var vignetteTween:FlxTween;
	var coverers:Map<String, FlxSprite>;
	var covererTweens:Map<String, FlxTween>;
	static inline final COVERER:String = 'cover';
	/** Camara en la que esta ahora el Screen Coverer. */
	var covererCam:String = 'camHUD';
	var bars:Array<FlxSprite>;
	var barsCam:FlxCamera;
	var barsSize:Float;
	var barsTween:FlxTween;

	#if VIDEOS_ALLOWED
	var videos:Map<String, FlxVideoSprite>;
	var curVideo:FlxVideoSprite;
	var videoPlaying:Bool;
	/**
	 * Con mas de 0 (SteamUnlocked), cada video se abre este rato (ms) antes de salir y se suelta al acabar. Con 0 se abren todos al empezar y se quedan en
	 * pausa: con sus cuatro de 1080p pasaba de 1,6 GB (29/12/2026).
	 */
	var videoLead:Float;
	/** videoLead: los que quedan por abrir, por orden. */
	var videoQueue:Array<{time:Float, name:String}>;
	/** Hora de la cancion a la que empezo el video en marcha y lo que dura (`watchVideo`). */
	var videoFrom:Float;
	var videoLength:Float;
	/** El video que arranca con la cancion y su aviso para saltarlo (26/12/2026: no se podia). */
	var introVideo:FlxVideoSprite;
	var introSkip:objects.HoldToSkip;
	#end

	/** Si sale la tarjeta de episodio del mod antes de empezar. */
	var episode:Bool = false;

	override function create()
	{
		super.create();
		episode = states.stages.objects.EpisodeIntro.wanted(play, Paths.formatToSongPath(PlayState.SONG.song)); // antes de la cuenta atras, que marca `seenCutscene`
		if (!CodenameFeel.old && (PlayState.SONG.splashSkin == null || PlayState.SONG.splashSkin.length < 1)) PlayState.SONG.splashSkin = SPLASH;
		// las imagenes de estas canciones, solo en la grafica (sin la copia en memoria): ver Paths.forceGPUCaching
		Paths.forceGPUCaching = true;
		config = loadConfig(songName);
		textures = new Map();
		var t:Dynamic = config.textures;
		if (t != null) for (key in Reflect.fields(t)) textures.set(key, Reflect.field(t, key));
		stageZoom = CodenameStage.num(config.stageZoom, 1.05);
		var hold:Array<Dynamic> = config.holdNoteAnim;
		holdChars = hold != null ? [for (c in hold) Std.string(c)] : [];
		linePool = new Map();
		lineSlots = new Map();
		gfLines = [];
		posedLines = [];
		camBases = new Map();
		cnScaled = new Map();
		persistentChars = false;
		charMemory = new Map();
		charShaders = new Map();
		camMoveOffset = 15;
		camAngleOffset = 0.3;
		tilt = 0;
		stopPlayTweens = false;
		angleBase = null;
		zooming = false;
		hudZoom = 1;
		bopMult = 0;
		bopped = [];
		lastStep = -1;
		replaySteps = true;
		fxValues = ['bloom' => 1.0, 'contrast' => 1.0, 'saturation' => 1.0];
		fxTweens = new Map();
		coverers = new Map();
		covererTweens = new Map();
		barsSize = 0;
		stageGameShaders = [];
		stageHudShaders = [];
		lateGameShaders = [];
		#if VIDEOS_ALLOWED
		videoPlaying = false;
		videoLead = 0;
		videoQueue = [];
		#end
	}

	/** data/<cancion>/bikini.json (vacio si no existe). */
	public static function loadConfig(song:String):Dynamic
	{
		var path:String = 'data/$song/bikini.json';
		if (!Paths.fileExists(path, TEXT)) return {};
		return haxe.Json.parse(Paths.getTextFromFile(path));
	}

	// ------------------------------------------------------------------ sprites del escenario
	/**
	 * Sprite como los del XML de Codename: en (x, y), escala sin updateHitbox (crece desde su centro), scroll, zoomFactor
	 * y animaciones de un atlas (`anims` = [[nombre, prefijo, fps, bucle]]). Si la imagen esta recortada o reducida
	 * (bikini.json "textures"), ver setFitScale.
	 */
	function stageSprite(key:String, x:Float, y:Float, scale:Float = 1, scrollX:Float = 1, scrollY:Float = 1,
			?anims:Array<Array<Dynamic>>, zoomFactor:Float = 1):FlxSprite
	{
		var spr:FlxSprite;
		if (zoomFactor != 1)
		{
			var zs:DustinZoomSprite = new DustinZoomSprite(x, y);
			zs.zoomFactor = zoomFactor;
			spr = zs;
		}
		else spr = new FlxSprite(x, y);
		if (anims != null)
		{
			spr.frames = Paths.getSparrowAtlas(key);
			for (a in anims) spr.animation.addByPrefix(a[0], a[1], a[2], a[3]);
			if (anims.length > 0) spr.animation.play(anims[0][0]);
		}
		else spr.loadGraphic(Paths.image(key));
		spr.scrollFactor.set(scrollX, scrollY);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		setFitScale(spr, key, scale);
		return spr;
	}

	/**
	 * Pone la escala del mod a un sprite cuya imagen bikini_horrors.py recorto (al rectangulo con algo dibujado) o redujo
	 * (factor f por eje): escala / f, y origen y desplazamiento para que cada pixel caiga donde caia en la original
	 * (origen = centro de la original en la imagen nueva; offset = origen - mitad de la original). width/height quedan los
	 * de la original sin escalar, como en Codename sin updateHitbox (los usa screenCenter). Sin recorte ni reduccion,
	 * solo la escala.
	 */
	function setFitScale(spr:FlxSprite, key:String, scale:Float)
	{
		var t:Dynamic = textures.get(key);
		if (t == null)
		{
			spr.scale.set(scale, scale);
			return;
		}
		var f:Array<Dynamic> = t.f;
		var fx:Float = CodenameStage.num(f[0], 1);
		var fy:Float = CodenameStage.num(f[1], fx);
		var size:Array<Dynamic> = t.size;
		var w:Float = size != null ? CodenameStage.num(size[0]) : spr.frameWidth / fx;
		var h:Float = size != null ? CodenameStage.num(size[1]) : spr.frameHeight / fy;
		var crop:Array<Dynamic> = t.crop;
		var cx:Float = crop != null ? CodenameStage.num(crop[0]) : 0;
		var cy:Float = crop != null ? CodenameStage.num(crop[1]) : 0;
		var ox:Float = (w / 2 - cx) * fx;
		var oy:Float = (h / 2 - cy) * fy;
		spr.origin.set(ox, oy);
		spr.offset.set(ox - w / 2, oy - h / 2);
		spr.scale.set(scale / fx, scale / fy);
		spr.width = w;
		spr.height = h;
	}

	/** <box> del XML de Codename: rectangulo de un color (makeSolid: 1x1 escalado y con updateHitbox). */
	function stageBox(color:FlxColor, w:Float, h:Float, scroll:Float = 1, zoomFactor:Float = 1):FlxSprite
	{
		var spr:FlxSprite;
		if (zoomFactor != 1)
		{
			var zs:DustinZoomSprite = new DustinZoomSprite();
			zs.zoomFactor = zoomFactor;
			spr = zs;
		}
		else spr = new FlxSprite();
		spr.makeGraphic(1, 1, FlxColor.WHITE);
		spr.color = color;
		spr.scale.set(w, h);
		spr.updateHitbox();
		spr.scrollFactor.set(scroll, scroll);
		return spr;
	}

	/** x/y de Codename de un personaje: su sitio en el escenario, sin el x/y de su XML (que Psych suma a la posicion). */
	inline function cnX(char:Character):Float
		return char.x - char.positionArray[0];

	inline function cnY(char:Character):Float
		return char.y - char.positionArray[1];

	function setCnPos(char:Character, x:Float, y:Float)
	{
		if (char != null) char.setPosition(x + char.positionArray[0], y + char.positionArray[1]);
	}

	/** Sitio de un personaje con <char name> en el XML del escenario (bikini.json "poses"), o null. */
	function poseOf(name:String):Array<Float>
	{
		var poses:Dynamic = config.poses;
		var pose:Array<Dynamic> = poses != null ? Reflect.field(poses, name) : null;
		return pose != null ? [CodenameStage.num(pose[0]), CodenameStage.num(pose[1])] : null;
	}

	/**
	 * `char.scale.set(s, s); char.updateHitbox();` del mod: la escala de Codename (bikini.json "cnScales": la del XML
	 * por la del hueco o la pose) a la de Psych, que lleva dentro la reduccion de la textura.
	 */
	function setCnScale(char:Character, s:Float)
	{
		if (char == null) return;
		var scales:Dynamic = config.cnScales;
		var base:Null<Float> = scales != null ? Reflect.field(scales, char.curCharacter) : null;
		var k:Float = char.jsonScale / (base != null && base != 0 ? base : 1);
		var cx:Float = cnX(char);
		var cy:Float = cnY(char);
		char.scale.set(s * k, s * k);
		char.updateHitbox();
		// En Codename playAnim vuelve a poner el offset (Character.playAnim: -globalOffset): el dibujo crece desde su centro, como aqui, y solo se
		// mueve la camara, que mira a x + ancho / 2: (s - 1) * fotograma original / 2. Hasta el 29/12/2026 se movia tambien el dibujo, y el
		// Cristobal grande del sotano salia 775 px a la derecha y 708 mas abajo (comparado con un video del mod).
		var dx:Float = char.frameWidth * k * (s - 1) / 2;
		var dy:Float = char.frameHeight * k * (s - 1) / 2;
		var prev:Array<Float> = cnScaled.get(char);
		var mx:Float = dx - (prev != null ? prev[1] : 0);
		var my:Float = dy - (prev != null ? prev[2] : 0);
		char.cameraPosition[0] += mx;
		char.cameraPosition[1] += my;
		// los offsets de cada animacion van multiplicados por la escala; lo que compensa la textura reducida (keepX, keepY), no
		var was:Float = prev != null ? prev[0] : base != null && base != 0 ? base : 1;
		var keepX:Float = char.frameWidth / 2 * (1 - k);
		var keepY:Float = char.frameHeight / 2 * (1 - k);
		for (off in char.animOffsets)
		{
			off[0] = keepX + (off[0] - keepX) * s / was;
			off[1] = keepY + (off[1] - keepY) * s / was;
		}
		var now:Array<Dynamic> = char.animOffsets.get(char.getAnimationName());
		if (now != null) char.offset.set(now[0], now[1]);
		var camBase:Array<Float> = camBases.get(char);
		if (camBase != null)
		{
			camBase[0] += mx;
			camBase[1] += my;
		}
		cnScaled.set(char, [s, dx, dy]);
		setCnPos(char, cx, cy);
	}

	/**
	 * persistentChars: lo que se lleva el que se va (sitio de Codename, escala de setCnScale o 0, camara sin ese ajuste y
	 * el alfa que tenia antes del cambio: Psych ya le ha puesto 0.00001).
	 */
	function rememberChar(char:Character, alpha:Float)
	{
		var scaled:Array<Float> = cnScaled.get(char);
		var sx:Float = scaled != null ? scaled[1] : 0;
		var sy:Float = scaled != null ? scaled[2] : 0;
		charShaders.set(char.curCharacter, char.shader);
		charMemory.set(char.curCharacter, [cnX(char), cnY(char), scaled != null ? scaled[0] : 0, char.cameraPosition[0] - sx, char.cameraPosition[1] - sy, alpha]);
	}

	/** persistentChars: el que vuelve, como se fue (la escala y la camara; el sitio, si tiene pose). false si es nuevo. */
	function restoreChar(char:Character, hasPose:Bool):Bool
	{
		var mem:Array<Float> = charMemory.get(char.curCharacter);
		if (mem == null) return false;
		var scaled:Array<Float> = cnScaled.get(char);
		var sx:Float = scaled != null ? scaled[1] : 0;
		var sy:Float = scaled != null ? scaled[2] : 0;
		var base:Array<Float> = camBases.get(char);
		if (base != null)
		{
			base[0] += mem[3] + sx - char.cameraPosition[0];
			base[1] += mem[4] + sy - char.cameraPosition[1];
		}
		char.cameraPosition[0] = mem[3] + sx;
		char.cameraPosition[1] = mem[4] + sy;
		if (mem[2] > 0 && (scaled == null || scaled[0] != mem[2])) setCnScale(char, mem[2]);
		if (hasPose) setCnPos(char, mem[0], mem[1]);
		return true;
	}

	/**
	 * cameraOffset de Codename de un personaje: Psych lo lleva dentro de cameraPosition (con el centro del personaje).
	 * La base (cameraPosition sin el cameraOffset del mod, de bikini.json "camOffsets") se apunta la primera vez.
	 */
	function camOffsetBase(char:Character):Array<Float>
	{
		var base:Array<Float> = camBases.get(char);
		if (base != null) return base;
		var offsets:Dynamic = config.camOffsets;
		var off:Array<Dynamic> = offsets != null ? Reflect.field(offsets, char.curCharacter) : null;
		var ox:Float = off != null ? CodenameStage.num(off[0]) : 0;
		var oy:Float = off != null ? CodenameStage.num(off[1]) : 0;
		base = [char.cameraPosition[0] - ox, char.cameraPosition[1] - oy];
		camBases.set(char, base);
		return base;
	}

	/** `char.cameraOffset.x += dx` del mod. */
	function addCamOffset(char:Character, dx:Float, dy:Float)
	{
		if (char == null) return;
		camOffsetBase(char);
		char.cameraPosition[0] += dx;
		char.cameraPosition[1] += dy;
	}

	/** `char.cameraOffset.x = x` del mod (null: ese eje no cambia). */
	function setCamOffset(char:Character, ?x:Float, ?y:Float)
	{
		if (char == null) return;
		var base:Array<Float> = camOffsetBase(char);
		if (x != null) char.cameraPosition[0] = base[0] + x;
		if (y != null) char.cameraPosition[1] = base[1] + y;
	}

	// ------------------------------------------------------------------ creacion
	override function createPost()
	{
		super.createPost();
		play.camZooming = false;
		createCameras();
		setupNotes();
		if (!CodenameFeel.old)
		{
			feel = new CodenameFeel(play, RULES);
			ownClock();
			FlxG.signals.preDraw.add(bopOn);
			FlxG.signals.preUpdate.add(bopOff);
		}
		hud = new BikiniHUD(play);
		if (!CodenameFeel.old) raiseHud();
		lyrics = new DustinLyrics(camHUD);
		lyrics.font = 'bikini-krabbypatty';
		lyrics.size = 34;
		lyrics.yOffset = 50;
		lyrics.borderSize = 2;
		setupShaders();
		setupVignette();
		if (!CodenameFeel.old) lyrics.under = vignetteSpr != null ? vignetteSpr : play.uiGroup;
		setupExtraLines();
		preloadVideos();
		var description:String = config.description != null ? Std.string(config.description) : null;
		play.pauseMenuFactory = function() return new BikiniPauseSubState(description);
		setupGameOver();
		applySlotAlpha();
		prevChars = ['bf' => boyfriend, 'dad' => dad, 'gf' => gf];
		lazyChars = LazyCharacters.create(play);
		if (lazyChars != null && PlayState.startOnTime > 0) lazyChars.preload(PlayState.startOnTime - 600, PlayState.startOnTime + 8000);
		setWindowTitle(config.windowTitle);
		updateCamera();
		camGame.snapToTarget();
		if (episode) states.stages.objects.EpisodeIntro.hold(play, Paths.formatToSongPath(PlayState.SONG.song));
	}

	/** Camaras propias de la cancion que van justo encima de camGame (Powerscaling: las vinetas). */
	function extraGameCameras():Array<FlxCamera>
		return [];

	function createCameras()
	{
		// orden: camGame, [las de la cancion], videoCam (los videos van debajo del HUD), camHUD, camOther
		videoCam = new FlxCamera();
		videoCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.remove(camHUD, false);
		FlxG.cameras.remove(camOther, false);
		for (cam in extraGameCameras()) FlxG.cameras.add(cam, false);
		FlxG.cameras.add(videoCam, false);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camOther, false);
	}

	/** Las flechas del mod ya traen su color: sin el tinte de Psych. */
	function setupNotes()
	{
		var shift:Float = CodenameFeel.old || ClientPrefs.data.middleScroll ? 0 : CodenameFeel.STRUM_SHIFT;
		for (group in [play.playerStrums, play.opponentStrums])
			for (strum in group.members)
			{
				strum.useRGBShader = false;
				if (strum.rgbShader != null) strum.rgbShader.enabled = false;
				strum.x += shift;
			}
		var splashAlpha:Float = CodenameFeel.splashAlpha();
		for (note in play.unspawnNotes)
		{
			if (note.rgbShader != null) note.rgbShader.enabled = false;
			if (note.mustPress) note.noteSplashData.a = Math.min(note.noteSplashData.a, splashAlpha);
		}
	}

	/** visible="false" en la fila del rival del chart: ni sus flechas ni sus notas (cada fotograma, despues de que PlayState las coloque). */
	function hideRival()
	{
		for (strum in play.opponentStrums.members) strum.visible = false;
		for (note in play.notes.members) if (note != null && !note.mustPress) note.visible = false;
	}

	/** Transparencia de los huecos del escenario (<gf alpha="0"/>): Codename la ponia en el personaje. */
	function applySlotAlpha()
	{
		var slots:Dynamic = config.slots;
		if (slots == null) return;
		var chars:Map<String, Character> = ['boyfriend' => boyfriend, 'dad' => dad, 'girlfriend' => gf];
		for (key => char in chars)
		{
			var s:Dynamic = Reflect.field(slots, key);
			if (s != null && char != null) char.alpha = CodenameStage.num(s.alpha, 1);
		}
	}

	function setWindowTitle(title:Dynamic)
	{
		if (title == null) return;
		var window = lime.app.Application.current.window;
		if (savedTitle == null) savedTitle = window.title;
		window.title = Std.string(title);
	}

	function hasEvent(name:String):Bool
	{
		var events:Array<Dynamic> = config.events;
		return events != null && events.contains(name);
	}

	// ------------------------------------------------------------------ game over
	function setupGameOver()
	{
		GameOverSubstate.deathSoundName = 'bikini/gameOverSFX';
		GameOverSubstate.loopSoundName = 'bikini/gameOver';
		GameOverSubstate.endSoundName = 'bikini/gameOverEnd';
		var go:Dynamic = config.gameOver;
		#if VIDEOS_ALLOWED
		if (go != null && go.video != null)
		{
			GameOverSubstate.deathSoundName = GameOverSubstate.loopSoundName = GameOverSubstate.endSoundName = '';
			GameOverSubstate.custom = new BikiniVideoGameOver(Std.string(go.video));
		}
		#end
		if (GameOverSubstate.custom == null) GameOverSubstate.custom = new BikiniGameOver();
		updateGameOverChar();
	}

	/** gameOverChar del jugador de ahora (bf-dead si no tiene; con video, el mismo jugador: no se ve). */
	function updateGameOverChar()
	{
		if (GameOverSubstate.custom != null && Std.isOfType(GameOverSubstate.custom, BikiniVideoGameOver))
		{
			GameOverSubstate.characterName = boyfriend.curCharacter;
			return;
		}
		var go:Dynamic = config.gameOver;
		var chars:Dynamic = go != null ? go.chars : null;
		var name:Dynamic = chars != null ? Reflect.field(chars, boyfriend.curCharacter) : null;
		GameOverSubstate.characterName = name != null ? Std.string(name) : 'bf-dead';
	}

	// ------------------------------------------------------------------ shaders y efectos de pantalla
	/** Shaders del escenario en camGame / camHUD (van antes que los de los eventos). Las subclases los rellenan aqui. */
	function buildStageShaders() {}

	function setupShaders()
	{
		buildStageShaders();
		// los scripts de evento solo se cargaban si la cancion usaba el evento
		if (hasEvent('Bloom Effect'))
		{
			bloom = makeShader('bikini-bloom', ['size' => 0.0, 'brightness' => 1.0, 'directions' => 8.0]);
			if (bloom != null) bloom.setInt('quality', 4);
		}
		if (hasEvent('Contrast Effect')) contrast = makeShader('bikini-saturation', ['sat' => 1.0, 'contrast' => 1.0]);
		if (hasEvent('Saturation Effect')) saturation = makeShader('bikini-saturation', ['sat' => 1.0, 'contrast' => 1.0]);
		refreshFilters();
	}

	/** Shaders de los eventos de efecto de la cancion, por orden de aparicion en el chart. */
	function eventShaders():Array<ErrorHandledRuntimeShader>
	{
		var events:Array<ErrorHandledRuntimeShader> = [];
		var order:Array<Dynamic> = config.events != null ? config.events : [];
		for (name in order)
			switch (Std.string(name))
			{
				case 'Bloom Effect': events.push(bloom);
				case 'Contrast Effect': events.push(contrast);
				case 'Saturation Effect': events.push(saturation);
			}
		return events;
	}

	/** Filtros de las camaras: los del escenario y despues los de los eventos, por orden de aparicion en el chart. */
	function refreshFilters()
	{
		var events:Array<ErrorHandledRuntimeShader> = eventShaders();
		setCameraShaders(camGame, stageGameShaders.concat(events).concat(lateGameShaders));
		setCameraShaders(camHUD, stageHudShaders.concat(events));
	}

	function setFx(key:String, value:Float)
	{
		fxValues.set(key, value);
		switch (key)
		{
			case 'bloom':
				if (bloom == null) return;
				bloom.setFloat('size', Math.max(value - 1, 0) * 4.5);
				bloom.setFloat('brightness', Math.max(value, 1));
			case 'contrast': if (contrast != null) contrast.setFloat('contrast', value);
			case 'saturation': if (saturation != null) saturation.setFloat('sat', value);
		}
	}

	/** Valor fijo o tween en N pasos desde el actual (Bloom/Contrast/Saturation Effect). */
	function fxEvent(key:String, tween:Bool, value:Float, steps:Dynamic, ease:Dynamic, type:Dynamic)
	{
		var running:FlxTween = fxTweens.get(key);
		if (running != null) running.cancel();
		if (!tween)
		{
			setFx(key, value);
			return;
		}
		fxTweens.set(key, FlxTween.num(fxValues.get(key), value, stepTime(steps), {ease: CodenameStage.easeOf(ease, type)}, function(v:Float) setFx(key, v)));
	}

	/**
	 * El orden de capas de camHUD en Codename (PlayState.create): letrero de acierto (BikiniHUD), flechas y notas, lo que
	 * los guiones ponen en su create() (letras y, encima, la vineta: `addUnderHud`) y despues la barra de vida, los iconos
	 * y los textos. En Psych la barra va debajo de las notas. Lo de postCreate() va encima de todo (`play.add`).
	 */
	function raiseHud()
	{
		play.remove(play.uiGroup, true);
		play.insert(play.members.indexOf(play.noteGroup) + 1, play.uiGroup);
	}

	/** Pone algo donde lo dejaria el create() de un guion de la cancion: encima de las notas y debajo de la vineta y la barra. */
	function addUnderHud(spr:FlxSprite)
	{
		var at:Int = CodenameFeel.old ? -1 : play.members.indexOf(vignetteSpr != null ? vignetteSpr : play.uiGroup);
		if (at >= 0) play.insert(at, spr);
		else play.add(spr);
	}

	/**
	 * Screen Vignette del mod: la imagen vignette en negro a pantalla completa en camHUD (solo con shaders, como alli).
	 * Oscurece las flechas y las letras, pero no la barra de vida (`raiseHud`).
	 */
	function setupVignette()
	{
		if (!hasEvent('Screen Vignette') || !ClientPrefs.data.shaders) return;
		vignetteSpr = new FlxSprite().loadGraphic(Paths.image('bikini/vignette'));
		vignetteSpr.setGraphicSize(FlxG.width, FlxG.height);
		vignetteSpr.updateHitbox();
		vignetteSpr.screenCenter();
		vignetteSpr.scrollFactor.set();
		vignetteSpr.color = FlxColor.BLACK;
		vignetteSpr.alpha = 0;
		vignetteSpr.antialiasing = ClientPrefs.data.antialiasing;
		vignetteSpr.cameras = [camHUD];
		play.insert(play.members.indexOf(play.uiGroup), vignetteSpr);
	}

	/** Screen Vignette: [tween?, alpha, pasos] (quadOut). */
	function vignetteEvent(p:Array<Dynamic>)
	{
		if (vignetteSpr == null) return;
		if (vignetteTween != null) vignetteTween.cancel();
		vignetteTween = null;
		var target:Float = CodenameStage.num(p[1], 0.5);
		if (p[0] == false) vignetteSpr.alpha = target;
		else vignetteTween = FlxTween.tween(vignetteSpr, {alpha: target}, stepTime(p[2]), {ease: FlxEase.quadOut});
	}

	/** "blackOverlay" de los scripts del mod: rectangulo a pantalla completa en camHUD (o la camara que se diga), encima de todo. */
	function screenBlack(?cam:FlxCamera):FlxSprite
	{
		var spr:FlxSprite = solid();
		spr.color = FlxColor.BLACK;
		spr.scale.set(FlxG.width, FlxG.height);
		spr.updateHitbox();
		spr.cameras = [cam != null ? cam : camHUD];
		play.add(spr);
		return spr;
	}

	/** Funde ese rectangulo (o lo que sea) hasta 0 y lo quita. */
	function fadeAway(spr:FlxSprite, time:Float)
	{
		FlxTween.tween(spr, {alpha: 0}, time, {onComplete: function(_)
		{
			play.remove(spr, true);
			spr.destroy();
		}});
	}

	function solid():FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		spr.scrollFactor.set();
		return spr;
	}

	/**
	 * Screen Coverer: [tween?, color, alpha, pasos, ease, tipo, camara, 'front'|'back']. Un solo rectangulo, como el
	 * script del mod: cada evento lo cambia de camara (Trick or Trouble lo pone en negro sobre camGame y lo quita con un
	 * evento sobre camHUD).
	 */
	function screenCoverer(p:Array<Dynamic>)
	{
		var camName:String = p[6] == 'camGame' ? 'camGame' : 'camHUD';
		var spr:FlxSprite = coverers.get(COVERER);
		if (spr == null)
		{
			spr = solid();
			spr.alpha = 0;
			coverers.set(COVERER, spr);
		}
		else play.remove(spr, true);
		covererCam = camName;
		spr.cameras = [camName == 'camGame' ? camGame : camHUD];
		if (p[7] == 'front') play.add(spr);
		else play.insert(0, spr);
		spr.color = parseColor(p[1], FlxColor.BLACK);
		var target:Float = CodenameStage.num(p[2], 1);
		var running:FlxTween = covererTweens.get(COVERER);
		if (running != null) running.cancel();
		if (p[0] == false) spr.alpha = target;
		else covererTweens.set(COVERER, FlxTween.tween(spr, {alpha: target}, stepTime(p[3]), {ease: CodenameStage.easeOf(p[4], p[5])}));
	}

	/**
	 * Cinematic Bars: [tween?, tamano (0-1), pasos, ease, tipo, camara]. Como en el script del mod, "camHUD" las pone en
	 * camGame (delante del juego) y "camGame" en camHUD (detras del HUD).
	 */
	function cinematicBars(p:Array<Dynamic>)
	{
		if (bars == null)
		{
			bars = [solid(), solid()];
			for (bar in bars) bar.color = FlxColor.BLACK;
		}
		var game:Bool = p[5] == 'camHUD';
		barsCam = game ? camGame : camHUD;
		for (bar in bars)
		{
			play.remove(bar, true);
			bar.cameras = [barsCam];
			if (game) play.add(bar);
			else play.insert(0, bar);
		}
		if (barsTween != null) barsTween.cancel();
		barsTween = null;
		var size:Float = CodenameStage.num(p[1], 0.2);
		if (p[0] == false) barsSize = (FlxG.height / 2) * size + 0.1;
		else barsTween = FlxTween.num(barsSize, ((FlxG.height + 20) / 2) * size, stepTime(p[2]), {ease: CodenameStage.easeOf(p[3], p[4])},
			function(v:Float) barsSize = v);
	}

	function updateScreenFx()
	{
		for (spr in coverers)
		{
			var cam:FlxCamera = covererCam == 'camGame' ? camGame : camHUD;
			// algo mas grande que la pantalla: la camara se inclina
			DustinStage.coverScreenRect(spr, cam, -FlxG.width * 0.1, -FlxG.height * 0.1, FlxG.width * 1.2, FlxG.height * 1.2);
			spr.visible = spr.alpha > 0;
		}
		if (bars != null && barsCam != null)
		{
			var h:Float = Math.max(0, barsSize);
			DustinStage.coverScreenRect(bars[0], barsCam, -150, -10, FlxG.width + 300, h);
			DustinStage.coverScreenRect(bars[1], barsCam, -150, FlxG.height - h + 10, FlxG.width + 300, h);
			for (bar in bars) bar.visible = h > 0.2;
		}
	}

	static function parseColor(value:Dynamic, fallback:FlxColor):FlxColor
	{
		if (value == null) return fallback;
		if (Std.isOfType(value, Int) || Std.isOfType(value, Float)) return FlxColor.fromInt(Std.int(value));
		var c:Null<FlxColor> = FlxColor.fromString(Std.string(value));
		return c != null ? c : fallback;
	}

	// ------------------------------------------------------------------ HUD
	/** Lo que mueve "Change HUD Alpha": barra, iconos, textos y las flechas (las notas copian la de su flecha). */
	function hudAlphaElements():Array<FlxSprite>
	{
		var out:Array<FlxSprite> = hud != null ? hud.hudElements() : [];
		for (strum in play.playerStrums.members) out.push(strum);
		for (strum in play.opponentStrums.members) out.push(strum);
		return out;
	}

	/** Change HUD Alpha: [tween?, alpha, pasos, ease, tipo] (un tween por elemento, como el mod; las colas, opacas). */
	function hudAlpha(p:Array<Dynamic>)
	{
		var target:Float = CodenameStage.num(p[1], 1);
		var elements:Array<FlxSprite> = hudAlphaElements();
		if (p[0] == false)
		{
			if (!CodenameFeel.old) solidHolds(target);
			for (e in elements)
			{
				FlxTween.cancelTweensOf(e, ['alpha']);
				e.alpha = target;
			}
			return;
		}
		var time:Float = stepTime(p[2]);
		var ease = CodenameStage.easeOf(p[3], p[4]);
		if (!CodenameFeel.old) solidHolds(target, time, ease);
		for (e in elements) FlxTween.tween(e, {alpha: target}, time, {ease: ease});
	}

	/** hudVisibility() de los escenarios del mod: flechas, barra, iconos y textos. */
	function setHudVisible(visible:Bool)
	{
		for (e in hudAlphaElements()) e.visible = visible;
		play.notes.visible = visible;
	}

	// ------------------------------------------------------------------ strumlines que cantan solas
	/**
	 * Strumlines de Codename que no son ni jugador ni rival ("extraLines" de bikini.json y data/<cancion>/
	 * extra-singers.json): la GF de Psych ({"gf": true}; tambien sin notas, para ser punto de camara) o personajes propios
	 * en un hueco del escenario, precargados para sus "Change Character" ({"slot", "player", "characters": [primero, ...]}).
	 * Con "posed": true (las canciones del 18/12/2026) cada uno va a su <char name> del XML, tambien al principio; el que
	 * entra lo hace con su propio alfa (el evento del mod cambia de instancia, no lo copia) y las strumlines sin notas
	 * tambien bailan. Sin el, como en las canciones de antes.
	 */
	function setupExtraLines()
	{
		singers = new ExtraSingers();
		if (!CodenameFeel.old) singers.repeats = function(char:Character) return !holdChars.contains(char.curCharacter);
		var notes:Map<String, Array<ExtraSingerNote>> = ExtraSingers.load(songName);
		var lines:Dynamic = config.extraLines;
		if (lines == null) return;
		for (key in Reflect.fields(lines))
		{
			var line:Int = Std.parseInt(key);
			var info:Dynamic = Reflect.field(lines, key);
			var list:Array<ExtraSingerNote> = notes.get('line$line');
			if (info.gf == true)
			{
				if (gf == null) continue;
				lineChars.set(line, gf);
				gfLines.push(line);
				if (list != null) singers.add(gf, list, '', false); // ya la mueve characterBopper
				continue;
			}
			var posed:Bool = info.posed == true;
			if (posed)
			{
				posedLines.push(line);
				singers.isLocked = function(char:Character) return lockedChars.contains(char);
			}
			var slot:String = info.slot != null ? Std.string(info.slot) : 'boyfriend';
			var slotPos:FlxPoint = switch (slot)
			{
				case 'dad': FlxPoint.get(play.DAD_X, play.DAD_Y);
				case 'girlfriend': FlxPoint.get(play.GF_X, play.GF_Y);
				default: FlxPoint.get(play.BF_X, play.BF_Y);
			}
			lineSlots.set(line, slotPos);
			var group:FlxSpriteGroup = switch (slot)
			{
				case 'dad': dadGroup;
				case 'girlfriend': gfGroup;
				default: boyfriendGroup;
			}
			var pool:Map<String, Character> = new Map();
			var names:Array<Dynamic> = info.characters != null ? info.characters : [];
			var index:Int = members.indexOf(group) + 1;
			var first:Character = null;
			for (name in names)
			{
				var char:Character = new Character(slotPos.x, slotPos.y, Std.string(name), false);
				char.x += char.positionArray[0];
				char.y += char.positionArray[1];
				var pose:Array<Float> = posed ? poseOf(char.curCharacter) : null;
				if (pose != null) setCnPos(char, pose[0], pose[1]);
				if (info.player == true) char.flipX = !char.originalFlipX; // se ve como el jugador (isPlayer de Codename)
				if (group == gfGroup) char.scrollFactor.set(gfGroup.scrollFactor.x, gfGroup.scrollFactor.y);
				pool.set(char.curCharacter, char);
				insert(index++, char);
				if (first == null) first = char;
				else char.visible = char.active = false;
			}
			linePool.set(line, pool);
			if (first == null) continue;
			lineChars.set(line, first);
			if (list != null || posed) singers.add(first, list, '', true);
		}
	}

	function singerOf(char:Character):ExtraSinger
	{
		if (singers == null) return null;
		for (s in singers.singers) if (s.char == char) return s;
		return null;
	}

	/** "Change Character" de una strumline que no es ni jugador ni rival ([indice, personaje]). */
	function swapLineCharacter(line:Int, name:String)
	{
		var pool:Map<String, Character> = linePool.get(line);
		var old:Character = lineChars.get(line);
		if (pool == null || old == null) return;
		var next:Character = pool.get(name);
		if (next == null || next == old) return;
		next.visible = next.active = true;
		if (posedLines.contains(line))
		{
			if (poseOf(name) == null) setCnPos(next, cnX(old), cnY(old)); // si no, ya esta en la suya
		}
		else
		{
			setCnPos(next, cnX(old), cnY(old));
			next.alpha = old.alpha;
		}
		var anim:String = old.getAnimationName();
		if (anim != null && next.hasAnimation(anim))
		{
			next.playAnim(anim, true);
			// el evento del mod tambien copia el contexto: una animacion especial sigue siendolo en el nuevo
			if (posedLines.contains(line) && old.specialAnim) next.specialAnim = true;
		}
		else next.dance();
		old.visible = old.active = false;
		lineChars.set(line, next);
		var singer:ExtraSinger = singerOf(old);
		if (singer != null) singer.char = next;
		lockedChars.remove(old);
		onLineCharacterChange(line, old, next);
	}

	/** Aviso a la cancion de un cambio de personaje de una strumline extra (iconos que cambian, etc.). */
	function onLineCharacterChange(line:Int, old:Character, next:Character) {}

	// ------------------------------------------------------------------ camara
	/** moveCamera de Codename + onCameraMove de PlayScripts.hx (se asoma hacia la flecha y decide el giro). */
	override function updateCamera()
	{
		if (cameraFrozen || cameraTarget < 0) return;
		var char:Character = charOfLine(cameraTarget);
		var pos:FlxPoint = lineCamPos(cameraTarget, char);
		if (pos == null) return;
		var x:Float = pos.x + focusOffset.x;
		var y:Float = pos.y + focusOffset.y;
		pos.put();
		if (!stopPlayTweens)
		{
			var suffix:String = altAnims.get(cameraTarget) == true ? '-alt' : '';
			var anim:String = char != null ? char.getAnimationName() : '';
			if (anim == 'singLEFT' + suffix)
			{
				x -= camMoveOffset;
				tilt = -camAngleOffset;
			}
			else if (anim == 'singDOWN' + suffix)
			{
				y += camMoveOffset;
				tilt = -camAngleOffset / 2;
			}
			else if (anim == 'singUP' + suffix)
			{
				y -= camMoveOffset;
				tilt = camAngleOffset / 2;
			}
			else if (anim == 'singRIGHT' + suffix)
			{
				x += camMoveOffset;
				tilt = camAngleOffset;
			}
			else tilt = 0;
		}
		camFollow.setPosition(x, y);
	}

	/**
	 * Punto de camara de una strumline (null: la camara no se mueve). Codename hace la media de los personajes visibles
	 * de la strumline; aqui cada una tiene uno (Rempalago, que tiene tres en la del jugador, lo cambia).
	 */
	function lineCamPos(line:Int, char:Character):FlxPoint
	{
		if (char == null || !char.visible) return null; // Codename no cuenta los personajes invisibles
		return codenameCamPos(char);
	}

	/** postUpdate de PlayScripts.hx: camGame.angle = fpsLerp(camGame.angle, giro, 1/10) salvo con "Stop Play Tweens". */
	function updateCameraTilt(elapsed:Float)
	{
		var from:Float = angleBase != null ? angleBase : camGame.angle;
		if (stopPlayTweens)
		{
			if (angleBase != null) camGame.angle = angleBase;
			return;
		}
		camGame.angle = FlxMath.lerp(from, tilt, fpsRatio(1 / 10, elapsed));
	}

	/** CoolUtil.fpsLerp de Codename: la fraccion por fotograma a 60 FPS. */
	static inline function fpsRatio(ratio:Float, elapsed:Float):Float
		return Math.min(1, ratio * 60 * elapsed);

	/** El zoom de Codename: lerp de 0.05 por fotograma hacia defaultCamZoom y defaultHudZoom, desde la primera nota. */
	function updateZoom(elapsed:Float)
	{
		if (!zooming) return;
		var ratio:Float = fpsRatio(0.05, elapsed);
		if (!tweenZoom) camGame.zoom = FlxMath.lerp(camGame.zoom, play.defaultCamZoom, ratio);
		camHUD.zoom = FlxMath.lerp(camHUD.zoom, hudZoom, ratio);
		bopMult = FlxMath.lerp(bopMult, 0, ratio);
	}

	override function updateBops()
	{
		// los de CodenameStage miran play.camZooming: aqui va en `zooming`
		play.camZooming = zooming;
		super.updateBops();
		play.camZooming = false;
	}

	override function bop(strength:Float)
	{
		if (feel == null) super.bop(strength);
		else if (ClientPrefs.data.camZooms && bopMult < 9) bopMult += strength;
	}

	/** Camaras del juego que llevan el golpe (las que copian el zoomMultiplier de camGame en el script de la cancion). */
	function bopCams():Array<FlxCamera>
		return [camGame];

	function bopOn()
	{
		bopOff();
		if (bopMult < 0.001 || play.isDead) return;
		for (cam in bopCams()) addBop(cam, bopGameZoom);
		addBop(camHUD, bopHudZoom);
	}

	function addBop(cam:FlxCamera, amount:Float)
	{
		if (cam == null || cam.scroll == null) return;
		bopped.push({cam: cam, zoom: cam.zoom});
		cam.zoom *= 1 + bopMult * amount;
	}

	function bopOff()
	{
		for (b in bopped) if (b.cam.scroll != null) b.cam.zoom = b.zoom;
		if (bopped.length > 0) bopped = [];
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (feel != null) feel.keepWindow();
		play.camZooming = false; // ni el lerp de Psych ni sus "bops": los hace esta clase
		updateZoom(elapsed);
		if (singers != null) singers.update();
		watchVideo();
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed); // camara de Codename (updateCamera) y notas LOCK
		updateCameraTilt(elapsed);
		updateScreenFx();
		updateHoldNotes();
		if (hud != null) hud.update(elapsed);
		// el "BOTPLAY" de Psych cae justo donde van las letras: se veia en blanco entre las letras negras de Paracetamol
		if (lyrics != null && lyrics.showing && play.botplayTxt != null) play.botplayTxt.alpha = 0;
		if (lazyChars != null) lazyChars.update();
		play.camZooming = false;
	}

	override function beatHit()
	{
		if (singers != null) singers.beatHit(curBeat);
	}

	/** stepHit de Codename: uno por paso, sin saltarse ninguno aunque el fotograma tarde (los scripts usan curStep == N). */
	override function stepHit()
	{
		while (lastStep < curStep)
		{
			lastStep++;
			if (lastStep >= 0) songStep(lastStep);
		}
	}

	/** Lo que hace la cancion en cada paso (stepHit de su script). */
	function songStep(step:Int) {}

	// ------------------------------------------------------------------ notas
	override function goodNoteHit(note:Note)
	{
		zooming = true; // en Codename cualquier nota activa los "bops"
		if (hud != null) hud.popRating(note);
		if (feel != null) feel.judged(note);
		holdHit(note, boyfriend);
	}

	override function opponentNoteHit(note:Note)
	{
		zooming = true;
		if (feel != null) feel.rivalGlow(note);
		holdHit(note, note.gfNote ? gf : dad);
	}

	/**
	 * holdNoteAnim.hx: a los personajes con holdNoteAnim="true" los trozos de nota larga no les repiten la animacion
	 * (Psych la repetia en cada uno). Las notas que vienen se marcan sin animacion y aqui solo se arranca la de una
	 * direccion nueva y se mantiene el holdTimer.
	 */
	function updateHoldNotes()
	{
		if (holdChars.length == 0) return;
		for (note in play.notes.members)
		{
			if (note == null || !note.alive || !note.isSustainNote || note.wasGoodHit) continue;
			var char:Character = note.mustPress ? boyfriend : (note.gfNote ? gf : dad);
			if (!note.extraData.exists('bikiniNoAnim')) // el de verdad (CodenameStage ya pudo cambiarlo por un LOCK)
				note.extraData.set('bikiniNoAnim', note.extraData.exists('cneNoAnim') ? note.extraData.get('cneNoAnim') : note.noAnimation);
			var hold:Bool = char != null && holdChars.contains(char.curCharacter);
			note.extraData.set('bikiniHold', hold);
			note.noAnimation = note.extraData.get('bikiniNoAnim') || hold || (char != null && lockedChars.contains(char));
		}
	}

	function holdHit(note:Note, char:Character)
	{
		if (char == null || !note.isSustainNote || note.extraData.get('bikiniHold') != true || note.extraData.get('bikiniNoAnim') == true) return;
		if (lockedChars.contains(char)) return;
		var anim:String = play.singAnimations[note.noteData % 4] + note.animSuffix;
		if (!char.hasAnimation(anim)) anim = play.singAnimations[note.noteData % 4];
		if (char.getAnimationName() != anim) char.playAnim(anim, true);
		char.holdTimer = 0;
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName == 'Change Character') afterCharacterChange(value1);
		else if (eventName == LazyCharacters.EVENT && lazyChars != null) lazyChars.change(value1, value2, strumTime);
	}

	/**
	 * Tras el "Change Character" de Psych (icono y color ya los pone Psych), lo que hacia el evento del mod: el nuevo
	 * va donde estaba el viejo (en coordenadas de Codename: el script pudo moverlo), visible y con su animacion. Despues,
	 * el personaje del game over y el cantante extra de la GF.
	 */
	function afterCharacterChange(value1:String)
	{
		for (slot => now in ['bf' => boyfriend, 'dad' => dad, 'gf' => gf])
		{
			var old:Character = prevChars.get(slot);
			prevChars.set(slot, now);
			if (old == null || now == null || old == now) continue;
			// <char name="..."> del escenario (bikini.json "poses"): su sitio; si no, el del que estaba
			var pose:Array<Float> = poseOf(now.curCharacter);
			if (persistentChars)
			{
				// el evento del mod no toca el alfa (Psych le pasa al nuevo el del viejo): el nuevo sale con el suyo, 1 la
				// primera vez o el que tenia al irse (Isaac steam y aura-monster no heredan el 0 del fundido del paso 2799)
				var mem:Array<Float> = charMemory.get(now.curCharacter);
				var ownAlpha:Float = mem != null && mem.length > 5 ? mem[5] : 1;
				rememberChar(old, now.alpha);
				now.alpha = ownAlpha;
				now.shader = charShaders.get(now.curCharacter);
			}
			if (pose == null) setCnPos(now, cnX(old), cnY(old));
			if (!(persistentChars && restoreChar(now, pose != null)) && pose != null) setCnPos(now, pose[0], pose[1]);
			now.visible = true;
			var anim:String = old.getAnimationName();
			if (anim != null && now.hasAnimation(anim) && anim != now.getAnimationName()) now.playAnim(anim, true);
		}
		updateGameOverChar();
		var key:String = value1.toLowerCase().trim();
		if (key != 'gf' && key != 'girlfriend' && key != '2') return;
		for (line in gfLines)
		{
			var old:Character = lineChars.get(line);
			var singer:ExtraSinger = singerOf(old);
			if (singer != null) singer.char = gf;
			lineChars.set(line, gf);
		}
	}

	override function codenameEvent(name:String, p:Array<Dynamic>, strumTime:Float)
	{
		switch (name)
		{
			case 'Change HUD Alpha': hudAlpha(p);
			case 'Screen Coverer': screenCoverer(p);
			case 'Cinematic Bars': cinematicBars(p);
			case 'Bloom Effect': fxEvent('bloom', p[0] != false, CodenameStage.num(p[1], 1), p[2], p[3], p[4]);
			case 'Contrast Effect': fxEvent('contrast', p[0] != false, CodenameStage.num(p[1], 1), p[2], p[3], p[4]);
			case 'Saturation Effect': fxEvent('saturation', p[0] != false, CodenameStage.num(p[1], 1), p[2], p[3], p[4]);
			case 'Screen Vignette': vignetteEvent(p);
			case 'Set Default Cam Zoom':
				if (p[1] == 'camHUD') hudZoom = CodenameStage.num(p[0], 1);
				else play.defaultCamZoom = CodenameStage.num(p[0], 1);
			case 'CameraSpeed':
				play.cameraSpeed = CodenameStage.num(p[0], CODENAME_FOLLOW) / CODENAME_FOLLOW;
				// en el mod cambia al instante; PlayState lo pone al fotograma siguiente y, si a la vez cambia el foco, la camara se movia con la velocidad de antes
				if (feel != null) camGame.followLerp = CODENAME_FOLLOW * play.cameraSpeed * play.playbackRate;
			case 'Stop Play Tweens':
				stopPlayTweens = p[0] == true || Std.string(p[0]).toLowerCase() == 'true';
			case 'Change Character':
				// strumline extra: [indice, personaje] (las de bf/dad/gf ya son el "Change Character" de Psych)
				swapLineCharacter(Std.int(CodenameStage.num(p[0])), Std.string(p[1]));
			case 'Lyrics':
				if (p[0] == 'Change text offset')
				{
					var parts:Array<String> = Std.string(p[1]).split(',');
					lyrics.xOffset = CodenameStage.num(parts[0]);
					lyrics.yOffset = CodenameStage.num(parts[1]);
				}
				else lyrics.event(p);
			case 'VideoSprite':
				playVideo(Std.string(p[0]));
				if (strumTime < 500) offerIntroSkip();
			case 'HScript Call':
				scriptCall(Std.string(p[0]), p[1] == null ? '' : Std.string(p[1]));
			default:
				bikiniEvent(name, p, strumTime);
		}
	}

	/** "HScript Call" del chart: funciones del script de la cancion (las implementa cada escenario). */
	function scriptCall(func:String, args:String) {}

	/** Eventos que no son ni de Codename ni de la base (los propios de una cancion). */
	function bikiniEvent(name:String, p:Array<Dynamic>, strumTime:Float) {}

	// ------------------------------------------------------------------ videos (VideoSprite)
	function preloadVideos()
	{
		#if VIDEOS_ALLOWED
		videos = new Map();
		var list:Dynamic = config.videos;
		if (list == null) return;
		for (name in Reflect.fields(list))
		{
			if (videoLead <= 0) loadVideo(name);
			else for (event in PlayState.SONG.events)
				for (e in (event[1] : Array<Dynamic>))
					if (e[0] == 'CNE VideoSprite' && Std.string(e[1]).contains('"$name"')) videoQueue.push({time: event[0], name: name});
		}
		videoQueue.sort(function(a, b) return a.time < b.time ? -1 : (a.time > b.time ? 1 : 0));
		openDueVideos(PlayState.startOnTime);
		#if debug if (Sys.args().contains('-slowvideo')) Sys.sleep(4); #end // pruebas: una carga lenta, para que los videos cortos se gasten en la precarga
		#end
	}

	#if VIDEOS_ALLOWED
	/** Abre un video (bikini.json "videos") y lo deja en pausa en su primer fotograma. */
	function loadVideo(name:String):FlxVideoSprite
	{
		var key:String = Std.string(Reflect.field(config.videos, name));
		var video:FlxVideoSprite = new FlxVideoSprite();
		video.antialiasing = ClientPrefs.data.antialiasing;
		video.cameras = [videoCam];
		video.scrollFactor.set();
		video.visible = false;
		video.bitmap.onFormatSetup.add(function()
		{
			if (video == null || !video.exists || video.bitmap == null || video.bitmap.bitmapData == null) return;
			// dentro de la pantalla sin deformar, centrado (como VideoSprite.hx)
			var s:Float = Math.min(FlxG.width / video.bitmap.bitmapData.width, FlxG.height / video.bitmap.bitmapData.height);
			video.scale.set(s, s);
			video.updateHitbox();
			video.screenCenter();
			// OJO (ver DustinStage): pausar dentro de onFormatSetup podia bloquear el juego; al final del fotograma
			FlxG.signals.postUpdate.addOnce(function()
			{
				if (video == null || !video.exists || video.bitmap == null || video == curVideo) return;
				video.pause();
				video.bitmap.time = 0;
			});
		});
		video.bitmap.onEndReached.add(function() FlxG.signals.postUpdate.addOnce(function() endVideo(video)));
		if (video.load(Paths.video(key)))
		{
			video.volumeAdjust = 0; // precarga: arranca mudo y se para en cuanto tiene imagen
			video.play();
		}
		else trace('bikini: no se pudo cargar videos/$key');
		add(video);
		videos.set(name, video);
		return video;
	}

	/** videoLead: abre los que salen dentro de ese rato. Empezando a mitad, tambien los de poco antes, que pueden estar en marcha. */
	function openDueVideos(pos:Float)
	{
		while (videoQueue.length > 0 && videoQueue[0].time - videoLead <= pos)
		{
			var due = videoQueue.shift();
			if (due.time > pos - 30000 && !videos.exists(due.name)) loadVideo(due.name);
		}
	}

	/** videoLead: el que ha acabado, fuera de la memoria (al final del fotograma: puede venir de un aviso del propio video). */
	function dropVideo(video:FlxVideoSprite)
	{
		if (videoLead <= 0 || videos == null) return;
		for (name => other in videos)
			if (other == video)
			{
				videos.remove(name);
				break;
			}
		FlxG.signals.postUpdate.addOnce(function()
		{
			if (!video.exists) return;
			PlayState.instance.remove(video, true);
			video.destroy();
		});
	}
	#end

	function playVideo(name:String)
	{
		#if VIDEOS_ALLOWED
		var video:FlxVideoSprite = videos != null ? videos.get(name) : null;
		// videoLead y vuelto atras (la jeringa): ya se habia soltado
		if (video == null && videoLead > 0 && videos != null && play.replayAge <= 0) video = loadVideo(name);
		if (video == null) return;
		var at:Int = PlayState.instance.videoAt(video);
		if (at < 0)
		{
			video.stop(); // empezando a mitad: ya habria acabado
			dropVideo(video);
			return;
		}
		if (curVideo != null && curVideo != video) endVideo(curVideo);
		curVideo = video;
		videoPlaying = true;
		video.visible = true;
		video.volumeAdjust = 1;
		videoFrom = Conductor.songPosition - at;
		videoLength = 0;
		if (!video.bitmap.willPlay)
		{
			// se acabo en la precarga (bombacha, de Rempalago, dura 1 s): resume() no hace nada, hay que pararlo y empezar de nuevo (como en DustinStage)
			video.stop();
			video.play();
		}
		video.bitmap.time = at;
		video.resume();
		#end
	}

	/** Si el video no llega a salir o no avisa de que ha acabado, se quita igual a su hora: se quedaba tapando la escena (29/12/2026). */
	function watchVideo()
	{
		#if VIDEOS_ALLOWED
		if (videoQueue.length > 0) openDueVideos(Conductor.songPosition);
		if (!videoPlaying || curVideo == null || curVideo.bitmap == null) return;
		videoLength = Math.max(videoLength, haxe.Int64.toInt(curVideo.bitmap.length));
		if (videoLength <= 0 && curVideo.bitmap.isPlaying) return; // aun no dice cuanto dura: que siga
		if (Conductor.songPosition > videoFrom + Math.max(videoLength, 1000) * Math.max(play.playbackRate, 1) + 700) endVideo(curVideo);
		#end
	}

	/** El video de entrada (sin notas del jugador) se salta manteniendo Esquivar: la cancion va a su final, como en las demas. */
	function offerIntroSkip()
	{
		#if VIDEOS_ALLOWED
		if (curVideo == null || introSkip != null || play.replaying || play.startedMid) return;
		introVideo = curVideo;
		introSkip = new objects.HoldToSkip(skipIntroVideo, play.camOther);
		add(introSkip);
		#end
	}

	#if VIDEOS_ALLOWED
	function skipIntroVideo()
	{
		if (curVideo != introVideo || introVideo == null || introVideo.bitmap == null) return;
		var to:Float = haxe.Int64.toInt(introVideo.bitmap.length) - 100;
		if (Conductor.songPosition >= to) return;
		play.setSongTime(to);
		play.clearNotesBefore(to);
		introVideo.bitmap.time = Std.int(to);
	}

	function endVideo(video:FlxVideoSprite)
	{
		if (video == null || video.bitmap == null) return;
		if (video == introVideo && introSkip != null) introSkip.finish();
		video.stop();
		video.visible = false;
		if (video != curVideo) return; // uno que se acaba en la precarga se queda para su hora
		curVideo = null;
		videoPlaying = false;
		dropVideo(video);
	}
	#end

	override function openSubState(SubState:flixel.FlxSubState)
	{
		#if VIDEOS_ALLOWED
		if (curVideo == null) return;
		if (Std.isOfType(SubState, GameOverSubstate)) endVideo(curVideo);
		else if (videoPlaying) curVideo.pause();
		#end
	}

	override function closeSubState()
	{
		#if VIDEOS_ALLOWED
		if (curVideo != null && videoPlaying) curVideo.resume();
		#end
	}

	override function destroy()
	{
		FlxG.signals.preDraw.remove(bopOn);
		FlxG.signals.preUpdate.remove(bopOff);
		Paths.forceGPUCaching = false;
		if (savedTitle != null)
		{
			lime.app.Application.current.window.title = savedTitle;
			savedTitle = null;
		}
		if (hud != null) hud.destroy();
		if (lazyChars != null) lazyChars.destroy();
		for (tween in fxTweens) if (tween != null) tween.cancel();
		for (p in lineSlots) p.put();
		#if VIDEOS_ALLOWED
		videos = null; // las destruye PlayState con los demas sprites
		curVideo = introVideo = null;
		introSkip = null;
		#end
		super.destroy();
	}
}

/**
 * El game over de Codename (sin video: Powerscaling, Sorry Missclick y Rempalago), con sus tiempos (30/12/2026): la musica entra cuando acaba el golpe
 * (2,40 s) o la caida, lo que llegue antes; la camara va hacia el muerto a 0,04 y, al reintentar, el fundido dura 4,23 s.
 */
@:access(substates.GameOverSubstate)
class BikiniGameOver extends GameOverCustom
{
	static inline var HIT:Float = 2.4;
	var time:Float = 0;

	public function new()
	{
		super();
		autoLoop = false;
		endFadeTime = 4.23;
	}

	override function create()
		FlxG.camera.follow(sub.camFollow, LOCKON, 0.04);

	override function update(elapsed:Float)
	{
		if (time < 0 || sub.isEnding) return;
		time += elapsed;
		if (time < HIT && !sub.animationOver()) return;
		time = -1;
		sub.startDeathLoop();
	}
}

/**
 * customGameOver.hx del mod con "customGameOver" en meta.json (Paracetamol: "credits"): en vez del game over, un video a
 * pantalla completa encima de todo; al acabar (o con aceptar) se reintenta con un fundido a negro de 0.5 s; atras sale.
 * Sin personaje, musica ni sonidos.
 */
@:access(substates.GameOverSubstate)
class BikiniVideoGameOver extends GameOverCustom
{
	var key:String;
	var cam:FlxCamera;
	#if VIDEOS_ALLOWED
	var video:FlxVideoSprite;
	#end

	public function new(key:String)
	{
		super();
		this.key = key;
		autoLoop = false;
		endFadeDelay = 0;
		endFadeTime = 0.5;
	}

	override function create()
	{
		sub.boyfriend.visible = false;
		cam = new FlxCamera();
		cam.bgColor = FlxColor.BLACK;
		FlxG.cameras.add(cam, false);
		#if VIDEOS_ALLOWED
		video = new FlxVideoSprite();
		video.antialiasing = ClientPrefs.data.antialiasing;
		video.scrollFactor.set();
		video.cameras = [cam];
		video.bitmap.onFormatSetup.add(function()
		{
			if (video == null || video.bitmap == null || video.bitmap.bitmapData == null) return;
			video.setGraphicSize(FlxG.width, FlxG.height);
			video.updateHitbox();
			video.setPosition(0, 0);
		});
		video.bitmap.onEndReached.add(function() FlxG.signals.postUpdate.addOnce(retry));
		sub.add(video);
		if (video.load(Paths.video(key))) video.play();
		else FlxG.signals.postUpdate.addOnce(retry);
		#else
		FlxG.signals.postUpdate.addOnce(retry);
		#end
	}

	function retry()
	{
		if (sub != null && !sub.isEnding) sub.endBullshit();
	}

	override function confirm()
	{
		#if VIDEOS_ALLOWED
		if (video != null && video.bitmap != null) video.stop();
		#end
		if (cam != null) cam.fade(FlxColor.BLACK, 0.5, false);
	}

	override function leave()
	{
		#if VIDEOS_ALLOWED
		if (video != null && video.bitmap != null) video.stop();
		#end
	}
}
