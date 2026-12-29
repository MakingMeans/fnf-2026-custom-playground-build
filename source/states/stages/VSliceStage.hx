package states.stages;

import backend.StageData;
import flixel.FlxBasic;
import objects.Character;
import objects.Note;
import objects.Note.EventNote;
import openfl.display.BlendMode;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Base de los escenarios portados de mods de V-Slice (Funkin' 0.5-0.9; 18/12/2026). El chart y el escenario los pasa
 * tools/ports/vslice.py; esta clase hace lo que en V-Slice hace el motor:
 *  - Props del escenario (`vslice.props` del JSON del escenario): imagen o color, animaciones, scroll, alpha, blend y
 *    `danceEvery` (los que bailan reinician su "idle", o alternan danceLeft/danceRight, cada N pulsos). Despues se
 *    ordena todo (props y personajes) por zIndex, como V-Slice (el rival puede ir delante de BF).
 *  - Camara de V-Slice: la seccion del chart no la mueve. "FocusCamera" (personaje 0 = BF, 1 = rival, 2 = GF o -1 =
 *    punto fijo, mas x/y; CLASSIC = seguimiento normal, INSTANT = salto, o tween de N pasos con su curva),
 *    "ZoomCamera" (direct = zoom tal cual, stage = por el del escenario) y "SetCameraBop" (cada N pulsos, con desfase
 *    y fuerza). El zoom es el de V-Slice: base x golpe, y el golpe vuelve a 1 solo (no por el lerp de Psych).
 *    El punto de camara de un personaje: su posicion en el escenario + camera_position de su JSON (el centro y los
 *    cameraOffsets de V-Slice, ver vslice.convert_character) + camera_boyfriend/opponent/girlfriend del escenario.
 *  - "PlayAnimation" (personaje o prop; con force, las notas no la cortan hasta que acaba, salvo si es un bucle) y "ScrollSpeed" (las dos
 *    filas o una, relativo a la velocidad del chart o absoluto, con tween).
 *  - "SetTargetBopSpeed" (cada cuantos pulsos baila un personaje o un prop) y tipos de nota que cambian la animacion
 *    (`kindSuffixes`: 'xplode' -> singUP-xplode; `kindAnims`: 'hey' -> hey). Las animaciones "-hold" de V-Slice 0.8
 *    (bucle al acabar la animacion) las pasa el conversor a las "-loop" de Psych.
 * Los eventos llegan como "VS <nombre>" con sus valores en JSON en value1; los que no conoce van a `vsliceEvent()`.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
@:access(flixel.FlxCamera)
class VSliceStage extends BaseStage
{
	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var vsData:Dynamic;
	/** Capas "overlay" (filtro de camGame con shaders/vslice-overlay.frag) y sus datos del escenario. */
	var overlayShaders:Array<ErrorHandledRuntimeShader>;
	var overlayData:Array<Dynamic>;
	var props:Map<String, FlxSprite>;
	var propZ:Map<FlxBasic, Float>;
	var dancers:Array<FlxSprite>;
	var danceEvery:Map<FlxSprite, Float>;
	var danced:Map<FlxSprite, Bool>;

	// --- camara
	var stageZoom:Float;
	/** currentCameraZoom de V-Slice: el zoom sin el golpe. */
	var currentZoom:Float;
	/** Adonde va solo `currentZoom` con la curva "classicLerp" de ANIMANIA! (leida en su exe); null = a ningun sitio. */
	var lerpZoom:Null<Float>;
	/** cameraBopMultiplier de V-Slice: vuelve a 1 solo. */
	var bopMult:Float;
	var bopIntensity:Float;
	var hudBopZoom:Float;
	var bopRate:Float;
	var bopOffset:Float;
	var zoomTween:FlxTween;
	var cameraTween:FlxTween;
	var cameraFrozen:Bool;
	var firstFocus:Dynamic;

	// --- notas y animaciones
	var lockedChars:Array<Character>;
	/** Tipo de nota -> sufijo de su animacion de cantar ('xplode' -> '-xplode'). */
	var kindSuffixes:Map<String, String>;
	/** Tipo de nota -> animacion entera ('hey' -> 'hey'). */
	var kindAnims:Map<String, String>;
	var lineSpeed:Array<Float>;
	var speedTweens:Array<FlxTween>;
	var lastCombo:Int;

	override function create()
	{
		props = new Map();
		propZ = new Map();
		dancers = [];
		danceEvery = new Map();
		danced = new Map();
		lockedChars = [];
		kindSuffixes = new Map();
		kindAnims = ['hey' => 'hey'];
		lineSpeed = [1, 1];
		speedTweens = [null, null];
		lastCombo = 0;
		cameraFrozen = false;
		bopMult = 1;
		bopIntensity = 1.015;
		hudBopZoom = 0.03;
		bopRate = 4;
		bopOffset = 0;

		var file:Dynamic = StageData.getStageFile(PlayState.curStage);
		vsData = file != null ? Reflect.field(file, 'vslice') : null;
		stageZoom = play.defaultCamZoom;
		currentZoom = stageZoom;
		lerpZoom = null;
		overlayShaders = [];
		overlayData = [];
		if (vsData == null) return;
		var list:Array<Dynamic> = vsData.props;
		if (list != null) for (p in list) buildProp(p);
		var overlays:Array<Dynamic> = vsData.overlays;
		if (overlays != null && ClientPrefs.data.shaders) for (o in overlays) addOverlay(o);
	}

	function addOverlay(o:Dynamic)
	{
		var shader:ErrorHandledRuntimeShader = play.createRuntimeShader('vslice-overlay');
		var graphic = Paths.image(o.image);
		if (shader == null || graphic == null) return;
		shader.setSampler2D('overlayTex', graphic.bitmap);
		shader.setFloatArray('imgRect', [o.x, o.y, o.w, o.h]);
		shader.setFloat('overlayAlpha', o.alpha == null ? 1 : o.alpha);
		shader.setFloat('blendMode', o.mode == null ? 0 : o.mode);
		overlayShaders.push(shader);
		overlayData.push(o);
		var filters:Array<openfl.filters.BitmapFilter> = camGame.filters != null ? camGame.filters : [];
		filters.push(new ShaderFilter(shader));
		camGame.filters = filters;
	}

	function updateOverlays()
	{
		for (i in 0...overlayShaders.length)
		{
			var sh = overlayShaders[i];
			var scroll:Array<Float> = overlayData[i].scroll;
			sh.setFloatArray('camSize', [camGame.width, camGame.height]);
			sh.setFloatArray('camScroll', [camGame.scroll.x * (scroll == null ? 1 : scroll[0]), camGame.scroll.y * (scroll == null ? 1 : scroll[1])]);
			sh.setFloat('camZoom', camGame.zoom);
		}
	}

	function buildProp(p:Dynamic):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(p.x, p.y);
		var scale:Array<Float> = p.scale;
		if (p.color != null)
		{
			spr.makeGraphic(1, 1, FlxColor.WHITE);
			spr.color = FlxColor.fromString(p.color);
			spr.antialiasing = false;
		}
		else if (p.anims != null)
		{
			spr.frames = Paths.getSparrowAtlas(p.image);
			var anims:Array<Dynamic> = p.anims;
			for (a in anims)
			{
				var idx:Array<Int> = a.indices;
				if (idx != null && idx.length > 0) spr.animation.addByIndices(a.name, a.prefix, idx, '', a.fps, a.loop == true, a.flipX == true);
				else spr.animation.addByPrefix(a.name, a.prefix, a.fps, a.loop == true, a.flipX == true);
			}
			if (p.startAnim != null) spr.animation.play(p.startAnim);
		}
		else spr.loadGraphic(Paths.image(p.image));
		if (p.color == null) spr.antialiasing = ClientPrefs.data.antialiasing && p.antialias != false;
		if (scale != null && (scale[0] != 1 || scale[1] != 1))
		{
			spr.scale.set(scale[0], scale[1]);
			spr.updateHitbox();
		}
		if (p.tint != null) spr.color = FlxColor.fromString(p.tint);
		var scroll:Array<Float> = p.scroll;
		if (scroll != null) spr.scrollFactor.set(scroll[0], scroll[1]);
		spr.alpha = p.alpha == null ? 1 : p.alpha;
		spr.flipX = p.flipX == true;
		spr.flipY = p.flipY == true;
		if (p.angle != null) spr.angle = p.angle;
		var blend:String = p.blend;
		if (blend != null && blend != '') spr.blend = blendOf(blend);
		var every:Float = p.danceEvery == null ? 0 : p.danceEvery;
		if (every > 0 && p.anims != null)
		{
			dancers.push(spr);
			danceEvery.set(spr, every);
		}
		add(spr);
		props.set(p.name, spr);
		propZ.set(spr, p.zIndex);
		return spr;
	}

	static function blendOf(name:String):BlendMode
	{
		return switch (name.toLowerCase())
		{
			case 'add', '0': BlendMode.ADD;
			case 'multiply', '9': BlendMode.MULTIPLY;
			case 'screen', '12': BlendMode.SCREEN;
			case 'overlay', '11': BlendMode.OVERLAY; // los numeros, los del enum de OpenFL
			case 'lighten', '8': BlendMode.LIGHTEN;
			case 'hardlight', '5': BlendMode.HARDLIGHT;
			case 'invert', '6': BlendMode.INVERT;
			case 'darken', '2': BlendMode.DARKEN;
			case 'difference', '3': BlendMode.DIFFERENCE;
			case 'subtract', '14': BlendMode.SUBTRACT;
			default: BlendMode.NORMAL;
		}
	}

	override function createPost()
	{
		play.camZoomingMult = 0; // los golpes de camara los hace esta clase (SetCameraBop)
		play.camZooming = true; // el HUD vuelve a 1 con el lerp de Psych
		play.isCameraOnForcedPos = true; // la seccion del chart no mueve la camara: la mueven los eventos
		if (vsData != null && vsData.zIndex != null)
		{
			if (gfGroup != null) propZ.set(gfGroup, vsData.zIndex.gf);
			propZ.set(dadGroup, vsData.zIndex.dad);
			propZ.set(boyfriendGroup, vsData.zIndex.bf);
			sortByZ();
		}
		// V-Slice: los personajes bailan cada pulso salvo que su JSON diga otra cosa
		for (char in [boyfriend, dad, gf]) if (char != null) char.danceEveryNumBeats = 1;
		camGame.zoom = currentZoom;
		if (firstFocus != null) focusCamera(firstFocus, true);
		else focusOn(gf != null ? 2 : 1, 0, 0, 'INSTANT', 'In', 0);
	}

	/** Ordena por zIndex los props y los grupos de personajes, en los huecos que ocupan en PlayState. */
	function sortByZ()
	{
		var items:Array<FlxBasic> = [];
		var slots:Array<Int> = [];
		for (obj => z in propZ)
		{
			var i:Int = play.members.indexOf(obj);
			if (i < 0) continue;
			items.push(obj);
			slots.push(i);
		}
		slots.sort((a, b) -> a - b);
		haxe.ds.ArraySort.sort(items, (a, b) -> {
			var d:Float = propZ.get(a) - propZ.get(b);
			d != 0 ? (d < 0 ? -1 : 1) : play.members.indexOf(a) - play.members.indexOf(b);
		});
		for (n in 0...items.length) play.members[slots[n]] = items[n];
	}

	// ------------------------------------------------------------------ bucle
	override function updatePost(elapsed:Float)
	{
		if (!play.paused)
		{
			var keep:Float = Math.exp(-elapsed * 3.125 * play.playbackRate);
			bopMult = FlxMath.lerp(1, bopMult, keep);
			if (lerpZoom != null) currentZoom = FlxMath.lerp(lerpZoom, currentZoom, keep);
			camGame.zoom = currentZoom * bopMult;
			play.defaultCamZoom = currentZoom;
		}
		updateLockedNotes();
		updateOverlays();
	}

	override function beatHit()
	{
		if (play.startedCountdown && Conductor.songPosition >= 0 && bopRate > 0 && ClientPrefs.data.camZooms && camGame.zoom < 1.35
			&& (curBeat + bopOffset) % bopRate == 0)
		{
			bopMult = bopIntensity;
			camHUD.zoom += hudBopZoom;
		}
		for (spr in dancers)
		{
			var every:Float = danceEvery.get(spr);
			if (curBeat % Math.max(1, Math.round(every)) != 0) continue;
			if (spr.animation.exists('danceLeft') && spr.animation.exists('danceRight'))
			{
				var right:Bool = danced.get(spr) == true;
				danced.set(spr, !right);
				spr.animation.play(right ? 'danceRight' : 'danceLeft', true);
			}
			else if (spr.animation.exists('idle')) spr.animation.play('idle', true);
		}
	}

	// ------------------------------------------------------------------ notas
	override function goodNoteHit(note:Note)
	{
		kindAnimation(note, note.gfNote ? gf : boyfriend);
		// GF de V-Slice: anima los combos de 50, 100... ("combo50") y llora si se rompe uno de 70 o mas ("drop70")
		if (!note.isSustainNote && gf != null)
		{
			lastCombo = play.combo;
			if (gf.hasAnimation('combo' + play.combo)) gfSpecial('combo' + play.combo);
		}
	}

	override function noteMiss(note:Note)
	{
		comboDrop();
	}

	override function noteMissPress(direction:Int)
	{
		comboDrop();
	}

	function comboDrop()
	{
		if (gf != null && lastCombo >= 70 && gf.hasAnimation('drop70')) gfSpecial('drop70');
		lastCombo = 0;
	}

	function gfSpecial(anim:String)
	{
		gf.playAnim(anim, true);
		gf.specialAnim = true;
	}

	override function opponentNoteHit(note:Note)
	{
		kindAnimation(note, note.gfNote ? gf : dad);
	}

	function kindAnimation(note:Note, char:Character)
	{
		if (char == null || note.noAnimation || note.noteType == null || note.noteType == '') return;
		var anim:String = kindAnims.get(note.noteType);
		if (anim == null && kindSuffixes.exists(note.noteType))
			anim = play.singAnimations[Std.int(Math.abs(note.noteData)) % 4] + kindSuffixes.get(note.noteType);
		if (anim == null || !char.hasAnimation(anim)) return;
		char.playAnim(anim, true);
		char.holdTimer = 0;
	}

	/** Personajes con una animacion forzada de "PlayAnimation": las notas no la cortan mientras dura. */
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
			if (lockedChars.length == 0 && !note.extraData.exists('vsNoAnim')) continue;
			if (!note.extraData.exists('vsNoAnim')) note.extraData.set('vsNoAnim', note.noAnimation);
			var char:Character = note.gfNote ? gf : (note.mustPress ? boyfriend : dad);
			note.noAnimation = note.extraData.get('vsNoAnim') || lockedChars.contains(char);
		}
	}

	// ------------------------------------------------------------------ eventos
	override function eventPushedUnique(event:EventNote)
	{
		if (event.event == 'VS FocusCamera' && event.strumTime <= 1 && firstFocus == null) firstFocus = parse(event.value1);
	}

	public static function parse(value:String):Dynamic
	{
		if (value == null || value == '') return {};
		try
		{
			var v:Dynamic = haxe.Json.parse(value);
			return v == null ? {} : v;
		}
		catch (e:Dynamic) return {};
	}

	public static function num(v:Dynamic, fallback:Float):Float
	{
		if (v == null) return fallback;
		if (Std.isOfType(v, String))
		{
			var f:Float = Std.parseFloat(v);
			return Math.isNaN(f) ? fallback : f;
		}
		return v;
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (!eventName.startsWith('VS ')) return;
		var name:String = eventName.substr(3);
		var v:Dynamic = parse(value1);
		switch (name)
		{
			case 'FocusCamera':
				focusCamera(v, false);
			case 'ZoomCamera':
				zoomCamera(v);
			case 'SetCameraBop':
				var intensity:Float = num(v.intensity, 1);
				bopIntensity = (1.015 - 1.0) * intensity + 1.0;
				hudBopZoom = 0.015 * intensity * 2.0;
				bopRate = num(v.rate, 4);
				bopOffset = num(v.offset, 0);
			case 'PlayAnimation':
				playAnimation(v.target, v.anim, v.force == true);
			case 'ScrollSpeed':
				scrollSpeed(v);
			case 'SetTargetBopSpeed':
				var rate:Float = Math.max(1, num(v.rate, 1));
				var char:Character = charByName(v.target);
				if (char != null) char.danceEveryNumBeats = Std.int(rate);
				else if (props.exists(v.target)) danceEvery.set(props.get(v.target), rate);
			default:
				vsliceEvent(name, v, strumTime);
		}
	}

	/** Eventos propios del mod (los que no son de V-Slice). */
	function vsliceEvent(name:String, v:Dynamic, strumTime:Float) {}

	/** Game over: fuera los filtros de la camara (en V-Slice el fondo negro tapa las capas de mezcla) y zoom del escenario. */
	override function openSubState(SubState:flixel.FlxSubState)
	{
		if (Std.isOfType(SubState, substates.GameOverSubstate))
		{
			camGame.filters = null;
			camGame.zoom = stageZoom; // V-Slice: el zoom del escenario (por su zoom de muerte, 1)
		}
	}

	/** Pone una camara justo despues de `after` en la lista y en la pantalla (flixel 5.6 no tiene cameras.insert). */
	function insertCamera(cam:flixel.FlxCamera, after:flixel.FlxCamera)
	{
		FlxG.cameras.add(cam, false);
		FlxG.cameras.list.remove(cam);
		FlxG.cameras.list.insert(FlxG.cameras.list.indexOf(after) + 1, cam);
		FlxG.game.setChildIndex(cam.flashSprite, FlxG.game.getChildIndex(after.flashSprite) + 1);
	}

	function stepSeconds(steps:Float):Float
		return Conductor.stepCrochet * steps / 1000 / play.playbackRate;

	/** Curva de V-Slice: nombre + direccion ("expo" + "Out"); los charts viejos traen el nombre entero ("cubeOut"). */
	static function easeOf(ease:String, dir:String):Float->Float
	{
		if (ease == null) return FlxEase.linear;
		var f:Dynamic = Reflect.field(FlxEase, ease);
		if (f == null) f = Reflect.field(FlxEase, ease + (dir == null ? 'In' : dir));
		return f;
	}

	// ---- camara
	/** Punto de camara de V-Slice de un personaje (0 = BF, 1 = rival, 2 = GF). */
	function charFocus(which:Int, out:FlxPoint):Bool
	{
		var char:Character = which == 0 ? boyfriend : (which == 1 ? dad : gf);
		if (char == null) return false;
		var off:Array<Float> = which == 0 ? play.boyfriendCameraOffset : (which == 1 ? play.opponentCameraOffset : play.girlfriendCameraOffset);
		out.set(char.x - char.positionArray[0] + char.cameraPosition[0], char.y - char.positionArray[1] + char.cameraPosition[1]);
		if (off != null) out.add(off[0], off[1]);
		return true;
	}

	function focusCamera(v:Dynamic, instant:Bool)
	{
		var which:Int = Std.int(num(v.char, 0));
		var ease:String = instant ? 'INSTANT' : (v.ease == null ? 'CLASSIC' : v.ease);
		focusOn(which, num(v.x, 0), num(v.y, 0), ease, v.easeDir, num(v.duration, 4));
	}

	function focusOn(which:Int, x:Float, y:Float, ease:String, easeDir:String, duration:Float)
	{
		if (cameraFrozen) return;
		var p:FlxPoint = FlxPoint.get(x, y);
		if (which >= 0)
		{
			var c:FlxPoint = FlxPoint.get();
			if (charFocus(which, c)) p.addPoint(c);
			c.put();
		}
		stopCameraTween();
		camFollow.setPosition(p.x, p.y);
		p.put();
		switch (ease)
		{
			case 'CLASSIC':
				camGame.target = camFollow;
			case 'INSTANT':
				camGame.target = camFollow;
				camGame.scroll.set(camFollow.x - camGame.width * 0.5, camFollow.y - camGame.height * 0.5);
			default:
				var f = easeOf(ease, easeDir);
				if (f == null) f = FlxEase.linear;
				camGame.target = null;
				cameraTween = FlxTween.tween(camGame.scroll, {x: camFollow.x - camGame.width * 0.5, y: camFollow.y - camGame.height * 0.5},
					stepSeconds(duration), {ease: f, onComplete: function(_) {
						cameraTween = null;
						if (!cameraFrozen) camGame.target = camFollow;
					}});
		}
	}

	function stopCameraTween()
	{
		if (cameraTween == null) return;
		cameraTween.cancel();
		cameraTween = null;
		if (!cameraFrozen) camGame.target = camFollow;
	}

	function zoomCamera(v:Dynamic)
	{
		var direct:Bool = (v.mode == null ? 'direct' : v.mode) == 'direct';
		var target:Float = num(v.zoom, 1) * (direct ? 1 : stageZoom);
		var ease:String = v.ease == null ? 'linear' : v.ease;
		if (zoomTween != null) zoomTween.cancel();
		zoomTween = null;
		lerpZoom = ease == 'classicLerp' ? target : null; // la de ANIMANIA! va sola hasta el zoom nuevo, sin duracion
		if (lerpZoom != null) return;
		if (ease == 'INSTANT')
		{
			currentZoom = target;
			return;
		}
		var f = easeOf(ease, v.easeDir);
		if (f == null) return; // V-Slice: curva que no existe = no hace nada
		zoomTween = FlxTween.num(currentZoom, target, stepSeconds(num(v.duration, 4)), {ease: f, onComplete: function(_) zoomTween = null},
			function(z:Float) currentZoom = z);
	}

	// ---- animaciones
	function charByName(name:String):Character
	{
		return switch (name)
		{
			case 'boyfriend' | 'bf' | 'player': boyfriend;
			case 'dad' | 'opponent': dad;
			case 'girlfriend' | 'gf': gf;
			default: null;
		}
	}

	function playAnimation(target:String, anim:String, force:Bool)
	{
		var char:Character = charByName(target);
		if (char != null)
		{
			if (!char.hasAnimation(anim)) return;
			char.playAnim(anim, force);
			if (force)
			{
				char.specialAnim = true;
				// un bucle no acaba nunca: lo corta la siguiente nota (Worship, 'tired'; hasta el 25/12/2026 Sarvente se quedaba asi hasta el final)
				if (!animLooped(char, anim) && !lockedChars.contains(char)) lockedChars.push(char);
			}
			// sin "force" la termina igual (no la corta el baile del pulso; una nota si), salvo si es un bucle
			else char.specialAnim = !animLooped(char, anim);
			onCharAnimation(char, anim);
			return;
		}
		var spr:FlxSprite = props.get(target);
		if (spr != null && spr.animation.exists(anim)) spr.animation.play(anim, force);
	}

	static function animLooped(char:Character, anim:String):Bool
	{
		for (a in char.animationsArray) if (a.anim == anim) return a.loop;
		return false;
	}

	/** Para las subclases: un evento PlayAnimation ha puesto esta animacion a un personaje. */
	function onCharAnimation(char:Character, anim:String) {}

	// ---- velocidad de las notas
	function scrollSpeed(v:Dynamic)
	{
		var speed:Float = num(v.scroll, 1);
		if (v.absolute != true) speed *= PlayState.SONG.speed;
		var line:String = v.strumline == null ? 'both' : v.strumline;
		var ease:String = v.ease == null ? 'linear' : v.ease;
		var dur:Float = ease == 'INSTANT' ? 0 : stepSeconds(num(v.duration, 4));
		var f = easeOf(ease, v.easeDir);
		if (f == null) f = FlxEase.linear;
		if (line == 'both')
		{
			lineSpeed = [1, 1];
			applyLineSpeeds();
			if (play.songSpeedTween != null) play.songSpeedTween.cancel();
			if (dur <= 0) play.songSpeed = speed;
			else play.songSpeedTween = FlxTween.tween(play, {songSpeed: speed}, dur, {ease: f, onComplete: function(_) play.songSpeedTween = null});
			return;
		}
		var idx:Int = line == 'player' ? 0 : 1;
		var target:Float = speed / play.songSpeed;
		if (speedTweens[idx] != null) speedTweens[idx].cancel();
		if (dur <= 0)
		{
			lineSpeed[idx] = target;
			applyLineSpeeds();
		}
		else speedTweens[idx] = FlxTween.num(lineSpeed[idx], target, dur, {ease: f}, function(s:Float) {
			lineSpeed[idx] = s;
			applyLineSpeeds();
		});
	}

	function applyLineSpeeds()
	{
		for (note in play.notes.members) if (note != null && note.alive) note.multSpeed = lineSpeed[note.mustPress ? 0 : 1];
		for (note in play.unspawnNotes) if (note != null) note.multSpeed = lineSpeed[note.mustPress ? 0 : 1];
	}

	override function destroy()
	{
		if (zoomTween != null) zoomTween.cancel();
		if (cameraTween != null) cameraTween.cancel();
		if (speedTweens != null) for (t in speedTweens) if (t != null) t.cancel();
		super.destroy();
	}
}
