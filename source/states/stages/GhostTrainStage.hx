package states.stages;

import haxe.Json;
import objects.Note;
import objects.StrumNote;
import states.stages.objects.SyncedVideo;

/**
 * "Ghost Train" (mod ghost-train, V-Slice 0.8.6; tools/ports/ghost_train.py). Escenario 'ghost-train'.
 *
 * Lo del mod:
 * - scripts/stages/ghost train.hxc: el video (videos/ghost-train/ghost-train.mp4) encima de todo en camGame, a pantalla
 *   completa y fijo, a la par del Inst; las flechas del jugador centradas, las del rival ocultas; barra de vida y
 *   puntuacion ocultas (V-Slice no tiene barra de tiempo y el chart no trae personajes, asi que tampoco iconos), y sin
 *   valoracion ni numeros del combo (su estilo de nota los pone a una imagen transparente).
 * - scripts/notekinds/miku.hxc y teto.hxc: notas "Miku" y "Teto" con su piel (atlas notes/ghost-train/*), las cabezas a
 *   escala 0.75 (las flechas, a 0.7).
 * - SetCameraBop (evento de la base de V-Slice): cada cuantos pulsos golpea la camara y con que fuerza. Se hace aqui
 *   como en V-Slice (multiplicador del zoom de camGame que vuelve a 1 y zoom de camHUD que vuelve a su zoom base, con
 *   0.95 por fotograma a 60 FPS); el golpe de seccion de Psych no se usa (no hay notas del rival).
 * - ArrowsControl (scripts/events/ArrowsControl.hxc), lo que usa el chart: transparencia de las flechas del jugador
 *   (todas o una) en N pulsos, temblor de las flechas (las notas no tiemblan) y "reset".
 * - ControlHUD (scripts/events/ControlHUD.hxc), lo que usa el chart: salto del HUD en cada pulso (seco o suave), zoom
 *   del HUD en cada pulso, golpe de zoom suelto (flashBop), vaiven del HUD (estilo "bop") y "reset".
 * El chart lleva los valores de ArrowsControl y ControlHUD en JSON (valor 2); ghost_train.py comprueba que no usa nada mas.
 *
 * Diferencias a proposito: el video se recoloca si se va de la musica (el del mod solo se ponia en su sitio al empezar).
 */
class GhostTrainStage extends BaseStage
{
	/** V-Slice: Constants.DEFAULT_BOP_INTENSITY. */
	static inline var DEFAULT_BOP_INTENSITY:Float = 1.015;
	static inline var SHAKE_INTERVAL:Float = 1 / 60;
	static inline var NOTE_SCALE:Float = 0.75;

	var video:SyncedVideo;
	/** PlayState con tipo (`game` de BaseStage es Dynamic: no se puede recorrer). */
	var ps(get, never):PlayState;

	inline function get_ps():PlayState
		return PlayState.instance;

	// ---- camara de V-Slice (SetCameraBop)
	var cameraZoomRate:Float = 4;
	var cameraBopIntensity:Float = DEFAULT_BOP_INTENSITY;
	var hudCameraZoomIntensity:Float = 0.015 * 2;
	var cameraBopMultiplier:Float = 1;
	var currentCameraZoom:Float = 1;
	/** defaultHUDCameraZoom de V-Slice (ControlHUD lo cambia). */
	var defaultHUDZoom:Float = 1;

	// ---- ArrowsControl (solo el lado del jugador, el unico que usa el chart)
	var alphaActive:Bool = false;
	var strumMoveBeats:Float = 1;
	var arrowMoveBeats:Float = 1;
	/** 0: el lado del jugador; 1-4: cada flecha. */
	var alphaValues:Array<Float> = [1, 1, 1, 1, 1];
	var alphaStarts:Array<Float> = [1, 1, 1, 1, 1];
	var alphaTargets:Array<Float> = [1, 1, 1, 1, 1];
	var alphaStartBeats:Array<Float> = [0, 0, 0, 0, 0];
	var alphaDurations:Array<Float> = [0, 0, 0, 0, 0];
	var shakeEnabled:Bool = false;
	var shakeStrength:Float = 0;
	var shakeAccumulator:Float = 0;
	var shakeX:Array<Float> = [0, 0, 0, 0];
	var shakeY:Array<Float> = [0, 0, 0, 0];
	/** Lo sumado ahora a cada flecha (se quita al empezar el fotograma: las notas siguen a la flecha sin temblor). */
	var shakeAppliedX:Array<Float> = [0, 0, 0, 0];
	var shakeAppliedY:Array<Float> = [0, 0, 0, 0];

