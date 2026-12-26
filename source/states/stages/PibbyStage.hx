package states.stages;

import flixel.FlxObject;
import flixel.tweens.FlxEase.EaseFunction;
import openfl.filters.ShaderFilter;
import openfl.filters.BitmapFilter;
import objects.Character;
import objects.Note;
import objects.StrumNote;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Pibby: Apocalypse (carpeta de mod de Psych Engine 0.7, todo en Lua). Escenario "pibby-lab" (su `lab`): Suffering
 * Siblings (tools/ports/pibby.py). Aqui va lo que hacian, juntos, sus Lua:
 *  - stages/lab.lua: el suelo, la oscuridad y la luz de la lampara (delante de los personajes, a x6) que parpadean sin
 *    parar (0,3 s de tween y 0,4 s entre uno y otro) y se balancean con la cancion; el negro del principio y las
 *    franjas de cine (Move1/Move2 en el HUD, Move1B/Move2B encima de todo).
 *  - scripts/ globales: la camara se inclina 1,5 grados hacia donde canta el que esta enfocado (Pibby apocalypse base),
 *    las flechas del rival con el sombreador NewGlitch2 temblando cada paso (opponentGlitchNote), los iconos en el centro
 *    con su glitch cuando van perdiendo (iconMiddle, Icon Glitch), lo que quita cada nota del rival (0,010 + 0,015, y
 *    0,015 mas en las "Both Char Sing"), el zoom y el temblor con notas dobles (camZoom, camshake), el texto de la
 *    puntuacion que se ladea y cambia de color (scoreMove), las espadas (mechanicFinnHard: 3 "Dodge Note" falladas =
 *    muerte; cada 5 "Attack Note" se perdona una) y el glitch de Finn y Jake en las "Glitch Note" (glitchColor).
 *  - custom_notetypes: Jake canta las "Second Char Sing/Glitch" y "Both Char Sing"; las "Duet" las canta tambien Pibby;
 *    "Dodge Note" (espada, quita 0,25 al fallarla) y "Attack Note" (bala) con sus animaciones de esquivar y disparar;
 *    "Glitch Note" mueve las flechas del rival al azar y sacude las camaras.
 *  - data/suffering-siblings/: la cuenta atras propia (couldown), la barra de iconos (healtbar), los iconos de Pibby y
 *    Jake (add2Icon), la camara que sigue al que canta y se asoma hacia su flecha (camMovement), las fuentes, los
 *    sombreadores de camara (Apocalypse shader: aberracion cromatica y desenfoque radial al azar con las notas del
 *    rival), Jake (Jake.lua), sus eventos "Ansfoxy" (events.lua) y los zooms por paso y pulso (script.lua).
 * El orden en que el mod corria sus Lua decide quien gana con el zoom de reposo; esta clase lo respeta (ver
 * updateZoom). Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
@:access(objects.Bar)
class PibbyStage extends BaseStage
{
	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	// escenario
	var bg0:FlxSprite;
	var bg1:FlxSprite;
	var bg2:FlxSprite;
	var bg3:FlxSprite;
	var lightTween:Bool;
	var black:FlxSprite;
	var gameCover:FlxSprite;
	var move1:FlxSprite;
	var move2:FlxSprite;
	var move1B:FlxSprite;
	var move2B:FlxSprite;
	var swing:Bool;

	// personajes y HUD
	var jake:Character;
	var jakeHold:Float;
	var lyrics:FlxText;
	var countSprite:FlxSprite;
	var iconBar:FlxSprite;
	var iconPibby:FlxSprite;
	var iconPibbyLose:FlxSprite;
	var iconJake:FlxSprite;
	var iconJakeLose:FlxSprite;
	var asLogo:FlxSprite;

	// sombreadores
	var glitchP1:ErrorHandledRuntimeShader;
	var glitchP2:ErrorHandledRuntimeShader;
	var glitchStrums:Array<ErrorHandledRuntimeShader>;
	var speedUp:Array<Float>;
	var strumTimer:Float;
	var glitchDad:ErrorHandledRuntimeShader;
	var glitchJake:ErrorHandledRuntimeShader;
	var dadGlitchTimers:Array<Float>;
	var jakeGlitchTimers:Array<Float>;
	var pibbyLoseShader:ErrorHandledRuntimeShader;
	var jakeLoseShader:ErrorHandledRuntimeShader;
	var chroma:ErrorHandledRuntimeShader;
	var chromaFilter:ShaderFilter;
	var blurFilter:ShaderFilter;
	var filterState:Int;
	var blur:ErrorHandledRuntimeShader;
	var chromaShit:Float;
	var blurVal:Float;

	// estado de sus Lua
	var mid:Bool;
	var follow:Bool;
	var followObj:FlxObject;
	var followTween:FlxTween;
	var twoBeat:Bool;
	var cam:Bool;
	var focus:Bool;
	var focado:Bool;
	var focada:Bool;
	var introFocada:Bool;
	var foca2:Bool;
	var prefight:Bool;
	var noRating:Bool;
	var noNotes:Bool;
	var startCam:Bool;
	var camOffX:Float;
	var camOffY:Float;
	var dadSings:Bool; // camMovement: el rival enfocado es Finn (o Jake)
	var gfSings:Bool; // camMovement y la base: el jugador enfocado es Pibby (o BF)
	var missSword:Int;
	var attacks:Int;
	var lastDadNote:Float;
	var lastBfNote:Float;
	var strumBase:Array<FlxPoint>;
	var defaultOppX:Array<Float>;

	override function create()
	{
		replaySteps = true;
		initState();
		mid = true;
		buildLab();
	}

	/** El estado de sus Lua, comun a las dos canciones (sin valores iniciales en los campos: ver arriba). */
	function initState()
	{
		mid = false;
		follow = false;
		twoBeat = false;
		cam = focus = focado = focada = introFocada = foca2 = prefight = noRating = noNotes = startCam = false;
		camOffX = camOffY = 0;
		dadSings = true;
		gfSings = false;
		missSword = attacks = 0;
		lastDadNote = lastBfNote = -1;
		jakeHold = -1;
		chromaShit = 0;
		blurVal = 0;
		strumTimer = 0;
		speedUp = [0, 0, 0, 0];
		dadGlitchTimers = [-1, -1];
		jakeGlitchTimers = [-1, -1];
		swing = false;
		lightTween = true;
		followObj = new FlxObject(2150, 1200, 1, 1);
		tiltTarget = 0;
	}

