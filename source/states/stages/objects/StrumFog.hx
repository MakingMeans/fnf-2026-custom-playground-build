package states.stages.objects;

import openfl.display.BitmapData;
import flixel.math.FlxRandom;
import openfl.display.GradientType;
import openfl.display.Shape;
import openfl.geom.Matrix;

/**
 * Niebla oscura que tapa a ratos las flechas del jugador (mecanica de "cubrir", 21/12/2026: Promenade y Godrays, las dos de
 * Entity en W2; docs/specs/songs.md). Una nube de manchas oscuras dibujada una vez (gradientes radiales, sin imagen), puesta en
 * camHUD sobre las flechas del jugador y las notas que se acercan, que se mueve despacio y sube y baja de opacidad segun
 * `intensity` (0 a 1). El escenario la maneja desde `update(elapsed, intensity)`; con la carta o el bloque verde no sale
 * (`PlayState.distractionsHidden`). Nunca es del todo opaca (`MAX_ALPHA`): las notas se adivinan debajo y se puede jugar.
 */
@:access(states.PlayState)
class StrumFog extends FlxSprite
{
	/** La opacidad mas alta, con la niebla al maximo. */
	public static inline final MAX_ALPHA:Float = 0.86;
	/** Lo que se pasa de largo por encima de las flechas (por el lado de donde vienen las notas se alarga mas). */
	static inline final HEIGHT:Int = 440;

	var play:PlayState;
	var placed:Bool = false;
	var homeX:Float = 0;
	var homeY:Float = 0;
	var time:Float = 0;

	public function new(play:PlayState)
	{
		super();
		this.play = play;
		scrollFactor.set();
		cameras = [play.camHUD];
		antialiasing = ClientPrefs.data.antialiasing;
		alpha = 0;
		visible = false;
	}

	/** Pinta la nube del ancho de las flechas y la deja puesta (hace falta que ya existan: cuenta atras empezada). */
	function place():Bool
	{
		var strums = play.playerStrums.members;
		if (strums.length < 4 || strums[0] == null) return false;
		var left:Float = FlxG.width, right:Float = 0;
		for (strum in strums)
		{
			left = Math.min(left, strum.x);
			right = Math.max(right, strum.x + strum.width);
		}
		var width:Int = Std.int(right - left) + 360;
		makeCloud(width, HEIGHT);
		var down:Bool = ClientPrefs.data.downScroll;
		homeX = left - 180;
		// centrada un poco hacia donde vienen las notas: por abajo con el scroll arriba, por arriba con el scroll abajo
		homeY = strums[0].y + strums[0].height / 2 - HEIGHT / 2 + (down ? -110 : 110);
		placed = true;
		return true;
	}

	function makeCloud(width:Int, height:Int)
	{
		var bmp:BitmapData = new BitmapData(width, height, true, 0);
		var shape:Shape = new Shape();
		var random:FlxRandom = new FlxRandom(2112);
		var blobs:Int = Std.int(width / 38);
		for (i in 0...blobs)
		{
			var r:Float = random.float(70, 150);
			var cx:Float = random.float(r * 0.4, width - r * 0.4);
			var cy:Float = random.float(height * 0.22, height * 0.78);
			var m:Matrix = new Matrix();
			m.createGradientBox(r * 2, r * 2, 0, cx - r, cy - r);
			shape.graphics.clear();
			shape.graphics.beginGradientFill(GradientType.RADIAL, [0x0C0414, 0x1A0A28], [random.float(0.55, 0.85), 0], [0, 255], m);
			shape.graphics.drawCircle(cx, cy, r);
			shape.graphics.endFill();
			bmp.draw(shape);
		}
		loadGraphic(bmp);
	}

	/** `intensity`: 0 = nada, 1 = la niebla entera. */
	public function follow(elapsed:Float, intensity:Float)
	{
		if (play.distractionsHidden()) intensity = 0;
		if (!placed && (intensity <= 0 || !place()))
		{
			visible = false;
			return;
		}
		time += elapsed;
		alpha = MAX_ALPHA * FlxMath.bound(intensity, 0, 1) * (0.93 + 0.07 * Math.sin(time * 2.3));
		visible = alpha > 0.01;
		if (!visible) return;
		// la nube se mece sola: a un lado y a otro, y respira un poco
		x = homeX + Math.sin(time * 0.7) * 34;
		y = homeY + Math.cos(time * 0.5) * 12;
	}

	override function destroy()
	{
		play = null;
		super.destroy();
	}
}
