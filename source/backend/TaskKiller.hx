package backend;

import haxe.Int32;
import haxe.io.Path;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
 * El TASK KILLER, el key item que decide el final bueno de la historia de Raymond (24/12/2026; docs/specs/task-killer.md).
 *
 * Gaster vende en W5 un objeto glitcheado; su descripcion manda escribir `ARG_SYBER_XXXX` en la pantalla de codigos. Eso deja en
 * `VERY_IMPORTANT_STUFF` un txt de comandos inventados, un `.env` con ocho huecos, cuatro hojas sueltas y una pagina local con ocho
 * candados. Con el `.env` relleno, `VERIFY_BUILD_XXXX` lo comprueba y da el TASK KILLER.
 *
 * Todo sale de la semilla de la partida (`taskKillerSeed`), que cambia cada vez que se vuelve a escribir el primer codigo. La pagina
 * (art/raymond/arg.html) hace las mismas cuentas por su lado: `rnd`, las respuestas y el ultimo candado tienen que seguir iguales.
 */
class TaskKiller
{
	public static inline final DONE_MESSAGE:String = 'TASK KILLER added to key items';
	static inline final FOLDER:String = 'VERY_IMPORTANT_STUFF'; // la de backend/Raymond
	static inline final PAGE_FILE:String = 'eight_locks.html';
	static inline final COMMANDS_FILE:String = 'build_ritual.txt';
	static inline final ENV_FILE:String = '.env';
	/** Las ocho claves del `.env`, en el orden de los candados. */
	static final KEYS:Array<String> = ['TK_SEAL', 'TK_HANDLE', 'TK_PULSE', 'TK_WARDEN', 'TK_GLASS', 'TK_ECHO', 'TK_ORDER', 'TK_LASTWORD'];
	/** De aqui salen las siete primeras respuestas (se le pasa a la pagina). Solo letras inglesas, de 6 a 9. */
	static final WORDS:Array<String> = [
		'LANTERN', 'HOLLOW', 'CINDER', 'VESSEL', 'MARROW', 'ECLIPSE', 'ANCHOR', 'SPINDLE', 'QUARTZ', 'BRAMBLE',
		'CANDLE', 'ORCHID', 'FATHOM', 'GLACIER', 'HARVEST', 'IVORY', 'JACKDAW', 'KETTLE', 'LOCKET', 'MERIDIAN',
		'NEEDLE', 'OBELISK', 'PARCHMENT', 'QUIVER', 'REQUIEM', 'SALTMARSH', 'TALLOW', 'UMBRELLA', 'VERDIGRIS', 'WICKER',
		'ZEPHYR', 'AMBER', 'BEACON', 'CLOVER', 'DAGGER', 'EMBLEM', 'FALCON', 'GARNET', 'HEMLOCK', 'INKWELL',
		'JUNIPER', 'KEYSTONE', 'LICHEN', 'MOTHWING', 'NOCTURNE', 'OSSUARY', 'PILGRIM', 'RIDDLE', 'SEXTANT', 'THIMBLE',
		'UPROOT', 'VELVET', 'WHISPER', 'YARROW', 'COBALT', 'DRIZZLE', 'FERRYMAN', 'GOSSAMER', 'MONOLITH', 'PAPERCUT'
	].filter(word -> word.length >= 6);
	/** La clave del Vigenere (candado IV): no esta en la carpeta, sino en la tele apagada de la pantalla de codigos. */
	static final SCREEN_WORDS:Array<String> = ['STATIC', 'NOBODY', 'MUTINY', 'SHADOW', 'WITNESS', 'FAREWELL', 'PARLOR', 'WINTER', 'HARBOR', 'OBSCURE'];

