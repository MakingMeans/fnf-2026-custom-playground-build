package states.stages;

import states.stages.objects.HitPopup;
import backend.Cards;
import flixel.FlxBasic;
import flixel.FlxObject;
import objects.Note;
import objects.StrumNote;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import psychlua.LuaUtils;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import substates.GameOverSubstate;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

/**
 * Lo común de las canciones de Vs Ourple Guy (Lore, Midnight, Dismantle, Terminated y Bite; port de
 * tools/ports/ourple.py). El mod iba en su propio exe sobre Psych 0.6 (VsOurpleGuy.exe, código no público):
 * la lógica de cada escenario es su Lua (stages/ourple-*.lua), y aquí va lo que estaba compilado en el exe,
 * sacado de sus imágenes y, el HUD, de su propio código (30/12/2026, medidas leídas en el exe):
 *  - HUD: pizzas con los iconos quietos en las puntas de una barra fina, cinco estrellas debajo según la precisión (dan botes de
 *    colores mientras no haya fallos), "Score:" en dos líneas arriba, barra de tiempo con los personajes encima, "YEAH!" junto al
 *    icono de la derecha, sin números del combo. Ninguna de las cinco es pixel (`isPixelStage: false`): hasta el 30/12 cuatro
 *    llevaban, por error, el HUD pixel del mod, que es de otras canciones.
 *  - La cámara se asoma 5 px hacia la nota que canta quien tiene la sección (`leanCamera`).
 *  - Eventos: `tweenZoom` ("zoom,segundos,quedarse?" + ease), `setNotePosition` ("", "middle" o "swap"),
 *    `PlayVideoSprite` (vídeo encima de todo), `dismantledShader` (pantalla de matriz CRT, conmuta) y `snapZoom`.
 *  - `beatsPerZoom` (la cámara bota cada tantos pulsos; el evento Set Property lo cambia): sustituye el bote por
 *    sección de Psych 1.0, como en Psych 0.6.
 *  - El mosaico de Dismantle: si el escenario tiene un sprite Lua `pixel`, su x es el tamaño del píxel.
 *  - Las flechas de Dismantle se mueven un poco (`danceDismantle`; de la casa, 29/12/2026: el mod solo cambiaba de lado las filas).
 *  - Música de game over del mod (los Lua de cada escenario cambian personaje y sonidos).
 *  - En Bite, Markiplier va en su propia cámara encima del HUD; en Terminated las flechas cambian de lado mientras canta GF (16/12/2026).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class OurpleStage extends BaseStage
{
	// Medidas del HUD en el exe (PlayState.create): todo a escala 1 y sin suavizar
	/** Contorno de la barra de vida (healthBar.png, 550x30), centrado; 0,84 y 0,11 de la altura. */
	static inline var BAR_Y:Float = 604.8;
	static inline var BAR_Y_DOWN:Float = 79.2;
	/** Relleno de la barra de vida, dentro del contorno. */
	static inline var FILL_EDGE:Int = 4;
	static inline var FILL_W:Int = 542;
	static inline var FILL_H:Int = 22;
	/** Hueco de la barra de tiempo dentro de su imagen (413x68): el marco va encima del relleno. */
	static inline var TIME_FILL_X:Float = 8;
	static inline var TIME_FILL_Y:Float = 42;
	static inline var TIME_FILL_W:Int = 403;
	static inline var TIME_FILL_H:Int = 20;
	static inline var STAR_GAP:Float = 75;
	static inline var STAR_LIT:FlxColor = 0xFFFCDD03;
	/** Lo que se asoma la cámara con cada nota (camOffset del exe). */
	static inline var LEAN:Float = 5;
	/** Terminated: las flechas cambian de lado esto antes de la primera nota de GF (ms). */
	static inline var GF_LEAD:Float = 600;

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var timeFrame:FlxSprite;
	var timeBack:FlxSprite;
	var timeFill:FlxSprite;
	var pizzaL:FlxSprite;
	var pizzaR:FlxSprite;
	var stars:Array<FlxSprite>;
	var starGroup:FlxSpriteGroup;
	var starTweens:Array<FlxTween>;
	/** Desplazamiento de cámara puesto y dónde quedó camFollow con él. */
	var leanX:Float;
	var leanY:Float;
	var leanedX:Float;
	var leanedY:Float;

	var zoomTween:FlxTween;
	var strumDefaults:Array<Float>;
	/** Dismantle: el baile ligero de las flechas; null en las demás. */
	var dance:backend.ArrowMods;
	/** Midnight (W7, 23/12/2026): los apagones, en ms de su chart (compases de 2,18 s, solo los que llevan menos de 7 notas por segundo). */
	static final BLACKOUTS:Array<Array<Float>> = [[26200, 30500], [39300, 43600], [61100, 63300], [78500, 82900], [100400, 102500],
		[126500, 130900], [148400, 152700], [161500, 165800], [185500, 189800]];
	var blackouts:states.stages.objects.Blackouts;

	/** Bite: camara de Markiplier (el jugador), encima del HUD; copia la del juego (updatePost). */
	var topCam:FlxCamera;
	/** Bite: la parte de la energia (la vida entera) que se va cada segundo. */
	static inline final BITE_POWER:Float = 0.0021;
	/** Terminated: tramos (ms, inicio y fin) en que canta GF; las flechas cambian de lado. null en las demas. */
	var gfSpans:Array<Array<Float>>;
	var gfSwapped:Bool;
	/** Terminated (W9, 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md): mientras arde no se cura. Del fuego de `firezoom` a su escena, y desde el castillo
		en llamas (`pov3`) hasta el final (el susto de en medio, unos segundos sin fuego, va dentro para no avisar tres veces). */
	static final BURNING:Array<Array<Float>> = [[100235, 123882], [170735, 300000]];
	var zones:states.stages.objects.NoHealZones;

	var shadersOn:Bool;
	var mosaic:ErrorHandledRuntimeShader;
	var crt:ErrorHandledRuntimeShader;
	var crtOn:Bool;
	/** La canción usa dismantledShader: se dibuja un fotograma con él al empezar (su primer uso trababa ~1 s). */
	var warmCrt:Bool;
	var shaderTime:Float;
	var gameFilters:Array<BitmapFilter>;

	#if VIDEOS_ALLOWED
	var videos:Map<String, FlxVideoSprite>;
	var videoPlaying:FlxVideoSprite;
	/** Aviso para saltar el video que abre Dismantle (26/12/2026). */
	var introSkip:objects.HoldToSkip;
	#end

	override function create()
	{
		GameOverSubstate.loopSoundName = 'ourple/gameOver';
		game.variables.set('beatsPerZoom', 4);
		play.camZoomingMult = 0; // el bote lo da beatHit, cada beatsPerZoom pulsos
		stars = [];
		starTweens = [];
		leanX = leanY = 0;
		leanedX = leanedY = Math.NaN;
		strumDefaults = null;
		topCam = null;
		gfSpans = null;
		gfSwapped = false;
		crtOn = false;
		shaderTime = 0;
		gameFilters = [];
		shadersOn = ClientPrefs.data.shaders;
		#if VIDEOS_ALLOWED
		videos = new Map();
		videoPlaying = null;
		#end
	}

	override function createPost()
	{
		styleHud();
		play.showComboNum = false; // el mod no los enseña
		// las chispas del mod son opacas; quien haya tocado su opacidad en OPTIONS manda
		if (ClientPrefs.data.splashAlpha == ClientPrefs.defaultData.splashAlpha)
			for (note in play.unspawnNotes) note.noteSplashData.a = 1;
		// el mosaico de Dismantle: lo mueve su Lua con el sprite "pixel"
		if (shadersOn && game.variables.exists('pixel'))
		{
			mosaic = play.createRuntimeShader('ourple-mosaic');
			mosaic.setFloat('pixel', 0.0001);
			syncFilters();
		}
		if (warmCrt)
		{
			// un fotograma con la pantalla CRT, tapado por el negro o el vídeo del principio: así ya está compilado
			toggleDismantled();
			FlxG.signals.postDraw.addOnce(function() if (crtOn) toggleDismantled());
		}
		switch (songName)
		{
			case 'bite':
				boyfriendOnTop();
				play.ownScore = 0; // la lleva ourple-bite.lua: los toques a la nariz de Freddy (mision de W4)
				// 24/12/2026 (correccion suya): se empieza con todo, nada cura y la energia baja muy poco; sin fallar se acaba cerca del 50 %
				play.noHealing = true;
				play.healthLoss *= MISS; // y cada fallo, un tercio menos (el, 26/12/2026: un jugador normal no la pasaba nunca)
				play.health = 2;
				for (note in play.unspawnNotes) note.hitHealth = 0;
			case 'terminated':
				findGfSpans();
				zones = new states.stages.objects.NoHealZones(play, BURNING, 24, 300, pizzaR.x + pizzaR.width + 34,
					play.healthBar.y + play.healthBar.bg.height / 2);
			case 'midnight': blackouts = new states.stages.objects.Blackouts(play, BLACKOUTS);
		}
	}

	/** Bite: lo que quita un fallo, de lo normal. */
	static inline final MISS:Float = 2 / 3;

	/**
	 * Bite (revision del usuario, 16/12/2026): Markiplier por encima de las flechas y sin taparse con el negro de las 6 AM.
	 * Va en su propia camara, entre el HUD y camOther (los textos de las 6 AM y la barra de YouTube siguen encima).
	 */
	function boyfriendOnTop()
	{
		topCam = new FlxCamera();
		topCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.remove(camOther, false);
		FlxG.cameras.add(topCam, false);
		FlxG.cameras.add(camOther, false);
		boyfriendGroup.cameras = [topCam]; // tambien los personajes que entren despues (FlxSpriteGroup.preAdd)
	}

	/**
	 * Terminated (revision del usuario): mientras canta GF (notas del jugador con gfNote: secciones de GF y "GF Sing"),
	 * las flechas del jugador y las del rival cambian de lado. Tramos seguidos de notas de GF, desde un poco antes de la
	 * primera. Nada de esto con la carta morada ni con middlescroll.
	 */
	function findGfSpans()
	{
		if (Cards.on('purple') || ClientPrefs.data.middleScroll) return;
		var notes:Array<Note> = [for (n in play.unspawnNotes) if (n.mustPress && !n.isSustainNote) n];
		notes.sort(function(a, b) return a.strumTime < b.strumTime ? -1 : (a.strumTime > b.strumTime ? 1 : 0));
		gfSpans = [];
		var start:Float = -1;
		var last:Float = 0;
		for (n in notes)
		{
			if (n.gfNote)
			{
				if (start < 0) start = n.strumTime;
				last = n.strumTime + n.sustainLength;
			}
			else if (start >= 0)
			{
				// vuelve a mitad de camino entre la ultima de GF y la primera de BF
				gfSpans.push([start - GF_LEAD, Math.max(last + 50, (last + n.strumTime) / 2)]);
				start = -1;
			}
		}
		if (start >= 0) gfSpans.push([start - GF_LEAD, last + 300]);
	}

	function updateGfSwap()
	{
		if (gfSpans == null || play.startingSong) return;
		var pos:Float = Conductor.songPosition;
		var want:Bool = false;
		for (span in gfSpans)
			if (pos >= span[0] && pos < span[1])
			{
				// si se acaba el bloque morado con el tramo casi hecho, ya no se cruzan
				want = gfSwapped || span[1] - span[0] < 4000 || span[1] - pos > 2000;
				break;
			}
		if (Cards.on('purple')) want = false; // el bloque morado las devuelve a su lado mientras dura (con la carta no hay tramos)
		if (want == gfSwapped) return;
		gfSwapped = want;
		var player = play.playerStrums.members;
		var opponent = play.opponentStrums.members;
		if (strumDefaults == null) strumDefaults = [for (s in player) s.x].concat([for (s in opponent) s.x]);
		var n:Int = player.length;
		for (i in 0...n) slideStrum(player[i], want ? strumDefaults[n + i] : strumDefaults[i]);
		for (i in 0...opponent.length) slideStrum(opponent[i], want ? strumDefaults[i] : strumDefaults[n + i]);
	}

	static function slideStrum(strum:StrumNote, x:Float)
	{
		FlxTween.cancelTweensOf(strum, ['x']);
		FlxTween.tween(strum, {x: x}, 0.35, {ease: FlxEase.cubeInOut});
	}

	// ------------------------------------------------------------------ HUD

	function styleHud()
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var hidden:Bool = Curses.hudHidden();
		var digital:String = Paths.font('ourple-digital.ttf');

		// barra de tiempo: imagen de la canción (o la vacía) y relleno por debajo del marco
		play.timeBar.visible = false;
		play.timeTxt.visible = false;
		var image:String = 'ourple/hud/timebars/' + songName;
		if (!Paths.fileExists('images/$image.png', IMAGE)) image = 'ourple/hud/timebars/blank';
		timeFrame = hudSprite(image);
		timeFrame.setPosition(425.5, down ? 642 : -15);
		timeBack = new FlxSprite(timeFrame.x + TIME_FILL_X, timeFrame.y + TIME_FILL_Y).makeGraphic(TIME_FILL_W, TIME_FILL_H, FlxColor.BLACK);
		timeFill = new FlxSprite(timeBack.x, timeBack.y).makeGraphic(1, 1, FlxColor.WHITE);
		timeFill.antialiasing = timeBack.antialiasing = false;
		timeFill.origin.set(0, 0);
		timeFill.color = FlxColor.fromRGB(dad.healthColorArray[0], dad.healthColorArray[1], dad.healthColorArray[2]);
		timeFill.scale.set(0, TIME_FILL_H);
		timeFrame.visible = ClientPrefs.data.timeBarType != 'Disabled';
		var at:Int = play.uiGroup.members.indexOf(play.timeBar);
		for (piece in [timeBack, timeFill, timeFrame])
		{
			piece.scrollFactor.set();
			piece.visible = timeFrame.visible;
			piece.alpha = 0;
			play.uiGroup.insert(at++, piece);
		}

		// barra de vida: los rellenos de Bar, con el contorno del mod encima. Se rehacen al tamaño del contorno: escalados desde el de Psych,
		// su clipRect (en píxeles de la imagen) no llega a las puntas
		var hb = play.healthBar;
		hb.bg.loadGraphic(Paths.image('ourple/hud/healthBar'));
		hb.bg.scale.set(1, 1);
		hb.bg.updateHitbox();
		hb.leftBar.makeGraphic(Std.int(hb.bg.width), Std.int(hb.bg.height), FlxColor.WHITE);
		hb.rightBar.makeGraphic(Std.int(hb.bg.width), Std.int(hb.bg.height), FlxColor.WHITE);
		hb.bg.antialiasing = hb.leftBar.antialiasing = hb.rightBar.antialiasing = false;
		hb.barOffset.set(FILL_EDGE, FILL_EDGE);
		hb.barWidth = FILL_W;
		hb.barHeight = FILL_H;
		hb.setPosition((FlxG.width - hb.bg.width) / 2, down ? BAR_Y_DOWN : BAR_Y);
		hb.updateBar();
		var midX:Float = FlxG.width / 2;
		var midY:Float = hb.y + hb.bg.height / 2;

		// las pizzas, detrás de la barra
		pizzaL = hudSprite('ourple/hud/pizza');
		pizzaR = hudSprite('ourple/hud/pizza');
		pizzaL.setPosition(midX - pizzaL.width / 2.2 - FILL_W / 2, midY - pizzaL.height / 1.85);
		pizzaR.setPosition(midX - pizzaR.width / 1.8 + FILL_W / 2, midY - pizzaR.height / 1.85);
		var hbAt:Int = play.uiGroup.members.indexOf(hb);
		for (pizza in [pizzaL, pizzaR])
		{
			pizza.alpha = ClientPrefs.data.healthBarAlpha;
			pizza.visible = !hidden;
			play.uiGroup.insert(hbAt, pizza);
		}

		// los iconos no siguen a la vida: se quedan en las pizzas
		play.iconP1.y = play.iconP2.y = hb.y + FILL_EDGE - 75;
		play.updateIconsPosition = placeIcons;
		placeIcons();

		// puntuación, en dos líneas y sin los fallos
		play.scoreTxt.setFormat(digital, 42, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		play.scoreTxt.borderSize = 1.25;
		play.scoreTxt.y = down ? FlxG.height * 0.78 : FlxG.height * 0.11;
		if (ClientPrefs.data.middleScroll) scoreToSide();

		starGroup = new FlxSpriteGroup();
		starGroup.scrollFactor.set();
		for (i in 0...5)
		{
			var star = new FlxSprite();
			star.frames = Paths.getSparrowAtlas('ourple/hud/star');
			star.animation.addByIndices('still', 'star', [19], '', 0, false);
			star.animation.addByPrefix('flash', 'star', 30, true);
			star.animation.play('still');
			star.antialiasing = false;
			star.scale.set(0.85, 0.85);
			star.x = midX - 225 + STAR_GAP * i;
			stars.push(star);
			starTweens.push(null);
			starGroup.add(star);
		}
		starGroup.y = midY - 25;
		starGroup.visible = !hidden;
		play.uiGroup.add(starGroup);
		play.updateScoreText = ourpleScoreText;
		ourpleScoreText();

		// como en el exe: los scripts del mod esconden partes del HUD con hudAssets.members[n] y mueven "stars".
		// Bite deja visible el 0 (su barra de tiempo, que aquí hace el propio Lua) y oculta del 1 al 5.
		var hudAssets = new FlxTypedGroup<FlxBasic>();
		for (obj in ([new FlxBasic(), timeFrame, pizzaL, pizzaR, hb, new FlxBasic(), play.scoreTxt] : Array<FlxBasic>)) hudAssets.add(obj);
		game.variables.set('hudAssets', hudAssets);
		game.variables.set('stars', starGroup);

		play.botplayTxt.y = down ? timeFrame.y - 78 : timeFrame.y + 55;
	}

	function hudSprite(image:String):FlxSprite
	{
		var spr = new FlxSprite().loadGraphic(Paths.image(image));
		spr.antialiasing = false;
		spr.scrollFactor.set();
		return spr;
	}

	function placeIcons()
	{
		play.iconP1.x = FlxG.width / 2 + FILL_W / 2 - play.iconP1.width / 2.5;
		play.iconP2.x = FlxG.width / 2 - FILL_W / 2 - play.iconP2.width / 2.5;
	}

	/** Con las flechas en el centro, la puntuación va a la izquierda de la barra de vida (exe). */
	function scoreToSide()
	{
		play.scoreTxt.x = FlxG.width / 2 - FILL_W * 2 - 50;
		play.scoreTxt.y = play.healthBar.y + play.healthBar.bg.height / 2 - 25;
	}

	function ourpleScoreText()
	{
		play.scoreTxt.text = 'Score:\n${play.songScore}';

		// starCheck del exe: sin fallos, las cinco dan botes de colores; si no, una por cada 10 % de precisión a partir del 50 %
		var combo:Bool = play.ratingFC != null && play.ratingFC.endsWith('FC');
		var p:Float = play.totalPlayed > 0 ? play.ratingPercent * 100 : 0;
		var lit:Int = p > 90 ? 5 : p > 80 ? 4 : p > 70 ? 3 : p > 60 ? 2 : p > 50 ? 1 : 0;
		for (i => star in stars)
		{
			var anim:String = combo ? 'flash' : 'still';
			if (star.animation.name != anim) star.animation.play(anim);
			var color:FlxColor = !combo && i < lit ? STAR_LIT : FlxColor.WHITE;
			if (star.color == color) continue;
			star.color = color;
			if (starTweens[i] != null) starTweens[i].cancel();
			star.y = starGroup.y;
			if (color == STAR_LIT)
			{
				star.y -= 20;
				starTweens[i] = FlxTween.tween(star, {y: starGroup.y}, 0.25 / play.playbackRate, {ease: FlxEase.sineOut});
			}
		}
	}

	/** popUpScore del exe: la calificación sale junto al icono de la derecha, girada; sin fallos, el SICK lleva su dibujo y brilla en amarillo. */
	override function goodNoteHit(note:Note)
	{
		var spr:FlxSprite = HitPopup.take(play)[0];
		if (note.isSustainNote || spr == null) return;
		var rate:Float = play.playbackRate;
		var perfect:Bool = note.rating == 'sick' && play.ratingFC == 'SFC';
		if (perfect)
		{
			spr.loadGraphic(Paths.image('ourpleUI/sick100'));
			spr.setGraphicSize(Std.int(spr.width * 0.7));
			spr.updateHitbox();
			FlxTween.color(spr, 0.25 / rate, FlxColor.YELLOW, FlxColor.WHITE);
		}
		spr.setPosition(play.iconP1.x + 75 + ClientPrefs.data.comboOffset[0], play.iconP1.y - 50 - ClientPrefs.data.comboOffset[1]);
		spr.velocity.set(-FlxG.random.int(0, 20) * rate, -FlxG.random.int(140, 200) * rate);
		spr.angle = FlxG.random.int(-10, 10);
		spr.angularVelocity = FlxG.random.int(-20, 20) * rate;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		updateGfSwap();
		leanCamera();
		if (dance != null) dance.update(elapsed);
		if (blackouts != null) blackouts.update(elapsed);
		if (zones != null) zones.update(elapsed);
		// Bite (W4, 23/12/2026): la energia del puesto, que es la vida, se gasta sola. Ninguna carta lo quita
		if (songName == 'bite' && !play.startingSong && !play.endingSong && !play.paused && !play.isDead)
			play.health -= BITE_POWER * 2 * elapsed;
		if (crt != null && crtOn)
		{
			shaderTime += elapsed;
			crt.setFloat('iTime', shaderTime);
		}
		if (mosaic != null)
		{
			var spr:Dynamic = game.variables.get('pixel');
			if (spr != null) mosaic.setFloat('pixel', Math.max(0.0001, spr.x));
		}
	}

	override function updatePost(elapsed:Float)
	{
		if (timeFrame != null)
		{
			timeFrame.alpha = timeFill.alpha = timeBack.alpha = play.timeBar.alpha;
			var w:Float = Math.round(TIME_FILL_W * FlxMath.bound(play.songPercent, 0, 1));
			timeFill.scale.set(w, TIME_FILL_H);
			timeBack.visible = timeFrame.visible;
			timeFill.visible = timeFrame.visible && w > 0;
		}
		starGroup.alpha = play.scoreTxt.alpha;

		if (topCam != null)
		{
			// Bite: la camara de Markiplier copia la del juego
			topCam.scroll.copyFrom(camGame.scroll);
			topCam.zoom = camGame.zoom;
			topCam.angle = camGame.angle;
			topCam.visible = camGame.visible;
			topCam.alpha = camGame.alpha;
		}
	}

	// ------------------------------------------------------------------ cámara

	override function beatHit()
	{
		var every:Int = beatsPerZoom();
		if (every > 0 && curBeat % every == 0 && play.camZooming && ClientPrefs.data.camZooms
			&& FlxG.camera.zoom < defaultCamZoom * 1.35)
		{
			FlxG.camera.zoom += 0.015;
			camHUD.zoom += 0.03;
		}
	}

	function beatsPerZoom():Int
	{
		var value:Dynamic = game.variables.get('beatsPerZoom');
		var n:Float = value == null ? 4 : Std.parseFloat(Std.string(value));
		return Math.isNaN(n) ? 4 : Std.int(n);
	}

	/**
	 * moveCamera del exe (en cada fotograma): la cámara se asoma LEAN px hacia la nota que canta quien tiene la sección. Si algo ha movido camFollow
	 * desde el fotograma anterior (una sección nueva, un Lua), se parte de donde lo haya dejado.
	 */
	function leanCamera()
	{
		var follow:FlxObject = play.camFollow;
		if (follow.x == leanedX) follow.x -= leanX;
		if (follow.y == leanedY) follow.y -= leanY;
		leanX = leanY = 0;
		var sec = PlayState.SONG.notes[Std.int(Math.max(0, curStep) / 16)];
		if (sec != null && !play.isCameraOnForcedPos && !play.startingSong && !play.endingSong)
		{
			var singer:objects.Character = sec.gfSection && gf != null ? gf : (sec.mustHitSection ? boyfriend : dad);
			var anim:String = singer != null ? singer.getAnimationName() : '';
			if (anim.startsWith('singLEFT')) leanX = -LEAN;
			else if (anim.startsWith('singRIGHT')) leanX = LEAN;
			else if (anim.startsWith('singUP')) leanY = -LEAN;
			else if (anim.startsWith('singDOWN')) leanY = LEAN;
			follow.x += leanX;
			follow.y += leanY;
		}
		leanedX = follow.x;
		leanedY = follow.y;
	}

	/** tweenZoom del mod: "zoom,segundos,quedarse" (si hay tercer valor, se queda como zoom por defecto) + ease. */
	function tweenZoom(value1:String, value2:String)
	{
		var parts:Array<String> = value1.split(',');
		var zoom:Float = Std.parseFloat(parts[0]);
		if (Math.isNaN(zoom)) return;
		var time:Float = parts.length > 1 ? Std.parseFloat(parts[1]) : 1;
		if (Math.isNaN(time) || time <= 0) time = 0.01;
		var stay:Bool = parts.length > 2 && parts[2].trim().length > 0;
		var ease = LuaUtils.getTweenEaseByString(value2);
		if (zoomTween != null) zoomTween.cancel();
		if (stay)
		{
			var from:Float = FlxG.camera.zoom;
			zoomTween = FlxTween.num(from, zoom, time / play.playbackRate, {ease: ease, onComplete: function(_) zoomTween = null},
				function(v:Float)
				{
					FlxG.camera.zoom = v;
					defaultCamZoom = v;
				});
		}
		else zoomTween = FlxTween.tween(FlxG.camera, {zoom: zoom}, time / play.playbackRate, {ease: ease, onComplete: function(_) zoomTween = null});
	}

	// ------------------------------------------------------------------ flechas

	/** setNotePosition del mod: "" las deja como al empezar, "middle" centra las del jugador, "swap" cambia los lados. */
	function setNotePosition(mode:String)
	{
		if (Cards.on('purple')) return; // carta morada: las flechas no se mueven
		var strums:Array<StrumNote> = [for (s in play.playerStrums.members) s].concat([for (s in play.opponentStrums.members) s]);
		if (strumDefaults == null) strumDefaults = [for (s in strums) s.x];
		var player = play.playerStrums.members;
		var opponent = play.opponentStrums.members;
		var n:Int = player.length;
		if (mode.toLowerCase().trim() == 'middle') scoreToSide();
		switch (mode.toLowerCase().trim())
		{
			case 'swap':
				for (i in 0...n) player[i].x = strumDefaults[n + i];
				for (i in 0...opponent.length) opponent[i].x = strumDefaults[i];
			case 'middle':
				// como el middlescroll de Psych: las del jugador al centro, las del rival a los lados y tenues
				for (i in 0...n) player[i].x = PlayState.STRUM_X_MIDDLESCROLL + 50 + Note.swagWidth * i + FlxG.width / 2;
				for (i in 0...opponent.length)
				{
					opponent[i].x = PlayState.STRUM_X_MIDDLESCROLL + 50 + Note.swagWidth * i + 310 + (i > 1 ? FlxG.width / 2 + 25 : 0);
					opponent[i].alpha = Math.min(opponent[i].alpha, 0.35);
				}
			default:
				for (i in 0...strums.length) strums[i].x = strumDefaults[i];
		}
	}

	/**
	 * Dismantle (29/12/2026, pedido por él: su ficha dice «Moving arrows» y no se notaba). Ligero y siempre por filas enteras o con poco recorrido, para
	 * que se lea: vaivén suave en las estrofas, la fila de lado a lado con los golpes de cámara de los estribillos (cada dos pulsos), un golpe por pulso
	 * con cada animatrónico y un bote con Foxy. Se para en los cortes y al final. Los pasos son a 180 BPM contados desde el segundo 0 (la canción va a
	 * 120 hasta el 40, que cae en el paso 480); el compás N de la segunda mitad empieza en `at(N)`. Con la carta morada, quietas (ArrowMods).
	 */
	function danceDismantle()
	{
		var m:backend.ArrowMods = dance = new backend.ArrowMods(play);
		m.stepMs = 1000 / 12;
		m.start(true);
		inline function at(bar:Float):Float return 480 + (bar - 20) * 16;
		// un vaivén de `drunk` y `tipsy` desde un compás; con 0, se paran
		function wave(bar:Float, drunk:Float, tipsy:Float)
		{
			m.ease(at(bar), at(bar) + 8, 'drunk', drunk, 'sineInOut');
			m.ease(at(bar), at(bar) + 8, 'tipsy', tipsy, 'sineInOut');
		}
		// la fila entera, de un lado a otro cada dos pulsos
		function sway(from:Float, to:Float, size:Float)
		{
			var side:Int = 1;
			var step:Float = at(from);
			while (step < at(to))
			{
				m.ease(step, step + 6, 'x', size * side, 'cubeOut');
				side = -side;
				step += 8;
			}
			m.ease(at(to), at(to) + 8, 'x', 0, 'sineOut');
		}
		function hold(from:Float, to:Float, mod:String, value:Float)
		{
			m.set(at(from), mod, value);
			m.set(at(to), mod, 0);
		}

		wave(30, 0.32, 0.3); // primera estrofa
		wave(45.5, 0, 0); // corte (Cinema)
		sway(48, 63, 26); // estribillo
		hold(64, 68, 'beat', 0.45); // Freddy
		wave(68, 0.32, 0.35);
		wave(79.5, 0, 0);
		hold(80, 88, 'beat', 0.45); // Bonnie
		wave(88, 0.38, 0.35); // Chica
		wave(95, 0, 0);
		hold(95.5, 105.5, 'bounce', 0.35); // Foxy: la cámara bota en cada pulso
		wave(108, 0.35, 0.35);
		wave(115, 0, 0);
		sway(116, 133, 32); // último estribillo
	}

	// ------------------------------------------------------------------ shaders

	function syncFilters()
	{
		gameFilters = [];
		if (mosaic != null) gameFilters.push(new ShaderFilter(mosaic));
		if (crt != null && crtOn) gameFilters.push(new ShaderFilter(crt));
		camGame.filters = gameFilters.length > 0 ? gameFilters : null;
	}

	/** dismantledShader del mod: la imagen del juego pasa a una pantalla CRT de matriz de puntos (conmuta). */
	function toggleDismantled()
	{
		if (!shadersOn) return;
		if (crt == null)
		{
			crt = play.createRuntimeShader('ourple-crtmatrix');
			crt.setBool('active', true);
		}
		crtOn = !crtOn;
		shaderTime = 0;
		syncFilters();
	}

	// ------------------------------------------------------------------ vídeos

	#if VIDEOS_ALLOWED
	/** Se abre al cargar el chart y espera quieto en su primer fotograma a su evento. */
	function preloadVideo(name:String)
	{
		if (videos.exists(name)) return;
		var path:String = Paths.video('ourple/' + name);
		var v = new FlxVideoSprite();
		v.antialiasing = ClientPrefs.data.antialiasing;
		v.cameras = [camOther];
		v.scrollFactor.set();
		v.visible = false;
		v.bitmap.onFormatSetup.add(function()
		{
			if (v.bitmap == null || v.bitmap.bitmapData == null) return;
			var s:Float = Math.min(FlxG.width / v.bitmap.bitmapData.width, FlxG.height / v.bitmap.bitmapData.height);
			v.scale.set(s, s);
			v.updateHitbox();
			v.screenCenter();
			// hxvlc llama aquí con su mutex cogido: pausar fuera, al final del fotograma
			FlxG.signals.postUpdate.addOnce(function()
			{
				if (videoPlaying == v) return;
				v.pause();
				v.bitmap.time = 0;
			});
		});
		v.bitmap.onEndReached.add(function()
		{
			FlxG.signals.postUpdate.addOnce(function()
			{
				if (videoPlaying == v) videoPlaying = null;
				if (introSkip != null) introSkip.finish();
				videos.remove(name);
				remove(v, true);
				v.destroy();
			});
		});
		if (!v.load(path))
		{
			trace('ourple: no se pudo abrir el video $path');
			v.destroy();
			return;
		}
		videos.set(name, v);
		insert(0, v); // por debajo del rótulo y de lo demás de camOther
		v.play();
	}
	#end

	/** El video que abre la cancion (sin notas) se salta manteniendo Esquivar: la cancion va a su final, como en las demas. */
	function offerIntroSkip()
	{
		#if VIDEOS_ALLOWED
		var v:FlxVideoSprite = videoPlaying;
		if (v == null || introSkip != null || play.replaying || play.startedMid) return;
		introSkip = new objects.HoldToSkip(function()
		{
			if (videoPlaying != v || v.bitmap == null) return;
			var to:Float = haxe.Int64.toInt(v.bitmap.length) - 100;
			if (Conductor.songPosition >= to) return;
			play.setSongTime(to);
			play.clearNotesBefore(to);
			v.bitmap.time = Std.int(to);
		}, play.camOther);
		add(introSkip);
		#end
	}

	function playVideoSprite(name:String)
	{
		#if VIDEOS_ALLOWED
		var v = videos.get(name);
		if (v == null) return;
		var at:Int = play.videoAt(v);
		if (at < 0)
		{
			videos.remove(name);
			v.stop();
			return;
		}
		videoPlaying = v;
		v.visible = true;
		v.bitmap.time = at;
		v.resume();
		#end
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		#if VIDEOS_ALLOWED
		if (videoPlaying != null) videoPlaying.pause();
		#end
		if (zoomTween != null) zoomTween.active = false;
		if (Std.isOfType(SubState, GameOverSubstate)) FlxG.signals.postUpdate.addOnce(centerGameOverCamera);
	}

	/**
	 * El mod (Psych 0.6) llevaba la cámara del game over al centro del personaje muerto; Psych 1.0 le suma su
	 * cameraPosition y el muerto se queda en una esquina. Se corrige en cuanto el game over existe (su create()
	 * corre en el mismo fotograma, antes de postUpdate).
	 */
	function centerGameOverCamera()
	{
		var go = GameOverSubstate.instance;
		if (go == null || go.boyfriend == null) return;
		var follow:FlxObject = @:privateAccess go.camFollow;
		if (follow == null) return;
		var mid = go.boyfriend.getGraphicMidpoint();
		follow.setPosition(mid.x, mid.y);
		mid.put();
	}

	override function closeSubState()
	{
		#if VIDEOS_ALLOWED
		if (videoPlaying != null && !play.isDead) videoPlaying.resume();
		#end
		if (zoomTween != null) zoomTween.active = true;
	}

	// ------------------------------------------------------------------ eventos

	override function eventPushed(event:EventNote)
	{
		switch (event.event)
		{
			case 'PlayVideoSprite':
				#if VIDEOS_ALLOWED
				preloadVideo(event.value1.trim());
				#end
			case 'dismantledShader':
				if (shadersOn) play.initLuaShader('ourple-crtmatrix');
				warmCrt = shadersOn;
		}
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'tweenZoom':
				tweenZoom(value1, value2);
			case 'snapZoom':
				if (flValue1 != null)
				{
					if (zoomTween != null) zoomTween.cancel();
					FlxG.camera.zoom = defaultCamZoom = flValue1;
				}
			case 'setNotePosition':
				setNotePosition(value1);
				if (songName == 'dismantle' && dance == null) danceDismantle(); // con las filas ya cambiadas de lado
			case 'PlayVideoSprite':
				playVideoSprite(value1.trim());
				if (strumTime < 500) offerIntroSkip();
			case 'dismantledShader':
				toggleDismantled();
			case 'ourpleSnapCamera':
				// del port: el mod fijaba camFollowPos (la cámara en el acto); Psych 1.0 solo tiene camFollow
				FlxG.camera.snapToTarget();
		}
	}

	override function destroy()
	{
		if (dance != null) dance.stop();
		if (zoomTween != null) zoomTween.cancel();
		#if VIDEOS_ALLOWED
		for (v in videos)
		{
			remove(v, true);
			v.destroy();
		}
		videos.clear();
		videoPlaying = null;
		#end
		// Bite enseña el ratón: fuera de la canción, oculto
		FlxG.mouse.visible = false;
		FlxG.mouse.useSystemCursor = false;
		super.destroy();
	}
}
