package states.stages;

import backend.ArrowMods;
import states.stages.objects.CamSway;
import states.stages.objects.ScreenFx;

/**
 * Glitcher 2026 Ver. (Hex V3, W3; escenario 'hex-glitcher-2026'): lo de HexStage y, encima, efectos de camara y de flechas al nivel de Red
 * Terror (punto 10 de PLAN_CORRECCIONES_W1_W3.md, respuesta P7; 22/12/2026). No son del mod. Todo va por pasos de la cancion (175 BPM, 1848
 * pasos; `PARTS`) y los de las flechas, por una tabla de eventos al estilo del `modManager` de Mew4Mew (`buildMods`, con `ArrowMods`):
 *  - Camara: golpes de zoom en los pulsos de cada parte, inclinacion que cambia de lado en cada pulso, balanceo del punto de vista, respiracion lenta
 *    del zoom, aberracion cromatica y cortes de imagen (el glitch) en los compases fuertes, y destellos blancos en el clima (1024) y el final (1408).
 *  - Flechas (solo la fila del jugador y su espejo en la del rival): onda y balanceo en las frases de BF, golpes de lado en cada compas, espirales
 *    de notas en las dos partes "de cable" (576-832 y 1088-1344), cambio de sitio con Hex en el clima (1024-1088) y giros de las receptoras.
 *  - Nada que impida jugar: ningun efecto de flechas pasa de +-1 en espiral ni de 52 px de onda, y la carta o el bloque morado las dejan quietas.
 *
 * Ojo: nada de campos con valor inicial (create() se llama desde el constructor de BaseStage).
 */
@:access(states.PlayState)
class Glitcher2026Stage extends HexStage
{
	/**
	 * Desde que paso, y entonces: golpe de zoom cada `pulse` pasos (de fuerza `punch`), inclinacion `tilt` (grados, cambia de lado cada pulso),
	 * balanceo de camara `sway` (px), respiracion del zoom `breath`, cromatica de base `chrom` y un corte de imagen cada `cut` pasos (0 = nunca).
	 */
	static final PARTS:Array<GlitchPart> = [
		{from: 0, pulse: 0, punch: 0, tilt: 0, sway: 0, breath: 0.02, chrom: 0, cut: 0},
		{from: 64, pulse: 16, punch: 0.02, tilt: 0.3, sway: 8, breath: 0.012, chrom: 0, cut: 0},
		{from: 320, pulse: 8, punch: 0.025, tilt: 0.6, sway: 14, breath: 0.012, chrom: 0, cut: 32},
		{from: 576, pulse: 4, punch: 0.03, tilt: 1.0, sway: 30, breath: 0.01, chrom: 0.28, cut: 16},
		{from: 832, pulse: 8, punch: 0.025, tilt: 0.6, sway: 14, breath: 0.012, chrom: 0, cut: 32},
		{from: 1024, pulse: 4, punch: 0.035, tilt: 0, sway: 10, breath: 0, chrom: 0.2, cut: 8},
		{from: 1088, pulse: 4, punch: 0.04, tilt: 1.3, sway: 42, breath: 0.01, chrom: 0.4, cut: 8},
		{from: 1344, pulse: 4, punch: 0.035, tilt: 0.8, sway: 20, breath: 0.012, chrom: 0.1, cut: 16},
		{from: 1408, pulse: 2, punch: 0.03, tilt: 1.1, sway: 34, breath: 0.01, chrom: 0.3, cut: 8},
		{from: 1536, pulse: 8, punch: 0.022, tilt: 0.4, sway: 10, breath: 0.014, chrom: 0, cut: 64},
		{from: 1760, pulse: 0, punch: 0, tilt: 0, sway: 0, breath: 0.01, chrom: 0, cut: 0}
	];
	/** Pasos del clima (los dos cantan: las flechas cambian de sitio con Hex) y del final con toda la fuerza. */
	static inline final CLIMAX:Int = 1024;
	static inline final CLIMAX_END:Int = 1088;
	static inline final HYPE:Int = 1408;

