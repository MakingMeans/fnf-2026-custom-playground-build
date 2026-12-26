package backend.platform;

/**
 * Algo que se mueve o reacciona. `kind`: 'slide' (va y viene), 'crumble' (se cae al pisarlo), 'log' (se hunde con peso) o 'blink' (aparece y desaparece). Y las de
 * ideas de Celeste (25/12/2026): 'fall' (bloque entero que tiembla al pisarlo y se cae), 'zip' (arranca de golpe hasta `dx`,`dy` al pisarlo y vuelve despacio),
 * 'crystal' (tocarlo da un salto en el aire) y 'bubble' (mete a BF y lo dispara). Los dos ultimos no se pisan: `x` e `y` son su casilla.
 */
typedef PlatformThing =
{
	var kind:String;
	/** Esquina, en casillas, y ancho. */
	var x:Float;
	var y:Float;
	var w:Int;
	/** slide y zip: lo que recorre, en casillas. slide: lo que tarda en ir y volver y por donde empieza, en fotogramas.  blink: `phase` 0 o 1, su turno. */
	@:optional var dx:Float;
	@:optional var dy:Float;
	@:optional var period:Int;
	@:optional var phase:Int;
	/** fall: su alto, en casillas (1 si no se dice). */
	@:optional var h:Int;
}

/** Una corriente de aire: el rectangulo en casillas y lo que empuja por paso, en 1/256 de pixel. Con `period`, a rachas: sopla los primeros `on` pasos de cada `period`. */
typedef PlatformWind =
{
	var x:Int;
	var y:Int;
	var w:Int;
	var h:Int;
	var vx:Int;
	var vy:Int;
	@:optional var period:Int;
	@:optional var on:Int;
}

typedef PlatformFile =
{
	var name:String;
	var theme:String;
	var back:String;
	/** El dibujo de sus tablas: wood, grey o mush. */
	var plank:String;
	/** Lo que se ve en el fondo de los precipicios: '', 'lava', 'water', 'swamp', 'clouds'. */
	var front:String;
	/** 'switch' (con `color`) o 'door'. */
	var goal:String;
	@:optional var color:String;
	/** Las casillas, de arriba abajo: ver PlatformWorld.at. */
	var rows:Array<String>;
	var things:Array<PlatformThing>;
	@:optional var winds:Array<PlatformWind>;
	/** La columna de la que no se pasa (el final de Hakurei II), y donde salta la escena. */
	@:optional var limit:Int;
	@:optional var scene:Int;
}

/** Como esta el jugador. Todo entero: las posiciones y velocidades van en 1/256 de pixel. */
typedef PlatformState =
{
	var x:Int;
	var y:Int;
	var vx:Int;
	var vy:Int;
	var frame:Int;
	/** Fotogramas desde que piso suelo (0, en el suelo) y desde que pidio saltar. */
	var air:Int;
	var asked:Int;
	var held:Bool;
	/** La pieza que pisa, o -1. */
	var ride:Int;
	/** Por pieza: crumble, fall y zip, los fotogramas desde que se piso (0, en su sitio); log, lo hundido; crystal y bubble, desde que se gasto. */
	var memory:Array<Int>;
	/** Tiene un salto en el aire (un cristal). */
	var extra:Bool;
	/** En que burbuja esta metido (-1, en ninguna), cuanto lleva dentro y lo que le queda de disparo, sin gravedad. */
	var bubble:Int;
	var inside:Int;
	var dash:Int;
	/** Pasos sin mandar de lado (un muelle de pared lo acaba de lanzar). */
	var lock:Int;
	/** La fruta: 0, en su sitio; 1, la lleva; 2, guardada. Y lo que lleva pisando suelo firme con ella. */
	var fruit:Int;
	var safe:Int;
	var dead:Bool;
	var won:Bool;
}

