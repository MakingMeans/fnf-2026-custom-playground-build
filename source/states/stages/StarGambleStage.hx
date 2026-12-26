package states.stages;

import backend.ArrowMods;
import backend.StarGamble;
import flixel.addons.display.FlxBackdrop;
import flixel.util.FlxAxes;
import objects.Character;
import objects.Note;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Star Gamble (Petrifying Plumbers; tools/ports/star_gamble.py): Buggy, la mascota de Raymond, detras de las estrellas del jugador. Es
 * data/stages/hallway.hx del mod con sus pasos (145 BPM) y nuestras reglas (el usuario, 25/12/2026; docs/PLAN_BUGGY.md, seccion 2):
 *  - Fase 1 (0-847): BF corre por el pasillo (cinco piezas que se mueven a la vez) y Buggy flota detras. En `HANDS` sale una mano: se salta con SPACE.
 *  - Fase 2 (847-1341): escondido a oscuras. Solo canta Buggy y sus notas (`SG Buggy`) las toca el jugador, con las flechas en el centro. Al final lo coge.
 *  - Fase 3 (1341-2356): la arena. En `SUCKS` Buggy aspira estrellas hasta que se le ataca con SPACE.
 * **Las estrellas** son una parte (0 a 1) de las del principio, asi que cuesta lo mismo con 20 que con 400: lo que quita cada cosa va en partes. Se pierde
 * con la vida o con las estrellas a cero, con su pantalla de fallo (substates/StarGambleOver). Con el bot, las manos y los ataques se resuelven solos.
 */
@:access(states.PlayState)
class StarGambleStage extends BaseStage
{
	static inline final DIR:String = 'star-gamble';

	// ------------------------------------------------------------- lo que roba, en partes de las estrellas del principio
	/** Goteo de fondo en toda la cancion: [desde el paso, hasta, lo que se va en total]. */
	static final DRIP:Array<Array<Float>> = [[128, 800, 0.18], [864, 1296, 0.10], [1440, 2336, 0.22]];
	/** Cada cuantos pasos sale una estrella del goteo. */
	static inline final DRIP_EVERY:Int = 8;
	/** La mano que coge a BF: estrellas y vida (de 2). */
	static inline final HAND_STARS:Float = 0.18;
	static inline final HAND_HEALTH:Float = 0.8;
	/** Lo que aspira en cada paso. */
	static inline final SUCK:Float = 0.0029;
	/** Cada fallo; los de las notas de Buggy, mas. */
	static inline final MISS_STARS:Float = 0.005;
	static inline final BUGGY_MISS_STARS:Float = 0.008;
	/** Lo que devuelve una nota de estrella (son ocho). */
	static inline final STAR_NOTE:Float = 0.025;

	/** Los tramos en los que aspira. Los de `sucktime` del mod y uno mas (2048). */
	static final SUCKS:Array<Array<Int>> = [[1600, 1728], [1856, 1931], [2048, 2100], [2176, 2249]];
	/** Lo que tarda en volver a aspirar despues de un golpe (ms). */
	static inline final RECOVER:Float = 5000;

	// ------------------------------------------------------------- saltar y atacar
	static final HANDS:Array<Int> = [288, 564, 660, 772];
	/** Desde que asoma la mano hasta que se cierra (ms). */
	static inline final HAND_TIME:Float = 1083;
	static inline final JUMP_TIME:Float = 13 / 21;
	static inline final JUMP_WAIT:Float = 2.5;
	static inline final ATTACK_WAIT:Float = 10;
	/** Lo que se ve el golpe (s) y cuando le da (ms). */
	static inline final ATTACK_TIME:Float = 0.8;
	static inline final ATTACK_HIT:Float = 400;

	/** Camara del mod: adonde mira en cada fase cuando canta Buggy y cuando canta BF. */
	static final AIM:Array<Array<Float>> = [[621, 157, 912, 537], [250, 300, 680, 868], [231, 437, 1027, 525]];
	static final PARTS:Array<String> = ['bot', 'botlegs', 'mid', 'toplegs', 'top'];
	static final SINGS:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	/** De la parte de las estrellas que queda, 1 = todas. */
	public var left(default, null):Float = 1;
	/** Las del principio. */
	public var total(default, null):Int = StarGamble.FREE_STARS;
	public var phase(default, null):Int = 1;
	/** Ganada en la historia: todo quieto, para lo que venga encima. */
	public var frozen:Bool = false;

	var layout:Dynamic;
	var hallway:FlxSprite;
	var runnerShadow:FlxSprite;
	var runner:Map<String, FlxSprite> = new Map();
	var hand:FlxSprite;
	var handFront:FlxSprite;
	var peek:FlxSprite;
	var grab:FlxSprite;
	var dark:Array<FlxSprite> = [];
	var darkShadow:FlxSprite;
	var buggyShadow:FlxSprite;
	var arena:Array<FlxSprite> = [];
	var attackBuggy:FlxSprite;
	var attackBf:FlxSprite;
	var blur:FlxSprite;
	var vignette:FlxSprite;
	var fades:Bool = false;
	/** Lo que sube y baja Buggy, y por donde va (el mod: de -100 a 0 en 2,5 s y vuelta). */
	var floating:Float = 0;
	/** Buggy, colocado: su esquina, sin contar lo que flota. */
	var buggyX:Float = 0;
	var buggyY:Float = 0;

	var icon:FlxSprite;
	var iconTimer:FlxText;
	var iconRise:Float = 0;
	var keyHint:FlxSprite;
	var warning:FlxSprite;
	var digits:Array<FlxSprite> = [];
	var digitStar:FlxSprite;
	/** El contador, a un lado cuando las flechas estan en el centro (0 en el centro, 1 a un lado). */
	var aside:Float = 1;
	var shown:Int = -1;
	var pop:Float = 0;
	var lostFlash:Float = 0;

	var flying:FlxTypedGroup<FlxSprite>;
	var mods:ArrowMods;
	var crt:ErrorHandledRuntimeShader;
	var rainbow:ErrorHandledRuntimeShader;
	/** El mismo, mas suave: en las flechas no puede comerse los colores. */
	var rainbowHud:ErrorHandledRuntimeShader;
	var rainbowTime:Float = 0;
	var rainbowPower:Float = 0;
	var introZoom:FlxTween;

