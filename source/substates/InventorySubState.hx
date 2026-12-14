package substates;

import backend.Cards;
import backend.InputFormatter;
import backend.OverworldData;
import objects.UndertaleUI;

/**
 * El inventario del mapa (14/12/2026, peticion del usuario), al estilo de los menus de Undertale: cuadros negros de borde
 * blanco, el corazon rojo de cursor y lo elegido en amarillo. Se abre con 'ow_inventory' (I por defecto, en Controles) y se
 * maneja con las teclas del mapa. Aqui se equipan las cartas de los interruptores: una, o dos con la mejora de Gaster.
 */
class InventorySubState extends MusicBeatSubstate
{
	static inline final COLS:Int = 4;
	static inline final CARD_SCALE:Int = 3;
	static inline final SLOT_SCALE:Int = 2;
	static inline final BOX_X:Float = 200;
	static inline final BOX_Y:Float = 52;
	static inline final SIDE:Int = 264;
	static inline final GAP:Int = 16;

	/** La ultima carta en la que estaba el corazon. */
	static var curSelected:Int = 0;

	var cards:Array<FlxSprite> = [];
	var cardY:Array<Float> = [];
	var marks:Array<FlxText> = [];
	var slots:Array<FlxSprite> = [];
	var heart:FlxSprite;
	var stats:FlxText;
	var title:FlxText;
	var body:FlxText;
	var help:FlxText;
	var opening:Bool = true; // el fotograma en que se abre

	public function new(camera:FlxCamera)
	{
		super();
		cameras = [camera];
	}

	override function create()
	{
		super.create();
		#if debug
		// -inventory <n>: la carta elegida al abrirlo, para las capturas
		var at:Int = Sys.args().indexOf('-inventory');
		if (at > -1 && at + 1 < Sys.args().length && Std.parseInt(Sys.args()[at + 1]) != null) curSelected = Std.parseInt(Sys.args()[at + 1]);
		#end

		var dim:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		dim.alpha = 0.6;
		dim.scrollFactor.set();
		add(dim);

		// arriba a la izquierda, como el cuadro de datos del menu de Undertale
		add(UndertaleUI.box(BOX_X, BOX_Y, SIDE, 178));
		add(UndertaleUI.text(BOX_X + 28, BOX_Y + 18, SIDE, 'BF', FlxColor.WHITE, LEFT, 48, UndertaleUI.HUD_FONT));
		stats = UndertaleUI.text(BOX_X + 28, BOX_Y + 90, SIDE, '', FlxColor.WHITE, LEFT, 24, UndertaleUI.HUD_FONT);
		add(stats);

		// debajo, lo que se lleva puesto
		add(UndertaleUI.box(BOX_X, BOX_Y + 178 + GAP, SIDE, 212));
		add(UndertaleUI.text(BOX_X, BOX_Y + 178 + GAP + 18, SIDE, 'EQUIPPED', FlxColor.WHITE, CENTER, 24, UndertaleUI.HUD_FONT));
		for (i in 0...2)
		{
			var slot:FlxSprite = UndertaleUI.card(0, BOX_Y + 178 + GAP + 76, 'slot', SLOT_SCALE);
			slot.x = BOX_X + SIDE / 2 + (i == 0 ? -slot.width - 12 : 12);
			add(slot);
			slots.push(slot);
		}

		// a la derecha, las ocho
		var gridX:Float = BOX_X + SIDE + GAP;
		add(UndertaleUI.box(gridX, BOX_Y, 600, 406));
		for (i => info in Cards.ALL)
		{
			var card:FlxSprite = UndertaleUI.card(0, 0, info.id, CARD_SCALE);
			card.x = gridX + 36 + (i % COLS) * (card.width + 24);
			card.y = BOX_Y + 29 + Std.int(i / COLS) * (card.height + 24);
			add(card);
			cards.push(card);
			cardY.push(card.y);

			var mark:FlxText = UndertaleUI.text(card.x, 0, card.width, 'E', UndertaleUI.YELLOW, RIGHT, 32, UndertaleUI.HUD_FONT);
			mark.setBorderStyle(OUTLINE, FlxColor.BLACK, 4);
			add(mark);
			marks.push(mark);
		}

		// abajo, el texto
		add(UndertaleUI.box(BOX_X, BOX_Y + 406 + GAP, 880, 206));
		title = UndertaleUI.text(BOX_X + 32, BOX_Y + 406 + GAP + 20, 820);
		body = UndertaleUI.text(BOX_X + 32, BOX_Y + 406 + GAP + 60, 820);
		help = UndertaleUI.text(BOX_X + 32, BOX_Y + 406 + GAP + 150, 820, '', UndertaleUI.GRAY);
		for (txt in [title, body, help]) add(txt);

		heart = UndertaleUI.heart(2);
		add(heart);

		refresh();
		select(0);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		// el mapa sigue vivo debajo (persistentUpdate), asi que Flixel no borra las teclas al abrirlo y el primer update llega en el
		// mismo fotograma: la pulsacion que lo abre lo cerraria
		if (opening)
		{
			opening = false;
			return;
		}

		if (controls.justPressed('ow_back') || controls.justPressed('ow_inventory'))
		{
			close();
			return;
		}
		if (controls.justPressed('ow_accept'))
		{
			equip();
			return;
		}
		var row:Int = Std.int(curSelected / COLS);
		if (controls.justPressed('ow_left')) select((curSelected + COLS - 1) % COLS + row * COLS, true);
		else if (controls.justPressed('ow_right')) select((curSelected + 1) % COLS + row * COLS, true);
		else if (controls.justPressed('ow_up') || controls.justPressed('ow_down')) select((curSelected + COLS) % Cards.ALL.length, true);
	}