/**
 * Las plataformas, sin nada que se vea (25/12/2026, docs/specs/platforming.md): como se mueve BF por un nivel. A 60 fotogramas fijos y con enteros, para que siempre
 * salga igual: tools/platform_check la usa para demostrar que cada nivel se puede pasar, y que Cataclysm, sin los bloques negros, no. Por eso aqui no se usa nada de
 * flixel. Las medidas son las de Super Mario World, algo mas amables (se puede saltar un poco despues de dejar el borde).
 *
 * Casillas (`rows`): `#` tierra, `=` tabla (se atraviesa por debajo), `y g r b o p n k` bloque de ese interruptor, `^` muelle, `<` `>` muelle de pared (lanza hacia
 * donde apunta), `F` la fruta, `S` donde empieza, `B` el boton (2x2, esta es su esquina de abajo a la izquierda), `D` la puerta (se entra con `enter`, arriba).
 */
class PlatformWorld
{
	public static inline final TILE:Int = 16;
	public static inline final ONE:Int = 256;
	public static inline final WIDTH:Int = 10;
	public static inline final HEIGHT:Int = 20;

	static inline final WALK:Int = 320;
	static inline final RUN:Int = 576;
	static inline final ACCEL:Int = 26;
	static inline final TURN:Int = 60;
	static inline final STOP:Int = 28;
	static inline final JUMP:Int = 1290;
	static inline final FLOAT:Int = 48;
	static inline final FALL:Int = 96;
	static inline final FASTEST:Int = 1024;
	static inline final SPRING:Int = 1860;
	/** Lo que se perdona: saltar un poco tarde o un poco antes de tocar el suelo. */
	static inline final LATE:Int = 6;
	static inline final EARLY:Int = 7;
	/** crumble: lo que aguanta y lo que tarda en volver.  blink: cada turno. */
	public static inline final HOLD:Int = 34;
	public static inline final BACK:Int = 170;
	public static inline final TURN_TIME:Int = 110;
	/** fall: lo que tiembla antes de caerse, lo que acelera cayendo y cuando vuelve. */
	public static inline final SHAKE:Int = 26;
	static inline final DROP:Int = 30;
	static inline final GONE:Int = 80;
	public static inline final FALL_BACK:Int = 210;
	/** zip: lo que tiembla, lo que tarda en ir, lo que se queda y lo que tarda en volver. */
	public static inline final ZIP_WAIT:Int = 16;
	public static inline final ZIP_GO:Int = 28;
	static inline final ZIP_STAY:Int = 30;
	static inline final ZIP_RETURN:Int = 110;
	/** crystal y bubble: lo que tardan en volver.  bubble: lo que se esta dentro, lo que dura el disparo y lo rapido que sale. */
	public static inline final CRYSTAL_BACK:Int = 150;
	public static inline final BUBBLE_BACK:Int = 100;
	public static inline final BUBBLE_HOLD:Int = 26;
	static inline final DASH:Int = 15;
	static inline final DASH_SIDE:Int = 1120;
	static inline final DASH_UP:Int = 1340;
	/** Muelle de pared: lo que empuja de lado y hacia arriba, y lo que se tarda en volver a mandar. */
	static inline final WALL_SIDE:Int = 760;
	static inline final WALL_UP:Int = 1180;
	static inline final WALL_LOCK:Int = 12;
	/** Lo mas que sube una corriente, y lo que hay que pisar suelo firme para guardar la fruta. */
	static inline final LIFT:Int = 620;
	static inline final SAFE:Int = 12;

	static final COLORS:Map<String, String> = ['y' => 'yellow', 'g' => 'green', 'r' => 'red', 'b' => 'blue', 'o' => 'orange', 'p' => 'purple', 'n' => 'brown', 'k' => 'black'];

	public final file:PlatformFile;
	public final columns:Int;
	public final lines:Int;
	/** Los interruptores pulsados. */
	public var solid:Array<String>;
	/** El boton ya esta hundido: ocupa menos y no hace nada. */
	public var pressed:Bool = false;
	public var state:PlatformState;

	/** Ya guardo la fruta (en esta vuelta, o en una de antes): no sale mas. */
	public var picked:Bool = false;

	/** Solo del ultimo paso: lo que ha pasado ('jump', 'air', 'land', 'spring', 'wall', 'crumble', 'fall', 'zip', 'bump', 'crystal', 'bubble', 'launch', 'fruit', 'berry'). */
	public var heard:Array<String> = [];

	/** tools/platform_check prueba con un BF algo peor, para que sobre margen (1000, el de siempre). */
	public var skill:Int = 1000;

