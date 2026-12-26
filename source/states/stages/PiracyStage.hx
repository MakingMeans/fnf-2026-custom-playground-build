package states.stages;

import flixel.addons.display.FlxBackdrop;
import flixel.math.FlxRect;
import flixel.util.FlxAxes;
import objects.Note;
import states.stages.objects.DSWriting;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * No Party (Mario's Madness V2), escenario "piracy". Port de su PlayState.hx.
 *
 * El mod encogía la ventana del juego a 512x768 (una Nintendo DS en vertical, escala 2.665) y movía todas las
 * cámaras a y = -600: de cada cámara de 1280x720 solo se veía la franja de 480x720 de la izquierda. Aquí la ventana
 * no se toca: las cámaras se corren a x = 400 (la franja queda centrada, de x 400 a 880) y en una cámara más, por
 * encima, el marco de una consola DS (`images/no-party/ds_frame.png`, lo genera mario_madness.py) tapa los lados.
 * Las cámaras siguen midiendo 1280 de ancho a propósito: así el zoom (que va desde el centro de la cámara) y todas
 * las coordenadas del mod salen idénticas sin recalcular nada. La cámara del HUD va a escala 0.7 fija y 120 px más
 * abajo con upscroll, como en el mod.
 *
 * Con upscroll la pantalla de arriba es la de dibujar (hoja, flechas, vida) y la de abajo la de Hallyboo; con
 * downscroll se intercambian, como en el mod.
 *
 *  - Escenario: fondo de rombos, muro de logos que baja sin fin, Hallyboo detrás de una capa del fondo y BF con
 *    paralaje 0.1; en la otra pantalla, el fondo de figuras que se desliza y la hoja de "Write DS".
 *  - Flechas DS pixel a ×2.6 (PlayState.daPixelZoom; vuelve a 6 al salir), las del jugador juntas a la
 *    izquierda (el modchart del mod) y las del rival ocultas.
 *  - HUD: barra de vida de imagen ×2.71 con el rango raro del mod (-3.55 a 2), sin iconos ni tiempo, puntuación
 *    en BIOS 48 en mayúsculas, calificaciones a 0.3 sin números.
 *  - "Write DS": objects/DSWriting.hx (con el ratón o, con mando, con el stick izquierdo y LB). Daño = (100 − nota) / 30 ("criminal": / 20); con botplay no quita vida
 *    (salvo con -autodraw).
 *  - "Triggers No Party" (llegan como "Triggers Universal"): 0 foco sobre BF y zoom 1 → 1.2 en 6 s; 1 fundido a
 *    negro; 2 destello; 3/4 foco sobre la pantalla de dibujar; 5 cartel "Finish!"; 6 "criminal" parpadea.
 *  - Cartel de inicio al empezar la canción (su "Show Song").
 *  - Cursor del mod; game over: PiracyGameOver (abajo).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class PiracyStage extends MarioStage
{
	/** Columna de la vista DS en la ventana: x 400-880 (480x720, lo que se veía de cada cámara en el mod). */
	public static inline var COLUMN_X:Float = 400;
	/** Tamaño de las flechas pixel en el mod (su StrumNote/Note); Psych 1.0 lo lee de PlayState.daPixelZoom. */
	public static inline var PIXEL_ZOOM:Float = 2.6;
	static inline var DEFAULT_PIXEL_ZOOM:Float = 6;
	/** El mod ponía la cámara del HUD a escala 0.7 en cada fotograma. */
	static inline var HUD_SCALE:Float = 0.7;
	/** Con upscroll la cámara del HUD iba 120 px más abajo que las demás (y -480 en vez de -600). */
	static inline var HUD_UPSCROLL_Y:Float = 120;
	/** Barra de vida: imagen ×2.71 (sin updateHitbox: escala desde el centro) y su rango -3.55..2. */
	static inline var BAR_SCALE:Float = 2.71;
	static inline var HEALTH_MIN:Float = -3.55;
	static inline var HEALTH_MAX:Float = 2;
	/** Calificaciones: a 0.3, en la cámara del juego y en (664, centro + 100), como el mod. */
	static inline var RATING_SCALE:Float = 0.3;
	static inline var RATING_X:Float = 664;
	/** Las notas largas (trozo de 51 px de ancho con el trazo en x 3-27) centradas en su flecha (el mod: +30). */
	static inline var HOLD_OFFSET_X:Float = 36;
	static inline var CURSOR_SCALE:Float = 2;
	/** Posición de las flechas del jugador (modchart del mod: getBaseX + transformNX) y su altura. */
	static final STRUM_X:Array<Float> = [-249, -88.543, 71.943, 232.429];
	static inline var STRUM_Y_UP:Float = -50;
	static inline var STRUM_Y_DOWN:Float = 434;
	#if debug
	static inline var AUTODRAW_LOG:String = 'no_party_autodraw.txt';
	static var autodrawLogStarted:Bool = false;
	#end

	public var bandCam:FlxCamera;
	public var writing:DSWriting;
	/** La nota que pide la mision de W1 en cada palabra. */
	static inline final WORD_GOAL:Float = 80;
	public var downScroll:Bool;
	/** -autodraw <0-100> (solo debug): las palabras se calcan solas con más o menos esa nota. -1 = no. */
	public var autodraw:Float;

	var hallyLayer:FlxSprite;
	var bfSpot:BGSprite;
	var blackBar:FlxSprite;
	var drawSpot:BGSprite;
	var startSign:BGSprite;
	var finishSign:BGSprite;
	var frame:FlxSprite;
	var barEmpty:FlxSprite;
	var barFill:FlxSprite;
	var zoomTween:FlxTween;
	var scrollY:Float;

	override function create()
	{
		super.create();
		downScroll = ClientPrefs.data.downScroll;
		// stages/piracy.json del mod: boyfriend [355, -90, 1300, 600, 1, 5], opponent [600, 100, 1300, 600, 1, 15];
		// el escenario ponía BF_CAM_EXTEND = 0
		setCameraPoints([1300, 600, 1, 0], [1300, 600, 1, 15]);
		songAuthor = 'Kenny L';
		PlayState.daPixelZoom = PIXEL_ZOOM;
		play.camZoomingMult = 0; // sin el zoom de cada sección (el mod lo quitaba en esta canción)
		play.showCombo = false;
		play.showComboNum = false;
		GameOverSubstate.custom = new PiracyGameOver(this);

		autodraw = -1;
		#if debug
		var args:Array<String> = Sys.args();
		var index:Int = args.indexOf('-autodraw');
		if (index > -1)
		{
			var value:Float = index + 1 < args.length ? Std.parseFloat(args[index + 1]) : Math.NaN;
			autodraw = Math.isNaN(value) ? 90 : FlxMath.bound(value, 0, 100);
		}
		#end

		// Vista DS: todas las cámaras a la columna central (el mod: x 0, y -600), el HUD 120 px más abajo con upscroll
		for (cam in [camGame, camEst, camOther])
		{
			cam.x = COLUMN_X;
			cam.y = 0;
		}
		camHUD.x = COLUMN_X;
		camHUD.y = downScroll ? 0 : HUD_UPSCROLL_Y;
		camHUD.setScale(HUD_SCALE, HUD_SCALE);
		// el marco de la consola, encima de todo (la pausa y las transiciones usan la última cámara: esta, que ocupa
		// toda la ventana)
		bandCam = new FlxCamera();
		bandCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(bandCam, false);

		if (!downScroll)
		{
			boyfriendGroup.y = 280;
			dadGroup.y = 470;
		}
		boyfriendGroup.scrollFactor.set(0.1, 0.1);
		scrollY = downScroll ? 0 : 362; // la pantalla de Hallyboo: arriba con downscroll, abajo con upscroll

		// Pantalla de Hallyboo (cámara del juego, todo quieto salvo los personajes)
		hallyLayer = pixelLayer('no-party/HallyBG2', 0); // rombos (Hallyboo va justo delante: ver createPost)
		add(hallyLayer);
		var wall:FlxBackdrop = new FlxBackdrop(Paths.image('no-party/HallyBG4'), FlxAxes.Y); // logos que bajan
		wall.x = 240;
		wall.scale.set(1.3, 1.3);
		wall.updateHitbox();
		wall.scrollFactor.set();
		wall.velocity.set(0, 40);
		wall.antialiasing = false;
		add(wall);
		var shade:BGSprite = pixelLayer('no-party/HallyBG3', 240); // degradado sobre el muro
		shade.alpha = 0.8;
		add(shade);
		add(pixelLayer('no-party/HallyBG1', 0)); // la barra del medio

		// Pantalla de dibujar (camEst): fondo de figuras que se desliza y la hoja de "Write DS"
		var figures:FlxBackdrop = new FlxBackdrop(Paths.image('no-party/bgbottom'), FlxAxes.X);
		figures.scrollFactor.set();
		figures.velocity.set(40, 0);
		figures.setGraphicSize(Std.int(figures.width * 2.5));
		figures.updateHitbox();
		figures.x = 600;
		figures.y = downScroll ? 360 : -120;
		figures.antialiasing = false;
		figures.cameras = [camEst];
		add(figures);

		writing = new DSWriting(camEst, downScroll);
		play.attackHits = 0;
		writing.autodraw = autodraw;
		writing.onScore = onWordScored;
		for (spr in writing.sprites) add(spr);

		Paths.sound('no-party/lightOn');
		Paths.sound('no-party/finish');
	}

	/** Capa del fondo de Hallyboo: imagen ×1.3 sin suavizado, quieta. */
	function pixelLayer(image:String, x:Float):BGSprite
	{
		var layer:BGSprite = new BGSprite(image, x, -2.5 + scrollY, 0, 0);
		layer.scale.set(1.3, 1.3);
		layer.updateHitbox();
		layer.antialiasing = false;
		return layer;
	}

	override function createPost()
	{
		// Hallyboo detrás del muro de logos (en el mod se añadía justo después de los rombos)
		remove(dadGroup, true);
		insert(members.indexOf(hallyLayer) + 1, dadGroup);

		// foco sobre BF y negro (disparadores 0-2), por debajo de las calificaciones
		var ratingsAt:Int = members.indexOf(play.comboGroup);
		if (ratingsAt < 0) ratingsAt = members.length;
		bfSpot = new BGSprite('no-party/bfspotlight', 0, -2.5 + scrollY, 0, 0);
		bfSpot.alpha = 0;
		insert(ratingsAt, bfSpot);
		blackBar = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		blackBar.setGraphicSize(Std.int(blackBar.width * 10));
		blackBar.scrollFactor.set();
		blackBar.alpha = 0;
		insert(ratingsAt + 1, blackBar);

		// carteles "No Party / iKenny" (al empezar) y "Finish!" (disparador 5)
		startSign = new BGSprite('no-party/start', 510, downScroll ? 150 : 510, 0, 0);
		startSign.setGraphicSize(Std.int(startSign.width * 2));
		startSign.updateHitbox();
		startSign.antialiasing = false;
		startSign.visible = false;
		add(startSign);
		finishSign = new BGSprite('no-party/Finish', 160, downScroll ? 150 : 510, 0, 0);
		finishSign.setGraphicSize(Std.int(finishSign.width * 2));
		finishSign.updateHitbox();
		finishSign.antialiasing = false;
		finishSign.visible = false;
		add(finishSign);

		// foco sobre la pantalla de dibujar (disparadores 3 y 4), por encima de todo
		drawSpot = new BGSprite('no-party/spotlight', -83, -100, 0, 0);
		drawSpot.cameras = [camOther];
		drawSpot.alpha = 0;
		add(drawSpot);

		for (note in unspawnNotes)
		{
			// el mod: 0.023 de vida por acierto y 0.0475 por fallo
			note.hitHealth = 0.023;
			note.missHealth = 0.0475;
			if (!note.mustPress) note.visible = false; // las flechas del rival no se ven
			if (note.isSustainNote) fixHoldNote(note);
		}

		super.createPost(); // HUD (styleHud), cámara en su sitio

		placeStrums();

		// (sin caché en la GPU: el cursor necesita la imagen legible)
		FlxG.mouse.load(Paths.image('no-party/cursor', null, false).bitmap.clone(), CURSOR_SCALE);
		FlxG.mouse.visible = true;

		frame = makeFrame();
		add(frame);
	}

	/** El marco de la consola DS a los lados de la columna (también lo pone el game over). */
	public function makeFrame():FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('no-party/ds_frame'));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set();
		spr.cameras = [bandCam];
		return spr;
	}

	/**
	 * Psych 1.0 ajusta el largo de las notas largas pixel suponiendo daPixelZoom = 6: con 2.6 los trozos quedan 2,3
	 * veces más cortos y entre ellos se ven huecos. Se alargan a lo que tendrían con 6 (el mod también estiraba con
	 * 6), y se centran en su flecha (el trazo del trozo no está en el centro de su recuadro).
	 */
	function fixHoldNote(note:Note)
	{
		note.offsetX = HOLD_OFFSET_X;
		var anim = note.animation.curAnim;
		if (anim != null && !anim.name.endsWith('end'))
		{
			note.scale.y *= DEFAULT_PIXEL_ZOOM / PIXEL_ZOOM;
			note.updateHitbox();
		}
	}

	/** Modchart del mod: flechas del jugador juntas a la izquierda; las del rival, invisibles. */
	function placeStrums()
	{
		for (i => strum in play.playerStrums.members)
		{
			if (strum == null) continue;
			strum.x = STRUM_X[i % 4];
			strum.y = downScroll ? STRUM_Y_DOWN : STRUM_Y_UP;
		}
		for (strum in play.opponentStrums.members)
		{
			if (strum == null) continue;
			FlxTween.cancelTweensOf(strum);
			strum.alpha = 0;
			strum.visible = false;
		}
	}

	/** HUD del mod: sin tiempo ni iconos, barra de imagen, puntuación BIOS negra. */
	override function styleHud()
	{
		play.timeTxt.visible = false;
		play.timeBar.visible = false;
		play.iconP1.visible = false;
		play.iconP2.visible = false;
		play.healthBar.visible = false;

		play.scoreTxt.setFormat(Paths.font('BIOSNormal.ttf'), 48, FlxColor.BLACK, LEFT);
		play.scoreTxt.setPosition(-262, downScroll ? 360 : 150);
		// el rótulo de botplay de Psych, centrado en la columna (192 + 0.7·x = 240 en pantalla)
		play.botplayTxt.x = (240 - 192) / HUD_SCALE - play.botplayTxt.fieldWidth / 2;

		var barY:Float = downScroll ? 411 : 131;
		barEmpty = new FlxSprite(-55, barY).loadGraphic(Paths.image('no-party/bar1'));
		barFill = new FlxSprite(-55, barY).loadGraphic(Paths.image('no-party/bar2'));
		for (bar in [barEmpty, barFill])
		{
			bar.setGraphicSize(Std.int(bar.width * BAR_SCALE)); // sin updateHitbox, como el mod
			bar.antialiasing = false;
			bar.visible = !Curses.hudHidden();
			bar.alpha = ClientPrefs.data.healthBarAlpha;
		}
		barFill.clipRect = new FlxRect(0, 0, barFill.frameWidth, barFill.frameHeight);
		var at:Int = play.uiGroup.members.indexOf(play.healthBar) + 1;
		play.uiGroup.insert(at, barEmpty);
		play.uiGroup.insert(at + 1, barFill);
		updateHealthBar();
	}

	/** FlxBar RIGHT_TO_LEFT del mod: la parte llena (azul) crece desde la derecha. */
	function updateHealthBar()
	{
		if (barFill == null) return;
		var percent:Float = FlxMath.bound((play.health - HEALTH_MIN) / (HEALTH_MAX - HEALTH_MIN), 0, 1);
		var filled:Int = Math.round(barFill.frameWidth * percent);
		var rect:FlxRect = barFill.clipRect;
		rect.set(barFill.frameWidth - filled, 0, filled, barFill.frameHeight);
		barFill.clipRect = rect;
		barFill.visible = filled > 0 && barEmpty.visible;
	}

	function updateScore()
	{
		var rating:String = play.ratingName == '?' ? '?' : play.ratingName + ' (' + Math.floor(play.ratingPercent * 100) + '%)';
		play.scoreTxt.text = ('Score: ' + play.songScore + '  Misses: ' + play.songMisses + '  Rating: ' + rating).toUpperCase();
	}

	override function startSong()
	{
		showSong(true); // el mod lanzaba "Show Song" al empezar la canción
	}

	/** "Show Song" de esta canción: el cartel entra por la derecha, espera 1 s y se va por la izquierda. */
	override function showSong(show:Bool)
	{
		if (!show || startSign == null) return;
		startSign.visible = true;
		startSign.x = 510;
		eventTweens.push(FlxTween.tween(startSign, {x: 110}, 1, {
			ease: FlxEase.backOut,
			onComplete: function(_) eventTweens.push(FlxTween.tween(startSign, {x: -300}, 1, {startDelay: 1, ease: FlxEase.backIn}))
		}));
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (writing != null) writing.update(elapsed);
	}

	override function updatePost(elapsed:Float)
	{
		camHUD.setScale(HUD_SCALE, HUD_SCALE); // PlayState la devuelve a su zoom cada fotograma
		updateHealthBar();
		updateScore();
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		fixRatings();
	}

	/**
	 * Calificaciones como en el mod: a 0.3, en la cámara del juego (se mueven con ella) y en (664, 360 + 100 − alto/2),
	 * sin números ni "combo". Lo llama goodNoteHit, justo después de que popUpScore las cree.
	 */
	function fixRatings()
	{
		play.comboGroup.forEachAlive(function(spr:FlxSprite)
		{
			if (spr.cameras.length > 0 && spr.cameras[0] == camGame) return; // ya corregida
			var key:String = (spr.graphic != null && spr.graphic.key != null) ? spr.graphic.key : '';
			if (key.indexOf('UI/num') >= 0 || key.indexOf('UI/combo') >= 0)
			{
				spr.visible = false;
				return;
			}
			var frameH:Float = spr.frameHeight;
			spr.cameras = [camGame];
			spr.scrollFactor.set(1, 1);
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.scale.set(RATING_SCALE, RATING_SCALE);
			spr.updateHitbox();
			spr.setPosition(RATING_X, 360 - frameH / 2 + 100);
		});
	}

	override function closeSubState()
	{
		if (writing != null) writing.cancelStroke(); // al volver de la pausa, trazo nuevo
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Write DS':
				var beats:Float = Std.parseFloat(value1);
				if (Math.isNaN(beats)) beats = 4; // pulsos de la canción
				writing.start(value2 == null || value2.length == 0 ? 'sorry' : value2, beats);

			case 'Triggers No Party':
				triggers(Std.int(MarioStage.parseNum(value1)), Std.int(MarioStage.parseNum(value2)));

			default:
				super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		}
	}

	/** Nota de una palabra: daño (100 − nota) / 30 ("criminal": / 20). Con botplay no quita vida, salvo con -autodraw. */
	function onWordScored(result:DSScore)
	{
		var divisor:Float = result.word == 'criminal' ? 20 : 30;
		var damage:Float = Math.max(0, (100 - result.score) / divisor);
		var hurts:Bool = !play.cpuControlled || autodraw >= 0;
		if (hurts && result.score < WORD_GOAL) play.attackHits++; // mision 'dodge' (W1, 23/12/2026): todas las palabras con 80 o mas
		var before:Float = play.health;
		if (hurts && damage > 0)
		{
			var hit:FlxTween = play.smoothHealth(-damage, 0.4, FlxEase.circOut);
			if (hit != null) eventTweens.push(hit);
		}

		#if debug
		var line:String = 'NO PARTY "${result.word}": nota ${result.score}% (cobertura ${Math.round(result.coverage * 1000) / 10}%, '
			+ 'tinta fuera ${Math.round(result.stray * 1000) / 10}%, tinta ${result.inkPixels} px, palabra ${result.wordPixels} px), '
			+ 'daño ${Math.round(damage * 1000) / 1000}' + (hurts ? ', vida ${Math.round(before * 1000) / 1000} -> ${Math.round((before - damage) * 1000) / 1000}' : ' (sin aplicar: botplay)')
			+ (autodraw >= 0 ? ' [-autodraw $autodraw]' : '');
		trace(line);
		if (autodraw >= 0 || DSWriting.padTest)
		{
			try
			{
				// no_party_autodraw.txt (junto al exe): se vacía la primera vez en cada arranque del juego
				if (!autodrawLogStarted) File.saveContent(AUTODRAW_LOG, '');
				autodrawLogStarted = true;
				var out = File.append(AUTODRAW_LOG, false);
				out.writeString(line + '\n');
				out.close();
			}
			catch (e:Dynamic) {}
		}
		#end
	}

	/** "Triggers No Party" del mod (llega como "Triggers Universal"). */
	override function triggers(value:Int, value2:Int)
	{
		switch (value)
		{
			case 0: // foco sobre BF y la cámara se acerca a él en 6 s
				eventTweens.push(FlxTween.tween(bfSpot, {alpha: 1}, 6));
				zoomTween = FlxTween.num(1, 1.2, 6, {ease: FlxEase.quadInOut}, function(v:Float) bfZoom = v);

			case 1: // fundido a negro de la pantalla de Hallyboo
				eventTweens.push(FlxTween.tween(blackBar, {alpha: 1}, 1.5));

			case 2: // destello y todo como antes
				camGame.flash(FlxColor.WHITE, 0.5);
				if (zoomTween != null) zoomTween.cancel();
				bfZoom = 1;
				bfSpot.alpha = 0;
				blackBar.alpha = 0;

			case 3: // se enciende un foco sobre la pantalla de dibujar
				FlxG.sound.play(Paths.sound('no-party/lightOn'));
				drawSpot.flipY = !downScroll;
				drawSpot.alpha = 1;
				drawSpot.scale.set(1.3, 1.3);
				drawSpot.y = downScroll ? -100 : -20;
				drawSpot.angle = 2;
				eventTweens.push(FlxTween.tween(drawSpot.scale, {x: 1, y: 1}, 1, {ease: FlxEase.expoOut}));
				eventTweens.push(FlxTween.tween(drawSpot, {y: downScroll ? -20 : -100}, 2, {ease: FlxEase.expoOut}));
				extraTween.push(FlxTween.tween(drawSpot, {angle: -2}, 2, {ease: FlxEase.quadInOut, type: PINGPONG}));

			case 4: // el foco se apaga
				for (tween in extraTween) tween.cancel();
				extraTween = [];
				eventTweens.push(FlxTween.tween(drawSpot, {angle: 0}, 1, {ease: FlxEase.quadInOut}));
				eventTweens.push(FlxTween.tween(drawSpot, {alpha: 0}, 1.5, {startDelay: 0.5}));
				eventTweens.push(FlxTween.tween(drawSpot, {y: downScroll ? -100 : -20}, 2, {ease: FlxEase.backIn}));

			case 5: // cartel "Finish!": llega enorme temblando, se queda y se va hacia arriba
				var baseX:Float = finishSign.x;
				var baseY:Float = finishSign.y;
				finishSign.visible = true;
				finishSign.scale.set(20, 20);
				FlxG.sound.play(Paths.sound('no-party/finish'));
				extraTween.push(FlxTween.tween(finishSign, {x: baseX + 3}, 0.04, {type: PINGPONG}));
				extraTween.push(FlxTween.tween(finishSign, {y: baseY + 3}, 0.02, {type: PINGPONG}));
				eventTweens.push(FlxTween.tween(finishSign.scale, {x: 2, y: 2}, 0.7, {
					ease: FlxEase.cubeInOut,
					onComplete: function(_)
					{
						for (tween in extraTween) tween.cancel();
						extraTween = [];
					}
				}));
				eventTweens.push(FlxTween.tween(finishSign, {y: baseY - 200}, 0.8, {startDelay: 1.5, ease: FlxEase.backIn}));

			case 6: // "criminal" parpadea entre rosa y gris
				writing.toggleAlarm();
		}
	}

	override function destroy()
	{
		PlayState.daPixelZoom = DEFAULT_PIXEL_ZOOM;
		FlxG.mouse.visible = false;
		FlxG.mouse.unload();
		if (writing != null) writing.destroy();
		super.destroy();
	}
}

