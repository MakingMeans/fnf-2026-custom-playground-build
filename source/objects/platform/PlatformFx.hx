package objects.platform;

import flixel.group.FlxGroup.FlxTypedGroup;

/** Una mota: un cuadradito que se mueve solo, en pixeles del mundo y pegado a los de la pantalla. */
class PlatformBit extends FlxSprite
{
	public var px:Float = 0;
	public var py:Float = 0;
	public var vx:Float = 0;
	public var vy:Float = 0;
	public var gravity:Float = 0;
	/** Lo que frena por segundo. */
	public var brake:Float = 0;
	/** Lo que se balancea de lado (px), y su paso. */
	public var sway:Float = 0;
	public var beat:Float = 0;
	public var life:Float = 0;
	public var total:Float = 1;
	public var peak:Float = 1;
	/** Las del ambiente vuelven a salir al irse de la vista. */
	public var ambient:Bool = false;
	/** Parpadea (luciernagas, estrellas). */
	public var blink:Float = 0;

	public function new()
	{
		super();
		antialiasing = false;
	}

	override function update(elapsed:Float)
	{
		life += elapsed;
		vy += gravity * elapsed;
		if (brake > 0)
		{
			var k:Float = Math.max(0, 1 - brake * elapsed);
			vx *= k;
			vy *= k;
		}
		px += vx * elapsed;
		py += vy * elapsed;
		beat += elapsed;
		var side:Float = sway == 0 ? 0 : Math.sin(beat * 2.2) * sway;
		x = Math.round((px + side) * 4) / 4;
		y = Math.round(py * 4) / 4;
		var fade:Float = Math.min(1, Math.min(life * 4, (total - life) * 3));
		alpha = peak * Math.max(0, fade) * (blink > 0 ? 0.35 + 0.65 * Math.abs(Math.sin(beat * blink)) : 1);
		if (!ambient && life >= total) kill();
	}
}

/** Lo que hace cada tema: cuantas, de que color, de que tamano y como se mueven. */
typedef PlatformAir =
{
	var count:Int;
	var colors:Array<FlxColor>;
	var size:Int;
	var vx:Array<Float>;
	var vy:Array<Float>;
	var sway:Float;
	var peak:Float;
	var blink:Float;
	/** Salen por abajo (suben), por arriba (caen) o por cualquier sitio. */
	var from:String;
}

/**
 * El polvo, las chispas y lo que flota en el aire de cada nivel (25/12/2026, «hacer sentir el plataformeo mas vivo»).
 */
class PlatformFx extends FlxTypedGroup<PlatformBit>
{
	static final AIRS:Map<String, PlatformAir> = [
		'w1' => {count: 16, colors: [0xFF7CC860, 0xFFC8E890, 0xFF58A048], size: 1, vx: [-14, -4], vy: [4, 12], sway: 6, peak: 0.85, blink: 0, from: 'top'},
		'w2' => {count: 18, colors: [0xFFB0E0FF, 0xFF70B0F0], size: 1, vx: [-3, 3], vy: [-18, -7], sway: 2, peak: 0.55, blink: 0, from: 'bottom'},
		'w4' => {count: 30, colors: [0xFFFFD060, 0xFFFF8020, 0xFFE03010], size: 1, vx: [-8, 8], vy: [-34, -12], sway: 4, peak: 1, blink: 9, from: 'bottom'},
		'w5' => {count: 22, colors: [0xFFB8C8E8, 0xFF8090C0], size: 1, vx: [-5, 5], vy: [-3, 5], sway: 3, peak: 0.5, blink: 1.6, from: 'any'},
		'w8' => {count: 22, colors: [0xFFFFD8A0, 0xFFF0A0C0], size: 1, vx: [-6, 6], vy: [-12, -3], sway: 5, peak: 0.7, blink: 0, from: 'bottom'},
		'w9' => {count: 14, colors: [0xFFD0D8FF, 0xFF98A0F0], size: 1, vx: [0, 0], vy: [55, 90], sway: 0, peak: 0.7, blink: 0, from: 'top'},
		'w10' => {count: 18, colors: [0xFFE8FF70, 0xFFB0F040], size: 1, vx: [-9, 9], vy: [-6, 6], sway: 7, peak: 0.95, blink: 2.4, from: 'any'},
		'wl' => {count: 34, colors: [0xFFFFFFFF, 0xFFA0B0FF, 0xFFFFC0F0], size: 1, vx: [-2, 2], vy: [-4, 1], sway: 0, peak: 0.9, blink: 2.0, from: 'any'},
		'uprising' => {count: 24, colors: [0xFFC8C0B0, 0xFF807868], size: 1, vx: [-7, 3], vy: [8, 18], sway: 4, peak: 0.65, blink: 0, from: 'top'},
		'cataclysm' => {count: 34, colors: [0xFFFFB040, 0xFFFF6018, 0xFF908070], size: 1, vx: [-22, -6], vy: [-26, -6], sway: 4, peak: 0.9, blink: 7, from: 'bottom'},
		'chaos' => {count: 12, colors: [0xFFFFFFFF, 0xFFE0E8FF], size: 0, vx: [-150, -90], vy: [0, 0], sway: 0, peak: 0.6, blink: 0, from: 'side'},
		'hakurei' => {count: 26, colors: [0xFFFFC0D8, 0xFFF098B8, 0xFFFFE0EC], size: 2, vx: [-20, -7], vy: [10, 20], sway: 9, peak: 0.9, blink: 0, from: 'top'}
	];

