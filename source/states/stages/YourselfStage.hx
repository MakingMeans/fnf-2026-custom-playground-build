package states.stages;

import backend.Cards;
import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxObject;
import objects.Character;
import objects.Note;
import objects.StrumNote;
import openfl.display.BlendMode;
import openfl.filters.ShaderFilter;
import psychlua.LuaUtils;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.FilterBank;
import states.stages.objects.SyncedVideo;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Yourself (Vs Sonic.exe, STORY MODE): port de stages/yourself.lua y data/yourself (script, SplitScreen, modchart y shaders .lua).
 *  - El video de la entrada, y BF ante un espejo: dos camaras partidas, y el reflejo hace exactamente lo que el hasta el compas 191.
 *  - El reflejo se suelta (sus flechas aparecen), rompe el espejo (el segundo video) y sale: es Look-Alike. Detras van apareciendo
 *    los otros reflejos ("showBuddies"), y las flechas de los dos se cruzan ("modchart1").
 *  - Los focos: Look-Alike en pequeno, sus flechas a la mitad y las de BF de lado a lado de la pantalla.
 *  - La ciudad con GF, que se va borrando hasta volver al espejo roto; al final se cierra el telon.
 *  - Con la carta morada o su bloqueo, las flechas no se cruzan ni se pasean.
 *  - El video de despues de la cancion (los codigos del mod) no esta.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class YourselfStage extends SonicStage
{
	static final PATH:String = 'yourself/stage/';
	/** Medio cuerpo de BF en el motor del mod: alli el centro de un atlas de Animate cuenta su tamano y aqui no (medido contra un video del mod). */
	static final BF_HALF:Array<Int> = [260, 242];
	/** Hasta este compas, el reflejo copia a BF. */
	static inline final MIRROR_UNTIL:Int = 191;
	/** Hasta este paso, las notas del reflejo no se ven. */
	static inline final HIDDEN_UNTIL:Int = 800;
	static final CITY:Array<String> = ['oberlai1', 'build1', 'build2', 'piso', 'oberlai'];
	static final BROKEN:Array<String> = ['broken1', 'broken2', 'broken3', 'broken4', 'broken5'];
	/** Las del espejo entero, que se van al romperse. */
	static final WHOLE:Array<String> = ['norm2', 'norm3', 'norm4', 'norm5', 'norm6', 'luces'];

	var pieces:Map<String, FlxSprite>;
	/** El espejo, entero o roto, en el orden de yourselfNormal. */
	var room:Array<String>;
	var clones:Array<Character>;
	var firstBlack:FlxSprite;
	var blackGame:FlxSprite;
	var blackOther:FlxSprite;

	var intro:SyncedVideo;
	var breaking:SyncedVideo;

	// ---- las dos mitades
	var camLeft:FlxCamera;
	var camRight:FlxCamera;
	var camVideo:FlxCamera;
	var followLeft:FlxObject;
	var followRight:FlxObject;
	var splitOn:Bool;
	var followX:Bool;
	var zoomOffset:Float;
	var offsetX:Float;
	var offsetY:Float;

	// ---- flechas
	var still:Bool;
	var dadSuffix:String;
	var bfSuffix:String;
	var sweeping:Bool;
	var sweepTime:Float;
	var baseScaleX:Float;
	var baseScaleY:Float;
	var noteScale:Float;
	var noteTween:FlxTween;
	var barsIn:Bool;

	// ---- filtros
	var bank:FilterBank;

	override function create()
	{
		super.create();
		splashStyle = states.stages.objects.SonicSplashes.blood();
		hudFrame = 'yourself/hud';
		play.songCard = false;
		play.skipCountdown = true; // StartScreen.lua se la salta siempre: empieza a la primera
		// YourselfStage.onStepHit del exe: la camara de los dos, retocada en estos pasos
		stepSpeed = function(step:Int):Float return step == 768 ? 1000000 : 1;
		cueAt(768, function() customCameraZoom('OGZoom', 0.65));
		cueAt(1344, function() bfCam.set(boyfriend.getMidpoint().x + BF_HALF[0], 1250));
		cueAt(1472, function() bfCam.set(2090, 1190));
		cueAt(1984, function() dadCam.set(dad.getMidpoint().x, dad.getMidpoint().y));
		cueAt(2048, function() dadCam.set(1350, 1150));
		pieces = [];
		room = [];
		clones = [];
		splitOn = followX = true;
		sweeping = barsIn = false;
		zoomOffset = sweepTime = 0;
		offsetX = -160;
		offsetY = 110;
		noteScale = 1;
		dadSuffix = bfSuffix = '';
		still = Cards.on('purple') || play.blockOn('purple');

		wall('back0', 'back/0-bg', 0, -100);
		wall('back1', 'back/1-azul', 80, -160);
		wall('norm1', 'normal/1-black', -200, 220);
		wall('broken4', 'broken/4-azulBroken', -200, 200, 0);
		wall('norm2', 'normal/2-azul', -200, 200);
		wall('norm3', 'normal/3-reflection', 120, 320);
		wall('norm4', 'normal/4-glass', 450, 440);
		wall('norm5', 'normal/5-shading', -200, 360);
		wall('broken5', 'broken/5-shadingBroken', -200, 360, 0);
		wall('norm6', 'normal/6-glass', -200, 380);
		wall('broken1', 'broken/1-glassBroken', -200, -250, 0);
		wall('broken2', 'broken/2-sharpBroken', 480, 445, 0);
		wall('broken3', 'broken/3-reflectionBroken', 120, 320);
		wall('norm7', 'normal/7-structure', -200, 40);

		var buddies:Array<Array<Dynamic>> = [['1-og', 1650, 850, 0.2], ['3-damn', 2040, 880, 0.25], ['6-uh', 1470, 940, 0.26],
			['4-small', 1780, 960, 0.28], ['5-horn', 1210, 990, 0.3], ['7-white', 2090, 1000, 0.35], ['2-jacket', 1640, 1050, 0.35]];
		for (i => b in buddies)
		{
			var buddy:FlxSprite = place('buddie${i + 1}', 'buddies/${b[0]}', b[1], b[2], b[3], b[3], i == 0 ? 1 : 0);
			buddy.visible = false;
			buddy.flipX = b[0] == '7-white';
		}
		for (i => image in ['city-layer', 'city-back', 'city-front', 'city-floor']) place(CITY[i], image, 395, 160, 0.7, 0.7, 0);
		GameOverSubstate.custom = new YourselfGameOver();
	}

	/** Una pieza del espejo. */
	function wall(name:String, image:String, x:Float, y:Float, alpha:Float = 1)
	{
		room.push(name);
		place(name, image, x, y, 1, 1, alpha);
	}

	function build(name:String, image:String, x:Float, y:Float, scaleX:Float, scaleY:Float, alpha:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		if (name == 'potinas')
		{
			spr.frames = Paths.getSparrowAtlas(PATH + image);
			spr.animation.addByPrefix('close', 'tinas', 24, false);
			spr.animation.play('close');
		}
		else spr.loadGraphic(Paths.image(PATH + image));
		spr.scale.set(scaleX, scaleY);
		spr.updateHitbox();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.alpha = alpha;
		pieces.set(name, spr);
		return spr;
	}

	function place(name:String, image:String, x:Float, y:Float, scaleX:Float, scaleY:Float, alpha:Float):FlxSprite
	{
		var spr:FlxSprite = build(name, image, x, y, scaleX, scaleY, alpha);
		add(spr);
		return spr;
	}

	override function createPost()
	{
		super.createPost();
		if (gf != null) gf.visible = false;

		// los reflejos de los reflejos, detras del cristal
		for (spot in [[1640, 610, 0], [1470, 610, 0], [1810, 610, 0], [1040, 720, 1]])
		{
			var clone:Character = new Character(spot[0], spot[1], spot[2] == 0 ? 'yourself-sillybg' : 'yourself-mirrorbg', false);
			clone.alpha = 0;
			clones.push(clone);
			play.insert(play.members.indexOf(pieces['norm6']), clone);
		}
		// delante de los personajes
		for (spr in [build('potinas', 'curtain', 85, -100, 2, 2.3, 0), build('cortinas', 'curtains', 85, -400, 2.5, 2.3, 0),
			build('luces', 'lights', 45, 200, 0.85, 0.85, 1)]) add(spr);
		for (name in ['potinas', 'cortinas', 'luces']) room.push(name);
		var layer:FlxSprite = build('oberlai', 'city-layer', 395, 160, 0.7, 0.7, 0);
		layer.blend = BlendMode.MULTIPLY;
		add(layer);
		firstBlack = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		firstBlack.scale.set(6000, 4000);
		firstBlack.updateHitbox();
		firstBlack.setPosition(-1500, -1000);
		add(firstBlack);
		blackGame = fullBlock(camGame, FlxColor.BLACK, 1);
		add(blackGame);
		var light:FlxSprite = build('spotlight1', 'spotlight', dad.x + 450, 220, 1, 3, 0);
		light.blend = BlendMode.ADD;
		add(light);
		blackOther = fullBlock(camOther, FlxColor.BLACK, 0);
		add(blackOther);

		makeSplitCameras();
		if (hud != null) for (part in hud.healthParts()) part.alpha = 0;
		play.addCharacterToList('yourself-lookalike', 1);
		makeFilters();
		makeVideos();
	}

	function makeVideos()
	{
		inline function cover(cam:FlxCamera) return function(video)
		{
			video.setGraphicSize(FlxG.width, FlxG.height);
			video.updateHitbox();
			video.setPosition(0, 0);
		};
		intro = new SyncedVideo('yourself/intro', camHUD, cover(camHUD));
		breaking = new SyncedVideo('yourself/break', camVideo, cover(camVideo));
		#if VIDEOS_ALLOWED
		if (intro.sprite != null)
		{
			intro.sprite.visible = false;
			// por debajo de las flechas y del resto del HUD
			play.insert(play.members.indexOf(play.gfGroup), intro.sprite);
		}
		if (breaking.sprite != null)
		{
			breaking.sprite.visible = false;
			add(breaking.sprite);
		}
		#end
	}

	function showVideo(video:SyncedVideo, on:Bool)
	{
		#if VIDEOS_ALLOWED
		if (video == null || video.sprite == null) return;
		video.sprite.visible = on;
		if (on) video.start(Conductor.songPosition);
		#end
	}

	function dropVideo(video:SyncedVideo)
	{
		#if VIDEOS_ALLOWED
		if (video == null || video.sprite == null) return;
		video.sprite.visible = false;
		video.stop();
		#end
	}

	/** Los mismos colores apagados en los dos: BF y el reflejo. */
	function shade(char:Character, saturation:Float)
	{
		if (!ClientPrefs.data.shaders) return;
		var s:ErrorHandledRuntimeShader = play.createRuntimeShader('yourself-DropShadowShader');
		for (name => value in ['hue' => 5.0, 'saturation' => saturation, 'brightness' => -5, 'contrast' => 5, 'ang' => 0, 'dist' => 0, 'str' => 0,
			'thr' => 0, 'thr2' => 0, 'angOffset' => 0, 'AA_STAGES' => 0]) s.setFloat(name, value);
		s.setFloatArray('dropColor', [0, 0, 0]);
		s.setFloatArray('uFrameBounds', [0, 0, 1, 1]);
		s.setBool('useMask', false);
		char.shader = s;
	}

	function makeFilters()
	{
		shade(boyfriend, -60);
		shade(dad, -25);
		if (!ClientPrefs.data.shaders || ClientPrefs.data.lowQuality) return;
		var all:Array<FlxCamera> = [camGame, camLeft, camRight, camHUD];
		bank = new FilterBank(play);
		bank.add('chrom', 'yourself-chromabber', 'amount', 0, all);
		bank.set('chrom', 0.05); // shaders.lua: 'amount = 0.05', y en el chart no hay ningun chromFlash que lo mueva
		bank.add('bw', 'yourself-blackwhite', 'grayness', 0, all);
		bank.add('pixel', 'yourself-pixelsplash', 'pixelsize', 0.1, all);
		var shine:ErrorHandledRuntimeShader = null;
		shine = bank.add('shine', 'yourself-brightness', 'brightness', 0, all, function(v:Float)
		{
			shine.setFloat('brightness', v * 2);
			shine.setFloat('contrast', 1 + v * 4);
		});
		shine.setFloat('contrast', 1);
		shine.setFloat('saturation', 1);
	}

	// ---------------------------------------------------------------- las dos mitades (SplitScreen.lua)
	function makeSplitCameras()
	{
		camLeft = new FlxCamera(0, 0, Std.int(FlxG.width / 2), FlxG.height);
		camRight = new FlxCamera(Std.int(FlxG.width / 2), 0, Std.int(FlxG.width / 2), FlxG.height);
		camVideo = new FlxCamera();
		FlxG.cameras.remove(camHUD, false);
		FlxG.cameras.remove(camOther, false);
		for (cam in [camLeft, camRight])
		{
			cam.alpha = 0;
			FlxG.cameras.add(cam, true);
		}
		camVideo.bgColor.alpha = 0;
		FlxG.cameras.add(camVideo, false);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camOther, false);
		followLeft = new FlxObject();
		followRight = new FlxObject();
		camLeft.follow(followLeft);
		camRight.follow(followRight);
	}

	function showHalf(cam:FlxCamera, on:Bool)
	{
		if (cam.visible == on) return; // quitar de las de por defecto una que ya no esta quita la ultima, que es la del juego (Flixel 5.6.1)
		cam.visible = on;
		FlxG.cameras.setDefaultDrawTarget(cam, on);
	}

	function updateSplit()
	{
		camLeft.zoom = camGame.zoom + zoomOffset;
		camRight.zoom = camGame.zoom;
		var mid = dad.getMidpoint();
		followLeft.setPosition(mid.x + 150 + dad.cameraPosition[0] + play.opponentCameraOffset[0] + offsetX,
			mid.y - 100 + dad.cameraPosition[1] + play.opponentCameraOffset[1] + offsetY);
		mid.put();
		mid = boyfriend.getMidpoint();
		followRight.setPosition(mid.x + BF_HALF[0] - 100 - boyfriend.cameraPosition[0] + play.boyfriendCameraOffset[0] + 160,
			mid.y + BF_HALF[1] - 100 + boyfriend.cameraPosition[1] + play.boyfriendCameraOffset[1] + 100);
		mid.put();
		if (!followX) return;
		for (follow in [followLeft, followRight])
		{
			follow.x += 1350 - camGame.scroll.x;
			follow.y += camGame.scroll.y - 790;
		}
	}

	/** Un tween de las mitades; los tiempos del guion van en multiplos del tiempo de un compas. */
	function splitTween(target:Dynamic, to:Dynamic, multiple:Float, ease:Float->Float)
	{
		FlxTween.cancelTweensOf(target, Reflect.fields(to));
		FlxTween.tween(target, to, Conductor.crochet / 1000 * multiple / play.playbackRate, {ease: ease});
	}

	function splitEvent(what:String)
	{
		switch (what)
		{
			case 'desactivatefirst':
				splitTween(this, {zoomOffset: 0.3}, 16, FlxEase.cubeIn);

			case 'yourselfmirror': // la del reflejo ocupa toda la pantalla
				splitTween(camLeft, {width: FlxG.width}, 8, FlxEase.cubeOut);
				splitTween(this, {zoomOffset: 0}, 10, FlxEase.smoothStepInOut);
				splitTween(camRight, {x: FlxG.width + 50}, 8, FlxEase.cubeOut);
				camGame.zoom += 0.3;
				splitTween(camGame, {zoom: camGame.zoom - 0.3}, 4, FlxEase.cubeOut);
				offsetX = -100;
				offsetY = 150;
				followX = false;

			case 'lolxd':
				showHalf(camLeft, false);
				showHalf(camRight, false);

			case 'yourselfagain':
				offsetX = -50;
				FlxTween.cancelTweensOf(camLeft);
				camLeft.x = -FlxG.width / 2;
				camLeft.width = Std.int(FlxG.width / 2);
				camLeft.alpha = 1;
				showHalf(camLeft, true);
				splitTween(camLeft, {x: 0}, 4, FlxEase.cubeOut);

			case 'fuckingyeah':
				splitTween(camLeft, {width: FlxG.width}, 6, FlxEase.linear);
				splitTween(this, {zoomOffset: 0.3}, 6, FlxEase.cubeIn);

			case 'byecamera':
				endSplit();
		}
	}

	function endSplit()
	{
		splitOn = false;
		FlxTween.cancelTweensOf(camLeft);
		FlxTween.cancelTweensOf(camRight);
		showHalf(camLeft, false);
		showHalf(camRight, false);
	}

	// ---------------------------------------------------------------- cada fotograma
	override function startSong()
	{
		super.startSong();
		dadUnder('norm3');
	}

	/** El grupo del rival, justo detras de esa pieza. */
	function dadUnder(name:String)
	{
		play.remove(play.dadGroup, true);
		play.insert(play.members.indexOf(pieces[name]), play.dadGroup);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (intro != null) intro.update(elapsed);
		if (breaking != null) breaking.update(elapsed);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (rememberStrums()) hideStrums();
		if (splitOn) updateSplit();
		if (curBeat < MIRROR_UNTIL) SonicStage.copyAnim(dad, boyfriend, boyfriend.getAnimationName());
		copyClones();
		if (curStep < HIDDEN_UNTIL) play.notes.forEachAlive(function(note:Note) if (!note.mustPress) note.alpha = 0);
		play.notes.forEachAlive(syncNote);
		if (sweeping) sweep(elapsed);
	}

	function copyClones()
	{
		var name:String = dad.getAnimationName();
		if (name == null) return;
		name = name.replace('-mini', '');
		for (i => clone in clones)
			if (clone.alpha > 0) SonicStage.copyAnim(clone, dad, i == 3 ? '$name-alt' : name);
	}

	/** Los sufijos de los personajes ("animSuffix" del mod) y el tamano de las notas del rival. */
	function syncNote(note:Note)
	{
		var suffix:String = note.mustPress ? bfSuffix : dadSuffix;
		if (!note.wasGoodHit)
		{
			if (!note.extraData.exists('ysSuffix')) note.extraData.set('ysSuffix', note.animSuffix);
			note.animSuffix = suffix.length > 0 ? suffix : note.extraData.get('ysSuffix');
		}
		if (note.mustPress) return;
		var scale:Float = note.extraData.exists('ysScale') ? note.extraData.get('ysScale') : 1;
		if (scale == noteScale) return;
		note.extraData.set('ysScale', noteScale);
		note.scale.x *= noteScale / scale;
		if (!note.isSustainNote) note.scale.y *= noteScale / scale;
	}

	// ---------------------------------------------------------------- las flechas (script.lua y modchart.lua)
	/** Las ocho, repartidas a lo ancho y fuera de la pantalla; las del reflejo, ademas, sin verse. */
	function hideStrums()
	{
		for (i => strum in play.strumLineNotes.members)
		{
			strum.y = ClientPrefs.data.downScroll ? 800 : -500;
			strum.x = still ? homeStrumX[i] : SonicStage.SPREAD_X[i % 4];
			if (i > 3) continue;
			FlxTween.cancelTweensOf(strum);
			strum.alpha = 0;
		}
		baseScaleX = play.strumLineNotes.members[0].scale.x;
		baseScaleY = play.strumLineNotes.members[0].scale.y;
	}

	/** Las flechas se cruzan: las de los lados de cada uno se van con las del otro. */
	function swap(back:Bool)
	{
		if (still) return;
		var time:Float = Conductor.crochet / 250;
		var own = homeStrumX.slice(4);
		var rival = homeStrumX.slice(0, 4);
		for (i in 0...4)
		{
			if (!back)
			{
				moveStrum(i + 4, {x: i < 2 ? rival[i + 2] : own[i - 2]}, time, FlxEase.cubeIn);
				if (i > 1) moveStrum(i, {x: own[i]}, time, FlxEase.cubeIn);
			}
			else
			{
				moveStrum(i, {x: i < 2 ? own[i + 2] : rival[i]}, time, FlxEase.cubeIn);
				moveStrum(i + 4, {x: i < 2 ? own[i] : rival[i - 2]}, time, FlxEase.cubeIn);
			}
		}
	}

	function strumsHome()
	{
		for (i in 0...8) moveStrum(i, {x: homeStrumX[i], y: homeStrumY[i]}, 0.8, FlxEase.cubeInOut);
	}

	/** Los focos: las del rival, a poco mas de la mitad; las de BF, algo mas abajo, de lado a lado y ondulando. */
	function startFocus()
	{
		play.pressMissDamage = 0.025;
		scaleNotes(0.6);
		for (i in 0...4)
		{
			var strum:StrumNote = play.strumLineNotes.members[i];
			moveStrum(i, {alpha: Math.min(0.5, homeStrumAlpha[i])}, 0.8, FlxEase.cubeInOut);
			FlxTween.cancelTweensOf(strum.scale);
			FlxTween.tween(strum.scale, {x: baseScaleX * 0.6, y: baseScaleY * 0.6}, 0.8 / play.playbackRate, {ease: FlxEase.cubeInOut});
		}
		if (still) return;
		sweeping = true;
		sweepTime = 0;
		for (i in 4...8) FlxTween.cancelTweensOf(play.strumLineNotes.members[i], ['x', 'y']);
	}

	function endFocus()
	{
		sweeping = false;
		play.pressMissDamage = 0.05;
		if (noteTween != null) noteTween.cancel();
		noteScale = 1;
		for (i in 0...4)
		{
			var strum:StrumNote = play.strumLineNotes.members[i];
			FlxTween.cancelTweensOf(strum.scale);
			strum.scale.set(baseScaleX, baseScaleY);
			moveStrum(i, {alpha: homeStrumAlpha[i]}, 0.8, FlxEase.cubeInOut);
			moveStrum(i + 4, {x: homeStrumX[i + 4], y: homeStrumY[i + 4]}, 0.8, FlxEase.cubeInOut);
		}
	}

	function scaleNotes(to:Float)
	{
		if (noteTween != null) noteTween.cancel();
		noteTween = FlxTween.num(noteScale, to, 0.8 / play.playbackRate, {ease: FlxEase.cubeInOut}, function(v:Float) noteScale = v);
	}

	/** Dos segundos de un lado al otro, y vuelta; cada flecha sube y baja un poco por detras de la anterior. */
	function sweep(elapsed:Float)
	{
		sweepTime += elapsed;
		var first:StrumNote = play.strumLineNotes.members[4];
		var last:StrumNote = play.strumLineNotes.members[7];
		var lane:Float = homeStrumX[7] + last.width - homeStrumX[4];
		var room:Float = Math.max(0, FlxG.width - lane);
		var start:Float = homeStrumX[4];
		var pass:Int = Std.int(sweepTime / 2);
		var t:Float = FlxEase.sineInOut(sweepTime / 2 - pass);
		var from:Float = pass == 0 ? start : pass % 2 == 0 ? 0 : room;
		var left:Float = FlxMath.lerp(from, pass % 2 == 0 ? room : 0, t);
		var side:Int = ClientPrefs.data.downScroll ? 1 : -1;
		for (i in 0...4)
		{
			var strum:StrumNote = play.strumLineNotes.members[i + 4];
			var edge:Float = side > 0 ? FlxG.height - first.height - homeStrumY[i + 4] : homeStrumY[i + 4];
			var y:Float = homeStrumY[i + 4] + Math.min(FlxG.height * 0.1, Math.max(0, edge)) * side;
			var swing:Float = Math.max(0, Math.min(12, Math.min(y, FlxG.height - first.height - y)));
			var since:Float = sweepTime - 0.8 - 0.12 * i;
			strum.x = left + homeStrumX[i + 4] - homeStrumX[4];
			// modchart.lua: del centro arriba en 0,45 s, y despues cada subida y cada bajada enteras, otros 0,45
			strum.y = since < 0 ? FlxMath.lerp(homeStrumY[i + 4], y, FlxEase.cubeInOut(Math.min(1, sweepTime / 0.8)))
				: since < 0.45 ? y - FlxEase.sineInOut(since / 0.45) * swing : y + Math.cos(since / 0.45 * Math.PI) * swing;
		}
	}

	/** Con las franjas del cine, las del rival se apartan de ellas, y el letrero y el combo tambien (`comboBarInset`: su borde, a 40 px, baja a la franja). */
	function moveForBars(value1:String, value2:String)
	{
		var time:Float = Std.parseFloat(value1);
		var distance:Float = Std.parseFloat(value2);
		if (homeStrumY == null || Math.isNaN(time) || Math.isNaN(distance) || barsIn == (distance > 0)) return;
		barsIn = distance > 0;
		if (ratings != null)
		{
			FlxTween.cancelTweensOf(ratings.shift);
			FlxTween.tween(ratings.shift, {y: barsIn ? Math.max(0, distance + 10 - 40) : 0}, Math.max(0.001, time / play.playbackRate), {ease: FlxEase.quadOut});
		}
		for (i in 0...4)
		{
			var strum:StrumNote = play.strumLineNotes.members[i];
			var seen:Float = strum.frameHeight * baseScaleY * 0.6;
			var inset:Float = distance + 10;
			var y:Float = !barsIn ? homeStrumY[i] : ClientPrefs.data.downScroll ? FlxG.height - inset - (strum.height + seen) / 2 : inset - (strum.height - seen) / 2;
			moveStrum(i, {y: y}, time, barsIn ? FlxEase.quadOut : FlxEase.quadIn);
		}
	}

	// ---------------------------------------------------------------- eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (rememberStrums()) hideStrums(); // al empezar a mitad (-at, editor de charts), los eventos de antes llegan los primeros
		switch (eventName)
		{
			case 'yourselfEvents': yourselfEvent(value1.trim(), value2.trim());
			case 'Yourself SplitScreen': splitEvent(value1.trim());
			case 'Set customCamera Position': customCameraPosition(value1, value2);
			case 'Set customCamera Zoom': customCameraZoom(value1, Std.parseFloat(value2));
			case 'FlashCamera': flashCamera(value1, value2);
			case 'Cinematics (With HUD)':
				cinematics(value1, value2);
				moveForBars(value1, value2);

			case 'Video Player':
				if (value1.startsWith('EYE_TO_EYE')) showVideo(intro, true);
				else showVideo(breaking, true);

			case 'Change Character':
				// el motor esconde al anterior con transparencia, y este sombreado no la respeta: se quedaba toda la cancion
				// (dadMap solo tiene los que se añaden después: el primero está en el grupo y no en el mapa)
				for (other in play.dadGroup.members) if (other != null) other.visible = other == dad;
				shade(dad, -35);
				if (hud != null) hud.iconOpp.changeIcon(dad.healthIcon);
				play.remove(play.dadGroup, true);
				play.insert(play.members.indexOf(play.boyfriendGroup) + 1, play.dadGroup);

			case 'bloomFlash': if (ClientPrefs.data.flashing) filterEvent('shine', value1, value2);
			case 'bwFlash': filterEvent('bw', value1, value2);
			case 'chromFlash': filterEvent('chrom', value1, value2);
			case 'pixelFlash': filterEvent('pixel', value1, value2);

			case 'exeProp': setProp(value1.trim(), value2.trim());
		}
	}

	function filterEvent(name:String, value1:String, value2:String)
	{
		if (bank == null) return;
		var values:Array<String> = value1.split(',');
		var opts:Array<String> = value2.split(',');
		var from:Float = Std.parseFloat(values[0]);
		var to:Float = values.length > 1 ? Std.parseFloat(values[1]) : from;
		var seconds:Float = Std.parseFloat(opts[0]);
		if (Math.isNaN(from) || Math.isNaN(to)) return;
		bank.tween(name, from, to, Math.isNaN(seconds) ? 0.001 : seconds, LuaUtils.getTweenEaseByString(opts.length > 1 ? opts[1].trim() : ''));
	}

	/** Los "Set Property" del chart. */
	function setProp(name:String, text:String)
	{
		var light:FlxSprite = pieces['spotlight1'];
		switch (name)
		{
			case 'dad.animSuffix':
				dadSuffix = text;
				dad.idleSuffix = text;
				dad.recalculateDanceIdle();
				return;
			case 'boyfriend.animSuffix':
				bfSuffix = text;
				boyfriend.idleSuffix = text;
				boyfriend.recalculateDanceIdle();
				return;
		}
		var value:Float = Std.parseFloat(text);
		if (Math.isNaN(value)) return;
		switch (name)
		{
			case 'cameraSpeed': // la pone el exe en cada paso (stepSpeed)
			case 'camZoomingMult': play.camZoomingMult = value;
			case 'camZoomingDecay': play.camZoomingDecay = value;
			case 'camVideo.alpha':
				// a los 59 s tambien la pone a 0, mucho antes de su hora: pararlo ahi lo dejaba sin salir en toda la cancion (29/12/2026)
				if (value == 0 && breaking != null && breaking.started) dropVideo(breaking);
			case 'camGame.alpha': camGame.alpha = value;
			case 'camHUD.alpha':
				FlxTween.cancelTweensOf(camHUD, ['alpha']);
				camHUD.alpha = value;
			case 'BlackGraphicGame.alpha':
				FlxTween.cancelTweensOf(blackGame);
				blackGame.alpha = value;
			case 'spotlight1.scale.x': light.scale.x = value;
			case 'spotlight1.scale.y': light.scale.y = value;
			case 'spotlight1.alpha': light.alpha = value;
		}
	}

	function fade(obj:FlxSprite, to:Float, seconds:Float, ?ease:Float->Float)
	{
		if (obj == null) return;
		FlxTween.cancelTweensOf(obj, ['alpha']);
		FlxTween.tween(obj, {alpha: to}, Math.max(0.001, seconds / play.playbackRate), {ease: ease});
	}

	function fadeHUD(to:Float, seconds:Float)
	{
		FlxTween.cancelTweensOf(camHUD, ['alpha']);
		FlxTween.tween(camHUD, {alpha: to}, seconds / play.playbackRate);
	}

	function yourselfEvent(what:String, value:String)
	{
		var number:Float = Std.parseFloat(value);
		if (Math.isNaN(number)) number = 0;
		switch (what)
		{
			case 'fuckyoublackscreen': // detras sigue lo negro de la camara de juego: se ve el video
				if (firstBlack == null) return;
				play.remove(firstBlack, true);
				firstBlack.destroy();
				firstBlack = null;

			case 'startMiddleScroll':
				if (homeStrumY != null) for (i in 0...8) moveStrum(i, {y: homeStrumY[i]}, i < 4 ? 5 + i * 0.5 : 5 + (i - 4) * 0.5, FlxEase.smootherStepOut);

			case 'revealYourself':
				fade(blackGame, 0, 0.7);
				for (cam in [camLeft, camRight]) FlxTween.tween(cam, {alpha: 1}, 0.7 / play.playbackRate);
				dropVideo(intro);

			case 'separateNotes':
				if (homeStrumX == null) return;
				for (i in 0...8)
				{
					moveStrum(i, {x: homeStrumX[i]}, 6 + (i % 4) * 0.2, FlxEase.backOut);
					if (i < 4) moveStrum(i, {alpha: homeStrumAlpha[i]}, 3 + i * 0.5, FlxEase.smootherStepOut);
				}

			case 'fadeNotes':
				if (homeStrumX != null) for (i in 4...8) moveStrum(i, {alpha: 1}, 3 + (i - 4) * 0.5, FlxEase.smootherStepOut);

			case 'fadeHUD':
				if (value == 'appear') fadeHUD(1, 1);
				if (hud != null) for (part in hud.healthParts()) fade(part, value == 'appear' ? 1 : 0, value == 'appear' ? 3 : 1);

			case 'changeIcon':
				if (hud != null) hud.iconOpp.changeIcon('yourself-minilook');

			case 'tweenCamHUDAlphaDown': fadeHUD(number, 0.65);
			case 'fadeGameBro': fade(blackOther, 1, 2);

			case 'brokenStage':
				for (name in WHOLE) drop(name);
				for (name in BROKEN) pieces[name].alpha = 1;

			case 'showBuddies':
				for (i in 1...8) pieces['buddie$i'].visible = true;
				if (pieces.exists(value)) pieces[value].alpha = 1;

			case 'tweenInstancesAlpha':
				if (curBeat < 272) // los golpes al espejo
				{
					camGame.shake(0.01, 0.1);
					camHUD.shake(0.005, 0.1);
				}
				else for (clone in clones) fade(clone, number, 2);

			case 'lightsInteraction': spotlight(value);
			case 'showOffNewStage':
				for (name in room) if (pieces.exists(name)) setAlpha(name, 0);
				for (name in CITY) setAlpha(name, name == 'oberlai1' ? 0.5 : 1);
				if (gf != null) gf.visible = true;
				FlxTween.cancelTweensOf(blackGame);
				blackGame.alpha = 0;
				pieces['spotlight1'].visible = false;
				middleCam.set(1730, 950);
				dadCam.set(1350, 890);
				bfCam.set(2090, 1200);
				customCameraZoom('OGZoom', 1.05);

			case 'fadeBG':
				for (name in CITY) fade(pieces[name], 0, 10);
				fade(gf, 0, 10);
				for (name in room) if (pieces.exists(name)) fade(pieces[name], name == 'potinas' ? 0 : 1, 10);

			case 'cortinasBro':
				setAlpha('potinas', 1);
				pieces['potinas'].animation.play('close', true);

			case 'changeMiddlePos':
				middleCam.set(1730, 1100);
				dadCam.set(1350, 1000);
				bfCam.set(2200, 1150);
				customCameraZoom('OGZoom', 1);

			case 'yourselfTime':
				dadCam.set(1350, 1000);
				bfCam.set(2200, 1150);
				offsetBF = offsetDad = 10;

			case 'modchart1': if (homeStrumX != null) swap(false);
			case 'modchart1dot5': if (homeStrumX != null) swap(true);
			case 'modchart2': if (homeStrumX != null) strumsHome();
			case 'modchartstart': if (homeStrumX != null) startFocus();
			case 'endmodchart': if (homeStrumX != null) endFocus();
		}
	}

	function setAlpha(name:String, alpha:Float)
	{
		FlxTween.cancelTweensOf(pieces[name], ['alpha']);
		pieces[name].alpha = alpha;
	}

	function drop(name:String)
	{
		var spr:FlxSprite = pieces[name];
		if (spr == null) return;
		pieces.remove(name);
		play.remove(spr, true);
		spr.destroy();
	}

	function spotlight(what:String)
	{
		var light:FlxSprite = pieces['spotlight1'];
		var time:Float = 0.6 / play.playbackRate;
		switch (what)
		{
			case 'tweenToBF':
				FlxTween.tween(light, {x: light.x + 1000}, time, {ease: FlxEase.circOut});
				return;
			case 'dadAgain': light.x -= 1000;
			case 'bf': light.x += 1000;
		}
		FlxTween.cancelTweensOf(light.scale);
		FlxTween.tween(light.scale, {x: what == 'fade' ? 0 : 1}, time, {ease: what == 'fade' ? FlxEase.circIn : FlxEase.circOut});
	}

	// ---------------------------------------------------------------- pausa y muerte
	override function openSubState(SubState:flixel.FlxSubState)
	{
		for (video in [intro, breaking]) if (video != null) video.onSubState(true, SubState);
		if (!Std.isOfType(SubState, GameOverSubstate)) return;
		if (bank != null) bank.clear();
		camGame.alpha = 1;
		endSplit();
	}

	override function closeSubState()
	{
		for (video in [intro, breaking]) if (video != null) video.onSubState(false, null);
	}

	override function destroy()
	{
		for (video in [intro, breaking]) if (video != null) video.destroy();
		super.destroy();
	}
}

