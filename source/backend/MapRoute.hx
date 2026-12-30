package backend;

import backend.OverworldData;

/** Lo que falta para pasar por un camino cerrado. */
typedef RouteLock =
{
	/** 'beat' (ganar `node`), 'stars' (todas sus estrellas), 'power' (star power), 'levels' (superar `count` niveles), 'other' (se abre desde el otro lado) o 'quiet' (algo que el mapa no cuenta). */
	var kind:String;
	@:optional var node:OverworldNodeFile;
	@:optional var count:Int;
}

/** Un tramo de la ruta: un camino de `world` entre dos nodos o, con `path` a null, el paso por una puerta al nodo `to` del mundo `next`. */
typedef RouteStep =
{
	var world:String;
	var from:String;
	var to:String;
	@:optional var path:OverworldPathFile;
	@:optional var next:String;
	@:optional var lock:RouteLock; // null: abierto
}

/**
 * Como se llega a un nodo del mapa (25/12/2026, docs/specs/world-map.md): el camino mas corto por lo que ya esta abierto y, si no lo hay, el que
 * menos caminos cerrados tiene, con lo que falta para abrir cada uno. Usa las reglas de OverworldData y solo pasa por mundos en los que se ha estado.
 */
class MapRoute
{
	static inline final CLOSED:Int = 1000;
	/** Un camino que solo se abre desde el otro lado: el ultimo recurso. */
	static inline final ONE_WAY:Int = 100000;

	/** Los nodos a los que se llega andando desde donde esta BF ("mundo/nodo"). */
	final found:Map<String, Bool> = [];

	public function new(world:String, node:String)
	{
		var start = OverworldData.firstStartNode(OverworldData.loadCached(OverworldData.gameStartWorld()));
		// desde BF y desde el principio: por si algo se ha cerrado a su espalda
		for (from in [key(world, node), start != null ? key(OverworldData.gameStartWorld(), start.id) : null])
		{
			if (from == null || found.exists(from)) continue;
			var waiting:Array<String> = [from];
			found.set(from, true);
			while (waiting.length > 0)
			{
				var at:String = waiting.pop();
				for (step in stepsFrom(worldOf(at), nodeOf(at)))
				{
					var to:String = key(step.next != null ? step.next : step.world, step.to);
					if (step.lock != null || found.exists(to)) continue;
					found.set(to, true);
					waiting.push(to);
				}
			}
		}
	}

	static inline function key(world:String, node:String):String
		return '$world/$node';

	static inline function worldOf(key:String):String
		return key.substr(0, key.indexOf('/'));

	static inline function nodeOf(key:String):String
		return key.substr(key.indexOf('/') + 1);

	/** BF puede llegar a ese nodo. */
	public function reached(world:String, node:OverworldNodeFile):Bool
		return found.exists(key(world, node.id)) && !unseen(world, node);

	/** La tienda de Gaster en W0 antes de ver la mudanza (objects.events.GasterArrives): el mapa no la cuenta. */
	static inline function unseen(world:String, node:OverworldNodeFile):Bool
		return node.id == objects.events.GasterArrives.NODE && objects.events.GasterArrives.pending(world);

	/** Recorrido entero: alcanzados todos sus niveles y tiendas. */
	public function complete(world:String):Bool
		return Lambda.foreach(OverworldData.loadCached(world).nodes, node -> (node.type != 'level' && node.type != 'shop') || reached(world, node));

	/** El jugador sabe que existe: ha llegado, se ve desde un sitio al que ha llegado, o se lo ha contado un tendero. */
	public function known(world:String, node:OverworldNodeFile):Bool
	{
		if (!OverworldData.isWorldVisited(world) || unseen(world, node)) return false;
		if (reached(world, node)) return true;
		var file:OverworldFile = OverworldData.loadCached(world);
		for (pth in file.paths)
		{
			if (pth.a != node.id && pth.b != node.id) continue;
			// un camino de todas las estrellas no se ve hasta abrirlo: lo anuncia la estrella de su nivel
			var other:OverworldNodeFile = OverworldData.findNode(file, pth.a == node.id ? pth.b : pth.a);
			if (other != null && reached(world, other) && !secretRoad(world, file, pth, other, node)) return true;
		}
		return Lambda.exists(MapHints.pins(), hint -> hint.world == world && hint.node == node.id);
	}