	function buildLab()
	{
		// stages/lab.lua
		bg0 = new FlxSprite(700, 490).loadGraphic(Paths.image('pibby/lab/bg'));
		bg0.scale.set(3.2, 3.0);
		bg0.updateHitbox();
		bg0.antialiasing = ClientPrefs.data.antialiasing;
		add(bg0);
		bg1 = labLight('dark');
		bg2 = labLight('light');
		bg3 = new FlxSprite(-50, 45).loadGraphic(Paths.image('pibby/lab/bulb'));
		bg3.scale.set(6, 6);
		bg3.updateHitbox();
		bg3.antialiasing = ClientPrefs.data.antialiasing;

		// el negro de encima de todo (camOther) y las franjas de cine
		black = new FlxSprite(-10, -10).makeGraphic(1380, 820, FlxColor.BLACK);
		black.cameras = [camOther];
		move1 = bar(0, camHUD, -110);
		move2 = bar(620, camHUD, 720);
		move1B = bar(0, camOther, -110);
		move2B = bar(620, camOther, 720);
	}

	function labLight(name:String):FlxSprite
	{
		var spr = new FlxSprite(800, -780).loadGraphic(Paths.image('pibby/lab/' + name));
		spr.scale.set(6, 6);
		spr.updateHitbox();
		spr.scale.x = 6.2; // su doTweenX de 0,004 s a 6,2
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function bar(y:Float, cam:FlxCamera, startY:Float):FlxSprite
	{
		var spr = new FlxSprite(0, startY).makeGraphic(FlxG.width, 100, FlxColor.BLACK);
		spr.cameras = [cam];
		return spr;
	}

	override function createPost()
	{
		keepSwords();
		preloadIntro();
		addLabFront();
		makeJake('pibby-jake', dad.x + 180, dad.y + 30);

		// events.lua: la letra
		lyrics = new FlxText(170, 470, 0, ' ', 60);
		lyrics.setFormat(Paths.font('pibby-finn.ttf'), 60, 0xFF778899, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		lyrics.borderSize = 2;
		lyrics.cameras = [camOther];
		add(lyrics);

		makeCountdown();
		makeLogo();
		setupHud();
		setupNotes();
		setupShaders();
		introCharacters();

		// stages/lab.lua: la luz se apaga y el negro se va a los 0,1 s; luego parpadea
		new FlxTimer().start(0.1, function(_)
		{
			FlxTween.tween(bg2, {alpha: 0}, 0.1);
			FlxTween.tween(black, {alpha: 0}, 0.1);
		});
		new FlxTimer().start(0.6, function(_) lightOn());

		// script.lua: "mid" desde el principio (encuadre fijo y zoom 0,65)
		play.isCameraOnForcedPos = true;
		camFollow.setPosition(1950, 1200);
	}

	/** Los personajes de la cuenta atras y la Pibby enfadada, cargados ya. */
	function preloadIntro()
	{
		play.addCharacterToList('pibby-bf-intro', 0);
		play.addCharacterToList('pibby-pibby-intro', 2);
		play.addCharacterToList('pibby-pibby-angy', 2);
		// los del principio, a los que se vuelve: no estan en la lista
		play.addCharacterToList('pibby-bf', 0);
		play.addCharacterToList('pibby-pibby', 2);
	}

	function addLabFront()
	{
		// delante de los personajes: oscuridad, luz y lampara (addLuaSprite(..., true))
		add(bg1);
		add(bg2);
		add(bg3);
		// Move1/Move2 (franjas de cine del HUD): en el mod son addLuaSprite(..., false) de la camara del HUD, es decir,
		// van justo antes de los personajes y quedan DETRAS de las flechas, los iconos y la puntuacion (uiGroup, noteGroup)
		var uiIndex:Int = members.indexOf(play.uiGroup);
		if (uiIndex < 0) uiIndex = members.length;
		insert(uiIndex, move1);
		insert(uiIndex + 1, move2);
		add(black);
		add(move1B);
		add(move2B);

		// black4 apaga la camara del juego: aqui eso dejaria ver el gris de la ventana, asi que se tapa con negro
		gameCover = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		gameCover.scale.set(FlxG.width * 4, FlxG.height * 4);
		gameCover.updateHitbox();
		gameCover.screenCenter();
		gameCover.scrollFactor.set();
		gameCover.visible = false;
		add(gameCover);
	}

	/** Jake.lua: detras de Finn, a su lado. */
	function makeJake(name:String, x:Float, y:Float)
	{
		jake = new Character(x, y, name);
		insert(members.indexOf(dadGroup), jake);
		jake.dance();
	}

	/** couldown.lua: la cuenta atras propia, encima de todo. */
	function makeCountdown()
	{
		countSprite = new FlxSprite(600, 300);
		countSprite.frames = Paths.getSparrowAtlas('pibby/countdown');
		for (name in ['1', '2', '3', 'Go']) countSprite.animation.addByPrefix(name, name, 24, true);
		countSprite.scale.set(4, 4);
		countSprite.updateHitbox();
		countSprite.antialiasing = ClientPrefs.data.antialiasing;
		countSprite.cameras = [camOther];
		countSprite.alpha = 0;
		add(countSprite);
	}

	/** Pibby apocalypse base: el logo de la esquina. */
	function makeLogo()
	{
		asLogo = new FlxSprite(1050, 630).loadGraphic(Paths.image('pibby/aslogo'));
		asLogo.scale.set(0.1, 0.1);
		asLogo.updateHitbox();
		asLogo.antialiasing = ClientPrefs.data.antialiasing;
		asLogo.cameras = [camOther];
		asLogo.alpha = 0.5;
		add(asLogo);
	}

	/** couldown.lua (onStartCountdown): sin HUD y BF y Pibby de la cuenta atras. */
	function introCharacters()
	{
		camHUD.visible = false;
		play.triggerEvent('Change Character', 'bf', 'pibby-bf-intro', Conductor.songPosition);
		play.triggerEvent('Change Character', 'gf', 'pibby-pibby-intro', Conductor.songPosition);
		boyfriend.playAnim('3', true);
		gf.playAnim('3', true);
	}

	/**
	 * La base, como en el juego original y no como en el port del que sale (24/12/2026, comparada con un video en los mismos segundos): `light` es la sombra que
	 * tapa el cono de la lampara y el port la dejaba casi siempre puesta; la camara iba mucho mas cerca y mas alta, y BF tapaba a Pibby.
	 */
	static inline final LAMP_ON:Float = 0.08;
	static inline final LAMP_BLINK:Float = 0.5;
	static inline final ZOOM_BF:Float = 0.95;
	static inline final ZOOM_DAD:Float = 0.86;
	/** Lo que se suma al HUD y a la escena con cada nota doble (en el port, 0,06 y 0,01: el tiempo y la puntuacion se salian de la pantalla). */
	static inline final DOUBLE_HUD:String = '0.012';

	function lightOn()
	{
		if (!lightTween) return;
		FlxTween.tween(bg2, {alpha: LAMP_ON}, 0.12);
		FlxTween.tween(bg3, {alpha: 1}, 0.12);
		new FlxTimer().start(FlxG.random.float(1.5, 4), function(_) lightOff());
	}

	function lightOff()
	{
		if (!lightTween) return;
		FlxTween.tween(bg2, {alpha: LAMP_BLINK}, 0.06);
		FlxTween.tween(bg3, {alpha: 0.3}, 0.06);
		new FlxTimer().start(0.14, function(_) lightOn());
	}

	function setupHud()
	{
		// healtbar.lua / iconMiddle.lua: sin barra de vida; la barra de iconos y los iconos en el centro
		play.healthBar.visible = false;
		iconBar = new FlxSprite(200, 0);
		iconBar.frames = Paths.getSparrowAtlas('pibby/iconbar');
		iconBar.animation.addByPrefix('loss', 'Icons Bar 3', 24, true);
		iconBar.animation.addByPrefix('normal', 'Icons Bar 2', 24, true);
		iconBar.animation.addByPrefix('win', 'Icons Bar 1', 24, true);
		iconBar.animation.play('win', true);
		iconBar.scale.set(2, 2);
		iconBar.updateHitbox();
		iconBar.antialiasing = ClientPrefs.data.antialiasing;
		iconBar.cameras = [camHUD];
		if (!ClientPrefs.data.downScroll) iconBar.y = 550;
		insert(members.indexOf(play.uiGroup), iconBar);
		play.iconP1.y = ClientPrefs.data.downScroll ? 20 : 560;
		play.iconP2.y = ClientPrefs.data.downScroll ? 10 : 550;

		// add2Icon.lua: Pibby a la derecha (y su version perdiendo) y Jake a la izquierda
		iconPibby = hudIcon('pibby', 950, true);
		iconPibbyLose = hudIcon('pibbylose', 950, true);
		iconPibbyLose.visible = false;
		iconJake = hudIcon('jake', 200, false);
		iconJake.visible = false;
		iconJakeLose = hudIcon('jakelose', 200, false);
		iconJakeLose.visible = false;

		// fonts.lua y la base: Thunderman y los colores de los personajes
		for (txt in [play.scoreTxt, play.botplayTxt, play.timeTxt]) txt.font = Paths.font('pibby-thunderman.ttf');
		play.scoreTxt.color = iconColor(boyfriend);
		play.botplayTxt.color = iconColor(dad);
		play.timeBar.leftBar.color = play.healthBar.leftBar.color;
	}

	function hudIcon(name:String, x:Float, flip:Bool):FlxSprite
	{
		var spr = new FlxSprite(x, play.iconP1.y).loadGraphic(Paths.image('pibby/healthicon/' + name));
		spr.flipX = flip;
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.cameras = [camHUD];
		add(spr);
		return spr;
	}

	inline function iconColor(char:Character):FlxColor
		return FlxColor.fromRGB(char.healthColorArray[0], char.healthColorArray[1], char.healthColorArray[2]);

	function setupNotes()
	{
		// en el motor del mod cada trozo de nota larga cura, y el rival quita vida por cada trozo de las suyas: sin esto, tocando perfecto se queda al 2 %
		play.sustainsHeal = true;
		for (note in unspawnNotes)
		{
			switch (note.noteType)
			{
				case 'Second Char Sing' | 'Second Char Glitch':
					note.noAnimation = true;
				case 'Dodge Note':
					note.texture = 'pibby/SwordNOTE_assets';
					note.missHealth = 0.25;
				case 'Attack Note':
					note.texture = 'pibby/butlet';
					note.offsetX -= 60;
					note.offsetY -= 60;
					note.scale.set(0.6, 0.6);
			}
		}
	}

	function setupShaders()
	{
		if (!ClientPrefs.data.shaders) return;
		// Icon Glitch.lua y opponentGlitchNote.lua: NewGlitch2 en los iconos y en las flechas del rival
		glitchP1 = glitchShader(100);
		glitchP2 = glitchShader(100);
		play.iconP1.shader = glitchP1;
		play.iconP2.shader = glitchP2;
		// add2Icon.lua: Pibby perdiendo con Glitchyb; los de Jake llevan NewGlitch2 sin intensidad en el mod (0: division
		// por cero, sale distinto segun la tarjeta grafica): aqui Jake normal va limpio y el que pierde, con glitch
		if (iconPibbyLose != null)
		{
			pibbyLoseShader = play.createRuntimeShader('pibby-glitchyb');
			pibbyLoseShader.setFloat('AMT', 0.25);
			pibbyLoseShader.setFloat('SPEED', 0.15);
			iconPibbyLose.shader = pibbyLoseShader;
			jakeLoseShader = glitchShader(5);
			iconJakeLose.shader = jakeLoseShader;
		}
		// Apocalypse shader.lua: la camara del juego con su aberracion (vcr) y el HUD con la misma y el desenfoque radial
		// (las otras pasadas del mod se quedaban a cero: no cambiaban nada)
		chroma = play.createRuntimeShader('pibby-vcr');
		blur = play.createRuntimeShader('pibby-blur');
		blur.setFloat('cx', 0.5);
		blur.setFloat('cy', 0.5);
		blur.setFloat('blurWidth', 0);
		chromaFilter = new ShaderFilter(chroma);
		blurFilter = new ShaderFilter(blur);
		filterState = -1;
	}

	function glitchShader(intensity:Float):ErrorHandledRuntimeShader
	{
		var shader = play.createRuntimeShader('pibby-newglitch2');
		shader.setFloat('binaryIntensity', intensity);
		shader.setFloat('negativity', 0);
		return shader;
	}

	override function countdownTick(count:Countdown, num:Int)
	{
		// couldown.lua
		var anim:String = switch (num) { case 0: '3'; case 1: '2'; case 2: '1'; case 3: 'go'; default: null; }
		if (anim == null)
		{
			remove(countSprite, true);
			countSprite.destroy();
			countSprite = null;
			return;
		}
		countSprite.alpha = 1;
		countSprite.offset.set(num == 0 ? 100 : (num == 3 ? 170 : 0), (num == 0 || num == 3) ? 50 : 0);
		countSprite.animation.play(anim == 'go' ? 'Go' : anim, true);
		boyfriend.playAnim(anim, true);
		gf.playAnim(anim, true);
		FlxG.sound.play(Paths.sound('pibby/' + anim), 1);
		switch (num)
		{
			case 0 | 1:
				camGame.zoom = 1;
				zoomTween(0.9, 0.2);
			case 2:
				zoomTween(1.2, 0.2);
			case 3:
				zoomTween(1.1, 0.2);
		}
	}

	var camTween:FlxTween;

	function zoomTween(zoom:Float, time:Float, ?ease:EaseFunction)
	{
		if (camTween != null) camTween.cancel();
		camTween = FlxTween.tween(camGame, {zoom: zoom}, Math.max(time, 0.0001), {ease: ease == null ? FlxEase.linear : ease});
	}

	override function startSong()
	{
		countdownEnd();

		// events.lua (onSongStart): negro de 6 s, HUD fuera y franjas de encima puestas
		FlxTween.cancelTweensOf(black);
		black.alpha = 1;
		FlxTween.tween(black, {alpha: 0}, 6);
		defaultCamZoom = 0.7;
		FlxTween.tween(camHUD, {alpha: 0}, 0.5);
		move1B.y = 0;
		move2B.y = 620;
		introFocada = true;
		foca2 = true;
		new FlxTimer().start(0.6, function(_) foca2 = false);
		cam = true;
		songStartCommon();
		swing = true;
	}

	/** couldown.lua (onSongStart): vuelven BF y Pibby y el HUD. */
	function countdownEnd()
	{
		camHUD.visible = true;
		play.triggerEvent('Change Character', 'bf', 'pibby-bf', Conductor.songPosition);
		play.triggerEvent('Change Character', 'gf', 'pibby-pibby', Conductor.songPosition);
	}

	/** Lo de los scripts globales al empezar la cancion. */
	function songStartCommon()
	{
		// Glitch Note.lua: donde estaban las flechas al empezar; opponentGlitchNote.lua: las del rival, opacas
		strumBase = [for (strum in play.strumLineNotes.members) FlxPoint.get(strum.x, strum.y)];
		defaultOppX = [for (strum in play.opponentStrums.members) strum.x];
		for (strum in play.opponentStrums.members) FlxTween.tween(strum, {alpha: 1}, 0.0001);

		// glitchColor.lua: Finn y Jake con NewGlitch2 en reposo (2000: no cambia nada)
		if (ClientPrefs.data.shaders)
		{
			glitchDad = glitchShader(1000);
			glitchJake = glitchShader(1000);
			dad.shader = glitchDad;
			jake.shader = glitchJake;
		}

		// camMovement.lua: la camara sigue a los personajes a los 0,4 s
		new FlxTimer().start(0.4, function(_) startCam = true);
	}

	// ------------------------------------------------------------------ notas
	/** Hasta donde baja la vida el rival en las tres canciones (25/12/2026, decision del usuario): el 20 %; en el mod, el 2 %. */
	static inline final RIVAL_FLOOR:Float = 0.4;

	override function opponentNoteHit(note:Note)
	{
		var type:String = note.noteType;
		// Icon Glitch.lua y la base: lo que quita cada nota del rival
		var drain:Float = 0.010;
		if (type != 'GF Sing') drain += 0.015;
		if (type == 'Both Char Sing') drain += 0.015;
		if (dad.curCharacter == 'pibby-finn-hurting' && type == 'Glitch Note') drain -= 0.015;
		if (play.health - drain >= RIVAL_FLOOR || play.blockOn('blue')) play.drainHealth(drain);

		// Jake.lua
		if (type == 'Second Char Sing' || type == 'Second Char Glitch' || type == 'Both Char Sing')
		{
			var anim:String = play.singAnimations[note.noteData];
			if (jake.hasAnimation(anim)) jake.playAnim(anim, note.isSustainNote);
			jakeHold = 0;
		}
		// camMovement.lua: a quien mira la camara
		if (type == 'Second Char Sing' || type == 'Second Char Glitch') dadSings = false;
		else if (type == '' || type == 'Glitch Note') dadSings = true;

		// Duet.lua
		if (type == 'Duet') duet(note.noteData, false);

		// Glitch Note.lua y Second Char Glitch.lua: temblor y flechas del rival movidas
		if (type == 'Glitch Note' || type == 'Second Char Glitch')
		{
			camGame.shake(0.01, 0.1);
			if (type == 'Glitch Note') camHUD.shake(0.01, 0.1);
			jitterStrums();
		}
		// glitchColor.lua
		if (type == 'Glitch Note') glitchChar(true, note.isSustainNote);
		else if (type == 'Second Char Glitch') glitchChar(false, note.isSustainNote);

		// opponentGlitchNote.lua: la flecha tocada tiembla mas 0,15 s
		if (type != 'GF Sing') speedUp[note.noteData] = 0.15;

		// camZoom y camshake: notas dobles
		if (!note.isSustainNote)
		{
			if (lastDadNote == note.strumTime)
			{
				play.triggerEvent('Add Camera Zoom', '0.01', DOUBLE_HUD, Conductor.songPosition);
				camGame.shake(0.001, 0.1);
				camHUD.shake(0.004, 0.1);
			}
			lastDadNote = note.strumTime;
		}

		// Apocalypse shader.lua: aberracion (1 de cada 2) y desenfoque (1 de cada 5)
		if (FlxG.random.int(1, 2) == 1) chromaShit += 0.01;
		if (FlxG.random.int(1, 5) == 1) blurVal = 0.015;

		// scoreMove.lua
		if (!mustHit())
		{
			if (type == 'Second Char Sing' || type == 'Second Char Glitch') play.scoreTxt.color = 0xFFFFD943;
			else
			{
				play.scoreTxt.color = iconColor(dad);
				play.botplayTxt.color = iconColor(dad);
				play.timeBar.leftBar.color = play.healthBar.leftBar.color;
			}
		}
	}

	override function goodNoteHit(note:Note)
	{
		var type:String = note.noteType;
		if (type == 'GF Sing') gfSings = true;
		else if (type == '') gfSings = false;
		if (type == 'Duet') duet(note.noteData, false);
		if (type == 'Dodge Note' && !note.isSustainNote)
		{
			special(boyfriend, 'dodge', note.noteData);
			special(dad, 'shoot', note.noteData);
		}
		else if (type == 'Attack Note' && !note.isSustainNote)
		{
			special(boyfriend, 'shoot', note.noteData);
			special(dad, 'dodge', note.noteData);
			attacks++;
		}
		if (!note.isSustainNote)
		{
			if (lastBfNote == note.strumTime) play.triggerEvent('Add Camera Zoom', '0.01', DOUBLE_HUD, Conductor.songPosition);
			lastBfNote = note.strumTime;
			// scoreMove.lua: se ladea y vuelve en 0,2 s; color de quien canta
			FlxTween.cancelTweensOf(play.scoreTxt, ['angle']);
			play.scoreTxt.angle = FlxG.random.bool() ? -2 : 2;
			FlxTween.tween(play.scoreTxt, {angle: 0}, 0.2);
			play.scoreTxt.color = (type == 'GF Sing' && gf != null) ? iconColor(gf) : iconColor(boyfriend);
		}
	}

	override function noteMiss(note:Note)
	{
		if (note.noteType == 'Duet') duet(note.noteData, true);
		if (note.noteType == 'Dodge Note' && !play.missSpared)
		{
			missSword += backend.CardLife.roll(); // carta amarilla: es un contador en pantalla
			onMissSword();
		}
	}

	function special(char:Character, prefix:String, data:Int)
	{
		var anim:String = prefix + ['LEFT', 'DOWN', 'UP', 'RIGHT'][data];
		if (char == null || !char.hasAnimation(anim)) return;
		char.playAnim(anim, true);
		char.specialAnim = true;
	}

	function duet(data:Int, miss:Bool)
	{
		if (gf == null) return;
		var anim:String = play.singAnimations[data] + (miss ? 'miss' : '');
		if (gf.hasAnimation(anim)) gf.playAnim(anim, true);
		gf.holdTimer = 0;
	}

	/** Return by Death Syringe: vuelve con las espadas que llevaba. */
	function keepSwords()
	{
		play.saveCounter = function():Dynamic return missSword;
		play.loadCounter = function(v:Dynamic)
		{
			missSword = v;
			onMissSword();
		};
	}

	/** mechanicFinnHard.lua: la barra de iconos dice cuantas espadas llevas; a la tercera, muerte. */
	function onMissSword()
	{
		switch (Std.int(Math.min(missSword, 2)))
		{
			case 0: iconBar.animation.play('win', true);
			case 1: iconBar.animation.play('normal', true);
			case 2: iconBar.animation.play('loss', true);
		}
		if (missSword >= 3) play.health = 0;
	}

	function jitterStrums()
	{
		if (strumBase == null) return;
		for (i in 0...4)
		{
			var strum:StrumNote = play.strumLineNotes.members[i];
			if (strum == null) continue;
			FlxTween.cancelTweensOf(strum, ['x', 'y']);
			FlxTween.tween(strum, {x: FlxG.random.int(Std.int(strumBase[i].x - 10), Std.int(strumBase[i].x + 10)),
				y: FlxG.random.int(Std.int(strumBase[i].y - 10), Std.int(strumBase[i].y + 10))}, 0.01, {ease: FlxEase.quadInOut});
		}
	}

	/** glitchColor.lua: negativo un instante y distorsion un poco mas. */
	function glitchChar(isDad:Bool, sustain:Bool)
	{
		if (!ClientPrefs.data.shaders) return;
		var shader:ErrorHandledRuntimeShader = isDad ? glitchDad : glitchJake;
		if (shader == null) return;
		if (isDad) dad.shader = shader;
		shader.setFloat('binaryIntensity', FlxG.random.float(-1, -0.5));
		shader.setFloat('negativity', 1);
		var timers = isDad ? dadGlitchTimers : jakeGlitchTimers;
		timers[0] = sustain ? 0.05 + FlxG.random.float(0.04, 0.06) : 0.035 + FlxG.random.float(0.01, 0.03);
		timers[1] = 0.12 + (isDad ? FlxG.random.float(0.06, 0.08) : FlxG.random.float(0.04, 0.06));
	}

	inline function mustHit():Bool
	{
		var sec = PlayState.SONG.notes[curSection];
		return sec != null && sec.mustHitSection;
	}

	inline function gfSection():Bool
	{
		var sec = PlayState.SONG.notes[curSection];
		return sec != null && sec.gfSection;
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Change Character':
				// camMovement.lua vuelve a leer las posiciones (cameraPosition) cada vez: se leen al usarlas
			case 'Pibby Cinema':
				switch (value1)
				{
					case 'cinema1' | 'cinema3':
						barsIn(0.8);
					case 'cinema2':
						barsOut(0.6);
				}
			case 'Pibby Ansfoxy':
				ansfoxy(value1);
		}
	}

	function barsIn(time:Float)
	{
		FlxTween.cancelTweensOf(move1);
		FlxTween.cancelTweensOf(move2);
		FlxTween.tween(move1, {y: 0}, time, {ease: FlxEase.sineInOut});
		FlxTween.tween(move2, {y: 620}, time, {ease: FlxEase.sineInOut});
	}

	function barsOut(time:Float)
	{
		FlxTween.cancelTweensOf(move1);
		FlxTween.cancelTweensOf(move2);
		FlxTween.tween(move1, {y: -110}, time, {ease: FlxEase.sineInOut});
		FlxTween.tween(move2, {y: 720}, time, {ease: FlxEase.sineInOut});
	}

	inline function flash(cam:FlxCamera)
		if (ClientPrefs.data.flashing) cam.flash(FlxColor.WHITE, 1, null, true);

	function setBgVisible(on:Bool)
		for (spr in [bg0, bg1, bg2, bg3]) spr.visible = on;

	function setAlpha(obj:FlxSprite, alpha:Float, time:Float)
	{
		if (obj == null) return;
		FlxTween.cancelTweensOf(obj, ['alpha']);
		FlxTween.tween(obj, {alpha: alpha}, Math.max(time, 0.0001));
	}

	/** Cambia el color de un personaje sin tocar su opacidad. FlxTween.color tambien pone la opacidad a 1: si el personaje se cambia por
	 * otro en ese mismo momento, el retirado volvia a verse detras del nuevo (No Hero Remix, segundo 19: dos Finn y dos BF; 23/12/2026). */
	function tweenColor(obj:FlxSprite, color:FlxColor, time:Float)
	{
		if (obj == null) return;
		if (colorTweens == null) colorTweens = [];
		if (colorTweens.exists(obj)) colorTweens.get(obj).cancel();
		var from:FlxColor = obj.color;
		colorTweens.set(obj, FlxTween.num(0, 1, Math.max(time, 0.0001), null, function(v:Float) obj.color = FlxColor.interpolate(from, color, v)));
	}
	var colorTweens:Map<FlxSprite, FlxTween>;

	/** events.lua: sus eventos "Ansfoxy". */
	function ansfoxy(value:String)
	{
		switch (value)
		{
			case 'intro':
				defaultCamZoom = 0.9;
				flash(camGame);
				FlxTween.tween(camHUD, {alpha: 1}, 0.1);
				move1B.y = -110;
				move2B.y = 720;
				barsOut(0.6);
				introFocada = false;
			case 'pibby':
				play.triggerEvent('Change Character', 'gf', 'pibby-pibby-angy', Conductor.songPosition);
				ansfoxy('comeon');
				if (gf != null) gf.playAnim('cmon', true);
				if (gf != null) gf.specialAnim = true;
				new FlxTimer().start(2, function(_)
				{
					focus = false;
					cam = true;
					prefight = false;
				});
			case 'white':
				flash(camGame);
			case 'white2':
				setAlpha(black, 0, 0.001);
				flash(camGame);
			case 'blacker':
				setAlpha(black, 1, 0.001);
			case 'blacker2':
				setAlpha(black, 0, 6);
				setAlpha(boyfriend, 0.5, 0.0001);
				setAlpha(dad, 0.5, 0.0001);
			case 'finaph':
				setAlpha(dad, 1, 0.0001);
			case 'bfaph':
				setAlpha(boyfriend, 1, 0.5);
			case 'prefight':
				prefight = true;
			case 'black1':
				prefight = false;
				cam = false;
				focada = true;
				noRating = true;
				barsIn(0.8);
				flash(camGame);
				setBgVisible(false);
				setAlpha(gf, 0, 0.0001);
				setAlpha(jake, 0, 0.0001);
				focado = true;
				noNotes = true;
			case 'BFnormal':
				setAlpha(boyfriend, 1, 0.0001);
			case 'black2':
				noRating = false;
				focado = false;
				noNotes = false;
				focada = false;
				prefight = true;
				flash(camGame);
				setBgVisible(true);
				setAlpha(gf, 1, 0.0001);
				setAlpha(jake, 1, 0.0001);
				defaultCamZoom = 0.85;
				if (defaultOppX != null)
					for (i in 0...play.opponentStrums.length) play.opponentStrums.members[i].x = defaultOppX[i];
			case 'comeon':
				lyricsLine('COME ON', 480, 550);
			case 'wah':
				lyricsLine('WAAAAAAAAAAAH!', 300, 550);
			case 'notext':
				lyricsLine(' ', 300, 550);
			case 'black3':
				play.triggerEvent('Change Character', 'gf', 'pibby-pibby', Conductor.songPosition);
				cam = false;
				flash(camGame);
				setAlpha(black, 0, 0.001);
				for (char in [gf, boyfriend]) if (char != null)
				{
					char.colorTransform.redOffset = 255;
					char.colorTransform.greenOffset = 255;
					char.colorTransform.blueOffset = 255;
				}
				setBgVisible(false);
				setAlpha(dad, 0, 0.0001);
				setAlpha(jake, 0, 0.0001);
			case 'black4':
				flash(camHUD);
				gameCover.visible = true;
		}
	}

	function lyricsLine(text:String, x:Float, y:Float)
	{
		lyrics.text = text;
		lyrics.setPosition(x, y);
	}

	// ------------------------------------------------------------------ pasos y pulsos
	override function stepHit()
	{
		glitchStep();
		scriptStep();
	}

	/** Los scripts globales que van por paso. */
	function glitchStep()
	{
		// opponentGlitchNote.lua: cada paso, intensidad nueva en las cuatro
		if (glitchStrums != null) for (shader in glitchStrums) shader.setFloat('binaryIntensity', FlxG.random.float(4, 6));
		// Icon Glitch.lua
		if (glitchP2 != null) glitchP2.setFloat('binaryIntensity', play.health >= 1.6 ? FlxG.random.float(4, 6) : 100);
		if (glitchP1 != null) glitchP1.setFloat('binaryIntensity', play.health >= 0.4 ? 100 : FlxG.random.float(4, 6));
	}

	function scriptStep()
	{
		// script.lua
		var s:Int = curStep;
		if (s == 128)
		{
			mid = false;
			defaultCamZoom = 1;
		}
		if (s % 4 == 0 && ((s > 128 && s < 256) || (s > 383 && s < 505) || (s > 511 && s < 641) || (s > 1279 && s < 1392)
			|| (s > 1407 && s < 1664) || (s > 2464 && s < 2968) || (s > 3104 && s < 3348)))
			bump();
		if (s % 2 == 0 && ((s > 1119 && s < 1137) || (s > 2015 && s < 2047))) addZoom(0.03, 0.06);
		if (s > 2047 && s < 2064) addZoom(0.03, 0.06);
		if (s > 2080 && s < 2336) mid = true;
		else if (s > 2336)
		{
			mid = false;
			defaultCamZoom = 1;
		}
	}

	function bump()
	{
		if (!twoBeat) addZoom(0.03, 0.06);
		else addZoom(0.045, 0.09);
		twoBeat = !twoBeat;
	}

	inline function addZoom(game:Float, hud:Float)
		play.triggerEvent('Add Camera Zoom', '$game', '${hud * 0.5}', Conductor.songPosition); // el HUD, la mitad que en el port

	override function beatHit()
	{
		var b:Int = curBeat;
		// Jake.lua
		if (jakeHold < 0 && jake != null) jake.dance();
		// mechanicFinnHard.lua
		if (b % 2 == 0) onMissSword();

		// script.lua
		if (b % 2 == 0 && ((b > 160 && b < 192) || (b > 64 && b < 80))) bump();
		if (b == 352 || b == 616)
		{
			barsIn(1);
			mid = true;
		}
		if (b == 416 || b == 680)
		{
			defaultCamZoom = 1.05;
			mid = false;
		}
		if (b == 512)
		{
			followTween = FlxTween.tween(followObj, {x: 1850}, 4, {ease: FlxEase.cubeOut});
			follow = true;
		}
		if (b == 600)
		{
			defaultCamZoom = 1.05;
			follow = false;
		}
		if ((b > 191 && b < 257) || (b > 271 && b < 280) || (b > 487 && b < 503) || (b > 584 && b < 616)) addZoom(0.03, 0.06);
		if (b % 2 == 0 && b > 254 && b < 273) addZoom(0.04, 0.08);

		// events.lua: sus zooms por pulso
		beatZoom(b);
	}

	function setZoom(zoom:Float, time:Float, ?ease:EaseFunction)
	{
		defaultCamZoom = zoom;
		zoomTween(zoom, time, ease);
	}

	function beatZoom(b:Int)
	{
		switch (b)
		{
			case 60 | 612:
				cam = false;
				setZoom(1.15, 0.001);
			case 61 | 613: setZoom(1.2, 0.001);
			case 62 | 614: setZoom(1.3, 0.001);
			case 136:
				cam = false;
				setZoom(1, 0.8);
			case 138: setZoom(1.2, 0.8);
			case 139: setZoom(0.9, 0.5);
			case 152:
				cam = false;
				setZoom(1.15, 0.8);
			case 154: setZoom(1.3, 0.8);
			case 156: setZoom(1.1, 0.5);
			case 260:
				cam = false;
				setZoom(1, 0.2);
			case 264: setZoom(0.9, 0.2);
			case 268: setZoom(1.2, 0.8);
			case 284 | 318:
				cam = false;
				setZoom(1.3, 0.8);
			case 320 | 328: setZoom(0.9, 0.2);
			case 326: setZoom(1.1, 0.5);
			case 330: setZoom(1, 0.5);
			case 332: setZoom(0.9, 0.8);
			case 414:
				cam = false;
				setZoom(1.3, 0.5);
			case 420: setZoom(0.9, 0.0001);
			case 489:
				cam = false;
				setZoom(1.1, 0.5, FlxEase.sineInOut);
			case 492: setZoom(1, 0.5, FlxEase.sineInOut);
			case 493: setZoom(1.1, 0.5, FlxEase.sineInOut);
			case 496: setZoom(0.9, 1.5, FlxEase.sineInOut);
			case 498: setZoom(0.95, 0.5, FlxEase.sineInOut);
			case 500: setZoom(1.1, 0.2, FlxEase.sineInOut);
			case 501: setZoom(0.9, 0.5, FlxEase.sineInOut);
			case 513:
				cam = false;
				setZoom(0.75, 1, FlxEase.sineInOut);
			case 516: setZoom(0.85, 0.5, FlxEase.sineInOut);
		}
		if (b == 64 || b == 140 || b == 157 || b == 272 || b == 288 || b == 334 || b == 421 || b == 501 || b == 616) cam = true;
	}

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// mechanicFinnHard.lua: cada 5 balas acertadas, una espada fallada menos
		if (attacks >= 5)
		{
			missSword--;
			attacks -= 5;
			onMissSword();
		}
		// Jake.lua
		if (jakeHold >= 0)
		{
			jakeHold += elapsed;
			if (jakeHold >= Conductor.stepCrochet * 0.0025) jakeHold = -1;
		}
		// glitchColor.lua: los tiempos del negativo y de la distorsion
		tickGlitch(dadGlitchTimers, glitchDad, elapsed);
		tickGlitch(jakeGlitchTimers, glitchJake, elapsed);
		// opponentGlitchNote.lua: las tocadas tiemblan mas (su temporizador "repeat")
		if (glitchStrums != null)
		{
			strumTimer += elapsed;
			var every:Float = 0.1 * play.playbackRate / (Conductor.bpm / 90);
			while (strumTimer >= every)
			{
				strumTimer -= every;
				for (i in 0...4) if (speedUp[i] > 0) glitchStrums[i].setFloat('binaryIntensity', FlxG.random.float(4, 6));
			}
		}
		for (i in 0...4) if (speedUp[i] > 0) speedUp[i] -= elapsed;
	}

