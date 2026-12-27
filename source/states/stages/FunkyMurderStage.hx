package states.stages;

import objects.Character;
import objects.Note;
import objects.Note.EventNote;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Funky Murder Night (mod de Codename Engine 1.0.1; tools/ports/funky_murder_night.py): Space Girl, Mortal Dash y Red
 * Terror. Escenarios 'fmn-murder-drones', 'fmn-vground' y 'fmn-doll-house'. Hereda la camara y los eventos de Codename de
 * CodenameStage y anade lo de los scripts del mod. Configuracion en data/<cancion>/fmn.json.
 *
 *  - Fondo: el <sprite> del XML del escenario (Codename lo escala desde su centro), reducido hasta lo que se ve.
 *  - songs/HideCombo.hx: sin calificaciones ni combo en pantalla.
 *  - songs/<cancion>/scripts/intro_zoom.hx: la camara empieza a 1,05 y, al llegar la musica al 0, el zoom por defecto
 *    baja al del escenario en N pasos (smootherStepInOut). Solo cambia el zoom por defecto: la camara lo sigue cuando
 *    ya esta en marcha (desde la primera nota, como en Codename).
 *  - songs/<cancion>/scripts/HoldCode.hx (Mortal Dash y Red Terror): mientras se mantiene una nota larga, el personaje
 *    y su flecha se quedan congelados en el fotograma en que estan; los suelta el final de la nota o un fallo.
 *  - Golpes de camara de Codename 1.0: uno por compas, y el compas lo marcan "Time Signature Change" ([numerador,
 *    denominador]: el mod los usa para golpear cada 1, 2 o 4 pulsos, o nunca con 99999) y el beatsPerMeasure de
 *    meta.json. "Camera Bop" [fuerza]: un golpe suelto de 0,015 x fuerza en camGame y 0,03 x fuerza en camHUD.
 *  - Eventos de data/events/: "Shake Camera" [camara, segundos, intensidad], "Camera Fade" [fundido de entrada?, color,
 *    pasos] (en el script siempre camGame), "Cinematic Bars" (de trferret: barras negras en una camara entre el juego y
 *    el HUD, [tipo, ancho, alto, color, tween?, pasos, ease, tipo de ease]), "blackwhite" [on] (escala de grises en
 *    camGame y camHUD, shaders/fmn-grayscale.frag) y "Middle Focus" [pasos, ease, tipo, strumline 1, strumline 2]
 *    (camara al punto medio de las dos).
 *
 * `fmn.json` -> `noHeal` (Mortal Dash, 21/12/2026): la barra empieza llena y las notas no curan; solo se puede perder.
 *
 * Ojo: nada de campos con valor inicial (create() se llama desde el constructor de BaseStage).
 */
@:access(states.PlayState)
@:access(flixel.FlxCamera)
class FunkyMurderStage extends CodenameStage
{
	var config:Dynamic;
	var background:FlxSprite;

	// zoom de entrada
	var introEndZoom:Float;
	var introStarted:Bool;
	var introTween:FlxTween;

	// golpes por compas: [tiempo ms, pulsos por compas] de cada cambio de compas (eventPushed) y, ya con el BPM de la
	// cancion, [tiempo ms, pulso, compas, pulsos por compas] (buildSignatures)
	var signatureChanges:Array<Array<Float>>;
	var signatures:Array<Array<Float>>;

	// notas largas que congelan
	var holdFreeze:Bool;
	var frozenChars:Map<Character, Bool>;
	var frozenStrums:Map<StrumNote, Bool>;

	// barras de cine
	var cinematicCam:FlxCamera;
	var bars:Array<FlxSprite>;

	var grayscale:ErrorHandledRuntimeShader;
	var grayscaleOn:Bool;

