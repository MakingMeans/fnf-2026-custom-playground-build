package backend;

import haxe.io.Path;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
 * Las cinco IAs son archivos (el usuario, 25/12/2026, al estilo de Doki Doki Literature Club; docs/specs/character-files.md): en VERY_IMPORTANT_STUFF hay
 * una carpeta por cada una, con su archivo dentro. La de Raymond, desde que se presenta; las demas, al descubrir su tienda.
 *
 *  - Llevar a una a la carpeta de otra: la siguiente vez que se abre el juego, charlan en vez de la intro (states/FileChatState) y despues vuelve a su casa.
 *  - Borrarla: vuelve sola. Gaster solo avisa; Femme, Tetoling y Spongephanes suben sus precios un 25 % hasta que se supera una cancion (y no lo dicen).
 *  - Escribir en el de una: se da cuenta (ella en el mapa, las demas en su tienda) y lo deja como estaba.
 *  - Raymond no se deja: con el juego abierto su archivo esta en uso y Windows no lo borra ni lo mueve; con el juego cerrado si, y al abrirlo vuelve riendose.
 *
 * Solo se tocan estos cinco archivos y sus carpetas. Los textos, en data/raymond/characters.json (y acts.json). Partida: `characterFiles` (los que ya estan
 * puestos), `fileHurt` (los que tienen algo que decir en su tienda), `fileGrudge` (los que han subido los precios), `fileWritten` (en los que alguien ha
 * escrito), `fileInk` (como se dejo cada uno) y `deleted_<quien>` (las veces que lo han borrado).
 */
class CharacterFiles
{
	/** Cuanto suben los precios (decision suya, 25/12/2026). */
	public static inline final GRUDGE:Float = 1.25;
	/** Cada cuanto se mira la carpeta, en segundos. */
	static inline final EVERY:Float = 2;

	/** Quien, su carpeta y su archivo. El orden es el de las parejas de characters.json. */
	public static final ALL:Array<Array<String>> = [
		['raymond', 'raymond', 'raymond.ray'], ['gaster', 'alabaster', 'alabaster.alb'], ['femme', 'infemme', 'infemme.ifm'], ['tetoling', 'tetoling', 'tetoling.tet'],
		['phanes', 'spongephanes', 'spongephanes.spg']
	];

	static var texts:Dynamic = null;
	/** El de Raymond, abierto mientras el juego lo este. */
	#if sys static var held:sys.io.FileInput = null; #end
	static var timer:Float = 0;

	public static function text():Dynamic
	{
		if (texts == null) texts = haxe.Json.parse(Paths.getTextFromFile('data/raymond/characters.json'));
		return texts;
	}

	static function on():Bool
		return FlxG.save.data != null && Raymond.phase > Raymond.NONE && (!Main.isTestRun() || Sys.args().contains('-files'));

	static function list(field:String):Array<String>
	{
		var saved:Dynamic = Reflect.field(FlxG.save.data, field);
		return saved != null && Std.isOfType(saved, Array) ? (saved : Array<String>) : [];
	}

	static function mark(field:String, who:String, on:Bool)
	{
		var now:Array<String> = list(field).filter(id -> id != who);
		if (on) now.push(who);
		Reflect.setField(FlxG.save.data, field, now);
		FlxG.save.flush();
	}

	/** Raymond, siempre; los demas, con su tienda ya vista. */
	static function known(who:String):Bool
		return who == 'raymond' || Shops.visited(who);

	static inline function home(who:Array<String>):String
		return Path.join([Raymond.place(), who[1], who[2]]);

	#if sys
	/** En casa de quien esta ahora: la suya, la de otro o null si lo han borrado. */
	static function where(who:Array<String>):String
	{
		for (host in ALL)
			if (host != who && FileSystem.exists(Path.join([Raymond.place(), host[1], who[2]]))) return host[0];
		return FileSystem.exists(home(who)) ? who[0] : null;
	}

	static function write(who:Array<String>, hurt:Bool)
	{
		var lines:Array<String> = (Reflect.field(text().files, who[0]) : Array<String>);
		if (hurt && Reflect.hasField(text().back, who[0])) lines = lines.concat(Reflect.field(text().back, who[0]));
		var content:String = lines.concat(['']).join('\r\n');
		Raymond.leave('${who[1]}/${who[2]}', content);
		setInk(who, content);
	}

	/** Como se dejo su archivo, para saber si alguien ha escrito en el. */
	static function setInk(who:Array<String>, content:String)
	{
		var ink:Dynamic = FlxG.save.data.fileInk ?? {};
		Reflect.setField(ink, who[0], haxe.crypto.Md5.encode(content));
		FlxG.save.data.fileInk = ink;
	}

