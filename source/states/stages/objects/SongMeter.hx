package states.stages.objects;

import backend.CardLife;
import backend.Items;

/**
 * Un contador vertical junto a las flechas (24/12/2026, W10 en adelante): la bateria de Hito Mania, el ego, los rumores, la mecha de Ballistic,
 * el termometro, los aplausos. Es el calor de Launch Sequence hecho pieza suelta. Por dentro siempre cuenta lo mismo, **lo malo** (`level`, de 0 a
 * 100): a 100 se pierde. El dibujo puede llenarse con lo malo (`fills`, un termometro) o vaciarse (una bateria).
 *  - `worsen` / `improve`: lo empeora o lo mejora. Lo que empeora pasa por el dado de la carta amarilla.
 *  - Cada bloque amarillo mejora `BLOCK`. Un 1-Up lo deja a la mitad.
 *  - Wind-up Key: empieza con un 25 % a favor (`reserve`), que se gasta antes que nada y sale en dorado.
 *  - Lo peor que ha llegado va a `PlayState.gaugePeak` (mision 'gauge').
 */
@:access(states.PlayState)
class SongMeter
{
	public static inline final BLOCK:Float = 25;
	static inline final TUBE_X:Float = 31;
	static inline final TUBE_Y:Float = 88;
	static inline final TUBE_W:Float = 22;
	static inline final TUBE_H:Float = 224;

	/** Lo malo, de 0 a 100. */
	public var level(default, null):Float = 0;
	/** Desde aqui avisa: pita y tiembla. */
	public var warnAt:Float = 72;
	/** Al llegar a 100, justo antes de perder. */
	public var onFull:Void->Void;
	/** Lo que pone debajo; null, el porcentaje de lo que se ve. */
	public var label:Void->String;

	var play:PlayState;
	var fills:Bool;
	var good:FlxColor;
	var bad:FlxColor;
	var reserve:Float = 0;
	var shown:Float = 0;
	var frame:FlxSprite;
	var fill:FlxSprite;
	var extra:FlxSprite;
	var text:FlxText;
	var homeX:Float;
	var beep:Float = 0;
	var flash:Float = 0;

	/** `image`: el marco (84x320, con el tubo donde dicen las constantes). `left`: a la izquierda de la pantalla. `start`: lo malo al empezar. */
	public function new(play:PlayState, image:String, left:Bool, fills:Bool, good:FlxColor, bad:FlxColor, start:Float = 0)
	{
		this.play = play;
		this.fills = fills;
		this.good = good;
		this.bad = bad;
		level = shown = start;
		reserve = Items.windReserve();
		play.trackGauge(start);
		play.blockCounter = function(n:Int) improve(BLOCK * n);
		play.saveCounter = function():Dynamic return level;
		play.loadCounter = function(v:Dynamic) level = shown = v;
		play.itemRevive = function() level = Math.min(level, 50);

		homeX = left ? 26 : FlxG.width - 110;
		var y:Float = 170;
		fill = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		extra = new FlxSprite().makeGraphic(1, 1, 0xFFFFD24A);
		frame = new FlxSprite(homeX, y).loadGraphic(Paths.image(image));
		text = new FlxText(homeX - 20, y + frame.height + 2, frame.width + 40, '', 24);
		text.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		text.borderSize = 2;
		for (spr in [fill, extra, frame, text])
		{
			spr.cameras = [play.camHUD];
			spr.scrollFactor.set();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.visible = !ClientPrefs.data.hideHud;
			play.add(spr);
		}
		paint();
	}

	/** Lo empeora. Devuelve lo que ha subido de verdad. */
	public function worsen(amount:Float):Float
	{
		amount *= CardLife.roll();
		if (amount <= 0) return 0;
		flash = 0.35;
		if (reserve > 0)
		{
			var eaten:Float = Math.min(reserve, amount);
			reserve -= eaten;
			amount -= eaten;
		}
		return push(amount);
	}

	/** Lo que sube sin ser un golpe: sin dado ni reserva. */
	public function push(amount:Float):Float
	{
		var before:Float = level;
		level = FlxMath.bound(level + amount, 0, 100);
		play.trackGauge(level);
		checkFull();
		return level - before;
	}

	var wasFull:Bool = false;
	/** Donde se queda si un objeto para la muerte. */
	static inline final SAVED:Float = 80;

	/** A tope se pierde. Se mira en cada fotograma: si algo lo para (el Starman), se pierde en cuanto deje de pararlo, salvo que haya bajado. */
	function checkFull()
	{
		if (level < 100) wasFull = false;
		if (level < 100 || play.isDead || play.endingSong || play.practiceMode) return;
		if (!wasFull && onFull != null) onFull();
		wasFull = true;
		play.health = 0;
		if (play.health > 0 && play.itemShield <= 0) level = SAVED; // un objeto ha parado la muerte (Real Like, Dark Emerald...)
	}

	public function improve(amount:Float)
		level = Math.max(0, level - amount);

	public function update(elapsed:Float)
	{
		if (play.paused) return;
		checkFull();
		shown += (level - shown) * Math.min(1, elapsed * 8);
		flash = Math.max(0, flash - elapsed);
		paint();
		var danger:Bool = level >= warnAt && !play.endingSong && !play.isDead;
		frame.x = homeX + (danger ? FlxG.random.float(-2, 2) : 0);
		beep -= elapsed;
		if (danger && beep <= 0 && play.startedCountdown)
		{
			beep = level >= 88 ? 0.4 : 0.8;
			FlxG.sound.play(Paths.sound('danmaku/timeout'), 0.4);
		}
	}

	function paint()
	{
		var k:Float = shown / 100;
		var part:Float = fills ? k : 1 - k;
		fill.color = flash > 0 && Std.int(flash * 20) % 2 == 0 ? FlxColor.WHITE : FlxColor.interpolate(good, bad, FlxMath.bound(k, 0, 1));
		fill.scale.set(TUBE_W, Math.max(1, TUBE_H * part));
		fill.updateHitbox();
		fill.setPosition(frame.x + TUBE_X, frame.y + TUBE_Y + TUBE_H - fill.height);
		extra.visible = reserve > 0 && frame.visible;
		if (extra.visible)
		{
			extra.scale.set(5, TUBE_H * reserve / 100);
			extra.updateHitbox();
			extra.setPosition(frame.x + TUBE_X + TUBE_W + 10, frame.y + TUBE_Y + TUBE_H - extra.height);
		}
		text.text = label != null ? label() : Math.round(fills ? level : 100 - level) + '%';
	}
}
