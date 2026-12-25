package states.stages.extras;

import states.stages.objects.SketchPages;

/** Una cancion con una seccion de dibujo (objects/SketchPages): las hojas, en `sketch` de data/song_extras.json. */
class SketchExtra extends SongExtra
{
	var song:String;
	var pages:SketchPages;

	public function new(song:String)
	{
		this.song = song;
		super();
	}

	override function createPost() pages = new SketchPages(play, camOther, SongExtras.list(song, 'sketch'));
	override function update(elapsed:Float) if (pages != null) pages.update(elapsed);
	override function openSubState(state:flixel.FlxSubState) if (pages != null) pages.onPause(true);
	override function closeSubState() if (pages != null) pages.onPause(false);

	override function destroy()
	{
		if (pages != null) pages.destroy();
		super.destroy();
	}
}
