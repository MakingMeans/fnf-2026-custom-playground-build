package states.stages;

import flixel.FlxSubState;
import objects.Character;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.GorefieldStage.GorefieldGameOver;
import states.stages.objects.BackgroundImageLoader;
import states.stages.objects.GorefieldTrail;
import substates.GameOverSubstate;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

/** Una tanda de carga en segundo plano: personajes (y sus iconos) e imagenes del escenario de la fase siguiente. */
typedef CataclysmLoad =
{
	/** ms de cancion en que se pide (en un hueco sin notas del jugador: subir una textura grande da un tironcito). */
	var at:Float;
	/** ms del ultimo "Change Character" que la usa: empezando la cancion despues (editor de charts), no se pide. */
	var until:Float;
	var opponents:Array<String>;
	var players:Array<String>;
	var images:Array<String>;
	var angels:Bool;
}

/** Un sprite del escenario god (data/stages/god.xml): se crea en su sitio del orden y recibe su imagen al cargarse. */
typedef GodSprite =
{
	var spr:FlxSprite;
	var image:String;
	var scale:Float;
	var anim:String;
	var ready:Bool;
}

/**
 * Cataclysm (Gorefield; escenario "gorefield-god", el god del mod), 17/11/2026. Port de data/stages/god.xml/.hx y de
 * songs/cataclysm/scripts/song_events.hx (+ data/scripts/VideoHandler.hx). Lo comun de Gorefield (camara, zoom, bops,
 * HUD, pausa, game over, "Camera Movement", "Play Animation"...) esta en GorefieldStage / CodenameStage.
 *
 * Fases (pasos de Codename; 150 BPM, 180 desde los 160 s, 130 desde 254,7 s y 195 desde 347 s):
 *  1. 0-1647 (0-164 s): cielo (BG_GOD, ANGEL_BG, aros ALO a los lados), jippi que flota con estela -> godfield-alto
 *     (105,8 s) contra god-nermal. Video de entrada (0-3,2 s, sin cuenta atras) y CINEMATIC_LAYER (158,5 s).
 *  2. 1648-2191 (164-209,3 s): el castigo (BG_GOD_GOREFIELD + tele), god-gorefield contra god-jon.
 *  3. 2192-2735 (209,3-254,7 s): la lasana, lasagnacat contra lasagnaboy.
 *  4. 2736-3855 (254,7-371,6 s): marco de Undertale con huesos, sansfield contra novio-negro. GODFIELD_CINEMATIC_2
 *     (346,6-371,1 s) tapa el cambio.
 *  5. 3856-final: el rayo y el viento; nermal-fall contra ultragodfield-fall, la crucifixion (407,5 s), ultragodfield
 *     con nermal-messiah pegado a su mano fotograma a fotograma (pasos 4369-5136), los 4 angeles (pasos 4868-5008, cantan
 *     sus strumlines ocultas: data/cataclysm/extra-singers.json) y el final (nermal-messiah-end).
 * Cada cambio de fase: zoom, aberracion y negro (pasos 1632, 2175, 2720) y luego todo vuelve (1648, 2192, 2736, 3856).
 *
 * Memoria (decision del usuario): nada de precargarlo todo (~1,5 GB de personajes + 0,44 GB de escenario). Los "Change
 * Character" del chart son "CNE Change Character" (tools/ports/gorefield.py) y los hace esta clase: cada fase se pide
 * en segundo plano (`LOADS`, objects/BackgroundImageLoader: hilo que decodifica + subida a la grafica de una en una) en
 * un hueco sin notas del jugador antes de necesitarla, sus personajes se crean ocultos (alpha 0.00001, como Psych) y, un
 * poco despues de cada cambio, `cleanup` destruye lo de la fase anterior y libera sus texturas. Si algo no llego a
 * tiempo, se carga en el acto (con paron). Pico ~650 MB (fase 1 + la 2 a punto) en vez de ~2 GB.
 *
 * Cambio de personaje (data/events/Change Character.hx del mod): el nuevo ocupa el sitio del viejo (su posicion de
 * escenario, con lo que se hubiera movido), empieza en su misma animacion y fotograma, y con alpha 1.
 *
 * La transformacion de godfield-alto (105,8 s): en el mod el "Play Animation [0, transition]" iba antes del cambio y le
 * tocaba a jippi (no la tiene), asi que no se veia; el conversor quita ese evento y aqui la hace godfield-alto al entrar
 * (`TRANSFORMS`; revision del usuario, 16/12/2026).
 * Fallos del mod que se mantienen como se veian:
 *  - El sonido de muerte de Godfield solo con el primer BF (stage_gameovers.hx solo conocia god-nermal); con los demas,
 *    el de Psych por defecto (`GODFIELD_SOUND_FIRST_BF_ONLY`). El personaje del game over es siempre godnermaldeath.
 * No se portan: el cuadro del easter egg (paintings.hx), el pixelado que el mod tenia comentado, cutscene.mp4 y los
 * creditos del final (solo modo historia).
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
@:access(flixel.FlxCamera)
class CataclysmStage extends GorefieldStage
{
	static inline final IMAGES:String = 'gorefield/stages/god/';
	static inline final ICONS:String = 'gorefield/icons/';
	static inline final HIDDEN:Float = 0.0000001; // alpha de los sprites de fases futuras en el XML
	static inline final DEATH_CHAR:String = 'cataclysm-death';
	static inline final FIRST_BF:String = 'cataclysm-nermal';
	static inline final DEFAULT_DEATH_SOUND:String = 'fnf_loss_sfx'; // gameOverSFX de Codename
	/** Pasos 4369-5136: BF pegado a la mano de ultragodfield. */
	static inline final GLUE_STEP:Int = 4369;
	/** nermal-messiah-trans (solo tiene "transition"): sus notas no cantan (en Codename las animaciones que faltan no hacen nada). */
	static inline final TRANS_START:Float = 407513;
	static inline final TRANS_END:Float = 410974;
	static inline final INTRO_TIMEOUT:Float = 5;

	/** Sonido de muerte de Godfield solo con god-nermal, como el mod (false = con todos los BF de la cancion). */
	public static var GODFIELD_SOUND_FIRST_BF_ONLY:Bool = true;

	/** Imagenes de la fase 1 (las precarga LoadingState: "preload" del JSON del escenario). */
	static final PHASE1_IMAGES:Array<String> = [IMAGES + 'BG_GOD', IMAGES + 'ANGEL_BG', IMAGES + 'ALO', IMAGES + 'black_vignette'];

	static final LOADS:Array<CataclysmLoad> = [
		// godfield-alto (105,8 s): hueco del jugador 92,8-107,2 s
		{at: 93000, until: 105800, opponents: ['cataclysm-godfield-alto'], players: [], images: [ICONS + 'GODFIELD_TRUE_FORM'], angels: false},
		// fase 2 (164 s): hueco 152,2-169,3 s
		{at: 152500, until: 164000, opponents: ['cataclysm-gorefield'], players: ['cataclysm-jon'],
			images: [IMAGES + 'BG_GOD_GOREFIELD', IMAGES + 'tv_GOD', ICONS + 'godfield_gore', ICONS + 'godfield_jon'], angels: false},
		// fase 3 (209,3 s): hueco 174,7-180 s
		{at: 174800, until: 209333, opponents: ['cataclysm-lasagnacat'], players: ['cataclysm-lasagnaboy'],
			images: [IMAGES + 'BG_LASAGNA_GOD', ICONS + 'LB_GOREFIELD_GOD', ICONS + 'LB_JON_GODFIELD'], angels: false},
		// fase 4 (254,7 s): hueco 220-230 s
		{at: 220100, until: 254667, opponents: ['cataclysm-sansfield'], players: ['cataclysm-bf'],
			images: [IMAGES + 'marco_UNDERTALE_GOD', IMAGES + 'BONES_GOD', ICONS + 'icon-sansfield_GOD', ICONS + 'BF_sansfield_ingame'], angels: false},
		// fase 5 (371,4 s): hueco 341,4-380,5 s (el video tapa la pantalla desde los 346,6 s)
		{at: 341600, until: 371359, opponents: ['cataclysm-ultragodfield-fall'], players: ['cataclysm-nermal-fall'],
			images: [IMAGES + 'RAYO_DIVISOR', IMAGES + 'viento'], angels: false},
		// el final (407,5-470 s) y los angeles, durante el video
		{at: 355000, until: 470051, opponents: ['cataclysm-ultragodfield'], players: ['cataclysm-messiah-trans', 'cataclysm-messiah', 'cataclysm-messiah-end'],
			images: [], angels: true}
	];

	/** Strumline de Codename y personaje de cada angel (song_events.hx: aparecen 4, 5, 3 y 2). */
	static final ANGEL_LINES:Array<Int> = [2, 3, 4, 5];
	static final ANGEL_CHARS:Array<String> = ['cataclysm-angel', 'cataclysm-angel2', 'cataclysm-angel-flip', 'cataclysm-angel-flip2'];
	/** Personajes que entran con su animacion de transformacion (ver swapCharacter). */
	static final TRANSFORMS:Map<String, String> = ['cataclysm-godfield-alto' => 'transition'];

	/** Videos (VideoHandler.load del mod) y ms de cancion en que empieza cada uno (pasos 0, 1585 y 3533). */
	static final VIDEOS:Array<String> = ['cataclysm/intro', 'cataclysm/cinematic-1', 'cataclysm/cinematic-2'];
	static final VIDEO_TIMES:Array<Float> = [0, 158500, 346628];

	// --- carga por fases
	var loader:BackgroundImageLoader;
	var loadState:Array<Int>; // 0 = sin pedir, 1 = pedida, 2 = lista (personajes creados) o saltada
	var loadKeys:Array<Array<String>>;
	var prepared:Map<String, Character>;
	var seen:Map<String, Bool>;
	var retired:Array<Character>;
	var angels:Array<Character>;
	var stageTextures:Map<String, Array<Float>>;

	// --- escenario (orden del XML)
	var godSprites:Array<GodSprite>;
	var bg:FlxSprite;
	var particles:FlxSprite;
	var bg2:FlxSprite;
	var viento:FlxSprite;
	var bones:FlxSprite;
	var punishBg:FlxSprite;
	var lasagnaBg:FlxSprite;
	var punishTv:FlxSprite;
	var marco:FlxSprite;
	var alo:FlxSprite;
	var alo2:FlxSprite;
	var rayo:FlxSprite;
	var vignette:FlxSprite;
	var black:FlxSprite;
	var jonTrail:GorefieldTrail;

	// --- shaders (god.hx)
	var bloom:ErrorHandledRuntimeShader;
	var drunk:ErrorHandledRuntimeShader;
	var chromatic:ErrorHandledRuntimeShader;
	var warp:ErrorHandledRuntimeShader;
	var particleShader:ErrorHandledRuntimeShader;

	// --- song_events.hx
	var jonFlying:Bool;
	var healthAlpha:Float;
	var targetAlphaFocus:Float; // targetAlpha1: con la camara en el jugador
	var targetAlphaOther:Float; // targetAlpha2
	var glueBf:Bool;
	var snapFrames:Int;

	// --- videos
	#if VIDEOS_ALLOWED
	var video:FlxVideoSprite;
	#end
	var videoIndex:Int;
	var videoReady:Bool;
	var videoStarted:Bool;
	var videoPlaying:Bool;
	var videoEnded:Bool;
	var introWaiting:Bool;
	var introTime:Float;

	override function create()
	{
		super.create();
		stageZoom = 0.33;
		healthBarColor = 'gray';
		gameOverMusic = 'gorefield/gameover_godfield_loop';
		gameOverEnd = 'gorefield/gameover_godfield_end';
		gameOverBpm = 81;

		loader = new BackgroundImageLoader();
		loadState = [for (_ in LOADS) 0];
		loadKeys = [for (_ in LOADS) null];
		prepared = new Map();
		seen = new Map();
		retired = [];
		angels = [];
		godSprites = [];
		loadStageTextures();

		jonFlying = true;
		healthAlpha = 1;
		targetAlphaFocus = 0.25;
		targetAlphaOther = 1;
		glueBf = true;
		snapFrames = 0;
		videoIndex = -1;
		videoReady = videoStarted = videoPlaying = videoEnded = introWaiting = false;
		introTime = 0;

		// sin cuenta atras: el video de entrada se abre al empezar y la cancion arranca cuando ya avanza (como yararara)
		play.skipCountdown = true;
		// la primera vez que se entra desde el mapa, antes, la escena de su semana
		setStartCallback(() -> states.stages.objects.MapScene.show(play, 'cataclysm', 'cataclysm/cutscene', beginIntro));

		// escenario por detras de los personajes, en el orden del XML (la fase 1 ya cargada: la precarga LoadingState)
		loader.ensure(PHASE1_IMAGES);
		bg = godSprite('BG_GOD', -1950, -1600, 1, 0.8);
		add(bg);
		particles = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0x00FFFFFF); // particleSprite de god.hx
		particles.scrollFactor.set();
		keepScreenSize(particles);
		add(particles);
		bg2 = godSprite('ANGEL_BG', -970, -1500);
		add(bg2);
		viento = godSprite('viento', -750, -900, 1, 1, 2, 'vientitoo', false, HIDDEN);
		add(viento);
		bones = godSprite('BONES_GOD', 30, -950, 1, 1, 1, 'bones', false, HIDDEN);
		add(bones);
		punishBg = godSprite('BG_GOD_GOREFIELD', -200, 100, 1, 1, 1, null, false, HIDDEN);
		add(punishBg);
		lasagnaBg = godSprite('BG_LASAGNA_GOD', -1200, -600, 1, 1, 1, null, false, HIDDEN);
		add(lasagnaBg);

		replaySteps = true;
		#if VIDEOS_ALLOWED
		var first:Int = 0;
		while (first < VIDEO_TIMES.length && PlayState.startOnTime > VIDEO_TIMES[first]) first++;
		loadVideo(first);
		#end
	}

	override function createPost()
	{
		super.createPost();
		characterChanged(); // personaje y sonido del game over

		// estela de Jon (god.hx), detras del rival
		makeJonTrail();
		// delante del rival (y de los angeles): la tele; delante de BF: el marco, los aros, el rayo, la viñeta y el negro
		punishTv = godSprite('tv_GOD', -100, 570, 1, 1, 1, null, false, HIDDEN);
		addBehindBF(punishTv);
		marco = godSprite('marco_UNDERTALE_GOD', 0, 0, 1, 1, 1, null, false, HIDDEN);
		add(marco);
		alo = godSprite('ALO', 1160, -440, 1, 1.4, 1.2, 'aro');
		add(alo);
		alo2 = godSprite('ALO', -2160, -440, 1, 1.4, 1.2, 'aro', true);
		add(alo2);
		rayo = godSprite('RAYO_DIVISOR', -696, -365, 1, 1, 1.8, 'rayo divisorio', false, HIDDEN);
		add(rayo);
		vignette = godSprite('black_vignette', 0, 0, 0, 0, 1, null, false, 0.8);
		keepScreenSize(vignette);
		add(vignette);
		black = solid(-1600, -600, 7560, 7440, FlxColor.BLACK, 0);
		add(black);
		setupReadySprites();

		// shaders de camGame (god.hx): bloom, drunk, aberracion y warp; las particulas sobre el cielo
		bloom = makeShader('gorefield-glow', ['size' => 8.0, 'dim' => 1.8]);
		drunk = makeShader('gorefield-drunk', ['strength' => 0.35, 'time' => 0.0]);
		chromatic = makeShader('gorefield-chromaticWarp', ['distortion' => 0.2]);
		warp = makeShader('gorefield-warp', ['distortion' => 1.0]);
		setCameraShaders(camGame, [bloom, drunk, chromatic, warp]);
		particleShader = makeShader('gorefield-particles', ['time' => 0.0, 'particlealpha' => 0.75, 'particleZoom' => 0.2]);
		if (particleShader != null)
		{
			particleShader.setFloatArray('res', [particles.width, particles.height]);
			particleShader.setFloatArray('particleXY', [0.0, 0.0]);
			particleShader.setFloatArray('particleColor', [0.7, 0.7, 0.7]);
			particleShader.setFloatArray('particleDirection', [-1.0, 0.0]);
			particleShader.setInt('layers', 6);
			particles.shader = particleShader;
		}
		else particles.visible = false; // sin shaders es un rectangulo transparente

		var splashAlpha:Float = loadSplashAlpha();
		for (note in play.unspawnNotes)
		{
			if (!note.mustPress) continue;
			if (note.strumTime >= TRANS_START - 1 && note.strumTime < TRANS_END - 1) note.noAnimation = true;
			note.noteSplashData.a = Math.min(note.noteSplashData.a, splashAlpha); // alpha="0.7" de gorefield_god.xml
		}
	}

	// ------------------------------------------------------------------ entrada y videos (VideoHandler.hx)
	/** startCallback: en vez de la cuenta atras, el video de entrada; la cancion empieza cuando ya se ve. */
	function beginIntro()
	{
		#if VIDEOS_ALLOWED
		if (PlayState.startOnTime <= 0 && video != null && videoIndex == 0)
		{
			videoStarted = videoPlaying = true;
			video.visible = true;
			if (video.play())
			{
				introWaiting = true;
				introTime = 0;
				canPause = false;
				return;
			}
			videoStarted = videoPlaying = false;
			video.visible = false;
		}
		#end
		startCountdown();
		fixStrums();
	}

	function updateIntro(elapsed:Float)
	{
		if (!introWaiting) return;
		introTime += elapsed;
		var started:Bool = true;
		#if VIDEOS_ALLOWED
		started = video == null || video.bitmap.position > 0;
		#end
		if (!started && introTime < INTRO_TIMEOUT) return;
		introWaiting = false;
		startCountdown();
		fixStrums();
	}

	/** stage_noteSkins.hx: las flechas ya traen sus colores (GorefieldStage lo hace en createPost, pero aqui las flechas
	 * se crean despues, al empezar la cancion tras el video). */
	function fixStrums()
	{
		for (group in [play.playerStrums, play.opponentStrums])
			for (strum in group.members)
				if (strum != null)
				{
					strum.useRGBShader = false;
					strum.rgbShader.enabled = false;
				}
	}

	function loadVideo(index:Int)
	{
		#if VIDEOS_ALLOWED
		videoIndex = index;
		videoReady = videoStarted = videoPlaying = videoEnded = false;
		if (index < 0 || index >= VIDEOS.length) return;
		var v:FlxVideoSprite = new FlxVideoSprite();
		v.antialiasing = ClientPrefs.data.antialiasing;
		v.cameras = [camOther]; // por encima del HUD, como camVideos del mod
		v.scrollFactor.set();
		v.visible = false;
		v.bitmap.onFormatSetup.add(function()
		{
			if (video != v) return;
			if (v.bitmap.bitmapData != null)
			{
				v.setGraphicSize(FlxG.width, FlxG.height);
				v.updateHitbox();
				v.screenCenter();
			}
			// OJO: hxvlc lanza onFormatSetup con su textureMutex cogido; pausar o mover el video aqui dentro podia bloquear
			// el juego (el hilo de video de VLC espera ese mutex). Se hace al final del fotograma, fuera del mutex.
			FlxG.signals.postUpdate.addOnce(function()
			{
				if (video != v || videoStarted) return;
				v.pause(); // precargado: quieto en su primer fotograma hasta su paso
				v.bitmap.time = 0;
			});
			videoReady = true;
		});
		v.bitmap.onEndReached.add(function()
		{
			if (video == v) videoEnded = true;
		});
		if (!v.load(Paths.video(VIDEOS[index])))
		{
			trace('cataclysm: no se pudo cargar videos/${VIDEOS[index]}');
			v.destroy();
			return;
		}
		video = v;
		add(v);
		if (index > 0) v.play(); // se abre ya (en su paso solo hay que reanudarlo); el de entrada lo arranca beginIntro
		#end
	}

	/** VideoHandler.playNext() del paso 1585 / 3533. */
	function playVideo(index:Int)
	{
		#if VIDEOS_ALLOWED
		if (video == null || videoIndex != index || videoStarted) return;
		if (Conductor.songPosition > VIDEO_TIMES[index] + 1000) return; // empezando a mitad de cancion: ya paso
		videoStarted = videoPlaying = true;
		video.visible = true;
		if (videoReady)
		{
			video.bitmap.time = 0;
			video.resume();
		}
		#end
	}

	/** Al acabar un video: destello blanco en camGame (el onEndReached del mod) y se abre el siguiente. */
	function updateVideo()
	{
		#if VIDEOS_ALLOWED
		if (!videoEnded) return;
		videoEnded = false;
		var finished:FlxVideoSprite = video;
		video = null;
		videoPlaying = false;
		if (finished != null)
		{
			remove(finished, true);
			finished.destroy();
		}
		if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 1);
		loadVideo(videoIndex + 1);
		#end
	}

	override function openSubState(SubState:FlxSubState)
	{
		#if VIDEOS_ALLOWED
		if (video == null) return;
		if (Std.isOfType(SubState, GameOverSubstate))
		{
			video.stop();
			video.visible = false;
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

	// ------------------------------------------------------------------ escenario
	function godSprite(image:String, x:Float, y:Float, scrollX:Float = 1, scrollY:Float = 1, scale:Float = 1, ?anim:String,
			flipX:Bool = false, alpha:Float = 1):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.scrollFactor.set(scrollX, scrollY);
		spr.flipX = flipX;
		spr.alpha = alpha;
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.visible = false; // hasta que llegue su imagen
		godSprites.push({spr: spr, image: image, scale: scale, anim: anim, ready: false});
		return spr;
	}

	/** Los sprites cuya imagen ya esta cargada reciben su grafico (como los del XML de Codename: escala sin updateHitbox). */
	function setupReadySprites()
	{
		for (entry in godSprites)
		{
			if (entry.ready || entry.spr == null || !BackgroundImageLoader.isLoaded(IMAGES + entry.image)) continue;
			var spr:FlxSprite = entry.spr;
			var key:String = IMAGES + entry.image;
			if (entry.anim != null)
			{
				spr.frames = Paths.getSparrowAtlas(key);
				spr.animation.addByPrefix('idle', entry.anim, 24, true);
				spr.animation.play('idle');
			}
			else spr.loadGraphic(Paths.image(key));
			var original:Array<Float> = stageTextures.get(key);
			if (original != null)
			{
				// imagen reducida (tools/ports/gorefield.py): se dibuja igual que la original
				spr.scale.set(entry.scale * original[0] / spr.frameWidth, entry.scale * original[1] / spr.frameHeight);
				spr.offset.set((spr.frameWidth - original[0]) / 2, (spr.frameHeight - original[1]) / 2);
			}
			else spr.scale.set(entry.scale, entry.scale);
			spr.visible = true;
			entry.ready = true;
		}
	}

	function loadStageTextures()
	{
		stageTextures = new Map();
		var path:String = 'data/$songName/stage-textures.json';
		if (!Paths.fileExists(path, openfl.utils.AssetType.TEXT)) return;
		var json:Dynamic = try haxe.Json.parse(Paths.getTextFromFile(path)) catch (e:Dynamic) null;
		if (json == null) return;
		for (key in Reflect.fields(json))
		{
			var size:Array<Dynamic> = Reflect.field(json, key);
			if (size == null || size.length < 2) continue;
			var w:Float = size[0];
			var h:Float = size[1];
			stageTextures.set(key, [w, h]);
		}
	}

	/** alpha de los chispazos del mod (images/gorefield/splashes/god.json, "modAlpha"). */
	function loadSplashAlpha():Float
	{
		var skin:String = PlayState.SONG.splashSkin;
		if (skin == null || skin.length == 0) return 1;
		var text:String = Paths.getTextFromFile('images/$skin.json');
		var json:Dynamic = text != null ? (try haxe.Json.parse(text) catch (e:Dynamic) null) : null;
		return json != null && json.modAlpha != null ? json.modAlpha : 1;
	}

	function skySprites():Array<FlxSprite>
		return [for (spr in [bg, bg2, alo, alo2]) if (spr != null) spr];

	function makeJonTrail()
	{
		// FlxTrail(dad, null, 4, 10, 0.3, 0.0052) con color B3B1D8; afterCache: la mas reciente tiembla un poco
		jonTrail = new GorefieldTrail(dad, 4, 10, 0.3, 0.0052);
		for (spr in jonTrail.members) spr.color = 0xFFB3B1D8;
		jonTrail.onRecord = function(trail:GorefieldTrail)
		{
			var newest:FlxSprite = trail.members[0];
			if (newest == null || !newest.exists) return;
			newest.x += FlxG.random.float(-1, 4);
			newest.y += FlxG.random.float(-1, 4);
		};
		addBehindDad(jonTrail);
	}

	// ------------------------------------------------------------------ carga por fases
	static function charImages(name:String):Array<String>
	{
		var text:String = Paths.getTextFromFile('characters/$name.json');
		if (text == null) return [];
		var json:Dynamic = try haxe.Json.parse(text) catch (e:Dynamic) null;
		if (json == null || json.image == null) return [];
		return [for (key in Std.string(json.image).split(',')) key.trim()];
	}

	function keysOf(index:Int):Array<String>
	{
		if (loadKeys[index] != null) return loadKeys[index];
		var load:CataclysmLoad = LOADS[index];
		var keys:Array<String> = load.images.copy();
		var names:Array<String> = load.opponents.concat(load.players);
		if (load.angels) names = names.concat(ANGEL_CHARS);
		for (name in names)
			for (key in charImages(name))
				if (!keys.contains(key)) keys.push(key);
		loadKeys[index] = keys;
		return keys;
	}

	function updateLoads()
	{
		var pos:Float = Conductor.songPosition;
		for (i => load in LOADS)
		{
			if (loadState[i] == 0 && pos >= load.at)
			{
				if (pos > load.until) loadState[i] = 2; // empezando despues (editor): ya no hace falta
				else
				{
					loader.request(keysOf(i));
					loadState[i] = 1;
				}
			}
			if (loadState[i] == 1 && BackgroundImageLoader.allLoaded(keysOf(i))) finishLoad(i);
		}
	}

	/** Imagenes ya en la grafica: se crean (ocultos) los personajes de la tanda. */
	function finishLoad(index:Int)
	{
		var load:CataclysmLoad = LOADS[index];
		loadState[index] = 2;
		for (name in load.opponents) if (!seen.exists(name)) prepareCharacter(name, false);
		for (name in load.players) if (!seen.exists(name)) prepareCharacter(name, true);
		if (load.angels) createAngels();
	}

	/** Las imagenes del escenario de una tanda, ya (sincrono si no llegaron) y colocadas. */
	function ensureStage(index:Int)
	{
		loader.ensure(LOADS[index].images);
		setupReadySprites();
	}

	/** Personaje creado de antemano y oculto (como el "Change Character" de Psych: alpha 0.00001 para que suba a la grafica). */
	function prepareCharacter(name:String, player:Bool):Character
	{
		var char:Character = prepared.get(name);
		if (char != null) return char;
		var group:FlxSpriteGroup = player ? boyfriendGroup : dadGroup;
		char = new Character(0, 0, name, player);
		group.add(char);
		char.x += char.positionArray[0];
		char.y += char.positionArray[1];
		char.alpha = 0.00001;
		prepared.set(name, char);
		seen.set(name, true);
		return char;
	}

	/** Los cuatro angeles (strumlines ocultas 2-5) en el sitio del rival del escenario, por delante de el y casi invisibles. */
	function createAngels()
	{
		if (angels.length > 0) return;
		var at:Int = members.indexOf(dadGroup) + 1;
		for (k in 0...ANGEL_CHARS.length)
		{
			var char:Character = new Character(play.DAD_X, play.DAD_Y, ANGEL_CHARS[k], false);
			char.x += char.positionArray[0];
			char.y += char.positionArray[1];
			char.alpha = 0.0001; // postCreate de song_events.hx
			insert(at + k, char);
			angels.push(char);
			seen.set(ANGEL_CHARS[k], true);
			addLineSinger(ANGEL_LINES[k], char, ANGEL_CHARS[k]);
		}
	}

	function angelOfLine(line:Int):Character
	{
		var k:Int = ANGEL_LINES.indexOf(line);
		return k >= 0 && k < angels.length ? angels[k] : null;
	}

	/** "Change Character" de BF o del rival (data/events/Change Character.hx del mod). */
	function swapCharacter(line:Int, name:String, strumTime:Float)
	{
		var player:Bool = line == playerLine;
		var old:Character = player ? boyfriend : dad;
		if (old == null || old.curCharacter == name) return;
		var char:Character = prepared.get(name);
		if (char != null) prepared.remove(name);
		else
		{
			char = prepareCharacter(name, player); // no llego a tiempo: se carga ya
			prepared.remove(name);
		}
		// en el sitio del viejo (su posicion de escenario), con su animacion y fotograma, visible
		char.x = old.x - old.positionArray[0] + char.positionArray[0];
		char.y = old.y - old.positionArray[1] + char.positionArray[1];
		char.alpha = 1;
		char.visible = true;
		copyAnimation(char, old);
		if (player) play.boyfriend = char;
		else play.dad = char;
		lockedChars.remove(old); // como el "Change Character" de Psych en CodenameStage
		retire(old, player);
		characterChanged();
		// la transformacion de jippi en godfield-alto (105,8 s; revision del usuario, 16/12/2026): el "Play Animation
		// [0, transition]" del chart iba antes del cambio y le tocaba a jippi, que no la tiene, asi que en el mod no se veia.
		// Aqui la hace el nuevo, como un "Play Animation" normal (1,5 s; las notas del rival vuelven a los 107,2 s)
		var transform:String = TRANSFORMS.get(name);
		if (transform != null && char.hasAnimation(transform))
		{
			char.playAnim(transform, true);
			char.specialAnim = true;
		}
		if (Conductor.songPosition > strumTime + 1000) cleanup([]); // poniendose al dia (empezando a mitad): fuera ya
	}

	static function copyAnimation(char:Character, old:Character)
	{
		var name:String = old.getAnimationName();
		if (name != null && char.hasAnimation(name))
		{
			char.playAnim(name, true);
			var frame:Int = old.animation.curAnim != null ? old.animation.curAnim.curFrame : 0;
			if (char.animation.curAnim != null && frame < char.animation.curAnim.numFrames) char.animation.curAnim.curFrame = frame;
			return;
		}
		char.dance();
		// sin idle (la crucifixion, el final): su animacion quieta en el primer fotograma hasta su "Play Animation"
		if (char.getAnimationName() == null && char.animationsArray != null && char.animationsArray.length > 0)
		{
			char.playAnim(char.animationsArray[0].anim, true);
			if (char.animation.curAnim != null) char.animation.curAnim.pause();
		}
	}

	/** Fuera de escena (se destruye y se libera en el siguiente `cleanup`). */
	function retire(char:Character, player:Bool)
	{
		FlxTween.cancelTweensOf(char);
		char.animation.callback = null;
		char.animation.finishCallback = null;
		(player ? boyfriendGroup : dadGroup).remove(char, true);
		char.visible = false;
		char.active = false;
		retired.push(char);
	}

	function liveCharacters():Array<Character>
	{
		var list:Array<Character> = [boyfriend, dad];
		for (char in prepared) list.push(char);
		for (char in angels) list.push(char);
		return [for (char in list) if (char != null) char];
	}

	static function imagesOf(char:Character):Array<String>
		return [for (key in char.imageFile.split(',')) key.trim()];

	/** true si algo que se sigue dibujando usa esa imagen (personajes en escena o preparados, la estela). */
	function inUse(key:String):Bool
	{
		for (char in liveCharacters())
			if (imagesOf(char).contains(key)) return true;
		if (jonTrail != null)
		{
			var graphic = Paths.currentTrackedAssets.get(BackgroundImageLoader.cacheKey(key));
			if (graphic != null)
				for (spr in jonTrail.members)
					if (spr != null && spr.exists && spr.graphic == graphic) return true;
		}
		return false;
	}

	/**
	 * Destruye los personajes retirados y los sprites de esas imagenes del escenario, y libera sus texturas (las que nada
	 * en escena siga usando). `trail`: tambien la estela de Jon (fase 1).
	 */
	function cleanup(stageImages:Array<String>, trail:Bool = false)
	{
		if (trail && jonTrail != null)
		{
			remove(jonTrail, true);
			jonTrail.destroy();
			jonTrail = null;
		}
		var keys:Array<String> = [];
		if (jonTrail != null && retired.contains(cast jonTrail.target))
		{
			// empezando a mitad de cancion la estela aun puede seguir a jippi: al rival actual
			jonTrail.target = dad;
			jonTrail.resetTrail();
		}
		for (char in retired)
		{
			for (key in imagesOf(char)) if (!keys.contains(key)) keys.push(key);
			char.destroy();
		}
		retired = [];
		for (image in stageImages)
		{
			for (entry in godSprites)
				if (entry.image == image && entry.spr != null)
				{
					forgetSprite(entry.spr);
					FlxTween.cancelTweensOf(entry.spr);
					remove(entry.spr, true);
					entry.spr.destroy();
					entry.spr = null;
				}
			if (!keys.contains(IMAGES + image)) keys.push(IMAGES + image);
		}
		loader.free([for (key in keys) if (!inUse(key)) key]);
	}

	/** Un sprite del escenario destruido deja de estar en su campo (para que nada lo vuelva a tocar). */
	function forgetSprite(spr:FlxSprite)
	{
		if (bg == spr) bg = null;
		if (bg2 == spr) bg2 = null;
		if (viento == spr) viento = null;
		if (bones == spr) bones = null;
		if (punishBg == spr) punishBg = null;
		if (lasagnaBg == spr) lasagnaBg = null;
		if (punishTv == spr) punishTv = null;
		if (marco == spr) marco = null;
		if (alo == spr) alo = null;
		if (alo2 == spr) alo2 = null;
		if (rayo == spr) rayo = null;
	}

	// ------------------------------------------------------------------ juego del game over
	/** El personaje del game over es siempre godnermaldeath (gameOverChar de todos los BF de la cancion). */
	override function characterChanged()
	{
		if (hud != null) hud.reloadIcons();
		GameOverSubstate.characterName = DEATH_CHAR;
		var custom:GorefieldGameOver = Std.downcast(GameOverSubstate.custom, GorefieldGameOver);
		if (custom != null)
			custom.soundOverride = (GODFIELD_SOUND_FIRST_BF_ONLY && boyfriend != null && boyfriend.curCharacter != FIRST_BF) ? DEFAULT_DEATH_SOUND : null;
	}

	// ------------------------------------------------------------------ eventos
	override function gorefieldEvent(name:String, params:Array<Dynamic>, strumTime:Float):Bool
	{
		if (name == 'Change Character')
		{
			var line:Int = Std.int(CodenameStage.num(params[0]));
			if (line == playerLine || line == opponentLine)
			{
				swapCharacter(line, Std.string(params[1]), strumTime);
				return true;
			}
		}
		return super.gorefieldEvent(name, params, strumTime);
	}

	// ------------------------------------------------------------------ bucle
	/** _curBeat de god.hx (pulsos + 16 pasos en segundos: asi lo sumaba el mod). */
	inline function godBeat():Float
		return (Conductor.songPosition / 1000) * (Conductor.bpm / 60) + (Conductor.stepCrochet / 1000) * 16;

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		loader.update();
		updateLoads();
		setupReadySprites();
		updateIntro(elapsed);
		updateVideo();

		var beat:Float = godBeat();
		if (jonFlying && dad != null) dad.y = 400 + 40 * FlxMath.fastSin(beat * 0.8) + dad.positionArray[1]; // y de Codename 400 +- 40
		if (drunk != null) drunk.setFloat('time', beat / 2);
		if (particleShader != null)
		{
			particleShader.setFloat('time', beat);
			particleShader.setFloat('particleZoom', 0.2 * (3 * camGame.zoom));
		}

		// la barra de vida se aclara con la camara en el jugador (targetAlpha1) y se ve entera en el rival (targetAlpha2)
		if (hud != null)
		{
			healthAlpha = GorefieldStage.fpsLerp(healthAlpha, cameraTarget == playerLine ? targetAlphaFocus : targetAlphaOther, 1 / 20, elapsed);
			for (part in hud.parts()) if (part != null) part.alpha = healthAlpha;
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		// snapCam() del mod: la camara salta a su sitio durante unos fotogramas (despues de los eventos del mismo paso)
		if (snapFrames > 0)
		{
			snapFrames--;
			updateCamera();
			snapCamera();
		}
		// escala de la estela (update de god.hx): 1.5-1.7 sobre la escala 1.5 del personaje en Codename
		if (jonTrail != null && jonTrail.visible && jonTrail.target != null)
		{
			var beat:Float = godBeat();
			var step:Float = Conductor.stepCrochet / 1000;
			var k:Float = jonTrail.target.scale.x / 1.5;
			for (i => spr in jonTrail.members)
			{
				if (spr == null) continue;
				var s:Float = FlxMath.bound(1.5 + Math.abs(0.2 * FlxMath.fastSin((beat / 4) + (i * FlxG.random.float(step * 0.5, step * 1.2)))), 0.9, 999) * k;
				spr.scale.set(s, s);
			}
		}
	}

	function snapCam()
	{
		snapFrames = 3;
		updateCamera();
		snapCamera();
	}

	// ------------------------------------------------------------------ ayudas de song_events.hx
	inline function seconds(time:Float):Float
		return time / play.playbackRate;

	function tweenStrumAlpha(group:FlxTypedGroup<StrumNote>, alpha:Float, time:Float, ease:Float->Float, delay:Float = 0)
	{
		var target:Float = alpha;
		if (group == play.opponentStrums) target *= ClientPrefs.data.opponentStrums ? (ClientPrefs.data.middleScroll ? 0.35 : 1) : 0;
		for (strum in group.members)
			if (strum != null) FlxTween.tween(strum, {alpha: target}, time, {ease: ease, startDelay: delay});
	}

	function moveStrumsX(group:FlxTypedGroup<StrumNote>, amount:Float, time:Float)
	{
		if (backend.ArrowMods.slide(group == play.playerStrums, amount, time, FlxEase.quadInOut)) return; // con el baile de CataclysmExtra
		for (strum in group.members)
			if (strum != null) FlxTween.tween(strum, {x: strum.x + amount}, time, {ease: FlxEase.quadInOut});
	}

	function shaderTween(shader:ErrorHandledRuntimeShader, name:String, from:Float, to:Float, time:Float)
	{
		if (shader == null) return;
		FlxTween.num(from, to, time, {}, function(v:Float) shader.setFloat(name, v));
	}

	/** Pasos 1632 / 2175 / 2720: zoom hacia dentro, aberracion fuerte, bloom abajo y fundido a negro. */
	function phaseOut(zoom:Float, blackEase:Float->Float)
	{
		var t:Float = stepTime(15);
		lerpCam = false;
		FlxTween.tween(camGame, {zoom: zoom}, t, {ease: FlxEase.quadIn, onComplete: function(_)
		{
			lerpCam = true;
			camGame.zoom += 0.25;
		}});
		shaderTween(chromatic, 'distortion', 0.2, 6, t);
		shaderTween(bloom, 'dim', 1.8, 0.2, t);
		FlxTween.tween(black, {alpha: 1}, t, {ease: blackEase});
	}

	/** Pasos 1648 / 2192 / 2736: la fase nueva aparece (salto de camara, se va el negro, vuelven aberracion y bloom). */
	function phaseIn(blackSteps:Float)
	{
		snapCam();
		shaderTween(chromatic, 'distortion', 6, 0.2, stepTime(8));
		FlxTween.tween(black, {alpha: 0}, stepTime(blackSteps), {ease: FlxEase.quadOut});
		shaderTween(bloom, 'dim', 0.2, 1.8, stepTime(5));
	}

	function setAngelAlpha(line:Int, alpha:Float)
	{
		var angel:Character = angelOfLine(line);
		if (angel != null) angel.alpha = alpha;
	}

	// ------------------------------------------------------------------ BF pegado a ultragodfield (pasos 4369-5136)
	/** dad.animation.callback de song_events.hx: BF se coloca respecto al rival segun su animacion y fotograma. */
	function glueCallback(name:String, frameNumber:Int, frameIndex:Int)
	{
		if (frameNumber == 0 && name != 'idle') camGame.shake(0.005, 0.15);
		var off:Array<Float> = glueOffset(name, frameNumber);
		var bf:Character = boyfriend;
		var opp:Character = dad;
		if (off == null || bf == null || opp == null) return;
		// boyfriend.setPosition(dad.x + dx, dad.y + dy) en posiciones de escenario de Codename
		bf.x = opp.x - opp.positionArray[0] + off[0] + bf.positionArray[0];
		bf.y = opp.y - opp.positionArray[1] + off[1] + bf.positionArray[1];
	}

	/** [x, y] de BF respecto al rival (song_events.hx: dad.x + x, dad.y + 971/977/981 + ajuste) o null si no lo mueve. */
	static function glueOffset(name:String, frame:Int):Array<Float>
	{
		var x:Float = 0;
		var y:Float = 0;
		switch (name)
		{
			case 'singUP':
				if (frame > 6) return null;
				x = -15;
				y = frame <= 1 ? 956 : (frame <= 3 ? 959 : 960);
			case 'singDOWN':
				if (frame > 6) return null;
				x = -27;
				y = frame <= 1 ? 962 : (frame <= 3 ? 967 : 968);
			case 'singLEFT':
				if (frame > 6) return null;
				x = -29;
				y = 985;
			case 'singRIGHT':
				if (frame > 4) return null;
				x = frame <= 1 ? -19 : (frame <= 3 ? -22 : -23);
				y = 981;
			case 'idle':
				if (frame > 25) return null;
				x = -18;
				if (frame <= 3 || frame == 25) y = 981;
				else if (frame <= 5) y = 985;
				else if (frame <= 7) y = 988;
				else if (frame <= 9) y = 990;
				else if (frame <= 18) y = 991;
				else if (frame <= 20) y = 988;
				else if (frame <= 22) y = 985;
				else y = 983;
			default:
				return null;
		}
		return [x, y];
	}

	// ------------------------------------------------------------------ pasos (stepHit de song_events.hx)
	override function stepEvent(step:Int)
	{
		if (glueBf && step >= GLUE_STEP && dad != null && dad.animation.callback == null) dad.animation.callback = glueCallback;

		switch (step)
		{
			case 32:
				black.alpha = 0;
			case 800:
				targetAlphaFocus = targetAlphaOther = 0;
				tweenStrumAlpha(play.opponentStrums, 0, stepTime(8), FlxEase.quadOut);
			case 912:
				tweenStrumAlpha(play.opponentStrums, 1, stepTime(8), FlxEase.quadOut);
				tweenStrumAlpha(play.playerStrums, 0, stepTime(16), FlxEase.quadInOut, stepTime(16));
			case 935:
				zoomDisabled = true;
				FlxTween.tween(camGame, {zoom: 0.7}, stepTime(120), {ease: FlxEase.quadIn});
				for (spr in skySprites()) FlxTween.tween(spr, {alpha: 0.15}, stepTime(120), {ease: FlxEase.quadInOut});
			case 1052:
				zoomDisabled = false;
				tweenStrumAlpha(play.playerStrums, 1, stepTime(8), FlxEase.quadInOut);
				FlxTween.tween(camHUD, {alpha: 0}, seconds(0.4));
			case 1059:
				// estela nueva para godfield-alto (el cambio de personaje fue a los 105,8 s)
				if (jonTrail != null)
				{
					jonTrail.target = dad;
					jonTrail.resetTrail();
				}
			case 1062:
				for (spr in skySprites()) FlxTween.tween(spr, {alpha: 1}, stepTime(8), {ease: FlxEase.quadIn, startDelay: stepTime(2)});
				FlxTween.tween(camHUD, {alpha: 1}, stepTime(8));
			case 1070:
				targetAlphaOther = 1;
				targetAlphaFocus = 0.25;
				cleanup([]); // jippi
			case 1584:
				FlxTween.tween(camHUD, {alpha: 0}, stepTime(8), {ease: FlxEase.quadIn});
			case 1585:
				playVideo(1);
			case 1632:
				phaseOut(1.2, FlxEase.quadIn);

			case 1648: // fase 2: el castigo
				ensureStage(1);
				if (jonTrail != null) jonTrail.visible = jonTrail.active = false;
				jonFlying = false;
				strumLineDadZoom = 0.9;
				strumLineBfZoom = 1.2;
				for (spr in skySprites()) spr.visible = false;
				if (punishBg != null) punishBg.alpha = 1;
				if (punishTv != null) punishTv.alpha = 1;
				phaseIn(8);
				FlxTween.tween(camHUD, {alpha: 1}, stepTime(8), {ease: FlxEase.quadOut});
			case 1656:
				cleanup(['BG_GOD', 'ANGEL_BG', 'ALO'], true);

			case 2175:
				targetAlphaFocus = targetAlphaOther = 0;
				phaseOut(1.4, FlxEase.quadIn);
			case 2192: // fase 3: la lasana
				ensureStage(2);
				if (punishBg != null) punishBg.alpha = 0;
				if (punishTv != null) punishTv.alpha = 0;
				if (lasagnaBg != null) lasagnaBg.alpha = 1;
				targetAlphaFocus = targetAlphaOther = 1;
				strumLineBfZoom = strumLineDadZoom = -1;
				defaultCamZoom = 0.7;
				phaseIn(8);
			case 2200:
				cleanup(['BG_GOD_GOREFIELD', 'tv_GOD']);

			case 2720:
				targetAlphaFocus = targetAlphaOther = 0;
				phaseOut(1.5, FlxEase.quadOut);
				FlxTween.tween(camHUD, {alpha: 0}, stepTime(15), {ease: FlxEase.quadOut});
			case 2736: // fase 4: Undertale
				ensureStage(3);
				if (lasagnaBg != null) lasagnaBg.alpha = 0;
				if (marco != null) marco.alpha = 1;
				if (bones != null) bones.alpha = 1;
				defaultCamZoom = 0.6;
				phaseIn(30);
				zoomDisabled = true;
				camFollowChars = false;
				camFollow.setPosition(600, 0);
				camGame.zoom = 1.4;
				FlxTween.tween(camGame, {zoom: 0.35}, stepTime(128.6), {ease: FlxEase.quadInOut, onComplete: function(_)
				{
					zoomDisabled = false;
					camFollowChars = true;
					FlxTween.tween(camHUD, {alpha: 1}, stepTime(6), {ease: FlxEase.quadIn});
				}});
				strumLineBfZoom = 0.9;
				strumLineDadZoom = 0.6;
			case 2744:
				cleanup(['BG_LASAGNA_GOD']);
			case 2988:
				targetAlphaFocus = targetAlphaOther = 1;
			case 3120:
				zoomDisabled = true;
				camFollowChars = false;
				camFollow.setPosition(600, 0);
				camGame.zoom = 0.5;
				snapCam();
				targetAlphaFocus = targetAlphaOther = 0.3;
				FlxTween.tween(camGame, {zoom: 0.35}, stepTime(112), {ease: FlxEase.quadInOut, onComplete: function(_)
				{
					zoomDisabled = false;
					camFollowChars = true;
					targetAlphaFocus = targetAlphaOther = 1;
				}});
			case 3504:
				FlxTween.tween(black, {alpha: 1}, stepTime(21), {ease: FlxEase.quadIn, onComplete: function(_)
				{
					strumLineBfZoom = strumLineDadZoom = -1;
				}});
				FlxTween.tween(camHUD, {alpha: 0}, stepTime(24), {ease: FlxEase.quadIn});
			case 3533:
				playVideo(2);
			case 3850:
				camFollowChars = false;
				camFollow.setPosition(-50, -320);

			case 3856: // fase 5: el rayo
				ensureStage(4);
				if (boyfriend.hasAnimation('idle')) boyfriend.playAnim('idle', true);
				if (marco != null) marco.alpha = 0;
				if (bones != null) bones.alpha = 0;
				if (rayo != null) rayo.alpha = 1;
				if (viento != null) viento.alpha = 1;
				forceDefaultCamZoom = true;
				defaultCamZoom = 0.7;
				targetAlphaFocus = targetAlphaOther = 0.2;
				snapCam();
				FlxTween.tween(camHUD, {alpha: 1}, stepTime(4), {ease: FlxEase.quadIn});
				FlxTween.tween(black, {alpha: 0}, stepTime(4), {ease: FlxEase.quadIn});
			case 3864:
				cleanup(['marco_UNDERTALE_GOD', 'BONES_GOD']);
			case 4312:
				fadeOutAndStop(rayo, seconds(0.4));
				fadeOutAndStop(viento, seconds(0.4));
				FlxTween.tween(dad, {y: dad.y + 600}, seconds(0.7), {startDelay: seconds(0.2)});
				FlxTween.tween(boyfriend, {y: boyfriend.y + 240}, seconds(0.7), {startDelay: seconds(0.2)});
			case 4322:
				camFollow.setPosition(0, -320);
			case 4369:
				finishLoadNow(5); // los angeles tienen que existir antes de su "Play Animation" (paso 4868)
				camFollow.setPosition(-50, -320);
				snapCam();
				dad.y = -330 + dad.positionArray[1];
				camGame.zoom = defaultCamZoom = 0.85;
				if (boyfriend.hasAnimation('idle')) boyfriend.playAnim('idle', true);
			case 4376:
				cleanup(['RAYO_DIVISOR', 'viento']);

			case 4868:
				setAngelAlpha(4, 1);
			case 4872:
				setAngelAlpha(5, 1);
			case 4876:
				setAngelAlpha(3, 1);
			case 4880:
				targetAlphaFocus = targetAlphaOther = 0;
				tweenStrumAlpha(play.opponentStrums, 0, stepTime(8), FlxEase.quadOut);
				moveStrumsX(play.playerStrums, -320, stepTime(12));
				camFollow.setPosition(-50, -100);
				defaultCamZoom = 1.6;
				setAngelAlpha(2, 1);
			case 5008:
				targetAlphaFocus = targetAlphaOther = 0.2;
				camFollow.setPosition(-50, -320);
				defaultCamZoom = 0.85;
				tweenStrumAlpha(play.opponentStrums, 1, stepTime(8), FlxEase.quadOut);
				moveStrumsX(play.playerStrums, 320, stepTime(12));
				for (line in ANGEL_LINES)
				{
					var angel:Character = angelOfLine(line);
					if (angel == null) continue;
					var dx:Float = (line == 4 || line == 5) ? -300 : 300;
					FlxTween.tween(angel, {y: angel.y - 1000, x: angel.x + dx}, stepTime(24), {ease: FlxEase.quadInOut, startDelay: seconds(0.08 * line)});
				}
			case 5070:
				FlxTween.tween(camHUD, {alpha: 0}, stepTime(16));
			case 5128:
				camFollow.setPosition(-50, -70);
				defaultCamZoom = 1.5;
			case 5136:
				glueBf = false;
				if (dad != null)
				{
					dad.animation.callback = null;
					dad.visible = false;
				}
			case 5137:
				var bf:Character = boyfriend;
				if (bf != null)
					bf.animation.finishCallback = function(_)
					{
						bf.visible = false;
					};
		}
	}

	function fadeOutAndStop(spr:FlxSprite, time:Float)
	{
		if (spr == null) return;
		FlxTween.tween(spr, {alpha: 0}, time, {onComplete: function(_)
		{
			spr.active = false;
		}});
	}

	/** Una tanda entera ya (sincrono si no habia llegado). */
	function finishLoadNow(index:Int)
	{
		if (loadState[index] == 2) return;
		loader.ensure(keysOf(index));
		finishLoad(index);
	}

	override function destroy()
	{
		if (loader != null) loader.destroy();
		loader = null;
		if (retired != null) for (char in retired) char.destroy();
		retired = null;
		prepared = null;
		angels = null;
		jonTrail = null; // la destruye PlayState con los demas miembros
		#if VIDEOS_ALLOWED
		video = null;
		#end
		super.destroy();
	}
}
