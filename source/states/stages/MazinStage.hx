package states.stages;

import flixel.addons.display.FlxBackdrop;
import psychlua.LuaUtils;
import substates.GameOverCustom;
import substates.GameOverSubstate;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

/**
 * endless-jp (Vs Sonic.exe, carpeta MAJIN), escenario "mazin". Hereda de MajinStage (endless-us, el mismo mod)
 * la camara por puntos, el HUD, los splashes, la pausa, la pantalla de inicio y los sombreadores de camara con
 * sus eventos bloomFlash/chromFlash/bwFlash/colorFlash. Aqui va el port de:
 *  - stages/mazin.hx: el fondo de newBG (cielo, cuatro focos aditivos que se balancean, isla, ciudad y suelo,
 *    todo x1.2) y, con "mazinEvents cfbg", la sala de las teles (bg-2) con un anuncio en bucle en la tele;
 *    "cpbg" vuelve a la ciudad. Al empezar, la camara mira al cielo muy de cerca y el chart la baja.
 *  - data/endless-jp/shaders.lua: lo de endless-us mas "mazinEvents saturation" (saturacion de shine, de
 *    golpe) y, en el colorFlash final, BF y Mazin se tinen de azul y el HUD se desvanece.
 *  - data/endless-jp/gameOver.hx: MazinGameOver.
 * Siguen en Lua (data/endless-jp/): modchart.lua (flechas que cambian de sentido y barren la pantalla en los
 * pulsos 228-292 y 356-484) y el evento "sign" (event-sign.lua). Nada de campos con valor inicial: create()
 * se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class MazinStage extends MajinStage
{
	static inline final FIXED_SCALE:Float = 1.2;
	/**
	 * El anuncio (720x480) a la escala del mod (0.5 x 0.7 = 360x336), centrado en el hueco de la tele de bg-2
	 * (en el mundo, de (1039, 484) a (1365, 801)). En el mod iba en (650, 150): ahi lo tapa bg-2 y queda fuera
	 * de camara, asi que se coloca donde se ve.
	 */
	static inline final COMMERCIAL_X:Float = 1022;
	static inline final COMMERCIAL_Y:Float = 475;
	static inline final COMMERCIAL_SCALE_X:Float = 0.5;
	static inline final COMMERCIAL_SCALE_Y:Float = 0.7;

	/** Las capas de newBG en el orden de mazin.hx (el indice es su orderNum, que desfasa el balanceo). */
	var layers:Array<FlxSprite>;
	var beams:Array<FlxSprite>;
	var sine:Float;
	/** bg-2: la sala de las teles (el hueco de la tele es transparente y deja ver el anuncio). */
	var tvRoom:FlxSprite;
	var commercialOn:Bool;
	#if VIDEOS_ALLOWED
	var commercial:FlxVideoSprite;
	#end

	override function create()
	{
		super.create();
		hudFrame = 'endless-us/hud/hud_majin'; // el mismo marco y sitio que endless-us (customHealthBar.lua)
		startScreenPath = 'endless-jp/StartScreen';
		skinSwapSplashes = null;
		splashSkin = 'noteSplashes-endless-jp';
		splashHoldSkin = 'noteSplashesHOLD-endless-jp';
		GameOverSubstate.custom = new MazinGameOver();
		sine = 0;
		commercialOn = false;
		buildBackground();
	}

	function buildBackground()
	{
		beams = [];
		layers = [
			layer('5', -350, -900, 0.4),
			beam(1250, 0, 1, 0xFFD5D7B8),
			beam(1150, 100, 1, 0xFFF5DE2F),
			beam(950, 100, 1.3, 0xFFF5DE2F),
			beam(800, 150, 0.8, 0xFFD5D7B8),
			layer('3', 420, 300, 0.6),
			layer('2', -100, -200, 0.8),
			layer('1', 20, 800, 1)
		];
		for (spr in layers) add(spr);

		// mazin.hx los mete justo debajo de los personajes: el anuncio y, encima, la sala de las teles
		#if VIDEOS_ALLOWED
		commercial = new FlxVideoSprite(COMMERCIAL_X, COMMERCIAL_Y);
		commercial.antialiasing = ClientPrefs.data.antialiasing;
		commercial.alpha = 0.0001;
		commercial.bitmap.onFormatSetup.add(fitCommercial);
		if (!commercial.load(Paths.video('endless-jp/commercial'), ['input-repeat=65545']))
			trace('endless-jp: no se pudo cargar videos/endless-jp/commercial');
		add(commercial);
		#end

		tvRoom = new FlxSprite(50, 200).loadGraphic(Paths.image('endless-jp/stage/bg-2'));
		tvRoom.antialiasing = ClientPrefs.data.antialiasing;
		tvRoom.scale.set(1.2, 1.2);
		tvRoom.updateHitbox();
		tvRoom.alpha = 0.0001; // como en el mod: se dibuja desde el principio (asi ya esta cargada) sin verse
		add(tvRoom);
	}

	/** Una capa de newBG (makeBackground del mod: posicion, desplazamiento, escala) con el x1.2 de mazin.hx. */
	function layer(name:String, x:Float, y:Float, scroll:Float, scale:Float = 1):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('endless-jp/stage/newBG/' + name));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set(scroll, scroll);
		spr.scale.set(scale * FIXED_SCALE, scale * FIXED_SCALE);
		spr.updateHitbox();
		return spr;
	}

	/** Un foco (newBG/4, aditivo y tenido) que se balancea desde abajo: el origen que le pone mazin.hx. */
	function beam(x:Float, y:Float, scale:Float, tint:FlxColor):FlxSprite
	{
		var spr:FlxSprite = layer('4', x, y, 0.6, scale);
		spr.color = tint;
		spr.blend = ADD;
		spr.origin.set(22 * spr.scale.x, 383 * spr.scale.y);
		beams.push(spr);
		return spr;
	}

	#if VIDEOS_ALLOWED
	function fitCommercial()
	{
		commercial.scale.set(COMMERCIAL_SCALE_X, COMMERCIAL_SCALE_Y);
		commercial.updateHitbox();
		commercial.setPosition(COMMERCIAL_X, COMMERCIAL_Y);
	}
	#end

	override function createPost()
	{
		super.createPost();
		// onCreatePost de mazin.hx: la camara empieza mirando al cielo y muy cerca; el chart la baja a los 0,5 s
		eventCalled('Tweening Camera', '250, -800', '0.001, linear', null, null, 0);
		eventCalled('Tween Camera Zoom', '1.1, true', '0.001, linear', null, null, 0);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		// onUpdatePost de mazin.hx: el seno avanza una vez por capa (no por fotograma), como alli
		for (i => spr in layers)
		{
			sine += elapsed * 0.1;
			if (spr.visible && beams.contains(spr)) spr.angle = Math.sin(sine + i * 1.5) * 10;
		}
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		switch (eventName)
		{
			case 'mazinEvents':
				// showShit no hacia nada en el mod; modchart1/2 y swapnotes(two) los lleva modchart.lua
				switch (value1.trim())
				{
					case 'cfbg': showCommercial(true);
					case 'cpbg': showCommercial(false);
					case 'saturation': setSaturation(Std.parseFloat(value2));
				}
			case 'colorFlash':
				colorFlashExtras(value1, value2);
		}
	}

	/** mazin.hx: "cfbg" = la sala de las teles con el anuncio; "cpbg" = otra vez la ciudad. */
	function showCommercial(show:Bool)
	{
		for (spr in layers) spr.visible = !show;
		tvRoom.alpha = show ? 1 : 0;
		pauseMini = show ? 'endless-jp-2' : null; // el Sonic de la tele en la pausa (suposicion: ver SonicPauseSubState)
		commercialOn = show;
		#if VIDEOS_ALLOWED
		if (commercial == null) return;
		commercial.alpha = show ? 1 : 0;
		// el mod lo volvia a cargar en cada cfbg (empieza desde el principio); en cpbg solo lo escondia
		if (show) commercial.play();
		else commercial.stop();
		#end
	}

	/** shaders.lua: "mazinEvents saturation" pone la saturacion de shine de golpe (solo con sombreadores). */
	function setSaturation(value:Float)
	{
		if (Math.isNaN(value) || !shadersOn || shine == null) return;
		shineSaturation = value;
		shine.setFloat('saturation', value);
		syncFilters();
	}

	/**
	 * shaders.lua, colorFlash: ademas de oscurecer la camara (MajinStage), tine a BF y a Mazin de azul y
	 * desvanece el HUD en el mismo tiempo (solo con sombreadores y destellos, como el mod). Sin eso, y si el
	 * colorFlash funde a negro, un sprite negro hace el fundido (como script.lua de endless-us; en el mod de
	 * endless-jp no habia nada y la cancion acababa sin fundido).
	 */
	function colorFlashExtras(value1:String, value2:String)
	{
		var opts:Array<String> = value2.split(',');
		var time:Float = Std.parseFloat(opts[0]);
		if (Math.isNaN(time)) return;
		time /= play.playbackRate;
		var ease = LuaUtils.getTweenEaseByString(opts.length > 1 ? opts[1] : '');

		if (shadersOn && ClientPrefs.data.flashing)
		{
			for (singer in [dad, boyfriend])
			{
				if (singer == null) continue;
				// como doTweenColor de Psych: el color de partida lleva el alpha del sprite (singer.color no
				// lleva alpha y FlxTween.color lo aplica, asi que sin esto los dos desaparecian de golpe)
				var from:FlxColor = singer.color;
				from.alphaFloat = singer.alpha;
				FlxTween.color(singer, time, from, 0xFF0000FF, {ease: ease});
			}
			FlxTween.tween(camHUD, {alpha: 0}, time, {ease: ease});
		}

		var values:Array<String> = value1.split(',');
		var to:Float = values.length > 1 ? Std.parseFloat(values[1]) : Math.NaN;
		if (Math.isNaN(to) || to > -100) return;
		if (shadersOn && !ClientPrefs.data.lowQuality && ClientPrefs.data.flashing) return;
		var black:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		black.scale.set(FlxG.width * 4, FlxG.height * 4);
		black.updateHitbox();
		black.scrollFactor.set();
		black.screenCenter();
		black.alpha = 0;
		add(black);
		FlxTween.tween(black, {alpha: 1}, time, {ease: ease});
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		#if VIDEOS_ALLOWED
		if (commercial == null || !commercialOn) return;
		if (Std.isOfType(SubState, GameOverSubstate))
		{
			// onGameOverStart: el mod lo destruia; aqui se para (PlayState lo destruye al salir)
			commercial.stop();
			commercialOn = false;
		}
		else if (paused) commercial.pause();
		#end
	}

	override function closeSubState()
	{
		super.closeSubState();
		#if VIDEOS_ALLOWED
		if (commercial != null && commercialOn && paused) commercial.resume();
		#end
	}
}

