package states.stages.objects;

import flixel.input.gamepad.FlxGamepadInputID;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;
import haxe.Json; // el de Haxe: con 450 KB, TJSON tardaba

/**
 * Las secciones de dibujo (24/12/2026, PLAN_CORRECCIONES_24-12, seccion 7): en un hueco sin notas cae una hoja con un dibujo a medio hacer y hay que
 * completar lo que falta, que la hoja ensena en rojo (el usuario, 26/12/2026: como en Frickbear's 3), con el raton (o con el stick y el boton de esquivar, como en
 * No Party) y entregarlo con ESPACIO. Los dibujos son suyos, de su Gemini: lo hecho en negro y lo que falta en rojo, para repasarlo encima con un lapiz gordo, sin tener que ir fino. El cursor es el raton de siempre, el de Windows; con mando o
 * con el bot, que no tienen raton que seguir, la flecha de No Party (el usuario, 26/12/2026: nada de lapiz). Si hay varias, dice cual es (1/2). Entregada, sale el porcentaje de lo que habia que completar; por debajo de 60 quita
 * vida (una en blanco, el 55 % de la barra: dos matan; el usuario, 26/12/2026) y por encima de 85 cura. Al acabarse el tiempo se entrega sola con lo
 * que lleve; ESPACIO es solo para entregar antes.
 * Antes de cada hoja sale «DRAW!» en grande (el usuario, 26/12/2026): entra `EARLY` ms antes de su hueco y la hoja cae `LATE` ms despues.
 *
 * Cada dibujo, en `data/sketches.json` (tools/build_sketches.py; `image`, lo que se ve, y los trazos `done` y `todo`, para puntuar) y los huecos, `sketch` en
 * `data/song_extras.json`: [de, a, dibujo o lista de dibujos, de la que sale uno al azar] en ms. La nota: la parte de los puntos que faltan con tinta a menos de `COVER` px, menos lo que se pinte a mas de
 * `STRAY` px de cualquier linea (repasar lo ya hecho ni suma ni resta); y si menos de `AIM` de la tinta va por lo que falta, la nota baja al cuadrado:
 * garabatear la hoja entera sin mirar no vale (el usuario, 26/12/2026). Clic derecho: empezar otra vez.
 * El bot lo calca solo; `-autodraw <0-100>`, hasta esa parte y con sus consecuencias. Con `-scribble`, garabatea en zigzag toda la hoja (para probar la nota).
 */
class SketchPages
{
	static inline final BRUSH:Float = 6; // gordo: se repasa encima de sus dibujos y no hace falta ir fino (el usuario, 26/12/2026)
	static inline final COVER:Float = 12;
	static inline final STRAY:Float = 20;
	/** La parte de la tinta que tiene que ir por lo que falta (a menos de `COVER`). La que repasa lo ya hecho, a menos de `BESIDE` px, no cuenta. */
	static inline final AIM:Float = 0.75;
	static inline final BESIDE:Float = 6;
	/** De aqui para abajo quita vida. Hasta el 25/12/2026 eran 50, con 12 y 18 px (mas exigente, lo pidio el usuario). */
	static inline final PASS:Float = 60;
	/** Lo que quita una hoja en blanco (el 55 % de la barra, que entera es 2: dos sin dibujar matan) y lo mas que cura una perfecta. */
	static inline final HURT:Float = 1.1;
	static inline final HEAL:Float = 0.35;
	static inline final PAD_SPEED:Float = 460;
	/** El «DRAW!»: cuanto antes del hueco entra (antes de cada hoja hay 0,45 s sin notas como poco) y cuanto despues cae la hoja. */
	static inline final EARLY:Float = 450;
	static inline final LATE:Float = 500;
	static inline final INK:FlxColor = 0xFF2B2F77;
	/** Lo que la hoja ya trae dibujado. */
	static inline final DONE_INK:FlxColor = 0xFF3A3642;
	/** Casilla de la rejilla donde se apunta la tinta (px). */
	static inline final CELL:Int = 3;

	public var pages:Array<Array<Dynamic>>;
	/** Hay una hoja en pantalla. */
	public var isOpen(get, never):Bool;
	inline function get_isOpen():Bool return current > -1;

