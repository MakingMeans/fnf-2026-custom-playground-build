import backend.platform.PlatformBoss;
import backend.platform.PlatformWorld;

typedef Move = {state:PlatformState, parent:Move, act:Int, cost:Float};

/** Lo que apunta un jugador inventado. */
typedef Record = {tries:Int, seconds:Float, hits:Array<Int>, lost:Int};

/**
 * La pelea contra MariSAD, jugada (27/12/2026, la usan Check.hx y tools/platform_check/duel.py):
 *  - `solve`: que se puede ganar sin un solo golpe, y pulsando luego el boton.
 *  - `players`: jugadores corrientes, que ven las cosas tarde y a veces se equivocan: cuantas veces pierden y contra que ataque.
 */
class Duel
{
	static inline final HOLD:Int = 6;
	static inline final TURNS:Int = 1800;
	/** Los pasos que ve por delante el jugador inventado. */
	static inline final LOOK:Int = 34;

	/** Un turno entero con lo mismo pulsado. */
	static function play(world:PlatformWorld, from:PlatformState, act:Int):PlatformState
	{
		world.state = PlatformWorld.copy(from);
		var keys:Array<Bool> = PlatformWorld.ACTS[act];
		for (_ in 0...HOLD)
		{
			world.step(keys[0], keys[1], keys[2], keys[3], true, keys[4], keys[5]);
			if (world.state.dead || world.state.won) break;
		}
		return world.state;
	}

	/** Todos a la vez, turno a turno: siguen los que mas cerca estan de darle el siguiente pisoton. Devuelve lo que pulsa, o null. */
	public static function solve(world:PlatformWorld, from:PlatformState, wide:Int):Array<Int>
	{
		var line:Array<Move> = [{state: PlatformWorld.copy(from), parent: null, act: -1, cost: 0}];
		var won:Move = null;
		for (turn in 0...TURNS)
		{
			var met:js.lib.Set<String> = new js.lib.Set(), all:Array<Move> = [];
			for (one in line)
				for (act in (one.state.fight.act == PlatformBoss.MET || one.state.fight.act == PlatformBoss.LOST ? [4] : [0, 1, 2, 3, 4, 5, 6, 7]))
				{
					var s:PlatformState = play(world, one.state, act), f:BossState = s.fight;
					if (s.dead || f.hearts < PlatformBoss.HEARTS && f.act != PlatformBoss.GONE) continue;
					var next:Move = {state: s, parent: one, act: act, cost: cost(world, s)};
					if (s.won)
					{
						won = next;
						break;
					}
					var key:String = '${s.x >> 10},${s.y >> 10},${Std.int(s.vx / 96)},${Std.int(s.vy / 200)},${s.air > 6 ? 7 : s.air > 0 ? 1 : 0},${s.held ? 1 : 0},${f.act},${f.t >> 2},${f.life},${f.x >> 10},${f.shots.length}';
					if (met.has(key)) continue;
					met.add(key);
					all.push(next);
				}
			if (won != null) break;
			if (all.length < 1) return null;
			all.sort((a, b) -> a.cost < b.cost ? -1 : a.cost > b.cost ? 1 : 0);
			var crowd:Map<Int, Int> = [];
			line = [];
			for (one in all)
			{
				var here:Int = (one.state.y >> 12) * world.columns + (one.state.x >> 12), there:Int = crowd.exists(here) ? crowd.get(here) : 0;
				if (there >= 6) continue; // de cada casilla, unos pocos: que tambien queden los que se apartan
				crowd.set(here, there + 1);
				line.push(one);
				if (line.length >= wide) break;
			}
		}
		if (won == null) return null;
		var path:Array<Int> = [];
		while (won.parent != null)
		{
			path.unshift(won.act);
			won = won.parent;
		}
		return path;
	}

	static function cost(world:PlatformWorld, s:PlatformState):Float
	{
		var f:BossState = s.fight, far:Float = Math.abs(s.x + 1280 - f.x) / 256;
		if (f.act == PlatformBoss.GONE) // al boton, por arriba
		{
			var to:Float = Math.abs(s.x / 256 + 5 - (world.buttonAt()[0] * 16 + 16));
			return -1000000 + to + (to < 40 ? Math.max(0, s.y / 256 - (world.buttonAt()[1] - 1) * 16 + 20) : 0);
		}
		if (f.act == PlatformBoss.ATTACK && f.attack == PlatformBoss.SPARK) // detras de ella
			return f.life * 10000 - 45 + Math.abs(f.x / 256 + (f.right ? -28 : 28) - s.x / 256 - 5) * 0.5;
		return f.life * 10000 + (f.act == PlatformBoss.REST ? far * 2 : f.act == PlatformBoss.HIDE ? -far : 0) - Math.min(90, far) * (f.act == PlatformBoss.REST ? 0 : 0.5);
	}

