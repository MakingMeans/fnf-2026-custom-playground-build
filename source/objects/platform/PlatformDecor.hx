package objects.platform;

import backend.platform.PlatformWorld;
import flixel.group.FlxGroup.FlxTypedGroup;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;

/**
 * Lo que se mueve solo en el terreno: matas de hierba encima y cadenas colgando debajo, segun el tema. Salen siempre en el mismo sitio (se echan a suertes con la
 * casilla, sin azar), y la hierba se aparta al pasar BF.
 */
class PlatformDecor extends FlxTypedGroup<FlxSprite>
{
	/** Tema -> colores de la mata (oscuro y claro). */
	static final GRASS:Map<String, Array<Int>> = ['w1' => [0xFF00901C, 0xFF38D838], 'w10' => [0xFF54642C, 0xFF9CA848], 'w2' => [0xFF7C5C38, 0xFFC8A870]];
	/** Tema -> colores de la cadena. */
	static final CHAINS:Map<String, Array<Int>> = ['uprising' => [0xFF202830, 0xFF8894A0], 'cataclysm' => [0xFF181410, 0xFF706050], 'w5' => [0xFF101828, 0xFF6878A0],
		'w4' => [0xFF201010, 0xFF806050], 'hakurei' => [0xFF201418, 0xFF98705C]];

	var tufts:Array<{spr:FlxSprite, x:Float, y:Float, push:Float}> = [];
	var chains:Array<{links:Array<FlxSprite>, x:Float, y:Float}> = [];
	var time:Float = 0;

	public function new(world:PlatformWorld, theme:String)
	{
		super();
		var grass:Array<Int> = GRASS.get(theme), chain:Array<Int> = CHAINS.get(theme);
		for (y in 0...world.lines)
			for (x in 0...world.columns)
			{
				if (world.at(x, y) != '#') continue;
				var luck:Int = hash(x, y);
				if (grass != null && y > 0 && world.at(x, y - 1) == '.' && luck % 5 < 2) tuft(x * 16 + 2 + (luck >> 4) % 10, y * 16, grass, (luck >> 8) % 2);
				if (chain != null && y + 1 < world.lines && world.at(x, y + 1) == '.' && world.at(x - 1, y) == '#' && world.at(x + 1, y) == '#' && luck % 7 == 1)
					hang(x * 16 + 4 + (luck >> 3) % 8, (y + 1) * 16, chain, 3 + (luck >> 6) % 4);
			}
	}

	/** Los arbustos de SMW (casillas de ancho y de alto), detras del terreno, donde el suelo tiene sitio. No tapan ni estorban: el boton y las puertas quedan libres. */
	static final BUSHES:Array<{name:String, wide:Int, high:Int}> = [{name: 'pair', wide: 12, high: 5}, {name: 'big', wide: 9, high: 5}, {name: 'mid', wide: 6, high: 4}, {name: 'small', wide: 3, high: 1}];

	static function room(world:PlatformWorld, x:Int, y:Int, wide:Int, high:Int):Bool
	{
		if (y - high < 0) return false;
		for (i in 0...wide)
		{
			if (x + i >= world.columns || world.at(x + i, y) != '#') return false;
			for (k in 1...high + 1)
			{
				var there:String = world.at(x + i, y - k);
				if (there == '#' || k <= 3 && 'BDSC^'.indexOf(there) != -1) return false;
			}
		}
		return true;
	}

	public static function bushes(world:PlatformWorld, theme:String):FlxTypedGroup<FlxSprite>
	{
		var group:FlxTypedGroup<FlxSprite> = new FlxTypedGroup();
		if (theme != 'w1' && theme != 'w10') return group;
		var atlas = Paths.getSparrowAtlas('platform/plants');
		for (y in 1...world.lines)
		{
			var x:Int = 0;
			while (x < world.columns)
			{
				var luck:Int = hash(x, y);
				if (world.at(x, y) != '#' || world.at(x, y - 1) == '#' || luck % 3 == 0) { x++; continue; }
				var pick = null;
				for (k in 0...BUSHES.length)
				{
					var bush = BUSHES[(k + luck % BUSHES.length) % BUSHES.length];
					if (room(world, x, y, bush.wide, bush.high)) { pick = bush; break; }
				}
				if (pick == null) { x++; continue; }
				var spr:FlxSprite = new FlxSprite();
				spr.frames = atlas;
				spr.animation.frameName = '${theme}_${pick.name}0000';
				spr.updateHitbox();
				spr.antialiasing = false;
				spr.setPosition(x * 16, (y - pick.high) * 16);
				group.add(spr);
				x += pick.wide + 4 + luck % 7;
			}
		}
		return group;
	}

	/** Los trozos de hierba de SMW dentro de la tierra: casillas donde caben (tres de largo, con tierra alrededor), sin tocarse. */
	public static function patches(world:PlatformWorld, theme:String):Array<{x:Int, y:Int}>
	{
		var spots:Array<{x:Int, y:Int}> = [];
		if (!['w1', 'w2', 'w10', 'chaos'].contains(theme)) return spots;
		for (y in 2...world.lines)
			for (x in 1...world.columns - 4)
			{
				if (hash(x * 3 + 1, y * 5 + 2) % 23 != 0) continue;
				var fits:Bool = true;
				for (i in -1...4)
					for (k in -1...2)
						if (y + k < world.lines && world.at(x + i, y + k) != '#') fits = false;
				for (spot in spots) if (Math.abs(spot.x - x) < 6 && Math.abs(spot.y - y) < 3) fits = false;
				if (fits) spots.push({x: x, y: y});
			}
		return spots;
	}

