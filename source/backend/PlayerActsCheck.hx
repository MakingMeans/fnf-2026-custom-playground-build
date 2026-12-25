package backend;

#if debug
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;

/**
 * Prueba de backend/PlayerActs y de los archivos de personaje, sin tocar nada del PC (`-acts-check`, con -mute): hace en `raymond_test/` cada cosa que podria
 * hacer el jugador y mira que se note, y que se note una sola vez. Deja el resultado en `acts_check.txt`.
 */
@:access(backend.PlayerActs)
@:access(backend.CharacterFiles)
@:access(backend.Mischief)
@:access(backend.Shops)
class PlayerActsCheck
{
	static var report:Array<String> = [];
	static var bad:Int = 0;

	static function check(what:String, got:Dynamic, want:Dynamic)
	{
		var ok:Bool = Std.string(got) == Std.string(want);
		if (!ok) bad++;
		report.push((ok ? 'OK    ' : 'FALLA ') + what + ' -> ' + Std.string(got) + (ok ? '' : ' (esperado: $want)'));
	}

	static function text(lines:Array<Raymond.RaymondLine>):String
		return lines == null ? null : Raymond.fill(lines[0].text);

	static function at(name:String):String
		return Path.join([Raymond.place(), name]);

	static function wipe(folder:String)
	{
		if (!folder.startsWith('raymond_test/') || !FileSystem.exists(folder)) return;
		for (name in FileSystem.readDirectory(folder))
		{
			var path:String = '$folder/$name';
			if (FileSystem.isDirectory(path)) wipe(path) else FileSystem.deleteFile(path);
		}
		FileSystem.deleteDirectory(folder);
	}

	/** Como si se cerrara y se volviera a abrir el juego. */
	static function again():String
	{
		CharacterFiles.letGo();
		CharacterFiles.started = false;
		return CharacterFiles.arrival();
	}

