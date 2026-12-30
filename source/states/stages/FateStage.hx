package states.stages;

import backend.Cards;
import flixel.FlxBasic;
import flixel.FlxCamera;
import objects.Character;
import objects.Note;
import openfl.display.BlendMode;
import psychlua.LuaUtils;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.FilterBank;
import states.stages.objects.SonicStartScreen;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Fate (Vs Sonic.exe, LORD X): port de stages/fate.lua y .hx, data/fate (shaders.lua, shaders2.lua, getOutOfMyHead.lua) y Graphics.lua.
 *  - Parte 1: Lord X a oscuras, en primeros planos, y "LET'S BEGIN". Se va, BF cae al vacio y se lo come.
 *  - Parte 2: las celdas con los seis cuadros flotando; Lord X con su espada ("fateDodge": cuenta atras, y esquivar en el NOW).
 *    Las piezas se van apagando una a una.
 *  - Parte 3: BF solo en blanco y negro, con las voces "GIVE UP" por detras; en cada golpe, su silueta crece y se borra.
 *  - Parte 4: la niebla, con Lord X enorme y BF de espaldas. Al acabar la letra, su grito (fotograma a fotograma) y el pantallazo azul,
 *    que aqui se queda dentro de la ventana (el mod ponia el juego a pantalla completa).
 *  - Con la carta morada o su bloqueo, las flechas entran y salen igual, pero no se reparten, ni se caen, ni se mecen.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class FateStage extends SonicStage
{
	static final PATH:String = 'fate/stage/';
	static final VOICES:Array<String> = ['g', 'i', 'v', 'e', '', 'u', 'p'];
	/** ms antes y despues del "NOW" en los que vale esquivar. */
	static inline final DODGE_WINDOW:Float = 240;
	#if debug
	static var noDodge:Bool = Sys.args().contains('-nododge');
	#else
	static inline final noDodge:Bool = false;
	#end

	/** Las piezas del escenario por el nombre que les dan los eventos. */
	var pieces:Map<String, FlxSprite>;
	var firstPlay:Bool;
	var frames6:Array<FlxSprite>;
	/** El Lord X del medio: el blanco de los ojos, las pupilas y la cara, encima de su cuerpo. */
	var face:Array<FlxSprite>;
	var pupils:FlxSprite;
	var look:Float;
	var bite:FlxSprite;
	var falling:FlxSprite;
	var exes:FlxAnimate;
	var illegals:Array<FlxSprite>;
	var curtains:Array<FlxSprite>;
	var fog:FlxSprite;
	var letsBegin:Array<FlxSprite>;
	var blackGame:FlxSprite;
	var letters:Array<FlxText>;
	var lettersMoving:Bool;
	var clones:Array<Character>;
	var time:Float;
	var lettersTime:Float;
	var finalStage:Bool;

	// ---- flechas
	var still:Bool;
	var wave:Bool;
	var shaking:Bool;

	// ---- esquivar
	var spacebar:FlxSprite;
	var dodgeText:FlxText;
	var counting:Bool;
	var dodgeBeats:Int;
	var dodgeAt:Float;
	var dodged:Bool;
	var dodgeLocked:Bool;
	var dodgeOpen:Bool;

	// ---- filtros
	var bank:FilterBank;
	var shadow:ErrorHandledRuntimeShader;
	var biteGlitch:ErrorHandledRuntimeShader;
	var glitching:Bool;
	var fogWave:ErrorHandledRuntimeShader;

	// ---- el grito
	var screaming:Bool;
	var screamFrame:Int;
	var redBehind:FlxSprite;
	var noise:FlxSprite;
	var alertPicture:FlxSprite;
	var whiteOther:FlxSprite;
	var blueScreen:FlxSprite;
	var bluePercent:FlxText;
	/** El cuadro de Raymond del final (solo si detras va Gotta Go), lo que le queda por decir y la cuenta del pantallazo (-1: parada). */
	var talk:objects.RaymondDialogue;
	var words:Array<backend.Raymond.RaymondLine>;
	var playNext:Void->Void;
	var blueCount:Int;
	var blueWait:Float;
	var sceneBase:Float;
	var sceneBurst:Float;
	var sceneTime:Float;
	var spikeTimer:Float;
	var screamStart:Float;
	var otherBurst:Float;

	override function create()
	{
		super.create();
		splashStyle = states.stages.objects.SonicSplashes.blood();
		hudFrame = 'hellbent/hud';
		play.songCard = false;
		firstPlay = !PlayState.seenCutscene;
		if (!firstPlay) play.skipCountdown = true; // StartScreen.lua: al reintentar, ni titulo ni espera
		pieces = [];
		frames6 = [];
		illegals = [];
		curtains = [];
		letsBegin = [];
		letters = [];
		clones = [];
		face = [];
		lettersMoving = finalStage = wave = shaking = counting = dodged = dodgeLocked = dodgeOpen = glitching = screaming = false;
		still = Cards.on('purple') || play.blockOn('purple');
		time = lettersTime = sceneBase = sceneBurst = sceneTime = spikeTimer = otherBurst = 0;
		dodgeAt = Math.NaN;
		screamFrame = blueCount = -1;
		blueWait = 0;
		play.betweenSongs = raymondStops;

		// parte 2: las celdas (alfa 0 hasta "stageMode 1")
		piece('redOverlay', 'overlay', -400, -600, 1, 2);
		pieces['redOverlay'].flipY = true;
		pieces['redOverlay'].color = FlxColor.RED;
		animated('nieblia', 'niebla', -400, -600, 2.3, 2.3, 'Símbolo 29');
		piece('cells', 'cells', -400, -600);
		var spots:Array<Array<Float>> = [[1536.2, 784.2, 0.6667], [1642.8, 305.7, 0.5], [1104.2, 383.6, 0.5], [2100, 458.25, 0.5],
			[1094.85, 805.55, 0.5], [2150, 889.85, 0.5]];
		for (i => spot in spots) frames6.push(piece('cuadro${i + 1}', 'cover${i + 1}', spot[0], spot[1], spot[2], spot[2]));
		piece('cuadrosArriba', 'upCovers', -400, -600);
		piece('ground', 'ground-dark', -400, 950, 1.2563, 1.2563); // el mod lo guarda encogido (el septimo dato de su image_trims.json)
		piece('land', 'land', 1350, 1250);
		// parte 4
		animated('niebliaFinal', 'niebla2', 80, 20, 1.8, 1, 'Símbolo 34');
		piece('fateFinal', 'finalGround', 80, 20, 1.2, 1.2);

		exes = new FlxAnimate(-400, -400);
		Paths.loadAnimateAtlas(exes, PATH + 'exes');
		exes.anim.addBySymbol('exes!', 'fate', 24, false);
		exes.antialiasing = ClientPrefs.data.antialiasing;
		exes.alpha = 0;
		add(exes);

		bite = sprite('bite', 1367, 1200);
		bite.animation.addByPrefix('bite', 'humgry', 24, false); // hasta que muerde, su primer fotograma
		bite.scale.set(0, 0);
		bite.updateHitbox();
		add(bite);
		falling = sprite('bffall', 600, 1900);
		falling.animation.addByPrefix('idle', 'Símbolo 71', 24, true);
		falling.animation.play('idle');
		falling.scale.set(3, 3);
		falling.updateHitbox();
		add(falling);

		GameOverSubstate.custom = new FateGameOver();
	}

	function sprite(name:String, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas(PATH + name);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function piece(name:String, image:String, x:Float, y:Float, scaleX:Float = 1, scaleY:Float = 1):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(PATH + image));
		return place(name, spr, scaleX, scaleY);
	}

	function animated(name:String, image:String, x:Float, y:Float, scaleX:Float, scaleY:Float, prefix:String):FlxSprite
	{
		var spr:FlxSprite = sprite(image, x, y);
		spr.animation.addByPrefix('idle', prefix, 24, true);
		spr.animation.play('idle');
		return place(name, spr, scaleX, scaleY);
	}

	function place(name:String, spr:FlxSprite, scaleX:Float, scaleY:Float):FlxSprite
	{
		spr.scale.set(scaleX, scaleY);
		spr.updateHitbox();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.alpha = 0;
		pieces.set(name, spr);
		add(spr);
		return spr;
	}

	/** Una imagen fija en una camara de la pantalla. */
	function flat(image:String, x:Float, y:Float, scaleX:Float, scaleY:Float, cam:FlxCamera):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(PATH + image));
		spr.scale.set(scaleX, scaleY);
		spr.updateHitbox();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.cameras = [cam];
		spr.alpha = 0;
		return spr;
	}

	override function createPost()
	{
		play.attackHits = 0; // los tajos (mision 'dodge')
		super.createPost();
		if (gf != null)
		{
			gf.scrollFactor.set(1, 1);
			gf.visible = false;
			makeFace();
		}
		boyfriend.visible = false;

		// justo por delante de la barra y por detras de las notas, como en el mod: los telones y la niebla la tapan
		var behind:Int = play.members.indexOf(play.gfGroup);
		if (hud != null) for (part in hud.healthParts()) behind = Std.int(Math.max(behind, play.members.indexOf(part) + 1));
		inline function under(spr:FlxBasic) play.insert(behind++, spr);
		for (y in [-1500, -3560])
		{
			var curtain:FlxSprite = flat('overlay', -550, y, 1, 3, camHUD);
			curtain.color = FlxColor.BLACK;
			curtain.flipY = y == -3560;
			curtains.push(curtain);
			under(curtain);
		}
		fog = flat('fog', 0, 0, 1, 1, camHUD);
		fog.blend = BlendMode.ADD;
		under(fog);
		for (i in 0...FlxG.random.int(4, 5))
		{
			var illegal:FlxSprite = flat('illegalinstruction', FlxG.random.int(50, 860), FlxG.random.int(30, 750), 1, 1, camHUD);
			illegals.push(illegal);
			under(illegal);
		}
		spacebar = flat('spacebar', 380, 360, 1, 1, camHUD);
		spacebar.frames = Paths.getSparrowAtlas(PATH + 'spacebar');
		spacebar.animation.addByPrefix('idle', 'Símbolo 8', 24, true);
		spacebar.animation.play('idle');
		spacebar.updateHitbox();
		under(spacebar);
		dodgeText = new FlxText(550, 250, 0, '', 40);
		dodgeText.setFormat(Paths.font('fate-sonicroco.ttf'), 40, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		dodgeText.borderSize = 2;
		dodgeText.cameras = [camHUD];
		dodgeText.visible = false;
		under(dodgeText);
		for (name in ['lets_pixel', 'lets_normal', 'begin_pixel', 'begin_normal'])
		{
			var spr:FlxSprite = flat(name, 200, -90, 0.4, 0.4, camOther);
			letsBegin.push(spr);
			under(spr);
		}

		makeLetters();
		blackGame = fullBlock(camGame, FlxColor.BLACK, 1);
		add(blackGame);
		makeScream();
		if (hud != null) for (part in hud.healthParts()) part.alpha = 0;

		for (name in ['fate-lordx2', 'fate-lordx3', 'fate-lordx4']) play.addCharacterToList(name, 1);
		for (name in ['fate-bf', 'fate-bfo', 'fate-bf-right']) play.addCharacterToList(name, 0);
		for (name in ['tick', 'whip']) Paths.sound('fate/$name');
		SonicStartScreen.precache('fate/StartScreen');
		if (firstPlay && !play.replaying) SonicStartScreen.slide(play, 'fate/StartScreen');
		makeFilters();
	}

	function makeFilters()
	{
		if (!ClientPrefs.data.shaders) return;
		fogWave = play.createRuntimeShader('fate-wavyDistortion');
		fogWave.setFloat('amount', 0.5);
		fogWave.setFloat('iTime', 0);
		fog.shader = fogWave;
		biteGlitch = play.createRuntimeShader('fate-NewGlitch2');
		biteGlitch.setFloat('binaryIntensity', 0.3);
		biteGlitch.setFloat('negativity', 0);
		if (ClientPrefs.data.lowQuality) return;

		var both:Array<FlxCamera> = [camGame, camHUD];
		bank = new FilterBank(play);
		bank.add('chrom', 'fate-chromabber', 'amount', 0, both);
		// El mod arranca la aberracion en 0,1 (shaders.lua pone 'amount = 0.1' antes de engancharla): los bordes
		// rojos y verdes del principio, hasta que el primer chromFlash la mueve desde ahi.
		bank.set('chrom', 0.1);
		bank.add('bw', 'fate-blackwhite', 'grayness', 0, both);
		var shine:ErrorHandledRuntimeShader = null;
		shine = bank.add('shine', 'fate-brightness', 'brightness', 0, both, function(v:Float)
		{
			shine.setFloat('brightness', v * 2);
			shine.setFloat('contrast', 1 + v * 4);
		});
		shine.setFloat('contrast', 1);
		shine.setFloat('saturation', 1);
		bank.add('pseudo', 'fate-pseudo', 'sort', 0, both).setFloat('iTime', 0);
		bank.add('glitch', 'fate-individualGlitches', 'binaryIntensity', 0, both);
		bank.add('pixel', 'fate-pixel', 'pixelsize', 0, both);
		bank.add('sort', 'fate-pseudo', 'sort', 0, both).setFloat('iTime', 0);
		bank.add('split', 'fate-ChromaticAbberation', 'amount', 0, [camGame]);
		bank.add('invert', 'fate-invert', null, 0, both);
		bank.add('scene', 'gotta-go-bsodGlitch', 'uIntensity', 0, both).setFloat('uTime', 0);
		bank.add('other', 'gotta-go-bsodGlitch', 'uIntensity', 0, [camOther]).setFloat('uTime', 0);
	}

	/** getOutOfMyHead.lua: siete filas de "give up", cada letra por su cuenta. */
	function makeLetters()
	{
		var before:Int = play.members.indexOf(play.boyfriendGroup);
		for (row in 1...8)
		{
			var x:Int = FlxG.random.int(-300, 800);
			for (i => char in VOICES)
			{
				if (char.length == 0) continue;
				var letter:FlxText = new FlxText(x + i * 60, -550 + row * 230, 0, char, 50);
				letter.setFormat(Paths.font('fate-sonicroco.ttf'), 50, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
				letter.borderSize = 2;
				letter.scrollFactor.set();
				letter.cameras = [camGame];
				letter.alpha = 0;
				letter.ID = row * 10 + i + 1; // fila y puesto
				letters.push(letter);
				play.insert(before++, letter);
			}
		}
	}

	/** Lo que sale durante el grito del final (stages/fate.hx). */
	function makeScream()
	{
		redBehind = fullBlock(camGame, FlxColor.RED, 0);
		addBehindDad(redBehind);
		alertPicture = flat('eas', 0, 0, 1, 1, camOther);
		alertPicture.setGraphicSize(FlxG.width, FlxG.height);
		alertPicture.updateHitbox();
		noise = new FlxSprite();
		noise.frames = Paths.getSparrowAtlas('hellbent/static');
		noise.animation.addByPrefix('idle', 'staticFLASH', 24, true);
		noise.animation.play('idle');
		noise.antialiasing = false;
		noise.setGraphicSize(FlxG.width, FlxG.height);
		noise.updateHitbox();
		noise.cameras = [camOther];
		whiteOther = fullBlock(camOther, FlxColor.WHITE, 0);
		var picture:Array<FlxSprite> = LoadingState.bluePicture(0);
		for (spr in picture) spr.cameras = [camOther];
		blueScreen = picture[0];
		bluePercent = cast picture[1];
		noise.visible = blueScreen.visible = bluePercent.visible = false;
		for (spr in [alertPicture, noise, whiteOther, blueScreen, bluePercent]) add(spr);
	}

	// ---------------------------------------------------------------- cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		updateDodge();
		updateScream(elapsed);
		updateRaymond(elapsed);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (rememberStrums()) hideStrums();
		var k:Float = elapsed * 60;
		time += elapsed / (Conductor.crochet / 450);
		for (i => spr in frames6)
		{
			if (spr.alpha < 0.1) continue;
			spr.x += Math.cos(time + 0.5) * 0.2 * k;
			spr.y += Math.sin(time + 0.2 + (i + 1) * 0.1) * 0.5 * k;
			spr.angle += Math.cos(time + 0.05) * 0.05 * k;
		}
		if (falling != null)
		{
			falling.x += Math.cos(time + 0.2) * 0.9 * k;
			falling.y += Math.sin(time + 0.4) * 0.6 * k;
			falling.angle += Math.cos(time + 0.05) * 0.05 * k;
		}
		if (exes != null && exes.alpha == 1 && exes.anim.finished) drop(exes);
		if (pupils != null && pupils.visible)
		{
			var section = PlayState.SONG.notes[Std.int(Math.max(0, play.curSection))];
			look += ((section != null && section.mustHitSection ? 1 : 0) - look) * Math.min(1, elapsed * 15);
			pupils.x = gf.x + 100 + 30 * look;
		}
		if (fogWave != null && fog.alpha > 0) fogWave.setFloat('iTime', time);
		if (glitching && biteGlitch != null) biteGlitch.setFloat('binaryIntensity', FlxG.random.bool(62) ? 0.3 : 1.3);
		for (clone in clones) SonicStage.copyAnim(clone, boyfriend, boyfriend.getAnimationName());
		moveLetters(elapsed);
		moveNotes(k);
		if (shadow != null && boyfriend.shader == shadow)
		{
			shadow.setFloat('uSpriteAlpha', boyfriend.alpha);
			shadowFrame(boyfriend, shadow);
		}
		holdAnims();
	}

	/** Mientras esquiva (BF) o ataca (Lord X), las notas no le cambian la animacion. */
	function holdAnims()
	{
		var dodging:Bool = boyfriend.getAnimationName() == 'dodge' && !boyfriend.isAnimationFinished();
		var attacking:Bool = dad.getAnimationName() == 'hey' && !dad.isAnimationFinished();
		play.notes.forEachAlive(function(note:Note)
		{
			if (note.noteType == 'No Animation') return;
			note.noAnimation = note.mustPress ? dodging : attacking;
		});
	}

	function drop(spr:FlxSprite)
	{
		FlxTween.cancelTweensOf(spr);
		play.remove(spr, true);
		if (spr == exes) exes = null;
		if (spr == falling) falling = null;
		if (spr == bite) bite = null;
		spr.destroy();
	}

	function shadowFrame(char:Character, s:ErrorHandledRuntimeShader)
	{
		if (char.frame == null) return;
		var uv = char.frame.uv;
		s.setFloatArray('uFrameBounds', [uv.x, uv.y, uv.width, uv.height]);
		s.setFloat('angOffset', char.frame.angle * Math.PI / 180);
	}

	// ---------------------------------------------------------------- las flechas
	/** Fuera de la pantalla hasta que las traen los eventos. */
	function hideStrums()
	{
		for (i => strum in play.strumLineNotes.members)
		{
			strum.y = ClientPrefs.data.downScroll ? 770 : -250;
			if (i < 4) strum.x = -500;
		}
	}

	function moveNotes(k:Float)
	{
		if (homeStrumX == null || still) return;
		if (wave)
			for (i => strum in play.strumLineNotes.members)
			{
				strum.x += Math.cos(time + i * 0.4 + 0.5) * 0.1 * k;
				strum.y += Math.cos(time + i * 0.3 + 0.5) * 0.1 * k;
			}
		if (shaking)
			for (i => strum in play.strumLineNotes.members)
				strum.setPosition(homeStrumX[i] + FlxG.random.int(-1, 2), homeStrumY[i] + FlxG.random.int(-1, 2));
	}

	/** Todas a su sitio; la primera vez (`spin`) con una vuelta: en la segunda ya estan a 360 grados. */
	function strumsHome(time:Float, step:Float, ease:Float->Float, spin:Bool)
	{
		for (i in 0...8)
		{
			if (spin) play.strumLineNotes.members[i].angle = 0;
			moveStrum(i, {x: homeStrumX[i], y: homeStrumY[i], angle: still ? 0 : 360, alpha: homeStrumAlpha[i]}, time + (i % 4) * step, ease);
		}
	}

	function strumEvent(args:Array<String>)
	{
		if (homeStrumX == null) return;
		var value:Float = args.length > 1 ? Std.parseFloat(args[1]) : Math.NaN;
		var seconds:Float = args.length > 2 ? Std.parseFloat(args[2]) : 0;
		if (Math.isNaN(seconds)) seconds = 0;
		switch (args[0])
		{
			case 'bfStrums':
				switch (args[1])
				{
					case 'return':
						for (i in 4...8) moveStrum(i, {x: homeStrumX[i], y: homeStrumY[i], angle: 0}, 1.3 + (i - 4) * 0.1, FlxEase.backOut);
					case 'tweenCenter':
						if (!still) for (i in 4...8) moveStrum(i, {x: SonicStage.SPREAD_X[i - 4]}, 3, FlxEase.backInOut);
						for (i in 0...4) moveStrum(i, {alpha: 0}, 2, FlxEase.backInOut);
					case 'fall':
						if (still) return;
						for (i in 4...8)
						{
							var strum = play.strumLineNotes.members[i];
							FlxTween.cancelTweensOf(strum);
							FlxTween.tween(strum, {x: strum.x + FlxG.random.int(-25, 25)}, 1.3 / play.playbackRate, {ease: FlxEase.circOut});
							FlxTween.tween(strum, {y: 850}, 2 / play.playbackRate, {ease: FlxEase.backIn});
							FlxTween.tween(strum, {angle: FlxG.random.int(-15, 15)}, (1.3 + i * 0.1) / play.playbackRate);
						}
				}
			case 'dadStrums':
				for (i in 0...4) moveStrum(i, {x: homeStrumX[i], y: homeStrumY[i], angle: 0}, 0.9 + i * 0.1, FlxEase.smootherStepOut);
			case 'general':
				strumsHome(1, 0.2, FlxEase.backOut, true);
			case 'generalSmoother':
				strumsHome(3, 0.2, FlxEase.backInOut, false);
			case 'wave':
				wave = args[1] == 'true';
			case 'shake':
				shaking = args[1] == 'true';
				if (!shaking && !still) for (i in 0...8) play.strumLineNotes.members[i].setPosition(homeStrumX[i], homeStrumY[i]);
			case 'fadeBFStrums':
				if (!Math.isNaN(value)) for (i in 4...8) moveStrum(i, {alpha: value}, seconds);
			case 'fadeDADStrums':
				if (!Math.isNaN(value)) for (i in 0...4) moveStrum(i, {alpha: value * homeStrumAlpha[i]}, seconds);
			case 'fadeStrum':
				var i:Null<Int> = Std.parseInt(args[1]);
				if (i == null || i < 0 || i > 7) return;
				FlxTween.cancelTweensOf(play.strumLineNotes.members[i], ['alpha']);
				play.strumLineNotes.members[i].alpha = Math.min(seconds, homeStrumAlpha[i]);
		}
	}

	// ---------------------------------------------------------------- eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (rememberStrums()) hideStrums(); // al empezar a mitad (-at, editor de charts), los eventos de antes llegan los primeros
		switch (eventName)
		{
			case 'fateEvents':
				var args:Array<String> = [for (part in value2.split(',')) part.trim()];
				switch (value1.trim())
				{
					case 'strums': strumEvent(args);
					case 'stageMode': stageMode(args);
					case 'songEvents': songEvent(args);
					case 'HUD': hudEvent(args);
					case 'theVoices': voices(args[0] == 'remove');
				}

			case 'fateDodge':
				startDodge(Std.parseInt(value1), strumTime);

			case 'exeProp':
				var value:Float = Std.parseFloat(value2);
				if (Math.isNaN(value)) return;
				switch (value1)
				{
					case 'cameraSpeed': play.cameraSpeed = value;
					case 'camZoomingMult': play.camZoomingMult = value;
					case 'camZoomingDecay': play.camZoomingDecay = value;
					case 'camHUD.alpha': camHUD.alpha = value;
					case 'BlackGraphicGame.alpha':
						FlxTween.cancelTweensOf(blackGame);
						blackGame.alpha = value;
				}

			case 'chromFlash': filterEvent('chrom', value1, value2);
			case 'bwFlash': filterEvent('bw', value1, value2);
			case 'pseudoFlash': filterEvent('pseudo', value1, value2);
			case 'bloomFlash': if (ClientPrefs.data.flashing) filterEvent('shine', value1, value2);

			case 'glitchChar': // solo "lordXBite"
				glitching = value2.trim() == '';
				if (bite != null && biteGlitch != null) bite.shader = value2.trim() == 'remove' ? null : biteGlitch;
		}
	}

	/** v1 = "de, a"; v2 = "segundos, curva". */
	function filterEvent(name:String, value1:String, value2:String)
	{
		if (bank == null) return;
		var values:Array<String> = value1.split(',');
		var opts:Array<String> = value2.split(',');
		var from:Float = Std.parseFloat(values[0]);
		var to:Float = values.length > 1 ? Std.parseFloat(values[1]) : from;
		var seconds:Float = Std.parseFloat(opts[0]);
		if (Math.isNaN(from) || Math.isNaN(to)) return;
		bank.tween(name, from, to, Math.isNaN(seconds) ? 0.001 : seconds, LuaUtils.getTweenEaseByString(opts.length > 1 ? opts[1].trim() : ''));
	}

	function fade(obj:FlxSprite, to:Float, seconds:Float, ?ease:Float->Float)
	{
		if (obj == null) return;
		FlxTween.cancelTweensOf(obj, ['alpha']);
		FlxTween.tween(obj, {alpha: to}, Math.max(0.001, seconds / play.playbackRate), {ease: ease});
	}

	function songEvent(args:Array<String>)
	{
		switch (args[0])
		{
			case 'tweenGraphAlpha':
				fade(blackGame, Std.parseFloat(args[1]), Std.parseFloat(args[2]));

			case 'lets-begin':
				// lets_pixel, lets_normal, begin_pixel, begin_normal
				for (i => spr in letsBegin) spr.alpha = args[1] != 'none' && (i % 2 == 0) == (args[1] == 'pixel') ? 1 : 0;

			case 'hideDADPart1':
				exes.alpha = 1;
				exes.anim.play('exes!', true);
				fade(dad, 0, 1);
				if (homeStrumX == null) return;
				for (i in 0...4)
				{
					moveStrum(i, {x: -500}, 0.6 + i * 0.2, FlxEase.backInOut); // sin fundirse: su tween de x cancela el de alfa (mismo nombre)
					if (!still) moveStrum(i + 4, {x: SonicStage.SPREAD_X[i]}, 2 + i * 0.3, FlxEase.backInOut);
				}

			case 'showFallingBF':
				if (falling == null) return;
				FlxTween.tween(falling, {y: 600}, 0.9 / play.playbackRate, {ease: FlxEase.circOut});
				FlxTween.tween(falling.scale, {x: 1, y: 1}, 1.2 / play.playbackRate, {ease: FlxEase.smootherStepOut});

			case 'eatingBF':
				if (falling == null || bite == null) return;
				FlxTween.tween(bite.scale, {x: 1, y: 1}, 1 / play.playbackRate, {ease: FlxEase.smootherStepOut});
				FlxTween.cancelTweensOf(falling.scale);
				FlxTween.tween(falling.scale, {x: 0, y: 0}, 1.3 / play.playbackRate, {ease: FlxEase.smootherStepOut});
				FlxTween.tween(falling, {x: 550, y: 570}, 1.3 / play.playbackRate, {ease: FlxEase.smootherStepOut});

			case 'bite':
				if (bite != null) bite.animation.play('bite', true);

			case 'illegalinstruction':
				for (spr in illegals) spr.alpha = 1;

			case 'transition':
				for (spr in curtains)
				{
					spr.alpha = 1;
					spr.velocity.y = 1100;
				}
				new FlxTimer().start(5 / play.playbackRate, function(_) for (spr in curtains) spr.visible = false);

			case 'redOverlayTime':
				var red = pieces['redOverlay'];
				FlxTween.cancelTweensOf(red);
				FlxTween.tween(red, {alpha: 1}, 1.4 / play.playbackRate, {ease: FlxEase.smootherStepOut, type: PINGPONG});

			case 'redOverlayEnd':
				fade(pieces['redOverlay'], 0, 1.4, FlxEase.smootherStepOut);

			case 'cloneBF':
				cloneBF();

			case 'setCountDown':
				countdownPicture(args[1]);

			case 'in his world':
				fade(fog, 1, 2);

			case 'killing myself':
				play.triggerEvent('Change Character', 'dad', 'fate-lordx4', strumTimeNow());
				dad.playAnim('jarona', true);
				dad.specialAnim = true;
				dad.x -= 500;
				dad.y -= 840;
				screaming = true;
				screamFrame = -1;
				screamStart = strumTimeNow();
		}
	}

	inline function strumTimeNow():Float return Conductor.songPosition;

	function hudEvent(args:Array<String>)
	{
		if (args[0] == 'hideHUD')
		{
			FlxTween.cancelTweensOf(camHUD, ['alpha']);
			FlxTween.tween(camHUD, {alpha: args[1] == 'true' ? 0 : 1}, 1);
			return;
		}
		if (hud == null) return;
		for (part in hud.healthParts())
			if (args[0] == 'hideHealth') fade(part, args[1] == 'true' ? 0 : 1, 1.5);
			else
			{
				FlxTween.cancelTweensOf(part, ['alpha']);
				part.alpha = Std.parseFloat(args[1]);
			}
	}

	/** "stageMode": las partes de la cancion, y "fadeStage, pieza", que apaga una. */
	function stageMode(args:Array<String>)
	{
		switch (args[0])
		{
			case '1':
				if (exes != null) drop(exes);
				if (falling != null) drop(falling);
				if (bite != null) drop(bite);
				FlxTween.cancelTweensOf(blackGame);
				blackGame.alpha = 0;
				if (hud != null) for (part in hud.healthParts()) fade(part, 1, 3);
				for (name in ['cells', 'cuadrosArriba', 'ground', 'land']) pieces[name].alpha = 1;
				for (spr in frames6) spr.alpha = 1;
				pieces['nieblia'].alpha = 0.2;
				for (spr in illegals) spr.alpha = 0;
				play.triggerEvent('Change Character', 'dad', 'fate-lordx2', strumTimeNow());
				play.triggerEvent('Change Character', 'bf', 'fate-bf', strumTimeNow());
				if (gf != null) gf.visible = true;
				for (spr in face) spr.visible = true;
				boyfriend.visible = true;
				FlxTween.cancelTweensOf(dad);
				dad.alpha = 1;
				dad.y += 60;
				boyfriend.x -= 210;
				boyfriend.y += 60 + 65;
				shadeBF();
				bfCam.set(2190, 1350);
				dadCam.set(1470, 1350);
				customCameraZoom('MiddleZoom', 0.3);

			case '2':
				for (name => spr in pieces) if (name != 'niebliaFinal' && name != 'fateFinal') hide(spr);
				dad.y -= 60;
				boyfriend.shader = null; // el shader pinta con su propio alfa: el BF de antes se seguia viendo junto a la silueta
				play.triggerEvent('Change Character', 'bf', 'fate-bfo', strumTimeNow());
				if (gf != null) gf.visible = false;
				for (spr in face) hide(spr);
				dad.visible = false;

			case '3':
				for (spr in curtains) spr.visible = false;
				for (name in ['niebliaFinal', 'fateFinal']) pieces[name].alpha = 1;
				play.triggerEvent('Change Character', 'dad', 'fate-lordx3', strumTimeNow());
				play.triggerEvent('Change Character', 'bf', 'fate-bf-right', strumTimeNow());
				dad.visible = true;
				dad.alpha = 1;
				boyfriend.x -= 500;
				boyfriend.y -= 620;
				dad.x -= 500;
				dad.y -= 840;
				bfCam.set(1620, 850);
				dadCam.set(870, 450);
				middleCam.set(1280, 740);
				customCameraZoom('MiddleZoom', 0.55);
				finalStage = true;

			case 'fadeStage':
				switch (args[1])
				{
					case 'gf':
						fade(gf, 0, 2);
						for (spr in face) fade(spr, 0, 2);
					case 'dad': fade(dad, 0, 2);
					case 'iconOpp': if (hud != null) fade(hud.iconOpp, 0, 2);
					default: if (pieces.exists(args[1])) fade(pieces[args[1]], 0, 2);
				}
		}
	}

	/** "lord x m.lua": el del medio lleva la cara y los ojos aparte, y mira hacia quien canta. */
	function makeFace()
	{
		var cara:FlxSprite = sprite('m-face', gf.x + 80, gf.y + 266);
		cara.animation.addByPrefix('idle', 'Símbolo 408', 24, true);
		cara.animation.play('idle');
		pupils = new FlxSprite(gf.x + 140, gf.y + 331).loadGraphic(Paths.image(PATH + 'm-pupils'));
		pupils.scale.set(0.75, 1);
		var whites:FlxSprite = new FlxSprite(gf.x + 115, gf.y + 301).loadGraphic(Paths.image(PATH + 'm-eyes'));
		whites.scale.set(0.82, 0.9);
		face = [whites, pupils, cara];
		for (i => spr in face)
		{
			if (spr != cara) spr.updateHitbox();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.visible = false;
			play.insert(play.members.indexOf(play.gfGroup) + 1 + i, spr);
		}
	}

	/** Una pieza que ya no vuelve: ni se dibuja ni se mueve. */
	function hide(spr:FlxSprite)
	{
		FlxTween.cancelTweensOf(spr);
		spr.alpha = 0;
		spr.kill();
	}

	/** shaders.lua: el BF de las celdas va apagado de color. */
	function shadeBF()
	{
		if (!ClientPrefs.data.shaders || ClientPrefs.data.lowQuality) return;
		shadow = play.createRuntimeShader('fate-DropShadowShader');
		for (name => value in ['hue' => 10.0, 'saturation' => -70, 'contrast' => 0, 'brightness' => 0, 'str' => 1, 'thr' => 0.1, 'thr2' => 0,
			'ang' => 0, 'dist' => 0, 'angOffset' => 0, 'AA_STAGES' => 4, 'uSpriteAlpha' => 1]) shadow.setFloat(name, value);
		shadow.setFloatArray('dropColor', [0, 0, 0]);
		shadow.setBool('useMask', false);
		boyfriend.shader = shadow;
	}

	/** La silueta de BF que crece y se borra. */
	function cloneBF()
	{
		var clone:Character = new Character(boyfriend.x, boyfriend.y, boyfriend.curCharacter, boyfriend.isPlayer);
		clone.setPosition(boyfriend.x, boyfriend.y);
		clone.scale.copyFrom(boyfriend.scale);
		clone.alpha = 0.8;
		clones.push(clone);
		add(clone);
		var time:Float = 1 / play.playbackRate;
		FlxTween.tween(clone.scale, {x: clone.scale.x + 0.4, y: clone.scale.y + 0.4}, time);
		FlxTween.tween(clone, {alpha: 0}, time, {ease: FlxEase.circOut, onComplete: function(_)
		{
			clones.remove(clone);
			FlxTween.cancelTweensOf(clone.scale);
			play.remove(clone, true);
			clone.destroy();
		}});
	}

	/** "ready", "set" y "go", otra vez, antes de la parte 4. */
	function countdownPicture(name:String)
	{
		var spr:FlxSprite = new FlxSprite(350, 200).loadGraphic(Paths.image(name));
		spr.scale.set(0.8, 0.8);
		spr.updateHitbox();
		if (name == 'go') spr.setPosition(spr.x - 124 * 0.8, spr.y - 96 * 0.8); // el nuestro trae margen; el del mod, no
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.cameras = [camHUD];
		add(spr);
		var time:Float = 0.6 / play.playbackRate;
		FlxTween.tween(spr.scale, {x: 0.6, y: 0.6}, time, {ease: FlxEase.circOut});
		FlxTween.tween(spr, {x: spr.x + FlxG.random.float(-20, 20), y: spr.y + 80, alpha: 0, angle: FlxG.random.float(-5, 5)}, time,
			{ease: FlxEase.smootherStepOut, onComplete: function(_)
			{
				play.remove(spr, true);
				spr.destroy();
			}});
	}

	// ---------------------------------------------------------------- las voces
	function voices(leaving:Bool)
	{
		lettersMoving = true;
		for (letter in letters)
		{
			var row:Int = Std.int(letter.ID / 10);
			var i:Int = letter.ID % 10;
			FlxTween.cancelTweensOf(letter);
			FlxTween.tween(letter, {x: letter.x + 500}, (20 + row * 5) / play.playbackRate);
			if (leaving) FlxTween.tween(letter, {alpha: 0}, (1 + row * i * 0.2) / play.playbackRate, {onComplete: function(_) letter.kill()});
			else FlxTween.tween(letter, {alpha: 0.5}, (1 + row * i * 0.5) / play.playbackRate);
		}
	}

	function moveLetters(elapsed:Float)
	{
		if (!lettersMoving) return;
		lettersTime += elapsed;
		for (letter in letters)
		{
			letter.offset.y -= Math.sin(lettersTime + letter.ID % 10) * 0.1 * elapsed * 60;
			letter.offset.x -= Math.sin(lettersTime + 0.5) * 0.1 * elapsed * 60;
		}
	}

	// ---------------------------------------------------------------- los tajos (fateDodge)
	function startDodge(beats:Null<Int>, strumTime:Float)
	{
		if (beats != null && Conductor.songPosition > strumTime + (beats + 1) * Conductor.crochet) return; // al empezar a mitad (editor), los de antes no
		if (beats == null) return;
		counting = dodgeOpen = true;
		dodged = dodgeLocked = false;
		dodgeBeats = beats;
		dodgeAt = strumTime + (beats - 1) * Conductor.crochet; // el pulso del "NOW": el del propio evento ya descuenta uno
		dodgeText.visible = false;
	}

	override function beatHit()
	{
		super.beatHit();
		if (!counting) return;
		dodgeBeats--;
		FlxG.sound.play(Paths.sound('fate/tick'), 0.5);
		if (!dodged && !dodgeLocked) popSpacebar();
		dodgeText.visible = true;
		dodgeText.text = '$dodgeBeats';
		if (dodgeBeats > 0) return;
		counting = false;
		FlxG.sound.play(Paths.sound('fate/whip'));
		if (dad.hasAnimation('hey')) dad.playAnim('hey', true);
		dad.specialAnim = true;
		dodgeText.text = 'NOW';
		FlxTween.cancelTweensOf(dodgeText, ['color']);
		FlxTween.color(dodgeText, 0.5 / play.playbackRate, FlxColor.RED, FlxColor.WHITE, {ease: FlxEase.circOut});
		new FlxTimer().start(1 / play.playbackRate, function(_) if (!counting) dodgeText.visible = false);
		if (dodged) dodgeAnim();
		// ya mismo, sin esperar a updatePost: la nota que cae en este mismo pulso pisaba el zarpazo (no se veia)
		holdAnims();
	}

	function popSpacebar()
	{
		FlxTween.cancelTweensOf(spacebar.scale);
		FlxTween.cancelTweensOf(dodgeText.scale);
		FlxTween.cancelTweensOf(dodgeText, ['angle']);
		spacebar.scale.set(0.8, 0.8);
		spacebar.updateHitbox();
		spacebar.alpha = 1;
		dodgeText.scale.set(1.1, 1.1);
		dodgeText.updateHitbox();
		dodgeText.angle = FlxG.random.float(-5, 5);
		var time:Float = 0.5 / play.playbackRate;
		FlxTween.tween(spacebar.scale, {x: 0.85, y: 0.85}, time, {ease: FlxEase.circOut});
		FlxTween.tween(dodgeText.scale, {x: 1, y: 1}, time, {ease: FlxEase.circOut});
		FlxTween.tween(dodgeText, {angle: 0}, time, {ease: FlxEase.circOut});
	}

	function dodgeAnim()
	{
		boyfriend.playAnim('dodge', true);
		boyfriend.specialAnim = true;
		holdAnims();
	}

	function dodge()
	{
		dodged = true;
		spacebar.alpha = 0;
		if (!counting) dodgeAnim(); // el "NOW" ya ha salido
	}

	function updateDodge()
	{
		if (!dodgeOpen) return;
		var off:Float = Conductor.songPosition - dodgeAt;
		var inWindow:Bool = off >= -DODGE_WINDOW - play.warnAhead() * 1000 && off <= DODGE_WINDOW; // Cat Ears: vale antes
		if (!dodged && !dodgeLocked)
		{
			if (play.autoMechanics)
			{
				if (!noDodge && off >= -DODGE_WINDOW / 2 && inWindow) dodge();
			}
			else if (Controls.instance.justPressed('dodge'))
			{
				if (inWindow) dodge();
				else
				{
					dodgeLocked = true; // demasiado pronto: ya no hay otra
					spacebar.alpha = 0;
				}
			}
		}
		if (off <= DODGE_WINDOW) return;
		dodgeOpen = false;
		spacebar.alpha = 0;
		if (dodged) return;
		if (play.autoDodge()) // carta o bloque cafe, Task Manager
		{
			dodgeAnim();
			return;
		}
		play.attackHits++;
		var lost:Float = 0;
		FlxTween.num(0, 0.7, 0.6 / play.playbackRate, {ease: FlxEase.circOut}, function(v:Float)
		{
			play.health -= v - lost;
			lost = v;
		});
	}

	// ---------------------------------------------------------------- compases y pasos
	override function sectionHit()
	{
		super.sectionHit();
		if (!finalStage || cameraCenter) return;
		var section = PlayState.SONG.notes[play.curSection];
		ogZoom = section != null && section.mustHitSection ? 0.7 : 0.9;
		if (play.curSection % 2 == 0) overrideZoom = false;
		if (!overrideZoom) restZoom();
	}

	override function stepHit()
	{
		super.stepHit();
		switch (curStep)
		{
			case 3216:
				fade(pieces['niebliaFinal'], 0, 3.6, FlxEase.smootherStepOut);
				FlxTween.cancelTweensOf(camHUD, ['alpha']);
				FlxTween.tween(camHUD, {alpha: 0}, 3.6 / play.playbackRate, {ease: FlxEase.smootherStepOut});
			case 3428:
				if (ClientPrefs.data.flashing) fade(whiteOther, 0.4, 0.4);
				otherBurst = 0.45;
			case 3462:
				blueScreen.visible = bluePercent.visible = true;
				screaming = false;
				sceneBase = sceneBurst = otherBurst = 0;
				if (bank != null) bank.clear();
			case 3488:
				fade(blackGame, 1, 4.8, FlxEase.smootherStepOut);
		}
	}

	// ---------------------------------------------------------------- Raymond, entre Fate y Gotta Go
	/**
	 * En el Star Road, detras de Fate va Gotta Go (27/12/2026, idea suya): el pantallazo del final era una broma. Encima sale el cuadro de Raymond, sin ella;
	 * al cerrarlo suena la vida extra de Touhou y la cuenta empieza a subir, y ya no para hasta que arranca la otra (LoadingState.blue).
	 */
	function raymondStops(go:Void->Void)
	{
		blueScreen.visible = bluePercent.visible = true;
		if (bank != null) bank.clear();
		playNext = go;
		var node = states.OverworldState.songNode();
		var scene:String = backend.SecondSong.scene(node);
		words = scene == 'fate_first' ? backend.Raymond.lines('fate_troll').concat(backend.Raymond.lines(scene)) : backend.Raymond.lines(scene);
		backend.SecondSong.mark(node, 'box'); // descubierta: vale aunque cierre el juego aqui
		talk = new objects.RaymondDialogue(90, 500, 1100, 196);
		talk.cameras = [camOther];
		talk.visible = false;
		add(talk);
		new FlxTimer().start(0.6, function(_) nextWords());
	}

	function nextWords()
	{
		var line = words.shift();
		if (line != null)
		{
			talk.say(backend.Raymond.fill(line.text), line.tone);
			return;
		}
		talk.visible = false;
		FlxG.sound.play(Paths.sound('touhou/extend'));
		blueCount = 0;
		blueWait = 0.9;
	}

	function updateRaymond(elapsed:Float)
	{
		if (talk == null) return;
		if (talk.visible)
		{
			if (Controls.instance.ACCEPT #if debug || talk.finished && Sys.args().contains('-raymond-next') #end)
			{
				if (!talk.finished) talk.finish();
				else nextWords();
			}
			return;
		}
		if (blueCount < 0) return;
		blueWait -= elapsed;
		if (blueWait > 0) return;
		if (blueCount >= 12)
		{
			LoadingState.blue = blueCount;
			blueCount = -1;
			playNext();
			return;
		}
		blueCount += FlxG.random.int(1, 5);
		blueWait = FlxG.random.float(0.12, 0.35);
		bluePercent.text = '$blueCount% complete';
	}

	// ---------------------------------------------------------------- el grito
	function updateScream(elapsed:Float)
	{
		if (screaming && dad.getAnimationName() == 'jarona')
		{
			// el grito y sus golpes de imagen van con la musica: si el juego ha dado un tiron, la animacion se pone al dia
			var due:Int = Std.int((Conductor.songPosition - screamStart) / 1000 * 24);
			if (dad.isAnimateAtlas && due - dad.atlas.anim.curFrame > 1 && due < dad.atlas.anim.length) dad.atlas.anim.curFrame = due;
			var frame:Int = SonicStage.animFrame(dad);
			while (screamFrame < frame) screamAt(++screamFrame);
			// la subida de 92 a 117 y la meseta de 161 a 185
			sceneBase = frame >= 161 && frame < 185 ? 0.3 : 0.08 + (frame >= 92 && frame < 117 ? (frame - 92) / 25 * 0.4 : 0);
		}
		if (bank == null || play.distractionsHidden()) return; // la carta verde quita los fallos de imagen
		if (sceneBase > 0 || sceneBurst > 0)
		{
			sceneBurst = Math.max(0, sceneBurst - elapsed * 2.5);
			spikeTimer -= elapsed;
			if (sceneBase > 0 && spikeTimer <= 0)
			{
				spikeTimer = FlxG.random.float(0.4, 1.5);
				sceneBurst = Math.max(sceneBurst, FlxG.random.float(0.3, 0.6));
			}
			sceneTime += elapsed;
			bank.shader('scene').setFloat('uTime', sceneTime);
			bank.set('scene', Math.max(sceneBase, sceneBurst));
		}
		if (otherBurst > 0 || bank.get('other') > 0)
		{
			otherBurst = Math.max(0, otherBurst - elapsed * 2.5);
			bank.shader('other').setFloat('uTime', sceneTime);
			bank.set('other', otherBurst);
		}
	}

	/** Lo que pasa en cada fotograma del grito (stages/fate.hx y shaders2.lua). */
	function screamAt(frame:Int)
	{
		var flashing:Bool = ClientPrefs.data.flashing;
		var glitchy:Bool = bank != null && !play.distractionsHidden();
		inline function set(name:String, value:Float) if (glitchy) bank.stop(name, value);
		inline function to(name:String, value:Float, time:Float, ?ease:Float->Float) if (glitchy) bank.tween(name, null, value, time, ease);
		switch (frame)
		{
			case 0:
				sceneBurst = 1;
				camGame.shake(0.01, 0.3);
				to('sort', 0.5, 0.3, FlxEase.smootherStepOut);
				to('glitch', 2, 0.3, FlxEase.smootherStepOut);
			case 25:
				sceneBurst = otherBurst = 0.9;
				noise.visible = flashing;
				set('sort', 0);
				set('glitch', 0);
			case 43:
				sceneBurst = 0.5;
				otherBurst = 0.6;
				noise.visible = false;
			case 55:
				sceneBurst = 0.8;
				set('sort', 0.5);
				set('glitch', 2);
				to('split', 0.45, 2.1, FlxEase.smootherStepIn);
			case 92:
				if (flashing) fade(redBehind, 1, 0.78);
				to('sort', 1.5, 0.78);
				to('pixel', 15, 0.78);
				FlxTween.color(dad, 0.78 / play.playbackRate, dad.color, FlxColor.RED);
			case 117:
				sceneBurst = 1;
				camGame.shake(0.015, 0.2);
				hideRed();
				set('sort', 0.3);
				set('pixel', 0);
			case 125:
				sceneBurst = 0.85;
				set('glitch', 4);
			case 131:
				sceneBurst = 0.6;
				set('glitch', 2);
			case 139:
				sceneBurst = 0.85;
				set('glitch', 6);
			case 144:
				sceneBurst = 0.6;
				set('glitch', 4);
			case 161:
				sceneBurst = 1;
				camGame.shake(0.02, 0.25);
				if (flashing)
				{
					redBehind.alpha = 1;
					set('invert', 1);
				}
				dad.color = FlxColor.RED;
				set('glitch', 3);
			case 185:
				sceneBurst = 0.9;
				hideRed();
				set('glitch', 2);
				set('invert', 0);
			case 230:
				sceneBurst = 0.7;
				otherBurst = 1;
				alertPicture.alpha = 1;
			case 243:
				otherBurst = 0.6;
			case 256:
				sceneBurst = 0.8;
				otherBurst = 0.9;
				alertPicture.alpha = 0;
				set('glitch', 0.3);
			case 282:
				to('sort', 1.2, 0.3, FlxEase.smootherStepIn);
			case 292:
				set('sort', 0.3);
				to('split', 2, 1.3, FlxEase.smootherStepIn);
				to('pixel', 10, 1.3, FlxEase.smootherStepIn);
			case 326:
				set('split', 0.3);
				set('pixel', 0);
				set('glitch', 0.05);
			case 363:
				to('sort', 2, 6, FlxEase.smootherStepInOut);
				fade(dad, 0, 3, FlxEase.smootherStepInOut);
		}
	}

	function hideRed()
	{
		FlxTween.cancelTweensOf(redBehind);
		redBehind.alpha = 0;
		FlxTween.cancelTweensOf(dad);
		dad.color = FlxColor.WHITE;
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		if (Std.isOfType(SubState, GameOverSubstate) && bank != null) bank.clear();
	}
}

