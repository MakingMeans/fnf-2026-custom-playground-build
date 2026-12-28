package states;

import flixel.effects.FlxFlicker;
import backend.MenuBeat;
import flixel.text.FlxText;
import objects.HakureiBackground;
import objects.HakureiStyle;
import objects.Visions;
import states.editors.MasterEditorMenu;
import options.OptionsState;

private typedef MenuOption =
{
	id:String,
	name:String,
	about:String,
	visions:Array<String> // images/nightmenu/visions: si hay varias, se van turnando
}

/**
 * Menu principal al estilo de Hakurei II (18/12/2026; el de Touhou del 14/12 quedo atras): el fondo y las letras del Freeplay, la lista
 * grande a la izquierda y, a la derecha, dentro del anillo de la luna, una vision de lo que hay en cada opcion (Visions).
 * A la portada y a los logros se pasa sin fundido (mismo fondo): el logo viaja del centro de la portada a su esquina, y las opciones entran
 * detras, una a una, como en Hakurei II. Spec: docs/specs/title-and-menu.md; maquetas en .claude/maquetas-menus-hk/ (local).
 */
class MainMenuState extends MusicBeatState
{
	public static var psychEngineVersion:String = '1.0.4'; // This is also used for Discord RPC
	public static var curSelected:Int = 0;

	static final ALL:Array<MenuOption> = [
		{id: 'story_mode', name: 'Story Mode', about: 'Explore the map, world by world', visions: ['world1', 'world1x', 'world2x', 'world3x', 'world12']},
		{id: 'freeplay', name: 'Freeplay', about: 'Play any song you have unlocked', visions: ['song1', 'song2', 'song3', 'song4']},
		{id: 'codes', name: 'Codes', about: 'Type a code and see what happens', visions: ['codes']}, // pantalla de codigos (CodesState)
		{id: 'extras', name: 'Danmakus', about: 'Every castle battle you have seen', visions: ['extras1', 'extras2', 'extras3']}, // minijuegos (ExtrasState)
		{id: 'platforming', name: 'Platforming', about: 'Every platform level you have beaten', visions: ['platform1', 'platform2', 'platform3']}, // PlatformListState (el usuario, 27/12/2026)
		#if ACHIEVEMENTS_ALLOWED {id: 'achievements', name: 'Achievements', about: 'Everything you have earned so far', visions: ['achievements']}, #end
		// sin Mods (18/12/2026): la pantalla de mods de Psych ya no sale en el menu
		// escondida hasta ver un final (24/12/2026); se elige entre los estilos que hay (CreditsMenuState)
		{id: 'credits', name: 'Credits', about: 'The people behind all this', visions: ['credits1', 'credits2', 'credits3']},
		{id: 'options', name: 'Options', about: 'Controls, graphics and gameplay', visions: ['options']},
		{id: 'exit', name: 'Exit', about: 'Close the game', visions: ['exit1']} // pregunta antes (ExitSubState); con ESC, lo mismo (el usuario, 25/12/2026)
	];
	/** Las que se ven ahora: CREDITS no sale, ni deja hueco, hasta ver uno de los finales. */
	static var OPTIONS:Array<MenuOption> = ALL;
	static inline var LIST_X:Float = 55;
	static inline var LIST_Y:Float = 182;
	/** De una opcion a la siguiente: con CREDITS son nueve y se juntan para caber. */
	static var STEP_Y(get, never):Float;
	static inline function get_STEP_Y():Float
		return OPTIONS.length > 8 ? 56 : 62;
	static inline var LOGO_X:Float = 45;
	static inline var LOGO_Y:Float = 26;
	/** Centro del anillo, y de la vision que va dentro. */
	static inline var RING_X:Float = 870;
	static inline var RING_Y:Float = 330;
	static inline var RING_ALPHA:Float = 0.95;

	/** La portada lo pone al pasar aqui: el logo sale de donde ella lo dejo. */
	public static var fromTitle:Bool = false;

	static var showOutdatedWarning:Bool = true;

	/**
	 * Pone la musica del menu (freakyMenu) si la que suena es otra o no suena nada: al volver del mapa, de los
	 * codigos, del minijuego... (05/12/2026). Si ya suena, no la reinicia. `fadeIn`: sube sola en 1 s (el menu
	 * principal ya la sube en su update).
	 */
	public static function ensureMenuMusic(fadeIn:Bool = false)
	{
		ensureMusic('freakyMenu', fadeIn);
	}

