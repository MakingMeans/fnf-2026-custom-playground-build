package backend;

import backend.Raymond.RaymondLine;
import haxe.io.Path;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
 * Lo que Raymond toca del PC (decision del usuario, 25/12/2026; docs/specs/mischief.md), una sola vez cada cosa:
 *   - tras su charla del castillo de W5, diez txt suyos en el escritorio;
 *   - al caer del puente de W12, un fondo de pantalla suyo (y, si Wallpaper Engine esta abierto, lo para: lo taparia);
 *   - la primera vez que se entra en W14, cierra Steam. Nunca con un juego de Steam abierto: entonces dice cual es y se burla.
 *
 * Al empezar a jugar se avisa (states/NoticeState): aceptar o cerrar el juego. Todo se deshace con `UNDO_EVERYTHING.bat`, que esta en su carpeta desde ese
 * momento. No abre, mueve ni borra ningun archivo del jugador: solo escribe los suyos, y si ya hay uno que se llame igual, ese no. El nombre del juego de
 * Steam solo se ve en pantalla: ni se guarda ni se envia. Las pruebas (Main.isTestRun) no tocan nada: escriben en raymond_test/ (`-pranks`).
 */
class Mischief
{
	static inline final UNDO:String = 'UNDO_EVERYTHING.bat';
	static inline final WALLPAPER:String = 'raymond_was_here.jpg';
	static inline final KEPT:String = 'your_wallpaper';
	/** Wallpaper Engine: sus dos programas y la carpeta en la que lo instala Steam. */
	static final LIVE:Array<String> = ['wallpaper32.exe', 'wallpaper64.exe'];
	static inline final LIVE_FOLDER:String = 'wallpaper_engine';

	static var data:Dynamic = null;

	static function text():Dynamic
	{
		if (data == null) data = haxe.Json.parse(Paths.getTextFromFile('data/raymond/mischief.json'));
		return data;
	}

	static function lines(name:String):Array<RaymondLine>
	{
		return Raymond.read(Reflect.field(text(), name));
	}

	static inline function testing():Bool
		return Main.isTestRun();

	/** No se toca el PC: las pruebas y la partida de los eventos (backend/EventSave), que lo escriben en su carpeta. */
	static inline function pretend():Bool
		return testing() || EventSave.on && !EventSave.real;

	/** Aun no lo ha hecho en esta partida, el jugador acepto el aviso y (en las pruebas) se ha pedido. */
	static function due(field:String):Bool
	{
		if (testing()) return Sys.args().contains('-pranks');
		return FlxG.save.data.pcNotice == true && Reflect.field(FlxG.save.data, field) != true;
	}

	static function did(field:String)
	{
		Reflect.setField(FlxG.save.data, field, true);
		FlxG.save.flush();
	}

	// ------------------------------------------------------------------ el escritorio (W5)
	static function desktop():String
		return pretend() ? '${Raymond.sandbox()}/Desktop' : lime.system.System.desktopDirectory;

	/** Lo que anade a su charla de ese castillo. */
	public static function castleLines(world:String):Array<RaymondLine>
		return world == 'world5' && due('prankDesktop') ? lines('desktop_lines') : [];

	/** Pone los diez, uno detras de otro, con el juego en ventana para que se vean. */
	public static function fillDesktop()
	{
		if (!due('prankDesktop')) return;
		did('prankDesktop');
		writeUndo();
		ScreenGrip.release('desktop');
		var notes:Array<Array<String>> = text().desktop;
		for (i => note in notes)
			new flixel.util.FlxTimer().start(0.5 + i * 0.22, function(_)
			{
				leaveNote(note);
				FlxG.sound.play(Paths.sound('raymond/snd_squeak'), 0.5);
			});
	}

	/** Se acaba la charla: la pantalla vuelve a ser suya. */
	public static function deskDone()
		ScreenGrip.take('desktop');

	static function leaveNote(note:Array<String>)
	{
		#if sys
		try
		{
			if (pretend() && !FileSystem.exists(desktop())) FileSystem.createDirectory(desktop());
			var path:String = Path.join([desktop(), note[0]]);
			if (FileSystem.exists(path)) return; // sea de quien sea, no se pisa
			File.saveContent(path, [for (line in note.slice(1)) Raymond.fill(line)].concat(['', text().mark, '']).join('\r\n'));
		}
		catch (e:Dynamic) trace('Raymond no ha podido escribir en el escritorio');
		#end
	}

