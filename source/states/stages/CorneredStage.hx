package states.stages;

import flixel.FlxBasic;
import objects.Character;
import objects.Note;
import objects.StrumNote;
import openfl.display.BlendMode;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.DustinHUD;
import states.stages.objects.DustinHUD.DustinIconGroup;

/**
 * Cornered (Friday Night Dustin'), escenario "waterfall" (data/stages/waterfall.xml + waterfall.hx, songs/cornered/
 * scripts/*.hx, data/scripts/cornered-shader.hx, IconGroup.hx y data/notes/NOTE_undyne.hx del mod; 17/11/2026).
 * Sans (rival, strumline 0) contra BF (1); Undyne (strumline 2, oculta) canta sola en el hueco de la GF: es la GF de
 * Psych movida por ExtraSingers, y sus "Change Character" son los de Psych (gf). Sus iconos van juntos en la barra
 * (DustinIconGroup): delante el de quien enfoca la camara.
 *
 * Pasos (120 BPM: 1 paso = 125 ms):
 *  - Particulas de agua que suben (dos emisores propios del mod, ParticleEmitter de waterfall.hx) y distorsion de agua
 *    (waterDistortion) en la seccion fantasma.
 *  - 740/761 (92,6 / 95,2 s, "HScript Call"): el escenario se funde y vuelve gris con Papyrus fantasma (phantomIn);
 *    1107 (138,4 s) vuelve todo (phantomOut). Ola de las flechas 761-1107 (anim.hx). Flechas del rival a 0.3 (787).
 *  - 1292-1317 y 2153-2162: el boton "ATTACK" de Undertale (solo de adorno, como en el mod). 1295 y 2157: impactos.
 *  - 1526-1543 (190,8-192,9 s): todo a negro con Undyne en blanco, temblores, y en el 1543 Undyne la Inmortal: rayo del
 *    ojo que sigue sus poses, nieve azul (shader "blue", hasta el 2157), fondo final y la barra de tiempo que decia
 *    3:19 se estira a 5:35.
 *  - Notas NOTE_undyne del jugador (68): vienen girando desde la flecha opuesta y se colocan en su sitio (solo visual).
 *  - El hueso de data/scripts/boneHealth.hx del mod (ninguna cancion del mod lo carga; decision del usuario, 16/12/2026:
 *    ponerlo en la fase de Undyne la Inmortal, pasos 1543-2156, de que sale ella a que el HUD se esconde): un hueso sobre
 *    la barra de vida que la baja a 0,1 por segundo hasta el 55 % y hace que los aciertos curen x0,75 (ver `setBone`).
 */
class CorneredStage extends DustinStage
{
	static inline final PATH:String = 'cornered/waterfall/';
	/** boneHealth.hx: la vida baja 0.1 por segundo (de 2) hasta el 55 % y mientras esta el hueso los aciertos curan x0.75. */
	static inline final BONE_DRAIN:Float = 0.1;
	static inline final BONE_HIT_MULT:Float = 0.75;
	/**
	 * NOTE_undyne: la ventana del mod (hitWindow 250 x 0.7, la mitad) y 255 ms de viaje antes. Aqui empiezan 160 ms antes que en el mod (0,5 s antes de la
	 * linea y no 0,34; el usuario, 28/12/2026: mas tiempo para reaccionar); el giro dura lo mismo.
	 */
	static inline final UNDYNE_EARLY:Float = 160;
	static inline final UNDYNE_FINISH:Float = 87.5 + UNDYNE_EARLY;
	static inline final UNDYNE_START:Float = UNDYNE_FINISH + 255;
	/** NOTE_undyne: baseScrollFactor 0.35 frente al 0.45 de las demas notas (como en Bonetravaganza). */
	static inline final UNDYNE_SCROLL:Float = 0.35 / 0.45;
	static final FADE_TAGS:Array<String> = ['bg', 'bg_front', 'wall_left', 'wall_right', 'bridge', 'shards', 'cracks', 'bones'];

