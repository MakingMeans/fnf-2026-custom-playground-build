package states;

import backend.Highscore;
import backend.Song;
import backend.WeekData;

/**
 * Arranque directo a una cancion: `FNF2026Playground.exe -song <cancion>`.
 * La prepara como lo hace Freeplay (su semana, la dificultad del juego, el chart) y abre PlayState;
 * al acabar se vuelve a Freeplay. Sirve para probar una cancion sin pasar por menus ni por el mapa.
 */
class QuickSongState extends MusicBeatState
{
	/** `-star-gamble <estrellas>`: Star Gamble como en la historia de W12, con esas estrellas (menos de 0: no). */
	public static var gambleStars:Int = -1;

	var song:String;

	public function new(song:String)
	{
		super();
		this.song = Paths.formatToSongPath(song);
	}

	override function create()
	{
		super.create();

		if (gambleStars >= 0)
		{
			FlxTransitionableState.skipNextTransIn = true;
			backend.StarGamble.begin(gambleStars);
			gambleStars = -1;
			return;
		}

		if (!prepare(song))
		{
			FlxTransitionableState.skipNextTransIn = true;
			MusicBeatState.switchState(new MainMenuState());
			return;
		}

		#if debug
		// -level <mundo::nodo>: la cancion, como si se entrara a ese nodo del mapa (estrellas, la que va detras y la vuelta al mapa)
		var at:Int = Sys.args().indexOf('-level');
		if (at > -1)
		{
			var where:Array<String> = Sys.args()[at + 1].split('::');
			OverworldState.curWorld = where[0];
			var node = backend.OverworldData.findNode(backend.OverworldData.loadCached(where[0]), where[1]);
			var error:String = node == null ? 'no existe' : OverworldState.prepareSong(node);
			if (error != null) trace('-level ${Sys.args()[at + 1]}: $error');
		}
		#end

		FlxTransitionableState.skipNextTransIn = true;
		LoadingState.loadAndSwitchState(new PlayState());
	}

	/** Deja lista una cancion en la dificultad del juego (tambien lo usa Raymond para Killbind). false: no se pudo cargar. */
	public static function prepare(song:String):Bool
	{
		// la semana de la cancion: su carpeta (si viene de un mod) y su posicion para PlayState
		WeekData.reloadWeekFiles(false);
		for (i in 0...WeekData.weeksList.length)
		{
			var week:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			var songs:Array<Dynamic> = week.songs;
			if (!Lambda.exists(songs, entry -> Paths.formatToSongPath(entry[0]) == song)) continue;

			PlayState.storyWeek = i;
			WeekData.setDirectoryFromWeek(week);
			break;
		}
		Difficulty.resetList();

		try
		{
			Song.loadFromJson(Highscore.formatSong(song, 0), song);
		}
		catch (e:haxe.Exception)
		{
			trace('No se pudo cargar la cancion "$song": ${e.message}');
			return false;
		}

		PlayState.isStoryMode = false;
		PlayState.storyDifficulty = 0;

		// PlayState (y sus scripts) dan por hecho que ya existe FlxG.sound.music, que normalmente
		// crea la musica de los menus; entrando directo hay que crearla (parada)
		if (FlxG.sound.music == null)
		{
			FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
			FlxG.sound.music.stop();
		}

		LoadingState.prepareToSong();
		return true;
	}
}
