package objects.platform;

import flixel.sound.FlxSound;

/**
 * Los sonidos de los niveles de plataformas (docs/specs/platforming.md). Salto, muelle, puerta, caida y lo que ya sonaba son los de siempre (tools/build_platform_art.py);
 * de Celeste (tools/build_platform_celeste.py), lo que antes no sonaba: los pasos y las caidas segun lo que se pisa, las piezas nuevas y el ambiente de cada nivel.
 */
class PlatformSounds
{
	/** Tema del nivel -> lo que se pisa en su tierra y su ambiente. */
	static final THEMES:Map<String, Array<String>> = [
		'w1' => ['grass', 'amb_night'], 'w2' => ['dirt', 'amb_lake'], 'w4' => ['molten', 'amb_hot'], 'w5' => ['brick', 'amb_dark'], 'w8' => ['soft', 'amb_wind'],
		'w9' => ['stone', 'amb_drips'], 'w10' => ['wet', 'amb_swamp'], 'wl' => ['moon', 'amb_void'], 'uprising' => ['brick', 'amb_castle'],
		'cataclysm' => ['molten', 'amb_hot'], 'chaos' => ['grass', 'amb_gale'], 'hakurei' => ['wood', 'amb_shrine']];
	static final PLANKS:Map<String, String> = ['wood' => 'wood', 'grey' => 'metal', 'mush' => 'soft'];
	static inline final AMBIENCE:Float = 0.32;

	/** Lo que se pisa en tierra firme y en las tablas de este nivel. */
	public final ground:String;
	public final plank:String;

	final air:String;
	var ambience:FlxSound;
	var rub:FlxSound;

	public function new(theme:String, plankStyle:String)
	{
		var set:Array<String> = THEMES.exists(theme) ? THEMES.get(theme) : THEMES.get('w1');
		ground = set[0];
		air = set[1];
		plank = PLANKS.exists(plankStyle) ? PLANKS.get(plankStyle) : 'wood';
	}

	public static inline function play(name:String, volume:Float = 0.6):Void
		FlxG.sound.play(Paths.sound('platform/$name'), volume);

	public function step(surface:String, volume:Float = 0.3)
		play('step_${surface}_${FlxG.random.int(1, 4)}', volume);

	public function land(surface:String, hard:Bool)
		play('land_${surface}_${FlxG.random.int(1, 2)}', hard ? 0.75 : 0.4);

	public function start()
	{
		ambience = FlxG.sound.play(Paths.sound('platform/$air'), 0, true, null, false);
		ambience.fadeIn(1.5, 0, AMBIENCE);
	}

	/** El roce contra la pared, mientras resbala por ella. */
	public function rubbing(on:Bool)
	{
		if (on && rub == null) rub = FlxG.sound.play(Paths.sound('platform/wallslide'), 0.8, true, null, false);
		else if (!on && rub != null)
		{
			rub.stop();
			rub = null;
		}
	}

	/** Lo que se quiera oir bien (la escena, la puerta): el ambiente baja. */
	public function fade(to:Float, seconds:Float)
	{
		if (ambience != null) ambience.fadeIn(seconds, ambience.volume, to * AMBIENCE); // fadeIn ya corta el fundido que hubiera
	}

	public function stop()
	{
		rubbing(false);
		if (ambience == null) return;
		ambience.stop();
		ambience = null;
	}
}