/**
 * Game over de No Party (GameOverSubstate.hx del mod): sin BF; el muro de logos en diagonal, la imagen de la
 * cárcel en una pantalla y el aviso antipiratería en la otra (se intercambian con downscroll), tapados de negro
 * que se aclara en 10 s. A los 2,5 s empieza la música (el aviso late cada 3 s) y 2,5 s después Hallyboo dice una
 * de sus 6 frases (la música baja a la mitad mientras habla). Reintentar: clic en la imagen de la cárcel, como en
 * el mod, o la tecla de aceptar.
 */
@:access(substates.GameOverSubstate)
class PiracyGameOver extends GameOverCustom
{
	static inline var LINES:Int = 6;
	/** El aviso late cada floor(1 + 170 / 60) = 3 s (el mod ponía 170 BPM). */
	static inline var BUMP_EVERY:Float = 3;
	static var lastLine:Int = 0;

	var stage:PiracyStage;
	var jail:FlxSprite;
	var warning:FlxSprite;
	var black:FlxSprite;
	var voice:FlxSound;
	var timers:Array<FlxTimer> = [];

	public function new(stage:PiracyStage)
	{
		super();
		this.stage = stage;
		autoLoop = false; // BF (oculto) no tiene firstDeath: la música la arranca el temporizador
		endFadeDelay = 0.7; // endFadeTime 2 del mod: 35 % de espera y 65 % de fundido
		endFadeTime = 1.3;
	}

