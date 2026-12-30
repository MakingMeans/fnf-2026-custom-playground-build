package states.stages;

import states.stages.objects.CodenameFeel;
import flixel.FlxCamera;
import flixel.input.keyboard.FlxKey;
import flixel.math.FlxRect;
import backend.InputFormatter;
import openfl.display.BlendMode;
import objects.Note;
import states.stages.objects.TotEye;

/**
 * Trick or Trouble (Bikini Horrors), escenario "tot" (data/stages/tot.xml y .hx del mod; songs/trick-or-trouble/scripts:
 * healthBar.hx, eyes.hx, killCount.hx, niauuuuuuuuuuuuu.hx y events.hx; data/notes/GhostNote.hx y HorrorNote.hx),
 * 15/12/2026.
 *
 * SpongeWarlord contra Slendy Bob, Horror Bob, Dumped, Squidward, Plankton... (13 personajes: los "Change Character" no
 * se precargan, ver objects/LazyCharacters). Tres actos con sus rotulos, el final en el cielo con Horror Bob volando.
 *  - HUD propio en su camara (sin los golpes de zoom del HUD): barra de vida con relleno recortado, barra "ulti" que se
 *    llena en 396 s desde el paso 448 (llena: marco con fuego) y los textos con la fuente Unutterable.
 *  - Semaforo (pasos 3536-4416): rojo, amarillo y, un paso antes del verde, 0,45 s para esquivar (accion `dodge`,
 *    ESPACIO) a Plankton, que cruza la pantalla; si no, -1,4 de vida. Con botplay esquiva solo, salvo que se pulse a
 *    mano durante ese semaforo (entonces cuenta lo pulsado: asi se prueba el fallo con -press).
 *  - GhostNote (-0,3) y HorrorNote (-0,5): no hay que tocarlas; el bot las deja pasar y dejarlas pasar no cuenta como
 *    fallo. Con la carta azul no quitan vida (como el veneno).
 *  - Ojos en el HUD (pasos 1976-3256), contador de victimas (cada cambio de rival), "yo soy el elegido" y el reloj.
 */
@:access(states.PlayState)
class TrickOrTroubleStage extends BikiniStage
{
	static inline final DIR:String = 'trick-or-trouble/stage/';
	static inline final HUD:String = 'trick-or-trouble/hud/';
	static inline final FONT:String = 'bikini-unutterable.otf';
	/** Rojo del semaforo; amarillo +8, se puede esquivar +14, verde (Plankton) +16, apagado +24. */
	static final RED_STEPS:Array<Int> = [3536, 3568, 3672, 3736, 3800, 3864, 4192, 4256, 4320, 4400];
	/**
	 * Ventana para esquivar: desde 2 pasos antes del verde, 0,75 s (hasta ~0,55 s despues del verde). En el mod era 1 paso
	 * antes y 0,45 s; el usuario no la pasaba y pidio algo mas de margen (16/12/2026).
	 */
	static inline final DODGE_STEP:Int = 14;
	static inline final DODGE_TIME:Float = 0.75;
	static inline final DODGE_DAMAGE:Float = 1.4;
	static inline final ULTI_TIME:Float = 396;
	/** Lo que quita tocar cada nota trampa. */
	static final TRAP_DAMAGE:Map<String, Float> = ['GhostNote' => 0.3, 'HorrorNote' => 0.5];

	var fondo:FlxSprite;
	var luz:FlxSprite;
	var fondoBlue:FlxSprite;
	var cielo:FlxSprite;
	var colina2:FlxSprite;
	var colina1:FlxSprite;
	var clockshine:FlxSprite;
	var fondoFinal:FlxSprite;
	var acts:Array<FlxSprite>;
	var spongesoul:FlxSprite;
	var idleSoul:FlxSprite;
	var muelto:FlxSprite;
	var reloj:FlxSprite;
	var corre:FlxSprite;
	var elegido:Array<FlxSprite>;
	var blackOverlay:FlxSprite;

	var hudCam:FlxCamera;
	var hudCams:Array<FlxCamera>;
	var fire:FlxSprite;
	var barBG:FlxSprite;
	var barFill:FlxSprite;
	var bar:FlxSprite;
	var ultiBG:FlxSprite;
	var ultiFill:FlxSprite;
	var ulti:FlxSprite;
	var barUlti:FlxSprite;
	var barParts:Array<FlxSprite>;
	var ultiProgress:Float = 0;
	var ultiRunning:Bool = false;
	var barsGone:Bool = false;

