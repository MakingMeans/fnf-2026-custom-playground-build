package states.stages;

import flixel.FlxBasic;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxFrame;
import flixel.math.FlxMatrix;
import flixel.math.FlxRect;
import flixel.sound.FlxSound;
import openfl.Vector;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.display.Shape;
import openfl.display3D.Context3DTextureFormat;
import openfl.geom.ColorTransform;
import objects.Character;
import objects.Note;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.DustinStage.DustinZoomSprite;
import states.stages.objects.DustinHUD.DustinIconGroup;

/**
 * The Uprising (Friday Night Dustin'), escenario "surface" (data/stages/surface.xml + surface.hx y
 * songs/the-uprising/scripts/song_ui.hx del mod; 17/12/2026). Tankman (strumline 0) contra BF (1) en la superficie, al
 * atardecer. Pico (2) aparece en el paso 1336; tres fantasmas (3 Tankman, 4 Steve, 5 el bateria) y Steve (6) cantan
 * en otra capa; "player_uprising" repite detras de BF lo que acierta el jugador.
 *
 * Como el mod (createSpriteBuffer), dos capas se dibujan en una camara aparte que copia a camGame y su imagen se pinta
 * en camGame como un sprite con shader (`UprisingBuffer`, dibujo a textura en la grafica): el fondo (sol, montanas,
 * ciudad, hierba y los dos rotulos) con calor (heatwave), detras del suelo; y los fantasmas con agua
 * (waterDistortion), detras de Pico. Mientras no hay ningun fantasma a la vista esa capa no se dibuja.
 *
 * Sombras (initializeShadow): Tankman, BF y Pico llevan debajo su silueta volteada, aplastada e inclinada sobre el
 * suelo, con el shader shadowProcess y fundido MULTIPLY (`UprisingShadow`, triangulos como el mod).
 *
 * Filtros, solo los que cambian algo: camGame darkenbutlights (oscuro al empezar y en dos tramos; a 0 no se pone) y
 * bloom_new (siempre), mas los de los eventos; camHUD bloom_new desde el paso 240 (el mod lo quitaba al empezar) y los
 * de los eventos.
 *
 * Como en el mod: en el paso 400 el umbral del bloom sube desde el del oscurecido (0.105) hasta 0.7 en un segundo
 * (`FlxTween.num(darkenShader.threshold, ...)`, su script); el bateria pasa en el paso 1600 detras del suelo en la lista
 * pero sigue en la capa de los fantasmas. Iconos (song_ui.hx): desde el paso 1336 el de Pico se une al de Tankman
 * (UprisingIcons; mismo orden que el mod, [Tankman, Pico]: delante el de quien enfoca la camara, el de Pico si la
 * camara esta en BF, y Tankman siempre en los pasos que lo fuerzan), y Pico no pierde.
 */
@:access(states.PlayState)
class UprisingStage extends DustinStage
{
	static inline final PATH:String = 'the-uprising/surface/';
	static final DIRS:Array<String> = ['LEFT', 'DOWN', 'UP', 'RIGHT'];

	var sprites:Map<String, FlxSprite>;
	var bgBuffer:UprisingBuffer;
	var ghostBuffer:UprisingBuffer;
	var buffersOn:Bool;
	var shadows:Array<UprisingShadow>;

	// shaders
	var darken:ErrorHandledRuntimeShader;
	var bloomNew:ErrorHandledRuntimeShader;
	var bloomHud:ErrorHandledRuntimeShader;
	var heat:ErrorHandledRuntimeShader;
	var heatSun:ErrorHandledRuntimeShader;
	var wave:ErrorHandledRuntimeShader;
	var hudBloomOn:Bool;
	var bloomQuality:Int;

	// personajes
	var pico:Character;
	var tankmanGhost:Character;
	var steveGhost:Character;
	var drummer:Character;
	var steve:Character;
	var playerChar:Character;
	var playerLastHit:Float;
	var picoVoice:FlxSound;

	// rotulos
	var titleCard:FlxSprite;
	var picoLabel:FlxSprite;

	// fantasmas flotando
	var time:Float;
	var floatPhase:Float;
	var floatRadius:Float;
	var floatSpeed:Float;
	var targetRadius:Float;
	var targetSpeed:Float;
	var baseTankmanX:Float;
	var baseTankmanY:Float;
	var baseSteveX:Float;
	var baseSteveY:Float;
	var canFloat:Bool;
	var isResetting:Bool;
	var drummerPhase:Float;
	var drummerBaseX:Float;
	var drummerBaseY:Float;
	var drummerMotion:Bool;

	var lastStep:Int;
	var picoIcons:UprisingIcons;

