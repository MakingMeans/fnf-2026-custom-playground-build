package objects.danmaku;

import backend.DanmakuData;
import objects.danmaku.DmPattern.DmMove;
import objects.danmaku.DmSprite.DmTarget;

/**
 * Una bala de un patron de ToD (DmPattern), como sus clases de entities/bullets: va recta con sus cambios de velocidad, o cae
 * (gravedad), o gira alrededor de donde salio (OrbitingBullet). Las burbujas, ademas, se pueden disparar.
 * Velocidades en pixeles de nuestro campo (los de ToD x DmPlayer.K); los dibujos y los radios de choque, los de ToD.
 *
 * 21/12/2026, para los castillos 4-14: la estela (LaserTrailBullet: deja puntos que matan y se apagan), el orbe que suelta estrellas
 * (SheddingOrbBullet), la flecha que frena, espera y gira (SpiralArrowheadBullet), la nota que zigzaguea, la flor que barre el campo,
 * la bala de canon (suelta arroz y estalla en laseres ovalados), el farol de Rumia, el arroz de fuente, el chi, la roca, la pluma,
 * la sombra que crece y la invisible (solo lleva una transformacion). Las que sueltan otras lo dicen en `emits`; las crea DanmakuState.
 */
class DmBullet extends DmTarget
{
	/** Las que apuntan hacia donde van (sus dibujos miran hacia arriba). */
	static final TURNING:Array<String> = ['arrowhead', 'jellybean', 'rice', 'feather', 'ovallaser'];
	static inline final BOUNCE_MARGIN:Float = 24;
	/** OrbitingBullet: se borra al pasar de este radio (pixeles de ToD); la estela, a 480. */
	static inline final ORBIT_MAX:Float = 320;
	static inline final TRAIL_MAX:Float = 480;
	/** ShadowBullet: crece de 4 a 96 pixeles en 3 s y no hace dano (tapa las balas). */
	static inline final SHADOW_MIN:Float = 4;
	static inline final SHADOW_MAX:Float = 96;
	static inline final SHADOW_GROW:Float = 3;
	/** BouncingIceCubeBullet: gravedad y vida. */
	static inline final CUBE_GRAVITY:Float = 150;
	static inline final CUBE_LIFE:Float = 9;
	/** GiantSnowflakeBullet: crece en 0,6 s; cerca de ella se va mas lento (radio de ToD). */
	static inline final FLAKE_GROW:Float = 0.6;
	public static inline final FLAKE_FREEZE:Float = 48;
	/** LaserTrailBullet: guarda las ultimas 100 posiciones (1,67 s a 60 por segundo); aqui, un punto cada 1/30 s que vive eso. */
	public static inline final TRAIL_LIFE:Float = 100 / 60;
	static inline final TRAIL_EVERY:Float = 1 / 30;
	/** Los colores de la estela (LaserTrailBullet.ts); los que no tiene, morados. */
	public static final TRAIL_COLORS:Map<String, Int> = ['purple' => 0xFFCC66FF, 'blue' => 0xFF66AAFF, 'red' => 0xFFFF6666, 'yellow' => 0xFFFFDD66,
		'orange' => 0xFFFF9966];
	static final ORB_COLORS:Array<String> = ['blue', 'yellow', 'orange', 'purple', 'cyan'];
	/** MusicNoteBullet: cambia de lado cada 0,8 s; 4 fotogramas a 0,22 s. */
	static inline final NOTE_ZIG:Float = 0.8;
	/** PurpleFlowerBullet: espera, barre a 700 de lado a lado y baja o sube 36 a 450. */
	static inline final FLOWER_PAUSE:Float = 1.5;
	static inline final FLOWER_SWEEP:Float = 700;
	static inline final FLOWER_STEP:Float = 36;
	static inline final FLOWER_STEP_SPEED:Float = 450;
	/** LanternBullet: cae a 28 y cada 6 s suelta su anillo. */
	static inline final LANTERN_FALL:Float = 28;
	static inline final LANTERN_EVERY:Float = 6;
	/** BurstShadowBullet: crece de 12 a 128 en 4,5 s; al salirse espera 1 s y se apaga en 1,5. */
	static inline final BURST_MIN:Float = 12;
	static inline final BURST_MAX:Float = 128;
	static inline final BURST_GROW:Float = 4.5;

