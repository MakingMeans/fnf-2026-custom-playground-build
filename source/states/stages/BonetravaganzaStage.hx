package states.stages;

import flixel.FlxBasic;
import objects.Character;
import objects.HoldToSkip;
import objects.Note;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

/**
 * Bonetravaganza (Friday Night Dustin'), escenario "bone_stage" (data/stages/bone_stage.xml + bone_stage.hx,
 * songs/bonetravaganza/scripts/song_events.hx y stage_closeup.hx, songs/ui_countdown.hx y data/notes/NOTE_undyne.hx del
 * mod; 17/12/2026). Papyrus (strumline 0) contra BF (1); Sans (2) y Undyne (3) cantan ocultos hasta los pasos 1404 y
 * 2408; la GF del escenario (4, sin notas) cambia entre tres atlas (sin fuego, fuego rojo, fuego azul: precargados).
 *
 * Orden de dibujo (bone_stage.hx): Undyne, Tenna (la tele apagada), la sala (con el hueco de la tele), fondo y primer
 * plano de la guitarra, fantasmas, GF, Papyrus, BF, Sans, luces, el personaje del fondo (bg_char) y el primer plano de la
 * guitarra.
 *
 * La tele (stage_closeup.hx): una camara (`tvScreen`) DEBAJO de camGame (que pasa a fondo transparente) que se coloca
 * cada fotograma sobre el hueco de la tele de la sala (el rectangulo de mundo de 1800x1000 en BF - (660, 650)) y vuelve a
 * dibujar todo lo de camGame con otro encuadre segun a quien enfoca la camara (Papyrus, BF, Sans o la GF), con bloom,
 * saturacion, contraste, ruido "static", ruido de cinta y vineta. Se ve cuando Tenna no esta opaca ("toggleTv": I LOVE
 * TV / I HATE TV). Aqui solo se dibuja cuando se ve (sin video, con camGame y la sala visibles): la camara oculta no
 * cuesta nada.
 *
 * Shaders: bloom_new (tamano 100, 16 direcciones, calidad 5, umbral 0.85) en camGame, en la tele y en los videos; los de
 * la tele solo mientras se ve y los de los videos solo mientras hay uno (antes: siempre, sobre una camara vacia).
 *
 * Pasos (150 BPM, 0,1 s cada uno): cuenta atras del mod (3, 2, 1, go) en 144-156 (la del principio no sale); rotulo en
 * el 292; 1404 sale Sans (y el de detras, que bota de 1422 a 1472); 1896-1960 Papyrus se aparta; 2408 sale Undyne y en
 * 2416 sube el corazon; 2992 las flechas se mueven 320 px a la izquierda; 3112 empieza la guitarra (otro fondo, solo BF
 * guitarrista, flechas "guitar" desde 303 s); 3252 salen los fantasmas.
 * El video de entrada (8,7 s) se salta con el HoldToSkip comun (mantener Esquivar 1 s): la cancion salta a 25,6 s.
 */
@:access(states.PlayState)
@:access(flixel.FlxBasic)
@:access(flixel.FlxCamera)
class BonetravaganzaStage extends DustinStage
{
	static inline final PATH:String = 'bonetravaganza/bone_stage/';
	/** skipCutscene: la cancion salta a 25,6 s y el video de entrada (que empieza a 8,697 s) a lo que le toca. */
	static inline final SKIP_TO:Float = 25600;
	static inline final INTRO_START:Float = 8697;
	/** stage_closeup.hx: rectangulo de mundo de la tele respecto a BF y su tamano en pantalla con el zoom de 0.45. */
	static inline final TV_W:Float = 1800;
	static inline final TV_H:Float = 1000;
	static inline final TV_BASE_ZOOM:Float = 0.45;
	/** NOTE_undyne: la ventana del mod (hitWindow 250 x 0.7, la mitad) y 255 ms de viaje antes. */
	static inline final UNDYNE_FINISH:Float = 87.5;
	static inline final UNDYNE_START:Float = 87.5 + 255;
	/** NOTE_undyne: baseScrollFactor 0.35 frente al 0.45 de las demas notas. */
	static inline final UNDYNE_SCROLL:Float = 0.35 / 0.45;
	static inline final STRUM_SHIFT:Float = -320;