	/** Las rayas que alguien ha anadido a su archivo; null si esta como se dejo. Vuelve a dejarlo como estaba. */
	static function written(who:Array<String>):Array<String>
	{
		if (!FileSystem.exists(home(who))) return null;
		var content:String = File.getContent(home(who));
		var ink:Dynamic = FlxG.save.data.fileInk ?? {};
		var before:String = Reflect.field(ink, who[0]);
		if (before == null) setInk(who, content);
		if (before == null || before == haxe.crypto.Md5.encode(content)) return null;
		var own:Array<String> = (Reflect.field(text().files, who[0]) : Array<String>);
		if (Reflect.hasField(text().back, who[0])) own = own.concat((Reflect.field(text().back, who[0]) : Array<String>));
		if (who[0] == 'raymond') letGo();
		write(who, false);
		hold();
		return content.replace('\r', '').split('\n').map(line -> line.trim()).filter(line -> line != '' && !Lambda.exists(own, mine -> mine.indexOf(line) > -1)); // un trozo de una suya no es nuevo
	}

	/** Que nadie pueda borrar el de Raymond: Windows no deja con el archivo abierto. */
	static function hold()
	{
		if (held != null) return;
		try held = File.read(home(ALL[0])) catch (e:Dynamic) {}
	}

	static function letGo()
	{
		if (held != null) held.close();
		held = null;
	}
	#end

	/** Main, al arrancar: a partir de aqui se vigila la carpeta. */
	public static function boot()
	{
		#if sys
		FlxG.signals.preUpdate.add(function()
		{
			timer += FlxG.elapsed;
			if (timer < EVERY || !started || Std.isOfType(FlxG.state, PlayState)) return;
			timer = 0;
			if (on()) watch();
		});
		#end
	}

	/**
	 * Alguien ha escrito en ellos (backend/PlayerActs, desde el mapa): 'file_edited' o 'file_erased' si es el de Raymond; los tenderos lo dicen en su tienda.
	 * Lo que se ha escrito en el de ella sale en pantalla; ni se guarda ni se envia.
	 */
	public static function touched():String
	{
		#if sys
		if (!on()) return null;
		for (who in ALL)
		{
			if (!list('characterFiles').contains(who[0])) continue;
			var added:Array<String> = written(who);
			if (added == null) continue;
			if (who[0] != 'raymond')
			{
				mark('fileWritten', who[0], true);
				continue;
			}
			FlxG.save.flush();
			var words:String = added.length < 1 ? '' : ~/[^ -~]/g.replace(added[0], '').trim();
			if (words.length > 40) words = words.substr(0, 38).trim() + '...';
			PlayerActs.words = words.replace('{', '(').replace('}', ')').replace('"', "'");
			return words == '' ? 'file_erased' : 'file_edited';
		}
		#end
		return null;
	}

	/** Cuantos archivos de mas hay en las cinco carpetas que acaban como el de Raymond: copias suyas. */
	public static function copies():Int
	{
		var count:Int = 0;
		#if sys
		if (on())
			for (who in ALL)
			{
				var folder:String = Path.join([Raymond.place(), who[1]]);
				if (FileSystem.exists(folder)) for (file in FileSystem.readDirectory(folder)) if (Path.extension(file).toLowerCase() == 'ray' && file != ALL[0][2]) count++;
			}
		#end
		return count;
	}

	/** Cuantas cosas que no son de nadie hay en la carpeta de Raymond. Solo se cuentan. */
	public static function gifts():Int
	{
		#if sys
		var folder:String = Path.join([Raymond.place(), ALL[0][1]]);
		if (on() && FileSystem.exists(folder))
			return FileSystem.readDirectory(folder).filter(file -> file != 'desktop.ini' && Path.extension(file).toLowerCase() != 'ray' && !Lambda.exists(ALL, who -> who[2] == file)).length;
		#end
		return 0;
	}

	/** Ya se ha mirado como quedo la carpeta con el juego cerrado (`arrival`): antes, vigilarla la arreglaria sin que nadie se enterase. */
	static var started:Bool = false;

	/** Pone los que falten. A quien se borra con el juego abierto, lo devuelve al momento. */
	static function watch()
	{
		#if sys
		try
		{
			for (who in ALL)
			{
				if (!known(who[0])) continue;
				var had:Bool = list('characterFiles').contains(who[0]);
				if (had && where(who) != null) continue;
				if (had) hurt(who);
				else
				{
					write(who, false);
					mark('characterFiles', who[0], true);
				}
			}
			hold();
		}
		catch (e:Dynamic) trace('No se pudieron mirar los archivos de personaje');
		#end
	}

	/** Lo han borrado: vuelve, y se acuerda. */
	static function hurt(who:Array<String>)
	{
		#if sys write(who, true); #end
		Raymond.count('deleted_${who[0]}');
		if (who[0] == 'raymond') return;
		mark('fileHurt', who[0], true);
		if (who[0] != 'gaster') mark('fileGrudge', who[0], true);
	}

