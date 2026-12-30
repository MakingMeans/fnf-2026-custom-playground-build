package substates;

import backend.Items;
import objects.UndertaleUI;

/**
 * El cuadro del mapa que dice que un nivel ha dado su objeto, por tener todas sus estrellas, o que no cabe y espera alli. Con
 * `note`, lo que ha dado es una nota con un codigo (`item`), que no ocupa sitio en el inventario. Con `from` = yoshi_egg, el 1-Up
 * ha salido de un Yoshi Egg al ganar.
 *
 * Con `from` = KEY, lo que se ha cogido es un KEY ITEM (Items.KEY_ITEMS; 23/12/2026): no ocupa sitio en la bolsa.
 *
 * Con la bolsa llena (`got` = false, un objeto de verdad y el nodo en `world` y `nodeId`; 21/12/2026, peticion del usuario) no solo avisa:
 * ensena una cuadricula con los ocho objetos de la bolsa y el premio, y se elige cual tirar para quedarse con el premio. Tirar pide
 * confirmacion (empieza en NO: lo tirado no vuelve). Elegir el premio o volver lo deja esperando en el nodo, como antes. Las
 * cartas y los objetos ya puestos en el equipo no son de la bolsa: solo salen sus ocho huecos. Ver docs/specs/items.md.
 */
class ItemGetSubState extends MusicBeatSubstate
{
	public static inline final KEY:String = 'key_item';
	/** Un KEY ITEM que su dueno acaba de reconocer: lo que hace desde ahora (30/12/2026). */
	public static inline final WOKE:String = 'key_woke';
	static inline final WIDTH:Int = 720;
	static inline final HEIGHT:Int = 190;
	// la cuadricula de la bolsa llena: cinco columnas, la fila de arriba termina con el premio
	static inline final BOX:Int = 88;
	static inline final PITCH_X:Int = 150;
	static inline final PITCH_Y:Int = 122;
	static inline final GRID_X:Int = 296;
	static inline final GRID_Y:Int = 164;

	var item:String;
	var got:Bool;
	var note:Bool;
	var from:String;
	var world:String;
	var nodeId:String;
	var opening:Bool = true;

	/** La cuadricula (bolsa llena): el hueco elegido (0 a 7 = la bolsa, 8 = el premio), si se esta confirmando y la respuesta. */
	var full:Bool = false;
	var cur:Int = 0;
	var confirming:Bool = false;
	var confirmYes:Bool = false;
	var frames:Array<FlxSprite> = [];
	var heart:FlxSprite;
	var infoPage:FlxTypedGroup<FlxSprite>;
	var bag:Array<BagItem>;

	public function new(camera:FlxCamera, item:String, got:Bool, note:Bool = false, ?from:String, ?world:String, ?nodeId:String)
	{
		super();
		cameras = [camera];
		this.item = item;
		this.got = got;
		this.note = note;
		this.from = from;
		this.world = world;
		this.nodeId = nodeId;
	}

	/** El «sigue» de la caja sencilla. */
	var arrow:FlxSprite;
	var blink:Float = 0;

	override function create()
	{
		super.create();
		bag = Items.bag();
		full = !got && !note && from == null && world != null && nodeId != null && Items.info(item) != null && bag.length >= Items.SIZE;
		if (full) buildGrid();
		else buildSimple();
	}