	var sprites:Map<String, FlxSprite>;
	var heart:FlxSprite;
	var bouncingTween:FlxTween;
	var lastStep:Int;

	// la tele
	var tvScreen:FlxCamera;
	var tvDrawer:BonetravaganzaTvDrawer;
	var tvWorldX:Float;
	var tvWorldY:Float;
	var tvScrollX:Float;
	var tvScrollY:Float;
	var tvScrollZoom:Float;
	var tvTime:Float;
	var tvOn:Bool;

	// shaders
	var bloomNew:ErrorHandledRuntimeShader;
	var tvStatic:ErrorHandledRuntimeShader;
	var tapeNoise:ErrorHandledRuntimeShader;
	var tvVignette:ErrorHandledRuntimeShader;

	// salto del video de entrada
	var skipper:HoldToSkip;
	// ui_strumoverlay.hx: franja negra detras de las flechas
	var shades:Array<FlxSprite>;
	var shadeAlpha:Float;
	var skipDone:Bool;

	override function create()
	{
		super.create();
		playerLine = 1; // BF
		opponentLine = 0; // Papyrus
		cameraTarget = 0;
		lastStep = -1;
		replaySteps = true;
		autoTitleCard = false; // sale en el paso 292
		play.skipCountdown = true; // introLength = 1 y la cuenta atras del principio cancelada (sale en el paso 144)
		skipDone = false;
		tvScrollX = 850;
		tvScrollY = 1300;
		tvScrollZoom = 1;
		tvTime = 0;
		tvOn = false;
		vals = ['static' => 7.0];

		// bone_stage.xml (con el orden de bone_stage.hx: Tenna detras de la sala)
		sprites = new Map();
		addSprite('tenna', 0, 0, [['idle', 'tenna idle', 24, true]]);
		addSprite('room', 0, 0);
		addSprite('guitar_background', 0, 0, [['idle', 'guitar_background', 24, true]]).visible = false;
		addSprite('ghosts', 0, 0, [['idle', 'ghosts', 24, true]]).visible = false;
	}

	function addSprite(tag:String, x:Float, y:Float, ?anims:Array<Array<Dynamic>>, scrollX:Float = 1):FlxSprite
	{
		var spr:FlxSprite = stageSprite(PATH + tag, x, y, 1, scrollX, 1, anims);
		sprites.set(tag, spr);
		add(spr);
		return spr;
	}

	override function buildStageShaders()
	{
		// bone_stage.hx (camGame) y stage_closeup.hx (la tele)
		bloomNew = makeShader('dustin-bloom_new', ['size' => 100.0, 'brightness' => 1.1, 'directions' => 16.0, 'threshold' => 0.85]);
		if (bloomNew != null) bloomNew.setInt('quality', 5);
		stageGameShaders = [bloomNew];
		tvStatic = makeShader('dustin-static', ['time' => 0.0, 'strength' => 7.0]);
		tapeNoise = makeShader('dustin-tapenoise', ['time' => 0.0, 'strength' => 1.0]);
		if (tapeNoise != null) tapeNoise.setFloatArray('res', [FlxG.width, FlxG.height]);
		tvVignette = makeShader('dustin-coloredVignette', ['strength' => 0.4, 'amount' => 0.4]);
		if (tvVignette != null)
		{
			tvVignette.setBool('transperency', false);
			tvVignette.setFloatArray('color', [0, 0, 0]);
		}
	}

	override function barsHidden():Bool
		return play.distractionsHidden();

