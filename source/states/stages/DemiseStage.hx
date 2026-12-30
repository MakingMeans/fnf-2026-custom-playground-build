package states.stages;

import flixel.addons.display.FlxBackdrop;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.util.FlxAxes;
import objects.Character;
import objects.VideoSprite;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import shaders.VCRBorderShader;
import shaders.VCRMario85Shader;
import states.stages.MarioStage.MarioGameOver;
import states.stages.objects.BackgroundImageLoader;
import states.stages.objects.LazyCharacters;
import substates.GameOverSubstate;

/**
 * Demise (Mario's Madness V2), escenario "demiseport". Port de su PlayState.hx y de los scripts de sus personajes:
 *  - BF huye corriendo hacia la izquierda y MX le persigue: fondos que se repiten en horizontal (FlxBackdrop) y se
 *    mueven a distinta velocidad, y objetos que pasan por delante al azar (startFore).
 *  - BF y MX van en tres piezas del mismo atlas: el cuerpo (el personaje), las piernas y el brazo derecho, que corren sin
 *    parar. Quietos, el cuerpo toma el fotograma de las piernas; cantando, se mece con ellas (bf_demise.lua y
 *    mx_demise.lua del mod).
 *  - Disparador 1: barrido negro y al subterraneo (personajes *-ug, techo y suelo de roca); 2: vuelta arriba. 3 y 4: fondo
 *    rojo con los dos en negro y la camara alejandose. 5 a 8: la cinematica (MX atrapa a BF), con subtitulos.
 *  - Barra de tiempo trucada: marca 20 s menos hasta que, al final de la cinematica, tiembla y los recupera.
 *  - HUD al reves (flipchar del mod): flechas del jugador a la izquierda e iconos colocados como en el mod.
 *  - Efecto de televisor (VCRMario85 + VCRBorder) en las camaras del juego, del HUD y de encima.
 *  - Memoria: el subterraneo, sus personajes (LazyCharacters) y la cinematica se cargan antes en otro hilo, de imagen en
 *    imagen, y se sueltan al acabar. Sin cuenta atras.
 *  - Video de entrada (demise_cutscene del mod, 16/12/2026): solo la primera vez (no al reintentar), encima de todo
 *    mientras la cancion empieza debajo; se salta manteniendo Esquivar.
 */
@:access(states.PlayState)
class DemiseStage extends MarioStage
{
	static inline var IMAGES:String = 'demise/';
	/**
	 * Cuanto antes del cambio se empiezan a cargar el subterraneo (de imagen en imagen) y sus personajes: 62 s antes es
	 * el segundo 64, justo antes del unico hueco largo sin notas del jugador (65,7 a 75,8 s, la risa de MX), donde se
	 * suben a la grafica sin tirones. Despues no hay huecos de mas de 3 s hasta la cinematica.
	 */
	static inline var UNDER_LEAD_MS:Float = 62000;
	/** Si una imagen no llega en este tiempo (no se pudo leer), se pasa a la siguiente: ensure() la cargara al usarla. */
	static inline var LOAD_TIMEOUT_MS:Float = 10000;

	static final UNDER_KEYS:Array<String> = ['demise/2/Demise_BG2_Mountains', 'demise/2/Demise_BG2_BGLower',
		'demise/2/Demise_BG2_BG1', 'demise/2/Demise_BG2_BG2', 'demise/2/Demise_BG2_suelo', 'demise/2/Demise_BG2_techo'];
	static final CUT_KEYS:Array<String> = ['demise/cutscene/DemiseBF_Cutscene3', 'demise/cutscene/DemiseBF_Cutscene2',
		'demise/cutscene/DemiseBF_Cutscene1', 'demise/cutscene/DemiseBF_Cutscene4', 'demise/cutscene/MXJump'];

	/** bf_demise.lua: altura del cuerpo cantando segun el fotograma de las piernas (31, 33 ... 45). */
	static final BF_BOB:Array<Float> = [0, 7.35, 14.7, 2.25, 5.05, 9.2, 12.6, 3.15];
	/** mx_demise.lua: [angulo, x, y] del cuerpo cantando segun el fotograma de las piernas (pares; se repite cada 8). */
	static final MX_SWAY:Array<Array<Float>> = [[0, 0, 0], null, [-2.7, -13.4, -72.75], null, [-3.7, -18.05, -94.8], null,
		[-2.2, -10.8, -26.5], null];

