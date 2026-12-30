package states.stages;

import flixel.addons.display.FlxBackdrop;
import flixel.addons.effects.FlxTrail;
import flixel.group.FlxSpriteGroup.FlxTypedSpriteGroup;
import flixel.util.FlxAxes;
import objects.Character;
import objects.Note;
import openfl.display.BlendMode;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import shaders.RainShader;
import states.stages.objects.BorderFlames;
import states.stages.objects.CinemaBars;
import states.stages.objects.GhostNotes;

/**
 * Mid-Fight Masses: Repented (V-Slice, API 0.6.3, de st4rcannon y GENZU): Casanova, Parish, Worship, Zavodila y Gospel
 * (tools/ports/mid_fight_masses.py, 18/12/2026). Lo comun de V-Slice (props, camara, eventos) lo hace VSliceStage;
 * aqui, lo de los scripts del mod (sin dialogos ni escenas de modo historia):
 *  - stages/theNothingWorld.hxc y songs/casanova.hxc: fondo blanco, y al empezar (pulsos -1 y 0 de la cuenta atras)
 *    Selever hace "EYP", la camara se acerca a el (zoom 1,3) y gira el pentagrama, que se va al empezar la cancion.
 *    characters/selever.hxc: estela (FunkTrail de 12) y su "idle" se reinicia en cada pulso si no canta.
 *  - stages/church.hxc (Parish): 500 petalos de sakura que cruzan con el viento (uno al azar, 1 de cada 10 pasos).
 *  - stages/churchRainy.hxc (Worship) y churchStormy.hxc (Zavodila): lluvia en la camara (RuntimeRainShader; Worship
 *    de 0 a 0,24 a lo largo de la cancion, Zavodila de 1 a 0,5), seis capas de niebla que suben y bajan, filtro de
 *    color en los personajes (AdjustColor: tono -15 y saturacion -5; en la tormenta, -11 y -25) y, con la lluvia,
 *    900 petalos. Sin shaders (la opcion "disableShaders" del mod), sin lluvia, ni petalos, ni niebla (en la
 *    tormenta queda la primera capa, como en el mod).
 *  - stages/churchDeath.hxc (Gospel): borde rojo en los tres personajes (DropShadowShader: 45 grados en BF y GF, 135
 *    y umbral 0,3 en el rival; color #FF4040 y AdjustColor -45 de brillo y 15 de saturacion).
 *    De la casa (W4): llamas en los bordes que suben cuando baja la vida (BorderFlames; con la carta verde, no).
 *  - De la casa (29/12/2026, pedido por el): en los momentos de calma de Worship, Zavodila y Gospel, barras negras y colores apagados (CINEMA).
 *  - characters/ruv.hxc: la camara tiembla con cada nota de Ruv. characters/sarvente-demon.hxc: cada nota suya
 *    quita 0,018 de vida (si hay mas de 0,1) y flota arriba y abajo (y = -1000 + sin(t) * 100).
 */
@:access(states.PlayState)
class MFMStage extends VSliceStage
{
	var kind:String;
	var shadersOn:Bool;

	// ---- petalos (church, churchRainy)
	var petals:FlxTypedSpriteGroup<FlxSprite>;
	var petalsMoving:Array<Int>;
	var maxPetals:Int;
	var wind:Float;
	var petalRange:Array<Int>;
	var petalTravel:Float;

	// ---- niebla y lluvia (churchRainy, churchStormy)
	var mists:Array<FlxBackdrop>;
	var mistTimer:Float;
	var rain:RainShader;
	var rainStart:Float;
	var rainEnd:Float;

	// ---- borde rojo (churchDeath)
	var rimChars:Array<Character>;
	var rimShaders:Array<ErrorHandledRuntimeShader>;

	/** Zavodila (30/12/2026, el usuario): los dos efectos de Crucify (DDTOStage), una nota de cada tres se borra a mitad de camino y pulsar sin nota quita. */
	static inline final EMPTY_PRESS:Float = 0.05;
	var ghosts:GhostNotes;

	/** Gospel (W4, 23/12/2026): llamas en los bordes, mas altas cuanta menos vida. */
	var flames:BorderFlames;

