package states.stages.objects;

/**
 * La escena de historia de una cancion (24/12/2026, docs/PLAN_W4_EN_ADELANTE.md, seccion 12): su video del mod, solo la primera vez que se entra desde
 * el mapa (`OverworldData.firstScene`); se salta manteniendo ESPACIO. Golden Land y Cataclysm (Fight or Flight tiene la suya en su escenario).
 */
@:access(states.PlayState)
class MapScene
{
	/** Pone el video si toca y, al acabar o saltarlo, `then`. Sin video o si no toca, `then` ya. */
	public static function show(play:PlayState, song:String, video:String, then:Void->Void)
	{
		#if VIDEOS_ALLOWED
		var wanted:Bool = states.OverworldState.fromOverworld && PlayState.startOnTime <= 0 && !PlayState.seenCutscene;
		#if debug wanted = wanted || Sys.args().contains('-scene'); #end
		if (wanted && sys.FileSystem.exists(Paths.video(video)) && backend.OverworldData.firstScene(song))
		{
			var sprite = play.startVideo(video);
			if (sprite != null)
			{
				play.camGame.visible = play.camHUD.visible = false;
				sprite.finishCallback = sprite.onSkip = function()
				{
					play.videoCutscene = null;
					play.canPause = true;
					play.inCutscene = false;
					play.camGame.visible = play.camHUD.visible = true;
					play.camGame.snapToTarget();
					then();
				};
				return;
			}
		}
		#end
		then();
	}
}
