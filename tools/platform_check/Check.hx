import backend.platform.PlatformBoss;
import backend.platform.PlatformWorld;

typedef Spot = {state:PlatformState, parent:Spot, act:Int, cost:Int, done:Int};

/**
 * Demuestra que un nivel de plataformas se puede pasar (o que no): ver tools/platform_check/check.py, que lo compila a js y lo pasa por todos.
 * node check.js <nivel.json> <interruptores|-> <limite> <habilidad> <solucion.json|-> <ruta JSON|-> [opciones JSON: {phase, from, check, trim}]
 *  - phase: con que paso del reloj de los casetes se empieza.
 *  - race: la carrera de Hakurei II, desde su salida, y `race` casillas mas adelante. after: {file, column, rest}: antes juega esa solucion hasta pisar tierra en esa
 *    columna y se queda quieto `rest` turnos (con `column` mayor que el nivel, la juega entera). Lo que se guarda es todo seguido.
 *  - to: [columna, altura], solo con `fast`: la meta no es la puerta sino quedarse de pie ahi (los tropiezos de MariSAD: tools/platform_check/marisa.py).
 *  - fast: a por el menor tiempo, siguiendo a tantos a la vez.
 *  - start: [columna, altura], con la ruta: un tramo suelto. Empieza de pie ahi y vale con llegar al ultimo sitio. got: los interruptores que ya tiene (sus numeros de pieza).
 *  - boss: la pelea de ese nivel, aparte: `boss` jugadores corrientes (Duel.player), con `slow` y `clumsy`. Sin eso, la pelea va al final de la solucion, sin un golpe.
 *  - from y check: juega primero esa solucion hasta tocar ese punto de control, cae, y busca desde ahi.
 */
class Check
{
	static inline final HOLD:Int = 6;
	static inline final CROWD:Int = 8; // en la busqueda por sitios, los que se guardan en cada casilla

