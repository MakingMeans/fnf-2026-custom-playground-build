package states.stages;

import flixel.FlxBasic;
import flixel.addons.display.FlxBackdrop;
import flixel.math.FlxRect;
import flixel.util.FlxAxes;
import openfl.display.BlendMode;
import objects.Note;
import psychlua.LuaUtils;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.PreyFloors;
import states.stages.objects.PreyHazards;
import states.stages.objects.PreyHUD;
import states.stages.objects.PreyLights;
import states.stages.objects.PreySkyParade;
import states.stages.objects.PreySplashes;
import states.stages.objects.SonicRatings;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Prey (Vs Sonic.exe, carpeta STARVED), escenario "prey": un runner por Stardust Speedway en pixel art x6.
 * Port de stages/prey.hx, data/prey/mechanic.lua, preyHUD.lua, preyCAM.lua, intro.lua, gameOver.hx y de
 * custom_events/preyEvent.lua, Lyrics.lua y Cinematic Bars.lua del mod (tools/ports/prey.py trae las piezas).
 *  - Fondo: 15 capas en mosaico (bg1 delante ... bg15 detras, con replaceColor: el amarillo palido del cielo se
 *    vuelve negro, rosa con cada rayo y casi negro despues), rayo cada 16 secciones (y los eventos shock /
 *    stopnextshock), dos suelos (floor-variants/N, uno detras de otro, al azar al salir por la izquierda) con sus
 *    andamios detras (floor2), columnas delante (scroll 1,5) y badniks en el cielo (PreySkyParade, minima).
 *    Todo negro hasta preyEvent "addbg". "Change BG Velocity" multiplica las velocidades (1,75 en el pulso 446,5).
 *  - Suelos: la altura de la pista sale de PreyFloors (data/prey/floors.json, deducido de los pixeles: el SongFloors
 *    del mod va compilado y sin datos). BF la sigue continuamente en x = boyfriend.x + FOOT_X (el mod movia floorY
 *    con temporizadores y tweens de 142 px por rampa; aqui las rampas miden 131 px y salen de la imagen).
 *  - Mecanica (mechanic.lua): salto con la accion `dodge` (ESPACIO) en los pulsos 96-379 y 448-823 (mantener = mas
 *    alto), anillos como vida (10 al empezar, max 150; un fallo quita 1, un golpe todos y 2 s de invulnerabilidad;
 *    sin anillos, fallo o golpe = muerte) y peligros al azar (PreyHazards). La barra de vida no existe: health = 2.
 *  - HUD, rotulo, barras de cine y letras: PreyHUD. Splashes de sangre pixel: PreySplashes. Pausa: SonicPauseSubState.
 *  - Eventos (preyEvent.lua + preyCAM.lua): intro con el Sonic grande, Furnace flotando a la izquierda y derribado,
 *    Starved cruzando el fondo y luego llegando, Furnace volando por detras, final en rojo. La camara mira a camPos
 *    mas lo que sube o baja la pista (suavizado).
 * Arreglos respecto al mod: la calidad baja ya no revienta (bg-lq en mosaico y los suelos se crean igual, sin
 * andamios, luces, rayo ni desfile); "addbg" ya pone en blanco las 15 capas y los dos suelos (el mod se dejaba bg1
 * y pedia indices que no existen); no se tocan furnaceHit ni sky15flash (no existen); el salto automatico de botplay
 * ya no deja a BF pegado al suelo a mitad de una rampa. Nada de campos con valor inicial: create() se llama desde
 * el constructor de BaseStage.
 */
@:access(states.PlayState)
class PreyStage extends BaseStage
{
	public static inline final PIXEL:Float = 6;
	public static inline final GRAVITY:Float = 4725;
	static inline final FLOOR_TOP:Float = -1912;   // y de los suelos (prey.hx)
	static inline final BASE_Y:Float = 420;        // y de BF en el nivel 0 (stages/prey.json)
	/** Donde mira BF la altura de la pista, desde boyfriend.x (centro de su caja de choque + 30: ver informe). */
	static inline final FOOT_X:Float = 120;
	static inline final FLOOR_SPEED:Float = 2000;
	static inline final JUMP_SPEED:Float = 2340;
	static inline final JUMP_RELEASE:Float = 1440;
	static inline final MAX_FALL:Float = 5760;
	static inline final INVULN_TIME:Float = 2;
	static inline final MAX_RINGS:Int = 150;
	static inline final MAX_SCATTER:Int = 32;

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var lowQuality:Bool;
	var shadersOn:Bool;
	var floorData:PreyFloors;
	public var floorGroup(default, null):Array<FlxSprite>;
	var floorBGGroup:Array<FlxSprite>;
	var bgGroup:Array<FlxBackdrop>;
	var bgLQ:FlxBackdrop;
	var lightning:FlxBackdrop;
	var fg:FlxBackdrop;
	var replaceColor:ErrorHandledRuntimeShader;
	var lights:PreyLights;
	var parade:PreySkyParade;
	var flashOverlay:FlxSprite;
	var speedMult:Float;
	var lightningActive:Bool;
	var lightningTween:FlxTween;
	var stopNextShock:Bool;

	// mecanica
	public var floorY(default, null):Float;
	public var hitbox(default, null):FlxRect;
	public var isJumping(default, null):Bool;
	public var invulnerable(default, null):Bool;
	public var canJump(default, null):Bool;
	var invulnTimer:Float;
	var airTime:Float;
	var holdTimer:Float;
	var canceledJump:Bool;
	/** El salto de ahora lo ha dado el bot o la carta cafe: nadie tiene la tecla apretada, asi que no se corta. */
	var autoJumping:Bool;
	var triggerOnce:Bool;
	var rings:Int;
	/** Las cartas con los anillos: verde al cogerlos, amarilla al perderlos y azul en los golpes (hurtSonic). */
	var cardLife:backend.CardLife;
	var itemLife:backend.ItemLife;
	var jumpSprite:FlxSprite;
	var hazards:PreyHazards;
	var hud:PreyHUD;
	var splashes:PreySplashes;
	var ratings:SonicRatings;

	// eventos y camara
	var tweens:Map<String, FlxTween>;
	var timers:Map<String, FlxTimer>;
	var camPos:FlxPoint;
	var lerpFloorY:Float;
	var lerpY:Float;
	var dadX:Float;
	var dadY:Float;
	var floatX:Bool;
	var floatY:Bool;
	var floatTimeX:Float;
	var floatTimeY:Float;
	var starvFly:Bool;
	var furnFly:Bool;
	var furnaceKilling:Bool;
	var flyTime:Float;
	var altTime:Bool;
	var ending:Bool;
	var playEndOnce:Bool;
	var redBG:FlxSprite;
	var sonicIntro:FlxSprite;
	var starvHit:FlxSprite;
	var playerStrumY:Array<Float>;
	var oldGhost:Bool;
	var ghostForced:Bool;

