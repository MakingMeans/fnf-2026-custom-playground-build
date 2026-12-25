package objects.events;

import backend.OverworldMusic;
import openfl.display.BitmapData;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import states.OverworldState;

/**
 * W9, de Sorry Missclick a la siguiente: BF cruza el puente de la cascada, el agua se para y empieza a subir; el rio entero se deshace en
 * gotas hacia arriba y cae de golpe. Sin texto. Se queda alguna gota que sube de vez en cuando.
 */
@:access(states.OverworldState)
class RisingFalls extends MapEvent
{
	static inline final SHEET:String = 'overworld/world9/falls';
	static inline final TALL:Int = 168;
	/** El trozo de mapa donde se pintan las gotas. */
	static inline final LEFT:Int = 24;
	static inline final WIDTH:Int = 84;
	static inline final DROPS:Int = 110;

	/** La cascada del mapa y la copia que se mueve al reves, con sus columnas de agua (x, desde, hasta). */
	var falls:FlxSprite;
	var water:FlxSprite;
	var still:BitmapData;
	var runs:Array<Array<Int>> = [];
	var rolled:Float = 0;

	var dark:FlxSprite;
	var rain:FlxSprite;
	var drops:Array<{x:Int, phase:Float}> = [];
	var river:FlxSound;
	var stray:FlxSprite;
	var strayIn:Float = 0.9;
	var heard:Bool = true;

	override function stopAt():Float return 28;

	override public function approach(walked:Float)
	{
		if (river == null) river = sound('events/water', 0.16);
	}

	function findFalls()
	{
		for (spr in map.spritesBack.members)
			if (spr != null && spr.graphic != null && spr.graphic.key != null && spr.graphic.key.indexOf(SHEET) > -1) falls = spr;
	}

	/** El agua, subida `rolled` pixeles en cada tramo de cada columna. */
	function roll()
	{
		for (run in runs)
		{
			var tall:Int = run[2] - run[1];
			var up:Int = Std.int(rolled) % tall;
			water.pixels.copyPixels(still, new Rectangle(run[0], run[1] + up, 1, tall - up), new Point(run[0], run[1]));
			if (up > 0) water.pixels.copyPixels(still, new Rectangle(run[0], run[1], 1, up), new Point(run[0], run[2] - up));
		}
		water.dirty = true;
	}

	inline function fill(x:Int, y:Int, width:Int, height:Int, color:FlxColor)
		rain.pixels.fillRect(new Rectangle(x - LEFT, y, width, height), color);

	function rise(amount:Int, t:Float)
	{
		clear();
		for (i in 0...amount)
		{
			var drop = drops[i];
			var y:Int = Std.int(mod(TALL - (t * (30 + i % 5 * 11) + drop.phase * 190), 190)) - 12;
			var x:Int = drop.x + Math.round(3 * Math.sin(t * 2 + i));
			var big:Int = i % 3 == 0 ? 1 : 0;
			fill(x - 1, y - 1, 4 + big, 5 + big * 2, 0xFF1E46A0);
			fill(x, y, 2 + big, 3 + big * 2, 0xFF60A4FF);
			fill(x, y, 1, 1, 0xFFF0FAFF);
		}
	}

	inline function clear()
	{
		rain.pixels.fillRect(rain.pixels.rect, FlxColor.TRANSPARENT);
		rain.dirty = true;
	}

	static inline function mod(a:Float, b:Float):Float
		return a - Math.floor(a / b) * b;

	/** El golpe del agua al caer: puntos blancos que saltan en el puente y abajo. */
	function splash(k:Float)
	{
		clear();
		for (i in 0...Std.int(120 * k))
			fill(FlxG.random.int(32, 88), (i % 2 == 0 ? FlxG.random.int(48, 62) : FlxG.random.int(150, 165)) - Std.int((1 - k) * FlxG.random.int(0, 22)), 1, 1, FlxColor.WHITE);
	}

	override public function begin()
	{
		findFalls();
		if (falls != null)
		{
			var image:BitmapData = Paths.image(SHEET, null, false).bitmap;
			still = new BitmapData(24, TALL, true, 0);
			still.copyPixels(image, new Rectangle(0, 0, 24, TALL), new Point());
			water = blank(24, TALL);
			water.pixels.copyPixels(still, still.rect, new Point());
			water.setPosition(falls.x, falls.y);
			for (x in 0...24)
			{
				var from:Int = -1;
				for (y in 0...TALL + 1)
				{
					var wet:Bool = y < TALL && still.getPixel32(x, y) >>> 24 > 0;
					if (wet && from < 0) from = y;
					else if (!wet && from >= 0)
					{
						runs.push([x, from, y]);
						from = -1;
					}
				}
			}
			map.eventsLow.add(water);
		}
		dark = cover(0xFF0A103C);
		rain = blank(WIDTH, TALL);
		rain.x = LEFT;
		for (part in ([dark, rain, new MapEvent.Again(map.player)] : Array<flixel.FlxBasic>)) map.eventsHigh.add(part);
		var bands:Array<Array<Int>> = [[46, 58], [62, 74], [34, 90]];
		for (i in 0...DROPS)
		{
			var band:Array<Int> = FlxG.random.getObject(bands);
			drops.push({x: FlxG.random.int(band[0], band[1]), phase: FlxG.random.float()});
		}

		// se para
		during(1.5, t -> pose(t < 0.7 ? 'walk_right' : 'walk_up'), function()
		{
			OverworldMusic.duck(0, 0.15);
			if (river != null) river.stop();
			if (falls != null) falls.visible = false;
			dark.alpha = 8 / 255;
		});
		// sube
		during(4.2, function(t:Float)
		{
			rolled += Math.min(3, 0.25 + t * 1.1) * FlxG.elapsed * 30;
			if (water != null) roll();
			var amount:Int = Std.int(Math.min(DROPS, t * 34));
			rise(amount, t);
			dark.alpha = Math.min(90, 8 + amount * 2) / 255;
			pose(t < 3 ? 'walk_up' : 'walk_down');
		}, () -> sound('events/rise', 0.32));
		during(0.35, null, function()
		{
			clear();
			dark.alpha = 8 / 255;
		});
		// y cae
		during(0.8, t -> splash(Math.max(0, 1 - t / 0.8)), function()
		{
			dark.alpha = 0;
			if (water != null) water.visible = false;
			if (falls != null) falls.visible = true;
			sound('events/splash', 0.8);
			sound('w9/echo', 0.6, 0.7);
		});
		then(function()
		{
			clear();
			heard = false; // la primera gota que sube despues si suena
			river = sound('events/water', 0.13);
			OverworldMusic.duck(1, 1);
		});
	}

	override public function abort()
		if (river != null) river.stop();

	override public function remains()
	{
		if (stray != null) return;
		stray = blank(2, 3);
		MapEvent.paint(stray, 0, 0, 2, 3, 0xFFD6ECFF);
		stray.visible = false;
		stray.x = 68;
		strayIn = heard ? FlxG.random.float(3, 8) : 2.4;
		map.eventsLow.add(stray);
	}

	override public function idle(elapsed:Float)
	{
		if (stray == null) return;
		if (!stray.visible)
		{
			strayIn -= elapsed;
			if (strayIn > 0) return;
			stray.visible = true;
			stray.y = 100;
			if (!heard) sound('events/tick', 0.3, 0.6);
			heard = true;
			return;
		}
		stray.y -= elapsed * 26;
		if (stray.y > -4) return;
		stray.visible = false;
		strayIn = FlxG.random.float(7, 14);
	}
}
