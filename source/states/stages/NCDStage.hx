package states.stages;

import objects.Character;
import objects.HealthIcon;
import objects.Note;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import psychlua.LuaUtils;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.SonicSplashes;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * found-you (Vs Sonic.exe, carpeta NORMALCD), escenario "ncd": Normal CD (rival) contra Metal Sonic (jugador),
 * con Amy (GF) cantando las notas "GF Sing". Hereda de SonicStage la camara por puntos, el HUD, las letras, los
 * splashes y la pausa. Aqui va el port de lo que el mod tenia en scripts:
 *  - stages/ncd.lua: el cuarto (bg, la puerta que aporrean, la tele, dos siluetas que flotan tras el sofa,
 *    sombras bajo los personajes y el brillo aditivo de delante), las flechas que empiezan fuera de la pantalla,
 *    el evento "animation" (intro: la puerta; end: Metal y Normal se van y desaparecen) y "foundYouEvents"
 *    (fadeBG, showNotes, fadeHUD, fadeGame, fadeHealth y activateVignette, la vineta que late con el pulso).
 *    Sus BlackGraphicBehind/BlackGraphicGame eran de scripts/Graphics.lua (global del mod).
 *  - stages/ncd.hx: el robot detras de Amy (bota cada 2 pulsos) y, desde el "end", sin reiniciar con R y con
 *    "ghost tapping" forzado (se devuelve al salir).
 *  - data/found-you/shaders.lua: seis sombreadores en la camara del juego y en la del HUD (aberracion, blanco
 *    y negro, brillo, ondas, color y pixelado) y sus eventos bloomFlash, chromFlash, bwFlash, waveFlash,
 *    hueFlash, contrastFlash, brightnessFlash, saturationFlash y pixelFlash.
 *  - amyIcon.lua: el icono de Amy junto al de Metal desde el pulso 648.
 *  - fakeCountdown.lua: 1 s en negro antes de empezar (cada vez). Sin cuenta atras (tipo "card" de
 *    scripts/StartScreen.lua) y, en el pulso 40, el rotulo "card" (barra y texto pixelados) durante 8 pulsos.
 *  - custom_events/ScreenBorders.lua: barras de cine en una camara propia entre la del juego y la del HUD (en el
 *    mod iban en su camVideo).
 *  - Notas "BF Sing" (en una seccion de GF canta Metal) y "BF and GF Sing" (cantan los dos), que el mod tenia
 *    compiladas.
 *  - customHealthBar.lua: la barra con el marco de las canciones que no estan en su lista (hud_general), escondida hasta
 *    "fadeHealth"; noteSplashGlobal.lua: los splashes de sangre (los de por defecto del mod).
 *  - data/found-you/gameOver.hx: NCDGameOver.
 * De la casa (W5, 23/12/2026): aqui no se cura. Se empieza con la vida llena, cada fallo quita un 5 % (tambien el de una larga entera) y
 * solo dos veces, en 3:36 y 4:40, vuelve un 25 %. `noHealing`: la carta naranja deja los fallos en la mitad.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class NCDStage extends SonicStage
{
	static inline final NOTE_BF_ONLY:String = 'BF Sing';
	static inline final NOTE_BF_AND_GF:String = 'BF and GF Sing';
	/** ScreenBorders.lua: alto de cada barra de cine (y 50 px mas que quedan fuera de la pantalla). */
	static inline final BARS_HEIGHT:Float = 100;
	/** amyIcon.lua: el icono de Amy aparece en este pulso. */
	static inline final AMY_ICON_BEAT:Int = 648;
	/**
	 * El evento "cameracenter true" del mod no lleva la camara al punto medio de cameraSettings.json (900, 760 a 1,2): abre
	 * mucho el plano. La regla esta compilada en el exe (NCDStage.onBeatHit, desde el pulso 40: el chart no pone ahi ningun
	 * zoom) y se comprobo en un video del mod (28/12/2026), igual en 1:53, 4:24 y 5:50. Los "Tweening Camera" de 1:57 parten
	 * de aqui: con el punto de cameraSettings la camara acababa mirando al suelo (lo vio el usuario). El arranque
	 * ("MiddleCamera") si usa el de cameraSettings.
	 */
	static inline final WIDE_X:Float = 950;
	static inline final WIDE_Y:Float = 570;
	static inline final WIDE_ZOOM:Float = 0.75;
	/** StartScreen.lua (NORMALCD): el rotulo entra en el pulso 40 y se va 8 pulsos despues; pixel art a x3. */
	static inline final CARD_BEAT:Int = 40;
	static inline final CARD_BEATS:Int = 8;
	static inline final CARD_PIXEL:Float = 3;
	/**
	 * Esquina del recuadro del timeline principal de los atlas del escenario (AnimateBounds de
	 * tools/ports/sonic_exe.py): flixel-animate (el del mod) dibuja la animacion desde ahi y nuestro flxanimate
	 * desde el (0, 0) del simbolo. Se suma al offset por la escala, como la estatua de chaos (FleetwayStage).
	 */
	static final TV_CORNER:Array<Float> = [252.0, -2.0];
	static final ROBOT_CORNER:Array<Float> = [-0.1, 0.0];
	/** La puerta ("doorbangin", 24 fps, desde su fotograma 5): sigue a la cancion, no al reloj (ver updatePost). */
	static inline final DOOR_FPS:Float = 24;
	static inline final DOOR_FIRST_FRAME:Int = 5;

	/** Los descansos: segundos de la cancion en que vuelve parte de la vida (0,5 = 25 % de la barra). */
	static final RESTS:Array<Float> = [216, 280];
	static inline final REST_HEAL:Float = 0.5;
	static inline final MISS_COST:Float = 0.1;
	var rests:Int;
	var restText:FlxText;

	// ---- escenario (ncd.lua y ncd.hx)
	var door:FlxSprite;
	/** ms de cancion del "animation intro" (la puerta), o -1 cuando ya acabo. */
	var doorStart:Float = -1;
	var tv:FlxAnimate;
	var silhouettes:Array<FlxSprite>; // char1 y char2, flotan detras de bg2
	var silhouetteTime:Float;
	var bfShadow:FlxSprite;
	var dadShadow:FlxSprite;
	var robot:FlxAnimate;
	var glow:FlxSprite;
	/** Graphics.lua: negro detras de Normal y Metal (y delante o detras de Amy) y negro delante de todo. */
	var blackBehind:FlxSprite;
	var blackGame:FlxSprite;
	var outroChars:Array<Character>;
	var oldGhostTapping:Bool;
	var forcedGhostTapping:Bool;

	// ---- HUD
	var amyIcon:HealthIcon;
	var amyIconShown:Bool;
	var strumHomes:Array<FlxPoint>;
	var vignette:FlxSprite;
	var vignetteMode:String;
	var cardBar:FlxSprite;
	var cardText:FlxSprite;
	var cardShown:Bool;
	var camBars:FlxCamera;
	var topBar:FlxSprite;
	var bottomBar:FlxSprite;

	// ---- sombreadores (shaders.lua)
	var shadersOn:Bool;
	var chrom:ErrorHandledRuntimeShader;
	var bw:ErrorHandledRuntimeShader;
	var shine:ErrorHandledRuntimeShader;
	var wave:ErrorHandledRuntimeShader;
	var color:ErrorHandledRuntimeShader;
	var pixel:ErrorHandledRuntimeShader;
	var gameFilters:Map<ErrorHandledRuntimeShader, ShaderFilter>;
	var hudFilters:Map<ErrorHandledRuntimeShader, ShaderFilter>;
	/** Valor actual de cada efecto (lo que el script guardaba en x, angle o scale de un sprite vacio). */
	var shaderValues:Map<String, Float>;
	var shaderTweens:Map<String, FlxTween>;
	var activeMask:Int;
	var waveTime:Float;

	override function create()
	{
		super.create();
		hudFrame = 'sonic_exe/hud/hud_general'; // customHealthBar.lua: el de las canciones que no estan en su lista
		hudFrameOffset.set(-190, -65);
		splashStyle = SonicSplashes.blood();
		GameOverSubstate.custom = new NCDGameOver();
		// cameraSettings.json trae "MiddleCamera": la camara empieza en el punto medio (el chart la suelta en el
		// pulso 40 con "cameracenter false")
		cameraCenter = true;
		// tipo "card" de StartScreen.lua: nunca hay cuenta atras; su rotulo sale en el pulso 40
		play.skipCountdown = true;
		play.songCard = false;
		setStartCallback(fakeCountdown);

		silhouetteTime = 0;
		outroChars = [];
		forcedGhostTapping = false;
		oldGhostTapping = ClientPrefs.data.ghostTapping;
		amyIconShown = false;
		strumHomes = [];
		vignetteMode = '';
		cardShown = false;
		shadersOn = ClientPrefs.data.shaders;
		gameFilters = new Map();
		hudFilters = new Map();
		shaderValues = [
			'chrom' => 0.1, 'bw' => 0, 'shine' => 0, 'wave' => 0,
			'hue' => 1, 'contrast' => 10, 'saturation' => 0, 'brightness' => -15, 'pixel' => 0.1
		];
		shaderTweens = new Map();
		activeMask = -1;
		waveTime = 0;

		buildCameras();
		buildBackground();
	}

	// ------------------------------------------------------------------ escenario
	function sprite(image:String, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('found-you/stage/' + image));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function atlasProp(folder:String, x:Float, y:Float, anim:String, symbol:String, looped:Bool, scale:Float, corner:Array<Float>):FlxAnimate
	{
		var spr:FlxAnimate = new FlxAnimate(x, y);
		Paths.loadAnimateAtlas(spr, 'found-you/stage/' + folder);
		spr.anim.addBySymbol(anim, symbol + '\\', 24, looped); // "\" = ese simbolo exacto
		spr.anim.play(anim, true);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		spr.offset.add(corner[0] * scale, corner[1] * scale);
		return spr;
	}

	/**
	 * El fondo de ncd.lua, detras de los personajes. Orden final del mod: bg, las dos siluetas (detras de bg2),
	 * bg2, la puerta y la tele; luego (createPost) sombras, robot, Amy, negro de detras, Normal y Metal.
	 */
	function buildBackground()
	{
		var bg:FlxSprite = sprite('bg', -270, -230);
		silhouettes = [sprite('char1', 610, 380), sprite('char2', 780, 380)];
		var bg2:FlxSprite = sprite('bg2', 535, 230);

		door = new FlxSprite(-110, -525);
		door.frames = Paths.getSparrowAtlas('found-you/stage/doorbangin');
		door.animation.addByPrefix('doorbangin', 'doorbangin', 24, false);
		door.animation.play('doorbangin', true);
		door.antialiasing = ClientPrefs.data.antialiasing;

		// "pc": la tele (atlas characters/tv del mod) en bucle, a x1.6
		tv = atlasProp('tv', 1350, 350, 'idle', 'Símbolo 12', true, 1.6, TV_CORNER);

		for (spr in [bg, silhouettes[0], silhouettes[1], bg2, door]) add(spr);
		add(tv);
	}

	override function createPost()
	{
		super.createPost();

		// sombras (ncd.lua) y robot (ncd.hx, capa "behindgf"), justo detras de Amy
		bfShadow = sprite('shadow', boyfriend.x + 370, boyfriend.y + 500);
		bfShadow.alpha = 0.7;
		dadShadow = sprite('shadow2', dad.x + 460, dad.y + 468);
		dadShadow.alpha = 0;
		robot = atlasProp('robot', 1030, 420, 'robot', 'robot', false, 0.55, ROBOT_CORNER);
		for (obj in [bfShadow, dadShadow]) insert(members.indexOf(gfGroup), obj);
		insert(members.indexOf(gfGroup), robot);

		// Graphics.lua: el negro de "fadeBG" empieza entre Amy y Normal; el de "fadeGame", delante de todo
		blackBehind = blackScreen();
		insert(members.indexOf(dadGroup), blackBehind);
		blackGame = blackScreen();
		add(blackGame);
		glow = sprite('glow', 50, 0);
		glow.blend = ADD;
		glow.alpha = 0.75;
		add(glow);

		noHeal();
		dad.alpha = 0; // aparece con su intro ("Set Property dad.alpha" a los 7,8 s)

		// para que ningun "BF Sing" / "BF and GF Sing" lo cante Amy sola (en una seccion de GF lo serian)
		for (note in unspawnNotes)
			if (note.noteType == NOTE_BF_ONLY || note.noteType == NOTE_BF_AND_GF) note.gfNote = false;

		buildHUD();
		buildCard();
		buildShaders();
		new FlxTimer().start(0.1, function(_) camGame.snapToTarget()); // snapDelay de StartScreen.lua
	}

	function noHeal()
	{
		rests = 0;
		play.noHealing = true;
		healthDamage = 0; // el rival del mod quita vida con cada nota: sin cura, se acababa al 1 % jugando perfecto
		play.health = 2;
		for (note in unspawnNotes)
		{
			note.hitHealth = 0;
			note.missHealth = MISS_COST;
		}
		restText = new FlxText(0, 0, 0, '+25%', 40);
		restText.setFormat(Paths.font('vcr.ttf'), 40, 0xFF7CFF8A, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		restText.borderSize = 3;
		restText.cameras = [camHUD];
		restText.alpha = 0;
		add(restText);
	}

	function updateRests()
	{
		if (rests >= RESTS.length || Conductor.songPosition < RESTS[rests] * 1000 || play.isDead) return;
		// si se empieza mas tarde, los pasados no cuentan
		if (Conductor.songPosition < RESTS[rests] * 1000 + 2000)
		{
			play.health = Math.min(2, play.health + REST_HEAL);
			FlxG.sound.play(Paths.sound('touhou/extend'), 0.6);
			restText.screenCenter(X);
			restText.y = play.healthBar.y - 60;
			restText.alpha = 1;
			FlxTween.tween(restText, {alpha: 0, y: restText.y - 30}, 1.4, {ease: FlxEase.quadIn});
		}
		rests++;
	}

	/** Un negro del tamano de 5 pantallas centrado en el mundo (makeGraphic + scaleObject 5 + screenCenter). */
	function blackScreen():FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		spr.scale.set(FlxG.width * 5, FlxG.height * 5);
		spr.updateHitbox();
		spr.screenCenter();
		spr.alpha = 0;
		return spr;
	}

	// ------------------------------------------------------------------ camaras, HUD y rotulo
	/** ScreenBorders.lua: las barras de cine van en una camara entre la del juego y la del HUD. */
	function buildCameras()
	{
		camBars = new FlxCamera();
		camBars.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.remove(camHUD, false);
		FlxG.cameras.remove(camOther, false);
		FlxG.cameras.add(camBars, false);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camOther, false);

		topBar = new FlxSprite(-50, -(BARS_HEIGHT + 50)).makeGraphic(FlxG.width + 100, Std.int(BARS_HEIGHT + 50), FlxColor.BLACK);
		bottomBar = new FlxSprite(-50, FlxG.height).makeGraphic(FlxG.width + 100, Std.int(BARS_HEIGHT + 50), FlxColor.BLACK);
		for (bar in [topBar, bottomBar])
		{
			bar.cameras = [camBars];
			add(bar);
		}
	}

	function buildHUD()
	{
		if (hud == null) return;
		// ncd.lua: la barra de vida, los iconos y la puntuacion no se ven hasta "fadeHealth"
		for (part in hud.healthParts()) part.alpha = 0;

		// amyIcon.lua: tercer icono pegado al de Metal (frame, escala y sitio los suyos), invisible hasta el pulso 648
		amyIcon = new HealthIcon(gf != null ? gf.healthIcon : 'found-you-amy', true);
		amyIcon.cameras = [camHUD];
		amyIcon.alpha = 0;
		amyIcon.visible = !Curses.hudHidden();
		insert(members.indexOf(hud.iconBF) + 1, amyIcon);
		syncAmyIcon();
	}

	function syncAmyIcon()
	{
		if (amyIcon == null || hud == null) return;
		var bf:HealthIcon = hud.iconBF;
		if (amyIcon.animation.curAnim != null && bf.animation.curAnim != null)
			amyIcon.animation.curAnim.curFrame = bf.animation.curAnim.curFrame;
		amyIcon.setPosition(bf.x + 50, bf.y + 5);
		amyIcon.scale.set(bf.scale.x, bf.scale.y);
	}

	/** Rotulo "card" de StartScreen.lua: barra vertical que baja y el texto que entra por la derecha (camOther). */
	function buildCard()
	{
		cardBar = new FlxSprite().loadGraphic(Paths.image('found-you/StartScreen/cardBar'));
		cardText = new FlxSprite().loadGraphic(Paths.image('found-you/StartScreen/cardText'));
		for (spr in [cardBar, cardText])
		{
			spr.scale.set(CARD_PIXEL, CARD_PIXEL);
			spr.updateHitbox();
			spr.antialiasing = false;
			spr.cameras = [camOther];
			add(spr);
		}
		cardBar.screenCenter(X);
		cardBar.y = -cardBar.height;
		cardText.setPosition(FlxG.width, 72 * CARD_PIXEL);
	}

	function showCard()
	{
		cardShown = true;
		FlxTween.tween(cardBar, {y: 0}, 0.4 / play.playbackRate);
		FlxTween.tween(cardText, {x: cardBar.x + 8 * CARD_PIXEL}, 0.5 / play.playbackRate);
		new FlxTimer().start(Conductor.crochet / (1000 / CARD_BEATS) / play.playbackRate, function(_)
		{
			FlxTween.cancelTweensOf(cardBar);
			FlxTween.cancelTweensOf(cardText);
			FlxTween.tween(cardBar, {y: -cardBar.height}, 0.2 / play.playbackRate);
			FlxTween.tween(cardText, {x: FlxG.width}, 0.3 / play.playbackRate);
		});
	}

	// ------------------------------------------------------------------ inicio (fakeCountdown.lua)
	/** 1 s con la pantalla en negro (destello negro de 2 s en el HUD) y la cancion empieza con las flechas fuera. */
	function fakeCountdown()
	{
		camHUD.flash(FlxColor.BLACK, 2 / play.playbackRate, null, true);
		new FlxTimer().start(1, function(_)
		{
			startCountdown();
			hideStrums();
		});
	}

	/** Las flechas esperan fuera de la pantalla (las del rival a la izquierda, las tuyas a la derecha) hasta "showNotes". */
	function hideStrums()
	{
		var y:Float = ClientPrefs.data.downScroll ? 670 : -50;
		for (strum in play.strumLineNotes.members)
		{
			strumHomes.push(FlxPoint.get(strum.x, strum.y));
			strum.setPosition(play.playerStrums.members.contains(strum) ? 1420 : -120, y);
		}
	}

	function showStrums(group:FlxTypedGroup<objects.StrumNote>)
	{
		for (strum in group.members)
		{
			var index:Int = play.strumLineNotes.members.indexOf(strum);
			if (strum == null || index < 0 || index >= strumHomes.length) continue;
			FlxTween.cancelTweensOf(strum, ['x', 'y']);
			FlxTween.tween(strum, {x: strumHomes[index].x, y: strumHomes[index].y}, 1 / play.playbackRate, {ease: FlxEase.circOut});
		}
	}

	// ------------------------------------------------------------------ sombreadores (shaders.lua)
	function buildShaders()
	{
		if (!shadersOn) return;
		chrom = play.createRuntimeShader('found-you-chromabber');
		bw = play.createRuntimeShader('found-you-blackwhite');
		shine = play.createRuntimeShader('found-you-brightness');
		shine.setFloat('saturation', 1);
		wave = play.createRuntimeShader('found-you-wavyDistortion');
		wave.setFloat('iTime', 0);
		color = play.createRuntimeShader('found-you-DropShadowShader');
		pixel = play.createRuntimeShader('found-you-pixelsplash');
		for (key in [for (k in shaderValues.keys()) k]) applyShaderValue(key, shaderValues[key]);

		if (ClientPrefs.data.lowQuality) return; // como el mod: con calidad baja se crean pero no se ponen
		for (shader in [chrom, bw, shine, wave, color, pixel])
		{
			gameFilters.set(shader, new ShaderFilter(shader));
			hudFilters.set(shader, new ShaderFilter(shader));
		}
		syncFilters();
	}

	function applyShaderValue(key:String, value:Float)
	{
		shaderValues[key] = value;
		if (!shadersOn) return;
		switch (key)
		{
			case 'chrom': chrom.setFloat('amount', value);
			case 'bw': bw.setFloat('grayness', value);
			case 'shine':
				shine.setFloat('brightness', value * 2);
				shine.setFloat('contrast', 1 + value * 4);
			case 'wave': wave.setFloat('amount', value);
			case 'hue' | 'contrast' | 'saturation' | 'brightness': color.setFloat(key, value);
			case 'pixel': pixel.setFloat('pixelsize', value);
		}
		syncFilters();
	}

	/**
	 * addPrunedFilter del mod: aberracion, blanco y negro, brillo y ondas solo van en las camaras mientras no
	 * estan en su valor neutro (la aberracion empieza en 0.1, asi que va siempre); color y pixelado van siempre.
	 * Solo se rehace la lista cuando cambia que filtros van.
	 */
	function syncFilters()
	{
		if (!gameFilters.exists(color)) return;
		var pruned:Array<ErrorHandledRuntimeShader> = [chrom, bw, shine, wave];
		var keys:Array<String> = ['chrom', 'bw', 'shine', 'wave'];
		var mask:Int = 0;
		for (i in 0...keys.length)
			if (shaderValues[keys[i]] != 0) mask |= 1 << i;
		if (mask == activeMask) return;
		activeMask = mask;

		var gameList:Array<BitmapFilter> = [];
		var hudList:Array<BitmapFilter> = [];
		for (i in 0...pruned.length)
		{
			if ((mask & (1 << i)) == 0) continue;
			gameList.push(gameFilters[pruned[i]]);
			hudList.push(hudFilters[pruned[i]]);
		}
		for (shader in [color, pixel])
		{
			gameList.push(gameFilters[shader]);
			hudList.push(hudFilters[shader]);
		}
		camGame.filters = gameList;
		camHUD.filters = hudList;
	}

	/** Eventos "xFlash": v1 = "desde, hasta", v2 = "segundos[, ease]". */
	function shaderFlash(key:String, value1:String, value2:String)
	{
		if (!shadersOn) return;
		var values:Array<String> = value1.split(',');
		var opts:Array<String> = value2.split(',');
		var from:Float = Std.parseFloat(values[0]);
		var to:Float = values.length > 1 ? Std.parseFloat(values[1]) : Math.NaN;
		var time:Float = Std.parseFloat(opts[0]);
		if (Math.isNaN(from) || Math.isNaN(to) || Math.isNaN(time)) return;

		if (shaderTweens.exists(key)) shaderTweens[key].cancel();
		applyShaderValue(key, from);
		shaderTweens[key] = FlxTween.num(from, to, time / play.playbackRate,
			{ease: LuaUtils.getTweenEaseByString(opts.length > 1 ? opts[1] : '')}, function(v:Float) applyShaderValue(key, v));
	}

	// ------------------------------------------------------------------ bucle
	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		updateRests();

		// la puerta va al compas de la cancion: al empezar el juego da un tiron y, por reloj, la animacion se quedaba
		// ~0,35 s atras; el zoom de los 8,4 s (que en el mod coincide con el golpe de la puerta) caia en el suelo vacio
		var doorAnim = door.animation.curAnim;
		if (doorStart >= 0 && doorAnim != null && doorAnim.name == 'doorbangin')
		{
			var frame:Int = DOOR_FIRST_FRAME + Math.floor((Conductor.songPosition - doorStart) / 1000 * DOOR_FPS);
			if (frame >= doorAnim.numFrames - 1)
			{
				doorAnim.curFrame = doorAnim.numFrames - 1;
				doorStart = -1;
			}
			else if (frame > doorAnim.curFrame) doorAnim.curFrame = frame;
		}

		// ncd.lua: las siluetas flotan
		silhouetteTime += elapsed * play.playbackRate;
		for (i => spr in silhouettes) spr.y = 320 + Math.sin(silhouetteTime + i + 1) * 8;

		// Metal y Normal desaparecen al acabar su "outro" (Character ya ha vuelto a su idle en este fotograma)
		for (char in outroChars.copy())
		{
			if (char.getAnimationName() == 'outro') continue;
			char.visible = false;
			outroChars.remove(char);
		}

		syncAmyIcon();
		if (!amyIconShown && amyIcon != null && curBeat >= AMY_ICON_BEAT)
		{
			amyIconShown = true;
			FlxTween.tween(amyIcon, {alpha: 1}, 0.4 / play.playbackRate);
		}

		if (wave != null)
		{
			waveTime += elapsed;
			wave.setFloat('iTime', waveTime);
		}
	}

	override function beatHit()
	{
		super.beatHit();
		if (curBeat % 2 == 0) robot.anim.play('robot', true);
		if (!cardShown && curBeat >= CARD_BEAT && curBeat < CARD_BEAT + CARD_BEATS) showCard();

		// el segundo onBeatHit de ncd.lua (el primero, que mostraba el HUD en el pulso 36, no llegaba a usarse)
		if (vignette == null) return;
		var bump:Float = switch (vignetteMode)
		{
			case 'beatHighBump': 0.8;
			case 'beatLowBump': 0.4;
			default: -1;
		}
		if (bump < 0) return;
		FlxTween.cancelTweensOf(vignette);
		vignette.alpha = bump;
		FlxTween.tween(vignette, {alpha: 0}, 0.4 / play.playbackRate);
	}

	// ------------------------------------------------------------------ notas "BF Sing" y "BF and GF Sing"
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (note.noteType == NOTE_BF_AND_GF && gf != null && !note.noAnimation && !note.hitCausesMiss) singToo(gf, note);
	}

	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		if (note.noteType == NOTE_BF_AND_GF) missToo(gf, note);
		else if (note.noteType == NOTE_BF_ONLY) missToo(boyfriend, note); // en una seccion de GF, PlayState solo hace fallar a Amy
	}

	/** Lo que PlayState.goodNoteHit hace con quien canta la nota, para el segundo cantante. */
	function singToo(char:Character, note:Note)
	{
		var anim:String = play.singAnimations[Std.int(Math.abs(Math.min(play.singAnimations.length - 1, note.noteData)))] + note.animSuffix;
		if (note.isSustainNote)
		{
			var holdAnim:String = anim + '-hold';
			if (char.animation.exists(holdAnim)) anim = holdAnim;
			if (char.getAnimationName() == holdAnim || char.getAnimationName() == holdAnim + '-loop')
			{
				char.holdTimer = 0;
				return;
			}
		}
		char.playAnim(anim, true);
		char.holdTimer = 0;
	}

	function missToo(char:Character, note:Note)
	{
		if (char == null || note.noMissAnimation || !char.hasMissAnimations) return;
		var dir:Int = Std.int(Math.abs(Math.min(play.singAnimations.length - 1, note.noteData)));
		char.playAnim(play.singAnimations[dir] + 'miss' + note.animSuffix, true);
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName == 'cameracenter' && value1.trim() == 'true')
		{
			middleCam.set(WIDE_X, WIDE_Y);
			middleZoom = WIDE_ZOOM;
		}
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		switch (eventName)
		{
			case 'foundYouEvents':
				var args:Array<String> = [for (part in value2.split(',')) part.trim()];
				foundYouEvent(value1.trim(), args);

			case 'ScreenBorders':
				var time:Float = value2.trim().length > 0 ? Std.parseFloat(value2) : 1;
				if (Math.isNaN(time)) time = 1;
				var on:Bool = Std.parseInt(value1.trim()) == 1;
				FlxTween.cancelTweensOf(topBar);
				FlxTween.cancelTweensOf(bottomBar);
				FlxTween.tween(topBar, {y: on ? -50 : -(BARS_HEIGHT + 50)}, time / play.playbackRate, {ease: FlxEase.cubeOut});
				FlxTween.tween(bottomBar, {y: on ? FlxG.height - BARS_HEIGHT : FlxG.height}, time / play.playbackRate, {ease: FlxEase.cubeOut});

			case 'animation':
				switch (value1.trim())
				{
					case 'intro':
						door.animation.play('doorbangin', true, false, DOOR_FIRST_FRAME);
						doorStart = strumTime;
					case 'end':
						for (char in [boyfriend, dad])
						{
							if (char == null || !char.hasAnimation('outro')) continue;
							char.playAnim('outro', true);
							char.specialAnim = true;
							outroChars.push(char);
						}
						// ncd.hx: ya no se puede reiniciar con R y no se falla por pulsar teclas sueltas
						play.canReset = false;
						forcedGhostTapping = true;
						ClientPrefs.data.ghostTapping = true;
				}

			case 'Play Animation':
				FlxTween.cancelTweensOf(dadShadow);
				FlxTween.tween(dadShadow, {alpha: 0.7}, 4 / play.playbackRate);

			case 'bloomFlash': shaderFlash('shine', value1, value2);
			case 'chromFlash': shaderFlash('chrom', value1, value2);
			case 'bwFlash': shaderFlash('bw', value1, value2);
			case 'waveFlash': shaderFlash('wave', value1, value2);
			case 'hueFlash': shaderFlash('hue', value1, value2);
			case 'contrastFlash': shaderFlash('contrast', value1, value2);
			case 'brightnessFlash': shaderFlash('brightness', value1, value2);
			case 'saturationFlash': shaderFlash('saturation', value1, value2);
			case 'pixelFlash': shaderFlash('pixel', value1, value2);
		}
	}

	function foundYouEvent(action:String, args:Array<String>)
	{
		inline function arg(i:Int):String return i < args.length ? args[i] : '';
		inline function num(i:Int, fallback:Float):Float
		{
			var value:Float = Std.parseFloat(arg(i));
			return Math.isNaN(value) ? fallback : value;
		}
		var rate:Float = play.playbackRate;
		switch (action)
		{
			case 'fadeBG':
				// el negro de detras y, a la vez, el brillo (0.4 menos que el negro; con el negro a 0, 0.75)
				var alpha:Float = num(0, 0);
				var time:Float = num(1, 0) / rate;
				FlxTween.cancelTweensOf(blackBehind);
				FlxTween.cancelTweensOf(glow);
				FlxTween.tween(blackBehind, {alpha: alpha}, time);
				FlxTween.tween(glow, {alpha: arg(0) != '0' ? alpha - 0.4 : 0.75}, time);
				// con "true", el negro pasa detras de Amy (ya no la tapa); sin el, delante de ella. El sitio de Amy se mira antes de quitar el
				// negro, como setObjectOrder: la segunda vez (237,3 s) queda por eso delante, y ella se oscurece mientras se va
				var amy:Int = members.indexOf(gfGroup);
				remove(blackBehind, true);
				insert(arg(2).length > 0 ? amy : members.indexOf(dadGroup), blackBehind);

			case 'showNotes':
				switch (arg(0))
				{
					case 'cd': showStrums(play.opponentStrums);
					case 'us': showStrums(play.playerStrums);
				}

			case 'fadeHUD':
				FlxTween.cancelTweensOf(camHUD, ['alpha']);
				FlxTween.tween(camHUD, {alpha: num(0, 1)}, num(1, 0) / rate);

			case 'fadeGame':
				FlxTween.cancelTweensOf(glow);
				FlxTween.tween(blackGame, {alpha: 1}, 5 / rate);
				FlxTween.tween(glow, {alpha: 0}, 5 / rate);

			case 'fadeHealth':
				if (hud == null) return;
				for (part in hud.healthParts())
				{
					FlxTween.cancelTweensOf(part, ['alpha']);
					FlxTween.tween(part, {alpha: num(0, 1)}, num(1, 0) / rate);
				}

			case 'activateVignette':
				if (arg(0) == 'true')
				{
					if (vignette == null)
					{
						vignette = new FlxSprite().loadGraphic(Paths.image('found-you/VG'));
						vignette.antialiasing = ClientPrefs.data.antialiasing;
						vignette.screenCenter();
						vignette.cameras = [camOther];
						add(vignette);
					}
					vignetteMode = arg(1);
					if (arg(2).length > 0) vignette.color = CoolUtil.colorFromString(arg(2));
				}
				else
				{
					vignetteMode = '';
					if (vignette == null) return;
					FlxTween.cancelTweensOf(vignette);
					FlxTween.tween(vignette, {alpha: 0}, 0.5 / rate);
				}
		}
	}

	// ------------------------------------------------------------------ fin
	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		// el game over se dibuja en la camara del juego: fuera los filtros (tambien los del HUD, que ya no se ve)
		if (Std.isOfType(SubState, GameOverSubstate))
		{
			gameFilters.clear();
			hudFilters.clear();
			camGame.filters = null;
			camHUD.filters = null;
		}
	}

	override function destroy()
	{
		if (forcedGhostTapping) ClientPrefs.data.ghostTapping = oldGhostTapping; // onDestroy de ncd.hx
		if (strumHomes != null) for (point in strumHomes) point.put();
		super.destroy();
	}
}

