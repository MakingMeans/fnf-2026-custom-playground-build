package states.stages;

import backend.CardLife;
import backend.Cards;
import objects.HealthIcon;
import objects.Note;
import objects.VideoSprite;
import openfl.filters.ShaderFilter;
import psychlua.LuaUtils;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import flixel.tweens.FlxTween.FlxTweenType;
import flixel.util.FlxStringUtil;
import states.stages.objects.SonicStartScreen;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * "Fight or Flight" (Vs Sonic.exe, carpeta STARVED), escenario "starved". Port de stages/starved.hx y de
 * data/fight-or-flight/*.lua y gameOver.hx del mod (tools/ports/sonic_exe_extras.py):
 *  - El plato de television de Starved con los animales (cada uno con su version oscura) y BF (Tails) delante con
 *    scroll 2. Cuatro sombreadores en las camaras del juego y del HUD (brillo/contraste/saturacion, aberracion
 *    cromatica, ondas y glitch); el evento "shaderTween" los anima.
 *  - Al cambiar de lado la seccion, zoom de 0.9 (rival) o 0.65 (BF); con "setShakeSection", cada dos secciones la
 *    pantalla tiembla y ondea. "starvedEvents flickerDark1/stopFlickerDark": viñeta negra que late.
 *  - "secondPhase": fadeout (todo a negro), fight (todo a rojo, Starved con sus animaciones -alt, flechas temblando),
 *    starved, fadein y fadefinalxd.
 *  - Barra de vida vertical a la derecha (healthBar.lua) con "Sacrifices" en lugar de fallos, y el miedo (mech.lua):
 *    sube con las notas del rival y los fallos, baja al acertar, y mientras haya miedo se pierde vida (con la carta azul,
 *    no). Las flechas del rival fuera de la pantalla y las del jugador en medio (script.lua; con la carta morada, no se
 *    mueven).
 *  - StartScreen.lua (tipo slide) y su game over (FightOrFlightGameOver: video de la muerte y otro en bucle).
 * De la casa (W5, 23/12/2026): acertar baja el miedo 0,14 (en el mod, 0,1; hasta el 28/12/2026, 0,3), la carta amarilla decide si un fallo no lo sube o lo sube el
 * doble, cada bloque amarillo lo baja 15 y su punto mas alto es la mision 'gauge'.
 * El video de intro del mod solo salia en el modo historia: aqui, la primera vez que se entra desde el mapa (`OverworldData.firstScene`) y
 * se salta manteniendo ESPACIO.
 */
@:access(states.PlayState)
class FightOrFlightStage extends SonicStage
{
	static inline final STAGE:String = 'fight-or-flight/stage/';

	var sprites:Array<StarvedSprite>;
	var vg:FlxSprite;
	var darkerVG:FlxSprite;

	var bloom:ErrorHandledRuntimeShader;
	var chrom:ErrorHandledRuntimeShader;
	var wave:ErrorHandledRuntimeShader;
	var glitch:ErrorHandledRuntimeShader;
	var shaderTweens:Map<String, FlxTween>;
	var shaderTime:Float;

	var inTrans:Bool;
	var shakeSection:Bool;
	var oldMustHit:Bool;
	var isDark:Bool;
	var dadSuffix:String;
	var strumsPlaced:Bool;
	var strumPositions:Array<FlxPoint>;

	var fear:Float;
	var fearBar:FlxSprite;
	var fearFill:FlxSprite;
	var fearBG:FlxSprite;
	var starvedHUD:FightOrFlightHUD;
	var firstPlay:Bool;

