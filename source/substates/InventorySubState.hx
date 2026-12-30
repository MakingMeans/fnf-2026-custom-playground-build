package substates;

import backend.Cards;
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
 *  - KEY ITEMS (23/12/2026): los objetos clave que se tienen (Items.KEY_ITEMS): no ocupan bolsa, no se usan ni se tiran. Desde el 24/12/2026, la misma lista
 *    que ITEMS pero sin USE ni DROP (peticion del usuario). La nota con el codigo de Raymond se abre con confirmar (ShutdownNoteSubState).
 *  - HELP (20/12/2026): los avisos del mapa ya vistos (OverworldTutorialSubState), para leerlos otra vez.
 *  - CURSES (24/12/2026): solo si se lleva alguna maldicion de Raymond (backend/Curses): cuales son y que hacen. Desde el 26/12/2026, OFFER AN ITEM: se
 *    ofrece un objeto corriente y la maldicion se va, menos el 15 % de las veces. Con la del mendigo los objetos no se
 *    usan; con la del robado, la carta que ella tiene sale con un candado.
 * Arriba, junto a BF, el star power (OverworldData.starPower).
 */
class InventorySubState extends MusicBeatSubstate
{
	static inline final COLS:Int = 4;
	static inline final CARD_SCALE:Int = 3;
	static inline final BOX_X:Float = 200;
	static inline final BOX_Y:Float = 52;
	static inline final LIST_X:Float = 480;
	static inline final TEXT_Y:Float = 474;
	/** Lo que baja cada renglon de HELP. */
	static inline final HELP_STEP:Float = 29;
	static inline final EMPTY:FlxColor = 0xFF464650;

	/** La ultima pagina (0 ITEMS, 1 CARDS, 2 KEY ITEMS, 3 HELP, 4 CURSES) y lo ultimo en lo que estaba el corazon en cada una. */
	static var page:Int = 0;
	static var curCard:Int = 0;
	static var curItem:Int = 0;
	static var curHelp:Int = 0;
	static var curKey:Int = 0;
	static var curCurse:Int = 0;
	/** Las paginas llenan su cuadro; con CURSES son cinco y van algo mas juntas. */
	var tabY:Float = 268;
	var tabStep:Float = 48;

	var onCards(get, never):Bool;
	inline function get_onCards():Bool
		return page == 1;
	var onHelp(get, never):Bool;
	inline function get_onHelp():Bool
		return page == 3;
	var onKeys(get, never):Bool;
	inline function get_onKeys():Bool
		return page == 2;

	var onCurses(get, never):Bool;
	inline function get_onCurses():Bool
		return page == 4;

	/** Las que se llevan (al abrirlo: aqui no cambian), con su dibujo y su nombre. */
	var curses:Array<String> = [];
	var cursePage:FlxTypedGroup<FlxSprite>;
	var curseNames:Array<FlxText> = [];
	var bigCurse:FlxSprite;
	/** Los candados: el del hueco de la carta sin comprar, el de la carta de la maldicion y el de los objetos con la del mendigo. */
	var cardLock:FlxSprite;
	var itemLock:FlxSprite;

	var keyPage:FlxTypedGroup<FlxSprite>;
	var keyIcons:Array<FlxSprite> = [];
	var keyNames:Array<FlxText> = [];
	var keyRead:FlxText;
	/** Los que se tienen, en el orden de Items.KEY_ITEMS. */
	var keyList:Array<String> = [];
	/** Las notas de las almas (backend/Souls), juntas en el ultimo renglon: no son un key item, solo se releen aqui. */
	static inline final SOULS:String = 'note'; // su dibujo en items/items
	var souls:Array<backend.Souls.SoulNote> = [];

	function keyInfo(id:String)
		return id != SOULS ? Items.keyInfo(id) : {id: SOULS, name: backend.GameLines.at('soul_notes', 0, ['N' => '${souls.length}', 'ALL' => '${backend.Souls.ALL.length}']), text: backend.GameLines.at('soul_notes', 1)};

	var helpPage:FlxTypedGroup<FlxSprite>;
	var helpNames:Array<FlxText> = [];
	var helpIcons:Array<FlxSprite> = [];
	var helpRead:FlxText;
	var starText:FlxText;

	/** Lo que se ve en la ofrenda: la lista de objetos corrientes, y para que maldicion es. */
	var offerPage:FlxTypedGroup<FlxSprite>;
	var offerIcons:Array<FlxSprite> = [];
	var offerNames:Array<FlxText> = [];
	/** La marca de los objetos unicos en la lista de la ofrenda. */
	var offerMarks:Array<FlxText> = [];
	static final UNIQUE:FlxColor = 0xFF6FD8FF;
	var offerCurse:FlxSprite;
	var offerFor:FlxText;
	var offerAction:FlxText;
	var curOffer:Int = 0;
	var offered:String = null; // lo que se acaba de ofrecer
	var lifted:Bool = false;
	/** De donde se ve la lista de objetos en vez de la de maldiciones. */
	var offering(get, never):Bool;
	inline function get_offering():Bool
		return onCurses && focus.startsWith('offer');

	/**
	 * Donde esta el corazon: 'tabs', 'list' (objetos o cartas), 'action' (USE o DROP), 'ask' (YES o NO) o 'notice' (un aviso). La ofrenda: 'offer' (que objeto),
	 * 'copy' es elegir que copia la Diplopia; 'copied' y 'sale', como han quedado ella y la Steam Sale (29/12/2026).
	 * 'offer_ask' (YES o NO), 'offer_wait' (el momento de espera, sin teclas), 'offer_done' (como ha salido) y 'none' (no hay nada que ofrecer).
	 */
	var focus:String = 'tabs';
	var dropping:Bool = false;
	var saidNo:Bool = false;
	/**
	 * GUIDE (el usuario, 30/12/2026): abre la guia del programa de Raymond. En ITEMS va detras de USE y DROP (`guiding`) y sale por ese objeto; en KEY ITEMS y
	 * HELP esta abajo a la derecha, con el corazon en 'guide'. Solo desde que la guia existe (backend/ItemGuide.ready).
	 */
	var guiding:Bool = false;
	final guided:Bool = backend.ItemGuide.ready();
	var guideTexts:Array<FlxText> = [];