/**
 * La muerte del mod (scripts/raimbow death screens.hx): la imagen, un poco pixelada, que al seguir se deshace en cuadros cada vez mas
 * grandes mientras la camara se aleja (a 0,5) y sube 90 px, con un fundido a negro de 4 s que empieza a los 0,7 s.
 */
class YourselfGameOver extends GameOverCustom
{
	var shader:ErrorHandledRuntimeShader;
	var size:Float;
	var wait:Float;
	var top:Float;

	public function new()
	{
		super();
		endFadeTime = 4;
		wholeLastFrame = true;
	}

	override function create()
	{
		wait = -1;
		top = FlxG.camera.y;
		size = 0.1;
		FlxG.camera.zoom = 0.9;
		// El personaje es un atlas y el juego no le cuenta el tamano: la camara apuntaba a su esquina y el esqueleto tumbado quedaba fuera.
		// Como en el mod (medido en su video), va al centro del dibujo de la caida, mas la posicion de camara del personaje.
		@:privateAccess sub.camFollow.setPosition(sub.boyfriend.x + 429 + sub.boyfriend.cameraPosition[0],
			sub.boyfriend.y + 292 + sub.boyfriend.cameraPosition[1] + (backend.Raymond.playing ? 110 : 0));
		if (!ClientPrefs.data.shaders) return;
		shader = PlayState.instance.createRuntimeShader('yourself-pixelsplash');
		shader.setFloat('pixelsize', size);
		FlxG.camera.filters = [new ShaderFilter(shader)];
	}

	override function update(elapsed:Float)
	{
		if (wait < 0) return;
		wait += elapsed;
		var done:Float = Math.max(0, Math.min(1, (wait - 0.7) / 4));
		var away:Float = FlxEase.smootherStepInOut(done);
		FlxG.camera.zoom = 0.9 - 0.4 * away;
		FlxG.camera.y = top - 90 * away;
		if (shader == null) return;
		size = 0.1 + 49.9 * FlxEase.sineInOut(done);
		shader.setFloat('pixelsize', size);
	}

	override function confirm() wait = 0;
}
