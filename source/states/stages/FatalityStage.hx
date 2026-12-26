package states.stages;

import backend.Cards;
import flixel.addons.display.FlxBackdrop;
import flixel.math.FlxRect;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxAxes;
import objects.Character;
import objects.Note;
import objects.StrumNote;
import openfl.display.BlendMode;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import openfl.geom.Rectangle;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.SonicSplashes;
import substates.GameOverCustom;
import substates.GameOverSubstate;
#if hxvlc
import hxvlc.flixel.FlxVideoSprite;
#end

/**
 * "Fatality" (Vs Sonic.exe, carpeta FATAL), escenario "fatal". Port de stages/fatal.hx, data/fatality/*.lua y *.hx y
 * custom_events/PopProgram.hx del mod (tools/ports/sonic_exe_extras.py), con lo que el mod hace en el movil: alli no
 * mueve la ventana del juego ni abre programas aparte (HealthBar.exe, CorruptionBar.exe, PopUp.exe), lo hace todo
 * dentro del juego. Aqui igual, para no tocar la ventana:
 *  - Escritorio de fondo (Linux Mint): video en bucle y sin sonido, carpetas, barra de tareas con reloj. El juego va en
 *    una "ventana" de 720x540 en el centro (camGame y camHUD de 960x720 a 0,75) con borde de Windows 95.
 *  - Fondo pixel en tres partes: launchbase (con lluvia de letras FATAL ERROR, fatalrain.frag), el dominio de Fatal
 *    (desde "FatalityFlashin flash": las victimas bailan, matriz de letras fatal.frag) y el final ("3rdbg": true-fatal y
 *    BF pequeno; "glitchbgg": decimate y smear). "xd", "glitch" y "scream" con pseudo.frag; "bluescreen" lo apaga.
 *  - healthbar.lua: barra de vida de arriba (22 cuadros, icono que pierde por debajo del 20 %, botones que la cierran)
 *    y las manos de "Fatal Hand" que agarran el borde de la ventana. Sin barra de Psych.
 *  - popups.lua + PopProgram.hx: "PopProgram" abre ventanas de error (las variantes de "Set Fatal Popups"), que se
 *    cierran con el raton (visible solo en esta cancion, con el cursor del mod) o solas con el bot. Barra de corrupcion:
 *    con 15 abiertas durante 2 s todo tiembla, se llena de ventanas y BF muere (en el mod se cerraba el juego). La
 *    carta cafe lo evita una vez (cierra todas). "Disable Fatal Corruption" la apaga.
 *  - "Fatal Window Float" (vaiven) y "Fatal Window Roam" (ocho por la pantalla) mueven la ventana del juego, no la de
 *    Windows (con la carta morada no se mueve).
 *  - En el paso 2559, la pantalla de error final (sin pantalla completa). Se puede pausar (el mod no dejaba).
 *  - gameOver.hx: bf-fatal-dead y una de las nueve frases de Fatal con subtitulos (FatalityGameOver).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
@:access(states.stages.YouCantRunStage)
@:access(states.stages.objects.SonicSplashes)
class FatalityStage extends SonicStage
{
	static inline final STAGE:String = 'fatality/stage/';
	static inline final POPUP:String = 'fatality/popups/';
	static inline final BAR:String = 'fatality/healthbar/';
	static inline final OPPONENT_SKIN:String = 'fatality/NOTEFATAL_assets';
	static inline final CAM_W:Int = 960;
	static inline final CAM_H:Int = 720;
	static inline final DISPLAY_W:Int = 720;
	static inline final BORDER:Int = 6;
	static inline final MAX_POPUPS:Int = 16;
	static inline final DANGER_POPUPS:Int = 15;
	/** Mision 'gauge' (W9, 23/12/2026): cuentan las ventanas que llevan abiertas este rato (s), no las que el mod abre de golpe y limpia el solo, y
		solo hasta la avalancha del final (ms). Con mando, un cursor propio (PadCursor); con la carta amarilla, la mitad no llega a abrirse. */
	static inline final COUNT_AFTER:Float = 0.6;
	static inline final LAST_FLOOD:Float = 157500;
	/** Las ventanas que cierra un bloque amarillo. */
	static inline final BLOCK_CLOSES:Int = 3;
	var cursor:states.stages.objects.PadCursor;
	static inline final SQUARES:Int = 22;
	static final DESKTOP_FOLDERS:Array<String> = ['Android Studio', 'Memes', 'Godot', 'Funkin Lullaby Reboot', 'videos', 'flowery',
		'Mirror Modulation', 'Unofficial'];
	static final BORDER_LAYERS:Array<Array<Int>> = [[0xFFFFFFFF, 1], [0xFFC0C0C0, 3], [0xFF808080, 1], [0xFF000000, 1]];
	/** popups.lua (popupSettings): boton, hitbox (ancho, alto, desplazamiento), margen del boton y separacion. */
	static final POPUPS:Array<FatalPopupKind> = [
		{button: 'close', w: 200, h: 100, ox: 38, oy: 46, offset: 10},
		{button: 'close', w: 150, h: 100, ox: 16, oy: 14, offset: 10},
		{button: 'close', w: 200, h: 100, ox: 50, oy: 50, offset: 10, sep: 15},
		{button: 'ok', w: 100, h: 100, ox: 27, oy: 9, offset: 10},
		{button: 'leaveme', w: 200, h: 100, ox: 23, oy: 33, offset: 10},
		{button: 'yes', second: 'no', w: 200, h: 100, ox: 43, oy: 16, offset: 10, sep: 30},
		{button: 'ok', w: 150, h: 100, ox: 28, oy: 32, offset: 10},
		{button: 'close', w: 150, h: 150, ox: 38, oy: 33, offset: 10, wait: 2.5},
		{button: 'ok', w: 100, h: 100, ox: 33, oy: 24, offset: 4}
	];

	// fondo
	var bgIntro:Array<FlxSprite>;
	var bgGlitch:Array<FlxSprite>;
	var bgFinal:Array<FlxSprite>;
	var keepGlitch:Array<FlxSprite>;
	var victims:Array<FlxSprite>;
	var victimBop:Array<Int>;
	var rainMasks:Array<FlxSprite>;
	var frontSprites:Array<FlxSprite>;
	var curBG:String;

	// sombreadores
	var rain:ErrorHandledRuntimeShader;
	var matrix:ErrorHandledRuntimeShader;
	var pseudo:ErrorHandledRuntimeShader;
	var decimate:ErrorHandledRuntimeShader;
	var smear:ErrorHandledRuntimeShader;
	var canRain:Bool;
	var introRain:Bool;
	var rainIntensity:Float;
	var rainVelocity:Float;
	var targetRain:Float;
	var rainTime:Float;
	var matrixBright:Float;
	var targetMatrix:Float;
	var matrixTime:Float;
	var decimateTime:Float;
	var bgLoad:FlxSprite;
	var statix:FlxSprite;
	var statixTimer:FlxTimer;
	var pixelSplashes:Bool;
	var lastMustHit:Bool;

	// escritorio, camaras y ventana
	var wallpaperCam:FlxCamera;
	var handCam:FlxCamera;
	var borderCam:FlxCamera;
	var barCam:FlxCamera;
	var popupCam:FlxCamera;
	var windowBorder:FlxSprite;
	#if VIDEOS_ALLOWED
	var wallpaper:FlxVideoSprite;
	#end
	var camBaseX:Float;
	var camBaseY:Float;
	var windowMode:String;
	var homeX:Float;
	var homeY:Float;
	var floatStopping:Bool;
	var floatPhase:Float;
	var floatPeriod:Float;
	var floatAmplitude:Float;
	var floatTarget:Float;
	var roamReturning:Bool;
	var roamStartX:Float;
	var roamStartY:Float;
	var roamBlend:Float;
	var roamBack:Float;
	var roamTheta:Float;
	var roamPeriod:Float;
	var pathCenterX:Float;
	var pathReachX:Float;
	var pathTop:Float;
	var pathBottom:Float;

	// barra de vida y manos (healthbar.lua)
	var lifeFrame:FlxSprite;
	var life:FlxSprite;
	var iconWin:FlxSprite;
	var iconLose:FlxSprite;
	var barButtons:Array<FlxSprite>;
	var barBuilt:Bool;
	var barClosed:Bool;
	var lastSquares:Int;
	var iconLosing:Bool;
	var hands:Array<FatalHand>;

	// ventanas de error y corrupcion (popups.lua, PopProgram.hx)
	var popups:Array<FatalPopup>;
	var dyingPopups:Array<FatalPopup>;
	var enabledPopups:Array<Int>;
	var activePopup:FatalPopup;
	var secretSound:FlxSound;
	var corruptionBar:FlxSprite;
	var corruptionFill:FlxSprite;
	var corruptionBuilt:Bool;
	var corruptionActive:Bool;
	var corruptionLast:Int;
	var corruptionFlash:Float;
	var mechanicActive:Bool;
	var corruptionTriggered:Bool;
	var warningTime:Float;
	var fatalScreen:FlxSprite;
	var prevMouseVisible:Bool;
	var strumsDone:Bool;

	override function create()
	{
		super.create();
		splashStyle = SonicSplashes.blood(); // "Swap Pixel Combo" (segundo 0) la cambia a la pixel
		pixelSplashes = false;
		GameOverSubstate.custom = new FatalityGameOver();
		curBG = 'intro';
		canRain = false;
		introRain = true;
		rainIntensity = rainTime = matrixTime = decimateTime = 0;
		rainVelocity = 0.5;
		targetRain = 0.2;
		matrixBright = targetMatrix = 0.2;
		lastMustHit = false;
		windowMode = null;
		floatStopping = roamReturning = false;
		barBuilt = barClosed = iconLosing = false;
		lastSquares = -1;
		barButtons = [];
		hands = [];
		popups = [];
		dyingPopups = [];
		enabledPopups = [1];
		activePopup = null;
		corruptionBuilt = corruptionActive = corruptionTriggered = false;
		corruptionLast = -1;
		corruptionFlash = 0;
		mechanicActive = true;
		warningTime = -1;
		strumsDone = false;

		if (ClientPrefs.data.shaders)
		{
			rain = play.createRuntimeShader('fatality-fatalrain');
			rain.setFloat('rainIntensity', 0);
			rain.setFloat('iTime', 0);
			pseudo = play.createRuntimeShader('fatality-pseudo');
			pseudo.setFloat('sort', 0);
			pseudo.setFloat('iTime', 0);
			decimate = play.createRuntimeShader('fatality-decimate');
			decimate.setFloat('amount', 0.3);
			decimate.setFloat('colorize', 0.1);
			decimate.setFloat('speed', 1);
			decimate.setFloat('scale', 1);
			decimate.setFloat('iTime', 0);
			smear = play.createRuntimeShader('fatality-smear');
			smear.setFloat('amount', 0);
			smear.setFloat('angle', 0);
		}

		buildDesktop();
		buildBackground();
	}

	// ---------------------------------------------------------------- escritorio y ventana (stages/fatal.hx, onCreate)
	function buildDesktop()
	{
		wallpaperCam = new FlxCamera();
		wallpaperCam.bgColor = FlxColor.BLACK;
		handCam = new FlxCamera();
		handCam.bgColor = 0;
		borderCam = new FlxCamera();
		borderCam.bgColor = 0;
		barCam = new FlxCamera();
		barCam.bgColor = 0;
		popupCam = new FlxCamera();
		popupCam.bgColor = 0;
		// de abajo arriba: escritorio, manos, juego, HUD, camOther, borde, barras y ventanas de error
		for (cam in [camGame, camHUD, camOther]) FlxG.cameras.remove(cam, false);
		FlxG.cameras.add(wallpaperCam, false);
		FlxG.cameras.add(handCam, false);
		FlxG.cameras.add(camGame, true);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camOther, false);
		FlxG.cameras.add(borderCam, false);
		FlxG.cameras.add(barCam, false);
		FlxG.cameras.add(popupCam, false);

		camGame.bgColor = FlxColor.BLACK;
		camBaseX = (FlxG.width - CAM_W) / 2;
		camBaseY = (FlxG.height - CAM_H) / 2;
		for (cam in [camGame, camHUD])
		{
			cam.setSize(CAM_W, CAM_H);
			cam.x = camBaseX;
			cam.y = camBaseY;
			cam.flashSprite.scaleX = cam.flashSprite.scaleY = DISPLAY_W / CAM_W;
		}

		#if VIDEOS_ALLOWED
		wallpaper = new FlxVideoSprite();
		wallpaper.cameras = [wallpaperCam];
		wallpaper.volumeAdjust = 0;
		wallpaper.bitmap.onFormatSetup.add(function()
		{
			if (wallpaper.bitmap.bitmapData == null) return;
			wallpaper.setGraphicSize(FlxG.width, FlxG.height);
			wallpaper.updateHitbox();
			wallpaper.screenCenter();
		});
		add(wallpaper);
		if (wallpaper.load(Paths.video('fatality/wallpaper'), [':no-audio', 'input-repeat=65535']))
			new FlxTimer().start(0.001, function(_) { wallpaper.play(); });
		#end

		inline function desktop(key:String):FlxSprite
		{
			var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('fatality/desktop/' + key));
			spr.cameras = [wallpaperCam];
			add(spr);
			return spr;
		}
		inline function label(text:String):FlxText
		{
			var txt:FlxText = new FlxText(0, 0, 1000, text);
			txt.setFormat(Paths.font('fatality-ubuntusans.ttf'), 100, FlxColor.WHITE, CENTER);
			txt.scale.set(0.08, 0.08);
			txt.updateHitbox();
			txt.cameras = [wallpaperCam];
			add(txt);
			return txt;
		}
		for (i in 0...DESKTOP_FOLDERS.length)
		{
			var icon:FlxSprite = desktop('desktopIcons/1');
			icon.scale.set(0.325, 0.325);
			icon.updateHitbox();
			icon.setPosition(30, icon.height * i + 30 * i);
			var name:FlxText = label(DESKTOP_FOLDERS[i]);
			name.setPosition(icon.x - icon.width + 10, icon.y + icon.height + 3);
		}
		var bar:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, 20, 0xFF1C1C20);
		bar.cameras = [wallpaperCam];
		bar.y = FlxG.height - bar.height;
		add(bar);
		var mint:FlxSprite = desktop('desktopIcons/mint');
		mint.scale.set(0.043, 0.043);
		mint.updateHitbox();
		mint.setPosition(bar.x + 2, bar.y + 2);
		for (i in 1...9)
		{
			var icon:FlxSprite = desktop('desktopIcons/' + i);
			icon.scale.set(0.16, 0.16);
			icon.updateHitbox();
			icon.setPosition(10 + icon.width * i + 6 * i, bar.y + 2);
		}
		var clock:FlxText = label(DateTools.format(Date.now(), '%H:%M'));
		clock.setPosition(FlxG.width - clock.width + 30, bar.y + 8);
		var trayX:Float = clock.x + clock.width / 2 - 17;
		var tray:Array<String> = ['volume', 'network', 'printer', 'notifications'];
		for (i in 0...tray.length)
		{
			var icon:FlxSprite = desktop(tray[i]);
			icon.scale.set(0.14, 0.14);
			icon.updateHitbox();
			trayX -= icon.width + (i == 0 ? 0 : 8);
			icon.setPosition(trayX, bar.y + 5);
		}
		var mintLine:FlxSprite = new FlxSprite(mint.x + 23, mint.y - 1).makeGraphic(1, Std.int(bar.height - 2), 0xFF303036);
		mintLine.cameras = [wallpaperCam];
		add(mintLine);

		// borde de la ventana del juego
		var boxW:Int = DISPLAY_W;
		var boxH:Int = Std.int(DISPLAY_W * CAM_H / CAM_W);
		var borderW:Int = boxW + BORDER * 2;
		var borderH:Int = boxH + BORDER * 2;
		windowBorder = new FlxSprite().makeGraphic(borderW, borderH, FlxColor.TRANSPARENT, true);
		var inset:Int = 0;
		for (layer in BORDER_LAYERS)
		{
			windowBorder.pixels.fillRect(new Rectangle(inset, inset, borderW - inset * 2, borderH - inset * 2), layer[0]);
			inset += layer[1];
		}
		windowBorder.pixels.fillRect(new Rectangle(BORDER, BORDER, boxW, boxH), FlxColor.TRANSPARENT);
		windowBorder.dirty = true;
		windowBorder.antialiasing = false;
		windowBorder.scrollFactor.set();
		windowBorder.cameras = [borderCam];
		add(windowBorder);
		updateBorder();
	}

	/** Donde esta la ventana del juego en la pantalla (la que mueven Float y Roam). */
	inline function boxW():Float return camGame.width * camGame.flashSprite.scaleX;
	inline function boxH():Float return camGame.height * camGame.flashSprite.scaleY;
	inline function boxX():Float return camGame.x + camGame.width / 2 - boxW() / 2;
	inline function boxY():Float return camGame.y + camGame.height / 2 - boxH() / 2;

	function updateBorder()
	{
		windowBorder.x = boxX() - BORDER;
		windowBorder.y = boxY() - BORDER;
	}

	// ---------------------------------------------------------------- fondo
	function buildBackground()
	{
		rainMasks = [];
		frontSprites = [];
		keepGlitch = [];
		victims = [];
		victimBop = [];
		inline function sprite(path:String, x:Float, y:Float, scale:Float, scroll:Float, ?anim:String, fps:Int = 24,
				loop:Bool = true):FlxSprite
		{
			return setup(new FlxSprite(x, y), path, scale, scroll, anim, fps, loop);
		}
		inline function backdrop(path:String, x:Float, y:Float, scale:Float, scroll:Float, velocity:Float, spacing:Float,
				?anim:String = 'idle'):FlxSprite
		{
			var spr:FlxBackdrop = new FlxBackdrop(null, FlxAxes.X, spacing, 0);
			spr.setPosition(x, y);
			setup(spr, path, scale, scroll, anim == '' ? null : anim, 12, true);
			spr.velocity.x = velocity;
			return spr;
		}
		inline function mask(scroll:Float):FlxSprite
		{
			var spr:FlxSprite = sprite('bgmask', 0, 0, 4, scroll);
			if (rain != null)
			{
				spr.shader = rain;
				spr.blend = BlendMode.ADD;
			}
			rainMasks.push(spr);
			return spr;
		}
		inline function victim(name:String, x:Float, y:Float, bop:Int, flip:Bool):FlxSprite
		{
			var spr:FlxSprite = sprite('domain/' + name, x, y, 4, 1, 'dance', 24, false);
			spr.flipX = flip;
			victims.push(spr);
			victimBop.push(bop);
			return spr;
		}

		bgIntro = [
			sprite('launchbase/fondo1', 0, 0, 4, 0.2, 'fondo_gif'),
			sprite('launchbase/agua1', 0, 700, 4, 0.4, 'agua'),
			sprite('launchbase/montanas', -1, 462, 4, 0.4),
			sprite('launchbase/agua2', 0, 800, 4, 0.5, 'agua2'),
			sprite('launchbase/pla', 2, -49, 4, 0.5),
			mask(0.8),
			sprite('launchbase/planta', 0, 1000, 4, 0.8),
			sprite('launchbase/piso', 0, 1120, 4, 1)
		];
		var glitchMask:FlxSprite = sprite('bgmask', 0, 0, 4, 0.2); // la matriz de letras (fatal.frag)
		var glitchMountains:FlxSprite = sprite('domain/montanas', 73.5, 56, 4, 0.4, 'idle', 12);
		var glitchFront:FlxSprite = mask(2);
		keepGlitch = [glitchMask, glitchMountains, glitchFront];
		bgGlitch = [
			glitchMask,
			backdrop('domain/popupsbg', 0, -400, 3, 0.2, -200, 80),
			glitchMountains,
			backdrop('domain/popupsbg', 0, 100, 4, 0.4, -400, 80),
			sprite('domain/edificios', 30, 70, 4, 0.5, 'idle', 12),
			sprite('domain/planta2', 0, 1000, 4, 0.8),
			mask(0.8),
			sprite('domain/piso2', 0, 1120, 4, 1),
			backdrop('domain/piso2fatal', 0, 1120, 4, 1, -100, 40, ''), // sin animacion
			victim('Bot', -1800, 20, 4, false),
			victim('tails', -800, 20, 2, false),
			victim('mecha-and-egg', 1700, -80, 4, true),
			victim('knux', 300, 20, 2, false),
			glitchFront
		];
		var finalFront:FlxSprite = mask(2);
		bgFinal = [
			backdrop('domain/popupsbg', 0, -400, 2, 0.3, -600, 80),
			backdrop('domain/popupsbg', 0, 0, 4, 0.3, -1200, 80),
			sprite('final/finaledificios', -220, -150, 4, 0.4, 'idle', 12),
			sprite('final/pops', -220, -150, 4, 0.6, 'idle', 12),
			finalFront,
			sprite('final/bush', -300, -130, 4, 0.8),
			sprite('final/floor', -401, -130, 4, 1)
		];
		bgGlitch[1].color = 0xFF474747;
		bgGlitch[3].color = 0xFFBBBBBB;
		bgFinal[0].color = 0xFF4D0000;
		bgFinal[1].color = 0xFFAF0000;
		frontSprites = [glitchFront, finalFront];
		for (list in [bgIntro, bgGlitch, bgFinal])
		{
			for (spr in list)
			{
				if (list != bgIntro) spr.visible = false;
				if (!frontSprites.contains(spr)) add(spr); // detras de los personajes (create va antes que ellos)
			}
		}
	}

	function setup(spr:FlxSprite, path:String, scale:Float, scroll:Float, anim:String, fps:Int, loop:Bool):FlxSprite
	{
		if (anim != null)
		{
			spr.frames = Paths.getSparrowAtlas(STAGE + path);
			spr.animation.addByPrefix(anim, anim, fps, loop);
			spr.animation.play(anim, true);
		}
		else spr.loadGraphic(Paths.image(STAGE + path));
		spr.scale.set(scale, scale); // sin updateHitbox, como el mod
		spr.scrollFactor.set(scroll, scroll);
		spr.antialiasing = false;
		return spr;
	}

	override function createPost()
	{
		super.createPost();
		for (spr in frontSprites) add(spr);

		// healthbar.lua: sin la barra de Psych; la del mod sale con "FatalityFlashin flash"
		play.healthBar.visible = play.iconP1.visible = play.iconP2.visible = false;
		// cleanResolution.hx: el combo dentro de la ventana; el resto del HUD, centrado en ella
		if (!ClientPrefs.data.middleScroll)
		{
			play.comboGroup.x -= (FlxG.width - CAM_W) / 2;
			play.comboGroup.y += 100 * (ClientPrefs.data.downScroll ? -1 : 1);
		}
		play.uiGroup.x -= (FlxG.width - CAM_W) / 2;

		FlxSprite.defaultAntialiasing = false;
		camGame.pixelPerfectRender = camHUD.pixelPerfectRender = true;
		play.addCharacterToList('fatality-bf-tiny', 0);
		play.addCharacterToList('fatality-true-fatal', 1);
		if (ClientPrefs.data.shaders) shaders.ShaderWarmup.one(play.createRuntimeShader('fatality-fatal')); // el del fondo del final, que se crea a mitad
		layoutStrums();
		for (note in play.unspawnNotes) if (!note.mustPress) note.texture = OPPONENT_SKIN;

		if (pseudo != null) setFilters([pseudo]);
		bgLoad = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE);
		bgLoad.cameras = [camOther];
		bgLoad.alpha = 0;
		add(bgLoad);

		// FatalityFlashin.lua: estatica en el HUD
		statix = new FlxSprite();
		statix.frames = Paths.getSparrowAtlas('fatality/statix');
		statix.animation.addByPrefix('glitch', 'idle', 44, true);
		statix.scale.set(3.2, 2.45);
		statix.updateHitbox();
		statix.cameras = [camHUD];
		statix.visible = false;
		add(statix);

		// popups.lua: el raton (solo en esta cancion) con el cursor del mod
		prevMouseVisible = FlxG.mouse.visible;
		FlxG.mouse.load(Paths.image(POPUP + 'cursor', null, false).bitmap, 1.2);
		FlxG.mouse.visible = true;
		cursor = new states.stages.objects.PadCursor(play, popupCam, 1.2, Paths.image(POPUP + 'cursor'), false);
		cursor.enabled = true;
		play.gaugePeak = 0;
		play.blockCounter = function(count:Int) for (i in 0...BLOCK_CLOSES * count) if (popups.length > 0) closePopup(popups[0]);

		// lo que sale a mitad de cancion, ya cargado
		SonicSplashes.precache('BloodSplashPixel', 'BloodSplashPixelHOLD');
		for (i in 1...10) Paths.getSparrowAtlas(POPUP + 'popup-variant-$i');
		for (name in ['XButton', 'closeButton', 'closeDisabledButton', 'okButton', 'leavemeButton', 'yesButton', 'noButton'])
			Paths.getSparrowAtlas(POPUP + 'buttons/' + name);
		for (name in ['bar', 'life', 'icon_win', 'icon_lose', 'MButton', 'XButton', 'corruption_bar', 'corruption_fill']) Paths.image(BAR + name);
		Paths.getSparrowAtlas(BAR + 'hand');
		Paths.image('fatality/fatalscreen');
		Paths.sound('fatality/simplejumpsound');
	}

	/** stages/fatal.hx: flechas del rival con NOTEFATAL pegadas a la izquierda y las de BF a la derecha de la ventana. */
	function layoutStrums()
	{
		if (strumsDone || play.strumLineNotes.length < 8) return;
		strumsDone = true;
		var middle:Bool = ClientPrefs.data.middleScroll;
		for (i in 0...8)
		{
			var strum:StrumNote = play.strumLineNotes.members[i];
			if (i < 4)
			{
				strum.texture = OPPONENT_SKIN;
				if (!middle) strum.x = 10 + strum.width * i;
			}
			else if (!middle) strum.x = (CAM_W - 10 - strum.width * 4) + strum.width * (i - 4);
			if (middle) strum.x += (CAM_W - FlxG.width) / 2;
		}
	}

	function setFilters(shaders:Array<ErrorHandledRuntimeShader>)
	{
		var filters:Array<BitmapFilter> = shaders.length > 0 ? [for (shader in shaders) new ShaderFilter(shader)] : null;
		camGame.filters = filters;
		camHUD.filters = filters;
	}

	override function startSong()
	{
		canRain = true;
	}

	// ---------------------------------------------------------------- cada fotograma
	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		layoutStrums();
		FlxG.mouse.visible = cursor == null || !cursor.on;

		if (curStep >= 2242 && (!camHUD.exists || !camHUD.alive || !camGame.exists || !camGame.alive))
			camGame.alive = camGame.exists = camHUD.alive = camHUD.exists = true;

		if (rain != null && canRain)
		{
			if (introRain) rainIntensity += elapsed / 100;
			else rainIntensity = FlxMath.bound(rainIntensity + elapsed / 10, 0, targetRain);
			rain.setFloat('rainIntensity', rainIntensity);
			rainTime += elapsed * rainVelocity;
			rain.setFloat('iTime', rainTime);
		}
		if (curBG != 'intro' && matrix != null)
		{
			matrixTime += elapsed * matrixBright * 5;
			matrix.setFloat('iTime', matrixTime);
			matrixBright = FlxMath.lerp(matrixBright, targetMatrix, elapsed * 3);
			matrix.setFloat('brightint', matrixBright);
		}
		if (curBG == 'ending' && decimate != null)
		{
			decimateTime += elapsed;
			decimate.setFloat('iTime', decimateTime);
			smear.setFloat('amount', FlxG.random.float(0, 0.035));
			smear.setFloat('angle', FlxG.random.float(0, 1));
		}

		if (windowMode == 'float') updateFloat(elapsed);
		else if (windowMode == 'roam') updateRoam(elapsed);
		updateBorder();

		updateHands(elapsed);
		cursor.update(elapsed);
		updateLifeBar();
		updatePopups(elapsed);
		updateCorruption(elapsed);
	}

	override function sectionHit()
	{
		// el zoom de cada lado (cam.OGZoom en el mod)
		var section = PlayState.SONG.notes[curSection];
		var mustHit:Bool = section != null && section.mustHitSection;
		if (mustHit != lastMustHit && !tweenCamZoom) play.defaultCamZoom = mustHit ? 1 : 0.4;
		lastMustHit = mustHit;
	}

	override function beatHit()
	{
		super.beatHit();
		if (curBG != 'fatal') return;
		for (i in 0...victims.length)
			if (curBeat % victimBop[i] == 0 && victims[i].exists) victims[i].animation.play('dance', true);
		if (curBeat % 4 == 0) matrixBright = 1;
	}

	override function stepHit()
	{
		// PopProgram.hx: la pantalla de error del final (en el mod, a pantalla completa)
		if (curStep >= 2559 && fatalScreen == null)
		{
			fatalScreen = new FlxSprite().loadGraphic(Paths.image('fatality/fatalscreen'));
			fatalScreen.antialiasing = false;
			fatalScreen.setGraphicSize(FlxG.width, FlxG.height);
			fatalScreen.updateHitbox();
			fatalScreen.screenCenter();
			fatalScreen.scrollFactor.set();
			fatalScreen.cameras = [popupCam];
			add(fatalScreen);
		}
	}

	// ---------------------------------------------------------------- eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		switch (eventName)
		{
			case 'FatalityFlashin':
				flashin(value1.trim());

			case 'Swap Pixel Combo':
				pixelSplashes = !pixelSplashes;
				if (splashes != null)
				{
					splashes.style = pixelSplashes ? YouCantRunStage.pixelSplashStyle() : SonicSplashes.blood();
					splashes.loadHolds();
				}

			case 'PopProgram':
				for (i in 0...backend.CardLife.roll()) spawnPopup(false); // carta amarilla: ninguna, una o (casi nunca) dos

			case 'Clear Fatal Popups':
				clearPopups();

			case 'Set Fatal Popups':
				enabledPopups = [];
				for (part in value1.split(','))
				{
					var kind:Null<Int> = Std.parseInt(part.trim());
					if (kind != null && kind >= 1 && kind <= POPUPS.length) enabledPopups.push(kind);
				}
				if (enabledPopups.length == 0) enabledPopups = [1];

			case 'Disable Fatal Corruption':
				mechanicActive = false;
				warningTime = -1;

			case 'Fatal Hand':
				handEvent(value1.trim().toLowerCase(), value2.trim());

			case 'Fatal Window Float':
				floatEvent(value1.trim().toLowerCase(), value2.trim());

			case 'Fatal Window Roam':
				if (value1.trim() == '') hideCorruptionBar(); // popups.lua
				roamEvent(value1.trim().toLowerCase(), value2.trim());
		}
	}

	function flashin(value:String)
	{
		if (value == 'flash' || value == '3rdbg') showStatix();
		switch (value)
		{
			case 'xd':
				if (pseudo != null) FlxTween.num(0, 1, Conductor.crochet / 500, null, function(v:Float) pseudo.setFloat('sort', v));

			case 'flash':
				if (!barBuilt) buildLifeBar();
				if (!corruptionBuilt) buildCorruptionBar();
				canRain = introRain = false;
				rainVelocity = 1;
				rainIntensity = 0;
				if (rain != null) rain.setFloat('rainIntensity', 0);
				quickCamera(1);
				setFilters([]);
				for (spr in bgIntro) killSprite(spr);
				bgIntro = [];
				for (spr in bgGlitch) spr.visible = true;
				if (ClientPrefs.data.shaders)
				{
					matrix = play.createRuntimeShader('fatality-fatal');
					matrix.setFloat('iTime', 0);
					matrixBright = 0.2;
					matrix.setFloat('brightint', matrixBright);
					bgGlitch[0].shader = matrix;
				}
				curBG = 'fatal';

			case 'rain':
				canRain = !canRain;
				rainIntensity = 0;
				if (rain != null) rain.setFloat('rainIntensity', 0);

			case '3rdbg':
				curBG = 'ending';
				for (spr in bgGlitch) if (!keepGlitch.contains(spr)) killSprite(spr);
				for (spr in bgFinal) spr.visible = true;
				play.triggerEvent('Change Character', 'dad', 'fatality-true-fatal', Conductor.songPosition);
				play.triggerEvent('Change Character', 'bf', 'fatality-bf-tiny', Conductor.songPosition);
				dad.setPosition(-224, 0);
				boyfriend.setPosition(-8, 750);
				dadCam.set(0, 200);
				bfCam.set(0, 600);
				quickCamera(2);
				targetMatrix = 0.5;
				pauseMini = 'fatality-3';

			case 'glitch':
				play.camZoomingDecay = 0;
				camGame.alive = camGame.exists = camHUD.alive = camHUD.exists = false;
				if (pseudo != null) FlxTween.num(0, 1, Conductor.crochet / 500, null, function(v:Float) pseudo.setFloat('sort', v));
				if (bgLoad != null)
				{
					bgLoad.color = FlxColor.WHITE;
					bgLoad.blend = BlendMode.NORMAL;
					FlxTween.cancelTweensOf(bgLoad);
					FlxTween.tween(bgLoad, {alpha: 0.5}, 0.2);
				}

			case 'glitchbgg':
				camGame.alive = camGame.exists = camHUD.alive = camHUD.exists = true;
				if (smear != null) setFilters([smear]);
				if (decimate != null) for (spr in bgFinal) spr.shader = decimate;
				targetRain = 0.5;
				rainVelocity = 2;
				if (bgLoad != null)
				{
					FlxTween.cancelTweensOf(bgLoad);
					remove(bgLoad, true);
					bgLoad.destroy();
					bgLoad = null;
				}
				if (ClientPrefs.data.flashing) camHUD.flash(0xFFFF0000, 1, null, true);
				play.camZoomingDecay = 1;
				targetMatrix = 1;
				bgFinal[0].acceleration.x = -1000;
				bgFinal[1].acceleration.x = -2000;

			case 'scream':
				if (smear != null && pseudo != null)
				{
					setFilters([smear, pseudo]);
					FlxTween.num(0, 2, Conductor.crochet / (1000 / 8), null, function(v:Float) pseudo.setFloat('sort', v));
				}

			case 'bluescreen':
				setFilters([]);
				camGame.visible = camHUD.visible = false;
		}
	}

	/** cameraSpeed altisimo un momento (la camara salta a su sitio) y luego `speed`. */
	function quickCamera(speed:Float)
	{
		play.cameraSpeed = 9999;
		new FlxTimer().start(0.1, function(_) { play.cameraSpeed = speed; });
	}

	function killSprite(spr:FlxSprite)
	{
		remove(spr, true);
		spr.destroy();
	}

	function showStatix()
	{
		statix.visible = true;
		statix.animation.play('glitch', true);
		FlxG.sound.play(Paths.sound('fatality/simplejumpsound'));
		if (statixTimer != null) statixTimer.cancel();
		statixTimer = new FlxTimer().start(0.2, function(_) { statix.visible = false; });
	}

	// ---------------------------------------------------------------- Fatal Window Float / Roam (fatalEventsMobile.hx)
	function beginMotion(mode:String)
	{
		if (windowMode == null)
		{
			homeX = Math.round(boxX());
			homeY = Math.round(boxY());
		}
		windowMode = mode;
	}

	function moveWindow(x:Float, y:Float)
	{
		for (cam in [camGame, camHUD])
		{
			cam.x = camBaseX + (Math.round(x) - homeX);
			cam.y = camBaseY + (Math.round(y) - homeY);
		}
	}

	function finishMotion()
	{
		if (windowMode == null) return;
		windowMode = null;
		floatStopping = roamReturning = false;
		for (cam in [camGame, camHUD])
		{
			cam.x = camBaseX;
			cam.y = camBaseY;
		}
	}

	function floatEvent(command:String, seconds:String)
	{
		if (command == 'stop' || command == 'parar')
		{
			if (windowMode == 'float')
			{
				floatStopping = true;
				floatTarget = 0;
			}
			return;
		}
		if (windowMode == 'roam' || Cards.on('purple')) return;
		var pixels:Float = Std.parseFloat(command);
		var time:Float = Std.parseFloat(seconds);
		floatTarget = Math.isNaN(pixels) ? boxW() * 0.05 : Math.abs(pixels);
		floatPeriod = (Math.isNaN(time) || time <= 0) ? 5 : time;
		floatStopping = false;
		if (windowMode != 'float')
		{
			beginMotion('float');
			floatPhase = floatAmplitude = 0;
		}
	}

	function updateFloat(elapsed:Float)
	{
		floatPhase += elapsed * Math.PI * 2 / floatPeriod;
		floatAmplitude += (floatTarget - floatAmplitude) * Math.min(1, elapsed * 1.5);
		if (floatStopping && floatAmplitude < 0.5)
		{
			finishMotion();
			return;
		}
		moveWindow(homeX + Math.sin(floatPhase) * floatAmplitude, homeY);
	}

	function roamEvent(command:String, seconds:String)
	{
		if (command == 'return' || command == 'stop' || command == 'regresar' || command == 'volver')
		{
			if (windowMode == 'roam' && !roamReturning)
			{
				roamReturning = true;
				roamBack = 0;
			}
			return;
		}
		if (windowMode == 'roam' || Cards.on('purple')) return;
		var time:Float = Std.parseFloat(seconds);
		roamPeriod = (Math.isNaN(time) || time <= 0) ? 8 : time;
		beginMotion('roam');
		roamStartX = boxX() + boxW() / 2;
		roamStartY = boxY() + boxH() / 2;
		// el ocho dentro de la pantalla (una sola pantalla: los margenes del mod, 24 px)
		var margin:Float = 24;
		var minX:Float = boxW() / 2 + margin;
		var maxX:Float = FlxG.width - boxW() / 2 - margin;
		if (maxX < minX) minX = maxX = FlxG.width / 2;
		pathCenterX = (minX + maxX) / 2;
		pathReachX = (maxX - minX) / 2;
		pathTop = boxH() / 2 + margin;
		pathBottom = FlxG.height - boxH() / 2 - margin;
		if (pathBottom < pathTop) pathTop = pathBottom = (pathTop + pathBottom) / 2;
		roamTheta = 0;
		var best:Float = Math.POSITIVE_INFINITY;
		for (k in 0...96)
		{
			var t:Float = k * Math.PI * 2 / 96;
			var dx:Float = pathX(t) - roamStartX;
			var dy:Float = pathY(t) - roamStartY;
			if (dx * dx + dy * dy < best)
			{
				best = dx * dx + dy * dy;
				roamTheta = t;
			}
		}
		roamBlend = roamBack = 0;
		roamReturning = false;
	}

	inline function pathX(t:Float):Float return pathCenterX + pathReachX * Math.sin(t);
	inline function pathY(t:Float):Float return (pathTop + pathBottom) / 2 + (pathBottom - pathTop) / 2 * Math.sin(t * 2);
	inline function smooth(t:Float):Float return t * t * (3 - 2 * t);

	function updateRoam(elapsed:Float)
	{
		roamTheta += elapsed * Math.PI * 2 / roamPeriod;
		roamBlend = Math.min(1, roamBlend + elapsed / 1.5);
		var eased:Float = smooth(roamBlend);
		var x:Float = roamStartX + (pathX(roamTheta) - roamStartX) * eased;
		var y:Float = roamStartY + (pathY(roamTheta) - roamStartY) * eased;
		if (roamReturning)
		{
			roamBack = Math.min(1, roamBack + elapsed / 2.2);
			var homing:Float = smooth(roamBack);
			x += (homeX + boxW() / 2 - x) * homing;
			y += (homeY + boxH() / 2 - y) * homing;
			if (roamBack >= 1)
			{
				finishMotion();
				return;
			}
		}
		moveWindow(x - boxW() / 2, y - boxH() / 2);
	}

	// ---------------------------------------------------------------- barra de vida y manos (healthbar.lua)
	function buildLifeBar()
	{
		barBuilt = true;
		var x:Float = (FlxG.width - 462) / 2;
		var y:Float = 24;
		inline function part(name:String, px:Float, py:Float):FlxSprite
		{
			var spr:FlxSprite = new FlxSprite(x + px, y + py).loadGraphic(Paths.image(BAR + name));
			spr.antialiasing = false;
			spr.cameras = [barCam];
			add(spr);
			return spr;
		}
		lifeFrame = part('bar', 0, 0);
		life = part('life', 10, 29);
		iconWin = part('icon_win', 419, 12);
		iconLose = part('icon_lose', 419, 12);
		iconLose.visible = false;
		var buttonNames:Array<String> = ['MButton', 'XButton'];
		var buttonX:Array<Float> = [372, 390];
		for (i in 0...buttonNames.length)
		{
			var button:FlxSprite = new FlxSprite(x + buttonX[i], y + 4).loadGraphic(Paths.image(BAR + buttonNames[i]), true, 15, 15);
			button.animation.add('up', [0], 1, false);
			button.animation.add('down', [1], 1, false);
			button.animation.play('up', true);
			button.antialiasing = false;
			button.cameras = [barCam];
			add(button);
			barButtons.push(button);
		}
		lastSquares = -1;
		setClip(life, SQUARES, 394, 15);
	}

	function setClip(spr:FlxSprite, squares:Int, width:Float, height:Float)
	{
		spr.clipRect = new FlxRect(0, 0, Math.floor(squares * width / SQUARES + 0.5), height);
	}

	function updateLifeBar()
	{
		if (!barBuilt || barClosed) return;
		for (button in barButtons)
		{
			var over:Bool = cursor.overlaps(button, barCam);
			button.animation.play(over && cursor.pressed ? 'down' : 'up', true);
			if (over && cursor.justReleased)
			{
				barClosed = true;
				for (spr in [lifeFrame, life, iconWin, iconLose].concat(barButtons)) spr.visible = false;
				return;
			}
		}
		var percent:Float = FlxMath.bound(play.health / 2 * 100, 0, 100);
		var losing:Bool = percent < 20;
		if (losing != iconLosing)
		{
			iconLosing = losing;
			iconWin.visible = !losing;
			iconLose.visible = losing;
		}
		var squares:Int = Math.floor(percent / 100 * SQUARES + 0.5);
		if (squares != lastSquares)
		{
			lastSquares = squares;
			setClip(life, squares, 394, 15);
		}
	}

	function handEvent(edges:String, positions:String)
	{
		if (!barBuilt) return; // en el mod solo con la barra (desde "flash")
		if (edges == 'release' || edges == 'soltar')
		{
			for (hand in hands)
			{
				hand.phase = 'out';
				hand.time = 0;
			}
			return;
		}
		var edgeList:Array<String> = [for (e in edges.split(',')) if (e.trim() != '') e.trim()];
		var posList:Array<String> = positions == '' ? [] : [for (p in positions.split(',')) p.trim()];
		for (i in 0...edgeList.length)
		{
			var pos:Float = posList.length > 0 ? Std.parseFloat(posList[Std.int(Math.min(i, posList.length - 1))]) : Math.NaN;
			spawnHand(edgeList[i], pos);
		}
	}

	function spawnHand(edge:String, position:Float)
	{
		if (edge == 'random') edge = ['top', 'bottom', 'left', 'right'][FlxG.random.int(0, 3)];
		if (Math.isNaN(position)) position = FlxG.random.float(0.1, 0.9);
		// el sitio de la ventana sin mover (la mano sigue luego a la ventana)
		var x:Float = (FlxG.width - DISPLAY_W) / 2;
		var y:Float = (FlxG.height - DISPLAY_W * CAM_H / CAM_W) / 2;
		var w:Float = DISPLAY_W;
		var h:Float = DISPLAY_W * CAM_H / CAM_W;
		var tx:Float, ty:Float, angle:Float, outX:Float = 0, outY:Float = 0;
		switch (edge)
		{
			case 'top':
				tx = x + position * w; ty = y; angle = 0; outY = -1;
			case 'bottom':
				tx = x + position * w; ty = y + h; angle = 180; outY = 1;
			case 'left':
				tx = x; ty = y + position * h; angle = 270; outX = -1;
			default:
				tx = x + w; ty = y + position * h; angle = 90; outX = 1;
		}
		var spr:FlxSprite = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas(BAR + 'hand');
		spr.animation.addByPrefix('up', 'hand up', 12, false);
		spr.animation.addByPrefix('grab', 'hand grab ', 8, false);
		spr.animation.play('up', true);
		spr.antialiasing = false;
		spr.angle = angle;
		spr.cameras = [handCam];
		add(spr);
		var hand:FatalHand = new FatalHand(spr);
		hand.x = tx - outX * 9 - spr.width / 2; // 9 px por dentro del borde
		hand.y = ty - outY * 9 - spr.height / 2;
		hand.awayX = outX * 140;
		hand.awayY = outY * 140;
		hands.push(hand);
		updateHands(0);
	}

	function updateHands(elapsed:Float)
	{
		var dx:Float = camGame.x - camBaseX;
		var dy:Float = camGame.y - camBaseY;
		var i:Int = hands.length;
		while (--i >= 0)
		{
			var hand:FatalHand = hands[i];
			hand.time += elapsed;
			var t:Float = Math.min(1, hand.time / 0.45);
			var away:Float = 0;
			if (hand.phase == 'in')
			{
				away = (1 - t) * (1 - t);
				if (t >= 1)
				{
					hand.phase = 'held';
					hand.sprite.animation.play('grab', true);
				}
			}
			else if (hand.phase == 'out')
			{
				away = t * t;
				if (t >= 1)
				{
					killSprite(hand.sprite);
					hands.splice(i, 1);
					continue;
				}
			}
			hand.sprite.setPosition(hand.x + dx + hand.awayX * away, hand.y + dy + hand.awayY * away);
		}
	}

	// ---------------------------------------------------------------- ventanas de error (popups.lua)
	function pickVariant():Int
	{
		var total:Float = 0;
		for (kind in enabledPopups) total += kind == 1 ? 1 : 3;
		var roll:Float = FlxG.random.float(0, total);
		for (kind in enabledPopups)
		{
			roll -= kind == 1 ? 1 : 3;
			if (roll <= 0) return kind;
		}
		return enabledPopups[enabledPopups.length - 1];
	}

	function popupPart(popup:FatalPopup, name:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas(POPUP + 'buttons/' + name);
		spr.animation.addByPrefix('idle', name + ' idle', 0, false);
		spr.animation.play('idle', true);
		spr.antialiasing = false;
		spr.scale.set(popup.scale, popup.scale);
		spr.updateHitbox();
		spr.cameras = [popupCam];
		add(spr);
		popup.parts.push(spr);
		return spr;
	}

	function spawnPopup(flood:Bool)
	{
		if (!flood && popups.length >= MAX_POPUPS) closePopup(popups[0]);
		var variant:Int = FlxG.random.bool(0.4) ? 9 : pickVariant();
		var kind:FatalPopupKind = POPUPS[variant - 1];
		var s:Float = FlxG.random.float(1, 1.5) * 0.85;
		var popup:FatalPopup = new FatalPopup(variant, s);
		var win:FlxSprite = new FlxSprite();
		win.frames = Paths.getSparrowAtlas(POPUP + 'popup-variant-$variant');
		win.animation.addByPrefix('intro', 'intro', 12, false);
		win.animation.addByPrefix('end', 'end', 12, false);
		win.animation.play('intro', true);
		win.antialiasing = false;
		win.scale.set(s, s);
		win.updateHitbox();
		win.setPosition(FlxG.random.int(0, Std.int(FlxG.width - win.width)), FlxG.random.int(0, Std.int(FlxG.height - win.height)));
		win.cameras = [popupCam];
		add(win);
		popup.window = win;
		if (secretSound != null) secretSound.stop();
		if (variant == 9) secretSound = FlxG.sound.play(Paths.sound('fatality/tumbalacasamami'), 0.5);

		// la hitbox de la ventana (sin la sombra)
		win.width = Math.floor(kind.w * s);
		win.height = Math.floor(kind.h * s);
		win.offset.x += Math.floor(kind.ox * s);
		win.offset.y += Math.floor(kind.oy * s);

		var bottom:Float = win.y + win.height;
		switch (variant)
		{
			case 3: // tres botones y solo uno se puede pulsar
				var open:Int = FlxG.random.int(1, 3);
				for (i in 1...4)
				{
					var b:FlxSprite = popupPart(popup, kind.button + (i == open ? '' : 'Disabled') + 'Button');
					b.setPosition(win.x + win.width / 2 - (b.width * 3 + kind.sep) / 2 + (b.width + kind.sep) * (i - 1), bottom - b.height - 10 * s);
					popup.buttons.push(b);
				}
			case 6: // si y no
				for (i in 1...3)
				{
					var b:FlxSprite = popupPart(popup, (i == 1 ? kind.button : kind.second) + 'Button');
					b.setPosition(win.x + win.width / 2 - (b.width * 2 + kind.sep) / 2 + (b.width + kind.sep) * (i - 1), bottom - b.height - 10 * s);
					popup.buttons.push(b);
				}
			case 8: // hay que esperar a que se llene la barra
				var b:FlxSprite = popupPart(popup, kind.button + 'DisabledButton');
				b.setPosition(win.x + (win.width - b.width) / 2, bottom - b.height - 10 * s);
				popup.waitButton = b;
				var bar:FlxSprite = new FlxSprite(win.x + 22 * s, win.y + 89 * s).makeGraphic(1, 1, 0xFF000099);
				bar.cameras = [popupCam];
				add(bar);
				popup.parts.push(bar);
				popup.waitBar = bar;
				popup.waitTime = 0;
				popup.waitLength = kind.wait;
				sizeWaitBar(popup, 0);
			default:
				var b:FlxSprite = popupPart(popup, kind.button + 'Button');
				b.setPosition(win.x + (win.width - b.width) / 2, bottom - b.height - kind.offset * s);
				popup.buttons.push(b);
		}
		if (variant != 3 && variant != 8)
		{
			var x:FlxSprite = popupPart(popup, 'XButton');
			x.setPosition(win.x + win.width - x.width - 4 * s, win.y + 6 * s);
			popup.buttons.push(x);
		}
		popups.push(popup);
		cursor.toFront();
	}

	function sizeWaitBar(popup:FatalPopup, progress:Float)
	{
		popup.waitBar.setGraphicSize(Math.max(1, FlxMath.lerp(1, 108 * popup.scale, progress)), 13 * popup.scale);
		popup.waitBar.updateHitbox();
	}

	function closePopup(popup:FatalPopup)
	{
		if (!popups.remove(popup)) return;
		for (part in popup.parts) killSprite(part);
		popup.parts = [];
		popup.buttons = [];
		popup.window.animation.play('end', true);
		dyingPopups.push(popup);
		if (activePopup == popup) activePopup = null;
	}

	function clearPopups()
	{
		for (popup in popups.copy()) closePopup(popup);
	}

	function updatePopups(elapsed:Float)
	{
		var i:Int = dyingPopups.length;
		while (--i >= 0)
		{
			var win:FlxSprite = dyingPopups[i].window;
			if (win.animation.finished)
			{
				killSprite(win);
				dyingPopups.splice(i, 1);
			}
		}

		var counted:Int = 0;
		for (popup in popups.copy())
		{
			var win:FlxSprite = popup.window;
			popup.age += elapsed;
			if (popup.age >= COUNT_AFTER) counted++;
			if (!popup.ready && win.animation.name == 'intro' && win.animation.finished)
			{
				// al acabar de abrirse, la hitbox es la imagen entera
				var centerX:Float = win.x - win.offset.x + win.origin.x;
				var centerY:Float = win.y - win.offset.y + win.origin.y;
				win.x = centerX - win.frameWidth * popup.scale / 2;
				win.y = centerY - win.frameHeight * popup.scale / 2;
				win.updateHitbox();
				popup.ready = true;
				popup.botDelay = FlxG.random.float(0.2, 0.6);
			}
			if (popup.waitTime >= 0 && popup.waitTime < popup.waitLength)
			{
				popup.waitTime += elapsed;
				var progress:Float = Math.min(popup.waitTime / popup.waitLength, 1);
				sizeWaitBar(popup, progress);
				if (progress >= 1)
				{
					// ya se puede cerrar: el boton de cerrar en lugar del gris
					var wait:FlxSprite = popup.waitButton;
					var b:FlxSprite = popupPart(popup, 'closeButton');
					b.setPosition(win.x + (win.width - b.width) / 2, win.y + win.height - b.height - 10 * popup.scale);
					popup.buttons.push(b);
					if (wait != null)
					{
						popup.parts.remove(wait);
						killSprite(wait);
						popup.waitButton = null;
					}
				}
			}
			// el bot las cierra solo
			if (play.autoMechanics && popup.ready && !popup.waiting())
			{
				popup.botDelay -= elapsed;
				if (popup.botDelay <= 0) closePopup(popup);
			}
		}

		if (Conductor.songPosition < LAST_FLOOD) play.trackGauge(counted);

		// con el raton (o el cursor del mando): pulsar en una ventana y soltar la cierra
		#if debug
		cursor.testTarget = popups.length > 0 ? popups[popups.length - 1].window : null;
		cursor.testCamera = popupCam;
		#end
		var j:Int = popups.length;
		while (--j >= 0)
		{
			var popup:FatalPopup = popups[j];
			if (!popup.ready || !cursor.overlaps(popup.window, popupCam)) continue;
			if (popup.waiting()) break;
			if (cursor.justPressed) activePopup = popup;
			for (b in popup.buttons)
				if (b.animation.curAnim != null) b.animation.curAnim.curFrame = cursor.pressed && cursor.overlaps(b, popupCam) ? 1 : 0;
			break;
		}
		if (cursor.justReleased && activePopup != null) closePopup(activePopup);
	}

	// ---------------------------------------------------------------- corrupcion (popups.lua y PopProgram.hx)
	function buildCorruptionBar()
	{
		corruptionBuilt = corruptionActive = true;
		var scale:Float = 0.6;
		var x:Float = (FlxG.width - 824 * scale) / 2;
		var y:Float = FlxG.height - 58 * scale - 22;
		corruptionBar = new FlxSprite(x, FlxG.height).loadGraphic(Paths.image(BAR + 'corruption_bar'));
		corruptionFill = new FlxSprite(x + 18 * scale, FlxG.height + 14 * scale).loadGraphic(Paths.image(BAR + 'corruption_fill'));
		for (spr in [corruptionBar, corruptionFill])
		{
			spr.antialiasing = false;
			spr.scale.set(scale, scale);
			spr.updateHitbox();
			spr.cameras = [barCam];
			add(spr);
		}
		corruptionBar.setPosition(x, FlxG.height);
		corruptionFill.setPosition(x + 18 * scale, FlxG.height + 14 * scale);
		FlxTween.tween(corruptionBar, {y: y}, 0.6, {ease: FlxEase.quadOut});
		FlxTween.tween(corruptionFill, {y: y + 14 * scale}, 0.6, {ease: FlxEase.quadOut});
		corruptionLast = -1;
		setCorruption(0);
	}

	function setCorruption(squares:Int)
	{
		corruptionFill.clipRect = new FlxRect(0, 0, Math.floor(squares * 788 / SQUARES + 0.5), 30);
	}

	function hideCorruptionBar()
	{
		corruptionActive = false;
		if (corruptionBar != null) corruptionBar.visible = corruptionFill.visible = false;
	}

	function updateCorruption(elapsed:Float)
	{
		var count:Int = popups.length;
		if (corruptionActive)
		{
			var squares:Int = Std.int(Math.min(Math.floor(count * SQUARES / DANGER_POPUPS), SQUARES));
			if (squares != corruptionLast)
			{
				corruptionLast = squares;
				setCorruption(squares);
			}
			if (count >= DANGER_POPUPS)
			{
				corruptionFlash += elapsed;
				corruptionFill.visible = Math.floor(corruptionFlash / 0.2) % 2 == 0;
			}
			else
			{
				corruptionFlash = 0;
				corruptionFill.visible = true;
			}
		}

		if (corruptionTriggered || !mechanicActive || play.isDead) return;
		if (count < DANGER_POPUPS)
		{
			warningTime = -1;
			return;
		}
		if (warningTime < 0) warningTime = 0;
		warningTime += elapsed;
		if (warningTime >= 2) corruptionOverflow();
	}

	/** 15 ventanas durante 2 s: todo tiembla, se llena de ventanas y BF muere (el mod cerraba el juego). */
	function corruptionOverflow()
	{
		warningTime = -1;
		if (play.practiceMode || play.cardSavesLife() || play.itemSavesLife())
		{
			clearPopups();
			return;
		}
		// un objeto que para un golpe (Real Like, Super Mushroom, Starman...) lo para aqui, antes de que se pare la cancion: despues se quedaba colgada (26/12/2026)
		var before:Float = play.health;
		play.health = 0;
		if (play.health > 0)
		{
			clearPopups();
			return;
		}
		play.health = before;
		corruptionTriggered = true;
		play.canResync = false;
		if (FlxG.sound.music != null) FlxG.sound.music.pause();
		if (play.vocals != null) play.vocals.pause();
		if (play.opponentVocals != null) play.opponentVocals.pause();
		camGame.shake(0.015, 0.6);
		camHUD.shake(0.015, 0.6);
		new FlxTimer().start(0.6, function(_)
		{
			new FlxTimer().start(0.05, function(timer:FlxTimer)
			{
				spawnPopup(true);
				if (timer.loopsLeft <= 0) new FlxTimer().start(1.5, function(_) play.loseNow());
			}, 24);
		});
	}

	// ---------------------------------------------------------------- game over y salida
	override function openSubState(SubState:flixel.FlxSubState)
	{
		if (Std.isOfType(SubState, GameOverSubstate))
		{
			finishMotion();
			updateBorder();
			setFilters([]);
			camGame.visible = camHUD.visible = true;
			camGame.alive = camGame.exists = camHUD.alive = camHUD.exists = true;
			popupCam.visible = barCam.visible = handCam.visible = false;
			if (statix != null) statix.visible = false;
		}
	}

	override function destroy()
	{
		if (cursor != null) cursor.destroy();
		FlxG.mouse.unload();
		FlxG.mouse.visible = prevMouseVisible;
		FlxSprite.defaultAntialiasing = ClientPrefs.data.antialiasing;
		if (secretSound != null) secretSound.stop();
		super.destroy();
	}
}

