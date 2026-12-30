package states.stages;

import backend.InputFormatter;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;
import objects.Note;
import objects.StrumNote;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Termination (QT, Psyched Up Edition v2.2, de Hazardous; noche del 18/12/2026): la calle de KB, en "Very Hard".
 * El mod trae su lógica dentro de QT.exe: sale de su código público (github.com/Hazardous2468/QT-mod, carpeta
 * "PSYCH ENGINE": PlayState.hx y GameOverSubstate.hx). Assets de `tools/ports/qt.py`. Lo que hace:
 *  - Calle normal, con error (glitch) y pantallazo azul ("streetBG state"); la tele de la izquierda con sus pantallas
 *    ("streetTV state"). Las versiones "404" de KB, BF y GF son el "Change Character" del chart.
 *  - Sierras de KB: aviso (KB_Alert, KB_AlertDouble: sonido, cartel y viñeta roja), la sierra se prepara
 *    (KB_AttackPrepare) y dispara (KB_AttackFire, KB_AttackFireDOUBLE). Se esquiva con la tecla de esquivar
 *    (ESPACIO): 0,222 s a salvo y 0,102 s de recarga. Si no, a los 0,09 s quita 0,265 de vida, deja a BF aturdido
 *    0,495 s (no puede pulsar y los fallos quitan el 19,5 %) y sube el "suelo" de la vida (la barra se acorta y por
 *    debajo del suelo se muere); la cuarta mata. En botplay se esquivan todas.
 *  - Pinzas de KB (KB_Pincer 0-24) que agarran y mueven las flechas, y el temblor del HUD del final; con la carta
 *    morada no salen (no se mueven las flechas).
 *  - Entrada y salida de las flechas (TerminationIntro/Outro), "Alarm Gradient", GF asustada (gfScared), los
 *    multiplicadores de vida del modo "Very Hard" (newLossMultiplier, newHealthGainMultiplier) y lo que KB quita al
 *    cantar (newDadDrainHealthValue, con los mismos tramos que el mod).
 *  - Game over: el de BF con el motivo de la muerte y, si fue la sierra, la sierra clavada en el suelo.
 */
@:access(states.PlayState)
class TerminationStage extends BaseStage
{
	static inline final IMG:String = 'qt';
	static inline final DODGE_TIME:Float = 0.222;
	static inline final DODGE_COOLDOWN:Float = 0.102;
	static inline final SAW_DAMAGE:Float = 0.265;
	static inline final FLOOR_STEP:Float = 0.51125;
	static inline final STUN_TIME:Float = 0.495;
	static inline final STUN_MISS:Float = 0.195;
	/** Solo para las pruebas (tools/run_songtest.ps1 -Extra "-nododge"): en botplay solo esquiva las sierras que matan. */
	static var noDodge:Bool = Sys.args().contains('-nododge');

	var streetBG:BGSprite;
	var streetBGerror:BGSprite;
	var streetFrontError:BGSprite;
	var tv:FlxSprite;
	var saw:FlxSprite;
	var alert:FlxSprite;
	var vignette:FlxSprite;
	var alarmLeft:FlxSprite;
	var alarmRight:FlxSprite;
	var pincers:Array<FlxSprite> = [];
	var pincerOpen:String;
	var pincerClose:String;

	/** Posición de cada flecha al empezar (0-3 KB, 4-7 BF), como hazardModChartDefaultStrumX/Y. */
	var defaultX:Array<Float> = [];
	var defaultY:Array<Float> = [];
	var purple:Bool = false;
	var hudShake:Bool = false;

	var gfScared:Bool = false;
	/** skipDance de GF puesto por gfScared (hay que quitarlo al acabar). */
	var gfHeld:Bool = false;
	var baseGain:Float = 1;
	var baseLoss:Float = 1;
	var drain:Float = 0.014625;

	var dodging:Bool = false;
	var canDodge:Bool = true;
	var sawHits:Int = 0;
	/** "maxHealth" del mod: por debajo de esto se muere (sube con cada sierra). */
	public var floor:Float = 0;
	var fullBarWidth:Int = -1;
	var barFiller:FlxSprite;
	/** 'dodge' o 'hurt' mientras BF esquiva o está aturdido: ni canta ni falla encima (como el mod). */
	var lockAnim:String = null;
	var lockFrame:Int = 0;