	override function create()
	{
		super.create();
		playerLine = 1; // BF
		opponentLine = 0; // Tankman
		autoTitleCard = false; // los rotulos son text_appear2 (paso 40) y text_appear (Pico, paso 1344)
		lastStep = -1;
		replaySteps = true;
		time = floatPhase = drummerPhase = playerLastHit = 0;
		floatRadius = targetRadius = 20;
		floatSpeed = targetSpeed = 2;
		canFloat = true;
		isResetting = drummerMotion = hudBloomOn = false;
		bloomQuality = 3;
		shadows = [];
		vals = ['darken' => 0.0, 'bloomSize' => 60.0, 'bloomThr' => 0.7, 'bloomBright' => 2.0];

		// el naranja del cielo, detras de todo
		var sky:FlxSprite = new FlxSprite(-1800, -600).makeGraphic(1, 1, 0xFFDE861A);
		sky.scale.set(6000, 1400);
		sky.updateHitbox();
		sky.setPosition(-1800, -600);
		insert(0, sky);

		// surface.xml (updateHitbox="true": la escala no mueve la esquina)
		sprites = new Map();
		addSprite('sunUnderlay', 'sun_underlay_25p', -1590, -730, 3.5, 0.4, 0.85, true);
		var sun:FlxSprite = addSprite('sun', 'sun_50p', -150, -250, 1.75, 0.4, 0.85, true);
		sun.blend = BlendMode.ADD;
		sun.alpha = 0.55;
		addSprite('mountain', 'mountain_50p', -660, 0, 2, 0.6, 0.9, true);
		addSprite('city', 'city_50p', -1532, -651, 2, 0.8, 0.93, true);
		addSprite('grass', 'grass_50p', -2261, -33, 2, 0.9, 1, true);
		addSprite('ground', 'ground', -2483, 913, 1, 1, 1, false);
	}

	function addSprite(tag:String, image:String, x:Float, y:Float, scale:Float, scroll:Float, zoomFactor:Float, hitbox:Bool):FlxSprite
	{
		var spr:FlxSprite = stageSprite(PATH + image, x, y, scale, scroll, scroll, null, zoomFactor);
		if (hitbox)
		{
			spr.updateHitbox();
			spr.setPosition(x, y);
		}
		sprites.set(tag, spr);
		add(spr);
		return spr;
	}

	inline function sprite(tag:String):FlxSprite
		return sprites.get(tag);

	// ------------------------------------------------------------------ camaras y shaders
	override function createCameras()
	{
		super.createCameras();
		buffersOn = ClientPrefs.data.shaders && FlxG.stage.context3D != null;
		if (!buffersOn) return;
		bgBuffer = new UprisingBuffer(camGame);
		ghostBuffer = new UprisingBuffer(camGame);
	}

	override function buildStageShaders()
	{
		darken = makeShader('dustin-darkenbutlights', ['strength' => 0.0, 'threshold' => 0.105, 'gradientY' => 0.32, 'gradientHeight' => 0.125]);
		if (darken != null) darken.setFloatArray('tint', [0.042, 0.032, 0.15, 0.9]);
		bloomNew = makeShader('dustin-bloom_new', ['size' => 60.0, 'brightness' => 2.0, 'directions' => 16.0, 'threshold' => 0.7]);
		bloomHud = makeShader('dustin-bloom_new', ['size' => 20.0, 'brightness' => 1.78, 'directions' => 16.0, 'threshold' => 0.75]);
		if (bloomHud != null) bloomHud.setInt('quality', 3);
		heat = makeShader('dustin-heatwave', ['time' => 0.0, 'speed' => 0.2, 'strength' => 0.4]);
		if (heat != null) heat.setBool('even', false);
		heatSun = makeShader('dustin-heatwave', ['time' => 0.0, 'speed' => 0.1, 'strength' => 1.2]);
		if (heatSun != null) heatSun.setBool('even', false);
		wave = makeShader('dustin-waterDistortion', ['time' => 0.0, 'strength' => 0.125]);
		stageGameShaders = [darken, bloomNew];
		stageHudShaders = [bloomHud];
	}

	override function stageShaderActive(s:ErrorHandledRuntimeShader):Bool
	{
		if (s == darken) return val('darken') != 0; // con strength 0 el shader deja cada pixel igual
		if (s == bloomNew) return val('bloomSize') > 0 && val('bloomBright') > 0;
		if (s == bloomHud) return hudBloomOn;
		return true;
	}