	var tabs:Array<FlxText> = [];
	var stats:FlxText;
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
	/** El rango de lo elegido, encima de su dibujo, y una raya de su color junto a cada nombre (backend/Ranks; el usuario, 29/12/2026). */
	var rankTxt:FlxText;
	var rankBars:Array<FlxSprite> = [];
	var bigIcon:FlxSprite;
	var opening:Bool = true; // el fotograma en que se abre

	var cam:FlxCamera;

	public function new(camera:FlxCamera)
	{
		super();
		cameras = [camera];
		cam = camera;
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
		// el star power: todas las estrellas, los interruptores y los fragmentos (20/12/2026)
		add(UndertaleUI.star(BOX_X + 120, BOX_Y + 22, 'map_full', 3));
		starText = UndertaleUI.text(BOX_X + 160, BOX_Y + 14, 100, '${OverworldData.starPower()}', UndertaleUI.YELLOW, LEFT, 48, UndertaleUI.HUD_FONT);
		add(starText);
		add(UndertaleUI.text(BOX_X + 28, BOX_Y + 70, 110, 'EXP\nCARDS\nITEMS\nIN USE', FlxColor.WHITE, LEFT, 24, UndertaleUI.HUD_FONT));
		stats = UndertaleUI.text(BOX_X + 136, BOX_Y + 70, 124, '', FlxColor.WHITE, LEFT, 24, UndertaleUI.HUD_FONT);
		add(stats);

		// debajo, las paginas (sin la carta puesta desde el 24/12/2026: la marca E de CARDS ya dice cual es)
		add(UndertaleUI.box(BOX_X, 246, 264, 220));
		curses = Curses.mine();
		var pages:Array<String> = ['ITEMS', 'CARDS', 'KEY ITEMS', 'HELP'];
		if (curses.length > 0)
		{
			pages.push('CURSES');
			tabY = 260;
			tabStep = 40;
		}
		page = Std.int(Math.min(page, pages.length - 1));
		for (i => name in pages)
		{
			var tab:FlxText = UndertaleUI.text(BOX_X + 62, tabY + i * tabStep, 196, name, FlxColor.WHITE, LEFT, 32, UndertaleUI.HUD_FONT);
			tabs.push(tab);
			add(tab);
		}

		add(UndertaleUI.box(LIST_X, BOX_Y, 600, 406));
		buildCards();
		buildItems();
		buildKeys();
		buildHelp();
		buildCurses();
		buildOffer();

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
		rankTxt = UndertaleUI.text(860, TEXT_Y + 16, 200, '', FlxColor.WHITE, RIGHT, 24, UndertaleUI.HUD_FONT);
		add(rankTxt);
		itemLock = UndertaleUI.picture(1024, 566, 'items/lock', 3);
		add(itemLock);
		bigCurse = objects.CurseEffects.icon(968, 520, 'blind', 5);
		add(bigCurse);

		heart = UndertaleUI.heart(2);
		add(heart);

		#if debug
		testOpen();
		#end
		refresh();
	}

	#if debug
	/** -inventory <n>: la carta n elegida; -inventory item:<n>[:use|drop[:ask]]: el objeto n, para las capturas. Con `:use:do[:<fila>]`, lo usa de verdad (la Diplopia, copiando el objeto de esa fila). */
	function testOpen()
	{
		var at:Int = Sys.args().indexOf('-inventory');
		if (at < 0 || at + 1 >= Sys.args().length) return;
		var bits:Array<String> = Sys.args()[at + 1].split(':');
		if (bits[0] == 'key')
		{
			page = 2;
			curKey = bits.length > 1 ? Std.parseInt(bits[1]) : 0;
			focus = guided && bits[2] == 'guide' ? 'guide' : 'list';
			return;
		}
		if (bits[0] == 'curse')
		{
			page = curses.length > 0 ? 4 : 0;
			curCurse = bits.length > 1 ? Std.parseInt(bits[1]) : 0;
			// curse:<n>:offer|ask|do|after: la lista de la ofrenda, la pregunta, ya ofrecido (como sale, con -offer yes|no) o lo que queda despues de leerlo
			focus = bits.length < 3 || page == 0 ? 'list' : Curses.offerings().length < 1 ? 'none' : bits[2] == 'offer' ? 'offer' : 'offer_ask';
			saidNo = true;
			if (bits[2] == 'do' || bits[2] == 'after') new FlxTimer().start(1, function(_) makeOffer());
			if (bits[2] == 'after') new FlxTimer().start(3.2, function(_) show(afterOffer));
			return;
		}
		if (bits[0] == 'help')
		{
			page = 3;
			curHelp = bits.length > 1 ? Std.parseInt(bits[1]) : 0;
			focus = guided && bits[2] == 'guide' ? 'guide' : 'list';
			return;
		}
		page = bits[0] != 'item' ? 1 : 0;
		if (onCards)
		{
			if (Std.parseInt(bits[0]) == null) return;
			curCard = Std.parseInt(bits[0]);
			focus = 'list';
			return;
		}
		curItem = bits.length > 1 ? Std.parseInt(bits[1]) : 0;
		focus = bits.length > 3 && bits[3] != 'do' ? 'ask' : (bits.length > 2 ? 'action' : 'list');
		dropping = bits.length > 2 && bits[2] == 'drop';
		guiding = guided && bits[2] == 'guide'; // con `:guide:do`, lo abre (y sin -box no hace nada)
		if (guiding && bits[3] == 'do')
		{
			focus = 'action';
			new FlxTimer().start(1, function(_) openGuide());
			return;
		}
		saidNo = dropping;
		if (bits[3] != 'do') return;
		new FlxTimer().start(1, function(_) ask());
		new FlxTimer().start(2.5, function(_)
		{
			if (focus == 'ask') confirm();
			else if (focus == 'copy' && bits.length > 4)
			{
				curCopy = Std.parseInt(bits[4]);
				copy();
			}
		});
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
		cardLock = UndertaleUI.picture(0, 0, 'items/lock', 4);
		cardPage.add(cardLock);
		add(cardPage);
	}