/**
 * Game over de found-you (data/found-you/gameOver.hx del mod): sin BF (el muerto va escondido, solo marca cuando
 * empieza el bucle), camara quieta a 0.7. Normal se rie (normal-cd, 14 fps) y al acabar hay un destello blanco y
 * se queda el fondo blanco con su bucle y el boton de reintentar. Al empezar el bucle del BF muerto, Normal dice
 * una de sus 7 frases (en ingles, con subtitulo) mientras la musica baja a la mitad; al acabar la frase vuelve a
 * subir. Reintentar: destello blanco y el boton "confirm".
 * Cambios: en el mod la frase se cargaba en bucle (como la de chaos: aqui suena una vez) y sonaba una segunda
 * copia de la musica (deadMusic) con la del juego muda: aqui suena solo la del juego, que es la misma.
 */
@:access(substates.GameOverSubstate)
class NCDGameOver extends GameOverCustom
{
	static inline final ZOOM:Float = 0.7;
	/** language/en-US.json del mod (found_you_death_1..7), igual que la tabla de gameOver.hx. */
	static final LINES:Array<String> = [
		"That's right everybody! It's your favorite boy!",
		"Wooh! Nice place you got here, Metal! Shame I'm gonna fuck it all up!",
		"C'mon, Metal. Let me in into your House. Oh? I can't? Well... Too bad!",
		"You can't hide from me, Metal!",
		"I am breaking in entering in your house!",
		"Knock, knock, guess who~?",
		"Get the FUCK out or I'm going to shoot Amy in the FUCKING face! I swear to god! I'll do *Laughs* it you bitch! *Laughs harder* GET OUT!"
	];

