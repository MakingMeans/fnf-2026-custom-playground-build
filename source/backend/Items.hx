package backend;

/** Un objeto de un solo uso del inventario. */
typedef ItemInfo =
{
	var id:String;       // el nombre de su animacion en images/items/items
	var name:String;
	var text:String;     // lo que hace, en ingles (lo lee el jugador)
	var sell:Int;        // lo que paga Gaster (lo que cuestan los que vende, en data/gaster_shop/items.json)
	@:optional var unique:Bool; // sale de las estrellas de un nodo y no vuelve a salir
}

/** Un hueco ocupado del inventario: el objeto y si esta en uso (hace su efecto desde la siguiente cancion). */
typedef BagItem =
{
	var id:String;
	var on:Bool;
}

/**
 * Los objetos del inventario (19/12/2026, peticion del usuario), al estilo de Undertale: caben ocho, se usan antes de una
 * cancion y su efecto dura hasta que se gana una. Puede haber tres en uso a la vez, tambien iguales; las cartas van aparte.
 * Solo valen en las canciones que se abren desde el mapa, no en Freeplay ni en el danmaku.
 *  - `items` de la partida: lo que se lleva. `itemsGiven`: los nodos que ya dieron el suyo ("mundo::nodo"), que no lo repiten.
 *  - Lo que hace cada uno esta en PlayState (`updateItems`, `itemSavesLife`) y, en las canciones con vida propia, en su escenario.
 * Ver docs/specs/items.md.
 */
class Items
{
	public static inline final ONE_UP:String = 'one_up';
	public static inline final CEREAL:String = 'sunky_cereal';
	public static inline final OIL:String = 'tarnished_oil';

	public static final ALL:Array<ItemInfo> = [
		{id: ONE_UP, name: '1-Up', text: 'When you would lose, you come back\nwith half of your health. Once.', sell: 75},
		{id: CEREAL, name: "Sunky's Cereal", text: 'Soggy, but filling. Heals 2% of your\nhealth every second.', sell: 540, unique: true},
		{id: OIL, name: 'Tarnished Oil', text: 'It stains everything. Singing heals\nyou 35% more.', sell: 390, unique: true}
	];

	/** Cuantos caben y cuantos pueden estar en uso a la vez. */
	public static inline final SIZE:Int = 8;
	public static inline final MAX_ON:Int = 3;

	/** Sunky's Cereal: lo que cura por segundo (la barra entera son 2). */
	public static inline final CEREAL_HEAL:Float = 0.04;
	/** Tarnished Oil: cuanto mas cura cada nota. */
	public static inline final OIL_GAIN:Float = 0.35;

	public static function info(id:String):ItemInfo
		return Lambda.find(ALL, item -> item.id == id);

	// ------------------------------------------------------------------ inventario
	/** Lo que se lleva, en orden. Es una copia: para cambiarlo, las funciones de abajo. */
	public static function bag():Array<BagItem>
	{
		var saved:Dynamic = Reflect.field(FlxG.save.data, 'items');
		if (saved == null || !Std.isOfType(saved, Array)) return [];
		var out:Array<BagItem> = [];
		var on:Int = 0;
		for (entry in (saved : Array<Dynamic>))
		{
			if (entry == null || info(entry.id) == null || out.length >= SIZE) continue; // una partida rota no rompe el menu
			var used:Bool = entry.on == true && on < MAX_ON;
			if (used) on++;
			out.push({id: entry.id, on: used});
		}
		return out;
	}

	static function save(list:Array<BagItem>)
	{
		Reflect.setField(FlxG.save.data, 'items', list);
		FlxG.save.flush();
	}

	public static inline function hasRoom():Bool
		return bag().length < SIZE;

	/** Mete uno en el inventario. false si no cabe. */
	public static function give(id:String):Bool
	{
		var list:Array<BagItem> = bag();
		if (info(id) == null || list.length >= SIZE) return false;
		list.push({id: id, on: false});
		save(list);
		return true;
	}

	/** Los que estan en uso, en orden. */
	public static function inUse():Array<String>
		return [for (item in bag()) if (item.on) item.id];

	/** Pone en uso el de ese hueco. false si ya lo estaba o si ya hay tres. */
	public static function use(index:Int):Bool
	{
		var list:Array<BagItem> = bag();
		if (index < 0 || index >= list.length || list[index].on || inUse().length >= MAX_ON) return false;
		list[index].on = true;
		save(list);
		return true;
	}

	/** Quita el de ese hueco (tirado o vendido), este en uso o no. Devuelve cual era. */
	public static function remove(index:Int):String
	{
		var list:Array<BagItem> = bag();
		if (index < 0 || index >= list.length) return null;
		var id:String = list[index].id;
		list.splice(index, 1);
		save(list);
		return id;
	}

	// ------------------------------------------------------------------ el objeto de un nodo
	static function given():Array<String>
	{
		var saved:Dynamic = Reflect.field(FlxG.save.data, 'itemsGiven');
		return saved != null && Std.isOfType(saved, Array) ? (saved : Array<String>) : [];
	}

	/** Si ese nodo ya dio su objeto (aunque despues se gastara, se tirara o se reiniciara el mundo). */
	public static inline function nodeGave(world:String, node:String):Bool
		return given().contains('$world::$node');

	/** Da el objeto de un nodo, una sola vez en la partida. false si ya lo dio o si no cabe (entonces espera en el nodo). */
	public static function giveFromNode(world:String, node:String, id:String):Bool
	{
		if (nodeGave(world, node) || !hasRoom()) return false;
		Reflect.setField(FlxG.save.data, 'itemsGiven', given().concat(['$world::$node']));
		return give(id);
	}

	// ------------------------------------------------------------------ en la cancion
	/** Los que valen en la cancion que se esta jugando: se apuntan al empezarla. */
	public static var active:Array<String> = [];
	/** Cuantos 1-Up han salvado ya en esta cancion. */
	public static var livesUsed:Int = 0;

	/** PlayState, al empezar (tambien al reintentar): los que estan en uso, solo si la cancion se ha abierto desde el mapa. */
	public static function startSong(fromMap:Bool)
	{
		active = fromMap ? inUse() : [];
		livesUsed = 0;
		#if debug
		// -item <objeto,objeto>: como si estuvieran en uso en esta cancion (para probarlos con -song; no toca la partida)
		var at:Int = Sys.args().indexOf('-item');
		if (at > -1 && at + 1 < Sys.args().length) active = Sys.args()[at + 1].split(',');
		#end
	}

	/** Cuantos iguales hay en uso en esta cancion. */
	public static function count(id:String):Int
		return Lambda.count(active, item -> item == id);

	/** Se gasta un 1-Up de los que quedan (solo en esta cancion: de la partida sale al ganar). false si no queda ninguno. */
	public static function spendLife():Bool
	{
		if (livesUsed >= count(ONE_UP)) return false;
		livesUsed++;
		return true;
	}

	/**
	 * Se ha ganado una cancion del mapa: se gastan los que estaban en uso, menos los 1-Up que no han hecho falta, que siguen
	 * en uso para la siguiente.
	 */
	public static function songWon()
	{
		var list:Array<BagItem> = bag();
		var lives:Int = livesUsed;
		save(list.filter(item ->
		{
			if (!item.on) return true;
			if (item.id != ONE_UP) return false;
			return lives-- <= 0;
		}));
		active = [];
		livesUsed = 0;
	}
}
