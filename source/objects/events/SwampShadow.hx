package objects.events;

import backend.OverworldMusic;
import states.OverworldState;

/**
 * W10, de Hito Mania a la siguiente, nadando: algo enorme da vueltas por debajo de BF, pasa justo bajo el y asoma dos ojos. BF nada el
 * resto a toda prisa. Sin texto. Se quedan burbujas sueltas. La sombra va por debajo del dibujo de la tierra: solo se ve en el agua.
 */
@:access(states.OverworldState)
class SwampShadow extends MapEvent
{
	static final BODY:FlxColor = 0xFF001E10;
	static inline final BUBBLES:Int = 14;
	static inline final EYES_X:Float = 140;
	static inline final EYES_Y:Float = 112;

	var beast:FlxSprite;
	var head:FlxSprite;
	var eyes:Array<FlxSprite> = [];
	var bubbles:Array<FlxSprite> = [];
	/** De cada burbuja: donde sale respecto al centro (-1 a 1) y su fase. */
	var spots:Array<Array<Float>> = [];
	var stray:Float = -1;
	var strayIn:Float = 1.1;

	override function stopAt():Float return 48;

	function buildBeast()
	{
		beast = new FlxSprite().makeGraphic(96, 96, FlxColor.TRANSPARENT, true);
		beast.antialiasing = false;
		// a mano, pixel a pixel: sin bordes suaves
		for (y in 0...96)
			for (x in 0...96)
			{
				var dx:Float = (x - 52) / 26;
				var dy:Float = (y - 48) / 12;
				if (dx * dx + dy * dy <= 1 || inside(x, y, [[30, 48], [6, 34], [14, 48]]) || inside(x, y, [[30, 48], [14, 48], [6, 62]])
					|| inside(x, y, [[52, 38], [44, 24], [64, 40]]) || inside(x, y, [[52, 58], [44, 72], [64, 56]]))
					beast.pixels.setPixel32(x, y, BODY);
			}
		beast.dirty = true;
		beast.alpha = 0;
		map.eventsUnder.add(beast);
	}

