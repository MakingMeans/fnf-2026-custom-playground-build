package objects;

import backend.Cards;

/**
 * Las cartas y los objetos que se llevan en la cancion, en pequeno en la esquina de abajo a la izquierda: salen al empezar, se
 * esconden y vuelven un momento cuando uno hace algo (la amarilla avisa, la cafe y el 1-Up salvan). Va en camOther y no tapa
 * ninguna flecha. En Freeplay pueden ir las siete a la vez: caben en esa esquina.
 */
class CardHud extends FlxSpriteGroup
{
	static inline final SCALE:Int = 2;
	static inline final GAP:Float = 10;
	static inline final FIRST_SHOW:Float = 4;
	static inline final USE_SHOW:Float = 2.4;
	static inline final TIP_SHOW:Float = 6;

	/** Cuanto mas arriba van, si la cancion tiene algo en esa esquina (los corazones de SteamUnlocked). */
	public var lift:Float = 0;

	var cards:Map<String, FlxSprite> = [];
	var time:Float = FIRST_SHOW; // lo que queda a la vista
	var slide:Float = 0; // 0 escondidas, 1 fuera
	var items:Array<{id:String, spr:FlxSprite, spent:Bool}> = [];
	var used:FlxSprite = null;
	var useTime:Float = 0;
	/** El que parpadea mientras dura su efecto (Starman, P-Switch) y lo que le queda. */
	var flicker:FlxSprite = null;
	var flickerTime:Float = 0;
	/** El aviso de un efecto propio de la cancion y la carta a la que acompana (ver `tell`). */
	var tip:FlxText = null;
	var tipBack:FlxSprite = null; // fondo oscuro: en Prey, sobre el escenario, el texto solo no se leia
	var tipCard:FlxSprite = null;

	public function new()
	{
		super();
		var x:Float = GAP * 2;
		for (id in Cards.active)
		{
			if (Cards.info(id) == null) continue;
			var card:FlxSprite = new FlxSprite(x, 0);
			card.frames = Paths.getSparrowAtlas('cards/cards');
			card.animation.addByPrefix('card', id + '0', 1, false);
			card.animation.play('card');
			card.antialiasing = false;
			card.scale.set(SCALE, SCALE);
			card.updateHitbox();
			x += card.width + GAP;
			cards.set(id, card);
			add(card);
		}
		for (id in backend.Items.active)
		{
			if (backend.Items.info(id) == null) continue;
			var icon:FlxSprite = UndertaleUI.item(x, 0, id, 4);
			x += icon.width + GAP;
			items.push({id: id, spr: icon, spent: false});
			add(icon);
		}
		scrollFactor.set();
		place();
	}

	/** Un objeto hace su efecto y se gasta: salta a la vista y se queda en gris. */
	public function useItem(id:String)
	{
		var item = Lambda.find(items, entry -> entry.id == id && !entry.spent);
		if (item == null) return;
		item.spent = true;
		item.spr.color = 0xFF666670;
		jump(item.spr);
	}

	/** Los objetos ya gastados (en gris), con los repetidos. */
	public function spentItems():Array<String>
		return [for (entry in items) if (entry.spent) entry.id];

	/** Al volver con la jeringa: los que ya estaban gastados siguen en gris, sin saltar. */
	public function markSpent(ids:Array<String>)
	{
		for (id in ids)
		{
			var item = Lambda.find(items, entry -> entry.id == id && !entry.spent);
			if (item == null) continue;
			item.spent = true;
			item.spr.color = 0xFF666670;
		}
	}

	/** Un objeto que actua sin gastarse (la baya roja cura): salta a la vista. */
	public function pingItem(id:String)
	{
		var item = Lambda.find(items, entry -> entry.id == id);
		if (item != null) jump(item.spr);
	}

