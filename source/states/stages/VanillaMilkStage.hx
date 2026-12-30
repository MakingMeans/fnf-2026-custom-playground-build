package states.stages;

import objects.Character;
import objects.Note;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.SunkyStage.SunkyGameOver;
import states.stages.SunkyStage.W;
import states.stages.SunkyStage.H;
import states.stages.SunkyStage.BG;
import substates.GameOverSubstate;
#if hxvlc
import hxvlc.flixel.FlxVideoSprite;
#end

/**
 * "Vanilla Milk" (Vs Sonic.exe, carpeta SUNKY), escenario "sunky". Port de stages/sunky.lua y data/vanilla-milk/*.lua del mod
 * (tools/ports/sonic_exe_extras.py), sobre SunkyStage (4:3, flechas, colores de la barra, bailes, game over):
 *  - Una television detras de Sunky que va poniendo cosas (evento "sunkyEvent"): un video con gritos (ahh), "el mejor dia"
 *    (en bucle, se funde y se quita), un gato que se rie, un disco que gira, Sans en 8x (con la pantalla en blanco y negro y
 *    un fondo blanco que dura un pulso), Majin cantando las mismas notas que se tocan y, al final, el zoom a la tele y el
 *    baile de Arin encima de todo.
 *  - Sunky se vuelve loco (crazy): gira sin parar y se mueve en una curva hasta que lo manda parar (stopcrazy).
 *  - graphShit oscurece el fondo; jumpscare, una imagen a pantalla completa que se funde.
 * Los videos son de la tele (sin sonido). La pausa los para y los reanuda.
 * Con la carta verde (30/12/2026, el usuario: como en Chocolate Milk) no salen los que tapan: el susto, el baile de Arin y el fogonazo de Sans. Lo que
 * va dentro de la tele, detras de los personajes, se queda.
 */
@:access(states.PlayState)
class VanillaMilkStage extends SunkyStage
{
	static inline final TV:String = 'vanilla-milk/tv/';
	static inline final VIDEOS:String = 'vanilla-milk/';

	var bg2:FlxSprite;
	var blackPuta:FlxSprite;
	var tvbg:FlxSprite;
	var gato:FlxSprite;
	var disk:FlxSprite;
	var sans:FlxSprite;
	var majin:Character;
	var tvFrame:FlxSprite;

	#if hxvlc
	var ahh:FlxVideoSprite;
	var bestday:FlxVideoSprite;
	var arin:FlxVideoSprite;
	var pausedVideos:Array<FlxVideoSprite>;
	#end

	var sunkyCrazy:Bool;
	var sunkSine:Float;
	var sansTimer:FlxTimer;
	var blackwhite:ErrorHandledRuntimeShader;