	var sprites:Map<String, FlxSprite>;
	var backEmitter:CorneredParticles;
	var frontEmitter:CorneredParticles;
	var blackOverlay:FlxSprite;
	var beam:Character;
	var whiteUndyne:Character;
	var events:Map<Int, Void->Void>;
	var lastStep:Int;
	/** El hueso esta puesto (fase de Undyne la Inmortal). Sin valor inicial: create() lo pone. */
	var boneOn:Bool;

	// agua y nieve
	var heat:ErrorHandledRuntimeShader;
	var snow:ErrorHandledRuntimeShader;
	var snow2:ErrorHandledRuntimeShader;
	var snowSprite:FlxSprite;
	var snowOn:Bool;
	var snowOnCamera:Bool;
	var snowTime:Float;
	var heatTime:Float;
	/** La distorsion de agua solo hace algo con fuerza (seccion fantasma): fuera, sin la pasada de filtro. */
	var heatOn:Bool = false;

	// ola de las flechas (anim.hx)
	var waveOn:Bool;
	var waveTime:Float;
	var waveStrength:Float;
	var waveSpeed:Float;
	var waveBase:Array<Float>;
	var lengthTween:FlxTween;

	override function create()
	{
		super.create();
		playerLine = 1;
		opponentLine = 0;
		cameraTarget = 0;
		lastStep = -1;
		replaySteps = true;
		boneOn = false;
		snowOn = snowOnCamera = false;
		snowTime = FlxG.random.float(10, 100);
		heatTime = FlxG.random.float(50, 300);
		waveOn = false;
		waveTime = waveStrength = 0;
		waveSpeed = 2;
		waveBase = null;
		sprites = new Map();

		addSprite('bg', 'rest_of_the_bg_2', -756, -157, 1, 0.7, 0.9);
		addSprite('bg_end', 'rest_of_the_bg_2_end', -756, -157, 1, 0.7, 0.9).alpha = 0;
		addSprite('bg_front', 'rest_of_the_bg_1', -805, -308, 1, 0.7, 0.95);
		// waterfall.hx: el emisor de atras, delante del fondo y detras de las paredes
		var dummy:FlxSprite = new FlxSprite().loadGraphic(Paths.image(PATH + 'particle'));
		dummy.blend = BlendMode.ADD;
		dummy.antialiasing = ClientPrefs.data.antialiasing;
		backEmitter = new CorneredParticles(dummy, 0.8, 2);
		for (p in [[-600, 325, 300], [-600, 680, 300], [90, 700, 350], [1100, 550, 250], [1200, 660, 400], [760, 440, 250]])
			backEmitter.addSpawnPoint(p[0], p[1], p[2]);
		add(backEmitter);
		addSprite('wall_left', 'walls_part_1', -950, -16, 1, 0.9, 0.98);
		addSprite('wall_right', 'walls_part_2', 1252, -16, 1, 0.9, 0.98);
		addSprite('bridge', 'bridge_part', -995.423824386614, 702.066823925886);
		addSprite('cracks', 'cracks', 250, 910);
	}

	function addSprite(tag:String, image:String, x:Float, y:Float, scale:Float = 1, scrollX:Float = 1, scrollY:Float = 1, ?anims:Array<Array<Dynamic>>):FlxSprite
	{
		var spr:FlxSprite = stageSprite(PATH + image, x, y, scale, scrollX, scrollY, anims);
		sprites.set(tag, spr);
		add(spr);
		return spr;
	}

	override function buildStageShaders()
	{
		// waterfall.hx: dos waterDistortion; solo la segunda va en las camaras (juego y HUD)
		heat = makeShader('dustin-waterDistortion', ['time' => 0.0, 'strength' => 0.0]);
		stageGameShaders = [heat];
		stageHudShaders = [heat];
		// cornered-shader.hx: nieve azul ("blue") en un sprite a pantalla completa y en la camara
		snow = makeSnow(5, 3);
		snow2 = makeSnow(4, 1);
	}