	public var pattern:DmPattern;
	public var kind:String;
	public var radius:Float = 4;
	public var dir:Float = 0; // radianes
	public var speed:Float = 80; // la de ToD a la que va (o va a llegar)
	public var vx:Float = 0;
	public var vy:Float = 0;
	public var age:Float = 0;
	public var grazed:Bool = false;
	/** El disparo del patron del que salio (las transformaciones giran con el). */
	public var shot:Int = 0;
	/** > 0: burbuja, que se parte a disparos (3 la grande, 2 la mediana y 1 la pequena). */
	public var bubble:Int = 0;
	/** No hace dano ni se roza: la sombra de Rumia. */
	public var harmless:Bool = false;
	/** Segundos que le quedan de aparecer (`appear` de su patron): grande y transparente, se encoge hasta su tamano; mientras, ni dana ni se roza. */
	public var appearing:Float = 0;
	/** > 0: cerca de ella (este radio, de ToD) se va mas lento. */
	public var freeze:Float = 0;
	/** Caida en pixeles de ToD por segundo al cuadrado. */
	public var gravity:Float = 0;
	/** Segundos que puede estar fuera del campo sin borrarse. */
	public var noBounds:Float = 0;
	/** Cuantas balas tiene que soltar ahora (estela, estrellas, arroz del canon, anillos del farol). */
	public var emits:Int = 0;
	/** La bala de canon acaba de estallar: laseres, onda y fuego. */
	public var exploded:Bool = false;
	/** > 0: choque en capsula (el laser ovalado): segmento de esta media longitud (ToD) a lo largo de `dir`. */
	public var capsule:Float = 0;
	/** El segmento de `capsule` va de traves a la marcha (el tajo de Youmu) y no a lo largo. */
	public var across:Bool = false;
	/** El color de la estela o del orbe (las que sueltan otras se lo pasan). */
	public var tone:String = '';

	var spin:Float = 0; // grados por segundo
	var turning:Bool = false;
	var bounceMargin:Float = -1; // >= 0: rebota en los lados
	var life:Float = 0; // > 0: se borra a los tantos segundos
	var grow:Float = 0; // > 0: crece en tantos segundos
	var shadow:Bool = false;
	/** Grados que se suman al rumbo en las que apuntan: +90 si el dibujo mira hacia arriba, -90 si mira hacia abajo. */
	var turnOff:Float = 90;

	// cambios de velocidad (setupSpeedProfile de Bullet.ts)
	var accelDir:Float = 0;
	var segments:Array<Float> = null; // [velocidad, segundos, ...] en pixeles de ToD
	var segIndex:Int = 0;
	var segTime:Float = 0;
	var segFrom:Float = 0;

	// la transformacion
	var morphing:Bool = false;
	var morphStarted:Bool = false;
	var morphTimer:Float = 0;
	public var morphShots:Int = 0;

	// la orbita
	var orbiting:Bool = false;
	public var orbitX:Float = 0;
	public var orbitY:Float = 0;
	var orbitAngle:Float = 0;
	var orbitRadius:Float = 0;
	var orbitSpin:Float = 0;
	var orbitGrow:Float = 0;
	var orbitMax:Float = ORBIT_MAX;

	// lo que suelta cada tanto (estela, orbe, canon, farol)
	var emitEvery:Float = 0;
	var emitTimer:Float = 0;
	public var emitLeft:Int = -1; // -1: sin fin
	/** Las veces que ya ha soltado (el indice de la siguiente). */
	public var emitted:Int = 0;
	/** El orbe que suelta estrellas: cuanto esperan, a que van, en cuanto llegan y, si barre, su angulo. */
	public var star:Array<Float> = null; // [espera, velocidad, segundos, base, paso] (base = NaN: hacia fuera del centro)
	/** Bala de canon y farol: sus numeros (CannonballBullet.ts y Rumia.ts). */
	public var cfg:Dynamic = null;
	var fuse:Float = 0;

	// esperar quieta y salir (la estrella del orbe)
	var waitLeft:Float = 0;
	var waitSpeed:Float = 0;
	var waitRamp:Float = 0;

	// la flecha en espiral
	var spiralOn:Bool = false;
	var spiralCfg:Array<Float>; // [velocidad, frena, espera, cx, cy, giro, abre, dura, tau]
	var spiralFinal:String;
	var spiralPhase:Int = 0;
	var spiralTime:Float = 0;

	// la flor
	var flowerOn:Bool = false;
	var flowerState:Int = 0; // 0 espera, 1 barre, 2 baja/sube
	var flowerTimer:Float = 0;
	var flowerLeft:Bool = true;
	var flowerDown:Float = 1;
	var flowerTo:Float = 0;

	// el arroz de fuente
	var fountainOn:Bool = false;
	var fountainVx:Float = 0;
	var fountainDecel:Float = 1;
	var fountainFloor:Float = 0;
	var fountainMax:Float = 120;

	// la nota
	var zigTimer:Float = 0;

