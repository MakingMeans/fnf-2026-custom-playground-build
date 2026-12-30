package backend;

import flixel.util.FlxSave;
import flixel.input.keyboard.FlxKey;
import flixel.input.gamepad.FlxGamepadInputID;

import states.TitleState;

// Add a variable here and it will get automatically saved
@:structInit class SaveVariables {
	public var downScroll:Bool = false;
	public var middleScroll:Bool = false;
	public var opponentStrums:Bool = true;
	public var showFPS:Bool = false; // pisa los titulos de los menus: apagado de fabrica (el, 26/12/2026)
	public var flashing:Bool = true;
	/** Oscurece solo el fondo del campo del danmaku (0, 0,25 o 0,5): ayuda a ver las balas sobre fondos claros (22/12/2026, ajuste «Danmaku Background Dim»). */
	public var danmakuDim:Float = 0;
	public var autoPause:Bool = true;
	public var antialiasing:Bool = true;
	public var noteSkin:String = 'Default';
	public var splashSkin:String = 'Psych';
	public var splashAlpha:Float = 0.6;
	public var lowQuality:Bool = false;
	public var shaders:Bool = true;
	public var cacheOnGPU:Bool = true; // GPU Caching made by Raltyro (encendida por defecto desde el 16/12/2026)
	/**
	 * Marca que el `cacheOnGPU` guardado ya se eligio con la opcion encendida por defecto. Una partida sin ella lo guardo apagado
	 * por el defecto de antes: se lee encendido hasta que el jugador guarde las opciones (16/12/2026).
	 */
	public var cacheOnGPUDefaultOn:Bool = true;
	/** Una partida de antes del 26/12/2026 llevaba el contador de FPS encendido de fabrica: la primera vez se lee apagado. */
	public var fpsDefaultOff:Bool = true;
	public var framerate:Int = 60;
	/** Solo para la casilla de Opciones: lo que manda es FlxG.fullscreen y backend/ScreenGrip. */
	public var fullscreen:Bool = false;
	public var camZooms:Bool = true;
	public var hideHud:Bool = false;
	public var noteOffset:Int = 0;
	public var arrowRGB:Array<Array<FlxColor>> = [
		[0xFFC24B99, 0xFFFFFFFF, 0xFF3C1F56],
		[0xFF00FFFF, 0xFFFFFFFF, 0xFF1542B7],
		[0xFF12FA05, 0xFFFFFFFF, 0xFF0A4447],
		[0xFFF9393F, 0xFFFFFFFF, 0xFF651038]];
	public var arrowRGBPixel:Array<Array<FlxColor>> = [
		[0xFFE276FF, 0xFFFFF9FF, 0xFF60008D],
		[0xFF3DCAFF, 0xFFF4FFFF, 0xFF003060],
		[0xFF71E300, 0xFFF6FFE6, 0xFF003100],
		[0xFFFF884E, 0xFFFFFAF5, 0xFF6C0000]];

	public var ghostTapping:Bool = true;
	public var timeBarType:String = 'Time Left';
	public var scoreZoom:Bool = true;
	public var noReset:Bool = false;
	/** Los avisos de las mecanicas antes de una cancion (backend/MechanicsGuide): 'Always', cada vez que se entra en ella, o 'First Time' (el usuario, 30/12/2026). */
	public var mechanicNotices:String = 'Always';
	public var healthBarAlpha:Float = 1;
	public var hitsoundVolume:Float = 0;
	public var pauseMusic:String = 'Tea Time';
	public var checkForUpdates:Bool = true;
	public var comboStacking:Bool = true;
	public var gameplaySettings:Map<String, Dynamic> = [
		'scrollspeed' => 1.0,
		'scrolltype' => 'multiplicative', 
		// anyone reading this, amod is multiplicative speed mod, cmod is constant speed mod, and xmod is bpm based speed mod.
		// an amod example would be chartSpeed * multiplier
		// cmod would just be constantSpeed = chartSpeed
		// and xmod basically works by basing the speed on the bpm.
		// iirc (beatsPerSecond * (conductorToNoteDifference / 1000)) * noteSize (110 or something like that depending on it, prolly just use note.height)
		// bps is calculated by bpm / 60
		// oh yeah and you'd have to actually convert the difference to seconds which I already do, because this is based on beats and stuff. but it should work
		// just fine. but I wont implement it because I don't know how you handle sustains and other stuff like that.
		// oh yeah when you calculate the bps divide it by the songSpeed or rate because it wont scroll correctly when speeds exist.
		// -kade
		'songspeed' => 1.0,
		'healthgain' => 1.0,
		'healthloss' => 1.0,
		'instakill' => false,
		'practice' => false,
		'botplay' => false,
		'opponentplay' => false
	];

	public var comboOffset:Array<Int> = [0, 0, 0, 0];
	public var ratingOffset:Int = 0;
	public var sickWindow:Float = 45.0;
	public var goodWindow:Float = 90.0;
	public var badWindow:Float = 135.0;
	public var safeFrames:Float = 10.0;
	public var guitarHeroSustains:Bool = true;
	public var discordRPC:Bool = true;
	public var loadingScreen:Bool = true;
	public var language:String = 'en-US';
}

