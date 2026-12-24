package states.stages;

import flixel.util.FlxDestroyUtil;
import backend.BaseStage.Countdown;
import objects.Character;
import objects.HoldToSkip;
import objects.Note;
import objects.PerspectiveSkewSprite;

/**
 * TR-BK y Killbind (Evil B01-K1LL3R, mod de FPS Plus; tools/ports/evil_bk_killbind.py): BF contra el robot del Dr. Einhoff en su garaje, con
 * Dad y Einhoff mirando (data/stages/BkGarage.hxc, data/notetypes/BKNotes.hxc y data/events/BKEvents.hxc).
 *  - Notas del robot (`damagePlayer;X`): cada una quita un X % (1 sin valor) y nunca mata: deja en 0,001.
 *  - `noHeal`: se pulsa y no cura. `forceMiss`: no se puede acertar y dejarla pasar no es fallo.
 *  - La vida, con los numeros de FPS Plus (Scoring.hx): SICK +1,5 %, GOOD +0,75 %, BAD 0, SHIT -1 %, largas 6 %/s, fallo -4 %.
 *  - TR-BK: la primera vez, su entrada (data/cutscenes/TRBKIntro.hxc): el robot se enciende, risas y a los 7,5 s empieza.
 *  - TR-BK en la historia de Raymond (`Raymond.playing`): sin mas notas del jugador, el tajo de Undertale sobre el icono de BF, que le deja la vida al minimo.
 *  - Final obligado de Killbind (solo sus eventos) desde 96,5 s: no se puede morir (`PlayState.noDeath`), la vida cae a cero, se quitan los controles, falso game
 *    over con BF electrocutado y la pantalla se apaga como una tele. La cancion acaba por el `endSong` de siempre.
 *  - Camara de FPS Plus: solo la mueven los eventos ("KB camFocus"...) y se asoma 10 px hacia cada nota del que mira.
 *  No van en Freeplay ni en el mapa: las abre la historia (o `-song tr-bk` / `-song killbind`).
 */
@:access(states.PlayState)
class KillbindStage extends BaseStage
{
	static inline final KEY:String = 'evil-bk';
	static inline final BACK:Float = 0.8;
	static inline final FRONT:Float = 1.2;
	static inline final TINT:FlxColor = 0xFFF4C8BD;

	static inline final NOTE_OFFSET:Float = 10;
	static inline final NOTE_OFFSET_TIME:Float = 1.4;
	static inline final BOP:Float = 0.0175;
	static inline final BOP_HUD:Float = 0.03;
	static inline final BOP_TIME:Float = 0.8;
	/** La entrada de TR-BK: cuando se rien y cuando empieza la cuenta atras. */
	static inline final INTRO_LAUGH:Float = 7;
	static inline final INTRO_END:Float = 7.5;
	/** El zoom de serie del escenario, por el que van multiplicados los del mod. */
	static inline final INTRO_ZOOM:Float = 0.8;

	/** La vida va de 0 a 2: lo minimo que dejan las notas del robot (DAMAGE_SAFE_ZONE). */
	static inline final SAFE:Float = 0.001;
	static inline final HEAL_SICK:Float = 0.03;
	static inline final HEAL_GOOD:Float = 0.015;
	static inline final HEAL_BAD:Float = 0;
	static inline final HEAL_SHIT:Float = -0.02;
	static inline final HOLD_HEAL:Float = 0.12;
	static inline final MISS:Float = 0.08;
	/** El tajo de Raymond: lo que tarda desde la ultima nota del jugador, el golpe desde que empieza el tajo y la vida que deja. */
	static inline final SLASH_WAIT:Float = 350;
	static inline final SLASH_HIT:Float = 0.25;
	static inline final SLASH_LEFT:Float = 0.02;

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var floor:PerspectiveSkewSprite;
	var vignette:FlxSprite;
	var scenery:Array<FlxSprite> = [];
	var dadDoll:FlxAnimate;
	var einhoffDoll:FlxAnimate;
	var dadDollAnim:String = 'bop';
	var einhoffDollAnim:String = 'bop';
	var turnOff:FlxSprite;
	var turnOffBlack:FlxSprite;