	static function main()
	{
		var args:Array<String> = js.Syntax.code('process.argv.slice(2)');
		var fs:Dynamic = js.Lib.require('fs');
		var file:PlatformFile = haxe.Json.parse(fs.readFileSync(args[0], 'utf8'));
		var solid:Array<String> = args[1] == '-' ? [] : args[1].split(',');
		var limit:Int = Std.parseInt(args[2]);
		var options:Dynamic = args[6] == null ? {} : haxe.Json.parse(args[6]);
		if (options.fast != null) limit *= 6;
		if (options.race != null || options.lap != null) file.tempo = null; // en la carrera no hay casetes: sin el compas, dos esperas distintas son lo mismo
		var world:PlatformWorld = new PlatformWorld(file, solid);
		world.skill = Std.parseInt(args[3]);
		var route:Array<Array<Float>> = args[5] == null || args[5] == '-' ? [] : haxe.Json.parse(args[5]);

		/** Lo que se pulsa en ese turno, segun como este: andando o saltando, volando o encima de un bloque con flecha. */
		function acts(s:PlatformState):Array<Int>
		{
			if (s.fly > PlatformWorld.FLY + 7) return [0]; // volviendose bola: da igual lo que se pulse
			if (s.fly > 0) return [8, 9, 10, 11, 12, 13, 14, 15];
			if (s.bubble > -1) return [4, 5, 1, 7, 8, 9, 11, 12, 13, 15]; // esperar, salir ya, o apuntar a las ocho direcciones
			if (s.ride > -1 && file.things[s.ride].kind == 'mover') return [0, 1, 2, 3, 4, 5, 6, 7, 16, 17];
			if (s.air > 0 && world.windAt(s)[1] < 0) return [0, 1, 2, 3, 4, 5, 6, 7, 11, 12, 13]; // en una corriente que sube, abajo baja
			if (world.loose(s)) return [0, 1, 2, 3, 4, 5, 6, 7, 18]; // bajar por la plataforma
			return [0, 1, 2, 3, 4, 5, 6, 7];
		}
		var kicked:Bool = false; // en ese turno lo ha despedido un muelle
		/** Un turno entero con lo mismo pulsado. `frames`: lo que dura el turno de una solucion guardada con otra duracion (`hold`), como la lee el juego. */
		function play(from:PlatformState, act:Int, ?frames:Int):PlatformState
		{
			world.state = PlatformWorld.copy(from);
			var keys:Array<Bool> = PlatformWorld.ACTS[act];
			kicked = false;
			for (_ in 0...(frames != null ? frames : HOLD))
			{
				world.step(keys[0], keys[1], keys[2], keys[3], true, keys[4], keys[5]);
				if (world.heard.indexOf('wall') > -1 || world.heard.indexOf('spring') > -1 || world.heard.indexOf('kickleft') > -1 || world.heard.indexOf('kickright') > -1) kicked = true;
				if (world.state.dead || world.state.won) break;
			}
			return world.state;
		}

		if (options.lap != null) world.startRace(options.lap); // un punto de control de dentro de la carrera: la solucion que lo toca es la de la carrera
		if (options.from != null)
		{
			var demo:{acts:Array<Int>, ?hold:Int} = haxe.Json.parse(fs.readFileSync(options.from, 'utf8'));
			for (act in demo.acts)
			{
				play(world.state, act, demo.hold);
				if (world.state.check == options.check || world.state.dead || world.state.won) break;
			}
			if (world.state.check != options.check)
			{
				Sys_print(haxe.Json.stringify({ok: false, done: true, error: 'la solucion no toca el punto de control ${options.check} (esta en el ${world.state.check})'}));
				return;
			}
			world.restart();
		}
		if (options.boss != null)
		{
			crowd(world, options);
			return;
		}
		if (options.race != null) world.startRace(options.race);
		if (options.event != null) world.arm(); // lo de Raymond ya ha pasado: como despues de caerse, o al volver otro dia
		if (options.phase != null) world.state.clock = options.phase;
		if (options.start != null)
		{
			world.state.x = Std.int((options.start[0] : Float) * 4096);
			world.state.y = Std.int((world.lines - (options.start[1] : Float) - 1.25) * 4096);
			if (options.got != null) for (i in (options.got : Array<Int>)) world.state.memory[i] = 1;
		}
		var before:Array<Int> = [];
		if (options.after != null)
		{
			var first:{acts:Array<Int>, ?hold:Int} = haxe.Json.parse(fs.readFileSync(options.after.file, 'utf8'));
			for (act in first.acts)
			{
				var s:PlatformState = play(world.state, act, first.hold);
				before.push(act);
				if (s.x >> 12 >= options.after.column && s.air == 0 && s.ride == -1 && world.at((s.x >> 8) + 5 >> 4, (s.y >> 8) + 24 >> 4) == '#') break;
			}
			for (_ in 0...(options.after.rest : Int))
			{
				play(world.state, 4);
				before.push(4);
			}
			if (world.state.dead || world.state.won || world.state.air != 0)
			{
				Sys_print(haxe.Json.stringify({ok: false, done: true, error: 'ahi no se puede parar'}));
				return;
			}
		}
		var opening:PlatformState = PlatformWorld.copy(world.state); // de donde parte la busqueda
		if (options.replay != null) // no buscar: solo jugar una solucion ya guardada
		{
			var saved:{acts:Array<Int>, ?hold:Int} = haxe.Json.parse(fs.readFileSync(options.replay, 'utf8'));
			for (act in saved.acts)
			{
				play(world.state, act, saved.hold);
				if (options.trace != null) js.html.Console.error('PASO ${world.state.frame} ${world.state.x} ${world.state.y} ${world.state.vx} ${world.state.vy}'); // para compararla con el juego (-platform-trace)
				if (world.state.dead || world.state.won) break;
			}
			Sys_print(haxe.Json.stringify({ok: world.state.won, seconds: world.state.frame / 60, column: world.state.x >> 12}));
			return;
		}
		if (options.trim != null) // no buscar: solo quitarle las esperas a una solucion ya guardada
		{
			var saved:{acts:Array<Int>, ?hold:Int} = haxe.Json.parse(fs.readFileSync(options.trim, 'utf8'));
			if (saved.hold != null && saved.hold != HOLD) // fotograma a fotograma: sin turnos que quitar
			{
				Sys_print(haxe.Json.stringify({ok: true, before: saved.acts.length * saved.hold / 60, seconds: saved.acts.length * saved.hold / 60}));
				return;
			}
			var short:Array<Int> = tighten(saved.acts, opening, (from, act) -> play(from, act), file);
			fs.writeFileSync(options.trim, haxe.Json.stringify({hold: HOLD, acts: short}));
			Sys_print(haxe.Json.stringify({ok: true, before: saved.acts.length * HOLD / 60, seconds: short.length * HOLD / 60}));
			return;
		}

		// ------------------------------------------------------------ a donde ir: primero lo que abre el camino
		var goal:Array<Int> = world.boss != null ? [file.boss.x + PlatformBoss.NEAR, file.boss.y] : world.buttonAt() != null ? [world.buttonAt()[0], world.buttonAt()[1] - 2] : world.doorAt();
		var to:Array<Float> = options.to;
		if (to != null) goal = [Std.int(to[0]), world.lines - 1 - Std.int(to[1])];
		/** Ha llegado a donde se le pide. */
		function arrived(s:PlatformState):Bool
			return to == null ? there(s) : s.air == 0 && !s.dead && Math.abs(s.x / 4096 + 0.3 - to[0]) <= 1.5 && Math.abs(world.lines - s.y / 4096 - 1.25 - to[1]) <= 0.5;
		var errands:Array<{index:Int, at:Array<Int>}> = []; // en el orden en que estan en el nivel
		// en la carrera, las llaves de antes ya dan igual, y antes de ella, las suyas (28/12/2026); y yendo a un sitio, las que quedan mas alla
		var racing:Bool = options.race != null || options.lap != null;
		var since:Float = racing ? file.race.x : -1;
		var until:Float = to != null ? to[0] : file.race != null && file.event == null && !racing ? file.race.x : world.columns;
		for (i => thing in file.things)
			if (thing.x > since && thing.x < until && (thing.kind == 'touch' || thing.kind == 'key' || thing.kind == 'lock'))
				errands.push({index: i, at: [Std.int(thing.x), Std.int(thing.y) + (thing.kind == 'lock' ? (thing.h == null ? 1 : thing.h) - 1 : 0)]});

		function field(to:Array<Int>):Array<Int>
		{
			var w:Int = world.columns, h:Int = world.lines;
			var far:Array<Int> = [for (i in 0...w * h) 99999];
			var queue:Array<Int> = [to[1] * w + to[0]];
			far[queue[0]] = 0;
			var head:Int = 0;
			while (head < queue.length)
			{
				var at:Int = queue[head++];
				var x:Int = at % w, y:Int = Std.int(at / w);
				for (d in [[1, 0], [-1, 0], [0, 1], [0, -1]])
				{
					var nx:Int = x + d[0], ny:Int = y + d[1];
					if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
					var char:String = world.at(nx, ny);
					var color:String = PlatformWorld.colorOf(char);
					if (char == '#' || char == '^' || char == '<' || char == '>' || PlatformWorld.isSpike(char) || color != null && world.solid.contains(color) || far[ny * w + nx] < 99999) continue;
					far[ny * w + nx] = far[at] + 1;
					queue.push(ny * w + nx);
				}
			}
			return far;
		}
		var fields:Array<Array<Int>> = [for (errand in errands) field(errand.at)];
		var last:Array<Int> = field(goal);

		// una cola por distancia a la meta. Al llegar a tierra firme mas adelante se empieza de nuevo desde ahi: en ella se puede esperar lo que haga falta, asi que
		// los turnos de las piezas dan igual, y cada tramo se busca por separado
		var bins:Array<Array<Spot>> = [];
		var seen:js.lib.Set<String> = new js.lib.Set();
		var best:Int = 999999;
		var lowest:Int = 0;
		var tries:Int = 0;
		var total:Int = 0;
		var won:Spot = null;
		var from:Int = 999999;

		var base:Int = 0;
		var stops:Array<String> = [];
		// por debajo de todo lo que se puede pisar cerca, ya solo queda caerse: no se sigue
		var deep:Array<Float> = [for (x in 0...world.columns) 0];
		function firm(from:Float, to:Float, y:Float)
			for (x in Std.int(Math.max(0, from - 9))...Std.int(Math.min(world.columns, to + 9))) if (y > deep[x]) deep[x] = y;
		for (y in 0...world.lines)
			for (x in 0...world.columns)
			{
				var char:String = world.at(x, y);
				var color:String = PlatformWorld.colorOf(char);
				if ((char == '#' || char == '=' || char == '^' || char == '1' || char == '2' || color != null && world.solid.contains(color)) && world.at(x, y - 1) != '#') firm(x, x + 1, y);
			}
		if (file.hills != null) for (hill in file.hills) firm(hill.x, hill.x + hill.w, hill.y);
		for (thing in file.things)
		{
			if (thing.kind == 'skewer') continue;
			// los cristales, las burbujas y las plumas no se pisan, pero desde ellos se sube; un bloque que cae se puede pisar mucho mas abajo
			var wide:Float = thing.kind == 'crystal' || thing.kind == 'bubble' || thing.kind == 'feather' ? 12 : thing.w;
			var low:Float = Math.max(thing.y, thing.y + (thing.dy ?? 0)) + (thing.kind == 'log' ? 3 : thing.kind == 'mover' ? 5 : 0);
			firm(Math.min(thing.x, thing.x + (thing.dx ?? 0)), Math.max(thing.x, thing.x + (thing.dx ?? 0)) + wide, thing.kind == 'fall' ? world.lines : low);
		}
		// lo que pesa cada recado sin hacer: a por el menor tiempo, mas que todo lo que quede de nivel; si no, abrir una puerta con mucho por delante parecia ir hacia atras (29/12/2026)
		var weight:Int = options.fast != null ? Std.int(Math.max(300, (world.columns + world.lines) * 2)) : 300;
		function rate(s:PlatformState):Int
		{
			var cx:Int = Std.int(Math.max(0, Math.min(world.columns - 1, Math.floor((s.x / 256 + 5) / 16))));
			var cy:Int = Std.int(Math.max(0, Math.min(world.lines - 1, Math.floor((s.y / 256 + 18) / 16))));
			var cell:Int = cy * world.columns + cx;
			var left:Int = 0, next:Int = -1;
			for (k => errand in errands)
				if (s.memory[errand.index] == 0)
				{
					left++;
					if (next < 0) next = k;
				}
			var d:Int = next < 0 ? last[cell] : fields[next][cell];
			return (d > 9999 ? 9999 : d) + left * weight;
		}
		// un sitio junto a un interruptor o una llave solo cuenta cuando ya lo tiene
		var owed:Array<Array<Int>> = [for (spot in route) [for (i => thing in file.things) if ((thing.kind == 'touch' || thing.kind == 'key')
			&& Math.abs(thing.x + 0.5 - spot[0]) <= 2.5 && Math.abs(world.lines - thing.y - 1 - spot[1]) <= 1.5) i]];
		function passed(s:PlatformState, done:Int):Int
		{
			// (con un tercer numero, el sitio vale en el aire: 0, con pasar; 1 o -1, saliendo despedido de un muelle o de un salto en la pared, hacia ese lado)
			if (done >= route.length) return done;
			var air:Bool = route[done].length > 2;
			if (!air && s.air != 0 || air && route[done][2] != 0 && (!kicked || s.vx * route[done][2] <= 0)) return done;
			if (Math.abs(s.x / 4096 + 0.3 - route[done][0]) > (air ? 3.5 : 2.5) || Math.abs(world.lines - s.y / 4096 - 1.25 - route[done][1]) > (air ? 3 : 1)) return done;
			for (i in owed[done]) if (s.memory[i] == 0) return done;
			return done + 1;
		}
		function push(spot:Spot)
		{
			var s = spot.state;
			if (s.fly == 0 && s.y / 4096 + 1.25 > deep[Std.int(Math.max(0, Math.min(world.columns - 1, s.x / 4096)))] + 0.3) return;
			// de las piezas, solo cuentan las que quedan cerca, cada una con su propio turno; lo que se coge o se abre, siempre
			var near:String = '';
			var column:Float = s.x / 4096;
			for (i => thing in file.things)
			{
				if (thing.kind == 'key' || thing.kind == 'lock' || thing.kind == 'touch' || thing.kind == 'gate')
				{
					if (s.memory[i] > 0) near += ',$i:${s.memory[i] >> 3}';
					continue;
				}
				var from:Float = Math.min(thing.x, thing.x + (thing.dx ?? 0)), to:Float = Math.max(thing.x, thing.x + (thing.dx ?? 0)) + thing.w;
				if (column < from - 11 || column > to + 3) continue;
				near += switch (thing.kind)
				{
					case 'slide': ',${Std.int((s.frame + thing.phase) % thing.period / 12)}';
					case 'skewer' | 'press': ',${Std.int(Math.max(-1, world.trapClock(thing, s, s.frame)) / 8)}';
					case 'mover': s.memory[i] == 0 ? '' : ',$i:${s.memory[i] >> 3}:${s.aux[i] >> 11}';
					default: s.memory[i] == 0 ? '' : ',$i:${s.memory[i] >> 3}';
				}
			}
			var key:String = '${s.x >> 10},${s.y >> 10},${Std.int(s.vx / 96)},${Std.int(s.vy / 200)},${s.air > 6 ? 7 : s.air > 0 ? 1 : 0},${s.held ? 1 : 0}${more(file, s)}$near';
			if (seen.has(key)) return;
			seen.add(key);
			var d:Int = rate(s);
			if (d < best) best = d;
			d = Std.int(d * 2 + (spot.cost - base) * 0.5); // lo que falta, y un poco lo que ya se ha tardado
			while (bins.length <= d) bins.push([]);
			bins[d].push(spot);
			if (d < lowest) lowest = d;
		}
		/** Un tramo nuevo, desde ahi: con lo que se quiera esperar. */
		function begin(spot:Spot)
		{
			bins = [];
			seen.clear();
			total += tries;
			tries = 0;
			lowest = 0;
			from = rate(spot.state);
			base = spot.cost;
			stops.push('${spot.state.x >> 12},${world.lines - Math.round((spot.state.y / 256 + 20) / 16)}');
			for (wait in 0...70)
			{
				push(spot);
				var s = play(spot.state, 4);
				if (s.dead || s.won) break;
				spot = {state: s, parent: spot, act: 4, cost: base, done: spot.done};
			}
		}
		/** Soltandolo todo no se mata: patinando hasta unos pinchos, ese sitio no vale para empezar un tramo. */
		function steady(s:PlatformState):Bool
		{
			for (_ in 0...9) s = play(s, 4);
			return !s.dead;
		}
		if (options.fast != null)
		{
			// a por el menor tiempo: todos a la vez, turno a turno, y siguen los mas adelantados, unos pocos por casilla para que tambien queden los que esperan
			var line:Array<Spot> = [{state: world.state, parent: null, act: -1, cost: 0, done: 0}];
			while (line.length > 0 && won == null && tries < limit)
			{
				var met:js.lib.Set<String> = new js.lib.Set();
				var all:Array<Spot> = [];
				for (spot in line)
					for (i in acts(spot.state))
					{
						tries++;
						var s = play(spot.state, i);
						if (s.dead || s.y / 4096 + 1.25 > deep[Std.int(Math.max(0, Math.min(world.columns - 1, s.x / 4096)))] + 0.3) continue;
						var used:String = '';
						for (k => thing in file.things) if ((thing.kind == 'crystal' || thing.kind == 'key' || thing.kind == 'lock') && s.memory[k] > 0) used += ',$k:${s.memory[k] >> 3}';
						var key:String = '${s.x >> 10},${s.y >> 10},${Std.int(s.vx / 96)},${Std.int(s.vy / 200)},${s.air > 6 ? 7 : s.air > 0 ? 1 : 0},${s.held ? 1 : 0}${more(file, s)}$used';
						if (met.has(key)) continue;
						met.add(key);
						var next:Spot = {state: s, parent: spot, act: i, cost: rate(s) * 16 - ((s.x >> 8) + 5 & 15) - (s.vx >> 6), done: 0};
						if (arrived(s)) won = next;
						if (next.cost < best) best = next.cost;
						all.push(next);
					}
				all.sort((a, b) -> a.cost - b.cost);
				var crowd:Map<Int, Int> = [];
				line = [];
				for (spot in all)
				{
					var here:Int = (spot.state.y >> 12) * world.columns + (spot.state.x >> 12);
					var there:Int = crowd.exists(here) ? crowd.get(here) : 0;
					if (there >= CROWD) continue;
					crowd.set(here, there + 1);
					line.push(spot);
					if (line.length >= options.fast) break;
				}
				var far:Int = 0; // por donde va el que mas lejos ha llegado, para `log`: si no llega, ahi esta el problema
				for (spot in line) far = Std.int(Math.max(far, spot.state.x >> 12));
				if (stops.length < 1 || stops[stops.length - 1] != '$far') stops.push('$far');
			}
		}
		else if (route.length > 0)
		{
			// la torre: todos a la vez, fotograma a fotograma (asi las piezas van igual para todos), y se siguen los que pisan algo y los que mejor van en el aire
			var line:Array<Spot> = [{state: world.state, parent: null, act: -1, cost: 0, done: 0}];
			var farthest:Int = 0;
			var behind:Int = file.tempo == null ? 1 : 6;
			var turn:Int = 0;
			while (line.length > 0 && won == null && tries < limit)
			{
				turn++;
				var met:js.lib.Set<String> = new js.lib.Set();
				var ground:Array<Spot> = [], air:Array<Spot> = [];
				for (spot in line)
				{
					if (spot.done < farthest - behind) continue;
					for (i in acts(spot.state))
					{
						tries++;
						var s = play(spot.state, i);
						if (s.dead) continue;
						var next:Spot = {state: s, parent: spot, act: i, cost: 0, done: passed(s, spot.done)};
						if (there(s) || options.start != null && next.done >= route.length) won = next;
						var things:String = '';
						for (k => errand in errands) things += s.memory[errand.index] > 0 ? '1' : '0';
						var key:String = '${s.x >> 10},${s.y >> 10},${Std.int(s.vx / 96)},${Std.int(s.vy / 200)},${s.air > 6 ? 7 : s.air > 0 ? 1 : 0},${s.held ? 1 : 0},${next.done},$things${more(file, s)}';
						if (met.has(key)) continue;
						met.add(key);
						if (next.done > farthest)
						{
							farthest = next.done;
							stops.push('sitio $farthest en el turno $turn');
						}
						var to:Array<Float> = route[Std.int(Math.min(next.done, route.length - 1))];
						var px:Float = s.x / 4096 + 0.3, ph:Float = world.lines - s.y / 4096 - 1.25;
						next.cost = (route.length - next.done) * 4000 + Std.int(Math.min(3999, Math.abs(px - to[0]) * 10 + (ph < to[1] ? (to[1] - ph) * 14 : (ph - to[1]) * 3)));
						if (next.cost < best) best = next.cost;
						(s.air == 0 ? ground : air).push(next);
					}
				}
				// con casetes hay que poder esperar el turno: se guardan tambien los que van varios sitios por detras, cada sitio con su cupo. Y por casilla, unos pocos:
				// si no, los que estan mas cerca del sitio (pegados a una pared, por ejemplo) no dejan probar a dar el rodeo
				for (spot in line) spot.state = null; // ya abiertos: del camino solo hace falta lo pulsado, y en los niveles largos la memoria no daba
				line = [];
				for (list in [ground, air])
				{
					list.sort((a, b) -> a.cost - b.cost);
					var taken:Map<Int, Int> = [];
					var crowd:Map<String, Int> = [];
					for (spot in list)
					{
						var got:Int = taken.exists(spot.done) ? taken.get(spot.done) : 0;
						if (got >= (behind == 1 ? 700 : 220)) continue;
						var here:String = '${spot.state.x >> 12},${spot.state.y >> 12},${spot.done}';
						var there:Int = crowd.exists(here) ? crowd.get(here) : 0;
						if (there >= CROWD) continue;
						crowd.set(here, there + 1);
						taken.set(spot.done, got + 1);
						line.push(spot);
					}
				}
			}
		}
		else begin({state: world.state, parent: null, act: -1, cost: 0, done: 0});
		while (options.fast == null && route.length < 1 && tries < limit && won == null)
		{
			var bin:Array<Spot> = null;
			while (lowest < bins.length && bins[lowest].length < 1) lowest++;
			if (lowest < bins.length) bin = bins[lowest];
			if (bin == null) break;
			var spot:Spot = bin.pop();
			for (i in acts(spot.state))
			{
				tries++;
				var s = play(spot.state, i);
				if (s.dead) continue;
				var next:Spot = {state: s, parent: spot, act: i, cost: spot.cost + 1, done: passed(s, spot.done)};
				if (there(s))
				{
					won = next;
					break;
				}
				if (rate(s) <= from - 5 && s.air == 0 && s.ride == -1 && !s.extra && s.lock == 0 && s.fly == 0 && s.ghost.length == 0 && abs(s.vx) < 400
					&& world.at((s.x >> 8) + 5 >> 4, (s.y >> 8) + 24 >> 4) == '#' && steady(s))
				{
					begin(next);
					break;
				}
				push(next);
			}
		}
		total += tries;
		var path:Array<Int> = [];
		var walk:Spot = won;
		while (walk != null && walk.parent != null)
		{
			path.unshift(walk.act);
			walk = walk.parent;
		}
		if (won != null && options.fast == null) path = tighten(path, opening, (from, act) -> play(from, act), file);
		if (won != null && world.boss != null)
		{
			var s:PlatformState = opening;
			for (act in path) s = play(s, act);
			var fight:Array<Int> = Duel.solve(world, s, 160);
			if (fight == null) fight = Duel.solve(world, s, 420); // con pocos a la vez, a veces no queda ninguno que se aparte
			if (fight == null)
			{
				Sys_print(haxe.Json.stringify({ok: false, done: true, error: 'la pelea no se gana sin un golpe'}));
				return;
			}
			path = path.concat(fight);
		}
		if (won != null && args[4] != null && args[4] != '-') fs.writeFileSync(args[4], haxe.Json.stringify({hold: HOLD, acts: before.concat(path)}));
		if (options.log != null) Sys_print(stops.join(' | '));
		Sys_print(haxe.Json.stringify({ok: won != null, done: tries < limit, tries: total, seconds: (before.length + path.length) * HOLD / 60, stuck: won != null ? '' : stops[stops.length - 1], left: best}));
	}