class ClientPrefs {
	public static var data:SaveVariables = {};
	public static var defaultData:SaveVariables = {};

	//Every key has two binds, add your key bind down here and then add your control on options/ControlsSubState.hx and Controls.hx
	public static var keyBinds:Map<String, Array<FlxKey>> = [
		//Key Bind, Name for ControlsSubState
		'note_up'		=> [W, UP],
		'note_left'		=> [A, LEFT],
		'note_down'		=> [S, DOWN],
		'note_right'	=> [D, RIGHT],

		// 6 teclas (Rempalago desde el paso 1841): S D F J K L; las flechas siguen valiendo para las 4 de siempre
		'note6k_left'		=> [S, LEFT],
		'note6k_down'		=> [D, DOWN],
		'note6k_midleft'	=> [F],
		'note6k_midright'	=> [J],
		'note6k_up'			=> [K, UP],
		'note6k_right'		=> [L, RIGHT],

		'ui_up'			=> [W, UP],
		'ui_left'		=> [A, LEFT],
		'ui_down'		=> [S, DOWN],
		'ui_right'		=> [D, RIGHT],
		
		'accept'		=> [SPACE, ENTER],
		'back'			=> [BACKSPACE, ESCAPE],
		'pause'			=> [ENTER, ESCAPE],
		'reset'			=> [], // vacio por defecto (18/12/2026, peticion del usuario); la opcion sigue en Controles
		'dodge'			=> [SPACE], // esquivar (Last Course, chaos...)
		'attack'		=> [SHIFT], // atacar (Crossed Out de Indie Cross)

		// el alma de las secciones de Undertale (SoulPhase, HeatwaveStage; 25/12/2026): antes iba con las notas y ESPACIO
		'soul_up'		=> [UP, W],
		'soul_left'		=> [LEFT, A],
		'soul_down'		=> [DOWN, S],
		'soul_right'	=> [RIGHT, D],
		'soul_shoot'	=> [SPACE, Z],

		// minijuego danmaku de los castillos (DanmakuState)
		'dm_up'			=> [UP, W],
		'dm_left'		=> [LEFT, A],
		'dm_down'		=> [DOWN, S],
		'dm_right'		=> [RIGHT, D],
		'dm_shoot'		=> [Z, J],
		'dm_bomb'		=> [X, K],
		'dm_focus'		=> [SHIFT, L],

		// mapa: mover a BF, entrar, volver, modo explorar e inventario (OverworldState)
		'ow_up'			=> [W, UP],
		'ow_left'		=> [A, LEFT],
		'ow_down'		=> [S, DOWN],
		'ow_right'		=> [D, RIGHT],
		'ow_accept'		=> [SPACE, ENTER],
		'ow_back'		=> [BACKSPACE, ESCAPE],
		'ow_explore'	=> [C, TAB],
		'ow_inventory'	=> [I, E],
		'ow_map'		=> [M], // el mapa (25/12/2026). Sin NONE, como la de abajo
		'ow_levels'		=> [L], // la lista de niveles del mundo (20/12/2026). Sin NONE: NONE cuenta como pulsada si no se pulsa nada

		// niveles de plataformas (PlatformState, 25/12/2026): dos manos con WASD, espacio y mayusculas, o con flechas, Z y X
		'pf_left'		=> [A, LEFT],
		'pf_right'		=> [D, RIGHT],
		'pf_up'			=> [W, UP], // mirar arriba y entrar por las puertas (25/12/2026)
		'pf_down'		=> [S, DOWN],
		'pf_jump'		=> [SPACE, Z],
		'pf_run'		=> [SHIFT, X],

		'volume_mute'	=> [ZERO],
		'volume_up'		=> [NUMPADPLUS, PLUS],
		'volume_down'	=> [NUMPADMINUS, MINUS],
		
		'debug_1'		=> [SEVEN],
		'debug_2'		=> [EIGHT]
	];
	public static var gamepadBinds:Map<String, Array<FlxGamepadInputID>> = [
		'note_up'		=> [DPAD_UP, Y],
		'note_left'		=> [DPAD_LEFT, X],
		'note_down'		=> [DPAD_DOWN, A],
		'note_right'	=> [DPAD_RIGHT, B],

		'note6k_left'		=> [DPAD_LEFT, X],
		'note6k_down'		=> [DPAD_DOWN, A],
		'note6k_midleft'	=> [LEFT_SHOULDER],
		'note6k_midright'	=> [RIGHT_SHOULDER],
		'note6k_up'			=> [DPAD_UP, Y],
		'note6k_right'		=> [DPAD_RIGHT, B],

		'ui_up'			=> [DPAD_UP, LEFT_STICK_DIGITAL_UP],
		'ui_left'		=> [DPAD_LEFT, LEFT_STICK_DIGITAL_LEFT],
		'ui_down'		=> [DPAD_DOWN, LEFT_STICK_DIGITAL_DOWN],
		'ui_right'		=> [DPAD_RIGHT, LEFT_STICK_DIGITAL_RIGHT],
		
		'accept'		=> [A, START],
		'back'			=> [B],
		'pause'			=> [START],
		'reset'			=> [],
		'dodge'			=> [LEFT_SHOULDER, RIGHT_SHOULDER],
		'attack'		=> [LEFT_TRIGGER],

		'soul_up'		=> [DPAD_UP, LEFT_STICK_DIGITAL_UP],
		'soul_left'		=> [DPAD_LEFT, LEFT_STICK_DIGITAL_LEFT],
		'soul_down'		=> [DPAD_DOWN, LEFT_STICK_DIGITAL_DOWN],
		'soul_right'	=> [DPAD_RIGHT, LEFT_STICK_DIGITAL_RIGHT],
		'soul_shoot'	=> [A, RIGHT_SHOULDER],
		'dm_up'			=> [DPAD_UP, LEFT_STICK_DIGITAL_UP],
		'dm_left'		=> [DPAD_LEFT, LEFT_STICK_DIGITAL_LEFT],
		'dm_down'		=> [DPAD_DOWN, LEFT_STICK_DIGITAL_DOWN],
		'dm_right'		=> [DPAD_RIGHT, LEFT_STICK_DIGITAL_RIGHT],
		'dm_shoot'		=> [A, RIGHT_TRIGGER],
		'dm_bomb'		=> [X, Y],
		'dm_focus'		=> [RIGHT_SHOULDER, LEFT_SHOULDER],
		'ow_up'			=> [DPAD_UP, LEFT_STICK_DIGITAL_UP],
		'ow_left'		=> [DPAD_LEFT, LEFT_STICK_DIGITAL_LEFT],
		'ow_down'		=> [DPAD_DOWN, LEFT_STICK_DIGITAL_DOWN],
		'ow_right'		=> [DPAD_RIGHT, LEFT_STICK_DIGITAL_RIGHT],
		'ow_accept'		=> [A, START],
		'ow_back'		=> [B],
		'ow_explore'	=> [Y, RIGHT_STICK_CLICK],
		'ow_inventory'	=> [X, LEFT_STICK_CLICK],
		'ow_levels'		=> [LEFT_TRIGGER],
		'ow_map'		=> [RIGHT_TRIGGER],
		'pf_left'		=> [DPAD_LEFT, LEFT_STICK_DIGITAL_LEFT],
		'pf_right'		=> [DPAD_RIGHT, LEFT_STICK_DIGITAL_RIGHT],
		'pf_up'			=> [DPAD_UP, LEFT_STICK_DIGITAL_UP],
		'pf_down'		=> [DPAD_DOWN, LEFT_STICK_DIGITAL_DOWN],
		'pf_jump'		=> [A],
		'pf_run'		=> [X, RIGHT_TRIGGER]
	];
	public static var defaultKeys:Map<String, Array<FlxKey>> = null;
	public static var defaultButtons:Map<String, Array<FlxGamepadInputID>> = null;