	/**
	 * Barras negras y gris (CinemaBars), en pulsos: cuando entran y cuando se van. Son las partes en que la musica baja y la camara va despacio:
	 *  - Worship (116): Sarvente se cansa mientras la camara se acerca; la vuelta tranquila del principio; y el final.
	 *  - Zavodila (132): el puente, el silencio de antes del golpe (dos compases) y el ultimo tramo, que se va cerrando.
	 *  - Gospel (141): la calma de la mitad, que se abre con el golpe, y el final a solas con las voces.
	 */
	static final CINEMA:Map<String, Array<Array<Float>>> = [
		'worship' => [[66, 82], [130, 146], [186, 194]],
		'zavodila' => [[96, 128], [224, 231], [256, 287]],
		'gospel' => [[160, 191], [288, 319]]
	];
	var cinema:CinemaBars;

	var pentagram:FlxSprite;
	/** y del demonio al crearlo, antes de que su script lo mueva: en V-Slice su punto de camara no se mueve con el. */
	var demonStartY:Null<Float>;

	static inline var PETAL_SPREAD_MULT:Float = 1.5;

	override function create()
	{
		super.create();
		kind = switch (PlayState.curStage)
		{
			case 'mfm-void': 'void';
			case 'mfm-church-rainy': 'rainy';
			case 'mfm-church-stormy': 'stormy';
			case 'mfm-church-death': 'death';
			default: 'church';
		}
		shadersOn = ClientPrefs.data.shaders;
		petalsMoving = [];
		mists = [];
		mistTimer = 0;
		rimChars = [];
		rimShaders = [];
		rainStart = rainEnd = 0;

		switch (kind)
		{
			case 'void':
				// buildStage: un cuadrado blanco de 4000 x 4000 detras de todo
				var white = new FlxSprite(-2000, -2000).makeGraphic(1, 1, FlxColor.WHITE);
				white.scale.set(4000, 4000);
				white.updateHitbox();
				addZ(white, 0);
				pentagram = props.get('seleverPentagram');
				if (pentagram != null) pentagram.alpha = 0;
			case 'church':
				makePetals(500, 0.5, [-600, -400, -650, -150], 4000);
			case 'rainy':
				if (shadersOn)
				{
					makePetals(900, 0.6, [-100, 200, -150, 450], 3500);
					makeMists(true);
				}
			case 'stormy':
				makeMists(shadersOn);
		}

		if (shadersOn && (kind == 'rainy' || kind == 'stormy'))
		{
			switch (songName)
			{
				case 'worship':
					rainStart = 0;
					rainEnd = 0.24;
				case 'zavodila':
					rainStart = 1;
					rainEnd = 0.5;
			}
			rain = new RainShader();
			rain.scale = FlxG.height / 200; // el valor del mod: "para que la lluvia se vea bien"
			rain.intensity = rainStart;
		}
	}

	function addZ(obj:flixel.FlxBasic, z:Float)
	{
		add(obj);
		propZ.set(obj, z);
	}

	/** buildStage de church/churchRainy: el grupo en (-3000, -1500) con zIndex 650; cada petalo, una de las 6 hojas. */
	function makePetals(count:Int, windIntensity:Float, range:Array<Int>, travel:Float)
	{
		maxPetals = count;
		wind = windIntensity;
		petalRange = range;
		petalTravel = travel;
		petals = new FlxTypedSpriteGroup<FlxSprite>(-3000, -1500, count);
		var frames = Paths.getSparrowAtlas('mfm/petals');
		for (i in 0...count)
		{
			var petal = new FlxSprite();
			petal.frames = frames;
			petal.antialiasing = ClientPrefs.data.antialiasing;
			// el mod usa el prefijo (i + 1) % 6 + '0': con "00" no hay animacion y se queda el primer fotograma
			// (sin pedirla: en la debug, el aviso abria la consola encima de la cancion)
			if ((i + 1) % 6 > 0)
			{
				petal.animation.addByPrefix('idle', ((i + 1) % 6) + '0', 24, true);
				petal.animation.play('idle', true);
			}
			petals.add(petal);
		}
		addZ(petals, 650);
	}