	override function create()
	{
		lowQuality = ClientPrefs.data.lowQuality;
		shadersOn = ClientPrefs.data.shaders;
		floorData = new PreyFloors('data/prey/floors.json');
		floorGroup = [];
		floorBGGroup = [];
		bgGroup = [];
		speedMult = 0;
		lightningActive = false;
		stopNextShock = false;

		floorY = lerpFloorY = lerpY = BASE_Y;
		hitbox = FlxRect.get(0, 0, 160, 170);
		isJumping = invulnerable = canJump = canceledJump = triggerOnce = autoJumping = false;
		invulnTimer = airTime = holdTimer = 0;
		rings = 10;
		cardLife = new backend.CardLife();
		play.ownLife = true;
		// objetos (docs/specs/items.md): un anillo cada 5 s, un 35 % mas por nota y, con el 1-Up, vuelve con 10
		itemLife = new backend.ItemLife(5);
		play.itemHealRate = 0;
		play.itemRevive = function()
		{
			play.health = 2;
			setRings(10);
			invulnerable = true;
			invulnTimer = INVULN_TIME;
		};

		tweens = new Map<String, FlxTween>();
		timers = new Map<String, FlxTimer>();
		camPos = FlxPoint.get(100, 350);
		dadX = -666;
		dadY = 104;
		floatX = floatY = false;
		floatTimeX = floatTimeY = flyTime = 0;
		starvFly = furnFly = furnaceKilling = false;
		altTime = ending = false;
		playEndOnce = true;
		playerStrumY = [];
		oldGhost = ClientPrefs.data.ghostTapping;
		ghostForced = false;

		play.songCard = false;           // tiene su propio rotulo (cardBar/cardText en el pulso 64)
		play.skipCountdown = true;       // StartScreen.lua del mod se saltaba prey
		play.skipArrowStartTween = true; // las flechas empiezan fuera de la pantalla (preyEvent.lua)
		GameOverSubstate.custom = new PreyGameOver();

		buildBackground();
		setSpeed(1);
	}

	// ------------------------------------------------------------ fondo (prey.hx)
	function buildBackground()
	{
		if (!lowQuality)
		{
			if (shadersOn)
			{
				replaceColor = play.createRuntimeShader('prey-replaceColor');
				replaceColor.setFloatArray('targetColor', [255, 255, 168]);
				replaceColor.setFloatArray('replaceColor', [0, 0, 0]);
			}
			for (i in 0...15)
			{
				var bg:FlxBackdrop = new FlxBackdrop(Paths.image('prey/bg/bg' + (i + 1)), FlxAxes.X);
				bg.y = -900;
				bg.antialiasing = false;
				bg.scrollFactor.set(0.2, 0.6);
				bg.scale.set(3, 3);
				bg.updateHitbox();
				bg.ID = i;
				if (replaceColor != null) bg.shader = replaceColor;
				bg.color = FlxColor.BLACK;
				bgGroup.push(bg);
				insert(0, bg);
			}

			lightning = new objects.EvenBackdrop(null, FlxAxes.X);
			lightning.frames = Paths.getSparrowAtlas('prey/bg/sky15-lightning-anim');
			lightning.animation.addByPrefix('idle', 'idle', 12, false);
			lightning.animation.play('idle', true);
			lightning.y = -900;
			lightning.antialiasing = false;
			lightning.scrollFactor.set(0.2, 0.6);
			lightning.scale.set(3, 3);
			lightning.updateHitbox();
			lightning.visible = false;
			insert(members.indexOf(bgGroup[13]), lightning);

			parade = new PreySkyParade(play, bgGroup, function(layer:Int):Float return bgGroup[layer - 1].velocity.x, shadersOn);
			if (shadersOn) lights = new PreyLights(play);
		}
		else
		{
			// el mod pedia bg-lq y floor-lq sin crearlos (y floorGroup antes de existir): aqui el fondo plano en mosaico
			bgLQ = new FlxBackdrop(Paths.image('prey/bg/bg-lq'), FlxAxes.X);
			bgLQ.y = -900;
			bgLQ.antialiasing = false;
			bgLQ.scrollFactor.set(0.2, 0.6);
			bgLQ.scale.set(3, 3);
			bgLQ.updateHitbox();
			bgLQ.color = FlxColor.BLACK;
			insert(0, bgLQ);
		}

		// los suelos son la pista: tambien en calidad baja (sin los andamios de detras)
		for (id in 1...floorData.count + 1)
		{
			Paths.image('prey/floor-variants/$id/floor1');
			if (!lowQuality) Paths.image('prey/floor-variants/$id/floor2');
		}
		var floorCount:Int = Std.int(Math.max(1, floorData.count));
		for (i in 0...2)
		{
			var v:Int = FlxG.random.int(1, floorCount);
			if (!lowQuality)
			{
				var floorBG:FlxSprite = floorSprite('prey/floor-variants/$v/floor2');
				floorBG.x = i == 0 ? 0 : floorBGGroup[0].x + floorBGGroup[0].width;
				floorBGGroup.push(floorBG);
				insert(members.indexOf(bgGroup[0]) + 1, floorBG);
			}
			var floor:FlxSprite = floorSprite('prey/floor-variants/$v/floor1');
			if (lights != null) floor.shader = lights.shader;
			floor.x = i == 0 ? 0 : floorGroup[0].x + floorGroup[0].width;
			floor.ID = v;
			floorGroup.push(floor);
			add(floor);
		}

		if (!lowQuality)
		{
			fg = new objects.EvenBackdrop(null, FlxAxes.X, 800);
			fg.frames = Paths.getSparrowAtlas('prey/bg/fg-pilar-anim');
			fg.animation.addByPrefix('idle', 'idle', 8, true);
			fg.animation.play('idle', true);
			fg.y = -600;
			fg.antialiasing = false;
			fg.scrollFactor.set(1.5, 1.5);
			fg.scale.set(6, 6);
			fg.updateHitbox();
			fg.color = FlxColor.BLACK;
			add(fg);
		}
	}

	function floorSprite(image:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(0, FLOOR_TOP).loadGraphic(Paths.image(image));
		spr.antialiasing = false;
		spr.scale.set(PIXEL, PIXEL);
		spr.updateHitbox();
		spr.color = FlxColor.BLACK;
		return spr;
	}

