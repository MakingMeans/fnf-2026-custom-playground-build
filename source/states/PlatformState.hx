package states;

import backend.Cards;
import backend.MenuSfx;
import backend.OverworldData;
import backend.OverworldMusic;
import backend.Raymond;
import backend.platform.PlatformCamera;
import objects.platform.PlatformSuit;
import backend.platform.PlatformLevels;
import backend.platform.PlatformWorld;
import flixel.FlxCamera;
import flixel.group.FlxGroup;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxRect;
import flixel.text.FlxText;
import objects.RaymondDialogue;
import objects.UndertaleUI;
import objects.platform.PlatformCoins;
import objects.platform.PlatformHud;
import objects.platform.PlatformDecor;
import objects.platform.PlatformDuel;
import objects.platform.PlatformFx;
import objects.platform.PlatformEvent;
import objects.platform.PlatformPrompts;
import objects.platform.PlatformLearn;
import objects.platform.PlatformRace;
import objects.platform.PlatformRim;
#if debug import objects.platform.PlatformRecorder; #end
import objects.platform.PlatformSounds;
import openfl.display.BitmapData;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import shaders.MosaicShader;

/**
 * Un nivel de plataformas (25/12/2026, peticion suya; docs/specs/platforming.md): lo que hay antes de cada interruptor y de los cuatro castillos de los key items.
 * Caerse, pincharse o acabar aplastado solo devuelve al ultimo punto de control, y se puede salir cuando se quiera. Los bloques «!» de los interruptores ya pulsados son de verdad.
 *  - Interruptor: al final esta el boton. Se pisa, los bloques de su color se llenan y sale su carta (lo que antes era una sala aparte).
 *  - Castillo: al final esta la puerta (se entra pulsando arriba), y no hay que volver a pasarlo.
 *  - Hakurei II acaba en un camino largo sin precipicios donde sale Raymond. Y detras, la carrera contra Marisa (objects/platform/PlatformRace).
 * Como se mueve todo: backend/platform/PlatformWorld; donde mira la camara, PlatformCamera. Aqui, lo que se ve y se oye. Un pixel de SMW son 3 de la pantalla (el,
 * 26/12/2026: BF, del tamano de Mario en SMW; antes, 4).
 */
class PlatformState extends MusicBeatState
{
	static inline final ZOOM:Int = PlatformCamera.ZOOM;
	static inline final BAR:Int = PlatformCamera.BAR;
	static inline final VIEW_W:Float = PlatformCamera.VIEW_W;
	static inline final VIEW_H:Float = PlatformCamera.VIEW_H;
	/** Las casillas que se pintan mas alla de cada borde, repitiendo la ultima: con BF en el centro, al empezar y al acabar se ven. */
	static inline final OUT_X:Int = 15;
	static inline final OUT_Y:Int = 12;
	static inline final STEP:Float = 1 / 60;
	static inline final TILE:Int = PlatformWorld.TILE;
	static inline final CARD_SCALE:Int = 5;
	static inline final CARD_Y:Float = 112;
	static inline final BOX_Y:Float = 534;
	/** Lo que tapa cada barra negra de la escena, en pixeles de la pantalla. */
	static inline final BARS:Int = 96;
	/** El azul del pelo de BF: el de las bolas de la muerte. */
	static inline final HAIR:FlxColor = 0xFF38C8F0;
	/** Volando con la pluma: el dorado de Celeste, y lo que mide la bola y cada circulo de su cola. */
	static inline final GOLD:FlxColor = 0xFFFFD65C;
	/** El pelo de Madeline volando, como lo encoge Celeste: siete circulos de 8 pixeles a (0,25 + 0,75 por lo que queda), y de uno a otro, tres pixeles como mucho. */
	static final LOCKS:Array<Int> = [8, 7, 6, 5, 5, 4, 3];
	static inline final LOCK_GAP:Float = 3;
	/** Pasos que tarda la llave en volar a la cerradura. Luego salta el candado y a los 11 cuadros la puerta revienta, que es cuando se puede pasar: el sonido va con eso. */
	public static inline final LOCK_KEY:Int = 12;
	/** Lo que tarda BF en hacerse bola, y lo que salta hacia atras al morir de un golpe, antes de las bolas. */
	static inline final RECOIL:Float = 0.24;

	/** El color del polvo de cada suelo. */
	static final DUSTS:Map<String, FlxColor> = ['grass' => 0xFFC0E8A0, 'wet' => 0xFFA8C890, 'dirt' => 0xFFD8B080, 'brick' => 0xFFC8C8D8, 'stone' => 0xFFE0E0F0,
		'molten' => 0xFFFFA868, 'moon' => 0xFFC8C8E8, 'wood' => 0xFFD8B890, 'walkway' => 0xFFC8A878, 'metal' => 0xFFB8C8D8, 'dream' => 0xFFB8A8FF,
		'soft' => 0xFFF8E8C8];

	final level:String;
	final mapWorld:String;
	final nodeId:String;
	final info:CardInfo;

	var world:PlatformWorld;
	var clock:Float = 0;
	var lastX:Float;
	var lastY:Float;
	/** Un salto (o un «arriba») pedido entre dos pasos no se pierde. */
	var tapped:Bool = false;
	var upTapped:Bool = false;
	/** El jugador no manda: se ha pulsado el boton, habla Raymond o se esta cayendo. */
	var locked:Bool = false;
	var leaving:Bool = false;
	/** Entre las bolas de la muerte y volver al principio: el mundo no sigue. */
	var falling:Bool = false;
	var falls:Int = 0;
	var time:Float = 0;

	var cam:FlxCamera;
	/** El marcador: las vidas y las monedas. */
	var score:PlatformHud;
	var hud:FlxCamera;
	var lens:PlatformCamera;
	var lastCamX:Float = 0;
	var lastCamY:Float = 0;
	/** Lo que mira la camara (el centro), si no es a BF. */
	var focus:Float = -1;
	/** Lo mismo de arriba abajo: el suelo que mira (-1, el de BF) y cuanto ha llegado (de 0 a 1). */
	var focusFeet:Float = -1;
	var focusMuch:Float = 0;
	var viewX:Float = 0;
	var quake:Float = 0;
	var quakeLeft:Float = 0;
	var viewY:Float = 0;
	/** Donde se ha dibujado BF este fotograma (la mitad y los pies), ya en pixeles de la pantalla, y los pies sin redondear: la vista va con ellos. */
	var drawX:Float = 0;
	var drawY:Float = 0;
	var feetNow:Float = 0;
	var backdrop:Array<FlxSprite> = [];
	var backBoth:Bool = false;

	/** La pieza que pisa BF va en pixeles enteros: esto es lo que le falta para ir suave. */
	var glideX:Float = 0;
	var glideY:Float = 0;
	var lastGlideX:Float = 0;
	var lastGlideY:Float = 0;
	var placed:Array<Array<Float>> = [];
	var placedBefore:Array<Array<Float>> = [];

	var bf:FlxSprite;
	/** El borde verde de cuando tiene un salto en el aire guardado. */
	var rim:PlatformRim;
	var facing:Bool = true;
	var pose:String = null;
	/** De que ha muerto (null, de caerse), y lo que le ha tirado el golpe. */
	var cause:String = null;
	var knockX:Float = 0;
	var knockY:Float = 0;
	/** La bola: lo que lleva siendolo, donde esta cada circulo, y sus dibujos (el borde, el color y el nucleo). */
	var sparkle:Float = 0;
	/** Lo que le queda de estela tras salir lanzado de un bloque en marcha. */
	var rush:Float = 0;
	var halo:FlxSprite;
	var tail:Array<Array<Float>> = [];
	/** De 0 a 1: lo recogida que va la cola, sin pulsar ninguna direccion. */
	var loose:Float = 0;
	var ballEdge:Array<FlxSprite> = [];
	var ballFill:Array<FlxSprite> = [];
	var ballCore:FlxSprite;
	/** Los pilares con puas, que van por detras del suelo: por su numero de pieza. */
	var behind:Map<Int, FlxSprite> = [];
	var blocks:Array<{spr:FlxSprite, color:String, x:Float, y:Float, bump:Float}> = [];
	var planks:Array<{spr:FlxSprite, x:Int, y:Int, wide:Int, sink:Float}> = [];
	var things:Array<FlxSprite> = [];
	var sinks:Array<Float> = [];
	var cogs:Array<FlxSprite> = [];
	var button:FlxSprite;
	var door:FlxSprite;
	var doorMark:FlxSprite;
	var prompts:PlatformPrompts;
	/** El cuadro de cada mecanica, la primera vez; y la lista de la pausa. */
	var learning:PlatformLearn;
	var sheet:FlxSpriteGroup;
	/** Las teclas que BF lleva pulsadas en este paso: se hunden en los avisos. */
	var pushed:Array<String> = [];
	var coins:PlatformCoins;
	var springs:Array<{spr:FlxSprite, x:Int, y:Int, time:Float}> = [];
	/** Bloques de casete: cada color en dos imagenes, lleno y hueco, que se turnan. */
	var cassettes:Array<{char:String, full:FlxSprite, hollow:FlxSprite}> = [];
	var beatSeen:Int = -1;
	/** Dibujos pegados a una pieza (iconos y tentaculos), por su numero. */
	var extras:Map<Int, Array<FlxSprite>> = [];
	var flags:Array<FlxSprite> = [];
	/** La llave que lleva, siguiendole. */
	var carried:FlxSprite;
	/** De donde sale la llave que esta volando a su cerradura. */
	var keyFrom:Array<Float> = [0, 0];
	var walls:Array<{spr:FlxSprite, x:Int, y:Int, time:Float}> = [];
	var front:Array<FlxSprite> = [];
	/** Lo que hay por debajo de esa franja: a los pies del nivel, su mismo color. */
	var deep:FlxSprite;
	var veil:FlxSprite;

	var race:PlatformRace;
	/** La pelea contra MariSAD (27/12/2026). */
	var duel:PlatformDuel;
	/** La musica del nivel. */
	var tune:String;
	/** Lo que hace Raymond en los castillos: cortar un puente, el incendio o las trampas. */
	var event:PlatformEvent;
	var fx:PlatformFx;
	var decor:PlatformDecor;
	var sounds:PlatformSounds;
	/** Lo andado desde el ultimo paso que sono, y los relojes del patinazo y del viento. */
	var stride:Float = 0;
	var skid:Float = 0;
	/** Lo que le queda del derrape al cambiar de lado corriendo, como en SMW: mirando ya hacia el otro, con un pie atras (el, 26/12/2026). */
	var braking:Float = 0;
	static inline final BRAKING:Float = 0.08;
	var gustClock:Float = 0;
	var ducking:Bool = false;
	/** El ultimo suelo que piso: el color del polvo al saltar. */
	var underfoot:String = 'dirt';

	var box:FlxGroup;
	var title:FlxText;
	var body:FlxText;
	var note:FlxText;
	var arrow:FlxSprite;
	var full:String = '';
	var shown:Float = 0;
	var hint:FlxText;
	var hintTime:Float = 0;
	/** El menu de ESC, y donde esta el corazon. */
	var menu:FlxGroup;
	var heart:FlxSprite;
	var row:Int = 0;

	var card:FlxSprite;
	/** Ya tiene la carta: aceptar vuelve al mapa. */
	var finished:Bool = false;
	/** El punto del nivel que se mira, sin BF y sin topes: el interruptor ya pulsado, al volver a entrar. null: a BF. */
	var watching:Array<Float> = null;

	/** Suelto, desde PLATFORMING del menu principal (PlatformListState): no da nada y al acabar se vuelve a la lista. */
	var free:Bool = false;

	public static function solo(level:String):PlatformState
	{
		var state:PlatformState = new PlatformState(level, null, null, PlatformLevels.switchOf(level));
		state.free = true;
		return state;
	}

	/** `card`: el del interruptor de ese color; null, el de un castillo. */
	public function new(level:String, mapWorld:String, nodeId:String, ?card:String)
	{
		super();
		this.level = level;
		this.mapWorld = mapWorld;
		this.nodeId = nodeId;
		info = card == null ? null : Cards.info(card);
	}

	// ------------------------------------------------------------------ montarlo
	override function create()
	{
		persistentUpdate = true;
		cam = new FlxCamera(BAR, 0, FlxG.width - BAR * 2, FlxG.height, ZOOM);
		cam.bgColor = FlxColor.BLACK;
		cam.pixelPerfectRender = false;
		hud = new FlxCamera(0, 0, FlxG.width, FlxG.height);
		hud.bgColor.alpha = 0;
		FlxG.cameras.reset(cam);
		FlxG.cameras.add(hud, false);
		FlxG.cameras.setDefaultDrawTarget(cam, true);
		_psychCameraInitialized = true; // la suya la quitaria

		world = new PlatformWorld(PlatformLevels.load(level), PlatformLevels.solid());
		var again:Bool = !free && info != null && OverworldData.isCompleted(mapWorld, nodeId) && Cards.has(info.id);
		if (free && info != null) world.solid.remove(info.id); // sus bloques, vacios hasta pulsarlo, como la primera vez
		#if debug again = again || info != null && Sys.args().contains('-platform-again'); #end
		if (again)
		{
			world.pressed = true;
			if (!world.solid.contains(info.id)) world.solid.push(info.id);
			world.standByButton();
			facing = world.state.x / 256 < world.buttonAt()[0] * TILE;
		}
		lens = new PlatformCamera();
		lens.fence(world.file.rows);
		sounds = new PlatformSounds(world.file.theme, world.file.plank);

		makeBack();
		makeSkewers();
		makeBoards();
		if (world.file.event != null) event = new PlatformEvent(this);
		add(PlatformDecor.bushes(world, world.file.theme));
		add(new FlxSprite(-OUT_X * TILE, -OUT_Y * TILE).loadGraphic(paint()));
		add(decor = new PlatformDecor(world, world.file.theme));
		makeZipPaths();
		add(coins = new PlatformCoins(world));
		makeBlocks();
		makeCassettes();
		makeNotice();
		makeFlags();
		makeGoal();
		makeThings();
		if (PlatformRace.ready(this)) race = new PlatformRace(this);
		event?.build();
		bf = sprite('platform/bf', [
			['idle', 'MarioIdle', 1], ['walk', 'MarioRight', 12], ['run', 'MarioRunRight', 16], ['jump', 'MarioJumpRight0000', 1], ['fall', 'MarioJumpRight0001', 1],
			['leap', 'MarioJumpRunRight', 1], ['duck', 'MarioDuck', 1], ['front', 'MarioFront', 1], ['back', 'MarioBack', 1], ['win', 'MarioVictory', 1], ['oh', 'MarioJumpRight0001', 1], ['skid', 'MarioThrow', 1]]);
		if (world.boss != null && !world.pressed) duel = new PlatformDuel(this);
		add(rim = new PlatformRim(bf));
		add(bf);
		makeBall();
		makeCreepers();
		add(carried = sprite('platform/celeste', [['idle', 'key0', 10]]));
		carried.visible = false;
		add(fx = new PlatformFx());
		duel?.cover();
		makeFront();
		event?.cover();
		makeHud();
		duel?.reset();
		race?.makeBar();
		veil = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		veil.cameras = [hud];
		add(veil);
		FlxTween.tween(veil, {alpha: 0}, 0.4);
		mosaic(16, 1, 0.45);

		super.create();
		recentre();
		draw0();
		look();
		fx.breathe(world.file.theme, viewX, viewY);
		tune = Paths.fileExists('music/platform/$level.ogg', SOUND) ? level : world.file.theme; // los niveles de pruebas no tienen la suya
		OverworldMusic.play('platform/$tune');
		sounds.start();

		if (again)
		{
			finished = locked = true;
			bf.visible = false; // solo la vista del boton pulsado, centrada (el, 29/12/2026)
			watching = [(world.buttonAt()[0] + 1) * TILE, (world.buttonAt()[1] + 0.5) * TILE];
			look();
			var card:Map<String, String> = ['CARD' => info.name];
			say(backend.GameLines.at('switch_done', 0, card), FlxColor.WHITE, backend.GameLines.at('switch_done', 1, card));
		}

		#if debug
		var at:Int = Sys.args().indexOf('-platform-at'); // -platform-at <columna>: empieza en ese sitio, en el primer suelo que haya
		if (at > -1 && !EDITING) jumpTo(Std.parseInt(Sys.args()[at + 1]));
		if (EDITING) resume();
		at = Sys.args().indexOf('-platform-demo'); // -platform-demo <solucion.json>: lo juega solo (tools/platform_check)
		if (at > -1) demo = haxe.Json.parse(sys.io.File.getContent(Sys.args()[at + 1]));
		else if (backend.BetaTester.on) demo = backend.BetaTester.solution(level); // desde el primer paso: las plataformas que se mueven llevan la cuenta
		if (demo != null) world.skill = Reflect.hasField(demo, 'skill') ? Reflect.field(demo, 'skill') : 940; // las suyas, sin margen
		at = Sys.args().indexOf('-platform-race'); // -platform-race: directo a la carrera; con `scene` detras, desde que se llega a la puerta
		if (at > -1 && race != null)
		{
			sceneSeen = true;
			jumpTo(world.file.race.x - 4);
			if (Sys.args()[at + 1] != 'scene')
			{
				race.met = true;
				OverworldMusic.play(PlatformRace.MUSIC);
				race.start();
				recentre();
			}
		}
		PlatformRecorder.start(() -> '${world.state.frame} ${world.state.x} ${world.state.y} ${world.state.ride}');
		#end
	}

