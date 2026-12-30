package states.stages.extras;

import states.stages.objects.PeepingEyes;

/**
 * Monitoring y su remix (W12): el ojo de la mirilla se abre a los dos lados y hay que pulsar ESPACIO para esconderse antes de que te vea; si no, quita
 * vida. Los avisos, en `PlayState.attackHits` (mision 'dodge').
 */
class MonitoringExtra extends SongExtra
{
	var eyes:PeepingEyes;

	override function createPost()
		eyes = new PeepingEyes(play, SongExtras.times(songName, 'eyes'), 'w12/eye', [[184, 315, 1, 0], [FlxG.width - 184, 315, 1, 0]], 436);

	override function update(elapsed:Float)
		if (eyes != null) eyes.update(elapsed);
}
