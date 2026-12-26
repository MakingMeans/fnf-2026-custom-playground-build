package states.stages.objects;

import flixel.input.gamepad.FlxGamepadInputID;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;
import tjson.TJSON as Json;

/**
 * Las secciones de dibujo (24/12/2026, PLAN_CORRECCIONES_24-12, seccion 7): en un hueco sin notas cae una hoja con un dibujo en lineas de puntos y hay que
 * calcarlo con el raton (o con el stick y el boton de esquivar, como en No Party) y entregarlo con ESPACIO. Si hay varias, dice cual es (1/2). Entregada,
 * sale el porcentaje; por debajo de 60 quita vida (sin matar), por encima de 85 cura, y sin entregar cuenta como 0.
 *
 * Los dibujos son trazos de `data/sketches.json` (tools/build_sketches.py) y los huecos, `sketch` en `data/song_extras.json`: [de, a, dibujo] en ms.
 * La nota: la parte de los puntos con tinta a menos de `COVER` px, menos lo que se pinte a mas de `STRAY` px de la linea. Clic derecho: empezar otra vez.
 * El bot lo calca solo; `-autodraw <0-100>`, hasta esa parte y con sus consecuencias.
 */
class SketchPages
{
	static inline final BRUSH:Float = 3.6;
	static inline final COVER:Float = 9;
	static inline final STRAY:Float = 13.5;
	/** De aqui para abajo quita vida. Hasta el 25/12/2026 eran 50, con 12 y 18 px (mas exigente, lo pidio el usuario). */
	static inline final PASS:Float = 60;
	/** Lo mas que quita una hoja en blanco y lo mas que cura una perfecta (la barra entera es 2). */
	static inline final HURT:Float = 0.5;
	static inline final HEAL:Float = 0.35;
	/** Nunca deja con menos vida que esto. */
	static inline final MERCY:Float = 0.1;
	static inline final PAD_SPEED:Float = 460;
	static inline final INK:FlxColor = 0xFF2B2F77;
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
	var guide:FlxSprite;
	var ink:FlxSprite;
	var pencil:FlxSprite;
	var title:FlxText;
	var hint:FlxText;
	var clock:FlxSprite;
	var result:FlxText;
	var remark:FlxText;

	var current:Int = -1;
	var done:Int = 0;
	var open:Bool = false;
	var points:Array<Array<Float>> = [];
	var cells:Map<Int, Bool> = new Map();
	var strokes:Array<Array<Float>> = [];
	var drawing:Bool = false;
	var lastX:Float = 0;
	var lastY:Float = 0;
	var penX:Float = 0;
	var penY:Float = 0;
	var padMode:Bool = false;
	var oldMouse:Bool = false;
	var auto:Float = -1;
	var autoAt:Float = 0;
	var autoTotal:Float = 0;
	var mouse:FlxPoint = FlxPoint.get();
	var rect:Rectangle = new Rectangle();
	var tweens:Array<FlxTween> = [];
	var paused:Bool = false;

