package states.stages;

import states.stages.objects.VocaloidHUD;

/**
 * Laughing Fit e Ievan Polkka BF Mix (pack Vocaloid V10, las dos sin video; stage 'vocaloid-miku', tools/ports/vocaloid.py).
 * El pack las pone en mainStage y mainStageErect de V-Slice con un personaje "miku" que no trae. Decision suya (18/12/2026):
 * la Miku normal (M1KU) de Hatsune Miku: Project Funkin en las dos, en el escenario base del juego (StageWeek1, sin
 * cambios), con el HUD del pack como las otras 43 (VocaloidHUD: midscroll, flechas M1KU y su barra sin iconos).
 * La puntuacion se ve: en el mod la ocultaba el script de las de video, que estas no tienen.
 */
class VocaloidMikuStage extends StageWeek1
{
	var hud:VocaloidHUD;

	override function createPost()
	{
		super.createPost();
		hud = new VocaloidHUD(PlayState.instance);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (hud != null) hud.update();
	}
}
