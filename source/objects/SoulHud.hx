package objects;

import backend.BlackNotes;
import backend.Souls;

/**
 * Jugando SOUL (25/12/2026): un borde del color del alma y, en la esquina de abajo a la derecha, un corazon por cada flecha negra que aun se puede fallar.
 * Se apagan de uno en uno; pasado el limite, el borde se queda gris: ya no te oye (la cancion sigue).
 */
class SoulHud extends FlxSpriteGroup
{
	static inline final EDGE:Int = 6;
	static inline final SCALE:Float = 2;
	static final LOST:FlxColor = 0xFF55555E;

	var color_:FlxColor;
	var edges:Array<FlxSprite> = [];
	var hearts:Array<FlxSprite> = [];
	var shown:Int = 0;
	var time:Float = 0;

	public function new(soul:String)
	{
		super();
		color_ = Souls.color(soul);
		for (side in [[0, 0, FlxG.width, EDGE], [0, FlxG.height - EDGE, FlxG.width, EDGE], [0, EDGE, EDGE, FlxG.height - EDGE * 2], [FlxG.width - EDGE, EDGE, EDGE, FlxG.height - EDGE * 2]])
		{
			var edge:FlxSprite = new FlxSprite(side[0], side[1]).makeGraphic(1, 1, FlxColor.WHITE);
			edge.scale.set(side[2], side[3]);
			edge.updateHitbox();
			edge.color = color_;
			edges.push(edge);
			add(edge);
		}
		for (i in 0...BlackNotes.LIMIT)
		{
			var heart:FlxSprite = Souls.heart(color_, SCALE);
			heart.setPosition(FlxG.width - EDGE - 14 - (i + 1) * (heart.width + 8), FlxG.height - EDGE - 12 - heart.height);
			hearts.push(heart);
			add(heart);
		}
		scrollFactor.set();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		var lit:Bool = BlackNotes.connected();
		for (edge in edges) edge.alpha = lit ? 0.6 + 0.2 * Math.sin(time * 2.5) : 0.5;
		if (shown == BlackNotes.missed) return;
		while (shown < BlackNotes.missed)
		{
			shown++;
			if (shown <= hearts.length) dim(hearts[hearts.length - shown]);
			else if (shown == hearts.length + 1) lose();
		}
	}

	function dim(heart:FlxSprite)
	{
		heart.setColorTransform(0, 0, 0, 1, 60, 60, 68);
		heart.scale.set(SCALE * 1.7, SCALE * 1.7);
		FlxTween.tween(heart.scale, {x: SCALE, y: SCALE}, 0.3, {ease: FlxEase.quadOut});
	}

	function lose()
	{
		for (edge in edges) edge.color = LOST;
		FlxG.sound.play(Paths.sound('dustin/undertale/snd_break2'), 0.5);
	}
}
