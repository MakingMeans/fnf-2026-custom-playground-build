package backend;

/**
 * Los objetos que curan en las canciones con una vida propia contada en enteros (19/12/2026): corazones, estrellas o anillos.
 * Cada escenario crea uno con cuanto cura alli cada objeto (la tabla de docs/specs/items.md) y suma las vidas que le devuelve.
 * Como CardLife, pero para backend/Items. El 1-Up no pasa por aqui: es `play.itemSavesLife` con su `play.itemRevive`. El
 * escenario pone tambien `play.itemHealRate = 0`, para que el cereal no cure ademas la barra.
 */
class ItemLife
{
	var seconds:Float;
	var hits:Float;
	var healed:Float = 0;
	var sung:Float = 0;
	var more:Float = 0;

	/** `seconds`: cada cuanto da una vida un Sunky's Cereal. `hits`: cada cuantos aciertos la da un Tarnished Oil (0 = nunca). */
	public function new(seconds:Float, hits:Float = 0)
	{
		this.seconds = seconds;
		this.hits = hits;
	}

	/** Las vidas que da el cereal en este fotograma. `full`: no cabe ninguna mas, y entonces no se acumulan. */
	public function update(elapsed:Float, full:Bool = false):Int
	{
		if (full || PlayState.instance == null || !PlayState.instance.itemsWorking()) return 0;
		healed += elapsed * Items.count(Items.CEREAL) / seconds;
		var now:Int = Math.floor(healed);
		healed -= now;
		return now;
	}

	/** Las vidas que da el aceite con este acierto. */
	public function hit(full:Bool = false):Int
	{
		if (full || hits <= 0) return 0;
		sung += Items.count(Items.OIL) / hits;
		var now:Int = Math.floor(sung + 0.0001);
		sung -= now;
		return now;
	}

	/** Lo que se gana de verdad al ganar `count` (anillos): con el aceite, un 35 % mas. */
	public function gain(count:Int):Int
	{
		if (count <= 0) return count;
		more += count * Items.OIL_GAIN * Items.count(Items.OIL);
		var extra:Int = Math.floor(more + 0.0001);
		more -= extra;
		return count + extra;
	}
}
