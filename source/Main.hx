package;

#if android
import android.content.Context;
#end

import debug.FPSCounter;

import flixel.graphics.FlxGraphic;
import flixel.FlxGame;
import flixel.FlxState;
import haxe.io.Path;
import openfl.Assets;
import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.display.StageScaleMode;
import lime.app.Application;
import states.TitleState;

#if HSCRIPT_ALLOWED
import crowplexus.iris.Iris;
import psychlua.HScript.HScriptInfos;
#end

#if (linux || mac)
import lime.graphics.Image;
#end

#if desktop
import backend.ALSoftConfig; // Just to make sure DCE doesn't remove this, since it's not directly referenced anywhere else.
#end

//crash handler stuff
#if CRASH_HANDLER
import openfl.events.UncaughtErrorEvent;
import haxe.CallStack;
import haxe.io.Path;
#end

import backend.Highscore;

// NATIVE API STUFF, YOU CAN IGNORE THIS AND SCROLL //
#if (linux && !debug)
@:cppInclude('./external/gamemode_client.h')
@:cppFileCode('#define GAMEMODE_AUTO')
#end

// // // // // // // // //
class Main extends Sprite
{
	public static final game = {
		width: 1280, // WINDOW width
		height: 720, // WINDOW height
		initialState: TitleState, // initial game state
		framerate: 60, // default framerate
		skipSplash: true, // if the default flixel splash screen should be skipped
		startFullscreen: false // if the game should start at fullscreen mode
	};

	public static var fpsVar:FPSCounter;

	// You can pretty much ignore everything from here on - your code should go in your states.

	public static function main():Void
	{
		Lib.current.addChild(new Main());
	}

