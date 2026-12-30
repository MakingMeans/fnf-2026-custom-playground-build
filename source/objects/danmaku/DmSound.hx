package objects.danmaku;

import flixel.FlxBasic;
import flixel.math.FlxMath;
import flixel.sound.FlxSound;
import lime.utils.Int16Array;
import lime.utils.UInt8Array;
import openfl.media.Sound;

/**
 * Los efectos del danmaku con las reglas de Touhou 11 (decision del usuario, 23/12/2026; `docs/ANALISIS_AUDIO_DANMAKU.md`): un canal por efecto, que vuelve a
 * empezar si se repite (nunca se suma consigo mismo), una vez por fotograma aunque lo pidan cincuenta balas, y repartido entre los altavoces segun donde pasa.
 * Los volumenes salen de la tabla de `th11.exe`, 5 dB mas bajos (nuestra musica va 5 dB por debajo de la suya; los que van repartidos suenan 3 dB menos en el centro).
 * Desde el 30/12/2026, todos 2 dB mas altos (`BOOST`; el usuario: «subir un poco el volumen, pero un poquito»).
 * Desde el 25/12/2026 **todos** son de Touhou 11 (pedido por el usuario): los que quedaban de Tales of Danmaku, cambiados con `tools/ports/touhou_sounds.py`.
 */
class DmSound extends FlxBasic
{
	/** Volumen de cada efecto con la musica a 1. Los que no estan aqui no son del combate (los de los menus). */
	static final GAIN:Map<String, Float> = [
		'shot' => 0.14, 'bullet' => 0.09, 'bullet_ring' => 0.063, 'bullet_small' => 0.05, 'graze' => 0.23, 'item' => 0.16, 'kill' => 0.14, 'damage' => 0.29,
		'boss_hit_low' => 0.45, 'death' => 0.23, 'boss_die' => 0.27, 'beam' => 0.18, 'beam_sweep' => 0.16, 'cannon_shot' => 0.14, 'sprout' => 0.22, 'seal_go' => 0.4,
		'turn' => 0.16, 'break' => 0.45, 'power' => 0.32, 'bomb' => 0.4, 'spark' => 0.63, 'spell' => 0.25, 'charge' => 0.56, 'capture' => 0.61, 'life' => 0.71,
		'bomb_item' => 0.6, 'shield' => 0.36, 'timeout' => 0.45, 'timeout2' => 0.57, 'talk' => 0.08
	];

	/** Los que suenan en un sitio del campo: van en mono, que es lo unico que OpenAL sabe repartir entre los altavoces. */
	static final PLACED:Array<String> = ['shot', 'bullet', 'bullet_ring', 'bullet_small', 'graze', 'item', 'kill', 'damage', 'boss_hit_low', 'death', 'boss_die', 'beam', 'beam_sweep',
		'cannon_shot', 'sprout', 'seal_go', 'turn', 'break'];

	/** Lo que suben todos por igual, sobre la tabla de arriba: 1,25 son 2 dB. */
	static inline final BOOST:Float = 1.25;

	/** En el borde del campo, unos 9 dB menos en el altavoz del otro lado. */
	static inline final MAX_PAN:Float = 0.3;
	/** Un sonido mono en el centro sale 3 dB mas bajo que el mismo en estereo. */
	static inline final MONO_GAIN:Float = 1.41;

	var fieldW:Float;
	var channels:Map<String, DmChannel> = [];
	var asked:Map<String, DmSoundCall> = [];

	public function new(fieldW:Float)
	{
		super();
		this.fieldW = fieldW;
		visible = false;
		for (name => gain in GAIN)
		{
			var file:Sound = Paths.sound('danmaku/' + name);
			if (file == null) continue;
			var mono:Bool = PLACED.contains(name) && toMono(file);
			var s:FlxSound = new FlxSound().loadEmbedded(file);
			FlxG.sound.list.add(s); // el volumen general, la pausa al perder el foco y soltarlo al cambiar de pantalla
			channels.set(name, {sound: s, gain: gain * BOOST * (mono ? MONO_GAIN : 1), mono: mono});
		}
		#if debug
		var bad:Array<String> = [for (n in PLACED) if (!channels.exists(n) || !channels.get(n).mono) n];
		trace('DmSound: ' + Lambda.count(channels) + ' efectos; sin repartir: ' + (bad.length == 0 ? 'ninguno' : bad.join(' ')) + '; el golpe dura ' + channels.get('death').sound.length + ' ms');
		#end
	}

	/** Pide un efecto; suena al empezar el fotograma siguiente. `x`: donde pasa, en el campo (sin el, en el centro). */
	public function play(name:String, ?x:Float, volume:Float = 1)
	{
		var at:Float = x == null ? 0 : FlxMath.bound(x / fieldW * 2 - 1, -1, 1);
		var c:DmSoundCall = asked.get(name);
		if (c == null)
		{
			asked.set(name, {pan: at, count: 1, volume: volume});
			return;
		}
		c.pan += at; // si lo piden varios a la vez, suena en medio de todos
		c.count++;
		c.volume = Math.max(c.volume, volume);
	}

	/** El canal de un efecto, para pausarlo o bajarlo. */
	public function get(name:String):FlxSound
	{
		var c:DmChannel = channels.get(name);
		return c == null ? null : c.sound;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		for (name => call in asked)
		{
			var c:DmChannel = channels.get(name);
			if (c == null || c.sound == null) continue;
			if (c.sound.fadeTween != null) c.sound.fadeTween.cancel();
			c.sound.pan = c.mono ? call.pan / call.count * MAX_PAN : 0;
			c.sound.volume = Math.min(1, c.gain * call.volume);
			c.sound.play(true);
		}
		asked.clear();
	}

	override function destroy()
	{
		super.destroy();
		channels.clear();
		asked.clear();
	}

	/** Junta los dos canales de un sonido de 16 bits que aun no ha sonado (el vorbis de nuestro ffmpeg solo sabe hacer estereo). */
	static function toMono(sound:Sound):Bool
	{
		@:privateAccess var b = sound.__buffer;
		if (b == null || b.data == null) return false;
		if (b.channels == 1) return true;
		@:privateAccess if (b.channels != 2 || b.bitsPerSample != 16 || b.__srcBuffer != null) return false;
		var frames:Int = b.data.length >> 2;
		var from:Int16Array = new Int16Array(b.data.buffer, b.data.byteOffset, frames * 2);
		var to:Int16Array = new Int16Array(frames);
		for (i in 0...frames) to[i] = (from[i * 2] + from[i * 2 + 1]) >> 1;
		b.data = new UInt8Array(to.buffer, 0, frames * 2);
		b.channels = 1;
		return true;
	}
}

typedef DmChannel = {sound:FlxSound, gain:Float, mono:Bool}
typedef DmSoundCall = {pan:Float, count:Int, volume:Float}
