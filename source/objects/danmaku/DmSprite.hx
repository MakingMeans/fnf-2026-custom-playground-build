package objects.danmaku;

import backend.DanmakuData;
import flixel.graphics.frames.FlxAtlasFrames;

/** Sprite del campo del danmaku colocado por su centro (cx, cy). Las hojas van al doble del campo (tools/danmaku_touhou.py): se pintan a la mitad; las de Touhou, suavizadas, y las de antes, a pixel. */
class DmSprite extends FlxSprite
{
	/** Escala a la que un fotograma de la hoja mide lo que le toca en el campo. */
	public static inline final UNIT:Float = 0.5;

	public var cx:Float = 0;
	public var cy:Float = 0;

	// fotogramas que se van turnando (los de data/danmaku/bullets.json, los del farol...); null = dibujo quieto
	var cels:Array<String> = null;
	var celRate:Float = 0;
	var celTime:Float = 0;
	var celIndex:Int = 0;

	public function new(frames:FlxAtlasFrames)
	{
		super();
		this.frames = frames;
		antialiasing = true;
		moves = false;
		size(1);
	}

	/** `k` veces su tamano. */
	public inline function size(k:Float) scale.set(k * UNIT, k * UNIT);

	/** Un fotograma suelto del atlas (danmaku/sprites). */
	public function frameTo(name:String)
	{
		cels = null;
		setFrameName(name);
	}

	/** Una tira de fotogramas, a `rate` segundos cada uno (`tick` los pasa). */
	public function animate(names:Array<String>, rate:Float)
	{
		frameTo(names[0]);
		cels = names;
		celRate = rate;
		celTime = 0;
		celIndex = 0;
	}

	/** Una bala de los dibujos de GPT por su nombre (`reimu_ofuda`); devuelve sus datos. */
	public function wearSkin(name:String, optional:Bool = false):Dynamic
	{
		var info:Dynamic = DanmakuData.skin(name, optional);
		if (info != null) animate(cast info.anim, info.rate);
		return info;
	}

	public function tick(dt:Float)
	{
		if (cels == null || celRate <= 0) return;
		celTime += dt;
		while (celTime >= celRate)
		{
			celTime -= celRate;
			celIndex = (celIndex + 1) % cels.length;
			animation.frameName = cels[celIndex];
		}
	}

	function setFrameName(name:String)
	{
		animation.frameName = name;
		center();
	}

	/** El centro del fotograma, en (x, y) + su mitad: la escala no mueve el dibujo y las animaciones pueden cambiar de tamano. */
	inline function center()
	{
		offset.set(0, 0);
		origin.set(frameWidth / 2, frameHeight / 2);
	}

	public inline function place()
	{
		center();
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
	/** Medio lado de su caja para los disparos de las jugadoras (los enemigos miden 32; las jefas de GPT, 48). */
	public var half:Float = 15;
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
