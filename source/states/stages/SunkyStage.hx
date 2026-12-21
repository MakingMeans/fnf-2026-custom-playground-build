package states.stages;

import flixel.FlxBasic;
import flixel.sound.FlxSound;
import objects.Character;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.SonicSplashes;
import states.stages.objects.SonicStartScreen;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Lo comun de "Vanilla Milk" y "Chocolate Milk" (Vs Sonic.exe, carpeta SUNKY): el escenario de la discoteca (stages/sunky.lua y
 * sunkeh.lua), cleanResolution.hx, idleAnims.lua, StartScreen.lua (tipo bounce) y gameOver.hx, que son casi iguales. Las
 * dos cosas propias de cada una estan en VanillaMilkStage y ChocolateMilkStage.
 *  - Se juegan en 4:3 (960x720, el mod pone `PlayState.isLetterboxedAspectRatio`): las camaras del juego, del HUD y de arriba
 *    miden 960 y estan a 160 del borde; las flechas del rival pegadas a la izquierda y las del jugador a la derecha, con el
 *    hueco entre ellas cerrado. Tambien con la carta morada: no es un movimiento, es su sitio en esta pantalla (19/12: con ella
 *    puesta se quedaban en el de 1280 y se salian por la derecha). Con middlescroll solo se centran.
 *  - En cada seccion el color de la barra de vida (fondo y separador) y el borde de la puntuacion cambia (6 colores).
 *  - Todos los personajes que bailan lo hacen en cada pulso (danceLeft/danceRight alternando).
 *  - Los altavoces botan cada dos pulsos y la bola de discoteca gira.
 *  - Las flechas son las de Sunky (sunky/NOTE_assets) y los splashes sus propios (sunky_splash, fotogramas 0-11 a 30 fps).
 *  - Pantalla de inicio "bounce": el rotulo del nivel entra rebotando; al empezar suena flatBONK (solo la primera vez).
 *  - Game over (SunkyGameOver): BF oculto y Sunky bailando con su musica; al reintentar, destello rojo.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class SunkyStage extends SonicStage
{
	/** El ancho del juego en 4:3 y lo que le sobra a cada lado respecto a la pantalla de 1280. */
	public static inline final W:Int = 960;
	public static inline final H:Int = 720;
	public static inline final SIDE:Int = 160;
	static final COLORS:Array<Int> = [0xFFFF2323, 0xFF4DFF23, 0xFF2332FF, 0xFFFF2483, 0xFFFFBD24, 0xFF24FFC1];
	public static inline final BG:String = 'sunky/bg/';

	var firstPlay:Bool;
	var strumsDone:Bool;
	var bg:FlxSprite;
	var floor:FlxSprite;
	var speakerL:FlxSprite;
	var speakerR:FlxSprite;
	var disco:FlxSprite;
	/** El nombre de la imagen de la pantalla de inicio (sunky/intro-<primera palabra>). */
	var introName:String;

	/** Lo que cambia entre las dos: la miniatura de la pausa, el atlas y el prefijo del Sunky del game over. */
	var gameOverAtlas:String;
	var gameOverPrefix:String;

	override function create()
	{
		super.create();
		Paths.forceGPUCaching = true;
		play.songCard = false;
		firstPlay = !PlayState.seenCutscene;
		strumsDone = false;
		hudFrame = ''; // customHealthBar.lua: sin marco (healthBG oculto)
		splashStyle = sunkySplashes();
		GameOverSubstate.deathSoundName = ''; // gameOver.hx: 'empty'
		GameOverSubstate.loopSoundName = ''; // su musica suena desde SunkyGameOver
		GameOverSubstate.endSoundName = '';
		letterbox();
	}

	/** Las tres camaras a 960x720 y centradas (cleanResolution.hx). */
	function letterbox()
	{
		for (cam in [camGame, camHUD, camOther])
		{
			cam.setSize(W, H);
			cam.x = SIDE;
		}
	}

	/** sunky_splash de noteSplashGlobal.lua. */
	static function sunkySplashes():SonicSplashStyle
	{
		return {
			skin: 'sunky_splash',
			holdSkin: 'sunky_splashHOLD',
			anims: ['purple', 'blue', 'green', 'red'],
			offsetX: -95,
			offsetY: -125,
			scale: 0.7,
			life: 0.5,
			holdScale: 0.7,
			holdOffsetX: -90,
			holdOffsetY: -70,
			holdStart: [for (color in ['purple', 'blue', 'green', 'red']) 'sustain cover start $color'],
			holdLoop: [for (color in ['purple', 'blue', 'green', 'red']) 'sustain cover loop $color'],
			holdEnd: [for (color in ['purp', 'blue', 'green', 'red']) 'sustain cover end $color'],
			fps: 30,
			indices: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
		};
	}

	/** Lo que las dos comparten del escenario (en este orden, todo detras de los personajes). */
	function buildStage(vanilla:Bool)
	{
		bg = new FlxSprite(-1200, -800).loadGraphic(Paths.image(BG + 'bg'));
		add(bg);
		floor = new FlxSprite(-650, -650).loadGraphic(Paths.image(BG + 'floor'));
		floor.scale.set(0.9, 0.9);
		floor.updateHitbox();
		add(floor);
		speakerL = speaker(-150, false);
		speakerR = speaker(1300, true);
		for (spr in [bg, floor])
			spr.antialiasing = ClientPrefs.data.antialiasing;
	}

	function speaker(x:Float, flip:Bool):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, -260);
		spr.frames = Paths.getSparrowAtlas(BG + 'speaker');
		spr.animation.addByPrefix('idle', 'dance lol', 24, false);
		spr.scale.set(0.9, 0.9);
		spr.updateHitbox();
		spr.flipX = flip;
		spr.antialiasing = ClientPrefs.data.antialiasing;
		add(spr);
		return spr;
	}

	function discoBall(addIt:Bool = true):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(650, -800);
		spr.frames = Paths.getSparrowAtlas(BG + 'disco-ball');
		spr.animation.addByPrefix('idle', 'dance', 24, true);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		if (addIt) add(spr);
		return spr;
	}

	/** Un rectangulo liso (makeGraphic con el tamano de lo que cubre: se estira, no ocupa memoria). */
	function rect(x:Float, y:Float, width:Float, height:Float, color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(1, 1, color);
		spr.scale.set(width, height);
		spr.updateHitbox();
		return spr;
	}

	/** El cartel de inicio y el arranque de la cuenta atras (StartScreen.lua, tipo bounce). */
	function startFlow()
	{
		setStartCallback(function()
		{
			if (!firstPlay) play.skipCountdown = true;
			startCountdown();
			if (firstPlay) SonicStartScreen.bounce(play, 'sunky/' + introName, W, H);
			new FlxTimer().start(0.025, function(_)
			{
				camGame.snapToTarget();
				if (firstPlay) FlxG.sound.play(Paths.sound('sunky/flatBONK'));
			});
		});
	}

	override function createPost()
	{
		super.createPost();
		// cleanResolution.hx: el combo dentro de la ventana, y el resto del HUD centrado en ella
		play.comboGroup.x -= SIDE;
		if (!ClientPrefs.data.middleScroll) play.comboGroup.y += 100 * (ClientPrefs.data.downScroll ? -1 : 1);
		play.uiGroup.x -= SIDE;
		for (part in [hud.bg, hud.playerFill, hud.opponentFill, hud.separator, hud.scoreText]) part.x -= SIDE;
		layoutStrums();
		applyColorTheme();
	}

	/** Las flechas del rival a la izquierda y las del jugador a la derecha (onCreatePost de sunky.lua / sunkeh.lua). */
	function layoutStrums()
	{
		if (strumsDone || play.strumLineNotes.length < 8) return;
		strumsDone = true;
		if (ClientPrefs.data.middleScroll)
		{
			for (strum in play.strumLineNotes.members) strum.x -= SIDE;
			return;
		}
		var strumW:Float = 0;
		for (i in 0...4)
		{
			var strum = play.opponentStrums.members[i];
			strumW = Math.max(strumW, strum.frameWidth * strum.scale.x);
		}
		strumW = Math.min(strumW, (W - 20 - 60) / 8);
		for (i in 0...4)
		{
			var pad:Float = (strumW - play.opponentStrums.members[i].width) / 2;
			play.opponentStrums.members[i].x = 10 + strumW * i + pad;
			play.playerStrums.members[i].x = (W - 10 - strumW * 4) + strumW * i + pad;
		}
	}

	/** applyColorTheme: un color por seccion para la barra y el borde de la puntuacion. */
	function applyColorTheme()
	{
		if (hud == null) return;
		var color:FlxColor = COLORS[curSection % COLORS.length];
		hud.bg.color = color;
		hud.separator.color = color;
		hud.scoreText.borderSize = 1;
		hud.scoreText.borderColor = color;
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		layoutStrums();
	}

	override function sectionHit()
	{
		super.sectionHit();
		applyColorTheme();
	}

	override function beatHit()
	{
		super.beatHit();
		// idleAnims.lua: bailan en cada pulso, alternando izquierda y derecha
		for (char in [boyfriend, dad, gf])
			if (char != null && char.getAnimationName().startsWith('dance'))
				char.playAnim('dance' + (curBeat % 2 == 0 ? 'Left' : 'Right'), true);
		if (curBeat % 2 == 0)
		{
			speakerL.animation.play('idle', true);
			speakerR.animation.play('idle', true);
		}
	}

	/** Se vuelve al juego normal al salir (las camaras son nuevas en cada partida, pero la memoria no). */
	override function destroy()
	{
		Paths.forceGPUCaching = false;
		super.destroy();
	}

	/** Un tween por nombre: empezar otro igual cancela el anterior (los doTween del mod). */
	var tweens:Map<String, FlxTween>;

	function tweenTo(tag:String, obj:Dynamic, props:Dynamic, time:Float, ?ease:Float->Float, ?done:Void->Void):FlxTween
	{
		if (tweens == null) tweens = new Map();
		if (tweens.exists(tag)) tweens[tag].cancel();
		var tween:FlxTween = FlxTween.tween(obj, props, time, {ease: ease, onComplete: function(_) if (done != null) done()});
		tweens[tag] = tween;
		return tween;
	}

	function cancelTween(tag:String)
	{
		if (tweens != null && tweens.exists(tag)) tweens[tag].cancel();
	}

	/** Quita un sprite del juego y lo destruye (removeLuaSprite(tag, true)). */
	function dispose(spr:FlxBasic):Void
	{
		if (spr == null) return;
		remove(spr, true);
		spr.destroy();
	}
}

