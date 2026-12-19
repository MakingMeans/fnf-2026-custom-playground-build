package states.stages;

import states.stages.objects.VocaloidHUD;

/**
 * Laughing Fit e Ievan Polkka BF Mix (pack Vocaloid V10, las dos sin video; stage 'vocaloid-miku', tools/ports/vocaloid.py).
 * El pack las pone en mainStage y mainStageErect de V-Slice con un personaje "miku" que no trae. Decision suya (18/12/2026):
 * el concierto de Hatsune Miku: Project Funkin (ConcertStage) con su Miku y su BF, y el HUD del pack como las de video
 * (VocaloidHUD: midscroll, flechas M1KU y su barra sin iconos). La puntuacion se ve: en el mod la ocultaba el script de las
 * de video, que estas no tienen.
 */
class VocaloidMikuStage extends ConcertStage
{
	var hud:VocaloidHUD;

	override function create()
	{
		super.create();
		addBars();
	}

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
