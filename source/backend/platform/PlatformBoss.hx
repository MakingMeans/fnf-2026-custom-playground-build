package backend.platform;

import backend.platform.PlatformWorld.PlatformState;

/** Algo que ha soltado ella. Todo entero, en 1/256 de pixel; `x` e `y`, su centro. */
typedef BossShot =
{
	var kind:Int;
	var x:Int;
	var y:Int;
	var vx:Int;
	var vy:Int;
	/** Pasos que lleva, y botes que ha dado. */
	var t:Int;
	var hops:Int;
}

/** Como va la pelea. `x` e `y`, el centro de sus pies. */
typedef BossState =
{
	var act:Int;
	/** Pasos que lleva con eso. */
	var t:Int;
	var x:Int;
	var y:Int;
	/** Mira a la derecha. */
	var right:Bool;
	/** Hacia que lado corre. */
	var side:Bool;
	/** Los pisotones que le quedan a ella, los golpes que aguanta BF y los pasos que no le pueden dar otra vez. */
	var life:Int;
	var hearts:Int;
	var safe:Int;
	var attack:Int;
	/** Ataques que lleva desde el ultimo pisoton. */
	var round:Int;
	/** Por que objeto empieza a tirar. */
	var deck:Int;
	var seed:Int;
	/** La seta ya ha caido: una por mitad. */
	var fed:Bool;
	/** Las veces que se ha intentado: cambia los dos sitios de ORDER que tienen dos ataques. */
	var mix:Int;
	var shots:Array<BossShot>;
}

/**
 * La pelea contra MariSAD, en el Black Switch (27/12/2026, idea suya; docs/PLAN_MARISAD.md): las reglas, sin nada que se vea, para que tools/platform_check la juegue entera.
 * Como los jefes «contra otro personaje» de los hacks de Super Mario World, pero mas facil: antes de cada ataque le sale encima lo que va a usar y despues descansa.
 *  - Ella, diez pisotones (el, 28/12/2026; eran cinco); BF, tres golpes. Al tercero se repite la pelea.
 *  - Se la puede pisar siempre, menos con algo encima de la cabeza, volando o corriendo a su sitio. Su cuerpo solo hace dano cayendo en picado.
 *  - Cada pisoton trae su ataque (ORDER). Lo prestado: las cosas, la flor de fuego, la capa y las estrellas. Lo suyo, de Touhou (el, 28/12/2026): Blazing Star (embiste en la
 *    escoba: la primera pasada por el suelo, se salta; la segunda por alto, se queda uno abajo), Stardust Reverie (desde arriba le llueven estrellas), Earthlight Ray (columnas
 *    de luz donde avisa), Asteroid Belt (estrellas en fila, a dos alturas) y Orreries Sun (cuatro orbes que le dan vueltas y luego salen a por el).
 *  - **Los Master Spark** (el, 28/12/2026: «que los primeros sean de verdad y que solo el ultimo se le estropee»): el primero, de lado a lado (hay que ponerse detras de ella);
 *    el segundo, desde el aire hacia abajo, y le persigue; el ultimo se apaga nada mas salir, no le hace caso y le explota en la cara.
 *  - Raymond, desde su nube, le tira una seta en cada mitad: si le llega, recupera un pisoton; BF puede cogerla antes, y le cura a el.
 */
class PlatformBoss
{
	/** Lo que hace: aun no ha llegado BF; ha llegado (y se para); corre a su lado; avisa; ataca; descansa; bajo el sombrero; a por la seta; vencida; se ha ido. */
	public static inline final AWAY:Int = 0;
	public static inline final MET:Int = 1;
	public static inline final RUN:Int = 2;
	public static inline final WARN:Int = 3;
	public static inline final ATTACK:Int = 4;
	public static inline final REST:Int = 5;
	public static inline final HIDE:Int = 6;
	public static inline final CHASE:Int = 7;
	public static inline final LOST:Int = 8;
	public static inline final GONE:Int = 9;

	public static inline final BORROW:Int = 0;
	public static inline final FIRE:Int = 1;
	public static inline final CAPE:Int = 2;
	public static inline final STARS:Int = 3;
	public static inline final SPARK:Int = 4;
	public static inline final BLAZE:Int = 5;
	public static inline final DUST:Int = 6;
	public static inline final RAY:Int = 7;
	/** El Master Spark desde el aire, las estrellas en fila, los orbes y el Master Spark que falla. */
	public static inline final METEOR:Int = 8;
	public static inline final BELT:Int = 9;
	public static inline final ORBS:Int = 10;
	public static inline final FINAL:Int = 11;
	public static inline final ATTACKS:Int = 12;
	/** Lo que hace en cada pisoton; con dos, uno en cada intento. */
	static final ORDER:Array<Array<Int>> = [[BORROW], [FIRE], [BLAZE], [SPARK], [STARS], [CAPE], [BELT, RAY], [METEOR], [ORBS, DUST], [FINAL]];
	/** De donde sale el siguiente cuando no se la consigue pisar. */
	static final OTHERS:Array<Int> = [BORROW, FIRE, BLAZE, DUST, RAY, BELT, ORBS];

