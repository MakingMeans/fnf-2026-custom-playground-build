package states.stages;

import objects.Character;
import objects.Note;
import objects.StrumNote;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import psychlua.LuaUtils;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Base de los escenarios portados de mods de Codename Engine (17/11/2026). Copia (no mueve: ClubStage sigue con la
 * suya) la camara y los eventos de Codename que ya funcionaban en World of Chaos y los generaliza:
 *  - Strumlines por indice: los eventos de Codename nombran la strumline por su indice del chart. `playerLine` y
 *    `opponentLine` dicen cual es BF y cual el rival (tools/ports/codename.py los pone en los carriles 0-3 y 4-7);
 *    las demas se registran con `lineChars` (cantantes extra, ver objects/ExtraSingers.hx).
 *  - Camara de Codename: sigue a la strumline que diga "Camera Movement" (camera_position del JSON del
 *    personaje = su punto de camara de Codename, ver codename.convert_character), "Camera Position" la fija,
 *    tweens de camara y de zoom en pasos, "Camera Zoom" (direct / stage, multiplicativo), "Add Camera Zoom",
 *    "Camera Bop" y los "bops" de "Camera Modulo Change" cada N pasos, pulsos o compases (con su desfase).
 *  - "Camera Flash" (tambien al reves: fundido), "Scroll Speed Change", "Alt Animation Toggle", "Play Animation"
 *    (LOCK: las notas no la cortan), "BPM Change" (ya va en las secciones del chart: no hace nada).
 *  - Ayudas: colocar/escalar/ocultar una fila de flechas como Codename (`layoutStrums`, `hideStrums`), crear
 *    shaders (`makeShader`) y ponerlos en una camara (`setCameraShaders`).
 * Los eventos llegan como "<eventPrefix><nombre>" (por defecto "CNE ") con sus parametros en JSON en value1.
 * Los que no conoce esta clase van a `codenameEvent()` (para los propios de cada mod).
 *
 * Ojo: nada de campos con valor inicial (create() se llama desde el constructor de BaseStage). Las subclases
 * llaman a super.create() y despues cambian la configuracion (playerLine, stageZoom...).
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
@:access(flixel.FlxCamera)
class CodenameStage extends BaseStage
{
	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	/** El color (con su transparencia) y la duracion de un "Camera Flash" justo antes de ponerlo: las subclases lo suavizan (Avulsion). */
	function flashTweak(cam:FlxCamera, color:FlxColor, time:Float):{color:FlxColor, time:Float}
		return {color: color, time: time};

	// --- configuracion (la cambian las subclases despues de super.create())
	/** Indice de la strumline de Codename que es BF (carriles 0-3). En Codename suele ser la 1. */
	var playerLine:Int;
	/** Indice de la strumline del rival (carriles 4-7). En Codename suele ser la 0. */
	var opponentLine:Int;
	/** Personajes de las demas strumlines (cantantes extra), por indice. */
	var lineChars:Map<Int, Character>;
	var eventPrefix:String;
	/** Zoom del escenario en su XML (el modo "stage" de "Camera Zoom" lo multiplica). 1.05 si no tenia. */
	var stageZoom:Float;
	/** Pixeles que la camara se asoma hacia la flecha que canta el personaje enfocado (0 = nada, como Codename). */
	var singCamOffset:Float;
	/** Los "bops" no suben el zoom de camGame por encima de esto (maxCamZoom de Codename 1.0). */
	var maxBopZoom:Float;
	/** Fuerza de un "bop" en camGame y camHUD (camGameZoomMult / camHUDZoomMult de Codename). */
	var bopGameZoom:Float;
	var bopHudZoom:Float;

	// --- camara
	/** Strumline enfocada (-1 = punto fijo de "Camera Position"). */
	var cameraTarget:Int;
	var focusOffset:FlxPoint;
	var cameraTween:FlxTween;
	var zoomTween:FlxTween;
	var tweenZoom:Bool;
	/** true = nadie toca la camara (ni eventos ni el seguimiento): para fases con la camara quieta. */
	var cameraFrozen:Bool;
	var speedTween:FlxTween;

