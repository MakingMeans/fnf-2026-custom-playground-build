package states.stages;

import states.stages.objects.SpaceNotes;

/**
 * Execution Clap (pack Vocaloid V10, W4; 23/12/2026). El escenario de las canciones de video con palmas: notas de ESPACIO por el medio de
 * las flechas (SpaceNotes, la mecanica de VS Vamp). Desde el 24/12/2026 (correccion suya), solo donde la cancion da palmas de verdad y
 * nunca pegadas a una nota tuya: el bucle de palmas del audio (1-3 kHz, medido) suena en la entrada, antes de cada estribillo, en la segunda
 * estrofa y en el final. 137 BPM; la musica va 50 ms despues del cero (medido).
 */
@:access(states.PlayState)
class ExecutionClapStage extends VocaloidVideoStage
{
	static inline final BEAT:Float = 60000 / 137;
	static inline final OFFSET:Float = 50;
	/** El compas y, detras, sus palmas en medios pulsos (de 0 a 7). En la entrada, una, dos y tres, como las manos del video. */
	static final CLAPS:Array<Array<Int>> = [
		[0, 4], [1, 0, 4], [2, 0, 2, 4],
		[29, 0, 2], [30, 0, 2], [31, 0, 2], [32, 4], [33, 0, 2], [34, 2],
		[66, 1], [67, 1], [68, 1, 3], [70, 1, 3], [71, 1],
		[99, 6], [100, 0, 6], [101, 6], [102, 6], [103, 6], [104, 6], [105, 6], [106, 6]
	];

	var claps:SpaceNotes;

	override function createPost()
	{
		super.createPost();
		claps = new SpaceNotes(play, [for (bar in CLAPS) for (half in bar.slice(1)) (bar[0] * 4 + half / 2) * BEAT + OFFSET], 'w4/clap', 'w4/clap');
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
