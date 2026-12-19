package states;

import flixel.input.keyboard.FlxKey;
import flixel.input.gamepad.FlxGamepad;
import flixel.text.FlxText.FlxTextAlign;
import objects.NightScene;
import objects.NightText;
import states.StoryMenuState;
import states.MainMenuState;

/** Un letrero de la intro: dos lineas. */
private typedef Card =
{
	small:String,
	big:String,
	?shift:Float // desplazado del centro: los ultimos dejan sitio a la luna
}

/**
 * Intro y portada, al estilo de las de Touhou (14/12/2026). La intro dura 24,5 s y va contada en golpes de freakyMenu (ver NightScene.BEAT):
 * un letrero por frase de la musica mientras la camara cae desde lo mas alto del cielo, cada vez mas rapido, y sale la luna. Frena justo
 * cuando entra la melodia (19,87 s), y entonces caen los cuatro kanjis del titulo, uno por golpe. La primera vez se ve entera; una vez
 * vista (`introSeen` en la partida), ENTER la salta.
 *
 * Todo lo que se ve sale de un solo reloj (`show(t)`), asi que saltarla es ponerlo al final. Viniendo del menu no hay intro.
 */
class TitleState extends MusicBeatState
{
	public static var muteKeys:Array<FlxKey> = [FlxKey.ZERO];
	public static var volumeDownKeys:Array<FlxKey> = [FlxKey.NUMPADMINUS, FlxKey.MINUS];
	public static var volumeUpKeys:Array<FlxKey> = [FlxKey.NUMPADPLUS, FlxKey.PLUS];

	/** Ya se paso por aqui desde que se abrio el juego: no se repite la intro. */
	public static var initialized:Bool = false;
	public static var closedState:Bool = false;
	/** Pruebas (-title -intro-at <s>): la intro empieza en ese segundo. */
	public static var startAt:Float = 0;

	/** Uno por frase de la musica: la primera linea al abrirla y la segunda en el primer cambio de acorde, un compas despues. */
	static final CARDS:Array<Card> = [
		{small: "Friday Night Funkin'", big: "by the Funkin' Crew"},
		{small: 'Music from the Touhou Project', big: 'by ZUN'},
		{small: 'They say that on Friday nights', big: 'the moon comes down to listen', shift: -260},
		{small: 'And whoever holds the microphone', big: 'must sing until it goes down', shift: -305}
	];
	/** La melodia entra al abrir la quinta frase: cae el primer kanji, y los otros detras, uno por golpe. */
	static inline var REVEAL:Float = 4 * NightScene.PHRASE + 1;
	/** El titulo va a media frase, la fecha un compas despues y "Press Enter" al abrir la sexta. */
	static inline var LOGO:Float = REVEAL + 6;
	static inline var YEAR:Float = LOGO + 3;
	static inline var END:Float = REVEAL + NightScene.PHRASE;
	static inline var LOGO_X:Float = 266;
	static inline var YEAR_X:Float = 314;

	var scene:NightScene;
	var black:FlxSprite;
	var star:FlxSprite;
	var cards:Array<Array<NightText>> = [];
	var kanji:Array<FlxSprite> = [];
	var logo:FlxSprite;
	var year:FlxSprite;
	var press:NightText;
	var skipHint:NightText;

	var time:Float = 0; // golpe de la intro
	var anchor:Float = 0; // ms que hay del reloj del sistema a la posicion de la musica
	var playing:Bool = false; // la intro esta en marcha
	var canSkip:Bool = false;
	var entering:Float = 1; // vuelta desde el menu: 0 a 1
	var leaving:Float = -1; // segundos desde que se pulso ENTER
	var gone:Bool = false;
	var blink:Float = 0;