	// --- "bops" (Camera Modulo Change: intervalo, fuerza, STEP/BEAT/MEASURE, desfase)
	var bopInterval:Float;
	var bopStrength:Float;
	var bopEvery:String;
	var bopOffset:Float;
	var lastBop:Float;

	// --- animaciones
	var altAnims:Map<Int, Bool>;
	var lockedChars:Array<Character>;
	/** `ownClock` ha quitado el paso fijo de flixel: `destroy` lo vuelve a poner. */
	var clockFreed:Bool;

	override function create()
	{
		playerLine = 1;
		opponentLine = 0;
		lineChars = new Map();
		eventPrefix = 'CNE ';
		stageZoom = 1.05;
		singCamOffset = 0;
		maxBopZoom = 1.35;
		bopGameZoom = 0.015;
		bopHudZoom = 0.03;
		cameraTarget = 0; // Codename empieza mirando a la strumline 0 (las subclases suelen poner opponentLine)
		focusOffset = FlxPoint.get();
		tweenZoom = cameraFrozen = false;
		bopInterval = 4;
		bopStrength = 1;
		bopEvery = 'BEAT';
		bopOffset = 0;
		lastBop = Math.NaN;
		altAnims = new Map();
		lockedChars = [];
	}

	override function createPost()
	{
		play.camZoomingMult = 0; // los "bops" los hace esta clase (cada N pasos/pulsos/compases, como Codename)
		play.isCameraOnForcedPos = true; // la seccion del chart no mueve la camara: la mueven los eventos
	}

	// ------------------------------------------------------------------ strumlines y personajes
	/** Personaje de una strumline de Codename (null si no hay). */
	function charOfLine(line:Int):Character
	{
		if (line == playerLine) return boyfriend;
		if (line == opponentLine) return dad;
		return lineChars.get(line);
	}

	/** Strumline de Codename de un personaje (-1 si no es de ninguna). */
	function lineOfChar(char:Character):Int
	{
		if (char == null) return -1;
		if (char == boyfriend) return playerLine;
		if (char == dad) return opponentLine;
		for (line => c in lineChars) if (c == char) return line;
		return -1;
	}

	/**
	 * Punto de camara de Codename de un personaje: su posicion en el escenario (sin el x/y de su JSON) mas
	 * camera_position (que el conversor ya calcula como Codename: centro del primer fotograma, -100/150, -100,
	 * camx/camy y los desplazamientos del hueco).
	 */
	function codenameCamPos(char:Character, ?out:FlxPoint):FlxPoint
	{
		if (out == null) out = FlxPoint.get();
		return out.set(char.x - char.positionArray[0] + char.cameraPosition[0], char.y - char.positionArray[1] + char.cameraPosition[1]);
	}

	/**
	 * Coloca una fila de flechas como Codename (StrumLine.calculateStartingXPos): centrada en `ratio` del ancho
	 * de la pantalla, a escala `scale` (0.7 * scale el tamano de la flecha) y con `spacing`; `y` = strumPos[1]
	 * (50 en Codename; en downscroll, abajo). Escala tambien sus notas (las largas solo de ancho).
	 */
	function layoutStrums(strums:FlxTypedGroup<StrumNote>, mustPress:Bool, ratio:Float, scale:Float = 1, spacing:Float = 1, y:Float = 50)
	{
		var swag:Float = Note.swagWidth;
		var count:Int = strums.length;
		var startX:Float = FlxG.width * ratio - (swag * scale * ((count / 2) - 0.5) * spacing + swag * 0.5 * scale);
		var baseY:Float = (ClientPrefs.data.downScroll ? FlxG.height - y - swag : y) + swag * 0.5 - swag * scale * 0.5;
		for (i => strum in strums.members)
		{
			if (scale != 1)
			{
				strum.scale.set(strum.scale.x * scale, strum.scale.y * scale);
				strum.updateHitbox();
			}
			strum.x = startX + swag * scale * spacing * i;
			strum.y = baseY;
		}
		if (scale == 1) return;
		for (note in play.unspawnNotes)
		{
			if (note.mustPress != mustPress) continue;
			note.scale.x *= scale;
			if (!note.isSustainNote) note.scale.y *= scale;
			note.updateHitbox();
			if (note.isSustainNote) note.offsetX *= scale;
		}
	}