	/** Camara: adonde mira, a quien, lo que se asoma y el zoom (el de la cancion mas el golpe). */
	var focus:FlxPoint;
	var focused:String = 'dad';
	var noteOffset:FlxPoint;
	var zoom:Float;
	var bop:Float = 0;
	var bopEvery:Int = 4;
	var bopIntensity:Float = 1;
	var focusTween:FlxTween;
	var offsetTween:FlxTween;
	var zoomTween:FlxTween;
	var bopTween:FlxTween;
	var hudTween:FlxTween;
	var healthTween:FlxTween;

	/** Cuando ataca Raymond (ms de la cancion); infinito, nunca. */
	var slashAt:Float = Math.POSITIVE_INFINITY;

	var vocalsLocked:Bool = false;
	/** Quien tiene la animacion bloqueada (`toggleAnimLock`): ni canta ni baila. */
	var animLocked:Map<String, Bool> = new Map();

	/** La entrada: segundos que lleva (-1: no hay o ya ha acabado). */
	var introTime:Float = -1;
	var introLaughed:Bool = false;
	var introGf:Float = 0;
	var introSounds:Array<FlxSound> = [];
	var skip:HoldToSkip;
	var uiAt:Int;

	override function create()
	{
		focus = FlxPoint.get(650, 450);
		noteOffset = FlxPoint.get();
		zoom = play.defaultCamZoom;

		addSprite('back-wall', 300, 150, BACK);
		addWall('ceiling', false, 745, 160, BACK, 745, -227, FRONT);
		floor = addWall('floor', false, 745, 947, FRONT, 745, 560, BACK);
		var rightWall:PerspectiveSkewSprite = addWall('right-wall', true, 2052, 360, FRONT, 1170, 360, BACK);
		var leftWall:PerspectiveSkewSprite = addWall('left-wall', true, 315, 360, BACK, -567, 360, FRONT);

		addSprite('buttons', 1185, 350, rightWall.scrollAt(1215));
		addSprite('board', -400, 30, leftWall.scrollAt(-200));
		addOnFloor('closed-box', 1240, 570, 25);
		addOnFloor('open-box', 1308, 563, 50);
		addSprite('glow', 160, 250, BACK).blend = ADD;

		// los que miran: la caja de su linea de tiempo, con la esquina en el punto del mod
		dadDoll = addDoll('dad', '__EXPORT/_Dad Atlas', 840, -25, 8, -27, 783);
		einhoffDoll = addDoll('einhoff', '__EXPORT/_Scientist Atlas', 175, -35, -87, -30, 802);

		// solo la primera vez: ni en los reintentos ni empezando a mitad
		if (songName == 'tr-bk' && PlayState.deathCounter == 0 && !PlayState.seenCutscene && PlayState.startOnTime <= 0)
		{
			Paths.sound('$KEY/start-up');
			Paths.sound('$KEY/laughing');
			setStartCallback(startIntro);
		}
	}

	override function createPost()
	{
		boyfriend.scrollFactor.set(1.07, 1.07);
		dad.scrollFactor.set(1.07, 1.07);
		gf.scrollFactor.set(0.98, 0.98);
		gf.color = TINT;
		boyfriend.color = TINT;
		boyfriend.danceEveryNumBeats = 2;

		addSprite('light-off', 700, -250, FRONT);
		addSprite('light-on', -200, -250, FRONT);
		addSprite('foreground-box', -225, 700, FRONT + 0.15);

		vignette = new FlxSprite().loadGraphic(Paths.image('$KEY/vignette'));
		vignette.scrollFactor.set();
		vignette.cameras = [camHUD];
		insert(members.indexOf(play.uiGroup), vignette);
		scenery.push(vignette);

		if (songName == 'killbind') buildTurnOff();

		play.isCameraOnForcedPos = true;
		play.camZoomingMult = 0; // los golpes de camara, los de aqui
		play.sustainsHeal = true;
		play.longMissCounts = true;
		prepareNotes();
		applyCamera();
	}

	/** La tele que se apaga, en la camara fija y por encima de todo: un negro y el blanco de cada fotograma, ya centrado. */
	function buildTurnOff()
	{
		turnOffBlack = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		turnOff = new FlxSprite();
		turnOff.frames = Paths.getSparrowAtlas('$KEY/turn-off');
		turnOff.animation.addByPrefix('off', 'off', 24, false);
		turnOff.antialiasing = ClientPrefs.data.antialiasing;
		for (spr in [turnOffBlack, turnOff])
		{
			spr.cameras = [camOther];
			spr.scrollFactor.set();
			spr.visible = false;
			add(spr);
		}
	}

