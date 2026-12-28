package objects.danmaku;

import backend.DanmakuData;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup.FlxTypedGroup;
import objects.danmaku.DmSprite.DmTarget;

typedef DmStyle =
{
	var speed:Float; // pixeles de ToD por segundo (x K en el campo)
	var focusSpeed:Float;
	var frameTime:Float;
	var shot:String;
	var option:String;
	var color:FlxColor;
	/** Donde van los orbes, por disparo y segun cuantos hay (1 a 4), normal y con FOCUS, en pixeles de Touhou (`DmPlayer.TH`). */
	var spots:Array<Array<Array<Array<Float>>>>;
	var focusSpots:Array<Array<Array<Array<Float>>>>;
	/** Radio de su punto de impacto: el de Marisa es mayor, como alli. */
	var hit:Float;
	/** El dano de Touhou (`DmPlayer.TD`), por disparo y poder: `main`, cada bala de frente (de 0 a 4 de poder); `orbs`, cada orbe (de 1 a 4). */
	var main:Array<Array<Float>>;
	var orbs:Array<Array<Array<Float>>>;
}

/**
 * Reimu o Marisa, como en Touhou (rehecho el 27/12/2026, pedido del usuario): lo rapida que va cada una, cada cuanto dispara, a que velocidad y donde lleva los
 * orbes salen de los datos de Touhou 7, 10 y 11, pasados a nuestro campo (320 de ancho frente a 384). El dano, tambien el suyo (`TD`): con mas poder, los de
 * frente pegan algo menos y los orbes suman mas, y cada orbe tiene el suyo segun donde va. Dos disparos de frente cada 3 fotogramas y, por cada nivel de poder, un orbe mas. Cuatro disparos (`kind`, `arm`):
 * - Reimu 0, amuletos: los orbes, detras de ella. Salen abiertos y persiguen; con FOCUS, rectos y girando mas.
 * - Reimu 1, agujas: los orbes, a los lados y delante. Dos agujas cada uno, rectas y muy rapidas.
 * - Marisa 0, laseres: un rayo seguido desde cada orbe hasta arriba, que atraviesa todo lo que pilla.
 * - Marisa 1, misiles: arrancan despacio, aceleran y estallan; cada pareja de orbes, a destiempo.
 * Al acertar, lo que se dispara no desaparece: se deshace en tres fotogramas, tambien como alli.
 * La usan el minijuego y la ventana de la pantalla de eleccion (DanmakuSelectState): cada uno anade los sprites donde toque.
 */
class DmPlayer
{
	/** ToD juega en 256x280 y aqui el campo es de 320x352: sus posiciones y velocidades, x1,25 (los tiempos quedan iguales). */
	public static inline final K:Float = 1.25;
	public static inline final MAX_POWER:Float = 4;
	/** Un pixel de Touhou en el campo. */
	public static inline final TH:Float = 320 / 384;
	/** 24 puntos de dano de Touhou son uno de aqui: asi dos disparos de frente hacen lo mismo que antes y las jefas duran parecido. */
	public static inline final TD:Float = 1 / 24;
	/** Los amuletos salen cada 5 fotogramas. */
	static inline final COOLDOWN:Float = 5 / 60;
	static inline final SHOT_SPEED:Float = 960; // 24 px de Touhou por fotograma
	static inline final MAIN_COOLDOWN:Float = 0.05;
	static inline final HOMING_SPEED:Float = 400; // 10 px de Touhou por fotograma
	static inline final HOMING_LIFE:Float = 4;
	/** Lo que abre cada pareja de amuletos sin FOCUS, por turnos (radianes): 20, 40 y 60 grados. */
	static final FAN:Array<Float> = [0.35, 0.7, 1.05];
	/** El laser: cada 5 fotogramas da a todo lo que cruza. Medio ancho del rayo. */
	static inline final BEAM_TICK:Float = 0.0833;
	static inline final BEAM_HALF:Float = 6.5;
	static inline final BEAM_OPEN:Float = 0.07; // lo que tarda en abrirse y en irse
	// el segundo disparo. Las agujas: mas dano que los amuletos que persiguen, pero hay que apuntarlas
	static inline final NEEDLE_SPEED:Float = 1120; // 28 px de Touhou por fotograma
	static inline final NEEDLE_SIDE:Float = 6;
	// Los misiles: pocos, lentos al salir, y el estallido da tambien a lo que haya cerca
	static inline final MISSILE_EVERY:Float = 8 / 60; // cada 8 fotogramas; la segunda pareja, 4 despues
	static inline final MISSILE_SPEED:Float = 60;
	static inline final MISSILE_TILT:Float = 0.07; // 4 grados
	static inline final MISSILE_TOP:Float = 460;
	static inline final MISSILE_ACCEL:Float = 640;
	static inline final BLAST_DAMAGE:Float = 0.35;
	static inline final BLAST_REACH:Float = 34;
	static inline final SMOKE_EVERY:Float = 0.08;
	/** Giro de los yin-yang de Reimu: 1,8 rad/s en ToD (YingYangOrb.ts). */
	static inline final SPIN_SPEED:Float = 103;

