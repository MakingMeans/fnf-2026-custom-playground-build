package states.stages;

import flixel.FlxCamera;
import openfl.display.BlendMode;
import objects.Character;
import objects.Note;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import substates.GameOverSubstate;
import states.stages.objects.BackgroundImageLoader;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

private typedef Piece =
{
	var name:String;
	var key:String;
	var x:Float;
	var y:Float;
	var scale:Float;
	var scaleX:Float;
	var scroll:Float;
	var alpha:Float;
	var atlas:Bool;
	var loop:Bool;
	var prefix:String;
	var aa:Bool;
	var phase:String;
	var front:Bool;
}

private typedef Attack =
{
	var isRow:Bool;
	var position:Float;
	var visual:FlxSprite;
	var glitch:FlxSprite;
	var timer:Float;
	var warning:Bool;
	var rect:Array<Float>;
	var width:Float;
	var height:Float;
}

/**
 * SteamUnlocked (Bikini Horrors), escenario "basement" (data/stages/basement.xml y .hx del mod; songs/steamunlocked/scripts:
 * battle.hx, hud.hx, modchart.hx y windowname.hx), 15/12/2026.
 *
 * Isaac contra Cristobal: el sotano, el sotano con glitch, la lluvia, el POV, la batalla en pixel, el vacio (con Meat Boy,
 * el caballero del castillo y Galaga cantando), el "steam" y la lluvia otra vez. Memoria: el mod carga 3,7 GB de imagenes;
 * aqui van reducidas al zoom de su parte (bikini_horrors.py) y cada parte del escenario se carga en otro hilo un rato antes
 * y se suelta al acabar (PHASES); los personajes, con LazyCharacters.
 *  - HUD: 5 corazones (vida / 2 x 5) en vez de la barra, y los textos arriba a la izquierda.
 *  - Batalla (pasos 1752-2264): Isaac se mueve con las acciones de nota (las de Controles) cuando no canta; columnas y filas
 *    con aviso de 0,75 s y golpe de 0,3 s: -0,5 por golpe y 0,5 s de invulnerabilidad. Con botplay se aparta solo de lo
 *    avisado, salvo que se pulse a mano (desde ahi, manda el jugador). `-nododge` (pruebas): con botplay no se aparta.
 *  - Notas decorativas (pasos 700-940): cada nota del rival lanza una por el fondo, en una camara con fishEye.
 */
@:access(states.PlayState)
class SteamUnlockedStage extends BikiniStage
{
	static inline final DIR:String = 'steamunlocked/stage/';
	static inline final HUD:String = 'steamunlocked/hud/';
	/** Cuanto antes de su paso de entrada se pide cada parte (pasos; se decodifica en otro hilo). */
	static inline final LEAD_STEPS:Int = 72;

	/** Partes del escenario: paso en que hacen falta (se aseguran ahi) y paso en que se sueltan. */
	static final PHASES:Array<Array<Dynamic>> = [
		// [parte, necesaria en, soltar en]
		['A', 0, 336], ['G', 0, 970], ['T', 916, 976], ['D', 966, 1480], ['P', 1472, 1745], ['X', 1735, 2300],
		['V', 2282, 2912], ['D', 3570, 99999]
	];

	var pieces:Map<String, FlxSprite> = new Map();
	var pieceDefs:Map<String, Piece> = new Map();
	var loader:BackgroundImageLoader;
	var phaseIndex:Int = 0;
	var requested:Array<Int> = [];

	var bgCam:FlxCamera;
	var notesCam:FlxCamera;
	var glitchShader:ErrorHandledRuntimeShader;
	var pixelShader:ErrorHandledRuntimeShader;
	var fishEye:ErrorHandledRuntimeShader;
	var glitchTimer:Float = 0;
	var glitchValues:Array<Float> = [0.1, 0.15, 0.2, 0.01];
	var glitchWait:Float = 0.1;
	var pixelStrength:Float = 1;
	var activateCamZoom:Bool = true;
	var flowersBaseY:Float = 0;
	var povCrisBaseX:Float = 0;
	var povIsaacBaseX:Float = 0;
	var baseVoidX:Float = 0;

	var redTint:FlxSprite;
	var degradado:FlxSprite;
	var blackOverlay:FlxSprite;
	var whiteOverlay:FlxSprite;
	var notResponding:FlxSprite;
	var colored:Character;
	/** Pasos 2788-2908: Isaac angel canta las notas del jugador (basement.hx lo mete en su strumline). */
	var coloredSings:Bool = false;
	#if VIDEOS_ALLOWED
	var bgVideo:FlxVideoSprite;
	#end

	var hearts:Array<FlxSprite> = [];
	var heartState:Array<String> = [];
	var gameplayHud:Map<String, FlxSprite> = new Map();

	var notesEffect:Bool = false;
	var decoNotes:Array<FlxSprite> = [];

	// batalla (battle.hx)
	var battleActive:Bool = false;
	var singing:Bool = true;
	var playerX:Float = -1240;
	var playerY:Float = 1530;
	var velX:Float = 0;
	var velY:Float = 0;
	var iFrames:Float = 0;
	var cardLife:backend.CardLife = new backend.CardLife();
	var attacks:Array<Attack> = [];
	var manualMove:Bool = false;
	var targetX:Null<Float> = null;
	var targetY:Null<Float> = null;
	static var noDodge:Bool = Sys.args().contains('-nododge');

	static inline final DEGRADADO_SCALE:Float = 8;
	static inline final ACCEL:Float = 6000;
	/** Vida que quita un ataque de la sala (battle.hx: medio de 2, un corazon y cuarto). */
	static inline final HURT_DAMAGE:Float = 0.5;
	static inline final FRICTION:Float = 0.003;
	static inline final HIT_W:Float = 50;
	static inline final HIT_H:Float = 70;
	static inline final ORIGIN_X:Float = -1320;
	static inline final ORIGIN_Y:Float = 1525;
	/** Paredes de la sala (centro x, centro y, ancho, alto), como el mod. */
	static final WALLS:Array<Array<Float>> = [
		[-1340, 2000, 2000, 100], [-1340, 1030, 2000, 100], [-2290, 1515, 600, 1070], [-390, 1515, 300, 1070]
	];
	static final ATTACK_STEPS:Map<Int, Array<Bool>> = [
		1896 => [false], 1900 => [true], 1908 => [false], 1928 => [true, false], 1932 => [true, false],
		2012 => [true, false], 2016 => [true], 2022 => [false], 2030 => [true, false], 2040 => [true, false],
		2048 => [false], 2049 => [true], 2054 => [true, false], 2136 => [true], 2144 => [false], 2152 => [true],
		2160 => [false], 2168 => [true, false], 2176 => [true, false], 2184 => [true, false], 2192 => [true, false],
		2200 => [true], 2204 => [false], 2208 => [true], 2212 => [false], 2216 => [true], 2220 => [false],
		2224 => [true], 2228 => [false], 2232 => [true], 2236 => [false], 2240 => [true], 2244 => [false],
		2248 => [true], 2252 => [false], 2256 => [true]
	];

