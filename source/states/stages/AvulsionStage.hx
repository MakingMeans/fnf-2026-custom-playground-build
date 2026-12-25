package states.stages;

import flixel.sound.FlxSound;
import openfl.display.BlendMode;
import objects.Character;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Avulsion (Friday Night Dustin'), escenario "lab" (data/stages/lab.xml + lab.hx, songs/avulsion/scripts/song_events.hx
 * y data/scripts/dropshadow-effect.hx del mod; 17/12/2026). Sans (strumline 0) contra BF (1) en el laboratorio, delante
 * del extractor de DT. Papyrus (strumline 2, sin notas) es un atlas de Animate que canta la letra (141-190 s) en su
 * propia camara (camPaps), encima del HUD; su voz (Voices-Papyrus) suena aparte, sincronizada con la cancion.
 *
 * Camaras: camGame (todo el laboratorio y los personajes), videoCam, camHUD, camPaps (copia el scroll y el zoom de
 * camGame) y camHUD2. Shaders, solo los que cambian algo en cada momento (`applyFilters`): camGame contraste,
 * saturacion y vineta de los eventos, polvo (lab_dust), ruido (static), ruido 2 (static2), warp, aberracion y bloom al
 * final (el mod lo pasa al final); camHUD bloom/contraste/saturacion; camPaps bloom (hasta el paso 1812), los dos
 * ruidos y su vineta (coloredVignette_clip). En los sprites: sombra roja (DropShadow) en Sans y BF, bloom en las luces
 * del suelo y avulsion_dark en Papyrus.
 *
 * Mecanica (siempre, como el mod con "mechanics"): pasos 2109-2238 (191,7-202,4 s), la vida empieza llena y baja
 * 0,3-0,66 por segundo; Esquivar (ESPACIO) sube 0,053 cada pulsacion. Con el bot se pulsa sola (10 por segundo).
 *
 * Como en el mod: el segundo `case 848` de song_events.hx no se ejecuta nunca (solo baja el ruido); el `charColor` de
 * las sombras no llega a ponerse (error de su script) y `baseAngle` de flash_red tampoco (solo tiembla); lowerGLOW y
 * g_OVER2 siempre a alfa 0 (no se traen); lock24FPS no mueve a Papyrus (su animacion de atlas no cambia de nombre).
 */
@:access(states.PlayState)
class AvulsionStage extends DustinStage
{
	static inline final PATH:String = 'avulsion/lab/';
	/** Hueco de la GF del escenario (gf de lab.xml): donde esta Papyrus. */
	static inline final PAPS_X:Float = 1780;
	static inline final PAPS_Y:Float = 1100;
	/** papyrus_lyrics.xml: x/y del personaje (globalOffset), escala y offset de su animacion (Codename lo aplica antes de la escala). */
	static inline final PAPS_SCALE:Float = 2.2;
	/** Punto de camara de Papyrus hasta medirlo (el de Codename sin su punto medio: hueco + (150, -100) + x/y del XML + camx/camy + camxoffset/camyoffset). */
	static inline final PAPS_CAM_X:Float = PAPS_X + 150 + 410 - 300 + 7;
	static inline final PAPS_CAM_Y:Float = PAPS_Y - 100 + 350 + 40 + 60;
	/** song_events.hx: lo que sube la vida cada ESPACIO y las pulsaciones por segundo del bot. */
	static inline final GAIN:Float = 0.053;
	static inline final BOT_PRESSES:Float = 10;
	/** El paso donde empieza lo de ESPACIO (CNE Camera Movement [2], 2108,3): desde aqui hasta el final la camara es de BF. */
	static inline final SPAM_FROM:Int = 2109;

	var camPaps:FlxCamera;
	var papyrus:FlxAnimate;
	var papsVoice:FlxSound;
	var papsShift:FlxPoint;
	/**
	 * Centro de Papyrus en el mundo, el de su primer fotograma (21/12/2026, revision del usuario: en el mod sale centrado y aqui
	 * se quedaba a la derecha con el brazo cortado; la formula de arriba no tenia su punto medio). Se mide al dibujarlo la
	 * primera vez (flxanimate deja los limites en width/height/relativeX/Y, en coordenadas de pantalla).
	 */
	var papsCenter:FlxPoint;
	var papsDraws:Int = 0;
	var papsShiftTweens:Array<FlxTween>;

	// escenario
	var sprites:Map<String, FlxSprite>;
	var eyeGlows:Array<FlxSprite>;
	var redOverlay:FlxSprite;
	var flickerSprite:FlxSprite;
	var flickerTime:Float;