	public static inline final EGG:Int = 0;
	public static inline final PUMPKIN:Int = 1;
	public static inline final KEY:Int = 2;
	public static inline final BALL:Int = 3;
	public static inline final FLAME:Int = 4;
	public static inline final STAR:Int = 5;
	public static inline final MUSHROOM:Int = 6;
	/** Una estrella que cae recta, y una columna de luz (`x`, su centro; `t`, desde que aviso). */
	public static inline final DROP:Int = 7;
	public static inline final PILLAR:Int = 8;
	/** Una estrella de Asteroid Belt, que va recta, y un orbe ya lanzado. En estos dos y en DROP, que no botan, `hops` es su color. */
	public static inline final STREAK:Int = 9;
	public static inline final ORB:Int = 10;

	static inline final ONE:Int = PlatformWorld.ONE;
	static inline final TILE:Int = PlatformWorld.TILE;

	public static inline final LIFE:Int = 10;
	public static inline final HEARTS:Int = 3;
	/** Lo que tarda BF en pararse al llegar. */
	public static inline final CALM:Int = 40;
	/** Desde el borde del sitio, donde salta: la vista ya la enseña a ella y al interruptor. */
	public static inline final NEAR:Int = 4;
	/** Lo que dura el aviso, y estar bajo el sombrero. */
	public static inline final WARNING:Int = 48;
	public static inline final HIDING:Int = 46;
	static final RESTS:Array<Int> = [120, 120, 150, 160, 170, 170, 140, 140, 170, 120, 130, 260];
	/** En un sitio mas ancho que el de siempre (13 casillas), BF tarda mas en alcanzarla: por cada casilla de mas, descansa esto de mas. */
	static inline final REACH:Int = 14;
	/** Lo que corre, y a que distancia de la pared se planta. */
	static inline final PACE:Int = 768;
	static inline final MARGIN:Int = 44 * ONE;
	/** Su cuerpo: media anchura y alto. Y lo que se perdona al pisarla. */
	static inline final HALF:Int = 8 * ONE;
	public static inline final TALL:Int = 28 * ONE;
	static inline final KIND:Int = 14 * ONE;
	/** Medio lado de lo que tira. */
	static inline final SIZE:Int = 5 * ONE;

	/** Cosas prestadas: el paso en que tira la primera, cada cuanto las demas, lo que lleva cada una en alto y cuando acaba. */
	public static inline final THROW:Int = 6;
	public static inline final EACH:Int = 56;
	public static inline final LIFTING:Int = 28;
	static inline final ITEMS:Int = 4;
	/** Fuego: cuando suelta cada bola. */
	public static final SHOOTS:Array<Int> = [12, 56, 100];
	static inline final FIRE_END:Int = 132;
	/** Capa: lo que tarda en subir, hasta cuando sigue a BF, lo que se queda quieta antes de caer, lo alto que va y lo que corre. */
	public static inline final RISE:Int = 28;
	public static inline final FOLLOW:Int = 106;
	public static inline final LOCK:Int = 130;
	static inline final HIGH:Int = 96 * ONE;
	static inline final DRIFT:Int = 460;
	static inline final DIVE:Int = 1500;
	/** Estrellas: cuando salen, lo que duran y desde cuando parpadean. */
	public static inline final BURST:Int = 30;
	static inline final STARS_END:Int = 56;
	public static inline final STAR_LIFE:Int = 150;
	/** Master Spark: lo que apunta (ya sin girarse), lo que dura el rayo, lo que tarda en abrirse y en cerrarse, y su alto. */
	public static inline final AIM:Int = 132;
	public static inline final BEAM_ON:Int = 66;
	static inline final OPENS:Int = 5;
	static inline final SHUTS:Int = 8;
	public static inline final BEAM_TALL:Int = 46 * ONE;
	/** El de arriba (Dragon Meteor): lo alto que va, hasta cuando sigue a BF, cuando dispara, lo que dura, lo que corre barriendo y su media anchura. */
	static inline final ALOFT:Int = 112 * ONE;
	public static inline final HOVER:Int = 96;
	public static inline final DOWN:Int = 142;
	public static inline final DOWN_ON:Int = 98;
	static inline final SWEEP:Int = 256;
	public static inline final DOWN_HALF:Int = 25 * ONE;
	/** El que falla: lo que carga, las estrellas que le dan vueltas y lo que anda mientras; cuando se apaga, cuando lo intenta otra vez y cuando le explota. */
	public static inline final CHARGE:Int = 176;
	public static inline final RING:Int = 6;
	static inline final CREEP:Int = 120;
	public static inline final CUT:Int = 200;
	public static final BUZZES:Array<Int> = [262, 340];
	public static inline final BOOM:Int = 400;
	/** Asteroid Belt: cuando sale la primera fila, cada cuanto y las filas (0, a los pies; 1, por encima; 2, de las que piden el salto entero). */
	static inline final BELT_FROM:Int = 16;
	static inline final BELT_EACH:Int = 50;
	static final BELTS:Array<Array<Int>> = [[0, 1, 2, 0], [0, 2, 1, 2]];
	static final ROWS:Array<Array<Int>> = [[8], [38, 54], [8, 24]];
	static inline final STREAM:Int = 500;
	/** Orreries Sun: los orbes, cuando sale el primero y cada cuanto los demas. */
	public static inline final PLANETS:Int = 4;
	public static inline final ORB_GO:Int = 118;
	public static inline final ORB_EACH:Int = 26;
	static inline final ORB_SPEED:Int = 600;
	static inline final ORBS_END:Int = 224;
	/** La nube de Raymond, desde la esquina de la sala, y lo que tarda la seta en llegar encima de MariSAD. */
	public static inline final NEST_X:Int = 30;
	public static inline final NEST_Y:Int = 128;
	static inline final FEED:Int = 100;
	/** Blazing Star: cuando arranca cada pasada, lo que corre, lo alto de la segunda y cuando aterriza. */
	public static inline final DASH_LOW:Int = 16;
	public static inline final DASH_HIGH:Int = 124;
	static inline final DASH:Int = 800;
	public static inline final SKIM:Int = 44 * ONE;
	static inline final DASH_END:Int = 222;
	/** Stardust Reverie: cada cuanto cae una, hasta cuando, y donde flota ella. */
	static inline final RAIN_FROM:Int = 34;
	static inline final RAIN_EACH:Int = 22;
	static inline final RAIN_TO:Int = 184;
	public static inline final RAIN_END:Int = 228;
	/** Earthlight Ray: cuando avisa cada tanda, cuanto tarda en salir la luz y cuanto dura; media anchura. */
	public static final RAYS:Array<Int> = [8, 92];
	public static inline final RAY_WAIT:Int = 46;
	public static inline final RAY_ON:Int = 18;
	public static inline final RAY_HALF:Int = 11 * ONE;
	static inline final RAY_END:Int = 164;
	/** Vencida, lo que tarda en irse como poco. */
	public static inline final SULK:Int = 70;
	/** BF: lo que rebota al pisarla (con el salto pulsado, y sin el), y el golpe. */
	static inline final HOP:Int = 1290;
	static inline final HOP_LOW:Int = 860;
	static inline final KNOCK_X:Int = 420;
	static inline final KNOCK_Y:Int = 640;
	static inline final KNOCK_LOCK:Int = 16;
	public static inline final SAFE:Int = 90;

