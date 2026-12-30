package backend;

import states.OverworldState;

/** Una frase del teatro; `who`, 'raymond' o 'marisad'. */
typedef ShowLine =
{
	var who:String;
	var text:String;
	var tone:String;
	/** La postura que pone quien habla. */
	var pose:String;
}

/**
 * El encuentro con MariSAD y Raymond en W14, entre Ballistic y Mesmerizer (28/12/2026, pedido por el usuario; docs/PLAN_DIBUJO_MARISAD.md): lo que no se ve. Un evento del
 * mapa (`objects/events/MariSurprise`) mete a BF en una capsula y `states/DrawingShowState` le hace acabar los 38 dibujos de la mecanica.
 *
 * El contador empieza en el star power del jugador y cada dibujo por debajo del 90 % quita lo de su tramo (`tiers`: de 10 a 40). **Es solo del desafio**: las estrellas de verdad no se tocan, se gane, se pierda o se
 * salga. Sin cartas, objetos ni maldiciones, y sin premio. A cero sale el final de Star Gamble (`ending4`) y BF vuelve a Ballistic, con el camino por pasar; al ganar, a
 * Mesmerizer, y no se repite (`mapEvents`). `showTries`, las veces que ha empezado: cambia lo que le dicen.
 *
 * Los tiempos y el orden, en `data/drawing_show.json`; lo que dicen, en `data/raymond/drawing.json` (`dialogos.bat`).
 */
class DrawingShow
{
	/** Como se apunta en `mapEvents` al ganarlo. */
	public static inline final EVENT:String = 'w14-show';
	public static inline final WORLD:String = 'world14';
	/** Ballistic y Mesmerizer. */
	public static inline final FROM:String = 'w14-6';
	public static inline final TO:String = 'w14-7';

	static var texts:Dynamic = null;

	/** Las veces que ha empezado ya. */
	public static function tries():Int
	{
		#if debug
		var at:Int = Sys.args().indexOf('-show-tries');
		if (at > -1) return Std.parseInt(Sys.args()[at + 1]);
		#end
		var value:Null<Int> = FlxG.save.data.showTries;
		return value == null ? 0 : value;
	}

	/** Empieza otra vez. */
	public static function count()
	{
		FlxG.save.data.showTries = tries() + 1;
		FlxG.save.flush();
	}

	/** Con cuantas estrellas se empieza: las suyas. */
	public static function stars():Int
	{
		#if debug
		var at:Int = Sys.args().indexOf('-show-stars');
		if (at > -1) return Std.parseInt(Sys.args()[at + 1]);
		if (Main.isTestRun() && OverworldData.starPower() < 1) return 256;
		#end
		return Std.int(Math.max(1, OverworldData.starPower()));
	}

	/** Lo que dicen ahi. */
	public static function lines(key:String):Array<ShowLine>
	{
		if (texts == null) texts = haxe.Json.parse(Paths.getTextFromFile('data/raymond/drawing.json'));
		var found:Null<Array<Array<String>>> = Reflect.field(texts, key);
		var all:Array<Array<String>> = found ?? [];
		return [for (one in all) {who: one[0], text: Raymond.fill(one[2].replace('{AGAIN}', '${tries() + 1}')), tone: one[3] ?? '', pose: one[4] ?? ''}];
	}

	/** De vuelta en el mapa, en Ballistic, como si no hubiera andado ese camino. */
	public static function back()
		OverworldState.putAt(WORLD, FROM);

	/** Ganado: el camino queda libre y BF, al otro lado. */
	public static function won()
	{
		MapEvents.add(EVENT);
		OverworldState.putAt(WORLD, TO);
	}
}