	/** CURSES: las que se llevan, una por renglon. */
	function buildCurses()
	{
		if (cursePage == null)
		{
			cursePage = new FlxTypedGroup<FlxSprite>();
			add(cursePage);
		}
		for (spr in cursePage.members) if (spr != null) spr.destroy();
		cursePage.clear();
		curseNames = [];
		for (i => id in curses)
		{
			var y:Float = 68 + i * curseStep();
			cursePage.add(objects.CurseEffects.icon(548, y + 2, id, 2));
			var name:FlxText = UndertaleUI.text(594, y, 440, Curses.info(id).name);
			curseNames.push(name);
			cursePage.add(name);
		}
		var line:FlxSprite = new FlxSprite(500, 400).makeGraphic(561, 3, EMPTY);
		line.scrollFactor.set();
		cursePage.add(line);
		offerAction = UndertaleUI.text(594, 410, 400, 'OFFER AN ITEM', FlxColor.WHITE, LEFT, 24, UndertaleUI.HUD_FONT);
		cursePage.add(offerAction);
	}

	/** Lo que baja cada renglon: las nueve caben encima de la raya. */
	inline function curseStep():Int
		return curses.length > 7 ? 36 : 42;

	/** La lista de la ofrenda, en el sitio de la de maldiciones: lo que hay en la bolsa, con los objetos unicos marcados, y abajo para cual es. */
	function buildOffer()
	{
		offerPage = new FlxTypedGroup<FlxSprite>();
		for (i in 0...Items.SIZE)
		{
			var y:Float = 72 + i * 40;
			var icon:FlxSprite = UndertaleUI.item(548, y + 2, Items.ONE_UP, 2);
			offerIcons.push(icon);
			offerPage.add(icon);
			var name:FlxText = UndertaleUI.text(594, y, 440);
			offerNames.push(name);
			offerPage.add(name);
			var mark:FlxText = UndertaleUI.text(840, y + 4, 192, 'ONE OF A KIND', UNIQUE, RIGHT, 24);
			offerMarks.push(mark);
			offerPage.add(mark);
		}
		var line:FlxSprite = new FlxSprite(500, 400).makeGraphic(561, 3, EMPTY);
		line.scrollFactor.set();
		offerPage.add(line);
		offerCurse = objects.CurseEffects.icon(548, 407, 'blind', 2);
		offerPage.add(offerCurse);
		offerFor = UndertaleUI.text(594, 410, 460, '', 0xFFC78CFF, LEFT, 24, UndertaleUI.HUD_FONT);
		offerPage.add(offerFor);
		add(offerPage);
	}

	// ------------------------------------------------------------------ la ofrenda (el usuario, 26/12/2026)
	/** El objeto elegido de la lista de ofrendas. */
	inline function offerItem():BagItem
		return Items.bag()[Curses.offerings()[curOffer]];

	function openOffer()
	{
		if (Curses.offerings().length < 1)
		{
			wrong();
			focus = 'none';
			refresh();
			return;
		}
		show(() -> { focus = 'offer'; curOffer = 0; });
	}

	/** El objeto se va y, tras un momento, se sabe si ha servido. Ya esta decidido y guardado: cerrar el juego no da otra oportunidad. */
	function makeOffer()
	{
		offered = offerItem().id;
		lifted = Curses.offer(curses[curCurse], Curses.offerings()[curOffer]);
		focus = 'offer_wait';
		refresh();
		FlxG.sound.play(Paths.sound('raymond/snd_bell'), 0.8);
		var home:Float = bigIcon.y;
		offerTween = FlxTween.tween(bigIcon, {y: home - 46, alpha: 0}, 1.1, {ease: FlxEase.quadIn, startDelay: 0.25, onComplete: function(_)
		{
			bigIcon.y = home;
			bigIcon.alpha = 1;
			focus = 'offer_done';
			FlxG.sound.play(Paths.sound(lifted ? 'danmaku/spell' : 'overworld/wrong'), lifted ? 0.7 : 1);
			refresh();
		}});
	}

	var offerTween:FlxTween;

	override function destroy()
	{
		if (offerTween != null) offerTween.cancel(); // cerrado en la espera: ya estaba guardado
		super.destroy();
	}

	/** Despues de leer como ha salido: si quedan maldiciones, su lista; si no, la pagina desaparece. Si ha fallado, a elegir otro objeto. */
	function afterOffer()
	{
		if (!lifted)
		{
			curOffer = 0;
			focus = Curses.offerings().length > 0 ? 'offer' : 'list';
			return;
		}
		curses = Curses.mine();
		focus = 'list';
		if (curses.length > 0)
		{
			buildCurses();
			return;
		}
		var tab:FlxText = tabs.pop();
		remove(tab, true);
		tab.destroy();
		page = 0;
		focus = 'tabs';
	}

	/** KEY ITEMS: la misma lista que ITEMS, ocho renglones con su dibujo y su nombre. Debajo, en vez de USE y DROP, READ si es la nota. */
	function buildKeys()
	{
		keyPage = new FlxTypedGroup<FlxSprite>();
		for (i in 0...Items.SIZE)
		{
			var y:Float = 72 + i * 40;
			var icon:FlxSprite = UndertaleUI.item(548, y + 2, Items.ONE_UP, 2);
			keyIcons.push(icon);
			keyPage.add(icon);
			var name:FlxText = UndertaleUI.text(594, y, 440);
			keyNames.push(name);
			keyPage.add(name);
		}
		var line:FlxSprite = new FlxSprite(500, 400).makeGraphic(561, 3, EMPTY);
		line.scrollFactor.set();
		keyPage.add(line);
		keyRead = UndertaleUI.text(594, 410, 150, 'READ', FlxColor.WHITE, LEFT, 24, UndertaleUI.HUD_FONT);
		keyPage.add(keyRead);
		addGuide(keyPage);
		add(keyPage);
	}

	/** El boton GUIDE de una pagina sin USE ni DROP. */
	function addGuide(page:FlxTypedGroup<FlxSprite>)
	{
		if (!guided) return;
		var text:FlxText = UndertaleUI.text(876, 410, 176, backend.GameLines.at('guide_button'), FlxColor.WHITE, LEFT, 24, UndertaleUI.HUD_FONT);
		guideTexts.push(text);
		page.add(text);
	}

	/** Abre la guia por lo que este elegido: su objeto, su key item o, en HELP, el principio. */
	function openGuide()
	{
		var id:String = onHelp ? null : onKeys ? keyList[curKey] : Items.bag()[curItem].id;
		FlxG.sound.play(Paths.sound('cards/equip'));
		backend.OfferingBox.open('shop#items' + (id == null || id == SOULS ? '' : '-$id'));
	}

