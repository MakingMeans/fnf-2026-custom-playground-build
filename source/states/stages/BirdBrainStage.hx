package states.stages;

import backend.ArrowMods;
import states.stages.objects.CamSway;
import states.stages.objects.TotEye;

/**
 * Bird Brain (pack Vocaloid V10, W3; 22/12/2026): el escenario de video de las 43 canciones (VocaloidVideoStage) con las distracciones del punto 16 de
 * PLAN_CORRECCIONES_W1_W3.md (respuesta P8; el mod no tiene nada de esto). Es una subclase solo de esta cancion: las otras 42 no cambian. 160 BPM, 2714 pasos
 * (93,75 ms), y la musica sale de una frase tranquila (0-448) a un estribillo fuerte (448-1504), una pausa (1520), una parte media (1536-1680), el tramo mas
 * fuerte (1680-1950), un pasillo tranquilo y una vuelta del estribillo (2096-2700). Los tiempos de abajo estan medidos sobre su musica (energia por compas).
 *  - Los ojos de Trick or Trouble (`TotEye`, el mismo dibujo y animaciones que en TrickOrTroubleStage), pegados a los lados de la pantalla (nunca sobre las
 *    flechas), que se abren en los golpes fuertes y se cierran en las pausas (`EYES`).
 *  - Pajaros de la hoja de animaciones de SMW (`birdbrain/birds`, `tools/build_birdbrain_birds.py`): bandadas que cruzan la pantalla por detras de las notas
 *    y, de tarde en tarde, otras que cruzan por delante (`FLOCKS`).
 *  - Las flechas del jugador se mueven un poco toda la cancion (`updateArrows`, 23/12/2026) y bailan como en Sorry Missclick cuando la musica lo
 *    pide: cuatro saltos (uno por pulso) al final de cada cuatro compases del estribillo, y mas seguidos en los golpes fuertes (`danceBars`,
 *    modificador `hop` de `ArrowMods`). Ademas: un salto de una flecha por cada nota del silbido (`WHISTLE`, la flecha segun lo agudo), un temblor
 *    que crece mientras Teto grita (157,5 a 180 s) y quietas en seco en los cortes de la musica (`SILENCES`).
 *  - El hueco sin notas (pasos 1880-2348: 176-220 s, el tramo mas largo sin notas de la cancion; sin notas hasta que vuelve el estribillo): bailan las flechas fijas
 *    del jugador (las receptoras: saltos, giros, ondas y aperturas, mas o menos segun la energia de la musica) y la camara se mueve (zoom en cada pulso,
 *    balanceo del video y el HUD). Las notas no estan, asi que ahi no estorba nada.
 *  - Carta verde o bloque verde (`distractionsHidden`): sin ojos ni pajaros. Con la carta morada, las flechas quietas.
 *
 * Ojo: nada de campos con valor inicial (create() se llama desde el constructor de BaseStage).
 */
@:access(states.PlayState)
class BirdBrainStage extends VocaloidVideoStage
{
	static inline final GAP_FROM:Int = 1880;
	static inline final GAP_TO:Int = 2348;
	/** Pasos de los golpes fuertes de la musica (suben el volumen de golpe): el estribillo, el tramo mas fuerte y la vuelta. */
	static final DROPS:Array<Int> = [448, 1680, 2096, 2352];
	/** [paso, accion, ojos]: abren y cierran segun la energia de la musica (pausa en el 1520, pasillo tranquilo 1968-2090). */
	static final EYES:Array<Dynamic> = [
		[448, 'open', [0, 1]], [640, 'open', [2, 3]], [896, 'open', [4, 5]], [1152, 'open', [6]], [1504, 'close', [0, 1, 2, 3, 4, 5, 6]],
		[1680, 'open', [0, 1, 2, 3, 4, 5, 6]], [1960, 'close', [0, 1, 2, 3, 4, 5, 6]], [2096, 'open', [0, 1, 2, 3, 4, 5, 6]],
		[2704, 'close', [0, 1, 2, 3, 4, 5, 6]]
	];
	/** [x, y, escala] de cada ojo (camara del HUD, 1280x720): los lados, fuera de las flechas (que van de x 416 a 864 con el midscroll). */
	static final EYE_SPOTS:Array<Array<Float>> = [[-40, 30, 0.4], [1110, 50, 0.36], [-70, 300, 0.46], [1090, 320, 0.4], [20, 520, 0.32], [1130, 540, 0.32],
		[240, 10, 0.26]];
	static final BIRD_COLORS:Array<String> = ['green', 'red', 'blue', 'yellow'];
	/** Aparecen bandadas (por detras de las notas) cada dos compases en el estribillo, cada compas en el tramo fuerte y en el hueco. */
	static inline final POOL_BACK:Int = 30;
	static inline final POOL_FRONT:Int = 10;

