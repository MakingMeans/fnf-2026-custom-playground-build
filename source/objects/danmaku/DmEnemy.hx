package objects.danmaku;

import backend.DanmakuData;
import objects.danmaku.DmPattern.DmEngine;
import objects.danmaku.DmSprite.DmTarget;

/** Un enemigo de las oleadas (data/danmaku/<nivel>.json), con las rutas, velocidades y dibujos de ToD. */
class DmEnemy extends DmTarget
{
	/** Pixeles de ToD por segundo. */
	static inline final FAIRY_SPEED:Float = 65;
	static inline final TURN_AFTER:Float = 1.4; // segundos en linea recta antes de girar
	static inline final TURN_RATE:Float = 1.8;
	static inline final MANDRAGORA_SPEED:Float = 25;
	static inline final SCREAM_AT:Float = 3;

	/**
	 * Lo que suelta cada uno al caer (los nombres de los objetos, en DanmakuState). Ninguno da bombas (29/12/2026; el usuario: «una cantidad decente, moderada,
	 * tirando para poca»): en el camino hay una sola, la de la oleada con `gift`.
	 */
	public static final DROPS:Map<String, Array<String>> = [
		'fairy_blue' => ['powermini', 'pointmini'],
		'fairy_red' => ['powermini', 'pointmini'],
		'fairy_green' => ['power', 'point'],
		'mandragora' => ['power', 'pointmini', 'pointmini'],
		'moth' => ['power', 'power', 'point'],
		'bubblefairy' => ['powermini', 'powermini', 'pointmini'],
		'icebutterfly' => ['point', 'point', 'point', 'point', 'power', 'power', 'power', 'power', 'life'],
		// 21/12/2026, castillos 4-14 (los de cada clase de ToD)
		'spirit_white' => ['powermini', 'powermini', 'pointmini', 'pointmini', 'pointmini'],
		'spirit_red' => ['power', 'powermini', 'pointmini', 'pointmini', 'pointmini'],
		'spirit_blue' => ['powermini', 'powermini', 'point', 'pointmini', 'pointmini', 'pointmini', 'pointmini'],
		'spirit_purple' => ['powermini', 'powermini', 'powermini', 'pointmini', 'pointmini', 'pointmini', 'pointmini'],
		'minispirit' => ['pointmini'],
		'fairycannon' => [
			'pointmini', 'pointmini', 'pointmini', 'pointmini', 'pointmini', 'powermini', 'powermini', 'powermini', 'powermini', 'powermini'
		],
		'nenuphar' => ['pointmini', 'pointmini', 'pointmini', 'pointmini', 'pointmini', 'powermini', 'powermini', 'powermini'],
		'spinning_blue' => ['powermini', 'powermini', 'pointmini', 'pointmini', 'pointmini'],
		'spinning_red' => ['powermini', 'powermini', 'powermini', 'pointmini', 'pointmini']
	];
	/** La vida de cada uno si la oleada no dice otra. */
	static final HP:Map<String, Float> = [
		'spirit_white' => 15, 'spirit_red' => 30, 'spirit_blue' => 22, 'spirit_purple' => 40, 'minispirit' => 1, 'fairycannon' => 26,
		'nenuphar' => 24, 'spinning_blue' => 13, 'spinning_red' => 13
	];
	/** Spirit.ts: llega a su sitio a min(90, distancia x 3) con un vaiven, espera 2,5 s y se va acelerando 270 hasta 90. */
	static inline final SPIRIT_MAX:Float = 90;
	static inline final SPIRIT_WAIT:Float = 2.5;
	static inline final SPIRIT_ACCEL:Float = 270;
	/** Spinning.ts: entra a min(300, distancia x 12), sube despacio 1,5 s y sale disparado (2400 hasta 300). */
	static inline final SPIN_MAX:Float = 300;
	static inline final SPIN_WAIT:Float = 1.5;
	static inline final SPIN_ACCEL:Float = 2400;
	/** FairyCannon.ts: baja despacio. */
	static inline final CANNON_FALL:Float = 25;
	/** IceButterfly.ts: sube desde abajo hasta arriba, espera 3,5 s y se va; cerca de ella se va mas lento (radio de ToD). */
	static inline final BUTTERFLY_STOP:Float = 35;
	static inline final BUTTERFLY_WAIT:Float = 3.5;
	static inline final BUTTERFLY_ENTER:Float = 80;
	static inline final BUTTERFLY_LEAVE:Float = 100;
	public static inline final BUTTERFLY_FREEZE:Float = 64;

