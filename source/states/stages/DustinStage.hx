package states.stages;

import flixel.FlxBasic;
import flixel.addons.util.FlxSimplex;
import flixel.graphics.tile.FlxDrawBaseItem;
import objects.Character;
import openfl.geom.Matrix;
import objects.Note;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.DustinHUD;
import states.stages.objects.DustinHUD.DustinLyrics;
import states.stages.objects.DustinHUD.DustinTypeText;
import states.stages.objects.ExtraSingers;
import states.stages.objects.ExtraSingers.ExtraSinger;
import states.stages.objects.ExtraSingers.ExtraSingerNote;
import substates.DustinPauseSubState;
import substates.GameOverCustom;
import substates.GameOverSubstate;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

typedef DustinPauseInfo =
{
	var character:String;
	var x:Float;
	var y:Float;
	var stats:String;
	var color:FlxColor;
	var isMonster:Null<Bool>;
}

typedef DustinGameOverInfo =
{
	var isMonster:Null<Bool>;
	var quote:String;
	var voice:String;
	var music:String;
	var retry:String;
}

typedef DustinEccoInfo =
{
	var line:Int;
	var scale:Float;
	var color:FlxColor;
	var alpha:Float;
	var anchor:String;
}

/**
 * Base de las canciones de Friday Night Dustin' (mod de Codename Engine, carpeta dustin; 17/11/2026). Hereda la camara
 * y los eventos de Codename de CodenameStage y anade lo que el mod hacia en sus scripts globales (songs/*.hx,
 * data/events/*.hx, data/scripts/*.hx). Las canciones heredan de aqui (ThermalShockStage, CorneredStage; luego
 * Perseverance y Broken Reality).
 *
 * Configuracion: data/<cancion>/dustin.json (lo escribe tools/ports/dustin.py): rotulo, color, pieles de barra y de
 * flechas, zoom de cada strumline, puntos de camara de strumlines sin personaje, pausa, game over, eventos usados,
 * texturas reducidas, strumlines ocultas que cantan ("extraLines"), videos, camx/camy de cada personaje.
 *
 * Lo que hace (por script del mod):
 *  - stage_cammovement.hx: la camara se asoma 15 px hacia la flecha que canta el personaje enfocado y se inclina 0.3
 *    grados a izquierda/derecha (se suaviza 1/10 por fotograma). `shake()` (temblor con ruido simplex) y `baseAngle`.
 *  - stage_camzooming.hx: el zoom va (0.05 por fotograma) al de la strumline enfocada (opponentZoom/playerZoom/gfZoom
 *    del escenario; -1 = el de por defecto) y el del HUD a 1; "bops" cada `bopInterval` pulsos (beat % intervalo, sin
 *    mirar "every", como el mod). Los de Codename y Psych no se usan.
 *  - stage_noteskins.hx: flechas a 0.65 (Psych: 0.7) con la piel del escenario, sin chispazos (splashSkin nulo);
 *    las notas de tipo "NOTE_*" con su textura (images/dustin/notes/types/) y su destello propio al acertarlas.
 *  - ui_ratings.hx: cada acierto cura 0.75x y cada fallo quita 2x (respecto a lo normal de Psych/Codename).
 *  - util_coolshit.hx: camHUD2 (rotulo y letras: `overlayCam`), pausa (DustinPauseSubState) y game over
 *    (DustinGameOver, gameOverUndertale.hx).
 *  - Eventos: Change HUD Alpha, New Change HUD Alpha, Screen Coverer, Cinematic Bars, Bloom/Contrast/Saturation
 *    Effect y Screen Vignette (shaders), Change Stage Zoom, Change Scroll Speed, Camera Speed, Camera Bump(Modulo),
 *    Change Character (tambien de strumlines ocultas), Change Character Offset, Change Char Anim Suffix, Idle Cam
 *    Movement, Character Ecco, Change Strum Skin (no pixel), Change Health Time Bar, Update Pause Infos, Lyrics, Video
 *    Cutscene y "HScript Call" (llama a `scriptCall` de la cancion).
 * Lo propio de cada cancion: `buildStageShaders()` (shaders del escenario, van antes que los de los eventos),
 * `scriptCall()`, `codenameEvent()` y los pasos (stepHit).
 *
 * Ojo: nada de campos con valor inicial (create() se llama desde el constructor de BaseStage). Las subclases llaman a
 * super.create() / super.createPost() y luego hacen lo suyo.
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
@:access(flixel.FlxCamera)
class DustinStage extends CodenameStage
{
	/** Pausa: lo que ensena (lo cambia "Update Pause Infos"). */
	public static var pauseInfo:DustinPauseInfo;
	public static var gameOverInfo:DustinGameOverInfo;
	/** mainColor del meta de la cancion (fullColor del mod). */
	public static var songColor:FlxColor = FlxColor.WHITE;

	/** finalNotesScale del mod (Psych dibuja las flechas a 0.7). */
	static inline final NOTES_SCALE:Float = 0.65;
	static inline final CODENAME_FOLLOW:Float = 0.04;
	/**
	 * Como se juega el mod (28/12/2026): el motor es Codename 1.0.1 y ui_ratings.hx deja su hitWindow de 250 en 175 ms. Una nota se puede tocar hasta la mitad
	 * antes (87,5) y hasta 175 despues; sick, good y bad llegan a 35, 70 y 87,5 ms.
	 */
	static inline final HIT_WINDOW:Float = 250 * 0.7;
	static final RATINGS:Map<String, Array<Float>> = ['sick' => [0.2, 1], 'good' => [0.4, 0.75], 'bad' => [0.5, 0.45], 'shit' => [0, 0.25]];
	/** Vida de Codename por nota (de 0 a 2) y lo que ui_ratings.hx hace con ella: los aciertos curan menos y los fallos quitan el doble. */
	static inline final HEAL:Float = 0.023 * 0.75;
	static inline final HURT:Float = 0.0475 * 2;
	static final DIRS:Array<String> = ['left', 'down', 'up', 'right'];

	var config:Dynamic;
	var textures:Map<String, Float>;
	var hud:DustinHUD;
	/** camHUD2 del mod: encima del HUD (rotulo, letras). */
	var overlayCam:FlxCamera;
	var videoCam:FlxCamera;
	var lyrics:DustinLyrics;
	/** false = el rotulo no sale solo al empezar (Thermal Shock lo saca en el paso 175). */
	var autoTitleCard:Bool;
	var strumScale:Float;
	/** Separacion de las flechas del jugador (strumScale de su strumline en el chart de Codename; solo You Are lo tiene: 1,2). */
	var playerSpacing:Float = 1;

	// --- zoom (stage_camzooming.hx)
	var lineZooms:Map<Int, Float>;
	var zoomTweens:Map<String, FlxTween>;
	var lerpCamZoom:Bool;
	var zoomLerpMult:Float;
	var hudZoomMult:Float;

	// --- camara (stage_cammovement.hx, Idle Cam Movement, Change Character Offset)
	var camFollowChars:Bool;
	var camAngleChars:Bool;
	var camMoveOffset:Float;
	var camAngleOffset:Float;
	var tilt:Float;
	public var baseAngle:Float;
	var lastBaseAngle:Float;
	var linePoints:Map<Int, FlxPoint>;
	var camOffsets:Map<String, Array<Float>>;
	var camShifts:Map<Character, FlxPoint>;
	var camShiftTweens:Map<Int, Array<FlxTween>>;
	var idleMulti:Float;
	var idleAngleMulti:Float;
	var idleTime:Float;
	public var idleSpeed:Float;
	var trauma:Float;
	var traumaSpeed:Float;
	var traumaOffsets:Array<Float>;

	// --- efectos
	/** Ultimos filtros puestos en cada camara por setFiltersIfChanged (para no rehacerlos en cada fotograma). */
	var appliedFilters:Map<FlxCamera, Array<ErrorHandledRuntimeShader>>;
	var stageGameShaders:Array<ErrorHandledRuntimeShader>;
	var stageHudShaders:Array<ErrorHandledRuntimeShader>;
	/** Shaders de camGame que se ponen despues de los de los eventos (los anade la cancion a mitad). */
	var lateGameShaders:Array<ErrorHandledRuntimeShader>;
	var bloom:ErrorHandledRuntimeShader;
	var contrast:ErrorHandledRuntimeShader;
	var saturation:ErrorHandledRuntimeShader;
	var vignette:ErrorHandledRuntimeShader;
	var fxValues:Map<String, Float>;
	/** Valores propios de una cancion que mueven sus pasos (val / setVal / tweenVal) y se pasan a sus shaders. */
	var vals:Map<String, Float>;
	var valTweens:Map<String, FlxTween>;
	var fxTweens:Map<String, FlxTween>;
	var coverers:Map<String, FlxSprite>;
	var covererTweens:Map<String, FlxTween>;
	var bars:Array<FlxSprite>;
	var barsCam:FlxCamera;
	var barsSize:Float;
	var barsTween:FlxTween;
	var hudAlphaTween:FlxTween;

	// --- strumlines ocultas que cantan
	var singers:ExtraSingers;
	var lineSlots:Map<Int, FlxPoint>;
	var linePool:Map<Int, Map<String, Character>>;
	var lineSuffix:Map<Int, String>;
	var prevChars:Map<String, Character>;

	// --- notas con textura propia ("NOTE_undyne"...)
	var typeConfirms:Map<String, Array<FlxSprite>>;

	// --- Character Ecco
	var eccos:Map<Int, DustinEccoInfo>;

	#if VIDEOS_ALLOWED
	var videos:Map<String, FlxVideoSprite>;
	var curVideo:FlxVideoSprite;
	/** Cuando empezo el que se ve, en el tiempo de la cancion, y lo que dura (0 hasta que se sabe). */
	var videoFrom:Float;
	var videoLength:Float;
	#end
	var videoPlaying:Bool;
	var camWasVisible:Bool;

	/** Esta cancion ha quitado el paso fijo de flixel: hay que volver a ponerlo al salir. */
	var stepFreed:Bool;
	/** Punto casi invisible que se dibuja el ultimo en camGame mientras hay un destello o un fundido (`watchFlash`). */
	var flashBase:FlxSprite;

	// --- giro de camara dentro del recorte (applyTilt) y medidas para el probador
	var tiltMatrix:Matrix;
	var tiltOutside:Map<FlxCamera, Bool>;
	/** -dustinold: giro como flixel y todos los filtros puestos (para medir el antes); solo pruebas. */
	var oldTilt:Bool;
	var perfLog:Array<String>;
	var perfNext:Float;
	/**
	 * Pruebas (-test): sprites vigilados (nombre => sprite) y la escala mas alta a la que se han visto en pantalla (zoom de su
	 * camara x escala: pixeles de pantalla de 1280x720 por pixel de su textura de ahora), por tramos de 5 s. Si el maximo de
	 * todos los tramos en que se ve queda por debajo de 1, la textura se puede reducir a ese factor sin que cambie nada
	 * (`dustin_perf.txt`, "escala").
	 */
	var zoomWatch:Map<String, FlxSprite>;
	var zoomSeen:Map<String, Float>;

	override function create()
	{
		super.create();
		config = loadConfig(songName);
		textures = new Map();
		var tex:Dynamic = config.textures;
		if (tex != null) for (key in Reflect.fields(tex)) textures.set(key, Reflect.field(tex, key));
		stageZoom = CodenameStage.num(config.stageZoom, 1.05);

		lineZooms = new Map();
		var zooms:Dynamic = config.lineZooms;
		if (zooms != null) for (key in Reflect.fields(zooms)) lineZooms.set(Std.parseInt(key), CodenameStage.num(Reflect.field(zooms, key), -1));
		linePoints = new Map();
		var points:Dynamic = config.linePoints;
		if (points != null) for (key in Reflect.fields(points))
		{
			var p:Array<Dynamic> = Reflect.field(points, key);
			linePoints.set(Std.parseInt(key), FlxPoint.get(CodenameStage.num(p[0]), CodenameStage.num(p[1])));
		}
		camOffsets = new Map();
		var offs:Dynamic = config.camOffsets;
		if (offs != null) for (key in Reflect.fields(offs))
		{
			var p:Array<Dynamic> = Reflect.field(offs, key);
			camOffsets.set(key, [CodenameStage.num(p[0]), CodenameStage.num(p[1])]);
		}

		zoomTweens = new Map();
		lerpCamZoom = true;
		zoomLerpMult = hudZoomMult = 1;
		camFollowChars = camAngleChars = true;
		camMoveOffset = 15;
		camAngleOffset = 0.3;
		tilt = baseAngle = lastBaseAngle = 0;
		camShifts = new Map();
		camShiftTweens = new Map();
		idleMulti = idleAngleMulti = idleTime = 0;
		idleSpeed = 1;
		trauma = traumaSpeed = 0;
		traumaOffsets = [0, 0, 0];
		appliedFilters = new Map();
		stageGameShaders = [];
		stageHudShaders = [];
		lateGameShaders = [];
		fxValues = ['bloom' => 1.0, 'contrast' => 1.0, 'saturation' => 1.0, 'vigAmount' => 0.1, 'vigStrength' => 0.1];
		fxTweens = new Map();
		vals = new Map();
		fadeEnds = new Map();
		fadeTargets = new Map();
		valTweens = new Map();
		coverers = new Map();
		covererTweens = new Map();
		barsSize = 0;
		lineSlots = new Map();
		linePool = new Map();
		lineSuffix = new Map();
		prevChars = new Map();
		typeConfirms = new Map();
		eccos = new Map();
		videoPlaying = false;
		camWasVisible = true;
		tiltMatrix = new Matrix();
		tiltOutside = new Map();
		oldTilt = Sys.args().contains('-dustinold');
		// Como en Codename: camara, fundidos y ataques van a la hora de la musica aunque bajen los FPS (el, 28/12/2026). El paso fijo de flixel los ponia a
		// camara lenta. Solo en estas diez: en las demas se queda (el, 27/12/2026), asi que destroy() lo vuelve a poner.
		stepFreed = modFeel() && FlxG.fixedTimestep;
		if (stepFreed) FlxG.fixedTimestep = false;
		#if debug
		if (Sys.args().contains('-dustinreal')) FlxG.maxElapsed = 1; // pruebas: guardar una captura para el juego medio segundo; que lo recupere de golpe
		watchSteps();
		#end
		perfLog = #if debug states.SongTester.running ? [] : #end null; // SongTester solo existe en debug
		perfNext = 0;
		zoomWatch = new Map();
		zoomSeen = new Map();
		autoTitleCard = true;
		strumScale = NOTES_SCALE / 0.7;
		bopInterval = 4; // Codename: cada 4 pulsos con fuerza 1 hasta que un evento diga otra cosa
		bopStrength = 1;

		play.songCard = false; // el rotulo es el Undertale del mod
		songColor = parseColor(config.color, FlxColor.WHITE);
		var pause:Dynamic = config.pause != null ? config.pause : {};
		pauseInfo = {
			character: pause.character != null ? Std.string(pause.character) : songName,
			x: CodenameStage.num(pause.x), y: CodenameStage.num(pause.y),
			stats: pause.stats != null ? Std.string(pause.stats) : '* GASTER - ?? ATK ?? DEF\n* Dark, yet darker.\n* You are not supposed to see this.',
			color: songColor, isMonster: pause.isMonster
		};
		var go:Dynamic = config.gameOver != null ? config.gameOver : {};
		gameOverInfo = {
			isMonster: go.isMonster, quote: go.quote != null ? Std.string(go.quote) : "Don't lose hope!",
			voice: go.voice != null ? Std.string(go.voice) : 'default', music: go.music, retry: go.retry
		};
		GameOverSubstate.custom = new DustinGameOver();
		// sin personaje muerto, sonido ni musica de Psych: lo hace todo DustinGameOver
		GameOverSubstate.deathSoundName = GameOverSubstate.loopSoundName = GameOverSubstate.endSoundName = '';
	}

	/** data/<cancion>/dustin.json (vacio si no existe). */
	public static function loadConfig(song:String):Dynamic
	{
		var path:String = 'data/$song/dustin.json';
		if (!Paths.fileExists(path, TEXT)) return {};
		return haxe.Json.parse(Paths.getTextFromFile(path));
	}

	static function parseColor(value:Dynamic, fallback:FlxColor):FlxColor
	{
		if (value == null) return fallback;
		if (Std.isOfType(value, Int) || Std.isOfType(value, Float)) return FlxColor.fromInt(Std.int(value));
		var c:Null<FlxColor> = FlxColor.fromString(Std.string(value));
		return c != null ? c : fallback;
	}

	/** Escala para que una imagen reducida por dustin.py se vea al tamano del mod. */
	function scaleFor(key:String, scale:Float):Float
	{
		var factor:Null<Float> = textures.get(key);
		return (factor == null || factor <= 0) ? scale : scale / factor;
	}

	/**
	 * Sprite de escenario como los de Codename: en (x, y), escala sin updateHitbox (crece desde su centro), scroll y
	 * animaciones de un atlas (`anims` = [[nombre, prefijo, fps, bucle]]). Si la imagen esta reducida, corrige escala y
	 * desplazamiento para que se vea igual (tools/ports/texture_fit.py).
	 */
	function stageSprite(key:String, x:Float, y:Float, scale:Float = 1, scrollX:Float = 1, scrollY:Float = 1, ?anims:Array<Array<Dynamic>>,
			?zoomFactor:Float):FlxSprite
	{
		var spr:FlxSprite;
		if (zoomFactor != null && zoomFactor != 1)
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
		var factor:Null<Float> = textures.get(key);
		if (factor != null && factor > 0 && factor < 1)
		{
			// origen viejo = frame/f / 2: offset' = (f - 1) * origen viejo
			spr.offset.set((factor - 1) * spr.frameWidth / factor * 0.5, (factor - 1) * spr.frameHeight / factor * 0.5);
		}
		var s:Float = scaleFor(key, scale);
		spr.scale.set(s, s);
		spr.scrollFactor.set(scrollX, scrollY);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	override function createPost()
	{
		super.createPost();
		play.camZooming = false; // el zoom lo lleva esta clase
		createCameras();
		setupNotes();
		if (modFeel()) setupFeel();
		setupStrums();
		buildHud();
		lyrics = new DustinLyrics(overlayCam);

		setupShaders();
		setupExtraLines();
		preloadVideos();
		GameOverSubstate.characterName = boyfriend.curCharacter; // sin personaje muerto: reusa a BF (no se ve)

		// stage_cammovement postCreate: la camara empieza 100 px por encima de la strumline 0
		var start:FlxPoint = targetPoint(cameraTarget);
		if (start != null)
		{
			camFollow.setPosition(start.x, start.y - 100);
			start.put();
		}
		camGame.snapToTarget();
		for (key in ['bf', 'dad', 'gf']) prevChars.set(key, charOf(key));
		codenameEventOrder();
		FlxG.signals.preDraw.add(applyTilt);
	}

	/** El HUD del mod, su rotulo y su pausa (Swing's Hell Tequilla, que solo comparte los guiones de camara, pone los suyos). */
	function buildHud()
	{
		var skins:Dynamic = config.skins != null ? config.skins : {};
		var iconOffsets:Map<String, Array<Float>> = new Map();
		var io:Dynamic = config.iconOffsets;
		if (io != null) for (key in Reflect.fields(io))
		{
			var p:Array<Dynamic> = Reflect.field(io, key);
			iconOffsets.set(key, [CodenameStage.num(p[0]), CodenameStage.num(p[1])]);
		}
		hud = new DustinHUD(play, overlayCam, songColor, skins.health != null ? skins.health : 'snowdin',
			skins.time != null ? skins.time : 'snowdin', iconOffsets);
		hud.createTitleCard(config.title != null ? Std.string(config.title) : PlayState.SONG.song,
			config.subtitle != null ? Std.string(config.subtitle) : '* Someone made this song/pause(0.5)/\n  but you dont know who');
		var length:Float = CodenameStage.num(config.timeLength, -1);
		if (length > 0) hud.timeLengthOverride = length;
		play.pauseMenuFactory = function() return new DustinPauseSubState();
	}

	/**
	 * Codename ordena los eventos de mayor a menor tiempo (orden estable) y los va sacando del final: los que caen en el
	 * mismo tiempo se ejecutan AL REVES que en el chart (Psych, en orden). Los charts del mod cuentan con eso: [tween a 1]
	 * + [fijar a 2] es "salta a 2 y vuelve a 1", y un Change Character Offset junto a un Change Character mueve la camara
	 * del personaje que se va.
	 */
	function codenameEventOrder()
	{
		var list:Array<EventNote> = play.eventNotes;
		var i:Int = 0;
		while (i < list.length)
		{
			var j:Int = i + 1;
			while (j < list.length && list[j].strumTime == list[i].strumTime) j++;
			if (j - i > 1)
			{
				var run:Array<EventNote> = list.slice(i, j);
				run.reverse();
				for (k in 0...run.length) list[i + k] = run[k];
			}
			i = j;
		}
	}

	/** Giro (grados) hasta el que la camara gira su contenido dentro del recorte en vez de girarse entera. */
	static inline final TILT_INSIDE_MAX:Float = 5;

	/**
	 * Antes de dibujar: el giro pequeno de las camaras (la inclinacion de 0,3 grados de stage_cammovement) se hace dentro
	 * de su recorte (canvas) y no en flashSprite. Si se gira flashSprite, OpenFL agranda la textura de los filtros un 25 %
	 * (y no la vuelve a encoger: 1607x910 en vez de 1281x721, 1,58 veces los pixeles en cada pasada de cada shader) y
	 * los shaders que dependen de la posicion en pantalla (vineta, niebla, nieve, pixelado) se descuadran porque la vista
	 * queda en una esquina de esa textura. Los giros grandes (Perseverance: -120 y -60 grados) siguen siendo de flixel
	 * (con la ventana girada, como el mod); al volver se libera la textura grande.
	 */
	@:access(openfl.display.DisplayObject)
	function applyTilt()
	{
		if (oldTilt) return;
		var sx:Float = FlxG.scaleMode.scale.x;
		var sy:Float = FlxG.scaleMode.scale.y;
		for (cam in FlxG.cameras.list)
		{
			if (cam == null || cam.canvas == null || cam.flashSprite == null) continue;
			var inside:Bool = Math.abs(cam.angle) <= TILT_INSIDE_MAX;
			// lo mismo que updateInternalSpritePositions de flixel, mas el giro alrededor del centro de la vista
			var m:Matrix = tiltMatrix;
			m.setTo(cam.totalScaleX, 0, 0, cam.totalScaleY, -0.5 * cam.width * (cam.scaleX - cam.initialZoom) * sx,
				-0.5 * cam.height * (cam.scaleY - cam.initialZoom) * sy);
			if (inside && cam.angle != 0)
			{
				var cx:Float = 0.5 * cam.width * cam.initialZoom * sx;
				var cy:Float = 0.5 * cam.height * cam.initialZoom * sy;
				m.translate(-cx, -cy);
				m.rotate(cam.angle * Math.PI / 180);
				m.translate(cx, cy);
			}
			cam.canvas.transform.matrix = m;
			var rotation:Float = inside ? 0 : cam.angle;
			if (cam.flashSprite.rotation != rotation) cam.flashSprite.rotation = rotation;
			if (!inside) tiltOutside.set(cam, true);
			else if (tiltOutside.remove(cam))
			{
				// la textura de los filtros crecio con el giro grande: se tira y OpenFL la rehace a su tamano
				var spr = cam.flashSprite;
				for (bitmap in [spr.__cacheBitmapData, spr.__cacheBitmapData2, spr.__cacheBitmapData3]) if (bitmap != null) bitmap.dispose();
				spr.__cacheBitmap = null;
				spr.__cacheBitmapData = spr.__cacheBitmapData2 = spr.__cacheBitmapData3 = null;
				spr.__cacheBitmapRenderer = null;
			}
		}
	}

	/** Pruebas: apunta la escala en pantalla de los sprites vigilados (solo si se ven: visibles, alfa > 0 y dentro de la camara). */
	function watchZoom()
	{
		if (perfLog == null) return;
		// los personajes de cada momento (con su nombre) y los sprites que apunte cada escenario
		var chars:Array<Character> = [dad, boyfriend, gf];
		if (lineChars != null) for (c in lineChars) chars.push(c);
		for (c in chars) if (c != null) noteZoom(c.curCharacter, c);
		for (name => spr in zoomWatch) noteZoom(name, spr);
	}

	/** Pruebas: noteZoom con el nombre del sprite (personaje o vigilado); para los que se dibujan en otra camara a mano. */
	function noteZoomOf(spr:FlxSprite)
	{
		if (perfLog == null) return;
		if (Std.isOfType(spr, Character))
		{
			var c:Character = cast spr;
			noteZoom(c.curCharacter, spr);
			return;
		}
		for (name => s in zoomWatch) if (s == spr)
		{
			noteZoom(name, spr);
			return;
		}
	}

	function noteZoom(name:String, spr:FlxSprite)
	{
		if (spr == null || !spr.visible || spr.alpha <= 0.001 || !spr.alive) return;
		for (cam in spr.cameras)
		{
			if (cam == null || !cam.visible || cam.alpha <= 0 || !spr.isOnScreen(cam)) continue;
			var z:Float = cam.zoom * Math.max(Math.abs(spr.scale.x), Math.abs(spr.scale.y));
			var prev:Null<Float> = zoomSeen.get(name);
			if (prev == null || z > prev) zoomSeen.set(name, z);
		}
	}

	/**
	 * Probador (SongTester): cada 5 s de cancion apunta en dustin_perf.txt las llamadas de dibujo, las pasadas de shader
	 * de camara y los megapixeles que mueven (tamano de la textura de filtros x numero de filtros, camaras visibles).
	 */
	@:access(openfl.display.DisplayObject)
	function logPerf()
	{
		if (perfLog == null || Conductor.songPosition < perfNext) return;
		perfNext = Conductor.songPosition + 5000;
		var passes:Int = 0;
		var pixels:Float = 0;
		var sizes:Array<String> = [];
		for (cam in FlxG.cameras.list)
		{
			if (cam == null || !cam.visible || cam.flashSprite == null || cam.flashSprite.filters == null) continue;
			var n:Int = cam.flashSprite.filters.length;
			var bitmap = cam.flashSprite.__cacheBitmapData;
			if (n == 0 || bitmap == null) continue;
			passes += n;
			pixels += bitmap.width * bitmap.height * n;
			sizes.push('${bitmap.width}x${bitmap.height}*$n');
		}
		var seen:Array<String> = [for (name => z in zoomSeen) '$name=${Math.round(z * 1000) / 1000}'];
		seen.sort(Reflect.compare);
		perfLog.push('${Math.round(Conductor.songPosition / 100) / 10}s dibujos=${FlxDrawBaseItem.drawCalls} pasadas=$passes Mpx=${Math.round(pixels / 10000) / 100} [${sizes.join(' ')}]'
			+ (seen.length > 0 ? ' escala ' + seen.join(' ') : ''));
		zoomSeen.clear(); // la escala de cada tramo de 5 s
		try sys.io.File.saveContent('dustin_perf.txt', perfLog.join('\n')) catch (e:Dynamic) {}
	}

	#if debug
	static var syncRows:Array<String>;
	static var syncFrom:Float = 0;
	static var syncTicks:Int = 0;
	static var syncFrames:Int = 0;
	static var syncSteps:Int = 0;
	static var syncSum:Float = 0;
	static var syncWorst:Float = 0;
	static var syncGame:Float = 0;

	/**
	 * Pruebas: `-synclog <archivo>` apunta cada segundo de verdad el de la cancion, los fotogramas, los pasos de juego, cuantos segundos ha avanzado el
	 * juego, cuantos ms van las notas por detras de la musica (de media y como mucho), la vida, los fallos y el zoom.
	 */
	function logSync()
	{
		var args:Array<String> = Sys.args();
		var at:Int = args.indexOf('-synclog');
		if (at < 0 || play.startingSong || play.endingSong || FlxG.sound.music == null) return;
		if (syncRows == null) syncRows = ['cancion\tfotogramas\tpasos\tjuego\tretraso\tpeor\tvida\tfallos\tzoom'];
		syncSteps++;
		syncGame += FlxG.elapsed;
		if (FlxG.game.ticks != syncTicks) syncFrames++;
		syncTicks = FlxG.game.ticks;
		var late:Float = FlxG.sound.music.time + Conductor.offset - Conductor.songPosition;
		syncSum += late;
		if (Math.abs(late) > Math.abs(syncWorst)) syncWorst = late;
		var now:Float = haxe.Timer.stamp();
		if (now - syncFrom < 1) return;
		if (syncFrom > 0) syncRows.push('${Math.round(Conductor.songPosition / 100) / 10}\t$syncFrames\t$syncSteps\t${Math.round(syncGame * 100) / 100}\t${Math.round(syncSum / syncSteps)}\t${Math.round(syncWorst)}\t${Math.round(play.health * 1000) / 1000}\t${play.songMisses}\t${Math.round(camGame.zoom * 1000) / 1000}');
		syncFrom = now;
		syncFrames = syncSteps = 0;
		syncSum = syncWorst = syncGame = 0;
		sys.io.File.saveContent(args[at + 1], syncRows.join('\n'));
	}
	#end

	// ------------------------------------------------------------------ camaras
	/** Camaras propias de la cancion que van justo encima de camGame (Perseverance: personajes y primer plano). */
	function extraGameCameras():Array<FlxCamera>
		return [];

	function createCameras()
	{
		// orden: camGame, [las de la cancion], videoCam (los videos van debajo del HUD), camHUD, overlayCam (camHUD2), camOther
		videoCam = new FlxCamera();
		videoCam.bgColor = FlxColor.TRANSPARENT;
		overlayCam = new FlxCamera();
		overlayCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.remove(camHUD, false);
		FlxG.cameras.remove(camOther, false);
		for (cam in extraGameCameras()) FlxG.cameras.add(cam, false);
		FlxG.cameras.add(videoCam, false);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(overlayCam, false);
		FlxG.cameras.add(camOther, false);
	}

	// ------------------------------------------------------------------ flechas y notas
	function setupNotes()
	{
		for (group in [play.playerStrums, play.opponentStrums])
			for (strum in group.members)
			{
				strum.useRGBShader = false; // las pieles del mod ya traen su color
				if (strum.rgbShader != null) strum.rgbShader.enabled = false;
			}
		var splashSkin:Dynamic = config.skins != null ? config.skins.splash : null;
		for (note in play.unspawnNotes)
		{
			if (note.rgbShader != null) note.rgbShader.enabled = false;
			if (splashSkin == null) note.noteSplashData.disabled = true;
			if (!note.mustPress) continue;
			// las que traen lo suyo (bloques, flechas negras) lo conservan, con lo que hace ui_ratings.hx
			note.hitHealth = modFeel() && note.hitHealth == 0.02 ? HEAL : note.hitHealth * 0.75;
			note.missHealth = modFeel() && note.missHealth == 0.1 && note.noteType != Note.BLACK_NOTE ? HURT : note.missHealth * 2;
		}
	}

	#if debug
	/**
	 * Pruebas: `-dustinstep` apunta en dustin_paso.txt si el paso fijo esta puesto al entrar en cada pantalla. Con `-dustinchain` (sin -test),
	 * ademas, muere, reintenta, reinicia desde la pausa, sale a Freeplay, va al menu y entra en una cancion de otro mod (`stepChain`).
	 */
	static var stepStates:Int = 0;
	static var chainAt:Int = 0;
	static var chainClock:Float = 0;

	static function noteStep(what:String)
	{
		var file:sys.io.FileOutput = sys.io.File.append('dustin_paso.txt', false);
		file.writeString('$what: paso fijo ${FlxG.fixedTimestep}, elapsed ${Math.round(FlxG.elapsed * 10000) / 10} ms\n');
		file.close();
	}

	function watchSteps()
	{
		if (!Sys.args().contains('-dustinstep')) return;
		if (stepStates++ > 0) return;
		FlxG.signals.postStateSwitch.add(function()
		{
			chainClock = 0;
			noteStep(Type.getClassName(Type.getClass(FlxG.state)));
		});
		if (Sys.args().contains('-dustinchain')) FlxG.signals.postUpdate.add(stepChain);
	}

	static function stepChain()
	{
		chainClock += FlxG.elapsed;
		if (chainClock < (chainAt == 0 ? 8 : 5)) return;
		var over:GameOverSubstate = GameOverSubstate.instance;
		var next:Void->Void = switch (chainAt)
		{
			case 0 if (Std.isOfType(FlxG.state, PlayState)): function() PlayState.instance.health = 0;
			case 1 if (over != null && (GameOverSubstate.custom == null || GameOverSubstate.custom.canConfirm())): function() @:privateAccess over.endBullshit();
			case 2 if (stepStates == 2): function() substates.PauseSubState.restartSong();
			case 3 if (stepStates == 3): function() MusicBeatState.switchState(new states.FreeplayState());
			case 4 if (Std.isOfType(FlxG.state, states.FreeplayState)): function() MusicBeatState.switchState(new states.MainMenuState());
			case 5 if (Std.isOfType(FlxG.state, states.MainMenuState)): function() MusicBeatState.switchState(new states.QuickSongState('bad-day'));
			case 6 if (Std.isOfType(FlxG.state, PlayState)): function() {};
			default: null;
		}
		if (next == null) return;
		noteStep(['jugando', 'en el game over', 'jugando tras reintentar', 'jugando tras reiniciar', 'en Freeplay', 'en el menu', 'jugando Bad Day (otro mod)'][chainAt]);
		chainAt++;
		chainClock = 0;
		next();
	}
	#end

	/** Si se juega como en el mod. Tequilla es de otro; y `-dustinold`, como antes, para comparar. */
	function modFeel():Bool
		return !oldTilt;

	/**
	 * Flixel pinta los destellos y fundidos de una camara con la mezcla de lo ultimo que ha dibujado. En Avulsion lo ultimo va en
	 * MULTIPLY (drakOVER): sus siete fogonazos (seis rojos) tenian la escena en vez de taparla (28/12/2026). Mientras hay uno, lo ultimo
	 * es un punto con mezcla normal.
	 */
	function watchFlash()
	{
		if (!modFeel()) return;
		var on:Bool = camGame._fxFlashAlpha > 0 || camGame._fxFadeAlpha > 0;
		if (on && (flashBase == null || !flashBase.visible))
		{
			if (flashBase == null)
			{
				flashBase = solid();
				flashBase.setPosition(FlxG.width / 2, FlxG.height / 2);
				flashBase.alpha = 0.004;
				flashBase.cameras = [camGame];
			}
			else play.remove(flashBase, true);
			play.add(flashBase);
		}
		if (flashBase != null) flashBase.visible = on;
	}

	/** Ventanas, notas largas y reloj de la cancion como en el motor del mod. Solo en estas canciones. */
	function setupFeel()
	{
		// FunkinGame.switchState de Codename: lo que ha tardado en cargar no cuenta como un salto en el primer fotograma
		@:privateAccess FlxG.game._total = FlxG.game.getTicks();
		play.guitarHeroSustains = false;
		play.looseHolds = true;
		play.musicClock = true;
		var dial:Float = backend.Items.hitWindow();
		for (rating in play.ratingsData)
		{
			var mine:Array<Float> = RATINGS.get(rating.name);
			if (mine == null) continue;
			rating.hitWindow = HIT_WINDOW * mine[0] * dial;
			rating.ratingMod = mine[1];
		}
		for (note in play.unspawnNotes)
		{
			if (!note.mustPress || note.isSustainNote) continue;
			note.earlyHitMult *= 0.5; // earlyPressWindow
			var share:Float = pieceShare(note);
			for (part in note.tail)
			{
				if (part.hitHealth == HEAL) part.hitHealth *= share;
				if (part.missHealth == HURT) part.missHealth *= share;
			}
		}
		keepWindow();
	}

	/**
	 * En cuantos trozos parte Codename una nota larga (StrumLine.generate): con el BPM del principio aunque luego cambie, y ninguno si dura menos de
	 * tres cuartos de paso. En Broken Reality (de 120 a 180) son un tercio menos que aqui.
	 */
	static function modPieces(length:Float):Int
	{
		var step:Float = 15000 / PlayState.SONG.bpm;
		return length > step * 0.75 ? Math.ceil((length - 10) / step) : 0;
	}

	/** Cuanto vale cada trozo nuestro de esa larga en trozos del mod: lo que da, quita o drena cada uno se multiplica por esto. */
	static function pieceShare(head:Note):Float
		return head.tail.length > 0 ? modPieces(head.sustainLength) / head.tail.length : 0;

	/** PlayState los vuelve a calcular al cambiar la velocidad de la cancion o la de las notas. */
	function keepWindow()
		Conductor.safeZoneOffset = play.noteKillOffset = HIT_WINDOW * play.playbackRate;

	/**
	 * Flechas de cada strumline donde las pone el chart de Codename (strumLinePos, "strumRatios" de dustin.json) y a
	 * 0.65 (Codename las centra en su hueco de 112 px). Con middlescroll se respeta lo de Psych (solo se escalan).
	 * Las notas de tipo con textura propia (NOTE_*) se quedan a 0.7, como en el mod.
	 */
	function setupStrums()
	{
		var ratios:Dynamic = config.strumRatios;
		var playerRatio:Float = ratios != null ? CodenameStage.num(Reflect.field(ratios, Std.string(playerLine)), 0.75) : 0.75;
		var opponentRatio:Float = ratios != null ? CodenameStage.num(Reflect.field(ratios, Std.string(opponentLine)), 0.25) : 0.25;
		if (ClientPrefs.data.middleScroll)
		{
			scaleStrumsInPlace(play.playerStrums, true);
			scaleStrumsInPlace(play.opponentStrums, false);
		}
		else
		{
			layoutStrums(play.playerStrums, true, playerRatio, strumScale, playerSpacing / strumScale, 50);
			layoutStrums(play.opponentStrums, false, opponentRatio, strumScale, 1 / strumScale, 50);
		}
		for (note in play.unspawnNotes) applyNoteType(note);
	}

	function scaleStrumsInPlace(strums:FlxTypedGroup<StrumNote>, mustPress:Bool)
	{
		for (strum in strums.members)
		{
			var cx:Float = strum.x + strum.width / 2;
			var cy:Float = strum.y + strum.height / 2;
			strum.scale.set(strum.scale.x * strumScale, strum.scale.y * strumScale);
			strum.updateHitbox();
			strum.setPosition(cx - strum.width / 2, cy - strum.height / 2);
		}
		for (note in play.unspawnNotes)
		{
			if (note.mustPress != mustPress) continue;
			note.scale.x *= strumScale;
			if (!note.isSustainNote) note.scale.y *= strumScale;
			note.updateHitbox();
			if (note.isSustainNote) note.offsetX *= strumScale;
		}
	}

	/** onNoteCreation de stage_noteskins.hx: tipos con textura en images/dustin/notes/types/ (y su destello). */
	function applyNoteType(note:Note)
	{
		var type:String = note.noteType;
		if (type == null || type.indexOf('NOTE') == -1) return;
		var key:String = 'dustin/notes/types/' + type;
		if (!Paths.fileExists('images/$key.png', IMAGE)) return;
		note.texture = key; // a 0.7, sin tinte
		if (note.rgbShader != null) note.rgbShader.enabled = false;
		if (!note.mustPress || typeConfirms.exists(type)) return;
		var confirms:Array<FlxSprite> = [];
		for (i in 0...4)
		{
			var spr:FlxSprite = new FlxSprite();
			spr.frames = Paths.getSparrowAtlas(key);
			spr.animation.addByPrefix('confirm', DIRS[i] + ' confirm', 24, false);
			spr.animation.play('confirm', true);
			spr.setGraphicSize(Std.int(spr.width * NOTES_SCALE));
			spr.updateHitbox();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.cameras = [camHUD];
			spr.visible = spr.active = false;
			play.add(spr);
			confirms.push(spr);
		}
		typeConfirms.set(type, confirms);
	}

	/** El destello de un tipo de nota sustituye a la flecha mientras esta pulsada (postUpdate de stage_noteskins). */
	function updateTypeConfirms()
	{
		for (confirms in typeConfirms)
			for (i => spr in confirms)
			{
				if (!spr.visible) continue;
				var strum:StrumNote = play.playerStrums.members[i];
				if (strum == null) continue;
				spr.setPosition(strum.x + strum.width / 2 - spr.width / 2, strum.y + strum.height / 2 - spr.height / 2);
				spr.alpha = strum.alpha;
				if (strum.animation.curAnim != null && strum.animation.curAnim.name == 'static')
				{
					spr.visible = spr.active = false;
					strum.visible = true;
				}
			}
	}

	// ------------------------------------------------------------------ shaders y efectos de pantalla
	/** Shaders del escenario en camGame / camHUD (van antes que los de los eventos). Las subclases los rellenan aqui. */
	function buildStageShaders() {}

	function hasEvent(name:String):Bool
	{
		var events:Array<Dynamic> = config.events;
		return events != null && events.contains(name);
	}

	function setupShaders()
	{
		buildStageShaders();
		// los scripts de evento solo se cargaban si la cancion usaba el evento
		if (hasEvent('Bloom Effect'))
		{
			bloom = makeShader('dustin-bloom', ['size' => 0.0, 'brightness' => 1.0, 'directions' => 8.0]);
			if (bloom != null) bloom.setInt('quality', 4);
		}
		if (hasEvent('Contrast Effect')) contrast = makeShader('dustin-saturation', ['sat' => 1.0, 'contrast' => 1.0]);
		if (hasEvent('Saturation Effect')) saturation = makeShader('dustin-saturation', ['sat' => 1.0, 'contrast' => 1.0]);
		if (hasEvent('Screen Vignette'))
		{
			vignette = makeShader('dustin-coloredVignette', ['strength' => 0.1, 'amount' => 0.1]);
			if (vignette != null)
			{
				vignette.setBool('transperency', false);
				vignette.setFloatArray('color', [0, 0, 0]);
			}
		}
		refreshFilters();
	}

	/** Filtros de las camaras: los del escenario, los de los eventos y los que la cancion anade despues. */
	function refreshFilters()
	{
		gameCandidates = stageGameShaders.concat([bloom, contrast, saturation, vignette]).concat(lateGameShaders);
		hudCandidates = stageHudShaders.concat([bloom, contrast, saturation]);
		applyActiveFilters();
	}

	var gameCandidates:Array<ErrorHandledRuntimeShader>;
	var hudCandidates:Array<ErrorHandledRuntimeShader>;

	/**
	 * Cada fotograma: de los filtros de refreshFilters, solo los que ahora cambian algo (rendimiento, 16/12/2026). Un
	 * Bloom a 1, una saturacion o un contraste a 1, una vineta a 0 o una distorsion a 0 dejan la imagen igual, pero cada
	 * filtro es una pasada mas por toda la pantalla. Perseverance y Broken Reality hacen lo mismo con su applyFilters.
	 */
	function applyActiveFilters()
	{
		if (gameCandidates == null) return;
		setFiltersIfChanged(camGame, [for (s in gameCandidates) if (s != null && (oldTilt || shaderActive(s))) s]);
		setFiltersIfChanged(camHUD, [for (s in hudCandidates) if (s != null && (oldTilt || shaderActive(s))) s]);
	}

	/** Si ese shader cambia la imagen con sus valores de ahora (los del escenario: stageShaderActive). */
	function shaderActive(s:ErrorHandledRuntimeShader):Bool
	{
		if (s == bloom) return fxValues.get('bloom') > 1.0005;
		if (s == saturation) return Math.abs(fxValues.get('saturation') - 1) > 0.0005;
		if (s == contrast) return Math.abs(fxValues.get('contrast') - 1) > 0.0005;
		// sin transparencia y en negro: con amount 0 la vineta deja cada pixel como estaba
		if (s == vignette) return fxValues.get('vigAmount') > 0.0005;
		return stageShaderActive(s);
	}

	function stageShaderActive(s:ErrorHandledRuntimeShader):Bool
		return true;

	inline function val(key:String):Float
	{
		var v:Null<Float> = vals.get(key);
		return v == null ? 0 : v;
	}

	function setVal(key:String, value:Float)
	{
		var running:FlxTween = valTweens.get(key);
		if (running != null) running.cancel();
		valTweens.remove(key);
		vals.set(key, value);
	}

	/**
	 * FlxTween.num de los scripts del mod sobre un valor de `vals`, en pasos (o en segundos con `seconds`). Cancela el
	 * anterior del mismo valor (en el mod se pisaban y el ultimo creado mandaba).
	 */
	function tweenVal(key:String, from:Float, to:Float, steps:Float, ?ease:Float->Float, ?onComplete:Void->Void, ?seconds:Float)
	{
		var running:FlxTween = valTweens.get(key);
		if (running != null) running.cancel();
		vals.set(key, from);
		var time:Float = seconds != null ? seconds : stepTime(steps);
		valTweens.set(key, FlxTween.num(from, to, Math.max(0.001, time), {ease: ease, onComplete: function(_)
		{
			valTweens.remove(key);
			if (onComplete != null) onComplete();
		}}, function(v:Float) vals.set(key, v)));
	}

	/**
	 * Pone esos shaders (sin los null) como filtros de la camara solo si cambian respecto a la ultima vez: para las
	 * canciones que deciden en cada fotograma que shaders hacen algo (Perseverance, Broken Reality).
	 */
	function setFiltersIfChanged(cam:FlxCamera, list:Array<ErrorHandledRuntimeShader>)
	{
		if (cam == null) return;
		var clean:Array<ErrorHandledRuntimeShader> = [for (s in list) if (s != null) s];
		var prev:Array<ErrorHandledRuntimeShader> = appliedFilters.get(cam);
		if (prev != null && prev.length == clean.length)
		{
			var same:Bool = true;
			for (i in 0...clean.length)
				if (prev[i] != clean[i])
				{
					same = false;
					break;
				}
			if (same) return;
		}
		appliedFilters.set(cam, clean);
		setCameraShaders(cam, clean);
	}

	function setBloom(value:Float)
	{
		fxValues.set('bloom', value);
		if (bloom == null) return;
		bloom.setFloat('size', Math.max(value - 1, 0) * 4.5);
		bloom.setFloat('brightness', Math.max(value, 1));
	}

	function setFx(key:String, value:Float)
	{
		fxValues.set(key, value);
		switch (key)
		{
			case 'bloom': setBloom(value);
			case 'contrast': if (contrast != null) contrast.setFloat('contrast', value);
			case 'saturation': if (saturation != null) saturation.setFloat('sat', value);
			case 'vigAmount': if (vignette != null) vignette.setFloat('amount', value);
			case 'vigStrength': if (vignette != null) vignette.setFloat('strength', value);
		}
	}

	/**
	 * Valor fijo o tween en N pasos desde el actual (Bloom/Contrast/Saturation Effect, Screen Vignette). Como en el mod,
	 * fijar un valor NO para el tween que va (en el fotograma siguiente el tween vuelve a mandar): solo otro tween lo para.
	 */
	function fxEvent(key:String, tween:Bool, value:Float, steps:Dynamic, ease:Dynamic, type:Dynamic, strumTime:Float)
	{
		var at:Float = eventTime(strumTime);
		if (!tween)
		{
			endLateFade(key, at, fxTweens.get(key));
			setFx(key, value);
			return;
		}
		if (endLateFade(key, at, fxTweens.get(key))) setFx(key, fadeTargets.get(key));
		var running:FlxTween = fxTweens.get(key);
		if (running != null) running.cancel();
		startFade(key, at, steps, value);
		fxTweens.set(key,FlxTween.num(fxValues.get(key), value, stepTime(steps), {ease: CodenameStage.easeOf(ease, type)}, function(v:Float) setFx(key, v)));
	}

	/** La hora de un suceso; los que lanza un escenario por su cuenta llegan con 0 y valen los de ahora. */
	function eventTime(strumTime:Null<Float>):Float
		return modFeel() && strumTime != null && strumTime > 0 ? strumTime : Conductor.songPosition;

	/** Milisegundo de la cancion en el que tiene que acabar cada fundido de los sucesos, y en que valor. */
	var fadeEnds:Map<String, Float>;
	var fadeTargets:Map<String, Float>;

	function startFade(key:String, at:Float, steps:Dynamic, target:Float)
	{
		fadeEnds.set(key, at + Conductor.stepCrochet * CodenameStage.num(steps, 4)); // en tiempo de la cancion, vaya a la velocidad que vaya
		fadeTargets.set(key, target);
	}

	/**
	 * Para el fundido que ya tenia que haber acabado a la hora de este suceso, y dice si iba con retraso. Con el paso fijo de flixel (o tras un
	 * tiron) los fundidos van por detras de la cancion: si uno termina despues del valor que lo sigue, lo pisa, y la pantalla se quedaba asi hasta
	 * el siguiente (Avulsion del 18,9 al 58 s con el contraste a 2, todo en siluetas, por debajo de 108 FPS). En el mod no pasa: usa el tiempo real.
	 */
	function endLateFade(key:String, at:Float, running:FlxTween):Bool
	{
		if (!modFeel() || running == null || !running.active || !fadeEnds.exists(key) || at < fadeEnds.get(key) - 1) return false;
		running.cancel();
		return true;
	}

	/**
	 * Coloca un sprite para que cubra un rectangulo de PANTALLA en esa camara aunque tenga zoom (zoomFactor = 0 de
	 * Codename): Screen Coverer, Cinematic Bars y la nieve de Cornered.
	 */
	public static function coverScreenRect(spr:FlxSprite, cam:FlxCamera, x:Float, y:Float, w:Float, h:Float)
	{
		var z:Float = cam.zoom == 0 ? 1 : cam.zoom;
		var cx:Float = cam.width / 2;
		var cy:Float = cam.height / 2;
		spr.scale.set(Math.max(0.0001, w / spr.frameWidth / z), Math.max(0.0001, h / spr.frameHeight / z));
		spr.updateHitbox();
		spr.setPosition(cx + (x - cx) / z, cy + (y - cy) / z);
	}

	/**
	 * makeSolid con zoomFactor 0 de los scripts del mod: un velo de un color que tapa la pantalla entera con cualquier zoom de
	 * su camara (un pixel escalado: sin textura de pantalla).
	 */
	function screenVeil(color:FlxColor, cam:FlxCamera):FlxSprite
	{
		var spr:DustinZoomSprite = new DustinZoomSprite();
		spr.zoomFactor = 0;
		spr.makeGraphic(1, 1, color);
		spr.scale.set(FlxG.width, FlxG.height);
		spr.updateHitbox();
		spr.scrollFactor.set();
		spr.cameras = [cam];
		return spr;
	}

	function solid():FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		spr.scrollFactor.set();
		return spr;
	}

	/**
	 * Screen Coverer: [tween?, color, alpha, pasos, ease, tipo, camara, 'front'|'back', seguro para epilepsia]. Como en
	 * el mod es UN solo sprite que se cambia de camara (antes habia uno por camara y el negro de camGame se quedaba
	 * puesto: Perseverance se quedaba sin fondo desde la fase pixel). Fijar no para el tween que va, y el tween toma el
	 * valor de partida en su primer fotograma (FlxTween.tween).
	 */
	function screenCoverer(p:Array<Dynamic>, ?strumTime:Float)
	{
		// la hora del suceso y no la del fotograma: con un tiron de 75 ms el fundido de antes parecia sin acabar
		var at:Float = eventTime(strumTime);
		var camName:String = p[6] == 'camGame' ? 'camGame' : 'camHUD';
		var spr:FlxSprite = coverers.get('coverer');
		if (spr == null)
		{
			spr = solid();
			spr.alpha = 0;
			coverers.set('coverer', spr);
		}
		else play.remove(spr, true);
		covererCam = camName;
		spr.cameras = [camName == 'camGame' ? camGame : camHUD];
		if (p[7] == 'front') play.add(spr);
		else play.insert(0, spr);
		var c:FlxColor = parseColor(p[1], FlxColor.BLACK);
		// sin destellos: un color claro se queda a la mitad
		if (!ClientPrefs.data.flashing && p[8] == true) c = FlxColor.fromRGBFloat(c.redFloat * 0.5, c.greenFloat * 0.5, c.blueFloat * 0.5);
		spr.color = c;
		var target:Float = CodenameStage.num(p[2], 1);
		var running:FlxTween = covererTweens.get('coverer');
		if (p[0] == false)
		{
			// el tween que ya tenia que haber acabado se para: va unos milisegundos por detras de la cancion y, si termina
			// despues de este valor, lo pisa (Perseverance se quedaba en negro 18 s, con el Blaster y su cartel de ESPACIO)
			if (running != null && at >= covererEnd - 1) running.cancel();
			spr.alpha = target;
		}
		else
		{
			covererEnd = at + Conductor.stepCrochet * CodenameStage.num(p[3], 4);
			if (running != null) running.cancel();
			covererTweens.set('coverer', FlxTween.tween(spr, {alpha: target}, stepTime(p[3]), {ease: CodenameStage.easeOf(p[4], p[5])}));
		}
		onCoverer(camName, target);
	}

	/** Camara en la que esta ahora el Screen Coverer ('camGame' o 'camHUD'). */
	var covererCam:String = 'camHUD';

	/** Milisegundo de la cancion en el que tiene que acabar el tween del Screen Coverer. */
	var covererEnd:Float = 0;

	/** Aviso a la cancion de un Screen Coverer (Cornered quita la nieve mientras tapa camGame). */
	function onCoverer(camName:String, alpha:Float) {}

	/** Cinematic Bars: [tween?, tamano (0-1), pasos, ease, tipo, camara]. */
	function cinematicBars(p:Array<Dynamic>)
	{
		if (bars == null)
		{
			bars = [solid(), solid()];
			for (bar in bars) bar.color = FlxColor.BLACK;
		}
		var game:Bool = p[5] == 'camGame';
		barsCam = game ? camGame : camHUD;
		for (bar in bars)
		{
			play.remove(bar, true);
			bar.cameras = [barsCam];
			if (game) play.add(bar); // delante del juego
			else play.insert(0, bar); // detras del HUD
		}
		if (barsTween != null) barsTween.cancel();
		barsTween = null;
		var size:Float = CodenameStage.num(p[1], 0.2);
		if (p[0] == false) barsSize = (FlxG.height / 2) * size + 0.1;
		else barsTween = FlxTween.num(barsSize, ((FlxG.height + 20) / 2) * size, stepTime(p[2]), {ease: CodenameStage.easeOf(p[3], p[4])},
			function(v:Float) barsSize = v);
	}

	/** Carta o bloque verde: las canciones que lo digan no enseñan las barras negras que tapan la pantalla (Bonetravaganza, Kinemorto). */
	function barsHidden():Bool
		return false;

	function updateScreenFx()
	{
		for (spr in coverers)
		{
			var cam:FlxCamera = covererCam == 'camGame' ? camGame : camHUD;
			// algo mas grande que la pantalla: la camara se inclina
			coverScreenRect(spr, cam, -FlxG.width * 0.1, -FlxG.height * 0.1, FlxG.width * 1.2, FlxG.height * 1.2);
			spr.visible = spr.alpha > 0;
		}
		if (bars != null && barsCam != null)
		{
			var h:Float = Math.max(0, barsSize);
			coverScreenRect(bars[0], barsCam, -150, -10, FlxG.width + 300, h);
			coverScreenRect(bars[1], barsCam, -150, FlxG.height - h + 10, FlxG.width + 300, h);
			for (bar in bars) bar.visible = h > 0.2 && !barsHidden();
		}
	}

	// ------------------------------------------------------------------ HUD
	/** Lo que mueven "Change HUD Alpha" y "New Change HUD Alpha": el HUD del mod y las flechas. */
	function hudAlphaElements():Array<FlxSprite>
	{
		var out:Array<FlxSprite> = hud != null ? hud.hudElements() : [];
		for (strum in play.playerStrums.members) out.push(strum);
		for (strum in play.opponentStrums.members) out.push(strum);
		return out;
	}

	function hudAlpha(p:Array<Dynamic>, perElement:Bool)
	{
		var target:Float = CodenameStage.num(p[1], 1);
		var elements:Array<FlxSprite> = hudAlphaElements();
		if (hudAlphaTween != null) hudAlphaTween.cancel();
		hudAlphaTween = null;
		if (p[0] == false)
		{
			for (e in elements)
			{
				FlxTween.cancelTweensOf(e);
				e.alpha = target;
			}
			return;
		}
		var time:Float = stepTime(p[2]);
		var ease = CodenameStage.easeOf(p[3], p[4]);
		if (perElement)
		{
			for (e in elements) FlxTween.tween(e, {alpha: target}, time, {ease: ease});
			return;
		}
		var starts:Array<Float> = [for (e in elements) e.alpha];
		hudAlphaTween = FlxTween.num(0, 1, time, {ease: ease}, function(v:Float)
		{
			for (i => e in elements)
			{
				FlxTween.cancelTweensOf(e);
				e.alpha = FlxMath.lerp(starts[i], target, v);
			}
		});
	}

	// ------------------------------------------------------------------ strumlines ocultas
	/**
	 * Strumlines de Codename que no son ni jugador ni rival y cantan solas ("extraLines" de dustin.json y
	 * data/<cancion>/extra-singers.json): la GF de Psych ({"gf": true}) o personajes propios en un hueco del
	 * escenario, precargados para sus "Change Character" ({"slot", "player", "characters": [primero, ...]}).
	 */
	function setupExtraLines()
	{
		singers = new ExtraSingers();
		if (modFeel()) singers.repeats = function(char:Character) return true; // cada trozo de una larga vuelve a empezar su pose, como BF y el rival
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
				singers.add(gf, list, '', false); // ya la mueve characterBopper
				continue;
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
			singers.add(first, list, '', true);
		}
	}

	function singerOf(char:Character):ExtraSinger
	{
		if (singers == null) return null;
		for (s in singers.singers) if (s.char == char) return s;
		return null;
	}

	/** "Change Character" de una strumline oculta ([indice, personaje]): el nuevo, visible y opaco, donde el viejo. */
	function swapLineCharacter(line:Int, name:String)
	{
		var pool:Map<String, Character> = linePool.get(line);
		var old:Character = lineChars.get(line);
		if (pool == null || old == null) return;
		var next:Character = pool.get(name);
		if (next == null || next == old) return;
		var baseX:Float = old.x - old.positionArray[0];
		var baseY:Float = old.y - old.positionArray[1];
		next.setPosition(baseX + next.positionArray[0], baseY + next.positionArray[1]);
		next.visible = next.active = true;
		next.alpha = 1;
		var anim:String = old.getAnimationName();
		if (anim != null && next.hasAnimation(anim)) next.playAnim(anim, true);
		else next.dance();
		old.visible = old.active = false;
		lineChars.set(line, next);
		var singer:ExtraSinger = singerOf(old);
		if (singer != null) singer.char = next;
		lockedChars.remove(old);
	}

	function charOf(key:String):Character
		return switch (key)
		{
			case 'bf': boyfriend;
			case 'dad': dad;
			default: gf;
		}

	/** Tras el "Change Character" de Psych: icono, color, animacion que seguia y cantante extra. */
	function afterCharacterChange(value1:String)
	{
		var key:String = switch (value1.toLowerCase().trim())
		{
			case 'gf' | 'girlfriend' | '2': 'gf';
			case 'dad' | 'opponent' | '1': 'dad';
			default: 'bf';
		}
		var old:Character = prevChars.get(key);
		var now:Character = charOf(key);
		if (now == null || old == now) return;
		var anim:String = old != null ? old.getAnimationName() : null;
		if (anim != null && now.hasAnimation(anim)) now.playAnim(anim, true);
		switch (key)
		{
			case 'bf':
				hud.refreshCharacter(true);
				GameOverSubstate.characterName = boyfriend.curCharacter;
			case 'dad':
				hud.refreshCharacter(false);
			default:
				var singer:ExtraSinger = singerOf(old);
				if (singer != null) singer.char = now;
				for (line => c in lineChars) if (c == old) lineChars.set(line, now);
		}
		prevChars.set(key, now);
	}

	// ------------------------------------------------------------------ camara
	/** Punto al que mira la camara para una strumline: su personaje (con camShifts) o un punto fijo. */
	function targetPoint(line:Int):FlxPoint
	{
		var char:Character = charOfLine(line);
		if (char == null)
		{
			var p:FlxPoint = linePoints.get(line);
			return p == null ? null : FlxPoint.get(p.x, p.y);
		}
		var pos:FlxPoint = codenameCamPos(char);
		var shift:FlxPoint = camShifts.get(char);
		if (shift != null) pos.add(shift.x, shift.y);
		return pos;
	}

	/** Lo que hacen los scripts con `char.cameraOffset.set(x, y)`: sustituye el camx/camy del personaje. */
	function setCameraOffset(char:Character, x:Float, y:Float)
	{
		if (char == null) return;
		var base:Array<Float> = camOffsets.get(char.curCharacter);
		if (base == null) base = [0, 0];
		var shift:FlxPoint = camShifts.get(char);
		if (shift == null) camShifts.set(char, shift = FlxPoint.get());
		shift.set(x - base[0], y - base[1]);
	}

	/** Change Character Offset: [tween?, strumline, x, y, pasos, ease, tipo] (suma al cameraOffset del personaje). */
	function characterOffset(p:Array<Dynamic>)
	{
		var line:Int = Std.int(CodenameStage.num(p[1]));
		var char:Character = charOfLine(line);
		if (char == null) return;
		var shift:FlxPoint = camShifts.get(char);
		if (shift == null) camShifts.set(char, shift = FlxPoint.get());
		var dx:Float = CodenameStage.num(p[2]);
		var dy:Float = CodenameStage.num(p[3]);
		if (p[0] != true)
		{
			shift.add(dx, dy); // como en el mod, no para el tween que va
			return;
		}
		var running:Array<FlxTween> = camShiftTweens.get(line);
		if (running != null) for (t in running) t.cancel();
		var time:Float = stepTime(p[4]);
		var ease = CodenameStage.easeOf(p[5], p[6]);
		camShiftTweens.set(line, [
			FlxTween.num(shift.x, shift.x + dx, time, {ease: ease}, function(v:Float) shift.x = v),
			FlxTween.num(shift.y, shift.y + dy, time, {ease: ease}, function(v:Float) shift.y = v)
		]);
	}

	/** onCameraMove de stage_cammovement.hx (+ Idle Cam Movement): sigue, se asoma y decide la inclinacion. */
	override function updateCamera()
	{
		if (cameraFrozen || cameraTarget < 0) return;
		var pos:FlxPoint = targetPoint(cameraTarget);
		if (pos == null) return;
		var x:Float = pos.x + focusOffset.x;
		var y:Float = pos.y + focusOffset.y;
		pos.put();
		var char:Character = charOfLine(cameraTarget);
		if (char != null)
		{
			var anim:String = char.getAnimationName();
			if (anim == null) anim = '';
			if (camFollowChars)
			{
				var suffix:String = lineSuffix.exists(cameraTarget) ? lineSuffix.get(cameraTarget) : (altAnims.get(cameraTarget) == true ? '-alt' : '');
				if (anim == 'singLEFT' + suffix)
				{
					x -= camMoveOffset;
					tilt = -camAngleOffset;
				}
				else if (anim == 'singDOWN' + suffix) y += camMoveOffset;
				else if (anim == 'singUP' + suffix) y -= camMoveOffset;
				else if (anim == 'singRIGHT' + suffix)
				{
					x += camMoveOffset;
					tilt = camAngleOffset;
				}
				else tilt = 0;
			}
			if (anim.indexOf('sing') == -1 && idleMulti > 0)
			{
				x += Math.sin(idleTime * (30 / idleMulti)) * idleMulti;
				y += (Math.sin((idleTime * (30 / idleMulti)) * 2) / 2) * (idleMulti * 0.6);
			}
		}
		camFollow.setPosition(x, y);
	}

	/** shake() de stage_cammovement.hx: temblor con ruido que se apaga a `speed` por segundo. */
	public function shake(amount:Float = 0.3, speed:Float = 0.02)
	{
		trauma = amount;
		traumaSpeed = speed;
		traumaOffsets = [FlxG.random.float(-100, 100), FlxG.random.float(-100, 100), FlxG.random.float(-100, 100)];
	}

	function updateCameraFx(elapsed:Float)
	{
		idleTime += elapsed * idleSpeed;
		if (camAngleChars && !cameraFrozen)
		{
			var target:Float = tilt;
			if (idleAngleMulti > 0) target += (-Math.sin(idleTime) * 0.5) * idleAngleMulti;
			camGame.angle = FlxMath.lerp(camGame.angle - lastBaseAngle, target, fpsRatio(1 / 10, elapsed)) + baseAngle;
			lastBaseAngle = baseAngle;
		}
		if (trauma > 0)
		{
			trauma = FlxMath.bound(trauma - traumaSpeed * elapsed, 0, 1);
			var t2:Float = trauma * trauma;
			camGame.angle += 1.5 * t2 * FlxSimplex.simplex(trauma * 25.5, trauma * 25.5 + traumaOffsets[2]);
			camGame.scroll.x += 50 * t2 * FlxSimplex.simplex(trauma * 100 + traumaOffsets[0], 10);
			camGame.scroll.y += 50 * t2 * FlxSimplex.simplex(10, trauma * 100 + traumaOffsets[1]);
		}
	}

	/** CoolUtil.fpsLerp de Codename: la fraccion por fotograma a 60 FPS. */
	static inline function fpsRatio(ratio:Float, elapsed:Float):Float
		return Math.min(1, ratio * 60 * elapsed);

	/** Zoom de la strumline enfocada (-1 = el de por defecto). */
	function targetZoom():Float
	{
		var z:Null<Float> = lineZooms.get(cameraTarget);
		return (z == null || z == -1) ? play.defaultCamZoom : z;
	}

	function updateZoom(elapsed:Float)
	{
		play.camZooming = false; // ni el zoom de Psych ni sus "bops" (los de Codename tampoco)
		if (!lerpCamZoom || tweenZoom) return;
		camGame.zoom = FlxMath.lerp(camGame.zoom, targetZoom(), fpsRatio(0.05 * zoomLerpMult, elapsed));
		camHUD.zoom = FlxMath.lerp(camHUD.zoom, hudZoomMult, fpsRatio(0.05, elapsed));
	}

	/**
	 * Change Stage Zoom: [defecto?, bf?, dad?, gf?, tween?, zoom, pasos, ease, tipo]. Como en el mod, fijar un zoom no para el tween que va
	 * (Kinemorto a los 107,1 s, Heatwave a los 139,4: el fundido sigue hasta su valor).
	 */
	function stageZoomEvent(p:Array<Dynamic>, strumTime:Float)
	{
		var at:Float = eventTime(strumTime);
		var zoom:Float = CodenameStage.num(p[5], 1);
		var keys:Array<String> = [];
		if (p[0] == true) keys.push('default');
		if (p[1] == true) keys.push('1');
		if (p[2] == true) keys.push('0');
		if (p[3] == true) keys.push('2');
		for (key in keys)
		{
			var running:FlxTween = zoomTweens.get(key);
			var fade:String = 'zoom ' + key;
			var late:Bool = endLateFade(fade, at, running);
			if (running != null && !modFeel()) running.cancel();
			var line:Null<Int> = key == 'default' ? null : Std.parseInt(key);
			var setter:Float->Void = function(v:Float)
			{
				if (line == null) play.defaultCamZoom = v;
				else lineZooms.set(line, v);
			};
			if (p[4] != true) setter(zoom);
			else
			{
				if (late) setter(fadeTargets.get(fade));
				else if (running != null) running.cancel();
				startFade(fade, at, p[6], zoom);
				var from:Float = line == null ? play.defaultCamZoom : (lineZooms.exists(line) ? lineZooms.get(line) : -1);
				if (from == -1) from = play.defaultCamZoom;
				zoomTweens.set(key, FlxTween.num(from, zoom, stepTime(p[6]), {ease: CodenameStage.easeOf(p[7], p[8])}, setter));
			}
		}
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (modFeel())
		{
			keepWindow();
			// tryDance de Codename 1.0.1: MISS espera el mismo holdTime que SING. Lo demas del reposo es como en Psych: en cuanto pasa ese tiempo, sin
			// esperar al pulso (eso era del 0.1.0, el de Gorefield), y un baile cada dos pulsos
			for (char in [dad, boyfriend, gf]) if (char != null) char.holdMiss = true;
		}
		updateZoom(elapsed);
		if (singers != null) singers.update();
		skinPendingNotes();
	}

	override function updateBops() {} // los "bops" van en beatHit, como el mod

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed); // camara de Codename (updateCamera) y notas LOCK
		updateCameraFx(elapsed);
		updateScreenFx();
		updateTypeConfirms();
		applyActiveFilters();
		watchZoom();
		watchFlash();
		#if VIDEOS_ALLOWED watchVideo(); #end
		logPerf();
		#if debug logSync(); #end
		if (hud != null) hud.update(elapsed);
		if (hud != null && hud.iconGroup != null)
			hud.iconGroup.focus(cameraTarget, Conductor.stepCrochet * 0.25 / (Math.max(0.001, camGame.followLerp) * 1000) / 1000); // ms del mod
		play.camZooming = false;
	}

	override function updateLockedNotes()
	{
		super.updateLockedNotes();
		if (!lineSuffix.keys().hasNext()) return;
		for (note in play.notes.members)
		{
			if (note == null || !note.alive) continue;
			var line:Int = note.mustPress ? playerLine : opponentLine;
			if (lineSuffix.exists(line)) note.animSuffix = lineSuffix.get(line);
		}
	}

	override function beatHit()
	{
		if (singers != null) singers.beatHit(curBeat);
		// beatHit de stage_camzooming.hx
		var interval:Int = Std.int(bopInterval);
		// maxCamZoom de Codename 1.0.1: con la camara ya mas cerca que el zoom por defecto no hay golpe (casi todo Kinemorto)
		var cap:Float = modFeel() ? play.defaultCamZoom + 0.015 : maxBopZoom;
		if (ClientPrefs.data.camZooms && lerpCamZoom && interval > 0 && camGame.zoom < cap && curBeat % interval == 0)
		{
			camGame.zoom += 0.015 * bopStrength;
			camHUD.zoom += 0.03 * bopStrength;
		}
	}

	override function startSong()
	{
		play.timeBar.visible = play.timeTxt.visible = false;
		if (autoTitleCard && hud != null && !play.startedMid) hud.showTitleCard();
	}

	// ------------------------------------------------------------------ notas
	override function goodNoteHit(note:Note)
	{
		// sin camZooming (Codename lo activaba con cualquier nota; aqui el zoom va siempre)
		if (hud != null) hud.popRating(note, play.playerStrums.members[note.noteData]);
		var confirms:Array<FlxSprite> = typeConfirms.get(note.noteType);
		if (confirms != null && !note.isSustainNote)
		{
			var spr:FlxSprite = confirms[note.noteData % 4];
			var strum:StrumNote = play.playerStrums.members[note.noteData % 4];
			spr.visible = spr.active = true;
			spr.animation.play('confirm', true);
			spr.updateHitbox();
			spr.centerOffsets();
			if (strum != null) strum.visible = false;
		}
	}

	override function opponentNoteHit(note:Note)
	{
		// Strum.hx: la flecha del rival se queda encendida medio pulso (en Psych, un paso y cuarto)
		var strum:StrumNote = play.opponentStrums.members[note.noteData];
		if (modFeel() && strum != null) strum.resetAnim = Conductor.crochet * 0.5 / 1000 / play.playbackRate;
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName == 'Change Character') afterCharacterChange(value1);
	}

	/** La piel nueva de las flechas se lee al cargar la cancion y no al cambiarla, que daba un tiron (You Are, 232 s; 28/12/2026). */
	override function eventPushedUnique(event:EventNote)
	{
		super.eventPushedUnique(event);
		if (event.event != eventPrefix + 'Change Strum Skin') return;
		var p:Array<Dynamic> = CodenameStage.parseParams(event.value1);
		if (p == null || p.length == 0) return;
		var key:String = 'dustin/notes/' + Std.string(p[0]);
		Paths.image(key);
		if (p[1] == true) Paths.image(key + '_ENDs');
	}

	override function codenameEvent(name:String, p:Array<Dynamic>, strumTime:Float)
	{
		switch (name)
		{
			case 'Change HUD Alpha': hudAlpha(p, false);
			case 'New Change HUD Alpha': hudAlpha(p, true);
			case 'Screen Coverer': screenCoverer(p, strumTime);
			case 'Cinematic Bars': cinematicBars(p);
			case 'Bloom Effect':
				var v:Float = CodenameStage.num(p[1], 1);
				if (p[0] == false && !ClientPrefs.data.flashing) v *= 0.25;
				fxEvent('bloom', p[0] != false, v, p[2], p[3], p[4], strumTime);
			case 'Contrast Effect':
				var v:Float = CodenameStage.num(p[1], 1);
				if (p[0] != false && !ClientPrefs.data.flashing && v != 0) v *= 0.5;
				fxEvent('contrast', p[0] != false, v, p[2], p[3], p[4], strumTime);
			case 'Saturation Effect':
				fxEvent('saturation', p[0] != false, CodenameStage.num(p[1], 1), p[2], p[3], p[4], strumTime);
			case 'Screen Vignette':
				fxEvent('vigAmount', p[0] != false, CodenameStage.num(p[1], 1.2), p[3], p[4], p[5], strumTime);
				fxEvent('vigStrength', p[0] != false, CodenameStage.num(p[2], 1.2), p[3], p[4], p[5], strumTime);
			case 'Change Stage Zoom': stageZoomEvent(p, strumTime);
			case 'Change Scroll Speed':
				if (play.songSpeedType == 'constant') return;
				var speed:Float = CodenameStage.num(p[1], 1) * ClientPrefs.getGameplaySetting('scrollspeed');
				// como el mod: fijar no para el tween que va, y el tween toma la velocidad de partida en su primer fotograma
				var at:Float = eventTime(strumTime);
				if (p[0] == false)
				{
					endLateFade('speed', at, speedTween);
					play.songSpeed = speed;
				}
				else
				{
					if (speedTween != null) speedTween.cancel();
					startFade('speed', at, p[2], speed);
					speedTween = FlxTween.tween(play, {songSpeed: speed}, stepTime(p[2]), {ease: CodenameStage.easeOf(p[3], p[4])});
				}
			case 'Camera Speed':
				play.cameraSpeed = CodenameStage.num(p[0], CODENAME_FOLLOW) / CODENAME_FOLLOW;
				// en el mod cambia al instante; PlayState lo pone al empezar el fotograma siguiente y, si en este tambien cambia el foco, la camara saltaba con
				// la velocidad de antes (The Uprising a los 128 s: de 88 a 0,05, se perdia el paneo)
				if (modFeel()) camGame.followLerp = CODENAME_FOLLOW * play.cameraSpeed * play.playbackRate;
			case 'Camera Bump Modulo':
				bopInterval = CodenameStage.num(p[0], 4);
				bopStrength = CodenameStage.num(p[1], 1);
			case 'Camera Bump':
				if (ClientPrefs.data.camZooms) (p[1] == 'camHUD' ? camHUD : camGame).zoom += CodenameStage.num(p[0], 0.05);
			case 'Change Character':
				// strumline oculta: [indice, personaje] (las de bf/dad/gf ya son el "Change Character" de Psych)
				swapLineCharacter(Std.int(CodenameStage.num(p[0])), Std.string(p[1]));
			case 'Change Character Offset': characterOffset(p);
			case 'Change Char Anim Suffix':
				var line:Int = Std.int(CodenameStage.num(p[0]));
				var suffix:String = p[1] == null ? '' : Std.string(p[1]);
				lineSuffix.set(line, suffix);
				var char:Character = charOfLine(line);
				if (char != null)
				{
					char.idleSuffix = suffix;
					char.recalculateDanceIdle();
					char.dance();
					var singer:ExtraSinger = singerOf(char);
					if (singer != null) singer.suffix = suffix;
				}
			case 'Idle Cam Movement':
				idleMulti = CodenameStage.num(p[0]);
				idleAngleMulti = CodenameStage.num(p[1]);
			case 'Character Ecco': characterEcco(p);
			case 'Change Strum Skin': changeStrumSkin(Std.string(p[0]), p[1] == true);
			case 'Change Health Time Bar':
				if (hud == null) return;
				hud.loadHealthSkin(Std.string(p[0]));
				hud.loadTimeSkin(Std.string(p[0]));
			case 'Update Pause Infos':
				pauseInfo.character = Std.string(p[1]);
				pauseInfo.stats = p[2] == null ? '' : Std.string(p[2]).replace('\\n', '\n');
				pauseInfo.color = parseColor(p[0], FlxColor.WHITE);
				pauseInfo.x = CodenameStage.num(p[3]);
				pauseInfo.y = CodenameStage.num(p[4]);
			case 'Lyrics': lyrics.event(p);
			case 'Video Cutscene': playVideo(Std.string(p[0]), Conductor.songPosition - strumTime);
			case 'HScript Call':
				callTime = strumTime;
				scriptCall(Std.string(p[0]), p[1] == null ? '' : Std.string(p[1]));
			default:
				dustinEvent(name, p, strumTime);
		}
	}

	/** Cuando tocaba el "HScript Call" que se esta atendiendo (ms). */
	var callTime:Float;

	/** "HScript Call" del chart: funciones del script de la cancion (las implementa cada escenario). */
	function scriptCall(func:String, args:String) {}

	/** Eventos que no son ni de Codename ni de la base (los propios de una cancion). */
	function dustinEvent(name:String, p:Array<Dynamic>, strumTime:Float) {}

	// ------------------------------------------------------------------ Change Strum Skin
	/**
	 * Change Strum Skin: [piel, pixel]. Cambia la piel de las flechas y de las notas normales (sin tipo) que aun no
	 * han salido. La version pixel (Perseverance) usa la hoja de 17x17 (y `<piel>_ENDs` de 7x6 para las largas) a x6,
	 * como el evento del mod: ver pixelStrum / pixelNote.
	 */
	function changeStrumSkin(skin:String, pixel:Bool)
	{
		var key:String = 'dustin/notes/' + skin;
		for (group in [play.playerStrums, play.opponentStrums])
			for (lane => strum in group.members)
			{
				if (pixel)
				{
					pixelStrum(strum, key, lane % 4);
					continue;
				}
				var cx:Float = strum.x + strum.width / 2;
				var cy:Float = strum.y + strum.height / 2;
				var anim:String = strum.animation.curAnim != null ? strum.animation.curAnim.name : 'static';
				if (strum.texture == key) strum.reloadNote(); // venia de pixel con la misma textura: hay que recargarla
				else strum.texture = key; // vuelve a 0.7
				// El hitbox (y con el la x de las notas: siguen a strum.x) se mide con el fotograma estatico, como al crear las
				// flechas en la cancion. reloadNote deja puesta la animacion de antes: si era "confirm" o "pressed" (mucho mas
				// grandes) el hitbox salia 30-50 px mas ancho, la flecha se descentraba y las notas dejaban de casar con ella
				// (Perseverance despues de la fase pixel, 16/12/2026).
				strum.playAnim('static', true);
				strum.antialiasing = ClientPrefs.data.antialiasing;
				strum.scale.set(strum.scale.x * strumScale, strum.scale.y * strumScale);
				strum.updateHitbox();
				strum.setPosition(cx - strum.width / 2, cy - strum.height / 2);
				strum.playAnim(anim, true);
			}
		// Las notas que ya estan cerca, ahora; las demas, unas pocas en cada fotograma (skinPendingNotes).
		skinKey = key;
		skinPixel = pixel;
		skinQueue = [];
		var near:Float = Conductor.songPosition + 5000;
		for (note in play.unspawnNotes)
		{
			if (note == null) continue;
			if (note.strumTime < near) skinNote(note);
			else skinQueue.push(note);
		}
		skinQueue.reverse(); // se sacan por el final: primero las mas cercanas
		for (note in play.notes.members) if (note != null) skinNote(note);
	}

	/** "Change Strum Skin": notas lejanas que faltan. Cambiarlas todas de golpe dejaba la cancion parada hasta 0,7 s (Broken Reality, 144 s; 28/12/2026). */
	var skinQueue:Array<Note> = [];
	var skinKey:String = '';
	var skinPixel:Bool = false;
	static inline final SKINS_PER_FRAME:Int = 120;

	function skinPendingNotes()
	{
		var done:Int = 0;
		while (skinQueue.length > 0 && done++ < SKINS_PER_FRAME)
		{
			var note:Note = skinQueue.pop();
			if (note.animation != null) skinNote(note); // null = ya destruida
		}
	}

	function skinNote(note:Note)
	{
		if (note.noteType != null && note.noteType.length > 0 && note.noteType != 'No Animation') return;
		if (skinPixel)
		{
			pixelNote(note, skinKey);
			return;
		}
		var key:String = skinKey;
		var wasPixel:Bool = note.extraData.exists(PIXEL_NOTE);
		var holdLength:Float = note.frameHeight * note.scale.y; // largo en pantalla de un trozo de nota larga
		var sx:Float = note.scale.x;
		var saved:Array<Float> = wasPixel ? note.extraData.get(PIXEL_NOTE) : null;
		if (wasPixel) note.reloadNote(key); // la textura (el campo) no cambio al pasar a pixel
		else note.texture = key;
		note.antialiasing = ClientPrefs.data.antialiasing;
		if (wasPixel)
		{
			// la escala y el offsetX que tenia antes de pasar a pixel (el cabo de una larga y las normales tambien)
			var hold:Bool = note.isSustainNote && isHoldPiece(note);
			note.scale.set(saved[1], hold ? holdLength / Math.max(1, note.frameHeight) : saved[2]);
			if (note.isSustainNote) note.offsetX = saved[0];
		}
		else if (note.isSustainNote) note.scale.x = sx;
		else note.scale.set(note.scale.x * strumScale, note.scale.y * strumScale);
		note.updateHitbox();
		note.extraData.remove(PIXEL_NOTE);
	}

	/** extraData de una nota pasada a pixel: guarda su offsetX y su escala de antes (para volver). */
	static inline final PIXEL_NOTE:String = 'dustinPixel';
	/** daPixelZoom del mod. */
	static inline final PIXEL_ZOOM:Float = 6;

	static function isHoldPiece(note:Note):Bool
		return note.isSustainNote && note.animation.curAnim != null && !note.animation.curAnim.name.endsWith('end');

	/** Flecha a pixel art (`d`, su carril: `strum.ID` no vale, lo pisa FlxBasic): 17x17 a x6 (estatica, pulsada y confirmada como las de Psych y Codename), con su centro. */
	function pixelStrum(strum:StrumNote, key:String, d:Int)
	{
		var cx:Float = strum.x + strum.width / 2;
		var cy:Float = strum.y + strum.height / 2;
		var anim:String = strum.animation.curAnim != null ? strum.animation.curAnim.name : 'static';
		strum.loadGraphic(Paths.image(key), true, 17, 17);
		strum.animation.add('static', [d]);
		strum.animation.add('pressed', [4 + d, 8 + d], 12, false);
		strum.animation.add('confirm', [12 + d, 16 + d], 24, false);
		strum.antialiasing = false;
		strum.scale.set(PIXEL_ZOOM, PIXEL_ZOOM);
		strum.updateHitbox();
		strum.setPosition(cx - strum.width / 2, cy - strum.height / 2);
		strum.playAnim(anim, true);
	}

	/**
	 * Nota a pixel art (data/notes/pixel.hx y "Change Strum Skin" pixel del mod): 17x17 (fila 2 de la hoja) a x6; las
	 * largas, `<piel>_ENDs` de 7x6 a x6, con el mismo largo en pantalla que tenian y centradas en la columna de 102 px.
	 */
	function pixelNote(note:Note, key:String)
	{
		if (note == null || note.extraData.exists(PIXEL_NOTE)) return;
		var d:Int = note.noteData % 4;
		var col:String = Note.colArray[d];
		var hold:Bool = isHoldPiece(note);
		var holdLength:Float = note.frameHeight * note.scale.y;
		var anim:String = note.animation.curAnim != null ? note.animation.curAnim.name : null;
		note.extraData.set(PIXEL_NOTE, [note.offsetX, note.scale.x, note.scale.y]);
		if (note.isSustainNote)
		{
			note.loadGraphic(Paths.image(key + '_ENDs'), true, 7, 6);
			note.animation.add(col + 'hold', [d], 24, true);
			note.animation.add(col + 'holdend', [4 + d], 24, true);
		}
		else
		{
			note.loadGraphic(Paths.image(key), true, 17, 17);
			note.animation.add(col + 'Scroll', [4 + d], 24, true);
		}
		if (anim == null) anim = note.isSustainNote ? col + 'holdend' : col + 'Scroll';
		note.animation.play(anim, true);
		note.antialiasing = false;
		note.scale.set(PIXEL_ZOOM, PIXEL_ZOOM);
		if (hold) note.scale.y = holdLength / note.frameHeight;
		note.updateHitbox();
		note.offsetX = (17 * PIXEL_ZOOM - note.width) / 2;
		if (note.rgbShader != null) note.rgbShader.enabled = false;
	}

	// ------------------------------------------------------------------ Character Ecco
	/** Character Ecco: [strumline, color, pasos, alpha, escala, ancla]: una copia del personaje que crece y se apaga. */
	function characterEcco(p:Array<Dynamic>)
	{
		var line:Int = Std.int(CodenameStage.num(p[0]));
		var char:Character = charOfLine(line);
		if (char == null) return;
		var info:DustinEccoInfo = eccos.get(line);
		if (info == null)
		{
			info = {line: line, scale: char.scale.x, color: FlxColor.WHITE, alpha: 0, anchor: 'middle-bottom'};
			eccos.set(line, info);
			var drawer:DustinEccoDrawer = new DustinEccoDrawer(this, info);
			var group:FlxBasic = groupOf(char);
			insert(members.indexOf(group) == -1 ? members.length : members.indexOf(group), drawer);
		}
		info.color = parseColor(p[1], FlxColor.WHITE);
		info.anchor = p[5] == null ? 'middle-bottom' : Std.string(p[5]);
		var time:Float = stepTime(p[2]);
		FlxTween.num(char.scale.x, CodenameStage.num(p[4], 1.4), time, {ease: FlxEase.circOut}, function(v:Float) info.scale = v);
		FlxTween.num(CodenameStage.num(p[3], 0.6), 0, time * 0.4, {startDelay: time * 0.2}, function(v:Float) info.alpha = v);
	}

	public function eccoCharacter(line:Int):Character
		return charOfLine(line);

	/** El grupo de PlayState donde esta un personaje (o el propio personaje si va suelto). */
	function groupOf(char:Character):FlxBasic
	{
		for (group in [boyfriendGroup, dadGroup, gfGroup])
			if (group != null && group.members.contains(char)) return group;
		return char;
	}

	// ------------------------------------------------------------------ videos (Video Cutscene)
	function preloadVideos()
	{
		#if VIDEOS_ALLOWED
		videos = new Map();
		var list:Dynamic = config.videos;
		if (list == null) return;
		#if debug
		if (Sys.args().contains('-dustinstep'))
		{
			var from:Float = haxe.Timer.stamp();
			FlxG.signals.postUpdate.addOnce(function() noteStep('de la precarga de los videos al primer fotograma, ${Math.round((haxe.Timer.stamp() - from) * 1000)} ms'));
		}
		#end
		for (name in Reflect.fields(list))
		{
			var key:String = Std.string(Reflect.field(list, name));
			var video:FlxVideoSprite = new FlxVideoSprite();
			video.antialiasing = ClientPrefs.data.antialiasing;
			video.cameras = [videoCam];
			video.visible = false;
			video.bitmap.onFormatSetup.add(function()
			{
				if (video == null || video.bitmap == null || video.bitmap.bitmapData == null) return;
				// a pantalla completa sin deformar (el mod lo dejaba arriba a la izquierda: aqui centrado)
				var s:Float = Math.min(FlxG.width / video.bitmap.bitmapData.width, FlxG.height / video.bitmap.bitmapData.height);
				video.scale.set(s, s);
				video.updateHitbox();
				video.screenCenter();
				// OJO: hxvlc lanza onFormatSetup con su textureMutex cogido; pausar o mover el video aqui dentro podia bloquear
				// el juego (el hilo de video de VLC espera ese mutex). Se hace al final del fotograma, fuera del mutex.
				FlxG.signals.postUpdate.addOnce(function()
				{
					if (video == null || video.bitmap == null || video == curVideo) return;
					video.pause();
					video.bitmap.time = 0;
				});
			});
			video.bitmap.onEndReached.add(function()
			{
				#if debug if (video != curVideo && Sys.args().contains('-dustinstep')) noteStep('video $name gastado en la precarga'); #end
				endVideo(video);
			});
			if (video.load(Paths.video(key)))
			{
				video.volumeAdjust = 0; // precarga: arranca mudo y se para en cuanto tiene imagen
				video.play();
			}
			else trace('dustin: no se pudo cargar videos/$key');
			add(video);
			videos.set(name, video);
		}
		#if debug if (Sys.args().contains('-dustinslow')) Sys.sleep(4); #end // pruebas: una carga lenta, para que los videos cortos se gasten en la precarga
		#end
	}

	/** `late`: lo que hace que tenia que haber salido, en ms (empezando a mitad de cancion): sigue por donde iria o, si ya habria acabado, no sale. */
	function playVideo(name:String, late:Float = 0)
	{
		#if VIDEOS_ALLOWED
		var video:FlxVideoSprite = videos != null ? videos.get(name) : null;
		if (video == null) return;
		if (late < 1000) late = 0;
		if (late > 0 && late > haxe.Int64.toInt(video.bitmap.length) - 300)
		{
			video.stop(); // ya no hace falta
			return;
		}
		if (curVideo != null && curVideo != video) endVideo(curVideo);
		curVideo = video;
		videoPlaying = true;
		video.visible = true;
		video.volumeAdjust = 1;
		videoFrom = Conductor.songPosition - late;
		videoLength = 0;
		if (!oldTilt && !video.bitmap.willPlay)
		{
			// se acabo en la precarga (br-letsgo dura 1,83 s y cargar puede tardar mas): resume() no hace nada, hay que pararlo y empezar de nuevo
			video.stop();
			video.play();
		}
		video.bitmap.time = Std.int(late);
		video.resume();
		camWasVisible = camGame.visible;
		camGame.visible = false;
		#end
	}

	#if VIDEOS_ALLOWED
	/**
	 * Si el video no llega a salir o no avisa de que ha acabado, la escena vuelve igual a su hora (28/12/2026): Broken Reality se quedaba en negro desde
	 * los 74 s, solo con el marcador, hasta el final de la cancion.
	 */
	function watchVideo()
	{
		if (oldTilt || !videoPlaying || curVideo == null || curVideo.bitmap == null) return;
		videoLength = Math.max(videoLength, haxe.Int64.toInt(curVideo.bitmap.length));
		if (Conductor.songPosition > videoFrom + Math.max(videoLength, 1000) + 700) endVideo(curVideo);
	}

	function endVideo(video:FlxVideoSprite)
	{
		if (video == null) return;
		video.stop();
		video.visible = false;
		if (video != curVideo) return;
		curVideo = null;
		videoPlaying = false;
		camGame.visible = camWasVisible;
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
		if (stepFreed) FlxG.fixedTimestep = true;
		stepFreed = false;
		FlxG.signals.preDraw.remove(applyTilt);
		// camGame sigue viva tras la cancion: vuelve al giro de flixel
		if (camGame != null && camGame.canvas != null)
		{
			camGame.flashSprite.rotation = camGame.angle;
			@:privateAccess camGame.updateInternalSpritePositions();
		}
		if (valTweens != null) for (tween in valTweens) if (tween != null) tween.cancel();
		if (hud != null) hud.destroy();
		for (p in linePoints) p.put();
		for (p in camShifts) p.put();
		for (p in lineSlots) p.put();
		#if VIDEOS_ALLOWED
		videos = null; // las destruye PlayState con los demas sprites
		curVideo = null;
		#end
		super.destroy();
	}
}