typedef FatalPopupKind =
{
	var button:String;
	@:optional var second:String;
	var w:Int;
	var h:Int;
	var ox:Int;
	var oy:Int;
	var offset:Int;
	@:optional var sep:Int;
	@:optional var wait:Float;
}

/** Una ventana de error abierta (popups.lua). */
class FatalPopup
{
	public var variant:Int;
	public var scale:Float;
	public var window:FlxSprite;
	/** Botones, barra de espera...: se quitan al cerrarla. */
	public var parts:Array<FlxSprite> = [];
	/** Los que se ven pulsados con el raton encima. */
	public var buttons:Array<FlxSprite> = [];
	public var ready:Bool = false;
	/** Segundos desde que salio (mision 'gauge'). */
	public var age:Float = 0;
	public var botDelay:Float = 0;
	public var waitTime:Float = -1;
	public var waitLength:Float = 0;
	public var waitBar:FlxSprite;
	public var waitButton:FlxSprite;

	public function new(variant:Int, scale:Float)
	{
		this.variant = variant;
		this.scale = scale;
	}

	/** La variante 8 no se puede cerrar hasta que se llena su barra. */
	public function waiting():Bool return waitTime >= 0 && waitTime < waitLength;
}

/** Una mano de "Fatal Hand" agarrando el borde de la ventana. */
class FatalHand
{
	public var sprite:FlxSprite;
	public var x:Float = 0;
	public var y:Float = 0;
	public var awayX:Float = 0;
	public var awayY:Float = 0;
	public var phase:String = 'in';
	public var time:Float = 0;

