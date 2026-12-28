package backend;

/**
 * Los nombres y las descripciones de cartas, objetos, key items, maldiciones y logros (28/12/2026, el usuario: tambien en dialogos.bat). Estan en data/descriptions.json, cada
 * uno `[nombre, descripcion]`, y los saltos de linea son los que se ven. Lo que hace cada cosa sigue en Cards, Items, Curses y Achievements; cuanto cabe, en
 * `CAJAS` de tools/dialogos/index.html. Se leen la primera vez que hacen falta, no al arrancar la clase: entonces aun no hay archivos.
 */
class Descriptions
{
	static var all:Dynamic = null;

	/** El nombre de `id`. `group`: `cards`, `items`, `keys`, `curses` o `achievements`. Si falta, el propio id: nunca null. */
	public static function name(group:String, id:String):String
		return read(group, id, 0) ?? id;

	public static function text(group:String, id:String):String
		return read(group, id, 1) ?? '';

	static function read(group:String, id:String, part:Int):String
	{
		if (all == null) all = haxe.Json.parse(Paths.getTextFromFile('data/descriptions.json'));
		var both:Array<String> = Reflect.field(Reflect.field(all, group), id);
		return both == null ? null : both[part];
	}
}