	/** Lo mismo con cualquier musica de menu (la de las opciones es otra: OptionsState.ensureMusic). */
	public static function ensureMusic(key:String, fadeIn:Bool = false)
	{
		var music = Paths.music(key);
		@:privateAccess
		if (FlxG.sound.music != null && FlxG.sound.music.playing && FlxG.sound.music._sound == music) return;
		FlxG.sound.playMusic(music, 0);
		if (fadeIn) FlxG.sound.music.fadeIn(1, 0, 0.7);
	}

	var visions:Visions;
	var ring:FlxSprite;
	var about:FlxText;
	var dim:Array<FlxText> = []; // cada opcion va dos veces: en blanco y en rosa (elegida)
	var lit:Array<FlxText> = [];
	var glow:Array<Float> = []; // 0 = blanca, 1 = rosa
	var logo:Array<FlxText> = [];

	/** Como se llega: 0 sin mas (detras de un fundido), 1 desde la portada, 2 desde los logros. */
	var arrival:Int = 0;
	var clock:Float = 0;
	var leaving:Float = -1; // segundos desde que se sale sin fundido (a los logros)
	var chosen:Int = -1;
	var chosenTime:Float = 0;
	var selectedSomethin:Bool = false;
	var aboutAge:Float = 0;
	var timeNotMoving:Float = 0;

	override function create()
	{
		if (Paths.freeOnNextMenu) Paths.clearAllMemory(); // al volver de una cancion (16/12/2026)
		ensureMenuMusic();
		var seamless:Bool = FlxTransitionableState.skipNextTransOut; // super.create() lo borra
		arrival = fromTitle ? 1 : seamless ? 2 : 0;
		fromTitle = false;
		super.create();

		#if MODS_ALLOWED
		Mods.pushGlobalMods();
		#end
		Mods.loadTopMod();

		#if DISCORD_ALLOWED
		// Updating Discord Rich Presence
		DiscordClient.changePresence("In the Menus", null);
		#end

		persistentUpdate = persistentDraw = true;
		OPTIONS = ALL.filter(option -> option.id != 'credits' || CreditsMenuState.unlocked());
		OPTIONS[OPTIONS.length - 1].visions = [backend.Raymond.phase >= backend.Raymond.DONE ? 'exit2' : 'exit1']; // ella ya espera ahi
		curSelected = FlxMath.wrap(curSelected, 0, OPTIONS.length - 1);

		add(new HakureiBackground(0.2, arrival != 0));
		// el anillo de la luna y, dentro, la vision
		add(ring = new FlxSprite().loadGraphic(Paths.image('nightmenu/ring')));
		ring.antialiasing = ClientPrefs.data.antialiasing;
		ring.color = 0xFFFFD4F2;
		ring.setPosition(RING_X - ring.frameWidth / 2, RING_Y - ring.frameHeight / 2);
		add(visions = new Visions(RING_X, RING_Y));

		for (text in logo = HakureiStyle.logo()) add(text);

		for (i => option in OPTIONS)
		{
			dim.push(HakureiStyle.text(0, LIST_Y + i * STEP_Y, 0, option.name, 44, FlxColor.WHITE));
			lit.push(HakureiStyle.text(0, LIST_Y + i * STEP_Y, 0, option.name, 44, HakureiStyle.PINK));
			glow.push(i == curSelected ? 1 : 0);
			add(dim[i]);
			add(lit[i]);
		}

		add(about = HakureiStyle.text(RING_X - 340, 636, 680, '', 20, HakureiStyle.LIGHT));
		about.alignment = CENTER;
		HakureiStyle.setText(about, OPTIONS[curSelected].about);

		visions.show(OPTIONS[curSelected].visions);
		place(0);

		#if ACHIEVEMENTS_ALLOWED
		// Unlocks "Freaky on a Friday Night" achievement if it's a Friday and between 18:00 PM and 23:59 PM
		var leDate = Date.now();
		if (leDate.getDay() == 5 && leDate.getHours() >= 18)
			Achievements.unlock('friday_night_play');
		if (backend.Raymond.phase == backend.Raymond.DONE) Achievements.unlock('raymond_met'); // acabada su primera sesion, ya con todo el menu

		#if MODS_ALLOWED
		Achievements.reloadList();
		#end
		#end

		#if CHECK_FOR_UPDATES
		if (showOutdatedWarning && ClientPrefs.data.checkForUpdates && substates.OutdatedSubState.updateVersion != psychEngineVersion) {
			persistentUpdate = false;
			showOutdatedWarning = false;
			openSubState(new substates.OutdatedSubState());
		}
		#end
	}

