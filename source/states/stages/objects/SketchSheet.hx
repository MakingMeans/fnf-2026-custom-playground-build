package states.stages.objects;

import flixel.input.gamepad.FlxGamepadInputID;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;
import haxe.Json; // el de Haxe: con 450 KB, TJSON tardaba

/**
 * Una hoja con un dibujo a medio hacer, el lapiz con el que se completa y su nota (28/12/2026: sacado de `SketchPages`, sin cambiar nada, para usarlo tambien fuera
 * de una cancion, en `DrawingShowState`). Quien la usa la pone en pantalla, la mueve por `paper` (con `place` despues) y le dice cuanto tiempo queda.
 *
 * Cada dibujo, en `data/sketches.json` (tools/build_sketches.py; `image`, lo que se ve, y los trazos `done` y `todo`, para puntuar). La nota es la precision de verdad
 * (el usuario, 30/12/2026: uno regular no puede pasar de 90): cuanto de lo rojo lleva tinta encima, por cuanto de la tinta va por lo rojo. Cada punto vale entero a
 * `NEAR` px o menos y nada a `FAR`; repasar lo ya hecho ni suma ni resta. Garabatear la hoja entera da un 5 %. Clic derecho: empezar otra vez.
 */
class SketchSheet
{
	/** Radio del lapiz. Era 6; desde el 28/12/2026, un poco mas fino y con menos margen: que pida algo de esfuerzo, sin ser dificil (el usuario). */
	static inline final BRUSH:Float = 4.5;
	/** Hasta donde el trazo vale entero y desde donde no vale nada (px): entre medias, su parte. Medido con jugadores simulados: docs/specs/song-sections.md. */
	static inline final NEAR:Float = 3.5;
	static inline final FAR:Float = 11;
	/** La tinta que repasa lo ya hecho, a menos de esto, no cuenta. */
	static inline final BESIDE:Float = 4;
	/** Las notas en que cambia lo que se dice (`drawing_grade` en data/game_lines.json; la primera frase, para la hoja en blanco). */
	static final GRADES:Array<Float> = [50, 60, 70, 85, 97];
	static inline final PAD_SPEED:Float = 460;
	static inline final INK:FlxColor = 0xFF2B2F77;
	/** Lo que la hoja ya trae dibujado. */
	static inline final DONE_INK:FlxColor = 0xFF3A3642;
	/** Casilla de la rejilla donde se apunta la tinta (px). */
	static inline final CELL:Int = 3;
	static inline final SCRATCH:Float = 0.6;

	/** Todos, por su nombre. */
	public var drawings(default, null):Dynamic;
	public var paper(default, null):FlxSprite;
	public var title(default, null):FlxText;
	public var hint(default, null):FlxText;
	/** Pinta con el mando: lo ultimo que se ha tocado es el stick. */
	public var padMode(default, null):Bool = false;
	/** No se ha pintado nada. */
	public var blank(get, never):Bool;
	inline function get_blank():Bool return !cells.keys().hasNext();
	/** Los puntos que tiene que recorrer el bot, y por cual va. */
	public var botAt(default, null):Float = 0;
	public var botTotal(default, null):Float = 0;

	var cam:FlxCamera;
	/** La hoja es un dibujo suyo entero (`art`): se ve tal cual, sin lineas puestas por codigo. */
	var art:Bool = false;
	var photo:FlxSprite;
	var guide:FlxSprite;
	var ink:FlxSprite;
	/** El cursor cuando no hay raton que seguir (mando o bot). */
	var arrow:FlxSprite;
	var clock:FlxSprite;

