package states;

import flixel.effects.FlxFlicker;
import flixel.text.FlxText.FlxTextAlign;
import lime.app.Application;
import objects.NightScene;
import objects.NightText;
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
 * Menu principal al estilo de los de Touhou (14/12/2026), en la misma noche que la portada: la lista en escalera a la izquierda y,
 * a la derecha, sobre la luna, una vision de lo que hay en cada opcion (Visions).
 */
class MainMenuState extends MusicBeatState
{
	public static var psychEngineVersion:String = '1.0.4'; // This is also used for Discord RPC
	public static var curSelected:Int = 0;

	static final OPTIONS:Array<MenuOption> = [
		{id: 'story_mode', name: 'Story Mode', about: 'Explore the map, world by world', visions: ['world1', 'world12', 'world4', 'world9', 'world8']},
		{id: 'freeplay', name: 'Freeplay', about: 'Play any song you have unlocked', visions: ['song1', 'song2', 'song3', 'song4']},
		{id: 'codes', name: 'Codes', about: 'Type a code and see what happens', visions: ['codes']}, // pantalla de codigos (CodesState)
		{id: 'extras', name: 'Extras', about: 'Danmaku stages and other minigames', visions: ['extras1', 'extras2', 'extras3']}, // minijuegos (ExtrasState)
		#if ACHIEVEMENTS_ALLOWED {id: 'achievements', name: 'Achievements', about: 'Everything you have earned so far', visions: ['achievements']}, #end
		#if MODS_ALLOWED {id: 'mods', name: 'Mods', about: 'Turn your mods on and off', visions: ['mods']}, #end
		{id: 'credits', name: 'Credits', about: 'The people behind all this', visions: ['credits']},
		{id: 'options', name: 'Options', about: 'Controls, graphics and gameplay', visions: ['options']}
	];
	static inline var LIST_X:Float = 74;
	static inline var LIST_Y:Float = 126;
	static inline var STEP_X:Float = 11;
	static inline var STEP_Y:Float = 59;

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

	var scene:NightScene;
	var visions:Visions;
	var streak:FlxSprite;
	var about:NightText;
	var dim:Array<NightText> = []; // cada opcion va dos veces: apagada y encendida
	var lit:Array<NightText> = [];
	var glow:Array<Float> = []; // 0 = apagada, 1 = encendida
	var extra:Array<FlxSprite> = []; // logo y version: solo se desvanecen

	var arrived:Float = 0; // 0 a 1: la lista entra
	var leaving:Float = -1; // segundos desde que se sale
	var chosen:Int = -1;
	var selectedSomethin:Bool = false;
	var aboutAge:Float = 0;
	var timeNotMoving:Float = 0;

