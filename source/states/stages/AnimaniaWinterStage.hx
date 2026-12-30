package states.stages;

import backend.InputFormatter;
import flixel.FlxBasic;
import flixel.effects.FlxFlicker;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxRect;
import openfl.display.BlendMode;
import objects.Character;
import objects.HoldToSkip;
import objects.Note;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.DustinStage.DustinZoomSprite;
import substates.GameOverSubstate;

/**
 * Winter Horrorland de ANIMANIA! v0.6 (KerSive; portada el 27/12/2026): el centro comercial de "xMasCityMallNasty".
 * Lo que hacen sus scripts (data/songs/winter-horrorland y scripts/stages/xMasCityMallNastyAmTake.hx):
 *  - Entrada propia la primera vez (BF con el limon, la camara y el monstruo); se salta manteniendo ESPACIO.
 *  - La pelea: eventos "Blank dodge" (un tentaculo sale por un lado) y "Blank attack" (BF contraataca). Una mira con
 *    pulsos y ESPACIO en el ultimo. La vida esta recortada a la mitad hasta que se le ataca.
 *  - Nieve roja, teles, techo, bichos al fondo, colgados, calavera, "HA!", barras negras y subtitulos de la letra.
 *  - Las flechas del rival NO se ven nunca (el mod las saca de la pantalla).
 */
@:access(states.PlayState)
@:access(flixel.FlxCamera)
class AnimaniaWinterStage extends AnimaniaStage
{
	static inline final MALL:String = 'animania/mall/';
	static inline final MECH:String = 'animania/mech/';
	static inline final SND:String = 'animania/';
	static inline final INTRO_END:Float = 7.8;
	/** Donde mira la camara al entrar: la de BF + (450, 300) del mod. */
	static inline final START_X:Float = 350;
	static inline final START_Y:Float = -100;

	#if debug
	/** Prueba: con -nododge el bot no esquiva ni ataca. */
	static var noDodge:Bool = Sys.args().contains('-nododge');
	#else
	static inline final noDodge:Bool = false;
	#end

	var low:Bool;
	var clear:Bool;
	var down:Bool;

	// --- entrada
	var introOn:Bool;
	/** La primera vez hay entrada; al repetir, solo se abre desde negro. Arranca en el primer fotograma. */
	var introDue:Bool;
	var startDue:Bool;
	var introTimers:Array<FlxTimer>;
	var introTweens:Array<FlxTween>;
	var introBlack:FlxSprite;
	var introBf:FlxAnimate;
	var introSound:flixel.sound.FlxSound;
	var introTrans:Bool;
	var skip:HoldToSkip;

	// --- decorado
	var tvs:Array<FlxAnimate>;
	var creeps:FlxAnimate;
	var hangers:Array<FlxSprite>;
	var hangerBase:Array<Float>;
	var hangerSpeed:Array<Float>;
	var swayTime:Float;
	var skull:FlxSprite;
	var haha:Array<FlxSprite>;
	var tentacles:Array<FlxSprite>;

	var snow:DustinZoomSprite;
	var snowShader:ErrorHandledRuntimeShader;
	var snowTime:Float;
	var snowSpeed:Float;
	var snowWidth:Float;

	// --- pantalla
	var poopTop:FlxSprite;
	var poopBottom:FlxSprite;
	var poopUp:Float;
	var poopDown:Float;
	var poopTween:FlxTween;
	var doorHint:FlxText;
	var subtitle:FlxText;
	var subtitleBox:FlxSprite;
	/** Donde acaba la caja de los subtitulos, contando desde el borde de su lado (medido en el video del mod). */
	static inline final SUBTITLE_EDGE:Float = 136;
	var lines:Array<Dynamic>;
	var shownLine:Int;

	// --- la pelea
	var mode:String;
	var eventOn:Bool;
	var eventBeats:Int;
	var startBeat:Int;
	var canHit:Bool;
	var targetBeat:Float;
	var semiHits:Int;
	var side:String;
	var forced:Bool;
	/** Lo que la vida tiene recortado (1: solo media barra). */
	var sucked:Float;
	var suckBar:FlxSprite;
	var suckClip:FlxRect;
	var splash:FlxSprite;
	var cross:FlxSprite;
	var crossTween:FlxTween;
	var beatCount:FlxText;
	var dots:FlxTypedGroup<FlxSprite>;
	var stripes:FlxTypedGroup<FlxSprite>;
	var iconTween:FlxTween;
	var warnTimes:Array<Float>;
	var ghosts:Array<AnimaniaGhost>;

	override function create()
	{
		super.create();
		replaySteps = true;
		iconKeys = ['bf', 'monster'];
		holdsKey = 'animania/notes/amtake-xmas-holds';
		low = ClientPrefs.data.lowQuality;
		down = ClientPrefs.data.downScroll;
		introOn = introTrans = startDue = false;
		introDue = !PlayState.seenCutscene && PlayState.startOnTime <= 0;
		// el arranque normal de PlayState va antes que createPost: la cancion la empieza este escenario en su primer fotograma
		setStartCallback(function() {});
		introTimers = [];
		introTweens = [];
		tvs = [];
		hangers = [];
		hangerBase = [];
		hangerSpeed = [];
		haha = [];
		tentacles = [];
		swayTime = 0;
		snowTime = 0;
		snowSpeed = 1;
		snowWidth = 0.2;
		poopUp = poopDown = 160;
		lines = [];
		shownLine = -1;
		mode = 'dodge';
		eventOn = canHit = forced = false;
		eventBeats = startBeat = 0;
		targetBeat = 0;
		semiHits = -1;
		side = 'Left';
		sucked = 1;
		warnTimes = [];
		ghosts = [];

		GameOverSubstate.custom = new WinterGameOver(this);
		GameOverSubstate.deathSoundName = SND + 'loss-xmas-wh';
		GameOverSubstate.loopSoundName = SND + 'gameOver-xmas-wh';
		GameOverSubstate.endSoundName = SND + 'gameOverEnd-xmas-wh';
		Paths.sound(SND + 'loss-xmas-wh');
		Paths.music(SND + 'gameOver-xmas-wh');
		Paths.music(SND + 'gameOverEnd-xmas-wh');
		for (name in ['cowbell', 'tentacle1', 'tentacle2', 'dodge', 'parry', 'bfhit', 'attack', 'success', 'failed', 'lemon-intro'])
			Paths.sound(SND + name);
	}

	override function popupZ():Float
		return 118;

	// ------------------------------------------------------------------ montaje
	function place(obj:FlxBasic, z:Float)
	{
		add(obj);
		propZ.set(obj, z);
	}

