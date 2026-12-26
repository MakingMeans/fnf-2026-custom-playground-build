package states.stages;

import flixel.addons.display.FlxBackdrop;
import flixel.util.FlxAxes;
import objects.Note;
import substates.GameOverSubstate;

/**
 * Perfect Math (Cirno's Funky Rappin', mod de Psych 0.6.2; tools/ports/cirno_funky.py), escenario "pmath". El mod solo trae su
 * codigo dentro del exe: esto sale de leerlo desensamblado.
 *  - Clase: el aula de Cirno. Empieza en negro y sin HUD, Cirno sube desde abajo, cae un cartel y la camara se aleja.
 *  - Autobus (11 s y 44 s): BF y Cirno encima, con el fondo corriendo hacia la izquierda; el viento se lleva las
 *    calificaciones y los numeros del combo.
 *  - Tormenta (22 s y 99 s): hielo en dos capas, niebla y rayos, y los dos flotan arriba y abajo. En la segunda, ademas, el HUD
 *    se ladea en cada pulso.
 *  Las fases las pone el evento "Cirno Change BG" (valor 2); los otros tres son de la camara.
 *  - Notas de hielo ("Hurt Note"): no hay que tocarlas.
 *  - Golpes de zoom cada N pulsos y con la fuerza que diga el evento, sin los de cada compas de Psych.
 *  - La camara se asoma 20 px hacia la flecha que se canta.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class PerfectMathStage extends BaseStage
{
	static inline final KEY:String = 'cirno-funky';
	static inline final LEAN:Float = 20;
	static inline final ENTER:Float = 1000;
	static inline final FLOAT:Float = 75;

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var classroom:Array<FlxSprite>;
	var bus:Array<FlxSprite>;
	var storm:Array<FlxSprite>;
	var sign:FlxSprite;
	var black:FlxSprite;
	var ratingNames:Array<Dynamic>;

	var onBus:Bool;
	var spinny:Bool;
	var spinSide:Float;
	var spinTween:FlxTween;
	var signTween:FlxTween;
	/** Zoom del escenario en esta fase y lo que le suma "Camera Change Zoom". */
	var baseZoom:Float;
	var zoomAdd:Float;
	var zoomFreq:Int;
	var zoomDepth:Float;
	/** Los que flotan en la tormenta, y la altura a la que vuelven. */
	var floating:Array<{char:objects.Character, y:Float, tween:FlxTween}>;

	override function create()
	{
		onBus = spinny = false;
		spinSide = -5;
		baseZoom = play.defaultCamZoom;
		zoomAdd = 0.5;
		zoomFreq = 4;
		zoomDepth = 1;
		floating = [];
		ratingNames = PlayState.ratingStuff;
		PlayState.ratingStuff = [['Baka!', 0.7], ['OK!', 0.8], ['Confident!', 0.9], ['The Strongest!', 1], ['Lunatic!', 1]];

		addSprite('sky', 0, 0, 0, 1.5);
		classroom = [
			addSprite('farbg', 0, -100, 0.75),
			addSprite('middlebg', 0, -50, 0.85),
			addSprite('frontbg', 0, 0, 0.9),
			addSprite('ground', 0, 25, 1)
		];
		var desks:FlxSprite = new FlxSprite(-34, 192);
		desks.frames = Paths.getSparrowAtlas('$KEY/desks');
		desks.animation.addByPrefix('bop', 'BOP', 24, true);
		desks.animation.play('bop');
		desks.antialiasing = ClientPrefs.data.antialiasing;
		desks.scale.set(0.8, 0.8); // sin updateHitbox, como en el mod: se escalan desde el centro
		add(desks);
		classroom.push(desks);

		bus = [addBackdrop('bgScroll', X, -4500, 0, -25), addSprite('bus', 0, 0, 1)];
		storm = [addSprite('bgIce', 0, 0, 0, 1.5), addBackdrop('bgLightingBACK', X, 5500, 0, -125)];
		storm[1].alpha = 0.85;
		for (spr in bus.concat(storm)) spr.visible = false;
	}

	function addSprite(name:String, x:Float, y:Float, scroll:Float, scale:Float = 1):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('$KEY/$name'));
		spr.scrollFactor.set(scroll, scroll);
		spr.scale.set(scale, scale);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		add(spr);
		return spr;
	}

	function addBackdrop(name:String, axes:FlxAxes, speedX:Float, speedY:Float, y:Float):FlxBackdrop
	{
		var spr:FlxBackdrop = new FlxBackdrop(Paths.image('$KEY/$name'), axes);
		spr.y = y;
		spr.velocity.set(speedX, speedY);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		add(spr);
		return spr;
	}

	override function createPost()
	{
		addSprite('addOverlay', 0, 0, 0, 1.5).blend = ADD;
		black = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		black.scale.set(FlxG.width * 4, FlxG.height * 4);
		black.scrollFactor.set();
		black.screenCenter();
		add(black);

		var front:Array<FlxSprite> = [
			addBackdrop('bgScrollingIceBACK', XY, -4000, -3000, 0),
			addBackdrop('bgFog', X, -1000, 0, -100),
			addBackdrop('bgScrollingIce', XY, 4000, 3000, 0)
		];
		front[0].alpha = 0.65;
		for (spr in front)
		{
			spr.visible = false;
			storm.push(spr);
		}

		sign = addSprite('sign', 0, -FlxG.height, 0);
		sign.cameras = [camOther];

		for (note in play.unspawnNotes)
			if (note.noteType == 'Hurt Note')
			{
				note.texture = '$KEY/HURTNOTE_assets';
				note.rgbShader.enabled = false;
				note.noteSplashData.disabled = true; // los chispazos del mod para estas notas son una imagen vacia
				note.missHealth = note.isSustainNote ? 0.1 : 0.3; // Psych 0.6
			}

		boyfriend.visible = false;
		camHUD.alpha = 0;
		play.camZooming = true;
		play.camZoomingMult = 0;
		camFollow.setPosition(dad.getGraphicMidpoint().x + dad.cameraPosition[0] + 20, dad.getGraphicMidpoint().y + dad.cameraPosition[1] - 180);
		camGame.snapToTarget();
		play.cameraSpeed = 0; // hasta el "Set Property" de los 2 s
		play.isCameraOnForcedPos = true;
		dad.y += ENTER;

		GameOverSubstate.characterName = 'bf-bus-death';
		Paths.sound('$KEY/fnf_loss_sfx_explode');
	}

	override function startSong() play.isCameraOnForcedPos = false;

	override function updatePost(elapsed:Float) play.defaultCamZoom = baseZoom + zoomAdd;

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Cirno Change BG':
				if (flValue2 != null) changeBG(Std.int(flValue2));
			case 'Camera Change Zoom':
				zoomAdd = flValue1 == null ? 0 : flValue1;
			case 'Camera Zoom Freq/Depth':
				zoomFreq = flValue1 == null || flValue1 < 1 ? 4 : Std.int(flValue1);
				zoomDepth = flValue2 == null ? 1 : flValue2;
		}
	}

	function changeBG(step:Int)
	{
		switch (step)
		{
			case 1:
				FlxTween.tween(dad, {y: dad.y - ENTER}, 1.25, {ease: FlxEase.quadOut});
			case 2:
				moveSign(0, FlxEase.bounceOut);
			case 3:
				FlxTween.tween(camHUD, {alpha: 1}, 0.5);
			case 4:
				FlxTween.tween(black, {alpha: 0}, 0.85);
			case 5:
				FlxTween.num(zoomAdd, 0, 3, {ease: FlxEase.quadInOut}, function(v:Float) zoomAdd = v);
			case 6:
				moveSign(-FlxG.height, FlxEase.quadIn);
			case 7:
				setPhase(true);
			case 8:
				setPhase(false);
			case 9:
				for (char in [dad, boyfriend])
					floating.push({char: char, y: char.y, tween: FlxTween.tween(char, {y: char.y + FLOAT}, 0.85, {ease: FlxEase.quadInOut, type: PINGPONG})});
			case 10:
				for (f in floating)
				{
					f.tween.cancel();
					f.char.y = f.y;
				}
				floating = [];
			case 11:
				spinny = !spinny;
		}
	}

	function moveSign(y:Float, ease:Float->Float)
	{
		if (signTween != null) signTween.cancel();
		signTween = FlxTween.tween(sign, {y: y}, 1.25, {ease: ease});
	}

	/** El autobus o la tormenta: cambia el fondo de golpe, con un destello. */
	function setPhase(toBus:Bool)
	{
		onBus = toBus;
		for (spr in classroom) spr.visible = false;
		for (spr in bus) spr.visible = toBus;
		for (spr in storm) spr.visible = !toBus;
		boyfriend.visible = true;
		if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 2, null, true);
		baseZoom = 1.5;
		zoomAdd = 0;
		camGame.zoom = play.defaultCamZoom = baseZoom;
		GameOverSubstate.characterName = toBus ? 'bf-bus-death' : 'bf-pm3-death';
		GameOverSubstate.deathSoundName = toBus ? 'fnf_loss_sfx' : '$KEY/fnf_loss_sfx_explode';
	}

	// ------------------------------------------------------------------ camara
	override function beatHit()
	{
		if (spinny && !backend.Cards.on('purple')) // carta morada: el HUD no se ladea
		{
			if (spinTween != null) spinTween.cancel();
			camHUD.angle = spinSide;
			spinSide = -spinSide;
			spinTween = FlxTween.tween(camHUD, {angle: 0}, 0.75, {ease: FlxEase.quadOut});
		}
		if (ClientPrefs.data.camZooms && curBeat % zoomFreq == 0)
		{
			camGame.zoom += 0.015 * zoomDepth;
			camHUD.zoom += 0.03 * zoomDepth;
		}

		// el que canta vuelve a su espera: la camara deja de asomarse
		var singer:objects.Character = dadTurn() ? dad : boyfriend;
		if (curBeat >= 0 && curBeat % singer.danceEveryNumBeats == 0 && !singer.getAnimationName().startsWith('sing')) play.isCameraOnForcedPos = false;
	}

	inline function dadTurn():Bool
	{
		var section = PlayState.SONG.notes[play.curSection];
		return section == null || !section.mustHitSection;
	}

	function lean(isDad:Bool, direction:Int)
	{
		if (dadTurn() != isDad) return;
		play.moveCamera(isDad);
		switch (direction)
		{
			case 0: camFollow.x -= LEAN;
			case 1: camFollow.y += LEAN;
			case 2: camFollow.y -= LEAN;
			default: camFollow.x += LEAN;
		}
		play.isCameraOnForcedPos = true;
	}

	override function opponentNoteHit(note:Note) lean(true, note.noteData);

	override function goodNoteHit(note:Note)
	{
		if (note.hitCausesMiss) return;
		lean(false, note.noteData);
		if (note.isSustainNote || !onBus) return;
		// el viento del autobus (los recien puestos: aun sin aceleracion hacia los lados)
		for (spr in play.comboGroup)
			if (spr != null && spr.acceleration.x == 0)
			{
				spr.acceleration.x = 5 - FlxG.random.int(35, 60);
				spr.velocity.x -= FlxG.random.int(125, 150);
			}
	}

	override function destroy()
	{
		if (ratingNames != null) PlayState.ratingStuff = ratingNames;
		ratingNames = null;
		super.destroy();
	}
}
