package objects.events;

import backend.DrawingShow;
import backend.OverworldMusic;
import objects.map.MapStorm;
import objects.platform.PlatformRace;
import states.OverworldState;

/** Una de las ordenes de MariSAD: la frase, hacia donde y cuando vale. */
typedef SurpriseOrder =
{
	var line:ShowLine;
	var x:Int;
	var y:Int;
	var done:Void->Bool;
}

/**
 * W14, de Ballistic a Mesmerizer (28/12/2026, pedido por el usuario; docs/PLAN_DIBUJO_MARISAD.md): MariSAD cae del cielo con el traje que se le eligio, le dice a BF que tiene una
 * sorpresa y donde ponerse (**lo mueve el jugador**, con las flechas), y le cae un rayo. BF despierta en la capsula (`states/DrawingShowState`). Si pierde o se sale, el evento
 * vuelve a saltar, mas corto; solo se da por visto al ganar (backend/DrawingShow). Lo que dice, en `data/raymond/drawing.json`.
 */
@:access(states.OverworldState)
@:access(objects.map.MapStorm)
class MariSurprise extends MapEvent
{
	/** Donde aterriza ella y donde esta la cruz, en el mapa de W14. */
	static inline final HER_X:Int = 146;
	static inline final HER_Y:Int = 152;
	static inline final MARK_X:Int = 117;
	static inline final MARK_Y:Int = 147;
	/** Hasta donde se puede mover BF, y lo que anda por segundo. */
	static inline final ROOM_X:Int = 9;
	static inline final ROOM_Y:Int = 6;
	static inline final STEP:Float = 20;
	/** Sin moverse este rato, una flecha junto a el le dice hacia donde. */
	static inline final HINT_AFTER:Float = 3;

	var talk:RaymondDialogue;
	var her:FlxSprite;
	var shadow:FlxSprite;
	var streaks:FlxSprite;
	var mark:FlxSprite;
	var hint:FlxSprite;
	var still:Float = 0;
	/** Tiempo que lleva cumplida la orden. */
	var held:Float = 0;

	override function stopAt():Float return length * 0.46;

	/** Su casilla de `marisad_map`: 6, saludando; 3, senalando a la izquierda; 2, hacia abajo. */
	function look(frame:Int)
		her.animation.frameIndex = frame;

	override public function begin()
	{
		var tries:Int = DrawingShow.tries();
		for (name in ['overworld/thunder_near', 'platform/smw_thud', 'platform/appear']) Paths.sound(name);
		talk = new RaymondDialogue(200, 112, 880, 196);
		talk.setName(PlatformRace.NAME, PlatformRace.COLOR);
		talk.samples = PlatformRace.VOICE;
		talk.visible = false;
		talk.cameras = [map.camHUD];
		map.eventsHud.add(talk);

		map.eventsLow.add(mark = cross());
		map.eventsLow.add(shadow = blank(14, 5));
		for (row in 0...5)
		{
			var half:Int = [4, 6, 7, 6, 4][row];
			MapEvent.paint(shadow, 7 - half, row, half * 2, 1, 0x90000000);
		}
		shadow.setPosition(HER_X - 7, HER_Y - 3);
		her = new FlxSprite().loadGraphic(Paths.image(backend.platform.PlatformLevels.dressed('overworld/events/marisad_map')), true, 16, 16);
		her.antialiasing = false;
		look(6);
		map.eventsHigh.add(streaks = blank(13, 28));
		for (line in [[0, 4], [6, 0], [12, 7]]) MapEvent.paint(streaks, line[0], line[1], 1, 21, FlxColor.WHITE);
		map.eventsHigh.add(her);
		map.eventsHigh.add(hint = arrow());
		mark.visible = shadow.visible = her.visible = streaks.visible = hint.visible = false;

		during(0.5, function(t:Float)
		{
			shadow.visible = true;
			shadow.scale.set(0.3 + t, 0.3 + t);
		}, function()
		{
			pose('walk_right');
			OverworldMusic.duck(0.35, 0.5);
		});
		during(0.42, function(t:Float)
		{
			var k:Float = t / 0.42;
			her.visible = streaks.visible = k < 1;
			her.setPosition(HER_X - 8, FlxMath.lerp(-24, HER_Y - 16, k * k));
			streaks.setPosition(HER_X - 6, her.y - 30);
		}, () -> sound('platform/smw_spinjump', 0.5, 0.7));
		during(0.5, function(t:Float)
		{
			her.visible = true;
			streaks.visible = false;
			her.setPosition(HER_X - 8, HER_Y - 16);
			shakeY = t < 0.25 ? (Std.int(t * 24) % 2 == 0 ? 2 : -1) : 0;
		}, () -> sound('platform/smw_thud'));
		if (tries < 1)
		{
			for (one in DrawingShow.lines('map_first')) speak(one);
			then(() -> mark.visible = true);
			var orders:Array<ShowLine> = DrawingShow.lines('map_orders');
			var ways:Array<{x:Int, y:Int, look:Int, done:Void->Bool}> = [
				{x: -1, y: 0, look: 3, done: () -> map.playerX <= hx - 5},
				{x: 0, y: 1, look: 2, done: () -> map.playerY >= hy + 5},
				{x: 0, y: -1, look: 6, done: () -> map.playerY <= MARK_Y - 1},
				{x: 1, y: 0, look: 3, done: () -> map.playerX >= MARK_X}
			];
			for (i => way in ways)
				if (i < orders.length) order({line: orders[i], x: way.x, y: way.y, done: way.done}, way.look);
			for (one in DrawingShow.lines('map_still')) speak(one, settle);
		}
		else
		{
			then(() -> mark.visible = true);
			// ya sabe donde: hasta la cruz, por donde quiera
			for (one in DrawingShow.lines(tries < 2 ? 'map_second' : 'map_again'))
				order({line: one, x: 0, y: 0, done: () -> Math.abs(map.playerX - MARK_X) < 1.6 && Math.abs(map.playerY - MARK_Y) < 1.6}, 6);
		}
		then(() -> OverworldMusic.duck(0, 0.3));
		during(0.6, settle);
		strike();
	}

