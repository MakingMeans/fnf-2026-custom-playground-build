package states.stages;

import flixel.FlxCamera;
import flixel.FlxObject;
import flixel.math.FlxPoint;
import flixel.sound.FlxSound;
import flixel.ui.FlxBar;
import objects.Note;
import openfl.display.BlendMode;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * V.S. Whitty: X-PANSION (V-Slice 0.8; 18/12/2026), sobre `VSliceStage`. Lo de los scripts del mod que se ve en
 * Freeplay (las escenas y los dialogos son de modo historia y no se portan):
 *  - Overhead (scripts/songs/overhead.hxc): las flechas aparecen en los pulsos 12-15 (las del rival de dos en dos y
 *    luego las de BF) y entre los pulsos 177-239 y 305-367 Whitty y BF reinician su "idle" en cada pulso. Notas
 *    'xplode' de Whitty: su grito (singUP-xplode, de otro atlas).
 *  - Callejon Erect (scripts/stages/whittyAlleyErect.hxc; Lo-Fight Erect y Overhead Erect): la farola y su luz en el
 *    suelo parpadean (alpha al azar, con lerp) y se apagan cuando la camara va a BF o a la GF (FocusCamera); las
 *    ventanas de la ciudad se encienden cada 4 pulsos y se apagan en 0,75 s; un coche cruza a veces (10 % por pulso,
 *    con su sonido) y los personajes llevan el filtro de color del mod (opcion "whittyShaders", que viene activada):
 *    el AdjustColor de V-Slice (shaders/woc-adjustColor.frag). La capa "overlay" la pone VSliceStage.
 *  - Ballistic (scripts/songs/ballistic.hxc, stages/whittyAlleyBallistic.hxc, characters/whitty-ballistic.hxc): la
 *    bomba del HUD con su mecha (pasos 32-2078 de la cancion), panico desde el paso 1312 (Whitty y la GF cambian de
 *    "idle"), la GF vuelve con "windTransition" en el 1440, oscuridad entre los pasos 1568 y 1823, el tic-tac en el
 *    2016 y, al acabarse la mecha, la explosion: destello blanco, BF y la GF pasan a humo y el HUD desaparece. Cada
 *    nota de Whitty sacude la pantalla (opcion "ballisticScreenShake", activada de serie). "thefunnyeffect" va en
 *    camHUD, a pantalla completa y en "multiply".
 *  - Overhead Erect (scripts/songs/overhead-erect.hxc y events/CameraPanelEvent.hxc): las flechas igual que en
 *    Overhead, "idle" reiniciado en los pulsos 240-303 y 464-591, los "idle" de Whitty (-alt en los pulsos 212 y 436,
 *    normal en 237 y 460, -embarrassed en 548), las notas 'opponentMiss' (Whitty no las toca: pasan de largo) y el
 *    evento CameraPanel: una segunda camara de media pantalla que entra por la izquierda con un primer plano de un
 *    personaje (solo se dibuja mientras se ve). La muerte falsa del juego base (1 entre 4096) se rehace con nuestro
 *    BF (decision suya del 18/12): ver WhittyFakeoutGameOver.
 */
class WhittyStage extends VSliceStage
{
	var hiddenStrums:Bool;
	var erect:Bool;
	var lampLight:FlxSprite;
	var floorLight:FlxSprite;
	var fastCar:FlxSprite;
	var shouldFlicker:Bool;
	var fastCarCanDrive:Bool;
	var carTimer:FlxTimer;

	var ballistic:Bool;
	var bombGraphic:FlxAnimate;
	var bombAnim:String;
	var fuseBar:FlxBar;
	var fuseBurn:FlxSprite;
	var screenDarkness:FlxSprite;
	var bfBlownUp:FlxAnimate;
	var gfBlownUp:FlxAnimate;
	var funnyEffect:FlxSprite;
	var bombTickSound:FlxSound;
	var panicMode:Bool;
	var bombExploded:Bool;
	var bombBopDir:Int;
	var bombTimerStart:Float;
	var bombTimerEnd:Float;
	var bombTimerLerp:Float;
	var lastStep:Int;

	var overheadErect:Bool;
	var camPanel:FlxCamera;
	var panelFollow:FlxObject;
	var panelTween:FlxTween;
	var panelZoomTween:FlxTween;
	var panelZoom:Float;