	override function create()
	{
		var down:Bool = stage.downScroll;
		sub.boyfriend.visible = false;

		// la cámara se queda quieta, sin zoom (la clase base la ponía a seguir a BF)
		var cam:FlxCamera = FlxG.camera;
		cam.target = null;
		cam.scroll.set();
		cam.zoom = 1;
		cam.alpha = 1;

		var wall:FlxBackdrop = new FlxBackdrop(Paths.image('no-party/HallyBG4'), FlxAxes.XY);
		wall.alpha = 0.3;
		wall.scale.set(1.6, 1.6);
		wall.updateHitbox();
		wall.velocity.set(-40, -40);
		wall.antialiasing = false;
		sub.add(wall);

		jail = new FlxSprite().loadGraphic(Paths.image('no-party/gameover'));
		jail.scale.set(0.3, 0.3);
		jail.updateHitbox();
		jail.screenCenter();
		jail.x -= 400;
		jail.y = down ? 344 : 0;
		jail.antialiasing = ClientPrefs.data.antialiasing;
		sub.add(jail);

		warning = new FlxSprite().loadGraphic(Paths.image('no-party/gameover_text'));
		warning.screenCenter();
		warning.x -= 400;
		warning.y = down ? 0 : 384;
		warning.scale.set(0.95, 0.95);
		warning.antialiasing = false;
		sub.add(warning);

		black = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		black.setGraphicSize(Std.int(black.width * 10));
		black.scrollFactor.set();
		sub.add(black);

		sub.add(stage.makeFrame());

		// el mod: la primera muerte siempre decía la frase 1 (vaCount empezaba en 1); aquí, al azar sin repetir
		var line:Int = FlxG.random.int(1, LINES, lastLine > 0 ? [lastLine] : null);
		lastLine = line;
		voice = new FlxSound().loadEmbedded(Paths.sound('no-party/line$line'));
		FlxG.sound.list.add(voice);

		FlxG.mouse.visible = true;
		timers.push(new FlxTimer().start(2.5, function(_)
		{
			if (sub.isEnding) return;
			sub.startDeathLoop();
			FlxTween.tween(black, {alpha: 0}, 10, {ease: FlxEase.sineInOut});
			timers.push(new FlxTimer().start(BUMP_EVERY, function(_)
			{
				if (sub.isEnding) return;
				warning.scale.set(1, 1);
				FlxTween.tween(warning.scale, {x: 0.95, y: 0.95}, 0.4, {ease: FlxEase.quadOut});
			}, 0));
			timers.push(new FlxTimer().start(2.5, function(_) playVoice()));
		}));
	}

