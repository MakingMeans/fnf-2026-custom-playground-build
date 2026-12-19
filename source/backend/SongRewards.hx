package backend;

/** Un momento de una cancion en el que hay un secreto: la carta amarilla avisa si aun no se ha sacado. */
typedef SecretHint =
{
	var time:Float; // ms de la cancion
	var key:String; // la llave que se consigue ('' = la salida secreta de su nodo)
}

/**
 * La EXP de cada cancion y sus momentos con secreto (data/overworld_songs.json, que se edita a mano). La primera vez que se
 * supera un nivel da toda su EXP y las demas, una parte (14/12/2026, peticion del usuario).
 * Desde el 18/12/2026 la EXP de una cancion son **sus segundos de duracion** (peticion del usuario): la medida al jugarla
 * (PlayState la apunta al empezar), si no la de data/freeplay.json, y si no `defaultXP`. Un `xp` en overworld_songs.json
 * ya no se usa.
 */
class SongRewards
{
	static var file:Dynamic = null;
	static var freeplay:Dynamic = null;

	/** La duracion (ms) de cada cancion jugada en esta sesion, por nombre de carpeta: la apunta PlayState.startSong. */
	public static var lengths:Map<String, Float> = new Map<String, Float>();

	/** Los segundos de una cancion: los medidos al jugarla o los de data/freeplay.json ("songs.<id>.length"); -1 si no se sabe. */
	public static function seconds(song:String):Int
	{
		if (song == null) return -1;
		var id:String = Paths.formatToSongPath(song);
		if (lengths.exists(id) && lengths.get(id) > 0) return Math.round(lengths.get(id) / 1000);
		if (freeplay == null)
		{
			try { freeplay = haxe.Json.parse(Paths.getTextFromFile('data/freeplay.json')); }
			catch (e:Dynamic) {}
			if (freeplay == null) freeplay = {};
		}
		var info:Dynamic = freeplay.songs != null ? Reflect.field(freeplay.songs, id) : null;
		return info != null && info.length != null ? Std.int(info.length) : -1;
	}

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

	/** La EXP de superarla por primera vez: sus segundos de duracion. */
	public static function firstXP(song:String):Int
	{
		var secs:Int = seconds(song);
		if (secs > 0) return secs;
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