	// shaders
	var dust:ErrorHandledRuntimeShader;
	var oldstatic:ErrorHandledRuntimeShader;
	var static2:ErrorHandledRuntimeShader;
	var warp:ErrorHandledRuntimeShader;
	var chromWarp:ErrorHandledRuntimeShader;
	var lightBloom:ErrorHandledRuntimeShader;
	var papsDark:ErrorHandledRuntimeShader;
	var papsVignette:ErrorHandledRuntimeShader;
	var shadowDad:ErrorHandledRuntimeShader;
	var shadowBf:ErrorHandledRuntimeShader;
	var papsBloom:Bool;
	var shadersOn:Bool;

	// tiempo y mecanicas
	var lastStep:Int;
	var lightTimer:Float;
	var totalTimer:Float;
	var coolTimer:Float;
	var eyeIntensity:Float;
	var updateDTLights:Bool;
	var arrowSine:Bool;
	var strumBase:Array<Array<Float>>;
	var drainHealth:Bool;
	var drainAmount:Float;
	var botMash:Float;
	/** El ghost tapping de las opciones (desde el paso 2084 se fuerza, como el `player.ghostTapping = true` del mod). */
	var oldGhost:Bool = false;
	var ghostForced:Bool = false;

	override function create()
	{
		super.create();
		oldGhost = ClientPrefs.data.ghostTapping;
		playerLine = 1; // BF
		opponentLine = 0; // Sans
		autoTitleCard = false; // lab.hx: sale en el paso 64
		lastStep = -1;
		replaySteps = true;
		lightTimer = coolTimer = flickerTime = eyeIntensity = botMash = 0;
		totalTimer = FlxG.random.float(100, 1000);
		updateDTLights = true;
		arrowSine = drainHealth = false;
		drainAmount = 0.3;
		papsBloom = true;
		papsShift = FlxPoint.get();
		papsShiftTweens = [];
		vals = ['dust' => 0.0, 'static' => 1.3, 'static2' => 1.0, 'warp' => 0.0, 'chrom' => 0.0];

		// lab.xml, lo que va detras de los personajes (lowerGLOW y g_OVER2 no: lab.hx los deja siempre a alfa 0)
		sprites = new Map();
		addSprite('room', 'tl_room', 47, 202).alpha = 0;
		var monitor:FlxSprite = addSprite('bg_monitor', 'bg_monitor', 750, 1330, 1, 1, 1, [['idle', 'Monitor', 24, true]]);
		monitor.alpha = 0;
		addSprite('floorLights', 'tl_floor_back', 818.368942443616, 1746.80314456824).alpha = 0;
		addSprite('dt', 'dtextractor', 1203.88767051662, 269.000960915675, 0.955295743904628);
		addSprite('dtLights', 'dtextractorlights', 1238.72268135349, 352.157611356373, 0.955967235803258);
		var eyes:FlxSprite = addSprite('dtEyes', 'dtextractoreyes', 1769.47811152272, 950.594069492881, 1.01094279328813);
		// onDraw de dtEyes: dos copias rojas en ADD (alfa * eyeItensity y la mitad) encima de los ojos
		eyeGlows = [];
		for (i in 0...2)
		{
			var glow:FlxSprite = stageSprite(PATH + 'dtextractoreyes', eyes.x, eyes.y, 1.01094279328813);
			glow.color = FlxColor.RED;
			glow.blend = BlendMode.ADD;
			glow.visible = false;
			eyeGlows.push(glow);
			add(glow);
		}
		addSprite('tiledFloor', 'tl_floor', 109.33352756941, 1747.33294763598);
		addSprite('wireBack', 'wireback', -598.659922304028, -119.416097136414, 1, 0.7, 0.7);
		var dtOver:FlxSprite = addSprite('dtOVER', 'dtover', 213.409433701039, 257.323873229714, 1.07578724514942);
		dtOver.scale.y = scaleFor(PATH + 'dtover', 1.08170520803407); // la imagen va reducida (x0,778): la escala Y tambien se compensa
		dtOver.alpha = 0;
		dtOver.blend = BlendMode.MULTIPLY;
	}

	function addSprite(tag:String, image:String, x:Float, y:Float, scale:Float = 1, scrollX:Float = 1, scrollY:Float = 1,
			?anims:Array<Array<Dynamic>>):FlxSprite
	{
		var spr:FlxSprite = stageSprite(PATH + image, x, y, scale, scrollX, scrollY, anims);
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
		// song_events.hx: camGame, camHUD, camPaps, camHUD2 (Papyrus encima del HUD)
		camPaps = new FlxCamera();
		camPaps.bgColor = FlxColor.TRANSPARENT;
		camPaps.visible = false;
		FlxG.cameras.remove(overlayCam, false);
		FlxG.cameras.remove(camOther, false);
		FlxG.cameras.add(camPaps, false);
		FlxG.cameras.add(overlayCam, false);
		FlxG.cameras.add(camOther, false);
	}