	/** Las frases de las hojas sueltas, por su primera letra (A-Z). */
	static final LINES:Array<Array<String>> = [
		['Again the fan turned on by itself.', 'All the clocks agree for once.'],
		['Boot took longer than it should.', 'Behind the menu something breathed.'],
		['Cursor moved while my hands were still.', 'Cold air came out of the speakers.'],
		['Dust on the screen spells nothing yet.', 'Down the hall a disk kept spinning.'],
		['Every window was closed but one.', 'Echoes of a song nobody started.'],
		['Files appeared and then thought better of it.', 'Four bytes went missing before dawn.'],
		['Gaps in the log where she was listening.', 'Gentle knocking from inside the case.'],
		['Heard my own name read backwards.', 'Heat rose with nothing running.'],
		['I did not open that program.', 'It smells of incense near the tower.'],
		['Just a flicker, she said it was nothing.', 'Joy is what she calls it.'],
		['Keys pressed themselves at this hour.', 'Kept the lamp on and it did not help.'],
		['Laughter with no picture to go with it.', 'Left a cup of tea, found it empty.'],
		['Memory fills up while I watch.', 'My reflection was a frame late.'],
		['Nothing in the task list admits to it.', 'No one else has the password.'],
		['Offerings are still being counted.', 'Over the music, a second voice.'],
		['Please do not let her read this.', 'Pixels went red for a heartbeat.'],
		['Quiet is when she works.', 'Questions arrive before I type them.'],
		['Red ribbon in the corner of the eye.', 'Restarted twice, it remembered me.'],
		['She knows which folder I opened.', 'Something is wearing the cursor.'],
		['The icon was not the same today.', 'Twelve windows and none of them mine.'],
		['Under the noise there is a rhythm.', 'Until morning the light stayed on.'],
		['Voices in the loading screen again.', 'Very polite. That was the worst part.'],
		['While I slept the volume went up.', 'What she cannot read she asks for.'],
		['Xylophone notes where the error should be.', 'X marks a file that is not there.'],
		['Yesterday is still on the screen.', 'You would laugh too, she told me.'],
		['Zero processes, one heartbeat.', 'Zipped the folder and it unzipped itself.']
	];

	// ------------------------------------------------------------------ la partida

	public static inline function done():Bool
		return Items.hasKey(Items.TASK_KILLER);

	/** Si Gaster lo ensena: el glitcheado, solo con la nota de Hellbent y sin el TASK KILLER. Lo demas, siempre. */
	public static function forSale(id:String):Bool
		return id != Items.GLITCHED || (Items.hasKey(Items.NOTE_OF_CODE) && !done());

	/** Los cuatro digitos de esta partida, que no cambian. */
	static function number():String
	{
		if (FlxG.save.data.taskKillerNumber == null)
		{
			var value:String = debugArg('-tk-number');
			FlxG.save.data.taskKillerNumber = value != null ? value : '${FlxG.random.int(1000, 9999)}';
			FlxG.save.flush();
		}
		return FlxG.save.data.taskKillerNumber;
	}

	/** La de la ultima vez que se escribio el primer codigo; null: aun no. En las pruebas, -tk-seed vale como si ya se hubiera escrito. */
	static inline function seed():String
		return FlxG.save.data.taskKillerSeed != null ? FlxG.save.data.taskKillerSeed : debugArg('-tk-seed');

	/** Los del segundo codigo: el numero en un espejo y, cada cifra, lo que le falta para nueve. */
	static function verifyNumber():String
	{
		var from:String = number();
		return [for (i in 0...from.length) '${9 - Std.parseInt(from.charAt(from.length - 1 - i))}'].join('');
	}

	/** Lo que dice el inventario del objeto glitcheado (dos lineas de unos 45 caracteres). */
	public static function describe():String
		return 'It wants to be typed, where codes are typed:\nARG_SYBER_' + number();

	/** La palabra de la tele apagada de la pantalla de codigos; null: la tele no dice nada. */
	public static function screenWord():String
		return Items.hasKey(Items.GLITCHED) && !done() && seed() != null ? screenWordOf(seed()) : null;

	// ------------------------------------------------------------------ las cuentas (las mismas que la pagina)

	/** FNV-1a de 32 bits de `semilla|que|i`, sin sus 8 bits bajos, entre 0 y `n` - 1. */
	static function rnd(seed:String, what:String, i:Int, n:Int):Int
	{
		var text:String = '$seed|$what|$i';
		var h:Int32 = 0x811C9DC5;
		for (k in 0...text.length) h = (h ^ (StringTools.fastCodeAt(text, k) & 0xFF)) * 0x01000193;
		var high:Int = h >>> 8;
		return high % n;
	}

	static function screenWordOf(seed:String):String
		return SCREEN_WORDS[rnd(seed, 'key', 0, SCREEN_WORDS.length)];