	public function new(sprite:FlxSprite)
	{
		this.sprite = sprite;
	}
}

/**
 * gameOver.hx de Fatality: BF muerto quieto en la ventana, la musica baja y suena una de las nueve frases de Fatal con
 * su subtitulo; al acabar la frase, la musica vuelve. Al reintentar, destello rojo.
 */
class FatalityGameOver extends GameOverCustom
{
	static final LINES:Array<String> = [
		"ANNOYING SODS LIKE YOU REALLY ARE NOT AS IMPRESSIVE AS YOU THINK.",
		"DON'T BOTHER TRYING TO USE YOUR ANTIVIRUS TO GET RID OF ME FROM HERE. I HAVE ALREADY TAKEN CARE OF THAT.",
		"GENUINELY, I GET SO TIRED OF BUGGERS LIKE YOU TRYING TO ACT LIKE YOU HAVE ANY SAY IN THIS.",
		"I EXPECTED MORE FROM SUCH PLENTIFUL CODE. LOOKS LIKE I REALLY NEED TO LEARN TO DEAL WITH DISSAPOINTMENT.",
		"I EXPECTED MUCH MORE, BUT THIS JUST MAKES THINGS EASIER ON ME.",
		"HOW UTTERLY PATHETHIC.",
		"HM... I WONDER WHAT OTHER FILES I CAN MESS WITH AROUND HERE?",
		"JUST GIVE UP. YOU ARE OUT OF YOUR DEPTH.",
		"YOU WANT TO ATTEMPT THIS AGAIN? FOOLISH, BUT I RESPECT THAT. GO AHEAD. LET'S SEE IF YOU DIE AGAIN."
	];

