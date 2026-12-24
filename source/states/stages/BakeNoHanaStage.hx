package states.stages;

import states.stages.objects.EyePetals;

/**
 * Bake no Hana, el video y la version de Project Sekai (pack Vocaloid V10, W6; 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md): **petalos con ojos** que
 * cruzan por encima de las notas (`EyePetals`), mas en los estribillos. La de Sekai lleva el mismo chart 1,1 s mas tarde: se cuadra con la
 * primera nota. Con la carta o el bloque verde no salen.
 */
@:access(states.PlayState)
class BakeNoHanaStage extends VocaloidVideoStage
{
	/** Segundos de la primera nota en la del video, y los tramos con petalos: desde, hasta (el ultimo en salir) y cada cuanto. */
	static inline final FIRST_NOTE:Float = 13.7;
	static final PARTS:Array<Array<Float>> = [[17, 32, 2.3], [33.4, 50.5, 1.15], [66, 78, 2.3], [81, 100.5, 1.15]];

	var petals:EyePetals;

	override function createPost()
	{
		super.createPost();
		var shift:Float = firstNote() - FIRST_NOTE;
		petals = new EyePetals(play, [for (part in PARTS) [part[0] + shift, part[1] + shift, part[2]]]);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (petals != null) petals.update(elapsed);
	}
}
