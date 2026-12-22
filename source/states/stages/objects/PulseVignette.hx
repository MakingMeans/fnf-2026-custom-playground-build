package states.stages.objects;

import openfl.display.BitmapData;

/**
 * Viñeta de color que late con la musica (Mortal Dash y Space Girl; 22/12/2026): un degradado transparente en el centro y opaco en las
 * esquinas, dibujado una vez en blanco y teñido. Va en una camara entre el juego y el HUD (la `cinematicCam` de FunkyMurderStage) para que no
 * tape las flechas ni las notas. `pulse(fuerza)` la enciende de golpe y vuelve sola a `restAlpha`; `color` se mueve con el pulso hacia `hot`.
 */
class PulseVignette extends FlxSprite
{
	public var restAlpha:Float = 0;
	public var cold:FlxColor = 0xFF200000;
	public var hot:FlxColor = 0xFFFF4000;
	var kick:Float = 0;
	var shown:Float = 0;

	public function new(cam:FlxCamera)
	{
		super();
		loadGraphic(gradient());
		setGraphicSize(FlxG.width, FlxG.height);
		updateHitbox();
		antialiasing = true;
		scrollFactor.set();
		cameras = [cam];
		alpha = 0;
	}

	static function gradient():flixel.graphics.FlxGraphic
	{
		var w:Int = 320;
		var h:Int = 180;
		var bmp:BitmapData = new BitmapData(w, h, true, 0);
		for (y in 0...h)
			for (x in 0...w)
			{
				var dx:Float = (x + 0.5) / w * 2 - 1;
				var dy:Float = (y + 0.5) / h * 2 - 1;
				var d:Float = FlxMath.bound((Math.sqrt(dx * dx + dy * dy * 0.9) - 0.5) / 0.85, 0, 1);
				bmp.setPixel32(x, y, (Std.int(255 * d * d * (3 - 2 * d)) << 24) | 0xFFFFFF);
			}
		return flixel.graphics.FlxGraphic.fromBitmapData(bmp);
	}

	public function pulse(strength:Float)
		kick = Math.max(kick, strength);

	public function tick(elapsed:Float)
	{
		kick *= Math.exp(-elapsed * 4);
		shown += (restAlpha - shown) * Math.min(1, elapsed * 2.4);
		alpha = Math.min(1, shown + kick * 0.35);
		color = FlxColor.interpolate(cold, hot, Math.min(1, kick));
		visible = alpha > 0.01;
	}
}
