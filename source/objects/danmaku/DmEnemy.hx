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

	/** Lo que suelta cada uno al caer (los nombres de los objetos, en DanmakuState). */
	public static final DROPS:Map<String, Array<String>> = [
		'fairy_blue' => ['powermini', 'pointmini'],
		'fairy_red' => ['powermini', 'pointmini'],
		'fairy_green' => ['bomb', 'pointmini'],
		'mandragora' => ['power', 'pointmini', 'pointmini'],
		'moth' => ['power', 'power', 'point'],
		'bubblefairy' => ['powermini', 'powermini', 'pointmini']
	];

	public var kind:String;
	public var route:String;
	public var engines:Array<DmEngine> = [];
	public var screamed:Bool = false;
	var t:Float = 0;
	var arc:Float = 0;
	var stopped:Float = 0;
	var entered:Bool = false;

	public function start(wave:Dynamic, x:Float, y:Float)
	{
		kind = DanmakuData.str(wave, 'enemy', 'fairy_blue');
		route = DanmakuData.str(wave, 'path', 'straight');
		hp = maxHp = DanmakuData.num(wave, 'hp', 9);
		engines = [for (name in DanmakuData.list(wave, 'patterns')) if (DanmakuData.pattern(name) != null) new DmEngine(DanmakuData.pattern(name))];
		cx = x * DmPlayer.K;
		cy = y * DmPlayer.K;
		t = stopped = 0;
		arc = Math.PI / 2;
		screamed = entered = false;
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