/**
 * Sprite con el `zoomFactor` de Codename (FunkinSprite.prepareDrawMatrix): en pantalla se ve con un zoom de
 * 1 + (zoom de la camara - 1) * zoomFactor alrededor del centro de la camara. 0 = siempre a su tamano (carteles
 * "PRESS SPACE", imagenes de pantalla completa); 1.05 = un poco mas de zoom que la camara (fondos de Perseverance).
 * Flixel 5.6 no tiene ese gancho: se copia drawComplex y se escala la matriz al final.
 */
class DustinZoomSprite extends FlxSprite
{
	public var zoomFactor:Float = 1;
	/** Inclinacion horizontal en grados (skew.x de Codename): la mesa del bar de Swing's Hell Tequilla. */
	public var skewX:Float = 0;

	override function drawComplex(camera:FlxCamera):Void
	{
		_frame.prepareMatrix(_matrix, flixel.graphics.frames.FlxFrame.FlxFrameAngle.ANGLE_0, checkFlipX(), checkFlipY());
		_matrix.translate(-origin.x, -origin.y);
		_matrix.scale(scale.x, scale.y);
		if (bakedRotationAngle <= 0)
		{
			updateTrig();
			if (angle != 0) _matrix.rotateWithTrig(_cosAngle, _sinAngle);
		}
		if (skewX != 0)
		{
			var slant:Float = Math.tan(skewX * flixel.math.FlxAngle.TO_RAD);
			_matrix.a += _matrix.b * slant;
			_matrix.c += _matrix.d * slant;
			_matrix.tx += _matrix.ty * slant;
		}
		getScreenPosition(_point, camera).subtractPoint(offset);
		_point.add(origin.x, origin.y);
		_matrix.translate(_point.x, _point.y);
		if (zoomFactor != 1)
		{
			var z:Float = camera.scaleX == 0 ? 1 : camera.scaleX;
			var s:Float = Math.max(0, (1 - zoomFactor) / z + zoomFactor);
			var ox:Float = camera.width * 0.5;
			var oy:Float = camera.height * 0.5;
			_matrix.setTo(_matrix.a * s, _matrix.b * s, _matrix.c * s, _matrix.d * s, (_matrix.tx - ox) * s + ox, (_matrix.ty - oy) * s + oy);
		}
		if (isPixelPerfectRender(camera))
		{
			_matrix.tx = Math.floor(_matrix.tx);
			_matrix.ty = Math.floor(_matrix.ty);
		}
		camera.drawPixels(_frame, framePixels, _matrix, colorTransform, blend, antialiasing, shader);
	}