	var whiteBG:FlxSprite;
	var laugh:FlxSprite;
	var loop:FlxSprite;
	var retry:FlxSprite;
	var subtitleCam:FlxCamera;
	var subtitle:FlxText;
	var subtitleBG:FlxSprite;
	var voice:FlxSound;
	var laughDone:Bool = false;
	var started:Bool = false;

	override function create()
	{
		sub.boyfriend.visible = false;
		FlxG.camera.target = null;
		FlxG.camera.scroll.set();
		FlxG.camera.targetOffset.set();
		FlxG.camera.zoom = ZOOM;

		subtitleCam = new FlxCamera();
		subtitleCam.bgColor = FlxColor.TRANSPARENT;
		subtitleCam.alpha = 0;
		FlxG.cameras.add(subtitleCam, false);

		whiteBG = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE);
		whiteBG.scrollFactor.set();
		whiteBG.screenCenter();
		whiteBG.visible = false;
		sub.add(whiteBG);

		loop = sparrow('loop', [{name: 'loop', prefix: 'Símbolo 4', fps: 24, looped: true}]);
		loop.screenCenter();
		loop.y += 250;
		loop.visible = false;

		retry = sparrow('retry', [{name: 'confirm', prefix: 'confirm', fps: 24, looped: false}, {name: 'idle', prefix: 'Símbolo 1', fps: 24, looped: true}]);
		retry.animation.play('idle');
		retry.screenCenter();
		retry.y -= 100; // -350 + 250
		retry.visible = false;

