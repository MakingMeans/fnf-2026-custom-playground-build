package backend;

import backend.OverworldData;

/** Quien lleva una tienda del mapa (data/gaster_shop/<tienda>.json, `owner`). */
typedef ShopOwner =
{
	var id:String;
	var name:String;
	var heals:Array<String>;    // las maldiciones que sabe quitar
	var cheap:Array<String>;    // lo que le gusta: un 15 % menos
	var dear:Array<String>;     // lo que no: un 20 % mas
	var wants:Array<String>;    // por esto paga un 50 % mas
	var dislikes:Array<String>; // y por esto, la mitad
	@:optional var song:String; // la cancion de su duelo
	var keepsake:String;        // su key item: el voto que le quito Raymond (docs/HISTORIA.md)
}

/**
 * Las cuatro tiendas del mapa y sus duenos (24/12/2026, decision del usuario; docs/specs/shops.md): Gaster en W3, Femme en W5 (para el jugador, **Infemme**: decision suya, 25/12), Tetoling en W6 y Spongephanes en
 * W8. Aqui, lo que no es dibujo: sus precios, que maldicion quita cada uno y si ya te has ganado su ayuda (el duelo de Femme y de Spongephanes, el quiz de
 * Tetoling; Gaster no pide nada). La pantalla, en states/ShopState y objects/shops. Partida: `shopWon`, `shopVisits` y `shopAsked`, por dueno.
 */
class Shops
{
	public static final OWNERS:Array<ShopOwner> = [
		{id: 'gaster', name: 'Gaster', keepsake: 'heart_locket', heals: ['blind', 'robbed'], cheap: ['p_switch', 'pocket_watch', 'eraser', 'skull'], dear: ['yoshi_egg', 'p_balloon'],
			wants: [Items.RETURN, Items.DARK_EMERALD, Items.MOON_DIAL, Items.TASK_MANAGER], dislikes: [Items.CEREAL, Items.CUPCAKE, Items.SANDWICH, Items.LASAGNA, Items.POPCORN, Items.SPAGHETTI, Items.LEMON, Items.LEEK]},
		{id: 'femme', name: 'Infemme', keepsake: 'love_letter', heals: ['sick', 'hasty', 'injured'], cheap: ['green_tea', 'hot_tea', 'energy_drink', 'two_faced_coin', 'lucky_penny'],
			dear: ['one_up', 'super_mushroom'], wants: [Items.LEMON, Items.POPCORN, Items.LASAGNA], dislikes: [Items.BIBLE, Items.ROSARY], song: 'swings-hell-tequilla'},
		{id: 'tetoling', name: 'Tetoling', keepsake: 'yin_yang_orb', heals: ['beggar', 'deaf'], cheap: ['outfit_reimu_blue', 'outfit_marisa_blue', 'outfit_marisa_green', 'red_berry', 'green_berry', 'pink_berry', 'question_block'],
			dear: ['skull'], wants: [Items.CAT_EARS, Items.GLOW_STICK, Items.CUPCAKE, Items.PET_ROCK], dislikes: [Items.LEEK, Items.KNIFE]},
		{id: 'phanes', name: 'Spongephanes', keepsake: 'garfields_plush', heals: ['wicked', 'indebted'], cheap: ['gold_coin', 'cape_feather', 'p_balloon', 'starman'], dear: ['skip_ticket'],
			wants: [Items.SANDWICH, Items.CEREAL, Items.REAL_LIKE], dislikes: ['eraser', 'pocket_watch'], song: 'pool-parti'}
	];

	/** Las canciones de Vocaloid que pide Tetoling antes de su quiz. */
	public static inline final TETO_SONGS:Int = 8;

	public static function owner(id:String):ShopOwner
		return Lambda.find(OWNERS, who -> who.id == id);