	/** Una frase suya, que se pasa con aceptar. */
	function speak(line:ShowLine, ?each:Float->Void)
		steps.push({
			seconds: 0,
			each: each,
			start: function()
			{
				look(6);
				talk.arrow = true;
				talk.say(line.text, line.tone);
			},
			until: () -> passed(talk.finished, talk.finish, () -> talk.visible = false)
		});

	/** Una orden: se queda en el cuadro hasta que el jugador lleva a BF. */
	function order(what:SurpriseOrder, frame:Int)
		steps.push({
			seconds: 0,
			each: _ -> move(what),
			start: function()
			{
				look(frame);
				still = held = 0;
				talk.arrow = false;
				talk.say(what.line.text, what.line.tone);
			},
			until: function():Bool
			{
				if (!what.done()) held = 0;
				else held += FlxG.elapsed;
				if (held <= 0.15 || !talk.finished) return false;
				hint.visible = false;
				talk.visible = false;
				sound('overworld/move', 0.8);
				return true;
			}
		});

	/** BF, con las flechas del mapa, sin salirse de su sitio. */
	function move(what:SurpriseOrder)
	{
		var x:Int = 0, y:Int = 0;
		if (Controls.instance.pressed('ow_left')) x--;
		if (Controls.instance.pressed('ow_right')) x++;
		if (Controls.instance.pressed('ow_up')) y--;
		if (Controls.instance.pressed('ow_down')) y++;
		// en las pruebas va solo
		if (Main.isTestRun() && clock > 0.9 && !what.done())
		{
			x = what.x != 0 || what.y != 0 ? what.x : sign(MARK_X - map.playerX);
			y = what.x != 0 || what.y != 0 ? what.y : sign(MARK_Y - map.playerY);
		}
		if (what.done() && held > 0) x = y = 0; // ya esta: que no se pase
		still = x == 0 && y == 0 ? still + FlxG.elapsed : 0;
		if (x != 0 || y != 0)
		{
			map.playerX = FlxMath.bound(map.playerX + x * STEP * FlxG.elapsed, hx - ROOM_X, hx + ROOM_X);
			map.playerY = FlxMath.bound(map.playerY + y * STEP * FlxG.elapsed, hy - ROOM_Y, hy + ROOM_Y + 1);
			pose(x < 0 ? 'walk_left' : x > 0 ? 'walk_right' : y < 0 ? 'walk_up' : 'walk_down', true);
			map.updatePlayerPosition();
		}
		else pose(map.player.animation.curAnim != null ? map.player.animation.curAnim.name : 'walk_right');

		hint.visible = still > HINT_AFTER && !what.done() && Std.int(time * 4) % 2 == 0;
		if (!hint.visible) return;
		var toX:Int = what.x, toY:Int = what.y;
		if (toX == 0 && toY == 0) // hacia la cruz
		{
			if (Math.abs(map.playerX - MARK_X) > Math.abs(map.playerY - MARK_Y)) toX = sign(MARK_X - map.playerX);
			else toY = sign(MARK_Y - map.playerY);
		}
		hint.angle = toX > 0 ? 0 : toX < 0 ? 180 : toY > 0 ? 90 : -90;
		hint.setPosition(Math.floor(map.playerX) + toX * 14 - 3, Math.floor(map.playerY) - 7 + toY * 15 - 3);
	}

