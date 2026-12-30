package objects.map;

import openfl.display.BitmapData;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;

/** Las marcas del mapa (castillo, candado, tienda...) y sus lineas a trazos, pintadas pixel a pixel. */
class MapMarks
{
	/** '#': borde negro; 'o': el color de la marca; 'w': blanco; lo demas, nada. */
	static final SHAPES:Map<String, Array<String>> = [
		'castle' => ['#.#.#.#', '#######', '#ooooo#', '.#ooo#.', '.#o#o#.', '.#o#o#.', '#######'],
		'lock' => ['..###..', '.#...#.', '.#...#.', '#######', '#oo#oo#', '#oo#oo#', '#######'],
		'star' => ['....#....', '...#o#...', '...#o#...', '####o####', '#ooooooo#', '.#ooooo#.', '..#ooo#..', '.#oo#oo#.', '.###.###.'],
		'pipe' => ['#########', '#ooooooo#', '#########', '.#ooooo#.', '.#ooooo#.', '.#ooooo#.', '.#######.'],
		'switch' => ['..#####..', '.#ooooo#.', '#ooowooo#', '#ooowooo#', '#ooowooo#', '#ooooooo#', '#ooowooo#', '#########'],
		'shop' => ['..###..', '.#...#.', '#######', '#ooooo#', '#oo#oo#', '#ooooo#', '#######'],
		'ask' => ['...#####...', '.##ooooo##.', '.#oowwwoo#.', '#oowwowwoo#', '#oooowwooo#', '#ooowwoooo#', '#ooooooooo#', '#ooowwoooo#', '.#ooooooo#.', '.##ooooo##.', '...#####...'],
		'ask_dark' => ['...#####...', '.##ooooo##.', '.#oo###oo#.', '#oo##o##oo#', '#oooo##ooo#', '#ooo##oooo#', '#ooooooooo#', '#ooo##oooo#', '.#ooooooo#.', '.##ooooo##.', '...#####...'],
		'call' => ['...#####...', '.##ooooo##.', '.#ooo#ooo#.', '#oooo#oooo#', '#oooo#oooo#', '#oooo#oooo#', '#ooooooooo#', '#oooo#oooo#', '.#ooooooo#.', '.##ooooo##.', '...#####...'],
		'flag' => ['##.......', '#w###....', '#wooo##..', '#woooo##.', '#wooooo#.', '#woooo##.', '#wooo##..', '#w###....', '#w#......', '#w#......', '###......']
	];

	static final cache:Map<String, BitmapData> = [];

	public static function clear()
	{
		for (bitmap in cache) bitmap.dispose();
		cache.clear();
	}

	/** Una marca de ese color, centrada en (x, y). */
	public static function put(canvas:BitmapData, name:String, color:FlxColor, scale:Int, x:Float, y:Float)
	{
		var key:String = '$name-$color-$scale';
		if (!cache.exists(key))
		{
			var rows:Array<String> = SHAPES.get(name);
			var made:BitmapData = new BitmapData(rows[0].length * scale, rows.length * scale, true, 0);
			for (row => line in rows)
				for (column in 0...line.length)
				{
					var ink:Null<FlxColor> = switch (line.charAt(column))
					{
						case '#': FlxColor.BLACK;
						case 'o': color;
						case 'w': FlxColor.WHITE;
						default: null;
					}
					if (ink != null) made.fillRect(new Rectangle(column * scale, row * scale, scale, scale), ink);
				}
			cache.set(key, made);
		}
		stamp(canvas, cache.get(key), x, y);
	}

	/** Un dibujo centrado en (x, y), sin salirse. */
	public static function stamp(canvas:BitmapData, piece:BitmapData, x:Float, y:Float)
	{
		var left:Int = Math.round(x - piece.width / 2);
		var top:Int = Math.round(y - piece.height / 2);
		var from:Rectangle = new Rectangle(Math.max(0, -left), Math.max(0, -top), piece.width, piece.height);
		from.width -= from.x;
		from.height -= from.y;
		if (from.width <= 0 || from.height <= 0) return;
		canvas.copyPixels(piece, from, new Point(Math.max(0, left), Math.max(0, top)), null, null, true);
	}

	/** Un dibujo a otro aumento entero. */
	public static function enlarge(piece:BitmapData, scale:Int):BitmapData
	{
		var big:BitmapData = new BitmapData(piece.width * scale, piece.height * scale, true, 0);
		big.draw(piece, new Matrix(scale, 0, 0, scale), null, null, null, false);
		return big;
	}

	/** Una linea a trazos con borde negro. `on` y `off`, el trazo y el hueco. */
	public static function road(canvas:BitmapData, points:Array<Array<Float>>, color:FlxColor, on:Int, off:Int, thick:Int, edge:Int)
	{
		dash(canvas, points, FlxColor.BLACK, on, off, thick + edge * 2);
		dash(canvas, points, color, on, off, thick);
	}

	public static function dash(canvas:BitmapData, points:Array<Array<Float>>, color:FlxColor, on:Int, off:Int, thick:Int)
	{
		var walked:Float = 0;
		var spot:Rectangle = new Rectangle(0, 0, thick, thick);
		for (i in 1...points.length)
		{
			var a:Array<Float> = points[i - 1];
			var b:Array<Float> = points[i];
			var length:Float = Math.sqrt((b[0] - a[0]) * (b[0] - a[0]) + (b[1] - a[1]) * (b[1] - a[1]));
			for (step in 0...Math.ceil(length))
			{
				if ((walked + step) % (on + off) >= on) continue;
				var t:Float = step / length;
				spot.x = Math.round(a[0] + (b[0] - a[0]) * t - thick / 2);
				spot.y = Math.round(a[1] + (b[1] - a[1]) * t - thick / 2);
				canvas.fillRect(spot, color);
			}
			walked += length;
		}
	}

	/** Un aro alrededor de (x, y). */
	public static function ring(canvas:BitmapData, x:Float, y:Float, radius:Float, color:FlxColor, thick:Int)
	{
		var steps:Int = Math.ceil(radius * 7);
		var spot:Rectangle = new Rectangle(0, 0, thick, thick);
		for (step in 0...steps)
		{
			var angle:Float = step / steps * Math.PI * 2;
			spot.x = Math.round(x + Math.cos(angle) * radius - thick / 2);
			spot.y = Math.round(y + Math.sin(angle) * radius - thick / 2);
			canvas.fillRect(spot, color);
		}
	}
}