	static inline final WIDE:Float = backend.platform.PlatformCamera.VIEW_W;
	static inline final HIGH:Float = backend.platform.PlatformCamera.VIEW_H;

	var airs:PlatformAir;

	public function new()
		super();

	function bit(x:Float, y:Float, size:Int, color:FlxColor, total:Float):PlatformBit
	{
		var one:PlatformBit = recycle(PlatformBit);
		// size 0: una raya de viento; 1 y 2, cuadraditos; 3, el de la muerte (Celeste)
		var wide:Int = size == 0 ? 6 : size, high:Int = size == 0 ? 1 : size;
		one.makeGraphic(wide, high, FlxColor.WHITE, false, 'platform-bit-$wide-$high');
		one.color = color;
		one.scale.set(1, 1);
		one.px = x;
		one.py = y;
		one.vx = one.vy = one.gravity = one.brake = one.sway = one.blink = 0;
		one.beat = FlxG.random.float(0, 6);
		one.life = 0;
		one.total = total;
		one.peak = 1;
		one.ambient = false;
		one.alpha = 0;
		one.x = x;
		one.y = y;
		return one;
	}

	/** Polvo al saltar o caer: sale a los lados, a ras de suelo. */
	public function dust(x:Float, y:Float, count:Int, color:FlxColor, speed:Float = 28)
		for (i in 0...count)
		{
			var side:Float = i % 2 == 0 ? -1 : 1;
			var one:PlatformBit = bit(x + side * FlxG.random.float(0, 4), y - FlxG.random.float(0, 2), FlxG.random.int(1, 2), color, FlxG.random.float(0.22, 0.42));
			one.vx = side * FlxG.random.float(speed * 0.4, speed);
			one.vy = -FlxG.random.float(4, 18);
			one.brake = 5;
			one.peak = 0.8;
		}

	/** Chispas hacia todos lados (un cristal, la fruta, la puerta). */
	public function burst(x:Float, y:Float, color:FlxColor, count:Int = 10, speed:Float = 60)
		for (i in 0...count)
		{
			var angle:Float = Math.PI * 2 * i / count + FlxG.random.float(-0.2, 0.2);
			var one:PlatformBit = bit(x, y, FlxG.random.int(1, 2), color, FlxG.random.float(0.25, 0.5));
			var fast:Float = speed * FlxG.random.float(0.6, 1.2);
			one.vx = Math.cos(angle) * fast;
			one.vy = Math.sin(angle) * fast;
			one.brake = 4;
		}

	/** Una mota que se queda atras al volar: sale por detras y se para. */
	public function trail(x:Float, y:Float, backX:Float, backY:Float, color:FlxColor)
	{
		var one:PlatformBit = bit(x + FlxG.random.float(-3, 3), y + FlxG.random.float(-3, 3), FlxG.random.int(1, 2), color, FlxG.random.float(0.3, 0.6));
		one.vx = backX * 0.3 + FlxG.random.float(-6, 6);
		one.vy = backY * 0.3 + FlxG.random.float(-6, 6);
		one.brake = 4;
	}