/**
 * Game over de endless-jp (data/endless-jp/gameOver.hx del mod): sin BF (el muerto va escondido, solo marca
 * cuando empieza el bucle), camara quieta a 0.7 y, en el bucle, un mosaico de BF que se desliza a la
 * izquierda y el titulo en japones (gameover/1, con su brillo gameover/11); la musica va a 97 BPM y en cada
 * pulso impar el titulo late, su brillo se enciende y se apaga y el mosaico acelera. Reintentar: destello morado.
 * En el mod sonaba una segunda copia de la musica (deadMusic) con la del juego muda: aqui suena solo la del
 * juego (es la misma: endless-jp/gameOver).
 */
@:access(substates.GameOverSubstate)
@:access(backend.MusicBeatSubstate)
class MazinGameOver extends GameOverCustom
{
	static inline final ZOOM:Float = 0.7;

	var mosaic:FlxBackdrop;
	var title:FlxSprite;
	var glow:FlxSprite;
	var shown:Bool = false;
	var lastBeat:Int = 0;

	override function create()
	{
		sub.boyfriend.visible = false;
		FlxG.camera.target = null;
		FlxG.camera.scroll.set();
		FlxG.camera.targetOffset.set();
		FlxG.camera.zoom = ZOOM;
		Conductor.bpm = 97;

		mosaic = new FlxBackdrop(Paths.image('endless-jp/gameover/2')); // se repite en X e Y (0x11 en el mod)
		mosaic.scale.set(0.5, 0.5);
		mosaic.updateHitbox();
		mosaic.velocity.x = -50;
		mosaic.visible = false;
		mosaic.antialiasing = ClientPrefs.data.antialiasing;
		sub.add(mosaic);

		title = centered('endless-jp/gameover/1');
		title.visible = false;
		glow = centered('endless-jp/gameover/11');
		glow.alpha = 0;
	}

