package objects.events;

import backend.OverworldData;
import backend.OverworldMusic;
import states.OverworldState;

/** Una estrella del rotulo: de donde sale, a donde va y cuando. */
typedef LuckyStar =
{
	var sprite:FlxSprite;
	var from:Array<Float>;
	var to:Array<Float>;
	var delay:Float;
	var lift:Float;
}

/**
 * Lost World, de Rabbit Hole al ultimo castillo: las estrellas de LOST WORLD se sueltan y escriben GOOD LUCK, letra a letra. Asi se queda
 * hasta que se gana Hakurei II. Los trozos son casillas de 8x8 de la propia hoja del rotulo, con sus ocho fotogramas de brillo.
 */
@:access(states.OverworldState)
class GoodLuckStars extends MapEvent
{
	static final LETTERS:Map<String, Array<String>> = [
		'G' => ['###', '#..', '#.#', '#.#', '###'], 'O' => ['###', '#.#', '#.#', '#.#', '###'], 'D' => ['##.', '#.#', '#.#', '#.#', '##.'],
		'L' => ['#..', '#..', '#..', '#..', '###'], 'U' => ['#.#', '#.#', '#.#', '#.#', '###'], 'C' => ['###', '#..', '#..', '#..', '###'],
		'K' => ['#.#', '#.#', '##.', '#.#', '#.#']
	];
	static inline final SHEET:String = 'overworld/worldl/stars';
	static inline final CELL:Int = 8;
	/** Donde empieza el letrero: GOOD arriba y LUCK debajo, en el hueco de abajo a la izquierda, sin pisar la tuberia, los nodos ni los caminos (25/12/2026). */
	static inline final SIGN_X:Int = 26;
	static inline final GOOD_Y:Int = 78;
	static inline final LUCK_Y:Int = 122;

	var sign:FlxSprite;
	var stars:Array<LuckyStar> = [];
	var spare:Array<LuckyStar> = [];

	override function stopAt():Float return length * 0.4;

	/** Una casilla del rotulo (columna y fila), con su brillo: la hoja lleva los ocho fotogramas en dos columnas y cuatro filas. */
	function star(column:Int, row:Int):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.loadGraphic(Paths.image(SHEET, null, false), true, CELL, CELL);
		var frames:Array<Int> = [for (i in 0...8) (Std.int(i / 2) * 10 + row) * 48 + (i % 2) * 24 + column];
		spr.animation.add('shine', frames, 8, true);
		spr.animation.play('shine', true, false, FlxG.random.int(0, 7));
		spr.antialiasing = false;
		return spr;
	}

	function findSign():Bool
	{
		for (spr in map.spritesBack.members)
			if (spr != null && spr.graphic != null && spr.graphic.key != null && spr.graphic.key.indexOf(SHEET) > -1) sign = spr;
		return sign != null;
	}

	/** `done`: ya colocadas. */
	function build(done:Bool)
	{
		if (!findSign()) return;
		sign.visible = false;
		var cells:Array<Array<Int>> = MapEvent.data().stars;
		var count:Int = 0;
		for (n => letter in 'GOODLUCK'.split(''))
		{
			var inLetter:Int = 0;
			for (y => row in LETTERS[letter])
				for (x in 0...row.length)
				{
					if (row.charAt(x) != '#') continue;
					var cell:Array<Int> = cells[count % cells.length];
					var spr:FlxSprite = count % 4 == 3 ? star(0, 1) : star(0, 0);
					var from:Array<Float> = [sign.x + cell[0] * CELL, sign.y + cell[1] * CELL];
					var to:Array<Float> = [SIGN_X + n % 4 * 32 + x * CELL, (n < 4 ? GOOD_Y : LUCK_Y) + y * CELL];
					stars.push({sprite: spr, from: from, to: to, delay: n * 0.34 + inLetter * 0.02, lift: 10 + count % 5 * 3});
					spr.setPosition(done ? to[0] : from[0], done ? to[1] : from[1]);
					map.eventsLow.add(spr);
					inLetter++;
					count++;
				}
		}
		if (done) return;
		// las que sobran se apagan
		for (i in count...cells.length)
		{
			var spr:FlxSprite = star(cells[i][0], cells[i][1]);
			var from:Array<Float> = [sign.x + cells[i][0] * CELL, sign.y + cells[i][1] * CELL];
			spr.setPosition(from[0], from[1]);
			spare.push({sprite: spr, from: from, to: from, delay: 0, lift: 0});
			map.eventsLow.add(spr);
		}
	}

	override public function begin()
	{
		during(3.7, function(t:Float)
		{
			for (star in stars)
			{
				var k:Float = MapEvent.ease((t - star.delay) / 0.75);
				star.sprite.setPosition(Math.round(star.from[0] + (star.to[0] - star.from[0]) * k),
					Math.round(star.from[1] + (star.to[1] - star.from[1]) * k - Math.sin(Math.PI * k) * star.lift));
			}
			for (star in spare)
			{
				star.sprite.visible = t < 0.8 && Std.int(t * 12 + star.from[0]) % 3 != 0;
				star.sprite.y = Math.round(star.from[1] - t * 20);
			}
		}, function()
		{
			build(false);
			pose('walk_down');
			OverworldMusic.duck(0.12, 0.4);
			for (letter in 0...8) later(letter * 0.34 + 0.75, () -> sound('danmaku/letter', 0.9, 1 + 0.04 * letter));
		});
		// las letras las ha cogido MariSAD (el usuario, 29/12/2026); quien aun no la conoce ve las estrellas y nada mas
		if (backend.platform.PlatformLevels.marisad('') > 0)
		{
			var talk:RaymondDialogue = marisad();
			for (text in backend.GameLines.list('event_luck')) tell(talk, text);
		}
		then(() -> OverworldMusic.duck(1, 1));
	}

	override public function remains()
	{
		if (stars.length < 1 && !OverworldData.isCompleted('worldl', 'castillo')) build(true);
	}
}