	/** Las seis capas de niebla (FlxBackdrop en X, mezcla ADD, color #5C5C5C). Sin shaders, solo la primera. */
	function makeMists(all:Bool)
	{
		// imagen, scroll, zIndex, alpha, velocidad, escala
		var data:Array<Array<Dynamic>> = [
			['mistMid', 1.2, 1000, 0.6, 172, 1.0],
			['mistMid', 1.1, 1000, 0.6, 150, 1.0],
			['mistBack', 1.2, 1001, 0.8, -80, 1.0],
			['mistMid', 0.95, 99, 0.5, -50, 0.8],
			['mistBack', 0.8, 88, 1.0, 40, 0.7],
			['mistMid', 0.5, 39, 1.0, 20, 1.1]
		];
		for (i in 0...(all ? data.length : 1))
		{
			var d = data[i];
			var mist = new FlxBackdrop(Paths.image('mfm/' + d[0]), FlxAxes.X);
			mist.setPosition(-650, -200);
			mist.scrollFactor.set(d[1], d[1]);
			mist.blend = BlendMode.ADD;
			mist.color = 0xFF5C5C5C;
			mist.alpha = d[3];
			mist.velocity.x = d[4];
			if (d[5] != 1) mist.scale.set(d[5], d[5]);
			mist.antialiasing = ClientPrefs.data.antialiasing;
			mists.push(mist);
			addZ(mist, d[2]);
		}
	}

	override function createPost()
	{
		if (kind == 'void' && dad != null && dad.curCharacter == 'mfm-selever')
		{
			// characters/selever.hxc: FunkTrail(selever, null, 12, 24, 0.2, 0.029), blanca (sin tinte), zIndex 99.
			// El retraso (24) es en fotogramas y V-Slice va a 60: con mas FPS se escala para que la estela sea la misma.
			var trail = new FlxTrail(dad, null, 12, Math.round(24 * FlxG.updateFramerate / 60), 0.2, 0.029);
			addZ(trail, 99);
		}
		if (kind == 'death' && dad != null && dad.curCharacter == 'mfm-sarvente-demon') demonStartY = dad.y;
		super.createPost();

		if (rain != null)
		{
			var filters:Array<openfl.filters.BitmapFilter> = camGame.filters != null ? camGame.filters : [];
			filters.push(new ShaderFilter(rain));
			camGame.filters = filters;
		}
		if (shadersOn && (kind == 'rainy' || kind == 'stormy'))
		{
			var sh = adjustColor(0, kind == 'rainy' ? -15 : -11, 0, kind == 'rainy' ? -5 : -25);
			if (sh != null) for (c in [boyfriend, gf, dad]) if (c != null) c.shader = sh;
		}
		if (shadersOn && kind == 'death')
		{
			addRim(boyfriend, 45, 0.1);
			addRim(gf, 45, 0.1);
			addRim(dad, 135, 0.3);
		}
		if (songName == 'gospel') flames = new BorderFlames(play);
		if (songName == 'zavodila') ghosts = new GhostNotes(play, 3, note -> note.badNote || note.blockColor.length > 0);
		if (CINEMA.exists(songName)) cinema = new CinemaBars(play, CINEMA.get(songName), cam -> insertCamera(cam, camGame));
	}

	/** El punto de camara de V-Slice (cameraFocusPoint) se calcula al colocar el personaje: el demonio flota y su camara no. */
	override function charFocus(which:Int, out:FlxPoint):Bool
	{
		var ok = super.charFocus(which, out);
		if (ok && which == 1 && demonStartY != null && dad != null)
		{
			var startY:Float = demonStartY;
			out.y -= dad.y - startY;
		}
		return ok;
	}

	function adjustColor(brightness:Float, hue:Float, contrast:Float, saturation:Float):ErrorHandledRuntimeShader
	{
		var sh = play.createRuntimeShader('woc-adjustColor');
		if (sh == null) return null;
		sh.setFloat('brightness', brightness);
		sh.setFloat('hue', hue);
		sh.setFloat('contrast', contrast);
		sh.setFloat('saturation', saturation);
		return sh;
	}