	/**
	 * El archivo de una tienda. Con `base` (la de Gaster en W0) lleva encima el de otra: suyo es lo que traiga, y sus temas de TALK van delante, o en
	 * el sitio del que se llame igual.
	 */
	public static function read(shop:String):Dynamic
	{
		var mine:Dynamic = haxe.Json.parse(Paths.getTextFromFile('data/gaster_shop/$shop.json'));
		if (mine.base == null) return mine;
		var out:Dynamic = read(mine.base);
		for (field in Reflect.fields(mine))
		{
			var value:Dynamic = Reflect.field(mine, field), old:Dynamic = Reflect.field(out, field);
			if (field == 'talk')
			{
				var topics:Array<Dynamic> = old, fresh:Array<Dynamic> = [];
				for (topic in (value : Array<Dynamic>))
				{
					var at:Int = [for (one in topics) one.name].indexOf(topic.name);
					if (at < 0) fresh.push(topic);
					else topics[at] = topic;
				}
				Reflect.setField(out, field, fresh.concat(topics));
			}
			else if (field == 'lines' || field == 'words') for (name in Reflect.fields(value)) Reflect.setField(old, name, Reflect.field(value, name));
			else Reflect.setField(out, field, value);
		}
		return out;
	}

	/** El dueno de una tienda; Gaster si su archivo no dice otro. */
	public static function ownerOf(shop:String):ShopOwner
	{
		var who:ShopOwner = null;
		try who = owner(haxe.Json.parse(Paths.getTextFromFile('data/gaster_shop/$shop.json')).owner) catch (e:Dynamic) {}
		return who != null ? who : OWNERS[0];
	}

	// ------------------------------------------------------------------ los precios
	/** Lo que pide por algo que cuesta `base`: -1 mas barato, 1 mas caro, 0 lo normal. */
	public static function mood(who:ShopOwner, item:String):Int
		return who.cheap.contains(item) ? -1 : who.dear.contains(item) ? 1 : 0;

	public static function price(who:ShopOwner, item:String, base:Int):Int
	{
		var mine:Float = switch (mood(who, item))
		{
			case -1: base * 0.85;
			case 1: base * 1.2;
			default: base;
		}
		if (CharacterFiles.grudge(who.id)) mine *= CharacterFiles.GRUDGE; // le han borrado el archivo
		return Math.round(mine);
	}

	/** Lo que paga por uno de la bolsa. */
	public static function pays(who:ShopOwner, item:String):Int
	{
		var base:Int = Items.info(item).sell;
		return who.wants.contains(item) ? Math.round(base * 1.5) : who.dislikes.contains(item) ? Std.int(Math.max(1, base * 0.5)) : base;
	}

	// ------------------------------------------------------------------ ganarse su ayuda
	static function saved(field:String, id:String):Dynamic
	{
		var data:Dynamic = Reflect.field(FlxG.save.data, field);
		return data == null ? null : Reflect.field(data, id);
	}

	static function save(field:String, id:String, value:Dynamic)
	{
		if (Reflect.field(FlxG.save.data, field) == null) Reflect.setField(FlxG.save.data, field, {});
		Reflect.setField(Reflect.field(FlxG.save.data, field), id, value);
		FlxG.save.flush();
	}

	/** Ya ayuda del todo: vende lo que escondia, quita sus maldiciones y cuenta lo que sabe. Gaster, siempre. */
	public static function won(id:String):Bool
		return id == 'gaster' || saved('shopWon', id) == true #if debug || Sys.args().contains('-shop-won') #end;

	public static function win(id:String)
		save('shopWon', id, true);

	// ------------------------------------------------------------------ la historia (25/12/2026, docs/HISTORIA.md)
	/** Se lleva su key item y aun no lo ha visto: lo reconoce al entrar, una sola vez, y su tienda sale marcada en el mapa de la M. */
	public static function recognises(who:ShopOwner):Bool
		return Items.hasKey(who.keepsake) && !recognised(who.id);

	/** Ya ha contado lo de su key item. */
	public static function recognised(id:String):Bool
		return saved('shopKeepsake', id) == true #if debug || Sys.args().contains('-shop-keepsake') #end;

	public static function recognise(id:String)
		save('shopKeepsake', id, true);

	/** El key item que se acaba de ensenar a su dueno: al volver al mapa se dice lo que hace desde ahora (OverworldState). */
	public static var woken:String = null;

	/** A quien llevar un key item que aun no ha visto su dueno: con su nombre si ya se conoce su tienda (el usuario, 29/12/2026). */
	public static function keyHint(id:String):String
	{
		var who:ShopOwner = Lambda.find(OWNERS, owner -> owner.keepsake == id);
		if (who == null || recognised(who.id)) return '';
		return !knows(who) ? GameLines.at('key_owner', 2) : GameLines.at('key_owner', who.id == 'femme' || who.id == 'tetoling' ? 1 : 0, ['WHO' => who.name]);
	}

