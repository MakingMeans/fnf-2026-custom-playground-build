package states.stages.objects;

import backend.InputFormatter;
import flixel.sound.FlxSound;
import flixel.sound.FlxSoundGroup;

/**
 * Quedarse dormido (Power Hour, W9; 23/12/2026, docs/PLAN_W4_EN_ADELANTE.md). De vez en cuando entra el sueno: la pantalla y el audio se apagan poco
 * a poco y hay que pulsar ESPACIO (el de esquivar) muchas veces hasta despertarse del todo. Dormirse del todo es perder la cancion.
 *  - `PlayState.gaugePeak`: lo mas oscuro que ha llegado, de 0 a 100 (mision 'gauge').
 *  - Carta o bloque cafe: despiertan solos a poco de empezar. Para la mision, limpio.
 *  - Cat Ears: suena un aviso medio segundo antes de cada sueno.
 *  - 1-Up, estrella y modo practica: si no se pierde, se despierta de golpe.
 *
 * El audio se baja con un grupo de sonido propio (musica y voces): los volumenes que toca PlayState en cada nota siguen siendo suyos. El grupo se
 * suelta al acabar, al morir y al salir, asi que nada se queda bajo despues; en la pausa la cancion no suena y al volver sigue como estaba.
 */
@:access(states.PlayState)
class Drowsiness
{
	/** Lo que baja una pulsacion (de 100). */
	static inline final PRESS:Float = 6.5;
	/** Lo que sube por segundo en el primer sueno, y lo que se le suma en cada uno de los siguientes. */
	static inline final RATE:Float = 11;
	static inline final RATE_MORE:Float = 0.45;
	/** A partir de aqui actuan la carta y el bloque cafe. */
	static inline final CARD_AT:Float = 16;
	/** Los primeros suenos dicen con letras lo que hay que pulsar. */
	static inline final TEACH:Int = 3;

	/** Lo dormido que esta, de 0 a 100. */
	public var level(default, null):Float = 0;

	var play:PlayState;
	var starts:Array<Float>;
	var next:Int = 0;
	var asleep:Bool = false;
	var active:Bool = false;
	var warned:Int = -1;
	var tunnel:FlxSprite;
	var veil:FlxSprite;
	var eye:FlxSprite;
	var help:FlxText;
	/** El ojo se abre y se cierra como un parpado; la luz y el sonido vuelven de golpe a proposito. */
	var eyeOn:Bool = false;
	var eyeShown:Float = 0;
	var teaching:Bool = false;
	var group:FlxSoundGroup;
	var punch:Float = 0;
	var time:Float = 0;
	/** Pruebas con el bot: pulsa solo; con `-spacemiss`, no. */
	var botPress:Float = 0;
	static var sleepTest:Bool = Sys.args().contains('-spacemiss');

	/** `starts`: cuando empieza cada sueno, en ms de cancion y en orden. */
	public function new(play:PlayState, starts:Array<Float>)
	{
		this.play = play;
		this.starts = starts;
		play.gaugePeak = 0;
		group = new FlxSoundGroup(1);
		for (sound in ['w9/yawn', 'mech/wake']) Paths.sound(sound);

		tunnel = overlay(new FlxSprite().loadGraphic(Paths.image('w9/sleep')));
		tunnel.antialiasing = true;
		veil = overlay(new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK));

		eye = new FlxSprite().loadGraphic(Paths.image('w9/eye'), true, 150, 96);
		eye.animation.add('lids', [0, 1, 2, 3, 4], 0, false);
		eye.animation.play('lids');
		eye.antialiasing = ClientPrefs.data.antialiasing;
		eye.cameras = [play.camOther];
		eye.scrollFactor.set();
		eye.screenCenter(X);
		eye.y = 262;
		eye.visible = false;
		play.add(eye);

		help = new FlxText(0, 0, 0, backend.GameLines.at('song_prompts', 3, ['KEY' => InputFormatter.actionName('dodge').toUpperCase()]), 34);
		help.setFormat(Paths.font('vcr.ttf'), 34, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		help.borderSize = 3;
		help.cameras = [play.camOther];
		help.scrollFactor.set();
		help.screenCenter(X);
		help.y = 372;
		help.visible = false;
		play.add(help);
	}

	function overlay(spr:FlxSprite):FlxSprite
	{
		spr.setGraphicSize(FlxG.width, FlxG.height);
		spr.updateHitbox();
		spr.screenCenter();
		spr.scrollFactor.set();
		spr.cameras = [play.camOther];
		spr.alpha = 0;
		play.add(spr);
		return spr;
	}

