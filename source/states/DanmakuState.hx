package states;

import backend.DanmakuData;
import backend.DanmakuKeys;
import backend.InputFormatter;
import backend.OverworldData;
import backend.OverworldData.OverworldFile;
import backend.OverworldData.OverworldNodeFile;
import flixel.FlxCamera;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.display.FlxPieDial;
import flixel.addons.display.FlxPieDial.FlxPieDialShape;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.input.keyboard.FlxKey;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxAxes;
import objects.HoldToSkip;
import objects.danmaku.DmBullet;
import objects.danmaku.DmEnemy;
import objects.danmaku.DmLaser;
import objects.danmaku.DmPattern;
import objects.danmaku.DmPattern.DmEngine;
import objects.danmaku.DmPlayer;
import objects.danmaku.DmSprite;
import objects.danmaku.DmSprite.DmTarget;
import openfl.display.BlendMode;

typedef DmLine =
{
	var boss:Bool;
	var face:String;
	var text:String;
}

/** Un jefe que acompana al principal en una fase (`partners`): le sigue con su desplazamiento y su vida es la del principal. */
typedef DmPartner =
{
	var sprite:DmTarget;
	var dx:Float;
	var dy:Float;
	var spin:Float;
	var turn:Float;
	var engines:Array<DmEngine>;
}

/** Un enemigo por salir. `warned`: ya se ha avisado de que sube desde abajo. */
typedef DmSpawn =
{
	var at:Float;
	var wave:Dynamic;
	var x:Float;
	var y:Float;
	var warned:Bool;
}

/**
 * El danmaku de los castillos: un nivel corto de balas con Reimu o Marisa (DanmakuSelectState), sus oleadas, un dialogo y un jefe. Desde
 * el 19/12/2026 (decision del usuario) las jugables, los enemigos, los jefes, los patrones y los fondos son los de Touhou Tales of
 * Danmaku (Nyux, MIT; docs/CREDITS.md). La primera vez que se entra a un castillo con `danmaku` en su nodo hay que ganarlo antes de su
 * cancion; despues se puede jugar siempre desde Extras (ExtrasState).
 *
 * Pantalla interna de 640x360 escalada x2 (pixel art): el marco y el panel en `camBack`, el campo de 320x352 en
 * `camField` (recorta lo que se sale) y los textos a resolucion completa en `camHUD`.
 * Datos de cada nivel: data/danmaku/<id>.json (backend/DanmakuData.hx). Arte y patrones: tools/build_danmaku.py. Las piezas (balas,
 * patrones, enemigos y jugables), en objects/danmaku/.
 */
class DanmakuState extends MusicBeatState
{
	public static inline final FIELD_W:Int = 320;
	public static inline final FIELD_H:Int = 352;
	static inline final FIELD_X:Int = 8; // posicion del campo en la pantalla de 640x360
	static inline final FIELD_Y:Int = 4;
	static inline final K:Float = DmPlayer.K; // de los pixeles de ToD a los nuestros
	static inline final MAX_BULLETS:Int = 1500;

	static inline final GRAZE_RADIUS:Float = 14;
	static inline final HITBOX_RADIUS:Float = 1; // ToD: PLAYER.HITBOX_RADIUS (choca si la distancia <= 1 + radio de la bala)
	static inline final DEATHBOMB_TIME:Float = 0.15; // margen tras el golpe para salvarse con una bomba (deathbomb)
	static inline final COLLECT_LINE:Float = 90; // por encima de esta altura los objetos van solos hacia ella
	static inline final MAX_POWER:Float = DmPlayer.MAX_POWER;
	static inline final MAX_LIVES:Int = 5;
	static inline final START_LIVES:Int = 3;
	static inline final START_BOMBS:Int = 3;
	// objetos, los de ToD: poder y puntos (pequenos y grandes), bomba y vida
	static inline final ITEM_POWER:Int = 0;
	static inline final ITEM_POINT:Int = 1;
	static inline final ITEM_BIG_POWER:Int = 2;
	static inline final ITEM_BIG_POINT:Int = 3;
	static inline final ITEM_BOMB:Int = 4;
	static inline final ITEM_LIFE:Int = 5;
	static final ITEM_NAMES:Array<String> = ['powermini', 'pointmini', 'power', 'point', 'bomb', 'life'];
	static inline final POWER_SMALL:Float = 0.05; // ToD: 0,02 y 0,2 (aqui hay menos enemigos por nivel)
	static inline final POWER_BIG:Float = 0.25;
	static inline final DEATH_POWER:Float = 0.5; // lo que cuesta morir (se suelta en objetos que se pueden recoger)
	static inline final ITEM_FALL:Float = 48; // caen despacio y a velocidad fija (ToD: 40)
	static inline final ITEM_GRAVITY:Float = 220; // mientras salen lanzados hacia arriba (ToD: LAUNCH_GRAVITY)
	// mandragoras (ShockwaveBullet.ts) y avisos de lo que sube desde abajo (EnemyManager.ts)
	static inline final RING_RADIUS:Float = 162.5; // 130 de ToD
	static inline final RING_GROW:Float = 0.7;
	static inline final RING_TIME:Float = 0.8;
	static inline final WARNING_TIME:Float = 1.5;
	// Fantasy Seal (Reimu): los sellos crecen, giran alrededor de ella y salen de uno en uno a por lo que haya mas cerca
	static inline final SEALS:Int = 12;
	static inline final SEAL_ORBIT:Float = 1.3;
	static inline final SEAL_EVERY:Float = 0.22;
	static inline final SEAL_RADIUS:Float = 37.5;
	static inline final SEAL_SPEED:Float = 420;
	static inline final SEAL_DAMAGE:Float = 20;
	static inline final SEAL_REACH:Float = 24; // borra las balas a esa distancia
	// Master Spark (Marisa): 4 s de rayo que la frena
	static inline final SPARK_TIME:Float = 4;
	static inline final SPARK_HALF:Float = 72.5;
	static inline final SPARK_DPS:Float = 50;
	static inline final SPARK_SLOW:Float = 0.3;
	static inline final SPARK_MARGIN:Int = 40; // lo que sobresale el brillo en masterspark.png

	// interfaz con el diseno de Touhou Tales of Danmaku (tools/ports/tales_of_danmaku.py): Sburbits para los rotulos y
	// Press Start 2P para las cifras; nitidas a multiplos de 16 y de 8 (32 y 16 = cada pixel de la fuente a 2 de pantalla)
	static inline final FONT_LABEL:String = 'sburbits.ttf';
	static inline final FONT_VALUE:String = 'PressStart2P-Regular.ttf';
	static inline final GOLD:FlxColor = 0xFFFFD700;
	// paleta con significado de la guia de estilo (`.claude/maquetas-ux-danmaku/ux-01-guia-de-estilo.png`, `docs/AUDITORIA_UX_DANMAKU.md` 5.2), 22/12/2026, bloque 3
	static inline final PAL_RECORD:FlxColor = 0xFFFFF200; // solo Hi-Score
	static inline final PAL_LIFE:FlxColor = 0xFFD561FF;
	static inline final PAL_BOMB:FlxColor = 0xFF82FF58;
	static inline final PAL_POWER:FlxColor = 0xFFFF5050; // poder y peligro (antes FF3838)
	static inline final PAL_POINT:FlxColor = 0xFF7C8CFF; // puntos (antes 4854FF: 3,2 : 1; ahora 5,7 : 1)
	static inline final PAL_BOSS:FlxColor = 0xFF9CEBFF; // jefa y bono conseguido
	static inline final PAL_CLOCK:FlxColor = 0xFFFF4040; // reloj en peligro, tramo de la carta, LAST LIFE
	static inline final PAL_EVENT:FlxColor = 0xFFFF4838; // STAGE CLEAR, NEW HI SCORE
	static inline final PAL_SECOND:FlxColor = 0xFFB4B4D2; // texto secundario (antes C8C8DC, B8B8B8, C8C8C8, AAAABE...)
	static inline final PAL_LABEL:FlxColor = 0xFF8C8CAA; // rotulos y letra pequena
	static inline final PAL_OFF:FlxColor = 0xFF8A8A8A; // inactivo (antes 888888 y 9A9A9A)
	static inline final PAL_BONUS:FlxColor = 0xFFFFE066;
	static inline final PAL_HISTORY:FlxColor = 0xFFB4DCFF;
	// fondo de las cartas de hechizo (SpellcardBackground.ts de ToD)
	static inline final SPELL_FADE:Float = 1.8;
	static inline final SPELL_ROT_1:Float = 0.22; // rad/s
	static inline final SPELL_ROT_2:Float = -0.38;
	static inline final SPELL_FLASH_DECAY:Float = 3.0;
	static inline final SPELL_DIM:FlxColor = 0xFFB8B8B8; // el dibujo tal cual, algo mas oscuro para que se lean las balas

	// arranques de depuracion (Main: -danmaku <nivel> [-dm-god] [-dm-bot] [-dm-attack <n>] [-dm-from <s>] [-dm-power <p>] [-dm-bomb <s>])
	public static var godMode:Bool = false;
	public static var debugFocus:Bool = false; // Main -dm-focus (solo debug): FOCUS siempre puesto, para capturar la hitbox sin teclado
	public static var bot:Bool = false;
	public static var startAttackIndex:Int = -1;
	public static var startAt:Float = 0;
	public static var startPower:Float = -1; // -1: el del nivel
	public static var bombAt:Float = -1;
	#if debug
	/** `-dm-dim <0-0,5>` (solo debug): el «Danmaku Background Dim» de esta ejecucion, sin tocar las opciones del usuario. -1: el de las opciones. */
	public static var debugDim:Float = -1;
	#end
	var dimVeil:FlxSprite = null;
	public static var debugMenu:String = null; // Main -dm-menu (solo debug): 'pause', 'over' o 'clear'
	public static var debugMenuAt:Float = 0;
	/** Arranque directo (Main -danmaku): no apunta nada en la partida (ni visto, ni vencido, ni record). */
	public static var noSave:Bool = false;
	/** Solo debug: `-dm-lock <s>` y `-dm-count <s>` alargan el bloqueo de entrada y la cuenta atras para poder capturarlos (-1 = lo normal). */
	public static var debugLock:Float = -1;
	public static var debugCount:Float = -1;
	/** Solo debug (bloque 2, 22/12/2026): `-dm-lives <n>` empieza con n vidas de reserva, `-dm-die <s>` pierde una vida a ese segundo, `-dm-help-seen` da por vistas las ayudas de la primera vez. */
	public static var debugLives:Int = -1;
	public static var debugDie:Float = -1;
	public static var debugHelpSeen:Bool = false;
	/** Solo debug: `-dm-skip <s>` salta el dialogo de la jefa a esos segundos de empezar (la ruta de `skipTalk`; mantener ESPACIO no se puede simular). */
	public static var debugSkip:Float = -1;
	var debugSkipClock:Float = 0;

	var levelId:String;
	var fromMap:Bool;
	var who:String;
	var outfit:String;
	var data:Dynamic;

	var camBack:FlxCamera;
	var camField:FlxCamera;
	var camHUD:FlxCamera;
	var atlas:FlxAtlasFrames;

	// campo
	var fieldBg:FlxBackdrop;
	var boss:DmTarget;
	var enemies:FlxTypedGroup<DmEnemy>;
	var items:FlxTypedGroup<DmItem>;
	var bullets:FlxTypedGroup<DmBullet>;
	var rings:FlxTypedGroup<DmRing>;
	var seals:FlxTypedGroup<DmSeal>;
	var booms:FlxTypedGroup<FlxSprite>;
	var warnings:FlxTypedGroup<DmSprite>;
	var beam:FlxSprite;
	var chargeFx:FlxSprite; // efectos del jefe de ToD: carga y golpe
	var hurtFx:FlxSprite;
	var effects:FlxTypedGroup<FlxSprite>;
	var player:DmPlayer;
	/** Las sombras de Rumia: no hacen dano y tapan las balas (BulletManager.ts las pinta encima). */
	var veils:FlxTypedGroup<DmBullet>;
	/** Los laseres (CircleLaserBullet y la nana de Mystia). */
	var lasers:FlxTypedGroup<DmLaser>;
	/** El fuego de las balas de canon al estallar. */
	var fires:FlxTypedGroup<FlxSprite>;
	/** Los jefes que acompanan en la fase (castillos 7, 8, 11, 12 y 14). */
	var partnerSprites:Array<DmTarget> = [];
	var partners:Array<DmPartner> = [];
	/** El jefe de cada fase si cambia (`boss` de la fase: el desfile del castillo 14); '' = el del nivel. */
	var bossLook:String = '';
	/**
	 * La oscuridad de Rumia (`veil` de la fase, Rumia.ts fase 4): un disco que crece desde ella y lo tapa todo menos alrededor de los
	 * faroles que van cayendo y de ella misma. Se pinta a baja resolucion (DARK_CELL pixeles por celda) y se estira suavizado.
	 */
	var dark:FlxSprite;
	var veil:Dynamic = null;
	var darkR:Float = 0;
	var darkX:Float = 0;
	var darkY:Float = 0;
	var lanternTimer:Float = 0;
	var riseTimer:Float = 0;
	static inline final DARK_CELL:Int = 4;
	static inline final DARK_ALPHA:Float = 0.93;
	static inline final LANTERN_LIGHT:Float = 45; // radio de luz de cada farol (pixeles de ToD)
	static inline final PLAYER_LIGHT:Float = 20;
	/** El viento del nivel (`wind`: la ventisca de ToD): empuja a un lado y al otro, con copos. */
	var windForce:Float = 0;
	var windPeriod:Float = 8;
	var flakes:Array<FlxSprite> = [];
	/** Fases que cambian de patrones cada poco (`cycle`, como los estados de Meiling en ToD). */
	var cycleSets:Array<Dynamic> = [];
	var cycleIndex:Int = 0;
	var cycleTimer:Float = 0;
	/** El jefe embistiendo (`move: charge`): 0 va hacia ella, 1 espera tras disparar. */
	var chargeState:Int = 0;
	var chargeTimer:Float = 0;
	var chargeX:Float = 0;
	var chargeY:Float = 0;
	var moveSide:Int = 1;
	var moveStop:Int = 0;
	var ellipseAngle:Float = 0;
	// barra de la jefa a la TH11 (bloque 6, 22/12/2026): ver buildBossBar y updateBossBar
	var barBack:FlxSprite;
	var barSegs:Array<FlxSprite> = [];
	var bossStars:Array<FlxSprite> = [];
	var timerBig:FlxText;
	var timerSmall:FlxText;
	var musicText:FlxText;
	var bossMusicOn:Bool = false;
	var spellBg1:FlxSprite;
	var spellBg2:FlxSprite;
	var spellVignette:FlxSprite;
	var spellFlash:FlxSprite;
	var spellBgAlpha:Float = 0;
	var spellBgFade:Int = 0; // 1 aparece, -1 se va
	var spellFlashAlpha:Float = 0;

	// estado de la partida
	var lives:Int = START_LIVES;
	var bombs:Int = START_BOMBS;
	var score:Float = 0;
	var hiScore:Float = 0;
	var graze:Int = 0;
	var points:Int = 0;
	var invuln:Float = 0;
	var dying:Float = 0; // > 0: ha recibido el golpe y aun puede salvarse con una bomba
	var bombTime:Float = -1; // segundos que lleva la bomba; -1 = ninguna
	var sparkSound:FlxSound;
	var deaths:Int = 0;
	var bombsUsed:Int = 0;
	var bulletSoundTimer:Float = 0;
	var bulletCount:Int = 0;
	var bubbleCount:Int = 0;
	var grazeSoundTimer:Float = 0;
	var damageSoundTimer:Float = 0;

	var phase:String = 'waves'; // waves, enter, talk, attack, break, dying, leave, clear, over
	var stageTime:Float = 0;
	/** El minijefe (`midboss` del nivel): sale a su segundo, las oleadas se paran mientras dura y despues siguen (EnemyManager.ts). */
	var midboss:Dynamic = null;
	var midAt:Float = -1;
	var mid:Bool = false;
	/** Cerca de los copos gigantes y de las mariposas de hielo se va mas lento (Player.freeze de ToD). */
	var frozenTime:Float = 0;
	static inline final FREEZE_TIME:Float = 0.12;
	static inline final FREEZE_SLOW:Float = 0.32;
	var spawns:Array<DmSpawn> = [];
	var bossAt:Float = 0;
	var patternClock:Float = 0; // lo que falta por repartir en pasos de 1/60 (DmEngine.STEP)

	static inline final BOSS_Y:Float = 75; // 60 de ToD
	var bossFromX:Float = 0;
	var bossFromY:Float = 0;
	var bossToX:Float = FIELD_W / 2;
	var bossToY:Float = BOSS_Y;
	var bossMoveTime:Float = 0;
	var bossMoveLength:Float = 0;
	var bossMoveTimer:Float = 0;
	var phaseTimer:Float = 0;

	var attacks:Array<Dynamic> = [];
	var attackIndex:Int = -1;
	var attack:Dynamic;
	var attackTime:Float = 0;
	var attackLimit:Float = 30;
	var engines:Array<DmEngine> = [];
	var isSpell:Bool = false;
	var captured:Bool = true;
	/** Cartas capturadas en esta partida y las que tiene el nivel (tabla de STAGE CLEAR). */
	var runCaptured:Int = 0;
	var cardTotal:Int = 0;
	/** «History n / m» bajo el bono de la carta (capturas / intentos de siempre). */
	var historyText:FlxText;

	// ---- bloque 2 de la auditoria de UX (22/12/2026): placa de la carta, muescas, LAST LIFE, aro de la invulnerabilidad, ayudas de la primera vez y saltar el dialogo
	var spellPlate:FlxSprite;
	var barNotches:Array<FlxSprite> = [];
	var barFlash:FlxSprite;
	var spellTag:FlxText;
	var spellTagTime:Float = -1; // segundos desde que salio el aviso «SPELL CARD»; -1 = no se ve
	var barEdgeX:Float = 0; // donde acaba el tramo de la carta (y empieza el ataque normal) en la barra actual
	var tagEdgeX:Float = 0;
	var lastLifeText:FlxText;
	var lastLifeFrame:Array<FlxSprite> = [];
	var invulnRing:Bool = false; // la invulnerabilidad es la de despues de morir: al acabar sale el aro
	var endRing:FlxPieDial = null;
	var endRingTime:Float = -1;
	var helpParts:Array<FlxSprite> = []; // la linea de la tarjeta de entrada (primera vez)
	var helpAlphas:Array<Float> = [];
	var helpLine1:FlxText;
	var helpLine2:FlxText;
	var helpTime:Float = -1;
	var hintParts:Array<FlxSprite> = []; // la pista del primer golpe
	var hintAlphas:Array<Float> = [];
	var hintLine1:FlxText;
	var hintLine2:FlxText;
	var hintTime:Float = -1;
	var hintShown:Bool = false;
	var usedFocus:Bool = false;
	var skipHold:HoldToSkip = null;
	/** STAGE CLEAR: la puntuacion antes del bono y si el tiempo es el mejor del nivel. */
	var clearStageScore:Float = 0;
	var clearBestTime:Bool = false;
	var spellBonus:Float = 0;
	var lastTick:Int = -1;

	// dialogo
	static inline final TALK_SPEED:Float = 35; // letras por segundo
	static inline final TALK_PLAYER_Y:Float = 236; // mientras hablan sube hasta aqui, por encima del cuadro
	var talkLines:Array<DmLine> = [];
	var talkIndex:Int = -1;
	var talkShown:Float = 0;
	var talkWait:Float = 0;
	var talkParts:Array<FlxSprite> = [];
	var talkBar:FlxSprite;
	var talkFace:FlxSprite;
	var talkName:FlxText;
	var talkText:FlxText;
	var talkArrow:FlxSprite;

	// HUD
	var scoreText:FlxText;
	var hiText:FlxText;
	var powerText:FlxText;
	var grazeText:FlxText;
	var pointText:FlxText;
	var lifeGems:Array<FlxSprite> = [];
	var bombGems:Array<FlxSprite> = [];
	var bossName:FlxText;
	var spellText:FlxText; // el nombre de la carta, pequeno arriba a la derecha
	var spellBig:FlxText; // el mismo, grande en el centro al declararla
	var bonusText:FlxText;
	var centerBand:FlxSprite;
	var centerLine:FlxSprite;
	var centerLabel:FlxText;
	var centerText:FlxText;
	var subText:FlxText;
	var centerParts:Array<FlxSprite> = [];
	var centerAlphas:Array<Float> = [];

	/** Victoria: segundos desde que salen los resultados (ella sube y se va); -1 = no ha empezado. */
	var outroTime:Float = -1;
	/** STAGE CLEAR: lo que parpadea («ENTER Continue») y el relleno de la barra de tiempo. */
	var clearBlink:Array<FlxText> = [];
	var clearBarFill:FlxSprite = null;
	var outroFading:Bool = false;

	// menus (pausa y game over; la victoria no tiene menu)
	var paused:Bool = false;
	var menuMode:String = null;
	var menuParts:Array<FlxSprite> = []; // piezas del menu abierto (se crean al abrirlo y se destruyen al cerrarlo)
	var menuBase:Array<Array<Float>> = []; // x, y y alfa de cada pieza cuando ha terminado de entrar
	/** La frase y el nombre pequeno de cada opcion del menu abierto (dibujos de `pause/th11` y `pause/th11_danmaku`). */
	var menuLines:Array<FlxSprite> = [];
	var menuSubs:Array<FlxSprite> = [];
	var menuLineX:Array<Float> = [];
	var menuLineY:Array<Float> = [];
	/** La banda de la opcion elegida y su lugar en `menuParts`. */
	var menuCursor:FlxSprite = null;
	var menuCursorAt:Int = -1;
	var menuTime:Float = 0; // segundos desde que se abrio
	var menuClosing:Float = -1; // segundos desde que empezo a cerrarse; -1 = no se esta cerrando
	var menuAfter:Void->Void = null; // lo que se hace al terminar de cerrarse
	var clearParts:Array<FlxSprite> = []; // rotulo STAGE CLEAR y su tarjeta de resultados
	var clearBase:Array<Array<Float>> = [];
	var clearTitle:FlxText;
	var clearLeaving:Float = -1;
	var menuOptions:Array<String> = [];
	/** Las opciones que no existen aqui (CONTINUE y SAVE REPLAY del game over) salen apagadas y no se pueden elegir. */
	var menuEnabled:Array<Bool> = [];
	var menuSel:Int = 0;
	/** El bono de fin de nivel (STAGE CLEAR): ver `clearBonusFor`. */
	var clearBonus:Float = 0;
	var leaving:Bool = false;

	public function new(levelId:String, fromMap:Bool = false, ?who:String, ?outfit:String)
	{
		super();
		this.levelId = levelId;
		this.fromMap = fromMap;
		this.who = who != null ? who : DanmakuData.lastCharacter();
		this.outfit = outfit != null ? outfit : DanmakuData.lastOutfit(this.who);
	}