	override function create()
	{
		super.create();
		introName = 'intro-vanilla';
		pauseMini = 'vanilla-milk-1';
		GameOverSubstate.custom = new SunkyGameOver('vanilla-milk/gameover/dancin', 'dance');
		sunkyCrazy = false;
		sunkSine = 0;

		// stages/sunky.lua, en este orden
		bg = new FlxSprite(-1200, -800).loadGraphic(Paths.image(BG + 'bg'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		add(bg);
		bg2 = rect(-1200, -800, bg.width, bg.height, FlxColor.WHITE);
		bg2.alpha = 0;
		add(bg2);
		floor = new FlxSprite(-650, -650).loadGraphic(Paths.image(BG + 'floor'));
		floor.scale.set(0.9, 0.9);
		floor.updateHitbox();
		floor.antialiasing = ClientPrefs.data.antialiasing;
		add(floor);
		speakerL = speaker(-150, false);
		speakerR = speaker(1300, true);
		blackPuta = rect(-620, 120, W * 2, H * 2, FlxColor.BLACK);
		blackPuta.alpha = 0;
		add(blackPuta);
		disco = discoBall();
		disco.animation.play('idle', true);

		tvbg = new FlxSprite(717, 208).loadGraphic(Paths.image(TV + 'black_screen'));
		tvbg.color = FlxColor.BLACK;
		add(tvbg);
		#if hxvlc
		ahh = tvVideo('ahhhh', 0.5, 480, 100, false);
		bestday = tvVideo('bestdayever', 0.8, 670, 160, true);
		#end
		gato = new FlxSprite(820, 250).loadGraphic(Paths.image(TV + 'Hahahaha'));
		gato.alpha = 0;
		gato.antialiasing = ClientPrefs.data.antialiasing;
		add(gato);
		disk = new FlxSprite(785, 220).loadGraphic(Paths.image(TV + 'replay'));
		disk.angularVelocity = 90;
		disk.alpha = 0;
		disk.antialiasing = ClientPrefs.data.antialiasing;
		add(disk);
		sans = new FlxSprite(775, 220).loadGraphic(Paths.image(TV + 'sans'));
		sans.scale.set(8, 8);
		sans.updateHitbox();
		sans.alpha = 0;
		sans.antialiasing = false;
		add(sans);
		majin = new Character(730, 200, 'vanilla-milk-majin', false);
		majin.alpha = 0;
		add(majin);
		#if hxvlc
		arin = new FlxVideoSprite();
		arin.cameras = [camOther];
		arin.alpha = 0;
		#end
		tvFrame = new FlxSprite(650, 150).loadGraphic(Paths.image(TV + 'tv'));
		tvFrame.antialiasing = ClientPrefs.data.antialiasing;
		add(tvFrame);

		// el unico sombreador: la pantalla en blanco y negro de "sans" (solo con sombreadores y sin calidad baja)
		if (ClientPrefs.data.shaders && !ClientPrefs.data.lowQuality) blackwhite = play.createRuntimeShader('vanilla-milk-blackwhite');
		Paths.image('vanilla-milk/sunkage');
		startFlow();
	}

	#if hxvlc
	/** Un video de la tele: se carga ya (todavia no se ve) y se reproduce con su evento. */
	function tvVideo(name:String, size:Float, x:Float, y:Float, loop:Bool):FlxVideoSprite
	{
		var video:FlxVideoSprite = new FlxVideoSprite();
		video.antialiasing = ClientPrefs.data.antialiasing;
		video.load(Paths.video(VIDEOS + name), [':no-audio'].concat(loop ? ['input-repeat=65535'] : []));
		video.scale.set(size, size);
		video.setPosition(x, y);
		add(video);
		return video;
	}
	#end

	override function createPost()
	{
		super.createPost();
		// setObjectOrder('blackPuta', getObjectOrder('dadGroup')): oscurece tambien la tele
		play.remove(blackPuta, true);
		addBehindDad(blackPuta);
		#if hxvlc
		// arin: a toda la pantalla de juego, detras de todo lo demas de camOther
		arin.load(Paths.video(VIDEOS + 'arin'), [':no-audio']);
		arin.bitmap.onFormatSetup.add(function()
		{
			if (arin.bitmap.bitmapData == null) return;
			// entero en la ventana de 4:3, estrechado, como en el mod (setGraphicSize(FlxG.width, FlxG.height), y ahi el ancho es 960)
			arin.setGraphicSize(960, 720);
			arin.updateHitbox();
			arin.setPosition(0, 0);
		});
		play.add(arin);
		#end
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (sunkyCrazy)
		{
			sunkSine += elapsed * 30 * play.playbackRate;
			var t:Float = Math.min(elapsed * 20 * play.playbackRate, 1);
			dad.setPosition(FlxMath.lerp(dad.x, -140 + Math.cos(sunkSine) * 300, t), FlxMath.lerp(dad.y, 260 - 500 + Math.sin(sunkSine * 2) * 150, t));
		}
		pauseMini = sunkyCrazy ? 'vanilla-milk-2' : 'vanilla-milk-1';
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		majinSing(note.noteData);
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		majinSing(note.noteData);
	}

	function majinSing(data:Int)
	{
		if (majin == null || !majin.exists) return;
		majin.playAnim(play.singAnimations[data], true);
		majin.holdTimer = 0;
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName != 'sunkyEvent') return;
		var crochet:Float = Conductor.crochet;
		switch (value1.trim())
		{
			case 'graphShit':
				var on:Bool = value2.trim() == 'true';
				tweenTo('blackPutaAlpha', blackPuta, {alpha: on ? 0.7 : 0}, on ? 2 : 0.2);

			case 'crazy':
				sunkyCrazy = true;
				dad.angularVelocity = 1800 * play.playbackRate;

			case 'stopcrazy':
				sunkyCrazy = false;
				tweenTo('dadXYA', dad, {x: -140, y: 260, angle: 0}, 0.1);
				dad.angularVelocity = 0;

			#if hxvlc
			case 'ahh':
				if (ahh != null && !play.replaying) ahh.play(); // empezando a mitad, los videos cortos de antes ya han pasado

			case 'bestday':
				dispose(ahh);
				ahh = null;
				if (bestday != null && !play.replaying) bestday.play();

			case 'fadeday':
				if (bestday != null) tweenTo('fadeday', bestday, {alpha: 0}, crochet / 500);

			case 'destroyday':
				cancelTween('fadeday');
				dispose(bestday); // ¡ya no es el mejor dia!
				bestday = null;
			#end

			case 'gato':
				if (gato != null) tweenTo('gato', gato, {alpha: 1}, crochet / 1000, null, function() tweenTo('gato2', gato, {alpha: 0}, crochet / 1000));

			case 'disk':
				if (gato != null)
				{
					cancelTween('gato');
					cancelTween('gato2');
					dispose(gato);
					gato = null;
				}
				if (disk != null) tweenTo('disk', disk, {alpha: 1}, 1);

			case 'diskbye':
				cancelTween('disk');
				if (disk != null) tweenTo('disk', disk, {alpha: 0}, 1);

			case 'diskdestroy':
				cancelTween('disk');
				dispose(disk);
				disk = null;

			case 'sans':
				if (sansTimer != null) sansTimer.cancel();
				if (sans != null) sans.alpha = 1;
				sansTimer = new FlxTimer().start(crochet / 1000, function(_) sansOff());
				if (play.distractionsHidden()) return; // carta verde: ni el fogonazo blanco
				if (bg2 != null) bg2.alpha = 1;
				tvbg.color = FlxColor.WHITE;
				if (blackwhite != null) camGame.filters = [new ShaderFilter(blackwhite)];

			case 'majin':
				if (majin != null) tweenTo('majin', majin, {alpha: 1}, 1);
				if (sansTimer != null) sansTimer.cancel();
				dispose(bg2);
				bg2 = null;
				dispose(sans);
				sans = null;
				tvbg.color = FlxColor.BLACK;
				if (blackwhite != null) camGame.filters = [];

			case 'byemajin':
				if (majin != null) tweenTo('majin', majin, {alpha: 0}, 1);

			case 'destroymajin':
				cancelTween('majin');
				dispose(majin);
				majin = null;

			case 'jumpscare':
				if (play.distractionsHidden()) return; // carta verde (30/12/2026): tapa la pantalla
				var jump:FlxSprite = new FlxSprite().loadGraphic(Paths.image('vanilla-milk/sunkage'));
				jump.cameras = [camOther];
				jump.antialiasing = ClientPrefs.data.antialiasing;
				jump.setPosition((960 - jump.width) / 2, (720 - jump.height) / 2);
				play.add(jump);
				FlxTween.tween(jump, {alpha: 0}, crochet / (1000 / 4), {ease: FlxEase.cubeInOut, onComplete: function(_)
				{
					play.remove(jump, true);
					jump.destroy();
				}});

			case 'zoomtotv':
				FlxTween.tween(camGame, {zoom: 30}, crochet / 500, {ease: FlxEase.expoIn});
				FlxTween.tween(camHUD, {zoom: 30}, crochet / 500, {ease: FlxEase.expoIn});
				play.camZoomingDecay = 0;

			#if hxvlc
			case 'arin':
				if (play.replaying || play.distractionsHidden()) return; // carta verde: baila por encima de todo
				arin.play();
				arin.alpha = 0;
				tweenTo('arin', arin, {alpha: 0.35}, 3);

			case 'arinbye':
				tweenTo('arin', arin, {alpha: 0}, 3);
			#end
		}
	}

	/** Se acaba el plano de Sans: fuera la imagen, el fondo blanco y el blanco y negro. */
	function sansOff()
	{
		if (sans != null) sans.alpha = 0;
		if (bg2 != null) bg2.alpha = 0;
		tvbg.color = FlxColor.BLACK;
		if (blackwhite != null) camGame.filters = [];
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		#if hxvlc
		// onPause de sunky.lua: los videos que suenan se paran y se reanudan al volver
		if (Std.isOfType(SubState, GameOverSubstate)) return;
		pausedVideos = [];
		for (video in [ahh, bestday, arin])
			if (video != null && video.exists && video.bitmap != null && video.bitmap.isPlaying)
			{
				video.pause();
				pausedVideos.push(video);
			}
		#end
	}

	override function closeSubState()
	{
		#if hxvlc
		if (pausedVideos != null) for (video in pausedVideos) if (video.exists) video.resume();
		pausedVideos = null;
		#end
	}
}
