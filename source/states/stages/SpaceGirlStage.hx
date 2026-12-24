package states.stages;

import backend.ArrowMods;
import states.stages.DroneFxStage.FxPart;

/**
 * Space Girl (Funky Murder Night, W3; escenario 'fmn-murder-drones'): lo de FunkyMurderStage (camara de Codename, eventos del mod, barras de cine y el
 * blanco y negro del paso 2368) y, con DroneFxStage, efectos al nivel de Red Terror y modcharts de flechas al estilo de Mew4Mew (punto 14 de
 * PLAN_CORRECCIONES_W1_W3.md, respuesta P7; 22/12/2026). No son del mod. 240 BPM, unos 3200 pasos (62,5 ms): una parte A de verso, una calma larga (768-1344),
 * la subida (1344), dos partes fuertes (1512-1800 y 1832-2368), el momento en blanco y negro (2368-2408), una calma de salida y el final:
 *  - Camara: golpe de zoom cada 4 u 8 pasos, inclinacion, balanceo en orbita en las calmas, respiracion del zoom, cromatica y cortes de imagen en
 *    los compases fuertes y rayas de "velocidad de la luz" que salen del centro (en la camara entre el juego y el HUD) con mas fuerza cuanto mas fuerte suena.
 *  - Flechas (`buildMods`): onda y vaiven en el verso, espiral que gira en las dos partes fuertes, una ola suave al final, cambio de sitio con Uzi en el dueto del 1536 y los
 *    giros de las receptoras cada cuatro compases. En el blanco y negro, todo quieto y limpio. Con la carta morada, quietas.
 *
 * Ojo: nada de campos con valor inicial (create() se llama desde el constructor de BaseStage).
 */
@:access(states.PlayState)
class SpaceGirlStage extends DroneFxStage
{
	static final PARTS:Array<FxPart> = [
		{from: 0, pulse: 16, punch: 0.02, tilt: 0.4, sway: 10, breath: 0.015, chrom: 0, cut: 0, vig: 0.05},
		{from: 192, pulse: 8, punch: 0.025, tilt: 0.6, sway: 16, breath: 0.012, chrom: 0, cut: 0, vig: 0.1},
		{from: 512, pulse: 8, punch: 0.03, tilt: 0.8, sway: 22, breath: 0.01, chrom: 0.1, cut: 64, vig: 0.15},
		{from: 768, pulse: 32, punch: 0.012, tilt: 0.2, sway: 26, breath: 0.02, chrom: 0, cut: 0, vig: 0},
		{from: 1344, pulse: 16, punch: 0.02, tilt: 0.5, sway: 18, breath: 0.012, chrom: 0, cut: 0, vig: 0.1},
		{from: 1512, pulse: 4, punch: 0.035, tilt: 1.2, sway: 30, breath: 0.008, chrom: 0.2, cut: 16, vig: 0.25},
		{from: 1800, pulse: 8, punch: 0.02, tilt: 0.3, sway: 14, breath: 0.01, chrom: 0.1, cut: 0, vig: 0.15},
		{from: 1832, pulse: 4, punch: 0.04, tilt: 1.5, sway: 40, breath: 0.008, chrom: 0.3, cut: 8, vig: 0.3},
		{from: 2368, pulse: 0, punch: 0, tilt: 0, sway: 0, breath: 0, chrom: 0, cut: 0, vig: 0},
		{from: 2408, pulse: 32, punch: 0.012, tilt: 0.2, sway: 28, breath: 0.02, chrom: 0, cut: 0, vig: 0},
		{from: 2896, pulse: 0, punch: 0, tilt: 0, sway: 16, breath: 0.012, chrom: 0, cut: 0, vig: 0.05},
		{from: 3016, pulse: 0, punch: 0, tilt: 0, sway: 8, breath: 0.008, chrom: 0, cut: 0, vig: 0},
		{from: 3136, pulse: 0, punch: 0, tilt: 0, sway: 0, breath: 0, chrom: 0, cut: 0, vig: 0}
	];
	/** Los pasos de los cortes del chart: la entrada del blanco y negro (2368), su final (2408) y las barras (1800, 1824). El destello del final
		(2920) ya no lleva corte: el final es calmado (23/12/2026). */
	static final HITS:Array<Int> = [1800, 1824, 2368, 2408];

	override function create()
	{
		super.create();
		parts = PARTS;
		hits = HITS;
		vignetteCold = 0xFF0A0A24;
		vignetteHot = 0xFF6A5AFF;
		scanColor = 0xFFB0C0FF;
	}

	/** El blanco y negro del mod (paso 2368) pone su filtro en camGame y camHUD: tambien en la capa de la viñeta y las barras. */
	override function codenameEvent(name:String, params:Array<Dynamic>, strumTime:Float)
	{
		super.codenameEvent(name, params, strumTime);
		if (name == 'blackwhite' && grayscale != null && cinematicCam != null)
			setCameraShaders(cinematicCam, grayscaleOn ? [grayscale] : null);
	}