	/**
	 * Un jugador corriente: ve lo que habia hace `slow` pasos, decide cada pocos pasos y, `clumsy` de cada mil veces, hace otra cosa. Juega hasta ganar o hasta
	 * `limit` intentos. `tape`: ahi se apunta lo que pulsa en cada paso (`duel.py --grabar`).
	 */
	public static function player(world:PlatformWorld, from:PlatformState, slow:Int, clumsy:Int, seed:Int, limit:Int, ?tape:Array<Int>):Record
	{
		var out:Record = {tries: 1, seconds: 0, hits: [for (_ in 0...PlatformBoss.ATTACKS) 0], lost: 0};
		var dice:Int = seed * 7919 + 13;
		function roll(sides:Int):Int
		{
			dice = (dice * 75 + 74) % 65537;
			return dice % sides;
		}
		world.state = PlatformWorld.copy(from);
		var past:Array<PlatformState> = [];
		var keys:Array<Bool> = PlatformWorld.ACTS[4], act:Int = 4, wait:Int = 0, hold:Int = 0, steps:Int = 0;
		while (steps++ < 60 * 60 * 10)
		{
			var s:PlatformState = world.state, f:BossState = s.fight;
			past.push(PlatformWorld.copy(s));
			if (past.length > slow + 1) past.shift();
			var seen:BossState = past[0].fight;
			if (hold > 0) hold--;
			if (--wait <= 0)
			{
				wait = 4 + roll(4);
				act = think(world, s, seen);
				if (roll(1000) < clumsy)
				{
					act = roll(8);
					wait = 14;
				}
			}
			keys = PlatformWorld.ACTS[act];
			var hearts:Int = f.hearts, kind:Int = f.attack;
			world.step(keys[0], keys[1], keys[2], keys[3], false, false, false);
			tape?.push(act);
			f = world.state.fight;
			if (f.hearts < hearts) out.hits[kind]++;
			if (world.state.dead)
			{
				out.lost++;
				if (out.tries >= limit) break;
				out.tries++;
				past = [];
				world.restart();
			}
			if (f.act == PlatformBoss.LOST)
			{
				out.seconds = world.state.frame / 60;
				return out;
			}
		}
		out.seconds = -1;
		return out;
	}

	/**
	 * Lo que se le ocurre: mira que pasaria en medio segundo con cada cosa que puede pulsar, con ella y lo que ha tirado como estaban hace un rato, y se queda con lo
	 * que no le da. Entre eso, corre a pisarla si descansa, va a por la seta, o se aparta.
	 */
	static function think(world:PlatformWorld, s:PlatformState, f:BossState):Int
	{
		var best:Int = 4, most:Float = -1e9, heard:Array<String> = world.heard;
		for (act in 0...8)
		{
			world.state = PlatformWorld.copy(s);
			world.state.fight = PlatformBoss.copy(f);
			var safe:Int = s.fight.safe, first:Array<Bool> = PlatformWorld.ACTS[act], then:Array<Bool> = PlatformWorld.ACTS[act == 1 || act == 0 ? 3 : act == 3 || act == 2 ? 3 : act == 5 ? 5 : act == 7 || act == 6 ? 7 : 4];
			world.state.fight.safe = safe;
			var score:Float = act == 4 ? 1 : 0;
			for (t in 0...LOOK)
			{
				var keys:Array<Bool> = t < 8 || t > 20 ? first : act == 0 || act == 2 || act == 6 ? first : then;
				world.step(keys[0], keys[1], keys[2] && t < 20, keys[3]);
				if (world.state.dead) break;
			}
			var now:PlatformState = world.state, g:BossState = now.fight;
			if (now.dead || g.hearts < f.hearts) score -= 1000;
			if (g.life < f.life) score += 600;
			var him:Float = now.x / 256 + 5, off:Float = Math.abs(g.x / 256 - him);
			var food:BossShot = Lambda.find(g.shots, one -> one.kind == PlatformBoss.MUSHROOM);
			if (g.hearts > f.hearts) score += 200;
			else if (food != null) score -= Math.abs(food.x / 256 - him);
			if (f.act == PlatformBoss.REST || f.act == PlatformBoss.CHASE) score -= Math.abs(off - (now.air == 0 ? 40 : 0));
			else if (f.act == PlatformBoss.ATTACK && f.attack == PlatformBoss.SPARK) score -= Math.abs(f.x / 256 + (f.right ? -34 : 34) - him); // ve hacia donde apunta: detras de ella
			else score -= Math.abs(Math.min(off, 110) - 110) * 0.5;
			if (score > most)
			{
				most = score;
				best = act;
			}
		}
		world.state = s;
		world.heard = heard;
		return best;
	}
}
