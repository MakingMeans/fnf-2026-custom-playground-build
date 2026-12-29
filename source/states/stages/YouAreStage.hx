package states.stages;

import flixel.addons.effects.FlxTrail;
import objects.Character;
import objects.HoldToSkip;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.BackgroundImageLoader;
import states.stages.objects.LazyCharacters;

typedef YouAreSprite =
{
	var image:String;
	var x:Float;
	var y:Float;
	var scale:Float;
	var scrollX:Float;
	var scrollY:Float;
	var anim:String;
	var loop:Bool;
	var antialiasing:Bool;
}

typedef YouArePhase =
{
	var start:Int;
	var end:Int;
	var tags:Array<String>;
	var keys:Array<String>;
	var leadMs:Float;
	var requested:Bool;
	var attached:Bool;
	var freed:Bool;
}

/**
 * You Are (Friday Night Dustin'), escenario "youare" (data/stages/youare.xml + youare.hx y songs/you-are/scripts del
 * mod; 17/12/2026). BF (strumline 1) contra su reflejo (0, flechas ocultas): los dos cambian 13 veces de personaje y el
 * fondo pasa por la habitacion de BF, Papyrus (Kinemorto y la puerta), los cinco estilos (flores, Waterfall, Hotland,
 * el laboratorio y pixel, con "THE END") y el final de Sans, con su reflejo debajo.
 *
 * Camaras: bgCam (debajo de camGame, que pasa a fondo transparente; copia su zoom, su scroll y su giro) con el fondo de
 * BF y Kinemorto, camGame, videoCam, camHUD, camHUD2. Filtros, solo los que cambian algo: bgCam agua (waterDistortion),
 * ruido de cinta (tapenoise, solo con Kinemorto) y warp (siempre a 1); camGame warp2 (solo con Papyrus flotando) y los de
 * los eventos. El bloom_new de camHUD del mod no se ponia nunca (`FlxG.save.bloom`, sin `.data`): aqui tampoco.
 *
 * Memoria (todo junto pasaba de 1,5 GB): los fondos estan reducidos a la escala a la que se ven (dustin.py,
 * stage_youare) y cada tramo se carga en otro hilo ~10 s antes de salir y se suelta al acabar (`phases`); los
 * personajes, igual (LazyCharacters: el chart trae "Bikini Change Character").
 *
 * Como en el mod: el nuevo personaje de un cambio sale opaco (el "Change Character" de Psych copiaba la transparencia
 * del viejo); las particulas de corazon que quedan al acabar su tramo siguen subiendo sin desaparecer; el clon de BF no
 * se crea nunca (su script usa una variable que no existe). Sin diferencias a proposito, salvo: el aviso de epilepsia
 * (safetyCam, debajo de los videos) no se trae porque cae entero dentro del video de entrada y no se veia; los dos
 * videos se saltan manteniendo Esquivar (HoldToSkip; durante ellos no hay notas).
 */
@:access(states.PlayState)
@:access(flixel.FlxCamera)
class YouAreStage extends DustinStage
{
	static inline final PATH:String = 'you-are/youare/';
	/** Escala de Sans en el mod (0.45 del hueco x 1.65 de su XML) y la de su reflejo (createDadClone). */
	static inline final SANS_SCALE:Float = 0.7425;
	static inline final CLONE_SCALE:Float = 0.75;
	/** youare.hx: dadPos = 670, y el reflejo va en dad.y + dadPos - 195. */
	static inline final CLONE_Y:Float = 670 - 195;
	/** El suelo de BF en el mod (ground_player a escala 1: x, y, ancho) para las particulas. */
	static inline final GROUND_X:Float = -1060;
	static inline final GROUND_Y:Float = 70;
	static inline final GROUND_W:Float = 1476;
	/** Videos: entrada (0-22,1 s) y final (201,4-232,4 s); al saltarlos la cancion sigue aqui (sin notas antes). */
	static inline final INTRO_SKIP_TO:Float = 21800;
	static inline final END_START:Float = 201379.31;
	static inline final END_SKIP_TO:Float = 232100;
	/** Cuanto antes de su tramo se empieza a cargar un fondo (en otro hilo). */
	static inline final LEAD_MS:Float = 10000;