	/** El sitio, en 1/256 de pixel: de pared a pared, y el suelo. */
	public final left:Int;
	public final right:Int;
	public final floor:Int;
	/** Donde lo espera: al lado del interruptor; en su sala, hacia el fondo. */
	public final spot:Int;
	/** La pelea tiene su sala y el interruptor esta fuera de ella (el, 27/12/2026). */
	public final apart:Bool;

	final world:PlatformWorld;
	/** Lo de `ready`, mirado antes de mover a BF: la pelea arranca o se acaba un paso despues de que se cumpla, y el dibujo lo ve antes (su escena). */
	var due:Bool = false;

	public function new(world:PlatformWorld)
	{
		this.world = world;
		var at = world.file.boss;
		left = at.x * TILE * ONE;
		right = (at.x + at.w) * TILE * ONE;
		floor = (at.y + 1) * TILE * ONE;
		var button:Int = world.buttonAt()[0];
		apart = button < at.x || button >= at.x + at.w;
		spot = apart ? (at.x + at.w - 6) * TILE * ONE : button * TILE * ONE - 14 * ONE;
	}

	/** Esperando, antes de que llegue BF; o como si acabara de llegar, si se repite. `luck`: cuantas veces ya; cambia el orden de lo que hace. */
	public function fresh(luck:Int, ?act:Int):BossState
		return {act: act == null || act == AWAY ? AWAY : act == GONE ? GONE : MET, t: 0, x: spot, y: floor, right: false, side: true, life: LIFE, hearts: HEARTS, safe: 0, attack: BORROW, round: 0, deck: 0, seed: 7 + luck * 31, fed: false, mix: luck, shots: []};

	public static function copy(from:BossState):BossState
		return from == null ? null : {act: from.act, t: from.t, x: from.x, y: from.y, right: from.right, side: from.side, life: from.life, hearts: from.hearts, safe: from.safe, attack: from.attack,
			round: from.round, deck: from.deck, seed: from.seed, fed: from.fed, mix: from.mix, shots: [for (one in from.shots) {kind: one.kind, x: one.x, y: one.y, vx: one.vx, vy: one.vy, t: one.t, hops: one.hops}]};

	/** Las paredes estan puestas: de cuando llega BF a cuando ella se va. */
	public static inline function closed(f:BossState):Bool
		return f != null && f.act != AWAY && f.act != GONE;

	/** El interruptor no esta: lo ha tirado ella, y hasta que no se va no vuelve a caer. */
	public static inline function taken(f:BossState):Bool
		return closed(f);

	/** Se esta peleando: ni llegando ni despidiendose. */
	public static inline function fighting(f:BossState):Bool
		return f != null && f.act > MET && f.act < LOST;