	override function createPost()
	{
		super.createPost();

		// NOTE_undyne.hx coloca la nota con 0.35 x velocidad en vez del 0.45 normal (baseScrollFactor): caen un 22 % mas
		// despacio (llegan a la vez, pero se ven mas cerca de las flechas). multSpeed lo hace sin tocar el downscroll.
		for (note in play.unspawnNotes) if (note.noteType == 'NOTE_undyne') note.multSpeed = UNDYNE_SCROLL;

		// bone_stage.hx: Sans y Undyne ocultos; Undyne detras de Tenna, Sans justo despues de BF y detras de el las luces y
		// el personaje del fondo; el primer plano de la guitarra el ultimo
		var sans:Character = lineChars.get(2);
		var undyne:Character = lineChars.get(3);
		for (char in [sans, undyne]) if (char != null)
		{
			char.visible = false;
			remove(char, true);
		}
		if (undyne != null) insert(members.indexOf(sprites.get('tenna')), undyne);
		var index:Int = members.indexOf(boyfriendGroup) + 1;
		if (sans != null) insert(index++, sans);
		for (tag in ['lights', 'bg_char', 'guitar_foreground'])
		{
			var spr:FlxSprite = switch (tag)
			{
				case 'bg_char': stageSprite(PATH + tag, 240, 200, 1, 1.3, 1, [['idle', 'bg_char idle', 24, true]]);
				case 'guitar_foreground': stageSprite(PATH + tag, 0, 0, 1, 1, 1, [['idle', 'guitar_foreground', 24, true]]);
				default: stageSprite(PATH + tag, 0, 0);
			}
			sprites.set(tag, spr);
			insert(index++, spr);
		}
		sprites.get('guitar_foreground').visible = false;

		// song_events.hx: el corazon (detras de todo lo que se anade luego, en camGame)
		heart = new FlxSprite().loadGraphic(Paths.image(PATH + 'monster_heart'));
		var s:Float = scaleFor(PATH + 'monster_heart', 0.1);
		heart.scale.set(s, s);
		heart.updateHitbox();
		heart.antialiasing = false;
		heart.setPosition(2000, 1200);
		heart.alpha = 0;
		add(heart);

		// la tele: camara debajo de camGame (insert_camera(tvScreen, 0)); camGame pasa a fondo transparente
		tvScreen = new FlxCamera(0, 0, Std.int(TV_W), Std.int(TV_H));
		tvScreen.bgColor = FlxColor.BLACK;
		tvScreen.visible = false;
		FlxG.game.addChildAt(tvScreen.flashSprite, FlxG.game.getChildIndex(camGame.flashSprite));
		FlxG.cameras.list.insert(0, tvScreen);
		for (i in 0...FlxG.cameras.list.length) FlxG.cameras.list[i].ID = i;
		camGame.bgColor = FlxColor.TRANSPARENT;
		// donde esta la tele en el mundo: boyfriend.x/y del mod al empezar (BF normal) - (660, 650)
		tvWorldX = boyfriend.x - 660;
		tvWorldY = boyfriend.y - 650;
		tvDrawer = new BonetravaganzaTvDrawer(this);
		insert(0, tvDrawer);
		// antes que applyTilt (que coloca el lienzo de cada camara con su tamano)
		FlxG.signals.preDraw.remove(applyTilt);
		FlxG.signals.preDraw.add(placeTv);
		FlxG.signals.preDraw.add(applyTilt);

		// song_events.hx: pantalla en negro hasta el primer "Screen Coverer"; aviso para saltar el video de entrada
		screenCoverer([false, 0xFF000000, 1, 4, 'linear', 'In', 'camHUD', 'front']);
		skipper = new HoldToSkip(skipVideo, overlayCam);
		skipper.fades = true;
		add(skipper);
		refreshFilters();
		for (tag => spr in sprites) zoomWatch.set(tag, spr); // pruebas: escala en pantalla (dustin_perf.txt)
	}

	// ------------------------------------------------------------------ la tele
	function tennaAlpha():Float
		return sprites.get('tenna').alpha;