	override public function create():Void
	{
		Paths.clearStoredMemory();
		super.create();
		Paths.clearUnusedMemory();

		if (!initialized)
		{
			ClientPrefs.loadPrefs();
			Language.reloadPhrases();
			if (FlxG.save.data != null && FlxG.save.data.fullscreen) FlxG.fullscreen = FlxG.save.data.fullscreen;
		}
		if (FlxG.save.data.weekCompleted != null) StoryMenuState.weekCompleted = FlxG.save.data.weekCompleted;

		FlxG.mouse.visible = false;
		if (FlxG.save.data.flashing == null && !FlashingState.leftState)
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new FlashingState());
			return;
		}

		persistentUpdate = persistentDraw = true;
		Conductor.bpm = 154;

		add(scene = new NightScene(false));
		add(star = image('star', 0, 0));
		star.angle = -24;

		for (i in 0...4)
		{
			kanji.push(image('kanji$i', 96, 18 + i * 146));
			add(kanji[i]);
		}
		add(logo = image('logo', LOGO_X, 372));
		add(year = image('year', YEAR_X, 428));
		add(press = new NightText(290, 556, 'Press Enter', 30, NightText.BOLD));

		add(black = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK));
		black.scale.set(FlxG.width, FlxG.height);
		black.updateHitbox();

		if (initialized)
		{
			entering = 0;
			MainMenuState.ensureMenuMusic(true);
			show(END);
		}
		else
		{
			initialized = true;
			playing = true;
			canSkip = FlxG.save.data.introSeen == true;
			for (card in CARDS)
			{
				var small:NightText = new NightText(0, 306, card.small, 27, NightText.ITALIC, 0xFFFFD6E4, NightText.SHADE, 2, FlxG.width, CENTER);
				var big:NightText = new NightText(0, 346, card.big, 46, NightText.BOLD_ITALIC, FlxColor.WHITE, 0xFF7A1E58, 2, FlxG.width, CENTER);
				if (card.shift != null) small.x = big.x = card.shift;
				add(small);
				add(big);
				cards.push([small, big]);
			}
			if (canSkip)
			{
				add(skipHint = new NightText(0, FlxG.height - 44, 'Enter to skip', 19, NightText.ITALIC, 0xFFCDB9E2, NightText.SHADE, 1, FlxG.width - 26, RIGHT));
				skipHint.alpha = 0;
			}
			// desde el principio, con todo cargado y a su volumen: los primeros golpes ya cuentan
			FlxG.sound.playMusic(Paths.music('freakyMenu'), 0.7);
			if (startAt > 0) FlxG.sound.music.time = startAt * 1000;
			time = NightScene.beatAt(startAt * 1000);
			show(time);
		}
	}

	function image(name:String, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('nightmenu/$name'));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.moves = false;
		return spr;
	}

	/** Avance de 0 a 1 entre dos golpes. */
	inline static function part(t:Float, from:Float, to:Float):Float
		return FlxMath.bound((t - from) / (to - from), 0, 1);

	/** La caida de la camara: acelera sin parar y frena en el ultimo tramo, para tocar suelo justo al final. */
	static function plunge(k:Float):Float
	{
		final brake:Float = 0.88; // donde empieza a frenar; las dos mitades se juntan a la misma velocidad
		final speed:Float = 1 / (brake * brake + brake * (1 - brake));
		return k < brake ? speed * k * k : 1 - speed * brake / (1 - brake) * (1 - k) * (1 - k);
	}

	/** Pone todo como va en el golpe `t` de la intro (END o mas = la portada ya montada). */
	function show(t:Float)
	{
		black.alpha = 1 - FlxEase.sineInOut(part(t, 0, 10));
		black.visible = black.alpha > 0;
		scene.falling = 0.15 + 0.85 * part(t, 15, REVEAL);
		scene.descent = plunge(part(t, 0, REVEAL));
		scene.moonrise = FlxEase.sineInOut(part(t, 19, REVEAL + 3));
		scene.bloom = FlxEase.quartOut(part(t, REVEAL, REVEAL + 6));
		scene.magic = part(t, REVEAL + 3, LOGO);

		// una estrella fugaz en la segunda frase, con el nombre de ZUN
		var fall:Float = part(t, 16, 18.4);
		star.visible = fall > 0 && fall < 1;
		star.setPosition(900 - 620 * fall, 40 + 276 * fall);
		star.alpha = Math.sin(fall * Math.PI) * 0.9;

		for (i => card in cards)
			for (n => line in card)
			{
				var first:Float = i * NightScene.PHRASE + 1, at:Float = first + n * 3;
				var a:Float = FlxEase.sineInOut(part(t, at - 0.6, at + 1)) * (1 - FlxEase.sineInOut(part(t, first + 10.4, first + 11.8)));
				line.visible = a > 0;
				line.alpha = a;
				line.y = (n == 0 ? 306 : 346) + (1 - part(t, first, first + 11.8)) * 9 - 4;
			}

		// los kanjis caen acelerando y tocan justo en su golpe
		for (i => spr in kanji)
		{
			var hit:Float = REVEAL + i;
			var k:Float = part(t, hit - 0.6, hit);
			spr.visible = k > 0;
			spr.alpha = Math.min(1, k * 1.6);
			var size:Float = k < 1 ? 1.9 - 0.95 * FlxEase.quadIn(k) : 1 - 0.05 * (1 - FlxEase.quadOut(part(t, hit, hit + 1)));
			spr.scale.set(size, size);
		}
		var l:Float = part(t, LOGO, LOGO + 3), y:Float = part(t, YEAR, YEAR + 3);
		logo.alpha = Math.min(1, l * 3);
		logo.x = LOGO_X + 46 * (1 - FlxEase.quartOut(l));
		year.alpha = Math.min(1, y * 3);
		year.x = YEAR_X + 46 * (1 - FlxEase.quartOut(y));
		press.visible = t >= END;
	}

	override function update(elapsed:Float)
	{
		if (scene == null)
		{
			super.update(elapsed);
			return;
		}

		var accept:Bool = FlxG.keys.justPressed.ENTER || controls.ACCEPT;
		#if mobile
		for (touch in FlxG.touches.list) if (touch.justPressed) accept = true;
		#end
		var gamepad:FlxGamepad = FlxG.gamepads.lastActive;
		if (gamepad != null && gamepad.justPressed.START) accept = true;

		if (playing) updateIntro(elapsed, accept);
		else if (leaving < 0)
		{
			if (entering < 1)
			{
				entering = Math.min(1, entering + elapsed * 2.2);
				slide(FlxEase.quartOut(entering));
			}
			blink += elapsed;
			press.alpha = entering * (0.62 + 0.38 * Math.cos(blink * 3.1));
			if (accept) confirm();
		}
		else updateLeaving(elapsed);

		super.update(elapsed);
	}

	function updateIntro(elapsed:Float, accept:Bool)
	{
		var last:Float = time;
		// manda la musica, pero su posicion avanza a saltos de 20 ms y `elapsed` pierde tiempo: se cuenta con el reloj del sistema y se le
		// ancla la musica poco a poco (o de golpe, tras un tiron). Nunca hacia atras; si no suena, se sigue contando
		var music:FlxSound = FlxG.sound.music;
		if (music != null && music.playing)
		{
			var now:Float = openfl.Lib.getTimer(), lead:Float = music.time - now;
			anchor = Math.abs(lead - anchor) > 60 ? lead : anchor + (lead - anchor) * Math.min(1, elapsed * 4);
			time = Math.max(last, NightScene.beatAt(now + anchor));
		}
		else time += elapsed * 1000 / NightScene.BEAT;
		if (skipHint != null) skipHint.alpha = 0.75 * part(time, 3, 7) * (1 - part(time, REVEAL - 1, REVEAL));

		if (accept && canSkip)
		{
			time = END;
			flash(0.8, 1.2);
			NightScene.gust = 0.7;
		}
		else
		{
			for (i in 0...4)
				if (crossed(last, REVEAL + i))
				{
					// destellan el primero y el ultimo: entre medias no da tiempo a que se apague
					if (i == 0) flash(0.6, 0.9);
					else if (i == 3) flash(0.35, 0.7);
					NightScene.gust = Math.max(NightScene.gust, i == 0 ? 1 : 0.6);
				}
			if (crossed(last, LOGO)) NightScene.gust = Math.max(NightScene.gust, 0.7);
		}
		show(time);

		if (time < END) return;
		playing = false;
		show(END);
		if (skipHint != null) skipHint.visible = false;
		if (FlxG.save.data.introSeen != true)
		{
			FlxG.save.data.introSeen = true;
			FlxG.save.flush();
		}
	}

	/** El reloj acaba de pasar por ese golpe. */
	inline function crossed(last:Float, beat:Float):Bool
		return last < beat && time >= beat;

	/** Destello: con las luces apagadas en las opciones, mucho mas suave. */
	function flash(strength:Float, duration:Float)
	{
		if (!ClientPrefs.data.flashing) strength *= 0.25;
		FlxG.camera.flash(FlxColor.fromRGBFloat(1, 0.93, 0.96, strength), duration, null, true);
	}

	function confirm()
	{
		leaving = 0;
		press.alpha = 1;
		flash(0.5, 0.9);
		NightScene.gust = 1.3;
		FlxG.sound.play(Paths.sound('touhou/menu_ok'), 0.7);
	}

	function updateLeaving(elapsed:Float)
	{
		leaving += elapsed;
		press.visible = leaving < 0.55 && (!ClientPrefs.data.flashing || Std.int(leaving / 0.06) % 2 == 0);
		slide(1 - FlxEase.cubeIn(FlxMath.bound((leaving - 0.45) / 0.45, 0, 1)));
		if (leaving < 0.95 || gone) return;

		gone = true;
		closedState = true;
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		MusicBeatState.switchState(new MainMenuState());
	}

	/** El titulo entra y sale por la izquierda: 0 = fuera, 1 = en su sitio. */
	function slide(k:Float)
	{
		for (i => spr in kanji)
		{
			spr.x = 96 - (70 + i * 22) * (1 - k);
			spr.alpha = k;
		}
		logo.x = LOGO_X - 110 * (1 - k);
		year.x = YEAR_X - 150 * (1 - k);
		logo.alpha = year.alpha = k;
	}
}