	override function buildStageShaders()
	{
		// lab.hx
		dust = makeShader('dustin-lab_dust', ['time' => 0.0, 'cameraZoom' => camGame.zoom, 'DEPTH' => 2.0, 'WIDTH' => 0.08, 'SPEED' => 0.5,
			'BRIGHT' => 0.0, 'dustFade' => 1670.0, 'dustRange' => 1800.0]);
		if (dust != null)
		{
			dust.setFloatArray('res', [FlxG.width, FlxG.height]);
			dust.setFloatArray('cameraPosition', [camGame.scroll.x, camGame.scroll.y]);
			dust.setInt('LAYERS', 10);
			dust.setInt('STARTING_LAYERS', 4);
			dust.setBool('flipY', true);
			dust.setBool('pixely', false);
		}
		oldstatic = makeShader('dustin-static', ['time' => 0.0, 'strength' => 1.3]);
		lightBloom = makeShader('dustin-bloom', ['size' => 0.0, 'brightness' => 5.0, 'directions' => 8.0]);
		if (lightBloom != null) lightBloom.setInt('quality', 10);
		// song_events.hx
		static2 = makeShader('dustin-static2', ['iTime' => 0.0, 'strengthMulti' => 1.0]);
		chromWarp = makeShader('dustin-chromaticWarp', ['distortion' => 0.0]);
		warp = makeShader('dustin-warp', ['distortion' => 0.0]);
		papsDark = makeShader('dustin-avulsion_dark', ['a' => 1.0]);
		if (papsDark != null) papsDark.setBool('darken', false);
		papsVignette = makeShader('dustin-coloredVignette_clip', ['strength' => 1.2, 'amount' => 1.2]);
		if (papsVignette != null) papsVignette.setFloatArray('color', [0, 0, 0]);
		shadersOn = dust != null;
	}

	/** dropshadow-effect.hx (setupShader de lab.hx): sombra roja de 14 px a 65 grados, umbral 0.15. */
	function makeShadow(char:Character, angle:Float, threshold:Float):ErrorHandledRuntimeShader
	{
		// distancia en pixeles de la textura (Sans y BF no estan reducidos)
		var s:ErrorHandledRuntimeShader = makeShader('dustin-DropShadow', ['ang' => angle * Math.PI / 180, 'dist' => 14.0,
			'str' => 1.0, 'thr' => threshold, 'AA_STAGES' => 2.0, 'zoom' => 0.75, 'angOffset' => 0.0, 'thr2' => 0.0, 'hue' => 0.0,
			'saturation' => 0.0, 'brightness' => 0.0, 'contrast' => 0.0]);
		if (s == null) return null;
		s.setFloatArray('dropColor', [1, 0, 0]);
		s.setFloatArray('charColor', [0, 0, 0, 0]);
		s.setBool('pixelPerfect', false);
		s.setBool('flipX', false);
		s.setBool('flipY', false);
		s.setBool('useMask', false);
		char.shader = s;
		return s;
	}

	/** updateFrameInfo de dropshadow-effect.hx: los bordes del fotograma en el atlas (uv) y su giro. */
	function updateShadowFrame(char:Character, s:ErrorHandledRuntimeShader)
	{
		if (s == null || char == null || char.frame == null) return;
		var uv = char.frame.uv;
		s.setFloatArray('uFrameBounds', [uv.x, uv.y, uv.width, uv.height]);
		var angle:Int = char.frame.angle;
		s.setFloat('angOffset', angle * Math.PI / 180);
	}