	/** Cascotes: caen. */
	public function debris(x:Float, y:Float, wide:Float, color:FlxColor, count:Int = 7)
		for (i in 0...count)
		{
			var one:PlatformBit = bit(x + FlxG.random.float(0, wide), y + FlxG.random.float(0, 5), FlxG.random.int(1, 2), color, FlxG.random.float(0.35, 0.7));
			one.vx = FlxG.random.float(-26, 26);
			one.vy = FlxG.random.float(-30, 10);
			one.gravity = 260;
		}

	/** Lo que salta del agua o de la lava. */
	public function splash(x:Float, y:Float, color:FlxColor)
		for (i in 0...18)
		{
			var one:PlatformBit = bit(x + FlxG.random.float(-6, 6), y, FlxG.random.int(1, 2), color, FlxG.random.float(0.4, 0.8));
			one.vx = FlxG.random.float(-45, 45);
			one.vy = -FlxG.random.float(60, 170);
			one.gravity = 330;
		}

	/** La muerte de Celeste: ocho bolas que salen disparadas y se apagan; al volver, se juntan. */
	public function death(x:Float, y:Float, color:FlxColor, back:Bool = false)
		for (i in 0...8)
		{
			var angle:Float = Math.PI * 2 * i / 8;
			var far:Float = back ? 26 : 0, fast:Float = back ? -70 : 85;
			var one:PlatformBit = bit(x + Math.cos(angle) * far - 1.5, y + Math.sin(angle) * far - 1.5, 3, i % 2 == 0 ? color : FlxColor.WHITE, back ? 0.36 : 0.42);
			one.vx = Math.cos(angle) * fast;
			one.vy = Math.sin(angle) * fast;
			one.brake = back ? 0 : 3;
		}

	/** Una raya de viento dentro de una corriente, hacia donde sopla (vx, vy en pixeles por segundo). */
	public function gust(x:Float, y:Float, vx:Float, vy:Float)
	{
		var upright:Bool = Math.abs(vy) > Math.abs(vx);
		var one:PlatformBit = bit(x, y, upright ? 1 : 0, 0xFFE8F4FF, FlxG.random.float(0.3, 0.55));
		if (upright) one.scale.y = 5;
		one.vx = vx;
		one.vy = vy;
		one.peak = 0.55;
	}

	// ------------------------------------------------------------------ el aire del nivel
	public function breathe(theme:String, viewX:Float, viewY:Float)
	{
		airs = AIRS.exists(theme) ? AIRS.get(theme) : null;
		if (airs == null) return;
		for (i in 0...Std.int(airs.count * 1.6)) // las cantidades son de cuando se veia menos (320 x 180)
		{
			var one:PlatformBit = bit(0, 0, airs.size, airs.colors[i % airs.colors.length], 1);
			one.ambient = true;
			one.total = 1000000;
			place(one, viewX, viewY, true);
		}
	}

	function place(one:PlatformBit, viewX:Float, viewY:Float, anywhere:Bool)
	{
		one.px = viewX + FlxG.random.float(-10, WIDE + 10);
		one.py = viewY + FlxG.random.float(-10, HIGH + 10);
		if (!anywhere)
			switch (airs.from)
			{
				case 'top': one.py = viewY - 8;
				case 'bottom': one.py = viewY + HIGH + 8;
				case 'side': one.px = viewX + WIDE + 10;
				default:
			}
		one.vx = FlxG.random.float(airs.vx[0], airs.vx[1]);
		one.vy = FlxG.random.float(airs.vy[0], airs.vy[1]);
		one.sway = airs.sway;
		one.blink = airs.blink;
		one.peak = airs.peak * FlxG.random.float(0.6, 1);
		one.life = 0;
		one.x = one.px;
		one.y = one.py;
	}

	/** Las del ambiente que se salen de la vista vuelven por el otro lado. */
	public function follow(viewX:Float, viewY:Float)
	{
		if (airs == null) return;
		forEachAlive(one ->
		{
			if (!one.ambient) return;
			if (one.px < viewX - 30 || one.px > viewX + WIDE + 30 || one.py < viewY - 30 || one.py > viewY + HIGH + 30) place(one, viewX, viewY, false);
		});
	}
}