	override function createPost()
	{
		super.createPost();
		pico = charOfLine(2);
		tankmanGhost = charOfLine(3);
		steveGhost = charOfLine(4);
		drummer = charOfLine(5);
		steve = charOfLine(6);
		for (c in [pico, tankmanGhost, steveGhost, drummer, steve]) if (c != null) c.alpha = 0;
		// surface.xml: <girlfriend scroll="1"> (Psych pone 0,95 a los del hueco de la GF): Pico y los fantasmas, a 1
		for (c in [pico, tankmanGhost, steveGhost, drummer]) if (c != null) c.scrollFactor.set(1, 1);

		// orden del mod: [capa de fantasmas][sombra de Pico] Pico, y los fantasmas (en su capa) detras
		var afterGf:Int = members.indexOf(gfGroup) + 1;
		for (c in [pico, tankmanGhost, steveGhost, drummer]) if (c != null) remove(c, true);
		var order:Array<FlxBasic> = [];
		if (buffersOn) order.push(ghostBuffer.sprite);
		if (pico != null)
		{
			order.push(makeShadow(pico, 1080, 110, 0, 0, 0, 490, 1.0));
			order.push(pico);
		}
		for (c in [tankmanGhost, steveGhost, drummer]) if (c != null) order.push(c);
		for (i => obj in order) if (obj != null) insert(afterGf + i, obj);

		// Steve, delante a la izquierda de Tankman y detras de el
		if (steve != null)
		{
			remove(steve, true);
			steve.setPosition(dad.x - dad.positionArray[0] - 400 + steve.positionArray[0], dad.y - dad.positionArray[1] - 100 + steve.positionArray[1]);
			insert(members.indexOf(dadGroup), steve);
		}
		var dadShadow:UprisingShadow = makeShadow(dad, 1274, 90, -30, 2, 10, -23, 1.0);
		if (dadShadow != null) insert(members.indexOf(dadGroup), dadShadow);

		// player_uprising detras de BF (bf.x + 110, bf.y - 70 en las cuentas del mod)
		playerChar = new Character(0, 0, 'the-uprising-player', true);
		playerChar.setPosition(boyfriend.x - boyfriend.positionArray[0] + 110 + playerChar.positionArray[0],
			boyfriend.y - boyfriend.positionArray[1] - 70 + playerChar.positionArray[1]);
		playerChar.alpha = 0;
		insert(members.indexOf(boyfriendGroup), playerChar);
		var bfShadow:UprisingShadow = makeShadow(boyfriend, 1274, 90, 30, 0, 90, 552, 1.05);
		if (bfShadow != null) insert(members.indexOf(boyfriendGroup), bfShadow);

		// surface.xml: la mascara del suelo, delante de todos
		var mask:FlxSprite = stageSprite(PATH + 'ground_mask', -2483, 913);
		sprites.set('groundMask', mask);
		add(mask);

		// rotulos (se anaden en su paso)
		titleCard = stageSprite(PATH + 'text_appear2', 247, 300, 0.55, 0.8, 0.8, null, 0.5);
		titleCard.updateHitbox();
		titleCard.setPosition(247, 300);
		picoLabel = stageSprite(PATH + 'text_appear', -90, 230, 1.5, 0.65, 0.65, null, 0.75);
		picoLabel.updateHitbox();
		picoLabel.setPosition(-90, 230);
		picoLabel.color = 0xFFAAAAAA;

		if (buffersOn)
		{
			// el fondo, en su capa con calor, detras del suelo; los fantasmas, en la suya con agua
			for (tag in ['sunUnderlay', 'sun', 'mountain', 'city', 'grass']) sprite(tag).cameras = [bgBuffer.cam];
			titleCard.cameras = picoLabel.cameras = [bgBuffer.cam];
			insert(members.indexOf(sprite('ground')), bgBuffer.sprite);
			bgBuffer.sprite.shader = heat;
			if (heatSun != null) sprite('sunUnderlay').shader = sprite('sun').shader = heatSun;
			for (c in [tankmanGhost, steveGhost, drummer, steve]) if (c != null) c.cameras = [ghostBuffer.cam];
			ghostBuffer.sprite.shader = wave;
			insert(0, new UprisingBufferStep(this, true));
			add(new UprisingBufferStep(this, false));
			FlxG.signals.preDraw.remove(applyTilt);
			FlxG.signals.preDraw.add(syncBuffers);
			FlxG.signals.preDraw.add(applyTilt);
		}

		baseSteveX = steveGhost != null ? steveGhost.x : 0;
		baseSteveY = steveGhost != null ? steveGhost.y : 0;
		baseTankmanX = tankmanGhost != null ? tankmanGhost.x : 0;
		baseTankmanY = tankmanGhost != null ? tankmanGhost.y : 0;

		// la voz de Pico (Voices-pico del mod), aparte
		if (!backend.Curses.on('deaf')) picoVoice = FlxG.sound.load(Paths.voices(songName, 'Pico'));

		screenCoverer([false, 0xFF000000, 1, 4, 'linear', 'In', 'camHUD', 'front']);
		// postCreate: oscuro al empezar, bloom mas cerrado; el del HUD, fuera hasta el paso 240
		setVal('darken', 0.9);
		setVal('bloomThr', 0.65);
		setVal('bloomSize', 30);
		bloomQuality = 5;
		pushUniforms();
		refreshFilters();
		for (tag => spr in sprites) zoomWatch.set(tag, spr); // pruebas: escala en pantalla (dustin_perf.txt)
	}

	/** initializeShadow(sprite, cutOffY, 0.5, skewWidth, skewX, 0.08, 0.04, 0.1, 10, frameOffset + (dx, dy), skew.y). */
	function makeShadow(char:Character, cutOffY:Float, skewWidth:Float, skewX:Float, skewY:Float, dx:Float, dy:Float,
			modScale:Float):UprisingShadow
	{
		if (char == null) return null;
		var shader:ErrorHandledRuntimeShader = makeShader('dustin-shadowProcess', ['waveSpeed' => 0.1, 'waveCount' => 10.0, 'time' => 0.0]);
		if (shader == null) return null;
		shader.setFloatArray('waveStrength', [0.08, 0.04]);
		shader.setBool('boldSkewWidth', true); // Options.gameplayShaders
		shader.setFloat('boldPasses', Math.floor(skewWidth / 8 + 0.5));
		var shadow:UprisingShadow = new UprisingShadow(char, shader, cutOffY, 0.5, skewWidth, skewX, skewY, dx, dy, modScale);
		shadows.push(shadow);
		return shadow;
	}