	/** Lo que hacen update() y draw() de stage_closeup.hx antes de dibujar: si se ve, donde y con que encuadre. */
	function placeTv()
	{
		if (tvScreen == null) return;
		var room:FlxSprite = sprites.get('room');
		tvOn = tennaAlpha() != 1 && camGame.visible && !videoPlaying && room.visible;
		tvScreen.visible = tvOn;
		if (tvDrawer != null) tvDrawer.visible = tvOn;
		if (!tvOn) return;

		// encuadre segun a quien enfoca la camara (Undyne: el que hubiera)
		switch (cameraTarget)
		{
			case 0:
				tvScrollX = 850;
				tvScrollY = 1000;
				tvScrollZoom = 1;
			case 4:
				tvScrollX = 1600;
				tvScrollY = 1000;
				tvScrollZoom = 1;
			case 2:
				tvScrollX = 850;
				tvScrollY = 1300;
				tvScrollZoom = 1;
			case 1:
				tvScrollX = 2250;
				tvScrollY = 1300;
				tvScrollZoom = 1.1;
		}

		// scaleTVToWorld: el rectangulo de mundo de la tele en la pantalla de camGame
		var z:Float = camGame.zoom;
		var px:Float = camGame.x + (tvWorldX - camGame.scroll.x - camGame.width * 0.5) * z + camGame.width * 0.5;
		var py:Float = camGame.y + (tvWorldY - camGame.scroll.y - camGame.height * 0.5) * z + camGame.height * 0.5;
		var w:Float = TV_W * z;
		var h:Float = TV_H * z;
		// boundTvScreenX/Y: con bandas negras a los lados (ventana sin pantalla completa) no se sale del juego
		if (!FlxG.fullscreen && FlxG.scaleMode.offset.x > 0)
		{
			if (px < 0)
			{
				w += px;
				px = 0;
			}
			var endX:Float = FlxG.scaleMode.offset.x + (px + w) * FlxG.scaleMode.scale.x;
			var gameEnd:Float = FlxG.scaleMode.offset.x + FlxG.scaleMode.gameSize.x;
			if (endX > gameEnd) w -= Math.ceil((endX - gameEnd) / FlxG.scaleMode.scale.x);
		}
		if (!FlxG.fullscreen && FlxG.scaleMode.offset.y > 0 && py < 1 / FlxG.scaleMode.scale.y)
		{
			h += py;
			py = 1 / FlxG.scaleMode.scale.y;
		}
		tvScreen.x = px;
		tvScreen.y = py;
		tvScreen.width = Std.int(Math.max(1, w));
		tvScreen.height = Std.int(Math.max(1, h));
		tvScreen.angle = camGame.angle;

		// updateTVViewport
		var ogW:Int = Std.int(TV_W * TV_BASE_ZOOM);
		var ogH:Int = Std.int(TV_H * TV_BASE_ZOOM);
		tvScreen.zoom = tvScrollZoom * (tvScreen.height / ogH);
		tvScreen.scroll.set(tvScrollX + (ogW - tvScreen.width) * tvScrollZoom, tvScrollY + (ogH - tvScreen.height) * tvScrollZoom);
	}

	/** draw() de stage_closeup.hx: todo lo visible de camGame, otra vez, en la tele (en el orden del escenario). */
	public function drawTv()
	{
		if (!tvOn) return;
		for (member in play.members) drawIntoTv(member);
	}

	function drawIntoTv(basic:FlxBasic)
	{
		if (basic == null || !basic.exists || !basic.visible || basic == tvDrawer) return;
		if (Std.isOfType(basic, FlxSpriteGroup))
		{
			var group:FlxSpriteGroup = cast basic;
			if (group._cameras != null && !group._cameras.contains(camGame)) return;
			for (member in group.members) drawIntoTv(member);
			return;
		}
		if (!Std.isOfType(basic, FlxSprite)) return;
		var spr:FlxSprite = cast basic;
		if (spr.alpha <= 0) return;
		var cams:Array<FlxCamera> = spr._cameras;
		if (cams != null ? (cams.length != 1 || cams[0] != camGame) : !FlxCamera._defaultCameras.contains(camGame)) return;
		spr._cameras = [tvScreen];
		noteZoomOf(spr);
		spr.draw();
		spr._cameras = cams;
	}