	// ------------------------------------------------------------------ entrada de TR-BK
	function startIntro()
	{
		introTime = 0;
		play.inCutscene = true;
		uiAt = members.indexOf(play.uiGroup);
		remove(play.uiGroup, true); // sin barra ni textos hasta que empieza (quitar y poner: `visible` pisaria lo que oculten sus opciones)
		dad.playAnim('startUp', true);
		dad.specialAnim = true;
		focused = 'dad';
		moveFocus(650 - 220, 450 + 60, '1.9,expoOut');
		zoomTo(1.4 * INTRO_ZOOM, 1.9, 'expoOut');
		introSounds.push(FlxG.sound.play(Paths.sound('$KEY/start-up')));
		skip = new HoldToSkip(endIntro, camOther);
		add(skip);
	}

	function updateIntro(elapsed:Float)
	{
		introTime += elapsed;
		introGf -= elapsed;
		if (introGf <= 0) // no hay pulsos todavia: GF baila por su cuenta ("idleLoop" en el mod)
		{
			introGf = 60 / PlayState.SONG.bpm;
			gf.dance();
		}
		if (!introLaughed && introTime >= INTRO_LAUGH)
		{
			introLaughed = true;
			laugh();
			introSounds.push(FlxG.sound.play(Paths.sound('$KEY/laughing')));
			introCameraBack();
		}
		if (introTime >= INTRO_END) endIntro();
	}

	function introCameraBack()
	{
		moveFocus(650 + 30, 450, '1.9,expoOut');
		zoomTo(INTRO_ZOOM, 1.9, 'expoOut');
	}

	function endIntro()
	{
		if (introTime < 0) return;
		if (introTime < INTRO_END) // saltada
		{
			for (sound in introSounds) sound.stop();
			dad.specialAnim = false;
			dad.dance();
			introCameraBack();
		}
		introTime = -1;
		introSounds = [];
		skip.finish();
		remove(skip, true);
		skip.destroy();
		skip = null;
		insert(uiAt, play.uiGroup);
		play.inCutscene = false;
		startCountdown();
	}

	// ------------------------------------------------------------------ notas
	/** Todo lo que depende del momento de cada nota (bloqueos, sets de animacion, controles), puesto de antemano. */
	function prepareNotes()
	{
		var locks:Map<String, Array<Float>> = ['bf' => [], 'dad' => []];
		var worried:Float = Math.POSITIVE_INFINITY;
		var noInput:Float = Math.POSITIVE_INFINITY;
		var last:Float = 0;
		for (event in play.eventNotes)
			switch (event.event)
			{
				case 'KB toggleAnimLock': locks.get(event.value1).push(event.strumTime);
				case 'KB setAnimSet': if (event.value2 == 'worried') worried = event.strumTime;
				case 'KB allowPlayerInput': if (event.value1 == 'false') noInput = event.strumTime;
			}

		for (note in play.unspawnNotes)
		{
			var type:String = note.noteType != null ? note.noteType : '';
			var toggles:Int = 0;
			for (time in locks.get(note.mustPress ? 'bf' : 'dad'))
				if (time <= note.strumTime) toggles++;
			if (toggles % 2 == 1) note.noAnimation = note.noMissAnimation = true;

			if (type.startsWith('animSet;')) note.animSuffix = '-' + type.substr(8);
			if (!note.mustPress) continue;
			last = Math.max(last, note.strumTime + note.sustainLength);

			if (note.strumTime >= worried) note.animSuffix = '-worried';
			note.missHealth = MISS;
			note.hitHealth = note.isSustainNote ? HOLD_HEAL * Conductor.stepCrochet / 1000 : HEAL_SICK;
			if (type == 'noHeal') note.hitHealth = 0;
			if (type == 'forceMiss') forceMiss(note);
			if (note.strumTime >= noInput) note.blockHit = note.ignoreNote = true;
		}
		if (songName == 'tr-bk' && backend.Raymond.playing) slashAt = last + SLASH_WAIT;
	}

