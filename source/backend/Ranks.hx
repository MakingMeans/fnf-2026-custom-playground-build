package backend;

/**
 * Los rangos de los objetos (el usuario, 29/12/2026; la lista, en docs/specs/items.md): comun gris, raro azul, epico morado y legendario dorado. Se ven en el
 * inventario, en las tiendas y en la guia de Raymond, y un ? Block da mas a menudo lo comun (Items.BLOCK_WEIGHTS). El de cada objeto va en la tabla de
 * Items; aqui, el de los key items y el de la Star Shard, que no va a la bolsa. Los tres de la historia de Raymond no tienen.
 */
class Ranks
{
	public static final COLORS:Array<FlxColor> = [0xFFB4B4BE, 0xFF5AA8FF, 0xFFBE78FF, 0xFFFFC832];

	static final OTHERS:Map<String, Int> = [
		'heart_locket' => 3,
		'garfields_plush' => 3,
		'yin_yang_orb' => 3,
		'love_letter' => 3,
		Items.BOOKMARK => 2,
		Items.STAR_SHARD => 2
	];

	/** 0 a 3, o -1 si no tiene (trajes, el hueco de carta, los de la historia). */
	public static function of(id:String):Int
	{
		if (id == null) return -1;
		var info = Items.info(id);
		return info != null ? info.rank : OTHERS.exists(id) ? OTHERS.get(id) : -1;
	}

	/** «LEGENDARY» (game_lines, `item_ranks`). */
	public static inline function name(rank:Int):String
		return GameLines.at('item_ranks', rank);

	/** Su nombre y su color en ese texto; vacio si no tiene. */
	public static function write(text:FlxText, id:String)
	{
		var rank:Int = of(id);
		text.text = rank < 0 ? '' : name(rank);
		if (rank > -1) text.color = COLORS[rank];
	}
}
