package states.stages;

import backend.Cards;
import objects.Character;
import objects.Note;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.SonicStartScreen;
import substates.GameOverSubstate;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

/**
 * Hellbent (Vs Sonic.exe, LORD X): port de stages/hellbent.hx, data/hellbent (modchart.lua, shaders.lua, fixedidle.lua),
 * sus graficos globales y los eventos hellbentEvents, static y "Set customCamera Position".
 *  - Tres escenarios: la noche entre muros de fuego (BF no se ve), la version clara ("startwhite") y el infierno con el
 *    video de fondo y las plataformas flotando ("changeBG"), con los dos personajes cambiados.
 *  - Los ojos de Lord X brillan en la oscuridad mientras esta quieto; su transformacion sale a pantalla completa.
 *  - Modchart: hasta el infierno, las flechas del rival estan en el mundo, abajo y enormes, detras de los personajes, y
 *    llegan en curva. Con la carta morada (o su bloqueo) o en calidad baja, las flechas van normales.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class HellbentStage extends SonicStage
{
	static final PATH:String = 'hellbent/stage/';
	/** x de las flechas en su modchart (con las del jugador en dos parejas). */
	static final PLAYER_X:Array<Float> = [241, 403, 765, 926];
	static final OPPONENT_X:Array<Float> = [-402, -66, 270, 606];

	var night:Array<FlxSprite>;
	var fires:Array<FlxSprite>;
	var white:Array<FlxSprite>;
	var platforms:Array<FlxSprite>;
	#if VIDEOS_ALLOWED
	var video:FlxVideoSprite;
	#end

	var eyes:FlxSprite;
	var trans:Character;
	var blackGame:FlxSprite;
	var blackHUD:FlxSprite;
	var blackOther:FlxSprite;
	var staticSprite:FlxSprite;
	var staticTimer:FlxTimer;
	var staticSound:flixel.sound.FlxSound;

	var hell:Bool;
	var floatTime:Float;
	/** El modchart del rival en el mundo (fase 1). */
	var worldStrums:Bool;
	var modded:Bool;
	var strumsReady:Bool;
	var strumX:Array<Float>;
	var strumY:Array<Float>;
	var assist:Bool;
	var wasBot:Bool;
	var firstPlay:Bool;

	var bloom:ErrorHandledRuntimeShader;
	var adjust:ErrorHandledRuntimeShader;

	override function create()
	{
		super.create();
		splashStyle = states.stages.objects.SonicSplashes.blood();
		hudFrame = 'hellbent/hud';
		play.songCard = false;
		firstPlay = !PlayState.seenCutscene;
		if (!firstPlay) play.skipCountdown = true; // StartScreen.lua: al reintentar, ni titulo ni espera
		hell = false;
		floatTime = 0;
		worldStrums = false;
		modded = false;
		strumsReady = false;
		assist = wasBot = false;

		// La muerte del mod es la de Lord X, la misma de Fate; el chart solo trae la musica.
		GameOverSubstate.characterName = 'fate-dead';
		GameOverSubstate.deathSoundName = 'fate/crushDeath';
		GameOverSubstate.loopSoundName = 'hellbent/gameOver';
		GameOverSubstate.endSoundName = 'hellbent/gameOverEnd';
		GameOverSubstate.custom = new states.stages.FateStage.FateGameOver();

		night = [still('GUARDIAN-N', -1000, -430), still('BG-N1', -1080, -430)];
		night[0].scrollFactor.set(0.7, 0.7);
		fires = [];
		for (i => x in [-1080.0, 900.0])
		{
			var fire:FlxSprite = animated('murofuego_3', x, -500, 'Símbolo 21', true);
			fire.flipX = i == 1;
			fires.push(fire);
		}
		for (spr in night.concat(fires)) add(spr);

		white = [];
		var layers:Array<{name:String, x:Float, scale:Float, scroll:Float}> = [
			{name: '4', x: -2450, scale: 1, scroll: 0.2}, {name: '3', x: -2520, scale: 0.9, scroll: 0.5},
			{name: '2', x: -2600, scale: 0.9, scroll: 0.7}, {name: '1', x: -2745, scale: 0.9, scroll: 1}
		];
		for (layer in layers)
		{
			var spr:FlxSprite = animated('hellbentnew', layer.x, -1310, layer.name, false);
			spr.scale.set(layer.scale, layer.scale);
			spr.scrollFactor.set(layer.scroll, layer.scroll);
			white.push(spr);
		}
		for (i => x in [-440.0, 850.0])
		{
			var flag:FlxSprite = animated('banderas', x, 550, 'bandera instancia 1', true);
			flag.scale.set(4, 4);
			flag.flipX = i == 1;
			white.push(flag);
		}
		for (spr in white)
		{
			spr.visible = false;
			add(spr);
		}

		addVideo();

		platforms = [still('plataformna', 440, 1250), still('plataformna', -950, 1200)];
		platforms[0].scale.set(0.45, 0.45);
		platforms[1].scale.set(0.55, 0.55);
		platforms[1].flipX = true;
		for (spr in platforms)
		{
			spr.visible = false;
			add(spr);
		}
	}

	function still(name:String, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(PATH + name));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function animated(name:String, x:Float, y:Float, prefix:String, loop:Bool):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas(PATH + name);
		spr.animation.addByPrefix('idle', prefix, 24, loop);
		spr.animation.play('idle');
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	/** El video del infierno: precargado y parado hasta "changeBG". */
	function addVideo()
	{
		#if VIDEOS_ALLOWED
		// el script dice (-3500, -1600), pero la clase de video del mod lo dibuja con el centro en (340, 560): medido en un video del
		// original con las plataformas de regla (25/12/2026). Asi el sol queda en medio y no se ve ningun borde.
		video = new FlxVideoSprite(-2540, -1060);
		video.volumeAdjust = 0;
		video.antialiasing = ClientPrefs.data.antialiasing;
		video.alpha = 0.0001;
		video.bitmap.onFormatSetup.add(function()
		{
			if (video == null || video.bitmap.bitmapData == null) return;
			video.scale.set(3, 3);
			video.updateHitbox();
		});
		add(video);
		if (!video.load(Paths.video('hellbent/hellbg'), [':no-audio', 'input-repeat=65535'])) video.visible = false;
		#end
	}

	override function createPost()
	{
		modded = !ClientPrefs.data.lowQuality && !Cards.on('purple') && !play.blockOn('purple');
		if (modded)
			for (note in play.unspawnNotes)
			{
				if (note.mustPress) continue;
				note.noteSplashData.disabled = true; // sus flechas estan en el mundo: sin salpicaduras de HUD
				note.multSpeed = 2;
				note.copyX = false;
				note.copyAlpha = false;
				note.alpha = 0.55;
				note.color = 0xFF707070; // brightness.frag del mod: mas oscuras
				note.scale.x *= 2;
				if (!note.isSustainNote) note.scale.y *= 2;
				note.updateHitbox();
				note.cameras = [camGame];
				note.scrollFactor.set(1, 1);
			}
		super.createPost();

		boyfriend.alpha = 0;
		var idle = dad.animation.getByName('idle');
		if (idle != null) idle.frameRate = 26; // fixedidle.lua

		eyes = animated('ojos', 0, 0, 'idle', false);
		eyes.animation.pause();
		eyes.cameras = [camOther];
		eyes.alpha = 0;
		add(eyes);

		blackGame = screenBlock(camGame, 0);
		add(blackGame);
		blackHUD = screenBlock(camHUD, 0);
		add(blackHUD);
		blackOther = screenBlock(camOther, 1);
		insert(members.indexOf(eyes), blackOther);

		trans = new Character(0, 0, 'hellbent-trans', false);
		trans.cameras = [camOther];
		trans.screenCenter();
		trans.alpha = 0.0001;
		trans.dance();
		add(trans);

		staticSprite = new FlxSprite();
		staticSprite.frames = Paths.getSparrowAtlas('hellbent/static');
		staticSprite.animation.addByPrefix('idle', 'staticFLASH', 24, true);
		staticSprite.animation.play('idle');
		staticSprite.setGraphicSize(FlxG.width, FlxG.height);
		staticSprite.updateHitbox();
		staticSprite.cameras = [camOther];
		staticSprite.alpha = 0.45;
		staticSprite.visible = false;
		add(staticSprite);

		play.addCharacterToList('hellbent-lordx', 1);
		play.addCharacterToList('hellbent-bf', 0);
		Paths.sound('hellbent/staticSound');
		SonicStartScreen.precache('hellbent/StartScreen');
		if (firstPlay && !play.replaying) SonicStartScreen.slide(play, 'hellbent/StartScreen');

		if (ClientPrefs.data.shaders)
		{
			bloom = play.createRuntimeShader('hellbent-brightness');
			adjust = play.createRuntimeShader('hellbent-colorAdjust');
			setBrightness(1, -0.2, 0.8);
			setAdjust(-38, -20, -46, -25);
			camGame.filters = [new ShaderFilter(bloom), new ShaderFilter(adjust)];
			camHUD.filters = [new ShaderFilter(adjust)];
		}
	}

	function screenBlock(cam:FlxCamera, alpha:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		spr.scale.set(FlxG.width * 4, FlxG.height * 4);
		spr.updateHitbox();
		spr.screenCenter();
		spr.scrollFactor.set();
		spr.cameras = [cam];
		spr.alpha = alpha;
		return spr;
	}

	function setBrightness(saturation:Float, brightness:Float, contrast:Float)
	{
		if (bloom == null) return;
		bloom.setFloat('saturation', saturation);
		bloom.setFloat('brightness', brightness);
		bloom.setFloat('contrast', contrast);
	}

	function setAdjust(hue:Float, saturation:Float, brightness:Float, contrast:Float)
	{
		if (adjust == null) return;
		adjust.setFloat('hue', hue);
		adjust.setFloat('saturation', saturation);
		adjust.setFloat('brightness', brightness);
		adjust.setFloat('contrast', contrast);
	}

	override function startSong()
	{
		FlxTween.tween(blackOther, {alpha: 0}, 2 / play.playbackRate);
	}

	// ---------------------------------------------------------------- las flechas (modchart.lua)
	/** La primera vez que existen los receptores: se guardan sus sitios normales y se colocan los del mod. */
	function setupStrums()
	{
		strumsReady = true;
		var all = play.strumLineNotes.members;
		strumX = [for (strum in all) strum.x];
		strumY = [for (strum in all) ClientPrefs.data.downScroll ? FlxG.height - 150 : 50];
		if (!modded) return;
		worldStrums = true;
		for (i => strum in play.opponentStrums.members)
		{
			strum.downScroll = true;
			strum.x = OPPONENT_X[i];
			strum.y = 900;
			strum.scale.x *= 2;
			strum.scale.y *= 2;
			strum.updateHitbox();
			strum.cameras = [camGame];
			strum.scrollFactor.set(1, 1);
		}
		for (i => strum in play.playerStrums.members) strum.x = PLAYER_X[i];
		// los receptores y las notas del rival, detras de la escalera, que los tapa (setObjectOrder('noteGroup', 3)); en el video no se ven
		play.remove(play.noteGroup, true);
		play.insert(play.members.indexOf(night[1]), play.noteGroup);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (!strumsReady && play.strumLineNotes.length >= 8) setupStrums();
		if (worldStrums)
			play.notes.forEachAlive(function(note:Note)
			{
				if (note.mustPress) return;
				var strum = play.opponentStrums.members[note.noteData];
				if (strum == null) return;
				var bend:Float = Math.abs(note.distance) / 5 - 1;
				var inner:Float = note.noteData == 1 || note.noteData == 2 ? 0.4 : 1;
				note.x = strum.x + (strum.width - note.width) / 2 - Math.pow(1.0225, bend) * inner * (note.noteData >= 2 ? -1 : 1);
				if (note.isSustainNote) note.angle = Math.pow(1.0125, bend) * inner * (note.noteData >= 2 ? 1 : -1);
				note.flipY = note.isSustainNote;
			});

		if (!hell) updateEyes();
		else
		{
			floatTime += elapsed * 1.5;
			dad.setPosition(-750 + Math.cos(floatTime + 0.5) * 25, 850 + Math.sin(floatTime + 0.5) * 50);
			platforms[1].setPosition(-1400 + Math.cos(floatTime + 0.5) * 25, 750 + Math.sin(floatTime + 0.5) * 50);
			boyfriend.setPosition(650 + Math.cos(floatTime) * 25, 1030 + Math.sin(floatTime) * 50);
			platforms[0].setPosition(-20 + Math.cos(floatTime) * 25, 750 + Math.sin(floatTime) * 50);
		}
	}

	/** fixedidle.lua: sentado, su vaiven empieza de nuevo en cada compas y va mas deprisa cuando la cancion acelera. */
	override function sectionHit()
	{
		super.sectionHit();
		if (hell || dad.getAnimationName() != 'idle' || dad.animation.curAnim == null) return;
		dad.animation.curAnim.frameRate = Math.floor(26 * Conductor.bpm / PlayState.SONG.bpm);
		dad.playAnim('idle', true);
	}

	function updateEyes()
	{
		if (eyes == null) return;
		eyes.alpha = blackHUD.alpha;
		eyes.visible = dad.getAnimationName() == 'idle';
		if (!eyes.visible) return;
		var zoom:Float = camGame.zoom;
		eyes.scale.set(zoom * 0.5, zoom * 0.5);
		if (dad.animation.curAnim != null && eyes.animation.curAnim != null)
			eyes.animation.curAnim.curFrame = dad.animation.curAnim.curFrame;
		eyes.setPosition((dad.x - 5 - camGame.scroll.x) * zoom + (FlxG.width / 2) * (1 - zoom),
			(dad.y + 145 - camGame.scroll.y) * zoom + (FlxG.height / 2) * (1 - zoom));
	}

	// ---------------------------------------------------------------- eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		switch (eventName)
		{
			case 'hellbentEvents':
				hellbentEvent(value1.trim());

			case 'static':
				if (!ClientPrefs.data.flashing) return;
				staticSprite.visible = true;
				// static.lua: un solo ruido a la vez, que se corta con la estatica (dura 16 s y hay 36 eventos seguidos)
				if (staticSound == null) staticSound = FlxG.sound.play(Paths.sound('hellbent/staticSound'), 0.05);
				if (staticTimer != null) staticTimer.cancel();
				staticTimer = new FlxTimer().start(0.15, function(_)
				{
					staticSprite.visible = false;
					if (staticSound != null) staticSound.stop();
					staticSound = null;
				});

			case 'Set customCamera Position':
				var pos:Array<String> = value2.split(',');
				var x:Float = Std.parseFloat(pos[0]);
				var y:Float = pos.length > 1 ? Std.parseFloat(pos[1]) : Math.NaN;
				if (Math.isNaN(x) || Math.isNaN(y)) return;
				if (value1.trim() == 'bf') bfCam.set(x, y);
				else dadCam.set(x, y);

			case 'exeProp':
				var on:Bool = value2.trim() == 'true';
				switch (value1)
				{
					case 'camZoomingMult': play.camZoomingMult = Std.parseFloat(value2);
					case 'camZoomingDecay': play.camZoomingDecay = Std.parseFloat(value2);
					case 'cpuAssist':
						if (on && !assist)
						{
							assist = true;
							wasBot = play.cpuControlled;
							play.cpuControlled = true;
						}
						else if (!on && assist)
						{
							assist = false;
							play.cpuControlled = wasBot;
						}
				}
		}
	}

	function hellbentEvent(what:String)
	{
		var beat:Float = Conductor.crochet / 250 / play.playbackRate;
		var icons:Array<FlxSprite> = hud != null ? [hud.iconBF, hud.iconOpp] : [];
		inline function lightsOn()
		{
			for (icon in icons)
			{
				FlxTween.cancelTweensOf(icon, ['alpha']);
				icon.alpha = 1;
			}
			FlxTween.cancelTweensOf(blackHUD);
			blackHUD.alpha = 0;
		}
		switch (what)
		{
			case 'blackout':
				FlxTween.cancelTweensOf(blackHUD);
				FlxTween.tween(blackHUD, {alpha: 1}, beat);
				for (icon in icons) FlxTween.tween(icon, {alpha: 0}, beat);

			case 'lessdark':
				lightsOn();
				if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 1, null, true);
				setAdjust(-38, -10, -23, -17);
				setBrightness(1, -0.1, 0.9);

			case 'startwhite':
				lightsOn();
				if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 1, null, true);
				camGame.filters = [];
				camHUD.filters = [];
				play.defaultCamZoom = camGame.zoom = ogZoom = 0.25;
				for (spr in night) spr.visible = false;
				for (spr in white) spr.visible = true;
				if (worldStrums) // detras de la escalera nueva (setObjectOrder('noteGroup', 7))
				{
					play.remove(play.noteGroup, true);
					play.insert(play.members.indexOf(white[1]), play.noteGroup);
				}
				// los muros de fuego, mas arriba y mas juntos, entre la capa de delante y las demas
				for (i => fire in fires)
				{
					fire.y -= 750;
					fire.x += i == 0 ? 350 : -350;
					play.remove(fire, true);
					play.insert(play.members.indexOf(white[3]), fire);
				}

			case 'scaryyy':
				if (eyes != null)
				{
					play.remove(eyes, true);
					eyes.destroy();
					eyes = null;
				}
				camGame.alpha = 0;
				camHUD.alpha = 0;
				trans.alpha = 1;
				new FlxTimer().start(Conductor.crochet / 500 / play.playbackRate, function(_)
				{
					if (trans != null) trans.alpha = 0.0001;
				});

			case 'fucklol':
				trans.alpha = 1;
				trans.idleSuffix = '-alt';
				trans.recalculateDanceIdle();
				trans.dance();
				// las flechas del jugador vuelven a entrar desde fuera
				if (strumsReady && !Cards.on('purple'))
					for (i => strum in play.playerStrums.members)
					{
						var home:Float = strumY[4 + i];
						strum.y = ClientPrefs.data.downScroll ? FlxG.height : -strum.height;
						FlxTween.tween(strum, {y: home}, (1.5 + 0.2 * i) / play.playbackRate, {ease: FlxEase.cubeOut});
					}

			case 'changeBG':
				toHell();

			case 'noteposs':
				if (!modded || !strumsReady) return;
				for (i => strum in play.strumLineNotes.members)
					FlxTween.tween(strum, {x: strumX[i]}, (2 - 0.065 * (i % 4)) / play.playbackRate, {ease: FlxEase.cubeInOut});

			case 'middlebb':
				if (!modded || !strumsReady) return;
				for (i => strum in play.opponentStrums.members)
					FlxTween.tween(strum, {x: -1000}, (2 + 0.5 * i) / play.playbackRate, {ease: FlxEase.cubeInOut});
				for (i => strum in play.playerStrums.members)
					FlxTween.tween(strum, {x: PLAYER_X[i]}, (2 + 0.5 * i) / play.playbackRate, {ease: FlxEase.cubeInOut});

			case 'fadeout':
				FlxTween.tween(camHUD, {alpha: 0}, 1 / play.playbackRate);
				FlxTween.tween(blackGame, {alpha: 1}, 1 / play.playbackRate);
		}
	}

	/** "changeBG": el infierno. */
	function toHell()
	{
		hell = true;
		camGame.alpha = 1;
		camHUD.alpha = 1;
		FlxTween.cancelTweensOf(blackHUD);
		FlxTween.tween(blackHUD, {alpha: 0}, Conductor.crochet / 250 / play.playbackRate);
		if (hud != null)
			for (icon in [hud.iconBF, hud.iconOpp]) FlxTween.tween(icon, {alpha: 1}, Conductor.crochet / 250 / play.playbackRate);
		play.remove(trans, true);
		for (spr in night.concat(fires).concat(white)) spr.visible = false;
		for (spr in platforms) spr.visible = true;
		#if VIDEOS_ALLOWED
		if (video != null && video.visible)
		{
			video.alpha = 1;
			video.play();
		}
		#end
		boyfriend.alpha = 1;
		play.triggerEvent('Change Character', 'dad', 'hellbent-lordx', Conductor.songPosition);
		play.triggerEvent('Change Character', 'bf', 'hellbent-bf', Conductor.songPosition);
		dad.setPosition(-700, 960);
		boyfriend.setPosition(650, 1100);
		if (worldStrums) backToHUD();
		hellCamera();
	}

	/**
	 * La camara del infierno. No esta en ningun script del mod: la cambia el motor dentro de su exe (GameplayCamera.onEvent,
	 * "hellbentEvents" con "changeBG"). El sitio de BF lo pone justo despues el chart ("Set customCamera Position").
	 */
	function hellCamera()
	{
		bfCam.set(-80, 1100);
		dadCam.set(-80, 1100);
		middleCam.y = 1000;
		ogZoom = 0.75;
		restZoom();
		if (offsetTween != null) offsetTween.cancel();
		camGame.targetOffset.set();
		camFollow.setPosition(bfCam.x + 350, bfCam.y);
		camGame.zoom = 0.75;
		camGame.snapToTarget();
		camGame.targetOffset.set(350, 80);
	}

	/** El rival deja el mundo: sus flechas vuelven al HUD, pequenas y fuera de la pantalla (entran con "noteposs"), por detras de la barra. */
	function backToHUD()
	{
		worldStrums = false;
		for (i => strum in play.opponentStrums.members)
		{
			strum.downScroll = ClientPrefs.data.downScroll;
			strum.scale.x *= 0.5;
			strum.scale.y *= 0.5;
			strum.updateHitbox();
			strum.cameras = [camHUD];
			strum.scrollFactor.set();
			strum.x = -500;
			strum.y = strumY[i];
		}
		var fix = function(note:Note)
		{
			if (note.mustPress) return;
			note.multSpeed = 1;
			note.copyX = note.copyAlpha = true; // el 0,35 de su modchart.lua lo pisa el motor: en el video son opacas
			note.color = FlxColor.WHITE;
			note.angle = 0;
			note.flipY = note.isSustainNote && ClientPrefs.data.downScroll;
			note.scale.x *= 0.5;
			if (!note.isSustainNote) note.scale.y *= 0.5;
			note.updateHitbox();
			note.cameras = [camHUD];
			note.scrollFactor.set();
		};
		for (note in play.unspawnNotes) fix(note);
		play.notes.forEachAlive(fix);
		play.remove(play.noteGroup, true);
		play.insert(play.members.indexOf(play.dadGroup), play.noteGroup);
	}

	// ---------------------------------------------------------------- pausa y final
	override function openSubState(SubState:flixel.FlxSubState)
	{
		if (Std.isOfType(SubState, GameOverSubstate))
		{
			camGame.filters = []; // el bloom de la cancion no sigue en la muerte
			if (staticSound != null) staticSound.stop(); // ni el ruido: su temporizador se queda parado
			staticSound = null;
		}
		if (staticSound != null) staticSound.pause(); // en la pausa tampoco
		#if VIDEOS_ALLOWED
		if (video != null && video.visible && hell)
		{
			if (Std.isOfType(SubState, GameOverSubstate))
			{
				video.stop();
				video.visible = false;
			}
			else video.pause();
		}
		#end
	}

	override function closeSubState()
	{
		if (staticSound != null) staticSound.resume();
		#if VIDEOS_ALLOWED
		if (video != null && video.visible && hell) video.resume();
		#end
	}

	override function destroy()
	{
		#if VIDEOS_ALLOWED
		video = null;
		#end
		super.destroy();
	}
}
