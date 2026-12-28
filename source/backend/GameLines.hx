package backend;

/**
 * Las frases que no son de una escena de Raymond, de una tienda ni de un danmaku (28/12/2026): los tutoriales del mapa, los eventos cortos, los cuadros de
 * los objetos, las ofrendas, los archivos del TASK KILLER... Estan en data/game_lines.json para que el usuario las cambie en dialogos.bat; donde sale cada
 * una, en tools/dialogos/contexto.py (LINEAS). Los huecos van en mayusculas y entre llaves ({ITEM}): los llena quien pide la frase.
 */
class GameLines
{
	static var all:Dynamic = null;

	/** Lo que hay en `key`, tal cual, o null. */
	public static function raw(key:String):Dynamic
	{
		if (all == null) all = haxe.Json.parse(Paths.getTextFromFile('data/game_lines.json'));
		return Reflect.field(all, key);
	}

	/** Las frases de `key`, con los huecos llenos. */
	public static function list(key:String, ?holes:Map<String, String>):Array<String>
	{
		var found:Dynamic = raw(key);
		if (!Std.isOfType(found, Array)) return [];
		return [for (text in (found : Array<Dynamic>)) fill(Std.string(text), holes)];
	}

	/** Una de ellas. Si falta, vacia: nunca null. */
	public static function at(key:String, i:Int = 0, ?holes:Map<String, String>):String
	{
		var lines:Array<String> = list(key, holes);
		return i < lines.length ? lines[i] : '';
	}

	/** Una de ellas para un cuadro de Undertale: con dos espacios al empezar cada renglon. */
	public static function boxed(key:String, i:Int = 0, ?holes:Map<String, String>):String
		return '  ' + at(key, i, holes).split('\n').join('\n  ');

	static function fill(text:String, holes:Map<String, String>):String
	{
		if (holes != null) for (name => value in holes) text = StringTools.replace(text, '{$name}', value);
		return text;
	}
}
