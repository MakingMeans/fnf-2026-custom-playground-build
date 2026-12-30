package states.stages;

import flixel.sound.FlxSound;
import objects.Note;
import objects.VideoSprite;
import openfl.filters.ShaderFilter;
import shaders.BrightnessContrastShader;
import shaders.OldTVShader;
import shaders.VCRBorderShader;
import shaders.VCRMario85Shader;
import states.stages.objects.LazyCharacters;
import substates.GameOverCustom;
import substates.GameOverSubstate;
#if hxvlc
import hxvlc.flixel.FlxVideoSprite;
#end

/**
 * Abandoned (Mario's Madness V2), escenario "wetworld". Port de su PlayState.hx ("Triggers Abandoned", la inundación, la
 * intro con el televisor rojo y el game over de Greenio).
 *
 *  - Fuente de un castillo en 2D (tres capas) que a los 106,7 s (disparador 10) pasa a 3D: tres capas nuevas y los dos
 *    personajes cambian a su versión 3D (LazyCharacters: se cargan antes en otro hilo). En el turno de BF, la capa de
 *    delante (adelante) y BF se ven; en el de Luigi, se funden (sectionHit del mod, 0,13 s).
 *  - Inundación (disparador 0 la sube, 1 y 2 la paran): el agua (camEst) sube 90 px/s desde abajo y, ya por encima de
 *    y = 660, quita vida; al subir, la música baja y entra `instALT` (la pista ahogada). Cada Water Note acertada la baja
 *    100 px (60 en el mod). La vida que quita sigue el mismo reparto del mod, ajustado por la carta roja (healthLoss).
 *  - Intro (camEst, 0 a 11,7 s): pantalla negra con el televisor rojo y estática que se acerca (zoom 0,5 a 1); HUD oculto
 *    hasta los 12,8 s. La primera vez, antes, el video abandoncut (19,1 s; la cuenta empieza a los 18,4 s), saltable
 *    manteniendo Esquivar.
 *  - Colores: BrightnessContrast en la cámara del juego (disparadores 5 y 6 lo oscurecen y le suben el contraste) y, con
 *    shaders activados, VCRMario85 + OldTV + VCRBorder en las tres cámaras (el orden del mod).
 *  - Luigi se ríe (disparador 9, 'laugh'), parpadeos rojos, niebla, ventana de aviso (7 y 8) y, en los pulsos 228 a 248, el
 *    vídeo luigifuckingdies encima, multiplicado.
 *  - Game over: el de Greenio (la cara sin rostro que crece durante 35 s; ENTER reintenta antes) con el brillo a 1.
 *  - Sin cuenta atrás (la canción empieza ya) y sin GF (la del mod no se veía).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class WetWorldStage extends MarioStage
{
	static inline var IMAGES:String = 'abandoned/';
	/** El mod arrancaba la cuenta a los 18,4 s del video de entrada. */
	static inline var INTRO_COUNTDOWN_AT:Float = 18.4;
	static inline var INTRO_VIDEO:String = 'abandoned/abandoncut';
	static inline var DIES_VIDEO:String = 'abandoned/luigifuckingdies';

	var contrast:BrightnessContrastShader;
	var oldTv:OldTVShader;
	var vcr:VCRMario85Shader;
	/** Los filtros de la cámara del juego, que en el mod siguen puestos en el game over (PlayState los quita al morir). */
	public var gameFilters:Array<openfl.filters.BitmapFilter>;

	var wall:BGSprite;
	var middle:BGSprite;
	var wall3d:BGSprite;
	var middle3d:BGSprite;
	var front3d:BGSprite;
	var front:BGSprite;
	var fog:BGSprite;
	var flood:BGSprite;
	var blackBar:FlxSprite;
	var tvStatic:BGSprite;
	var tvImage:BGSprite;
	var tv:BGSprite;
	var laugh:BGSprite;
	var redStat:BGSprite;
	var warning:BGSprite;

	var flooding:Bool;
	var instAlt:FlxSound;
	var instAltPlaying:Bool;
	var lazyChars:LazyCharacters;
	var started:Bool;
	#if VIDEOS_ALLOWED
	var introVideo:VideoSprite;
	var introTimer:FlxTimer;
	#end
	#if hxvlc
	var diesVideo:FlxVideoSprite;
	#end

	override function create()
	{
		super.create();
		// stages/wetworld.json del mod: boyfriend [1070, 120, 1020, 300, 0.7, 30], opponent [300, 60, 450, 50, 1.2, 30]
		setCameraPoints([1020, 300, 0.7, 30], [450, 50, 1.2, 30]);
		songAuthor = 'TheWAHBox ft. FriedFrick';
		play.skipCountdown = true; // el mod: noCount
		// el video de entrada: la primera vez (en el mod, "isWarp && !seenCutscene"), no al reintentar ni empezando a mitad
		if (!PlayState.seenCutscene && PlayState.startOnTime <= 0) setStartCallback(startIntro);
		GameOverSubstate.custom = new WetWorldGameOver(this);
		GameOverSubstate.deathSoundName = 'abandoned/fnf_loss_sfx2';
		GameOverSubstate.loopSoundName = '';
		GameOverSubstate.endSoundName = 'mario_madness/gameOverEndNew';
		Paths.forceGPUCaching = true; // atlas de hasta 8192 px: solo en la gráfica
		flooding = false;
		instAltPlaying = false;
		started = false;

		// capas 2D (delante de todo lo demás, la de más atrás va primero) y capas 3D, escondidas hasta el disparador 10
		wall = layer('Wall and buildings', -620, 0.75);
		middle = layer('Middle', -620, 0.75);
		wall3d = layer('fondo', -600, 1.5);
		middle3d = layer('atras', -600, 1.5);
		front3d = layer('adelante', -600, 1.5);
		front = layer('Front BG', -620, 0.75);
		for (spr in [wall3d, middle3d, front3d]) spr.visible = false;
		add(wall);
		add(middle);
		add(wall3d);
		add(middle3d);

		// camEst: niebla, agua, pantalla negra, televisor rojo, la risa de Luigi y el rojo
		fog = new BGSprite(IMAGES + 'fog', 0, 0, 1, 1);
		fog.cameras = [camEst];
		fog.alpha = 0;
		fog.screenCenter();
		add(fog);

		flood = new BGSprite(IMAGES + 'Flood_Assets', 0, 720, 1, 1, ['water overlay'], true);
		flood.cameras = [camEst];
		flood.alpha = 0.7;
		add(flood);
		play.blockCounter = function(n:Int) lowerWater(n * 2); // bloque amarillo: como dos Water Notes

		blackBar = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		blackBar.scale.set(FlxG.width * 10, FlxG.height * 10);
		blackBar.updateHitbox();
		blackBar.screenCenter();
		blackBar.scrollFactor.set();
		blackBar.cameras = [camEst];
		add(blackBar);

		tvStatic = new BGSprite(IMAGES + 'Abandoned_Intro_Assets2', 0, 0, 1, 1, ['StaticFinal'], true);
		tvStatic.cameras = [camEst];
		tvStatic.screenCenter();
		tvStatic.alpha = 0;
		tvStatic.animation.addByIndices('justStat', 'StaticFinal', [1, 3, 5, 7, 9, 11, 13, 15, 17, 19], '', 24, true);
		add(tvStatic);

		tvImage = new BGSprite(IMAGES + 'Abandoned_Intro_Assets2', 0, 0, 1, 1, ['StaticFinal'], true);
		tvImage.cameras = [camEst];
		tvImage.screenCenter();
		tvImage.alpha = 0;
		tvImage.animation.addByIndices('justImg', 'StaticFinal', [0, 0], '', 12, true);

		tv = new BGSprite(IMAGES + 'Abandoned_Intro_Assets2', 0, 0, 1, 1, ['TV'], true);
		tv.cameras = [camEst];
		tv.screenCenter();
		tv.alpha = 0;
		tv.x -= 210;
		tv.y -= 135;
		add(tv);

		laugh = new BGSprite(IMAGES + 'Fountain_Luigi_2D_Laugh', 0, 0, 1, 1, ['laugh'], false);
		laugh.animation.addByPrefix('laugh', 'laugh', 24, false);
		laugh.cameras = [camEst];
		laugh.screenCenter();
		laugh.y += 50;
		laugh.alpha = 0.00001;
		add(laugh);

		redStat = new BGSprite(IMAGES + 'redstatic', 0, 0, 1, 1, ['red static'], true);
		redStat.cameras = [camEst];
		redStat.alpha = 0;
		add(redStat);

		warning = new BGSprite(IMAGES + 'popup', 0, 0, 1, 1);
		warning.scale.set(0.7, 0.7);
		warning.cameras = [camHUD];
		warning.alpha = 0;
		warning.screenCenter();

		Paths.sound(IMAGES + 'waterswitch');
	}

	/** Capa de fondo: x -800 y la y dada, a la escala dada. */
	function layer(name:String, y:Float, scale:Float):BGSprite
	{
		var spr:BGSprite = new BGSprite(IMAGES + name, -800, y, 1, 1);
		spr.setGraphicSize(Std.int(spr.width * scale));
		spr.updateHitbox();
		return spr;
	}

	override function createPost()
	{
		super.createPost();
		// la capa de delante, entre Luigi y BF
		addBehindBF(front3d);
		addBehindBF(front);
		camHUD.alpha = 0; // noHUD del mod: hasta el "Ocultar HUD 2" de los 12,8 s

		for (note in unspawnNotes)
		{
			if (note.noteType != 'Water Note') continue;
			note.texture = IMAGES + 'waterMario_NOTE_assets';
			note.noAnimation = true;
		}

		instAlt = new FlxSound().loadEmbedded(Paths.sound(IMAGES + 'instALT'));
		instAlt.volume = 0;
		FlxG.sound.list.add(instAlt);

		if (ClientPrefs.data.shaders)
		{
			vcr = new VCRMario85Shader();
			oldTv = new OldTVShader();
			var vcrFilter:ShaderFilter = new ShaderFilter(vcr);
			var oldFilter:ShaderFilter = new ShaderFilter(oldTv);
			var border:ShaderFilter = new ShaderFilter(new VCRBorderShader());
			for (cam in [camGame, camEst, camHUD])
			{
				MarioStage.setCameraFilter(cam, vcrFilter, true);
				MarioStage.setCameraFilter(cam, oldFilter, true);
				MarioStage.setCameraFilter(cam, border, true);
			}
		}
		// el contraste va el primero, solo en la cámara del juego, y se queda aunque no haya shaders
		contrast = new BrightnessContrastShader();
		var list:Array<openfl.filters.BitmapFilter> = [new ShaderFilter(contrast)];
		if (camGame.filters != null) list = list.concat(camGame.filters);
		camGame.filters = gameFilters = list;

		lazyChars = LazyCharacters.create(play);
		#if hxvlc
		var path:String = Paths.video(DIES_VIDEO);
		if (sys.FileSystem.exists(path))
		{
			diesVideo = new FlxVideoSprite(300, 100);
			diesVideo.load(path);
			diesVideo.scale.set(2, 2);
			diesVideo.blend = MULTIPLY;
			diesVideo.alpha = 0;
			diesVideo.cameras = [camOther];
			add(diesVideo);
		}
		#end
	}

	override function startSong()
	{
		started = true;
		// la intro (el mod, al empezar la canción): el zoom de camEst y el televisor, que aparecen en 10 s
		camEst.zoom = 0.5;
		eventTweens.push(FlxTween.tween(camEst, {zoom: 1}, 12, {ease: FlxEase.quadInOut}));
		eventTweens.push(FlxTween.tween(tv, {alpha: 1}, 10, {ease: FlxEase.quadInOut}));
		if (ClientPrefs.data.flashing)
			eventTweens.push(FlxTween.tween(tvStatic, {alpha: 1}, 10, {ease: FlxEase.quadInOut}));
		else
		{
			tvStatic.animation.play('justStat');
			add(tvImage);
			tvImage.animation.play('justImg');
			eventTweens.push(FlxTween.tween(tvImage, {alpha: 0.6}, 10, {ease: FlxEase.quadInOut}));
			eventTweens.push(FlxTween.tween(tvStatic, {alpha: 0.6}, 10, {ease: FlxEase.quadInOut}));
		}
		instAlt.play();
		instAltPlaying = true;
	}

	// ------------------------------------------------------------------ video de entrada
	/** abandoncut: encima de todo en camOther; la canción empieza debajo a los 18,4 s, o ya si se salta. */
	function startIntro()
	{
		play.inCutscene = true;
		#if VIDEOS_ALLOWED
		var path:String = Paths.video(INTRO_VIDEO);
		if (sys.FileSystem.exists(path))
		{
			introVideo = new VideoSprite(path, false, true);
			introVideo.cameras = [camOther];
			introVideo.videoSprite.bitmap.rate = play.playbackRate;
			introVideo.finishCallback = introVideo.onSkip = beginSong;
			add(introVideo);
			introVideo.play();
			introTimer = new FlxTimer().start(INTRO_COUNTDOWN_AT / play.playbackRate, function(_) beginSong());
			return;
		}
		trace('abandoned: no esta videos/$INTRO_VIDEO.mp4');
		#end
		beginSong();
	}

	/** Arranca la canción (una sola vez, la llame quien la llame primero). */
	function beginSong()
	{
		#if VIDEOS_ALLOWED
		if (introTimer != null) introTimer.cancel();
		introTimer = null;
		#end
		if (play.startedCountdown) return;
		startCountdown();
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (instAlt != null) instAlt.pause();
		#if VIDEOS_ALLOWED
		if (introVideo != null) introVideo.pause();
		#end
		#if hxvlc
		if (diesVideo != null) diesVideo.pause();
		#end
	}

	override function closeSubState()
	{
		super.closeSubState();
		if (instAlt != null && instAltPlaying) instAlt.resume();
		#if VIDEOS_ALLOWED
		if (introVideo != null) introVideo.resume();
		#end
		#if hxvlc
		if (diesVideo != null && diesVideo.alpha > 0) diesVideo.resume();
		#end
	}

	// ------------------------------------------------------------------ cada fotograma
	override function updatePost(elapsed:Float)
	{
		if (lazyChars != null) lazyChars.update();
		tickShaders(elapsed);
		if (flood != null) updateFlood(elapsed);
		if (started && instAlt != null) syncInstAlt();
	}

	/** Los shaders que se mueven con el tiempo (también durante el game over, que los llama él). */
	public function tickShaders(elapsed:Float)
	{
		if (vcr != null) vcr.update(elapsed);
		if (oldTv != null) oldTv.update(elapsed);
	}

	/** La inundación del mod: quita vida y cambia el reparto de música entre Inst, voces e instALT. */
	function updateFlood(elapsed:Float)
	{
		var frames:Float = 60 * elapsed;
		if (flooding)
		{
			if (flood.y < 660 && !backend.Cards.on('blue')) // carta azul: el agua tapa, pero no quita vida (el, 26/12/2026)
				play.health -= (((((flood.y + 90) / 750) - 1) * -1) / 160) * frames * play.healthLoss;
			if (flood.y >= -90) flood.y -= 1.5 * frames;
		}
		if (flood.y > 720) flood.y = 720;
		if (!play.endingSong && !play.isDead) play.trackGauge(FlxMath.bound((720 - flood.y) / 7.2, 0, 100)); // cuanto tapa (mision 'gauge')

		if (flood.y < 390)
		{
			var under:Float = (flood.y + 90) / 480;
			instAlt.volume = 1 - under;
			FlxG.sound.music.volume = under;
			if (play.vocals != null) play.vocals.volume = 0.5 + (flood.y + 90) / 960;
		}
		else
		{
			instAlt.volume = 0;
			FlxG.sound.music.volume = 1;
		}
	}

	/** instALT sigue a la canción (si se desvía más de 100 ms, se recoloca, como Psych con las voces). */
	function syncInstAlt()
	{
		if (!instAltPlaying || play.endingSong || play.paused) return;
		if (Math.abs(instAlt.time - Conductor.songPosition) > 100 * play.playbackRate && Conductor.songPosition > 0)
			instAlt.time = Conductor.songPosition;
		instAlt.pitch = play.playbackRate;
	}

	// ------------------------------------------------------------------ el turno de cada uno
	override function beatHit()
	{
		super.beatHit();
		var section = currentSection();
		if (section != null) fadeFront(section.mustHitSection);

		// el vídeo de Luigi muriendo (curBeat 228 a 248), multiplicado encima de todo
		#if hxvlc
		if (diesVideo != null)
		{
			if (curBeat == 228)
			{
				diesVideo.play();
				eventTweens.push(FlxTween.tween(diesVideo, {alpha: 0.6}, 2, {ease: FlxEase.quadInOut}));
			}
			else if (curBeat == 248)
				eventTweens.push(FlxTween.tween(diesVideo, {alpha: 0}, 2.2, {ease: FlxEase.quadInOut}));
		}
		#end
	}

	/** En el turno de BF, la capa de delante y BF se ven; en el de Luigi se funden. */
	function fadeFront(bfTurn:Bool)
	{
		var alpha:Float = bfTurn ? 1 : 0;
		for (obj in [cast(front, FlxSprite), cast(front3d, FlxSprite), cast(play.boyfriend, FlxSprite)])
			eventTweens.push(FlxTween.tween(obj, {alpha: alpha}, 0.13));
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName == LazyCharacters.EVENT)
		{
			if (lazyChars != null) lazyChars.change(value1, value2, strumTime);
			return;
		}
		switch (eventName)
		{
			case 'Triggers Universal':
				abandonedTrigger(MarioStage.parseNum(value1));
			case 'setProperty':
				// el chart llama "blackBarThingie.alpha" a la pantalla negra
				if (value1 == 'blackBarThingie.alpha') blackBar.alpha = MarioStage.parseNum(value2);
			default:
				super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		}
	}

	function flash()
	{
		camGame.flash(ClientPrefs.data.flashing ? FlxColor.WHITE : FlxColor.RED, 0.5);
	}

	/** "Triggers Abandoned" del mod. */
	function abandonedTrigger(trigger:Float)
	{
		switch (trigger)
		{
			case 0:
				flooding = true;
			case 1:
				flooding = false;
				eventTweens.push(FlxTween.tween(flood, {y: 720}, 3, {ease: FlxEase.quadInOut, onComplete: function(_) flood.y = 720}));
			case 2:
				flooding = false;
			case 3:
				eventTweens.push(FlxTween.tween(flood, {y: flood.y - 120}, 0.25, {ease: FlxEase.quadOut}));
				if (play.dad.hasAnimation('Hey'))
				{
					play.dad.playAnim('Hey', true);
					play.dad.specialAnim = true;
				}
			case 3.5:
				eventTweens.push(FlxTween.tween(flood, {y: flood.y - 400}, 0.7, {ease: FlxEase.quadInOut}));
			case 4:
				eventTweens.push(FlxTween.tween(redStat, {alpha: 0.8}, 0.4, {ease: FlxEase.quadIn}));
			case 5:
				// fuera la tele; el rojo se come la pantalla y, al destello, el juego a oscuras y con contraste
				for (spr in [tv, tvStatic, tvImage])
					eventTweens.push(FlxTween.tween(spr, {alpha: 0}, 1.1, {ease: FlxEase.quadInOut}));
				eventTweens.push(FlxTween.tween(redStat, {alpha: 0.8}, 1.1, {ease: FlxEase.quadInOut, onComplete: function(_)
				{
					flash();
					blackBar.alpha = 0;
					redStat.alpha = 0;
					contrast.brightness = 0.3;
					contrast.contrast = 2.0;
				}}));
			case 6:
				for (spr in [tv, tvStatic, tvImage]) spr.visible = false;
				eventTweens.push(FlxTween.tween(redStat, {alpha: 0.8}, 0.4, {ease: FlxEase.quadInOut, onComplete: function(_)
				{
					flash();
					redStat.alpha = 0;
					contrast.brightness = 0.8;
					contrast.contrast = 1.0;
				}}));
			case 7:
				add(warning);
				eventTweens.push(FlxTween.tween(warning, {alpha: 1}, 0.5));
			case 8:
				eventTweens.push(FlxTween.tween(warning, {alpha: 0}, 1, {ease: FlxEase.quadInOut}));
			case 9:
				// Luigi sube riéndose y todo se va a negro
				var rest:Float = laugh.y;
				laugh.y += 500;
				laugh.alpha = 1;
				eventTweens.push(FlxTween.tween(laugh, {y: rest}, 2, {ease: FlxEase.expoOut}));
				eventTweens.push(FlxTween.tween(blackBar, {alpha: 1}, 1));
				laugh.animation.play('laugh');
			case 10:
				// las capas 3D y, con el evento de LazyCharacters, Luigi y BF en 3D
				wall3d.visible = middle3d.visible = front3d.visible = true;
				front.visible = false;
				flash();
				redStat.alpha = 0;
				laugh.alpha = 0;
				blackBar.alpha = 0;
			case 11:
				eventTweens.push(FlxTween.tween(fog, {alpha: 0.9}, 0.5));
			case 12:
				fog.alpha = 0;
			case 13:
				eventTweens.push(FlxTween.tween(blackBar, {alpha: 1}, 0.45, {ease: FlxEase.quadIn}));
				eventTweens.push(FlxTween.tween(redStat, {alpha: 0.8}, 0.45, {ease: FlxEase.quadIn}));
			case 14:
				var seconds:Float = 24 * (1 / (Conductor.bpm / 60));
				eventTweens.push(FlxTween.tween(blackBar, {alpha: 1}, seconds));
				eventTweens.push(FlxTween.tween(camHUD, {alpha: 0}, seconds));
			case 15:
				if (ClientPrefs.data.flashing) redStat.alpha = 0;
			case 16:
				if (ClientPrefs.data.flashing) redStat.alpha = 0.8;
			case 17:
				// Luigi flota (el mod lo hace con dadGroup)
				extraTween.push(FlxTween.tween(play.dadGroup, {y: play.dadGroup.y - 100}, 8, {ease: FlxEase.quadInOut, type: PINGPONG}));
		}
	}

	// ------------------------------------------------------------------ notas
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (note.noteType != 'Water Note') return;
		lowerWater();
	}

	/** Lo que baja una Water Note, en px. En el mod, 60: ni sin fallar una se libraba la pantalla de quedar entera bajo el agua, y la mision del
		nodo (24/12/2026) pide que no la cubra casi toda. */
	static inline final WATER_NOTE:Float = 100;

	function lowerWater(times:Int = 1)
	{
		eventTweens.push(FlxTween.tween(flood, {y: flood.y + WATER_NOTE * times}, 0.35, {ease: FlxEase.quadInOut}));
		FlxG.sound.play(Paths.sound(IMAGES + 'waterswitch'));
	}

	/** El rival quita vida al cantar (el usuario, 30/12/2026), sin matar por si solo: de quien ahoga ya se encarga el agua. Lo paran la carta y el bloque azules. */
	static inline final DRAIN:Float = 0.015;
	static inline final DRAIN_FLOOR:Float = 0.4;

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (note.isSustainNote || play.isDead || play.endingSong) return;
		if (play.health - DRAIN >= DRAIN_FLOOR || play.blockOn('blue')) play.drainHealth(DRAIN);
	}

	/** Una Water Note que se escapa. El agua es el contador de esta cancion (24/12/2026): con la carta amarilla, la mitad la bajan igual. */
	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		if (note.noteType == 'Water Note' && backend.Cards.on('yellow') && backend.CardLife.roll() == 0) lowerWater();
	}

	/** El game over le devuelve su brillo al juego (el mod) y para la pista ahogada. */
	public function onDeath()
	{
		if (contrast != null)
		{
			contrast.brightness = 1;
			contrast.contrast = 1;
		}
		if (instAlt != null) instAlt.stop();
		instAltPlaying = false;
	}

	override function destroy()
	{
		Paths.forceGPUCaching = false;
		if (lazyChars != null) lazyChars.destroy();
		if (instAlt != null)
		{
			FlxG.sound.list.remove(instAlt, true);
			instAlt.destroy();
		}
		#if VIDEOS_ALLOWED
		introVideo = null; // lo destruye el estado con los demás miembros
		#end
		super.destroy();
	}
}

