package backend;

import flixel.sound.FlxSound;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;

/**
 * La musica del mapa (13/12/2026, peticion del usuario): al pasar de un mundo a otro, la que suena se va apagando y la
 * nueva entra poco a poco, sin corte. La que se va sale de `FlxG.sound.music` (ahi va la nueva) y se apaga sola aunque
 * por el camino se cambie de pantalla: por eso no usa un FlxTween, que se borra en cada cambio.
 */
class OverworldMusic
{
	/** Lo que tarda en apagarse la que se va y en entrar del todo la nueva (que empieza bajita). */
	static inline final OUT_TIME:Float = 0.9;
	static inline final IN_TIME:Float = 1.2;

	static var current:String = null;
	static var currentSound:openfl.media.Sound = null;
	static var leaving:Array<{sound:FlxSound, volume:Float, time:Float}> = [];

	/** Si lo que suena es de verdad esta musica: el menu, Freeplay o el menu de editores la cambian sin avisar. */
	static function isPlaying(music:String):Bool
	{
		var sound:FlxSound = FlxG.sound.music;
		return current == music && sound != null && sound.playing && currentSound != null && @:privateAccess sound._sound == currentSound;
	}

	/** Pone la musica de un mundo (la misma que ya suena, sigue). */
	public static function play(music:String)
	{
		if (music == null || music.length < 1) return;
		if (isPlaying(music))
		{
			if (FlxG.sound.music.fadeTween != null) FlxG.sound.music.fadeTween.cancel();
			FlxG.sound.music.volume = 1;
			return;
		}

		var old:FlxSound = FlxG.sound.music;
		if (old != null && old.playing && old.volume > 0.01)
		{
			if (old.fadeTween != null) old.fadeTween.cancel();
			FlxG.sound.music = null; // playMusic crea otra
			old.persist = true;
			FlxG.sound.list.add(old); // en la lista sigue el volumen general y se para al perder el foco
			leaving.push({sound: old, volume: old.volume, time: 0});
			if (leaving.length == 1) FlxG.signals.postUpdate.add(update);
		}

		FlxG.sound.playMusic(Paths.music(music), 0);
		var sound:FlxSound = FlxG.sound.music;
		sound.fadeTween = FlxTween.num(0, 1, IN_TIME, {ease: FlxEase.quadIn}, function(v:Float) sound.volume = v);
		current = music;
		currentSound = @:privateAccess sound._sound;
	}

	/** La que suena baja (o vuelve) a ese volumen en `time` segundos: debajo del terremoto de W2X, casi no se oye. */
	public static function duck(volume:Float, time:Float)
	{
		var sound:FlxSound = FlxG.sound.music;
		if (sound == null || !sound.playing) return;
		if (sound.fadeTween != null) sound.fadeTween.cancel();
		sound.fadeTween = FlxTween.num(sound.volume, volume, time, null, function(v:Float) sound.volume = v);
	}

	/** Se va a pasar a un mundo con la pantalla cerrandose: si su musica es otra, esta se apaga mientras tanto. */
	public static function leaveFor(music:String, time:Float)
	{
		if (music == null || music.length < 1 || music == current) return;
		if (FlxG.sound.music != null && FlxG.sound.music.playing) FlxG.sound.music.fadeOut(time, 0);
	}

	/** La proxima vez se empieza de cero (una cancion la ha parado). */
	public static function forget()
		current = null;

	static function update()
	{
		var i:Int = leaving.length;
		while (--i >= 0)
		{
			var entry = leaving[i];
			entry.time += FlxG.elapsed;
			var left:Float = 1 - entry.time / OUT_TIME;
			if (left > 0 && entry.sound.playing)
			{
				entry.sound.volume = entry.volume * left;
				continue;
			}
			leaving.splice(i, 1);
			FlxG.sound.list.remove(entry.sound, true);
			entry.sound.stop();
			entry.sound.destroy();
		}
		if (leaving.length < 1) FlxG.signals.postUpdate.remove(update);
	}

	#if debug
	/** Que suena y a que volumen (para -walk). */
	public static function describe():String
	{
		var text:String = FlxG.sound.music == null ? '-' : '$current ${Math.round(FlxG.sound.music.volume * 100)}%';
		for (entry in leaving) text += ', saliendo ${Math.round(entry.sound.volume * 100)}%';
		return text;
	}
	#end
}