	/** [paso, carril] de cada nota del silbido (medido en su audio: el carril, segun lo agudo que es): un salto de esa flecha. */
	static final WHISTLE:Array<Array<Int>> = [
		[1967, 1], [1971, 3], [1976, 2], [1978, 2], [1982, 2], [1986, 0], [1988, 3], [1990, 3], [1992, 3], [1996, 2], [1998, 1], [2002, 2], [2006, 1],
		[2010, 2], [2014, 1], [2017, 0], [2022, 0], [2026, 0], [2028, 0], [2030, 3], [2032, 3], [2040, 3], [2044, 3], [2051, 0], [2054, 3], [2058, 3],
		[2060, 1], [2066, 2], [2068, 2], [2070, 1], [2072, 2], [2077, 2], [2083, 1], [2087, 0], [2089, 0], [2091, 0],
		[2202, 2], [2207, 0], [2210, 1], [2217, 2], [2220, 1], [2223, 0], [2226, 1], [2233, 0], [2236, 2], [2239, 3], [2242, 3], [2244, 2], [2249, 2],
		[2253, 0], [2257, 2], [2261, 1], [2264, 1], [2269, 1], [2272, 0], [2275, 1], [2279, 1], [2286, 0], [2288, 1], [2292, 1], [2295, 1], [2299, 1],
		[2304, 1], [2307, 2], [2312, 3], [2316, 3], [2320, 2], [2323, 0], [2338, 1], [2341, 1], [2345, 2], [2348, 2], [2350, 0]
	];
	/** Cuanto dura y sube el salto de una nota del silbido (s y px). */
	static inline final JUMP_TIME:Float = 0.24;
	static inline final JUMP_HEIGHT:Float = 48;
	/** Cortes de la musica [inicio, fin] en segundos (medidos): las flechas se paran en seco. */
	static final SILENCES:Array<Array<Float>> = [
		[65.1, 65.62], [68.1, 68.62], [71.1, 72.38], [132.65, 133.15], [135.65, 135.97], [138.65, 138.95], [141.65, 143.35], [219.7, 220.05],
		[243.7, 244.2], [246.7, 247.03], [249.7, 250]
	];
	/** Teto grita, herida (2:38 a 2:57): las flechas tiemblan cada vez mas, con el maximo desde SHAKE_PEAK, y paran a los 3:00. */
	static inline final SHAKE_FROM:Float = 157.5;
	static inline final SHAKE_PEAK:Float = 172;
	static inline final SHAKE_HOLD:Float = 177;
	static inline final SHAKE_END:Float = 180;
	static inline final SHAKE_MAX:Float = 16;
	/** El baile de las flechas en el hueco empieza cuando para el temblor (paso 1920 = 180 s). */
	static inline final DANCE_FROM:Int = 1920;

	var eyes:Array<TotEye>;
	/** Reloj del vaiven ligero de toda la cancion: no avanza en los cortes, asi que al volver sigue por donde iba. */
	var idleClock:Float;
	var eyeEvent:Int;
	var birds:Array<Bird>;
	var mods:ArrowMods;
	var sway:CamSway;
	var gapAmount:Float;
	var kick:Float;
	var lastDropSeen:Int;

	override function create()
	{
		super.create();
		eyes = [];
		birds = [];
		eyeEvent = 0;
		gapAmount = 0;
		idleClock = 0;
		kick = 0;
		lastDropSeen = -1;
	}

	override function createPost()
	{
		super.createPost();
		sway = new CamSway();
		for (spot in EYE_SPOTS)
		{
			var eye:TotEye = new TotEye('trick-or-trouble/hud/dumped_eye', spot[0], spot[1], spot[2], camHUD);
			eye.visible = false;
			play.add(eye);
			eyes.push(eye);
		}
		for (i in 0...POOL_BACK + POOL_FRONT) birds.push(makeBird(i >= POOL_BACK));
		mods = new ArrowMods(play);
		mods.start(false);
		buildMods();
	}