	/** HELP: los avisos del mapa; los que no se han visto, - - - */
	function buildHelp()
	{
		helpPage = new FlxTypedGroup<FlxSprite>();
		for (i in 0...OverworldTutorialSubState.NAMES.length)
		{
			var y:Float = 70 + i * HELP_STEP;
			var icon:FlxSprite = switch (i)
			{
				case 0: UndertaleUI.picture(0, 0, 'items/secret_path', 1.6);
				case 1: UndertaleUI.star(0, 0, 'map_full', 2.4);
				case 2: UndertaleUI.card(0, 0, 'yellow', 0.55);
				case 4: states.OverworldState.buildSprite('overworld/nodes/smw_castle', 'plain', 0, false);
				case 5: objects.CurseEffects.icon(0, 0, 'blind', 1);
				case 6: UndertaleUI.item(0, 0, Items.LUCKY_PENNY, 1.6);
				case 7: UndertaleUI.picture(0, 0, 'items/key', 1.6);
				case 8: UndertaleUI.star(0, 0, 'map_empty', 2);
				case 9: UndertaleUI.star(0, 0, 'menu_empty', 2);
				default: UndertaleUI.item(0, 0, Items.ONE_UP, 1.6);
			}
			icon.setPosition(Math.round(564 - icon.width / 2), Math.round(y + 17 - icon.height / 2));
			helpIcons.push(icon);
			helpPage.add(icon);
			var name:FlxText = UndertaleUI.text(594, y, 420);
			helpNames.push(name);
			helpPage.add(name);
		}
		var line:FlxSprite = new FlxSprite(500, 400).makeGraphic(561, 3, EMPTY);
		line.scrollFactor.set();
		helpPage.add(line);
		helpRead = UndertaleUI.text(594, 410, 150, 'READ', FlxColor.WHITE, LEFT, 24, UndertaleUI.HUD_FONT);
		helpPage.add(helpRead);
		addGuide(helpPage);
		add(helpPage);
	}

	/** Vuelve a leer un aviso ya visto, encima del inventario. */
	function readHelp()
	{
		if (!OverworldTutorialSubState.seen(curHelp + 1))
		{
			wrong();
			return;
		}
		FlxG.sound.play(Paths.sound('cards/equip'));
		openSubState(new OverworldTutorialSubState(cam, curHelp + 1));
	}

	/** El orbe elegido y ya reconocido por Tetoling: se puede usar. */
	inline function orbReady():Bool
		return keyList[curKey] == 'yin_yang_orb' && Items.keyWorks('yin_yang_orb');

	/** Los key items no se tiran ni se gastan; la nota con el codigo y las de las almas se abren para leerlas, y con el orbe se vuela. */
	function readKey()
	{
		if (keyList[curKey] == SOULS)
		{
			openSubState(new SoulNoteSubState(cam, souls));
			return;
		}
		if (orbReady())
		{
			// el Yin-Yang Orb vuela como un P-Balloon, sin gastarse
			FlxG.sound.play(Paths.sound('cards/equip'));
			close();
			cast(FlxG.state, states.OverworldState).chooseBalloonTarget(true);
			return;
		}
		if (keyList[curKey] != Items.NOTE_OF_CODE)
		{
			wrong();
			return;
		}
		FlxG.sound.play(Paths.sound('cards/equip'));
		openSubState(new ShutdownNoteSubState(cam));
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
			var bar:FlxSprite = new FlxSprite(536, y + 5).makeGraphic(4, 26, FlxColor.WHITE);
			bar.scrollFactor.set();
			rankBars.push(bar);
			itemPage.add(bar);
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
		for (i => word in (guided ? ['USE', 'DROP', backend.GameLines.at('guide_button')] : ['USE', 'DROP']))
		{
			var action:FlxText = UndertaleUI.text(i == 0 ? 594 : i == 2 ? 876 : guided ? 735 : 800, 410, i == 2 ? 176 : 150, word, FlxColor.WHITE, LEFT, 24, UndertaleUI.HUD_FONT);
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
				else if (vertical != 0) show(() -> page = (page + vertical + tabs.length) % tabs.length);
				else if (accept || sideways > 0)
				{
					if ((page == 0 && Items.bag().length < 1) || (onKeys && keyList.length < 1)) wrong(); // nada que elegir
					else show(() -> focus = 'list');
				}

			case 'list':
				if (back) show(() -> focus = 'tabs');
				else if (onHelp)
				{
					if (sideways > 0 && guided) show(() -> focus = 'guide');
					else if (accept) readHelp();
					else if (vertical != 0) show(() -> curHelp = FlxMath.wrap(curHelp + vertical, 0, OverworldTutorialSubState.NAMES.length - 1));
					else if (sideways < 0) show(() -> focus = 'tabs');
				}
				else if (onCurses)
				{
					if (accept) openOffer();
					else if (vertical != 0) show(() -> curCurse = FlxMath.wrap(curCurse + vertical, 0, curses.length - 1));
					else if (sideways < 0) show(() -> focus = 'tabs');
				}
				else if (onKeys)
				{
					if (sideways > 0 && guided) show(() -> focus = 'guide');
					else if (accept) readKey();
					else if (vertical != 0) show(() -> curKey = FlxMath.wrap(curKey + vertical, 0, keyList.length - 1));
					else if (sideways < 0) show(() -> focus = 'tabs');
				}
				else if (onCards)
				{
					var row:Int = Std.int(curCard / COLS);
					if (accept) equip();
					else if (sideways != 0) show(() -> curCard = (curCard + COLS + sideways) % COLS + row * COLS);
					else if (vertical != 0) show(() -> curCard = (curCard + COLS) % Cards.ALL.length);
				}
				else if (accept) show(() -> { focus = 'action'; dropping = guiding = false; });
				else if (vertical != 0) show(() -> curItem = FlxMath.wrap(curItem + vertical, 0, Items.bag().length - 1));
				else if (sideways < 0) show(() -> focus = 'tabs');

			case 'action':
				if (back) show(() -> focus = 'list');
				else if (sideways != 0) show(function()
				{
					var at:Int = (chosen() + sideways + actions.length) % actions.length;
					dropping = at == 1;
					guiding = at == 2;
				});
				else if (accept && guiding) openGuide();
				else if (accept) ask();

			case 'guide':
				if (back || sideways < 0) show(() -> focus = 'list');
				else if (accept) openGuide();

			case 'ask':
				if (back) show(() -> focus = 'action');
				else if (sideways != 0) show(() -> saidNo = !saidNo);
				else if (accept)
				{
					if (saidNo) show(() -> focus = 'action');
					else confirm();
				}

			case 'copy':
				if (back) show(() -> focus = 'action');
				else if (accept) copy();
				else if (vertical != 0) show(() -> curCopy = FlxMath.wrap(curCopy + vertical, 0, Items.copyable().length - 1));

			case 'copied' | 'sale':
				if (accept || back) show(() -> focus = Items.bag().length > 0 ? 'list' : 'tabs');

			case 'offer':
				if (back) show(() -> focus = 'list');
				else if (accept) show(() -> { focus = 'offer_ask'; saidNo = true; });
				else if (vertical != 0) show(() -> curOffer = FlxMath.wrap(curOffer + vertical, 0, Curses.offerings().length - 1));

			case 'offer_ask':
				if (back) show(() -> focus = 'offer');
				else if (sideways != 0) show(() -> saidNo = !saidNo);
				else if (accept)
				{
					if (saidNo) show(() -> focus = 'offer');
					else makeOffer();
				}

			case 'offer_done':
				if (accept || back) show(afterOffer);

			case 'notice' | 'opened' | 'none':
				if (accept || back) show(() -> focus = 'list');
		}
	}

