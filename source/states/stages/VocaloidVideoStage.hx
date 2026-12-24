package states.stages;

import states.stages.objects.SyncedVideo;
import states.stages.objects.VocaloidHUD;

/**
 * Escenario de las canciones de video del pack Vocaloid V10 (stage 'vocaloid-video', tools/ports/vocaloid.py).
 *
 * Hace lo de data/<cancion>/script_video_cam_game.lua del mod (el mismo en todas): el video de la cancion
 * (videos/vocaloid/<cancion>.mp4) detras de todo en camGame, fijo en pantalla pero recibiendo el zoom de la
 * camara (1.05 del escenario y los golpes de seccion) y escalado al ancho de la pantalla y centrado como
 * VideoSprite (los de 4:3 y los cuadrados se recortan por arriba y por abajo, igual que en el mod); la barra
 * de vida y los iconos ocultos (la barra de tiempo, el rotulo de botplay y, desde el 21/12/2026, la puntuacion, los
 * fallos y la nota se ven); los personajes, vacios.
 *
 * Diferencias a proposito: el video se abre en create (parado en su primer fotograma) y arranca con la
 * musica en vez de abrirse al empezar la cancion, y va a la par de ella (SyncedVideo: pausa, reanudar,
 * empezar a mitad de cancion, y si se desvia); se puede pausar (en el mod el video se abria como cinematica
 * y la pausa quedaba bloqueada); al acabar el video se queda en su ultimo fotograma en vez de volver a
 * empezar (el mod lo ponia en bucle: algunos duran unas decimas menos que la musica).
 *
 * HUD propio del pack (decision suya del 17/12/2026): VocaloidHUD (midscroll, flechas M1KU y su barra sin iconos).
 */
class VocaloidVideoStage extends BaseStage
{
	/** Las que llevan el SICK!! a la derecha de las flechas; las demas, a la izquierda (tools/vocaloid_combo_side.py, 20/12/2026). */
	static final COMBO_RIGHT:Array<String> = ['bad-apple', 'ievan-polkka', 'konton-boogie', 'medicine', 'mesmerizer', 'monitoring-best-friend-remix',
		'rabbit-hole', 'rabbit-hole-metal', 'rot-for-clout', 'so-sorry', 'spoken-for', 'tetoris', 'toxic-gossip-train', 'weathergirl', 'world-is-mine'];

	var video:SyncedVideo;
	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	public var hud(default, null):VocaloidHUD;

	override function create()
	{
		video = new SyncedVideo('vocaloid/' + Paths.formatToSongPath(PlayState.SONG.song), camGame, function(v)
		{
			// como VideoSprite.hx (startVideo del Lua): al ancho de la pantalla y centrado
			v.setGraphicSize(FlxG.width);
			v.updateHitbox();
			v.screenCenter();
		});
		#if VIDEOS_ALLOWED
		if (video.sprite != null) add(video.sprite); // lo primero de camGame: detras de todo (setObjectOrder 0 del Lua)
		#end
	}

	override function createPost()
	{
		// el SICK!! y el combo, justo al lado de las flechas (no tapan las notas que suben), por donde el video deja mas sitio
		play.comboSide = COMBO_RIGHT.contains(Paths.formatToSongPath(PlayState.SONG.song)) ? 1 : -1;
		// lo que oculta el Lua del mod: personajes de relleno (la barra y los iconos, VocaloidHUD). La puntuacion, los fallos y la
		// nota SI se ven desde el 21/12/2026 (lo pidio el usuario; antes se ocultaban como en el Lua del mod): VocaloidHUD la
		// deja justo debajo del borde de la barra.
		for (char in [boyfriend, dad, gf])
			if (char != null) char.visible = false;
		hud = new VocaloidHUD(play);
	}

	/** Segundo de la primera nota del chart (en estas todas son tuyas). Del chart y no de `unspawnNotes`: al empezar a mitad ya faltan las de antes. */
	function firstNote():Float
	{
		var first:Float = 1e9;
		for (section in PlayState.SONG.notes)
			if (section.sectionNotes != null) for (note in section.sectionNotes) first = Math.min(first, note[0] / 1000);
		return first;
	}

	override function startSong()
		video.start(0); // el 0 del video es el 0 de la cancion

	override function update(elapsed:Float)
		video.update(elapsed);

	override function updatePost(elapsed:Float)
		if (hud != null) hud.update();

	override function openSubState(SubState:flixel.FlxSubState)
		video.onSubState(true, SubState);

	override function closeSubState()
		video.onSubState(false);

	override function destroy()
	{
		video.destroy();
		super.destroy();
	}
}