	/** DropShadowShader de V-Slice (endless-us-DropShadowShader.frag es el mismo): distancia 15, fuerza 1, AA 2. */
	function addRim(char:Character, angle:Float, threshold:Float)
	{
		if (char == null) return;
		var s = play.createRuntimeShader('endless-us-DropShadowShader');
		if (s == null) return;
		for (uniform => value in ['ang' => angle * Math.PI / 180, 'dist' => 15.0, 'str' => 1.0, 'thr' => threshold,
			'AA_STAGES' => 2.0, 'angOffset' => 0.0, 'thr2' => 0.0, 'hue' => 0.0, 'saturation' => 15.0, 'brightness' => -45.0,
			'contrast' => 0.0])
			s.setFloat(uniform, value);
		s.setFloatArray('dropColor', [1, 0x40 / 255, 0x40 / 255]);
		s.setBool('useMask', false);
		char.shader = s;
		rimChars.push(char);
		rimShaders.push(s);
		updateRim(char, s);
	}

	/** updateFrameInfo: los bordes del fotograma en el atlas y su giro (el mod lo hace en animation.callback). */
	function updateRim(char:Character, s:ErrorHandledRuntimeShader)
	{
		if (char.frame == null) return;
		var uv = char.frame.uv;
		s.setFloatArray('uFrameBounds', [uv.x, uv.y, uv.width, uv.height]);
		s.setFloat('angOffset', char.frame.angle * Math.PI / 180);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (flames != null) flames.update(elapsed);
		if (ghosts != null) ghosts.update(elapsed);
		if (cinema != null) cinema.update();
		if (mists.length > 1)
		{
			mistTimer += elapsed;
			var base:Array<Float> = [-660, -500, -540, -230, -170, -80];
			var speed:Array<Float> = [0.35, 0.3, 0.4, 0.3, 0.35, 0.08];
			var amp:Array<Float> = [70, 80, 60, 70, 50, 100];
			for (i in 0...mists.length) mists[i].y = base[i] + Math.sin(mistTimer * speed[i]) * amp[i];
		}
		if (rain != null)
		{
			var music = FlxG.sound.music;
			rain.intensity = (music != null && music.length > 0) ? FlxMath.remapToRange(Conductor.songPosition, 0, music.length, rainStart, rainEnd) : rainStart;
			rain.updateViewInfo(FlxG.width, FlxG.height, camGame);
			rain.update(elapsed);
		}
		for (i in 0...rimChars.length) updateRim(rimChars[i], rimShaders[i]);
		if (dad != null && dad.curCharacter == 'mfm-sarvente-demon')
			dad.y = -1000 + Math.sin(Conductor.songPosition / 1000) * 100;
	}

	/** Zavodila: pulsar sin nota quita vida, como en Crucify. */
	override function ghostTap(direction:Int)
	{
		if (ghosts == null || play.cpuControlled || !ClientPrefs.data.ghostTapping) return; // sin ghost tapping ya lo cobra el juego
		play.health -= EMPTY_PRESS * play.healthLoss;
		FlxG.sound.play(Paths.soundRandom('missnote', 1, 3), 0.25);
	}

	override function destroy()
	{
		if (cinema != null) cinema.destroy();
		super.destroy();
	}

	override function stepHit()
	{
		super.stepHit();
		if (petals == null) return;
		var index:Int = FlxG.random.int(0, maxPetals - 1);
		if (!petalsMoving.contains(index) && FlxG.random.bool(10))
		{
			var offsetX:Int = FlxG.random.int(petalRange[0], petalRange[1]);
			var offsetY:Int = FlxG.random.int(petalRange[2], petalRange[3]);
			FlxTween.quadMotion(petals.members[index], offsetX + petals.x, offsetY + petals.y,
				FlxG.width / 2 * (FlxG.random.float(0.85, 2.1) * PETAL_SPREAD_MULT) + petals.x,
				FlxG.height * (FlxG.random.float(0.85, 2.1) * PETAL_SPREAD_MULT) + petals.y,
				(FlxG.width * 2.4) + offsetX + petals.x + (petalTravel * wind), (FlxG.height / 1.3 * PETAL_SPREAD_MULT) + offsetY + petals.y,
				(1.5 + FlxG.random.float(0.9, 1.4)) / wind, true, {onComplete: function(_) petalsMoving.remove(index)});
			petalsMoving.push(index);
		}
	}

