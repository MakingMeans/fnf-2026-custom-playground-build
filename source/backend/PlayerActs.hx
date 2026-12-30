package backend;

import backend.Raymond.RaymondLine;
import haxe.io.Path;
import states.DanmakuState;
import states.FileChatState;
import states.OverworldState;
import states.PlayState;
import states.RaymondState;
import states.ShopState;
import states.TetoQuizState;
#if sys
import sys.FileSystem;
#end

/**
 * Lo que el jugador hace por su cuenta y nadie le ha pedido (el usuario, 25/12/2026: «pensar en las libertades que tiene el usuario y que eventos nuevos
 * produce»; docs/specs/player-acts.md):
 *
 *  - **Cerrar el juego a mitad de algo.** Al cerrar la ventana se apunta que habia (`left`) y, la siguiente vez, alguien lo comenta: Raymond al seguir su escena
 *    (cada vez distinto), Raymond de visita si era una cancion, o el tendero en su tienda. Si se apago de golpe (`cut`), no le echa la culpa a nadie.
 *  - **Tocar sus archivos y su rastro** (`notice`): escribir en su archivo, copiarlo, dejarle algo en la carpeta, tirar sus cartas, sus notas del escritorio, su
 *    fondo o su programa, usar el .bat de deshacer o volver a abrir Steam. Lo suelta en el mapa, de una en una y casi todo una sola vez.
 *
 * Nunca impide cerrar ni castiga por ello, y no abre ni nombra nada que no sea del juego: de lo que haya en su carpeta solo cuenta cuantos archivos hay.
 * Borrar o mover a los personajes, en backend/CharacterFiles. Los textos, en data/raymond/acts.json. Las pruebas, con `-acts` (y `-left <que>`, `-act <cual>`).
 */
class PlayerActs
{
	/** Segundos entre dos comentarios en el mapa. */
	static inline final GAP:Float = 60;

	/** Lo que habia al cerrar la ventana la ultima vez («cancion|nombre», «shop|femme», «curse»...), o null. */
	static var left:String = null;
	/** La ultima vez no se cerro: se apago de golpe (un corte, un fallo, el Administrador de tareas). */
	static var cut:Bool = false;
	/** Se ha abierto el juego en medio de su final: la primera escena lo comenta. */
	public static var resuming:Bool = false;

	static var texts:Dynamic = null;

	static function text(name:String):Dynamic
	{
		if (texts == null) texts = haxe.Json.parse(Paths.getTextFromFile('data/raymond/acts.json'));
		return Reflect.field(texts, name);
	}

	public static function lines(name:String):Array<RaymondLine>
		return Raymond.read(text(name));

	static function on():Bool
		return FlxG.save.data != null && (!Main.isTestRun() || Sys.args().contains('-acts'));

	/** Main, al arrancar. */
	public static function boot()
	{
		#if debug
		var at:Int = Sys.args().indexOf('-left');
		if (at > -1 && at + 1 < Sys.args().length)
		{
			left = Sys.args()[at + 1].replace(':', '|');
			cut = left == 'cut';
			resuming = left == 'finale';
			if (left.startsWith('shop|') || left.startsWith('duel|')) FlxG.save.data.leftShop = left;
		}
		#end
		if (!on()) return;
		var data:Dynamic = FlxG.save.data;
		if (left == null)
		{
			left = data.leftAt;
			cut = data.openNow == true;
		}
		data.leftAt = null;
		data.openNow = true;
		FlxG.save.flush();
		FlxG.stage.window.onClose.add(closing);
	}

	/** Se cierra la ventana: que habia. Nada de aqui puede impedir que se cierre. */
	static function closing()
	{
		try
		{
			var what:String = doing();
			var data:Dynamic = FlxG.save.data;
			data.openNow = false;
			data.leftAt = what;
			if (what != null)
			{
				if (what.startsWith('shop|') || what.startsWith('duel|')) data.leftShop = what; // espera a que se vuelva a esa tienda
				else if (['scene', 'castle', 'curse', 'seventh'].contains(what)) data.raymondClosed = Raymond.counted('raymondClosed') + 1;
			}
			FlxG.save.flush();
			#if debug trace('Se cierra el juego en: $what'); #end
		}
		catch (e:Dynamic) {}
	}

