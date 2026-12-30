package states.stages;

import flixel.FlxCamera;
import flixel.addons.display.FlxBackdrop;
import flixel.sound.FlxSound;
import flixel.util.FlxAxes;
import openfl.display.BlendMode;
import openfl.filters.ShaderFilter;
import objects.Note;
import states.stages.objects.SpaceNotes;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * VS VAMP (V-Slice 0.8, de st4rcannon): Vamp, Violent y Vivacious (tools/ports/vamp.py, 18/12/2026).
 * Lo comun de V-Slice (props, camara, eventos, capas "overlay"/"hue") lo hace VSliceStage; aqui, lo de los scripts
 * del mod:
 *  - stages/vampireCastle(Evil).hxc: filtro AdjustColor en la camara y otro en los personajes, nubes y polvo
 *    (FlxBackdrop) y murcielagos que cruzan cada 15-30 s.
 *  - modules/MiddleNote.hxc (Violent y Vivacious): las "SpaceBarNote" son notas de una tecla aparte (la de esquivar,
 *    ESPACIO) en un receptor en medio de las flechas. Fallar una salpica sangre en el HUD; tres seguidas (antes de
 *    que se seque la sangre, 5 s) quitan vida poco a poco. Pulsar sin nota tambien cuenta como fallo, sin sangre.
 *  - notekinds/vampHeyNote: la nota hace a Vamp decir "hey".
 *  - modules/VampGameoverVoicelines.hxc: en el game over Vamp dice una frase y no se puede reintentar hasta que acaba.
 *  - modules/VampDeathAnims.hxc: muerte "combust" en Violent y Vivacious (personaje de game over propio en el chart).
 * Nuestro (21/12/2026, lo pidio el usuario: «que las canciones de VS VAMP tengan health drain»): cada nota de Vamp chupa
 * vida (DRAIN_PER_NOTE), sin bajar de DRAIN_FLOOR: el drenaje solo no mata. El mod no lo tenia.
 */
@:access(states.PlayState)
class VampStage extends VSliceStage
{
	var evil:Bool;

	// ---- murcielagos y fondos (scripts de los escenarios)
	static inline var MIN_BATS:Int = 5;
	static inline var MAX_BATS:Int = 15;
	var bats:Array<FlxSprite>;
	var batTimer:FlxTimer;

	// ---- notas de espacio (MiddleNote)
	static inline var X_SHIFT:Float = 52;
	static inline var HIT_WINDOW:Float = 160;
	var spaceTimes:Array<Float>;
	var spaceSprites:Array<FlxSprite>;
	var spaceDone:Array<Bool>;
	var nextSpace:Int;
	var spaceReady:Bool;
	var spaceStrum:FlxSprite;
	var spaceCenter:FlxPoint;
	var botRelease:Float;
	var splashes:Array<FlxSprite>;
	var curSplash:Int;
	var bloodCam:FlxCamera;
	var bloods:Array<FlxSprite>;
	var bloodFlash:FlxSprite;
	var bloodPhase:Int;
	var drain:Float;
	var drainTween:FlxTween;
	var scoreNote:Note;
	var spaceMissTest:Bool;
	var fourKeys:Bool;
	/** Cat Ears: la ultima nota de ESPACIO que ya ha avisado. */
	var earsAt:Int;