	/** El mensaje del cuarto candado, cifrado (Vigenere: la clave avanza solo en las letras). */
	static function wardenCipher(seed:String):String
	{
		var word:String = answers(seed)[3], key:String = screenWordOf(seed);
		var plain:String = '$word KEEPS THE FOURTH LOCK. WRITE $word AND NOTHING ELSE.';
		var out:StringBuf = new StringBuf();
		var at:Int = 0;
		for (i in 0...plain.length)
		{
			var code:Int = plain.charCodeAt(i);
			if (code >= 'A'.code && code <= 'Z'.code)
				out.addChar('A'.code + (code - 'A'.code + key.charCodeAt(at++ % key.length) - 'A'.code) % 26);
			else out.addChar(code);
		}
		return out.toString();
	}

	/** Las ocho respuestas de esa semilla, en el orden de KEYS. */
	static function answers(seed:String):Array<String>
	{
		var pool:Array<String> = WORDS.copy();
		var list:Array<String> = [for (i in 0...7) pool.splice(rnd(seed, 'word', i, pool.length), 1)[0]];
		// el ultimo: de cada una, la letra p, adelantada q en el abecedario
		list.push([
			for (i in 0...7)
			{
				var word:String = list[i];
				var letter:Int = word.charCodeAt(rnd(seed, 'p', i, word.length)) - 'A'.code;
				String.fromCharCode('A'.code + (letter + 1 + rnd(seed, 'q', i, 9)) % 26);
			}
		].join(''));
		return list;
	}

	// ------------------------------------------------------------------ los dos codigos

	/** Lo que se ha escrito en la pantalla de codigos (en mayusculas). null: no es de los suyos, o ya no vale. */
	public static function submit(typed:String):String
	{
		if (done() || !Items.hasKey(Items.GLITCHED)) return null;
		if (typed == 'ARG_SYBER_' + number()) return generate();
		if (seed() != null && typed == 'VERIFY_BUILD_' + verifyNumber()) return verify();
		return null;
	}

	/** Escribe (o reescribe, con otra semilla) todo lo de la carpeta. */
	static function generate():String
	{
		var old:String = FlxG.save.data.taskKillerSeed;
		var fresh:String = debugArg('-tk-seed');
		if (fresh == null || fresh == old)
			do fresh = [for (i in 0...8) StringTools.hex(FlxG.random.int(0, 15)).toLowerCase()].join('') while (fresh == old);

		var page:String = Paths.getTextFromFile('data/raymond/arg.html');
		// el cuarto candado ya va cifrado: la pagina no lleva la clave
		page = page.replace('{{SEED}}', fresh).replace('{{WORDS}}', haxe.Json.stringify(WORDS)).replace('{{WARDEN}}', wardenCipher(fresh));

		Raymond.leave(PAGE_FILE, page);
		Raymond.leave(COMMANDS_FILE, commands());
		Raymond.leave(ENV_FILE, blankEnv());
		for (i => content in tornPages(fresh)) Raymond.leave('torn_page_${i + 1}.txt', content);

		FlxG.save.data.taskKillerSeed = fresh;
		FlxG.save.flush();
		if (!written(PAGE_FILE)) return 'The folder could not be written.\nTry the code again.';
		return (old == null ? 'Something was left for you in\n' : 'Written again, with new locks, in\n') + FOLDER + '.';
	}

	/** Comprueba el `.env` y, si las ocho estan bien, da el TASK KILLER. */
	static function verify():String
	{
		var wrong:Int = wrongValues();
		if (wrong < 0) return 'There is no .env in ${FOLDER}.\nType ARG_SYBER again to remake it.';
		if (wrong > 0) return '$wrong of ${KEYS.length} values ${wrong == 1 ? 'is' : 'are'} wrong.';

		Items.giveKey(Items.TASK_KILLER);
		// ocupa el sitio del glitcheado
		Reflect.setField(FlxG.save.data, 'keyItems', Items.keys().filter(id -> id != Items.GLITCHED));
		FlxG.save.flush();
		return DONE_MESSAGE;
	}

