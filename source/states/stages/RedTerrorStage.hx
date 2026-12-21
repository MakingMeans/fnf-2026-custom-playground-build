package states.stages;

import backend.Cards;
import objects.Note;
import objects.StrumNote;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Red Terror (Funky Murder Night), escenario 'fmn-doll-house', con lo que pidio el usuario el 19/12/2026 encima del port
 * (FunkyMurderStage): no es del mod. Todo va por pasos de la cancion (160 BPM; PARTS) y medido sobre su musica:
 *  - Camara: se asoma hacia la flecha que se canta, zoom distinto en cada turno desde el primer estribillo, se inclina
 *    con los golpes (hasta 0,9 grados) y, en el parón (pasos 1408-1536, sin notas), se acerca despacio a la muñeca.
 *  - Oscuridad: un negro entre el fondo y los personajes y una viñeta (por debajo del HUD). La intro empieza casi a
 *    oscuras, la parte tranquila y la subida son las mas negras, y en el parón late en rojo con el bombo. En el
 *    redoble del final de cada frase las luces fallan y la imagen se descuadra. Pavesas en los estribillos.
 *  - La muñeca quita vida al cantar, sin bajar de DRAIN_FLOOR: no mata por si sola (con la carta azul, nada).
 *  - Las flechas se mueven: balanceo, saltos por carril, olas y, en el parón, cambian de lado con el rival hasta el
 *    paso 2044. Con la carta morada, quietas; con middlescroll, sin cambio de lado.
 *
 * Ojo: nada de campos con valor inicial (create() se llama desde el constructor de BaseStage).
 */
@:access(states.PlayState)
class RedTerrorStage extends FunkyMurderStage
{
	/**
	 * Desde que paso, y entonces: negro del fondo, viñeta, pavesas (0-1), vida que quita cada nota de la muñeca, y las
	 * flechas en pixeles: `alt` (carriles pares arriba e impares abajo, cambiando en cada pulso), `wave` (ola vertical),
	 * `sway` (balanceo de los dos lados), `hop` (salto a un lado y al otro en cada pulso) y `near` (hacia el centro).
	 */
	static final PARTS:Array<RedTerrorPart> = [
		{from: 0, dark: 0.82, vignette: 1, embers: 0, drain: 0},
		{from: 96, dark: 0.45, vignette: 0.8, embers: 0, drain: 0},
		{from: 128, dark: 0, vignette: 0.35, embers: 0, drain: 0.012, alt: 8},
		{from: 384, dark: 0.12, vignette: 0.45, embers: 0.3, drain: 0.014, sway: 34},
		{from: 640, dark: 0.2, vignette: 0.5, embers: 1, drain: 0.018, alt: 26},
		{from: 896, dark: 0.25, vignette: 0.55, embers: 1, drain: 0.018, wave: 26, sway: 18},
		{from: 1152, dark: 0.68, vignette: 0.95, embers: 0, drain: 0.012, wave: 14, near: 70},
		{from: 1280, dark: 0.5, vignette: 0.8, embers: 0.3, drain: 0.014, wave: 14, near: 70, alt: 8},
		{from: 1408, dark: 0.92, vignette: 1, embers: 0, drain: 0},
		{from: 1536, dark: 0.2, vignette: 0.5, embers: 1, drain: 0.018, alt: 26},
		{from: 1792, dark: 0.25, vignette: 0.55, embers: 1, drain: 0.018, wave: 28, sway: 18},
		{from: 2048, dark: 0.35, vignette: 0.6, embers: 0.6, drain: 0.018, hop: 34},
		{from: 2304, dark: 0.7, vignette: 0.95, embers: 0.2, drain: 0.014, sway: 40},
		{from: 2432, dark: 0.3, vignette: 0.6, embers: 1, drain: 0.02, alt: 18, wave: 18, sway: 24},
		{from: 2688, dark: 0.9, vignette: 1, embers: 0, drain: 0}
	];
	/** Pasos del parón (solo el bombo), del cambio de lado de las flechas y de la vuelta. */
	static inline final BREAK_START:Int = 1408;
	static inline final BREAK_END:Int = 1536;
	static inline final SWAP_AT:Int = 1436;
	static inline final SWAP_BACK_AT:Int = 2044;
	static inline final LAST_STEP:Int = 2688;
	/** Por debajo de esta vida la muñeca no quita mas (la barra entera es 2). */
	static inline final DRAIN_FLOOR:Float = 0.3;
	static inline final ZOOM_DOLL:Float = 0.62;
	static inline final ZOOM_BF:Float = 0.7;