	var bgCam:FlxCamera;
	var defs:Map<String, YouAreSprite>;
	var sprites:Map<String, FlxSprite>;
	var phases:Array<YouArePhase>;
	var loader:BackgroundImageLoader;
	var lazyChars:LazyCharacters;
	var lastStep:Int;

	// shaders
	var water:ErrorHandledRuntimeShader;
	var tape:ErrorHandledRuntimeShader;
	var warp:ErrorHandledRuntimeShader;
	var warp2:ErrorHandledRuntimeShader;
	var glitch:ErrorHandledRuntimeShader;
	var totalTimer:Float;
	var glitchTimer:Float;

	// Papyrus flotando, estelas, particulas, corazon y reflejo
	var dadFloating:Bool;
	var dadBaseX:Float;
	var dadBaseY:Float;
	var dadFloatPhase:Float;
	var trails:Array<FlxTrail>;
	var particlesActive:Bool;
	var particles:Array<FlxSprite>;
	var particleTimer:Float;
	var heartBaseY:Float;
	var heartFloatTime:Float;
	var theEnd:FlxText;
	var dadClone:FlxSprite;
	var cloneSource:Character;

	// videos que se saltan
	var skipIntro:HoldToSkip;
	var skipEnd:HoldToSkip;

	override function create()
	{
		super.create();
		playerLine = 1; // BF
		opponentLine = 0; // su reflejo (flechas ocultas)
		autoTitleCard = false; // el rotulo es YOUAREtitlecard (paso 258)
		playerSpacing = 1.2; // las flechas van igual de grandes, pero mas separadas (134 px): el mod
		play.skipCountdown = true; // onCountdown: countdown.cancel()
		lastStep = -1;
		replaySteps = true;
		totalTimer = FlxG.random.float(100, 1000); // tottalTimer
		glitchTimer = particleTimer = heartFloatTime = dadFloatPhase = 0;
		dadFloating = particlesActive = false;
		trails = [];
		particles = [];
		loader = new BackgroundImageLoader();

		// youare.xml: [imagen, x, y, escala, scroll x, scroll y, animacion, bucle, antialiasing]
		defs = new Map();
		sprites = new Map();
		function def(tag:String, image:String, x:Float, y:Float, scale:Float = 1, scrollX:Float = 1, scrollY:Float = 1, ?anim:String,
				loop:Bool = true, aa:Bool = true)
			defs.set(tag, {image: image, x: x, y: y, scale: scale, scrollX: scrollX, scrollY: scrollY, anim: anim, loop: loop, antialiasing: aa});
		def('bg_player', 'bg_player', -2300, -900, 1, 1, 0.8);
		def('tv_player', 'tv_player', -1300, -850, 1, 1, 0.6);
		def('ground_player', 'ground_player', -1060, 70);
		def('kinemorto', 'kinemorto', -1560, -170);
		def('door', 'door', -950, -170, 1.25);
		def('flowers', 'flowers', -1800, -600, 0.7);
		def('waterfall', 'waterfall', -2500, -600, 0.7);
		def('hotland', 'hotlandfinale', -2500, -400, 0.7, 1, 1, 'hotlandbg', true, false);
		def('lab', 'lab', -2500, -600, 0.7);
		def('sans_bg', 'sans_bg', 0, 0, 0.7);
		def('pixel_bg', 'pixel_bg', -1360, -470, 0.6, 1, 1, 'anim', true, false);
		def('heart', 'heart', 1050, 2170, 0.08);
		def('titlecard', 'youaretitlecard', -1200, 0, 1, 1, 1, 'introtitle', false, false);
		def('light_player', 'light_player', -2300, -900, 1, 1, 1.2);
		def('sans_fg', 'sans_fg', 1300, 200, 0.6, 2, 1, null, true, false);
		def('particles', 'monster_heart', 0, 0); // sin sprite propio: la imagen de las particulas

		// lo que va detras de los personajes; cada uno sin imagen hasta que llega su tramo
		for (tag in ['bg_player', 'tv_player', 'ground_player', 'kinemorto', 'door', 'flowers', 'waterfall', 'hotland', 'lab', 'sans_bg', 'pixel_bg'])
			add(slot(tag));
		for (tag in ['kinemorto', 'door', 'flowers', 'waterfall', 'hotland', 'lab', 'sans_bg', 'pixel_bg']) sprites.get(tag).alpha = 0;

		// tramos en pasos [desde, hasta): fuera de ellos su imagen no esta cargada
		phases = [];
		addPhase(0, 1600, ['bg_player', 'tv_player', 'ground_player', 'light_player']);
		// 59 fotogramas a 24 fps desde el paso 258; se decodifica durante el video de entrada (si se salta, ya esta)
		addPhase(240, 330, ['titlecard'], 30000);
		addPhase(768, 1024, ['kinemorto']);
		addPhase(1033, 1311, ['door']);
		addPhase(1311, 1700, ['particles']); // las que quedan suben y salen de la pantalla antes del 1700
		addPhase(1600, 1828, ['flowers']);
		addPhase(1828, 1952, ['waterfall']);
		addPhase(1952, 2016, ['hotland']);
		addPhase(2016, 2096, ['lab']);
		addPhase(2096, 2764, ['pixel_bg']);
		addPhase(2764, 3456, ['sans_bg', 'sans_fg']);
		addPhase(2764, 999999, ['heart']);
	}