	override function update(elapsed:Float)
	{
		// con la despedida de Raymond delante, la musica se queda callada (substates/ExitSubState)
		if (FlxG.sound.music.volume < 0.8 && !substates.ExitSubState.leaving)
			FlxG.sound.music.volume = Math.min(FlxG.sound.music.volume + 0.5 * elapsed, 0.8);

		if (!selectedSomethin)
		{
			if (controls.UI_UP_P) changeItem(-1);
			if (controls.UI_DOWN_P) changeItem(1);
			if (controls.UI_LEFT_P) visions.turn(-1);
			if (controls.UI_RIGHT_P) visions.turn(1);

			var clicked:Bool = updateMouse(elapsed);
			if (controls.BACK) askExit();
			else if (controls.ACCEPT || clicked) accept();
			#if desktop
			else if (controls.justPressed('debug_1'))
			{
				selectedSomethin = true;
				FlxG.mouse.visible = false;
				MusicBeatState.switchState(new MasterEditorMenu());
			}
			#end
		}

		clock += elapsed;
		if (leaving >= 0) leaving += elapsed;
		if (chosen >= 0) chosenTime += elapsed;
		aboutAge += elapsed;
		place(elapsed);
		super.update(elapsed);
	}

	/** El raton, si se mueve, elige la opcion que tiene debajo. Devuelve si ha pulsado sobre una. */
	function updateMouse(elapsed:Float):Bool
	{
		if (FlxG.mouse.wheel != 0) changeItem(FlxG.mouse.wheel > 0 ? -1 : 1);

		var moved:Bool = FlxG.mouse.deltaScreenX != 0 || FlxG.mouse.deltaScreenY != 0; // FlxG.mouse.justMoved no es fiable
		if (!moved && !FlxG.mouse.justPressed)
		{
			timeNotMoving += elapsed;
			if (timeNotMoving > 2) FlxG.mouse.visible = false;
			return false;
		}
		FlxG.mouse.visible = true;
		timeNotMoving = 0;
		for (i => item in lit)
		{
			if (!FlxG.mouse.overlaps(item)) continue;
			if (i != curSelected) changeItem(i - curSelected);
			return FlxG.mouse.justPressed;
		}
		return false;
	}

	function changeItem(change:Int)
	{
		curSelected = FlxMath.wrap(curSelected + change, 0, OPTIONS.length - 1);
		FlxG.sound.play(Paths.sound('touhou/menu_select'));
		visions.show(OPTIONS[curSelected].visions);
		HakureiStyle.setText(about, OPTIONS[curSelected].about);
		aboutAge = 0;
	}

	/** Avance de 0 a 1 entre dos segundos de la llegada. */
	inline static function part(t:Float, from:Float, to:Float):Float
		return FlxMath.bound((t - from) / (to - from), 0, 1);