	public function update(elapsed:Float)
	{
		if (play.paused) return;
		if (eyeOn || eyeShown > 0)
		{
			eyeShown = objects.SoftShow.step(eyeShown, eyeOn, elapsed, 0.2);
			lid();
		}
		if (play.isDead || play.endingSong)
		{
			if (active) wake(false);
			return;
		}
		var pos:Float = Conductor.songPosition;
		if (asleep)
		{
			// ha dado 100 y sigue vivo: lo ha salvado un 1-Up o la estrella, o es modo practica
			wake(true);
			return;
		}
		if (!active)
		{
			while (next < starts.length && pos > starts[next] + 2500) next++; // empezar a mitad de cancion
			if (next >= starts.length) return;
			if (warned < next && pos >= starts[next] - play.warnAhead() * 1000)
			{
				warned = next;
				play.earsCue();
			}
			if (pos < starts[next]) return;
			start();
		}

		time += elapsed;
		punch = Math.max(0, punch - elapsed * 7);
		level += (RATE + RATE_MORE * next) * (1 - backend.Items.windReserve() / 100) * elapsed * play.playbackRate; // Wind-up Key: entra un 25 % mas despacio
		if (pressed(elapsed))
		{
			level -= PRESS;
			punch = 1;
		}
		if (level >= CARD_AT && play.autoDodge())
		{
			wake(true);
			return;
		}
		if (level <= 0)
		{
			wake(true);
			return;
		}
		level = Math.min(level, 100);
		play.trackGauge(level);
		paint();
		if (level < 100) return;
		asleep = true;
		if (!play.practiceMode) play.health = 0;
	}

	function pressed(elapsed:Float):Bool
	{
		if (play.autoMechanics)
		{
			if (sleepTest) return false;
			botPress += elapsed * 6;
			if (level < 24 && !eyeRub || botPress < 1) return false;
			eyeRub = true;
			botPress = 0;
			return true;
		}
		return Controls.instance.justPressed('dodge') && !play.lockAte;
	}

	/** El bot ya ha empezado a pulsar en este sueno. */
	var eyeRub:Bool = false;

	function start()
	{
		active = true;
		eyeRub = false;
		level = 4;
		botPress = 0;
		if (FlxG.sound.music != null) group.add(FlxG.sound.music);
		for (voice in [play.vocals, play.opponentVocals]) if (voice != null) group.add(voice);
		FlxG.sound.play(Paths.sound('w9/yawn'), 0.8);
		eyeOn = true;
		teaching = next < TEACH;
		paint();
	}

	/** Se acaba el sueno: la luz y el sonido vuelven de golpe. */
	function wake(sound:Bool)
	{
		active = asleep = false;
		next++;
		level = 0;
		setVolume(1);
		eyeOn = false;
		tunnel.alpha = veil.alpha = 0;
		if (sound) FlxG.sound.play(Paths.sound('mech/wake'), 0.7);
	}

	/** Un 1-Up lo ha salvado: despierto. */
	public function revive()
		if (active) wake(true);

	function paint()
	{
		var k:Float = level / 100;
		tunnel.alpha = Math.min(1, k * 1.7);
		veil.alpha = Math.pow(k, 1.6);
		setVolume(Math.pow(1 - k, 1.3));
		eye.animation.curAnim.curFrame = Std.int(Math.min(4, k * 5));
		var size:Float = 1 + punch * 0.18 + Math.sin(time * 3) * 0.02;
		eye.scale.set(size, size);
		lid();
	}

	function lid()
	{
		eye.visible = eyeShown > 0;
		eye.scale.y = eye.scale.x * FlxEase.quadOut(eyeShown);
		help.visible = teaching && eyeShown > 0;
		help.alpha = eyeShown * (0.75 + 0.25 * Math.sin(time * 12));
	}

	/** Un sonido destruido (al salir de la cancion) sigue en la lista del grupo y tocar su volumen rompe: fuera antes. */
	function setVolume(value:Float)
	{
		for (sound in group.sounds.copy()) if (!sound.exists) group.sounds.remove(sound);
		group.volume = value;
	}

	/** Deja la musica y las voces como estaban. Lo llama el escenario al acabar la cancion, al morir y al destruirse. */
	public function release()
	{
		#if debug
		var before:Float = group.volume;
		#end
		setVolume(1);
		for (sound in group.sounds.copy()) sound.group = sound == FlxG.sound.music ? FlxG.sound.defaultMusicGroup : null;
		#if debug
		trace('Drowsiness: audio suelto, de $before a ${group.volume}; la musica, en ${FlxG.sound.music != null && FlxG.sound.music.group != null ? FlxG.sound.music.group.volume : -1}');
		#end
	}
}