	override function create()
	{
		super.create();
		Paths.forceGPUCaching = true; // fondos de 3200x2800 y los dos atlas: solo en la grafica
		play.songCard = false;
		firstPlay = !PlayState.seenCutscene;
		if (!firstPlay) play.skipCountdown = true; // StartScreen.lua: al reintentar, ni titulo ni espera
		splashStyle = states.stages.objects.SonicSplashes.blood();
		GameOverSubstate.custom = new FightOrFlightGameOver();
		GameOverSubstate.deathSoundName = ''; // gameOver.hx: 'empty'
		inTrans = shakeSection = oldMustHit = isDark = strumsPlaced = false;
		dadSuffix = '';
		fear = 0;
		shaderTime = 0;
		shaderTweens = new Map();
		strumPositions = [for (i in 0...8) FlxPoint.get()];

		sprites = [
			new StarvedSprite('sky', -1220, -1250, 0.8, 0.4),
			new StarvedSprite('bg', -1350, -1300, 0.8, 0.6),
			new StarvedSprite('tv', 40, -680, 1.5, 1, 1.35).animated('tv', false),
			new StarvedSprite('floor', -1610, -1450, 0.8),
			new StarvedSprite('metal', -650, -500, 0.38).animated(null, false, true),
			new StarvedSprite('tails', -290, -410, 0.45).animated(null, false, true),
			new StarvedSprite('starv', 150, -480, 0.4).animated('starvTV', false, true),
			new StarvedSprite('bee', -520, -150, 0.7).darkVariant(),
			new StarvedSprite('moto', -1000, 120, 0.9).darkVariant(),
			new StarvedSprite('sonic', -550, 240, 1.15).darkVariant(),
			new StarvedSprite('shoe', 300, 320, 0.8).darkVariant(),
			new StarvedSprite('picky', -870, 400, 1).darkVariant(),
			new StarvedSprite('mrcrabs', 200, -60, 1.3).darkVariant(),
			new StarvedSprite('pocky', 400, 230, 0.7).darkVariant(),
			new StarvedSprite('ricky', -1300, -1000, 0.6, 1.7).darkVariant(),
			new StarvedSprite('cucky', -50, -900, 0.5, 1.5).darkVariant().inFront(),
			new StarvedSprite('flicky', -300, -1100, 0.8, 2.2).darkVariant(),
			new StarvedSprite('fish', -1500, 250, 1.2, 2).darkVariant(),
			new StarvedSprite('light', -1350, -1300, 0.8).inFront()
		];
		for (spr in sprites)
		{
			spr.build(STAGE);
			if (spr.front) continue; // en createPost, delante de los personajes
			add(spr.sprite);
			if (spr.dark != null) add(spr.dark);
		}
		tv = sprites[2].sprite;
		starvTV = sprites[6].sprite;

		// la viñeta del escenario (detras del HUD) y la negra que late
		vg = new FlxSprite().loadGraphic(Paths.image('fight-or-flight/vinevrom'));
		vg.cameras = [camHUD];
		add(vg);
		darkerVG = new FlxSprite().loadGraphic(Paths.image('sonic_exe/VG'));
		darkerVG.cameras = [camHUD];
		darkerVG.color = FlxColor.BLACK;
		darkerVG.alpha = 0;
		add(darkerVG);

		setStartCallback(function()
		{
			if (firstPlay && states.OverworldState.fromOverworld && backend.OverworldData.firstScene('fight-or-flight'))
			{
				var video = play.startVideo('fight-or-flight/intro');
				if (video != null)
				{
					camGame.visible = camHUD.visible = false;
					var onEnd:Void->Void = video.finishCallback;
					video.finishCallback = video.onSkip = function()
					{
						camGame.visible = camHUD.visible = true;
						camGame.snapToTarget();
						SonicStartScreen.slide(play, 'fight-or-flight/StartScreen');
						onEnd();
					};
					return;
				}
			}
			if (firstPlay) SonicStartScreen.slide(play, 'fight-or-flight/StartScreen');
			startCountdown();
		});
	}

	var tv:FlxSprite;
	var starvTV:FlxSprite;

