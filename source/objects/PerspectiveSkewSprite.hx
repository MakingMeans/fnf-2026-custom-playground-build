package objects;

import flixel.FlxCamera;
import flixel.addons.effects.FlxSkewedSprite;
import flixel.math.FlxPoint;

/**
 * Suelo, techo o pared "en perspectiva" de FPS Plus (graphics/PerspectiveSkewSprite.hx, a su vez de V-Slice): la imagen se
 * inclina y se estira entre dos puntos, cada uno con su scrollFactor, y al moverse la camara el fondo y el frente van a
 * distinta velocidad. `bottom` es el punto de cerca (abajo, o un lado con `vertical`) y `top`, el de lejos.
 * Se calcula al dibujar, con la camara ya en su sitio.
 */
class PerspectiveSkewSprite extends FlxSkewedSprite
{
	public var vertical:Bool;
	public var bottom:FlxPoint;
	public var top:FlxPoint;
	public var bottomScroll:Float;
	public var topScroll:Float;

	public function new(graphic:flixel.system.FlxAssets.FlxGraphicAsset, vertical:Bool = false)
	{
		super(0, 0, graphic);
		this.vertical = vertical;
		matrixExposed = true;
		bottom = FlxPoint.get();
		top = FlxPoint.get();
		bottomScroll = topScroll = 1;
	}

	public function setPoints(bottomX:Float, bottomY:Float, bottomScroll:Float, topX:Float, topY:Float, topScroll:Float):PerspectiveSkewSprite
	{
		bottom.set(bottomX, bottomY);
		top.set(topX, topY);
		this.bottomScroll = bottomScroll;
		this.topScroll = topScroll;
		return this;
	}

	/** El scrollFactor que toca a esa altura (o a esa x, si es una pared), para lo que va apoyado encima. */
	public function scrollAt(pos:Float):Float
	{
		var from:Float = vertical ? top.x : top.y;
		var to:Float = vertical ? bottom.x : bottom.y;
		if (pos <= from) return topScroll;
		if (pos >= to) return bottomScroll;
		return topScroll + (bottomScroll - topScroll) * (pos - from) / (to - from);
	}

	override function drawComplex(camera:FlxCamera):Void
	{
		var bottomX:Float = bottom.x + camera.scroll.x * (scrollFactor.x - bottomScroll);
		var bottomY:Float = bottom.y + camera.scroll.y * (scrollFactor.y - bottomScroll);
		var distX:Float = top.x + camera.scroll.x * (scrollFactor.x - topScroll) - bottomX;
		var distY:Float = top.y + camera.scroll.y * (scrollFactor.y - topScroll) - bottomY;

		if (vertical)
		{
			transformMatrix.setTo(-distX / width, -distY / width, 0, 1, distX / 2, distY / 2);
			setPosition(bottomX - width / 2, bottomY - height / 2);
		}
		else
		{
			distY += height;
			transformMatrix.setTo(1, 0, -distX / height, 1 - distY / height, distX / 2, distY / 2);
			setPosition(bottomX - width / 2, bottomY - height);
		}
		super.drawComplex(camera);
	}

	/** Inclinada, su caja no dice donde se ve. */
	override public function isOnScreen(?camera:FlxCamera):Bool return true;

	override function destroy():Void
	{
		bottom = flixel.util.FlxDestroyUtil.put(bottom);
		top = flixel.util.FlxDestroyUtil.put(top);
		super.destroy();
	}
}
