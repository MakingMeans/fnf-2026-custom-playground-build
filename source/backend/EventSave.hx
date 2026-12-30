package backend;

import backend.OverworldData.OverworldFile;
import backend.OverworldData.OverworldNodeFile;
import haxe.io.Path;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

typedef EventSpec =
{
	var id:String;
	@:optional var boot:String; // map (lo normal), title, castle, scene:<escena de Raymond> o finale:<paso>
	@:optional var fresh:Bool; // como si nunca se hubiera abierto el juego
	@:optional var worlds:Array<String>; // enteros
	@:optional var but:Array<String>; // menos estos nodos («mundo::nodo»)
	@:optional var at:String; // donde esta BF, «mundo::nodo»
	@:optional var phase:Int; // por donde va Raymond; sin decir, su primera sesion ya acabada
	@:optional var chats:Int; // charlas de castillo ya tenidas; sin decir, las de los castillos ganados
	@:optional var castle:String; // el que se acaba de ganar (boot castle)
	@:optional var event:String; // evento del mapa que falta por ver
	@:optional var shops:Array<String>; // tiendas donde aun no se ha entrado
	@:optional var duel:String; // tendero que aun no ha retado; a los demas ya se les ha ganado
	@:optional var keepsakes:Array<String>; // tenderos que aun no han reconocido su key item
	@:optional var noKeys:Array<String>;
	@:optional var keys:Array<String>;
	@:optional var noNotes:Array<String>;
	@:optional var equip:String;
	@:optional var heard:Array<String>; // almas que ya han contestado
	@:optional var bad:String; // finales malos ya vistos, «12»
	@:optional var lock:String; // TASK KILLER: found, seven, cut o eight
	@:optional var set:Dynamic; // campos de la partida, tal cual
}

/**
 * La partida de los eventos (el usuario, 25/12/2026: «cargar una save que esta en un evento o antes de este»; docs/specs/event-saves.md, `eventos.bat`):
 * `-evento <id>` prepara una partida justo antes de ese evento y abre el juego ahi. **No es una prueba**: se juega, se guarda y se cierra como siempre, pero en
 * otro archivo (`funkin_eventos.sol`), con las opciones y los records de la del jugador, que no se toca. `-evento seguir`: esa misma partida, como se dejo.
 *
 * La carpeta de Raymond, su escritorio y su fondo van en `eventos/`, junto al exe; con `-de-verdad`, el escritorio, el fondo y Steam son los del PC.
 * Los eventos, en `data/save_events.json` (los escribe tools/build_eventos.py, con el menu del .bat).
 */
class EventSave
{
	public static inline final ROOT:String = 'eventos';
	static inline final SLOT:String = 'funkin_eventos';
	static inline final AGAIN:String = 'seguir';

	static final id:String = given('-evento');
	public static final on:Bool = id != null;
	/** Las travesuras, en el PC de verdad. */
	public static final real:Bool = Sys.args().contains('-de-verdad');
	/** Para probarlo sin molestar: sin sonido, en ventana y sin pararse al perder el foco. */
	public static final quiet:Bool = on && Sys.args().contains('-callado');

	static var spec:EventSpec = null;
	/** La escena de Raymond con la que se abre el juego, o null. */
	static var scene:String = null;

	/** Se estan dando los logros que esa partida ya cumple: sin sonido ni aviso, solo la primera vez que se abre el mapa. */
	public static var settling(default, null):Bool = false;

	public static function settle(start:Bool)
	{
		settling = start && spec != null && !settled;
		if (!start) settled = true;
	}

	static var settled:Bool = false;

	static function given(name:String):String
	{
		var at:Int = Sys.args().indexOf(name);
		return at > -1 && at + 1 < Sys.args().length ? Sys.args()[at + 1] : null;
	}

	/** Los argumentos para volver a abrir el juego en esta partida (Raymond lo cierra y lo abre tras el susto). */
	public static function again():String
		return '-evento $AGAIN' + (real ? ' -de-verdad' : '') + (quiet ? ' -callado' : '');