	/** Un sprite del escenario aun sin imagen (no existe hasta que se carga su tramo). */
	function slot(tag:String):FlxSprite
	{
		var d:YouAreSprite = defs.get(tag);
		var spr:FlxSprite = new FlxSprite(d.x, d.y);
		spr.scrollFactor.set(d.scrollX, d.scrollY);
		spr.antialiasing = d.antialiasing && ClientPrefs.data.antialiasing;
		spr.exists = false;
		sprites.set(tag, spr);
		return spr;
	}

	function addPhase(start:Int, end:Int, tags:Array<String>, leadMs:Float = LEAD_MS)
	{
		var keys:Array<String> = [for (tag in tags) PATH + defs.get(tag).image];
		phases.push({start: start, end: end, tags: tags, keys: keys, leadMs: leadMs, requested: false, attached: false, freed: false});
	}

	/**
	 * Pide, carga y suelta los fondos de cada tramo segun el paso (en otro hilo si hay tiempo; si no, ya). `upTo`: el paso
	 * al que se va (empezando a mitad se recorren todos los pasos de golpe): lo que ya habra acabado no se carga.
	 */
	function updatePhases(step:Int, upTo:Int = -1)
	{
		var last:Int = Std.int(Math.max(step, upTo));
		for (p in phases)
		{
			if (p.freed) continue;
			var lead:Int = Std.int(p.leadMs / Math.max(1, Conductor.stepCrochet));
			if (last >= p.end)
			{
				freePhase(p);
				continue;
			}
			if (!p.requested && step >= p.start - lead)
			{
				p.requested = true;
				loader.request(p.keys);
			}
			if (!p.attached && step >= p.start)
			{
				p.attached = true;
				loader.ensure(p.keys);
				for (tag in p.tags) fill(tag);
			}
		}
	}

	/** Lo que haria stageSprite, en el sprite que ya esta en su sitio (y con la imagen ya en la cache). */
	function fill(tag:String)
	{
		var d:YouAreSprite = defs.get(tag);
		var spr:FlxSprite = sprites.get(tag);
		if (spr == null || spr.exists) return;
		var key:String = PATH + d.image;
		if (d.anim != null)
		{
			spr.frames = Paths.getSparrowAtlas(key);
			spr.animation.addByPrefix(d.anim, d.anim, 24, d.loop);
			if (d.loop) spr.animation.play(d.anim);
		}
		else spr.loadGraphic(Paths.image(key));
		var factor:Null<Float> = textures.get(key);
		if (factor != null && factor > 0 && factor < 1)
			spr.offset.set((factor - 1) * spr.frameWidth / factor * 0.5, (factor - 1) * spr.frameHeight / factor * 0.5);
		else spr.offset.set();
		var s:Float = scaleFor(key, d.scale);
		spr.scale.set(s, s);
		spr.exists = true;
		zoomWatch.set(tag, spr); // pruebas: escala en pantalla (dustin_perf.txt)
	}

	function freePhase(p:YouArePhase)
	{
		p.freed = true;
		if (!p.requested) return;
		if (p.tags.contains('particles')) clearParticles();
		for (tag in p.tags)
		{
			var spr:FlxSprite = sprites.get(tag);
			if (spr == null) continue;
			if (spr.exists) FlxTween.cancelTweensOf(spr);
			spr.exists = false;
			spr.frames = null; // suelta la imagen antes de liberarla
			zoomWatch.remove(tag);
		}
		loader.free(p.keys);
	}

