package backend;

/**
 * Las cartas del inventario en los escenarios con una vida propia contada en enteros (16/12/2026): los anillos de Prey,
 * las estrellas de Hakurei II, los corazones de SteamUnlocked y de Ursed. Cada escenario crea uno al empezar y pasa por aqui
 * lo que gana y lo que pierde (docs/specs/cards.md, "Vidas propias"). Con las cartas reformadas (20/12/2026):
 *  - `gain(n)`: carta verde, la mitad de lo ganado. Se acumula: de cada dos ganadas, una.
 *  - `lose(n)`: carta amarilla, un golpe (quite lo que quite) tiene un 50 % de no costar nada y un 5 % de costar el doble.
 *    Suena bajito lo que ha tocado.
 *  - `poison(n)`: dano de lo que en esa cancion hace de veneno (lo que hay que no tocar): con la carta roja, 0 (las cosas
 *    malas no hacen nada). Por revisar cancion a cancion al repartir los mundos.
 *  - `savesLife()`: ya no salva nunca (la cafe de antes); se queda por quien lo llama.
 * Cada vez que una carta actua sale en CardHud. Una vida que sea `play.health` (0 a 2) no necesita esto: la verde va en
 * `play.healthGain`, la roja y la naranja en PlayState.noteMissCommon y la azul en `play.drainHealth`.
 */
class CardLife
{
	var gained:Float = 0;
	var halved:Float = 0;
	/** La cancion no deja curar (carta naranja: lo que se pierde, la mitad). */
	public var noHealing:Bool = false;

	public function new() {}

	/** Lo que se gana de verdad al ganar `count` (carta verde: la mitad, acumulando lo que sobra). */
	public function gain(count:Int):Int
	{
		if (count <= 0 || !Cards.on('green') || Items.freeCards()) return count;
		gained += count * Cards.GREEN_HEAL;
		var kept:Int = Math.floor(gained + 0.0001);
		gained -= kept;
		return kept;
	}

	/** Lo que se pierde de verdad en un golpe que quitaria `count` (carta amarilla: nada o el doble, a veces). */
	public function lose(count:Int):Int
	{
		if (count > 0 && noHealing && Cards.on('orange'))
		{
			halved += count * 0.5; // carta naranja: la mitad, acumulando (de cada dos golpes, uno no cuesta)
			var paid:Int = Math.floor(halved + 0.0001);
			halved -= paid;
			if (paid < count) used('orange');
			count = paid;
		}
		return count > 0 ? count * roll() : count;
	}

	/**
	 * El dado de la carta amarilla (23/12/2026: vale para todo lo que una cancion cuente en pantalla, no solo la vida: miedo, calor,
	 * seguidores...). Por cuanto se multiplica lo que empeora ese golpe: 0 (la mitad de las veces), 2 (una de cada veinte) o 1. Sin la
	 * carta, siempre 1.
	 */
	public static function roll():Int
	{
		if (!Cards.on('yellow')) return 1;
		var dice:Float = FlxG.random.float(0, 100);
		if (dice < Cards.YELLOW_FREE)
		{
			used('yellow');
			FlxG.sound.play(Paths.sound('danmaku/graze'), 0.5);
			return 0;
		}
		if (dice < Cards.YELLOW_FREE + Cards.YELLOW_DOUBLE && !Items.freeCards())
		{
			used('yellow');
			FlxG.sound.play(Paths.sound('danmaku/boss_hit_low'), 0.5);
			return 2;
		}
		return 1;
	}

	/** Lo que quita de verdad un "veneno" que quitaria `count` (carta roja: nada). */
	public function poison(count:Int):Int
	{
		if (count <= 0 || !Cards.on('red')) return count;
		used('red');
		return 0;
	}

	/** La carta cafe de antes salvaba de quedarse sin vidas; ya no (20/12/2026). */
	public function savesLife():Bool
		return false;

	static function used(id:String)
	{
		var play:PlayState = PlayState.instance;
		if (play != null && play.cardHud != null) play.cardHud.use(id);
	}
}