	function makeSnow(layers:Int, starting:Int):ErrorHandledRuntimeShader
	{
		var shader:ErrorHandledRuntimeShader = makeShader('dustin-blue', ['time' => 0.0, 'DEPTH' => 1.0, 'WIDTH' => 0.1, 'SPEED' => 0.6]);
		if (shader == null) return null;
		shader.setFloat('cameraZoom', camGame.zoom);
		shader.setBool('flipY', true);
		shader.setFloatArray('cameraPosition', [camGame.scroll.x, camGame.scroll.y]);
		shader.setFloatArray('res', [FlxG.width, FlxG.height]);
		shader.setInt('LAYERS', layers);
		shader.setInt('STARTING_LAYERS', starting);
		shader.setFloatArray('snowMeltRect', [1000, 1220, 1500, 100]);
		shader.setBool('snowMelts', true);
		return shader;
	}

	override function createPost()
	{
		super.createPost();
		gfGroup.scrollFactor.set(1, 1); // <girlfriend scroll="1"/>
		// NOTE_undyne.hx coloca la nota con 0.35 x velocidad en vez del 0.45 normal: caen un 22 % mas despacio (llegan a
		// la vez, pero se ven mas cerca de las flechas). Revision del 18/12.
		for (note in play.unspawnNotes) if (note.noteType == 'NOTE_undyne') note.multSpeed = UNDYNE_SCROLL;
		hud.timeLengthOverride = 199000; // song_events.hx: la barra dice 3:19 (luego se estira)

		// detras de Sans y BF pero delante de Undyne
		var bones:FlxSprite = stageSprite(PATH + 'bluebones', 210, 440);
		sprites.set('bones', bones);
		insert(members.indexOf(dadGroup), bones);

		var attack:FlxSprite = addSprite('ATTACK', 'attackbutton', 1626, 700, 1.2, 1, 1,
			[['appear', 'fightbuttonappear', 24, false], ['press', 'fightbuttonpress', 24, false]]);
		attack.alpha = 0;
		addSprite('shards', 'glow_shards_purple', -1050, -52);
		addSprite('ilumination_end', 'ilumination_end', -700, 0, 1.4).alpha = 0;
		var impacts:Array<Array<Dynamic>> = [
			['undyneimpact1', 230, 250, 1.5], ['undyneimpact2', 200, 230, 1.5], ['undyneimpact3', 200, 230, 1.5],
			['impact1', 220, 250, 1.7], ['impact2', 220, 250, 1.7], ['impact3', 220, 250, 1.7]
		];
		for (i => p in impacts) addSprite('BLASTER_IMPACT' + (i + 1), p[0], p[1], p[2], p[3], 1, 1.2).alpha = 0;

		// nieve (oculta hasta el paso 1543), emisor de delante, capa negra, rayo y Undyne en blanco
		if (snow != null)
		{
			// del tamano de la pantalla: el shader usa el tamano de su textura (openfl_TextureSize) como resolucion
			snowSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.TRANSPARENT);
			snowSprite.scrollFactor.set();
			snowSprite.visible = false;
			add(snowSprite);
		}
		var dummy:FlxSprite = new FlxSprite().loadGraphic(Paths.image(PATH + 'particle'));
		dummy.blend = BlendMode.ADD;
		dummy.antialiasing = ClientPrefs.data.antialiasing;
		frontEmitter = new CorneredParticles(dummy, 1.05, 2.5);
		frontEmitter.alpha = 0.8;
		frontEmitter.duration = 2;
		frontEmitter.maxLimit = 15;
		frontEmitter.addSpawnPoint(-500, 1200, 2500);
		add(frontEmitter);
		frontEmitter.speed = backEmitter.speed = 0.7;

		blackOverlay = new FlxSprite().makeGraphic(3000, 3000, FlxColor.BLACK);
		blackOverlay.screenCenter();
		blackOverlay.alpha = 0;
		add(blackOverlay);