	public var kind:String;
	public var route:String;
	/** Su oleada (data/danmaku/<nivel>.json). */
	public var wave:Dynamic;
	public var engines:Array<DmEngine> = [];
	public var screamed:Bool = false;
	/** > 0: cerca se va mas lento (radio de ToD). */
	public var freeze:Float = 0;
	var t:Float = 0;
	var arc:Float = 0;
	var stopped:Float = 0;
	var entered:Bool = false;
	// a donde va (pixeles de ToD) y como se va: rutas de los espiritus, los nenufares y los que giran
	var goX:Float = 0;
	var goY:Float = 0;
	var arrived:Bool = false;
	var leaveSpeed:Float = 0;
	var leaveX:Float = 0;
	var leaveY:Float = -1;

	public function start(wave:Dynamic, x:Float, y:Float)
	{
		this.wave = wave;
		kind = DanmakuData.str(wave, 'enemy', 'fairy_blue');
		route = DanmakuData.str(wave, 'path', 'straight');
		hp = maxHp = DanmakuData.num(wave, 'hp', HP.exists(kind) ? HP.get(kind) : 9);
		engines = [for (name in DanmakuData.list(wave, 'patterns')) if (DanmakuData.pattern(name) != null) new DmEngine(DanmakuData.pattern(name))];
		cx = x * DmPlayer.K;
		cy = y * DmPlayer.K;
		t = stopped = 0;
		arc = Math.PI / 2;
		screamed = entered = arrived = false;
		leaveSpeed = 0;
		// el sitio en el que se para: `stop` [x, y] de la oleada, o el de su ruta en ToD
		var stop:Array<Dynamic> = DanmakuData.list(wave, 'stop');
		goX = stop.length > 0 ? stop[0] : x;
		goY = stop.length > 1 ? stop[1] : y;
		switch (route)
		{
			case 'pass-left':
				if (stop.length == 0) goX = 166;
				leaveX = -1;
				leaveY = 0;
			case 'pass-right':
				if (stop.length == 0) goX = 90;
				leaveX = 1;
				leaveY = 0;
			case 'stop-descend':
				if (stop.length < 2) goY = 120;
				leaveX = 0;
				leaveY = 1;
			case 'nenuphar':
				if (stop.length < 2) goY = 110;
				leaveX = 0;
				leaveY = 1;
			case 'spin':
				if (stop.length < 2) goY = 70;
				leaveX = x < 128 ? -0.7 : 0.7;
				leaveY = -0.7;
			default:
		}
		freeze = kind == 'icebutterfly' ? BUTTERFLY_FREEZE : 0;
		alpha = 1;
		open = false;
		animation.destroyAnimations();
		look(kind == 'mandragora' ? 'mandragora_hidden' : kind);
		place();
	}

	function look(name:String)
	{
		animation.addByPrefix(name, name + '_', 8, true);
		animation.play(name);
		updateHitbox();
	}

