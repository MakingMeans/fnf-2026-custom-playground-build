package states.stages;

import backend.Cards;

/**
 * Butcher Vanity (pack Vocaloid V10, W3; 21/12/2026). El escenario de las 43 canciones de video con una cosa mas: las flechas del
 * jugador se van moviendo hacia el centro de la pantalla con el tiempo (peticion del usuario, punto 15 de PLAN_CORRECCIONES_W1_W3.md;
 * el mod no lo tiene: el efecto sale de los modcharts de Mew4Mew, docs/MODS_ORIGEN.md).
 *
 * El pack ya pone las flechas en el centro en horizontal (midscroll), asi que el desplazamiento es vertical: desde el borde por
 * donde empiezan (arriba, o abajo con downscroll) hacia el centro de la pantalla, poco a poco entre el segundo `DRIFT_FROM` y el
 * 85 % de la cancion, hasta el 62 % del camino (`DRIFT_MAX`). Las notas siguen a su flecha, asi que solo cambia donde se pulsa.
 * Con la carta morada o el bloque morado, las flechas no se mueven (como en Sorry Missclick): los dos las dejan quietas en su sitio.
 */
@:access(states.PlayState)
class ButcherVanityStage extends VocaloidVideoStage
{
	static inline final DRIFT_FROM:Float = 20;
	static inline final DRIFT_END:Float = 0.85;
	static inline final DRIFT_MAX:Float = 0.62;

	/** Donde estaban las flechas del jugador al empezar (despues del midscroll del pack): [x, y]. */
	var home:Array<Array<Float>>;
	/** Lo que se ha desplazado (0 a 1 de DRIFT_MAX), para volver a su sitio con suavidad si aparece la carta morada. */
	var drift:Float;

	override function createPost()
	{
		super.createPost();
		drift = 0;
		home = [for (strum in play.playerStrums.members) strum == null ? [0.0, 0.0] : [strum.x, strum.y]];
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (home == null || !play.startedCountdown || play.paused) return;
		// el bloque morado las lleva a su sitio (PlayState.updatePurpleBlock) y la carta morada las deja quietas: no se tocan
		if (Cards.on('purple') || play.blockOn('purple'))
		{
			drift = 0;
			return;
		}
		var t:Float = Conductor.songPosition / 1000;
		var end:Float = FlxG.sound.music != null ? FlxG.sound.music.length / 1000 * DRIFT_END : 160;
		var target:Float = FlxMath.bound((t - DRIFT_FROM) / Math.max(1, end - DRIFT_FROM), 0, 1);
		target = target * target * (3 - 2 * target); // suave al empezar y al acabar
		drift += (target - drift) * Math.min(1, elapsed * 4);
		var centerY:Float = FlxG.height / 2;
		for (i => strum in play.playerStrums.members)
		{
			if (strum == null || i >= home.length) continue;
			var from:Float = home[i][1] + strum.height / 2;
			strum.y = home[i][1] + (centerY - from) * DRIFT_MAX * drift;
		}
	}
}
