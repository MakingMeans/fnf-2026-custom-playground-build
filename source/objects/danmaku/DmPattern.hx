package objects.danmaku;

import backend.DanmakuData;

/**
 * Un patron de balas de Touhou Tales of Danmaku (PatternEngine.ts de Nyux, MIT), con los numeros de sus JSON: angulos en radianes,
 * velocidades en pixeles de ToD por segundo y tiempos en segundos. Los trae data/danmaku/patterns.json (tools/build_danmaku.py).
 *
 * Tipos: circle (un anillo, que gira `rotStep` + `ringAngleStep` en cada disparo), helix (`count` brazos que recorren `sweepAngle` en
 * `maxShots` disparos), aimed, spread (abanico apuntado), stream, fixed (angulos fijos), rose (brazos que giran en los dos sentidos),
 * volley (varias a la vez cada una `deltaSpeed` mas rapida), volley-spread, volley-circle, circle-fan, burst (`count` seguidas),
 * orbit (giran alrededor de donde salen y se abren), gravity (salen hacia arriba y caen), rain (desde arriba, en x al azar).
 * 21/12/2026: las de Rumia y Cirno (orbit, fixed, rose, volley-circle, gravity, rain y las transformaciones de todos los tipos), y las
 * de los castillos 4-14: la estela (orbit y spread con `lasertrail`), star-shed-orbit y sweep-shed-orbit (orbes que sueltan estrellas),
 * orbiting-spiral, lullaby-laser y laser-circle (los laseres, que crea DanmakuState), cannonball, rice-thread-spray (fuente de arroz de
 * colores), qi-wall (pared de chi con huecos) y edge-swarm (bolas que entran por los bordes).
 */
class DmPattern
{
	public var raw:Dynamic;
	public var type:String;
	public var bullet:String;
	/** Otro dibujo (de data/danmaku/bullets.json) para la misma bala: el choque, el giro y el rebote siguen siendo los de `bullet`. */
	public var skin:String;
	public var skinScale:Float;
	public var color:String;
	public var count:Int;
	public var streams:Int;
	public var speed:Float;
	public var deltaSpeed:Float;
	public var spread:Float;
	public var startAngle:Float;
	public var step:Float; // lo que gira de un disparo al siguiente
	public var delay:Float;
	public var cooldown:Float;
	public var maxShots:Int;
	public var burstInterval:Float;
	public var speedVariance:Float;
	/** Cambios de velocidad de la bala: [velocidad, segundos, velocidad, segundos...]. */
	public var profile:Array<Float> = [];
	/** Con `accelTime`, la bala sale a `initSpeed` y llega a la suya en ese tiempo. */
	public var initSpeed:Float;
	public var accelTime:Float;
	public var hasAccel:Bool;
	/** Segundos en los que la bala no desaparece aunque salga del campo. */
	public var noBoundsTime:Float;
	/** orbit: radianes por segundo y pixeles de ToD por segundo hacia fuera. */
	public var angularVel:Float;
	public var radialVel:Float;
	/** gravity: aceleracion hacia abajo (pixeles de ToD por segundo al cuadrado). */
	public var gravity:Float;

	/** A los `morphDelay` segundos la bala se convierte en otras (morphConfig): las suelta de una vez o, si es una helice, una cada `interval`. */
	public var morphDelay:Float;
	public var morph:DmPattern;
	public var morphDeactivate:Bool;
	/** Solo en las transformaciones: cuantas veces suelta la helice y cada cuanto. */
	public var shots:Int;
	public var interval:Float;
	public var rotStep:Float;
	public var sweepAngle:Float;