	override function beatHit()
	{
		super.beatHit();
		// selever.hxc: si no canta, el "idle" vuelve a empezar en cada pulso
		if (dad != null && dad.curCharacter == 'mfm-selever' && !dad.getAnimationName().startsWith('sing'))
			dad.playAnim('idle', true);
	}

	/** casanova.hxc y theNothingWorld.hxc, pulsos -1 (GO) y 0 (START) de la cuenta atras. */
	override function countdownTick(count:Countdown, num:Int)
	{
		if (kind != 'void' || dad == null || dad.curCharacter != 'mfm-selever') return;
		switch (num)
		{
			case 3:
				dad.playAnim('EYP', true);
				var p = FlxPoint.get();
				if (charFocus(1, p)) tweenCameraTo(p.x - 50, p.y - 75, 0.5, FlxEase.quadOut);
				p.put();
				tweenZoom(1.3, 0.5, FlxEase.quadOut);
				if (pentagram != null)
				{
					FlxTween.angle(pentagram, 0, 360, 2);
					pentagram.alpha = 1;
					pentagram.animation.play('idle', true);
				}
			case 4:
				dad.playAnim('EYP', true);
				tweenZoom(0.6, 0.3, FlxEase.quadOut);
				if (pentagram != null) FlxTween.tween(pentagram, {alpha: 0}, 0.2);
		}
	}

	/** PlayState.tweenCameraToPosition de V-Slice (segundos). */
	function tweenCameraTo(x:Float, y:Float, seconds:Float, ease:Float->Float)
	{
		stopCameraTween();
		camFollow.setPosition(x, y);
		camGame.target = null;
		cameraTween = FlxTween.tween(camGame.scroll, {x: x - camGame.width * 0.5, y: y - camGame.height * 0.5}, seconds / play.playbackRate, {
			ease: ease,
			onComplete: function(_) {
				cameraTween = null;
				if (!cameraFrozen) camGame.target = camFollow;
			}
		});
	}

	/** PlayState.tweenCameraZoom de V-Slice con direct = true (segundos). */
	function tweenZoom(zoom:Float, seconds:Float, ease:Float->Float)
	{
		if (zoomTween != null) zoomTween.cancel();
		zoomTween = FlxTween.num(currentZoom, zoom, seconds / play.playbackRate, {ease: ease, onComplete: function(_) zoomTween = null},
			function(z:Float) currentZoom = z);
	}

	/** Worship (W6, 23/12/2026): lo que quita Sarvente por nota, desde cuando pega mas fuerte y hasta donde baja (nunca mata). */
	static inline final WORSHIP_DRAIN:Float = 0.009;
	static inline final WORSHIP_HARD:Float = 0.015;
	static inline final WORSHIP_TURN:Float = 20500;
	static inline final WORSHIP_FLOOR:Float = 0.2;
	/** Zavodila (W9, 23/12/2026): lo mismo con Ruv; de su primer solo (tiene 100 notas antes de que BF lleve 30) en adelante pega mas fuerte. */
	static inline final RUV_DRAIN:Float = 0.005;
	static inline final RUV_HARD:Float = 0.016;
	static inline final RUV_TURN:Float = 21900;
	/** Gospel (25/12/2026, decision del usuario): el demonio quita 0,018 por nota, como en su mod, pero para en el 20 % (alli, en el 5 %). */
	static inline final GOSPEL_DRAIN:Float = 0.018;
	static inline final GOSPEL_FLOOR:Float = 0.4;

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (note.isSustainNote || dad == null) return;
		if (songName == 'worship' || songName == 'zavodila')
		{
			var ruv:Bool = songName == 'zavodila';
			var drain:Float = Conductor.songPosition < (ruv ? RUV_TURN : WORSHIP_TURN) ? (ruv ? RUV_DRAIN : WORSHIP_DRAIN) : (ruv ? RUV_HARD : WORSHIP_HARD);
			if (play.health - drain >= WORSHIP_FLOOR || play.blockOn('blue')) play.drainHealth(drain);
		}
		switch (dad.curCharacter)
		{
			case 'mfm-ruv':
				camGame.shake(0.01, 0.1);
			case 'mfm-sarvente-demon':
				if (play.health - GOSPEL_DRAIN >= GOSPEL_FLOOR || play.blockOn('blue')) play.drainHealth(GOSPEL_DRAIN);
		}
	}
}