	/** Main, recien abierta la partida del jugador: se copia, se suelta sin tocarla y se abre la otra. */
	@:access(flixel.util.FlxSave)
	@:access(openfl.net.SharedObject)
	public static function open()
	{
		#if sys
		if (!on || FlxG.save.data == null) return;
		#if debug Raymond.debugPC = given('-raymond-pc'); #end
		var copy:Dynamic = haxe.Unserializer.run(haxe.Serializer.run(FlxG.save.data));
		FlxG.save._sharedObject.data = {}; // vacio no se escribe (TestSave)
		FlxG.save.bind(SLOT, CoolUtil.getSavePath());
		if (id == AGAIN && Reflect.fields(FlxG.save.data).length > 0) return;

		for (field in Reflect.fields(FlxG.save.data)) Reflect.deleteField(FlxG.save.data, field);
		for (field in Reflect.fields(copy)) Reflect.setField(FlxG.save.data, field, Reflect.field(copy, field));
		spec = Lambda.find((haxe.Json.parse(Paths.getTextFromFile('data/save_events.json')).events : Array<EventSpec>), one -> one.id == id);
		#if debug if (id == 'comprobar') checkAll(copy); #end
		clearFolder();
		if (spec == null) trace('No hay ningun evento que se llame $id');
		else prepare();
		FlxG.save.flush();
		#end
	}

	#if sys
	/** Lo de la vez anterior se aparta en `eventos/anterior` (una sola vez): alli puede haber algo del jugador. */
	static function clearFolder()
	{
		var old:String = '$ROOT/anterior';
		var stuff:String = 'Documents/${Raymond.FOLDER}';
		var box:String = '$stuff/offering_box';
		try
		{
			// con el fondo del PC aun cambiado de verdad, lo que lo repone se queda en su sitio
			var needed:Map<String, haxe.io.Bytes> = [for (name in Mischief.backup('$ROOT/$box')) name => File.getBytes('$ROOT/$box/$name')];
			for (part in ['Documents', 'Desktop'])
			{
				if (!FileSystem.exists('$ROOT/$part')) continue;
				if (!FileSystem.exists(old)) FileSystem.createDirectory(old);
				if (FileSystem.exists('$old/$part')) remove('$old/$part');
				FileSystem.rename('$ROOT/$part', '$old/$part');
			}
			if (FileSystem.exists('$ROOT/wallpaper.txt')) FileSystem.deleteFile('$ROOT/wallpaper.txt');
			if (needed.keys().hasNext())
			{
				FileSystem.createDirectory('$ROOT/$box');
				for (name => bytes in needed) File.saveBytes('$ROOT/$box/$name', bytes);
				if (FileSystem.exists('$old/$stuff/${OfferingBox.EXE}')) File.copy('$old/$stuff/${OfferingBox.EXE}', '$ROOT/$stuff/${OfferingBox.EXE}');
				Mischief.writeUndo();
			}
		}
		catch (e:Dynamic) trace('No se ha podido vaciar la carpeta de los eventos (algo abierto): $e');
	}

	static function remove(folder:String)
	{
		for (name in FileSystem.readDirectory(folder))
			if (FileSystem.isDirectory('$folder/$name')) remove('$folder/$name') else FileSystem.deleteFile('$folder/$name');
		FileSystem.deleteDirectory(folder);
	}

	/** Esa partida, encima de la que haya abierta (ProgressSetter.fullGame): sin su carpeta ni su informe. */
	static function fill(event:String)
	{
		spec = Lambda.find((haxe.Json.parse(Paths.getTextFromFile('data/save_events.json')).events : Array<EventSpec>), one -> one.id == event);
		prepare(false);
	}

