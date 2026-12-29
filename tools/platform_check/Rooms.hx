import backend.platform.PlatformBoss;
import backend.platform.PlatformWorld;
import js.lib.Float64Array;

/** Un paso del camino: lo pulsado y de donde viene. Aparte del estado, para que la memoria de. */
typedef Node = {parent:Node, act:Int};
typedef Live = {s:PlatformState, node:Node, turns:Int, done:Int, ?hops:Int};

/** Un encargo (ver tools/platform_check/atajos.py). Las casillas, desde arriba a la izquierda del recorte. */
typedef Job =
{
	var level:PlatformFile;
	var solid:Array<String>;
	/** 'pasar' (el camino rapido), 'llegar' (si hay alguna forma: la de los atajos) o 'mirar' (jugar `acts` y contar fotograma a fotograma). */
	var mode:String;
	@:optional var skill:Int;
	@:optional var hold:Int;
	/** De donde se sale: [columna, pies (la casilla sobre la que se esta), vx, vy, medidor, salto extra, en el aire, reloj]. */
	var starts:Array<Array<Float>>;
	/** La salida: rectangulo en casillas, para el centro de BF. `ground`: pisando. O ganar el nivel. */
	var exit:Array<Float>;
	@:optional var ground:Bool;
	@:optional var win:Bool;
	@:optional var fight:Bool;
	/** En orden: [numero de pieza] que coger, o [columna, casilla, radio] por donde pasar. */
	@:optional var via:Array<Array<Float>>;
	/** Lo que esta prohibido usar. */
	@:optional var ban:{?events:Array<String>, ?rides:Array<Int>, ?takes:Array<Int>, ?zones:Array<Array<Float>>, ?sprint:Bool, ?stand:Array<Array<Int>>, ?edges:Bool, ?calm:Bool};
	/** Las piezas que ya estan cogidas o abiertas, y lo de Raymond ya hecho. */
	@:optional var got:Array<Int>;
	@:optional var event:Bool;
	@:optional var limit:Int;
	/** 'pasar' por tandas: cuantos siguen a la vez, y los turnos como mucho. */
	@:optional var beam:Int;
	/** Guardar tambien a los que esperan parados (donde hay que esperar a algo; donde no, quitan sitio a los demas). */
	@:optional var wait:Bool;
	/** Contar por el error lo que piensa el jugador de mentira. */
	@:optional var tell:Bool;
	/** Lo que se le deja pensar en total, en minutos de verdad (7). */
	@:optional var minutes:Int;
	@:optional var turns:Int;
	/** 'llegar': que la carrerilla cuente (si no, siempre a tope). */
	@:optional var runway:Bool;
	/** 'cadena': el nivel entero, sala tras sala; y si se dice, antes se juega `after` hasta tocar el punto de control `check` y se cae. */
	@:optional var legs:Array<{exit:Array<Float>, ?acts:Array<Int>, ?box:Array<Int>, ?via:Array<Array<Float>>, ?ground:Bool, ?win:Bool, ?name:String}>;
	@:optional var after:Array<Int>;
	@:optional var check:Int;
	@:optional var clock:Int;
	/** 'jugar': los pasos que se le va la mano (lo normal), lo que se lo piensa al caer en firme, los intentos que aguanta y el numero de la suerte. */
	@:optional var shake:Float;
	@:optional var think:Int;
	@:optional var most:Int;
	@:optional var luck:Int;
	@:optional var weight:Float;
	@:optional var acts:Array<Int>;
	@:optional var name:String;
}

/**
 * Las salas de los niveles de plataformas, una a una, con la misma fisica del juego (28/12/2026): se pasan, cuanto se tarda y si hay forma de saltarse algo.
 * node rooms.js <encargos.json>, una linea por encargo: la respuesta en JSON. Lo usa tools/platform_check/atajos.py.
 */
class Rooms
{
	static var turn:Int = 6;

	static function main()
	{
		var fs:Dynamic = js.Lib.require('fs');
		var jobs:Array<Job> = haxe.Json.parse(fs.readFileSync(js.Syntax.code('process.argv[2]'), 'utf8'));
		for (job in jobs) print(haxe.Json.stringify(job.mode == 'mirar' ? look(job) : job.mode == 'cadena' ? chain(job) : job.mode == 'jugar' ? person(job) : search(job)));
	}

	static function world(job:Job):PlatformWorld
	{
		var world:PlatformWorld = new Swift(job.level, job.solid);
		world.skill = job.skill ?? 1000;
		if (job.event == true) world.arm();
		if (job.got != null) for (i in job.got) world.state.memory[i] = job.level.things[i].kind == 'lock' ? PlatformWorld.LOCK_OPEN : job.level.things[i].kind == 'gate' ? PlatformWorld.GATE_OPEN : 1;
		return world;
	}

	static function begin(world:PlatformWorld, from:Array<Float>):PlatformState
	{
		var s:PlatformState = PlatformWorld.copy(world.state);
		s.x = Std.int(from[0] * 4096) + 3 * 256;
		s.y = Std.int(from[1] * 4096) - PlatformWorld.HEIGHT * 256;
		s.vx = Std.int(from[2] ?? 0.0);
		s.vy = Std.int(from[3] ?? 0.0);
		s.meter = Std.int(from[4] ?? 0.0);
		if (Math.abs(s.vx) >= 576)
		{
			s.kept = s.vx < 0 ? -s.vx : s.vx;
			s.keeping = PlatformWorld.KEEP;
		}
		s.extra = (from[5] ?? 0.0) != 0;
		s.air = Std.int(from[6] ?? 0.0);
		if (from[7] != null) s.clock = Std.int(from[7]);
		if (from[8] != null) s.frame = Std.int(from[8]);
		if (s.air > 0) s.held = true;
		return s;
	}

