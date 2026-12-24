package states.stages;

import objects.VideoSprite;

/**
 * Fantasy Girl 01 (Hatsune Miku: Project Funkin, escenario concert): BF contra Miku en el concierto, y tres canciones suyas
 * por el medio, cada una con su Miku y su fondo (stages/concert.lua):
 *  - The World Is Mine (78,3 s, "TWIM"), Rolling Girl (107,4 s, "RG") y Triple Baka (155,6 s, "TB"), con Teto y Neru.
 *  - Con el evento "camera", la camara cambia de zoom segun quien canta y se asoma mas hacia BF.
 *  - Nuestro (W9, 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md): en los estribillos, **palmas con ESPACIO** (SpaceNotes, las de Execution Clap) donde
 *    suena la caja (medida con .claude/lineas/mundos/palmas.py): una en cada compas y, en uno de cada dos, dos.
 *  - Intro en video la primera vez (en el mod, solo en modo historia; aqui como en los demas ports). Se salta con ESPACIO.
 */
@:access(states.PlayState)
class FantasyGirlStage extends ConcertStage
{
	static inline final INTRO:String = 'project-funkin/intro';
	static inline final ZOOM_TIME:Float = 0.5;

	/** El compas (de cuatro tiempos de 600 ms), los estribillos en compases (desde, hasta) y donde cae la caja dentro de uno. */
	static inline final BAR:Float = 2400;
	static final CHORUS:Array<Array<Int>> = [[19, 28], [36, 42], [65, 73], [78, 82]];
	static inline final CLAP:Float = 1950;
	static inline final CLAP_EXTRA:Float = 750;
	var claps:states.stages.objects.SpaceNotes;

	var effect:FlxSprite;
	var scream:FlxSprite;
	var teto:FlxSprite;
	var neru:FlxSprite;
	var flashSprite:FlxSprite;
	var startBlack:FlxSprite;

	/** Lo de cada escenario, ademas del concierto (se enciende y se apaga entero). */
	var twim:Array<FlxSprite>;
	var rolling:Array<FlxSprite>;
	var baka:Array<FlxSprite>;

	// el modo de camara del evento "camera"
	var zoomMode:Bool;
	var zoomDad:Float;
	var zoomBf:Float;
	var bfShift:Float;
	var clock:Float;
	/** Cambios de zoom en marcha, {from, to, end}: el del rival manda mientras dura (como en el Lua). */
	var dadTween:Dynamic;
	var bfTween:Dynamic;

	#if VIDEOS_ALLOWED
	var intro:VideoSprite;
	#end

	override function create()
	{
		super.create();
		zoomMode = false;
		zoomDad = 0.6;
		zoomBf = 0.7;
		bfShift = 350;
		clock = 0;

		twim = [
			sprite('twim-bg', -587, -382.8, 0, 1.2, 1.2),
			sprite('twim-world', 150, 900),
			effect = sprite('twim-effect', 0, 300, 1, 1, 1, 'effectstage')
		];
		rolling = [sprite('rg-back', -300, -100, 0.8, 0.75, 0.75)];
		teto = sprite('tb-teto', 543, 334, 1, 1, 1, 'teto_idle');
		neru = sprite('tb-neru', 246, 332, 1, 1, 1, 'neru_idle');
		baka = [sprite('tb-back', 216, 44, 1, 0.6, 0.6), teto];
		for (group in [twim, rolling, baka]) for (spr in group) add(spr);
		baka.push(neru); // Neru va por delante de BF: se anade en createPost

		scream = sprite('twim-scream', 273, 878, 0, 1, 1, 'miku_twim_event', true);
		scream.cameras = [camHUD];
		scream.visible = false;
		add(scream);
		addBars();

		if (!PlayState.seenCutscene && PlayState.startOnTime <= 0) setStartCallback(startIntro);
	}

	override function createPost()
	{
		// orden del Lua: BF, Neru y Miku por delante de los dos
		remove(dadGroup, true);
		insert(members.indexOf(boyfriendGroup) + 1, neru);
		insert(members.indexOf(neru) + 1, dadGroup);

		// por delante de los personajes
		super.createPost();
		crowd.y = 1400; // hasta "Crowd-Appears"
		var gradientTwim:FlxSprite = sprite('twim-gradient', -384.5, -260, 0.6, 1.2, 1.26);
		gradientTwim.alpha = 0.6;
		var piano:FlxSprite = sprite('rg-piano', -481, 552, 1, 0.75, 0.75);
		var gradientRolling:FlxSprite = sprite('rg-gradient', -537.8, -285.56, 0.8, 1.2, 1.26);
		gradientRolling.alpha = 0.55;
		blend(gradientRolling, 'blend3');

		add(gradientTwim);
		add(flashSprite = cover(FlxColor.WHITE, 0, camGame));
		add(startBlack = cover(FlxColor.BLACK, 1, camGame));
		add(endBlack = cover(FlxColor.BLACK, 0, camOther));
		add(piano);
		add(gradientRolling);

		twim.push(gradientTwim);
		rolling.push(piano);
		rolling.push(gradientRolling);
		show(twim, false);
		show(rolling, false);
		show(baka, false);

		play.scoreTxt.size = 17;
		play.scoreTxt.cameras = [camOther];
		play.scoreTxt.x -= 380;

		var times:Array<Float> = [];
		for (part in CHORUS)
			for (bar in part[0]...part[1])
			{
				if ((bar - part[0]) % 2 == 1) times.push(bar * BAR + CLAP_EXTRA);
				times.push(bar * BAR + CLAP);
			}
		claps = new states.stages.objects.SpaceNotes(play, times, 'w9/clap', 'w9/clap');
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (claps != null) claps.update(elapsed);
	}

