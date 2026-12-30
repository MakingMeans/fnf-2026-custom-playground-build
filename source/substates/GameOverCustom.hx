package substates;

/**
 * Game over propio de un escenario. El escenario lo pone en `GameOverSubstate.custom` al crearse
 * (`resetVariables()` lo quita en cada canción) y GameOverSubstate llama a estas funciones.
 * Por defecto no cambian nada del game over de Psych.
 */
class GameOverCustom
{
	public var sub:GameOverSubstate;

	/** false = la clase base no pasa sola de 'firstDeath' a 'deathLoop': lo hace esta clase con `sub.startDeathLoop()`. */
	public var autoLoop:Bool = true;
	/** Tras confirmar: segundos hasta el fundido a negro y duración del fundido. */
	public var endFadeDelay:Float = 0.7;
	public var endFadeTime:Float = 2;
	/**
	 * true = al confirmar, la musica del game over sigue sonando y es esta clase quien la corta y pone la final con `sub.playEnd()`
	 * (en Sonic.exe, cuando acaba la animacion de confirmar y salta el destello rojo).
	 */
	public var lateEnd:Bool = false;
	/**
	 * true = con un atlas de Animate, la animacion no acaba hasta que se ha visto entero su ultimo fotograma (`sub.animationOver()`), como en el mod de
	 * Sonic.exe. La libreria de aqui la da por acabada nada mas llegar a el: en Too Slow no se veian las manos cerrarse antes del destello.
	 */
	public var wholeLastFrame:Bool = false;
	/** true = si quien muere es la calavera de Mario's Madness, con su musica y su cuchillo, como en las canciones sin game over propio. */
	public var skullSounds:Bool = false;

	public function new() {}

	/** Ya existen el personaje, la cámara y la música (sin empezar). */
	public function create():Void {}
	public function update(elapsed:Float):Void {}
	/** false = todavía no se puede reintentar. */
	public function canConfirm():Bool return true;
	/** Se va a reintentar (antes de la animación de confirmar y del fundido). */
	public function confirm():Void {}
	/** Se sale del game over al menú o al mapa (BACK o `sub.exitToMenu()`). */
	public function leave():Void {}
}
