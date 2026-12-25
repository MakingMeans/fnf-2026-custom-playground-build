package states.stages.extras;

import states.stages.objects.SixKeys;

/** Una cancion cuya unica mecanica anadida es pasar a 6 teclas a mitad (objects/SixKeys). */
class SixKeysExtra extends SongExtra
{
	var song:String;
	var keys:SixKeys;

	public function new(song:String)
	{
		this.song = song;
		super();
	}

	override function createPost() keys = new SixKeys(play, song);
	override function update(elapsed:Float) if (keys != null) keys.update(elapsed);
}