	/** Motivo de la muerte para el texto del game over: 'sawblade', 'hurt', 'reset' o 'health'. */
	public var cause:String = 'health';

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	override function create()
	{
		purple = backend.Cards.on('purple');
		play.skipArrowStartTween = true; // disableArrowIntro: entran con TerminationIntro

		var low:Bool = ClientPrefs.data.lowQuality;
		if (!low)
		{
			add(new BGSprite('$IMG/stage/streetError', -600, -150, 0.95, 0.95));
			streetBGerror = new BGSprite('$IMG/stage/streetBackError', -750, -145, 0.95, 0.95);
			add(streetBGerror);
		}
		streetBG = new BGSprite('$IMG/stage/streetBack', -750, -145, 0.95, 0.95);
		add(streetBG);
		var front:BGSprite = new BGSprite('$IMG/stage/streetFront', -820, 710, 0.95, 0.95);
		front.setGraphicSize(Std.int(front.width * 1.15));
		front.updateHitbox();
		add(front);
		if (!low)
		{
			streetFrontError = new BGSprite('$IMG/stage/streetFrontError', -820, 710, 0.95, 0.95);
			streetFrontError.setGraphicSize(Std.int(streetFrontError.width * 1.15));
			streetFrontError.updateHitbox();
			streetFrontError.visible = false;
			add(streetFrontError);
		}

		tv = new FlxSprite();
		tv.frames = Paths.getSparrowAtlas('$IMG/stage/tv');
		for (a in [['idle', 'TV_Idle'], ['eye', 'TV_brutality'], ['error', 'TV_Error'], ['404', 'TV_Bluescreen'],
			['instructions', 'TV_Instructions-Normal'], ['gl', 'TV_GoodLuck'], ['watch', 'TV_Watchout']])
			tv.animation.addByPrefix(a[0], a[1], 24, true);
		tv.animation.addByPrefix('alert', 'TV_Attention', 36, false);
		tv.setPosition(-62, 540);
		tv.setGraphicSize(Std.int(tv.width * 1.2));
		tv.updateHitbox();
		tv.antialiasing = ClientPrefs.data.antialiasing;
		tv.scrollFactor.set(0.9, 0.9);
		tv.animation.play('idle');
		add(tv);

		for (s in ['alert', 'alertDouble', 'attack', 'attack-double', 'sawbladeHit', 'dodge01'])
			Paths.sound('$IMG/$s');
	}

	override function createPost()
	{
		play.attackHits = 0; // las sierras (mision 'dodge')
		GameOverSubstate.characterName = 'bf-mm-dead'; // muere el BF de Mario's Madness, que es el que canta (su pedido 281); el mod, siempre con el BF normal
		GameOverSubstate.custom = new TerminationGameOver(this);

		// "Very Hard": +28,8 % de vida perdida y +5,1 % ganada (los eventos lo cambian luego)
		baseGain = play.healthGain;
		// el 1-Up (docs/specs/items.md) vuelve a la mitad de lo que le queda de barra
		play.itemRevive = function() play.health = floor + (2 - floor) / 2;
		baseLoss = play.healthLoss;
		play.healthGain = baseGain * 1.051;
		play.healthLoss = baseLoss * 1.288;
		// su Note.hx: fallar quita 0,125 (Psych 1.0 trae 0,1) y las flechas que hacen daño 0,3 (0,1 las largas)
		for (note in play.unspawnNotes)
		{
			if (note.noteType == 'Hurt Note')
			{
				note.missHealth = note.isSustainNote ? 0.1 : 0.3;
				// las flechas que hacen daño del rival no hacen cantar a KB (su opponentNoteHit: !hitCausesMiss)
				if (!note.mustPress) note.noAnimation = true;
			}
			else
			{
				note.missHealth = 0.125;
				// su goodNoteHit: "no health gain on sustain notes" (Psych 1.0 da vida con cada trozo de nota larga)
				if (note.isSustainNote) note.hitHealth = 0;
			}
		}

		earlyAlerts();

		// la sierra (camGame, delante de todo) y el aviso (camHUD, delante de las notas): salen con el primer ataque
		saw = new FlxSprite();
		saw.frames = Paths.getSparrowAtlas('$IMG/attack');
		saw.animation.addByPrefix('fire', 'kb_attack_animation_fire', 24, false);
		saw.animation.addByPrefix('prepare', 'kb_attack_animation_prepare', 24, false);
		saw.setGraphicSize(Std.int(saw.width * 1.15));
		saw.antialiasing = ClientPrefs.data.antialiasing;
		saw.setPosition(-860, 630);
		saw.visible = false;
		play.add(saw);

		alert = new FlxSprite();
		alert.frames = Paths.getSparrowAtlas('$IMG/alert');
		alert.animation.addByPrefix('alert', 'kb_attack_animation_alert-single', 24, false);
		alert.animation.addByPrefix('alertDOUBLE', 'kb_attack_animation_alert-double', 24, false);
		alert.antialiasing = ClientPrefs.data.antialiasing;
		alert.setGraphicSize(Std.int(alert.width * 1.5));
		alert.cameras = [camHUD];
		alert.setPosition(FlxG.width - 700, 205);
		alert.visible = false;
		play.add(alert);

		pincerOpen = '$IMG/pincer-open';
		pincerClose = '$IMG/pincer-close';
		Paths.image(pincerOpen);
		for (i in 0...4)
		{
			var p:FlxSprite = new FlxSprite().loadGraphic(Paths.image(pincerClose));
			p.antialiasing = ClientPrefs.data.antialiasing;
			p.scrollFactor.set();
			p.cameras = [camHUD];
			if (ClientPrefs.data.downScroll)
			{
				p.angle = 270;
				p.offset.set(192, -75);
			}
			else
			{
				p.angle = 90;
				p.offset.set(218, 240);
			}
			p.visible = false;
			pincers.push(p);
			play.add(p);
		}

		if (ClientPrefs.data.flashing)
		{
			vignette = new FlxSprite().loadGraphic(Paths.image('$IMG/alert-vignette'));
			vignette.antialiasing = ClientPrefs.data.antialiasing;
			vignette.cameras = [play.camOther];
			vignette.alpha = 0;
			play.add(vignette);
			if (!ClientPrefs.data.lowQuality)
			{
				alarmLeft = alarmSprite('left');
				alarmRight = alarmSprite('right');
			}
		}

		// las flechas empiezan escondidas (las trae TerminationIntro)
		for (strum in play.strumLineNotes)
		{
			defaultX.push(strum.x);
			defaultY.push(strum.y);
			strum.alpha = 0;
		}
	}

