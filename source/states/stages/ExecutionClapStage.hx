package states.stages;

import states.stages.objects.SpaceNotes;

/**
 * Execution Clap (pack Vocaloid V10, W4; 23/12/2026). El escenario de las canciones de video con palmas: en los estribillos llegan notas
 * de ESPACIO por el medio de las flechas (SpaceNotes, la mecanica de VS Vamp). Una en el cuarto pulso de cada compas y, uno de cada
 * cuatro compases, dos. 137 BPM; la musica va 50 ms despues del cero (medido).
 */
@:access(states.PlayState)
class ExecutionClapStage extends VocaloidVideoStage
{
	static inline final BEAT:Float = 60000 / 137;
	static inline final OFFSET:Float = 50;
	/** Los estribillos, en compases (desde, hasta). */
	static final PARTS:Array<Array<Int>> = [[16, 28], [34, 45], [56, 65], [76, 86]];

	var claps:SpaceNotes;

	override function createPost()
	{
		super.createPost();
		var times:Array<Float> = [];
		for (part in PARTS)
			for (bar in part[0]...part[1])
			{
				if ((bar - part[0]) % 4 == 3) times.push((bar * 4 + 1) * BEAT + OFFSET);
				times.push((bar * 4 + 3) * BEAT + OFFSET);
			}
		claps = new SpaceNotes(play, times, 'w4/clap', 'w4/clap');
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (claps != null) claps.update(elapsed);
	}

	override function destroy()
	{
		if (claps != null) claps.destroy();
		super.destroy();
	}
}