	public static final STYLES:Map<String, DmStyle> = [
		'reimu' => {
			speed: 180, focusSpeed: 80, frameTime: 0.07, shot: 'reimu_ofuda_0', option: 'reimu_yin_yang_0', color: 0xFFFFD000,
			hit: 1,
			main: [[15, 14, 13, 11, 12], [15, 14, 13, 12, 10]],
			// los orbes de los lados primero y los de dentro despues, como en `spots`; las agujas, cada una de las dos
			orbs: [[[6], [6, 6], [6, 6, 7], [6, 6, 7, 7]], [[5], [4, 4], [3.5, 3.5, 6], [3, 3, 5, 5]]],
			spots: [
				[[[0, 32]], [[-32, 8], [32, 8]], [[-32, 8], [32, 8], [0, 32]], [[-32, 8], [32, 8], [-16, 32], [16, 32]]],
				[[[0, -32]], [[-32, 0], [32, 0]], [[-32, 0], [32, 0], [0, -32]], [[-32, 0], [32, 0], [-16, -32], [16, -32]]]
			],
			focusSpots: [
				[[[0, 20]], [[-16, 20], [16, 20]], [[-16, 20], [16, 20], [0, 30]], [[-16, 20], [16, 20], [-8, 30], [8, 30]]],
				[[[0, -20]], [[-16, -20], [16, -20]], [[-16, -20], [16, -20], [0, -30]], [[-16, -20], [16, -20], [-8, -30], [8, -30]]]
			]
		},
		'marisa' => {
			speed: 200, focusSpeed: 80, frameTime: 0.08, shot: 'marisa_llama_0', option: 'marisa_orbe', color: 0xFFFFE06E,
			hit: 1.5,
			main: [[15, 14, 13, 12, 11], [16, 13, 13, 12, 12]],
			orbs: [[[10], [10, 10], [9, 9, 10], [9, 9, 10, 10]], [[25], [20, 20], [18, 18, 18], [18, 18, 18, 18]]],
			spots: [
				[[[0, -32]], [[-32, 0], [32, 0]], [[-32, 0], [32, 0], [0, -32]], [[-32, 0], [32, 0], [-8, -32], [8, -32]]],
				[[[0, -32]], [[-24, 0], [24, 0]], [[-24, 0], [24, 0], [0, -32]], [[-36, 4], [36, 4], [-18, -12], [18, -12]]]
			],
			focusSpots: [
				[[[0, -24]], [[-8, -24], [8, -24]], [[-16, -24], [16, -24], [0, -24]], [[-16, 0], [16, 0], [-8, -24], [8, -24]]],
				[[[0, -24]], [[-8, -24], [8, -24]], [[-16, -12], [16, -12], [0, -26]], [[-22, -8], [22, -8], [-8, -22], [8, -22]]]
			]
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
	/** Los cuatro laseres de Marisa, uno por orbe. Van debajo de los disparos. */
	public var beams(default, null):FlxTypedGroup<DmSprite>;
	public var ring(default, null):DmSprite;
	public var hitbox(default, null):DmSprite;

	var atlas:FlxAtlasFrames;
	var cooldown:Float = 0;
	var mainCooldown:Float = 0;
	/** Cada pareja de orbes lanza a destiempo de la otra. */
	var missileTimes:Array<Float> = [0, 0];
	var volley:Int = 0;
	var beamWanted:Bool = false;
	var beamOpen:Float = 0;
	var beamTime:Float = 0;
	var soundToggle:Bool = false;
	var moved:Bool = false;
	/** Grados que lleva girados el yin-yang de Reimu (todos a la vez, como en ToD). */
	var spin:Float = 0;
	static inline final RING_SPIN:Float = 60; // grados por segundo del engranaje de FOCUS
	/** Hacia donde se mueve (-1, 0 o 1), si quien la lleva lo dice; si no (NaN), por lo que ha andado. El viento y los tirones no la inclinan. */
	public var steer:Float = Math.NaN;
	/** Hacia donde esta inclinada: -1, 0 o 1. */
	var leaning:Int = 0;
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
		beams = new FlxTypedGroup<DmSprite>();
		beams.active = false;
		for (i in 0...4)
		{
			var beam:DmSprite = new DmSprite(atlas);
			beam.frameTo('marisa_laser_0');
			beam.visible = false;
			beams.add(beam);
		}
		ring = new DmSprite(atlas);
		ring.frameTo('focus_ring');
		hitbox = new DmSprite(atlas);
		hitbox.frameTo('hitbox');
		// el engranaje y el punto de Touhou 11 (23/12/2026). La zona de choque (`HITBOX_RADIUS`) no depende de ellos
	}

	public function wear(outfit:String)
	{
		body.animation.destroyAnimations();
		// como en Touhou 11: un dibujo cada 5 fotogramas; al moverse de lado, 4 dibujos de un fotograma para inclinarse y 4 inclinada; al parar, los mismos al reves
		body.animation.addByPrefix('idle', '${who}_${outfit}_', 12, true);
		for (side in ['', 'r'])
		{
			var turn:Array<String> = [for (i in 0...4) 'turn${side}_${who}_${outfit}_$i'];
			body.animation.addByNames('in$side', turn, 60, false);
			body.animation.addByNames('lean$side', [for (i in 0...4) 'lean${side}_${who}_${outfit}_$i'], 12, true);
			turn.reverse();
			body.animation.addByNames('out$side', turn, 60, false);
		}
		body.animation.play('idle');
		leaning = 0;
		body.scale.set(DmSprite.UNIT, DmSprite.UNIT);
		body.offset.set(0, 0);
		body.origin.set(body.frameWidth / 2, body.frameHeight / 2);
	}

	/** Cambia de disparo: tambien el color de los orbes. */
	public function arm(kind:Int)
	{
		this.kind = kind;
		missileTimes = [0, MISSILE_EVERY / 2];
		beamWanted = false;
		beamOpen = 0;
		for (beam in beams.members) beam.visible = false;
		for (orb in options)
		{
			if (who == 'reimu') orb.frameTo(kind == 1 ? 'reimu_yin_yang_b_0' : style.option);
			else if (kind == 1) orb.animate([for (i in 0...4) 'marisa_orbe_b_$i'], DanmakuData.skin(style.option).rate);
			else orb.wearSkin(style.option);
		}
		for (s in shots.members) if (s != null) s.kill();
	}

	/** Se inclina hacia donde va; al cambiar de lado empieza otra vez desde el primer dibujo, sin pasar por el centro. */
	function lean(goal:Int)
	{
		if (goal != leaning)
		{
			body.animation.play(goal == 0 ? (leaning > 0 ? 'outr' : 'out') : (goal > 0 ? 'inr' : 'in'), true);
			leaning = goal;
		}
		else if (body.animation.curAnim.finished) body.animation.play(goal == 0 ? 'idle' : (goal > 0 ? 'leanr' : 'lean'));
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
		var side:Float = Math.isNaN(steer) ? (placed && Math.abs(x - lastX) > 0.2 ? x - lastX : 0) : steer;
		lastX = x;
		placed = true;
		if (dt > 0 && body.animation.curAnim != null) lean(side > 0 ? 1 : side < 0 ? -1 : 0);
		body.setPosition(hitX - body.frameWidth / 2, hitY - body.frameHeight / 2); // en los de Touhou, el punto de impacto es el centro del dibujo
		body.visible = visible;
		ring.visible = hitbox.visible = focused && visible;
		ring.cx = hitbox.cx = hitX;
		ring.cy = hitbox.cy = hitY;
		ring.angle = (ring.angle + RING_SPIN * dt) % 360;
		ring.place();
		hitbox.place();

		var count:Int = orbs();
		var spots:Array<Array<Float>> = count > 0 ? (focused ? style.focusSpots : style.spots)[kind][count - 1] : [];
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
			orb.cx += (spots[i][0] * TH - orb.cx) * slide;
			orb.cy += (spots[i][1] * TH - orb.cy) * slide;
			orb.tick(dt);
			if (who == 'reimu') orb.angle = spin; // se habia perdido al llegar los dibujos de Touhou 11 (26/12/2026)
			orb.setPosition(hitX + orb.cx - orb.frameWidth / 2, hitY + orb.cy - orb.frameHeight / 2);
		}
		placeBeams(dt, count);
	}