	/**
	 * La busqueda da la primera solucion que encuentra, a veces con esperas que nadie haria. Se prueba a saltarse cada trozo en el que BF no se mueve (en los
	 * niveles con casetes, tambien de dos turnos en dos turnos) y se queda lo que siga llegando.
	 */
	static function tighten(path:Array<Int>, opening:PlatformState, play:(PlatformState, Int) -> PlatformState, file:PlatformFile):Array<Int>
	{
		var marks:Array<PlatformState> = [];
		function replay(acts:Array<Int>):Int
		{
			marks = [opening];
			for (i => act in acts)
			{
				var s:PlatformState = play(marks[marks.length - 1], act);
				marks.push(s);
				if (s.dead) return 0;
				if (there(s)) return i + 1;
			}
			return 0;
		}
		var sizes:Array<Int> = [64, 32, 16, 8, 4, 2, 1];
		if (file.tempo != null)
		{
			var two:Int = Math.round(2 * PlatformWorld.TURN_UNITS / file.tempo / HOLD);
			sizes = [two * 3, two * 2, two].concat(sizes);
		}
		replay(path);
		var kept:Array<PlatformState> = marks;
		for (size in sizes)
		{
			var at:Int = 0;
			while (at + size < path.length)
			{
				var still:Bool = true;
				for (k in at + 1...at + size + 1)
					if (k >= kept.length || abs(kept[k].x - kept[at].x) > 2560 || abs(kept[k].y - kept[at].y) > 2560)
					{
						still = false;
						break;
					}
				if (!still)
				{
					at++;
					continue;
				}
				var shorter:Array<Int> = path.slice(0, at).concat(path.slice(at + size));
				var won:Int = replay(shorter);
				if (won > 0)
				{
					path = shorter.slice(0, won);
					kept = marks;
				}
				else at += Std.int(Math.max(1, size >> 1));
			}
		}
		return path;
	}

