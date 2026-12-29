package states.stages;

import flixel.math.FlxRect;
import objects.Character;
import objects.Note;
import openfl.display.BlendMode;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Flintstone (Bikini Horrors), escenario "semen" (data/stages/semen.xml y semen.hx; songs/flintstone/scripts:
 * flintstone.hx, flint_notes.hx, wave.hx y green_so_green.hx; data/notes/dvdSings.hx; data/states/
 * AfterFlintstoneState.hx), 18/12/2026.
 *
 * Pixel art a zoom 2, sin suavizar. Patchy contra SpongeBob, Gargar (despues Burbuja) y el Holandes Errante, cada uno en
 * su strumline con las flechas ocultas; la tele que cae del cielo (2) se vuelve DVD y canta las notas "dvdSings" del
 * jugador. El decorado va en una camara propia debajo de camGame (wave.hx), para ondularlo en verde cuando llega el
 * Holandes (shader holandesShader). El "modo Game Boy" (greenPixel) tine las tres camaras y lo mandan los "HScript Call".
 *  - Barra de vida: un marco con las flechas dentro y un relleno que se recorta de 0,5 % en 0,5 %. Por debajo de la mitad
 *    de vida suena un pitido (Voicesbeep.ogg, aqui las voces del rival de Psych).
 *  - Barro (createMud, tres veces): Gargar escupe y tapa el centro de la pantalla unos 9 segundos.
 *  - En el paso 4520 el mod acaba con un video; aqui, con "mantener para saltar" y despues el final normal.
 */
@:access(states.PlayState)
class FlintstoneStage extends BikiniStage
{
	static inline final DIR:String = 'flintstone/stage/';
	static inline final HUD:String = 'flintstone/hud/';
	/** finalNotesScale de flint_notes.hx; sus flechas van cada 110 px desde x 32. */
	static inline final NOTE_SCALE:Float = 2;
	static inline final STRUM_X:Float = 32;
	static inline final STRUM_SPACING:Float = 110;
	static inline final STRUM_Y:Float = 46;
	static inline final DVD_NOTE:String = 'dvdSings';
	/** El mod cambia de estado (el video del final) en este paso. */
	static inline final END_STEP:Int = 4520;
	static inline final BEEP_VOLUME:Float = 0.7;

	var hans:FlxSprite;
	var scenery:Array<FlxSprite>;
	var bgCam:FlxCamera;
	var darkLights:FlxSprite;
	var blackOverlay:FlxSprite;
	var notesBg:FlxSprite;
	var healthFill:FlxSprite;
	var healthShown:Float;
	var mud:FlxSprite;
	var hansX:Float;
	var patchyX:Float;

	var green:ErrorHandledRuntimeShader;
	var greenStrength:Float;
	var greenTween:FlxTween;
	var wave:ErrorHandledRuntimeShader;

	var holandes:Character;
	var holandesY:Float;
	var timer:Float;
	/** La tele mientras cae (paso 1217): tiempo que le queda y velocidad. */
	var dropTime:Float;
	var dropVelX:Float;
	var dropVelY:Float;
	/** Notas cantadas por las strumlines extra: si avanza, las voces vuelven tras un fallo (como en Codename). */
	var sungNotes:Int;
	var endStarted:Bool;

	override function create()
	{
		super.create();
		greenStrength = timer = dropTime = 0;
		healthShown = -1;
		sungNotes = 0;
		endStarted = false;
		scenery = [layer('sky', 60, -15, 0.5), layer('entrance', 50, 0, 0.6), layer('gravestone', 0, 8, 0.7), layer('stage', 0, 0)];
	}

