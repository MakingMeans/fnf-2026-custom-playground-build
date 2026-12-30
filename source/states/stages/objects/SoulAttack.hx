package states.stages.objects;

/**
 * Un ataque de las secciones de alma (objects/SoulPhase): un dibujo que se mueve (en linea recta o con su propia funcion) y la parte de el que hace dano.
 * El color dice la regla, como en Undertale: blanco, no tocarlo; celeste, no moverse mientras pasa; naranja, no pararse.
 */
class SoulAttack
{
	public static inline final WHITE:Int = 0;
	public static inline final CYAN:Int = 1;
	public static inline final ORANGE:Int = 2;
	/** El color de cada regla. */
	public static final COLORS:Array<FlxColor> = [FlxColor.WHITE, 0xFF42D7FF, 0xFFFFA23A];

	public var spr:FlxSprite;
	public var vx:Float = 0;
	public var vy:Float = 0;
	/** Lo que no hace dano por cada lado (px en pantalla). */
	public var ix:Float = 0;
	public var iy:Float = 0;
	public var kind:Int = WHITE;
	/** Hace dano entre estos dos segundos de su vida; pasado `life`, desaparece. Sin `solid`, nunca (un aviso, la cabeza de un blaster). */
	public var from:Float = 0;
	public var until:Float = 9999;
	public var life:Float = 9999;
	public var solid:Bool = true;
	/** Se recorta con la caja (los que salen de fuera, no). */
	public var clips:Bool = true;
	/** Mas de 0: se rompe a tiros. */
	public var hp:Int = 0;
	public var age:Float = 0;
	/** Movimiento propio, ademas de la velocidad: (el ataque, segundos). */
	public var step:SoulAttack->Float->Void;
	/** Sale de la caja por aqui sin que nadie lo haya roto. */
	public var onEscape:SoulAttack->Void;
	/** Donde estaba en el fotograma anterior: la velocidad de verdad, para el bot. */
	public var realX:Float = 0;
	public var realY:Float = 0;
	/** De que lado viene (lanzas) y lo que necesite cada patron. */
	public var side:Int = 0;
	public var arrive:Float = 0;
	public var turns:Bool = false;
	public var dead:Bool = false;

	public function new(spr:FlxSprite, vx:Float = 0, vy:Float = 0)
	{
		this.spr = spr;
		this.vx = vx;
		this.vy = vy;
	}

	public function paint(kind:Int):SoulAttack
	{
		this.kind = kind;
		spr.color = COLORS[kind];
		return this;
	}

	public function inset(x:Float, y:Float):SoulAttack
	{
		ix = x;
		iy = y;
		return this;
	}

	public function move(elapsed:Float)
	{
		var x:Float = spr.x, y:Float = spr.y;
		age += elapsed;
		spr.x += vx * elapsed;
		spr.y += vy * elapsed;
		if (step != null) step(this, elapsed);
		if (elapsed > 0)
		{
			realX = (spr.x - x) / elapsed;
			realY = (spr.y - y) / elapsed;
		}
	}

	/** Lo que le queda por asomar a un pincho escondido: el bot, que mira por delante, lo cuenta ya fuera. */
	public var outX:Float = 0;
	public var outY:Float = 0;
	/** Lo que le falta por ensanchar a cada lado a un rayo que crece: el bot lo cuenta ya entero (30/12/2026; se arrimaba y le daba). */
	public var growX:Float = 0;
	public var growY:Float = 0;

	/** Dentro de `later` segundos (0, ahora), ese cuadrado del alma lo toca, moviendose o no. */
	public function hits(left:Float, top:Float, size:Float, moving:Bool, later:Float, box:flixel.math.FlxRect):Bool
	{
		if (!solid || dead || age + later < from || age + later > until + (later > 0 ? 0.05 : 0)) return false; // (el bot mira de 0,05 en 0,05 s)
		if (kind == CYAN && !moving || kind == ORANGE && moving) return false;
		var x:Float = spr.x + realX * later, y:Float = spr.y + realY * later;
		if (later > 0)
		{
			x += outX;
			y += outY;
		}
		var l:Float = x + ix, r:Float = x + spr.width - ix, t:Float = y + iy, b:Float = y + spr.height - iy;
		if (later > 0)
		{
			l -= growX;
			r += growX;
			t -= growY;
			b += growY;
		}
		if (clips)
		{
			l = Math.max(l, box.x);
			r = Math.min(r, box.right);
			t = Math.max(t, box.y);
			b = Math.min(b, box.bottom);
		}
		return left + size > l && left < r && top + size > t && top < b;
	}
}