		laugh = sparrow('normal-cd', [{name: 'intro', prefix: 'terapia instancia 1', fps: 14, looped: false}]);
		laugh.scale.set(1.42, 1.42);
		laugh.updateHitbox();
		laugh.screenCenter();
		laugh.y += 80;

		var line:Int = FlxG.random.int(1, LINES.length);
		subtitle = new FlxText(0, Std.int(FlxG.height * 0.8), Std.int(FlxG.width * 0.75), LINES[line - 1]);
		subtitle.setFormat(Paths.font('vcr.ttf'), 25, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		subtitle.borderSize = 2;
		subtitle.cameras = [subtitleCam];
		subtitle.screenCenter(X);
		subtitleBG = new FlxSprite(0, subtitle.y).makeGraphic(Std.int(subtitle.textField.textWidth + 8), Std.int(subtitle.height + 2), FlxColor.BLACK);
		subtitleBG.screenCenter(X);
		subtitleBG.alpha = 0.6;
		subtitleBG.cameras = [subtitleCam];
		sub.add(subtitleBG);
		sub.add(subtitle);

		voice = FlxG.sound.load(Paths.sound('found-you/voicelines/cd$line'));
		voice.onComplete = function()
		{
			if (!sub.isEnding) FlxG.sound.music.fadeIn(1, 0.5, 1);
			hideSubtitle();
		};
	}