	// ------------------------------------------------------------------ la busqueda
	/** En que paso se separan el recorte y el nivel entero, y como estaba cada uno: para saber que le falta al recorte. */
	static function apart(one:Job, start:PlatformState, whole:PlatformWorld, acts:Array<Int>, box:Array<Int>):String
	{
		var part:PlatformWorld = world(one), back:PlatformState = PlatformWorld.copy(whole.state), at:Int = 0, dx:Int = box == null ? 0 : box[0] * 4096, dy:Int = box == null ? 0 : box[1] * 4096;
		part.state = PlatformWorld.copy(start);
		var said:String = 'iguales';
		for (act in acts)
		{
			var keys:Array<Bool> = PlatformWorld.ACTS[act];
			for (_ in 0...6)
			{
				if (said != 'iguales') continue;
				at++;
				part.step(keys[0], keys[1], keys[2], keys[3], true, keys[4], keys[5]);
				whole.step(keys[0], keys[1], keys[2], keys[3], true, keys[4], keys[5]);
				var a:PlatformState = part.state, b:PlatformState = whole.state;
				if (a.x + dx != b.x || a.y + dy != b.y || a.vx != b.vx || a.vy != b.vy || a.dead != b.dead)
					said = 'paso $at, act $act: recorte ${(a.x + dx) / 4096} ${(a.y + dy) / 4096} v ${a.vx} ${a.vy} aire ${a.air} reloj ${a.clock}; entero ${b.x / 4096} ${b.y / 4096} v ${b.vx} ${b.vy} aire ${b.air} reloj ${b.clock} ${b.dead ? "muerto" : ""} ${whole.heard}';
			}
		}
		whole.state = back;
		return said;
	}

	/** Con Raymond delante (o a punto de salir: con BF en el aire espera a que pise), BF no se mueve: hasta que se va, no se ha llegado a ningun sitio. */
	static function stopped(s:PlatformState, level:PlatformFile):Bool
		return level.event != null && s.event <= PlatformWorld.CALM && (s.event > 0 || s.x / 4096 + 0.31 >= level.event.at);

	/** La meta: ganar, o llegar a la pelea, que se juega aparte (Duel). */
	static function there(s:PlatformState):Bool
		return s.won || s.fight != null && s.fight.act != PlatformBoss.AWAY;

	/** El nivel entero, de sala en sala: cada una sale de como acabo la anterior. */
	static function chain(job:Job):Dynamic
	{
		var began:Float = js.lib.Date.now();
		var first:PlatformWorld = world(job);
		if (job.clock != null) first.state.clock = job.clock;
		if (job.after != null)
		{
			for (act in job.after)
			{
				var keys:Array<Bool> = PlatformWorld.ACTS[act];
				for (_ in 0...6) if (!first.state.dead && !first.state.won) first.step(keys[0], keys[1], keys[2], keys[3], true, keys[4], keys[5]);
				if (first.state.check == job.check || first.state.dead || first.state.won) break;
			}
			if (first.state.check != job.check) return {name: job.name, ok: false, error: 'la solucion no toca el punto de control ${job.check} (esta en el ${first.state.check})'};
			first.restart();
		}
		// cada sala se busca en su recorte (mucho mas ligero) y lo que sale se juega en el nivel entero: lo que vale es eso
		var acts:Array<Int> = [], times:Array<Float> = [], tries:Int = 0, parts:Array<Array<Int>> = [];
		for (leg in job.legs)
		{
			// lo que salio la otra vez, si sigue valiendo: solo se busca de la sala que haya cambiado en adelante
			if (leg.acts != null && leg.acts.length > 0)
			{
				var before:PlatformState = PlatformWorld.copy(first.state);
				first.state = PlatformWorld.copy(before);
				for (act in leg.acts)
				{
					var keys:Array<Bool> = PlatformWorld.ACTS[act];
					for (_ in 0...6) if (!first.state.dead && !first.state.won) first.step(keys[0], keys[1], keys[2], keys[3], true, keys[4], keys[5]);
				}
				var s:PlatformState = first.state, x:Float = s.x / 4096 + 0.31, y:Float = s.y / 4096 + 0.62, fine:Bool = !s.dead;
				for (spot in leg.via ?? []) if (spot.length < 2 && s.memory[Std.int(spot[0])] == 0) fine = false;
				if (fine && !stopped(s, job.level) && (leg.win == true ? there(s) : (leg.ground == false || s.air == 0) && x >= leg.exit[0] && x < leg.exit[2] && y >= leg.exit[1] && y < leg.exit[3]))
				{
					acts = acts.concat(leg.acts);
					parts.push(leg.acts);
					times.push(leg.acts.length * 6 / 60);
					continue;
				}
				first.state = before;
			}
			var box:Array<Int> = leg.box, whole:PlatformFile = job.level, start:PlatformState = PlatformWorld.copy(first.state);
			var one:Job = Reflect.copy(job);
			var index:Array<Int> = [for (i in 0...whole.things.length) i];
			one.mode = 'pasar';
			one.ground = leg.ground;
			one.win = leg.win;
			one.exit = leg.exit;
			one.via = leg.via ?? [];
			if (box != null)
			{
				var x0:Int = box[0], y0:Int = box[1], x1:Int = box[2], y1:Int = box[3];
				var part:Dynamic = Reflect.copy(whole);
				for (field in ['event', 'race', 'boss', 'scene', 'limit', 'tip']) Reflect.deleteField(part, field);
				if (whole.event != null && whole.event.kind == 'fire') // el fuego va detras tambien en el recorte
				{
					var fire:Dynamic = Reflect.copy(whole.event);
					fire.at -= x0;
					part.event = fire;
					if (start.fire != @:privateAccess PlatformWorld.NOWHERE) start.fire -= x0 * 4096;
				}
				part.rows = [for (y in y0...y1) whole.rows[y].substring(x0, x1)];
				index = [for (i => thing in whole.things) if (thing.kind != 'board' && thing.x >= x0 - 4 && thing.x < x1 && thing.y >= y0 - 12 && thing.y < y1 + 2) i];
				part.things = [for (i in index) {var copy:Dynamic = Reflect.copy(whole.things[i]); copy.x -= x0; copy.y -= y0; copy;}];
				if (whole.winds != null) part.winds = [for (wind in whole.winds) {var copy:Dynamic = Reflect.copy(wind); copy.x -= x0; copy.y -= y0; copy;}];
				var hills:Array<Dynamic> = (whole : Dynamic).hills;
				if (hills != null) part.hills = [for (hill in hills) {var copy:Dynamic = Reflect.copy(hill); copy.x -= x0; copy.y -= y0; copy;}];
				one.level = part;
				start.x -= x0 * 4096;
				start.y -= y0 * 4096;
				start.memory = [for (i in index) start.memory[i]];
				start.aux = [for (i in index) start.aux[i]];
				start.ghost = [for (cell in start.ghost) {var y:Int = Std.int(cell / whole.rows[0].length) - y0, x:Int = cell % whole.rows[0].length - x0; if (x >= 0 && y >= 0 && x < x1 - x0 && y < y1 - y0) y * (x1 - x0) + x;}];
				start.ride = index.indexOf(start.ride);
				if (start.bubble > -1) start.bubble = index.indexOf(start.bubble);
				one.exit = [leg.exit[0] - x0, leg.exit[1] - y0, leg.exit[2] - x0, leg.exit[3] - y0];
				one.via = [for (spot in one.via) spot.length < 2 ? [index.indexOf(Std.int(spot[0]))] : [spot[0] - x0, spot[1] - y0].concat(spot.slice(2))];
			}
			var found:Dynamic = null, good:PlatformState = null;
			for (beam in [600, 2000, -2000, -5000]) // en negativo, guardando a los que esperan
			{
				one.beam = beam < 0 ? -beam : beam;
				one.wait = beam < 0;
				found = search(one, start);
				tries += found.tries;
				if (!found.ok) continue;
				first.state = PlatformWorld.copy(first.state);
				var before:PlatformState = PlatformWorld.copy(first.state);
				for (act in (found.acts : Array<Int>))
				{
					var keys:Array<Bool> = PlatformWorld.ACTS[act];
					for (_ in 0...6) if (!first.state.dead && !first.state.won) first.step(keys[0], keys[1], keys[2], keys[3], true, keys[4], keys[5]);
				}
				var s:PlatformState = first.state;
				var end:PlatformState = found.end;
				if (!s.dead && (leg.win == true ? there(s) : s.x == end.x + (box == null ? 0 : box[0] * 4096) && s.y == end.y + (box == null ? 0 : box[1] * 4096))) good = s;
				if (good != null) break;
				first.state = before;
				found = {ok: false, at: ['en el nivel entero no sale igual', apart(one, start, first, found.acts, box)], acts: found.acts, seconds: found.seconds};
			}
			acts = acts.concat(found.acts);
			parts.push(found.acts);
			times.push(Math.round(found.seconds * 10) / 10);
			js.html.Console.error('${job.name}: ${leg.name} ${good != null} ${times[times.length - 1]} s, ${found.tries} intentos, a los ${Std.int(js.lib.Date.now() - began)} ms');
			if (good == null) return {name: job.name, ok: false, leg: leg.name, at: found.at, box: box, acts: acts, parts: parts, times: times, tries: tries, ms: Std.int(js.lib.Date.now() - began)};
		}
		if (job.fight == true && first.boss != null)
		{
			// y la pelea contra MariSAD, sin un golpe
			var fight:Array<Int> = null, from:PlatformState = PlatformWorld.copy(first.state);
			for (wide in [160, 420]) if (fight == null) fight = Duel.solve(first, from, wide);
			if (fight == null) return {name: job.name, ok: false, leg: 'la pelea', at: ['no se gana sin un golpe'], acts: acts, parts: parts, times: times, tries: tries};
			acts = acts.concat(fight);
			times.push(Math.round(fight.length) / 10);
		}
		return {name: job.name, ok: true, seconds: Math.round(acts.length) / 10, acts: acts, parts: parts, times: times, tries: tries, ms: Std.int(js.lib.Date.now() - began)};
	}