	/** Lo que sube, sobre el suelo del borde, el acantilado que lo cierra: mas de lo que se salta. */
	static inline final CLIFF:Int = 7;

	/** Donde empieza el acantilado de ese borde (la columna `x`, la primera o la ultima), o -1 si alli no hay suelo. Mas alla no se pasa: que se vea por que. */
	public static function cliff(world:PlatformWorld, x:Int):Int
	{
		var y:Int = world.lines - 1;
		if (world.at(x, y) != '#') return -1;
		while (y > 0 && world.at(x, y - 1) == '#') y--;
		return y - CLIFF;
	}

	/** Si hay tierra, tambien fuera del nivel, que con BF en el centro se ve: arriba y abajo sigue la ultima fila y a los lados, un acantilado (`cliffs`: donde empiezan). */
	public static function earth(world:PlatformWorld, x:Int, y:Int, cliffs:Array<Int>):Bool
	{
		var row:Int = y < 0 ? 0 : y >= world.lines ? world.lines - 1 : y;
		if (x >= 0 && x < world.columns) return world.at(x, row) == '#';
		var top:Int = cliffs[x < 0 ? 0 : 1];
		return top != -1 && y >= top || world.at(x < 0 ? 0 : world.columns - 1, row) == '#';
	}

	/** Un numero de la casilla, siempre el mismo. */
	static inline function hash(x:Int, y:Int):Int
		return ((x * 73856093) ^ (y * 19349663)) & 0x7fffff;

	/** Tres posturas de una mata de 7x5: a la izquierda, derecha y en medio. */
	function tuft(x:Float, y:Float, colors:Array<Int>, shape:Int)
	{
		var key:String = 'platform-tuft-${colors[0]}-$shape';
		var graphic = FlxG.bitmap.get(key);
		if (graphic == null)
		{
			var art:BitmapData = new BitmapData(27, 5, true, 0);
			// columnas: el pie de cada brizna y su alto
			var blades:Array<Array<Int>> = shape == 0 ? [[1, 3], [3, 5], [5, 2]] : [[0, 2], [2, 4], [4, 3], [6, 2]];
			for (lean in 0...3)
				for (blade in blades)
					for (k in 0...blade[1])
					{
						var tip:Int = k >= blade[1] - 2 ? lean - 1 : 0;
						art.setPixel32(lean * 9 + 1 + blade[0] + tip, 4 - k, colors[k >= blade[1] - 1 ? 1 : 0]);
					}
			graphic = FlxG.bitmap.add(art, false, key);
		}
		var spr:FlxSprite = new FlxSprite();
		spr.loadGraphic(graphic, true, 9, 5);
		spr.antialiasing = false;
		spr.animation.frameIndex = 1;
		spr.setPosition(x - 4, y - 5);
		add(spr);
		tufts.push({spr: spr, x: x, y: y, push: 0});
	}

	function hang(x:Float, y:Float, colors:Array<Int>, long:Int)
	{
		var key:String = 'platform-link-${colors[0]}';
		var graphic = FlxG.bitmap.get(key);
		if (graphic == null)
		{
			var art:BitmapData = new BitmapData(4, 5, true, 0);
			art.fillRect(new Rectangle(0, 0, 4, 5), 0);
			for (p in [[1, 0], [2, 0], [0, 1], [3, 1], [0, 2], [3, 2], [0, 3], [3, 3], [1, 4], [2, 4]]) art.setPixel32(p[0], p[1], colors[p[1] < 2 ? 1 : 0]);
			graphic = FlxG.bitmap.add(art, false, key);
		}
		var links:Array<FlxSprite> = [];
		for (k in 0...long)
		{
			var spr:FlxSprite = new FlxSprite().loadGraphic(graphic);
			spr.antialiasing = false;
			spr.setPosition(x - 2, y + k * 4);
			add(spr);
			links.push(spr);
		}
		chains.push({links: links, x: x, y: y});
	}

	/** `bfX` y `feet`: la hierba que pisa o roza se aparta. */
	public function sway(elapsed:Float, bfX:Float, feet:Float)
	{
		time += elapsed;
		for (tuft in tufts)
		{
			if (Math.abs(tuft.x - bfX) < 9 && Math.abs(tuft.y - feet) < 7) tuft.push = bfX < tuft.x ? 0.35 : -0.35;
			tuft.push *= Math.max(0, 1 - elapsed * 4);
			var wind:Float = Math.sin(time * 1.6 + tuft.x * 0.07) + Math.sin(time * 3.1 + tuft.x * 0.19) * 0.4;
			var lean:Int = Math.abs(tuft.push) > 0.04 ? (tuft.push > 0 ? 2 : 0) : wind > 0.75 ? 2 : wind < -0.75 ? 0 : 1;
			tuft.spr.animation.frameIndex = lean;
		}
		for (chain in chains)
		{
			var push:Float = Math.sin(time * 1.3 + chain.x * 0.05);
			for (k => link in chain.links) link.x = Math.round((chain.x - 2 + push * k * 0.45) * 4) / 4;
		}
	}
}