	/** A donde apuntan las que se giran a mitad (`moves` con `aim`): quien juega. Lo pone DanmakuState en cada paso. */
	public static var targetX:Float = 0;
	public static var targetY:Float = 0;
	/** 1 o -1: el lado del espejo en el que salio (sus curvas y sus giros van al reves). */
	public var hand:Float = 1;
	/** La mano de la siguiente que nazca (DmEngine.shotFrom): tiene que saberla antes de su primer paso. */
	public static var nextHand:Float = 1;
	/** Que disparo de su grupo es (para los `moves` con `sync`), y el de la siguiente que nazca. */
	public var order:Int = 0;
	public static var nextOrder:Int = 0;
	/** Las veces que aun puede rebotar en los lados o arriba. */
	var bounces:Int = 0;
	/** Lo que tiene que soltar ahora (un `emit` de sus `moves`); lo hace y lo vacia DanmakuState, que la borra si `ending`. */
	public var release:DmPattern = null;
	public var ending:Bool = false;
	var course:Array<DmMove> = null; // sus `moves` (FlxSprite ya tiene un `moves`)
	var moveIndex:Int = 0;
	var moveTime:Float = -1; // < 0: el tramo no ha empezado
	var moveFrom:Float = 0;
	var pace:Float = 0;

	// la sombra que estalla
	var burstOut:Float = -1;

	public function start(pattern:DmPattern, x:Float, y:Float, dir:Float, speed:Float)
	{
		this.pattern = pattern;
		this.dir = dir;
		this.speed = speed;
		kind = pattern.bullet;
		cx = x;
		cy = y;
		vx = Math.cos(dir) * speed * DmPlayer.K;
		vy = Math.sin(dir) * speed * DmPlayer.K;
		age = 0;
		shot = emits = emitted = 0;
		across = grazed = harmless = shadow = orbiting = exploded = spiralOn = flowerOn = fountainOn = false;
		freeze = gravity = life = grow = capsule = emitEvery = emitTimer = waitLeft = fuse = 0;
		emitLeft = -1;
		star = null;
		cfg = null;
		burstOut = -1;
		orbitMax = ORBIT_MAX;
		noBounds = pattern.noBoundsTime;
		appearing = pattern.appear;
		bounceMargin = -1;
		if (frosted) setColorTransform();
		frosted = false;
		alpha = 1;
		visible = true;
		color = FlxColor.WHITE;
		size(1);
		spin = 0;
		turnOff = 90;
		var cels:Array<String> = null;
		var rate:Float = 0;
		tone = pattern.color;
		turning = TURNING.contains(kind);
		bubble = kind.startsWith('bubble') ? 3 : 0;
		// radio de choque de cada una en ToD (Math.min(ancho, alto) / 2 - 2 si la clase no dice otro)
		radius = switch (kind)
		{
			case 'orb', 'lasertrail', 'lantern': 10;
			case 'sunflower', 'sunflower_bounce', 'purpleflower': 18;
			case 'ball', 'arrowhead', 'chi': 4;
			case 'rice': 2;
			case 'star': 6;
			case 'icecube', 'icecube_bounce': 8;
			case 'giantsnowflake': 12;
			case 'musicnote', 'rock': 9;
			case 'feather': 2;
			case 'cannonball': 6;
			case 'ovallaser': 8;
			default: 3;
		};
		var frame:String = kind + '_' + pattern.color;
		switch (kind)
		{
			case 'sunflower', 'sunflower_bounce':
				frame = 'sunflower';
				spin = 172;
				if (kind == 'sunflower_bounce') bounceMargin = BOUNCE_MARGIN;
			case 'star':
				frame = 'star_yellow';
				spin = 3 * 180 / Math.PI;
			case 'icecube':
				frame = 'icecube';
				spin = 0.8 * 180 / Math.PI;
			case 'icecube_bounce':
				frame = 'icecube';
				spin = 1.2 * 180 / Math.PI;
				gravity = CUBE_GRAVITY;
				bounceMargin = 10 * DmPlayer.K;
				life = CUBE_LIFE;
			case 'giantsnowflake':
				frame = 'giantsnowflake';
				spin = 0.9 * 180 / Math.PI;
				grow = FLAKE_GROW;
				freeze = FLAKE_FREEZE;
			case 'shadow':
				frame = 'shadow';
				shadow = harmless = true;
				radius = 0;
			case 'burstshadow':
				frame = 'shadow';
				harmless = true;
				radius = 0;
				noBounds = 9999;
			case 'invisible':
				frame = 'spark';
				harmless = true;
				radius = 0;
				visible = false;
			case 'lasertrail':
				tone = ORB_COLORS.contains(pattern.color) ? pattern.color : 'purple';
				frame = 'orb_' + tone;
				emitEvery = TRAIL_EVERY;
			case 'traildot':
				frame = 'traildot';
				life = TRAIL_LIFE;
				grazed = true; // la estela no se roza (serian 30 roces por segundo)
				color = TRAIL_COLORS.exists(pattern.color) ? TRAIL_COLORS.get(pattern.color) : TRAIL_COLORS.get('purple');
			case 'feather', 'purpleflower', 'cannonball', 'ovallaser':
				frame = kind;
				if (kind == 'purpleflower') spin = 0.6 * 180 / Math.PI;
				if (kind == 'ovallaser') capsule = 22;
			case 'rock':
				frame = 'rock';
				spin = 2.5 * 180 / Math.PI;
			case 'chi':
				frame = 'chi_1';
			case 'musicnote':
				cels = ['musicnote_0', 'musicnote_1', 'musicnote_2', 'musicnote_3'];
				rate = 0.22;
				frame = cels[0];
				zigTimer = 0;
			case 'lantern':
				cels = [for (i in 0...19) 'lantern_$i'];
				rate = 0.16;
				frame = cels[0];
			default:
		}
		course = pattern.moves;
		moveIndex = 0;
		moveTime = -1;
		pace = speed;
		hand = nextHand;
		order = nextOrder;
		bounces = pattern.bounces;
		release = null;
		ending = false;
		if (bubble > 0) setBubble(3);
		else if (cels != null) animate(cels, rate);
		else frameTo(frame);
		if (pattern.skin != '') dressUp();
		angle = spin != 0 ? FlxG.random.float(0, 360) : 0;
		if (turning) angle = dir * 180 / Math.PI + turnOff;

		// la aceleracion: speedProfile o initSpeed y accelTime (las cuentas en pixeles de ToD, como los JSON)
		segments = null;
		if (pattern.profile.length > 0) setupProfile(dir, speed, pattern.profile);
		else if (pattern.hasAccel) setupProfile(dir, pattern.initSpeed, [speed, pattern.accelTime]);
		morphing = pattern.morph != null;
		morphStarted = false;
		morphTimer = 0;
		morphShots = 0;
		sizeUp();
		place();
	}