	/** Lo que lleva calculado este programa, en milisegundos: no cuenta el rato que el equipo esta con otra cosa. */
	static function spent():Float return js.Syntax.code('process.cpuUsage().user') / 1000;

	/** Un jugador de mentira en una sala: sabe por donde se va, pero pulsa antes o despues de lo que debe, y en cada caida se vuelve a orientar desde donde este.
		Cuantas veces muere y donde. */
	static function person(job:Job):Dynamic
	{
		var world:PlatformWorld = world(job), luck:Int = job.luck ?? 1, began:Float = spent();
		function chance():Float
		{
			luck = js.lib.Math.imul(luck ^ luck >>> 15, 0x2C1B3C6D) + 0x9E3779B9 | 0;
			return ((luck ^ luck >>> 13) >>> 0) / 4294967296;
		}
		function hand():Int return Math.round((chance() + chance() + chance() + chance() - 2) * 1.73 * job.shake); // casi una campana
		/** El plan, tecla a tecla, con cada cambio un poco antes o un poco despues. */
		function shaky(acts:Array<Int>):Array<Array<Bool>>
		{
			var keys:Array<Array<Bool>> = [for (act in acts) for (_ in 0...6) PlatformWorld.ACTS[act].copy()];
			for (k in 0...6)
			{
				var late:Int = 0, was:Array<Bool> = [for (one in keys) one[k] == true];
				var moved:Array<Bool> = [];
				var at:Int = 0;
				while (at < was.length)
				{
					if (at == 0 || was[at] != was[at - 1]) late = at == 0 ? 0 : hand();
					for (n in Std.int(Math.max(0, at + late))...was.length) moved[n] = was[at];
					var next:Int = at + 1;
					while (next < was.length && was[next] == was[at]) next++;
					at = next;
				}
				for (n in 0...keys.length) keys[n][k] = moved[n];
			}
			return keys;
		}
		/** Va en un bloque con flecha: quien dirige corrige sobre la marcha, no se aprende el viaje de memoria. */
		function steers(s:PlatformState):Bool return s.air == 0 && s.ride > -1 && job.level.things[s.ride].kind == 'mover';
		/** Si con ese plan y ese pulso se llega vivo a lo siguiente que se pisa. */
		function imagine(from:PlatformState, acts:Array<Int>):Bool
		{
			world.state = PlatformWorld.copy(from);
			var flown:Int = 0;
			for (n => press in shaky(acts))
			{
				world.step(press[0], press[1], press[2], press[3], true, press[4], press[5]);
				if (world.state.dead) return false;
				if (world.state.won) return true;
				if (world.state.air > 0) flown++;
				else if (flown > 8 && n > 14 || n >= 60 && steers(world.state)) return true;
			}
			return true;
		}
		var known:Map<String, Array<Array<Int>>> = [], dull:Map<String, Int> = [];
		// lo que pincha, con el sitio que le deja cualquiera que no vaya a batir una marca
		var wary:Array<Array<Float>> = [], file:PlatformFile = job.level;
		for (y => row in file.rows) for (x in 0...row.length) switch (row.charAt(x))
		{
			case 'A': wary.push([x - 0.15, y + 0.15, x + 1.15, y + 1]);
			case 'V': wary.push([x - 0.15, y, x + 1.15, y + 0.85]);
			case 'L': wary.push([x + 0.15, y - 0.1, x + 1, y + 1.1]);
			case 'R': wary.push([x, y - 0.1, x + 0.85, y + 1.1]);
			default:
		}
		var timed:Bool = file.tempo != null && file.tempo > 0 || Lambda.exists(file.things, one -> one.kind == 'slide' || one.kind == 'skewer' || one.kind == 'press') || file.winds != null && Lambda.exists(file.winds, one -> one.period != null && one.period > 0);
		var fresh:PlatformState = PlatformWorld.copy(world.state); // cada vez que muere, la sala como nueva: el fuego vuelve a salir de detras
		var deaths:Array<Array<Int>> = [], steps:Int = 0, plans:Int = 0;
		while (deaths.length < job.most && spent() - began < (job.minutes ?? 7) * 60000)
		{
			world.state = PlatformWorld.copy(fresh);
			var s:PlatformState = begin(world, job.starts[Std.int(chance() * job.starts.length)]), here:Int = 0, done:Int = 0, calm:Int = 0, stuck:Bool = false;
			var wait:Int = Std.int(chance() * 4) * 25; // cuatro momentos, y no cien: lo que ya penso saliendo de la entrada le vale para la proxima
			s.frame += wait;
			s.clock += wait;
			while (!stuck)
			{
				var one:Job = Reflect.copy(job);
				one.mode = 'pasar';
				one.beam = 300;
				one.via = (job.via ?? []).slice(done);
				// se le ocurren varios caminos (uno, dejando sitio con lo que pincha), se los imagina con su pulso y va por el que mejor le sale
				var ideas:Array<Array<Int>> = [];
				function think(from:PlatformState, before:Int, careful:Bool, beam:Int):Bool
				{
					one.beam = beam;
					one.wait = beam > 300;
					one.ban = careful ? {zones: wary, edges: true, calm: true} : {calm: true};
					var plan:Dynamic = search(one, from);
					plans++;
					if (plan.ok) ideas.push([for (_ in 0...before) 4].concat(plan.acts));
					return plan.ok;
				}
				var spot:String = '$done ${s.x} ${s.y} ${s.vx} ${s.vy} ${s.air} ${s.extra} ${s.meter} ${s.memory.join(",")} ${timed ? s.clock * 1000 + s.frame % 1000 : 0} ${s.fire == @:privateAccess PlatformWorld.NOWHERE ? 0 : s.x - s.fire}';
				if (known.exists(spot)) ideas = known.get(spot);
				else
				{
					// con cuidado, pensandolo mas donde siempre se empieza igual (se acuerda) o dirigiendo un bloque
					var place:String = '$done ${s.x >> 12} ${s.y >> 12}', tried:Int = dull.get(place) ?? 0;
					if (tried < 2 && !think(s, 0, true, 300) && (tried > 0 || !(here == 0 || steers(s)) || !think(s, 0, true, 1200))) dull.set(place, tried + 1); // de ahi, con cuidado, no sale: no se le da mas vueltas
					think(s, 0, false, 300);
					if (ideas.length < 1) think(s, 0, false, 1200);
					if (ideas.length < 1) think(s, 0, false, 3000);
					known.set(spot, ideas);
				}
				var best:Array<Int> = null, sure:Int = -1;
				function weigh()
				{
					// lo que va a compas: lo mismo, un poco despues, que llegar justo cuando sale es llegar antes una de cada dos veces
					var all:Array<Array<Int>> = [for (idea in ideas) for (late in 0...(timed && s.air == 0 ? 5 : 1)) [for (_ in 0...late) 4].concat(idea)];
					for (idea in all)
					{
						var fine:Int = 0;
						for (_ in 0...12) if (imagine(s, idea)) fine++;
						if (fine > sure)
						{
							sure = fine;
							best = idea;
						}
					}
					ideas = [];
				}
				weigh();
				if (sure < 7 && timed && s.air == 0) // y si no lo ve claro, espera a que cambie
				{
					world.state = PlatformWorld.copy(s);
					for (turns in 1...9)
					{
						for (_ in 0...6) world.step(false, false, false, false, true, false, false);
						if (world.state.dead) break;
						if (turns % 4 == 0)
						{
							var later:PlatformState = PlatformWorld.copy(world.state);
							think(later, turns, true, 300);
							world.state = later;
						}
					}
					weigh();
				}
				if (best == null && s.air == 0 && s.ride == -1 && calm < 8) // de pie y sin verlo claro (el bloque se ha ido sin el): espera un segundo y lo mira otra vez
				{
					world.state = PlatformWorld.copy(s);
					for (_ in 0...60) world.step(false, false, false, false, false, false, false);
					calm++;
					here += 60;
					s = world.state;
					if (s.dead) break;
					continue;
				}
				if (best == null) // desde aqui ya no sale: se deja caer
				{
					stuck = true;
					break;
				}
				var keys:Array<Array<Bool>> = shaky(best);
				if (job.tell == true) js.html.Console.error('intento ${deaths.length + 1}: en ${Math.round(s.x / 409.6) / 10} ${Math.round(s.y / 409.6) / 10}, paso $here, reloj ${s.clock % 28800}, aire ${s.air}, encargo $done, seguro $sure de 12, plan ${best.join(" ")}');
				world.state = PlatformWorld.copy(s);
				var flown:Int = 0, landed:Bool = false;
				for (n => press in keys)
				{
					world.step(press[0], press[1], press[2], press[3], true, press[4], press[5]);
					here++;
					if (world.state.dead || world.state.won) break;
					var spots:Array<Array<Float>> = job.via ?? [];
					while (done < spots.length)
					{
						var spot:Array<Float> = spots[done];
						if (spot.length < 2 ? world.state.memory[Std.int(spot[0])] == 0 : Math.abs(world.state.x / 4096 + 0.31 - spot[0] - 0.5) > spot[2] || Math.abs(world.state.y / 4096 + 0.62 - spot[1] - 0.5) > spot[2]
							|| spot.length > 3 && spot[3] != 0 && world.state.air != 0) break;
						done++;
					}
					if (n >= 8 && (world.heard.indexOf('kickleft') > -1 || world.heard.indexOf('kickright') > -1)) break; // tras cada patada ve donde ha quedado y corrige: subir pateando no se hace de memoria (29/12/2026)
					if (world.state.air > 0) flown++;
					else if (n >= 30 && steers(world.state)) break;
					else if (flown > 8 && n > 14)
					{
						landed = true;
						break;
					}
				}
				s = world.state;
				if (s.dead) break;
				var x:Float = s.x / 4096 + 0.31, y:Float = s.y / 4096 + 0.62, exit:Array<Float> = job.exit;
				if (s.won || done >= (job.via ?? []).length && (job.ground == false || s.air == 0) && x >= exit[0] - 1 && x < exit[2] + 1 && y >= exit[1] && y < exit[3] + 0.5)
					return {name: job.name, ok: true, deaths: deaths, seconds: here / 60, total: (steps + here) / 60, plans: plans, ms: Std.int(spent() - began)};
				if (landed && s.ride == -1 && job.think > 0) // en suelo firme, se lo piensa; si resbalando se iria al hoyo, sigue corriendo
				{
					var rest:PlatformState = PlatformWorld.copy(s), safe:Bool = true;
					for (_ in 0...2 * job.think)
					{
						world.step(false, false, false, false, false, false, false);
						if (world.state.dead || world.state.air > 0) safe = false;
					}
					world.state = rest;
					if (safe) for (_ in 0...Std.int(chance() * 2 * job.think))
					{
						world.step(false, false, false, false, false, false, false);
						here++;
					}
				}
				s = world.state;
				if (s.dead || here > 60 * 90) break;
			}
			steps += here + 60;
			deaths.push([s.x >> 12, s.y >> 12, stuck ? 1 : s.dead ? 0 : 2]); // 1, se deja caer; 2, no ha muerto: se le ha ido el minuto y medio
		}
		return {name: job.name, ok: false, early: deaths.length < job.most, deaths: deaths, total: steps / 60, plans: plans, ms: Std.int(spent() - began)};
	}

