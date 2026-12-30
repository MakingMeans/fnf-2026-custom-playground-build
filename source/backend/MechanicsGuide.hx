package backend;

import backend.OverworldData.OverworldNodeFile;
import objects.platform.PlatformLearn;
import objects.platform.PlatformPrompts;
import substates.OverworldTutorialSubState;

/** Una mecanica con su aviso (data/mechanics.json). `labels`: las fichas de las canciones que son esto; `off`: la carta con la que no sale. */
typedef Mechanic =
{
	var id:String;
	var kind:String;
	var tag:String;
	var labels:Array<String>;
	@:optional var helps:Array<String>;
	@:optional var off:String;
	/** Canciones donde esa ficha es otra cosa y no hay nada que avisar. */
	@:optional var not:Array<String>;
}

/**
 * Las mecanicas de las canciones, explicadas (el usuario, 30/12/2026; docs/specs/mechanics-notices.md). Al entrar en una cancion, en el mapa o en Freeplay, un
 * aviso antes de la cuenta atras (substates/MechanicsNotice): siempre, o solo con las que no se hayan visto, segun OPTIONS (`mechanicNotices`). Despues quedan en la
 * pagina Mechanics del programa de Raymond, con las del mapa y las de las plataformas, que ya tenian lo suyo y aqui solo se repasan. Las canciones que son lo mismo
 * comparten aviso.
 *  - Que hay y que fichas junta: data/mechanics.json. Lo que dicen: `mech_<id>` de game_lines.json. Sus dibujos: images/mechanics/, de tools/build_mechanics_icons.py.
 *  - Lo visto, en `mechanicsSeen` de la partida: cada id con la cancion y el mundo donde salio. A quien ya llevaba canciones ganadas se le dan por vistas las suyas.
 */
class MechanicsGuide
{
	static inline final FIELD:String = 'mechanicsSeen';
	static inline final COUNT:String = 'mechanicsCount'; // los avisos que habia al mirar por ultima vez lo ya ganado
	static var all:Array<Mechanic> = null;
	/** Las canciones cuyo aviso ya se ha leido desde que se entro: al reintentar o reiniciar no vuelve a salir. Se vacia al salir de la cancion. */
	static var told:Array<String> = null;

	static function load():Array<Mechanic>
	{
		if (all == null) all = haxe.Json.parse(Paths.getTextFromFile('data/mechanics.json')).list;
		return all;
	}

	/** Lo que hay que decir de una: [nombre, lo que hay que hacer, lo que pasa], con las teclas puestas. */
	public static function words(id:String):Array<String>
	{
		var keys:String = [for (side in ['left', 'down', 'midleft', 'midright', 'up', 'right']) InputFormatter.actionName('note6k_$side')].join(' ');
		return [for (text in GameLines.list('mech_$id', ['KEYS' => keys])) InputFormatter.withDodge(text)];
	}

	// ------------------------------------------------------------------ que lleva una cancion
	/** Las mecanicas de una cancion; `node`, si se juega en el mapa, por lo que lleva solo alli. */
	static function ofSong(song:String, ?node:OverworldNodeFile):Array<Mechanic>
	{
		var info:Dynamic = SongRewards.songInfo(song);
		var labels:Array<String> = info != null && info.mechanics != null ? (info.mechanics : Array<String>).copy() : [];
		if (node != null && node.mechanics != null) labels = labels.concat(node.mechanics);
		return load().filter(one -> (one.not == null || !one.not.contains(song)) && Lambda.exists(one.labels, label -> labels.contains(label)));
	}

