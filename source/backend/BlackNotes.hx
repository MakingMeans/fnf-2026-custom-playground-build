package backend;

import states.OverworldState;

/**
 * Las flechas negras que se anaden a una cancion sin tocar su chart (25/12/2026, docs/specs/souls.md): `data/black_notes.json` (tools/black_notes.py).
 * Solo jugando SOUL, en las seis de las almas. Las de W3X, que las llevaban siempre en el mapa, se quitaron el 30/12/2026 (el usuario). En Freeplay, ninguna.
 * Aqui se cuentan tambien las que se fallan: de eso depende que el alma conteste.
 */
class BlackNotes
{
	/** Las que se pueden fallar y que el alma siga oyendote. */
	public static inline final LIMIT:Int = 5;

	/** Las falladas en esta cancion. */
	public static var missed:Int = 0;

	static var data:Dynamic = null;

	static function entry(song:String):Array<Array<Float>>
	{
		if (data == null)
		{
			try
			{
				data = haxe.Json.parse(Paths.getTextFromFile('data/black_notes.json'));
			}
			catch (e:Dynamic)
			{
				trace('data/black_notes.json: $e');
				data = {};
			}
		}
		return Reflect.field(data, Paths.formatToSongPath(song));
	}

	/** Cuantas tiene esa cancion jugando SOUL. */
	public static function count(song:String):Int
	{
		var found = entry(song);
		return found == null ? 0 : found.length;
	}

	/** Las de la cancion que empieza, como notas de un chart: [ms, carril, largo, tipo]. PlayState las mete con las demas. */
	public static function forSong(song:String):Array<Dynamic>
	{
		missed = 0;
		var found = entry(song);
		if (found == null) return [];
		var here:Bool = OverworldState.fromOverworld && OverworldState.playingSoul != null;
		#if debug if (Sys.args().contains('-black-notes')) here = true; #end
		#if debug if (Sys.args().contains('-soul-lost')) missed = LIMIT + 1; #end // para ver la voz que se corta
		if (!here) return [];
		return [for (note in found) ([note[0], Std.int(note[1]), 0, objects.Note.BLACK_NOTE] : Array<Dynamic>)];
	}

	/** Si, con las falladas hasta ahora, el alma sigue ahi. */
	public static inline function connected():Bool
		return missed <= LIMIT;
}