	/** playVoiceline() del mod: la música baja a la mitad en 1 s, suena la frase y la música vuelve en 1 s. */
	function playVoice()
	{
		var music:FlxSound = FlxG.sound.music;
		if (sub.isEnding || music == null) return;
		var volume:Float = music.volume;
		FlxTween.tween(music, {volume: volume / 2}, 1, {
			onComplete: function(_)
			{
				if (sub.isEnding) return;
				voice.volume = 0.7;
				voice.play();
				timers.push(new FlxTimer().start(voice.length / 1000, function(_)
				{
					if (!sub.isEnding && FlxG.sound.music != null) FlxTween.tween(FlxG.sound.music, {volume: volume}, 1);
				}));
			}
		});
	}

	override function update(elapsed:Float)
	{
		if (sub.isEnding) return;
		// reintentar con un clic en la imagen de la cárcel (también vale la tecla de aceptar: GameOverSubstate)
		if (FlxG.mouse.justPressed && FlxG.mouse.overlaps(jail, FlxG.camera))
			sub.endBullshit();
	}

	override function confirm()
	{
		stopAll();
		FlxG.mouse.visible = false;
	}

	override function leave()
	{
		stopAll();
	}

	function stopAll()
	{
		for (timer in timers) timer.cancel();
		timers = [];
		if (voice != null) voice.stop();
	}
}