	public static function resetKeys(controller:Null<Bool> = null) //Null = both, False = Keyboard, True = Controller
	{
		if(controller != true)
			for (key in keyBinds.keys())
				if(defaultKeys.exists(key))
					keyBinds.set(key, defaultKeys.get(key).copy());

		if(controller != false)
			for (button in gamepadBinds.keys())
				if(defaultButtons.exists(button))
					gamepadBinds.set(button, defaultButtons.get(button).copy());
	}

	public static function clearInvalidKeys(key:String)
	{
		var keyBind:Array<FlxKey> = keyBinds.get(key);
		var gamepadBind:Array<FlxGamepadInputID> = gamepadBinds.get(key);
		while(keyBind != null && keyBind.contains(NONE)) keyBind.remove(NONE);
		while(gamepadBind != null && gamepadBind.contains(NONE)) gamepadBind.remove(NONE);
	}

	public static function loadDefaultKeys()
	{
		defaultKeys = keyBinds.copy();
		defaultButtons = gamepadBinds.copy();
	}

	public static function saveSettings() {
		for (key in Reflect.fields(data))
			Reflect.setField(FlxG.save.data, key, Reflect.field(data, key));

		#if ACHIEVEMENTS_ALLOWED Achievements.save(); #end
		FlxG.save.flush();

		if (Main.isTestRun()) return; // las pruebas tampoco tocan los controles (FlxG.save ya es una copia: TestSave)
		//Placing this in a separate save so that it can be manually deleted without removing your Score and stuff
		var save:FlxSave = new FlxSave();
		save.bind('controls_v3', CoolUtil.getSavePath());
		save.data.keyboard = keyBinds;
		save.data.gamepad = gamepadBinds;
		save.flush();
		FlxG.log.add("Settings saved!");
	}

