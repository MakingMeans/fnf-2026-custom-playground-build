package states.stages;

/**
 * Machine Love (pack Vocaloid V10, W3; 23/12/2026, mecanica elegida por el usuario: docs/PLAN_W4_EN_ADELANTE.md, seccion 16; el mod no tiene
 * nada de esto): **captcha**. Diez veces, el doble desde el 27/12/2026 porque pidio mas (`TIMES`, elegidas con el chart: al empezar un hueco o un tramo con pocas notas) sale la ventana
 * «I'm not a robot» a la izquierda de las flechas; hay `LIMIT` segundos para pulsar ESPACIO. Si no, se bloquean las teclas de las flechas con
 * los candados de la carta naranja (`PlayState.forceKeyLock`) hasta pulsarlo.
 *  - Carta o bloque cafe (`play.autoDodge()`): la casilla se marca sola.
 *  - Para la mision 'dodge' (`play.attackHits`): cuenta cada captcha que se pasa de tiempo.
 *  - Cat Ears (23/12/2026): la ventana sale medio segundo antes, con el mismo final (hay ese rato de mas para marcarla).
 *  - El bot la marca al 1,2 s. En la debug, con `-nododge` no la marca (se ve el bloqueo) y lo quita 3 s despues.
 *
 * Ojo: nada de campos con valor inicial (create() se llama desde el constructor de BaseStage).
 */
@:access(states.PlayState)
class MachineLoveStage extends VocaloidVideoStage
{
	/** Segundos de cancion en que sale la ventana. */
	static final TIMES:Array<Float> = [25.6, 37.0, 50.7, 64.4, 94.2, 108.35, 137.1, 152.2, 178.2, 195.0];
	static inline final LIMIT:Float = 4;
	static inline final X:Int = 24;
	static inline final Y:Int = 284;
	static inline final W:Int = 372;
	static inline final H:Int = 138;

	static inline final IDLE:Int = 0;
	static inline final ASKING:Int = 1;
	static inline final LOCKED:Int = 2;
	static inline final DONE:Int = 3;

	var state:Int;
	var next:Int;
	/** Segundos desde que empezo el estado actual. */
	var time:Float;
	var parts:Array<FlxSprite>;
	var check:Array<FlxSprite>;
	var bar:FlxSprite;
	var label:FlxText;
	var hint:FlxText;
	/** La ventana entra deslizandose por la izquierda y se va igual (30/12/2026). */
	var wanted:Bool;
	var shown:Float;
	var barOn:Bool;
	/** Desde que se ha resuelto (el visto se va dibujando); -1, aun no. */
	var ticked:Float;
	var pieces:Array<FlxSprite>;
	var homes:Array<Float>;
	#if debug
	static var noDodge:Bool = Sys.args().contains('-nododge');
	#end

	override function createPost()
	{
		super.createPost();
		state = IDLE;
		next = 0;
		time = 0;
		if (play.attackHits < 0) play.attackHits = 0;
		parts = [];
		check = [];
		box(X - 3, Y - 3, W + 6, H + 6, 0xFF3A4250);
		box(X, Y, W, H, 0xFFF4F6F8);
		box(X + 22, Y + 30, 46, 46, 0xFF5A6070);
		box(X + 25, Y + 33, 40, 40, FlxColor.WHITE);
		label = text(X + 82, Y + 40, W - 90, "I'm not a robot", 26, 0xFF202428);
		hint = text(X, Y + 92, W, '', 20, 0xFF2858B8);
		hint.alignment = CENTER;
		bar = box(X + 12, Y + H - 16, W - 24, 7, 0xFF4A90E2);
		// la marca: un visto hecho de cuadrados de 7 px
		for (p in [[0, 2], [1, 3], [2, 4], [3, 3], [4, 2], [5, 1], [6, 0]])
		{
			var dot:FlxSprite = box(X + 25 + p[0] * 6, Y + 36 + p[1] * 6, 8, 8, 0xFF22A04A);
			parts.remove(dot);
			check.push(dot);
		}
		pieces = parts.concat(check);
		pieces.push(label);
		pieces.push(hint);
		homes = [for (piece in pieces) piece.x];
		shown = 0;
		ticked = -1;
		show(false);
		layout(0);
	}

