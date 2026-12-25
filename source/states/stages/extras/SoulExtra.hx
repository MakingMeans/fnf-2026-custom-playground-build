package states.stages.extras;

import states.stages.objects.SoulPhase;

/** Una cancion cuya unica mecanica anadida es una seccion de alma de Undertale (objects/SoulPhase.forSong). */
class SoulExtra extends SongExtra
{
	var song:String;
	var soul:SoulPhase;

	public function new(song:String)
	{
		this.song = song;
		super();
	}

	override function createPost() soul = SoulPhase.forSong(play, camOther, song);
	override function update(elapsed:Float) if (soul != null) soul.update(elapsed);
	override function openSubState(state:flixel.FlxSubState) if (soul != null) soul.onSubState(state);
	override function closeSubState() if (soul != null) soul.onPause(false);

	override function destroy()
	{
		if (soul != null) soul.destroy();
		super.destroy();
	}
}
