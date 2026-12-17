package states.stages;

import backend.Highscore;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Paracetamol (Bikini Horrors), escenario "paracetamol" (data/stages/paracetamol.xml y .hx del mod, scripts de Aika
 * y ChezzarCat; songs/paracetamol/scripts/events.hx), 15/12/2026.
 *
 * El cuadro de Paracetamol; al principio solo se ven los ojos de Mr. Ketchup (blackblack tapa a Krabity hasta el
 * paso 64). Bloom al ritmo (bgBeat), Perlita que sube (1187), el portatil rojo con la barra en el HUD que se deshace
 * (1227-1552), los "antibioticos" que salen al azar (1328-1536), las letras de apendicitis (1640-1904), los pilares
 * que suben (2032-2128) con la luz roja, la pantalla partida (2160-2390), el susto (2390), los pilares que se mueven
 * con la camara girando y temblando (2431-2688) y el final a negro (2832). El HUD va siempre en rojo (shader red) y
 * 1 de cada 12 veces, si ya hay puntuacion, la cancion sale "shiny" (shader yellow: todo en magenta).
 *
 * Diferencias a proposito: la ventana no se pone sin bordes ni a pantalla completa (pasos 1168-1640) y el portatil
 * enseña siempre su imagen (el mod enseñaba el fondo de escritorio del jugador si no activaba su opcion de privacidad).
 * Coordenadas de los personajes como en Codename (setCnPos), cameraOffset con addCamOffset/setCamOffset.
 */
class ParacetamolStage extends BikiniStage
{
	static inline final DIR:String = 'paracetamol/stage/';

	var paracetamol:FlxSprite;
	var laptop:FlxSprite;
	var apendicitis:FlxSprite;
	var pmove:FlxSprite;
	var luzroja:FlxSprite;
	var pillars:Array<FlxSprite>;
	var suelo:FlxSprite;
	var bar:FlxSprite;
	var perla:FlxSprite;
	var blackblack:FlxSprite;
	var blackOverlay:FlxSprite;
	var jumpscare:FlxSprite;
	var shinyText:FlxText;

	var blooming:ErrorHandledRuntimeShader;
	var yellowShader:ErrorHandledRuntimeShader;
	var redShader:ErrorHandledRuntimeShader;
	var splitShader:ErrorHandledRuntimeShader;
	var dissolveShader:ErrorHandledRuntimeShader;
	var bloomingTween:FlxTween;
	var bgBeat:Bool;
	var bloomToBeat:Float;
	var beatInterval:Int;
	var letters:Bool;
	var galletaMaria:Bool;
	var isShiny:Bool;
	var camTween:FlxTween;

	var pills:Dynamic;
	var pillNames:Array<String>;
	var lastPill:String;
	var lastPosition:Int;
	var spawned:Array<FlxSprite>;

	override function create()
	{
		super.create();
		bgBeat = letters = galletaMaria = isShiny = false;
		bloomToBeat = 4;
		beatInterval = 1;
		lastPill = '';
		lastPosition = -1;
		spawned = [];
		pills = Paths.fileExists('data/$songName/antibioticos.json', TEXT) ? haxe.Json.parse(Paths.getTextFromFile('data/$songName/antibioticos.json')) : null;
		pillNames = pills != null ? Reflect.fields(pills.sprites) : [];

		paracetamol = addSprite('paracetamol', -2000, -1850, 1, 1);
		laptop = addSprite('laptop_default', 100, -200, 1.9, 0);
		apendicitis = stageSprite(DIR + 'apendicitis', -1020, -800, 1, 1, 1, [['letters', 'lmove', 16, false]]);
		apendicitis.antialiasing = false;
		apendicitis.alpha = 0;
		add(apendicitis);
		// "mascara" (la otra luz roja, siempre invisible) no se dibuja
		pmove = stageSprite(DIR + 'pilars_move', -350, -500, 1.2, 1, 1, [['move', 'pilars_move', 32, true]]);
		pmove.antialiasing = false;
		pmove.alpha = 0;
		add(pmove);
		luzroja = addSprite('luzroja', -2000, -1850, 1, 0);
		pillars = [
			addSprite('pilares_1', -330, 2000, 1.2, 0),
			addSprite('pilares_2', -50, 2000, 1, 0),
			addSprite('pilares_3', 295, 2000, 0.8, 0),
			addSprite('pilares_4', 690, 2000, 0.65, 0)
		];
		// en el XML van de atras adelante 4, 3, 2, 1
		for (p in pillars) remove(p);
		for (i in 0...4) insert(members.indexOf(luzroja) + 1 + i, pillars[3 - i]);
		suelo = addSprite('suelo', -2500, -1750, 0.5, 0);
		bar = addSprite('default_bar', -325, -185, 1.67, 0, true);
		perla = addSprite('perlita', 700, -900, 1.75, 0, true);
	}