	override function createPost()
	{
		super.createPost();
		shadersOn = dust != null;

		// lab.xml, lo que va delante de los personajes
		var front:Array<FlxSprite> = [];
		front.push(addSprite('wireFront', 'wirefront', 419.911970623763, 238.862776734559, 1.1013128211149, 1.15, 1.15));
		front.push(addSprite('bg_light2', 'bg_light2', 0, 0));
		front.push(addSprite('bg_light3', 'bg_light3', 0, 0));
		sprite('bg_light2').alpha = sprite('bg_light3').alpha = 0;
		var gOver:FlxSprite = addSprite('g_OVER', 'g_over', 5.74509613215923e-08, 70.4751282286422);
		gOver.alpha = 0.25;
		gOver.blend = BlendMode.SUBTRACT;
		addSprite('bg_start', 'bg_start', 1222, 314).alpha = 1; // song_events.hx la enseña hasta el paso 64
		var drak:FlxSprite = addSprite('drakOVER', 'drakover', -909.37565647729, 537.7176183749, 1, 0.5, 0.9);
		drak.blend = BlendMode.MULTIPLY;

		// lab.hx: sin shaders, dtOVER va justo encima de BF
		if (!shadersOn)
		{
			var dtOver:FlxSprite = sprite('dtOVER');
			remove(dtOver, true);
			insert(members.indexOf(boyfriendGroup) + 1, dtOver);
		}

		// song_events.hx: el rojo de la mecanica, detras de Sans (en pantalla, sin zoom)
		redOverlay = solid();
		redOverlay.color = FlxColor.RED;
		redOverlay.alpha = 0;
		redOverlay.visible = false;
		insert(members.indexOf(dadGroup), redOverlay);

		// el velo negro del HUD (alfa 0.04); como el mod, solo parpadea (FlxFlicker cada 0,05 s) con antiFlash, que aqui es
		// tener los destellos apagados
		flickerSprite = screenVeil(FlxColor.BLACK, camHUD); // zoomFactor 0: toda la pantalla aunque el HUD se aleje (paso 1000)
		flickerSprite.alpha = 0.04;
		add(flickerSprite);

		// lab.hx: Sans y BF ocultos hasta el paso 64, con su sombra (sin shaders, en negro hasta el 64)
		dad.alpha = boyfriend.alpha = 0;
		shadowDad = makeShadow(dad, 65, 0.15);
		shadowBf = makeShadow(boyfriend, 123, 0.05);
		if (!shadersOn) dad.color = boyfriend.color = FlxColor.BLACK;
		if (lightBloom != null) sprite('floorLights').shader = lightBloom;

		// Papyrus (papyrus_lyrics.xml): atlas de Animate en camPaps; Codename lo dibuja en hueco + x/y - offset * escala
		papyrus = new FlxAnimate(PAPS_X + 410 - 500 * PAPS_SCALE, PAPS_Y + 350 - 300 * PAPS_SCALE);
		Paths.loadAnimateAtlas(papyrus, 'avulsion/papyrus_lyrics');
		papyrus.anim.addBySymbol('lyrics', 'singing', 24, false);
		papyrus.scale.set(PAPS_SCALE, PAPS_SCALE);
		papyrus.origin.set(0, 0);
		papyrus.antialiasing = ClientPrefs.data.antialiasing;
		papyrus.cameras = [camPaps];
		papyrus.alpha = 0;
		if (papsDark != null) papyrus.shader = papsDark;
		add(papyrus);
		// su primer fotograma, quieto y transparente, para medir su centro antes de que la camara vaya a el (paso 1548)
		papyrus.anim.play('lyrics', true);
		papyrus.anim.pause();

		// la voz de Papyrus (Voices_Papyrus del mod), aparte
		if (!backend.Curses.on('deaf')) papsVoice = FlxG.sound.load(Paths.voices(songName, 'Papyrus'));

		// posiciones de todas las flechas (normalStrumPoses)
		strumBase = [for (strum in allStrums()) [strum.x, strum.y]];

		// lab.hx: pantalla en negro hasta el primer "Screen Coverer" del chart
		screenCoverer([false, 0xFF000000, 1, 4, 'linear', 'In', 'camHUD', 'front']);
		applyFilters();
		for (tag => spr in sprites) zoomWatch.set(tag, spr); // pruebas: escala en pantalla (dustin_perf.txt)
	}

	function allStrums():Array<StrumNote>
		return play.opponentStrums.members.concat(play.playerStrums.members);

	// ------------------------------------------------------------------ la voz de Papyrus
	override function startSong()
	{
		super.startSong();
		syncVoice(true);
	}

	function syncVoice(force:Bool = false)
	{
		if (papsVoice == null || play.startingSong || FlxG.sound.music == null) return;
		var time:Float = FlxG.sound.music.time;
		if (!FlxG.sound.music.playing || time >= papsVoice.length)
		{
			if (papsVoice.playing) papsVoice.pause();
			return;
		}
		#if FLX_PITCH papsVoice.pitch = play.playbackRate; #end
		if (!papsVoice.playing)
		{
			papsVoice.time = time;
			papsVoice.play();
		}
		else if (force || Math.abs(papsVoice.time - time) > 40) papsVoice.time = time;
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (papsVoice != null) papsVoice.pause();
		if (ghostForced) ClientPrefs.data.ghostTapping = oldGhost; // la pausa y sus opciones ven la de verdad
	}

	override function closeSubState()
	{
		super.closeSubState();
		if (ghostForced) ClientPrefs.data.ghostTapping = true;
		if (!play.isDead) syncVoice(true);
		applyFilters();
	}