	/** Un objeto que dura unos segundos (Starman, P-Switch): se gasta, se queda a la vista y parpadea mientras dura. */
	public function flickerItem(id:String, seconds:Float)
	{
		var item = Lambda.find(items, entry -> entry.id == id && !entry.spent);
		if (item == null) return;
		useItem(id);
		if (flicker != null) flicker.visible = true;
		flicker = item.spr;
		flickerTime = seconds;
		time = Math.max(time, seconds);
	}

	/** Un objeto que se queda avisando hasta el final (Plan C: el siguiente fallo mata): no se esconde y late en rojo. Se llama cada fotograma. */
	public function alarm(id:String)
	{
		var item = Lambda.find(items, entry -> entry.id == id && entry.spent);
		if (item == null) return;
		time = Math.max(time, 0.5);
		item.spr.color = FlxColor.interpolate(0xFFD03030, 0xFFFFA0A0, 0.5 + 0.5 * Math.sin(Conductor.songPosition / Conductor.crochet * Math.PI));
	}

	/** La carta hace su efecto: salta a la vista. `spent` = se gasta en esta cancion (se queda en gris). Si lo que actua es un objeto que la presta, salta el. */
	public function use(id:String, ?spent:Bool = false)
	{
		var card:FlxSprite = cards.get(id);
		if (card == null)
		{
			var lender:String = backend.Items.lender(id);
			if (lender != null) pingItem(lender);
			return;
		}
		jump(card);
		if (spent) card.color = 0xFF666670;
	}

	/** Aviso al empezar de una carta que en esta cancion hace algo propio (la azul en Prey, 23/12/2026): los iconos salen TIP_SHOW s
		con el texto a la derecha, y se va con ellos. Lo llama el escenario en createPost o, si hay intro, cuando sale su HUD. Sin la
		carta, nada. */
	public function tell(id:String, text:String)
	{
		var card:FlxSprite = cards.get(id);
		if (card == null || tip != null) return;
		var right:Float = 0;
		for (spr in members) right = Math.max(right, spr.x + spr.width);
		tip = new FlxText(right + GAP * 2, 0, 0, text, 22);
		tip.setFormat(Paths.font('vcr.ttf'), 22, FlxColor.interpolate(Cards.info(id).color, FlxColor.WHITE, 0.45), LEFT);
		tipBack = new FlxSprite(right + GAP).makeGraphic(Std.int(tip.width + GAP * 2), Std.int(tip.height + GAP), 0xD0101018);
		tipCard = card;
		add(tipBack);
		add(tip);
		time = Math.max(time, TIP_SHOW);
		place();
	}

	function jump(spr:FlxSprite)
	{
		time = Math.max(time, USE_SHOW);
		used = spr;
		useTime = 0;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// los segundos a la vista cuentan desde que suena la cancion: con una intro larga (SteamUnlocked) no llegaban a verse
		if (PlayState.instance != null && PlayState.instance.startingSong) return;
		time -= elapsed;
		slide = FlxMath.bound(slide + (time > 0 ? elapsed : -elapsed) / 0.3, 0, 1);
		useTime += elapsed;
		if (flicker != null)
		{
			flickerTime -= elapsed;
			flicker.visible = flickerTime <= 0 || Std.int(flickerTime * 8) % 2 == 0;
			if (flickerTime <= 0) flicker = null;
		}
		place();
	}

	function place()
	{
		visible = slide > 0;
		for (card in members)
		{
			if (card == tip || card == tipBack) continue;
			var y:Float = FlxG.height - (card.height + GAP * 2 + lift) * FlxEase.quadOut(slide);
			if (card == used && useTime < 0.6) y -= Math.abs(Math.sin(useTime / 0.3 * Math.PI)) * 26;
			card.y = Math.round(y);
		}
		if (tip == null) return;
		tip.y = Math.round(tipCard.y + (tipCard.height - tip.height) / 2);
		tipBack.y = tip.y - GAP / 2;
		if (time > 0 || slide > 0) return;
		for (spr in [tipBack, tip]) // solo al empezar: luego la carta vuelve sola
		{
			remove(spr, true);
			spr.destroy();
		}
		tip = null;
		tipBack = null;
	}
}
