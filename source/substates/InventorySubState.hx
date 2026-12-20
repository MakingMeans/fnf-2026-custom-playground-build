package substates;

import backend.Cards;
import backend.InputFormatter;
import backend.Items;
import backend.OverworldData;
import objects.UndertaleUI;

/**
 * El inventario del mapa (14/12/2026, peticion del usuario), al estilo de los menus de Undertale: cuadros negros de borde
 * blanco, el corazon rojo de cursor y lo elegido en amarillo. Se abre con 'ow_inventory' (I por defecto, en Controles) y se
 * maneja con las teclas del mapa. Desde el 19/12/2026 tiene dos paginas, que se eligen a la izquierda:
 *  - ITEMS: los ocho huecos de objetos (backend/Items.hx). Al elegir uno se puede usar o tirar, y pregunta antes. Los que estan
 *    en uso van en amarillo y siguen ahi hasta que se gana una cancion con ellos; tres a la vez, como mucho.
 *  - CARDS: las cartas de los interruptores, que se ponen y se quitan. Una, o dos con la mejora de Gaster.
 */
class InventorySubState extends MusicBeatSubstate
{
	static inline final COLS:Int = 4;
	static inline final CARD_SCALE:Int = 3;
	static inline final SLOT_SCALE:Int = 2;
	static inline final BOX_X:Float = 200;
	static inline final BOX_Y:Float = 52;
	static inline final LIST_X:Float = 480;
	static inline final TEXT_Y:Float = 474;
	static inline final EMPTY:FlxColor = 0xFF464650;

	/** La ultima pagina y lo ultimo en lo que estaba el corazon en cada una. */
	static var onCards:Bool = false;
	static var curCard:Int = 0;
	static var curItem:Int = 0;

	/** Donde esta el corazon: 'tabs', 'list' (objetos o cartas), 'action' (USE o DROP), 'ask' (YES o NO) o 'notice' (un aviso). */
	var focus:String = 'tabs';
	var dropping:Bool = false;
	var saidNo:Bool = false;

	var tabs:Array<FlxText> = [];
	var stats:FlxText;
	var slots:Array<FlxSprite> = [];
	var heart:FlxSprite;

	var cardPage:FlxTypedGroup<FlxSprite>;
	var cards:Array<FlxSprite> = [];
	var cardY:Array<Float> = [];
	var marks:Array<FlxText> = [];

	var itemPage:FlxTypedGroup<FlxSprite>;
	var icons:Array<FlxSprite> = [];
	var names:Array<FlxText> = [];
	var badges:Array<FlxSprite> = [];
	var actions:Array<FlxText> = [];

	var title:FlxText;
	var body:FlxText;
	var foot:FlxText;
	var foot2:FlxText;
	var answers:Array<FlxText> = [];
	var bigIcon:FlxSprite;
	var opening:Bool = true; // el fotograma en que se abre

	public function new(camera:FlxCamera)
	{
		super();
		cameras = [camera];
	}

	override function create()
	{
		super.create();

		var dim:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		dim.alpha = 0.6;
		dim.scrollFactor.set();
		add(dim);

		// arriba a la izquierda, como el cuadro de datos del menu de Undertale
		add(UndertaleUI.box(BOX_X, BOX_Y, 264, 178));
		add(UndertaleUI.text(BOX_X + 28, BOX_Y + 12, 200, 'BF', FlxColor.WHITE, LEFT, 48, UndertaleUI.HUD_FONT));
		add(UndertaleUI.text(BOX_X + 28, BOX_Y + 70, 110, 'EXP\nCARDS\nITEMS\nIN USE', FlxColor.WHITE, LEFT, 24, UndertaleUI.HUD_FONT));
		stats = UndertaleUI.text(BOX_X + 136, BOX_Y + 70, 124, '', FlxColor.WHITE, LEFT, 24, UndertaleUI.HUD_FONT);
		add(stats);

		// debajo, las dos paginas y las cartas que se llevan puestas
		add(UndertaleUI.box(BOX_X, 246, 264, 212));
		for (i => name in ['ITEMS', 'CARDS'])
		{
			var tab:FlxText = UndertaleUI.text(BOX_X + 62, 260 + i * 34, 190, name, FlxColor.WHITE, LEFT, 24, UndertaleUI.HUD_FONT);
			tabs.push(tab);
			add(tab);
		}
		for (i in 0...2)
		{
			var slot:FlxSprite = UndertaleUI.card(BOX_X + 50 + i * 88, 338, 'slot', SLOT_SCALE);
			add(slot);
			slots.push(slot);
		}

		add(UndertaleUI.box(LIST_X, BOX_Y, 600, 406));
		buildCards();
		buildItems();

		// abajo, el texto
		add(UndertaleUI.box(BOX_X, TEXT_Y, 880, 206));
		title = UndertaleUI.text(BOX_X + 32, TEXT_Y + 18, 720);
		body = UndertaleUI.text(BOX_X + 32, TEXT_Y + 58, 730);
		foot = UndertaleUI.text(BOX_X + 32, TEXT_Y + 126, 730, '', UndertaleUI.GRAY);
		foot2 = UndertaleUI.text(BOX_X + 32, TEXT_Y + 158, 730);
		for (txt in [title, body, foot, foot2]) add(txt);
		for (i => word in ['YES', 'NO'])
		{
			var answer:FlxText = UndertaleUI.text(BOX_X + (i == 0 ? 130 : 360), TEXT_Y + 148, 100, word, FlxColor.WHITE, LEFT, 32, UndertaleUI.HUD_FONT);
			answers.push(answer);
			add(answer);
		}
		bigIcon = UndertaleUI.item(968, 520, Items.ONE_UP, 5);
		add(bigIcon);

		heart = UndertaleUI.heart(2);
		add(heart);

		#if debug
		testOpen();
		#end
		refresh();
	}