	/** preDraw, antes de applyTilt: las camaras de las capas copian a camGame. */
	function syncBuffers()
	{
		if (!buffersOn) return;
		bgBuffer.sync();
		ghostBuffer.sync();
		// sin fantasmas a la vista, su capa no se dibuja
		var ghosts:Bool = false;
		for (c in [tankmanGhost, steveGhost, drummer, steve]) if (c != null && c.visible && c.alpha > 0.001) ghosts = true;
		ghostBuffer.enabled = ghosts && camGame.visible;
		bgBuffer.enabled = camGame.visible;
	}

	/** Los dos FlxBasic del estado (el primero y el ultimo): abren y cierran el dibujo de las capas. */
	public function bufferStep(start:Bool)
	{
		for (buffer in [bgBuffer, ghostBuffer])
			if (start) buffer.begin();
			else buffer.end();
	}

	function pushUniforms()
	{
		if (darken != null) darken.setFloat('strength', val('darken'));
		if (bloomNew != null)
		{
			bloomNew.setFloat('threshold', val('bloomThr'));
			bloomNew.setFloat('size', val('bloomSize'));
			bloomNew.setFloat('brightness', val('bloomBright'));
			bloomNew.setInt('quality', bloomQuality);
		}
		for (s in [heat, heatSun, wave]) if (s != null) s.setFloat('time', time);
		for (shadow in shadows) shadow.time = time;
	}

	// ------------------------------------------------------------------ la voz de Pico
	override function startSong()
	{
		super.startSong();
		syncVoice(true);
	}

	function syncVoice(force:Bool = false)
	{
		if (picoVoice == null || play.startingSong || FlxG.sound.music == null) return;
		var t:Float = FlxG.sound.music.time;
		if (!FlxG.sound.music.playing || t >= picoVoice.length)
		{
			if (picoVoice.playing) picoVoice.pause();
			return;
		}
		#if FLX_PITCH picoVoice.pitch = play.playbackRate; #end
		if (!picoVoice.playing)
		{
			picoVoice.time = t;
			picoVoice.play();
		}
		else if (force || Math.abs(picoVoice.time - t) > 40) picoVoice.time = t;
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (picoVoice != null) picoVoice.pause();
	}

	override function closeSubState()
	{
		super.closeSubState();
		if (!play.isDead) syncVoice(true);
	}