	override function create()
	{
		super.create();
		evil = PlayState.curStage == 'vamp-castle-evil';
		bats = [];
		spaceTimes = [];
		spaceSprites = [];
		spaceDone = [];
		splashes = [];
		bloods = [];
		nextSpace = 0;
		spaceReady = false;
		botRelease = 0;
		curSplash = 0;
		bloodPhase = 0;
		drain = 0;
		spaceMissTest = Sys.args().contains('-spacemiss');
		earsAt = -1;

		if (!evil)
		{
			var clouds = new FlxBackdrop(Paths.image('vamp/vampClouds'), FlxAxes.X);
			clouds.setPosition(0, -300);
			clouds.scrollFactor.set(0.15, 0.15);
			clouds.alpha = 0.15;
			clouds.blend = BlendMode.ADD;
			clouds.velocity.x = 33;
			addZ(clouds, 32);
		}
		var dust = new FlxBackdrop(Paths.image('vamp/vampDust'), FlxAxes.X, -600);
		dust.setPosition(0, evil ? -450 : -300);
		if (evil) dust.scale.set(2, 1.5);
		dust.scrollFactor.set(1.1, 1.1);
		dust.alpha = evil ? 0.45 : 0.25;
		dust.blend = BlendMode.SCREEN;
		dust.velocity.x = evil ? 2500 : 200;
		addZ(dust, 350);

		for (i in 0...MAX_BATS)
		{
			var bat = new FlxSprite(200, 200);
			bat.frames = Paths.getSparrowAtlas('vamp/vampBat');
			bat.animation.addByPrefix('idle', 'bat', 24, true);
			bat.animation.play('idle', true);
			bat.antialiasing = ClientPrefs.data.antialiasing;
			bat.scrollFactor.set(0.3, 0.3);
			bat.velocity.x = -200;
			// el aleteo sube y baja el murcielago (offset por fotograma, como el mod)
			bat.animation.callback = function(name:String, number:Int, index:Int)
			{
				bat.offset.y = switch (number)
				{
					case 0 | 1: 10 + number;
					case 2 | 3: 5 + (number % 2);
					case 4 | 5: -5 + (number % 2);
					default: number % 2;
				}
			}
			bat.visible = false;
			bats.push(bat);
			addZ(bat, 37);
		}
		Paths.sound('vamp/vampBats');
		runBatTimer();
		spawnBats(evil);

		GameOverSubstate.custom = new VampGameOver(songName);
	}

	function addZ(spr:FlxSprite, z:Float)
	{
		add(spr);
		propZ.set(spr, z);
	}

	override function createPost()
	{
		super.createPost();
		var shaders:Bool = ClientPrefs.data.shaders;
		if (shaders)
		{
			// AdjustColor de la camara (vampireCastle: 0, 3, 14, 5; Evil: -5, 0, 22, 10), detras de las capas de mezcla
			var cam = adjustShader(evil ? -5 : 0, evil ? 0 : 3, evil ? 22 : 14, evil ? 10 : 5);
			if (cam != null)
			{
				var filters:Array<openfl.filters.BitmapFilter> = camGame.filters != null ? camGame.filters : [];
				filters.push(new ShaderFilter(cam));
				camGame.filters = filters;
			}
			// y el de los personajes (vampireCastle: 3, 6, 0, -40; Evil: -2, 4, 0, -40)
			var chars = adjustShader(evil ? -2 : 3, evil ? 4 : 6, 0, -40);
			if (chars != null) for (c in [boyfriend, gf, dad]) if (c != null) c.shader = chars;
		}
		for (ev in play.eventNotes) if (ev.event == 'VS SpaceBarNote') spaceTimes.push(ev.strumTime);
		spaceTimes.sort((a, b) -> a < b ? -1 : (a > b ? 1 : 0));
		if (spaceTimes.length > 0) initSpace();
	}

	function adjustShader(brightness:Float, hue:Float, contrast:Float, saturation:Float)
	{
		var sh = play.createRuntimeShader('woc-adjustColor');
		if (sh == null) return null;
		sh.setFloat('brightness', brightness);
		sh.setFloat('hue', hue);
		sh.setFloat('contrast', contrast);
		sh.setFloat('saturation', saturation);
		return sh;
	}

	// ------------------------------------------------------------------ murcielagos
	function runBatTimer()
	{
		batTimer = new FlxTimer().start(FlxG.random.float(15, 30), function(_)
		{
			runBatTimer();
			spawnBats(true);
		});
	}

	/** Una bandada (5-15) desde la derecha. El mod suena vampBats una vez por bandada (0,25), en los dos escenarios
	 *  (spawnBatBatch: el playOnce esta fuera del for). En el castillo solo en las del temporizador; en el Evil tambien
	 *  en la primera, al crear el escenario. */
	function spawnBats(sound:Bool)
	{
		var amount:Int = FlxG.random.int(MIN_BATS, MAX_BATS);
		var off:Int = MAX_BATS * 10;
		for (i in 0...amount)
		{
			var bat = bats[i];
			var scroll:Float = FlxG.random.float(0.2, 0.4);
			var scale:Float = FlxG.random.float(0.75, 1.5) - 0.5;
			bat.x = 2000 + FlxG.random.int(-off, off) * 2;
			bat.y = 150 + FlxG.random.int(-off, off) * 2;
			bat.velocity.x = -FlxG.random.float(666, 777);
			bat.velocity.y = FlxG.random.float(-20, 20);
			bat.angle = -bat.velocity.y / 4;
			bat.scale.set(scale, scale);
			bat.scrollFactor.set(scroll, scroll);
			bat.animation.curAnim.curFrame = FlxG.random.int(0, 7);
			bat.visible = true;
		}
		if (sound) FlxG.sound.play(Paths.sound('vamp/vampBats'), 0.25);
	}