	/** Una fila de flechas invisible (visible="false" en el chart de Codename): sus notas copian la transparencia. */
	function hideStrums(strums:FlxTypedGroup<StrumNote>)
	{
		for (strum in strums.members)
		{
			FlxTween.cancelTweensOf(strum);
			strum.alpha = 0;
		}
	}

	/** Lo que se ve de una nota larga, en Psych y en Codename, hasta que un evento le cambia la opacidad. */
	static inline final HOLD_ALPHA:Float = 0.6;

	/**
	 * "Change HUD Alpha" del mod da a todas las notas, largas incluidas, la opacidad que pide: desde el primero, las colas
	 * se quedan opacas para lo que queda de cancion. Las de Psych van a la de su flecha por `multAlpha`, que es lo que
	 * se sube aqui: al momento si no se ven, a la vez que el fundido si se ven, y al acabar si se van.
	 */
	function solidHolds(target:Float, time:Float = 0, ?ease:EaseFunction)
	{
		var holds:Array<Note> = [];
		for (list in [play.notes.members, play.unspawnNotes])
			for (note in list) if (note != null && note.isSustainNote && note.multAlpha == HOLD_ALPHA) holds.push(note);
		if (holds.length < 1) return;
		function paint(alpha:Float) for (note in holds) note.multAlpha = alpha;
		if (time <= 0 || play.playerStrums.members[0].alpha <= 0) paint(1);
		else FlxTween.num(0, 1, time, {ease: ease, onComplete: function(_) paint(1)},
			function(v:Float) if (target > 0) paint(FlxMath.lerp(HOLD_ALPHA, 1, v)));
	}

	// ------------------------------------------------------------------ shaders
	/** Shader de shaders/<nombre>.frag con valores iniciales (null si los shaders estan desactivados). */
	function makeShader(name:String, ?floats:Map<String, Float>):ErrorHandledRuntimeShader
	{
		if (!ClientPrefs.data.shaders) return null;
		var shader:ErrorHandledRuntimeShader = play.createRuntimeShader(name);
		if (floats != null) for (key => value in floats) shader.setFloat(key, value);
		return shader;
	}

	/** Pone esos shaders como filtros de una camara (sin shaders: quita los filtros). */
	function setCameraShaders(cam:FlxCamera, shaders:Array<ErrorHandledRuntimeShader>)
	{
		var filters:Array<BitmapFilter> = [];
		if (shaders != null) for (shader in shaders) if (shader != null) filters.push(new ShaderFilter(shader));
		cam.filters = filters.length > 0 ? filters : null;
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		updateBops();
	}

	override function updatePost(elapsed:Float)
	{
		if (tweenZoom) play.defaultCamZoom = camGame.zoom;
		updateCamera();
		updateLockedNotes();
	}

	/** moveCamera() de Codename: sigue a la strumline enfocada (y se asoma hacia su flecha si singCamOffset > 0). */
	function updateCamera()
	{
		if (cameraFrozen || cameraTarget < 0) return;
		var char:Character = charOfLine(cameraTarget);
		if (char == null) return;
		var pos:FlxPoint = codenameCamPos(char);
		var x:Float = pos.x + focusOffset.x;
		var y:Float = pos.y + focusOffset.y;
		pos.put();
		if (singCamOffset != 0)
		{
			var anim:String = char.getAnimationName();
			if (anim.startsWith('singLEFT')) x -= singCamOffset;
			else if (anim.startsWith('singDOWN')) y += singCamOffset;
			else if (anim.startsWith('singUP')) y -= singCamOffset;
			else if (anim.startsWith('singRIGHT')) x += singCamOffset;
		}
		camFollow.setPosition(x, y);
	}

	/** Codename: un "bop" cada vez que cambia floor((unidades - desfase) / intervalo) (Conductor.getBeats). */
	function updateBops()
	{
		if (!play.camZooming || !play.startedCountdown) return;
		var units:Float = switch (bopEvery)
		{
			case 'STEP': play.curStep;
			case 'MEASURE': Math.floor(play.curStep / 16);
			default: Math.floor(play.curStep / 4);
		}
		var beat:Float = bopInterval <= 0 ? units - bopOffset : Math.floor((units - bopOffset) / bopInterval) * bopInterval;
		if (beat == lastBop) return;
		lastBop = beat;
		if (bopInterval > 0) bop(bopStrength);
	}