/**
 * La muerte de Hellbent y Fate en el mod (scripts/raimbow death screens.hx): la mandibula de Lord X, y 0,8 s despues la cabeza; ya en
 * bucle, una de sus cinco frases, que se repite con su subtitulo mientras no se elija nada.
 */
class FateGameOver extends GameOverCustom
{
	/** Lo que dura cada subtitulo y su texto; la quinta frase es solo un ruido. */
	static final LINES:Array<{text:String, time:Float}> = [
		{text: 'Hello.... Old friend.', time: 5.1},
		{text: 'I am the first, but not the original.', time: 6},
		{text: 'Do you enjoy the improvements I\'ve made?', time: 6.2},
		{text: 'Once I have your soul, we will play forever.', time: 9.2},
		{text: '', time: 0}
	];

	/** La cabeza va en (480, 50) en el mod, que coloca cada animacion por la esquina de su recuadro. La nuestra, por el origen del simbolo: un sitio para cada una. */
	static final HEAD_IN:Array<Float> = [126.2, -626.4];
	static final HEAD_LOOP:Array<Float> = [160.2, -166.2];

	var head:FlxAnimate;
	var wait:Float;
	var spoken:Bool;
	var voice:FlxSound;
	var subtitle:FlxText;
	var box:FlxSprite;
	var line:Int;
	var confirmed:Bool;
	var flashed:Bool;