	/** Los puntos de lo que falta (lo que puntua) y los de lo ya hecho (pintar encima no cuenta como fuera). */
	var points:Array<Array<Float>> = [];
	var given:Array<Array<Float>> = [];
	var cells:Map<Int, Bool> = new Map();
	/** Lo que hay que completar, y lo que ya esta. */
	var strokes:Array<Array<Float>> = [];
	var ready:Array<Array<Float>> = [];
	var drawing:Bool = false;
	var lastX:Float = 0;
	var lastY:Float = 0;
	var penX:Float = 0;
	var penY:Float = 0;
	var oldMouse:Bool = false;
	var oldSystem:Bool = false;
	var holding:Bool = false;
	/** Por donde va el bot: los trazos que faltan o, con `-scribble`, el garabato. */
	var path:Array<Array<Float>> = [];
	var mouse:FlxPoint = FlxPoint.get();
	var rect:Rectangle = new Rectangle();
	/** Suena mientras se dibuja (los sonidos son los de «Blank», de Frickbear's 3; el usuario, 27/12/2026). */
	var scratch:FlxSound;

	/** `add`: donde se ponen sus piezas, de atras a delante. */
	public function new(cam:FlxCamera, add:FlxSprite->Void)
	{
		this.cam = cam;
		drawings = Json.parse(Paths.getTextFromFile('data/sketches.json'));
		paper = new FlxSprite().loadGraphic(Paths.image('sketch/paper'));
		photo = new FlxSprite();
		guide = new FlxSprite().makeGraphic(Std.int(paper.width), Std.int(paper.height), FlxColor.TRANSPARENT, true);
		ink = new FlxSprite().makeGraphic(Std.int(paper.width), Std.int(paper.height), FlxColor.TRANSPARENT, true);
		arrow = new FlxSprite().loadGraphic(Paths.image('no-party/cursor'));
		arrow.scale.set(2, 2);
		arrow.updateHitbox();
		title = text(26, 0xFF4B4450);
		title.alignment = LEFT;
		hint = text(20, 0xFF6B6470);
		clock = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		for (spr in [paper, photo, guide, ink, title, hint, clock, arrow])
		{
			spr.scrollFactor.set();
			spr.cameras = [cam];
			spr.visible = false;
			spr.antialiasing = ClientPrefs.data.antialiasing && spr != arrow;
			add(spr);
		}
		for (sound in ['page', 'good', 'great', 'bad']) Paths.sound('sketch/$sound');
		scratch = new FlxSound().loadEmbedded(Paths.sound('sketch/draw'), true);
		FlxG.sound.list.add(scratch);
	}

	function text(size:Int, color:FlxColor):FlxText
	{
		var out:FlxText = new FlxText(0, 0, paper.width - 40, '', size);
		out.setFormat(Paths.font('vcr.ttf'), size, color, CENTER);
		return out;
	}

	/** Su imagen, leida antes de que caiga la hoja. */
	public function preload(name:String)
	{
		var image:String = Reflect.field(drawings, name).image;
		if (image != null) Paths.image(image);
	}

	// ------------------------------------------------------------------ la hoja

	/** Ese dibujo, en blanco lo que falta, y todo a la vista. */
	public function load(name:String)
	{
		drawing = padMode = false;
		var drawn:Dynamic = Reflect.field(drawings, name);
		strokes = drawn.todo;
		ready = drawn.done;
		art = drawn.art == true;
		path = Sys.args().contains('-scribble') ? [scribble()] : strokes;
		botAt = botTotal = 0;
		for (stroke in path) botTotal += stroke.length / 2;
		points = spots(strokes);
		given = spots(ready);
		penX = path[0][0];
		penY = path[0][1];
		dots();
		wipe();
		hint.text = backend.InputFormatter.withDodge('Press SPACE to hand it in early');
		var image:String = drawn.image;
		if (image != null) photo.loadGraphic(Paths.image(image));
		for (spr in [title, hint, clock])
		{
			FlxTween.cancelTweensOf(spr);
			spr.alpha = 0;
			FlxTween.tween(spr, {alpha: 1}, 0.25);
		}
		for (spr in [paper, guide, ink, title, hint, clock]) spr.visible = true;
		photo.visible = image != null;
	}

	/** Se acabo de pintar: se queda la hoja sola. */
	public function finish()
	{
		drawing = false;
		scratch.stop();
		arrow.visible = false;
		hideMouse();
		for (spr in [title, hint, clock])
		{
			FlxTween.cancelTweensOf(spr);
			FlxTween.tween(spr, {alpha: 0}, 0.2, {onComplete: _ -> spr.visible = false});
		}
	}