	function tickGlitch(timers:Array<Float>, shader:ErrorHandledRuntimeShader, elapsed:Float)
	{
		if (shader == null) return;
		if (timers[0] >= 0)
		{
			timers[0] -= elapsed;
			if (timers[0] < 0) shader.setFloat('negativity', 0);
		}
		if (timers[1] >= 0)
		{
			timers[1] -= elapsed;
			if (timers[1] < 0) shader.setFloat('binaryIntensity', 2000);
		}
	}

	override function updatePost(elapsed:Float)
	{
		// las flechas del rival: NewGlitch2 en cuanto existen (se crean en la cuenta atras)
		if (glitchStrums == null && ClientPrefs.data.shaders && play.opponentStrums.length > 0)
		{
			glitchStrums = [];
			for (strum in play.opponentStrums.members)
			{
				var shader = glitchShader(FlxG.random.float(4, 6));
				strum.shader = shader;
				glitchStrums.push(shader);
			}
		}

		// events.lua
		play.showRating = !noRating;
		play.showComboNum = !noRating;
		if (noNotes) for (strum in play.opponentStrums.members) strum.x = 100000;
		updateZoom();

		placeIcons();

		// stages/lab.lua: la luz se balancea
		if (swing)
		{
			bg2.angle = Math.sin((Conductor.songPosition / 900) * (Conductor.bpm / 60)) * 6;
			bg1.angle = bg2.angle;
		}

		// Apocalypse shader.lua
		chromaShit = FlxMath.lerp(chromaShit, -0.02 / 300, Math.min(Math.max(elapsed * 20, 0), 1));
		blurVal = FlxMath.lerp(blurVal, 0, Math.min(Math.max(elapsed * 7, 0), 500));
		if (chroma != null)
		{
			chroma.setFloat('rOffset', chromaShit);
			chroma.setFloat('gOffset', 0);
			chroma.setFloat('bOffset', -chromaShit);
			blur.setFloat('blurWidth', blurVal);
			// las pasadas solo cuando se notan (en reposo la aberracion es de 0,08 px y el desenfoque, cero)
			var state:Int = (Math.abs(chromaShit) > 0.0002 ? 1 : 0) + (blurVal > 0.0001 ? 2 : 0);
			if (state != filterState)
			{
				filterState = state;
				var hud:Array<BitmapFilter> = [];
				if (state & 1 != 0) hud.push(chromaFilter);
				if (state & 2 != 0) hud.push(blurFilter);
				camGame.filters = state & 1 != 0 ? [chromaFilter] : null;
				camHUD.filters = hud.length > 0 ? hud : null;
			}
		}

		updateCamera();
		tiltCamera(elapsed);
	}