	/** Change BG Velocity: velocidades del mod por el multiplicador. */
	function setSpeed(target:Float)
	{
		var ratio:Float = speedMult > 0 ? target / speedMult : 1;
		speedMult = target;
		for (bg in bgGroup) bg.velocity.x = (-1250 + 50 * bg.ID) * target;
		if (bgLQ != null) bgLQ.velocity.x = -900 * target;
		for (floor in floorGroup) floor.velocity.x = -FLOOR_SPEED * target;
		for (floorBG in floorBGGroup) floorBG.velocity.x = -FLOOR_SPEED * target;
		if (lightning != null) lightning.velocity.x = (-1250 + 50 * 15) * target;
		if (fg != null) fg.velocity.x = -3500 * target;
		if (parade != null && ratio != 1) parade.rescale(ratio);
	}

	function updateBackground(elapsed:Float)
	{
		if (ending)
		{
			if (parade != null) parade.setVisible(false);
			return;
		}
		if (parade != null) parade.update(elapsed);
		if (lights != null) lights.update(elapsed * 2 / 3);

		if (lightningActive && lightning != null)
		{
			if (lightning.animation.curAnim != null && lightning.animation.curAnim.finished) lightning.alpha -= elapsed * 0.75;
			if (lightning.alpha <= 0)
			{
				lightningActive = false;
				lightning.visible = false;
				if (replaceColor != null)
				{
					var shader:ErrorHandledRuntimeShader = replaceColor;
					lightningTween = FlxTween.num(0, 1, 2, null, function(n:Float)
					{
						shader.setFloatArray('replaceColor', [216 + (9 - 216) * n, 108 - 108 * n, 180 - 180 * n]);
					});
				}
			}
		}

		// un suelo que sale por la izquierda pasa detras del otro con una variante al azar
		for (i => floor in floorGroup)
		{
			if (floor.x + floor.width >= -1200) continue;
			var right:Float = 0;
			for (other in floorGroup) right = Math.max(right, other.x + other.width);
			var v:Int = FlxG.random.int(1, Std.int(Math.max(1, floorData.count)));
			floor.loadGraphic(Paths.image('prey/floor-variants/$v/floor1'));
			floor.updateHitbox();
			floor.x = right;
			floor.ID = v;
			if (i < floorBGGroup.length)
			{
				var floorBG:FlxSprite = floorBGGroup[i];
				floorBG.loadGraphic(Paths.image('prey/floor-variants/$v/floor2'));
				floorBG.updateHitbox();
				floorBG.x = right;
			}
		}
	}

	function doLightning()
	{
		if (stopNextShock)
		{
			stopNextShock = false;
			return;
		}
		if (lightning != null)
		{
			if (lightningTween != null) lightningTween.cancel();
			lightningTween = null;
			lightningActive = true;
			lightning.visible = true;
			lightning.alpha = 1;
			lightning.animation.play('idle', true);
		}
		if (replaceColor != null) replaceColor.setFloatArray('replaceColor', [216, 108, 180]);
		if (parade != null && parade.active) parade.strike();
		if (ClientPrefs.data.flashing && flashOverlay != null)
		{
			FlxTween.cancelTweensOf(flashOverlay);
			flashOverlay.alpha = 0.3;
			FlxTween.tween(flashOverlay, {alpha: 0}, Conductor.crochet / 250, {ease: FlxEase.cubeOut});
		}
	}

	// ------------------------------------------------------------ suelos
	/** Altura (y del mundo) de la superficie bajo BF; BF la sigue si no esta saltando. */
	function updateFloorY()
	{
		if (ending) return;
		var footX:Float = boyfriend.x + FOOT_X;
		for (floor in floorGroup)
		{
			if (footX < floor.x || footX >= floor.x + floor.width) continue;
			var row:Float = floorData.surfaceRow(floor.ID, (footX - floor.x) / PIXEL);
			floorY = BASE_Y + (row - floorData.levelRow) * PIXEL;
			break;
		}
		if (!isJumping) boyfriend.y = floorY;
	}

	/**
	 * floorSpot de prey.hx: si de startX a endX hay un solo tramo llano (y, con `clear`, sin adornos encima), la y del
	 * mundo de su superficie; si no, -1. Los peligros y anillos se colocan con esto.
	 */
	public function floorSpot(startX:Float, endX:Float, clear:Bool):Float
	{
		for (floor in floorGroup)
		{
			if (startX < floor.x || endX > floor.x + floor.width) continue;
			if (!floorData.exists(floor.ID)) return FLOOR_TOP + floorData.levelRow * PIXEL;
			var a:Float = (startX - floor.x) / PIXEL;
			var b:Float = (endX - floor.x) / PIXEL;
			var flat:Int = floorData.flatAt(floor.ID, a, 24);
			if (flat < 0 || floorData.flatAt(floor.ID, b, 24) != flat) return -1;
			if (clear)
			{
				var inside:Bool = false;
				for (span in floorData.clear(floor.ID))
					if (a >= span[0] && b <= span[1]) inside = true;
				if (!inside) return -1;
			}
			return FLOOR_TOP + floorData.rowOfLevel(floorData.levelAt(floor.ID, a, 24)) * PIXEL;
		}
		return -1;
	}

	public function floorVelocity():Float
		return floorGroup.length > 0 ? floorGroup[0].velocity.x : -FLOOR_SPEED;

	public function floorSpeed():Float
		return Math.abs(floorVelocity());

	public function sonicCenterX():Float
		return hitbox.x + hitbox.width / 2;

	/** opponentBody de prey.hx: la caja de Furnace (rompe los pinchos que se le cruzan); null si no esta. */
	public function opponentBody():Array<Float>
	{
		if (dad == null || dad.curCharacter != 'prey-furnace' || !dad.visible || dad.alpha < 0.5) return null;
		// getGraphicBounds de flixel 6 (sin el giro)
		var width:Float = dad.frameWidth * Math.abs(dad.scale.x);
		var height:Float = dad.frameHeight * Math.abs(dad.scale.y);
		var left:Float = dad.x + dad.origin.x - dad.offset.x - dad.origin.x * dad.scale.x;
		var top:Float = dad.y + dad.origin.y - dad.offset.y - dad.origin.y * dad.scale.y;
		return [left + width * 0.13, top + height * 0.25, left + width * 0.68, top + height * 0.89];
	}

