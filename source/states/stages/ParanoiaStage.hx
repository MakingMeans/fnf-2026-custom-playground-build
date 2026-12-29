package states.stages;

import flixel.group.FlxGroup.FlxTypedGroup;
import objects.Note;
import openfl.filters.ShaderFilter;
import shaders.AngelShader;
import shaders.CamDupeShader;
import shaders.MosaicShader;
import states.stages.objects.ClosingDark;
import states.stages.objects.LazyCharacters;
import states.stages.objects.SpaceAttacks;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Paranoia (Mario's Madness V2), escenario "virtual". Port de su PlayState.hx y de su script.lua. La opción noVirtual del mod
 * viene puesta de fábrica: con ella mueve la ventana, la hace transparente y cambia el fondo de escritorio. Aquí no se toca ni una cosa ni otra, pero
 * lo que se ve en la parte de la GF sí está, dibujado dentro del juego (showTooLate): el «TOO LATE» del escritorio y la plataforma flotando.
 *  - Escenario de Virtual Boy: fondos recortados (tools/ports/mario_madness.py, CROPS), koopas, la GF que se lleva
 *    Mr. Virtual y la cabeza de fondo (yourhead) que late en la parte final, a oscuras.
 *  - Escenario pixel: flechas de Virtual Boy a ×3.5 (PlayState.daPixelZoom, vuelve a 6 al salir), calificaciones
 *    y números en alta resolución a su tamaño del mod y en rojo (fixRatings).
 *  - Sin cuenta atrás: 1 s en negro y entrada con mosaico (de 40 a 1 en 0,7 s) y zoom de 1 a 0,5.
 *  - Cámara del juego con mosaico, duplicado (CamDupeShader) y descomposición (AngelShader); la del HUD, con este
 *    último. Los filtros solo se ponen mientras hacen algo.
 *  - "Triggers Paranoia" (y "Triggers Universal"): 1 vuelve todo, 2 negro, cabeza de fondo y «TOO LATE», 3 entran los koopas,
 *    4 quita el negro y el «TOO LATE», 6 se van los koopas y la pared y la cámara va hacia la GF, que cae; 7/8/9 el duplicado de
 *    pantalla (solo con luces intermitentes).
 *  - Mr. Virtual cambia de personaje sin precargar (LazyCharacters): el diálogo es un atlas de 8000 px.
 *  - Botplay: el logo de Luigi de Virtual Boy parpadeando en vez del texto.
 *  - Game over: ParanoiaGameOver (abajo).
 *  - De la casa (W4, 23/12/2026): cada fallo cierra la pantalla y el combo la abre (ClosingDark), y pasan caparazones que se saltan con
 *    ESPACIO (SpaceAttacks), en los huecos en que el jugador no tiene notas. Desde el 27/12 (el usuario) salen de la tuberia de la izquierda y entran en la
 *    de la derecha, rectos y deprisa, con la senal de Last Course en el rojo del escenario; antes los tiraban los koopas.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class ParanoiaStage extends MarioStage
{
	static inline var PIXEL_ZOOM:Float = 3.5;
	static inline var DEFAULT_PIXEL_ZOOM:Float = 6;
	/** Note.hx del mod: las notas largas, 4 px a la derecha del borde izquierdo de su flecha (con upscroll). */
	static inline var HOLD_SHIFT_X:Float = 4;
	static inline var RED:FlxColor = 0xFFFF0000;
	/** Pulsos en los que la cabeza de fondo no late (más los de 177 a 258 y desde el 550). */
	static final CANCEL_BEATS:Array<Int> = [116, 124, 132, 140, 142, 148, 156, 164, 172, 468, 470];
	/** Pulsos que pasan el latido a cada 2 (CHANGE_ON) o lo devuelven a cada 4 (CHANGE_OFF). */
	static final CHANGE_ON:Array<Int> = [16, 336, 372];
	static final CHANGE_OFF:Array<Int> = [324, 340, 500];

	/** Los pulsos en que llega cada caparazon (a 145 BPM, de 1:13 a 1:32). */
	static final SHELLS:Array<Int> = [179, 183, 187, 190, 214, 218, 222];
	static inline final BEAT:Float = 60000 / 145;
	/** La boca de la tuberia grande de la izquierda y la de la derecha (x, en front-pipes). */
	static final PIPES:Array<Float> = [-640, 2070];
	var shells:SpaceAttacks;
	var dark:ClosingDark;

	var mosaic:MosaicShader;
	var dupe:CamDupeShader;
	var angel:AngelShader;
	var mosaicFilter:ShaderFilter;
	var dupeFilter:ShaderFilter;
	var angelFilter:ShaderFilter;
	var mosaicSize:Float;
	/** Qué filtros hay puestos (1 mosaico, 2 duplicado, 4 descomposición). */
	var filterState:Int;

	var yourhead:BGSprite;
	var blackBar:FlxSprite;
	var vwall:BGSprite;
	var clashmario:FlxTypedGroup<FlxSprite>;
	/** La parte de la GF (de 105,9 a 134,1 s): el fondo de escritorio que pone el mod, quieto detras de la escena, y la plataforma suelta. */
	var tooLate:FlxSprite;
	var floating:BGSprite;
	/** El tiempo y el marcador, que se esconden mientras dura (solo los que se veian). */
	var hiddenHud:Array<FlxSprite>;
	var turtle:FlxSprite;
	var turtle2:FlxSprite;
	var gfwasTaken:FlxSprite;
	var luigiLogo:FlxSprite;
	var botplaySine:Float;

	var cantfade:Bool;
	var cantchange:Bool;
	var dupeTimer:Int;
	var dupeMax:Int;
	var inc:Bool;

	var lazyChars:LazyCharacters;
	var hadGPUCaching:Bool;

	override function create()
	{
		// los atlas de Mr. Virtual (7220 px y el diálogo de 8000) solo en la gráfica
		hadGPUCaching = Paths.forceGPUCaching;
		Paths.forceGPUCaching = true;
		super.create();
		// stages/virtual.json del mod: boyfriend [1100, 100, 1220, 550, 0.7, 30], opponent [100, 200, 260, 270, 0.45, 30]
		setCameraPoints([1220, 550, 0.7, 30], [260, 270, 0.45, 30]);
		songAuthor = 'Sandi ft. Kenny L';
		PlayState.daPixelZoom = PIXEL_ZOOM;
		GameOverSubstate.custom = new ParanoiaGameOver();

		cantfade = false;
		cantchange = false;
		dupeTimer = 0;
		dupeMax = 4;
		inc = true;
		botplaySine = 0;
		mosaicSize = 1;
		filterState = 0;

		if (ClientPrefs.data.shaders)
		{
			mosaic = new MosaicShader();
			dupe = new CamDupeShader();
			angel = new AngelShader();
			mosaicFilter = new ShaderFilter(mosaic);
			dupeFilter = new ShaderFilter(dupe);
			angelFilter = new ShaderFilter(angel);
		}

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		bg.setGraphicSize(Std.int(bg.width * 10));
		bg.scrollFactor.set();
		add(bg);

		// la cabeza del fondo: a ×2 sin updateHitbox (crece desde el centro), como en el mod
		yourhead = new BGSprite('paranoia/headbg', -400, -200);
		yourhead.setGraphicSize(Std.int(yourhead.width * 2));
		yourhead.alpha = 0.2;
		yourhead.visible = false;
		yourhead.scrollFactor.set();
		add(yourhead);

		tooLate = new FlxSprite().loadGraphic(Paths.image('paranoia/too-late'));
		tooLate.antialiasing = ClientPrefs.data.antialiasing;
		tooLate.screenCenter();
		tooLate.scrollFactor.set();
		tooLate.visible = false;
		add(tooLate);

		// negro encima de todo (cámara camOther): tapa la entrada y la parte de la GF
		blackBar = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		blackBar.setGraphicSize(Std.int(blackBar.width * 10));
		blackBar.scrollFactor.set();
		blackBar.cameras = [camOther];
		add(blackBar);

		vwall = layer('wall-bg', -1200, -750, 0.6);
		add(vwall);

		clashmario = new FlxTypedGroup<FlxSprite>();
		clashmario.add(layer('back-pipes', -1200, -750, 0.75));
		clashmario.add(layer('back-platform', -1200, -750, 0.75));
		turtle = makeTurtle(800, true);
		turtle2 = makeTurtle(200, false);
		clashmario.add(turtle);
		clashmario.add(turtle2);
		clashmario.add(layer('front-pipes', -1200, -750, 1));
		clashmario.add(layer('main-platform', -1200, -750, 1));
		clashmario.add(layer('corner-pipes', -1400, -600, 0.75));

		gfwasTaken = new FlxSprite(900, 0);
		gfwasTaken.frames = Paths.getSparrowAtlas('paranoia/gf-taken');
		gfwasTaken.animation.addByPrefix('dies', 'GF Dies lol', 24, false);
		gfwasTaken.animation.play('dies');
		gfwasTaken.scrollFactor.set(0.75, 0.75);
		gfwasTaken.antialiasing = ClientPrefs.data.antialiasing;
		gfwasTaken.visible = false;
		add(gfwasTaken);
		add(clashmario);

		floating = layer('platform', -1200, -170, 1);
		floating.visible = false;
		add(floating);
		hiddenHud = [];

		// (en create: PlayState llama a startCallback antes que a createPost)
		if (PlayState.startOnTime > 0) blackBar.alpha = 0;
		else setStartCallback(startIntro);
	}

	/** Un fondo de 3840x2160 recortado a lo que tiene dibujado: se suma la esquina del recorte a su posición. */
	function layer(image:String, x:Float, y:Float, scroll:Float):BGSprite
	{
		var corner:Array<Int> = CROPS.get(image);
		var spr:BGSprite = new BGSprite('paranoia/$image', x + corner[0], y + corner[1], scroll, scroll);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	/** Esquina de arriba a la izquierda de cada recorte (tools/ports/mario_madness.py, PARANOIA_CROPS). */
	static final CROPS:Map<String, Array<Int>> = [
		'wall-bg' => [1167, 0],
		'back-pipes' => [447, 753],
		'back-platform' => [1076, 1206],
		'front-pipes' => [0, 684],
		'main-platform' => [310, 1431],
		'corner-pipes' => [0, 0],
		'platform' => [132, 845]
	];

	function makeTurtle(x:Float, flip:Bool):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, 200);
		spr.frames = Paths.getSparrowAtlas('paranoia/koopa');
		spr.animation.addByPrefix('glitch', 'glitch in', 24, false);
		spr.animation.addByPrefix('idle', 'Koopa Idle Glitch', 24, false);
		spr.animation.play('idle');
		spr.scrollFactor.set(0.75, 0.75);
		spr.scale.set(0.8, 0.8); // sin updateHitbox, como en el mod
		spr.flipX = flip;
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.visible = false;
		return spr;
	}

	override function createPost()
	{
		for (note in unspawnNotes)
			if (note.isSustainNote) fixHoldNote(note);

		super.createPost(); // HUD (styleHud), cámara en su sitio

		lazyChars = LazyCharacters.create(play);
		dark = new ClosingDark(play);
		shells = new SpaceAttacks(play, 'paranoia/shell', [for (beat in SHELLS) beat * BEAT], BEAT, 2, 'TO DODGE!', 'last-course', 'paranoia/warning');
		shells.warns = 3;
		shells.flight = BEAT;
		shells.damage = 0.5;
		shells.jumpPose = 'singUP';
		shells.lane = function() return [PIPES[0], PIPES[1], boyfriend.y - shells.lift + boyfriend.height - 62];

		// el logo de botplay de Virtual Boy (luigiV), donde las flechas
		luigiLogo = new FlxSprite().loadGraphic(Paths.image('paranoia/luigiV'));
		luigiLogo.antialiasing = false;
		luigiLogo.scale.set(0.3, 0.3);
		luigiLogo.updateHitbox();
		luigiLogo.screenCenter(X);
		luigiLogo.scale.set(PIXEL_ZOOM, PIXEL_ZOOM);
		luigiLogo.updateHitbox();
		luigiLogo.x -= 40;
		luigiLogo.y = ClientPrefs.data.downScroll ? FlxG.height - 150 : 50;
		luigiLogo.cameras = [camHUD];
		luigiLogo.visible = play.cpuControlled;
		add(luigiLogo);
	}

	/**
	 * Psych 1.0 ajusta el largo de las notas largas pixel suponiendo daPixelZoom = 6: con 3.5 los trozos quedan más
	 * cortos y con huecos. Se alargan a lo que tendrían con 6 (el mod también estiraba con 6) y se ponen donde el mod
	 * con upscroll (con downscroll las movía 100 px a la izquierda, fuera de su flecha: aquí no).
	 */
	function fixHoldNote(note:Note)
	{
		var anim = note.animation.curAnim;
		if (anim != null && !anim.name.endsWith('end'))
		{
			note.scale.y *= DEFAULT_PIXEL_ZOOM / PIXEL_ZOOM;
			note.updateHitbox();
		}
		// el trozo ocupa la mitad izquierda de su recuadro de 60 px: a 4 px del borde de la flecha queda centrado
		note.offsetX = HOLD_SHIFT_X;
	}

	/** startCountdown() del mod en este escenario: 1 s en negro y entrada con mosaico y zoom; sin cuenta atrás. */
	function startIntro()
	{
		camHUD.alpha = 0;
		eventTimers.push(new FlxTimer().start(1, function(_)
		{
			FlxG.sound.play(Paths.sound('paranoia/virtualintro'));
			blackBar.alpha = 0;
			camGame.zoom = 1;
			eventTweens.push(FlxTween.tween(camGame, {zoom: 0.5}, 1.3, {ease: FlxEase.expoOut}));
			mosaicSize = 40;
			eventTweens.push(FlxTween.num(40, 1, 0.7, null, function(v:Float) mosaicSize = v));
			// la cuenta atrás (invisible y muda en este juego) da los 5 pulsos de entrada del mod
			startCountdown();
		}));
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (lazyChars != null) lazyChars.update();
		if (dark != null) dark.update(elapsed);
		if (shells != null) shells.update(elapsed);
		if (luigiLogo != null)
		{
			luigiLogo.visible = play.cpuControlled;
			if (play.cpuControlled)
			{
				botplaySine += 180 * elapsed;
				luigiLogo.alpha = (1 - Math.sin(Math.PI * (botplaySine * 2) / 180) < 1) ? 0 : 1;
			}
		}
		updateFilters(elapsed);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (shells != null) shells.updatePost(elapsed);
		if (tooLate.visible) // quieto en la pantalla: la camara se acerca y se aleja, el escritorio no
		{
			var size:Float = FlxG.height / tooLate.frameHeight / camGame.zoom;
			tooLate.scale.set(size, size);
		}
		play.botplayTxt.visible = false; // el mod no tenía el texto, solo el logo (PlayState lo vuelve a poner en su update)
	}

	/** El mod lo hacía cada fotograma: la descomposición se apaga sola (×8) y el pixelado vuelve a 1 (×4). */
	function updateFilters(elapsed:Float)
	{
		if (angel == null) return;
		angel.strength = FlxMath.lerp(angel.strength, 0, FlxMath.bound(elapsed * 8, 0, 1));
		angel.pixelSize = FlxMath.lerp(angel.pixelSize, 1, FlxMath.bound(elapsed * 4, 0, 1));
		angel.setTime(Conductor.songPosition / 1000);
		mosaic.setStrength(mosaicSize, mosaicSize);

		var angelOn:Bool = angel.strength > 0.001 || Math.abs(angel.pixelSize - 1) > 0.01;
		var state:Int = (mosaicSize > 1.01 ? 1 : 0) + ((dupe.mult != 1 || dupe.mirror) ? 2 : 0) + (angelOn ? 4 : 0);
		if (state == filterState) return;
		// solo al cambiar: reasignar los filtros hace que OpenFL rehaga sus texturas
		filterState = state;
		var game:Array<openfl.filters.BitmapFilter> = [];
		if (state & 1 != 0) game.push(mosaicFilter); // el orden del mod: mosaico, duplicado y descomposición
		if (state & 2 != 0) game.push(dupeFilter);
		if (state & 4 != 0) game.push(angelFilter);
		camGame.filters = game.length > 0 ? game : null;
		camHUD.filters = angelOn ? [angelFilter] : null;
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		fixRatings();
		if (!note.isSustainNote) dark.hit();
	}

	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		if (!note.isSustainNote) dark.miss();
	}

	/**
	 * Las calificaciones y números normales del mod (alta resolución) a su tamaño (0.7; los números 0.5 y 150 px más
	 * a la derecha) y en rojo. Psych 1.0, al ser escenario pixel, los agrandaba y sin suavizado.
	 */
	function fixRatings()
	{
		play.comboGroup.forEachAlive(function(spr:FlxSprite)
		{
			if (spr.scale.x < 2 || spr.graphic == null) return; // ya corregido
			var isNumber:Bool = spr.graphic.key != null && spr.graphic.key.indexOf('UI/num') >= 0;
			var size:Float = isNumber ? 0.5 : 0.7;
			spr.scale.set(size, size);
			spr.updateHitbox();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.color = RED;
			if (isNumber) spr.x += 150;
			else FlxTween.cancelTweensOf(spr); // aqui el letrero no se apaga: se va de golpe con lo demas (popUpScore del mod)
		});
	}

	override function stepHit()
	{
		super.stepHit();
		if (curStep != 1008) return;
		for (item in ([play.timeBar, play.timeTxt, play.scoreTxt]:Array<FlxSprite>))
			if (item.visible)
			{
				item.visible = false;
				hiddenHud.push(item);
			}
	}

	/** Lo que se ve en el mod con sus trucos de escritorio puestos, que lo estan de fabrica (`noVirtual`), sin tocar ni la ventana ni el escritorio. */
	function showTooLate(on:Bool)
	{
		tooLate.visible = on;
		floating.visible = on;
		if (on) return;
		for (item in hiddenHud) item.visible = true;
		hiddenHud = [];
	}

	override function beatHit()
	{
		super.beatHit();

		// script.lua de la canción
		if (curBeat >= 48 && curBeat <= 112) play.triggerEvent('Add Camera Zoom', '0.005', '', Conductor.songPosition);
		if (curBeat >= 112 && curBeat <= 141 && curBeat % 2 == 0)
			play.triggerEvent('Add Camera Zoom', '0.015', '', Conductor.songPosition);
		if (curBeat >= 144 && curBeat <= 176 && curBeat % 2 == 0)
			play.triggerEvent('Add Camera Zoom', '0.015', '', Conductor.songPosition);
		if (curBeat >= 112 && curBeat <= 175 && curBeat % 8 == 0)
			play.triggerEvent('Screen Shake', '0.35, 0.002', '0.35, 0.002', Conductor.songPosition);
		if (curBeat >= 258 && curBeat <= 324) play.triggerEvent('Add Camera Zoom', '0.00625', '', Conductor.songPosition);
		if (curBeat >= 372 && curBeat <= 434) play.triggerEvent('Add Camera Zoom', '0.005', '', Conductor.songPosition);
		if (curBeat >= 436 && curBeat <= 500) play.triggerEvent('Add Camera Zoom', '0.005', '', Conductor.songPosition);
		// (los "defaultCamZoom" y "Camera Follow Pos" del script los pisaba el seguimiento de cámara del mod)

		if (curBeat % 2 == 0 && turtle.animation.curAnim != null && turtle.animation.curAnim.name == 'idle')
		{
			turtle.animation.play('idle', true);
			turtle2.animation.play('idle', true);
		}

		// la cabeza del fondo late cada 4 pulsos (cada 2 en algunas partes)
		cantfade = (curBeat >= 177 && curBeat <= 258) || CANCEL_BEATS.contains(curBeat) || curBeat >= 550;
		if (CHANGE_ON.contains(curBeat)) cantchange = true;
		if (CHANGE_OFF.contains(curBeat)) cantchange = false;
		if (curBeat == 256) blackBar.alpha = 1;
		if (curBeat % (cantchange ? 2 : 4) == 0 && !cantfade)
		{
			FlxTween.cancelTweensOf(yourhead);
			yourhead.alpha = 0.8;
			yourhead.y = -200;
			eventTweens.push(FlxTween.tween(yourhead, {y: -122, alpha: 0.2}, 0.4, {ease: FlxEase.quadOut}));
		}

		// el duplicado de pantalla (disparadores 7, 8 y 9)
		if (dupeTimer != 0 && dupe != null && curBeat % dupeTimer == 0)
		{
			if (inc)
			{
				angel.pixelSize = 2;
				dupe.mirror = false;
				dupe.mult += 1;
				if (dupe.mult == dupeMax) inc = false;
			}
			else
			{
				angel.pixelSize = 0.5;
				dupe.mirror = true;
				dupe.mult -= 1;
				if (dupe.mult == 1) inc = true;
			}
			angel.strength = (0.25 / 4) * dupe.mult;
		}
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case LazyCharacters.EVENT:
				if (lazyChars != null) lazyChars.change(value1, value2, strumTime);
				else play.triggerEvent('Change Character', value1, value2, strumTime);

			case 'Triggers Paranoia':
				triggers(Std.int(MarioStage.parseNum(value1)), Std.int(MarioStage.parseNum(value2)));

			default:
				super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		}
	}

	/** "Triggers Paranoia" del mod. */
	override function triggers(value:Int, value2:Int)
	{
		switch (value)
		{
			case 1:
				boyfriendGroup.alpha = 1;
				dadGroup.alpha = 1;
				blackBar.alpha = 0;
				gfwasTaken.visible = false;
				followChars = true;
				zoomChars = true;
				// la camara cae desde arriba y se queda meciendose: la plataforma flota
				camPos.set(520, -1000);
				extraTween.push(FlxTween.tween(camPos, {x: 920}, 3, {ease: FlxEase.quadInOut, type: PINGPONG}));
				extraTween.push(FlxTween.tween(camPos, {y: 720}, 3, {ease: FlxEase.expoOut, onComplete: function(_)
					extraTween.push(FlxTween.tween(camPos, {y: 520}, 5, {ease: FlxEase.quadInOut, type: PINGPONG}))}));

			case 2:
				blackBar.alpha = 1;
				clashmario.visible = false;
				yourhead.visible = true;
				showTooLate(true);
				play.iconP1.changeIcon('paranoia-bf-sad');

			case 3:
				for (spr in [turtle, turtle2])
				{
					spr.visible = true;
					spr.animation.play('glitch');
				}
				turtle.offset.x = 130;
				turtle2.offset.x = 40;
				eventTimers.push(new FlxTimer().start(0.8, function(_)
				{
					for (spr in [turtle, turtle2])
					{
						spr.animation.play('idle');
						spr.offset.x = 0;
					}
				}));

			case 4:
				for (tween in extraTween) tween.cancel();
				extraTween = [];
				showTooLate(false);
				blackBar.alpha = 0;

			case 6:
				followChars = false;
				zoomChars = false;
				turtle.animation.play('glitch', true, true, 10);
				turtle2.animation.play('glitch', true, true, 10);
				eventTimers.push(new FlxTimer().start(0.41, function(_)
				{
					turtle.visible = false;
					turtle2.visible = false;
				}));
				eventTweens.push(FlxTween.tween(vwall, {alpha: 0}, 0.5, {startDelay: 0.2, ease: FlxEase.sineIn}));
				eventTweens.push(FlxTween.tween(camPos, {x: 1200, y: 60}, 0.7, {ease: FlxEase.quadOut}));
				eventTweens.push(FlxTween.tween(camGame, {zoom: 1.4}, 4, {ease: FlxEase.quadIn}));
				eventTweens.push(FlxTween.num(play.defaultCamZoom, 1.4, 4, {ease: FlxEase.quadIn}, function(v:Float) play.defaultCamZoom = v));
				eventTimers.push(new FlxTimer().start(1, function(_)
				{
					gfwasTaken.visible = true;
					gfwasTaken.animation.play('dies');
				}));

			case 7: // cuántas veces se repite la pantalla
				if (ClientPrefs.data.flashing && dupe != null)
				{
					dupe.mult = value2;
					dupe.mirror = false;
				}

			case 8: // cada cuántos pulsos cambia (0 = quieto)
				if (ClientPrefs.data.flashing) dupeTimer = value2;

			case 9: // hasta cuántas
				if (ClientPrefs.data.flashing) dupeMax = value2;
		}
	}

	override function destroy()
	{
		PlayState.daPixelZoom = DEFAULT_PIXEL_ZOOM;
		Paths.forceGPUCaching = hadGPUCaching;
		if (lazyChars != null) lazyChars.destroy();
		lazyChars = null;
		super.destroy();
	}
}