	var part:RedTerrorPart;
	var dark:FlxSprite;
	var vignette:FlxSprite;
	var vignettePulse:Float;
	/** El negro de la parte (sin los fallos de luz, que van aparte en `flicker`). */
	var darkness:Float;
	var flicker:Float;
	var tilt:Float;
	var tiltTarget:Float;
	var embers:Array<FlxSprite>;
	var emberAlpha:Float;
	var chrom:ErrorHandledRuntimeShader;
	var chromAmount:Float;
	var chromOn:Bool;

	var moving:Bool;
	/** Sitio de cada flecha: 0-3 las del jugador, 4-7 las del rival. */
	var baseX:Array<Float>;
	var baseY:Array<Float>;
	var alt:Float;
	var wave:Float;
	var sway:Float;
	var hop:Float;
	var near:Float;

	override function create()
	{
		super.create();
		part = PARTS[0];
		vignettePulse = flicker = tilt = tiltTarget = emberAlpha = chromAmount = 0;
		alt = wave = sway = hop = near = 0;
		chromOn = false;
		embers = [];

		dark = new FlxSprite(background.x - 400, background.y - 400).makeGraphic(1, 1, FlxColor.BLACK); // detras de los personajes
		dark.scale.set(background.width + 800, background.height + 800);
		dark.updateHitbox();
		dark.alpha = darkness = part.dark;
		add(dark);
	}

	override function createPost()
	{
		super.createPost();
		singCamOffset = 38;

		createBars(); // su camara va entre el juego y el HUD: la viñeta no tapa las flechas
		vignette = new FlxSprite().loadGraphic(vignetteGraphic());
		vignette.setGraphicSize(FlxG.width, FlxG.height);
		vignette.updateHitbox();
		vignette.antialiasing = true;
		vignette.cameras = [cinematicCam];
		vignette.alpha = part.vignette;
		add(vignette);

		if (!ClientPrefs.data.lowQuality) makeEmbers();
		chrom = makeShader('endless-us-chromabber', ['amount' => 0.0]);

		moving = !Cards.on('purple');
		baseX = [];
		baseY = [];
		for (strums in [play.playerStrums, play.opponentStrums])
			for (strum in strums.members)
			{
				baseX.push(strum.x);
				baseY.push(strum.y);
			}
	}

	/** Viñeta blanca (se tiñe): transparente en el centro y opaca en las esquinas. */
	static function vignetteGraphic():flixel.graphics.FlxGraphic
	{
		var w:Int = 320;
		var h:Int = 180;
		var bmp:BitmapData = new BitmapData(w, h, true, 0);
		for (y in 0...h)
			for (x in 0...w)
			{
				var dx:Float = (x + 0.5) / w * 2 - 1;
				var dy:Float = (y + 0.5) / h * 2 - 1;
				var d:Float = FlxMath.bound((Math.sqrt(dx * dx + dy * dy * 0.9) - 0.5) / 0.85, 0, 1);
				bmp.setPixel32(x, y, (Std.int(255 * d * d * (3 - 2 * d)) << 24) | 0xFFFFFF);
			}
		return flixel.graphics.FlxGraphic.fromBitmapData(bmp);
	}

	function makeEmbers()
	{
		for (i in 0...28)
		{
			var ember:FlxSprite = new FlxSprite().makeGraphic(6, 6, FlxColor.WHITE);
			ember.color = FlxColor.interpolate(0xFFFF2A1A, 0xFFFFA040, FlxG.random.float());
			ember.blend = BlendMode.ADD;
			ember.alpha = 0;
			ember.ID = i;
			play.add(ember); // delante de los personajes
			embers.push(ember);
			placeEmber(ember, true);
		}
	}

	function placeEmber(ember:FlxSprite, anywhere:Bool)
	{
		var viewW:Float = FlxG.width / camGame.zoom;
		var viewH:Float = FlxG.height / camGame.zoom;
		var cx:Float = camGame.scroll.x + FlxG.width / 2;
		var cy:Float = camGame.scroll.y + FlxG.height / 2;
		ember.x = cx + FlxG.random.float(-0.6, 0.6) * viewW;
		ember.y = cy + (anywhere ? FlxG.random.float(-0.5, 0.5) : FlxG.random.float(0.5, 0.62)) * viewH;
		ember.velocity.set(FlxG.random.float(-40, 60), FlxG.random.float(-260, -110));
		ember.angularVelocity = FlxG.random.float(-120, 120);
		var size:Float = FlxG.random.float(0.8, 2.2);
		ember.scale.set(size, size);
	}