	/**
	 * El destello rojo del paso 2108 (CNE Camera Flash, -65536 en camGame) empezaba al 100 % y duraba 0,7 s: un fotograma de BF y
	 * del laboratorio enteros rojos. Ahora entra al 45 % y se va en 0,3 s (punto 6a de PLAN_CORRECCIONES_W1_W3.md, 21/12/2026).
	 */
	override function flashTweak(cam:FlxCamera, color:FlxColor, time:Float):{color:FlxColor, time:Float}
	{
		if (cam == camGame && lastStep >= SPAM_FROM - 3 && color.red > 200 && color.green < 40 && color.blue < 40)
			return {color: FlxColor.fromRGBFloat(color.redFloat, color.greenFloat, color.blueFloat, 0.45), time: Math.min(time, 0.3)};
		return {color: color, time: time};
	}

	// ------------------------------------------------------------------ camara de Papyrus
	override function targetPoint(line:Int):FlxPoint
	{
		// la mecanica de ESPACIO (CNE Camera Movement [2] del paso 2108): la camara enfocaba el punto de Papyrus, que ya no esta, y miraba
		// al suelo con BF recortado arriba a la izquierda. Se queda en BF: el punto de la linea 1, con sus desplazamientos (camx/camy de su
		// personaje: sin ellos la camara cae abajo a la derecha de BF) (21/12/2026)
		if (line == 2 && lastStep >= SPAM_FROM - 1)
			return super.targetPoint(1);
		if (line != 2) return super.targetPoint(line);
		// centrado en Papyrus, mas los eventos del mod (Change Character Offset: 100 mas arriba; Idle Cam Movement)
		if (papsCenter != null) return FlxPoint.get(papsCenter.x + papsShift.x, papsCenter.y + papsShift.y);
		return FlxPoint.get(PAPS_CAM_X + papsShift.x, PAPS_CAM_Y + papsShift.y);
	}

	override function characterOffset(p:Array<Dynamic>)
	{
		if (Std.int(CodenameStage.num(p[1])) != 2)
		{
			super.characterOffset(p);
			return;
		}
		var dx:Float = CodenameStage.num(p[2]);
		var dy:Float = CodenameStage.num(p[3]);
		if (p[0] != true)
		{
			papsShift.add(dx, dy);
			return;
		}
		for (t in papsShiftTweens) t.cancel();
		var time:Float = stepTime(p[4]);
		var ease = CodenameStage.easeOf(p[5], p[6]);
		papsShiftTweens = [
			FlxTween.num(papsShift.x, papsShift.x + dx, time, {ease: ease}, function(v:Float) papsShift.x = v),
			FlxTween.num(papsShift.y, papsShift.y + dy, time, {ease: ease}, function(v:Float) papsShift.y = v)
		];
	}

	// ------------------------------------------------------------------ shaders
	function pushUniforms()
	{
		if (dust != null)
		{
			dust.setFloat('time', totalTimer * 0.7);
			dust.setFloat('cameraZoom', camGame.zoom);
			dust.setFloatArray('cameraPosition', [camGame.scroll.x, camGame.scroll.y]);
			dust.setFloat('BRIGHT', val('dust'));
		}
		if (oldstatic != null)
		{
			oldstatic.setFloat('time', totalTimer);
			oldstatic.setFloat('strength', val('static'));
		}
		if (static2 != null)
		{
			static2.setFloat('iTime', totalTimer);
			static2.setFloat('strengthMulti', val('static2'));
		}
		if (warp != null) warp.setFloat('distortion', val('warp'));
		if (chromWarp != null) chromWarp.setFloat('distortion', val('chrom'));
		if (papsDark != null) papsDark.setFloat('a', papyrus.alpha);
		if (lightBloom != null)
		{
			lightBloom.setFloat('size', 0.5 * (3 + Math.sin(lightTimer * 0.25)));
			lightBloom.setFloat('brightness', 1 + 0.5 * (1 + Math.sin(lightTimer * 0.25)));
		}
		// lab.hx: la sombra crece con las luces del extractor
		var lights:Float = sprite('dtLights').alpha;
		if (shadowDad != null) shadowDad.setFloat('zoom', 0.75 * lights);
		if (shadowBf != null) shadowBf.setFloat('zoom', 0.25 + 0.5 * lights);
		updateShadowFrame(dad, shadowDad);
		updateShadowFrame(boyfriend, shadowBf);
	}

	inline function on(key:String, idle:Float):Bool
		return Math.abs(val(key) - idle) > 0.0005;

