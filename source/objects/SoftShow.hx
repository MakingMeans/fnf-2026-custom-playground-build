package objects;

/**
 * Nada aparece ni se va de golpe (el usuario, 30/12/2026): lo que sale en medio de una cancion entra y sale con una transicion corta. `step` es cuanto se ve
 * (de 0 a 1) y cada uno decide que hacer con ello (crecer, deslizarse); `fade` es para lo que solo se funde.
 */
class SoftShow
{
	public static inline final TIME:Float = 0.18;

	/** Lo que se ve ahora, un fotograma despues. */
	public static inline function step(now:Float, on:Bool, elapsed:Float, time:Float = TIME):Float
		return FlxMath.bound(now + (on ? elapsed : -elapsed) / time, 0, 1);

	/** Un texto o un dibujo que solo se funde: se llama en cada fotograma. */
	public static function fade(spr:FlxSprite, on:Bool, elapsed:Float, time:Float = TIME)
	{
		var at:Float = step(spr.visible ? spr.alpha : 0, on, elapsed, time);
		spr.alpha = at;
		spr.visible = at > 0;
	}

	/** De pequeno a su tamano, pasandose un poco: para multiplicar la escala. */
	public static inline function pop(at:Float, from:Float = 0.5):Float
		return from + (1 - from) * flixel.tweens.FlxEase.backOut(at);
}