	/**
	 * El zoom de reposo, en el orden en que corrian sus Lua cada fotograma: events.lua (focado 0,7; introfocada 0,8;
	 * focada 0,6; cam: ZOOM_DAD con el rival y ZOOM_BF con el jugador) y despues script.lua (mid: 0,65).
	 */
	function updateZoom()
	{
		if (focado) defaultCamZoom = 0.7;
		if (introFocada)
		{
			defaultCamZoom = 0.8;
			if (foca2) zoomTween(0.8, 0.001);
		}
		if (focada) defaultCamZoom = 0.6;
		if (cam) defaultCamZoom = mustHit() ? ZOOM_BF : ZOOM_DAD;
		if (mid) defaultCamZoom = 0.65;
	}

	/**
	 * camMovement.lua: desde 0,4 s despues de empezar manda el siguiente punto de la camara: el centro de quien canta
	 * (mas lo de aqui abajo y su cameraPosition) y 30 px hacia su flecha. En una seccion de la GF
	 * el Lua daba error y no movia nada. Antes (y si no), sus "Camera Follow Pos": mid (1950, 1200), introfocada y
	 * prefight (1950, 1100), focada (1900, 1200), focus (2200, 1200) y follow.
	 */
	function updateCamera()
	{
		if (!startCam)
		{
			var pos:FlxPoint = null;
			if (focus) pos = FlxPoint.get(2200, 1200);
			if (introFocada) pos = FlxPoint.get(1950, 1100);
			if (focada) pos = FlxPoint.get(1900, 1200);
			if (prefight) pos = FlxPoint.get(1950, 1100);
			if (mid) pos = FlxPoint.get(1950, 1200);
			if (follow) pos = FlxPoint.get(followObj.x, followObj.y);
			if (pos != null)
			{
				play.isCameraOnForcedPos = true;
				camFollow.setPosition(pos.x, pos.y);
				pos.put();
			}
			return;
		}
		camMovement();
	}