	override function createPost()
	{
		super.createPost();
		boyfriend.scrollFactor.set(2, 2);
		for (spr in sprites)
		{
			if (!spr.front) continue;
			add(spr.sprite);
			if (spr.dark != null) add(spr.dark);
		}

		starvedHUD = new FightOrFlightHUD(play, vg);
		play.saveCounter = function():Dynamic return {fear: fear, reserve: windReserve};
		play.loadCounter = function(v:Dynamic)
		{
			fear = v.fear;
			windReserve = v.reserve;
		};
		play.blockCounter = function(n:Int) fear = Math.max(0, fear - 15 * n);
		// mech.lua: la barra del miedo
		fearBG = fearPart(new FlxSprite(1194, 213.5).loadGraphic(Paths.image('fight-or-flight/fearbarBG')));
		fearFill = fearPart(new FlxSprite(1230, 233.5).makeGraphic(12, 254, FlxColor.RED));
		fearBar = fearPart(new FlxSprite(1194, 213.5).loadGraphic(Paths.image('fight-or-flight/fearbar')));
		updateFear();

		if (ClientPrefs.data.shaders)
		{
			bloom = play.createRuntimeShader('fight-or-flight-brightness');
			chrom = play.createRuntimeShader('fight-or-flight-chromabber');
			wave = play.createRuntimeShader('fight-or-flight-wavyDistortion');
			glitch = play.createRuntimeShader('fight-or-flight-followedglitch');
			bloom.setFloat('brightness', 0);
			bloom.setFloat('contrast', 1);
			bloom.setFloat('saturation', 1);
			chrom.setFloat('amount', 0.2);
			wave.setFloat('amount', 0);
			glitch.setFloat('size', 0.001);
			for (shader in [wave, glitch]) shader.setFloat('iTime', 0);
			if (!ClientPrefs.data.lowQuality)
			{
				var filters:Array<openfl.filters.BitmapFilter> = [for (shader in [bloom, chrom, wave, glitch]) new ShaderFilter(shader)];
				camGame.filters = filters;
				camHUD.filters = filters;
			}
		}
	}

	/** Debajo de las dos viñetas, como la barra de vida: mech.lua las anade detras de los personajes, y ellas van delante. */
	function fearPart(spr:FlxSprite):FlxSprite
	{
		spr.cameras = [camHUD];
		spr.antialiasing = ClientPrefs.data.antialiasing;
		if (Curses.hudHidden()) spr.visible = false;
		play.insert(play.members.indexOf(vg), spr);
		return spr;
	}

	function updateFear()
	{
		var f:Float = FlxMath.bound(fear / 100, 0, 1);
		fearFill.setGraphicSize(12, FlxMath.lerp(1, 254, f));
		fearFill.updateHitbox();
		fearFill.y = 213.5 + FlxMath.lerp(274, 20, f);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		shaderTime += elapsed;
		if (wave != null)
		{
			wave.setFloat('iTime', shaderTime);
			glitch.setFloat('iTime', shaderTime);
		}
	}

	var windReserve:Float = -1;

	/** Sube el miedo; con la Wind-up Key, los primeros 25 puntos no cuentan. */
	function scare(amount:Float)
	{
		if (windReserve < 0) windReserve = backend.Items.windReserve();
		var eaten:Float = Math.min(windReserve, amount);
		windReserve -= eaten;
		fear += amount - eaten;
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (starvedHUD != null) starvedHUD.update(elapsed);
		if (fearFill != null) updateFear();
		play.trackGauge(FlxMath.bound(fear, 0, 100));
		// mech.lua: el miedo quita vida mientras quede (si es negativo, la da)
		if (play.health >= 0.1 && !play.isDead && play.startedCountdown)
		{
			var amount:Float = fear / 100 * 0.2 * elapsed;
			if (amount > 0) play.drainHealth(amount);
			else play.health -= amount;
		}

		// script.lua: en cuanto hay flechas, las del rival fuera y las del jugador en medio
		if (!strumsPlaced && play.startedCountdown && play.strumLineNotes.length >= 8)
		{
			strumsPlaced = true;
			if (!Cards.on('purple'))
			{
				for (i => strum in play.opponentStrums.members) strum.x = -1000;
				var separation:Float = 50;
				for (i => strum in play.playerStrums.members)
					strum.x = FlxG.width / 2 + separation / 2 - (strum.width + separation * 2) * 4 / 2
						+ (strum.width + separation * (i > 1 ? (i == 3 ? 2.33 : 3) : 1)) * i;
			}
		}
		if (isDark && !Cards.on('purple'))
		{
			for (i => strum in play.strumLineNotes.members)
			{
				if (strum == null || i >= strumPositions.length) continue;
				strum.setPosition(strumPositions[i].x + FlxG.random.float(-1, 1), strumPositions[i].y + FlxG.random.float(-1, 1));
				strum.angle = FlxG.random.float(-1, 1);
			}
		}

		for (note in play.notes.members)
		{
			if (note == null || !note.exists || note.mustPress || note.wasGoodHit) continue;
			if (!note.extraData.exists('fofSuffix')) note.extraData.set('fofSuffix', note.animSuffix);
			note.animSuffix = dadSuffix.length > 0 ? dadSuffix : note.extraData.get('fofSuffix');
		}
	}