	public function new(d:Dynamic, isMorph:Bool = false)
	{
		raw = d;
		type = DanmakuData.str(d, 'type', 'circle');
		bullet = DanmakuData.str(d, 'bullet', 'ball');
		color = DanmakuData.str(d, 'color', 'blue');
		skin = DanmakuData.str(d, 'skin', '');
		skinScale = DanmakuData.num(d, 'skinScale', 1);
		var defCount:Int = isMorph ? 8 : switch (type)
		{
			case 'helix': 2;
			case 'circle', 'circle-fan', 'orbit', 'volley-circle', 'laser-circle': 8;
			case 'orbiting-spiral': 4;
			case 'fixed', 'rain', 'rose', 'edge-swarm': 1;
			case 'volley', 'gravity': 5;
			case 'burst': 4;
			default: 3;
		};
		// los que cambian con la dificultad (countByDifficulty): la normal, la de todos los castillos
		var byDiff:Dynamic = Reflect.field(d, 'countByDifficulty');
		if (byDiff != null) defCount = Std.int(DanmakuData.num(byDiff, 'NORMAL', defCount));
		count = Std.int(Math.max(1, DanmakuData.num(d, 'count', defCount)));
		streams = Std.int(DanmakuData.num(d, 'streams', type == 'volley-spread' || type == 'volley-circle' ? 5 : (type == 'stream' ? 2 : 3)));
		speed = DanmakuData.num(d, 'speed', 80);
		deltaSpeed = DanmakuData.num(d, 'deltaSpeed', 20);
		spread = DanmakuData.num(d, 'spread', switch (type)
		{
			case 'circle-fan': 0.2;
			case 'burst', 'fixed': 0;
			case 'gravity': Math.PI;
			case 'rose': 0.1;
			default: 0.3;
		});
		startAngle = DanmakuData.num(d, 'startAngle', 0);
		delay = DanmakuData.num(d, 'delay', 0);
		cooldown = DanmakuData.num(d, 'cooldown', type == 'burst' ? 2 : 1);
		maxShots = Std.int(DanmakuData.num(d, 'maxShots', 0));
		rotStep = DanmakuData.num(d, 'rotStep', type == 'rose' ? 0.05 : 0);
		sweepAngle = DanmakuData.num(d, 'sweepAngle', Math.PI * 2);
		step = type == 'helix' ? DanmakuData.num(d, 'angleStep', sweepAngle / Math.max(1, maxShots))
			: (type == 'circle' ? rotStep + DanmakuData.num(d, 'ringAngleStep', 0) : rotStep);
		burstInterval = DanmakuData.num(d, 'burstInterval', 0.1);
		speedVariance = DanmakuData.num(d, 'speedVariance', 0);
		for (part in DanmakuData.list(d, 'speedProfile'))
		{
			profile.push(DanmakuData.num(part, 'speed', speed));
			profile.push(DanmakuData.num(part, 'duration', 0));
		}
		hasAccel = Reflect.hasField(d, 'initSpeed') && Reflect.hasField(d, 'accelTime');
		initSpeed = DanmakuData.num(d, 'initSpeed', speed);
		accelTime = DanmakuData.num(d, 'accelTime', 0);
		noBoundsTime = DanmakuData.num(d, 'noBoundsTime', 0);
		angularVel = DanmakuData.num(d, 'angularVel', Math.PI);
		radialVel = DanmakuData.num(d, 'radialVel', 40);
		gravity = DanmakuData.num(d, 'gravity', 150);
		morphDelay = DanmakuData.num(d, 'morphDelay', 0);
		morphDeactivate = Reflect.field(d, 'morphDeactivate') != false;
		shots = Std.int(DanmakuData.num(d, 'shots', 12));
		interval = DanmakuData.num(d, 'interval', 0.07);
		var other:Dynamic = Reflect.field(d, 'morphConfig');
		if (other != null) morph = new DmPattern(other, true);
	}

	/** Un numero de los que solo usan algunos tipos. */
	public inline function n(field:String, def:Float):Float
		return DanmakuData.num(raw, field, def);

	public static inline function field(d:Dynamic, name:String, def:Float):Float
		return DanmakuData.num(d, name, def);

	static var made:Map<String, DmPattern> = new Map();

	/** Un patron hecho en el codigo (las balas que sueltan otras: estrellas, arroz del canon, faroles...), guardado para no repetirlo. */
	public static function make(d:Dynamic):DmPattern
	{
		var key:String = haxe.Json.stringify(d);
		if (!made.exists(key)) made.set(key, new DmPattern(d));
		return made.get(key);
	}
}

/** Un patron en marcha en un enemigo o un jefe. Va a 60 pasos por segundo, los de ToD, vaya el juego a los FPS que vaya. */
class DmEngine
{
	public static inline final STEP:Float = 1 / 60;