	// ------------------------------------------------------------ preparacion (onCreatePost de todos los scripts)
	override function createPost()
	{
		camGame.pixelPerfectRender = true;
		camHUD.pixelPerfectRender = true;
		play.isCameraOnForcedPos = true;
		play.ownScore = rings;
		play.saveCounter = function():Dynamic return rings;
		play.loadCounter = function(v:Dynamic) setRings(v);
		play.blockCounter = function(n:Int) setRings(Std.int(Math.min(rings + n, MAX_RINGS))); // bloque amarillo: un anillo
		play.cutCounter = function() setRings(Math.ceil(rings / 2));
		play.pauseMenuFactory = function() return new substates.SonicPauseSubState(null);
		if (play.cardHud != null && !ClientPrefs.data.downScroll) play.cardHud.lift = 140; // encima de SCORE, TIME y RINGS

		flashOverlay = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFFFFFF99);
		flashOverlay.cameras = [camOther];
		flashOverlay.alpha = 0;
		flashOverlay.blend = BlendMode.ADD;
		add(flashOverlay);

		// intro.lua
		boyfriend.alpha = 0;

		sonicIntro = new FlxSprite();
		sonicIntro.frames = Paths.getSparrowAtlas('prey/sonic-intro');
		sonicIntro.animation.addByPrefix('idle', 'idle', 12, true);
		sonicIntro.animation.play('idle', true);
		sonicIntro.scale.set(8, 8);
		sonicIntro.updateHitbox();
		sonicIntro.cameras = [camOther]; // en el mod, su camara de video
		sonicIntro.screenCenter();
		sonicIntro.y = FlxG.height - sonicIntro.height;
		sonicIntro.antialiasing = false;
		sonicIntro.alpha = 0;
		add(sonicIntro);

		// mechanic.lua
		jumpSprite = new FlxSprite();
		jumpSprite.frames = Paths.getSparrowAtlas('prey/sonic-jump');
		jumpSprite.animation.addByPrefix('jump', 'jump', 24, true);
		jumpSprite.animation.play('jump', true);
		jumpSprite.scale.set(PIXEL, PIXEL);
		jumpSprite.updateHitbox();
		jumpSprite.antialiasing = false;
		jumpSprite.visible = false;
		insert(members.indexOf(boyfriendGroup) + 1, jumpSprite);
		trackInFront();
		hazards = new PreyHazards(this, play);

		// preyHUD.lua
		for (strum in play.opponentStrums.members) if (strum != null) strum.x = -3000;
		hud = new PreyHUD(play);
		hud.setRings(rings);

		// preyEvent.lua
		camHUD.alpha = 0;
		for (strum in play.playerStrums.members)
		{
			if (strum == null) continue;
			playerStrumY.push(strum.y);
			strum.y = offscreenY(strum);
		}
		if (gf != null)
		{
			gf.flipX = true;
			gf.scale.set(1.6, 1.6);
			gf.setPosition(1500, -34);
			moveAfter(gfGroup, bgGroup.length > 0 ? bgGroup[0] : bgLQ);
		}
		redBG = new FlxSprite(-1180, -900).makeGraphic(FlxG.width * 2, FlxG.height * 4, 0xFFFF0000);
		redBG.alpha = 0;
		insert(lowestCharacterIndex(), redBG);

		// intro.lua (en el mod su onCreatePost iba despues del de preyEvent.lua: queda detras de gf, como redbg)
		starvHit = new FlxSprite(dad.x + 20, dad.y - 100);
		starvHit.frames = Paths.getSparrowAtlas('prey/starved-hit');
		starvHit.animation.addByPrefix('idle', 'idle', 12, false);
		starvHit.scale.set(PIXEL, PIXEL); // sin updateHitbox, como scaleObject(..., false)
		starvHit.antialiasing = false;
		starvHit.alpha = 0;
		insert(lowestCharacterIndex(), starvHit);
		forceGhost(true);

		splashes = new PreySplashes(play);
		ratings = new SonicRatings(play);