	/** Si ese camino lo abre la salida secreta de `from`. */
	public static function secretRoad(world:String, file:OverworldFile, pth:OverworldPathFile, from:OverworldNodeFile, to:OverworldNodeFile):Bool
		return pth.secret == true || pth.secretFrom == from.id || (from.secretUnlocks != null && from.secretUnlocks.contains(to.id));

	/** Se pasa por el ahora mismo, desde un nodo abierto. */
	static function open(world:String, file:OverworldFile, pth:OverworldPathFile, to:OverworldNodeFile):Bool
		return OverworldData.isPathUnlocked(world, file, pth) && OverworldData.isUnlocked(world, file, to);

	/** Los pasos hasta alli; vacio si ya se esta, null si no hay forma conocida. Con `blind`, tambien por mundos en los que no se ha estado (el camino que marca Raymond). */
	public static function find(world:String, node:String, toWorld:String, toNode:String, blind:Bool = false):Array<RouteStep>
	{
		var goal:String = key(toWorld, toNode);
		var start:String = key(world, node);
		if (goal == start) return [];

		var cost:Map<String, Int> = [start => 0];
		var came:Map<String, RouteStep> = [];
		var waiting:Array<String> = [start];
		var closed:Map<String, Bool> = [];
		while (waiting.length > 0)
		{
			// pocos cientos de nodos: buscar el menor a mano sobra
			var best:Int = 0;
			for (i in 1...waiting.length) if (cost.get(waiting[i]) < cost.get(waiting[best])) best = i;
			var at:String = waiting.splice(best, 1)[0];
			if (at == goal) break;
			if (closed.exists(at)) continue;
			closed.set(at, true);
			var w:String = worldOf(at);
			for (step in stepsFrom(w, nodeOf(at), blind))
			{
				var to:String = key(step.next != null ? step.next : w, step.to);
				var total:Int = cost.get(at) + 1 + (step.lock == null ? 0 : (step.lock.kind == 'other' ? ONE_WAY : CLOSED));
				if (closed.exists(to) || (cost.exists(to) && cost.get(to) <= total)) continue;
				cost.set(to, total);
				came.set(to, step);
				waiting.push(to);
			}
		}
		if (!came.exists(goal)) return null;

		var route:Array<RouteStep> = [];
		var at:String = goal;
		while (at != start)
		{
			var step:RouteStep = came.get(at);
			route.unshift(step);
			at = key(step.world, step.from);
		}
		return route;
	}

	static function stepsFrom(world:String, id:String, blind:Bool = false):Array<RouteStep>
	{
		var file:OverworldFile = OverworldData.loadCached(world);
		var here:OverworldNodeFile = OverworldData.findNode(file, id);
		var steps:Array<RouteStep> = [];
		for (pth in file.paths)
		{
			if (pth.a != id && pth.b != id) continue;
			var to:OverworldNodeFile = OverworldData.findNode(file, pth.a == id ? pth.b : pth.a);
			if (to == null) continue;
			steps.push({world: world, from: id, to: to.id, path: pth, lock: open(world, file, pth, to) ? null : lockOf(world, file, pth, here, to)});
		}
		var door:OverworldNodeFile = here != null ? OverworldData.partnerOf(world, here) : null;
		if (door != null && !OverworldData.isWorldVisited(here.world))
		{
			// por esa puerta se entra la primera vez; las tuberias de la Warp Zone no, que solo llevan a donde ya se ha estado
			if (blind && world != OverworldData.HUB_WORLD) steps.push({world: world, from: id, to: door.id, next: here.world});
		}
		else if (door != null)
			steps.push({world: world, from: id, to: door.id, next: here.world, lock: OverworldData.isUnlocked(here.world, OverworldData.loadCached(here.world), door) ? null : {kind: 'other'}});
		return steps;
	}