	static function search(job:Job, ?open:PlatformState):Dynamic
	{
		var world:PlatformWorld = world(job), file:PlatformFile = job.level;
		turn = job.hold ?? 6;
		var wide:Int = world.columns, high:Int = world.lines;
		var ban = job.ban ?? {};
		var events:Array<String> = ban.events ?? [], rides:Array<Int> = ban.rides ?? [], takes:Array<Int> = ban.takes ?? [], zones:Array<Array<Float>> = ban.zones ?? [];
		var stand:Array<Array<Int>> = ban.stand ?? [];
		var noSprint:Bool = ban.sprint == true, tireless:Bool = job.mode == 'llegar' && job.beam == null && !noSprint && job.runway != true;
		var via:Array<Array<Float>> = job.mode == 'llegar' ? [] : job.via ?? [];
		var exit:Array<Float> = job.exit;
		var began:Float = js.lib.Date.now();
		var rough:Bool = job.mode == 'llegar' && job.beam == null;

		// lo que falta desde cada casilla, por dentro de los huecos
		function field(seeds:Array<Int>):Array<Int>
		{
			var far:Array<Int> = [for (i in 0...wide * high) 9999];
			var queue:Array<Int> = seeds.copy();
			for (at in seeds) far[at] = 0;
			var head:Int = 0;
			while (head < queue.length)
			{
				var at:Int = queue[head++], x:Int = at % wide, y:Int = Std.int(at / wide);
				for (k in 0...4)
				{
					var nx:Int = x + (k == 0 ? 1 : k == 1 ? -1 : 0), ny:Int = y + (k == 2 ? 1 : k == 3 ? -1 : 0);
					if (nx < 0 || ny < 0 || nx >= wide || ny >= high) continue;
					var char:String = world.at(nx, ny), color:String = PlatformWorld.colorOf(char);
					if (char == '#' || char == '^' || char == '<' || char == '>' || PlatformWorld.isSpike(char) || color != null && world.solid.contains(color) || far[ny * wide + nx] < 9999) continue;
					far[ny * wide + nx] = far[at] + 1;
					queue.push(ny * wide + nx);
				}
			}
			return far;
		}
		function spot(x:Float, y:Float):Int
			return Std.int(Math.max(0, Math.min(high - 1, Math.floor(y)))) * wide + Std.int(Math.max(0, Math.min(wide - 1, Math.floor(x))));
		var out:Array<Int> = [];
		for (y in Math.floor(exit[1])...Math.ceil(exit[3])) for (x in Math.floor(exit[0])...Math.ceil(exit[2])) out.push(spot(x, y));
		var fields:Array<Array<Int>> = [for (one in via) field([one.length < 2 ? spot(file.things[Std.int(one[0])].x, file.things[Std.int(one[0])].y) : spot(one[0], one[1])])];
		fields.push(field(out));
		var rest:Array<Int> = [for (i in 0...via.length + 1) 0]; // del encargo i a la salida, pasando por los que faltan
		var i:Int = via.length - 1;
		while (i >= 0)
		{
			var at:Int = via[i].length < 2 ? spot(file.things[Std.int(via[i][0])].x, file.things[Std.int(via[i][0])].y) : spot(via[i][0], via[i][1]);
			rest[i] = rest[i + 1] + Std.int(Math.min(400, fields[i + 1][at]));
			i--;
		}
		function passed(s:PlatformState, done:Int):Int
		{
			while (done < via.length)
			{
				var one:Array<Float> = via[done];
				if (one.length < 2 ? s.memory[Std.int(one[0])] == 0 : Math.abs(s.x / 4096 + 0.31 - one[0] - 0.5) > one[2] || Math.abs(s.y / 4096 + 0.62 - one[1] - 0.5) > one[2]
					|| one.length > 3 && one[3] != 0 && s.air != 0) break;
				done++;
			}
			return done;
		}
		function left(s:PlatformState, done:Int):Int
			return Std.int(Math.min(400, fields[done][spot(s.x / 4096 + 0.31, s.y / 4096 + 0.9)])) + rest[done];
		function arrived(s:PlatformState, done:Int):Bool
		{
			if (job.win == true) return there(s);
			if (done < via.length || job.ground != false && s.air != 0 || stopped(s, job.level)) return false;
			var x:Float = s.x / 4096 + 0.31, y:Float = s.y / 4096 + 0.62;
			return x >= exit[0] && x < exit[2] && y >= exit[1] && y < exit[3];
		}
		/** Lo que se pulsa en ese turno. */
		function acts(s:PlatformState):Array<Int>
		{
			if (s.fly > PlatformWorld.FLY + 7) return [4];
			if (s.fly > 0) return [8, 9, 10, 11, 12, 13, 14, 15];
			if (s.bubble > -1) return s.inside < 3 ? [4] : [4, 5, 1, 7, 8, 9, 11, 12, 13, 15];
			if (s.ride > -1 && file.things[s.ride].kind == 'mover') return [0, 1, 19, 4, 5, 7, 16, 17];
			if (s.air > 0 && file.winds != null && world.windAt(s)[1] < 0) return [0, 1, 2, 3, 4, 5, 6, 7, 19, 11, 12, 13];
			if (world.loose(s)) return [0, 1, 2, 3, 4, 5, 6, 7, 19, 18];
			return rough ? FEW : ALL;
		}
		var held:PlatformState = null;
		var edges:Bool = ban.edges == true, calm:Bool = ban.calm == true;
		/** Cae con el cuerpo encima de algo, no de puntillas en el borde: a donde apunta una persona. Lo que se mueve solo no se mira. */
		function firm(s:PlatformState):Bool
		{
			var x:Float = s.x / 4096 + 0.31, feet:Int = Math.round((s.y / 256 + 20) / 16);
			if (s.ride > -1)
			{
				var on = file.things[s.ride];
				if (on.kind != 'crumble' && on.kind != 'fall' && on.kind != 'log' && on.kind != 'creep') return true;
				return x >= on.x + 0.75 && x <= on.x + on.w - 0.75;
			}
			for (at in [x - 0.75, x + 0.75])
			{
				var char:String = world.at(Math.floor(at), feet), color:String = PlatformWorld.colorOf(char);
				if ('#=^<>12'.indexOf(char) < 0 && (color == null || !world.solid.contains(color))) return false;
			}
			return true;
		}
		/** Un turno con lo mismo pulsado, o null si se muere o usa lo prohibido. */
		function play(from:PlatformState, act:Int):PlatformState
		{
			var s:PlatformState = world.state = PlatformWorld.copy(from);
			var keys:Array<Bool> = PlatformWorld.ACTS[act];
			for (_ in 0...turn)
			{
				if (tireless) s.meter = PlatformWorld.METER; // en los atajos, la carrera siempre a tope: llega a mas sitios y es algo menos que recordar
				if (noSprint && s.meter > PlatformWorld.METER - 8) s.meter = PlatformWorld.METER - 8;
				var falling:Bool = s.air > 0 && s.vy > 0;
				world.step(keys[0], keys[1], keys[2], keys[3], true, keys[4], keys[5]);
				if (s.dead) return null;
				if (edges && falling && s.air == 0 && !firm(s)) return null; // patear una pared o el salto del cristal no es caer en un borde
				if (s.ride > -1 && rides.length > 0 && rides.indexOf(s.ride) > -1) return null; // a cada paso: rebotando en ella un instante tambien se usa
				if (stand.length > 0 && s.ride < 0)
				{
					// rozarlo con los pies ya es pisarlo: con el salto apretado de antes, cae y sale en el mismo paso, y nunca se le ve en el suelo
					var feet:Int = (s.y >> 8) + 20;
					for (one in stand) if (feet > one[1] * 16 - 5 && feet <= one[1] * 16 + 4 && s.x + 2560 > one[0] * 4096 && s.x < (one[0] + 1) * 4096) return null; // la misma cuenta que el juego: con una centesima de pixel ya se pisa
				}
				if (events.length > 0) for (one in world.heard) if (events.indexOf(one) > -1) return null;
				if (s.won) return s;
			}
			for (one in takes) if (s.memory[one] != 0) return null;
			for (zone in zones) if (s.x / 4096 + 0.62 > zone[0] && s.x / 4096 < zone[2] && s.y / 4096 + 1.25 > zone[1] && s.y / 4096 < zone[3]) return null;
			return s;
		}

		// lo que hace distintos a dos estados, en un numero
		var seen:Seen = new Seen();
		function key(s:PlatformState, done:Int):Float
		{
			var a:Int = 7, b:Int = 13;
			inline function mix(v:Int)
			{
				a = js.lib.Math.imul(a ^ v, 0x9E3779B1);
				a ^= a >>> 15;
				b = js.lib.Math.imul(b + v, 0x85EBCA6B);
				b ^= b >>> 13;
			}
			if (rough)
			{
				// para ver TODO lo que se alcanza: casillas de 8 pixeles y lo que no cambia nada, junto. Lo que se pierda de fino lo compensa jugar con un BF un 6 % mejor
				mix(s.x >> 11);
				mix(s.y >> 11);
				mix(Std.int(s.vx / 256));
				mix(Std.int(s.vy / 400));
				mix((s.air > 6 ? 2 : s.air > 0 ? 1 : 0) + (s.held && (s.air == 0 || s.vy < 0) ? 4 : 0) + (s.extra ? 8 : 0) + (s.lock > 0 ? 16 : 0) + (s.wall + 1) * 32 + (s.last + 1) * 128);
				mix(s.bubble > -1 ? 1000 + s.bubble * 32 + (s.inside >> 3) : s.dash > 0 ? 100 + (s.dash >> 2) : 0);
				mix(s.fly > 0 ? 1 + (s.fly >> 4) : 0);
				if (!tireless) mix(s.meter >= PlatformWorld.METER ? 2 : s.meter > 56 ? 1 : 0);
				mix(s.keeping > 0 && abs(s.vx) < s.kept ? 1 + (s.keeping >> 4) : 0);
				mix(s.lifted > 0 ? 1 + (s.liftX >> 8) * 8 + (s.liftY >> 8) * 512 : 0);
				if (file.tempo != null && file.tempo > 0) mix(50 + Std.int(s.clock * file.tempo % (PlatformWorld.TURN_UNITS * 2) / (file.tempo * 24)));
				for (i in 0...file.things.length)
				{
					var thing = file.things[i], memory:Int = s.memory[i];
					if (thing.kind == 'slide')
					{
						var x0:Float = thing.x + Math.min(0, thing.dx ?? 0), x1:Float = thing.x + Math.max(0, thing.dx ?? 0) + thing.w;
						if (s.x / 4096 > x0 - 9 && s.x / 4096 < x1 + 9) mix(i * 64 + Std.int((s.frame + thing.phase) % thing.period / 20));
					}
					else if (thing.kind == 'press') mix(i * 64 + Std.int(Math.max(-1, world.trapClock(thing, s, s.frame)) / 16));
					else if (memory > 0) mix(i * 64 + 1 + switch (thing.kind)
					{
						case 'key' | 'touch': 0;
						case 'creep': memory;
						case 'lock': 1;
						case 'gate': memory < 24 ? memory >> 3 : 5;
						case 'zip': memory < 40 ? memory >> 3 : 5 + (memory - 40 >> 6);
						case 'crystal' | 'bubble' | 'feather': memory >> 5;
						case 'mover': memory >= PlatformWorld.BROKEN ? 40000 : (memory >> 3) + (s.aux[i] >> 12) * 256;
						case 'fall' | 'crumble' | 'puff': memory < 48 ? memory >> 3 : 10;
						default: memory >> 4;
					});
				}
				if (file.winds != null) for (i => wind in file.winds) if (wind.period != null && wind.period > 0) mix(i * 64 + (PlatformWorld.blowing(wind, s.frame) ? 1 : 0));
				return (a >>> 0) * 2097152.0 + (b >>> 11);
			}
			mix(s.x >> 10);
			mix(s.y >> 10);
			mix(Std.int(s.vx / 96));
			mix(Std.int(s.vy / 200));
			mix((s.air > 6 ? 2 : s.air > 0 ? 1 : 0) + (s.held ? 4 : 0) + (s.extra ? 8 : 0) + (s.lock > 0 ? 16 : 0) + (s.wall + 1) * 32 + (s.last + 1) * 128 + done * 512);
			mix(s.bubble > -1 ? 1000 + s.bubble * 32 + (s.inside >> 2) : s.dash > 0 ? 100 + (s.dash >> 1) : 0);
			mix(s.fly > 0 ? 1 + (s.fly >> 3) : 0);
			mix(s.meter > 27 ? Std.int(s.meter / 28) : 0);
			mix(s.keeping > 0 && abs(s.vx) < s.kept ? (s.kept >> 7) * 8 + (s.keeping >> 3) : 0);
			mix(s.lifted > 0 ? 1 + (s.lifted >> 2) + (s.liftX >> 7) * 8 + (s.liftY >> 7) * 512 : 0);
			if (s.ghost.length > 0) for (one in s.ghost) mix(one + 7);
			if (s.event > 0) mix((s.event > PlatformWorld.CALM + 40 ? 99 : s.event >> 2) + 200 * (file.event != null && file.event.kind == 'fire' ? Std.int(Math.min(4000, s.x - s.fire >> 11)) : 0));
			if (file.tempo != null && file.tempo > 0) mix(50 + Std.int(s.clock * file.tempo % (PlatformWorld.TURN_UNITS * 2) / (file.tempo * 12)));
			var column:Float = s.x / 4096, row:Float = s.y / 4096;
			for (i in 0...file.things.length)
			{
				var thing = file.things[i], memory:Int = s.memory[i];
				switch (thing.kind)
				{
					case 'key' | 'touch' | 'lock' | 'gate':
						if (memory > 0) mix(i * 64 + 1 + (memory >> 3));
					case 'creep' | 'cloud' | 'puff' | 'crystal' | 'bubble' | 'feather' | 'crumble' | 'fall' | 'zip' | 'log':
						if (memory > 0) mix(i * 64 + 1 + (thing.kind == 'creep' ? memory : memory >> 3));
					case 'mover':
						if (memory > 0) mix(i * 64 + 1 + (memory >= PlatformWorld.BROKEN ? 40000 + (memory - PlatformWorld.BROKEN >> 3) : (memory >> 2) + (s.aux[i] >> 11) * 256));
					case 'slide' | 'skewer' | 'press':
						var x0:Float = thing.x + Math.min(0, thing.dx ?? 0), x1:Float = thing.x + Math.max(0, thing.dx ?? 0) + thing.w;
						var y0:Float = thing.y + Math.min(0, thing.dy ?? 0), y1:Float = thing.y + Math.max(0, thing.dy ?? 0) + (thing.h ?? 1);
						if (column < x0 - 11 || column > x1 + 11 || row < y0 - 8 || row > y1 + 8) continue;
						mix(i * 64 + (thing.kind == 'slide' ? Std.int((s.frame + thing.phase) % thing.period / 12) : Std.int(Math.max(-1, world.trapClock(thing, s, s.frame)) / 8)));
					default:
				}
			}
			if (file.winds != null) for (i => wind in file.winds) if (wind.period != null && wind.period > 0) mix(i * 64 + Std.int(s.frame % wind.period / 12));
			return (a >>> 0) * 2097152.0 + (b >>> 11);
		}

		var weight:Float = job.weight ?? (job.mode == 'llegar' ? 6 : 1.6);
		var bins:Array<Array<Live>> = [];
		var lowest:Int = 0, count:Int = 0, limit:Int = job.limit ?? 3000000, best:Int = 99999, waiting:Int = 0, peak:Int = 0;
		var closest:Live = null;
		var won:Live = null;
		function push(one:Live)
		{
			if (!seen.add(key(one.s, one.done))) return;
			var d:Int = left(one.s, one.done);
			if (d < best)
			{
				best = d;
				closest = one;
			}
			var f:Int = Std.int(one.turns + d * 0.9 * weight);
			while (bins.length <= f) bins.push([]);
			bins[f].push(one);
			waiting++;
			if (waiting > peak) peak = waiting;
			if (f < lowest) lowest = f;
		}
		var found:Live = null;
		if (job.beam != null)
		{
			// a por el menor tiempo: todos a la vez, turno a turno, y siguen los mas adelantados, unos pocos por casilla para que tambien queden los que esperan
			var line:Array<Live> = open != null ? [{s: open, node: {parent: null, act: -1}, turns: 0, done: 0}] : [for (i => from in job.starts) {s: begin(world, from), node: {parent: null, act: -1 - i}, turns: 0, done: 0}];
			// sin acercarse nada en seis segundos y medio de juego, no va a salir: se deja (28/12/2026: una sala sin salida tardaba minutos)
			var most:Int = job.turns ?? 600, near:Int = 99999, when:Int = 0;
			while (line.length > 0 && found == null && line[0].turns < most && line[0].turns - when < 65)
			{
				seen = new Seen();
				var all:Array<{one:Live, cost:Int}> = [];
				for (one in line)
					for (act in acts(one.s))
					{
						count++;
						var s:PlatformState = play(one.s, act);
						if (s == null) continue;
						var next:Live = {s: s, node: {parent: one.node, act: act}, turns: one.turns + 1, done: passed(s, one.done)};
						next.hops = (one.hops ?? 0) + (one.s.air == 0 && s.air > 0 && s.vy < 0 ? 14 : 0) + (act != one.node.act ? 2 : 0);
						if (arrived(s, next.done))
						{
							if (found == null) found = next;
							break;
						}
						if (!seen.add(key(s, next.done))) continue;
						var d:Int = left(s, next.done);
						if (d < best)
						{
							best = d;
							closest = next;
						}
						all.push({one: next, cost: d * 16 - (calm && s.ride > -1 ? 0 : abs(s.vx >> 6)) + (via.length - next.done) * 4 + (calm ? next.hops : 0)}); // quien no va a batir una marca no da saltitos ni cambia de tecla porque si
					}
				if (best < near)
				{
					near = best;
					when = line[0].turns;
				}
				all.sort((a, b) -> a.cost - b.cost);
				var crowd:Map<Int, Int> = [];
				line = [];
				for (it in all)
				{
					var s:PlatformState = it.one.s, here:Int = ((s.y >> 12) * wide + (s.x >> 12)) * 3 + (s.air == 0 ? job.wait == true && abs(s.vx) < 200 ? 2 : 0 : 1) + it.one.done * 1000003; // parado, corriendo o en el aire
					var there:Int = crowd.get(here) ?? 0;
					if (there >= 7 || line.length >= job.beam && (job.wait != true || s.air != 0)) continue; // a los que esperan pisando algo no los echan los que ya van por el aire
					crowd.set(here, there + 1);
					line.push(it.one);
					if (line.length >= job.beam + 400) break;
				}
			}
			won = found;
		}
		else for (i => from in job.starts) push({s: begin(world, from), node: {parent: null, act: -1 - i}, turns: 0, done: 0});
		while (won == null && count < limit && job.beam == null)
		{
			while (lowest < bins.length && bins[lowest].length < 1) lowest++;
			if (lowest >= bins.length) break;
			var one:Live = bins[lowest].pop();
			waiting--;
			for (act in acts(one.s))
			{
				count++;
				var s:PlatformState = play(one.s, act);
				if (s == null) continue;
				var next:Live = {s: s, node: {parent: one.node, act: act}, turns: one.turns + 1, done: passed(s, one.done)};
				if (arrived(s, next.done))
				{
					won = next;
					break;
				}
				push(next);
			}
		}
		var path:Array<Int> = [];
		if (won == null && closest == null) // no sobrevive ni al primer turno
			return {name: job.name, ok: false, all: true, seconds: 0, tries: count, states: 0, peak: 0, left: 99999, acts: [], at: ['muere nada mas empezar', open == null ? '' : '${open.x / 4096} ${open.y / 4096} evento ${open.event} fuego ${open.fire / 4096}']};
		var walk:Node = (won ?? closest).node;
		while (walk.parent != null)
		{
			path.push(walk.act);
			walk = walk.parent;
		}
		path.reverse();
		return {start: -1 - walk.act, name: job.name, ok: won != null, all: won != null || job.beam == null && count < limit, seconds: path.length * turn / 60, tries: count, states: seen.size, peak: peak, ms: Std.int(spent() - began), left: best,
			at: won != null ? null : [closest.s.x / 4096, closest.s.y / 4096], hold: turn, acts: path, end: won == null ? null : won.s};
	}