	/**
	 * Que capitulos de ese tema ha contado ya (su sitio en `variants`): los temas `chapters` cuentan uno cada vez que se pregunta, el primero de los que
	 * tocan (`ready`) que falte. En una partida del 25/12 por la manana era solo cuantos.
	 */
	public static function chapters(owner:String, topic:String, ready:Array<Int>):Array<Int>
	{
		var told:Dynamic = saved('shopChapters', '$owner:$topic');
		if (told == null) return [];
		return Std.isOfType(told, Array) ? (told : Array<Int>).copy() : ready.slice(0, told);
	}

	public static function tell(owner:String, topic:String, told:Array<Int>)
		save('shopChapters', '$owner:$topic', told);

	/** 0, aun no ha pedido nada; 1, Tetoling ya ha dicho cuantas canciones quiere; 2, ya ha retado: se vuelve a ello desde TALK. */
	public static function asked(id:String):Int
	{
		var step:Null<Int> = saved('shopAsked', id);
		return step == null ? 0 : step;
	}

	public static function ask(id:String, step:Int)
		save('shopAsked', id, Std.int(Math.max(step, asked(id))));

	/** Cuantas veces se ha entrado en una tienda. La de Gaster cuenta tambien lo que ya habia en `gasterShops`. */
	public static function visits(shop:String):Int
	{
		#if debug
		var at:Int = Sys.args().indexOf('-shop-visits');
		if (at > -1 && at + 1 < Sys.args().length) return Std.parseInt(Sys.args()[at + 1]);
		#end
		var count:Null<Int> = saved('shopVisits', ownerOf(shop).id);
		if (count == null) count = ownerOf(shop).id == 'gaster' && saved('gasterShops', shop) == true ? 1 : 0;
		return count;
	}

	/** A cuantos duenos se ha conocido ya. */
	public static function met():Int
		return Lambda.count(OWNERS, knows);

	/** Ya se ha entrado en su tienda. */
	public static function visited(id:String):Bool
		return knows(owner(id));

	static function knows(who:ShopOwner):Bool
		return saved('shopVisits', who.id) > 0 || who.id == 'gaster' && FlxG.save.data.gasterShops != null;

	/** Lo que dice el inventario de como se quita una maldicion: solo lo que el jugador puede saber ya. */
	public static function liftHint(curse:String):String
	{
		var who:ShopOwner = healer(curse);
		if (who == null || !knows(who)) return GameLines.at('curse_lift');
		return GameLines.at('curse_lift', won(who.id) ? 1 : 2, ['WHO' => who.name, 'EXP' => '${Curses.PRAYER}']);
	}

	public static function visit(shop:String)
		save('shopVisits', ownerOf(shop).id, visits(shop) + 1);

	public static function forget(shop:String)
	{
		for (field in ['shopVisits', 'gasterShops'])
		{
			var data:Dynamic = Reflect.field(FlxG.save.data, field);
			if (data != null) Reflect.deleteField(data, field == 'gasterShops' ? shop : ownerOf(shop).id);
		}
		FlxG.save.flush();
	}

	// ------------------------------------------------------------------ el duelo
	/** El dueno contra el que se esta tocando, y su tienda; null si no es un duelo. */
	public static var dueling:String = null;
	static var duelShop:String = null;

	/** Deja lista la cancion del duelo. Se juega como una del mapa (carta, objetos y maldiciones), pero no es de ningun nodo. */
	public static function prepareDuel(who:ShopOwner, shop:String):Bool
	{
		if (who.song == null || !states.QuickSongState.prepare(who.song)) return false;
		states.OverworldState.duelStarts();
		PlayState.chartingMode = false;
		PlayState.deathCounter = 0;
		Checkpoints.forget();
		dueling = who.id;
		duelShop = shop;
		#if debug
		// -duel-test <s>: desde ese segundo y con el bot, que aqui cuenta como ganar; -duel-lose <s>: igual, sin tocar nada, para perder
		for (arg in ['-duel-test', '-duel-lose'])
		{
			var at:Int = Sys.args().indexOf(arg);
			if (at < 0) continue;
			PlayState.startOnTime = Std.parseFloat(Sys.args()[at + 1]) * 1000;
			PlayState.seenCutscene = true; // sin la intro
			if (arg == '-duel-test') ClientPrefs.data.gameplaySettings.set('botplay', true);
		}
		#end
		return true;
	}