	var button:Array<Int> = null;
	var door:Array<Int> = null;
	var berry:Array<Int> = null;
	/** Las piezas que paran por todos lados (fall sin haberse caido). */
	var heavy:Array<Int> = [];

	public function new(file:PlatformFile, solid:Array<String>)
	{
		this.file = file;
		this.solid = solid;
		lines = file.rows.length;
		columns = file.rows[0].length;
		for (y in 0...lines)
		{
			var at:Int = file.rows[y].indexOf('B');
			if (at > -1) button = [at, y];
			at = file.rows[y].indexOf('D');
			if (at > -1) door = [at, y];
			at = file.rows[y].indexOf('F');
			if (at > -1) berry = [at, y];
		}
		for (i => thing in file.things) if (thing.kind == 'fall') heavy.push(i);
		restart();
	}

	public function restart()
	{
		var x:Int = 1, y:Int = 1;
		for (row in 0...lines)
			if (file.rows[row].indexOf('S') > -1)
			{
				x = file.rows[row].indexOf('S');
				y = row;
			}
		state = {
			x: (x * TILE + 3) * ONE, y: ((y + 1) * TILE - HEIGHT) * ONE, vx: 0, vy: 0, frame: 0, air: 0, asked: 99, held: false, ride: -1,
			memory: [for (thing in file.things) 0], extra: false, bubble: -1, inside: 0, dash: 0, lock: 0, fruit: 0, safe: 0, dead: false, won: false
		};
	}

	public static function copy(from:PlatformState):PlatformState
		return {x: from.x, y: from.y, vx: from.vx, vy: from.vy, frame: from.frame, air: from.air, asked: from.asked, held: from.held, ride: from.ride,
			memory: from.memory.copy(), extra: from.extra, bubble: from.bubble, inside: from.inside, dash: from.dash, lock: from.lock, fruit: from.fruit, safe: from.safe,
			dead: from.dead, won: from.won};

	/** Junto al boton, para quien vuelve a uno ya pulsado. */
	public function standByButton()
	{
		state.x = (button[0] * TILE - 24) * ONE;
		state.y = ((button[1] + 1) * TILE - HEIGHT) * ONE;
	}

	public inline function buttonAt():Array<Int> return button;
	public inline function doorAt():Array<Int> return door;
	public inline function fruitAt():Array<Int> return berry;

	/** BF esta delante de la puerta, a punto para entrar. */
	public function atDoor():Bool
	{
		if (door == null || state.air != 0) return false;
		var middle:Int = Std.int(state.x / ONE) + (WIDTH >> 1);
		var feet:Int = Std.int(state.y / ONE) + HEIGHT;
		return abs(middle - (door[0] * TILE + 8)) <= 9 && abs(feet - (door[1] + 1) * TILE) <= 2;
	}

	public static inline function colorOf(char:String):String return COLORS.get(char);

	public function at(x:Int, y:Int):String
		return x < 0 || x >= columns || y < 0 || y >= lines ? '.' : file.rows[y].charAt(x);

	/** Esa casilla para por todos lados. Fuera por la izquierda y pasado el limite, una pared. */
	function blocks(x:Int, y:Int):Bool
	{
		if (x < 0 || x >= columns || (file.limit != null && x >= file.limit)) return true;
		if (y < 0 || y >= lines) return false;
		var char:String = file.rows[y].charAt(x);
		if (char == '#' || char == '^' || char == '<' || char == '>') return true;
		if (button != null && x >= button[0] && x < button[0] + 2 && y <= button[1] && y > button[1] - (pressed ? 1 : 2)) return true;
		var color:String = COLORS.get(char);
		return color != null && solid.contains(color);
	}

	// ------------------------------------------------------------------ las piezas
	/** Donde esta una pieza en ese fotograma, en 1/256 de pixel. */
	public function placeOf(index:Int, frame:Int, memory:Array<Int>):Array<Int>
	{
		var at:Array<Float> = exactOf(index, frame, memory);
		return [Math.round(at[0]) * ONE, Math.round(at[1]) * ONE];
	}

