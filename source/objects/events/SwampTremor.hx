package objects.events;

import backend.OverworldMusic;
import states.OverworldState;

/**
 * W10, de Hito Mania a la siguiente, nadando: un temblor pequeno y el agua del pantano burbujea un poco. Ni acercamiento, ni se queda nada
 * (el usuario, 25/12/2026; antes nadaba una sombra enorme por debajo y asomaban dos ojos). Las burbujas van por debajo del dibujo de la tierra: solo se ven en el agua.
 * Al calmarse habla Raymond (el, 29/12/2026), con BF a flote, y despues sigue nadando mas deprisa. Si ella aun no ha salido, se queda mudo.
 */
@:access(states.OverworldState)
class SwampTremor extends MapEvent
{
	static inline final BUBBLES:Int = 44;
	/** El agua que se ve desde ahi (x, y, ancho, alto): el estanque de BF, su brazo y el de arriba. La mitad, en el primero. */
	static final POOLS:Array<Array<Float>> = [[146, 112, 44, 38], [108, 112, 34, 7], [146, 112, 44, 38], [94, 10, 28, 16]];
	static inline final TREMOR:Float = 2.2;
	static inline final BOIL:Float = 3.4;
	static final RIM:FlxColor = 0xFFAAEC96;

	var bubbles:Array<FlxSprite> = [];
	/** De cada burbuja: donde sale, cuando y lo que dura. */
	var born:Array<{x:Float, y:Float, at:Float, life:Float}> = [];
	var tremble:Int = 0;

	override function stopAt():Float return 48;

	/** Tres tamanos en una tira: la burbuja crece al subir. */
	function bubble():FlxSprite
	{
		var strip:FlxSprite = blank(21, 7);
		for (n => size in [3, 5, 7])
		{
			var from:Int = Std.int((7 - size) / 2);
			MapEvent.paint(strip, n * 7 + from + 1, from, size - 2, 1, RIM);
			MapEvent.paint(strip, n * 7 + from + 1, from + size - 1, size - 2, 1, RIM);
			MapEvent.paint(strip, n * 7 + from, from + 1, 1, size - 2, RIM);
			MapEvent.paint(strip, n * 7 + from + size - 1, from + 1, 1, size - 2, RIM);
		}
		var spr:FlxSprite = new FlxSprite().loadGraphic(strip.graphic, true, 7, 7);
		spr.animation.add('size', [0, 1, 2], 0);
		spr.animation.play('size');
		spr.antialiasing = false;
		spr.visible = false;
		return spr;
	}

	override function always(elapsed:Float)
	{
		if (Std.int(time * 25) == Std.int((time - elapsed) * 25)) return;
		shakeX = FlxG.random.int(-tremble, tremble);
		shakeY = FlxG.random.int(-tremble, tremble);
	}

	override public function begin()
	{
		for (i in 0...BUBBLES)
		{
			var spr:FlxSprite = bubble();
			bubbles.push(spr);
			map.eventsUnder.add(spr);
			var pool:Array<Float> = POOLS[i % POOLS.length];
			born.push({
				x: pool[0] + FlxG.random.float(0, pool[2]),
				y: pool[1] + FlxG.random.float(0, pool[3]),
				at: 0.35 + (BOIL - 1.3) * i / BUBBLES,
				life: FlxG.random.float(0.6, 0.95)
			});
		}
		var floor:Float = map.player.y;
		during(BOIL, function(t:Float)
		{
			tremble = t < TREMOR ? 1 : 0;
			for (i => spr in bubbles)
			{
				var k:Float = (t - born[i].at) / born[i].life;
				spr.visible = k >= 0 && k < 1;
				if (!spr.visible) continue;
				spr.animation.curAnim.curFrame = Std.int(k * 2.9);
				spr.alpha = Math.min(1, 1.6 * (1 - k));
				spr.setPosition(Math.round(born[i].x) - 3, Math.round(born[i].y - k * 6) - 3);
			}
			map.player.y = floor + Math.sin(t * 5) * (1 - t / BOIL);
		}, function()
		{
			pose('swim_down');
			OverworldMusic.duck(0.4, 0.3);
			sound('s3k/quake', 0.7);
			for (i in 0...9) later(0.4 + i * 0.27, () -> sound('events/bubble', 0.28, 0.7 + (i * 7) % 10 / 14));
		});
		if (backend.Raymond.phase >= backend.Raymond.MET || Main.isTestRun())
		{
			var talk:RaymondDialogue = raymond();
			for (text in backend.GameLines.list('event_tremor')) tell(talk, text, '', _ -> map.player.y = floor + Math.sin(time * 2.2) * 0.8);
			hurry = 1.5;
		}
		then(function()
		{
			for (spr in bubbles) spr.visible = false;
			map.player.y = floor;
			map.player.animation.resume();
			OverworldMusic.duck(1, 0.6);
		});
	}
}