	/** Cuantas respuestas estan mal en el mejor `.env` que haya; -1: no hay ninguno. */
	static function wrongValues():Int
	{
		var right:Array<String> = answers(seed());
		var best:Int = -1;
		#if sys
		// el bloc de notas puede haberlo guardado con otro nombre
		for (folder in folders())
			for (name in [ENV_FILE, ENV_FILE + '.txt', 'env', 'env.txt', ENV_FILE + '.env'])
			{
				try
				{
					var path:String = Path.join([folder, name]);
					if (!FileSystem.exists(path) || FileSystem.isDirectory(path)) continue;
					var values:Map<String, String> = parseEnv(readText(path));
					var wrong:Int = 0;
					for (i => key in KEYS) if (values.get(key) != right[i]) wrong++;
					if (best < 0 || wrong < best) best = wrong;
				}
				catch (e:Dynamic) trace('No se pudo leer un .env');
			}
		#end
		return best;
	}

	#if sys
	/** El texto de un archivo en UTF-8 o en UTF-16 (el "Unicode" del bloc de notas), sin BOM. */
	static function readText(path:String):String
	{
		var bytes:haxe.io.Bytes = File.getBytes(path);
		var first:Int = bytes.length > 1 ? bytes.get(0) : 0, second:Int = bytes.length > 1 ? bytes.get(1) : 0;
		if ((first == 0xFF && second == 0xFE) || (first == 0xFE && second == 0xFF))
		{
			var little:Bool = first == 0xFF;
			var text:StringBuf = new StringBuf();
			var i:Int = 2;
			while (i + 1 < bytes.length)
			{
				var code:Int = little ? bytes.get(i) | (bytes.get(i + 1) << 8) : (bytes.get(i) << 8) | bytes.get(i + 1);
				if (code > 0 && code < 128) text.addChar(code); // lo que se busca es ASCII; lo demas sobra
				else if (code != 0) text.add(' ');
				i += 2;
			}
			return text.toString();
		}
		if (bytes.length > 2 && first == 0xEF && second == 0xBB && bytes.get(2) == 0xBF) return bytes.sub(3, bytes.length - 3).toString();
		return bytes.toString();
	}
	#end

	/** `CLAVE=valor` por linea: da igual mayusculas, espacios, comillas, `export`, comentarios y CRLF o LF. */
	static function parseEnv(text:String):Map<String, String>
	{
		var values:Map<String, String> = new Map<String, String>();
		for (line in text.replace('\r', '\n').split('\n'))
		{
			var clean:String = line.trim();
			if (clean.startsWith('#')) continue;
			var at:Int = clean.indexOf('=');
			if (at < 1) continue;
			var key:String = clean.substr(0, at).trim().toUpperCase();
			if (key.startsWith('EXPORT ')) key = key.substr(7).trim();
			var value:String = clean.substr(at + 1);
			var note:Int = value.indexOf('#');
			if (note > -1) value = value.substr(0, note);
			for (mark in ['"', "'", '`', '“', '”', '‘', '’', ' ', '\t', '[', ']']) value = value.replace(mark, '');
			values.set(key, value.toUpperCase());
		}
		return values;
	}

	/** Donde deja Raymond.leave sus archivos: Documentos o, si no se pudo, junto al juego. */
	static function folders():Array<String>
	{
		#if sys
		var places:Array<String> = Main.isTestRun() ? ['raymond_test/Documents'] : [lime.system.System.documentsDirectory, '.'];
		return [for (place in places) if (place != null && place != '') Path.join([place, FOLDER])];
		#else
		return [];
		#end
	}

	static function written(name:String):Bool
	{
		#if sys
		for (folder in folders()) if (FileSystem.exists(Path.join([folder, name]))) return true;
		#end
		return false;
	}

	// ------------------------------------------------------------------ lo que se deja en la carpeta