	function alarmSprite(side:String):FlxSprite
	{
		var s:FlxSprite = new FlxSprite().loadGraphic(Paths.image('$IMG/alarm-$side'));
		s.antialiasing = ClientPrefs.data.antialiasing;
		s.color = FlxColor.RED;
		s.alpha = 0;
		s.cameras = [play.camOther];
		play.add(s);
		return s;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (vignette != null && vignette.alpha > 0) vignette.alpha -= 1.2 * elapsed;

		var bf = play.boyfriend;
		if (!play.cpuControlled && play.startedCountdown && !play.inCutscene && !play.endingSong && !play.paused
			&& Controls.instance.justPressed('dodge') && !dodging && canDodge)
			dodge();
		if (lockAnim != null && bf.getAnimationName() == lockAnim && bf.animation.curAnim != null)
			lockFrame = bf.animation.curAnim.curFrame;
		// su RESET: "Reset button pressed." en el game over (las mismas condiciones que el RESET de PlayState)
		if (!ClientPrefs.data.noReset && Controls.instance.RESET && play.canReset && !play.inCutscene && play.startedCountdown && !play.endingSong)
			cause = 'reset';
	}

	override function updatePost(elapsed:Float)
	{
		if (hudShake && !backend.Cards.on('purple')) camHUD.angle = Math.sin((Conductor.songPosition / Conductor.crochet) * Math.PI) * 5;
		// por debajo del suelo se muere (el mod: health <= maxHealth)
		if (floor > 0 && play.health <= floor && !play.practiceMode && !play.isDead)
		{
			play.health = 0;
			if (play.health > 0) play.health = Math.max(play.health, floor + 0.2); // lo ha parado un objeto: por encima del suelo, o moriria en el fotograma siguiente
		}
	}