	@:access(backend.ProgressSetter)
	@:access(backend.Shops)
	static function prepare(files:Bool = true)
	{
		var data:Dynamic = FlxG.save.data;
		ProgressSetter.wipeStory(data);
		if (spec.fresh == true)
		{
			var options:Array<String> = Reflect.fields(ClientPrefs.data).concat(ProgressSetter.NEW_GAME_KEEPS).filter(field -> field != 'pcNotice');
			for (field in Reflect.fields(data)) if (!options.contains(field)) Reflect.deleteField(data, field);
			return;
		}

		OverworldData.clearWorldCache();
		data.pcNotice = data.introSeen = true;
		data.overworldTutorial = true;
		data.overworldTutorials = [for (i in 2...substates.OverworldTutorialSubState.NAMES.length + 1) i];
		data.offeringTold = true; // el de las maldiciones cambio con las ofrendas (OverworldTutorialSubState.due)
		data.overworldXP = 5000;
		data.gasterItems = {card_pocket: true};
		data.cards = [];
		data.itemsGiven = [];
		data.keyItems = [];
		data.codeNotes = [];
		data.danmakuDone = [];

		// los mundos de atras, con todas sus estrellas, premios, cartas y notas
		var but:Array<String> = spec.but ?? [];
		var worlds:Array<String> = spec.worlds ?? [];
		var castles:Array<String> = [];
		for (world in worlds)
		{
			var file:OverworldFile = OverworldData.loadCached(world);
			if (file == null) continue;
			for (node in file.nodes)
			{
				if (node.type == 'shop' && node.shop != null && !(spec.shops ?? []).contains(node.shop)) meet(Shops.ownerOf(node.shop).id);
				if (node.type != 'level' || but.contains('$world::${node.id}')) continue;
				finish(world, file, node);
				if (OverworldData.danmakuStar(node) != null) castles.push(world);
			}
		}
		data.overworldVisited = worlds.concat(['world0']);
		data.overworldNumbering = 2; data.songsMoved = data.pathsForward = data.itemsMoved = true;
		for (key in spec.keys ?? []) Items.giveKey(key);
		data.keyItems = Items.keys().filter(key -> !(spec.noKeys ?? []).contains(key));
		data.cardsEquipped = spec.equip == null ? [] : [spec.equip];
		data.cardUses = {red: 4, blue: 2};

		// la historia
		data.raymondPhase = spec.phase ?? Raymond.DONE;
		if (data.raymondName == null) data.raymondName = Raymond.pcName() == '' ? 'Boyfriend' : Raymond.pcName();
		data.raymondLastBoot = Date.now().getTime();
		var talked:Array<String> = castles.filter(world -> world != spec.castle);
		data.raymondChats = talked.slice(0, spec.chats ?? talked.length);
		if (data.raymondChats.length >= RaymondCastles.SEVENTH) data.cursedCard = null; // la carta ya se la llevo, y ya se la quito al jugador de encima (Curses.everRobbed)
		if (spec.castle != null) data.raymondCastle = spec.castle;
		data.mapEvents = [for (entry in MapEvents.ALL) if (worlds.contains(entry.world) && entry.id != spec.event) entry.id];
		if (worlds.contains('world12')) data.raymondFall = states.RaymondFallState.DONE;
		data.prankDesktop = talked.contains('world5') ? true : null;
		data.prankWallpaper = data.raymondFall == states.RaymondFallState.DONE ? true : null;
		data.prankSteam = worlds.contains('world14') ? true : null;
		for (who in Shops.OWNERS) if (Items.hasKey(who.keepsake) && Shops.knows(who) && !(spec.keepsakes ?? []).contains(who.id)) Shops.recognise(who.id);
		if (spec.duel == 'tetoling') singVocaloid();
		data.soulsHeard = spec.heard;
		for (ending in (spec.bad ?? '').split('')) Reflect.setField(data, 'raymondBad$ending', 1);
		data.creditsSeen = (spec.bad ?? '') != '' ? true : null; // salieron con ese final: ya se pueden saltar

		if (spec.at != null) data.overworldPosition = {world: spec.at.split('::')[0], node: spec.at.split('::')[1], stack: []};
		for (field in Reflect.fields(spec.set ?? {})) Reflect.setField(data, field, Reflect.field(spec.set, field));
		if (spec.lock != null) TaskKiller.prepare(spec.lock);
		if (!files) return;
		Mischief.writeUndo(); // desde ya, como al aceptar el aviso
		report();
	}

	/** Las canciones que pide Tetoling para su quiz: cuentan por su record (solo en esta partida). */
	static function singVocaloid()
	{
		var scores:Map<String, Int> = FlxG.save.data.songScores ?? new Map<String, Int>();
		for (group in (haxe.Json.parse(Paths.getTextFromFile('data/freeplay.json')).groups : Array<Dynamic>))
			if (group.id == 'vocaloid')
				for (song in (group.songs : Array<String>).slice(0, Shops.TETO_SONGS)) if (!scores.exists(song) || scores.get(song) < 1) scores.set(song, 1000);
		FlxG.save.data.songScores = scores;
		Highscore.songScores = scores;
	}