	override function create()
	{
		super.create();
		replaySteps = true;
		kindSuffixes.set('xplode', '-xplode');
		hiddenStrums = false;
		erect = PlayState.curStage == 'whitty-alley-erect';
		shouldFlicker = true;
		fastCarCanDrive = false;
		if (erect)
		{
			lampLight = props.get('lampLight');
			floorLight = props.get('floorLight');
			fastCar = props.get('fastCar');
			for (i in 0...4) Paths.sound('whitty/carPass$i');
			resetFastCar();
		}
		overheadErect = songName == 'overhead-erect';
		panelZoom = 1;
		ballistic = PlayState.curStage == 'whitty-alley-ballistic';
		if (ballistic)
		{
			panicMode = bombExploded = false;
			bombBopDir = 1;
			bombTimerLerp = 0;
			lastStep = 0;
			bombAnim = '';
			// screenDarkness: 3500x1400 de 0xFF231137 en "multiply" (blend 9), entre Whitty (60) y BF (70)
			screenDarkness = new FlxSprite(-870, -130).makeGraphic(1, 1, 0xFF231137);
			screenDarkness.scale.set(3500, 1400);
			screenDarkness.updateHitbox();
			screenDarkness.alpha = 0;
			screenDarkness.blend = BlendMode.MULTIPLY;
			add(screenDarkness);
			propZ.set(screenDarkness, 67);
			bfBlownUp = smokeAtlas('characters/bfBallisticSmoke', '_Final/bfBallisticSmoke');
			gfBlownUp = smokeAtlas('characters/gfBallisticSmoke', '_Final/gfBallisticSmoke');
			bombTickSound = new FlxSound().loadEmbedded(Paths.sound('whitty/bombTicks'));
			FlxG.sound.list.add(bombTickSound);
			Paths.sound('whitty/whittyBlowsUp');
		}
	}

	function smokeAtlas(folder:String, symbol:String):FlxAnimate
	{
		var spr:FlxAnimate = new FlxAnimate(0, 0);
		Paths.loadAnimateAtlas(spr, folder);
		spr.anim.addBySymbolIndices('wholeTimeline', symbol, [for (i in 0...84) i], 24, true);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.visible = false;
		add(spr);
		return spr;
	}

	override function createPost()
	{
		super.createPost();
		if (erect && ClientPrefs.data.shaders)
		{
			// [brillo, tono, contraste, saturacion] de whittyAlleyErect.hxc
			adjustColor(boyfriend, -12, -15, -12, -25);
			adjustColor(gf, -9, -15, -9, -22);
			adjustColor(dad, -6, -10, -6, -20);
		}
		if (ballistic) ballisticPost();
		if (overheadErect)
		{
			for (note in play.unspawnNotes) if (!note.mustPress && note.noteType == 'opponentMiss') note.ignoreNote = true;
			GameOverSubstate.deathSoundName = ''; // lo pone WhittyFakeoutGameOver
			GameOverSubstate.custom = new WhittyFakeoutGameOver();
		}
		if (songName == 'overhead' || overheadErect)
		{
			hiddenStrums = true;
			for (s in play.strumLineNotes.members) if (s != null) s.visible = false;
		}
	}

	function adjustColor(char:objects.Character, brightness:Float, hue:Float, contrast:Float, saturation:Float)
	{
		if (char == null) return;
		var sh = play.createRuntimeShader('woc-adjustColor');
		sh.setFloat('brightness', brightness);
		sh.setFloat('hue', hue);
		sh.setFloat('contrast', contrast);
		sh.setFloat('saturation', saturation);
		char.shader = sh;
	}