	function buildSimple()
	{
		var x:Float = (FlxG.width - WIDTH) / 2;
		// los cuatro del secreto dicen ademas a quien llevarlos
		var clue:String = from == KEY ? backend.Shops.keyHint(item) : '';
		var height:Int = HEIGHT + (clue.length > 0 ? 70 : 0);
		var y:Float = 262 - (height - HEIGHT) / 2;
		add(UndertaleUI.box(x, y, WIDTH, height));
		var info:ItemInfo = Items.info(item);
		var said:String = 'got_note';
		var name:String = item;
		if (from == KEY)
		{
			said = 'got_key';
			name = Items.keyInfo(item).name;
		}
		else if (from == WOKE)
		{
			said = 'key_woke';
			name = Items.keyInfo(item).name;
		}
		else if (!note)
		{
			said = got ? 'got_item' : 'got_full';
			name = info.name;
		}
		if (from == Items.YOSHI_EGG)
		{
			said = 'got_egg';
			name = info.name;
		}
		var holes:Map<String, String> = ['ITEM' => name, 'LOUD' => name.toUpperCase()];
		var title:String = '* ' + backend.GameLines.at(said, 0, holes);
		var body:String = from == WOKE ? '  ' + Items.keyEffect(item).split('\n').join('\n  ') : backend.GameLines.boxed(said, 1, holes);
		if (clue.length > 0) add(UndertaleUI.text(x + 144, y + 136, 560, '  ' + clue.split('\n').join('\n  '), 0xFFFFC832));
		add(UndertaleUI.item(x + 34, y + 58, note ? 'note' : item, 5));
		add(UndertaleUI.text(x + 144, y + 26, 560, title, UndertaleUI.YELLOW));
		add(UndertaleUI.text(x + 144, y + 66, 560, body));
		var rank:FlxText = UndertaleUI.text(x + 4, y + 148, 140, '', FlxColor.WHITE, CENTER, 16, UndertaleUI.HUD_FONT); // debajo del dibujo
		if (!note && got) backend.Ranks.write(rank, item);
		add(rank);
		add(arrow = UndertaleUI.arrow(x + WIDTH - 46, y + height - 36));
		FlxG.sound.play(Paths.sound(got ? 'gaster_shop/levelup' : 'overworld/wrong'));
	}

	// ------------------------------------------------------------------ la bolsa llena
	function slotX(i:Int):Float
		return GRID_X + (i < 4 ? i : 4) * PITCH_X;

	/** Columna del hueco: la fila de abajo (4 a 7) empieza en la primera. */
	function slotCol(i:Int):Int
		return i < 4 ? i : (i == 8 ? 4 : i - 4);

	function buildGrid()
	{
		add(UndertaleUI.box(200, 20, 880, 100));
		add(UndertaleUI.text(200, 38, 880, backend.GameLines.at('bag_full', 0), UndertaleUI.YELLOW, CENTER, 32, UndertaleUI.HUD_FONT));
		add(UndertaleUI.text(200, 82, 880, backend.GameLines.at('bag_full', 1), FlxColor.WHITE, CENTER, 16));
		add(UndertaleUI.box(200, 134, 880, 290));

		for (i in 0...9)
		{
			var id:String = i < 8 ? bag[i].id : item;
			var x:Float = GRID_X + slotCol(i) * PITCH_X;
			var y:Float = GRID_Y + (i < 4 || i == 8 ? 0 : PITCH_Y);
			var frame:FlxSprite = UndertaleUI.box(x, y, BOX, BOX);
			frames.push(frame);
			add(frame);
			var icon:FlxSprite = UndertaleUI.item(0, 0, id, 4);
			icon.setPosition(Math.round(x + (BOX - icon.width) / 2), Math.round(y + (BOX - icon.height) / 2));
			add(icon);
			if (i < 8 && bag[i].on) add(UndertaleUI.text(x, y + BOX + 2, BOX, 'IN USE', UndertaleUI.GRAY, CENTER, 16));
			if (i == 8) add(UndertaleUI.text(x - 20, y + BOX + 2, BOX + 40, 'PRIZE', UndertaleUI.YELLOW, CENTER, 16));
		}
		heart = UndertaleUI.heart(2);
		add(heart);
		add(UndertaleUI.box(200, 438, 880, 190));
		infoPage = new FlxTypedGroup<FlxSprite>();
		add(infoPage);
		refresh();
		FlxG.sound.play(Paths.sound('overworld/wrong'));
	}