		var slotX:Float = gf != null ? gf.x - gf.positionArray[0] : play.GF_X;
		var slotY:Float = gf != null ? gf.y - gf.positionArray[1] : play.GF_Y;
		beam = new Character(slotX, slotY, 'cornered-light-beam', false);
		beam.visible = false;
		add(beam);
		// undyne_hurt_white del mod (otra copia de 176 MB): la misma Undyne herida tenida de blanco
		whiteUndyne = new Character(slotX, slotY, 'cornered-undyne-hurt', false);
		whiteUndyne.x += whiteUndyne.positionArray[0];
		whiteUndyne.y += whiteUndyne.positionArray[1];
		whiteUndyne.setColorTransform(0, 0, 0, 1, 255, 255, 255, 0);
		whiteUndyne.alpha = 0;
		whiteUndyne.active = false; // copia la pose de la GF
		add(whiteUndyne);

		// song_ui.hx: iconos de Sans y Undyne juntos
		if (gf != null) hud.iconGroup = new DustinIconGroup(hud.iconP2, [dad.healthIcon, gf.healthIcon], [0, 2], hud);

		// boneHealth.hx: el hueso de la barra de vida (empieza quitado; setBone lo pone y lo quita)
		hud.createBone(PATH + 'bone_assets');

		// anim.hx usa la posicion de las flechas al empezar
		buildEvents();
	}

	// ------------------------------------------------------------------ pasos (song_events.hx sin "Final Hours")
	function buildEvents()
	{
		events = new Map();
		events.set(124, function() tweenEmitterSpeed(0.8, 0.5));
		events.set(128, function() tweenEmitterSpeed(0.5, 1));
		events.set(787, function()
		{
			for (strum in play.opponentStrums.members) FlxTween.tween(strum, {alpha: 0.3}, 0.75, {ease: FlxEase.sineInOut});
		});
		events.set(1095, function()
		{
			FlxTween.tween(dad, {alpha: 0}, 1.5, {ease: FlxEase.quadOut});
			FlxTween.tween(hud.iconP2, {alpha: 0}, 1.5, {ease: FlxEase.quadOut});
		});
		events.set(1295, function()
		{
			camGame.shake(0.015, 0.4);
			impactSequence(1);
			frontEmitter.alpha = 0.6;
			backEmitter.alpha = 0.4;
			backEmitter.maxLimit = 20;
			frontEmitter.maxLimit = 8;
		});
		for (step in [1292, 2153])
			events.set(step, function()
			{
				sprites.get('ATTACK').alpha = 1;
				sprites.get('ATTACK').animation.play('appear', true);
			});
		for (step in [1304, 2162]) events.set(step, function() sprites.get('ATTACK').animation.play('press', true));
		events.set(1317, function() sprites.get('ATTACK').alpha = 0);
		events.set(1526, function()
		{
			FlxTween.tween(whiteUndyne, {alpha: 1}, 1.5);
			FlxTween.tween(blackOverlay, {alpha: 1}, 1.5);
			camGame.shake(0.002, 0.3);
		});
		events.set(1530, function() camGame.shake(0.004, 0.3));
		events.set(1533, function() camGame.shake(0.006, 0.4));
		events.set(1536, function() camGame.shake(0.008, 0.4));
		events.set(1539, function() camGame.shake(0.01, 0.3));
		events.set(1541, function() camGame.shake(0.015, 0.3));
		events.set(1543, undyingStart);
		events.set(2183, function() beam.visible = false);
		// el HUD se esconde (Change HUD Alpha a 0 en el 2156): el hueso se va con el
		events.set(2156, function() setBone(false));
		events.set(2157, function()
		{
			backEmitter.maxLimit = 3;
			frontEmitter.maxLimit = 5;
			frontEmitter.speed = backEmitter.speed = 0.45;
			sprites.get('ATTACK').alpha = 0;
			setSnow(false);
			camGame.shake(0.02, 0.6);
			impactSequence(4);
		});
		// anim.hx: las flechas ondulan (pasos 761-1107; mas rapido desde el 889)
		events.set(761, function()
		{
			waveOn = true;
			waveSpeed = 2;
		});
		events.set(889, function() waveSpeed = 6);
		events.set(1107, function() waveOn = false);
	}

	override function stepHit()
	{
		while (lastStep < curStep)
		{
			lastStep++;
			var run:Void->Void = events.get(lastStep);
			if (run != null) run();
		}
	}

	function tweenEmitterSpeed(from:Float, to:Float)
	{
		FlxTween.num(from, to, Conductor.stepCrochet / 1000 * 2, {ease: FlxEase.quadOut}, function(v:Float) frontEmitter.speed = backEmitter.speed = v);
	}

	/** Tres fotogramas del golpe (0.2 + 0.1 + 0.1 s): BLASTER_IMPACT1-3 o 4-6. */
	function impactSequence(first:Int)
	{
		var a:FlxSprite = sprites.get('BLASTER_IMPACT' + first);
		var b:FlxSprite = sprites.get('BLASTER_IMPACT' + (first + 1));
		var c:FlxSprite = sprites.get('BLASTER_IMPACT' + (first + 2));
		a.alpha = 1;
		new FlxTimer().start(0.2, function(_)
		{
			a.alpha = 0;
			b.alpha = 1;
			new FlxTimer().start(0.1, function(_)
			{
				b.alpha = 0;
				c.alpha = 1;
				new FlxTimer().start(0.1, function(_) c.alpha = 0);
			});
		});
	}

	/** Paso 1543: Undyne la Inmortal (el "Change Character" de la GF llega a la vez). */
	function undyingStart()
	{
		camGame.shake(0.02, 0.5);
		beam.visible = true;
		whiteUndyne.visible = false;
		blackOverlay.visible = false;
		sprites.get('cracks').alpha = 0;
		sprites.get('bones').alpha = 0;
		setBone(true);
		setSnow(true);
		sprites.get('bg_end').alpha = 1;
		sprites.get('ilumination_end').alpha = 1;
		if (hud.iconGroup != null) hud.iconGroup.setIcon(1, 'cornered-undying', hud);
		// la barra de tiempo pasa de 3:19 a 5:35 en 3 s
		if (lengthTween != null) lengthTween.cancel();
		lengthTween = FlxTween.num(hud.timeLengthOverride, 335000, 3, {ease: FlxEase.quadOut}, function(v:Float) hud.timeLengthOverride = v);
		frontEmitter.maxLimit = 15;
		frontEmitter.duration = 2.25;
		frontEmitter.alpha = 0.8;
		frontEmitter.colors = [0xFF79FFD2, 0xFF409688];
		backEmitter.alpha = 1;
		backEmitter.duration = 0.35;
		backEmitter.colors = [0xFFA5ECFC, 0xFF408696];
		backEmitter.maxLimit = 40;
	}

	// ------------------------------------------------------------------ hueso (boneHealth.hx)
	/**
	 * boneAppear del mod. Mientras esta puesto: `update` baja la vida (0.1 por segundo mientras pase del 55 %: nunca mata)
	 * y los aciertos del jugador curan x0.75 (onPlayerHit: `healthGain *= 0.75`; se suma al x0.75 de siempre de las
	 * notas). El hueso lo dibuja `DustinHUD`. La bajada de vida es del hueso, no del rival cantando: pasa por
	 * `healthLoss` (carta roja y opcion de vida perdida) y no por `drainHealth` (carta azul).
	 */
	function setBone(on:Bool)
	{
		if (hud == null || hud.bone == null || boneOn == on) return;
		boneOn = on;
		hud.setBone(on);
		play.healthGain *= on ? BONE_HIT_MULT : 1 / BONE_HIT_MULT;
	}

	// ------------------------------------------------------------------ nieve (cornered-shader.hx)
	function setSnow(on:Bool)
	{
		snowOn = on;
		if (snowSprite != null)
		{
			snowSprite.visible = on;
			snowSprite.shader = on ? snow : null;
		}
		setSnowOnCamera(on);
	}

	function setSnowOnCamera(on:Bool)
	{
		if (snow2 == null || snowOnCamera == on) return;
		snowOnCamera = on;
		if (on) lateGameShaders.push(snow2);
		else lateGameShaders.remove(snow2);
		refreshFilters();
	}

	override function stageShaderActive(s:ErrorHandledRuntimeShader):Bool
		return s != heat || heatOn;

	/** El mod quitaba la nieve de la camara mientras una tapa cubria camGame. */
	override function onCoverer(camName:String, alpha:Float)
	{
		if (camName != 'camGame') return;
		setSnowOnCamera(snowOn && alpha == 0);
	}

	// ------------------------------------------------------------------ "HScript Call"
	override function scriptCall(func:String, args:String)
	{
		switch (func)
		{
			case 'backgroundFade': backgroundFade();
			case 'phantomIn': phantomIn();
			case 'phantomOut': phantomOut();
		}
	}

	function backgroundFade()
	{
		for (i => tag in FADE_TAGS) FlxTween.tween(sprites.get(tag), {alpha: 0}, i > 3 ? 3 : 2, {ease: FlxEase.quadOut});
		FlxTween.tween(frontEmitter, {alpha: 0}, 3, {ease: FlxEase.quadOut});
		FlxTween.tween(backEmitter, {alpha: 0}, 3, {ease: FlxEase.quadOut});
		if (gf != null) FlxTween.tween(gf, {alpha: 0}, 2.5, {ease: FlxEase.quadOut});
		FlxTween.tween(dad, {alpha: 0}, 2.5, {ease: FlxEase.quadOut});
	}

	function phantomIn()
	{
		if (heat != null) heat.setFloat('strength', 0.3);
		heatOn = true;
		if (gf != null)
		{
			gf.alpha = 1;
			gf.visible = false;
		}
		dad.alpha = 0;
		for (strum in play.opponentStrums.members) strum.alpha = 0;
		for (i => tag in FADE_TAGS) FlxTween.tween(sprites.get(tag), {alpha: 1}, i > 3 ? 3.5 : 4.5, {ease: FlxEase.quadOut});
		FlxTween.tween(frontEmitter, {alpha: 0.6}, 3.5, {ease: FlxEase.quadOut});
		FlxTween.tween(backEmitter, {alpha: 0.6}, 3.5, {ease: FlxEase.quadOut});
		frontEmitter.colors = backEmitter.colors = [0xFFBEBEBE, 0xFF525252];
		frontEmitter.speed = backEmitter.speed = 0.6;
		backEmitter.maxLimit = 20;
		frontEmitter.maxLimit = 8;
		new FlxTimer().start(Conductor.stepCrochet / 1000, function(_)
		{
			dad.alpha = 0;
			if (hud.iconGroup != null) hud.iconGroup.visible = false;
			hud.iconP2.visible = true;
			FlxTween.tween(dad, {alpha: 1}, 3, {ease: FlxEase.quadOut});
		});
	}

	function phantomOut()
	{
		if (hud.iconGroup != null) hud.iconGroup.visible = true;
		hud.iconP2.visible = false;
		FlxTween.cancelTweensOf(hud.iconP2);
		FlxTween.cancelTweensOf(dad);
		hud.iconP2.alpha = 1;
		dad.alpha = 1;
		dad.visible = true;
		dad.dance();
		if (gf != null)
		{
			gf.alpha = 1;
			gf.visible = true;
		}
		if (heat != null) heat.setFloat('strength', 0);
		heatOn = false;
		for (strum in play.opponentStrums.members) strum.alpha = 1;
		frontEmitter.colors = [0xFF79FFD2, 0xFF409688];
		backEmitter.colors = [0xFFA5ECFC, 0xFF408696];
		frontEmitter.maxLimit = 15;
		frontEmitter.alpha = 0.8;
		backEmitter.alpha = 1;
		backEmitter.maxLimit = 40;
		frontEmitter.speed = backEmitter.speed = 1;
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		heatTime += elapsed * 2; // el mod sumaba el tiempo dos veces por fotograma (heat y heat2)
		if (heat != null) heat.setFloat('time', heatTime);
		if (snowOn)
		{
			snowTime += elapsed;
			for (shader in [snow, snow2])
			{
				if (shader == null) continue;
				shader.setFloat('time', snowTime * 0.5);
				shader.setFloat('cameraZoom', camGame.zoom);
				shader.setFloatArray('cameraPosition', [camGame.scroll.x * 0.5, camGame.scroll.y * 0.5]);
			}
		}
		updateWave(elapsed);
		// boneHealth.hx: si la vida pasa del 55 %, el hueso la baja (el limite hace que no pueda matar)
		if (boneOn && !play.isDead && play.health > 2 * DustinHUD.BONE_HEALTH_LIMIT)
			play.health -= BONE_DRAIN * elapsed * play.healthLoss;
	}

	/** anim.hx: las flechas suben y bajan en ola (20 px) mientras dura; entra y sale en 0.4 s. */
	function updateWave(elapsed:Float)
	{
		if (backend.Cards.on('purple')) return; // la carta morada las deja quietas
		waveTime += elapsed;
		waveStrength = waveOn ? Math.min(1, waveStrength + elapsed * 2.5) : Math.max(0, waveStrength - elapsed * 2.5);
		if (waveStrength <= 0)
		{
			waveBase = null;
			return;
		}
		var groups:Array<FlxTypedGroup<StrumNote>> = [play.opponentStrums, play.playerStrums];
		if (waveBase == null) waveBase = [for (g in groups) g.members[0].y];
		for (i => group in groups)
			for (b => strum in group.members)
				strum.y = waveBase[i] + Math.sin(waveTime * waveSpeed + b) * 20 * waveStrength;
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (snowSprite != null && snowSprite.visible) DustinStage.coverScreenRect(snowSprite, camGame, 0, 0, FlxG.width, FlxG.height);
		updateBeam();
		updateWhiteUndyne();
		updateUndyneNotes();
	}

	/** El rayo del ojo sigue la pose de Undyne (desplazamientos del mod desde su hueco). */
	function updateBeam()
	{
		if (!beam.visible || gf == null) return;
		var anim:String = gf.getAnimationName();
		var off:Array<Float> = switch (anim)
		{
			case 'singUP': [600, -370];
			case 'singDOWN': [710, -140];
			case 'singLEFT': [450, -235];
			case 'singRIGHT': [730, -210];
			default: [600, -225];
		}
		beam.setPosition(gf.x - gf.positionArray[0] + off[0] + beam.positionArray[0], gf.y - gf.positionArray[1] + off[1] + beam.positionArray[1]);
	}

	function updateWhiteUndyne()
	{
		if (whiteUndyne.alpha <= 0 || !whiteUndyne.visible || gf == null) return;
		var anim:String = gf.getAnimationName();
		if (anim == null || !whiteUndyne.hasAnimation(anim)) return;
		if (whiteUndyne.getAnimationName() != anim) whiteUndyne.playAnim(anim, true);
		if (whiteUndyne.animation.curAnim != null && gf.animation.curAnim != null)
			whiteUndyne.animation.curAnim.curFrame = Std.int(Math.min(gf.animation.curAnim.curFrame, whiteUndyne.animation.curAnim.numFrames - 1));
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
}