	/** El juego se cierra solo, sin que nadie cierre la ventana. */
	public static function leaving()
	{
		if (!on()) return;
		FlxG.save.data.openNow = false;
		FlxG.save.flush();
	}

	@:access(states.ShopState)
	@:access(states.RaymondState)
	@:access(states.TetoQuizState)
	@:access(states.OverworldState)
	static function doing():String
	{
		var state:flixel.FlxState = FlxG.state;
		if (Std.isOfType(state, PlayState))
		{
			if (Shops.dueling != null) return 'duel|' + Shops.dueling;
			if (Raymond.playing || PlayState.chartingMode || PlayState.SONG == null || PlayState.instance != null && PlayState.instance.endingSong) return null;
			return 'song|' + SongRewards.songName(PlayState.SONG.song);
		}
		if (Std.isOfType(state, DanmakuState)) return 'fight';
		if (Std.isOfType(state, FileChatState)) return 'files';
		if (Std.isOfType(state, TetoQuizState)) return 'duel|tetoling';
		if (Std.isOfType(state, ShopState))
		{
			var shop:ShopState = cast state;
			if (shop.deserted || !shop.remember) return null;
			if (shop.meeting) return null; // aun se estaba presentando: la siguiente vez, desde el principio
			return 'shop|' + shop.owner.id;
		}
		if (Std.isOfType(state, RaymondState))
		{
			var scene:String = (cast state : RaymondState).scene;
			if (scene == 'visit') return 'visit';
			if (scene != 'castle') return 'scene';
			return RaymondCastles.casting ? 'curse' : RaymondCastles.number() == RaymondCastles.SEVENTH ? 'seventh' : 'castle';
		}
		if (Std.isOfType(state, OverworldState))
		{
			var map:OverworldState = cast state;
			if (map.mapEvent != null && map.mapEvent.id == objects.events.WorldFire.ID) return 'fire';
		}
		return null;
	}

	// ------------------------------------------------------------------ al volver

	/** Lo que dice Raymond al seguir una escena que se quedo a medias. `base`: la frase de la primera vez, en script.json. */
	public static function closedLines(base:String):Array<RaymondLine>
	{
		if (cut)
		{
			cut = false;
			return lines('cut');
		}
		if (left == 'curse' || left == 'seventh') return lines('closed_$left');
		var times:Int = Raymond.counted('raymondClosed');
		if (times < 2) return Raymond.lines(base);
		return times < 4 ? lines('closed_$times') : [Raymond.fresh('closed_more', lines('closed_more'))];
	}

	/** Lo mismo en su final, que es de otro tono. Nada, si no se viene de cerrar el juego ahi. */
	public static function finaleLines(scene:String):Array<RaymondLine>
	{
		if (!resuming) return [];
		resuming = false;
		return switch (scene)
		{
			case 'talk': lines('talk_closed');
			case 'survive' | 'code' | 'battle' | 'song': lines(cut ? 'cut' : 'finale_closed');
			default: [];
		}
	}

	static var calling:Null<Bool> = null;

	/** Se cerro en medio de una cancion, un danmaku, una visita suya o el incendio de W13: viene a decirlo. Las canciones, la primera vez y a veces. */
	public static function visiting():Bool
	{
		if (calling == null)
			calling = switch (kind())
			{
				case 'visit' | 'fire': true;
				case 'song' | 'fight': Raymond.counted('leftSongs') < 1 || FlxG.random.bool(35);
				default: false;
			}
		return calling;
	}

	static function kind():String
		return left == null ? '' : left.split('|')[0];

	/** Lo que viene a decir, o null. */
	public static function visitLines():Array<RaymondLine>
	{
		if (!visiting()) return null;
		calling = false;
		return switch (kind())
		{
			case 'visit': lines(Raymond.count('leftVisits') < 2 ? 'left_visit' : 'left_visit_again');
			case 'fire': lines('left_fire');
			default:
				Raymond.count('leftSongs');
				[Raymond.fresh('left_${kind()}', lines('left_${kind()}'))];
		}
	}

	/** La cancion que se dejo a medias, para `{SONG}`. */
	public static function song():String
		return left != null && left.indexOf('|') > -1 ? left.split('|')[1] : 'that song';