	function atlas(folder:String, symbol:String, x:Float, y:Float, scroll:Float):FlxAnimate
	{
		var spr = new FlxAnimate(x, y);
		Paths.loadAnimateAtlas(spr, MALL + folder);
		AnimaniaStage.exactAnim(spr, 'a', symbol, true);
		spr.anim.play('a', true);
		spr.scrollFactor.set(scroll, scroll);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	/** Las dos teles. La de la izquierda, en espejo dentro de su mismo hueco. */
	function tv(x:Float, y:Float, flip:Bool):FlxAnimate
	{
		var spr = new FlxAnimate(x, y);
		Paths.loadAnimateAtlas(spr, MALL + 'TV');
		spr.anim.addByFrameLabel('noise', 'noise', 24, true);
		spr.anim.addByFrameLabel('off', 'off', 24, true);
		spr.anim.play('off', true);
		spr.scrollFactor.set(0.8, 0.8);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		if (flip)
		{
			spr.scale.x = -1;
			spr.x = x + 262.875 + 918.269 - 2 * spr.origin.x; // los bordes del dibujo del atlas
		}
		tvs.push(spr);
		return spr;
	}

	function image(name:String, x:Float, y:Float, scale:Float, scroll:Float):FlxSprite
	{
		var spr = new FlxSprite(x, y).loadGraphic(Paths.image(MALL + name));
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		spr.scrollFactor.set(scroll, scroll);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function tentacle(x:Float, y:Float, dir:String):FlxSprite
	{
		var spr = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas(MALL + 'tentacles');
		spr.animation.addByPrefix('tick', 'warn splash $dir', 24, false);
		spr.animation.addByPrefix('attack', 'root attack $dir', 24, false);
		spr.animation.play('attack');
		// la textura esta a 3/4: se agranda desde la esquina para que los fotogramas no se muevan
		spr.origin.set();
		spr.scale.set(4 / 3, 4 / 3);
		spr.alpha = 0;
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.animation.finishCallback = function(_) spr.alpha = 0;
		if (dir == 'right') spr.animation.callback = function(name, _, _) spr.offset.x = name == 'tick' ? 0 : 775;
		tentacles.push(spr);
		return spr;
	}

	function buildScenery()
	{
		if (!low)
		{
			place(AnimaniaStage.fromCorner(atlas('ceiling', 'ceiling', -1815, -2080, 0.75), 56.1, 283.2), 5);
			place(tv(-2000, -915, true), 75);
			place(tv(625, -915, false), 76);
		}
		// la primera niebla es "overlay" en el mod y solo cae sobre el fondo: aqui, normal y muy suave
		var fog = image('fog1', -2150, -1575, 4, 0.825);
		fog.alpha = 0.15;
		place(fog, 80);

		place(tentacle(-200, 170, 'left'), 260);
		place(tentacle(750, 150, 'right'), 260);

		if (!clear)
		{
			if (!low)
			{
				creeps = atlas('bg creeps', 'bg creeps', -1000, 175, 0.95);
				place(creeps, 114);
			}
			skull = new FlxSprite(-200, -300);
			skull.frames = Paths.getSparrowAtlas(MALL + 'skull');
			skull.animation.addByPrefix('y', 'skull-troll_gif', 24, false);
			skull.animation.play('y');
			skull.animation.pause();
			skull.setGraphicSize(750, 700);
			skull.flipX = true;
			skull.alpha = 0;
			skull.blend = BlendMode.ADD;
			skull.scrollFactor.set(0.9, 0.9);
			skull.antialiasing = ClientPrefs.data.antialiasing;
			skull.animation.finishCallback = function(_) FlxTween.tween(skull, {alpha: 0}, 0.35, {
				ease: FlxEase.smootherStepInOut,
				onComplete: function(_) skull.kill()
			});
			place(skull, 116);

			if (ClientPrefs.data.shaders) buildSnow();
		}

		// los colgados esperan arriba hasta el golpe del compas 88
		for (name => prop in props)
		{
			if (name.indexOf('hang') < 0) continue;
			prop.y -= 750;
			hangers.push(prop);
			hangerBase.push(prop.offset.y);
			hangerSpeed.push(FlxG.random.float(0.25, 1.5));
		}
	}

	function buildSnow()
	{
		snowShader = play.createRuntimeShader('animania-snow');
		if (snowShader == null) return;
		snow = new DustinZoomSprite();
		snow.makeGraphic(1, 1, FlxColor.WHITE);
		snow.scale.set(FlxG.width * 4, FlxG.height * 4);
		snow.updateHitbox();
		snow.scrollFactor.set(1.5, 1.5);
		snow.zoomFactor = 0.9;
		snow.screenCenter();
		snow.x -= 1200;
		snow.y -= 1100;
		snow.color = 0xFFDEADB9;
		snow.alpha = 0.55;
		snowShader.setFloat('iTime', 0);
		snowShader.setInt('iLayers', low ? 12 : 30);
		snowShader.setFloat('iDepth', 0.3);
		snowShader.setFloat('iWidth', snowWidth);
		snowShader.setFloat('iSpeed', 0.6);
		snow.shader = snowShader;
		place(snow, 395);
	}

	override function createPost()
	{
		clear = play.distractionsHidden();
		buildScenery();
		super.createPost();

		var shade = adjustColor();
		if (shade != null) boyfriend.shader = shade;
		var blend2 = props.get('blend2');
		if (blend2 != null) blend2.alpha = 0.25;

		camTo(START_X, START_Y, 0, null);
		camHUD.alpha = 0;
		hideOpponent(true);

		buildPoopBars();
		buildBattle();
		buildTexts();
		collectWarnings();
		play.attackHits = 0;
		play.gaugePeak = 0; // los golpes y los contraataques que se han fallado (mision 'gauge')
		setEndCallback(function() new FlxTimer().start(1, function(_) play.endSong()));
		startDue = true;
	}

	public function adjustColor():ErrorHandledRuntimeShader
	{
		if (!ClientPrefs.data.shaders) return null;
		var shader = play.createRuntimeShader('woc-adjustColor');
		if (shader == null) return null;
		shader.setFloat('brightness', 0);
		shader.setFloat('hue', -10);
		shader.setFloat('contrast', 0);
		shader.setFloat('saturation', -20);
		return shader;
	}

	function buildPoopBars()
	{
		var make = function()
		{
			var bar = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
			bar.setGraphicSize(Std.int(FlxG.width * 1.5), FlxG.height);
			bar.updateHitbox();
			bar.x = -FlxG.width * 0.25;
			bar.cameras = [camBars];
			bar.scrollFactor.set();
			add(bar);
			return bar;
		}
		poopTop = make();
		poopBottom = make();
		placePoop();
	}

	function placePoop()
	{
		poopTop.y = poopUp - poopTop.height;
		poopBottom.y = FlxG.height - poopDown;
	}

	/** Las barras de la cancion: cuanto se ven (en pixeles) arriba y abajo. */
	function poop(size:Float, time:Float, delay:Float = 0)
	{
		if (poopTween != null) poopTween.cancel();
		var fromUp:Float = poopUp;
		var fromDown:Float = poopDown;
		poopTween = FlxTween.num(0, 1, time, {ease: FlxEase.backOut, startDelay: delay}, function(t:Float)
		{
			poopUp = fromUp + (size - fromUp) * t;
			poopDown = fromDown + (size - fromDown) * t;
			placePoop();
		});
	}

	function hudSprite(spr:FlxSprite):FlxSprite
	{
		spr.cameras = [camHUD];
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		add(spr);
		return spr;
	}

	function buildBattle()
	{
		var bar = play.healthBar;
		suckBar = new FlxSprite().loadGraphic(Paths.image('animania/hud/whitebar'));
		suckBar.color = 0xFF362B4D;
		suckBar.flipY = down;
		suckClip = FlxRect.get(0, 0, suckBar.frameWidth / 2, suckBar.frameHeight);
		suckBar.clipRect = suckClip;
		bar.insert(bar.members.indexOf(bar.bg), suckBar);
		placeSuck();

		dots = new FlxTypedGroup<FlxSprite>();
		add(dots);

		splash = new FlxSprite();
		splash.frames = Paths.getSparrowAtlas(MECH + 'fighting_splash');
		splash.animation.addByPrefix('y', 'splash', 24, false);
		splash.animation.play('y');
		splash.updateHitbox();
		splash.x = (FlxG.width - splash.width) / 2 - 5;
		splash.y = down ? 0 : FlxG.height * 0.65;
		splash.visible = false;
		splash.animation.finishCallback = function(_) splash.visible = false;
		hudSprite(splash);

		stripes = new FlxTypedGroup<FlxSprite>();
		add(stripes);

		cross = new FlxSprite(splash.x + 35, splash.y + 35).loadGraphic(Paths.image(MECH + 'FIGHTING_UI'));
		cross.alpha = 0;
		hudSprite(cross);

		beatCount = new FlxText(0, down ? 550 : 150, 448, '', 48);
		beatCount.setFormat(Paths.font('doki.ttf'), 48, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		beatCount.borderSize = 2;
		beatCount.alpha = 0;
		hudSprite(beatCount);
	}

	function placeSuck()
	{
		var bar = play.healthBar;
		suckBar.setPosition(bar.bg.x + 22, bar.bg.y + (down ? 9 : 5));
		suckBar.alpha = bar.alpha;
		suckClip.width = suckBar.frameWidth / 2 * sucked;
		suckBar.clipRect = suckClip;
		suckBar.visible = sucked > 0.001;
	}

	function buildTexts()
	{
		var key:String = InputFormatter.actionName('dodge').toUpperCase();
		doorHint = new FlxText(0, FlxG.height - 65, FlxG.width, 'PRESS $key TO DODGE OR ATTACK', 32);
		doorHint.setFormat(Paths.font('doki.ttf'), 32, FlxColor.PINK, CENTER, OUTLINE, FlxColor.BLACK);
		doorHint.borderSize = 2;
		doorHint.addFormat(new flixel.text.FlxText.FlxTextFormat(0xFFD11B36), 6, 6 + key.length);
		doorHint.alpha = 0;
		doorHint.cameras = [camOther];
		doorHint.scrollFactor.set();
		add(doorHint);

		subtitleBox = new FlxSprite();
		subtitleBox.alpha = 0.5;
		subtitleBox.cameras = [camOther];
		subtitleBox.scrollFactor.set();
		subtitleBox.visible = false;
		add(subtitleBox);
		subtitle = new FlxText(0, 0, 0, '', 26);
		subtitle.setFormat(Paths.font('ruthless.ttf'), 26, FlxColor.WHITE, CENTER);
		subtitle.antialiasing = ClientPrefs.data.antialiasing;
		subtitle.alpha = 0.9;
		subtitle.cameras = [camOther];
		subtitle.scrollFactor.set();
		subtitle.visible = false;
		add(subtitle);
		var path:String = 'data/winter-horrorland/lyrics.json';
		if (Paths.fileExists(path, openfl.utils.AssetType.TEXT)) lines = haxe.Json.parse(Paths.getTextFromFile(path));
	}

	function collectWarnings()
	{
		if (play.warnAhead() <= 0) return;
		for (event in play.eventNotes)
		{
			if (event.event != 'VS Blank') continue;
			var v:Dynamic = VSliceStage.parse(event.value1);
			if (v.value1 != 'dodge' && v.value1 != 'attack') continue;
			// suena antes del pulso en el que hay que pulsar
			var beat:Int = Math.floor(event.strumTime / Conductor.crochet) + Std.int(VSliceStage.num(v.value2, 0)) + 1;
			warnTimes.push(beat * Conductor.crochet);
		}
		warnTimes.sort((a, b) -> a < b ? -1 : 1);
	}

	// ------------------------------------------------------------------ la camara
	function camTo(x:Float, y:Float, time:Float, ease:Null<Float->Float>)
	{
		stopCameraTween();
		camFollow.setPosition(x, y);
		if (time <= 0)
		{
			camGame.target = camFollow;
			camGame.scroll.set(x - camGame.width * 0.5, y - camGame.height * 0.5);
			return;
		}
		camGame.target = null;
		cameraTween = FlxTween.tween(camGame.scroll, {x: x - camGame.width * 0.5, y: y - camGame.height * 0.5}, time, {
			ease: ease,
			onComplete: function(_)
			{
				cameraTween = null;
				camGame.target = camFollow;
			}
		});
	}

	/** El zoom, en veces el del escenario. */
	function zoomTo(mult:Float, time:Float, ?ease:Float->Float)
	{
		if (zoomTween != null) zoomTween.cancel();
		zoomTween = null;
		lerpZoom = null;
		if (time <= 0)
		{
			currentZoom = mult * stageZoom;
			camGame.zoom = currentZoom;
			return;
		}
		zoomTween = FlxTween.num(currentZoom, mult * stageZoom, time, {ease: ease, onComplete: function(_) zoomTween = null},
			function(z:Float) currentZoom = z);
	}

	override function zoomCamera(v:Dynamic)
	{
		if (!forced) super.zoomCamera(v);
	}

	override function angleCamera(angle:Float, duration:Float, delay:Float, ease:String, dir:String)
	{
		if (!forced) super.angleCamera(angle, duration, delay, ease, dir);
	}

	/** Al esquivar, la camara se queda en BF, de cerca y derecha, hasta que se resuelve. */
	function forceCamera()
	{
		stopCameraTween();
		var at:FlxPoint = FlxPoint.get();
		if (charFocus(0, at)) camFollow.setPosition(at.x + 200, at.y + 200);
		at.put();
		camGame.target = camFollow;
		zoomTo(1.4, 0.5, FlxEase.sineOut);
		if (angleTween != null) angleTween.cancel();
		angleTween = FlxTween.tween(camGame, {angle: 0}, 0.35, {ease: FlxEase.backOut});
		cameraFrozen = forced = true;
	}

	function releaseCamera()
	{
		if (!forced) return;
		cameraFrozen = forced = false;
	}

	// ------------------------------------------------------------------ entrada
	function startIntro()
	{
		introOn = true;
		play.inCutscene = true;
		introBlack = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		introBlack.setGraphicSize(FlxG.width, FlxG.height);
		introBlack.updateHitbox();
		introBlack.cameras = [camOther];
		introBlack.scrollFactor.set();
		add(introBlack);

		poopUp = poopDown = 60;
		placePoop();

		// BF con el limon: su propio dibujo, en lugar de BF
		introBf = new FlxAnimate(boyfriend.x + 592 - 45, boyfriend.y + 208 + 264);
		Paths.loadAnimateAtlas(introBf, MALL + 'intro-cutscene');
		AnimaniaStage.exactAnim(introBf, 'a', 'spritemap', false);
		introBf.anim.play('a', true);
		introBf.anim.pause();
		introBf.antialiasing = ClientPrefs.data.antialiasing;
		var shade = adjustColor();
		if (shade != null) introBf.shader = shade;
		place(introBf, 265);
		sortByZ();
		boyfriend.visible = false;

		var snowman = props.get('snowman');
		if (snowman != null) snowman.x += 350;
		tweenChroma(0.1, 0);
		introSound = FlxG.sound.load(Paths.sound(SND + 'lemon-intro'));

		skip = new HoldToSkip(endIntro, camOther);
		add(skip);

		at(0.15, function()
		{
			introSound.play(true);
			introBf.anim.play('a', true);
			introTweens.push(FlxTween.tween(introBlack, {alpha: 0}, 0.5, {ease: FlxEase.sineOut}));
			zoomTo(2, 0);
			zoomTo(1.8, 0.75, FlxEase.cubeOut);
		});
		at(0.15 + 33 / 24, function()
		{
			zoomTo(1.7, 13 / 24, FlxEase.quadInOut);
			camTo(START_X + 120, START_Y - 50, 13 / 24, FlxEase.quadInOut);
			tweenChroma(0, 0.15, 'sineOut');
			poop(85, 1.1);
		});
		at(0.15 + 90 / 24, function()
		{
			zoomTo(0.9, 26 / 24, FlxEase.quadInOut);
			camTo(-250, -500, 26 / 24, FlxEase.quadInOut);
			poop(35, 1.1);
		});
		at(0.15 + 97 / 24, function()
		{
			force(dad, 'trans');
			introTrans = true;
			poop(80, 0.35, 0.6);
		});
		at(0.15 + 114 / 24, function()
		{
			tweenChroma(0.25, 0.15, 'sineOut');
			camGame.shake(0.0025, 15 / 25);
			var dark = props.get('darkLight');
			if (dark == null) return;
			dark.alpha = 0.5;
			introTweens.push(FlxTween.tween(dark, {alpha: 0.6}, 1, {ease: FlxEase.bounceIn}));
			introTweens.push(FlxTween.tween(dark, {alpha: 0.9}, 25 / 24,
				{startDelay: 1, onStart: function(_) tweenChroma(0.05, 1, 'cubeOut'), ease: FlxEase.quadOut}));
		});
		at(INTRO_END, endIntro);
	}

	function at(time:Float, fn:Void->Void)
		introTimers.push(new FlxTimer().start(time, function(_) fn()));

	function updateIntro()
	{
		if (introBf != null && introBf.visible && introBf.anim.finished)
		{
			introBf.visible = false;
			boyfriend.visible = true;
		}
		if (introTrans && (dad.getAnimationName() != 'trans' || dad.isAnimationFinished()))
		{
			introTrans = false;
			force(dad, 'singRIGHT-alt');
			zoomTo(1.1, 0.35, FlxEase.backOut);
			poop(80, 0.35, 0.6);
		}
	}

	function endIntro()
	{
		if (!introOn) return;
		introOn = false;
		var skipped:Bool = introTimers[introTimers.length - 1] != null && !introTimers[introTimers.length - 1].finished;
		for (timer in introTimers) if (timer != null && !timer.finished) timer.cancel();
		introTimers = [];
		introTrans = false;
		if (skipped)
		{
			for (tween in introTweens) if (tween != null) tween.cancel();
			if (introSound != null) introSound.stop();
			if (poopTween != null) poopTween.cancel();
			poopUp = poopDown = 80;
			placePoop();
			zoomTo(1.1, 0);
			camTo(-250, -500, 0, null);
			var dark = props.get('darkLight');
			if (dark != null) dark.alpha = 0.9;
			dad.specialAnim = false;
			dad.dance();
		}
		introTweens = [];
		if (introBf != null)
		{
			propZ.remove(introBf);
			remove(introBf, true);
			introBf.destroy();
			introBf = null;
		}
		boyfriend.visible = true;
		remove(introBlack, true);
		introBlack.destroy();
		skip.finish();
		remove(skip, true);
		skip.destroy();
		skip = null;
		play.inCutscene = false;
		tweenChroma(0.05, 2, 'sineInOut');
		startCountdown();
	}

	/** Despues de morir no se repite la entrada: se abre desde negro. */
	function startAgain()
	{
		zoomTo(1.6, 0);
		var black = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		black.setGraphicSize(FlxG.width, FlxG.height);
		black.updateHitbox();
		black.cameras = [camOther];
		black.scrollFactor.set();
		add(black);
		FlxTween.tween(black, {alpha: 0}, 1.8, {ease: FlxEase.backOut});
		tweenChroma(0.05, 2, 'sineInOut');
		startCountdown();
	}

	override function startSong()
	{
		super.startSong();
		if (FlxG.sound.music != null)
		{
			FlxG.sound.music.volume = 0;
			FlxG.sound.music.fadeIn(1, 0, 1);
		}
	}

	// ------------------------------------------------------------------ notas
	function hideOpponent(all:Bool = false)
	{
		for (strum in play.opponentStrums.members)
			if (strum != null) strum.visible = false;
		var hide = function(note:Note)
		{
			note.visible = false;
			note.copyAlpha = false;
			note.alpha = 0;
		}
		if (all) for (note in play.unspawnNotes)
			if (note != null && !note.mustPress) hide(note);
		for (note in play.notes.members)
			if (note != null && !note.mustPress) hide(note);
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (note.noteType == 'cheer') force(boyfriend, 'hey');
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (note.noteType == 'cheer') force(dad, 'laugh');
		if (play.health > 0.1) play.drainHealth(note.isSustainNote ? 0.05 * Conductor.stepCrochet / 1000 : 0.0075);
	}

	/** Una animacion que las notas no cortan hasta que acaba. */
	function force(char:Character, anim:String)
	{
		if (char == null || !char.hasAnimation(anim)) return;
		char.playAnim(anim, true);
		char.specialAnim = true;
		char.holdTimer = 0;
		if (!lockedChars.contains(char)) lockedChars.push(char);
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName == 'VS PlayAnimation' && VSliceStage.parse(value1).anim == 'switch')
		{
			// el monstruo pasa de estar quieto a balancearse (y al reves)
			dad.idleSuffix = dad.idleSuffix == '' ? '-alt' : '';
			dad.recalculateDanceIdle();
			return;
		}
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
	}

	override function blank(v:Dynamic)
	{
		super.blank(v);
		var kind:String = v.value1;
		if (kind != 'dodge' && kind != 'attack') return;
		if (play.replaying) return; // empezando a mitad: esas peleas ya pasaron
		if (eventOn) return; // como en el mod: uno cada vez
		startEvent(kind, Std.int(VSliceStage.num(v.value2, 0)) + 1, v.value3 == 'yah');
		if (kind == 'dodge') side = FlxG.random.bool(50) ? 'Left' : 'Right';
	}

	function startEvent(kind:String, beats:Int, keepCamera:Bool)
	{
		mode = kind;
		eventBeats = beats;
		semiHits = eventBeats == 2 ? 1 : -1;
		FlxTween.cancelTweensOf(beatCount, ['alpha']);
		FlxTween.tween(beatCount, {alpha: 0.9}, 0.5, {ease: FlxEase.cubeOut});
		beatCount.text = Std.string(eventBeats - 1);
		beatCount.color = FlxColor.WHITE;
		var strum = play.playerStrums.members[0];
		if (strum != null) beatCount.x = strum.x;

		if (mode == 'dodge')
		{
			if (!keepCamera) forceCamera();
			snowmanFade(0.4, 0);
		}
		eventOn = true;
		startBeat = Math.floor(beatNow() + 0.01);
		canHit = false;
		crossIn();
		iconToCross(mode == 'dodge' ? iconBf : iconDad);
	}

	inline function beatNow():Float
		return (Conductor.songPosition - ClientPrefs.data.noteOffset) / Conductor.crochet;

	function snowmanFade(alpha:Float, delay:Float)
	{
		var snowman = props.get('snowman');
		if (snowman == null) return;
		FlxTween.cancelTweensOf(snowman, ['alpha']);
		FlxTween.tween(snowman, {alpha: alpha}, 0.25, {ease: FlxEase.backOut, startDelay: delay});
	}

	function sound(name:String, volume:Float = 1, pitch:Float = 1)
	{
		var snd = FlxG.sound.play(Paths.sound(SND + name), volume);
		#if FLX_PITCH
		if (snd != null && pitch != 1) snd.pitch = pitch;
		#end
	}

	inline function sideTentacle():FlxSprite
		return tentacles[side == 'Left' ? 0 : 1];

	function warnTentacle()
	{
		var spr = sideTentacle();
		spr.alpha = 1;
		spr.animation.play('tick', true);
	}

	function battleBeat(beat:Int)
	{
		if (heldIcon != null && iconTween == null && eventOn)
		{
			var s:Float = 125 / Math.max(1, heldIcon.frameWidth);
			heldIcon.scale.set(s * 1.2, s * 1.2);
			FlxTween.tween(heldIcon.scale, {x: s, y: s}, 0.2, {ease: FlxEase.sineOut});
		}
		if (!eventOn) return;
		var passed:Int = beat - startBeat;
		if (passed < 0 || passed >= eventBeats) return;
		sound('cowbell', 1, semiHits > 0 ? 1.25 : (mode == 'attack' ? 1.1 : 1));
		if (mode == 'dodge') warnTentacle();
		tickCount(Std.string(eventBeats - passed - 1), FlxColor.WHITE);
		if (passed < eventBeats - 1) spawnDots();
		else
		{
			if (mode == 'attack') force(boyfriend, 'pre attack');
			spawnStripes();
			canHit = true;
			targetBeat = beatNow() + 1;
			tickCount(InputFormatter.actionName('dodge').toUpperCase(), 0xFFFF6D96);
		}
	}

	function tickCount(text:String, color:FlxColor)
	{
		FlxTween.cancelTweensOf(beatCount.scale);
		beatCount.scale.set(1.2, 1.2);
		beatCount.color = color;
		beatCount.text = text;
		FlxTween.tween(beatCount.scale, {x: 1, y: 1}, 0.25, {ease: FlxEase.cubeOut});
	}

	function moving(group:FlxTypedGroup<FlxSprite>, key:String, fromX:Float, alpha:Float, fadeTime:Float, moveTime:Float, flip:Bool)
	{
		var spr = new FlxSprite().loadGraphic(Paths.image(MECH + key));
		spr.cameras = [camHUD];
		spr.scrollFactor.set();
		spr.flipX = flip;
		spr.setPosition(fromX, cross.y + cross.height / 2 - spr.height / 2);
		spr.alpha = 0;
		group.add(spr);
		FlxTween.tween(spr, {alpha: alpha}, fadeTime, {ease: FlxEase.quadOut});
		FlxTween.tween(spr, {x: cross.x + cross.width / 2 - spr.width / 2}, moveTime, {
			onComplete: function(_)
			{
				group.remove(spr, true);
				spr.destroy();
			}
		});
	}

	function spawnDots()
	{
		var middle:Float = cross.x + cross.width / 2;
		var beat:Float = Conductor.crochet / 1000 / play.playbackRate;
		moving(dots, 'beat-dot', middle - 360, 0.5, 0.15, beat, false);
		moving(dots, 'beat-dot', middle + 324, 0.5, 0.15, beat, false);
	}

	function spawnStripes()
	{
		var middle:Float = cross.x + cross.width / 2;
		var beat:Float = Conductor.crochet / 1000 / play.playbackRate * 0.9;
		moving(stripes, 'beat-stripe', middle - 414, 1, 0.1, beat, false);
		moving(stripes, 'beat-stripe', middle + 378, 1, 0.1, beat, true);
	}

	function clearMarks(group:FlxTypedGroup<FlxSprite>)
	{
		for (spr in group.members.copy())
		{
			if (spr == null) continue;
			FlxTween.cancelTweensOf(spr);
			group.remove(spr, true);
			spr.destroy();
		}
	}

	function pressFinal()
	{
		var beat:Float = beatNow();
		var diff:Float = beat - targetBeat;
		if (diff < -0.65 || diff > 0.5) return;
		var ms:Float = Math.abs(diff * Conductor.crochet) / play.spaceMargin();
		var rating:String = ms <= 45 ? 'sick' : ms <= 90 ? 'good' : ms <= 135 ? 'bad' : ms <= 160 ? 'shit' : 'miss';
		canHit = false;
		splash.angle = FlxG.random.float(-50, 50);
		splash.animation.play('y', true);
		splash.visible = true;
		clearMarks(stripes);
		endEvent(rating);
	}

	function endEvent(rating:String)
	{
		var success:Bool = rating != 'miss';
		if (!success && play.autoDodge()) // carta o bloque cafe, Task Manager
		{
			success = true;
			rating = 'sick';
		}
		if (!success) play.gaugePeak++;
		FlxTween.cancelTweensOf(beatCount, ['alpha']);
		FlxTween.tween(beatCount, {alpha: 0}, 0.5, {ease: FlxEase.cubeOut});
		releaseCamera();
		snowmanFade(1, 0.8);
		showMechRating(success ? rating : 'missed');
		eventOn = canHit = false;
		crossOut();
		iconBack();
		clearMarks(dots);
		clearMarks(stripes);

		if (mode == 'dodge')
		{
			var spr = sideTentacle();
			spr.alpha = 1;
			spr.animation.play('attack', true);
			if (success) dodged();
			else hurt();
		}
		else if (success) attacked(rating);
		else
		{
			sound('failed');
			force(boyfriend, 'singLEFTmiss');
		}
	}

	function dodged()
	{
		var tentacleSound:String = 'tentacle' + FlxG.random.int(1, 2);
		if (play.health > 0.5)
		{
			sound('dodge');
			sound(tentacleSound);
			var pick:Int = FlxG.random.bool(50) ? 1 : (side == 'Left' ? 2 : 3);
			force(boyfriend, 'dodge$pick');
			if (!low) ghostTrail();
		}
		else
		{
			// con poca vida para el golpe, y algo se recupera
			sound('parry');
			sound(tentacleSound);
			force(boyfriend, 'parry');
			new FlxTimer().start(0.5, function(_) play.health += 0.45);
		}
	}

	function hurt()
	{
		play.attackHits++;
		sound('bfhit');
		sound('tentacle' + FlxG.random.int(1, 2));
		force(boyfriend, side.toLowerCase() + ' hit');
		new FlxTimer().start(0.15, function(_)
		{
			FlxFlicker.flicker(boyfriend, 1.5, 1 / 30, true);
			FlxFlicker.flicker(iconBf, 1.5, 1 / 30, true);
		});
		new FlxTimer().start(0.1, function(_) camGame.shake(0.005, 0.15));
		play.health -= 0.4;
	}

	function attacked(rating:String)
	{
		sound('attack', 1, FlxG.random.float(0.9, 1.1));
		sound('success', 0.8);
		force(boyfriend, 'attack');
		var lose:Float = switch (rating)
		{
			case 'sick': 0.5;
			case 'good': 0.335;
			case 'shit': 0.15;
			case 'bad': 0.05;
			default: 0;
		}
		new FlxTimer().start(0.15, function(_)
		{
			force(dad, 'hit');
			camGame.shake(0.005, 0.15);
			FlxTween.num(sucked, Math.max(0, sucked - lose), 0.25, {ease: FlxEase.sineInOut}, function(v:Float) sucked = v);
			FlxFlicker.flicker(iconDad, 1.5, 1 / 30, true);
		});
		play.health += 0.35;
	}

	/** El rastro azul de BF al esquivar: tres siluetas que se van hacia el lado contrario. */
	function ghostTrail()
	{
		var to:Float = side == 'Left' ? 230.5 : -230.5;
		for (i in 0...3)
		{
			var ghost = new AnimaniaGhost(boyfriend);
			place(ghost, 253);
			ghosts.push(ghost);
			FlxTween.tween(ghost, {shift: to * (1 - i * 0.22), strength: 0}, 1, {
				ease: FlxEase.cubeOut,
				startDelay: i * 0.06,
				onComplete: function(_)
				{
					ghosts.remove(ghost);
					propZ.remove(ghost);
					remove(ghost, true);
				}
			});
		}
		sortByZ();
	}

	function showMechRating(rating:String)
	{
		if (!hudShown()) return;
		var spr = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas(MECH + 'ratings');
		spr.animation.addByPrefix('y', rating, 24, false);
		spr.animation.play('y');
		spr.updateHitbox();
		spr.screenCenter();
		spr.y = down ? cross.y + cross.height + 10 : cross.y - spr.height - 10;
		spr.acceleration.y = 550;
		spr.velocity.y -= FlxG.random.int(140, 175);
		spr.velocity.x -= FlxG.random.int(0, 10);
		spr.angle = FlxG.random.int(-5, 5);
		spr.angularVelocity = FlxG.random.int(-5, 5);
		spr.scale.set(0.85, 0.85);
		hudSprite(spr);
		var beat:Float = Conductor.crochet / 1000 / play.playbackRate;
		FlxTween.tween(spr.scale, {x: 1, y: 1}, beat / 2, {ease: FlxEase.bounceOut});
		FlxTween.tween(spr, {alpha: 0}, 0.1, {
			startDelay: beat,
			onComplete: function(_)
			{
				remove(spr, true);
				spr.destroy();
			}
		});
	}

	function crossIn()
	{
		if (crossTween != null) crossTween.cancel();
		cross.angle = -55;
		cross.scale.set(1.5, 1.5);
		cross.alpha = 0;
		crossTween = FlxTween.tween(cross, {angle: 0, 'scale.x': 1, 'scale.y': 1, alpha: 0.6}, 18 / 24, {ease: FlxEase.cubeOut});
	}

	function crossOut()
	{
		if (crossTween != null) crossTween.cancel();
		cross.scale.set(0.9, 0.9);
		crossTween = FlxTween.tween(cross, {'scale.x': 1.4, 'scale.y': 1.4, alpha: 0}, 7 / 24, {startDelay: 1 / 24, ease: FlxEase.quartOut});
	}

	/** El icono de quien actua baja de la barra al centro de la mira. */
	function iconToCross(icon:FlxSprite)
	{
		if (icon == null) return;
		if (iconTween != null) iconTween.cancel();
		if (heldIcon != null && heldIcon != icon) iconHome();
		if (heldIcon == null)
		{
			play.uiGroup.remove(icon, true);
			icon.cameras = [camHUD];
			insert(play.members.indexOf(cross), icon);
			heldIcon = icon;
		}
		icon.setGraphicSize(125);
		icon.updateHitbox();
		icon.animation.play('basic');
		iconTween = FlxTween.tween(icon, {x: cross.x + cross.width / 2 - icon.width / 2, y: cross.y + cross.height / 2 + 15 - icon.height / 2, angle: 0},
			9 / 24, {ease: FlxEase.quartIn, onComplete: function(_) iconTween = null});
	}

	function iconBack()
	{
		var icon = heldIcon;
		if (icon == null) return;
		if (iconTween != null) iconTween.cancel();
		var fromX:Float = icon.x;
		var fromY:Float = icon.y;
		var player:Bool = icon == iconBf;
		if (player) placeIcon(icon, 125, bfIconOffset(0), bfIconOffset(1), true);
		else placeIcon(icon, 125 * dadIconScale(), dadIconOffset(0), dadIconOffset(1), false);
		var toX:Float = icon.x;
		var toY:Float = icon.y;
		icon.setPosition(fromX, fromY);
		iconTween = FlxTween.tween(icon, {x: toX, y: toY, angle: 0}, 9 / 24, {
			ease: FlxEase.quartIn,
			onComplete: function(_)
			{
				iconTween = null;
				iconHome();
			}
		});
	}

	function iconHome()
	{
		if (heldIcon == null) return;
		remove(heldIcon, true);
		play.uiGroup.add(heldIcon);
		heldIcon = null;
	}

	// ------------------------------------------------------------------ bucle
	override function stepHit()
	{
		super.stepHit();
		if (!eventOn || semiHits <= 0 || curStep % 4 != 2) return;
		sound('cowbell', 1, 1.25);
		if (mode == 'dodge') warnTentacle();
		semiHits--;
	}

	override function songBeat(beat:Int)
	{
		battleBeat(beat);
		var dark = props.get('darkLight');
		var blend2 = props.get('blend2');
		var fade = function(spr:FlxSprite, alpha:Float, time:Float, ease:Float->Float)
		{
			if (spr == null) return;
			FlxTween.cancelTweensOf(spr, ['alpha']);
			FlxTween.tween(spr, {alpha: alpha}, time, {ease: ease});
		}
		snowBeat(beat);
		switch (beat)
		{
			case 8:
				tweenChroma(0.35, 0);
				tweenChroma(0.15, 41 / 24, 'cubeOut');
				if (dark != null) dark.alpha = 0.4;
				if (blend2 != null) blend2.alpha = 1;
				fade(dark, 0.7, 41 / 24, FlxEase.cubeOut);
				fade(blend2, 0.6, 41 / 24, FlxEase.cubeOut);
				poop(110, 1.1);
				var snowman = props.get('snowman');
				if (snowman != null && snowman.x > 350) snowman.x -= 350;
				for (spr in tvs) spr.anim.play('noise', true);
				FlxTween.tween(doorHint, {'scale.x': 1.1, 'scale.y': 1.1, alpha: 1}, 1.25, {ease: FlxEase.cubeOut});
			case 16:
				FlxTween.tween(doorHint, {'scale.x': 0.9, 'scale.y': 0.9, alpha: 0}, 2.25, {ease: FlxEase.sineIn});
			case 22:
				fade(dark, 0.85, 15 / 24, FlxEase.linear);
				FlxTween.tween(camHUD, {alpha: 1}, 1.25, {ease: FlxEase.backOut});
				slideHud();
				tweenChroma(0.075, 3, 'sineOut');
			case 24:
				poop(0, 1.1);
			case 40:
				fade(dark, 1, 25 / 24, FlxEase.quadInOut);
			case 56:
				fade(dark, 0.6, 30 / 24, FlxEase.quadInOut);
			case 72:
				fade(dark, 1, 56 / 24, FlxEase.linear);
			case 84:
				fade(dark, 0, 12 / 24, FlxEase.cubeOut);
				laugh(-800, -800);
			case 85:
				laugh(-1150, -665);
			case 86:
				laugh(-1350, -1115);
			case 87:
				laugh(-850, -1150);
			case 88:
				if (blend2 != null) blend2.alpha = 1;
				fade(blend2, 0.7, 18 / 24, FlxEase.cubeOut);
				endLaughs();
				if (creeps != null) FlxTween.tween(creeps, {y: -325}, 1.95, {ease: FlxEase.sineOut});
				if (!low) for (prop in hangers)
					FlxTween.tween(prop, {y: prop.y + 700}, 0.85, {ease: FlxEase.cubeInOut, startDelay: FlxG.random.float(0, 0.75)});
			case 148:
				if (skull != null)
				{
					FlxTween.tween(skull, {alpha: 0.15}, 0.15, {ease: FlxEase.backOut});
					skull.animation.play('y', true);
				}
			case 386:
				var black = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
				black.setGraphicSize(FlxG.width, FlxG.height);
				black.updateHitbox();
				black.cameras = [camOther];
				black.scrollFactor.set();
				black.alpha = 0;
				add(black);
				FlxTween.tween(black, {alpha: 1}, 1.5, {ease: FlxEase.sineOut});
		}
	}

	function snowNum(from:Float, to:Float, time:Float, set:Float->Void)
		FlxTween.num(from, to, time, {ease: FlxEase.sineInOut}, set);

	function snowBeat(beat:Int)
	{
		if (snow == null) return;
		var speed = function(to:Float, time:Float) snowNum(snowSpeed, to, time, function(v:Float) snowSpeed = v);
		var alpha = function(from:Float, to:Float, time:Float) snowNum(from, to, time, function(v:Float) snow.alpha = v);
		switch (beat)
		{
			case 85:
				snow.alpha = 0;
				snow.color = 0xFFEB6083;
			case 86:
				snowShader.setFloat('iSpeed', 0.9);
			case 87:
				alpha(0, 1, 1.6);
				speed(5, 1.6);
				snowNum(snowWidth, 0.9, 1.6, function(v:Float) snowWidth = v);
			case 120:
				speed(4.3, 1);
			case 152:
				speed(3.8, 1);
			case 184:
				speed(5.7, 0.3);
			case 216:
				speed(0.4, 0.3);
				alpha(1, 0.6, 1);
			case 240:
				speed(3.2, 3);
				alpha(0.6, 1, 3);
			case 264:
				speed(0.3, 3);
			case 280:
				speed(5, 3);
			case 312:
				speed(2.4, 3);
			case 344:
				speed(7, 4);
		}
	}

	/** Las flechas y la barra entran desde arriba (o desde abajo) con el resto del HUD. */
	function slideHud()
	{
		var from:Float = down ? 25 : -25;
		for (strum in play.playerStrums.members)
		{
			if (strum == null) continue;
			var y:Float = strum.y;
			var alpha:Float = strum.alpha;
			strum.y = y + from;
			strum.alpha = 0;
			FlxTween.tween(strum, {y: y, alpha: alpha}, 0.5, {ease: FlxEase.cubeOut});
		}
		var bar = play.healthBar;
		var y:Float = bar.y;
		bar.y = y - from;
		FlxTween.tween(bar, {y: y}, 0.5, {ease: FlxEase.cubeOut});
	}

	function laugh(x:Float, y:Float)
	{
		if (clear) return;
		var spr = new FlxSprite(x, y).loadGraphic(Paths.image(MALL + 'ha'));
		// la imagen esta a 3/4
		spr.scale.set(0.9 * 4 / 3, 0.9 * 4 / 3);
		spr.origin.set(spr.frameWidth * 0.5, spr.frameHeight * 0.5);
		spr.angle = FlxG.random.float(-10, 10);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		add(spr);
		haha.push(spr);
		FlxTween.tween(spr, {'scale.x': 1.1 * 4 / 3, 'scale.y': 1.1 * 4 / 3, angle: spr.angle + FlxG.random.float(-7, 7)}, 0.15,
			{ease: FlxEase.cubeOut});
	}

	function endLaughs()
	{
		for (spr in haha)
			FlxTween.tween(spr, {'scale.x': 0.5 * 4 / 3, 'scale.y': 0.5 * 4 / 3, angle: spr.angle + FlxG.random.float(-10, 10), alpha: 0}, 0.25, {
				ease: FlxEase.cubeOut,
				onComplete: function(_)
				{
					remove(spr, true);
					spr.destroy();
				}
			});
		haha = [];
	}

	function updateSubtitle()
	{
		var time:Float = Conductor.songPosition;
		var found:Int = -1;
		for (i in 0...lines.length)
			if (time >= lines[i].start && time < lines[i].end)
			{
				found = i;
				break;
			}
		if (found == shownLine) return;
		shownLine = found;
		subtitle.visible = subtitleBox.visible = found >= 0;
		if (found < 0) return;
		var parts:Array<Dynamic> = lines[found].parts;
		var text:String = '';
		var ranges:Array<Array<Int>> = [];
		for (part in parts)
		{
			var piece:String = part[0];
			var color:String = part[1];
			var size:Int = part[2] == null ? 0 : part[2];
			if (color != '' || size > 0) ranges.push([text.length, text.length + piece.length, color == '' ? FlxColor.WHITE : FlxColor.fromString(color), size]);
			text += piece;
		}
		subtitle.clearFormats();
		subtitle.text = text;
		for (range in ranges)
		{
			var format = new flixel.text.FlxText.FlxTextFormat(range[2]);
			if (range[3] > 0) @:privateAccess format.format.size = range[3];
			subtitle.addFormat(format, range[0], range[1]);
		}
		// FlxText mide el ancho antes de aplicar los tamanos por palabra: se pinta dos veces, o la frase sale cortada
		@:privateAccess
		{
			subtitle.regenGraphic();
			subtitle._regen = true;
		}
		// la caja oscura del mod, del tamano del texto y apoyada siempre en el mismo sitio
		var boxWidth:Int = Math.ceil(subtitle.width) + 6, boxHeight:Int = Math.ceil(subtitle.height);
		subtitleBox.makeGraphic(boxWidth, boxHeight, FlxColor.TRANSPARENT, true);
		flixel.util.FlxSpriteUtil.drawRoundRect(subtitleBox, 0, 0, boxWidth, boxHeight, 12, 12, FlxColor.BLACK);
		subtitleBox.x = (FlxG.width - boxWidth) / 2;
		subtitleBox.y = ClientPrefs.data.downScroll ? SUBTITLE_EDGE : FlxG.height - SUBTITLE_EDGE - boxHeight;
		subtitle.setPosition((FlxG.width - subtitle.width) / 2, subtitleBox.y);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (startDue)
		{
			startDue = false;
			if (introDue) startIntro();
			else startAgain();
		}
		if (introOn) updateIntro();
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		hideOpponent();
		if (play.paused) return;

		if (snow != null)
		{
			snowTime += elapsed * snowSpeed * play.playbackRate;
			snowShader.setFloat('iTime', snowTime);
			snowShader.setFloat('iWidth', snowWidth);
		}
		if (!low && curBeat > 92)
		{
			swayTime += elapsed;
			for (i in 0...hangers.length)
				hangers[i].offset.y = hangerBase[i] + Math.sin(swayTime / 1.5 * hangerSpeed[i]) * 40;
		}
		if (!introOn) updateSubtitle();

		if (eventOn && canHit)
		{
			if (play.autoMechanics && !noDodge)
			{
				if (beatNow() >= targetBeat) pressFinal();
			}
			else if (!play.cpuControlled && Controls.instance.justPressed('dodge')) pressFinal();
		}
		if (eventOn && canHit && curBeat - startBeat >= eventBeats + 1)
		{
			canHit = false;
			endEvent('miss');
		}
		if (warnTimes.length > 0 && Conductor.songPosition >= warnTimes[0] - play.warnAhead() * 1000)
		{
			warnTimes.shift();
			play.earsCue();
		}

		// con la vida recortada no se pasa de lo que queda
		if (play.health > 2 - sucked) play.health = 2 - sucked;
		placeSuck();
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (introSound != null) introSound.pause();
		if (Std.isOfType(SubState, substates.GameOverSubstate))
		{
			camGame.filters = null;
			camGame.zoom = 0.44; // el zoom de la muerte del mod (0,4 x 1,1); el punto, en camera_position del personaje
			for (spr in [(doorHint : FlxSprite), subtitle, subtitleBox]) if (spr != null) spr.visible = false;
		}
	}

	override function closeSubState()
	{
		super.closeSubState();
		if (introOn && introSound != null) introSound.resume();
	}

	override function destroy()
	{
		if (poopTween != null) poopTween.cancel();
		if (crossTween != null) crossTween.cancel();
		if (iconTween != null) iconTween.cancel();
		if (introTweens != null) for (tween in introTweens) if (tween != null) tween.cancel();
		super.destroy();
	}
}

/** Una silueta de un personaje, desplazada: su dibujo del momento, en azul. */
@:access(flixel.FlxBasic)
class AnimaniaGhost extends flixel.FlxBasic
{
	public var shift:Float = 0;
	public var strength:Float = 0.6;

	var char:Character;

	public function new(char:Character)
	{
		super();
		this.char = char;
	}

	override function draw()
	{
		if (char == null || !char.visible || strength <= 0.005) return;
		var x:Float = char.x;
		var shader = char.shader;
		var alpha:Float = char.alpha;
		char.x += shift;
		char.shader = null;
		char.setColorTransform(0, 0, 0, alpha * strength, 0x66, 0xFF, 0xFF, 0);
		char.draw();
		char.setColorTransform(1, 1, 1, alpha, 0, 0, 0, 0);
		char.x = x;
		char.shader = shader;
	}
}

/** La muerte del mod, medida en video (28/12/2026): BF conserva el filtro de color del escenario, y al reintentar el fundido espera dos segundos. */
class WinterGameOver extends substates.GameOverCustom
{
	var stage:AnimaniaWinterStage;

	public function new(stage:AnimaniaWinterStage)
	{
		super();
		this.stage = stage;
		endFadeDelay = 2;
	}

	override function create()
	{
		var shade = stage.adjustColor();
		if (shade != null) sub.boyfriend.shader = shade;
		FlxG.camera.followLerp = 0.02; // la mitad de la suya, como en V-Slice: el doble de rapida que la de Psych
	}
}