	/** Lo mismo sin redondear, en pixeles: solo para dibujar y para la camara, que asi no tiemblan. */
	public function exactOf(index:Int, frame:Int, memory:Array<Int>):Array<Float>
	{
		var thing:PlatformThing = file.things[index];
		var x:Float = thing.x * TILE;
		var y:Float = thing.y * TILE;
		switch (thing.kind)
		{
			case 'slide':
				var k:Float = (1 - Math.cos((frame + thing.phase) % thing.period / thing.period * Math.PI * 2)) / 2;
				x += thing.dx * TILE * k;
				y += thing.dy * TILE * k;
			case 'log':
				y += memory[index] / 4;
			case 'fall':
				y += dropped(memory[index]) / ONE;
			case 'zip':
				var k:Float = zipped(memory[index]);
				x += thing.dx * TILE * k;
				y += thing.dy * TILE * k;
			default:
		}
		return [x, y];
	}

	/** Lo que ha caido un bloque que se piso hace `since` pasos, en 1/256 de pixel: acelera hasta lo mas rapido que se cae. */
	static function dropped(since:Int):Int
	{
		var t:Int = since - SHAKE;
		if (t <= 0) return 0;
		var speeding:Int = min(t, Std.int(FASTEST / DROP));
		return (DROP * speeding * (speeding + 1) >> 1) + (t - speeding) * FASTEST;
	}

	/** Por donde va un bloque que arranco hace `since` pasos: 0, en su sitio; 1, al otro lado. */
	public static function zipped(since:Int):Float
	{
		var t:Int = since - ZIP_WAIT;
		if (t <= 0) return 0;
		if (t < ZIP_GO) return (t * t) / (ZIP_GO * ZIP_GO); // arranca despacio y llega a toda velocidad
		if (t < ZIP_GO + ZIP_STAY) return 1;
		return max(0, ZIP_RETURN - (t - ZIP_GO - ZIP_STAY)) / ZIP_RETURN;
	}

	/** Se puede pisar ahora. */
	public function standable(index:Int, frame:Int, memory:Array<Int>):Bool
	{
		var thing:PlatformThing = file.things[index];
		return switch (thing.kind)
		{
			case 'crumble': memory[index] < HOLD;
			case 'blink': Std.int(frame / TURN_TIME) % 2 == thing.phase;
			case 'fall': memory[index] < SHAKE + GONE;
			case 'crystal' | 'bubble': false;
			default: true;
		}
	}

	// ------------------------------------------------------------------ un fotograma
	public function step(left:Bool, right:Bool, jump:Bool, run:Bool, enter:Bool = false)
	{
		heard = [];
		var s:PlatformState = state;
		if (s.dead || s.won) return;
		var pressedJump:Bool = jump && !s.held;

		// dentro de una burbuja: quieto hasta que se dispara, hacia donde se este pulsando
		if (s.bubble > -1)
		{
			tick(s);
			s.held = jump;
			s.asked = 99;
			if (++s.inside >= BUBBLE_HOLD || (pressedJump && s.inside >= 4)) launch(s, (right ? 1 : 0) - (left ? 1 : 0));
			return;
		}

		// la pieza que pisa lo lleva
		if (s.ride > -1)
		{
			var was:Array<Int> = placeOf(s.ride, s.frame, s.memory);
			tick(s);
			if (standable(s.ride, s.frame, s.memory))
			{
				var now:Array<Int> = placeOf(s.ride, s.frame, s.memory);
				moveX(s, now[0] - was[0]);
				var up:Int = now[1] - HEIGHT * ONE;
				if (up >= s.y || !hits(s.x, up)) s.y = up;
			}
			else
			{
				s.ride = -1;
				s.air = 1;
			}
		}
		else tick(s);

		// de lado
		var top:Int = Std.int((run ? RUN : WALK) * skill / 1000);
		var wish:Int = (right ? 1 : 0) - (left ? 1 : 0);
		if (s.lock > 0) s.lock--;
		else if (s.dash == 0)
		{
			if (wish != 0)
			{
				if (s.vx * wish < 0) s.vx += wish * TURN;
				else if (s.vx * wish < top) s.vx = wish * min(top, s.vx * wish + ACCEL);
				else if (s.air == 0) s.vx = wish * max(top, s.vx * wish - ACCEL);
			}
			else if (s.air == 0) s.vx = s.vx > 0 ? max(0, s.vx - STOP) : min(0, s.vx + STOP);
		}

		// saltar
		s.asked = pressedJump ? 0 : s.asked + 1;
		s.held = jump;
		if (s.asked <= EARLY && s.air <= LATE)
		{
			s.vy = -Std.int((JUMP + abs(s.vx) / 4) * skill / 1000);
			boosted(s);
			s.air = LATE + 1;
			s.asked = 99;
			s.ride = -1;
			s.dash = 0;
			heard.push('jump');
		}
		else if (s.asked == 0 && s.extra)
		{
			s.vy = -Std.int(JUMP * skill / 1000);
			s.extra = false;
			s.asked = 99;
			s.dash = 0;
			heard.push('air');
		}
		else if (s.dash > 0) s.dash--;
		else if (s.air > 0) s.vy = min(FASTEST, s.vy + (jump ? FLOAT : FALL));

		var push:Array<Int> = windAt(s);
		if (push[1] < 0)
		{
			if (s.air > 0) s.vy = max(s.vy + push[1], min(s.vy, -LIFT));
			else if (push[1] < -FALL)
			{
				s.air = 1;
				s.vy = push[1];
				s.ride = -1;
			}
		}
		if (moveX(s, s.vx)) hitWall(s);
		if (push[0] != 0) moveX(s, push[0]);
		moveY(s);
		touch(s);

		if (s.y > (lines * TILE + 24) * ONE) s.dead = true;
		if (enter && atDoor()) s.won = true;
	}