		placeHitbox();
		updateFloorY();
		updateCamera(0);
	}

	/**
	 * stages/prey.hx: la pista y las columnas van por delante de los personajes (la barandilla tapa los pies de Sonic); su guion las anade con
	 * los personajes ya puestos, y aqui el escenario se crea antes que ellos. Anillos, pinchos y demas se colocan por ellas.
	 */
	function trackInFront()
	{
		var above:FlxBasic = jumpSprite;
		for (spr in floorGroup)
		{
			moveAfter(spr, above);
			above = spr;
		}
		if (fg != null) moveAfter(fg, above);
	}

	function lowestCharacterIndex():Int
	{
		var index:Int = members.length;
		for (group in [gfGroup, dadGroup, boyfriendGroup])
		{
			var i:Int = members.indexOf(group);
			if (i >= 0 && i < index) index = i;
		}
		return index;
	}

	/** setObjectOrder(obj, indice de target + 1). */
	function moveAfter(obj:FlxBasic, target:FlxBasic)
	{
		if (target == null || members.indexOf(target) < 0) return;
		remove(obj, true);
		insert(members.indexOf(target) + 1, obj);
	}

	/** setObjectOrder(obj, indice de target): queda justo delante de target. */
	function moveBefore(obj:FlxBasic, target:FlxBasic)
	{
		if (target == null || members.indexOf(target) < 0) return;
		remove(obj, true);
		insert(members.indexOf(target), obj);
	}

	inline function offscreenY(strum:FlxSprite):Float
		return ClientPrefs.data.downScroll ? FlxG.height : -strum.height;

	/** Psych guarda ghostTapping en las opciones: se fuerza solo mientras se juega y se devuelve al salir o pausar. */
	function forceGhost(on:Bool)
	{
		ghostForced = on;
		ClientPrefs.data.ghostTapping = on ? true : oldGhost;
	}

	override function startSong()
	{
		// intro.lua: el Sonic grande aparece en 2 pulsos
		if (sonicIntro != null) tag('sonicintro', FlxTween.tween(sonicIntro, {alpha: 1}, beats(2)));
	}

	// ------------------------------------------------------------ cada fotograma
	override function updatePost(elapsed:Float)
	{
		if (play.isDead) return;
		updateBackground(elapsed);
		updateFloorY();
		updateMechanic(elapsed);
		updateCharacters(elapsed);
		if (play.camZooming)
		{
			// los golpes de zoom bajan al doble que en Psych, como en todo el mod (SonicStage.updatePost)
			var decay:Float = Math.exp(-elapsed * 3.125 * play.camZoomingDecay * play.playbackRate);
			camGame.zoom = FlxMath.lerp(play.defaultCamZoom, camGame.zoom, decay);
			camHUD.zoom = FlxMath.lerp(1, camHUD.zoom, decay);
		}
		updateCamera(elapsed);

		if (starvHit != null && curBeat < 832)
		{
			starvHit.setPosition(dad.x - 424, dad.y - 78);
			starvHit.angle = dad.angle;
		}
		if (hud != null) hud.update(elapsed);
		play.health = 2; // preyHUD.lua: la vida son los anillos
		var healed:Int = itemLife.update(elapsed, rings >= MAX_RINGS);
		if (healed > 0) setRings(Std.int(Math.min(rings + healed, MAX_RINGS)));
		if (splashes != null) splashes.update(elapsed);
	}

	function placeHitbox()
		hitbox.set(boyfriend.x + 10, boyfriend.y - 25, 160, 170);

	/** mechanic.lua: salto, aterrizaje, invulnerabilidad, peligros y anillos. */
	function updateMechanic(elapsed:Float)
	{
		if (isJumping) airTime += elapsed;
		placeHitbox();

		if (boyfriend.velocity.x < 0)
		{
			boyfriend.acceleration.x = 0;
			boyfriend.velocity.x = 0;
		}
		var anim:String = boyfriend.getAnimationName();
		if (anim == null) anim = '';
		if (canceledJump && !anim.startsWith('hit')) canceledJump = false;

		jumpSprite.setPosition(boyfriend.x - 100, boyfriend.y - 100);

		if (invulnerable)
		{
			invulnTimer -= elapsed;
			if (!jumpSprite.visible) boyfriend.alpha = Math.floor(invulnTimer * 15) % 2 == 0 ? 0.3 : 1.0;
			if (invulnTimer <= 0)
			{
				invulnerable = false;
				if (!isJumping) boyfriend.alpha = 1;
			}
		}

		var controls:Controls = Controls.instance;
		var held:Bool = controls.pressed('dodge');
		if ((!play.cpuControlled || !anim.startsWith('hit')) && !canceledJump)
		{
			if (controls.justPressed('dodge')) holdTimer = 0;
			if (held) holdTimer += elapsed;
			if (held && !isJumping && canJump && holdTimer < 0.15) startJump();
		}
		// soltar la tecla corta el salto (salto corto)
		if (isJumping && !autoJumping && !play.cpuControlled && !held && boyfriend.velocity.y < -JUMP_RELEASE) boyfriend.velocity.y = -JUMP_RELEASE;

		if (isJumping && boyfriend.y >= floorY && airTime > 0.1 && boyfriend.velocity.y >= 0) land();

		if (triggerOnce && anim.startsWith('idle'))
		{
			triggerOnce = false;
			setNotesNoAnim(false);
		}

		if (hazards != null) hazards.update(elapsed);
	}

	function startJump()
	{
		isJumping = true;
		autoJumping = false;
		airTime = 0;
		jumpSprite.visible = true;
		jumpSprite.animation.play('jump', true);
		boyfriend.alpha = 0;
		FlxG.sound.play(Paths.sound('prey/sonicJump'));
		boyfriend.acceleration.y = GRAVITY;
		boyfriend.maxVelocity.y = MAX_FALL;
		boyfriend.velocity.y = -JUMP_SPEED;
	}

	/** Salto de botplay (autoJump del mod; tambien la red de seguridad de PreyHazards) y el de la carta o el bloque cafe. */
	public function autoJump()
	{
		if (isJumping) return;
		startJump();
		autoJumping = true;
	}

	function land()
	{
		isJumping = false;
		airTime = 0;
		jumpSprite.visible = false;
		if (!invulnerable) boyfriend.alpha = 1;
		boyfriend.y = floorY;
		boyfriend.velocity.y = 0;
		boyfriend.acceleration.y = 0;
	}

	function setNotesNoAnim(value:Bool)
	{
		for (note in play.notes.members)
		{
			if (note == null) continue;
			note.noAnimation = value;
			note.noMissAnimation = value;
		}
	}

	public function addRings(count:Int)
		setRings(Std.int(Math.min(rings + cardLife.gain(itemLife.gain(count)), MAX_RINGS))); // carta verde: la mitad

	function setRings(value:Int)
	{
		rings = value;
		play.ownScore = rings; // mision 'own' (W5): los anillos al acabar
		if (hud != null) hud.setRings(value);
	}

	/**
	 * Golpe: con anillos, se pierden todos y 2 s de invulnerabilidad; sin anillos, muerte (hurtSonic del mod).
	 * Cartas (23/12/2026, decision del usuario): con la azul (o su bloque), la mitad en vez de todos (con uno, ese uno). La amarilla tira
	 * su dado sobre lo que toque: nada, eso o el doble (con la azul, el doble de la mitad: todos).
	 */
	public function hurtSonic()
	{
		FlxG.sound.play(Paths.sound('prey/hit'));
		if (rings <= 0)
		{
			if (!cardSaves()) killSonic();
			return;
		}
		invulnerable = true;
		invulnTimer = INVULN_TIME;
		var half:Bool = backend.Cards.on('blue') || play.blockOn('blue');
		var lost:Int = Std.int(Math.min(rings, cardLife.lose(backend.Items.skullHits(half ? Math.ceil(rings / 2) : rings))));
		if (half && play.cardHud != null) play.cardHud.use('blue');
		#if debug
		trace('PREY: golpe a ${Math.round(Conductor.songPosition) / 1000}s, anillos $rings -> ${rings - lost}');
		#end
		hazards.scatterRings(Std.int(Math.min(lost, MAX_SCATTER)));
		camGame.shake(0.01, 0.1);
		jumpSprite.visible = false;
		FlxG.sound.play(Paths.sound('prey/loseRings'), 0.4);
		setRings(rings - lost);
		boyfriend.playAnim('hit' + boyfriend.idleSuffix, true);
		boyfriend.specialAnim = true;
		triggerOnce = true;
		canceledJump = true;
		setNotesNoAnim(true);
	}

	/** Fallo de nota (o pulsacion sin nota sin ghost tapping): un anillo menos, o muerte sin anillos. */
	function ringMiss()
	{
		if (invulnerable || play.missSpared) return;
		if (rings <= 0)
		{
			if (!cardSaves()) killSonic();
			return;
		}
		var lost:Int = Std.int(Math.min(rings, cardLife.lose(backend.Items.skullHits(1)))); // carta amarilla: nada, uno o dos; Skull, el doble
		if (lost < 1) return;
		hazards.scatterRings(lost);
		FlxG.sound.play(Paths.sound('prey/loseRings'), 0.15);
		setRings(rings - lost);
	}

	/** Sin anillos, lo siguiente mata: con el Real Like, la primera vez no (y 2 s de invulnerabilidad, como tras un golpe). */
	function cardSaves():Bool
	{
		if (!play.cardSavesLife()) return false;
		invulnerable = true;
		invulnTimer = INVULN_TIME;
		return true;
	}

	function killSonic()
	{
		var old:Bool = play.instakillOnMiss;
		play.instakillOnMiss = true;
		play.doDeathCheck(true);
		if (!play.isDead) play.instakillOnMiss = old; // modo practica
	}

	/** preyEvent.lua: Furnace y Starved flotando, vuelos de gf y el final. */
	function updateCharacters(elapsed:Float)
	{
		var rate:Float = play.playbackRate;
		lerpY = FlxMath.lerp(lerpY, floorY, elapsed * 3);
		if (floatX)
		{
			floatTimeX += elapsed * rate;
			dad.x = dadX + Math.sin(floatTimeX) * 72;
		}
		if (floatY)
		{
			floatTimeY += elapsed * rate;
			dad.y = dadY + (lerpY - BASE_Y) + Math.cos(floatTimeY * 0.8 + Math.PI / 2) * 24;
		}

		if (gf != null)
		{
			if (gf.getAnimationName() == 'fly' && gf.isAnimationFinished())
			{
				gf.playAnim('flyloop', true);
				gf.specialAnim = true;
				gf.acceleration.x = 300;
				gf.maxVelocity.x = 350;
			}
			if (starvFly)
			{
				flyTime += elapsed * 5 * rate;
				gf.y = 66 + Math.sin(flyTime + Math.PI / 2) * 5;
				if (gf.x <= -1500)
				{
					starvFly = false;
					gf.velocity.x = 0;
				}
			}
			if (furnFly)
			{
				flyTime += elapsed * 3 * rate;
				gf.y = 850 + Math.sin(flyTime + Math.PI / 2) * 10;
				if (gf.x >= 1900)
				{
					gf.scale.set(PIXEL, PIXEL);
					gf.color = FlxColor.WHITE;
					furnFly = false;
					gf.acceleration.x = 0;
					gf.velocity.x = 0;
				}
			}
			if (furnaceKilling) gf.y = floorY - 50;
		}

		if (playEndOnce && boyfriend.getAnimationName() == 'ending' && boyfriend.isAnimationFinished()) startEnding();
	}

	/** preyCAM.lua: la camara mira a camPos mas lo que ha subido o bajado la pista (suavizado), sin retraso. */
	function updateCamera(elapsed:Float)
	{
		lerpFloorY = elapsed > 0 ? FlxMath.lerp(lerpFloorY, floorY, elapsed * 5) : floorY;
		camFollow.setPosition(camPos.x, camPos.y + (lerpFloorY - BASE_Y));
		camGame.snapToTarget();
	}

	/** Cuando acaba la animacion "ending" de BF: fogonazo rojo, todo fuera y BF y Furnace se apagan en rojo. */
	function startEnding()
	{
		playEndOnce = false;
		furnaceKilling = false;
		ending = true;

		redBG.alpha = 1;
		FlxTween.tween(redBG, {alpha: 0}, 3);
		for (who in [boyfriend, gf])
		{
			if (who == null) continue;
			who.color = FlxColor.BLACK;
			FlxTween.color(who, 2, FlxColor.BLACK, FlxColor.RED, {ease: FlxEase.expoOut});
			FlxTween.tween(who, {alpha: 0}, 4);
		}
		boyfriend.playAnim('ending-death', true);
		boyfriend.specialAnim = true;
		camOther.visible = false;
		camGame.shake(0.02, 0.1);
		dad.visible = false;
		if (gf != null)
		{
			gf.velocity.x = 0;
			gf.animPaused = true;
			FlxTween.tween(gf, {x: gf.x - 50}, 3, {ease: FlxEase.expoOut});
		}
		FlxTween.tween(boyfriend, {x: boyfriend.x - 300}, 3, {ease: FlxEase.expoOut});

		for (bg in bgGroup) bg.visible = false;
		for (floor in floorGroup) floor.visible = false;
		for (floorBG in floorBGGroup) floorBG.visible = false;
		for (spr in [fg, lightning, bgLQ]) if (spr != null) spr.visible = false;
		if (parade != null) parade.setVisible(false);
		jumpSprite.visible = false;
	}

	// ------------------------------------------------------------ ritmo
	override function beatHit()
	{
		canJump = (curBeat >= 96 && curBeat < 379) || (curBeat >= 448 && curBeat < 823);
		if (hud != null) hud.beatHit(curBeat);
	}

	override function sectionHit()
	{
		if (curSection % 16 == 0) doLightning();
		if (hazards != null) hazards.sectionHit();
	}

	override function goodNoteHit(note:Note)
	{
		if (splashes != null) splashes.noteHit(note);
		if (ratings != null) ratings.hit(note);
	}

	override function noteMiss(note:Note)
	{
		if (splashes != null) splashes.noteMiss(note);
		ringMiss();
	}

	override function noteMissPress(direction:Int)
	{
		ringMiss();
		if (!altTime || play.isDead) return;
		var anim:String = play.singAnimations[Std.int(Math.abs(Math.min(play.singAnimations.length - 1, direction)))] + 'miss-alt';
		if (boyfriend.hasAnimation(anim)) boyfriend.playAnim(anim, true);
	}

	// ------------------------------------------------------------ eventos
	inline function beats(count:Float):Float
		return Conductor.crochet / 1000 * count / play.playbackRate;

	/** Un tween con nombre: cancela el anterior del mismo nombre (como los doTween* de Lua). */
	function tag(name:String, tween:FlxTween):FlxTween
	{
		cancelTag(name);
		tweens.set(name, tween);
		return tween;
	}

	function cancelTag(name:String)
	{
		var old:FlxTween = tweens.get(name);
		if (old != null) old.cancel();
		tweens.remove(name);
	}

	function timer(name:String, time:Float, callback:Void->Void)
	{
		cancelTimer(name);
		timers.set(name, new FlxTimer().start(time, function(_)
		{
			timers.remove(name);
			callback();
		}));
	}

	function cancelTimer(name:String)
	{
		var old:FlxTimer = timers.get(name);
		if (old != null) old.cancel();
		timers.remove(name);
	}

	function tweenStrums(onScreen:Bool, time:Float)
	{
		for (i => strum in play.playerStrums.members)
		{
			if (strum == null) continue;
			var y:Float = onScreen ? playerStrumY[i] : offscreenY(strum);
			tag('noteY' + i, FlxTween.tween(strum, {y: y}, time, {ease: FlxEase.cubeOut}));
		}
	}

	function tweenCamPos(x:Null<Float>, y:Float, time:Float, ease:Float->Float)
	{
		var values:Dynamic = {y: y};
		if (x != null) values.x = x;
		tag('cammovement', FlxTween.tween(camPos, values, time, {ease: ease}));
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Change BG Velocity':
				var value:Float = Std.parseFloat(value1);
				if (!Math.isNaN(value)) setSpeed(value);

			case 'preyEvent':
				preyEvent(value1.trim());

			case 'Lyrics':
				if (hud != null) hud.lyric(value1, value2);

			case 'Cinematic Bars':
				var time:Float = Std.parseFloat(value2);
				if (Math.isNaN(time)) time = 1;
				if (hud != null) hud.bars(value1.trim() == 'ON', time);

			case 'Flash':
				// custom_events/Flash.lua (global del mod): cameraFlash(v2 o 'game', color, segundos), con destellos
				if (!ClientPrefs.data.flashing) return;
				var parts:Array<String> = value1.replace(' ', '').split(',');
				var color:String = parts[0].length > 0 ? parts[0] : 'FFFFFF';
				var time:Float = parts.length > 1 ? Std.parseFloat(parts[1]) : 1;
				if (Math.isNaN(time)) time = 1;
				LuaUtils.cameraFromString(value2.trim().length > 0 ? value2.trim() : 'game').flash(CoolUtil.colorFromString(color), time, null, true);
		}
	}

	function preyEvent(name:String)
	{
		switch (name)
		{
			// prey.hx
			case 'stopnextshock':
				stopNextShock = true;
			case 'shock':
				doLightning();
			case 'mech': // mechanic.lua
				if (hazards != null) hazards.mech = !hazards.mech;

			// preyEvent.lua
			case 'gt':
				forceGhost(false);
			case 'startanim':
				boyfriend.playAnim('intro', true, false, 8);
				boyfriend.specialAnim = true;
			case 'secondcamera':
				if (sonicIntro != null) sonicIntro.screenCenter();
			case 'thirdcamera':
				if (sonicIntro != null) sonicIntro.scale.set(3, 3);
			case 'fourthcamera':
				if (sonicIntro != null) tag('sonicintro', FlxTween.tween(sonicIntro, {alpha: 0}, beats(8)));
			case 'addbg':
				addBackground();
			case 'startsong':
				// la azul hace aqui algo propio (hurtSonic): que se sepa cuando sale el HUD (antes, el Sonic de la intro lo tapa) y 12 s
				// antes del primer peligro
				if (play.cardHud != null) play.cardHud.tell('blue', 'BLUE CARD: hazards take\nhalf your rings, not all.');
				tag('furnaceX', FlxTween.tween(dad, {x: -666}, beats(8), {ease: FlxEase.cubeOut}));
				timer('startFloating', beats(8), function() floatX = true);
				floatY = true;
				tag('camHUD', FlxTween.tween(camHUD, {alpha: 1}, beats(4)));
				tweenStrums(true, beats(6));
			case 'starvedappearing':
				boyfriend.alpha = 1;
				cancelTag('camHUD');
				camHUD.alpha = 1;
				for (i => strum in play.playerStrums.members)
				{
					if (strum == null) continue;
					cancelTag('noteY' + i);
					strum.y = playerStrumY[i];
				}
				if (gf != null)
				{
					starvFly = true;
					gf.velocity.x = -500;
					gf.color = 0xFFC48383;
					gf.scrollFactor.set(1, 0.6);
				}
			case 'sonicattack':
				forceGhost(true);
				boyfriend.playAnim('attack', true);
				boyfriend.specialAnim = true;
				setNotesNoAnim(true);
				timer('impact', beats(2), impact);
			case 'starvedappears':
				starvedAppears();
			case 'laughzoom': // preyCAM.lua
				play.camZoomingMult = 0;
				camGame.zoom = 0.5;
				tag('camgame', FlxTween.tween(camGame, {zoom: 1}, beats(26), {ease: FlxEase.cubeInOut}));
				play.defaultCamZoom = 1;
				tweenCamPos(600, 50, beats(26), FlxEase.cubeInOut);
			case 'backtostarved':
				play.camZoomingMult = 1; // preyCAM.lua
				tag('camgame', FlxTween.tween(camGame, {zoom: 0.5}, beats(6), {ease: FlxEase.cubeInOut}));
				play.defaultCamZoom = 0.5;
				tweenCamPos(100, 350, beats(6), FlxEase.cubeInOut);
				camHUD.alpha = 0; // preyEvent.lua
				tag('camHUD', FlxTween.tween(camHUD, {alpha: 1}, beats(4)));
				tweenStrums(true, beats(6));
			case 'cinematic': // preyCAM.lua
				tweenCamPos(300, 250, beats(3), FlxEase.cubeOut);
				play.defaultCamZoom = 0.6;
				if (hud != null) hud.bars(true, beats(4), FlxEase.cubeOut);
			case 'cinematic2':
				tweenCamPos(100, 350, beats(3), FlxEase.cubeOut);
				play.defaultCamZoom = 0.5;
				if (hud != null) hud.bars(false, beats(4), FlxEase.cubeOut);
			case 'furnaceappearing':
				furnaceAppearing();
				tweenCamPos(null, 500, beats(16), FlxEase.cubeInOut); // preyCAM.lua
			case 'backtocam':
				tweenCamPos(null, 350, beats(16), FlxEase.cubeInOut);
			case 'byestarvlol':
				floatY = false;
				tag('starvedX', FlxTween.tween(dad, {x: -1500}, beats(8), {ease: FlxEase.cubeIn}));
				tag('starvedY', FlxTween.tween(dad, {y: 0}, beats(8), {ease: FlxEase.smoothStepIn}));
			case 'byehud':
				cancelTag('camHUD');
				camHUD.alpha = 1;
				tag('camHUD', FlxTween.tween(camHUD, {alpha: 0}, beats(4)));
				tweenStrums(false, beats(6));
				starvFly = furnFly = false;
				furnaceKilling = true;
				if (gf != null)
				{
					gf.setPosition(14900, 350);
					gf.maxVelocity.x = 0;
					gf.velocity.x = -5000;
					gf.flipX = true;
				}
			case 'sonicAttackFinal':
				forceGhost(true);
				dad.angle = 0;
				boyfriend.playAnim('attack2', true);
				boyfriend.specialAnim = true;
				setNotesNoAnim(true);
				dad.alpha = 0;
				if (starvHit != null)
				{
					starvHit.alpha = 1;
					starvHit.animation.play('idle', true);
				}
				timer('impact2', beats(1), impact2);
			// "furnaceattack" y "furnacebye" estan en el chart pero el mod no hacia nada con ellos
		}
	}

	/** "addbg": se ve el escenario (todo deja de ser negro), sale el desfile del cielo y se va el Sonic grande. */
	function addBackground()
	{
		boyfriend.alpha = 1;
		if (sonicIntro != null)
		{
			cancelTag('sonicintro');
			remove(sonicIntro, true);
			sonicIntro.destroy();
			sonicIntro = null;
		}
		for (bg in bgGroup) bg.color = FlxColor.WHITE;
		for (floor in floorGroup) floor.color = FlxColor.WHITE;
		for (floorBG in floorBGGroup) floorBG.color = FlxColor.WHITE;
		if (fg != null) fg.color = FlxColor.WHITE;
		if (bgLQ != null) bgLQ.color = FlxColor.WHITE;
		if (parade != null)
		{
			parade.active = true;
			parade.setVisible(true);
		}
	}

	/** Golpe de Sonic a Furnace (pulso 384): sale despedido a la izquierda girando y se van el HUD y las flechas. */
	function impact()
	{
		dad.playAnim('hit', true);
		dad.specialAnim = true;
		camGame.shake(0.02, 0.1);
		cancelTimer('startFloating');
		floatX = floatY = false;
		tag('furnaceX', FlxTween.tween(dad, {x: -1600}, beats(4), {ease: FlxEase.cubeOut}));
		tag('furnaceY', FlxTween.tween(dad, {y: 250}, beats(4), {ease: FlxEase.cubeOut}));
		tag('furnaceA', FlxTween.tween(dad, {angle: -65}, beats(3), {ease: FlxEase.cubeOut}));
		tag('camHUD', FlxTween.tween(camHUD, {alpha: 0}, beats(2)));
		tweenStrums(false, beats(4));
	}

	/** "starvedappears" (pulso 388): Starved (ya es el dad) llega desde arriba, pequeno y detras de la pista, y crece. */
	function starvedAppears()
	{
		dadX = 552;
		dadY = 54;
		floatTimeX = floatTimeY = 0;
		cancelTag('furnaceX');
		cancelTag('furnaceY');
		cancelTag('furnaceA');
		dad.angle = 0;
		// setObjectOrder('dadGroup', getObjectOrder('floorBGGroup[0]') - 1)
		remove(dadGroup, true);
		if (floorBGGroup.length > 0) insert(Std.int(Math.max(0, members.indexOf(floorBGGroup[0]) - 1)), dadGroup);
		else insert(members.indexOf(bgLQ) + 1, dadGroup); // calidad baja: sin andamios, justo delante del fondo
		dad.scale.set(4, 4);
		dad.y = -200;
		tag('starvedX', FlxTween.tween(dad, {x: 552}, beats(14), {ease: FlxEase.backOut}));
		tag('starvedY', FlxTween.tween(dad, {y: 54}, beats(14), {ease: FlxEase.backOut}));
		timer('startFloating', beats(14), function() floatX = true);
		floatY = true;
		timer('backtonormalsize', beats(8), function()
		{
			tag('starvedXX', FlxTween.tween(dad.scale, {x: PIXEL}, beats(6), {ease: FlxEase.cubeInOut}));
			tag('starvedYY', FlxTween.tween(dad.scale, {y: PIXEL}, beats(6), {ease: FlxEase.cubeInOut}));
			moveBefore(dadGroup, boyfriendGroup);
		});
		dad.alpha = 1;
		altTime = true;
		setNotesNoAnim(false);
	}

	/** "furnaceappearing" (pulso 608): gf pasa a ser Furnace y cruza por detras de la pista hacia la derecha. */
	function furnaceAppearing()
	{
		if (gf == null) return;
		gf.scrollFactor.set(1, 1);
		gf.x = -1400;
		gf.flipX = false;
		if (floorBGGroup.length > 0) moveAfter(gfGroup, floorBGGroup[0]);
		else moveAfter(gfGroup, bgLQ);
		gf.changeCharacter('prey-furnace');
		timer('furnaceFly', 2, function()
		{
			gf.acceleration.x = -300;
			gf.playAnim('fly', true);
			gf.specialAnim = true;
		});
		gf.velocity.x = 200;
		gf.y = 1200;
		furnFly = true;
		gf.scale.set(4, 4);
	}

	/** El golpe final a Starved (pulso 832): sale volando abajo a la izquierda. */
	function impact2()
	{
		camGame.shake(0.02, 0.1);
		floatX = floatY = false;
		if (starvHit == null) return;
		tag('dieStarvX', FlxTween.tween(starvHit, {x: -5000}, beats(6), {ease: FlxEase.cubeIn}));
		tag('dieStarvY', FlxTween.tween(starvHit, {y: 1300}, beats(6), {ease: FlxEase.cubeIn}));
	}

	// ------------------------------------------------------------ pausa y salida
	override function openSubState(SubState:flixel.FlxSubState)
	{
		// mientras esta la pausa (o el game over), las opciones tienen el ghost tapping del jugador
		ClientPrefs.data.ghostTapping = oldGhost;
	}

	override function closeSubState()
	{
		if (ghostForced) ClientPrefs.data.ghostTapping = true;
	}

	override function destroy()
	{
		ClientPrefs.data.ghostTapping = oldGhost;
		if (camPos != null) camPos.put();
		if (hitbox != null) hitbox.put();
		super.destroy();
	}
}