	override function create()
	{
		persistentUpdate = true;
		// el campo llega a la esquina de arriba: el contador de FPS taparia el tiempo (vuelve en destroy)
		if (Main.fpsVar != null) Main.fpsVar.visible = false;
		data = DanmakuData.load(levelId);
		if (data != null && !noSave) DanmakuData.markSeen(levelId);
		hiScore = DanmakuData.hiScore(levelId);
		if (data != null)
		{
			DanmakuData.recordTry(levelId);
			cardTotal = DanmakuData.cardNames(levelId).length;
		}

		// camaras propias: MusicBeatState.create() pondria su PsychCamera encima (reset) si no se lo impidiera esto
		_psychCameraInitialized = true;
		camBack = new FlxCamera(0, 0, 640, 360, 2);
		camBack.bgColor = FlxColor.BLACK;
		camBack.pixelPerfectRender = true;
		camField = new FlxCamera(FIELD_X * 2, FIELD_Y * 2, FIELD_W, FIELD_H, 2);
		camField.bgColor = FlxColor.BLACK;
		camField.pixelPerfectRender = true;
		camHUD = new FlxCamera();
		camHUD.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.reset(camBack);
		FlxG.cameras.add(camField, false);
		FlxG.cameras.add(camHUD, false);

		atlas = Paths.getSparrowAtlas('danmaku/sprites');
		var frame:FlxSprite = new FlxSprite().loadGraphic(Paths.image(data == null ? 'danmaku/frame' : 'danmaku/frames/$levelId'));
		frame.antialiasing = false;
		frame.cameras = [camBack];
		add(frame);

		if (data == null)
		{
			// sin datos no hay partida: aviso y salida
			centerText = hudText(0, 330, 1280, 'Danmaku "$levelId" has no data (data/danmaku/$levelId.json)', 24, FlxColor.WHITE, CENTER, 'vcr.ttf', 1);
			super.create();
			new FlxTimer().start(2.5, function(_) finish());
			leaving = true;
			return;
		}

		buildField();
		buildHUD();
		buildTalk();
		loadWaves();
		attacks = DanmakuData.list(data, 'phases');

		// el poder de salida del nivel (`power`: 1 en los primeros castillos y mas en los ultimos) y la red de seguridad
		player.power = DanmakuData.num(data, 'power', 1);
		lives = START_LIVES; // sin vidas extra al reintentar (decision del usuario, 22/12/2026): siempre las de serie
		#if debug
		if (debugLives >= 0) lives = debugLives;
		if (startPower >= 0) player.power = startPower;
		if (startAt > 0)
		{
			stageTime = startAt;
			spawns = [for (s in spawns) if (s.at >= startAt) s];
		}
		if (startAttackIndex > -1)
		{
			spawns = [];
			talkLines = [];
			bossAt = 0.5;
		}
		#end

		super.create();

		// primero la musica del nivel; al entrar la jefa, la suya (bossEnter)
		FlxG.sound.playMusic(Paths.music(DanmakuData.str(data, 'music', 'freakyMenu')), 0.8);
		showCenter(DanmakuData.str(data, 'place', ''), DanmakuData.str(data, 'intro', ''), 2.2, DanmakuData.str(data, 'castle', '').toUpperCase());
		#if debug
		if (debugHelpSeen)
		{
			DanmakuData.markHelp('entry');
			DanmakuData.markHelp('hit');
		}
		#end
		// la primera vez que se juega cualquier danmaku: una linea de ayuda bajo la tarjeta de entrada (se guarda y no vuelve a salir)
		if (!DanmakuData.helpSeen('entry'))
		{
			DanmakuData.markHelp('entry');
			showEntryHelp();
		}

		#if DISCORD_ALLOWED
		DiscordClient.changePresence('Castle danmaku', DanmakuData.str(data, 'place', levelId));
		#end
	}

	/** Las oleadas, enemigo a enemigo y por orden: `x` va de su primer valor al segundo a lo largo de la oleada e `y` los alterna. */
	function loadWaves()
	{
		for (w in DanmakuData.list(data, 'waves'))
		{
			var count:Int = Std.int(DanmakuData.num(w, 'count', 1));
			var xs:Array<Dynamic> = DanmakuData.list(w, 'x');
			var ys:Array<Dynamic> = DanmakuData.list(w, 'y');
			var from:Float = xs.length > 0 ? xs[0] : 128;
			var to:Float = xs.length > 1 ? xs[1] : from;
			for (i in 0...count)
				spawns.push({
					at: DanmakuData.num(w, 'at', 0) + DanmakuData.num(w, 'gap', 0.5) * i,
					wave: w,
					x: count > 1 ? from + (to - from) * i / (count - 1) : from,
					y: ys.length > 0 ? ys[i % ys.length] : DanmakuData.num(w, 'y', -16),
					warned: false
				});
		}
		spawns.sort(function(a, b) return a.at < b.at ? -1 : (a.at > b.at ? 1 : 0));
		bossAt = DanmakuData.num(data, 'bossAt', spawns.length > 0 ? spawns[spawns.length - 1].at + 6 : 1);

		for (l in DanmakuData.list(Reflect.field(data, 'dialogue'), who))
		{
			var isBoss:Bool = DanmakuData.str(l, 'who', 'boss') == 'boss';
			talkLines.push({boss: isBoss, face: DanmakuData.str(l, 'face', isBoss ? '' : 'neutral'), text: DanmakuData.str(l, 'text', '')});
		}
	}

	// ------------------------------------------------------------------------------------------- construccion
	function bossFx(image:String, size:Int, count:Int, fps:Float):FlxSprite
	{
		var fx:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/effects/' + image), true, size, size);
		fx.animation.add('play', [for (i in 0...count) i], Std.int(Math.round(fps)), false);
		fx.animation.finishCallback = function(_) fx.visible = false;
		fx.antialiasing = false;
		fx.visible = false;
		addToField(fx);
		return fx;
	}

	function playFx(fx:FlxSprite)
	{
		fx.visible = true;
		fx.animation.play('play', true);
		fx.setPosition(boss.cx - fx.width / 2, boss.cy - fx.height / 2);
	}

	function bossColor():FlxColor
	{
		var c:Null<FlxColor> = FlxColor.fromString(DanmakuData.str(mid ? midboss : data, 'color', DanmakuData.str(data, 'color', '#FF78C8')));
		return c == null ? FlxColor.PINK : c;
	}

	/** Un grupo del campo. Casi todos se mueven a mano (`active` = false). */
	function fieldGroup<T:flixel.FlxBasic>(active:Bool = false):FlxTypedGroup<T>
	{
		var group:FlxTypedGroup<T> = new FlxTypedGroup<T>();
		group.cameras = [camField];
		group.active = active;
		add(group);
		return group;
	}

	function addToField(spr:FlxSprite)
	{
		spr.cameras = [camField];
		add(spr);
	}

	function buildField()
	{
		fieldBg = new FlxBackdrop(Paths.image('danmaku/fields/$levelId'), FlxAxes.Y);
		fieldBg.velocity.y = 20;
		fieldBg.antialiasing = false;
		addToField(fieldBg);
		var wind:Dynamic = Reflect.field(data, 'wind');
		if (wind != null)
		{
			windForce = DanmakuData.num(wind, 'force', 40);
			windPeriod = DanmakuData.num(wind, 'period', 8);
			for (i in 0...Std.int(DanmakuData.num(wind, 'flakes', 36)))
			{
				var f:FlxSprite = new FlxSprite(FlxG.random.float(0, FIELD_W), FlxG.random.float(0, FIELD_H)).makeGraphic(2, 2, FlxColor.WHITE);
				f.alpha = FlxG.random.float(0.35, 0.8);
				f.health = FlxG.random.float(30, 70); // lo que cae por segundo
				f.moves = false;
				flakes.push(f);
				addToField(f);
			}
		}

		// cartas de hechizo: la imagen gira en dos capas en sentidos contrarios, con vineta y un destello al declararla
		var size:Int = Math.ceil(Math.sqrt(FIELD_W * FIELD_W + FIELD_H * FIELD_H) * 1.15);
		spellBg1 = spellLayer('danmaku/spells/$levelId', size);
		spellBg2 = spellLayer('danmaku/spells/$levelId', size);
		spellVignette = new FlxSprite().loadGraphic(Paths.image('danmaku/spell_vignette'));
		spellVignette.antialiasing = false;
		spellVignette.visible = false;
		addToField(spellVignette);
		// «Danmaku Background Dim» (Opciones > Visuals, 22/12/2026): un velo negro sobre el fondo y las capas de las cartas, **por debajo** de las balas, la jugable, la jefa y el HUD
		var dim:Float = ClientPrefs.data.danmakuDim;
		#if debug
		if (debugDim >= 0) dim = debugDim;
		#end
		if (dim > 0)
		{
			dimVeil = new FlxSprite().makeGraphic(FIELD_W, FIELD_H, FlxColor.BLACK);
			dimVeil.alpha = Math.min(0.5, dim);
			addToField(dimVeil);
		}
		spellFlash = new FlxSprite().makeGraphic(FIELD_W, FIELD_H, FlxColor.WHITE);
		spellFlash.visible = false;
		addToField(spellFlash);

		items = fieldGroup();
		player = new DmPlayer(atlas, who, outfit);
		player.x = FIELD_W / 2;
		player.y = FIELD_H - 50;
		player.shots.cameras = [camField];
		add(player.shots);
		enemies = fieldGroup();

		var id:String = DanmakuData.str(data, 'boss', levelId);
		boss = new DmTarget(atlas);
		boss.animation.addByPrefix('idle', 'boss_${id}_', 8, true);
		boss.animation.addByPrefix('move', 'bossmove_${id}_', 8, true);
		midboss = Reflect.field(data, 'midboss');
		if (midboss != null)
		{
			var midId:String = DanmakuData.str(midboss, 'boss', id);
			boss.animation.addByPrefix('mid_idle', 'boss_${midId}_', 8, true);
			boss.animation.addByPrefix('mid_move', 'bossmove_${midId}_', 8, true);
			midAt = DanmakuData.num(midboss, 'at', -1);
		}
		// el desfile: cada fase puede traer otro jefe (sus animaciones, cargadas ya)
		for (ph in DanmakuData.list(data, 'phases'))
		{
			var look:String = DanmakuData.str(ph, 'boss', '');
			if (look == '' || boss.animation.getByName('idle_' + look) != null) continue;
			boss.animation.addByPrefix('idle_' + look, 'boss_${look}_', 8, true);
			boss.animation.addByPrefix('move_' + look, 'bossmove_${look}_', 8, true);
		}
		boss.animation.play('idle');
		boss.updateHitbox();
		boss.cx = FIELD_W / 2;
		boss.cy = -40;
		boss.open = boss.visible = false;
		addToField(boss);
		for (i in 0...3)
		{
			var t:DmTarget = new DmTarget(atlas);
			t.frameTo('spark');
			t.open = t.visible = false;
			partnerSprites.push(t);
			addToField(t);
		}
		chargeFx = bossFx('bosscharge', 64, 9, 1 / 0.07);
		hurtFx = bossFx('bosshurt', 48, 7, 1 / 0.08);

		rings = fieldGroup();
		for (orb in player.options) addToField(orb);
		addToField(player.body);
		addToField(player.ring);
		bullets = fieldGroup();
		lasers = fieldGroup();
		veils = fieldGroup();
		dark = new FlxSprite().makeGraphic(Std.int(FIELD_W / DARK_CELL), Std.int(FIELD_H / DARK_CELL), FlxColor.TRANSPARENT, true);
		dark.origin.set(0, 0);
		dark.scale.set(DARK_CELL, DARK_CELL);
		dark.antialiasing = true;
		dark.visible = false;
		addToField(dark);
		seals = fieldGroup();
		beam = new FlxSprite().loadGraphic(Paths.image('danmaku/masterspark'));
		beam.blend = BlendMode.ADD;
		beam.visible = false;
		addToField(beam);
		booms = fieldGroup(true);
		fires = fieldGroup(true);
		effects = fieldGroup(true);
		warnings = fieldGroup();
		addToField(player.hitbox); // por encima de las balas, como en el genero

		player.place(0);
	}

	function spellLayer(image:String, size:Int):FlxSprite
	{
		var s:FlxSprite = new FlxSprite().loadGraphic(Paths.image(image));
		s.antialiasing = false;
		s.setGraphicSize(size, size);
		s.updateHitbox();
		s.setPosition((FIELD_W - s.width) / 2, (FIELD_H - s.height) / 2);
		s.color = SPELL_DIM;
		s.visible = false;
		addToField(s);
		return s;
	}

	function hudText(x:Float, y:Float, w:Float, text:String, size:Int, color:FlxColor, ?align:FlxTextAlign, ?font:String, border:Int = 2):FlxText
	{
		var t:FlxText = new FlxText(x, y, w, text, size);
		t.setFormat(Paths.font(font == null ? FONT_LABEL : font), size, color, align == null ? FlxTextAlign.LEFT : align, FlxTextBorderStyle.OUTLINE, 0xFF000000);
		t.borderSize = border;
		t.antialiasing = false;
		t.cameras = [camHUD];
		add(t);
		return t;
	}

	/** Las cinco filas de la leyenda del panel (Move, Shoot, Bomb, Focus, Pause) y la linea dorada «Next line» del dialogo. */
	var legendValues:Array<FlxText> = [];
	var nextLineText:FlxText;
	var legendKey:String = '';

	/**
	 * La leyenda del panel dice lo que funciona **ahora**: con el dispositivo que se usó por última vez (teclado o mando) y, en el diálogo, sin la tecla que ahí pasa
	 * la línea en vez de pausar (ENTER; con mando, START: se pausa con SELECT o manteniendo START). Solo se reescribe cuando cambia el dispositivo o la fase.
	 */
	function refreshLegend()
	{
		var talk:Bool = phase == 'talk';
		var key:String = (DanmakuKeys.pad() ? 'pad' : 'key') + (talk ? '-talk' : '');
		if (key == legendKey) return;
		legendKey = key;
		var focus:String = DanmakuKeys.names('dm_focus');
		if ((focus.length + 9) * 16 <= 440) focus += ' (HITBOX)'; // con nombres largos de mando no cabe y saltaria de linea
		var values:Array<String> = [
			DanmakuKeys.move(),
			DanmakuKeys.names('dm_shoot'),
			DanmakuKeys.names('dm_bomb'),
			focus,
			DanmakuKeys.pause(talk)
		];
		for (i in 0...legendValues.length) legendValues[i].text = values[i];
		nextLineText.visible = talk;
		if (talk) nextLineText.text = 'Next line: ' + DanmakuKeys.nextLine();
	}

	function buildHUD()
	{
		// panel de la derecha como el de ToD: rotulos de colores en Sburbits a la izquierda y cifras en Press Start 2P
		// a la derecha; vidas y bombas con sus gemas
		var left:Float = (FIELD_X + FIELD_W) * 2 + 34;
		var right:Float = 1252;
		var mid:Float = ((FIELD_X + FIELD_W) * 2 + 1280) / 2;
		hudText(mid - 300, 26, 600, DanmakuData.str(data, 'castle', '').toUpperCase(), 48, GOLD, CENTER);
		hudText(mid - 300, 82, 600, DanmakuData.str(data, 'place', ''), 32, PAL_SECOND, CENTER);

		var rows:Array<Array<Dynamic>> = [
			['Hi-Score', PAL_RECORD, 146], ['Score', PAL_SECOND, 182], ['Life', PAL_LIFE, 236], ['Bomb', PAL_BOMB, 272],
			['Power', PAL_POWER, 326], ['Point', PAL_POINT, 362], ['Graze', PAL_SECOND, 398]
		];
		for (r in rows) hudText(left, r[2], 200, r[0], 32, r[1]);
		hiText = valueText(right, 146);
		scoreText = valueText(right, 182);
		powerText = valueText(right, 326);
		pointText = valueText(right, 362);
		grazeText = valueText(right, 398);
		for (i in 0...MAX_LIVES)
		{
			lifeGems.push(gem('life', left + 120 + i * 30, 240));
			bombGems.push(gem('bomb', left + 120 + i * 30, 276));
		}

		// la leyenda de teclas: lo que funciona ahora, con el teclado o con el mando (`DanmakuKeys`, `refreshLegend`)
		var labels:Array<String> = ['Move', 'Shoot', 'Bomb', 'Focus', 'Pause'];
		for (i in 0...labels.length)
		{
			hudText(left, 470 + i * 32, 160, labels[i], 32, PAL_LABEL);
			legendValues.push(hudText(left + 140, 478 + i * 32, 460, '', 16, PAL_SECOND, null, FONT_VALUE));
		}
		nextLineText = hudText(left + 140, 630, 460, '', 16, GOLD, null, null, 1);
		nextLineText.visible = false;
		refreshLegend();
		musicText = hudText(left, 662, right - left, 'Music:\n' + DanmakuData.str(data, 'musicTitle', ''), 16, PAL_LABEL, null, null, 1);

		// dentro del campo (en pixeles de la ventana): tiempo arriba a la izquierda, carta y bonus a la derecha
		var fx:Float = FIELD_X * 2;
		var fy:Float = FIELD_Y * 2;
		var fw:Float = FIELD_W * 2;
		buildBossBar(fx, fy, fw);
		// la placa oscura de la carta (negro al 65 %): detras del nombre, el bono y la History para que se lean sobre campos claros; sigue a esos textos (`updatePlate`)
		spellPlate = new FlxSprite(fx, fy + 58).makeGraphic(1, 1, FlxColor.WHITE);
		spellPlate.color = FlxColor.BLACK;
		spellPlate.cameras = [camHUD];
		spellPlate.visible = false;
		add(spellPlate);
		spellText = hudText(fx + 8, fy + 62, fw - 16, '', 16, GOLD, RIGHT, null, 1);
		spellText.visible = false;
		bonusText = hudText(fx + 8, fy + 82, fw - 16, '', 16, PAL_BONUS, RIGHT, null, 1);
		bonusText.visible = false;
		historyText = hudText(fx + 8, fy + 102, fw - 16, '', 16, PAL_HISTORY, RIGHT, null, 1);
		historyText.visible = false;

		// rotulo del centro (la "stage card" de ToD): franja oscura, etiqueta, raya dorada, nombre y descripcion
		centerBand = new FlxSprite(fx, 0).makeGraphic(1, 1, FlxColor.BLACK);
		centerBand.cameras = [camHUD];
		add(centerBand);
		centerLabel = hudText(fx, 0, fw, '', 16, 0xFFC8A060, CENTER, FONT_VALUE);
		centerLine = new FlxSprite(fx + fw * 0.225, 0).makeGraphic(Std.int(fw * 0.55), 2, 0xFFC8A060);
		centerLine.cameras = [camHUD];
		add(centerLine);
		centerText = hudText(fx + 16, 0, fw - 32, '', 32, FlxColor.WHITE, CENTER);
		subText = hudText(fx + 16, 0, fw - 32, '', 16, PAL_SECOND, CENTER, null, 1);
		centerParts = [centerBand, centerLabel, centerLine, centerText, subText];
		centerAlphas = [0.7, 1, 0.55, 1, 1];
		for (o in centerParts) o.alpha = 0;

		spellBig = hudText(fx + 16, 0, fw - 32, '', 32, GOLD, CENTER);
		spellBig.visible = false;

		buildHelp(left, fx, fy, fw);
	}

	/**
	 * Lo de la auditoria de UX, bloque 2 (22/12/2026): el aviso LAST LIFE (rotulo en el panel y marco rojo suave, **sin parpadeo**) y las dos ayudas de la primera vez
	 * (la linea bajo la tarjeta de entrada y la pista del primer golpe). Todo en la ventana, con las fuentes y colores de la guia de estilo.
	 */
	function buildHelp(left:Float, fx:Float, fy:Float, fw:Float)
	{
		function rect(x:Float, y:Float, w:Float, h:Float, color:FlxColor, ?into:Array<FlxSprite>):FlxSprite
		{
			var b:FlxSprite = new FlxSprite(x, y).makeGraphic(1, 1, FlxColor.WHITE);
			b.setGraphicSize(Std.int(w), Std.int(h));
			b.updateHitbox();
			b.color = color;
			b.cameras = [camHUD];
			b.visible = false;
			add(b);
			if (into != null) into.push(b);
			return b;
		}
		lastLifeText = hudText(left + 120, 236, 300, 'LAST LIFE', 32, PAL_CLOCK);
		lastLifeText.visible = false;
		// el marco: una raya de 3 px y otra mas suave de 3 px por dentro, alrededor del campo
		var fh:Float = FIELD_H * 2;
		for (ring in 0...2)
		{
			var o:Float = ring * 3;
			var color:FlxColor = 0xFFD83048;
			for (r in [[fx + o, fy + o, fw - o * 2, 3.0], [fx + o, fy + fh - o - 3, fw - o * 2, 3.0], [fx + o, fy + o + 3, 3.0, fh - o * 2 - 6], [fx + fw - o - 3, fy + o + 3, 3.0, fh - o * 2 - 6]])
			{
				var b:FlxSprite = rect(r[0], r[1], r[2], r[3], color, lastLifeFrame);
				b.alpha = ring == 0 ? 0.85 : 0.3;
			}
		}

		// la linea de ayuda de la tarjeta de entrada: placa negra con la raya dorada de la tarjeta; sus sitios los pone `showEntryHelp`
		var plate:FlxSprite = rect(fx, 0, fw, 80, FlxColor.BLACK, helpParts);
		var gold:FlxSprite = rect(fx, 0, fw, 2, 0xFFC8A060, helpParts);
		helpAlphas = [0.75, 0.7];
		helpLine1 = hudText(fx + 8, 0, fw - 16, '', 32, FlxColor.WHITE, CENTER);
		helpLine2 = hudText(fx + 8, 0, fw - 16, '', 16, PAL_SECOND, CENTER, null, 1);
		for (t in [helpLine1, helpLine2]) t.visible = false;

		// la pista del primer golpe: una placa con borde dorado, centrada en el campo
		var edge:FlxSprite = rect(0, 0, 10, 10, 0xFFC8A060, hintParts);
		var back:FlxSprite = rect(0, 0, 10, 10, FlxColor.BLACK, hintParts);
		hintAlphas = [0.9, 0.85];
		hintLine1 = hudText(fx, 0, fw, '', 32, FlxColor.WHITE, CENTER);
		hintLine2 = hudText(fx, 0, fw, '', 16, PAL_SECOND, CENTER, null, 1);
		for (t in [hintLine1, hintLine2]) t.visible = false;
	}