	/** Fuera de la vista. */
	public function hide()
		for (spr in [paper, photo, guide, ink, title, hint, clock, arrow]) spr.visible = false;

	/** El raton de Windows mientras hay hoja (o la flecha, si no lo sigue nadie). */
	public function takeMouse()
	{
		oldMouse = FlxG.mouse.visible;
		oldSystem = FlxG.mouse.useSystemCursor;
		holding = true;
		arrow.visible = false;
		showMouse();
	}

	function showMouse()
	{
		FlxG.mouse.useSystemCursor = true; // antes que `visible`: al ponerlo, flixel lo ensena
		FlxG.mouse.visible = !arrow.visible;
	}

	function hideMouse()
	{
		if (!holding) return;
		holding = false;
		FlxG.mouse.useSystemCursor = oldSystem;
		FlxG.mouse.visible = oldMouse;
	}

	/** La pausa tapa la hoja: el raton de siempre y ningun trazo a medias. */
	public function pause(on:Bool)
	{
		drawing = false;
		scratch.stop();
		if (!holding) return;
		if (on)
		{
			FlxG.mouse.useSystemCursor = oldSystem;
			FlxG.mouse.visible = oldMouse;
		}
		else showMouse();
	}

	/** Todo, donde este el papel. */
	public function place()
	{
		for (spr in [photo, guide, ink])
		{
			spr.setPosition(paper.x, paper.y);
			spr.angle = paper.angle;
		}
		title.setPosition(paper.x + 26, paper.y + 32);
		hint.setPosition(paper.x + 20, paper.y + paper.height - 44);
		clock.setPosition(paper.x + 30, paper.y + paper.height - 16);
		arrow.setPosition(paper.x + penX, paper.y + penY);
	}

	/** Los segundos que quedan de los que habia: la barra de abajo, en rojo al final. */
	public function time(left:Float, whole:Float)
	{
		clock.scale.set(Math.max(1, (paper.width - 60) * Math.max(0, left) / whole), 6);
		clock.updateHitbox();
		clock.color = left < 4 ? 0xFFD84A4A : 0xFF7E86B8;
		hint.color = left < 4 && Std.int(left * 6) % 2 == 0 ? 0xFFD84A4A : 0xFF6B6470;
	}

	/** Los puntos de esos trazos, de dos en dos numeros. */
	function spots(lines:Array<Array<Float>>):Array<Array<Float>>
		return [for (line in lines) for (k in 0...Std.int(line.length / 2)) [line[k * 2], line[k * 2 + 1]]];

	/** Lo ya hecho, en tinta; lo que falta, en lineas de puntos: dos puntos si y uno no. */
	function dots()
	{
		var to:BitmapData = guide.pixels;
		to.fillRect(to.rect, FlxColor.TRANSPARENT);
		if (art) // la imagen ya lo trae todo
		{
			guide.dirty = true;
			return;
		}
		for (line in ready)
		{
			var n:Int = Std.int(line.length / 2);
			for (k in 0...n - 1)
				for (half in 0...3) // un punto cada 4 px: con tres por tramo la linea sale seguida
					dot(to, FlxMath.lerp(line[k * 2], line[k * 2 + 2], half / 3), FlxMath.lerp(line[k * 2 + 1], line[k * 2 + 3], half / 3), 2.6, DONE_INK);
			dot(to, line[n * 2 - 2], line[n * 2 - 1], 2.6, DONE_INK);
		}
		// lo que falta, con un borde blanco: se tiene que ver encima de la imagen
		for (round in 0...2)
			for (stroke in strokes)
				for (k in 0...Std.int(stroke.length / 2))
					if (k % 3 < 2) dot(to, stroke[k * 2], stroke[k * 2 + 1], round == 0 ? 3.6 : 2.4, round == 0 ? FlxColor.WHITE : 0xFF5460B0);
		guide.dirty = true;
	}

