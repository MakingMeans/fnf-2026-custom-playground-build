package states;

import flixel.input.keyboard.FlxKey;
import flixel.input.gamepad.FlxGamepad;
import flixel.text.FlxText;
import backend.MenuBeat;
import objects.HakureiBackground;
import objects.HakureiStyle;
import states.StoryMenuState;
import states.MainMenuState;

/** Una linea de un letrero de la intro: se escribe a maquina desde su golpe. */
private typedef Line =
{
	text:FlxText,
	full:String,
	first:Float, // el golpe que abre su letrero
	at:Float // el golpe en el que empieza ella
}

/**
 * Intro y portada, al estilo de las de Hakurei II (18/12/2026; la noche de Touhou del 14/12 quedo atras). La intro dura 21,8 s y va contada
 * en golpes de freakyMenu (ver MenuBeat): un letrero a maquina por frase de la musica, sobre negro, mientras el fondo va asomando. Cuando
 * entra la melodia (19,87 s) caen los cuatro kanjis del titulo, dos por golpe; un compas despues, destello: el logo entra desde la izquierda
 * y los kanjis se recogen debajo. Todo el titulo sale en dos segundos (a el, en cuatro y medio, se le hacia lento). La primera vez se ve entera; una vez vista (`introSeen` en la partida), ENTER la salta.
 *
 * Todo lo que se ve sale de un solo reloj (`show(t)`), asi que saltarla es ponerlo al final. Viniendo del menu no hay intro. Al menu se pasa (y
 * se vuelve) sin fundido: el fondo es el mismo y el logo viaja de una pantalla a la otra. Spec: docs/specs/title-and-menu.md.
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

	/** Uno por frase de la musica: la primera linea al abrirla y la segunda, en rosa, en el primer cambio de acorde, un compas despues. */
	static final CARDS:Array<Array<String>> = [
		["Friday Night Funkin'", "by the Funkin' Crew"],
		['Music from the Touhou Project', 'by ZUN'],
		['They say that on Friday nights', 'the moon comes down to listen'],
		['And whoever holds the microphone', 'must sing until it goes down']
	];
	/** Letras por golpe: una cada 0,03 s, como el aviso de Hakurei II. */
	static inline var TYPING:Float = MenuBeat.BEAT / 30;
	/** La melodia entra al abrir la quinta frase: cae el primer kanji, y los otros detras, cada medio golpe. */
	static inline var REVEAL:Float = 4 * MenuBeat.PHRASE + 1;
	static inline var KANJI_STEP:Float = 0.5;
	/** El titulo va en el siguiente cambio de acorde, un compas despues; la fecha, medio golpe detras, y "Press Enter", dos. */
	static inline var LOGO:Float = REVEAL + 3;
	static inline var YEAR:Float = LOGO + 0.5;
	static inline var END:Float = LOGO + 2;
	/** Lo oscuro que esta el fondo desde cada golpe: negro al empezar y, al final, como en el menu. */
	static final SHADES:Array<Array<Float>> = [[13, 0.85], [25, 0.6], [37, 0.35], [REVEAL, 0.2]];
	/** Donde queda el logo: de aqui se lo lleva el menu a su esquina. */
	public static inline var LOGO_X:Float = 343;
	public static inline var LOGO_Y:Float = 250;
	/** Lo que encogen los kanjis al recogerse debajo del logo. */
	static inline var KANJI_SMALL:Float = 0.32;

	var background:HakureiBackground;
	var lines:Array<Line> = [];
	var kanji:Array<FlxSprite> = [];
	var logo:Array<FlxText> = [];
	var press:FlxText;
	var skipHint:FlxText;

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
		if (!initialized) Paths.clearStoredMemory(); // volviendo del menu, no: se notaria el corte
		super.create();
		if (!initialized) Paths.clearUnusedMemory();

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
		// antes que nada: el juego toca el PC, y se acepta o se cierra (backend/Mischief)
		if (!initialized && NoticeState.due())
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new NoticeState());
			return;
		}
		// alguien ha movido o borrado los archivos de los personajes (backend/CharacterFiles): charlan en vez de la intro. Va antes que una visita de Raymond,
		// que ese dia ya no sale (el usuario, 30/12/2026), pero no antes de su primera sesion ni de lo que se quedo a medias
		var moved:String = !initialized && backend.Raymond.justVisiting() ? backend.CharacterFiles.arrival() : null;
		// la primera sesion con Raymond, o una visita suya: despues vuelve aqui (backend/Raymond)
		if (!initialized && moved == null && backend.Raymond.due())
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(backend.RaymondFinale.scene0(backend.Raymond.firstScene()));
			return;
		}

		if (moved == null && !initialized) moved = backend.CharacterFiles.arrival();
		if (moved != null)
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new FileChatState(moved));
			return;
		}

		persistentUpdate = persistentDraw = true;
		Conductor.bpm = 154;

		add(background = new HakureiBackground(0.2, true));
		for (i in 0...4)
		{
			var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('nightmenu/kanji$i'));
			spr.antialiasing = ClientPrefs.data.antialiasing;
			kanji.push(spr);
			add(spr);
		}
		for (text in logo = HakureiStyle.logo()) add(text);
		add(press = HakureiStyle.text(0, 596, FlxG.width, 'Press Enter', 24, HakureiStyle.LIGHT));
		press.alignment = CENTER;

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
			for (i => card in CARDS)
				for (n => full in card)
				{
					var text:FlxText = HakureiStyle.text(0, 300 + n * 46, 0, full, 34, n == 0 ? FlxColor.WHITE : HakureiStyle.PINK);
					text.x = (FlxG.width - text.width) / 2; // quieto en su sitio final: las letras salen de izquierda a derecha
					var first:Float = i * MenuBeat.PHRASE + 1;
					lines.push({text: text, full: full, first: first, at: first + n * 3});
					add(text);
				}
			if (canSkip)
			{
				add(skipHint = HakureiStyle.text(0, FlxG.height - 30, FlxG.width - 22, '', 15, HakureiStyle.LIGHT));
				skipHint.alignment = RIGHT;
				HakureiStyle.setMarkup(skipHint, '#enter# skip');
				skipHint.alpha = 0;
			}
			// desde el principio, con todo cargado y a su volumen: los primeros golpes ya cuentan
			FlxG.sound.playMusic(Paths.music('freakyMenu'), 0.7);
			if (startAt > 0) FlxG.sound.music.time = startAt * 1000;
			time = MenuBeat.at(startAt * 1000);
			show(time);
		}
	}

	/** Avance de 0 a 1 entre dos golpes. */
	inline static function part(t:Float, from:Float, to:Float):Float
		return FlxMath.bound((t - from) / (to - from), 0, 1);

	/** Pone todo como va en el golpe `t` de la intro (END o mas = la portada ya montada). */
	function show(t:Float)
	{
		var shade:Float = 1;
		for (step in SHADES) shade = FlxMath.lerp(shade, step[1], FlxEase.sineInOut(part(t, step[0], step[0] == REVEAL ? END : step[0] + 5)));
		background.put(shade);

		for (line in lines)
		{
			var count:Int = Std.int(FlxMath.bound((t - line.at) * TYPING + 1, 0, line.full.length));
			line.text.visible = t >= line.at && t < line.first + 11.8;
			if (!line.text.visible) continue;
			HakureiStyle.setText(line.text, line.full.substr(0, count));
			line.text.alpha = 1 - FlxEase.sineInOut(part(t, line.first + 10.4, line.first + 11.8));
		}

		// los kanjis caen acelerando y tocan justo en su golpe; con el logo, se recogen debajo
		var small:Float = FlxEase.expoOut(part(t, LOGO, LOGO + 1.8));
		for (i => spr in kanji)
		{
			var hit:Float = REVEAL + i * KANJI_STEP;
			var k:Float = part(t, hit - 0.5, hit);
			spr.visible = k > 0;
			spr.alpha = Math.min(1, k * 1.6);
			var size:Float = k < 1 ? 1.9 - 0.95 * FlxEase.quadIn(k) : 1 - 0.05 * (1 - FlxEase.quadOut(part(t, hit, hit + 1)));
			size = FlxMath.lerp(size, KANJI_SMALL, small);
			spr.scale.set(size, size);
			spr.setPosition(FlxMath.lerp(310 + i * 220, LOGO_X + 32 + i * 78, small) - spr.frameWidth / 2, FlxMath.lerp(320, LOGO_Y + 142, small) - spr.frameHeight / 2);
		}

		// el logo entra desde muy a la izquierda y se pasa un poco, como en Hakurei II
		for (i => text in logo)
		{
			var from:Float = i == 0 ? LOGO : YEAR;
			text.visible = t >= from;
			text.setPosition(FlxMath.lerp(-1000, LOGO_X, FlxEase.backOut(part(t, from, from + 1.4))), LOGO_Y + i * HakureiStyle.LOGO_STEP);
		}
		press.visible = t >= END;
	}

	override function update(elapsed:Float)
	{
		if (background == null)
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
				for (spr in kanji) spr.alpha = FlxEase.quartOut(entering);
			}
			blink += elapsed;
			press.alpha = entering * (0.6 + 0.4 * Math.cos(blink * 3.1));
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
			time = Math.max(last, MenuBeat.at(now + anchor));
		}
		else time += elapsed * 1000 / MenuBeat.BEAT;
		if (skipHint != null) skipHint.alpha = 0.75 * part(time, 3, 7) * (1 - part(time, REVEAL - 1, REVEAL));

		if (accept && canSkip)
		{
			time = END;
			flash(0.8, 1);
		}
		else
		{
			// destellan el primer kanji (entre medias no da tiempo a que se apague) y, mas fuerte, el logo
			if (crossed(last, REVEAL)) flash(0.6, 0.9);
			if (crossed(last, LOGO)) flash(0.85, 0.8);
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
		FlxG.sound.play(Paths.sound('touhou/menu_ok'), 0.7);
	}

	/** "Press Enter" parpadea, los kanjis se van y, con el logo quieto en su sitio, sigue el menu: se lo lleva a su esquina. */
	function updateLeaving(elapsed:Float)
	{
		leaving += elapsed;
		press.alpha = 1;
		press.visible = leaving < 0.45 && (!ClientPrefs.data.flashing || Std.int(leaving / 0.06) % 2 == 0);
		for (i => spr in kanji) spr.alpha = 1 - FlxEase.cubeIn(FlxMath.bound((leaving - 0.12 - i * 0.04) / 0.22, 0, 1));
		if (leaving < 0.5 || gone) return;

		gone = true;
		closedState = true;
		// sin fundido: mismo fondo
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		MainMenuState.fromTitle = true;
		MusicBeatState.switchState(new MainMenuState());
	}
}