	/** Con zoomFactor el recuadro que calcula flixel no es el que se dibuja: no se descarta nunca. */
	override public function isOnScreen(?camera:FlxCamera):Bool
		return zoomFactor != 1 ? true : super.isOnScreen(camera);
}

/**
 * Camara que copia el desplazamiento, el zoom y el giro de otra en cada fotograma (DustinUtil.copyCameras del mod):
 * para dibujar una capa del juego con otros shaders (Perseverance: personajes y primer plano). Se actualiza despues
 * de `source` si va despues en FlxG.cameras.list, asi que no va un fotograma por detras. El temblor no se copia.
 */
class DustinFollowCamera extends FlxCamera
{
	public var source:FlxCamera;

	public function new(source:FlxCamera)
	{
		super();
		this.source = source;
		bgColor = FlxColor.TRANSPARENT;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (source == null) return;
		scroll.copyFrom(source.scroll);
		if (zoom != source.zoom) zoom = source.zoom;
		if (angle != source.angle) angle = source.angle;
	}
}

/** Dibuja la copia de "Character Ecco" detras del personaje (el onDraw del mod), con la escala y el color pedidos. */
class DustinEccoDrawer extends FlxBasic
{
	var stage:DustinStage;
	var info:DustinEccoInfo;

	public function new(stage:DustinStage, info:DustinEccoInfo)
	{
		super();
		this.stage = stage;
		this.info = info;
	}