	var cam:FlxCamera;
	var subtitle:FlxText;
	var subtitleBG:FlxSprite;
	var line:FlxSound;
	var lineNumber:Int = 1;
	var looping:Bool = false;

	override function create()
	{
		var bf:Character = sub.boyfriend;
		bf.scrollFactor.set();
		bf.setPosition(350, 410);
		FlxG.camera.follow(null);
		FlxG.camera.scroll.set();
		FlxG.camera.targetOffset.set();
		FlxG.camera.zoom = 1;

		cam = new FlxCamera();
		cam.bgColor = 0;
		cam.alpha = 0;
		FlxG.cameras.add(cam, false);
		lineNumber = FlxG.random.int(1, LINES.length);
		subtitle = new FlxText(0, Std.int(FlxG.height * 0.8), Std.int(FlxG.width * 0.75), LINES[lineNumber - 1]);
		subtitle.setFormat(Paths.font('vcr.ttf'), 25, 0xFFFF0000, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		subtitle.borderSize = 2;
		subtitle.cameras = [cam];
		subtitle.screenCenter(X);
		subtitleBG = new FlxSprite(0, Std.int(FlxG.height * 0.8)).makeGraphic(Std.int(subtitle.textField.textWidth + 8),
			Std.int(subtitle.height + 2), FlxColor.BLACK);
		subtitleBG.screenCenter(X);
		subtitleBG.alpha = 0.6;
		subtitleBG.cameras = [cam];
		sub.add(subtitleBG);
		sub.add(subtitle);
	}

	override function update(elapsed:Float)
	{
		if (looping || sub.boyfriend.getAnimationName() != 'deathLoop') return;
		looping = true;
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(1, 0.3);
		cam.alpha = 1;
		line = FlxG.sound.play(Paths.sound('fatality/deadlines/$lineNumber'), 1, false, null, true, function()
		{
			line = null;
			if (!sub.isEnding && FlxG.sound.music != null) FlxG.sound.music.fadeIn(1, 0.5, 1);
			hideSubtitle();
		});
	}

	function hideSubtitle()
	{
		if (subtitle != null) subtitle.visible = false;
		if (subtitleBG != null) subtitleBG.visible = false;
	}

	function stopLine()
	{
		if (line != null) line.stop();
		line = null;
		hideSubtitle();
	}

	override function confirm()
	{
		stopLine();
		cam.alpha = 1;
		if (ClientPrefs.data.flashing) cam.flash(0xFFFF0000, 1, null, true);
	}

	override function leave()
	{
		stopLine();
	}
}