	var semaforo:FlxSprite;
	var press:FlxSprite;
	var canDodge:Bool = false;
	var dodgeTimer:Float = 0;
	var lightOn:Bool = false;
	var manualDodge:Bool = false;
	/** Avisos de la primera vez (16/12/2026): esquivar y notas trampa. Salen en cada intento. */
	var dodgeHint:FlxText;
	var dodgeHintShown:Bool = false;
	var trapHint:FlxText;
	var trapNote:Note;
	var trapHinted:Array<String> = [];

	var eyes:Array<FlxSprite>;
	var horrorEyes:Array<FlxSprite>;
	var kills:Map<String, FlxSprite>;

	var shakeTimer:Float = 0;
	var bobFly:Bool = false;
	var dadBaseX:Float = 0;
	var dadBaseY:Float = 0;
	var dadSineTime:Float = 2;

	override function create()
	{
		super.create();
		fondo = addStage('fondo', -588, -1254);
		luz = addStage('luz', -588, -1254, 1, 0);
		fondoBlue = addStage('fondo_blue', -588, -1254, 1, 0);
		cielo = addStage('cielo', -1188, -1254, 0.1, 0);
		colina2 = addStage('colina_2', -1188, -1254, 0.2, 0);
		colina1 = addStage('colina_1', -1188, -1254, 0.25, 0);
		clockshine = addStage('clockshine', 570, 1251, 1, 0);
		clockshine.angle = -8.96;
		fondoFinal = addStage('fondo_final', -588, -1254, 1, 0);
		acts = [addStage('act1', 215, 311, 0.9, 0), addStage('act2', 632, -462, 0.9, 0), addStage('act3', 1238, 300, 0.9, 0)];
		spongesoul = stageSprite(DIR + 'spongesoul', 588, 90, 1, 1, 1, [['idle', '', 24, false]]);
		spongesoul.blend = BlendMode.ADD;
		spongesoul.alpha = 0;
		add(spongesoul);
		idleSoul = stageSprite(DIR + 'IDLE', 588, 90, 1, 1, 1, [['idle', '', 24, true]]);
		idleSoul.blend = BlendMode.ADD;
		idleSoul.alpha = 0;
		add(idleSoul);
		FlxTween.tween(idleSoul, {y: idleSoul.y - 30}, 1.1, {ease: FlxEase.sineInOut, type: PINGPONG});
	}