	function ballisticPost()
	{
		funnyEffect = props.get('thefunnyeffect');
		if (funnyEffect != null)
		{
			funnyEffect.cameras = [camHUD];
			funnyEffect.setGraphicSize(FlxG.width, FlxG.height);
			funnyEffect.updateHitbox();
		}
		// humo en el sitio de BF y de la GF (V-Slice: bf.x + 22, bf.y - 463; los limites del simbolo, en x/y)
		bfBlownUp.setPosition(boyfriend.x + 22 + 216, boyfriend.y - 463 + 754);
		propZ.set(bfBlownUp, vsData.zIndex.bf + 1);
		if (gf != null)
		{
			gfBlownUp.setPosition(gf.x + 95 + 236, gf.y - 456 + 704);
			propZ.set(gfBlownUp, vsData.zIndex.gf + 1);
		}
		sortByZ();

		bombTimerStart = Conductor.beatToSeconds(32 / 4); // devuelve ms
		bombTimerEnd = Conductor.beatToSeconds(2078 / 4);

		// la mecha (FlxBar de abajo arriba con fuse.png) y su llama; la bomba encima (zIndex 308-310 del mod)
		var bombX:Float = FlxG.width - 200;
		var bombY:Float = FlxG.height - 186 + 25; // alto de los limites del simbolo: 186
		fuseBar = new FlxBar(bombX + 114, bombY - 333, BOTTOM_TO_TOP, 19, 411);
		fuseBar.createImageBar(null, Paths.image('whitty/xplodeTimer/fuse'), 0x0);
		fuseBar.value = 0;
		fuseBar.cameras = [camHUD];
		add(fuseBar);

		fuseBurn = new FlxSprite(fuseBar.x - 49, fuseBar.y - 70);
		fuseBurn.frames = Paths.getSparrowAtlas('whitty/xplodeTimer/fuseBurn');
		fuseBurn.animation.addByPrefix('fuseBurn', 'fuseBurn', 24, true);
		fuseBurn.animation.play('fuseBurn');
		fuseBurn.antialiasing = ClientPrefs.data.antialiasing;
		fuseBurn.cameras = [camHUD];
		fuseBurn.alpha = 0;
		add(fuseBurn);

		bombGraphic = new FlxAnimate(bombX - 84, bombY - 23); // limites del simbolo: (84, 23)-(358, 209)
		Paths.loadAnimateAtlas(bombGraphic, 'whitty/xplodeTimer/bombGraphic');
		var names:Array<String> = ['bombIntro', 'bombIdle', 'bombPanic1', 'bombPanic2', 'bombExplode'];
		var starts:Array<Int> = [0, 15, 30, 37, 45];
		var lengths:Array<Int> = [15, 15, 7, 8, 17];
		for (i in 0...names.length)
			bombGraphic.anim.addBySymbolIndices(names[i], 'bombGraphic', [for (f in starts[i]...starts[i] + lengths[i]) f], 24, false);
		bombGraphic.antialiasing = ClientPrefs.data.antialiasing;
		bombGraphic.cameras = [camHUD];
		bombGraphic.alpha = 0;
		add(bombGraphic);
	}

	function playBomb(name:String, force:Bool)
	{
		bombAnim = name;
		bombGraphic.anim.play(name, force);
	}

	function ballisticUpdate(elapsed:Float)
	{
		if (bombExploded || bombGraphic == null) return;
		var time:Float = Conductor.songPosition;
		if (time >= bombTimerEnd)
		{
			explode();
			return;
		}
		if (time >= bombTimerStart)
		{
			// como el mod (que divide entre el final, no entre la duracion); su lerp de 0,15 por fotograma, a 60 FPS
			var bombTimer:Float = (1 - (time - bombTimerStart) / bombTimerEnd) * 100;
			bombTimerLerp = FlxMath.lerp(bombTimerLerp, bombTimer, 1 - Math.pow(0.85, elapsed * 60));
			fuseBar.value = bombTimerLerp;
			fuseBurn.y = fuseBar.y + (fuseBar.height * (100 - fuseBar.value) * 0.01) - (fuseBurn.height / 2);
		}
	}

	function explode()
	{
		bombExploded = true;
		playBomb('bombExplode', true);
		fuseBar.value = 0;
		fuseBurn.alpha = 0;
		if (funnyEffect != null) funnyEffect.alpha = 0;
		FlxG.sound.play(Paths.sound('whitty/whittyBlowsUp'));
		camGame.flash(FlxColor.WHITE, 3);
		boyfriend.visible = false;
		bfBlownUp.visible = true;
		bfBlownUp.anim.play('wholeTimeline', true);
		if (gf != null)
		{
			gf.visible = false;
			gfBlownUp.visible = true;
			gfBlownUp.anim.play('wholeTimeline', true);
		}
		camHUD.alpha = 0;
	}

	override function stepHit()
	{
		super.stepHit();
		if (!ballistic || bombGraphic == null) return;
		if (lastStep > curStep)
		{
			lastStep = curStep;
			return;
		}
		for (step in lastStep...curStep) ballisticStep(step + 1);
		lastStep = curStep;
	}