	override function draw()
	{
		if (info.alpha <= 0) return;
		var char:Character = stage.eccoCharacter(info.line);
		if (char == null || !char.visible) return;
		var x:Float = char.x;
		var y:Float = char.y;
		var sx:Float = char.scale.x;
		var sy:Float = char.scale.y;
		var color:FlxColor = char.color;
		var alpha:Float = char.alpha;
		char.scale.set(info.scale, info.scale);
		char.color = info.color;
		if (info.anchor == 'middle-bottom') char.y -= ((char.frameHeight * char.scale.y) - char.frameHeight) / 2;
		char.alpha = info.alpha;
		char.draw();
		char.setPosition(x, y);
		char.scale.set(sx, sy);
		char.color = color;
		char.alpha = alpha;
	}
}

/**
 * Game over de Friday Night Dustin' (data/scripts/gameOverUndertale.hx): todo negro; el alma (corazon de monstruo en
 * Thermal Shock) sube 2 s, tiembla y se rompe con un destello (bloom + glitch), suena la musica del game over de la
 * cancion, aparece "GAME OVER" y la frase se escribe letra a letra con la voz del personaje. Reintentar (solo cuando
 * ya sale la frase): suena el final, el corazon se recompone, y a los 2 s zoom y blanco; a los 4 s mas se reintenta.
 */