	var canJump:Bool = true;
	var canAttack:Bool = false;
	var cooldown:Float = 0;
	var cooldownFrom:Float = 1;
	/** En el aire hasta que llegue a 0 (segundos). */
	var jumping:Float = 0;
	/** Cuando se cierra la mano (ms de la cancion), o -1. */
	var handAt:Float = -1;
	var hinted:Bool = false;
	var sucking:Bool = false;
	/** Desde cuando aspira (ms). */
	var suckFrom:Float = 0;
	/** Golpeado: no aspira hasta ese ms. */
	var hurtUntil:Float = 0;
	var hitAt:Float = -1;
	var drip:Float = 0;
	/** Lo que le queda al gesto de cantar y a las piernas del fallo (segundos), o -1. */
	var singing:Float = -1;
	var missLegs:Float = -1;

	#if debug
	static final NO_MECHANICS:Bool = Sys.args().contains('-sg-ignore');
	/** -sg-win <s>: ganada a los s segundos de cancion. */
	static var winAt:Float = Sys.args().contains('-sg-win') ? Std.parseFloat(Sys.args()[Sys.args().indexOf('-sg-win') + 1]) : 0;
	/** -sg-lose <s>: sin vida a esos segundos, tambien al reintentar. */
	static final LOSE_AT:Float = Sys.args().contains('-sg-lose') ? Std.parseFloat(Sys.args()[Sys.args().indexOf('-sg-lose') + 1]) : 0;
	#end

	// ------------------------------------------------------------------ piezas

	override function create()
	{
		StarGamble.stage = this;
		replaySteps = true;
		total = Std.int(Math.max(1, StarGamble.stars()));
		#if debug trace('ESTRELLAS empieza con $total' + (StarGamble.story ? ' (historia)' : '')); #end
		layout = haxe.Json.parse(Paths.getTextFromFile('data/star-gamble/layout.json'));

		play.skipCountdown = true;
		play.isCameraOnForcedPos = true;

		// fase 1
		hallway = baked('hallway', 'hallway');
		hallway.animation.addByPrefix('run', 'background_', 24, true);
		hallway.animation.play('run');
		add(hallway);
		runnerShadow = image('dropshadow', 900, 750, 0.8, 0.5);
		hand = handSprite();
		for (part in PARTS)
		{
			var sprite:FlxSprite = baked('runner', 'runner');
			sprite.animation.addByPrefix('idle', '$part-idle_', 24, true);
			if (part.endsWith('legs')) sprite.animation.addByPrefix('miss', '$part-miss_', 24, true);
			else for (anim in SINGS)
			{
				sprite.animation.addByPrefix(anim, '$part-${anim}_', 24, false);
				sprite.animation.addByPrefix(anim + 'miss', '$part-${anim}miss_', 24, false);
			}
			sprite.animation.addByPrefix('jump', '$part-jump_', 20, false);
			sprite.animation.play('idle');
			runner.set(part, sprite);
			add(sprite);
		}

		// fase 2
		for (piece in ([['grayscale_BG', -843, -468], ['far_pillar_2', 1464, -426], ['far_pillar', -98, -426]] : Array<Array<Dynamic>>))
			dark.push(image(piece[0], piece[1], piece[2], 1.4));
		buggyShadow = image('dropshadow', -1000, 625, 1, 0.75);
		buggyShadow.visible = false;
		peek = grabSprite('peek');
		add(peek);

		// fase 3
		for (piece in ([['arena_floor', -1040, 291], ['arena_roof', -1040, -878], ['arena_buggy_statue', -284, -496], ['arena_far_pillar_2', 1279, -731],
			['arena_far_pillar_1', -561, -731], ['arena_close_pillar_2', 1666, -878], ['arena_close_pillar_1', -1040, -878]] : Array<Array<Dynamic>>))
			arena.push(image(piece[0], piece[1], piece[2]));
		arena.push(fog('fogback', 0, 5, 400));
		for (piece in dark.concat(arena)) piece.visible = false;

		for (sound in ['starget', 'smw_jump', 'smw_spin_jump', 'smw_shell_ricochet', 'smw_message_block', 'smw_wrong', 'glitchstargamble']) Paths.sound('$DIR/$sound');
	}

	override function createPost()
	{
		for (name in ['sg-buggy', 'sg-buggy-dark', 'sg-buggy-dark-flip']) play.addCharacterToList(name, 1);
		play.addCharacterToList('sg-bf-hide', 0);
		if (gf != null) gfGroup.visible = false;
		boyfriendGroup.visible = false;
		place(dad, 'buggy-run');
		place(boyfriend, 'bf');
		aim();

		// entre Buggy y BF
		for (piece in ([['grayscale_BG_Peach', 431, -468], ['close_pillar_2', 1793, -468], ['close_pillar_1', -843, -468]] : Array<Array<Dynamic>>))
		{
			var pillar:FlxSprite = image(piece[0], piece[1], piece[2], 1.4);
			remove(pillar, true);
			addBehindBF(pillar);
			pillar.visible = false;
			dark.push(pillar);
		}
		// delante de todos
		grab = grabSprite('grab');
		add(grab);
		attackBuggy = attackSprite('buggy');
		attackBf = attackSprite('bf');
		darkShadow = image('cast_shadow', -1043, -468, 1.4);
		darkShadow.visible = false;
		var front:FlxSprite = fog('fogfront', -300, 7.5, -200);
		front.visible = false;
		arena.push(front);
		flying = new FlxTypedGroup<FlxSprite>();
		add(flying);
		handFront = handSprite();
		var bottom:FlxSprite = image('blur_transition', -820, -400);
		bottom.scale.set(2, 10);
		bottom.updateHitbox();
		bottom.angle = 90;
		bottom.visible = false;
		arena.push(bottom);
		blur = image('blur_transition', 2253, -541, 1, 0);
		blur.scale.set(10, 5);
		blur.updateHitbox();

		vignette = new FlxSprite().loadGraphic(Paths.image('$DIR/vignette'));
		vignette.setGraphicSize(FlxG.width + 60, FlxG.height + 40);
		vignette.updateHitbox();
		vignette.screenCenter();
		vignette.cameras = [camOther];
		vignette.visible = false;
		add(vignette);

		buildHud();
		readNotes();
		buildMods();
		phaseOneHud();

		if (ClientPrefs.data.shaders)
		{
			crt = play.createRuntimeShader('star-gamble-crt');
			crt.setFloat('iTime', 0);
			if (ClientPrefs.data.flashing)
			{
				rainbow = play.createRuntimeShader('star-gamble-rainbow');
				rainbowHud = play.createRuntimeShader('star-gamble-rainbow');
				for (shader in [rainbow, rainbowHud])
				{
					shader.setFloat('iTime', 0);
					shader.setFloat('outline_intensity', 0);
				}
			}
			filters(false);
		}

		camFollow.setPosition(AIM[0][2] + 400, AIM[0][3] - 100);
		camGame.snapToTarget();
		camGame.zoom = 2.6;
	}