	/** Los laseres salen de sus orbes: se colocan con ellos. `step` pide que sigan abiertos; si no lo pide, se van solos. */
	function placeBeams(dt:Float, count:Int)
	{
		beamOpen = FlxMath.bound(beamOpen + (beamWanted ? dt : -dt) / BEAM_OPEN, 0, 1);
		beamWanted = false;
		beamTime += dt;
		for (i => beam in beams.members)
		{
			beam.visible = beamOpen > 0 && i < count && visible;
			if (!beam.visible) continue;
			var top:Float = -8;
			var from:Float = hitY + options[i].cy - 3;
			beam.cx = hitX + options[i].cx;
			beam.cy = (top + from) / 2;
			beam.alpha = beamOpen * (0.5 + 0.08 * Math.sin(beamTime * 40 + i));
			beam.scale.set(BEAM_HALF * 2 / beam.frameWidth * (0.3 + 0.7 * beamOpen), Math.max(1, from - top) / beam.frameHeight);
			beam.place();
		}
	}

	/** Dispara y mueve los disparos. `hit` recibe lo que ha tocado y el dano. */
	public function step(dt:Float, shooting:Bool, targets:Array<DmTarget>, hit:(DmTarget, Float) -> Void)
	{
		cooldown -= dt;
		mainCooldown -= dt;
		for (i in 0...missileTimes.length) missileTimes[i] -= dt;
		if (shooting && mainCooldown <= 0)
		{
			mainCooldown = Math.max(mainCooldown + MAIN_COOLDOWN, 0);
			var damage:Float = style.main[kind][orbs()] * TD;
			for (side in [-7, 7]) addShot(style.shot, x + side, y - 20, -Math.PI / 2, SHOT_SPEED, damage).broken = who == 'reimu' ? 'reimu_ofuda_r' : 'marisa_llama_r';
			if (who == 'reimu' && kind == 1)
				for (i in 0...orbs())
					for (side in [-NEEDLE_SIDE, NEEDLE_SIDE]) addShot('reimu_aguja_0', x + options[i].cx + side, y + options[i].cy - 8, -Math.PI / 2, NEEDLE_SPEED, orbDamage(i));
		}
		if (shooting && cooldown <= 0)
		{
			cooldown = Math.max(cooldown + COOLDOWN, 0);
			fire();
		}
		if (shooting && who == 'marisa')
		{
			if (kind == 0) burn(targets, hit);
			else launch();
		}
		for (s in shots.members)
		{
			if (s == null || !s.exists) continue;
			s.age += dt;
			s.tick(dt);
			if (s.life > 0) // humo y estallidos: solo se ven
			{
				if (s.age >= s.life) s.kill();
				else
				{
					s.alpha = 0.5 * (1 - s.age / s.life);
					s.cy -= s.speed * dt;
					s.place();
				}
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
					var turn:Float = s.homing * (1 + s.age * 2) * dt; // cuanto mas tarda, mas cerrado: si no, daria vueltas alrededor
					s.dir += FlxMath.bound(diff, -turn, turn);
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
			// los rectos van tan rapido que en un fotograma pueden saltarse una caja: cuenta todo lo que han recorrido
			var trail:Float = s.homing > 0 ? 0 : s.speed * dt;
			for (t in targets)
			{
				if (!t.open || !t.exists || Math.abs(s.cx - t.cx) >= t.half || s.cy >= t.cy + t.half || s.cy + trail <= t.cy - t.half) continue;
				s.kill();
				if (s.broken != null) puff(s.broken, s.cx, Math.max(s.cy, t.cy), 0.15, 3, 70);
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

	/** Lo que pega el orbe `i` con el poder de ahora. */
	inline function orbDamage(i:Int):Float
		return style.orbs[kind][orbs() - 1][i] * TD;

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

	/** Los laseres: a todo lo que cruza el rayo, por detras incluido. */
	function burn(targets:Array<DmTarget>, hit:(DmTarget, Float) -> Void)
	{
		beamWanted = true;
		if (beamOpen < 1 || beamTime < BEAM_TICK) return;
		beamTime = Math.min(beamTime - BEAM_TICK, BEAM_TICK);
		var list:Array<DmTarget> = targets.copy();
		for (i in 0...orbs())
		{
			var beamX:Float = x + options[i].cx;
			var beamY:Float = y + options[i].cy;
			for (t in list)
			{
				if (!t.open || !t.exists || Math.abs(t.cx - beamX) >= t.half + BEAM_HALF || t.cy >= beamY || t.cy < -8) continue;
				var glow:DmShot = addShot('destello_0', beamX, t.cy + t.half * 0.5, -Math.PI / 2, 40, 0);
				glow.size(0.45);
				glow.color = 0xFF9AF0FF;
				glow.life = 0.12;
				hit(t, orbDamage(i));
			}
		}
	}

	/** Los misiles: los dos primeros orbes por un lado y los otros dos a medio turno. Sin FOCUS salen un poco abiertos, una vez hacia cada lado. */
	function launch()
	{
		for (pair in 0...missileTimes.length)
		{
			if (missileTimes[pair] > 0) continue;
			missileTimes[pair] = MISSILE_EVERY;
			volley++;
			for (i in pair * 2...Std.int(Math.min(orbs(), pair * 2 + 2)))
			{
				var tilt:Float = focused ? 0 : ((i + (volley >> 1)) % 2 == 0 ? -MISSILE_TILT : MISSILE_TILT);
				var rocket:DmShot = addShot('marisa_misil_0', x + options[i].cx, y + options[i].cy, -Math.PI / 2 + tilt, MISSILE_SPEED, orbDamage(i));
				rocket.animate(['marisa_misil_0', 'marisa_misil_1'], 0.06);
				rocket.alpha = 0.85; // son pocos
				rocket.blast = BLAST_REACH;
			}
		}
	}

	function fire()
	{
		volley += who == 'reimu' ? 1 : 0;
		if (who == 'reimu' && kind == 0) for (i in 0...orbs())
		{
			var orb:DmSprite = options[i];
			// abiertos en abanico, por turnos; el orbe del centro, una vez a cada lado. Con FOCUS, rectos y girando mas
			var side:Int = Math.abs(orb.cx) < 4 ? (volley % 2 == 0 ? -1 : 1) : (orb.cx < 0 ? -1 : 1);
			var seeker:DmShot = addShot('reimu_buscador', x + orb.cx, y + orb.cy, -Math.PI / 2 + (focused ? 0 : side * FAN[volley % FAN.length]), HOMING_SPEED, orbDamage(i));
			seeker.homing = focused ? 10 : 7;
			seeker.broken = 'reimu_buscador_r';
		}
		soundToggle = !soundToggle;
		if (soundToggle && sfx != null) sfx.play('shot', x);
	}

	function addShot(frame:String, x:Float, y:Float, dir:Float, speed:Float, damage:Float):DmShot
	{
		var s:DmShot = shots.recycle(DmShot, function() return new DmShot(atlas));
		if (s.wearSkin(frame, true) == null) s.frameTo(frame); // las llamas y los destellos de Touhou no tienen ficha: su dibujo suelto
		s.alpha = 0.55; // son mas grandes que los de antes: bien transparentes para que no se confundan con las balas
		s.cx = x;
		s.cy = y;
		s.dir = dir;
		s.angle = dir * 180 / Math.PI + 90;
		s.speed = speed * K;
		s.damage = damage;
		s.color = FlxColor.WHITE;
		s.size(1);
		s.broken = null;
		s.homing = s.blast = s.smoke = s.life = 0;
		s.age = 0;
		s.place();
		return s;
	}

	/** Un dibujo suelto que no hace nada: el humo de un misil, su estallido o lo que queda de un disparo al acertar. */
	function puff(name:String, x:Float, y:Float, life:Float, count:Int = 4, rise:Float = 0)
	{
		var s:DmShot = addShot(name + '_0', x, y, -Math.PI / 2, rise, 0);
		s.animate([for (i in 0...count) '${name}_$i'], life / count);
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
	/** La tira que deja al acertar; null = nada. */
	public var broken:String = null;
	/** Mas de 0: es solo un dibujo, y dura esto. */
	public var life:Float = 0;
}