	var demColor:FlxSprite;
	var demFlash:Bool;
	var dembg:FlxBackdrop;
	var demLevel:FlxBackdrop;
	var floor:BGSprite;
	var demGround:FlxBackdrop;
	var underLayer:FlxTypedGroup<FlxSprite>;
	var red:FlxSprite;
	var cutLayer:FlxTypedGroup<FlxSprite>;
	var cuts:Array<FlxSprite>;
	var mxJump:FlxSprite;
	var fores:Array<BGSprite>;
	var underFores:Array<BGSprite>;
	var transition:BGSprite;
	var underground:Bool;

	var bfLegs:FlxSprite;
	var bfArm:FlxSprite;
	var mxLegs:FlxSprite;
	var mxArm:FlxSprite;

	var vcr:VCRMario85Shader;
	/** El filtro de tele, que en el mod sigue puesto en el game over (PlayState quita los de la cámara al morir). */
	public var tvFilters:Array<BitmapFilter>;
	var lazyChars:LazyCharacters;
	var loader:BackgroundImageLoader;
	var underTime:Float;
	var cutTime:Float;
	var underRequested:Bool;
	/** Cola de imagenes por cargar: de una en una, para no tener varias decodificadas a la vez en memoria. */
	var queue:Array<String>;
	var loading:String;
	var loadingSince:Float;
	/** La cinematica esta encima: lo decodificado se sube en cuanto llega, haya notas o no. */
	var cutUrgent:Bool;
	/** Recogida de basura en el proximo fotograma (tras soltar el subterraneo). */
	var gcSoon:Bool;
	var keepMsBefore:Float;
	var leadMsBefore:Float;
	/** 0 sin empezar, 1 empezada, 2 a la deriva (fotograma 17), 3 acabada y soltada. */
	var cutState:Int;
	var noteTimes:Array<Float>;
	var noteIndex:Int;

	// "Screen Shake Chain" y la parte de temblor de "Camera Zoom Chain" del mod
	var gameShake:Float;
	var hudShake:Float;
	var totalShake:Int;
	var shakeTime:Bool;

	/** minustime del mod: segundos que la barra de tiempo le quita a la cancion. */
	var minusTime:Float;
	var realLength:Float;

	/** Video de entrada (videos/demise/demise_cutscene.mp4: 16 s, 1280x720, sin sonido; suena la cancion debajo). */
	static inline var INTRO_VIDEO:String = 'demise/demise_cutscene';
	/** Lo que dura el negro debajo del video al arrancar (startVideo del mod: bg.destroy a los 0,32 s). */
	static inline var INTRO_DELAY:Float = 0.32;
	#if VIDEOS_ALLOWED
	var introVideo:VideoSprite;
	#end

	override function create()
	{
		// suelo, MX y la cinematica en atlas de hasta 8192 px: solo en la grafica
		Paths.forceGPUCaching = true;
		super.create();
		// stages/demiseport.json del mod: boyfriend [0, 100, 380, 350, 0.6, 60], opponent [1900, 100, 1220, 0, 0.4, 60]
		setCameraPoints([380, 350, 0.6, 60], [1220, 0, 0.4, 60]);
		songAuthor = 'Kenny L';
		play.skipCountdown = true; // el mod la empezaba en 0, sin cuenta atras
		// el video de entrada: la primera vez (en el mod, "isWarp && !seenCutscene"), no al reintentar ni empezando a mitad
		if (!PlayState.seenCutscene && PlayState.startOnTime <= 0) setStartCallback(startIntro);
		GameOverSubstate.custom = new DemiseGameOver(this);

		demFlash = false;
		underground = false;
		underRequested = false;
		queue = [];
		loading = null;
		loadingSince = 0;
		cutUrgent = false;
		cutState = 0;
		underTime = cutTime = -1;
		gameShake = hudShake = 0.003;
		totalShake = 0;
		shakeTime = false;
		minusTime = -20.1;
		realLength = -1;
		noteIndex = 0;
		cuts = [];
		loader = new BackgroundImageLoader();
		// los personajes de arriba vuelven 53 s despues de bajar: se quedan cargados (soltarlos y volver a cargarlos
		// justo antes de la cinematica subia el pico de memoria)
		keepMsBefore = LazyCharacters.KEEP_MS;
		LazyCharacters.KEEP_MS = 60000;
		leadMsBefore = LazyCharacters.LEAD_MS;
		LazyCharacters.LEAD_MS = UNDER_LEAD_MS; // los del subterraneo, en el mismo hueco que sus fondos
		gcSoon = false;

		demColor = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE);
		demColor.setGraphicSize(Std.int(demColor.width * 10));
		demColor.scrollFactor.set();
		demColor.color = FlxColor.BLACK;
		add(demColor);

