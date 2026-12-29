package substates;

import backend.GameLines;
import backend.MenuSfx;
import objects.UndertaleUI;

/**
 * La pausa del encuentro de W14 (28/12/2026, states/DrawingShowState): seguir o irse, que devuelve a BF a Ballistic. Con los cuadros y la letra de sus dialogos. Lo que tapa
 * se queda oscuro: el tiempo de la hoja esta parado y no se puede aprovechar para mirarla.
 */
class ShowPauseSubState extends MusicBeatSubstate
{
	static inline final Y:Float = 236;

	var resume:Void->Void;
	var leave:Void->Void;
	var items:Array<FlxText> = [];
	var heart:FlxSprite;
	var picked:Int = 0;
	var cool:Float = 0.1;

	public function new(resume:Void->Void, leave:Void->Void)
	{
		super();
		this.resume = resume;
		this.leave = leave;
	}

	override function create()
	{
		super.create();
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
		var dark:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0xFF05000B);
		dark.scale.set(FlxG.width, FlxG.height);
		dark.updateHitbox();
		dark.scrollFactor.set();
		dark.alpha = 0.9;
		add(dark);
		add(UndertaleUI.box(360, Y, 560, 248));
		add(UndertaleUI.text(360, Y + 26, 560, 'PAUSED', UndertaleUI.YELLOW, CENTER, 48));
		for (i in 0...2)
		{
			var item:FlxText = UndertaleUI.text(476, Y + 94 + i * 46, 400, GameLines.at('drawing_pause', i));
			items.push(item);
			add(item);
		}
		add(UndertaleUI.text(360, Y + 194, 560, GameLines.at('drawing_pause', 2), UndertaleUI.GRAY, CENTER, 24));
		add(heart = UndertaleUI.arrow(0, 0));
		heart.angle = -90;
		light();
	}

	function light()
	{
		for (i => item in items) item.color = i == picked ? UndertaleUI.YELLOW : FlxColor.WHITE;
		heart.setPosition(440, items[picked].y + 12);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		cool -= elapsed;
		if (cool > 0) return;
		if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			picked = 1 - picked;
			MenuSfx.move();
			light();
		}
		if (controls.BACK || controls.ACCEPT && picked == 0)
		{
			MenuSfx.back();
			close();
			resume();
		}
		else if (controls.ACCEPT)
		{
			MenuSfx.ok();
			cool = 1000;
			leave();
		}
	}
}