	#if debug
	/** -inventory <n>: la carta n elegida; -inventory item:<n>[:use|drop[:ask]]: el objeto n, para las capturas. */
	function testOpen()
	{
		var at:Int = Sys.args().indexOf('-inventory');
		if (at < 0 || at + 1 >= Sys.args().length) return;
		var bits:Array<String> = Sys.args()[at + 1].split(':');
		onCards = bits[0] != 'item';
		if (onCards)
		{
			if (Std.parseInt(bits[0]) == null) return;
			curCard = Std.parseInt(bits[0]);
			focus = 'list';
			return;
		}
		curItem = bits.length > 1 ? Std.parseInt(bits[1]) : 0;
		focus = bits.length > 3 ? 'ask' : (bits.length > 2 ? 'action' : 'list');
		dropping = bits.length > 2 && bits[2] == 'drop';
		saidNo = dropping;
	}
	#end

	function buildCards()
	{
		cardPage = new FlxTypedGroup<FlxSprite>();
		for (i => info in Cards.ALL)
		{
			var card:FlxSprite = UndertaleUI.card(0, 0, info.id, CARD_SCALE);
			card.x = LIST_X + 36 + (i % COLS) * (card.width + 24);
			card.y = BOX_Y + 29 + Std.int(i / COLS) * (card.height + 24);
			cardPage.add(card);
			cards.push(card);
			cardY.push(card.y);

			var mark:FlxText = UndertaleUI.text(card.x, 0, card.width, 'E', UndertaleUI.YELLOW, RIGHT, 32, UndertaleUI.HUD_FONT);
			mark.setBorderStyle(OUTLINE, FlxColor.BLACK, 4);
			cardPage.add(mark);
			marks.push(mark);
		}
		add(cardPage);
	}

	function buildItems()
	{
		itemPage = new FlxTypedGroup<FlxSprite>();
		for (i in 0...Items.SIZE)
		{
			var y:Float = 72 + i * 40;
			var icon:FlxSprite = UndertaleUI.item(548, y + 2, Items.ONE_UP, 2);
			icons.push(icon);
			itemPage.add(icon);
			var name:FlxText = UndertaleUI.text(594, y, 320);
			names.push(name);
			itemPage.add(name);
			var badge:FlxSprite = new FlxSprite(920, y + 5).makeGraphic(131, 27, UndertaleUI.YELLOW);
			badge.scrollFactor.set();
			badges.push(badge);
			itemPage.add(badge);
			var label:FlxText = UndertaleUI.text(920, y + 6, 131, 'IN USE', FlxColor.BLACK, CENTER, 24, UndertaleUI.HUD_FONT);
			badges.push(label);
			itemPage.add(label);
		}
		var line:FlxSprite = new FlxSprite(500, 400).makeGraphic(561, 3, EMPTY);
		line.scrollFactor.set();
		itemPage.add(line);
		for (i => word in ['USE', 'DROP'])
		{
			var action:FlxText = UndertaleUI.text(i == 0 ? 594 : 800, 410, 150, word, FlxColor.WHITE, LEFT, 24, UndertaleUI.HUD_FONT);
			actions.push(action);
			itemPage.add(action);
		}
		add(itemPage);
	}

	// ------------------------------------------------------------------ teclas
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
		if (controls.justPressed('ow_inventory'))
		{
			close();
			return;
		}