	public static function loadPrefs() {
		#if ACHIEVEMENTS_ALLOWED Achievements.load(); #end

		for (key in Reflect.fields(data))
			if (key != 'gameplaySettings' && Reflect.hasField(FlxG.save.data, key))
				Reflect.setField(data, key, Reflect.field(FlxG.save.data, key));
		// una partida de antes del 16/12/2026 guardo GPU Caching apagado por el defecto de entonces: se lee encendido
		if (!Reflect.hasField(FlxG.save.data, 'cacheOnGPUDefaultOn')) data.cacheOnGPU = true;
		if (!Reflect.hasField(FlxG.save.data, 'fpsDefaultOff')) data.showFPS = false;
		#if debug
		if (Main.isTestRun() && Sys.args().contains('-nogpucache')) data.cacheOnGPU = false; // pruebas: medir con la opcion apagada
		#end

		if(Main.fpsVar != null)
			Main.fpsVar.visible = data.showFPS;

		#if (!html5 && !switch)
		FlxG.autoPause = ClientPrefs.data.autoPause;

		if(FlxG.save.data.framerate == null) {
			final refreshRate:Int = FlxG.stage.application.window.displayMode.refreshRate;
			data.framerate = Std.int(FlxMath.bound(refreshRate, 60, 240));
		}
		#end

		if(data.framerate > FlxG.drawFramerate)
		{
			FlxG.updateFramerate = data.framerate;
			FlxG.drawFramerate = data.framerate;
		}
		else
		{
			FlxG.drawFramerate = data.framerate;
			FlxG.updateFramerate = data.framerate;
		}

		if(FlxG.save.data.gameplaySettings != null)
		{
			var savedMap:Map<String, Dynamic> = FlxG.save.data.gameplaySettings;
			for (name => value in savedMap)
				data.gameplaySettings.set(name, value);
		}
		
		// flixel automatically saves your volume!
		if(FlxG.save.data.volume != null)
			FlxG.sound.volume = FlxG.save.data.volume;
		if (FlxG.save.data.mute != null)
			FlxG.sound.muted = FlxG.save.data.mute;

		// -mute (pruebas automaticas mientras el usuario duerme): sin sonido, sin guardarlo en la partida. Tampoco se pausa por no
		// tener la ventana delante: si no, la prueba se queda parada en la carga
		if (Sys.args().contains('-mute') || EventSave.quiet)
		{
			FlxG.sound.muted = true;
			FlxG.autoPause = false;
		}

		#if DISCORD_ALLOWED DiscordClient.check(); #end

		// controls on a separate save file
		var save:FlxSave = new FlxSave();
		save.bind('controls_v3', CoolUtil.getSavePath());
		if(save != null)
		{
			if(save.data.keyboard != null)
			{
				var loadedControls:Map<String, Array<FlxKey>> = save.data.keyboard;
				for (control => keys in loadedControls)
					if(keyBinds.exists(control)) keyBinds.set(control, keys);
			}
			if(save.data.gamepad != null)
			{
				var loadedControls:Map<String, Array<FlxGamepadInputID>> = save.data.gamepad;
				for (control => keys in loadedControls)
					if(gamepadBinds.exists(control)) gamepadBinds.set(control, keys);
			}
			// 18/12/2026: RESET pasa a estar vacio por defecto. Una partida que aun tenia el de antes (R / BACK del mando)
			// lo pierde una vez; si el jugador lo habia cambiado a otra tecla, se respeta.
			if (save.data.resetUnbound18 != true)
			{
				var kb:Array<FlxKey> = keyBinds.get('reset');
				if (kb != null && kb.length == 1 && kb[0] == FlxKey.R) keyBinds.set('reset', []);
				var gp:Array<FlxGamepadInputID> = gamepadBinds.get('reset');
				if (gp != null && gp.length == 1 && gp[0] == FlxGamepadInputID.BACK) gamepadBinds.set('reset', []);
				if (!Main.isTestRun())
				{
					save.data.keyboard = keyBinds;
					save.data.gamepad = gamepadBinds;
					save.data.resetUnbound18 = true;
					save.flush();
				}
			}
			reloadVolumeKeys();
		}
	}

