package states.stages;

import objects.Character;
import objects.Note;
import psychlua.LuaUtils;
import states.stages.objects.SonicHUD;
import states.stages.objects.SonicLyrics;
import states.stages.objects.SonicRatings;
import states.stages.objects.SonicSplashes;
import states.stages.objects.SonicSplashes.SonicSplashStyle;

/**
 * Lo comun de las canciones de Vs Sonic.exe (carpeta sanic: un Psych 1.0.4 modificado y compilado).
 * Es el port de lo que su motor hacia por dentro y de sus scripts globales:
 *  - GameplayCamera: data/<cancion>/cameraSettings.json da el punto de camara de cada lado
 *    (BFx/BFy, DADx/DADy, GFx/GFy), un punto medio (MiddleX/MiddleY con MiddleZoom) que enciende el
 *    evento "cameracenter", y cuanto se asoma la camara hacia la flecha que canta cada uno
 *    (OffsetsBF/OffsetsDAD/OffsetsGF; los cambia "Set Character Offset").
 *  - "Tween Camera Zoom" (contents/custom_events): con "zoom, true" hace un tween del zoom y el zoom
 *    por defecto lo sigue; sin "true", cambia el zoom por defecto.
 *  - El zoom sin eventos: MiddleZoom con el plano centrado y OGZoom sin el. "cameracenter", al encender y al apagar,
 *    vuelve a ese zoom (GameplayCamera.update de su exe, leido el 25/12/2026).
 *  - "Tweening Camera": tween del desplazamiento de la camara (camGame.targetOffset).
 *  - Lo que cada cancion cambia de la camara desde dentro del exe, sin guion ni evento: `cueAt`, `stepSpeed` y `sectionZoom`.
 *  - HealthStuff.lua: cada nota (no sostenida) del rival quita vida mientras quede el doble de ese
 *    dano; "Change Health Damage" lo cambia (por defecto 0.007).
 *  - customHealthBar.lua (SonicHUD), "Normal Lyrics" (SonicLyrics) y noteSplashGlobal.lua
 *    (SonicSplashes). Cada cancion elige su marco de la barra con hudFrame/hudFrameOffset ('' = barra
 *    sin marco, null = sin barra del mod) y sus splashes con splashSkin/splashHoldSkin (estilo normal)
 *    o con splashStyle (otro estilo, p. ej. SonicSplashes.blood()).
 *  - custom_events/Flash.lua (global del mod): v1 = "color, segundos", v2 = camara (game, camHUD...).
 *  - Lo que su motor pinta por su cuenta, visto en los videos de todas (28/12/2026): el letrero y el combo entre las flechas
 *    (SonicRatings), sin barra de tiempo y con las notas largas opacas.
 *  - Su menu de pausa (SonicPauseSubState), con el Sonic en miniatura de pauseMini (null = el de la cancion).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
class SonicStage extends BaseStage
{
	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	// HUD, letras y splashes (se crean en createPost)
	var hud:SonicHUD;
	var lyrics:SonicLyrics;
	var splashes:SonicSplashes;
	var ratings:SonicRatings;
	/** Marco de la barra de vida (hud/hud_<...> del mod) y su posicion respecto a ella; '' = sin marco. */
	var hudFrame:String;
	var hudFrameOffset:FlxPoint;
	/** Texturas de los splashes (sonic_exe/splashes/<splashSkin> y holds/<splashHoldSkin>). */
	var splashSkin:String;
	var splashHoldSkin:String;
	/** Otro estilo de splashes (null = el normal con splashSkin y splashHoldSkin). */
	var splashStyle:SonicSplashStyle;
	/** Sonic en miniatura de la pausa (sonic_exe/pause/mini/<pauseMini>); null = el de la cancion. */
	var pauseMini:String;

	// GameplayCamera
	var bfCam:FlxPoint;
	var dadCam:FlxPoint;
	var gfCam:FlxPoint;
	var middleCam:FlxPoint;
	var middleZoom:Float;
	/** El zoom de la cancion fuera del plano centrado (OGZoom). */
	var ogZoom:Float;
	/** El zoom que toca al acabar un "Tween Camera Zoom", si algo lo ha cambiado a mitad; NaN = donde acabe. */
	var zoomAfterTween:Float;
	var cameraCenter:Bool;
	var offsetBF:Float;
	var offsetDad:Float;
	var offsetGF:Float;

	// Tween Camera Zoom / Tweening Camera
	var tweenCamZoom:Bool;
	var zoomTween:FlxTween;
	var offsetTween:FlxTween;

	// HealthStuff.lua
	var healthDamage:Float;

	/** x de cuatro flechas repartidas a lo ancho (la cuenta de los guiones del mod: flechas de 112 y 50 px entre ellas). */
	public static final SPREAD_X:Array<Float> = [241, 403, 765, 926];
	/** Sitio y alfa normales de los ocho receptores (`rememberStrums`); null = todavia no existen. */
	var homeStrumX:Array<Float>;
	var homeStrumY:Array<Float>;
	var homeStrumAlpha:Array<Float>;
	/** Las dos franjas de "Cinematics (With HUD)" y la hoja de "FlashCamera"; se crean la primera vez. */
	var cinemaBars:Array<FlxSprite>;
	var flashSheet:FlxSprite;
	/** `OverrideZoom` del motor del mod: un "Tween Camera Zoom" manda sobre el zoom del plano hasta el siguiente `restZoom`. */
	var overrideZoom:Bool;

	/**
	 * Retoques de camara que no estan en los guiones del mod sino en su exe, en pasos fijos de la cancion (una clase por escenario con su
	 * onStepHit, leida el 28/12/2026): puntos, zooms y plano centrado. En orden de pasos; se apuntan con `cueAt`.
	 */
	var cues:Array<{step:Int, run:Void->Void}>;
	/** La velocidad de la camara en cada paso, si el exe la pone en todos (null = mandan los eventos del chart). */
	var stepSpeed:Int->Float;
	/** OGZoom de cada compas: [canta BF, canta el rival] (null = el mismo siempre). Es el onSectionHit del exe. */
	var sectionZoom:Array<Float>;
	var cueStep:Int;

	/** Lo que dice cameraSettings.json de la cancion (null = no lo tiene). */
	var cameraSettings:Dynamic;
	/** `cpuAssist`: hay un trozo en marcha en el que las notas se tocan solas, y si el bot ya estaba puesto antes. */
	var assisting:Bool;
	var botBefore:Bool;

	override function create()
	{
		bfCam = FlxPoint.get();
		dadCam = FlxPoint.get();
		gfCam = FlxPoint.get();
		middleCam = FlxPoint.get();
		middleZoom = ogZoom = defaultCamZoom;
		zoomAfterTween = Math.NaN;
		cameraCenter = false;
		offsetBF = offsetDad = offsetGF = 25;
		tweenCamZoom = false;
		healthDamage = 0.007;
		hasCameraSettings = false;
		hudFrame = null;
		hudFrameOffset = FlxPoint.get(-190, -75);
		splashSkin = 'noteSplashes';
		splashHoldSkin = 'noteSplashesHOLD';
		splashStyle = null;
		pauseMini = null;
		cameraSettings = null;
		assisting = botBefore = overrideZoom = false;
		cues = [];
		stepSpeed = null;
		sectionZoom = null;
		cueStep = -1;
		homeStrumX = homeStrumY = homeStrumAlpha = null;
		cinemaBars = null;
		flashSheet = null;
		loadCameraSettings();
	}

	function loadCameraSettings()
	{
		var path:String = 'data/${songName}/cameraSettings.json';
		if (!Paths.fileExists(path, openfl.utils.AssetType.TEXT)) return;
		var json:Dynamic = cameraSettings = haxe.Json.parse(Paths.getTextFromFile(path));
		inline function num(field:String, fallback:Float):Float
		{
			var value:Dynamic = Reflect.field(json, field);
			return value != null ? value : fallback;
		}
		bfCam.set(num('BFx', 0), num('BFy', 0));
		dadCam.set(num('DADx', 0), num('DADy', 0));
		gfCam.set(num('GFx', 0), num('GFy', 0));
		middleCam.set(num('MiddleX', 0), num('MiddleY', 0));
		middleZoom = num('MiddleZoom', defaultCamZoom);
		offsetBF = num('OffsetsBF', 25);
		offsetDad = num('OffsetsDAD', 25);
		offsetGF = num('OffsetsGF', 25);
		play.defaultCamZoom = ogZoom = num('OGZoom', defaultCamZoom);
		camGame.angle = num('Angle', 0);
		hasCameraSettings = true;
	}

	var hasCameraSettings:Bool;

	/**
	 * El plano del principio de cameraSettings.json: centrado ("MiddleCamera", hasta el primer "cameracenter false"), sin el bote de cada
	 * compas ("AutoZoomBump": false) y con el zoom de su plano, menos con "OverrideZoom" (Triple Trouble), que se queda con el de la cancion.
	 */
	function useStartPlan()
	{
		cameraCenter = cameraSettings.MiddleCamera == true;
		if (cameraSettings.AutoZoomBump == false) play.camZoomingMult = 0;
		if (cameraSettings.OverrideZoom != true) restZoom();
	}

	/** El `cpuAssist` del motor del mod: mientras esta puesto, las notas de BF se tocan solas. */
	function cpuAssist(on:Bool)
	{
		if (on == assisting) return;
		assisting = on;
		if (on) botBefore = play.cpuControlled;
		play.cpuControlled = on || botBefore;
	}

	/** Una camara nueva por detras de todas las que hay (flixel 5.6 no tiene cameras.insert): se quitan y se vuelven a poner. */
	function cameraBehind():flixel.FlxCamera
	{
		var list = FlxG.cameras.list.copy();
		var drawn = [for (cam in list) @:privateAccess FlxG.cameras.defaults.contains(cam)];
		for (cam in list) FlxG.cameras.remove(cam, false);
		var back = new flixel.FlxCamera();
		FlxG.cameras.add(back, false);
		for (i => cam in list) FlxG.cameras.add(cam, drawn[i]);
		return back;
	}

	// ---------------------------------------------------------------- piezas que solo usan algunas canciones
	/** Guarda el sitio normal de los receptores, la primera vez que existen. */
	function rememberStrums():Bool
	{
		if (homeStrumX != null || play.strumLineNotes.length < 8) return false;
		var all = play.strumLineNotes.members;
		homeStrumX = [for (strum in all) strum.x];
		homeStrumY = [for (strum in all) ClientPrefs.data.downScroll ? FlxG.height - 150 : 50];
		homeStrumAlpha = [for (i in 0...8) i > 3 ? 1.0 : !ClientPrefs.data.opponentStrums ? 0.0 : ClientPrefs.data.middleScroll ? 0.35 : 1.0];
		return true;
	}

	/** Un tween de un receptor (0-3 el rival, 4-7 BF); corta los que tuviera en esas propiedades. */
	function moveStrum(i:Int, to:Dynamic, time:Float, ?ease:Float->Float)
	{
		var strum = play.strumLineNotes.members[i];
		if (strum == null) return;
		FlxTween.cancelTweensOf(strum, Reflect.fields(to));
		FlxTween.tween(strum, to, Math.max(0.001, time / play.playbackRate), {ease: ease});
	}

	static function animFrame(char:Character):Int
	{
		if (char == null || char.isAnimationNull()) return 0;
		return char.isAnimateAtlas ? char.atlas.anim.curFrame : char.animation.curAnim.curFrame;
	}

	/** `copy` hace lo mismo que `from`, fotograma a fotograma; `name` es la animacion que le toca. */
	static function copyAnim(copy:Character, from:Character, name:String)
	{
		if (!copy.hasAnimation(name)) return;
		if (copy.getAnimationName() != name) copy.playAnim(name, true);
		var frame:Int = animFrame(from);
		if (copy.isAnimateAtlas) copy.atlas.anim.curFrame = Std.int(Math.min(frame, copy.atlas.anim.length - 1));
		else if (copy.animation.curAnim != null) copy.animation.curAnim.curFrame = Std.int(Math.min(frame, copy.animation.curAnim.numFrames - 1));
		copy.holdTimer = 0;
	}

	/** "Set customCamera Position": v1 = bf, dad o middle; v2 = "x, y". */
	function customCameraPosition(value1:String, value2:String)
	{
		var pos:Array<String> = value2.split(',');
		var x:Float = Std.parseFloat(pos[0]);
		var y:Float = pos.length > 1 ? Std.parseFloat(pos[1]) : Math.NaN;
		if (Math.isNaN(x) || Math.isNaN(y)) return;
		switch (value1.trim().toLowerCase())
		{
			case 'bf' | 'boyfriend': bfCam.set(x, y);
			case 'gf' | 'girlfriend': gfCam.set(x, y);
			case 'middle': middleCam.set(x, y);
			default: dadCam.set(x, y);
		}
	}

	/** "Set customCamera Zoom": v1 = OGZoom o MiddleZoom. */
	function customCameraZoom(which:String, zoom:Float)
	{
		if (Math.isNaN(zoom)) return;
		if (which.trim() == 'MiddleZoom') middleZoom = zoom;
		else ogZoom = zoom;
		if (!overrideZoom) restZoom();
	}

	/** "Cinematics (With HUD)": v1 = segundos, v2 = alto de las franjas (0 = fuera). */
	function cinematics(value1:String, value2:String)
	{
		var time:Float = Std.parseFloat(value1);
		var distance:Float = Std.parseFloat(value2);
		if (Math.isNaN(time) || Math.isNaN(distance)) return;
		if (cinemaBars == null)
			cinemaBars = [for (y in [-350, FlxG.height])
			{
				var bar:FlxSprite = new FlxSprite(-110, y).makeGraphic(1500, 350, FlxColor.BLACK);
				bar.cameras = [camOther];
				add(bar);
				bar;
			}];
		for (i => bar in cinemaBars)
		{
			FlxTween.cancelTweensOf(bar, ['y']);
			FlxTween.tween(bar, {y: i == 0 ? -350 + distance : FlxG.height - distance}, Math.max(0.001, time / play.playbackRate),
				{ease: distance > 0 ? FlxEase.quadOut : FlxEase.quadIn});
		}
	}

	/** "FlashCamera": v1 = "color, alfa"; v2 = "segundos, mezcla". */
	function flashCamera(value1:String, value2:String)
	{
		if (!ClientPrefs.data.flashing) return;
		var first:Array<String> = value1.split(',');
		var second:Array<String> = value2.split(',');
		if (flashSheet == null)
		{
			flashSheet = fullBlock(camOther, FlxColor.WHITE, 0);
			add(flashSheet);
		}
		FlxTween.cancelTweensOf(flashSheet);
		var alpha:Float = first.length > 1 ? Std.parseFloat(first[1]) : 1;
		var time:Float = Std.parseFloat(second[0]);
		flashSheet.color = CoolUtil.colorFromString(first[0].trim());
		flashSheet.blend = LuaUtils.blendModeFromString(second.length > 1 ? second[1].trim() : 'normal');
		flashSheet.alpha = Math.isNaN(alpha) ? 1 : alpha;
		FlxTween.tween(flashSheet, {alpha: 0}, Math.isNaN(time) ? 1 : Math.max(0.001, time / play.playbackRate));
	}

	/** Un color que tapa entera la vista de una camara, sea cual sea su zoom. */
	function fullBlock(cam:flixel.FlxCamera, color:FlxColor, alpha:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, color);
		spr.scale.set(FlxG.width * 6, FlxG.height * 6);
		spr.updateHitbox();
		spr.screenCenter();
		spr.scrollFactor.set();
		spr.cameras = [cam];
		spr.alpha = alpha;
		return spr;
	}

	override function createPost()
	{
		if (hudFrame != null) hud = new SonicHUD(play, hudFrame, hudFrameOffset.x, hudFrameOffset.y);
		play.pauseMenuFactory = function() return new substates.SonicPauseSubState(pauseMini);
		lyrics = new SonicLyrics(play);
		splashes = new SonicSplashes(play, splashSkin, splashHoldSkin, splashStyle);
		ratings = new SonicRatings(play);

		// camFollow ya existe aqui (no en create): desde ahora la camara la lleva esta clase
		if (!hasCameraSettings) return;
		useStartPlan();
		play.isCameraOnForcedPos = true;
		updateCameraTarget();
		camGame.snapToTarget();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (hasCameraSettings && play.isCameraOnForcedPos) updateCameraTarget();
		if (tweenCamZoom) play.defaultCamZoom = camGame.zoom;
	}

	override function updatePost(elapsed:Float)
	{
		if (hud != null) hud.update(elapsed);
		if (splashes != null) splashes.update(elapsed);
		runCues(Conductor.songPosition);
		if (play.camZooming)
		{
			// PlayState ya ha dado su paso: con otro igual, la camara vuelve al doble de velocidad, como en el motor del mod
			var decay:Float = zoomDecay(elapsed);
			camGame.zoom = FlxMath.lerp(play.defaultCamZoom, camGame.zoom, decay);
			camHUD.zoom = FlxMath.lerp(1, camHUD.zoom, decay);
		}
	}

	/** Lo que baja un golpe de zoom en este fotograma con la velocidad de Psych; el mod va al doble (medido en sus videos, 29/12/2026). */
	inline function zoomDecay(elapsed:Float):Float
		return Math.exp(-elapsed * 3.125 * play.camZoomingDecay * play.playbackRate);

	/** Apunta un retoque de camara del exe en un paso de la cancion (en orden). */
	inline function cueAt(step:Int, run:Void->Void) cues.push({step: step, run: run});

	/**
	 * Los retoques que ya tocan. En el exe van despues de los eventos del chart de ese mismo paso (se ve en el Knuckles de Triple Trouble),
	 * asi que esperan un pelo; y con `time` se adelantan a los eventos de despues, para que al empezar a mitad salgan en su orden.
	 */
	function runCues(time:Float)
	{
		if (time < 0 || (cues.length < 1 && stepSpeed == null)) return;
		var step:Int = Math.floor(Conductor.getStep(time) - 0.15);
		while (cues.length > 0 && step >= cues[0].step) cues.shift().run();
		if (stepSpeed != null && step != cueStep && step >= 0) play.cameraSpeed = stepSpeed(step);
		cueStep = step;
	}

	/** El zoom del compas (`sectionZoom`), si manda el plano y no un "Tween Camera Zoom". */
	override function sectionHit()
	{
		super.sectionHit();
		if (sectionZoom == null) return;
		var section = PlayState.SONG.notes[play.curSection];
		ogZoom = section != null && section.mustHitSection ? sectionZoom[0] : sectionZoom[1];
		if (!overrideZoom) restZoom();
	}

	override function beatHit()
	{
		if (hud != null) hud.beatHit();
	}

	override function goodNoteHit(note:Note)
	{
		if (splashes != null) splashes.noteHit(note);
		if (ratings != null) ratings.hit(note);
	}

	override function noteMiss(note:Note)
	{
		if (splashes != null) splashes.noteMiss(note);
	}

	/** El punto al que mira la camara: el del lado que canta (o el medio) mas lo que se asoma hacia su flecha. */
	function updateCameraTarget()
	{
		var section = PlayState.SONG.notes[play.curSection];
		var target:FlxPoint;
		var singer:Character = null;
		var offset:Float = 0;
		if (cameraCenter)
			target = middleCam;
		else if (section != null && section.gfSection && gf != null)
		{
			target = gfCam;
			singer = gf;
			offset = offsetGF;
		}
		else if (section == null || section.mustHitSection)
		{
			target = bfCam;
			singer = boyfriend;
			offset = offsetBF;
		}
		else
		{
			target = dadCam;
			singer = dad;
			offset = offsetDad;
		}

		var x:Float = target.x;
		var y:Float = target.y;
		if (singer != null && offset != 0)
		{
			var anim:String = singer.getAnimationName();
			if (anim.startsWith('singLEFT')) x -= offset;
			else if (anim.startsWith('singDOWN')) y += offset;
			else if (anim.startsWith('singUP')) y -= offset;
			else if (anim.startsWith('singRIGHT')) x += offset;
		}
		camFollow.setPosition(x, y);
	}

	override function opponentNoteHit(note:Note)
	{
		if (!note.isSustainNote && play.health >= healthDamage * 2) play.drainHealth(healthDamage);
		if (splashes != null) splashes.noteHit(note);
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		runCues(strumTime);
		switch (eventName)
		{
			// la velocidad de cada paso manda sobre la del chart, que va antes en el mismo fotograma
			case 'Set Property' if (stepSpeed != null && value1.trim() == 'cameraSpeed'):
				play.cameraSpeed = stepSpeed(Math.floor(Conductor.getStep(strumTime) + 0.1));

			case 'Normal Lyrics':
				if (lyrics != null) lyrics.event(value1, value2);

			case 'Change Character':
				if (hud != null) hud.updateColors();

			case 'Tween Camera Zoom':
				tweenCameraZoom(value1, value2);

			case 'Tweening Camera':
				var pos:Array<String> = value1.split(',');
				var opts:Array<String> = value2.split(',');
				var x:Float = Std.parseFloat(pos[0]);
				var y:Float = pos.length > 1 ? Std.parseFloat(pos[1]) : Math.NaN;
				var time:Float = Std.parseFloat(opts[0]);
				if (Math.isNaN(x) || Math.isNaN(y) || Math.isNaN(time)) return;
				if (offsetTween != null) offsetTween.cancel();
				offsetTween = FlxTween.tween(camGame.targetOffset, {x: x, y: y}, time / play.playbackRate,
					{ease: LuaUtils.getTweenEaseByString(opts.length > 1 ? opts[1] : '')});

			case 'cameracenter':
				cameraCenter = value1.trim() == 'true';
				restZoom();

			case 'Set Character Offset':
				var value:Float = Std.parseFloat(value2.split(',')[0]);
				if (Math.isNaN(value)) return;
				switch (value1.toLowerCase().trim())
				{
					case 'bf' | 'boyfriend': offsetBF = value;
					case 'dad' | 'opponent': offsetDad = value;
					case 'gf' | 'girlfriend': offsetGF = value;
				}

			case 'Change Health Damage':
				var value:Float = Std.parseFloat(value1);
				if (!Math.isNaN(value)) healthDamage = value;

			case 'Flash':
				// Flash.lua: cameraFlash(v2 o 'game', color, segundos, true), solo con destellos activados
				if (!ClientPrefs.data.flashing) return;
				var parts:Array<String> = value1.replace(' ', '').split(',');
				var color:String = parts[0].length > 0 ? parts[0] : 'FFFFFF';
				var time:Float = parts.length > 1 ? Std.parseFloat(parts[1]) : 1;
				if (Math.isNaN(time)) time = 1;
				LuaUtils.cameraFromString(value2.trim().length > 0 ? value2.trim() : 'game').flash(CoolUtil.colorFromString(color), time, null, true);
		}
	}

	/** El zoom vuelve al del plano (centrado o no); si hay un tween en marcha, cuando acabe. */
	function restZoom()
	{
		var zoom:Float = cameraCenter ? middleZoom : ogZoom;
		overrideZoom = false;
		if (tweenCamZoom) zoomAfterTween = zoom;
		else play.defaultCamZoom = zoom;
	}

	/** "Tween Camera Zoom": v1 = "zoom" o "zoom, true" (con tween); v2 = "segundos, ease". */
	function tweenCameraZoom(value1:String, value2:String)
	{
		var parts:Array<String> = value1.split(',');
		var zoom:Float = Std.parseFloat(parts[0]);
		if (Math.isNaN(zoom)) return; // el chart de chaos tiene alguno con el texto de una letra: el mod no hacia nada
		if (zoomTween != null) zoomTween.cancel();
		zoomTween = null;
		zoomAfterTween = Math.NaN;
		overrideZoom = true;
		if (parts.length > 1 && parts[1].trim().length > 0)
		{
			var opts:Array<String> = value2.split(',');
			var time:Float = Std.parseFloat(opts[0]);
			if (Math.isNaN(time)) time = 0.001;
			tweenCamZoom = true;
			zoomTween = FlxTween.tween(camGame, {zoom: zoom}, time / play.playbackRate, {
				ease: LuaUtils.getTweenEaseByString(opts.length > 1 ? opts[1] : ''),
				onComplete: function(_)
				{
					play.defaultCamZoom = Math.isNaN(zoomAfterTween) ? camGame.zoom : zoomAfterTween;
					tweenCamZoom = false;
					zoomTween = null;
				}
			});
		}
		else
		{
			play.defaultCamZoom = zoom;
			tweenCamZoom = false;
		}
	}

	override function destroy()
	{
		for (point in [bfCam, dadCam, gfCam, middleCam, hudFrameOffset])
			if (point != null) point.put();
		if (hud != null) hud.destroy();
		super.destroy();
	}
}
