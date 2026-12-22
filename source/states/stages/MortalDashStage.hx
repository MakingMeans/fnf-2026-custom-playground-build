package states.stages;

import backend.ArrowMods;
import states.stages.DroneFxStage.FxPart;

/**
 * Mortal Dash (Funky Murder Night, W3; escenario 'fmn-vground'): lo de FunkyMurderStage (sin curacion con `noHeal`, notas largas que congelan,
 * camara de Codename) y, con DroneFxStage, efectos al nivel de Red Terror y modcharts de flechas al estilo de Mew4Mew (punto 12 de
 * PLAN_CORRECCIONES_W1_W3.md, respuesta P7; 22/12/2026). No son del mod. 115 BPM, 2112 pasos (130 ms); la cancion tiene seis partes y dos duetos:
 *  - Camara: golpe de zoom por pulso en las partes fuertes, inclinacion que cambia de lado, balanceo del punto de vista, respiracion del zoom,
 *    aberracion cromatica y cortes de imagen en los compases fuertes, y una viñeta naranja que late con el bombo (en una camara entre el juego y el
 *    HUD) con una barra de luz que baja por la pantalla cada dos compases ("escaner de dron"). Los golpes de camara del chart (sacudidas del 505 y
 *    el 1273, los zooms secos del 1608-1712) llevan ademas su corte de imagen y su pulso de viñeta.
 *  - Flechas (`buildMods`): onda y vaiven en la parte A, espiral que gira en la B y la C, cambio de sitio con el rival en los dos duetos (896 y 1472),
 *    golpes de lado en los cortes de zoom del 1600-1728 y la espiral fuerte del final. Con la carta morada, quietas.
 *  - Nada que impida leer las notas: espiral de 1,0 como mucho, ola de 52 px, y el escaner cruza la pantalla sin tapar (es una linea fina y casi transparente).
 *
 * Ojo: nada de campos con valor inicial (create() se llama desde el constructor de BaseStage).
 */
@:access(states.PlayState)
class MortalDashStage extends DroneFxStage
{
	/** Desde que paso: golpe de zoom cada `pulse` pasos (fuerza `punch`), inclinacion `tilt`, balanceo `sway`, respiracion `breath`, cromatica de base `chrom`,
	 *  corte de imagen cada `cut` pasos, y la viñeta (`vig`, su opacidad de reposo y el escaner cada 16 pasos si `scan`). */
	static final PARTS:Array<FxPart> = [
		{from: 0, pulse: 0, punch: 0, tilt: 0, sway: 5, breath: 0.015, chrom: 0, cut: 0, vig: 0.1, scan: false},
		{from: 128, pulse: 4, punch: 0.022, tilt: 0.7, sway: 18, breath: 0.01, chrom: 0, cut: 0, vig: 0.25, scan: false},
		{from: 448, pulse: 4, punch: 0.03, tilt: 0.9, sway: 24, breath: 0.01, chrom: 0.12, cut: 64, vig: 0.4, scan: true},
		{from: 512, pulse: 4, punch: 0.03, tilt: 1.1, sway: 28, breath: 0.01, chrom: 0.15, cut: 16, vig: 0.4, scan: true},
		{from: 768, pulse: 4, punch: 0.02, tilt: 0.5, sway: 14, breath: 0.012, chrom: 0, cut: 0, vig: 0.25, scan: false},
		{from: 896, pulse: 2, punch: 0.03, tilt: 0, sway: 36, breath: 0.008, chrom: 0.28, cut: 8, vig: 0.55, scan: true},
		{from: 1024, pulse: 8, punch: 0.015, tilt: 0.3, sway: 12, breath: 0.02, chrom: 0, cut: 0, vig: 0.15, scan: false},
		{from: 1280, pulse: 4, punch: 0.035, tilt: 1.3, sway: 34, breath: 0.008, chrom: 0.25, cut: 8, vig: 0.5, scan: true},
		{from: 1472, pulse: 2, punch: 0.03, tilt: 0, sway: 36, breath: 0.008, chrom: 0.3, cut: 8, vig: 0.55, scan: true},
		{from: 1536, pulse: 4, punch: 0.025, tilt: 0.6, sway: 18, breath: 0.01, chrom: 0, cut: 0, vig: 0.25, scan: false},
		{from: 1600, pulse: 0, punch: 0, tilt: 0, sway: 10, breath: 0, chrom: 0.15, cut: 0, vig: 0.5, scan: false},
		{from: 1728, pulse: 8, punch: 0.016, tilt: 0.3, sway: 12, breath: 0.018, chrom: 0, cut: 0, vig: 0.15, scan: false},
		{from: 1856, pulse: 4, punch: 0.04, tilt: 1.5, sway: 42, breath: 0.008, chrom: 0.33, cut: 8, vig: 0.6, scan: true},
		{from: 2064, pulse: 0, punch: 0, tilt: 0, sway: 0, breath: 0.01, chrom: 0, cut: 0, vig: 0.1, scan: false}
	];
	/** Pasos de los golpes de camara del chart donde la imagen se corta: sacudidas (505-510 y 1273-1278) y zooms secos (1608-1712). */
	static final HITS:Array<Int> = [505, 506, 508, 510, 512, 1273, 1274, 1276, 1278, 1280, 1608, 1612, 1616, 1632, 1636, 1640, 1644, 1648, 1672, 1676, 1680, 1696,
		1700, 1704, 1708, 1712];

	override function create()
	{
		super.create();
		parts = PARTS;
		hits = HITS;
		vignetteCold = 0xFF180600;
		vignetteHot = 0xFFFF5A10;
	}

