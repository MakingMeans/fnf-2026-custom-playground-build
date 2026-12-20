package objects.danmaku;

import flixel.graphics.frames.FlxAtlasFrames;

/** Sprite del campo del danmaku colocado por su centro (cx, cy). */
class DmSprite extends FlxSprite
{
	public var cx:Float = 0;
	public var cy:Float = 0;

	public function new(frames:FlxAtlasFrames)
	{
		super();
		this.frames = frames;
		antialiasing = false;
		moves = false;
	}

	/** Un fotograma suelto del atlas (danmaku/sprites). */
	public function frameTo(name:String)
	{
		animation.frameName = name;
		updateHitbox();
	}

	public inline function place()
	{
		x = cx - frameWidth / 2;
		y = cy - frameHeight / 2;
	}
}

/** Lo que reciben los disparos: un enemigo, el jefe o el blanco de la pantalla de eleccion. */
class DmTarget extends DmSprite
{
	public var hp:Float = 1;
	public var maxHp:Float = 1;
	/** Se le puede dar ahora (dentro del campo y, el jefe, en pleno ataque). */
	public var open:Bool = true;
	var flash:Float = 0;

	public function damage(amount:Float)
	{
		hp -= amount;
		flash = 0.05;
	}

	public function blink(dt:Float)
	{
		if (flash <= 0) return;
		flash -= dt;
		alpha = flash > 0 ? 0.6 : 1;
	}
}
