package substates;

import backend.Cards;
import backend.MenuSfx;
import objects.HakureiStyle;
import objects.UndertaleUI;

/**
 * Las cartas en Freeplay (el usuario, 27/12/2026; tecla C en la lista de canciones): las ocho en fila, y ENTER pone o quita la elegida. Solo las que ya se
 * tienen; las demas, tapadas. Una como mucho, y aparte de la del mapa (Cards.freeplayCard). Los bloques «!» siguen sin salir en Freeplay.
 * Arriba y abajo eligen si la carta va con sus pegas o sin ellas (29/12/2026, Cards.freeplayFree): vale para todas y se recuerda. En el mapa, siempre con ellas.
 */
class FreeplayCardsSubState extends MusicBeatSubstate
{
	static inline final SCALE:Float = 3;
	static inline final GAP:Float = 24;
	static inline final CARDS_Y:Float = 226;
	static var current:Int = 0;

	var cards:Array<FlxSprite> = [];
	var frame:FlxSprite;
	var name:FlxText;
	var body:FlxText;
	var state:FlxText;
	/** Las pegas: el rotulo, ON y OFF, y debajo que quiere decir. */
	var drawbacks:FlxText;
	var answers:Array<FlxText> = [];
	var about:FlxText;
	var wait:Bool = true; // el fotograma en que se abre

	override function create()
	{
		super.create();
		var dim:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		dim.alpha = 0.78;
		dim.scrollFactor.set();
		add(dim);

		var title:FlxText = HakureiStyle.text(0, 120, FlxG.width, 'CARDS', 40, HakureiStyle.PINK);
		title.alignment = CENTER;
		add(title);
		var note:FlxText = HakureiStyle.text(0, 172, FlxG.width, 'one at a time, only for freeplay', 18, HakureiStyle.LIGHT);
		note.alignment = CENTER;
		add(note);

		var wide:Float = 38 * SCALE;
		var x:Float = (FlxG.width - Cards.ALL.length * wide - (Cards.ALL.length - 1) * GAP) / 2;
		frame = HakureiStyle.glow(Std.int(wide), Std.int(54 * SCALE), 18);
		add(frame);
		for (info in Cards.ALL)
		{
			var card:FlxSprite = UndertaleUI.card(x, CARDS_Y, Cards.has(info.id) ? info.id : 'locked', SCALE);
			x += wide + GAP;
			cards.push(card);
			add(card);
		}

		name = HakureiStyle.text(0, 430, FlxG.width, '', 30, FlxColor.WHITE);
		body = HakureiStyle.plain(0, 476, FlxG.width, '', 22, FlxColor.WHITE);
		state = HakureiStyle.text(0, 574, FlxG.width, '', 20, HakureiStyle.PINK);
		drawbacks = HakureiStyle.text(0, 612, 0, backend.GameLines.at('freeplay_cards', 0), 22, HakureiStyle.LIGHT);
		answers = [for (i in 0...2) HakureiStyle.text(0, 612, 0, backend.GameLines.at('freeplay_cards', i + 1), 22, FlxColor.WHITE)];
		var wideRow:Float = drawbacks.width + 22 + answers[0].width + 22 + answers[1].width;
		drawbacks.x = Math.round((FlxG.width - wideRow) / 2);
		answers[0].x = Math.round(drawbacks.x + drawbacks.width + 22);
		answers[1].x = Math.round(answers[0].x + answers[0].width + 22);
		for (text in [drawbacks].concat(answers)) add(text);
		about = HakureiStyle.plain(0, 645, FlxG.width, '', 18, HakureiStyle.LIGHT);
		for (text in [name, body, state, about])
		{
			text.alignment = CENTER;
			add(text);
		}

		for (spr in HakureiStyle.bar(FlxG.height - 34, 34, false)) add(spr);
		var bottom:FlxText = HakureiStyle.text(0, FlxG.height - 27, FlxG.width, '', 15, HakureiStyle.LIGHT);
		HakureiStyle.setMarkup(bottom, '#left/right# move   #enter# equip   #up/down# drawbacks   #esc# back');
		bottom.alignment = CENTER;
		add(bottom);

		var on:String = Cards.freeplayCard();
		if (on != null) for (i => info in Cards.ALL) if (info.id == on) current = i;
		refresh();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (wait)
		{
			wait = false;
			return;
		}
		if (controls.BACK)
		{
			MenuSfx.back();
			close();
			return;
		}
		if (controls.UI_LEFT_P || controls.UI_RIGHT_P)
		{
			current = FlxMath.wrap(current + (controls.UI_LEFT_P ? -1 : 1), 0, cards.length - 1);
			MenuSfx.move();
			refresh();
		}
		else if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			Cards.toggleFreeplayFree();
			MenuSfx.move();
			refresh();
		}
		else if (controls.ACCEPT)
		{
			if (Cards.toggleFreeplay(Cards.ALL[current].id)) MenuSfx.ok();
			else FlxG.sound.play(Paths.sound('touhou/menu_invalid'));
			refresh();
		}
	}

	function refresh()
	{
		var on:String = Cards.freeplayCard();
		for (i => card in cards)
		{
			card.y = CARDS_Y - (i == current ? 10 : 0);
			card.alpha = i == current || Cards.ALL[i].id == on ? 1 : 0.6;
		}
		frame.setPosition(cards[current].x - 18, cards[current].y - 18);
		var info:CardInfo = Cards.ALL[current];
		var owned:Bool = Cards.has(info.id);
		HakureiStyle.setText(name, owned ? info.name : '? ? ?');
		name.color = owned ? info.color : HakureiStyle.DIM;
		body.text = owned ? info.text : 'Press its switch on the map to get it.';
		HakureiStyle.setText(state, !owned ? '' : info.id == 'black' ? 'always on in freeplay' : info.id == on ? 'equipped' : '');
		var free:Bool = Cards.freeplayFree();
		for (i => answer in answers) answer.color = (i == 1) == free ? HakureiStyle.PINK : HakureiStyle.DIM;
		about.text = backend.GameLines.at('freeplay_cards', free ? 4 : 3);
	}
}
