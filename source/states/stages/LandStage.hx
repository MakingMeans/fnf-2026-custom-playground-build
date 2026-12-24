package states.stages;

import flixel.util.FlxStringUtil;
import objects.Note;
import openfl.filters.ShaderFilter;
import shaders.TVStaticShader;
import shaders.VCRBorderShader;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Golden Land (Mario's Madness V2), escenario "landstage". Port de su PlayState.hx (la versión nueva, no
 * "Golden Land Old"):
 *  - Pixel art de Game Boy ×6 en cuatro capas con paralaje (nubes 0.3, agua 0.4, suelo 1 y bloques 1.2
 *    delante de los personajes). Debajo está ya montado el fondo malo; el normal lo tapa (también a GF)
 *    hasta el disparador 0.
 *  - Cámara del juego con estática de TV (TVStaticShader 0.5 / 0.3) y pantalla curvada (VCRBorderShader).
 *  - Escenario pixel: flechas de Game Boy, pero calificaciones y números en alta resolución a su tamaño del
 *    mod (fixRatings).
 *  - Sin cuenta atrás visible: fundido desde negro de 1 s.
 *  - Barra de tiempo trucada: dice que la canción dura 43 s hasta el evento "Timebar Gimmick" (38,9 s), que
 *    en 3 s descubre la duración de verdad (2:20).
 *  - HUD gris (también con botplay) con el marco GBhealthBarNEW.
 *  - "Triggers Golden Land": 0 fase .EXE (fondo malo, capa de estática encima y GF escondida 450 px más
 *    abajo), 1 GF sube temblando, 2 oscurecer, 3/4 quitar vida por pulso (sin usar en el chart), 5/6 HUD casi
 *    invisible y zoom, 7/8 la cámara mira al Mario malo riéndose.
 *  - Evento "setProperty" (mods/custom_events del mod, para apagar y encender la cámara).
 *  - Game over: LandGameOver (abajo).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class LandStage extends MarioStage
{
	public static inline var HUD_GRAY:FlxColor = 0xFFADADAD;
	/** minustime del mod: la barra de tiempo finge que la canción dura 97,073 s menos (140,07 s -> 43 s). */
	static inline var FAKE_TIME_OFFSET:Float = -97.073;
	static inline var EVIL_MARIO:String = 'golden-land-mario-evil';

	public var staticShader:TVStaticShader;
	var staticFilter:ShaderFilter;
	var crtFilter:ShaderFilter;

	/** landbg del mod: nubes, agua y suelo de la fase normal (tapan el fondo malo y a GF). */
	var normalLayers:Array<BGSprite>;
	var blocks:FlxSprite;
	var blocksExe:FlxSprite;
	var floorExe:FlxSprite;
	/** estaland del mod: estática encima de todo en la fase .EXE (cámara camEst). */
	var overlay:FlxSprite;
	/** blackBarThingie del mod (disparador 2). */
	var darkness:FlxSprite;
	var minusTime:Float;
	/** quitarvida del mod (disparadores 3 y 4). */
	var drainHealth:Bool;

	override function create()
	{
		super.create();
		// la primera vez que se entra desde el mapa, la escena de la historia del mod
		setStartCallback(() -> states.stages.objects.MapScene.show(PlayState.instance, 'golden-land', 'golden-land/intro', () -> PlayState.instance.startCountdown()));
		// stages/landstage.json del mod: boyfriend [869, 133, 720, 500, 1, 30], opponent [-21, 103, 420, 450, 1, 30]
		setCameraPoints([720, 500, 1, 30], [420, 450, 1, 30]);
		songAuthor = 'FriedFrick';
		hudColor = HUD_GRAY; // el mod la dejaba gris también con botplay
		healthFrameImage = 'golden-land/GBhealthBarNEW';
		minusTime = FAKE_TIME_OFFSET;
		drainHealth = false;
		GameOverSubstate.custom = new LandGameOver(this);

		if (ClientPrefs.data.shaders)
		{
			staticShader = new TVStaticShader();
			staticShader.strengthMulti.value = [0.5];
			staticShader.imtoolazytonamethis.value = [0.3];
			staticFilter = new ShaderFilter(staticShader);
			crtFilter = new ShaderFilter(new VCRBorderShader());
			applyFilters(camGame);
		}

		// Fondo malo (fase .EXE), ya puesto desde el principio: el normal va encima y lo tapa
		add(pixelLayer('golden-land/bad/4', 0.3)); // nubes
		var bgStatic:BGSprite = new BGSprite('golden-land/static', 200, 300, 0.1, 0.1, ['Estatica papu instancia '], true);
		bgStatic.setGraphicSize(Std.int(bgStatic.width * 2.5)); // sin updateHitbox, como en el mod
		bgStatic.antialiasing = false;
		bgStatic.alpha = 0.5;
		add(bgStatic);
		add(pixelLayer('golden-land/bad/3', 0.4)); // agua (GF va justo delante: ver createPost)
		floorExe = pixelLayer('golden-land/bad/2', 1); // suelo
		add(floorExe);
		blocksExe = pixelLayer('golden-land/bad/1', 1.2, -400); // bloques: delante de los personajes (createPost)
		blocksExe.visible = false;

		// Fondo normal
		normalLayers = [
			pixelLayer('golden-land/normal/4', 0.3), // nubes
			pixelLayer('golden-land/normal/3', 0.4), // agua
			pixelLayer('golden-land/normal/2', 1) // suelo
		];
		for (layer in normalLayers) add(layer);
		blocks = pixelLayer('golden-land/normal/1', 1.2, -400);

		darkness = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		darkness.setGraphicSize(Std.int(darkness.width * 10));
		darkness.alpha = 0;
		add(darkness);
	}

	/** Una capa del escenario: imagen de 349x200 a ×6, sin suavizado. */
	function pixelLayer(image:String, scroll:Float, y:Float = -200):BGSprite
	{
		var layer:BGSprite = new BGSprite(image, -500, y, scroll, scroll);
		layer.setGraphicSize(Std.int(layer.width * 6));
		layer.updateHitbox();
		layer.antialiasing = false;
		return layer;
	}

	/** Estática de TV y pantalla curvada en esa cámara (la del juego; también en el game over). */
	public function applyFilters(cam:FlxCamera)
	{
		if (staticFilter == null) return;
		MarioStage.setCameraFilter(cam, staticFilter, true);
		MarioStage.setCameraFilter(cam, crtFilter, true);
	}

	override function createPost()
	{
		// GF entre el agua y el suelo del fondo malo (en el mod se añadía ahí)
		remove(gfGroup, true);
		insert(members.indexOf(floorExe), gfGroup);
		// los bloques van delante de los personajes
		add(blocks);
		add(blocksExe);

		overlay = new FlxSprite();
		overlay.frames = Paths.getSparrowAtlas('golden-land/overlay');
		overlay.animation.addByPrefix('idle', 'aeiuo instancia 1', 12);
		overlay.animation.play('idle');
		overlay.antialiasing = false;
		overlay.setGraphicSize(Std.int(overlay.width * 2));
		overlay.alpha = 0.2;
		overlay.visible = false;
		overlay.cameras = [camEst];
		overlay.updateHitbox();
		overlay.screenCenter();
		add(overlay);

		for (note in unspawnNotes)
		{
			// el mod: 0.023 de vida por acierto y 0.0475 por fallo
			note.hitHealth = 0.023;
			note.missHealth = 0.0475;
			// en un escenario pixel Psych quita el suavizado a los chispazos; los del mod lo tenían
			note.noteSplashData.antialiasing = ClientPrefs.data.antialiasing;
		}

		super.createPost();

		// Sin cuenta atrás: fundido desde negro de 1 s (la canción sigue esperando sus 5 pulsos)
		var black:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		black.setGraphicSize(Std.int(black.width * 10));
		black.cameras = [camOther];
		add(black);
		eventTweens.push(FlxTween.tween(black, {alpha: 0}, 1, {ease: FlxEase.quadInOut, onComplete: function(_) black.kill()}));
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (staticShader != null) staticShader.update(elapsed);

		// "idleReturn" del JSON de gbv2evil en el mod: el Mario malo vuelve a su idle en cuanto acaba cada nota
		var char = dad;
		if (char != null && char.curCharacter == EVIL_MARIO && !char.specialAnim && char.getAnimationName().startsWith('sing')
			&& char.isAnimationFinished())
		{
			char.dance();
			char.holdTimer = 0;
		}
	}

	/** Barra de tiempo trucada del mod: duración menos minusTime, hasta que "Timebar Gimmick" lo lleva a 0. */
	override function updatePost(elapsed:Float)
	{
		if (minusTime == 0 || play.startingSong || play.paused || !play.updateTime) return;

		var curTime:Float = Math.max(0, Conductor.songPosition - ClientPrefs.data.noteOffset);
		play.songPercent = curTime / (play.songLength + minusTime * 1000);
		if (ClientPrefs.data.timeBarType == 'Time Left')
		{
			var secondsTotal:Int = Math.floor((play.songLength - curTime) / 1000 + minusTime);
			if (secondsTotal < 0) secondsTotal = 0;
			play.timeTxt.text = FlxStringUtil.formatTime(secondsTotal, false);
		}
	}

	override function beatHit()
	{
		super.beatHit();
		if (drainHealth && play.health >= 0.1) play.drainHealth(0.035);
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		fixRatings();
	}

	/**
	 * Las calificaciones y números de Golden Land (gb*) son de alta resolución y el mod los encogía como en
	 * un escenario normal (0.7; los números 0.5 y 150 px más a la derecha). Psych 1.0, al ser escenario
	 * pixel, los agranda ×5.1 (×6 los números) y sin suavizado: aquí se dejan como en el mod. Lo llama
	 * goodNoteHit, justo después de que popUpScore los cree y antes de que se dibujen.
	 */
	function fixRatings()
	{
		play.comboGroup.forEachAlive(function(spr:FlxSprite)
		{
			if (spr.scale.x < 2 || spr.graphic == null) return; // ya corregido
			var isNumber:Bool = spr.graphic.key != null && spr.graphic.key.indexOf('UI/num') >= 0;
			var size:Float = isNumber ? 0.5 : 0.7;
			spr.scale.set(size, size);
			spr.updateHitbox();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			if (isNumber) spr.x += 150;
		});
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Triggers Universal' | 'Triggers Golden Land':
				landTrigger(Std.int(MarioStage.parseNum(value1)), value2);

			case 'Timebar Gimmick':
				var time:Float = Std.parseFloat(value1);
				if (Math.isNaN(time)) time = 3;
				eventTweens.push(FlxTween.num(minusTime, 0, time, {ease: FlxEase.quadInOut}, function(v:Float) minusTime = v));

			case 'setProperty':
				setProperty(value1, value2);

			default:
				super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		}
	}

	/** "Triggers Golden Land" del mod (también llega como "Triggers Universal"). */
	function landTrigger(value:Int, value2:String)
	{
		switch (value)
		{
			case 0: // fase .EXE: fuera el fondo normal; GF (ya con su idle en bucle) se esconde bajo el suelo
				for (layer in normalLayers) layer.visible = false;
				overlay.visible = true;
				blocks.visible = false;
				blocksExe.visible = true;
				playAnimOn(gf, 'idle');
				gfGroup.y += 450;

			case 1: // GF sube con un temblor ("Screen Shake" 0.15, 0.05)
				camGame.shake(0.05, 0.15);
				eventTweens.push(FlxTween.tween(gfGroup, {y: gfGroup.y - 450}, 1, {ease: FlxEase.quadOut}));

			case 2: // oscurecer el escenario (valor 2 = opacidad; 1 si no se pone)
				var target:Float = Std.parseFloat(value2);
				if (Math.isNaN(target)) target = 1;
				eventTweens.push(FlxTween.tween(darkness, {alpha: target}, 0.5, {ease: FlxEase.quadInOut}));

			case 3:
				drainHealth = true;

			case 4:
				drainHealth = false;

			case 5:
				eventTweens.push(FlxTween.tween(camHUD, {alpha: 0.1}, 0.5));

			case 6:
				eventTweens.push(FlxTween.tween(camGame, {zoom: 1.3}, 1.34, {ease: FlxEase.expoIn}));

			case 7: // la cámara va hacia el Mario malo, que se ríe
				// (el mod también cambiaba DAD_X / DAD_Y, que solo sirven al crear su grupo: no movían nada)
				dadZoom = 0.9;
				camGame.shake(0.008, 0.4);
				playAnimOn(dad, 'laugh');
				eventTweens.push(FlxTween.tween(camPos, {x: 380, y: 350}, 1.34, {ease: FlxEase.cubeOut}));
				eventTweens.push(FlxTween.tween(camHUD, {alpha: 0.4}, 0.2));
				eventTweens.push(FlxTween.tween(camGame, {zoom: 0.9}, 0.2, {ease: FlxEase.cubeOut}));

			case 8:
				dadZoom = 0.8;
				eventTweens.push(FlxTween.tween(camHUD, {alpha: 1}, 0.2));
		}
	}

	/** Evento "setProperty" del mod (mods/custom_events/setProperty.lua: `setProperty(v1, tonumber(v2))`). */
	function setProperty(variable:String, value:String)
	{
		var num:Float = Std.parseFloat(value);
		if (Math.isNaN(num)) return;
		if (variable == 'camGame.alpha') // el único que usa el chart
		{
			camGame.alpha = num;
			return;
		}
		var split:Array<String> = variable.split('.');
		if (split.length > 1)
			psychlua.LuaUtils.setVarInArray(psychlua.LuaUtils.getPropertyLoop(split), split[split.length - 1], num);
		else
			psychlua.LuaUtils.setVarInArray(play, variable, num);
	}
}