/**
 * Game over de Paranoia (GameOverSubstate.hx del mod): BF no se ve; una cuenta atrás de 24 s en la que a los 20
 * salen "CONTINUE?" y el número y suena la música de Mr. Virtual (y una de sus 5 frases), a los 15 aparecen su cabeza
 * y su mano, a los 4 BF sufriendo y la pantalla tiembla cada vez más, y a 1 la cámara se acerca. A 0 el mod cerraba
 * el juego: aquí se vuelve al menú. Reintentar reinicia la canción al momento, como en el mod.
 */
class ParanoiaGameOver extends GameOverCustom
{
	static inline var LINES:Int = 5;
	static var lastLine:Int = 0;

	var head:FlxSprite;
	var hand:FlxSprite;
	var bfsuff:FlxSprite;
	var cont:FlxSprite;
	var timerText:FlxText;
	var timerNumb:Int;
	var shakeEnable:Bool;
	var shakeAmount:Float;
	var voice:FlxSound;
	var timers:Array<FlxTimer> = [];
	var tweens:Array<FlxTween> = [];

	public function new()
	{
		super();
		autoLoop = false; // la música empieza a los 20 s de la cuenta
		endFadeDelay = 0; // el mod reiniciaba sin fundido ni sonido
		endFadeTime = 0.2;
	}