	/** Lo que hay que hacer para pasar de `from` a `to` por ese camino cerrado. */
	public static function lockOf(world:String, file:OverworldFile, pth:OverworldPathFile, from:OverworldNodeFile, to:OverworldNodeFile):RouteLock
	{
		var by:OverworldNodeFile = null;
		var secret:Bool = false;
		if (!OverworldData.isPathUnlocked(world, file, pth))
		{
			by = pth.unlockedBy == OverworldData.EITHER_END ? (OverworldData.canBeCompleted(from) ? from : to) : OverworldData.findNode(file, pth.unlockedBy);
			secret = pth.secret == true || pth.secretFrom == by.id;
		}
		else
		{
			if (to.needStars != null && to.needStars > OverworldData.starPower() && !OverworldData.isUnlocked(world, file, to)) return {kind: 'power', count: to.needStars};
			if (to.key != null && to.key.length > 0) return {kind: 'quiet'}; // de las llaves, el mapa no dice nada
			for (node in file.nodes)
			{
				var plain:Bool = node.unlocks != null && node.unlocks.contains(to.id);
				var hidden:Bool = node.secretUnlocks != null && node.secretUnlocks.contains(to.id);
				if ((!plain && !hidden) || (by != null && node != from)) continue; // si lo abren varios, el de este lado
				by = node;
				secret = !plain;
			}
			if (by == null && to.needLevels > 0) return {kind: 'levels', count: to.needLevels};
		}
		if (by == null || by == to) return {kind: 'other'};
		// lo abre un nivel al que no se ha llegado y que no es este: se viene desde el otro lado
		if (by != from && !OverworldData.isUnlocked(world, file, by)) return {kind: 'other'};
		return {kind: secret ? 'stars' : 'beat', node: by};
	}

	/** Lo que se dice de ese cierre. */
	public static function lockText(lock:RouteLock):String
	{
		return switch (lock.kind)
		{
			case 'beat': 'Beat ${nameOf(lock.node)} to open it';
			case 'stars': 'Get every star in ${nameOf(lock.node)}';
			case 'power': 'It opens with ${lock.count} STAR POWER';
			case 'levels': 'Beat ${lock.count} levels in this world';
			case 'other': 'It opens from the other side';
			default: 'It is not open yet';
		}
	}

	public static function nameOf(node:OverworldNodeFile):String
	{
		if (node == null) return '???';
		if (TaskKiller.left(node.shop)) return 'Dead Shop'; // la de Gaster en Iron Blue, cuando ya no esta (el usuario, 26/12/2026)
		if (node.name != null && node.name.length > 0) return SecondSong.nameOf(node);
		return node.song != null && node.song.length > 0 ? SongRewards.songName(node.song) : 'this level';
	}

	/** "World 7", "Lost World", "Star Road". */
	public static function worldName(world:String):String
		return switch (world)
		{
			case 'worldl': 'Lost World';
			case 'worlds': 'Star Road';
			default: world == OverworldData.HUB_WORLD ? 'Warp Zone' : 'World ' + world.substr(5).toUpperCase();
		}

	/** La ruta en tres pasos como mucho, uno por mundo. */
	public static function describe(route:Array<RouteStep>, goal:String):Array<String>
	{
		var said:Array<String> = [];
		for (step in route)
			if (step.next != null) said.push('${worldName(step.world)}: ${doorText(step)}');
		var last:String = route.length < 1 ? null : (route[route.length - 1].next != null ? route[route.length - 1].next : route[route.length - 1].world);
		if (last != null) said.push('${worldName(last)}: go to $goal');
		if (said.length > 3) said = [said[0], 'Cross ${said.length - 2} more worlds', said[said.length - 1]];
		return said;
	}

	static function doorText(step:RouteStep):String
	{
		var door:OverworldNodeFile = OverworldData.findNode(OverworldData.loadCached(step.world), step.from);
		return (door != null && door.type == 'warp' ? (OverworldData.isStarWarp(door) ? 'take the star' : 'take the pipe') : 'take the road') + ' to ${worldName(step.next)}';
	}

	/** Las canciones que hay que superar para recorrerla, por orden. */
	public static function songsToBeat(route:Array<RouteStep>):Array<String>
	{
		var songs:Array<String> = [];
		for (step in route)
		{
			if (step.lock == null || step.lock.node == null) continue;
			var name:String = nameOf(step.lock.node) + (step.lock.kind == 'stars' ? ' (every star)' : '');
			if (!songs.contains(name)) songs.push(name);
		}
		return songs;
	}
}