	/** Las visitas y los duelos van por dueno, no por tienda. */
	@:access(backend.Shops)
	static function meet(owner:String)
	{
		Shops.save('shopVisits', owner, 2);
		if (owner == spec.duel || owner == 'gaster') return;
		Shops.ask(owner, 2);
		Shops.win(owner);
	}

	/** Un nivel superado con todo, como si ya se hubiera pasado por el. */
	static function finish(world:String, file:OverworldFile, node:OverworldNodeFile)
	{
		var data:Dynamic = FlxG.save.data;
		OverworldData.setCompleted(world, node.id, true, false);
		if (OverworldData.hasSecret(file, node)) OverworldData.setCompleted(world, node.id + OverworldData.SECRET, true, false);
		if (node.key != null && node.key.length > 0) OverworldData.setCompleted(world, node.id + OverworldData.KEYED, true, false);
		for (star in OverworldData.stars(node)) if (star.type != 'normal') OverworldData.setCompleted(world, OverworldData.starKey(node, star), true, false);
		var card:String = OverworldData.switchCard(node);
		if (card != null && !data.cards.contains(card)) data.cards.push(card);
		if (node.item != null && node.item.length > 0) data.itemsGiven.push('$world::${node.id}');
		if (node.keyItem != null && node.keyItem.length > 0) Items.giveKey(node.keyItem);
		if (node.note != null && node.note.length > 0 && !(spec.noNotes ?? []).contains(node.note)) data.codeNotes.push(node.note);
		if (node.danmaku != null && node.danmaku.length > 0) data.danmakuDone.push(node.danmaku);
	}

	#if debug
	/** `-evento comprobar`: prepara todos, uno tras otro, mira que cada uno este justo antes de lo suyo, lo escribe en `eventos/comprobacion.txt` y se cierra. */
	@:access(backend.Shops)
	@:access(backend.Souls)
	static function checkAll(copy:Dynamic)
	{
		var out:Array<String> = [], bad:Int = 0;
		for (one in (haxe.Json.parse(Paths.getTextFromFile('data/save_events.json')).events : Array<EventSpec>))
		{
			var data:Dynamic = FlxG.save.data;
			for (field in Reflect.fields(data)) Reflect.deleteField(data, field);
			var again:Dynamic = haxe.Unserializer.run(haxe.Serializer.run(copy));
			for (field in Reflect.fields(again)) Reflect.setField(data, field, Reflect.field(again, field));
			spec = one;
			clearFolder();
			prepare();
			var wrong:Array<String> = [];
			if (substates.OverworldTutorialSubState.due() != 0 && one.fresh != true) wrong.push('sale el tutorial ${substates.OverworldTutorialSubState.due()}');
			if (one.at != null)
			{
				var world:String = one.at.split('::')[0];
				var file:OverworldFile = OverworldData.loadCached(world);
				var node:OverworldNodeFile = OverworldData.findNode(file, one.at.split('::')[1]);
				if (node == null) wrong.push('no existe ${one.at}');
				else
				{
					if (!OverworldData.isUnlocked(world, file, node)) wrong.push('${one.at} esta cerrado');
					if (one.shops != null && one.event == null && !one.shops.contains(node.shop)) wrong.push('BF no esta en esa tienda');
					if (one.equip == 'black' && Souls.at(node) == null) wrong.push('no hay alma en ${one.at}');
					if (one.castle != null)
					{
						if (OverworldData.danmakuStar(node) == null) wrong.push('${one.at} no es el castillo');
						if ('world${RaymondCastles.number()}' != one.castle) wrong.push('toca la charla ${RaymondCastles.number()}');
					}
				}
				for (other in one.worlds ?? [])
					for (node in OverworldData.loadCached(other).nodes)
						if (OverworldData.waitingItem(other, node) != null || OverworldData.waitingKeyItem(other, node) != null && (one.noKeys ?? []).length == 0
							|| OverworldData.waitingNote(other, node) && one.noNotes == null) wrong.push('$other::${node.id} aun da algo');
			}
			for (shop in one.shops ?? []) if (Shops.visits(shop) > 0) wrong.push('ya se ha entrado en $shop');
			for (who in one.keepsakes ?? []) if (Shops.recognised(who) || !Items.hasKey(Lambda.find(Shops.OWNERS, owner -> owner.id == who).keepsake)) wrong.push('$who no lo reconoce');
			for (who in Shops.OWNERS)
			{
				if (Shops.visits(Lambda.find(['gaster_w3', 'gaster_w5', 'gaster_w6', 'gaster_w8'], shop -> Shops.ownerOf(shop).id == who.id)) < 1) continue;
				if (Items.hasKey(who.keepsake) && Shops.recognised(who.id) == (one.keepsakes ?? []).contains(who.id)) wrong.push('${who.id} y su key item, al reves');
				if (who.id != 'gaster' && Shops.won(who.id) == (one.duel == who.id)) wrong.push('${who.id} y su duelo, al reves');
			}
			if (one.duel == 'tetoling' && !Shops.quizReady()) wrong.push('faltan canciones para el quiz');
			if (one.event != null)
			{
				var entry = Lambda.find(MapEvents.ALL, entry -> entry.id == one.event);
				var file:OverworldFile = OverworldData.loadCached(entry.world);
				var from:String = one.id == 'isla' ? 'estrella' : entry.from, to:String = one.id == 'isla' ? 'castillo-isla' : entry.to; // el incendio, por el otro lado
				var road = Lambda.find(file.paths, path -> path.a == from && path.b == to || path.b == from && path.a == to);
				if (road == null || !OverworldData.isPathUnlocked(entry.world, file, road)) wrong.push('camino cerrado: $from a $to');
				if (MapEvents.dueFor(entry.world, from, OverworldData.findNode(file, to)) == null) wrong.push('el evento ${one.event} no saldria');
				if (one.at != '${entry.world}::$from' && one.event != 'w1') wrong.push('BF no sale de $from');
			}
			if (wrong.length > 0) bad++;
			out.push((wrong.length > 0 ? 'FALLA ' : 'OK    ') + '${one.id}: star power ${OverworldData.starPower()}, almas ${Souls.found().length}' + (wrong.length > 0 ? ' -> ' + wrong.join('; ') : ''));
		}
		out.push(bad == 0 ? 'TODO BIEN' : '$bad con fallos');
		File.saveContent('$ROOT/comprobacion.txt', out.join('\n') + '\n');
		Sys.exit(0);
	}
	#end