	/** Queda alguna de las diez en el escritorio. Solo se mira si estan esas, por su nombre. */
	public static function notesThere():Bool
	{
		#if sys
		for (note in (text().desktop : Array<Array<String>>)) if (FileSystem.exists(Path.join([desktop(), note[0]]))) return true;
		#end
		return false;
	}

	// ------------------------------------------------------------------ el fondo de pantalla (W12)
	/** Lo que dice al final de la caida, si lo ha cambiado. */
	public static var hung(default, null):Bool = false;

	public static function wallpaperLines():Array<RaymondLine>
		return hung ? lines('wallpaper_lines') : [];

	/** Guarda el que habia (una copia y como estaba puesto) y pone el suyo. */
	public static function changeWallpaper()
	{
		#if sys
		if (!due('prankWallpaper')) return;
		did('prankWallpaper');
		try
		{
			var mine:String = FileSystem.absolutePath(Path.join([Raymond.place(), 'offering_box', WALLPAPER])).replace('/', '\\');
			var before:String = pretend() ? '' : Native.wallpaper();
			var folder:String = Path.directory(Path.normalize(mine));
			if (!FileSystem.exists(folder)) FileSystem.createDirectory(folder);
			var live:String = liveWallpaper();
			var saved:Array<String> = undoLines(folder);
			var fresh:Bool = Path.withoutDirectory(before.replace('\\', '/')) != WALLPAPER;
			if (fresh) // si el de ahora ya es suyo (otra partida), el bueno es el guardado
			{
				var kept:String = '';
				if (before != '' && FileSystem.exists(before))
				{
					var kind:String = Path.extension(before).toLowerCase();
					kept = KEPT + '.' + (['jpg', 'jpeg', 'png', 'bmp'].contains(kind) ? kind : 'jpg');
					// si ya es la copia (se deshizo y el original no estaba), copiarla sobre si misma la vaciaria
					if (Path.normalize(before).toLowerCase() != Path.normalize(Path.join([folder, kept])).toLowerCase()) File.copy(before, Path.join([folder, kept]));
				}
				saved = [kept, before, Native.wallpaperStyle('WallpaperStyle'), Native.wallpaperStyle('TileWallpaper'), saved[4]];
			}
			if (live != '') saved[4] = live;
			// lo lee OfferingBox.exe al deshacerlo: la copia, donde estaba, como se ajustaba y el Wallpaper Engine que paro. De mentira, nunca: al
			// deshacer quitaria el de verdad (salvo al probar esto ultimo, con -live-wallpaper)
			if (live != '' || fresh && !pretend()) File.saveContent(Path.join([folder, 'undo.txt']), saved.join('\n') + '\n');
			File.copy(Paths.getPath('images/raymond/wallpaper.jpg', IMAGE), mine);
			OfferingBox.write(); // el .bat repone el fondo con su programa: que este
			writeUndo();
			hung = true;
			if (live != '') Native.launch(live, Path.directory(live.replace('\\', '/')).replace('/', '\\'), '-control stop');
			if (pretend()) File.saveContent('${Raymond.sandbox()}/wallpaper.txt', mine);
			else sys.thread.Thread.create(() -> Native.setWallpaper(mine)); // Windows avisa a todas las ventanas: puede tardar
		}
		catch (e:Dynamic) trace('Raymond no ha podido cambiar el fondo');
		#end
	}

	/**
	 * Donde esta Wallpaper Engine, si esta abierto; vacio si no. Pinta encima del fondo de Windows, y el de ella no se veia (le paso al usuario, 29/12/2026).
	 * No se cierra: se para con su propia orden, `-control stop` (help.wallpaperengine.io/en/functionality/cli.html), y al deshacerlo se le manda
	 * `-control play`. En las pruebas, solo uno de mentira y solo ese: `-live-wallpaper <su .exe>`, que tiene que estar abierto.
	 */
	static function liveWallpaper():String
	{
		var fake:String = testing() ? given('-live-wallpaper') : null;
		if (pretend() && fake == null) return '';
		for (name in LIVE)
		{
			var path:String = Native.programPath(name);
			var clean:String = Path.normalize(path.replace('\\', '/')).toLowerCase();
			if (path == '' || Path.withoutDirectory(Path.directory(clean)) != LIVE_FOLDER) continue;
			if (fake == null || clean == Path.normalize(fake.replace('\\', '/')).toLowerCase()) return path;
		}
		return '';
	}