	/** toggleTv del mod: "I LOVE TV..." la enciende (Tenna se va y el ruido baja de 60 a 7), "I HATE TV..." la apaga. */
	function toggleTv(text:String)
	{
		var tenna:FlxSprite = sprites.get('tenna');
		if (text.indexOf('I LOVE TV') == 0)
		{
			FlxTween.cancelTweensOf(tenna, ['alpha']);
			FlxTween.tween(tenna, {alpha: 0}, 0.65);
			tweenVal('static', 60, 7, 0, null, null, 0.8);
		}
		else if (text.indexOf('I HATE TV') == 0)
		{
			FlxTween.cancelTweensOf(tenna, ['alpha']);
			FlxTween.tween(tenna, {alpha: 1}, 0.65);
		}
	}

	// ------------------------------------------------------------------ shaders
	override function applyActiveFilters()
	{
		super.applyActiveFilters();
		if (tvScreen != null)
		{
			var list:Array<ErrorHandledRuntimeShader> = [];
			if (tvOn)
			{
				// sin saturacion ni contraste: stage_closeup.hx los pone en create(), antes de que existan
				list = [bloomNew];
				if (val('static') > 0) list.push(tvStatic);
				list.push(tapeNoise);
				list.push(tvVignette);
			}
			setFiltersIfChanged(tvScreen, [for (s in list) if (s != null) s]); // sin shaders, makeShader da null
		}
		// bone_stage.hx postCreate: los videos con contraste, saturacion y bloom_new (solo mientras hay uno)
		if (videoCam != null)
		{
			var list:Array<ErrorHandledRuntimeShader> = [];
			if (videoPlaying)
			{
				if (contrast != null && shaderActive(contrast)) list.push(contrast);
				if (saturation != null && shaderActive(saturation)) list.push(saturation);
				list.push(bloomNew);
			}
			setFiltersIfChanged(videoCam, [for (s in list) if (s != null) s]);
		}
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		tvTime += elapsed;
		if (tvStatic != null)
		{
			tvStatic.setFloat('time', tvTime);
			tvStatic.setFloat('strength', val('static'));
		}
		if (tapeNoise != null) tapeNoise.setFloat('time', tvTime);
		updateSkip();
	}

	override function updatePost(elapsed:Float)
	{
		updateShades();
		super.updatePost(elapsed);
		updateUndyneNotes();
	}

	/** NOTE_undyne.hx: llegan girando desde la flecha opuesta (0<->2, 1<->3) y se colocan con un rebote. */
	function updateUndyneNotes()
	{
		for (note in play.notes.members)
		{
			if (note == null || !note.alive || !note.mustPress || note.noteType != 'NOTE_undyne') continue;
			var target:StrumNote = play.playerStrums.members[note.noteData % 4];
			var from:StrumNote = play.playerStrums.members[(note.noteData + 2) % 4];
			if (target == null || from == null) continue;
			var targetX:Float = target.x + (target.width - note.width) / 2;
			var startX:Float = from.x + (from.width - note.width) / 2;
			var until:Float = note.strumTime - Conductor.songPosition;
			if (until >= UNDYNE_START)
			{
				note.x = startX;
				note.angle = 90;
			}
			else if (until <= UNDYNE_FINISH)
			{
				note.x = targetX;
				note.angle = 0;
			}
			else
			{
				var progress:Float = FlxEase.backOut(FlxMath.bound(1 - (until - UNDYNE_FINISH) / (UNDYNE_START - UNDYNE_FINISH), 0, 1));
				note.x = FlxMath.lerp(startX, targetX, progress);
				note.angle = FlxMath.lerp(90, 0, progress);
			}
		}
	}