	var pattern:DmPattern;
	var timer:Float;
	var shots:Int;
	var burstLeft:Int;
	var burstTimer:Float;

	public function new(pattern:DmPattern)
	{
		this.pattern = pattern;
		reset();
	}

	/** Ya ha hecho todos sus disparos (`maxShots`) y su rafaga; los que no tienen `maxShots` no acaban nunca. */
	public function done():Bool
		return pattern.maxShots > 0 && shots >= pattern.maxShots && burstLeft <= 0;

	public function reset()
	{
		timer = pattern.cooldown - pattern.delay;
		shots = 0;
		burstLeft = 0;
		burstTimer = 0;
	}

	/**
	 * Un paso desde (x, y), en pixeles de nuestro campo (los de ToD x DmPlayer.K), apuntando a (px, py). `spawn(patron, x, y, angulo,
	 * velocidad de ToD)` crea cada bala y la devuelve (o null si ya hay demasiadas). Devuelve si ha disparado.
	 */
	public function step(x:Float, y:Float, px:Float, py:Float, spawn:(DmPattern, Float, Float, Float, Float) -> DmBullet):Bool
	{
		var p:DmPattern = pattern;
		var aim:Float = Math.atan2(py - y, px - x);
		if (p.type == 'burst')
		{
			// PatternEngine.updateBurst: `count` seguidas, una cada `burstInterval`, y luego `cooldown` de descanso
			var fired:Bool = false;
			if (burstLeft > 0)
			{
				burstTimer += STEP;
				while (burstLeft > 0 && burstTimer >= p.burstInterval)
				{
					burstTimer -= p.burstInterval;
					burstLeft--;
					shoot(spawn, p, x, y, aim + (FlxG.random.float() - 0.5) * p.spread, p.speed);
					fired = true;
				}
				if (burstLeft == 0) timer = 0;
				return fired;
			}
			timer += STEP;
			if (timer < p.cooldown) return false;
			burstLeft = p.count;
			burstTimer = p.burstInterval;
			return false;
		}
		timer += STEP;
		if (timer < p.cooldown || (p.maxShots > 0 && shots >= p.maxShots)) return false;
		timer = 0;
		fire(p, x, y, aim, shots, spawn);
		shots++;
		return true;
	}