	/** La niebla de nacer de Touhou: casi tres veces mas grande y casi transparente, y se cierra hasta ser ella. */
	override public function draw()
	{
		if (appearing <= 0 || pattern == null || pattern.appear <= 0)
		{
			super.draw();
			return;
		}
		var k:Float = Math.min(1, appearing / pattern.appear);
		var size:Float = 1 + 1.8 * k * k;
		var sx:Float = scale.x;
		var sy:Float = scale.y;
		var a:Float = alpha;
		scale.set(sx * size, sy * size);
		alpha = a * (0.15 + 0.85 * (1 - k) * (1 - k));
		super.draw();
		scale.set(sx, sy);
		alpha = a;
	}

	/** El dibujo de GPT del patron: la animacion lleva ya su giro, y apunta si la pieza tiene direccion. */
	function dressUp()
	{
		var info:Dynamic = wearSkin(pattern.skin);
		if (info == null) return;
		spin = 0;
		var face:Int = info.face;
		turning = face != 0;
		turnOff = face < 0 ? -90 : 90;
		size(pattern.skinScale);
		// las piezas alargadas (tajo, bambu y lanza de Remilia) chocan como un palo
		var half:Float = DanmakuData.num(info, 'half', 0);
		if (half > 0)
		{
			capsule = half * pattern.skinScale;
			across = info.across == true;
		}
		// si el dibujo es mas pequeno que el circulo de choque de las grandes, el circulo encoge con el
		if (radius > 4) radius = Math.min(radius, Math.max(4, DanmakuData.num(info, 'size', 16) * pattern.skinScale / 2 - 2));
	}

	function setupProfile(dir:Float, from:Float, segs:Array<Float>)
	{
		accelDir = dir;
		segments = segs;
		segIndex = 0;
		segTime = 0;
		segFrom = from;
		vx = Math.cos(dir) * from * DmPlayer.K;
		vy = Math.sin(dir) * from * DmPlayer.K;
	}

	/** Sin aceleracion ni transformacion (las de la lluvia y las que caen: ToD las crea sin spawnWithAccel). */
	public function plain()
	{
		segments = null;
		morphing = false;
	}

	public function fall(gravity:Float)
	{
		plain();
		this.gravity = gravity;
	}

	/** Otro color del mismo tipo (el arroz de fuente y el enjambre cambian de color en cada bala). */
	public function paint(color:String)
	{
		tone = color;
		if (pattern.skin == '') frameTo(kind + '_' + color);
	}

	/** El dibujo del chi de cada pared (chi1-chi6). */
	public function variant(v:Int)
	{
		frameTo('chi_' + (v % 6 + 1));
	}

