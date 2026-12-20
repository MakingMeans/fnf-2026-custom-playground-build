package objects.danmaku;

import backend.DanmakuData;

/**
 * Un patron de balas de Touhou Tales of Danmaku (PatternEngine.ts de Nyux, MIT), con los numeros de sus JSON: angulos en radianes,
 * velocidades en pixeles de ToD por segundo y tiempos en segundos. Los trae data/danmaku/patterns.json (tools/build_danmaku.py).
 *
 * Tipos: circle (un anillo, que gira `rotStep` + `ringAngleStep` en cada disparo), helix (`count` brazos que recorren `sweepAngle` en
 * `maxShots` disparos), aimed, spread (abanico apuntado), volley (varias a la vez cada una `deltaSpeed` mas rapida), volley-spread
 * (abanico de volleys), circle-fan (anillo de abanicos de `streams`) y burst (`count` seguidas, una cada `burstInterval`).
 */
class DmPattern
{
	public var type:String;
	public var bullet:String;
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
	/** Cambios de velocidad de la bala: [velocidad, segundos, velocidad, segundos...]. */
	public var profile:Array<Float> = [];
	/** Con `accelTime`, la bala sale a `initSpeed` y llega a la suya en ese tiempo. */
	public var initSpeed:Float;
	public var accelTime:Float;
	/** A los `morphDelay` segundos la bala se convierte en otra, apuntada. */
	public var morphDelay:Float;
	public var morph:DmPattern;

	public function new(d:Dynamic)
	{
		type = DanmakuData.str(d, 'type', 'circle');
		bullet = DanmakuData.str(d, 'bullet', 'ball');
		color = DanmakuData.str(d, 'color', 'blue');
		count = Std.int(DanmakuData.num(d, 'count', type == 'helix' ? 2 : (type == 'circle' || type == 'circle-fan' ? 8 : 3)));
		streams = Std.int(DanmakuData.num(d, 'streams', type == 'volley-spread' ? 5 : 3));
		speed = DanmakuData.num(d, 'speed', 80);
		deltaSpeed = DanmakuData.num(d, 'deltaSpeed', 20);
		spread = DanmakuData.num(d, 'spread', type == 'circle-fan' ? 0.2 : (type == 'burst' ? 0 : 0.3));
		startAngle = DanmakuData.num(d, 'startAngle', 0);
		delay = DanmakuData.num(d, 'delay', 0);
		cooldown = DanmakuData.num(d, 'cooldown', 1);
		maxShots = Std.int(DanmakuData.num(d, 'maxShots', 0));
		step = type == 'helix' ? DanmakuData.num(d, 'angleStep', DanmakuData.num(d, 'sweepAngle', Math.PI * 2) / Math.max(1, maxShots))
			: DanmakuData.num(d, 'rotStep', 0) + DanmakuData.num(d, 'ringAngleStep', 0);
		burstInterval = DanmakuData.num(d, 'burstInterval', 0.1);
		for (part in DanmakuData.list(d, 'speedProfile'))
		{
			profile.push(DanmakuData.num(part, 'speed', speed));
			profile.push(DanmakuData.num(part, 'duration', 0));
		}
		initSpeed = DanmakuData.num(d, 'initSpeed', speed);
		accelTime = DanmakuData.num(d, 'accelTime', 0);
		morphDelay = DanmakuData.num(d, 'morphDelay', 0);
		var other:Dynamic = Reflect.field(d, 'morphConfig');
		if (other != null) morph = new DmPattern(other);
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

	public function reset()
	{
		timer = pattern.cooldown - pattern.delay;
		shots = 0;
		burstLeft = 0;
		burstTimer = 0;
	}

	/** Un paso desde (x, y). `spawn(patron, angulo, velocidad)` crea cada bala. Devuelve si ha disparado. */
	public function step(aim:Float, spawn:(DmPattern, Float, Float) -> Void):Bool
	{
		var p:DmPattern = pattern;
		var fired:Bool = false;
		if (burstLeft > 0)
		{
			burstTimer += STEP;
			while (burstLeft > 0 && burstTimer >= p.burstInterval)
			{
				burstTimer -= p.burstInterval;
				burstLeft--;
				spawn(p, aim + FlxG.random.float(-0.5, 0.5) * p.spread, p.speed);
				fired = true;
			}
		}
		timer += STEP;
		if (timer < p.cooldown || (p.maxShots > 0 && shots >= p.maxShots)) return fired;
		timer = 0;
		var base:Float = p.startAngle + shots * p.step;
		shots++;
		switch (p.type)
		{
			case 'circle', 'helix':
				for (i in 0...p.count) spawn(p, base + i / p.count * Math.PI * 2, p.speed);
			case 'aimed':
				spawn(p, aim, p.speed);
			case 'spread':
				for (i in 0...p.count) spawn(p, aim + fan(p, i, p.count), p.speed);
			case 'volley':
				for (i in 0...p.count) spawn(p, aim, p.speed + i * p.deltaSpeed);
			case 'volley-spread':
				for (l in 0...p.count)
					for (i in 0...p.streams) spawn(p, aim + fan(p, l, p.count), p.speed + i * p.deltaSpeed);
			case 'circle-fan':
				for (l in 0...p.count)
					for (i in 0...p.streams) spawn(p, base + l / p.count * Math.PI * 2 + fan(p, i, p.streams), p.speed);
			case 'burst':
				burstLeft = p.count - 1;
				burstTimer = 0;
				spawn(p, aim + FlxG.random.float(-0.5, 0.5) * p.spread, p.speed);
			default:
				trace('DmEngine: patron "${p.type}" sin hacer');
				shots = p.maxShots = 1;
				return fired;
		}
		return true;
	}

	static inline function fan(p:DmPattern, i:Int, of:Int):Float
		return of > 1 ? -p.spread / 2 + p.spread / (of - 1) * i : 0;
}