	// ------------------------------------------------------------------ pajaros
	function makeBird(front:Bool):Bird
	{
		var spr:FlxSprite = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas('birdbrain/birds');
		for (color in BIRD_COLORS) spr.animation.addByIndices(color, color, [0, 1, 2, 1], '', 10, true);
		spr.antialiasing = false;
		spr.scrollFactor.set();
		spr.exists = false;
		if (front)
		{
			spr.cameras = [camHUD];
			play.add(spr);
		}
		else
		{
			spr.cameras = [camGame];
			add(spr);
		}
		return {spr: spr, front: front, vx: 0, y: 0, bob: 0, freq: 0, phase: 0, t: 0, x: 0};
	}

	/** Una bandada de `count` pajaros que cruza la pantalla desde un lado (por delante del HUD o por detras). */
	function flock(count:Int, front:Bool, fromLeft:Bool)
	{
		var color:String = BIRD_COLORS[FlxG.random.int(0, BIRD_COLORS.length - 1)];
		var baseY:Float = front ? FlxG.random.float(120, 560) : FlxG.random.float(40, 640);
		var speed:Float = front ? FlxG.random.float(600, 760) : FlxG.random.float(320, 470);
		var made:Int = 0;
		for (bird in birds)
		{
			if (made >= count) break;
			if (bird.front != front || bird.spr.exists) continue;
			var spr:FlxSprite = bird.spr;
			var scale:Float = front ? 6 : FlxG.random.float(4, 6);
			spr.scale.set(scale, scale);
			spr.updateHitbox();
			spr.animation.play(color, true);
			spr.flipX = fromLeft; // en la hoja miran a la izquierda
			spr.alpha = front ? 0.95 : 0.85;
			bird.vx = (fromLeft ? 1 : -1) * speed * FlxG.random.float(0.92, 1.08);
			bird.x = (fromLeft ? -60 - made * 62 : FlxG.width + 20 + made * 62) + FlxG.random.float(-14, 14);
			bird.y = baseY + (made % 3 - 1) * 46 + FlxG.random.float(-20, 20);
			bird.bob = FlxG.random.float(14, 34);
			bird.freq = FlxG.random.float(3, 5);
			bird.phase = FlxG.random.float(0, 6.28);
			bird.t = 0;
			spr.animation.curAnim.frameRate = FlxG.random.int(8, 12);
			spr.exists = true;
			spr.visible = true;
			made++;
		}
	}

	function updateBirds(elapsed:Float, hidden:Bool)
	{
		for (bird in birds)
		{
			var spr:FlxSprite = bird.spr;
			if (!spr.exists) continue;
			bird.t += elapsed;
			bird.x += bird.vx * elapsed;
			spr.x = bird.x;
			spr.y = bird.y + bird.bob * Math.sin(bird.t * bird.freq + bird.phase);
			spr.visible = !hidden;
			if (bird.x < -200 || bird.x > FlxG.width + 200) spr.exists = false;
		}
	}

	// ------------------------------------------------------------------ las flechas
	function buildMods()
	{
		var m:ArrowMods = mods;
		// el baile "cuando la musica lo pide": cuatro saltos, uno por pulso, y los golpes fuertes con mas (la tabla va en orden de pasos)
		dance(m, danceBars(false));
		// el hueco sin notas: baila todo, mas fuerte donde la musica es mas fuerte. En los dos silbidos, casi nada: ahi saltan las flechas
		// una a una con cada nota (`updateArrows`)
		var s:Int = DANCE_FROM;
		m.ease(1920, 1932, 'drunk', 1.5, 'sineInOut');
		m.ease(1920, 1932, 'tipsy', 1.8, 'sineInOut');
		m.ease(1952, 1964, 'drunk', 0, 'sineInOut');
		m.ease(1952, 1964, 'tipsy', 0, 'sineInOut');
		m.ease(2094, 2104, 'drunk', 1.7, 'sineInOut');
		m.ease(2094, 2104, 'tipsy', 2.0, 'sineInOut');
		m.ease(2190, 2200, 'drunk', 0, 'sineInOut');
		m.ease(2190, 2200, 'tipsy', 0, 'sineInOut');
		while (s < GAP_TO - 8)
		{
			if (s >= 1952 && s < 2096 || s >= 2192)
			{
				s += 4;
				continue;
			}
			if (s % 8 == 0) hop(m, s, (s / 8) % 2 == 0 ? 1 : -1, 2.2, 4);
			if (s % 16 == 0)
			{
				m.pulse(s, 'spread', 1.1, 10, 'quartOut');
				m.ease(s, s + 4, 'spin', ((s / 16) % 2 == 0 ? 360 : -360), 'cubeOut');
				m.set(s + 5, 'spin', 0);
			}
			if (s % 16 == 8 && s < 1944 || s % 16 == 8 && s >= 2096 && s < 2180) m.ease(s, s + 8, 'x', (((s - 8) / 16) % 2 == 0 ? 1 : -1) * 120, 'quartOut');
			if (s == 1948 || s == 2184) m.ease(s, s + 8, 'x', 0, 'quartInOut');
			s += 4;
		}
		dance(m, danceBars(true));
	}

