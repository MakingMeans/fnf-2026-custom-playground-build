package substates;

import backend.InputFormatter;
import objects.UndertaleUI;

/**
 * El aviso de la primera vez que se entra al mapa (14/12/2026, peticion del usuario): el cuadro de bienvenida del mapa de
 * Mario's Madness (WarpState: introBox y su tecla ENTER), con la pradera del mundo 1 detras de BF y, en varias hojas, lo
 * que hay que saber para jugar aqui. Sale una vez (se apunta en la partida) encima del mapa, que sigue moviendose.
 */
class OverworldTutorialSubState extends MusicBeatSubstate
{
	static inline final SCALE:Int = 3;
	static inline final MARGIN:Float = 30; // del borde del cuadro al texto
	static final TITLE_COLOR:FlxColor = 0xFFF8D870;
	static final PAGES:Array<Array<String>> = [
		['WELCOME TO THE', 'OVERWORLD'],
		['', 'CONTROLS'],
		['', 'THE MAP'],
		['EXPLORE AND', 'INVENTORY']
	];

	var box:FlxSprite;
	var key:FlxSprite;
	var pageItems:Array<FlxSprite> = [];
	var page:Int = -1;
	var canPress:Bool = false;
	var homeY:Float;

	public function new(camera:FlxCamera)
	{
		super();
		cameras = [camera];
	}

	override function create()
	{
		super.create();

		box = pixelSprite(0, 0).loadGraphic(Paths.image('overworld/tutorial/box'));
		fit(box);
		box.screenCenter();
		box.y = homeY = Std.int(box.y);
		add(box);

		key = pixelSprite(box.x + box.width - 98, box.y + box.height - 108);
		key.frames = Paths.getSparrowAtlas('overworld/tutorial/enter');
		key.animation.addByPrefix('appear', 'enter appear', 12, false);
		key.animation.addByPrefix('press', 'enter press', 12, false);
		fit(key);
		key.visible = false;

		// como en el mod: sale de la nada con un rebote y, un momento despues, la tecla
		box.scale.set(0.001, 0.001);
		new FlxTimer().start(0.4, function(_) FlxG.sound.play(Paths.sound('cards/message')));
		FlxTween.tween(box.scale, {x: SCALE, y: SCALE}, 0.5, {ease: FlxEase.backOut, startDelay: 0.4, onComplete: function(_) showPage(0)});

		#if debug
		// -tutorial <hoja>: para capturar una hoja sin pulsar nada
		var at:Int = Sys.args().indexOf('-tutorial');
		if (at > -1 && at + 1 < Sys.args().length && Std.parseInt(Sys.args()[at + 1]) != null)
			new FlxTimer().start(1.2, function(_) showPage(Std.parseInt(Sys.args()[at + 1])));
		#end
	}

	function pixelSprite(x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.antialiasing = false;
		spr.scrollFactor.set();
		return spr;
	}

	function fit(spr:FlxSprite)
	{
		spr.scale.set(SCALE, SCALE);
		spr.updateHitbox();
	}