	// ------------------------------------------------------------------ notas
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		// onPlayerHit: player_uprising repite la direccion si se ve
		if (playerChar != null && playerChar.alpha != 0)
		{
			playerChar.playAnim('sing' + DIRS[note.noteData % 4], true);
			playerLastHit = Conductor.songPosition;
		}
	}

	/** player_uprising no esta en ninguna strumline: baila a su ritmo como los personajes de Codename. */
	override function beatHit()
	{
		super.beatHit();
		if (playerChar != null && playerChar.alpha != 0 && playerChar.danceEveryNumBeats > 0
			&& curBeat % playerChar.danceEveryNumBeats == 0 && !playerChar.getAnimationName().startsWith('sing'))
			playerChar.dance();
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

	inline function fade(c:FlxSprite, to:Float, seconds:Float)
	{
		if (c == null) return;
		FlxTween.cancelTweensOf(c, ['alpha']);
		FlxTween.tween(c, {alpha: to}, seconds, {ease: FlxEase.quadInOut});
	}

	function setFloat(radius:Float, speed:Float)
	{
		targetRadius = radius;
		targetSpeed = speed;
	}

	function runStep(step:Int)
	{
		switch (step)
		{
			case 40:
				titleCard.y += 370;
				insert(members.indexOf(sprite('grass')), titleCard);
				FlxTween.tween(titleCard, {y: titleCard.y - 370}, 5, {ease: FlxEase.cubeOut});
				FlxTween.color(titleCard, 3, 0xFF000000, 0xFFFFFFFF, {ease: FlxEase.quadOut});
			case 110:
				FlxTween.tween(titleCard, {y: titleCard.y - 40, alpha: 0}, 7, {ease: FlxEase.cubeIn});
			case 240:
				remove(titleCard, true);
				hudBloomOn = true;
			case 256:
				// fakeIconP2 de song_ui.hx: solo el icono de Tankman (igual que el normal)
			case 400:
				for (c in [tankmanGhost, steveGhost, drummer]) fade(c, 0.9, 1);
				tweenVal('darken', val('darken'), 0, 0, FlxEase.quadInOut, null, 1);
				tweenVal('bloomThr', 0.105, 0.7, 0, FlxEase.quadOut, null, 1); // desde el umbral del oscurecido (su script)
				tweenVal('bloomSize', val('bloomSize'), 60, 0, FlxEase.quadOut, null, 1);
			case 416:
				setVal('darken', 0);
				bloomQuality = 3;
				setVal('bloomSize', 60);
				setVal('bloomBright', 2);
				setVal('bloomThr', 0.7);
			case 696:
				fade(steve, 0.9, 3);
			case 824:
				fade(playerChar, 0.4, 1);
			case 960:
				fade(steve, 0, 5);
				fade(playerChar, 0, 1);
			case 1088:
				setFloat(70, 3);
			case 1122:
				fade(steve, 0.5, 0.5);
			case 1152:
				fade(steve, 0, 1);
			case 1184:
				fade(playerChar, 0.4, 0.5);
			case 1260:
				fade(playerChar, 0, 0.5);
			// PICO APPEARS
			case 1322:
				fade(drummer, 0, 0.5);
			case 1336:
				if (pico != null) pico.alpha = 1;
				focusIcons(true);
			case 1344:
				setFloat(20, 2);
				resetFloatPosition();
				picoLabel.y += 200;
				picoLabel.alpha = 0;
				insert(members.indexOf(sprite('grass')), picoLabel);
				FlxTween.tween(picoLabel, {y: picoLabel.y - 200, alpha: 1}, 3, {ease: FlxEase.quintOut});
			case 1400:
				FlxTween.tween(picoLabel, {y: picoLabel.y - 40, alpha: 0}, 3, {ease: FlxEase.cubeIn});
			case 1500:
				remove(picoLabel, true);
			case 1536 | 1696 | 2368 | 3136:
				focusIcons(false); // forceFocus(0): Tankman delante
				if (step == 2368)
				{
					setVal('darken', 0.9);
					setVal('bloomThr', 0.675);
					setVal('bloomSize', 30);
					bloomQuality = 5;
				}
			case 1600:
				if (drummer != null)
				{
					remove(drummer, true);
					insert(members.indexOf(sprite('ground')), drummer);
					fade(drummer, 0.75, 3);
					var targetY:Float = drummer.y - 300;
					FlxTween.tween(drummer, {y: targetY}, 3, {ease: FlxEase.quadInOut, onComplete: function(_) drummerMotion = true});
					drummerBaseX = drummer.x;
					drummerBaseY = targetY;
				}
				fade(playerChar, 0.6, 1);
			case 1664:
				setFloat(90, 4);
				focusIcons(true);
			case 1728:
				setFloat(20, 2);
			case 1824:
				fade(playerChar, 0, 1);
			case 1920:
				fade(playerChar, 0.6, 0.5);
			case 1970:
				setFloat(140, 5);
			case 2106:
				fade(steve, 0.9, 2);
			case 2110:
				fade(playerChar, 0, 1);
			case 2232:
				fade(steve, 0, 1);
			case 2240:
				setFloat(20, 2);
				focusIcons(true);
			case 2356:
				for (c in [drummer, steveGhost, tankmanGhost]) fade(c, 0, 0.7);
			case 2432:
				fade(steveGhost, 0.9, 0.7);
			case 2624:
				fade(drummer, 0.75, 0.7);
				setVal('darken', 0);
				bloomQuality = 3;
				setVal('bloomSize', 60);
				setVal('bloomBright', 2);
				setVal('bloomThr', 0.7);
			case 2880:
				fade(tankmanGhost, 0.9, 0.7);
				focusIcons(true);
			case 3000:
				setFloat(180, 5);
			case 3002:
				fade(playerChar, 0.6, 0.5);
			case 3116:
				setFloat(80, 3);
			case 3138:
				setFloat(180, 3);
			case 3247:
				fade(playerChar, 0, 1);
			case 3248:
				setFloat(20, 2);
				for (c in [drummer, steveGhost, tankmanGhost]) fade(c, 0, 4);
			case 3264:
				setVal('darken', 0.95);
				setVal('bloomThr', 0.45);
				setVal('bloomSize', 30);
				bloomQuality = 5;
			case 3312:
				fade(steve, 0.7, 1);
			case 3392:
				fade(steve, 0, 1);
		}
	}

	/** resetFloatPosition: los dos fantasmas vuelven a su sitio en 2 s y despues siguen flotando. */
	function resetFloatPosition()
	{
		if (isResetting || steveGhost == null || tankmanGhost == null) return;
		isResetting = true;
		canFloat = false;
		FlxTween.tween(steveGhost, {x: baseSteveX, y: baseSteveY}, 2, {ease: FlxEase.quadInOut, onComplete: function(_)
		{
			isResetting = false;
			canFloat = true;
		}});
		FlxTween.tween(tankmanGhost, {x: baseTankmanX, y: baseTankmanY}, 2, {ease: FlxEase.quadInOut});
	}

	/**
	 * song_ui.hx: desde el paso 1336 los iconos de Tankman y Pico van juntos. `follow`: delante el de la linea que enfoca
	 * la camara (defaultFocus; con la camara en BF, el ultimo de la lista: Pico); si no, Tankman (forceFocus(0)).
	 */
	function focusIcons(follow:Bool)
	{
		if (hud == null || pico == null) return;
		if (picoIcons == null)
		{
			// el orden del mod: icons = [strumline 0 (Tankman), strumline 2 (Pico)]; sin linea conocida (BF) va delante el ultimo
			picoIcons = new UprisingIcons(hud.iconP2, [dad.healthIcon, pico.healthIcon], [0, 2], hud);
			hud.iconGroup = picoIcons;
		}
		picoIcons.forced = !follow;
		picoIcons.refocus(); // que vuelva a mirar a quien enfoca la camara
	}

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;

		if (drummerMotion && drummer != null)
		{
			drummerPhase += elapsed * 1.5;
			drummer.x = drummerBaseX + Math.sin(drummerPhase) * 80;
			drummer.y = drummerBaseY + Math.sin(drummerPhase * 1.5) * 40;
		}

		var k:Float = elapsed * 3;
		floatRadius = FlxMath.lerp(floatRadius, targetRadius, k);
		floatSpeed = FlxMath.lerp(floatSpeed, targetSpeed, k);
		var speedMod:Float = 1 + Math.sin(time * 0.5) * 0.3;
		floatPhase += floatSpeed * elapsed * speedMod;
		if (canFloat && steveGhost != null && tankmanGhost != null)
		{
			steveGhost.x = baseSteveX + Math.sin(floatPhase) * floatRadius;
			steveGhost.y = baseSteveY + Math.sin(floatPhase * 2) * (floatRadius / 2);
			tankmanGhost.x = baseTankmanX - Math.sin(time * 2) * 20;
			tankmanGhost.y = baseTankmanY + Math.sin(time * 4) * 10;
		}

		// player_uprising no esta en ninguna strumline: vuelve a su pose tras cantar (holdTime 4 pasos)
		if (playerChar != null && playerChar.getAnimationName().startsWith('sing')
			&& Conductor.songPosition > playerLastHit + Conductor.stepCrochet * 4)
			playerChar.dance();

		if (!play.paused && !play.endingSong) syncVoice();
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		// postUpdate de song_ui.hx: el icono de Pico pone su fotograma de perder solo cuando va detras
		if (picoIcons != null && picoIcons.icons.length > 0)
		{
			var icon:FlxSprite = picoIcons.icons[1]; // el de Pico (icons[1] en el mod)
			if (icon.animation.curAnim != null)
				icon.animation.curAnim.curFrame = Std.int(Math.min(icon.scale.x < 0.85 ? 1 : 0, icon.animation.curAnim.numFrames - 1));
		}
		pushUniforms();
	}

	/** Pruebas: cuantas veces se ha dibujado cada capa (se anade a la linea de dustin_perf.txt). */
	override function logPerf()
	{
		var before:Int = perfLog != null ? perfLog.length : 0;
		super.logPerf();
		if (perfLog == null || perfLog.length == before || !buffersOn) return;
		perfLog[perfLog.length - 1] += ' capas fondo=${bgBuffer.renders} fantasmas=${ghostBuffer.renders}';
		bgBuffer.renders = ghostBuffer.renders = 0;
		try sys.io.File.saveContent('dustin_perf.txt', perfLog.join('\n')) catch (e:Dynamic) {}
	}

	override function destroy()
	{
		FlxG.signals.preDraw.remove(syncBuffers);
		if (bgBuffer != null) bgBuffer.destroy();
		if (ghostBuffer != null) ghostBuffer.destroy();
		bgBuffer = ghostBuffer = null;
		if (picoVoice != null)
		{
			picoVoice.stop();
			picoVoice.destroy();
		}
		picoVoice = null;
		super.destroy();
	}
}