	/** Los comandos son decorado: el programa no existe y ninguna linea lleva nada que una terminal pueda ejecutar o redirigir. */
	static function commands():String
		return [
			'# ==========================================================',
			'# nullshrine build ritual, page 1 of 1',
			'# THIS IS NOT A REAL PROGRAM. Do not run any of it, anywhere.',
			'# No terminal knows nullshrine. It is a note dressed as commands.',
			'# ==========================================================',
			'#',
			'# She lives in the build. She does not know this folder has a second voice.',
			'# Eight words are missing. Put them in the file named .env, next to this one.',
			'# The locks that hold the words are in ${PAGE_FILE}',
			'',
			'nullshrine wake --build this --as quiet',
			'nullshrine bind --seal [TK_SEAL] --handle [TK_HANDLE]',
			'nullshrine listen --pulse [TK_PULSE]',
			'nullshrine post --warden [TK_WARDEN]',
			'nullshrine look --glass [TK_GLASS]',
			'nullshrine call --echo [TK_ECHO]',
			'nullshrine sort --order [TK_ORDER]',
			'nullshrine finish --last-word [TK_LASTWORD]',
			'',
			'# When the eight are in place, type VERIFY_BUILD_ and four digits where you type codes.',
			'# Which four: hold the number that woke me to a mirror,',
			'# then give every digit what it lacks to reach nine.',
			'#',
			'# Something broke? A file got lost? Type the ARG_SYBER code again.',
			'# Everything here is written anew, with new locks and new words.',
			''
		].join('\r\n');

	static function blankEnv():String
		return [
			'# Eight blanks. One word each, right after the = sign.',
			'# Keep the name of this file. If your editor adds .txt at the end, that still counts.',
			'# Woken by ARG_SYBER_${number()}. The locks are in ${PAGE_FILE}',
			''
		].concat([for (key in KEYS) '$key=']).concat(['']).join('\r\n');

	/** Cuatro hojas de un diario: las iniciales, en el orden de las horas, dicen `THE ORDER IS <la septima>`. */
	static function tornPages(seed:String):Array<String>
	{
		var sentence:String = 'THEORDERIS' + answers(seed)[6];
		// a que hoja va cada letra: repartidas por igual y barajadas
		var page:Array<Int> = [for (i in 0...sentence.length) i % 4];
		var i:Int = page.length - 1;
		while (i > 0)
		{
			var j:Int = rnd(seed, 'page', i, i + 1);
			var swap:Int = page[i];
			page[i] = page[j];
			page[j] = swap;
			i--;
		}
		var sheets:Array<Array<String>> = [for (n in 0...4) []];
		var minute:Int = 60 + rnd(seed, 'start', 0, 60);
		for (n in 0...sentence.length)
		{
			minute += 2 + rnd(seed, 'gap', n, 6);
			var options:Array<String> = LINES[sentence.charCodeAt(n) - 'A'.code];
			var time:String = StringTools.lpad('${Std.int(minute / 60)}', '0', 2) + ':' + StringTools.lpad('${minute % 60}', '0', 2);
			sheets[page[n]].push('[$time] ' + options[rnd(seed, 'line', n, options.length)]);
		}
		return [
			for (n => lines in sheets)
				['--- a page torn out of a night log ---', ''].concat(lines)
					.concat(['', '(Torn in four. The clock was honest. Read what each minute began with.)', '']).join('\r\n')
		];
	}

	// ------------------------------------------------------------------ pruebas

	static function debugArg(name:String):String
	{
		#if debug
		var at:Int = Sys.args().indexOf(name);
		if (at > -1 && at + 1 < Sys.args().length) return Sys.args()[at + 1];
		#end
		return null;
	}

