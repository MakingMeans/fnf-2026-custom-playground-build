package states.stages.objects;

import backend.InputFormatter;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.util.FlxDestroyUtil;
import haxe.ds.Vector;
import haxe.io.Bytes;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;

/** Nota de una palabra calcada (ver DSWriting.computeScore). */
typedef DSScore =
{
	var word:String;
	/** 0-100, con un decimal (como el mod). */
	var score:Float;
	/** Parte del "alma" de las letras con tinta encima (0-1). */
	var coverage:Float;
	/** Tinta fuera de la palabra, en proporción a lo que mide la palabra (0 = nada fuera). */
	var stray:Float;
	var inkPixels:Int;
	var wordPixels:Int;
}

/**
 * "Write DS" de No Party (Mario's Madness V2): baja una hoja con una palabra y hay que calcarla con el ratón
 * mientras se tocan las notas con el teclado. Al acabar el tiempo se pone nota a lo calcado y el escenario quita
 * vida según ella (PiracyStage.onWordScored).
 *
 * Igual que el mod: la hoja baja en 4 pulsos, el tiempo para calcar es pulsos del evento × 0.9 pulsos, tinta
 * azul con pincel redondo de 5 px, y al acabar la hoja se va en 1,5 s y el resultado se queda 3 s.
 *
 * Mejoras sobre el mod (su sistema comparaba píxel a píxel la tinta con un texto más pequeño que el que se veía,
 * sin margen, y los trazos rápidos dejaban huecos):
 *  - Trazo continuo: entre dos lecturas del ratón se estampa el pincel cada BRUSH_STEP px a lo largo del segmento.
 *  - El ratón se lee en la cámara donde se dibuja (getScreenPosition de esa cámara, no la del juego).
 *  - Guía clara: la palabra rellena en gris con contorno oscuro y, muy suave, el margen que se permite.
 *  - Nota justa = cobertura × penalización por tinta fuera (ver computeScore): ni garabatear toda la hoja ni
 *    calcar un trocito dan nota alta, y repasar con algo de pulso tembloroso no se castiga.
 *  - Al acabar cada palabra se ve la nota (p. ej. "87.4%  GREAT!").
 * Todos los números que deciden la dificultad están arriba, en "Ajustes".
 *
 * Con mando (23/12/2026, decisión del usuario): el stick izquierdo mueve el lápiz y un botón pinta mientras se mantiene (el de
 * Esquivar: LB o RB; si alguien ha puesto ahí una nota, el primer botón de atrás que quede libre: `drawButtons`). El lápiz sale a la
 * izquierda de la palabra, no se sale de la hoja y debajo dice qué botón es. Sale si lo último que se ha usado es un mando, o en cuanto se
 * mueve el stick o se pulsa el botón; el ratón vuelve a mandar al pulsarlo, y con él todo es igual que siempre.
 *
 * La palabra se pinta con la fuente del mod (arial-rounded-mt-bold.ttf) y de esa misma imagen salen la guía y la
 * máscara con la que se puntúa: lo que se ve es exactamente lo que cuenta.
 */
class DSWriting
{
	// ===== Ajustes =====
	/** Radio del pincel (px de la hoja; el mod: 5). */
	public static var BRUSH_RADIUS:Float = 5;
	/** Distancia entre sellos del pincel a lo largo de un trazo (px). Menor que el radio = trazo sin huecos. */
	public static var BRUSH_STEP:Float = 1.5;
	/** Para la cobertura cuenta el "alma" de cada letra: sus píxeles a más de esto del borde (px). */
	public static var CORE_DEPTH:Float = 3;
	/** Un píxel del alma está cubierto si hay tinta a esta distancia o menos (px). */
	public static var COVER_TOLERANCE:Float = 4;
	/** La tinta a esta distancia o menos de la palabra no cuenta como fuera (px). Casi el radio del pincel:
	 * repasar por dentro del borde de las letras no resta. Es también el margen que dibuja la guía. */
	public static var STRAY_TOLERANCE:Float = 4;
	/** Exponente de la cobertura (menos de 1 = generoso con lo parcial). Hasta el 25/12/2026, 0.85, con 5 px de margen y 0.8 de resta: el usuario pidio algo mas de precision. */
	public static var COVERAGE_POWER:Float = 1;
	/** Cuánto resta la tinta fuera: con 1, pintar fuera tanta superficie como mide la palabra lo quita todo. */
	public static var STRAY_PENALTY:Float = 1;
	/** Tamaño de letra (el mod: 95) y ancho máximo de la palabra en la hoja (si no cabe, se encoge). */
	public static var WORD_SIZE:Int = 95;
	public static var WORD_MAX_WIDTH:Int = 423;
	/** Altura del centro de la palabra en la hoja (px; el mod: 85). */
	public static var WORD_CENTER_Y:Float = 85;
	/** Tiempo para calcar = pulsos del evento × esto (en pulsos; el mod: 0.9). */
	public static var TIME_PER_BEAT:Float = 0.9;
	/** Segundos que se ve la nota de cada palabra. */
	public static var RESULT_TIME:Float = 3;
	/** -autodraw: parte del tiempo de calcar que tarda el trazado automático. */
	public static var AUTODRAW_SPAN:Float = 0.75;
	/** Mando: velocidad del lápiz con el stick a tope (px de la hoja por segundo). */
	public static var PAD_SPEED:Float = 430;
	/** Mando: zona muerta del stick, y curva (más de 1 = a medio stick va más despacio, para las curvas de las letras). */
	public static var PAD_DEAD:Float = 0.2;
	public static var PAD_CURVE:Float = 1.6;