	/** Lleva algo encima de la cabeza, o va volando: pisarla no le hace nada. */
	public static function covered(f:BossState):Bool
		return switch (f.act)
		{
			case WARN: true;
			case ATTACK:
				switch (f.attack)
				{
					case BORROW: lifting(f) > -1;
					case CAPE | SPARK | METEOR | FINAL: true;
					case BLAZE: f.t < DASH_END;
					case DUST: f.t < RAIN_END - RISE;
					default: false;
				}
			default: false;
		}

	/** Que lleva en alto (EGG, PUMPKIN, KEY o BALL), o -1. */
	public static function lifting(f:BossState):Int
	{
		if (f.attack != BORROW) return -1;
		if (f.act == WARN) return item(f, 0);
		if (f.act != ATTACK) return -1;
		for (k in 0...ITEMS) if (f.t <= THROW + k * EACH && f.t > THROW + k * EACH - LIFTING) return item(f, k);
		return -1;
	}

	/** El que tira en el sitio `k`: siempre los cuatro, en otro orden. */
	static inline function item(f:BossState, k:Int):Int
		return (f.deck + k * (f.deck > 3 ? 3 : 1)) % 4;

	/** El rayo esta abierto y quema: el de lado o el de arriba. */
	public static inline function burning(f:BossState):Bool
		return f.act == ATTACK && (f.attack == SPARK ? f.t >= AIM + OPENS && f.t < AIM + BEAM_ON - SHUTS : f.attack == METEOR && f.t >= DOWN + OPENS && f.t < DOWN + DOWN_ON - SHUTS);

	/** Asteroid Belt: los pasos desde que tiro la ultima fila. */
	public static function launched(f:BossState):Int
		return f.t < BELT_FROM ? 999 : (f.t - BELT_FROM) % BELT_EACH;

	/** Lo que lleva alrededor: cuantos y desde cual (los orbes se van yendo). */
	public static function circling(f:BossState):Int
		return f.act != ATTACK ? 0 : f.attack == FINAL ? (f.t < CUT ? RING : 0) : f.attack == ORBS ? (f.t < ORB_GO + (PLANETS - 1) * ORB_EACH ? PLANETS : 0) : 0;

	public static inline function thrown(f:BossState):Int
		return f.attack != ORBS || f.t < ORB_GO ? 0 : Std.int((f.t - ORB_GO) / ORB_EACH) + 1;

	/** Lo lejos que van de ella las estrellas del Master Spark que falla, y los orbes. */
	public static function ringWide(t:Int):Float
		return t < 60 ? 14 + 40 * t / 60 : 54 - 6 * Math.sin((t - 60) / 11);

	/** La estrella o el orbe `k`: su centro. */
	public static function ringAt(f:BossState, k:Int):Array<Int>
	{
		var turn:Float = f.t * 0.045 + k * Math.PI * 2 / (f.attack == ORBS ? PLANETS : RING), wide:Float = ringWide(f.t);
		return [f.x + Math.round(Math.cos(turn) * wide) * ONE, f.y - 16 * ONE + Math.round(Math.sin(turn) * wide) * ONE];
	}

	static function dice(f:BossState, sides:Int):Int
	{
		f.seed = (f.seed * 75 + 74) % 65537; // pequeno a proposito: en js no hay enteros de 32 bits
		return Std.int(f.seed / 7) % sides;
	}

	inline function go(f:BossState, act:Int)
	{
		f.act = act;
		f.t = 0;
	}

	/** BF no manda: al llegar, hasta que ella empieza; y vencida, hasta que se va. Al cruzar la raya por el aire se queda en seco y cae ahi, que si no se la salta. */
	public function hold(s:PlatformState):Bool
	{
		var f:BossState = s.fight;
		due = ready(s);
		if (f.act == MET || f.act == LOST) return true;
		if (f.act != AWAY || s.fly > 0 || s.bubble > -1 || s.x + (PlatformWorld.WIDTH * ONE >> 1) < left + NEAR * TILE * ONE) return false;
		if (s.air != 0)
		{
			s.vx = 0;
			return true;
		}
		go(f, MET);
		world.heard.push('boss');
		world.returnTo(s, [Std.int((s.x + (PlatformWorld.WIDTH * ONE >> 1)) / (TILE * ONE)), world.file.boss.y]); // de aqui se vuelve
		return true;
	}

	/** Vencida, el interruptor va a caer: si BF esta debajo, se aparta el solo. */
	public function aside(s:PlatformState):Bool
	{
		var button:Array<Int> = world.buttonAt();
		return s.fight.act == LOST && s.air == 0 && s.x + (PlatformWorld.WIDTH + 6) * ONE > button[0] * TILE * ONE && s.x < (button[0] + 2) * TILE * ONE + 6 * ONE;
	}

	/** Lo que esta a punto de pasar solo: que empiece la pelea, o que ella se vaya. El juego para ahi para sus escenas. */
	public function ready(s:PlatformState):Bool
	{
		var f:BossState = s.fight;
		return s.air == 0 && s.vx == 0 && !s.dead && (f.act == MET && f.t >= CALM || f.act == LOST && f.t >= SULK && !aside(s));
	}