	override function create()
	{
		super.create();
		config = loadConfig(songName);
		playerLine = 1;
		opponentLine = 0;
		cameraTarget = 0;
		stageZoom = CodenameStage.num(config.stageZoom, 1.05);
		substates.GameOverSubstate.centeredZoom = 0.7;
		bopEvery = 'MEASURE';
		bopInterval = 1;
		holdFreeze = config.holdFreeze == true;
		frozenChars = new Map();
		frozenStrums = new Map();
		introStarted = false;
		grayscaleOn = false;
		bars = [];
		signatureChanges = [[0, CodenameStage.num(config.beatsPerMeasure, 4)]];
		signatures = null;

		var bg:Dynamic = config.background;
		if (bg != null)
		{
			background = new FlxSprite(CodenameStage.num(bg.x), CodenameStage.num(bg.y)).loadGraphic(Paths.image(bg.image));
			background.scale.set(CodenameStage.num(bg.scaleX, 1), CodenameStage.num(bg.scaleY, 1));
			background.antialiasing = ClientPrefs.data.antialiasing;
			add(background);
		}
	}

	/** data/<cancion>/fmn.json (vacio si no existe). */
	static function loadConfig(song:String):Dynamic
	{
		var path:String = 'data/$song/fmn.json';
		if (!Paths.fileExists(path, TEXT)) return {};
		return haxe.Json.parse(Paths.getTextFromFile(path));
	}

	override function createPost()
	{
		super.createPost();
		// HideCombo.hx
		play.showRating = false;
		play.showComboNum = false;
		play.showCombo = false;
		// Mortal Dash (21/12/2026, W3): sin curacion y con la vida llena. Las notas no curan (ni las largas) y los fallos de una cancion
		// donde no se puede curar quitan la mitad con la carta naranja. Los objetos que curan (cereal, bayas, Paracetamol...) si valen.
		if (config.noHeal == true)
		{
			play.healthGain = 0;
			play.noHealing = true;
			play.health = 2;
		}
		// angle="" del hueco en el XML del escenario (BF-Drone en el de Uzi)
		boyfriend.angle = CodenameStage.num(config.bfAngle);
		dad.angle = CodenameStage.num(config.dadAngle);
		// flechas donde las pone el chart (strumLinePos); con middlescroll, las de Psych
		if (!ClientPrefs.data.middleScroll)
		{
			var ratios:Dynamic = config.strumRatios;
			layoutStrums(play.playerStrums, true, ratios != null ? CodenameStage.num(ratios.player, 0.75) : 0.75);
			layoutStrums(play.opponentStrums, false, ratios != null ? CodenameStage.num(ratios.opponent, 0.25) : 0.25);
		}
		// intro_zoom.hx (postCreate): zoom de entrada 1,05
		introEndZoom = play.defaultCamZoom;
		play.defaultCamZoom = 1.05;
		camGame.zoom = 1.05;
		updateCamera();
		camGame.snapToTarget();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (!introStarted && play.startedCountdown && Conductor.songPosition >= 0)
		{
			introStarted = true;
			var steps:Float = CodenameStage.num(config.introSteps, 10);
			introTween = FlxTween.num(1.05, introEndZoom, Conductor.stepCrochet * steps / 1000 / play.playbackRate,
				{ease: FlxEase.smootherStepInOut, onComplete: function(_) introTween = null}, function(v:Float) play.defaultCamZoom = v);
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (!holdFreeze) return;
		for (char => frozen in frozenChars) if (char != null && char.animation != null) char.animation.paused = frozen;
		for (strum => frozen in frozenStrums) if (strum != null && strum.animation != null) strum.animation.paused = frozen;
	}

	// ------------------------------------------------------------------ golpes por compas
	/** Compas (con decimales) de un tiempo de la cancion: el del ultimo cambio + los pulsos desde el / pulsos por compas. */
	function measureAt(time:Float):Float
	{
		if (signatures == null) buildSignatures();
		var sig:Array<Float> = signatures[0];
		for (s in signatures)
		{
			if (s[0] > time) break;
			sig = s;
		}
		var beat:Float = time / Conductor.crochet;
		return sig[2] + (beat - sig[1]) / sig[3];
	}

	/** El mod no cambia de BPM: pulso = tiempo / crochet. */
	function buildSignatures()
	{
		signatures = [];
		var last:Array<Float> = null;
		for (change in signatureChanges)
		{
			var beat:Float = change[0] / Conductor.crochet;
			var measure:Float = last == null ? 0 : last[2] + (beat - last[1]) / last[3];
			last = [change[0], beat, measure, change[1]];
			signatures.push(last);
		}
	}

	override function updateBops()
	{
		if (!play.camZooming || !play.startedCountdown) return;
		var measure:Float = Math.floor(measureAt(Conductor.songPosition));
		if (measure == lastBop) return;
		var first:Bool = Math.isNaN(lastBop);
		lastBop = measure;
		if (!first) bop(bopStrength); // Codename golpea al cambiar de compas, no al ponerse en marcha
	}

	// ------------------------------------------------------------------ notas largas que congelan (HoldCode.hx)
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		holdHit(note);
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		holdHit(note);
	}

