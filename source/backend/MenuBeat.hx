package backend;

/**
 * El compas de freakyMenu, la musica de la portada y los menus (medido nota a nota): 154 golpes por minuto desde el milisegundo 0. El
 * golpe 1 abre la primera frase tras dos y pico de entrada (1,169 s); cada frase son 12 golpes (4,675 s), con cambio de acorde en el 1,
 * el 4, el 7 y el 10.
 */
class MenuBeat
{
	public static inline var BEAT:Float = 60000 / 154;
	public static inline var PHRASE:Int = 12;
	static inline var BAR:Int = 3;

	/** El golpe de freakyMenu que suena en el milisegundo `ms`, con el retraso de audio que el jugador puso en las opciones. */
	public static function at(ms:Float):Float
		return (ms - ClientPrefs.data.noteOffset) / BEAT - 2;

	/** 1 al empezar cada compas (3 golpes) y cae hasta 0. Solo va a ritmo con freakyMenu. */
	public static function pulse():Float
	{
		if (FlxG.sound.music == null) return 0;
		var beat:Float = at(FlxG.sound.music.time) - 1;
		return beat < 0 ? 0 : Math.pow(1 - (beat / BAR) % 1, 3);
	}
}