	/** A pelear: ella ya ha tirado el interruptor. */
	function begin(f:BossState)
	{
		f.shots = [];
		f.x = spot;
		f.y = floor;
		f.side = true;
		f.right = true;
		f.life = LIFE;
		f.hearts = HEARTS;
		f.safe = f.round = 0;
		f.fed = false;
		go(f, RUN);
	}

	/** Despues de cada paso de BF. `jump`: si lleva el salto pulsado. */
	public function step(s:PlatformState, jump:Bool)
	{
		var f:BossState = s.fight;
		if (f.act == AWAY || f.act == GONE) return;
		if (due)
		{
			if (f.act == MET) begin(f);
			else
			{
				go(f, GONE);
				f.shots = [];
				world.returnTo(s, [Std.int((s.x + (PlatformWorld.WIDTH * ONE >> 1)) / (TILE * ONE)), world.file.boss.y]); // que no haya que vencerla otra vez
				world.heard.push('gone_boss');
			}
			return;
		}
		f.t++;
		if (f.safe > 0) f.safe--;
		var him:Int = s.x + (PlatformWorld.WIDTH * ONE >> 1);
		switch (f.act)
		{
			case RUN:
				var to:Int = f.side ? right - MARGIN : left + MARGIN;
				f.y = floor;
				if (Math.abs(to - f.x) <= PACE)
				{
					f.x = to;
					f.right = him > f.x;
					choose(f);
				}
				else
				{
					f.right = to > f.x;
					f.x += f.right ? PACE : -PACE;
				}
			case WARN:
				f.right = him > f.x;
				if (f.t >= WARNING) go(f, ATTACK);
			case ATTACK: attack(s, f, him);
			case REST:
				if (f.t >= RESTS[f.attack] + Std.int(Math.max(0, world.file.boss.w - 13)) * REACH) after(f, him);
			case HIDE:
				if (f.t >= HIDING) after(f, him);
			case CHASE:
				var food:BossShot = Lambda.find(f.shots, one -> one.kind == MUSHROOM);
				if (food == null) flee(f, him);
				else
				{
					f.right = food.x > f.x;
					if (Math.abs(food.x - f.x) > HALF) f.x += f.right ? 400 : -400; // en cuanto la tenga encima, se la come (`fly`)
				}
			default: // MET y LOST: quieta, hasta `ready`
		}
		fly(s, f, him);
		if (!s.dead) meet(s, f, him, jump);
	}

	/** Corre al lado contrario al de BF. */
	function flee(f:BossState, him:Int)
	{
		f.side = him < (left + right) >> 1;
		go(f, RUN);
	}

	/** Despues de descansar o de estar bajo el sombrero: a por la seta, si queda una; si no, al otro lado. */
	function after(f:BossState, him:Int)
	{
		if (Lambda.exists(f.shots, one -> one.kind == MUSHROOM)) go(f, CHASE);
		else flee(f, him);
	}

	/** Cada pisoton, su ataque. */
	function choose(f:BossState)
	{
		// si no consigue pisarla, el mismo pisoton le trae otro de los suyos: que no sea siempre lo mismo
		var mine:Array<Int> = ORDER[(LIFE - f.life) % ORDER.length];
		f.attack = f.round % 2 == 0 || mine[0] == FINAL ? mine[f.mix % mine.length] : OTHERS[dice(f, OTHERS.length)];
		f.round++;
		f.deck = dice(f, 8);
		go(f, WARN);
		world.heard.push('warn');
	}

	function rest(f:BossState)
	{
		go(f, REST);
		if (f.attack != STARS && f.attack != METEOR || f.fed) return;
		f.fed = true; // le cae encima (el, 28/12/2026: que la coja mas a menudo): para que no, BF tiene que quitarsela saltando. Se la tira Raymond
		var from:Int = left + NEST_X * ONE;
		f.shots.push({kind: MUSHROOM, x: from, y: floor - (NEST_Y + 10) * ONE, vx: Std.int((f.x - from) / FEED), vy: -160, t: 0, hops: 0});
		world.heard.push('mushroom');
	}

	function shoot(f:BossState, kind:Int, x:Int, y:Int, vx:Int, vy:Int)
		f.shots.push({kind: kind, x: x, y: y, vx: vx, vy: vy, t: 0, hops: 0});

