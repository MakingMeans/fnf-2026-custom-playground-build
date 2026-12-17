package backend;

/**
 * Las cartas del inventario en los escenarios con una vida propia contada en enteros (16/12/2026): los anillos de Prey,
 * las estrellas de Hakurei II y los corazones de SteamUnlocked. Cada escenario crea uno al empezar y pasa por aqui lo que
 * gana y lo que pierde (docs/specs/cards.md, "Vidas propias"):
 *  - `gain(n)`: carta verde, +5 % de lo ganado. Se acumula: de cada 20 ganadas, una mas.
 *  - `lose(n)`: carta roja, -5 % de lo perdido. Se acumula igual: de cada 20 perdidas, una no se pierde (y de un golpe
 *    que quita 40, se quedan 2).
 *  - `poison(n)`: dano de lo que en esa cancion hace de veneno (lo que hay que no tocar): con la carta azul, 0.
 *  - `savesLife()`: lo que va a pasar le deja sin vidas: con la carta cafe, la primera vez de la cancion no pasa nada
 *    (true = no quitar nada; ya ha sonado y se ha visto en el HUD de las cartas).
 * Cada vez que una carta actua sale en CardHud. Una vida que sea `play.health` (0 a 2) no necesita esto: la verde y la
 * roja ya van en `play.healthGain`/`healthLoss`, la azul en `play.drainHealth` y la cafe en `play.cardSavesLife`.
 */
class CardLife
{
	var gained:Float = 0;
	var spared:Float = 0;

	public function new() {}

	/** Lo que se gana de verdad al ganar `count` (carta verde). */
	public function gain(count:Int):Int
	{
		if (count <= 0 || !Cards.on('green')) return count;
		gained += count * (Cards.HEALTH_GAIN - 1);
		var extra:Int = Math.floor(gained + 0.0001);
		gained -= extra;
		if (extra > 0) used('green');
		return count + extra;
	}

	/** Lo que se pierde de verdad al perder `count` (carta roja). */
	public function lose(count:Int):Int
	{
		if (count <= 0 || !Cards.on('red')) return count;
		spared += count * (1 - Cards.HEALTH_LOSS);
		var kept:Int = Std.int(Math.min(count, Math.floor(spared + 0.0001)));
		spared -= kept;
		if (kept > 0) used('red');
		return count - kept;
	}

	/** Lo que quita de verdad un "veneno" que quitaria `count` (carta azul: nada). */
	public function poison(count:Int):Int
	{
		if (count <= 0 || !Cards.on('blue')) return count;
		used('blue');
		return 0;
	}

	/** Se iba a quedar sin vidas: con la carta cafe, la primera vez no (true = no quitar nada). */
	public function savesLife():Bool
		return PlayState.instance != null && PlayState.instance.cardSavesLife();

	static function used(id:String)
	{
		var play:PlayState = PlayState.instance;
		if (play != null && play.cardHud != null) play.cardHud.use(id);
	}
}