	// ------------------------------------------------------------------ musica

	inline function songStep():Float
		return Conductor.songPosition / Conductor.stepCrochet;

	override function stepHit()
	{
		super.stepHit();
		if (dark == null) return;
		while (partIndex() + 1 < PARTS.length && curStep >= PARTS[partIndex() + 1].from)
			startPart(PARTS[partIndex() + 1]);

		var inPhrase:Int = curStep % 128;
		// el redoble del final de cada frase (los tres ultimos pulsos, con el bombo a corcheas)
		if (curStep >= 128 && curStep < LAST_STEP && inPhrase >= 116 && !isCalm(curStep) && curStep % 2 == 0) fill(inPhrase);
		// el bombo del parón: un latido cada dos pulsos
		if (curStep >= BREAK_START && curStep < BREAK_END && curStep % 8 == 0)
		{
			vignettePulse = 1;
			if (ClientPrefs.data.camZooms) camGame.zoom += 0.018;
		}
	}

	inline function partIndex():Int
		return PARTS.indexOf(part);

	/** Sin bombo doble al acabar la frase: la parte tranquila (hasta 1280) y el parón. */
	static function isCalm(step:Int):Bool
		return step >= 1152 && step < 1280 || step >= BREAK_START && step < BREAK_END;

	function startPart(next:RedTerrorPart)
	{
		part = next;
		if (next.from >= 640 && next.from < LAST_STEP && next.embers == 1) chromAmount = 0.5; // entra el estribillo
		if (next.from == BREAK_START)
		{
			// hacia la muñeca, despacio, durante todo el parón
			codenameCamera(opponentLine, 40);
			cameraZoom([true, 1.0, 'camGame', BREAK_END - BREAK_START - 8, 'sine', 'InOut', 'direct', false]);
		}
		else if (next.from == BREAK_END) cameraZoom([true, ZOOM_DOLL, 'camGame', 3, 'expo', 'Out', 'direct', false]);
	}

	function codenameCamera(line:Int, steps:Float)
	{
		stopCameraTween();
		cameraTarget = line;
		focusOffset.set(line == opponentLine ? -20 : 0, -60);
		updateCamera();
		tweenCamera(steps, 'sine', 'InOut');
	}

	function fill(inPhrase:Int)
	{
		// las luces fallan: a oscuras un golpe si y otro no (sin destellos, solo se oscurece)
		flicker = ClientPrefs.data.flashing ? (inPhrase % 4 == 0 ? 0.75 : 0) : 0.4;
		chromAmount = Math.max(chromAmount, 0.35);
		if (ClientPrefs.data.camZooms) camGame.shake(0.004, 0.12, null, true);
	}

	override function beatHit()
	{
		super.beatHit();
		if (curStep < 384 || isCalm(curStep) || curStep >= LAST_STEP || !ClientPrefs.data.camZooms)
		{
			tiltTarget = 0;
			return;
		}
		tiltTarget = (curBeat % 4 < 2 ? 1 : -1) * (part.embers == 1 ? 0.9 : 0.45);
	}