	/** Se acaba (o se deja) la cancion: de vuelta a la tienda. Perder no cuesta nada. */
	public static function duelOver(won:Bool)
	{
		var who:String = dueling;
		dueling = null;
		Checkpoints.forget();
		if (won) win(who);
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		states.OverworldState.fromOverworld = false;
		flixel.addons.transition.FlxTransitionableState.skipNextTransOut = true;
		MusicBeatState.switchState(new states.ShopState(duelShop, true, won ? 'won' : 'lost'));
	}

	// ------------------------------------------------------------------ los textos
	/** Las ayudas estan en mayusculas, como habla Gaster. Los demas las escriben normal. */
	public static function soft(text:String):String
	{
		var out:String = '';
		var up:Bool = true;
		for (word in text.toLowerCase().split(' '))
		{
			var bare:String = word.replace('.', '').replace(',', '').replace('!', '');
			if (bare == 'exp') word = word.toUpperCase();
			else if (up || bare == 'sick' || bare.startsWith('1-up')) word = capital(word);
			up = word.endsWith('.') || word.endsWith('?');
			out += (out.length > 0 ? ' ' : '') + word;
		}
		return out.replace('1-up', '1-Up').replace('d0n\'t', "D0n't");
	}

	/** «PURPLE MARISA», «Purple Marisa». */
	public static function title(text:String):String
		return [for (word in text.toLowerCase().split(' ')) capital(word)].join(' ');

	static inline function capital(word:String):String
		return word.charAt(0).toUpperCase() + word.substr(1);

	/** Cuantas canciones del paquete de Vocaloid se han ganado, en el mapa o en Freeplay, cada una una vez. */
	public static function vocaloidWins():Int
	{
		#if debug
		var at:Int = Sys.args().indexOf('-teto-songs');
		if (at > -1 && at + 1 < Sys.args().length) return Std.parseInt(Sys.args()[at + 1]);
		#end
		var pack:Array<String> = [];
		try
		{
			var data:Dynamic = haxe.Json.parse(Paths.getTextFromFile('data/freeplay.json'));
			for (group in (data.groups : Array<Dynamic>)) if (group.id == 'vocaloid') pack = group.songs;
		}
		catch (e:Dynamic) {}
		return pack.filter(songWon).length;
	}

	static function songWon(song:String):Bool
	{
		for (key => score in Highscore.songScores)
			if (score > 0 && (key == song || key.startsWith('$song-') && ['easy', 'hard', 'normal', 'erect', 'nightmare'].contains(key.substr(song.length + 1)))) return true;
		return false;
	}

	/** Las canciones de los duelos que aun no se han ganado (Freeplay y creditos). */
	public static function lockedSongs():Array<String>
		return [for (who in OWNERS) if (who.song != null && !won(who.id)) who.song];

	/** Tetoling ya puede hacer su quiz. */
	public static function quizReady():Bool
		return vocaloidWins() >= TETO_SONGS;

	// ------------------------------------------------------------------ las maldiciones
	public static function healer(curse:String):ShopOwner
		return Lambda.find(OWNERS, who -> who.heals.contains(curse));

	/** Las tiendas a las que ya se puede entrar, por dueno. */
	public static function open():Array<String>
	{
		var out:Array<String> = [];
		for (world in OverworldData.listWorlds())
		{
			if (world.startsWith('zz_') || !OverworldData.isWorldVisited(world)) continue;
			var file:OverworldFile = OverworldData.loadCached(world);
			if (file == null) continue;
			for (node in file.nodes)
				if (node.type == 'shop' && node.shop != null && OverworldData.isUnlocked(world, file, node)) out.push(ownerOf(node.shop).id);
		}
		return out;
	}

	/** De quien ya puede quitar algo: con su tienda abierta y, Tetoling, con el quiz a mano. Raymond ya no lo mira: una ofrenda quita cualquiera (él, 29/12/2026). */
	public static function healers():Array<String>
		return open().filter(id -> id != 'tetoling' || won(id) || quizReady());
}