	inline public static function getGameplaySetting(name:String, defaultValue:Dynamic = null, ?customDefaultValue:Bool = false):Dynamic
	{
		if(!customDefaultValue) defaultValue = defaultData.gameplaySettings.get(name);
		#if debug if (Raymond.playing && Raymond.BOT && name == 'botplay') return true; #end
		#if debug if (StarGamble.story && StarGamble.BOT && name == 'botplay') return true; #end
		if (Raymond.playing || StarGamble.story) return defaultValue; // su cancion se juega tal cual, sin botplay ni modificadores
		return /*PlayState.isStoryMode ? defaultValue : */ (data.gameplaySettings.exists(name) ? data.gameplaySettings.get(name) : defaultValue);
	}

	public static function reloadVolumeKeys()
	{
		TitleState.muteKeys = keyBinds.get('volume_mute').copy();
		TitleState.volumeDownKeys = keyBinds.get('volume_down').copy();
		TitleState.volumeUpKeys = keyBinds.get('volume_up').copy();
		toggleVolumeKeys(true);
	}
	public static function toggleVolumeKeys(?turnOn:Bool = true)
	{
		final emptyArray = [];
		FlxG.sound.muteKeys = turnOn ? TitleState.muteKeys : emptyArray;
		FlxG.sound.volumeDownKeys = turnOn ? TitleState.volumeDownKeys : emptyArray;
		FlxG.sound.volumeUpKeys = turnOn ? TitleState.volumeUpKeys : emptyArray;
	}
}