	/** OrbitingBullet: gira alrededor de (x, y) a `spinRate` radianes por segundo y se abre a `growRate` pixeles de ToD por segundo. */
	public function orbit(x:Float, y:Float, angle:Float, spinRate:Float, growRate:Float)
	{
		plain();
		orbiting = true;
		orbitX = x;
		orbitY = y;
		orbitAngle = angle;
		orbitRadius = 0;
		orbitSpin = spinRate;
		orbitGrow = growRate * DmPlayer.K;
		if (kind == 'lasertrail')
		{
			orbitMax = TRAIL_MAX;
			return;
		}
		// ToD las pinta de 12 (16 la estrella) y les da un radio de max(5, tamano / 2 - 2)
		radius = kind == 'star' ? 6 : 5;
		if (kind == 'orb') scale.set(12 / frameWidth, 12 / frameHeight);
	}

	/**
	 * SheddingOrbBullet: un orbe amarillo que gira y se abre como `orbit` y cada `every` s deja una estrella quieta; a las `count` se va.
	 * La estrella espera `wait` s y sale hacia fuera del centro (o, si barre, a base + n * paso) llegando a `starSpeed` en `ramp` s.
	 */
	public function shed(x:Float, y:Float, angle:Float, spinRate:Float, growRate:Float, every:Float, count:Int, wait:Float, starSpeed:Float,
			ramp:Float, sweepBase:Float, sweepStep:Float)
	{
		plain();
		frameTo('orb_yellow');
		radius = 10;
		spin = 2 * 180 / Math.PI;
		if (pattern.skin != '') dressUp();
		orbiting = true;
		orbitX = x;
		orbitY = y;
		orbitAngle = angle;
		orbitRadius = 0;
		orbitSpin = spinRate;
		orbitGrow = growRate * DmPlayer.K;
		orbitMax = TRAIL_MAX;
		emitEvery = every;
		emitLeft = count;
		star = [wait, starSpeed, ramp, sweepBase, sweepStep];
	}

	/** DelayedRadialStar / DelayedDirectionalStar: quieta `wait` s (sin borrarse fuera) y luego sale hacia `dir` de 0 a `to` en `ramp` s. */
	public function waitThenGo(dir:Float, wait:Float, to:Float, ramp:Float)
	{
		plain();
		this.dir = dir;
		vx = vy = 0;
		waitLeft = wait;
		waitSpeed = to;
		waitRamp = ramp;
		noBounds = wait;
	}

	/** SpiralArrowheadBullet: frena hasta pararse, espera, cambia de color y gira alrededor de (ocx, ocy) mientras se abre. */
	public function spiral(decel:Float, hold:Float, ocx:Float, ocy:Float, w:Float, vr:Float, duration:Float, tau:Float, finalColor:String)
	{
		plain();
		spiralOn = true;
		spiralCfg = [speed, decel, hold, ocx, ocy, w, vr * DmPlayer.K, duration, tau];
		spiralFinal = finalColor;
		spiralPhase = 0;
		spiralTime = 0;
		radius = 4;
	}

	/** PurpleFlowerBullet: sale de fuera por la derecha, arriba, y barre el campo de lado a lado bajando 36 cada vez. */
	public function flower(fieldW:Float)
	{
		plain();
		flowerOn = true;
		flowerState = 0;
		flowerTimer = 0;
		flowerLeft = true;
		flowerDown = 1;
		cx = 284 * DmPlayer.K;
		cy = 36 * DmPlayer.K;
		vx = vy = 0;
		noBounds = 1e9;
	}

	/** FountainRiceBullet: el empuje de lado se apaga en `decel` s hasta `floor` y cae con gravedad hasta `vyMax`. */
	public function fountain(decel:Float, floor:Float, g:Float, vyMax:Float)
	{
		plain();
		fountainOn = true;
		fountainVx = vx;
		fountainDecel = decel;
		fountainFloor = floor;
		gravity = g;
		fountainMax = vyMax * DmPlayer.K;
	}

	/** CannonballBullet: suelta helices de arroz naranja y a los `lifetime` s estalla (lo hace DanmakuState con `cfg`). */
	public function cannon(c:Dynamic)
	{
		plain();
		kind = 'cannonball';
		frameTo('cannonball');
		radius = 6;
		turning = false;
		angle = 0;
		cfg = c;
		emitEvery = DmPattern.field(c, 'helixInterval', 0.15);
		fuse = DmPattern.field(c, 'lifetime', 2);
		noBounds = fuse + 1;
	}