	static inline function sign(value:Float):Int
		return value > 0.5 ? 1 : value < -0.5 ? -1 : 0;

	/** El ultimo medio paso, hasta la cruz justa. */
	function settle(t:Float)
	{
		map.playerX = FlxMath.lerp(map.playerX, MARK_X, 0.2);
		map.playerY = FlxMath.lerp(map.playerY, MARK_Y, 0.2);
		pose('walk_down');
		map.updatePlayerPosition();
	}

	/** El rayo, los destellos y todo a negro. */
	function strike()
	{
		var bolt:FlxSprite = null;
		var glow:FlxSprite = cover(FlxColor.WHITE);
		var black:FlxSprite = cover(FlxColor.BLACK);
		during(1.1, function(t:Float)
		{
			bolt.visible = (t < 0.09 || t >= 0.15) && t < 0.5;
			bolt.alpha = t < 0.3 ? 1 : 1 - (t - 0.3) / 0.2;
			if (ClientPrefs.data.flashing)
			{
				glow.alpha = t < 0.09 ? 0.85 : t < 0.15 ? 0.15 : 0.7 * Math.exp(-(t - 0.15) * 4);
				var odd:Bool = t < 0.8 && Std.int(t * 18) % 2 == 0; // en negativo, como en los dibujos
				if (odd) map.player.setColorTransform(-1, -1, -1, 1, 255, 255, 255);
				else map.player.setColorTransform();
			}
			else glow.alpha = 0.3 * Math.exp(-t * 3);
			shakeX = t < 0.7 ? FlxG.random.int(-2, 2) : 0;
			black.alpha = Math.max(0, (t - 0.55) / 0.5);
		}, function()
		{
			mark.visible = false;
			look(6);
			map.eventsHigh.add(bolt = lightning());
			map.eventsHigh.add(glow);
			map.eventsHigh.add(black);
			if (map.storm != null) map.storm.next = 1000;
			sound('overworld/thunder_near', 1);
		});
		during(0.5, _ -> black.alpha = 1);
		// se va del mapa: el evento no se apunta hasta ganar
		steps.push({
			seconds: 0,
			each: null,
			start: function()
			{
				FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
				MusicBeatState.switchState(new states.DrawingShowState());
			},
			until: () -> false
		});
	}

	/** El rayo de la tormenta de W14 (`MapStorm.crawl`), desde arriba del todo hasta BF. */
	function lightning():FlxSprite
	{
		var spr:FlxSprite = blank(MapStorm.WIDTH, MARK_Y);
		var storm:MapStorm = map.storm;
		if (storm == null) return spr;
		var old:FlxSprite = storm.bolt;
		storm.bolt = spr;
		var trunk:Array<Array<Int>> = storm.crawl(Std.int(MapStorm.WIDTH / 2), 0, MARK_Y, 0);
		for (i in 0...3)
		{
			var from:Array<Int> = trunk[FlxG.random.int(Std.int(trunk.length * 0.15), Std.int(trunk.length * 0.7))];
			storm.crawl(from[0], from[1], Std.int(Math.min(MARK_Y, from[1] + FlxG.random.int(8, 18))), FlxG.random.bool() ? 1 : -1);
		}
		storm.bolt = old;
		spr.dirty = true;
		spr.setPosition(MARK_X - trunk[trunk.length - 1][0], 0);
		return spr;
	}

	/** La cruz roja del suelo. */
	function cross():FlxSprite
	{
		var spr:FlxSprite = blank(9, 7);
		for (k in 0...7)
			for (x in [k, 7 - k]) MapEvent.paint(spr, x, k, 2, 1, 0xFFFF5050);
		spr.setPosition(MARK_X - 4, MARK_Y - 3);
		return spr;
	}

	function arrow():FlxSprite
	{
		var spr:FlxSprite = blank(7, 7);
		for (k in 0...4) MapEvent.paint(spr, 2 + k, k, 1, 7 - k * 2, 0xFFFFE070);
		return spr;
	}
}