typedef CorneredParticle =
{
	var color:FlxColor;
	var x:Float;
	var y:Float;
	var size:Int;
	var velocity:Float;
	var alpha:Float;
	var timer:Float;
	var endLimit:Float;
	/** 1 = apareciendo, 0 = quieta, -1 = desvaneciendose. */
	var fade:Int;
	var fadeTime:Float;
}

typedef CorneredSpawn =
{
	var x:Float;
	var y:Float;
	var width:Float;
	var timer:Float;
	var spawnEnd:Float;
	var particles:Array<CorneredParticle>;
}

/**
 * ParticleEmitter de waterfall.hx: gotas que suben desde varias franjas, aparecen en 0.4 s, duran un rato al azar y se
 * desvanecen en 1 s; se dibujan con un unico sprite (aditivo) cambiandole tamano, color y transparencia. `speed`
 * acelera la aparicion y el movimiento; las gotas que vuelven de la reserva conservan su color, tamano y velocidad.
 */
class CorneredParticles extends FlxBasic
{
	public var scale:Float;
	public var alpha:Float = 1;
	public var maxLimit:Int = 40;
	public var duration:Float = 0.5;
	public var speed:Float = 1;
	public var colors:Array<FlxColor> = [0xFFA5ECFC, 0xFF408696];
	var scrollX:Float;
	var dummy:FlxSprite;
	var spawns:Array<CorneredSpawn> = [];
	var pool:Array<CorneredParticle> = [];