	/** El mod solo cambia el zoom hasta el primer estribillo: desde ahi, uno por turno. */
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName != 'CNE Camera Movement') return;
		var step:Float = strumTime / Conductor.stepCrochet;
		if (step < 640 || step >= BREAK_START && step < BREAK_END) return;
		var calm:Float = part.dark >= 0.5 ? 0.1 : 0;
		cameraZoom([true, (cameraTarget == playerLine ? ZOOM_BF : ZOOM_DOLL) + calm, 'camGame', 8, 'smootherStep', 'InOut', 'direct', false]);
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (note.isSustainNote || part.drain <= 0 || play.health <= DRAIN_FLOOR) return;
		play.drainHealth(Math.min(part.drain, play.health - DRAIN_FLOOR));
		vignettePulse = Math.max(vignettePulse, 0.3);
	}

	// ------------------------------------------------------------------ cada fotograma

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (vignette == null) return;
		moveStrums(elapsed);

		flicker = approach(flicker, 0, 9, elapsed);
		darkness = approach(darkness, part.dark, 2.4, elapsed);
		dark.alpha = Math.max(darkness, flicker);
		vignettePulse = approach(vignettePulse, 0, 4, elapsed);
		vignette.alpha = Math.min(1, approach(vignette.alpha, part.vignette, 2.4, elapsed) + vignettePulse * 0.02);
		vignette.color = FlxColor.interpolate(0xFF120006, 0xFFB00018, Math.min(1, vignettePulse * 0.9));

		tilt = approach(tilt, tiltTarget, 7, elapsed);
		camGame.angle = Math.abs(tilt) < 0.01 ? 0 : tilt;

		emberAlpha = approach(emberAlpha, part.embers, 2, elapsed);
		for (ember in embers)
		{
			ember.alpha = emberAlpha * (0.55 + 0.45 * Math.sin(Conductor.songPosition / 130 + ember.ID * 1.7));
			if (ember.y < camGame.scroll.y + FlxG.height / 2 - FlxG.height / camGame.zoom * 0.55) placeEmber(ember, false);
		}

		chromAmount = approach(chromAmount, 0, 5, elapsed);
		if (chrom != null)
		{
			var on:Bool = chromAmount > 0.01;
			if (on) chrom.setFloat('amount', chromAmount);
			if (on != chromOn) setCameraShaders(camGame, (chromOn = on) ? [chrom] : null);
		}
	}

	static inline function approach(value:Float, to:Float, speed:Float, elapsed:Float):Float
		return to + (value - to) * Math.exp(-elapsed * speed);

	static inline function smooth(t:Float):Float
	{
		t = FlxMath.bound(t, 0, 1);
		return t * t * (3 - 2 * t);
	}

	/** Las flechas: de su sitio mas lo que toque segun la parte. Las notas van con ellas. */
	function moveStrums(elapsed:Float)
	{
		if (!moving || Cards.on('purple') || baseX.length < 8) return; // bloque morado: se quedan (PlayState las lleva a su sitio)
		var speed:Float = 3;
		alt = approach(alt, part.alt == null ? 0 : part.alt, speed, elapsed);
		wave = approach(wave, part.wave == null ? 0 : part.wave, speed, elapsed);
		sway = approach(sway, part.sway == null ? 0 : part.sway, speed, elapsed);
		hop = approach(hop, part.hop == null ? 0 : part.hop, speed, elapsed);
		near = approach(near, part.near == null ? 0 : part.near, speed, elapsed);
		if (Conductor.songPosition < 0) return;

		var beat:Float = songStep() / 4;
		var whole:Int = Math.floor(beat);
		var sideOf:Float = whole % 2 == 0 ? 1 : -1;
		var step:Float = FlxMath.lerp(-sideOf, sideOf, FlxEase.quartOut(Math.min(1, (beat - whole) * 2.2))); // -1..1, cambia en cada pulso
		var middle:Bool = ClientPrefs.data.middleScroll;
		var swap:Float = middle ? 0 : smooth((songStep() - SWAP_AT) / 64) - smooth((songStep() - SWAP_BACK_AT) / 16);
		for (i in 0...8)
		{
			var player:Bool = i < 4;
			var lane:Int = i % 4;
			var strum:StrumNote = (player ? play.playerStrums : play.opponentStrums).members[lane];
			if (strum == null) continue;
			var x:Float = FlxMath.lerp(baseX[i], baseX[(i + 4) % 8], swap);
			if (!middle) x += (player ? -near : near);
			x += sway * Math.sin(beat * Math.PI / 4) + hop * step;
			var y:Float = baseY[i] + alt * step * (lane % 2 == 0 ? 1 : -1) + wave * Math.sin(beat * Math.PI / 2 + lane * 0.9);
			// al cambiar de lado, unas pasan por encima de las otras
			y += Math.sin(swap * Math.PI) * (player ? 46 : -46) * (ClientPrefs.data.downScroll ? -1 : 1);
			strum.setPosition(x, y);
		}
	}
}

typedef RedTerrorPart =
{
	var from:Int;
	var dark:Float;
	var vignette:Float;
	var embers:Float;
	var drain:Float;
	@:optional var alt:Null<Float>;
	@:optional var wave:Null<Float>;
	@:optional var sway:Null<Float>;
	@:optional var hop:Null<Float>;
	@:optional var near:Null<Float>;
}
