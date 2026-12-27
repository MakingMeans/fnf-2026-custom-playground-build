package objects.platform;

import backend.InputFormatter;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.input.keyboard.FlxKey;
import openfl.display.BitmapData;
import openfl.geom.Point;

/**
 * La tabla de los controles (27/12/2026, idea del usuario): la del vestibulo de «Power Star Archives», pero con las teclas que tenga puestas el jugador, o los
 * botones si juega con mando. La blanca, la primera de cada accion; la oscura, la segunda. Es una pieza del editor ('board'): se ve detras de todo y no se toca.
 * Sus dibujos, de tools/build_platform_board.py.
 */
class PlatformBoard extends FlxSprite
{
	/** Lo que ocupa, en casillas: el dibujo mide media menos de alto y va pegado abajo. */
	public static inline final WIDE:Int = 15;
	public static inline final HIGH:Int = 6;

	/** El orden de las letras en board_keys, lo que ocupa cada una alli y donde estan las formas (x, ancho, alto; todas en la fila 20). */
	static final ORDER:String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#+-*/.,;'[]=`\\";
	static inline final SMALL:Int = 6;
	static inline final BIG:Int = 8;
	static inline final SHAPES:Int = 20;
	static final ROUND:Array<Int> = [0, 12, 12];
	static final LEFT_END:Array<Int> = [16, 2, 9];
	static final RIGHT_END:Array<Int> = [25, 2, 9];
	static final ARROWS:Map<String, Array<Int>> = ['left' => [32, 7, 9], 'right' => [44, 7, 9], 'up' => [56, 7, 8], 'down' => [68, 7, 8]];

	/** Accion, el centro de su columna y lo que cabe en ella. */
	static final SPOTS:Array<{action:String, x:Int, room:Int}> = [{action: 'pf_left', x: 20, room: 23}, {action: 'pf_right', x: 43, room: 23},
		{action: 'pf_jump', x: 76, room: 35}, {action: 'pf_down', x: 108, room: 21}, {action: 'pf_run', x: 140, room: 35}, {action: 'pf_up', x: 180, room: 35}];
	/** El centro de las dos filas. */
	static final ROWS:Array<Int> = [45, 65];

	static inline final WHITE:Int = 0xFFF8F8F8;
	static inline final INK:Int = 0xFF0B1B14;
	static inline final GREEN:Int = 0xFF286048;

	var pieces:BitmapData;
	var pad:Bool = false;

	public function new()
	{
		super();
		antialiasing = false;
		pieces = Paths.image('platform/board_keys', null, false).bitmap;
		paint();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (pad != onPad()) paint(); // ha cogido el mando, o lo ha dejado
	}

	/** Juega con mando. En debug, `-dm-pad` lo finge. */
	static function onPad():Bool
		return Controls.instance.controllerMode #if debug || Sys.args().contains('-dm-pad') #end;

	function paint()
	{
		pad = onPad();
		var out:BitmapData = new BitmapData(WIDE * 16, HIGH * 16, true, 0);
		var empty:BitmapData = Paths.image('platform/board', null, false).bitmap;
		out.copyPixels(empty, empty.rect, new Point(0, out.height - empty.height));
		var down:Int = out.height - empty.height;
		for (spot in SPOTS)
		{
			var names:Array<String> = pad ? [for (button in (Controls.instance.gamepadBinds.get(spot.action) ?? [])) if (button != NONE) buttonName(button)]
				: [for (key in (Controls.instance.keyboardBinds.get(spot.action) ?? [])) if (key != NONE) keyName(key)];
			for (i in 0...Std.int(Math.min(ROWS.length, names.length))) key(out, names[i], spot.x, ROWS[i] + down, spot.room, i == 0 ? WHITE : INK);
		}
		loadGraphic(FlxG.bitmap.add(out, true));
	}

	static function keyName(key:FlxKey):String
		return switch (key)
		{
			case LEFT: 'left';
			case RIGHT: 'right';
			case UP: 'up';
			case DOWN: 'down';
			default: InputFormatter.getKeyName(key).toUpperCase();
		}

