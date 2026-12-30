package states;

import backend.DanmakuData;
import backend.DanmakuKeys;
import backend.InputFormatter;
import backend.Items;
import backend.OverworldData;
import backend.OverworldData.OverworldFile;
import backend.OverworldData.OverworldNodeFile;
import backend.Raymond;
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
import objects.RaymondDialogue;
import objects.danmaku.DmMenu;
import objects.danmaku.DmBullet;
import objects.danmaku.DmEnemy;
import objects.danmaku.DmFx;
import objects.danmaku.DmGlitch;
import objects.danmaku.DmLaser;
import objects.danmaku.DmPattern;
import objects.danmaku.DmPattern.DmEngine;
import objects.danmaku.DmPlayer;
import objects.danmaku.DmPortrait;
import objects.danmaku.DmSound;
import objects.danmaku.DmSprite;
import objects.danmaku.DmSprite.DmTarget;
import objects.danmaku.DmStage;
#if debug
import objects.danmaku.DmTour;
#end
import objects.danmaku.DmTricks;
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

/** Un mensaje de los de Touhou 11 («Get Spell Card Bonus!!», «Full PowerUp!»...). `time` < 0: no se ve. */
typedef DmMessage =
{
	var sprite:FlxSprite;
	var texts:Array<FlxText>;
	var time:Float;
	var length:Float;
	var blink:Bool;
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
	/** Lo cerca de los bordes que puede llegar, como en Touhou: 8 pixeles suyos a los lados, 32 arriba y 16 abajo. */
	static inline final EDGE_X:Float = 8 * DmPlayer.TH;
	static inline final EDGE_TOP:Float = 32 * DmPlayer.TH;
	static inline final EDGE_BOTTOM:Float = 16 * DmPlayer.TH;
	/** El margen largo del traje `border`, y lo que cuesta (como los Last Spell de Touhou 8; el usuario, 30/12/2026). */
	static inline final BORDER_TIME:Float = 0.6;
	static inline final BORDER_BOMBS:Int = 2;
	static inline final DEATHBOMB_TIME:Float = 8 / 60; // margen tras el golpe para salvarse con una bomba (deathbomb): 8 fotogramas
	// Morir y volver a salir, como en Touhou 11 (el usuario, 30/12/2026: «reapareces desde abajo, que funcione exactamente igual»): sus tiempos y distancias
	static inline final GONE_TIME:Float = 0.5; // sin ella; las balas siguen
	static inline final RISE_TIME:Float = 1; // sube desde debajo del campo, sin que se la pueda llevar
	static inline final RISE_FROM:Float = FIELD_H + 27; // 32 px de Touhou por debajo del borde
	static inline final RISE_TO:Float = FIELD_H - 40; // 48 px de Touhou por encima
	static inline final SWEEP_GROW:Float = 0.5; // al volver, un circulo que crece desde donde murio se lleva las balas...
	static inline final SWEEP_TIME:Float = 1.5; // ...y hasta aqui no queda ninguna
	static inline final DEATH_ITEMS:Int = 7;
	static inline final DEATH_WAVE:Float = 800; // lo que crece por segundo la onda que da a los enemigos
	static inline final DEATH_DAMAGE:Float = 6.25;
	static inline final REBORN_SAFE:Float = 220 / 60; // parpadeando, desde que se la vuelve a llevar
	static inline final COLLECT_LINE:Float = 90; // por encima de esta altura los objetos van solos hacia ella
	static inline final MAX_POWER:Float = DmPlayer.MAX_POWER;
	static inline final MAX_LIVES:Int = 5;
	/** Las de reserva al empezar: dos desde el 30/12/2026 (el usuario; antes, tres). */
	static inline final START_LIVES:Int = 2;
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
	// Las bombas, como en Touhou 6 a 8 y con sus dibujos (27/12/2026, pedido del usuario). El dano total es el que ya tenian.
	// Fantasy Seal (Reimu): ocho orbes de colores que salen de ella en espiral y se lanzan de uno en uno a por lo que haya mas cerca; estallan al llegar
	static inline final SEALS:Int = 8;
	static inline final SEAL_BORN:Float = 0.07;
	static inline final SEAL_ORBIT:Float = 1.1;
	static inline final SEAL_EVERY:Float = 0.25;
	static inline final SEAL_RADIUS:Float = 58;
	static inline final SEAL_SPEED:Float = 620;
	static inline final SEAL_DAMAGE:Float = 30;
	static inline final SEAL_REACH:Float = 32; // borra las balas a esa distancia
	static inline final SEAL_BLAST:Float = 75; // y al estallar, a esta
	static final SEAL_COLORS:Array<FlxColor> = [0xFFFF4848, 0xFFFF9838, 0xFFFFE848, 0xFF58F060, 0xFF48E8F8, 0xFF5888FF, 0xFFB068FF, 0xFFFF70C8];
	// Master Spark (Marisa): 4 s de rayo que la frena
	static inline final SPARK_TIME:Float = 4;
	static inline final SPARK_HALF:Float = 72.5;
	static inline final SPARK_DPS:Float = 50;
	static inline final SPARK_SLOW:Float = 0.3;
	// Evil-Sealing Circle (Reimu, segundo disparo): de donde se usa salen cuatro muros de luz hacia los bordes, tres veces; por donde pasan no queda una bala
	static inline final CIRCLE_TIME:Float = 3.4;
	static inline final CIRCLE_WAVES:Int = 3;
	static inline final CIRCLE_EVERY:Float = 0.85;
	static inline final CIRCLE_CROSS:Float = 1.25; // lo que tarda un muro en irse
	static inline final CIRCLE_REACH:Float = 340;
	static inline final CIRCLE_DPS:Float = 55;
	/** Medio lado del dibujo del sello en el campo, a tamano 1. */
	static inline final CIRCLE_HALF:Float = 31.5;
	// Stardust Reverie (Marisa, segundo disparo): tres rondas de ocho estrellas enormes que se abren girando y barren lo que tocan. No la frena, y sigue disparando
	static inline final REVERIE_WAVES:Int = 3;
	static inline final REVERIE_EVERY:Float = 0.8;
	static inline final REVERIE_STARS:Int = 8;
	static inline final REVERIE_DPS:Float = 80;
	static inline final REVERIE_REACH:Float = 34;
	static inline final REVERIE_SAFE:Float = 4; // sin que la puedan tocar
	/** El rayo: cada fotograma de masterspark.png (el de Touhou 6, tools/danmaku_touhou.py) y a cuanto se amplia (3 pixeles de pantalla por cada uno). */
	static inline final SPARK_W:Int = 188;
	static inline final SPARK_H:Int = 576;
	static inline final SPARK_SCALE:Float = 0.75;

	// La interfaz, con la letra y las piezas de Touhou 11 (pedido del usuario, 23/12/2026; tools/ports/th11_hud.py): Biolinum para las frases, las cifras grandes
	// y las finas del juego y su letra pequena para teclas y nombre de la jefa. Rotulos, mensajes y adornos son imagenes de `danmaku/hud`
	static inline final FONT_LABEL:String = 'touhou-biolinum.otf';
	static inline final FONT_VALUE:String = 'touhou-digits.ttf'; // solo 0-9 , . / : + - s
	static inline final FONT_THIN:String = 'touhou-thin.ttf'; // solo cifras
	static inline final FONT_SMALL:String = 'touhou-small.ttf';
	static inline final GOLD:FlxColor = 0xFFFFD700;
	static inline final PAL_BOMB:FlxColor = 0xFF82FF58; // las estrellas de las bombas; las vidas, blancas
	static inline final PAL_BOSS:FlxColor = 0xFF9CEBFF; // la jefa
	static inline final PAL_CLOCK:FlxColor = 0xFFFF4040; // reloj en peligro, tramo de la carta, LAST LIFE
	static inline final PAL_SECOND:FlxColor = 0xFFDCDCEC; // texto secundario
	static inline final PAL_LABEL:FlxColor = 0xFFB4B4CC; // la leyenda de teclas y la musica
	// fondo de las cartas de hechizo (SpellcardBackground.ts de ToD)
	static inline final SPELL_FADE_IN:Float = 1; // por segundo
	static inline final SPELL_FADE_OUT:Float = 1.8;
	static inline final SPELL_ROT_1:Float = 0.22; // rad/s
	static inline final SPELL_ROT_2:Float = -0.38;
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
	/** Solo debug: `-dm-talk <n>` entra la jefa nada mas empezar, sin oleadas, y el dialogo arranca en esa linea (desde 0). */
	public static var debugTalk:Int = -1;
	/** Solo debug: `-dm-losses <n>`, las veces que ya se ha perdido este castillo (para ver la oferta de Raymond). */
	public static var debugLosses:Int = -1;

	var levelId:String;
	var fromMap:Bool;
	var who:String;
	var outfit:String;
	var data:Dynamic;

	var camBack:FlxCamera;
	var camField:FlxCamera;
	var camTalk:FlxCamera; // los retratos del dialogo: encima del campo, recortados a el y a resolucion de pantalla
	var camHUD:FlxCamera;
	var atlas:FlxAtlasFrames;

	// campo
	var fieldBg:FlxBackdrop;
	/** El escenario en 3D de la fase de su jefa (29/12/2026); sin el (las batallas de Raymond), la imagen que baja y la carta que gira. */
	var stage3:DmStage = null;
	var boss:DmTarget;
	var enemies:FlxTypedGroup<DmEnemy>;
	var items:FlxTypedGroup<DmItem>;
	var bullets:FlxTypedGroup<DmBullet>;
	var rings:FlxTypedGroup<DmRing>;
	var seals:FlxTypedGroup<DmSeal>;
	var booms:FlxTypedGroup<FlxSprite>;
	var warnings:FlxTypedGroup<FlxSprite>;
	var beam:FlxSprite;
	/** Las otras dos copias del rayo, abiertas en abanico, como en Touhou 6. */
	var beamSides:Array<FlxSprite> = [];
	var beamPulse:Float = 0;
	/** Humos de balas y hojas; y, aparte, los aros. */
	var bits:FlxTypedGroup<DmFx>;
	var waves:FlxTypedGroup<DmFx>;
	var dyingFx:Float = 0;
	#if debug
	/** `-dm-kill <s>`: a esos segundos se rompe el ataque en curso (para las capturas de su muerte y de las transiciones). */
	var killAt:Float = -1;
	#end
	/** Las dos capas del sello de Evil-Sealing Circle, sus muros y las estrellas de Stardust Reverie. */
	var walls:Array<FlxSprite> = [];
	var starWave:Int = 0;
	var circles:Array<DmSprite> = [];
	var circleX:Float = 0;
	var circleY:Float = 0;
	var stars:FlxTypedGroup<DmSeal>;
	var starTimer:Float = 0;
	var starTurn:Float = 0;
	/** Lleva el segundo disparo, con su spell card (DanmakuData.shotOf). */
	var second:Bool = false;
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
	/** Lo que cada jefa le hace al juego: el tiempo parado de Sakuya, la camara lenta de Youmu... (DmTricks). */
	var tricks:DmTricks;
	/** El jefe de cada fase si cambia (`boss` de la fase: el desfile del castillo 14); '' = el del nivel. */
	var bossLook:String = '';
	/** Lo que tarda en irse una invitada y en entrar la siguiente, y lo que le queda a la que entra. */
	static inline final GUEST_TIME:Float = 0.45;
	var guestTime:Float = 0;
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
	/** El personaje que entra deslizandose al declarar una carta (la jefa) o al usar una bomba (la jugable). */
	var bossCut:DmCutIn;
	var playerCut:DmCutIn;
	/** Las franjas «Spell Card Attack!!» que cruzan el campo al declarar una carta. */
	var spellAttack:FlxBackdrop;
	var spellBgAlpha:Float = 0;
	var spellBgFade:Int = 0; // 1 aparece, -1 se va

	// estado de la partida
	var lives:Int = START_LIVES;
	var bombs:Int = START_BOMBS;
	var score:Float = 0;
	var hiScore:Float = 0;
	var graze:Int = 0;
	var points:Int = 0;
	var invuln:Float = 0;
	var dying:Float = 0; // > 0: ha recibido el golpe y aun puede salvarse con una bomba
	/** Segundos desde que murio, mientras vuelve a salir (`comeBack`); -1 si no. */
	var reborn:Float = -1;
	/** Segundos que lleva borrando balas, desde que vuelve a entrar; -1 si no. */
	var sweep:Float = -1;
	/** A quien ha dado ya la onda de esta muerte. */
	var struck:Array<DmTarget> = [];
	/** Donde murio. */
	var deathX:Float = 0;
	var deathY:Float = 0;
	var bombTime:Float = -1; // segundos que lleva la bomba; -1 = ninguna
	var circle:DmSprite; // el circulo magico que gira detras de la jefa
	var runeRing:FlxSprite; // el anillo de runas de mas atras
	var bombLine:FlxSprite; // el nombre de la bomba de la jugable y su raya
	var bombText:FlxText;
	/** Lo que falta para que empiece el ataque de la carta recien declarada: mientras, ni balas, ni reloj, ni dano. */
	var declaring:Float = 0;
	var sfx:DmSound;
	var sparkSound:FlxSound;
	var deaths:Int = 0;
	var bombsUsed:Int = 0;
	/** Lo que da el traje (DanmakuData.perk). */
	var perk:String = '';
	/** El margen de ahora es el largo: salvarse gasta dos. */
	var border:Bool = false;
	static inline final BULLET_RING:Int = 16; // balas de una vez para que suene a corro
	var bulletSoundTimer:Float = 0;
	var turnSound:Float = 0;
	var bulletCount:Int = 0;
	var bubbleCount:Int = 0;
	var grazeSoundTimer:Float = 0;
	var damageSoundTimer:Float = 0;

	var phase:String = 'waves'; // waves, enter, talk, attack, break, dying, leave, clear, over
	var stageTime:Float = 0; // el reloj de las oleadas
	var playTime:Float = 0; // lo jugado de verdad: la pausa, los resultados y el mejor tiempo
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
	var bossLastX:Float = 0;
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

	// ---- bloque 2 de la auditoria de UX (22/12/2026): muescas, LAST LIFE, aro de la invulnerabilidad, ayudas de la primera vez y saltar el dialogo
	var barNotches:Array<FlxSprite> = [];
	var barFlash:FlxSprite;
	var barFlashTime:Float = -1; // segundos desde el paso a la carta; -1 = no se ve
	var barEdgeX:Float = 0; // donde acaba el tramo de la carta (y empieza el ataque normal) en la barra actual
	var lastLifeText:FlxText;
	var lastLifeFrame:Array<FlxSprite> = [];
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
	static inline final TALK_SINK:Float = 70; // lo que los retratos pasan del pie del campo: tapa el corte de abajo
	static inline final LABEL_TIME:Float = 0.35;
	static inline final LABEL_FROM:Float = 34;
	static inline final TALK_PLAYER_Y:Float = 236; // mientras hablan sube hasta aqui, por encima del cuadro
	var talkLines:Array<DmLine> = [];
	var talkIndex:Int = -1;
	/** Las frases de la jefa que han salido en la charla: con la segunda entran su rotulo y su tema. */
	var bossLines:Int = 0;
	var talkFull:String = ''; // la linea de ahora con sus saltos
	var talkShown:Float = 0;
	var talkWait:Float = 0;
	var talkParts:Array<FlxSprite> = [];
	/** Apodo, nombre y tema de la jefa: salen con su primera frase y se van con la siguiente de la jugable. */
	var talkLabel:Array<FlxText> = [];
	var labelX:Array<Float> = [];
	var labelIn:Float = 0;
	var labelOn:Bool = false;
	var labelSeen:Bool = false;
	/** Las dos que hablan (objects/danmaku/DmPortrait.hx), en su camara: quien habla se dibuja la ultima. */
	var talkers:FlxTypedGroup<DmTalker>;
	var talkPlayer:DmTalker;
	var talkBoss:DmTalker;
	var talkText:FlxText;
	var talkArrow:FlxSprite;

	// HUD
	var scoreText:FlxText;
	var hiText:FlxText;
	var powerText:FlxText;
	var powerCents:FlxText;
	var grazeText:FlxText;
	var pointText:FlxText;
	var lifeStars:Array<FlxSprite> = [];
	var bombStars:Array<FlxSprite> = [];
	var enemyMark:FlxSprite; // «ENEMY» al pie del campo, debajo de la jefa
	var bossName:FlxText;
	// la carta (ver `updateSpellHud`): su nombre sobre la raya roja y, debajo, «Bonus ... History n/m» (capturas / intentos de siempre)
	var spellText:FlxText;
	var spellLine:FlxSprite;
	var bonusLabel:FlxSprite;
	var bonusText:FlxText;
	var failedLabel:FlxSprite;
	var historyLabel:FlxSprite;
	var historyText:FlxText;
	var spellTime:Float = -1; // segundos desde que se declaro; -1 = no hay carta
	var spellOut:Float = -1; // segundos desde que se acabo (se va por la derecha)
	var spellLit:Float = 1;
	// mensajes (ver `showMessage`): el de paso y el del bono de la carta, con su cifra y su nota
	var messages:Array<DmMessage> = [];
	var hiShown:Bool = false;
	/** El rotulo de entrada (`buildTitle`) y lo opaca que queda cada parte. */
	var titleParts:Array<FlxSprite> = [];
	var titleAlphas:Array<Float> = [];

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
	var clearTitle:FlxSprite;
	var clearLeaving:Float = -1;
	var menuOptions:Array<String> = [];
	/** Las opciones que no existen aqui (CONTINUE y SAVE REPLAY del game over) salen apagadas y no se pueden elegir. */
	var menuEnabled:Array<Bool> = [];
	var menuSel:Int = 0;
	/** El bono de fin de nivel (STAGE CLEAR): ver `clearBonusFor`. */
	var clearBonus:Float = 0;
	var leaving:Bool = false;

	/** Reintentar desde la jefa (con el Spell Bookmark, el key item de Gaster; 23/12/2026): el poder con el que se llego a ella, o -1 si se juega entero. */
	var fromBoss:Float = -1;
	/** El poder al entrar la jefa en esta partida; -1 si no se ha llegado. */
	var bossPower:Float = -1;

	// ------------------------------------------------------------------------------------------- las dos batallas de Raymond (24/12/2026)
	/** La batalla en curso de su historia: lo que hay que hacer al acabar, si no se puede sobrevivir y si ya es un reintento (sin dialogo). */
	static var storyEnd:Bool->Void = null;
	public static var storyDoomed:Bool = false;
	static var storyRetry:Bool = false;
	/** En «Survive Raymond» ya paso la carta imposible: los reintentos empiezan donde vuelve el disparo. */
	static var storyArmed:Bool = false;
	/** La ultima acabo porque el jugador salio por el menu (y no por caer en la imposible). */
	public static var storyQuit(default, null):Bool = false;

	/** Abre una batalla de la historia de Raymond. `doomed`: no se puede sobrevivir. `onEnd(ganada)`: se llama al acabar; quien llama decide a que pantalla se va. */
	public static function startStory(level:String, doomed:Bool, onEnd:Bool->Void):Void
	{
		storyEnd = onEnd;
		storyDoomed = doomed;
		storyRetry = storyQuit = storyArmed = false;
		MusicBeatState.switchState(new DanmakuState(level, true));
	}

	/** Es una de las suyas: en la historia solo apunta que se ha ganado; no da logros ni estrella. */
	var story(get, never):Bool;
	inline function get_story():Bool
		return levelId.startsWith('raymond');

	/** Repetida desde el menu DANMAKUS (25/12/2026): con sus records, como un castillo, y vuelve alli. */
	var replay(get, never):Bool;
	inline function get_replay():Bool
		return story && !fromMap;

	/**
	 * «Survive Raymond» (rehecha el 24/12/2026 con el usuario): una sola vida y sin bombas. Su primera carta es imposible de esquivar, sin musica y sin disparo
	 * (`unarmed`): con el star power que hace falta sale a la vez un campo de fuerza que la aguanta entera; sin el (`doomed`), la primera bala es la ultima. Al
	 * acabarse vuelven la musica y el disparo, y ya se le puede hacer dano. Un reintento empieza ahi.
	 */
	var survival:Bool = false;
	var unarmed:Bool = false;
	var shield:FlxSprite = null; // el campo de fuerza y su aro
	var shieldRing:FlxSprite = null;
	var shieldTime:Float = -1; // segundos desde que sale; -1 = no hay
	var shieldOut:Float = -1; // segundos desde que se apaga
	static inline final SHIELD_R:Float = 34; // en pixeles del campo
	var doomed(get, never):Bool;
	inline function get_doomed():Bool
		return story && survival && storyDoomed;

	/** Segundos desde que empezo a atacar (con los descansos). */
	var storyClock:Float = 0;
	var doomEngines:Array<DmEngine> = null;
	var wallClock:Float = 0;
	var wallTurn:Float = 0;
	static inline final DOOM_WALL_AFTER:Float = 2.5; // segundos hasta que llega el primer cerco
	static inline final DOOM_WALL_EVERY:Float = 1.7;
	var glitch:DmGlitch = null;
	var noticeText:FlxText = null;
	var noticeTime:Float = 0;
	/** El dialogo del final (ganada): al acabar se va a negro y se llama a quien la abrio. */
	var winTalk:Bool = false;
	var endCam:FlxCamera = null;
	var endBlack:FlxSprite = null;
	var endVoice:RaymondDialogue = null;
	var endLines:Array<Dynamic> = null;
	var endTime:Float = -1;
	var endIndex:Int = -1;
	var endWait:Float = 0;
	var endWon:Bool = false;

	public function new(levelId:String, fromMap:Bool = false, ?who:String, ?outfit:String, fromBoss:Float = -1)
	{
		super();
		this.fromBoss = fromBoss;
		this.levelId = levelId;
		this.fromMap = fromMap; // las suyas en la historia tambien, con «BACK TO MAP» (`startStory`)
		// contra Raymond, con la que mas usa (24/12/2026); se cambia en la pausa
		this.who = who != null ? who : (story ? DanmakuData.mostUsed() : DanmakuData.lastCharacter());
		this.outfit = outfit != null ? outfit : DanmakuData.lastOutfit(this.who);
	}

	override function create()
	{
		persistentUpdate = true;
		#if debug if (DmTour.on) DmTour.begin(); #end
		// el campo llega a la esquina de arriba: el contador de FPS taparia el tiempo (vuelve en destroy)
		if (Main.fpsVar != null) Main.fpsVar.visible = false;
		data = DanmakuData.load(levelId);
		survival = data != null && DanmakuData.flag(data, 'survival', false);
		if (data != null && !noSave && (!story || replay)) DanmakuData.markSeen(levelId);
		hiScore = story && !replay ? 0 : DanmakuData.hiScore(levelId);
		if (data != null)
		{
			if (!story || replay)
			{
				if (!noSave) DanmakuData.recordUse(who);
				DanmakuData.recordTry(levelId);
			}
			cardTotal = DanmakuData.cardNames(levelId).length;
		}
		// desde el menu DANMAKUS, o de prueba (-danmaku raymond1): no la abrio la historia, y se vuelve al menu
		if (replay)
		{
			var from:String = levelId;
			storyEnd = function(won:Bool)
			{
				trace('Raymond: $from onEnd($won)');
				MusicBeatState.switchState(new ExtrasState(from));
			};
		}

		// camaras propias: MusicBeatState.create() pondria su PsychCamera encima (reset) si no se lo impidiera esto
		_psychCameraInitialized = true;
		camBack = new FlxCamera(0, 0, 640, 360, 2);
		camBack.bgColor = FlxColor.BLACK;
		camBack.pixelPerfectRender = true;
		camField = new FlxCamera(FIELD_X * 2, FIELD_Y * 2, FIELD_W, FIELD_H, 2);
		camField.bgColor = FlxColor.BLACK;
		camField.pixelPerfectRender = true;
		camTalk = new FlxCamera(FIELD_X * 2, FIELD_Y * 2, FIELD_W * 2, FIELD_H * 2);
		camTalk.bgColor = FlxColor.TRANSPARENT;
		camHUD = new FlxCamera();
		camHUD.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.reset(camBack);
		FlxG.cameras.add(camField, false);
		FlxG.cameras.add(camTalk, false);
		FlxG.cameras.add(camHUD, false);

		atlas = Paths.getSparrowAtlas(DanmakuData.art('sprites'));
		// las alas del marco de Touhou 11 del color del castillo, con su nombre en kanji y en las franjas del pie (tools/ports/th11_menus.py): 1280x720, en una camara a x2
		var frame:FlxSprite = new FlxSprite().loadGraphic(Paths.image(data == null ? 'danmaku/frame' : 'danmaku/frames/$levelId'));
		frame.setGraphicSize(640, 360);
		frame.updateHitbox();
		frame.antialiasing = false;
		frame.cameras = [camBack];
		add(frame);

		if (data == null)
		{
			// sin datos no hay partida: aviso y salida
			hudText(0, 330, 1280, 'Danmaku "$levelId" has no data (data/danmaku/$levelId.json)', 24, FlxColor.WHITE, CENTER, 'vcr.ttf', 1);
			super.create();
			new FlxTimer().start(2.5, function(_) finish());
			leaving = true;
			return;
		}

		buildField();
		tricks = new DmTricks(this);
		buildHUD();
		buildTalk();
		loadWaves();
		attacks = DanmakuData.list(data, 'phases');

		// el poder de salida del nivel (`power`: 1 en los primeros castillos y mas en los ultimos) y la red de seguridad
		player.power = DanmakuData.num(data, 'power', 1);
		if (fromBoss >= 0)
		{
			// derecho a la jefa: sin oleadas, y vuelve a empezar por su dialogo (el usuario, 29/12/2026: hasta entonces se saltaba)
			player.power = fromBoss;
			spawns = [];
			bossAt = 0.5;
		}
		perk = DanmakuData.perk(who, outfit);
		lives = START_LIVES + (perk == 'life' ? 1 : 0); // sin vidas extra al reintentar (decision del usuario, 22/12/2026): siempre las de serie
		if (survival) bombs = lives = 0; // una sola vida, sin bombas
		unarmed = survival && !storyArmed;
		if (story && storyRetry) talkLines = [];
		#if debug
		if (debugLives >= 0) lives = debugLives;
		if (startPower >= 0) player.power = startPower;
		if (startAt > 0)
		{
			stageTime = playTime = startAt;
			spawns = [for (s in spawns) if (s.at >= startAt) s];
		}
		if (debugTalk > -1)
		{
			spawns = [];
			bossAt = 0.5;
			talkIndex = Std.int(Math.min(debugTalk, talkLines.length - 1)) - 1;
		}
		#if debug
		var killArg:Int = Sys.args().indexOf('-dm-kill');
		if (killArg > -1) killAt = Std.parseFloat(Sys.args()[killArg + 1]);
		#end
		if (startAttackIndex > -1)
		{
			spawns = [];
			talkLines = [];
			bossAt = 0.5;
		}
		#end
		#if debug
		if (DmTour.on)
		{
			talkLines = [];
			DmTour.open('camino');
		}
		#end
		loadTalkers();

		super.create();

		// primero la musica del nivel; al entrar la jefa, la suya (bossEnter)
		// la musica propia de una carta (la ultima de Kaguya), leida ya: a mitad de la pelea se notaria el tiron
		for (a in attacks) if (DanmakuData.str(a, 'music', '') != '') Paths.music(DanmakuData.str(a, 'music', ''));
		#if debug
		if (debugLosses >= 0 && Main.isTestRun()) // la partida es una copia: en ella, sin ganar
		{
			DanmakuData.forgetDone(levelId, false);
			DanmakuData.setLosses(levelId, debugLosses);
			debugLosses = -1;
		}
		#end
		checkSpells(); // quien ya las tuviera todas de antes de que existiera el logro
		var track:String = DanmakuData.str(data, 'music', 'freakyMenu');
		if (track == '') track = DanmakuData.str(data, 'ambient', ''); // «Survive Raymond» va sin musica: solo un zumbido grave
		if (track != '') FlxG.sound.playMusic(Paths.music(track), 1);
		else if (FlxG.sound.music != null) FlxG.sound.music.stop();
		if (fromBoss < 0) showTitle();
		#if debug
		if (debugHelpSeen)
		{
			DanmakuData.markHelp('entry');
			DanmakuData.markHelp('hit');
		}
		#end
		// la primera vez que se juega cualquier danmaku: una linea de ayuda bajo la tarjeta de entrada (se guarda y no vuelve a salir)
		if (!story && !DanmakuData.helpSeen('entry'))
		{
			DanmakuData.markHelp('entry');
			showEntryHelp();
		}

		#if DISCORD_ALLOWED
		DiscordClient.changePresence(story ? 'Raymond' : 'Castle danmaku', DanmakuData.str(data, 'place', levelId));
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
			talkLines.push(dialogueLine(l));
		}
	}

	function dialogueLine(l:Dynamic):DmLine
	{
		var isBoss:Bool = DanmakuData.str(l, 'who', 'boss') == 'boss';
		var text:String = DanmakuData.str(l, 'text', '');
		return {boss: isBoss, face: DanmakuData.str(l, 'face', isBoss ? '' : 'neutral'), text: story ? Raymond.fill(text) : text};
	}

	// ------------------------------------------------------------------------------------------- construccion
	function bossFx(image:String, size:Int, count:Int, fps:Float):FlxSprite
	{
		var fx:FlxSprite = new FlxSprite().loadGraphic(Paths.image(DanmakuData.art('effects/' + image)), true, size * 2, size * 2);
		fx.animation.add('play', [for (i in 0...count) i], Std.int(Math.round(fps)), false);
		fx.animation.finishCallback = function(_) fx.visible = false;
		fx.antialiasing = true;
		fx.scale.set(DmSprite.UNIT, DmSprite.UNIT);
		fx.updateHitbox();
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
		var c:Null<FlxColor> = FlxColor.fromString(DanmakuData.str(data, 'color', '#FF78C8'));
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
		if (DmStage.has(levelId))
		{
			stage3 = new DmStage(levelId, FIELD_W, FIELD_H);
			stage3.cameras = [camField];
			add(stage3);
		}
		else
		{
			fieldBg = new FlxBackdrop(Paths.image('danmaku/fields/$levelId'), FlxAxes.Y);
			fieldBg.velocity.y = 20;
			fieldBg.antialiasing = true;
			addToField(fieldBg);
		}


		// cartas de hechizo: la imagen gira en dos capas en sentidos contrarios, con vineta
		var size:Int = Math.ceil(Math.sqrt(FIELD_W * FIELD_W + FIELD_H * FIELD_H) * 1.15);
		if (stage3 == null)
		{
			spellBg1 = spellLayer('danmaku/spells/$levelId', size);
			spellBg2 = spellLayer('danmaku/spells/$levelId', size);
		}
		spellVignette = new FlxSprite().loadGraphic(Paths.image('danmaku/spell_vignette'));
		spellVignette.antialiasing = true;
		spellVignette.visible = false;
		addToField(spellVignette);
		// el arte de carta, tambien por debajo del velo: el jugador que oscurece el fondo lo oscurece con el
		bossCut = new DmCutIn(true, FIELD_W, FIELD_H);
		playerCut = new DmCutIn(false, FIELD_W, FIELD_H);
		addToField(bossCut);
		if (who != 'marisa') addToField(playerCut); // el de Marisa, por delante de su rayo
		DmCutIn.preload(who, outfit);
		// las franjas, por encima del retrato como en los suyos
		spellAttack = new FlxBackdrop(Paths.image('danmaku/hud/spell_attack'));
		spellAttack.scale.set(0.5, 0.5);
		spellAttack.updateHitbox();
		spellAttack.antialiasing = true;
		spellAttack.pixelPerfectRender = false;
		spellAttack.moves = false;
		spellAttack.visible = false;
		addToField(spellAttack);
		if (DanmakuData.flag(data, 'glitch', false))
		{
			glitch = new DmGlitch(FIELD_W, FIELD_H);
			for (s in glitch.members) s.cameras = [camField];
			add(glitch);
		}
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

		items = fieldGroup();
		add(sfx = new DmSound(FIELD_W));
		player = new DmPlayer(atlas, who, outfit);
		player.arm(DanmakuData.shotOf(who));
		second = player.kind == 1;
		player.sfx = sfx;
		player.x = FIELD_W / 2;
		player.y = FIELD_H - 50;
		player.beams.cameras = player.shots.cameras = [camField];
		add(player.beams);
		add(player.shots);
		enemies = fieldGroup();

		var id:String = DanmakuData.str(data, 'boss', levelId);
		runeRing = new FlxSprite().loadGraphic(Paths.image('danmaku/hud/rune_ring'));
		runeRing.antialiasing = true;
		runeRing.moves = false;
		runeRing.visible = false;
		addToField(runeRing);
		circle = new DmSprite(atlas);
		circle.frameTo('magic_circle');
		circle.visible = false;
		addToField(circle);
		boss = new DmTarget(atlas);
		boss.animation.addByPrefix('idle', 'boss_${id}_', 8, true);
		boss.animation.addByPrefix('move', 'bossmove_${id}_', 8, true);
		// el desfile: cada fase puede traer otro jefe (sus animaciones, cargadas ya)
		for (ph in DanmakuData.list(data, 'phases'))
		{
			var look:String = DanmakuData.str(ph, 'boss', '');
			if (look == '' || boss.animation.getByName('idle_' + look) != null) continue;
			boss.animation.addByPrefix('idle_' + look, 'boss_${look}_', 8, true);
			boss.animation.addByPrefix('move_' + look, 'bossmove_${look}_', 8, true);
		}
		for (ph in DanmakuData.list(data, 'phases'))
			if (DanmakuData.str(ph, 'name', '') != '') DmCutIn.preload(DanmakuData.str(ph, 'boss', id));
		boss.animation.play('idle');
		boss.updateHitbox();
		boss.cx = FIELD_W / 2;
		boss.cy = -40;
		boss.open = boss.visible = false;
		addToField(boss);
		for (i in 0...4)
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
		if (survival)
		{
			for (name in ['shield', 'shield_ring'])
			{
				var s:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/hud/$name'));
				s.antialiasing = true;
				s.moves = false;
				s.visible = false;
				addToField(s);
				if (shield == null) shield = s else shieldRing = s;
			}
		}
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
		for (i in 0...2)
		{
			var c:DmSprite = new DmSprite(atlas);
			c.frameTo('reimu_circulo_0');
			c.visible = false;
			circles.push(c);
			addToField(c);
		}
		for (i in 0...8) // dos rondas de muros a la vez
		{
			var wall:FlxSprite = new FlxSprite().loadGraphic(Paths.image(DanmakuData.art('effects/sealwall')));
			wall.antialiasing = true;
			wall.moves = false;
			wall.blend = ADD;
			wall.color = 0xFFFF6078;
			wall.visible = false;
			walls.push(wall);
			addToField(wall);
		}
		seals = fieldGroup();
		stars = fieldGroup();
		for (i in 0...3)
		{
			var ray:FlxSprite = new FlxSprite().loadGraphic(Paths.image(DanmakuData.art('masterspark')), true, SPARK_W, SPARK_H);
			ray.antialiasing = true;
			ray.moves = false;
			ray.origin.set(SPARK_W / 2, SPARK_H); // gira y crece desde la jugable
			ray.visible = false;
			if (i < 2)
			{
				ray.blend = ADD;
				beamSides.push(ray);
			}
			else beam = ray; // el de en medio, por encima
			addToField(ray);
		}
		if (who == 'marisa') addToField(playerCut);
		waves = fieldGroup(true);
		bits = fieldGroup(true);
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
		s.antialiasing = true;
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
		t.antialiasing = true;
		t.cameras = [camHUD];
		add(t);
		return t;
	}

	/** Una pieza de `danmaku/hud` (estan al doble que en Touhou 11), en la ventana. */
	function hudImage(name:String, x:Float, y:Float, size:Float = 1, ?camera:FlxCamera):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('danmaku/hud/' + name));
		spr.scale.set(size, size);
		spr.updateHitbox();
		spr.antialiasing = true;
		spr.cameras = [camera == null ? camHUD : camera];
		add(spr);
		return spr;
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
		if ((focus.length + 9) * 12 <= 1280 - VALUE_X) focus += ' (HITBOX)'; // con nombres largos de mando no cabe y saltaria de linea
		var values:Array<String> = [
			DanmakuKeys.move(),
			DanmakuKeys.names('dm_shoot'),
			DanmakuKeys.names('dm_bomb'),
			focus,
			DanmakuKeys.pause(talk)
		];
		for (i in 0...legendValues.length) legendValues[i].text = values[i];
		nextLineText.visible = talk;
		if (talk) nextLineText.text = backend.GameLines.at('danmaku_play', 2, ['KEY' => DanmakuKeys.nextLine()]);
	}

	static inline final LABEL_X:Float = 916; // donde acaban los rotulos del panel
	static inline final VALUE_X:Float = 942; // y donde empiezan sus cifras

	/** El panel como el de Touhou 11: rotulos blancos arrimados a la derecha y, al lado, cifras y estrellas. */
	function buildHUD()
	{
		var mid:Float = ((FIELD_X + FIELD_W) * 2 + 1280) / 2;
		// donde el suyo pone la dificultad, el castillo, con el borde de su color
		var edge:FlxColor = bossColor().getDarkened(0.45);
		hudText(mid - 300, 14, 600, DanmakuData.str(data, 'castle', ''), 24, FlxColor.WHITE, CENTER).borderColor = edge;
		hudText(mid - 300, 40, 600, DanmakuData.str(data, 'place', ''), 44, FlxColor.WHITE, CENTER, null, 3).borderColor = edge;

		var rows:Array<Array<Dynamic>> = [
			['hiscore', 120], ['score', 160], ['player', 214], ['bomb', 254], ['power', 308], ['point', 348], ['graze', 388]
		];
		for (r in rows)
		{
			var label:FlxSprite = hudImage('label_' + r[0], 0, r[1]);
			label.x = LABEL_X - label.width;
		}
		function value(y:Float, x:Float = 0, size:Int = 32, text:String = ''):FlxText
			return hudText(VALUE_X + x, y, 0, text, size, FlxColor.WHITE, null, FONT_VALUE);
		hiText = value(120);
		scoreText = value(160);
		// «2.58/4.00» con los decimales pequenos
		powerText = value(308);
		powerCents = value(308 + 11, 24, 20);
		value(308, 68, 32, '/4');
		value(308 + 11, 116, 20, '.00');
		pointText = value(348);
		grazeText = value(388);
		for (i in 0...MAX_LIVES)
		{
			lifeStars.push(hudImage('star', VALUE_X + i * 27, 216));
			var b:FlxSprite = hudImage('star', VALUE_X + i * 27, 256);
			b.color = PAL_BOMB;
			bombStars.push(b);
		}

		// la leyenda de teclas: lo que funciona ahora, con el teclado o con el mando (`DanmakuKeys`, `refreshLegend`)
		var labels:Array<String> = ['Move', 'Shoot', 'Bomb', 'Focus', 'Pause'];
		for (i in 0...labels.length)
		{
			hudText(LABEL_X - 200, 464 + i * 30, 200, labels[i], 24, PAL_LABEL, RIGHT);
			legendValues.push(hudText(VALUE_X, 467 + i * 30, 1280 - VALUE_X, '', 22, PAL_SECOND, null, FONT_SMALL));
		}
		nextLineText = hudText(mid - 300, 624, 600, '', 22, GOLD, CENTER);
		nextLineText.visible = false;
		refreshLegend();
		musicText = hudText(mid - 304, 678, 608, '', 20, PAL_LABEL, CENTER);
		showMusic('musicTitle');

		var fx:Float = FIELD_X * 2;
		var fy:Float = FIELD_Y * 2;
		var fw:Float = FIELD_W * 2;
		buildSpellHud();
		buildBossBar(fx, fy, fw);
		enemyMark = hudImage('enemy', 0, 696);
		enemyMark.visible = false;

		buildTitle();
		buildHelp(fx, fy, fw);
	}

	/** La linea de la musica, al pie del panel. */
	function showMusic(field:String, ?of:Dynamic)
	{
		var title:String = DanmakuData.str(of == null ? data : of, field, '');
		musicText.text = title == '' ? '' : '\u266A ' + title;
	}

	/**
	 * Lo de la auditoria de UX, bloque 2 (22/12/2026): el aviso LAST LIFE (rotulo en el panel y marco rojo suave, **sin parpadeo**) y las dos ayudas de la primera vez
	 * (la linea bajo la tarjeta de entrada y la pista del primer golpe). Todo en la ventana, con las fuentes y colores de la guia de estilo.
	 */
	function buildHelp(fx:Float, fy:Float, fw:Float)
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
		lastLifeText = hudText(VALUE_X, 214, 300, backend.GameLines.at('danmaku_play'), 30, PAL_CLOCK);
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
		helpLine1 = hudText(fx + 8, 0, fw - 16, '', 30, FlxColor.WHITE, CENTER);
		helpLine2 = hudText(fx + 8, 0, fw - 16, '', 22, PAL_SECOND, CENTER);
		for (t in [helpLine1, helpLine2]) t.visible = false;

		// la pista del primer golpe: una placa con borde dorado, centrada en el campo
		var edge:FlxSprite = rect(0, 0, 10, 10, 0xFFC8A060, hintParts);
		var back:FlxSprite = rect(0, 0, 10, 10, FlxColor.BLACK, hintParts);
		hintAlphas = [0.9, 0.85];
		hintLine1 = hudText(fx, 0, fw, '', 30, FlxColor.WHITE, CENTER);
		hintLine2 = hudText(fx, 0, fw, '', 22, PAL_SECOND, CENTER);
		for (t in [hintLine1, hintLine2]) t.visible = false;
	}

	/**
	 * La barra de la jefa a la TH11 (en pixeles de la ventana, dentro del campo): arriba, la barra (blanca = vida del ataque normal, roja =
	 * la de la carta que le sigue), debajo su nombre y una estrella por cada barra que queda, y a la derecha el reloj, grande, con los decimales
	 * pequenos.
	 */
	static inline final BAR_X:Float = 28;
	static inline final BAR_W:Float = 500;
	static inline final BAR_Y:Float = 18;
	static inline final BAR_H:Int = 5;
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
		bossName = hudText(BAR_X - 2, BAR_Y + 8, 400, DanmakuData.str(data, 'name', levelId), 20, PAL_BOSS, null, FONT_SMALL);
		bossName.visible = false;
		for (i in 0...8)
		{
			var g:FlxSprite = hudImage('star', BAR_X + i * 17, BAR_Y + 32, 0.6);
			g.visible = false;
			bossStars.push(g);
		}
		var right:Float = fx + fw - 6;
		timerSmall = hudText(right - 44, fy + 14, 0, '', 22, FlxColor.WHITE, LEFT, FONT_VALUE);
		timerBig = hudText(right - 44 - 110, fy + 1, 112, '', 38, FlxColor.WHITE, RIGHT, FONT_VALUE);
		timerBig.visible = timerSmall.visible = false;
	}

	function showBossBar(on:Bool)
	{
		barBack.visible = timerBig.visible = timerSmall.visible = bossName.visible = on;
		if (unarmed) barBack.visible = false;
		if (!on)
		{
			for (b in barSegs) b.visible = false;
			for (n in barNotches) n.visible = false;
			barFlash.visible = enemyMark.visible = false;
			barFlashTime = -1;
			for (g in bossStars) g.visible = false;
		}
	}

	/** Las barras (grupos de fases con el mismo `bar`, un ataque normal y su carta) de la lista de ataques en curso. */
	function barOf(i:Int):Int
		return Std.int(DanmakuData.num(attacks[i], 'bar', i));

	/**
	 * Dibuja la barra de la fase `index` con la fraccion `frac` de su vida: dentro de una barra el ultimo ataque va a la izquierda (rojo si es
	 * carta) y el primero a la derecha (blanco si es normal), y se gasta de derecha a izquierda; los ataques de otras barras no cuentan.
	 * Estrellas: una por cada barra que queda, sin contar la actual.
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
		for (i in 0...bossStars.length) bossStars[i].visible = i < last - current; // las barras que quedan despues de esta: en la ultima, ninguna (24/12/2026)
		if (unarmed) for (s in barSegs.concat(barNotches)) s.visible = false;
	}

	// ---- la carta y los mensajes, con las medidas de Touhou 11 (23/12/2026). Van en `camTalk`: se recortan al campo
	static inline final SPELL_LINE_SIZE:Float = 0.9;
	static inline final SPELL_LOW:Float = 566; // donde aparece (al 80 % del alto del campo)
	static inline final SPELL_HIGH:Float = 6; // y donde se queda
	static inline final SPELL_GROW:Float = 0.5; // el nombre llega encogiendo de x4 a su tamano en este tiempo; la raya, en el doble
	static inline final SPELL_WAIT:Float = 1; // se queda abajo hasta aqui
	static inline final SPELL_RISE:Float = 1; // y sube
	static inline final SPELL_LEAVE:Float = 0.5; // al acabar, se va por la derecha
	static inline final SPELL_NEAR:Float = 62; // con la jugable por encima de esta altura (del campo), a media luz
	static inline final BOMB_NAME_TIME:Float = 2.6;
	var bombNameTime:Float = -1; // segundos desde que se uso la bomba; -1 = no se ve su nombre
	static inline final ATTACK_TIME:Float = 2.4; // lo que duran las franjas, y lo que tarda en empezar el ataque de una carta
	static inline final CIRCLE_SIZE:Float = 106.5; // el circulo magico: crece hasta el doble en 1 s y late entre 1,6 y 2 veces esto
	static inline final RING_SIZE:Float = 280; // el anillo de runas, detras

	function buildSpellHud()
	{
		spellLine = hudImage('spell_line', 0, 0, 1, camTalk);
		bonusLabel = hudImage('bonus', 0, 0, 0.9, camTalk);
		failedLabel = hudImage('failed', 0, 0, 0.9, camTalk);
		historyLabel = hudImage('history', 0, 0, 0.9, camTalk);
		spellText = hudText(0, 0, 0, '', 26, FlxColor.WHITE);
		bonusText = hudText(0, 0, 0, '', 18, FlxColor.WHITE, null, FONT_THIN);
		historyText = hudText(0, 0, 0, '', 18, FlxColor.WHITE, null, FONT_THIN);
		for (t in [spellText, bonusText, historyText]) t.cameras = [camTalk];
		bombLine = hudImage('bomb_line', 0, 0, 1, camTalk);
		bombLine.flipX = true;
		bombText = hudText(0, 0, 0, DanmakuData.bombName(who, second ? 1 : 0), 26, FlxColor.WHITE);
		bombText.cameras = [camTalk];
		bombLine.visible = bombText.visible = false;
		hideSpellHud();
		for (i in 0...2)
		{
			var note:Array<FlxText> = [];
			if (i == 1)
			{
				note.push(hudText(0, 0, FIELD_W * 2, '', 32, FlxColor.WHITE, CENTER, FONT_VALUE));
				note.push(hudText(0, 0, FIELD_W * 2, '', 24, PAL_SECOND, CENTER));
			}
			for (t in note) t.cameras = [camTalk];
			var m:DmMessage = {sprite: hudImage('msg_extend', 0, 0, 1, camTalk), texts: note, time: -1, length: 1, blink: false};
			messages.push(m);
			hideMessage(m);
		}
	}

	function hideSpellHud()
	{
		spellTime = spellOut = -1;
		for (o in spellParts()) o.visible = false;
	}

	inline function spellParts():Array<FlxSprite>
		return [spellLine, spellText, bonusLabel, bonusText, failedLabel, historyLabel, historyText];

	/**
	 * El nombre de la carta como en Touhou 11: aparece abajo a la derecha encogiendo sobre su raya roja, espera, sube a su sitio y debajo sale la linea del bono; se
	 * apaga a medias si la jugable se acerca, y al acabar la carta se va por la derecha. Todo por tiempo: con un menu abierto se para solo.
	 */
	function updateSpellHud(dt:Float)
	{
		if (spellTime < 0) return;
		spellTime += dt;
		if (spellOut >= 0)
		{
			spellOut += dt;
			if (spellOut >= SPELL_LEAVE)
			{
				hideSpellHud();
				return;
			}
		}
		var rise:Float = FlxEase.cubeInOut(FlxMath.bound((spellTime - SPELL_WAIT) / SPELL_RISE, 0, 1));
		var near:Bool = rise >= 1 && player.y < SPELL_NEAR;
		spellLit = FlxMath.bound(spellLit + (near ? -dt : dt) / 0.25, 0.5, 1);
		var top:Float = FlxMath.lerp(SPELL_LOW, SPELL_HIGH, rise);
		var right:Float = FIELD_W * 2 + (spellOut < 0 ? 0 : FlxEase.quadIn(spellOut / SPELL_LEAVE) * FIELD_W * 2);

		// los dos crecen desde su esquina de arriba a la derecha
		function grow(o:FlxSprite, x:Float, y:Float, size:Float, time:Float)
		{
			var k:Float = 4 - 3 * FlxEase.quadOut(Math.min(1, spellTime / time));
			o.origin.set(o.frameWidth, 0);
			o.scale.set(size * k, size * k);
			o.setPosition(x - o.frameWidth, y);
			o.alpha = spellLit * Math.min(1, spellTime / SPELL_GROW);
			o.visible = true;
		}
		spellLine.offset.set();
		grow(spellLine, right + 6, top, SPELL_LINE_SIZE, SPELL_GROW * 2);
		grow(spellText, right - 8, top + 29, 1, SPELL_GROW);

		var info:Float = FlxMath.bound((spellTime - SPELL_WAIT - SPELL_RISE / 2) / 0.5, 0, 1) * spellLit;
		var x:Float = right - 8;
		function put(o:FlxSprite, gap:Float, dy:Float)
		{
			x -= o.width;
			o.setPosition(x, top + 66 + dy);
			o.alpha = info;
			o.visible = info > 0;
			x -= gap;
		}
		put(historyText, 2, -2);
		put(historyLabel, 10, 0);
		put(captured ? bonusText : failedLabel, 2, captured ? -2 : 0);
		put(bonusLabel, 0, 0);
		(captured ? failedLabel : bonusText).visible = false;
	}

	/** El nombre de la bomba, como el de una carta pero abajo a la izquierda y sin subir. */
	function updateBombHud(dt:Float)
	{
		if (bombNameTime < 0) return;
		bombNameTime += dt;
		if (bombNameTime >= BOMB_NAME_TIME)
		{
			bombNameTime = -1;
			bombLine.visible = bombText.visible = false;
			return;
		}
		function grow(o:FlxSprite, x:Float, y:Float, size:Float, time:Float)
		{
			var k:Float = 4 - 3 * FlxEase.quadOut(Math.min(1, bombNameTime / time));
			o.origin.set(0, 0);
			o.scale.set(size * k, size * k);
			o.setPosition(x, y);
			o.alpha = Math.min(1, Math.min(bombNameTime / SPELL_GROW, (BOMB_NAME_TIME - bombNameTime) / 0.3));
			o.visible = true;
		}
		bombLine.offset.set();
		grow(bombLine, -6, SPELL_LOW, SPELL_LINE_SIZE, SPELL_GROW * 2);
		grow(bombText, 8, SPELL_LOW + 29, 1, SPELL_GROW);
	}

	/** Un mensaje de Touhou 11: `name` es su dibujo (`danmaku/hud/msg_*`); con `value` o `note`, el del bono de la carta; sin ellos, uno de paso. */
	function showMessage(name:String, value:String = '', note:String = '', blink:Bool = false)
	{
		var main:Bool = value != '' || note != '';
		var m:DmMessage = messages[main ? 1 : 0];
		m.sprite.loadGraphic(Paths.image('danmaku/hud/msg_' + name));
		m.sprite.scale.set(1, 1);
		m.sprite.updateHitbox();
		// el de paso, por debajo de la jefa, y mas abajo si ya esta el del bono
		m.sprite.setPosition(FIELD_W - m.sprite.width / 2, main ? 176 : (messages[1].time >= 0 ? 320 : 200));
		m.sprite.color = FlxColor.WHITE;
		m.time = 0;
		m.length = main ? 2.5 : 1.8;
		m.blink = blink;
		if (main)
		{
			var y:Float = 176 + m.sprite.height + 2;
			for (i => text in [value, note])
			{
				m.texts[i].text = text;
				m.texts[i].y = y;
				if (text != '') y += i == 0 ? 40 : 0;
			}
		}
		updateMessage(m, 0);
	}

	function hideMessage(m:DmMessage)
	{
		m.time = -1;
		m.sprite.visible = false;
		for (t in m.texts) t.visible = false;
	}

	/** Se abren de arriba abajo en un parpadeo y se cierran igual; el del bono conseguido, ademas, centellea al salir. */
	function updateMessage(m:DmMessage, dt:Float)
	{
		if (m.time < 0) return;
		m.time += dt;
		if (m.time >= m.length)
		{
			hideMessage(m);
			return;
		}
		var open:Float = Math.min(1, Math.min(m.time / 0.17, (m.length - m.time) / 0.33));
		m.sprite.scale.y = Math.max(0.02, open);
		m.sprite.visible = true;
		m.sprite.color = m.blink && ClientPrefs.data.flashing && m.time < 0.4 && Std.int(m.time * 30) % 2 == 1 ? 0xFF808080 : FlxColor.WHITE;
		for (t in m.texts)
		{
			t.visible = t.text != '';
			t.alpha = open;
		}
	}

	// ------------------------------------------------------------------------------------------- dialogo
	/**
	 * Como en Touhou 11 (23/12/2026, maqueta B elegida por el usuario): sin cuadro. El texto va encima de los retratos, letra a letra, sobre una sombra suave; no dice quien
	 * habla (lo dicen el retrato encendido y el color de la letra), y la jefa trae al presentarse un rotulo con su apodo, su nombre y su tema.
	 */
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
		part(DmMenu.image('talk_shade', FIELD_X * 2, FIELD_Y * 2 + 530));
		talkText = cast part(hudText(FIELD_X * 2 + 54, FIELD_Y * 2 + 580, 534, '', 31, FlxColor.WHITE));
		talkText.borderColor = 0xFF140810;
		@:privateAccess talkText._defaultFormat.leading = 6;
		@:privateAccess talkText.updateDefaultFormat();
		var color:FlxColor = bossColor();
		var edge:FlxColor = FlxColor.interpolate(FlxColor.BLACK, color, 0.28);
		var right:Float = FIELD_X * 2 + FIELD_W * 2 - 24;
		function label(text:String, y:Float, size:Int, fill:FlxColor, border:Int)
		{
			var t:FlxText = hudText(0, FIELD_Y * 2 + y, 0, text, size, fill, null, null, border);
			t.borderColor = edge;
			t.x = right - t.width;
			t.visible = false;
			talkLabel.push(t);
			labelX.push(t.x);
		}
		label(DanmakuData.str(story ? data : DmMenu.castle(levelId), 'epithet', ''), 464, 22, FlxColor.interpolate(color, FlxColor.WHITE, 0.6), 2);
		label(DanmakuData.str(data, 'name', ''), 484, 40, FlxColor.WHITE, 3);
		var theme:String = DanmakuData.str(data, 'bossTitle', '').split(' (')[0];
		label(theme == '' ? '' : '\u266A ' + theme, 533, 19, 0xFFDCDCDC, 2);
		// el triangulo de "sigue"
		talkArrow = new FlxSprite(FIELD_X * 2 + 586, FIELD_Y * 2 + 662).makeGraphic(14, 8, FlxColor.TRANSPARENT, true);
		for (row in 0...4) talkArrow.pixels.fillRect(new openfl.geom.Rectangle(row * 2, row * 2, 14 - row * 4, 2), FlxColor.WHITE);
		part(talkArrow);

		talkers = new FlxTypedGroup<DmTalker>();
		talkers.cameras = [camTalk];
		talkers.active = false;
		add(talkers);
	}

	/** Las dos que hablan, con las caras que van a poner ya cargadas (al crear el nivel, para que el dialogo no de un tiron). */
	function loadTalkers()
	{
		if (talkLines.length == 0) return;
		function talker(who:String, isBoss:Bool):DmTalker
		{
			var t:DmTalker = new DmTalker(who, isBoss ? null : outfit, isBoss, ['neutral'].concat([for (l in talkLines) if (l.boss == isBoss) l.face]),
				FIELD_W * 2, FIELD_H * 2 + TALK_SINK);
			talkers.add(t);
			return t;
		}
		talkPlayer = talker(who, false);
		talkBoss = talker(DanmakuData.str(data, 'boss', ''), true);
	}

	/** Los retratos entran, se turnan y, acabado el dialogo, se van y se sueltan (la pelea ya ha empezado). */
	function updateTalkers(dt:Float)
	{
		if (labelOn || labelIn > 0)
		{
			labelIn = FlxMath.bound(labelIn + (labelOn ? dt : -dt) / LABEL_TIME, 0, 1);
			for (i => t in talkLabel)
			{
				t.visible = labelIn > 0;
				t.alpha = labelIn;
				t.x = labelX[i] + LABEL_FROM * (1 - FlxEase.quadOut(labelIn));
			}
		}
		if (talkPlayer == null || (phase != 'talk' && !talkPlayer.leaving)) return;
		talkPlayer.tick(dt);
		talkBoss.tick(dt);
		if (!talkPlayer.gone) return;
		remove(talkers, true);
		talkers.destroy();
		talkers = null;
		talkPlayer = talkBoss = null;
	}

	function startTalk()
	{
		phase = 'talk';
		clearBullets(false);
		for (o in talkParts) o.visible = true;
		talkPlayer.look('neutral');
		talkBoss.look('neutral');
		// mantener Esquivar (ESPACIO; con mando, su boton) salta el dialogo y va directo a la jefa: la misma pieza que las canciones (22/12/2026).
		// Arriba a la derecha del campo (23/12/2026): encima del cuadro caia sobre el retrato de la jefa, y abajo de la ventana, sobre la linea «Music:»
		skipHold = new HoldToSkip(skipTalk, camHUD, false, FIELD_X * 2 + FIELD_W * 2 - 44 - 14, FIELD_Y * 2 + 14);
		add(skipHold);
		nextLine();
	}

	/** Se acabo el dialogo (se ha leido entero o se ha saltado): fuera el cuadro y la pieza de saltar, y a pelear. */
	function endTalk()
	{
		for (o in talkParts) o.visible = false;
		talkPlayer.leaving = talkBoss.leaving = true;
		labelOn = false;
		if (skipHold != null)
		{
			skipHold.finish();
			remove(skipHold, true);
			skipHold.destroy();
			skipHold = null;
		}
		if (winTalk) afterWinTalk();
		else startFight();
	}

	/** Dicho lo suyo: la de Raymond se funde a negro; la de un castillo, su STAGE CLEAR. */
	function afterWinTalk()
	{
		if (story && !replay)
		{
			showEnd(true);
			return;
		}
		phase = 'clear';
		win();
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
		talkShown = talkWait = 0;
		talkText.text = '';
		talkText.color = FlxColor.interpolate(FlxColor.WHITE, line.boss ? bossColor() : player.style.color, 0.18);
		if (line.boss) bossLines++;
		// su rotulo y su tema, a la vez y con su segunda frase (fase 4 de Touhou 11); las de Raymond y la charla de ganar, con la primera
		if (line.boss && !labelSeen && (bossLines > 1 || winTalk || story))
		{
			labelOn = labelSeen = true;
			if (!winTalk && !story) startBossMusic();
		}
		else labelOn = labelOn && line.boss;
		var speaker:DmTalker = line.boss ? talkBoss : talkPlayer;
		speaker.look(line.face);
		talkPlayer.talking = !line.boss;
		talkBoss.talking = line.boss;
		// quien habla, delante
		talkers.remove(speaker, true);
		talkers.add(speaker);
		// el texto, partido ya en las lineas que ocupara: al escribirse letra a letra, ninguna palabra salta de linea
		talkText.text = line.text;
		talkFull = [for (i in 0...talkText.textField.numLines) StringTools.rtrim(talkText.textField.getLineText(i))].join('\n');
		talkText.text = '';
	}

	function updateTalk(dt:Float)
	{
		var full:String = talkFull;
		var before:Int = Std.int(talkShown);
		talkShown = Math.min(full.length, talkShown + TALK_SPEED * dt);
		var now:Int = Std.int(talkShown);
		if (now != before)
		{
			talkText.text = full.substr(0, now);
			if (now % 2 == 0) sfx.play('talk');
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
		if (noticeTime > 0)
		{
			if (menuMode == null) noticeTime -= elapsed;
			noticeText.alpha = menuMode != null ? 0 : FlxMath.bound(noticeTime / 0.5, 0, 1);
		}
		if (endTime >= 0)
		{
			updateEnd(elapsed);
			return;
		}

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
		// ni en la charla de la jefa ya vencida: al salir desde ahi se perderia lo ganado
		if (phase != 'clear' && phase != 'over' && !winTalk && pauseRequested(elapsed) #if debug && !bot #end)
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
			if (Sys.args().contains('-dm-hit')) hitPlayer(); // -dm-hit: un golpe de verdad, con su margen para la bomba
			else die(); // pierde una vida ya, sin esperar a un golpe (para capturar LAST LIFE y el aro de la invulnerabilidad)
		}
		#end
		var dt:Float = Math.min(elapsed, 1 / 30); // a tirones no se atraviesan balas
		// las que estan apareciendo (DmBullet.appearing), tambien con el tiempo parado: los cuchillos de Sakuya salen entonces
		for (b in bullets.members) if (b != null && b.exists && b.appearing > 0) b.appearing -= dt;
		var flow:Float = tricks.flow(dt);
		if (flow <= 0) // Sakuya ha parado el tiempo: solo se mueve ella
		{
			tricks.hold(dt);
			updateHUD();
			return;
		}
		dt *= flow;
		if (phase != 'talk')
		{
			stageTime += dt;
			playTime += dt;
		}
		frozenTime -= dt;
		bulletSoundTimer -= dt;
		turnSound -= dt;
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
		if (sweep >= 0) sweepBullets(dt);
		updateStage(dt, steps);
		tricks.update(dt);
		updateEnemies(dt, steps);
		updateBomb(dt);
		updateTalkers(dt);
		bossCut.tick(dt);
		playerCut.tick(dt);
		updateBullets(dt);
		#if debug if (DmTour.on && (phase == 'waves' || (phase == 'attack' && declaring <= 0))) DmTour.step(dt, bulletCount); #end
		updateLasers(dt);
		updateVeil(dt);

		updateRings(dt);
		updateItems(dt);
		updateSpellBg(dt);
		updateHUD();
		updateExtras(dt);
		if (glitch != null)
		{
			glitch.level = attacks.length > 1 ? FlxMath.bound(attackIndex / (attacks.length - 1), 0, 1) : 0;
			glitch.tick(dt);
		}
	}

	// ------------------------------------------------------------------------------------------- Raymond
	/** Una linea en medio del campo, unos segundos. */
	function notice(text:String, color:FlxColor)
	{
		if (text == '') return;
		if (noticeText == null) noticeText = hudText(FIELD_X * 2, FIELD_Y * 2 + 440, FIELD_W * 2, '', 30, FlxColor.WHITE, CENTER);
		noticeText.text = text;
		noticeText.color = color;
		noticeTime = 3.5;
	}

	/** La imposible: pasado `doomAt`, a sus cartas se les suma `doom` y, unos segundos despues, corros que se cierran sobre ella sin un hueco por el que quepa. */
	function updateStory(dt:Float, steps:Int)
	{
		storyClock += dt;
		if (!unarmed || phase != 'attack' || declaring > 0) return;
		if (doomEngines == null)
		{
			doomEngines = enginesFor(DanmakuData.list(data, 'doom'));
			camField.shake(0.008, 0.6);
			if (!doomed) raiseShield(); // en el mismo instante en que empieza
		}
		for (i in 0...steps) runEngines(doomEngines, boss.cx, boss.cy, patternClock + (steps - 1 - i) * DmEngine.STEP);
		if (attackTime < DOOM_WALL_AFTER) return;
		wallClock -= dt;
		if (wallClock > 0) return;
		wallClock = DOOM_WALL_EVERY;
		wall();
	}

	/** El campo de fuerza amarillo del star power. */
	function raiseShield()
	{
		shieldTime = 0;
		shield.visible = shieldRing.visible = true;
		sfx.play('shield');
		if (ClientPrefs.data.flashing) camField.flash(0x60FFE070, 0.4);
		burst(player.x, player.y, 0xFFFFE070, 24);
	}

	/** Sale creciendo, late y gira mientras dura, y al acabarse la carta se abre y se va. Las balas que lo tocan se deshacen. */
	function updateShield(dt:Float)
	{
		if (shieldTime < 0) return;
		shieldTime += dt;
		if (shieldOut >= 0 && (shieldOut += dt) >= 0.6)
		{
			shieldTime = shieldOut = -1;
			shield.visible = shieldRing.visible = false;
			return;
		}
		invuln = Math.max(invuln, 0.2);
		player.body.visible = true; // sin el parpadeo de la invulnerabilidad: lo que la protege se ve
		var gone:Float = shieldOut < 0 ? 0 : shieldOut / 0.6;
		var size:Float = SHIELD_R * 2 * (FlxEase.backOut(Math.min(1, shieldTime / 0.35)) + 0.04 * Math.sin(shieldTime * 5)) * (1 + gone * 0.9);
		for (s in [shield, shieldRing])
		{
			var k:Float = s == shield ? 1 : 1.4 - 0.4 * FlxEase.quadOut(Math.min(1, shieldTime % 1.6));
			s.setGraphicSize(Std.int(Math.max(2, size * k)));
			s.updateHitbox();
			s.setPosition(player.x - s.width / 2, player.y - s.height / 2);
			s.alpha = (1 - gone) * (s == shield ? 0.85 : 0.6 * (1 - Math.min(1, shieldTime % 1.6)));
		}
		shield.angle += 40 * dt;
		if (shieldOut >= 0) return;
		var sparks:Int = 0;
		for (b in bullets.members)
		{
			if (b == null || !b.exists) continue;
			var reach:Float = SHIELD_R + b.radius;
			if (dist2(b.cx, b.cy, player.x, player.y) > reach * reach) continue;
			if (sparks++ < 6) spark(b.cx, b.cy, 0xFFFFE070);
			b.kill();
		}
		if (sparks > 0 && (shieldSound -= dt) <= 0)
		{
			shieldSound = 0.07;
			sfx.play('graze', player.x);
		}
	}

	var shieldSound:Float = 0;

	/** Se acabo la carta imposible: vuelven la musica y el disparo. */
	function rearm()
	{
		unarmed = false;
		doomEngines = null;
		if (shieldTime >= 0) shieldOut = 0;
		notice(DanmakuData.str(data, 'rearmed', ''), 0xFFFFE070);
		storyArmed = true;
		sfx.play('power');
		startBossMusic();
	}

	static var wallPattern:DmPattern = null;

	/** Un corro cerrado alrededor de la jugable que se le viene encima. */
	function wall()
	{
		if (wallPattern == null) wallPattern = new DmPattern({type: 'aimed', bullet: 'ball', color: 'red', skin: 'raymond_orbe_rojo', noBoundsTime: 2.0});
		var radius:Float = 150;
		var count:Int = 112; // 8 px entre centros: no cabe el punto de impacto
		wallTurn += 0.37;
		sfx.play('bullet_ring', player.x);
		for (i in 0...count)
		{
			var a:Float = wallTurn + i / count * Math.PI * 2;
			spawnBullet(wallPattern, player.x + Math.cos(a) * radius, player.y + Math.sin(a) * radius, a + Math.PI, 70);
		}
	}

	/** Aguantada (o vencida): ella dice lo suyo y se acaba. Desde el 30/12/2026, tambien las jefas de los castillos, como en Touhou (`win` de su JSON). */
	function startWinTalk()
	{
		if (winTalk || leaving) return;
		winTalk = true;
		dying = 0; // un golpe en el ultimo instante ya no cuenta
		clearBullets(true);
		for (l in lasers.members) if (l != null) l.kill();
		hideSpellHud();
		if (noticeText != null) noticeTime = noticeText.alpha = 0;
		invuln = 999;
		talkLines = [for (l in DanmakuData.list(Reflect.field(data, 'win'), who)) dialogueLine(l)];
		talkIndex = -1;
		if (talkLines.length == 0)
		{
			afterWinTalk();
			return;
		}
		// sin dialogo antes (reintento) no hay nadie cargado, y si ya se fueron del todo se solto el grupo
		if (talkPlayer == null)
		{
			if (talkers == null)
			{
				talkers = new FlxTypedGroup<DmTalker>();
				talkers.cameras = [camTalk];
				talkers.active = false;
				add(talkers);
			}
			loadTalkers();
		}
		else talkPlayer.leaving = talkBoss.leaving = false;
		labelSeen = true; // su rotulo ya se vio
		startTalk();
	}

	/** Caida en la imposible: sin menu, a negro de golpe y con su voz. */
	function startDoomEnd()
	{
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		showEnd(false);
		FlxG.sound.play(Paths.sound('raymond/laugh_long'), 1);
	}

	/** El final: todo a negro (con un fundido si se ha ganado) y, si no, sus frases encima. */
	function showEnd(won:Bool)
	{
		endWon = won;
		endTime = 0;
		closeMenuNow();
		hideHelp();
		endCam = new FlxCamera();
		endCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(endCam, false);
		endBlack = new FlxSprite().makeGraphic(1280, 720, FlxColor.BLACK);
		endBlack.alpha = won ? 0 : 1;
		endBlack.cameras = [endCam];
		add(endBlack);
		endLines = won ? [] : DanmakuData.list(data, 'doomLines');
		endIndex = -1;
		endWait = won ? 1.3 : 1.6;
		if (won) return;
		endVoice = new RaymondDialogue(140, 260, 1000, 200, false);
		endVoice.cameras = [endCam];
		for (part in endVoice.members) part.cameras = [endCam];
		endVoice.visible = false;
		add(endVoice);
	}

	function updateEnd(elapsed:Float)
	{
		if (leaving) return;
		endTime += elapsed;
		if (endWon) endBlack.alpha = Math.min(1, endTime);
		// sus textos no avanzan solos: ENTER completa la frase y, entera, pasa a la siguiente
		if (endVoice != null && endIndex >= 0)
		{
			if (!controls.ACCEPT) return;
			if (!endVoice.finished)
			{
				endVoice.finish();
				return;
			}
		}
		else if ((endWait -= elapsed) > 0) return;
		endIndex++;
		if (endIndex >= endLines.length)
		{
			storyFinish(endWon);
			return;
		}
		var line:Array<String> = endLines[endIndex];
		endVoice.say(Raymond.fill(line[1]), line.length > 2 ? line[2] : '');
	}

	/** Se acabo: la batalla llama a quien la abrio, que decide a donde se va. */
	function storyFinish(won:Bool)
	{
		leaving = true;
		FlxTimer.globalManager.active = true;
		FlxTween.globalManager.active = true;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		if (won && !noSave) DanmakuData.markCleared(levelId); // y ya sale en el menu DANMAKUS
		var call:Bool->Void = storyEnd;
		storyEnd = null;
		storyDoomed = storyRetry = storyArmed = false;
		if (call != null) call(won);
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
			if (phase == 'clear' || phase == 'dying') dying = 0; // el jefe ha caido mientras tanto: se salva
			else if ((controls.justPressed('dm_bomb') #if debug && !bot || bot #end) && bombs > 0 && !tricks.lastSpell)
			{
				dying = 0;
				if (border) bombs -= BORDER_BOMBS - 1;
				useBomb();
			}
			else if (dying <= 0) die();
			player.place(dt);
			return;
		}
		if (reborn >= 0)
		{
			comeBack(dt);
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
			if (backend.BetaTester.distracted(dt)) dx = dy = 0;
		}
		#end

		var bombing:Bool = bombTime >= 0;
		if (unarmed || phase == 'clear' || phase == 'dying') shooting = false;
		var sparking:Bool = bombing && who == 'marisa' && !second;
		var speed:Float = player.speed() * (sparking ? SPARK_SLOW : 1) * (frozenTime > 0 ? FREEZE_SLOW : 1);
		if (dx != 0 && dy != 0) speed *= 0.7071;
		player.steer = dx;
		player.x = FlxMath.bound(player.x + (dx * speed + tricks.pullOf(0)) * dt, EDGE_X, FIELD_W - EDGE_X);
		player.y = FlxMath.bound(player.y + (dy * speed + tricks.pullOf(1)) * dt, EDGE_TOP, FIELD_H - EDGE_BOTTOM);

		if (invuln > 0) invuln -= dt;
		if (player.focused) usedFocus = true;
		if (controls.justPressed('dm_bomb') #if debug && !bot #end && bombs > 0 && !tricks.lastSpell && !bombing && phase != 'clear' && phase != 'dying') useBomb();

		// intocable, uno de cada tres fotogramas en azul y siempre al mismo ritmo, como en Touhou 11; no durante la bomba
		player.visible = true;
		safeTint(!bombing);
		player.place(dt);
		// mientras dura el Master Spark no dispara
		player.step(dt, shooting && !sparking, targets(), hitTarget);
	}

	var tintTime:Float = 0;

	function safeTint(on:Bool)
	{
		tintTime = (tintTime + FlxG.elapsed) % 0.05;
		if (on && invuln > 0 && tintTime < 1 / 60) player.body.color = 0xFF4848FF;
	}

	static inline final CIRCLE_SPIN:Float = 40; // grados por segundo

	/** Medio lado de la caja de disparos: las jefas, 19; las pequenas y las piezas, 15 (lo que median sus dibujos de antes). */
	static function halfOf(who:String):Float
		return ['rumia', 'rumiadark', 'rumialantern', 'daiyousei', 'mystia', 'alicedoll'].contains(who) ? 15 : 19;

	var targetList:Array<DmTarget> = [];

	/** Todo lo que se puede disparar ahora: enemigos, el jefe y las burbujas. */
	function targets():Array<DmTarget>
	{
		targetList.resize(0);
		for (e in enemies.members) if (e != null && e.exists && e.open) targetList.push(e);
		boss.half = halfOf(DanmakuData.str(data, 'boss', ''));
		if (boss.open) targetList.push(boss);
		for (pt in partners) if (pt.sprite.open && boss.open) targetList.push(pt.sprite);
		if (bubbleCount > 0)
			for (b in bullets.members) if (b != null && b.exists && b.bubble > 0) targetList.push(b);
		return targetList;
	}

	function hitTarget(t:DmTarget, amount:Float)
	{
		if (perk == 'power') amount *= DanmakuData.PERK_POWER;
		if (Std.isOfType(t, DmBullet))
		{
			hitBubble(cast t, amount);
			return;
		}
		score += 10;
		if (tricks.hurt(t, amount)) hitSound('damage', t.cx);
		else if (t == boss || partnerSprites.contains(t))
		{
			damageBoss(amount);
			hitSound(boss.hp < boss.maxHp * 0.2 ? 'boss_hit_low' : 'damage', boss.cx);
		}
		else damageEnemy(cast t, amount);
	}

	function hitSound(name:String, x:Float)
	{
		if (damageSoundTimer > 0) return;
		damageSoundTimer = 0.07;
		sfx.play(name, x);
	}

	// ------------------------------------------------------------------------------------------- bombas
	function useBomb()
	{
		bombs--;
		bombsUsed++;
		#if debug DmTour.bomb(); #end
		bombTime = 0;
		captured = false;
		clearBullets(false);
		playerCut.play(who, outfit);
		bombNameTime = 0;
		camField.shake(0.006, SPARK_TIME); // tiembla mientras dura el rayo
		if (second)
		{
			invuln = Math.max(invuln, who == 'marisa' ? REVERIE_SAFE : CIRCLE_TIME + 0.8);
			sfx.play('bomb');
			circleX = player.x;
			circleY = player.y;
			starTimer = 0;
			starTurn = -Math.PI / 2;
			starWave = 0;
			return;
		}
		if (who == 'marisa')
		{
			invuln = Math.max(invuln, SPARK_TIME + 0.6);
			sfx.play('spark');
			sparkSound = sfx.get('spark');
			return;
		}
		invuln = Math.max(invuln, SEAL_ORBIT + SEALS * SEAL_EVERY + 1.2);
		sfx.play('bomb');
		for (i in 0...SEALS)
		{
			var s:DmSeal = seals.recycle(DmSeal, function() return new DmSeal(atlas));
			s.frameTo('reimu_orbe_0');
			s.blend = ADD;
			s.color = SEAL_COLORS[i % SEAL_COLORS.length];
			s.age = -i * SEAL_BORN;
			s.speed = 0;
			s.turn = i / SEALS * Math.PI * 2 - Math.PI / 2;
			s.launchAt = SEAL_ORBIT + i * SEAL_EVERY;
			s.flying = false;
		}
	}

	function updateBomb(dt:Float)
	{
		if (bombTime < 0) return;
		bombTime += dt;
		if (second && who == 'marisa') updateReverie(dt);
		else if (second) updateCircle(dt);
		else if (who == 'marisa') updateSpark(dt);
		else updateSeals(dt);
	}

	/** Evil-Sealing Circle: los muros (izquierda, derecha, arriba y abajo) y, donde se uso, el sello girando. */
	function updateCircle(dt:Float)
	{
		if (bombTime >= CIRCLE_TIME || phase == 'clear' || phase == 'over')
		{
			stopBomb();
			return;
		}
		var reach:Float = CIRCLE_REACH * Math.min(1, bombTime / CIRCLE_CROSS);
		for (wall in walls) wall.visible = false;
		for (wave in 0...CIRCLE_WAVES)
		{
			var age:Float = bombTime - wave * CIRCLE_EVERY;
			if (age < 0 || age >= CIRCLE_CROSS) continue;
			if (age < dt) sfx.play('seal_go', circleX);
			var far:Float = CIRCLE_REACH * age / CIRCLE_CROSS;
			for (i in 0...4)
			{
				var wall:FlxSprite = walls[(wave % 2) * 4 + i];
				var dirX:Int = i == 0 ? -1 : i == 1 ? 1 : 0;
				var dirY:Int = i == 2 ? -1 : i == 3 ? 1 : 0;
				// el canto que brilla va delante y la estela, detras: nace pegado a ella y se estira
				var long:Float = Math.max(4, Math.min(far, 90));
				wall.visible = true;
				wall.angle = i == 0 ? 0 : i == 1 ? 180 : i == 2 ? 90 : -90;
				wall.scale.set(long / wall.frameWidth, 0.5);
				wall.alpha = 0.85 * Math.min(1, (CIRCLE_CROSS - age) / 0.35);
				var midX:Float = dirX == 0 ? FIELD_W / 2 : circleX + dirX * (far - long / 2);
				var midY:Float = dirY == 0 ? FIELD_H / 2 : circleY + dirY * (far - long / 2);
				wall.setPosition(midX - wall.frameWidth / 2, midY - wall.frameHeight / 2);
			}
		}
		var shown:Float = Math.min(1, (CIRCLE_TIME - bombTime) / 0.4);
		for (i => c in circles)
		{
			var half:Float = Math.min(reach, i == 0 ? 92 : 56);
			c.visible = true;
			c.cx = circleX;
			c.cy = circleY;
			c.size(Math.max(0.02, half / CIRCLE_HALF));
			c.angle = i == 1 ? -bombTime * 95 : bombTime * 60;
			c.alpha = shown * (i == 0 ? 0.3 : 0.6);
			c.place();
		}
		// lo que ya han barrido los muros: una cruz que acaba siendo el campo entero
		for (t in targets().copy())
			if (t.exists && t.open && (Math.abs(t.cx - circleX) < reach + t.half || Math.abs(t.cy - circleY) < reach + t.half)) hitTarget(t, CIRCLE_DPS * dt);
		for (b in bullets.members)
			if (b != null && b.exists && b.bubble == 0 && (Math.abs(b.cx - circleX) < reach || Math.abs(b.cy - circleY) < reach)) b.kill();
	}

	/** Stardust Reverie: rondas de estrellas que salen de Marisa y se abren girando, cada ronda al reves que la anterior. Se acaba cuando se va la ultima. */
	function updateReverie(dt:Float)
	{
		if (phase == 'clear' || phase == 'over')
		{
			stopBomb();
			return;
		}
		starTimer -= dt;
		while (starWave < REVERIE_WAVES && starTimer <= 0)
		{
			starTimer += REVERIE_EVERY;
			for (i in 0...REVERIE_STARS)
			{
				var s:DmSeal = stars.recycle(DmSeal, function() return new DmSeal(atlas));
				s.frameTo('marisa_gran_estrella_0');
				s.color = SEAL_COLORS[(i + starWave * 3) % SEAL_COLORS.length];
				s.turn = starTurn + (i + starWave * 0.5) / REVERIE_STARS * Math.PI * 2;
				s.spin = starWave % 2 == 0 ? 1 : -1;
				s.speed = 45;
				s.age = 0;
				s.cx = player.x;
				s.cy = player.y - 6;
				s.angle = i * 45;
				s.alpha = 0.62;
			}
			starWave++;
			sfx.play('seal_go', player.x);
		}
		var left:Int = 0;
		var list:Array<DmTarget> = targets().copy();
		for (s in stars.members)
		{
			if (s == null || !s.exists) continue;
			left++;
			s.age += dt;
			s.speed = Math.min(300, s.speed + 150 * dt);
			s.turn += 0.5 * s.spin * dt;
			s.cx += Math.cos(s.turn) * s.speed * dt;
			s.cy += Math.sin(s.turn) * s.speed * dt;
			s.angle += 170 * s.spin * dt;
			if (s.cx < -55 || s.cx > FIELD_W + 55 || s.cy < -55 || s.cy > FIELD_H + 55)
			{
				s.kill();
				continue;
			}
			s.size(0.15 + 0.85 * FlxEase.quadOut(Math.min(1, s.age / 0.6)));
			s.place();
			for (t in list)
				if (t.exists && t.open && Math.abs(t.cx - s.cx) < t.half + REVERIE_REACH && Math.abs(t.cy - s.cy) < t.half + REVERIE_REACH) hitTarget(t, REVERIE_DPS * dt);
			for (b in bullets.members)
				if (b != null && b.exists && b.bubble == 0 && dist2(b.cx, b.cy, s.cx, s.cy) < 46 * 46) b.kill();
		}
		if (left == 0 && starWave >= REVERIE_WAVES) stopBomb();
	}

	/** Master Spark: todo lo que tenga delante recibe dano y las balas que toca desaparecen. */
	function updateSpark(dt:Float)
	{
		if (bombTime >= SPARK_TIME || phase == 'clear' || phase == 'over')
		{
			stopBomb();
			return;
		}
		// como en Touhou 6: se abre desde un hilo, tres rayos en abanico que se mecen, ondas que suben de ella y la pantalla temblando
		var open:Float = FlxMath.bound(Math.min(bombTime / 0.35, (SPARK_TIME - bombTime) / 0.4), 0, 1);
		var glow:Float = ClientPrefs.data.flashing ? 0.88 + 0.12 * Math.sin(bombTime * 30) : 0.92;
		var rays:Array<FlxSprite> = [beamSides[0], beamSides[1], beam];
		for (i in 0...rays.length)
		{
			var ray:FlxSprite = rays[i];
			ray.visible = true;
			ray.animation.frameIndex = (Std.int(bombTime / 0.05) + i) % 4;
			ray.angle = i == 2 ? 0 : (i == 0 ? -1 : 1) * (7 + 3 * Math.sin(bombTime * 7 + i * 2));
			ray.alpha = glow * open * (i == 2 ? 0.92 : 0.3);
			ray.scale.set(SPARK_SCALE * (i == 2 ? 1 : 0.7) * (0.15 + 0.85 * open), SPARK_SCALE);
			ray.setPosition(player.hitX - SPARK_W / 2, player.hitY - 2 - SPARK_H);
		}
		beamPulse -= dt;
		if (beamPulse <= 0 && open >= 1)
		{
			beamPulse = 0.14;
			ring(player.hitX, player.hitY - 14, 20, 120, 0.4, 0xFFFFF0C0, 0.35, 0, -260);
		}
		for (t in targets().copy())
			if (t.exists && t.open && Math.abs(t.cx - player.x) < SPARK_HALF && t.cy < player.y) hitTarget(t, SPARK_DPS * dt);
		for (b in bullets.members)
			if (b != null && b.exists && Math.abs(b.cx - player.x) < SPARK_HALF + b.radius && b.cy < player.y + 20) b.kill();
	}

	/** Fantasy Seal: los orbes salen de ella en espiral, barren las balas que tocan y, de uno en uno, buscan un blanco cada vez mas deprisa y estallan. */
	function updateSeals(dt:Float)
	{
		var left:Int = 0;
		for (s in seals.members)
		{
			if (s == null || !s.exists) continue;
			left++;
			s.age += dt;
			var grown:Float = FlxMath.bound(s.age / 0.4, 0.02, 1);
			s.visible = s.age > 0;
			s.alpha = 0.9 * grown;
			s.size(grown * (1 + 0.06 * Math.sin(bombTime * 22 + s.launchAt * 9)));
			if (bombTime < s.launchAt)
			{
				var out:Float = SEAL_RADIUS * FlxEase.sineOut(FlxMath.bound(s.age / SEAL_ORBIT, 0, 1));
				s.turn += (5.4 - 2.2 * grown) * dt;
				s.cx = player.x + Math.cos(s.turn) * out;
				s.cy = player.y + Math.sin(s.turn) * out;
			}
			else
			{
				if (!s.flying)
				{
					s.flying = true;
					s.speed = 170;
					s.turn += Math.PI / 2; // sigue por donde iba girando
					s.age = 1;
					sfx.play('seal_go', s.cx);
				}
				var t:DmTarget = DmPlayer.nearest(targets(), s.cx, s.cy);
				var dx:Float = t != null ? t.cx - s.cx : 0;
				var dy:Float = t != null ? t.cy - s.cy : -100;
				var d:Float = Math.sqrt(dx * dx + dy * dy) + 0.01;
				if (t != null && d < 20)
				{
					s.kill();
					burstSeal(s);
					score += 20000;
					hitTarget(t, SEAL_DAMAGE);
					continue;
				}
				// gira hacia el, cada vez mas cerrado, y acelera
				var diff:Float = Math.atan2(dy, dx) - s.turn;
				while (diff > Math.PI) diff -= Math.PI * 2;
				while (diff < -Math.PI) diff += Math.PI * 2;
				var turn:Float = (7 + (s.age - 1) * 26) * dt;
				s.turn += FlxMath.bound(diff, -turn, turn);
				s.speed = Math.min(SEAL_SPEED, s.speed + 950 * dt);
				var step:Float = t != null ? Math.min(d, s.speed * dt) : s.speed * dt;
				s.cx += Math.cos(s.turn) * step;
				s.cy += Math.sin(s.turn) * step;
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

	/** Un orbe de Fantasy Seal al llegar: destello y aro de su color, y se lleva las balas de alrededor. */
	function burstSeal(s:DmSeal)
	{
		boom(s.cx, s.cy);
		ring(s.cx, s.cy, 20, SEAL_BLAST * 2, 0.4, s.color, 0.8);
		ring(s.cx, s.cy, 8, SEAL_BLAST * 1.3, 0.3, 0xFFFFFFFF, 0.5);
		for (b in bullets.members)
			if (b != null && b.exists && b.bubble == 0 && dist2(b.cx, b.cy, s.cx, s.cy) < SEAL_BLAST * SEAL_BLAST) b.kill();
	}

	function stopBomb()
	{
		bombTime = -1;
		beam.visible = false;
		for (ray in beamSides) ray.visible = false;
		invuln = Math.max(invuln, 0.5);
		if (sparkSound != null && sparkSound.playing) sparkSound.fadeOut(0.3, 0);
		sparkSound = null;
		for (s in seals.members) if (s != null && s.exists) s.kill();
		for (s in stars.members) if (s != null && s.exists) s.kill();
		for (c in circles) c.visible = false;
		for (wall in walls) wall.visible = false;
	}

	/** Golpe: suena ya (como en el genero) y empieza el margen del deathbomb; si no bombardea, die(). 06/12/2026. */
	/** El golpe que acaba un Last Spell. */
	var lastHit:Bool = false;

	function hitPlayer()
	{
		if (!story && !hintShown && dying <= 0 && phase != 'over') showHitHint();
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
		#if debug
		if (DmTour.pure && !tricks.lastSpell) // -dm-pure: se cuenta el golpe y sigue, sin bombas ni muertes
		{
			DmTour.hit();
			captured = false;
			invuln = 1;
			return;
		}
		#end
		// en un Last Spell no se pierde vida: un golpe la acaba
		if (tricks.lastSpell && phase == 'attack')
		{
			captured = false;
			invuln = 2;
			#if debug DmTour.hit(); #end
			sfx.play('death', player.x);
			burst(player.x, player.y, player.style.color, 14);
			camField.shake(0.01, 0.3);
			lastHit = true;
			endAttack(false);
			lastHit = false;
			return;
		}
		border = perk == 'border' && bombs >= BORDER_BOMBS && !tricks.lastSpell;
		dying = border ? BORDER_TIME : DEATHBOMB_TIME;
		if (border) // un aro que se cierra: el tiempo que queda
		{
			ring(player.hitX, player.hitY, 190, 12, BORDER_TIME, FlxColor.WHITE, 0.9);
			ring(player.hitX, player.hitY, 260, 12, BORDER_TIME, 0xFFFF6A7A, 0.8);
		}
		#if debug DmTour.hit(); #end
		sfx.play('death', player.x);
		burst(player.x, player.y, player.style.color, 32);
	}

	function die()
	{
		#if debug
		if (bot) trace('bot: muerte, vidas $lives');
		DmTour.death(lives <= 0);
		if (DmTour.on && lives <= 0) // el recorrido mide el nivel entero: otras tres y sigue
		{
			lives = START_LIVES + 1;
			bombs = START_BOMBS;
		}
		#end
		deaths++;
		captured = false;
		ring(player.x, player.y, 10, 150, 0.5, FlxColor.WHITE, 0.9);
		ring(player.x, player.y, 6, 230, 0.6, player.style.color, 0.7);
		// las vidas son las que quedan de reserva: con 0 se sigue jugando y el siguiente golpe es el game over
		if (lives <= 0)
		{
			player.visible = false;
			phase = 'over';
			if (doomed) startDoomEnd();
			else new FlxTimer().start(GONE_TIME, function(_) openMenu('over'));
			return;
		}
		lives--;
		if (!survival) bombs = Std.int(Math.max(bombs, START_BOMBS));
		// lo perdido sale en siete objetos que se recogen al volver, en abanico hacia arriba y hacia el centro; con la ultima vida, uno de ellos da todo el poder
		var lost:Float = Math.max(0, Math.min(DEATH_POWER, player.power - 1));
		player.power -= lost;
		var bigs:Int = 0;
		while (bigs * POWER_BIG + (DEATH_ITEMS - bigs) * POWER_SMALL < lost) bigs++;
		if (lives <= 0) bigs = 1;
		var to:Float = Math.atan2(-FIELD_H * 0.6, FIELD_W / 2 - player.x);
		for (i in 0...DEATH_ITEMS)
		{
			// el grande, en medio
			var slot:Int = Std.int((i + 1) / 2) * (i % 2 == 0 ? 1 : -1);
			var a:Float = to + slot * 0.113;
			var it:DmItem = spawnItem(player.x, player.y, i < bigs ? ITEM_BIG_POWER : ITEM_POWER, Math.sin(a) * 230, Math.cos(a) * 230);
			if (it != null && lives <= 0 && i == 0) it.full = true;
		}
		deathX = player.x;
		deathY = player.y;
		struck.resize(0);
		reborn = 0;
		invuln = REBORN_SAFE;
		player.x = FIELD_W / 2;
		player.y = RISE_FROM;
		player.steer = 0;
		player.focused = false;
	}

	/** Morir y volver a salir: medio segundo sin ella, con las balas en marcha, y despues sube desde debajo del campo sin que se la pueda llevar. */
	function comeBack(dt:Float)
	{
		reborn += dt;
		if (reborn < GONE_TIME) // la onda de la muerte, contra los enemigos
		{
			var reach:Float = 27 + reborn * DEATH_WAVE;
			for (t in targets().copy())
			{
				if (!t.exists || struck.contains(t) || dist2(t.cx, t.cy, deathX, deathY) > reach * reach) continue;
				struck.push(t);
				hitTarget(t, DEATH_DAMAGE);
			}
		}
		else if (reborn - dt < GONE_TIME) sweep = 0;
		var k:Float = FlxMath.bound((reborn - GONE_TIME) / RISE_TIME, 0, 1);
		player.x = FIELD_W / 2;
		player.y = FlxMath.lerp(RISE_FROM, RISE_TO, k);
		player.visible = k > 0;
		invuln = Math.max(invuln, REBORN_SAFE);
		safeTint(true);
		player.place(dt);
		player.step(dt, false, targets(), hitTarget);
		if (k >= 1) reborn = -1;
	}

	/** Al volver, las balas y los laseres se borran: primero en un circulo que crece desde donde murio y despues todos, hasta un poco despues de poder llevarla. */
	function sweepBullets(dt:Float)
	{
		sweep += dt;
		if (sweep >= SWEEP_GROW) clearBullets(false);
		else
		{
			var reach:Float = FlxMath.lerp(53, 467, sweep / SWEEP_GROW);
			for (b in bullets.members)
			{
				if (b == null || !b.exists || dist2(b.cx, b.cy, deathX, deathY) > reach * reach) continue;
				if (bits.countLiving() < 260) bit('puff', b.cx, b.cy).launch(b.cx, b.cy, 0, 0, 0.3, 0.15, 0.55, 0.75);
				b.kill();
			}
			for (l in lasers.members) if (l != null && l.exists && dist2(l.ox, l.oy, deathX, deathY) < reach * reach) l.kill();
		}
		if (sweep >= SWEEP_TIME) sweep = -1;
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
					cost += Math.abs(x - target) * (who == 'reimu' && !second ? 0.035 : 0.05) + Math.abs(y - 296) * 0.05;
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
		if (story && (phase == 'attack' || phase == 'break')) updateStory(dt, steps);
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
				if (stageTime >= bossAt && (enemiesLeft() == 0 || stageTime >= bossAt + 8)) bossEnter();

			case 'enter':
				moveBoss(dt);
				phaseTimer -= dt;
				if (phaseTimer <= 0)
				{
					if (talkLines.length > 0) startTalk();
					else startFight();
				}

			case 'talk':
				updateTalk(dt);

			case 'attack' if (declaring > 0): // la carta recien declarada: el ataque, el reloj y el dano esperan a que pase su retrato
				declaring -= dt;
				moveBoss(dt);

			case 'attack':
				attackTime += dt;
				moveBoss(dt);
				moveInAttack(dt);
				updateCycle(dt);
				for (i in 0...steps) runEngines(engines, boss.cx, boss.cy, patternClock + (steps - 1 - i) * DmEngine.STEP);
				for (pt in partners)
					if (!tricks.resting(pt)) for (i in 0...steps) runEngines(pt.engines, pt.sprite.cx, pt.sprite.cy, patternClock + (steps - 1 - i) * DmEngine.STEP);
				if (isSpell)
				{
					var left:Float = Math.max(0, 1 - attackTime / attackLimit);
					spellBonus = Math.floor(baseBonus() * (0.3 + 0.7 * left) / 10) * 10;
				}
				var remain:Int = Math.ceil(attackLimit - attackTime);
				if (remain <= 10 && remain != lastTick && remain > 0)
				{
					lastTick = remain;
					sfx.play(remain <= 3 ? 'timeout2' : 'timeout');
				}
				// aguantar la carta imposible de Raymond es ganarla, y la ultima de Yuyuko
				if (attackTime >= attackLimit) endAttack(unarmed || tricks.surviving);

			case 'break':
				moveBoss(dt);
				phaseTimer -= dt;
				if (guestNext()) boss.alpha = FlxMath.bound(phaseTimer / GUEST_TIME, 0, 1); // la que acaba se va, y la siguiente entra con el destello
				if (phaseTimer <= 0) startAttack(attackIndex + 1);

			case 'dying':
				// Touhou 11: a la deriva, soltando hojas y aros; luego el estallido, con su sonido, el fogonazo y la pantalla temblando
				moveBoss(dt);
				phaseTimer -= dt;
				dyingFx -= dt;
				leaves(boss.cx, boss.cy, FlxG.random.bool(40) ? 1 : 0, 60, 150, 0.7);
				if (dyingFx <= 0)
				{
					dyingFx = 0.32;
					ring(boss.cx, boss.cy, 8, 120, 0.4, bossColor(), 0.75);
					sfx.play('kill', boss.cx);
				}
				if (phaseTimer <= 0)
				{
					boss.visible = false;
					sfx.play('boss_die', boss.cx);
					if (ClientPrefs.data.flashing) camField.flash(0xB0FFFFFF, 0.45);
					camField.shake(0.022, 0.6);
					ring(boss.cx, boss.cy, 20, 620, 0.8, FlxColor.WHITE, 0.85);
					ring(boss.cx, boss.cy, 20, 440, 0.8, bossColor(), 0.9, 0.12);
					ring(boss.cx, boss.cy, 20, 300, 0.7, FlxColor.WHITE, 0.7, 0.26);
					leaves(boss.cx, boss.cy, 56, 60, 300, 1.4);
					boom(boss.cx, boss.cy);
					phase = 'clear';
					new FlxTimer().start(1.6, function(_) if (story && replay #if debug || DmTour.on #end) win() else startWinTalk());
				}
		}

		for (fx in [chargeFx, hurtFx])
			if (fx.visible) fx.setPosition(boss.cx - fx.width / 2, boss.cy - fx.height / 2);
		boss.blink(dt);
		if (guestTime > 0)
		{
			guestTime = Math.max(guestTime - dt, 0);
			boss.alpha = 1 - guestTime / GUEST_TIME;
		}
		// la misma pose de ToD al moverse, mirando hacia donde va
		// tambien las que se mueven sin `moveBossTo` (embestida, elipse): por lo que han andado de lado
		var step:Float = dt > 0 ? boss.cx - bossLastX : 0;
		bossLastX = boss.cx;
		var swayed:Bool = bossMoveLength <= 0 && Math.abs(step) > 0.4 * dt * 60;
		var moving:Bool = swayed || (bossMoveLength > 0 && Math.abs(bossToX - bossFromX) > 4);
		var anim:String = moving ? 'move' : 'idle';
		if (bossLook != '') anim = (moving ? 'move_' : 'idle_') + bossLook;
		if (boss.animation.curAnim.name != anim) boss.animation.play(anim);
		boss.flipX = moving && (swayed ? step < 0 : bossToX < bossFromX);
		boss.place();
		circle.visible = boss.visible && (phase == 'attack' || phase == 'break');
		circle.cx = boss.cx;
		circle.cy = boss.cy;
		circle.alpha = 0.5;
		circle.angle = (circle.angle + CIRCLE_SPIN * dt) % 360;
		var ringOn:Bool = circle.visible && spellTime >= 0 && spellOut < 0;
		if (ringOn)
		{
			var beat:Float = spellTime < 1 ? spellTime * 2 : 1.8 + 0.2 * Math.cos((spellTime - 1) * Math.PI * 2);
			circle.setGraphicSize(Std.int(Math.max(2, CIRCLE_SIZE * beat)));
			circle.alpha = 0.5 * Math.min(1, spellTime * 2);
			var size:Float = RING_SIZE * FlxEase.quadOut(Math.min(1, spellTime)) - Math.min(60, Math.max(0, spellTime - 1) * 8);
			runeRing.setGraphicSize(Std.int(Math.max(2, size)));
			runeRing.updateHitbox();
			runeRing.setPosition(boss.cx - runeRing.width / 2, boss.cy - runeRing.height / 2);
			runeRing.angle -= CIRCLE_SPIN * 0.4 * dt;
			runeRing.alpha = 0.55 * Math.min(1, spellTime * 2);
		}
		else circle.size(1);
		runeRing.visible = ringOn;
		circle.place();
		updatePartners(dt);

		#if debug
		if (killAt >= 0 && stageTime >= killAt && phase == 'attack' && declaring <= 0)
		{
			killAt = -1;
			endAttack(true);
		}
		#end

		for (w in warnings.members)
		{
			if (w == null || !w.exists) continue;
			w.health -= dt; // lo que le queda
			w.visible = Std.int(w.health / 0.15) % 2 == 0;
			if (w.health <= 0) w.kill();
		}
	}

	/** Aviso al pie del campo: por ahi va a subir un enemigo. Es la marca «Enemy» de Touhou, la que senala a la jefa (27/12/2026). */
	function warn(s:DmSpawn)
	{
		var w:FlxSprite = warnings.recycle(FlxSprite, function()
		{
			var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/hud/enemy'));
			spr.antialiasing = true;
			spr.scale.set(DmSprite.UNIT, DmSprite.UNIT);
			spr.updateHitbox();
			return spr;
		});
		w.setPosition(Math.round(FlxMath.bound(s.x * K - w.width / 2, 0, FIELD_W - w.width)), FIELD_H - w.height - 2);
		w.health = s.at - stageTime;
	}

	function enemiesLeft():Int
	{
		var n:Int = 0;
		for (e in enemies.members) if (e != null && e.exists) n++;
		return n;
	}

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
					// `keep`: se mueve en el descanso de sus rafagas (`every`, lo que dura la vuelta; `moveAt`, cuando la primera) sin empezarlas otra vez
					if (cycleSets.length == 0 && Reflect.field(attack, 'keep') != true) for (e in engines) e.reset();
				}
			case 'warp': // los saltos de Daiyousei: desaparece y sale en otro sitio
				bossMoveTimer += dt;
				if (bossMoveTimer >= every)
				{
					bossMoveTimer = 0;
					var x:Float = FlxG.random.float(FIELD_W * 0.18, FIELD_W * 0.82);
					if (Math.abs(x - boss.cx) < 60) x = x > FIELD_W / 2 ? x - 90 : x + 90;
					burst(boss.cx, boss.cy, bossColor(), 14);
					ring(boss.cx, boss.cy, 70, 6, 0.3, FlxColor.WHITE, 0.7);
					boss.cx = bossLastX = bossToX = x;
					boss.cy = FlxG.random.float(BOSS_Y * 0.7, BOSS_Y * 1.35);
					ring(boss.cx, boss.cy, 6, 90, 0.35, bossColor(), 0.8);
					sfx.play('sprout', boss.cx);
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
			spr.half = Reflect.hasField(p, 'frames') ? 15 : halfOf(look);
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
			tricks.enlist(partners[partners.length - 1], p);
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

	function bossEnter()
	{
		phase = 'enter';
		#if debug DmTour.close(''); #end
		bossPower = player.power;
		if (stage3 != null) stage3.bossTime();
		for (e in enemies.members) if (e != null && e.exists) killEnemy(e, false);
		clearBullets(true);
		for (it in items.members) if (it != null && it.exists) it.attract = true;
		boss.visible = true;
		boss.cx = FIELD_W / 2;
		boss.cy = -40;
		moveBossTo(FIELD_W / 2, BOSS_Y, 1.4);
		phaseTimer = 1.8;
	}

	/**
	 * El tema de la jefa: el del nivel baja en 1 s mientras el suyo sube. Entra a mitad de la charla, con su segunda frase (el usuario,
	 * 27/12/2026), con su rotulo, como en la fase 4 de Touhou 11. Sin charla, o si se salta, al empezar el combate.
	 */
	function startBossMusic()
	{
		if (bossMusicOn || unarmed) return;
		bossMusicOn = true;
		var key:String = DanmakuData.str(data, 'musicBoss', '');
		if (key == '') return;
		if (key == DanmakuData.str(data, 'music', ''))
		{
			showMusic('bossTitle'); // la misma desde el principio: no se corta
			return;
		}
		swapMusic(key);
		showMusic('bossTitle');
	}

	/** La que se esta yendo (`swapMusic`): si se pausa o se sale antes de que acabe, se corta, que si no se quedaba sonando debajo. */
	var oldMusic:FlxSound = null;

	function dropOldMusic()
	{
		if (oldMusic != null) oldMusic.stop();
		oldMusic = null;
	}

	/** Una musica sustituye a otra: la que suena baja en 1 s mientras la nueva sube. */
	function swapMusic(key:String)
	{
		dropOldMusic();
		var old:FlxSound = FlxG.sound.music;
		if (old != null)
		{
			FlxG.sound.music = null;
			oldMusic = old;
			old.fadeOut(1, 0, function(_) old.stop());
		}
		FlxG.sound.playMusic(Paths.music(key), 0);
		FlxG.sound.music.fadeIn(1, 0, 1);
	}

	function startFight()
	{
		startBossMusic();
		startAttack(#if debug startAttackIndex > -1 ? Std.int(Math.min(startAttackIndex, attacks.length - 1)) : #end (survival && !unarmed ? 1 : 0));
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

	/** El desfile de W14: el siguiente ataque es de otra. */
	function guestNext():Bool
		return attackIndex + 1 < attacks.length && DanmakuData.str(attacks[attackIndex + 1], 'boss', '') != bossLook;

	/** Cambia la rival (el usuario, 30/12/2026: que no aparezca de la nada encima de la otra): fogonazo, dos aros, hojas, y ella sale de dentro. */
	function guestEnters()
	{
		guestTime = GUEST_TIME;
		boss.alpha = 0;
		camField.flash(ClientPrefs.data.flashing ? 0xD0FFFFFF : 0xA0000000, 0.5); // sin «Flashing Lights», un parpadeo a oscuras
		ring(boss.cx, boss.cy, 20, 520, 0.7, FlxColor.WHITE, 0.85);
		ring(boss.cx, boss.cy, 20, 340, 0.65, bossColor(), 0.9, 0.1);
		leaves(boss.cx, boss.cy, 26, 70, 240, 1);
	}

	function startAttack(index:Int)
	{
		if (stage3 != null && index > 0 && barOf(index) != barOf(index - 1)) stage3.act(barOf(index));
		attackIndex = index;
		attack = attacks[index];
		#if debug
		if (bot) trace('bot: ataque $index, poder ${Math.round(player.power * 100) / 100}, segundo ${Math.round(stageTime)}, golpes $botHits, canales de sonido ${@:privateAccess openfl.media.SoundMixer.__soundChannels.length}, vidas $lives, bombas $bombs');
		#end
		phase = 'attack';
		#if debug DmTour.open(DanmakuData.str(attack, 'name', 'normal $index')); #end
		attackTime = 0;
		declaring = 0;
		if (unarmed && index == 0 && storyClock == 0) notice(DanmakuData.str(data, 'notice', ''), FlxColor.WHITE);
		boss.hp = boss.maxHp = DanmakuData.num(attack, 'hp', 600);
		tricks.start(attack);
		boss.open = !unarmed && !tricks.surviving; // mientras no se dispara, o si solo queda aguantar, a ella no se le puede hacer dano
		attackLimit = DanmakuData.num(attack, 'time', 30);
		bossMoveTimer = Reflect.hasField(attack, 'moveAt') ? DanmakuData.num(attack, 'every', 8) - DanmakuData.num(attack, 'moveAt', 0) : 0;
		lastTick = -1;
		engines = enginesFor(tricks.patternsOf(attack));
		cycleSets = DanmakuData.list(attack, 'cycle');
		cycleIndex = 0;
		cycleTimer = 0;
		if (cycleSets.length > 0) engines = enginesFor(cycleSets[0]);
		// el desfile: otro jefe y otro nombre en esta fase
		var look:String = DanmakuData.str(attack, 'boss', '');
		if (look != bossLook)
		{
			burst(boss.cx, boss.cy, FlxColor.WHITE, 16);
			bossLook = look;
			if (index > 0) guestEnters();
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
		// la carta con su propia musica (`music` y `musicTitle`): la ultima de Kaguya, con Voyage 1970, como en su juego (el usuario, 29/12/2026)
		if (DanmakuData.str(attack, 'music', '') != '')
		{
			swapMusic(DanmakuData.str(attack, 'music', ''));
			showMusic('musicTitle', attack);
		}
		var name:String = DanmakuData.str(attack, 'name', '');
		isSpell = name.length > 0;
		barFlashTime = -1;
		barFlash.visible = false;
		// el paso de un ataque normal a su carta (misma barra): un destello de su tramo (22/12/2026, ux-12)
		if (isSpell && index > 0 && DanmakuData.str(attacks[index - 1], 'name', '') == '' && barOf(index - 1) == barOf(index))
			barFlashTime = 0;
		// como en ToD: el jefe se carga al empezar y al declarar cada carta
		playFx(chargeFx);
		sfx.play('charge');
		captured = bombTime < 0;
		showBossBar(true);
		updateBossBar(index, 1);
		if (isSpell)
		{
			sfx.play('spell');
			declareSpell(name);
			declaring = ATTACK_TIME;
			bossCut.play(bossLook != '' ? bossLook : DanmakuData.str(data, 'boss', levelId));
			spellBonus = baseBonus();
			if (!story || replay) DanmakuData.recordCardTry(levelId, name);
			var history:Array<Int> = DanmakuData.cardHistory(levelId, name);
			historyText.text = story && !replay ? '-/-' : history[0] + '/' + history[1];
		}
	}

	function endAttack(killed:Bool)
	{
		#if debug DmTour.close(killed ? 'golpes' : 'tiempo'); #end
		boss.open = false;
		tricks.end();
		veil = null;
		var last:Bool = attackIndex >= attacks.length - 1;
		var next:Dynamic = last ? null : attacks[attackIndex + 1];
		if (last || DanmakuData.list(next, 'partners').length == 0) hidePartners();
		clearBullets(true);
		playFx(hurtFx);
		if (killed) sfx.play('break', boss.cx);
		// el ataque se rompe como en Touhou 11: un aro que se abre y un punado de hojas
		ring(boss.cx, boss.cy, 16, 330, 0.5, FlxColor.WHITE, killed ? 0.7 : 0.4);
		ring(boss.cx, boss.cy, 10, 200, 0.45, bossColor(), 0.8, 0.06);
		leaves(boss.cx, boss.cy, killed ? 18 : 8, 70, 190, 0.8);
		if (killed) camField.shake(0.006, 0.25);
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
				if (!story || replay) DanmakuData.recordCardCapture(levelId, DanmakuData.str(attack, 'name', ''));
				checkSpells();
				sfx.play('capture');
				showMessage('get_bonus', formatScore(spellBonus), backend.GameLines.at('danmaku_play', 6, ['TIME' => seconds(attackTime)]), true);
			}
			else
				showMessage('bonus_failed', '', backend.GameLines.at('danmaku_play', killed ? 7 : lastHit ? 8 : 9, ['TIME' => seconds(attackTime)]));
		}
		for (it in items.members) if (it != null && it.exists) it.attract = true;
		if (isSpell)
		{
			spellOut = 0;
			spellBgFade = -1;
		}
		engines = [];

		// sin campo de fuerza la imposible no se acaba: vuelve a empezar
		if (doomed && unarmed)
		{
			attackIndex--;
			phase = 'break';
			phaseTimer = 0.4;
			return;
		}
		if (unarmed) rearm();
		if (story && survival && !killed && attackIndex >= attacks.length - 1)
		{
			showBossBar(false);
			startWinTalk();
			return;
		}
		if (attackIndex >= attacks.length - 1)
		{
			phase = 'dying';
			phaseTimer = 1.6;
			dyingFx = 0;
			showBossBar(false);
			camField.shake(0.005, 1.6);
			// herida, se va un poco a la deriva antes de estallar
			moveBossTo(FlxMath.bound(boss.cx + FlxG.random.sign() * FlxG.random.float(20, 45), 40, FIELD_W - 40), Math.max(40, boss.cy + FlxG.random.float(10, 35)), 1.6);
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
		if (declaring > 0 || (!isSpell && attackTime < 1)) return;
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
				sfx.play('sprout', e.cx);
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
			hitSound('damage', e.cx);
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
		sfx.play('kill', e.cx);
		var names:Array<String> = DmEnemy.DROPS.get(e.kind);
		if (names != null) for (name in names) dropItem(e.cx, e.cy, ITEM_NAMES.indexOf(name), 10);
		// `gift`: el primero de su oleada que cae suelta ademas eso (la unica bomba del camino)
		var gift:Int = ITEM_NAMES.indexOf(DanmakuData.str(e.wave, 'gift', ''));
		if (gift < 0 || gifts.contains(e.wave)) return;
		gifts.push(e.wave);
		dropItem(e.cx, e.cy, gift, 10);
	}

	var gifts:Array<Dynamic> = []; // las oleadas que ya han dado lo suyo

	// ------------------------------------------------------------------------------------------- balas
	/** Un paso de 1/60 de los patrones de (x, y). `late`: lo que hace que toco ese paso, para que las balas salgan ya en su sitio. */
	function runEngines(list:Array<DmEngine>, x:Float, y:Float, late:Float)
	{
		var fired:Bool = false;
		var count:Int = 0;
		var spawn = function(p:DmPattern, bx:Float, by:Float, angle:Float, speed:Float):DmBullet
		{
			count++;
			return spawnBullet(p, bx, by, angle, speed, late);
		};
		for (e in list)
			if (e.step(x, y, player.x, player.y, spawn)) fired = true;
		if (!fired || bulletSoundTimer > 0) return;
		bulletSoundTimer = 0.09;
		// los tres sonidos de bala de Touhou: el fuerte, para la jefa; los corros y las hadas, mas flojos
		sfx.play(count >= BULLET_RING ? 'bullet_ring' : list == engines ? 'bullet' : 'bullet_small', x);
	}

	function spawnBullet(p:DmPattern, x:Float, y:Float, angle:Float, speed:Float, late:Float = 0):DmBullet
	{
		// los laseres no son balas: la velocidad del circulo de laseres es su retraso
		if (p.type == 'laser-circle' || p.type == 'lullaby-laser' || p.bullet == 'laser')
		{
			var l:DmLaser = lasers.recycle(DmLaser, function() return new DmLaser());
			if (p.type == 'laser-circle') l.startCircle(p, x, y, angle, speed, FIELD_W, FIELD_H);
			else if (p.bullet == 'laser') l.startCircle(p, x, y, angle, 0, FIELD_W, FIELD_H);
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
			var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(DanmakuData.art('effects/cannonfire')), true, 160, 160);
			spr.animation.add('play', [for (i in 0...8) i], 20, false);
			spr.animation.finishCallback = function(_) spr.kill();
			spr.antialiasing = true;
			spr.scale.set(DmSprite.UNIT, DmSprite.UNIT);
			spr.updateHitbox();
			return spr;
		});
		fx.animation.play('play', true);
		fx.setPosition(Math.round(b.cx - 40), Math.round(b.cy - 40));
		sfx.play('cannon_shot', b.cx);
		b.kill();
	}

	/** Distancia al cuadrado de (x, y) al segmento de media longitud `half` centrado en la bala (los laseres ovalados). */
	static function capsule2(b:DmBullet, x:Float, y:Float):Float
	{
		var a:Float = b.across ? b.dir + Math.PI / 2 : b.dir;
		var dx:Float = Math.cos(a);
		var dy:Float = Math.sin(a);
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
				sfx.play(l.lullaby ? 'beam_sweep' : 'beam', l.ox);
			if (!l.exists) continue;
			if (l.feathers > 0)
			{
				var p:DmPattern = l.pattern;
				for (k in 0...l.feathers)
					spawnBullet(DmPattern.make(FEATHER), l.ox, l.oy, l.dir + (FlxG.random.float() - 0.5) * p.n('featherSpread', 0.35), p.n('featherSpeed', 130));
			}
			if (l.harmful && vulnerable() && l.distanceTo(player.hitX, player.hitY) <= player.style.hit + 1.5) hitPlayer();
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
		lights.push(DanmakuData.num(veil, 'light', PLAYER_LIGHT) * K); // con la ceguera de Mystia se ve algo mas alrededor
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
	var releasing:Array<DmBullet> = [];

	function updateBullets(dt:Float)
	{
		bulletCount = bubbleCount = 0;
		DmBullet.targetX = player.x;
		DmBullet.targetY = player.y;
		releasing.resize(0);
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
				if (b.release != null || b.ending) releasing.push(b);
				var n:Int = b.morphStep(dt);
				if (n > 0 && turnSound <= 0)
				{
					turnSound = 0.12;
					sfx.play('turn', b.cx);
				}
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
				if (b.harmless || b.appearing > 0) continue; // apareciendo aun no hace dano
				var d2:Float = b.capsule > 0 ? capsule2(b, player.hitX, player.hitY) : dist2(b.cx, b.cy, player.hitX, player.hitY);
				if (b.freeze > 0 && d2 <= b.freeze * b.freeze * K * K) frozenTime = FREEZE_TIME;

				if (!vulnerable()) continue;
				// como en ToD: el punto de impacto (radio 1) contra el circulo de choque de la bala
				var hitR:Float = player.style.hit + b.radius;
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
						sfx.play('graze', player.x);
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
		// lo que sueltan a mitad de camino las de `shot` (DmMove.emit): sale con el rumbo y la mano de la bala
		for (b in releasing)
		{
			if (!b.exists) continue;
			if (b.release != null && b.release.shotData != null)
			{
				DmEngine.shotFrom(b.release, b.cx, b.cy, player.x, player.y, 0, b.hand, b.dir, spawn);
				if (turnSound <= 0)
				{
					turnSound = 0.12;
					sfx.play('turn', b.cx);
				}
			}
			b.release = null;
			if (b.ending) b.kill();
		}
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
			if (vulnerable() && d + player.style.hit >= radius - 6 && d - player.style.hit <= radius) hitPlayer();
		}
	}

	/** Borra las balas (con una chispita); `toItems` las convierte en puntos que van solos hacia ella. */
	function clearBullets(toItems:Bool)
	{
		var n:Int = 0;
		for (b in bullets.members)
		{
			if (b == null || !b.exists) continue;
			// cada bala se deshace en un humo y, una de cada cuatro (como antes), en una estrella que va hacia ella
			if (toItems && n++ % 4 == 0)
			{
				var it:DmItem = spawnItem(b.cx, b.cy, ITEM_POINT, 0);
				if (it != null)
				{
					it.frameTo('item_cancel');
					it.attract = true;
				}
			}
			if (bits.countLiving() < 260) bit('puff', b.cx, b.cy).launch(b.cx, b.cy, 0, 0, 0.3, 0.15, 0.55, 0.75);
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
		it.full = false;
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
				showMessage('extend');
				sfx.play('life');
			case ITEM_BOMB:
				bombs = Std.int(Math.min(MAX_LIVES, bombs + 1));
				sfx.play('bomb_item');
			case ITEM_POWER, ITEM_BIG_POWER:
				var big:Bool = it.kind == ITEM_BIG_POWER;
				var before:Int = Std.int(player.power);
				var full:Bool = player.power >= MAX_POWER;
				if (it.full) player.power = MAX_POWER;
				score += player.power < MAX_POWER ? (big ? 1000 : 100) : (big ? 5000 : 1000);
				// en centesimas: sumando 0,05 se quedaria en 3,9999
				player.power = Math.min(MAX_POWER, Math.round((player.power + (big ? POWER_BIG : POWER_SMALL)) * 100) / 100);
				if (!full && player.power >= MAX_POWER) showMessage('full_power');
				if (Std.int(player.power) > before) sfx.play('power');
				else sfx.play('item', player.x);
			default:
				points++;
				var value:Float = it.attract || player.y < COLLECT_LINE ? 10000 : Math.round(3000 + 7000 * (1 - player.y / FIELD_H));
				score += Std.int(value * (it.kind == ITEM_BIG_POINT ? 5 : 1));
				sfx.play('item', player.x);
		}
	}

	// ------------------------------------------------------------------------------------------- efectos
	/** La explosion de ToD (80x80), en enemigos, sellos y el jefe. */
	function boom(x:Float, y:Float)
	{
		var fx:FlxSprite = booms.recycle(FlxSprite, function()
		{
			var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(DanmakuData.art('effects/destruction')), true, 160, 160);
			spr.animation.add('play', [for (i in 0...8) i], 20, false);
			spr.animation.finishCallback = function(_) spr.kill();
			spr.antialiasing = true;
			spr.scale.set(DmSprite.UNIT, DmSprite.UNIT);
			spr.updateHitbox();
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
			sp.antialiasing = true;
			return sp;
		});
		s.animation.frameName = 'spark';
		s.scale.set(DmSprite.UNIT, DmSprite.UNIT);
		s.updateHitbox();
		s.setPosition(x - s.width / 2, y - s.height / 2);
		s.color = color;
		s.alpha = 1;
		s.velocity.set(0, 0);
		FlxTween.cancelTweensOf(s);
		FlxTween.tween(s, {alpha: 0}, 0.35, {onComplete: function(_) s.kill()});
		return s;
	}

	/** Un dibujo de la hoja (`puff`, `leaf_0`...) listo para lanzar. */
	function bit(frame:String, x:Float, y:Float):DmFx
	{
		var f:DmFx = bits.recycle(DmFx, function()
		{
			var spr:DmFx = new DmFx();
			spr.frames = atlas;
			return spr;
		});
		f.animation.frameName = frame;
		return f;
	}

	/** Hojas de arce que salen de (x, y) en todas direcciones y se van frenando. */
	function leaves(x:Float, y:Float, count:Int, minSpeed:Float, maxSpeed:Float, life:Float)
	{
		for (i in 0...count)
		{
			var a:Float = FlxG.random.float(0, Math.PI * 2);
			var sp:Float = FlxG.random.float(minSpeed, maxSpeed);
			var size:Float = FlxG.random.float(0.5, 1) * DmSprite.UNIT * 1.3;
			bit('leaf_' + FlxG.random.int(0, 1), x, y).launch(x, y, Math.cos(a) * sp, Math.sin(a) * sp, life * FlxG.random.float(0.7, 1), size, size * 0.6, 1,
				FlxG.random.float(-400, 400), 1.6);
		}
	}

	/** Un aro que se abre de `from` a `to` pixeles del campo de diametro. */
	function ring(x:Float, y:Float, from:Float, to:Float, life:Float, color:FlxColor, alpha:Float, wait:Float = 0, vy:Float = 0)
	{
		var f:DmFx = waves.recycle(DmFx, function()
		{
			var spr:DmFx = new DmFx();
			spr.loadGraphic(Paths.image(DanmakuData.art('effects/ring')));
			spr.blend = ADD;
			return spr;
		});
		f.color = color;
		f.launch(x, y, 0, vy, life, from / f.frameWidth, to / f.frameWidth, alpha, 0, 0, wait);
	}

	function burst(x:Float, y:Float, color:FlxColor, count:Int)
	{
		for (i in 0...count)
		{
			var s:FlxSprite = spark(x, y, color);
			var a:Float = FlxG.random.float(0, Math.PI * 2);
			var sp:Float = FlxG.random.float(40, 140);
			s.velocity.set(Math.cos(a) * sp, Math.sin(a) * sp);
			s.scale.set(1.5 * DmSprite.UNIT, 1.5 * DmSprite.UNIT);
		}
	}

	/**
	 * El rotulo de entrada de Touhou 11 (23/12/2026, maqueta 04 elegida por el usuario): el lema del castillo en grande, una raya, el castillo y su sitio debajo a la
	 * derecha y, al pie del campo, la musica que suena y su juego. En `camTalk`, que recorta al campo: las medidas son desde su esquina.
	 */
	function buildTitle()
	{
		function part(spr:FlxSprite, alpha:Float = 1)
		{
			spr.cameras = [camTalk];
			spr.alpha = 0;
			add(spr);
			titleParts.push(spr);
			titleAlphas.push(alpha);
		}
		part(DmMenu.image('shade_title', -66, 162, 2));
		var motto:FlxText = DmMenu.text(320, 280, DanmakuData.str(data, 'subtitle', DanmakuData.str(data, 'place', '')), 58);
		while (motto.textField.textWidth > 600 && motto.size > 24) motto.size -= 2;
		DmMenu.put(motto, 320, 280, CENTER);
		part(motto);
		part(new FlxSprite(40, 298).makeGraphic(560, 2, FlxColor.WHITE), 0.75);
		var place:FlxText = DmMenu.text(584, 326, DanmakuData.str(data, 'place', ''), 28, FlxColor.WHITE, RIGHT);
		part(place);
		part(DmMenu.text(584 - place.textField.textWidth - 26, 326, DanmakuData.str(data, 'castle', ''), 28, FlxColor.interpolate(bossColor(), FlxColor.WHITE, 0.35), RIGHT));
		var music:Array<String> = DanmakuData.str(data, 'musicTitle', '').split(' (');
		if (music[0] != '') part(DmMenu.text(612, music.length > 1 ? 668 : 692, 'BGM. ' + music[0], 25, FlxColor.WHITE, RIGHT));
		if (music.length > 1) part(DmMenu.text(612, 692, music[1].split(')')[0], 19, DmMenu.LABEL, RIGHT));
	}

	/** Entra desde la derecha mientras aparece, se queda tres segundos y se va; la musica, un poco despues. */
	function showTitle()
	{
		for (i in 0...titleParts.length)
		{
			var o:FlxSprite = titleParts[i];
			var late:Float = i > 4 ? 0.5 : (i > 2 ? 0.2 : 0);
			FlxTween.tween(o, {alpha: titleAlphas[i]}, 0.4, {startDelay: late});
			if (i > 0) FlxTween.tween(o, {x: o.x}, 0.5, {startDelay: late, ease: FlxEase.quadOut});
			if (i > 0) o.x += 40;
			FlxTween.tween(o, {alpha: 0}, 0.6, {startDelay: 3.2 + late * 2});
		}
	}

	/** Declarar una carta como en Touhou 11: su nombre (`updateSpellHud`), el retrato de la jefa (`bossCut`), las franjas y el fondo, que tarda un segundo. */
	function declareSpell(name:String)
	{
		for (o in titleParts)
		{
			FlxTween.cancelTweensOf(o);
			o.alpha = 0;
		}
		spellText.text = name;
		spellTime = 0;
		spellOut = -1;
		spellLit = 1;
		spellBgFade = 1;
		if (stage3 != null && spellBgAlpha <= 0) stage3.openSpell();
	}

	function updateSpellBg(dt:Float)
	{
		// las franjas van con sus letras: hacia abajo a la izquierda las de la jefa (unos 135 px de pantalla por segundo) y al reves las de la bomba
		var bossOn:Bool = spellTime >= 0 && spellTime < ATTACK_TIME && spellOut < 0;
		var bombOn:Bool = bombNameTime >= 0 && bombNameTime < ATTACK_TIME;
		spellAttack.visible = bossOn || bombOn;
		if (bombOn && (!bossOn || bombNameTime < spellTime))
		{
			spellAttack.alpha = 0.55 * fadeIn(bombNameTime, 0.3, ATTACK_TIME, 0.35);
			spellAttack.setPosition(bombNameTime * 56, -bombNameTime * 30);
		}
		else if (bossOn)
		{
			spellAttack.alpha = 0.62 * fadeIn(spellTime, 0.3, ATTACK_TIME, 0.35);
			spellAttack.setPosition(-spellTime * 56, spellTime * 30);
		}
		if (spellBgFade != 0)
		{
			spellBgAlpha = FlxMath.bound(spellBgAlpha + (spellBgFade > 0 ? SPELL_FADE_IN : -SPELL_FADE_OUT) * dt, 0, 1);
			if (spellBgAlpha <= 0 || spellBgAlpha >= 1) spellBgFade = 0;
		}
		var on:Bool = spellBgAlpha > 0;
		spellVignette.visible = on;
		if (stage3 != null)
		{
			stage3.spell = spellBgAlpha;
			spellVignette.alpha = spellBgAlpha * 0.6;
			return;
		}
		spellBg1.visible = spellBg2.visible = on;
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
		powerText.text = Std.string(Std.int(cents / 100));
		powerCents.text = '.' + StringTools.lpad(Std.string(cents % 100), '0', 2);
		grazeText.text = formatScore(graze);
		pointText.text = formatScore(points);
		for (i in 0...MAX_LIVES)
		{
			lifeStars[i].visible = i < lives;
			bombStars[i].visible = i < bombs;
		}
		if (!hiShown && hiScore > 0 && score > hiScore)
		{
			hiShown = true;
			showMessage('hiscore');
		}
		enemyMark.visible = barBack.visible && boss.visible;
		if (enemyMark.visible) enemyMark.x = (FIELD_X + FlxMath.bound(boss.cx, 20, FIELD_W - 20)) * 2 - enemyMark.width / 2;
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
			if (isSpell) bonusText.text = formatScore(spellBonus);
		}
	}

	// ------------------------------------------------------------------------------------------- ayudas y avisos (bloque 2 de la auditoria de UX, 22/12/2026)
	static inline final TAG_FLASH:Float = 0.35; // el destello de la barra, solo con «Flashing Lights»
	static inline final HELP_TIME:Float = 3.5; // la linea de ayuda de la tarjeta de entrada
	static inline final HINT_TIME:Float = 4;

	/** Entra en `inT`, se queda y sale en los ultimos `outT` segundos de `total`: 0 a 1. */
	static function fadeIn(t:Float, inT:Float, total:Float, outT:Float):Float
		return FlxMath.bound(Math.min(t / inT, (total - t) / outT), 0, 1);

	/** Lo que se anima solo con el nivel en marcha (los menus y la cuenta atras lo paran porque `update` ni llega aqui): la carta, los mensajes, LAST LIFE, aro y ayudas. */
	function updateExtras(dt:Float)
	{
		updateSpellHud(dt);
		updateBombHud(dt);
		updateShield(dt);
		for (m in messages) updateMessage(m, dt);

		// con Flashing Lights, un destello del tramo de la carta al llegar a ella
		if (barFlashTime >= 0)
		{
			barFlashTime += dt;
			barFlash.visible = ClientPrefs.data.flashing && barFlashTime < TAG_FLASH && bossName.visible;
			if (barFlash.visible)
			{
				barFlash.setGraphicSize(Std.int(Math.max(1, barEdgeX - BAR_X)), BAR_H + 4);
				barFlash.updateHitbox();
				barFlash.setPosition(BAR_X, BAR_Y - 2);
				barFlash.alpha = 0.8 * (1 - barFlashTime / TAG_FLASH);
			}
			else barFlashTime = -1;
		}

		// LAST LIFE: sin vidas de reserva, el rotulo en el panel y un marco rojo suave; fijo, sin parpadeo (se quita si se recupera una vida)
		var lastLife:Bool = lives <= 0 && phase != 'over' && phase != 'clear' && phase != 'dying' && outroTime < 0;
		lastLifeText.visible = lastLife;
		for (b in lastLifeFrame) b.visible = lastLife;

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

	/** La linea de ayuda de la tarjeta de entrada (la primera vez que se juega cualquier danmaku), justo debajo de la tarjeta, con las teclas que tiene puestas. */
	function showEntryHelp()
	{
		var fx:Float = FIELD_X * 2;
		var y:Float = FIELD_Y * 2 + 368; // bajo el rotulo de entrada
		helpParts[0].setGraphicSize(FIELD_W * 2, 80);
		helpParts[0].updateHitbox();
		helpParts[0].setPosition(fx, y);
		helpParts[1].setPosition(fx, y);
		helpLine1.text = backend.GameLines.at('danmaku_help', 0, ['KEY' => DanmakuKeys.one('dm_focus')]);
		// con el nombre de una tecla larga no cabria en el campo
		helpLine1.size = 30;
		if (helpLine1.textField.textWidth > FIELD_W * 2 - 40) helpLine1.size = 22;
		helpLine2.text = backend.GameLines.at('danmaku_help', 1, ['KEY' => DanmakuKeys.one('dm_bomb')]);
		helpLine1.y = y + 8;
		helpLine2.y = y + 44;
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
		hintLine1.text = backend.GameLines.at('danmaku_help', 2);
		hintLine2.text = backend.GameLines.at('danmaku_help', usedFocus ? 3 : 4, ['KEY' => DanmakuKeys.one('dm_focus')]);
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
		hintLine2.y = y + 44;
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
		hideHelp(); // las ayudas no compiten con el menu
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
		dropOldMusic();
		pauseTweens(true);
		switch (mode)
		{
			case 'pause':
				// la fila de cambiar de heroina tambien aqui (22/12/2026), como la del game over
				menuOptions = ['RESUME', 'RESTART', 'CHANGE CHARACTER', backLabel()];
				menuEnabled = [true, true, true, true];
				if (FlxG.sound.music != null) FlxG.sound.music.pause();
				FlxG.sound.play(Paths.sound('touhou/pause'), 0.9);
				buildPause();
			case 'over':
				// perdido otra vez desde el mapa: a la quinta, Raymond ofrece saltarselo por 800 EXP (el usuario, 29/12/2026), y desde entonces la oferta
				// se queda en el hueco de SAVE REPLAY
				if (skippable())
				{
					DanmakuData.setLosses(levelId, DanmakuData.losses(levelId) + 1);
					if (DanmakuData.losses(levelId) == DanmakuData.SKIP_AFTER) offerIn = OFFER_WAIT;
				}
				// las cinco de Touhou 11 y en su orden, las que no existen apagadas (CONTINUE: perder repite el nivel, salvo con el Spell Bookmark, que vuelve a la jefa si se habia llegado; SAVE REPLAY: no hay
				// repeticiones); CHANGE CHARACTER es nuestra. Empieza elegida «Redo from the Beginning» (RESTART)
				menuOptions = ['CONTINUE', backLabel(), offered() ? 'PAY TO SKIP' : 'SAVE REPLAY', 'RESTART', 'CHANGE CHARACTER'];
				menuEnabled = story ? [false, true, false, true, true] : [canRechallenge(), true, offered(), true, true];
				menuSel = menuEnabled[0] ? 0 : 3;
				// la musica del game over (la de Touhou 11) sustituye a la del nivel
				FlxG.sound.playMusic(Paths.music('danmaku/game_over'), 1);
				showBossBar(false); // la barra y el reloj de la jefa no compiten con el resumen
				lastLifeText.visible = false; // ni el aviso de ultima vida
				for (b in lastLifeFrame) b.visible = false;
				hideSpellHud(); // ni la carta, su bono y su History: taparian la tabla
				for (m in messages) hideMessage(m);
				buildGameOver();
		}
		buildLockBar();
		refreshMenu();
		animateMenu(0);
	}

	// ---- pagar por saltarselo (el usuario, 29/12/2026; substates/DanmakuOffer)
	/** Lo que tarda en meterse Raymond una vez abierto el game over. */
	static inline final OFFER_WAIT:Float = 1;
	var offerIn:Float = -1;

	/** Solo el de un castillo del mapa que aun lo pide: ni EXTRAS, ni el de Raymond, ni uno ya ganado o pagado. */
	inline function skippable():Bool
		return fromMap && !story && !DanmakuData.isDone(levelId) && !DanmakuData.isPaid(levelId);

	/** Ya lo ha ofrecido. */
	inline function offered():Bool
		return skippable() && DanmakuData.losses(levelId) >= DanmakuData.SKIP_AFTER;

	/** `first`: sale sola, con el discurso entero. Al pagar, a la cancion del castillo; si no, el game over sigue donde estaba. */
	function openOffer(first:Bool)
	{
		openedOffer = true; // salga sola o desde el menu
		// el game over para los temporizadores y las animaciones, y ella los usa
		FlxTimer.globalManager.active = FlxTween.globalManager.active = true;
		var cam:FlxCamera = new FlxCamera();
		cam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(cam, false);
		openSubState(new substates.DanmakuOffer(DanmakuData.losses(levelId), first, cam, function(paid:Bool)
		{
			FlxG.cameras.remove(cam);
			if (!paid)
			{
				pauseTweens(true);
				openedOffer = false;
				return;
			}
			if (!noSave)
			{
				OverworldData.addXP(-DanmakuData.SKIP_PRICE);
				DanmakuData.markPaid(levelId);
			}
			leaving = true;
			if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.5, 0);
			goToSong();
		}));
	}

	/** Raymond, haciendo su oferta: mientras, el menu de debajo no hace caso. */
	var openedOffer:Bool = false;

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

	/** El game over deja volver a la jefa: con el Spell Bookmark y habiendo llegado a ella. */
	inline function canRechallenge():Bool
		return bossPower >= 0 && Items.hasKey(Items.BOOKMARK);

	inline function backLabel():String
		return fromMap ? 'BACK TO MAP' : 'BACK TO DANMAKUS';

	/** Un texto del menu; `spacing` = letter-spacing en px de la ventana. */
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
		t.antialiasing = true;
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
					sub = canRechallenge() ? 'go_boss_sub' : 'go_continue_sub';
				case 'SAVE REPLAY':
					line = 'go_replay';
					sub = 'go_replay_sub';
				case 'PAY TO SKIP':
					line = 'go_skip';
					sub = 'go_skip_sub';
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
		var ctx:FlxText = menuText(pauseContext(), 20, MENU_SUB, 1, 0, true);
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
		var time:String = DanmakuData.clockText(playTime);
		var name:String = bossName.text;
		var dot:String = ' \u00B7 ';
		return switch (phase)
		{
			case 'attack' | 'dying': name + dot + 'Attack ' + (attackIndex + 1) + ' of ' + attacks.length + dot + time;
			case 'talk': name + dot + 'Dialogue' + dot + time;
			case 'enter' | 'break': name + dot + time;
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
		for (r in statRows(score)) rows.push([menuText(r[0], 20, STAT_LABEL, 1, 0, true), menuText(r[1], 20, STAT_VALUE, 1, 0, true, FONT_VALUE)]);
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
			r[1].setPosition(rx + rw - r[1].width, ry);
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
			[backend.GameLines.at('danmaku_results', 0), formatScore(stageScore)],
			[backend.GameLines.at('danmaku_results', 1), runCaptured + ' / ' + cardTotal],
			[backend.GameLines.at('danmaku_results', 2), formatScore(graze)],
			[backend.GameLines.at('danmaku_results', 3), Std.string(deaths)],
			[backend.GameLines.at('danmaku_results', 4), Std.string(bombsUsed)],
			[backend.GameLines.at('danmaku_results', 5), DanmakuData.clockText(playTime)]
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
		(stage3 != null ? stage3 : fieldBg).active = !pause;
		for (c in [boss, player.body, chargeFx, hurtFx]) c.active = !pause;
		effects.active = booms.active = !pause;
		if (sparkSound != null) pause ? sparkSound.pause() : sparkSound.resume();
	}

	function updateMenu(elapsed:Float)
	{
		animateMenu(elapsed);
		if (leaving || menuMode == null || menuClosing >= 0 || openedOffer) return;
		if (offerIn > 0)
		{
			offerIn -= elapsed;
			if (offerIn <= 0) openOffer(true);
			return;
		}
		if (menuLock > 0)
		{
			// bloqueo de entrada: ni ACCEPT ni el cursor; solo se llena la barra fina (en la pausa, ESC si deja volver a jugar)
			menuLock -= elapsed;
			if (lockFill != null) lockFill.scale.x = menuLock <= 0 ? 1 : Math.max(0.0001, 1 - menuLock / menuLockTotal);
			if (menuLock <= 0) dropLockBar();
			if (menuMode == 'pause' && (controls.BACK || controls.justPressed('pause')) && !controls.ACCEPT)
			{
				FlxG.sound.play(Paths.sound(ExtrasState.SFX_BACK), 0.8);
				closeMenu(resume);
			}
			return;
		}
		if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			var dir:Int = controls.UI_UP_P ? -1 : 1;
			do menuSel = FlxMath.wrap(menuSel + dir, 0, menuOptions.length - 1) while (!menuEnabled[menuSel]);
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_MOVE), 0.8);
			refreshMenu();
		}
		if (menuMode == 'pause' && (controls.BACK || controls.justPressed('pause')) && !controls.ACCEPT)
		{
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_BACK), 0.8);
			closeMenu(resume);
			return;
		}
		if (!controls.ACCEPT) return;
		FlxG.sound.play(Paths.sound(ExtrasState.SFX_OK), 0.8);
		var choice:String = menuOptions[menuSel];
		if (choice == 'PAY TO SKIP') // el game over se queda debajo
		{
			openOffer(false);
			return;
		}
		closeMenu(function()
		{
			switch (choice)
			{
				case 'RESUME':
					resume();
				case 'CONTINUE':
					pauseTweens(false);
					leaving = true;
					MusicBeatState.switchState(new DanmakuState(levelId, fromMap, who, outfit, bossPower));
				case 'RESTART':
					pauseTweens(false);
					leaving = true;
					if (story) storyRetry = true;
					MusicBeatState.switchState(new DanmakuState(levelId, fromMap, who, outfit));
				case 'CHANGE CHARACTER':
					pauseTweens(false);
					leaving = true;
					if (FlxG.sound.music != null) FlxG.sound.music.stop();
					if (story) storyRetry = true;
					MusicBeatState.switchState(new DanmakuSelectState(levelId, fromMap, story ? '$who:$outfit' : null));
				default: // BACK TO MAP / BACK TO DANMAKUS
					pauseTweens(false);
					finish();
			}
		});
	}

	/** Al cambiar de ventana se pausa (no en las pruebas directas, que corren sin foco). */
	override function onFocusLost()
	{
		super.onFocusLost();
		if (!noSave && !backend.BetaTester.on && data != null && menuMode == null && !leaving && !winTalk && phase != 'clear' && phase != 'over') openMenu('pause');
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
		countNum = hudText(0, 0, 80, '2', 32, FlxColor.WHITE, CENTER, FONT_VALUE);
		countLabel = hudText(FIELD_X * 2, FIELD_Y * 2 + 300, FIELD_W * 2, backend.GameLines.at('danmaku_play', 1), 32, FlxColor.WHITE, CENTER);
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
		countdown = -1;
		if (countRing == null) return; // no por `countdown`: al acabar sola ya es negativa y el aro se quedaba en pantalla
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
		#if debug
		if (DmTour.on)
		{
			leaving = true;
			DmTour.finish(this, playTime, bombsUsed, player.power);
			return;
		}
		#end
		clearStageScore = score;
		clearBonus = clearBonusFor();
		score += clearBonus;
		var best:Bool = score > hiScore;
		clearBestTime = fromBoss < 0 && DanmakuData.recordTime(levelId, playTime); // desde la jefa el tiempo no cuenta; en las pruebas directas va a un objeto suelto, no a la partida
		#if debug
		if (bot) trace('bot: victoria con $who, golpes $botHits, muertes $deaths, bombas $bombsUsed, poder ${Math.round(player.power * 100) / 100}, segundo ${Math.round(stageTime)}');
		#end
		buildStageClear(best);
		outroTime = 0;
		invuln = dying = 0;
		reborn = sweep = -1;
		player.visible = true;
		player.body.color = FlxColor.WHITE;
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(CLEAR_SHOW + CLEAR_LEAVE + CLEAR_BLACKOUT, 0);
		if (noSave) return;
		#if ACHIEVEMENTS_ALLOWED
		// el danmaku del castillo de un mundo (castle<N>), sin que te den (20/12/2026), y entero: siguiendo desde la jefa no vale. El de sin bombas se
		// cambio el 30/12/2026 por el de capturar todas sus cartas (`checkSpells`)
		if (fromBoss < 0 && (!bot || backend.BetaTester.on) && !godMode && levelId.startsWith('castle'))
		{
			var world:String = 'world' + levelId.substr('castle'.length);
			if (deaths == 0 && Achievements.exists('${world}_nohit')) Achievements.unlock('${world}_nohit');

		}
		#end
		DanmakuData.markCleared(levelId);
		if (fromMap)
		{
			var wasPaid:Bool = DanmakuData.isPaid(levelId);
			DanmakuData.markDone(levelId);
			DanmakuData.forgetPaid(levelId);
			// «Beat the danmaku»: la estrella de star power del castillo, solo desde el mapa (22/12/2026); EXTRAS no la da
			var file:OverworldFile = OverworldData.loadCached(OverworldState.curWorld);
			var node:OverworldNodeFile = file == null ? null : OverworldData.findNode(file, OverworldState.curNodeId);
			if (node != null && node.danmaku == levelId) OverworldState.gateStar = OverworldData.takeDanmakuStar(OverworldState.curWorld, node);
			// se pago por saltarselo y el castillo ya esta superado: de vuelta al mapa con su estrella, sin repetir la cancion
			backToMap = wasPaid && node != null && OverworldData.isCompleted(OverworldState.curWorld, node.id);
			if (backToMap) OverworldState.gateStarHome(node.id);
		}
		DanmakuData.setHiScore(levelId, score);
	}

	/** Ganado despues de pagarlo y con el castillo ya superado: al mapa, no a la cancion. */
	var backToMap:Bool = false;

	/** El logro de capturar todas las cartas del castillo de un mundo: da igual cuando, aunque sea en partidas distintas o en EXTRAS (el usuario, 29/12/2026). */
	function checkSpells()
	{
		#if ACHIEVEMENTS_ALLOWED
		if (noSave || godMode || (bot && !backend.BetaTester.on) || !levelId.startsWith('castle')) return;
		var name:String = 'world' + levelId.substr('castle'.length) + '_spells';
		if (Achievements.exists(name) && !Achievements.isUnlocked(name) && DanmakuData.cardsCaptured(levelId) >= DanmakuData.cardNames(levelId).length)
			Achievements.unlock(name);
		#end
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
		t.antialiasing = true;
		t.cameras = [camHUD];
		add(t);
		menuParts.push(t);
		menuBase.push([x, y, 1, group]);
		return t;
	}

	/** Un rotulo dibujado del anuncio, centrado en `cx`. */
	function clearImage(name:String, cx:Float, y:Float, size:Float, group:Int):FlxSprite
	{
		var spr:FlxSprite = hudImage(name, 0, y, size);
		spr.x = cx - spr.width / 2;
		menuParts.push(spr);
		menuBase.push([spr.x, y, 1, group]);
		return spr;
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
		clearTitle = clearImage('stage_clear', fx + fw / 2, fy + 78, 1, 0);
		clearLine(fx + 60, fy + 160, fw - 120, 0xE6FFA078, 0);
		clearImage('clear_bonus', fx + fw / 2, fy + 174, 0.9, 0);
		clearText(fx, fy + 216, fw, formatScore(clearBonus), 32, FlxColor.WHITE, CENTER, FONT_VALUE, 0);

		var rows:Array<Array<String>> = statRows(clearStageScore);
		var y:Float = fy + 280;
		for (r in rows)
		{
			clearText(left, y - 2, 300, r[0], 24, STAT_LABEL);
			clearText(right - 300, y - 1, 300, r[1], 24, STAT_VALUE, RIGHT, FONT_VALUE);
			y += 32;
		}
		// los records del nivel (en la partida; en las pruebas directas, de esa prueba)
		var everCaptured:Int = DanmakuData.cardsCaptured(levelId);
		var record:String = 'RECORD   Captured ' + everCaptured + ' / ' + cardTotal + '   Tries ' + DanmakuData.tries(levelId) + '   Best '
			+ DanmakuData.clockText(DanmakuData.bestTime(levelId)) + (clearBestTime ? ' NEW' : '');
		clearText(fx, fy + 488, fw, record, 22, clearBestTime ? GOLD : PAL_SECOND, CENTER);

		clearLine(fx + 90, fy + 524, fw - 180, 0xE6C8A060, 1);
		clearText(left, fy + 536, 300, backend.GameLines.at('danmaku_results', 6), 32, FlxColor.WHITE);
		clearText(right - 300, fy + 538, 300, formatScore(score), 32, FlxColor.WHITE, RIGHT, FONT_VALUE);
		if (best) clearImage('msg_hiscore', right - 80, fy + 580, 0.9, 1);
		// «ENTER Continue» con la leyenda de la guia (tecla dorada y verbo blanco, la tecla real de `DanmakuKeys`) que parpadea; debajo, la barra de lo que queda para que se vaya sola
		var legendKey:FlxText = clearText(fx, fy + 646, 0, DanmakuKeys.accept(), 25, GOLD, LEFT, FONT_SMALL);
		var legendVerb:FlxText = clearText(fx, fy + 640, 0, 'Continue', 30, FlxColor.WHITE);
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
				if (fromMap && !backToMap) goToSong(true) else finish();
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
		if (story)
		{
			storyQuit = true; // salir es no haberla ganado, pero tampoco perderla: la batalla espera en su nodo
			storyFinish(false);
		}
		else if (fromMap) MusicBeatState.switchState(new OverworldState());
		else MusicBeatState.switchState(new ExtrasState(levelId));
	}

	override function destroy()
	{
		FlxTimer.globalManager.active = true;
		FlxTween.globalManager.active = true;
		dropOldMusic();
		Paths.freeOnNextMenu = true; // el mapa o los extras sueltan lo del danmaku (16/12/2026)
		if (Main.fpsVar != null) Main.fpsVar.visible = ClientPrefs.data.showFPS;
		if (tricks != null) tricks.destroy();
		super.destroy();
	}
}

// ----------------------------------------------------------------------------------------------- piezas
class DmItem extends DmSprite
{
	public var kind:Int = 0; // DanmakuState.ITEM_NAMES
	public var full:Bool = false; // el de la ultima vida: todo el poder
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
	public var speed:Float = 0;
	public var age:Float = 0;
	public var spin:Int = 1;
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
		loadGraphic(Paths.image(DanmakuData.art('wave')));
		antialiasing = true;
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