	/**
	 * La barra de la jefa a la TH11 (en pixeles de la ventana, dentro del campo): arriba, la barra (blanca = vida del ataque normal, roja =
	 * la de la carta que le sigue), debajo su nombre y una estrella por cada barra que queda, y a la derecha el reloj, grande, con los decimales
	 * pequenos. Todo esto es solo lo que hace; los dibujos son los del juego (Sburbits y las gemas de ToD).
	 */
	static inline final BAR_X:Float = 24;
	static inline final BAR_W:Float = 440;
	static inline final BAR_Y:Float = 18;
	static inline final BAR_H:Int = 6;
	static final BAR_WHITE:FlxColor = 0xFFFFFFFF;
	static final BAR_RED:FlxColor = PAL_CLOCK; // el tramo de la carta es el rojo de «reloj / carta» de la guia (antes FF3030)
	static final CLOCK_RED:FlxColor = PAL_CLOCK;

	function buildBossBar(fx:Float, fy:Float, fw:Float)
	{
		function box(x:Float, y:Float, w:Int, h:Int, color:FlxColor):FlxSprite
		{
			var b:FlxSprite = new FlxSprite(x, y).makeGraphic(1, 1, FlxColor.WHITE);
			b.setGraphicSize(w, h);
			b.updateHitbox();
			b.color = color;
			b.cameras = [camHUD];
			b.visible = false;
			add(b);
			return b;
		}
		barBack = box(BAR_X - 2, BAR_Y - 2, Std.int(BAR_W) + 4, BAR_H + 4, 0xFF10101C);
		barBack.alpha = 0.75;
		for (i in 0...4) barSegs.push(box(BAR_X, BAR_Y, 1, BAR_H, BAR_WHITE));
		// una muesca (negra con el centro blanco) en cada punto donde acaba un ataque y empieza el siguiente de la misma barra (bloque 2, 22/12/2026)
		for (i in 0...4)
		{
			var n:FlxSprite = new FlxSprite(0, BAR_Y - 4).makeGraphic(4, BAR_H + 8, 0xFF000000, true);
			n.pixels.fillRect(new openfl.geom.Rectangle(1, 0, 2, BAR_H + 8), 0xFFFFFFFF);
			n.cameras = [camHUD];
			n.visible = false;
			add(n);
			barNotches.push(n);
		}
		barFlash = box(BAR_X, BAR_Y - 2, 1, BAR_H + 4, FlxColor.WHITE);
		bossName = hudText(BAR_X - 2, BAR_Y + 10, 400, DanmakuData.str(data, 'name', levelId), 16, PAL_BOSS, null, null, 1);
		bossName.visible = false;
		spellTag = hudText(BAR_X, BAR_Y + 10, 200, 'SPELL CARD', 16, GOLD, null, null, 1);
		spellTag.visible = false;
		for (i in 0...8)
		{
			var g:FlxSprite = gem('bomb', BAR_X + i * 22, BAR_Y + 34);
			g.visible = false;
			bossStars.push(g);
		}
		var right:Float = fx + fw - 8;
		timerBig = hudText(right - 56 - 110, fy + 2, 110, '', 48, FlxColor.WHITE, RIGHT);
		timerSmall = hudText(right - 56, fy + 16, 56, '', 32, FlxColor.WHITE, LEFT);
		timerBig.visible = timerSmall.visible = false;
	}

	function showBossBar(on:Bool)
	{
		barBack.visible = timerBig.visible = timerSmall.visible = bossName.visible = on;
		if (!on)
		{
			for (b in barSegs) b.visible = false;
			for (n in barNotches) n.visible = false;
			spellTag.visible = barFlash.visible = false;
			spellTagTime = -1;
			for (g in bossStars) g.visible = false;
		}
	}

	/** Las barras (grupos de fases con el mismo `bar`, un ataque normal y su carta) de la lista de ataques en curso. */
	function barOf(i:Int):Int
		return Std.int(DanmakuData.num(attacks[i], 'bar', i));

	/**
	 * Dibuja la barra de la fase `index` con la fraccion `frac` de su vida: dentro de una barra el ultimo ataque va a la izquierda (rojo si es
	 * carta) y el primero a la derecha (blanco si es normal), y se gasta de derecha a izquierda; los ataques de otras barras no cuentan.
	 * Estrellas: una por cada barra que queda, la actual incluida.
	 */
	function updateBossBar(index:Int, frac:Float)
	{
		var current:Int = barOf(index);
		var members:Array<Int> = [for (i in 0...attacks.length) if (barOf(i) == current) i];
		var total:Float = 0;
		for (i in members) total += DanmakuData.num(attacks[i], 'hp', 600);
		var x:Float = BAR_X;
		var k:Int = 0;
		members.reverse();
		for (i in members)
		{
			var hp:Float = DanmakuData.num(attacks[i], 'hp', 600);
			var full:Float = BAR_W * hp / total;
			if (i == index) barEdgeX = x + full; // donde acaba el tramo del ataque actual (la carta, a su izquierda)
			// una muesca donde acaba este ataque, si le sigue otro de la misma barra
			if (k < members.length - 1)
			{
				var notch:FlxSprite = barNotches[k];
				notch.setPosition(Math.round(x + full) - 2, BAR_Y - 4);
				notch.visible = true;
			}
			var left:Float = i > index ? full : (i == index ? full * FlxMath.bound(frac, 0, 1) : 0);
			var seg:FlxSprite = barSegs[k++];
			seg.visible = left >= 1;
			if (seg.visible)
			{
				seg.setGraphicSize(Std.int(Math.round(left)), BAR_H);
				seg.updateHitbox();
				seg.setPosition(Math.round(x), BAR_Y);
				seg.color = DanmakuData.str(attacks[i], 'name', '') != '' ? BAR_RED : BAR_WHITE;
			}
			x += full;
		}
		for (i in k...barSegs.length) barSegs[i].visible = false;
		for (i in members.length - 1...barNotches.length) barNotches[i].visible = false;
		var last:Int = barOf(attacks.length - 1);
		for (i in 0...bossStars.length) bossStars[i].visible = i < last - current + 1;
	}

	function valueText(right:Float, y:Float):FlxText
	{
		return hudText(right - 400, y + 8, 400, '', 16, FlxColor.WHITE, RIGHT, FONT_VALUE);
	}

	function gem(kind:String, x:Float, y:Float):FlxSprite
	{
		var g:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/gems/' + kind));
		g.antialiasing = false;
		g.scale.set(2, 2);
		g.updateHitbox();
		g.setPosition(x, y);
		g.cameras = [camHUD];
		add(g);
		return g;
	}

	// ------------------------------------------------------------------------------------------- dialogo
	/** Cuadro de dialogo al pie del campo: la cara, el nombre con su color y el texto letra a letra. */
	function buildTalk()
	{
		function part(spr:FlxSprite):FlxSprite
		{
			spr.cameras = [camHUD];
			spr.visible = false;
			add(spr);
			talkParts.push(spr);
			return spr;
		}
		part(new FlxSprite(16, 554).makeGraphic(640, 158, FlxColor.BLACK));
		part(new FlxSprite(16, 554).makeGraphic(640, 2, 0xFF969696));
		talkBar = part(new FlxSprite(16, 556).makeGraphic(4, 156, FlxColor.WHITE));
		part(new FlxSprite(29, 565).makeGraphic(138, 138, 0xFFAAAAAA));
		part(new FlxSprite(31, 567).makeGraphic(134, 134, 0xFF0E0E14));
		talkFace = part(new FlxSprite(31, 567));
		part(new FlxSprite(182, 600).makeGraphic(459, 2, 0xFF3C4858));
		talkName = cast part(hudText(182, 562, 460, '', 32, FlxColor.WHITE));
		talkText = cast part(hudText(182, 608, 466, '', 32, FlxColor.WHITE));
		// el triangulo de "sigue"
		talkArrow = new FlxSprite(634, 694).makeGraphic(14, 8, FlxColor.TRANSPARENT, true);
		for (row in 0...4) talkArrow.pixels.fillRect(new openfl.geom.Rectangle(row * 2, row * 2, 14 - row * 4, 2), FlxColor.WHITE);
		part(talkArrow);
	}

	function startTalk()
	{
		phase = 'talk';
		clearBullets(false);
		for (o in talkParts) o.visible = true;
		// mantener Esquivar (ESPACIO; con mando, su boton) salta el dialogo y va directo a la jefa: la misma pieza que las canciones (22/12/2026)
		// en el campo, encima del cuadro de dialogo y pegado a su borde derecho: abajo a la derecha de la ventana pisaba la linea «Music:» del panel
		skipHold = new HoldToSkip(skipTalk, camHUD, false, FIELD_X * 2 + FIELD_W * 2 - 44 - 14, 554 - 44 - 12);
		add(skipHold);
		nextLine();
	}

	/** Se acabo el dialogo (se ha leido entero o se ha saltado): fuera el cuadro y la pieza de saltar, y a pelear. */
	function endTalk()
	{
		for (o in talkParts) o.visible = false;
		if (skipHold != null)
		{
			skipHold.finish();
			remove(skipHold, true);
			skipHold.destroy();
			skipHold = null;
		}
		startFight();
	}

	function skipTalk()
	{
		if (phase != 'talk') return;
		endTalk();
	}

	function nextLine()
	{
		talkIndex++;
		if (talkIndex >= talkLines.length)
		{
			endTalk();
			return;
		}
		var line:DmLine = talkLines[talkIndex];
		var color:FlxColor = line.boss ? bossColor() : player.style.color;
		talkShown = talkWait = 0;
		talkText.text = '';
		talkName.text = line.boss ? DanmakuData.str(data, 'name', '') : DanmakuData.fullName(who);
		talkName.color = talkBar.color = color;
		var bossFace:String = DanmakuData.str(data, 'boss', '') + (line.face != '' ? '_' + line.face : '');
		if (line.boss && !Paths.fileExists('images/danmaku/portraits/$bossFace.png', IMAGE)) bossFace = DanmakuData.str(data, 'boss', '');
		talkFace.loadGraphic(Paths.image('danmaku/portraits/' + (line.boss ? bossFace : '${who}_${outfit}_${line.face}')));
		talkFace.antialiasing = false;
		talkFace.scale.set(2, 2);
		talkFace.updateHitbox();
	}

	function updateTalk(dt:Float)
	{
		var full:String = talkLines[talkIndex].text;
		var before:Int = Std.int(talkShown);
		talkShown = Math.min(full.length, talkShown + TALK_SPEED * dt);
		var now:Int = Std.int(talkShown);
		if (now != before)
		{
			talkText.text = full.substr(0, now);
			if (now % 2 == 0) FlxG.sound.play(Paths.sound('danmaku/letter'), 0.3);
		}
		var done:Bool = now >= full.length;
		talkWait = done ? talkWait + dt : 0;
		talkArrow.visible = done && Std.int(talkWait * 2.5) % 2 == 0;
		// ESPACIO acepta en los menus pero aqui es «mantener para saltar»: tocarlo no pasa la linea (la leyenda dice ENTER / Z)
		var next:Bool = controls.justPressed('dm_shoot') || (controls.ACCEPT && !controls.pressed('dodge'));
		#if debug
		if (bot) next = talkWait > 0.8;
		#end
		if (!next) return;
		if (done) nextLine();
		else talkShown = full.length - 0.001;
	}

	// ------------------------------------------------------------------------------------------- bucle
	/** Cuanto lleva mantenido START en el dialogo, y si ya se puede volver a contar (hay que soltarlo entre pausa y pausa). */
	static inline final HOLD_PAUSE:Float = 0.5;
	var startHold:Float = 0;
	var startArmed:Bool = true;

	/**
	 * ¿Se pide la pausa en este fotograma? Siempre: las teclas de pausa y, con mando, START y SELECT. **En el dialogo** la tecla o el boton que a la vez acepta (ENTER;
	 * con mando, START) pasa la linea en vez de pausar: ahi se pausa con ESC, con SELECT o **manteniendo START 0,5 s** (decision del usuario, 22/12/2026).
	 */
	function pauseRequested(dt:Float):Bool
	{
		var talk:Bool = phase == 'talk';
		if (controls.justPressed('pause') && !(talk && controls.ACCEPT && !controls.pressed('dodge'))) return true;
		if (FlxG.gamepads.anyJustPressed(FlxGamepadInputID.BACK) == true)
		{
			controls.controllerMode = true;
			return true;
		}
		if (!talk)
		{
			startHold = 0;
			startArmed = true;
			return false;
		}
		var held:Bool = false;
		var binds:Array<FlxGamepadInputID> = ClientPrefs.gamepadBinds.get('pause');
		if (binds != null) for (b in binds) if (b != FlxGamepadInputID.NONE && FlxG.gamepads.anyPressed(b) == true) held = true;
		if (!held)
		{
			startHold = 0;
			startArmed = true;
			return false;
		}
		controls.controllerMode = true;
		if (!startArmed) return false;
		startHold += dt;
		if (startHold < HOLD_PAUSE) return false;
		startHold = 0;
		startArmed = false;
		return true;
	}