	var part:GlitchPart;
	var fx:ScreenFx;
	var sway:CamSway;
	var mods:ArrowMods;
	var tilt:Float;
	var tiltTarget:Float;
	var swayAmount:Float;
	var breath:Float;
	var zoomFx:Float;

	override function create()
	{
		super.create();
		part = PARTS[0];
		tilt = tiltTarget = swayAmount = breath = 0;
		zoomFx = 1;
	}

	override function createPost()
	{
		super.createPost();
		fx = new ScreenFx(play, [camGame]);
		sway = new CamSway();
		mods = new ArrowMods(play);
		mods.start(true);
		buildMods();
	}

	// ------------------------------------------------------------------ las flechas (tabla de pasos, como queueSet/queueEase de Mew4Mew)
	function buildMods()
	{
		var m:ArrowMods = mods;
		// frases de BF de la primera parte: onda y balanceo suaves
		m.ease(128, 136, 'drunk', 0.45, 'sineInOut');
		m.ease(184, 192, 'drunk', 0, 'sineInOut');
		m.ease(256, 264, 'tipsy', 0.4, 'sineInOut');
		m.ease(256, 272, 'spiralX', 0.45, 'sineInOut');
		m.ease(312, 320, 'tipsy', 0, 'sineInOut');
		m.ease(312, 320, 'spiralX', 0, 'sineInOut');

		// 320-576: un golpe de lado en cada compas y cada dos, un vaiven
		var s:Int = 320;
		while (s < 576)
		{
			m.pulse(s, 'beat', 0.9, 8);
			if ((s / 16) % 2 == 0) m.pulse(s, 'tipsy', 0.6, 12);
			s += 16;
		}

		// primera parte de cable (576-832): espiral que gira, onda, y saltos en cada pulso
		m.ease(572, 588, 'spiralX', 1.0, 'quartInOut');
		m.ease(572, 588, 'drunk', 0.3, 'sineInOut');
		s = 588;
		var k:Int = 1;
		while (s < 824)
		{
			m.ease(s, s + 8, 'spiralXOffset', k * 1.2, 'sineInOut');
			if ((s - 588) % 16 == 0) m.pulse(s, 'bounce', 0.6, 6);
			s += 8;
			k++;
		}
		m.ease(824, 832, 'spiralX', 0, 'quartInOut');
		m.ease(824, 832, 'drunk', 0, 'quartInOut');

		// 832-1024: un vaiven y un giro de las receptoras cada cuatro compases
		s = 832;
		while (s < 1024)
		{
			m.pulse(s, 'tipsy', 0.8, 12);
			if ((s - 832) % 64 == 0 && s > 832)
			{
				m.ease(s, s + 4, 'spin', 360, 'cubeOut');
				m.set(s + 5, 'spin', 0);
			}
			s += 16;
		}

		// clima (1024-1088): cantan los dos y las flechas cambian de lado con Hex
		m.ease(1020, 1028, 'swap', 1, 'quartInOut');
		m.ease(1080, 1090, 'swap', 0, 'quartInOut');

		// segunda parte de cable (1088-1344): mas fuerte, la espiral se aprieta a mitad
		m.set(1084, 'spiralXOffset', 0);
		m.ease(1084, 1100, 'spiralX', 1.2, 'quartInOut');
		m.ease(1084, 1100, 'drunk', 0.5, 'sineInOut');
		s = 1100;
		k = 1;
		while (s < 1336)
		{
			m.ease(s, s + 8, 'spiralXOffset', k * 1.4, 'sineInOut');
			if (s == 1212) m.ease(1212, 1228, 'spiralXPeriod', 1.6, 'sineInOut');
			if ((s - 1100) % 16 == 0) m.pulse(s, 'bounce', 0.7, 6);
			s += 8;
			k++;
		}
		m.ease(1152, 1156, 'spin', 360, 'cubeOut');
		m.set(1157, 'spin', 0);
		m.ease(1280, 1284, 'spin', 360, 'cubeOut');
		m.set(1285, 'spin', 0);
		m.ease(1336, 1344, 'spiralX', 0, 'quartInOut');
		m.ease(1336, 1344, 'spiralXPeriod', 0, 'quartInOut');
		m.ease(1336, 1344, 'drunk', 0, 'quartInOut');

		// 1344-1536: sube la intensidad hasta el final de las notas de BF
		s = 1344;
		while (s < 1536)
		{
			m.pulse(s, 'beat', 1.0, 6);
			m.pulse(s + 8, 'tipsy', 0.7, 8);
			if (s >= HYPE) m.pulse(s, 'bounce', 0.8, 6);
			s += 16;
		}
		m.ease(1408, 1412, 'spin', 360, 'cubeOut');
		m.set(1413, 'spin', 0);
		m.ease(1472, 1476, 'spin', -360, 'cubeOut');
		m.set(1477, 'spin', 0);

		// el final: un vaiven que se va apagando
		m.ease(1540, 1556, 'drunk', 0.35, 'sineInOut');
		m.ease(1700, 1740, 'drunk', 0, 'sineInOut');
	}