	// ------------------------------------------------------------------ notas de espacio
	function initSpace()
	{
		spaceReady = true;
		fourKeys = backend.FourKeys.on; // las de ESPACIO son flechas del chart (Heart Locket): aqui, la sangre y los gestos de BF
		if (fourKeys)
		{
			spaceTimes = [];
			play.centerHit = cheer;
			play.centerMiss = bleed;
		}
		else
		{
			play.spaceMisses = 0; // estrella 'space' del mapa
			play.sawMechanic('5k');
		}
		Paths.sound('vamp/bloodNote');
		// el receptor en medio de las flechas del jugador, que se separan 52 px a cada lado
		var strums = play.playerStrums.members;
		var centerX:Float = (strums[0].x + strums[3].x + strums[3].width) / 2;
		var strumY:Float = ClientPrefs.data.downScroll ? (FlxG.height - 150) : 50;
		if (!fourKeys) for (i in 0...4) strums[i].x += i < 2 ? -X_SHIFT : X_SHIFT;
		// V-Slice: 22 px mas abajo que el centro de las flechas (y 4 a la izquierda)
		spaceCenter = FlxPoint.get(centerX - 4, strumY + strums[0].height / 2 + 22);

		spaceStrum = new FlxSprite();
		spaceStrum.frames = Paths.getSparrowAtlas('vamp/game/space-note/strum');
		spaceStrum.animation.addByPrefix('static', 'strum', 24, false);
		spaceStrum.animation.addByPrefix('confirm', 'confirm', 24, false);
		spaceStrum.animation.addByPrefix('press', 'press', 24, false);
		spaceStrum.animation.play('static');
		spaceStrum.scale.set(0.7, 0.7);
		spaceStrum.updateHitbox();
		spaceStrum.antialiasing = ClientPrefs.data.antialiasing;
		spaceStrum.cameras = [camHUD];
		placeStrum();
		spaceStrum.y -= 10;
		spaceStrum.alpha = 0;
		FlxTween.tween(spaceStrum, {y: spaceStrum.y + 10, alpha: 1}, 1, {ease: FlxEase.circOut, startDelay: 0.9});
		add(spaceStrum);
		spaceStrum.visible = !fourKeys;
		game.mirrored.push(spaceStrum); // con Curse of the Wicked, en espejo con las flechas

		var graphic = Paths.image('vamp/game/space-note/note');
		for (t in spaceTimes)
		{
			var note = new FlxSprite().loadGraphic(graphic);
			note.scale.set(0.7, 0.7);
			note.updateHitbox();
			note.antialiasing = ClientPrefs.data.antialiasing;
			note.cameras = [camHUD];
			note.visible = false;
			note.x = spaceCenter.x - note.width / 2;
			spaceSprites.push(note);
			spaceDone.push(false);
			add(note);
			game.mirrored.push(note);
		}
		for (i in 0...5)
		{
			var splash = new FlxSprite();
			splash.frames = Paths.getSparrowAtlas('vamp/game/space-note/splash');
			splash.animation.addByPrefix('idle', 'splash', 24, false);
			splash.scale.set(0.8, 0.8);
			splash.updateHitbox();
			splash.antialiasing = ClientPrefs.data.antialiasing;
			splash.cameras = [camHUD];
			splash.visible = false;
			splash.animation.finishCallback = function(_) splash.visible = false;
			splashes.push(splash);
			add(splash);
			game.mirrored.push(splash);
		}

		// sangre en una camara propia encima del HUD (las salpicaduras en modo SCREEN)
		bloodCam = new FlxCamera();
		bloodCam.bgColor = FlxColor.TRANSPARENT;
		insertCamera(bloodCam, camHUD);
		for (i in 0...4)
		{
			var blood = new FlxSprite().loadGraphic(Paths.image('vamp/game/uiSplatter' + (i + 1)));
			blood.scale.set(0.4, 0.4);
			blood.updateHitbox();
			blood.antialiasing = ClientPrefs.data.antialiasing;
			switch (i)
			{
				case 0: blood.setPosition(FlxG.width - blood.width + 5, -20);
				case 1:
					blood.screenCenter();
					blood.x += 300;
				case 2: blood.setPosition(FlxG.width - blood.width, FlxG.height - blood.height + 50);
				case 3: blood.setPosition(FlxG.width - blood.width - 350, FlxG.height - blood.height + 50);
			}
			blood.blend = BlendMode.SCREEN;
			blood.visible = false;
			blood.cameras = [bloodCam];
			bloods.push(blood);
			add(blood);
		}
		// el destello: el mod le pone blend overlay, pero su camara es una FlxCamera normal y se pinta normal
		bloodFlash = new FlxSprite().makeGraphic(1, 1, 0xFFB20000);
		bloodFlash.setGraphicSize(FlxG.width * 2, FlxG.height);
		bloodFlash.updateHitbox();
		bloodFlash.setPosition(0, 0);
		bloodFlash.alpha = 0;
		bloodFlash.cameras = [bloodCam];
		add(bloodFlash);

		// para el popup y la precision de Psych
		scoreNote = new Note(0, 0, null, false, true);
		scoreNote.noteSplashData.disabled = true;
	}