	function bop(strength:Float)
	{
		if (!ClientPrefs.data.camZooms || camGame.zoom >= maxBopZoom) return;
		camGame.zoom += bopGameZoom * strength;
		camHUD.zoom += bopHudZoom * strength;
	}

	/** Notas de un personaje con una animacion LOCK de "Play Animation": no la cortan mientras dura. */
	function updateLockedNotes()
	{
		var i:Int = lockedChars.length;
		while (i-- > 0)
		{
			var char:Character = lockedChars[i];
			if (char == null || !char.specialAnim || char.isAnimationFinished()) lockedChars.splice(i, 1);
		}
		for (note in play.notes.members)
		{
			if (note == null || !note.alive) continue;
			var line:Int = note.mustPress ? playerLine : opponentLine;
			if (!note.extraData.exists('cneAnimSuffix')) note.extraData.set('cneAnimSuffix', note.animSuffix);
			note.animSuffix = altAnims.get(line) == true && hasAltSing(note, line) ? '-alt' : note.extraData.get('cneAnimSuffix');
			if (lockedChars.length == 0 && !note.extraData.exists('cneNoAnim')) continue;
			if (!note.extraData.exists('cneNoAnim')) note.extraData.set('cneNoAnim', note.noAnimation);
			note.noAnimation = note.extraData.get('cneNoAnim') || lockedChars.contains(charOfLine(line));
		}
	}

	/**
	 * Con "Alt Animation Toggle" la nota canta su animacion "-alt" solo si quien la canta la tiene (como Codename): un
	 * personaje que entra despues sin ellas (Shaggy de noche en Rempalago) se quedaba quieto (16/12/2026).
	 */
	function hasAltSing(note:Note, line:Int):Bool
	{
		var char:Character = note.gfNote ? gf : charOfLine(line);
		if (char == null) return true;
		var anims:Array<String> = play.singAnimations;
		return char.hasAnimation(anims[Std.int(Math.min(anims.length - 1, note.noteData))] + '-alt');
	}

	// ------------------------------------------------------------------ notas
	override function goodNoteHit(note:Note)
	{
		play.camZooming = true; // en Codename cualquier nota activa los "bops"
	}

	override function opponentNoteHit(note:Note)
	{
		play.camZooming = true;
	}

	// ------------------------------------------------------------------ eventos
	static function num(value:Dynamic, ?fallback:Float = 0):Float
	{
		if (value == null) return fallback;
		var parsed:Float = Std.parseFloat(Std.string(value));
		return Math.isNaN(parsed) ? fallback : parsed;
	}

	/** Duracion de N pasos (los tweens de Codename se miden en pasos). */
	function stepTime(steps:Dynamic):Float
		return Conductor.stepCrochet / 1000 * num(steps, 4) / play.playbackRate;

	/** CoolUtil.flxeaseFromString de Codename: "circ" + "Out" = circOut; "linear" = lineal. */
	static function easeOf(name:Dynamic, type:Dynamic):Float->Float
	{
		var ease:String = name == null ? 'linear' : Std.string(name);
		if (ease.toLowerCase() == 'linear') return FlxEase.linear;
		return LuaUtils.getTweenEaseByString(ease + (type == null ? '' : Std.string(type)));
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName == 'Change Character')
		{
			lockedChars = [];
			return;
		}
		if (!eventName.startsWith(eventPrefix)) return;
		var params:Array<Dynamic> = parseParams(value1);
		var name:String = eventName.substr(eventPrefix.length);