	public static inline var INK_COLOR:FlxColor = 0xFF0000FF; // azul del mod
	/** Colores de la guía (tiñen una imagen blanca): gris (thetext del mod) y rosa ("criminal", thetextC). */
	public static inline var GUIDE_GRAY:FlxColor = 0xFF888888;
	public static inline var GUIDE_RED:FlxColor = 0xFFE58F8F;
	// Guía en blanco (la tiñe GUIDE_*): relleno de las letras, su contorno y el margen permitido
	static inline var GUIDE_FILL:Int = 0xA0FFFFFF;
	static inline var GUIDE_EDGE:Int = 0xFF707070;
	static inline var GUIDE_HALO:Int = 0x2CFFFFFF;

	static inline var PAPER_X:Float = 7;
	static inline var PAPER_SCALE:Float = 1.9;
	/** Distancias en tercios de píxel (distancia chamfer 3-4). */
	static inline var UNIT:Int = 3;
	static inline var UNREACHED:Int = 0x3FFFFFFF;

	public var paper(default, null):FlxSprite;
	public var guide(default, null):FlxSprite;
	public var canvas(default, null):FlxSprite;
	public var timerText(default, null):FlxText;
	public var resultText(default, null):FlxText;
	/** Todo lo que hay que añadir al estado, en este orden. */
	public var sprites(default, null):Array<FlxSprite>;

	public var tracing(default, null):Bool = false;
	public var word(default, null):String = '';
	public var timeLeft(default, null):Float = 0;
	/** -autodraw (solo debug): nota a la que apunta el trazado automático; < 0 = desactivado (se usa el ratón). */
	public var autodraw:Float = -1;
	/** Se llama al acabar cada palabra, con su nota. */
	public var onScore:DSScore->Void = null;

	var cam:FlxCamera;
	var shownY:Float;
	var hiddenY:Float;
	var w:Int;
	var h:Int;
	var ink:Bytes;
	var wordMask:Bytes;
	var core:Bytes;
	var wordPixels:Int = 0;
	var distWord:Vector<Int>;
	var distWork:Vector<Int>;
	var alarm:Bool = false;
	var totalTime:Float = 0;

	var stroking:Bool = false;
	var lastX:Float = 0;
	var lastY:Float = 0;
	var mousePoint:FlxPoint = FlxPoint.get();
	var rowRect:Rectangle = new Rectangle();

	/** Ahora escribe el mando: se ven su lápiz (en px de la hoja) y su ayuda, y el cursor del ratón no. */
	var padMode:Bool = false;
	var padX:Float = 0;
	var padY:Float = 0;
	var pencil:FlxSprite;
	var padHint:FlxText;
	#if debug
	/** `-ds-pad [0-1]` (solo debug): el stick y el botón reciben valores inventados, como de alguien que repasa las letras con el
		stick a esa inclinación (0,75). Pasa por lo mismo que un mando de verdad. */
	public static var padTest(default, null):Bool = Sys.args().contains('-ds-pad');
	var testLeft:Bytes;
	var testX:Float = 0;
	var testY:Float = 0;
	var testTime:Float = 0;
	#end

	var autoStrokes:Array<Array<Float>> = [];
	var autoDone:Int = 0;
	var autoTime:Float = 0;

	var tweens:Array<FlxTween> = [];
	var timers:Array<FlxTimer> = [];