	/** Lo primero que dice ese tendero si se cerro el juego dentro de su tienda o en medio de su duelo; cada cosa, una sola vez. */
	public static function shopLines(owner:String):Array<{text:String, face:String}>
	{
		var was:String = FlxG.save.data.leftShop;
		if (was == null || was.split('|')[1] != owner) return null;
		FlxG.save.data.leftShop = null;
		var which:String = was.startsWith('duel') ? 'shop_ran' : 'shop_left';
		if (Raymond.count('${which}_$owner') > 1) return null;
		return shopText(which, owner);
	}

	public static function shopText(which:String, owner:String):Array<{text:String, face:String}>
		return [for (line in (Reflect.field(text(which), owner) : Array<Array<String>>)) {text: line[1], face: line[0]}];

	/** Si se cerro en medio de una charla de archivos, quien recibe la empieza otra vez. */
	public static function chatAgain(host:String):Array<Array<String>>
	{
		if (left != 'files') return [];
		var line:Array<String> = Reflect.field(text('chat_again'), host);
		return [[host, line[0], line[1]]];
	}

	/** Una partida nueva con su carpeta todavia ahi: se acuerda. */
	public static function metBefore():Bool
	{
		#if debug if (left == 'before') return true; #end
		#if sys
		return on() && Raymond.phase == Raymond.NONE && FileSystem.exists(Path.join([Raymond.place(), 'raymond', 'raymond.ray']));
		#else
		return false;
		#end
	}

	// ------------------------------------------------------------------ en el mapa: de lo que se da cuenta

	/** Lo que alguien ha escrito en su archivo, para `{WORDS}`. */
	public static var words:String = '';
	/** Las cartas suyas que faltan, para `{MISSING}`. */
	public static var missing:Int = 0;

	static var lastAt:Float = -GAP;
	static var steamAt:Float = 0;

	/** Lo que tiene que decir ahora mismo, o null. Lo pregunta el mapa cada pocos segundos, con BF parado. */
	public static function notice():Array<RaymondLine>
	{
		#if debug
		var at:Int = Sys.args().indexOf('-act');
		if (at > -1 && at + 1 < Sys.args().length)
		{
			if (lastAt > 0) return null;
			lastAt = haxe.Timer.stamp();
			words = 'raymond was a robot';
			missing = 3;
			var name:String = Sys.args()[at + 1];
			marksRoad = name.startsWith('code_page');
			if (marksRoad) RaymondFinale.markRoad();
			return lines(name);
		}
		#end
		if (!on() || Raymond.phase != Raymond.DONE) return null;
		var page:String = codePage();
		marksRoad = page != null;
		if (marksRoad) return lines(page);
		if (haxe.Timer.stamp() - lastAt < GAP) return null;
		var what:String = null;
		try what = look() catch (e:Dynamic) trace('PlayerActs.look: $e');
		if (what == null) return null;
		lastAt = haxe.Timer.stamp();
		return lines(what);
	}

	/** Lo que se deja leer la pagina antes de que salga ella. */
	static inline final READ:Float = 5;
	static var fooledAt:Float = -READ;
	/** Lo ultimo que ha dicho acaba marcando el camino a su castillo: el mapa se abre despues, con el puesto. */
	public static var marksRoad(default, null):Bool = false;

	/**
	 * Ha probado el codigo bueno en la pagina de la tienda y ha visto fallar la barra (el usuario, 30/12/2026: «que salga Raymond explicando que esa pagina no
	 * sirve para hacerle shutdown, que lo engaño, y le marca en el mapa el camino al castillo»). Lo avisa OfferingBox. Se guarda: si esta en una cancion o
	 * cierra el juego, ella sale al volver al mapa.
	 */
	public static function fooled()
	{
		if (!on() || Raymond.phase != Raymond.DONE || RaymondFinale.ended) return; // visto el final bueno, la pagina es solo un recuerdo
		fooledAt = haxe.Timer.stamp();
		mark('raymondFooled');
	}