	// ------------------------------------------------------------------ la camara (por pasos)
	override function stepHit()
	{
		super.stepHit();
		if (fx == null) return;
		while (partIndex() + 1 < PARTS.length && curStep >= PARTS[partIndex() + 1].from) part = PARTS[partIndex() + 1];
		if (curStep == CLIMAX || curStep == HYPE) bigHit();
		if (part.cut > 0 && curStep % part.cut == 0) fx.glitch(part.chrom > 0.3 ? 0.12 : 0.06, 0.16);
		if (part.pulse > 0 && curStep % part.pulse == 0) punch(curStep % 4 == 0 ? part.punch : part.punch * 0.6);
		if (part.pulse > 0 && curStep % 16 == 0) fx.chromatic(0.3 + part.chrom);
	}

	inline function partIndex():Int
		return PARTS.indexOf(part);

	function punch(amount:Float)
	{
		if (!ClientPrefs.data.camZooms) return;
		bopMult = Math.max(bopMult, 1 + amount);
		camHUD.zoom += amount * 0.8;
	}

	/** Entrada del clima y del tramo final: destello blanco, golpe fuerte y un buen corte de imagen. */
	function bigHit()
	{
		if (ClientPrefs.data.flashing) camGame.flash(0xFFFFFFFF, 0.5);
		camGame.shake(0.006, 0.25, null, true);
		fx.glitch(0.16, 0.3);
		fx.chromatic(0.6);
		punch(0.06);
	}

	override function beatHit()
	{
		super.beatHit();
		if (part == null) return;
		tiltTarget = part.tilt == 0 || !ClientPrefs.data.camZooms ? 0 : (curBeat % 2 == 0 ? 1 : -1) * part.tilt;
		if (part.sway > 0 && part.chrom >= 0.28 && curBeat % 4 == 0 && ClientPrefs.data.camZooms) camGame.shake(0.003, 0.1, null, true);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (fx == null || play.paused) return;
		if (part != null)
		{
			var t:Float = Conductor.songPosition / 1000;
			tilt += (tiltTarget - tilt) * Math.min(1, elapsed * 7);
			camGame.angle = Math.abs(tilt) < 0.01 ? 0 : tilt;
			swayAmount += (part.sway - swayAmount) * Math.min(1, elapsed * 2.5);
			sway.x = swayAmount * Math.sin(t * 1.1);
			sway.y = swayAmount * 0.6 * Math.cos(t * 1.7);
			breath += (part.breath - breath) * Math.min(1, elapsed * 1.5);
			camGame.zoom *= 1 + breath * Math.sin(t * 0.9);
			if (part.chrom > 0) fx.chromatic(part.chrom);
		}
		sway.apply(camFollow);
		fx.update(elapsed);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (mods != null) mods.update(elapsed);
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (Std.isOfType(SubState, substates.GameOverSubstate) && fx != null) fx.clear();
	}

	override function destroy()
	{
		if (mods != null) mods.stop();
		super.destroy();
	}
}

typedef GlitchPart =
{
	var from:Int;
	var pulse:Int;
	var punch:Float;
	var tilt:Float;
	var sway:Float;
	var breath:Float;
	var chrom:Float;
	var cut:Int;
}
