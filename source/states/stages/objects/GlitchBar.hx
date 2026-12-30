package states.stages.objects;

import flixel.group.FlxSpriteGroup;

/**
 * La interferencia que tapa las notas en Unbeatable (`w14/glitch0` a `2`), con entrada y salida (el usuario, 30/12/2026: nada aparece de golpe). El dibujo va en
 * diez columnas: cada una nace como una raya fina que se corre a su sitio y se abre, a destiempo; mientras dura tiembla y cambia de trozo; y al irse se aplasta
 * hasta la raya y se apaga, como un televisor viejo.
 */
class GlitchBar extends FlxSpriteGroup
{
	static inline final COLUMNS:Int = 10;
	static inline final OPEN:Float = 0.18;
	static inline final CLOSE:Float = 0.16;
	/** Lo mas que se retrasa una columna, al entrar y al salir. */
	static inline final STAGGER:Float = 0.16;
	/** Lo que tarda en irse entera. */
	static inline final LEAVE:Float = CLOSE + STAGGER;
	static inline final LINE:Float = 0.05;
	static inline final SHIVER:Float = 0.07;

	var parts:Array<FlxSprite> = [];
	var homes:Array<Float> = [];
	var starts:Array<Float> = [];
	var ends:Array<Float> = [];
	var slides:Array<Float> = [];
	var time:Float = 0;
	var life:Float = 0;
	var shiver:Float = 0;

	public function new(images:Int)
	{
		super();
		for (i in 0...COLUMNS)
		{
			var part:FlxSprite = new FlxSprite();
			var graphic = Paths.image('w14/glitch0');
			part.loadGraphic(graphic, true, Std.int(graphic.width / COLUMNS), graphic.height);
			for (n in 1...images) Paths.image('w14/glitch$n');
			part.antialiasing = false;
			parts.push(part);
			homes.push(i * graphic.width / COLUMNS - graphic.width / 2);
			add(part);
		}
		this.images = images;
		scrollFactor.set();
		kill();
	}

	var images:Int;

	/** Sale con el centro en (x, y) y dura `life` segundos, contando lo que tarda en abrirse y en irse. */
	public function start(x:Float, y:Float, life:Float)
	{
		revive();
		setPosition(x, y);
		this.life = life;
		time = shiver = 0;
		var image:Int = FlxG.random.int(0, images - 1);
		for (i => part in parts)
		{
			starts[i] = FlxG.random.float(0, STAGGER);
			ends[i] = FlxG.random.float(0, STAGGER);
			slides[i] = FlxG.random.float(-90, 90);
			show(part, image, i);
			part.visible = false;
		}
	}

	function show(part:FlxSprite, image:Int, column:Int)
	{
		var graphic = Paths.image('w14/glitch$image');
		if (part.graphic != graphic) part.loadGraphic(graphic, true, Std.int(graphic.width / COLUMNS), graphic.height);
		part.animation.frameIndex = column;
	}

	/** Fuera ya, pero cerrandose. */
	public function leave()
		life = Math.min(life, time + LEAVE);

	public function run(elapsed:Float)
	{
		if (!exists) return;
		time += elapsed;
		if (time >= life)
		{
			kill();
			return;
		}
		shiver -= elapsed;
		var jump:Bool = shiver <= 0;
		if (jump) shiver = SHIVER;
		for (i => part in parts)
		{
			var open:Float = FlxMath.bound((time - starts[i]) / OPEN, 0, 1);
			var close:Float = FlxMath.bound((life - time - ends[i]) / CLOSE, 0, 1);
			part.visible = open > 0 && close > 0;
			if (!part.visible) continue;
			var slide:Float = slides[i] * (1 - FlxEase.quadOut(Math.min(1, open * 2))) - slides[i] * FlxEase.quadIn(1 - close) * 0.5;
			// la primera mitad, solo la raya corriendose a su sitio; la segunda, se abre
			part.scale.y = Math.max(LINE, Math.min(open < 0.5 ? LINE : FlxEase.backOut((open - 0.5) * 2), close));
			part.x = x + homes[i] + slide;
			if (!jump) continue;
			part.y = y - part.frameHeight / 2 + FlxG.random.float(-5, 5);
			if (ClientPrefs.data.flashing && FlxG.random.bool(12)) show(part, FlxG.random.int(0, images - 1), i); // otro trozo, en su misma columna
		}
	}
}
