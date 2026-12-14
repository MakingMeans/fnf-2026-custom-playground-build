package backend;

/** Un momento de una cancion en el que hay un secreto: la carta amarilla avisa si aun no se ha sacado. */
typedef SecretHint =
{
	var time:Float; // ms de la cancion
	var key:String; // la llave que se consigue ('' = la salida secreta de su nodo)
}

/**
 * La EXP de cada cancion y sus momentos con secreto (data/overworld_songs.json, que se edita a mano). La primera vez que se
 * supera un nivel da toda su EXP y las demas, una parte (14/12/2026, peticion del usuario). Una cancion que no este en el
 * archivo da `defaultXP`.
 */
class SongRewards
{
	static var file:Dynamic = null;

	static function load():Dynamic
	{
		if (file != null) return file;
		try
		{
			file = haxe.Json.parse(Paths.getTextFromFile('data/overworld_songs.json'));
		}
		catch (e:Dynamic) {}
		if (file == null) file = {};
		return file;
	}

	static function entry(song:String):Dynamic
	{
		var songs:Dynamic = load().songs;
		return songs == null || song == null ? null : Reflect.field(songs, Paths.formatToSongPath(song));
	}

	/** La EXP de superarla por primera vez. */
	public static function firstXP(song:String):Int
	{
		var data:Dynamic = entry(song);
		if (data != null && data.xp != null) return Std.int(data.xp);
		return load().defaultXP != null ? Std.int(load().defaultXP) : 500;
	}

	/** La EXP de volver a superarla. */
	public static function repeatXP(song:String):Int
	{
		var percent:Float = load().repeatPercent != null ? load().repeatPercent : 20;
		return Math.round(firstXP(song) * percent / 100);
	}

	public static function secrets(song:String):Array<SecretHint>
	{
		var data:Dynamic = entry(song);
		if (data == null || data.secrets == null) return [];
		var list:Array<Dynamic> = data.secrets;
		return [for (hint in list) {time: hint.time != null ? hint.time : 0, key: hint.key != null ? Std.string(hint.key) : ''}];
	}
}
