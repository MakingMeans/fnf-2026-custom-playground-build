package backend;

import backend.OverworldData;

typedef MapHint =
{
	var id:String;
	var owner:String;        // el tendero que la da (Shops)
	var world:String;        // donde va la chincheta
	var node:String;
	var to:String;           // lo que se consigue: un interruptor o un nodo de ese mundo
	var lines:Array<String>; // un globo por texto
}

/**
 * Las pistas de los tenderos (25/12/2026, docs/specs/world-map.md): cada uno sabe unos caminos secretos y los cuenta gratis en su TALK. Una pista
 * dada queda apuntada (`mapHints`) y pone una chincheta en el mapa hasta que se consigue. Datos: data/overworld_hints.json (tools/build_map_hints.py).
 */
class MapHints
{
	static var all:Array<MapHint> = null;

	public static function list():Array<MapHint>
	{
		if (all == null)
			try all = haxe.Json.parse(Paths.getTextFromFile('data/overworld_hints.json')).hints catch (e:Dynamic) all = [];
		return all;
	}

	static function given():Array<String>
	{
		var saved:Dynamic = FlxG.save.data.mapHints;
		return saved != null && Std.isOfType(saved, Array) ? saved : [];
	}

	/** Lo que esconde ya se ha conseguido: el interruptor pulsado o el camino abierto. */
	public static function done(hint:MapHint):Bool
	{
		var file:OverworldFile = OverworldData.loadCached(hint.world);
		var to:OverworldNodeFile = file != null ? OverworldData.findNode(file, hint.to) : null;
		if (to == null || OverworldData.isCompleted(hint.world, hint.to)) return true;
		return OverworldData.switchCard(to) == null && OverworldData.isUnlocked(hint.world, file, to);
	}

	/**
	 * La que cuenta ahora ese tendero: la siguiente que no ha dado o, si ya las ha dado, otra vez las que faltan por hacer. Solo de mundos en los
	 * que se ha estado. null: no tiene ninguna (`further`: le quedan, pero mas lejos).
	 */
	public static function next(owner:String):MapHint
	{
		var said:Array<String> = given();
		var open:Array<MapHint> = list().filter(hint -> hint.owner == owner && OverworldData.isWorldVisited(hint.world) && !done(hint));
		var fresh:MapHint = Lambda.find(open, hint -> !said.contains(hint.id));
		if (fresh != null || open.length < 1) return fresh;
		// la que hace mas que no se dice
		open.sort((a, b) -> said.indexOf(a.id) - said.indexOf(b.id));
		return open[0];
	}

	public static function further(owner:String):Bool
		return Lambda.exists(list(), hint -> hint.owner == owner && !OverworldData.isWorldVisited(hint.world) && !done(hint));

	/** Dada: su chincheta sale en el mapa. */
	public static function give(hint:MapHint)
	{
		var said:Array<String> = given().filter(id -> id != hint.id);
		said.push(hint.id);
		FlxG.save.data.mapHints = said;
		FlxG.save.flush();
	}

	/** Las chinchetas que se ven: las dadas que aun no se han conseguido. */
	public static function pins():Array<MapHint>
	{
		var said:Array<String> = given();
		return list().filter(hint -> said.contains(hint.id) && !done(hint));
	}
}
