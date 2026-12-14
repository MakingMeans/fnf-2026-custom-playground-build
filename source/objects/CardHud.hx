package objects;

import backend.Cards;

/**
 * Las cartas que se llevan en la cancion, en pequeno en la esquina de abajo a la izquierda: salen al empezar, se esconden y
 * vuelven un momento cuando una hace algo (la amarilla avisa, la cafe salva). Va en camOther y no tapa ninguna flecha.
 */
class CardHud extends FlxSpriteGroup
{
	static inline final SCALE:Int = 2;
	static inline final GAP:Float = 10;
	static inline final FIRST_SHOW:Float = 4;
	static inline final USE_SHOW:Float = 2.4;

	var cards:Map<String, FlxSprite> = [];
	var time:Float = FIRST_SHOW; // lo que queda a la vista
	var slide:Float = 0; // 0 escondidas, 1 fuera
	var used:String = null;
	var useTime:Float = 0;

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
		scrollFactor.set();
		place();
	}

	/** La carta hace su efecto: salta a la vista. `spent` = se gasta en esta cancion (se queda en gris). */
	public function use(id:String, ?spent:Bool = false)
	{
		var card:FlxSprite = cards.get(id);
		if (card == null) return;
		time = Math.max(time, USE_SHOW);
		used = id;
		useTime = 0;
		if (spent) card.color = 0xFF666670;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time -= elapsed;
		slide = FlxMath.bound(slide + (time > 0 ? elapsed : -elapsed) / 0.3, 0, 1);
		useTime += elapsed;
		place();
	}

	function place()
	{
		visible = slide > 0;
		for (id => card in cards)
		{
			var y:Float = FlxG.height - (card.height + GAP * 2) * FlxEase.quadOut(slide);
			if (id == used && useTime < 0.6) y -= Math.abs(Math.sin(useTime / 0.3 * Math.PI)) * 26;
			card.y = Math.round(y);
		}
	}
}