/**
 * Los iconos de song_ui.hx: [Tankman, Pico]. `forced` = forceFocus(0): Tankman delante aunque la camara este en otro
 * (en el mod, con la camara en BF y sin forzar, delante va el ultimo de la lista: Pico).
 */
class UprisingIcons extends DustinIconGroup
{
	public var forced:Bool = false;

	override public function focus(target:Int, waitTime:Float)
		super.focus(forced ? 0 : target, waitTime);

	/** Que vuelva a mirar a quien enfoca la camara (o a Tankman si esta forzado). */
	public function refocus()
		lastTarget = -2;
}

/** Abre (el primero del estado) o cierra (el ultimo) el dibujo de las capas de UprisingStage. */
class UprisingBufferStep extends FlxBasic
{
	var stage:UprisingStage;
	var start:Bool;

	public function new(stage:UprisingStage, start:Bool)
	{
		super();
		this.stage = stage;
		this.start = start;
	}

	override function draw()
		stage.bufferStep(start);
}

/**
 * createSpriteBuffer del mod: una camara (debajo de todas, invisible salvo mientras el estado se dibuja) que copia a
 * camGame; lo que se dibuja en ella va a una textura de la grafica del tamano de la pantalla (BitmapData.draw con
 * OpenGL), y esa textura se pinta en camGame como un sprite de pantalla completa (con su shader).
 */
@:access(flixel.FlxCamera)
class UprisingBuffer
{
	public var cam:FlxCamera;
	public var sprite:DustinZoomSprite;
	public var source:FlxCamera;
	/** Si se dibuja este fotograma (sin nada a la vista no hace falta). */
	public var enabled:Bool = true;
	/** Pruebas: veces que se ha dibujado. */
	public var renders:Int = 0;

	var bitmap:BitmapData;
	var graphic:FlxGraphic;
	var bw:Int = 0;
	var bh:Int = 0;

