package states.stages.objects;

import openfl.display.BitmapData;

/**
 * La oscuridad de Paranoia (23/12/2026, W4): cada fallo cierra la pantalla y el combo la abre. Es un negro con un agujero de borde suave
 * alrededor de tus flechas: cerrado del todo aun se ven ellas y las notas que estan llegando, no las que vienen de lejos. Con la carta
 * o el bloque verde no sale. `amount`: 0 abierta, 1 cerrada.
 */
@:access(states.PlayState)
class ClosingDark
{
	static inline final SIZE:Int = 512;
	/** Radio del agujero en el dibujo, y en pantalla con la pantalla abierta y cerrada. */
	static inline final HOLE:Float = 60;
	static inline final OPEN:Float = 1300;
	static inline final CLOSED:Float = 300;
	/** Lo que cierra un fallo y lo que abre cada nota (mas con mas combo). */
	static inline final MISS:Float = 0.16;
	static inline final HIT:Float = 0.008;

	public var amount(default, null):Float = 0;
	/** Lo deprisa que sigue a `amount` (`force` la sube: un apagon es de golpe). */
	var speed:Float = 5;

	var play:PlayState;
	var spr:FlxSprite;
	var shown:Float = 0;

	public function new(play:PlayState)
	{
		this.play = play;
		var bmp:BitmapData = new BitmapData(SIZE, SIZE, true, 0xFF000000);
		var reach:Int = Std.int(HOLE * 1.7);
		var mid:Int = Std.int(SIZE / 2);
		for (x in mid - reach...mid + reach)
			for (y in mid - reach...mid + reach)
			{
				var d:Float = Math.sqrt((x - mid) * (x - mid) + (y - mid) * (y - mid));
				var a:Float = FlxMath.bound((d - HOLE * 0.8) / (HOLE * 0.8), 0, 1);
				bmp.setPixel32(x, y, Std.int(255 * a * a * (3 - 2 * a)) << 24);
			}
		spr = new FlxSprite().loadGraphic(flixel.graphics.FlxGraphic.fromBitmapData(bmp));
		spr.antialiasing = true;
		spr.scrollFactor.set();
		spr.cameras = [play.camOther];
		spr.visible = false;
		play.add(spr);
	}

	public function miss()
		amount = Math.min(1, amount + MISS);

	public function hit()
		amount = Math.max(0, amount - HIT * (1 + Math.min(play.combo, 100) / 50));

	/** Los apagones (`Blackouts`): oscuridad puesta a mano, sin fallos ni combo de por medio, y al momento. */
	public function force(value:Float)
	{
		amount = value;
		speed = 24;
	}

	public function update(elapsed:Float)
	{
		var target:Float = play.distractionsHidden() ? 0 : amount;
		shown += (target - shown) * Math.min(1, elapsed * speed);
		spr.visible = shown > 0.01 && play.playerStrums != null && play.playerStrums.length > 3;
		if (!spr.visible) return;
		var first = play.playerStrums.members[0];
		var last = play.playerStrums.members[3];
		var x:Float = (first.x + last.x + last.width) / 2;
		var y:Float = first.y + first.height / 2 + (ClientPrefs.data.downScroll ? -170 : 170);
		// de lejos el agujero casi no encoge; cerca de cerrarse, se nota cada fallo
		var radius:Float = FlxMath.lerp(OPEN, CLOSED, Math.pow(shown, 0.55)) * (1 + 0.02 * Math.sin(Conductor.songPosition / 160));
		spr.scale.set(radius / HOLE, radius / HOLE);
		spr.setPosition(x - SIZE / 2, y - SIZE / 2);
		spr.alpha = Math.min(1, shown * 4);
	}
}