	/**
	 * Lo que ha pasado con el juego cerrado, al abrirlo (TitleState): null, nada; 'folder_deleted', ya no esta la carpeta entera; 'raymond_deleted' (o
	 * 'raymond_deleted_again'), la borraron; 'all_deleted', a todos menos a ella; 'femme>tetoling', la primera esta en casa de la segunda. Los demas borrados vuelven sin mas. En una carpeta caben dos: si hay mas visitas, charla la primera y las otras se van a casa.
	 */
	public static function arrival():String
	{
		if (started) return null;
		started = true;
		#if debug
		var at:Int = Sys.args().indexOf('-file-chat');
		if (at > -1 && at + 1 < Sys.args().length) return Sys.args()[at + 1];
		#end
		#if sys
		if (!on()) return null;
		try
		{
			var visit:String = null;
			var here:Array<Array<String>> = ALL.filter(who -> list('characterFiles').contains(who[0]));
			if (here.length > 0 && !FileSystem.exists(Raymond.place()))
			{
				// no va con nadie en concreto: vuelve todo y no suben los precios
				for (who in here) write(who, false);
				if (FlxG.save.data.offeringBox != null) OfferingBox.write();
				if (FlxG.save.data.pcNotice == true) Mischief.writeUndo();
				PlayerActs.folderLost();
				return 'folder_deleted';
			}
			var others:Array<Array<String>> = here.filter(who -> who[0] != 'raymond');
			if (others.length > 1 && where(ALL[0]) != null && !Lambda.exists(others, who -> where(who) != null))
			{
				for (who in others) hurt(who);
				return 'all_deleted';
			}
			for (who in here)
			{
				var at:String = where(who);
				if (at == null)
				{
					hurt(who);
					if (who[0] == 'raymond') return Raymond.counted('deleted_raymond') > 1 ? 'raymond_deleted_again' : 'raymond_deleted';
				}
				else if (at != who[0])
				{
					// solo se visita a quien ya se conoce
					if (visit == null && list('characterFiles').contains(at)) visit = '${who[0]}>$at';
					else goHome(who);
				}
			}
			return visit;
		}
		catch (e:Dynamic) trace('No se pudieron mirar los archivos de personaje');
		#end
		return null;
	}

	/** Despues de la charla cada una vuelve a su carpeta. Si se cierra a medias, sigue alli y se repite. */
	public static function everyoneHome()
	{
		#if sys
		if (!on()) return;
		for (who in ALL) if (list('characterFiles').contains(who[0]) && where(who) != who[0]) goHome(who);
		hold();
		#end
	}

	static function goHome(who:Array<String>)
	{
		#if sys
		try
		{
			write(who, false);
			for (host in ALL)
			{
				var away:String = Path.join([Raymond.place(), host[1], who[2]]);
				if (host != who && FileSystem.exists(away)) FileSystem.deleteFile(away);
			}
		}
		catch (e:Dynamic) trace('${who[1]} no ha podido volver a su carpeta');
		#end
	}

	// ------------------------------------------------------------------ en su tienda
	/** Lo primero que dice en su tienda si lo han borrado, si han escrito en su archivo o si se cerro el juego alli dentro, una vez; null, nada. */
	public static function complaint(owner:String):Array<{text:String, face:String}>
	{
		if (!list('fileHurt').contains(owner))
		{
			if (!list('fileWritten').contains(owner)) return PlayerActs.shopLines(owner);
			mark('fileWritten', owner, false);
			return PlayerActs.shopText('shop_edited', owner);
		}
		mark('fileHurt', owner, false);
		if (Raymond.counted('deleted_$owner') > 1) return PlayerActs.shopText('shop_again', owner);
		return [for (line in (Reflect.field(text().shop, owner) : Array<Array<String>>)) {text: line[1], face: line[0]}];
	}

	public static function grudge(owner:String):Bool
		return list('fileGrudge').contains(owner);

	/** Se ha superado una cancion: se les pasa. */
	public static function songWon()
	{
		if (list('fileGrudge').length < 1) return;
		FlxG.save.data.fileGrudge = [];
		FlxG.save.flush();
	}

	/** La charla de esos dos, en el orden que sea: [quien, cara, texto]. */
	public static function chat(guest:String, host:String):Array<Array<String>>
	{
		var pair:Array<Array<String>> = Reflect.field(text().chats, '$guest+$host');
		if (pair == null) pair = Reflect.field(text().chats, '$host+$guest');
		var hello:Array<String> = Reflect.field(text().host, host), reply:Array<String> = Reflect.field(text().guest, guest);
		return [[host, hello[0], hello[1]], [guest, reply[0], reply[1]]].concat(pair != null ? pair : []);
	}

	/** Lo que dice Raymond ella sola, cuando lo que ha pasado no es una visita: [quien, cara, texto, tono]. */
	public static function alone(what:String):Array<Array<String>>
	{
		var lines:Array<Raymond.RaymondLine> = Reflect.hasField(text(), what) ? Raymond.read(Reflect.field(text(), what)) : PlayerActs.lines(what);
		return [for (line in lines) ['raymond', line.face, line.text, line.tone]];
	}

	public static function folder(who:String):String
		return Lambda.find(ALL, one -> one[0] == who)[1];
}
