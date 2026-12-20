package substates;

import backend.InputFormatter;
import backend.Items;
import objects.UndertaleUI;

/** El cuadro del mapa que dice que un nivel ha dado su objeto, por tener todas sus estrellas, o que no cabe y espera alli. */
class ItemGetSubState extends MusicBeatSubstate
{
	static inline final WIDTH:Int = 720;
	static inline final HEIGHT:Int = 190;

	var item:String;
	var got:Bool;
	var opening:Bool = true;

	public function new(camera:FlxCamera, item:String, got:Bool)
	{
		super();
		cameras = [camera];
		this.item = item;
		this.got = got;
	}

	override function create()
	{
		super.create();
		var info:ItemInfo = Items.info(item);
		var x:Float = (FlxG.width - WIDTH) / 2;
		var y:Float = 262;
		add(UndertaleUI.box(x, y, WIDTH, HEIGHT));
		add(UndertaleUI.item(x + 34, y + 58, item, 5));
		add(UndertaleUI.text(x + 144, y + 26, 560, got ? '* You got ${info.name.toUpperCase()}!' : '* Your pockets are full!', UndertaleUI.YELLOW));
		var accept:String = InputFormatter.actionName('ow_accept');
		add(UndertaleUI.text(x + 144, y + 66, 560, got
			? '  It\'s in your inventory.\n  Open it with [${InputFormatter.actionName("ow_inventory")}].'
			: '  ${info.name} will wait for\n  you here. Make some room.'));
		add(UndertaleUI.text(x + 144, y + 138, 540, '[$accept]', UndertaleUI.GRAY, RIGHT));
		FlxG.sound.play(Paths.sound(got ? 'gaster_shop/levelup' : 'overworld/wrong'));
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (opening)
		{
			opening = false;
			return;
		}
		if (controls.justPressed('ow_accept') || controls.justPressed('ow_back')) close();
	}
}