	function attack(s:PlatformState, f:BossState, him:Int)
	{
		var way:Int = f.right ? 1 : -1;
		switch (f.attack)
		{
			case BORROW:
				if (lifting(f) > -1) f.right = him > f.x;
				if (f.t >= THROW && (f.t - THROW) % EACH == 0 && f.t < THROW + ITEMS * EACH)
				{
					var kind:Int = item(f, Std.int((f.t - THROW) / EACH));
					way = f.right ? 1 : -1;
					// cada cosa cae donde esta BF, y a cada una le cuesta lo suyo; la bola va rodando
					var far:Int = Std.int(Math.abs(him - f.x));
					var long:Int = switch (kind) { case EGG: 46; case PUMPKIN: 36; case KEY: 60; default: 0; }
					var speed:Int = long == 0 ? 500 : Std.int(Math.max(150, Math.min(900, far / long)));
					shoot(f, kind, f.x + way * 8 * ONE, f.y - 34 * ONE, way * speed, switch (kind) { case EGG: -900; case PUMPKIN: -620; case KEY: -1260; default: -120; });
					world.heard.push('throw');
				}
				if (f.t >= THROW + (ITEMS - 1) * EACH + 20) rest(f);
			case FIRE:
				f.right = him > f.x;
				if (SHOOTS.indexOf(f.t) > -1)
				{
					shoot(f, FLAME, f.x + way * 10 * ONE, f.y - 16 * ONE, way * 430, 200);
					world.heard.push('flame');
				}
				if (f.t >= FIRE_END) rest(f);
			case CAPE:
				if (f.t <= RISE) f.y = floor - Std.int(HIGH * f.t / RISE);
				else if (f.t <= FOLLOW)
				{
					var off:Int = him - f.x;
					f.right = off > 0;
					f.x += Std.int(Math.max(-DRIFT, Math.min(DRIFT, off)));
				}
				else if (f.t > LOCK)
				{
					if (f.t == LOCK + 1) world.heard.push('dive');
					f.y += DIVE;
					if (f.y >= floor)
					{
						f.y = floor;
						world.heard.push('slam');
						rest(f);
					}
				}
				f.x = Std.int(Math.max(left + HALF, Math.min(right - HALF, f.x)));
			case STARS:
				if (f.t == BURST)
				{
					for (one in [[-430, -620], [210, -860], [430, -620]]) shoot(f, STAR, f.x, f.y - 18 * ONE, one[0], one[1]);
					world.heard.push('stars');
				}
				if (f.t >= STARS_END) rest(f);
			case BLAZE:
				// embiste hacia donde esta el: se planta en la otra punta, o a la altura que toca
				if (f.t < DASH_LOW) f.right = him > f.x;
				else if (f.t == DASH_LOW || f.t == DASH_HIGH)
				{
					f.right = him > f.x;
					f.y = f.t == DASH_LOW ? floor : floor - SKIM;
					world.heard.push('blaze');
				}
				else if (f.t < DASH_END)
				{
					var to:Int = f.right ? right - HALF : left + HALF;
					if (f.t > DASH_HIGH - 20 && f.t < DASH_HIGH) f.y = floor - Std.int(SKIM / 20 * (f.t - DASH_HIGH + 20)); // toma altura
					else f.x = f.right ? Std.int(Math.min(to, f.x + DASH)) : Std.int(Math.max(to, f.x - DASH));
					if (f.t > DASH_END - 14) f.y = floor - Std.int(SKIM / 14 * (DASH_END - f.t)); // y baja
				}
				else
				{
					f.y = floor;
					rest(f);
				}
			case DUST:
				var middle:Int = (left + right) >> 1;
				if (f.t <= RISE) f.y = floor - Std.int(HIGH * f.t / RISE);
				else if (f.t < RAIN_END - RISE) f.x += Std.int(Math.max(-DRIFT, Math.min(DRIFT, middle - f.x)));
				else f.y = floor - Std.int(HIGH * Math.max(0, RAIN_END - f.t) / RISE);
				if (f.t == RAIN_FROM) world.heard.push('dust');
				if (f.t >= RAIN_FROM && f.t < RAIN_TO && (f.t - RAIN_FROM) % RAIN_EACH == 0)
				{
					// una de cada dos, encima de el; las otras, por donde caigan
					var k:Int = Std.int((f.t - RAIN_FROM) / RAIN_EACH);
					var at:Int = k % 2 == 0 ? him : left + TILE * ONE + dice(f, world.file.boss.w - 2) * TILE * ONE;
					shoot(f, DROP, Std.int(Math.max(left + 8 * ONE, Math.min(right - 8 * ONE, at))), floor - 176 * ONE, 0, 240);
					f.shots[f.shots.length - 1].hops = k; // su color
				}
				if (f.t >= RAIN_END) rest(f);
			case RAY:
				f.right = him > f.x;
				if (RAYS.indexOf(f.t) > -1)
				{
					// una donde esta el y otras dos a los lados, con hueco para quedarse entre ellas
					var gap:Int = (56 + dice(f, 3) * 8) * ONE;
					for (at in [him - gap, him, him + gap])
						if (at > left && at < right) shoot(f, PILLAR, at, floor, 0, 0);
					world.heard.push('aim');
				}
				if (f.t >= RAY_END) rest(f);
			case SPARK:
				// apunta andando y ya no se gira: detras de ella no llega
				if (f.t == 1) world.heard.push('aimed');
				if (f.t < AIM && Math.abs(f.x - (f.right ? right : left)) > (right - left) >> 1) f.x += way * CREEP;
				if (f.t == AIM) world.heard.push('beam');
				if (f.t >= AIM + BEAM_ON) spent(f);
			case METEOR:
				if (f.t <= RISE) f.y = floor - Std.int(ALOFT * f.t / RISE);
				else if (f.t <= HOVER)
				{
					var off:Int = him - f.x;
					f.right = off > 0;
					f.x += Std.int(Math.max(-DRIFT, Math.min(DRIFT, off)));
				}
				else if (f.t == HOVER + 1) world.heard.push('aimed');
				else if (f.t == DOWN)
				{
					// barre hacia el, si por ahi le queda sitio para correr; si se ha metido en el rincon, hacia el otro lado
					var room:Int = him > f.x ? right - f.x : f.x - left;
					f.side = (him > f.x) == (room > SWEEP * DOWN_ON + DOWN_HALF + 20 * ONE);
					world.heard.push('beam');
				}
				else if (f.t > DOWN && f.t < DOWN + DOWN_ON) f.x += f.side ? SWEEP : -SWEEP;
				else if (f.t >= DOWN + DOWN_ON)
				{
					if (f.t == DOWN + DOWN_ON) world.heard.push('spent');
					f.y = floor - Std.int(ALOFT * Math.max(0, DOWN + DOWN_ON + RISE - f.t) / RISE);
					if (f.t >= DOWN + DOWN_ON + RISE) rest(f);
				}
				f.x = Std.int(Math.max(left + HALF, Math.min(right - HALF, f.x)));
			case BELT:
				f.right = him > f.x;
				way = f.right ? 1 : -1;
				if (f.t >= BELT_FROM && (f.t - BELT_FROM) % BELT_EACH == 0)
				{
					var list:Array<Int> = BELTS[f.deck % BELTS.length], k:Int = Std.int((f.t - BELT_FROM) / BELT_EACH);
					if (k < list.length)
					{
						for (high in ROWS[list[k]])
						{
							shoot(f, STREAK, f.x + way * 10 * ONE, floor - high * ONE, way * STREAM, 0);
							f.shots[f.shots.length - 1].hops = k + (high >> 3);
						}
						world.heard.push('belt');
					}
					else rest(f);
				}
			case ORBS:
				f.right = him > f.x;
				if (f.t < ORB_GO) f.x += him > f.x ? CREEP : -CREEP;
				else if ((f.t - ORB_GO) % ORB_EACH == 0 && f.t < ORB_GO + PLANETS * ORB_EACH)
				{
					var k:Int = Std.int((f.t - ORB_GO) / ORB_EACH), at:Array<Int> = ringAt(f, k);
					var dx:Float = him - at[0], dy:Float = s.y + (PlatformWorld.HEIGHT * ONE >> 1) - at[1], far:Float = Math.max(1, Math.sqrt(dx * dx + dy * dy));
					shoot(f, ORB, at[0], at[1], Std.int(dx / far * ORB_SPEED), Std.int(dy / far * ORB_SPEED));
					f.shots[f.shots.length - 1].hops = k;
					world.heard.push('orb');
				}
				if (f.t >= ORBS_END) rest(f);
			default: // el que falla
				if (f.t < CHARGE)
				{
					f.x += him > f.x ? CREEP : -CREEP;
					f.right = him > f.x;
				}
				if (f.t == CHARGE) world.heard.push('beam');
				if (f.t == CUT) world.heard.push('cut');
				if (BUZZES.indexOf(f.t) > -1) world.heard.push('buzz');
				if (f.t >= BOOM)
				{
					world.heard.push('backfire');
					rest(f);
				}
		}
	}

