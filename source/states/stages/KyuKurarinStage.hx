package states.stages;

import backend.ArrowMods;

/**
 * Kyu-kurarin, el video y la version de Project Sekai (pack Vocaloid V10, W5; 23/12/2026). El escenario de las canciones de video con un
 * latido: en los estribillos, las flechas se separan y se juntan con cada pulso, como un corazon. Con la carta o el bloque morado, quietas.
 * El pulso es de 110 por minuto en las dos (el chart de Sekai lo lleva al doble).
 */
class KyuKurarinStage extends VocaloidVideoStage
{
	/** Los estribillos, en compases de 2,18 s (desde, hasta). */
	static final PARTS:Array<Array<Int>> = [[22, 30], [46, 52], [55, 63], [83, 97]];
	static inline final BEAT:Float = 60000 / 110;

	var mods:ArrowMods;

	override function createPost()
	{
		super.createPost();
		mods = new ArrowMods(play);
		mods.start(false);
		var beat:Float = BEAT / Conductor.stepCrochet; // en pasos: 4, u 8 en la de Sekai
		for (part in PARTS)
			for (i in part[0] * 4...part[1] * 4)
			{
				// pum: se abren; pum mas flojo: se cierran
				mods.pulse(i * beat, 'spread', 0.8, beat * 0.36);
				mods.pulse((i + 0.4) * beat, 'spread', -0.42, beat * 0.55);
			}
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (mods != null) mods.update(elapsed);
	}

	override function destroy()
	{
		if (mods != null) mods.stop();
		super.destroy();
	}
}