@:access(substates.GameOverSubstate)
class DustinGameOver extends GameOverCustom
{
	var cam:FlxCamera;
	var title:FlxSprite;
	var heart:FlxSprite;
	var heartBroken:FlxSprite;
	var white:FlxSprite;
	var quote:DustinTypeText;
	var bloom:ErrorHandledRuntimeShader;
	var glitch:ErrorHandledRuntimeShader;
	var brokenX:Float;
	var brokenY:Float;
	var ready:Bool;
	var time:Float;
	var hiddenCams:Array<FlxCamera>;

	override function create()
	{
		autoLoop = false;
		endFadeDelay = 6; // 2 s de recomponerse + 4 de zoom y blanco
		endFadeTime = 0.01;
		ready = false;
		time = 0;
		var info:DustinGameOverInfo = DustinStage.gameOverInfo;
		if (info == null) info = {isMonster: false, quote: "Don't lose hope!", voice: 'default', music: null, retry: null};
		var soul:Null<Bool> = info.isMonster;
		sub.boyfriend.visible = false;

		hiddenCams = [];
		for (c in FlxG.cameras.list)
			if (c.visible)
			{
				c.visible = false;
				hiddenCams.push(c);
			}
		cam = new FlxCamera();
		cam.bgColor = FlxColor.BLACK;
		FlxG.cameras.add(cam, false);
		if (soul != null) FlxG.sound.play(Paths.sound('dustin/start_break'));

		var tint:Null<FlxColor> = switch (info.voice)
		{
			case 'fellsans': FlxColor.fromString('#B93B3E');
			case 'swapsans' | 'swappaps': FlxColor.fromString('#FFADD5');
			default: null;
		}
		title = add(new FlxSprite().loadGraphic(Paths.image('dustin/gameover/gay_over')));
		title.scale.set(0.7, 0.7);
		title.updateHitbox();
		title.antialiasing = false;
		title.alpha = 0;
		title.screenCenter();
		if (tint != null) title.color = tint;

		var font:String = switch (info.voice)
		{
			case 'paps' | 'swappaps': 'dustin-papyrus.ttf';
			case 'sans' | 'swapsans' | 'fellsans': 'dustin-pixel-comic.ttf';
			default: '8bit-jve.ttf';
		}
		quote = new DustinTypeText(0, 530, FlxG.width, info.quote);
		quote.text.setFormat(Paths.font(font), 34, tint != null ? tint : FlxColor.WHITE, CENTER);
		DustinTypeText.setLetterSpacing(quote.text, 8);
		quote.text.fieldWidth = FlxG.width;
		var voice:String = 'dustin/talk/' + (info.voice == null || info.voice == 'default' ? 'default' : info.voice);
		if (!Paths.fileExists('sounds/$voice.ogg', SOUND)) voice = 'dustin/talk/default';
		quote.defaultSound = FlxG.sound.load(Paths.sound(voice));
		add(quote.text);

		var heartKey:String = soul == true ? 'dustin/gameover/monster_heart' : 'dustin/gameover/heart';
		heart = add(new FlxSprite());
		if (soul != null) heart.loadGraphic(Paths.image(heartKey));
		else heart.makeGraphic(16, 16, FlxColor.TRANSPARENT);
		heart.scale.set(3.2, 3.2);
		heart.updateHitbox();
		heart.antialiasing = false;
		heart.screenCenter();
		var heartTarget:Float = heart.y + 80;
		heart.y += 400;

		heartBroken = add(new FlxSprite());
		if (soul != null) heartBroken.loadGraphic(Paths.image(heartKey + '_broken'));
		else heartBroken.makeGraphic(20, 16, FlxColor.TRANSPARENT);
		heartBroken.scale.set(3.2, 3.2);
		heartBroken.updateHitbox();
		heartBroken.antialiasing = false;
		heartBroken.visible = false;
		heartBroken.screenCenter();
		heartBroken.y += 80;
		brokenX = heartBroken.x;
		brokenY = heartBroken.y;

		white = add(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE));
		white.scrollFactor.set();
		white.alpha = 0;

