package objects;

import backend.InputFormatter;
import flixel.group.FlxSpriteGroup;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;

/** Una tecla (o un boton del mando) con su nombre, la que tenga puesta el jugador para esa accion. Se hunde y se pone amarilla mientras se pulsa. */
class KeyCap extends FlxSpriteGroup
{
	/** Lo que mide un pixel del dibujo, el alto de la tecla y lo que se hunde. */
	static inline final DOT:Int = 3;
	static inline final TALL:Int = 15;
	static inline final SINK:Int = 2;
	public static inline final HEIGHT:Int = DOT * TALL;

	public final action:String;
	public final wide:Int;
	public var pushed(default, set):Bool = false;

	var cap:FlxSprite;
	var name:FlxText;

	public function new(x:Float, y:Float, action:String)
	{
		super(x, y);
		this.action = action;
		name = UndertaleUI.text(0, 0, 0, InputFormatter.actionName(action).toUpperCase(), 0xFF181820);
		wide = DOT * Std.int(Math.max(TALL, Math.ceil(name.width / DOT) + 6));
		cap = new FlxSprite().loadGraphic(art(Std.int(wide / DOT)), true, wide, HEIGHT);
		cap.antialiasing = false;
		add(cap);
		name.x = Math.round((wide - name.width) / 2) + 1;
		add(name);
		scrollFactor.set();
		pushed = false;
	}

	function set_pushed(on:Bool):Bool
	{
		cap.animation.frameIndex = on ? 1 : 0;
		name.y = y + (on ? SINK * DOT : 0) + 1;
		return pushed = on;
	}

	/** Las dos posturas, una al lado de la otra: suelta y pulsada. */
	static function art(wide:Int):flixel.graphics.FlxGraphic
	{
		var key:String = 'keycap-$wide';
		var graphic = FlxG.bitmap.get(key);
		if (graphic != null) return graphic;
		var out:BitmapData = new BitmapData(wide * DOT * 2, HEIGHT, true, 0);
		function fill(x:Int, y:Int, w:Int, h:Int, color:FlxColor)
			out.fillRect(new Rectangle(x * DOT, y * DOT, w * DOT, h * DOT), color);
		for (i in 0...2)
		{
			var x:Int = i * wide, down:Int = i * SINK;
			fill(x + 1, down, wide - 2, TALL - down, FlxColor.BLACK);
			fill(x, down + 1, wide, TALL - down - 2, FlxColor.BLACK);
			fill(x + 1, down + 1, wide - 2, TALL - down - 2, i == 0 ? 0xFF8890A8 : 0xFFB08820);
			fill(x + 1, down + 1, wide - 2, TALL - 5, i == 0 ? 0xFFF8F8F8 : 0xFFF8D840);
		}
		return FlxG.bitmap.add(out, false, key);
	}
}