	function select(index:Int, ?moved:Bool = false)
	{
		if (moved)
		{
			curSelected = index;
			FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		}
		curSelected = Std.int(FlxMath.bound(curSelected, 0, cards.length - 1));
		for (i => card in cards)
		{
			card.y = cardY[i] - (i == curSelected ? 8 : 0);
			marks[i].setPosition(card.x - 8, card.y + 4);
		}
		var card:FlxSprite = cards[curSelected];
		heart.setPosition(card.x - heart.width / 2, card.y + card.height - heart.height - 10);
		describe();
	}

	function describe()
	{
		var info:CardInfo = Cards.ALL[curSelected];
		var accept:String = InputFormatter.actionName('ow_accept');
		var back:String = InputFormatter.actionName('ow_back');
		if (Cards.has(info.id))
		{
			title.text = '* ' + info.name;
			title.color = info.color;
			body.text = '  ' + info.text.split('\n').join('\n  ');
			help.text = '[$accept] ' + (Cards.equipped().contains(info.id) ? 'Take it off' : 'Equip it') + '    [$back] Close';
		}
		else
		{
			title.text = '* ???';
			title.color = UndertaleUI.GRAY;
			body.text = '  A switch is keeping it somewhere.';
			help.text = '[$back] Close';
		}
	}

	function equip()
	{
		var info:CardInfo = Cards.ALL[curSelected];
		if (!Cards.has(info.id))
		{
			FlxG.sound.play(Paths.sound('overworld/wrong'));
			return;
		}
		Cards.toggle(info.id);
		FlxG.sound.play(Paths.sound('cards/equip'));
		refresh();
		describe();
	}

	/** Las cartas que se tienen, las puestas y los numeros del cuadro de datos. */
	function refresh()
	{
		var equipped:Array<String> = Cards.equipped();
		for (i => info in Cards.ALL)
		{
			UndertaleUI.setCard(cards[i], Cards.has(info.id) ? info.id : 'locked');
			marks[i].visible = equipped.contains(info.id);
		}
		for (i => slot in slots)
			UndertaleUI.setCard(slot, i < equipped.length ? equipped[i] : (i < Cards.slots() ? 'slot' : 'chain'));
		stats.text = 'EXP   ${OverworldData.getXP()}\nCARDS ${Cards.owned().length}/${Cards.ALL.length}';
	}
}