	/** Los filtros de cada camara (sin los que ahora no cambian nada ni en camaras que no se ven). */
	function applyFilters()
	{
		if (camPaps == null) return;
		var bloomOn:Bool = bloom != null && fxValues.get('bloom') > 1.0005;
		var contrastOn:Bool = contrast != null && Math.abs(fxValues.get('contrast') - 1) > 0.0005;
		var satOn:Bool = saturation != null && Math.abs(fxValues.get('saturation') - 1) > 0.0005;
		var staticOn:Bool = on('static', 0);
		var static2On:Bool = on('static2', 0);

		var game:Array<ErrorHandledRuntimeShader> = [];
		if (contrastOn) game.push(contrast);
		if (satOn) game.push(saturation);
		if (vignette != null && fxValues.get('vigAmount') > 0.0005) game.push(vignette);
		if (val('dust') > 0) game.push(dust);
		if (staticOn) game.push(oldstatic);
		if (static2On) game.push(static2);
		if (on('warp', 0)) game.push(warp);
		if (on('chrom', 0)) game.push(chromWarp);
		if (bloomOn) game.push(bloom);
		setFiltersIfChanged(camGame, camGame.visible ? game : []);

		var hudList:Array<ErrorHandledRuntimeShader> = [];
		if (bloomOn) hudList.push(bloom);
		if (contrastOn) hudList.push(contrast);
		if (satOn) hudList.push(saturation);
		setFiltersIfChanged(camHUD, hudList);

		var paps:Array<ErrorHandledRuntimeShader> = [];
		if (camPaps.visible)
		{
			if (papsBloom && bloomOn) paps.push(bloom);
			if (staticOn) paps.push(oldstatic);
			if (static2On) paps.push(static2);
			paps.push(papsVignette);
		}
		setFiltersIfChanged(camPaps, paps);
	}

	override function refreshFilters()
		applyFilters();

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

	function runStep(step:Int)
	{
		switch (step)
		{
			case 48:
				tweenVal('dust', 0, 1, 12, FlxEase.quadOut);
			case 64:
				if (hud != null) hud.showTitleCard();
				sprite('bg_start').alpha = 0;
				for (tag in ['floorLights', 'room', 'bg_monitor', 'bg_light2', 'bg_light3'])
				{
					var spr:FlxSprite = sprite(tag);
					spr.alpha = 1;
					// sin bloom el mod los funde (con bloom el destello lo hace el evento)
					if (!shadersOn)
					{
						spr.alpha = 0.1;
						FlxTween.tween(spr, {alpha: 1}, 0.6, {ease: FlxEase.quadOut});
					}
				}
				dad.alpha = boyfriend.alpha = 1;
				if (!shadersOn) dad.color = boyfriend.color = FlxColor.WHITE;
				camGame.shake(0.01, 0.55);
				tweenVal('static2', 1, 0.13, 4, FlxEase.quadOut);
			case 208:
				sprite('drakOVER').alpha = 0.5;
			case 848:
				// el primero de los dos "case 848" del mod (el segundo no se ejecuta nunca)
				setVal('static2', val('static2') * 0.75);
				setVal('static', val('static') * 0.75);
				flickerSprite.alpha *= 0.75;
			case 984:
				updateDTLights = false;
				sprite('dtLights').alpha = 0.35;
				sprite('dtEyes').alpha = 0.45;
				sprite('g_OVER').alpha = 0.5;
			case 1000:
				arrowSine = true;
				hudZoomMult = 0.9;
			case 1547:
				FlxTween.num(0, 1, 3, {ease: FlxEase.quadIn}, function(v:Float)
				{
					sprite('dtLights').alpha = 0.35 + 0.25 * v;
					sprite('dtEyes').alpha = 0.45 + 0.25 * v;
					sprite('g_OVER').alpha = 0.5 - 0.45 * v;
					eyeIntensity = 0.1 * v;
				});
			case 1803: // EVERY SOUL HAD TO DIE
				dad.visible = boyfriend.visible = false;
				camGame.visible = false;
				setVal('dust', 0);
			case 1812:
				if (papsDark != null) papsDark.setBool('darken', true);
				else papyrus.color = 0xFF976D6D;
				camGame.visible = true;
				papsBloom = false;
				dad.visible = boyfriend.visible = true;
				sprite('dtLights').alpha = sprite('dtEyes').alpha = 1;
				sprite('dtOVER').alpha = 0.45;
				eyeIntensity = 0.6;
				setVal('dust', 1);
			case 2104:
				// Cat Ears: medio segundo antes (cinco pasos a 165 BPM) de que la vida empiece a bajar y haya que machacar ESPACIO
				play.earsCue();
			case 2084:
				// song_events.hx: player.ghostTapping = true (pulsar sin nota ya no es fallo hasta el final)
				ghostForced = true;
				ClientPrefs.data.ghostTapping = true;
				camGame.shake(0.01, 0.2);
				FlxTween.tween(papyrus, {alpha: 0}, stepTime(4), {ease: FlxEase.quadOut});
				FlxTween.num(0, 1, stepTime(8), {ease: FlxEase.quadOut}, function(v:Float)
				{
					sprite('dtOVER').alpha = 0.5 + 0.5 * v;
					sprite('g_OVER').alpha = 0.05 - 0.95 * v;
					eyeIntensity = 0.6 + 0.4 * v;
				});
			case 2109:
				hud.hurtColor = 0xFFFF0000;
				hud.setHurtTint(1, 0, 0);
				play.health = 2;
				drainHealth = true;
				camGame.shake(0.01, 0.4);
				hud.iconP1Shift = -hud.iconP1.width / 2; // onDraw del icono: centrado en el corte
				hud.healthBG.y -= 32;
				for (fill in hud.healthFills) fill.y -= 32;
				hud.setBarColor(0, 0x00000000);
				for (spr in [hud.healthBG, hud.healthFills[0], hud.healthFills[1], hud.iconP1])
					FlxTween.tween(spr, {alpha: 1}, stepTime(8), {ease: FlxEase.quadOut});
			case 2110:
				// las barras de cine pasan a camHUD2, encima del HUD (hasta el siguiente evento de barras)
				if (bars != null)
				{
					barsCam = overlayCam;
					for (bar in bars)
					{
						play.remove(bar, true);
						bar.cameras = [overlayCam];
						play.add(bar);
					}
				}
			case 2116:
				FlxTween.num(0.46, 0.66, 10, {ease: FlxEase.quadIn}, function(v:Float) drainAmount = v);
				camGame.shake(0.004, 11);
				camHUD.shake(0.004, 11);
				redOverlay.visible = true;
				FlxTween.tween(redOverlay, {alpha: 1}, 10, {ease: FlxEase.quadIn});
				tweenVal('chrom', 0, 1, 0, FlxEase.quadIn, null, 10);
				tweenVal('warp', 0, 2.4, 0, FlxEase.circOut, null, 10);
			case 2160:
				FlxTween.tween(dad, {alpha: 0}, stepTime(16), {ease: FlxEase.quadOut});
			case 2235:
				for (spr in [hud.healthBG, hud.healthFills[0], hud.healthFills[1], hud.iconP1])
					FlxTween.tween(spr, {alpha: 0}, stepTime(2), {ease: FlxEase.quadOut});
			case 2238:
				FlxTween.cancelTweensOf(dad);
				dad.alpha = 1;
				drainHealth = false;
				FlxTween.cancelTweensOf(redOverlay);
				redOverlay.alpha = 0;
				redOverlay.visible = false;
				setVal('chrom', 0);
				setVal('warp', 0);
				if (shadowBf != null) shadowBf.setFloat('dist', 0);
				if (shadowDad != null) shadowDad.setFloat('dist', 0);
				camGame.shake(0.02, 0.5);
				sprite('dtLights').alpha = sprite('dtEyes').alpha = sprite('dtOVER').alpha = sprite('g_OVER').alpha = 0;
				eyeIntensity = 0;
		}
	}