	override function stepHit()
	{
		if (play.gf == null) return;
		if (gfScared)
		{
			// su beatHit: con gfScared, GF no baila (si no, el baile pisa el susto cada pulso)
			play.gf.skipDance = true;
			gfHeld = true;
			// la GF de Mario's Madness no tiene susto: triste el medio segundo de antes y de despues del pantallazo azul (dentro es la 404, con el suyo)
			if (curStep % 2 == 0) play.gf.playAnim(play.gf.hasAnimation('scared') ? 'scared' : 'sad', play.gf.hasAnimation('scared'));
		}
		else if (gfHeld)
		{
			play.gf.skipDance = false;
			gfHeld = false;
		}
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'streetTV state':
				var anim:String = switch (Std.parseInt(value1))
				{
					case 1: 'alert';
					case 2: 'instructions';
					case 3: 'gl';
					case 4: 'watch';
					case 5: 'eye';
					case 6: 'error';
					case 7: '404';
					default: 'idle';
				}
				tv.animation.play(anim);
			case 'streetBG state':
				streetState(Std.parseInt(value1));
			case 'TerminationIntro':
				intro(Std.parseInt(value1), value2 == 'player');
			case 'TerminationOutro':
				var lane:Int = Std.parseInt(value1);
				var strum:StrumNote = lane > 3 ? play.playerStrums.members[lane - 4] : play.opponentStrums.members[lane];
				if (strum != null) FlxTween.tween(strum, {alpha: 0}, 1.1, {ease: FlxEase.sineInOut});
			case 'KB_Alert':
				attackAlert(value1 == '2' || value1 == 'double' ? 2 : 1);
			case 'KB_AlertDouble':
				attackAlert(2);
			case 'KB_AttackPrepare':
				attack(false);
				if (value1 != '0') attackAlert(1);
			case 'KB_AttackFire':
				var sound:String = value1.toLowerCase().trim();
				sound = (sound == '' || sound == 'single' || sound == '1') ? 'attack' : 'attack-$sound';
				attack(true, sound, value2 == '1' || value2 == 'instakill');
			case 'KB_AttackFireDOUBLE':
				if (value1 == '1') attack(false);
				else attack(true, 'attack-double', value2 == '1' || value2 == 'instakill');
			case 'KB_Pincer':
				if (!purple && !backend.Cards.on('purple')) pincerEvent(Std.parseInt(value1));
			case 'gfScared':
				gfScared = value1.toLowerCase() == 'true';
			case 'newLossMultiplier':
				play.healthLoss = baseLoss * (flValue1 != null ? flValue1 : 1);
			case 'newHealthGainMultiplier':
				play.healthGain = baseGain * (flValue1 != null ? flValue1 : 1);
			case 'newDadDrainHealthValue':
				if (value1.toLowerCase() != 'skip') drain = flValue1 != null ? flValue1 : 0;
			case 'Alarm Gradient':
				var target:Null<FlxSprite> = value1.toLowerCase() == 'left' ? alarmLeft : (value1.toLowerCase() == 'right' ? alarmRight : null);
				if (target != null)
				{
					FlxTween.cancelTweensOf(target);
					FlxTween.tween(target, {alpha: flValue2 != null ? flValue2 : 0}, 0.25, {ease: FlxEase.quartOut, onComplete: function(_)
						FlxTween.tween(target, {alpha: 0}, 0.36, {ease: FlxEase.cubeOut})});
				}
		}
	}

	/** Cat Ears: el primer aviso de cada sierra (cartel y sonido) sale medio segundo antes, sin pisar la anterior; el segundo, que marca
		el pulso, se queda en su sitio. */
	function earlyAlerts()
	{
		if (play.warnAhead() <= 0) return;
		var fired:Float = -10000;
		var warned:Bool = false;
		for (event in play.eventNotes)
			switch (event.event)
			{
				case 'KB_AttackFire' | 'KB_AttackFireDOUBLE':
					fired = event.strumTime;
					warned = false;
				case 'KB_Alert' | 'KB_AlertDouble' | 'KB_AttackPrepare':
					if (warned || (event.event == 'KB_AttackPrepare' && event.value1 == '0')) continue;
					warned = true;
					event.strumTime = Math.min(event.strumTime, Math.max(event.strumTime - play.warnAhead() * 1000, fired + 300));
			}
		play.eventNotes.sort(PlayState.sortByTime);
	}

	function streetState(state:Int)
	{
		var low:Bool = ClientPrefs.data.lowQuality;
		switch (state)
		{
			case 1: // glitch
				if (!low)
				{
					streetBGerror.visible = true;
					streetBG.visible = false;
				}
				FlxG.camera.shake(0.0078, 0.675);
			case 2: // pantallazo azul
				if (!low)
				{
					streetBG.visible = false;
					streetBGerror.visible = false;
					streetFrontError.visible = true;
				}
			case 0:
				if (!low)
				{
					streetBG.visible = true;
					streetFrontError.visible = false;
				}
		}
	}

	function intro(lane:Int, player:Bool)
	{
		FlxG.camera.shake(0.002, 1);
		camHUD.shake(0.002, 1);
		var strum:StrumNote = player ? play.playerStrums.members[lane] : play.opponentStrums.members[lane];
		if (strum == null) return;
		var target:Float = 1;
		if (!player)
		{
			if (!ClientPrefs.data.opponentStrums) target = 0;
			else if (ClientPrefs.data.middleScroll) target = 0.35;
		}
		if (purple)
		{
			FlxTween.tween(strum, {alpha: target}, 1.22, {ease: FlxEase.cubeOut});
			return;
		}
		strum.y += ClientPrefs.data.downScroll ? -25 : 25;
		// el mod usa hazardModChartDefaultStrumY[lane] (la Y es la misma en las ocho)
		FlxTween.tween(strum, {y: defaultY[lane], alpha: target}, 1.22, {ease: FlxEase.cubeOut});
	}

	// ------------------------------------------------------------------ sierras
	function attackAlert(type:Int)
	{
		FlxG.sound.play(Paths.sound(type == 2 ? '$IMG/alertDouble' : '$IMG/alert'), 1);
		if (vignette != null) vignette.alpha = type == 2 ? 0.55 : 0.49;
		alert.visible = true;
		alert.animation.play(type == 2 ? 'alertDOUBLE' : 'alert', true);
		if (type == 2) alert.offset.set(70, 5);
		else alert.offset.set(0, 0);
	}

	function attack(fire:Bool, sound:String = 'attack', instaKill:Bool = false)
	{
		saw.visible = true;
		if (!fire)
		{
			// prepara la sierra (y deja esquivar otra vez: la doble)
			canDodge = true;
			saw.animation.play('prepare', true);
			saw.offset.set(-333, 0);
			return;
		}
		FlxG.sound.play(Paths.sound('$IMG/$sound'), 0.765);
		saw.animation.play('fire', true);
		saw.offset.set(1600, 0);
		FlxG.camera.shake(0.001675, 0.6);
		camHUD.shake(0.001675, 0.2);
		if (play.autoMechanics && (!noDodge || instaKill)) dodge();
		else saveMe(); // carta o bloque cafe
		new FlxTimer().start(0.09, function(_)
		{
			saveMe(); // quien esquivo un poco pronto puede haber vuelto ya
			if (!dodging) sawHit(instaKill);
		});
	}

	/** Si no se ha esquivado, lo hacen solos la carta o el bloque cafe. */
	function saveMe()
	{
		if (!dodging && play.autoDodge()) dodge();
	}

	function sawHit(instaKill:Bool)
	{
		if (play.isDead) return;
		sawHits++;
		play.attackHits++;
		var bf = play.boyfriend;
		if (instaKill || sawHits > 3)
		{
			cause = 'sawblade';
			play.health -= 404;
			if (play.health > floor) sawHits--; // Real Like: esa sierra no ha dado
			return;
		}
		play.health -= SAW_DAMAGE;
		if (play.health >= floor + FLOOR_STEP)
		{
			floor += FLOOR_STEP;
			play.lifeFloor = floor;
			shrinkBar();
		}
		if (play.health < floor)
		{
			cause = 'sawblade';
			play.health -= 404;
		}
		else FlxG.sound.play(Paths.sound('$IMG/sawbladeHit'), 1);
		bf.stunned = true;
		bf.playAnim('hurt', true);
		lockAnim = 'hurt';
		lockFrame = 0;
		new FlxTimer().start(STUN_TIME, function(_)
		{
			bf.stunned = false;
			if (lockAnim == 'hurt' && !dodging) lockAnim = null;
		});
	}

	/** El mod hace otra barra más corta (de min. el suelo): misma esquina izquierda, (entera) - (actual) * suelo / 2. */
	function shrinkBar()
	{
		var bar = play.healthBar;
		if (fullBarWidth < 0) fullBarWidth = bar.barWidth;
		bar.barWidth = Std.int(fullBarWidth - Std.int(bar.barWidth * (floor / 2)));
		bar.setBounds(floor, 2);
		if (barFiller == null)
		{
			// lo que queda a la derecha es el fondo negro de la barra
			barFiller = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
			barFiller.cameras = [camHUD];
			barFiller.scrollFactor.set();
			play.uiGroup.insert(play.uiGroup.members.indexOf(bar), barFiller);
		}
		barFiller.scale.set(fullBarWidth - bar.barWidth, bar.barHeight);
		barFiller.updateHitbox();
		barFiller.setPosition(bar.bg.x + bar.barOffset.x + bar.barWidth, bar.bg.y + bar.barOffset.y);
		barFiller.alpha = bar.alpha;
		barFiller.visible = bar.visible;
	}

	var dodgeTimer:FlxTimer;

	function dodge()
	{
		var bf = play.boyfriend;
		dodging = true;
		canDodge = false;
		bf.playAnim('dodge');
		bf.specialAnim = true; // que no baile encima
		lockAnim = 'dodge';
		lockFrame = 0;
		FlxG.sound.play(Paths.sound('$IMG/dodge01'));
		if (dodgeTimer != null) dodgeTimer.cancel(); // dos sierras seguidas (carta, bloque o botplay): que el final de la primera esquiva no corte la segunda
		var longer:Float = DODGE_TIME * (play.spaceMargin() - 1); // Cat Ears: se esquiva mas rato, y se puede volver a pulsar igual de pronto
		dodgeTimer = new FlxTimer().start(DODGE_TIME + longer, function(_)
		{
			dodging = false;
			if (lockAnim == 'dodge') lockAnim = bf.stunned ? 'hurt' : null;
			bf.specialAnim = false;
			bf.dance();
			new FlxTimer().start(Math.max(0.01, DODGE_COOLDOWN - longer), function(_) canDodge = true);
		});
	}

	/** Mientras esquiva o está aturdido, BF ni canta ni pone cara de fallo (el mod no las pone). */
	function keepLockedAnim()
	{
		var bf = play.boyfriend;
		if (lockAnim != null && bf.getAnimationName() != lockAnim && bf.hasAnimation(lockAnim))
			bf.playAnim(lockAnim, true, false, lockFrame);
	}

	override function goodNoteHit(note:Note)
	{
		if (!note.noAnimation) keepLockedAnim();
	}

	override function noteMiss(note:Note)
	{
		var bf = play.boyfriend;
		if (play.ignoredLong(note)) return; // no es un fallo: no hay vida que devolver
		// aturdido, los fallos quitan el 19,5 % (Psych ya ha quitado lo entero)
		if (bf.stunned && !play.missSpared) play.health += note.missHealth * play.healthLoss * (1 - STUN_MISS);
		if (note.noteType == 'Hurt Note')
		{
			cause = 'hurt';
			if (lockAnim == null && bf.hasAnimation('hurt'))
			{
				bf.playAnim('hurt', true);
				bf.specialAnim = true;
			}
		}
		else cause = 'health';
		keepLockedAnim();
	}

	override function noteMissPress(direction:Int)
	{
		cause = 'health';
		keepLockedAnim();
	}

	override function opponentNoteHit(note:Note)
	{
		// KB echa las flechas hacia atrás un poco al cantar ("to show his power"), y las trae en 0,125 s
		if (!note.isSustainNote && !note.noAnimation && !note.ignoreNote && !note.hitCausesMiss && StringTools.startsWith(play.dad.curCharacter, 'qt-kb') && defaultY.length > note.noteData)
		{
			var kbStrum:StrumNote = play.opponentStrums.members[note.noteData];
			if (kbStrum != null)
			{
				kbStrum.y = defaultY[note.noteData] + (ClientPrefs.data.downScroll ? 22 : -22);
				FlxTween.tween(kbStrum, {y: defaultY[note.noteData]}, 0.125, {ease: FlxEase.cubeOut});
			}
		}
		// lo que KB quita al cantar (el mod: no en las largas sin dadDrainHealthSustain, y menos si vas mal)
		if (drain <= 0 || note.ignoreNote || note.hitCausesMiss || note.isSustainNote) return;
		var h:Float = play.health;
		if (h - drain - 0.1 <= floor) return; // nunca te mata
		var div:Float = switch (sawHits)
		{
			case 0: h < 1.35 ? (h < 0.8 ? 3 : 1.75) : 1;
			case 1: h < 1.5 ? (h < 1 ? 3 : 1.77) : 1.1;
			case 2: h < 1.8125 ? (h < 1.45 ? 3.1 : 2) : 1.2;
			case 3: h < 1.82 ? 3.3 : 2.4;
			default: 3.15;
		}
		play.health -= drain / div;
	}

	// ------------------------------------------------------------------ pinzas
	function strum(i:Int):StrumNote
		return play.strumLineNotes.members[i];

	/** KBPINCER_PREPARE: 1-4 = flechas de BF (pinzas 1-4), 5 = la primera de KB (pinza 1), 6 = la última de KB (pinza 2). */
	function pincerPrepare(lane:Int, goAway:Bool)
	{
		var p:FlxSprite = pincers[lane == 5 ? 0 : (lane == 6 ? 1 : lane - 1)];
		var s:StrumNote = strum(lane == 5 ? 0 : (lane == 6 ? 3 : lane + 3));
		if (p == null || s == null) return;
		p.loadGraphic(Paths.image(pincerOpen));
		var away:Float = ClientPrefs.data.downScroll ? 500 : -500;
		FlxTween.cancelTweensOf(p, ['y']);
		if (!goAway)
		{
			p.setPosition(s.x, s.y + away);
			p.visible = true;
			FlxTween.tween(p, {y: s.y}, 0.3, {ease: FlxEase.elasticOut});
		}
		else
			FlxTween.tween(p, {y: s.y + away}, 0.4, {ease: FlxEase.backIn, onComplete: function(_) p.visible = false});
	}

	function pincerGrab(lane:Int)
	{
		var p:FlxSprite = pincers[lane == 5 ? 0 : lane - 1];
		if (p != null) p.loadGraphic(Paths.image(pincerClose));
	}

	/** Mueve la flecha `lane` de BF (0-3) y su pinza a la vez, como el mod. */
	function grabMove(lane:Int, x:Null<Float>, y:Null<Float>, time:Float, ease:EaseFunction)
	{
		var props:Dynamic = {};
		if (x != null) props.x = x;
		if (y != null) props.y = y;
		FlxTween.tween(play.playerStrums.members[lane], props, time, {ease: ease});
		var p:FlxSprite = pincers[lane];
		var pp:Dynamic = {};
		if (x != null) pp.x = x;
		if (y != null) pp.y = y;
		FlxTween.tween(p, pp, time, {ease: ease});
	}

	function pincerEvent(id:Int)
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var d:Float = down ? -1 : 1; // hacia el centro de la pantalla
		var X = defaultX;
		var Y = defaultY;
		switch (id)
		{
			case 0:
				pincerPrepare(3, false);
			case 1:
				pincerGrab(3);
				grabMove(2, null, Y[6] + 70 * d, 0.25, FlxEase.quadOut);
			case 2:
				pincerPrepare(3, true);
			case 3:
				pincerPrepare(3, false);
				pincerPrepare(1, false);
			case 4:
				pincerGrab(1);
				pincerGrab(3);
				grabMove(2, null, Y[6], 0.3, FlxEase.quadOut);
				grabMove(0, X[4] - 25, Y[4] + 62 * d, 0.25, FlxEase.quadOut);
			case 5:
				pincerPrepare(3, true);
				pincerPrepare(1, true);
			case 6:
				pincerPrepare(1, false);
				pincerPrepare(2, false);
				pincerPrepare(4, false);
			case 7:
				pincerGrab(1);
				pincerGrab(2);
				pincerGrab(4);
				grabMove(0, X[4], Y[4], 0.3, FlxEase.quadOut);
				grabMove(3, X[7] + 50, Y[7] + 40 * d, 0.25, FlxEase.quadOut);
				grabMove(1, X[5] + 11, Y[5] + 70 * d, 0.25, FlxEase.quadOut);
			case 8:
				pincerPrepare(4, true);
				pincerPrepare(2, true);
				pincerPrepare(1, true);
			case 9:
				for (lane in 1...5) pincerPrepare(lane, false);
			case 10:
				for (lane in 1...5) pincerGrab(lane);
				grabMove(0, X[4] - 16, Y[4] + 32 * d, 0.25, FlxEase.quadOut);
				grabMove(1, X[5], Y[5] - 11 * d, 0.25, FlxEase.quadOut);
				grabMove(3, X[7] + 16, Y[7] + 32 * d, 0.25, FlxEase.quadOut);
				grabMove(2, X[6], Y[6] - 11 * d, 0.25, FlxEase.quadOut);
				FlxTween.tween(play.playerStrums.members[3], {angle: 40 * d}, 0.25, {ease: FlxEase.linear});
				FlxTween.tween(play.playerStrums.members[0], {angle: -40 * d}, 0.25, {ease: FlxEase.linear});
			case 11:
				for (lane in 1...5) pincerPrepare(lane, true);
			case 12:
				pincerPrepare(4, false);
				pincerPrepare(1, false);
			case 13:
				pincerGrab(1);
				pincerGrab(4);
				grabMove(0, X[4], Y[4] + 75, 0.75, FlxEase.quadInOut);
				grabMove(3, X[7], Y[7] - 75, 0.75, FlxEase.quadInOut);
			case 14:
				grabMove(0, X[7], null, 0.9, FlxEase.quadInOut);
				grabMove(3, X[4], null, 0.9, FlxEase.quadInOut);
			case 15:
				grabMove(0, X[7], Y[7], 0.75, FlxEase.quadInOut);
				grabMove(3, X[4], Y[4], 0.75, FlxEase.quadInOut);
				FlxTween.tween(play.playerStrums.members[3], {angle: 0}, 0.725, {ease: FlxEase.quadOut});
				FlxTween.tween(play.playerStrums.members[0], {angle: 0}, 0.725, {ease: FlxEase.quadOut});
			case 16:
				pincerPrepare(4, true);
				pincerPrepare(1, true);
				pincerPrepare(3, false);
				pincerPrepare(2, false);
			case 17:
				pincerGrab(2);
				pincerGrab(3);
				grabMove(2, X[6], Y[6] + 75, 0.75, FlxEase.quadInOut);
				grabMove(1, X[5], Y[5] - 75, 0.75, FlxEase.quadInOut);
			case 18:
				grabMove(2, X[5], null, 0.9, FlxEase.quadInOut);
				grabMove(1, X[6], null, 0.9, FlxEase.quadInOut);
			case 19:
				grabMove(2, X[5], Y[5], 0.75, FlxEase.quadInOut);
				grabMove(1, X[6], Y[6], 0.75, FlxEase.quadInOut);
			case 20:
				pincerPrepare(3, true);
				pincerPrepare(2, true);
			case 21:
				for (i in 0...4)
					FlxTween.tween(play.playerStrums.members[i], {angle: 0, x: X[i + 4], y: Y[i + 4]}, 1.375, {ease: FlxEase.quadInOut});
			case 22: // prepara el temblor
				pincerPrepare(5, false);
				pincerPrepare(ClientPrefs.data.middleScroll ? 6 : 4, false);
			case 23: // el HUD tiembla
				pincerGrab(1);
				pincerGrab(ClientPrefs.data.middleScroll ? 2 : 4);
				hudShake = true;
			case 24:
				pincerPrepare(5, true);
				pincerPrepare(ClientPrefs.data.middleScroll ? 6 : 4, true);
				hudShake = false;
				camHUD.angle = 0;
		}
	}
}