	public function new()
	{
		super();
		autoLoop = false;
		lateEnd = wholeLastFrame = true;
	}

	override function create()
	{
		wait = 0.8;
		spoken = confirmed = flashed = false;
		var cam = FlxG.camera;
		cam.follow(null);
		cam.scroll.set();
		cam.targetOffset.set();
		cam.zoom = 0.7;
		var bf:Character = sub.boyfriend;
		bf.scrollFactor.set();
		// En el mod, en (480, 350) y reflejado. flxanimate refleja segun el ancho del fotograma anterior y las manos saltaban de sitio al caer y al
		// reintentar: se refleja con la escala, y los offsets del personaje ya cuentan con ello (convert_atlas_offsets, mirrored).
		bf.setPosition(479, 353);
		bf.flipX = false;
		bf.scale.x = -bf.scale.x;
		bf.visible = false;

		head = new FlxAnimate(HEAD_IN[0], HEAD_IN[1]);
		Paths.loadAnimateAtlas(head, 'fate/gameover/head');
		// La libreria deja de origen un punto prestado (FlxPoint.weak) que otro objeto pisa despues: se le da uno propio
		@:privateAccess head.origin = flixel.math.FlxPoint.get();
		head.anim.addBySymbol('deahrt', 'deahrt', 24, false);
		head.anim.addBySymbol('loop', 'loop', 24, true);
		head.scale.set(1.7, 1.7);
		head.scrollFactor.set();
		head.antialiasing = ClientPrefs.data.antialiasing;
		head.visible = false;
		sub.add(head);
	}

