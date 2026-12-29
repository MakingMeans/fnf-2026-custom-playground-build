package backend;

import backend.OverworldData;

/**
 * El secreto de los nodos con dos canciones seguidas (`nextSong`: Fate y Gotta Go, en W13; el usuario, 28/12/2026): hasta llegar una vez a la segunda,
 * el juego entero ensena solo la primera (nombre, duracion, dificultad, EXP, mecanicas y misiones). Se descubre al salir el cuadro de Raymond, aunque despues se
 * cierre el juego, y ella se acuerda de como acabo la ultima vez. Ver docs/specs/pre-song-menu.md.
 */
class SecondSong
{
	/** Hasta donde se llego la ultima vez, por nodo (la clave es su segunda cancion): ha salido el cuadro ('box'), ha empezado la segunda ('playing') o se ha ganado ('won'). */
	static function marks():Dynamic
	{
		if (FlxG.save.data.secondSongs == null) FlxG.save.data.secondSongs = {};
		return FlxG.save.data.secondSongs;
	}

	public static inline function has(node:OverworldNodeFile):Bool
		return node != null && node.nextSong != null && node.nextSong.length > 0;

	/** El mundo de un nodo con dos canciones: solo se sabe por su cancion, que no se repite en el mapa. */
	static inline function keyOf(node:OverworldNodeFile):String
		return Paths.formatToSongPath(node.nextSong);

	/** Si ya se sabe que detras va otra. */
	public static function known(node:OverworldNodeFile):Bool
		return has(node) && (Reflect.field(marks(), keyOf(node)) != null || OverworldData.gaveXP(node.nextSong));

	public static function mark(node:OverworldNodeFile, how:String)
	{
		if (!has(node)) return;
		Reflect.setField(marks(), keyOf(node), how);
		FlxG.save.flush();
	}

	/** Lo que dice Raymond al descubrirla: la primera vez, entera; despues, segun como acabo la ultima. */
	public static function scene(node:OverworldNodeFile):String
	{
		return switch (has(node) ? Reflect.field(marks(), keyOf(node)) : null)
		{
			case 'box': 'fate_closed';
			case 'playing': 'fate_lost';
			case 'won': 'fate_won';
			default: OverworldData.gaveXP(node == null ? '' : node.nextSong) ? 'fate_won' : 'fate_first'; // las partidas de antes del 28/12 no tienen marca
		}
	}

	/** Las canciones del nodo que ya se conocen. */
	public static function songs(node:OverworldNodeFile):Array<String>
		return known(node) ? OverworldData.songsOf(node) : [node.song];

	/** El nombre del nodo para el jugador: con el secreto sin descubrir, el de su primera cancion. */
	public static function nameOf(node:OverworldNodeFile):String
		return has(node) && !known(node) ? SongRewards.songName(node.song) : node.name;

	/** Lo que se lee de una mision: `before`, mientras no se sepa que hay dos. */
	public static function missionText(node:OverworldNodeFile, star:OverworldMission):String
		return star.before != null && !known(node) ? star.before : substates.PreSongSubState.describe(star);

	/** La dificultad de un nodo, de 1 a 10 (-1, no la tiene): la de su cancion o `together`, si lo lleva (con dos canciones, sabiendo ya que son dos). */
	public static function difficulty(node:OverworldNodeFile):Int
	{
		if (node.together != null && (!has(node) || known(node))) return node.together;
		var level:Int = -1;
		for (song in songs(node)) level = Std.int(Math.max(level, SongRewards.difficulty(song)));
		return level;
	}
}