	/** Esa escena, si esta esperando; una vez antes de sobrevivirle en Broken Reality y otra despues. Su camino queda marcado en el mapa. */
	static function codePage():String
	{
		if (!was('raymondFooled') || haxe.Timer.stamp() - fooledAt < READ) return null;
		FlxG.save.data.raymondFooled = null;
		var name:String = RaymondFinale.hasSurvived() ? 'code_page_late' : 'code_page';
		if (RaymondFinale.ended || was('${name}_said'))
		{
			FlxG.save.flush();
			return null;
		}
		RaymondFinale.markRoad();
		mark('${name}_said');
		OfferingBox.close(); // la cierra ella: lo que viene se ve en el juego
		return name;
	}

	static inline function was(field:String):Bool
		return Reflect.field(FlxG.save.data, field) == true;

	static function mark(field:String)
	{
		Reflect.setField(FlxG.save.data, field, true);
		FlxG.save.flush();
	}

	/** Algo suyo que estuvo y ya no esta: solo cuenta si se llego a ver puesto, y solo la primera vez. */
	static function taken(name:String, there:Bool):Bool
	{
		if (was('${name}Gone')) return false;
		if (there)
		{
			if (!was('${name}Seen')) mark('${name}Seen');
			return false;
		}
		if (!was('${name}Seen')) return false;
		mark('${name}Gone');
		return true;
	}

	/** Mira una vez todo lo que puede haber cambiado: el nombre de la escena (acts.json), o null. */
	static function look():String
	{
		#if sys
		if (Mischief.undone())
		{
			var early:Bool = !was('deskSeen') && !was('pictureSeen');
			if (early) return 'undone_early';
			mark('deskGone');
			mark('pictureGone');
			return 'undone';
		}
		if (was('prankDesktop') && taken('desk', Mischief.notesThere())) return 'desk_clean';
		if (was('prankWallpaper') && taken('picture', Mischief.pictureThere())) return 'picture_gone';

		var file:String = CharacterFiles.touched();
		if (file != null) return file;
		if (grew('raymondCopies', CharacterFiles.copies())) return 'copied';
		if (grew('raymondGifts', CharacterFiles.gifts())) return 'gift';

		var letters:Array<String> = FlxG.save.data.raymondLetters;
		if (letters != null)
		{
			var gone:Array<String> = letters.filter(name -> !FileSystem.exists(Path.join([Raymond.place(), name])));
			if (gone.length > 0)
			{
				missing = gone.length;
				FlxG.save.data.raymondLetters = letters.filter(name -> !gone.contains(name));
				FlxG.save.flush();
				return 'letters_gone';
			}
		}
		if (taken('box', OfferingBox.installed())) return 'shop_gone';
		// la guia de objetos de su tienda (29/12/2026): lo cuenta ella, una vez, cuando ya hay algo que mirar
		if (!was('guideTold') && FlxG.save.data.offeringBox != null && OfferingBox.installed() && ItemGuide.seen().length >= 3)
		{
			mark('guideTold');
			return 'item_guide';
		}

		// buscar un programa abierto cuesta mas: de vez en cuando
		if (was('steamShut') && !was('steamBack') && haxe.Timer.stamp() > steamAt)
		{
			steamAt = haxe.Timer.stamp() + 30;
			if (Mischief.steamBack())
			{
				mark('steamBack');
				return 'steam_back';
			}
		}
		#end
		return null;
	}

	/** Hay mas que la ultima vez que lo comento. Si se quitan, se olvida. */
	static function grew(field:String, now:Int):Bool
	{
		var before:Int = Raymond.counted(field);
		if (now == before) return false;
		Reflect.setField(FlxG.save.data, field, now);
		FlxG.save.flush();
		return now > before;
	}

	/** Raymond ha dejado una carta en su carpeta. */
	public static function letter(name:String)
	{
		var letters:Array<String> = FlxG.save.data.raymondLetters;
		if (letters == null) letters = [];
		if (!letters.contains(name)) letters.push(name);
		FlxG.save.data.raymondLetters = letters;
		FlxG.save.flush();
	}

	/** La carpeta entera ha vuelto a empezar: lo que habia dentro ya esta comentado. */
	public static function folderLost()
	{
		FlxG.save.data.raymondLetters = [];
		FlxG.save.data.raymondCopies = FlxG.save.data.raymondGifts = 0;
		FlxG.save.flush();
	}
}
