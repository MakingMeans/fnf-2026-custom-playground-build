package substates;

import backend.Cards;
import backend.Items;
import backend.MenuSfx;
import objects.HakureiStyle;
import objects.UndertaleUI;

/**
 * Las cartas en Freeplay (el usuario, 27/12/2026; tecla C en la lista de canciones): las ocho en fila; las que aun no se tienen, tapadas. Desde el 29/12/2026
 * se llevan todas las que se quiera, cada una como en el mapa (FULL) o solo con su parte buena (NO NERF): ENTER va pasando por no llevarla, FULL y NO NERF.
 * Debajo, los key items con efecto en una cancion que ya conoce su dueno (Items.FREEPLAY_KEYS), puestos o no. Va aparte de lo del mapa (`Cards.freeplayCards`,
 * `Items.freeplayKey`) y se recuerda. Los bloques «!» siguen sin salir en Freeplay.
 */
class FreeplayCardsSubState extends MusicBeatSubstate
{
	static inline final SCALE:Float = 3;
	static inline final GAP:Float = 24;
	static inline final CARDS_Y:Float = 166;
	static inline final KEYS_Y:Float = 398;
	/** Lo elegido: primero las cartas y despues los key items. */
	static var current:Int = 0;

	var cards:Array<FlxSprite> = [];
	var tags:Array<FlxText> = [];
	var keys:Array<{id:String, icon:FlxSprite, label:FlxText, state:FlxText}> = [];
	var frame:FlxSprite;
	var arrow:FlxText;
	var name:FlxText;
	var body:FlxText;
	var about:FlxText;
	var wait:Bool = true; // el fotograma en que se abre

	static inline function line(i:Int):String
		return backend.GameLines.at('freeplay_cards', i);

	override function create()
	{
		super.create();
		var dim:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		dim.alpha = 0.8;
		dim.scrollFactor.set();
		add(dim);

		var title:FlxText = HakureiStyle.text(0, 62, FlxG.width, 'CARDS', 40, HakureiStyle.PINK);
		var note:FlxText = HakureiStyle.text(0, 112, FlxG.width, line(0), 18, HakureiStyle.LIGHT);
		for (text in [title, note])
		{
			text.alignment = CENTER;
			add(text);
		}

		var wide:Float = 38 * SCALE;
		var x:Float = (FlxG.width - Cards.ALL.length * wide - (Cards.ALL.length - 1) * GAP) / 2;
		frame = HakureiStyle.glow(Std.int(wide), Std.int(54 * SCALE), 18);
		add(frame);
		for (info in Cards.ALL)
		{
			var card:FlxSprite = UndertaleUI.card(x, CARDS_Y, Cards.has(info.id) ? info.id : 'locked', SCALE);
			cards.push(card);
			add(card);
			var tag:FlxText = HakureiStyle.text(x - GAP / 2, CARDS_Y + 54 * SCALE + 8, wide + GAP, '', 20, FlxColor.WHITE);
			tag.alignment = CENTER;
			tags.push(tag);
			add(tag);
			x += wide + GAP;
		}
		makeKeys();

		name = HakureiStyle.text(0, 478, FlxG.width, '', 30, FlxColor.WHITE);
		body = HakureiStyle.plain(0, 522, FlxG.width, '', 22, FlxColor.WHITE);
		about = HakureiStyle.plain(0, 636, FlxG.width, '', 20, HakureiStyle.LIGHT);
		for (text in [name, body, about])
		{
			text.alignment = CENTER;
			add(text);
		}

		for (spr in HakureiStyle.bar(FlxG.height - 34, 34, false)) add(spr);
		var bottom:FlxText = HakureiStyle.text(0, FlxG.height - 27, FlxG.width, '', 15, HakureiStyle.LIGHT);
		HakureiStyle.setMarkup(bottom, keys.length > 0 ? line(9) : line(8));
		bottom.alignment = CENTER;
		add(bottom);

		current = Std.int(FlxMath.bound(current, 0, cards.length + keys.length - 1));
		#if debug
		// -fp-key <n>: abre con el key item n elegido (para las capturas)
		var at:Int = Sys.args().indexOf('-fp-key');
		if (at > -1 && at + 1 < Sys.args().length && keys.length > 0) current = cards.length + Std.parseInt(Sys.args()[at + 1]) % keys.length;
		#end
		refresh();
	}