	inline function sprite(tag:String):FlxSprite
		return sprites.get(tag);

	// ------------------------------------------------------------------ camaras y shaders
	override function createCameras()
	{
		super.createCameras();
		// youare.hx: bgCam debajo de camGame, que pasa a fondo transparente
		bgCam = new FlxCamera();
		bgCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.game.addChildAt(bgCam.flashSprite, FlxG.game.getChildIndex(camGame.flashSprite));
		FlxG.cameras.list.insert(0, bgCam);
		for (i in 0...FlxG.cameras.list.length) FlxG.cameras.list[i].ID = i;
		camGame.bgColor = FlxColor.TRANSPARENT;
	}

	override function buildStageShaders()
	{
		water = makeShader('dustin-waterDistortion', ['time' => 0.0, 'strength' => 0.5]);
		tape = makeShader('dustin-tapenoise', ['time' => 0.0, 'strength' => 0.0]);
		if (tape != null) tape.setFloatArray('res', [FlxG.width, FlxG.height]);
		warp = makeShader('dustin-warp', ['distortion' => 1.0]);
		warp2 = makeShader('dustin-warp', ['distortion' => 0.0]);
		glitch = makeShader('dustin-glitching', ['AMT' => 0.05, 'SPEED' => 0.0, 'iTime' => 0.0]);
		vals = ['water' => 0.5, 'tape' => 0.0, 'warp2' => 0.0];
		stageGameShaders = [warp2];
	}

	override function stageShaderActive(s:ErrorHandledRuntimeShader):Bool
	{
		if (s == warp2) return val('warp2') != 0;
		return true;
	}

	/** Lo que hay en bgCam (el fondo de BF hasta el paso 768 y desde el 1311; Kinemorto entre el 768 y el 1024). */
	function bgCamContent():Bool
	{
		var bg:FlxSprite = sprite('bg_player');
		var kine:FlxSprite = sprite('kinemorto');
		return (bg.exists && bg.visible && bg.alpha > 0) || (kine.exists && kine.alpha > 0 && kine.camera == bgCam);
	}

	/** preDraw, antes de applyTilt: bgCam copia a camGame (youare.hx lo hacia en update) y solo se ve si tiene algo. */
	function syncBgCam()
	{
		if (bgCam == null) return;
		bgCam.scroll.copyFrom(camGame.scroll);
		if (bgCam.zoom != camGame.zoom) bgCam.zoom = camGame.zoom;
		if (bgCam.angle != camGame.angle) bgCam.angle = camGame.angle;
		bgCam.visible = camGame.visible && bgCamContent();
		var list:Array<ErrorHandledRuntimeShader> = [];
		if (bgCam.visible)
		{
			if (val('water') != 0) list.push(water);
			if (val('tape') != 0) list.push(tape);
			list.push(warp); // distortion 1 siempre
		}
		setFiltersIfChanged(bgCam, list);
	}

	override function createPost()
	{
		super.createPost();
		// lo que va delante de los personajes (heart, YOUAREtitlecard, light_player, sans_fg)
		for (tag in ['heart', 'titlecard', 'light_player', 'sans_fg']) add(slot(tag));
		sprite('heart').alpha = sprite('sans_fg').alpha = 0;
		sprite('titlecard').visible = false; // se ve desde el paso 258 (antes camGame estaba a 0.0001)
		sprite('bg_player').camera = bgCam;
		updatePhases(0);

		FlxG.signals.preDraw.remove(applyTilt);
		FlxG.signals.preDraw.add(syncBgCam);
		FlxG.signals.preDraw.add(applyTilt);

		// postCreate: camGame casi invisible y BF oculto hasta su paso; la barra de vida, los iconos y el tiempo, ocultos
		camGame.alpha = 0.0001;
		boyfriend.alpha = 0;
		setHudBars(false);
		// la strumline 0 (el reflejo) va oculta en el chart: sus flechas y sus notas no se ven
		for (strum in play.opponentStrums.members) strum.visible = false;
		for (note in play.unspawnNotes) if (!note.mustPress) note.visible = false;

		// "THE END" del tramo pixel (en camGame, rojo, 100 px)
		theEnd = new FlxText(0, 0, FlxG.width, 'THE END');
		theEnd.setFormat(null, 100, 0xFFFF0000, 'center');
		theEnd.setPosition(-1100, 550);
		theEnd.cameras = [camGame];
		theEnd.visible = false;
		add(theEnd);

		lazyChars = LazyCharacters.create(play);

		screenCoverer([false, 0xFF000000, 1, 4, 'linear', 'In', 'camHUD', 'front']);

		// los dos videos se saltan manteniendo Esquivar
		skipIntro = new HoldToSkip(skipIntroVideo, overlayCam);
		add(skipIntro);
		skipEnd = new HoldToSkip(skipEndVideo, overlayCam);
		skipIntro.fades = skipEnd.fades = true; // en el mod no hay aviso en estos dos: que no se quede puesto encima del video
		skipEnd.visible = skipEnd.active = false;
		add(skipEnd);
		refreshFilters();
	}

