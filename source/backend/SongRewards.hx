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
 * La EXP de una cancion son **sus segundos de duracion** (18/12/2026, peticion del usuario) **por un multiplicador segun su
 * dificultad** (19/12/2026): de x0,5 con 1 a x1,5 con 10. Los segundos y la dificultad son los de data/freeplay.json; si no
 * esta alli, la duracion medida al jugarla (PlayState la apunta al empezar) y, sin ella, `defaultXP`. Un `xp` en
 * overworld_songs.json ya no se usa.
 */
class SongRewards
{
	static var file:Dynamic = null;
	static var freeplay:Dynamic = null;

	/** La duracion (ms) de cada cancion jugada en esta sesion, por nombre de carpeta: la apunta PlayState.startSong. */
	public static var lengths:Map<String, Float> = new Map<String, Float>();

	/** El multiplicador de cada dificultad, de 1 a 10 (5, la de en medio, la deja igual). */
	static final BY_DIFFICULTY:Array<Float> = [0.5, 0.625, 0.75, 0.875, 1, 1.1, 1.2, 1.3, 1.4, 1.5];

	/** Los datos de una cancion en data/freeplay.json (mod, difficulty, length, mechanics), o null. */
	public static function songInfo(song:String):Dynamic
	{
		if (song == null) return null;
		if (freeplay == null)
		{
			try { freeplay = haxe.Json.parse(Paths.getTextFromFile('data/freeplay.json')); }
			catch (e:Dynamic) {}
			if (freeplay == null) freeplay = {};
		}
		return freeplay.songs != null ? Reflect.field(freeplay.songs, Paths.formatToSongPath(song)) : null;
	}

	/** Los segundos de una cancion: los de data/freeplay.json o, si no esta, los medidos al jugarla; -1 si no se sabe. */
	public static function seconds(song:String):Int
	{
		var info:Dynamic = songInfo(song);
		if (info != null && info.length != null) return Std.int(info.length);
		var id:String = song == null ? '' : Paths.formatToSongPath(song);
		return lengths.exists(id) && lengths.get(id) > 0 ? Math.round(lengths.get(id) / 1000) : -1;
	}

	/** La dificultad de una cancion, de 1 a 10 (data/freeplay.json); -1 si no la tiene. */
	public static function difficulty(song:String):Int
	{
		var info:Dynamic = songInfo(song);
		return info != null && info.difficulty != null ? Std.int(FlxMath.bound(info.difficulty, 1, 10)) : -1;
	}

	static var names:Map<String, String> = null;

	/** El nombre de una cancion para el jugador, como en el Freeplay (el de las semanas). */
	public static function songName(song:String):String
	{
		if (names == null)
		{
			names = new Map<String, String>();
			WeekData.reloadWeekFiles(false);
			for (week in WeekData.weeksLoaded)
				for (entry in week.songs) names.set(Paths.formatToSongPath(entry[0]), entry[0]);
		}
		var id:String = Paths.formatToSongPath(song);
		return names.exists(id) ? names.get(id) : song;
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

	/** La EXP de superarla por primera vez: sus segundos por el multiplicador de su dificultad. */
	public static function firstXP(song:String):Int
	{
		var secs:Int = seconds(song);
		var level:Int = difficulty(song);
		if (secs > 0) return Math.round(secs * (level > 0 ? BY_DIFFICULTY[level - 1] : 1));
		return load().defaultXP != null ? Std.int(load().defaultXP) : 500;
	}

	/** Lo que da repetir una cancion ganada, en % de la primera vez: 20, o 40 desde que Spongephanes reconoce el Garfield's Plush (el usuario, 29/12/2026). */
	public static function repeatPercent():Float
	{
		var percent:Float = load().repeatPercent != null ? load().repeatPercent : 20;
		return Items.keyWorks('garfields_plush') ? percent * 2 : percent;
	}

	/** La EXP de volver a superarla. */
	public static function repeatXP(song:String):Int
		return Math.round(firstXP(song) * repeatPercent() / 100);

	public static function secrets(song:String):Array<SecretHint>
	{
		var data:Dynamic = entry(song);
		if (data == null || data.secrets == null) return [];
		var list:Array<Dynamic> = data.secrets;
		return [for (hint in list) {time: hint.time != null ? hint.time : 0, key: hint.key != null ? Std.string(hint.key) : ''}];
	}
}
