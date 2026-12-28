package states;

import objects.UndertaleUI;

/**
 * El aviso de antes de empezar (decision del usuario, 25/12/2026; docs/specs/mischief.md): el juego toca el PC, no pide permiso cada vez y todo se deshace con un
 * .bat. Se acepta o se cierra el juego. Sale una vez, antes que nada; en las pruebas, con -notice.
 */
class NoticeState extends MusicBeatState
{
	/** Una linea por renglon; las vacias separan. */
	static var TEXT(get, never):Array<String>;
	static function get_TEXT():Array<String> return backend.GameLines.list('notice');
	static inline final WHERE:String = 'Documents \\ VERY_IMPORTANT_STUFF \\ UNDO_EVERYTHING.bat';

	var options:Array<FlxText> = [];
	var heart:FlxSprite;
	var pick:Int = 0;
	var time:Float = 0;
	var over:Bool = false;

	public static function due():Bool
		return Main.isTestRun() ? Sys.args().contains('-notice') && !seen : FlxG.save.data.pcNotice != true;

	static var seen:Bool = false;

	override function create()
	{
		super.create();
		FlxG.camera.bgColor = FlxColor.BLACK;
		FlxG.mouse.visible = false;
		add(UndertaleUI.box(90, 60, 1100, 600));
		add(UndertaleUI.text(90, 84, 1100, 'BEFORE YOU START', UndertaleUI.YELLOW, CENTER, 48));
		for (i => line in TEXT) add(UndertaleUI.text(160, 152 + i * 31, 980, line, FlxColor.WHITE, LEFT, 32));
		add(UndertaleUI.text(90, 152 + TEXT.length * 31 + 6, 1100, WHERE, UndertaleUI.YELLOW, CENTER, 32));
		for (i => name in ['I ACCEPT', 'CLOSE THE GAME'])
		{
			var option:FlxText = UndertaleUI.text(i == 0 ? 300 : 680, 590, 0, name, FlxColor.WHITE, LEFT, 48);
			options.push(option);
			add(option);
		}
		add(heart = UndertaleUI.heart(2));
		choose(0);
		FlxG.camera.fade(FlxColor.BLACK, 0.6, true);
	}

	function choose(by:Int)
	{
		pick = FlxMath.wrap(pick + by, 0, 1);
		for (i => option in options) option.color = i == pick ? UndertaleUI.YELLOW : FlxColor.WHITE;
		heart.setPosition(options[pick].x - 48, options[pick].y + 12);
		if (by != 0) FlxG.sound.play(Paths.sound('raymond/snd_squeak'), 0.6);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		if (over || time < 0.8) return;
		if (controls.UI_LEFT_P) choose(-1);
		else if (controls.UI_RIGHT_P) choose(1);
		else if (controls.ACCEPT)
		{
			over = true;
			FlxG.sound.play(Paths.sound('raymond/snd_select'), 0.7);
			if (pick == 1)
			{
				FlxG.camera.fade(FlxColor.BLACK, 0.4, false, () -> backend.Native.quit());
				return;
			}
			seen = true;
			FlxG.save.data.pcNotice = true;
			FlxG.save.flush();
			backend.Mischief.writeUndo(); // desde ya, donde se ha dicho
			FlxG.camera.fade(FlxColor.BLACK, 0.5, false, function()
			{
				FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
				MusicBeatState.switchState(new TitleState());
			});
		}
	}
}