	/** La meta de la busqueda: ganar, o llegar a la pelea, que se juega aparte (Duel). */
	static function there(s:PlatformState):Bool
		return s.won || s.fight != null && s.fight.act != PlatformBoss.AWAY;

	/** Muchos jugadores corrientes contra ella. */
	static function crowd(world:PlatformWorld, options:Dynamic)
	{
		world.state.x = (world.file.boss.x + PlatformBoss.NEAR) * 4096;
		world.state.y = (world.file.boss.y + 1) * 4096 - PlatformWorld.HEIGHT * 256;
		var from:PlatformState = PlatformWorld.copy(world.state);
		if (options.tape != null) // una partida entera, para verla en el juego con -platform-demo: hasta la sala con la solucion guardada, y la pelea de uno que gana a la primera
		{
			var fs:Dynamic = js.Lib.require('fs');
			world.restart();
			var saved:{acts:Array<Int>, hold:Int} = haxe.Json.parse((fs.readFileSync(options.route, 'utf8') : String)), first:Array<Int> = [];
			for (act in saved.acts)
				for (_ in 0...saved.hold)
					if (world.state.fight.act == PlatformBoss.AWAY)
					{
						var keys:Array<Bool> = PlatformWorld.ACTS[act];
						world.step(keys[0], keys[1], keys[2], keys[3], true, keys[4], keys[5]);
						first.push(act);
					}
			from = PlatformWorld.copy(world.state);
			for (seed in (options.seed : Int)...(options.seed : Int) + 60)
			{
				var tape:Array<Int> = [];
				var one = Duel.player(world, from, options.slow, options.clumsy, seed, options.lose == null ? 1 : options.lose + 1, tape);
				if (one.seconds < 0 || one.lost != (options.lose == null ? 0 : options.lose)) continue;
				fs.writeFileSync(options.tape, haxe.Json.stringify({hold: 1, skill: world.skill, acts: first.concat(tape)}));
				Sys_print(haxe.Json.stringify({seed: seed, seconds: one.seconds, hits: one.hits}));
				return;
			}
			return;
		}
		for (_ in 0...options.boss)
		{
			world.state = PlatformWorld.copy(from);
			for (_ in 0..._ * 7 % 13) world.step(false, false, false, false);
			var one = Duel.player(world, world.state, options.slow, options.clumsy, _ + 1, 30);
			Sys_print(haxe.Json.stringify(one));
		}
	}

