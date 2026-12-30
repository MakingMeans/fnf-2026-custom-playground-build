package states.stages.objects;

import backend.CardLife;
import backend.Items;

/**
 * Un contador vertical junto a las flechas (24/12/2026, W10 en adelante): la bateria de Hito Mania, el ego, los rumores, la mecha de Ballistic,
 * el termometro, los aplausos. Es el calor de Launch Sequence hecho pieza suelta. Por dentro siempre cuenta lo mismo, **lo malo** (`level`, de 0 a
 * 100): a 100 se pierde. El dibujo puede llenarse con lo malo (`fills`, un termometro) o vaciarse (una bateria). Lo pinta `RageBar`, la barra de rabia
 * de Whitty.
 *  - `worsen` / `improve`: lo empeora o lo mejora. Lo que empeora pasa por el dado de la carta amarilla.
 *  - Cada bloque amarillo mejora `BLOCK`. Un 1-Up lo deja a la mitad.
 *  - Wind-up Key: empieza con un 25 % a favor (`reserve`), que se gasta antes que nada y sale en dorado.
 *  - Lo peor que ha llegado va a `PlayState.gaugePeak` (mision 'gauge').
 */
@:access(states.PlayState)
class SongMeter
{
	public static inline final BLOCK:Float = 25;
	/** Llena hasta aqui, el icono se enciende. */
	static inline final LIT:Float = 0.72;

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
	var icon:String;
	var reserve:Float = 0;
	var shown:Float = 0;
	var bar:RageBar;
	var beep:Float = 0;
	var flash:Float = 0;

	/** `color` e `icon`: los de `RageBar`. `left`: a la izquierda de la pantalla. `start`: lo malo al empezar. */
	public function new(play:PlayState, color:String, icon:String, left:Bool, fills:Bool, start:Float = 0)
	{
		this.play = play;
		this.fills = fills;
		this.icon = icon;
		level = shown = start;
		reserve = Items.windReserve();
		play.trackGauge(start);
		play.blockCounter = function(n:Int) improve(BLOCK * n);
		play.saveCounter = function():Dynamic return level;
		play.loadCounter = function(v:Dynamic) level = shown = v;
		play.itemRevive = function() level = Math.min(level, 50);

		bar = new RageBar(play, color, icon, left);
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

	/** Lo que sube el solo (el miedo de Fight or Flight; el termometro de Thermal Shock): sin dado ni parpadeo, pero la Wind-up Key se lo come antes. */
	public function climb(amount:Float)
	{
		var eaten:Float = Math.min(reserve, amount);
		reserve -= eaten;
		push(amount - eaten);
	}

	/** Lo que sube sin ser un golpe: sin dado ni reserva. */
	public function push(amount:Float):Float
	{
		var before:Float = level;
		level = FlxMath.bound(level + amount, 0, 100);
		if (level > 99.999) level = 100; // treinta veces 100/30 no llegan a 100 por el redondeo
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
		var danger:Bool = level >= warnAt && !play.endingSong && !play.isDead;
		paint(danger);
		beep -= elapsed;
		if (danger && beep <= 0 && play.startedCountdown)
		{
			beep = level >= 88 ? 0.4 : 0.8;
			FlxG.sound.play(Paths.sound('danmaku/timeout'), 0.4);
		}
	}

	function paint(danger:Bool = false)
	{
		var part:Float = fills ? shown / 100 : 1 - shown / 100;
		// el corazon de Whitty se enciende al ir a explotar y la pila se apaga al quedarse sin carga; los demas, encendidos con la barra casi llena
		var lit:Bool = icon == 'battery' ? !danger : part >= LIT;
		bar.paint(part, label != null ? label() : Math.round(fills ? level : 100 - level) + '%', lit, danger, reserve / 100, flash > 0 && Std.int(flash * 20) % 2 == 0);
	}
}
