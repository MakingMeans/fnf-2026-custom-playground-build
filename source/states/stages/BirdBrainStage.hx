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
 *  - Las flechas bailan como en Sorry Missclick cuando la musica lo pide: cuatro saltos (uno por pulso) al final de cada cuatro compases del estribillo,
 *    y mas seguidos en los golpes fuertes (`danceBars`). Modificador `hop` de `ArrowMods`.
 *  - El hueco sin notas (pasos 1880-2348: 176-220 s, el tramo mas largo sin notas de la cancion; sin notas hasta que vuelve el estribillo): bailan las flechas fijas
 *    del jugador (las receptoras: saltos, giros, ondas y aperturas, mas o menos segun la energia de la musica) y la camara se mueve (zoom en cada pulso,
 *    balanceo del video y el HUD). Las notas no estan, asi que ahi no estorba nada.
 *  - Carta verde o bloque verde (`distractionsHidden`): sin ojos ni pajaros ni baile de flechas durante las notas. En el hueco, las receptoras y la camara
 *    siguen (no hay notas que estorben). Con la carta morada, las flechas quietas.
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

	var eyes:Array<TotEye>;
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
		// el hueco sin notas: baila todo, mas fuerte donde la musica es mas fuerte
		var s:Int = GAP_FROM;
		m.ease(1872, 1888, 'drunk', 1.5, 'sineInOut');
		m.ease(1872, 1888, 'tipsy', 1.8, 'sineInOut');
		m.ease(1960, 1976, 'drunk', 0.7, 'sineInOut');
		m.ease(1960, 1976, 'tipsy', 0.8, 'sineInOut');
		m.ease(2088, 2102, 'drunk', 1.7, 'sineInOut');
		m.ease(2088, 2102, 'tipsy', 2.0, 'sineInOut');
		m.ease(2332, 2347, 'drunk', 0, 'quartInOut');
		m.ease(2332, 2347, 'tipsy', 0, 'quartInOut');
		while (s < GAP_TO - 8)
		{
			var quiet:Bool = s >= 1968 && s < 2092;
			var power:Float = quiet ? 0.5 : 1;
			if (s % 8 == 0 && s != GAP_FROM) hop(m, s, (s / 8) % 2 == 0 ? 1 : -1, 2.2 * power, 4);
			if (!quiet && s % 16 == 0)
			{
				m.pulse(s, 'spread', 1.1, 10, 'quartOut');
				m.ease(s, s + 4, 'spin', ((s / 16) % 2 == 0 ? 360 : -360), 'cubeOut');
				m.set(s + 5, 'spin', 0);
			}
			if (s % 16 == 8) m.ease(s, s + 8, 'x', (((s - 8) / 16) % 2 == 0 ? 1 : -1) * 120 * power, 'quartOut');
			s += 4;
		}
		m.ease(2332, 2347, 'x', 0, 'quartInOut');
		dance(m, danceBars(true));
	}

	function dance(m:ArrowMods, bars:Array<Int>)
	{
		for (s in bars)
		{
			var count:Int = DROPS.contains(s) ? 8 : 4;
			for (i in 0...count)
				hop(m, s + i * (count == 8 ? 2 : 4), i % 2 == 0 ? 1 : -1, 1, count == 8 ? 2 : 4);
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
		if (mods != null) mods.update(elapsed);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (sway == null || play.paused) return;
		var hidden:Bool = play.distractionsHidden();
		var step:Float = Conductor.songPosition / Conductor.stepCrochet;
		var t:Float = Conductor.songPosition / 1000;
		var inGap:Bool = step >= GAP_FROM && step < GAP_TO;
		// el baile durante las notas es una distraccion; en el hueco no hay notas y se queda
		mods.disabled.set('hop', hidden && !inGap);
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
			camHUD.angle = gapAmount * (5.5 * Math.sin(t * 0.9 + 1));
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