	override function update(elapsed:Float)
	{
		// la pieza de saltar el dialogo solo cuenta mientras se juega ese dialogo (no con un menu, la cuenta atras ni al salir)
		if (skipHold != null)
			skipHold.active = skipHold.visible = phase == 'talk' && menuMode == null && countdown < 0 && !leaving;
		super.update(elapsed);
		if (data == null) return;
		refreshLegend();

		if (menuMode != null)
		{
			updateMenu(elapsed);
			return;
		}
		if (leaving) return;
		if (countdown >= 0)
		{
			updateCountdown(elapsed);
			return;
		}

		// el bot de pruebas no hace caso del teclado (si el juego coge el foco, las teclas de quien use el PC no le llegan)
		if (phase != 'clear' && pauseRequested(elapsed) #if debug && !bot #end)
		{
			openMenu('pause');
			return;
		}

		#if debug
		if (debugSkip >= 0 && phase == 'talk')
		{
			debugSkipClock += elapsed;
			if (debugSkipClock >= debugSkip)
			{
				debugSkip = -1;
				skipTalk();
				return;
			}
		}
		#end
		#if debug
		if (debugMenu != null && stageTime >= debugMenuAt && phase != 'clear' && phase != 'over')
		{
			var mode:String = debugMenu;
			debugMenu = null;
			switch (mode)
			{
				case 'pause':
					openMenu('pause');
					return;
				case 'over':
					phase = 'over';
					updatePlayer(0);
					openMenu('over');
					return;
				case 'clear': // como si cayera el ultimo ataque (hace falta estar en un ataque: -dm-attack)
					attackIndex = attacks.length - 1;
					endAttack(true);
			}
		}
		#end
		#if debug
		if (bombAt >= 0 && stageTime >= bombAt && bombTime < 0 && phase != 'talk')
		{
			bombAt = -1;
			useBomb();
		}
		if (debugDie >= 0 && stageTime >= debugDie && phase != 'talk')
		{
			debugDie = -1;
			die(); // pierde una vida ya, sin esperar a un golpe (para capturar LAST LIFE y el aro de la invulnerabilidad)
		}
		#end
		var dt:Float = Math.min(elapsed, 1 / 30); // a tirones no se atraviesan balas
		if (phase != 'talk') stageTime += dt;
		frozenTime -= dt;
		bulletSoundTimer -= dt;
		grazeSoundTimer -= dt;
		damageSoundTimer -= dt;

		// los patrones van a pasos de 1/60 (los de ToD); lo que sobra queda para el fotograma siguiente
		patternClock += dt;
		var steps:Int = 0;
		while (patternClock >= DmEngine.STEP)
		{
			patternClock -= DmEngine.STEP;
			steps++;
		}

		updatePlayer(dt);
		updateStage(dt, steps);
		updateEnemies(dt, steps);
		updateBomb(dt);
		updateBullets(dt);
		updateLasers(dt);
		updateVeil(dt);
		updateFlakes(dt);
		updateRings(dt);
		updateItems(dt);
		updateSpellBg(dt);
		updateHUD();
		updateExtras(dt);
	}

	// ------------------------------------------------------------------------------------------- jugador
	function updatePlayer(dt:Float)
	{
		if (outroTime >= 0)
		{
			updateOutro(dt);
			return;
		}
		// game over: ya no vuelve a salir (06/12/2026)
		if (phase == 'over')
		{
			player.visible = false;
			player.place(dt);
			return;
		}
		// deathbomb: tras el golpe se queda quieta DEATHBOMB_TIME; si bombardea en ese margen, no muere
		player.body.color = dying > 0 ? 0xFFFF8080 : FlxColor.WHITE;
		if (dying > 0)
		{
			dying -= dt;
			if (phase == 'clear') dying = 0; // el jefe ha caido mientras tanto: se salva
			else if ((controls.justPressed('dm_bomb') #if debug && !bot || bot #end) && bombs > 0)
			{
				dying = 0;
				useBomb();
			}
			else if (dying <= 0) die();
			player.place(dt);
			return;
		}
		if (phase == 'talk')
		{
			var k:Float = Math.min(1, dt * 3);
			player.x += (FIELD_W / 2 - player.x) * k;
			player.y += (TALK_PLAYER_Y - player.y) * k;
			player.focused = false;
			player.visible = true;
			player.place(dt);
			player.step(dt, false, targets(), hitTarget);
			return;
		}

		var dx:Float = 0;
		var dy:Float = 0;
		var shooting:Bool = controls.pressed('dm_shoot');
		player.focused = controls.pressed('dm_focus');
		#if debug
		if (debugFocus) player.focused = true;
		#end
		if (controls.pressed('dm_left')) dx -= 1;
		if (controls.pressed('dm_right')) dx += 1;
		if (controls.pressed('dm_up')) dy -= 1;
		if (controls.pressed('dm_down')) dy += 1;

		#if debug
		if (bot)
		{
			think(dt);
			dx = botX;
			dy = botY;
			player.focused = botFocus;
			shooting = true;
		}
		#end

		var bombing:Bool = bombTime >= 0;
		if (phase == 'clear' || phase == 'dying') shooting = false;
		var speed:Float = player.speed() * (bombing && who == 'marisa' ? SPARK_SLOW : 1) * (frozenTime > 0 ? FREEZE_SLOW : 1);
		if (dx != 0 && dy != 0) speed *= 0.7071;
		player.x = FlxMath.bound(player.x + (dx * speed + windNow()) * dt, 8, FIELD_W - 8);
		player.y = FlxMath.bound(player.y + dy * speed * dt, 16, FIELD_H - 12);

		if (invuln > 0)
		{
			invuln -= dt;
			// al acabar la invulnerabilidad de despues de morir, un aro breve alrededor de la jugable avisa de que ya se puede recibir un golpe
			if (invuln <= 0 && invulnRing)
			{
				invulnRing = false;
				startEndRing();
			}
		}
		if (player.focused) usedFocus = true;
		if (controls.justPressed('dm_bomb') #if debug && !bot #end && bombs > 0 && !bombing && phase != 'clear' && phase != 'dying') useBomb();

		// parpadea al volver a salir, no durante la bomba
		// y en el ultimo medio segundo parpadea el doble de rapido: se acaba (22/12/2026, ux-14)
		player.visible = invuln <= 0 || bombing || Std.int(invuln * (invuln < INVULN_WARN ? 32 : 16)) % 2 == 0;
		player.place(dt);
		// mientras dura el Master Spark no dispara
		player.step(dt, shooting && !(bombing && who == 'marisa'), targets(), hitTarget);
	}

	static inline final INVULN_WARN:Float = 0.5; // lo que dura el parpadeo rapido del final de la invulnerabilidad
	static inline final END_RING_TIME:Float = 0.4;
	static inline final END_RING_RADIUS:Int = 26;

	var targetList:Array<DmTarget> = [];

	/** Todo lo que se puede disparar ahora: enemigos, el jefe y las burbujas. */
	function targets():Array<DmTarget>
	{
		targetList.resize(0);
		for (e in enemies.members) if (e != null && e.exists && e.open) targetList.push(e);
		if (boss.open) targetList.push(boss);
		for (pt in partners) if (pt.sprite.open && boss.open) targetList.push(pt.sprite);
		if (bubbleCount > 0)
			for (b in bullets.members) if (b != null && b.exists && b.bubble > 0) targetList.push(b);
		return targetList;
	}

	function hitTarget(t:DmTarget, amount:Float)
	{
		if (Std.isOfType(t, DmBullet))
		{
			hitBubble(cast t, amount);
			return;
		}
		score += 10;
		if (t == boss || partnerSprites.contains(t))
		{
			damageBoss(amount);
			hitSound(boss.hp < boss.maxHp * 0.2 ? 'danmaku/boss_hit_low' : 'danmaku/damage');
		}
		else damageEnemy(cast t, amount);
	}

	function hitSound(name:String)
	{
		if (damageSoundTimer > 0) return;
		damageSoundTimer = 0.07;
		FlxG.sound.play(Paths.sound(name), 0.3);
	}

	// ------------------------------------------------------------------------------------------- bombas
	function useBomb()
	{
		bombs--;
		bombsUsed++;
		bombTime = 0;
		captured = false;
		clearBullets(false);
		camField.shake(0.006, 0.6);
		if (who == 'marisa')
		{
			invuln = Math.max(invuln, SPARK_TIME + 0.6);
			sparkSound = FlxG.sound.play(Paths.sound('danmaku/masterspark'), 0.7);
			return;
		}
		invuln = Math.max(invuln, SEAL_ORBIT + SEALS * SEAL_EVERY + 1);
		FlxG.sound.play(Paths.sound('danmaku/bomb'), 0.6);
		for (i in 0...SEALS)
		{
			var s:DmSeal = seals.recycle(DmSeal, function() return new DmSeal(atlas));
			s.frameTo('seal_' + ['red', 'blue', 'green'][i % 3]);
			s.turn = i / SEALS * Math.PI * 2;
			s.launchAt = SEAL_ORBIT + i * SEAL_EVERY;
			s.flying = false;
		}
	}

	function updateBomb(dt:Float)
	{
		if (bombTime < 0) return;
		bombTime += dt;
		if (who == 'marisa') updateSpark(dt);
		else updateSeals(dt);
	}

	/** Master Spark: todo lo que tenga delante recibe dano y las balas que toca desaparecen. */
	function updateSpark(dt:Float)
	{
		if (bombTime >= SPARK_TIME || phase == 'clear' || phase == 'over')
		{
			stopBomb();
			return;
		}
		beam.visible = true;
		beam.alpha = FlxMath.bound(Math.min(bombTime / 0.2, (SPARK_TIME - bombTime) / 0.3), 0, 1)
			* (ClientPrefs.data.flashing ? 0.85 + 0.15 * Math.sin(bombTime * 24) : 0.9);
		beam.setPosition(player.hitX - beam.width / 2, player.hitY - 5 + SPARK_MARGIN - beam.height);
		for (t in targets().copy())
			if (t.exists && t.open && Math.abs(t.cx - player.x) < SPARK_HALF && t.cy < player.y) hitTarget(t, SPARK_DPS * dt);
		for (b in bullets.members)
			if (b != null && b.exists && Math.abs(b.cx - player.x) < SPARK_HALF + b.radius && b.cy < player.y + 20) b.kill();
	}

	/** Fantasy Seal: los sellos barren las balas que tocan y, al llegar a su blanco, estallan. */
	function updateSeals(dt:Float)
	{
		var left:Int = 0;
		var grown:Float = Math.max(0.05, Math.min(1, bombTime / 0.35));
		for (s in seals.members)
		{
			if (s == null || !s.exists) continue;
			left++;
			s.scale.set(grown, grown);
			if (bombTime < s.launchAt)
			{
				s.turn += 2.6 * dt;
				s.cx = player.x + Math.cos(s.turn) * SEAL_RADIUS * grown;
				s.cy = player.y + Math.sin(s.turn) * SEAL_RADIUS * grown;
			}
			else
			{
				if (!s.flying)
				{
					s.flying = true;
					FlxG.sound.play(Paths.sound('danmaku/seal'), 0.45);
				}
				var t:DmTarget = DmPlayer.nearest(targets(), s.cx, s.cy);
				var dx:Float = t != null ? t.cx - s.cx : 0;
				var dy:Float = t != null ? t.cy - s.cy : -100;
				var d:Float = Math.sqrt(dx * dx + dy * dy) + 0.01;
				if (t != null && d < 12)
				{
					s.kill();
					boom(s.cx + FlxG.random.float(-14, 14), s.cy + FlxG.random.float(-14, 14));
					score += 20000;
					hitTarget(t, SEAL_DAMAGE);
					continue;
				}
				s.cx += dx / d * Math.min(d, SEAL_SPEED * dt);
				s.cy += dy / d * Math.min(d, SEAL_SPEED * dt);
				if (s.cy < -40)
				{
					s.kill();
					continue;
				}
			}
			s.place();
			for (b in bullets.members)
				if (b != null && b.exists && b.bubble == 0 && dist2(b.cx, b.cy, s.cx, s.cy) < SEAL_REACH * SEAL_REACH) b.kill();
		}
		if (left == 0 || phase == 'over') stopBomb();
	}

	function stopBomb()
	{
		bombTime = -1;
		beam.visible = false;
		invuln = Math.max(invuln, 0.5);
		if (sparkSound != null && sparkSound.playing) sparkSound.fadeOut(0.3, 0);
		sparkSound = null;
		for (s in seals.members) if (s != null && s.exists) s.kill();
	}

	/** Golpe: suena ya (como en el genero) y empieza el margen del deathbomb; si no bombardea, die(). 06/12/2026. */
	function hitPlayer()
	{
		if (!hintShown && dying <= 0 && phase != 'over') showHitHint();
		#if debug
		botHits++;
		if (bot) trace('bot: golpe $botHits, segundo ${Math.round(stageTime)}, ataque $attackIndex');
		if (godMode)
		{
			invuln = 1;
			return;
		}
		#end
		if (dying > 0 || phase == 'over') return;
		dying = DEATHBOMB_TIME;
		FlxG.sound.play(Paths.sound('danmaku/death'), 0.8);
	}

	function die()
	{
		#if debug
		if (bot) trace('bot: muerte, vidas $lives');
		#end
		deaths++;
		captured = false;
		burst(player.x, player.y, player.style.color, 14);
		camField.shake(0.01, 0.3);
		// las vidas son las que quedan de reserva: con 0 se sigue jugando y el siguiente golpe es el game over
		if (lives <= 0)
		{
			player.visible = false;
			phase = 'over';
			new FlxTimer().start(1, function(_) openMenu('over'));
			return;
		}
		lives--;
		bombs = Std.int(Math.max(bombs, START_BOMBS));
		// como en ToD: el poder perdido sale disparado en objetos (grandes y pequenos) que se pueden recuperar
		var lost:Float = Math.max(0, Math.min(DEATH_POWER, player.power - 1));
		player.power -= lost;
		var bigs:Int = Std.int(lost / POWER_BIG + 0.001);
		var smalls:Int = Math.round((lost - bigs * POWER_BIG) / POWER_SMALL);
		for (i in 0...bigs + smalls)
			spawnItem(player.x, player.y, i < bigs ? ITEM_BIG_POWER : ITEM_POWER, -(i < bigs ? 180 + FlxG.random.float(0, 60) : 140 + FlxG.random.float(0, 80)),
				FlxG.random.float(-0.5, 0.5) * (i < bigs ? 60 : 100));
		clearBullets(false);
		invuln = 3;
		invulnRing = true;
		player.x = FIELD_W / 2;
		player.y = FIELD_H - 30;
	}

	#if debug
	// ------------------------------------------------------------------------------------------- el bot de las pruebas
	var botHits:Int = 0;
	var botX:Float = 0;
	var botY:Float = 0;
	var botFocus:Bool = false;
	var botTimer:Float = 0;
	static final BOT_TIMES:Array<Float> = [0.06, 0.14, 0.24, 0.36, 0.5, 0.65];

	/** De los nueve rumbos, con y sin FOCUS, elige el que la deja mas lejos de las balas y cerca de debajo de su blanco. */
	function think(dt:Float)
	{
		botTimer -= dt;
		if (botTimer > 0) return;
		botTimer = 0.05;
		var target:Float = FIELD_W / 2;
		if (boss.open) target = boss.cx;
		else
		{
			var best:Float = 1e9;
			for (e in enemies.members)
				if (e != null && e.exists && e.open && Math.abs(e.cx - player.x) < best)
				{
					best = Math.abs(e.cx - player.x);
					target = e.cx;
				}
		}
		var bestItem:Float = 60;
		for (it in items.members)
			if (it != null && it.exists && !it.attract && !it.launching && it.cy > FIELD_H * 0.45 && Math.abs(it.cx - player.x) < bestItem)
			{
				bestItem = Math.abs(it.cx - player.x);
				target = it.cx;
			}

		var near:Array<DmBullet> = [
			for (b in bullets.members) if (b != null && b.exists && !b.harmless && Math.abs(b.cx - player.x) < 110 && Math.abs(b.cy - player.y) < 130) b
		];
		var bestCost:Float = 1e9;
		var lastX:Float = botX;
		var lastY:Float = botY;
		for (focus in [false, true])
		{
			var v:Float = (focus ? player.style.focusSpeed : player.style.speed) * K;
			for (dx in -1...2)
				for (dy in -1...2)
				{
					var n:Float = dx != 0 && dy != 0 ? 0.7071 : 1;
					var cost:Float = (focus ? 0.4 : 0) + (Math.abs(dx - lastX) + Math.abs(dy - lastY)) * 0.25;
					var x:Float = 0;
					var y:Float = 0;
					for (t in BOT_TIMES)
					{
						var m:Float = v * n * Math.min(t, 0.3);
						x = FlxMath.bound(player.x + dx * m, 12, FIELD_W - 12);
						y = FlxMath.bound(player.y + dy * m, 150, FIELD_H - 16);
						for (b in near)
						{
							var s:Float = b.velocityNow() * t;
							var d:Float = Math.sqrt(dist2(b.cx + Math.cos(b.dir) * s, b.cy + Math.sin(b.dir) * s, x, y)) - b.radius;
							if (d < 4) cost += 80 * (1.2 - t);
							else if (d < 26) cost += 26 / (d + 3) * (1.2 - t);
						}
						for (e in enemies.members)
							if (e != null && e.exists && dist2(e.cx, e.cy, x, y) < 30 * 30) cost += 60;
					}
					cost += Math.abs(x - target) * (who == 'reimu' ? 0.035 : 0.05) + Math.abs(y - 296) * 0.05;
					if (cost >= bestCost) continue;
					bestCost = cost;
					botX = dx;
					botY = dy;
					botFocus = focus;
				}
		}
	}
	#end

	// ------------------------------------------------------------------------------------------- fases
	function updateStage(dt:Float, steps:Int)
	{
		switch (phase)
		{
			case 'waves':
				for (s in spawns)
				{
					if (s.at - stageTime > WARNING_TIME) break;
					if (!s.warned)
					{
						s.warned = true;
						if (s.y > 280) warn(s);
					}
				}
				while (spawns.length > 0 && spawns[0].at <= stageTime)
				{
					var s:DmSpawn = spawns.shift();
					enemies.recycle(DmEnemy, function() return new DmEnemy(atlas)).start(s.wave, s.x, s.y);
				}
				if (midAt >= 0 && stageTime >= midAt)
				{
					midAt = -1;
					bossEnter(true);
				}
				else if (stageTime >= bossAt && (enemiesLeft() == 0 || stageTime >= bossAt + 8)) bossEnter();

			case 'enter':
				moveBoss(dt);
				phaseTimer -= dt;
				if (phaseTimer <= 0)
				{
					if (talkLines.length > 0 && !mid) startTalk();
					else startFight();
				}

			case 'talk':
				updateTalk(dt);

			case 'attack':
				attackTime += dt;
				moveBoss(dt);
				moveInAttack(dt);
				updateCycle(dt);
				for (i in 0...steps) runEngines(engines, boss.cx, boss.cy, patternClock + (steps - 1 - i) * DmEngine.STEP);
				for (pt in partners)
					for (i in 0...steps) runEngines(pt.engines, pt.sprite.cx, pt.sprite.cy, patternClock + (steps - 1 - i) * DmEngine.STEP);
				if (isSpell)
				{
					var left:Float = Math.max(0, 1 - attackTime / attackLimit);
					spellBonus = Math.floor(baseBonus() * (0.3 + 0.7 * left) / 10) * 10;
				}
				var remain:Int = Math.ceil(attackLimit - attackTime);
				if (remain <= 10 && remain != lastTick && remain > 0)
				{
					lastTick = remain;
					FlxG.sound.play(Paths.sound(remain <= 3 ? 'danmaku/timeout2' : 'danmaku/timeout'), 0.5);
				}
				if (attackTime >= attackLimit) endAttack(false);

			case 'break':
				moveBoss(dt);
				phaseTimer -= dt;
				if (phaseTimer <= 0) startAttack(attackIndex + 1);

			case 'leave':
				// el minijefe se va por arriba y siguen las oleadas desde donde se pararon
				moveBoss(dt);
				phaseTimer -= dt;
				if (phaseTimer <= 0)
				{
					boss.visible = false;
					mid = false;
					attacks = DanmakuData.list(data, 'phases');
					bossName.text = DanmakuData.str(data, 'name', levelId);
					stageTime = midStartTime;
					phase = 'waves';
				}

			case 'dying':
				phaseTimer -= dt;
				boss.visible = Std.int(phaseTimer * 20) % 2 == 0;
				if (FlxG.random.bool(30)) burst(boss.cx + FlxG.random.float(-20, 20), boss.cy + FlxG.random.float(-20, 20), bossColor(), 2);
				if (phaseTimer <= 0)
				{
					boss.visible = false;
					burst(boss.cx, boss.cy, FlxColor.WHITE, 30);
					boom(boss.cx, boss.cy);
					phase = 'clear';
					new FlxTimer().start(1.6, function(_) win());
				}
		}

		for (fx in [chargeFx, hurtFx])
			if (fx.visible) fx.setPosition(boss.cx - fx.width / 2, boss.cy - fx.height / 2);
		boss.blink(dt);
		// la misma pose de ToD al moverse, mirando hacia donde va
		var moving:Bool = bossMoveLength > 0 && Math.abs(bossToX - bossFromX) > 4;
		var anim:String = (mid ? 'mid_' : '') + (moving ? 'move' : 'idle');
		if (!mid && bossLook != '') anim = (moving ? 'move_' : 'idle_') + bossLook;
		if (boss.animation.curAnim.name != anim) boss.animation.play(anim);
		boss.flipX = moving && bossToX < bossFromX;
		boss.place();
		updatePartners(dt);

		for (w in warnings.members)
		{
			if (w == null || !w.exists) continue;
			w.health -= dt; // lo que le queda
			w.visible = Std.int(w.health / 0.15) % 2 == 0;
			if (w.health <= 0) w.kill();
		}
	}

	/** Aviso al pie del campo: por ahi va a subir un enemigo. */
	function warn(s:DmSpawn)
	{
		var w:DmSprite = warnings.recycle(DmSprite, function()
		{
			var spr:DmSprite = new DmSprite(atlas);
			spr.frameTo('warning');
			return spr;
		});
		w.cx = s.x * K;
		w.cy = FIELD_H - 18;
		w.health = s.at - stageTime;
		w.place();
	}

	function enemiesLeft():Int
	{
		var n:Int = 0;
		for (e in enemies.members) if (e != null && e.exists) n++;
		return n;
	}

	var midStartTime:Float = 0;

	/**
	 * Como se mueve el jefe en el ataque (`move` de la fase): `drift` (por defecto si hay `drift`: a un lado o al centro cada `every` s,
	 * Daiyousei.ts), `sides` (de un lado al otro, Mystia.ts fase 1), `stops` (por los puntos de `stops` en orden, Meiling.ts fase 6),
	 * `ellipse` (RumiaLantern.ts fase 2) y `charge` (va hacia ella, dispara una vez y espera: Meiling.ts fase 3). Los patrones vuelven
	 * a empezar en cada parada, menos en la elipse.
	 */
	function enginesFor(names:Array<Dynamic>):Array<DmEngine>
		return [for (name in names) if (DanmakuData.pattern(name) != null) new DmEngine(DanmakuData.pattern(name))];

	/** `cycle`: cada `cycleTime` s (un numero o uno por grupo) pasa al siguiente grupo de patrones. */
	function updateCycle(dt:Float)
	{
		if (cycleSets.length < 2) return;
		cycleTimer += dt;
		var times:Dynamic = Reflect.field(attack, 'cycleTime');
		var limit:Float = 1.4;
		if (Std.isOfType(times, Array))
		{
			var list:Array<Dynamic> = times;
			limit = list[cycleIndex % list.length];
		}
		else if (times != null) limit = times;
		if (cycleTimer < limit) return;
		cycleTimer = 0;
		cycleIndex = (cycleIndex + 1) % cycleSets.length;
		engines = enginesFor(cycleSets[cycleIndex]);
	}

	/** `afterDone`: como RumiaLantern en ToD, en cuanto acaban todos sus patrones se mueve (o sigue en la elipse) y empiezan otra vez. */
	function afterDone():Bool
	{
		if (Reflect.field(attack, 'afterDone') != true || engines.length == 0) return false;
		for (e in engines) if (!e.done()) return false;
		return true;
	}

	function moveInAttack(dt:Float)
	{
		var drift:Float = DanmakuData.num(attack, 'drift', 0) * K;
		var every:Float = DanmakuData.num(attack, 'every', 8);
		switch (DanmakuData.str(attack, 'move', drift > 0 ? 'drift' : 'still'))
		{
			case 'drift':
				bossMoveTimer += dt;
				if (bossMoveTimer >= every || (bossMoveTimer >= 1.2 && afterDone()))
				{
					bossMoveTimer = 0;
					var centered:Bool = Math.abs(bossToX - FIELD_W / 2) < 5;
					moveBossTo(FIELD_W / 2 + (centered ? FlxG.random.sign() * drift : 0), BOSS_Y, 1.2);
					if (cycleSets.length == 0) for (e in engines) e.reset();
				}
			case 'sides':
				bossMoveTimer += dt;
				if (bossMoveTimer >= every)
				{
					bossMoveTimer = 0;
					moveSide = -moveSide;
					moveBossTo(FIELD_W / 2 + moveSide * drift, boss.cy, DanmakuData.num(attack, 'moveTime', 1));
					if (cycleSets.length == 0) for (e in engines) e.reset();
				}
			case 'stops':
				var stops:Array<Dynamic> = DanmakuData.list(attack, 'stops');
				bossMoveTimer += dt;
				if (stops.length > 0 && bossMoveTimer >= every)
				{
					bossMoveTimer = 0;
					moveStop = (moveStop + 1) % stops.length;
					var at:Array<Dynamic> = stops[moveStop];
					moveBossTo(at[0] * K, at[1] * K, DanmakuData.num(attack, 'moveTime', 1));
					if (cycleSets.length == 0) for (e in engines) e.reset();
				}
			case 'ellipse':
				var c:Array<Dynamic> = DanmakuData.list(attack, 'center');
				var r:Array<Dynamic> = DanmakuData.list(attack, 'radii');
				var ex:Float = (c.length > 1 ? c[0] : 128) * K;
				var ey:Float = (c.length > 1 ? c[1] : 100) * K;
				var rx:Float = (r.length > 1 ? r[0] : 80) * K;
				var ry:Float = (r.length > 1 ? r[1] : 40) * K;
				if (bossMoveLength > 0) return; // primero llega a la elipse
				if (afterDone()) for (e in engines) e.reset();
				ellipseAngle += DanmakuData.num(attack, 'speed', 0.7) * dt;
				var tx:Float = ex + Math.cos(ellipseAngle) * rx;
				var ty:Float = ey + Math.sin(ellipseAngle) * ry;
				var k:Float = Math.min(1, dt * 6);
				boss.cx += (tx - boss.cx) * k;
				boss.cy += (ty - boss.cy) * k;
			case 'charge':
				var speed:Float = DanmakuData.num(attack, 'speed', 200) * K;
				if (chargeState == 0)
				{
					var dx:Float = chargeX - boss.cx;
					var dy:Float = chargeY - boss.cy;
					var d:Float = Math.sqrt(dx * dx + dy * dy);
					if (d <= speed * dt)
					{
						boss.cx = chargeX;
						boss.cy = chargeY;
						chargeState = 1;
						chargeTimer = 0;
						for (e in engines) e.reset();
					}
					else
					{
						boss.cx += dx / d * speed * dt;
						boss.cy += dy / d * speed * dt;
					}
				}
				else
				{
					chargeTimer += dt;
					if (chargeTimer >= DanmakuData.num(attack, 'pause', 1)) aimCharge();
				}
			default:
		}
	}

	/** El siguiente sitio de la embestida: donde esta ella, sin bajar de `low` (pixeles de ToD) para no echarsele encima. */
	function aimCharge()
	{
		chargeState = 0;
		chargeX = FlxMath.bound(player.x, 24 * K, FIELD_W - 24 * K);
		chargeY = FlxMath.bound(player.y, 40 * K, DanmakuData.num(attack, 'low', 150) * K);
	}

	/** Los acompanantes de la fase: `partners` [{boss | frames, x, y (desplazamiento de ToD), mirror, spin (rad/s), patterns}]. */
	function startPartners(ph:Dynamic)
	{
		partners = [];
		var list:Array<Dynamic> = DanmakuData.list(ph, 'partners');
		for (i in 0...partnerSprites.length)
		{
			var spr:DmTarget = partnerSprites[i];
			if (i >= list.length)
			{
				if (spr.visible) burst(spr.cx, spr.cy, bossColor(), 10);
				spr.open = spr.visible = false;
				continue;
			}
			var p:Dynamic = list[i];
			var look:String = DanmakuData.str(p, 'boss', 'rumiadark');
			spr.animation.destroyAnimations();
			spr.animation.addByPrefix('idle', DanmakuData.str(p, 'frames', 'boss_${look}_'), 8, true);
			spr.animation.play('idle');
			spr.updateHitbox();
			spr.flipX = Reflect.field(p, 'mirror') == true;
			var dx:Float = DanmakuData.num(p, 'x', 0) * K;
			var dy:Float = DanmakuData.num(p, 'y', 0) * K;
			if (!spr.visible)
			{
				spr.cx = boss.cx;
				spr.cy = boss.cy;
				burst(boss.cx + dx, boss.cy + dy, bossColor(), 10);
			}
			spr.visible = spr.open = true;
			partners.push({
				sprite: spr,
				dx: dx,
				dy: dy,
				spin: DanmakuData.num(p, 'spin', 0),
				turn: 0,
				engines: [for (name in DanmakuData.list(p, 'patterns')) if (DanmakuData.pattern(name) != null) new DmEngine(DanmakuData.pattern(name))]
			});
		}
	}

	function hidePartners()
	{
		for (spr in partnerSprites)
		{
			if (spr.visible) burst(spr.cx, spr.cy, bossColor(), 12);
			spr.open = spr.visible = false;
		}
		partners = [];
	}

	function updatePartners(dt:Float)
	{
		for (pt in partners)
		{
			pt.turn += pt.spin * dt;
			var c:Float = Math.cos(pt.turn);
			var sn:Float = Math.sin(pt.turn);
			var tx:Float = boss.cx + pt.dx * c - pt.dy * sn;
			var ty:Float = boss.cy + pt.dx * sn + pt.dy * c;
			var k:Float = Math.min(1, dt * 5);
			pt.sprite.cx += (tx - pt.sprite.cx) * k;
			pt.sprite.cy += (ty - pt.sprite.cy) * k;
			pt.sprite.animation.update(dt);
			pt.sprite.blink(dt);
			pt.sprite.place();
		}
	}

	function bossEnter(isMid:Bool = false)
	{
		phase = 'enter';
		mid = isMid;
		if (mid)
		{
			midStartTime = stageTime;
			attacks = DanmakuData.list(midboss, 'phases');
			bossName.text = DanmakuData.str(midboss, 'name', '');
		}
		else startBossMusic();
		for (e in enemies.members) if (e != null && e.exists) killEnemy(e, false);
		clearBullets(true);
		for (it in items.members) if (it != null && it.exists) it.attract = true;
		boss.visible = true;
		boss.cx = FIELD_W / 2;
		boss.cy = -40;
		moveBossTo(FIELD_W / 2, BOSS_Y, 1.4);
		phaseTimer = 1.8;
	}

	/** Al llegar la jefa (no la intermedia), su tema: el del nivel baja en 1 s mientras el suyo sube (punto 28 / P11 del plan de correcciones). */
	function startBossMusic()
	{
		if (bossMusicOn) return;
		bossMusicOn = true;
		var key:String = DanmakuData.str(data, 'musicBoss', '');
		if (key == '') return;
		var old:FlxSound = FlxG.sound.music;
		if (old != null)
		{
			FlxG.sound.music = null;
			old.fadeOut(1, 0, function(_) old.stop());
		}
		FlxG.sound.playMusic(Paths.music(key), 0);
		FlxG.sound.music.fadeIn(1, 0, 0.8);
		musicText.text = 'Music:\n' + DanmakuData.str(data, 'bossTitle', '');
	}

	function startFight()
	{
		startAttack(#if debug startAttackIndex > -1 ? Std.int(Math.min(startAttackIndex, attacks.length - 1)) : #end 0);
	}

	function moveBossTo(x:Float, y:Float, time:Float)
	{
		bossFromX = boss.cx;
		bossFromY = boss.cy;
		bossToX = x;
		bossToY = y;
		bossMoveTime = 0;
		bossMoveLength = time;
	}

	function moveBoss(dt:Float)
	{
		if (bossMoveLength <= 0) return;
		bossMoveTime = Math.min(bossMoveLength, bossMoveTime + dt);
		var t:Float = FlxEase.quadInOut(bossMoveTime / bossMoveLength);
		boss.cx = bossFromX + (bossToX - bossFromX) * t;
		boss.cy = bossFromY + (bossToY - bossFromY) * t;
		if (bossMoveTime >= bossMoveLength) bossMoveLength = 0;
	}

	/**
	 * Bono de una carta capturada (decision mia, 22/12/2026): 1.000.000 + 100.000 por numero de castillo + 250.000 por cada carta anterior de la
	 * jefa; al capturarla baja del 100 % al 30 % a lo largo de su tiempo (`spellBonus`). Sin morir ni usar bomba durante la carta.
	 */
	function baseBonus():Float
	{
		var castle:Int = levelId.startsWith('castle') ? Std.parseInt(levelId.substr(6)) : 1;
		var before:Int = 0;
		for (i in 0...attackIndex) if (DanmakuData.str(attacks[i], 'name', '') != '') before++;
		return 1000000 + 100000 * castle + 250000 * before;
	}

	/** `12.3s`, con un decimal. */
	static function seconds(t:Float):String
		return Std.string(Math.floor(t * 10) / 10) + (Math.floor(t * 10) % 10 == 0 ? '.0' : '') + 's';

	function startAttack(index:Int)
	{
		attackIndex = index;
		attack = attacks[index];
		#if debug
		if (bot) trace('bot: ataque $index, poder ${Math.round(player.power * 100) / 100}, segundo ${Math.round(stageTime)}, golpes $botHits, canales de sonido ${@:privateAccess openfl.media.SoundMixer.__soundChannels.length}, vidas $lives, bombas $bombs');
		#end
		phase = 'attack';
		attackTime = 0;
		boss.hp = boss.maxHp = DanmakuData.num(attack, 'hp', 600);
		boss.open = true;
		attackLimit = DanmakuData.num(attack, 'time', 30);
		bossMoveTimer = 0;
		lastTick = -1;
		engines = enginesFor(DanmakuData.list(attack, 'patterns'));
		cycleSets = DanmakuData.list(attack, 'cycle');
		cycleIndex = 0;
		cycleTimer = 0;
		if (cycleSets.length > 0) engines = enginesFor(cycleSets[0]);
		// el desfile: otro jefe y otro nombre en esta fase
		var look:String = mid ? '' : DanmakuData.str(attack, 'boss', '');
		if (look != bossLook)
		{
			burst(boss.cx, boss.cy, FlxColor.WHITE, 16);
			bossLook = look;
		}
		var who:String = DanmakuData.str(attack, 'who', '');
		if (who != '') bossName.text = who;
		var at:Array<Dynamic> = DanmakuData.list(attack, 'at');
		if (at.length > 1) moveBossTo(at[0] * K, at[1] * K, 1);
		moveSide = 1;
		moveStop = 0;
		ellipseAngle = -Math.PI / 2;
		if (DanmakuData.str(attack, 'move', '') == 'charge')
		{
			aimCharge();
			chargeState = 1;
			chargeTimer = 0;
		}
		startPartners(attack);
		veil = Reflect.field(attack, 'veil');
		if (veil != null)
		{
			darkR = 0;
			darkX = boss.cx;
			darkY = boss.cy;
			lanternTimer = 1;
			riseTimer = 0;
			dark.visible = true;
			dark.alpha = 1;
		}
		var name:String = DanmakuData.str(attack, 'name', '');
		isSpell = name.length > 0;
		spellTagTime = -1;
		spellTag.visible = barFlash.visible = false;
		// el paso de un ataque normal a su carta (misma barra): aviso «SPELL CARD» junto a la barra (22/12/2026, ux-12)
		if (isSpell && index > 0 && DanmakuData.str(attacks[index - 1], 'name', '') == '' && barOf(index - 1) == barOf(index))
			spellTagTime = 0;
		// como en ToD: el jefe se carga al empezar y al declarar cada carta
		playFx(chargeFx);
		FlxG.sound.play(Paths.sound('danmaku/boss_charge'), 0.6);
		captured = bombTime < 0;
		showBossBar(true);
		updateBossBar(index, 1);
		for (o in [spellText, spellBig, bonusText, historyText]) FlxTween.cancelTweensOf(o);
		if (isSpell)
		{
			FlxG.sound.play(Paths.sound('danmaku/spell'), 0.7);
			declareSpell(name);
			spellBonus = baseBonus();
			DanmakuData.recordCardTry(levelId, name);
			var history:Array<Int> = DanmakuData.cardHistory(levelId, name);
			historyText.text = 'History ' + history[0] + ' / ' + history[1];
		}
		else spellText.visible = spellBig.visible = bonusText.visible = historyText.visible = false;
	}

	function endAttack(killed:Bool)
	{
		boss.open = false;
		veil = null;
		var last:Bool = attackIndex >= attacks.length - 1;
		var next:Dynamic = last ? null : attacks[attackIndex + 1];
		if (last || DanmakuData.list(next, 'partners').length == 0) hidePartners();
		clearBullets(true);
		playFx(hurtFx);
		if (killed) FlxG.sound.play(Paths.sound('danmaku/kill'), 0.7);
		// lo que dice `drops` de la fase; si se acaba el tiempo, solo el poder. Todo va solo hacia ella
		var drops:Dynamic = Reflect.field(attack, 'drops');
		for (kind => name in ITEM_NAMES)
			if (killed || kind == ITEM_POWER || kind == ITEM_BIG_POWER)
				for (i in 0...Std.int(DanmakuData.num(drops, name, 0))) dropItem(boss.cx, boss.cy, kind, 24);
		if (isSpell)
		{
			if (killed && captured)
			{
				score += spellBonus;
				runCaptured++;
				DanmakuData.recordCardCapture(levelId, DanmakuData.str(attack, 'name', ''));
				FlxG.sound.play(Paths.sound('danmaku/capture'), 0.7);
				showCenter('Get Spell Card Bonus!!', '+' + formatScore(spellBonus) + '\nCLEAR TIME  ' + seconds(attackTime), 2.2, '', PAL_BOSS);
			}
			else
				showCenter('Bonus Failed', killed ? 'You were hit or used a bomb' : 'Time over  ' + seconds(attackTime), 1.8, '', PAL_OFF);
		}
		for (it in items.members) if (it != null && it.exists) it.attract = true;
		spellText.visible = spellBig.visible = bonusText.visible = historyText.visible = false;
		if (isSpell) spellBgFade = -1;
		engines = [];

		if (attackIndex >= attacks.length - 1 && mid)
		{
			phase = 'leave';
			phaseTimer = 1.4;
			showBossBar(false);
			moveBossTo(boss.cx, -50, 1.3);
			return;
		}
		if (attackIndex >= attacks.length - 1)
		{
			phase = 'dying';
			phaseTimer = 1.6;
			showBossBar(false);
			FlxG.sound.play(Paths.sound('danmaku/boss_die'), 0.8);
			camField.shake(0.012, 1.6);
			return;
		}
		phase = 'break';
		phaseTimer = 1.6;
		moveBossTo(FIELD_W / 2, BOSS_Y, 1.2);
	}

	function damageBoss(amount:Float)
	{
		if (phase != 'attack') return;
		// la barra no baja durante el primer segundo de cada ataque (en el genero el jefe es invulnerable al declarar)
		if (attackTime < 1) return;
		boss.damage(amount);
		if (boss.hp > 0) return;
		boss.hp = 0;
		endAttack(true);
	}

	// ------------------------------------------------------------------------------------------- enemigos
	function updateEnemies(dt:Float, steps:Int)
	{
		for (e in enemies.members)
		{
			if (e == null || !e.exists) continue;
			e.animation.update(dt);
			e.blink(dt);
			if (e.walk(dt))
			{
				FlxG.sound.play(Paths.sound('danmaku/mandragora'), 0.6);
				var ring:DmRing = rings.recycle(DmRing, function() return new DmRing());
				ring.start(e.cx, e.cy);
			}
			if (e.gone(FIELD_W, FIELD_H))
			{
				e.kill();
				continue;
			}
			e.open = e.cy > -6 && e.cy < FIELD_H + 6 && e.cx > -6 && e.cx < FIELD_W + 6;
			if (phase == 'waves' && e.cy > 4 && e.cy < FIELD_H * 0.8 && e.cx > -8 && e.cx < FIELD_W + 8)
				for (i in 0...steps) runEngines(e.engines, e.cx, e.cy, patternClock + (steps - 1 - i) * DmEngine.STEP);
			if (e.freeze > 0 && dist2(e.cx, e.cy, player.x, player.y) <= e.freeze * e.freeze * K * K) frozenTime = FREEZE_TIME;
			if (vulnerable() && dist2(e.cx, e.cy, player.x, player.y) < 64) hitPlayer();
		}
	}

	function damageEnemy(e:DmEnemy, amount:Float)
	{
		e.damage(amount);
		if (e.hp > 0)
		{
			hitSound('danmaku/damage');
			return;
		}
		killEnemy(e, true);
	}

	function killEnemy(e:DmEnemy, drop:Bool)
	{
		e.kill();
		boom(e.cx, e.cy);
		if (!drop) return;
		score += Math.round(e.maxHp * 100);
		FlxG.sound.play(Paths.sound('danmaku/kill'), 0.45);
		var names:Array<String> = DmEnemy.DROPS.get(e.kind);
		if (names != null) for (name in names) dropItem(e.cx, e.cy, ITEM_NAMES.indexOf(name), 10);
	}

	// ------------------------------------------------------------------------------------------- balas
	/** Un paso de 1/60 de los patrones de (x, y). `late`: lo que hace que toco ese paso, para que las balas salgan ya en su sitio. */
	function runEngines(list:Array<DmEngine>, x:Float, y:Float, late:Float)
	{
		var fired:Bool = false;
		var spawn = function(p:DmPattern, bx:Float, by:Float, angle:Float, speed:Float):DmBullet return spawnBullet(p, bx, by, angle, speed, late);
		for (e in list)
			if (e.step(x, y, player.x, player.y, spawn)) fired = true;
		if (!fired || bulletSoundTimer > 0) return;
		bulletSoundTimer = 0.09;
		FlxG.sound.play(Paths.sound('danmaku/bullet'), 0.22);
	}

	function spawnBullet(p:DmPattern, x:Float, y:Float, angle:Float, speed:Float, late:Float = 0):DmBullet
	{
		// los laseres no son balas: la velocidad del circulo de laseres es su retraso
		if (p.type == 'laser-circle' || p.type == 'lullaby-laser')
		{
			var l:DmLaser = lasers.recycle(DmLaser, function() return new DmLaser());
			if (p.type == 'laser-circle') l.startCircle(p, x, y, angle, speed, FIELD_W, FIELD_H);
			else l.startLullaby(p, x, y, FIELD_W, FIELD_H);
			return null;
		}
		if (bulletCount >= MAX_BULLETS) return null;
		bulletCount++;
		// por encima de las demas: las sombras, la sombra que crece y la flor de Mystia
		var top:Bool = p.bullet == 'shadow' || p.bullet == 'burstshadow' || p.bullet == 'purpleflower';
		var b:DmBullet = (top ? veils : bullets).recycle(DmBullet, function() return new DmBullet(atlas));
		b.start(p, x, y, angle, speed);
		if (p.bullet == 'purpleflower') b.flower(FIELD_W);
		if (b.bubble > 0) bubbleCount++;
		if (late > 0) b.fly(late, FIELD_W);
		return b;
	}

	// las balas que sueltan otras (DmBullet.emits): sus patrones, hechos una vez
	static final STAR:Dynamic = {type: 'aimed', bullet: 'star', color: 'yellow'};
	static final FEATHER:Dynamic = {type: 'aimed', bullet: 'feather', color: 'white'};

	static var trailDots:Map<String, DmPattern> = new Map();

	function trailDot(color:String):DmPattern
	{
		if (!trailDots.exists(color)) trailDots.set(color, new DmPattern({type: 'aimed', bullet: 'traildot', color: color}));
		return trailDots.get(color);
	}

	/** Lo que sueltan ahora la estela, los orbes, las balas de canon y los faroles. */
	function emitFrom(b:DmBullet)
	{
		if (b.kind == 'lasertrail')
		{
			for (k in 0...b.emits) spawnBullet(trailDot(b.tone), b.cx, b.cy, 0, 0);
			return;
		}
		if (b.star != null)
		{
			for (k in 0...b.emits)
			{
				var a:Float = Math.isNaN(b.star[3]) ? Math.atan2(b.cy - b.orbitY, b.cx - b.orbitX) : b.star[3] + b.emitted * b.star[4];
				var st:DmBullet = spawnBullet(DmPattern.make(STAR), b.cx, b.cy, a, 0);
				if (st != null) st.waitThenGo(a, b.star[0], b.star[1], b.star[2]);
				b.emitted++;
			}
			if (b.emitted >= b.emitLeft) b.kill();
			return;
		}
		var c:Dynamic = b.cfg;
		if (b.kind == 'cannonball')
		{
			if (b.exploded)
			{
				explodeCannon(b);
				return;
			}
			// CannonballBullet.ts: helices de arroz naranja que salen despacio, esperan y aceleran
			var count:Int = Std.int(DanmakuData.num(c, 'helixCount', 6));
			var init:Float = DanmakuData.num(c, 'helixInitSpeed', 8);
			var rice:DmPattern = DmPattern.make({
				type: 'aimed',
				bullet: 'rice',
				color: 'orange',
				speedProfile: [
					{speed: init, duration: DanmakuData.num(c, 'helixAccelDelay', 1.5)},
					{speed: DanmakuData.num(c, 'helixTargetSpeed', 40), duration: DanmakuData.num(c, 'helixAccelDuration', 0.5)}
				]
			});
			for (k in 0...b.emits)
			{
				var base:Float = DanmakuData.num(c, 'helixBaseAngle', 0) + b.emitted * DanmakuData.num(c, 'helixAngleStep', Math.PI / 12);
				for (i in 0...count) spawnBullet(rice, b.cx, b.cy, base + i / count * Math.PI * 2, init);
				b.emitted++;
			}
			return;
		}
		if (b.kind == 'lantern')
		{
			// el farol de Rumia: un anillo de arroz amarillo y, si lo dice la fase, una rafaga de bolas hacia ella
			var n:Int = Std.int(DanmakuData.num(c, 'ring', 15));
			var sp:Float = DanmakuData.num(c, 'ringSpeed', 40);
			var ring:DmPattern = DmPattern.make({type: 'aimed', bullet: 'rice', color: 'yellow'});
			var from:Float = FlxG.random.float(0, Math.PI * 2);
			for (i in 0...n) spawnBullet(ring, b.cx, b.cy, from + i / n * Math.PI * 2, sp);
			var balls:Int = Std.int(DanmakuData.num(c, 'balls', 0));
			var ball:DmPattern = DmPattern.make({type: 'aimed', bullet: 'ball', color: 'yellow'});
			var aim:Float = Math.atan2(player.y - b.cy, player.x - b.cx);
			for (i in 0...balls) spawnBullet(ball, b.cx, b.cy, aim, 60 + i * 15);
		}
	}

	/** La bala de canon estalla: laseres ovalados en circulo, la onda (la de las mandragoras) y el fuego. */
	function explodeCannon(b:DmBullet)
	{
		var c:Dynamic = b.cfg;
		var n:Int = Std.int(DanmakuData.num(c, 'laserCount', 8));
		var oval:DmPattern = DmPattern.make({type: 'aimed', bullet: 'ovallaser', color: 'orange'});
		var from:Float = DanmakuData.num(c, 'laserAngleOffset', 0);
		for (i in 0...n) spawnBullet(oval, b.cx, b.cy, from + i / n * Math.PI * 2, DanmakuData.num(c, 'laserSpeed', 80));
		var ring:DmRing = rings.recycle(DmRing, function() return new DmRing());
		ring.start(b.cx, b.cy);
		var fx:FlxSprite = fires.recycle(FlxSprite, function()
		{
			var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/effects/cannonfire'), true, 80, 80);
			spr.animation.add('play', [for (i in 0...8) i], 20, false);
			spr.animation.finishCallback = function(_) spr.kill();
			spr.antialiasing = false;
			return spr;
		});
		fx.animation.play('play', true);
		fx.setPosition(Math.round(b.cx - 40), Math.round(b.cy - 40));
		FlxG.sound.play(Paths.sound('danmaku/cannonball'), 0.45);
		b.kill();
	}

	/** Distancia al cuadrado de (x, y) al segmento de media longitud `half` centrado en la bala (los laseres ovalados). */
	static function capsule2(b:DmBullet, x:Float, y:Float):Float
	{
		var dx:Float = Math.cos(b.dir);
		var dy:Float = Math.sin(b.dir);
		var t:Float = FlxMath.bound((x - b.cx) * dx + (y - b.cy) * dy, -b.capsule, b.capsule);
		var qx:Float = b.cx + dx * t - x;
		var qy:Float = b.cy + dy * t - y;
		return qx * qx + qy * qy;
	}

	/** Los laseres: el circulo avisa y quema; la nana sigue al jefe y suelta plumas hacia donde se fijo. */
	function updateLasers(dt:Float)
	{
		for (l in lasers.members)
		{
			if (l == null || !l.exists) continue;
			if (l.lullaby)
			{
				l.ox = boss.cx;
				l.oy = boss.cy;
			}
			if (l.step(dt, player.hitX, player.hitY))
				FlxG.sound.play(Paths.sound(l.lullaby ? 'danmaku/mystiasweep' : 'danmaku/laser'), l.lullaby ? 0.5 : 0.3);
			if (!l.exists) continue;
			if (l.feathers > 0)
			{
				var p:DmPattern = l.pattern;
				for (k in 0...l.feathers)
					spawnBullet(DmPattern.make(FEATHER), l.ox, l.oy, l.dir + (FlxG.random.float() - 0.5) * p.n('featherSpread', 0.35), p.n('featherSpeed', 130));
			}
			if (l.harmful && vulnerable() && l.distanceTo(player.hitX, player.hitY) <= HITBOX_RADIUS + 1.5) hitPlayer();
		}
	}

	/** La oscuridad: crece desde donde empezo, caen faroles que dan luz y suben bolas moradas desde abajo (Rumia.ts, fase 4). */
	function updateVeil(dt:Float)
	{
		if (veil == null)
		{
			if (!dark.visible) return;
			dark.alpha -= dt * 2;
			if (dark.alpha <= 0) dark.visible = false;
			return;
		}
		darkR += DanmakuData.num(veil, 'grow', 220) * K * dt;
		if (phase == 'attack')
		{
			lanternTimer -= dt;
			if (lanternTimer <= 0 && DanmakuData.num(veil, 'lanterns', 3) > 0)
			{
				lanternTimer = DanmakuData.num(veil, 'lanterns', 3);
				var l:DmBullet = spawnBullet(DmPattern.make({type: 'aimed', bullet: 'lantern', color: 'yellow'}), (20 + FlxG.random.float() * 216) * K, -24 * K,
					Math.PI / 2, 28);
				if (l != null) l.lantern(veil);
			}
			var rise:Float = DanmakuData.num(veil, 'rise', 1.5);
			riseTimer -= dt;
			if (rise > 0 && riseTimer <= 0)
			{
				riseTimer = rise;
				var b:DmBullet = spawnBullet(DmPattern.make({type: 'aimed', bullet: 'ball', color: 'purple'}), (10 + FlxG.random.float() * 236) * K, 290 * K,
					-Math.PI / 2, 18);
				if (b != null)
				{
					b.plain();
					b.noBounds = 4;
				}
			}
		}
		drawDark();
	}

	var lights:Array<Float> = [];

	function drawDark()
	{
		lights.resize(0);
		for (b in bullets.members)
			if (b != null && b.exists && b.kind == 'lantern')
			{
				lights.push(b.cx);
				lights.push(b.cy);
				lights.push(LANTERN_LIGHT * K);
			}
		lights.push(player.x);
		lights.push(player.y);
		lights.push(PLAYER_LIGHT * K);
		// el farol de Rumia (castillo 4): la luz la lleva el jefe
		var bossLight:Float = DanmakuData.num(veil, 'bossLight', 0);
		if (bossLight > 0)
		{
			lights.push(boss.cx);
			lights.push(boss.cy);
			lights.push(bossLight * K);
		}
		var bmp:openfl.display.BitmapData = dark.pixels;
		bmp.lock();
		var w:Int = bmp.width;
		var h:Int = bmp.height;
		for (j in 0...h)
		{
			var py:Float = (j + 0.5) * DARK_CELL;
			for (i in 0...w)
			{
				var px:Float = (i + 0.5) * DARK_CELL;
				var ddx:Float = px - darkX;
				var ddy:Float = py - darkY;
				var a:Float = FlxMath.bound((darkR - Math.sqrt(ddx * ddx + ddy * ddy)) / 14, 0, 1) * DARK_ALPHA;
				var k:Int = 0;
				while (a > 0 && k < lights.length)
				{
					var lx:Float = px - lights[k];
					var ly:Float = py - lights[k + 1];
					var r:Float = lights[k + 2];
					var d:Float = Math.sqrt(lx * lx + ly * ly);
					if (d < r) a *= FlxMath.bound((d - r * 0.55) / (r * 0.45), 0, 1);
					k += 3;
				}
				bmp.setPixel32(i, j, (Std.int(a * 255) << 24) | 0x06000C);
			}
		}
		bmp.unlock();
		dark.dirty = true;
	}

	/** El empuje del viento (pixeles de nuestro campo por segundo): va y viene cada `period` s. */
	function windNow():Float
	{
		if (windForce == 0 || phase == 'talk' || phase == 'clear' || phase == 'over') return 0;
		return windForce * K * Math.sin(stageTime / windPeriod * Math.PI * 2);
	}

	function updateFlakes(dt:Float)
	{
		if (flakes.length == 0) return;
		var push:Float = windForce * K * Math.sin(stageTime / windPeriod * Math.PI * 2) * 1.6;
		for (f in flakes)
		{
			f.x += push * dt;
			f.y += f.health * dt;
			if (f.y > FIELD_H) f.y -= FIELD_H + 4;
			if (f.x < -4) f.x += FIELD_W + 8;
			if (f.x > FIELD_W + 4) f.x -= FIELD_W + 8;
		}
	}

	/** Las burbujas se parten a disparos: de la grande salen dos medianas y de cada una, dos pequenas (BubbleBullet.ts). */
	function hitBubble(b:DmBullet, amount:Float)
	{
		if (!b.exists) return;
		b.hp -= amount;
		if (b.hp > 0) return;
		b.kill();
		spark(b.cx, b.cy, 0xFFA0E0FF);
		if (b.bubble < 2) return;
		for (side in [-0.3, 0.3])
		{
			var child:DmBullet = spawnBullet(b.pattern, b.cx, b.cy, b.dir + side, b.speed);
			if (child != null) child.setBubble(b.bubble - 1);
		}
	}

	function vulnerable():Bool
		return invuln <= 0 && dying <= 0 && phase != 'talk' && phase != 'clear' && phase != 'over' && phase != 'dying';

	var morphing:Array<DmBullet> = [];
	var morphCounts:Array<Int> = [];
	var emitters:Array<DmBullet> = [];

	function updateBullets(dt:Float)
	{
		bulletCount = bubbleCount = 0;
		morphing.resize(0);
		morphCounts.resize(0);
		emitters.resize(0);
		for (group in [bullets, veils])
			for (b in group.members)
			{
				if (b == null || !b.exists) continue;
				bulletCount++;
				if (b.bubble > 0) bubbleCount++;
				b.fly(dt, FIELD_W);
				if (!b.exists) continue;
				if (b.emits > 0 || b.exploded) emitters.push(b);
				var n:Int = b.morphStep(dt);
				if (n > 0 || (b.morphDone() && b.pattern.morphDeactivate))
				{
					morphing.push(b);
					morphCounts.push(n);
					if (b.morphDone() && b.pattern.morphDeactivate) continue;
				}
				if (b.noBounds <= 0 && (b.cx < -40 || b.cx > FIELD_W + 40 || b.cy < -50 || b.cy > FIELD_H + 40))
				{
					b.kill();
					continue;
				}
				if (b.harmless) continue;
				var d2:Float = b.capsule > 0 ? capsule2(b, player.hitX, player.hitY) : dist2(b.cx, b.cy, player.hitX, player.hitY);
				if (b.freeze > 0 && d2 <= b.freeze * b.freeze * K * K) frozenTime = FREEZE_TIME;

				if (!vulnerable()) continue;
				// como en ToD: el punto de impacto (radio 1) contra el circulo de choque de la bala
				var hitR:Float = HITBOX_RADIUS + b.radius;
				if (d2 <= hitR * hitR)
				{
					b.kill();
					hitPlayer();
					continue;
				}
				var grazeR:Float = b.radius + GRAZE_RADIUS;
				if (!b.grazed && d2 < grazeR * grazeR)
				{
					b.grazed = true;
					graze++;
					score += 500;
					if (grazeSoundTimer <= 0)
					{
						grazeSoundTimer = 0.05;
						FlxG.sound.play(Paths.sound('danmaku/graze'), 0.35);
						var sp:FlxSprite = spark(player.x + FlxG.random.float(-4, 4), player.y + FlxG.random.float(-4, 4), FlxColor.WHITE);
						sp.velocity.set(FlxG.random.float(-60, 60), FlxG.random.float(-60, 60));
					}
				}
			}
		// las que se convierten en otras (fuera del bucle: reaprovecha los sprites)
		var spawn = function(p:DmPattern, bx:Float, by:Float, angle:Float, speed:Float):DmBullet return spawnBullet(p, bx, by, angle, speed);
		for (i in 0...morphing.length)
		{
			var b:DmBullet = morphing[i];
			for (k in 0...morphCounts[i])
				DmEngine.morphInto(b.pattern.morph, b.cx, b.cy, player.x, player.y, b.morphShots - morphCounts[i] + k, b.shot, spawn);
			if (b.morphDone() && b.pattern.morphDeactivate) b.kill();
		}
		for (b in emitters) if (b.exists) emitFrom(b);
	}

	/** El grito de las mandragoras: la onda crece hasta RING_RADIUS y golpea al pasar (ShockwaveBullet.ts). */
	function updateRings(dt:Float)
	{
		for (r in rings.members)
		{
			if (r == null || !r.exists) continue;
			r.time += dt;
			if (r.time >= RING_TIME)
			{
				r.kill();
				continue;
			}
			var grown:Float = Math.min(1, r.time / RING_GROW);
			var radius:Float = (1 - (1 - grown) * (1 - grown)) * RING_RADIUS;
			r.grow(radius / RING_RADIUS, 1 - r.time / RING_TIME * 0.7);
			var d:Float = Math.sqrt(dist2(r.cx, r.cy, player.hitX, player.hitY));
			if (vulnerable() && d + HITBOX_RADIUS >= radius - 6 && d - HITBOX_RADIUS <= radius) hitPlayer();
		}
	}

	/** Borra las balas (con una chispita); `toItems` las convierte en puntos que van solos hacia ella. */
	function clearBullets(toItems:Bool)
	{
		var n:Int = 0;
		for (b in bullets.members)
		{
			if (b == null || !b.exists) continue;
			if (toItems && n++ % 4 == 0)
			{
				var it:DmItem = spawnItem(b.cx, b.cy, ITEM_POINT, 0);
				if (it != null) it.attract = true;
			}
			else if (FlxG.random.bool(20)) spark(b.cx, b.cy, FlxColor.WHITE);
			b.kill();
		}
		for (v in veils.members) if (v != null && v.exists) v.kill();
		for (l in lasers.members) if (l != null && l.exists) l.kill();
		for (r in rings.members) if (r != null && r.exists) r.kill();
		bubbleCount = 0;
	}

	// ------------------------------------------------------------------------------------------- objetos
	/** Suelta un objeto que salta un poco hacia arriba. Con el poder al maximo, los de poder salen de puntos. */
	function dropItem(x:Float, y:Float, kind:Int, spread:Float)
	{
		if (player.power >= MAX_POWER && kind == ITEM_POWER) kind = ITEM_POINT;
		else if (player.power >= MAX_POWER && kind == ITEM_BIG_POWER) kind = ITEM_BIG_POINT;
		spawnItem(x + FlxG.random.float(-spread, spread), y + FlxG.random.float(-spread, spread) * 0.5, kind, -(70 + FlxG.random.float(0, 50)),
			FlxG.random.float(-25, 25));
	}

	/**
	 * Un objeto. Con `vy` negativa sale lanzado hacia arriba girando (Item.ts de ToD) hasta que empieza a caer; luego cae
	 * despacio y recto, o va hacia ella si esta atraido.
	 */
	function spawnItem(x:Float, y:Float, kind:Int, vy:Float, vx:Float = 0):DmItem
	{
		if (items.countLiving() > 300) return null;
		var it:DmItem = items.recycle(DmItem, function() return new DmItem(atlas));
		it.kind = kind;
		it.frameTo('item_' + ITEM_NAMES[kind]);
		it.cx = Math.max(6, Math.min(FIELD_W - 6, x));
		it.cy = y;
		it.vx = vx;
		it.vy = vy;
		it.launching = vy < 0;
		it.spin = it.launching ? FlxG.random.sign() * FlxG.random.float(690, 1150) : 0;
		it.angle = 0;
		it.attract = false;
		it.place();
		return it;
	}

	function updateItems(dt:Float)
	{
		var autoCollect:Bool = player.y < COLLECT_LINE && phase != 'over';
		for (it in items.members)
		{
			if (it == null || !it.exists) continue;
			if (autoCollect) it.attract = true;
			if (it.launching)
			{
				it.vy += ITEM_GRAVITY * dt;
				it.cx = Math.max(6, Math.min(FIELD_W - 6, it.cx + it.vx * dt));
				it.cy += it.vy * dt;
				it.angle += it.spin * dt;
				if (it.vy >= 0)
				{
					it.launching = false;
					it.angle = 0;
				}
			}
			else if (it.attract && phase != 'over')
			{
				var a:Float = Math.atan2(player.y - it.cy, player.x - it.cx);
				it.cx += Math.cos(a) * 320 * dt;
				it.cy += Math.sin(a) * 320 * dt;
			}
			else it.cy += ITEM_FALL * dt;
			it.place();
			if (it.cy > FIELD_H + 12)
			{
				it.kill();
				continue;
			}
			var d2:Float = dist2(it.cx, it.cy, player.x, player.y);
			// de cerca ya van solos hacia ella
			if (!it.launching && d2 < 40 * 40) it.attract = true;
			if (phase != 'over' && d2 < 15 * 15)
			{
				it.kill();
				collect(it);
			}
		}
	}

	/** Poder: +0,05 o +0,25 (con el maximo, puntos fijos). Puntos: mas cuanto mas arriba (los grandes, 5 veces mas). */
	function collect(it:DmItem)
	{
		switch (it.kind)
		{
			case ITEM_LIFE:
				lives = Std.int(Math.min(MAX_LIVES, lives + 1));
				FlxG.sound.play(Paths.sound('danmaku/bomblife'), 0.6);
			case ITEM_BOMB:
				bombs = Std.int(Math.min(MAX_LIVES, bombs + 1));
				FlxG.sound.play(Paths.sound('danmaku/bomblife'), 0.6);
			case ITEM_POWER, ITEM_BIG_POWER:
				var big:Bool = it.kind == ITEM_BIG_POWER;
				var before:Int = Std.int(player.power);
				score += player.power < MAX_POWER ? (big ? 1000 : 100) : (big ? 5000 : 1000);
				// en centesimas: sumando 0,05 se quedaria en 3,9999
				player.power = Math.min(MAX_POWER, Math.round((player.power + (big ? POWER_BIG : POWER_SMALL)) * 100) / 100);
				if (Std.int(player.power) > before) FlxG.sound.play(Paths.sound('danmaku/power'), 0.5);
				else FlxG.sound.play(Paths.sound('danmaku/item'), 0.25);
			default:
				points++;
				var value:Float = it.attract || player.y < COLLECT_LINE ? 10000 : Math.round(3000 + 7000 * (1 - player.y / FIELD_H));
				score += Std.int(value * (it.kind == ITEM_BIG_POINT ? 5 : 1));
				FlxG.sound.play(Paths.sound('danmaku/item'), 0.25);
		}
	}

	// ------------------------------------------------------------------------------------------- efectos
	/** La explosion de ToD (80x80), en enemigos, sellos y el jefe. */
	function boom(x:Float, y:Float)
	{
		var fx:FlxSprite = booms.recycle(FlxSprite, function()
		{
			var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/effects/destruction'), true, 80, 80);
			spr.animation.add('play', [for (i in 0...8) i], 20, false);
			spr.animation.finishCallback = function(_) spr.kill();
			spr.antialiasing = false;
			return spr;
		});
		fx.animation.play('play', true);
		fx.setPosition(Math.round(x - 40), Math.round(y - 40));
	}

	function spark(x:Float, y:Float, color:FlxColor):FlxSprite
	{
		var s:FlxSprite = effects.recycle(FlxSprite, function()
		{
			var sp:FlxSprite = new FlxSprite();
			sp.frames = atlas;
			sp.animation.frameName = 'spark';
			sp.updateHitbox();
			sp.antialiasing = false;
			return sp;
		});
		s.animation.frameName = 'spark';
		s.scale.set(1, 1);
		s.updateHitbox();
		s.setPosition(x - 2, y - 2);
		s.color = color;
		s.alpha = 1;
		s.velocity.set(0, 0);
		FlxTween.cancelTweensOf(s);
		FlxTween.tween(s, {alpha: 0}, 0.35, {onComplete: function(_) s.kill()});
		return s;
	}

	function burst(x:Float, y:Float, color:FlxColor, count:Int)
	{
		for (i in 0...count)
		{
			var s:FlxSprite = spark(x, y, color);
			var a:Float = FlxG.random.float(0, Math.PI * 2);
			var sp:Float = FlxG.random.float(40, 140);
			s.velocity.set(Math.cos(a) * sp, Math.sin(a) * sp);
			s.scale.set(1.5, 1.5);
		}
	}

	/** El rotulo del centro: `label` (pequeno, dorado) y la raya solo si hay etiqueta; `sub` debajo del nombre. */
	function showCenter(title:String, sub:String, time:Float, label:String = '', titleColor:FlxColor = FlxColor.WHITE)
	{
		centerLabel.text = label;
		centerText.text = title;
		centerText.color = titleColor;
		subText.text = sub;

		// todo apilado y centrado en el campo, con la franja detras
		var parts:Array<FlxSprite> = [];
		var gaps:Array<Float> = [];
		if (label.length > 0)
		{
			parts.push(centerLabel);
			gaps.push(10);
			parts.push(centerLine);
			gaps.push(8);
		}
		parts.push(centerText);
		gaps.push(4);
		if (sub.length > 0)
		{
			parts.push(subText);
			gaps.push(0);
		}
		var total:Float = 0;
		for (i in 0...parts.length) total += parts[i].height + (i < parts.length - 1 ? gaps[i] : 0);
		var y:Float = FIELD_Y * 2 + FIELD_H - total / 2;
		centerBand.setGraphicSize(FIELD_W * 2, Std.int(total + 48));
		centerBand.updateHitbox();
		centerBand.y = y - 24;
		for (i in 0...parts.length)
		{
			parts[i].y = y;
			y += parts[i].height + gaps[i];
		}

		for (i in 0...centerParts.length)
		{
			var o:FlxSprite = centerParts[i];
			FlxTween.cancelTweensOf(o);
			o.visible = o == centerBand || parts.contains(o);
			o.alpha = 0;
			FlxTween.tween(o, {alpha: centerAlphas[i]}, 0.25);
			FlxTween.tween(o, {alpha: 0}, 0.5, {startDelay: time});
		}
	}

	/**
	 * Declarar una carta como en ToD: su nombre aparece grande en el centro, se queda 1,5 s y sube a la esquina de
	 * arriba, donde se queda en pequeno; el fondo de la carta aparece con un destello blanco.
	 */
	function declareSpell(name:String)
	{
		for (o in centerParts)
		{
			FlxTween.cancelTweensOf(o);
			o.alpha = 0;
		}
		spellText.text = name;
		spellText.visible = true;
		spellText.alpha = 0;
		spellBig.text = name;
		spellBig.visible = true;
		spellBig.alpha = 0;
		spellBig.y = FIELD_Y * 2 + FIELD_H - spellBig.height / 2;
		FlxTween.tween(spellBig, {alpha: 1}, 0.5);
		FlxTween.tween(spellBig, {y: FIELD_Y * 2 + 8, alpha: 0}, 0.8, {startDelay: 2, ease: FlxEase.quadIn});
		FlxTween.tween(spellText, {alpha: 1}, 0.4, {startDelay: 2.5});
		bonusText.visible = true;
		bonusText.alpha = 0;
		FlxTween.tween(bonusText, {alpha: 1}, 0.4, {startDelay: 2.5});
		historyText.visible = true;
		historyText.alpha = 0;
		FlxTween.tween(historyText, {alpha: 1}, 0.4, {startDelay: 2.5});

		spellBgFade = 1;
		spellFlashAlpha = 0.7;
	}

	function updateSpellBg(dt:Float)
	{
		if (spellFlashAlpha > 0) spellFlashAlpha = Math.max(0, spellFlashAlpha - SPELL_FLASH_DECAY * dt);
		spellFlash.visible = spellFlashAlpha > 0;
		spellFlash.alpha = spellFlashAlpha;
		if (spellBgFade != 0)
		{
			spellBgAlpha = FlxMath.bound(spellBgAlpha + spellBgFade * SPELL_FADE * dt, 0, 1);
			if (spellBgAlpha <= 0 || spellBgAlpha >= 1) spellBgFade = 0;
		}
		var on:Bool = spellBgAlpha > 0;
		spellBg1.visible = spellBg2.visible = spellVignette.visible = on;
		if (!on) return;
		spellBg1.angle += SPELL_ROT_1 * dt * 180 / Math.PI;
		spellBg2.angle += SPELL_ROT_2 * dt * 180 / Math.PI;
		spellBg1.alpha = spellBgAlpha;
		spellBg2.alpha = spellBgAlpha * 0.55;
		spellVignette.alpha = spellBgAlpha;
	}

	// ------------------------------------------------------------------------------------------- HUD
	/** Con comas de miles y sin ceros delante (21/12/2026, el usuario: «no tiene logica matematica»). */
	static function formatScore(v:Float):String
		return DanmakuData.commas(v);

	function updateHUD()
	{
		scoreText.text = formatScore(score);
		hiText.text = formatScore(Math.max(hiScore, score));
		var cents:Int = Math.round(player.power * 100);
		powerText.text = Std.int(cents / 100) + '.' + StringTools.lpad(Std.string(cents % 100), '0', 2) + ' / 4.00';
		grazeText.text = formatScore(graze);
		pointText.text = formatScore(points);
		for (i in 0...MAX_LIVES)
		{
			lifeGems[i].visible = i < lives;
			bombGems[i].visible = i < bombs;
		}
		if (phase == 'break')
		{
			// entre dos ataques la barra del siguiente se ve llena y su reloj, entero
			var next:Int = attackIndex + 1;
			updateBossBar(next, 1);
			setClock(DanmakuData.num(attacks[next], 'time', 30));
		}
		if (phase == 'attack')
		{
			updateBossBar(attackIndex, boss.hp / boss.maxHp);
			setClock(Math.max(0, attackLimit - attackTime));
			if (isSpell)
			{
				bonusText.text = captured ? 'Bonus ' + formatScore(spellBonus) : 'Bonus Failed';
				bonusText.color = captured ? PAL_BONUS : PAL_OFF;
			}
		}
	}

	// ------------------------------------------------------------------------------------------- ayudas y avisos (bloque 2 de la auditoria de UX, 22/12/2026)
	static inline final TAG_TIME:Float = 3.4; // lo que se ve el aviso «SPELL CARD» (con su entrada y su salida)
	static inline final TAG_FLASH:Float = 0.35; // el destello de la barra, solo con «Flashing Lights»
	static inline final HELP_TIME:Float = 3.5; // la linea de ayuda de la tarjeta de entrada
	static inline final HINT_TIME:Float = 4;

	/** Entra en `inT`, se queda y sale en los ultimos `outT` segundos de `total`: 0 a 1. */
	static function fadeIn(t:Float, inT:Float, total:Float, outT:Float):Float
		return FlxMath.bound(Math.min(t / inT, (total - t) / outT), 0, 1);

	/** Lo que se anima solo con el nivel en marcha (los menus y la cuenta atras lo paran porque `update` ni llega aqui): aviso, placa, LAST LIFE, aro y ayudas. */
	function updateExtras(dt:Float)
	{
		updatePlate();

		// «SPELL CARD» junto a la barra y, con Flashing Lights, un destello del tramo de la carta
		if (spellTagTime >= 0)
		{
			spellTagTime += dt;
			var a:Float = fadeIn(spellTagTime, 0.25, TAG_TIME, 0.6);
			spellTag.visible = a > 0 && bossName.visible;
			spellTag.alpha = a;
			spellTag.x = Math.max(barEdgeX + 6, bossName.x + bossName.textField.textWidth + 14);
			barFlash.visible = false;
			if (ClientPrefs.data.flashing && spellTagTime < TAG_FLASH && bossName.visible)
			{
				barFlash.setGraphicSize(Std.int(Math.max(1, barEdgeX - BAR_X)), BAR_H + 4);
				barFlash.updateHitbox();
				barFlash.setPosition(BAR_X, BAR_Y - 2);
				barFlash.alpha = 0.8 * (1 - spellTagTime / TAG_FLASH);
				barFlash.visible = true;
			}
			if (spellTagTime >= TAG_TIME)
			{
				spellTagTime = -1;
				spellTag.visible = barFlash.visible = false;
			}
		}

		// LAST LIFE: sin vidas de reserva, el rotulo en el panel y un marco rojo suave; fijo, sin parpadeo (se quita si se recupera una vida)
		var lastLife:Bool = lives <= 0 && phase != 'over' && phase != 'clear' && phase != 'dying' && outroTime < 0;
		lastLifeText.visible = lastLife;
		for (b in lastLifeFrame) b.visible = lastLife;

		// el aro al acabar la invulnerabilidad
		if (endRingTime >= 0)
		{
			endRingTime += dt;
			var t:Float = endRingTime / END_RING_TIME;
			if (t >= 1)
			{
				endRingTime = -1;
				endRing.visible = false;
			}
			else
			{
				var k:Float = 1 - (1 - t) * (1 - t);
				endRing.scale.set(1.9 - 0.9 * k, 1.9 - 0.9 * k);
				endRing.alpha = 0.95 * (1 - t * t);
				endRing.setPosition((FIELD_X + player.x) * 2 - endRing.width / 2, (FIELD_Y + player.y) * 2 - endRing.height / 2);
			}
		}

		// las ayudas de la primera vez: se ven un rato y se van
		if (helpTime >= 0)
		{
			helpTime += dt;
			var a:Float = fadeIn(helpTime, 0.25, HELP_TIME, 0.5);
			for (i in 0...helpParts.length) helpParts[i].alpha = helpAlphas[i] * a;
			helpLine1.alpha = helpLine2.alpha = a;
			if (helpTime >= HELP_TIME) hideHelp();
		}
		if (hintTime >= 0)
		{
			hintTime += dt;
			var a:Float = fadeIn(hintTime, 0.2, HINT_TIME, 0.5);
			for (i in 0...hintParts.length) hintParts[i].alpha = hintAlphas[i] * a;
			hintLine1.alpha = hintLine2.alpha = a;
			if (hintTime >= HINT_TIME) hideHelp();
		}
	}

	/** La placa oscura (negro al 65 %) detras del nombre de la carta, su bono y su History: del ancho del texto mas largo y con su transparencia. */
	function updatePlate()
	{
		var w:Float = 0;
		var a:Float = 0;
		var top:Float = 1e9;
		var bottom:Float = 0;
		for (t in [spellText, bonusText, historyText])
		{
			if (!t.visible || t.alpha <= 0 || t.text == '') continue;
			w = Math.max(w, t.textField.textWidth);
			a = Math.max(a, t.alpha);
			top = Math.min(top, t.y);
			bottom = Math.max(bottom, t.y + 22);
		}
		spellPlate.visible = a > 0;
		if (!spellPlate.visible) return;
		var right:Float = (FIELD_X + FIELD_W) * 2;
		var left:Float = right - 10 - w - 12;
		spellPlate.setGraphicSize(Std.int(right - left), Std.int(bottom - top + 8));
		spellPlate.updateHitbox();
		spellPlate.setPosition(left, top - 5);
		spellPlate.alpha = 0.65 * a;
	}

	/** Un aro blanco que se cierra alrededor de la jugable: ya se puede recibir un golpe otra vez. */
	function startEndRing()
	{
		if (endRing == null)
		{
			endRing = new FlxPieDial(0, 0, END_RING_RADIUS, FlxColor.WHITE, 40, CIRCLE, true, END_RING_RADIUS - 3);
			endRing.replaceColor(FlxColor.BLACK, FlxColor.TRANSPARENT);
			endRing.amount = 1;
			endRing.cameras = [camHUD];
			add(endRing);
		}
		endRingTime = 0;
		endRing.visible = true;
	}

	/** La linea de ayuda de la tarjeta de entrada (la primera vez que se juega cualquier danmaku), justo debajo de la tarjeta, con las teclas que tiene puestas. */
	function showEntryHelp()
	{
		var fx:Float = FIELD_X * 2;
		var y:Float = centerBand.y + centerBand.height;
		helpParts[0].setGraphicSize(FIELD_W * 2, 80);
		helpParts[0].updateHitbox();
		helpParts[0].setPosition(fx, y);
		helpParts[1].setPosition(fx, y);
		helpLine1.text = 'Hold ' + DanmakuKeys.one('dm_focus') + ': slow down, see your hitbox';
		// con el nombre de una tecla larga no cabria a 32 px (el campo mide 640): a 16, que tambien es nitido
		helpLine1.size = 32;
		if (helpLine1.textField.textWidth > FIELD_W * 2 - 40) helpLine1.size = 16;
		helpLine2.text = DanmakuKeys.one('dm_bomb') + ': bomb  ·  graze bullets for points';
		helpLine1.y = y + 8;
		helpLine2.y = y + 54;
		for (o in helpParts) o.visible = true;
		helpLine1.visible = helpLine2.visible = true;
		helpTime = 0;
		updateExtras(0);
	}

	/** La pista del primer golpe: una sola vez en toda la partida. Dice que solo el punto pequeno del centro recibe golpes y, si no se ha usado FOCUS, como verlo. */
	function showHitHint()
	{
		hintShown = true;
		if (DanmakuData.helpSeen('hit')) return;
		DanmakuData.markHelp('hit');
		var fx:Float = FIELD_X * 2;
		hintLine1.text = 'Only the small dot can be hit';
		hintLine2.text = usedFocus ? 'It sits at the center of your character' : 'Hold ' + DanmakuKeys.one('dm_focus') + ' to show it at the center of your character';
		var w:Float = Math.max(hintLine1.textField.textWidth, hintLine2.textField.textWidth) + 56;
		var h:Float = 80;
		var x:Float = fx + FIELD_W - w / 2;
		var y:Float = 460;
		hintParts[0].setGraphicSize(Std.int(w + 4), Std.int(h + 4));
		hintParts[0].updateHitbox();
		hintParts[0].setPosition(x - 2, y - 2);
		hintParts[1].setGraphicSize(Std.int(w), Std.int(h));
		hintParts[1].updateHitbox();
		hintParts[1].setPosition(x, y);
		hintLine1.y = y + 8;
		hintLine2.y = y + 54;
		for (o in hintParts) o.visible = true;
		hintLine1.visible = hintLine2.visible = true;
		hintTime = 0;
		updateExtras(0);
	}

	/** Quita las dos ayudas (se acabo su tiempo o se abre un menu). */
	function hideHelp()
	{
		helpTime = hintTime = -1;
		for (o in helpParts) o.visible = false;
		for (o in hintParts) o.visible = false;
		helpLine1.visible = helpLine2.visible = hintLine1.visible = hintLine2.visible = false;
	}

	/** El reloj: los segundos grandes y los decimales pequenos; en rojo (y con tic) en los ultimos 10 s. */
	function setClock(remain:Float)
	{
		var hundredths:Int = Std.int(Math.floor(remain * 100));
		timerBig.text = StringTools.lpad(Std.string(Std.int(hundredths / 100)), '0', 2);
		timerSmall.text = '.' + StringTools.lpad(Std.string(hundredths % 100), '0', 2);
		timerBig.color = timerSmall.color = remain <= 10 ? CLOCK_RED : FlxColor.WHITE;
	}

	inline function dist2(ax:Float, ay:Float, bx:Float, by:Float):Float
	{
		return (ax - bx) * (ax - bx) + (ay - by) * (ay - by);
	}

	// ------------------------------------------------------------------------------------------- menus
	/*
	 * Pausa, game over y STAGE CLEAR como los de Touhou Tales of Danmaku (PauseMenu.ts, GameOverMenu.ts,
	 * StageClearMenu.ts y su game.css), pedido del 06/12/2026. Van dentro del campo; 1 px de ToD = 2 px de la ventana,
	 * como el resto del HUD. Las animaciones van a mano (en pausa los tweens estan parados).
	 */
	static inline final TOD_GOLD:FlxColor = 0xFFC8A060; // titulos (#c8a060)
	static inline final TOD_LABEL:FlxColor = 0xFFC8C8C8; // rotulos de los resultados, al 65 %
	static inline final MENU_DIM:FlxColor = 0xFF707070; // lo no elegido en la pausa y el game over (algo mas claro que en `PauseSubState`: se lee bien)
	static inline final MENU_OFF:FlxColor = 0xFF383838; // lo que no existe aqui: claramente mas apagado que lo no elegido
	static inline final MENU_SUB:FlxColor = 0xFFB0B0B0; // subtitulos y linea de contexto: >= 4,5 : 1 sobre el fondo (antes 3,15 : 1 en el game over y 3,8 en la pausa)
	static inline final STAT_LABEL:FlxColor = 0xFFD2D2E1; // la tabla de resultados (game over y STAGE CLEAR)
	static inline final STAT_VALUE:FlxColor = 0xFFA0F0B8;
	static inline final TOD_CLEAR:FlxColor = 0xFF60C880; // STAGE CLEAR
	static inline final TOD_CLEAR_VALUE:FlxColor = 0xFFA0F0B8;

	function openMenu(mode:String)
	{
		closeMenuNow();
		clearCountdown(); // si se abre mientras cuenta atras (el foco se pierde otra vez), se cancela
		hideHelp(); // ni las ayudas ni el aro compiten con el menu
		endRingTime = -1;
		if (endRing != null) endRing.visible = false;
		menuMode = mode;
		menuSel = 0;
		menuTime = 0;
		menuClosing = -1;
		menuLock = LOCK_TIME;
		#if debug
		if (debugLock >= 0) menuLock = debugLock;
		#end
		menuLockTotal = menuLock;
		paused = true;
		pauseTweens(true);
		switch (mode)
		{
			case 'pause':
				// la fila de cambiar de heroina tambien aqui (22/12/2026), como la del game over
				menuOptions = ['RESUME', 'RESTART', 'CHANGE CHARACTER', backLabel()];
				menuEnabled = [true, true, true, true];
				if (FlxG.sound.music != null) FlxG.sound.music.pause();
				FlxG.sound.play(Paths.sound('danmaku/menu_pause'), 0.6);
				buildPause();
			case 'over':
				// no se puede saltar: hay que ganarlo (decision del usuario, 19/12/2026)
				// las cinco de Touhou 11 y en su orden, las que no existen apagadas (CONTINUE: perder repite el nivel; SAVE REPLAY: no hay
				// repeticiones); CHANGE CHARACTER es nuestra. Empieza elegida «Redo from the Beginning» (RESTART)
				menuOptions = ['CONTINUE', backLabel(), 'SAVE REPLAY', 'RESTART', 'CHANGE CHARACTER'];
				menuEnabled = [false, true, false, true, true];
				menuSel = 3;
				// la musica del game over (la de Touhou 11) sustituye a la del nivel
				FlxG.sound.playMusic(Paths.music('danmaku/game_over'), 0.8);
				showBossBar(false); // la barra y el reloj de la jefa no compiten con el resumen
				spellPlate.visible = lastLifeText.visible = false; // ni la placa de la carta ni el aviso de ultima vida
				for (b in lastLifeFrame) b.visible = false;
				spellText.visible = bonusText.visible = historyText.visible = spellBig.visible = false; // ni la carta, su bono y su History: taparian la tabla
				buildGameOver();
		}
		buildLockBar();
		refreshMenu();
		animateMenu(0);
	}

	// ---- bloqueo de entrada al abrir la pausa y el game over (decision del usuario, 22/12/2026)
	/**
	 * Durante los primeros 0,5 s se ignoran ACCEPT y el movimiento del cursor (machacar A al morir reiniciaba el nivel sin ver el menu). **Solo se ve una barra fina**
	 * de 4 px bajo las opciones que se llena y desaparece: el menu se ve exactamente igual que sin bloqueo (las opciones no se apagan y no hay cuadro ni tinte nuevos).
	 */
	static inline final LOCK_TIME:Float = 0.5;
	static inline final LOCK_BAR_H:Int = 4;
	var menuLock:Float = 0;
	var menuLockTotal:Float = LOCK_TIME;
	var lockTrack:FlxSprite = null;
	var lockFill:FlxSprite = null;
	var lockX:Float = 0;
	var lockY:Float = 0;
	var lockW:Int = 0;

	function buildLockBar()
	{
		if (menuLock <= 0) return;
		lockTrack = new FlxSprite().makeGraphic(lockW, LOCK_BAR_H, 0xFFFFFFFF);
		lockTrack.alpha = 0;
		lockFill = new FlxSprite().makeGraphic(lockW, LOCK_BAR_H, 0xFFF0DE28);
		lockFill.origin.set(0, 0);
		lockFill.scale.x = 0.0001;
		for (b in [lockTrack, lockFill])
		{
			b.cameras = [camHUD];
			b.setPosition(lockX, lockY);
			add(b);
			menuParts.push(b);
			menuBase.push([lockX, lockY, b == lockTrack ? 0.22 : 1, 24]);
		}
	}

	function dropLockBar()
	{
		for (b in [lockTrack, lockFill])
		{
			if (b == null) continue;
			var i:Int = menuParts.indexOf(b);
			if (i >= 0)
			{
				menuParts.splice(i, 1);
				menuBase.splice(i, 1);
			}
			remove(b, true);
			b.destroy();
		}
		lockTrack = lockFill = null;
	}

	inline function backLabel():String
		return fromMap ? 'BACK TO MAP' : 'BACK TO EXTRAS';

	/** Un texto del menu en Sburbits (la fuente de los botones de ToD); `spacing` = letter-spacing en px de la ventana. */
	function menuText(text:String, size:Int, color:FlxColor, alpha:Float = 1, spacing:Float = 0, outline:Bool = false, ?font:String, border:Int = 2):FlxText
	{
		var t:FlxText = new FlxText(0, 0, 0, '', size);
		t.setFormat(Paths.font(font == null ? FONT_LABEL : font), size, color, LEFT, outline ? FlxTextBorderStyle.OUTLINE : FlxTextBorderStyle.NONE, FlxColor.BLACK);
		t.borderSize = border;
		if (spacing > 0)
			@:privateAccess {
				t._defaultFormat.letterSpacing = spacing;
				t.updateDefaultFormat();
			}
		t.text = text;
		t.antialiasing = false;
		t.cameras = [camHUD];
		add(t);
		menuParts.push(t);
		menuBase.push([0, 0, alpha]);
		return t;
	}

	/** Un recuadro: relleno y, si se da, un borde de 2 px (colores ya mezclados como los pinta el navegador). */
	function menuBox(x:Float, y:Float, w:Float, h:Float, fill:FlxColor, ?edge:FlxColor, ?parts:Array<FlxSprite>,
			?base:Array<Array<Float>>):FlxSprite
	{
		if (parts == null) parts = menuParts;
		if (base == null) base = menuBase;
		var iw:Int = Std.int(w);
		var ih:Int = Std.int(h);
		var box:FlxSprite = new FlxSprite(Std.int(x), Std.int(y)).makeGraphic(iw, ih, edge != null ? edge : fill, true);
		if (edge != null) box.graphic.bitmap.fillRect(new openfl.geom.Rectangle(2, 2, iw - 4, ih - 4), fill);
		box.cameras = [camHUD];
		// debajo de los textos que ya existan
		var at:Int = parts.length > 0 ? members.indexOf(parts[0]) : -1;
		if (at >= 0) insert(at, box) else add(box);
		parts.unshift(box);
		base.unshift([box.x, box.y, 1]);
		return box;
	}

	/** Guarda donde ha quedado cada pieza (las cajas ya lo guardaron al crearse). */
	function settleParts(parts:Array<FlxSprite>, base:Array<Array<Float>>)
	{
		for (i in 0...parts.length)
		{
			base[i][0] = parts[i].x;
			base[i][1] = parts[i].y;
		}
	}

	/** Un dibujo de los atlas de la pausa en su sitio, entre las piezas del menu (entra deslizandose `slide` px desde la izquierda). */
	function menuPiece(at:FlxAtlasFrames, key:String, x:Float, y:Float, alpha:Float = 1, slide:Float = 24):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = at;
		spr.animation.frameName = key + '0000';
		spr.updateHitbox();
		spr.antialiasing = true; // a 1:1 no cambia nada
		spr.cameras = [camHUD];
		add(spr);
		menuParts.push(spr);
		menuBase.push([x, y, alpha, slide]);
		return spr;
	}

	/**
	 * El menu de la pausa y del game over es **mas pequeno que el de las canciones** (como en Touhou 11, donde no llena la pantalla; 22/12/2026): los dibujos de
	 * `pause/th11_danmaku` ya vienen a escala 0,72 (pausa) y 0,65 (game over), con las letras dibujadas a ese tamano.
	 * Una opcion: su frase y, debajo y un poco a la derecha, su nombre pequeno (como `PauseSubState`, a esa escala). `over` = las del game over.
	 */
	function addOption(extra:FlxAtlasFrames, id:String, x:Float, y:Float, over:Bool)
	{
		var line:String;
		var sub:String;
		if (over)
		{
			switch (id)
			{
				case 'CONTINUE':
					line = 'go_continue';
					sub = 'go_continue_sub';
				case 'SAVE REPLAY':
					line = 'go_replay';
					sub = 'go_replay_sub';
				case 'RESTART':
					line = 'go_retry';
					sub = 'go_retry_sub';
				case 'CHANGE CHARACTER':
					line = 'go_change';
					sub = 'go_change_sub';
				default: // volver: al mapa o a EXTRAS
					line = 'go_title';
					sub = fromMap ? 'go_map_sub' : 'go_extras_sub';
			}
		}
		else
		{
			switch (id)
			{
				case 'RESUME':
					line = 'dp_resume';
					sub = 'dp_resume_sub';
				case 'RESTART':
					line = 'dp_restart';
					sub = 'dp_restart_sub';
				case 'CHANGE CHARACTER':
					line = 'dp_change';
					sub = 'dp_change_sub';
				default: // volver: al mapa o a EXTRAS
					line = 'dp_exit';
					sub = fromMap ? 'dp_map_sub' : 'dp_extras_sub';
			}
		}
		var scale:Float = over ? 32 / 49 : 35 / 49;
		var l:FlxSprite = menuPiece(extra, line, x, y);
		var sp:FlxSprite = menuPiece(extra, sub, 0, 0);
		sp.setPosition(Math.round(l.x + l.width / 2 + 84 * scale - sp.width / 2), Math.round(l.y + 41 * scale));
		menuBase[menuBase.length - 1][0] = sp.x;
		menuBase[menuBase.length - 1][1] = sp.y;
		menuLines.push(l);
		menuSubs.push(sp);
		menuLineX.push(x);
		menuLineY.push(y);
	}

	/** La banda que marca la opcion elegida (un velo claro con una barra amarilla a la izquierda): se mueve con el cursor (`refreshMenu`). */
	function addCursor(w:Int, h:Int)
	{
		var band:FlxSprite = new FlxSprite().makeGraphic(w, h, 0x2CFFFFFF, true);
		band.graphic.bitmap.fillRect(new openfl.geom.Rectangle(0, 0, 4, h), 0xFFF0DE28);
		band.cameras = [camHUD];
		add(band);
		menuParts.push(band);
		menuBase.push([0, 0, 1, 24]);
		menuCursor = band;
		menuCursorAt = menuParts.length - 1;
	}

	/**
	 * Pausa dentro del campo, como la de Touhou 11 de las canciones (`PauseSubState`, `docs/specs/pause-menu.md`) pero solo sobre el campo (el panel
	 * de la derecha se queda) y mas pequena: el menu ocupa lo que en TH11, no el campo entero. El campo se ve a oscuras pero **parado**, para que se vea que
	 * el juego esta en pausa. Sitios en pixeles de la ventana (el campo, de 640x704, empieza en 16, 8).
	 */
	function buildPause()
	{
		var extra:FlxAtlasFrames = Paths.getSparrowAtlas('pause/th11_danmaku');
		menuBox(FIELD_X * 2, FIELD_Y * 2, FIELD_W * 2, FIELD_H * 2, 0xC8000000); // 78 %
		menuPiece(extra, 'dp_oval', 74, 128);
		addCursor(330, 54);
		menuPiece(extra, 'dp_title_sub', 61, 156);
		menuPiece(extra, 'dp_title', 44, 170);
		// una linea de contexto bajo el titulo: quien, que ataque y cuanto lleva (los datos son los del HUD)
		var ctx:FlxText = menuText(pauseContext(), 16, MENU_SUB, 1, 0, true, null, 1);
		ctx.setPosition(122, 244);
		var y:Float = 278;
		for (id in menuOptions)
		{
			addOption(extra, id, 104, y, false);
			y += 68;
		}
		lockX = 86;
		lockY = y - 68 + 54 + 8;
		lockW = 330;
		settleParts(menuParts, menuBase);
	}

	/** «Cirno · Attack 3 of 4 · 00:41»: la jefa (o el nivel, mientras hay oleadas), el ataque en que va y el tiempo jugado. */
	function pauseContext():String
	{
		var time:String = DanmakuData.clockText(stageTime);
		var name:String = bossName.text;
		var dot:String = ' \u00B7 ';
		return switch (phase)
		{
			case 'attack' | 'dying': name + dot + 'Attack ' + (attackIndex + 1) + ' of ' + attacks.length + dot + time;
			case 'talk': name + dot + 'Dialogue' + dot + time;
			case 'enter' | 'break' | 'leave': name + dot + time;
			default: DanmakuData.str(data, 'place', '') + dot + 'Stage' + dot + time;
		}
	}

	/**
	 * Game over como el de Touhou 11 (maqueta 12) y mas pequeno: el campo en purpura oscuro, el ovalo en rojo, «Game Over / Severely Wounded», el nombre del
	 * nivel al fondo y las cinco opciones. **El resumen de resultados se queda** (P14), arriba a la derecha y mas apagado que las opciones, para no competir con ellas.
	 */
	function buildGameOver()
	{
		var extra:FlxAtlasFrames = Paths.getSparrowAtlas('pause/th11_danmaku');
		var fx:Float = FIELD_X * 2;
		var fw:Float = FIELD_W * 2;
		menuBox(fx, FIELD_Y * 2, fw, FIELD_H * 2, 0xDC1C0A26);
		menuPiece(extra, 'oval_red', 74, 128);
		var level:String = 'over_' + levelId;
		if (extra.getByName(level + '0000') != null)
		{
			var name:FlxSprite = menuPiece(extra, level, 0, 176);
			name.x = fx + (fw - name.width) / 2;
			menuBase[menuBase.length - 1][0] = name.x;
		}
		addCursor(300, 46);
		menuPiece(extra, 'go_header', 100, 250);
		menuPiece(extra, 'go_severely', 96, 266);
		menuPiece(extra, 'go_wounded', 112, 304);
		var y:Float = 380;
		for (id in menuOptions)
		{
			addOption(extra, id, 104, y, true);
			y += 50;
		}
		lockX = 86;
		lockY = y - 50 + 46 + 8;
		lockW = 300;
		// resultados arriba a la derecha: la misma tabla, con las mismas palabras, fuentes y colores que el STAGE CLEAR (`statRows`)
		var rows:Array<Array<FlxText>> = [];
		for (r in statRows(score)) rows.push([menuText(r[0], 16, STAT_LABEL, 1, 0, true, null, 1), menuText(r[1], 16, STAT_VALUE, 1, 0, true, FONT_VALUE, 1)]);
		var rx:Float = fx + 290;
		var rw:Float = fw - 290 - 28;
		var ry:Float = FIELD_Y * 2 + 26;
		var line:FlxSprite = new FlxSprite(rx, ry + rows.length * 22 + 2).makeGraphic(Std.int(rw), 2, TOD_GOLD);
		line.cameras = [camHUD];
		add(line);
		menuParts.push(line);
		menuBase.push([line.x, line.y, 0.5, 0]);
		for (r in rows)
		{
			r[0].setPosition(rx, ry);
			r[1].setPosition(rx + rw - r[1].width, ry + 3);
			ry += 22;
		}
		settleParts(menuParts, menuBase);
	}

	/**
	 * El bono de pasarse el nivel (decision mia, 22/12/2026): 500.000 + 100.000 por numero de castillo + 300.000 por cada vida y 150.000 por cada
	 * bomba que sobran + 1.000 por cada roce, y +1.000.000 si no te dieron nunca y +500.000 si no usaste ninguna bomba.
	 */
	function clearBonusFor():Float
	{
		var castle:Int = levelId.startsWith('castle') ? Std.parseInt(levelId.substr(6)) : 1;
		var b:Float = 500000 + 100000 * castle + 300000 * lives + 150000 * bombs + 1000 * graze;
		if (deaths == 0) b += 1000000;
		if (bombsUsed == 0) b += 500000;
		return b;
	}

	/**
	 * La tabla de resultados, la misma en el game over y en el STAGE CLEAR (maqueta 17-07; decision del usuario, 22/12/2026): `stageScore` es la puntuacion del
	 * nivel (en STAGE CLEAR, antes del bono).
	 */
	function statRows(stageScore:Float):Array<Array<String>>
	{
		return [
			['Stage Score', formatScore(stageScore)],
			['Spell Cards Captured', runCaptured + ' / ' + cardTotal],
			['Graze', formatScore(graze)],
			['Misses', Std.string(deaths)],
			['Bombs Used', Std.string(bombsUsed)],
			['Playing Time', DanmakuData.clockText(stageTime)]
		];
	}

	static function stepped(t:Float, steps:Int):Float
		return Math.min(1, Math.floor(Math.min(1, t) * steps) / steps);

	/** Entrada y salida a saltos como en ToD: pausa 0,2 s en 6 pasos desde 10 px a la izquierda (sale en 0,15 s y 4);
	 * game over 0,4 s en 12 (sale en 0,25 s y 8). */
	function animateMenu(elapsed:Float)
	{
		var isPause:Bool = menuMode == 'pause';
		var k:Float;
		if (menuClosing >= 0)
		{
			menuClosing += elapsed;
			k = 1 - (isPause ? stepped(menuClosing / 0.15, 4) : stepped(menuClosing / 0.25, 8));
		}
		else
		{
			menuTime += elapsed;
			k = isPause ? stepped(menuTime / 0.2, 6) : stepped(menuTime / 0.4, 12);
		}
		for (i in 0...menuParts.length)
		{
			menuParts[i].x = menuBase[i][0] - (menuBase[i].length > 3 ? menuBase[i][3] * (1 - k) : 0);
			menuParts[i].alpha = menuBase[i][2] * k;
		}
		if (menuClosing >= (isPause ? 0.15 : 0.25))
		{
			var after:Void->Void = menuAfter;
			closeMenuNow();
			if (after != null) after();
		}
	}

	function closeMenu(after:Void->Void)
	{
		menuClosing = 0;
		menuAfter = after;
	}

	function closeMenuNow()
	{
		for (o in menuParts)
		{
			remove(o, true);
			o.destroy();
		}
		menuParts = [];
		menuBase = [];
		menuLines = [];
		menuSubs = [];
		menuLineX = [];
		menuLineY = [];
		menuCursor = null;
		menuCursorAt = -1;
		lockTrack = lockFill = null;
		menuLock = 0;
		menuMode = null;
		menuClosing = -1;
		menuAfter = null;
	}

	/** Lo elegido, en claro; lo demas, apagado (las opciones que aqui no existen, mas todavia). */
	function refreshMenu()
	{
		for (i in 0...menuLines.length)
		{
			var color:FlxColor = !menuEnabled[i] ? MENU_OFF : (i == menuSel ? FlxColor.WHITE : MENU_DIM);
			menuLines[i].color = color;
			// el nombre pequeno (amarillo) de una opcion posible pero no elegida se lee mejor que la frase: B0B0B0 en vez de 707070
			menuSubs[i].color = menuEnabled[i] && i != menuSel ? MENU_SUB : color;
		}
		if (menuCursor != null && menuSel >= 0 && menuSel < menuLineX.length)
		{
			var cx:Float = menuLineX[menuSel] - 18;
			var cy:Float = menuLineY[menuSel] - 2;
			menuCursor.setPosition(cx, cy);
			menuBase[menuCursorAt][0] = cx;
			menuBase[menuCursorAt][1] = cy;
		}
	}

	/** En pausa no corre nada: ni los temporizadores ni las animaciones de los textos. */
	function pauseTweens(pause:Bool)
	{
		FlxTimer.globalManager.active = !pause;
		FlxTween.globalManager.active = !pause;
		fieldBg.active = !pause;
		for (c in [boss, player.body, chargeFx, hurtFx]) c.active = !pause;
		effects.active = booms.active = !pause;
		if (sparkSound != null) pause ? sparkSound.pause() : sparkSound.resume();
	}

	function updateMenu(elapsed:Float)
	{
		animateMenu(elapsed);
		if (leaving || menuMode == null || menuClosing >= 0) return;
		if (menuLock > 0)
		{
			// bloqueo de entrada: ni ACCEPT ni el cursor; solo se llena la barra fina (en la pausa, ESC si deja volver a jugar)
			menuLock -= elapsed;
			if (lockFill != null) lockFill.scale.x = menuLock <= 0 ? 1 : Math.max(0.0001, 1 - menuLock / menuLockTotal);
			if (menuLock <= 0) dropLockBar();
			if (menuMode == 'pause' && (controls.BACK || controls.justPressed('pause')) && !controls.ACCEPT)
			{
				FlxG.sound.play(Paths.sound('danmaku/menu_select'), 0.6);
				closeMenu(resume);
			}
			return;
		}
		if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			var dir:Int = controls.UI_UP_P ? -1 : 1;
			do menuSel = FlxMath.wrap(menuSel + dir, 0, menuOptions.length - 1) while (!menuEnabled[menuSel]);
			FlxG.sound.play(Paths.sound('danmaku/menu_move'), 0.5);
			refreshMenu();
		}
		if (menuMode == 'pause' && (controls.BACK || controls.justPressed('pause')) && !controls.ACCEPT)
		{
			FlxG.sound.play(Paths.sound('danmaku/menu_select'), 0.6);
			closeMenu(resume);
			return;
		}
		if (!controls.ACCEPT) return;
		FlxG.sound.play(Paths.sound('danmaku/menu_select'), 0.6);
		var choice:String = menuOptions[menuSel];
		closeMenu(function()
		{
			switch (choice)
			{
				case 'RESUME':
					resume();
				case 'RESTART':
					pauseTweens(false);
					leaving = true;
					MusicBeatState.switchState(new DanmakuState(levelId, fromMap, who, outfit));
				case 'CHANGE CHARACTER':
					pauseTweens(false);
					leaving = true;
					if (FlxG.sound.music != null) FlxG.sound.music.stop();
					MusicBeatState.switchState(new DanmakuSelectState(levelId, fromMap));
				default: // BACK TO MAP / BACK TO EXTRAS
					pauseTweens(false);
					finish();
			}
		});
	}

	/** Al cambiar de ventana se pausa (no en las pruebas directas, que corren sin foco). */
	override function onFocusLost()
	{
		super.onFocusLost();
		if (!noSave && data != null && menuMode == null && !leaving && phase != 'clear' && phase != 'over') openMenu('pause');
	}

	/** Seguir jugando: tras la pausa (y tras volver de otra ventana, que abre la pausa) hay una **cuenta atras de 1 s**, con todo parado (ver `startCountdown`). */
	function resume()
	{
		closeMenuNow();
		startCountdown();
	}

	// ---- cuenta atras al reanudar (decision del usuario, 22/12/2026)
	/**
	 * Al elegir RESUME: un aro que se llena alrededor de la jugable, el numero (2, 1) y «Get ready», con **todo parado** (balas, jefa, musica, tweens, Master Spark y sus
	 * sonidos siguen en pausa) hasta que acaba; asi no se desincroniza nada. ACCEPT la salta. Si se abre otra pausa (se pierde el foco otra vez), se cancela.
	 */
	static inline final COUNT_TIME:Float = 1;
	static inline final COUNT_RADIUS:Int = 26;
	var countdown:Float = -1;
	var countTotal:Float = COUNT_TIME;
	var countRingBack:FlxPieDial = null;
	var countRing:FlxPieDial = null;
	var countNum:FlxText = null;
	var countLabel:FlxText = null;

	function startCountdown()
	{
		countTotal = COUNT_TIME;
		#if debug
		if (debugCount >= 0) countTotal = debugCount;
		#end
		countdown = countTotal;
		var r:Int = COUNT_RADIUS;
		countRingBack = new FlxPieDial(0, 0, r, FlxColor.WHITE, 40, CIRCLE, true, r - 4);
		countRingBack.replaceColor(FlxColor.BLACK, FlxColor.TRANSPARENT);
		countRingBack.amount = 1;
		countRingBack.alpha = 0.25;
		countRing = new FlxPieDial(0, 0, r, FlxColor.WHITE, 40, CIRCLE, true, r - 4);
		countRing.replaceColor(FlxColor.BLACK, FlxColor.TRANSPARENT);
		countRing.amount = 0;
		countNum = hudText(0, 0, 80, '2', 32, FlxColor.WHITE, CENTER);
		countLabel = hudText(FIELD_X * 2, FIELD_Y * 2 + 300, FIELD_W * 2, 'Get ready', 32, FlxColor.WHITE, CENTER);
		for (o in [countRingBack, countRing])
		{
			o.cameras = [camHUD];
			add(o);
		}
		placeCountdown();
	}

	function placeCountdown()
	{
		var cx:Float = (FIELD_X + player.x) * 2;
		var cy:Float = (FIELD_Y + player.y) * 2;
		countRingBack.setPosition(cx - COUNT_RADIUS, cy - COUNT_RADIUS);
		countRing.setPosition(cx - COUNT_RADIUS, cy - COUNT_RADIUS);
		countNum.setPosition(cx - 40, cy - COUNT_RADIUS - 44);
	}

	function updateCountdown(elapsed:Float)
	{
		// otra pausa durante la cuenta: se cancela y vuelve el menu
		if (phase != 'clear' && pauseRequested(elapsed))
		{
			openMenu('pause');
			return;
		}
		countdown -= elapsed;
		if (controls.ACCEPT || countdown <= 0)
		{
			endCountdown();
			return;
		}
		countRing.amount = 1 - countdown / countTotal;
		countNum.text = Std.string(Math.ceil(countdown / countTotal * 2));
		placeCountdown();
	}

	/** Quita la cuenta atras sin reanudar nada (se abrio otra pausa). */
	function clearCountdown()
	{
		if (countdown < 0) return;
		countdown = -1;
		for (o in [countRingBack, countRing, countNum, countLabel])
		{
			if (o == null) continue;
			remove(o, true);
			o.destroy();
		}
		countRingBack = countRing = null;
		countNum = countLabel = null;
	}

	function endCountdown()
	{
		clearCountdown();
		paused = false;
		pauseTweens(false);
		if (FlxG.sound.music != null) FlxG.sound.music.resume();
	}

	/**
	 * Victoria sin menu ni confirmacion (05/12/2026) con el STAGE CLEAR de ToD (06/12/2026): sale el rotulo, a los
	 * 1,4 s la tarjeta de resultados, mientras ella sube hasta salirse por arriba; a los 3,4 s todo se desvanece
	 * y se funde a negro; luego la cancion (desde el mapa) o Extras.
	 */
	function win()
	{
		clearStageScore = score;
		clearBonus = clearBonusFor();
		score += clearBonus;
		var best:Bool = score > hiScore;
		clearBestTime = DanmakuData.recordTime(levelId, stageTime); // en las pruebas directas va a un objeto suelto, no a la partida
		#if debug
		if (bot) trace('bot: victoria con $who, golpes $botHits, muertes $deaths, bombas $bombsUsed, poder ${Math.round(player.power * 100) / 100}, segundo ${Math.round(stageTime)}');
		#end
		buildStageClear(best);
		outroTime = 0;
		invuln = dying = 0;
		invulnRing = false;
		player.body.color = FlxColor.WHITE;
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(CLEAR_SHOW + CLEAR_LEAVE + CLEAR_BLACKOUT, 0);
		if (noSave) return;
		#if ACHIEVEMENTS_ALLOWED
		// el danmaku del castillo de un mundo (castle<N>): sin que te den y sin bombas (20/12/2026)
		if (!bot && !godMode && levelId.startsWith('castle'))
		{
			var world:String = 'world' + levelId.substr('castle'.length);
			if (deaths == 0 && Achievements.exists('${world}_nohit')) Achievements.unlock('${world}_nohit');
			if (bombsUsed == 0 && Achievements.exists('${world}_nobomb')) Achievements.unlock('${world}_nobomb');
		}
		#end
		DanmakuData.markCleared(levelId);
		if (fromMap)
		{
			DanmakuData.markDone(levelId);
			// «Beat the danmaku»: la estrella de star power del castillo, solo desde el mapa (22/12/2026); EXTRAS no la da
			var file:OverworldFile = OverworldData.loadCached(OverworldState.curWorld);
			var node:OverworldNodeFile = file == null ? null : OverworldData.findNode(file, OverworldState.curNodeId);
			if (node != null && node.danmaku == levelId) OverworldState.danmakuStarName = OverworldData.takeDanmakuStar(OverworldState.curWorld, node);
		}
		DanmakuData.setHiScore(levelId, score);
	}

	static inline final OUTRO_WAIT:Float = 0.9; // espera quieta antes de subir
	static inline final CLEAR_SHOW:Float = 13; // lo que se queda el anuncio si no se pulsa ENTER (22/12/2026, decision del usuario: 12-15 s; antes 5,5; en ToD, 3,4 s)
	static inline final CLEAR_BAR_H:Int = 6; // la barra fina bajo «ENTER Continue»: se llena desde que entra la tarjeta hasta que se va sola
	static inline final CLEAR_BLINK:Float = 1; // «ENTER Continue» parpadea (alfa 100 % <-> 50 %) a este ritmo en Hz, desde que se puede pulsar
	static inline final CLEAR_LEAVE:Float = 0.5; // se desvanece (sc-leave)
	static inline final CLEAR_BLACKOUT:Float = 0.5; // y se funde a negro (stage-blackout)
	static inline final CLEAR_CARD_AT:Float = 1.4; // la tarjeta entra con retraso (sc-stats-enter)

	/** Un texto del anuncio de STAGE CLEAR: en la ventana, con borde y de un grupo (0 = sale con el rotulo, 1 = con la tarjeta). */
	function clearText(x:Float, y:Float, w:Float, text:String, size:Int, color:FlxColor, ?align:FlxTextAlign, ?font:String, group:Int = 1, border:Int = 2,
			edge:FlxColor = FlxColor.BLACK):FlxText
	{
		var t:FlxText = new FlxText(x, y, w, text, size);
		t.setFormat(Paths.font(font == null ? FONT_LABEL : font), size, color, align == null ? FlxTextAlign.LEFT : align, FlxTextBorderStyle.OUTLINE, edge);
		t.borderSize = border;
		t.antialiasing = false;
		t.cameras = [camHUD];
		add(t);
		menuParts.push(t);
		menuBase.push([x, y, 1, group]);
		return t;
	}

	/** Una raya de la tarjeta. */
	function clearLine(x:Float, y:Float, w:Float, color:FlxColor, group:Int):FlxSprite
	{
		var line:FlxSprite = new FlxSprite(x, y).makeGraphic(Std.int(w), 2, color);
		line.cameras = [camHUD];
		add(line);
		menuParts.push(line);
		menuBase.push([x, y, 1, group]);
		return line;
	}

	/**
	 * El anuncio de STAGE CLEAR como el de Touhou 11 (maqueta 17-07, 22/12/2026), dentro del campo: «STAGE CLEAR» rojo grande, «CLEAR BONUS» con su cifra,
	 * la tabla (puntuacion del nivel, cartas capturadas, roces, fallos, bombas y tiempo), los records del nivel, «Total Score», «NEW HI SCORE!» si toca y
	 * «ENTER Continue». Los sitios son los de la maqueta (campo de 640x704 en la ventana, desde 16, 8). El rotulo y el bono entran primero y la tarjeta, mas tarde.
	 */
	function buildStageClear(best:Bool)
	{
		var fx:Float = FIELD_X * 2;
		var fy:Float = FIELD_Y * 2;
		var fw:Float = FIELD_W * 2;
		var left:Float = fx + 120;
		var right:Float = fx + fw - 120;
		// la tarjeta de la tabla primero (menuBox se mete debajo de lo que ya haya) y luego el velo del campo, por debajo de ella
		var table:FlxSprite = menuBox(fx + 90, fy + 264, fw - 180, 216, 0xA0000000, 0xDCC8A060);
		menuBase[0].push(1);
		var veil:FlxSprite = menuBox(fx, fy, fw, FIELD_H * 2, 0x780A0618);
		menuBase[0].push(0);
		clearTitle = clearText(fx, fy + 70, fw, 'STAGE CLEAR', 64, 0xFFFF4838, CENTER, null, 0, 4, 0xFF3C0000);
		clearLine(fx + 60, fy + 160, fw - 120, 0xE6FFA078, 0);
		clearText(fx, fy + 176, fw, 'CLEAR BONUS', 32, 0xFFFFF4DC, CENTER, null, 0);
		clearText(fx, fy + 222, fw, formatScore(clearBonus), 16, FlxColor.WHITE, CENTER, FONT_VALUE, 0, 1);

		var rows:Array<Array<String>> = statRows(clearStageScore);
		var y:Float = fy + 280;
		for (r in rows)
		{
			clearText(left, y, 300, r[0], 16, STAT_LABEL, null, null, 1, 1);
			clearText(right - 300, y + 4, 300, r[1], 16, STAT_VALUE, RIGHT, FONT_VALUE, 1, 1);
			y += 32;
		}
		// los records del nivel (en la partida; en las pruebas directas, de esa prueba)
		var everCaptured:Int = DanmakuData.cardsCaptured(levelId);
		var record:String = 'RECORD   Captured ' + everCaptured + ' / ' + cardTotal + '   Tries ' + DanmakuData.tries(levelId) + '   Best '
			+ DanmakuData.clockText(DanmakuData.bestTime(levelId)) + (clearBestTime ? ' NEW' : '');
		clearText(fx, fy + 492, fw, record, 16, clearBestTime ? GOLD : PAL_SECOND, CENTER, null, 1, 1);

		clearLine(fx + 90, fy + 524, fw - 180, 0xE6C8A060, 1);
		clearText(left, fy + 536, 300, 'Total Score', 32, FlxColor.WHITE, null, null, 1);
		clearText(right - 300, fy + 548, 300, formatScore(score), 16, 0xFFFFF200, RIGHT, FONT_VALUE, 1, 1);
		if (best) clearText(right - 300, fy + 584, 300, 'NEW HI SCORE!', 16, PAL_EVENT, RIGHT, FONT_VALUE, 1, 1);
		// «ENTER Continue» con la leyenda de la guia (tecla dorada y verbo blanco, la tecla real de `DanmakuKeys`) que parpadea; debajo, la barra de lo que queda para que se vaya sola
		var legendKey:FlxText = clearText(fx, fy + 650, 0, DanmakuKeys.accept(), 16, GOLD, LEFT, FONT_VALUE, 1, 2);
		var legendVerb:FlxText = clearText(fx, fy + 640, 0, 'Continue', 32, FlxColor.WHITE, LEFT, null, 1);
		var legendX:Float = fx + (fw - (legendKey.width + 10 + legendVerb.width)) / 2;
		legendKey.x = legendX;
		legendVerb.x = legendX + legendKey.width + 10;
		clearBlink = [legendKey, legendVerb];
		var barW:Int = 320;
		var track:FlxSprite = new FlxSprite(fx + (fw - barW) / 2, fy + 686).makeGraphic(barW, CLEAR_BAR_H, 0xFF3C4858);
		track.cameras = [camHUD];
		add(track);
		menuParts.push(track);
		menuBase.push([track.x, track.y, 0.8, 1]);
		clearBarFill = new FlxSprite(track.x, track.y).makeGraphic(barW, CLEAR_BAR_H, 0xFFF0DE28);
		clearBarFill.origin.set(0, CLEAR_BAR_H / 2);
		clearBarFill.scale.x = 0.001;
		clearBarFill.cameras = [camHUD];
		add(clearBarFill);
		menuParts.push(clearBarFill);
		menuBase.push([track.x, track.y, 1, 1]);

		clearParts = menuParts;
		clearBase = menuBase;
		menuParts = [];
		menuBase = [];
		clearTitle.centerOrigin();
		clearLeaving = -1;
		animateClear();
	}

	/** El rotulo (y el bono) entra en 0,36 s (de 1,3 a 1 de escala); la tarjeta, mas tarde, subiendo 12 px. */
	function animateClear()
	{
		var leave:Float = clearLeaving >= 0 ? 1 - Math.min(1, clearLeaving / CLEAR_LEAVE) : 1;
		for (i in 0...clearParts.length)
		{
			var k:Float;
			var dy:Float = 0;
			if (clearBase[i].length > 3 && clearBase[i][3] == 1)
			{
				k = easeOut(Math.max(0, Math.min(1, (outroTime - CLEAR_CARD_AT) / 0.4)));
				dy = 12 * (1 - k);
			}
			else
			{
				k = easeOut(Math.min(1, outroTime / 0.36));
				var s:Float = 1.3 - 0.3 * k;
				clearTitle.scale.set(s, s);
			}
			clearParts[i].y = clearBase[i][1] + dy;
			clearParts[i].alpha = clearBase[i][2] * k * leave;
		}
		// «ENTER Continue» parpadea y la barra se llena desde que ENTER ya sirve (CLEAR_CARD_AT + 0,4 s) hasta que se va sola (CLEAR_SHOW)
		var ready:Float = CLEAR_CARD_AT + 0.4;
		if (clearBarFill != null)
			clearBarFill.scale.x = Math.max(0.001, Math.min(1, (outroTime - ready) / (CLEAR_SHOW - ready)));
		if (outroTime >= ready)
		{
			var wave:Float = 0.75 + 0.25 * Math.cos((outroTime - ready) * CLEAR_BLINK * 2 * Math.PI);
			for (t in clearBlink) t.alpha *= wave;
		}
	}

	/** Mas o menos el `ease` de CSS. */
	static inline function easeOut(t:Float):Float
		return 1 - (1 - t) * (1 - t) * (1 - t);

	function updateOutro(dt:Float)
	{
		outroTime += dt;
		player.focused = false;
		player.visible = true;
		var t:Float = outroTime - OUTRO_WAIT;
		if (t > 0) player.y -= Math.min(260, 30 + t * 170) * dt; // arranca despacio y acelera
		player.place(dt);
		if (clearLeaving >= 0) clearLeaving += dt;
		else if ((outroTime >= CLEAR_SHOW && player.y < -40) || (controls.ACCEPT && outroTime >= CLEAR_CARD_AT + 0.4)) clearLeaving = 0; // ENTER sigue sin esperar
		animateClear();
		if (!outroFading && clearLeaving >= CLEAR_LEAVE)
		{
			outroFading = true;
			leaving = true;
			camHUD.fade(FlxColor.BLACK, CLEAR_BLACKOUT, false, function() {
				if (fromMap) goToSong(true) else finish();
			}, true);
		}
	}

	/** Del mapa a la cancion del castillo, como si se hubiera entrado al nivel (`faded`: la pantalla ya esta en negro). */
	function goToSong(faded:Bool = false)
	{
		leaving = true;
		var world:OverworldFile = OverworldData.loadCached(OverworldState.curWorld);
		var node:OverworldNodeFile = null;
		if (world != null) for (n in world.nodes) if (n.id == OverworldState.curNodeId) node = n;
		if (node == null || OverworldState.prepareSong(node) != null)
		{
			finish();
			return;
		}
		// prueba directa (Main -danmaku ... -dm-map): la cancion no cuenta para el mapa de la partida
		if (noSave) OverworldState.fromOverworld = false;
		if (faded) OverworldState.goToSong();
		else camHUD.fade(FlxColor.BLACK, 0.5, false, function() OverworldState.goToSong(), true);
	}

	/** Salir: al mapa (sin superar el castillo) o a Extras. */
	function finish()
	{
		leaving = true;
		FlxTimer.globalManager.active = true;
		FlxTween.globalManager.active = true;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		if (fromMap) MusicBeatState.switchState(new OverworldState());
		else MusicBeatState.switchState(new ExtrasState(levelId));
	}

	override function destroy()
	{
		FlxTimer.globalManager.active = true;
		FlxTween.globalManager.active = true;
		Paths.freeOnNextMenu = true; // el mapa o los extras sueltan lo del danmaku (16/12/2026)
		if (Main.fpsVar != null) Main.fpsVar.visible = ClientPrefs.data.showFPS;
		super.destroy();
	}
}

// ----------------------------------------------------------------------------------------------- piezas
class DmItem extends DmSprite
{
	public var kind:Int = 0; // DanmakuState.ITEM_NAMES
	public var vx:Float = 0;
	public var vy:Float = 0;
	public var launching:Bool = false; // saliendo disparado hacia arriba (gira)
	public var spin:Float = 0; // grados por segundo mientras sale disparado
	public var attract:Bool = false;
}

/** Un sello de Fantasy Seal. */
class DmSeal extends DmSprite
{
	public var turn:Float = 0;
	public var launchAt:Float = 0;
	public var flying:Bool = false;
}

/** La onda del grito de una mandragora (images/danmaku/wave.png, a su tamano final). */
class DmRing extends FlxSprite
{
	public var cx:Float = 0;
	public var cy:Float = 0;
	public var time:Float = 0;

	public function new()
	{
		super();
		loadGraphic(Paths.image('danmaku/wave'));
		antialiasing = false;
		moves = false;
	}

	public function start(x:Float, y:Float)
	{
		cx = x;
		cy = y;
		time = 0;
		grow(0.01, 1);
		setPosition(x - width / 2, y - height / 2);
	}

	public function grow(size:Float, alpha:Float)
	{
		scale.set(size, size);
		this.alpha = alpha;
	}
}