	function layer(name:String, x:Float, y:Float, scrollX:Float = 1):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + name, x, y, 1, scrollX, 1);
		spr.antialiasing = false;
		add(spr);
		return spr;
	}

	// ------------------------------------------------------------------ camaras y shaders (wave.hx y green_so_green.hx)
	override function createCameras()
	{
		super.createCameras();
		// bgCam debajo de camGame, que pasa a fondo transparente
		bgCam = new FlxCamera();
		bgCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.game.addChildAt(bgCam.flashSprite, FlxG.game.getChildIndex(camGame.flashSprite));
		FlxG.cameras.list.insert(0, bgCam);
		for (i in 0...FlxG.cameras.list.length) FlxG.cameras.list[i].ID = i;
		camGame.bgColor = FlxColor.TRANSPARENT;
		camGame.pixelPerfectRender = bgCam.pixelPerfectRender = true;
		FlxG.signals.preDraw.add(syncBgCam);
	}

	/** La camara del fondo copia sitio y zoom de la del juego (no el giro: en el mod tampoco). */
	function syncBgCam()
	{
		if (bgCam == null || camGame == null || camGame.scroll == null) return;
		bgCam.scroll.copyFrom(camGame.scroll);
		if (bgCam.zoom != camGame.zoom) bgCam.zoom = camGame.zoom;
		bgCam.visible = camGame.visible;
	}

	/** wave.hx copia tambien el golpe de zoom en la camara del fondo. */
	override function bopCams():Array<FlxCamera>
		return bgCam != null ? [camGame, bgCam] : [camGame];

	override function buildStageShaders()
	{
		green = makeShader('bikini-greenPixel', ['strength' => 0.0]);
		wave = makeShader('bikini-holandesShader', ['strength' => 0.0, 'time' => 0.0, 'amplitude' => 0.0, 'frequency' => 8.0, 'speed' => 1.5,
			'tintAmount' => 0.0]);
		if (wave != null) wave.setFloatArray('tintColor', [0.08, 0.22, 0.10]);
		lateGameShaders = [green];
	}

	override function refreshFilters()
	{
		super.refreshFilters();
		setCameraShaders(camHUD, eventShaders().concat([green]));
		setCameraShaders(bgCam, eventShaders().concat([green, wave]));
	}

	function setGreen(strength:Float)
	{
		greenStrength = strength;
		if (green != null) green.setFloat('strength', strength);
	}

	function tweenGreen(strength:Float, time:String)
	{
		if (greenTween != null) greenTween.cancel();
		greenTween = FlxTween.num(greenStrength, strength, CodenameStage.num(time, 2), {ease: FlxEase.sineInOut}, setGreen);
	}

	/** startWave: el fondo se ondula y se tine de verde en 3 s. */
	function startWave()
	{
		if (wave == null) return;
		FlxTween.num(0, 1, 3, {ease: FlxEase.quartInOut}, function(v:Float)
		{
			if (wave == null) return;
			wave.setFloat('strength', v);
			wave.setFloat('amplitude', 0.03 * v);
			wave.setFloat('tintAmount', 0.9 * v);
		});
	}

	function shakeAll(intensity:Float, time:Float)
	{
		camGame.shake(intensity, time);
		bgCam.shake(intensity, time);
	}

	// ------------------------------------------------------------------ flechas (flint_notes.hx)
	override function setupNotes()
	{
		super.setupNotes();
		var down:Bool = ClientPrefs.data.downScroll;
		for (i => strum in play.playerStrums.members)
		{
			strum.antialiasing = false;
			strum.scale.set(NOTE_SCALE, NOTE_SCALE);
			strum.updateHitbox();
			strum.playAnim('static', true);
			strum.x = STRUM_X + STRUM_SPACING * i + (down ? 758 : 0);
			strum.y = down ? FlxG.height - (STRUM_Y + 16) - strum.height : STRUM_Y;
		}
		var strumWidth:Float = play.playerStrums.members[0].width;
		for (note in play.unspawnNotes)
		{
			note.antialiasing = false;
			note.noteSplashData.disabled = true;
			var piece:Bool = note.isSustainNote && note.animation.curAnim != null && !note.animation.curAnim.name.endsWith('end');
			// los trozos de las largas ya miden lo que tienen que medir de alto (PlayState los estira): solo el ancho
			note.scale.set(NOTE_SCALE, piece ? note.scale.y : NOTE_SCALE);
			note.updateHitbox();
			note.offsetX = (strumWidth - note.width) / 2;
			if (note.mustPress && note.noteType == DVD_NOTE) note.noAnimation = true; // la canta el DVD (goodNoteHit)
		}
		hideStrums(play.opponentStrums);
	}

	// ------------------------------------------------------------------ creacion
	override function createPost()
	{
		super.createPost();
		hans = layer('hans', 28, 161);
		scenery.push(layer('foreground', 10, 0, 1.5));
		for (spr in scenery) spr.cameras = [bgCam];
		hansX = hans.x;
		hans.x += 1000;
		patchyX = boyfriend.x;
		boyfriend.x += 1000;

		freezeCamera(true, -220, -160); // hasta el paso 96
		zooming = true; // camZooming = true en cada fotograma
		for (char in [boyfriend, lineChars.get(2), lineChars.get(3)]) char.danceEveryNumBeats = 4;
		holandes = lineChars.get(5);
		holandesY = holandes.y;
		for (char in [dad, lineChars.get(2), lineChars.get(3), holandes]) char.alpha = 0;

		play.healthBar.alpha = 0;
		play.iconP1.visible = play.iconP2.visible = false;
		setupHealthBar();
		mud = new FlxSprite().loadGraphic(Paths.image(HUD + 'mud'));
		mud.antialiasing = false;
		mud.scrollFactor.set();
		mud.cameras = [camHUD];
		mud.scale.set(NOTE_SCALE, NOTE_SCALE);
		mud.updateHitbox();
		mud.screenCenter();
		mud.alpha = 0;
		play.add(mud);
		blackOverlay = screenBlack();

		setEndCallback(endCutscene);
	}

	/** El marco de las flechas (debajo de ellas) y el relleno de la vida, crecidos desde su centro como en el mod. */
	function setupHealthBar()
	{
		var down:Bool = ClientPrefs.data.downScroll;
		notesBg = hudPixel(down ? 'notes_bg_downscroll' : 'notes_bg', down ? 822 : 136, down ? 50 : 68, 0);
		healthFill = hudPixel('healthbar_fill', down ? 896 : 162, down ? 42.5 : 168.5, 1);
		healthFill.clipRect = new FlxRect(0, 0, healthFill.frameWidth, healthFill.frameHeight);
		updateHealthBar();
	}

	/** `y` es la del mod: en downscroll su HUD esta del reves. */
	function hudPixel(name:String, x:Float, y:Float, index:Int):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(HUD + name));
		if (ClientPrefs.data.downScroll) spr.y = FlxG.height - y - spr.height;
		spr.antialiasing = false;
		spr.scrollFactor.set();
		spr.cameras = [camHUD];
		spr.scale.set(NOTE_SCALE, NOTE_SCALE);
		play.insert(index, spr);
		return spr;
	}

	function updateHealthBar()
	{
		var percent:Float = Math.floor(FlxMath.bound(play.health / 2, 0, 1) * 200) / 200;
		play.opponentVocals.volume = percent < 0.5 ? BEEP_VOLUME : 0;
		if (percent == healthShown) return;
		healthShown = percent;
		var rect:FlxRect = healthFill.clipRect;
		rect.width = healthFill.frameWidth * percent;
		healthFill.clipRect = rect;
		healthFill.visible = percent > 0;
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		if (mud != null) mud.visible = !play.distractionsHidden(); // carta o bloque verde: el barro no tapa nada (W2, 21/12/2026)
		super.update(elapsed);
		timer += elapsed;
		if (wave != null) wave.setFloat('time', timer);
		var tv:Character = lineChars.get(2);
		if (dropTime > 0)
		{
			dropTime -= elapsed;
			dropVelY += 1700 * elapsed;
			dropVelX *= Math.pow(0.9, elapsed * 60);
			tv.x += dropVelX * elapsed;
			tv.y += dropVelY * elapsed;
			if (dropTime <= 0)
			{
				shakeAll(0.012, 0.1);
				special(tv, 'drop');
			}
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		updateHealthBar();
		holandes.y = holandesY + Math.sin(timer * 3) * 6;
		var sung:Int = 0;
		for (s in singers.singers) sung += s.next;
		if (sung != sungNotes) play.vocals.volume = 1;
		sungNotes = sung;
	}

	/** playAnim del mod sobre un personaje: dura hasta acabar o hasta que cante. */
	function special(char:Character, anim:String)
	{
		if (char == null || !char.hasAnimation(anim)) return;
		char.playAnim(anim, true);
		char.specialAnim = true;
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (note.noteType != DVD_NOTE) return;
		var char:Character = lineChars.get(2);
		var anim:String = play.singAnimations[note.noteData % 4];
		if (char == null || !char.hasAnimation(anim)) return;
		if (!note.isSustainNote || char.getAnimationName() != anim) char.playAnim(anim, true);
		char.holdTimer = 0;
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		play.vocals.volume = 1; // todas las voces van en la misma pista (la del rival de Psych es el pitido)
	}

	// ------------------------------------------------------------------ pasos (flintstone.hx y semen.hx)
	override function songStep(step:Int)
	{
		var bubble:Character = lineChars.get(3);
		switch (step)
		{
			case 1:
				fadeAway(blackOverlay, 1);
			case 10:
				darkLights = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
				darkLights.color = 0xFFED78FF;
				darkLights.scale.set(1300, 720);
				darkLights.updateHitbox();
				darkLights.cameras = [camGame, bgCam];
				darkLights.blend = BlendMode.LIGHTEN;
				darkLights.alpha = 0;
				play.add(darkLights);
			case 40:
				FlxTween.tween(hans, {x: hansX}, 2, {ease: FlxEase.quadOut});
				FlxTween.tween(boyfriend, {x: patchyX}, 2, {ease: FlxEase.quadOut});
			case 70:
				FlxTween.cancelTweensOf(hans);
				FlxTween.tween(hans, {x: hansX + 1000}, 1, {ease: FlxEase.quadIn});
			case 96:
				freezeCamera(false);
				dad.alpha = 1;
			case 908:
				bubble.alpha = 1;
			case 1217:
				lineChars.get(2).alpha = 1;
				dropTime = 0.8;
				dropVelX = 450;
				dropVelY = -600;
			case 1368:
				shakeAll(0.01, 0.4);
			case 1372:
				// el "Change Character" (tele -> DVD) cae en este paso
				new FlxTimer().start(0.01, function(_) special(lineChars.get(2), 'intro'));
			case 1760:
				FlxTween.tween(darkLights, {alpha: 0.15}, 1);
			case 2288:
				var dvd:Character = lineChars.get(2);
				FlxTween.tween(dvd, {y: -300 + dvd.positionArray[1]}, 1, {ease: FlxEase.quadIn});
				FlxTween.tween(darkLights, {alpha: 0}, 1, {ease: FlxEase.expoInOut});
			case 2303:
				bubble.alpha = 0;
			case 2602:
				bubble.alpha = 0.8;
			case 3136:
				holandes.alpha = 1;
			case 3344:
				FlxTween.num(holandesY, cnY(bubble) - 50 + holandes.positionArray[1], 3, {ease: FlxEase.quartInOut}, function(v:Float) holandesY = v);
				FlxTween.tween(holandes, {x: cnX(bubble) - 20 + holandes.positionArray[0]}, 3, {ease: FlxEase.quartInOut});
				FlxTween.tween(bubble, {alpha: 0, y: bubble.y - 20}, 1);
				FlxTween.tween(play, {defaultCamZoom: 2.3}, 3, {ease: FlxEase.quartInOut});
				startWave();
			case END_STEP:
				if (!endStarted) play.finishSong(true);
		}
	}

	override function scriptCall(func:String, args:String)
	{
		switch (func)
		{
			case 'createMud': createMud();
			case 'setGameboyEffect': setGreen(args == 'true' ? 1 : 0);
			case 'enableGameboyEffect': tweenGreen(1, args);
			case 'disableGameboyEffect': tweenGreen(0, args);
		}
	}

	/** Gargar escupe y, 0,2 s despues, el barro tapa el centro de la pantalla: 5 s entero y 4 s escurriendose. */
	function createMud()
	{
		special(lineChars.get(3), 'spit');
		mud.screenCenter();
		mud.scale.x += 0.1;
		mud.scale.y += 0.2;
		FlxG.sound.play(Paths.sound('bikini/spit'));
		new FlxTimer().start(0.2, function(_)
		{
			shakeAll(0.01, 0.1);
			FlxTween.tween(mud, {alpha: 0.9}, 0.06, {ease: FlxEase.expoOut});
			FlxTween.tween(mud.scale, {x: NOTE_SCALE, y: NOTE_SCALE}, 0.5, {ease: FlxEase.expoOut});
			new FlxTimer().start(5, function(_)
			{
				var y:Float = ClientPrefs.data.downScroll ? FlxG.height + 80 - mud.height : 30;
				FlxTween.tween(mud, {alpha: 0, y: y}, 4, {ease: FlxEase.quartIn});
			});
		});
	}

	// ------------------------------------------------------------------ el final (AfterFlintstoneState)
	/** Fin de la cancion (el paso 4520 o la musica, lo que llegue antes): el video "ME VOY" y luego endSong(). */
	function endCutscene()
	{
		if (endStarted) return;
		endStarted = true;
		#if VIDEOS_ALLOWED
		play.endingSong = true; // al acabar (o saltar) el video, startAndEnd() termina la cancion
		if (play.startVideo('flintstone/end') != null)
		{
			camGame.visible = camHUD.visible = false;
			return;
		}
		#end
		endSong();
	}

	override function destroy()
	{
		FlxG.signals.preDraw.remove(syncBgCam);
		green = wave = null;
		super.destroy();
	}
}