	/** camMovement.lua, desde que empieza a seguir. */
	function camMovement()
	{
		if (gfSection()) return;
		var must:Bool = mustHit();
		var anim:String = null;
		if (dadSings) anim = curAnim(dad);
		else anim = curAnim(jake);
		if (must)
		{
			if (!gfSings) anim = curAnim(boyfriend);
			else anim = curAnim(gf);
		}
		if (anim != null)
		{
			var intensity:Float = 30;
			if (anim.startsWith('singLEFT')) { camOffY = 0; camOffX = -intensity; }
			if (anim.startsWith('singRIGHT')) { camOffY = 0; camOffX = intensity; }
			if (anim.startsWith('singUP')) { camOffX = 0; camOffY = -intensity; }
			if (anim.startsWith('singDOWN')) { camOffX = 0; camOffY = intensity; }
			if (anim.startsWith('idle')) { camOffX = 0; camOffY = 0; }
		}
		var x:Float;
		var y:Float;
		if (must)
		{
			x = boyfriend.x + boyfriend.width / 2 - 243 - boyfriend.cameraPosition[0];
			y = boyfriend.y + boyfriend.height / 2 - 15 + boyfriend.cameraPosition[1];
		}
		else
		{
			x = dad.x + dad.width / 2 + 484 + dad.cameraPosition[0];
			y = dad.y + dad.height / 2 - 29 + dad.cameraPosition[1];
		}
		play.isCameraOnForcedPos = true;
		camFollow.setPosition(x + camOffX, y + camOffY);
	}