		switch (name)
		{
			case 'Camera Movement':
				stopCameraTween();
				cameraTarget = Std.int(num(params[0], playerLine));
				focusOffset.set(num(params[5]), num(params[6]));
				if (cameraFrozen) return;
				updateCamera();
				if (params.length > 1 && params[1] == false) snapCamera(); // solo si lo pide: [linea] a secas se desliza
				else if (params[3] != null && params[3] != 'CLASSIC') tweenCamera(params[2], params[3], params[4]);

			case 'Camera Position':
				stopCameraTween();
				cameraTarget = -1;
				if (cameraFrozen) return;
				var x:Float = num(params[0]);
				var y:Float = num(params[1]);
				if (params[6] == true)
				{
					x += camFollow.x;
					y += camFollow.y;
				}
				camFollow.setPosition(x, y);
				if (params.length > 2 && params[2] == false) snapCamera();
				else if (params[4] != null && params[4] != 'CLASSIC') tweenCamera(params[3], params[4], params[5]);

			case 'Camera Zoom':
				cameraZoom(params);

			case 'Add Camera Zoom':
				if (ClientPrefs.data.camZooms) (params[1] == 'camHUD' ? camHUD : camGame).zoom += num(params[0]);

			case 'Camera Bop':
				if (ClientPrefs.data.camZooms)
				{
					camGame.zoom += num(params[0]) * bopStrength;
					camHUD.zoom += num(params[0]) * bopStrength;
				}

			case 'Camera Modulo Change':
				bopInterval = num(params[0], 4);
				bopStrength = num(params[1], 1);
				if (params[2] != null) bopEvery = switch (Std.string(params[2]).toUpperCase())
				{
					case 'STEP': 'STEP';
					case 'MEASURE': 'MEASURE';
					default: 'BEAT';
				}
				if (params[3] != null) bopOffset = num(params[3]);
				lastBop = Math.NaN;

			case 'Camera Flash':
				var cam:FlxCamera = params[3] == 'camHUD' ? camHUD : camGame;
				var color:FlxColor = Std.int(num(params[1], -1));
				if (params[0] == true) // al reves: fundido a ese color y, al acabar, de golpe fuera
					cam.fade(color, stepTime(params[2]), false, function() cam._fxFadeAlpha = 0, true);
				else if (ClientPrefs.data.flashing)
				{
					var tweaked:{color:FlxColor, time:Float} = flashTweak(cam, color, stepTime(params[2]));
					cam.flash(tweaked.color, tweaked.time, null, true);
				}

			case 'Scroll Speed Change':
				if (play.songSpeedType == 'constant') return;
				if (speedTween != null) speedTween.cancel();
				speedTween = null;
				var speed:Float = num(params[1], 1) * ClientPrefs.getGameplaySetting('scrollspeed');
				if (params[5] == true) speed *= play.songSpeed;
				if (params[0] == false) play.songSpeed = speed;
				else speedTween = FlxTween.num(play.songSpeed, speed, stepTime(params[2]), {ease: easeOf(params[3], params[4])},
					function(v:Float) play.songSpeed = v);

			case 'Alt Animation Toggle':
				var line:Int = Std.int(num(params[2]));
				var char:Character = charOfLine(line);
				altAnims.set(line, params[0] == true);
				if (char == null) return;
				char.idleSuffix = params[1] == true ? '-alt' : '';
				char.recalculateDanceIdle();

			case 'Play Animation':
				var char:Character = charOfLine(Std.int(num(params[0])));
				var anim:String = Std.string(params[1]);
				if (char == null || !char.hasAnimation(anim)) return;
				char.playAnim(anim, params[2] == true);
				char.specialAnim = true; // NONE: dura hasta acabar (las notas si la cortan)
				if (params[3] == 'LOCK' && !lockedChars.contains(char)) lockedChars.push(char);

			case 'BPM Change' | 'Continuous BPM Change' | 'Time Signature Change':
				// ya van en las secciones del chart (tools/ports/codename.py)

			default:
				codenameEvent(name, params, strumTime);
		}
	}

	/**
	 * Los parametros de un evento (JSON en value1) en un Array<Dynamic> de verdad (18/11/2026). El array que devuelve
	 * haxe.Json.parse en hxcpp, leido mas alla de su final, no daba null sino 0 (y una copia en otro Array<Dynamic>
	 * tampoco): un "Camera Movement" [1] a secas (los charts de Gorefield y Dustin') parecia pedir un tween
	 * (params[3] != null), le quitaba el objetivo a la camara y esta dejaba de seguir a los personajes (antes lo tapaba
	 * el salto de params[1] == false, que tambien salia true). Se rellena con null hasta PARAM_SLOTS: los que faltan
	 * valen null, como en Codename.
	 */
	static inline final PARAM_SLOTS:Int = 16;

	public static function parseParams(value:String):Array<Dynamic>
	{
		var parsed:Dynamic = try haxe.Json.parse(value) catch (e:Dynamic) null;
		var out:Array<Dynamic> = [];
		if (parsed != null && Std.isOfType(parsed, Array))
		{
			var list:Array<Dynamic> = parsed;
			for (item in list) out.push(item);
		}
		while (out.length < PARAM_SLOTS) out.push(null);
		return out;
	}

	/** Eventos propios del mod (los que no son de Codename). */
	function codenameEvent(name:String, params:Array<Dynamic>, strumTime:Float) {}

	function snapCamera()
	{
		if (camGame.target != null) camGame.snapToTarget();
	}

	function tweenCamera(steps:Dynamic, ease:Dynamic, type:Dynamic)
	{
		camGame.target = null; // followEnabled = false mientras dura
		cameraTween = FlxTween.tween(camGame.scroll, {x: camFollow.x - camGame.width * 0.5, y: camFollow.y - camGame.height * 0.5}, stepTime(steps),
			{ease: easeOf(ease, type), onComplete: function(_)
			{
				if (!cameraFrozen) camGame.target = camFollow;
				cameraTween = null;
			}});
	}

	function stopCameraTween()
	{
		if (cameraTween == null) return;
		cameraTween.cancel();
		cameraTween = null;
		if (!cameraFrozen) camGame.target = camFollow;
	}

	/** Deja la camara quieta donde se diga (o la vuelve a soltar con freeze = false). */
	function freezeCamera(freeze:Bool, ?scrollX:Float, ?scrollY:Float)
	{
		stopCameraTween();
		cameraFrozen = freeze;
		camGame.target = freeze ? null : camFollow;
		if (freeze && scrollX != null) camGame.scroll.set(scrollX, scrollY == null ? 0 : scrollY);
	}

	/** "Camera Zoom": [tween?, zoom, camara, pasos, ease, tipo, 'direct'|'stage', multiplicativo]. */
	function cameraZoom(params:Array<Dynamic>)
	{
		var hudCam:Bool = params[2] == 'camHUD';
		var cam:FlxCamera = hudCam ? camHUD : camGame;
		var zoom:Float = num(params[1], 1) * (params[6] == 'stage' ? stageZoom : 1);
		if (params[7] == true) zoom *= cam.zoom;
		if (hudCam)
		{
			// Psych devuelve el HUD a 1 por su cuenta: solo el cambio inmediato o el tween
			if (params[0] == false || params[4] == 'CLASSIC') camHUD.zoom = zoom;
			else FlxTween.tween(camHUD, {zoom: zoom}, stepTime(params[3]), {ease: easeOf(params[4], params[5])});
			return;
		}
		if (zoomTween != null) zoomTween.cancel();
		zoomTween = null;
		tweenZoom = false;
		if (params[0] == false)
		{
			camGame.zoom = zoom;
			play.defaultCamZoom = zoom;
		}
		else if (params[4] == 'CLASSIC') play.defaultCamZoom = zoom;
		else
		{
			tweenZoom = true;
			zoomTween = FlxTween.tween(camGame, {zoom: zoom}, stepTime(params[3]), {ease: easeOf(params[4], params[5]), onComplete: function(_)
			{
				play.defaultCamZoom = zoom;
				tweenZoom = false;
				zoomTween = null;
			}});
		}
	}

	/**
	 * Sin camara lenta (30/12/2026, el, para Gorefield y Bikini Horrors; antes, solo Friday Night Dustin', que lleva lo suyo): el paso fijo de flixel frenaba camara,
	 * fundidos y ataques si no se llegaba a los FPS puestos. En Codename van siempre a la hora de la musica. Lo llama el escenario en `createPost`.
	 */
	function ownClock()
	{
		if (!FlxG.fixedTimestep) return;
		FlxG.fixedTimestep = false;
		clockFreed = true;
	}

	override function destroy()
	{
		if (clockFreed) FlxG.fixedTimestep = true;
		clockFreed = false;
		if (focusOffset != null) focusOffset.put();
		super.destroy();
	}
}