	// ---- ControlHUD: x, y, angulo, escala, amplitud del vaiven, mezcla de "drunk" (no lo usa el chart)
	var hudEnabled:Bool = false;
	var hudActive:Bool = false;
	var values:Array<Float> = [0, 0, 0, 1, 0, 0];
	var starts:Array<Float> = [0, 0, 0, 1, 0, 0];
	var targets:Array<Float> = [0, 0, 0, 1, 0, 0];
	var startBeats:Array<Float> = [0, 0, 0, 0, 0, 0];
	var durations:Array<Float> = [0, 0, 0, 0, 0, 0];
	var movingMask:Int = 0;
	var kickStarts:Array<Float> = [0, 0, 0, 0, 0, 0];
	var kickStartBeats:Array<Float> = [0, 0, 0, 0, 0, 0];
	var kickDurations:Array<Float> = [0.5, 0.35, 0.35, 0.35, 0.35, 0.35];
	var kickStyles:Array<Int> = [0, 0, 0, 0, 0, 0];
	var kickMask:Int = 0;
	var baseZoom:Float = 1;
	var lastOwnZoom:Float = 1;
	var lastHudX:Float = 0;
	var lastHudY:Float = 0;
	var lastHudAngle:Float = 0;
	var moveBeats:Float = 1;
	var turnBeats:Float = 1;
	var returnBeats:Float = 0.5;
	var sway:Bool = false;
	var swayPower:Float = 6;
	var swayBeats:Float = 1;
	var swayBopStyle:Bool = false;
	var swaySharpness:Float = 5;
	var beatBop:Bool = false;
	var jumpPower:Float = 25;
	var jumpSmooth:Bool = false;
	var jumpBeats:Float = 0.5;
	var beatZoom:Float = 0.03;
	var flashPower:Float = 0.15;
	var lastBeat:Int = -2147483647;
	#if debug
	/** Para las pruebas sin capturas: lo que llego a hacer el modchart. */
	var dbgEvents:Map<String, Int> = [];
	var dbgAngle:Float = 0;
	var dbgJump:Float = 0;
	var dbgHudZoom:Float = 0;
	var dbgGameZoom:Float = 0;
	var dbgMinAlpha:Float = 1;
	var dbgShake:Float = 0;
	#end

	override function create()
	{
		video = new SyncedVideo('ghost-train/ghost-train', camGame, function(v)
		{
			v.setGraphicSize(FlxG.width, FlxG.height);
			v.updateHitbox();
			v.setPosition(0, 0);
		});
	}

	override function createPost()
	{
		#if VIDEOS_ALLOWED
		if (video.sprite != null) add(video.sprite); // zIndex 999999: encima de todo en camGame
		#end
		currentCameraZoom = ps.defaultCamZoom;
		baseZoom = lastOwnZoom = defaultHUDZoom = camHUD.zoom;
		for (char in [boyfriend, dad, gf])
			if (char != null) char.visible = false;
		// Hide() del escenario del mod
		ps.healthBar.alpha = 0;
		ps.iconP1.visible = false;
		ps.iconP2.visible = false;
		ps.scoreTxt.alpha = 0;
		ps.timeBar.visible = false;
		@:privateAccess ps.timeTxt.visible = false;
		// el estilo de nota del mod pone las imagenes de la valoracion y de los numeros del combo a "no.png" (100x100
		// transparente): en el original no se ve ni "sick" ni el combo
		ps.showRating = ps.showCombo = ps.showComboNum = false;
		for (strum in ps.opponentStrums.members)
		{
			strum.alpha = 0;
			strum.visible = false;
		}
		// las del jugador, centradas (playerStrumline.x = FlxG.width / 2 - width / 2)
		var first:StrumNote = ps.playerStrums.members[0];
		var last:StrumNote = ps.playerStrums.members[ps.playerStrums.length - 1];
		var shift:Float = (FlxG.width - (last.x + last.width - first.x)) / 2 - first.x;
		for (strum in ps.playerStrums.members) strum.x += shift;
		// pieles de Miku y Teto
		for (note in unspawnNotes) skinNote(note);
	}