	/** Avanza por su ruta. Devuelve si acaba de gritar (mandragora). */
	public function walk(dt:Float):Bool
	{
		var scream:Bool = false;
		var v:Float = FAIRY_SPEED * DmPlayer.K * dt;
		t += dt;
		switch (route)
		{
			case 'diagonal-left', 'diagonal-right':
				cx += route == 'diagonal-right' ? v : -v;
				cy += v * 0.3;
			case 'turn-left', 'turn-right':
				if (t >= TURN_AFTER) arc = route == 'turn-right' ? Math.min(Math.PI, arc + TURN_RATE * dt) : Math.max(0, arc - TURN_RATE * dt);
				cx += Math.cos(arc) * v;
				cy += Math.sin(arc) * v;
			case 'mandragora':
				cy += MANDRAGORA_SPEED * DmPlayer.K * dt;
				if (!screamed && t >= SCREAM_AT)
				{
					scream = screamed = true;
					look('mandragora_screaming');
				}
			case 'rise': // Moth.ts: sube desde abajo, se queda 3 s y se va por arriba
				if (cy > 65 * DmPlayer.K && stopped == 0) cy -= 80 * DmPlayer.K * dt;
				else if (stopped < 3) stopped += dt;
				else
				{
					stopped += dt;
					cy -= Math.min(100, (stopped - 3) * 300) * DmPlayer.K * dt;
				}
			case 'butterfly': // IceButterfly.ts: sube hasta arriba, espera y se va acelerando
				if (stopped == 0 && cy > BUTTERFLY_STOP * DmPlayer.K) cy = Math.max(BUTTERFLY_STOP * DmPlayer.K, cy - BUTTERFLY_ENTER * DmPlayer.K * dt);
				else
				{
					stopped += dt;
					if (stopped > BUTTERFLY_WAIT) cy -= Math.min(BUTTERFLY_LEAVE, (stopped - BUTTERFLY_WAIT) * BUTTERFLY_LEAVE * 3) * DmPlayer.K * dt;
				}
			case 'pass-left', 'pass-right', 'stop-descend', 'nenuphar':
				// Spirit.ts y Nenuphar.ts: van a su sitio frenando, con un vaiven, esperan y se van acelerando
				if (!arrived)
				{
					var dx:Float = goX * DmPlayer.K - cx;
					var dy:Float = goY * DmPlayer.K - cy;
					var d:Float = Math.sqrt(dx * dx + dy * dy);
					var sp:Float = Math.min(SPIRIT_MAX, d / DmPlayer.K * 3) * DmPlayer.K;
					if (d < 1.5)
						arrived = true;
					else
					{
						cx += dx / d * Math.min(d, sp * dt);
						cy += dy / d * Math.min(d, sp * dt);
					}
					if (route != 'nenuphar') cy += Math.sin(2 * t) * 30 * DmPlayer.K * dt * 0.25;
				}
				else if (stopped < SPIRIT_WAIT) stopped += dt;
				else
				{
					leaveSpeed = Math.min(SPIRIT_MAX, leaveSpeed + SPIRIT_ACCEL * dt);
					cx += leaveX * leaveSpeed * DmPlayer.K * dt;
					cy += leaveY * leaveSpeed * DmPlayer.K * dt;
				}
			case 'spin':
				if (!arrived)
				{
					var dx:Float = goX * DmPlayer.K - cx;
					var dy:Float = goY * DmPlayer.K - cy;
					var d:Float = Math.sqrt(dx * dx + dy * dy);
					var sp:Float = Math.min(SPIN_MAX, d / DmPlayer.K * 12) * DmPlayer.K;
					if (d < 1.5) arrived = true;
					else
					{
						cx += dx / d * Math.min(d, sp * dt);
						cy += dy / d * Math.min(d, sp * dt);
					}
				}
				else if (stopped < SPIN_WAIT)
				{
					stopped += dt;
					cy -= 25 * DmPlayer.K * dt * 0.2;
				}
				else
				{
					leaveSpeed = Math.min(SPIN_MAX, leaveSpeed + SPIN_ACCEL * dt);
					cx += leaveX * leaveSpeed * DmPlayer.K * dt;
					cy += leaveY * leaveSpeed * DmPlayer.K * dt;
				}
			case 'cannon':
				cy += CANNON_FALL * DmPlayer.K * dt;
			case 'descend': // BubbleFairy.ts: baja, se frena un momento y sigue
				if (cy < 110 * DmPlayer.K) cy += v;
				else if (stopped < 1.5)
				{
					stopped += dt;
					cy += 8 * DmPlayer.K * dt;
				}
				else cy += v;
			default: // straight
				cy += v;
		}
		place();
		return scream;
	}

	/** Ya ha pasado por el campo y se ha ido. */
	public function gone(w:Float, h:Float):Bool
	{
		if (cx > -8 && cx < w + 8 && cy > -8 && cy < h + 8) entered = true;
		return (entered && (cx < -30 || cx > w + 30 || cy < -30 || cy > h + 30)) || t > 30;
	}
}
