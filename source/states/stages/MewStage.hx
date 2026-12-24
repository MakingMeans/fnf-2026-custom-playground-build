package states.stages;

import backend.BaseStage.Countdown;
import flixel.tweens.FlxEase.EaseFunction;
import objects.Character;
import objects.Note;
import openfl.filters.ShaderFilter;
import psychlua.LuaUtils;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.MewMods;
import substates.GameOverSubstate;

/**
 * Lo comun de las tres canciones de Mew4Mew (mod de NightmareVision): port de sus scripts globales (ui.hx, Events.hx,
 * Lyrics.hx, Chant.hx), de shadows.hx, death.hx, notes.hx y el enganche de sus modcharts (MewMods).
 *  - HUD: la barra con su marco de corazones, sin reloj ni carteles de puntuacion, y un borde alrededor de la pantalla.
 *  - Eventos: Song Credit, White Camera Flash, Lyrics, Lyric Seperation y Chants.
 *  - Sombras de los dos personajes reflejadas en el suelo, colores de flecha por cantante y las frases de Pink al morir.
 *  - Con la carta morada (o su bloqueo) las flechas no se mueven (MewMods).
 * Cada cancion hereda de aqui: su escenario, `plan()` (lo que pasa en cada paso) y `modchart()`.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class MewStage extends BaseStage
{
	static final ART:String = 'mew-mew/';
	static final LANE_PLAYER:Array<FlxColor> = [0xFFBE98C7, 0xFFFFFFFF, 0xFF9B81A4];
	static final LANE_PINK:Array<FlxColor> = [0xFFFC6DCF, 0xFFFFFFFF, 0xFFD45DAB];

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var mods:MewMods;
	var schedule:Array<{step:Float, run:Void->Void}>;
	var next:Int;
	/** Lo que se enciende y apaga a mitad de cancion y actua en cada pulso (como las variables de los .hx). */
	var flags:Map<String, Bool>;

	// camara
	var black:FlxSprite;
	var blackBack:FlxSprite;
	var white:FlxSprite;
	var cameraBounce:Bool;

	// HUD
	var border:FlxSprite;
	var barBack:FlxSprite;
	var barFill:FlxSprite;
	var barOpp:FlxSprite;
	var barFrame:FlxSprite;
	var whiteFlash:FlxSprite;
	var credit:FlxText;
	var lyricOne:FlxText;
	var lyricTwo:FlxText;
	var chorusBounce:Bool;
	var separated:Bool;
	var chantOne:FlxText;
	var chantTwo:FlxText;

	var shadowSprites:Array<{sprite:FlxSprite, char:Character, floor:Float, stretch:Float}>;
	var shadowAlpha:Float;

	var pink:ErrorHandledRuntimeShader;
	var chroma:ErrorHandledRuntimeShader;
	var pinkValue:Float;
	var chromaValue:Float;

	var voiceLine:flixel.sound.FlxSound;
	var voiceAsked:Bool;

	override function create()
	{
		schedule = [];
		next = 0;
		flags = new Map();
		cameraBounce = false;
		chorusBounce = false;
		separated = false;
		shadowSprites = [];
		shadowAlpha = 0.4;
		pinkValue = chromaValue = 0;
		voiceAsked = false;
		play.songCard = false; // su "Song Credit" hace de rotulo
	}

	/** Un color que tapa mucho mas que la pantalla, para ponerlo en la camara de juego. */
	function screenBlock(color:FlxColor, alpha:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, color);
		spr.scale.set(FlxG.width * 6, FlxG.height * 6);
		spr.updateHitbox();
		spr.screenCenter();
		spr.scrollFactor.set();
		spr.alpha = alpha;
		return spr;
	}

	function image(name:String, x:Float, y:Float, scale:Float = 1):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(ART + name));
		spr.scale.set(scale, scale); // sin updateHitbox, como en el mod: crece o encoge desde su centro
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	/** El centro del fondo (bg1.getGraphicMidpoint()). */
	function center():FlxPoint
		return FlxPoint.get(0, 0);

	function borderName():String
		return 'borderAlt';

	override function createPost()
	{
		for (note in play.unspawnNotes) paint(note);

		white = screenBlock(FlxColor.WHITE, 0);
		addBehindDad(white);
		blackBack = screenBlock(FlxColor.BLACK, 0);
		addBehindDad(blackBack);
		black = screenBlock(FlxColor.BLACK, 0);
		add(black);

		makeShadows();
		makeHUD();
		mods = new MewMods(play);
		modchart();
		plan();
		schedule.sort(function(a, b) return a.step == b.step ? 0 : (a.step < b.step ? -1 : 1));
		for (i in 1...14) Paths.sound('mew-mew/gameover_$i');

		if (ClientPrefs.data.shaders && !ClientPrefs.data.lowQuality)
		{
			pink = play.createRuntimeShader('mew-blue');
			pink.setFloat('pix', 0.000001); // el pixelado de su sombreador, apagado
			pink.setFloat('hue', -0.15);
			pink.setFloat('hueBlend', 0);
			pink.setFloat('AMT', 0);
			pink.setFloat('SPEED', 0);
			pink.setFloat('iTime', 0);
			chroma = play.createRuntimeShader('mew-chromatic');
			setChroma(0);
		}
	}

	function paint(note:Note)
	{
		var colors:Array<FlxColor> = noteColors(note);
		note.rgbShader.r = colors[0];
		note.rgbShader.g = colors[1];
		note.rgbShader.b = colors[2];
		note.noteSplashData.r = colors[0];
		note.noteSplashData.g = colors[1];
		note.noteSplashData.b = colors[2];
	}

	function noteColors(note:Note):Array<FlxColor>
		return note.mustPress ? LANE_PLAYER : LANE_PINK;

	function modchart() {}
	function plan() {}

	function at(step:Float, run:Void->Void)
		schedule.push({step: step, run: run});

	// ---------------------------------------------------------------- HUD (ui.hx, Events.hx, Lyrics.hx, Chant.hx)
	function makeHUD()
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var y:Float = down ? 70 : 590;
		var hidden:Bool = ClientPrefs.data.hideHud;
		barFrame = image('healthBar', 0, 0, 0.85);
		barFrame.updateHitbox();
		barFrame.screenCenter(X);
		barFrame.y = y - barFrame.height / 2;
		var left:Float = barFrame.x + 409 * 0.85;
		var top:Float = barFrame.y + 22 * 0.85;
		barOpp = new FlxSprite(left, top).makeGraphic(1, 1, FlxColor.WHITE);
		barOpp.origin.set();
		barFill = new FlxSprite(left, top).makeGraphic(1, 1, FlxColor.WHITE);
		barFill.origin.set();
		for (spr in [barOpp, barFill, barFrame])
		{
			spr.cameras = [camHUD];
			spr.visible = !hidden;
			play.uiGroup.insert(play.uiGroup.members.indexOf(play.iconP1), spr);
		}
		play.healthBar.visible = false;
		play.timeBar.visible = play.timeTxt.visible = false;
		play.showRating = play.showComboNum = false;
		play.updateTime = false;
		play.scoreTxt.font = Paths.font('Deltarune.ttf');
		play.scoreTxt.size = 24;
		play.scoreTxt.borderSize = 2.2;
		play.scoreTxt.antialiasing = false;
		play.scoreTxt.y = y + 40;

		border = image(borderName(), 0, 0);
		border.cameras = [camOther];
		add(border);

		whiteFlash = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE);
		whiteFlash.cameras = [camHUD];
		whiteFlash.alpha = 0;
		add(whiteFlash);

		credit = label(0, 0, 49, FlxColor.BLACK, 2.5);
		var meta:{title:String, composer:String} = songInfo();
		credit.text = meta.title + '\n------------------\n' + meta.composer;
		credit.screenCenter();
		credit.alpha = 0;

		lyricOne = label(0, down ? 200 : 520, 32, FlxColor.PINK, 2);
		lyricOne.alpha = 0;
		lyricTwo = label(0, lyricOne.y, 32, 0xFFBE98C7, 2);
		lyricTwo.alpha = 0.5;
		chantOne = label(0, FlxG.height / 2 - 40, 65, FlxColor.BLACK, 4.5);
		chantTwo = label(0, chantOne.y, 65, FlxColor.BLACK, 4.5);
	}

	function songInfo():{title:String, composer:String}
		return {title: '', composer: ''};

	function label(x:Float, y:Float, size:Int, outline:FlxColor, borderSize:Float):FlxText
	{
		var text:FlxText = new FlxText(x, y, 0, '', size);
		text.setFormat(Paths.font('Deltarune.ttf'), size, FlxColor.WHITE, CENTER, OUTLINE, outline);
		text.borderSize = borderSize;
		text.antialiasing = false;
		text.cameras = [camOther];
		add(text);
		return text;
	}

	function updateHealthBar()
	{
		var width:Float = 590 * 0.85;
		var height:Float = 67 * 0.85;
		var share:Float = FlxMath.bound(play.health / 2, 0, 1);
		barOpp.color = FlxColor.fromRGB(dad.healthColorArray[0], dad.healthColorArray[1], dad.healthColorArray[2]);
		barFill.color = FlxColor.fromRGB(boyfriend.healthColorArray[0], boyfriend.healthColorArray[1], boyfriend.healthColorArray[2]);
		barOpp.scale.set(width, height);
		barFill.x = barOpp.x + width * (1 - share);
		barFill.scale.set(width * share, height);
		var y:Float = barFrame.y + barFrame.height / 2 - 75;
		play.iconP1.setPosition(barOpp.x + width - 45, y);
		play.iconP2.setPosition(barOpp.x - 105, y);
	}

	// ---------------------------------------------------------------- sombras (shadows.hx)
	function makeShadows()
	{
		if (ClientPrefs.data.lowQuality) return;
		for (char in [dad, boyfriend])
		{
			var sprite:FlxSprite = new FlxSprite();
			sprite.frames = char.frames;
			sprite.color = FlxColor.BLACK;
			sprite.flipY = true;
			sprite.antialiasing = char.antialiasing;
			var floor:Float = feet(char) - 6; // los pies, con el fotograma de reposo
			shadowSprites.push({sprite: sprite, char: char, floor: floor, stretch: 1.15});
			insert(members.indexOf(dadGroup), sprite);
		}
	}

	/** Donde queda en pantalla el borde de abajo del dibujo del fotograma actual. */
	static function feet(char:Character):Float
	{
		var frame = char.frame;
		var height:Float = frame.angle != 0 ? frame.frame.width : frame.frame.height;
		return char.y - char.offset.y + char.origin.y + (frame.offset.y + height - char.origin.y) * char.scale.y;
	}

	function updateShadows()
	{
		for (shadow in shadowSprites)
		{
			var char:Character = shadow.char;
			var sprite:FlxSprite = shadow.sprite;
			if (char.frame == null) continue;
			sprite.frame = char.frame;
			sprite.flipX = char.flipX;
			sprite.origin.copyFrom(char.origin);
			sprite.offset.set();
			sprite.scale.set(char.scale.x, char.scale.y * shadow.stretch);
			// el dibujo, del reves: su borde de arriba toca los pies (y se separa lo mismo que el personaje al saltar)
			var frame = char.frame;
			var height:Float = frame.angle != 0 ? frame.frame.width : frame.frame.height;
			var top:Float = frame.sourceSize.y - frame.offset.y - height;
			var gap:Float = shadow.floor - feet(char);
			sprite.setPosition(char.x - char.offset.x, shadow.floor + gap * shadow.stretch - char.origin.y - (top - char.origin.y) * sprite.scale.y);
			sprite.alpha = shadowAlpha * char.alpha;
			sprite.visible = char.visible;
		}
	}

	function fadeShadows(to:Float, time:Float)
		FlxTween.num(shadowAlpha, to, Math.max(0.001, time), null, function(v:Float) shadowAlpha = v);

	// ---------------------------------------------------------------- camara
	/** Segundos que duran `beats` pulsos ("crotchet/500" del mod son dos). */
	inline function beats(count:Float):Float
		return Conductor.crochet / 1000 * count / play.playbackRate;

	function camPoint(char:Character):FlxPoint
	{
		var point:FlxPoint = char.getMidpoint();
		if (char == boyfriend)
		{
			point.x += -100 - char.cameraPosition[0] + play.boyfriendCameraOffset[0];
			point.y += -100 + char.cameraPosition[1] + play.boyfriendCameraOffset[1];
		}
		else
		{
			point.x += 150 + char.cameraPosition[0] + play.opponentCameraOffset[0];
			point.y += -100 + char.cameraPosition[1] + play.opponentCameraOffset[1];
		}
		return point;
	}

	/** snapCamToPos(..., true): la camara se planta ahi y se queda. */
	function snap(x:Float, y:Float)
	{
		play.isCameraOnForcedPos = true;
		FlxTween.cancelTweensOf(camFollow);
		camFollow.setPosition(x, y);
		camGame.snapToTarget();
	}

	function snapCenter()
	{
		var point:FlxPoint = center();
		snap(point.x, point.y);
		point.put();
	}

	function snapOn(char:Character)
	{
		var point:FlxPoint = camPoint(char);
		snap(point.x, point.y);
		point.put();
	}

	function glideCenter(time:Float, ease:EaseFunction)
	{
		play.isCameraOnForcedPos = true;
		var point:FlxPoint = center();
		FlxTween.cancelTweensOf(camFollow);
		FlxTween.tween(camFollow, {x: point.x, y: point.y}, time, {ease: ease});
		point.put();
	}

	/** La camara vuelve a seguir a quien canta. */
	function free()
	{
		play.isCameraOnForcedPos = false;
		FlxTween.cancelTweensOf(camFollow);
		play.moveCameraSection();
	}

	/** El zoom va hasta `value` y el zoom por defecto se queda en el. */
	function zoomTo(value:Float, time:Float, ?ease:EaseFunction)
	{
		FlxTween.cancelTweensOf(this, ['zoomValue']);
		zoomValue = camGame.zoom;
		FlxTween.tween(this, {zoomValue: value}, Math.max(0.001, time), {ease: ease == null ? FlxEase.linear : ease});
	}

	function setZoom(value:Float)
	{
		FlxTween.cancelTweensOf(this, ['zoomValue']);
		zoomValue = value;
	}

	/** Puente para los tweens de zoom: cada paso mueve la camara y su zoom por defecto a la vez. */
	var zoomValue(default, set):Float;

	function set_zoomValue(value:Float):Float
	{
		if (value > 0) camGame.zoom = play.defaultCamZoom = value;
		return zoomValue = value;
	}

	function fade(obj:Dynamic, to:Float, time:Float, ?ease:EaseFunction)
	{
		FlxTween.cancelTweensOf(obj, ['alpha']);
		if (time <= 0) obj.alpha = to;
		else FlxTween.tween(obj, {alpha: to}, time, {ease: ease == null ? FlxEase.linear : ease});
	}

	/** Las siluetas negras sobre blanco (con los destellos apagados, sobre gris). */
	function silhouettes()
	{
		white.alpha = ClientPrefs.data.flashing ? 1 : 0.35;
		FlxTween.cancelTweensOf(blackBack, ['alpha']);
		blackBack.alpha = 0;
		shadowAlpha = 0;
		for (char in singers()) char.color = FlxColor.BLACK;
	}

	function colorsBack(time:Float)
	{
		fade(white, 0, time);
		fade(blackBack, 0, time);
		fadeShadows(0.5, time);
		for (char in singers()) FlxTween.color(char, time / 2, FlxColor.BLACK, tint());
	}

	function singers():Array<Character>
		return [boyfriend, dad];

	function tint():FlxColor
		return FlxColor.WHITE;

	// ---------------------------------------------------------------- sombreadores
	function setFilters(on:Bool)
	{
		if (pink == null) return;
		var filters:Array<openfl.filters.BitmapFilter> = on ? [new ShaderFilter(pink), new ShaderFilter(chroma)] : [];
		camHUD.filters = filters;
	}

	function setChroma(value:Float)
	{
		if (chroma == null) return;
		chromaValue = value;
		chroma.setFloat('rOffset', value);
		chroma.setFloat('gOffset', -value);
		chroma.setFloat('bOffset', value);
	}

	/** El golpe de aberracion cromatica de sus transiciones. */
	function chromaHit(strength:Float, time:Float)
	{
		if (chroma == null || !ClientPrefs.data.flashing) return;
		setFilters(true);
		FlxTween.num(strength, 0, time, {ease: FlxEase.backOut}, setChroma);
	}

	/** El tono rosa de sus estribillos (HUD y escenario). */
	function pinkTo(value:Float, time:Float)
	{
		if (pink == null) return;
		setFilters(true);
		camGame.filters = [new ShaderFilter(pink)];
		FlxTween.num(pinkValue, value, Math.max(0.001, time), {
			onComplete: function(_) if (value <= 0) camGame.filters = []
		}, function(v:Float)
		{
			pinkValue = v;
			pink.setFloat('hueBlend', v * 0.6);
		});
	}

	// ---------------------------------------------------------------- cada fotograma
	override function startSong()
	{
		if (mods != null && !mods.ready) mods.begin();
	}

	override function countdownTick(count:Countdown, num:Int)
	{
		if (mods != null && !mods.ready && play.strumLineNotes.length >= 8) mods.begin();
	}

	override function update(elapsed:Float)
	{
		if (play.startedCountdown && !play.paused) run();
		if (mods != null)
		{
			if (!mods.ready && play.strumLineNotes.length >= 8) mods.begin();
			mods.update(elapsed);
		}
	}

	function run()
	{
		var step:Float = Conductor.songPosition / Conductor.stepCrochet;
		while (next < schedule.length && schedule[next].step <= step)
			schedule[next++].run();
	}

	override function updatePost(elapsed:Float)
	{
		updateHealthBar();
		updateShadows();
		play.camOther.visible = true;
	}

	// ---------------------------------------------------------------- pulsos
	override function beatHit()
	{
		if (flags.get('beatStreak') && ClientPrefs.data.camZooms && camGame.zoom < 1.35)
		{
			var strong:Bool = flags.get('strong');
			camGame.zoom += strong ? 0.03 : 0.015;
			camHUD.zoom += strong ? 0.06 : 0.03;
		}
		if (cameraBounce)
		{
			var point:FlxPoint = center();
			FlxTween.cancelTweensOf(camFollow);
			FlxTween.tween(camFollow, {x: point.x + (curBeat % 2 == 0 ? 250 : -250)}, beats(1), {ease: FlxEase.circOut});
			point.put();
		}
		var side:Float = curBeat % 2 == 0 ? 1 : -1;
		for (icon in [play.iconP1, play.iconP2])
		{
			FlxTween.cancelTweensOf(icon, ['angle']);
			icon.angle = 10 * side;
			FlxTween.tween(icon, {angle: 0}, beats(0.66), {ease: FlxEase.cubeOut});
		}
		if (chorusBounce)
			for (text in [lyricOne, lyricTwo])
			{
				FlxTween.cancelTweensOf(text, ['angle']);
				text.angle = 2.5 * side;
				FlxTween.tween(text, {angle: 0}, beats(0.66), {ease: FlxEase.circOut});
			}
		if (flags.get('blurBeat')) chromaHit(curBeat % 2 == 0 ? 0.005 : -0.005, beats(1));
		modBeat();
	}

	/** El giro entero de la camara de sus transiciones. */
	function spin(time:Float)
	{
		if (!ClientPrefs.data.flashing) return;
		FlxTween.cancelTweensOf(camGame, ['angle']);
		camGame.angle = 0;
		FlxTween.tween(camGame, {angle: 360}, time, {ease: FlxEase.circInOut, onComplete: function(_) camGame.angle = 0});
	}

	/** Los golpes de flecha de cada pulso de sus modcharts (onBeatHit), segun lo que este encendido. */
	function modBeat()
	{
		if (mods == null) return;
		var step:Float = curBeat * 4;
		var even:Bool = curBeat % 2 == 0;
		var base:Float = MewMods.scrollY();
		inline function hit(mod:String, peak:Float, length:Float, ease:String)
		{
			mods.at(step, mod, peak);
			mods.to(step + 1, step + length, mod, 0, ease);
		}
		if (flags.get('miniBeat'))
		{
			hit('miniY', -0.1, 4, 'cubeOut');
			hit('miniX', -0.1, 4, 'cubeOut');
		}
		if (flags.get('bounceZ')) hit('localrotateZ', even ? 0.1 : -0.1, 4, 'circOut');
		if (even)
		{
			if (flags.get('reverseY')) mods.to(step + 1, step + 4, 'transformY', reverseTarget(), 'circOut');
			if (flags.get('wiggle')) hit('drunk', 1, 8, 'cubeOut');
			if (flags.get('rotZ')) hit('localrotateZ', 0.1, 4, 'circOut');
			if (flags.get('rotate'))
				for (i => angle in [-20, -10, 10, 20]) hit('confusion$i', angle, 8, 'backOut');
			if (flags.get('mini'))
			{
				hit('miniY', -0.1, 4, 'backOut');
				hit('miniX', -0.1, 4, 'backOut');
			}
		}
		else
		{
			if (flags.get('reverseY')) mods.to(step + 1, step + 4, 'transformY', base, 'circIn');
			if (flags.get('wiggleTwo')) hit('drunk', 1, 8, 'cubeOut');
			if (flags.get('rotZ')) hit('localrotateZ', -0.1, 4, 'circOut');
			if (flags.get('drunkTwo')) hit('tipsy', 1.5, 8, 'backOut');
		}
	}

	/** Hasta donde suben las flechas en los pulsos pares de "reverseY" (cambia en cada cancion). */
	function reverseTarget():Float
		return -50;

	function turn(names:Array<String>, on:Bool)
		for (name in names) flags.set(name, on);

	// ---------------------------------------------------------------- eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		var time:Float = flValue2 != null ? Math.max(0.001, flValue2 / play.playbackRate) : 1;
		switch (eventName)
		{
			case 'Song Credit':
				fade(credit, value1.toLowerCase().trim() == 'on' ? 1 : 0, time);

			case 'White Camera Flash':
				if (!ClientPrefs.data.flashing || flValue1 == null) return;
				whiteFlash.alpha = flValue1;
				fade(whiteFlash, 0, time);

			case 'Lyrics':
				lyrics(value1, value2);

			case 'Lyric Seperation':
				switch (value1.toLowerCase().trim())
				{
					case 'on': separate(true);
					case 'off': separate(false);
				}
				switch (value2.toLowerCase().trim())
				{
					case 'on': chorusBounce = true;
					case 'off': chorusBounce = false;
				}

			case 'Chants':
				for (i => chant in [chantOne, chantTwo])
				{
					FlxTween.cancelTweensOf(chant, ['alpha']);
					chant.text = value1.toUpperCase();
					chant.alpha = 1;
					chant.x = (i == 0 ? 95 : 1185) - chant.width / 2;
					if (value2.toLowerCase().trim() == 'on') FlxTween.tween(chant, {alpha: 0}, beats(0.66));
				}
		}
	}

	function lyrics(value1:String, value2:String)
	{
		var second:String = value2 == 'echo' ? value1 : value2;
		if (second != lyricTwo.text) stretch(lyricTwo);
		lyricTwo.text = second;
		if (value1 == 'alpha') fade(lyricOne, 0, beats(1));
		else
		{
			if (value1 != lyricOne.text) stretch(lyricOne);
			if (lyricOne.alpha < 1) fade(lyricOne, 1, beats(1));
			lyricOne.text = value1;
		}
		lyricOne.screenCenter(X);
		lyricTwo.screenCenter(X);
	}

	function stretch(text:FlxText)
	{
		FlxTween.cancelTweensOf(text.scale);
		text.scale.x = 1.05;
		FlxTween.tween(text.scale, {x: 1}, beats(0.5), {ease: FlxEase.cubeOut});
	}

	function separate(on:Bool)
	{
		if (on == separated) return;
		separated = on;
		FlxTween.cancelTweensOf(lyricTwo, ['y']);
		var y:Float = lyricOne.y + (on ? (ClientPrefs.data.downScroll ? 35 : -35) : 0);
		FlxTween.tween(lyricTwo, {y: y, alpha: on ? 0.75 : 0}, beats(1), {ease: on ? FlxEase.cubeOut : FlxEase.backIn});
	}

	// ---------------------------------------------------------------- game over (death.hx)
	override function openSubState(SubState:flixel.FlxSubState)
	{
		if (!Std.isOfType(SubState, GameOverSubstate) || voiceAsked) return;
		voiceAsked = true;
		var wait:FlxTimer = new FlxTimer().start(0.6, function(_)
		{
			if (GameOverSubstate.instance == null) return;
			if (FlxG.sound.music != null) FlxG.sound.music.volume = 0.2;
			voiceLine = FlxG.sound.play(Paths.sound('mew-mew/gameover_' + FlxG.random.int(1, 13)), 1, false, null, true, function()
			{
				if (GameOverSubstate.instance != null && FlxG.sound.music != null) FlxG.sound.music.fadeIn(0.25, FlxG.sound.music.volume, 1);
			});
		});
		FlxG.signals.postUpdate.addOnce(function() wait.active = true); // PlayState para todos los temporizadores justo despues de esto
	}

	override function destroy()
	{
		if (mods != null) mods.stop();
		mods = null;
		super.destroy();
	}
}