	/** Se acaba el rayo. */
	inline function spent(f:BossState)
	{
		world.heard.push('spent');
		rest(f);
	}

	/** Lo que ha soltado: cae, bota y rebota en las paredes. */
	function fly(s:PlatformState, f:BossState, him:Int)
	{
		var chest:Int = s.y + (PlatformWorld.HEIGHT * ONE >> 1), i:Int = 0;
		while (i < f.shots.length)
		{
			var one:BossShot = f.shots[i], gone:Bool = false;
			one.t++;
			if (one.kind == PILLAR)
			{
				if (one.t == RAY_WAIT) world.heard.push('ray');
				if (one.t >= RAY_WAIT && one.t < RAY_WAIT + RAY_ON && f.safe == 0 && f.act != LOST && Math.abs(one.x - him) < RAY_HALF + (PlatformWorld.WIDTH * ONE >> 1))
					wound(s, f, one.x);
				if (one.t >= RAY_WAIT + RAY_ON) f.shots.remove(one);
				else i++;
				continue;
			}
			one.x += one.vx;
			one.y += one.vy;
			if (one.kind == MUSHROOM && one.t == FEED) one.vx = 0;
			var pull:Int = switch (one.kind) { case FLAME: 40; case STAR: 32; case MUSHROOM: 6; case DROP: 12; case STREAK | ORB: 0; default: 48; };
			one.vy = Std.int(Math.min(one.kind == MUSHROOM ? 260 : 1100, one.vy + pull));
			var half:Int = one.kind == FLAME ? 4 * ONE : 8 * ONE;
			if (one.x < left + half || one.x > right - half)
			{
				one.x = one.x < left + half ? left + half : right - half;
				one.vx = -one.vx;
				if (one.kind == FLAME || one.kind == BALL || one.kind == STREAK || one.kind == ORB) gone = true;
			}
			if (one.y > floor - half && one.vy > 0)
			{
				one.y = floor - half;
				if (one.kind != ORB) one.hops++;
				switch (one.kind)
				{
					case EGG:
						one.vy = -640;
						gone = one.hops > 2;
					case PUMPKIN:
						one.vy = -430;
						gone = one.hops > 5;
					case KEY:
						one.vy = -260;
						one.vx = Std.int(one.vx / 3);
						gone = one.hops > 2;
					case FLAME: one.vy = -520;
					case STAR: one.vy = -760;
					case DROP | ORB: gone = true;
					default: one.vy = 0;
				}
				if (one.kind < BALL || one.kind == BALL && one.hops == 1) world.heard.push('clack');
			}
			if (one.kind == STAR && one.t > STAR_LIFE) gone = true;
			if (Math.abs(one.x - him) < SIZE + (PlatformWorld.WIDTH * ONE >> 1) && Math.abs(one.y - chest) < SIZE + (PlatformWorld.HEIGHT * ONE >> 1))
			{
				if (one.kind == MUSHROOM)
				{
					gone = true;
					f.hearts = f.hearts < HEARTS ? f.hearts + 1 : HEARTS;
					world.heard.push('healed');
				}
				else if (f.safe == 0 && f.act != LOST)
				{
					wound(s, f, one.x);
					gone = one.kind != STAR;
				}
			}
			else if (one.kind == MUSHROOM && f.act != ATTACK && f.act != HIDE && f.act != LOST && Math.abs(one.x - f.x) <= HALF && one.y >= f.y - TALL)
			{
				gone = true;
				f.life = f.life < LIFE ? f.life + 1 : LIFE;
				f.round = 0;
				world.heard.push('eaten');
			}
			if (gone) f.shots.remove(one);
			else i++;
		}
	}