	override function create()
	{
		super.create();
		// Cristobal vuelve con la escala y el sitio con que se fue (epilogo: glitch y normal a 1,25 en 1666,1300)
		persistentChars = true;
		#if VIDEOS_ALLOWED videoLead = 10000; #end
		loader = new BackgroundImageLoader();
		// por detras de los personajes (orden del XML; el vacio y las columnas tambien: en Psych los personajes van en
		// sus grupos, y los del POV y el vacio tienen que quedar delante)
		piece('pixelBasement', 'pixelBasement', -1910, 1219, 2, 1, 0.01, true, '', 'X', false);
		piece('pixelEvil', 'pixelEvil', -1670, 1374, 4, 1, 0.001, true, '', 'X');
		piece('transitionBG', 'transitionBG', 613, -31, 2.75, 1, 0.001, true, '', 'T');
		piece('povBg', 'povBg', 113, -1844, 1.5, 1, 0.001, true, '', 'P');
		piece('bg_basement', 'bg_basement', 0, 0, 1, 1, 1, false, '', 'A');
		piece('bg_glitch', 'bg_glitch', 0, 0, 1, 1, 0, false, '', 'G');
		piece('downpourFloor', 'downpourFloor', 0, 0, 1, 1, 0.001, false, '', 'D');
		piece('reflection', 'reflection', 1356, 961, 2, 1, 1, true, '', 'D');
		piece('ripple', 'ripple', 1342, 954, 2, 1, 1, true, '', 'D');
		piece('downpourWalls', 'downpourWalls', 0, 0, 1, 1, 0.01, false, '', 'D');
		piece('flowersglitch', 'flowersglitch', 0, 0, 1, 1, 0, true, '', 'G');
		piece('flowersDownpour', 'flowersDownpour', 0, 0, 1, 1, 0.01, true, '', 'D');
		piece('rainImpact', 'rainImpact', 1137, 940, 2, 1, 1, true, '', 'D');
		piece('fly', 'fly', 32, 509, 0.4, 1.05, 1, true, '', 'AG');
		for (name in ['columnaIzq1', 'columnaIzq2'])
			piece(name, 'columnaIzq', 135, -2500, 1, 1, 0.005, true, '', 'P');
		for (name in ['columnaDer1', 'columnaDer2'])
			piece(name, 'columnaDer', 1760, -2500, 1, 1, 0.001, true, '', 'P');
		piece('voidBg', 'voidBg', -2932, 2831, 3, 1, 0, false, '', 'V');
		piece('tijuana', 'tijuana', -3403, 3657, 1, 1, 0.001, true, '', 'V');
		piece('isaacShadow', 'shadowvoid', -2149, 4782, 1, 1, 0, false, '', 'V');
		piece('meatboyShadow', 'shadowvoid', -630, 4783, 0.8, 1, 0, false, '', 'V');
		piece('castleShadow', 'shadowvoid', -3643, 4760, 0.8, 1, 0, false, '', 'V');

		loadPhase('A');
		loadPhase('G');

		#if VIDEOS_ALLOWED
		// sirope/bg: el fondo del "steam" (en el mod suena en bucle desde el principio; aqui solo en su parte)
		bgVideo = new FlxVideoSprite(7400, -300);
		bgVideo.antialiasing = ClientPrefs.data.antialiasing;
		bgVideo.bitmap.onFormatSetup.add(function()
		{
			if (bgVideo == null) return;
			bgVideo.setGraphicSize(2040, 1148);
			bgVideo.updateHitbox();
			bgVideo.setPosition(7400, -300);
		});
		bgVideo.visible = false;
		insert(0, bgVideo);
		#end
	}