	/** PatternEngine.fire, tipo a tipo. */
	function fire(p:DmPattern, x:Float, y:Float, aim:Float, shot:Int, spawn:(DmPattern, Float, Float, Float, Float) -> DmBullet)
	{
		var base:Float = p.startAngle + shot * p.step;
		switch (p.type)
		{
			case 'circle', 'helix':
				var n:Int = p.count;
				for (i in 0...n)
				{
					var v:Float = p.speedVariance > 0 ? p.speed + (FlxG.random.float() * 2 - 1) * p.speedVariance : p.speed;
					shoot(spawn, p, x, y, base + i / n * Math.PI * 2, v, shot);
				}
			case 'aimed':
				shoot(spawn, p, x, y, aim, p.speed, shot);
			case 'spread' if (p.bullet == 'lasertrail'):
				// LaserTrailBullet en abanico: sin giro, se abre a su velocidad
				for (i in 0...p.count)
				{
					var b:DmBullet = spawn(p, x, y, 0, 0);
					if (b != null) b.orbit(x, y, fan(aim, p.spread, i, p.count), p.n('angularVel', 0), p.n('radialVel', p.speed));
				}
			case 'spread':
				for (i in 0...p.count) shoot(spawn, p, x, y, aim - p.spread / 2 + p.spread / Math.max(1, p.count - 1) * i, p.speed, shot);
			case 'stream':
				for (i in 0...p.streams) shoot(spawn, p, x, y, aim - 0.25 * (p.streams - 1) / 2 + 0.25 * i, p.speed, shot);
			case 'fixed':
				for (i in 0...p.count) shoot(spawn, p, x, y, fan(p.startAngle, p.spread, i, p.count), p.speed, shot);
			case 'rose':
				var n:Int = Std.int(p.n('roseN', 4));
				for (sign in [1, -1])
				{
					var rotation:Float = p.startAngle + sign * shot * p.rotStep;
					for (arm in 0...n)
						for (b in 0...p.count)
							shoot(spawn, p, x, y, arm / n * Math.PI * 2 + rotation + (p.count > 1 ? (b / (p.count - 1) - 0.5) * p.spread : 0), p.speed, shot);
				}
			case 'volley':
				for (i in 0...p.count) shoot(spawn, p, x, y, aim, p.speed + i * p.deltaSpeed, shot);
			case 'volley-spread':
				for (l in 0...p.count)
					for (i in 0...p.streams) shoot(spawn, p, x, y, fan(aim, p.spread, l, p.count), p.speed + i * p.deltaSpeed, shot);
			case 'volley-circle':
				for (l in 0...p.count)
					for (i in 0...p.streams) shoot(spawn, p, x, y, base + l / p.count * Math.PI * 2, p.speed + i * p.deltaSpeed, shot);
			case 'circle-fan':
				for (l in 0...p.count)
					for (i in 0...p.streams) shoot(spawn, p, x, y, fan(base + l / p.count * Math.PI * 2, p.spread, i, p.streams), p.speed, shot);
			case 'orbit':
				for (i in 0...p.count)
				{
					var b:DmBullet = spawn(p, x, y, 0, 0);
					if (b != null) b.orbit(x, y, base + i / p.count * Math.PI * 2, p.angularVel, p.radialVel);
				}
			case 'gravity':
				for (i in 0...p.count)
				{
					var b:DmBullet = spawn(p, x, y, -Math.PI / 2 + (FlxG.random.float() - 0.5) * p.spread, p.speed);
					if (b != null) b.fall(p.gravity);
				}
			case 'rain':
				var xMin:Float = p.n('rainXMin', 0);
				var xMax:Float = p.n('rainXMax', 256);
				var even:Bool = Reflect.field(p.raw, 'rainEven') == true;
				var angled:Bool = Reflect.hasField(p.raw, 'rainAngle');
				var drift:Float = p.n('rainDriftMax', 0);
				for (i in 0...p.count)
				{
					var rx:Float = even ? xMin + (i + 0.5) / p.count * (xMax - xMin) : xMin + FlxG.random.float() * (xMax - xMin);
					var vx:Float = angled ? Math.cos(p.n('rainAngle', 0)) * p.speed : (FlxG.random.float() * 2 - 1) * drift;
					var vy:Float = angled ? Math.sin(p.n('rainAngle', 0)) * p.speed : p.speed;
					// las x de la lluvia son del campo de ToD
					var b:DmBullet = spawn(p, rx * DmPlayer.K, p.n('rainYSpawn', -10) * DmPlayer.K, Math.atan2(vy, vx), Math.sqrt(vx * vx + vy * vy));
					if (b != null) b.plain();
				}
			case 'star-shed-orbit', 'sweep-shed-orbit':
				var sweep:Bool = p.type == 'sweep-shed-orbit';
				var b:DmBullet = spawn(p, x, y, 0, 0);
				if (b != null)
					b.shed(x, y, p.startAngle + shot * p.rotStep, p.angularVel, p.radialVel, p.n('shedInterval', 0.25), Std.int(Math.max(1, p.n('shedCount', 8))),
						p.n('starActivationDelay', 2.5), p.n('starSpeed', 120), p.n('starAccelDuration', 0.7), sweep ? p.n('starBaseAngle', 0) : Math.NaN,
						p.n('starAngleStep', Math.PI / 36));
			case 'orbiting-spiral':
				var stepA:Float = p.n('angleStep', Math.PI / 2 / (p.maxShots > 0 ? p.maxShots : 12));
				var start:Float = p.startAngle + shot * stepA;
				var ocx:Float = x + p.n('orbitBiasX', 0) * DmPlayer.K;
				var ocy:Float = y + p.n('orbitBiasY', 0) * DmPlayer.K;
				var finalColor:String = DanmakuData.str(p.raw, 'finalColor', 'blue');
				for (i in 0...p.count)
				{
					var b:DmBullet = spawn(p, x, y, start + i / p.count * Math.PI * 2, p.speed);
					if (b != null)
						b.spiral(p.n('decelDuration', 0.6), p.n('holdDuration', 1), ocx, ocy, p.n('angularVel', 1), p.n('orbitRadialVel', 0),
							p.n('orbitDuration', 8), p.n('orbitGravityDecayTau', 3), finalColor);
				}
			case 'lullaby-laser':
				spawn(p, x, y, aim, 0); // DanmakuState lo convierte en laser
			case 'laser-circle':
				// CircleLaserBullet: `count` laseres en medio circulo hacia ella; cada uno avisa y luego quema (la velocidad lleva su retraso)
				var arc:Float = p.startAngle + shot * p.rotStep;
				for (i in 0...p.count)
				{
					var t:Float = p.count > 1 ? i / (p.count - 1) : 0.5;
					var pos:Float = ((t * Math.PI + arc) % Math.PI + Math.PI) % Math.PI;
					spawn(p, x, y, aim - Math.PI / 2 + pos, FlxG.random.float() * p.n('maxFireDelay', 0.4));
				}
			case 'cannonball':
				var b:DmBullet = spawn(p, x, y, aim, p.speed);
				if (b != null) b.cannon(p.raw);
			case 'rice-thread-spray':
				// una de arroz por disparo, recorriendo los hilos; el color cambia cada `ricePerColor` vueltas
				var threads:Int = Std.int(Math.max(1, p.n('threadCount', 10)));
				var perColor:Int = Std.int(Math.max(1, p.n('ricePerColor', 3)));
				var colors:Array<String> = threadColors(p);
				if (shot < threads * perColor * colors.length)
				{
					var inThread:Int = Std.int(shot / threads);
					var spreadA:Float = p.n('spreadAngle', Math.PI);
					var a:Float = p.n('startAngle', -Math.PI) + (shot % threads) * (threads > 1 ? spreadA / (threads - 1) : 0);
					var b:DmBullet = spawn(p, x, y, a, p.speed);
					if (b != null)
					{
						b.paint(colors[Std.int(inThread / perColor)]);
						b.fountain(p.n('decelTime', 1), p.n('decelFloor', 0), p.n('gravity', 400), p.n('vyMax', 120));
					}
				}
			case 'qi-wall':
				qiWall(p, spawn);
			case 'edge-swarm':
				var colors:Array<String> = threadColors(p);
				var rot:Float = p.n('rotStep', Math.PI / 2);
				var r:Float = Math.sqrt(128 * 128 + 140 * 140) + p.n('spawnMargin', 12);
				var from:Float = p.n('startAngle', 0) + shot * rot;
				for (i in 0...p.count)
				{
					var th:Float = from + i / p.count * rot;
					var sx:Float = 128 + r * Math.cos(th);
					var sy:Float = 140 + r * Math.sin(th);
					var b:DmBullet = spawn(p, sx * DmPlayer.K, sy * DmPlayer.K, Math.atan2(140 - sy, 128 - sx), Math.min(80, p.speed));
					if (b != null)
					{
						b.plain();
						b.paint(colors[(shot * p.count + i) % colors.length]);
						b.noBounds = p.n('noBoundsTime', 2.5);
					}
				}
			default:
				trace('DmEngine: patron "${p.type}" sin hacer');
				shots = p.maxShots = 1;
		}
	}