	public function new(camera:FlxCamera, downScroll:Bool)
	{
		cam = camera;
		// la hoja baja desde arriba con upscroll (pantalla de arriba) y sube desde abajo con downscroll
		shownY = downScroll ? 535 : 10;
		hiddenY = downScroll ? 1200 : -690;

		paper = new FlxSprite(PAPER_X, hiddenY).loadGraphic(Paths.image('no-party/paper'));
		paper.setGraphicSize(Std.int(paper.width * PAPER_SCALE));
		paper.updateHitbox();
		paper.antialiasing = false;
		w = Std.int(paper.width);
		h = Std.int(paper.height);

		// guía y tinta: imágenes propias (unique) del tamaño de la hoja
		guide = new FlxSprite().makeGraphic(w, h, FlxColor.TRANSPARENT, true);
		guide.visible = false;
		canvas = new FlxSprite().makeGraphic(w, h, FlxColor.TRANSPARENT, true);
		canvas.visible = false;

		timerText = new FlxText(30, 0, 416, '', 28);
		timerText.setFormat(Paths.font('BIOSNormal.ttf'), 28, FlxColor.BLACK, CENTER);
		timerText.visible = false;

		resultText = new FlxText(PAPER_X, 0, w, '', 28);
		resultText.setFormat(Paths.font('BIOSNormal.ttf'), 28, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		resultText.borderSize = 3;
		resultText.visible = false;

		// (sin caché en la GPU: PiracyStage necesita esta misma imagen legible para el cursor del ratón)
		pencil = new FlxSprite().loadGraphic(Paths.image('no-party/cursor', null, false));
		pencil.scale.set(2, 2);
		pencil.updateHitbox();
		pencil.antialiasing = false;
		pencil.visible = false;

		padHint = new FlxText(PAPER_X, 0, w, '', 20);
		padHint.setFormat(Paths.font('BIOSNormal.ttf'), 20, FlxColor.BLACK, CENTER);
		padHint.visible = false;

		sprites = [paper, guide, canvas, timerText, padHint, pencil, resultText];
		for (spr in sprites)
		{
			spr.scrollFactor.set();
			spr.cameras = [cam];
		}

		ink = Bytes.alloc(w * h);
		wordMask = Bytes.alloc(w * h);
		core = Bytes.alloc(w * h);
		distWord = new Vector<Int>(w * h);
		distWork = new Vector<Int>(w * h);
	}

	/** Evento "Write DS": baja la hoja con la palabra; `beats` = pulsos del evento (el tiempo es beats × 0.9). */
	public function start(text:String, beats:Float)
	{
		if (tracing) finish(); // si aún quedaba una palabra, se puntúa ya
		cancelAll();
		word = text;
		setPad(false);
		alarm = (word == 'criminal');
		resultText.visible = false;
		guide.visible = canvas.visible = timerText.visible = false;
		buildWord(word);
		clearInk();

		var beat:Float = Conductor.crochet / 1000;
		paper.y = hiddenY;
		tweens.push(FlxTween.tween(paper, {y: shownY}, 4 * beat, {
			ease: FlxEase.quadOut,
			onComplete: function(_) begin(beats * TIME_PER_BEAT * beat)
		}));
	}

	function begin(time:Float)
	{
		tracing = true;
		if (PlayState.instance != null) PlayState.instance.phase = true;
		timeLeft = totalTime = time;
		stroking = false;
		syncToPaper();
		guide.color = alarm ? GUIDE_RED : GUIDE_GRAY;
		guide.visible = canvas.visible = timerText.visible = true;
		timerText.text = formatTime(timeLeft);
		#if debug if (backend.BetaTester.on) autodraw = backend.BetaTester.drawing(); #end
		if (autodraw >= 0) planAutodraw();
		else preparePad();
	}

	/** Disparador 6 de la canción: la guía de "criminal" parpadea entre rosa y gris. */
	public function toggleAlarm()
	{
		alarm = !alarm;
		guide.color = alarm ? GUIDE_RED : GUIDE_GRAY;
	}

	/** Suelta el trazo en curso (al volver de la pausa no se une con lo de antes). */
	public function cancelStroke()
		stroking = false;

	public function update(elapsed:Float)
	{
		syncToPaper();
		if (!tracing) return;

		if (autodraw >= 0) stepAutodraw(elapsed);
		else if (!readPad(elapsed)) readMouse();

		timeLeft -= elapsed;
		if (timeLeft <= 0) finish();
		else timerText.text = formatTime(timeLeft);
	}

	inline function syncToPaper()
	{
		guide.setPosition(paper.x, paper.y);
		canvas.setPosition(paper.x, paper.y);
		timerText.y = paper.y + 11;
		padHint.y = paper.y + h - 36;
		pencil.setPosition(paper.x + padX, paper.y + padY);
	}

	function readMouse()
	{
		if (!FlxG.mouse.pressed)
		{
			stroking = false;
			return;
		}
		var pos:FlxPoint = FlxG.mouse.getScreenPosition(cam, mousePoint);
		var x:Float = pos.x - canvas.x;
		var y:Float = pos.y - canvas.y;
		if (!stroking) stamp(x, y, true);
		else if (x != lastX || y != lastY) segment(lastX, lastY, x, y, true);
		stroking = true;
		lastX = x;
		lastY = y;
	}

	// ===== Mando =====

	/** Los botones que pintan: los de Esquivar que no sean también de una nota; si no queda ninguno, el primero de atrás que esté libre. */
	static function drawButtons():Array<FlxGamepadInputID>
	{
		var notes:Array<FlxGamepadInputID> = [];
		for (action in ['note_left', 'note_down', 'note_up', 'note_right'])
			notes = notes.concat(ClientPrefs.gamepadBinds.get(action) ?? []);
		var free:FlxGamepadInputID->Bool = button -> button != FlxGamepadInputID.NONE && !notes.contains(button);
		var out:Array<FlxGamepadInputID> = (ClientPrefs.gamepadBinds.get('dodge') ?? []).filter(free);
		if (out.length > 0) return out;
		return [FlxGamepadInputID.LEFT_SHOULDER, FlxGamepadInputID.RIGHT_SHOULDER, FlxGamepadInputID.LEFT_TRIGGER, FlxGamepadInputID.RIGHT_TRIGGER]
			.filter(free).slice(0, 1);
	}

	/** Al empezar a calcar: el lápiz del mando, al principio de la palabra; se ve ya si lo último que se ha usado es un mando. */
	function preparePad()
	{
		padX = 0;
		while (padX < w - 1 && !columnHasWord(Std.int(padX))) padX++;
		padY = WORD_CENTER_Y;
		var on:Bool = backend.DanmakuKeys.pad() && FlxG.gamepads.numActiveGamepads > 0;
		#if debug
		if (padTest || backend.DanmakuKeys.forcePad) on = true;
		if (padTest)
		{
			testLeft = Bytes.alloc(w * h);
			testLeft.blit(0, core, 0, core.length);
			testX = testY = testTime = 0;
		}
		#end
		setPad(on);
		syncToPaper();
	}

	function columnHasWord(x:Int):Bool
	{
		for (y in 0...h) if (wordMask.get(y * w + x) == 1) return true;
		return false;
	}

	function setPad(on:Bool)
	{
		if (on) // el nombre del botón, en cada palabra: puede haberse conectado otro mando
		{
			var names:Array<String> = [for (button in drawButtons()) InputFormatter.getGamepadName(button).toUpperCase()];
			padHint.text = 'L STICK: MOVE   HOLD ' + (names.length > 0 ? names[0] : '---') + ': DRAW';
		}
		pencil.visible = padHint.visible = on;
		if (on == padMode) return;
		padMode = on;
		stroking = false; // el trazo de uno no se une con el del otro
		FlxG.mouse.visible = !on;
	}

	/** El stick y el botón de pintar. Devuelve false si ahora manda el ratón. */
	function readPad(elapsed:Float):Bool
	{
		var x:Float = 0;
		var y:Float = 0;
		var draw:Bool = false;
		var buttons:Array<FlxGamepadInputID> = null;
		for (pad in FlxG.gamepads.getActiveGamepads())
		{
			if (pad == null) continue;
			var px:Float = pad.getXAxis(FlxGamepadInputID.LEFT_ANALOG_STICK);
			var py:Float = pad.getYAxis(FlxGamepadInputID.LEFT_ANALOG_STICK);
			if (px * px + py * py > x * x + y * y)
			{
				x = px;
				y = py;
			}
			if (buttons == null) buttons = drawButtons();
			for (button in buttons) if (pad.checkStatus(button, flixel.input.FlxInput.FlxInputState.PRESSED)) draw = true;
		}
		#if debug
		if (padTest)
		{
			draw = testStick(elapsed);
			x = testX;
			y = testY;
		}
		#end
		var tilt:Float = Math.min(1, Math.sqrt(x * x + y * y));
		var mouse:Bool = FlxG.mouse.pressed || (FlxG.mouse.justMoved && tilt <= PAD_DEAD && !draw);
		#if debug
		if (padTest) mouse = false;
		#end
		if (mouse)
		{
			if (padMode) setPad(false);
			return false;
		}
		if (!padMode)
		{
			if (tilt <= PAD_DEAD && !draw) return false;
			setPad(true);
		}

		var nx:Float = padX;
		var ny:Float = padY;
		if (tilt > PAD_DEAD)
		{
			var length:Float = Math.sqrt(x * x + y * y);
			var step:Float = PAD_SPEED * Math.pow((tilt - PAD_DEAD) / (1 - PAD_DEAD), PAD_CURVE) * elapsed;
			nx = FlxMath.bound(padX + x / length * step, 0, w - 1);
			ny = FlxMath.bound(padY + y / length * step, 0, h - 1);
		}
		if (draw)
		{
			if (!stroking) stamp(padX, padY, true);
			if (nx != padX || ny != padY) segment(padX, padY, nx, ny, true);
		}
		stroking = draw;
		lastX = padX = nx;
		lastY = padY = ny;
		pencil.setPosition(paper.x + padX, paper.y + padY);
		return true;
	}

	#if debug
	/** El stick inventado de `-ds-pad`: va a lo más cercano del alma de las letras que quede sin tinta, con un pulso que se desvía y 60 ms de
		retraso; pinta mientras va por dentro de la palabra. Deja el stick en testX, testY y devuelve si pinta. */
	function testStick(elapsed:Float):Bool
	{
		var reach:Float = BRUSH_RADIUS + COVER_TOLERANCE - 1;
		if (stroking)
			for (y in Std.int(Math.max(0, padY - reach))...Std.int(Math.min(h, padY + reach + 1)))
				for (x in Std.int(Math.max(0, padX - reach))...Std.int(Math.min(w, padX + reach + 1)))
					if ((x - padX) * (x - padX) + (y - padY) * (y - padY) <= reach * reach) testLeft.set(y * w + x, 0);
		var best:Float = Math.POSITIVE_INFINITY;
		var tx:Int = -1;
		var ty:Int = -1;
		for (y in 0...h)
			for (x in 0...w)
			{
				if (testLeft.get(y * w + x) != 1) continue;
				var d:Float = (x - padX) * (x - padX) + (y - padY) * (y - padY);
				if (d >= best) continue;
				best = d;
				tx = x;
				ty = y;
			}
		testTime += elapsed;
		var wantX:Float = 0;
		var wantY:Float = 0;
		var draw:Bool = false;
		if (tx >= 0)
		{
			var args:Array<String> = Sys.args();
			var tilt:Float = Std.parseFloat(args[args.indexOf('-ds-pad') + 1]);
			if (Math.isNaN(tilt)) tilt = 0.75;
			var dist:Float = Math.sqrt(best);
			draw = dist < reach * 1.6 && wordMask.get(Std.int(padY) * w + Std.int(padX)) == 1;
			if (!draw && dist > 60) tilt = 1;
			var angle:Float = Math.atan2(ty - padY, tx - padX) + 0.25 * Math.sin(testTime * 5.3) + 0.12 * Math.sin(testTime * 13.7);
			wantX = Math.cos(angle) * tilt;
			wantY = Math.sin(angle) * tilt;
		}
		var k:Float = Math.min(1, elapsed / 0.06);
		testX += (wantX - testX) * k;
		testY += (wantY - testY) * k;
		return draw;
	}
	#end

	/** Se acabó el tiempo: nota, la hoja se va y el resultado se queda RESULT_TIME s. */
	function finish()
	{
		tracing = false;
		if (PlayState.instance != null) PlayState.instance.phase = false;
		stroking = false;
		var result:DSScore = computeScore();
		setPad(false);
		guide.visible = canvas.visible = timerText.visible = false;
		clearInk();
		showResult(result);
		tweens.push(FlxTween.tween(paper, {y: hiddenY}, 1.5, {ease: FlxEase.quadIn}));
		if (onScore != null) onScore(result);
	}

	function showResult(result:DSScore)
	{
		var label:String;
		var color:FlxColor;
		if (result.score >= 95) { label = 'PERFECT!'; color = 0xFF4FE3FF; }
		else if (result.score >= 85) { label = 'GREAT!'; color = 0xFF6CF06C; }
		else if (result.score >= 70) { label = 'GOOD'; color = FlxColor.WHITE; }
		else if (result.score >= 50) { label = 'OK'; color = 0xFFFFB347; }
		else { label = 'BAD'; color = 0xFFFF5050; }

		resultText.text = result.score + '%  ' + label;
		resultText.color = color;
		resultText.setPosition(paper.x, paper.y + 8);
		resultText.alpha = 1;
		resultText.visible = true;
		resultText.scale.set(1.35, 1.35);
		tweens.push(FlxTween.tween(resultText.scale, {x: 1, y: 1}, 0.3, {ease: FlxEase.backOut}));
		timers.push(new FlxTimer().start(RESULT_TIME, function(_)
		{
			tweens.push(FlxTween.tween(resultText, {alpha: 0}, 0.3, {onComplete: function(_) resultText.visible = false}));
		}));
	}

	static function formatTime(seconds:Float):String
	{
		var tenths:Int = Std.int(Math.max(0, Math.ceil(seconds * 10)));
		return Std.int(tenths / 10) + '.' + (tenths % 10);
	}

	// ===== Pincel =====

	/** Un sello redondo del pincel (en px de la hoja). `paint` = también en la imagen (false: solo datos). */
	function stamp(cx:Float, cy:Float, paint:Bool)
	{
		var r:Float = BRUSH_RADIUS;
		var y0:Int = Std.int(Math.max(0, Math.floor(cy - r)));
		var y1:Int = Std.int(Math.min(h - 1, Math.ceil(cy + r)));
		if (y1 < y0) return;
		var bmp:BitmapData = paint ? canvas.pixels : null;
		for (py in y0...y1 + 1)
		{
			var dy:Float = py + 0.5 - cy;
			var half2:Float = r * r - dy * dy;
			if (half2 < 0) continue;
			var half:Float = Math.sqrt(half2);
			var x0:Int = Std.int(Math.max(0, Math.ceil(cx - half - 0.5)));
			var x1:Int = Std.int(Math.min(w - 1, Math.floor(cx + half - 0.5)));
			if (x1 < x0) continue;
			var row:Int = py * w;
			for (px in x0...x1 + 1) ink.set(row + px, 1);
			if (bmp != null)
			{
				rowRect.setTo(x0, py, x1 - x0 + 1, 1);
				bmp.fillRect(rowRect, INK_COLOR);
			}
		}
		if (paint) canvas.dirty = true;
	}

	/** Trazo continuo de (x0, y0) a (x1, y1): sellos cada BRUSH_STEP px, así un movimiento rápido no deja huecos. */
	function segment(x0:Float, y0:Float, x1:Float, y1:Float, paint:Bool)
	{
		var dist:Float = Math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
		var steps:Int = Std.int(Math.max(1, Math.ceil(dist / Math.max(0.5, BRUSH_STEP))));
		for (i in 1...steps + 1)
		{
			var t:Float = i / steps;
			stamp(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, paint);
		}
	}

	function clearInk()
	{
		ink.fill(0, ink.length, 0);
		canvas.pixels.fillRect(canvas.pixels.rect, FlxColor.TRANSPARENT);
		canvas.dirty = true;
	}

	// ===== Palabra: máscara, guía y nota =====

	/** Pinta la palabra con la fuente del mod y saca de ella la máscara, el "alma" de las letras y la guía. */
	function buildWord(text:String)
	{
		var font:String = Paths.font('arial-rounded-mt-bold.ttf');
		var txt:FlxText = new FlxText(0, 0, 0, text, WORD_SIZE);
		txt.setFormat(font, WORD_SIZE, FlxColor.WHITE, LEFT);
		var measured:Float = txt.width; // (leer el ancho de un FlxText regenera su imagen)
		if (measured > WORD_MAX_WIDTH)
		{
			txt.size = Std.int(WORD_SIZE * WORD_MAX_WIDTH / measured);
			measured = txt.width;
		}
		var bmp:BitmapData = txt.pixels;
		var tw:Int = bmp.width;
		var th:Int = bmp.height;
		var textPixels:openfl.Vector<UInt> = bmp.getVector(bmp.rect); // ARGB, fila a fila
		var ox:Int = Math.round((w - tw) / 2);
		var oy:Int = Math.round(WORD_CENTER_Y - th / 2);

		wordMask.fill(0, wordMask.length, 0);
		wordPixels = 0;
		for (y in 0...th)
		{
			var cy:Int = oy + y;
			if (cy < 0 || cy >= h) continue;
			for (x in 0...tw)
			{
				var cx:Int = ox + x;
				if (cx < 0 || cx >= w) continue;
				var argb:Int = textPixels[y * tw + x];
				if ((argb >>> 24) >= 128)
				{
					wordMask.set(cy * w + cx, 1);
					wordPixels++;
				}
			}
		}
		txt.destroy();

		// distancia de cada píxel a la palabra (margen permitido y tinta fuera) y, dentro, al borde (alma)
		distanceField(wordMask, 1, distWord);
		distanceField(wordMask, 0, distWork);
		core.fill(0, core.length, 0);
		var depth:Int = Std.int(CORE_DEPTH * UNIT);
		var coreCount:Int = 0;
		for (i in 0...w * h)
			if (wordMask.get(i) == 1 && distWork[i] > depth)
			{
				core.set(i, 1);
				coreCount++;
			}
		if (coreCount < 50) // letras demasiado finas: cuenta toda la palabra
			core.blit(0, wordMask, 0, wordMask.length);

		// guía: margen muy suave, relleno y contorno (en blanco y gris; la tiñe guide.color)
		var halo:Int = Std.int(STRAY_TOLERANCE * UNIT);
		var colors:openfl.Vector<UInt> = new openfl.Vector<UInt>(w * h, true);
		for (i in 0...w * h)
		{
			var color:Int = 0;
			if (wordMask.get(i) == 1) color = distWork[i] <= UNIT ? GUIDE_EDGE : GUIDE_FILL;
			else if (distWord[i] <= halo) color = GUIDE_HALO;
			colors[i] = color;
		}
		var g:BitmapData = guide.pixels;
		g.setVector(g.rect, colors); // una sola escritura en la imagen
		guide.dirty = true;
	}

	/**
	 * Nota de lo calcado (0-100):
	 *   cobertura C = parte del alma de las letras (sus píxeles a más de CORE_DEPTH del borde) que tiene tinta a
	 *                 COVER_TOLERANCE px o menos;
	 *   tinta fuera F = píxeles de tinta a más de STRAY_TOLERANCE px de la palabra, divididos por los píxeles de la
	 *                 palabra;
	 *   nota = 100 × C^COVERAGE_POWER × max(0, 1 − STRAY_PENALTY × F).
	 * Calcar entera la palabra (aunque sea con 5-10 px de temblor) da 95-100; la mitad, ~55; garabatear toda la
	 * hoja o rellenar el rectángulo de la palabra, ~0-30; un punto, ~3; nada, 0.
	 */
	public function computeScore():DSScore
	{
		var inkCount:Int = 0;
		for (i in 0...w * h) if (ink.get(i) == 1) inkCount++;
		if (inkCount == 0)
			return {word: word, score: 0, coverage: 0, stray: 0, inkPixels: 0, wordPixels: wordPixels};

		distanceField(ink, 1, distWork);
		var coverLimit:Int = Std.int(COVER_TOLERANCE * UNIT);
		var strayLimit:Int = Std.int(STRAY_TOLERANCE * UNIT);
		var coreCount:Int = 0;
		var covered:Int = 0;
		var strayCount:Int = 0;
		for (i in 0...w * h)
		{
			if (core.get(i) == 1)
			{
				coreCount++;
				if (distWork[i] <= coverLimit) covered++;
			}
			if (ink.get(i) == 1 && distWord[i] > strayLimit) strayCount++;
		}
		var coverage:Float = coreCount > 0 ? covered / coreCount : 0;
		var stray:Float = wordPixels > 0 ? strayCount / wordPixels : 0;
		var score:Float = 100 * Math.pow(coverage, COVERAGE_POWER) * Math.max(0, 1 - STRAY_PENALTY * stray);
		score = Math.round(score * 10) / 10;
		return {word: word, score: score, coverage: coverage, stray: stray, inkPixels: inkCount, wordPixels: wordPixels};
	}

	/** Distancia (chamfer 3-4, en tercios de px) de cada píxel al más cercano con `mask == value`. */
	function distanceField(mask:Bytes, value:Int, out:Vector<Int>)
	{
		for (i in 0...w * h) out[i] = mask.get(i) == value ? 0 : UNREACHED;
		for (y in 0...h)
		{
			var row:Int = y * w;
			for (x in 0...w)
			{
				var i:Int = row + x;
				var d:Int = out[i];
				if (d == 0) continue;
				if (x > 0 && out[i - 1] + 3 < d) d = out[i - 1] + 3;
				if (y > 0)
				{
					if (out[i - w] + 3 < d) d = out[i - w] + 3;
					if (x > 0 && out[i - w - 1] + 4 < d) d = out[i - w - 1] + 4;
					if (x < w - 1 && out[i - w + 1] + 4 < d) d = out[i - w + 1] + 4;
				}
				out[i] = d;
			}
		}
		var y:Int = h - 1;
		while (y >= 0)
		{
			var row:Int = y * w;
			var x:Int = w - 1;
			while (x >= 0)
			{
				var i:Int = row + x;
				var d:Int = out[i];
				if (d != 0)
				{
					if (x < w - 1 && out[i + 1] + 3 < d) d = out[i + 1] + 3;
					if (y < h - 1)
					{
						if (out[i + w] + 3 < d) d = out[i + w] + 3;
						if (x < w - 1 && out[i + w + 1] + 4 < d) d = out[i + w + 1] + 4;
						if (x > 0 && out[i + w - 1] + 4 < d) d = out[i + w - 1] + 4;
					}
					out[i] = d;
				}
				x--;
			}
			y--;
		}
	}

	// ===== -autodraw (pruebas sin ratón) =====

	/**
	 * Prepara los trazos automáticos: pasadas verticales por cada columna de la palabra, de izquierda a derecha
	 * (con 1,5 px de temblor), como quien colorea las letras. Se quedan las primeras, las justas para que la nota
	 * (la de computeScore, la misma de siempre) se acerque a `autodraw`.
	 */
	function planAutodraw()
	{
		var strokes:Array<Array<Float>> = [];
		var firstX:Int = w;
		var endX:Int = -1;
		for (x in 0...w)
			for (y in 0...h)
				if (wordMask.get(y * w + x) == 1)
				{
					if (x < firstX) firstX = x;
					if (x > endX) endX = x;
					break;
				}

		var r:Float = BRUSH_RADIUS;
		var x:Float = firstX + 2;
		while (x <= endX)
		{
			var col:Int = Std.int(x);
			var y:Int = 0;
			while (y < h)
			{
				if (wordMask.get(y * w + col) == 1)
				{
					var top:Int = y;
					while (y < h && wordMask.get(y * w + col) == 1) y++;
					var bottom:Int = y - 1;
					var a:Float = top + r * 0.6;
					var b:Float = bottom - r * 0.6;
					if (b < a) a = b = (top + bottom) / 2;
					var jx:Float = FlxG.random.float(-1.5, 1.5);
					var jy:Float = FlxG.random.float(-1.5, 1.5);
					strokes.push([x + 0.5 + jx, a + 0.5 + jy, x + 0.5 + jx, b + 0.5 + jy]);
				}
				y++;
			}
			x += r * 1.6;
		}

		var target:Float = FlxMath.bound(autodraw, 0, 100);
		var keep:Int = strokes.length;
		if (target <= 0) keep = 0;
		else if (target < 100)
		{
			// menor número de trazos que llega a la nota pedida (la nota crece con los trazos)
			var lo:Int = 0;
			var hi:Int = strokes.length;
			while (lo < hi)
			{
				var mid:Int = (lo + hi) >> 1;
				if (scorePrefix(strokes, mid) >= target) hi = mid;
				else lo = mid + 1;
			}
			keep = lo;
			if (keep > 0 && Math.abs(scorePrefix(strokes, keep - 1) - target) < Math.abs(scorePrefix(strokes, keep) - target))
				keep--;
		}
		ink.fill(0, ink.length, 0);
		autoStrokes = strokes.slice(0, keep);
		autoDone = 0;
		autoTime = 0;
	}

	function scorePrefix(strokes:Array<Array<Float>>, count:Int):Float
	{
		ink.fill(0, ink.length, 0);
		for (i in 0...count)
		{
			var s:Array<Float> = strokes[i];
			stamp(s[0], s[1], false);
			segment(s[0], s[1], s[2], s[3], false);
		}
		return computeScore().score;
	}

	function stepAutodraw(elapsed:Float)
	{
		autoTime += elapsed;
		var span:Float = totalTime * AUTODRAW_SPAN;
		var want:Int = span <= 0 ? autoStrokes.length : Std.int(Math.min(autoStrokes.length, Math.ceil(autoStrokes.length * autoTime / span)));
		while (autoDone < want)
		{
			var s:Array<Float> = autoStrokes[autoDone++];
			stamp(s[0], s[1], true);
			segment(s[0], s[1], s[2], s[3], true);
		}
	}

	function cancelAll()
	{
		for (tween in tweens) if (tween != null) tween.cancel();
		for (timer in timers) if (timer != null) timer.cancel();
		tweens = [];
		timers = [];
	}

	public function destroy()
	{
		cancelAll();
		onScore = null;
		tracing = false;
		if (PlayState.instance != null) PlayState.instance.phase = false;
		mousePoint = FlxDestroyUtil.put(mousePoint);
	}
}