	// ------------------------------------------------------------------ mirar una partida
	static function look(job:Job):Dynamic
	{
		var world:PlatformWorld = world(job);
		turn = job.hold ?? 6;
		world.state = begin(world, job.starts[0]);
		var frames:Array<Array<Dynamic>> = [];
		for (act in job.acts)
		{
			var keys:Array<Bool> = PlatformWorld.ACTS[act];
			for (_ in 0...turn)
			{
				if (job.runway == false) world.state.meter = PlatformWorld.METER;
				world.step(keys[0], keys[1], keys[2], keys[3], true, keys[4], keys[5]);
				var s:PlatformState = world.state;
				frames.push([s.x >> 8, s.y >> 8, s.vx, s.vy, s.air, s.ride, s.meter, world.heard.join(' '), act]);
				if (s.dead || s.won) return {name: job.name, dead: s.dead, won: s.won, frames: frames};
			}
		}
		return {name: job.name, dead: false, won: false, frames: frames};
	}

	static final FEW:Array<Int> = [0, 1, 4, 5, 7, 19];
	static final ALL:Array<Int> = [0, 1, 2, 3, 4, 5, 6, 7, 19];

	static inline function abs(a:Int):Int return a < 0 ? -a : a;
	static inline function print(text:String) js.Syntax.code('console.log({0})', text);
}