/**
 * Game over de Termination (el GameOverSubstate del mod): BF muere como siempre y, al empezar el bucle, la cámara se
 * aleja (zoom 0,86) para leer el motivo; si fue la sierra, la sierra clavada a la izquierda (sawkillanimation2).
 */
@:access(states.PlayState)
class TerminationGameOver extends GameOverCustom
{
	/** El atlas de la sierra va reducido a 0,86 (tools/ports/qt.py): se dibuja a 1/0,86 para que mida lo mismo. */
	static inline final SAWKILL_FACTOR:Float = 0.86;

	var stage:TerminationStage;
	var sawKill:FlxSprite;
	var looped:Bool = false;

	public function new(stage:TerminationStage)
	{
		super();
		this.stage = stage;
		skullSounds = true;
	}

	override function create()
	{
		autoLoop = false;
		var bf = sub.boyfriend;
		if (stage.cause == 'sawblade')
		{
			sawKill = new FlxSprite();
			sawKill.frames = Paths.getSparrowAtlas('qt/sawkill');
			sawKill.animation.addByPrefix('normal', 'kb_attack_animation_kill_idle', 24, true);
			sawKill.animation.addByPrefix('animate', 'kb_attack_animation_kill_moving', 24, true);
			sawKill.animation.play('normal');
			sawKill.scale.set(1 / SAWKILL_FACTOR, 1 / SAWKILL_FACTOR);
			sawKill.updateHitbox();
			// el mod: (x - 1175, y + 500) desde la posición de BF sin su "position" del JSON
			sawKill.setPosition(bf.x - bf.positionArray[0] - 1175, bf.y - bf.positionArray[1] + 500);
			sawKill.antialiasing = ClientPrefs.data.antialiasing;
			sub.add(sawKill);
		}
	}