/**
 * Game over de las dos (data/<cancion>/gameOver.hx): sin sonido, BF oculto, la musica de Sunky en bucle y a Sunky bailando en
 * el centro. Al reintentar se calla todo menos esa musica, destello rojo y suena gameOverEnd.
 */
class SunkyGameOver extends GameOverCustom
{
	var atlas:String;
	var prefix:String;
	var music:FlxSound;
	var dance:FlxSprite;

	public function new(atlas:String, prefix:String)
	{
		super();
		this.atlas = atlas;
		this.prefix = prefix;
	}

	override function create()
	{
		sub.boyfriend.visible = false;
		music = new FlxSound();
		music.loadEmbedded(Paths.music('sunky/gameOver'), true);
		FlxG.sound.list.add(music);
		music.play();
		dance = new FlxSprite();
		dance.frames = Paths.getSparrowAtlas(atlas);
		dance.animation.addByPrefix('loop', prefix, 24, true);
		dance.animation.play('loop');
		dance.antialiasing = ClientPrefs.data.antialiasing;
		dance.scrollFactor.set();
		// la camara del game over es la del juego (960x720): el centro de esa ventana
		dance.setPosition((960 - dance.width) / 2, (720 - dance.height) / 2);
		sub.add(dance);
	}

	override function update(elapsed:Float)
	{
		if (sub.boyfriend.getAnimationName() == 'deathLoop' && FlxG.sound.music != null) FlxG.sound.music.volume = 0;
	}

	override function confirm()
	{
		for (sound in FlxG.sound.list) if (sound.playing && sound != music) sound.volume = 0;
		FlxG.camera.flash(0xFFFF0000, 1, null, true);
		FlxG.sound.play(Paths.music('sunky/gameOverEnd'));
		if (dance != null)
		{
			sub.remove(dance, true);
			dance.destroy();
			dance = null;
		}
		music.stop();
	}

	override function leave()
	{
		for (sound in FlxG.sound.list) if (sound.playing) sound.volume = 0;
		if (music != null) music.stop();
	}
}