	/** LanternBullet: cae a 28 y cada 6 s suelta su anillo de arroz (y bolas en dificil); no se gasta. */
	public function lantern(c:Dynamic)
	{
		plain();
		cfg = c;
		vx = 0;
		vy = LANTERN_FALL * DmPlayer.K;
		emitEvery = LANTERN_EVERY;
		noBounds = 3;
	}

	public function setBubble(size:Int)
	{
		bubble = size;
		hp = size;
		radius = size == 3 ? 6 : (size == 2 ? 4.5 : 3);
		frameTo(size == 3 ? 'bubble_big' : (size == 2 ? 'bubble_medium' : 'bubble_small'));
	}

	/** Pixeles de nuestro campo por segundo. */
	public inline function velocityNow():Float
		return Math.sqrt(vx * vx + vy * vy);

	/**
	 * Lo que tiene que soltar ahora su transformacion: cuantas balas nuevas (las numeradas desde morphShots - n). Cuando acaba, la bala
	 * se borra si morphDeactivate (Bullet.ts).
	 */
	public function morphStep(dt:Float):Int
	{
		if (!morphing) return 0;
		var m:DmPattern = pattern.morph;
		if (!morphStarted)
		{
			if (age < pattern.morphDelay) return 0;
			morphStarted = true;
			morphTimer = 0;
			if (m.type != 'helix')
			{
				morphing = false;
				morphShots = 1;
				return 1;
			}
		}
		morphTimer += dt;
		var n:Int = 0;
		while (morphTimer >= m.interval && morphShots < m.shots)
		{
			morphTimer -= m.interval;
			morphShots++;
			n++;
		}
		if (morphShots >= m.shots) morphing = false;
		return n;
	}

	public inline function morphDone():Bool
		return !morphing && morphStarted;

	public function fly(dt:Float, fieldW:Float)
	{
		age += dt;
		emits = 0;
		if (orbiting)
		{
			orbitAngle += orbitSpin * dt;
			orbitRadius += orbitGrow * dt;
			cx = orbitX + Math.cos(orbitAngle) * orbitRadius;
			cy = orbitY + Math.sin(orbitAngle) * orbitRadius;
			dir = orbitAngle + (orbitSpin >= 0 ? Math.PI / 2 : -Math.PI / 2);
			if (turning) angle = dir * 180 / Math.PI + turnOff;
			if (orbitRadius > orbitMax * DmPlayer.K) kill();
		}
		else if (spiralOn) flySpiral(dt);
		else if (flowerOn) flyFlower(dt);
		else
		{
			if (waitLeft > 0)
			{
				waitLeft -= dt;
				if (waitLeft <= 0) setupProfile(dir, 0, [waitSpeed, waitRamp]);
			}
			if (course != null && (moveIndex < course.length || age <= dt)) flyMoves(dt);
			if (gravity != 0) vy += gravity * DmPlayer.K * dt;
			if (fountainOn)
			{
				var t:Float = age / fountainDecel;
				vx = fountainVx * (t < 1 ? 1 - t * (1 - fountainFloor) : fountainFloor);
				if (vy > fountainMax) vy = fountainMax;
			}
			if (kind == 'musicnote')
			{
				zigTimer += dt;
				while (zigTimer >= NOTE_ZIG)
				{
					zigTimer -= NOTE_ZIG;
					vx = -vx;
				}
			}
			if (segments != null && segIndex * 2 < segments.length)
			{
				var to:Float = segments[segIndex * 2];
				var time:Float = segments[segIndex * 2 + 1];
				segTime += dt;
				var v:Float = time <= 0 ? to : segFrom + (to - segFrom) * Math.min(1, segTime / time);
				vx = Math.cos(accelDir) * v * DmPlayer.K;
				vy = Math.sin(accelDir) * v * DmPlayer.K;
				if (time <= 0 || segTime >= time)
				{
					segFrom = to;
					segIndex++;
					segTime = 0;
				}
			}
			if (fuse > 0 && age >= fuse && !exploded)
			{
				exploded = true;
				vx = vy = 0;
			}
			cx += vx * dt;
			cy += vy * dt;
			if (bounces > 0) bounceOff(fieldW);
			if (bounceMargin >= 0)
			{
				if (cx < bounceMargin && vx < 0)
				{
					cx = bounceMargin;
					vx = -vx;
				}
				else if (cx > fieldW - bounceMargin && vx > 0)
				{
					cx = fieldW - bounceMargin;
					vx = -vx;
				}
			}
			if (gravity != 0 || bounceMargin >= 0 || fountainOn) dir = Math.atan2(vy, vx);
			if (turning && (fountainOn || gravity != 0) && velocityNow() > 1) angle = dir * 180 / Math.PI + turnOff;
		}
		// lo que suelta cada tanto
		if (emitEvery > 0 && !exploded && (emitLeft < 0 || emitted < emitLeft))
		{
			emitTimer += dt;
			while (emitTimer >= emitEvery && (emitLeft < 0 || emitted + emits < emitLeft))
			{
				emitTimer -= emitEvery;
				emits++;
			}
		}
		if (kind == 'traildot')
		{
			var t:Float = Math.min(1, age / TRAIL_LIFE);
			radius = 10 * (1 - 0.8 * t);
			var size:Float = 18 * (1 - t) + 0.5 * t;
			scale.set(size / frameWidth, size / frameWidth);
			alpha = 1 - 0.97 * t;
		}
		if (kind == 'burstshadow' && burstOut < 0 && (cx < -128 || cx > fieldW + 128 || cy < -128 || cy > 500)) burstOut = 0;
		if (burstOut >= 0)
		{
			burstOut += dt;
			alpha = burstOut < 1 ? 1 : Math.max(0, 1 - (burstOut - 1) / 1.5);
			if (burstOut >= 2.5) kill();
		}
		tick(dt);
		if (life > 0 && age >= life) kill();
		if (spin != 0) angle += spin * dt;
		if (noBounds > 0) noBounds -= dt;
		sizeUp();
		place();
	}