	/** Lo que ha quedado, para comprobarlo (`eventos/estado.txt`). */
	static function report()
	{
		var data:Dynamic = FlxG.save.data;
		try
		{
			if (!FileSystem.exists(ROOT)) FileSystem.createDirectory(ROOT);
			File.saveContent('$ROOT/estado.txt', [
				'evento ${spec.id}', 'star power ${OverworldData.starPower()}', 'BF en ${haxe.Json.stringify(data.overworldPosition)}', 'fase ${data.raymondPhase}, charlas ${data.raymondChats}',
				'cartas ${data.cards}, puesta ${data.cardsEquipped}', 'key items ${data.keyItems}', 'notas ${data.codeNotes}', 'eventos vistos ${data.mapEvents}',
				'tiendas ${haxe.Json.stringify(data.shopVisits)}, ganadas ${haxe.Json.stringify(data.shopWon)}, key items reconocidos ${haxe.Json.stringify(data.shopKeepsake)}', 'puente ${data.raymondFall}'
			].join('\n') + '\n');
		}
		catch (e:Dynamic) {}
	}
	#end

	/** Donde empieza el juego; null: por la portada, como siempre. */
	public static function start():Void->flixel.FlxState
	{
		if (spec == null || spec.boot == 'title') return null;
		var bits:Array<String> = (spec.boot ?? 'map').split(':');
		return function():flixel.FlxState
		{
			CharacterFiles.arrival(); // lo que hace la portada: desde aqui estan los archivos de los personajes y se vigilan
			states.OverworldState.reset();
			states.OverworldState.restorePosition();
			switch (bits[0])
			{
				case 'castle':
					scene = 'castle';
					RaymondCastles.fromMap = true;
				case 'scene': scene = bits[1];
				case 'finale':
					scene = bits[1];
					RaymondFinale.step = scene;
					RaymondFinale.fromMap = true;
				default: return new states.OverworldState();
			}
			return new states.TitleState();
		};
	}

	/** La escena con la que hay que empezar (backend/Raymond.due); solo la primera vez. */
	public static function takeScene():String
	{
		var taken:String = scene;
		scene = null;
		return taken;
	}

	public static inline function hasScene():Bool
		return scene != null;
}