	override function beatHit()
	{
		super.beatHit();
		if (starvedHUD != null) starvedHUD.beatHit();
	}

	override function sectionHit()
	{
		if (inTrans) return;
		var section = PlayState.SONG.notes[curSection];
		var mustHit:Bool = section != null && section.mustHitSection;
		if (!tweenCamZoom && oldMustHit != mustHit) tweenCameraZoom(mustHit ? '0.65' : '0.9', '');
		if (shakeSection && curSection % 2 == 0)
		{
			play.triggerEvent('Screen Shake', '0.3, 0.008', '0.3, 0.03', Conductor.songPosition);
			shaderTween('wave', 2, 0, 2.4, 'circOut');
		}
		oldMustHit = mustHit;
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (!note.isSustainNote) fear = Math.max(0, fear - 0.14); // sin bajar de 0: el miedo es un contador de 0 a 100 (en el mod, 0,1: el usuario, 28/12/2026)
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (!note.isSustainNote) scare(0.15);
	}

	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		if (!note.isSustainNote && !play.missSpared) scare(5 * CardLife.roll());
	}

	override function noteMissPress(direction:Int)
	{
		if (!play.missSpared) scare(5 * CardLife.roll());
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		switch (eventName)
		{
			case 'shaderTween':
				var v1:Array<String> = value1.split(',');
				var v2:Array<String> = value2.split(',');
				if (v1.length < 3) return;
				var ease:String = v2.length > 1 && v2[1].trim().length > 0 ? v2[1].trim() : 'linear';
				shaderTween(v1[0].trim(), Std.parseFloat(v1[1]), Std.parseFloat(v1[2]), Std.parseFloat(v2[0]), ease);

			case 'starvedEvents':
				switch (value1.trim())
				{
					case 'flickerDark1':
						FlxTween.tween(darkerVG, {alpha: 1}, 2, {type: FlxTweenType.PINGPONG});
					case 'stopFlickerDark':
						FlxTween.cancelTweensOf(darkerVG);
						FlxTween.tween(darkerVG, {alpha: 0}, 2);
					case 'setShakeSection':
						shakeSection = value2.trim() == 'true';
				}

			case 'Hide':
				FlxTween.tween(camHUD, {alpha: Std.parseFloat(value1)}, 0.3);

			case 'secondPhase':
				secondPhase(value1.trim());
		}
	}

	/** shaderTween: v1 = "sombreador, desde, hasta", v2 = "segundos, ease" (cancela el anterior del mismo). */
	function shaderTween(name:String, from:Float, to:Float, time:Float, ease:String)
	{
		if (bloom == null || Math.isNaN(from) || Math.isNaN(to) || Math.isNaN(time)) return;
		var apply:Float->Void = switch (name)
		{
			case 'bloom': function(v) { bloom.setFloat('brightness', v * 2); bloom.setFloat('contrast', 1 + v * 4); };
			case 'saturation': function(v) bloom.setFloat('saturation', v);
			case 'contrast': function(v) bloom.setFloat('contrast', 1 + v);
			case 'chrom': function(v) chrom.setFloat('amount', v);
			case 'wave': function(v) wave.setFloat('amount', v);
			case 'glitchie': function(v) glitch.setFloat('size', v);
			default: null;
		}
		if (apply == null) return;
		if (shaderTweens.exists(name)) shaderTweens[name].cancel();
		apply(from);
		shaderTweens[name] = FlxTween.num(from, to, Math.max(time, 0.001) / play.playbackRate, {ease: LuaUtils.getTweenEaseByString(ease)}, apply);
	}

	inline function tint(spr:FlxSprite, time:Float, from:FlxColor, to:FlxColor)
	{
		if (spr != null) FlxTween.color(spr, time / play.playbackRate, from, to);
	}

	function secondPhase(phase:String)
	{
		switch (phase)
		{
			case 'fadeout':
				shaderTween('saturation', 1, 0, 2, 'linear');
				inTrans = true;
				for (spr in sprites) if (spr.hide) tint(spr.sprite, 1, FlxColor.WHITE, FlxColor.BLACK);
				tint(boyfriend, 3, FlxColor.WHITE, FlxColor.BLACK);
				tint(vg, 3, FlxColor.WHITE, FlxColor.BLACK);
				FlxTween.tween(camHUD, {alpha: 0}, 3 / play.playbackRate);
				for (i => strum in play.strumLineNotes.members) if (strum != null && i < strumPositions.length) strumPositions[i].set(strum.x, strum.y);

			case 'fight':
				shakeSection = true;
				inTrans = false;
				dadSuffix = '-alt';
				dad.idleSuffix = '-alt'; // no tiene reposo "-alt": hasta que acabe la fase se queda en la ultima pose, como en el mod
				shaderTween('saturation', 1, 1, 0.1, 'linear');
				for (spr in sprites)
				{
					if (spr.tag == 'starvTV' || spr.tag == 'tv') tint(spr.sprite, 1, FlxColor.WHITE, FlxColor.RED);
					if (spr.dark != null && spr.hide)
					{
						spr.dark.alpha = 1;
						tint(spr.dark, 1, FlxColor.BLACK, FlxColor.WHITE);
					}
				}
				tint(boyfriend, 1, FlxColor.BLACK, FlxColor.RED);
				tint(vg, 1, FlxColor.BLACK, FlxColor.RED);
				tint(dad, 1, FlxColor.WHITE, FlxColor.RED);
				FlxTween.tween(camHUD, {alpha: 1}, 1 / play.playbackRate);
				isDark = true;

			case 'starved':
				dadSuffix = dad.idleSuffix = '';
				inTrans = true;
				for (spr in sprites) if (spr.dark != null && spr.hide) tint(spr.dark, 1, FlxColor.WHITE, FlxColor.BLACK);
				tint(boyfriend, 1, FlxColor.RED, FlxColor.BLACK);
				FlxTween.tween(camHUD, {alpha: 0}, 1 / play.playbackRate);
				tint(vg, 3, FlxColor.RED, FlxColor.BLACK);

			case 'fadein':
				inTrans = isDark = shakeSection = false;
				shaderTween('glitchie', 0.01, 0.001, 3, 'smootherStepInOut');
				if (!Cards.on('purple'))
					for (i => strum in play.strumLineNotes.members)
					{
						if (strum == null || i >= strumPositions.length) continue;
						strum.setPosition(strumPositions[i].x, strumPositions[i].y);
						strum.angle = 0;
					}
				for (spr in sprites)
				{
					if (spr.tag == 'starvTV' || spr.tag == 'tv') tint(spr.sprite, 1, FlxColor.RED, FlxColor.WHITE);
					if (!spr.hide) continue;
					if (spr.dark != null) spr.dark.alpha = 0;
					tint(spr.sprite, 1, FlxColor.BLACK, FlxColor.WHITE);
				}
				FlxTween.tween(camHUD, {alpha: 1}, 4 / play.playbackRate);
				tint(boyfriend, 1, FlxColor.BLACK, FlxColor.WHITE);
				tint(vg, 1, FlxColor.BLACK, FlxColor.WHITE);
				tint(dad, 1, FlxColor.RED, FlxColor.WHITE);

			case 'fadefinalxd':
				for (spr in sprites) tint(spr.sprite, 1, FlxColor.WHITE, FlxColor.BLACK);
				tint(boyfriend, 3, FlxColor.WHITE, FlxColor.BLACK);
				tint(dad, 3, FlxColor.WHITE, FlxColor.BLACK);
				tint(vg, 3, FlxColor.WHITE, FlxColor.BLACK);
				FlxTween.tween(camHUD, {alpha: 0}, 3 / play.playbackRate);
		}
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		// el game over no lleva los sombreadores
		if (Std.isOfType(SubState, GameOverSubstate)) camGame.filters = camHUD.filters = null;
	}

	override function destroy()
	{
		Paths.forceGPUCaching = false;
		for (point in strumPositions) point.put();
		super.destroy();
	}
}