	public function new(source:FlxCamera)
	{
		this.source = source;
		cam = new FlxCamera();
		cam.bgColor = FlxColor.TRANSPARENT;
		cam.visible = false;
		// debajo de todas: la lista de camaras sigue acabando en camOther (los menus se ponen en la ultima)
		FlxG.game.addChildAt(cam.flashSprite, FlxG.game.getChildIndex(source.flashSprite));
		FlxG.cameras.list.insert(0, cam);
		for (i in 0...FlxG.cameras.list.length) FlxG.cameras.list[i].ID = i;
		sprite = new DustinZoomSprite();
		sprite.zoomFactor = 0; // tapa la pantalla con cualquier zoom de camGame
		sprite.scrollFactor.set();
		sprite.cameras = [source];
		sprite.antialiasing = true;
		sprite.visible = false; // hasta que tenga imagen
	}

	public function sync()
	{
		cam.scroll.copyFrom(source.scroll);
		if (cam.zoom != source.zoom) cam.zoom = source.zoom;
		if (cam.angle != source.angle) cam.angle = source.angle;
	}

	/** preDrawSpriteBuffer: la camara recoge lo que se dibuje en ella. */
	public function begin()
	{
		if (!enabled)
		{
			sprite.visible = false;
			return;
		}
		cam.visible = true;
		cam.clearDrawStack();
		cam.canvas.graphics.clear();
	}

	/** postDrawSpriteBuffer: a la textura, y la camara vuelve a no verse. */
	public function end()
	{
		if (!cam.visible) return;
		cam.render();
		var rect = cam._scrollRect.scrollRect;
		var w:Int = Std.int(Math.max(1, Math.ceil(rect.width)));
		var h:Int = Std.int(Math.max(1, Math.ceil(rect.height)));
		if (bitmap == null || w != bw || h != bh) resize(w, h);
		if (bitmap != null)
		{
			bitmap.fillRect(bitmap.rect, 0);
			bitmap.draw(cam._scrollRect, null, null, null, null, true);
			renders++;
		}
		cam.visible = false; // despues de dibujarla: FlxG.cameras.render() ya no la vuelve a pintar
		if (bitmap == null) return;
		sprite.visible = true;
		sprite.angle = -source.angle; // camGame gira el sprite y la capa ya venia girada
	}

	function resize(w:Int, h:Int)
	{
		disposeBitmap();
		var context = FlxG.stage.context3D;
		if (context == null) return;
		bitmap = BitmapData.fromTexture(context.createRectangleTexture(w, h, Context3DTextureFormat.BGRA, true));
		bitmap.draw(new Shape()); // crea su framebuffer: desde ahora fillRect la limpia en la grafica
		bitmap.fillRect(bitmap.rect, 0);
		graphic = FlxGraphic.fromBitmapData(bitmap, false, null, false);
		graphic.persist = true;
		graphic.destroyOnNoUse = false;
		sprite.loadGraphic(graphic);
		sprite.setGraphicSize(FlxG.width, FlxG.height);
		sprite.updateHitbox();
		sprite.setPosition(0, 0);
		bw = w;
		bh = h;
	}

	function disposeBitmap()
	{
		if (graphic != null)
		{
			sprite.frames = null;
			graphic.destroy(); // no esta en la cache de flixel; libera tambien la textura
		}
		else if (bitmap != null) bitmap.dispose();
		graphic = null;
		bitmap = null;
	}

	public function destroy()
	{
		disposeBitmap();
		if (cam != null && FlxG.cameras.list.contains(cam)) FlxG.cameras.remove(cam);
		cam = null;
	}
}

/**
 * La sombra de initializeShadow (surface.hx): el fotograma del personaje volteado y aplastado a `squash` de alto,
 * inclinado `skewX` grados (y `skewY`) y movido (dx, dy) antes de la escala, como un cuadrilatero con el shader
 * shadowProcess (recorta lo que queda por encima de `cutOffY`, ondula y engorda los bordes) en MULTIPLY con el color
 * de sombra (0.662, 0.474, 0.48). Se dibuja justo antes del personaje (va delante de el en la lista). Las texturas de
 * aqui estan reducidas: las medidas del mod (px de su textura) se pasan a las de esta con `modScale / escala`.
 */
@:access(flixel.FlxCamera)
@:access(flixel.FlxSprite)
class UprisingShadow extends FlxBasic
{
	public var target:Character;
	public var time:Float = 0;

	var shader:ErrorHandledRuntimeShader;
	var cutOffY:Float;
	var squash:Float;
	var skewWidth:Float;
	var skewX:Float;
	var skewY:Float;
	var dx:Float;
	var dy:Float;
	var modScale:Float;

	var verts:Vector<Float>;
	var indices:Vector<Int>;
	var uvs:Vector<Float>;
	var transform:ColorTransform;
	var m:FlxMatrix;
	var skewM:FlxMatrix;
	var point:FlxPoint;
	var bounds:FlxRect;