/**
 * Game over de Prey (data/prey/gameOver.hx del mod, sin la rama de vidas del minijuego PreyMini): Sonic muerto
 * (prey-sonic-dead) fijo en pantalla en (980, 430), la camara pasa de 0,5 a 1,2 de zoom en 2 s mientras sube un
 * poco, y suena gameOverPrey al empezar el bucle (en el mod, una segunda musica con la normal callada; aqui la del
 * chart). Reintentar: gameOverPreyEnd con lo demas callado.
 */
class PreyGameOver extends GameOverCustom
{
	override function create()
	{
		var bf = sub.boyfriend;
		bf.scrollFactor.set();
		bf.setPosition(980, 430);
		FlxG.camera.target = null;
		FlxG.camera.scroll.set();
		FlxG.camera.zoom = 0.5;
		FlxTween.tween(FlxG.camera, {zoom: 1.2}, 2, {ease: FlxEase.cubeInOut});
		FlxTween.num(0, 1, 2, {ease: FlxEase.cubeInOut}, function(n:Float) bf.setPosition(980 - n * 50, 430 - n * 100));
	}

	static function muteSounds()
	{
		for (sound in FlxG.sound.list)
			if (sound != null && sound.playing) sound.volume = 0;
	}

	override function confirm()
		muteSounds();

	override function leave()
		muteSounds();
}