	// ------------------------------------------------------------------ las flechas
	override function buildMods()
	{
		var m:ArrowMods = mods;
		// A (128-448): vaiven y balanceo
		var s:Int = 160;
		m.ease(188, 200, 'drunk', 0.3, 'sineInOut');
		while (s < 440)
		{
			m.pulse(s, 'tipsy', 0.5, 8);
			m.pulse(s + 4, 'beat', 0.7, 4);
			s += 8;
		}
		m.ease(436, 448, 'drunk', 0, 'sineInOut');
		// 448-512: suspense (las flechas se abren) y golpe en el 512
		m.ease(496, 511, 'spread', 0.7, 'quadIn');
		m.set(512, 'spread', 0.7);
		m.ease(512, 522, 'spread', 0, 'backOut');
		m.ease(512, 516, 'spin', 360, 'cubeOut');
		m.set(517, 'spin', 0);
		// B (512-768): espiral que gira
		m.ease(516, 532, 'spiralX', 0.8, 'quartInOut');
		s = 532;
		var k:Int = 1;
		while (s < 756)
		{
			m.ease(s, s + 8, 'spiralXOffset', k * 1.0, 'sineInOut');
			if ((s - 532) % 16 == 0) m.pulse(s, 'bounce', 0.5, 6);
			s += 8;
			k++;
		}
		m.ease(756, 768, 'spiralX', 0, 'quartInOut');
		// 768-896: las filas van de un lado a otro, de dos en dos pulsos
		s = 768;
		var dir:Float = 1;
		while (s < 888)
		{
			m.ease(s, s + 4, 'x', dir * 60, 'quartOut');
			dir = -dir;
			s += 8;
		}
		m.ease(888, 896, 'x', 0, 'quartInOut');
		// dueto (896-1024): cambio de sitio con el rival y onda
		m.ease(890, 900, 'swap', 1, 'quartInOut');
		m.ease(896, 906, 'drunk', 0.4, 'sineInOut');
		m.ease(1014, 1026, 'swap', 0, 'quartInOut');
		m.ease(1014, 1026, 'drunk', 0, 'sineInOut');
		// 1024-1280: calma con un balanceo lento
		m.ease(1032, 1048, 'drunk', 0.35, 'sineInOut');
		m.ease(1032, 1048, 'tipsy', 0.25, 'sineInOut');
		m.ease(1262, 1278, 'drunk', 0, 'sineInOut');
		m.ease(1262, 1278, 'tipsy', 0, 'sineInOut');
		// C (1280-1472): espiral fuerte que se aprieta en el 1344
		m.set(1272, 'spiralXOffset', 0);
		m.ease(1274, 1290, 'spiralX', 1.0, 'quartInOut');
		s = 1290;
		k = 1;
		while (s < 1464)
		{
			m.ease(s, s + 8, 'spiralXOffset', k * 1.1, 'sineInOut');
			if (s == 1344) m.ease(1344, 1360, 'spiralXPeriod', 1.4, 'sineInOut');
			if ((s - 1290) % 16 == 0) m.pulse(s, 'bounce', 0.7, 6);
			s += 8;
			k++;
		}
		m.ease(1280, 1284, 'spin', 360, 'cubeOut');
		m.set(1285, 'spin', 0);
		m.ease(1464, 1472, 'spiralX', 0, 'quartInOut');
		m.ease(1464, 1472, 'spiralXPeriod', 0, 'quartInOut');
		// segundo dueto (1472-1536)
		m.ease(1466, 1476, 'swap', 1, 'quartInOut');
		m.ease(1530, 1540, 'swap', 0, 'quartInOut');
		// 1536-1600: vaiven
		m.ease(1540, 1552, 'tipsy', 0.5, 'sineInOut');
		m.ease(1592, 1600, 'tipsy', 0, 'sineInOut');
		// 1600-1728: un golpe en cada corte de zoom del chart
		for (hit in HITS)
			if (hit >= 1600)
			{
				m.pulse(hit, 'spread', 0.5, 4, 'quartOut');
				m.pulse(hit, 'beat', 1.0, 4, 'quartOut');
			}
		// 1728-1856: lento, onda suave
		m.ease(1730, 1746, 'drunk', 0.3, 'sineInOut');
		m.ease(1730, 1746, 'tipsy', 0.3, 'sineInOut');
		m.ease(1848, 1856, 'tipsy', 0, 'quartInOut');
		m.ease(1848, 1856, 'drunk', 0, 'quartInOut');
		// final (1856-2112): espiral, onda y saltos hasta el 2064, que se va apagando
		m.ease(1856, 1860, 'spin', 360, 'cubeOut');
		m.set(1861, 'spin', 0);
		m.set(1856, 'spiralXOffset', 0);
		m.ease(1860, 1876, 'spiralX', 1.0, 'quartInOut');
		m.ease(1860, 1876, 'drunk', 0.5, 'sineInOut');
		s = 1876;
		k = 1;
		while (s < 2056)
		{
			m.ease(s, s + 8, 'spiralXOffset', k * 1.2, 'sineInOut');
			if ((s - 1876) % 16 == 0) m.pulse(s, 'bounce', 0.7, 6);
			s += 8;
			k++;
		}
		m.ease(1984, 1988, 'spin', 360, 'cubeOut');
		m.set(1989, 'spin', 0);
		m.ease(2056, 2072, 'spiralX', 0, 'quartInOut');
		m.ease(2056, 2072, 'drunk', 0, 'quartInOut');
	}
}