	inline function curAnim(char:FlxSprite):String
		return (char != null && char.animation.curAnim != null) ? char.animation.curAnim.name : null;

	var tiltTarget:Float;

	/**
	 * Pibby apocalypse base: la camara se inclina 1,5 grados (izquierda +, derecha -) segun la animacion del que esta
	 * enfocado y vuelve a 0 con arriba, abajo o el reposo. El mod relanzaba cada fotograma un tween lineal de 0,5 s.
	 */
	function tiltCamera(elapsed:Float)
	{
		var anim:String = mustHit() ? (gfSings ? curAnim(gf) : curAnim(boyfriend)) : curAnim(dad);
		if (anim != null)
		{
			switch (anim)
			{
				case 'singLEFT' | 'singLEFT-alt': tiltTarget = 1.5;
				case 'singRIGHT' | 'singRIGHT-alt': tiltTarget = -1.5;
				case 'singUP' | 'singDOWN' | 'singUP-alt' | 'singDOWN-alt' | 'idle' | 'idle-alt': tiltTarget = 0;
			}
		}
		camGame.angle += (tiltTarget - camGame.angle) * Math.min(1, elapsed / 0.5);
	}

	/** iconMiddle.lua y add2Icon.lua. */
	function placeIcons()
	{
		play.iconP1.x = 620;
		play.iconP2.x = 520;
		updateIcons();
	}

	function updateIcons()
	{
		var p1 = play.iconP1;
		var p2 = play.iconP2;
		for (icon in [iconPibby, iconPibbyLose])
		{
			icon.scale.copyFrom(p1.scale);
			icon.y = p1.y;
		}
		for (icon in [iconJake, iconJakeLose])
		{
			icon.scale.copyFrom(p2.scale);
			icon.y = p2.y;
		}
		if (pibbyLoseShader != null) pibbyLoseShader.setFloat('iTime', haxe.Timer.stamp());
		if (play.health < 0.4) iconPibbyLose.visible = true;
		else
		{
			iconPibby.visible = true;
			iconPibbyLose.visible = false;
		}
		if (play.health < 1.6)
		{
			iconJakeLose.visible = false;
			iconJake.visible = true;
		}
		else
		{
			iconJakeLose.visible = true;
			iconJake.visible = false;
			if (jakeLoseShader != null) jakeLoseShader.setFloat('binaryIntensity', FlxG.random.float(4, 6));
		}
	}

	override function destroy()
	{
		camGame.filters = null;
		camHUD.filters = null;
		if (strumBase != null) for (p in strumBase) p.put();
		super.destroy();
	}
}
