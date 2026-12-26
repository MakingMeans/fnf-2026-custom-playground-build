import backend.platform.PlatformWorld;

typedef Spot = {state:PlatformState, parent:Spot, act:Int, cost:Int, done:Int};

/** Demuestra que un nivel de plataformas se puede pasar (o que no): ver tools/platform_check/check.py, que lo compila a js y lo pasa por todos. */
class Check
{
	static inline final HOLD:Int = 6;
	/** derecha corriendo, con salto, andando, andando con salto, quieto, saltando quieto, izquierda, izquierda con salto. */
	static final ACTS:Array<Array<Bool>> = [[false, true, false, true], [false, true, true, true], [false, true, false, false], [false, true, true, false], [false, false, false, false],
		[false, false, true, false], [true, false, false, false], [true, false, true, true]];

	static function field(world:PlatformWorld):Array<Int>
	{
		var w:Int = world.columns, h:Int = world.lines;
		var far:Array<Int> = [for (i in 0...w * h) 99999];
		var goal:Array<Int> = world.buttonAt() != null ? [world.buttonAt()[0], world.buttonAt()[1] - 2] : world.doorAt();
		var queue:Array<Int> = [goal[1] * w + goal[0]];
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
				if (char == '#' || char == '^' || char == '<' || char == '>' || color != null && world.solid.contains(color) || far[ny * w + nx] < 99999) continue;
				far[ny * w + nx] = far[at] + 1;
				queue.push(ny * w + nx);
			}
		}
		return far;
	}

	static function main()
	{
		var args:Array<String> = js.Syntax.code('process.argv.slice(2)');
		var fs:Dynamic = js.Lib.require('fs');
		var file:PlatformFile = haxe.Json.parse(fs.readFileSync(args[0], 'utf8'));
		var solid:Array<String> = args[1] == '-' ? [] : args[1].split(',');
		var limit:Int = Std.parseInt(args[2]);
		var world:PlatformWorld = new PlatformWorld(file, solid);
		world.skill = Std.parseInt(args[3]);
		var far:Array<Int> = field(world);
		var route:Array<Array<Float>> = args[5] == null ? [] : haxe.Json.parse(args[5]);

		// una cola por distancia a la meta. Al llegar a tierra firme mas adelante se empieza de nuevo desde ahi: en ella se puede esperar lo que haga falta, asi que
		// los turnos de las piezas dan igual, y cada tramo se busca por separado
		var bins:Array<Array<Spot>> = [];
		var seen:js.lib.Set<String> = new js.lib.Set();
		var best:Int = 99999;
		var lowest:Int = 0;
		var tries:Int = 0;
		var total:Int = 0;
		var won:Spot = null;
		var from:Int = 99999;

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
				if ((char == '#' || char == '=' || char == '^' || color != null && world.solid.contains(color)) && world.at(x, y - 1) != '#') firm(x, x + 1, y);
			}
		for (thing in file.things)
		{
			// los cristales y las burbujas no se pisan, pero desde ellos se sube; un bloque que cae se puede pisar mucho mas abajo
			var wide:Float = thing.kind == 'crystal' || thing.kind == 'bubble' ? 12 : thing.w;
			firm(Math.min(thing.x, thing.x + (thing.dx ?? 0)), Math.max(thing.x, thing.x + (thing.dx ?? 0)) + wide,
				thing.kind == 'fall' ? world.lines : Math.max(thing.y, thing.y + (thing.dy ?? 0)) + (thing.kind == 'log' ? 3 : 0));
		}
		function rate(s:PlatformState):Int
		{
			var cx:Int = Std.int(Math.max(0, Math.min(world.columns - 1, Math.floor((s.x / 256 + 5) / 16))));
			var cy:Int = Std.int(Math.max(0, Math.min(world.lines - 1, Math.floor((s.y / 256 + 18) / 16))));
			var d:Int = far[cy * world.columns + cx];
			return d > 9999 ? 9999 : d;
		}
		function passed(s:PlatformState, done:Int):Int
			return done < route.length && s.air == 0 && Math.abs(s.x / 4096 + 0.3 - route[done][0]) <= 2.5
				&& Math.abs(world.lines - s.y / 4096 - 1.25 - route[done][1]) <= 1 ? done + 1 : done;
		function push(spot:Spot)
		{
			var s = spot.state;
			if (s.y / 4096 + 1.25 > deep[Std.int(Math.max(0, Math.min(world.columns - 1, s.x / 4096)))] + 0.3) return;
			// de las piezas, solo cuentan las que quedan cerca, cada una con su propio turno
			var near:String = '';
			var column:Float = s.x / 4096;
			for (i => thing in file.things)
			{
				var from:Float = Math.min(thing.x, thing.x + (thing.dx ?? 0)), to:Float = Math.max(thing.x, thing.x + (thing.dx ?? 0)) + thing.w;
				if (column < from - 11 || column > to + 3) continue;
				near += switch (thing.kind)
				{
					case 'slide': ',${Std.int((s.frame + thing.phase) % thing.period / 12)}';
					case 'blink': ',${Std.int(s.frame % (PlatformWorld.TURN_TIME * 2) / 12)}';
					default: s.memory[i] == 0 ? '' : ',$i:${s.memory[i] >> 3}';
				}
			}
			var key:String = '${s.x >> 10},${s.y >> 10},${Std.int(s.vx / 96)},${Std.int(s.vy / 200)},${s.air > 6 ? 7 : s.air > 0 ? 1 : 0},${s.held ? 1 : 0}${more(s)}$near';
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
				world.state = PlatformWorld.copy(spot.state);
				for (_ in 0...HOLD) world.step(false, false, false, false, true);
				if (world.state.dead || world.state.won) break;
				spot = {state: world.state, parent: spot, act: 4, cost: base, done: spot.done};
			}
		}
		if (route.length > 0)
		{
			// la torre: todos a la vez, fotograma a fotograma (asi las piezas van igual para todos), y se siguen los que pisan algo y los que mejor van en el aire
			var line:Array<Spot> = [{state: world.state, parent: null, act: -1, cost: 0, done: 0}];
			var farthest:Int = 0;
			while (line.length > 0 && won == null && tries < limit)
			{
				var met:js.lib.Set<String> = new js.lib.Set();
				var ground:Array<Spot> = [], air:Array<Spot> = [];
				for (spot in line)
				{
					if (spot.done < farthest - 1) continue;
					for (i in 0...ACTS.length)
					{
						tries++;
						world.state = PlatformWorld.copy(spot.state);
						var act:Array<Bool> = ACTS[i];
						for (_ in 0...HOLD)
						{
							world.step(act[0], act[1], act[2], act[3], true);
							if (world.state.dead || world.state.won) break;
						}
						var s = world.state;
						if (s.dead) continue;
						var next:Spot = {state: s, parent: spot, act: i, cost: 0, done: passed(s, spot.done)};
						if (s.won) won = next;
						var key:String = '${s.x >> 10},${s.y >> 10},${Std.int(s.vx / 96)},${Std.int(s.vy / 200)},${s.air > 6 ? 7 : s.air > 0 ? 1 : 0},${s.held ? 1 : 0},${next.done}${more(s)}';
						if (met.has(key)) continue;
						met.add(key);
						if (next.done > farthest)
						{
							farthest = next.done;
							stops.push('sitio $farthest');
						}
						var to:Array<Float> = route[Std.int(Math.min(next.done, route.length - 1))];
						var px:Float = s.x / 4096 + 0.3, ph:Float = world.lines - s.y / 4096 - 1.25;
						next.cost = (route.length - next.done) * 400 + Std.int(Math.min(399, Math.abs(px - to[0]) * 10 + (ph < to[1] ? (to[1] - ph) * 14 : (ph - to[1]) * 3)));
						if (next.cost < best) best = next.cost;
						(s.air == 0 ? ground : air).push(next);
					}
				}
				for (list in [ground, air])
				{
					list.sort((a, b) -> a.cost - b.cost);
					if (list.length > 700) list.resize(700);
				}
				line = ground.concat(air);
			}
		}
		else begin({state: world.state, parent: null, act: -1, cost: 0, done: 0});
		while (route.length < 1 && tries < limit && won == null)
		{
			var bin:Array<Spot> = null;
			while (lowest < bins.length && bins[lowest].length < 1) lowest++;
			if (lowest < bins.length) bin = bins[lowest];
			if (bin == null) break;
			var spot:Spot = bin.pop();
			for (i in 0...ACTS.length)
			{
				tries++;
				world.state = PlatformWorld.copy(spot.state);
				var act:Array<Bool> = ACTS[i];
				for (_ in 0...HOLD)
				{
					world.step(act[0], act[1], act[2], act[3], true);
					if (world.state.dead || world.state.won) break;
				}
				if (world.state.dead) continue;
				var next:Spot = {state: world.state, parent: spot, act: i, cost: spot.cost + 1, done: passed(world.state, spot.done)};
				if (world.state.won)
				{
					won = next;
					break;
				}
				var s = next.state;
				if (rate(s) <= from - 5 && s.air == 0 && s.ride == -1 && !s.extra && s.lock == 0 && abs(s.vx) < 400 && world.at((s.x >> 8) + 5 >> 4, (s.y >> 8) + 24 >> 4) == '#')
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
		if (won != null && args[4] != null) fs.writeFileSync(args[4], haxe.Json.stringify({hold: HOLD, acts: path}));
		Sys_print(haxe.Json.stringify({ok: won != null, done: tries < limit, tries: total, seconds: path.length * HOLD / 60, stuck: won != null ? '' : stops[stops.length - 1], left: best}));
	}

	static inline function abs(a:Int):Int return a < 0 ? -a : a;

	/** Lo que las piezas nuevas anaden al estado, para no dar por iguales dos que no lo son. */
	static function more(s:PlatformState):String
		return (s.extra ? ',x' : '') + (s.bubble > -1 ? ',b${s.bubble}:${s.inside >> 2}' : '') + (s.dash > 0 ? ',d${s.dash >> 1}' : '') + (s.lock > 0 ? ',l' : '');

	static inline function Sys_print(text:String) js.Syntax.code('console.log({0})', text);
}