	function skinNote(note:Note)
	{
		var kind:String = switch (note.noteType)
		{
			case 'Miku': 'miku';
			case 'Teto': 'teto';
			default: null;
		}
		if (kind == null) return;
		note.texture = 'notes/ghost-train/' + kind;
		if (note.isSustainNote) return;
		var w:Float = note.width;
		var h:Float = note.height;
		note.scale.set(NOTE_SCALE, NOTE_SCALE);
		note.updateHitbox();
		note.offsetX -= (note.width - w) / 2; // centrada en su flecha
		note.offsetY -= (note.height - h) / 2;
	}

	override function startSong()
		video.start(0); // el 0 del video es el 0 de la cancion

	inline function songBeat():Float
		return Conductor.songPosition / Conductor.crochet;

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		#if debug
		dbgEvents.set(eventName + (value1 == 'reset' ? ' reset' : ''), (dbgEvents.exists(eventName + (value1 == 'reset' ? ' reset' : '')) ? dbgEvents.get(eventName + (value1 == 'reset' ? ' reset' : '')) : 0) + 1);
		#end
		switch (eventName)
		{
			case 'SetCameraBop':
				// SetCameraBopSongEvent de V-Slice
				var rate:Float = flValue1 != null ? flValue1 : 4;
				var intensity:Float = flValue2 != null ? flValue2 : 1;
				cameraBopIntensity = (DEFAULT_BOP_INTENSITY - 1) * intensity + 1;
				hudCameraZoomIntensity = (DEFAULT_BOP_INTENSITY - 1) * intensity * 2;
				cameraZoomRate = rate;
			case 'ArrowsControl':
				arrowsControl(value1, parse(value2));
			case 'ControlHUD':
				controlHUD(value1, parse(value2));
		}
	}

	static function parse(value:String):Dynamic
	{
		try
		{
			return Json.parse(value);
		}
		catch (e:Dynamic)
		{
			return {};
		}
	}

	static function num(data:Dynamic, key:String, fallback:Float, min:Float, max:Float):Float
	{
		var raw:Dynamic = Reflect.field(data, key);
		if (raw == null) return fallback;
		var value:Float = Std.parseFloat(Std.string(raw));
		return Math.isNaN(value) ? fallback : FlxMath.bound(value, min, max);
	}

	static function flag(data:Dynamic, key:String, fallback:Bool):Bool
	{
		var raw:Dynamic = Reflect.field(data, key);
		if (raw == null) return fallback;
		return raw == true || raw == 'true' || raw == 1;
	}

	static function text(data:Dynamic, key:String, fallback:String):String
	{
		var raw:Dynamic = Reflect.field(data, key);
		return raw == null ? fallback : Std.string(raw);
	}

	static inline function smoothstep(t:Float):Float
		return t * t * (3 - 2 * t);

	// ------------------------------------------------------------------ ArrowsControl
	function arrowsControl(action:String, data:Dynamic)
	{
		if (action == 'reset')
		{
			resetArrows();
			return;
		}
		var beat:Float = songBeat();
		if (flag(data, 'strumControl', false))
		{
			strumMoveBeats = num(data, 'strumMoveBeats', strumMoveBeats, 0, 128);
			var alpha:Float = num(data, 'strumAlpha', 1, 0, 1);
			if (alphaActive || alpha != 1 || alphaValues[0] != 1 || alphaTargets[0] != 1)
			{
				alphaActive = true;
				alphaTransition(0, alpha, strumMoveBeats, beat);
			}
		}
		if (flag(data, 'arrowControl', false))
		{
			arrowMoveBeats = num(data, 'arrowMoveBeats', arrowMoveBeats, 0, 128);
			var lane:Int = Std.int(num(data, 'arrow', -1, -1, 3));
			var alpha:Float = num(data, 'arrowAlpha', 1, 0, 1);
			for (i in 0...4)
			{
				if (lane >= 0 && i != lane) continue;
				if (alphaActive || alpha != 1 || alphaValues[i + 1] != 1 || alphaTargets[i + 1] != 1)
				{
					alphaActive = true;
					alphaTransition(i + 1, alpha, arrowMoveBeats, beat);
				}
			}
		}
		if (flag(data, 'shakeControl', false))
		{
			shakeEnabled = flag(data, 'shakeEnabled', true);
			shakeStrength = num(data, 'shakeStrength', 5, 0, 100);
			if (shakeStrength <= 0) shakeEnabled = false;
			shakeAccumulator = 0;
			for (i in 0...4) shakeX[i] = shakeY[i] = 0;
			if (shakeEnabled) newShake();
		}
		if (alphaActive) applyAlpha(beat);
	}

	function alphaTransition(index:Int, value:Float, beats:Float, beat:Float)
	{
		alphaStarts[index] = alphaValues[index];
		alphaTargets[index] = value;
		alphaStartBeats[index] = beat;
		alphaDurations[index] = beats;
		if (beats <= 0) alphaValues[index] = value;
	}

	function applyAlpha(beat:Float)
	{
		for (index in 0...5)
		{
			if (alphaValues[index] == alphaTargets[index]) continue;
			var length:Float = alphaDurations[index];
			var t:Float = length <= 0 ? 1 : (beat - alphaStartBeats[index]) / length;
			if (t <= 0) alphaValues[index] = alphaStarts[index];
			else if (t >= 1) alphaValues[index] = alphaTargets[index];
			else alphaValues[index] = alphaStarts[index] + (alphaTargets[index] - alphaStarts[index]) * smoothstep(t);
		}
		for (i in 0...4)
		{
			var strum:StrumNote = ps.playerStrums.members[i];
			if (strum == null) continue;
			// las notas la copian; con la carta o el bloque verde no se esconden
			strum.alpha = ps.distractionsHidden() ? 1 : FlxMath.bound(alphaValues[0] * alphaValues[i + 1], 0, 1);
		}
	}

	function resetArrows()
	{
		alphaActive = false;
		for (i in 0...5) alphaValues[i] = alphaStarts[i] = alphaTargets[i] = 1;
		for (strum in ps.playerStrums.members) strum.alpha = 1;
		strumMoveBeats = arrowMoveBeats = 1;
		shakeEnabled = false;
		shakeStrength = 0;
		for (i in 0...4) shakeX[i] = shakeY[i] = 0;
	}

	function newShake()
	{
		for (i in 0...4)
		{
			shakeX[i] = FlxG.random.float(-1, 1) * shakeStrength;
			shakeY[i] = FlxG.random.float(-1, 1) * shakeStrength;
		}
	}

	// ------------------------------------------------------------------ ControlHUD
	function controlHUD(action:String, data:Dynamic)
	{
		if (action == 'reset')
		{
			resetHUD();
			return;
		}
		var beat:Float = songBeat();
		moveBeats = num(data, 'duration', moveBeats, 0, 128);
		turnBeats = num(data, 'turnBeats', turnBeats, 0, 128);
		returnBeats = num(data, 'returnBeats', returnBeats, 0.05, 16);
		var fields:Array<String> = ['x', 'y', 'angle', 'scale'];
		for (i in 0...4)
			if (Reflect.hasField(data, fields[i]))
				transition(i, num(data, fields[i], targets[i], i == 3 ? 0.05 : -36000, i == 3 ? 10 : 36000), i == 2 ? turnBeats : moveBeats, beat);
		// vaiven (el chart solo usa el del HUD con estilo "bop", y siempre de 1 pulso)
		swayBeats = num(data, 'swayBeats', swayBeats, 0.125, 64);
		sway = flag(data, 'sway', sway);
		swayBopStyle = text(data, 'swayStyle', swayBopStyle ? 'bop' : 'smooth') == 'bop';
		swayPower = num(data, 'swayPower', swayPower, 0, 90);
		swaySharpness = num(data, 'swaySharpness', swaySharpness, 1, 20);
		var swayTarget:Float = sway ? swayPower : 0;
		if (targets[4] != swayTarget) transition(4, swayTarget, turnBeats, beat);
		beatBop = flag(data, 'beatBop', beatBop);
		jumpSmooth = text(data, 'jumpStyle', jumpSmooth ? 'smooth' : 'sharp') == 'smooth';
		jumpPower = num(data, 'jumpPower', jumpPower, 0, 500);
		jumpBeats = num(data, 'jumpBeats', jumpBeats, 0.05, 16);
		beatZoom = num(data, 'beatZoom', beatZoom, 0, 1);
		flashPower = num(data, 'flashPower', flashPower, 0, 2);
		hudEnabled = true;
		if (flag(data, 'flashBop', false)) pulseAt(3, flashPower, returnBeats, 0, beat);
		if (movingMask != 0) advanceTransitions(beat);
		renderHUD(beat);
	}

	function transition(index:Int, value:Float, beats:Float, beat:Float)
	{
		starts[index] = values[index];
		targets[index] = value;
		startBeats[index] = beat;
		durations[index] = beats;
		var bit:Int = 1 << index;
		if (beats <= 0 || values[index] == value)
		{
			values[index] = value;
			movingMask &= ~bit;
		}
		else movingMask |= bit;
		if (movingMask != 0) hudActive = true;
	}

	function advanceTransitions(beat:Float)
	{
		for (index in 0...6)
		{
			var bit:Int = 1 << index;
			if ((movingMask & bit) == 0) continue;
			var length:Float = durations[index];
			var t:Float = length <= 0 ? 1 : (beat - startBeats[index]) / length;
			if (t <= 0) values[index] = starts[index];
			else if (t >= 1)
			{
				values[index] = targets[index];
				movingMask &= ~bit;
			}
			else values[index] = starts[index] + (targets[index] - starts[index]) * smoothstep(t);
		}
	}

	function pulseAt(index:Int, value:Float, beats:Float, style:Int, beat:Float)
	{
		kickStarts[index] = value;
		kickStartBeats[index] = beat;
		kickDurations[index] = Math.max(0.001, beats);
		kickStyles[index] = style;
		var bit:Int = 1 << index;
		if (value != 0)
		{
			kickMask |= bit;
			hudActive = true;
		}
		else kickMask &= ~bit;
	}

	function kickValue(index:Int, beat:Float):Float
	{
		var bit:Int = 1 << index;
		if ((kickMask & bit) == 0) return 0;
		var duration:Float = kickDurations[index];
		var t:Float = duration <= 0 ? 1 : (beat - kickStartBeats[index]) / duration;
		if (t <= 0) return kickStyles[index] == 1 ? 0 : kickStarts[index];
		if (t >= 1)
		{
			kickMask &= ~bit;
			return 0;
		}
		if (kickStyles[index] == 1) return kickStarts[index] * Math.sin(Math.PI * t); // salto suave
		var remaining:Float = 1 - t;
		return kickStarts[index] * remaining * remaining;
	}

	function swayAngle(beat:Float):Float
	{
		var amp:Float = values[4];
		if (amp == 0 || swayBeats <= 0) return 0;
		if (swayBopStyle)
		{
			var position:Float = beat / swayBeats;
			var segment:Float = Math.floor(position);
			var t:Float = position - segment;
			var from:Float = (Std.int(segment) % 2 == 0) ? -amp : amp;
			return from + (-from - from) * (1 - Math.pow(1 - t, swaySharpness));
		}
		return -Math.cos(beat * Math.PI / swayBeats) * amp;
	}

	function renderHUD(beat:Float)
	{
		if (!hudEnabled) return;
		var hudX:Float = values[0];
		var hudY:Float = values[1] + kickValue(0, beat) + kickValue(1, beat);
		var hudAngle:Float = values[2] + swayAngle(beat) + kickValue(2, beat);
		// carta o bloque morado: el HUD (y las flechas con el) no se mueve ni gira; los golpes de zoom siguen
		if (backend.Cards.on('purple')) hudX = hudY = hudAngle = 0;
		camHUD.x += hudX - lastHudX;
		camHUD.y += hudY - lastHudY;
		camHUD.angle += hudAngle - lastHudAngle;
		lastHudX = hudX;
		lastHudY = hudY;
		lastHudAngle = hudAngle;
		if (values[3] != 1 || (kickMask & 8) != 0 || lastOwnZoom != baseZoom)
		{
			var nativeBop:Float = camHUD.zoom - lastOwnZoom;
			var ownZoom:Float = baseZoom * Math.max(0.05, values[3] + kickValue(3, beat));
			defaultHUDZoom = ownZoom;
			camHUD.zoom = Math.max(0.05, ownZoom + nativeBop);
			lastOwnZoom = ownZoom;
		}
		hudActive = movingMask != 0 || values[4] != 0 || values[5] != 0 || kickMask != 0;
	}

	function resetHUD()
	{
		camHUD.x -= lastHudX;
		camHUD.y -= lastHudY;
		camHUD.angle -= lastHudAngle;
		defaultHUDZoom = baseZoom;
		camHUD.zoom = baseZoom;
		hudEnabled = hudActive = false;
		movingMask = kickMask = 0;
		for (i in 0...6)
		{
			values[i] = starts[i] = targets[i] = i == 3 ? 1 : 0;
			kickStarts[i] = 0;
		}
		lastHudX = lastHudY = lastHudAngle = 0;
		lastOwnZoom = baseZoom;
		moveBeats = turnBeats = 1;
		returnBeats = 0.5;
		sway = swayBopStyle = beatBop = jumpSmooth = false;
		swayPower = 6;
		swayBeats = 1;
		swaySharpness = 5;
		jumpPower = 25;
		jumpBeats = 0.5;
		beatZoom = 0.03;
		flashPower = 0.15;
		lastBeat = -2147483647;
	}

	// ------------------------------------------------------------------ cada fotograma
	override function beatHit()
	{
		// golpe de camara de V-Slice (PlayState.stepHit, en los pasos que caen en pulso)
		if (ClientPrefs.data.camZooms && camHUD.zoom < 1.35 * defaultHUDZoom && cameraZoomRate > 0
			&& curBeat % Math.round(cameraZoomRate) == 0)
		{
			cameraBopMultiplier = cameraBopIntensity;
			camHUD.zoom += hudCameraZoomIntensity * defaultHUDZoom;
		}
		// ControlHUD.onBeatHit
		if (hudEnabled && curBeat != lastBeat)
		{
			lastBeat = curBeat;
			if (beatBop)
			{
				var beat:Float = songBeat();
				pulseAt(0, -jumpPower, jumpBeats, jumpSmooth ? 1 : 0, beat);
				pulseAt(3, beatZoom, returnBeats, 0, beat);
			}
		}
	}

	override function update(elapsed:Float)
	{
		// las flechas, sin temblor mientras PlayState coloca las notas
		for (i in 0...4)
		{
			var strum:StrumNote = ps.playerStrums.members[i];
			if (strum == null) continue;
			strum.x -= shakeAppliedX[i];
			strum.y -= shakeAppliedY[i];
			shakeAppliedX[i] = shakeAppliedY[i] = 0;
		}
		if (!ps.paused)
		{
			ps.camZooming = false; // el zoom lo lleva la camara de V-Slice
			if (cameraZoomRate > 0)
			{
				var decay:Float = Math.pow(0.95, elapsed * 60);
				cameraBopMultiplier = FlxMath.lerp(1, cameraBopMultiplier, decay);
				camGame.zoom = currentCameraZoom * cameraBopMultiplier;
				camHUD.zoom = FlxMath.lerp(defaultHUDZoom, camHUD.zoom, decay);
			}
			var beat:Float = songBeat();
			if (hudEnabled && hudActive)
			{
				if (movingMask != 0) advanceTransitions(beat);
				renderHUD(beat);
			}
			if (alphaActive) applyAlpha(beat);
		}
		video.update(elapsed);
	}

	override function updatePost(elapsed:Float)
	{
		#if debug
		dbgAngle = Math.max(dbgAngle, Math.abs(lastHudAngle));
		dbgJump = Math.max(dbgJump, Math.abs(lastHudY));
		dbgHudZoom = Math.max(dbgHudZoom, camHUD.zoom);
		dbgGameZoom = Math.max(dbgGameZoom, camGame.zoom);
		for (strum in ps.playerStrums.members) dbgMinAlpha = Math.min(dbgMinAlpha, strum.alpha);
		if (shakeEnabled) dbgShake = Math.max(dbgShake, shakeStrength);
		#end
		if (!shakeEnabled || backend.Cards.on('purple')) return; // carta o bloque morado: sin temblor
		shakeAccumulator += elapsed;
		if (shakeAccumulator >= SHAKE_INTERVAL)
		{
			shakeAccumulator = 0;
			newShake();
		}
		for (i in 0...4)
		{
			var strum:StrumNote = ps.playerStrums.members[i];
			if (strum == null) continue;
			strum.x += shakeX[i];
			strum.y += shakeY[i];
			shakeAppliedX[i] = shakeX[i];
			shakeAppliedY[i] = shakeY[i];
		}
	}

	override function openSubState(SubState:flixel.FlxSubState)
		video.onSubState(true, SubState);

	override function closeSubState()
		video.onSubState(false);

	override function destroy()
	{
		#if debug
		trace('ghost-train: eventos $dbgEvents; HUD: giro max ${FlxMath.roundDecimal(dbgAngle, 2)}, salto max ${FlxMath.roundDecimal(dbgJump, 2)} px, '
			+ 'zoom max ${FlxMath.roundDecimal(dbgHudZoom, 3)} (juego ${FlxMath.roundDecimal(dbgGameZoom, 3)}); flechas: alfa min ${FlxMath.roundDecimal(dbgMinAlpha, 2)}, temblor max $dbgShake');
		#end
		video.destroy();
		super.destroy();
	}
}