	function placeStrum()
	{
		spaceStrum.updateHitbox();
		spaceStrum.setPosition(spaceCenter.x - spaceStrum.width / 2, spaceCenter.y - spaceStrum.height / 2);
	}

	function strumAnim(name:String)
	{
		// como MiddleNote.hxc del mod (V-Slice): updateHitbox en cada fotograma, anclado arriba a la izquierda donde esta la flecha
		// quieta; el desplazamiento de cada animacion (frameX/frameY de strum.xml: confirm 37,30; press -3,-2) lo pone el propio
		// atlas. Con centerOffsets (antes) se re-centraba el lienzo de 224 px y el confirm salia ~27 px a la izquierda (21/12/2026)
		spaceStrum.animation.play(name, true);
		spaceStrum.updateHitbox();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (!spaceReady || play.paused || play.endingSong) return;

		if (bloodCam != null) bloodCam.zoom = 1 + (camHUD.zoom - 1) * 1.5;
		bloods[0].visible = bloods[1].visible = bloodPhase > 0;
		bloods[2].visible = bloodPhase > 1;
		bloods[3].visible = bloodPhase > 2;
		if (drain > 0) play.health -= drain / 100 * elapsed;

		var pos:Float = Conductor.songPosition;
		var speed:Float = 0.45 * play.songSpeed * (ClientPrefs.data.downScroll ? -1 : 1);
		// -spacemiss (pruebas): el bot no toca las notas de espacio y cuenta lo pulsado con -press
		var bot:Bool = play.autoMechanics && !spaceMissTest;
		var window:Float = HIT_WINDOW * play.spaceMargin(); // Cat Ears: mas margen
		var pressed:Bool = !bot && play.startedCountdown && Controls.instance.justPressed('dodge') && !play.lockAte; // el bloqueo de la cafe se lo come
		var released:Bool = !bot && Controls.instance.justReleased('dodge');
		var hit:Int = -1;
		for (i in nextSpace...spaceSprites.length)
		{
			if (spaceDone[i]) continue;
			var t:Float = spaceTimes[i];
			// Cat Ears: el aviso es la propia nota que baja, asi que suena uno medio segundo antes (solo en la primera de cada tanda)
			if (i > earsAt && pos >= t - play.warnAhead() * 1000)
			{
				earsAt = i;
				if (pos < t && (i == 0 || t - spaceTimes[i - 1] > SpaceNotes.EARS_GAP)) play.earsCue();
			}
			var note = spaceSprites[i];
			note.y = spaceCenter.y + (t - pos) * speed - note.height / 2;
			if (note.y > FlxG.height + 50 || note.y < -note.height - 50)
			{
				note.visible = false;
				if (t > pos) break; // las siguientes, aun mas lejos
			}
			else note.visible = true;
			if (bot && pos >= t)
				hit = i;
			else if (!bot && pos >= t && backend.Cards.on('brown') && play.autoDodge())
				hit = i; // carta cafe (21/12/2026): la nota de ESPACIO se toca sola, y vale para la estrella 'space' (el, 27/12/2026)
			else if (pos - t > window && pos - t < window + 1000 && !bot && play.autoDodge()) hit = i; // el bloque y el Task Manager, solo si ya se iba a fallar
			else if (pos - t > window)
			{
				spaceDone[i] = true;
				note.visible = false;
				spaceMiss(false);
			}
			else if (pressed && hit < 0 && Math.abs(pos - t) <= window)
				hit = i;
			if (hit >= 0) break;
		}
		while (nextSpace < spaceDone.length && spaceDone[nextSpace]) nextSpace++;

		if (hit >= 0)
		{
			spaceHit(hit);
			strumAnim('confirm');
			if (bot) botRelease = 0.15;
		}
		else if (pressed)
		{
			strumAnim('press');
			spaceMiss(true);
		}
		if (released) strumAnim('static');
		if (botRelease > 0)
		{
			botRelease -= elapsed;
			if (botRelease <= 0) strumAnim('static');
		}
	}