	/** Una bala normal, con su aceleracion y su transformacion (spawnWithAccel). */
	static function shoot(spawn:(DmPattern, Float, Float, Float, Float) -> DmBullet, p:DmPattern, x:Float, y:Float, angle:Float, speed:Float,
			shot:Int = 0)
	{
		var b:DmBullet = spawn(p, x, y, angle, speed);
		if (b != null) b.shot = shot;
	}

	static inline function fan(center:Float, spread:Float, i:Int, of:Int):Float
		return of > 1 ? center - spread / 2 + spread / (of - 1) * i : center;

	static function threadColors(p:DmPattern):Array<String>
	{
		var list:Array<Dynamic> = DanmakuData.list(p.raw, 'threadColors');
		return list.length > 0 ? [for (c in list) Std.string(c)] : ['red', 'purple', 'blue', 'cyan', 'green', 'yellow', 'orange'];
	}

	/** Una pared de chi que cruza el campo en una direccion al azar, con `wallGapCount` huecos (PatternEngine.ts, qi-wall). */
	static function qiWall(p:DmPattern, spawn:(DmPattern, Float, Float, Float, Float) -> DmBullet)
	{
		var a:Float = FlxG.random.float() * Math.PI * 2;
		var wallSpeed:Float = p.speed + (FlxG.random.float() * 2 - 1) * p.speedVariance;
		var spacing:Float = p.n('wallSpacing', 18);
		var gapCount:Int = Std.int(Math.max(0, p.n('wallGapCount', 2)));
		var gapSize:Float = p.n('wallGapSize', 70);
		var dx:Float = Math.cos(a);
		var dy:Float = Math.sin(a);
		var half:Float = Math.sqrt(128 * 128 + 140 * 140) + 24;
		var entryX:Float = 128 - dx * half;
		var entryY:Float = 140 - dy * half;
		var total:Int = Std.int(Math.max(2, Math.floor(half * 2 / spacing)));
		var gapHalf:Int = Std.int(Math.max(1, Math.ceil(gapSize / spacing / 2)));
		var centers:Array<Int> = [];
		var seg:Float = (total - 2 * gapHalf) / Math.max(1, gapCount);
		for (g in 0...gapCount)
		{
			var s0:Float = gapHalf + g * seg;
			var s1:Float = gapHalf + (g + 1) * seg;
			var i0:Float = s0 + gapHalf;
			var i1:Float = s1 - gapHalf;
			centers.push(Math.floor(i1 > i0 ? i0 + FlxG.random.float() * (i1 - i0) : (s0 + s1) / 2));
		}
		var look:Int = FlxG.random.int(0, 5);
		for (i in 0...total)
		{
			var gap:Bool = false;
			for (c in centers) if (Math.abs(i - c) <= gapHalf) gap = true;
			if (gap) continue;
			var off:Float = (i - (total - 1) / 2) * spacing;
			var b:DmBullet = spawn(p, (entryX - dy * off) * DmPlayer.K, (entryY + dx * off) * DmPlayer.K, a, wallSpeed);
			if (b != null)
			{
				b.plain();
				b.variant(look);
			}
		}
	}

