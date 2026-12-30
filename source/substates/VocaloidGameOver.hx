package substates;

#if hxvlc
import hxvlc.flixel.FlxVideoSprite;
#end
#if sys
import sys.FileSystem;
#end

/**
 * El game over de las canciones de Vocaloid: un video meme de Miku o de Teto en bucle, con su propio sonido, en vez del golpe, la musica y el
 * «retry» de siempre (el usuario, 24/12/2026; docs/specs/songs.md, «Game over de Vocaloid»).
 *
 * Sale uno al azar de assets/videos/vocaloid-gameover/, sin repetir el anterior: `miku_*.mp4` en las suyas, `teto_*.mp4` en las que canta sobre
 * todo Teto y `both_*.mp4` en todas. La carpeta se lee al morir, asi que un video nuevo entra sin tocar nada mas. Sin videos, el game over normal.
 *
 * Los vistos se guardan (`FlxG.save.data.vocaloidDeaths`): con todos los de Miku, un logro, y con todos los de Teto, otro.
 */
class VocaloidGameOver extends GameOverCustom
{
	static inline final FOLDER:String = 'vocaloid-gameover';
	/** Las que canta sobre todo Teto: `TETO_SONGS` de tools/ports/vocaloid.py, Yararara y Ochame Kinou. */
	static final TETO:Array<String> = ['teto-the-31st', 'spoken-for', 'tetoris', 'hito-mania', 'medicine', 'birdbrain', 'machine-love',
		'toxic-gossip-train', 'im-talking-to-you', 'rot-for-clout', 'execution-clap', 'override', 'yararara', 'ochame-kinou'];
	/** Las de Vocaloid que no son del escenario de video del pack: las dos del concierto, las de Project Funkin, Ghost Train, Ochame Kinou y Happy Ending. */
	static final OTHERS:Array<String> = ['laughing-fit', 'ievan-polkka-bf-mix', 'future-sound', 'fantasy-girl-01', 'ghost-train', 'yararara',
		'ochame-kinou', 'happy-ending'];
	/** Las que cantan Miku y Teto a la vez: videos de las dos. */
	static final BOTH:Array<String> = ['ghost-train', 'happy-ending'];
	/** Lo que tarda en irse el video al reintentar. */
	static inline final FADE:Float = 0.35;

	static var last:String = null;

	var name:String;
	#if VIDEOS_ALLOWED
	var video:FlxVideoSprite;
	#end

	public function new(name:String)
	{
		super();
		this.name = name;
	}

	/** El de la cancion que se esta jugando, o null si no es de Vocaloid o no hay ningun video. */
	public static function find():VocaloidGameOver
	{
		#if (VIDEOS_ALLOWED && sys)
		var song:String = Paths.formatToSongPath(PlayState.SONG.song);
		if (PlayState.SONG.stage != 'vocaloid-video' && !OTHERS.contains(song)) return null;
		var singers:Array<String> = BOTH.contains(song) ? ['miku_', 'teto_', 'both_'] : [TETO.contains(song) ? 'teto_' : 'miku_', 'both_'];
		var names:Array<String> = [for (who in singers) for (name in list(who)) name];
		#if debug
		// -deathvideo <nombre>: ese, para las capturas
		var at:Int = Sys.args().indexOf('-deathvideo');
		if (at > -1 && at + 1 < Sys.args().length) return new VocaloidGameOver(Sys.args()[at + 1]);
		#end
		if (names.length > 1) names.remove(last);
		if (names.length < 1) return null;
		return new VocaloidGameOver(last = FlxG.random.getObject(names));
		#else
		return null;
		#end
	}

	/** Los de ese prefijo que hay en la carpeta, sin la extension. */
	public static function list(who:String):Array<String>
	{
		#if (VIDEOS_ALLOWED && sys)
		var folder:String = Paths.video('$FOLDER/x');
		folder = folder.substr(0, folder.lastIndexOf('/'));
		if (FileSystem.exists(folder))
			return [for (file in FileSystem.readDirectory(folder)) if (file.startsWith(who) && file.endsWith('.mp4')) file.substr(0, file.length - 4)];
		#end
		return [];
	}

	/** Lo apunta como visto y, con todos los de Miku o todos los de Teto, da su logro. */
	static function markSeen(name:String)
	{
		var seen:Array<String> = FlxG.save.data.vocaloidDeaths == null ? [] : FlxG.save.data.vocaloidDeaths;
		#if debug
		// -deathseen: como si ya se hubieran visto todos los demas (el logro salta con este)
		if (Sys.args().contains('-deathseen')) seen = list('').filter(video -> video != name);
		#end
		if (seen.contains(name)) return;
		seen.push(name);
		FlxG.save.data.vocaloidDeaths = seen;
		FlxG.save.flush();
		#if ACHIEVEMENTS_ALLOWED
		for (who in ['miku', 'teto'])
			if (name.startsWith(who + '_')) Achievements.setScore('vocaloid_$who', list(who + '_').filter(video -> seen.contains(video)).length);
		#end
	}

	override function create()
	{
		markSeen(name);
		autoLoop = false;
		endFadeDelay = FADE;
		endFadeTime = 0.2;
		sub.boyfriend.visible = false;
		#if VIDEOS_ALLOWED
		video = new FlxVideoSprite();
		video.antialiasing = ClientPrefs.data.antialiasing;
		video.cameras = [PlayState.instance.camOther];
		video.scrollFactor.set();
		video.bitmap.onFormatSetup.add(function()
		{
			if (video == null) return;
			video.setGraphicSize(FlxG.width);
			video.updateHitbox();
			video.screenCenter();
		});
		sub.add(video);
		if (video.load(Paths.video('$FOLDER/$name'), ['input-repeat=65535'])) video.play();
		#end
	}

	override function confirm()
	{
		#if VIDEOS_ALLOWED
		video.pause(); // el sonido se corta ya; la imagen se apaga
		FlxTween.tween(video, {alpha: 0}, FADE);
		#end
	}

	override function leave()
	{
		#if VIDEOS_ALLOWED
		video.stop();
		video.visible = false;
		#end
	}
}