	override function update(elapsed:Float)
	{
		var bf = sub.boyfriend;
		if (looped || sub.isEnding || bf.getAnimationName() != 'firstDeath' || !bf.isAnimationFinished()) return;
		looped = true;
		sub.startDeathLoop();
		if (sawKill != null) sawKill.animation.play('animate');
		FlxTween.tween(FlxG.camera, {zoom: 0.86}, 2.2, {ease: FlxEase.quadInOut}); // para leer el texto
		var text:FlxText;
		// en el mod iba encima de la cabeza de BF. Con la calavera de Mario's Madness ahi estan el cuchillo y el "Retry?": va encima de ellos y centrado
		var textX:Float = bf.x - bf.positionArray[0] + 303, textY:Float = bf.y - bf.positionArray[1] + 74;
		if (stage.cause == 'sawblade')
		{
			var keys = ClientPrefs.keyBinds.get('dodge');
			var key:String = InputFormatter.getKeyName(keys[0]);
			if (key == '---' && keys.length > 1) key = InputFormatter.getKeyName(keys[1]);
			text = new FlxText(textX, textY, 0, 'Died due to missing a sawblade. (Press $key to dodge!)', 28);
			text.setFormat(Paths.font('vcr.ttf'), 28, FlxColor.WHITE, CENTER);
		}
		else
		{
			var reason:String = switch (stage.cause)
			{
				case 'hurt': 'Died to a hurt note. (Health)';
				case 'reset': 'Reset button pressed.';
				default: 'Died to missing a note. (Health)';
			}
			text = new FlxText(textX, textY, 0, reason, 32);
			text.setFormat(Paths.font('vcr.ttf'), 32, FlxColor.WHITE, CENTER);
		}
		text.x -= text.width / 2;
		text.alpha = 0;
		sub.add(text);
		FlxTween.tween(text, {alpha: 1}, 1, {ease: FlxEase.sineOut});
	}
}