	/** Las cinco lineas de undo.txt: la copia, donde estaba el fondo, sus dos ajustes y el Wallpaper Engine que paro (vacio: ninguno). */
	static function undoLines(folder:String):Array<String>
	{
		var out:Array<String> = [];
		#if sys
		var file:String = Path.join([folder, 'undo.txt']);
		if (FileSystem.exists(file)) out = [for (line in File.getContent(file).split('\n')) line.trim()];
		#end
		return [for (i in 0...5) out[i] ?? ''];
	}

	/** Lo que hace falta para reponer el fondo, si ahora mismo el del PC es el suyo: la partida de los eventos vacia su carpeta, y eso no se puede perder. */
	public static function backup(folder:String):Array<String>
	{
		#if sys
		if (!FileSystem.exists('$folder/undo.txt') || Path.withoutDirectory(Native.wallpaper().replace('\\', '/')) != WALLPAPER) return [];
		return FileSystem.readDirectory(folder).filter(name -> name == 'undo.txt' || name == WALLPAPER || name.startsWith('$KEPT.'));
		#else
		return [];
		#end
	}

	/** El fondo de ahora es el suyo. */
	public static function pictureThere():Bool
	{
		#if sys
		if (pretend()) return FileSystem.exists('${Raymond.sandbox()}/wallpaper.txt');
		#end
		return Path.withoutDirectory(Native.wallpaper().replace('\\', '/')) == WALLPAPER;
	}

	// ------------------------------------------------------------------ Steam (W14)
	/** Lo que dice al entrar por primera vez en W14; null: nada. */
	public static function steamLines():Array<RaymondLine>
	{
		if (!due('prankSteam')) return null;
		var fake:String = testing() ? given('-steam') : pretend() ? given('-steam') ?? 'on' : null; // off, on o el nombre de un juego
		var open:Bool = fake != null ? fake != 'off' : !testing() && Native.steamRunning();
		var app:Int = fake != null ? (fake == 'off' || fake == 'on' ? 0 : -1) : open ? Native.steamGame() : 0; // sin Steam abierto, un numero ahi es de una vez que se cerro mal
		var game:String = app == -1 ? fake : app != 0 ? gameName(app) : null;
		if (app == 0) return lines(open ? 'steam_closed' : 'steam_off');
		if (game == null) return lines('steam_game_unknown');
		return [for (line in lines('steam_game')) {face: line.face, text: line.text.replace('{GAME}', game), tone: line.tone, act: line.act}];
	}

	public static function steamDone()
		if (!testing()) did('prankSteam');

	/** Con la orden de siempre de Steam (`-shutdown`), que se despide como si lo cerrara el jugador. Si entretanto se ha abierto un juego, no. */
	public static function closeSteam()
	{
		if (testing())
		{
			#if sys File.saveContent('raymond_test/steam.txt', 'cerrado'); #end
			return;
		}
		if (!Native.steamRunning() || Native.steamGame() != 0) return;
		did('steamShut');
		shutNow = true;
		var exe:String = Native.steamPath('SteamExe').replace('/', '\\');
		#if sys
		if (exe != '' && FileSystem.exists(exe)) Native.launch(exe, Path.directory(exe.replace('\\', '/')).replace('/', '\\'), '-shutdown');
		#end
	}

	/** Lo ha cerrado desde que se abrio el juego: aun puede estar despidiendose. */
	static var shutNow:Bool = false;

	/** Lo cerro ella otro dia y vuelve a estar abierto. */
	public static function steamBack():Bool
		return pretend() ? testing() && given('-steam') == 'on' : !shutNow && Native.steamRunning();