	function ballisticStep(step:Int)
	{
		switch (step)
		{
			case 32:
				bombGraphic.alpha = 1;
				playBomb('bombIntro', true);
				fuseBurn.alpha = 1;
				fuseBurn.scale.set(0.1, 0.1);
				FlxTween.tween(fuseBurn.scale, {x: 1, y: 1}, 1, {ease: FlxEase.elasticOut});
			case 1312:
				panicMode = true;
				dad.idleSuffix = '-alt';
				if (gf != null)
				{
					gf.idleSuffix = '-wind';
					gf.recalculateDanceIdle();
				}
			case 1440:
				if (gf != null)
				{
					gf.idleSuffix = '';
					gf.recalculateDanceIdle();
					gf.playAnim('windTransition', true);
					gf.specialAnim = true;
				}
			case 1568:
				if (funnyEffect != null)
				{
					FlxTween.cancelTweensOf(funnyEffect);
					FlxTween.tween(funnyEffect, {alpha: 0}, 2, {ease: FlxEase.expoOut});
				}
				FlxTween.cancelTweensOf(screenDarkness);
				FlxTween.tween(screenDarkness, {alpha: 0.9}, 4, {ease: FlxEase.expoOut});
			case 1823:
				if (funnyEffect != null)
				{
					FlxTween.cancelTweensOf(funnyEffect);
					FlxTween.tween(funnyEffect, {alpha: 1}, 2, {ease: FlxEase.expoOut});
				}
				FlxTween.cancelTweensOf(screenDarkness);
				FlxTween.tween(screenDarkness, {alpha: 0}, 2, {ease: FlxEase.expoOut});
			case 2016:
				bombTickSound.play(true);
		}
	}

	function ballisticBeat()
	{
		if (bombExploded || bombGraphic == null) return;
		if (panicMode)
		{
			bombBopDir++;
			if (bombBopDir == 3) bombBopDir = 1;
			playBomb('bombPanic' + bombBopDir, true);
		}
		// la entrada termina antes de pasar a "bombIdle" (supuesto: ver SONG_PORTS)
		else if (bombAnim == 'bombIdle' || bombGraphic.anim.finished) playBomb('bombIdle', true);
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (camPanel != null && Std.isOfType(SubState, GameOverSubstate)) camPanel.visible = false;
		if (bombTickSound != null && bombTickSound.playing) bombTickSound.pause();
	}

	override function closeSubState()
	{
		super.closeSubState();
		if (bombTickSound != null && bombTickSound.time > 0 && !bombTickSound.playing && !bombExploded) bombTickSound.resume();
	}

	// ---- CameraPanel (events/CameraPanelEvent.hxc): media pantalla a la izquierda con su propio encuadre
	override function vsliceEvent(name:String, v:Dynamic, strumTime:Float)
	{
		if (name == 'CameraPanel') cameraPanel(v);
	}

	function cameraPanel(v:Dynamic)
	{
		if (camPanel == null) createPanel();
		var open:Bool = v.type == null ? true : v.type == true;
		var char:Int = Std.int(VSliceStage.num(v.char, 1));
		var zoom:Float = VSliceStage.num(v.zoom, 1);
		var duration:Float = VSliceStage.num(v.duration, 4);
		var ease:String = v.ease == null ? 'expo' : v.ease;
		var easeDir:String = v.easeDir == null ? 'In' : v.easeDir;
		if (ease == 'linear') easeDir = '';
		var seconds:Float = stepSeconds(duration);
		var easeFunc:Float->Float = ease == 'INSTANT' ? null : VSliceStage.easeOf(ease, easeDir);
		if (easeFunc == null && ease != 'INSTANT') return; // el mod tambien ignora las curvas que no existen
		if (char == 3)
		{
			// solo el zoom del panel
			if (panelZoomTween != null) panelZoomTween.cancel();
			panelZoomTween = FlxTween.num(panelZoom, zoom, seconds, {ease: easeFunc}, function(n:Float) panelZoom = n);
			return;
		}
		if (open)
		{
			var p:FlxPoint = FlxPoint.get();
			var x:Float = VSliceStage.num(v.x, 0);
			var y:Float = VSliceStage.num(v.y, 0);
			if (char == -1 || charFocus(char, p))
			{
				if (char == -1) p.set(0, 0);
				panelFollow.setPosition(p.x + x, p.y + y);
				camPanel.scroll.set(panelFollow.x - camPanel.width / 2, panelFollow.y - camPanel.height / 2);
			}
			p.put();
		}
		var targetX:Float = (open ? 0 : -camPanel.width) + VSliceStage.num(v.offset, 0);
		if (panelTween != null) panelTween.cancel();
		camPanel.visible = true;
		if (ease == 'INSTANT' || seconds <= 0)
		{
			camPanel.x = targetX;
			panelClosed();
		}
		else panelTween = FlxTween.tween(camPanel, {x: targetX}, seconds, {ease: easeFunc, onComplete: function(_) panelClosed()});
	}

