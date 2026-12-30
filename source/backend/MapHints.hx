package backend;

import backend.OverworldData;

typedef MapHint =
{
	var id:String;
	var owner:String;        // el tendero que la da (Shops)
	var world:String;        // donde va la marca
	var node:String;
	@:optional var to:String;   // lo que se abre: un interruptor o un nodo de ese mundo
	@:optional var item:String; // o lo que da ese nivel: un objeto que el tendero paga bien o su key item (el usuario, 29/12/2026)
	@:optional var after:String; // su turno, detras de esa
	var lines:Array<String>; // un globo por texto
	@:optional var clear:Array<String>; // lo mismo, explicado del todo: al volver a preguntar (el usuario, 29/12/2026)
}

/**
 * Las pistas de los tenderos (25/12/2026, docs/specs/world-map.md): cada uno sabe unos caminos secretos y donde estan unos objetos, y los cuenta gratis en su TALK.
 * Una pista dada queda apuntada (`mapHints`) y pone una marca en el mapa hasta que se consigue. Si se insiste, la explican del todo, con su caracter
 * (`clear`; las ya explicadas, en `mapHintsClear`). Datos: data/overworld_hints.json.
 */
class MapHints
{
	static var all:Array<MapHint> = null;

	public static function list():Array<MapHint>
	{
		if (all == null)
		{
			var read:Array<MapHint> = [];
			try read = haxe.Json.parse(Paths.getTextFromFile('data/overworld_hints.json')).hints catch (e:Dynamic) {}
			// en el archivo, las nuevas van al final (dialogos.bat guarda por numero cuales reviso el); su turno, detras de la que digan
			all = read.filter(hint -> hint.after == null);
			for (hint in read) if (hint.after != null) all.insert(Lambda.findIndex(all, one -> one.id == hint.after) + 1, hint);
		}
		return all;
	}

	static function given():Array<String>
		return saved(FlxG.save.data.mapHints);

	/** Las que ya ha explicado del todo. */
	static function cleared():Array<String>
		return saved(FlxG.save.data.mapHintsClear);

	static function saved(list:Dynamic):Array<String>
		return list != null && Std.isOfType(list, Array) ? list : [];

	/** Lo que esconde ya se ha conseguido: el interruptor pulsado, el camino abierto o el objeto dado (o ese nivel ya no lo da). */
	public static function done(hint:MapHint):Bool
	{
		var file:OverworldFile = OverworldData.loadCached(hint.world);
		if (hint.item != null)
		{
			var from:OverworldNodeFile = file != null ? OverworldData.findNode(file, hint.node) : null;
			if (from == null) return true;
			return from.keyItem == hint.item ? Items.hasKey(hint.item) : from.item != hint.item || Items.nodeGave(hint.world, hint.node);
		}
		var to:OverworldNodeFile = file != null ? OverworldData.findNode(file, hint.to) : null;
		if (to == null || OverworldData.isCompleted(hint.world, hint.to)) return true;
		return OverworldData.switchCard(to) == null && OverworldData.isUnlocked(hint.world, file, to);
	}

	/**
	 * La que cuenta ahora ese tendero: la ultima que ha dado, si aun no la ha explicado (se ha insistido); si no, la siguiente que no ha dado; y, dadas todas,
	 * otra vez las que faltan por hacer. Solo de mundos en los que se ha estado. null: no tiene ninguna (`further`: le quedan, pero mas lejos).
	 */
	public static function next(owner:String):MapHint
	{
		var said:Array<String> = given();
		var open:Array<MapHint> = list().filter(hint -> hint.owner == owner && OverworldData.isWorldVisited(hint.world) && !done(hint));
		var insisted:MapHint = Lambda.find(open, hint -> said.contains(hint.id) && hint.clear != null && !cleared().contains(hint.id));
		if (insisted != null) return insisted;
		var fresh:MapHint = Lambda.find(open, hint -> !said.contains(hint.id));
		if (fresh != null || open.length < 1) return fresh;
		// la que hace mas que no se dice
		open.sort((a, b) -> said.indexOf(a.id) - said.indexOf(b.id));
		return open[0];
	}

	public static function further(owner:String):Bool
		return Lambda.exists(list(), hint -> hint.owner == owner && !OverworldData.isWorldVisited(hint.world) && !done(hint));

	/** Lo que dice ahora de ella: la primera vez, la adivinanza; despues, explicada. */
	public static function words(hint:MapHint):Array<String>
		return given().contains(hint.id) && hint.clear != null ? hint.clear : hint.lines;

	/** Dada: su marca sale en el mapa. Si ya lo estaba, ha quedado explicada. */
	public static function give(hint:MapHint)
	{
		var said:Array<String> = given();
		if (said.contains(hint.id) && !cleared().contains(hint.id)) FlxG.save.data.mapHintsClear = cleared().concat([hint.id]);
		FlxG.save.data.mapHints = said.filter(id -> id != hint.id).concat([hint.id]);
		FlxG.save.flush();
	}

	/** Las marcas que se ven: las dadas que aun no se han conseguido. */
	public static function pins():Array<MapHint>
	{
		var said:Array<String> = given();
		return list().filter(hint -> said.contains(hint.id) && !done(hint));
	}
}