/** Un sprite del fondo de starved.hx (makeBackgroundAlt): la escala va sin updateHitbox (crece desde el centro). */
class StarvedSprite
{
	public var name:String;
	public var x:Float;
	public var y:Float;
	public var scaleX:Float;
	public var scaleY:Float;
	public var scroll:Float;
	public var tag:String = null;
	public var anim:Bool = false;
	public var add:Bool = false;
	/** false = no se oscurece con el resto (las pantallas y las siluetas brillantes). */
	public var hide:Bool = true;
	public var front:Bool = false;
	public var hasDark:Bool = false;
	public var sprite:FlxSprite;
	public var dark:FlxSprite;

	public function new(name:String, x:Float, y:Float, scale:Float = 1, scroll:Float = 1, ?scaleY:Float)
	{
		this.name = name;
		this.x = x;
		this.y = y;
		this.scaleX = scale;
		this.scaleY = scaleY != null ? scaleY : scale;
		this.scroll = scroll;
	}

	public function animated(tag:String, hide:Bool, addBlend:Bool = false):StarvedSprite
	{
		this.tag = tag;
		this.anim = true;
		this.hide = hide;
		this.add = addBlend;
		return this;
	}

	public function darkVariant():StarvedSprite
	{
		hasDark = true;
		return this;
	}