	function show(group:Array<FlxSprite>, on:Bool)
		for (spr in group) spr.visible = on;

	/** Los escenarios que ya no vuelven, fuera (removeLuaSprite(..., true)). */
	function discard(group:Array<FlxSprite>)
	{
		for (spr in group)
		{
			remove(spr, true);
			spr.destroy();
		}
		group.resize(0);
	}

	override function startSong()
	{
		FlxTween.tween(startBlack, {alpha: 0}, 2.5, {ease: FlxEase.quadInOut});
		FlxTween.tween(camGame, {zoom: 0.95}, 2.4, {ease: FlxEase.quadInOut});
		moveCamera(true);
	}

	override function beatHit()
	{
		super.beatHit();
		if (twim.length > 0) effect.animation.play('loop', true);
		if (curBeat % 2 != 0 || baka.length < 1) return;
		teto.animation.play('loop', true);
		neru.animation.play('loop', true);
	}

	// ------------------------------------------------------------------ camara
	/** onMoveCamera: al empezar cada seccion, el zoom va al de quien canta en medio segundo. */
	override function sectionHit()
	{
		var section = PlayState.SONG.notes[curSection];
		if (section == null) return;
		if (section.mustHitSection) bfTween = {from: defaultCamZoom, to: zoomBf, end: clock + ZOOM_TIME};
		else dadTween = {from: defaultCamZoom, to: zoomDad, end: clock + ZOOM_TIME};
	}

	override function updatePost(elapsed:Float)
	{
		clock += elapsed;
		if (!zoomMode) return;

		if (dadTween != null && clock > dadTween.end) dadTween = null;
		if (bfTween != null && clock > bfTween.end) bfTween = null;
		var tween:Dynamic = dadTween != null ? dadTween : bfTween;
		if (tween != null)
			defaultCamZoom = tween.from + (tween.to - tween.from) * FlxEase.cubeOut(1 - (tween.end - clock) / ZOOM_TIME);

		var section = PlayState.SONG.notes[curSection];
		if (section == null || !section.mustHitSection) return;
		camFollow.setPosition(boyfriend.getMidpoint().x - 100 + boyfriend.cameraPosition[0] + play.boyfriendCameraOffset[0] - bfShift,
			boyfriend.getMidpoint().y - 100 + boyfriend.cameraPosition[1] + play.boyfriendCameraOffset[1]);
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'camera':
				zoomMode = true;
				zoomDad = flValue1;
				zoomBf = flValue2;
			case 'Crowd-Appears':
				FlxTween.tween(crowd, {y: ConcertStage.CROWD_Y}, 0.7, {ease: FlxEase.elasticIn});
			case 'Fade':
				FlxTween.cancelTweensOf(flashSprite);
				FlxTween.tween(flashSprite, {alpha: flValue1}, flValue2, {onComplete: function(_)
					FlxTween.tween(flashSprite, {alpha: 0}, 1.5)});

			case 'TWIM-SCREAM':
				scream.visible = true;
				zoomMode = true;
				FlxTween.tween(scream, {y: 0}, 0.2);
			case 'TWIM-ON/OFF': // enciende y apaga: al volver de Rolling Girl, "destroyShit" tira los dos escenarios
				if (scream.visible) FlxTween.tween(scream, {alpha: 0}, 0.35, {ease: FlxEase.cubeInOut, onComplete: function(_) scream.visible = false});
				setGameShader(true);
				show(twim, true);
				show(concert, !concert[0].visible);
				if (value1 == 'destroyShit')
				{
					zoomMode = false;
					discard(rolling);
				}
			case 'ROLLING-TIME':
				setGameShader(false);
				boyfriend.scrollFactor.set(0.8, 0.8);
				boyfriend.setPosition(916, 378);
				dad.setPosition(422, 75);
				show(rolling, true);
				discard(twim);
			case 'Baka':
				setGameShader(false);
				zoomMode = true;
				zoomDad = 1.2;
				zoomBf = 1.4;
				bfShift = -800;
				defaultCamZoom = 1.2;
				show(baka, true);
				show(concert, false);
				dad.scrollFactor.set(1.2, 1.2);
				dad.setPosition(537, 192);
				boyfriend.setPosition(344, 378);
			case 'fixstuff':
				boyfriend.scrollFactor.set(1, 1);
				dad.setPosition(300, 530);
				boyfriend.setPosition(1099, 788);
				defaultCamZoom = 0.65;
				setGameShader(true);
			case 'fixFinal':
				discard(baka);
				dad.scrollFactor.set(1, 1);
				zoomMode = false;
			default:
				super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		}
	}

	// ------------------------------------------------------------------ intro
	function startIntro()
	{
		#if VIDEOS_ALLOWED
		var path:String = Paths.video(INTRO);
		if (#if sys sys.FileSystem.exists(path) #else true #end)
		{
			inCutscene = true;
			intro = new VideoSprite(path, false, true);
			intro.cameras = [camOther];
			intro.finishCallback = intro.onSkip = function()
			{
				intro = null; // se destruye solo al acabar o al saltarlo
				startCountdown();
			};
			add(intro);
			intro.play();
			return;
		}
		trace('fantasy-girl-01: no esta videos/$INTRO.mp4');
		#end
		startCountdown();
	}

	override function destroy()
	{
		#if VIDEOS_ALLOWED
		intro = null;
		#end
		if (claps != null) claps.destroy();
		super.destroy();
	}
}