/** Los estados ya vistos: solo sus numeros, en una tabla, que un Set de verdad se come la memoria. */
class Seen
{
	public var size:Int = 0;

	var table:Float64Array = new Float64Array(1 << 16);
	var mask:Int = (1 << 16) - 1;

	public function new() {}

	/** true si es nuevo. */
	public function add(key:Float):Bool
	{
		if (key == 0) key = 1;
		var at:Int = Std.int(key % 4294967291.0) & mask;
		while (table[at] != 0)
		{
			if (table[at] == key) return false;
			at = at + 1 & mask;
		}
		table[at] = key;
		if (++size * 10 > mask * 6) grow();
		return true;
	}

	function grow()
	{
		var old:Float64Array = table;
		mask = mask * 2 + 1;
		table = new Float64Array(mask + 1);
		for (i in 0...old.length)
			if (old[i] != 0)
			{
				var at:Int = Std.int(old[i] % 4294967291.0) & mask;
				while (table[at] != 0) at = at + 1 & mask;
				table[at] = old[i];
			}
	}
}

/** El mundo del juego con las casillas ya miradas: es lo que mas se pregunta. Lo que cambia (casetes, el boton, la sala de la jefa) se lo pregunta al de verdad. */
private class Swift extends PlatformWorld
{
	var cells:js.lib.Uint8Array;

	override function blocks(x:Int, y:Int):Bool
	{
		if (cells == null)
		{
			var now = new js.lib.Uint8Array(columns * lines);
			for (cy in 0...lines) for (cx in 0...columns)
			{
				var char:String = at(cx, cy);
				now[cy * columns + cx] = char == '1' || char == '2' || boss != null || button != null && cx >= button[0] && cx < button[0] + 2 ? 2 : super.blocks(cx, cy) ? 1 : 0;
			}
			cells = now;
		}
		if (x < 0 || x >= columns || y < 0 || y >= lines) return super.blocks(x, y);
		var kind:Int = cells[y * columns + x];
		return kind == 2 || file.limit != null ? super.blocks(x, y) : kind == 1;
	}
}