		var accept:Bool = controls.justPressed('ow_accept');
		var back:Bool = controls.justPressed('ow_back');
		var sideways:Int = (controls.justPressed('ow_right') ? 1 : 0) - (controls.justPressed('ow_left') ? 1 : 0);
		var vertical:Int = (controls.justPressed('ow_down') ? 1 : 0) - (controls.justPressed('ow_up') ? 1 : 0);
		switch (focus)
		{
			case 'tabs':
				if (back) close();
				else if (vertical != 0) show(() -> onCards = !onCards);
				else if (accept || sideways > 0)
				{
					if (!onCards && Items.bag().length < 1) wrong(); // nada que elegir
					else show(() -> focus = 'list');
				}

			case 'list':
				if (back) show(() -> focus = 'tabs');
				else if (onCards)
				{
					var row:Int = Std.int(curCard / COLS);
					if (accept) equip();
					else if (sideways != 0) show(() -> curCard = (curCard + COLS + sideways) % COLS + row * COLS);
					else if (vertical != 0) show(() -> curCard = (curCard + COLS) % Cards.ALL.length);
				}
				else if (accept) show(() -> { focus = 'action'; dropping = false; });
				else if (vertical != 0) show(() -> curItem = FlxMath.wrap(curItem + vertical, 0, Items.bag().length - 1));
				else if (sideways < 0) show(() -> focus = 'tabs');

			case 'action':
				if (back) show(() -> focus = 'list');
				else if (sideways != 0) show(() -> dropping = !dropping);
				else if (accept) ask();

			case 'ask':
				if (back) show(() -> focus = 'action');
				else if (sideways != 0) show(() -> saidNo = !saidNo);
				else if (accept)
				{
					if (saidNo) show(() -> focus = 'action');
					else confirm();
				}

			case 'notice':
				if (accept || back) show(() -> focus = 'list');
		}
	}

	/** Cambia algo, con el sonido de moverse, y lo redibuja. */
	function show(change:Void->Void)
	{
		change();
		FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		refresh();
	}

	inline function wrong()
		FlxG.sound.play(Paths.sound('overworld/wrong'));

	function equip()
	{
		var info:CardInfo = Cards.ALL[curCard];
		if (!Cards.has(info.id))
		{
			wrong();
			return;
		}
		Cards.toggle(info.id);
		FlxG.sound.play(Paths.sound('cards/equip'));
		refresh();
	}

	// ------------------------------------------------------------------ usar y tirar
	/** Pregunta antes de usarlo o de tirarlo; el corazon empieza en NO solo al tirar. */
	function ask()
	{
		if (!dropping && (Items.bag()[curItem].on || Items.inUse().length >= Items.MAX_ON))
		{
			wrong();
			focus = 'notice';
			refresh();
			return;
		}
		show(() -> { focus = 'ask'; saidNo = dropping; });
	}

	function confirm()
	{
		if (dropping)
		{
			Items.remove(curItem);
			FlxG.sound.play(Paths.sound('overworld/back'));
		}
		else
		{
			Items.use(curItem);
			FlxG.sound.play(Paths.sound('cards/equip'));
		}
		focus = Items.bag().length > 0 ? 'list' : 'tabs';
		refresh();
	}

	// ------------------------------------------------------------------ dibujo
	function refresh()
	{
		var bag:Array<BagItem> = Items.bag();
		curItem = Std.int(FlxMath.bound(curItem, 0, Math.max(0, bag.length - 1)));
		curCard = Std.int(FlxMath.bound(curCard, 0, cards.length - 1));
		if (!onCards && bag.length < 1) focus = 'tabs';

		stats.text = '${OverworldData.getXP()}\n${Cards.owned().length}/${Cards.ALL.length}\n${bag.length}/${Items.SIZE}\n${Items.inUse().length}/${Items.MAX_ON}';
		for (i => tab in tabs) tab.color = (i == 1) == onCards ? UndertaleUI.YELLOW : FlxColor.WHITE;
		cardPage.visible = onCards;
		itemPage.visible = !onCards;

		var equipped:Array<String> = Cards.equipped();
		for (i => info in Cards.ALL)
		{
			UndertaleUI.setCard(cards[i], Cards.has(info.id) ? info.id : 'locked');
			cards[i].y = cardY[i] - (onCards && focus == 'list' && i == curCard ? 8 : 0);
			marks[i].visible = equipped.contains(info.id);
			marks[i].setPosition(cards[i].x - 8, cards[i].y + 4);
		}
		for (i => slot in slots)
			UndertaleUI.setCard(slot, i < equipped.length ? equipped[i] : (i < Cards.slots() ? 'slot' : 'chain'));

		for (i in 0...Items.SIZE)
		{
			var item:BagItem = bag[i];
			icons[i].visible = item != null;
			badges[i * 2].visible = badges[i * 2 + 1].visible = item != null && item.on;
			names[i].text = item != null ? Items.info(item.id).name : '- - -';
			names[i].color = item == null ? EMPTY : (item.on ? UndertaleUI.YELLOW : FlxColor.WHITE);
			if (item != null) UndertaleUI.setFrame(icons[i], item.id);
		}
		var acting:Bool = focus == 'action' || focus == 'ask' || focus == 'notice';
		for (i => action in actions)
			action.color = !acting ? UndertaleUI.GRAY : ((i == 1) == dropping ? UndertaleUI.YELLOW : FlxColor.WHITE);

		placeHeart();
		describe(bag);
	}

	function placeHeart()
	{
		switch (focus)
		{
			case 'tabs': heart.setPosition(BOX_X + 22, 260 + (onCards ? 34 : 0));
			case 'list' if (onCards):
				var card:FlxSprite = cards[curCard];
				heart.setPosition(card.x - heart.width / 2, card.y + card.height - heart.height - 10);
			case 'action': heart.setPosition(actions[dropping ? 1 : 0].x - 42, 409);
			case 'ask': heart.setPosition(answers[saidNo ? 1 : 0].x - 42, TEXT_Y + 148);
			default: heart.setPosition(504, 74 + curItem * 40);
		}
	}

	function describe(bag:Array<BagItem>)
	{
		for (txt in [title, body, foot, foot2]) txt.text = '';
		title.color = body.color = FlxColor.WHITE;
		foot.color = UndertaleUI.GRAY;
		for (answer in answers) answer.visible = focus == 'ask';
		bigIcon.visible = !onCards && bag.length > 0;
		var accept:String = InputFormatter.actionName('ow_accept');
		var back:String = InputFormatter.actionName('ow_back');

		if (onCards)
		{
			var info:CardInfo = Cards.ALL[curCard];
			var has:Bool = Cards.has(info.id);
			title.text = has ? '* ' + info.name : '* ???';
			title.color = has ? info.color : UndertaleUI.GRAY;
			body.text = has ? indent(info.text) : '  A switch is keeping it somewhere.';
			if (focus == 'tabs') return;
			foot2.color = UndertaleUI.GRAY;
			foot2.text = (has ? '[$accept] ' + (Cards.equipped().contains(info.id) ? 'Take it off' : 'Equip it') + '    ' : '') + '[$back] Back';
			return;
		}

		if (bag.length < 1)
		{
			title.text = '* Your pockets are empty.';
			body.color = UndertaleUI.GRAY;
			body.text = '  Some songs give you something\n  when you get all of their stars.';
			return;
		}
		var item:BagItem = bag[curItem];
		var info:ItemInfo = Items.info(item.id);
		var loud:String = info.name.toUpperCase();
		UndertaleUI.setFrame(bigIcon, item.id);
		body.color = FlxColor.WHITE;
		switch (focus)
		{
			case 'ask' if (dropping):
				title.text = '* Drop $loud?' + (item.on ? " You're using it." : '');
				body.color = UndertaleUI.GRAY;
				var lines:Array<String> = item.on ? ['You will lose its effect too.'] : [];
				lines.push(info.unique == true ? "It's one of a kind: it won't come back." : 'You will have to buy another one.');
				body.text = indent(lines.join('\n'));
				paintAnswers();
			case 'ask':
				title.text = '* Use $loud?';
				body.color = UndertaleUI.GRAY;
				body.text = "  It will work in your songs until\n  you beat one. You can't take it back.";
				paintAnswers();
			case 'notice' if (item.on):
				title.text = "* You're already using it.";
				body.color = UndertaleUI.GRAY;
				body.text = '  It will be gone once you beat\n  a song with it.';
			case 'notice':
				title.text = "* You can't use more than 3 items at once.";
				body.color = UndertaleUI.GRAY;
				body.text = "  Beat a song with them,\n  or drop one you're using.";
			default:
				title.text = '* ' + loud;
				title.color = item.on ? UndertaleUI.YELLOW : FlxColor.WHITE;
				body.text = indent(info.text);
				foot.text = '  ' + (info.unique == true ? 'One of a kind. ' : '') + 'Worth ${info.sell} EXP.';
				foot2.color = UndertaleUI.YELLOW;
				if (item.on) foot2.text = '  In use until you beat a song with it.';
		}
	}

	static inline function indent(text:String):String
		return '  ' + text.split('\n').join('\n  ');

	function paintAnswers()
		for (i => answer in answers) answer.color = (i == 1) == saidNo ? UndertaleUI.YELLOW : FlxColor.WHITE;
}