	override function scriptCall(func:String, args:String)
	{
		switch (func)
		{
			case 'flash_red':
				camGame.shake(0.002, 0.16);
			case 'lyrics':
				// song_events.hx: Papyrus aparece en 12 pasos y canta toda la letra (1171 fotogramas a 24 fps)
				FlxTween.tween(papyrus, {alpha: 1}, stepTime(12), {ease: FlxEase.quadOut});
				papyrus.anim.play('lyrics', true);
				camPaps.visible = true;
				coolTimer = 0; // __coolTimer = 0 (la onda de las flechas vuelve a empezar)
		}
	}

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		lightTimer += elapsed * 2.5;
		totalTimer += elapsed;
		coolTimer += elapsed;
		// el centro de Papyrus, del dibujo anterior (camPaps.scroll aun es el de ese dibujo: se copia en updatePost)
		if (papsCenter == null && papyrus != null && ++papsDraws > 2 && papyrus.width > 1 && papyrus.height > 1)
		{
			papsCenter = FlxPoint.get(papyrus.x + papyrus.relativeX + camPaps.scroll.x + papyrus.width / 2,
				papyrus.y + papyrus.relativeY + camPaps.scroll.y + papyrus.height / 2);
			// punto 6b (21/12/2026): Papyrus sale en el centro de la maquina de DT (la cara, dtEyes), no donde caia el hueco de la GF; la
			// camara que le enfoca (targetPoint(2)) va a ese mismo centro
			var eyes:FlxSprite = sprite('dtEyes');
			var cx:Float = eyes.x - eyes.offset.x + eyes.frameWidth * 0.5;
			var cy:Float = eyes.y - eyes.offset.y + eyes.frameHeight * 0.5;
			papyrus.x += cx - papsCenter.x;
			papyrus.y += cy - papsCenter.y;
			papsCenter.set(cx, cy);
			#if debug trace('Papyrus: centro ${papsCenter.x}, ${papsCenter.y} (antes ${PAPS_CAM_X}, ${PAPS_CAM_Y}; ${papyrus.width} x ${papyrus.height})'); #end
		}
		var frames:Float = elapsed * 60;