	function dot(to:BitmapData, x:Float, y:Float, radius:Float, color:FlxColor)
	{
		var r:Int = Math.ceil(radius);
		for (dy in -r...r + 1)
		{
			var half:Float = radius * radius - dy * dy;
			if (half < 0) continue;
			var w:Float = Math.sqrt(half);
			rect.setTo(Math.round(x - w), Math.round(y + dy), Math.max(1, Math.round(w * 2)), 1);
			to.fillRect(rect, color);
		}
	}

	function wipe()
	{
		ink.pixels.fillRect(ink.pixels.rect, FlxColor.TRANSPARENT);
		ink.dirty = true;
		cells = new Map();
	}

	// ------------------------------------------------------------------ pintar

	/** Un fotograma del jugador. */
	public function draw(elapsed:Float)
	{
		if (FlxG.mouse.justPressedRight) wipe();
		var down:Bool = false;
		if (!readPad(elapsed))
		{
			var pos:FlxPoint = FlxG.mouse.getScreenPosition(cam, mouse);
			penX = FlxMath.bound(pos.x - paper.x, 0, paper.width);
			penY = FlxMath.bound(pos.y - paper.y, 0, paper.height);
			down = FlxG.mouse.pressed;
		}
		else down = padHeld;
		pen(down);
	}

	/** Tras `draw` o `follow`: la flecha o el raton, y el roce del lapiz. */
	public function after(elapsed:Float, bot:Bool)
	{
		if (arrow.visible != (bot || padMode))
		{
			arrow.visible = bot || padMode;
			FlxG.mouse.visible = !arrow.visible;
		}
		scribbling(elapsed);
	}

	/** La entrega el jugador: con mando, esquivar es pintar y se entrega con aceptar. En blanco no se entrega: suele ser un ESPACIO sin querer. */
	public function handed():Bool
		return !blank && Controls.instance.justPressed(padMode ? 'accept' : 'dodge');

	var padHeld:Bool = false;

	function readPad(elapsed:Float):Bool
	{
		var x:Float = 0, y:Float = 0;
		padHeld = false;
		@:privateAccess var buttons:Array<FlxGamepadInputID> = DSWriting.drawButtons();
		for (pad in FlxG.gamepads.getActiveGamepads())
		{
			if (pad == null) continue;
			x += pad.getXAxis(FlxGamepadInputID.LEFT_ANALOG_STICK);
			y += pad.getYAxis(FlxGamepadInputID.LEFT_ANALOG_STICK);
			for (button in buttons) if (pad.checkStatus(button, flixel.input.FlxInput.FlxInputState.PRESSED)) padHeld = true;
		}
		var tilt:Float = Math.min(1, Math.sqrt(x * x + y * y));
		if (FlxG.mouse.justMoved || FlxG.mouse.pressed) padMode = false;
		else if (tilt > DSWriting.PAD_DEAD || padHeld)
		{
			if (!padMode) hint.text = 'Hold ${backend.InputFormatter.actionName('dodge')} to draw, ${backend.InputFormatter.actionName('accept')} to hand it in';
			padMode = true;
		}
		if (!padMode) return false;
		if (tilt > DSWriting.PAD_DEAD)
		{
			var speed:Float = PAD_SPEED * Math.pow((tilt - DSWriting.PAD_DEAD) / (1 - DSWriting.PAD_DEAD), DSWriting.PAD_CURVE) * elapsed / tilt;
			penX = FlxMath.bound(penX + x * speed, 0, paper.width);
			penY = FlxMath.bound(penY + y * speed, 0, paper.height);
		}
		return true;
	}