	public function new(dummy:FlxSprite, scroll:Float, scale:Float)
	{
		super();
		this.dummy = dummy;
		this.scrollX = scroll;
		this.scale = scale;
	}

	public function addSpawnPoint(x:Float, y:Float, width:Float)
		spawns.push({x: x, y: y, width: width, timer: 0, spawnEnd: FlxG.random.float(0.8, 1.5), particles: []});

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		for (spawn in spawns)
		{
			if (spawn.timer > spawn.spawnEnd && spawn.particles.length < maxLimit)
			{
				var p:CorneredParticle = pool.pop();
				if (p == null)
					p = {color: FlxColor.interpolate(colors[0], colors[1], FlxG.random.float(0, 1)), x: 0, y: 0,
						size: [3, 4, 8][FlxG.random.int(0, 2)], velocity: FlxG.random.float(-150, -250), alpha: 0, timer: 0,
						endLimit: FlxG.random.float(duration * 0.25, duration), fade: 1, fadeTime: 0.4};
				p.x = spawn.x + FlxG.random.float(0, spawn.width);
				p.y = spawn.y;
				p.alpha = 0;
				p.timer = 0;
				p.fade = 1;
				p.fadeTime = 0.4 / speed;
				spawn.particles.push(p);
				spawn.spawnEnd = FlxG.random.float(0.25, 0.4);
				spawn.timer = 0;
			}
			else spawn.timer += elapsed * speed;

			var i:Int = spawn.particles.length;
			while (i-- > 0)
			{
				var p:CorneredParticle = spawn.particles[i];
				p.y += p.velocity * elapsed * speed;
				switch (p.fade)
				{
					case 1:
						p.alpha = Math.min(1, p.alpha + elapsed / p.fadeTime);
						if (p.alpha >= 1) p.fade = 0;
						p.timer += elapsed;
					case -1:
						p.alpha -= elapsed / p.fadeTime;
						if (p.alpha <= 0)
						{
							spawn.particles.splice(i, 1);
							pool.push(p);
						}
					default:
						if (p.timer > p.endLimit)
						{
							p.fade = -1;
							p.fadeTime = 1 / speed;
						}
						else p.timer += elapsed;
				}
			}
		}
	}

	override function draw()
	{
		if (alpha <= 0) return;
		dummy.scrollFactor.set(scrollX, scrollX);
		dummy.cameras = cameras;
		for (spawn in spawns)
			for (p in spawn.particles)
			{
				dummy.setGraphicSize(Std.int(p.size * scale), Std.int(p.size * scale));
				dummy.updateHitbox();
				dummy.setPosition(p.x, p.y);
				dummy.alpha = p.alpha * alpha;
				dummy.color = p.color;
				dummy.draw();
			}
	}

	override function destroy()
	{
		if (dummy != null) dummy.destroy();
		dummy = null;
		super.destroy();
	}
}