	function dance(m:ArrowMods, bars:Array<Int>)
	{
		for (s in bars)
		{
			var count:Int = DROPS.contains(s) ? 8 : 4;
			for (i in 0...count)
				hop(m, s + i * (count == 8 ? 2 : 4), i % 2 == 0 ? 1 : -1, 0.6, count == 8 ? 2 : 4);
		}
	}

	/** Un salto de las cuatro flechas: sube en la mitad del tiempo y baja en el resto. */
	function hop(m:ArrowMods, at:Int, dir:Float, size:Float, len:Int)
	{
		m.set(at, 'hopDir', dir);
		m.set(at, 'hopSize', size);
		m.ease(at, at + len / 2, 'hop', 1, 'sineOut');
		m.ease(at + len / 2, at + len, 'hop', 0, 'sineIn');
	}

	/** Pasos donde empiezan los bailes con notas: al final de cada cuatro compases del estribillo, cada dos en el tramo fuerte y en la vuelta. */
	static function danceBars(late:Bool):Array<Int>
	{
		var bars:Array<Int> = [];
		var s:Int;
		if (!late)
		{
			bars.push(448);
			s = 448 + 48;
			while (s < 1500)
			{
				bars.push(s);
				s += 64;
			}
			bars.push(1680);
			s = 1712;
			while (s < 1872)
			{
				bars.push(s);
				s += 32;
			}
			return bars;
		}
		bars.push(2352);
		s = 2352 + 48;
		while (s < 2690)
		{
			bars.push(s);
			s += 64;
		}
		return bars;
	}

	// ------------------------------------------------------------------ por pasos
	override function stepHit()
	{
		super.stepHit();
		if (birds == null) return;
		var hidden:Bool = play.distractionsHidden();
		var inGap:Bool = curStep >= GAP_FROM && curStep < GAP_TO;
		// los ojos
		while (eyeEvent < EYES.length && EYES[eyeEvent][0] <= curStep)
		{
			var e:Array<Dynamic> = EYES[eyeEvent];
			var late:Bool = curStep - (e[0] : Int) > 8; // un salto a mitad de cancion: el estado final, sin animacion
			for (i in (e[2] : Array<Int>))
			{
				if (e[1] == 'open') eyes[i].animation.play(late ? 'look' : 'open', true);
				else eyes[i].animation.play(late ? 'idle' : 'close', true);
			}
			eyeEvent++;
		}
		// los pajaros
		if (hidden || curStep < 448) return;
		var quiet:Bool = curStep >= 1504 && curStep < 1680 || curStep >= 1960 && curStep < 2096 || curStep >= 2704;
		if (quiet) return;
		var bar:Int = Std.int(curStep / 16);
		if (curStep % 16 != 0) return;
		var strong:Bool = curStep >= 1680 && curStep < 1950 || inGap;
		if (strong || bar % 2 == 0)
		{
			flock(strong ? 8 : 6, false, bar % 4 < 2);
			// por delante de las notas: una cada ocho compases con notas y mas seguidas donde no hay notas
			if (inGap ? bar % 4 == 0 : bar % 8 == 4) flock(inGap ? 7 : 5, true, bar % 8 < 4);
		}
		if (DROPS.contains(curStep)) flock(9, false, true);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		updateArrows(elapsed);
	}