	function holdHit(note:Note)
	{
		if (!holdFreeze || note.noteType == 'No Animation') return;
		var char:Character = charOfLine(note.mustPress ? playerLine : opponentLine);
		var strum:StrumNote = (note.mustPress ? play.playerStrums : play.opponentStrums).members[note.noteData];
		var isEnd:Bool = note.animation.curAnim != null && note.animation.curAnim.name.endsWith('holdend');
		if (char != null)
		{
			if (note.isSustainNote) frozenChars.set(char, true);
			if (isEnd) frozenChars.set(char, false);
		}
		if (strum != null)
		{
			if (note.isSustainNote) frozenStrums.set(strum, true);
			if (isEnd) frozenStrums.set(strum, false);
		}
	}

	override function noteMiss(note:Note)
	{
		if (!holdFreeze) return;
		if (boyfriend != null) frozenChars.set(boyfriend, false);
		var strum:StrumNote = play.playerStrums.members[note.noteData];
		if (strum != null) frozenStrums.set(strum, false);
	}

	// ------------------------------------------------------------------ eventos
	override function eventPushed(event:EventNote)
	{
		super.eventPushed(event);
		switch (event.event)
		{
			case 'CNE Time Signature Change':
				var p:Array<Dynamic> = CodenameStage.parseParams(event.value1);
				var num:Float = CodenameStage.num(p[0], 4);
				var den:Float = CodenameStage.num(p[1], 4);
				var change:Array<Float> = [event.strumTime, Math.max(0.0001, num * 4 / den)];
				// uno en el mismo instante que otro lo sustituye
				var i:Int = signatureChanges.length;
				while (i-- > 0) if (signatureChanges[i][0] == event.strumTime) signatureChanges.splice(i, 1);
				signatureChanges.push(change);
				signatureChanges.sort(function(a, b) return a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0);
				signatures = null;
			case 'CNE Cinematic Bars':
				if (cinematicCam == null) createBars();
			case 'CNE blackwhite':
				if (grayscale == null) grayscale = makeShader('fmn-grayscale');
		}
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName == eventPrefix + 'Camera Bop')
		{
			var p:Array<Dynamic> = CodenameStage.parseParams(value1);
			var strength:Float = CodenameStage.num(p[0], 1);
			if (ClientPrefs.data.camZooms)
			{
				camGame.zoom += bopGameZoom * strength;
				camHUD.zoom += bopHudZoom * strength;
			}
			return;
		}
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
	}

	override function codenameEvent(name:String, params:Array<Dynamic>, strumTime:Float)
	{
		switch (name)
		{
			case 'Shake Camera':
				var cam:FlxCamera = params[0] == 'camHUD' ? camHUD : params[0] == 'camGame' ? camGame : null;
				if (cam != null) cam.shake(CodenameStage.num(params[2], 0.05), CodenameStage.num(params[1], 0.5), null, true);

			case 'Camera Fade':
				// el script usa siempre "camera" (camGame), diga lo que diga el parametro de la camara
				camGame.fade(Std.int(CodenameStage.num(params[1], 0xFF000000)), stepTime(params[2]), params[0] == true, null, true);

			case 'Cinematic Bars':
				cinematicBars(params);

			case 'blackwhite':
				if (grayscale == null) return;
				var on:Bool = params[0] == true;
				if (on == grayscaleOn) return;
				grayscaleOn = on;
				setCameraShaders(camGame, on ? [grayscale] : null);
				setCameraShaders(camHUD, on ? [grayscale] : null);

			case 'Middle Focus':
				var a:Character = charOfLine(Std.int(CodenameStage.num(params[3], 1)));
				var b:Character = charOfLine(Std.int(CodenameStage.num(params[4], 0)));
				if (a == null || b == null) return;
				stopCameraTween();
				var pa:FlxPoint = codenameCamPos(a);
				var pb:FlxPoint = codenameCamPos(b);
				cameraTarget = -1;
				if (cameraFrozen)
				{
					pa.put();
					pb.put();
					return;
				}
				camFollow.setPosition(FlxMath.lerp(pa.x, pb.x, 0.5), FlxMath.lerp(pa.y, pb.y, 0.5));
				pa.put();
				pb.put();
				if (params[1] != null && params[1] != 'CLASSIC') tweenCamera(params[0], params[1], params[2]);
		}
	}

	// ------------------------------------------------------------------ barras de cine (Cinematic Bars.hx)
	function createBars()
	{
		// camara entre el juego y el HUD; su zoom es el que tenia camGame al crearla en el mod (1,05: intro_zoom.hx)
		cinematicCam = new FlxCamera();
		cinematicCam.bgColor = FlxColor.TRANSPARENT;
		cinematicCam.zoom = 1.05;
		FlxG.cameras.remove(camHUD, false);
		FlxG.cameras.remove(camOther, false);
		FlxG.cameras.add(cinematicCam, false);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camOther, false);
		// arriba, abajo, izquierda, derecha
		var sizes:Array<Array<Int>> = [[FlxG.width * 2, FlxG.height], [FlxG.width * 2, FlxG.height], [FlxG.width, FlxG.height * 2],
			[FlxG.width, FlxG.height * 2]];
		var spots:Array<Array<Float>> = [[0, -FlxG.height], [0, FlxG.height], [-FlxG.width, 0], [FlxG.width, 0]];
		for (i in 0...4)
		{
			var bar:FlxSprite = new FlxSprite(spots[i][0], spots[i][1]).makeGraphic(sizes[i][0], sizes[i][1], FlxColor.WHITE);
			bar.color = FlxColor.BLACK;
			bar.cameras = [cinematicCam];
			bars.push(bar);
			add(bar);
		}
	}

	function cinematicBars(p:Array<Dynamic>)
	{
		if (cinematicCam == null) createBars();
		var vertical:Bool = p[0] == 'Top + Bottom';
		if (!vertical && p[0] != 'Left + Right') return;
		var first:FlxSprite = vertical ? bars[0] : bars[2];
		var second:FlxSprite = vertical ? bars[1] : bars[3];
		var size:Float = CodenameStage.num(vertical ? p[2] : p[1]);
		var color:FlxColor = Std.int(CodenameStage.num(p[3], 0xFF000000));
		first.color = second.color = color;
		var prop:String = vertical ? 'y' : 'x';
		var full:Float = vertical ? FlxG.height : FlxG.width;
		var a:Dynamic = {};
		var b:Dynamic = {};
		Reflect.setField(a, prop, -full + size);
		Reflect.setField(b, prop, full - size);
		if (p[4] == false)
		{
			FlxTween.cancelTweensOf(first);
			FlxTween.cancelTweensOf(second);
			Reflect.setProperty(first, prop, -full + size);
			Reflect.setProperty(second, prop, full - size);
		}
		else if (p[6] != null)
		{
			FlxTween.cancelTweensOf(first);
			FlxTween.cancelTweensOf(second);
			var time:Float = stepTime(p[5] == null ? 4 : p[5]);
			var ease = CodenameStage.easeOf(p[6], p[7]);
			FlxTween.tween(first, a, time, {ease: ease});
			FlxTween.tween(second, b, time, {ease: ease});
		}
	}

	override function destroy()
	{
		if (introTween != null) introTween.cancel();
		for (bar in bars) FlxTween.cancelTweensOf(bar);
		super.destroy();
	}
}