/**
 * Game over de Golden Land (GameOverSubstate.hx del mod): BF no se ve; sobre negro aparece poco a poco (20 s)
 * la imagen de BF tirado bajo la luz mientras la cámara se acerca de 0.8 a 1, con la estática y la curva de
 * TV. Al reintentar suenan GBconfirm y la risa de Mario (GBchuckle), y la música se apaga en 2,5 s en vez
 * de cortarse.
 */
@:access(substates.GameOverSubstate)
class LandGameOver extends GameOverCustom
{
	var stage:LandStage;
	var image:FlxSprite;

	public function new(stage:LandStage)
	{
		super();
		this.stage = stage;
		autoLoop = false; // BF (oculto) no tiene firstDeath: la música la arranca el temporizador
		endFadeDelay = 0.7; // endFadeTime 2 del mod: 35 % de espera y 65 % de fundido
		endFadeTime = 1.3;
	}

	override function create()
	{
		sub.boyfriend.visible = false;

		// la cámara se queda quieta en el centro (la clase base la ponía a seguir a BF)
		var cam:FlxCamera = FlxG.camera;
		cam.target = null;
		cam.scroll.set();
		cam.zoom = 0.8;
		cam.alpha = 1; // por si se murió con la cámara apagada (evento setProperty)
		stage.applyFilters(cam); // PlayState los quita al morir; en el mod seguían

		image = new FlxSprite().loadGraphic(Paths.image('golden-land/gameover'));
		image.antialiasing = false;
		image.scale.set(3, 3);
		image.updateHitbox();
		image.screenCenter();
		image.y -= 90;
		image.alpha = 0;
		sub.add(image);

		new FlxTimer().start(1.5, function(_)
		{
			if (sub.isEnding) return;
			sub.startDeathLoop();
			FlxTween.tween(image, {alpha: 1}, 20, {ease: FlxEase.sineInOut});
			FlxTween.tween(FlxG.camera, {zoom: 1}, 20, {ease: FlxEase.sineInOut});
		});
	}

	override function update(elapsed:Float)
	{
		if (stage.staticShader != null) stage.staticShader.update(elapsed);
	}

	override function confirm()
	{
		// songFadeOut del mod: la música del game over se apaga en 2,5 s. La clase base la corta justo después
		// de esta llamada, así que sigue sonando una copia desde el mismo punto.
		var music:FlxSound = FlxG.sound.music;
		if (music != null && music.playing)
		{
			var tail:FlxSound = FlxG.sound.play(Paths.music(GameOverSubstate.loopSoundName), music.volume);
			tail.time = music.time;
			tail.fadeOut(2.5, 0);
		}
		FlxG.sound.play(Paths.music('golden-land/GBchuckle'));
	}
}