	public function inFront():StarvedSprite
	{
		front = true;
		return this;
	}

	public function build(path:String)
	{
		sprite = make(path + name);
		if (name == 'tv') sprite.angle = -6;
		if (hasDark)
		{
			dark = make(path + 'dark/' + name);
			dark.alpha = 0;
		}
	}

	function make(image:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		if (anim)
		{
			spr.frames = Paths.getSparrowAtlas(image);
			spr.animation.addByPrefix('idle', 'idle', 24, true);
			spr.animation.play('idle', true);
		}
		else spr.loadGraphic(Paths.image(image));
		spr.scrollFactor.set(scroll, scroll);
		spr.scale.set(scaleX, scaleY);
		if (add) spr.blend = openfl.display.BlendMode.ADD;
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}
}

/**
 * healthBar.lua de fight-or-flight: el marco vertical a la derecha, la vida en vertical (rival arriba, BF abajo) con los
 * iconos encima y debajo, y la puntuacion arriba ("Score | Sacrifices"; abajo con downscroll).
 */
@:access(states.PlayState)
class FightOrFlightHUD
{
	var play:PlayState;
	var frame:FlxSprite;
	var playerFill:FlxSprite;
	var opponentFill:FlxSprite;
	var separator:FlxSprite;
	var iconBF:HealthIcon;
	var iconOpp:HealthIcon;
	var scoreText:FlxText;
	var lerpHealth:Float = 1;
	var oldText:String = '';