	/** customUI de youare.hx: barra de vida, iconos y barra de tiempo (las puntuaciones no). */
	function setHudBars(show:Bool)
	{
		if (hud == null) return;
		for (spr in [hud.healthBG, hud.iconP1, hud.iconP2, hud.timeBG, hud.timeTxt]) if (spr != null) spr.visible = show;
	}

	// ------------------------------------------------------------------ videos
	function skipIntroVideo()
	{
		if (Conductor.songPosition < INTRO_SKIP_TO)
		{
			play.setSongTime(INTRO_SKIP_TO);
			play.clearNotesBefore(INTRO_SKIP_TO);
			#if VIDEOS_ALLOWED
			if (curVideo != null && curVideo.bitmap != null) curVideo.bitmap.time = Std.int(INTRO_SKIP_TO);
			#end
		}
		skipIntro.finish();
	}

	function skipEndVideo()
	{
		if (Conductor.songPosition < END_SKIP_TO)
		{
			play.setSongTime(END_SKIP_TO);
			play.clearNotesBefore(END_SKIP_TO);
			#if VIDEOS_ALLOWED
			if (curVideo != null && curVideo.bitmap != null) curVideo.bitmap.time = Std.int(END_SKIP_TO - END_START);
			#end
		}
		skipEnd.finish();
	}

	/** El aviso de saltar: solo mientras dura su video, y encima de todo lo que se anada despues. */
	function updateSkips()
	{
		var pos:Float = Conductor.songPosition;
		if (!skipIntro.done && pos >= INTRO_SKIP_TO) skipIntro.finish();
		if (!skipEnd.done && pos >= END_SKIP_TO) skipEnd.finish();
		for (skip in [skipIntro, skipEnd])
			if (!skip.done && skip.visible && members[members.length - 1] != skip)
			{
				remove(skip, true);
				add(skip);
			}
	}

	override function codenameEvent(name:String, p:Array<Dynamic>, strumTime:Float)
	{
		if (name == 'Video Cutscene' && Std.string(p[0]) == 'youare_end' && !skipEnd.done)
			skipEnd.visible = skipEnd.active = true;
		super.codenameEvent(name, p, strumTime);
	}