	static function buttonName(button:FlxGamepadInputID):String
		return switch (button)
		{
			case DPAD_LEFT: 'left';
			case DPAD_RIGHT: 'right';
			case DPAD_UP: 'up';
			case DPAD_DOWN: 'down';
			case LEFT_STICK_DIGITAL_LEFT, LEFT_STICK_DIGITAL_RIGHT, LEFT_STICK_DIGITAL_UP, LEFT_STICK_DIGITAL_DOWN: 'LS';
			case RIGHT_STICK_DIGITAL_LEFT, RIGHT_STICK_DIGITAL_RIGHT, RIGHT_STICK_DIGITAL_UP, RIGHT_STICK_DIGITAL_DOWN: 'RS';
			case LEFT_TRIGGER, LEFT_TRIGGER_BUTTON: 'LT';
			case RIGHT_TRIGGER, RIGHT_TRIGGER_BUTTON: 'RT';
			case LEFT_SHOULDER: 'LB';
			case RIGHT_SHOULDER: 'RB';
			case A: 'A';
			case B: 'B';
			case X: 'X';
			case Y: 'Y';
			default: InputFormatter.getGamepadName(button).toUpperCase();
		}

	/** Una tecla centrada en ese sitio: la flecha, sola; una letra, en su circulo; un nombre, en su pastilla, recortado si no cabe. */
	function key(out:BitmapData, name:String, x:Int, y:Int, room:Int, color:Int)
	{
		var arrow:Array<Int> = ARROWS.get(name);
		if (arrow != null)
		{
			put(out, arrow[0], SHAPES, arrow[1], arrow[2], x - 3, y - 4, color);
			return;
		}
		name = [for (char in name.split('')) if (ORDER.indexOf(char) > -1) char].join('');
		if (name.length < 1) return;
		if (name.length == 1)
		{
			var at:Int = ORDER.indexOf(name), wide:Int = wideOf(at, true);
			put(out, ROUND[0], SHAPES, ROUND[1], ROUND[2], x - 6, y - 6, color);
			put(out, at * BIG, 8, wide, 8, x - (wide >> 1), y - 4, GREEN);
			return;
		}
		while (name.length > 2 && long(name) + 4 > room) name = name.substr(0, name.length - 1);
		var wide:Int = long(name) + 4;
		var from:Int = x - (wide >> 1);
		put(out, LEFT_END[0], SHAPES, LEFT_END[1], LEFT_END[2], from, y - 4, color);
		put(out, RIGHT_END[0], SHAPES, RIGHT_END[1], RIGHT_END[2], from + wide - 2, y - 4, color);
		out.fillRect(new openfl.geom.Rectangle(from + 2, y - 4, wide - 4, 9), color);
		from += 2;
		for (char in name.split(''))
		{
			var at:Int = ORDER.indexOf(char), size:Int = wideOf(at, false);
			put(out, at * SMALL, 0, size, 6, from, y - 2, GREEN);
			from += size + 1;
		}
	}

	function long(name:String):Int
	{
		var sum:Int = -1;
		for (char in name.split('')) sum += wideOf(ORDER.indexOf(char), false) + 1;
		return sum;
	}

	/** Lo ancha que es esa letra: hasta su ultimo pixel. */
	function wideOf(at:Int, big:Bool):Int
	{
		var cell:Int = big ? BIG : SMALL;
		var x:Int = cell - 1;
		while (x > 0)
		{
			for (y in 0...(big ? 8 : 6)) if (pieces.getPixel32(at * cell + x, (big ? 8 : 0) + y) >>> 24 > 0) return x + 1;
			x--;
		}
		return 1;
	}

	function put(out:BitmapData, fromX:Int, fromY:Int, wide:Int, high:Int, x:Int, y:Int, color:Int)
		for (j in 0...high)
			for (i in 0...wide)
				if (pieces.getPixel32(fromX + i, fromY + j) >>> 24 > 0) out.setPixel32(x + i, y + j, color);
}