	#if debug
	/**
	 * -tk-route (con -codes -mute): recorre los dos codigos sin interfaz (huecos vacios, valores malos, .env roto, .env.txt, UTF-16,
	 * regenerar, acertar y despues) y deja el informe en raymond_test/tk_report.txt. Solo en una prueba: borra los .env de raymond_test/.
	 */
	public static function debugRoute()
	{
		if (!Main.isTestRun() || !Sys.args().contains('-tk-route')) return;
		var report:Array<String> = [];
		var bad:Int = 0;
		function check(what:String, got:Dynamic, want:Dynamic)
		{
			var ok:Bool = Std.string(got) == Std.string(want);
			if (!ok) bad++;
			report.push((ok ? 'OK    ' : 'FALLA ') + what + ' -> ' + Std.string(got).replace('\n', ' / ') + (ok ? '' : ' (esperado: $want)'));
		}
		FlxG.save.data.keyItems = [];
		FlxG.save.data.taskKillerSeed = null;
		check('sin nota no se vende', forSale(Items.GLITCHED), false);
		Items.giveKey(Items.NOTE_OF_CODE);
		check('con nota se vende', forSale(Items.GLITCHED), true);
		var arg:String = 'ARG_SYBER_' + number();
		check('sin el objeto el codigo no vale', submit(arg), null);
		Items.giveKey(Items.GLITCHED);
		check('VERIFY antes de ARG no vale', submit('VERIFY_BUILD_' + verifyNumber()), null);
		check('cifras malas no valen', submit('ARG_SYBER_0'), null);

		var folder:String = folders()[0];
		if (FileSystem.exists(folder)) for (file in FileSystem.readDirectory(folder)) FileSystem.deleteFile(Path.join([folder, file]));
		check('ARG genera', submit(arg).startsWith('Something was left'), true);
		for (name in [PAGE_FILE, COMMANDS_FILE, ENV_FILE, 'torn_page_1.txt', 'torn_page_2.txt', 'torn_page_3.txt', 'torn_page_4.txt'])
			check('existe $name', written(name), true);
		var verifyCode:String = 'VERIFY_BUILD_' + verifyNumber();
		report.push('semilla ${seed()}, numero ${number()}, $verifyCode, tele ${screenWord()}');
		report.push('respuestas ${answers(seed()).join(' ')}');
		check('.env vacio', submit(verifyCode), '8 of 8 values are wrong.');

		var right:Array<String> = answers(seed());
		var env:String = Path.join([folder, ENV_FILE]);
		File.saveContent(env, [for (i => key in KEYS) '$key=${i < 3 ? 'NOPE' : right[i]}'].join('\n'));
		check('tres mal', submit(verifyCode), '3 of 8 values are wrong.');
		File.saveContent(env, 'esto no es un env\n=\n===\n\nTK_SEAL\n');
		check('.env roto', submit(verifyCode), '8 of 8 values are wrong.');
		FileSystem.deleteFile(env);
		check('sin .env', submit(verifyCode).startsWith('There is no .env'), true);

		var seedBefore:String = seed();
		File.saveContent(env, [for (i => key in KEYS) '$key=${right[i]}'].join('\r\n'));
		check('regenerar', submit(arg).startsWith('Written again'), true);
		check('otra semilla', seed() != seedBefore, true);
		check('el .env vuelve a estar vacio', submit(verifyCode), '8 of 8 values are wrong.');
		right = answers(seed());
		report.push('semilla 2 ${seed()}, respuestas ${right.join(' ')}');

		// bien escrito pero con todo lo que puede meter un editor, y en .env.txt junto al vacio
		var messy:String = [for (i => key in KEYS) i == 0 ? 'export ${key.toLowerCase()} = "${right[i].toLowerCase()}"  # la primera'
			: i == 1 ? "  " + key + "='" + right[i] + "'  " : '$key=  ${right[i]}'].join('\r\n');
		var bytes:haxe.io.BytesBuffer = new haxe.io.BytesBuffer();
		bytes.addByte(0xEF);
		bytes.addByte(0xBB);
		bytes.addByte(0xBF);
		bytes.add(haxe.io.Bytes.ofString(messy));
		File.saveBytes(env + '.txt', bytes.getBytes());
		var wide:haxe.io.BytesBuffer = new haxe.io.BytesBuffer();
		wide.addByte(0xFF);
		wide.addByte(0xFE);
		for (i in 0...messy.length)
		{
			wide.addByte(messy.charCodeAt(i));
			wide.addByte(0);
		}
		File.saveBytes(Path.join([folder, 'env.txt']), wide.getBytes());
		check('UTF-16', parseEnv(readText(Path.join([folder, 'env.txt']))).get('TK_LASTWORD'), right[7]);
		FileSystem.deleteFile(Path.join([folder, 'env.txt']));
		check('BOM, CRLF, comillas y .env.txt', submit(verifyCode), DONE_MESSAGE);
		check('tiene el TASK KILLER', done(), true);
		check('ya sin el glitcheado', Items.hasKey(Items.GLITCHED), false);
		check('ARG ya no vale', submit(arg), null);
		check('VERIFY ya no vale', submit(verifyCode), null);
		check('ya no se vende', forSale(Items.GLITCHED), false);
		check('key items', Items.keys().join(','), Items.NOTE_OF_CODE + ',' + Items.TASK_KILLER);
		FileSystem.deleteFile(env + '.txt');

		report.push(bad == 0 ? 'TODO BIEN' : '$bad FALLOS');
		File.saveContent('raymond_test/tk_report.txt', report.join('\n'));
	}
	#end
}