	function box(x:Float, y:Float, w:Int, h:Int, color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(1, 1, FlxColor.WHITE);
		spr.scale.set(w, h);
		spr.updateHitbox();
		spr.color = color;
		spr.scrollFactor.set();
		spr.cameras = [camOther];
		play.add(spr);
		parts.push(spr);
		return spr;
	}

	function text(x:Float, y:Float, width:Int, value:String, size:Int, color:FlxColor):FlxText
	{
		var t:FlxText = new FlxText(x, y, width, value, size);
		t.setFormat(Paths.font('vcr.ttf'), size, color, LEFT);
		t.scrollFactor.set();
		t.cameras = [camOther];
		play.add(t);
		return t;
	}

	function show(on:Bool)
	{
		wanted = on;
		if (!on) return;
		ticked = -1;
		barOn = true;
		bar.alpha = 1;
	}

	function layout(elapsed:Float)
	{
		shown = objects.SoftShow.step(shown, wanted, elapsed, 0.22);
		if (ticked >= 0) ticked += elapsed;
		var out:Float = (1 - FlxEase.quadOut(shown)) * (X + W + 20);
		for (i => piece in pieces)
		{
			piece.visible = shown > 0;
			piece.x = homes[i] - out;
		}
		bar.alpha = objects.SoftShow.step(bar.alpha, barOn, elapsed, 0.12);
		for (i => dot in check) dot.visible = shown > 0 && ticked >= i * 0.022;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (homes == null || play.paused) return;
		layout(elapsed);
		if (play.endingSong || play.isDead)
		{
			if (state != IDLE)
			{
				state = IDLE;
				show(false);
			}
			return;
		}
		var t:Float = Conductor.songPosition / 1000;
		// al empezar a mitad de cancion (pruebas), las ya pasadas no salen
		while (next < TIMES.length && t > TIMES[next] + LIMIT) next++;
		if (state == IDLE)
		{
			if (play.startedCountdown && next < TIMES.length && t >= TIMES[next] - play.warnAhead()) open();
			return;
		}
		time += elapsed;
		var space:Bool = FlxG.keys.justPressed.SPACE || Controls.instance.justPressed('dodge');
		switch (state)
		{
			case ASKING:
				var limit:Float = LIMIT + play.warnAhead();
				bar.scale.x = (W - 24) * Math.max(0, 1 - time / limit);
				bar.updateHitbox();
				var bot:Bool = play.autoMechanics && time >= 1.2;
				#if debug
				if (noDodge) bot = false;
				#end
				if (space && !play.cpuControlled || bot) solve();
				else if (time >= 0.6 && time - elapsed < 0.6 && play.autoDodge()) solve();
				else if (time >= limit) fail();
			case LOCKED:
				#if debug
				if (noDodge && play.cpuControlled && time >= 3) space = true;
				#end
				// el bloqueo lo quita PlayState (updateKeyLock)
				if (!play.keysLocked()) solve();
			case DONE:
				if (time >= 0.8)
				{
					state = IDLE;
					show(false);
				}
		}
	}

	function open()
	{
		state = ASKING;
		time = 0;
		next++;
		show(true);
		bar.scale.x = W - 24;
		bar.updateHitbox();
		bar.color = 0xFF4A90E2;
		hint.text = backend.InputFormatter.withDodge('PRESS SPACE');
		hint.color = 0xFF2858B8;
		FlxG.sound.play(Paths.sound('mech/captcha'), 0.8);
	}

	function fail()
	{
		state = LOCKED;
		time = 0;
		play.attackHits++;
		barOn = false;
		hint.text = backend.InputFormatter.withDodge('TOO SLOW! PRESS SPACE');
		hint.color = 0xFFC03030;
		play.forceKeyLock(1);
		FlxG.sound.play(Paths.sound('mech/captcha_fail'), 0.7);
	}

	function solve()
	{
		state = DONE;
		time = 0;
		barOn = false;
		ticked = 0;
		hint.text = 'VERIFIED';
		hint.color = 0xFF22A04A;
		FlxG.sound.play(Paths.sound('mech/captcha_ok'), 0.6);
	}
}