	/** La burbuja lo suelta: de lado segun lo que se pulse, o hacia arriba. */
	function launch(s:PlatformState, way:Int)
	{
		s.memory[s.bubble] = 2;
		s.bubble = -1;
		s.inside = 0;
		s.dash = DASH;
		s.air = LATE + 1;
		s.vx = way * Std.int(DASH_SIDE * skill / 1000);
		s.vy = way == 0 ? -Std.int(DASH_UP * skill / 1000) : -Std.int(DASH_UP / 5);
		heard.push('launch');
	}

	/** Al saltar de un bloque que va lanzado, sale con su velocidad (lo de Celeste). */
	function boosted(s:PlatformState)
	{
		if (s.ride < 0 || file.things[s.ride].kind != 'zip') return;
		var t:Int = s.memory[s.ride] - ZIP_WAIT;
		if (t <= 0 || t >= ZIP_GO) return;
		var thing:PlatformThing = file.things[s.ride];
		var fast:Float = (2 * t + 1) / (ZIP_GO * ZIP_GO) * TILE * ONE; // lo que avanza en este paso, por casilla de recorrido
		s.vx = max(-DASH_SIDE, min(DASH_SIDE, s.vx + Std.int(thing.dx * fast)));
		s.vy -= max(0, min(512, -Std.int(thing.dy * fast)));
	}

	/** Lo que empuja el aire donde esta BF. */
	public function windAt(s:PlatformState):Array<Int>
	{
		var push:Array<Int> = [0, 0];
		if (file.winds == null) return push;
		var x:Int = Std.int(s.x / ONE) + (WIDTH >> 1), y:Int = Std.int(s.y / ONE) + (HEIGHT >> 1);
		for (wind in file.winds)
			if (blowing(wind, s.frame) && x >= wind.x * TILE && x < (wind.x + wind.w) * TILE && y >= wind.y * TILE && y < (wind.y + wind.h) * TILE)
			{
				push[0] += wind.vx;
				push[1] += wind.vy;
			}
		return push;
	}

	public static function blowing(wind:PlatformWind, frame:Int):Bool
		return wind.period == null || wind.period <= 0 || frame % wind.period < wind.on;

	/** Toco una pared corriendo: si es un muelle que mira hacia el, sale despedido. */
	function hitWall(s:PlatformState)
	{
		var way:Int = s.vx > 0 ? 1 : -1;
		var side:Int = way > 0 ? cell(s.x + WIDTH * ONE) : cell(s.x - 1);
		for (cy in cell(s.y)...cell(s.y + HEIGHT * ONE - 1) + 1)
			if (at(side, cy) == (way > 0 ? '<' : '>'))
			{
				s.vx = -way * Std.int(WALL_SIDE * skill / 1000);
				s.vy = -Std.int(WALL_UP * skill / 1000);
				s.air = LATE + 1;
				s.lock = WALL_LOCK;
				s.dash = 0;
				s.ride = -1;
				heard.push('wall');
				return;
			}
		s.vx = 0;
		s.dash = 0;
	}