	function panelClosed()
	{
		// cerrado y fuera de la pantalla: no se dibuja
		if (camPanel.x <= -camPanel.width) camPanel.visible = false;
	}

	function createPanel()
	{
		panelFollow = new FlxObject(0, 0, 1, 1);
		add(panelFollow);
		camPanel = new FlxCamera(0, 0, Std.int(FlxG.width / 2), FlxG.height);
		camPanel.x = -camPanel.width;
		camPanel.visible = false;
		camPanel.follow(panelFollow, FlxCameraFollowStyle.LOCKON, 1);
		// justo detras de camGame (flixel 5.6 no tiene FlxG.cameras.insert): en la lista y en el orden de dibujo
		FlxG.cameras.add(camPanel, true);
		FlxG.cameras.list.remove(camPanel);
		FlxG.cameras.list.insert(FlxG.cameras.list.indexOf(camGame) + 1, camPanel);
		FlxG.game.setChildIndex(camPanel.flashSprite, FlxG.game.getChildIndex(camGame.flashSprite) + 1);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (camPanel != null) camPanel.zoom = panelZoom * bopMult;
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (ballistic)
		{
			camGame.shake(0.01, 0.1);
			camHUD.shake(0.005, 0.1);
		}
	}

	override function onCharAnimation(char:objects.Character, anim:String)
	{
		// whitty.hxc: cada animacion "...miss" de Whitty suena con Badnoise1-3
		if (char == dad && StringTools.endsWith(anim, 'miss')) FlxG.sound.play(Paths.soundRandom('whitty/Badnoise', 1, 3));
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (ballistic) ballisticUpdate(elapsed);
		if (erect && shouldFlicker && lampLight != null)
		{
			var intended:Float = FlxG.random.float(0.2, 1);
			lampLight.alpha = FlxMath.lerp(lampLight.alpha, intended, elapsed * 5);
			if (floorLight != null) floorLight.alpha = FlxMath.lerp(floorLight.alpha, intended, elapsed * 5);
		}
	}

	override function beatHit()
	{
		super.beatHit();
		if (songName == 'overhead' || overheadErect) overheadBeat(curBeat);
		if (ballistic) ballisticBeat();
		if (erect)
		{
			if (curBeat % 4 == 0)
			{
				for (i in 1...4)
				{
					var windows:FlxSprite = props.get('city${i}windows');
					if (windows == null) continue;
					FlxTween.cancelTweensOf(windows);
					windows.alpha = 0.5;
					FlxTween.tween(windows, {alpha: 0}, 0.75);
				}
			}
			if (FlxG.random.bool(10) && fastCarCanDrive) fastCarDrive();
		}
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (erect && eventName == 'VS FocusCamera' && lampLight != null)
		{
			var v:Dynamic = VSliceStage.parse(value1);
			var onPlayer:Bool = Std.int(VSliceStage.num(v.char, 0)) != 1;
			FlxTween.cancelTweensOf(lampLight);
			if (floorLight != null) FlxTween.cancelTweensOf(floorLight);
			if (onPlayer)
			{
				shouldFlicker = false;
				FlxTween.tween(lampLight, {alpha: 0}, 0.4, {ease: FlxEase.elasticInOut});
				if (floorLight != null) FlxTween.tween(floorLight, {alpha: 0}, 0.4, {ease: FlxEase.elasticInOut});
			}
			else
			{
				if (floorLight != null) FlxTween.tween(floorLight, {alpha: 1}, 0.4, {ease: FlxEase.elasticInOut});
				FlxTween.tween(lampLight, {alpha: 1}, 0.4, {ease: FlxEase.elasticInOut, onComplete: function(_) shouldFlicker = true});
			}
		}
	}

	// ---- coche (como el de Philly: cruza en un instante y vuelve a su sitio a los 2 s)
	function resetFastCar()
	{
		if (fastCar == null) return;
		fastCar.active = true;
		fastCar.x = -12600;
		fastCar.y = FlxG.random.int(800, 910);
		fastCar.velocity.x = 0;
		fastCarCanDrive = true;
	}