	// ------------------------------------------------------------------ personajes
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName != LazyCharacters.EVENT || lazyChars == null) return;
		var isDad:Bool = value1 == 'dad';
		if (isDad)
		{
			// la estela y el reflejo usan la imagen del que se va
			clearTrails(dad);
			destroyClone();
		}
		lazyChars.change(value1, value2, strumTime);
		// Change Character del mod: el nuevo sale opaco (el de Psych copiaba la transparencia del viejo)
		var now:Character = isDad ? dad : boyfriend;
		if (now != null) now.alpha = 1;
	}

	// ------------------------------------------------------------------ pasos
	/** Psych solo avisa del ultimo paso si en un fotograma pasan varios: se recorren de uno en uno. */
	override function stepHit()
	{
		while (lastStep < curStep)
		{
			lastStep++;
			updatePhases(lastStep, play.replaying ? play.replayLast : curStep);
			runStep(lastStep);
		}
	}

	function moveStrums(dx:Float)
	{
		for (strum in play.opponentStrums.members.concat(play.playerStrums.members))
			if (strum != null) FlxTween.tween(strum, {x: strum.x + dx}, 1, {ease: FlxEase.quadOut});
	}

	function runStep(step:Int)
	{
		switch (step)
		{
			case 256:
				camGame.shake(0.03, 0.4);
			case 258:
				camGame.alpha = 1;
				var card:FlxSprite = sprite('titlecard');
				if (card.exists)
				{
					card.visible = true;
					card.animation.play('introtitle', true);
				}
			// PAPS PART
			case 768:
				for (tag in ['bg_player', 'tv_player', 'ground_player']) sprite(tag).visible = false;
				sprite('kinemorto').alpha = 1;
				sprite('kinemorto').camera = bgCam;
				sprite('light_player').alpha = 1;
				setVal('tape', 1);
				setVal('water', 0.3);
				moveStrums(250);
			case 1024:
				setVal('tape', 0);
				sprite('kinemorto').alpha = 0;
				setVal('water', 0.5);
				sprite('light_player').alpha = 0.4;
				moveStrums(-250);
			case 1033:
				sprite('door').alpha = 1;
				clearTrails();
				spawnTrail(dad);
				setVal('warp2', 2.5);
				dadBaseX = dad.x;
				dadBaseY = dad.y;
				dadFloating = true;
				dad.alpha = 0.8;
			case 1311:
				sprite('door').alpha = 0;
				boyfriend.alpha = 0;
				clearTrails();
				setVal('warp2', 0);
				if (dadFloating)
				{
					dadFloating = false;
					dad.setPosition(dadBaseX, dadBaseY);
				}
				sprite('light_player').alpha = 1;
				for (tag in ['bg_player', 'tv_player', 'ground_player']) sprite(tag).visible = true;
				setVal('tape', 0);
				particlesActive = true;
			case 1313 | 1314 | 1315:
				boyfriend.alpha = 0;
			// STYLE CHANGES
			case 1600:
				particlesActive = false;
				sprite('flowers').alpha = 1;
				for (tag in ['bg_player', 'tv_player', 'ground_player']) sprite(tag).visible = false;
				sprite('light_player').alpha = 0;
			case 1828:
				sprite('flowers').alpha = 0;
				sprite('waterfall').alpha = 1;
			case 1952:
				sprite('waterfall').alpha = 0;
				sprite('hotland').alpha = 1;
			case 2016:
				sprite('hotland').alpha = 0;
				sprite('lab').alpha = 1;
			case 2096:
				sprite('lab').alpha = 0;
				sprite('pixel_bg').alpha = 1;
				theEnd.visible = true;
			// SANS PART
			case 2764:
				var heart:FlxSprite = sprite('heart');
				heart.alpha = 1;
				spawnTrail(heart);
				heartBaseY = heart.y;
				boyfriend.alpha = 1;
				sprite('pixel_bg').alpha = 0;
				theEnd.visible = false;
				sprite('sans_bg').alpha = 1;
				sprite('sans_fg').alpha = 1;
				setHudBars(true);
				moveStrums(250);
				createClone();
			case 3328:
				if (glitch != null) boyfriend.shader = glitch;
			case 3456:
				sprite('sans_bg').alpha = 0;
				sprite('sans_fg').alpha = 0;
		}
	}

	// ------------------------------------------------------------------ estelas, particulas y reflejo
	/** spawnPapsTrail: 32 copias, cada 11 fotogramas, a 0.3 y 0.045 menos cada una, en rosa. */
	function spawnTrail(target:FlxSprite)
	{
		if (target == null) return;
		var trail:FlxTrail = new FlxTrail(target, null, 32, 11, 0.3, 0.045);
		trail.color = 0xFFC49F9F;
		var index:Int = target == dad ? members.indexOf(dadGroup) : members.indexOf(target);
		insert(index < 0 ? 0 : index, trail);
		trails.push(trail);
	}

	/** Quita las estelas (todas, o solo la de ese personaje). */
	function clearTrails(?of:FlxSprite)
	{
		for (trail in trails.copy())
		{
			if (of != null && trail.target != of) continue;
			trails.remove(trail);
			remove(trail, true);
			trail.destroy();
		}
	}

	function spawnParticle()
	{
		var particle:FlxSprite = new FlxSprite().loadGraphic(Paths.image(PATH + 'monster_heart'));
		particle.x = GROUND_X + GROUND_W / 2 + FlxG.random.float(-2000, 2000);
		particle.y = GROUND_Y + 1200 + FlxG.random.float(-5, 5);
		var s:Float = FlxG.random.float(0.04, 0.08);
		particle.setGraphicSize(Std.int(1024 * s)); // el corazon del mod es de 1024 px
		particle.updateHitbox();
		particle.antialiasing = ClientPrefs.data.antialiasing;
		particle.alpha = 0;
		particle.velocity.y = -FlxG.random.float(100, 120);
		particle.cameras = [camGame];
		insert(members.indexOf(sprite('tv_player')), particle);
		particles.push(particle);
	}

	function clearParticles()
	{
		particlesActive = false;
		for (particle in particles)
		{
			remove(particle, true);
			particle.destroy();
		}
		particles = [];
	}

	/** createDadClone(670, 0.75): Sans boca abajo a 0.3 debajo de el, con su mismo fotograma. */
	function createClone()
	{
		destroyClone();
		if (dad == null) return;
		cloneSource = dad;
		dadClone = new FlxSprite();
		dadClone.frames = dad.frames;
		dadClone.antialiasing = dad.antialiasing;
		dadClone.flipY = true;
		dadClone.alpha = 0.3;
		insert(members.indexOf(dadGroup), dadClone);
		syncClone();
	}

	function destroyClone()
	{
		if (dadClone == null) return;
		remove(dadClone, true);
		dadClone.frames = null;
		dadClone.destroy();
		dadClone = null;
		cloneSource = null;
	}

	function syncClone()
	{
		if (dadClone == null || cloneSource == null || cloneSource.animation == null) return;
		var k:Float = CLONE_SCALE / SANS_SCALE;
		dadClone.animation.frameIndex = cloneSource.animation.frameIndex;
		dadClone.flipX = cloneSource.flipX;
		dadClone.scale.set(cloneSource.scale.x * k, cloneSource.scale.y * k);
		dadClone.origin.copyFrom(cloneSource.origin);
		dadClone.offset.set(cloneSource.offset.x * k, cloneSource.offset.y * k);
		dadClone.setPosition(cloneSource.x, cloneSource.y + CLONE_Y);
	}

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (lazyChars != null) lazyChars.update();
		updatePhases(curStep);
		loader.update();
		updateSkips();

		glitchTimer += elapsed;
		if (glitchTimer >= 0.15)
		{
			glitchTimer = 0;
			if (glitch != null) glitch.setFloat('AMT', [0.05, 0.15, 0.2, 0.3][FlxG.random.int(0, 3)]);
		}
		totalTimer += elapsed;
		if (water != null)
		{
			water.setFloat('time', totalTimer);
			water.setFloat('strength', val('water'));
		}
		if (tape != null)
		{
			tape.setFloat('time', totalTimer);
			tape.setFloat('strength', val('tape'));
		}
		if (warp2 != null) warp2.setFloat('distortion', val('warp2'));

		if (dadFloating)
		{
			dadFloatPhase += elapsed * 2; // currentFloatSpeed = 2
			dad.x = dadBaseX + Math.sin(dadFloatPhase) * 300; // currentFloatRadius = 300
			dad.y = dadBaseY + Math.sin(dadFloatPhase * 2) * 150;
		}

		// las particulas de corazon (las que quedan al acabar su tramo siguen subiendo por su velocidad, como en el mod)
		if (particlesActive)
		{
			particleTimer += elapsed;
			if (particleTimer > 0.3)
			{
				particleTimer = 0;
				spawnParticle();
			}
			for (particle in particles.copy())
			{
				particle.y += particle.velocity.y * elapsed; // y ademas la velocidad de flixel (el mod tambien subia el doble)
				if (particle.alpha < 0.5 && particle.y > GROUND_Y - 100) particle.alpha += elapsed * 5;
				else particle.alpha -= elapsed * 0.5;
				if (particle.alpha <= 0)
				{
					remove(particle, true);
					particles.remove(particle);
					particle.destroy();
				}
			}
		}

		var heart:FlxSprite = sprite('heart');
		if (heart.exists && heart.alpha != 0)
		{
			heartFloatTime += elapsed * 1.3;
			heart.y = heartBaseY + Math.sin(heartFloatTime) * 50;
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		syncClone();
	}

	override function destroy()
	{
		FlxG.signals.preDraw.remove(syncBgCam);
		if (bgCam != null && FlxG.cameras.list.contains(bgCam)) FlxG.cameras.remove(bgCam);
		bgCam = null;
		if (lazyChars != null) lazyChars.destroy();
		lazyChars = null;
		if (loader != null) loader.destroy();
		loader = null;
		super.destroy();
	}
}