	function forceMiss(note:Note)
	{
		note.blockHit = true; // ni con las teclas ni con el bot
		note.ignoreNote = true; // dejarla pasar no es un fallo
		note.hitHealth = 0;
		note.texture = '$KEY/force-miss';
		if (note.animation.curAnim != null) note.animation.curAnim.frameRate = 12;
		note.noteSplashData.disabled = true;
	}

	override function opponentNoteHit(note:Note)
	{
		lean('dad', note);
		var type:String = note.noteType != null ? note.noteType : '';
		if (note.isSustainNote || !type.startsWith('damagePlayer')) return;
		var percent:Float = Std.parseFloat(type.split(';')[1]);
		if (Math.isNaN(percent)) percent = 1;
		var damage:Float = percent / 100 * 2 * play.healthLoss;
		if (play.health <= SAFE) return; // a cero (el final, o un fallo de este fotograma) no la sube
		play.health = play.health > damage + SAFE ? play.health - damage : SAFE;
	}

	override function goodNoteHit(note:Note)
	{
		lean('bf', note);
		if (note.isSustainNote || note.hitHealth <= 0 || note.blockColor.length > 0) return;
		// PlayState cura lo del SICK sea cual sea la nota: aqui, la diferencia
		var heal:Float = switch (note.rating)
		{
			case 'good': HEAL_GOOD;
			case 'bad': HEAL_BAD;
			case 'shit': HEAL_SHIT;
			default: HEAL_SICK;
		}
		if (heal != HEAL_SICK) play.health += (heal - HEAL_SICK) * play.healthGain;
	}

	override function noteMiss(note:Note)
		if (dadDollAnim == 'bop') laugh();

	/** Acabada la partida del jugador, Raymond le da un tajo a su icono: toda la vida al minimo, sin matarlo. */
	function slash()
	{
		slashAt = Math.POSITIVE_INFINITY;
		play.noDeath = true;
		var icon:objects.HealthIcon = play.iconP1;
		var cut:FlxSprite = objects.UndertaleUI.slash(icon.x + icon.width / 2, icon.y + icon.height / 2 + 30, 3);
		cut.cameras = [camHUD];
		add(cut);
		new FlxTimer().start(SLASH_HIT, function(_)
		{
			FlxG.sound.play(Paths.sound('dustin/undertale/snd_hurt1'));
			camHUD.shake(0.012, 0.35);
			FlxTween.color(icon, 0.8, FlxColor.RED, FlxColor.WHITE);
			healthTween = FlxTween.num(play.health, SLASH_LEFT, 0.3, {ease: FlxEase.quadOut}, function(v:Float) play.health = v);
		});
	}

	// ------------------------------------------------------------------ los que miran
	function addDoll(folder:String, symbol:String, x:Float, y:Float, left:Float, top:Float, tall:Float):FlxAnimate
	{
		var doll:FlxAnimate = new FlxAnimate(x, y);
		Paths.loadAnimateAtlas(doll, '$KEY/$folder');
		doll.anim.addBySymbolIndices('bop', symbol, [for (i in 0...10) i], 24, false);
		doll.anim.addBySymbolIndices('laugh', symbol, [for (i in 10...52) i], 24, false);
		doll.anim.play('bop', true);
		doll.offset.set(left, top);
		var scroll:Float = floor.scrollAt(y + tall - 30);
		doll.scrollFactor.set(scroll, scroll);
		doll.antialiasing = ClientPrefs.data.antialiasing;
		add(doll);
		scenery.push(doll);
		return doll;
	}

	/** Los dos se rien cuando BF falla (el mod solo pone a reir a Dad). */
	function laugh()
	{
		dadDollAnim = einhoffDollAnim = 'laugh';
		dadDoll.anim.play('laugh', true);
		einhoffDoll.anim.play('laugh', true);
	}

	function bopDolls()
	{
		if (dadDoll == null) return;
		if (dadDollAnim == 'bop' || dadDoll.anim.finished)
		{
			dadDollAnim = 'bop';
			dadDoll.anim.play('bop', true);
		}
		if (einhoffDollAnim == 'bop' || einhoffDoll.anim.finished)
		{
			einhoffDollAnim = 'bop';
			einhoffDoll.anim.play('bop', true);
		}
	}

	override function countdownTick(count:Countdown, num:Int)
		bopDolls();

	override function startSong()
		play.camZooming = true;

