package backend;

import objects.Note;

/**
 * El efecto del Heart Locket (el usuario, 29/12/2026): jugar en 4 teclas las canciones de 5 y de 6. En el mapa se elige en el menu previo, como un remix
 * (`chosen`, PreSongSubState), y en Freeplay en la pantalla de las cartas (`Items.freeplayKey`). El chart no cambia:
 *  - Las que pasan a 6 a mitad (`data/six_keys.json`) ya tienen debajo su chart de 4: basta con no pasarlas (SongExtras.make).
 *  - Las notas de la tecla del medio pasan a ser una flecha mas (`extras`; el escenario deja de crear las suyas: SpaceNotes, VampStage), y las de los dos
 *    carriles de en medio de Rempalago van a uno de los cuatro (`swap`). En que carril, en `data/four_keys.json` (tools/four_keys.py).
 * Las misiones de la tecla del medio ('space') no se pueden sacar asi: `PlayState.spaceMisses` se queda en -1. Las demas, igual.
 */
class FourKeys
{
	/** El tipo con el que entran en el chart; en cuanto estan creadas son notas normales con `center` en su extraData. */
	static inline final TYPE:String = 'Center Note';

	/** Lo elegido en el menu previo del mapa. */
	public static var chosen:Bool = false;
	/** La cancion que se esta jugando va en 4 teclas. */
	public static var on(default, null):Bool = false;

	static var lanes:Dynamic = null;
	static var six:Dynamic = null;

	static function load()
	{
		if (lanes != null) return;
		lanes = haxe.Json.parse(Paths.getTextFromFile('data/four_keys.json'));
		six = haxe.Json.parse(Paths.getTextFromFile('data/six_keys.json'));
	}

	/** Si es de 5 o de 6 teclas. */
	public static function available(song:String):Bool
	{
		if (song == null) return false;
		load();
		song = Paths.formatToSongPath(song);
		return Reflect.hasField(lanes, song) || Reflect.hasField(six, song);
	}

	/** El selector del menu previo sale: la cancion las tiene y Gaster ya ha reconocido el Heart Locket. */
	public static inline function offered(song:String):Bool
		return available(song) && Items.keyWorks('heart_locket');

	/** PlayState, al empezar. */
	public static function startSong(song:String, fromMap:Bool)
	{
		on = available(song) && (fromMap ? chosen && Items.keyWorks('heart_locket') : Cards.fromFreeplay && Items.freeplayKey('heart_locket'));
		#if debug if (Sys.args().contains('-4k')) on = available(song); #end
	}

	static function rows(song:String, kind:String):Array<Dynamic>
	{
		if (!on) return [];
		var entry:Dynamic = Reflect.field(lanes, Paths.formatToSongPath(song));
		var out:Dynamic = entry == null ? null : Reflect.field(entry, kind);
		return out == null ? [] : cast out;
	}

	/** Las notas de la tecla del medio, como las de una seccion del chart. */
	public static function extras(song:String):Array<Dynamic>
		return [for (row in rows(song, 'add')) if (row[1] >= 0) ([row[0], Std.int(row[1]), 0, TYPE] : Array<Dynamic>)];

	/** Una nota del chart de Rempalago: la misma, en su carril nuevo si es de los dos de en medio; null si no se pone. */
	public static function swap(song:String, note:Array<Dynamic>):Array<Dynamic>
	{
		if (!on || note[3] != states.stages.RempalagoStage.EXTRA_LANE) return note;
		for (row in rows(song, 'swap'))
			if (Math.abs(row[0] - note[0]) < 0.01 && Std.int(row[1]) == Std.int(note[1]))
				return Std.int(row[2]) < 0 ? null : [note[0], Std.int(row[2]), note[2], ''];
		return note;
	}

	/** Ya creadas: normales, pero PlayState avisa al escenario cuando se tocan (`centerHit`). */
	public static function tag(notes:Array<Note>)
	{
		if (!on) return;
		for (note in notes)
		{
			if (note.noteType != TYPE) continue;
			note.noteType = '';
			note.extraData.set('center', true);
		}
	}
}