	public static function run():Int
	{
		var data:Dynamic = FlxG.save.data; // la copia de las pruebas
		for (field in Reflect.fields(data)) if (~/^(raymond|prank|desk|picture|box|steam|file|character|deleted_|left|shop_|openNow|offeringBox|shopVisits|gasterShops)/.match(field)) Reflect.deleteField(data, field);
		CharacterFiles.letGo();
		wipe('raymond_test/Documents');
		wipe('raymond_test/Desktop');
		if (FileSystem.exists('raymond_test/wallpaper.txt')) FileSystem.deleteFile('raymond_test/wallpaper.txt');

		check('sin conocerla, nada', PlayerActs.metBefore(), false);
		data.raymondPhase = Raymond.DONE;
		for (shop in ['gaster', 'femme', 'tetoling', 'phanes']) Shops.save('shopVisits', shop, 1);
		CharacterFiles.watch();
		check('los cinco archivos', [for (who in CharacterFiles.ALL) FileSystem.exists(CharacterFiles.home(who))], [true, true, true, true, true]);
		check('sin tocar nada', PlayerActs.look(), null);

		// escribir en ellos
		var hers:String = CharacterFiles.home(CharacterFiles.ALL[0]);
		var good:String = File.getContent(hers);
		File.saveContent(hers, good + 'hello {PC} there\r\n');
		check('escribir en el suyo', PlayerActs.look(), 'file_edited');
		check('lo que se escribio', PlayerActs.words, 'hello (PC) there');
		check('lo deja como estaba', File.getContent(hers) == good, true);
		check('solo una vez', PlayerActs.look(), null);
		File.saveContent(hers, good.substr(0, 20));
		check('borrar una parte', PlayerActs.look(), 'file_erased');
		File.saveContent(CharacterFiles.home(CharacterFiles.ALL[2]), 'napkin');
		check('escribir en el de Infemme: Raymond no dice nada', PlayerActs.look(), null);
		check('lo dice ella', CharacterFiles.complaint('femme') != null, true);
		check('una vez', CharacterFiles.complaint('femme'), null);
		check('sin subir los precios', CharacterFiles.grudge('femme'), false);

		// copias y regalos
		File.saveContent(at('raymond/raymond - copia.ray'), 'x');
		check('una copia', PlayerActs.look(), 'copied');
		check('una vez', PlayerActs.look(), null);
		FileSystem.deleteFile(at('raymond/raymond - copia.ray'));
		check('quitarla', PlayerActs.look(), null);
		File.saveContent(at('alabaster/raymond2.ray'), 'x');
		check('otra copia, en otra carpeta', PlayerActs.look(), 'copied');
		File.saveContent(at('raymond/flor.png'), 'x');
		check('un regalo', PlayerActs.look(), 'gift');
		check('una vez', PlayerActs.look(), null);

		// sus cartas, su programa, el escritorio y el fondo
		Raymond.leave('carta.txt', 'x');
		PlayerActs.letter('carta.txt');
		check('la carta sigue ahi', PlayerActs.look(), null);
		FileSystem.deleteFile(at('carta.txt'));
		check('tirar una carta', PlayerActs.look() + ' ' + PlayerActs.missing, 'letters_gone 1');
		check('una vez', PlayerActs.look(), null);
		OfferingBox.write();
		check('su programa, en su sitio', PlayerActs.look(), null);
		FileSystem.deleteFile(at(OfferingBox.EXE));
		check('tirar su programa', PlayerActs.look(), 'shop_gone');
		check('una vez', PlayerActs.look(), null);
		data.prankDesktop = data.prankWallpaper = true;
		check('escritorio que nunca llego a tener notas', PlayerActs.look(), null);
		var note:Array<String> = Mischief.text().desktop[0];
		Mischief.leaveNote(note);
		File.saveContent('raymond_test/wallpaper.txt', 'x');
		check('puestos', PlayerActs.look(), null);
		FileSystem.deleteFile('raymond_test/Desktop/${note[0]}');
		check('recoger el escritorio', PlayerActs.look(), 'desk_clean');
		FileSystem.deleteFile('raymond_test/wallpaper.txt');
		check('quitar el fondo', PlayerActs.look(), 'picture_gone');
		check('una vez', PlayerActs.look(), null);
		Raymond.leave('offering_box/undone.txt', 'done');
		check('usar el .bat', PlayerActs.look(), 'undone');
		check('una vez', PlayerActs.look(), null);
		data.deskSeen = data.pictureSeen = null;
		Raymond.leave('offering_box/undone.txt', 'done');
		check('usarlo antes de tiempo', PlayerActs.look(), 'undone_early');

		// con el juego cerrado
		check('abrir sin haber tocado nada', again(), null);
		CharacterFiles.letGo();
		FileSystem.deleteFile(hers);
		check('borrarla', again(), 'raymond_deleted');
		check('sus frases', CharacterFiles.alone('raymond_deleted').length > 3, true);
		FileSystem.deleteFile(hers);
		check('borrarla otra vez', again(), 'raymond_deleted_again');
		for (who in CharacterFiles.ALL.slice(1)) FileSystem.deleteFile(CharacterFiles.home(who));
		check('a todos menos a ella', again(), 'all_deleted');
		check('vuelven', FileSystem.exists(CharacterFiles.home(CharacterFiles.ALL[3])), true);
		check('y suben los precios', CharacterFiles.grudge('tetoling'), true);
		CharacterFiles.complaint('phanes');
		FileSystem.deleteFile(CharacterFiles.home(CharacterFiles.ALL[4]));
		CharacterFiles.watch();
		check('la segunda vez, otra frase', CharacterFiles.complaint('phanes')[0].text.startsWith('Deleted AGAIN'), true);
		CharacterFiles.letGo();
		wipe(Raymond.place());
		check('la carpeta entera', again(), 'folder_deleted');
		check('vuelve todo', FileSystem.exists(hers) && FileSystem.exists(at(OfferingBox.EXE)), true);
		check('sin mas quejas', PlayerActs.look(), null);
		CharacterFiles.goHome(CharacterFiles.ALL[2]);
		FileSystem.rename(CharacterFiles.home(CharacterFiles.ALL[2]), at('tetoling/infemme.ifm'));
		check('una visita', again(), 'femme>tetoling');

		// cerrar a mitad
		PlayerActs.left = 'scene';
		var said:Array<String> = [];
		for (times in 1...7)
		{
			data.raymondClosed = times;
			var line:String = text(PlayerActs.closedLines('closed'));
			check('cerrarla $times veces: no se repite', said.contains(line), false);
			said.push(line);
		}
		PlayerActs.left = 'curse';
		check('cerrar para librarse de la maldicion', text(PlayerActs.closedLines('castle_closed')), 'You saw it coming and you closed the window! Clever!');
		PlayerActs.cut = true;
		check('si se apago de golpe, no le echa la culpa', text(PlayerActs.closedLines('castle_closed')), '...What was that? Everything went black.');
		PlayerActs.left = 'song|Weathergirl';
		PlayerActs.calling = null;
		check('cerrar en una cancion: viene', PlayerActs.visiting(), true);
		check('lo dice', PlayerActs.visitLines().length, 1);
		check('una vez', PlayerActs.visitLines(), null);
		check('el nombre', PlayerActs.song(), 'Weathergirl');
		data.leftShop = 'shop|gaster';
		check('cerrar en una tienda: las demas no dicen nada', CharacterFiles.complaint('tetoling') != null && CharacterFiles.complaint('tetoling') == null, true);
		CharacterFiles.complaint('gaster');
		check('el suyo, si', CharacterFiles.complaint('gaster') != null, true);
		check('una vez', CharacterFiles.complaint('gaster'), null);
		data.leftShop = 'duel|femme';
		CharacterFiles.complaint('femme');
		check('huir de un duelo', CharacterFiles.complaint('femme')[0].text.startsWith('You walked out'), true);
		PlayerActs.resuming = true;
		check('cerrar en la ultima charla', text(PlayerActs.finaleLines('talk')), '...You closed it.');
		check('una vez', PlayerActs.finaleLines('talk').length, 0);
		data.raymondPhase = Raymond.NONE;
		check('partida nueva, misma carpeta', PlayerActs.metBefore(), true);

		report.unshift(bad == 0 ? 'TODO BIEN (${report.length})' : 'FALLAN $bad de ${report.length}');
		File.saveContent('acts_check.txt', report.join('\n') + '\n');
		return bad;
	}
}
#end