	/** @param vignette  la viñeta del escenario: tapa la barra y los iconos, pero no la puntuacion (visto en su video) */
	public function new(play:PlayState, vignette:FlxSprite)
	{
		this.play = play;
		frame = new FlxSprite().loadGraphic(Paths.image('fight-or-flight/hud'));
		frame.screenCenter(Y);
		frame.x = FlxG.width - frame.width - 60;
		var top:Float = frame.y + 162;
		playerFill = new FlxSprite(frame.x + 60, top).makeGraphic(16, 464, FlxColor.WHITE);
		opponentFill = new FlxSprite(frame.x + 60, top).makeGraphic(16, 1, FlxColor.WHITE);
		separator = new FlxSprite(frame.x + 60, top).makeGraphic(16, 4, FlxColor.WHITE);
		iconBF = new HealthIcon(play.boyfriend.healthIcon, true);
		iconOpp = new HealthIcon(play.dad.healthIcon, false);
		scoreText = new FlxText(0, 0, FlxG.width * 0.9, '');
		scoreText.setFormat(Paths.font('vcr.ttf'), 22, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		scoreText.borderSize = 1;
		scoreText.screenCenter(X);
		scoreText.x = Math.floor(scoreText.x);
		updateText(0);
		scoreText.y = ClientPrefs.data.downScroll ? FlxG.height - scoreText.height - 10 : 10;
		updateColors();

		for (part in ([playerFill, opponentFill, separator, frame, iconBF, iconOpp, scoreText] : Array<FlxSprite>))
		{
			part.cameras = [play.camHUD];
			if (Curses.hudHidden()) part.visible = false;
			play.insert(play.members.indexOf(part == scoreText ? play.comboGroup : vignette), part);
		}
		frame.antialiasing = ClientPrefs.data.antialiasing;
		play.healthBar.visible = play.scoreTxt.visible = play.iconP1.visible = play.iconP2.visible = false;
		update(0);
	}

	public function updateColors()
	{
		playerFill.color = FlxColor.fromRGB(play.boyfriend.healthColorArray[0], play.boyfriend.healthColorArray[1], play.boyfriend.healthColorArray[2]);
		opponentFill.color = FlxColor.fromRGB(play.dad.healthColorArray[0], play.dad.healthColorArray[1], play.dad.healthColorArray[2]);
	}

	function updateText(elapsed:Float)
	{
		var text:String = Language.getPhrase('starved_score_text', 'Score: {1} | Sacrifices: {2}',
			[FlxStringUtil.formatMoney(play.songScore, false), play.songMisses]);
		if (text != oldText)
		{
			scoreText.text = text;
			if (elapsed > 0) scoreText.scale.set(1.1, 1.1);
			oldText = text;
		}
	}

	public function update(elapsed:Float)
	{
		var rate:Float = play.playbackRate;
		lerpHealth = FlxMath.lerp(play.health, lerpHealth, Math.exp(-elapsed * 12 * rate));
		var top:Float = frame.y + 162;
		iconOpp.x = iconBF.x = frame.x + (frame.width - 150) / 2;
		iconOpp.y = top - 75 - 20;
		iconBF.y = top + 464 - 75 + 20;
		opponentFill.setGraphicSize(16, FlxMath.bound(FlxMath.lerp(464, 1, lerpHealth / 2), 1, 464));
		opponentFill.updateHitbox();
		separator.y = top + FlxMath.bound(FlxMath.lerp(460, 0, lerpHealth / 2), 0, 460);

		updateText(elapsed);
		var textScale:Float = FlxMath.lerp(scoreText.scale.x, 1, Math.min(elapsed * 10, 1));
		scoreText.scale.set(textScale, textScale);

		if (iconBF.animation.curAnim != null) iconBF.animation.curAnim.curFrame = play.health < 0.4 ? 1 : 0;
		if (iconOpp.animation.curAnim != null) iconOpp.animation.curAnim.curFrame = play.health > 1.6 ? 1 : 0;
		var mult:Float = FlxMath.lerp(1, iconOpp.scale.x, Math.exp(-elapsed * 9 * rate));
		iconOpp.scale.set(mult, mult);
		mult = FlxMath.lerp(1, iconBF.scale.x, Math.exp(-elapsed * 9 * rate));
		iconBF.scale.set(mult, mult);
	}

	public function beatHit()
	{
		iconBF.scale.set(1.2, 1.2);
		iconOpp.scale.set(1.2, 1.2);
	}
}

/**
 * Game over de Fight or Flight (data/fight-or-flight/gameOver.hx): sin sonido, BF oculto, el video de la muerte y, al
 * acabar, otro en bucle con la musica. No se puede reintentar hasta que acaba el primero. Al reintentar, destello rojo.
 */
class FightOrFlightGameOver extends GameOverCustom
{
	var intro:VideoSprite;
	var loop:VideoSprite;
	var ready:Bool = false;

	public function new()
	{
		super();
		autoLoop = false;
	}

	override function create()
	{
		sub.boyfriend.visible = false;
		FlxG.camera.follow(null);
		FlxG.camera.scroll.set();
		FlxG.camera.targetOffset.set();
		FlxG.camera.zoom = 0.7;
		#if VIDEOS_ALLOWED
		var path:String = Paths.video('fight-or-flight/death');
		if (sys.FileSystem.exists(path))
		{
			intro = new VideoSprite(path, true, false, false);
			intro.finishCallback = startLoop;
			sub.add(intro);
			intro.play();
			return;
		}
		#end
		startLoop();
	}

	function startLoop()
	{
		if (ready) return;
		ready = true;
		sub.startDeathLoop();
		#if VIDEOS_ALLOWED
		var path:String = Paths.video('fight-or-flight/loop');
		if (sys.FileSystem.exists(path))
		{
			loop = new VideoSprite(path, true, false, true);
			sub.add(loop);
			loop.play();
		}
		#end
	}

	override function canConfirm():Bool return ready;

	override function confirm()
	{
		FlxG.camera.flash(0xFFFF0000, 1, null, true);
		clear();
	}

	override function leave() clear();

	function clear()
	{
		#if VIDEOS_ALLOWED
		for (video in [intro, loop])
			if (video != null)
			{
				sub.remove(video, true);
				video.destroy();
			}
		intro = loop = null;
		#end
	}
}