	/** El cursor esta en `penX`, `penY`: si pinta, une con donde estaba. */
	function pen(down:Bool)
	{
		if (down)
		{
			if (!drawing) lastX = penX;
			if (!drawing) lastY = penY;
			var far:Float = Math.sqrt((penX - lastX) * (penX - lastX) + (penY - lastY) * (penY - lastY));
			var n:Int = Std.int(Math.max(1, Math.ceil(far / 2)));
			for (i in 0...n + 1)
			{
				var x:Float = FlxMath.lerp(lastX, penX, i / n), y:Float = FlxMath.lerp(lastY, penY, i / n);
				dot(ink.pixels, x, y, BRUSH, INK);
				cells.set(Std.int(y / CELL) * 1000 + Std.int(x / CELL), true);
			}
			ink.dirty = true;
			lastX = penX;
			lastY = penY;
		}
		drawing = down;
	}

	/** El roce del lapiz: suena mientras se pinta y se apaga en un momento al levantarlo. */
	function scribbling(elapsed:Float)
	{
		if (drawing)
		{
			if (!scratch.playing) scratch.play(true);
			scratch.volume = SCRATCH;
		}
		else if (scratch.playing)
		{
			scratch.volume -= elapsed * 8;
			if (scratch.volume <= 0) scratch.stop();
		}
	}

	/** El bot sigue los trazos con algo de pulso, a `speed` puntos por segundo y hasta el punto `end`. */
	public function follow(elapsed:Float, speed:Float, end:Float)
	{
		var to:Float = Math.min(end, botAt + speed * elapsed);
		while (botAt < to)
		{
			var at:Int = Std.int(botAt), stroke:Int = 0;
			while (stroke < path.length - 1 && at >= path[stroke].length / 2)
			{
				at -= Std.int(path[stroke].length / 2);
				stroke++;
			}
			at = Std.int(Math.min(at, path[stroke].length / 2 - 1));
			penX = path[stroke][at * 2] + Math.sin(botAt * 0.13) * 2.5;
			penY = path[stroke][at * 2 + 1] + Math.cos(botAt * 0.17) * 2.5;
			if (at == 0) drawing = false;
			pen(true);
			botAt++;
		}
	}

	/** Un zigzag por toda la hoja, un punto cada 4 px. */
	function scribble():Array<Float>
	{
		var out:Array<Float> = [];
		for (row in 0...22)
			for (k in 0...111)
			{
				out.push(row % 2 == 0 ? 14 + k * 4 : 454 - k * 4);
				out.push(74 + row * 22);
			}
		return out;
	}

	// ------------------------------------------------------------------ la nota

	/** 0 a 100: lo rojo con tinta encima, por la tinta que va por lo rojo. */
	public function score():Float
	{
		var inked:Array<Array<Float>> = [for (cell in cells.keys()) [(cell % 1000 + 0.5) * CELL, (Std.int(cell / 1000) + 0.5) * CELL]];
		if (inked.length < 1) return 0;
		var covered:Float = 0;
		for (point in points) covered += worth(closest(inked, point));
		var right:Float = 0, whole:Int = 0;
		for (spot in inked)
		{
			var far:Float = closest(points, spot);
			if (far > FAR && closest(given, spot) <= BESIDE) continue;
			whole++;
			right += worth(far);
		}
		return whole < 1 ? 0 : 100 * (covered / points.length) * (right / whole);
	}

	/** Lo que se dice de esa nota, en las canciones y en el teatro. */
	public function remark(score:Float):String
		return backend.GameLines.at('drawing_grade', blank ? 0 : 1 + GRADES.filter(from -> score >= from).length);

	/** Lo que vale un punto a esa distancia. */
	static inline function worth(far:Float):Float
		return FlxMath.bound((FAR - far) / (FAR - NEAR), 0, 1);

	/** A cuanto esta el mas cercano; en cuanto uno vale entero, no sigue. */
	static function closest(line:Array<Array<Float>>, spot:Array<Float>):Float
	{
		var best:Float = 1e9;
		for (point in line)
		{
			var x:Float = point[0] - spot[0], y:Float = point[1] - spot[1];
			var far:Float = x * x + y * y;
			if (far >= best) continue;
			best = far;
			if (best <= NEAR * NEAR) break;
		}
		return Math.sqrt(best);
	}

	public function destroy()
	{
		hideMouse();
		scratch.stop();
		mouse.put();
	}
}