	/** Como se llama ese juego, segun los archivos de Steam; null: no lo dicen. */
	static function gameName(app:Int):String
	{
		#if sys
		try
		{
			var root:String = Native.steamPath('SteamPath');
			var places:Array<String> = [root];
			var list:String = Path.join([root, 'steamapps', 'libraryfolders.vdf']);
			var find:EReg = ~/"path"\s+"([^"]+)"/;
			if (FileSystem.exists(list))
				for (line in File.getContent(list).split('\n')) if (find.match(line)) places.push(find.matched(1).replace('\\\\', '/'));
			for (place in places)
			{
				var file:String = Path.join([place, 'steamapps', 'appmanifest_$app.acf']);
				if (!FileSystem.exists(file)) continue;
				var name:EReg = ~/"name"\s+"([^"]+)"/;
				if (!name.match(File.getContent(file))) continue;
				var clean:String = ~/[^ -~]/g.replace(name.matched(1), '').trim(); // sin los simbolos de marca, que la letra no tiene
				return clean == '' ? null : clean;
			}
		}
		catch (e:Dynamic) {}
		#end
		return null;
	}

	static function given(name:String):String
	{
		var at:Int = Sys.args().indexOf(name);
		return at > -1 && at + 1 < Sys.args().length ? Sys.args()[at + 1] : null;
	}

	// ------------------------------------------------------------------ deshacerlo todo
	static inline final UNDONE:String = 'undone.txt';

	/** Se ha usado el .bat desde la ultima vez que se miro (deja una marca suya, que aqui se quita). */
	public static function undone():Bool
	{
		#if sys
		if (!FileSystem.exists(Path.join([Raymond.place(), 'offering_box', UNDONE]))) return false;
		Raymond.drop('offering_box/$UNDONE');
		return true;
		#else
		return false;
		#end
	}

	/** El .bat que lo deja como estaba. Quita del escritorio solo los que lleven su firma, y el fondo lo repone su programa (o, sin el, el registro). */
	public static function writeUndo()
	{
		var names:Array<String> = [for (note in (text().desktop : Array<Array<String>>)) note[0]];
		var live:String = undoLines(Path.join([Raymond.place(), 'offering_box']))[4].replace('%', '%%');
		var liveName:String = Path.withoutDirectory(live.replace('\\', '/'));
		var out:Array<String> = [
			'@echo off',
			'rem ' + Raymond.TITLE + ': puts your PC back the way it was. Safe to run at any time, as many times as you want.',
			'setlocal',
			'title Undo everything',
			'echo Putting everything back...',
			'set "DESK=%USERPROFILE%\\Desktop"',
			'for /f "tokens=2,*" %%a in (\'reg query "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\User Shell Folders" /v Desktop 2^>nul ^| find "REG_"\') do call set "DESK=%%b"',
			'rem 1. The letters on the desktop. Only the ones signed by her.'
		];
		for (name in names) out.push('if exist "%DESK%\\$name" findstr /c:"UNDO_EVERYTHING.bat takes this away" "%DESK%\\$name" >nul && del "%DESK%\\$name"');
		out = out.concat([
			'rem 2. The wallpaper you had.',
			'if not exist "%~dp0offering_box\\undo.txt" goto steam',
			'if exist "%~dp0${OfferingBox.EXE}" (',
			'  "%~dp0${OfferingBox.EXE}" undo',
			'  goto steam',
			')',
			'reg add "HKCU\\Control Panel\\Desktop" /v Wallpaper /t REG_SZ /d "" /f >nul',
			'for %%f in ("%~dp0offering_box\\$KEPT.*") do reg add "HKCU\\Control Panel\\Desktop" /v Wallpaper /t REG_SZ /d "%%~ff" /f >nul',
			'rundll32.exe user32.dll,UpdatePerUserSystemParameters 1, True',
			'echo If the wallpaper has not changed yet, it will after you sign in to Windows again.',
			live == '' ? 'rem    Wallpaper Engine was not open, so it was not touched.' : 'rem    She paused Wallpaper Engine. It only needs to be told to play again.',
			live == '' ? 'rem' : 'if exist "$live" tasklist /fi "imagename eq $liveName" /nh | "%SystemRoot%\\System32\\find.exe" /i "$liveName" >nul && start "" "$live" -control play',
			':steam',
			'rem 3. Steam was only closed, never touched. Open it whenever you want.',
			'if exist "%~dp0offering_box\\" echo done>"%~dp0offering_box\\$UNDONE"',
			'echo.',
			'echo Done. Steam, if it was closed, only needs to be opened again.',
			'echo This whole folder can be deleted when you finish the game.',
			'echo.',
			'pause',
			''
		]);
		Raymond.leave(UNDO, out.join('\r\n'));
	}
}