	public function new(play:PlayState, cam:FlxCamera, pages:Array<Dynamic>)
	{
		this.play = play;
		this.cam = cam;
		this.pages = cast pages;
		drawings = Json.parse(Paths.getTextFromFile('data/sketches.json'));
		var at:Int = Sys.args().indexOf('-autodraw');
		if (at > -1) auto = Std.parseFloat(Sys.args()[at + 1]);

		paper = new FlxSprite().loadGraphic(Paths.image('sketch/paper'));
		guide = new FlxSprite().makeGraphic(Std.int(paper.width), Std.int(paper.height), FlxColor.TRANSPARENT, true);
		ink = new FlxSprite().makeGraphic(Std.int(paper.width), Std.int(paper.height), FlxColor.TRANSPARENT, true);
		pencil = new FlxSprite().loadGraphic(Paths.image('sketch/pencil'));
		title = text(26, 0xFF4B4450, 26);
		title.alignment = LEFT;
		hint = text(20, 0xFF6B6470, 20);
		clock = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		result = text(58, FlxColor.WHITE, 58, true);
		remark = text(30, FlxColor.WHITE, 30, true);
		for (spr in [paper, guide, ink, title, hint, clock, pencil, result, remark])
		{
			spr.scrollFactor.set();
			spr.cameras = [cam];
			spr.visible = false;
			spr.antialiasing = ClientPrefs.data.antialiasing;
			play.add(spr);
		}
		for (sound in ['sketch/page', 'sketch/good', 'sketch/bad']) Paths.sound(sound);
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
			if (done < pages.length && ms >= pages[done][0] && !play.isDead && !play.endingSong)
			{
				if (ms < pages[done][1] - 3000) start(done);
				else done++;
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
		// con mando, esquivar es pintar y se entrega con aceptar. En blanco no se entrega: suele ser un ESPACIO sin querer
		var hand:Bool = !bot && cells.keys().hasNext() && Controls.instance.justPressed(padMode ? 'accept' : 'dodge');
		if (hand || (bot && autoAt >= autoTotal * (auto >= 0 ? auto / 100 : 1))) submit(true);
		else if (left <= 0) submit(false);
	}

	// ------------------------------------------------------------------ la hoja

	function start(i:Int)
	{
		current = i;
		done = i + 1;
		play.phase = true;
		points = [];
		cells = new Map();
		drawing = padMode = false;
		strokes = Reflect.field(drawings, pages[i][2]);
		autoAt = autoTotal = 0;
		for (stroke in strokes)
		{
			autoTotal += stroke.length / 2;
			var k:Int = 0;
			while (k < stroke.length)
			{
				points.push([stroke[k], stroke[k + 1]]);
				k += 2;
			}
		}
		penX = strokes[0][0];
		penY = strokes[0][1];
		dots();
		wipe();
		title.text = 'TRACE IT!' + (pages.length > 1 ? '   ${i + 1}/${pages.length}' : '');
		hint.text = backend.InputFormatter.withDodge('Press SPACE to hand it in');
		for (spr in [paper, guide, ink, title, hint, clock]) spr.visible = true;
		result.visible = remark.visible = false;
		paper.x = (FlxG.width - paper.width) / 2;
		paper.y = -paper.height - 40;
		paper.angle = -9;
		place();
		tweens.push(FlxTween.tween(paper, {y: (FlxG.height - paper.height) / 2, angle: 0}, 0.75, {ease: FlxEase.bounceOut, onUpdate: _ -> place()}));
		FlxG.sound.play(Paths.sound('sketch/page'), 0.7);
		oldMouse = FlxG.mouse.visible;
		FlxG.mouse.visible = false;
		pencil.visible = true;
		open = true;
	}

	function place()
	{
		for (spr in [guide, ink])
		{
			spr.setPosition(paper.x, paper.y);
			spr.angle = paper.angle;
		}
		title.setPosition(paper.x + 26, paper.y + 32);
		hint.setPosition(paper.x + 20, paper.y + paper.height - 44);
		clock.setPosition(paper.x + 30, paper.y + paper.height - 16);
		pencil.setPosition(paper.x + penX, paper.y + penY - pencil.height);
	}

	/** Las lineas de puntos: dos puntos si y uno no. */
	function dots()
	{
		var to:BitmapData = guide.pixels;
		to.fillRect(to.rect, FlxColor.TRANSPARENT);
		for (stroke in strokes)
			for (k in 0...Std.int(stroke.length / 2))
				if (k % 3 < 2) dot(to, stroke[k * 2], stroke[k * 2 + 1], 2.4, 0xFF8B93B5);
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

	/** El lapiz esta en `penX`, `penY`: si pinta, une con donde estaba. */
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

	/** El bot sigue los trazos con algo de pulso y acaba con un cuarto del tiempo de sobra. */
	function trace_(elapsed:Float)
	{
		if (Conductor.songPosition < pages[current][0] + 900) return;
		var time:Float = (pages[current][1] - pages[current][0]) / 1000 * 0.75 - 0.9;
		var to:Float = Math.min(autoTotal * (auto >= 0 ? auto / 100 : 1), autoAt + autoTotal / time * elapsed);
		while (autoAt < to)
		{
			var at:Int = Std.int(autoAt), stroke:Int = 0;
			while (stroke < strokes.length - 1 && at >= strokes[stroke].length / 2)
			{
				at -= Std.int(strokes[stroke].length / 2);
				stroke++;
			}
			at = Std.int(Math.min(at, strokes[stroke].length / 2 - 1));
			penX = strokes[stroke][at * 2] + Math.sin(autoAt * 0.13) * 2.5;
			penY = strokes[stroke][at * 2 + 1] + Math.cos(autoAt * 0.17) * 2.5;
			if (at == 0) drawing = false;
			pen(true);
			autoAt++;
		}
	}

	// ------------------------------------------------------------------ la nota

	/** 0 a 100: los puntos con tinta cerca, menos lo pintado lejos de la linea. */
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
		var stray:Int = 0;
		for (spot in inked)
		{
			var close:Bool = false;
			for (point in points)
				if (near(point, spot, STRAY))
				{
					close = true;
					break;
				}
			if (!close) stray++;
		}
		return Math.max(0, 100 * Math.pow(covered / points.length, 0.9) * (1 - 0.9 * stray / inked.length));
	}

	static inline function near(a:Array<Float>, b:Array<Float>, far:Float):Bool
		return (a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1]) <= far * far;