	/** Ella y BF. */
	function meet(s:PlatformState, f:BossState, him:Int, jump:Bool)
	{
		if (burning(f) && f.safe == 0 && (f.attack == SPARK ? (him - f.x) * (f.right ? 1 : -1) > 6 * ONE && s.y + PlatformWorld.HEIGHT * ONE > floor - BEAM_TALL
			: Math.abs(him - f.x) < DOWN_HALF && s.y > f.y - TALL))
		{
			wound(s, f, f.x);
			return;
		}
		if (f.safe == 0)
			for (k in thrown(f)...circling(f))
			{
				var at:Array<Int> = ringAt(f, k);
				if (Math.abs(at[0] - him) >= SIZE + (PlatformWorld.WIDTH * ONE >> 1) || Math.abs(at[1] - s.y - (PlatformWorld.HEIGHT * ONE >> 1)) >= SIZE + (PlatformWorld.HEIGHT * ONE >> 1)) continue;
				wound(s, f, at[0]);
				return;
			}
		if (f.act < WARN || f.act == HIDE || f.act >= LOST) return;
		// en la escoba va tumbada: mas baja, y todo su cuerpo golpea (no se la pisa)
		var flat:Bool = f.act == ATTACK && f.attack == BLAZE && f.t >= DASH_LOW && f.t < DASH_END;
		var feet:Int = s.y + PlatformWorld.HEIGHT * ONE, top:Int = f.y - (flat ? 18 * ONE : TALL);
		if (Math.abs(him - f.x) >= HALF + (PlatformWorld.WIDTH * ONE >> 1) || feet <= top || s.y >= f.y) return;
		if (flat)
		{
			if (f.safe == 0) wound(s, f, f.x);
			return;
		}
		if (s.vy > 0 && feet <= top + KIND)
		{
			s.vy = jump ? -HOP : -HOP_LOW;
			s.air = 99;
			s.ride = -1;
			if (covered(f))
			{
				world.heard.push('clink');
				return;
			}
			f.life--;
			f.round = 0;
			if (f.life == LIFE >> 1) f.fed = false; // la segunda vuelta trae otra seta
			f.y = floor;
			f.safe = f.safe > 30 ? f.safe : 30;
			f.shots = f.shots.filter(one -> one.kind == MUSHROOM);
			go(f, f.life > 0 ? HIDE : LOST);
			world.heard.push('stomp');
		}
		else if (f.act == ATTACK && f.attack == CAPE && f.t > LOCK && f.safe == 0) wound(s, f, f.x);
	}

	/** Un golpe: sale despedido hacia el otro lado y un rato no le pueden dar otra vez. */
	function wound(s:PlatformState, f:BossState, from:Int)
	{
		f.hearts--;
		f.safe = SAFE;
		s.vx = s.x + (PlatformWorld.WIDTH * ONE >> 1) < from ? -KNOCK_X : KNOCK_X;
		s.vy = -KNOCK_Y;
		s.lock = KNOCK_LOCK;
		s.air = 99;
		s.ride = -1;
		s.meter = s.dash = s.keeping = 0; // el golpe si que corta la carrera
		if (f.hearts > 0)
		{
			world.heard.push('ouch');
			return;
		}
		s.dead = true;
		world.heard.push('beaten');
	}
}