	/** La accion elegida de ITEMS: USE, DROP o GUIDE. */
	inline function chosen():Int
		return guiding ? 2 : dropping ? 1 : 0;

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
		if (!Cards.has(info.id) || !Cards.slotOpen() || info.id == Curses.lockedCard)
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
		notice = null;
		var item:BagItem = Items.bag()[curItem];
		var onMap:Bool = Items.info(item.id).onMap == true;
		// con los bolsillos cosidos solo entra el Rosary, que es lo que los abre
		if (!dropping && Curses.works('beggar') && item.id != Items.ROSARY) notice = backend.GameLines.at('ask_beggar');
		else if (!dropping && onMap) notice = mapProblem(item.id); // el Skip Ticket, solo en un nivel que valga
		if (!dropping && (notice != null || (!onMap && (item.on || Items.inUse().length >= Items.MAX_ON))))
		{
			wrong();
			focus = 'notice';
			refresh();
			return;
		}
		if (!dropping && item.id == Items.DIPLOPIA) // elegir cual ya es la pregunta
		{
			show(() -> { focus = 'copy'; curCopy = 0; });
			return;
		}
		show(() -> { focus = 'ask'; saidNo = dropping; });
	}

	/** Diplopia: cual de los que puede copiar (Items.copyable) esta elegido. */
	var curCopy:Int = 0;

	/** La Diplopia se convierte en el elegido, en su mismo hueco. */
	function copy()
	{
		if (Items.duplicate(curItem, Items.copyable()[curCopy]) == null)
		{
			wrong();
			return;
		}
		FlxG.sound.play(Paths.sound('danmaku/item'));
		focus = 'copied';
		refresh();
	}

	/** Un aviso propio (por que no se puede usar aqui un objeto del mapa); null: los de siempre. */
	var notice:String = null;

	/** Por que no vale aqui un objeto que se usa en el mapa (null: vale). */
	static function mapProblem(id:String):String
	{
		return switch (id)
		{
			case Items.SKIP_TICKET: states.OverworldState.skipProblem();
			case Items.DIPLOPIA if (Items.copyable().length < 1): backend.GameLines.at('ask_copy', 2);
			case Items.STEAM_SALE if (Items.saleOn()): backend.GameLines.at('ask_sale', 2);
			default: null; // el ? Block se abre donde sea
		}
	}

	function confirm()
	{
		if (dropping)
		{
			Items.remove(curItem);
			FlxG.sound.play(Paths.sound('overworld/back'));
		}
		else if (Items.bag()[curItem].id == Items.QUESTION_BLOCK)
		{
			// el ? Block se abre aqui mismo: en su hueco queda lo que tenia
			Items.openBlock(curItem); // y se dice que era (focus 'opened')
			FlxG.sound.play(Paths.sound('danmaku/item'));
			focus = 'opened';
			refresh();
			return;
		}
		else if (Items.bag()[curItem].id == Items.STEAM_SALE)
		{
			Items.startSale(curItem);
			FlxG.sound.play(Paths.sound('danmaku/item'));
			focus = 'sale';
			refresh();
			return;
		}
		else if (Items.info(Items.bag()[curItem].id).onMap == true)
		{
			FlxG.sound.play(Paths.sound('cards/equip'));
			close();
			// el P-Balloon abre la lista de niveles para elegir adonde (se gasta al elegir)
			if (Items.bag()[curItem].id == Items.P_BALLOON)
			{
				cast(FlxG.state, states.OverworldState).chooseBalloonTarget();
				return;
			}
			// el Skip Ticket hace lo suyo en el momento: se gasta y el mapa se vuelve a abrir con el camino nuevo
			Items.remove(curItem);
			states.OverworldState.useSkipTicket();
			return;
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
		if (page == 0 && bag.length < 1 && focus != 'sale') focus = 'tabs';
		keyList = [for (info in Items.KEY_ITEMS) if (Items.hasKey(info.id)) info.id];
		souls = backend.Souls.found();
		if (souls.length > 0) keyList.push(SOULS);
		curKey = Std.int(FlxMath.bound(curKey, 0, Math.max(0, keyList.length - 1)));
		if (onKeys && keyList.length < 1) focus = 'tabs';
		starText.text = '${OverworldData.starPower()}';

		stats.text = '${OverworldData.getXP()}\n${Cards.owned().length}/${Cards.ALL.length}\n${bag.length}/${Items.SIZE}\n${Items.inUse().length}/${Items.MAX_ON}';
		for (i => tab in tabs) tab.color = i == page ? UndertaleUI.YELLOW : FlxColor.WHITE;
		cardPage.visible = onCards;
		itemPage.visible = page == 0;
		helpPage.visible = onHelp;
		keyPage.visible = onKeys;
		cursePage.visible = onCurses && !offering;
		bigCurse.visible = onCurses && (!offering || (focus == 'offer_done' && !lifted));
		offerPage.visible = offering;
		if (offering) refreshOffer(bag);
		offerAction.color = focus == 'list' ? FlxColor.WHITE : UndertaleUI.GRAY;
		curCurse = Std.int(FlxMath.bound(curCurse, 0, Math.max(0, curses.length - 1)));
		for (i => name in curseNames) name.color = focus == 'list' && i == curCurse ? UndertaleUI.YELLOW : FlxColor.WHITE;
		for (i in 0...Items.SIZE)
		{
			var id:String = keyList[i];
			keyIcons[i].visible = id != null;
			keyNames[i].text = id != null ? keyInfo(id).name : '- - -';
			keyNames[i].color = id == null ? EMPTY : (onKeys && focus == 'list' && i == curKey ? UndertaleUI.YELLOW : FlxColor.WHITE);
			if (id != null) UndertaleUI.setFrame(keyIcons[i], id);
		}
		keyRead.visible = onKeys && focus == 'list' && (keyList[curKey] == Items.NOTE_OF_CODE || keyList[curKey] == SOULS || orbReady());
		keyRead.text = orbReady() ? 'USE' : 'READ';
		for (i => name in helpNames)
		{
			var seen:Bool = OverworldTutorialSubState.seen(i + 1);
			name.text = seen ? OverworldTutorialSubState.NAMES[i] : '- - -';
			name.color = !seen ? EMPTY : (onHelp && focus == 'list' && i == curHelp ? UndertaleUI.YELLOW : FlxColor.WHITE);
			helpIcons[i].visible = seen;
		}
		helpRead.color = onHelp && focus == 'list' && OverworldTutorialSubState.seen(curHelp + 1) ? FlxColor.WHITE : UndertaleUI.GRAY;

		var equipped:Array<String> = Cards.equipped();
		for (i => info in Cards.ALL)
		{
			UndertaleUI.setCard(cards[i], Cards.has(info.id) ? info.id : 'locked');
			cards[i].y = cardY[i] - (onCards && focus == 'list' && i == curCard ? 8 : 0);
			marks[i].visible = equipped.contains(info.id);
			marks[i].setPosition(cards[i].x - 8, cards[i].y + 4);
		}
		// la carta que tiene Raymond, con candado (y los bolsillos cosidos, en su pagina)
		var stolen:Int = Lambda.findIndex(Cards.ALL, info -> info.id == Curses.lockedCard);
		cardLock.visible = stolen > -1;
		if (stolen > -1) cardLock.setPosition(Math.round(cards[stolen].x + (cards[stolen].width - cardLock.width) / 2), Math.round(cards[stolen].y + (cards[stolen].height - cardLock.height) / 2));
		for (i => card in cards) card.color = i == stolen ? 0xFF707080 : FlxColor.WHITE;

		for (i in 0...Items.SIZE)
		{
			var item:BagItem = bag[i];
			icons[i].visible = item != null;
			badges[i * 2].visible = badges[i * 2 + 1].visible = item != null && item.on;
			names[i].text = item != null ? Items.info(item.id).name : '- - -';
			names[i].color = item == null ? EMPTY : (item.on ? UndertaleUI.YELLOW : FlxColor.WHITE);
			if (item != null) UndertaleUI.setFrame(icons[i], item.id);
			rankBars[i].visible = item != null;
			if (item != null) rankBars[i].color = backend.Ranks.COLORS[backend.Ranks.of(item.id)];
			// copiando: lo que no se puede copiar, apagado
			if (item != null && focus == 'copy') names[i].color = !Items.copyable().contains(i) ? EMPTY : i == Items.copyable()[curCopy] ? UndertaleUI.YELLOW : FlxColor.WHITE;
		}
		var acting:Bool = focus == 'action' || focus == 'ask' || focus == 'notice' || focus == 'opened' || focus == 'copy';
		for (i => action in actions)
			action.color = !acting ? UndertaleUI.GRAY : (i == chosen() ? UndertaleUI.YELLOW : FlxColor.WHITE);
		for (text in guideTexts) text.color = focus == 'guide' ? UndertaleUI.YELLOW : focus == 'list' ? FlxColor.WHITE : UndertaleUI.GRAY;

		placeHeart();
		describe(bag);
	}

	function refreshOffer(bag:Array<BagItem>)
	{
		var list:Array<Int> = Curses.offerings();
		for (i in 0...Items.SIZE)
		{
			var item:BagItem = i < list.length ? bag[list[i]] : null;
			offerIcons[i].visible = item != null;
			offerNames[i].text = item != null ? Items.info(item.id).name : '- - -';
			offerNames[i].color = item == null ? EMPTY : (i == curOffer && focus.startsWith('offer') && focus != 'offer_wait' && focus != 'offer_done' ? UndertaleUI.YELLOW : FlxColor.WHITE);
			offerMarks[i].visible = item != null && Items.info(item.id).unique == true;
			if (item != null) UndertaleUI.setFrame(offerIcons[i], item.id);
		}
		objects.CurseEffects.setIcon(offerCurse, curses[curCurse]);
		offerFor.text = 'FOR THE ' + Curses.info(curses[curCurse]).name.toUpperCase();
	}

	function placeHeart()
	{
		heart.visible = focus != 'offer_wait' && focus != 'offer_done' && focus != 'none';
		switch (focus)
		{
			case 'tabs': heart.setPosition(BOX_X + 22, tabY + page * tabStep + 4);
			case 'list' if (onCurses): heart.setPosition(504, 70 + curCurse * curseStep());
			case 'list' if (onHelp): heart.setPosition(504, 74 + curHelp * HELP_STEP);
			case 'list' if (onKeys): heart.setPosition(504, 74 + curKey * 40);
			case 'list' if (onCards):
				var card:FlxSprite = cards[curCard];
				heart.setPosition(card.x - heart.width / 2, card.y + card.height - heart.height - 10);
			case 'action': heart.setPosition(actions[chosen()].x - 42, 409);
			case 'guide': heart.setPosition(guideTexts[0].x - 42, 409);
			case 'offer': heart.setPosition(504, 74 + curOffer * 40);
			case 'copy': heart.setPosition(504, 74 + Items.copyable()[curCopy] * 40);
			case 'ask' | 'offer_ask': heart.setPosition(answers[saidNo ? 1 : 0].x - 42, TEXT_Y + 148);
			default: heart.setPosition(504, 74 + curItem * 40);
		}
	}

	function describe(bag:Array<BagItem>)
	{
		for (txt in [title, body, foot, foot2]) txt.text = '';
		title.color = body.color = FlxColor.WHITE;
		foot.color = UndertaleUI.GRAY;
		foot.y = TEXT_Y + 126;
		for (answer in answers) answer.visible = focus == 'ask' || focus == 'offer_ask';
		bigIcon.visible = (page == 0 && bag.length > 0) || (onKeys && keyList.length > 0) || (offering && focus != 'offer_done');
		itemLock.visible = page == 0 && bag.length > 0 && Curses.works('beggar');
		rankTxt.text = '';

		if (onCurses)
		{
			var curse = Curses.info(curses[curCurse]);
			objects.CurseEffects.setIcon(bigCurse, curse.id);
			if (offering)
			{
				describeOffer(curse.name);
				return;
			}
			if (focus == 'none')
			{
				title.text = '* ' + backend.GameLines.at('offer_none', 0);
				body.color = UndertaleUI.GRAY;
				body.text = backend.GameLines.boxed('offer_none', 1);
				return;
			}
			title.text = '* ' + curse.name.toUpperCase();
			title.color = 0xFFC78CFF;
			body.text = indent(curse.text) + (curse.id == 'robbed' && Curses.stolenCard != null ? '\n' + backend.GameLines.boxed('curse_foot', 0, ['CARD' => Cards.info(Curses.stolenCard).name]) : '');
			foot.text = '  ' + backend.Shops.liftHint(curse.id);
			foot2.color = 0xFFC78CFF;
			foot2.text = backend.GameLines.boxed('curse_foot', 1);
			return;
		}

		if (onKeys)
		{
			if (keyList.length < 1)
			{
				title.text = '* ' + backend.GameLines.at('no_keys', 0);
				body.color = UndertaleUI.GRAY;
				body.text = backend.GameLines.boxed('no_keys', 1);
				return;
			}
			var key = keyInfo(keyList[curKey]);
			UndertaleUI.setFrame(bigIcon, key.id);
			title.text = '* ' + key.name.toUpperCase();
			title.color = focus == 'list' ? UndertaleUI.YELLOW : FlxColor.WHITE;
			body.text = indent(key.id == Items.GLITCHED ? backend.TaskKiller.describe() : key.text);
			backend.Ranks.write(rankTxt, key.id);
			// los cuatro del secreto: lo que hacen ya, o a quien llevarlos
			var works:Bool = Items.SECRET_KEYS.contains(key.id) && Items.keyWorks(key.id);
			var low:String = works ? Items.keyEffect(key.id) : backend.Shops.keyHint(key.id);
			if (low.length < 1) return;
			foot.color = works ? UndertaleUI.YELLOW : UndertaleUI.GRAY;
			foot.text = indent(low);
			return;
		}

		if (onHelp)
		{
			var seen:Bool = OverworldTutorialSubState.seen(curHelp + 1);
			title.text = seen ? '* ' + OverworldTutorialSubState.NAMES[curHelp].toUpperCase() : '* - - -';
			title.color = seen ? UndertaleUI.YELLOW : UndertaleUI.GRAY;
			body.color = seen ? FlxColor.WHITE : UndertaleUI.GRAY;
			body.text = indent(seen ? OverworldTutorialSubState.about(curHelp) : backend.GameLines.at('help_unseen'));
			return;
		}

		if (onCards)
		{
			var info:CardInfo = Cards.ALL[curCard];
			var has:Bool = Cards.has(info.id);
			title.text = has ? '* ' + info.name : '* ???';
			title.color = has ? info.color : UndertaleUI.GRAY;
			body.text = has ? indent(info.text) : backend.GameLines.boxed('card_foot', 0);
			if (focus == 'tabs' || !has || (info.id != Curses.lockedCard && Cards.slotOpen())) return;
			foot2.color = info.id == Curses.lockedCard ? 0xFFC78CFF : UndertaleUI.YELLOW;
			foot2.text = info.id == Curses.lockedCard ? backend.GameLines.boxed('card_foot', 1) + ' ' + backend.Shops.liftHint('robbed') : backend.GameLines.boxed('card_foot', 2);
			return;
		}

		if (focus == 'sale') // ya no esta en la bolsa
		{
			UndertaleUI.setFrame(bigIcon, Items.STEAM_SALE);
			bigIcon.visible = true;
			title.text = '* ' + backend.GameLines.at('ask_sale', 3);
			title.color = UndertaleUI.YELLOW;
			body.text = backend.GameLines.boxed('ask_sale', 4);
			return;
		}
		if (bag.length < 1)
		{
			title.text = '* ' + backend.GameLines.at('bag_empty', 0);
			body.color = UndertaleUI.GRAY;
			body.text = backend.GameLines.boxed('bag_empty', 1);
			return;
		}
		var item:BagItem = bag[curItem];
		var info:ItemInfo = Items.info(item.id);
		var loud:String = info.name.toUpperCase();
		UndertaleUI.setFrame(bigIcon, item.id);
		backend.Ranks.write(rankTxt, item.id);
		body.color = FlxColor.WHITE;
		switch (focus)
		{
			case 'ask' if (dropping):
				title.text = '* ' + backend.GameLines.at('ask_drop', 0, ['LOUD' => loud]) + (item.on ? ' ' + backend.GameLines.at('ask_drop', 1) : '');
				body.color = UndertaleUI.GRAY;
				var lines:Array<String> = item.on ? [backend.GameLines.at('ask_drop', 2)] : [];
				lines.push(backend.GameLines.at('ask_drop', info.unique == true ? 3 : 4));
				body.text = indent(lines.join('\n'));
				paintAnswers();
			case 'ask' if (item.id == Items.QUESTION_BLOCK):
				title.text = '* ' + backend.GameLines.at('ask_open', 0, ['LOUD' => loud]);
				body.color = UndertaleUI.GRAY;
				body.text = backend.GameLines.boxed('ask_open', 1);
				paintAnswers();
			case 'ask' if (item.id == Items.P_BALLOON):
				title.text = '* ' + backend.GameLines.at('ask_balloon', 0, ['LOUD' => loud]);
				body.color = UndertaleUI.GRAY;
				body.text = backend.GameLines.boxed('ask_balloon', 1);
				paintAnswers();
			case 'ask' if (item.id == Items.STEAM_SALE):
				title.text = '* ' + backend.GameLines.at('ask_sale', 0, ['LOUD' => loud]);
				body.color = UndertaleUI.GRAY;
				body.text = backend.GameLines.boxed('ask_sale', 1);
				paintAnswers();
			case 'copy':
				var pick:ItemInfo = Items.info(bag[Items.copyable()[curCopy]].id);
				title.text = '* ' + backend.GameLines.at('ask_copy', 0, ['LOUD' => pick.name.toUpperCase()]);
				body.color = UndertaleUI.GRAY;
				body.text = backend.GameLines.boxed('ask_copy', 1);
			case 'copied':
				title.text = '* ' + backend.GameLines.at('ask_copy', 3, ['LOUD' => loud]);
				title.color = UndertaleUI.YELLOW;
				body.text = indent(info.text);
			case 'ask' if (info.onMap == true):
				title.text = '* ' + backend.GameLines.at('ask_here', 0, ['LOUD' => loud]);
				body.color = UndertaleUI.GRAY;
				body.text = backend.GameLines.boxed('ask_here', 1);
				paintAnswers();
			case 'ask' if (item.id == Items.YOSHI_EGG):
				title.text = '* ' + backend.GameLines.at('ask_egg', 0, ['LOUD' => loud]);
				body.color = UndertaleUI.GRAY;
				body.text = backend.GameLines.boxed('ask_egg', 1);
				paintAnswers();
			case 'opened':
				title.text = '* ' + backend.GameLines.at('ask_open', 2, ['LOUD' => loud]);
				title.color = UndertaleUI.YELLOW;
				body.text = indent(info.text);
			case 'ask':
				title.text = '* ' + backend.GameLines.at('ask_use', 0, ['LOUD' => loud]);
				body.color = UndertaleUI.GRAY;
				var warning:String = Items.warning(item.id);
				body.text = backend.GameLines.boxed('ask_use', 1);
				if (warning != null)
				{
					// cabe en los mismos dos renglones: el aviso, y que no se puede quitar
					body.color = UndertaleUI.YELLOW;
					body.text = '  $warning\n' + backend.GameLines.boxed('ask_use', 2);
				}
				paintAnswers();
			case 'notice' if (notice != null):
				title.text = '* ' + backend.GameLines.at('no_use', 0);
				body.color = UndertaleUI.GRAY;
				body.text = indent(notice);
			case 'notice' if (item.on):
				title.text = '* ' + backend.GameLines.at('no_use', 1);
				body.color = UndertaleUI.GRAY;
				body.text = backend.GameLines.boxed('no_use', 2);
			case 'notice':
				title.text = '* ' + backend.GameLines.at('no_use', 3);
				body.color = UndertaleUI.GRAY;
				body.text = backend.GameLines.boxed('no_use', 4);
			default:
				title.text = '* ' + loud;
				title.color = item.on ? UndertaleUI.YELLOW : FlxColor.WHITE;
				body.text = indent(info.text);
				foot.text = '  ' + (info.unique == true ? backend.GameLines.at('item_foot', 0) + ' ' : '') + backend.GameLines.at('item_foot', 1, ['PRICE' => '${info.sell}']);
				foot2.color = UndertaleUI.YELLOW;
				if (Curses.works('beggar'))
				{
					foot2.color = 0xFFC78CFF;
					foot2.text = backend.GameLines.boxed('item_foot', 2);
				}
				else if (item.id == Items.YOSHI_EGG && item.on) foot2.text = backend.GameLines.boxed('item_foot', 3, ['N' => '${Items.eggWins(item)}', 'NEED' => '${Items.EGG_WINS}']);
				else if (item.on) foot2.text = backend.GameLines.boxed('item_foot', 4);
		}
	}

	function describeOffer(curse:String)
	{
		var id:String = focus == 'offer_wait' || focus == 'offer_done' ? offered : offerItem().id;
		var loud:String = Items.info(id).name.toUpperCase();
		UndertaleUI.setFrame(bigIcon, id);
		var unique:Bool = Items.info(id).unique == true;
		var fails:Int = Curses.failOf(id);
		var rank:Int = Items.info(id).rank;
		var odds:Map<String, String> = ['LOUD' => loud, 'CURSE' => curse, 'WORKS' => '${100 - fails}', 'FAILS' => '$fails', 'RANK' => backend.Ranks.name(rank)];
		switch (focus)
		{
			case 'offer_ask' if (unique):
				title.text = '* ' + backend.GameLines.at('offer_ask', 0, odds);
				body.text = backend.GameLines.boxed('offer_ask', fails < 1 ? 1 : 4, odds); // un renglon: con dos, el de abajo pisaria YES y NO
				// el ultimo renglon, de su color: no hay otro
				foot.color = UNIQUE;
				foot.y = body.y + body.textField.textHeight;
				foot.text = backend.GameLines.boxed('offer_ask', 2);
				paintAnswers();
			case 'offer_ask':
				title.text = '* ' + backend.GameLines.at('offer_ask', 0, odds);
				body.text = backend.GameLines.boxed('offer_ask', 3, odds);
				paintAnswers();
			case 'offer_wait':
				title.text = '* ' + backend.GameLines.at('offer_end', 0, odds);
			case 'offer_done' if (lifted):
				title.text = '* ' + backend.GameLines.at('offer_end', 1, odds);
				title.color = UndertaleUI.YELLOW;
				body.text = backend.GameLines.boxed('offer_end', 2);
			case 'offer_done':
				title.text = '* ' + backend.GameLines.at('offer_end', 3);
				body.text = backend.GameLines.boxed('offer_end', 4, odds);
				foot2.color = UndertaleUI.YELLOW;
				foot2.text = backend.GameLines.boxed('offer_end', Curses.offerings().length > 0 ? 5 : 6);
			default:
				title.text = '* $loud';
				title.color = UndertaleUI.YELLOW;
				body.text = backend.GameLines.boxed('offer_item', fails < 1 ? 0 : unique ? 1 : 2);
				foot.color = backend.Ranks.COLORS[rank];
				foot.text = backend.GameLines.boxed('offer_item', 3, odds);
				if (offerItem().on)
				{
					foot2.color = UndertaleUI.YELLOW;
					foot2.text = backend.GameLines.boxed('offer_item', 4);
				}
		}
	}

	static inline function indent(text:String):String
		return '  ' + text.split('\n').join('\n  ');

	function paintAnswers()
		for (i => answer in answers) answer.color = (i == 1) == saidNo ? UndertaleUI.YELLOW : FlxColor.WHITE;
}