	override function create()
	{
		GameOverSubstate.endSoundName = '';
		sub.boyfriend.visible = false;
		shakeEnable = false;
		shakeAmount = 0;

		// la cámara del juego tal cual, sin moverse ni filtros (el mod la dejaba con el zoom de BF)
		var cam:FlxCamera = FlxG.camera;
		cam.target = null;
		cam.scroll.set();
		cam.zoom = 0.7;
		cam.filters = null;

		head = picture('paranoia/gameover-head');
		head.screenCenter(Y);
		head.x += 800;
		hand = picture('paranoia/gameover-hand');
		hand.screenCenter(Y);
		hand.x -= 100;
		bfsuff = picture('paranoia/gameover-bf');
		bfsuff.screenCenter();

		timerText = new FlxText(248, 765, 400, 'TIME', 62);
		timerText.setFormat(Paths.font('ModernDOS.ttf'), 62, FlxColor.RED, CENTER);
		timerText.screenCenter(X);
		timerText.antialiasing = false;
		timerText.scrollFactor.set();
		timerText.visible = false;
		sub.add(timerText);

		cont = new FlxSprite().loadGraphic(Paths.image('paranoia/gameover-continue'));
		cont.antialiasing = ClientPrefs.data.antialiasing;
		cont.scrollFactor.set();
		cont.screenCenter(X);
		cont.y = timerText.y - 119;
		cont.visible = false;
		sub.add(cont);

		// el mod: la primera muerte, frase al azar de las 5 (aquí sin repetir la anterior)
		var line:Int = FlxG.random.int(1, LINES, lastLine > 0 ? [lastLine] : null);
		lastLine = line;
		voice = new FlxSound().loadEmbedded(Paths.sound('paranoia/line$line'));
		FlxG.sound.list.add(voice);

		timerNumb = 24;
		timerLook();
	}