	function centered(image:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(image));
		spr.scale.set(0.5, 0.5);
		spr.updateHitbox();
		spr.screenCenter();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		sub.add(spr);
		return spr;
	}

	override function update(elapsed:Float)
	{
		if (!shown && sub.boyfriend.getAnimationName() == 'deathLoop')
		{
			shown = true;
			title.visible = mosaic.visible = true;
		}

		var beat:Int = sub.curBeat;
		if (beat != lastBeat)
		{
			if (beat % 2 == 1) pulse();
			lastBeat = beat;
		}
		if (mosaic.velocity.x > -50)
		{
			mosaic.acceleration.x = 0;
			mosaic.velocity.x = -50;
		}
	}

	function pulse()
	{
		var time:Float = Conductor.crochet / 750;
		FlxTween.cancelTweensOf(title.scale);
		title.scale.set(0.51, 0.51);
		FlxTween.tween(title.scale, {x: 0.5, y: 0.5}, time, {ease: FlxEase.backOut});
		FlxTween.cancelTweensOf(glow.scale);
		FlxTween.cancelTweensOf(glow);
		glow.scale.set(0.51, 0.51);
		FlxTween.tween(glow.scale, {x: 0.5, y: 0.5}, time, {ease: FlxEase.backOut});
		glow.alpha = 1;
		FlxTween.tween(glow, {alpha: 0}, time, {ease: FlxEase.cubeOut});
		mosaic.velocity.x = -300;
		mosaic.acceleration.x = 300;
	}

	static function muteSounds()
	{
		for (sound in FlxG.sound.list)
			if (sound != null && sound.playing) sound.volume = 0;
	}

	override function confirm()
	{
		muteSounds(); // la voz "ojojojo" si aun sonaba; luego GameOverSubstate pone gameOverEnd
		FlxG.camera.flash(0xFFEA00FF, 1, null, true);
		mosaic.visible = title.visible = false;
	}

	override function leave()
	{
		muteSounds();
	}
}