	function silent(t:Float):Bool
	{
		for (cut in SILENCES) if (t >= cut[0] && t < cut[1]) return true;
		return false;
	}

	/**
	 * Las flechas del jugador: la tabla de `ArrowMods` (saltos al pulso y el baile del hueco) y, encima, el vaiven ligero de toda la cancion, los
	 * saltos del silbido y el temblor. En un corte de la musica no se toca nada: se quedan en seco donde esten. Con la morada, `ArrowMods` no las
	 * mueve (`strength` 0) y aqui tampoco.
	 */
	function updateArrows(elapsed:Float)
	{
		if (mods == null || play.paused) return;
		var t:Float = Conductor.songPosition / 1000;
		if (silent(t)) return;
		mods.update(elapsed);
		if (mods.strength <= 0) return;
		idleClock += elapsed;
		var shake:Float = 0;
		if (t >= SHAKE_FROM && t < SHAKE_END)
		{
			var grow:Float = FlxMath.bound((t - SHAKE_FROM) / (SHAKE_PEAK - SHAKE_FROM), 0, 1);
			shake = (2 + (SHAKE_MAX - 2) * grow * grow) * FlxMath.bound((SHAKE_END - t) / (SHAKE_END - SHAKE_HOLD), 0, 1);
		}
		var down:Float = ClientPrefs.data.downScroll ? -1 : 1;
		var step:Float = Conductor.stepCrochet / 1000;
		for (i => strum in play.playerStrums.members)
		{
			if (strum == null) continue;
			var dx:Float = 9 * Math.sin(idleClock * 2.1 + i * 1.1);
			var dy:Float = 7 * Math.cos(idleClock * 1.7 + i * 1.7);
			for (note in WHISTLE)
				if (note[1] == i % 4)
				{
					var since:Float = t - note[0] * step;
					if (since >= 0 && since < JUMP_TIME) dy -= JUMP_HEIGHT * down * Math.sin(since / JUMP_TIME * Math.PI);
				}
			if (shake > 0)
			{
				dx += FlxG.random.float(-shake, shake);
				dy += FlxG.random.float(-shake, shake) * 0.7;
			}
			strum.x += dx * mods.strength;
			strum.y += dy * mods.strength;
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (sway == null || play.paused) return;
		var hidden:Bool = play.distractionsHidden();
		var step:Float = Conductor.songPosition / Conductor.stepCrochet;
		var t:Float = Conductor.songPosition / 1000;
		var inGap:Bool = step >= GAP_FROM && step < GAP_TO;
		for (eye in eyes) eye.visible = !hidden;
		updateBirds(elapsed, hidden);

		// la camara en el hueco: zoom en cada pulso, el video y el HUD se balancean (si no hay camara que mover, el video no deja ver bordes: el zoom lo cubre)
		var goal:Float = inGap && ClientPrefs.data.camZooms ? (step > 1968 && step < 2092 ? 0.5 : 1) : 0;
		gapAmount += (goal - gapAmount) * Math.min(1, elapsed * 2.2);
		if (gapAmount > 0.01 || camGame.angle != 0)
		{
			var beat:Float = step / 4;
			kick = Math.pow(1 - (beat - Math.floor(beat)), 3);
			camGame.angle = gapAmount * (2.8 * Math.sin(t * 1.3) + kick * Math.sin(Math.floor(beat) * 1.7) * 0.9);
			// el HUD lleva las flechas: con la morada no se inclina
			camHUD.angle = mods.strength <= 0 ? 0 : gapAmount * (5.5 * Math.sin(t * 0.9 + 1));
			sway.zoom = gapAmount * (0.1 + 0.035 * kick);
			sway.applyZoom(play);
		}
		else
		{
			camGame.angle = 0;
			camHUD.angle = 0;
			sway.zoom = 0;
			sway.applyZoom(play);
		}
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (Std.isOfType(SubState, substates.GameOverSubstate))
		{
			camGame.angle = 0;
			camHUD.angle = 0;
		}
	}

	override function destroy()
	{
		if (mods != null) mods.stop();
		super.destroy();
	}
}

typedef Bird =
{
	var spr:FlxSprite;
	var front:Bool;
	var vx:Float;
	var x:Float;
	var y:Float;
	var bob:Float;
	var freq:Float;
	var phase:Float;
	var t:Float;
}