	override function create()
	{
		if (Paths.freeOnNextMenu) Paths.clearAllMemory(); // al volver de una cancion (16/12/2026)
		ensureMenuMusic();
		// desde la portada y los logros se entra sin fundido (el fondo sigue); desde lo demas, con el encuadre ya puesto
		if (!FlxTransitionableState.skipNextTransOut) NightScene.snapToMenu();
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
		curSelected = FlxMath.wrap(curSelected, 0, OPTIONS.length - 1);

		add(scene = new NightScene(true));
		scene.inside.add(visions = new Visions(NightScene.MOON_X + 6, NightScene.MOON_Y));

		add(streak = new FlxSprite().loadGraphic(Paths.image('nightmenu/streak')));
		streak.antialiasing = ClientPrefs.data.antialiasing;
		streak.y = LIST_Y + curSelected * STEP_Y - 8;

		var logo:FlxSprite = new FlxSprite(44, 30).loadGraphic(Paths.image('nightmenu/logo'));
		logo.setGraphicSize(Std.int(logo.width * 0.76));
		var year:FlxSprite = new FlxSprite(104, 71).loadGraphic(Paths.image('nightmenu/year'));
		year.setGraphicSize(Std.int(year.width * 0.72));
		for (spr in [logo, year])
		{
			spr.updateHitbox();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			add(spr);
			extra.push(spr);
		}

		for (i => option in OPTIONS)
		{
			dim.push(new NightText(0, 0, option.name, 40, NightText.BOLD, 0xFFCDB9E2));
			lit.push(new NightText(0, 0, option.name, 40, NightText.BOLD, FlxColor.WHITE, 0xFFFF5F98));
			glow.push(i == curSelected ? 1 : 0);
			add(dim[i]);
			add(lit[i]);
		}

		add(about = new NightText(NightScene.MOON_X - 344, 628, OPTIONS[curSelected].about, 27, NightText.ITALIC, 0xFFFFE3EE, NightText.SHADE, 3, 700, CENTER));
		var version:NightText = new NightText(22, FlxG.height - 34, 'Psych Engine v$psychEngineVersion   ~   Friday Night Funkin\' v${Application.current.meta.get('version')}', 16,
			NightText.ITALIC, 0xFFCDB9E2, NightText.SHADE, 1);
		add(version);
		extra.push(version);

		visions.show(OPTIONS[curSelected].visions);
		place(0);

		#if ACHIEVEMENTS_ALLOWED
		// Unlocks "Freaky on a Friday Night" achievement if it's a Friday and between 18:00 PM and 23:59 PM
		var leDate = Date.now();
		if (leDate.getDay() == 5 && leDate.getHours() >= 18)
			Achievements.unlock('friday_night_play');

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
		if (FlxG.sound.music.volume < 0.8)
			FlxG.sound.music.volume = Math.min(FlxG.sound.music.volume + 0.5 * elapsed, 0.8);

		if (!selectedSomethin)
		{
			if (controls.UI_UP_P) changeItem(-1);
			if (controls.UI_DOWN_P) changeItem(1);
			if (controls.UI_LEFT_P) visions.turn(-1);
			if (controls.UI_RIGHT_P) visions.turn(1);

			var clicked:Bool = updateMouse(elapsed);
			if (controls.BACK) goBack();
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

		if (leaving >= 0) leaving += elapsed;
		arrived = Math.min(1, arrived + elapsed * 1.3);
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
		about.text = OPTIONS[curSelected].about;
		aboutAge = 0;
	}

	/** Coloca la lista: entra y sale por la izquierda, en escalera, y la elegida se adelanta. */
	function place(elapsed:Float)
	{
		var out:Float = leaving < 0 ? 0 : FlxEase.cubeIn(Math.min(1, leaving / 0.36));
		var here:Float = FlxEase.quartOut(arrived) * (1 - out);
		// al elegir una opcion, las demas se van
		var others:Float = chosen < 0 ? 1 : Math.max(0, 1 - visionsTime / 0.4);
		if (chosen >= 0) visionsTime += elapsed;

		for (i in 0...OPTIONS.length)
		{
			glow[i] = FlxMath.lerp(i == curSelected ? 1 : 0, glow[i], Math.exp(-elapsed * 16));
			var late:Float = FlxEase.quartOut(FlxMath.bound(arrived * 1.7 - i * 0.09, 0, 1)) * (1 - out);
			var alpha:Float = late * (i == chosen ? 1 : others);
			for (text in [dim[i], lit[i]]) text.setPosition(LIST_X + i * STEP_X + glow[i] * 18 - 130 * (1 - late), LIST_Y + i * STEP_Y);
			dim[i].alpha = alpha * (1 - glow[i]);
			lit[i].alpha = alpha * glow[i];
		}
		streak.setPosition(LIST_X + curSelected * STEP_X - 52 - 200 * (1 - here), FlxMath.lerp(LIST_Y + curSelected * STEP_Y - 8, streak.y, Math.exp(-elapsed * 18)));
		streak.alpha = here * (0.86 + 0.14 * NightScene.pulse());
		for (spr in extra) spr.alpha = here * others * (spr == extra[2] ? 0.7 : 1);

		visions.presence = here;
		about.alpha = here * others * Math.min(1, aboutAge / 0.35);
	}

	var visionsTime:Float = 0; // segundos desde que se eligio

	function goBack()
	{
		selectedSomethin = true;
		FlxG.mouse.visible = false;
		FlxG.sound.play(Paths.sound('touhou/menu_cancel'));
		leaving = 0;
		scene.menu = false;
		NightScene.gust = 0.5;
		new FlxTimer().start(0.4, function(_) seamless(new TitleState()));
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
		selectedSomethin = true;
		FlxG.mouse.visible = false;
		FlxG.sound.play(Paths.sound('touhou/menu_ok'));
		chosen = curSelected;
		NightScene.gust = 1;

		var option:String = OPTIONS[curSelected].id;
		if (option == 'achievements')
		{
			// misma noche: la lista se aparta y entra la otra
			FlxFlicker.flicker(lit[chosen], 0.45, 0.06, true, false, function(_)
			{
				leaving = 0;
				new FlxTimer().start(0.36, function(_) open(option));
			});
			return;
		}
		visions.enter();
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
					// recien abierto el juego, BF sale del inicio del primer mundo; si se
					// salio del mapa con ESC, vuelve al mismo mapa y nodo
					if (!OverworldState.menuFromMap) OverworldState.reset();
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
			#if ACHIEVEMENTS_ALLOWED
			case 'achievements':
				seamless(new AchievementsMenuState());
			#end
			#if MODS_ALLOWED
			case 'mods':
				MusicBeatState.switchState(new ModsMenuState());
			#end
			case 'credits':
				MusicBeatState.switchState(new CreditsState());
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