	/** Las que hay que explicar antes de empezar la cancion de ahora. Las que quita la carta puesta esperan a otra vez. */
	public static function due(play:states.PlayState):Array<Mechanic>
	{
		if (Raymond.playing || RaymondFinale.playing != null || StarGamble.story) return []; // las de Raymond y el duelo de Buggy se explican solas
		if ((Main.isTestRun() || Sys.args().contains('-test')) && !Sys.args().contains('-notices')) return []; // nadie pulsaria ENTER
		if (told == null)
		{
			told = [];
			FlxG.signals.postStateSwitch.add(leave);
		}
		if (told.contains(play.songName)) return [];
		#if debug
		// -notices knife,clock: esas, las lleve o no la cancion
		var at:Int = Sys.args().indexOf('-notices');
		if (at > -1 && at + 1 < Sys.args().length && !Sys.args()[at + 1].startsWith('-')) return load().filter(one -> Sys.args()[at + 1].split(',').contains(one.id));
		#end
		var always:Bool = ClientPrefs.data.mechanicNotices != 'First Time' #if debug && !Sys.args().contains('-notices-once') #end;
		var known:Dynamic = seen();
		var list:Array<Mechanic> = ofSong(play.songName, here()).filter(one -> (always || !Reflect.hasField(known, one.id)) && (one.off == null || !Cards.on(one.off))
			&& !(FourKeys.on && (one.id == 'sixkeys' || one.id == 'space'))); // en 4 teclas (Heart Locket) no estan
		#if debug SelfShots.note('avisos: ${always ? 'siempre' : 'la primera vez'}; ya vistas, ' + [for (one in list) if (Reflect.hasField(known, one.id)) one.id].join(', ')); #end
		return list;
	}

	/** Se ha salido de la cancion (a las opciones desde su pausa no es salir). */
	static function leave()
	{
		if (Std.isOfType(FlxG.state, states.PlayState) || Std.isOfType(FlxG.state, states.LoadingState)) return;
		if (Std.isOfType(FlxG.state, options.OptionsState) && options.OptionsState.onPlayState) return;
		told = [];
	}

	/** El nodo que se esta jugando, o null en Freeplay. */
	static function here():OverworldNodeFile
	{
		if (!states.OverworldState.fromOverworld) return null;
		return OverworldData.findNode(OverworldData.load(states.OverworldState.curWorld), states.OverworldState.curNodeId);
	}

	// ------------------------------------------------------------------ lo visto
	static function seen():Dynamic
	{
		var saved:Dynamic = Reflect.field(FlxG.save.data, FIELD);
		if (saved != null && Reflect.field(FlxG.save.data, COUNT) == load().length) return saved;
		// una partida de antes de los avisos, o de cuando habia menos: las de lo que ya ha ganado se dan por vistas (si no, le saltarian todos)
		if (saved == null) saved = {};
		var worlds:Map<String, String> = null;
		for (key => score in Highscore.songScores)
		{
			if (score < 1) continue;
			var song:String = SongRewards.songInfo(key) != null ? key : key.substr(0, key.lastIndexOf('-'));
			var list:Array<Mechanic> = ofSong(song).filter(one -> !Reflect.hasField(saved, one.id));
			if (list.length < 1) continue;
			if (worlds == null) worlds = songWorlds();
			for (one in list) Reflect.setField(saved, one.id, [song, worlds.exists(song) ? worlds.get(song) : '']);
		}
		Reflect.setField(FlxG.save.data, FIELD, saved);
		Reflect.setField(FlxG.save.data, COUNT, load().length);
		FlxG.save.flush();
		return saved;
	}

	/** El mundo de cada cancion de los nodos ya superados. */
	static function songWorlds():Map<String, String>
	{
		var out:Map<String, String> = [];
		for (world in OverworldData.listWorlds())
			if (!world.startsWith('zz_') && OverworldData.isWorldVisited(world))
				for (node in OverworldData.load(world).nodes)
					if (node.song != null && node.song.length > 0 && OverworldData.isCompleted(world, node.id)) out.set(Paths.formatToSongPath(node.song), world);
		return out;
	}

	/** Ninguna de estas se habia visto. */
	public static function fresh(list:Array<Mechanic>):Bool
	{
		var known:Dynamic = seen();
		return !Lambda.exists(list, one -> Reflect.hasField(known, one.id));
	}

	/** Ya se ha leido su aviso. */
	public static function learn(list:Array<Mechanic>, song:String)
	{
		if (told != null && !told.contains(song)) told.push(song);
		var known:Dynamic = seen();
		for (one in list) if (!Reflect.hasField(known, one.id)) Reflect.setField(known, one.id, [song, states.OverworldState.fromOverworld ? states.OverworldState.curWorld : '']);
		FlxG.save.flush();
	}