	override function update(elapsed:Float)
	{
		if (wait > 0)
		{
			wait -= elapsed;
			if (wait > 0 || confirmed) return;
			sub.boyfriend.visible = head.visible = true;
			sub.boyfriend.playAnim('firstDeath', true);
			head.anim.play('deahrt', true);
			return;
		}
		if (confirmed)
		{
			if (flashed || !sub.animationOver()) return;
			flashed = true;
			if (ClientPrefs.data.flashing) FlxG.camera.flash(0xFFFF0000, 1, null, true);
			sub.boyfriend.visible = head.visible = false;
			sub.playEnd();
			return;
		}
		if (!spoken && sub.boyfriend.getAnimationName() == 'firstDeath' && sub.animationOver())
		{
			spoken = true;
			sub.startDeathLoop();
			head.anim.play('loop', true);
			head.setPosition(HEAD_LOOP[0], HEAD_LOOP[1]);
			speak();
		}
		// la frase se dice una vez: el mod la carga en bucle, pero en su video no se repite
		if (subtitle != null) subtitle.visible = box.visible = voice.playing && voice.time / 1000 < LINES[line].time;
	}

	function speak()
	{
		line = FlxG.random.int(0, LINES.length - 1);
		voice = FlxG.sound.play(Paths.sound('fate/voice${line + 1}'), 1);
		if (LINES[line].text.length == 0) return;
		subtitle = new FlxText(0, Std.int(FlxG.height * 0.85), Std.int(FlxG.width * 0.75), LINES[line].text, 25);
		subtitle.setFormat(Paths.font('vcr.ttf'), 25, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		subtitle.borderSize = 2;
		subtitle.screenCenter(X);
		var width:Int = Std.int(subtitle.textField.textWidth) + 8;
		box = new FlxSprite((FlxG.width - width) / 2, subtitle.y).makeGraphic(width, Std.int(subtitle.height) + 2, FlxColor.BLACK);
		box.alpha = 0.6;
		for (spr in [box, subtitle])
		{
			spr.scrollFactor.set();
			spr.cameras = [PlayState.instance.camOther];
			sub.add(spr);
		}
	}

	override function confirm()
	{
		confirmed = true;
		quiet();
	}

	override function leave() quiet();

	function quiet()
	{
		if (voice != null) voice.stop();
		if (subtitle != null) subtitle.visible = box.visible = false;
	}
}