/**
 * Game over de Abandoned (GameOverSubstate.hx del mod: el de Greenio, también el de Promotion): BF no sale; una cara sin
 * rostro (sprite 'faceless hang') crece despacio durante 35 s con "greenioover" de fondo y, al llegar a 1 s, da el susto
 * ('scare') y la canción se reinicia sola. ENTER reintenta antes, como siempre.
 */
@:access(substates.GameOverSubstate)
class WetWorldGameOver extends GameOverCustom
{
	var stage:WetWorldStage;
	var faceless:FlxSprite;
	var seconds:Int;
	var clock:Float;

	public function new(stage:WetWorldStage)
	{
		super();
		this.stage = stage;
		autoLoop = false;
		endFadeDelay = 0.7; // endFadeTime 2 del mod: 35 % de espera y 65 % de fundido
		endFadeTime = 1.3;
	}

	override function create()
	{
		stage.onDeath();
		sub.boyfriend.visible = false;
		FlxG.camera.target = null;
		FlxG.camera.scroll.set();
		FlxG.camera.zoom = 0.8;
		FlxG.camera.filters = stage.gameFilters;

		faceless = new FlxSprite();
		faceless.frames = Paths.getSparrowAtlas('abandoned/Greenio_GameOver_Assets');
		faceless.animation.addByPrefix('hang', 'faceless hang', 24, true);
		faceless.animation.addByPrefix('scare', 'faceless scare', 24, false);
		faceless.animation.play('hang');
		faceless.scale.set(0.5, 0.5);
		faceless.updateHitbox();
		faceless.screenCenter();
		faceless.alpha = 0;
		sub.add(faceless);
		seconds = 35;
		clock = 0;
	}

	override function update(elapsed:Float)
	{
		stage.tickShaders(elapsed);
		clock += elapsed;
		while (clock >= 1 && seconds > 0 && !sub.isEnding)
		{
			clock -= 1;
			seconds--;
			tick();
		}
	}

	/** timerlook() del mod, una vez por segundo. */
	function tick()
	{
		switch (seconds)
		{
			case 34:
				FlxG.sound.playMusic(Paths.music('abandoned/greenioover'), 1);
			case 30:
				FlxTween.tween(faceless, {alpha: 0.75}, 25);
				FlxTween.tween(faceless.scale, {x: 1.2, y: 1.2}, 25);
			case 1:
				faceless.animation.play('scare');
				faceless.updateHitbox();
				faceless.screenCenter();
				faceless.scale.set(1, 1);
				faceless.y += 70;
				faceless.x += 80;
				new FlxTimer().start(0.373, function(_)
				{
					faceless.alpha = 0;
					MusicBeatState.resetState();
				});
		}
	}
}