	// ------------------------------------------------------------------ hojas
	function showPage(index:Int)
	{
		page = index;
		for (item in pageItems)
		{
			remove(item, true);
			item.destroy();
		}
		pageItems = [];

		addTitle(PAGES[index][0], PAGES[index][1]);
		switch (index)
		{
			case 0:
				var picture:FlxSprite = pixelSprite(box.x + 9 * SCALE, homeY + 30 * SCALE).loadGraphic(Paths.image('overworld/tutorial/meadow'));
				fit(picture);
				addItem(picture);
				addText(0, 350, 'It seems like you’ve wandered\ninto a brand new world!\nEvery road ahead is closed.\nBeat the songs waiting on the\nmap and they will open.\nGood luck!');

			case 1:
				var rows:Array<Array<String>> = [
					['Walk', [for (action in ['ow_up', 'ow_left', 'ow_down', 'ow_right']) keyName(action)].join(' ')],
					['Enter a level', keyName('ow_accept')],
					['Go to the menu', keyName('ow_back')],
					['Explore the map', keyName('ow_explore')],
					['Open the inventory', keyName('ow_inventory')]
				];
				for (i => row in rows)
				{
					addText(0, 108 + i * 64, row[0]);
					addText(0, 106 + i * 64, row[1], 'mario2.ttf', TITLE_COLOR, RIGHT);
				}
				addText(0, 452, 'Want different keys? Look for\nOverworld in the Controls\noptions.');

			case 2:
				var rows:Array<Array<String>> = [
					['overworld/level_dot', 'yellow', 'Yellow levels have one exit.\nBeat them to go on.'],
					['overworld/level_dot', 'red', 'Red levels have two exits.\nOne opens a secret road!'],
					['overworld/nodes/smw_switch', 'yellow', 'Press the big switches!\nEach one gives you a card.'],
					['overworld/nodes/smw_castle', 'plain', 'A castle waits at the end\nof every world.']
				];
				for (i => row in rows)
				{
					var icon:FlxSprite = states.OverworldState.buildSprite(row[0], row[1], 8);
					icon.antialiasing = false;
					icon.scrollFactor.set();
					fit(icon);
					icon.setPosition(Math.round(box.x + 62 - icon.width / 2), Math.round(homeY + 136 + i * 104 - icon.height / 2));
					addItem(icon);
					addText(84, 106 + i * 104, row[2]);
				}

			case 3:
				addKeyLine(106, keyName('ow_explore'), 'to look around');
				addText(0, 133, 'the map without moving.');
				addKeyLine(202, keyName('ow_inventory'), 'to open your');
				addText(0, 229, 'inventory and equip a card.\nIts power works in every song\nyou play from here. You can’t\nchange it during a song!');
				addText(0, 394, 'Songs also give you EXP.\nThe first time is the best one.\nSomeone out there would love\nto trade with you...');
		}

		canPress = false;
		remove(key, true);
		add(key); // siempre encima de lo de la hoja
		new FlxTimer().start(index == 0 ? 1 : 0.5, function(_)
		{
			FlxG.sound.play(Paths.sound('cards/key_show'));
			key.animation.play('appear', true);
			key.visible = true;
			canPress = true;
		});
	}

	inline function keyName(action:String):String
		return InputFormatter.actionName(action).toUpperCase();

	/** El titulo, con la segunda parte en amarillo, como el "OVERWORLD" del mod. */
	function addTitle(white:String, yellow:String)
	{
		var x:Float = 0;
		if (white.length > 0) x = addText(0, 38, white, 'mario2.ttf').textField.textWidth + 24;
		addText(x, 38, yellow, 'mario2.ttf', TITLE_COLOR);
	}

	/** "Press X ...", con la tecla en amarillo. */
	function addKeyLine(y:Float, name:String, text:String)
	{
		var x:Float = addText(0, y, 'Press').textField.textWidth + 20;
		x += addText(x, y - 2, name, 'mario2.ttf', TITLE_COLOR).textField.textWidth + 20;
		addText(x, y, text);
	}

	/** Un texto con contorno negro a (x, y) de la esquina del cuadro. La letra del mod (smwWORLDS) no tiene coma, dos puntos ni apostrofo recto (si el ’). */
	function addText(x:Float, y:Float, text:String, font:String = 'smwWORLDS.ttf', color:FlxColor = FlxColor.WHITE, align:flixel.text.FlxText.FlxTextAlign = LEFT):FlxText
	{
		var txt:FlxText = new FlxText(box.x + MARGIN + x, homeY + y, box.width - MARGIN * 2 - x, text, 24);
		txt.setFormat(Paths.font(font), 24, color, align, OUTLINE, FlxColor.BLACK);
		txt.borderSize = SCALE;
		txt.antialiasing = false;
		txt.scrollFactor.set();
		addItem(txt);
		return txt;
	}

	function addItem(item:FlxSprite)
	{
		pageItems.push(item);
		add(item);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// ENTER vale siempre: es la tecla que se ve
		if (!canPress || !(controls.justPressed('ow_accept') || FlxG.keys.justPressed.ENTER)) return;

		canPress = false;
		key.animation.play('press', true);
		FlxG.sound.play(Paths.sound('cards/key_press'));
		new FlxTimer().start(0.4, function(_)
		{
			key.visible = false;
			if (page + 1 < PAGES.length) showPage(page + 1);
			else leave();
		});
	}

	/** El cuadro se cae por abajo y se empieza a jugar. */
	function leave()
	{
		FlxG.save.data.overworldTutorial = true;
		FlxG.save.flush();
		for (item in pageItems) FlxTween.tween(item, {y: item.y + FlxG.height}, 0.8, {ease: FlxEase.backIn});
		FlxTween.tween(box, {y: box.y + FlxG.height}, 0.8, {ease: FlxEase.backIn, onComplete: function(_) close()});
	}
}