	function picture(image:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(image));
		spr.setGraphicSize(Std.int(spr.width * 1.2));
		spr.updateHitbox();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set();
		spr.alpha = 0;
		sub.add(spr);
		return spr;
	}

	/** timerlook() del mod: lo de cada segundo de la cuenta. */
	function timerLook()
	{
		switch (timerNumb)
		{
			case 20:
				cont.visible = true;
				timerText.visible = true;
				sub.startDeathLoop();
				timers.push(new FlxTimer().start(1.5, function(_) playVoice()));
			case 15:
				tweens.push(FlxTween.tween(hand, {alpha: 1}, 5));
				tweens.push(FlxTween.tween(head, {alpha: 1}, 5));
			case 4:
				shakeEnable = true;
				tweens.push(FlxTween.tween(bfsuff, {alpha: 1}, 3));
				tweens.push(FlxTween.num(0, 0.05, 3, {ease: FlxEase.quadIn}, function(v:Float) shakeAmount = v));
			case 1:
				shakeEnable = false;
				FlxG.camera.zoom *= 1.5;
			case 0:
				if (FlxG.sound.music != null) FlxG.sound.music.stop();
				sub.exitToMenu();
				return;
		}
		timers.push(new FlxTimer().start(1, function(_)
		{
			if (timerNumb > 0 && !sub.isEnding)
			{
				timerNumb--;
				timerLook();
			}
		}));
	}

	/** playVoiceline() del mod: la música baja a la mitad en 1 s, suena la frase y la música vuelve en 1 s. */
	function playVoice()
	{
		var music:FlxSound = FlxG.sound.music;
		if (sub.isEnding || music == null) return;
		var volume:Float = music.volume;
		tweens.push(FlxTween.tween(music, {volume: volume / 2}, 1, {
			onComplete: function(_)
			{
				if (sub.isEnding) return;
				voice.volume = 0.7;
				voice.play();
				timers.push(new FlxTimer().start(voice.length / 1000, function(_)
				{
					if (!sub.isEnding && FlxG.sound.music != null) tweens.push(FlxTween.tween(FlxG.sound.music, {volume: volume}, 1));
				}));
			}
		}));
	}

	override function update(elapsed:Float)
	{
		if (timerText != null) timerText.text = Std.string(timerNumb);
		if (shakeEnable && !sub.isEnding) FlxG.camera.shake(shakeAmount, 0.08);
	}

	override function confirm()
		stopAll();

	override function leave()
		stopAll();

	function stopAll()
	{
		for (timer in timers) timer.cancel();
		timers = [];
		for (tween in tweens) tween.cancel();
		tweens = [];
		shakeEnable = false;
		if (voice != null) voice.stop();
	}
}