	/**
	 * Las balas en las que se convierte una (PatternEngine.buildMorphFn), desde (x, y) del campo. `shotIndex`: la vez que suelta
	 * (las helices); `parentShot`: el disparo del que salio la bala.
	 */
	public static function morphInto(m:DmPattern, x:Float, y:Float, px:Float, py:Float, shotIndex:Int, parentShot:Int,
			spawn:(DmPattern, Float, Float, Float, Float) -> DmBullet)
	{
		var rot:Float = m.rotStep * parentShot;
		switch (m.type)
		{
			case 'volley-circle':
				for (l in 0...m.count)
					for (i in 0...Std.int(Math.max(1, m.n('streams', 3))))
						spawn(m, x, y, m.startAngle + rot + l / m.count * Math.PI * 2, m.speed + i * m.deltaSpeed);
			case 'circle':
				for (i in 0...m.count) spawn(m, x, y, m.startAngle + rot + i / m.count * Math.PI * 2, m.speed);
			case 'fixed':
				// sin abanico, las `count` (8 si no lo dice) salen una encima de otra: con una basta
				var n:Int = m.spread == 0 ? 1 : m.count;
				for (i in 0...n) spawn(m, x, y, fan(m.startAngle, m.spread, i, n), m.speed);
			case 'helix':
				var base:Float = m.startAngle + shotIndex * m.sweepAngle / Math.max(1, m.shots);
				for (i in 0...m.count) spawn(m, x, y, base + i / m.count * Math.PI * 2, m.speed);
			case 'aimed':
				spawn(m, x, y, Math.atan2(py - y, px - x), m.speed);
			case 'random':
				for (i in 0...m.count) spawn(m, x, y, FlxG.random.float() * Math.PI * 2, m.speed);
			default:
				trace('DmEngine: transformacion "${m.type}" sin hacer');
		}
	}
}