		dembg = backdrop('1/Demise_BG_BG2', 0, 0.3, 100, -500);
		demLevel = backdrop('1/Demise_BG_BGCaca', 0, 0.5, 250, -300);
		floor = animatedBack('1/Demise_BG_suelo', 'Floor', 300);
		add(floor);
		demGround = backdrop('1/Demise_BG_BG1', 800, 0.9, 3200, -70);

		underLayer = new FlxTypedGroup<FlxSprite>(); // se llena al bajar al subterraneo
		add(underLayer);

		red = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFFD10000);
		red.setGraphicSize(Std.int(red.width * 10));
		red.alpha = 0;
		add(red);

		cutLayer = new FlxTypedGroup<FlxSprite>(); // la cinematica, al empezar
		add(cutLayer);

		fores = [for (i in 1...5) new BGSprite(IMAGES + '1/Demise_BG_Foreground' + i, i == 3 ? -1800 : -3800, i == 3 ? -1200 : 300, 1.3, 1.3)];
		underFores = [for (i in 1...3) new BGSprite(IMAGES + '2/Demise_BG2_Foreground' + i, -3800, 300, 1.3, 1.3)];

		transition = new BGSprite(IMAGES + '1/transition', -1600, 0);
		transition.cameras = [camEst];
		transition.scale.set(3, 1);
		add(transition);
	}

	function backdrop(image:String, spacing:Float, scroll:Float, speed:Float, y:Float, ?group:FlxTypedGroup<FlxSprite>):FlxBackdrop
	{
		var back:FlxBackdrop = new FlxBackdrop(Paths.image(IMAGES + image), FlxAxes.X, spacing);
		back.scrollFactor.set(scroll, scroll);
		back.velocity.set(speed, 0);
		back.y += y;
		back.antialiasing = ClientPrefs.data.antialiasing;
		if (group != null) group.add(back);
		else add(back);
		return back;
	}

	override function createPost()
	{
		for (spr in fores.concat(underFores)) add(spr); // delante de los personajes

		// piezas de BF y MX, detras de los personajes (addLuaSprite(..., false) de sus scripts)
		bfArm = new FlxSprite();
		bfLegs = new FlxSprite();
		mxArm = new FlxSprite();
		mxLegs = new FlxSprite();
		var at:Int = members.indexOf(play.gfGroup);
		for (spr in [bfArm, bfLegs, mxArm, mxLegs])
		{
			spr.antialiasing = ClientPrefs.data.antialiasing;
			insert(at++, spr);
		}
		setBfParts(play.boyfriend.imageFile, false);
		setMxParts(play.dad.imageFile);

		// flipchar del mod: las flechas del jugador a la izquierda (sin middlescroll) y los iconos mirandose
		if (!ClientPrefs.data.middleScroll)
		{
			for (i in 0...4)
			{
				var mine = play.playerStrums.members[i];
				var theirs = play.opponentStrums.members[i];
				if (mine == null || theirs == null) continue;
				var x:Float = mine.x;
				mine.x = theirs.x;
				theirs.x = x;
			}
		}
		play.iconP1.flipX = true;
		play.iconP2.flipX = true;
		play.updateIconsPosition = placeIcons;
		play.health = 2;

		if (ClientPrefs.data.shaders)
		{
			vcr = new VCRMario85Shader();
			var vcrFilter:ShaderFilter = new ShaderFilter(vcr);
			var border:ShaderFilter = new ShaderFilter(new VCRBorderShader());
			tvFilters = [vcrFilter, border];
			for (cam in [camGame, camEst, camHUD])
			{
				MarioStage.setCameraFilter(cam, vcrFilter, true);
				MarioStage.setCameraFilter(cam, border, true);
			}
		}

		lazyChars = LazyCharacters.create(play);
		for (section in PlayState.SONG.events)
			for (e in (section[1] : Array<Dynamic>))
			{
				if (e[0] == LazyCharacters.EVENT && e[2] == 'demise-mx-ug') underTime = section[0];
				if (e[0] == 'Triggers Universal' && Std.string(e[1]).trim() == '5') cutTime = section[0];
			}
		noteTimes = [for (note in unspawnNotes) if (note.mustPress && !note.ignoreNote) note.strumTime];
		noteTimes.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));

		super.createPost();
		startFore(1);
	}

	/** Iconos de este escenario en el mod: MX fijo al final de la barra y BF en la division. */
	function placeIcons()
	{
		var bar = play.healthBar;
		var left:Float = bar.x + bar.barOffset.x;
		play.iconP2.x = left + bar.barWidth - 40;
		play.iconP1.x = left + bar.barWidth * ((100 - bar.percent) * 0.01) - 35;
	}

	/** Piernas y brazo de BF desde el atlas de su personaje (el del subterraneo lleva las piernas 10 px a la derecha). */
	function setBfParts(image:String, under:Bool)
	{
		setParts(bfLegs, bfArm, image, 'Bottom', 'BF Right Arm', 40);
		bfLegs.offset.set(under ? 23 : 33, -230);
		bfArm.offset.set(-13, -155);
	}

	function setMxParts(image:String)
	{
		setParts(mxLegs, mxArm, image, 'MX Running Legs', 'MX Running Right Arm', 35);
		mxLegs.offset.set(-3, -461);
		mxArm.offset.set(57, -321);
	}

	function setParts(legs:FlxSprite, arm:FlxSprite, image:String, legsPrefix:String, armPrefix:String, fps:Float)
	{
		legs.frames = Paths.getSparrowAtlas(image);
		legs.animation.addByPrefix('exist', legsPrefix, fps, true);
		legs.animation.play('exist');
		arm.frames = legs.frames;
		arm.animation.addByPrefix('exist2', armPrefix, fps, true);
		arm.animation.play('exist2');
	}

	override function updatePost(elapsed:Float)
	{
		if (lazyChars != null) lazyChars.update();
		updateLoads();
		if (vcr != null) vcr.update(elapsed);
		if (realLength < 0 && play.songLength > 0) realLength = play.songLength;
		if (realLength > 0) play.songLength = realLength + minusTime * 1000;
		updateBf();
		updateMx();
		updateCutscene();
	}

	/** bf_demise.lua (onUpdatePost). */
	function updateBf()
	{
		var bf:Character = play.boyfriend;
		var shown:Bool = bf.alpha != 0;
		bfArm.alpha = shown ? 1 : 0;
		bfLegs.visible = shown;
		bfLegs.setPosition(bf.x, bf.y);
		bfArm.setPosition(bf.x, bf.y);
		bfLegs.color = bfArm.color = bf.color;

		var frame:Int = bfLegs.animation.frameIndex;
		if (bf.getAnimationName() != 'idle')
		{
			bfArm.visible = false;
			if (frame >= 31 && frame <= 45 && (frame - 31) % 2 == 0) bf.y = play.BF_Y + 270 + BF_BOB[(frame - 31) >> 1] / 2;
		}
		else
		{
			bf.animation.frameIndex = frame - 16;
			bfArm.visible = true;
			bf.angle = 0;
			bf.y = play.BF_Y + 230;
		}
	}

	/** mx_demise.lua (onUpdatePost): se balancea sobre (833, 1003). */
	function updateMx()
	{
		var mx:Character = play.dad;
		var shown:Bool = mx.alpha != 0;
		mxArm.alpha = shown ? 1 : 0;
		mxLegs.visible = shown;
		mxLegs.setPosition(mx.x, mx.y);
		mxArm.setPosition(mx.x, mx.y);
		mxLegs.color = mxArm.color = mx.color;
		mx.origin.set(833, 1003);

		var frame:Int = mxLegs.animation.frameIndex;
		if (mx.getAnimationName() != 'idle')
		{
			mxArm.visible = false;
			var sway:Array<Float> = MX_SWAY[frame % 8];
			if (sway != null)
			{
				mx.angle = sway[0];
				mx.x = play.DAD_X - 930 + sway[1];
				mx.y = play.DAD_Y - 870 + sway[2];
			}
		}
		else
		{
			mx.animation.frameIndex = frame + 32;
			mxArm.visible = true;
			mx.angle = 0;
			mx.x = play.DAD_X - 930;
			mx.y = play.DAD_Y - 870;
		}
	}

	/**
	 * Pide el subterraneo con tiempo y sube a la grafica lo decodificado en los huecos sin notas del jugador. Tras cada
	 * imagen, recogida de basura: la copia decodificada (hasta 240 MB) no se queda ocupando memoria hasta la siguiente.
	 */
	function updateLoads()
	{
		var pos:Float = Conductor.songPosition;
		if (!underRequested && underTime >= 0 && pos >= underTime - UNDER_LEAD_MS && pos < underTime)
		{
			underRequested = true;
			queueImages(UNDER_KEYS);
		}
		if (gcSoon)
		{
			gcSoon = false;
			backend.NativeLoad.collect();
		}
		if (loading != null && BackgroundImageLoader.isLoaded(loading))
		{
			loading = null;
			backend.NativeLoad.collect();
		}
		else if (loading != null && pos - loadingSince > LOAD_TIMEOUT_MS) loading = null;
		if (loading == null && queue.length > 0)
		{
			loading = queue.shift();
			loadingSince = pos;
			loader.request([loading]);
		}
		var urgent:Bool = cutUrgent || (underTime > pos && underTime - pos < 1500);
		if (urgent || quiet(pos)) loader.update();
	}

	/** Lo que ya no hace falta sale de la cola (si no, se volveria a cargar despues de soltarlo). */
	function dropQueued(keys:Array<String>)
	{
		queue = [for (key in queue) if (!keys.contains(key)) key];
		if (loading != null && keys.contains(loading)) loading = null;
	}

	function queueImages(keys:Array<String>)
	{
		for (key in keys)
			if (key != loading && !queue.contains(key) && !BackgroundImageLoader.isLoaded(key)) queue.push(key);
	}

	/** Ninguna nota del jugador entre 150 ms antes y 400 ms despues (como LazyCharacters). */
	function quiet(pos:Float):Bool
	{
		while (noteIndex < noteTimes.length && noteTimes[noteIndex] < pos - 150) noteIndex++;
		return noteIndex >= noteTimes.length || noteTimes[noteIndex] > pos + 400;
	}

	function updateCutscene()
	{
		if (cutState == 0 || cutState == 3 || cuts.length < 4) return;
		var cut1:FlxSprite = cuts[0];
		cuts[1].setPosition(cut1.x + 650, cut1.y);
		cuts[2].setPosition(cut1.x + 1100, cut1.y + 370);
		cuts[3].setPosition(cut1.x + 270, cut1.y + 30);

		var frame:Int = cut1.animation.frameIndex;
		if (cutState == 1 && frame >= 17)
		{
			cutState = 2;
			eventTweens.push(FlxTween.tween(cut1, {y: -600, x: -200}, 5, {ease: FlxEase.quadInOut, onComplete: function(_)
			{
				eventTweens.push(FlxTween.tween(cut1, {x: -300}, 2.5, {ease: FlxEase.quadInOut, type: PINGPONG}));
				eventTweens.push(FlxTween.tween(cut1, {y: -500}, 4, {ease: FlxEase.quadInOut, type: PINGPONG}));
			}}));
		}
		if (frame >= 232) endCutscene();
	}

	/** Disparador 5: MX atrapa a BF (cuatro atlas: los cuerpos, BF, la cabeza de BF y la de GF). */
	function startCutscene()
	{
		if (cutState != 0) return;
		loader.ensure(CUT_KEYS);
		var x:Float = -1100;
		var y:Float = -250;
		cuts = [
			cutSprite('DemiseBF_Cutscene3', 'Bodies', x, y),
			cutSprite('DemiseBF_Cutscene2', 'Bodies', x + 650, y),
			cutSprite('DemiseBF_Cutscene1', 'BFheadcutscene', x + 1100, y + 370),
			cutSprite('DemiseBF_Cutscene4', 'GFHeadcutscene', x + 270, y + 30)
		];
		mxJump = new FlxSprite(2200, -2900).loadGraphic(Paths.image(IMAGES + 'cutscene/MXJump'));
		mxJump.antialiasing = ClientPrefs.data.antialiasing;
		cutLayer.add(mxJump);
		cutState = 1;
	}

	function cutSprite(image:String, prefix:String, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas(IMAGES + 'cutscene/' + image);
		spr.animation.addByPrefix('idle', prefix, 21, false);
		spr.animation.play('idle', true);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		cutLayer.add(spr);
		return spr;
	}

	/** Fotograma 232: fuera la cinematica (y sus imagenes, ~600 MB de grafica) y vuelven los personajes. */
	function endCutscene()
	{
		cutState = 3;
		cutUrgent = false;
		play.boyfriend.alpha = 1;
		play.dad.alpha = 1;
		for (spr in cutLayer.members)
		{
			FlxTween.cancelTweensOf(spr);
			spr.destroy();
		}
		cutLayer.clear();
		cuts = [];
		mxJump = null;
		dropQueued(CUT_KEYS);
		loader.free(CUT_KEYS);
	}

	/** "Bikini Change Character" del disparador 1: el subterraneo (cargado de antes; si no llego, ya). */
	function goUnderground()
	{
		if (underground) return;
		underground = true;
		loader.ensure(UNDER_KEYS);
		backdrop('2/Demise_BG2_Mountains', 0, 0.3, 100, -500, underLayer);
		backdrop('2/Demise_BG2_BGLower', 0, 0.5, 250, -1400, underLayer);
		backdrop('2/Demise_BG2_BG1', 6000, 0.9, 3200, -800, underLayer);
		backdrop('2/Demise_BG2_BG2', 4000, 0.9, 3200, -800, underLayer);
		underLayer.add(animatedBack('2/Demise_BG2_suelo', 'Floor', 300));
		underLayer.add(animatedBack('2/Demise_BG2_techo', 'Celling', -1050));
		for (spr in [dembg, demLevel, floor, demGround]) spr.visible = false;
		for (spr in fores) spr.visible = false;
	}

	/** Suelo o techo que corre (60 fps). */
	function animatedBack(image:String, prefix:String, y:Float):BGSprite
	{
		var spr:BGSprite = new BGSprite(IMAGES + image, -800, y, 1, 1, [prefix], false);
		spr.animation.addByPrefix('idle', prefix, 60, true);
		spr.animation.play('idle');
		return spr;
	}

	/** Disparador 2: arriba otra vez; el subterraneo ya no vuelve y se suelta. */
	function goSurface()
	{
		if (!underground) return;
		underground = false;
		for (spr in underLayer.members) spr.destroy();
		underLayer.clear();
		dropQueued(UNDER_KEYS);
		loader.free(UNDER_KEYS);
		// la cinematica empieza en 3,2 s y hasta el 193,4 no hay notas del jugador: sus atlas, uno tras otro y subidos
		// en cuanto llegan, ya sin el subterraneo (sus personajes los suelta el cambio que viene ahora)
		queueImages(CUT_KEYS);
		cutUrgent = true;
		gcSoon = true;
		for (spr in [dembg, demLevel, floor, demGround]) spr.visible = true;
		for (spr in fores) spr.visible = true;
	}

	/** startFore() del mod: cada medio segundo, la mitad de las veces pasa por delante un objeto distinto del anterior. */
	function startFore(last:Int)
	{
		var pick:Int = FlxG.random.int(1, underground ? 2 : 4);
		while (pick == last) pick = FlxG.random.int(1, underground ? 2 : 4);

		if (!FlxG.random.bool(50))
		{
			new FlxTimer().start(0.5, function(_) startFore(last));
			return;
		}
		var spr:BGSprite = underground ? underFores[pick - 1] : fores[pick - 1];
		if (!underground && pick == 3)
		{
			spr.x = -1800;
			FlxTween.tween(spr, {x: 6800}, 1.3);
		}
		else
		{
			spr.x = -3800;
			FlxTween.tween(spr, {x: 3800}, 1.3);
		}
		new FlxTimer().start(underground ? 1 : 0.5, function(_) startFore(pick));
	}

	override function beatHit()
	{
		var beat:Float = Conductor.crochet / 1000;
		if (shakeTime && zoomChainBeats > 0 && curBeat % zoomChainEvery == 0) shake(beat / 2 * zoomChainEvery);
		super.beatHit();
		if (totalShake > 0)
		{
			totalShake--;
			shake(beat);
		}
		if (demFlash && ClientPrefs.data.flashing)
			eventTweens.push(FlxTween.color(demColor, beat, 0xFF4D0000, FlxColor.BLACK));
	}

	/** "Screen Shake" del mod en las camaras del juego y del HUD. */
	function shake(duration:Float)
	{
		if (gameShake != 0) camGame.shake(gameShake, duration);
		if (hudShake != 0) camHUD.shake(hudShake, duration);
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName == LazyCharacters.EVENT && lazyChars != null)
		{
			// las piezas pasan al atlas nuevo antes del cambio, que suelta el viejo
			var image:String = lazyChars.imagesOf(value2)[0];
			if (image != null)
			{
				if (value1 == '0') setBfParts(image, value2 == 'demise-bf-ug');
				else setMxParts(image);
			}
			if (value2 == 'demise-mx-ug') goUnderground();
			else if (value2 == 'demise-mx') goSurface();
			lazyChars.change(value1, value2, strumTime);
			return;
		}
		switch (eventName)
		{
			case 'Camera Zoom Chain':
				// con cuatro valores, el mod tambien hacia temblar la pantalla en cada golpe de zoom
				var split:Array<String> = value1.split(',');
				shakeTime = split.length == 4;
				if (shakeTime)
				{
					var game:Float = Std.parseFloat(split[2].trim());
					var hud:Float = Std.parseFloat(split[3].trim());
					if (!Math.isNaN(game)) gameShake = game;
					if (!Math.isNaN(hud)) hudShake = hud;
				}

			case 'Screen Shake Chain':
				var split:Array<String> = value1.split(',');
				var game:Float = Std.parseFloat(split[0].trim());
				var hud:Float = split.length > 1 ? Std.parseFloat(split[1].trim()) : Math.NaN;
				if (!Math.isNaN(game)) gameShake = game;
				if (!Math.isNaN(hud)) hudShake = hud;
				var beats:Null<Int> = Std.parseInt(value2.trim());
				totalShake = beats != null ? beats : 0;

			case 'Timebar Gimmick':
				var time:Float = Std.parseFloat(value1);
				if (Math.isNaN(time)) time = 3;
				for (obj in [(play.timeBar : FlxSprite), play.timeTxt])
				{
					extraTween.push(FlxTween.tween(obj, {x: obj.x + 12}, 0.04, {type: PINGPONG}));
					extraTween.push(FlxTween.tween(obj, {y: obj.y + 6}, 0.02, {type: PINGPONG}));
				}
				eventTweens.push(FlxTween.num(minusTime, 0, time, null, function(v:Float) minusTime = v));

			case 'setProperty':
				if (value1 == 'camGame.alpha') camGame.alpha = MarioStage.parseNum(value2);

		}
	}

	/** "Triggers Demise" del mod. */
	override function triggers(value:Int, value2:Int)
	{
		var beat:Float = Conductor.crochet / 1000;
		switch (value)
		{
			case 0: // MX se rie
				var ha:FlxText = new FlxText(900, -270, 600, 'HA!', 120);
				ha.setFormat(Paths.font('mariones.ttf'), 120, FlxColor.WHITE, LEFT);
				ha.angle = FlxG.random.float(-20, 20);
				add(ha);
				eventTweens.push(FlxTween.tween(ha, {x: 500, y: ha.angle * 20 - 270, alpha: 0}, 1, {ease: FlxEase.expoOut, onComplete: function(_)
				{
					remove(ha, true);
					ha.destroy();
				}}));

			case 1 | 2: // barrido negro; el cambio de fondo y de personajes llega 2 pulsos despues (Bikini Change Character)
				transition.x = -1600;
				// al acabar vuelve a su sitio de reposo, donde asoma solo su parte transparente: si camEst (con los filtros VCR)
				// se queda sin nada que dibujar, OpenFL le rehace las texturas de filtros (3,7 MB cada una) unas 25 veces por
				// segundo y la memoria privada oscilaba +-500 MB hasta el final (17/12/2026)
				eventTweens.push(FlxTween.tween(transition, {x: 2600}, 1.4, {onComplete: function(_) transition.x = -1600}));

			case 3: // todo rojo, ellos en negro, y la camara se aleja
				eventTweens.push(FlxTween.tween(red, {alpha: 1}, 1, {ease: FlxEase.quadOut}));
				for (spr in underFores) eventTweens.push(FlxTween.tween(spr, {alpha: 0}, 1, {ease: FlxEase.quadOut}));
				eventTweens.push(FlxTween.color(play.boyfriend, 1, FlxColor.WHITE, FlxColor.BLACK, {ease: FlxEase.quadOut}));
				eventTweens.push(FlxTween.color(play.dad, 1, FlxColor.WHITE, FlxColor.BLACK, {ease: FlxEase.quadOut}));
				eventTimers.push(new FlxTimer().start(1.03, function(_)
				{
					eventTweens.push(FlxTween.tween(camGame, {zoom: 0.4}, 20.21));
				}));

			case 4:
				eventTweens.push(FlxTween.tween(red, {alpha: 0}, 2, {ease: FlxEase.quadInOut}));
				for (spr in underFores) eventTweens.push(FlxTween.tween(spr, {alpha: 1}, 2, {ease: FlxEase.quadOut}));
				eventTweens.push(FlxTween.color(play.boyfriend, 2, FlxColor.BLACK, FlxColor.WHITE, {ease: FlxEase.quadInOut}));
				eventTweens.push(FlxTween.color(play.dad, 2, FlxColor.BLACK, FlxColor.WHITE, {ease: FlxEase.quadInOut}));

			case 5: // la cinematica
				play.boyfriend.alpha = 0;
				play.dad.alpha = 0;
				startCutscene();
				eventTweens.push(FlxTween.tween(floor, {alpha: 0}, 0.5));
				eventTweens.push(FlxTween.tween(demGround, {alpha: 0}, 0.5));
				eventTweens.push(FlxTween.tween(camGame, {zoom: 1.2}, 0.5));
				eventTweens.push(FlxTween.tween(camHUD, {alpha: 0.1}, 0.5));
				eventTweens.push(FlxTween.tween(camPos, {x: 200, y: 500}, 0.4, {ease: FlxEase.expoOut}));
				eventTimers.push(new FlxTimer().start(beat, function(_)
				{
					eventTweens.push(FlxTween.tween(camGame, {zoom: 0.8}, 5));
					eventTweens.push(FlxTween.tween(camPos, {x: 1200, y: -100}, 6, {ease: FlxEase.quadInOut}));
				}));

			case 6:
				eventTweens.push(FlxTween.tween(floor, {alpha: 1}, 1));
				eventTweens.push(FlxTween.tween(demGround, {alpha: 1}, 1));

			case 7: // MX salta sobre ellos
				if (mxJump != null) eventTweens.push(FlxTween.tween(mxJump, {x: 1000, y: -900}, 1.85, {ease: FlxEase.expoIn}));
				for (spr in cuts) eventTweens.push(FlxTween.color(spr, 0.4, FlxColor.WHITE, 0xFF5E5E5E));
				eventTweens.push(FlxTween.tween(camHUD, {alpha: 1}, 0.5));

			case 8:
				for (spr in cuts) eventTweens.push(FlxTween.color(spr, 0.4, 0xFF5E5E5E, FlxColor.WHITE));

			case 9:
				followChars = !followChars;
			case 10:
				zoomChars = !zoomChars;
			case 11:
				demFlash = !demFlash;
		}
	}

	// ------------------------------------------------------------------ video de entrada
	/**
	 * demise_cutscene (PlayState.hx de Mario's Madness, startVideo): el video encima de todo en camOther, con negro debajo
	 * solo al arrancar, y la cancion empieza debajo (sin cuenta atras; en el mod, a los 0,32 s). No se puede
	 * saltar (30/12/2026). Al acabar, destello rojo de 2 s en el HUD, como en el mod.
	 */
	function startIntro()
	{
		#if VIDEOS_ALLOWED
		var path:String = Paths.video(INTRO_VIDEO);
		if (#if sys sys.FileSystem.exists(path) #else true #end)
		{
			introVideo = new VideoSprite(path, false, false); // no se puede saltar (el usuario, 29/12/2026)
			introVideo.cameras = [camOther];
			introVideo.videoSprite.bitmap.rate = play.playbackRate;
			introVideo.finishCallback = endIntro;
			add(introVideo);
			introVideo.play();
			new FlxTimer().start(INTRO_DELAY, function(_)
			{
				if (introVideo != null && introVideo.cover != null) introVideo.cover.visible = false;
			});
		}
		else trace('demise: no esta videos/$INTRO_VIDEO.mp4');
		#end
		// la cancion empieza ya (el mod esperaba los 0,32 s del negro): startCountdown crea las flechas, y createPost
		// (que va despues) les da la vuelta
		startCountdown();
	}

	function endIntro()
	{
		#if VIDEOS_ALLOWED
		introVideo = null; // VideoSprite se destruye solo al acabar
		#end
		if (ClientPrefs.data.flashing) camHUD.flash(FlxColor.RED, 2);
	}

	/** La pausa (o el game over) para el video; al volver sigue donde iba, como la musica. */
	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		#if VIDEOS_ALLOWED
		if (introVideo != null) introVideo.pause();
		#end
	}

	override function closeSubState()
	{
		super.closeSubState();
		#if VIDEOS_ALLOWED
		if (introVideo != null) introVideo.resume();
		#end
	}

	override function destroy()
	{
		#if VIDEOS_ALLOWED
		introVideo = null; // lo destruye el estado con los demas miembros
		#end
		Paths.forceGPUCaching = false;
		LazyCharacters.KEEP_MS = keepMsBefore;
		LazyCharacters.LEAD_MS = leadMsBefore;
		if (lazyChars != null) lazyChars.destroy();
		if (loader != null) loader.destroy();
		super.destroy();
	}
}

/** Game over de Demise (GameOverSubstate.hx del mod, 106 BPM): 'deathLoop' cada floor(1 + 106/60) = 2 s, y con el filtro de tele puesto. */
@:access(substates.GameOverSubstate)
class DemiseGameOver extends MarioGameOver
{
	var stage:DemiseStage;
	var started:Bool = false;

	public function new(stage:DemiseStage)
	{
		super(2);
		this.stage = stage;
		autoLoop = false;
	}

	override function create()
	{
		super.create();
		FlxG.camera.filters = stage.tvFilters;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		var bf = sub.boyfriend;
		if (!started && bf.getAnimationName() == 'firstDeath' && bf.isAnimationFinished())
		{
			started = true;
			startLoop();
		}
	}
}
