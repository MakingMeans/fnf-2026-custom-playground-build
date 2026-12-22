package objects.danmaku;

import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup.FlxTypedGroup;
import objects.danmaku.DmSprite.DmTarget;

typedef DmStyle =
{
	var speed:Float; // pixeles de ToD por segundo
	var focusSpeed:Float;
	var frameTime:Float;
	var shot:String;
	var option:String;
	var color:FlxColor;
	/** Donde van los orbes segun cuantos hay (1 a 4), normal y con FOCUS (Constants.ts). */
	var spots:Array<Array<Array<Float>>>;
	var focusSpots:Array<Array<Array<Float>>>;
}

/**
 * Reimu o Marisa, con los numeros de Touhou Tales of Danmaku (Player.ts y Constants.ts): sus dos disparos de frente y, por cada nivel de
 * poder, un orbe mas. Los orbes yin-yang de Reimu sueltan amuletos que persiguen y los hakkeros de Marisa, laseres rectos.
 * La usan el minijuego y la ventana de la pantalla de eleccion (DanmakuSelectState): cada uno anade los sprites donde toque.
 */
class DmPlayer
{
	/** ToD juega en 256x280 y aqui el campo es de 320x352: sus posiciones y velocidades, x1,25 (los tiempos quedan iguales). */
	public static inline final K:Float = 1.25;
	public static inline final MAX_POWER:Float = 4;
	static inline final COOLDOWN:Float = 0.08;
	static inline final SHOT_SPEED:Float = 320;
	static inline final HOMING_SPEED:Float = 260;
	static inline final HOMING_LIFE:Float = 4;
	static inline final HOMING_DAMAGE:Float = 0.2;
	static inline final LASER_SPEED:Float = 500;
	static inline final LASER_DAMAGE:Float = 0.4;
	static inline final HIT_SIZE:Float = 15; // los enemigos miden 32
	/** Giro de los yin-yang de Reimu: 1,8 rad/s en ToD (YingYangOrb.ts). */
	static inline final SPIN_SPEED:Float = 103;

	public static final STYLES:Map<String, DmStyle> = [
		'reimu' => {
			speed: 150, focusSpeed: 60, frameTime: 0.07, shot: 'shot_reimu', option: 'option_reimu', color: 0xFFFFD000,
			spots: [[[0, -28]], [[-28, 0], [28, 0]], [[0, -30], [-26, 15], [26, 15]], [[-24, -20], [24, -20], [-24, 16], [24, 16]]],
			focusSpots: [[[0, -20]], [[-16, -4], [16, -4]], [[0, -22], [-14, 10], [14, 10]], [[-16, -14], [16, -14], [-16, 8], [16, 8]]]
		},
		'marisa' => {
			speed: 180, focusSpeed: 70, frameTime: 0.08, shot: 'shot_marisa', option: 'option_marisa', color: 0xFFFFE06E,
			spots: [[[0, -28]], [[-28, 0], [28, 0]], [[-24, 0], [0, -28], [24, 0]], [[-30, 0], [-10, 0], [10, 0], [30, 0]]],
			focusSpots: [[[0, -24]], [[0, -30], [0, -18]], [[0, -32], [0, -22], [0, -12]], [[0, -34], [0, -24], [0, -14], [0, -4]]]
		}
	];

	public var who(default, null):String;
	public var style(default, null):DmStyle;
	public var x:Float = 0;
	public var y:Float = 0;
	/** El punto de impacto, en un pixel entero: de ahi cuelga todo el dibujo. */
	public var hitX(default, null):Int = 0;
	public var hitY(default, null):Int = 0;
	public var power:Float = 1;
	public var focused:Bool = false;
	public var visible:Bool = true;
	public var silent:Bool = false;

	public var body(default, null):FlxSprite;
	public var options(default, null):Array<DmSprite> = [];
	public var shots(default, null):FlxTypedGroup<DmShot>;
	public var ring(default, null):DmSprite;
	public var hitbox(default, null):DmSprite;

	var atlas:FlxAtlasFrames;
	var cooldown:Float = 0;
	var soundToggle:Bool = false;
	var moved:Bool = false;
	/** Grados que lleva girados el yin-yang de Reimu (todos a la vez, como en ToD). */
	var spin:Float = 0;

	public function new(atlas:FlxAtlasFrames, who:String, outfit:String)
	{
		this.atlas = atlas;
		this.who = who;
		style = STYLES.get(who);
		body = new FlxSprite();
		body.frames = atlas;
		body.antialiasing = false;
		wear(outfit);
		for (i in 0...4)
		{
			var orb:DmSprite = new DmSprite(atlas);
			orb.frameTo(style.option);
			options.push(orb);
		}
		shots = new FlxTypedGroup<DmShot>();
		shots.active = false;
		ring = new DmSprite(atlas);
		ring.frameTo('focus_ring');
		hitbox = new DmSprite(atlas);
		hitbox.frameTo('hitbox');
		// el dibujo de ToD (canvas de Player.ts, rasterizado ya a la escala de nuestro campo; 22/12/2026): sin escalar. La zona de choque
		// (`HITBOX_RADIUS`) no depende de el
	}

	public function wear(outfit:String)
	{
		body.animation.destroyAnimations();
		body.animation.addByPrefix('idle', '${who}_${outfit}_', Math.round(1 / style.frameTime), true);
		body.animation.play('idle');
		body.updateHitbox();
	}

	public function speed():Float
		return (focused ? style.focusSpeed : style.speed) * K;

	public inline function orbs():Int
		return Std.int(FlxMath.bound(power, 0, MAX_POWER));