	function key(name:String):String
		return '[' + backend.InputFormatter.actionName(name).toUpperCase() + ']';

	function sprite(image:String, anims:Array<Array<Dynamic>>):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas(image);
		for (anim in anims) spr.animation.addByPrefix(anim[0], anim[1], anim[2], true);
		spr.animation.play(anims[0][0]);
		spr.updateHitbox(); // en la hoja hay piezas de varios tamanos: sin esto mide lo que la primera
		spr.antialiasing = false;
		return spr;
	}

	/** El cielo, quieto, y delante su pieza, que va a la cuarta parte de lo que anda la camara. */
	function makeBack()
	{
		var sky:FlxSprite = new FlxSprite().loadGraphic(Paths.image('platform/backs/${world.file.back}_sky'));
		sky.scrollFactor.set();
		add(sky);
		backdrop.push(sky);
		if (!Paths.fileExists('images/platform/backs/${world.file.back}.png', IMAGE)) return;
		var graphic = Paths.image('platform/backs/${world.file.back}');
		backBoth = ['w5', 'uprising', 'hakurei'].contains(world.file.back);
		for (i in 0...(backBoth ? 4 : 2)) // de 486 a 512 de ancho: con dos se cubre siempre la vista
		{
			var piece:FlxSprite = new FlxSprite().loadGraphic(graphic);
			add(piece);
			backdrop.push(piece);
		}
		for (spr in backdrop) spr.antialiasing = false;
	}

	/** El terreno, en una sola imagen: detras, las colinas atravesables; encima, el suelo solido, cada casilla de cuatro trozos de 8 segun lo que tenga al lado. */
	function paint():BitmapData
	{
		var out:BitmapData = new BitmapData((world.columns + OUT_X * 2) * TILE, (world.lines + OUT_Y * 2) * TILE, true, 0);
		var art:BitmapData = theme();
		inline function earth(x:Int, y:Int):Bool
			return PlatformDecor.earth(world, x, y);
		if (world.file.hills != null)
		{
			var land:BitmapData = hillArt(art);
			for (hill in world.file.hills)
			{
				var from:Int = hill.x <= 0 ? -OUT_X : hill.x, to:Int = hill.x + hill.w >= world.columns ? world.columns + OUT_X : hill.x + hill.w; // las del borde siguen
				hillAt(out, land, from + OUT_X, hill.y + OUT_Y, to - from, world.lines - hill.y + OUT_Y);
			}
		}
		for (y in -OUT_Y...world.lines + OUT_Y)
			for (x in -OUT_X...world.columns + OUT_X)
				if (earth(x, y))
				{
					var toX:Int = (x + OUT_X) * TILE, toY:Int = (y + OUT_Y) * TILE;
					tileAt(out, art, toX, toY, earth(x - 1, y), earth(x + 1, y), earth(x, y - 1), earth(x, y + 1));
					// las esquinas interiores: con tierra a los dos lados y hueco en la diagonal
					for (qy in 0...2)
						for (qx in 0...2)
						{
							var dx:Int = qx * 2 - 1, dy:Int = qy * 2 - 1;
							if (earth(x + dx, y) && earth(x, y + dy) && !earth(x + dx, y + dy))
								out.copyPixels(art, new Rectangle(48 + qx * 8, qy * 8, 8, 8), new Point(toX + qx * 8, toY + qy * 8), null, null, true);
						}
				}
				else if (PlatformWorld.isSpike(world.at(x, y)) && !world.sprung(x)) // los del motor los saca PlatformEvent
					out.copyPixels(piecesArt(), pieceAt('spike_${world.at(x, y)}'), new Point((x + OUT_X) * TILE, (y + OUT_Y) * TILE), null, null, true);
		var spots = PlatformDecor.patches(world, world.file.theme);
		if (spots.length > 0)
		{
			var plants:BitmapData = Paths.image('platform/plants', null, false).bitmap;
			var at:FlxRect = Paths.getSparrowAtlas('platform/plants').getByName('patch_${world.file.theme}0000').frame;
			for (spot in spots) out.copyPixels(plants, new Rectangle(at.x, at.y, at.width, at.height), new Point((spot.x + OUT_X) * TILE, (spot.y + OUT_Y) * TILE), null, null, true);
		}
		return out;
	}

	/** El dibujo de las colinas: el suyo si el tema lo trae (W1, W2, W10 y World of Chaos). Si no, uno hecho con su tierra, a oscuras y con el borde de arriba claro: sin el, se pisaban sin verse (el, 28/12/2026). */
	static function hillArt(art:BitmapData):BitmapData
	{
		for (x in 64...96)
			if (art.getPixel32(x, 4) >>> 24 > 0) return art;
		var out:BitmapData = new BitmapData(96, 48, true, 0);
		for (row in 0...2)
			for (side in 0...2) tileAt(out, art, 64 + side * TILE, row * TILE, side == 1, side == 0, row == 1, true);
		out.colorTransform(new Rectangle(64, 5, 32, 43), new openfl.geom.ColorTransform(0.55, 0.55, 0.62));
		return out;
	}

	/** Una colina: su borde de arriba y sus lados, de linea fina, hasta abajo del nivel. */
	static function hillAt(out:BitmapData, art:BitmapData, x:Int, y:Int, wide:Int, high:Int)
	{
		var from:Rectangle = new Rectangle(0, 0, 8, 8);
		var to:Point = new Point();
		for (row in 0...high * 2)
			for (column in 0...wide * 2)
			{
				from.x = 64 + (column == 0 ? 0 : column == wide * 2 - 1 ? 24 : 8 + (column - 1) % 2 * 8);
				from.y = row < 2 ? row * 8 : 16 + row % 2 * 8;
				to.setTo(x * TILE + column * 8, y * TILE + row * 8);
				out.copyPixels(art, from, to, null, null, true);
			}
	}

	/** La hoja de piezas de SMW, para copiar trozos, y donde esta cada una. */
	static function piecesArt():BitmapData
		return Paths.image('platform/things', null, false).bitmap;

	static function pieceAt(name:String):Rectangle
	{
		var at:FlxRect = Paths.getSparrowAtlas('platform/things').getByName('${name}0000').frame;
		return new Rectangle(at.x, at.y, at.width, at.height);
	}

	/** Las tablas de los controles: detras de todo, como el fondo. */
	function makeBoards()
		for (i => thing in world.file.things)
			if (thing.kind == 'board')
			{
				var spr:FlxSprite = new objects.platform.PlatformBoard();
				behind.set(i, spr);
				add(spr);
			}

	/** Los pilares con puas: el cuerpo repetido hasta su largo, mas lo que recorren, y la punta hacia donde van. */
	function makeSkewers()
		for (i => thing in world.file.things)
		{
			if (thing.kind != 'skewer') continue;
			var high:Int = Std.int(Math.max(2, thing.h ?? 2) + Math.abs(thing.dy ?? 0)) * TILE;
			var up:Bool = (thing.dy ?? 0) < 0;
			var out:BitmapData = new BitmapData(48, high, true, 0);
			var body:Rectangle = pieceAt('skewer_body'), tip:Rectangle = pieceAt(up ? 'skewer_up' : 'skewer_down');
			var y:Int = up ? TILE : high - TILE - 32;
			while (up ? y < high : y > -32)
			{
				out.copyPixels(piecesArt(), body, new Point(0, y));
				y += up ? 32 : -32;
			}
			out.copyPixels(piecesArt(), tip, new Point(0, up ? 0 : high - TILE));
			var spr:FlxSprite = new FlxSprite().loadGraphic(out);
			spr.antialiasing = false;
			behind.set(i, spr);
			add(spr);
		}

	/** La bola en la que vuela, con las piezas de Celeste: su bola y los circulos de su pelo. Primero todos los bordes, para que sea una sola forma. */
	function makeBall()
	{
		halo = piece('halo0000');
		halo.blend = ADD;
		halo.color = GOLD;
		for (size in LOCKS) ballEdge.push(piece('rim_lock${size}_0000'));
		ballEdge.push(piece('rim_ball0000'));
		for (k in 0...LOCKS.length) ballFill.unshift(piece('lock${LOCKS[LOCKS.length - 1 - k]}_0000')); // de la punta a la cabeza
		ballCore = piece('ball0000');
	}

	function piece(name:String):FlxSprite
	{
		var spr:FlxSprite = sprite('platform/celeste', [['still', name, 1]]);
		spr.visible = false;
		add(spr);
		return spr;
	}

	/** El cuadro de 48x48 del tema, sin pasarlo a la grafica: hay que leerlo. */
	function theme():BitmapData
		return Paths.image('platform/${world.file.theme}', null, false).bitmap;

	static function tileAt(out:BitmapData, art:BitmapData, atX:Int, atY:Int, left:Bool, right:Bool, up:Bool, down:Bool)
	{
		var from:Rectangle = new Rectangle(0, 0, 8, 8);
		var to:Point = new Point();
		for (qy in 0...2)
			for (qx in 0...2)
			{
				from.x = 8 * (!left && (qx == 0 || right) ? qx : !right && (qx == 1 || left) ? 4 + qx : 2 + qx);
				from.y = 8 * (!up && (qy == 0 || down) ? qy : !down && (qy == 1 || up) ? 4 + qy : 2 + qy);
				to.setTo(atX + qx * 8, atY + qy * 8);
				out.copyPixels(art, from, to, null, null, true); // lo transparente de las esquinas deja ver la colina de detras
			}
	}

	/** Un bloque suelto de la tierra del nivel, agrietado: los que se caen. Sin grietas, los pilares de la pelea contra MariSAD. */
	function cracked(wide:Int, high:Int, broken:Bool = true):BitmapData
	{
		var out:BitmapData = new BitmapData(wide * TILE, high * TILE, true, 0);
		var art:BitmapData = theme();
		for (y in 0...high)
			for (x in 0...wide) tileAt(out, art, x * TILE, y * TILE, x > 0, x < wide - 1, y > 0, y < high - 1);
		if (broken) for (k in 0...wide) // una grieta en cada casilla, en zigzag
		{
			var x:Int = k * TILE + 4 + (k * 7) % 6, y:Int = 3;
			for (i in 0...Std.int(Math.min(12, high * TILE - 6)))
			{
				out.setPixel32(x, y + i, 0xFF100808);
				out.setPixel32(x + 1, y + i, 0x90FFFFFF);
				if (i % 3 == 2) x += (i + k) % 2 == 0 ? 2 : -2;
			}
		}
		return out;
	}

	/** El recorrido de los bloques que arrancan: una linea de puntos con su engranaje en cada punta. */
	function makeZipPaths()
		for (thing in world.file.things)
		{
			if (thing.kind != 'zip') continue;
			var fromX:Float = (thing.x + thing.w / 2) * TILE, fromY:Float = thing.y * TILE + 8;
			var toX:Float = fromX + thing.dx * TILE, toY:Float = fromY + thing.dy * TILE;
			var long:Float = Math.sqrt((toX - fromX) * (toX - fromX) + (toY - fromY) * (toY - fromY));
			var dot:Float = 6;
			while (dot < long)
			{
				var spr:FlxSprite = new FlxSprite(Math.round(fromX + (toX - fromX) * dot / long) - 1, Math.round(fromY + (toY - fromY) * dot / long) - 1);
				spr.makeGraphic(2, 2, 0xFF706858, false, 'platform-rail');
				add(spr);
				dot += 7;
			}
			for (end in [[fromX, fromY], [toX, toY]])
			{
				var cog:FlxSprite = sprite('platform/celeste', [['still', 'cog0000', 1]]);
				cog.setPosition(Math.round(end[0]) - 6, Math.round(end[1]) - 6);
				add(cog);
				cogs.push(cog);
			}
		}

	function makeBlocks()
	{
		for (y in 0...world.lines)
		{
			var x:Int = 0;
			while (x < world.columns)
			{
				var char:String = world.at(x, y);
				var color:String = PlatformWorld.colorOf(char);
				if (color != null)
				{
					var spr:FlxSprite = sprite('cards/blocks', [['empty', 'empty_${color}0', 1], ['solid', '${color}0', 1]]);
					spr.setPosition(x * TILE, y * TILE);
					spr.animation.play(world.solid.contains(color) ? 'solid' : 'empty');
					blocks.push({spr: spr, color: color, x: spr.x, y: spr.y, bump: 0});
					add(spr);
				}
				else if (char == '^')
				{
					var spr:FlxSprite = sprite('platform/things', [['rest', 'spring0000', 1], ['push', 'spring0002', 1]]);
					spr.setPosition(x * TILE, y * TILE);
					springs.push({spr: spr, x: x, y: y, time: 0});
					add(spr);
				}
				else if (char == '<' || char == '>')
				{
					// el muelle de pared, sobre un trozo de la tierra del nivel
					var rock:BitmapData = new BitmapData(TILE, TILE, true, 0);
					tileAt(rock, theme(), 0, 0, world.at(x - 1, y) == '#', world.at(x + 1, y) == '#', world.at(x, y - 1) == char, world.at(x, y + 1) == char);
					add(new FlxSprite(x * TILE, y * TILE).loadGraphic(rock));
					var spr:FlxSprite = sprite('platform/celeste', [['rest', 'wallspring0000', 1]]);
					spr.animation.addByIndices('push', 'wallspring', [1, 2, 2, 3, 4, 5], '', 18, false);
					spr.flipX = char == '<';
					spr.setPosition((char == '>' ? x + 1 : x - 1) * TILE, y * TILE); // en la cara que da al hueco
					walls.push({spr: spr, x: x, y: y, time: 0});
					add(spr);
				}
				else if (char == '=')
				{
					var wide:Int = 1;
					while (world.at(x + wide, y) == '=') wide++;
					var spr:FlxSprite = plank(world.file.plank, wide, x * TILE, y * TILE);
					planks.push({spr: spr, x: x, y: y, wide: wide, sink: 0});
					add(spr);
					x += wide - 1;
				}
				x++;
			}
		}
	}

	function plank(style:String, wide:Int, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = wide > 5 ? new FlxSprite().loadGraphic(longPlank(style, wide))
			: sprite('platform/things', [['still', '${style}_${Std.int(FlxMath.bound(wide, 2, 5))}0', 1]]);
		spr.antialiasing = false;
		spr.setPosition(x, y);
		return spr;
	}

	/** Una tabla de mas de cinco casillas, con trozos de la de cinco: el primero, el de en medio repetido y el ultimo. Antes se dibujaban cinco y el resto se pisaba sin verse. */
	static function longPlank(style:String, wide:Int):BitmapData
	{
		var from:Rectangle = pieceAt('${style}_5');
		var out:BitmapData = new BitmapData(wide * TILE, Std.int(from.height), true, 0);
		var left:Float = from.x;
		for (i in 0...wide)
		{
			from.x = left + TILE * (i == 0 ? 0 : i == wide - 1 ? 4 : 2);
			from.width = TILE;
			out.copyPixels(piecesArt(), from, new Point(i * TILE, 0));
		}
		return out;
	}

	/** Una casilla de un bloque de Celeste: cuatro trozos de 8 de su cuadro de 24x24 (celeste_tiles), segun lo que tenga al lado. */
	static function nine(out:BitmapData, tile:Int, atX:Int, atY:Int, left:Bool, right:Bool, up:Bool, down:Bool)
	{
		var art:BitmapData = Paths.image('platform/celeste_tiles', null, false).bitmap;
		var from:Rectangle = new Rectangle(0, 0, 8, 8);
		var to:Point = new Point();
		for (qy in 0...2)
			for (qx in 0...2)
			{
				from.x = tile * 24 + 8 * (qx == 0 ? (left ? 1 : 0) : (right ? 1 : 2));
				from.y = 8 * (qy == 0 ? (up ? 1 : 0) : (down ? 1 : 2));
				to.setTo(atX + qx * 8, atY + qy * 8);
				out.copyPixels(art, from, to);
			}
	}

	/** Un bloque entero de ese cuadro, de `wide` por `high` casillas: la compuerta (2), el de flecha (3) y el de la cara (4). */
	static function block(tile:Int, wide:Int, high:Int):BitmapData
	{
		var out:BitmapData = new BitmapData(wide * TILE, high * TILE, true, 0);
		for (y in 0...high)
			for (x in 0...wide) nine(out, tile, x * TILE, y * TILE, x > 0, x < wide - 1, y > 0, y < high - 1);
		return out;
	}

	function makeCassettes()
		for (char in ['1', '2'])
		{
			var full:BitmapData = new BitmapData(world.columns * TILE, world.lines * TILE, true, 0);
			var hollow:BitmapData = full.clone();
			var any:Bool = false;
			for (y in 0...world.lines)
				for (x in 0...world.columns)
				{
					if (world.at(x, y) != char) continue;
					any = true;
					var left:Bool = world.at(x - 1, y) == char, right:Bool = world.at(x + 1, y) == char;
					var up:Bool = world.at(x, y - 1) == char, down:Bool = world.at(x, y + 1) == char;
					nine(full, 0, x * TILE, y * TILE, left, right, up, down);
					nine(hollow, 1, x * TILE, y * TILE, left, right, up, down);
					// el apagado, con un borde de su color (se tinta): sin el, sobre los fondos oscuros no se veia
					var edge:Rectangle = new Rectangle(x * TILE, y * TILE, TILE, 1);
					if (!up) hollow.fillRect(edge, 0xFFFFFFFF);
					edge.y += TILE - 1;
					if (!down) hollow.fillRect(edge, 0xFFFFFFFF);
					edge.setTo(x * TILE, y * TILE, 1, TILE);
					if (!left) hollow.fillRect(edge, 0xFFFFFFFF);
					edge.x += TILE - 1;
					if (!right) hollow.fillRect(edge, 0xFFFFFFFF);
				}
			if (!any) continue;
			var one:FlxSprite = new FlxSprite().loadGraphic(full), two:FlxSprite = new FlxSprite().loadGraphic(hollow);
			for (spr in [one, two])
			{
				spr.antialiasing = false;
				spr.color = char == '1' ? 0xFF49AAF0 : 0xFFF049BE;
				add(spr);
			}
			cassettes.push({char: char, full: one, hollow: two});
		}

	/** El cartel de los bloques negros (el, 29/12/2026): en la ultima tierra antes de los primeros, mientras el interruptor negro este sin pulsar. Su frase sale al ponerse delante. */
	var notice:FlxSprite;

	function makeNotice()
	{
		if (level != 'cataclysm' || world.solid.contains('black')) return;
		for (x in 0...world.columns)
			for (y in 0...world.lines)
			{
				if (PlatformWorld.colorOf(world.at(x, y)) != 'black') continue;
				var edge:Int = x;
				while (edge > 0 && world.at(edge - 1, y) != '#') edge--;
				notice = new FlxSprite().loadGraphic(Paths.image('platform/notice'));
				notice.antialiasing = false;
				notice.setPosition(edge * TILE - notice.width - 4, y * TILE - notice.height);
				add(notice);
				return;
			}
	}

	function makeFlags()
		for (at in world.checks)
		{
			var spr:FlxSprite = sprite('platform/celeste', [['off', 'flag_off0000', 1], ['wave', 'flag0', 10]]);
			spr.setPosition(at[0] * TILE - 11, (at[1] + 1) * TILE - 32);
			flags.push(spr);
			add(spr);
		}

	/** Los tentaculos del suelo, que van por delante de BF. */
	function makeCreepers()
		for (i => thing in world.file.things)
		{
			if (thing.kind != 'creep') continue;
			var all:Array<FlxSprite> = [];
			for (k in 0...thing.w)
			{
				var spr:FlxSprite = sprite('platform/celeste', [['wave', 'creep0', 9]]);
				spr.animation.curAnim.curFrame = (k * 4) % 9;
				spr.setPosition((thing.x + k) * TILE, thing.y * TILE - 12);
				spr.visible = false;
				all.push(spr);
				add(spr);
			}
			extras.set(i, all);
		}

	function makeGoal()
	{
		if (info != null)
		{
			var at:Array<Int> = world.buttonAt();
			button = sprite('cards/switch', [['idle', '${info.id}0', 1], ['pressed', 'pressed_${info.id}0', 1]]);
			button.setPosition(at[0] * TILE, (at[1] - 1) * TILE);
			if (world.pressed) button.animation.play('pressed');
			add(button);
		}
		else if (world.doorAt() != null)
		{
			var art:String = ['uprising', 'cataclysm', 'chaos', 'hakurei'].contains(level) ? level : 'uprising';
			door = sprite('platform/things', [['still', 'door_$art', 1]]);
			placeDoor();
			add(door);
			// la flecha de «por aqui se entra»: sale al ponerse delante
			var mark:BitmapData = new BitmapData(9, 8, true, 0);
			for (row in 0...4) mark.fillRect(new Rectangle(4 - row, row + 1, row * 2 + 1, 1), 0xFFFFFFFF);
			mark.fillRect(new Rectangle(3, 5, 3, 2), 0xFFFFFFFF);
			doorMark = new FlxSprite().loadGraphic(outlined(mark));
			doorMark.antialiasing = false;
			doorMark.visible = false;
			add(doorMark);
		}
	}

	/** En la meta: la de Hakurei II cambia al empezar la carrera. */
	function placeDoor()
	{
		var at:Array<Int> = world.doorAt();
		door.setPosition(at[0] * TILE + 8 - door.width / 2, (at[1] + 1) * TILE - door.height);
	}

	/** Borde negro alrededor de lo pintado. */
	static function outlined(art:BitmapData):BitmapData
	{
		var out:BitmapData = art.clone();
		for (y in 0...art.height)
			for (x in 0...art.width)
			{
				if (art.getPixel32(x, y) >>> 24 != 0) continue;
				for (d in [[1, 0], [-1, 0], [0, 1], [0, -1]])
				{
					var nx:Int = x + d[0], ny:Int = y + d[1];
					if (nx < 0 || ny < 0 || nx >= art.width || ny >= art.height || art.getPixel32(nx, ny) >>> 24 == 0) continue;
					out.setPixel32(x, y, 0xFF101010);
					break;
				}
			}
		return out;
	}

	function makeThings()
		for (i => thing in world.file.things)
		{
			var spr:FlxSprite;
			switch (thing.kind)
			{
				case 'fall':
					spr = new FlxSprite().loadGraphic(cracked(thing.w, thing.h == null ? 1 : thing.h));
					spr.antialiasing = false;
				case 'zip':
					spr = sprite('platform/celeste', [['still', 'zip${Std.int(FlxMath.bound(thing.w, 2, 6))}_0000', 1]]);
				case 'crystal':
					spr = sprite('platform/celeste', [['idle', 'crystal000', 7], ['out', 'crystal_out0000', 1]]);
				case 'bubble':
					spr = sprite('platform/celeste', [['idle', 'bubble000', 10], ['in', 'bubble_in000', 12], ['out', 'bubble_out0000', 1]]);
					spr.animation.addByPrefix('pop', 'bubble_pop000', 14, false);
				case 'cloud':
					spr = sprite('platform/celeste', [['still', 'cloud0000', 1]]);
				case 'puff':
					spr = sprite('platform/celeste', [['still', 'puff0000', 1]]);
					spr.animation.addByPrefix('gone', 'puff_gone000', 18, false);
				case 'creep': // la costra del suelo; los tentaculos, aparte
					spr = new FlxSprite().loadGraphic(crust(thing.w));
					spr.antialiasing = false;
				case 'feather':
					spr = sprite('platform/celeste', [['idle', 'feather0', 12], ['out', 'feather_out0000', 1]]);
				case 'key':
					spr = sprite('platform/celeste', [['idle', 'key0', 10]]);
				case 'lock':
					spr = sprite('platform/celeste', [['shut', 'lock0000', 1]]);
					spr.animation.addByPrefix('open', 'lock0', 30, false);
				case 'touch':
					spr = sprite('platform/celeste', [['still', 'touch_box0000', 1]]);
				case 'gate':
					spr = new FlxSprite().loadGraphic(block(2, thing.w, thing.h == null ? 1 : thing.h));
					spr.antialiasing = false;
				case 'mover':
					spr = new FlxSprite().loadGraphic(block(3, thing.w, 1));
					spr.antialiasing = false;
				case 'press':
					spr = new FlxSprite().loadGraphic(block(4, thing.w, thing.h == null ? 1 : thing.h));
					spr.antialiasing = false;
				case 'bridge': // dos tablas por casilla, cada una por su lado
					spr = new FlxSprite();
					spr.visible = false;
					extras.set(i, [for (k in 0...thing.w * 2) sprite('platform/things', [['still', 'bridge', 1]])]);
					for (board in extras.get(i)) add(board);
				case 'skewer', 'board': // ya esta puesto, detras del suelo
					spr = behind.get(i);
				default:
					spr = plank(switch (thing.kind)
					{
						case 'crumble': 'crumble';
						case 'log': 'log';
						default: world.file.plank;
					}, thing.w, 0, 0);
			}
			things.push(spr);
			sinks.push(0);
			if (!behind.exists(i)) add(spr);
			var icon:FlxSprite = switch (thing.kind)
			{
				case 'touch': sprite('platform/celeste', [['spin', 'touch_icon000', 8]]);
				case 'gate': sprite('platform/celeste', [['spin', 'gate_icon000', 8]]);
				case 'press': sprite('platform/celeste', [['rest', 'face_rest0000', 1], ['mad', 'face_mad0000', 1]]);
				case 'mover': sprite('platform/celeste', [[thing.dx < 0 ? 'left' : 'right', 'arrow0000', 1]]);
				default: null;
			}
			if (icon != null)
			{
				if (thing.kind == 'mover') icon.flipX = thing.dx < 0;
				extras.set(i, [icon]);
				add(icon);
			}
			placed.push(world.exactOf(i, 0, world.state.memory));
			placedBefore.push(world.exactOf(i, 0, world.state.memory));
		}

	/** El suelo de tentaculos antes de despertar: una costra oscura con bultos. */
	static function crust(wide:Int):BitmapData
	{
		var out:BitmapData = new BitmapData(wide * TILE, 4, true, 0);
		out.fillRect(new Rectangle(0, 2, wide * TILE, 2), 0xFF6A1E48);
		for (x in 0...wide * TILE)
		{
			var tall:Int = (x * 7 + Std.int(x / 3) * 5) % 9;
			if (tall < 3) out.fillRect(new Rectangle(x, 1, 1, 1), 0xFFB03A68);
			if (tall == 0) out.setPixel32(x, 0, 0xFFE05076);
		}
		return out;
	}

	/** Lo del fondo de los precipicios: una tira que se mueve despacio. */
	function makeFront()
	{
		if (world.file.front == '') return;
		var graphic = Paths.image('platform/front_${world.file.front}');
		for (i in 0...Std.int(VIEW_W / graphic.width) + 2)
		{
			var spr:FlxSprite = new FlxSprite().loadGraphic(graphic);
			spr.antialiasing = false;
			front.push(spr);
			add(spr);
		}
		deep = new FlxSprite().makeGraphic(1, 1, Paths.image('platform/front_${world.file.front}', null, false).bitmap.getPixel32(0, graphic.height - 1)); // y por debajo, su mismo color
		deep.setGraphicSize(Std.int(VIEW_W) + 8, OUT_Y * TILE);
		deep.updateHitbox();
		add(deep);
	}

	function makeHud()
	{
		for (x in [0, FlxG.width - BAR])
		{
			var band:FlxSprite = new FlxSprite(x).makeGraphic(BAR, FlxG.height, FlxColor.BLACK);
			band.cameras = [hud];
			add(band);
		}
		score = new PlatformHud(BAR);
		score.cameras = [hud];
		add(score);
		hint = UndertaleUI.text(BAR + 24, 96, FlxG.width - (BAR + 24) * 2, '', FlxColor.WHITE, CENTER, 32);
		hint.setBorderStyle(OUTLINE, FlxColor.BLACK, 3);
		hint.cameras = [hud];
		hint.alpha = 0;
		add(hint);
		#if debug if (Sys.args().contains('-platform-demo') && !Sys.args().contains('-platform-keys')) {} else #end // los videos, sin avisos
		{
			prompts = new PlatformPrompts();
			prompts.cameras = [hud];
			add(prompts);
			learning = new PlatformLearn(this);
			learning.cameras = [hud];
			add(learning);
		}
		if (info == null) return;
		card = UndertaleUI.card(0, CARD_Y, info.id, CARD_SCALE);
		card.screenCenter(X);
		card.visible = false;
		card.cameras = [hud];
		add(card);
		box = new FlxGroup();
		box.add(UndertaleUI.box(200, BOX_Y, 880, 172));
		box.add(title = UndertaleUI.text(232, BOX_Y + 20, 820));
		box.add(body = UndertaleUI.text(232, BOX_Y + 54, 820));
		box.add(note = UndertaleUI.text(232, BOX_Y + 126, 820, '', UndertaleUI.GRAY));
		box.add(arrow = UndertaleUI.arrow(1080 - 46, BOX_Y + 172 - 36));
		box.cameras = [hud];
		box.visible = false;
		add(box);
	}

	/** Una linea arriba, unos segundos. */
	function tell(text:String, seconds:Float)
	{
		hint.text = text;
		hintTime = seconds;
	}

	// ------------------------------------------------------------------ jugar
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		#if debug
		if (EDITING) listen(elapsed);
		var at:Int = Sys.args().indexOf('-platform-win'); // -platform-win <s>: pasado a los s segundos
		if (at > -1 && time > Std.parseFloat(Sys.args()[at + 1])) skip();
		at = Sys.args().indexOf('-platform-pause'); // -platform-pause <s>: la pausa, abierta en ese segundo
		if (at > -1 && menu == null && time > Std.parseFloat(Sys.args()[at + 1])) openMenu();
		if (Sys.args().contains('-platform-tour') && !locked && Std.int(time / TOUR) > stop && stop < 8) // -platform-tour: nueve paradas, de punta a punta
			jumpTo(Std.int((world.columns - 12) * (stop = Std.int(time / TOUR)) / 8) + 2);
		#end
		if (notice != null && !locked && !falling && feetX() > notice.x - 12 && feetX() < notice.x + notice.width + 12 && Math.abs(feetY() - notice.y - notice.height) < 72)
			tell(backend.GameLines.at('platform_notice'), 0.8);
		hintTime -= elapsed;
		hint.alpha = FlxMath.bound(hintTime * 2, 0, 1);
		if (box != null && box.visible) typeBox(elapsed);

		var alone:Float = #if debug demo != null ? 1.8 : #end speakAlone;
		if (alone > 0 && talk != null && menu == null && talk.finished && (read += elapsed) > alone) sayNext();
		#if debug
		if (chooser != null && talk == null && demo != null && (read += elapsed) > 1.8)
		{
			read = 0;
			chooser.auto();
		}
		#end
		if (menu != null) menuKeys();
		else if (!leaving)
		{
			if (talk != null) talkKeys();
			else if (chooser != null) chooser.keys(controls);
			else if (finished)
			{
				card.y = CARD_Y + Math.round(Math.sin(time * 2.4) * 2) * CARD_SCALE / 2;
				if (controls.justPressed('ow_accept') || controls.justPressed('ow_back') || FlxG.mouse.justPressed)
				{
					if (body.text.length < full.length) shown = full.length;
					else leave();
				}
			}
			else if (!locked && demo == null && controls.justPressed('ow_back')) openMenu();
			if (chooser != null && talk != null && talk.finished && sceneLines.length == 0) sayNext(); // la pregunta, en cuanto esta escrita
			if (asked != null && (chooser == null || !chooser.asking))
			{
				remove(asked, true).destroy();
				asked = null;
			}
		}

		if (menu == null)
		{
			if (!locked && controls.justPressed('pf_jump')) tapped = true;
			if (!locked && controls.justPressed('pf_up')) upTapped = true;
			playScene(elapsed);
			clock += Math.min(elapsed, 0.1) #if debug * (locked ? 1 : speed) #end;
			while (clock >= STEP)
			{
				clock -= STEP;
				remember();
				advance();
				race?.step();
				settle();
				var scene:Bool = barred || talk != null || chooser != null || box != null && box.visible;
				lens.lift = scene ? Math.min(1, lens.lift + 0.05) : Math.max(0, lens.lift - 0.05);
				lens.step(eye());
				if (focus >= 0) lens.hold(focus);
				if (focusFeet >= 0) lens.holdFeet(focusFeet, focusMuch);
			}
			animate(elapsed);
		}
		if (prompts != null) prompts.show(needed(), pushed, locked || leaving || falling || menu != null, elapsed);
		learning?.watch(locked || leaving || menu != null, elapsed);
		draw0();
		look();
	}

	/** El aviso de teclas que hace falta justo ahora, si hace falta alguno. */
	function needed():String
	{
		return door != null && world.atDoor() && !PlatformLevels.doorKnown() ? 'door' : null;
	}

	/** Lo que acaba de hacer BF, para no volver a explicarselo. */
	function practise(left:Bool, right:Bool, jump:Bool, run:Bool, up:Bool, down:Bool)
	{
		pushed = [for (name => on in ['pf_left' => left, 'pf_right' => right, 'pf_jump' => jump, 'pf_run' => run, 'pf_up' => up, 'pf_down' => down]) if (on) name];
		if (prompts == null || locked) return;
		var s:PlatformState0 = world.state;
		if (left != right && Math.abs(s.vx) > 100) prompts.did('move');
		if (run && Math.abs(s.vx) > 460) prompts.did('run');
		if (steering() && up != down) prompts.did('steer');
		if (s.fly > 0 && (left || right || up || down)) prompts.did('fly');
		else if (down && s.air > 0 && world.windAt(s)[1] < 0) prompts.did('wind');
		for (what in world.heard)
			learning?.heard(what);
		for (what in world.heard)
			switch (what)
			{
				case 'jump': prompts.did('jump');
				case 'kickleft', 'kickright': prompts.did('wall');
				case 'boost', 'boostpink': prompts.did('aim');
				case 'drop': prompts.did('drop');
				default:
			}
	}

	function remember()
	{
		lastX = world.state.x;
		lastY = world.state.y;
		lastGlideX = glideX;
		lastGlideY = glideY;
		lastCamX = lens.x;
		lastCamY = lens.y;
		duel?.remember();
		for (i in 0...placed.length) placedBefore[i] = placed[i];
	}

	/** Lo que han quedado las piezas despues de un paso, sin redondear. */
	function settle()
	{
		var s:PlatformState0 = world.state;
		for (i in 0...placed.length) placed[i] = world.exactOf(i, s.frame, s.memory);
		glideX = glideY = 0;
		if (s.ride > -1)
		{
			var round:Array<Int> = world.placeOf(s.ride, s.frame, s.memory);
			glideX = placed[s.ride][0] - round[0] / 256;
			glideY = placed[s.ride][1] - round[1] / 256;
		}
	}

	/** BF, para la camara. */
	function eye():PlatformEye
	{
		var s:PlatformState0 = world.state;
		return {x: s.x / 256 + PlatformWorld.WIDTH / 2 + glideX, feet: s.y / 256 + PlatformWorld.HEIGHT + glideY};
	}

	/** Sobre un bloque con flecha, arriba y abajo lo dirigen: no agachan. */
	inline function steering():Bool
		return world.state.ride > -1 && world.file.things[world.state.ride].kind == 'mover';

	/**
	 * Los casetes van con la musica: si el reloj se ha quedado atras o adelante (el juego se ha parado, la cancion ha dado la vuelta), se le acerca un paso cada vez,
	 * sin saltarse ningun cambio de turno.
	 */
	function keepTempo()
	{
		if (world.file.tempo == null || demo != null || world.racing || FlxG.sound.music == null || !FlxG.sound.music.playing) return;
		var period:Float = PlatformWorld.TURN_UNITS * 2 / world.file.tempo;
		var off:Float = (FlxG.sound.music.time * 0.06 + (world.file.beat ?? 0) - world.state.clock) % period;
		if (off > period / 2) off -= period;
		if (off < -period / 2) off += period;
		var clock:Int = world.state.clock;
		if (off > 2 && world.turnOf(clock + 1) == world.turnOf(clock)) world.state.clock++;
		else if (off < -2 && world.turnOf(clock - 1) == world.turnOf(clock)) world.state.clock--;
	}

	/** Algun bloque de casete esta a la vista o a punto de entrar: solo entonces se oyen (el usuario, 26/12/2026: sonaban desde el principio aunque estuvieran al final). */
	function nearCassette():Bool
	{
		for (y in Std.int(Math.max(0, viewY / TILE - 1))...Std.int(Math.min(world.lines, (viewY + VIEW_H) / TILE + 2)))
			for (x in Std.int(Math.max(0, viewX / TILE - 3))...Std.int(Math.min(world.columns, (viewX + VIEW_W) / TILE + 4)))
			{
				var char:String = world.at(x, y);
				if (char == '1' || char == '2') return true;
			}
		return false;
	}

	/** El tictac de antes del cambio: en los dos ultimos pulsos del turno. */
	function ticktock()
	{
		if (world.file.tempo == null || cassettes.length < 1 || world.racing) return;
		var beat:Int = Std.int(world.state.clock * world.file.tempo / 3600);
		if (beat == beatSeen) return;
		beatSeen = beat;
		if (beat % PlatformWorld.BEATS >= PlatformWorld.BEATS - 2 && nearCassette()) PlatformSounds.play('tick', 0.4);
	}

	/** Al entrar y al reaparecer: la camara, en su sitio de golpe. */
	function recentre()
	{
		settle();
		lens.reset(eye());
		remember();
		lastCamX = lens.x;
		lastCamY = lens.y;
		clock = 0;
	}

	function advance()
	{
		if ((event != null && event.frozen) || (duel != null && duel.frozen)) return; // en sus escenas, el nivel se para
		if (walk != null) // una escena: el nivel sigue, y a BF lo lleva ella (`steer`)
		{
			world.step(steer < 0, steer > 0, false, false);
			return;
		}
		keepTempo();
		if (falling || world.state.dead || (world.state.won && !finished))
		{
			if (falling) world.state.clock++; // el compas sigue aunque BF no
			return;
		}
		var left:Bool = !locked && controls.pressed('pf_left');
		var right:Bool = !locked && controls.pressed('pf_right');
		var jump:Bool = !locked && (tapped || controls.pressed('pf_jump'));
		var run:Bool = !locked && controls.pressed('pf_run');
		var enter:Bool = !locked && upTapped;
		var up:Bool = !locked && controls.pressed('pf_up');
		var down:Bool = !locked && controls.pressed('pf_down');
		tapped = upTapped = false;
		#if debug
		if (demo != null && !locked)
		{
			var act:Int = Std.int(demoAt++ / demo.hold);
			// la escena de antes de la carrera frena a BF, y la solucion no llega a la puerta: lo que falta, corriendo
			var toRace:Bool = race != null && !race.on && sceneSeen;
			var keys:Array<Bool> = PlatformWorld.ACTS[act < demo.acts.length ? demo.acts[act] : toRace ? 0 : 4];
			left = keys[0];
			right = keys[1];
			jump = keys[2];
			run = keys[3];
			up = keys[4];
			down = keys[5];
			enter = true;
		}
		#end
		if (left != right && world.state.lock == 0) facing = right;
		// jugando solo no se lee nada del jugador: un mando se lee aunque la ventana este en otro escritorio, y agachaba o pausaba la prueba
		var duck:Bool = !locked && demo == null && down && world.state.air == 0 && world.state.fly == 0 && !steering();
		if (duck != ducking) PlatformSounds.play(duck ? 'duck' : 'stand', 0.3);
		ducking = duck;
		var s:PlatformState0 = world.state;
		var speedX:Int = s.vx, speedY:Int = s.vy;
		var before:Array<Int> = s.memory.copy();
		world.step(left && !ducking, right && !ducking, jump, run, enter, up, down);
		#if debug if (demo != null && s.frame % 30 == 0 && Sys.args().contains('-platform-trace')) backend.SelfShots.note('PASO ${world.state.frame} ${world.state.x} ${world.state.y} ${world.state.vx} ${world.state.vy}'); #end
		coins.touch();
		score.count(coins.count);
		practise(left, right, jump, run, up || enter, down);
		cause = null;
		for (what in world.heard)
		{
			if (what == 'spiked' || what == 'crushed' || what == 'grabbed' || what == 'burnt' || what == 'beaten') cause = what;
			react(what, speedY);
		}
		event?.follow();
		duel?.follow();
		scrape();
		watch(before);
		stamps();
		ticktock();
		if (world.state.fly == PlatformWorld.FLY_WARN) PlatformSounds.play('feather_warn', 0.6);
		if (world.state.air == 0) underfoot = surface();
		steps((right ? 1 : 0) - (left ? 1 : 0), speedX);
		if (world.state.dead) fall();
		else if (world.file.scene != null && !sceneSeen && !locked && world.state.air == 0 && world.state.x / 256 >= world.file.scene * TILE) meetRaymond();
		else if (race != null && !locked && race.reached())
		{
			world.state.won = false; // la meta no era esa
			race.meet();
		}
		else if (world.state.won) win();
	}

	/** Resbalando por una pared: el roce y un poco de polvo donde la toca. */
	function scrape()
	{
		sliding = world.heard.indexOf('slide') > -1 && !world.state.dead;
		sounds.rubbing(sliding);
		if (sliding && world.state.frame % 5 == 0) fx.dust(feetX() + world.state.wall * 6, feetY() - 5, 1, DUSTS.get(sounds.ground), 14);
	}

	/** Si en este paso resbala por una pared: se le ve apoyado en ella. */
	var sliding:Bool = false;

	// ------------------------------------------------------------------ lo que se oye y se ve al pasar cosas
	/** Lo que pisa: cambia el sonido y el color del polvo. */
	function surface():String
	{
		var s:PlatformState0 = world.state;
		if (s.ride > -1)
			return switch (world.file.things[s.ride].kind)
			{
				case 'log': 'walkway';
				case 'crumble': 'stone';
				case 'bridge': 'wood';
				case 'zip' | 'mover': 'metal';
				case 'fall': sounds.ground;
				case 'cloud' | 'puff': 'soft';
				case 'gate': 'stone';
				case 'lock': 'wood';
				default: sounds.plank;
			}
		var row:Int = Std.int((s.y / 256 + PlatformWorld.HEIGHT) / TILE);
		for (side in [PlatformWorld.WIDTH / 2, 1.0, PlatformWorld.WIDTH - 1.0])
		{
			var char:String = world.at(Std.int((s.x / 256 + side) / TILE), row);
			if (char == '#') return sounds.ground;
			if (char == '=') return sounds.plank;
			if (char == '^' || char == '<' || char == '>') return 'metal';
			if (char == '1' || char == '2') return 'dream';
			if (PlatformWorld.colorOf(char) != null) return 'stone';
		}
		return sounds.ground;
	}

	inline function feetX():Float
		return world.state.x / 256 + PlatformWorld.WIDTH / 2 + glideX;

	inline function feetY():Float
		return world.state.y / 256 + PlatformWorld.HEIGHT + glideY;

	function react(what:String, speedY:Int)
	{
		var s:PlatformState0 = world.state;
		var x:Float = feetX(), y:Float = feetY();
		switch (what)
		{
			case 'jump':
				PlatformSounds.play('jump', 0.6);
				fx.dust(x, y, 5, DUSTS.get(underfoot));
			case 'air':
				PlatformSounds.play('air', 0.6);
				fx.burst(x, y - 8, 0xFF9CFFB0, 10, 55);
			case 'land':
				var hard:Bool = speedY > 700;
				var floor:String = surface();
				sounds.land(floor, hard);
				fx.dust(x, y, hard ? 10 : 4, DUSTS.get(floor), hard ? 46 : 24);
				give(s);
			case 'spring':
				PlatformSounds.play('spring', 0.7);
				for (spring in springs)
					if (Math.abs((spring.x + 0.5) * TILE - x) < TILE && Math.abs(spring.y * TILE - y) < TILE * 2) spring.time = 0.18;
				fx.dust(x, y, 6, 0xFFFFFFFF, 40);
			case 'kickleft' | 'kickright': // salta desde la pared de ese lado, mirando ya hacia donde va
				var way:Int = what == 'kickleft' ? 1 : -1;
				facing = way > 0;
				// se tiene que distinguir del salto del suelo: mas agudo, con la patada y lo que suena esa pared
				FlxG.sound.play(Paths.sound('platform/jump'), 0.5).pitch = 1.22;
				PlatformSounds.play(what == 'kickleft' ? 'walljump_left' : 'walljump_right', 1);
				sounds.land(sounds.ground, true);
				fx.dust(x - way * 6, y - 8, 7, DUSTS.get(sounds.ground), 40);
			case 'wall':
				PlatformSounds.play('wallspring', 0.7);
				facing = s.vx > 0;
				for (wall in walls)
					if (Math.abs((wall.x + 0.5) * TILE - x) < TILE * 2 && Math.abs((wall.y + 0.5) * TILE - (y - 10)) < TILE * 1.5) wall.spr.animation.play('push', true);
				fx.dust(x + (facing ? -5 : 5), y - 8, 6, 0xFFFFFFFF, 34);
			case 'crumble':
				PlatformSounds.play('crack', 0.35);
				if (s.ride > -1) fx.debris(placed[s.ride][0], placed[s.ride][1] + 4, world.file.things[s.ride].w * TILE, DUSTS.get('stone'), 5);
			case 'fall':
				PlatformSounds.play('fall_shake', 0.6);
				if (s.ride > -1) fx.debris(placed[s.ride][0], placed[s.ride][1] + 2, world.file.things[s.ride].w * TILE, DUSTS.get(sounds.ground), 10);
			case 'zip':
				PlatformSounds.play('zip_go', 0.6);
			case 'launched': // saltar con el impulso de un bloque en marcha: el salto de siempre, y encima el de Celeste para esto
				PlatformSounds.play('launched', 0.75);
				fx.burst(x, y - 10, 0xFFD8F0FF, 12, 90);
				shake(0.003, 0.1);
				rush = 0.55;
			case 'thud':
				PlatformSounds.play('fall_hit', 0.6);
				shake(0.004, 0.12);
			case 'bump':
				PlatformSounds.play('bump', 0.4);
				var head:Float = s.y / 256;
				for (block in blocks)
					if (world.solid.contains(block.color) && Math.abs(block.y + TILE - head) < 3 && block.x < x + 6 && block.x + TILE > x - 6) block.bump = 0.14;
				fx.debris(x - 4, head, 8, 0xFFFFFFFF, 3);
			case 'crystal':
				PlatformSounds.play('crystal', 0.65);
				fx.burst(x, y - 10, 0xFF9CFFB0, 12, 70);
				shake(0.003, 0.1);
			case 'bubble':
				PlatformSounds.play('bubble_in', 0.7);
				things[s.bubble].animation.play('in');
			case 'launch':
				PlatformSounds.play('bubble_out', 0.7);
				for (i => thing in world.file.things)
					if (thing.kind == 'bubble' && s.memory[i] == 2) things[i].animation.play('pop', true);
				if (s.vx != 0) facing = s.vx > 0;
				fx.burst(x, y - 10, 0xFF70F0D0, 14, 80);
			case 'switch':
				if (!world.racing && nearCassette()) PlatformSounds.play('cassette', 0.55);
			case 'boost' | 'boostpink':
				PlatformSounds.play(what == 'boost' ? 'boost' : 'boost_pink', 0.7);
				fx.dust(x, y, 8, what == 'boost' ? 0xFFD8F0FF : 0xFFFFC8E8, 40);
			case 'cloud':
				sounds.land('soft', false);
			case 'gone':
				fx.dust(x, y, 8, 0xFFFFB0E0, 30);
			case 'feather':
				PlatformSounds.play('feather', 0.7);
				fx.burst(x, y - 10, GOLD, 8, 45);
			case 'feather_more':
				PlatformSounds.play('feather_more', 0.7);
				fx.burst(x, y - 10, GOLD, 8, 45);
			case 'fly_go':
				fx.burst(x, y - 10, GOLD, 12, 80);
				shake(0.003, 0.1);
			case 'landed_fly':
				PlatformSounds.play('feather_end', 0.6);
				fx.burst(x, y - 10, GOLD, 6, 40);
			case 'key':
				PlatformSounds.play('key', 0.7);
				carried.setPosition(x - 8, y - 24);
				fx.burst(x, y - 10, 0xFFFFE060, 10, 50);
			case 'unlock':
				PlatformSounds.play('unlock', 0.7);
				keyFrom = [carried.x, carried.y];
			case 'touch':
				PlatformSounds.play('touch', 0.7);
				fx.burst(x, y - 10, 0xFF60F0A0, 10, 55);
			case 'open':
				PlatformSounds.play('touch_last', 0.6);
				PlatformSounds.play('gate', 0.7);
				shake(0.004, 0.25);
			case 'move':
				PlatformSounds.play('mover', 0.6);
			case 'broke':
				PlatformSounds.play('mover_break', 0.6);
				for (i => thing in world.file.things)
					if (thing.kind == 'mover' && s.memory[i] == PlatformWorld.BROKEN)
						fx.debris(placedBefore[i][0], placedBefore[i][1] + 8, thing.w * TILE, 0xFF8878C8, 12);
				shake(0.004, 0.12);
			case 'sprout':
				PlatformSounds.play('creep_out', 0.6);
			case 'grabbed':
				PlatformSounds.play('creep_grab', 0.7);
			case 'check':
				PlatformSounds.play('check', 0.6);
				coins.save();
				if (flags[s.check] != null) flags[s.check].animation.play('wave');
				for (color in [0xFFFF6070, 0xFFFFE060, 0xFF60D0FF]) fx.burst(x, y - 22, color, 7, 60);
			default:
		}
	}

	/** Las tablas y las piezas ceden un pelo al caer encima. */
	function give(s:PlatformState0)
	{
		if (s.ride > -1)
		{
			var kind:String = world.file.things[s.ride].kind;
			if (kind != 'cloud' && kind != 'puff') sinks[s.ride] = 1; // las nubes ya se hunden solas
			return;
		}
		var row:Int = Std.int((s.y / 256 + PlatformWorld.HEIGHT) / TILE), column:Int = Std.int(feetX() / TILE);
		for (one in planks)
			if (one.y == row && column >= one.x && column < one.x + one.wide) one.sink = 1;
	}

	/** Lo que cambia solo con el tiempo: los bloques que arrancan, lo que vuelve a salir. */
	function watch(before:Array<Int>)
	{
		var s:PlatformState0 = world.state;
		for (i => thing in world.file.things)
		{
			var was:Int = before[i], now:Int = s.memory[i];
			if (was == now) continue;
			var seen:Bool = placed[i][0] + thing.w * TILE > viewX - 40 && placed[i][0] < viewX + VIEW_W + 40;
			switch (thing.kind)
			{
				case 'zip':
					var a:Float = PlatformWorld.zipped(was), b:Float = PlatformWorld.zipped(now);
					if (a < 1 && b >= 1)
					{
						if (seen && world.leads(i)) PlatformSounds.play('zip_hit', 0.6); // varios pegados son un solo bloque: un solo golpe
						shake(0.004, 0.12);
						sinks[i] = 1;
					}
					else if (a >= 1 && b < 1 && seen && world.leads(i)) PlatformSounds.play('zip_back', 0.4);
				case 'crystal':
					if (now == 0 && seen)
					{
						PlatformSounds.play('crystal_back', 0.45);
						fx.burst((thing.x + 0.5) * TILE, (thing.y + 0.5) * TILE, 0xFF9CFFB0, 8, 35);
					}
				case 'bubble':
					if (now == 0 && seen)
					{
						PlatformSounds.play('bubble_back', 0.45);
						things[i].animation.play('idle');
					}
				case 'puff':
					if (now == 0 && seen) PlatformSounds.play('cloud_back', 0.35);
				case 'feather':
					if (now == 0 && seen) PlatformSounds.play('feather_back', 0.45);
				case 'mover':
					if (now == 0 && was >= PlatformWorld.BROKEN && seen) PlatformSounds.play('mover_back', 0.45);
				case 'gate':
					if (now >= PlatformWorld.GATE_OPEN && was < PlatformWorld.GATE_OPEN) PlatformSounds.play('gate_end', 0.6);
				case 'bridge':
					if (seen && now < PlatformWorld.OVER && PlatformWorld.planksLeft(thing, was) != PlatformWorld.planksLeft(thing, now)) PlatformSounds.play('crack', 0.3);
				case 'creep':
					if (was == 0 && now == 1) PlatformSounds.play('creep_wake', 0.35);
				default:
			}
		}
	}

	/** Los pilares y los bloques con cara, si se ven: avisan antes de salir y golpean al llegar. */
	function stamps()
		for (i => thing in world.file.things)
		{
			if (thing.kind != 'skewer' && thing.kind != 'press') continue;
			var t:Int = world.trapClock(thing, world.state, world.state.frame);
			if (t != 1 && t != PlatformWorld.STAMP_WARN + PlatformWorld.STAMP_GO) continue;
			var wide:Float = thing.w * TILE, high:Float = (thing.h ?? 1) * TILE;
			var x:Float = placed[i][0], y:Float = placed[i][1];
			if (x + wide < viewX - 20 || x > viewX + VIEW_W + 20 || y + high < viewY - 20 || y > viewY + VIEW_H + 20) continue;
			if (t == 1)
			{
				PlatformSounds.play(thing.kind == 'press' ? 'press_go' : 'fall_shake', 0.4);
				continue;
			}
			PlatformSounds.play(thing.kind == 'press' ? 'press_hit' : 'crack', 0.55);
			shake(0.005, 0.14);
			if ((thing.dy ?? 0) > 0) fx.dust(x + wide / 2, y + high, 10, DUSTS.get(sounds.ground), 60);
		}

	/** Los pasos al andar y el polvo al patinar. `wish`: hacia donde se pulsa. */
	function steps(wish:Int, speedX:Int)
	{
		var s:PlatformState0 = world.state;
		if (s.air != 0 || locked)
		{
			stride = 16; // al volver al suelo, el siguiente paso suena pronto
			return;
		}
		var fast:Bool = Math.abs(s.vx) > 460;
		if (Math.abs(s.vx) < 60)
		{
			stride = 16;
			return;
		}
		if (wish != 0 && wish * speedX < 0 && Math.abs(speedX) > 200)
		{
			slip(speedX);
			return;
		}
		stride += Math.abs(s.vx) / 256;
		if (stride < (fast ? 26 : 21)) return;
		stride = 0;
		var floor:String = surface();
		sounds.step(floor, fast ? 0.34 : 0.24);
		if (fast) fx.dust(feetX() - (facing ? 5 : -5), feetY(), 1, DUSTS.get(floor), 16);
	}

	/** El derrape: su cuadro y el polvo delante de los pies. */
	function slip(speedX:Int)
	{
		braking = BRAKING;
		if (skid > 0) return;
		fx.dust(feetX() + (speedX > 0 ? 5 : -5), feetY(), 3, DUSTS.get(surface()), 30);
		skid = 0.07;
	}

	/** Una escena lo para en seco: derrapa mientras le quede velocidad. */
	function brake()
	{
		if (world.state.air == 0 && Math.abs(world.state.vx) > 60) slip(world.state.vx);
	}

	/** Lo que se mueve por fotograma y no por paso: rebotes, hierba, viento. */
	function animate(elapsed:Float)
	{
		race?.animate(elapsed);
		event?.animate(elapsed);
		skid -= elapsed;
		braking = world.state.air > 0 ? 0 : braking - elapsed;
		for (block in blocks) block.bump = Math.max(0, block.bump - elapsed);
		for (i in 0...sinks.length) sinks[i] *= Math.max(0, 1 - elapsed * 9);
		for (one in planks) one.sink *= Math.max(0, 1 - elapsed * 9);
		for (spring in springs)
		{
			spring.time -= elapsed;
			spring.spr.animation.play(spring.time > 0 ? 'push' : 'rest');
		}
		for (wall in walls)
			if (wall.spr.animation.curAnim != null && wall.spr.animation.curAnim.name == 'push' && wall.spr.animation.curAnim.finished) wall.spr.animation.play('rest');
		for (cog in cogs) cog.angle += elapsed * 40;
		decor.sway(elapsed, feetX(), feetY());
		coins.animate(elapsed);
		blow(elapsed);
	}

	/** Las rayas de aire de las corrientes que soplan y se ven. */
	function blow(elapsed:Float)
	{
		if (world.file.winds == null) return;
		gustClock -= elapsed;
		if (gustClock > 0) return;
		gustClock = 0.04;
		for (wind in world.file.winds)
		{
			if (!PlatformWorld.blowing(wind, world.state.frame)) continue;
			var left:Float = Math.max(wind.x * TILE, viewX - 20), right:Float = Math.min((wind.x + wind.w) * TILE, viewX + VIEW_W + 20);
			var top:Float = Math.max(wind.y * TILE, viewY - 10), low:Float = Math.min((wind.y + wind.h) * TILE, viewY + VIEW_H + 10);
			if (right <= left || low <= top) continue;
			fx.gust(FlxG.random.float(left, right), FlxG.random.float(top, low), wind.vx / 256 * 240, wind.vy / 256 * 240);
		}
	}

	#if debug
	/** -platform-speed <n>: n veces mas rapido, para las pruebas con -platform-demo. */
	var speed:Float = Sys.args().contains('-platform-speed') ? Std.parseFloat(Sys.args()[Sys.args().indexOf('-platform-speed') + 1]) : 1;
	#end

	var demo:{hold:Int, acts:Array<Int>} = null;
	#if debug var raceDemo:{hold:Int, acts:Array<Int>} = null; #end
	/** Los pasos que lleva jugando solo: en la escena de Raymond el mundo sigue y la solucion no. */
	var demoAt:Int = 0;
	/** Lo que lleva entera una frase en pantalla, jugando solo. */
	var read:Float = 0;

	/** Por un precipicio, las bolas de la muerte. De un golpe (pinchos, aplastado, tentaculos), antes salta hacia atras en blanco, como en Celeste. Y vuelta al ultimo punto. */
	function fall()
	{
		if (falling) return;
		falling = locked = true;
		sliding = false;
		sounds.rubbing(false);
		falls++;
		learning?.fell();
		#if debug backend.SelfShots.note('NIVEL $level: ${cause ?? 'se cae'} en la columna ${Std.int(world.state.x / 256 / TILE)}, paso ${world.state.frame}'); #end
		if (cause != null)
		{
			recentreBF();
			pose = 'oh';
			PlatformSounds.play('hurt', 0.7);
			shake(0.006, 0.12);
			var way:Float = world.state.vx > 40 ? -1 : world.state.vx < -40 ? 1 : 0;
			FlxTween.num(0, 1, RECOIL, {ease: FlxEase.quadOut, onComplete: _ -> burst()}, function(k:Float)
			{
				knockX = way * 14 * k;
				knockY = cause == 'crushed' ? 0 : -12 * k;
				paintWhite(k < 0.3 || Std.int(k * 9) % 2 == 0);
			});
			return;
		}
		burst();
	}

	/** Un color encima, de 0 (el suyo) a 1 (solo ese). */
	static function tinge(spr:FlxSprite, color:FlxColor, much:Float)
	{
		var t = spr.colorTransform;
		t.redMultiplier = spr.color.redFloat * (1 - much);
		t.greenMultiplier = spr.color.greenFloat * (1 - much);
		t.blueMultiplier = spr.color.blueFloat * (1 - much);
		t.redOffset = color.red * much;
		t.greenOffset = color.green * much;
		t.blueOffset = color.blue * much;
	}

	/** BF entero en blanco, o de sus colores. */
	function paintWhite(on:Bool)
		bf.colorTransform.redOffset = bf.colorTransform.greenOffset = bf.colorTransform.blueOffset = on ? 255 : 0;

	function burst()
	{
		var x:Float = feetX() + knockX, y:Float = Math.min(feetY() - 10 + knockY, viewY + VIEW_H - 6);
		PlatformSounds.play('death', 0.6); // tambien al caerse (el, 26/12/2026: la tuberia de SMW ya no le gusta)
		if (world.file.front != '' && world.state.y / 256 > world.lines * TILE)
		{
			PlatformSounds.play('splash', 0.6);
			fx.splash(x, world.lines * TILE - 18, world.file.front == 'lava' ? 0xFFFF9030 : world.file.front == 'swamp' ? 0xFF98B850
				: world.file.front == 'clouds' ? 0xFFFFFFFF : 0xFFB0E0FF);
		}
		fx.death(x, y, HAIR);
		bf.visible = false;
		new FlxTimer().start(0.16, function(_)
		{
			FlxTween.tween(veil, {alpha: 1}, 0.24, {startDelay: 0.1, onComplete: _ -> comeBack()});
		});
	}

	/** Con la pantalla en negro: de pie en el ultimo sitio al que se vuelve (al caer, o al perder la carrera). */
	function comeBack()
	{
		// en la carrera, con un punto de control ya tocado y ella sin llegar, se vuelve a el y la carrera sigue: caerse cuesta tiempo (el, 28/12/2026: morir devuelve cerca)
		var carryOn:Bool = world.racing && race != null && race.on && world.raceChecked();
		if (world.racing && !carryOn) world.raceAgain();
		else world.restart();
		if (carryOn) race.pace();
		facing = true;
		pose = cause = null;
		knockX = knockY = rush = 0;
		paintWhite(false);
		ducking = false;
		recentre();
		coins.back();
		score.count(coins.count);
		if (!carryOn) race?.reset();
		event?.reset();
		duel?.reset();
		if (world.racing && !carryOn) startLap();
		bf.visible = true;
		draw0();
		look();
		falling = locked = false;
		PlatformSounds.play('revive', 0.5);
		fx.death(feetX(), feetY() - 10, HAIR, true);
		FlxTween.tween(veil, {alpha: 0}, 0.25);
		// lo que no se puede cruzar todavia, dicho sin rodeos: se puede volver mas tarde
		if (falls > 1 && level == 'cataclysm' && !world.solid.contains('black')) tell(backend.GameLines.at('platform_black'), 5);
	}

	/** Jugando solo, la carrera tiene su propia solucion (`<nivel>_carrera`), desde el principio cada vez que se sale. */
	function startLap()
	{
		#if debug
		if (demo == null) return;
		demoAt = 0;
		if (raceDemo == null)
		{
			var at:Int = Sys.args().indexOf('-platform-demo');
			var file:String = at > -1 ? StringTools.replace(Sys.args()[at + 1], '.json', '_carrera.json') : null;
			raceDemo = file == null ? backend.BetaTester.solution(level + '_carrera') : sys.FileSystem.exists(file) ? haxe.Json.parse(sys.io.File.getContent(file)) : null;
			demo = raceDemo ?? demo;
		}
		#end
	}

	function win()
	{
		if (race != null && race.on) PlatformLevels.bump('mari_lost'); // MariSAD lleva la cuenta
		#if debug
		backend.SelfShots.note('NIVEL $level: pasado en el paso ${world.state.frame}, con $falls caidas');
		PlatformRecorder.wrap(info != null ? 6 : 1); // la puerta funde a negro y se va al mapa
		#end
		if (info != null) press();
		else enterDoor();
	}

	// ------------------------------------------------------------------ dibujarlo
	static inline function fine(at:Float):Float
		return Math.round(at * ZOOM) / ZOOM;

	function draw0()
	{
		var k:Float = Math.min(1, clock / STEP);
		var s:PlatformState0 = world.state;
		var x:Float = FlxMath.lerp(lastX, s.x, k) / 256 + FlxMath.lerp(lastGlideX, glideX, k) + PlatformWorld.WIDTH / 2;
		var y:Float = FlxMath.lerp(lastY, s.y, k) / 256 + FlxMath.lerp(lastGlideY, glideY, k) + PlatformWorld.HEIGHT;
		if (pose == null)
		{
			var fast:Bool = Math.abs(s.vx) > 640; // los brazos abiertos, como en SMW, solo a toda carrera
			var name:String = s.fly > 0 ? 'leap' : sliding ? 'fall' : s.air > 0 ? (fast ? 'leap' : s.vy < 0 ? 'jump' : 'fall') : ducking ? 'duck' : braking > 0 ? 'skid'
				: Math.abs(s.vx) > 20 ? (fast ? 'run' : 'walk') : 'idle';
			if (bf.animation.name != name) bf.animation.play(name);
			if (name == 'walk') bf.animation.curAnim.frameRate = 6 + Math.abs(s.vx) / 40; // las piernas, segun lo que corre
		}
		else bf.animation.play(pose);
		bf.flipX = sliding ? s.wall > 0 : !facing; // en la pared mira hacia fuera, con la mano apoyada en ella
		drawX = fine(x);
		drawY = fine(y);
		feetNow = y;
		bf.setPosition(drawX - fine(bf.frameWidth / 2) + fine(knockX), drawY - bf.frameHeight + fine(knockY));
		rim.visible = s.extra && !falling; // con un salto en el aire guardado
		if (rim.visible) rim.beat(time);
		if (rush > 0 && menu == null)
		{
			rush = s.air == 0 ? 0 : rush - FlxG.elapsed;
			if ((sparkle += FlxG.elapsed) > 0.02)
			{
				sparkle = 0;
				fx.trail(x, y - 10, -s.vx / 256 * 60, -s.vy / 256 * 60, FlxG.random.bool(40) ? 0xFFFFFFFF : 0xFFB8E0FF);
			}
		}
		carried.visible = !locked && world.keysHeld(s) > 0;
		if (carried.visible)
		{
			// detras de la cabeza, a rastras
			var toX:Float = x + (facing ? -20 : 4), toY:Float = y - 28 + Math.sin(time * 4) * 2;
			carried.setPosition(carried.x + (toX - carried.x) * 0.15, carried.y + (toY - carried.y) * 0.15);
		}
		drawCassettes();
		if (!locked) bf.visible = s.bubble < 0;
		drawBall(s, x, y - PlatformWorld.HEIGHT / 2);

		race?.draw(k);
		event?.draw(k);
		duel?.draw(k);
		for (i => spr in things) drawThing(i, spr, k);
		for (block in blocks) block.spr.y = block.y - fine(Math.sin(Math.PI * block.bump / 0.14) * 4);
		for (one in planks) one.spr.y = one.y * TILE + fine(one.sink * 2);
		if (doorMark != null)
		{
			var near:Bool = !locked && world.atDoor();
			doorMark.visible = near;
			doorMark.setPosition(door.x + door.width / 2 - 4, door.y - 11 + fine(Math.sin(time * 5) * 1.5));
		}
	}

	/**
	 * Volando, como Madeline (sprites, tiempos y colores de Celeste): BF se queda en el aire, se encoge y se va volviendo dorado, es un instante una bola
	 * blanca y sale siendo una dorada, con el pelo a rastras. Al acabarse parpadea con su color de pelo.
	 */
	function drawBall(s:PlatformState0, x:Float, y:Float)
	{
		var flying:Bool = s.fly > 0 && !falling;
		var steps:Int = PlatformWorld.FLY + PlatformWorld.MORPH - s.fly;
		var body:Bool = flying && steps < 16, tailed:Bool = flying && s.fly <= PlatformWorld.FLY;
		if (body)
		{
			bf.animation.play(['jump', 'jump', 'front', 'duck'][Std.int(steps / 4)]);
			tinge(bf, GOLD, Std.int(steps / 4) / 4);
		}
		else if (!falling) tinge(bf, GOLD, 0);
		if (flying) bf.visible = body;
		for (list in [ballEdge, ballFill]) for (spr in list) spr.visible = tailed;
		ballCore.visible = flying && !body;
		halo.visible = flying;
		if (!flying) return;

		halo.alpha = Math.min(0.5, steps / 60);
		halo.setPosition(fine(x - halo.frameWidth / 2), fine(y - halo.frameHeight / 2));
		var headX:Float = fine(x - ballCore.frameWidth / 2), headY:Float = fine(y - ballCore.frameHeight / 2);
		ballCore.setPosition(headX, headY);
		if (!tailed)
		{
			ballCore.color = FlxColor.WHITE;
			tail = [for (k in 0...LOCKS.length) [x, y]];
			return;
		}
		var tint:FlxColor = s.fly > 30 || Std.int(s.fly / 3) % 2 == 0 ? GOLD : HAIR;
		ballCore.color = tint;
		ballEdge[LOCKS.length].setPosition(headX - 1, headY - 1);

		// cada circulo va hacia un poco mas abajo del anterior, los de la punta mas despacio, y ninguno se queda a mas de tres pixeles. Sin pulsar nada, la cola se
		// recoge y cuelga, corta, detras de el: estirada parecia que iba a algun sitio (el usuario, 27/12/2026)
		var aiming:Bool = false;
		for (name in ['pf_left', 'pf_right', 'pf_up', 'pf_down']) if (pushed.contains(name)) aiming = true;
		if (menu == null) loose = FlxMath.lerp(aiming ? 0 : 1, loose, Math.exp(-FlxG.elapsed * 10));
		tail[0] = [x, y];
		for (k in 1...tail.length)
		{
			var toX:Float = tail[k - 1][0] + (facing ? -0.5 : 0.5), toY:Float = tail[k - 1][1] + 2;
			var go:Float = menu != null ? 0 : (1 - k / LOCKS.length * 0.5) * 64 * FlxG.elapsed;
			var dx:Float = toX - tail[k][0], dy:Float = toY - tail[k][1], far:Float = Math.sqrt(dx * dx + dy * dy);
			if (far > 0) tail[k] = far <= go ? [toX, toY] : [tail[k][0] + dx * go / far, tail[k][1] + dy * go / far];
			dx = tail[k][0] - tail[k - 1][0];
			dy = tail[k][1] - tail[k - 1][1];
			far = Math.sqrt(dx * dx + dy * dy);
			if (far > LOCK_GAP) tail[k] = [tail[k - 1][0] + dx * LOCK_GAP / far, tail[k - 1][1] + dy * LOCK_GAP / far];
		}
		for (k in 0...LOCKS.length)
		{
			// en pixeles enteros desde la cabeza: la misma rejilla que la bola
			var atX:Float = headX + Math.round(FlxMath.lerp(tail[k][0] - x, (facing ? -0.7 : 0.7) * k, loose) + (ballCore.frameWidth - LOCKS[k]) / 2);
			var atY:Float = headY + Math.round(FlxMath.lerp(tail[k][1] - y, 1.6 * k, loose) + (ballCore.frameHeight - LOCKS[k]) / 2);
			ballFill[k].color = tint;
			ballFill[k].setPosition(atX, atY);
			ballEdge[k].setPosition(atX - 1, atY - 1);
		}
		if (menu == null && (sparkle += FlxG.elapsed) > 0.03)
		{
			sparkle = 0;
			fx.trail(x, y, -s.vx / 256 * 60, -s.vy / 256 * 60, FlxG.random.bool(30) ? 0xFFFFF4C0 : GOLD);
		}
	}

	/** El que esta puesto, lleno; el otro, hueco y apagado. En el ultimo pulso parpadean: el que se va y el que va a salir. */
	function drawCassettes()
	{
		if (cassettes.length < 1) return;
		var beats:Float = world.state.clock * world.file.tempo / 3600;
		var last:Bool = beats % PlatformWorld.BEATS >= PlatformWorld.BEATS - 1;
		var blink:Bool = Std.int(beats * 6) % 2 == 0;
		for (one in cassettes)
		{
			var on:Bool = world.cassetteOn(one.char, world.state.clock);
			one.full.visible = on;
			one.hollow.visible = !on;
			one.full.alpha = last && blink ? 0.6 : 1;
			one.hollow.alpha = last ? (blink ? 1 : 0.7) : 0.7;
		}
	}

	function drawThing(i:Int, spr:FlxSprite, k:Float)
	{
		var s:PlatformState0 = world.state;
		var thing:PlatformThing = world.file.things[i];
		var now:Array<Float> = placed[i], was:Array<Float> = placedBefore[i];
		var jumped:Bool = thing.kind != 'zip' && Math.abs(now[0] - was[0]) + Math.abs(now[1] - was[1]) > 8; // ha vuelto a su sitio: sin pasearse por medio (un zip va asi de rapido)
		var x:Float = jumped ? now[0] : FlxMath.lerp(was[0], now[0], k), y:Float = jumped ? now[1] : FlxMath.lerp(was[1], now[1], k);
		y += sinks[i] * 2;
		var used:Int = s.memory[i];
		spr.visible = true;
		spr.alpha = 1;
		switch (thing.kind)
		{
			case 'crumble':
				if (used > 0 && used < PlatformWorld.HOLD) x += used % 4 < 2 ? -1 : 1;
				else if (used >= PlatformWorld.HOLD)
				{
					var down:Float = used - PlatformWorld.HOLD;
					y += down * down * 0.12;
					if (used > PlatformWorld.HOLD + PlatformWorld.BACK - 24) y = now[1]; // vuelve a salir, a parpadeos
				}
				spr.alpha = used > PlatformWorld.HOLD + PlatformWorld.BACK - 24 && used % 6 < 3 ? 0.2 : 1;
			case 'fall':
				if (used > 0 && used < PlatformWorld.SHAKE) x += used % 4 < 2 ? -1 : 1;
				else if (!world.standable(i, s.frame, s.memory))
				{
					// caido; antes de volver se ve donde va a salir
					var back:Int = PlatformWorld.FALL_BACK - used;
					spr.visible = back < 30;
					if (spr.visible)
					{
						y = thing.y * TILE;
						spr.alpha = back % 6 < 3 ? 0.15 : 0.45;
					}
				}
			case 'zip':
				if (used > 0 && used < PlatformWorld.ZIP_WAIT) x += used % 4 < 2 ? -1 : 1;
			case 'crystal':
				if (used > 0)
				{
					if (spr.animation.name != 'out') spr.animation.play('out');
					spr.alpha = 0.55;
				}
				else if (spr.animation.name != 'idle') spr.animation.play('idle');
				x = thing.x * TILE;
				y = thing.y * TILE + (used > 0 ? 0 : Math.sin(time * 3 + thing.x) * 1.5);
			case 'bubble':
				x = thing.x * TILE - 8;
				y = thing.y * TILE - 8 + (used > 0 ? 0 : Math.sin(time * 2 + thing.x) * 1.5);
				if (used > 1 && (spr.animation.name != 'pop' || spr.animation.curAnim.finished))
				{
					if (spr.animation.name != 'out') spr.animation.play('out');
					spr.alpha = 0.45;
				}
				else if (used == 0 && spr.animation.name != 'idle') spr.animation.play('idle');
			case 'cloud':
				x -= 8;
				y -= 5;
			case 'puff':
				x -= 8;
				y -= 5;
				var back:Int = PlatformWorld.PUFF_HOLD + PlatformWorld.PUFF_BACK - used;
				if (used < PlatformWorld.PUFF_HOLD)
				{
					if (spr.animation.name != 'still') spr.animation.play('still');
					if (used > PlatformWorld.PUFF_HOLD - 12) spr.alpha = used % 6 < 3 ? 0.6 : 1;
				}
				else if (back < 30) // vuelve a salir, a parpadeos
				{
					if (spr.animation.name != 'still') spr.animation.play('still');
					spr.alpha = back % 6 < 3 ? 0.2 : 0.5;
				}
				else
				{
					if (spr.animation.name != 'gone') spr.animation.play('gone');
					spr.visible = !spr.animation.curAnim.finished;
				}
			case 'creep':
				y -= 2;
				if (used == 1) spr.alpha = 0.6 + 0.4 * Math.abs(Math.sin(time * 9));
				for (one in extras.get(i))
				{
					one.visible = used == 2;
					if (!one.visible) one.ID = 0;
					else if (one.ID < 14) // salen de golpe, de abajo arriba
					{
						one.ID = Std.int(Math.min(14, one.ID + 2));
						one.clipRect = FlxRect.get(0, 0, one.frameWidth, one.ID);
						one.y = thing.y * TILE + 2 - one.ID;
					}
				}
			case 'feather':
				x = thing.x * TILE - 8;
				y = thing.y * TILE - 8 + (used > 0 ? 0 : Math.sin(time * 2.5 + thing.x) * 2);
				var want:String = used > 0 ? 'out' : 'idle';
				if (spr.animation.name != want) spr.animation.play(want);
				if (used > 0) spr.alpha = 0.5;
			case 'key':
				spr.visible = used == 0;
				y += Math.sin(time * 3 + thing.x) * 1.5;
			case 'lock': // el lienzo de la puerta es de 96x64, con la puerta en el medio
				x -= 32;
				y -= 16;
				if (used <= LOCK_KEY)
				{
					if (spr.animation.name != 'shut') spr.animation.play('shut');
					if (used > 0 && !locked && s.aux[i] == 0) // la que abre MariSAD, con la suya (PlatformRace)
					{
						var go:Float = FlxEase.quadIn(used / LOCK_KEY);
						carried.visible = true;
						carried.setPosition(fine(FlxMath.lerp(keyFrom[0], x + 48 - carried.frameWidth / 2, go)), fine(FlxMath.lerp(keyFrom[1], y + 32 - carried.frameHeight / 2, go)));
					}
				}
				else
				{
					if (spr.animation.name != 'open')
					{
						spr.animation.play('open');
						if (used < PlatformWorld.LOCK_OPEN) new FlxTimer().start(11 / 30, _ -> shake(0.004, 0.15));
					}
					if (used >= PlatformWorld.LOCK_OPEN) spr.alpha = FlxMath.bound(spr.alpha - 0.08, 0, 1);
					spr.visible = used < PlatformWorld.LOCK_OPEN || !spr.animation.curAnim.finished;
				}
			case 'bridge':
				spr.visible = false;
				for (j => board in extras.get(i))
				{
					var gone:Float = (used - (thing.w - j / 2) * PlatformWorld.PLANK) / 60; // desde que se solto, en segundos
					board.visible = gone < 3;
					board.angle = gone > 0 ? (j % 2 == 0 ? -1 : 1) * gone * 260 : 0;
					board.setPosition(fine(x + j * 8), fine(y + (gone > 0 ? gone * gone * 330 : 0)));
				}
			case 'touch':
				x -= 2;
				y -= 2;
				var icon:FlxSprite = extras.get(i)[0];
				icon.animation.curAnim.frameRate = used > 0 ? 18 : 6;
				icon.color = used > 0 ? 0xFF60F0A0 : FlxColor.WHITE;
				spr.color = used > 0 ? 0xFFC0FFD8 : FlxColor.WHITE;
				icon.setPosition(fine(x + 10 - icon.frameWidth / 2), fine(y + 10 - icon.frameHeight / 2));
			case 'gate':
				if (used > 0 && used < 10) x += used % 4 < 2 ? -1 : 1;
				var icon:FlxSprite = extras.get(i)[0];
				icon.animation.curAnim.frameRate = used > 0 && used < PlatformWorld.GATE_OPEN ? 24 : used > 0 ? 0 : 5;
				icon.color = used > 0 ? 0xFF60F0A0 : 0xFF9070D0;
				icon.setPosition(fine(x + thing.w * TILE / 2 - 6), fine(y + (thing.h == null ? 1 : thing.h) * TILE / 2 - 6));
			case 'skewer' | 'press':
				var t:Int = world.trapClock(thing, s, s.frame);
				if (t > 0 && t < PlatformWorld.STAMP_WARN) x += t % 4 < 2 ? -1 : 1;
				if (thing.kind == 'skewer') // siempre entero desde donde sale: se ve lo que hay entre ahi y la punta (el usuario, 27/12/2026)
				{
					var gone:Float = Math.abs(y - thing.y * TILE);
					var seen:FlxRect = spr.clipRect ?? FlxRect.get();
					seen.set(0, 0, spr.frameWidth, Math.min(spr.frameHeight, Math.max(2, thing.h ?? 2) * TILE + gone));
					if ((thing.dy ?? 0) >= 0)
					{
						y = thing.y * TILE + seen.height - spr.frameHeight;
						seen.y = spr.frameHeight - seen.height;
					}
					spr.clipRect = seen;
				}
				if (thing.kind == 'press')
				{
					var icon:FlxSprite = extras.get(i)[0];
					icon.animation.play(t > 0 && t < PlatformWorld.STAMP_WARN + PlatformWorld.STAMP_GO + PlatformWorld.STAMP_STAY ? 'mad' : 'rest');
					icon.setPosition(fine(x + (thing.w * TILE - icon.frameWidth) / 2), fine(y + ((thing.h ?? 1) * TILE - icon.frameHeight) / 2));
				}
			case 'mover':
				if (used > 0 && used < PlatformWorld.BROKEN && used < 14) x += used % 4 < 2 ? -1 : 1;
				spr.visible = used < PlatformWorld.BROKEN || used > PlatformWorld.BROKEN + 125 && used % 6 < 3;
				if (used >= PlatformWorld.BROKEN)
				{
					x = thing.x * TILE;
					y = thing.y * TILE;
					spr.alpha = 0.45;
				}
				var icon:FlxSprite = extras.get(i)[0];
				icon.visible = spr.visible;
				icon.alpha = spr.alpha;
				icon.color = s.ride == i ? 0xFF90FFD0 : FlxColor.WHITE;
				// lo que pulsa el jugador y nada mas: mirando lo que se movia, parpadeaba (el usuario, 27/12/2026)
				var up:Bool = pushed.contains('pf_up'), down:Bool = pushed.contains('pf_down');
				var tilt:Float = s.ride != i || up == down ? 0 : down ? 30 : -30;
				icon.angle = thing.dx < 0 ? -tilt : tilt;
				icon.setPosition(fine(x + thing.w * TILE / 2 - 5), fine(y + 3));
			default:
		}
		spr.setPosition(fine(x), fine(y));
	}

	/** El temblor mueve la vista y no la pantalla, sin salirse del nivel: con el de flixel se veia una franja negra en los bordes. */
	function shake(force:Float, seconds:Float)
	{
		quake = force * FlxG.width;
		quakeLeft = seconds;
	}

	/** El resto de una division, siempre positivo: a la izquierda y por encima del nivel, la vista esta en negativo. */
	static inline function wrap(at:Float, size:Float):Float
		return at - Math.floor(at / size) * size;

	/** La camara, donde diga PlatformCamera entre los dos ultimos pasos, y el fondo detras. */
	function look()
	{
		var height:Float = world.lines * TILE;
		var k:Float = Math.min(1, clock / STEP);
		var x:Float = fine(FlxMath.lerp(lastCamX, lens.x, k)), y:Float = FlxMath.lerp(lastCamY, lens.y, k);
		// con BF, y no por su cuenta: si cada uno se redondeara por su lado, temblaria un pixel
		if (focus < 0) x = fine(lens.sideways(drawX - VIEW_W / 2, feetNow));
		y = focusFeet < 0 && !lens.pinned() ? drawY - fine(feetNow - y) : fine(y); // parada en un borde, el fondo no baila con BF
		if (watching != null)
		{
			x = fine(watching[0] - VIEW_W / 2);
			y = fine(watching[1] - VIEW_H / 2);
		}
		if (quakeLeft > 0)
		{
			quakeLeft -= FlxG.elapsed;
			x += fine(FlxG.random.float(-quake, quake));
			y += fine(FlxG.random.float(-quake, quake) * VIEW_H / VIEW_W);
		}
		viewX = x;
		viewY = y;
		cam.scroll.set(x - cam.viewMarginX, y - cam.viewMarginY);

		backdrop[0].setPosition(cam.viewMarginX - Std.int((backdrop[0].width - VIEW_W) / 2), cam.viewMarginY);
		for (i in 1...backdrop.length)
		{
			var piece:FlxSprite = backdrop[i];
			var shift:Float = fine(wrap(x * 0.25, piece.width));
			piece.x = x - shift + ((i - 1) % 2) * piece.width;
			if (backBoth) piece.y = y - fine(wrap(y * 0.25, piece.height)) + (i > 2 ? piece.height : 0);
			else piece.y = y + VIEW_H - piece.height + fine(Math.max(0, (height - VIEW_H - y) * 0.12)); // mas abajo del nivel, pegado al borde: sin hueco
		}
		if (front.length > 0)
		{
			var wide:Float = front[0].width;
			var start:Float = Math.floor(x / wide) * wide - fine((time * 9) % wide);
			for (i => spr in front) spr.setPosition(start + i * wide, height - spr.height + fine(Math.sin(time * 1.6) * 1.5));
			deep.setPosition(x - 4, front[0].y + front[0].height);
		}
		fx.follow(x, y);
		event?.drawFire(k);
	}

	// ------------------------------------------------------------------ el boton
	/** Se hunde, tiembla todo, los bloques de su color se llenan del boton hacia fuera y sale la carta dando vueltas. */
	function press()
	{
		locked = true;
		world.pressed = true;
		button.animation.play('pressed');
		world.state.y += TILE * 256;
		world.state.vx = world.state.vy = 0; // con carrerilla, al soltarlo se salia del boton
		recentreBF();
		var isNew:Bool = !free && OverworldState.pressSwitch(mapWorld, nodeId, info.id);
		FlxG.sound.play(Paths.sound('bad-day/smw_thud'));
		shake(0.012, 0.35);
		if (ClientPrefs.data.flashing) cam.flash(info.color, 0.5); // sin tenir las barras
		fx.burst(button.x + 16, button.y + 16, info.color, 22, 110);
		sounds.fade(0.4, 0.6);

		var mine = [for (block in blocks) if (block.color == info.id) block];
		var from:Float = button.x + 16;
		mine.sort((a, b) -> Std.int(Math.abs(a.x + 8 - from) - Math.abs(b.x + 8 - from)));
		var last:Float = 0;
		for (i => block in mine)
		{
			var wait:Float = 0.25 + Math.abs(block.x + 8 - from) / 16 * 0.07;
			new FlxTimer().start(wait, function(_)
			{
				block.spr.animation.play('solid');
				block.bump = 0.14;
				fx.burst(block.x + 8, block.y + 8, info.color, 4, 30);
			});
			if (wait - last > 0.05)
			{
				last = wait;
				new FlxTimer().start(wait, _ -> FlxG.sound.play(Paths.sound('overworld/move'), 0.5));
			}
		}
		if (!world.solid.contains(info.id)) world.solid.push(info.id);
		world.state.won = false;

		new FlxTimer().start(1.5, function(_)
		{
			pose = 'win';
			FlxG.sound.play(Paths.sound('overworld/smw_feather_get'));
			UndertaleUI.setCard(card, 'back');
			card.visible = true;
			card.y = (button.y - viewY) * ZOOM - card.height / 2;
			FlxTween.tween(card, {y: CARD_Y}, 1.1, {ease: FlxEase.quadOut});
			spin(0, isNew);
		});
	}

	/** Se ha movido a BF a mano: que no se dibuje a medio camino. */
	function recentreBF()
	{
		lastX = world.state.x;
		lastY = world.state.y;
	}

	/** Media vuelta de la carta tras otra: de espaldas, de cara, de espaldas... y acaba de cara. */
	function spin(turn:Int, isNew:Bool)
	{
		var half:Float = 0.07 + turn * 0.018;
		FlxTween.tween(card.scale, {x: 0.01}, half, {ease: FlxEase.sineIn, onComplete: function(_)
		{
			UndertaleUI.setCard(card, turn % 2 == 0 ? info.id : 'back');
			FlxTween.tween(card.scale, {x: CARD_SCALE}, half, {ease: FlxEase.sineOut, onComplete: function(_)
			{
				if (turn < 6)
				{
					spin(turn + 1, isNew);
					return;
				}
				time = 0;
				finished = true;
				FlxG.sound.play(Paths.sound('cards/message'));
				say(backend.GameLines.at('switch_got', isNew ? 0 : 1, ['CARD' => info.name]), info.color, wide(info.text), backend.GameLines.at('switch_got', 2));
			}});
		}});
	}

	/** El cuadro de abajo; el texto (no el titulo) sale letra a letra. */
	function say(head:String, color:FlxColor, text:String, more:String = '')
	{
		box.visible = true;
		title.text = head;
		title.color = color;
		full = '  ' + text.split('\n').join('\n  ');
		body.text = '';
		shown = 0;
		note.text = more;
		note.visible = false;
	}

	function typeBox(elapsed:Float)
	{
		if (body.text.length < full.length) body.text = full.substr(0, Std.int(Math.min(shown += elapsed / 0.03, full.length)));
		else note.visible = true;
		arrow.visible = note.visible && UndertaleUI.blink(time);
	}

	/** La descripcion viene partida para el cuadro del inventario; aqui caben 56 letras por linea. */
	static function wide(text:String):String
	{
		var lines:Array<String> = [''];
		for (word in text.split('\n').join(' ').split(' '))
		{
			var last:String = lines[lines.length - 1];
			if (last.length + word.length + 1 > 56) lines.push(word);
			else lines[lines.length - 1] = last.length < 1 ? word : '$last $word';
		}
		return lines.join('\n');
	}

	// ------------------------------------------------------------------ la puerta
	/** De espaldas, y el fundido de pixeles de entrar a un nivel: nada mas (el, 26/12/2026). */
	function enterDoor()
	{
		locked = leaving = true;
		pose = 'back';
		if (world.atDoor()) world.state.x = Std.int((world.doorAt()[0] * TILE + 8 - PlatformWorld.WIDTH / 2) * 256); // en medio de la puerta
		recentreBF();
		if (!free) PlatformLevels.pass(level);
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.7, 0);
		sounds.fade(0, 0.8);
		PlatformSounds.play('door', 0.8);
		mosaic(1, 20, 0.7);
		new FlxTimer().start(0.15, tmr -> veil.alpha = Math.min(1, tmr.elapsedLoops * 0.25), 4);
		new FlxTimer().start(1, function(_)
		{
			#if debug if (EDITING) return reload(false); #end
			if (free) back();
			else goToSong();
		});
	}

	/** Del otro lado de la puerta, la cancion del castillo, como tras un danmaku (el, 27/12/2026). La estrella del nivel se llena al volver al mapa. */
	function goToSong()
	{
		var node:OverworldNodeFile = OverworldData.findNode(OverworldData.loadCached(mapWorld), nodeId);
		var star:String = OverworldData.takePlatformStar(mapWorld, node);
		if (star != null) OverworldState.gateStar = star;
		if (node == null || OverworldState.prepareSong(node) != null)
		{
			back();
			return;
		}
		FlxTransitionableState.skipNextTransIn = true;
		OverworldState.goToSong();
	}

	/** Al mapa o, si se juega suelto, a la lista. */
	function back()
	{
		if (!free)
		{
			OverworldState.backFromPlatform();
			return;
		}
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		OverworldMusic.forget();
		FlxTransitionableState.skipNextTransIn = true;
		MusicBeatState.switchState(new PlatformListState(level));
	}

	/** Los cuadros de SMW al entrar y salir de un nivel, los mismos con los que se cierra el mapa. Con los shaders apagados, solo el fundido. */
	function mosaic(from:Float, to:Float, seconds:Float)
	{
		if (!ClientPrefs.data.shaders) return;
		var squares:MosaicShader = new MosaicShader();
		squares.setStrength(from, from);
		cam.filters = [new openfl.filters.ShaderFilter(squares)];
		FlxTween.num(from, to, seconds, {onComplete: function(_) if (to <= 1) cam.filters = []}, v -> squares.setStrength(v, v));
	}

	function leave()
	{
		leaving = true;
		sounds.fade(0, 0.45);
		FlxTween.tween(veil, {alpha: 1}, 0.5, {onComplete: function(_)
		{
			#if debug
			if (EDITING)
			{
				if (finished) reload(false);
				else Sys.exit(0);
				return;
			}
			#end
			back();
		}});
	}

	// ------------------------------------------------------------------ el menu
	static inline final ROWS:Int = 4; // sus nombres, en game_lines.json (platform_rows)
	static inline final MENU_Y:Float = 136;

	function openMenu()
	{
		MenuSfx.move();
		row = 0;
		menu = new FlxGroup();
		var dark:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xA0000000);
		menu.add(dark);
		menu.add(UndertaleUI.box(380, MENU_Y, 520, 248));
		for (i => name in backend.GameLines.list('platform_rows')) menu.add(UndertaleUI.text(440, MENU_Y + 26 + i * 52, 0, name, FlxColor.WHITE, LEFT, 32));
		// y las teclas, todas: en el nivel solo salen la primera vez que hacen falta
		menu.add(UndertaleUI.box(230, MENU_Y + 272, 820, 176));
		var list:FlxSpriteGroup = new FlxSpriteGroup();
		list.scrollFactor.set();
		for (i => prompt in PlatformPrompts.LIST) PlatformPrompts.line(list, [], prompt, 266 + i % 3 * 220, MENU_Y + 306 + Std.int(i / 3) * 62, 32);
		menu.add(list);
		menu.add(heart = UndertaleUI.heart(2));
		menu.cameras = [hud];
		add(menu);
		placeHeart();
	}

	function placeHeart()
		heart.setPosition(404, MENU_Y + 26 + row * 52 + 8);

	function menuKeys()
	{
		if (sheet != null)
		{
			if (!controls.justPressed('ow_back') && !controls.justPressed('ow_accept')) return;
			MenuSfx.back();
			menu.remove(sheet, true).destroy();
			sheet = null;
			return;
		}
		var move:Int = (controls.justPressed('ow_down') ? 1 : 0) - (controls.justPressed('ow_up') ? 1 : 0);
		if (move != 0)
		{
			row = FlxMath.wrap(row + move, 0, ROWS - 1);
			placeHeart();
			MenuSfx.move();
		}
		var back:Bool = controls.justPressed('ow_back');
		if (!back && !controls.justPressed('ow_accept')) return;
		if (back) MenuSfx.back();
		else MenuSfx.ok();
		if (!back && row == 2)
		{
			menu.add(sheet = PlatformLearn.sheet());
			return;
		}
		remove(menu, true).destroy();
		menu = null;
		tapped = upTapped = false;
		if (back) return;
		switch (row)
		{
			case 1:
				falls--;
				fall();
			case 3:
				locked = true;
				leave();
			default:
		}
	}

	// ------------------------------------------------------------------ Hakurei II: Raymond
	var talk:RaymondDialogue;
	var sceneLines:Array<RaymondLine>;
	var sceneSeen:Bool = false;
	var her:FlxSprite;
	/** Lo que esta haciendo ella, fotograma a fotograma; al devolver true, `next`. */
	var walk:Float->Bool = null;
	var next:Void->Void;
	var bars:Array<FlxSprite> = [];
	/** Hacia donde anda BF en la escena (0, quieto). */
	var steer:Int = 0;
	/** Quien habla: la que cambia de postura con cada frase. */
	var speaker:FlxSprite;
	/** Si no es 0, las frases pasan solas a los segundos de acabar (las de Marisa al ganar; las de Raymond, nunca). */
	var speakAlone:Float = 0;
	var herX:Float;
	var herY:Float;

	/** Aparece de la nada delante de BF, habla, se va andando por la derecha y salta al vacio. */
	function meetRaymond()
	{
		sceneSeen = locked = true;
		facing = true;
		var ground:Float = world.state.y / 256 + PlatformWorld.HEIGHT;
		var here:Float = world.state.x / 256 + PlatformWorld.WIDTH / 2;
		makeRaymond();
		herX = Math.min(edgeAhead() - 14, here + Math.min(148, stopping() + 92));
		herY = ground;
		her.flipX = true;
		// de golpe, con BF todavia andando: donde no habia nadie, esta ella. Sin luces ni parpadeos (el, 26/12/2026); y luego frena el, no al reves (el, 27/12/2026)
		PlatformSounds.play('appear', 0.8);
		placeHer();
		barsIn();
		OverworldMusic.duck(0, 0.6);
		sounds.fade(0.5, 1.2);
		var t:Float = 0;
		steer = world.state.vx > 0 ? 1 : 0;
		act(function(dt:Float)
		{
			t += dt;
			if (t * 60 < PlatformWorld.REACT) return false;
			steer = 0;
			if (pose == null) pose = 'skid';
			brake();
			var cut:Int = Std.int(24 * 60 * dt);
			world.state.vx = world.state.vx > 0 ? Std.int(Math.max(0, world.state.vx - cut)) : Std.int(Math.min(0, world.state.vx + cut));
			return world.state.vx == 0;
		}, startled);
	}

	function makeRaymond()
	{
		her = sprite('platform/raymond', [['idle', 'idle', 1], ['walk', 'walk', 7], ['run', 'run', 15], ['front', 'front', 1], ['back', 'back', 1], ['jump', 'jump', 1], ['fall', 'fall', 1], ['up', 'up', 1]]);
		insert(members.indexOf(bf), her);
	}

	// ------------------------------------------------------------------ el traje de MariSAD
	var chooser:PlatformSuit;
	/** «That one?», que sigue debajo mientras se contesta YES o NO, como en su maqueta A. */
	var asked:RaymondDialogue;

	/**
	 * MariSAD aun no tiene vestido: Raymond deja que lo elija el jugador (el, 28/12/2026) y con lo elegido se sigue en `then`. Si Raymond no esta, sale de golpe detras de BF y
	 * despues se va. `key`: lo que dice antes de ofrecerlo (data/raymond/castles.json), o nada.
	 */
	function pickSuit(then:Void->Void, ?key:String)
	{
		if (PlatformLevels.suit() != null)
		{
			then();
			return;
		}
		var came:Bool = her == null || !her.visible;
		if (came)
		{
			if (her == null) makeRaymond();
			her.visible = true;
			her.flipX = false;
			her.animation.play('idle');
			facing = false;
			herX = feetX() - 40;
			herY = feetY();
			placeHer();
			PlatformSounds.play('appear', 0.8);
		}
		var offer = function() speak(said('suit_offer'), function()
		{
			chooser = new PlatformSuit(() -> speak(said('suit_sure'), () -> chooser.confirm(), her), function()
			{
				PlatformLevels.wear(chooser.picked);
				remove(chooser, true).destroy();
				chooser = null;
				dressHer();
				if (came)
				{
					her.visible = false;
					facing = true;
					PlatformSounds.play('appear', 0.6);
				}
				then();
			});
			chooser.cameras = [hud];
			insert(members.indexOf(veil), chooser);
			walk = _ -> false;
		}, her);
		if (key == null) offer();
		else speak(said(key), offer, her);
	}

	function said(key:String):Array<RaymondLine>
		return Raymond.read(Reflect.field(haxe.Json.parse(Paths.getTextFromFile('data/raymond/castles.json')), key) ?? []);

	/** Ya tiene traje: sus dibujos, con el. */
	function dressHer()
	{
		race?.dress();
		duel?.dress();
		score?.dress();
	}

	/** Cambia la hoja de un dibujo por otra con las mismas posturas. */
	public static function swap(spr:FlxSprite, sheet:String)
	{
		var was = [for (anim in spr.animation.getAnimationList()) {name: anim.name, frames: anim.frames.copy(), rate: anim.frameRate, loop: anim.looped}];
		var playing:String = spr.animation.name;
		spr.frames = Paths.getSparrowAtlas(sheet);
		for (anim in was) spr.animation.add(anim.name, anim.frames, anim.rate, anim.loop);
		if (playing != null) spr.animation.play(playing, true);
		spr.updateHitbox();
		spr.antialiasing = false;
	}

	/** Lo que va a andar BF desde que la ve hasta que se para, en pixeles. */
	function stopping():Float
	{
		var speed:Float = Math.abs(world.state.vx);
		return (PlatformWorld.REACT * speed + speed * speed / 80) / 256;
	}

	/** Donde se acaba el suelo que pisa BF, hacia la derecha: hasta ahi llega ella sin quedarse en el aire. */
	function edgeAhead():Float
	{
		var x:Int = Std.int(feetX() / TILE), y:Int = Math.round(feetY() / TILE);
		while (y < world.lines - 1 && world.at(x, y) != '#') y++;
		while (x < world.columns && world.at(x, y) == '#' && world.at(x, y - 1) != '#') x++;
		return x * TILE;
	}

	/** Ella, donde diga `herX` y `herY`. */
	function placeHer()
		her.setPosition(fine(herX - her.frameWidth / 2), fine(herY - her.frameHeight));

	/** Con las barras de una escena puestas. */
	var barred:Bool = false;

	function barsIn()
	{
		barred = true;
		for (i in 0...2)
		{
			if (bars.length <= i)
			{
				var bar:FlxSprite = new FlxSprite(0, i == 0 ? -BARS : FlxG.height).makeGraphic(FlxG.width, BARS, FlxColor.BLACK);
				bar.cameras = [hud];
				insert(members.indexOf(hint), bar);
				bars.push(bar);
			}
			FlxTween.cancelTweensOf(bars[i]);
			FlxTween.tween(bars[i], {y: i == 0 ? 0 : FlxG.height - BARS}, 0.8, {ease: FlxEase.quadOut});
		}
		showScore(0);
	}

	function barsOut()
	{
		barred = false;
		for (i => bar in bars) FlxTween.tween(bar, {y: i == 0 ? -BARS : FlxG.height}, 0.6, {ease: FlxEase.quadIn});
		showScore(1);
	}

	/** En las escenas, el marcador se quita. */
	function showScore(alpha:Float)
	{
		FlxTween.cancelTweensOf(score);
		FlxTween.tween(score, {alpha: alpha}, 0.4);
	}

	/** El susto, un instante de silencio y habla. */
	function startled()
	{
		pose = 'oh';
		var wait:Float = 0;
		act(function(dt:Float)
		{
			if ((wait += dt) > 0.7) pose = null;
			return wait > 1.2;
		}, () -> speak(Raymond.lines('platform_hakurei'), goAway));
	}

	/** Lo que hace ella en este fotograma y, si ya ha acabado, lo siguiente. */
	function playScene(elapsed:Float)
	{
		if (walk == null) return;
		if (walk(Math.min(elapsed, 0.1))) next(); // `next` pone lo que viene, o suelta al jugador
		if (her != null) placeHer();
	}

	/** Lo mas lejos de la mitad de la vista que se deja a quien hay que ver en una escena. */
	public static inline final ASIDE:Float = 116;

	function focusNow():Float
		return viewX + VIEW_W / 2;

	/** El centro de la vista cuando vuelve a BF: junto a un borde del nivel, no llega a centrarlo. */
	function homeFocus():Float
		return lens.sideways(feetX() - VIEW_W / 2, feetNow) + VIEW_W / 2;

	function act(what:Float->Bool, then:Void->Void)
	{
		walk = what;
		next = then;
	}

	/** `who`: quien lo dice (sin decirlo, Raymond). */
	function speak(lines:Array<RaymondLine>, then:Void->Void, ?who:FlxSprite)
	{
		speaker = who ?? her;
		sceneLines = lines.copy();
		walk = _ -> false;
		next = then;
		talk = new RaymondDialogue(160, 500, 960, 196);
		talk.cameras = [hud];
		insert(members.indexOf(veil), talk);
		sayNext();
	}

	function sayNext()
	{
		read = 0;
		var line:RaymondLine = sceneLines.shift();
		if (line == null)
		{
			sadFace(false);
			if (chooser == null) remove(talk, true).destroy();
			else (asked = talk).arrow = false;
			talk = null;
			walk = null;
			next();
			return;
		}
		if (line.act == 'cry?' && FlxG.random.bool(50)) // el gag, solo a veces
		{
			sayNext();
			return;
		}
		sadFace(line.act == 'cry' || line.act == 'cry?');
		if (line.act != '' && speaker.animation.exists(line.act)) speaker.animation.play(line.act); // su postura: idle, front, up o back
		talk.say(Raymond.fill(line.text), line.tone);
	}

	var sad:FlxSpriteGroup;

	/** El chiste de la Marisa triste (el, 28/12/2026): su imagen, tal cual, en un cuadro, mientras dura esa frase. */
	function sadFace(on:Bool)
	{
		if (sad == null)
		{
			if (!on) return;
			sad = new FlxSpriteGroup();
			sad.add(UndertaleUI.box(840, 190, 280, 280));
			var picture:FlxSprite = new FlxSprite(852, 202).loadGraphic(Paths.image('platform/marisad_cry'));
			picture.antialiasing = ClientPrefs.data.antialiasing;
			sad.add(picture);
			sad.cameras = [hud];
			insert(members.indexOf(veil), sad);
		}
		sad.visible = on;
	}

	function talkKeys()
	{
		if (!controls.justPressed('ow_accept') && !FlxG.mouse.justPressed) return;
		if (talk.finished) sayNext();
		else talk.finish();
	}

	function goAway()
	{
		var edge:Float = edgeAhead(); // el borde del precipicio que tiene delante; al otro lado sigue el nivel, con la carrera (el, 29/12/2026: cruzaba el foso por el aire)
		her.flipX = false;
		her.animation.play('walk');
		var steps:Float = 0;
		var from:Float = focusNow();
		var start:Float = herX;
		act(function(dt:Float)
		{
			var fast:Bool = herX - start >= 60; // unos pasos andando y echa a correr, con sus cuadros de correr (el, 26/12/2026)
			if (fast && her.animation.name != 'run') her.animation.play('run');
			herX += dt * (fast ? 118 : 52);
			if ((steps += dt) > (fast ? 0.17 : 0.3))
			{
				steps = 0;
				PlatformSounds.play('step', 0.35);
			}
			focus = Math.max(from, herX - ASIDE); // se va corriendo mas lejos de lo que cabe: la vista la sigue solo lo justo
			return herX >= edge - 9;
		}, function()
		{
			her.animation.play('back');
			var wait:Float = 0;
			act(dt -> (wait += dt) > 1.3, function()
			{
				var speed:Float = -150;
				PlatformSounds.play('jump', 0.5);
				her.animation.play('jump');
				act(function(dt:Float)
				{
					speed += dt * 420;
					if (speed > 0) her.animation.play('fall');
					herX += dt * 44;
					herY += speed * dt;
					return herY > world.lines * TILE + 60;
				}, function()
				{
					her.visible = false;
					var quiet:Float = 0;
					var far:Float = focus;
					var home:Float = homeFocus();
					act(function(dt:Float)
					{
						quiet += dt;
						focus = FlxMath.lerp(far, home, FlxEase.sineInOut(FlxMath.bound((quiet - 1.4) / 1.8, 0, 1)));
						return quiet > 3.4;
					}, function()
					{
						walk = null;
						focus = -1;
						barsOut();
						OverworldMusic.duck(0.8, 2);
						sounds.fade(1, 2);
						locked = false;
					});
				});
			});
		});
	}

	override function destroy()
	{
		walk = null;
		event?.stop();
		sounds?.stop();
		super.destroy();
	}

	#if debug
	/** Para las pruebas: pasado, sin saltar. */
	public function skip()
	{
		if (locked || leaving || menu != null) return;
		if (info != null)
		{
			world.standByButton();
			world.state.y -= TILE * 256; // `press` lo hunde lo que mide el boton
		}
		recentreBF();
		win();
	}

	/**
	 * -platform-edit: el boton «Probar» de niveles.bat (tools/niveles.py). Con `-platform-file`, el nivel se vuelve a cargar solo cada vez que se guarda en la pagina,
	 * con BF donde estaba; F5 lo empieza otra vez y salir cierra el juego.
	 */
	public static final EDITING:Bool = Sys.args().contains('-platform-edit') && Sys.args().contains('-platform-file');
	static var keptX:Int = -1;
	static var keptY:Int = -1;
	static var stamp:Float = -1;
	var listened:Float = 0;

	static function saved():Float
	{
		try return sys.FileSystem.stat(Sys.args()[Sys.args().indexOf('-platform-file') + 1]).mtime.getTime()
		catch (e:Dynamic) return stamp; // se esta escribiendo
	}

	function listen(elapsed:Float)
	{
		if (FlxG.keys.justPressed.F5) return reload(false);
		if ((listened += elapsed) < 0.4) return;
		listened = 0;
		if (saved() != stamp) reload(!world.state.dead && !leaving);
	}

	function reload(here:Bool)
	{
		keptX = here ? world.state.x : -1;
		keptY = world.state.y;
		try
		{
			var color:String = PlatformLevels.load(level).color;
			FlxG.switchState(() -> new PlatformState(level, mapWorld, nodeId, color));
		}
		catch (e:Dynamic) stamp = saved(); // el archivo esta mal: se queda el que habia
	}

	/** Donde estaba antes de recargar o, la primera vez, en la columna de «Probar desde aqui». */
	function resume()
	{
		var at:Int = Sys.args().indexOf('-platform-at');
		if (stamp < 0 && at > -1) jumpTo(Std.parseInt(Sys.args()[at + 1]));
		else if (keptX > -1 && !world.blocked(keptX, keptY))
		{
			world.state.x = keptX;
			world.state.y = keptY;
			recentreBF();
			recentre();
			draw0();
			look();
		}
		stamp = saved();
		tell('Se recarga al guardar    [F5] desde el principio    ${key('ow_back')} salir', 6);
	}

	static inline final TOUR:Float = 1.5;
	var stop:Int = 0;

	function jumpTo(column:Int)
	{
		for (x in column...world.columns)
			for (y in 1...world.lines)
				if (world.at(x, y) == '#' && world.at(x, y - 1) != '#')
				{
					world.state.x = x * TILE * 256;
					world.state.y = (y * TILE - PlatformWorld.HEIGHT) * 256;
					recentre();
					draw0();
					look();
					return;
				}
	}
	#end
}

private typedef PlatformState0 = backend.platform.PlatformWorld.PlatformState;