	/** Lo que se coge al pasar: cristales, burbujas y la fruta. */
	function touch(s:PlatformState)
	{
		var x:Int = Std.int(s.x / ONE), y:Int = Std.int(s.y / ONE);
		inline function near(column:Float, row:Float, reach:Int):Bool
		{
			var cx:Int = Std.int((column + 0.5) * TILE), cy:Int = Std.int((row + 0.5) * TILE);
			return x < cx + reach && x + WIDTH > cx - reach && y < cy + reach && y + HEIGHT > cy - reach;
		}
		for (i => thing in file.things)
		{
			if (s.memory[i] != 0) continue;
			if (thing.kind == 'crystal' && !s.extra && near(thing.x, thing.y, 7))
			{
				s.extra = true;
				s.memory[i] = 1;
				heard.push('crystal');
			}
			else if (thing.kind == 'bubble' && near(thing.x, thing.y, 7))
			{
				s.bubble = i;
				s.inside = 0;
				s.memory[i] = 1;
				s.x = (Std.int((thing.x + 0.5) * TILE) - (WIDTH >> 1)) * ONE;
				s.y = (Std.int((thing.y + 0.5) * TILE) - (HEIGHT >> 1)) * ONE;
				s.vx = s.vy = 0;
				s.dash = s.lock = 0;
				s.ride = -1;
				s.air = LATE + 1;
				heard.push('bubble');
				return;
			}
		}
		if (berry == null) return;
		if (s.fruit == 0 && !picked && near(berry[0], berry[1], 7))
		{
			s.fruit = 1;
			heard.push('fruit');
		}
		// se guarda al quedarse en suelo firme: ni en una pieza, ni en el aire
		if (s.fruit != 1) return;
		s.safe = s.air == 0 && s.ride == -1 ? s.safe + 1 : 0;
		if (s.safe < SAFE) return;
		s.fruit = 2;
		heard.push('berry');
	}

	/** Un fotograma mas para las piezas. */
	function tick(s:PlatformState)
	{
		s.frame++;
		for (i => thing in file.things)
		{
			if (thing.kind == 'crumble')
			{
				if (s.memory[i] > 0 && ++s.memory[i] > HOLD + BACK) s.memory[i] = 0;
				if (s.memory[i] == 0 && s.ride == i)
				{
					s.memory[i] = 1;
					heard.push('crumble');
				}
			}
			else if (thing.kind == 'log') s.memory[i] = s.ride == i ? s.memory[i] + 3 : max(0, s.memory[i] - 2);
			else if (thing.kind == 'fall' || thing.kind == 'zip')
			{
				var whole:Int = thing.kind == 'fall' ? FALL_BACK : ZIP_WAIT + ZIP_GO + ZIP_STAY + ZIP_RETURN;
				if (s.memory[i] > 0 && ++s.memory[i] > whole) s.memory[i] = 0;
				if (s.memory[i] == 0 && s.ride == i)
				{
					s.memory[i] = 1;
					heard.push(thing.kind);
				}
			}
			else if (thing.kind == 'crystal' || (thing.kind == 'bubble' && s.bubble != i))
			{
				if (s.memory[i] > 0 && ++s.memory[i] > (thing.kind == 'crystal' ? CRYSTAL_BACK : BUBBLE_BACK)) s.memory[i] = 0;
			}
		}
	}

	static inline function abs(a:Int):Int return a < 0 ? -a : a;
	static inline function min(a:Int, b:Int):Int return a < b ? a : b;
	static inline function max(a:Int, b:Int):Int return a > b ? a : b;
	static inline function cell(at:Int):Int return Math.floor(at / (TILE * ONE));