	/**
	 * Coloca todo. Llegada desde la portada: el logo va de su sitio alli a la esquina y las opciones entran detras desde muy a la izquierda,
	 * una cada 0,1 s (como en Hakurei II), mientras crece el anillo; desde los logros, todo por la izquierda y mas corto.
	 */
	function place(elapsed:Float)
	{
		var t:Float = arrival == 0 ? 99 : clock, title:Bool = arrival == 1;
		var out:Float = leaving < 0 ? 0 : FlxEase.cubeIn(Math.min(1, leaving / 0.36));
		// al elegir una opcion, las demas se van
		var others:Float = chosen < 0 ? 1 : Math.max(0, 1 - chosenTime / 0.4);

		// 0 = el logo en su esquina; 1 = donde lo tiene la portada
		var far:Float = title ? 1 - FlxEase.cubeInOut(part(t, 0, 0.6)) : 0;
		var aside:Float = title ? 0 : -300 * (1 - FlxEase.expoOut(part(t, 0, 0.4)));
		aside -= 300 * out;
		for (i => text in logo)
		{
			text.setPosition(FlxMath.lerp(LOGO_X, TitleState.LOGO_X, far) + aside, FlxMath.lerp(LOGO_Y, TitleState.LOGO_Y, far) + i * HakureiStyle.LOGO_STEP);
			text.alpha = (title ? 1 : part(t, 0, 0.13)) * others * (1 - out);
		}

		for (i in 0...OPTIONS.length)
		{
			glow[i] = FlxMath.lerp(i == curSelected ? 1 : 0, glow[i], Math.exp(-elapsed * 16));
			var start:Float = title ? 0.15 + i * 0.1 : 0.05 + i * 0.05;
			var late:Float = FlxEase.expoOut(part(t, start, start + (title ? 0.5 : 0.35)));
			var alpha:Float = Math.min(1, late * 2) * (i == chosen ? 1 : others) * (1 - out);
			var x:Float = LIST_X + 25 * glow[i] - (title ? 500 : 300) * (1 - late) - (300 + i * 40) * out;
			dim[i].x = lit[i].x = x;
			dim[i].alpha = alpha * 0.6 * (1 - glow[i]);
			lit[i].alpha = alpha * glow[i];
		}

		var here:Float = FlxEase.quartOut(part(t, title ? 0.2 : 0.05, title ? 0.9 : 0.45)) * (1 - out);
		var beat:Float = MenuBeat.pulse();
		ring.angle = clock * 7;
		ring.scale.set(1, 1);
		ring.scale.scale(0.86 + 0.14 * here + beat * 0.008);
		ring.alpha = RING_ALPHA * here * others * (0.85 + 0.15 * beat);
		visions.presence = here * others;
		about.alpha = here * others * Math.min(1, aboutAge / 0.35);
	}

	/** ESC o la opcion EXIT: el menu sigue detras mientras pregunta. */
	function askExit()
	{
		selectedSomethin = true;
		FlxG.sound.play(Paths.sound('touhou/menu_select'));
		openSubState(new substates.ExitSubState(() -> selectedSomethin = false));
	}

	/** Cambio de pantalla sin fundido: la siguiente tiene el mismo fondo. */
	static function seamless(next:flixel.FlxState)
	{
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		MusicBeatState.switchState(next);
	}

	function accept()
	{
		if (OPTIONS[curSelected].id == 'exit')
		{
			askExit();
			return;
		}
		selectedSomethin = true;
		FlxG.mouse.visible = false;
		FlxG.sound.play(Paths.sound('touhou/menu_ok'));
		chosen = curSelected;

		var option:String = OPTIONS[curSelected].id;
		if (option == 'achievements')
		{
			// mismo fondo: el menu se aparta y entran los logros
			FlxFlicker.flicker(lit[chosen], 0.45, 0.06, true, false, function(_)
			{
				leaving = 0;
				new FlxTimer().start(0.36, function(_) open(option));
			});
			return;
		}
		FlxFlicker.flicker(lit[chosen], 1, 0.06, false, false, function(_) open(option));
	}

	function open(option:String)
	{
		switch (option)
		{
			case 'story_mode':
				// el modo historia es el overworld (el menu de semanas, si no hay mundo)
				if (backend.OverworldData.exists(backend.OverworldData.DEFAULT_WORLD))
				{
					// recien abierto el juego, BF sale donde se quedo la ultima vez (19/12/2026; si no hay sitio guardado, del
					// inicio del primer mundo); si se salio del mapa con ESC, vuelve al mismo mapa y nodo
					if (!OverworldState.menuFromMap)
					{
						OverworldState.reset();
						OverworldState.restorePosition();
					}
					OverworldState.menuFromMap = false;
					MusicBeatState.switchState(new OverworldState());
				}
				else MusicBeatState.switchState(new StoryMenuState());
			case 'freeplay':
				MusicBeatState.switchState(new FreeplayState());
			case 'codes':
				MusicBeatState.switchState(new CodesState());
			case 'extras':
				MusicBeatState.switchState(new ExtrasState());
			case 'platforming':
				MusicBeatState.switchState(new PlatformListState());
			#if ACHIEVEMENTS_ALLOWED
			case 'achievements':
				seamless(new AchievementsMenuState());
			#end
			case 'credits':
				MusicBeatState.switchState(new CreditsMenuState());
			case 'options':
				MusicBeatState.switchState(new OptionsState());
				OptionsState.onPlayState = false;
				if (PlayState.SONG != null)
				{
					PlayState.SONG.arrowSkin = null;
					PlayState.SONG.splashSkin = null;
					PlayState.stageUI = 'normal';
				}
		}
	}
}