	var play:PlayState;
	var cam:FlxCamera;
	var drawings:Dynamic;
	var paper:FlxSprite;
	/** La hoja es un dibujo suyo entero (`art`): se ve tal cual, sin lineas puestas por codigo. */
	var art:Bool = false;
	var photo:FlxSprite;
	var guide:FlxSprite;
	var ink:FlxSprite;
	/** El cursor cuando no hay raton que seguir (mando o bot). */
	var arrow:FlxSprite;
	var title:FlxText;
	var hint:FlxText;
	var clock:FlxSprite;
	var result:FlxText;
	var remark:FlxText;
	var shout:FlxText;
	/** Debajo del «DRAW!», que hay que hacer. */
	var order:FlxText;
	/** La hoja que ya se ha anunciado. */
	var shouted:Int = -1;

	var current:Int = -1;
	/** La nota de cada hoja ya entregada (si la Syringe la repite, la nueva). */
	var scores:Map<Int, Float> = new Map();
	var done:Int = 0;
	var open:Bool = false;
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
	var padMode:Bool = false;
	var oldMouse:Bool = false;
	var oldSystem:Bool = false;
	var auto:Float = -1;
	/** Por donde va el bot: los trazos que faltan o, con `-scribble`, el garabato. */
	var path:Array<Array<Float>> = [];
	var autoAt:Float = 0;
	var autoTotal:Float = 0;
	var mouse:FlxPoint = FlxPoint.get();
	var rect:Rectangle = new Rectangle();
	var tweens:Array<FlxTween> = [];
	var paused:Bool = false;
	/** Suena mientras se dibuja (los sonidos son los de «Blank», de Frickbear's 3; el usuario, 27/12/2026). */
	var scratch:FlxSound;
	static inline final SCRATCH:Float = 0.6;

	public function new(play:PlayState, cam:FlxCamera, pages:Array<Dynamic>)
	{
		this.play = play;
		this.cam = cam;
		this.pages = [];
		drawings = Json.parse(Paths.getTextFromFile('data/sketches.json'));
		var used:Array<String> = [];
		for (page in (cast pages : Array<Array<Dynamic>>)) // una hoja con varios dibujos posibles: uno al azar, sin repetir en la cancion
		{
			var names:Array<String> = Std.isOfType(page[2], Array) ? cast page[2] : [page[2]];
			var left:Array<String> = names.filter(n -> !used.contains(n));
			var name:String = FlxG.random.getObject(left.length > 0 ? left : names);
			var at:Int = Sys.args().indexOf('-sketch'); // en las pruebas, el que se diga
			if (at > -1 && names.contains(Sys.args()[at + 1])) name = Sys.args()[at + 1];
			used.push(name);
			this.pages.push([page[0], page[1], name]);
		}
		var at:Int = Sys.args().indexOf('-autodraw');
		if (at > -1) auto = Std.parseFloat(Sys.args()[at + 1]);

		paper = new FlxSprite().loadGraphic(Paths.image('sketch/paper'));
		photo = new FlxSprite();
		for (page in this.pages) // las imagenes, leidas antes de que caiga su hoja
		{
			var image:String = Reflect.field(drawings, page[2]).image;
			if (image != null) Paths.image(image);
		}
		guide = new FlxSprite().makeGraphic(Std.int(paper.width), Std.int(paper.height), FlxColor.TRANSPARENT, true);
		ink = new FlxSprite().makeGraphic(Std.int(paper.width), Std.int(paper.height), FlxColor.TRANSPARENT, true);
		arrow = new FlxSprite().loadGraphic(Paths.image('no-party/cursor'));
		arrow.scale.set(2, 2);
		arrow.updateHitbox();
		title = text(26, 0xFF4B4450, 26);
		title.alignment = LEFT;
		hint = text(20, 0xFF6B6470, 20);
		clock = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		result = text(58, FlxColor.WHITE, 58, true);
		remark = text(30, FlxColor.WHITE, 30, true);
		shout = text(190, 0xFFFFE14D, 190, true);
		shout.borderSize = 8;
		shout.text = 'DRAW!';
		order = text(48, FlxColor.WHITE, 48, true);
		order.text = 'TRACE THE RED LINES';
		for (spr in [paper, photo, guide, ink, title, hint, clock, arrow, result, remark, shout, order])
		{
			spr.scrollFactor.set();
			spr.cameras = [cam];
			spr.visible = false;
			spr.antialiasing = ClientPrefs.data.antialiasing && spr != arrow;
			play.add(spr);
		}
		for (sound in ['sketch/page', 'sketch/good', 'sketch/great', 'sketch/bad', 'introGo']) Paths.sound(sound);
		scratch = new FlxSound().loadEmbedded(Paths.sound('sketch/draw'), true);
		FlxG.sound.list.add(scratch);
	}