	/** Coloca el dibujo, los orbes (que se deslizan a su sitio al entrar y salir de FOCUS) y el punto de impacto. */
	public function place(dt:Float)
	{
		hitX = Math.round(x);
		hitY = Math.round(y);
		body.setPosition(hitX - 16, hitY - 16);
		body.visible = visible;
		ring.visible = hitbox.visible = focused && visible;
		// los dos dibujos llevan su centro en una esquina de pixel (tamano par): quedan exactos sobre el punto de impacto
		ring.setPosition(hitX - ring.frameWidth / 2, hitY - ring.frameHeight / 2);
		hitbox.setPosition(hitX - hitbox.frameWidth / 2, hitY - hitbox.frameHeight / 2);

		var count:Int = orbs();
		var spots:Array<Array<Float>> = count > 0 ? (focused ? style.focusSpots : style.spots)[count - 1] : [];
		var slide:Float = moved ? Math.min(1, dt * 18) : 1;
		moved = true;
		// los yin-yang de Reimu giran (YingYangOrb.ts, SPIN_SPEED 1,8 rad/s = 103 grados/s); los hakkeros de Marisa, no
		if (who == 'reimu') spin = (spin + SPIN_SPEED * dt) % 360;
		for (i in 0...options.length)
		{
			var orb:DmSprite = options[i];
			var on:Bool = i < count;
			orb.visible = on && visible;
			if (!on)
			{
				orb.alive = false;
				continue;
			}
			// cx y cy guardan aqui el hueco respecto a ella: al aparecer, sale desde el centro
			if (!orb.alive)
			{
				orb.alive = true;
				orb.cx = orb.cy = 0;
			}
			orb.cx += (spots[i][0] - orb.cx) * slide;
			orb.cy += (spots[i][1] - orb.cy) * slide;
			orb.setPosition(Math.round(hitX + orb.cx - orb.frameWidth / 2), Math.round(hitY + orb.cy - orb.frameHeight / 2));
		}
	}

	/** Dispara y mueve los disparos. `hit` recibe lo que ha tocado y el dano. */
	public function step(dt:Float, shooting:Bool, targets:Array<DmTarget>, hit:(DmTarget, Float) -> Void)
	{
		cooldown -= dt;
		if (shooting && cooldown <= 0)
		{
			cooldown = Math.max(cooldown + COOLDOWN, 0);
			fire();
		}
		for (s in shots.members)
		{
			if (s == null || !s.exists) continue;
			s.age += dt;
			if (s.homing > 0)
			{
				if (s.age >= HOMING_LIFE)
				{
					s.kill();
					continue;
				}
				var near:DmTarget = nearest(targets, s.cx, s.cy);
				if (near != null)
				{
					var diff:Float = Math.atan2(near.cy - s.cy, near.cx - s.cx) - s.dir;
					if (diff > Math.PI) diff -= Math.PI * 2;
					else if (diff < -Math.PI) diff += Math.PI * 2;
					s.dir += FlxMath.bound(diff, -s.homing * dt, s.homing * dt);
					s.angle = s.dir * 180 / Math.PI + 90;
				}
			}
			s.cx += Math.cos(s.dir) * s.speed * dt;
			s.cy += Math.sin(s.dir) * s.speed * dt;
			s.place();
			if (s.cy < -16 || s.cy > 380 || s.cx < -12 || s.cx > 332)
			{
				s.kill();
				continue;
			}
			for (t in targets)
			{
				if (!t.open || !t.exists || Math.abs(s.cx - t.cx) >= HIT_SIZE || Math.abs(s.cy - t.cy) >= HIT_SIZE) continue;
				s.kill();
				hit(t, s.damage);
				break;
			}
		}
	}

	public static function nearest(targets:Array<DmTarget>, x:Float, y:Float):DmTarget
	{
		var best:DmTarget = null;
		var bestDist:Float = 1e9;
		for (t in targets)
		{
			if (!t.open || !t.exists) continue;
			var d:Float = (t.cx - x) * (t.cx - x) + (t.cy - y) * (t.cy - y);
			if (d >= bestDist) continue;
			bestDist = d;
			best = t;
		}
		return best;
	}

	function fire()
	{
		for (side in [-6, 6]) addShot(style.shot, x + side, y - 10, -Math.PI / 2, SHOT_SPEED, 1);
		for (i in 0...orbs())
		{
			var orb:DmSprite = options[i];
			if (who == 'marisa') addShot('laser', x + orb.cx, y + orb.cy, -Math.PI / 2, LASER_SPEED, LASER_DAMAGE);
			else
			{
				// los de los lados salen abiertos; con FOCUS, casi rectos y persiguiendo mas
				var side:Float = Math.abs(orb.cx) < 4 ? 0 : (orb.cx < 0 ? -1 : 1);
				addShot('homing', x + orb.cx, y + orb.cy, -Math.PI / 2 + side * (focused ? 0.08 : 0.35), HOMING_SPEED, HOMING_DAMAGE).homing = focused ? 4.5 : 2.5;
			}
		}
		soundToggle = !soundToggle;
		if (soundToggle && !silent) FlxG.sound.play(Paths.sound('danmaku/shot'), 0.25);
	}

	function addShot(frame:String, x:Float, y:Float, dir:Float, speed:Float, damage:Float):DmShot
	{
		var s:DmShot = shots.recycle(DmShot, function() return new DmShot(atlas));
		s.frameTo(frame);
		s.cx = x;
		s.cy = y;
		s.dir = dir;
		s.angle = dir * 180 / Math.PI + 90;
		s.speed = speed * K;
		s.damage = damage;
		s.homing = 0;
		s.age = 0;
		s.place();
		return s;
	}
}

class DmShot extends DmSprite
{
	public var dir:Float = 0;
	public var speed:Float = 0;
	public var damage:Float = 1;
	public var homing:Float = 0; // radianes por segundo que puede girar; 0 = va recto
	public var age:Float = 0;
}