	/** `bounces`: al tocar un lado o el techo, sale reflejada. */
	function bounceOff(fieldW:Float)
	{
		if ((cx < 0 && vx < 0) || (cx > fieldW && vx > 0))
		{
			cx = cx < 0 ? 0 : fieldW;
			vx = -vx;
			dir = Math.PI - dir;
		}
		else if (cy < 0 && vy < 0)
		{
			cy = 0;
			vy = -vy;
			dir = -dir;
		}
		else return;
		bounces--;
		if (turning) angle = dir * 180 / Math.PI + turnOff;
	}

	static var FROST:Map<String, Array<DmMove>> = new Map();
	var frosted:Bool = false;

	/** Cirno la congela: blanca y quieta `hold` segundos; luego se va por donde le da, cada vez mas deprisa hasta `to`. */
	public function frostOver(hold:Float, to:Float)
	{
		plain();
		var key:String = '$hold/$to';
		if (!FROST.exists(key)) FROST.set(key, [new DmMove({set: 0, time: hold}), new DmMove({aim: true, jitter: Math.PI, set: 0, time: 1.8, to: to})]);
		course = FROST.get(key);
		moveIndex = 0;
		moveTime = -1;
		orbiting = spiralOn = flowerOn = fountainOn = false;
		gravity = waitLeft = emitEvery = 0;
		bounces = 0;
		bounceMargin = -1;
		vx = vy = 0;
		frosted = true;
		setColorTransform(0.45, 0.45, 0.45, alpha, 130, 140, 150);
	}

	/** Otro color u otro dibujo a mitad de vuelo; lo demas sigue igual. */
	function redress(color:String, skin:String)
	{
		pattern = pattern.dyed(color != '' ? color : pattern.color, skin != '' ? skin : pattern.skin);
		tone = pattern.color;
		if (pattern.skin != '') dressUp();
		else if (kind != 'star') frameTo(kind + '_' + pattern.color);
		if (turning) angle = dir * 180 / Math.PI + turnOff;
	}

	/** Sus `moves`, uno detras de otro (DmMove). Los que no duran nada se hacen seguidos en el mismo paso. */
	function flyMoves(dt:Float)
	{
		while (moveIndex < course.length)
		{
			var m:DmMove = course[moveIndex];
			if (moveTime < 0)
			{
				moveTime = 0;
				if (m.aim) dir = Math.atan2(targetY - cy, targetX - cx) + m.turn * hand;
				else if (!Math.isNaN(m.head)) dir = m.head;
				else dir += m.turn * hand;
				if (m.jitter > 0) dir += (FlxG.random.float() * 2 - 1) * m.jitter;
				if (!Math.isNaN(m.set)) pace = m.set;
				else if (!Math.isNaN(m.setMul)) pace = speed * m.setMul;
				moveFrom = pace;
				if (m.color != '' || m.skin != '') redress(m.color, m.skin);
				if (m.emit != null) release = m.emit;
				if (m.end) ending = true;
			}
			var goal:Float = !Math.isNaN(m.to) ? m.to : (!Math.isNaN(m.mul) ? speed * m.mul : moveFrom);
			var lasts:Float = m.sync == 0 ? m.time : m.time - m.sync * order;
			if (lasts <= 0)
			{
				if (goal != moveFrom) pace = goal;
				moveIndex++;
				moveTime = -1;
				if (release != null) break; // lo suelta donde esta, antes de seguir
				continue;
			}
			moveTime += dt;
			if (m.force != 0)
			{
				var ax:Float = Math.cos(dir) * pace + Math.cos(m.pull) * m.force * dt;
				var ay:Float = Math.sin(dir) * pace + Math.sin(m.pull) * m.force * dt;
				pace = Math.sqrt(ax * ax + ay * ay);
				if (pace > 0.01) dir = Math.atan2(ay, ax);
				if (m.max > 0 && pace > m.max) pace = m.max;
			}
			else
			{
				if (m.curve != 0) dir += m.curve * hand * dt;
				if (goal != moveFrom) pace = moveFrom + (goal - moveFrom) * Math.min(1, moveTime / lasts);
			}
			if (moveTime >= lasts)
			{
				moveIndex++;
				moveTime = -1;
			}
			break;
		}
		vx = Math.cos(dir) * pace * DmPlayer.K;
		vy = Math.sin(dir) * pace * DmPlayer.K;
		if (turning) angle = dir * 180 / Math.PI + turnOff;
	}