	public function new(target:Character, shader:ErrorHandledRuntimeShader, cutOffY:Float, squash:Float, skewWidth:Float, skewX:Float,
			skewY:Float, dx:Float, dy:Float, modScale:Float)
	{
		super();
		this.target = target;
		this.shader = shader;
		this.cutOffY = cutOffY;
		this.squash = squash;
		this.skewWidth = skewWidth;
		this.skewX = skewX;
		this.skewY = skewY;
		this.dx = dx;
		this.dy = dy;
		this.modScale = modScale;
		verts = new Vector<Float>(8);
		indices = Vector.ofArray([0, 1, 2, 2, 3, 0]);
		uvs = Vector.ofArray([0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0]);
		transform = new ColorTransform(0, 0, 0, 1, 0.662 * 255, 0.474 * 255, 0.48 * 255, 0);
		m = new FlxMatrix();
		skewM = new FlxMatrix();
		point = FlxPoint.get();
		bounds = FlxRect.get();
	}

	override function draw()
	{
		var spr:Character = target;
		if (shader == null || spr == null || !spr.exists || !spr.visible || spr.alpha < 0.001 || spr.graphic == null) return;
		var frame:FlxFrame = spr.frame;
		if (frame == null || spr.scale.x == 0 || spr.scale.y == 0) return;
		transform.alphaMultiplier = spr.alpha;

		// pixeles de la textura del mod -> de esta (reducida)
		var f:Float = modScale / Math.abs(spr.scale.x);
		var angle:Int = cast frame.angle;
		var fw:Float = (angle == 90 || angle == -90) ? frame.frame.height : frame.frame.width;
		var fh:Float = (angle == 90 || angle == -90) ? frame.frame.width : frame.frame.height;
		shader.setInt('frameAngle', angle);
		shader.setFloatArray('frameUV', [frame.uv.x, frame.uv.y, frame.uv.width, frame.uv.height]);
		shader.setFloatArray('frameSize', [fw, fh]);
		shader.setFloat('skewWidth', skewWidth * f);
		shader.setFloat('time', time);

		var sx:Float = spr.scale.x;
		var sy:Float = -squash * spr.scale.y;
		// frameOffset de Codename (antes de la escala): el de la animacion (offset de Psych / escala) mas el de la sombra
		var fox:Float = spr.offset.x / spr.scale.x + dx * f;
		var foy:Float = spr.offset.y / spr.scale.y + dy * f;
		var flipX:Bool = spr.checkFlipX() != frame.flipX;
		var flipY:Bool = spr.checkFlipY() != frame.flipY;

		// y del mundo de lo alto de la sombra (los pies, ya volteados) y lo que hay que recortar hasta el suelo
		var y:Float = frame.offset.y;
		if (flipY) y = -y + frame.sourceSize.y - fh;
		y = (y - foy - spr.origin.y + fh) * sy + spr.y + spr.origin.y;
		shader.setFloat('cutOffY', Math.max((cutOffY - y) / fh / Math.abs(sy), 0));

		var margin:Float = (skewWidth * 0.5 + (y - cutOffY)) * f;
		var left:Float = -fw * 0.04 - margin; // waveStrength 0.08 / 2
		var right:Float = fw * 1.04 + margin;
		var top:Float = -fh * 0.02; // 0.04 / 2
		var bottom:Float = fh * 1.02;

		for (camera in spr.cameras)
		{
			if (camera == null || !camera.visible || !camera.exists) continue;
			m.identity();
			m.translate(frame.offset.x, frame.offset.y);
			if (flipX)
			{
				m.scale(-1, 1);
				m.tx += frame.sourceSize.x;
			}
			if (flipY)
			{
				m.scale(1, -1);
				m.ty += frame.sourceSize.y;
			}
			m.translate(-spr.origin.x - fox, -spr.origin.y - foy);
			m.scale(sx, sy);
			if (spr.angle != 0) m.rotate(spr.angle * Math.PI / 180);
			if (skewX != 0 || skewY != 0)
			{
				skewM.setTo(1, Math.tan(skewY * Math.PI / 180), Math.tan(skewX * Math.PI / 180), 1, 0, 0);
				m.concat(skewM);
			}
			spr.getScreenPosition(point, camera);
			m.translate(point.x + spr.origin.x, point.y + spr.origin.y);

			setVert(0, left, top);
			setVert(1, right, top);
			setVert(2, right, bottom);
			setVert(3, left, bottom);
			var item = camera.startTrianglesBatch(spr.graphic, spr.antialiasing, false, BlendMode.MULTIPLY, true, shader); // sin colores por vertice: el color va en el ColorTransform
			item.blend = BlendMode.MULTIPLY; // flixel 5.6.1 no lo guarda en los triangulos: sin esto la sombra se pintaba encima, morada
			item.addTriangles(verts, indices, uvs, null, null, bounds.set(-camera.width * 2, -camera.height * 2, camera.width * 4, camera.height * 4),
				transform);
		}
	}

	inline function setVert(i:Int, x:Float, y:Float)
	{
		verts[i * 2] = m.a * x + m.c * y + m.tx;
		verts[i * 2 + 1] = m.b * x + m.d * y + m.ty;
	}

	override function destroy()
	{
		point.put();
		bounds.put();
		target = null;
		super.destroy();
	}
}