	// ------------------------------------------------------------------ las flechas
	override function buildMods()
	{
		var m:ArrowMods = mods;
		var s:Int;
		var k:Int;
		// verso (0-768): onda y vaiven, luego un golpe de lado en cada compas
		m.ease(64, 80, 'tipsy', 0.25, 'sineInOut');
		m.ease(188, 196, 'tipsy', 0, 'sineInOut');
		m.ease(192, 208, 'drunk', 0.3, 'sineInOut');
		s = 192;
		while (s < 504)
		{
			m.pulse(s, 'beat', 0.6, 8);
			s += 16;
		}
		m.ease(504, 512, 'drunk', 0, 'sineInOut');
		// segunda mitad del verso: espiral suave que gira
		m.ease(508, 524, 'spiralX', 0.6, 'quartInOut');
		m.ease(508, 524, 'tipsy', 0.3, 'sineInOut');
		s = 524;
		k = 1;
		while (s < 752)
		{
			m.ease(s, s + 16, 'spiralXOffset', k * 1.0, 'sineInOut');
			if ((s - 524) % 32 == 0) m.pulse(s, 'bounce', 0.5, 8);
			s += 16;
			k++;
		}
		m.ease(752, 768, 'spiralX', 0, 'quartInOut');
		m.ease(752, 768, 'tipsy', 0, 'quartInOut');
		// calma (768-1344): casi nada, un balanceo muy suave y, al final, una espiral ligera para las pocas notas
		m.ease(800, 832, 'drunk', 0.25, 'sineInOut');
		m.set(1100, 'spiralXOffset', 0);
		m.ease(1100, 1140, 'spiralX', 0.35, 'sineInOut');
		m.ease(1100, 1340, 'spiralXOffset', 4, 'linear');
		m.ease(1330, 1344, 'spiralX', 0, 'quartInOut');
		m.ease(1330, 1344, 'drunk', 0, 'quartInOut');
		// subida (1344-1512): un vaiven y un abrirse de las flechas cada dos compases
		s = 1344;
		while (s < 1504)
		{
			m.pulse(s, 'tipsy', 0.5, 12);
			if ((s - 1344) % 32 == 16) m.pulse(s, 'spread', 0.4, 12);
			s += 16;
		}
		// primera parte fuerte (1512-1800): espiral que gira, saltos y el dueto del 1536 (cambio de sitio)
		m.set(1508, 'spiralXOffset', 0);
		m.ease(1508, 1524, 'spiralX', 1.0, 'quartInOut');
		m.ease(1530, 1540, 'swap', 1, 'quartInOut');
		m.ease(1596, 1606, 'swap', 0, 'quartInOut');
		s = 1524;
		k = 1;
		while (s < 1792)
		{
			m.ease(s, s + 16, 'spiralXOffset', k * 1.3, 'sineInOut');
			if ((s - 1524) % 32 == 0) m.pulse(s, 'bounce', 0.7, 8);
			s += 16;
			k++;
		}
		m.ease(1512, 1516, 'spin', 360, 'cubeOut');
		m.set(1517, 'spin', 0);
		m.ease(1640, 1644, 'spin', -360, 'cubeOut');
		m.set(1645, 'spin', 0);
		m.ease(1784, 1800, 'spiralX', 0.3, 'quartInOut');
		// 1800-1832 (barras de cine): tranquilas
		// segunda parte fuerte (1832-2368): mas espiral, onda y vaiven
		m.ease(1824, 1840, 'spiralX', 1.0, 'quartInOut');
		m.ease(1832, 1848, 'drunk', 0.5, 'sineInOut');
		m.ease(1832, 1848, 'tipsy', 0.35, 'sineInOut');
		m.ease(1832, 1836, 'spin', 360, 'cubeOut');
		m.set(1837, 'spin', 0);
		m.set(1842, 'spiralXOffset', 0);
		s = 1848;
		k = 1;
		while (s < 2352)
		{
			m.ease(s, s + 16, 'spiralXOffset', k * 1.2, 'sineInOut');
			if ((s - 1848) % 32 == 0) m.pulse(s, 'bounce', 0.8, 8);
			if ((s - 1848) % 64 == 0 && s > 1848)
			{
				m.ease(s, s + 4, 'spin', ((s - 1848) / 64) % 2 == 0 ? 360 : -360, 'cubeOut');
				m.set(s + 5, 'spin', 0);
			}
			s += 16;
			k++;
		}
		// el momento en blanco y negro (2368-2408): todo quieto y limpio
		m.ease(2352, 2368, 'spiralX', 0, 'quartInOut');
		m.ease(2352, 2368, 'drunk', 0, 'quartInOut');
		m.ease(2352, 2368, 'tipsy', 0, 'quartInOut');
		// calma de salida (2408-2896)
		m.ease(2420, 2452, 'drunk', 0.3, 'sineInOut');
		// final (2896 en adelante; la ultima nota cae en 3:02 y la musica baja a la mitad): una ola lenta y suave que se apaga con la musica,
		// sin giros, saltos ni espiral (23/12/2026)
		m.ease(2880, 2912, 'drunk', 0.4, 'sineInOut');
		m.ease(2880, 2912, 'tipsy', 0.3, 'sineInOut');
		m.ease(2944, 3136, 'drunk', 0, 'sineInOut');
		m.ease(2944, 3136, 'tipsy', 0, 'sineInOut');
	}
}