	/** En esa posicion toca algo solido. */
	function hits(x:Int, y:Int):Bool
	{
		for (cy in cell(y)...cell(y + HEIGHT * ONE - 1) + 1)
			for (cx in cell(x)...cell(x + WIDTH * ONE - 1) + 1)
				if (blocks(cx, cy)) return true;
		for (i in heavy)
		{
			if (state.memory[i] >= SHAKE) continue; // cayendose, solo se pisa
			var thing:PlatformThing = file.things[i];
			var left:Int = Std.int(thing.x) * TILE * ONE, up:Int = Std.int(thing.y) * TILE * ONE;
			if (x < left + thing.w * TILE * ONE && x + WIDTH * ONE > left && y < up + (thing.h ?? 1) * TILE * ONE && y + HEIGHT * ONE > up) return true;
		}
		return false;
	}

	/** Devuelve si ha topado. */
	function moveX(s:PlatformState, by:Int):Bool
	{
		if (by == 0) return false;
		var to:Int = s.x + by;
		if (!hits(to, s.y))
		{
			s.x = to;
			return false;
		}
		if (hits(s.x, s.y)) return true; // dentro de algo (un bloque que se acaba de llenar): no se mueve
		s.x = by > 0 ? cell(to + WIDTH * ONE - 1) * TILE * ONE - WIDTH * ONE : (cell(to) + 1) * TILE * ONE;
		return true;
	}

	function moveY(s:PlatformState)
	{
		if (s.vy < 0)
		{
			s.ride = -1;
			var to:Int = s.y + s.vy;
			if (hits(s.x, to))
			{
				// por poco: se le deja pasar por el lado, como en los juegos de la epoca
				for (nudge in [2, -2, 4, -4])
					if (!hits(s.x + nudge * ONE, to) && !hits(s.x + nudge * ONE, s.y))
					{
						s.x += nudge * ONE;
						s.y = to;
						return;
					}
				s.y = (cell(to) + 1) * TILE * ONE;
				s.vy = 0;
				heard.push('bump');
			}
			else s.y = to;
			return;
		}

		var feet:Int = s.y + HEIGHT * ONE;
		var drop:Int = s.air == 0 ? 2 * ONE : s.vy; // en el suelo, pegado a el
		var floor:Int = feet + drop + 1;
		var found:Int = -2;
		var spring:Bool = false;
		for (cx in cell(s.x)...cell(s.x + WIDTH * ONE - 1) + 1)
		{
			var cy:Int = cell(feet + drop);
			var edge:Int = cy * TILE * ONE;
			if (feet > edge) continue;
			if (!blocks(cx, cy) && at(cx, cy) != '=') continue;
			if (edge < floor)
			{
				floor = edge;
				found = -1;
			}
			if (at(cx, cy) == '^') spring = true;
		}
		for (i => thing in file.things)
		{
			if (!standable(i, s.frame, s.memory)) continue;
			var place:Array<Int> = placeOf(i, s.frame, s.memory);
			if (s.x + WIDTH * ONE <= place[0] || s.x >= place[0] + thing.w * TILE * ONE) continue;
			// las que suben lo recogen: se mira tambien donde estaban
			var before:Int = s.frame > 0 ? placeOf(i, s.frame - 1, s.memory)[1] : place[1];
			if (feet > max(place[1], before) || feet + drop < place[1] || place[1] >= floor) continue;
			floor = place[1];
			found = i;
			spring = false;
		}
		if (found == -2)
		{
			s.y += s.air == 0 ? 0 : s.vy;
			if (s.air == 0) s.vy = 0;
			s.air++;
			s.ride = -1;
			return;
		}
		s.y = floor - HEIGHT * ONE;
		if (spring)
		{
			s.vy = -SPRING;
			s.air = LATE + 1;
			s.ride = -1;
			s.dash = 0;
			heard.push('spring');
			return;
		}
		if (s.air > 0)
		{
			heard.push('land');
			s.extra = false;
		}
		s.air = 0;
		s.vy = 0;
		s.dash = 0;
		s.ride = found;
		if (button != null && !pressed && found == -1)
		{
			var middle:Int = cell(s.x + (WIDTH * ONE >> 1));
			if (middle >= button[0] && middle < button[0] + 2 && cell(floor) == button[1] - 1) s.won = true;
		}
	}
}
