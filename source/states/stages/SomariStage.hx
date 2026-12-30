package states.stages;

import backend.CardLife;
import flixel.FlxObject;
import flixel.effects.FlxFlicker;
import objects.Note;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * MARIO SING AND GAME RYTHM 9 (Mario's Madness V2), escenario "somari". Port de su PlayState.hx y de su script.lua.
 *
 * El mod encogía la ventana a 800x600 y la escalaba x1.8 con las cámaras corridas (x -300, y -210): se veía un
 * recuadro de 4:3 del centro. Aquí la ventana no se toca: las cuatro cámaras se escalan (VIEW_SCALE) y se corren para
 * que ese recuadro ocupe el centro de la ventana (960x720), y una cámara con dos franjas negras tapa los lados.
 * Las coordenadas del mod no cambian.
 *
 *  - Escenario de NES: cielo de estrellas que se desliza, edificios y fondo fijos a la cámara (scrollFactor 0, como el
 *    mod), la plataforma, y focos ("Triggers Universal" con value2 full, left, right, double o none).
 *  - Flechas NES pixel y "Ring Note" (flecha de anillo). Vida por anillos en vez de barra: cada anillo suma, un fallo
 *    quita la mitad (los anillos si hay más de 5; si no, todos), un fallo sin anillos mata, y tras un golpe BF
 *    parpadea 3 s sin poder recibir otro. Un tecleo en vacío (sin ghost tapping) quita todos.
 *  - HUD de NES: puntuación de 6 cifras abajo a la izquierda y contador de anillos abajo a la derecha (con
 *    downscroll, arriba); sin barra de vida, tiempo ni iconos. Las calificaciones son un sprite de 24x8 sobre BF y
 *    puntúan más (sick 800, good 400, bad 110, shit 100).
 *  - Rótulo de la canción: el título NES que sale con "Show Song". Sin cuenta atrás (norma del juego).
 *  - Game over: SomariGameOver (abajo).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class SomariStage extends MarioStage
{
	/** Lo que se ve del mod (711x533 unidades) ocupa 960x720 de la ventana. */
	public static inline var VIEW_SCALE:Float = 720 / 533;
	/** La cámara del HUD iba a escala 0.7 fija en el mod. */
	static inline var HUD_SCALE:Float = 0.7;
	/** Qué punto de la cámara (en la escala del mod) cae en el centro de la ventana (800x600 de x1.125 por unidad). */
	static inline var VIEW_CENTER_X:Float = 355.5;
	static inline var VIEW_CENTER_Y:Float = 146.5;
	/**
	 * Posición de la cámara del juego: como la dejaba el mod al empezar. Es el centro del dibujo sin escalar de la GF
	 * (x + 14,5 e y + 16) en el sitio del escenario del mod ([922, 283] + [0, 390]; el script.lua la mueve después),
	 * más su camera_position [-170, -230]. Comparada con un vídeo del mod el 28/12/2026 (antes 810, 507).
	 */
	public static inline var CAM_X:Float = 766.5;
	public static inline var CAM_Y:Float = 459;
	static inline var HURT_SECONDS:Float = 3;
	static inline var MAX_SCORE:Int = 1999999;

	var downScroll:Bool;
	var barCam:FlxCamera;

	var bgstars:BGSprite;
	var building:BGSprite;
	var platform:BGSprite;
	var pixelLights:BGSprite;
	var titleNES:FlxSprite;
	var ringText:FlxText;
	var luigiLogo:FlxSprite;
	var botplaySine:Float;

	public var rings:Int;
	var hurt:Bool;
	var goodRating:Bool;
	var strumsPlaced:Bool;
	var cardLife:CardLife;
	var itemLife:backend.ItemLife;
	var ringSounds:Bool;

	override function create()
	{
		super.create();
		downScroll = ClientPrefs.data.downScroll;
		songAuthor = 'TaeSkull';
		rings = 1; // las ocho primeras notas llegan antes que el primer anillo (25/12/2026, decision del usuario)
		hurt = false;
		goodRating = false;
		strumsPlaced = false;
		play.skipArrowStartTween = true; // como en el mod, las flechas están desde el principio
		botplaySine = 0;
		cardLife = new CardLife();
		play.ownLife = true;
		// objetos (docs/specs/items.md): un anillo cada 5 s, un 35 % mas por nota y, con el 1-Up, vuelve con 10
		itemLife = new backend.ItemLife(5);
		play.itemHealRate = 0;
		play.itemRevive = function() rings = 10;
		play.saveCounter = function():Dynamic return rings;
		play.loadCounter = function(v:Dynamic) rings = v;
		play.cutCounter = function() rings = Math.ceil(rings / 2);
		play.blockCounter = function(n:Int) rings += n; // bloque amarillo: un anillo
		play.ownScore = 0; // mision 'own' (W5): los anillos al acabar
		GameOverSubstate.custom = new SomariGameOver(this);
		// el mod no tiene música ni sonido de game over: los personajes caen y se reinicia solo
		GameOverSubstate.deathSoundName = '';
		GameOverSubstate.loopSoundName = '';
		GameOverSubstate.endSoundName = '';

		play.camZoomingMult = 0; // pixelPerfect del mod: ni el zoom de cada sección ni el de los pulsos
		play.showRating = false;
		play.showCombo = false;
		play.showComboNum = false;
		play.pressMissDamage = 0;
		for (rating in play.ratingsData)
		{
			// ratings del mod en este escenario: +450 sick, +200 good, +10 bad, +50 shit
			switch (rating.name)
			{
				case 'sick': rating.score += 450;
				case 'good': rating.score += 200;
				case 'bad': rating.score += 10;
				case 'shit': rating.score += 50;
			}
		}

		// Vista de 4:3: cuatro cámaras escaladas y corridas; las franjas negras, en una cámara propia entre el HUD y camOther
		// (la pausa y los fundidos usan la última cámara, que sigue ocupando toda la ventana)
		defaultCamZoom = VIEW_SCALE;
		for (cam in [camGame, camEst, camHUD])
		{
			cam.zoom = cam == camHUD ? HUD_SCALE * VIEW_SCALE : VIEW_SCALE;
			cam.x = VIEW_SCALE * (-300 + 640 - VIEW_CENTER_X);
			cam.y = VIEW_SCALE * (-210 + 360 - VIEW_CENTER_Y);
		}
		if (downScroll) camGame.y = VIEW_SCALE * (-260 + 360 - VIEW_CENTER_Y); // el mod: camera.y = -260 (solo la del juego)
		barCam = new FlxCamera();
		barCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.remove(camOther, false);
		FlxG.cameras.add(barCam, false);
		FlxG.cameras.add(camOther, false);
		var barWidth:Int = Std.int((FlxG.width - FlxG.height * 4 / 3) / 2);
		for (x in [0, FlxG.width - barWidth])
		{
			var bar:FlxSprite = new FlxSprite(x, 0).makeGraphic(barWidth, FlxG.height, FlxColor.BLACK);
			bar.scrollFactor.set();
			bar.cameras = [barCam];
			add(bar);
		}

		// Fondo: pegado a la cámara (scrollFactor 0), como el mod
		var bg:BGSprite = new BGSprite('mario-sing/somari_stag1', 256, 222, 0, 0);
		pixelScale(bg);
		building = new BGSprite('mario-sing/buildings_papu', 256, 222, 0, 0, ['buildings papu color'], true);
		building.animation.addByPrefix('idle', 'buildings papu color', 1, true);
		building.animation.play('idle');
		pixelScale(building);
		bgstars = new BGSprite('mario-sing/bgstars', 256, 222, 0, 0, ['bgstars flash'], true);
		bgstars.animation.addByPrefix('idle', 'bgstars flash', 5, true);
		bgstars.animation.play('idle');
		pixelScale(bgstars);
		add(bgstars);
		add(building);
		add(bg);
		eventTweens.push(FlxTween.tween(bgstars, {x: bgstars.x - 1388}, 30, {type: LOOPING}));

		platform = new BGSprite('mario-sing/platform', 922.5, 593, 1, 1);
		pixelScale(platform);
		add(platform);

		// Título NES (cámara del HUD): 4 fotogramas de 438x46, aparece y desaparece
		titleNES = new FlxSprite();
		titleNES.loadGraphic(Paths.image('mario-sing/title'), true, 438, 46);
		titleNES.scale.set(2, 2);
		titleNES.antialiasing = false;
		titleNES.visible = false;
		titleNES.cameras = [camHUD];
		titleNES.updateHitbox();
		titleNES.screenCenter();
		titleNES.x += 25;
		titleNES.animation.add('show', [3, 2, 1, 0], 12, false);
		titleNES.animation.add('hide', [0, 1, 2, 3], 12, false);
		add(titleNES);

		// Contador de anillos (esquina de abajo a la derecha de la cámara del HUD; con downscroll, arriba)
		var ringY:Float = downScroll ? -20 : 670;
		ringText = new FlxText(-115, ringY, FlxG.width, '00', 40);
		ringText.setFormat(Paths.font('mariones.ttf'), 40, FlxColor.WHITE, RIGHT);
		ringText.antialiasing = false;
		ringText.cameras = [camHUD];
		add(ringText);
		var ringIcon:BGSprite = new BGSprite('mario-sing/image', 1020, ringY, 1, 1);
		ringIcon.scale.set(8, 8);
		ringIcon.updateHitbox();
		ringIcon.antialiasing = false;
		ringIcon.cameras = [camHUD];
		add(ringIcon);

		// La tira negra de arriba de la cámara intermedia (con downscroll queda fuera de la vista), donde van las flechas
		var strip:FlxSprite = new FlxSprite().makeGraphic(400, 200, FlxColor.BLACK);
		strip.setGraphicSize(Std.int(strip.width * 10));
		strip.cameras = [camEst];
		strip.y = downScroll ? -969 : -879;
		add(strip);

		pixelLights = new BGSprite('mario-sing/spot', 370.5, 321, 1, 1, ['spot 3']);
		pixelLights.animation.addByPrefix('double', 'spot 3', 1, true);
		pixelLights.animation.addByPrefix('full', 'spot 0', 1, true);
		pixelLights.animation.addByPrefix('left', 'spot 1', 1, true);
		pixelLights.animation.addByPrefix('right', 'spot 2', 1, true);
		pixelLights.animation.play('double');
		pixelScale(pixelLights);
		pixelLights.visible = false;

		Paths.sound('mario-sing/ringhit');
		Paths.sound('mario-sing/ringloss');
		Paths.sound('mario-sing/ringout');
	}

	/** Imagen pixel a x4 sin suavizado. */
	function pixelScale(spr:FlxSprite)
	{
		spr.scale.set(4, 4);
		spr.updateHitbox();
		spr.antialiasing = false;
	}

	override function createPost()
	{
		super.createPost();
		healthFrame.visible = false;
		add(pixelLights); // por encima de los personajes (el mod lo añadía después de ellos)

		// cámara fija: el mod la dejaba donde empezaba (zoom 1, sin seguir a nadie)
		followChars = false;
		zoomChars = false;
		snapCamPos(CAM_X, CAM_Y);

		for (note in unspawnNotes)
		{
			note.hitHealth = 0;
			note.missHealth = 0;
			if (note.noteType == 'Ring Note') note.texture = 'mario-sing/ringNES_NOTE_assets';
		}

		// HUD de NES: puntuación a la izquierda en la fuente del mod; sin vida, tiempo ni iconos
		for (item in [play.timeTxt, play.timeBar, play.healthBar, play.iconP1, play.iconP2])
			item.visible = false;
		var score:FlxText = play.scoreTxt;
		score.setFormat(Paths.font('mariones.ttf'), 40, FlxColor.WHITE, LEFT);
		score.fieldWidth = FlxG.width;
		score.borderStyle = NONE;
		score.antialiasing = false;
		score.setPosition(152, downScroll ? -20 : 670);

		// el logo de botplay de NES (luigiS), en lugar del texto
		luigiLogo = new FlxSprite().loadGraphic(Paths.image('mario-sing/luigiS'));
		luigiLogo.antialiasing = false;
		luigiLogo.scale.set(6, 6);
		luigiLogo.updateHitbox();
		luigiLogo.screenCenter(X);
		luigiLogo.x -= 12;
		luigiLogo.y = downScroll ? 585 : 62;
		luigiLogo.cameras = [camHUD];
		luigiLogo.visible = play.cpuControlled;
		add(luigiLogo);
	}

	// Casillas de la cámara del juego: nada que seguir
	override function updateCamera(elapsed:Float)
	{
		play.camFollow.setPosition(camPos.x, camPos.y);
		if (FlxG.camera.target != null) FlxG.camera.snapToTarget();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// el mod fijaba la escala del HUD en cada fotograma (y el zoom del juego); Psych 1.0 acerca el HUD al pulsar
		camHUD.zoom = HUD_SCALE * VIEW_SCALE;
		camGame.zoom = VIEW_SCALE;
		rings += itemLife.update(elapsed);
		if (luigiLogo != null)
		{
			luigiLogo.visible = play.cpuControlled;
			if (play.cpuControlled) botplaySine += 180 * elapsed;
		}
	}

	/**
	 * Las flechas donde las dejaba el modchart del mod (modchart/Modcharts.hx, "mario sing and game rythm 9"):
	 * transformX -24 a las de BF y +76 a las del rival, y 10 más arriba sin downscroll. Con middlescroll el mod
	 * escondía las del rival; las de BF se quedan en el centro de Psych.
	 */
	function placeStrums()
	{
		if (strumsPlaced || play.playerStrums.length < 4 || play.opponentStrums.length < 4) return;
		strumsPlaced = true;
		var middle:Bool = ClientPrefs.data.middleScroll;
		var up:Float = downScroll ? 0 : -10;
		for (strum in play.playerStrums.members)
		{
			strum.x += middle ? 0 : -24;
			strum.y += up;
		}
		for (strum in play.opponentStrums.members)
		{
			strum.y += up;
			if (!middle) strum.x += 76;
			else
			{
				FlxTween.cancelTweensOf(strum);
				strum.alpha = 0;
			}
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		placeStrums();
		play.botplayTxt.visible = false; // el mod mostraba el logo de Luigi, no el texto
		if (play.songScore > MAX_SCORE) play.songScore = MAX_SCORE;
		play.scoreTxt.text = Std.string(Math.round(play.songScore)).lpad('0', 6);
		play.scoreTxt.scale.set(1, 1);
		ringText.text = Std.string(rings).lpad('0', 2);
		play.ownScore = rings;
	}

	override function showSong(show:Bool)
	{
		titleNES.visible = true;
		titleNES.animation.play(show ? 'show' : 'hide');
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName == 'Triggers Universal') somariTrigger(Std.int(MarioStage.parseNum(value1)), value2);
		else super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
	}

	/** "Triggers MARIO SING AND GAME RYTHM 9" del mod. */
	function somariTrigger(trigger:Int, value2:String)
	{
		switch (trigger)
		{
			case 0: // plataforma que sube y baja con BF y la GF (el chart no lo usa)
				for (obj in [cast(platform, FlxObject), cast(play.boyfriend, FlxObject), cast(play.gf, FlxObject)])
					eventTweens.push(FlxTween.tween(obj, {y: obj.y - 126}, 3, {type: PINGPONG, loopDelay: 1}));

			case 1: // focos; mientras hablan mandan los de TALK_SPOTS
				if (value2 == 'full' && talkSpot() != null) spotlight(talkSpot());
				else spotlight(value2);
		}
	}

	/** Los focos de cuando hablan: el chart solo apaga la luz ("full"); en el mod publicado va alternando quien habla. Pulsos, del video. */
	static final TALK_SPOTS:Array<{beat:Int, spot:String}> = [
		{beat: 224, spot: 'left'}, {beat: 228, spot: 'right'}, {beat: 232, spot: 'left'}, {beat: 236, spot: 'right'}, {beat: 240, spot: 'left'},
		{beat: 244, spot: 'right'}, {beat: 248, spot: 'left'}, {beat: 252, spot: 'double'}, {beat: 255, spot: 'full'}, {beat: 256, spot: null},
		{beat: 361, spot: 'right'}, {beat: 364, spot: 'double'}, {beat: 384, spot: null}
	];

	function talkSpot():String
	{
		var now:String = null;
		for (part in TALK_SPOTS) if (curBeat >= part.beat) now = part.spot;
		return now;
	}

	override function beatHit()
	{
		super.beatHit();
		var spot:String = talkSpot();
		if (spot != null) spotlight(spot);
	}

	/** "full" es todo a oscuras; "none", sin foco. */
	function spotlight(spot:String)
	{
		pixelLights.visible = spot != 'none';
		if (pixelLights.visible) pixelLights.animation.play(spot);
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (note.noteType == 'Ring Note')
		{
			rings += cardLife.gain(itemLife.gain(1)); // carta verde: uno más de cada 20
			FlxG.sound.play(Paths.sound('mario-sing/ringhit'));
		}
		if (!note.isSustainNote) popRating(note.rating);
	}

	/** El sprite de calificación del mod: 24x8 con dos versiones de sick (la brillante, mientras todo sea sick). */
	function popRating(name:String)
	{
		var spr:FlxSprite = new FlxSprite();
		spr.loadGraphic(Paths.image('mario-sing/judgements'), true, 24, 8);
		spr.animation.add('sick', [goodRating ? 2 : 0]);
		spr.animation.add('good', [4]);
		spr.animation.add('bad', [6]);
		spr.animation.add('shit', [8]);
		spr.animation.play(name);
		spr.scale.set(4, 4);
		spr.updateHitbox();
		spr.antialiasing = false;
		spr.visible = !Curses.hudHidden();
		spr.setPosition(878, 506);
		add(spr);
		FlxTween.tween(spr, {y: spr.y - 20}, 0.2);
		new FlxTimer().start(0.2, function(_)
		{
			remove(spr, true);
			spr.destroy();
		});
		if (name != 'sick' || play.songMisses != 0) goodRating = true;
	}

	override function noteMiss(note:Note)
	{
		if (!play.missSpared) hit(true);
	}

	override function noteMissPress(direction:Int)
	{
		if (!play.missSpared) hit(false);
	}

	/** Un fallo: sin anillos, muerte; con ellos, parpadea 3 s sin poder recibir otro. `half`: se pierde la mitad (el tecleo en vacío, todos). */
	function hit(half:Bool)
	{
		if (hurt) return;
		var boyfriend = play.boyfriend;
		if (rings == 0)
		{
			// la carta amarilla tambien vale sin anillos (W5, 23/12/2026): la mitad de las veces ese golpe no mata
			if (!play.practiceMode && CardLife.roll() > 0 && !play.cardSavesLife()) play.health = 0;
		}
		else
		{
			FlxFlicker.flicker(play.boyfriendGroup, HURT_SECONDS, 0.2, true);
			FlxG.sound.play(Paths.sound('mario-sing/ringloss'));
			eventTimers.push(new FlxTimer().start(0.5, function(_)
			{
				if (!play.isDead) boyfriend.dance();
			}));
		}
		if (play.gf != null && play.gf.curCharacter == 'mario-sing-gf') play.gf.playAnim('sad' + FlxG.random.int(1, 4), true);
		var lost:Int = half && rings > 5 ? rings - Std.int(rings / 2) : rings;
		rings -= Std.int(Math.min(rings, cardLife.lose(backend.Items.skullHits(lost))));
		boyfriend.playAnim('hit', true);
		boyfriend.specialAnim = true;
		hurt = true;
		// Skull: los anillos ya se pierden todos, asi que lo que cuesta el doble es librarse: la mitad de tiempo sin poder recibir otro golpe (26/12/2026)
		eventTimers.push(new FlxTimer().start(HURT_SECONDS / backend.Items.skullDamage(), function(_) hurt = false));
	}

	override function destroy()
	{
		if (barCam != null && FlxG.cameras.list.contains(barCam)) FlxG.cameras.remove(barCam, true);
		super.destroy();
	}
}

/**
 * Game over de MARIO SING AND GAME RYTHM 9: no lo tiene propio. Suena "ringout", las notas desaparecen, BF y la GF dan un salto y
 * caen fuera de la pantalla (el escenario sigue ahí, quieto, y la canción sigue sonando sin voces) y a 1,5 s se reinicia sola, sin menú.
 */
@:access(substates.GameOverSubstate)
class SomariGameOver extends GameOverCustom
{
	var stage:SomariStage;
	var time:Float = 0;
	var ended:Bool = false;

	public function new(stage:SomariStage)
	{
		super();
		this.stage = stage;
		autoLoop = false;
		lateEnd = true;
		endFadeDelay = 0;
		endFadeTime = 0.25;
	}

	override function create()
	{
		var play:PlayState = PlayState.instance;
		play.persistentDraw = true; // el escenario sigue dibujándose debajo
		play.KillNotes();
		FlxG.sound.music.onComplete = null;
		FlxG.sound.music.play(true, Math.max(sub.songTime, 0));
		FlxG.camera.target = null;
		FlxG.camera.scroll.set(SomariStage.CAM_X - FlxG.width / 2, SomariStage.CAM_Y - FlxG.height / 2);
		FlxG.sound.play(Paths.sound('mario-sing/ringout'));
		var bf:objects.Character = sub.boyfriend;
		var gf:objects.Character = play.gf;
		FlxFlicker.stopFlickering(play.boyfriendGroup);
		play.boyfriendGroup.visible = true;
		bf.visible = true;
		if (bf.hasAnimation('death')) bf.playAnim('death', true);
		if (gf != null)
		{
			gf.playAnim('die', true);
			FlxTween.tween(gf, {y: gf.y - 120}, 0.6, {ease: FlxEase.quadOut, onComplete: function(_)
				FlxTween.tween(gf, {y: 1600}, 1, {ease: FlxEase.quadIn})});
		}
		FlxTween.tween(bf, {y: bf.y - 100}, 0.5, {ease: FlxEase.quadOut, onComplete: function(_)
			FlxTween.tween(bf, {y: 1600}, 0.7, {ease: FlxEase.quadIn})});
	}

	override function update(elapsed:Float)
	{
		var gf:objects.Character = PlayState.instance.gf;
		if (gf != null) gf.update(elapsed); // el estado de debajo no se actualiza: la animación de la GF, a mano
		time += elapsed;
		if (!ended && time >= 1.5)
		{
			ended = true;
			sub.endBullshit();
		}
	}

	override function canConfirm():Bool return false;
}