	function submit(handed:Bool)
	{
		if (!open) return;
		open = false;
		play.phase = false;
		var got:Float = handed ? Math.round(score() * 100) / 100 : 0;
		var change:Float = got < PASS ? -HURT * (PASS - got) / PASS : got > 85 ? HEAL * (got - 85) / 15 : 0;
		if (!play.cpuControlled || auto >= 0)
		{
			if (change < 0) play.health = Math.min(play.health, Math.max(MERCY, play.health + change * play.healthLoss));
			else if (change > 0 && !play.noHealing) play.health = Math.min(play.maxHealth, play.health + change * play.healthGain);
		}
		#if debug
		trace('DIBUJO ${pages[current][2]}: $got% entregada $handed, vida $change');
		#end
		#if debug if (backend.BetaTester.on) auto = -1; #end
		result.text = '$got%';
		result.color = got < PASS ? 0xFFFF5A5A : got > 85 ? 0xFF7CF08A : FlxColor.WHITE;
		remark.text = !handed ? 'NEVER HANDED IN...' : got < 25 ? 'WHAT IS THAT?' : got < PASS ? 'HMM. NOT REALLY.' : got < 75 ? 'I CAN SEE IT.' : got <= 85 ? 'NICE LINES!' : got < 97
			? 'LOVELY!' : 'STRAIGHT TO THE FRIDGE!';
		result.setPosition(0, FlxG.height / 2 - 60);
		remark.setPosition(0, FlxG.height / 2 + 12);
		result.visible = remark.visible = true;
		result.alpha = remark.alpha = 1;
		result.scale.set(1.5, 1.5);
		FlxG.sound.play(Paths.sound(got < PASS ? 'sketch/bad' : 'sketch/good'), 0.7);
		pencil.visible = false;
		FlxG.mouse.visible = oldMouse;
		for (spr in [title, hint, clock]) spr.visible = false;
		tweens.push(FlxTween.tween(result.scale, {x: 1, y: 1}, 0.3, {ease: FlxEase.backOut}));
		tweens.push(FlxTween.tween(paper, {y: FlxG.height + 60, angle: 14}, 0.8, {ease: FlxEase.quadIn, startDelay: 0.35, onUpdate: _ -> place(), onComplete: function(_)
		{
			paper.visible = guide.visible = ink.visible = false;
			current = -1;
		}}));
		for (spr in [result, remark]) tweens.push(FlxTween.tween(spr, {alpha: 0}, 0.35, {startDelay: 1.5}));
	}

	/** La pausa tapa la hoja: el raton de siempre y ningun trazo a medias. */
	public function onPause(on:Bool)
	{
		paused = on;
		drawing = false;
		if (!open) return;
		FlxG.mouse.visible = on ? oldMouse : false;
	}

	public function destroy()
	{
		if (open) FlxG.mouse.visible = oldMouse;
		for (tween in tweens) tween.cancel();
		mouse.put();
		play = null;
	}
}