		// lab.hx: las luces del extractor respiran (lerp 0,05 por fotograma)
		var lights:FlxSprite = sprite('dtLights');
		if (updateDTLights)
			lights.alpha = FlxMath.lerp(lights.alpha, 0.85 + Math.sin(lightTimer) * 0.15, 1 - Math.pow(0.95, frames));

		// el resplandor rojo de los ojos
		var eyes:FlxSprite = sprite('dtEyes');
		for (i => glow in eyeGlows)
		{
			glow.visible = eyeIntensity > 0 && eyes.visible && eyes.alpha > 0;
			glow.alpha = eyes.alpha * eyeIntensity * (i == 0 ? 1 : 0.5);
		}

		// parpadeo del velo negro (solo con los destellos apagados, como antiFlash en el mod)
		if (!ClientPrefs.data.flashing)
		{
			flickerTime += elapsed;
			if (flickerTime >= 0.05)
			{
				flickerTime %= 0.05;
				flickerSprite.visible = !flickerSprite.visible;
			}
		}

		// Papyrus deja de dibujarse (y su camara, sin filtros) cuando se ha ido
		if (camPaps.visible && papyrus.alpha <= 0 && lastStep >= 2084) camPaps.visible = false;

		if (!play.paused && !play.endingSong) syncVoice();

		if (!arrowSine) return;
		// las flechas ondulan (lerp 0,6 por fotograma); con la carta morada o el bloque morado, quietas (23/12/2026: solo la onda, lo de
		// abajo, la mecanica del final, sigue igual)
		var still:Bool = backend.Cards.on('purple') || play.blockOn('purple');
		var lag:Float = Conductor.stepCrochet / 1000;
		var k:Float = 1 - Math.pow(0.4, frames);
		var count:Int = play.opponentStrums.length;
		for (i => strum in (still ? [] : allStrums()))
		{
			var base:Array<Float> = strumBase[i];
			if (base == null) continue;
			var n:Int = i < count ? i : i - count;
			var phase:Float = coolTimer * 3 + lag * (n * 2) * 4;
			strum.x = FlxMath.lerp(strum.x, base[0] + 3 * FlxMath.fastCos(phase) + 20, k);
			strum.y = FlxMath.lerp(strum.y, base[1] + 13 * FlxMath.fastSin(phase), k);
		}

		// la mecanica del final: la vida baja y Esquivar la sube
		if (drainHealth && !play.isDead)
		{
			// W3 (21/12/2026), para que se pueda ganar con cualquier carta u objeto: la calavera no dobla el drenaje (su texto dice
			// «los fallos»; con ella se moria hasta sin fallar) y la verde no parte la cura de ESPACIO (cobra «cada nota»)
			play.health -= drainAmount * 0.96 * elapsed * play.healthLoss / backend.Items.skullDamage();
			var gain:Float = GAIN * play.healthGain / (backend.Cards.on('green') && !backend.Items.freeCards() ? backend.Cards.GREEN_HEAL : 1);
			// el bot y la carta cafe (los ESPACIOS que se esquivan se pulsan solos), a 10 por segundo. Sin `play.autoDodge`: esto no es
			// un ataque suelto, y preguntarlo en cada fotograma gastaba el Task Manager entero de golpe
			if (play.autoMechanics || backend.Cards.on('brown'))
			{
				botMash += elapsed * BOT_PRESSES;
				while (botMash >= 1)
				{
					botMash--;
					play.health += gain;
				}
			}
			else if (Controls.instance.justPressed('dodge')) play.health += gain;
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		camPaps.scroll.copyFrom(camGame.scroll);
		camPaps.zoom = camGame.zoom;
		if (redOverlay.visible) DustinStage.coverScreenRect(redOverlay, camGame, -FlxG.width * 0.1, -FlxG.height * 0.1, FlxG.width * 1.2, FlxG.height * 1.2);
		pushUniforms();
		applyFilters();
		// pruebas: zoom de camPaps mientras se ve Papyrus (su atlas se reduce a escala x este zoom; dustin_perf.txt)
		if (perfLog != null && camPaps.visible && papyrus.visible && papyrus.alpha > 0.001)
		{
			var prev:Null<Float> = zoomSeen.get('papyrus_zoom');
			if (prev == null || camPaps.zoom > prev) zoomSeen.set('papyrus_zoom', camPaps.zoom);
		}
	}

	override function destroy()
	{
		if (ghostForced) ClientPrefs.data.ghostTapping = oldGhost;
		if (papsShift != null) papsShift.put();
		papsShift = null;
		if (papsCenter != null) papsCenter.put();
		papsCenter = null;
		super.destroy();
	}
}