	function spaceHit(i:Int)
	{
		spaceDone[i] = true;
		spaceSprites[i].visible = false;
		play.combo++;
		if (play.combo > 9999) play.combo = 9999;
		var late:Bool = Conductor.songPosition - spaceTimes[i] > HIT_WINDOW * play.spaceMargin(); // la ha salvado un bloque o el Task Manager
		scoreNote.strumTime = late ? Conductor.songPosition : spaceTimes[i];
		play.popUpScore(scoreNote);
		play.stageNoteHit(scoreNote);
		// vida de V-Slice (sobre 2): sick +3 %, good +1,5 %, bad 0, shit -2 %
		switch (scoreNote.rating)
		{
			case 'sick':
				play.health += 0.03 * play.healthGain * play.noteHeal(scoreNote);
				spawnSplash();
			case 'good': play.health += 0.015 * play.healthGain * play.noteHeal(scoreNote);
			case 'shit': play.health -= 0.02;
			default:
		}
		cheer();
	}

	/** BF: "hey", "hey" o "cheer" al azar (si no la tiene, nada, como en V-Slice). */
	function cheer()
	{
		var anim:String = ['hey', 'hey', 'cheer'][FlxG.random.int(0, 2)];
		// nuestro BF de Psych no trae "cheer" (el de V-Slice si): en su lugar, su "hey". El del coche no trae "hey" (ni el
		// de V-Slice, por eso el mod le anade un "cheer"), asi que ahi solo sale el "cheer"
		if (boyfriend != null && anim == 'cheer' && !boyfriend.hasAnimation('cheer')) anim = 'hey';
		if (boyfriend != null && boyfriend.hasAnimation(anim))
		{
			boyfriend.playAnim(anim, true);
			boyfriend.specialAnim = true;
		}
	}

	function spawnSplash()
	{
		var splash = splashes[curSplash++ % splashes.length];
		splash.visible = true;
		splash.animation.play('idle', true);
		splash.setPosition(spaceStrum.x + spaceStrum.width / 2 - splash.width / 2 + 10,
			spaceStrum.y + spaceStrum.height / 2 - splash.height / 2 + 25);
	}

	/** Fallo (el doble que una nota normal). ghost: pulsar sin nota (sin sangre ni fallo en la cuenta). */
	function spaceMiss(ghost:Bool)
	{
		if (boyfriend != null) boyfriend.playAnim(play.singAnimations[FlxG.random.int(0, 3)] + 'miss', true);
		if (ghost)
		{
			play.health -= 0.08;
			if (!play.cpuControlled) play.songScore -= 20;
			FlxG.sound.play(Paths.soundRandom('missnote', 1, 3), FlxG.random.float(0.5, 0.6));
			play.RecalculateRating(true);
			return;
		}
		bleed();
		play.stageMiss(0.16 * play.healthLoss, play.cpuControlled ? 0 : 20); // con los objetos de cualquier fallo
		if (play.spaceMisses >= 0) play.spaceMisses++;
	}