	function fastCarDrive()
	{
		// V-Slice: (170-220 / FlxG.elapsed) * 3 px/s, que depende de los FPS; aqui, el de 60 FPS
		if (FlxG.random.bool(50))
		{
			fastCar.flipX = true;
			FlxG.sound.play(Paths.soundRandom('whitty/carPass', 2, 3), 0.2);
			fastCar.velocity.x = -FlxG.random.int(170, 220) * 60 * 3;
			fastCar.x = 12600;
		}
		else
		{
			fastCar.flipX = false;
			FlxG.sound.play(Paths.soundRandom('whitty/carPass', 0, 1), 0.2);
			fastCar.velocity.x = FlxG.random.int(170, 220) * 60 * 3;
		}
		fastCarCanDrive = false;
		if (carTimer != null) carTimer.cancel();
		carTimer = new FlxTimer().start(2, function(_) resetFastCar());
	}

	override function destroy()
	{
		if (carTimer != null) carTimer.cancel();
		if (camPanel != null && FlxG.cameras.list.contains(camPanel)) FlxG.cameras.remove(camPanel);
		super.destroy();
	}

	function overheadBeat(beat:Int)
	{
		var restartIdle:Bool = overheadErect ? ((beat > 239 && beat < 304) || (beat > 463 && beat < 592))
			: ((beat > 176 && beat < 240) || (beat > 304 && beat < 368));
		if (overheadErect)
		{
			switch (beat)
			{
				case 212 | 436: dad.idleSuffix = '-alt';
				case 237 | 460: dad.idleSuffix = '';
				case 548: dad.idleSuffix = '-embarrassed';
			}
		}
		if (restartIdle)
		{
			for (char in [dad, boyfriend])
				if (char != null && char.getAnimationName() == 'idle' + char.idleSuffix) char.playAnim('idle' + char.idleSuffix, true);
		}
		if (beat >= 12 && beat <= 15 && hiddenStrums)
		{
			var player:Bool = beat >= 14;
			var first:Int = (beat % 2) * 2;
			var strums = player ? play.playerStrums : play.opponentStrums;
			for (i in first...first + 2) if (strums.members[i] != null) strums.members[i].visible = true;
			if (beat == 15) hiddenStrums = false;
		}
		else if (beat > 15 && hiddenStrums) // empezando a mitad (la jeringa, «jugar desde aqui»)
		{
			hiddenStrums = false;
			for (s in play.strumLineNotes.members) if (s != null) s.visible = true;
		}
	}
}

/**
 * La muerte falsa de V-Slice (GameOverSubState: 1 entre 4096 si el personaje tiene "fakeoutDeath"), rehecha con
 * nuestro BF porque la del mod usa sprites del juego base que no trae (decision suya, 18/12/2026): BF empieza a
 * morir, se lo piensa (la animacion vuelve atras hasta ponerse en pie), espera medio segundo y entonces muere de
 * verdad, con su sonido. Mientras tanto no se puede reintentar (mustNotExit del mod). "-fakeout" la fuerza.
 */
class WhittyFakeoutGameOver extends GameOverCustom
{
	var phase:Int;
	var wait:Float;

	override function create()
	{
		var fake:Bool = FlxG.random.bool(100 / 4096) || Sys.args().contains('-fakeout');
		if (!fake || !sub.boyfriend.hasAnimation('firstDeath'))
		{
			phase = 3;
			FlxG.sound.play(Paths.sound('fnf_loss_sfx'));
			return;
		}
		phase = 0;
		wait = 0;
		autoLoop = false;
	}

	override function update(elapsed:Float)
	{
		var bf = sub.boyfriend;
		switch (phase)
		{
			case 0:
				// hasta que cae (fotograma 12 de "BF dies")
				if (bf.animation.curAnim != null && bf.animation.curAnim.curFrame >= 12)
				{
					bf.playAnim('firstDeath', true, true, 12);
					phase = 1;
				}
			case 1:
				if (bf.isAnimationFinished())
				{
					phase = 2;
					wait = 0.5;
				}
			case 2:
				wait -= elapsed;
				if (wait <= 0)
				{
					phase = 3;
					autoLoop = true;
					bf.playAnim('firstDeath', true);
					FlxG.sound.play(Paths.sound('fnf_loss_sfx'));
				}
		}
	}

	override function canConfirm():Bool return phase >= 3;
}