	override function beatHit()
	{
		bopDolls();
		if (bopEvery <= 0 || curBeat % bopEvery != 0) return;
		cameraBop(bopIntensity, BOP_TIME, 'quintOut');
	}

	function cameraBop(intensity:Float, time:Float, ease:String)
	{
		if (!ClientPrefs.data.camZooms) return;
		if (bopTween != null) bopTween.cancel();
		bop = BOP * intensity;
		bopTween = FlxTween.num(bop, 0, time, {ease: easeOf(ease)}, function(v:Float) bop = v);
		camHUD.zoom += BOP_HUD * intensity;
	}

	function zoomTo(value:Float, time:Float, ease:String)
	{
		if (zoomTween != null) zoomTween.cancel();
		zoomTween = FlxTween.num(zoom, value, time, {ease: easeOf(ease)}, function(v:Float) zoom = v);
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'KB camFocus': // "quien,x,y" y "segundos,curva"
				var to:Array<String> = value1.split(',');
				focused = to[0];
				var point:FlxPoint = staticCamera(focused);
				moveFocus(point.x + Std.parseFloat(to[1]), point.y + Std.parseFloat(to[2]), value2);
				point.put();
			case 'KB camFocusBetween': // "de,a,cuanto,x,y"
				var to:Array<String> = value1.split(',');
				var from:FlxPoint = staticCamera(to[0]);
				var end:FlxPoint = staticCamera(to[1]);
				var k:Float = Std.parseFloat(to[2]);
				focused = '';
				moveFocus(FlxMath.lerp(from.x, end.x, k) + Std.parseFloat(to[3]), FlxMath.lerp(from.y, end.y, k) + Std.parseFloat(to[4]), value2);
				from.put();
				end.put();
			case 'KB camZoom':
				var how:Array<String> = value2.split(',');
				zoomTo(flValue1, Std.parseFloat(how[0]), how[1]);
			case 'KB camBopFreq':
				bopEvery = Std.parseInt(value1);
			case 'KB camBop': // cuanto, y "segundos,curva"
				var how:Array<String> = value2.split(',');
				cameraBop(flValue1, Std.parseFloat(how[0]), how[1]);
			case 'KB camBopIntensity':
				bopIntensity = flValue1;
			case 'KB toggleAnimLock':
				var on:Bool = animLocked.get(value1) != true;
				animLocked.set(value1, on);
				charOf(value1).skipDance = on;
			case 'KB toggleVocalVolumeLock':
				vocalsLocked = !vocalsLocked;
			case 'KB playVocals':
				play.vocals.volume = 1;
			case 'KB playAnim':
				var char:Character = charOf(value1);
				var anim:String = char.hasAnimation(value2 + char.idleSuffix) ? value2 + char.idleSuffix : value2;
				char.playAnim(anim, true);
				char.specialAnim = true;
			case 'KB setAnimSet':
				var char:Character = charOf(value1);
				char.idleSuffix = '-' + value2;
				char.recalculateDanceIdle();
				if (value1 == 'bf') char.danceEveryNumBeats = 2;
			case 'KB allowDeath':
				play.noDeath = value1 != 'true';
			case 'KB tweenHealthToZero':
				healthTween = FlxTween.num(play.health, 0, flValue1, null, function(v:Float) play.health = v);
			case 'KB allowPlayerInput':
				boyfriend.stunned = value1 != 'true'; // ni teclas ni notas largas
				if (boyfriend.stunned)
					for (strum in play.playerStrums) strum.playAnim('static');
			case 'KB setHudAlpha':
				if (hudTween != null) hudTween.cancel();
				if (flValue2 != null && flValue2 > 0) hudTween = FlxTween.tween(camHUD, {alpha: flValue1}, flValue2);
				else camHUD.alpha = flValue1;
			case 'KB garage-gameoverFakeout':
				for (spr in scenery) spr.visible = false;
				gf.visible = false;
				boyfriend.color = FlxColor.WHITE;
				if (play.cardHud != null) play.cardHud.visible = false;
			case 'KB garage-turnOff':
				turnOff.visible = true;
				turnOff.animation.play('off', true);
		}
	}

	function charOf(name:String):Character
		return switch (name)
		{
			case 'dad': dad;
			case 'gf': gf;
			default: boyfriend;
		}

	/** Camaras fijas del escenario del mod (useStaticStageCameras). */
	function staticCamera(who:String):FlxPoint
		return switch (who)
		{
			case 'dad': FlxPoint.get(650, 450);
			case 'gf': FlxPoint.get(725, 400);
			default: FlxPoint.get(800, 450);
		}

	function moveFocus(x:Float, y:Float, how:String)
	{
		var bits:Array<String> = how.split(',');
		if (focusTween != null) focusTween.cancel();
		focusTween = FlxTween.tween(focus, {x: x, y: y}, Std.parseFloat(bits[0]), {ease: easeOf(bits[1])});
		tweenOffset(0, 0);
	}

	static function easeOf(name:String):Float->Float
		return switch (name)
		{
			case 'elasticOut': FlxEase.elasticOut;
			case 'quadInOut': FlxEase.quadInOut;
			case 'quintOut': FlxEase.quintOut;
			default: FlxEase.expoOut;
		}

	// ------------------------------------------------------------------ camara
	/** La camara se asoma hacia la nota que canta el que se esta mirando. */
	function lean(who:String, note:Note)
	{
		if (note.isSustainNote || focused != who) return;
		switch (note.noteData)
		{
			case 0: tweenOffset(-NOTE_OFFSET, 0);
			case 1: tweenOffset(0, NOTE_OFFSET);
			case 2: tweenOffset(0, -NOTE_OFFSET);
			default: tweenOffset(NOTE_OFFSET, 0);
		}
	}

	function tweenOffset(x:Float, y:Float)
	{
		if (offsetTween != null) offsetTween.cancel();
		offsetTween = FlxTween.tween(noteOffset, {x: x, y: y}, NOTE_OFFSET_TIME, {ease: FlxEase.expoOut});
	}

	override function updatePost(elapsed:Float)
	{
		if (play.paused) return;
		if (introTime >= 0) updateIntro(elapsed);
		if (vocalsLocked) play.vocals.volume = 1;
		if (Conductor.songPosition >= slashAt) slash();
		var who:Character = charOf(focused);
		if ((noteOffset.x != 0 || noteOffset.y != 0) && focused != '' && !who.getAnimationName().startsWith('sing')
			&& (offsetTween == null || offsetTween.finished))
			tweenOffset(0, 0);
		applyCamera();
		// el negro, desde el segundo fotograma: el primero es un destello sobre lo que habia
		if (turnOff != null && turnOff.visible && turnOff.animation.curAnim.curFrame > 0) turnOffBlack.visible = true;
	}

	function applyCamera()
	{
		camFollow.setPosition(focus.x + noteOffset.x, focus.y + noteOffset.y);
		camGame.target = null;
		camGame.scroll.set(camFollow.x - camGame.width * 0.5, camFollow.y - camGame.height * 0.5);
		play.defaultCamZoom = zoom;
		camGame.zoom = zoom + bop;
		if (vignette != null) vignette.scale.set(1 / camHUD.zoom, 1 / camHUD.zoom);
	}

	// ------------------------------------------------------------------ escenario
	function addSprite(name:String, x:Float, y:Float, scroll:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('$KEY/$name'));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set(scroll, scroll);
		add(spr);
		scenery.push(spr);
		return spr;
	}

	/** Apoyado en el suelo: se mueve como el punto del suelo que pisa. */
	function addOnFloor(name:String, x:Float, y:Float, lift:Float):FlxSprite
	{
		var spr:FlxSprite = addSprite(name, x, y, 1);
		var scroll:Float = floor.scrollAt(y + spr.height - lift);
		spr.scrollFactor.set(scroll, scroll);
		return spr;
	}

	function addWall(name:String, vertical:Bool, bottomX:Float, bottomY:Float, bottomScroll:Float, topX:Float, topY:Float, topScroll:Float):PerspectiveSkewSprite
	{
		var wall:PerspectiveSkewSprite = new PerspectiveSkewSprite(Paths.image('$KEY/$name'), vertical);
		wall.setPoints(bottomX, bottomY, bottomScroll, topX, topY, topScroll);
		wall.antialiasing = ClientPrefs.data.antialiasing;
		add(wall);
		scenery.push(wall);
		return wall;
	}

	override function destroy()
	{
		focus = FlxDestroyUtil.put(focus);
		noteOffset = FlxDestroyUtil.put(noteOffset);
		super.destroy();
	}
}
