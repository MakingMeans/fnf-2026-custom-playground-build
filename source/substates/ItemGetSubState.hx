package substates;

import backend.InputFormatter;
import backend.Items;
import objects.UndertaleUI;

/**
 * El cuadro del mapa que dice que un nivel ha dado su objeto, por tener todas sus estrellas, o que no cabe y espera alli. Con
 * `note`, lo que ha dado es una nota con un codigo (`item`), que no ocupa sitio en el inventario. Con `from` = yoshi_egg, el 1-Up
 * ha salido de un Yoshi Egg al ganar.
 */
class ItemGetSubState extends MusicBeatSubstate
{
	static inline final WIDTH:Int = 720;
	static inline final HEIGHT:Int = 190;

	var item:String;
	var got:Bool;
	var note:Bool;
	var from:String;
	var opening:Bool = true;

	public function new(camera:FlxCamera, item:String, got:Bool, note:Bool = false, ?from:String)
	{
		super();
		cameras = [camera];
		this.item = item;
		this.got = got;
		this.note = note;
		this.from = from;
	}

	override function create()
	{
		super.create();
		var x:Float = (FlxG.width - WIDTH) / 2;
		var y:Float = 262;
		add(UndertaleUI.box(x, y, WIDTH, HEIGHT));
		var info:ItemInfo = Items.info(item);
		var title:String = '* You found a NOTE!';
		var body:String = '  It says: $item\n  Maybe it\'s some kind of code...';
		if (!note)
		{
			title = got ? '* You got ${info.name.toUpperCase()}!' : '* Your pockets are full!';
			body = got
				? '  It\'s in your inventory.\n  Open it with [${InputFormatter.actionName("ow_inventory")}].'
				: '  ${info.name} will wait for\n  you here. Make some room.';
		}
		if (from == Items.YOSHI_EGG)
		{
			title = '* Your YOSHI EGG hatched!';
			body = '  A ${info.name.toUpperCase()} came out of it.\n  It\'s in your inventory.';
		}
		add(UndertaleUI.item(x + 34, y + 58, note ? 'note' : item, 5));
		add(UndertaleUI.text(x + 144, y + 26, 560, title, UndertaleUI.YELLOW));
		var accept:String = InputFormatter.actionName('ow_accept');
		add(UndertaleUI.text(x + 144, y + 66, 560, body));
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