	function addStage(name:String, x:Float, y:Float, scroll:Float = 1, alpha:Float = 1):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + name, x, y, 1, scroll, scroll);
		spr.alpha = alpha;
		add(spr);
		return spr;
	}

	/** Sprites del XML con scroll 0, zoomfactor 0 y updateHitbox (quietos en pantalla, en la camara del juego). */
	function screenSprite(name:String, x:Float, y:Float, scale:Float, ?anims:Array<Array<Dynamic>>):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + name, x, y, scale, 0, 0, anims, 0);
		spr.updateHitbox();
		add(spr);
		return spr;
	}

	override function createPost()
	{
		play.attackHits = 0; // los semaforos (mision 'dodge')
		super.createPost();
		// por delante de los personajes (despues de <bf>/<dad> en el XML)
		muelto = addStage('muelto', 2398, 1144, 1, 0);
		reloj = screenSprite('reloj', 50, 200, 1);
		reloj.alpha = 0;
		corre = screenSprite('CORRE', 1200, 435, 0.2, [['idle', '', 24, true]]);
		elegido = [for (name in ['yo', 'soy', 'el', 'elegido']) screenSprite(name, 100, 230, 0.7)];
		for (spr in elegido)
		{
			spr.blend = BlendMode.ADD;
			spr.alpha = 0;
		}
		dadBaseX = dad.x;
		dadBaseY = dad.y;
		zooming = true; // camZooming = true en su postCreate (tot.hx): los golpes de zoom, desde el principio y no desde la primera nota

		setupHud();
		setupSemaforo();
		setupEyes();
		setupKills();
		setupTrapNotes();

		blackOverlay = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		blackOverlay.scale.set(FlxG.width, FlxG.height);
		blackOverlay.updateHitbox();
		blackOverlay.scrollFactor.set();
		blackOverlay.cameras = [camHUD];
		play.add(blackOverlay);
	}

	// ------------------------------------------------------------------ HUD (healthBar.hx)
	function hudSprite(key:String, x:Float, y:Float, scale:Float, cams:Array<FlxCamera>, ?anim:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		if (anim != null)
		{
			spr.frames = Paths.getSparrowAtlas(key);
			spr.animation.addByPrefix(anim, anim, 24, true);
			spr.animation.play(anim);
		}
		else spr.loadGraphic(Paths.image(key));
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.cameras = cams;
		play.add(spr);
		return spr;
	}

	function setupHud()
	{
		// customHUDCamera del mod: encima del HUD, sin sus golpes de zoom
		hudCam = new FlxCamera();
		hudCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.remove(camOther, false);
		FlxG.cameras.add(hudCam, false);
		FlxG.cameras.add(camOther, false);
		hudCams = [hudCam];

		// la barra y los iconos de Psych no se usan
		play.healthBar.visible = false;
		play.iconP1.visible = play.iconP2.visible = false;

		fire = hudSprite(HUD + 'fire', 7, -110, 0.85, hudCams, 'idle');
		barBG = hudSprite(HUD + 'healthBarFondo', 70, 20, 0.85, hudCams);
		barFill = hudSprite(HUD + 'healthBarFill', 238, 95, 0.85, hudCams);
		bar = hudSprite(HUD + 'healthBar', 70, 20, 0.85, hudCams);
		ultiBG = hudSprite(HUD + 'ultiFondo', 290, 155, 0.85, hudCams);
		ultiFill = hudSprite(HUD + 'ultiFill', 292, 156, 0.85, hudCams);
		ulti = hudSprite(HUD + 'ulti', 290, 155, 0.85, hudCams);
		barUlti = hudSprite(HUD + 'healthBarUlti', 70, 20, 0.85, hudCams);
		barParts = [barBG, barFill, bar, ultiBG, ultiFill, ulti];
		for (spr in barParts.concat([fire, barUlti])) spr.alpha = 0;
		ultiFill.clipRect = new FlxRect(0, 0, 0, ultiFill.frameHeight);

		// los textos, abajo a la izquierda con la fuente Unutterable (comparado con un video de la V4 el 29/12/2026: iban 400 px a la derecha)
		var texts:Array<FlxText> = [hud.missesTxt, hud.scoreTxt, hud.accuracyTxt];
		var ys:Array<Float> = [600, 630, 660];
		for (i in 0...texts.length)
		{
			var txt:FlxText = texts[i];
			var y:Float = ys[i];
			txt.font = Paths.font(FONT);
			txt.borderStyle = NONE;
			txt.fieldWidth = 1000;
			txt.updateHitbox();
			txt.x = 80;
			txt.y = y;
			txt.cameras = hudCams;
			txt.alpha = 0;
		}
	}

	/** showHUD del mod: textos, flechas y barras. */
	function showHud(time:Float)
	{
		var list:Array<FlxSprite> = [hud.scoreTxt, hud.accuracyTxt, hud.missesTxt];
		for (strum in play.playerStrums.members) list.push(strum);
		for (strum in play.opponentStrums.members) list.push(strum);
		if (!barsGone) list = list.concat(barParts);
		for (spr in list) FlxTween.tween(spr, {alpha: 1}, time, {ease: FlxEase.quadInOut});
	}

	function updateHud(elapsed:Float)
	{
		if (barsGone) return;
		var percent:Float = FlxMath.bound(play.health / 2, 0, 1);
		barFill.clipRect = new FlxRect(0, 0, barFill.frameWidth * percent, barFill.frameHeight);
		if (ultiRunning && ultiProgress < 1)
		{
			ultiProgress = FlxMath.bound(ultiProgress + elapsed / ULTI_TIME, 0, 1);
			ultiFill.clipRect = new FlxRect(0, 0, ultiFill.frameWidth * ultiProgress, ultiFill.frameHeight);
			if (ultiProgress >= 1)
			{
				bar.alpha = 0;
				barUlti.alpha = 1;
				fire.alpha = 1;
				barParts.remove(bar);
			}
		}
	}

	// ------------------------------------------------------------------ semaforo (niauuuuuuuuuuuuu.hx)
	function setupSemaforo()
	{
		semaforo = new FlxSprite(600, 900);
		semaforo.frames = Paths.getSparrowAtlas(HUD + 'semaforo');
		for (name in ['red', 'yellow', 'green', 'empty']) semaforo.animation.addByPrefix(name, name, 24, true);
		semaforo.scale.set(0.7, 0.7);
		semaforo.updateHitbox();
		semaforo.animation.play('empty');
		semaforo.flipY = ClientPrefs.data.downScroll;
		semaforo.antialiasing = ClientPrefs.data.antialiasing;
		semaforo.cameras = [camHUD];
		play.add(semaforo);
		press = hudSprite(HUD + 'PRESS', 725, 425, 0.6, [camHUD]);
		press.alpha = 0;
	}

	function semaforoStep(step:Int)
	{
		switch (step)
		{
			case 3264: FlxTween.tween(semaforo, {y: 500}, 1.5, {ease: FlxEase.quartOut});
			case 3272: FlxTween.tween(press, {alpha: 1}, 0.7);
			case 3308: FlxTween.tween(press, {alpha: 0}, 0.7);
			case 4544: FlxTween.tween(semaforo, {y: 900}, 1.5, {ease: FlxEase.quartIn});
		}
		// Cat Ears: la luz roja, medio segundo antes (cinco o seis pasos; la verde, que es cuando se pulsa, se queda)
		var early:Int = Math.round(play.warnAhead() * 1000 / Conductor.stepCrochet);
		for (red in RED_STEPS)
		{
			if (step == red - early)
			{
				lightOn = true;
				manualDodge = false;
				semaforo.animation.play('red');
				FlxG.sound.play(Paths.sound('bikini/semaforo'));
				if (red == RED_STEPS[0]) showDodgeHint();
			}
			switch (step - red)
			{
				case 8:
					semaforo.animation.play('yellow');
					FlxG.sound.play(Paths.sound('bikini/semaforo'));
				case 14: // DODGE_STEP
					canDodge = true;
					dodgeTimer = DODGE_TIME * play.spaceMargin();
					if (dodgeHint != null) dodgeHintNow();
				case 16:
					FlxG.sound.play(Paths.sound('bikini/naiu'));
					FlxG.sound.play(Paths.sound('bikini/semafoGO'));
					semaforo.animation.play('green');
					// tot.hx: Plankton cruza y vuelve a su sitio
					FlxTween.tween(dad, {x: dad.x - 7000}, 0.5, {onComplete: function(_) setCnPos(dad, -226, cnY(dad))});
				case 24:
					semaforo.animation.play('empty');
					lightOn = false;
			}
		}
	}

	function dodge()
	{
		canDodge = false;
		dodgeTimer = 0;
		if (boyfriend.hasAnimation('dodge')) boyfriend.playAnim('dodge', true);
		boyfriend.specialAnim = true;
		hideDodgeHint();
	}

	// ------------------------------------------------------------------ avisos de la primera vez (revision del usuario)
	/** Tecla de la accion `dodge` como se ve en Controles (ESPACIO por defecto). */
	static function dodgeKey():String
	{
		var keys:Array<FlxKey> = ClientPrefs.keyBinds.get('dodge');
		if (keys != null)
			for (key in keys)
				if (key != FlxKey.NONE) return InputFormatter.getKeyName(key).toUpperCase();
		return 'SPACE';
	}

	function hintLabel(text:String, size:Int, width:Float, align:FlxTextAlign):FlxText
	{
		var label:FlxText = new FlxText(0, 0, width, text, size);
		label.setFormat(Paths.font(FONT), size, FlxColor.WHITE, align, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		label.borderSize = 3;
		label.antialiasing = ClientPrefs.data.antialiasing;
		label.scrollFactor.set();
		label.cameras = [camHUD];
		play.add(label);
		return label;
	}

	/** Primer semaforo: que hay que hacer, junto al semaforo (donde el mod ponia su "PRESS SPACE WHEN GREEN"). */
	function showDodgeHint()
	{
		if (dodgeHint != null || dodgeHintShown) return;
		dodgeHintShown = true;
		dodgeHint = hintLabel('WHEN THE LIGHT TURNS GREEN\nPRESS ' + dodgeKey() + ' TO DODGE!', 34, 620, LEFT);
		dodgeHint.setPosition(650, 410);
		dodgeHint.alpha = 0;
		FlxTween.tween(dodgeHint, {alpha: 1}, 0.3);
	}

	/** La ventana se abre: "PRESS ... NOW!" en grande y en amarillo. */
	function dodgeHintNow()
	{
		FlxTween.cancelTweensOf(dodgeHint);
		dodgeHint.text = 'PRESS ' + dodgeKey() + ' NOW!';
		dodgeHint.size = 54;
		dodgeHint.color = FlxColor.YELLOW;
		dodgeHint.alpha = 1;
		dodgeHint.scale.set(1.25, 1.25);
		FlxTween.tween(dodgeHint.scale, {x: 1, y: 1}, 0.2, {ease: FlxEase.backOut});
	}

	function hideDodgeHint()
	{
		if (dodgeHint == null) return;
		var label:FlxText = dodgeHint;
		dodgeHint = null;
		FlxTween.cancelTweensOf(label);
		FlxTween.tween(label, {alpha: 0}, 0.6, {startDelay: 0.4, onComplete: function(_)
		{
			play.remove(label, true);
			label.destroy();
		}});
	}

	/**
	 * La primera nota trampa de cada tipo (GhostNote, HorrorNote) que entra en pantalla lleva al lado "DON'T HIT THESE!"
	 * hasta que pasa las flechas.
	 */
	function updateTrapHints()
	{
		if (trapHint == null && trapHinted.length < 2)
			for (note in play.notes.members)
			{
				if (note == null || !note.alive || !note.mustPress || note.isSustainNote) continue;
				if (!TRAP_DAMAGE.exists(note.noteType) || trapHinted.contains(note.noteType)) continue;
				if (note.y < 0 || note.y > FlxG.height - note.height) continue;
				trapHinted.push(note.noteType);
				trapNote = note;
				trapHint = hintLabel("DON'T HIT\nTHESE!", 40, 300, RIGHT);
				trapHint.alpha = 0;
				FlxTween.tween(trapHint, {alpha: 1}, 0.2);
				break;
			}
		if (trapHint == null) return;
		var gone:Bool = trapNote == null || !trapNote.alive || !trapNote.exists;
		var strumY:Float = play.playerStrums.members[0].y;
		if (!gone && (ClientPrefs.data.downScroll ? trapNote.y > strumY : trapNote.y < strumY)) gone = true;
		if (!gone)
		{
			trapHint.x = trapNote.x - trapHint.width - 20;
			trapHint.y = trapNote.y + (trapNote.height - trapHint.height) / 2;
			return;
		}
		var label:FlxText = trapHint;
		trapHint = null;
		trapNote = null;
		FlxTween.tween(label, {alpha: 0}, 0.5, {startDelay: 0.6, onComplete: function(_)
		{
			play.remove(label, true);
			label.destroy();
		}});
	}

	function updateSemaforo(elapsed:Float)
	{
		var pressed:Bool = !play.paused && Controls.instance.justPressed('dodge');
		if (pressed && lightOn) manualDodge = true;
		if (!canDodge) return;
		// el bot esquiva solo a mitad de la ventana (si se pulso a mano durante el semaforo, manda lo pulsado)
		if (pressed || (!manualDodge && dodgeTimer <= DODGE_TIME / 2 && play.autoMechanics)) dodge();
		else if (!manualDodge && dodgeTimer <= DODGE_TIME / 2 && play.autoDodge()) dodge(); // carta o bloque cafe
		else
		{
			dodgeTimer -= elapsed;
			if (dodgeTimer <= 0)
			{
				canDodge = false;
				hideDodgeHint();
				play.attackHits++;
				play.health -= DODGE_DAMAGE;
				FlxG.sound.play(Paths.sound('bikini/crash'));
			}
		}
	}

	// ------------------------------------------------------------------ ojos (eyes.hx) y victimas (killCount.hx)
	function eye(key:String, x:Float, y:Float, scale:Float):FlxSprite
	{
		var spr:FlxSprite = new TotEye(HUD + key, x, y, scale, camHUD);
		play.add(spr);
		return spr;
	}

	function setupEyes()
	{
		eyes = [
			eye('dumped_eye', 590, 10, 0.85), eye('dumped_eye', 900, 570, 0.4), eye('dumped_eye', 990, 400, 0.7),
			eye('dumped_eye', 900, 300, 0.2), eye('dumped_eye', 620, 340, 0.625), eye('dumped_eye', 940, 130, 0.55),
			eye('dumped_eye', 580, 90, 1.5)
		];
		horrorEyes = [eye('horror_eye', 890, 10, 0.85), eye('horror_eye', 590, 310, 0.85), eye('horror_eye', 890, 610, 0.5)];
	}

	function eyesAnim(list:Array<FlxSprite>, anim:String)
		for (spr in list) spr.animation.play(anim, true);

	function eyesStep(step:Int)
	{
		switch (step)
		{
			case 1976: eyes[0].animation.play('open', true);
			case 1980: eyes[2].animation.play('open', true);
			case 1984: for (i in [3, 1, 4, 5]) eyes[i].animation.play('open', true);
			case 2112: eyesAnim(eyes.slice(0, 6), 'close');
			case 2368: eyesAnim(eyes.slice(0, 6), 'open');
			case 2496: eyes[6].animation.play('open', true);
			case 2742: eyesAnim(eyes, 'close');
			case 3008: eyesAnim(horrorEyes, 'open');
			case 3256: eyesAnim(horrorEyes, 'close');
		}
	}

	function setupKills()
	{
		kills = new Map();
		for (name in ['slendybob', 'dumped', 'redMist', 'messenger', 'horror'])
		{
			var spr:FlxSprite = hudSprite(HUD + 'kill_' + name, 840, 640, 0.6, [camHUD]);
			spr.alpha = 0;
			kills.set(name, spr);
		}
		var halo:FlxSprite = hudSprite(HUD + 'kill_hallokill', 500, 155, 0.7, [camHUD]);
		halo.screenCenter();
		halo.alpha = 0;
		kills.set('hallokill', halo);
	}

	function showKill(name:String)
	{
		var spr:FlxSprite = kills.get(name);
		spr.alpha = 1;
		new FlxTimer().start(5, function(_) FlxTween.tween(spr, {alpha: 0}, 1));
	}

	// ------------------------------------------------------------------ notas trampa (GhostNote, HorrorNote)
	function setupTrapNotes()
	{
		for (note in play.unspawnNotes)
		{
			var damage:Null<Float> = TRAP_DAMAGE.get(note.noteType);
			if (damage == null) continue;
			var oldHeight:Int = note.frameHeight;
			var end:Bool = note.isSustainNote && note.animation.curAnim != null && note.animation.curAnim.name.endsWith('end');
			note.texture = 'bikini/notes/' + note.noteType;
			if (note.isSustainNote && !end && note.frameHeight > 0 && note.frameHeight != oldHeight)
			{
				note.scale.y *= oldHeight / note.frameHeight;
				note.updateHitbox();
			}
			if (note.rgbShader != null) note.rgbShader.enabled = false;
			// el bot no las toca y dejarlas pasar no es fallo; tocarlas quita vida (con la carta roja, nada; hasta el 23/12, la azul)
			note.ignoreNote = note.badNote = true;
			note.missHealth = 0;
			note.hitHealth = -damage;
		}
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (TRAP_DAMAGE.exists(note.noteType) && !note.isSustainNote) FlxG.sound.play(Paths.sound('bikini/ghost_hit'));
	}

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		updateHud(elapsed);
		updateSemaforo(elapsed);
		updateTrapHints();
		if (shakeTimer > 0)
		{
			camGame.shake(0.03, 0.03);
			shakeTimer -= elapsed;
		}
		if (bobFly)
		{
			dadSineTime += elapsed * 4;
			dad.y = dadBaseY + Math.sin(dadSineTime) * 60;
			dad.x = dadBaseX + Math.cos(dadSineTime / 2) * 1.5 * 60;
			dad.angle = Math.cos(dadSineTime / 2) * 60 / 50;
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (!CodenameFeel.old) hideRival(); // la fila de sus rivales no se ve en el mod: quedaba detras de la barra de vida
	}

	// ------------------------------------------------------------------ pasos (tot.hx y los scripts de la cancion)
	override function songStep(step:Int)
	{
		semaforoStep(step);
		eyesStep(step);
		switch (step)
		{
			case 0:
				FlxTween.tween(blackOverlay, {alpha: 0}, 5);
			case 448:
				ultiRunning = true;
			case 504:
				showHud(0.7);
			case 576:
				FlxTween.tween(acts[0], {alpha: 0.8}, 0.3);
			case 640:
				FlxTween.tween(acts[0], {alpha: 0}, 1);
			case 1456, 2736, 4544:
				FlxTween.tween(fondo, {alpha: 0.3}, 1.7);
				FlxTween.tween(camGame, {zoom: camGame.zoom + 0.6}, 1.7, {ease: FlxEase.quintIn});
			case 1472, 2752:
				fondo.alpha = 0;
				fondoBlue.alpha = 1;
				shakeTimer = 0.2;
				showKill(step == 1472 ? 'slendybob' : 'dumped');
			case 1720:
				FlxTween.tween(camGame.scroll, {y: camGame.scroll.y - 1600}, 0.8, {ease: FlxEase.quintIn});
			case 1728:
				fondo.alpha = 1;
				fondoBlue.alpha = 0;
				FlxTween.tween(acts[1], {alpha: 0.8}, 0.3);
				setCnPos(gf, 220, 212);
				camGame.scroll.x = 728;
			case 1792:
				FlxTween.tween(acts[1], {alpha: 0}, 1);
			case 2112:
				FlxTween.tween(luz, {alpha: 1}, 0.5);
				FlxTween.tween(fondo, {alpha: 0.5}, 0.5);
			case 2352:
				FlxTween.tween(luz, {alpha: 0}, 1);
				FlxTween.tween(fondo, {alpha: 1}, 1);
			case 3008, 3072, 3136, 3200:
				reloj.alpha = 1;
			case 3009, 3073, 3137, 3201:
				FlxTween.tween(reloj, {alpha: 0}, 0.2);
			case 3256:
				FlxTween.tween(camGame.scroll, {x: camGame.scroll.x + 820}, 0.8, {ease: FlxEase.quintIn});
			case 3264:
				fondo.alpha = 1;
				fondoBlue.alpha = 0;
				setCnPos(gf, 750, 512);
			case 3326:
				showKill('redMist');
			case 3328:
				muelto.alpha = 1;
				dad.x += 1500;
			case 3392:
				FlxTween.tween(camGame.scroll, {x: 1602, y: 571}, 1.6, {ease: FlxEase.quartInOut});
			case 3398:
				FlxTween.tween(dad, {x: dad.x - 1500}, 0.7);
				dad.playAnim('idle', true);
			case 3408:
				FlxTween.tween(acts[2], {alpha: 0.8}, 0.3);
			case 3472:
				FlxTween.tween(acts[2], {alpha: 0}, 1);
			case 3920:
				FlxTween.tween(corre, {x: corre.x - 1500}, 23);
			case 4560:
				finalPhase();
			case 4780:
				elegido[0].alpha = 0.5;
			case 4784:
				elegido[1].alpha = 0.5;
			case 4795:
				elegido[2].alpha = 0.5;
				spongesoul.alpha = 1;
			case 4796:
				spongesoul.animation.play('idle', true);
			case 4798:
				elegido[3].alpha = 0.5;
			case 4808:
				FlxTween.tween(camGame, {zoom: camGame.zoom + 0.8}, 0.8, {ease: FlxEase.quintIn});
			case 4816:
				for (spr in elegido) spr.alpha = 0;
				idleSoul.alpha = 1;
				spongesoul.alpha = 0;
				addCamOffset(boyfriend, 0, -150);
				FlxTween.tween(clockshine, {y: clockshine.y - 1700}, 3, {ease: FlxEase.quadInOut});
			case 4864:
				FlxTween.tween(clockshine, {y: clockshine.y - 90}, 3, {ease: FlxEase.sineInOut, type: PINGPONG});
			case 5376:
				FlxTween.tween(cielo, {alpha: 0.3}, 1.7);
				FlxTween.tween(camGame, {zoom: camGame.zoom + 0.8}, 1.7, {ease: FlxEase.quintIn});
			case 5392:
				barsGone = true;
				for (spr in barParts.concat([fire, barUlti, bar])) spr.visible = false;
				for (txt in [hud.scoreTxt, hud.accuracyTxt, hud.missesTxt]) txt.alpha = 0;
				showKill('hallokill');
				showKill('horror');
		}
	}

	/** Paso 4560: el cielo (fuera la casa), Horror Bob vuela y vuelve el HUD. */
	function finalPhase()
	{
		for (spr in [muelto, fondo, fondoBlue]) spr.visible = false;
		for (spr in [fondoFinal, clockshine, colina2, colina1, cielo]) spr.alpha = 1;
		shakeTimer = 0.2;
		bobFly = true;
		dadBaseX = dad.x;
		dadBaseY = dad.y;
		setCnPos(gf, -910, 212);
		showKill('messenger');
		showHud(0.7);
	}
}
