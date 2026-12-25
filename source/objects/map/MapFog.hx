package objects.map;

import flixel.math.FlxRandom;
import haxe.io.Bytes;
import openfl.display.BitmapData;

/** Las nubes del mapa: tapan la tierra que aun no se ha visto. Se pintan a la mitad del tamano de la pantalla, para que el pixel sea gordo. */
class MapFog
{
	public static inline final SCALE:Int = 2;
	static inline final SHADE:Int = 0xFF465482;
	static inline final BODY:Int = 0xFFB4C0E0;
	static inline final LIGHT:Int = 0xFFE8EEFC;
	static inline final BUMP_SHADE:Int = 0xFFC4D0EE;
	static inline final BUMP:Int = 0xFFECF1FD;

	final width:Int;
	final height:Int;
	final land:Bytes;
	final clear:Bytes;
	final pixels:openfl.Vector<UInt>;

	/** `width` x `height`: la zona de pantalla que se tapa. */
	public function new(width:Int, height:Int)
	{
		this.width = Std.int(width / SCALE);
		this.height = Std.int(height / SCALE);
		land = Bytes.alloc(this.width * this.height);
		clear = Bytes.alloc(this.width * this.height);
		pixels = new openfl.Vector<UInt>(this.width * this.height, true);
	}

	/** Un mundo puesto en (x, y) de esa zona, a ese aumento. */
	public function add(picture:WorldPicture, x:Float, y:Float, zoom:Float)
	{
		for (py in Std.int(Math.max(0, y / SCALE))...Std.int(Math.min(height, (y + picture.height * zoom) / SCALE)))
			for (px in Std.int(Math.max(0, x / SCALE))...Std.int(Math.min(width, (x + picture.width * zoom) / SCALE)))
			{
				var wx:Int = Std.int((px * SCALE + 1 - x) / zoom);
				var wy:Int = Std.int((py * SCALE + 1 - y) / zoom);
				if (wx < 0 || wy < 0 || wx >= picture.width || wy >= picture.height) continue;
				var from:Int = wy * picture.width + wx;
				if (picture.land.get(from) > 0) land.set(py * width + px, 1);
				if (picture.clear.get(from) > 0) clear.set(py * width + px, 1);
			}
	}

	inline function at(x:Int, y:Int):Bool
		return x > 5 && y > 5 && x < width - 6 && y < height - 6 && land.get(y * width + x) > 0 && clear.get(y * width + x) < 1;

	public function draw():BitmapData
	{
		var rng:FlxRandom = new FlxRandom(7); // siempre las mismas nubes
		var puffs:Array<Array<Int>> = [];
		for (row in 0...Std.int(height / 4))
			for (column in 0...Std.int(width / 4))
			{
				var x:Int = column * 4 + rng.int(-1, 1);
				var y:Int = row * 4 + rng.int(-1, 1);
				var r:Int = rng.int(3, 5);
				if (at(x, y)) puffs.push([x, y, r]);
			}
		for (puff in puffs) disc(puff[0], puff[1] + 2, puff[2] + 1, SHADE);
		for (puff in puffs) disc(puff[0], puff[1], puff[2], BODY);
		for (puff in puffs) disc(puff[0], puff[1] - 1, puff[2] - 1, LIGHT);
		for (puff in puffs) if (rng.float() < 0.3) for (dx in -1...2) dot(puff[0] + dx, puff[1] - puff[2] + 1, 0xFFFFFFFF);
		bumps(rng);

		var bitmap:BitmapData = new BitmapData(width, height, true, 0);
		bitmap.setVector(bitmap.rect, pixels);
		return bitmap;
	}

	/** Una nube suelta, para el tutorial del mapa. */
	public static function cloud():BitmapData
	{
		var fog:MapFog = new MapFog(26 * SCALE, 17 * SCALE);
		var puffs:Array<Array<Int>> = [[6, 10, 4], [12, 7, 5], [19, 10, 4], [13, 10, 4]];
		for (puff in puffs) fog.disc(puff[0], puff[1] + 2, puff[2], SHADE);
		for (puff in puffs) fog.disc(puff[0], puff[1], puff[2], BODY);
		for (puff in puffs) fog.disc(puff[0], puff[1] - 1, puff[2] - 1, LIGHT);
		for (dx in -2...3) fog.dot(12 + dx, 3, 0xFFFFFFFF);
		var bitmap:BitmapData = new BitmapData(fog.width, fog.height, true, 0);
		bitmap.setVector(bitmap.rect, fog.pixels);
		return bitmap;
	}

	/** Bultos dentro de las zonas grandes, para que se lean como nubes y no como nieve. */
	function bumps(rng:FlxRandom)
	{
		// cuanta nube hay en el rectangulo hasta cada pixel: asi se mira de una vez si todo un cuadro es nube
		var sums:haxe.ds.Vector<Int> = new haxe.ds.Vector<Int>((width + 1) * (height + 1));
		for (i in 0...sums.length) sums[i] = 0;
		for (y in 0...height)
			for (x in 0...width)
				sums[(y + 1) * (width + 1) + x + 1] = (at(x, y) ? 1 : 0) + sums[y * (width + 1) + x + 1] + sums[(y + 1) * (width + 1) + x] - sums[y * (width + 1) + x];
		function deep(x:Int, y:Int):Bool
		{
			if (x < 6 || y < 6 || x + 7 > width || y + 7 > height) return false;
			var total:Int = sums[(y + 7) * (width + 1) + x + 7] - sums[(y - 6) * (width + 1) + x + 7] - sums[(y + 7) * (width + 1) + x - 6] + sums[(y - 6) * (width + 1) + x - 6];
			return total == 169;
		}
		for (row in 0...Std.int(height / 11) + 1)
			for (column in 0...Std.int(width / 18) + 1)
			{
				var x:Int = column * 18 + (row % 2) * 9 + rng.int(-3, 3);
				var y:Int = row * 11 + rng.int(-2, 2);
				var r:Int = rng.int(5, 8);
				if (!deep(x, y)) continue;
				disc(x, y + 2, r, BUMP_SHADE);
				disc(x, y, r, BUMP);
				for (step in 0...11) // el brillo, arriba a la izquierda
				{
					var angle:Float = (200 + step * 10) * Math.PI / 180;
					dot(x + Math.round(Math.cos(angle) * (r - 1)), y + Math.round(Math.sin(angle) * (r - 1)), 0xFFFFFFFF);
				}
			}
	}

	inline function dot(x:Int, y:Int, color:UInt)
		if (x >= 0 && y >= 0 && x < width && y < height) pixels[y * width + x] = color;

	function disc(cx:Int, cy:Int, r:Int, color:UInt)
	{
		for (dy in -r...r + 1)
		{
			var half:Int = Std.int(Math.sqrt((r + 0.4) * (r + 0.4) - dy * dy));
			for (dx in -half...half + 1) dot(cx + dx, cy + dy, color);
		}
	}
}
