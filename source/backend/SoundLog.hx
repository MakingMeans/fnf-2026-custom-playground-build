package backend;

#if debug
import sys.io.File;
import sys.io.FileOutput;

/**
 * `-recsound <archivo>` (solo debug, 25/12/2026): apunta en cada fotograma lo que estaria sonando, con su archivo, por donde va, su volumen y su
 * velocidad. Con eso se le pone el sonido a un video grabado con `-mute`, sin que el juego suene (tools/video/mezclar.py).
 *
 * Lineas: `S <n> <archivo>` presenta un sonido; `<epoca en ms> <objeto> <n> <por donde va, ms> <volumen> <velocidad>` es una muestra.
 */
class SoundLog
{
	static var out:FileOutput;
	static var files:Map<String, Int> = [];
	static var count:Int = 0;
	static var objects:Array<FlxSound> = [];

	public static function start()
	{
		var at:Int = Sys.args().indexOf('-recsound');
		if (at < 0 || at + 1 >= Sys.args().length || out != null) return;
		open(Sys.args()[at + 1]);
	}

	static var listening:Bool = false;

	/** Empieza a apuntar en ese archivo (backend/BetaFilm, una por toma). */
	public static function open(path:String)
	{
		close();
		files = [];
		count = 0;
		objects = [];
		out = File.write(path, false);
		if (!listening) FlxG.signals.postUpdate.add(write);
		listening = true;
	}

	public static function close()
	{
		if (out != null) out.close();
		out = null;
	}

	static function write()
	{
		if (out == null) return;
		var now:Float = Sys.time() * 1000;
		if (FlxG.sound.music != null) sample(FlxG.sound.music, now);
		for (sound in FlxG.sound.list) if (sound != null && sound != FlxG.sound.music) sample(sound, now);
		out.flush();
	}

	@:access(flixel.sound.FlxSound)
	static function sample(sound:FlxSound, now:Float)
	{
		if (!sound.playing || sound._sound == null) return;
		var volume:Float = sound._volume * sound._volumeAdjust * (sound.group != null ? sound.group.volume : 1);
		if (volume <= 0.001) return;
		var file:String = null;
		for (path => cached in Paths.currentTrackedSounds) if (cached == sound._sound) file = path;
		if (file == null) return;
		if (!files.exists(file))
		{
			files.set(file, count++);
			out.writeString('S\t${files.get(file)}\t$file\n');
		}
		var id:Int = objects.indexOf(sound);
		if (id < 0) id = objects.push(sound) - 1;
		out.writeString('${Std.string(Math.fround(now))}\t$id\t${files.get(file)}\t${Math.round(sound.time)}\t${FlxMath.roundDecimal(volume, 3)}\t${sound.pitch}\n');
	}
}
#end