	static function inside(x:Float, y:Float, corners:Array<Array<Float>>):Bool
	{
		var sign:Int = 0;
		for (i in 0...3)
		{
			var a:Array<Float> = corners[i];
			var b:Array<Float> = corners[(i + 1) % 3];
			var side:Float = (b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0]);
			if (side == 0) continue;
			if (sign == 0) sign = side > 0 ? 1 : -1;
			else if ((side > 0) != (sign > 0)) return false;
		}
		return true;
	}

	function buildBubbles(group:flixel.group.FlxGroup, count:Int)
	{
		for (i in 0...count)
		{
			// tres tamanos en una tira: la burbuja crece al subir
			var strip:FlxSprite = blank(21, 7);
			for (n => size in [3, 5, 7])
			{
				var from:Int = Std.int((7 - size) / 2);
				MapEvent.paint(strip, n * 7 + from + 1, from, size - 2, 1, 0xFFAAEC96);
				MapEvent.paint(strip, n * 7 + from + 1, from + size - 1, size - 2, 1, 0xFFAAEC96);
				MapEvent.paint(strip, n * 7 + from, from + 1, 1, size - 2, 0xFFAAEC96);
				MapEvent.paint(strip, n * 7 + from + size - 1, from + 1, 1, size - 2, 0xFFAAEC96);
			}
			var spr:FlxSprite = new FlxSprite().loadGraphic(strip.graphic, true, 7, 7);
			spr.animation.add('size', [0, 1, 2], 0);
			spr.animation.play('size');
			spr.antialiasing = false;
			spr.visible = false;
			bubbles.push(spr);
			spots.push([FlxG.random.float(-1, 1), FlxG.random.float(-1, 1), FlxG.random.float()]);
			group.add(spr);
		}
	}

	function foam(t:Float, amount:Int, x:Float, y:Float, spread:Float)
	{
		for (i => spr in bubbles)
		{
			spr.visible = i < amount;
			if (!spr.visible) continue;
			var k:Float = (t * 1.3 + spots[i][2]) % 1;
			spr.animation.curAnim.curFrame = Std.int(k * 2.9);
			spr.alpha = 1 - k;
			spr.setPosition(Math.round(x + spots[i][0] * spread) - 3, Math.round(y + spots[i][1] * spread / 2 - k * 7) - 3);
		}
	}

	function zoomTo(k:Float)
		map.camGame.zoom = map.worldFile.zoom * (1 + 0.8 * k);

	function swim(name:String, fps:Float)
	{
		pose(name, true);
		if (map.player.animation.curAnim != null) map.player.animation.curAnim.frameRate = fps;
	}

	/** Sus ojos: abiertos, cerrados o nada. */
	function look(open:Null<Bool>)
	{
		head.visible = open != null;
		for (i => spr in eyes) spr.visible = open != null && (i < 2) == open;
	}

	function buildHead()
	{
		head = blank(27, 19);
		for (y in 0...19)
			for (x in 0...27)
			{
				var dx:Float = (x - 13) / 13.5;
				var dy:Float = (y - 9) / 9.5;
				if (dx * dx + dy * dy <= 1) head.pixels.setPixel32(x, y, 0xB4002814);
			}
		head.dirty = true;
		head.setPosition(EYES_X, EYES_Y);
		map.eventsLow.add(head);
		for (open in [true, false])
			for (x in [144, 155])
			{
				var spr:FlxSprite = blank(7, 6);
				if (open)
				{
					MapEvent.paint(spr, 1, 0, 5, 6, 0xFFFFE040);
					MapEvent.paint(spr, 0, 1, 7, 4, 0xFFFFE040);
					MapEvent.paint(spr, 3, 1, 1, 4, 0xFF281400);
				}
				else MapEvent.paint(spr, 0, 2, 7, 1, 0xFFFFE040);
				spr.setPosition(x, 118);
				eyes.push(spr);
				map.eventsLow.add(spr);
			}
		look(null);
	}

	override public function begin()
	{
		buildBeast();
		buildHead();
		buildBubbles(map.eventsHigh, BUBBLES);
		focus = [160, 122];
		hurry = 1.9;
		var floor:Float = map.player.y;

		during(4.4, function(t:Float)
		{
			zoomTo(MapEvent.ease(t / 1.5));
			var turn:Float = -Math.PI / 2 + t * 1.55;
			beast.setPosition(hx + 40 * Math.cos(turn) - 48, hy + 18 * Math.sin(turn) - 48);
			beast.angle = Math.atan2(18 * Math.cos(turn), -40 * Math.sin(turn)) * 180 / Math.PI;
			beast.alpha = 0.8 * MapEvent.ease(t / 1.2);
			foam(t, Std.int(Math.min(9, t * 3)), beast.x + 48, beast.y + 48, 10);
			swim(Math.cos(turn) < -0.3 ? 'swim_left' : Math.cos(turn) > 0.3 ? 'swim_right' : 'swim_down', 3);
			map.player.y = floor + Math.sin(t * 3);
		}, function()
		{
			OverworldMusic.duck(0.05, 0.5);
			sound('events/rumble', 0.55);
			for (i in 0...22) later(0.3 + i * 0.26, () -> sound('events/bubble', 0.3, 0.7 + i * 7 % 10 / 14));
		});
		// justo por debajo de el
		during(2, function(t:Float)
		{
			var x:Float = 60 + t * 62;
			beast.setPosition(x - 48, hy + 2 - 48);
			beast.angle = 0;
			foam(t, 6, x - 20, hy, 8);
			swim('swim_down', 3);
			map.player.y = floor + (t > 0.6 && t < 1.3 && Std.int(t * 12) % 2 == 1 ? 3 : 0);
		});
		during(0.7, null, function()
		{
			beast.visible = false;
			foam(0, 0, 0, 0, 0);
			map.player.y = floor;
			pose('swim_down');
		});
		during(1.9, function(t:Float)
		{
			look(t < 0.2 ? null : t > 1.1 && t < 1.25 ? false : true);
			foam(t, 4, 154, 126, 8);
			pose(t > 0.5 ? 'swim_right' : 'swim_down');
		}, () -> sound('events/bubble', 0.5, 0.45));
		during(0.45, t -> foam(t * 2, BUBBLES, 154, 124, 12), function()
		{
			look(null);
			pose('swim_down');
			sound('events/splash', 0.5, 0.7);
		});
		during(0.6, t -> zoomTo(1 - MapEvent.ease(t / 0.6)), function()
		{
			foam(0, 0, 0, 0, 0);
			focus = null;
		});
		then(function()
		{
			zoomTo(0);
			map.player.animation.resume();
			OverworldMusic.duck(1, 0.8);
		});
	}

	override public function abort()
		zoomTo(0);

	override public function remains()
	{
		if (bubbles.length < 1) buildBubbles(map.eventsLow, 3);
		else strayIn = 2.2;
	}

	override public function idle(elapsed:Float)
	{
		if (bubbles.length < 1) return;
		if (stray < 0)
		{
			strayIn -= elapsed;
			if (strayIn <= 0) stray = 0;
			return;
		}
		stray += elapsed;
		if (stray < 1.5) foam(stray, 3, 122, 118, 6);
		else
		{
			foam(0, 0, 0, 0, 0);
			stray = -1;
			strayIn = FlxG.random.float(5, 11);
		}
	}
}