	public function new()
	{
		super();

		#if (cpp && windows)
		backend.Native.fixScaling();
		#end

		// Credits to MAJigsaw77 (he's the og author for this code)
		#if android
		Sys.setCwd(Path.addTrailingSlash(Context.getExternalFilesDir()));
		#elseif ios
		Sys.setCwd(lime.system.System.applicationStorageDirectory);
		#end
		#if VIDEOS_ALLOWED
		hxvlc.util.Handle.init(#if (hxvlc >= "1.8.0")  ['--no-lua'] #end);
		#end

		#if LUA_ALLOWED
		Mods.pushGlobalMods();
		#end
		Mods.loadTopMod();

		FlxG.save.bind('funkin', CoolUtil.getSavePath());
		if (!isTestRun()) backend.EventSave.open(); // -evento <id>: otra partida, preparada; la del jugador no se toca
		if (isTestRun()) backend.TestSave.isolate(); // las pruebas no tocan la partida
		#if debug if (backend.BetaTester.on) backend.TestSave.become(backend.BetaTester.open(FlxG.save.data)); #end // la del beta tester
		// una partida de antes del 13/12/2026 lleva los numeros viejos de los mundos
		if (!isTestRun() && backend.OverworldData.updateNumbering(FlxG.save.data)) FlxG.save.flush();
		// los castillos con el danmaku ya ganado reciben su estrella «Beat the danmaku» (una vez; en las pruebas, sobre la copia en memoria)
		backend.OverworldData.migrateDanmakuStars();
		backend.OverworldData.migrateStars(); // y las del 27/12/2026
		backend.OverworldData.migrateSwaps(); // Hellbent, Fate - Gotta Go y Choma, y los nodos rojos (29/12/2026)
		backend.Cards.refundSlot(); // el segundo hueco de carta ya no existe
		if (isTestRun()) backend.Curses.fromArgs(); // -cursed, -no-slot
		backend.Raymond.boot(); // el icono del .exe, segun por donde vaya su historia
		backend.PlayerActs.boot(); // como se cerro la ultima vez
		backend.ScreenGrip.boot(); // y la pantalla completa, que tambien es suya
		backend.CharacterFiles.boot();
		backend.OfferingBox.boot(); // su programa
		#if debug if (isTestRun() || Sys.args().contains('-callado')) backend.SelfShots.start(); #end
		#if debug if (isTestRun() && Sys.args().contains('-acts-check')) Sys.exit(backend.PlayerActsCheck.run()); #end
		Highscore.load();

		#if HSCRIPT_ALLOWED
		Iris.warn = function(x, ?pos:haxe.PosInfos) {
			Iris.logLevel(WARN, x, pos);
			var newPos:HScriptInfos = cast pos;
			if (newPos.showLine == null) newPos.showLine = true;
			var msgInfo:String = (newPos.funcName != null ? '(${newPos.funcName}) - ' : '')  + '${newPos.fileName}:';
			#if LUA_ALLOWED
			if (newPos.isLua == true) {
				msgInfo += 'HScript:';
				newPos.showLine = false;
			}
			#end
			if (newPos.showLine == true) {
				msgInfo += '${newPos.lineNumber}:';
			}
			msgInfo += ' $x';
			if (PlayState.instance != null)
				PlayState.instance.addTextToDebug('WARNING: $msgInfo', FlxColor.YELLOW);
		}
		Iris.error = function(x, ?pos:haxe.PosInfos) {
			Iris.logLevel(ERROR, x, pos);
			var newPos:HScriptInfos = cast pos;
			if (newPos.showLine == null) newPos.showLine = true;
			var msgInfo:String = (newPos.funcName != null ? '(${newPos.funcName}) - ' : '')  + '${newPos.fileName}:';
			#if LUA_ALLOWED
			if (newPos.isLua == true) {
				msgInfo += 'HScript:';
				newPos.showLine = false;
			}
			#end
			if (newPos.showLine == true) {
				msgInfo += '${newPos.lineNumber}:';
			}
			msgInfo += ' $x';
			if (PlayState.instance != null)
				PlayState.instance.addTextToDebug('ERROR: $msgInfo', FlxColor.RED);
		}
		Iris.fatal = function(x, ?pos:haxe.PosInfos) {
			Iris.logLevel(FATAL, x, pos);
			var newPos:HScriptInfos = cast pos;
			if (newPos.showLine == null) newPos.showLine = true;
			var msgInfo:String = (newPos.funcName != null ? '(${newPos.funcName}) - ' : '')  + '${newPos.fileName}:';
			#if LUA_ALLOWED
			if (newPos.isLua == true) {
				msgInfo += 'HScript:';
				newPos.showLine = false;
			}
			#end
			if (newPos.showLine == true) {
				msgInfo += '${newPos.lineNumber}:';
			}
			msgInfo += ' $x';
			if (PlayState.instance != null)
				PlayState.instance.addTextToDebug('FATAL: $msgInfo', 0xFFBB0000);
		}
		#end

		#if LUA_ALLOWED Lua.set_callbacks_function(cpp.Callable.fromStaticFunction(psychlua.CallbackHandler.call)); #end
		Controls.instance = new Controls();
		ClientPrefs.loadDefaultKeys();
		#if ACHIEVEMENTS_ALLOWED Achievements.load(); #end
		// Arranque directo al editor: FNF2026Playground.exe -overworld-editor [nombre_del_mundo]
		var firstState:Dynamic = game.initialState;
		#if sys
		var launchArgs:Array<String> = Sys.args();
		var editorArg:Int = launchArgs.indexOf('-overworld-editor');
		// -setprogress <archivo>: pone la partida del overworld como diga el archivo (partida.bat) y cierra el juego.
		// Con -overworld no cierra: sigue al mapa con esa partida (mas abajo). Con -mute, sobre la copia en memoria.
		if (launchArgs.contains('-setprogress') && !launchArgs.contains('-overworld'))
		{
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				Sys.exit(backend.ProgressSetter.runFromArgs() ? 0 : 1);
				return null;
			};
		}
		// -newgame: de cero (partida-limpia.bat); -fullgame: todo hecho (partida-100.bat). El .bat guarda antes una copia. Cierra el juego. Con -mute, en memoria.
		if (launchArgs.contains('-newgame') || launchArgs.contains('-fullgame'))
		{
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				Sys.exit((launchArgs.contains('-fullgame') ? backend.ProgressSetter.fullGame() : backend.ProgressSetter.newGame()) ? 0 : 1);
				return null;
			};
		}
		#if debug
		// -check-worlds: revisa todos los mundos (con la partida completa), lo escribe en
		// check_worlds.txt junto al exe y se cierra
		if (launchArgs.contains('-check-worlds'))
		{
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				var lines:Array<String> = [];
				// como quedaria la partida con los numeros de ahora (sobre una copia: aqui no se guarda nada)
				var copy:Dynamic = haxe.Unserializer.run(haxe.Serializer.run(FlxG.save.data));
				var keys = function():String
				{
					var progress:Map<String, Bool> = copy.overworldProgress;
					var list:Array<String> = progress == null ? [] : [for (key in progress.keys()) key];
					list.sort(Reflect.compare);
					return 'superados $list\n  visitados ${copy.overworldVisited}\n  EXP ${copy.overworldXPGiven}\n  sitio ${haxe.Json.stringify(copy.overworldPosition)}\n  tiendas ${haxe.Json.stringify(copy.gasterShops)}';
				};
				lines.push('PARTIDA (numeros ${copy.overworldNumbering})\n  ' + keys());
				if (backend.OverworldData.updateNumbering(copy)) lines.push('PARTIDA CONVERTIDA\n  ' + keys());
				for (world in backend.OverworldData.listWorlds())
				{
					var file = backend.OverworldData.load(world);
					var problems:Array<String> = backend.OverworldData.checkWorld(file, world);
					lines.push('$world: ' + (problems.length == 0 ? 'sin avisos' : '\n  - ' + problems.join('\n  - ')));
					for (note in backend.OverworldData.pendingWorlds(file, world)) lines.push('  (pendiente) $note');
				}
				sys.io.File.saveContent('check_worlds.txt', lines.join('\n') + '\n');
				Sys.exit(0);
				return null;
			};
		}
		else
		// -playtest: prueba automatica del overworld (monta mundos de demostracion y los juega)
		if (launchArgs.contains('-playtest'))
		{
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				states.OverworldPlaytest.start();
				return new states.editors.OverworldEditorState('zz_demo');
			};
		}
		else
		// -mainmenu [-press "accion@s,accion@s"]: abre el menu principal directamente (para capturarlo)
		if (launchArgs.contains('-mainmenu'))
		{
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				menuPresses();
				FlxG.autoPause = false;
				FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
				return new states.MainMenuState();
			};
		}
		else
		// -title [-intro-at <s>] [-intro-seen] [-press ...]: la portada, con la intro desde ese segundo (y como si ya se hubiera visto)
		if (launchArgs.contains('-title'))
		{
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				menuPresses();
				var from:Int = launchArgs.indexOf('-intro-at');
				if (from > -1 && from + 1 < launchArgs.length) states.TitleState.startAt = Std.parseFloat(launchArgs[from + 1]);
				if (isTestRun() && launchArgs.contains('-intro-seen')) FlxG.save.data.introSeen = true; // en la copia de las pruebas
				return new states.TitleState();
			};
		}
		else
		// -raymond <escena> [-raymond-type <texto|KEY>] [-raymond-pc <nombre>] [-raymond-phase <n>] [-press ...]: esa escena de Raymond
		// (states/RaymondState). -raymond-type escribe eso solo en el primer cuadro que salga (KEY, la key card buena); -raymond-pc es el
		// nombre del ordenador que ve ella. Cuenta como prueba (partida en memoria) aun sin -mute; sus archivos van a raymond_test/ junto al
		// exe y no abre el navegador. Con -raymond-swap si cambia de verdad el icono del exe y lo vuelve a abrir (escena scare)
		if (launchArgs.contains('-raymond'))
		{
			function given(name:String):String
				return launchArgs.contains(name) ? launchArgs[launchArgs.indexOf(name) + 1] : null;
			backend.Raymond.debugScene = given('-raymond');
			backend.Raymond.debugType = given('-raymond-type');
			backend.Raymond.debugPC = given('-raymond-pc');
			if (given('-raymond-at') != null) backend.Raymond.debugAt = Std.parseFloat(given('-raymond-at')); // You Are y Daisuki, desde ese segundo
			#if debug
			// sus dos danmakus, como con -danmaku
			states.DanmakuState.godMode = launchArgs.contains('-dm-god');
			states.DanmakuState.bot = launchArgs.contains('-dm-bot');
			if (given('-dm-attack') != null) states.DanmakuState.startAttackIndex = Std.parseInt(given('-dm-attack'));
			#end
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				#if debug if (backend.BetaTester.on) backend.BetaTester.init(); else menuPresses(); #end
				if (isTestRun() && launchArgs.contains('-raymond-phase')) FlxG.save.data.raymondPhase = Std.parseInt(given('-raymond-phase'));
				if (isTestRun() && launchArgs.contains('-raymond-chats')) // cuantas charlas de castillos lleva ya (la que toca es la siguiente)
					FlxG.save.data.raymondChats = [for (i in 0...Std.parseInt(given('-raymond-chats'))) 'zz_$i'];
				if (isTestRun() && launchArgs.contains('-raymond-world')) FlxG.save.data.raymondCastle = given('-raymond-world'); // la escena castle
				// -raymond-seen <123>: los finales malos ya vistos; -raymond-back: se vuelve desde el nodo tras una de sus trampas (backend/RaymondFinale)
				if (isTestRun() && launchArgs.contains('-raymond-seen'))
					for (ending in given('-raymond-seen').split('')) Reflect.setField(FlxG.save.data, 'raymondBad$ending', 1);
				if (isTestRun() && launchArgs.contains('-raymond-back'))
				{
					FlxG.save.data.raymondCheated = 14;
					@:privateAccess backend.RaymondFinale.returning = true;
				}
				if (isTestRun()) FlxG.save.data.introSeen = true;
				return new states.TitleState();
			};
		}
		else
		// -credits <1-4|short|menu> [-credits-at <s>] [-press ...]: los creditos de ese final (4, el bueno), los cortos de Raymond o el menu para elegirlos
		if (launchArgs.contains('-credits'))
		{
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				menuPresses();
				var which:String = launchArgs[launchArgs.indexOf('-credits') + 1];
				var at:Int = launchArgs.indexOf('-credits-at');
				#if debug if (at > -1) states.StaffRollState.debugAt = Std.parseFloat(launchArgs[at + 1]); #end
				if (isTestRun() && launchArgs.contains('-credits-seen')) FlxG.save.data.creditsSeen = true; // ya vistos: se pueden saltar
				if (which == 'menu') return new states.CreditsMenuState();
				if (which == 'short') return new states.RaymondCreditsState(false, true);
				return new states.StaffRollState(Std.int(FlxMath.bound(Std.parseInt(which), 1, 4)) - 1, true);
			};
		}
		else
		// -achievements [-all] [-press ...]: los logros; con -all, todos conseguidos (en la copia de las pruebas)
		if (launchArgs.contains('-achievements'))
		{
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				menuPresses();
				if (isTestRun() && launchArgs.contains('-all')) Achievements.achievementsUnlocked = [for (name in Achievements.achievements.keys()) name];
				return new states.AchievementsMenuState();
			};
		}
		else
		// -options [-press ...]: abre las opciones directamente
		if (launchArgs.contains('-options'))
		{
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				menuPresses();
				FlxG.autoPause = false;
				return new options.OptionsState();
			};
		}
		else
		// -platform-list [-platform-list-all]: PLATFORMING, los niveles ya pasados (o todos)
		if (launchArgs.contains('-platform-list'))
		{
			states.PlatformListState.showAll = launchArgs.contains('-platform-list-all');
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				menuPresses();
				FlxG.autoPause = false;
				return backend.SelfShots.watch(() -> new states.PlatformListState());
			};
		}
		else
		// -platform <nivel> [-platform-solid <colores|all>] [-platform-at <columna>] [-platform-win <s>] [-platform-demo <solucion.json>]
		if (launchArgs.indexOf('-platform') > -1 && launchArgs.indexOf('-platform') + 1 < launchArgs.length)
		{
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				FlxG.autoPause = false;
				menuPresses(); // -press "ow_accept@20": la charla y el menu, sin teclas simuladas
				var level:String = launchArgs[launchArgs.indexOf('-platform') + 1];
				return backend.SelfShots.watch(() -> new states.PlatformState(level, 'zz_platform', 'nodo', backend.platform.PlatformLevels.load(level).color));
			};
		}
		else
		// -codes [-codes-try <codigo>]: abre la pantalla de codigos (y prueba uno sin tocar la partida)
		if (launchArgs.contains('-codes'))
		{
			var tryIndex:Int = launchArgs.indexOf('-codes-try');
			if (tryIndex > -1 && tryIndex + 1 < launchArgs.length)
			{
				states.CodesState.dryRun = !isTestRun(); // con -mute la partida ya es una copia: se hace todo
				states.CodesState.autoCode = launchArgs[tryIndex + 1];
			}
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				FlxG.autoPause = false;
				FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
				menuPresses(); // -press "ui_right@9,back@14": la tele sin teclas simuladas
				return new states.CodesState();
			};
		}
		else
		// -freeplay: abre el menu Freeplay directamente (para ver y capturar la lista de canciones)
		if (launchArgs.contains('-freeplay'))
		{
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				FlxG.autoPause = false;
				menuPresses(); // -press "ui_right@7,accept@9": recorrer el Freeplay sin teclas simuladas
				FlxG.sound.playMusic(Paths.music('freakyMenu'), 0); // Freeplay da por hecho que suena la del menu
				return new states.FreeplayState();
			};
		}
		else
		// -gaster-shop <tienda>: abre esa tienda directamente (para verla y capturarla)
		if (launchArgs.indexOf('-gaster-shop') > -1 && launchArgs.indexOf('-gaster-shop') + 1 < launchArgs.length)
		{
			var shopToOpen:String = launchArgs[launchArgs.indexOf('-gaster-shop') + 1];
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				FlxG.autoPause = false;
				#if debug menuPresses(); #end
				// -forget: borra la marca de "ya visitada" de esa tienda en la partida
				if (launchArgs.contains('-forget')) backend.Shops.forget(shopToOpen);
				return new states.ShopState(shopToOpen, false);
			};
		}
		else
		#end
		// -danmaku <nivel> [-dm-god] [-dm-bot] [-dm-attack <n>] [-dm-from <s>] [-dm-power <p>] [-dm-bomb <s>] [-dm-player <jugable>[:<traje>[:<disparo, 0 o 1>]]] [-dm-select]
		// [-dm-menu <menu> <s>]: abre el danmaku de un castillo como desde Extras (sin tocar el mapa). -extras [-extras-all]: el menu de Extras.
		if (launchArgs.contains('-danmaku') || launchArgs.contains('-extras'))
		{
			function after(name:String):String
			{
				var at:Int = launchArgs.indexOf(name);
				return at > -1 && at + 1 < launchArgs.length ? launchArgs[at + 1] : null;
			}
			var level:String = after('-danmaku');
			#if debug
			#end
			var player:Array<String> = after('-dm-player') != null ? after('-dm-player').split(':') : [];
			#if debug
			states.DanmakuState.godMode = launchArgs.contains('-dm-god');
			states.DanmakuState.debugFocus = launchArgs.contains('-dm-focus');
			states.DanmakuState.bot = launchArgs.contains('-dm-bot');
			if (after('-dm-attack') != null) states.DanmakuState.startAttackIndex = Std.parseInt(after('-dm-attack'));
			if (after('-dm-from') != null) states.DanmakuState.startAt = Std.parseFloat(after('-dm-from'));
			if (after('-dm-power') != null) states.DanmakuState.startPower = Std.parseFloat(after('-dm-power'));
			if (after('-dm-bomb') != null) states.DanmakuState.bombAt = Std.parseFloat(after('-dm-bomb'));
			if (player.length > 0) states.DanmakuSelectState.debugPick = player.join(':');
			if (player.length > 2) backend.DanmakuData.pickShot(player[0], Std.parseInt(player[2]));
			// -dm-menu <pause|over|clear> <segundos>: abre ese menu (o la victoria) a esa altura, para capturarlo sin teclado
			var menuIndex:Int = launchArgs.indexOf('-dm-menu');
			if (menuIndex > -1 && menuIndex + 2 < launchArgs.length)
			{
				states.DanmakuState.debugMenu = launchArgs[menuIndex + 1];
				states.DanmakuState.debugMenuAt = Std.parseFloat(launchArgs[menuIndex + 2]);
			}
			// -dm-lock <s> / -dm-count <s>: alargan el bloqueo de entrada de los menus y la cuenta atras al reanudar (para capturarlos); -dm-pad: leyendas de mando
			if (after('-dm-lock') != null) states.DanmakuState.debugLock = Std.parseFloat(after('-dm-lock'));
			if (after('-dm-count') != null) states.DanmakuState.debugCount = Std.parseFloat(after('-dm-count'));
			// bloque 2 (22/12/2026): -dm-lives <n> (vidas de reserva al empezar), -dm-die <s> (pierde una vida a ese segundo), -dm-help-seen (da por vistas las ayudas de la primera vez)
			if (after('-dm-lives') != null) states.DanmakuState.debugLives = Std.parseInt(after('-dm-lives'));
			if (after('-dm-die') != null) states.DanmakuState.debugDie = Std.parseFloat(after('-dm-die'));
			states.DanmakuState.debugHelpSeen = launchArgs.contains('-dm-help-seen');
			if (after('-dm-talk') != null) states.DanmakuState.debugTalk = Std.parseInt(after('-dm-talk')); // directo a esa linea del dialogo de la jefa
			if (after('-dm-skip') != null) states.DanmakuState.debugSkip = Std.parseFloat(after('-dm-skip')); // salta el dialogo de la jefa a esos segundos de empezar
			// -dm-losses <n>: con -dm-map, las veces que ya se ha perdido ese castillo (a la quinta, la oferta de Raymond; -dm-offer <pay|no> contesta sola)
			if (after('-dm-losses') != null) states.DanmakuState.debugLosses = Std.parseInt(after('-dm-losses'));
			backend.DanmakuKeys.forcePad = launchArgs.contains('-dm-pad');
			if (after('-dm-dim') != null) states.DanmakuState.debugDim = Std.parseFloat(after('-dm-dim')); // «Danmaku Background Dim» solo en esta ejecucion
			states.ExtrasState.showAll = launchArgs.contains('-extras-all');
			states.ExtrasState.demoRecords = launchArgs.contains('-extras-records');
			if (after('-extras-at') != null) states.ExtrasState.debugAt = Std.parseInt(after('-extras-at')); // empieza en ese nivel (0 es el primero)
			#end
			states.DanmakuState.noSave = level != null; // las pruebas directas no tocan la partida
			// -dm-doomed: con -danmaku raymond1, la imposible (menos de 200 de star power)
			states.DanmakuState.storyDoomed = launchArgs.contains('-dm-doomed');
			#if debug
			// -dm-save: con -mute (la partida ya es una copia en memoria) se apunta todo, para probar el recorrido del castillo entero con -dm-map
			if (launchArgs.contains('-dm-save') && isTestRun()) states.DanmakuState.noSave = false;
			#end
			// -dm-map <mundo> <nodo>: como si se entrara desde ese castillo (al ganar, su cancion; sin apuntar nada)
			var mapIndex:Int = launchArgs.indexOf('-dm-map');
			if (mapIndex > -1 && mapIndex + 2 < launchArgs.length)
			{
				states.OverworldState.curWorld = launchArgs[mapIndex + 1];
				states.OverworldState.curNodeId = launchArgs[mapIndex + 2];
			}
			else mapIndex = -1;
			var forget:Bool = #if debug launchArgs.contains('-dm-forget') #else false #end; // borra la partida del minijuego
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				FlxG.autoPause = false;
				#if debug
				menuPresses();
				if (backend.DanmakuKeys.forcePad && Controls.instance != null) Controls.instance.controllerMode = true; // -dm-pad: tambien la pieza de «Hold ... to skip» dice el boton
				#end
				if (forget) backend.DanmakuData.resetSave();
				if (level != null && launchArgs.contains('-dm-select')) return new states.DanmakuSelectState(level, mapIndex > -1);
				if (level != null) return new states.DanmakuState(level, mapIndex > -1, player[0], player.length > 1 ? player[1] : (player.length > 0 ? 'default' : null));
				FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
				return new states.ExtrasState();
			};
		}
		else
		if (editorArg > -1)
		{
			var worldToOpen:String = null;
			if (editorArg + 1 < launchArgs.length && !launchArgs[editorArg + 1].startsWith('-'))
				worldToOpen = launchArgs[editorArg + 1];

			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				return new states.editors.OverworldEditorState(worldToOpen);
			};
		}
		#if debug
		else if (launchArgs.contains('-star-gamble-won') && isTestRun())
			firstState = function():flixel.FlxState // el error de Windows de haberle ganado, sin jugarla
			{
				initDirectLaunch();
				FlxG.autoPause = false;
				return new states.StarGambleErrorState();
			};
		#end
		else if (launchArgs.indexOf('-star-gamble') > -1 && isTestRun())
		{
			// -star-gamble <estrellas>: la de Buggy como en la historia (backend/StarGamble), con -mute. -sg-bot: la juega el bot; -sg-ignore: sin saltar ni atacar
			var stars:Null<Int> = Std.parseInt(launchArgs[launchArgs.indexOf('-star-gamble') + 1]);
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				FlxG.autoPause = false;
				#if debug if (backend.BetaTester.on) backend.BetaTester.init(); else menuPresses(); #end
				states.QuickSongState.gambleStars = stars == null ? backend.StarGamble.FREE_STARS : stars;
				return new states.QuickSongState(backend.StarGamble.SONG);
			};
		}
		else if (launchArgs.indexOf('-song') > -1 && launchArgs.indexOf('-song') + 1 < launchArgs.length)
		{
			// Arranque directo a una cancion: FNF2026Playground.exe -song <cancion>
			// (en debug, con -test la juega en botplay, saca capturas y se cierra: ver SongTester)
			var songToPlay:String = launchArgs[launchArgs.indexOf('-song') + 1];
			firstState = function():flixel.FlxState
			{
				initDirectLaunch();
				// -botplay: esta partida en botplay sin guardarlo en las opciones (pruebas de la release)
				if (launchArgs.contains('-botplay')) ClientPrefs.data.gameplaySettings.set('botplay', true);
				#if debug
				if (launchArgs.contains('-test')) states.SongTester.start(songToPlay, launchArgs);
				// -at <s>: empieza en ese segundo de la cancion (comparar un acto con el del mod)
				var atArg:Int = launchArgs.indexOf('-at');
				if (atArg > -1) states.PlayState.startOnTime = Std.parseFloat(launchArgs[atArg + 1]) * 1000;
				#end
				return new states.QuickSongState(songToPlay);
			};
		}
		else
		{
			// Arranque directo a un mapa: FNF2026Playground.exe -overworld [nombre_del_mundo]
			var worldArg:Int = launchArgs.indexOf('-overworld');
			if (worldArg > -1)
			{
				var worldToPlay:String = null;
				if (worldArg + 1 < launchArgs.length && !launchArgs[worldArg + 1].startsWith('-'))
					worldToPlay = launchArgs[worldArg + 1];

				// -from <mundo>: entra como si BF llegara de ese mundo por una salida (para probar transiciones)
				var fromArg:Int = launchArgs.indexOf('-from');
				var arriveFrom:String = (fromArg > -1 && fromArg + 1 < launchArgs.length) ? launchArgs[fromArg + 1] : null;

				// -warp-from <mundo>: entra como si BF llegara de ese mundo por un warp
				var warpArg:Int = launchArgs.indexOf('-warp-from');
				var warpFrom:String = (warpArg > -1 && warpArg + 1 < launchArgs.length) ? launchArgs[warpArg + 1] : null;

				// -test-key <llave>: la da solo en esta ejecucion (sin guardarla), para ver una puerta abierta
				#if debug
				var testKeyArg:Int = launchArgs.indexOf('-test-key');
				if (testKeyArg > -1 && testKeyArg + 1 < launchArgs.length) backend.OverworldData.testKeys.push(launchArgs[testKeyArg + 1]);
				#end

				firstState = function():flixel.FlxState
				{
					initDirectLaunch();
					backend.ProgressSetter.runFromArgs(); // -setprogress <archivo>: esta partida (con -mute, la copia en memoria)
					states.OverworldState.reset();
					// -shot: si la ventana arranca sin foco, flixel se pausaria y la captura no llegaria nunca
					if (launchArgs.contains('-shot')) FlxG.autoPause = false;
					#if debug
					if (backend.BetaTester.on) backend.BetaTester.init();
					// -press sin -shot: recorrer el mapa y lo que se abra desde el (tiendas, danmaku...) sin teclas simuladas
					else if (launchArgs.contains('-press'))
					{
						FlxG.autoPause = false;
						menuPresses();
					}
					#end

					// Como el juego normal (sin mundo o con el de por defecto): se sigue donde se dejo
					// a BF. Pidiendo otro mundo concreto, o con -from, se empieza en ese mundo.
					var normalStart:Bool = worldToPlay == null || worldToPlay == backend.OverworldData.DEFAULT_WORLD;
					var restored:Bool = arriveFrom == null && warpFrom == null && normalStart && !(launchArgs.contains('-node') && isTestRun()) && states.OverworldState.restorePosition();

					#if debug
					// -node <id>: BF empieza en ese nodo (tiene que estar abierto: ver -stars)
					var nodeArg:Int = launchArgs.indexOf('-node');
					if (nodeArg > -1 && nodeArg + 1 < launchArgs.length) states.OverworldState.curNodeId = launchArgs[nodeArg + 1];
					// -raymond-step <survive|code>: su batalla quedo a medias (menu previo); -raymond-survived: se vuelve de sobrevivirla
					var stepArg:Int = launchArgs.indexOf('-raymond-step');
					if (isTestRun() && launchArgs.contains('-raymond-good')) FlxG.save.data.raymondGood = true; // como tras el final bueno
					if (isTestRun() && stepArg > -1 && stepArg + 1 < launchArgs.length) backend.RaymondFinale.step = launchArgs[stepArg + 1];
					if (isTestRun() && launchArgs.contains('-raymond-survived'))
					{
						states.OverworldState.curWorld = worldToPlay;
						backend.RaymondFinale.survive();
					}
					#end
					states.OverworldState.arrivingFrom = arriveFrom;
					states.OverworldState.arrivingByWarp = warpFrom;
					// como en el juego: la llegada por un warp empieza al abrirse el iris (no durante la carga)
					if (warpFrom != null) states.OverworldState.irisOpenNext = true;
					return new states.OverworldState(restored ? null : worldToPlay);
				};
			}
		}
		#end

		var event:Void->flixel.FlxState = isTestRun() ? null : backend.EventSave.start();
		if (event != null) firstState = function():flixel.FlxState
		{
			initDirectLaunch();
			#if debug menuPresses(); #end
			return event();
		};

		addChild(new FlxGame(game.width, game.height, firstState, game.framerate, game.framerate, game.skipSplash, game.startFullscreen));
		#if debug backend.SoundLog.start(); #end // -recsound <archivo>
		#if debug objects.platform.PlatformRecorder.film(); #end // -film <carpeta> <desde> <segundos>

		#if !mobile
		fpsVar = new FPSCounter(10, 3, 0xFFFFFF);
		addChild(fpsVar);
		Lib.current.stage.align = "tl";
		Lib.current.stage.scaleMode = StageScaleMode.NO_SCALE;
		if(fpsVar != null) {
			fpsVar.visible = ClientPrefs.data.showFPS;
		}
		#end

		#if (linux || mac) // fix the app icon not showing up on the Linux Panel / Mac Dock
		var icon = Image.fromFile("icon.png");
		Lib.current.stage.window.setIcon(icon);
		#end

		#if html5
		FlxG.autoPause = false;
		FlxG.mouse.visible = false;
		#end

		backend.Raymond.dressWindow(); // desde su susto, el juego se llama de otra manera

		#if debug
		// -snap 1,2.5: captura la ventana en esos segundos (snap_1.png, snap_2.5.png junto al exe) y se cierra tras la ultima
		var snapArg:Int = Sys.args().indexOf('-snap');
		if (snapArg > -1 && snapArg + 1 < Sys.args().length) snapshots(Sys.args()[snapArg + 1].split(','));
		#end

		FlxG.fixedTimestep = false;
		FlxG.game.focusLostFramerate = 60;
		FlxG.keys.preventDefaultKeys = [TAB];
		
		#if CRASH_HANDLER
		Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onCrash);
		#end

		#if DISCORD_ALLOWED
		DiscordClient.prepare();
		#end

		// las musicas con intro (las de Touhou) vuelven a su punto de bucle, no al principio
		backend.MusicLoops.init();

		// shader coords fix
		FlxG.signals.gameResized.add(function (w, h) {
		     if (FlxG.cameras != null) {
			   for (cam in FlxG.cameras.list) {
				if (cam != null && cam.filters != null)
					resetSpriteCache(cam.flashSprite);
			   }
			}

			if (FlxG.game != null)
			resetSpriteCache(FlxG.game);
		});
	}

	/**
	 * Lo que hace la pantalla de titulo al abrir el juego y que los arranques directos (-overworld,
	 * -song, el editor...) se saltaban: sin esto se jugaba con las opciones por defecto (teclas,
	 * downscroll, offset, shaders...) en vez de con las tuyas.
	 */
	/** Una prueba o una captura (van con -mute; con -practice, con sonido: tools/bat/raymond-escenas.bat): no cambia nada de la partida del jugador. */
	public static function isTestRun():Bool
	{
		for (flag in ['-mute', '-practice', '-shot', '-check-worlds', '-playtest', '-raymond', '-beta']) if (Sys.args().contains(flag)) return true;
		return false;
	}

	#if debug
	/**
	 * -press "accion@s,accion@s" en los arranques a un menu: a los s segundos, esa accion llega a los controles como una tecla de
	 * verdad (Controls.testPresses; no se simula ninguna). Vale de una pantalla a otra. En el mapa lo lleva OverworldState.
	 */
	static function menuPresses()
	{
		var at:Int = Sys.args().indexOf('-press');
		if (at < 0 || at + 1 >= Sys.args().length) return;
		var presses:Array<{time:Float, action:String}> = [];
		for (press in Sys.args()[at + 1].split(','))
		{
			var bits:Array<String> = press.split('@');
			presses.push({time: Std.parseFloat(bits[1]), action: bits[0]});
		}
		var time:Float = 0;
		FlxG.signals.preUpdate.add(function()
		{
			time += FlxG.elapsed;
			Controls.testPresses = [for (press in presses) if (time >= press.time) press.action];
			presses = presses.filter(press -> time < press.time);
		});
	}

	static function snapshots(times:Array<String>)
	{
		var clock:Float = 0;
		FlxG.signals.postDraw.add(function()
		{
			if (times.length < 1) return;
			clock += FlxG.elapsed;
			if (clock < Std.parseFloat(times[0])) return;
			var bmp:openfl.display.BitmapData = new openfl.display.BitmapData(FlxG.stage.stageWidth, FlxG.stage.stageHeight, false, 0xFF000000);
			bmp.draw(FlxG.stage);
			sys.io.File.saveBytes('snap_${times.shift()}.png', bmp.encode(bmp.rect, new openfl.display.PNGEncoderOptions()));
			if (times.length < 1) Sys.exit(0);
		});
	}
	#end

	static function initDirectLaunch():Void
	{
		ClientPrefs.loadPrefs();
		Language.reloadPhrases();
		if (FlxG.save.data != null && FlxG.save.data.fullscreen && !Sys.args().contains('-platform-edit')) FlxG.fullscreen = FlxG.save.data.fullscreen; // editando, al lado de la pagina
		if (isTestRun()) FlxG.mouse.visible = false; // como al pasar por la portada: que el cursor no salga en las capturas
	}

	static function resetSpriteCache(sprite:Sprite):Void {
		@:privateAccess {
		        sprite.__cacheBitmap = null;
			sprite.__cacheBitmapData = null;
		}
	}

	// Code was entirely made by sqirra-rng for their fnf engine named "Izzy Engine", big props to them!!!
	// very cool person for real they don't get enough credit for their work
	#if CRASH_HANDLER
	function onCrash(e:UncaughtErrorEvent):Void
	{
		var errMsg:String = "";
		var path:String;
		var callStack:Array<StackItem> = CallStack.exceptionStack(true);
		var dateNow:String = Date.now().toString();

		dateNow = dateNow.replace(" ", "_");
		dateNow = dateNow.replace(":", "'");

		path = "./crash/" + "PsychEngine_" + dateNow + ".txt";

		for (stackItem in callStack)
		{
			switch (stackItem)
			{
				case FilePos(s, file, line, column):
					errMsg += file + " (line " + line + ")\n";
				default:
					Sys.println(stackItem);
			}
		}

		errMsg += "\nUncaught Error: " + e.error;
		// remove if you're modding and want the crash log message to contain the link
		// please remember to actually modify the link for the github page to report the issues to.
		#if officialBuild
		errMsg += "\nPlease report this error to the GitHub page: https://github.com/ShadowMario/FNF-PsychEngine";
		#end
		errMsg += "\n\n> Crash Handler written by: sqirra-rng";

		if (!FileSystem.exists("./crash/"))
			FileSystem.createDirectory("./crash/");

		File.saveContent(path, errMsg + "\n");

		Sys.println(errMsg);
		Sys.println("Crash dump saved in " + Path.normalize(path));

		Application.current.window.alert(errMsg, "Error!");
		#if DISCORD_ALLOWED
		DiscordClient.shutdown();
		#end
		Sys.exit(1);
	}
	#end
}