		if (ClientPrefs.data.shaders)
		{
			bloom = PlayState.instance.createRuntimeShader('dustin-bloom');
			bloom.setFloat('size', 40);
			bloom.setFloat('brightness', 5);
			bloom.setFloat('directions', 8);
			bloom.setInt('quality', 10);
			glitch = PlayState.instance.createRuntimeShader('dustin-glitching');
			glitch.setFloat('SPEED', 1);
			glitch.setFloat('AMT', 0.7);
			glitch.setFloat('iTime', 0);
		}

		if (soul != null)
		{
			FlxTween.tween(heart, {y: heartTarget}, 2, {ease: FlxEase.quartInOut});
			new FlxTimer().start(1.5, function(_) cam.shake(0.005, 0.5));
		}
		new FlxTimer().start(soul != null ? 2 : 0.5, function(_)
		{
			if (sub.isEnding) return;
			if (info.music != null) FlxG.sound.playMusic(Paths.music(info.music), 0.8);
			if (soul != null) FlxG.sound.play(Paths.sound('dustin/end_break'), 0.8);
			// su gameOverUndertale.hx: en Kinemorto, 1 de cada 10 veces suena tambien "umano"
			if (soul != null && Paths.formatToSongPath(PlayState.SONG.song) == 'kinemorto' && FlxG.random.float() < 0.1)
				FlxG.sound.play(Paths.sound('dustin/umano'), 0.8);
			if (bloom != null && glitch != null)
				cam.filters = [new openfl.filters.ShaderFilter(bloom), new openfl.filters.ShaderFilter(glitch)];
			if (soul != null)
			{
				flashShaders();
				cam.shake(0.04, 0.2);
			}
			else setShaders(0);
			heartBroken.visible = true;
			heart.visible = false;
			FlxTween.tween(title, {alpha: 1}, soul != null ? 2 : 1, {ease: soul != null ? FlxEase.linear : FlxEase.quadOut, onComplete: function(_)
			{
				quote.start();
				ready = true;
			}});
		});
	}

	inline function add<T:FlxSprite>(spr:T):T
	{
		spr.cameras = [cam];
		sub.add(spr);
		return spr;
	}

	function setShaders(num:Float)
	{
		if (bloom == null || glitch == null) return;
		bloom.setFloat('size', 20 * num);
		bloom.setFloat('brightness', 1 + 20 * num);
		glitch.setFloat('AMT', 0.1 * num);
		glitch.setFloat('SPEED', 2 * num);
	}

	/** El destello del bloom y el glitch, de 2 a 0 en 2 s. */
	function flashShaders()
	{
		if (bloom == null) return;
		FlxTween.num(2, 0, 2, {ease: FlxEase.quintOut}, setShaders);
	}

	override function update(elapsed:Float)
	{
		time += elapsed;
		if (glitch != null) glitch.setFloat('iTime', time);
		quote.update(elapsed * 1.2);
		if (heartBroken.visible)
		{
			heartBroken.x = brokenX + FlxG.random.float(-1.5, 1.5);
			heartBroken.y = brokenY + FlxG.random.float(-1.5, 1.5);
		}
		if (ready && !sub.isEnding && FlxG.mouse.justPressed) sub.endBullshit();
	}

	/** Solo se reintenta cuando ya se escribe la frase (como el mod). */
	override function canConfirm():Bool
		return ready;

	override function confirm()
	{
		ready = false;
		var info:DustinGameOverInfo = DustinStage.gameOverInfo;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		if (info != null && info.retry != null) FlxG.sound.play(Paths.sound(info.retry), 0.8);
		flashShaders();
		cam.shake(0.04, 0.2);
		heartBroken.visible = false;
		heart.visible = true;
		new FlxTimer().start(2, function(_)
		{
			FlxTween.tween(cam, {zoom: 1.8}, 3, {ease: FlxEase.quadIn});
			FlxTween.tween(white, {alpha: 1}, 3, {ease: FlxEase.sineOut});
		});
	}

	override function leave()
	{
		if (cam != null && FlxG.cameras.list.contains(cam)) FlxG.cameras.remove(cam);
		cam = null;
	}
}