	function flySpiral(dt:Float)
	{
		var c:Array<Float> = spiralCfg;
		spiralTime += dt;
		var decel:Float = c[1];
		var hold:Float = c[2];
		if (spiralPhase == 0)
		{
			if (spiralTime < decel)
			{
				var v:Float = c[0] * (1 - spiralTime / decel) * DmPlayer.K;
				cx += Math.cos(dir) * v * dt;
				cy += Math.sin(dir) * v * dt;
				return;
			}
			spiralPhase = 1;
		}
		if (spiralPhase == 1)
		{
			if (spiralTime < decel + hold) return;
			spiralPhase = 2;
			paint(spiralFinal);
			vx = vy = 0;
			spiralTime = decel + hold;
			return;
		}
		// la orbita: la velocidad se va acercando a la ideal (giro + apertura) con exp(-t / tau)
		var oe:Float = spiralTime - decel - hold;
		if (oe >= c[7])
		{
			kill();
			return;
		}
		var ox:Float = c[3];
		var oy:Float = c[4];
		var r:Float = Math.sqrt((cx - ox) * (cx - ox) + (cy - oy) * (cy - oy));
		var th:Float = Math.atan2(cy - oy, cx - ox);
		var g:Float = Math.exp(-oe / c[8]);
		var ix:Float = c[5] * r * -Math.sin(th) + c[6] * Math.cos(th);
		var iy:Float = c[5] * r * Math.cos(th) + c[6] * Math.sin(th);
		vx = vx * (1 - g) + ix * g;
		vy = vy * (1 - g) + iy * g;
		cx += vx * dt;
		cy += vy * dt;
		if (vx != 0 || vy != 0) angle = Math.atan2(vy, vx) * 180 / Math.PI + turnOff;
	}

	function flyFlower(dt:Float)
	{
		var k:Float = DmPlayer.K;
		switch (flowerState)
		{
			case 0:
				flowerTimer += dt;
				if (flowerTimer >= FLOWER_PAUSE)
				{
					flowerState = 1;
					flowerTo = (flowerLeft ? -28 : 284) * k;
					flowerLeft = !flowerLeft;
				}
			case 1:
				var step:Float = FLOWER_SWEEP * k * dt;
				if (Math.abs(flowerTo - cx) <= step)
				{
					cx = flowerTo;
					flowerState = 2;
					var next:Float = cy + FLOWER_STEP * k * flowerDown;
					if (next < 36 * k || next > 252 * k) flowerDown = -flowerDown;
					flowerTo = cy + FLOWER_STEP * k * flowerDown;
				}
				else cx += flowerTo > cx ? step : -step;
			case 2:
				var step:Float = FLOWER_STEP_SPEED * k * dt;
				if (Math.abs(flowerTo - cy) <= step)
				{
					cy = flowerTo;
					flowerState = 0;
					flowerTimer = 0;
				}
				else cy += flowerTo > cy ? step : -step;
		}
	}

	/** Las que crecen: la sombra (de 4 a 96 pixeles), la sombra que estalla (de 12 a 128) y el copo gigante. */
	function sizeUp()
	{
		if (shadow)
		{
			var size:Float = SHADOW_MIN + (SHADOW_MAX - SHADOW_MIN) * Math.min(1, age / SHADOW_GROW);
			scale.set(size / frameWidth, size / frameWidth);
		}
		else if (kind == 'burstshadow')
		{
			var size:Float = BURST_MIN + (BURST_MAX - BURST_MIN) * Math.min(1, age / BURST_GROW);
			scale.set(size / frameWidth, size / frameWidth);
		}
		else if (grow > 0)
		{
			var k:Float = Math.max(0.01, Math.min(1, age / grow));
			size(k);
		}
	}
}
