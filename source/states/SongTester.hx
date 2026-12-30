package states;

#if debug
import flixel.FlxBasic;
import substates.GameOverSubstate;

/**
 * Prueba automatica de una cancion (solo debug):
 *   FNF2026Playground.exe -song <cancion> -test [-shots 10,45.5,90]
 *
 * La juega en botplay (sin teclas simuladas y sin necesitar el foco de la ventana), guarda una
 * captura en song_shots/<cancion>-<segundo>.png en cada segundo de cancion pedido y, al terminar la
 * cancion (o si BF muere), escribe song_test.txt y cierra el juego. Los errores de los scripts
 * salen por consola (en debug, FunkinLua.luaTrace los imprime aunque el script no tenga
 * luaDebugMode).
 *
 * -wallshots 4,6.5 pide capturas de ventana en esos segundos de reloj desde que arranca el juego (para
 * lo que pasa antes de la cancion, como una intro).
 *
 * Para probar un game over: -die <segundo> deja la vida a 0 en ese segundo de cancion;
 * -deathshots 0.5,3 pide capturas de ventana en esos segundos desde que se abre el game over, y
 * -deathconfirm <segundo> pulsa "reintentar" (si el game over ya lo permite).
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
@:access(substates.GameOverSubstate)
class SongTester extends FlxBasic
{
	public static var running:Bool = false;

	var song:String;
	var shots:Array<Float> = []; // ms de cancion
	var winShots:Array<Float> = []; // ms de cancion: avisos para capturar la ventana desde fuera
	var wallShots:Array<Float> = []; // -wallshots: s de reloj desde el arranque (intros antes de la cancion)
	var blastAt:Float = -1; // ms de cancion en los que llega un ataque que mata de un golpe (carta cafe)
	var dieAt:Float = Math.NaN; // ms de cancion (negativo = durante la cuenta atras); NaN = no
	var deathShots:Array<Float> = []; // ms desde que se abre el game over (ventana real)
	var confirmAt:Float = -1; // s desde que se abre el game over
	var confirmed:Bool = false;
	var deathTime:Float = -1; // s desde que se abre el game over
	var hitTypes:Array<String> = []; // -hit: tipos de nota que el bot tambien pulsa
	var skipTypes:Array<String> = []; // -skip: tipos de nota que el bot deja pasar (p. ej. "emerald")
	var missEvery:Int = 0; // -missevery n: el bot deja pasar una de cada n notas (fallos de verdad, para probar objetos)
	var letGo:Bool = false; // -letgo: el bot suelta las notas largas a la mitad (Cape Feather)
	var notesMarked:Bool = false;
	var pauseAt:Float = -1; // -pause: ms de cancion en que se abre el menu de pausa (se captura y se acaba)
	var pauseTime:Float = -1;
	var pauseConfirm:Bool = false; // -pauseconfirm: con -pause, la captura es la de "Really?" (la de Restart Song)
	var expAt:Float = -1; // -exp: ms de cancion en que se ensena la pantalla de EXP ganada (sin sumar EXP; se captura y se acaba)
	var expTime:Float = -1;
	var presses:Array<{time:Float, key:String}> = []; // -press "dodge@12.5,dodge@40": acciones pulsadas por codigo
	// -holdskip 2,4 (16/12/2026): Esquivar mantenido entre esos s de reloj (el HoldToSkip de las cinematicas, tambien antes
	// de que empiece la cancion)
	var holdSkipFrom:Float = -1;
	var holdSkipTo:Float = -1;
	var holdSkipLogged:Bool = false;
	/** -nohud: sin el HUD (flechas, barra, textos), para las portadas del Freeplay (18/12/2026). */
	var noHud:Bool = false;
	/** -quitaftershots: cierra el juego en cuanto el script ha recogido la ultima de -winshots (portadas: no espera al final). */
	var quitAfterShots:Bool = false;
	/** -nochars (20/12/2026): tras la primera captura de ventana, esconde a los tres personajes (el escenario limpio para las
		portadas del Freeplay) y apunta en song_test.txt dónde estaba el rival en pantalla (DADBOX x y ancho alto). */
	var noChars:Bool = false;
	var shotsTaken:Int = 0;
	var lifeLog:Bool = false;
	var nextLife:Float = 0;
	var lives:Array<String> = [];
	var wroteWinShot:Bool = false;
	var taken:Array<String> = [];
	var log:Array<String> = [];
	var started:Bool = false;
	var finished:Bool = false;
	var wallTime:Float = 0;
	var lastPos:Float = 0;
	/** Lo de las estrellas al acabar (PlayState.instance ya no esta cuando la cancion termina): golpes, ESPACIO, precision. */
	var lastStars:Array<Float> = null;
	var lastStats:backend.OverworldData.SongStats = null; // lo que leen las misiones del mapa, del ultimo fotograma de la cancion
	/** Cuantas de cada calificacion (sick, good, bad, shit), tambien las del bot: lo comprueba -ratebad con las Safety Goggles. */
	var lastRatings:String = '';

	// rendimiento mientras suena la cancion
	var frames:Int = 0;
	var frameTime:Float = 0;
	var worstFrame:Float = 0;
	// FPS reales por segundo de reloj (haxe.Timer.stamp): el elapsed de flixel no siempre refleja los bajones
	var secStart:Float = -1;
	var secFrames:Int = 0;
	var worstSecond:Int = 9999;
	var worstSecondAt:Float = 0;
	var slowSeconds:Int = 0;
	var slowRanges:Array<Array<Int>> = [];
	/** Cuántos tweens, temporizadores y objetos había al empezar cada tramo lento (para buscar lo que se acumula). */
	var slowStates:Array<String> = [];
	// reparto del tiempo de cada segundo (señales de FlxG): update, draw de flixel y el resto (el render de OpenFL, la
	// grafica y la espera de la pantalla); se apunta al empezar cada tramo lento
	var updateMs:Float = 0;
	var drawMs:Float = 0;
	var stampUpdate:Float = 0;
	var stampDraw:Float = 0;
	function onPreUpdate() stampUpdate = haxe.Timer.stamp();
	function onPostUpdate() updateMs += (haxe.Timer.stamp() - stampUpdate) * 1000;
	function onPreDraw() stampDraw = haxe.Timer.stamp();
	function onPostDraw() drawMs += (haxe.Timer.stamp() - stampDraw) * 1000;
	// saltos de camara: fotogramas en que camGame se mueve de golpe (> CAM_JUMP px) en vez de deslizarse
	var lastScrollX:Float = Math.NaN;
	var lastScrollY:Float = Math.NaN;
	var camJumps:Int = 0;
	var camJumpTimes:Array<String> = [];
	static inline final CAM_JUMP:Float = 30;
	// -animlog 2,4: apunta cada fotograma el personaje, la animacion y el fotograma de BF y del rival entre esos segundos (anim_log.txt)
	var animLogFrom:Float = -1;
	var animLogTo:Float = -1;
	var animLog:Array<String> = [];
	// -memreport 2 (17/12/2026): cada 2 s de cancion apunta en mem_report.txt la memoria por dentro (memoryReport), con el
	// segundo de reloj para cruzarla con la del proceso (run_songtest -MemLog)
	var memReportEvery:Float = -1;
	var memReportNext:Float = 0;
	var memReport:Array<String> = [];
	// con -memreport: texturas de filtros que OpenFL estrena en cada camara (si las rehace a menudo, es basura grande)
	var filterBitmaps:Map<FlxCamera, Array<Dynamic>> = new Map();
	var filterNew:Map<String, Int> = new Map();

	// -chain b,c -chainsec 20 -chainto freeplay|map|menu (16/12/2026): prueba de memoria encadenando canciones. Juega los primeros
	// chainSec segundos de cada una, sale como con "Exit to menu" y apunta la memoria al volver (antes y despues de una recoleccion
	// completa). Para medir desde fuera escribe song_memmark.txt (tools/run_memchain.ps1).
	var chain:Array<String> = null;
	var chainSec:Float = 20;
	var chainTo:String = 'freeplay';
	var menuTime:Float = -1;
	var menuStep:Int = 0;

	static inline final TIMEOUT:Float = 900; // s de reloj

	/** -soundlog (24/12/2026): cada medio segundo de reloj apunta en sound_log.txt lo que esta sonando (nombre, volumen y si repite): para cazar
		un bucle que se queda puesto al morir, en la pausa o al salir. */
	var soundLog:Array<String> = Sys.args().contains('-soundlog') ? [] : null;
	var soundLogNext:Float = 0;

	@:access(flixel.sound.FlxSound)
	function logSounds()
	{
		soundLogNext = wallTime + 0.5;
		var on:Array<String> = [];
		var all:Array<flixel.sound.FlxSound> = FlxG.sound.list.members.copy();
		all.push(FlxG.sound.music);
		for (sound in all)
		{
			if (sound == null || !sound.playing) continue;
			var name:String = '?';
			for (key => asset in Paths.currentTrackedSounds) if (asset == sound._sound) name = key.substr(key.lastIndexOf('/') + 1);
			on.push('$name ' + Math.round(sound.volume * 100) + (sound.looped ? ' BUCLE' : ''));
		}
		var where:String = GameOverSubstate.instance != null && deathTime > 0 ? 'muerto ' + Math.round(deathTime * 10) / 10 : 'cancion ' + Math.round(Conductor.songPosition / 100) / 10;
		soundLog.push('$where: ' + on.join(' | '));
		File.saveContent('sound_log.txt', soundLog.join('\n'));
	}

	public static function start(song:String, args:Array<String>)
	{
		running = true;
		FlxG.autoPause = false; // sin foco, flixel pausaria la cancion
		// -nobot: nadie toca, para ver que quita cada fallo
		ClientPrefs.data.gameplaySettings.set('botplay', !args.contains('-nobot')); // no se guarda: solo esta partida

		// -noshaders: la captura (BitmapData.draw del escenario) no dibuja las camaras con un filtro
		// de shader, que salen en negro; asi se ve el escenario y los personajes
		if (args.contains('-noshaders')) ClientPrefs.data.shaders = false;
		// -downscroll: prueba con las flechas abajo (no se guarda: solo esta partida)
		if (args.contains('-downscroll')) ClientPrefs.data.downScroll = true;
		// -middlescroll, -lowquality, -noflash y -rate 1.5: lo mismo con esas opciones (23/12/2026, tampoco se guardan)
		if (args.contains('-middlescroll')) ClientPrefs.data.middleScroll = true;
		if (args.contains('-lowquality')) ClientPrefs.data.lowQuality = true;
		if (args.contains('-noflash')) ClientPrefs.data.flashing = false;
		if (args.contains('-flash')) ClientPrefs.data.flashing = true; // las pruebas copian sus opciones: con esto, siempre con destellos (como -noflash, sin ellos)
		var rateIndex:Int = args.indexOf('-rate');
		if (rateIndex > -1 && rateIndex + 1 < args.length) ClientPrefs.data.gameplaySettings.set('songspeed', Std.parseFloat(args[rateIndex + 1]));

		// -loadquit: se cierra nada mas acabar de cargar (para abrir y cargar muchas veces seguidas)
		if (args.contains('-loadquit')) FlxG.signals.postStateSwitch.add(function() if (Std.isOfType(FlxG.state, PlayState)) Sys.exit(0));
		var stressIndex:Int = args.indexOf('-loadstress');
		if (stressIndex > -1)
		{
			backend.Difficulty.resetList();
			loadStress(Std.parseInt(args[stressIndex + 1]), song.split(','));
		}
		var tester:SongTester = new SongTester(song);
		tester.noHud = args.contains('-nohud');
		tester.quitAfterShots = args.contains('-quitaftershots');
		tester.noChars = args.contains('-nochars');
		readTimes(args, '-shots', tester.shots);
		// -winshots: en esos segundos escribe song_winshot.txt para que un script capture la ventana
		// real (PrintWindow), que si incluye videos y shaders
		readTimes(args, '-winshots', tester.winShots);
		readTimes(args, '-wallshots', tester.wallShots);
		readTimes(args, '-deathshots', tester.deathShots);
		var times:Array<Float> = [];
		readTimes(args, '-die', times);
		if (times.length > 0) tester.dieAt = times[0];
		times = [];
		readTimes(args, '-blast', times);
		if (times.length > 0) tester.blastAt = times[0];
		times = [];
		readTimes(args, '-deathconfirm', times);
		if (times.length > 0) tester.confirmAt = times[0] / 1000;
		DeathFilm.start(args, Math.isNaN(tester.dieAt) ? 0 : tester.dieAt / 1000);
		var hitIndex:Int = args.indexOf('-hit');
		if (hitIndex > -1 && hitIndex + 1 < args.length)
			tester.hitTypes = [for (type in args[hitIndex + 1].split(',')) type.trim()];
		var missIndex:Int = args.indexOf('-missevery');
		if (missIndex > -1 && missIndex + 1 < args.length) tester.missEvery = Std.parseInt(args[missIndex + 1]);
		tester.letGo = args.contains('-letgo');
		var skipIndex:Int = args.indexOf('-skip');
		if (skipIndex > -1 && skipIndex + 1 < args.length)
			tester.skipTypes = [for (type in args[skipIndex + 1].split(',')) type.trim()];
		times = [];
		readTimes(args, '-pause', times);
		if (times.length > 0) tester.pauseAt = times[0];
		tester.pauseConfirm = args.contains('-pauseconfirm');
		times = [];
		readTimes(args, '-exp', times);
		if (times.length > 0) tester.expAt = times[0];
		// -press "dodge@12.5,dodge@40": en esos segundos de cancion la accion cuenta como pulsada un fotograma
		// (Controls.testPresses; sin teclas simuladas). Para probar bombas, esquives, saltos...
		var animIndex:Int = args.indexOf('-animlog');
		if (animIndex > -1 && animIndex + 1 < args.length)
		{
			var bits:Array<String> = args[animIndex + 1].split(',');
			tester.animLogFrom = Std.parseFloat(bits[0]) * 1000;
			tester.animLogTo = Std.parseFloat(bits[bits.length - 1]) * 1000;
		}
		var pressIndex:Int = args.indexOf('-press');
		if (pressIndex > -1 && pressIndex + 1 < args.length)
		{
			for (part in args[pressIndex + 1].split(','))
			{
				var bits:Array<String> = part.trim().split('@');
				var seconds:Float = bits.length == 2 ? Std.parseFloat(bits[1]) : Math.NaN;
				if (!Math.isNaN(seconds)) tester.presses.push({time: seconds * 1000, key: bits[0].trim()});
			}
			tester.presses.sort((a, b) -> a.time < b.time ? -1 : (a.time > b.time ? 1 : 0));
		}
		// -start 400 (16/12/2026): la cancion empieza en ese segundo (PlayState.startOnTime, como "jugar desde aqui" del
		// editor de charts): para probar el final de una cancion larga sin esperarla entera
		var memIndex:Int = args.indexOf('-memreport');
		if (memIndex > -1 && memIndex + 1 < args.length) tester.memReportEvery = Std.parseFloat(args[memIndex + 1]) * 1000;
		tester.lifeLog = args.contains('-lifelog');
		var startIndex:Int = args.indexOf('-start');
		if (startIndex > -1 && startIndex + 1 < args.length)
		{
			var seconds:Float = Std.parseFloat(args[startIndex + 1]);
			if (!Math.isNaN(seconds) && seconds > 0) PlayState.startOnTime = seconds * 1000;
		}
		var holdIndex:Int = args.indexOf('-holdskip');
		if (holdIndex > -1 && holdIndex + 1 < args.length)
		{
			var bits:Array<String> = args[holdIndex + 1].split(',');
			tester.holdSkipFrom = Std.parseFloat(bits[0]);
			tester.holdSkipTo = bits.length > 1 ? Std.parseFloat(bits[1]) : tester.holdSkipFrom + 2;
			if (Math.isNaN(tester.holdSkipFrom) || Math.isNaN(tester.holdSkipTo)) tester.holdSkipFrom = -1;
		}
		var chainIndex:Int = args.indexOf('-chain');
		if (chainIndex > -1)
		{
			tester.chain = [];
			if (chainIndex + 1 < args.length)
				for (name in args[chainIndex + 1].split(',')) if (name.trim() != '' && name.trim() != '-') tester.chain.push(name.trim());
			times = [];
			readTimes(args, '-chainsec', times);
			if (times.length > 0) tester.chainSec = times[0] / 1000;
			var toIndex:Int = args.indexOf('-chainto');
			if (toIndex > -1 && toIndex + 1 < args.length) tester.chainTo = args[toIndex + 1];
			// -chainworld zz_x: el mundo al que vuelve con -chainto map (una copia zz_, nunca uno de los suyos)
			var worldIndex:Int = args.indexOf('-chainworld');
			if (worldIndex > -1 && worldIndex + 1 < args.length) OverworldState.curWorld = args[worldIndex + 1];
			// la partida del usuario no se toca: con -mute FlxG.save ya es una copia (TestSave.isolate)
			tester.log.push('Prueba encadenada: ${[song].concat(tester.chain).join(", ")}, ${tester.chainSec}s cada una, vuelta a ${tester.chainTo}');
		}
		FlxG.plugins.addPlugin(tester);
		FlxG.signals.preUpdate.add(tester.onPreUpdate);
		FlxG.signals.postUpdate.add(tester.onPostUpdate);
		FlxG.signals.preDraw.add(tester.onPreDraw);
		FlxG.signals.postDraw.add(tester.onPostDraw);
	}

	/** -loadstress <n>: carga n canciones seguidas sin jugarlas (lo que hace LoadingState con sus hilos) y lo apunta en
	 * load_stress.txt. Si una no acaba en 30 s escribe PARADO y se queda abierto, para sacar un volcado (23/12/2026). */
	@:access(states.LoadingState)
	static function loadStress(count:Int, songs:Array<String>)
	{
		var from:Float = Sys.time();
		for (i in 0...count)
		{
			var song:String = songs[i % songs.length];
			Paths.clearStoredMemory();
			Paths.clearUnusedMemory();
			backend.Song.loadFromJson(backend.Highscore.formatSong(song, 0), song);
			LoadingState.prepareToSong();
			LoadingState._startPool(); // como getNextState
			var start:Float = Sys.time();
			while (!LoadingState.checkLoaded())
			{
				Sys.sleep(0.001);
				if (Sys.time() - start < 30) continue;
				File.saveContent('load_stress.txt', 'PARADO en la carga ${i + 1} ($song): ${LoadingState.loaded} de ${LoadingState.loadMax}');
				while (true) Sys.sleep(1);
			}
			LoadingState._loaded();
			File.saveContent('load_stress.txt', '${i + 1} cargas en ${Math.round(Sys.time() - from)} s');
		}
		File.saveContent('load_stress.txt', 'BIEN: $count cargas en ${Math.round(Sys.time() - from)} s');
		Sys.exit(0);
	}

	/** -memreport: cuenta las texturas de filtros nuevas de cada camara (por camara y tamano) desde el ultimo informe. */
	@:access(openfl.display.DisplayObject)
	function countFilterBitmaps()
	{
		for (i => cam in FlxG.cameras.list)
		{
			if (cam == null || cam.flashSprite == null) continue;
			var spr = cam.flashSprite;
			var now:Array<Dynamic> = [spr.__cacheBitmapData, spr.__cacheBitmapData2, spr.__cacheBitmapData3];
			var before:Array<Dynamic> = filterBitmaps.get(cam);
			if (before != null)
				for (j in 0...3)
				{
					var bitmap:openfl.display.BitmapData = now[j];
					if (bitmap == null || bitmap == before[0] || bitmap == before[1] || bitmap == before[2]) continue;
					var key:String = 'cam$i ${bitmap.width}x${bitmap.height}';
					filterNew.set(key, (filterNew.exists(key) ? filterNew.get(key) : 0) + 1);
				}
			filterBitmaps.set(cam, now);
		}
	}

	static inline function mb(bytes:Float):String
		return Std.string(Math.round(bytes / 1048576));

	/** Memoria del juego por dentro: GC de hxcpp, graficos cacheados (con copia en RAM o solo textura) y lo que lleva Paths. */
	@:access(flixel.system.frontEnds.BitmapFrontEnd._cache)
	@:access(openfl.display.BitmapData)
	public static function memoryReport():String
	{
		var gcUse:Float = 0;
		var gcReserved:Float = 0;
		var gcLarge:Float = 0;
		#if cpp
		gcUse = cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_USAGE);
		gcReserved = cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_RESERVED);
		gcLarge = cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_LARGE); // bloques grandes (los pixeles de una imagen decodificada)
		#end
		var graphics:Int = 0;
		var ramBytes:Float = 0;
		var gpuBytes:Float = 0;
		var biggest:Array<{key:String, bytes:Float}> = [];
		for (key => graphic in FlxG.bitmap._cache)
		{
			if (graphic == null || graphic.bitmap == null) continue;
			graphics++;
			var bytes:Float = graphic.bitmap.width * graphic.bitmap.height * 4.0;
			if (graphic.bitmap.image != null) ramBytes += bytes;
			if (graphic.bitmap.__texture != null) gpuBytes += bytes;
			biggest.push({key: key, bytes: bytes});
		}
		biggest.sort((a, b) -> a.bytes > b.bytes ? -1 : (a.bytes < b.bytes ? 1 : 0));
		var top:String = [for (i in 0...Std.int(Math.min(4, biggest.length))) '${biggest[i].key.split("/").pop()} ${mb(biggest[i].bytes)}'].join(', ');
		var openflBitmaps:Int = 0;
		var openflSounds:Int = 0;
		var cache:openfl.utils.AssetCache = Std.downcast(openfl.utils.Assets.cache, openfl.utils.AssetCache);
		if (cache != null)
		{
			@:privateAccess for (_ in cache.bitmapData) openflBitmaps++;
			@:privateAccess for (_ in cache.sound) openflSounds++;
		}
		return 'GC ${mb(gcUse)} MB en uso / ${mb(gcReserved)} reservados / ${mb(gcLarge)} grandes | graficos $graphics (copia en RAM ${mb(ramBytes)} MB, textura ${mb(gpuBytes)} MB)'
			+ ' | Paths ${Lambda.count(Paths.currentTrackedAssets)} imagenes y ${Lambda.count(Paths.currentTrackedSounds)} sonidos | openfl $openflBitmaps imagenes y $openflSounds sonidos'
			+ (top != '' ? ' | mayores: $top' : '');
	}

	/** -chain: en la cancion sale a los chainSec segundos; fuera, mide, recolecta, mide y abre la siguiente. true = fotograma usado. */
	function updateChain(elapsed:Float):Bool
	{
		var play:PlayState = Std.downcast(FlxG.state, PlayState);
		if (menuTime < 0)
		{
			if (play == null || !started || FlxG.state.subState != null || Conductor.songPosition < chainSec * 1000) return false;
			log.push('[$song] en la cancion (${chainSec}s): ' + memoryReport());
			File.saveContent('song_memmark.txt', '$song en la cancion');
			menuTime = 0;
			menuStep = 0;
			if (chainTo == 'menu')
			{
				PlayState.instance.canResync = false;
				MusicBeatState.switchState(new MainMenuState());
			}
			else
			{
				if (chainTo == 'map') OverworldState.fromOverworld = true;
				substates.PauseSubState.exitToMenu();
			}
			return true;
		}
		if (play != null) return true; // aun saliendo
		menuTime += elapsed;
		if (FileSystem.exists('song_memmark.txt')) return true;
		switch (menuStep)
		{
			case 0 if (menuTime >= 4):
				log.push('[$song] fuera, 4 s despues (${Type.getClassName(Type.getClass(FlxG.state))}): ' + memoryReport());
				File.saveContent('song_memmark.txt', '$song fuera 4s');
				menuStep = 1;
			case 1 if (menuTime >= 5):
				#if cpp
				cpp.vm.Gc.run(true);
				cpp.vm.Gc.compact();
				#end
				menuStep = 2;
			case 2 if (menuTime >= 6.5):
				log.push('[$song] fuera, tras recolectar: ' + memoryReport());
				File.saveContent('song_memmark.txt', '$song fuera tras GC');
				menuStep = 3;
			case 3 if (menuTime >= 7.5):
				if (chain.length == 0)
				{
					finish();
					return true;
				}
				song = Paths.formatToSongPath(chain.shift());
				started = false;
				lastPos = 0;
				menuTime = -1;
				FlxTransitionableState.skipNextTransIn = true;
				MusicBeatState.switchState(new QuickSongState(song));
			default:
		}
		return true;
	}

	static function readTimes(args:Array<String>, flag:String, into:Array<Float>)
	{
		var index:Int = args.indexOf(flag);
		if (index < 0 || index + 1 >= args.length) return;
		for (part in args[index + 1].split(','))
		{
			var seconds:Float = Std.parseFloat(part);
			if (!Math.isNaN(seconds)) into.push(seconds * 1000);
		}
		into.sort((a, b) -> a < b ? -1 : (a > b ? 1 : 0));
	}

	public function new(song:String)
	{
		super();
		this.song = Paths.formatToSongPath(song);
	}

	/** Tweens, temporizadores, miembros de PlayState (y de todos sus grupos), notas y sprites de puntuación. */
	@:access(flixel.tweens.FlxTweenManager)
	@:access(flixel.util.FlxTimerManager)
	function objectCounts():String
	{
		var play:PlayState = PlayState.instance;
		var tweens:Int = FlxTween.globalManager._tweens.length;
		var timers:Int = FlxTimer.globalManager._timers.length;
		if (play == null) return 'tweens $tweens, timers $timers';
		var total:Int = 0;
		// lo que se dibuja: sprites visibles en pantalla y su area (en pantallas de 1280x720; cada uno, como mucho una
		// pantalla por camara), para ver si un tramo lento es de la grafica (mucha area con transparencia una encima de otra)
		var drawn:Int = 0;
		var area:Float = 0;
		var areas:Map<String, Float> = new Map();
		function noteDrawn(spr:FlxSprite)
		{
			if (!spr.exists || !spr.visible || spr.alpha <= 0.01) return;
			for (cam in spr.cameras)
			{
				if (cam == null || !cam.visible || cam.alpha <= 0.01 || !spr.isOnScreen(cam)) continue;
				var a:Float = Math.abs(spr.frameWidth * spr.scale.x * spr.frameHeight * spr.scale.y) * cam.zoom * cam.zoom;
				a = Math.min(a, cam.width * cam.height) / (FlxG.width * FlxG.height);
				drawn++;
				area += a;
				var name:String = Std.isOfType(spr, objects.Character) ? (cast spr : objects.Character).curCharacter
					: (spr.graphic != null && spr.graphic.key != null ? spr.graphic.key.split('/').pop() : Type.getClassName(Type.getClass(spr)));
				areas.set(name, (areas.exists(name) ? areas.get(name) : 0) + a);
			}
		}
		function count(group:flixel.group.FlxGroup.FlxTypedGroup<flixel.FlxBasic>, shown:Bool)
		{
			for (member in group.members)
			{
				if (member == null) continue;
				total++;
				if (Std.isOfType(member, flixel.group.FlxGroup.FlxTypedGroup))
				{
					var sub:flixel.group.FlxGroup.FlxTypedGroup<flixel.FlxBasic> = cast member;
					count(sub, shown && sub.exists && sub.visible);
				}
				else if (Std.isOfType(member, flixel.group.FlxSpriteGroup.FlxTypedSpriteGroup))
				{
					var sub:flixel.group.FlxSpriteGroup.FlxTypedSpriteGroup<Dynamic> = cast member;
					count(cast sub.group, shown && sub.exists && sub.visible);
				}
				else if (shown && Std.isOfType(member, FlxSprite)) noteDrawn(cast member);
			}
		}
		count(cast play, true);
		var top:Array<String> = [for (name in areas.keys()) name];
		top.sort(function(a, b) return areas.get(a) > areas.get(b) ? -1 : (areas.get(a) < areas.get(b) ? 1 : 0));
		var topText:String = [for (name in top.slice(0, 4)) '$name ${Math.round(areas.get(name) * 10) / 10}'].join(', ');
		return 'tweens $tweens, timers $timers, miembros ${play.members.length} (${total} en total), notas ${play.notes.length}, combo ${play.comboGroup.length}'
			+ ', dibujados $drawn (${Math.round(area * 10) / 10} pantallas: $topText), zoom ${Math.round(FlxG.camera.zoom * 100) / 100} / HUD ${Math.round(play.camHUD.zoom * 100) / 100}';
	}

	static function markMiss(note:objects.Note)
	{
		note.blockHit = true;
		note.extraData.set('testMiss', true);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (finished) return;

		// la consola de flixel se abre sola con los avisos de debug y taparia las capturas
		if (FlxG.debugger.visible) FlxG.debugger.visible = false;

		wallTime += elapsed;
		if (soundLog != null && wallTime >= soundLogNext) logSounds();

		if (noHud && Std.isOfType(FlxG.state, PlayState) && PlayState.instance != null && PlayState.instance.camHUD != null)
		{
			PlayState.instance.camHUD.visible = false;
			if (Main.fpsVar != null) Main.fpsVar.visible = false; // el contador de FPS tampoco
		}
		if (quitAfterShots && wroteWinShot && winShots.length < 1 && !FileSystem.exists('song_winshot.txt'))
		{
			log.push('QUITAFTERSHOTS: ultima captura recogida a ${Math.round(Conductor.songPosition) / 1000}s');
			finish();
			Sys.exit(0);
		}

		// -press: la pulsacion dura un fotograma
		if (Controls.testPresses.length > 0) Controls.testPresses = [];
		if (presses.length > 0 && Std.isOfType(FlxG.state, PlayState) && PlayState.instance != null && PlayState.instance.startedCountdown)
			while (presses.length > 0 && Conductor.songPosition >= presses[0].time)
			{
				var press = presses.shift();
				Controls.testPresses.push(press.key);
				log.push('PRESS ${press.key} a ${Math.round(Conductor.songPosition) / 1000}s');
			}
		// -holdskip: Esquivar mantenido cada fotograma de ese tramo de reloj
		if (holdSkipFrom >= 0 && wallTime >= holdSkipFrom && wallTime <= holdSkipTo)
		{
			Controls.testPresses.push('dodge');
			if (!holdSkipLogged)
			{
				holdSkipLogged = true;
				log.push('HOLDSKIP: Esquivar mantenido de ${holdSkipFrom}s a ${holdSkipTo}s de reloj (cancion en ${Math.round(Conductor.songPosition) / 1000}s)');
			}
		}
		if (wallTime > TIMEOUT)
		{
			log.push('TIMEOUT: la cancion no termino en ${TIMEOUT}s');
			finish();
			return;
		}

		// -wallshots: capturas de la ventana por tiempo real desde el arranque (lo que pasa antes de
		// que empiece la cancion, como la intro de chaos)
		if (wallShots.length > 0 && wallTime * 1000 >= wallShots[0] && !FileSystem.exists('song_winshot.txt'))
		{
			var seconds:String = Std.string(Math.round(wallShots.shift() / 100) / 10);
			File.saveContent('song_winshot.txt', '$song-wall-$seconds');
		}

		if (memReportEvery > 0) countFilterBitmaps();
		if (memReportEvery > 0 && Std.isOfType(FlxG.state, PlayState) && Conductor.songPosition >= memReportNext)
		{
			memReportNext = Conductor.songPosition + memReportEvery;
			var made:String = [for (key => count in filterNew) '$key x$count'].join(', ');
			filterNew.clear();
			memReport.push('${Math.round(Conductor.songPosition / 100) / 10}s (reloj ${Math.round(wallTime)}) ' + memoryReport()
				+ (made != '' ? ' | filtros nuevos: $made' : ''));
			try File.saveContent('mem_report.txt', memReport.join('\n')) catch (e:Dynamic) {}
		}

		if (chain != null && updateChain(elapsed)) return;

		if (deathTime >= 0)
		{
			updateDeath(elapsed);
			return;
		}

		// -exp: pantalla de EXP; capturas a los 0,4 s (contando) y a los 1,5 s (ya en 500) y se acaba
		if (expTime >= 0)
		{
			var before:Float = expTime;
			expTime += elapsed;
			if (before < 0.4 && expTime >= 0.4) File.saveContent('song_winshot.txt', '$song-exp-a');
			else if (before < 1.5 && expTime >= 1.5) File.saveContent('song_winshot.txt', '$song-exp-b');
			else if (expTime >= 2.2 && !FileSystem.exists('song_winshot.txt'))
			{
				log.push('Pantalla de EXP ensenada');
				finish();
			}
			return;
		}

		// -pause: menu de pausa abierto; a los 1.5 s se pide la captura de la ventana y se acaba
		if (pauseTime >= 0)
		{
			pauseTime += elapsed;
			if (pauseConfirm && pauseTime >= 0.6 && Std.isOfType(FlxG.state.subState, substates.PauseSubState))
			{
				pauseConfirm = false;
				cast(FlxG.state.subState, substates.PauseSubState).askConfirm('Restart Song');
			}
			if (pauseTime >= 1.5 && pauseTime < 100 && !FileSystem.exists('song_winshot.txt'))
			{
				File.saveContent('song_winshot.txt', '$song-pause');
				pauseTime = 100;
			}
			else if (pauseTime >= 100 && !FileSystem.exists('song_winshot.txt'))
			{
				log.push('Menu de pausa abierto: ${Type.getClassName(Type.getClass(FlxG.state.subState))}');
				finish();
			}
			return;
		}

		var play:PlayState = Std.downcast(FlxG.state, PlayState);
		if (play == null)
		{
			if (started)
			{
				log.push('Cancion terminada: ahora en ${Type.getClassName(Type.getClass(FlxG.state))}');
				finish();
			}
			return;
		}

		if (!started && play.startedCountdown)
		{
			started = true;
			log.push('Cancion "${PlayState.SONG.song}" empezada: escenario ${PlayState.SONG.stage}, ${play.boyfriend.curCharacter} vs ${play.dad.curCharacter}');
		}
		if (!started) return;

		if (Std.isOfType(FlxG.state.subState, GameOverSubstate) || Std.isOfType(FlxG.state.subState, substates.StarGambleOver))
		{
			log.push('GAME OVER en el segundo ${Math.round(lastPos / 100) / 10}');
			if (deathShots.length > 0 || confirmAt >= 0) deathTime = 0;
			else finish();
			return;
		}

		lastPos = Conductor.songPosition;
		if (Sys.args().contains('-retired')) checkRetired(play);
		if (play.attackHits >= 0 || play.spaceMisses >= 0) lastStars = [play.attackHits, play.spaceMisses, play.ratingPercent];
		lastStats = play.songStats();
		if (play.ratingsData != null) lastRatings = [for (r in play.ratingsData) '${r.name} ${r.hits}'].join(', ');
		if (hitTypes.length > 0)
		{
			// -hit <tipos>: el bot tambien pulsa esas notas (normalmente las ignora), p. ej. "Bad Poison"
			play.notes.forEachAlive(function(note:objects.Note)
			{
				if (note.mustPress && !note.wasGoodHit && hitTypes.contains(note.noteType) && note.strumTime <= Conductor.songPosition)
				{
					note.ignoreNote = false;
					play.goodNoteHit(note);
				}
			});
		}
		if (!notesMarked && (missEvery > 0 || letGo) && play.unspawnNotes.length > 0)
		{
			// -missevery y -letgo (20/12/2026): el bot no la toca (blockHit) y PlayState la cuenta como fallo aunque haya bot (testMiss)
			notesMarked = true;
			var heads:Int = 0;
			for (note in play.unspawnNotes)
			{
				if (!note.mustPress || note.isSustainNote) continue;
				heads++;
				var miss:Bool = missEvery > 0 && heads % missEvery == 0;
				if (miss) markMiss(note);
				for (i => piece in note.tail) if (miss || (letGo && i >= note.tail.length / 2)) markMiss(piece);
			}
		}
		if (skipTypes.length > 0)
		{
			// -skip <tipos>: el bot no las toca (con botplay, PlayState no pulsa las notas ignoreNote)
			for (note in play.unspawnNotes) if (skipTypes.contains(note.noteType)) note.ignoreNote = true;
			for (note in play.notes.members) if (note != null && skipTypes.contains(note.noteType)) note.ignoreNote = true;
		}
		if (expAt >= 0 && lastPos >= expAt)
		{
			expAt = -1;
			expTime = 0;
			play.showExpGain(backend.SongRewards.firstXP(backend.Song.loadedSongName), function() {}); // solo la pantalla: no suma EXP
			return;
		}
		if (pauseAt >= 0 && lastPos >= pauseAt && FlxG.state.subState == null)
		{
			pauseAt = -1;
			pauseTime = 0;
			log.push('Pausa abierta en el segundo ${Math.round(lastPos / 100) / 10}');
			play.openPauseMenu();
			return;
		}
		if (blastAt >= 0 && lastPos >= blastAt)
		{
			blastAt = -1;
			play.health -= 10; // como el laser de Chaos
			log.push('Ataque mortal en el segundo ${Math.round(lastPos / 100) / 10}: vida ${Math.round(play.health * 100) / 100}');
		}
		if (!Math.isNaN(dieAt) && lastPos >= dieAt)
		{
			dieAt = Math.NaN;
			log.push('Vida a 0 (forzado) en el segundo ${Math.round(lastPos / 100) / 10}');
			play.health = 0;
		}
		if (play.startedCountdown && !play.paused)
		{
			frames++;
			frameTime += elapsed;
			if (elapsed > worstFrame) worstFrame = elapsed;
			var now:Float = haxe.Timer.stamp();
			if (secStart < 0) secStart = now;
			secFrames++;
			if (animLogFrom >= 0 && lastPos >= animLogFrom && lastPos <= animLogTo)
			{
				inline function describe(char:objects.Character):String
				{
					if (char == null || char.isAnimationNull()) return '-';
					var frame:Int = @:privateAccess (char.isAnimateAtlas ? char.atlas.anim.curFrame : char.animation.curAnim.curFrame);
					return char.curCharacter + ' ' + char.getAnimationName() + '#' + frame + ' @' + Math.round(char.x) + ',' + Math.round(char.y)
						+ (char.visible ? '' : ' oculto') + (char.alpha < 1 ? ' alpha ' + Math.round(char.alpha * 100) / 100 : '');
				}
				animLog.push('${Math.round(lastPos)} ms (pulso ${Math.floor(lastPos / Conductor.crochet * 100) / 100}): bf ${describe(play.boyfriend)} | rival ${describe(play.dad)} | gf ${describe(play.gf)}'
					+ ' | cam ${Math.round(FlxG.camera.scroll.x + FlxG.camera.width / 2)},${Math.round(FlxG.camera.scroll.y + FlxG.camera.height / 2)}'
					+ ' -> ${Math.round(play.camFollow.x)},${Math.round(play.camFollow.y)}'
					+ ' [target ${FlxG.camera.target != null} lerp ${Math.round(FlxG.camera.followLerp * 1000) / 1000} cut ${play.inCutscene} freeze ${play.freezeCamera} speed ${play.cameraSpeed} camGame ${FlxG.camera == play.camGame}]');
			}
			var cam:flixel.FlxCamera = FlxG.camera;
			if (!Math.isNaN(lastScrollX))
			{
				var jump:Float = Math.sqrt(Math.pow(cam.scroll.x - lastScrollX, 2) + Math.pow(cam.scroll.y - lastScrollY, 2));
				if (jump > CAM_JUMP)
				{
					camJumps++;
					if (camJumpTimes.length < 12) camJumpTimes.push('${Math.round(lastPos / 100) / 10}s (${Math.round(jump)} px)');
				}
			}
			lastScrollX = cam.scroll.x;
			lastScrollY = cam.scroll.y;
			if (now - secStart >= 1)
			{
				var fps:Int = Math.round(secFrames / (now - secStart));
				var spent:Float = (now - secStart) * 1000 / secFrames;
				var perFrame:String = 'por fotograma ${Math.round(spent * 10) / 10} ms: update ${Math.round(updateMs / secFrames * 10) / 10}, draw ${Math.round(drawMs / secFrames * 10) / 10}, resto ${Math.round((spent - (updateMs + drawMs) / secFrames) * 10) / 10}';
				updateMs = 0;
				drawMs = 0;
				if (fps < worstSecond)
				{
					worstSecond = fps;
					worstSecondAt = lastPos / 1000;
				}
				if (fps < 60)
				{
					slowSeconds++;
					// tramos lentos (segundo de la cancion y FPS), para saber donde mirar
					var at:Int = Math.round(lastPos / 1000);
					var gap:Int = slowRanges.length > 0 ? at - slowRanges[slowRanges.length - 1][1] : -1;
					if (gap >= 0 && gap <= 2)
					{
						var range = slowRanges[slowRanges.length - 1];
						range[1] = at;
						if (fps < range[2]) range[2] = fps;
					}
					else if (slowRanges.length < 20)
					{
						slowRanges.push([at, at, fps]);
						slowStates.push('${at}s: ' + objectCounts() + ', ' + perFrame);
					}
				}
				secStart = now;
				secFrames = 0;
			}
		}

		while (shots.length > 0 && lastPos >= shots[0])
			capture(shots.shift(), play);

		// -lifelog (19/12/2026): la vida y los fallos de cada segundo, para probar objetos y cartas
		if (lifeLog && lastPos >= nextLife)
		{
			nextLife = (Math.floor(lastPos / 1000) + 1) * 1000;
			lives.push('${Math.round(lastPos / 1000)}:${Math.round(play.health * 1000) / 1000}/${play.songMisses}/${backend.Items.active.length}/${play.combo}'
				+ (play.gaugePeak >= 0 ? '/barra ${Math.round(play.gaugePeak)}' : ''));
		}
		if (noChars && shotsTaken > 0 && !FileSystem.exists('song_winshot.txt'))
		{
			for (char in [play.dad, play.boyfriend, play.gf]) if (char != null) char.visible = false;
		}
		if (winShots.length > 0 && lastPos >= winShots[0] && !FileSystem.exists('song_winshot.txt'))
		{
			var seconds:String = Std.string(Math.round(winShots.shift() / 100) / 10);
			if (noChars && shotsTaken == 0 && play.dad != null)
			{
				var box = play.dad.getScreenBounds(null, play.camGame);
				log.push('DADBOX ${Math.round(box.x)} ${Math.round(box.y)} ${Math.round(box.width)} ${Math.round(box.height)} visible=${play.dad.visible} alpha=${play.dad.alpha}');
			}
			File.saveContent('song_winshot.txt', '$song-$seconds');
			wroteWinShot = true;
			shotsTaken++;
		}
	}

	/** Game over abierto: capturas de ventana por tiempo real y, si se pidió, reintentar. */
	/** -retired: avisa si un personaje ya cambiado por otro se sigue viendo mas de medio segundo de cancion (23/12/2026). Algunas canciones lo hacen
	 * a proposito (varios que cantan a la vez): es una lista para mirar, no un fallo seguro. */
	var retiredSince:Map<String, Float> = [];
	function checkRetired(play:PlayState)
	{
		for (chars in [play.boyfriendMap, play.dadMap, play.gfMap])
			for (name => char in chars)
			{
				var key:String = (chars == play.boyfriendMap ? 'bf ' : chars == play.dadMap ? 'dad ' : 'gf ') + name;
				var seen:Bool = char != null && char != play.boyfriend && char != play.dad && char != play.gf && char.exists && char.visible && char.alpha > 0.05
					&& char.isOnScreen(play.camGame);
				if (!seen)
				{
					retiredSince.remove(key);
					continue;
				}
				if (!retiredSince.exists(key)) retiredSince.set(key, lastPos);
				else if (retiredSince.get(key) >= 0 && lastPos - retiredSince.get(key) > 500)
				{
					log.push('RETIRADO A LA VISTA: $key desde el segundo ${Math.round(retiredSince.get(key) / 100) / 10}');
					retiredSince.set(key, -1);
				}
			}
	}

	function updateDeath(elapsed:Float)
	{
		deathTime += elapsed;
		if (deathShots.length > 0 && deathTime * 1000 >= deathShots[0] && !FileSystem.exists('song_winshot.txt'))
		{
			var seconds:String = Std.string(Math.round(deathShots.shift() / 100) / 10);
			File.saveContent('song_winshot.txt', '$song-death-$seconds');
		}

		var gamble:substates.StarGambleOver = Std.downcast(FlxG.state.subState, substates.StarGambleOver);
		if (!confirmed && confirmAt >= 0 && deathTime >= confirmAt && gamble != null) // la pantalla de fallo de Star Gamble
		{
			confirmed = true;
			log.push('Reintentar pulsado a los ${Math.round(deathTime * 10) / 10} s del game over');
			gamble.leave(false);
		}
		var sub:GameOverSubstate = GameOverSubstate.instance;
		if (!confirmed && confirmAt >= 0 && deathTime >= confirmAt && sub != null)
		{
			if (GameOverSubstate.custom == null || GameOverSubstate.custom.canConfirm())
			{
				confirmed = true;
				log.push('Reintentar pulsado a los ${Math.round(deathTime * 10) / 10} s del game over');
				sub.endBullshit();
			}
			else if (deathTime >= confirmAt + 15)
			{
				confirmed = true;
				log.push('El game over no dejaba reintentar 15 s despues de pedirlo');
			}
		}

		var endAt:Float = confirmAt >= 0 ? (confirmed ? confirmAt + 4.5 : 1e9) : 0;
		if (deathShots.length == 0 && !FileSystem.exists('song_winshot.txt') && deathTime >= endAt)
		{
			if (confirmed) log.push('Despues de reintentar: ahora en ${Type.getClassName(Type.getClass(FlxG.state))}'
				+ (PlayState.instance != null ? ', segundo ${Math.round(Conductor.songPosition / 100) / 10}, puntos ${PlayState.instance.songScore}, fallos ${PlayState.instance.songMisses}, vida ${Math.round(PlayState.instance.health * 100) / 100}' : ''));
			finish();
		}
	}

	function capture(time:Float, play:PlayState)
	{
		var seconds:String = Std.string(Math.round(time / 100) / 10);
		var name:String = '$song-$seconds';
		try
		{
			var bmp:openfl.display.BitmapData = new openfl.display.BitmapData(FlxG.stage.stageWidth, FlxG.stage.stageHeight, false, 0xFF000000);
			bmp.draw(FlxG.stage);
			var png = bmp.encode(bmp.rect, new openfl.display.PNGEncoderOptions());
			if (!FileSystem.exists('song_shots')) FileSystem.createDirectory('song_shots');
			File.saveBytes('song_shots/$name.png', png);
			bmp.dispose();
			taken.push(name);
			log.push('Captura $name (paso ${play.curStep}, ${play.boyfriend.curCharacter} vs ${play.dad.curCharacter}, vida ${Math.round(play.health * 100) / 100}, '
				+ 'anim rival ${play.dad.getAnimationName()}, voz rival ${play.opponentVocals.length > 0 ? Std.string(play.opponentVocals.volume) : "-"}, '
				+ 'flechas ${[for (strum in play.playerStrums.members) Math.round(strum.x) + "," + Math.round(strum.y)].join(" ")})');
		}
		catch (e:Dynamic)
		{
			log.push('No se pudo guardar la captura $name: $e');
		}
	}

	function finish()
	{
		if (animLog.length > 0) File.saveContent('anim_log.txt', animLog.join('
'));
		if (finished) return;
		finished = true;
		if (lives.length > 0) log.push('Vida (segundo:vida/fallos/objetos en uso/combo): ' + lives.join(' '));
		if (backend.Items.active.length > 0)
			log.push('Objetos: EXP fija ${backend.Items.bonusXP(PlayState.SONG.song)} (P-Switch ${backend.Items.switchXP}, SICK! del final ${backend.Items.lateSicks}), cartas prestadas ${backend.Cards.lent.join('+')}'
				+ (PlayState.instance == null ? '' : ', precision +${Math.round(PlayState.instance.itemAccuracy() * 1000) / 10}%'));

		var play:PlayState = PlayState.instance;
		if (play != null) log.push('Final: segundo ${Math.round(lastPos / 100) / 10}, puntos ${play.songScore}, fallos ${play.songMisses}, vida ${Math.round(play.health * 100) / 100}');
		if (lastRatings.length > 0) log.push('Calificaciones: $lastRatings');
		if (lastStats != null) // lo que leen las misiones del mapa (21/12/2026)
		{
			var s:backend.OverworldData.SongStats = lastStats;
			log.push('Misiones: fallos ${s.misses}, sucias ${s.sloppy}, vida ${Math.round(s.health * 100)}%, corazones ${s.hearts}, objetos/cartas en uso ${s.gearUsed}, golpes del alma ${s.hits}, al bot ${states.stages.objects.SoulPhase.botTotal}');
			log.push('Misiones (2): combo ${s.combo}, notas malas ${s.bad}, vida minima ${Math.round(s.lowest * 100)}%, contador ${Math.round(s.gauge * 10) / 10}, marca ${s.own}, secreto ${s.secret}, salvado ${s.revived}, ESPACIO fallado ${s.space}');
		}
		if (lastStars != null)
			log.push('Estrellas: golpes ${lastStars[0]}, notas de ESPACIO falladas ${lastStars[1]}, precision ${Math.round(lastStars[2] * 10000) / 100}%');
		if (frames > 0)
			log.push('Rendimiento: ${Math.round(frames / frameTime)} FPS de media, peor fotograma ${Math.round(worstFrame * 1000)} ms');
			if (worstSecond < 9999)
				log.push('FPS reales: peor segundo $worstSecond FPS (cancion ${Math.round(worstSecondAt * 10) / 10}s), $slowSeconds segundos por debajo de 60');
			if (slowRanges.length > 0)
				log.push('Tramos por debajo de 60: ' + [for (r in slowRanges) '${r[0]}-${r[1]}s (${r[2]})'].join(', '));
			if (slowStates.length > 0)
				log.push('Al empezar cada tramo: ' + slowStates.join(' | ') + ' | al acabar: ' + objectCounts());
			log.push('Saltos de camara (> ${CAM_JUMP} px en un fotograma): $camJumps' + (camJumpTimes.length > 0 ? ' -> ' + camJumpTimes.join(', ') : ''));
		if (shots.length > 0) log.push('Capturas sin hacer (la cancion acabo antes): ${shots.length}');

		for (line in PlayState.testLog) log.push(line); // lo que apunta la cancion (-lockbot)
		File.saveContent('song_test.txt', log.join('\n') + '\n');
		trace('SONGTEST FIN');
		Sys.exit(0);
	}
}

/**
 * `-deathfilm <carpeta> <antes> <despues>` (28/12/2026, con `-die`): graba la muerte desde dentro, de `antes` segundos antes a `despues` segundos
 * despues, para ponerla al lado de un video del mod. Deja los fotogramas sin comprimir y boca abajo en `todo.raw` (RGBA, a 30 por segundo) y, en
 * `horas.txt`, la hora de cada uno y los segundos desde que se abrio el game over (negativo = todavia en la cancion; `-1000`, si aun no se sabe).
 * Lo pasa a laminas .claude/lineas/muerte.py; los sonidos, con `-recsound`. Las horas son las mismas en los dos archivos.
 */
class DeathFilm
{
	static var folder:String;
	static var times:sys.io.FileOutput;
	static var raw:sys.io.FileOutput;
	static var pixels:lime.utils.UInt8Array;
	static var from:Float;
	static var after:Float;
	static var died:Float = -1;
	static var last:Float = 0;

	public static function start(args:Array<String>, dieAt:Float)
	{
		var at:Int = args.indexOf('-deathfilm');
		if (at < 0 || at + 3 >= args.length || folder != null) return;
		folder = args[at + 1];
		from = dieAt - Std.parseFloat(args[at + 2]);
		after = Std.parseFloat(args[at + 3]);
		FileSystem.createDirectory(folder);
		times = File.write('$folder/horas.txt', false);
		raw = File.write('$folder/todo.raw', true);
		FlxG.fixedTimestep = false; // guardar fotogramas baja los FPS: que el juego vaya a su hora, no a camara lenta
		lime.app.Application.current.window.onRender.add(_ -> look(), false, -1000);
	}

	static function look()
	{
		if (raw == null) return;
		var now:Float = Sys.time();
		var dead:Bool = FlxG.state != null && Std.isOfType(FlxG.state.subState, GameOverSubstate);
		if (died < 0 && dead) died = now;
		var play:PlayState = Std.downcast(FlxG.state, PlayState);
		if (died < 0 && (play == null || play.startingSong || Conductor.songPosition / 1000 < from)) return;
		if (now - last < 1 / 31) return;
		last = now;
		if (died >= 0 && now - died > after)
		{
			raw.close();
			times.close();
			raw = null;
			return;
		}
		var window:lime.ui.Window = lime.app.Application.current.window;
		var wide:Int = Std.int(window.width * window.scale), high:Int = Std.int(window.height * window.scale);
		if (pixels == null)
		{
			pixels = new lime.utils.UInt8Array(wide * high * 4);
			File.saveContent('$folder/medidas.txt', '$wide $high');
		}
		if (pixels.length != wide * high * 4) return;
		lime.graphics.opengl.GL.readPixels(0, 0, wide, high, lime.graphics.opengl.GL.RGBA, lime.graphics.opengl.GL.UNSIGNED_BYTE, pixels);
		raw.writeFullBytes(pixels.buffer, 0, pixels.length);
		times.writeString('${Math.fround(now * 1000)} ${died < 0 ? -1000 : FlxMath.roundDecimal(now - died, 3)} ${Math.fround(Conductor.songPosition)}\n');
		times.flush();
	}
}
#end