	// ------------------------------------------------------------------ la pagina
	/** Lo que se sabe, en una linea: si cambia, la pagina se vuelve a escribir. */
	public static function known():String
		return [Reflect.fields(seen()).length, Lambda.count(OverworldTutorialSubState.NAMES, name -> OverworldTutorialSubState.seen(OverworldTutorialSubState.NAMES.indexOf(name) + 1)),
			Lambda.count(pieces(), learned), Cards.owned().length].join(',');

	static function pieces():Array<String>
		return @:privateAccess PlatformLearn.KINDS;

	static function learned(piece:String):Bool
		return PlatformPrompts.known('card_$piece');

	/** Los datos de la pagina, listos para ir dentro de su programa. */
	public static function json():String
	{
		var w:Array<String> = GameLines.list('mechanics_page');
		var texts:Dynamic = {
			title: w[0], intro: w[1], seen: w[2], all: w[3], does: w[10], helps: w[11], met: w[12], unknown: w[13], locked: w[14], hello: w[19]
		};
		for (i => kind in ['arrows', 'meters', 'health', 'space', 'map', 'platforms'])
		{
			Reflect.setField(texts, kind, w[4 + i]);
			Reflect.setField(texts, 'tag_$kind', w[4 + i].toUpperCase());
		}
		if (!ItemGuide.ready()) return ItemGuide.safe({on: 0, words: texts, list: []});

		var list:Array<Dynamic> = [];
		var known:Dynamic = seen();
		var items:Array<String> = ItemGuide.seen();
		for (one in load())
		{
			var met:Array<String> = Reflect.field(known, one.id);
			if (met == null)
			{
				list.push({k: one.kind});
				continue;
			}
			var says:Array<String> = words(one.id);
			var sheet:Dynamic = {k: one.kind, n: says[0], i: icon(one.id), v: one.tag == 'space' || one.id == 'sixkeys' ? says[1] : sentence(says[1]), d: says[2]};
			sheet.h = one.helps == null ? [w[15]] : [for (help in one.helps) if (Cards.info(help) != null ? Cards.has(help) : items.contains(help)) helpName(help, w)];
			if (one.helps != null && sheet.h.length < one.helps.length) sheet.x = 1; // algo que aun no se conoce tambien ayuda
			sheet.m = GameLines.at('mechanics_page', met[1] != '' ? 17 : 18, ['SONG' => SongRewards.songName(met[0]), 'WORLD' => MapRoute.worldName(met[1])]);
			list.push(sheet);
		}
		for (i => name in OverworldTutorialSubState.NAMES)
			list.push(OverworldTutorialSubState.seen(i + 1) ? {k: 'map', n: name, i: icon('map_${i + 1}'), d: OverworldTutorialSubState.about(i).replace('\n', ' ')} : {k: 'map'});
		for (piece in pieces())
		{
			var says:Array<String> = GameLines.list('piece_$piece');
			list.push(learned(piece) ? {k: 'platforms', n: sentence(says[0], ''), i: icon('piece_$piece'), v: says.length > 2 ? '${says[2]}.' : null, d: says[1]} : {k: 'platforms'});
		}
		return ItemGuide.safe({on: 1, words: texts, list: list});
	}

	static function helpName(id:String, w:Array<String>):String
	{
		if (Cards.info(id) != null) return w[16].replace('{CARD}', Shops.title(Descriptions.name('cards', id)));
		return Descriptions.name('items', id) + '.';
	}

	/** De mayusculas a una frase: "DON'T TOUCH", "Don't touch." */
	static function sentence(text:String, end:String = '.'):String
		return text.charAt(0).toUpperCase() + text.substr(1).toLowerCase() + end;

	static var icons:Map<String, String> = [];

	/** El dibujo, para ir dentro de la pagina (no puede cargar nada de fuera). */
	static function icon(id:String):String
	{
		if (!icons.exists(id))
		{
			var path:String = Paths.getPath('images/mechanics/$id.png', IMAGE);
			icons.set(id, sys.FileSystem.exists(path) ? 'data:image/png;base64,' + haxe.crypto.Base64.encode(sys.io.File.getBytes(path)) : null);
		}
		return icons.get(id);
	}
}