	/** La sangre de una nota de ESPACIO fallada; a la tercera seguida quita vida un rato. */
	function bleed()
	{
		var snd:FlxSound = FlxG.sound.play(Paths.sound('vamp/bloodNote'), 1);
		if (snd != null) snd.pitch = FlxG.random.float(0.75, 1.25);
		bloodPhase = Std.int(Math.min(3, bloodPhase + 1));
		FlxTween.cancelTweensOf(bloodFlash);
		bloodFlash.alpha = 1;
		FlxTween.tween(bloodFlash, {alpha: 0}, 1);
		for (b in bloods)
		{
			FlxTween.cancelTweensOf(b);
			b.alpha = 1;
			FlxTween.tween(b, {alpha: 0}, 5, {onComplete: function(_) bloodPhase = 0});
		}
		if (bloodPhase == 3)
		{
			// tercera seguida: quita vida durante 3,5 s (6 si ya va por debajo de la mitad)
			drain = 50;
			if (drainTween != null) drainTween.cancel();
			drainTween = FlxTween.num(50, 0, play.health > 1 ? 3.5 : 6, null, function(v:Float) drain = v);
		}
	}

	/** Lo que chupa cada nota de Vamp (sin las largas): un poco menos de lo que cura una tuya (0,023). */
	public static inline final DRAIN_PER_NOTE:Float = 0.012;
	/** Por debajo de esto (un 10 % de la barra) ya no chupa. */
	public static inline final DRAIN_FLOOR:Float = 0.2;

	// ------------------------------------------------------------------ notas y pausa
	override function opponentNoteHit(note:Note)
	{
		// el drenaje: el Plaster y la Iron Plate lo bajan (healthLoss); la Skull no lo dobla (su texto dice «los fallos»)
		if (!note.isSustainNote && play.health > DRAIN_FLOOR)
			play.health = Math.max(DRAIN_FLOOR, play.health - DRAIN_PER_NOTE * play.healthLoss / backend.Items.skullDamage());
		// vampHeyNote: "hey" de Vamp que las notas no cortan hasta que acaba
		if (note.noteType == 'vampHeyNote' && dad != null && dad.hasAnimation('hey'))
		{
			dad.playAnim('hey', true);
			dad.specialAnim = true;
			dad.holdTimer = 0;
			if (!lockedChars.contains(dad)) lockedChars.push(dad);
			return;
		}
		super.opponentNoteHit(note);
	}

	override function destroy()
	{
		if (batTimer != null) batTimer.cancel();
		if (drainTween != null) drainTween.cancel();
		if (bloodCam != null && FlxG.cameras.list.contains(bloodCam)) FlxG.cameras.remove(bloodCam);
		if (spaceCenter != null) spaceCenter.put();
		if (scoreNote != null) scoreNote.destroy();
		super.destroy();
	}
}

/**
 * Game over contra Vamp (modules/VampGameoverVoicelines.hxc): a los 2,5 s (Vamp) o 4,5 s (Violent y Vivacious) dice
 * una frase al azar (un 8 %, una de las "streamer"); la musica baja mientras habla y no se puede reintentar hasta
 * que termina. Frases en ingles, el idioma por defecto del mod.
 */
class VampGameOver extends GameOverCustom
{
	var lineName:String;
	var delay:Float;
	var line:FlxSound;
	var timer:Float = 0;
	var started:Bool = false;
	var done:Bool = false;

	public function new(song:String)
	{
		super();
		var streamer:Bool = FlxG.random.bool(8);
		var suffix:String = streamer ? 'streamer' : (song == 'vamp' ? 'vamp' : 'vivacious');
		var count:Int = streamer ? 4 : (song == 'vamp' ? 5 : 18);
		lineName = 'vamp/voicelines/vamp-$suffix-' + FlxG.random.int(1, count);
		delay = song == 'vamp' ? 2.5 : 4.5;
	}

	override function create()
	{
		line = new FlxSound().loadEmbedded(Paths.sound(lineName));
		FlxG.sound.list.add(line);
	}

	override function update(elapsed:Float)
	{
		if (!started)
		{
			timer += elapsed;
			if (timer >= delay)
			{
				started = true;
				line.play();
			}
			return;
		}
		if (done) return;
		var music:FlxSound = FlxG.sound.music;
		if (line.playing)
		{
			if (music != null && music.playing && music.volume > 0.09 && (music.fadeTween == null || music.fadeTween.finished))
				music.fadeOut(0.3, 0.08);
		}
		else
		{
			done = true;
			if (music != null && music.playing) music.fadeIn(2, 0.1, 1);
		}
	}

	override function canConfirm():Bool
		return done;

	override function confirm()
		stopLine();

	override function leave()
		stopLine();

	function stopLine()
	{
		if (line != null) line.stop();
		done = true;
	}
}