	function filters(edges:Bool)
	{
		if (crt == null) return;
		camGame.filters = edges ? [new ShaderFilter(crt), new ShaderFilter(rainbow)] : [new ShaderFilter(crt)];
		camHUD.filters = edges ? [new ShaderFilter(crt), new ShaderFilter(rainbowHud)] : [new ShaderFilter(crt)];
	}

	/** Un atlas de los que dibuja el conversor: va donde dice layout.json y ya a su tamano. */
	function baked(atlas:String, name:String):FlxSprite
	{
		var at:Array<Float> = Reflect.field(layout, name);
		var sprite:FlxSprite = new FlxSprite(at[0], at[1]);
		sprite.frames = Paths.getSparrowAtlas('$DIR/$atlas');
		sprite.antialiasing = ClientPrefs.data.antialiasing;
		sprite.scale.set(at[2], at[2]);
		sprite.updateHitbox();
		return sprite;
	}

	function image(name:String, x:Float, y:Float, scale:Float = 1, alpha:Float = 1):FlxSprite
	{
		var sprite:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('$DIR/$name'));
		sprite.antialiasing = ClientPrefs.data.antialiasing;
		sprite.scale.set(scale, scale);
		sprite.updateHitbox();
		sprite.alpha = alpha;
		add(sprite);
		return sprite;
	}

	function fog(name:String, y:Float, scale:Float, speed:Float):FlxSprite
	{
		var sprite:FlxBackdrop = new FlxBackdrop(Paths.image('$DIR/$name'), FlxAxes.X);
		sprite.antialiasing = ClientPrefs.data.antialiasing;
		sprite.blend = ADD;
		sprite.alpha = 0.45;
		sprite.y = y;
		sprite.velocity.x = speed;
		sprite.scale.set(scale, scale);
		sprite.updateHitbox();
		add(sprite);
		return sprite;
	}

	function handSprite():FlxSprite
	{
		var sprite:FlxSprite = baked('hand', 'hand');
		sprite.animation.addByPrefix('grab', 'grab_', 24, false);
		sprite.visible = false;
		add(sprite);
		return sprite;
	}

	function grabSprite(anim:String):FlxSprite
	{
		var sprite:FlxSprite = baked('grab', 'grab');
		sprite.animation.addByPrefix(anim, anim + '_', 24, false);
		sprite.visible = false;
		return sprite;
	}

	function attackSprite(who:String):FlxSprite
	{
		var sprite:FlxSprite = baked('attack', 'attack');
		sprite.animation.addByPrefix('attack', who + '_', 24, false);
		sprite.visible = false;
		add(sprite);
		return sprite;
	}

	/** Deja la esquina de un personaje donde dice layout.json (`x`, `y`: lo que se corre). */
	function place(who:Character, name:String, x:Float = 0, y:Float = 0)
	{
		var at:Array<Float> = Reflect.field(layout, name);
		// las animaciones dejan el offset a 0 y se escala desde el centro del lienzo
		who.setPosition(at[0] + x - who.frameWidth / 2 * (1 - who.scale.x), at[1] + y - who.frameHeight / 2 * (1 - who.scale.y));
		if (who != dad) return;
		buggyX = who.x;
		buggyY = who.y;
	}

	/** Pone en los dos personajes el punto de camara del mod en esta fase. */
	function aim()
	{
		var at:Array<Float> = AIM[phase - 1];
		var mid:FlxPoint = dad.getMidpoint();
		dad.cameraPosition = [at[0] - mid.x - 150, at[1] - (mid.y - dad.y + buggyY) + 100];
		boyfriend.getMidpoint(mid);
		boyfriend.cameraPosition = [mid.x - 100 - at[2], at[3] - mid.y + 100];
		mid.put();
	}

	// ------------------------------------------------------------------ marcador, notas y flechas

	function buildHud()
	{
		icon = new FlxSprite(70, FlxG.height / 2).loadGraphic(Paths.image('$DIR/Jump_Icon'));
		Paths.image('$DIR/Attack_Icon');
		icon.antialiasing = ClientPrefs.data.antialiasing;
		icon.scale.set(0.35, 0.35);
		icon.updateHitbox();
		icon.cameras = [camHUD];
		add(icon);
		iconTimer = new FlxText(icon.x, 448, icon.width, '');
		iconTimer.setFormat(Paths.font('star-gamble-numbers.ttf'), 50, FlxColor.WHITE, CENTER);
		iconTimer.cameras = [camHUD];
		add(iconTimer);

		// el dibujo del mod dice SPACE: si esta accion tiene otra tecla (o hay mando), se escribe
		var key:String = backend.InputFormatter.actionName('dodge').toUpperCase();
		if (key == 'SPACE')
		{
			keyHint = new FlxSprite().loadGraphic(Paths.image('$DIR/pressspacebar'));
			keyHint.scale.set(4, 4);
			keyHint.updateHitbox();
		}
		else
		{
			var text:FlxText = new FlxText(0, 0, 0, 'PRESS $key!');
			text.setFormat(Paths.font('vcr.ttf'), 48, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
			text.borderSize = 3;
			keyHint = text;
		}
		keyHint.antialiasing = false;
		keyHint.screenCenter();
		keyHint.alpha = 0;
		keyHint.cameras = [camHUD];
		add(keyHint);

		for (i in 0...3)
		{
			var digit:FlxSprite = new FlxSprite();
			digit.frames = Paths.getSparrowAtlas('$DIR/sgfont');
			for (n in 0...10) digit.animation.addByPrefix('$n', '$n', 1, true);
			digit.animation.play('0');
			digit.antialiasing = false;
			digit.cameras = [camHUD];
			digits.push(digit);
		}
		digitStar = new FlxSprite().loadGraphic(Paths.image('$DIR/PowerStar'));
		digitStar.antialiasing = ClientPrefs.data.antialiasing;
		digitStar.cameras = [camHUD];
		digitStar.scale.set(0.28, 0.28);
		digitStar.updateHitbox();
		for (sprite in digits.concat([digitStar])) insert(members.indexOf(play.noteGroup), sprite); // debajo de las flechas
		updateCounter(0);

		warning = new FlxSprite();
		warning.frames = Paths.getSparrowAtlas('$DIR/warnings');
		for (name in ['jump', 'hide', 'star']) warning.animation.addByPrefix(name, name + '_', 24, false);
		warning.antialiasing = false;
		warning.visible = false;
		add(warning);
	}

	/** Barra al reves, como en el mod: Buggy esta fijo a la izquierda y el icono de BF huye de el; sin vida, lo alcanza. */
	function phaseOneHud()
	{
		play.healthBar.leftToRight = true;
		play.healthBar.setColors(barColor(boyfriend), barColor(dad));
		play.iconP1.changeIcon('sg-bfside');
		play.iconP1.flipX = true;
		play.updateIconsPosition = function()
		{
			play.iconP2.x = play.healthBar.x - 130;
			play.iconP1.x = play.healthBar.barCenter + (150 * play.iconP1.scale.x - 150) / 2 - 76;
		};
		play.updateIconsPosition();
	}

	static function barColor(who:Character):FlxColor
		return FlxColor.fromRGB(who.healthColorArray[0], who.healthColorArray[1], who.healthColorArray[2]);

	function normalHud()
	{
		play.healthBar.leftToRight = false;
		play.reloadHealthBarColors();
		play.iconP1.flipX = false;
		play.updateIconsPosition = function()
		{
			play.iconP1.x = play.healthBar.barCenter + (150 * play.iconP1.scale.x - 150) / 2 - 26;
			play.iconP2.x = play.healthBar.barCenter - (150 * play.iconP2.scale.x) / 2 - 52;
		};
	}

	function readNotes()
	{
		for (note in unspawnNotes)
		{
			switch (note.noteType)
			{
				case 'SG Buggy': // son suyas: BF no las canta ni las falla
					note.noAnimation = note.noMissAnimation = true;
				case 'SG Star':
					note.texture = '$DIR/star-note';
					if (note.rgbShader != null) note.rgbShader.enabled = false;
					note.ignoreNote = !play.cpuControlled; // dejarla pasar no es un fallo
			}
		}
	}

	/** Los movimientos de flechas. Los del mod (la entrada y el cambio de sitio de la fase 2) y, desde ahi, los nuestros. */
	function buildMods()
	{
		mods = new ArrowMods(play);
		mods.start();
		// el jugador empieza en el centro y las del rival van apareciendo una a una
		mods.setLine(0, 'center', 1, 0);
		mods.easeLine(110, 128, 'center', 0, 'quadInOut', 0);
		for (lane in 0...4)
		{
			mods.setLine(0, 'alpha$lane', 1, 1);
			mods.easeLine(112 + lane * 2, 128 + lane * 2, 'alpha$lane', 0, 'quartOut', 1);
		}
		// corriendo: todo se mece, y mas cuando viene una mano; al cerrarse, tiembla
		mods.easeLine(160, 192, 'wave', 0.35, 'quadInOut');
		mods.easeLine(416, 432, 'kick', 0.45, 'quadOut');
		mods.easeLine(472, 480, 'kick', 0, 'quadOut');
		for (step in HANDS)
		{
			mods.ease(step, step + 9, 'tipsy', 0.7, 'quadIn');
			mods.pulse(step + 10.5, 'shake', 0.9, 8);
			mods.ease(step + 11, step + 20, 'tipsy', 0, 'quadOut');
		}
		mods.easeLine(800, 820, 'wave', 0, 'quadOut');
		// a oscuras: la fila del jugador al centro y sola
		mods.easeLine(830, 848, 'center', 1, 'quadInOut', 0);
		mods.easeLine(830, 848, 'alpha', 1, 'quadInOut', 1);
		mods.easeLine(864, 896, 'sway', 0.5, 'quadInOut', 0);
		mods.easeLine(1005, 1020, 'flip', -0.12, 'quadInOut', 0); // Buggy vuelve sobre sus pasos: la fila se abre
		mods.easeLine(1056, 1088, 'sudden', 0.5, 'quadInOut', 0); // y las notas salen de lo oscuro
		mods.easeLine(1120, 1136, 'wave', 0.6, 'quadInOut', 0);
		for (mod in ['sway', 'flip', 'sudden', 'wave']) mods.easeLine(1236, 1248, mod, 0, 'quadOut', 0);
		mods.easeLine(1248, 1254, 'center', 0, 'quadInOut', 0);
		mods.easeLine(1248, 1254, 'alpha', 0, 'quadInOut', 1);
		mods.pulse(1308, 'shake', 0.7, 24);
		// la arena (lo que hacen cuando aspira, en `pullArrows`)
		mods.easeLine(1536, 1540, 'kick', 0.4, 'quadOut');
		mods.easeLine(1592, 1600, 'kick', 0, 'quadOut');
		mods.easeLine(1728, 1732, 'kick', 0.7, 'quadOut');
		mods.easeLine(1848, 1856, 'kick', 0, 'quadOut');
		mods.easeLine(1931, 1940, 'wave', 0.7, 'quadOut');
		mods.easeLine(2040, 2048, 'wave', 0, 'quadOut');
		mods.easeLine(2104, 2112, 'kick', 0.6, 'quadOut');
		mods.easeLine(2168, 2176, 'kick', 0, 'quadOut');
		mods.easeLine(2256, 2264, 'ripple', 0.6, 'quadOut');
		mods.easeLine(2256, 2264, 'wave', 0.6, 'quadOut');
	}

	/** Buggy aspira (o deja de hacerlo): las filas se van hacia dentro, se balancean y las notas llegan en espiral. No esta en la tabla: va al momento. */
	function pullArrows(on:Bool)
	{
		var step:Float = play.curDecStep;
		var end:Float = step + (on ? 10 : 3);
		mods.ease(step, end, 'x', on ? -46 : 0, on ? 'quadOut' : 'backOut');
		mods.ease(step, end, 'drunk', on ? 0.6 : 0, 'quadOut');
		mods.ease(step, end, 'spiralX', on ? 0.5 : 0, 'quadOut');
		mods.ease(step, end, 'bounce', on ? 0.3 : 0, 'quadOut');
	}

	// ------------------------------------------------------------------ las estrellas

	/** Las que se ven: mientras quede algo, al menos una. */
	public inline function count():Int
		return Math.ceil(left * total - 0.001);

	inline function ended():Bool
		return play.endingSong || play.isDead || left <= 0;

	/** Buggy se lleva una parte; con `fly`, una estrella que vuela de BF a el. */
	function steal(part:Float, fly:Bool = true, size:Float = 0.6)
	{
		if (ended()) return;
		left = Math.max(0, left - part);
		if (play.replaying) return;
		pop = 1;
		if (fly) flyStar(false, size);
	}

	function giveBack(part:Float)
	{
		if (ended()) return;
		left = Math.min(1, left + part);
		if (play.replaying) return;
		pop = 1.6;
		flyStar(true, 1);
	}

	function flyStar(back:Bool, size:Float)
	{
		var star:FlxSprite = flying.recycle(FlxSprite, function()
		{
			var sprite:FlxSprite = new FlxSprite().loadGraphic(Paths.image('$DIR/PowerStar'));
			sprite.antialiasing = ClientPrefs.data.antialiasing;
			return sprite;
		});
		var bf:FlxPoint = switch (phase)
		{
			case 1: FlxPoint.get(1060, 620);
			case 2: FlxPoint.get(920, 860);
			default: FlxPoint.get(1220, 590);
		}
		var buggy:FlxPoint = FlxPoint.get(dad.x + dad.frameWidth / 2, dad.y + dad.frameHeight / 2);
		var from:FlxPoint = back ? buggy : bf;
		var to:FlxPoint = back ? bf : buggy;
		star.scale.set(size, size);
		star.alpha = 1;
		star.setPosition(from.x - star.width / 2 + FlxG.random.float(-40, 40), from.y - star.height / 2 + FlxG.random.float(-40, 40));
		var eases:Array<Float->Float> = [FlxEase.sineIn, FlxEase.sineOut, FlxEase.sineInOut];
		FlxTween.tween(star, {x: to.x - star.width / 2, alpha: 0}, 1, {onComplete: _ -> star.kill()});
		FlxTween.tween(star, {y: to.y - star.height / 2}, 1, {ease: FlxG.random.getObject(eases)});
		bf.put();
		buggy.put();
		FlxG.sound.play(Paths.sound('$DIR/starget'), size > 0.9 ? 0.7 : 0.4);
	}

	function updateCounter(elapsed:Float)
	{
		pop = Math.max(0, pop - elapsed * 4);
		var now:Int = count();
		if (now < shown) lostFlash = 1;
		lostFlash = Math.max(0, lostFlash - elapsed * 3);
		shown = now;
		// en el centro, entre las dos filas; con la del jugador en medio (o siempre, con «middlescroll»), a un lado
		var step:Float = play.curDecStep;
		var side:Bool = ClientPrefs.data.middleScroll || step < 114 || (step >= 828 && step < 1250);
		aside = elapsed <= 0 ? (side ? 1 : 0) : FlxMath.lerp(side ? 1 : 0, aside, Math.exp(-elapsed * 6));
		var text:String = '$now';
		var width:Float = text.length * 50 + 54;
		var x:Float = FlxMath.lerp(FlxG.width / 2, FlxG.width - 130, aside) - width / 2;
		var y:Float = FlxMath.lerp(ClientPrefs.data.downScroll ? 600 : 80, 300, aside);
		var size:Float = 1 + pop * 0.12;
		var tint:FlxColor = FlxColor.interpolate(now * 4 < total ? 0xFFFF7A6E : FlxColor.WHITE, 0xFFFF3030, lostFlash * 0.8);
		digitStar.scale.set(0.28 * size, 0.28 * size);
		digitStar.setPosition(x, y + 8);
		for (i => digit in digits)
		{
			digit.visible = i < text.length;
			if (!digit.visible) continue;
			digit.animation.play(text.charAt(i));
			digit.scale.set(64 / 12, 64 / 19);
			digit.updateHitbox();
			digit.scale.set(64 / 12 * size, 64 / 19 * size);
			digit.setPosition(x + 58 + i * 50, y);
			digit.color = tint;
		}
	}

	// ------------------------------------------------------------------ la cancion

	override function startSong()
	{
		if (play.startedMid) return;
		camGame.flash(FlxColor.BLACK, 7.2);
		introZoom = FlxTween.tween(camGame, {zoom: 1.4}, 7.2, {ease: FlxEase.quadOut});
		FlxTween.tween(camFollow, {x: AIM[0][2] + 175, y: AIM[0][3]}, 7.2, {ease: FlxEase.quadOut});
		new FlxTimer().start(11.5, function(_)
		{
			introZoom = FlxTween.tween(camGame, {zoom: 1}, 3, {ease: FlxEase.quadOut});
			FlxTween.tween(camFollow, {x: AIM[0][0], y: AIM[0][1]}, 2.8, {ease: FlxEase.quadOut});
		});
		new FlxTimer().start(13.3, _ -> if (phase == 1) freeCamera());
	}

	function freeCamera()
	{
		FlxTween.cancelTweensOf(camFollow);
		play.isCameraOnForcedPos = false;
		play.moveCameraSection();
	}

	override function stepHit()
	{
		switch (curStep)
		{
			case 816:
				play.camZooming = false;
				FlxTween.tween(camGame, {zoom: 2}, 0.7, {ease: FlxEase.quintIn});
			case 864:
				zoomTo(0.5, 6.8);
			case 992:
				zoomTo(0.7, 5.4);
			case 1408:
				freeCamera();
			case 2356:
				if (!StarGamble.story) camGame.visible = false; // en la historia, el error de Windows sale encima del escenario
		}

		for (span in DRIP)
		{
			if (curStep < span[0] || curStep >= span[1]) continue;
			drip += span[2] / (span[1] - span[0]);
			if (curStep % DRIP_EVERY != 0) continue;
			steal(drip, !sucking);
			drip = 0;
		}

		if (play.replaying) return;
		#if debug if (curStep % 100 == 0 || curStep == 2336) trace('ESTRELLAS paso $curStep: ${count()} de $total (${Math.round(left * 100)} %), vida ${Math.round(play.health * 50)} %, fallos ${play.songMisses}'); #end
		var pulls:Bool = false;
		for (span in SUCKS) if (curStep >= span[0] && curStep < span[1]) pulls = true;
		if (pulls) hint();
		suck(pulls && Conductor.songPosition >= hurtUntil);
		if (sucking) steal(SUCK, true, 0.8);
	}

	function suck(on:Bool)
	{
		if (on == sucking) return;
		sucking = on;
		suckFrom = Conductor.songPosition;
		pullArrows(on);
	}

	function zoomTo(value:Float, time:Float, ?ease:Float->Float)
	{
		FlxTween.cancelTweensOf(play, ['defaultCamZoom']);
		FlxTween.tween(play, {defaultCamZoom: value}, time, {ease: ease == null ? FlxEase.quadOut : ease});
	}

	function cameraTo(x:Float, y:Float, time:Float, ?ease:Float->Float)
	{
		play.isCameraOnForcedPos = true;
		FlxTween.cancelTweensOf(camFollow);
		FlxTween.tween(camFollow, {x: x, y: y}, time, {ease: ease == null ? FlxEase.quadOut : ease});
	}

	static function easeOf(name:String):Float->Float
	{
		var ease:Dynamic = name == null ? null : Reflect.field(FlxEase, name.trim());
		return ease == null ? FlxEase.quadOut : ease;
	}

	override function eventCalled(name:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		var a:Array<String> = value1.split(',');
		var b:Array<String> = value2.split(',');
		switch (name)
		{
			case 'SG Zoom':
				if (introZoom != null) introZoom.cancel();
				FlxTween.cancelTweensOf(play, ['defaultCamZoom']);
				play.camZooming = true;
				play.defaultCamZoom = flValue1;
			case 'SG Zoom Tween':
				zoomTo(flValue1, Std.parseFloat(b[0]), easeOf(b[1]));
			case 'SG Camera':
				cameraTo(Std.parseFloat(a[0]), Std.parseFloat(a[1]), Std.parseFloat(b[0]), easeOf(b[1]));
			case 'SG Lock':
				if (a.length < 2) freeCamera();
				else
				{
					FlxTween.cancelTweensOf(camFollow);
					play.isCameraOnForcedPos = true;
					camFollow.setPosition(Std.parseFloat(a[0]), Std.parseFloat(a[1]));
					if (flValue2 != null) play.defaultCamZoom = flValue2;
				}
			case 'SG HUD':
				if (!StarGamble.story) FlxTween.tween(camHUD, {alpha: flValue1}, flValue2 == null ? 1 : flValue2);
			case 'SG warning':
				warn(value1);
			case 'SG grab':
				grabTime(strumTime);
			case 'SG transition':
				if (value1 == 'start') runAway();
				else
				{
					FlxTween.cancelTweensOf(blur);
					FlxTween.tween(blur, {x: -10400}, 4, {ease: FlxEase.quadInOut});
				}
			case 'SG phase2':
				phaseTwo();
			case 'SG backtrack':
				change('sg-buggy-dark');
				place(dad, 'buggy-dark', 2300, 0);
				sail(60, 20);
			case 'SG phase3transition':
				captured();
			case 'SG phase3':
				phaseThree();
			case 'SG rgbshader':
				if (rainbow == null) return;
				filters(true);
				FlxTween.num(0, 1, 10, null, v -> rainbowPower = v);
		}
	}

	function warn(name:String)
	{
		var loud:Bool = name == 'hide'; // el HUD esta apagado: va por encima
		warning.cameras = [loud ? camOther : camHUD];
		warning.scale.set(loud ? 1.5 : 1, loud ? 1.5 : 1);
		warning.animation.play(name, true);
		warning.updateHitbox();
		warning.screenCenter();
		warning.y += loud ? 100 : 25;
		warning.visible = true;
		if (!play.replaying) FlxG.sound.play(Paths.sound('$DIR/smw_message_block'));
		new FlxTimer().start(7.5, _ -> warning.visible = false);
	}

	/** La tecla, en grande: solo la primera vez de cada cosa. */
	function hint()
	{
		if (hinted) return;
		hinted = true;
		FlxTween.cancelTweensOf(keyHint);
		keyHint.alpha = 1;
		FlxTween.tween(keyHint, {alpha: 0}, 2, {ease: FlxEase.quadOut, startDelay: 2});
	}

	function change(name:String)
		play.triggerEvent('Change Character', name.startsWith('sg-buggy') ? 'dad' : 'bf', name, Conductor.songPosition);

	// ------------------------------------------------------------------ fase 1: el pasillo

	function grabTime(time:Float)
	{
		if (play.replaying) return;
		hint();
		FlxG.sound.play(Paths.sound('$DIR/smw_wrong'));
		hand.visible = true;
		handFront.visible = false;
		hand.animation.play('grab', true);
		handFront.animation.play('grab', true);
		handAt = time + HAND_TIME;
	}

	/** La mano se cierra: si BF no esta en el aire, se lleva estrellas y vida. */
	function handCloses()
	{
		handAt = -1;
		hand.visible = false;
		handFront.visible = true;
		handFront.animation.finishCallback = _ -> handFront.visible = false;
		if (jumping > 0) return;
		for (i in 0...6) flyStar(false, 0.9);
		steal(HAND_STARS, false);
		play.health -= HAND_HEALTH;
		camGame.shake(0.012, 0.3);
		camHUD.shake(0.006, 0.3);
		runnerAnim('singDOWNmiss');
		missLegs = 0.5;
	}

	function jump()
	{
		startCooldown(JUMP_WAIT);
		jumping = JUMP_TIME;
		FlxG.sound.play(Paths.sound('$DIR/smw_jump'));
		for (sprite in runner) sprite.animation.play('jump', true);
		FlxTween.tween(runnerShadow.scale, {x: 0.6, y: 0.6}, 5 / 21, {ease: FlxEase.quadIn});
		FlxTween.tween(runnerShadow.scale, {x: 0.8, y: 0.8}, 6 / 21, {ease: FlxEase.quadIn, startDelay: 6 / 21});
	}

	function runnerAnim(anim:String)
	{
		if (phase != 1 || jumping > 0) return;
		for (part in ['bot', 'mid', 'top']) runner.get(part).animation.play(anim, true);
		singing = 13 / 24;
	}

	/** De vuelta al suelo o acabado el gesto: todas las piezas a la vez desde el principio, como en el mod. */
	function runnerIdle()
	{
		singing = missLegs = -1;
		for (sprite in runner) sprite.animation.play('idle', true);
	}

	function updateRunner(elapsed:Float)
	{
		if (jumping > 0)
		{
			jumping -= elapsed;
			if (jumping <= 0) runnerIdle();
			return;
		}
		if (missLegs >= 0)
		{
			missLegs -= elapsed;
			var legs:String = missLegs >= 0 ? 'miss' : 'idle';
			for (part in ['botlegs', 'toplegs'])
			{
				var anim = runner.get(part).animation;
				if (anim.name != legs) anim.play(legs, true, false, anim.curAnim == null ? 0 : anim.curAnim.curFrame);
			}
		}
		if (singing >= 0 && (singing -= elapsed) < 0) runnerIdle();
	}

	function runAway()
	{
		canJump = false;
		blur.alpha = 1;
		FlxTween.tween(blur, {x: -4384}, 4, {ease: FlxEase.quadInOut});
		for (sprite in runner) FlxTween.tween(sprite, {x: sprite.x + 2000, y: sprite.y + 1000}, 2, {ease: FlxEase.quadIn});
		FlxTween.tween(runnerShadow, {x: runnerShadow.x + 2000, y: runnerShadow.y + 1000}, 2, {ease: FlxEase.quadIn});
		FlxTween.tween(camHUD, {alpha: 0}, 2, {ease: FlxEase.quadIn});
	}

	// ------------------------------------------------------------------ fase 2: a oscuras

	function phaseTwo()
	{
		phase = 2;
		canJump = false;
		hinted = false;
		handAt = -1;
		for (sprite in [hallway, runnerShadow, hand, handFront].concat([for (s in runner) s]))
		{
			FlxTween.cancelTweensOf(sprite);
			sprite.kill();
		}
		for (piece in dark) piece.visible = true;
		darkShadow.visible = buggyShadow.visible = vignette.visible = true;
		change('sg-buggy-dark-flip');
		change('sg-bf-hide');
		normalHud();
		boyfriendGroup.visible = true;
		place(boyfriend, 'bf-hide');
		place(dad, 'buggy-dark', -1000, 0);
		aim();
		play.isCameraOnForcedPos = true;
		camFollow.setPosition(850, 600);
		FlxTween.cancelTweensOf(camHUD);
		FlxTween.tween(camHUD, {alpha: 1}, 2, {ease: FlxEase.quadOut});
		icon.visible = iconTimer.visible = false;
		sail(2300, 15);
	}

	/** Buggy, y su sombra con el, va flotando hasta esa x. */
	function sail(x:Float, time:Float)
	{
		var shift:Float = Reflect.field(layout, 'buggy-dark')[0] - dad.frameWidth / 2 * (1 - dad.scale.x);
		FlxTween.cancelTweensOf(buggyShadow);
		buggyShadow.x = dad.x - shift;
		FlxTween.tween(buggyShadow, {x: x}, time, {ease: FlxEase.quadInOut, onUpdate: _ -> dad.x = buggyX = buggyShadow.x + shift});
	}

	/** Lo encuentra: Buggy se da la vuelta, asoma la mano, y se lo lleva hacia arriba. */
	function captured()
	{
		dad.playAnim('turnaround', true);
		dad.specialAnim = true;
		peek.visible = true;
		peek.animation.play('peek', true);
		after(9, () -> bfAnim('surprise'));
		after(16, () -> bfAnim('shaking'));
		after(22, function()
		{
			boyfriendGroup.visible = false;
			grab.visible = true;
			grab.animation.play('grab', true);
		});
		after(31, () -> peek.visible = false);
		after(64, function()
		{
			grab.visible = false;
			boyfriendGroup.visible = true;
			bfAnim('trap');
			FlxTween.num(buggyY, buggyY - 1500, 1, {ease: FlxEase.quadInOut}, v -> if (phase == 2) buggyY = v);
			FlxTween.tween(boyfriend, {y: boyfriend.y - 1500}, 1, {ease: FlxEase.quadInOut});
			cameraTo(850, -1600, 2, FlxEase.quadIn);
			FlxTween.cancelTweensOf(blur);
			blur.scale.set(5, 10);
			blur.updateHitbox();
			blur.angle = 90;
			blur.setPosition(-1600, -4000);
			blur.alpha = 1;
			FlxTween.tween(blur, {y: 500}, 2, {ease: FlxEase.quadInOut});
		});
	}

	/** Dentro de esos fotogramas del mod (a 24 por segundo), si aun esta a oscuras. */
	function after(frames:Int, what:Void->Void)
		new FlxTimer().start(frames / 24, _ -> if (phase == 2) what());

	function bfAnim(anim:String)
	{
		boyfriend.playAnim(anim, true);
		boyfriend.specialAnim = true;
	}

	// ------------------------------------------------------------------ fase 3: la arena

	function phaseThree()
	{
		phase = 3;
		FlxTween.cancelTweensOf(buggyShadow);
		FlxTween.cancelTweensOf(boyfriend);
		fades = true;
		FlxTween.tween(vignette, {alpha: 0}, 2.5, {onComplete: _ -> vignette.visible = false});
		zoomTo(0.5, 0.05);
		play.isCameraOnForcedPos = true;
		FlxTween.cancelTweensOf(camFollow);
		camFollow.setPosition(550, 800);
		change('sg-bf');
		change('sg-buggy');
		place(boyfriend, 'bf');
		place(dad, 'buggy');
		aim();
		peek.visible = grab.visible = false;
		boyfriendGroup.visible = dadGroup.visible = false;
		new FlxTimer().start(0.5, function(_)
		{
			for (piece in dark) piece.kill();
			darkShadow.kill();
			buggyShadow.kill();
		});
		new FlxTimer().start(1.5, function(_)
		{
			camFollow.setPosition(550, 2000);
			blur.kill();
		});
		new FlxTimer().start(3, function(_)
		{
			boyfriendGroup.visible = dadGroup.visible = true;
			for (piece in arena) piece.visible = true;
			cameraTo(550, 270, 3);
		});

		icon.loadGraphic(Paths.image('$DIR/Attack_Icon'));
		icon.alpha = 0;
		icon.visible = true;
		cooldown = 0;
		FlxTween.tween(icon, {alpha: 1}, 3, {ease: FlxEase.quadOut, onComplete: _ -> canAttack = true});
	}

	function attack()
	{
		startCooldown(ATTACK_WAIT);
		FlxG.sound.play(Paths.sound('$DIR/smw_spin_jump'));
		boyfriendGroup.visible = dadGroup.visible = false;
		for (sprite in [attackBuggy, attackBf])
		{
			sprite.visible = true;
			sprite.animation.play('attack', true);
		}
		hitAt = Conductor.songPosition + ATTACK_HIT;
		new FlxTimer().start(ATTACK_TIME, function(_)
		{
			boyfriendGroup.visible = dadGroup.visible = true;
			attackBuggy.visible = attackBf.visible = false;
		});
	}

	// ------------------------------------------------------------------ SPACE

	function startCooldown(time:Float)
	{
		cooldown = cooldownFrom = time;
		iconRise = 1;
	}

	function updateKey(elapsed:Float)
	{
		if (handAt >= 0 && Conductor.songPosition >= handAt) handCloses();
		if (hitAt >= 0 && Conductor.songPosition >= hitAt)
		{
			hitAt = -1;
			hurtUntil = Conductor.songPosition + RECOVER;
			suck(false);
			camGame.shake(0.008, 0.2);
		}

		var able:Bool = play.startedCountdown && !play.startingSong && (canJump && phase == 1 || canAttack);
		cooldown = Math.max(0, cooldown - elapsed);
		iconRise = Math.max(0, iconRise - elapsed * 2);
		var lift:Float = FlxEase.quadOut(iconRise);
		icon.scale.set(0.35 + 0.15 * lift, 0.35 + 0.15 * lift);
		icon.y = FlxG.height / 2 - 25 * lift;
		iconTimer.y = 448 - 25 * lift;
		iconTimer.text = cooldown > 0.2 ? '${Math.ceil(cooldown)}' : '';
		iconTimer.visible = icon.visible && cooldown > 0.2;
		if (able) icon.alpha = 1 - 0.67 * cooldown / cooldownFrom;

		if (!able || play.isDead || play.endingSong) return;
		var pressed:Bool = Controls.instance.justPressed('dodge') || FlxG.keys.justPressed.SPACE;
		if (cooldown > 0)
		{
			if (pressed) FlxG.sound.play(Paths.sound('$DIR/smw_shell_ricochet'), 0.75);
		}
		else if (pressed || wantsKey())
		{
			if (phase == 1) jump();
			else attack();
		}
	}

	/** El bot (y los jugadores de prueba) reaccionan solos. */
	function wantsKey():Bool
	{
		#if debug
		if (NO_MECHANICS || !play.cpuControlled && !backend.BetaTester.reacts()) return false;
		#else
		if (!play.cpuControlled) return false;
		#end
		if (phase == 1) return handAt >= 0 && handAt - Conductor.songPosition < 260;
		return sucking && hitAt < 0 && Conductor.songPosition >= suckFrom + 400;
	}

	// ------------------------------------------------------------------ notas

	override function goodNoteHit(note:Note)
	{
		switch (note.noteType)
		{
			case 'SG Star':
				giveBack(STAR_NOTE);
			case 'SG Buggy':
				dad.playAnim(SINGS[note.noteData % 4], true);
				dad.holdTimer = 0;
				return;
		}
		if (phase != 1 || note.noAnimation) return;
		if (missLegs >= 0) missLegs = 0;
		runnerAnim(SINGS[note.noteData % 4]);
	}

	override function noteMiss(note:Note)
	{
		var buggy:Bool = note.noteType == 'SG Buggy';
		if (!note.isSustainNote) steal(buggy ? BUGGY_MISS_STARS : MISS_STARS, true, 0.5);
		if (buggy && boyfriend.getAnimationName() != 'shaking')
		{
			bfAnim('shaking'); // se encoge: casi lo oye
			boyfriend.heyTimer = 0.5;
		}
		if (phase != 1) return;
		runnerAnim(SINGS[note.noteData % 4] + 'miss');
		missLegs = Conductor.crochet / 1000 + 0.05;
	}

	override function opponentNoteHit(note:Note)
	{
		if (play.health > 0.3 && !note.isSustainNote) play.health -= 0.01; // healthdrain.hx (las colas no: a ti tampoco te curan)
	}

	// ------------------------------------------------------------------ cada fotograma

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (play.isDead || play.paused || frozen) return;
		#if debug
		if (LOSE_AT > 0 && Conductor.songPosition > LOSE_AT * 1000) play.health = -1;
		if (winAt > 0 && Conductor.songPosition > winAt * 1000)
		{
			winAt = 0;
			play.notes.clear();
			play.unspawnNotes = [];
			play.endSong();
			return;
		}
		#end
		if (phase == 1) updateRunner(elapsed);
		updateKey(elapsed);
		mods.update(elapsed);
	}

	override function updatePost(elapsed:Float)
	{
		if (play.isDead || frozen) return;
		// Buggy flota siempre: de -100 a 0 en 2,5 s, y vuelta
		floating += elapsed / 2.5;
		var part:Float = floating % 2;
		var float:Float = -100 + 100 * FlxEase.quadInOut(part < 1 ? part : 2 - part);
		dad.y = buggyY + (phase == 3 ? (float + 50) * 0.5 : float);

		updateCounter(elapsed);
		if (vignette.visible && !fades) vignette.alpha = FlxMath.bound((2.5 - play.health) / 2, 0, 1);
		if (rainbow != null && rainbowPower > 0)
		{
			rainbowTime += elapsed / 3;
			rainbow.setFloat('iTime', rainbowTime);
			rainbow.setFloat('outline_intensity', rainbowPower);
			rainbowHud.setFloat('iTime', rainbowTime);
			rainbowHud.setFloat('outline_intensity', rainbowPower * 0.35);
		}
		if (left <= 0 && !play.practiceMode && !play.endingSong) play.health = 0;
	}

	/** PlayState, al morir: nuestra pantalla de fallo en vez del game over. */
	public function fail():Bool
	{
		#if debug trace('ESTRELLAS perdida en el paso $curStep: ${count()} de $total, vida ${Math.round(play.health * 50)} %, fallos ${play.songMisses}'); #end
		boyfriend.stunned = true;
		PlayState.deathCounter++;
		play.paused = true;
		play.canResync = play.canPause = false;
		play.persistentUpdate = false;
		play.persistentDraw = true;
		play.isDead = true;
		play.countDeath();
		FlxTimer.globalManager.clear();
		FlxTween.globalManager.clear();
		play.vocals.stop();
		play.opponentVocals.stop();
		FlxG.sound.music.stop();
		for (sprite in runner) sprite.visible = false;
		attackBuggy.visible = attackBf.visible = grab.visible = false;
		boyfriendGroup.visible = false;
		dadGroup.visible = true;
		for (piece in play.members) if (Std.isOfType(piece, objects.SongCard)) piece.visible = false; // si se pierde nada mas empezar
		play.openSubState(new substates.StarGambleOver(phase, crt));
		return true;
	}

	override function destroy()
	{
		if (StarGamble.stage == this) StarGamble.stage = null;
		if (mods != null) mods.stop();
		super.destroy();
	}
}