	/** Sprite del XML: se crea vacio (en su sitio de la lista) y su imagen se carga con su parte. */
	function piece(name:String, key:String, x:Float, y:Float, scale:Float, scroll:Float, alpha:Float, atlas:Bool,
			prefix:String, phase:String, aa:Bool = true, scaleX:Float = 0, front:Bool = false)
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.scrollFactor.set(scroll, 1);
		spr.antialiasing = aa && ClientPrefs.data.antialiasing;
		spr.alpha = alpha;
		spr.kill();
		pieceDefs.set(name, {name: name, key: DIR + key, x: x, y: y, scale: scale, scaleX: scaleX, scroll: scroll,
			alpha: alpha, atlas: atlas, loop: true, prefix: prefix, aa: aa, phase: phase, front: front});
		pieces.set(name, spr);
		if (front) play.add(spr);
		else add(spr);
	}

	inline function p(name:String):FlxSprite
		return pieces.get(name);

	function phaseKeys(phase:String):Array<String>
	{
		var keys:Array<String> = [];
		for (def in pieceDefs)
			if (def.phase.indexOf(phase) >= 0 && !keys.contains(def.key)) keys.push(def.key);
		return keys;
	}

	/** Imagenes de una parte, ya (si no llegaron en segundo plano, con paron) y en sus sprites. */
	function loadPhase(phase:String)
	{
		loader.ensure(phaseKeys(phase));
		for (def in pieceDefs)
		{
			if (def.phase.indexOf(phase) < 0) continue;
			var spr:FlxSprite = pieces.get(def.name);
			if (spr.exists) continue;
			if (def.atlas)
			{
				spr.frames = Paths.getSparrowAtlas(def.key);
				spr.animation.addByPrefix('idle', def.prefix, 24, def.loop);
				spr.animation.play('idle');
			}
			else spr.loadGraphic(Paths.image(def.key));
			setFitScale(spr, def.key, def.scale);
			if (def.scaleX != 0) spr.scale.x *= def.scaleX;
			spr.revive();
		}
	}

	/** Suelta una parte: sus sprites dejan de dibujarse y sus imagenes salen de la memoria (las que no use otra parte). */
	function freePhase(phase:String, ?keepPhase:String)
	{
		var keys:Array<String> = [];
		for (def in pieceDefs)
		{
			if (def.phase.indexOf(phase) < 0 || (keepPhase != null && def.phase.indexOf(keepPhase) >= 0)) continue;
			var spr:FlxSprite = pieces.get(def.name);
			FlxTween.cancelTweensOf(spr);
			spr.kill();
			if (!keys.contains(def.key)) keys.push(def.key);
		}
		loader.free(keys);
	}

	override function createPost()
	{
		super.createPost();
		play.ownLife = true;
		play.cutCounter = function() if (hearts.length > 0) play.health = Math.min(play.health, Math.ceil(play.health / 2 * hearts.length / 2) * 2 / hearts.length);
		play.attackHits = 0; // los golpes de la batalla (mision 'dodge')
		// el rojo de Codename (<box> antes de <dad>): por detras de los personajes
		redTint = stageBox(FlxColor.RED, FlxG.width, FlxG.height, 0, 0);
		redTint.alpha = 0;
		redTint.blend = BlendMode.MULTIPLY;
		play.insert(play.members.indexOf(play.dadGroup), redTint);

		// por delante de los personajes
		piece('light', 'light', 0, 0, 1, 1.25, 0.4, false, '', 'A', true, 1.5, true);
		piece('lightGlitch', 'lightGlitch', 0, 0, 1, 1.25, 0, false, '', 'G', true, 1.5, true);
		piece('front', 'front', 200, 0, 1, 1.5, 1, false, '', 'A', true, 0, true);
		piece('front_glitch', 'front_glitch', 200, 0, 1, 1.5, 0.001, false, '', 'G', true, 0, true);
		piece('rain1', 'rain1', 1358, 944, 2, 1, 1, true, '', 'D', true, 0, true);
		piece('rain2', 'rain2', 1343, 931, 2, 1, 1, true, '', 'D', true, 0, true);
		piece('downpourLight', 'downpourLight', 142, 0, 1, 1.25, 0.001, false, '', 'D', true, 0, true);
		piece('downpourColumn', 'downpourColumn', 400, 0, 1, 1.5, 0.001, false, '', 'D', true, 0, true);
		piece('arrowsWarning', 'arrowsWarning', -1295, 1262, 4, 1, 1, true, '', 'X', false, 0, true);
		piece('feathers', 'feathers', -2578, 4073, 1, 1, 0, true, 'plumas', 'V', true, 0, true);
		pieceDefs.get('feathers').loop = false;
		loadPhase('A');
		loadPhase('G');
		applyBlends();
		flowersBaseY = p('flowersglitch').y;
		FlxTween.tween(p('fly'), {y: p('fly').y + 30}, 1.1, {ease: FlxEase.sineInOut, type: PINGPONG});

		setupCameras();
		setupHud();

		// isaac_sad2 ("colored"): segundo personaje de la strumline del jugador, fuera de ella hasta el vacio
		colored = new Character(0, 0, 'su-isaac-sad2', true);
		var pose:Array<Float> = poseOf('su-isaac-sad2');
		if (pose != null) setCnPos(colored, pose[0], pose[1]);
		colored.alpha = 0.001;
		play.insert(play.members.indexOf(play.boyfriendGroup) + 1, colored);

		// Meat Boy, el castillo y Galaga (strumlines 3-5): en su <char name> del escenario, invisibles hasta el vacio
		for (line in [3, 4, 5])
		{
			var char:Character = lineChars.get(line);
			if (char == null) continue;
			var at:Array<Float> = poseOf(char.curCharacter);
			if (at != null) setCnPos(char, at[0], at[1]);
			char.alpha = 0.0001;
		}

		play.health = 2; // hud.hx: empieza con la vida llena
		play.rollMisses = true; // la vida son cinco corazones: la carta amarilla vale tambien en los fallos de nota
		blackOverlay = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		blackOverlay.scale.set(FlxG.width, FlxG.height);
		blackOverlay.updateHitbox();
		blackOverlay.scrollFactor.set();
		blackOverlay.cameras = [camHUD];
		play.add(blackOverlay);
	}

	function applyBlends()
	{
		for (name in ['light', 'lightGlitch', 'downpourLight', 'flowersglitch', 'flowersDownpour'])
			p(name).blend = BlendMode.ADD;
	}

	// ------------------------------------------------------------------ camaras y shaders (modchart.hx, basement.hx)
	override function buildStageShaders()
	{
		if (!ClientPrefs.data.shaders) return;
		glitchShader = makeShader('bikini-glitching', ['AMT' => 0.0, 'iTime' => 0.0, 'SPEED' => 0.0]);
		pixelShader = makeShader('bikini-isaacPixelate', ['strength' => 1.0]);
		fishEye = makeShader('bikini-fishEye', ['intensity' => 0.08, 'zoom' => 1.0]);
		stageGameShaders.push(pixelShader);
	}

	/** bgCam y notesCam: por debajo de camGame, con sus mismos filtros (notesCam, ademas, el fishEye). */
	function setupCameras()
	{
		bgCam = new FlxCamera();
		notesCam = new FlxCamera();
		bgCam.bgColor = notesCam.bgColor = FlxColor.TRANSPARENT;
		var list:Array<FlxCamera> = FlxG.cameras.list.copy();
		for (cam in list) FlxG.cameras.remove(cam, false);
		FlxG.cameras.add(bgCam, false);
		FlxG.cameras.add(notesCam, false);
		for (cam in list) FlxG.cameras.add(cam, cam == camGame);
		camGame.bgColor = FlxColor.TRANSPARENT;
		copyFilters();
		for (name in ['bg_glitch', 'lightGlitch', 'flowersglitch']) p(name).cameras = [bgCam];
	}

	override function refreshFilters()
	{
		super.refreshFilters();
		copyFilters();
	}

	function copyFilters()
	{
		if (bgCam == null) return;
		var filters:Array<openfl.filters.BitmapFilter> = camGame.filters != null ? camGame.filters.copy() : [];
		bgCam.filters = filters.length > 0 ? filters : null;
		var withFish:Array<openfl.filters.BitmapFilter> = filters.copy();
		if (fishEye != null) withFish.push(new openfl.filters.ShaderFilter(fishEye));
		notesCam.filters = withFish.length > 0 ? withFish : null;
	}

	function applyGlitch(spr:FlxSprite)
	{
		if (glitchShader != null && spr != null) spr.shader = glitchShader;
	}

	// ------------------------------------------------------------------ HUD (hud.hx)
	function setupHud()
	{
		play.healthBar.visible = false;
		play.iconP1.visible = play.iconP2.visible = false;
		degradado = new FlxSprite().loadGraphic(Paths.image(DIR + 'degradado'));
		degradado.scale.set(DEGRADADO_SCALE, DEGRADADO_SCALE); // el script la guarda a 1/8 (115 -> 2 MB)
		degradado.updateHitbox();
		degradado.cameras = [camHUD];
		degradado.screenCenter();
		degradado.y += ClientPrefs.data.downScroll ? degradado.height / 2 : -degradado.height / 2;
		degradado.antialiasing = ClientPrefs.data.antialiasing;
		play.add(degradado);
		createHearts(35, FlxG.height - 45, 5);
	}

	function createHearts(x:Float, y:Float, scale:Float)
	{
		if (play.cardHud != null) play.cardHud.lift = y > 360 ? 56 : 0; // las cartas y los objetos, encima de los corazones
		for (i in 0...5)
		{
			var heart:FlxSprite = new FlxSprite().loadGraphic(Paths.image(HUD + '1'));
			heart.cameras = [camHUD];
			heart.scale.set(scale, scale);
			heart.x = x + i * heart.width * (scale / 1.25);
			heart.y = y;
			heart.antialiasing = false;
			addUnderHud(heart);
			hearts.push(heart);
			heartState.push('1');
		}
	}

	function killHearts()
	{
		for (heart in hearts)
		{
			play.remove(heart, true);
			heart.destroy();
		}
		hearts = [];
		heartState = [];
	}

	function updateHearts()
	{
		var current:Float = (play.health / 2) * hearts.length;
		var alpha:Float = play.playerStrums.members.length > 0 ? play.playerStrums.members[0].alpha : 1;
		for (i in 0...hearts.length)
		{
			var heart:FlxSprite = hearts[i];
			heart.alpha = alpha;
			var value:Float = current - i;
			var state:String = value >= 1 ? '1' : (value >= 0.5 ? '0_5' : '0');
			if (state != heartState[i])
			{
				heartState[i] = state;
				heart.loadGraphic(Paths.image(HUD + state));
			}
		}
	}

	function createGameplayHud()
	{
		for (name in ['hud_d6', 'hud_map', 'hud_d6_red', 'hud_map_red'])
		{
			var spr:FlxSprite = new FlxSprite(name.startsWith('hud_d6') ? 40 : FlxG.width - 130, name.startsWith('hud_d6') ? 100 : 80);
			spr.frames = Paths.getSparrowAtlas(HUD + name);
			spr.animation.addByPrefix('anim', name, 24, true);
			spr.animation.play('anim');
			spr.cameras = [camHUD];
			spr.scale.set(3, 3);
			spr.antialiasing = false;
			spr.alpha = 0;
			play.insert(0, spr); // como el mod: detras de todo lo de camHUD
			gameplayHud.set(name, spr);
		}
	}

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		if (!activateCamZoom) zooming = false;
		super.update(elapsed);
		loader.update();
		// basement.hx: los textos arriba a la izquierda
		hud.accuracyTxt.setPosition(20, 20);
		hud.missesTxt.setPosition(20, 45);
		hud.scoreTxt.setPosition(20, 70);
		if (glitchShader != null)
		{
			glitchTimer += elapsed;
			if (glitchTimer >= glitchWait)
			{
				glitchTimer = 0;
				glitchShader.setFloat('AMT', glitchValues[FlxG.random.int(0, glitchValues.length - 1)]);
			}
		}
		if (pixelShader != null) pixelShader.setFloat('strength', pixelStrength);
		moveColumns(elapsed);
		updateDecoNotes(elapsed);
		if (battleActive) updateBattle(elapsed);
		// Isaac angel en la strumline del jugador: tras cantar vuelve al idle como BF con botplay
		if (coloredSings && colored.getAnimationName().startsWith('sing') && colored.holdTimer > Conductor.stepCrochet * 0.0011 * colored.singDuration)
			colored.dance();
	}

	/** basement.hx: desde el paso 2788 hasta el 2908 Isaac angel ("colored") esta en la strumline del jugador y canta con el. */
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (!coloredSings || note.noAnimation) return;
		var base:String = play.singAnimations[note.noteData % 4];
		var anim:String = base + note.animSuffix;
		if (!colored.hasAnimation(anim)) anim = base;
		if (!colored.hasAnimation(anim)) return;
		colored.specialAnim = false;
		colored.playAnim(anim, true);
		colored.holdTimer = 0;
	}

	override function beatHit()
	{
		super.beatHit();
		if (coloredSings && !colored.specialAnim && !colored.getAnimationName().startsWith('sing') && curBeat % colored.danceEveryNumBeats == 0)
			colored.dance();
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		// la strumline del rival va oculta en el chart (visible: false): ni sus flechas ni sus notas
		hideRival();
		if (!activateCamZoom) zooming = false;
		if (bgCam != null)
		{
			bgCam.scroll.copyFrom(camGame.scroll);
			bgCam.zoom = camGame.zoom;
			notesCam.scroll.copyFrom(camGame.scroll);
			notesCam.zoom = camGame.zoom;
		}
		updateHearts();
	}

	/** modchart.hx copia el golpe de zoom en la camara del fondo; en la de las notas decorativas, no. */
	override function bopCams():Array<FlxCamera>
		return bgCam != null ? [camGame, bgCam] : [camGame];

	// ------------------------------------------------------------------ columnas del POV (bucle vertical)
	var columnHeight:Float = 0;
	var skySpeed:Float = 1000;

	function moveColumns(elapsed:Float)
	{
		var izq:Array<FlxSprite> = [p('columnaIzq1'), p('columnaIzq2')];
		var der:Array<FlxSprite> = [p('columnaDer1'), p('columnaDer2')];
		if (!izq[0].exists) return;
		if (columnHeight == 0)
		{
			// skyLayers del mod: la segunda, una altura por debajo
			for (list in [izq, der])
			{
				var h:Float = list[0].frameHeight * list[0].scale.y;
				list[1].y = list[0].y + h;
			}
			columnHeight = 1;
		}
		var layers:Array<Array<FlxSprite>> = [izq, der];
		for (index in 0...2)
		{
			var list:Array<FlxSprite> = layers[index];
			var speed:Float = skySpeed * (index == 0 ? 1 : -1);
			var limit:Float = index == 0 ? -3500 : 0;
			var h:Float = list[0].frameHeight * list[0].scale.y;
			for (spr in list) spr.y += speed * elapsed;
			for (spr in list)
			{
				if (speed < 0) { if (spr.y + h < -h + limit) spr.y += h * list.length; }
				else if (spr.y > FlxG.height + h + limit) spr.y -= h * list.length;
			}
		}
	}

	// ------------------------------------------------------------------ notas decorativas (modchart.hx)
	function updateDecoNotes(elapsed:Float)
	{
		if (notesEffect)
			for (note in play.notes.members)
			{
				if (note == null || !note.alive || note.mustPress || note.extraData.exists('suDeco')) continue;
				note.extraData.set('suDeco', true);
				var spr:FlxSprite = new FlxSprite(3280, [800, 600, 400, 200][note.noteData % 4]);
				spr.loadGraphic(Paths.image(DIR + 'nota' + FlxG.random.int(1, 6)));
				spr.scale.set(1.3, 1.3);
				spr.antialiasing = ClientPrefs.data.antialiasing;
				spr.cameras = [notesCam];
				applyGlitch(spr);
				play.add(spr);
				decoNotes.push(spr);
			}
		var i:Int = decoNotes.length - 1;
		while (i >= 0)
		{
			var spr:FlxSprite = decoNotes[i];
			spr.x -= 2000 * elapsed;
			if (spr.x <= 200)
			{
				play.remove(spr, true);
				spr.destroy();
				decoNotes.splice(i, 1);
			}
			i--;
		}
	}

	// ------------------------------------------------------------------ batalla (battle.hx)
	function startBattle()
	{
		battleActive = true;
		singing = false;
		playerX = -1240;
		playerY = 1530;
		velX = velY = 0;
	}

	function endBattle()
	{
		battleActive = false;
		singing = true;
		boyfriend.stunned = false;
	}

	function updateBattle(elapsed:Float)
	{
		iFrames = iFrames > 0 ? iFrames - elapsed : 0;
		// sin cantar, las flechas mueven a Isaac: no son notas (sin "ghost tapping" serian fallos)
		boyfriend.stunned = !singing;

		var moveX:Int = 0;
		var moveY:Int = 0;
		if (!singing && !play.paused)
		{
			var c:Controls = Controls.instance;
			var left:Bool = c.pressed('soul_left');
			var right:Bool = c.pressed('soul_right');
			var up:Bool = c.pressed('soul_up');
			var down:Bool = c.pressed('soul_down');
			if (left || right || up || down) manualMove = true;
			if (play.autoMechanics && !manualMove && !noDodge)
			{
				var steer:Array<Int> = botSteer();
				moveX = steer[0];
				moveY = steer[1];
			}
			else
			{
				if (left) moveX -= 1;
				if (right) moveX += 1;
				if (up) moveY -= 1;
				if (down) moveY += 1;
			}
		}
		if (moveX != 0 || moveY != 0)
		{
			var mod:Float = Math.sqrt(moveX * moveX + moveY * moveY);
			velX += (moveX / mod) * ACCEL * elapsed;
			velY += (moveY / mod) * ACCEL * elapsed;
		}
		var damp:Float = Math.pow(singing ? 0.05 : FRICTION, elapsed);
		velX *= damp;
		velY *= damp;

		playerX += velX * elapsed;
		collide(true, elapsed);
		playerY += velY * elapsed;
		collide(false, elapsed);
		setCnPos(boyfriend, playerX - 380, playerY - 500);

		updateAttacks(elapsed);
		for (atk in attacks)
			if (atk.rect != null && overlaps(playerX, playerY, HIT_W, HIT_H, atk.rect)) hurt();

		if (singing || iFrames > 0) return;
		// el mod pone "moveleft" al ir a la derecha (alli Isaac sale volteado); aqui se veia al reves (revision del usuario)
		var anim:String = moveY == -1 ? 'moveup' : (moveY == 1 ? 'movedown' : (moveX == 1 ? 'moveright' : (moveX == -1 ? 'moveleft' : 'idle')));
		if (boyfriend.getAnimationName() != anim) boyfriend.playAnim(anim);
	}

	/**
	 * Botplay: va al punto libre mas cercano (fuera de toda fila o columna avisada) y suelta antes de llegar (con este
	 * rozamiento la velocidad cae a 1/e en 0,17 s).
	 */
	function botSteer():Array<Int>
	{
		if (targetX == null || !safe(targetX, targetY, 40) || (attacks.length > 0 && !safe(playerX, playerY, 30) && !safe(targetX, targetY, 40)))
			pickTarget();
		if (targetX == null) return [0, 0];
		var out:Array<Int> = [0, 0];
		var dx:Float = targetX - playerX;
		var dy:Float = targetY - playerY;
		var stopX:Float = Math.abs(velX) / 5.8 + 12;
		var stopY:Float = Math.abs(velY) / 5.8 + 12;
		if (Math.abs(dx) > stopX) out[0] = dx > 0 ? 1 : -1;
		if (Math.abs(dy) > stopY) out[1] = dy > 0 ? 1 : -1;
		if (out[0] == 0 && out[1] == 0 && safe(playerX, playerY, 30)) targetX = targetY = null;
		return out;
	}

	function pickTarget()
	{
		if (safe(playerX, playerY, 40))
		{
			targetX = targetY = null;
			return;
		}
		targetX = targetY = null;
		for (margin in [60.0, 30.0, 8.0])
		{
			var best:Float = Math.POSITIVE_INFINITY;
			var gx:Float = -1920;
			while (gx <= -600)
			{
				var gy:Float = 1140;
				while (gy <= 1890)
				{
					if (safe(gx, gy, margin) && clearPath(gx, gy))
					{
						var d:Float = (gx - playerX) * (gx - playerX) + (gy - playerY) * (gy - playerY);
						if (d < best)
						{
							best = d;
							targetX = gx;
							targetY = gy;
						}
					}
					gy += 30;
				}
				gx += 30;
			}
			if (targetX != null) return;
		}
	}

	/** El camino recto hasta (x, y) no cruza una fila o columna que golpea ya o esta a punto (la que se pisa, si: se sale de ella). */
	function clearPath(x:Float, y:Float):Bool
	{
		for (atk in attacks)
		{
			if (atk.warning && atk.timer > 0.35) continue;
			if (atk.isRow)
			{
				var half:Float = atk.height / 2 + HIT_H / 2;
				if (Math.abs(playerY - atk.position) < half) continue;
				if (Math.min(playerY, y) < atk.position + half && Math.max(playerY, y) > atk.position - half) return false;
			}
			else
			{
				var half:Float = atk.width / 2 + HIT_W / 2;
				if (Math.abs(playerX - atk.position) < half) continue;
				if (Math.min(playerX, x) < atk.position + half && Math.max(playerX, x) > atk.position - half) return false;
			}
		}
		return true;
	}

	/** Fuera de toda fila o columna que golpea ya o va a golpear en menos de 0,55 s (las recien avisadas, despues). */
	function safe(x:Float, y:Float, margin:Float):Bool
	{
		for (atk in attacks)
		{
			if (atk.warning && atk.timer > 0.55) continue;
			if (atk.isRow && Math.abs(y - atk.position) < atk.height / 2 + HIT_H / 2 + margin) return false;
			if (!atk.isRow && Math.abs(x - atk.position) < atk.width / 2 + HIT_W / 2 + margin) return false;
		}
		return true;
	}

	function hurt()
	{
		if (iFrames > 0) return;
		if (play.cpuControlled && !manualMove)
		{
			var info:Array<String> = [for (atk in attacks) (atk.isRow ? 'R' : 'C') + Math.round(atk.position) + (atk.warning ? 'w' : 's') + Math.round(atk.timer * 100)];
			trace('SU golpe al bot en ' + Math.round(playerX) + ',' + Math.round(playerY) + ' v ' + Math.round(velX) + ',' + Math.round(velY)
				+ ' meta ' + targetX + ',' + targetY + ' ' + info.join(' '));
		}
		iFrames = 0.5;
		boyfriend.playAnim('hurt', true);
		play.attackHits++; // la mision cuenta el golpe aunque una carta lo pare
		// cartas (docs/specs/cards.md, "Vidas propias"): los ataques de la sala son lo que no hay que tocar (carta azul: nada),
		// la roja quita su 5 % (healthLoss) y la cafe para el golpe que dejaria sin corazones
		if (cardLife.poison(1) == 0) return;
		var loss:Float = HURT_DAMAGE * play.healthLoss * backend.CardLife.roll(); // carta amarilla: nada, normal o el doble
		if (loss <= 0) return;
		if (play.health - loss <= 0.0001 && cardLife.savesLife()) return;
		play.health -= loss;
	}

	inline function overlaps(x:Float, y:Float, w:Float, h:Float, r:Array<Float>):Bool
		return !(x + w / 2 <= r[0] - r[2] / 2 || x - w / 2 >= r[0] + r[2] / 2 || y + h / 2 <= r[1] - r[3] / 2 || y - h / 2 >= r[1] + r[3] / 2);

	function collide(horizontal:Bool, elapsed:Float)
	{
		for (wall in WALLS)
		{
			if (!overlaps(playerX, playerY, HIT_W, HIT_H, wall)) continue;
			var vel:Float = horizontal ? velX : velY;
			if (vel == 0) continue;
			var steps:Int = Math.ceil(Math.abs(vel * elapsed));
			for (i in 0...steps)
			{
				if (!overlaps(playerX, playerY, HIT_W, HIT_H, wall)) break;
				if (horizontal) playerX -= vel / Math.abs(vel);
				else playerY -= vel / Math.abs(vel);
			}
			if (horizontal) velX = 0;
			else velY = 0;
		}
	}

	function spawnAttack(isRow:Bool)
	{
		var position:Float = isRow ? playerY : playerX;
		var visual:FlxSprite = new FlxSprite();
		var name:String = isRow ? 'alerta_columna_horizontal' : 'alerta_columna_vertical';
		visual.frames = Paths.getSparrowAtlas(HUD + name);
		visual.animation.addByPrefix('alert', isRow ? 'alertacolumnahorizontal' : 'alertacolumnavertical', 24, true);
		visual.animation.play('alert');
		visual.antialiasing = ClientPrefs.data.antialiasing;
		var w:Float = visual.width;
		var h:Float = visual.height;
		visual.x = (isRow ? ORIGIN_X : position) - w / 2;
		visual.y = (isRow ? position : ORIGIN_Y) - h / 2;
		play.add(visual);
		attacks.push({isRow: isRow, position: position, visual: visual, glitch: null, timer: 0.75, warning: true, rect: null,
			width: w, height: h});
		if (play.autoMechanics && !manualMove) pickTarget();
	}

	function updateAttacks(elapsed:Float)
	{
		var i:Int = attacks.length - 1;
		while (i >= 0)
		{
			var atk:Attack = attacks[i];
			atk.timer -= elapsed;
			if (atk.timer <= 0)
			{
				if (atk.warning)
				{
					removeSprite(atk.visual);
					atk.visual = null;
					atk.rect = [atk.isRow ? ORIGIN_X : atk.position, atk.isRow ? atk.position : ORIGIN_Y, atk.width, atk.height];
					var g:FlxSprite = new FlxSprite();
					g.frames = Paths.getSparrowAtlas(HUD + 'glitch_attack');
					g.animation.addByPrefix('attack', 'glitchattack', 24, true);
					g.animation.play('attack');
					g.antialiasing = ClientPrefs.data.antialiasing;
					g.angle = atk.isRow ? 0 : 90;
					g.x = atk.rect[0] - g.width / 2;
					g.y = atk.rect[1] - g.height / 2;
					play.add(g);
					FlxG.sound.play(Paths.sound('bikini/glitch' + FlxG.random.int(1, 3)), 0.75);
					atk.glitch = g;
					atk.warning = false;
					atk.timer = 0.3;
				}
				else
				{
					removeSprite(atk.glitch);
					attacks.splice(i, 1);
				}
			}
			i--;
		}
	}

	function removeSprite(spr:FlxSprite)
	{
		if (spr == null) return;
		play.remove(spr, true);
		spr.destroy();
	}

	function clearAttacks()
	{
		for (atk in attacks)
		{
			removeSprite(atk.visual);
			removeSprite(atk.glitch);
		}
		attacks = [];
	}

	/** La capa negra. Corta el fundido que quede a medias: con un tirón (al entrar a mitad, sobre todo) el de ir a negro acababa después del de volver, y se quedaba en negro. */
	function fade(alpha:Float, time:Float)
	{
		FlxTween.cancelTweensOf(blackOverlay);
		FlxTween.tween(blackOverlay, {alpha: alpha}, time);
	}

	// ------------------------------------------------------------------ pasos
	function requestPhases(step:Int)
	{
		for (i in 0...PHASES.length)
		{
			if (requested.contains(i)) continue;
			var need:Int = PHASES[i][1];
			if (need > 0 && step >= need - LEAD_STEPS)
			{
				requested.push(i);
				loader.request(phaseKeys(PHASES[i][0]));
			}
		}
	}

	override function songStep(step:Int)
	{
		requestPhases(step);
		for (phase in PHASES)
		{
			if (phase[1] == step && step > 0) loadPhase(phase[0]);
			if (phase[2] == step) freePhase(phase[0], phase[0] == 'A' ? 'G' : null); // la mosca sigue en el glitch
		}
		if (ATTACK_STEPS.exists(step) && battleActive)
			for (isRow in ATTACK_STEPS.get(step)) spawnAttack(isRow);
		switch (step)
		{
			case 0:
				camGame.target = null;
				camGame.zoom = 1;
				camGame.scroll.set(1100, 600);
			case 1:
				FlxTween.tween(camGame, {zoom: 0.5}, 3.25, {ease: FlxEase.quartInOut});
				fade(0, 3.5);
				FlxTween.num(1, 0, 3.5, {ease: FlxEase.quadInOut}, function(v:Float) pixelStrength = v);
			case 32:
				camGame.target = play.camFollow;
			case 284:
				activateCamZoom = false;
				FlxTween.tween(camGame, {zoom: 0.9}, 3.5, {ease: FlxEase.quartInOut});
			case 320:
				camGame.zoom = 0.7;
			case 324:
				camGame.zoom = 0.6;
				FlxTween.tween(camGame, {zoom: 0.55}, 0.5, {ease: FlxEase.expoIn});
			case 328:
				p('fly').cameras = [bgCam];
				activateCamZoom = zooming = true;
				p('bg_glitch').alpha = 1;
				p('lightGlitch').alpha = 0.5;
				p('front_glitch').alpha = 1;
				for (name in ['bg_basement', 'front', 'light']) p(name).alpha = 0;
				applyGlitch(p('bg_glitch'));
			case 332:
				for (name in ['bg_basement', 'front', 'light']) p(name).kill();
			case 452, 708:
				camGame.target = null;
				FlxTween.tween(camGame.scroll, {x: 710, y: 475}, 0.75, {ease: FlxEase.quartInOut});
			case 456:
				camGame.target = play.camFollow;
				glitchWait = 0.08;
				var flowers:FlxSprite = p('flowersglitch');
				flowers.y -= 200;
				FlxTween.tween(flowers, {alpha: 0.5, y: flowersBaseY}, 1, {ease: FlxEase.expoOut});
				applyGlitch(flowers);
			case 700:
				notesEffect = true;
			case 712:
				glitchValues = [0.01, 0.1, 0.2, 0.3, 0.4];
				camGame.target = play.camFollow;
			case 922:
				FlxTween.cancelTweensOf(p('fly'));
				FlxTween.tween(p('bg_glitch'), {alpha: 0, y: p('bg_glitch').y + 400}, 1, {ease: FlxEase.quartIn});
				FlxTween.tween(p('lightGlitch'), {alpha: 0, y: p('lightGlitch').y + 100}, 0.9, {ease: FlxEase.quartIn});
				FlxTween.tween(p('front_glitch'), {alpha: 0, y: p('front_glitch').y + 500}, 1.3, {ease: FlxEase.quartIn});
				FlxTween.tween(p('fly'), {alpha: 0, y: p('fly').y + 500}, 1, {ease: FlxEase.quartIn});
				FlxTween.tween(p('flowersglitch'), {alpha: 0, y: p('flowersglitch').y + 1000}, 1, {ease: FlxEase.quartIn});
				FlxTween.tween(p('transitionBG'), {alpha: 1}, 2);
			case 940:
				notesEffect = false;
				glitchValues = [0.01, 0.3, 0.5, 0.7, 1, 2];
			case 971:
				downpour(1, true);
			case 972:
				setCnPos(dad, 821, 480);
				p('transitionBG').alpha = 0;
				camGame.scroll.set(921, 550);
			case 974:
				setCnScale(dad, 4);
				setCnPos(dad, 750, 720);
				addCamOffset(dad, -700, -450);
			case 1090:
				glitchValues = [0.01, 0.05, 0.1, 0.15, 0.2];
			case 1096:
				for (name in ['downpourWalls', 'downpourFloor', 'reflection', 'ripple', 'rain1', 'rain2']) applyGlitch(p(name));
			case 1352:
				applyGlitch(dad);
			case 1477:
				downpour(0, true);
				camGame.target = null;
				boyfriend.alpha = 0;
			case 1478:
				camGame.scroll.set(421, -1778);
				for (name in ['columnaDer1', 'columnaIzq1', 'columnaDer2', 'columnaIzq2', 'povBg']) p(name).alpha = 1;
				boyfriend.alpha = 0;
			case 1479:
				boyfriend.alpha = 0;
			case 1488:
				povIsaacBaseX = boyfriend.x;
				povCrisBaseX = dad.x;
				boyfriend.x -= 1800;
				boyfriend.alpha = 1;
			case 1510, 1608, 1668:
				FlxTween.tween(boyfriend, {x: povIsaacBaseX}, 1, {ease: FlxEase.quartInOut});
				FlxTween.tween(dad, {x: povCrisBaseX + 1800}, 1, {ease: FlxEase.quartInOut});
				if (step != 1510) boyfriend.x = povIsaacBaseX - 1800;
			case 1540, 1580, 1638:
				dad.x = povCrisBaseX - 1800;
				var t:Float = step == 1580 ? 0.5 : 1;
				FlxTween.tween(dad, {x: povCrisBaseX}, t, {ease: FlxEase.quartInOut});
				FlxTween.tween(boyfriend, {x: povIsaacBaseX + 1800}, t, {ease: FlxEase.quartInOut});
			case 1560:
				boyfriend.x = povIsaacBaseX - 1800;
				FlxTween.tween(boyfriend, {x: povIsaacBaseX}, 0.75, {ease: FlxEase.quartInOut});
				FlxTween.tween(dad, {x: povCrisBaseX + 1800}, 0.75, {ease: FlxEase.quartInOut});
			case 1728:
				fade(1, 0.7);
				FlxTween.num(0, 1, 0.7, {ease: FlxEase.quadInOut}, function(v:Float) pixelStrength = v);
			case 1740:
				camGame.target = null;
				camGame.scroll.set(-1950, 1200);
			case 1745:
				createGameplayHud();
				gameplayHud.get('hud_d6').alpha = gameplayHud.get('hud_map').alpha = 1;
				killHearts();
				createHearts(150, 45, 3);
			case 1752:
				p('pixelBasement').alpha = 1;
				fade(0, 1.5);
				FlxTween.num(1, 0, 1.5, {ease: FlxEase.quadInOut}, function(v:Float) pixelStrength = v);
				for (txt in [hud.accuracyTxt, hud.missesTxt, hud.scoreTxt]) txt.alpha = 0;
				startBattle();
			case 1800:
				FlxTween.tween(p('arrowsWarning'), {alpha: 0}, 1);
			case 1814, 1942, 2068:
				singing = true;
			case 1896, 2008, 2136:
				singing = false;
			case 2200:
				p('pixelBasement').alpha = 0;
				p('pixelEvil').alpha = 1;
				gameplayHud.get('hud_d6').alpha = gameplayHud.get('hud_map').alpha = 0;
				gameplayHud.get('hud_d6_red').alpha = gameplayHud.get('hud_map_red').alpha = 1;
			case 2250:
				whiteOverlay = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
				whiteOverlay.scale.set(FlxG.width, FlxG.height);
				whiteOverlay.updateHitbox();
				whiteOverlay.scrollFactor.set();
				whiteOverlay.alpha = 0;
				whiteOverlay.cameras = [camHUD];
				play.add(whiteOverlay);
			case 2256:
				FlxTween.tween(whiteOverlay, {alpha: 0.5}, 1);
			case 2264:
				endBattle();
				for (spr in gameplayHud) spr.alpha = 0;
				killHearts();
				notResponding = new FlxSprite().loadGraphic(Paths.image(HUD + 'not_responding'));
				notResponding.scrollFactor.set();
				notResponding.screenCenter();
				notResponding.alpha = 0;
				notResponding.cameras = [camHUD];
				play.add(notResponding);
				FlxTween.cancelTweensOf(blackOverlay);
				blackOverlay.alpha = 1;
				FlxTween.tween(notResponding, {alpha: 1}, 0.07);
			case 2268:
				fade(1, 1.5);
				FlxTween.tween(notResponding, {alpha: 0}, 1.5);
				if (whiteOverlay != null) FlxTween.tween(whiteOverlay, {alpha: 0}, 1.5);
			case 2288:
				camGame.target = play.camFollow;
				p('voidBg').alpha = 1;
				p('isaacShadow').alpha = 1;
			case 2293:
				removeSprite(notResponding);
				notResponding = null;
				p('feathers').alpha = 0;
			case 2298:
				p('pixelBasement').kill();
				p('pixelEvil').alpha = 0;
				clearAttacks();
				for (spr in gameplayHud) removeSprite(spr);
				gameplayHud.clear();
			case 2300:
				fade(0, 1);
			case 2506:
				baseVoidX = camGame.scroll.x;
				camGame.target = null;
				FlxTween.tween(camGame.scroll, {x: camGame.scroll.x + 300}, 1.5, {ease: FlxEase.quartInOut});
				showLine(3, 'meatboyShadow');
			case 2990: // poco antes del "steam" (268 s)
				#if VIDEOS_ALLOWED
				if (bgVideo.load(Paths.video('steamunlocked/bg'), [':input-repeat=65535']))
				{
					bgVideo.volumeAdjust = 0;
					bgVideo.play();
					bgVideo.visible = true;
				}
				#end
			case 2604:
				FlxTween.tween(camGame.scroll, {x: camGame.scroll.x - 600}, 1.5, {ease: FlxEase.quartInOut});
				showLine(4, 'castleShadow');
			case 2648:
				showLine(5, null);
				FlxTween.tween(camGame.scroll, {x: camGame.scroll.x - 1000}, 1.5, {ease: FlxEase.quartInOut});
			case 2678:
				FlxTween.tween(camGame.scroll, {x: baseVoidX}, 1.5, {ease: FlxEase.quartInOut});
			case 2690:
				activateCamZoom = false;
				FlxTween.tween(camGame.scroll, {y: camGame.scroll.y - 700}, 4, {ease: FlxEase.quartOut});
				FlxTween.tween(camGame, {zoom: 0.18}, 4, {ease: FlxEase.quartOut});
			case 2696:
				FlxTween.tween(p('tijuana'), {alpha: 1}, 1);
			case 2788:
				coloredSings = true;
				FlxTween.tween(camGame, {zoom: 0.35}, 4, {ease: FlxEase.quadInOut});
				FlxTween.tween(camGame.scroll, {y: camGame.scroll.y + 700}, 4, {ease: FlxEase.quartOut});
				FlxTween.tween(p('tijuana'), {alpha: 0}, 2);
			case 2790:
				for (line in [3, 4]) if (lineChars.get(line) != null) FlxTween.tween(lineChars.get(line), {alpha: 0}, 3);
				FlxTween.tween(p('meatboyShadow'), {alpha: 0}, 3);
				FlxTween.tween(p('castleShadow'), {alpha: 0}, 3);
			case 2799:
				FlxTween.tween(boyfriend, {alpha: 0}, 3);
				FlxTween.tween(colored, {alpha: 1}, 3);
			case 2840:
				var feathers:FlxSprite = p('feathers');
				feathers.alpha = 1;
				feathers.animation.play('idle', true);
				if (colored.hasAnimation('wings'))
				{
					colored.playAnim('wings', true);
					colored.specialAnim = true; // el idle del pulso no la corta (cantar si)
				}
				FlxTween.tween(p('isaacShadow'), {alpha: 0}, 2);
			case 2874:
				FlxTween.tween(camGame.scroll, {y: camGame.scroll.y - 1000}, 1.5, {ease: FlxEase.expoIn});
				var dy:Float = degradado.height / 1.5;
				FlxTween.tween(degradado, {y: degradado.y + (ClientPrefs.data.downScroll ? -dy : dy)}, 2);
			case 2904:
				p('voidBg').alpha = 0;
				degradado.alpha = 0;
			case 2908:
				FlxTween.cancelTweensOf(blackOverlay);
				blackOverlay.alpha = 0;
				coloredSings = false; // el mod solo lo saca de la strumline: Isaac angel sigue ahi
			case 3077:
				camGame.target = play.camFollow;
				activateCamZoom = zooming = true;
			case 3092:
				createHearts(35, FlxG.height - 45, 5);
				for (txt in [hud.accuracyTxt, hud.missesTxt, hud.scoreTxt]) txt.alpha = 1;
			case 3501, 3513, 3876:
				setCnScale(dad, 1.25);
				setCnPos(dad, 1666, 1300);
			case 3587:
				redTint.alpha = 0.5;
				activateCamZoom = zooming = true;
				setCnPos(dad, 1666, 1300);
				glitchValues = [0.01, 0.1, 0.5, 0.75, 1, 2, 3];
				glitchTimer = 0.02;
				downpour(1);
				#if VIDEOS_ALLOWED
				stopBgVideo();
				#end
			case 3752:
				setCnScale(dad, 1.25);
			case 3875:
				new FlxTimer().start(0.06, function(_)
				{
					setCnScale(dad, 1.25);
					setCnPos(dad, 1666, 1300);
				});
			case 3880:
				// en el mod el paso va antes que el cambio de personaje de ese mismo instante: le toca al Bob roto, no al que entra
				if (dad.curCharacter == 'su-cristobal2glitch') applyGlitch(dad);
				else if (glitchShader != null) charShaders.set('su-cristobal2glitch', glitchShader);
			case 3940:
				downpour(0.001);
			case 3944:
				downpour(1);
		}
	}

	/** Meat Boy, el castillo o Galaga (y su sombra) aparecen. */
	function showLine(line:Int, shadow:String)
	{
		var char:Character = lineChars.get(line);
		if (char != null) FlxTween.tween(char, {alpha: 1}, 1);
		if (shadow != null) FlxTween.tween(p(shadow), {alpha: 1}, 1);
	}

	/** La lluvia (downpour): todas sus capas a ese alfa (la luz, a la mitad). */
	function downpour(alpha:Float, flowers:Bool = false)
	{
		for (name in ['downpourWalls', 'downpourFloor', 'reflection', 'ripple', 'rain1', 'rain2', 'rainImpact', 'downpourColumn'])
			p(name).alpha = alpha;
		p('downpourLight').alpha = alpha == 1 ? 0.5 : alpha;
		if (flowers) p('flowersDownpour').alpha = alpha; // las flores solo en la primera lluvia (pasos 971-1477)
	}

	#if VIDEOS_ALLOWED
	function stopBgVideo()
	{
		if (bgVideo == null) return;
		bgVideo.stop();
		bgVideo.visible = false;
	}
	#end

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		#if VIDEOS_ALLOWED
		if (bgVideo != null && bgVideo.visible)
		{
			if (Std.isOfType(SubState, GameOverSubstate)) stopBgVideo();
			else bgVideo.pause();
		}
		#end
	}

	override function closeSubState()
	{
		super.closeSubState();
		#if VIDEOS_ALLOWED
		if (bgVideo != null && bgVideo.visible) bgVideo.resume();
		#end
	}

	override function destroy()
	{
		if (loader != null) loader.destroy();
		loader = null;
		#if VIDEOS_ALLOWED
		bgVideo = null;
		#end
		super.destroy();
	}
}
