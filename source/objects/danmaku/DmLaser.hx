package objects.danmaku;

/**
 * Los laseres de ToD, como rayas que van del origen al borde del campo (21/12/2026, castillos 4-14):
 * - CircleLaserBullet (`laser-circle`): espera, avisa con una raya fina que parpadea y luego quema medio segundo con su brillo.
 * - LullabyLaserBullet (`lullaby-laser`, la nana de Mystia): una raya rosa que la sigue, se queda quieta parpadeando y luego no se ve:
 *   suelta plumas hacia alli (las crea DanmakuState con `feathers`). Esta no hace dano.
 * Un solo sprite de un pixel que se estira; draw() lo pinta tres veces (brillo, nucleo y centro blanco).
 */
class DmLaser extends FlxSprite
{
	/** Aviso, nucleo y brillo de cada color (CircleLaserBullet.ts). */
	static final WARN:Map<String, Int> = ['blue' => 0x88AAFF, 'cyan' => 0x88FFFF, 'red' => 0xFF8888, 'yellow' => 0xFFEE88, 'purple' => 0xCC88FF,
		'green' => 0x88FF88, 'gray' => 0xCCCCCC, 'orange' => 0xFFAA88];
	static final CORE:Map<String, Int> = ['blue' => 0x4488FF, 'cyan' => 0x44FFEE, 'red' => 0xFF4444, 'yellow' => 0xFFCC44, 'purple' => 0xAA44FF,
		'green' => 0x44FF88, 'gray' => 0xAAAAAA, 'orange' => 0xFF8844];
	static final GLOW:Map<String, Int> = ['blue' => 0x508CFF, 'cyan' => 0x50FFDC, 'red' => 0xFF5050, 'yellow' => 0xFFC850, 'purple' => 0xB450FF,
		'green' => 0x50FF82, 'gray' => 0xB4B4B4, 'orange' => 0xFF8C50];

	public var lullaby:Bool = false;
	/** Quema ahora (solo CircleLaser en su medio segundo). */
	public var harmful:Bool = false;
	public var ox:Float = 0;
	public var oy:Float = 0;
	public var dir:Float = 0;
	public var length:Float = 0;
	/** Las plumas que tiene que soltar ahora la nana. */
	public var feathers:Int = 0;
	public var pattern:DmPattern;

	var tone:String = 'cyan';
	var state:Int = 0; // circulo: 0 espera, 1 aviso, 2 quema; nana: 0 apunta, 1 fija, 2 suelta plumas
	var timer:Float = 0;
	var wait:Float = 0;
	var warn:Float = 1.5;
	var burn:Float = 0.5;
	var featherTimer:Float = 0;
	var fieldW:Float = 0;
	var fieldH:Float = 0;

	public function new()
	{
		super();
		makeGraphic(1, 1, FlxColor.WHITE);
		origin.set(0, 0.5);
		antialiasing = true;
		moves = false;
	}

	public function startCircle(p:DmPattern, x:Float, y:Float, dir:Float, delay:Float, fieldW:Float, fieldH:Float)
	{
		pattern = p;
		lullaby = harmful = false;
		ox = x;
		oy = y;
		this.dir = dir;
		this.fieldW = fieldW;
		this.fieldH = fieldH;
		tone = WARN.exists(p.color) ? p.color : 'cyan';
		state = 0;
		timer = 0;
		wait = delay;
		warn = p.n('warnDuration', 1.5);
		burn = p.n('activeDuration', 0.5);
		visible = false;
		measure();
	}

	public function startLullaby(p:DmPattern, x:Float, y:Float, fieldW:Float, fieldH:Float)
	{
		pattern = p;
		lullaby = true;
		harmful = false;
		ox = x;
		oy = y;
		this.fieldW = fieldW;
		this.fieldH = fieldH;
		state = 0;
		timer = 0;
		featherTimer = 0;
		visible = true;
	}

	/** Un paso. Devuelve si acaba de empezar a quemar (para el sonido). (px, py): donde esta ella. */
	public function step(dt:Float, px:Float, py:Float):Bool
	{
		feathers = 0;
		timer += dt;
		var fired:Bool = false;
		if (lullaby)
		{
			var p:DmPattern = pattern;
			switch (state)
			{
				case 0:
					dir = Math.atan2(py - oy, px - ox);
					measure();
					if (timer >= p.n('aimDuration', 2))
					{
						timer = 0;
						state = 1;
					}
				case 1:
					if (timer >= p.n('lockDuration', 0.5))
					{
						timer = 0;
						state = 2;
						visible = false;
						fired = true;
					}
				case 2:
					var every:Float = 1 / Math.max(1, p.n('featherRate', 18));
					featherTimer += dt;
					while (featherTimer >= every)
					{
						featherTimer -= every;
						feathers++;
					}
					if (timer >= p.n('fireDuration', 1)) kill();
			}
			return fired;
		}
		switch (state)
		{
			case 0:
				if (timer >= wait)
				{
					timer -= wait;
					state = 1;
					visible = true;
				}
			case 1:
				if (timer >= warn)
				{
					timer -= warn;
					state = 2;
					harmful = fired = true;
				}
			case 2:
				if (timer >= burn) kill();
		}
		return fired;
	}

	/** Del origen al borde del campo en su direccion. */
	function measure()
	{
		var dx:Float = Math.cos(dir);
		var dy:Float = Math.sin(dir);
		var t:Float = 2000;
		if (dx > 1e-6) t = Math.min(t, (fieldW - ox) / dx);
		if (dx < -1e-6) t = Math.min(t, -ox / dx);
		if (dy > 1e-6) t = Math.min(t, (fieldH - oy) / dy);
		if (dy < -1e-6) t = Math.min(t, -oy / dy);
		length = Math.max(0, t);
	}

	/** Distancia de (x, y) a la raya. */
	public function distanceTo(x:Float, y:Float):Float
	{
		var dx:Float = Math.cos(dir);
		var dy:Float = Math.sin(dir);
		var t:Float = Math.max(0, Math.min(length, (x - ox) * dx + (y - oy) * dy));
		var qx:Float = ox + dx * t - x;
		var qy:Float = oy + dy * t - y;
		return Math.sqrt(qx * qx + qy * qy);
	}

	override function draw()
	{
		if (!visible) return;
		setPosition(ox, oy - 0.5);
		angle = dir * 180 / Math.PI;
		var a:Float = 1;
		if (lullaby)
		{
			if (state == 0) stroke(0.6, 0xFF99CC, 0.55);
			else
			{
				a = 0.3 + 0.7 * Math.abs(Math.sin(timer * 14 * Math.PI));
				stroke(4, 0xFF99CC, 0.25 * a);
				stroke(1.2, 0xFF66AA, a);
			}
			return;
		}
		if (state == 1)
		{
			stroke(1, WARN.get(tone), 0.35 + 0.45 * (0.5 + 0.5 * Math.sin(timer * 8 * Math.PI)));
			return;
		}
		a = 1 - 0.5 * Math.min(1, timer / burn);
		stroke(11, GLOW.get(tone), 0.22 * a * 0.8);
		stroke(3, CORE.get(tone), 0.9 * a);
		stroke(1, 0xFFFFFF, a);
	}

	function stroke(w:Float, rgb:Int, a:Float)
	{
		scale.set(length, w);
		color = FlxColor.fromInt(0xFF000000 | rgb);
		alpha = a;
		super.draw();
	}
}
