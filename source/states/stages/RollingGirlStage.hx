package states.stages;

import backend.ArrowMods;
import states.stages.objects.NoHealZones;

/**
 * Rolling Girl (pack Vocaloid V10, W7; 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md). En los tres estribillos:
 *  - **No se cura** (`NoHealZones`: aviso al empezar y al acabar). La carta naranja deja los fallos en la mitad.
 *  - **Las flechas ruedan**: la fila da vueltas en circulo, una cada dos compases, y cada flecha gira entera al empezar el compas (`ArrowMods` `circle`
 *    y `spin`). Con la carta o el bloque morado, quietas.
 * Los estribillos, medidos en su musica: va a 195 pulsos por minuto (el chart pone 200, y las notas van en ms), con secciones de 8 compases de
 * 1,231 s desde los 0,66 s. El ultimo es doble y llega hasta el final.
 */
@:access(states.PlayState)
class RollingGirlStage extends VocaloidVideoStage
{
	static final CHORUSES:Array<Array<Float>> = [[49890, 69580], [99120, 118810], [148350, 187750]];
	static inline final BAR:Float = 240000 / 195;

	var mods:ArrowMods;
	var zones:NoHealZones;

	override function createPost()
	{
		super.createPost();
		var barY:Float = play.healthBar.y + play.healthBar.height / 2;
		zones = new NoHealZones(play, CHORUSES, 24, 480, 290, barY); // el aviso, debajo del combo

		mods = new ArrowMods(play);
		mods.start(false);
		var step:Float = Conductor.stepCrochet;
		for (chorus in CHORUSES)
		{
			var from:Float = chorus[0];
			var to:Float = chorus[1];
			var bars:Int = Math.round((to - from) / BAR);
			mods.set(from / step, 'circleTurn', 0);
			mods.ease(from / step, to / step, 'circleTurn', bars / 2, 'linear');
			mods.ease(from / step, (from + BAR) / step, 'circle', 1, 'sineInOut');
			mods.ease((to - BAR) / step, to / step, 'circle', 0, 'sineInOut');
			for (i in 0...bars)
			{
				var at:Float = from + i * BAR;
				mods.set(at / step, 'spin', 0);
				mods.ease(at / step, (at + BAR * 0.5) / step, 'spin', 360, 'cubeInOut');
			}
			mods.set(to / step, 'spin', 0);
		}
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (zones != null) zones.update(elapsed);
		if (mods != null) mods.update(elapsed);
	}

	override function destroy()
	{
		if (mods != null) mods.stop();
		super.destroy();
	}
}