	function sparrow(image:String, anims:Array<{name:String, prefix:String, fps:Int, looped:Bool}>):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas('found-you/gameover/' + image);
		for (anim in anims) spr.animation.addByPrefix(anim.name, anim.prefix, anim.fps, anim.looped);
		spr.animation.play(anims[0].name);
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		sub.add(spr);
		return spr;
	}

	override function update(elapsed:Float)
	{
		whiteBG.scale.set(1 / FlxG.camera.zoom, 1 / FlxG.camera.zoom);

		// acaba la risa: destello blanco, fondo blanco, bucle y boton
		if (!laughDone && laugh.animation.finished)
		{
			laughDone = true;
			FlxG.camera.flash(FlxColor.WHITE, 1, null, true);
			loop.visible = retry.visible = whiteBG.visible = true;
			laugh.visible = false;
		}

		// empieza el bucle del BF muerto (y la musica): la frase de Normal
		if (started || sub.isEnding || sub.boyfriend.getAnimationName() != 'deathLoop') return;
		started = true;
		FlxG.sound.music.fadeOut(1, 0.5);
		voice.play();
		subtitleCam.alpha = 1;
	}

	function hideSubtitle()
	{
		subtitle.visible = subtitleBG.visible = false;
	}

	static function muteSounds()
	{
		for (sound in FlxG.sound.list)
			if (sound != null && sound.playing) sound.volume = 0;
	}

	override function confirm()
	{
		voice.stop();
		hideSubtitle();
		muteSounds(); // luego GameOverSubstate para la musica y pone gameOverEnd
		FlxG.camera.flash(FlxColor.WHITE, 1, null, true);
		retry.animation.play('confirm', true);
		retry.y -= 100;
		retry.x += 30;
		laugh.visible = false;
		laughDone = true; // aceptando antes de que acabe la risa, ni segundo destello ni fondo blanco
	}

	override function leave()
	{
		voice.stop();
		hideSubtitle();
		muteSounds();
	}
}
