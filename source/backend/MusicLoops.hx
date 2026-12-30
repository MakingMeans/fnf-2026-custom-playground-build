package backend;

import flixel.sound.FlxSound;
import openfl.media.Sound;

/**
 * Punto de bucle de las musicas que tienen intro (las de Touhou: el juego original vuelve ahi al acabar, no al principio).
 * Los puntos estan en `music/loops.json` ({"clave de musica": ms}, lo escribe tools/ports/touhou_music.py). Main lo
 * engancha a cada fotograma: busca la clave de la musica que suena por su Sound cacheado en Paths (al cambiar de Sound) y
 * le pone `loopTime`. Se mira cada fotograma porque flixel lo devuelve a 0 cada vez que carga un sonido, aunque sea el
 * mismo. Asi vale para todos los sitios que hacen playMusic (freakyMenu se pone desde una treintena) sin tocarlos.
 * `music/starts.json` es lo que se salta al empezar: el silencio que traen delante los temas de los mapas (tools/music_starts.py; el usuario, 30/12/2026).
 */
class MusicLoops
{
	static var loops:Map<String, Float>;
	// solo la ultima (guardar todas retendria en memoria el Inst de cada cancion jugada)
	static var lastSound:Sound;
	static var lastLoop:Float = 0;
	static var starts:Map<String, Float>;
	static var lastStart:Float = 0;
	static inline var START_SLACK:Float = 80;

	public static function init()
	{
		FlxG.signals.preUpdate.add(check);
	}

	static function load()
	{
		loops = read('loops');
		starts = read('starts');
	}

	static function read(name:String):Map<String, Float>
	{
		var out:Map<String, Float> = new Map<String, Float>();
		var text:String = Paths.getTextFromFile('music/$name.json');
		if (text == null || text.length < 1) return out;
		try
		{
			var data:Dynamic = haxe.Json.parse(text);
			for (key in Reflect.fields(data))
			{
				var ms:Float = Reflect.field(data, key);
				if (ms > 0) out.set(key, ms);
			}
		}
		catch (e:Dynamic)
			trace('music/$name.json: $e');
		return out;
	}

	static function check()
	{
		var music:FlxSound = FlxG.sound.music;
		if (music == null) return;
		var sound:Sound = @:privateAccess music._sound;
		if (sound == null) return;

		if (sound != lastSound)
		{
			lastSound = sound;
			lastStart = 0;
			lastLoop = loopOf(sound);
		}
		if (music.loopTime != lastLoop) music.loopTime = lastLoop;
		// con margen: si el audio dijera una posicion algo menor que la pedida, saltaria en cada fotograma y no sonaria
		if (lastStart > 0 && music.playing && music.time < lastStart - START_SLACK)
		{
			#if debug SelfShots.note('musica: de ${Math.round(music.time)} a $lastStart ms'); #end
			music.time = lastStart;
		}
	}

	static function loopOf(sound:Sound):Float
	{
		if (loops == null) load();
		for (file => cached in Paths.currentTrackedSounds)
		{
			if (cached != sound) continue;
			var path:String = file.split(String.fromCharCode(92)).join('/');
			var at:Int = path.lastIndexOf('music/');
			if (at < 0) return 0;
			var key:String = path.substring(at + 'music/'.length);
			var dot:Int = key.lastIndexOf('.');
			if (dot > -1) key = key.substring(0, dot);
			#if debug
			if (loops.exists(key)) trace('MusicLoops: $key vuelve a ${loops.get(key)} ms');
			#end
			if (starts.exists(key)) lastStart = starts.get(key);
			return loops.exists(key) ? loops.get(key) : 0;
		}
		return 0;
	}
}
