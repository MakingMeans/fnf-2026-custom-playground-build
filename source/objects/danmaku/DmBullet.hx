package objects.danmaku;

import objects.danmaku.DmSprite.DmTarget;

/** Una bala de un patron de ToD (DmPattern): va recta, con sus cambios de velocidad. Las burbujas, ademas, se pueden disparar. */
class DmBullet extends DmTarget
{
	/** Las que apuntan hacia donde van (sus dibujos miran hacia arriba). */
	static final TURNING:Array<String> = ['arrowhead', 'jellybean', 'rice'];
	static inline final SUNFLOWER_SPIN:Float = 172; // grados por segundo
	static inline final BOUNCE_MARGIN:Float = 24;

	public var pattern:DmPattern;
	public var kind:String;
	public var radius:Float = 4;
	public var dir:Float = 0; // radianes
	public var speed:Float = 80;
	public var age:Float = 0;
	public var grazed:Bool = false;
	/** > 0: burbuja, que se parte a disparos (3 la grande, 2 la mediana y 1 la pequena). */
	public var bubble:Int = 0;
	var turning:Bool = false;
	var spinning:Bool = false;
	var bouncing:Bool = false;

	public function start(pattern:DmPattern, x:Float, y:Float, dir:Float, speed:Float)
	{
		this.pattern = pattern;
		this.dir = dir;
		this.speed = speed;
		kind = pattern.bullet;
		cx = x;
		cy = y;
		age = 0;
		grazed = false;
		alpha = 1;
		spinning = kind.startsWith('sunflower');
		bouncing = kind == 'sunflower_bounce';
		turning = TURNING.contains(kind);
		bubble = kind.startsWith('bubble') ? 3 : 0;
		angle = spinning ? FlxG.random.float(0, 360) : 0;
		// radio de choque de cada una en ToD
		radius = switch (kind)
		{
			case 'orb': 10;
			case 'sunflower', 'sunflower_bounce': 18;
			case 'ball': 4;
			case 'rice': 2;
			default: 3;
		};
		if (bubble > 0) setBubble(3);
		else frameTo(spinning ? 'sunflower' : kind + '_' + pattern.color);
		if (turning) angle = dir * 180 / Math.PI + 90;
		place();
	}

	public function setBubble(size:Int)
	{
		bubble = size;
		hp = size;
		radius = size == 3 ? 6 : (size == 2 ? 4.5 : 3);
		frameTo(size == 3 ? 'bubble_big' : (size == 2 ? 'bubble_medium' : 'bubble_small'));
	}

	function currentSpeed():Float
	{
		if (pattern.profile.length > 0)
		{
			var v:Float = speed;
			var t:Float = age;
			var i:Int = 0;
			while (i < pattern.profile.length)
			{
				var to:Float = pattern.profile[i];
				var time:Float = pattern.profile[i + 1];
				if (t < time) return v + (to - v) * t / time;
				v = to;
				t -= time;
				i += 2;
			}
			return v;
		}
		if (pattern.accelTime > 0 && age < pattern.accelTime) return pattern.initSpeed + (speed - pattern.initSpeed) * age / pattern.accelTime;
		return speed;
	}

	/** Pixeles de nuestro campo por segundo. */
	public inline function velocityNow():Float
		return currentSpeed() * DmPlayer.K;

	public function fly(dt:Float, fieldW:Float)
	{
		var v:Float = velocityNow() * dt;
		cx += Math.cos(dir) * v;
		cy += Math.sin(dir) * v;
		age += dt;
		if (bouncing && ((cx < BOUNCE_MARGIN && Math.cos(dir) < 0) || (cx > fieldW - BOUNCE_MARGIN && Math.cos(dir) > 0))) dir = Math.PI - dir;
		if (spinning) angle += SUNFLOWER_SPIN * dt;
		place();
	}
}