	// ------------------------------------------------------------------ video de entrada que se puede saltar
	function updateSkip()
	{
		if (!skipDone)
		{
			if (Conductor.songPosition >= SKIP_TO) finishSkip();
			else if (skipper != null && members[members.length - 1] != skipper)
			{
				// siempre encima de lo que se haya anadido despues (insert(9999) del mod)
				remove(skipper, true);
				add(skipper);
			}
			return;
		}
		// saltado antes de que empezara el video: el video arranca (con los eventos que se han pasado) donde le toca
		#if VIDEOS_ALLOWED
		var intro:FlxVideoSprite = videos != null ? videos.get('intro_b') : null;
		if (intro != null && curVideo == intro && Conductor.songPosition > SKIP_TO && intro.bitmap != null
			&& haxe.Int64.toInt(intro.bitmap.time) < SKIP_TO - INTRO_START)
			intro.bitmap.time = Std.int(SKIP_TO - INTRO_START);
		#end
	}

	function skipVideo()
	{
		if (Conductor.songPosition < SKIP_TO)
		{
			play.setSongTime(SKIP_TO);
			play.clearNotesBefore(SKIP_TO);
			#if VIDEOS_ALLOWED
			if (curVideo != null && curVideo.bitmap != null && curVideo == videos.get('intro_b'))
				curVideo.bitmap.time = Std.int(SKIP_TO - INTRO_START);
			#end
		}
		finishSkip();
	}

	function finishSkip()
	{
		skipDone = true;
		if (skipper != null) skipper.finish();
	}

	// ------------------------------------------------------------------ pasos
	/** Psych solo avisa del ultimo paso si en un fotograma pasan varios: se recorren de uno en uno. */
	override function stepHit()
	{
		while (lastStep < curStep)
		{
			lastStep++;
			runStep(lastStep);
		}
	}