	function refresh()
	{
		for (i => frame in frames) frame.color = i == cur ? UndertaleUI.YELLOW : FlxColor.WHITE;
		var x:Float = GRID_X + slotCol(cur) * PITCH_X;
		var y:Float = GRID_Y + (cur < 4 || cur == 8 ? 0 : PITCH_Y);
		heart.setPosition(Math.round(x - heart.width - 10), Math.round(y + (BOX - heart.height) / 2));
		heart.visible = !confirming;

		for (spr in infoPage.members) if (spr != null) spr.destroy();
		infoPage.clear();
		function put(spr:FlxSprite):FlxSprite
		{
			infoPage.add(spr);
			return spr;
		}
		var prize:ItemInfo = Items.info(item);
		if (confirming)
		{
			var dropped:ItemInfo = Items.info(bag[cur].id);
			put(UndertaleUI.text(230, 454, 820, backend.GameLines.at('bag_full', 2, ['MINE' => dropped.name.toUpperCase(), 'LOUD' => prize.name.toUpperCase()]), FlxColor.WHITE));
			put(UndertaleUI.text(290, 540, 340, 'YES, DROP IT', confirmYes ? UndertaleUI.YELLOW : FlxColor.WHITE));
			put(UndertaleUI.text(660, 540, 400, 'NO, LEAVE THE PRIZE', confirmYes ? FlxColor.WHITE : UndertaleUI.YELLOW));
			var mark:FlxSprite = put(UndertaleUI.heart(2));
			mark.setPosition(confirmYes ? 250 : 620, 548);
			put(UndertaleUI.text(230, 590, 820, backend.GameLines.at('bag_full', 3), UndertaleUI.GRAY, LEFT, 16));
			return;
		}
		if (cur == 8)
		{
			put(UndertaleUI.text(230, 454, 820, 'PRIZE: ${prize.name.toUpperCase()}', UndertaleUI.YELLOW));
			put(UndertaleUI.text(230, 494, 820, prize.text));
			put(UndertaleUI.text(230, 588, 820, backend.GameLines.at('bag_full', 4), UndertaleUI.GRAY, LEFT, 16));
		}
		else
		{
			var mine:ItemInfo = Items.info(bag[cur].id);
			put(UndertaleUI.text(230, 454, 820, mine.name.toUpperCase() + (bag[cur].on ? ' (IN USE)' : ''), UndertaleUI.YELLOW));
			put(UndertaleUI.text(230, 494, 820, mine.text));
		}
	}

	function swap()
	{
		var dropped:String = bag[cur].id;
		var ok:Bool = Items.swapFromNode(world, nodeId, cur, item);
		if (!ok)
		{
			FlxG.sound.play(Paths.sound('overworld/wrong'));
			close();
			return;
		}
		trace('bolsa llena: tirado $dropped, cogido $item');
		// la misma caja de siempre, ya con el objeto en la bolsa
		clear();
		full = false;
		got = true;
		buildSimple();
	}

	function updateFull()
	{
		if (confirming)
		{
			if (controls.justPressed('ow_left') || controls.justPressed('ow_right'))
			{
				confirmYes = !confirmYes;
				FlxG.sound.play(Paths.sound('cards/move'), 0.7);
				refresh();
			}
			else if (controls.justPressed('ow_accept') && confirmYes) swap();
			else if (controls.justPressed('ow_back') || controls.justPressed('ow_accept'))
			{
				confirming = false;
				FlxG.sound.play(Paths.sound('overworld/back'), 0.7);
				refresh();
			}
			return;
		}
		// fila de arriba: 0-3 y el premio (8); fila de abajo: 4-7
		var top:Array<Int> = [0, 1, 2, 3, 8];
		var low:Array<Int> = [4, 5, 6, 7];
		var inTop:Bool = top.contains(cur);
		var row:Array<Int> = inTop ? top : low;
		var col:Int = row.indexOf(cur);
		var next:Int = cur;
		if (controls.justPressed('ow_right')) next = row[(col + 1) % row.length];
		else if (controls.justPressed('ow_left')) next = row[(col + row.length - 1) % row.length];
		else if (controls.justPressed('ow_down') && inTop) next = low[Std.int(Math.min(col, low.length - 1))];
		else if (controls.justPressed('ow_up') && !inTop) next = top[col];
		if (next != cur)
		{
			cur = next;
			FlxG.sound.play(Paths.sound('cards/move'), 0.7);
			refresh();
			return;
		}
		if (controls.justPressed('ow_accept'))
		{
			if (cur == 8) leave();
			else
			{
				confirming = true;
				confirmYes = false;
				FlxG.sound.play(Paths.sound('cards/move'), 0.7);
				refresh();
			}
		}
		else if (controls.justPressed('ow_back')) leave();
	}

	function leave()
	{
		FlxG.sound.play(Paths.sound('overworld/back'), 0.7);
		close();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (opening)
		{
			opening = false;
			return;
		}
		if (full)
		{
			updateFull();
			return;
		}
		blink += elapsed;
		arrow.visible = UndertaleUI.blink(blink);
		if (controls.justPressed('ow_accept') || controls.justPressed('ow_back')) close();
	}
}