	function addSprite(name:String, x:Float, y:Float, scale:Float, alpha:Float, smooth:Bool = false):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + name, x, y, scale);
		spr.antialiasing = smooth && ClientPrefs.data.antialiasing;
		spr.alpha = alpha;
		add(spr);
		return spr;
	}

	override function createPost()
	{
		super.createPost();
		// orden del XML: gf, bf, blackblack (2x) y dad encima de todo
		play.remove(dadGroup, true);
		play.insert(members.indexOf(boyfriendGroup) + 1, dadGroup);
		blackblack = stageSprite(DIR + 'blackblack', -300, -300, 1);
		blackblack.scale.set(2, 2);
		blackblack.antialiasing = false;
		play.insert(members.indexOf(dadGroup), blackblack);

		blackOverlay = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		blackOverlay.scale.set(FlxG.width, FlxG.height);
		blackOverlay.updateHitbox();
		blackOverlay.scrollFactor.set();
		blackOverlay.cameras = [camHUD];
		play.add(blackOverlay);

		if (isShiny)
		{
			shinyText = new FlxText(0, FlxG.height / 2 - 50 - 400, FlxG.width, 'YOU GOT PARACETAMOL SHINY!', 48);
			shinyText.alignment = CENTER;
			shinyText.scrollFactor.set();
			add(shinyText);
		}
	}

	/** create() del escenario del mod: bloom al ritmo en camGame, red en camHUD y, a veces, yellow en las dos. */
	override function buildStageShaders()
	{
		if (!ClientPrefs.data.shaders) return;
		blooming = makeShader('bikini-bloom', ['size' => 0.0, 'brightness' => 1.0, 'directions' => 8.0]);
		blooming.setInt('quality', 4);
		redShader = makeShader('bikini-red');
		splitShader = makeShader('bikini-splitScreen', ['iNumber' => 1.0]);
		splitShader.setBool('iMirror', false);
		dissolveShader = makeShader('bikini-dissolve', ['dissolve' => 0.0]);
		// 1 de cada 12, si ya se ha jugado (FunkinSave.getSongHighscore(...).score != 0)
		isShiny = FlxG.random.int(1, 12) == 1 && Highscore.getScore(songName, PlayState.storyDifficulty) != 0;
		stageHudShaders = [redShader];
		stageGameShaders = [blooming];
		if (isShiny)
		{
			yellowShader = makeShader('bikini-yellow');
			stageGameShaders.push(yellowShader);
			stageHudShaders.push(yellowShader);
		}
	}

	override function startSong()
	{
		FlxTween.tween(blackOverlay, {alpha: 0}, 1.5, {onComplete: function(_) blackOverlay.visible = false});
		if (shinyText != null)
		{
			FlxG.sound.play(Paths.sound('bikini/paracetamol_shiny'));
			FlxTween.tween(shinyText, {alpha: 0}, 5, {onComplete: function(_) shinyText.visible = false});
		}
		if (isShiny && yellowShader != null) setCameraShaders(videoCam, [yellowShader]);
	}

	function setBlooming(value:Float)
	{
		if (blooming == null) return;
		blooming.setFloat('size', Math.max(value - 1, 0) * 4.5);
		blooming.setFloat('brightness', Math.max(value, 1));
	}

	override function beatHit()
	{
		super.beatHit();
		if (bgBeat && curBeat % beatInterval == 0)
		{
			if (bloomingTween != null) bloomingTween.cancel();
			setBlooming(bloomToBeat);
			bloomingTween = FlxTween.num(bloomToBeat, 1, 0.5, {ease: FlxEase.quadOut}, setBlooming);
		}
		if (letters && curBeat % 2 == 0) apendicitis.animation.play('letters', true);
		if (galletaMaria && FlxG.random.bool(30)) spawnPill();
	}

	// ------------------------------------------------------------------ antibioticos (spawnRandomSprite)
	function spawnPill()
	{
		if (pillNames.length == 0) return;
		var name:String;
		do name = FlxG.random.getObject(pillNames) while (pillNames.length > 1 && name == lastPill);
		lastPill = name;
		var data:Dynamic = Reflect.field(pills.sprites, name);
		var positions:Array<Dynamic> = pills.positions;
		var index:Int;
		do index = FlxG.random.int(0, positions.length - 1) while (positions.length > 1 && index == lastPosition);
		lastPosition = index;

		var spr:FlxSprite = new FlxSprite();
		var key:String = DIR + 'antibioticos/' + name;
		if (data.has_anim == true)
		{
			spr.frames = Paths.getSparrowAtlas(key);
			spr.animation.addByPrefix('idle', 'idle', 24, true);
			spr.animation.play('idle');
		}
		else spr.loadGraphic(Paths.image(key));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		var aquello:Bool = name == 'aquello';
		if (aquello) spr.setPosition(-10000, 100);
		else spr.setPosition(CodenameStage.num(positions[index].x), CodenameStage.num(positions[index].y));
		var finalScale:Float = data.scale != null ? CodenameStage.num(data.scale, 1) : 1;
		spr.scale.set(0.05, 0.05);
		spr.alpha = 0;
		refit(spr);
		insert(members.indexOf(laptop) + 1, spr);
		spawned.push(spr);

		FlxTween.tween(spr, {alpha: 1}, 0.08);
		FlxTween.tween(spr.scale, {x: finalScale * 1.15, y: finalScale * 1.15}, 0.12, {ease: FlxEase.quadOut, onUpdate: function(_) refit(spr), onComplete: function(_)
		{
			FlxTween.tween(spr.scale, {x: finalScale, y: finalScale}, 0.08, {ease: FlxEase.quadInOut, onUpdate: function(_) refit(spr)});
		}});
		if (aquello)
		{
			FlxTween.tween(spr, {x: 10000}, 2, {startDelay: 1.5, ease: FlxEase.quadIn, onComplete: function(_) killPill(spr)});
			return;
		}
		FlxTween.tween(spr.scale, {x: finalScale * 1.1, y: finalScale * 1.1}, 0.08, {startDelay: 2, ease: FlxEase.quadOut, onUpdate: function(_) refit(spr), onComplete: function(_)
		{
			FlxTween.tween(spr.scale, {x: 0.05, y: 0.05}, 0.12, {ease: FlxEase.quadIn, onUpdate: function(_) refit(spr), onComplete: function(_) killPill(spr)});
			FlxTween.tween(spr, {alpha: 0}, 0.12);
		}});
	}

	static function refit(spr:FlxSprite)
	{
		spr.updateHitbox();
		spr.centerOffsets();
		spr.centerOrigin();
	}

	function killPill(spr:FlxSprite)
	{
		FlxTween.cancelTweensOf(spr);
		FlxTween.cancelTweensOf(spr.scale);
		spawned.remove(spr);
		remove(spr, true);
		spr.destroy();
	}

	// ------------------------------------------------------------------ pasos (stepHit del escenario y de events.hx)
	function setSplit(number:Null<Float>, ?mirror:Bool)
	{
		if (splitShader == null) return;
		if (number != null) splitShader.setFloat('iNumber', number);
		if (mirror != null) splitShader.setBool('iMirror', mirror);
	}

	/** El shader de pantallas necesita el tamano de la vista en pixeles de su textura (ver bikini-splitScreen.frag). */
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (splitShader == null) return;
		var ratio:Float = FlxG.stage.window != null ? FlxG.stage.window.scale : 1;
		splitShader.setFloatArray('iView', [camGame.width * FlxG.scaleMode.scale.x * ratio, camGame.height * FlxG.scaleMode.scale.y * ratio]);
	}

	override function songStep(step:Int)
	{
		switch (step)
		{
			case 64:
				blackblack.alpha = 0;
				bgBeat = true;
				bloomToBeat = 5;
				beatInterval = 2;
			case 256:
				bgBeat = true;
				bloomToBeat = 5;
				beatInterval = 1;
			case 192 | 384:
				bgBeat = false;
				if (bloomingTween != null) bloomingTween.cancel();
				setBlooming(1);
				setSplit(1);
			case 1187:
				perla.alpha = 1;
				FlxTween.tween(perla, {y: -40}, 3, {ease: FlxEase.quadOut});
			case 1224:
				perla.alpha = 0;
			case 1227:
				paracetamol.alpha = 0;
				suelo.alpha = 1;
				laptop.x -= 550;
				laptop.y -= 250;
				laptop.scrollFactor.set(0, 0);
				bar.scrollFactor.set(0, 0);
				laptop.alpha = 1;
				laptop.color = 0xFFFF0000;
				if (dissolveShader != null) laptop.shader = dissolveShader;
				bar.alpha = 1;
				bar.cameras = [camHUD];
			case 1232:
				// (en el mod el "case 1232" de la luz roja no llega a pasar: va antes este)
				setCnPos(boyfriend, 1800, 800);
				setCnPos(dad, 500, 480);
				addCamOffset(boyfriend, 400, 50);
			case 1244 | 1256 | 1268 | 1280 | 1292 | 1304 | 1316:
				FlxTween.cancelTweensOf(luzroja);
				luzroja.alpha = 1;
				FlxTween.tween(luzroja, {alpha: 0}, 0.5, {ease: FlxEase.quadOut});
			case 1328:
				galletaMaria = true;
				addCamOffset(dad, 0, -150);
			case 1428:
				bgBeat = true;
			case 1536:
				galletaMaria = false;
			case 1552:
				bgBeat = false;
				FlxTween.tween(bar, {alpha: 0}, 1, {ease: FlxEase.quadOut});
				if (dissolveShader != null) FlxTween.num(0, 1, 2.5, null, function(v:Float) dissolveShader.setFloat('dissolve', v));
				else FlxTween.tween(laptop, {alpha: 0}, 2.5);
			case 1640:
				setCnPos(dad, cnX(dad), 200);
				apendicitis.alpha = 1;
				apendicitis.scrollFactor.set(0, 0);
				letters = true;
			case 1896:
				FlxTween.tween(apendicitis, {alpha: 0}, 1, {ease: FlxEase.quadOut});
				for (p in pillars) p.alpha = 1;
			case 1904:
				letters = false;
			case 2032:
				FlxTween.tween(pillars[0], {y: -500}, 3, {ease: FlxEase.sineOut});
				FlxTween.tween(luzroja, {alpha: 0.7}, 0.8, {type: PINGPONG, ease: FlxEase.sineInOut});
			case 2064:
				FlxTween.tween(pillars[1], {y: -750}, 3, {ease: FlxEase.sineOut});
			case 2096:
				FlxTween.tween(pillars[2], {y: -950}, 3, {ease: FlxEase.sineOut});
			case 2128:
				FlxTween.tween(pillars[3], {y: -1150}, 3, {ease: FlxEase.sineOut});
			case 2160:
				FlxTween.cancelTweensOf(luzroja);
				luzroja.alpha = 0;
				if (splitShader != null && !lateGameShaders.contains(splitShader))
				{
					lateGameShaders.push(splitShader);
					refreshFilters();
				}
				setSplit(2);
			case 2192: setSplit(null, true);
			case 2224: setSplit(1, false);
			case 2240: setSplit(2, true);
			case 2256: setSplit(null, false);
			case 2272: setSplit(1);
			case 2292: setSplit(2);
			case 2296: setSplit(4, true);
			case 2300: setSplit(6);
			case 2304: setSplit(8, false);
			case 2308: setSplit(4);
			case 2312: setSplit(8, true);
			case 2316: setSplit(6);
			case 2320: setSplit(2, false);
			case 2328: setSplit(null, true);
			case 2333: setSplit(6, false);
			case 2344: setSplit(4);
			case 2352: setSplit(2);
			case 2356: setSplit(4, true);
			case 2360: setSplit(6);
			case 2364: setSplit(8, false);
			case 2368: setSplit(6);
			case 2372: setSplit(4, true);
			case 2376: setSplit(6);
			case 2380: setSplit(2, false);
			case 2390:
				setSplit(1);
				jumpscare = new FlxSprite().loadGraphic(Paths.image(DIR + 'parajump'));
				jumpscare.scrollFactor.set();
				jumpscare.setGraphicSize(FlxG.width, FlxG.height);
				jumpscare.updateHitbox();
				jumpscare.screenCenter();
				jumpscare.cameras = [camHUD];
				play.add(jumpscare);
				camGame.shake(0.008, 1000);
			case 2392:
				if (jumpscare != null)
				{
					play.remove(jumpscare, true);
					jumpscare.destroy();
					jumpscare = null;
				}
				camGame.shake(0, 0, null, true);
			case 2416:
				if (dad != null) dad.y += 150;
			case 2431:
				for (p in pillars) p.alpha = 0;
				pmove.alpha = 1;
				pmove.animation.play('move');
				// events.hx: la camara se tuerce al azar y tiembla
				chaosTween();
				camGame.shake(0.008, 100000);
			case 2688:
				suelo.alpha = 0;
				pmove.alpha = 0;
				paracetamol.alpha = 1;
				laptop.alpha = 0;
				setCnPos(dad, 100, 0);
				setCnPos(boyfriend, 1600, 580);
				setCamOffset(dad, null, -50);
				camGame.shake(0, 0, null, true);
				if (camTween != null)
				{
					camTween.cancel();
					camTween = null;
					FlxTween.tween(camGame, {angle: 0}, 0.5, {ease: FlxEase.cubeOut});
				}
			case 2768:
				setCamOffset(boyfriend, -500, -300);
			case 2832:
				blackblack.alpha = 1;
				boyfriend.visible = false;
				dad.visible = false;
				paracetamol.alpha = 0;
		}
	}

	function chaosTween()
	{
		camTween = FlxTween.tween(camGame, {angle: FlxG.random.float(-2, 2)}, FlxG.random.float(0.4, 1), {ease: FlxEase.sineInOut, onComplete: function(_)
		{
			if (camTween != null) chaosTween();
		}});
	}

	override function afterCharacterChange(value1:String)
	{
		super.afterCharacterChange(value1);
		// el negro del final tapa tambien al que entre despues
		if (lastStep >= 2832)
		{
			boyfriend.visible = false;
			dad.visible = false;
		}
	}

	override function destroy()
	{
		if (camTween != null) camTween.cancel();
		camTween = null;
		if (bloomingTween != null) bloomingTween.cancel();
		for (spr in spawned.copy()) killPill(spr);
		super.destroy();
	}
}