	static inline function abs(a:Int):Int return a < 0 ? -a : a;

	/** Lo que las piezas nuevas anaden al estado, para no dar por iguales dos que no lo son. */
	static function more(file:PlatformFile, s:PlatformState):String
	{
		var out:String = (s.extra ? ',x' : '') + (s.bubble > -1 ? ',b${s.bubble}:${s.inside >> 2}' : '') + (s.dash > 0 ? ',d${s.dash >> 1}' : '') + (s.lock > 0 ? ',l' : '')
			+ (s.fly > 0 ? ',f${s.fly >> 3}' : '') + (s.ghost.length > 0 ? ',g${s.ghost.join('.')}' : '') + (s.wall != 0 ? ',w${s.wall}' : '') + (s.last != 0 ? ',j${s.last}' : '');
		for (i => thing in file.things)
			if (s.memory[i] > 0 && (thing.kind == 'creep' || thing.kind == 'cloud' || thing.kind == 'puff'))
				out += ',k$i:${thing.kind == 'creep' ? s.memory[i] : s.memory[i] >> 3}';
		if (s.lifted > 0) out += ',i${s.lifted >> 2}';
		if (s.meter > 27) out += ',m${Std.int(s.meter / 28)}';
		if (s.keeping > 0 && abs(s.vx) < s.kept) out += ',v${s.kept >> 7}:${s.keeping >> 3}'; // con la carrera guardada no es lo mismo
		if (s.event > 0) out += ',e${s.event > PlatformWorld.CALM + 40 ? 99 : s.event >> 2}' + (file.event.kind == 'fire' ? ':${(s.x - s.fire) >> 11}' : '');
		if (file.tempo != null) out += ',c${Std.int(s.clock * file.tempo % (PlatformWorld.TURN_UNITS * 2) / (file.tempo * 12))}';
		return out;
	}

	static inline function Sys_print(text:String) js.Syntax.code('console.log({0})', text);
}