	/** La fila de los key items: solo si alguno hace ya algo. */
	function makeKeys()
	{
		var ids:Array<String> = Items.FREEPLAY_KEYS.filter(Items.keyWorks);
		if (ids.length < 1) return;
		arrow = HakureiStyle.text(0, KEYS_Y + 10, 0, '>', 24, HakureiStyle.PINK);
		add(arrow);
		var wide:Float = -56;
		for (id in ids)
		{
			var info = Lambda.find(Items.KEY_ITEMS, entry -> entry.id == id);
			var key = {id: id, icon: UndertaleUI.item(0, KEYS_Y, id, 3), label: HakureiStyle.text(0, KEYS_Y + 11, 0, info.name, 22, FlxColor.WHITE),
				state: HakureiStyle.text(0, KEYS_Y + 11, 0, line(6), 22, HakureiStyle.PINK)};
			wide += key.icon.width + 12 + key.label.width + 16 + key.state.width + 56;
			keys.push(key);
			for (spr in [key.icon, key.label, key.state]) add(spr);
		}
		var x:Float = (FlxG.width - wide) / 2;
		for (key in keys)
		{
			key.icon.x = Math.round(x);
			key.label.x = Math.round(key.icon.x + key.icon.width + 12);
			key.state.x = Math.round(key.label.x + key.label.width + 16);
			x = key.state.x + key.state.width + 56;
		}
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
		var onKeys:Bool = current >= cards.length;
		if (controls.UI_LEFT_P || controls.UI_RIGHT_P)
		{
			var step:Int = controls.UI_LEFT_P ? -1 : 1;
			current = onKeys ? cards.length + FlxMath.wrap(current - cards.length + step, 0, keys.length - 1) : FlxMath.wrap(current + step, 0, cards.length - 1);
			MenuSfx.move();
			refresh();
		}
		else if ((controls.UI_UP_P || controls.UI_DOWN_P) && keys.length > 0)
		{
			current = onKeys ? Std.int((current - cards.length + 0.5) * cards.length / keys.length) : cards.length + Std.int(current * keys.length / cards.length);
			MenuSfx.move();
			refresh();
		}
		else if (controls.ACCEPT)
		{
			if (change()) MenuSfx.ok();
			else FlxG.sound.play(Paths.sound('touhou/menu_invalid'));
			refresh();
		}
	}

	/** ENTER: la carta pasa de no llevarla a FULL, a NO NERF y a no llevarla; el key item, puesto o no. false si no se puede. */
	function change():Bool
	{
		if (current >= cards.length) return Items.toggleFreeplayKey(keys[current - cards.length].id);
		var id:String = Cards.ALL[current].id;
		if (!Cards.canFreeplay(id)) return false;
		var on:Bool = Cards.freeplayCards().contains(id);
		var free:Bool = Cards.freeplayFree(id);
		if (on && !free) Cards.toggleFreeplayFree(id);
		else
		{
			if (free) Cards.toggleFreeplayFree(id); // al volver a ponerla, FULL
			Cards.toggleFreeplay(id);
		}
		return true;
	}

	function refresh()
	{
		var on:Array<String> = Cards.freeplayCards();
		for (i => card in cards)
		{
			var id:String = Cards.ALL[i].id;
			var black:Bool = id == 'black' && Cards.has(id); // alli vale siempre, sin ponersela
			card.y = CARDS_Y - (i == current ? 10 : 0);
			card.alpha = i == current || black || on.contains(id) ? 1 : 0.5;
			HakureiStyle.setText(tags[i], black ? line(5) : !on.contains(id) ? '' : line(Cards.freeplayFree(id) ? 2 : 1));
			tags[i].color = black || Cards.freeplayFree(id) ? HakureiStyle.PINK : FlxColor.WHITE;
		}
		for (i => key in keys)
		{
			var active:Bool = Items.freeplayKey(key.id);
			var here:Bool = current - cards.length == i;
			HakureiStyle.setText(key.state, line(active ? 5 : 6));
			key.state.color = active ? HakureiStyle.PINK : HakureiStyle.DIM;
			key.icon.alpha = key.label.alpha = here || active ? 1 : 0.55;
			if (here) arrow.x = key.icon.x - 26;
		}
		frame.visible = current < cards.length;
		if (arrow != null) arrow.visible = !frame.visible;
		if (!frame.visible)
		{
			var key = keys[current - cards.length];
			HakureiStyle.setText(name, key.label.text);
			name.color = FlxColor.WHITE;
			body.text = Items.keyEffect(key.id);
			about.text = '';
			return;
		}
		frame.setPosition(cards[current].x - 18, cards[current].y - 18);
		var info:CardInfo = Cards.ALL[current];
		var owned:Bool = Cards.has(info.id);
		HakureiStyle.setText(name, owned ? info.name : '? ? ?');
		name.color = owned ? info.color : HakureiStyle.DIM;
		body.text = owned ? info.text : line(7);
		about.text = !on.contains(info.id) ? '' : line(Cards.freeplayFree(info.id) ? 4 : 3);
	}
}