	function text(size:Int, color:FlxColor, line:Int, border:Bool = false):FlxText
	{
		var out:FlxText = new FlxText(0, 0, border ? FlxG.width : paper.width - 40, '', size);
		if (border)
		{
			out.setFormat(Paths.font('vcr.ttf'), size, color, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			out.borderSize = 3;
		}
		else out.setFormat(Paths.font('vcr.ttf'), size, color, CENTER);
		return out;
	}

	public function update(elapsed:Float)
	{
		if (play.paused || paused) return;
		var ms:Float = Conductor.songPosition;
		if (current < 0)
		{
			if (done < pages.length && ms >= pages[done][0] - EARLY && !play.isDead && !play.endingSong)
			{
				if (ms >= pages[done][1] - 3000) done++;
				else
				{
					if (shouted != done) announce(done);
					if (ms >= pages[done][0] + LATE) start(done);
				}
			}
			return;
		}
		if (!open) return;
		place();
		var left:Float = (pages[current][1] - ms) / 1000;
		var whole:Float = (pages[current][1] - pages[current][0]) / 1000;
		clock.scale.set(Math.max(1, (paper.width - 60) * Math.max(0, left) / whole), 6);
		clock.updateHitbox();
		clock.color = left < 4 ? 0xFFD84A4A : 0xFF7E86B8;
		hint.color = left < 4 && Std.int(left * 6) % 2 == 0 ? 0xFFD84A4A : 0xFF6B6470;

		#if debug if (backend.BetaTester.on && auto < 0) auto = backend.BetaTester.drawing(); #end
		var bot:Bool = play.cpuControlled || auto >= 0;
		if (bot) trace_(elapsed);
		else draw(elapsed);
		if (arrow.visible != (bot || padMode))
		{
			arrow.visible = bot || padMode;
			FlxG.mouse.visible = !arrow.visible;
		}
		// con mando, esquivar es pintar y se entrega con aceptar. En blanco no se entrega: suele ser un ESPACIO sin querer
		var hand:Bool = !bot && cells.keys().hasNext() && Controls.instance.justPressed(padMode ? 'accept' : 'dodge');
		scribbling(elapsed);
		if (hand || left <= 0 || (bot && autoAt >= autoTotal * (auto >= 0 ? auto / 100 : 1))) submit(); // al acabarse el tiempo, con lo que lleve
	}

	// ------------------------------------------------------------------ la hoja

	/** «DRAW!» en medio de la pantalla: aparece de golpe y se va cuando la hoja ya esta cayendo. */
	function announce(i:Int)
	{
		shouted = i;
		result.visible = remark.visible = false;
		shout.visible = true;
		shout.alpha = 1;
		shout.scale.set(1.8, 1.8);
		shout.setPosition(0, (FlxG.height - shout.height) / 2);
		order.visible = true;
		order.alpha = 1;
		order.setPosition(0, FlxG.height / 2 + 110);
		tweens.push(FlxTween.tween(shout.scale, {x: 1, y: 1}, 0.25, {ease: FlxEase.backOut}));
		tweens.push(FlxTween.tween(shout, {alpha: 0}, 0.35, {startDelay: (EARLY + LATE) / 1000 - 0.1, onComplete: _ -> shout.visible = false}));
		tweens.push(FlxTween.tween(order, {alpha: 0}, 0.35, {startDelay: (EARLY + LATE) / 1000 - 0.1, onComplete: _ -> order.visible = false}));
		FlxG.sound.play(Paths.sound('introGo'), 0.7);
	}

	function start(i:Int)
	{
		current = i;
		done = i + 1;
		play.sawMechanic('drawing');
		play.phase = true;
		points = [];
		cells = new Map();
		drawing = padMode = false;
		var drawn:Dynamic = Reflect.field(drawings, pages[i][2]);
		strokes = drawn.todo;
		ready = drawn.done;
		art = drawn.art == true;
		path = Sys.args().contains('-scribble') ? [scribble()] : strokes;
		autoAt = autoTotal = 0;
		for (stroke in path) autoTotal += stroke.length / 2;
		points = spots(strokes);
		given = spots(ready);
		penX = path[0][0];
		penY = path[0][1];
		dots();
		wipe();
		title.text = 'TRACE THE RED LINES' + (pages.length > 1 ? '  ${i + 1}/${pages.length}' : '');
		hint.text = backend.InputFormatter.withDodge('Press SPACE to hand it in early');
		var image:String = drawn.image;
		if (image != null) photo.loadGraphic(Paths.image(image));
		for (spr in [paper, guide, ink, title, hint, clock]) spr.visible = true;
		photo.visible = image != null;
		result.visible = remark.visible = false;
		paper.x = (FlxG.width - paper.width) / 2;
		paper.y = -paper.height - 40;
		paper.angle = -9;
		place();
		tweens.push(FlxTween.tween(paper, {y: (FlxG.height - paper.height) / 2, angle: 0}, 0.75, {ease: FlxEase.bounceOut, onUpdate: _ -> place()}));
		FlxG.sound.play(Paths.sound('sketch/page'), 0.7);
		oldMouse = FlxG.mouse.visible;
		oldSystem = FlxG.mouse.useSystemCursor;
		arrow.visible = false;
		showMouse();
		open = true;
	}

	/** El raton de Windows mientras hay hoja (o la flecha, si no lo sigue nadie). */
	function showMouse()
	{
		FlxG.mouse.useSystemCursor = true; // antes que `visible`: al ponerlo, flixel lo ensena
		FlxG.mouse.visible = !arrow.visible;
	}

	function hideMouse()
	{
		FlxG.mouse.useSystemCursor = oldSystem;
		FlxG.mouse.visible = oldMouse;
	}

	function place()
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

	function draw(elapsed:Float)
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

	/** El bot sigue los trazos con algo de pulso y acaba con un cuarto del tiempo de sobra. */
	function trace_(elapsed:Float)
	{
		if (Conductor.songPosition < pages[current][0] + 900) return;
		var time:Float = (pages[current][1] - pages[current][0]) / 1000 * 0.75 - 0.9;
		var to:Float = Math.min(autoTotal * (auto >= 0 ? auto / 100 : 1), autoAt + autoTotal / time * elapsed);
		while (autoAt < to)
		{
			var at:Int = Std.int(autoAt), stroke:Int = 0;
			while (stroke < path.length - 1 && at >= path[stroke].length / 2)
			{
				at -= Std.int(path[stroke].length / 2);
				stroke++;
			}
			at = Std.int(Math.min(at, path[stroke].length / 2 - 1));
			penX = path[stroke][at * 2] + Math.sin(autoAt * 0.13) * 2.5;
			penY = path[stroke][at * 2 + 1] + Math.cos(autoAt * 0.17) * 2.5;
			if (at == 0) drawing = false;
			pen(true);
			autoAt++;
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

	/** 0 a 100: los puntos con tinta cerca, menos lo pintado lejos de la linea, y menos aun si la tinta no va por lo que falta. */
	function score():Float
	{
		var inked:Array<Array<Float>> = [for (cell in cells.keys()) [(cell % 1000 + 0.5) * CELL, (Std.int(cell / 1000) + 0.5) * CELL]];
		if (inked.length < 1) return 0;
		var covered:Int = 0;
		for (point in points)
			for (spot in inked)
				if (near(point, spot, COVER))
				{
					covered++;
					break;
				}
		var stray:Int = 0, aimed:Int = 0, loose:Int = 0;
		for (spot in inked)
		{
			if (any(points, spot, COVER))
			{
				aimed++;
				continue;
			}
			if (!any(given, spot, BESIDE)) loose++;
			if (!any(points, spot, STRAY) && !any(given, spot, STRAY)) stray++;
		}
		var aim:Float = Math.min(1, aimed / Math.max(1, aimed + loose) / AIM);
		return Math.max(0, 100 * Math.pow(covered / points.length, 0.9) * (1 - 0.9 * stray / inked.length) * aim * aim);
	}

	static function any(line:Array<Array<Float>>, spot:Array<Float>, far:Float):Bool
	{
		for (point in line)
			if (near(point, spot, far)) return true;
		return false;
	}

	static inline function near(a:Array<Float>, b:Array<Float>, far:Float):Bool
		return (a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1]) <= far * far;

	function submit()
	{
		if (!open) return;
		open = false;
		scratch.stop();
		play.phase = false;
		var blank:Bool = !cells.keys().hasNext();
		var got:Float = Math.round(score() * 100) / 100;
		var change:Float = got < PASS ? -HURT * (PASS - got) / PASS : got > 85 ? HEAL * (got - 85) / 15 : 0;
		if (!play.cpuControlled || auto >= 0)
		{
			if (change < 0) play.health += change * play.healthLoss; // puede matar
			else if (change > 0 && !play.noHealing) play.health = Math.min(play.maxHealth, play.health + change * play.healthGain);
		}
		scores[current] = got;
		play.ownScore = got;
		for (score in scores) play.ownScore = Math.min(play.ownScore, score); // la peor de las hojas (mision 'own': Weathergirl)
		#if debug
		trace('DIBUJO ${pages[current][2]}: $got%, vida $change, la peor ${play.ownScore}');
		#end
		#if debug if (backend.BetaTester.on) auto = -1; #end
		result.text = '$got%';
		result.color = got < PASS ? 0xFFFF5A5A : got > 85 ? 0xFF7CF08A : FlxColor.WHITE;
		remark.text = blank ? 'NOT A SINGLE LINE...' : got < 25 ? 'WHAT IS THAT?' : got < PASS ? 'HMM. NOT REALLY.' : got < 75 ? 'I CAN SEE IT.' : got <= 85 ? 'NICE LINES!' : got < 97
			? 'LOVELY!' : 'STRAIGHT TO THE FRIDGE!';
		result.setPosition(0, FlxG.height / 2 - 60);
		remark.setPosition(0, FlxG.height / 2 + 12);
		result.visible = remark.visible = true;
		result.alpha = remark.alpha = 1;
		result.scale.set(1.5, 1.5);
		FlxG.sound.play(Paths.sound(got < PASS ? 'sketch/bad' : got > 85 ? 'sketch/great' : 'sketch/good'), 0.7);
		arrow.visible = false;
		hideMouse();
		for (spr in [title, hint, clock]) spr.visible = false;
		tweens.push(FlxTween.tween(result.scale, {x: 1, y: 1}, 0.3, {ease: FlxEase.backOut}));
		tweens.push(FlxTween.tween(paper, {y: FlxG.height + 60, angle: 14}, 0.8, {ease: FlxEase.quadIn, startDelay: 0.35, onUpdate: _ -> place(), onComplete: function(_)
		{
			paper.visible = photo.visible = guide.visible = ink.visible = false;
			current = -1;
		}}));
		for (spr in [result, remark]) tweens.push(FlxTween.tween(spr, {alpha: 0}, 0.35, {startDelay: 1.5}));
	}

	/** La pausa tapa la hoja: el raton de siempre y ningun trazo a medias. */
	public function onPause(on:Bool)
	{
		paused = on;
		drawing = false;
		scratch.stop();
		if (!open) return;
		if (on) hideMouse();
		else showMouse();
	}

	public function destroy()
	{
		if (open) hideMouse();
		for (tween in tweens) tween.cancel();
		scratch.stop();
		mouse.put();
		play = null;
	}
}