	/** countdown(n) de Codename con lo del mod (game/ui/3, 2, 1, go en camHUD2 y sus sonidos). */
	function countdown(n:Int)
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('dustin/countdown/' + ['3', '2', '1', 'go'][n]));
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.screenCenter();
		spr.cameras = [overlayCam];
		add(spr);
		FlxTween.tween(spr, {y: spr.y + 100, alpha: 0}, Conductor.crochet / 1000, {ease: FlxEase.cubeInOut, onComplete: function(_)
		{
			remove(spr, true);
			spr.destroy();
		}});
		FlxG.sound.play(Paths.sound('dustin/' + ['intro3', 'intro2', 'intro1', 'introGo'][n]), 0.6);
	}

	function runStep(step:Int)
	{
		switch (step)
		{
			case 144: countdown(0);
			case 148: countdown(1);
			case 152: countdown(2);
			case 156: countdown(3);
			case 292:
				if (hud != null) hud.showTitleCard();
			case 1404:
				var sans:Character = lineChars.get(2);
				if (sans != null) sans.visible = true;
				sprites.get('bg_char').y += 600;
				dad.x += 200;
				dad.y -= 50;
			case 1422:
				var bgChar:FlxSprite = sprites.get('bg_char');
				FlxTween.tween(bgChar, {y: bgChar.y - 600}, 0.7, {ease: FlxEase.quadOut, onComplete: function(_)
				{
					// startBouncing
					bouncingTween = FlxTween.tween(bgChar, {y: bgChar.y + 100}, 0.5, {type: PINGPONG, ease: FlxEase.sineInOut});
				}});
			case 1472:
				if (bouncingTween != null) bouncingTween.cancel();
				bouncingTween = null;
			case 1896:
				FlxTween.tween(dad, {x: dad.x + 550, y: dad.y + 30}, 0.7, {ease: FlxEase.quintInOut});
			case 1960:
				FlxTween.tween(dad, {x: dad.x - 550, y: dad.y - 30}, 0.7, {ease: FlxEase.quintInOut});
			case 2408:
				var undyne:Character = lineChars.get(3);
				if (undyne != null) undyne.visible = true;
			case 2416:
				FlxTween.tween(heart, {y: 700, alpha: 1}, 3, {ease: FlxEase.quadOut});
			case 2436:
				heart.visible = false;
				camGame.shake(0.05, 0.3);
			case 2992:
				shiftStrums();
			case 3104:
				if (hud != null) for (txt in [hud.scoreTxt, hud.accuracyTxt, hud.missesTxt])
				{
					FlxTween.cancelTweensOf(txt, ['alpha']);
					FlxTween.tween(txt, {alpha: 1}, 1, {ease: FlxEase.quadOut});
				}
				for (strum in play.playerStrums.members)
				{
					FlxTween.cancelTweensOf(strum, ['alpha']);
					FlxTween.tween(strum, {alpha: 1}, 1, {ease: FlxEase.quadOut});
				}
			case 3112:
				showShades();
				sprites.get('guitar_background').visible = sprites.get('guitar_foreground').visible = true;
				for (tag in ['room', 'tenna', 'lights', 'bg_char']) sprites.get(tag).visible = false;
				dad.visible = false;
				for (line in [3, 2, 4])
				{
					var char:Character = lineChars.get(line);
					if (char != null) char.visible = false;
				}
			case 3124:
				camGame.shake(0.04, 0.3);
			case 3252:
				camGame.shake(0.02, 0.2);
				sprites.get('ghosts').visible = true;
			case 3412:
				FlxTween.num(shadeAlpha, 0, 0.6, {ease: FlxEase.quadOut}, function(v:Float) shadeAlpha = v);
		}
	}

	/** En la guitarra el mod pone detras de las flechas una franja negra al 25 % (parche 1.2.3: "to be less confusing"). */
	function showShades()
	{
		shadeAlpha = 0.25;
		if (shades != null) return;
		shades = [];
		for (i in 0...2)
		{
			var shade:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
			shade.cameras = [camHUD];
			shade.origin.set(0, 0);
			shade.active = shade.visible = false;
			play.insert(play.members.indexOf(play.noteGroup), shade);
			shades.push(shade);
		}
	}

	function updateShades()
	{
		if (shades == null) return;
		for (i => group in [play.opponentStrums, play.playerStrums])
		{
			var shade:FlxSprite = shades[i];
			var top:Float = 0;
			for (strum in group.members) if (strum.visible) top = Math.max(top, strum.alpha);
			shade.alpha = shadeAlpha * top;
			// con middlescroll las del rival van a los lados del jugador: solo la suya
			shade.visible = shade.alpha > 0.001 && (i == 1 || !ClientPrefs.data.middleScroll);
			if (!shade.visible) continue;
			var first:StrumNote = group.members[0];
			var last:StrumNote = group.members[group.members.length - 1];
			shade.setPosition(first.x - 15, -FlxG.height);
			shade.scale.set(last.x - first.x + first.width + 30, FlxG.height * 3);
		}
	}

	/**
	 * shiftStrums: todas las flechas 320 px a la izquierda (las del jugador quedan en el centro para la guitarra). Con el
	 * middlescroll de Psych las del jugador ya estan en el centro: solo se mueven las del rival.
	 */
	function shiftStrums()
	{
		for (group in [play.opponentStrums, play.playerStrums])
		{
			if (group == play.playerStrums && ClientPrefs.data.middleScroll) continue;
			for (strum in group.members) FlxTween.tween(strum, {x: strum.x + STRUM_SHIFT}, 0.5, {ease: FlxEase.quadOut});
		}
	}

	// ------------------------------------------------------------------ eventos
	override function scriptCall(func:String, args:String)
	{
		switch (func)
		{
			case 'toggleTv': toggleTv(args);
		}
	}

	override function destroy()
	{
		FlxG.signals.preDraw.remove(placeTv);
		if (tvScreen != null && FlxG.cameras.list.contains(tvScreen)) FlxG.cameras.remove(tvScreen);
		tvScreen = null;
		super.destroy();
	}
}

/** Lo que dibuja la tele (draw() de stage_closeup.hx): un FlxBasic al principio del estado. */
class BonetravaganzaTvDrawer extends FlxBasic
{
	var stage:BonetravaganzaStage;

	public function new(stage:BonetravaganzaStage)
	{
		super();
		this.stage = stage;
		visible = false;
	}

	override function draw()
		stage.drawTv();
}
