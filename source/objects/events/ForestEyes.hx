package objects.events;

import backend.OverworldMusic;
import states.OverworldState;

/**
 * W7, de Chaos a Midnight: el bosque te mira. Se apaga la musica, los ojos de los arboles se encienden uno a uno, de lejos a cerca, y se
 * cierran todos a la vez. Nadie dice nada. Queda un arbol que parpadea de vez en cuando.
 */
@:access(states.OverworldState)
class ForestEyes extends MapEvent
{
	static inline final DARK:Float = 150 / 255;
	static final YELLOW:FlxColor = 0xFFFFEC50;
	static final GLOW:FlxColor = 0x46FFEC50;

	var dark:FlxSprite;
	/** Los de los arboles que se ven, en el orden en que se encienden. */
	var eyes:Array<FlxSprite> = [];
	/** El que se queda. */
	var last:FlxSprite;
	var blink:Float = 2;

	override function stopAt():Float return length * 0.55;

	/** Los ojos de un arbol; `x`, `y`: su esquina en el dibujo del mundo. */
	function pair(tree:Array<Float>):FlxSprite
	{
		var spr:FlxSprite = blank(16, 5);
		// cerrados o abiertos de par en par: dos fotogramas de 8 px
		for (wide in 0...2)
			for (eye in [2, 5])
			{
				MapEvent.paint(spr, wide * 8 + eye - 2, 0, eye == 2 ? 3 : 5, 5, GLOW);
			}
		for (wide in 0...2)
			for (eye in [2, 5]) MapEvent.paint(spr, wide * 8 + eye - wide, 1, 1 + wide, 3, YELLOW);
		var strip:flixel.graphics.FlxGraphic = spr.graphic;
		spr.loadGraphic(strip, true, 8, 5);
		spr.animation.add('open', [0], 0);
		spr.animation.add('wide', [1], 0);
		spr.animation.play('open');
		spr.setPosition(ox + tree[0] + 4, oy + tree[1] + 3);
		spr.visible = false;
		return spr;
	}

	override public function begin()
	{
		focus = [104, hy - 14];
		var near:Array<Array<Float>> = [for (tree in (MapEvent.data().trees : Array<Array<Float>>))
			if (Math.abs(tree[0] + 8 - focus[0]) < 111 && Math.abs(tree[1] + 8 - focus[1]) < 83) tree];
		inline function far(tree:Array<Float>):Float return MapEvent.distance([tree[0] + 8, tree[1] + 8], [hx, hy]);
		haxe.ds.ArraySort.sort(near, (a, b) -> far(a) > far(b) ? -1 : 1);

		map.eventsHigh.add(dark = cover(0xFF000018));
		for (tree in near)
		{
			var spr:FlxSprite = pair(tree);
			eyes.push(spr);
			map.eventsHigh.add(spr);
		}
		map.eventsHigh.add(new MapEvent.Again(map.player));

		during(0.8, t -> dark.alpha = DARK * MapEvent.ease(t / 0.4), function()
		{
			pose('walk_down');
			sound('w7/powercut', 0.9);
			OverworldMusic.duck(0, 0.25);
		});
		var each:Float = Math.min(0.34, 2.6 / Math.max(1, eyes.length));
		var all:Float = each * eyes.length;
		during(all + 1.6, function(t:Float)
		{
			for (i => spr in eyes)
			{
				if (!spr.visible && t >= i * each)
				{
					spr.visible = true;
					if (i == 0) sound('s3k/ghost', 0.5);
					else sound('events/tick', 0.22, 0.7 + 0.5 * i / eyes.length);
				}
				if (t > all + 0.7) spr.animation.play('wide');
			}
			pose(t < all * 0.55 ? 'walk_down' : t < all + 0.6 ? 'walk_left' : 'walk_right');
		});
		during(0.45, t -> dark.alpha = DARK * (1 - MapEvent.ease(t / 0.45)), function()
		{
			for (spr in eyes) spr.visible = false;
			sound('events/pop', 0.6, 0.5);
		});
		// ya con luz, Tetoling: esos arboles eran sus alumnos (el usuario, 29/12/2026)
		during(0.5);
		var speech:EventSpeech = new EventSpeech('teto', map.camHUD);
		map.eventsHud.add(speech);
		for (text in backend.GameLines.list('event_forest')) line(speech, text);
		then(() -> OverworldMusic.duck(1, 0.8));
	}

	override public function remains()
	{
		// el que esta mas cerca de Midnight, por encima del camino
		var best:Float = Math.POSITIVE_INFINITY;
		var chosen:Array<Float> = null;
		for (tree in (MapEvent.data().trees : Array<Array<Float>>))
		{
			var far:Float = MapEvent.distance(tree, [144, 168]);
			if (tree[1] >= 168 || far >= best) continue;
			best = far;
			chosen = tree;
		}
		if (chosen != null) map.eventsLow.add(last = pair(chosen));
	}

	override public function idle(elapsed:Float)
	{
		if (last == null) return;
		blink -= elapsed;
		// dos miradas seguidas y, despues, un buen rato cerrados
		last.visible = blink < 1.2 && blink > 0.5 || blink < 0.35 && blink > 0;
		if (blink <= 0) blink = FlxG.random.float(6, 11);
	}
}
