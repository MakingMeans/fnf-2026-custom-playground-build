package objects.danmaku;

import backend.DanmakuData;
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
 * Desde el 26/12/2026, un segundo disparo para cada una (`kind`, `arm`): las agujas rectas de Reimu y los misiles de Marisa, que arrancan despacio y estallan.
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
	// el segundo disparo. Las agujas: mas dano que los amuletos que persiguen, pero hay que apuntarlas
	static inline final NEEDLE_SPEED:Float = 560;
	static inline final NEEDLE_DAMAGE:Float = 0.36;
	// Los misiles: pocos, lentos al salir, y el estallido da tambien a lo que haya cerca
	static inline final MISSILE_EVERY:Float = 0.4;
	static inline final MISSILE_SPEED:Float = 60;
	static inline final MISSILE_TOP:Float = 460;
	static inline final MISSILE_ACCEL:Float = 640;
	static inline final MISSILE_DAMAGE:Float = 1.4;
	static inline final BLAST_DAMAGE:Float = 0.7;
	static inline final BLAST_REACH:Float = 34;
	static inline final SMOKE_EVERY:Float = 0.05;
	/** Los dibujos de 48 de GPT: donde cae el punto de impacto dentro de la celda (el talle), desde su esquina. */
	/** Giro de los yin-yang de Reimu: 1,8 rad/s en ToD (YingYangOrb.ts). */
	static inline final SPIN_SPEED:Float = 103;

	public static final STYLES:Map<String, DmStyle> = [
		'reimu' => {
			speed: 150, focusSpeed: 60, frameTime: 0.07, shot: 'reimu_ofuda', option: 'reimu_yin_yang_0', color: 0xFFFFD000,
			spots: [[[0, -34]], [[-33, 0], [33, 0]], [[0, -36], [-31, 16], [31, 16]], [[-29, -22], [29, -22], [-29, 18], [29, 18]]],
			focusSpots: [[[0, -28]], [[-21, -10], [21, -10]], [[0, -30], [-20, 10], [20, 10]], [[-21, -18], [21, -18], [-21, 10], [21, 10]]]
		},
		'marisa' => {
			speed: 180, focusSpeed: 70, frameTime: 0.08, shot: 'marisa_estrella', option: 'marisa_orbe', color: 0xFFFFE06E,
			spots: [[[0, -34]], [[-33, 0], [33, 0]], [[-31, 4], [0, -34], [31, 4]], [[-34, 6], [-14, -32], [14, -32], [34, 6]]],
			focusSpots: [[[0, -30]], [[0, -40], [0, -28]], [[0, -50], [0, -39], [0, -28]], [[0, -58], [0, -48], [0, -38], [0, -28]]]
		}
	];

	public var who(default, null):String;
	/** Que disparo lleva: 0, el de siempre; 1, el segundo. */
	public var kind(default, null):Int = 0;
	public var style(default, null):DmStyle;
	public var x:Float = 0;
	public var y:Float = 0;
	/** El punto de impacto, en un pixel de pantalla (medio del campo): de ahi cuelga todo el dibujo. */
	public var hitX(default, null):Float = 0;
	public var hitY(default, null):Float = 0;
	public var power:Float = 1;
	public var focused:Bool = false;
	public var visible:Bool = true;
	public var sfx:DmSound = null; // sin el, no suena (la muestra de la pantalla de elegir)

	public var body(default, null):FlxSprite;
	public var options(default, null):Array<DmSprite> = [];
	public var shots(default, null):FlxTypedGroup<DmShot>;
	public var ring(default, null):DmSprite;
	public var hitbox(default, null):DmSprite;

	var atlas:FlxAtlasFrames;
	var cooldown:Float = 0;
	var missileTime:Float = 0;
	var soundToggle:Bool = false;
	var moved:Bool = false;
	/** Grados que lleva girados el yin-yang de Reimu (todos a la vez, como en ToD). */
	var spin:Float = 0;
	static inline final RING_SPIN:Float = 60; // grados por segundo del engranaje de FOCUS
	/** Con los dibujos de GPT se inclina al moverse de lado. */
	var lastX:Float = 0;
	var placed:Bool = false;

	public function new(atlas:FlxAtlasFrames, who:String, outfit:String)
	{
		this.atlas = atlas;
		this.who = who;
		style = STYLES.get(who);
		body = new FlxSprite();
		body.frames = atlas;
		body.antialiasing = true;
		wear(outfit);
		for (i in 0...4)
		{
			var orb:DmSprite = new DmSprite(atlas);
			// el yin-yang de Reimu gira entero (su primer dibujo); el orbe de Marisa trae sus cuatro
			if (who == 'reimu') orb.frameTo(style.option);
			else orb.wearSkin(style.option);
			options.push(orb);
		}
		shots = new FlxTypedGroup<DmShot>();
		shots.active = false;
		ring = new DmSprite(atlas);
		ring.frameTo('focus_ring');
		hitbox = new DmSprite(atlas);
		hitbox.frameTo('hitbox');
		// el engranaje y el punto de Touhou 11 (23/12/2026). La zona de choque (`HITBOX_RADIUS`) no depende de ellos
	}

	public function wear(outfit:String)
	{
		body.animation.destroyAnimations();
		body.animation.addByPrefix('idle', '${who}_${outfit}_', 10, true);
		body.animation.addByPrefix('lean', 'lean_${who}_${outfit}_', 10, true);
		body.animation.play('idle');
		body.scale.set(DmSprite.UNIT, DmSprite.UNIT);
		body.offset.set(0, 0);
		body.origin.set(body.frameWidth / 2, body.frameHeight / 2);
	}

	/** Cambia de disparo: tambien el color de los orbes. */
	public function arm(kind:Int)
	{
		this.kind = kind;
		missileTime = 0;
		for (orb in options)
		{
			if (who == 'reimu') orb.frameTo(kind == 1 ? 'reimu_yin_yang_b_0' : style.option);
			else if (kind == 1) orb.animate([for (i in 0...4) 'marisa_orbe_b_$i'], DanmakuData.skin(style.option).rate);
			else orb.wearSkin(style.option);
		}
		for (s in shots.members) if (s != null) s.kill();
	}

	public function speed():Float
		return (focused ? style.focusSpeed : style.speed) * K;

	public inline function orbs():Int
		return Std.int(FlxMath.bound(power, 0, MAX_POWER));

	/** Coloca el dibujo, los orbes (que se deslizan a su sitio al entrar y salir de FOCUS) y el punto de impacto. */
	public function place(dt:Float)
	{
		// a pixel de pantalla (medio del campo): con los dibujos suaves, ir de dos en dos se notaba a tirones
		hitX = Math.round(x * 2) / 2;
		hitY = Math.round(y * 2) / 2;
		// la fila de abajo de la hoja mira a la izquierda; hacia la derecha, volteada
		var side:Float = placed ? x - lastX : 0;
		lastX = x;
		placed = true;
		var lean:Bool = Math.abs(side) > 0.2;
		if (dt > 0 && body.animation.curAnim != null)
		{
			var want:String = lean ? 'lean' : 'idle';
			if (body.animation.curAnim.name != want) body.animation.play(want);
			if (lean) body.flipX = side > 0;
			else body.flipX = false;
		}
		body.setPosition(hitX - body.frameWidth / 2, hitY - body.frameHeight / 2); // en los de Touhou, el punto de impacto es el centro del dibujo
		body.visible = visible;
		ring.visible = hitbox.visible = focused && visible;
		ring.cx = hitbox.cx = hitX;
		ring.cy = hitbox.cy = hitY;
		ring.angle = (ring.angle + RING_SPIN * dt) % 360;
		ring.place();
		hitbox.place();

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
			orb.tick(dt);
			if (who == 'reimu') orb.angle = spin; // se habia perdido al llegar los dibujos de Touhou 11 (26/12/2026)
			orb.setPosition(hitX + orb.cx - orb.frameWidth / 2, hitY + orb.cy - orb.frameHeight / 2);
		}
	}

	/** Dispara y mueve los disparos. `hit` recibe lo que ha tocado y el dano. */
	public function step(dt:Float, shooting:Bool, targets:Array<DmTarget>, hit:(DmTarget, Float) -> Void)
	{
		cooldown -= dt;
		missileTime -= dt;
		if (shooting && cooldown <= 0)
		{
			cooldown = Math.max(cooldown + COOLDOWN, 0);
			fire();
		}
		for (s in shots.members)
		{
			if (s == null || !s.exists) continue;
			s.age += dt;
			s.tick(dt);
			if (s.life > 0) // humo y estallidos: solo se ven
			{
				if (s.age >= s.life) s.kill();
				else s.alpha = 0.5 * (1 - s.age / s.life);
				continue;
			}
			if (s.blast > 0)
			{
				s.speed = Math.min(MISSILE_TOP * K, s.speed + MISSILE_ACCEL * K * dt);
				s.smoke -= dt;
				if (s.smoke <= 0)
				{
					s.smoke = SMOKE_EVERY;
					puff('marisa_humo', s.cx + FlxG.random.float(-2, 2), s.cy + 12, 0.3);
				}
			}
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
				if (!t.open || !t.exists || Math.abs(s.cx - t.cx) >= t.half || Math.abs(s.cy - t.cy) >= t.half) continue;
				s.kill();
				if (s.blast > 0)
				{
					puff('marisa_estallido', s.cx, s.cy, 0.24);
					for (near in targets.copy())
						if (near != t && near.open && near.exists && Math.abs(s.cx - near.cx) < near.half + s.blast && Math.abs(s.cy - near.cy) < near.half + s.blast)
							hit(near, BLAST_DAMAGE);
				}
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
		for (side in [-7, 7]) addShot(style.shot, x + side, y - 20, -Math.PI / 2, SHOT_SPEED, 1);
		var launch:Bool = kind == 1 && who == 'marisa' && missileTime <= 0;
		if (launch) missileTime = MISSILE_EVERY;
		for (i in 0...orbs())
		{
			var orb:DmSprite = options[i];
			if (kind == 1)
			{
				if (who == 'reimu')
				{
					addShot('reimu_aguja_0', x + orb.cx, y + orb.cy - 8, -Math.PI / 2, NEEDLE_SPEED, NEEDLE_DAMAGE);
					continue;
				}
				if (!launch) continue;
				var rocket:DmShot = addShot('marisa_misil_0', x + orb.cx, y + orb.cy, -Math.PI / 2, MISSILE_SPEED, MISSILE_DAMAGE);
				rocket.animate(['marisa_misil_0', 'marisa_misil_1'], 0.06);
				rocket.alpha = 0.85; // son pocos
				rocket.blast = BLAST_REACH;
			}
			else if (who == 'marisa') addShot('marisa_laser', x + orb.cx, y + orb.cy, -Math.PI / 2, LASER_SPEED, LASER_DAMAGE);
			else
			{
				// los de los lados salen abiertos; con FOCUS, casi rectos y persiguiendo mas
				var side:Float = Math.abs(orb.cx) < 4 ? 0 : (orb.cx < 0 ? -1 : 1);
				addShot('reimu_buscador', x + orb.cx, y + orb.cy, -Math.PI / 2 + side * (focused ? 0.08 : 0.35), HOMING_SPEED, HOMING_DAMAGE).homing = focused ? 4.5 : 2.5;
			}
		}
		soundToggle = !soundToggle;
		if (soundToggle && sfx != null) sfx.play('shot', x);
	}

	function addShot(frame:String, x:Float, y:Float, dir:Float, speed:Float, damage:Float):DmShot
	{
		var s:DmShot = shots.recycle(DmShot, function() return new DmShot(atlas));
		if (s.wearSkin(frame) == null) s.frameTo(frame);
		s.alpha = 0.55; // son mas grandes que los de antes: bien transparentes para que no se confundan con las balas
		s.cx = x;
		s.cy = y;
		s.dir = dir;
		s.angle = dir * 180 / Math.PI + 90;
		s.speed = speed * K;
		s.damage = damage;
		s.homing = s.blast = s.smoke = s.life = 0;
		s.age = 0;
		s.place();
		return s;
	}

	/** Un dibujo suelto de cuatro fotogramas que no hace nada: el humo de un misil o su estallido. */
	function puff(name:String, x:Float, y:Float, life:Float)
	{
		var s:DmShot = addShot(name + '_0', x, y, -Math.PI / 2, 0, 0);
		s.animate([for (i in 0...4) '${name}_$i'], life / 4);
		s.life = life;
	}
}

class DmShot extends DmSprite
{
	public var dir:Float = 0;
	public var speed:Float = 0;
	public var damage:Float = 1;
	public var homing:Float = 0; // radianes por segundo que puede girar; 0 = va recto
	public var age:Float = 0;
	/** Un misil: hasta donde llega su estallido. */
	public var blast:Float = 0;
	public var smoke:Float = 0;
	/** Mas de 0: es solo un dibujo, y dura esto. */
	public var life:Float = 0;
}
