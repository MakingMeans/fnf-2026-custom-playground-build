package backend;

/** Un objeto de un solo uso del inventario. */
typedef ItemInfo =
{
	var id:String;       // el nombre de su animacion en images/items/items
	var name:String;
	var text:String;     // lo que hace, en ingles (lo lee el jugador)
	var sell:Int;        // lo que paga Gaster (lo que cuestan los que vende, en data/gaster_shop/items.json)
	@:optional var unique:Bool; // sale de las estrellas de un nodo y no vuelve a salir
	@:optional var onMap:Bool;  // se usa en el mapa en el momento (Skip Ticket, P-Balloon, ? Block, Diplopia, Steam Sale), no en la siguiente cancion
}

/** Un hueco ocupado del inventario: el objeto y si esta en uso (hace su efecto desde la siguiente cancion). */
typedef BagItem =
{
	var id:String;
	var on:Bool;
	@:optional var wins:Null<Int>; // Yoshi Egg: las canciones ganadas con el en uso
}

/**
 * Los objetos del inventario (19/12/2026, peticion del usuario), al estilo de Undertale: caben ocho, se usan antes de una
 * cancion y su efecto dura hasta que se gana una. Puede haber tres en uso a la vez, tambien iguales; las cartas van aparte.
 * Solo valen en las canciones que se abren desde el mapa, no en Freeplay ni en el danmaku.
 *  - `items` de la partida: lo que se lleva. `itemsGiven`: los nodos que ya dieron el suyo ("mundo::nodo"), que no lo repiten.
 *  - Lo que hace cada uno esta en PlayState (`updateItems`, `itemSavesLife`) y, en las canciones con vida propia, en su escenario.
 * Ver docs/specs/items.md.
 */
class Items
{
	public static inline final ONE_UP:String = 'one_up';
	public static inline final CEREAL:String = 'sunky_cereal';
	public static inline final OIL:String = 'tarnished_oil';
	/** El de Paracetamol (W2, castillo; 21/12/2026). */
	public static inline final PARACETAMOL:String = 'paracetamol';
	/** Los BAD y los SHIT cuentan como GOOD (hasta el 23/12/2026, las Safety Goggles, que no daba ningun nivel). */
	public static inline final CUPCAKE:String = 'tsundere_cupcake';
	static inline final OLD_GOGGLES:String = 'safety_goggles';
	/** El de Butcher Vanity (W3, casa; 21/12/2026): cada 10 fallos, la vida se rellena hasta la mitad. */
	public static inline final KNIFE:String = 'butcher_knife';
	// los especiales de W4 en adelante (23/12/2026; efectos en docs/specs/items.md). Cada uno sale de un nodo, una vez
	public static inline final SANDWICH:String = 'ham_sandwich';
	public static inline final BIBLE:String = 'bible';
	public static inline final ROSARY:String = 'rosary';
	public static inline final OLD_RING:String = 'old_ring';
	public static inline final TASK_MANAGER:String = 'task_manager';
	public static inline final LASAGNA:String = 'cold_lasagna';
	public static inline final DARK_EMERALD:String = 'dark_emerald';
	public static inline final BADGE:String = 'security_badge';
	public static inline final POPCORN:String = 'stale_popcorn';
	public static inline final GLOW_STICK:String = 'glow_stick';
	public static inline final REAL_LIKE:String = 'real_like';
	public static inline final SPAGHETTI:String = 'papyrus_spaghetti';
	public static inline final CIRNO_9:String = 'cirno_9';
	public static inline final MOON_DIAL:String = 'moon_dial';
	public static inline final PET_ROCK:String = 'pet_rock';
	public static inline final LEEK:String = 'leek';
	public static inline final CATNIP:String = 'catnip';
	public static inline final CAT_EARS:String = 'cat_ears';
	public static inline final RETURN:String = 'return_by_death';
	public static inline final WIND_KEY:String = 'wind_up_key';
	public static inline final ICE_FLOWER:String = 'ice_flower';
	public static inline final LEMON:String = 'lemon';
	// los genericos (20/12/2026, lista del usuario; nombres mios): los vende Gaster en todas las tiendas, una y otra vez
	public static inline final GREEN_TEA:String = 'green_tea';
	public static inline final HOT_TEA:String = 'hot_tea';
	public static inline final PLASTER:String = 'plaster';
	public static inline final IRON_PLATE:String = 'iron_plate';
	public static inline final LUCKY_PENNY:String = 'lucky_penny';
	public static inline final GOLD_COIN:String = 'gold_coin';
	public static inline final POCKET_WATCH:String = 'pocket_watch';
	public static inline final ERASER:String = 'eraser';
	public static inline final ENERGY_DRINK:String = 'energy_drink';
	public static inline final SKIP_TICKET:String = 'skip_ticket';
	public static inline final TWO_FACED_COIN:String = 'two_faced_coin';
	/** No va al inventario: al comprarlo da 1 de star power (OverworldData.addStarShard). */
	public static inline final STAR_SHARD:String = 'star_shard';
	// los de Super Mario World (20/12/2026, maqueta 05e): tambien los vende Gaster una y otra vez
	public static inline final SUPER_MUSHROOM:String = 'super_mushroom';
	public static inline final FIRE_FLOWER:String = 'fire_flower';
	public static inline final CAPE_FEATHER:String = 'cape_feather';
	public static inline final STARMAN:String = 'starman';
	public static inline final P_SWITCH:String = 'p_switch';
	public static inline final NOTE_BLOCK:String = 'note_block';
	public static inline final YOSHI_EGG:String = 'yoshi_egg';
	public static inline final QUESTION_BLOCK:String = 'question_block';
	public static inline final RED_BERRY:String = 'red_berry';
	public static inline final PINK_BERRY:String = 'pink_berry';
	public static inline final GREEN_BERRY:String = 'green_berry';
	public static inline final SKULL:String = 'skull';
	public static inline final GRAY_P_SWITCH:String = 'gray_p_switch';
	public static inline final P_BALLOON:String = 'p_balloon';
	// los cinco del 29/12/2026 (dibujos de GPT y efectos aprobados por el): corrientes, los venden las tiendas
	public static inline final R_KEY:String = 'r_key';
	public static inline final DIPLOPIA:String = 'diplopia';
	public static inline final PLAN_C:String = 'plan_c';
	public static inline final STEAM_SALE:String = 'steam_sale';
	public static inline final OLD_TWITTER:String = 'twitter_old';

	/** `sell`, lo que paga Gaster por uno: la sexta parte de lo que cuesta en su tienda (data/gaster_shop/items.json). */
	static final TABLE:Array<{id:String, sell:Int, ?unique:Bool, ?onMap:Bool}> = [
		{id: ONE_UP, sell: 75},
		{id: CEREAL, sell: 540, unique: true},
		{id: OIL, sell: 390, unique: true},
		{id: PARACETAMOL, sell: 516, unique: true},
		{id: CUPCAKE, sell: 218, unique: true},
		{id: KNIFE, sell: 326, unique: true},
		{id: SANDWICH, sell: 370, unique: true},
		{id: BIBLE, sell: 348, unique: true},
		{id: ROSARY, sell: 308, unique: true},
		{id: OLD_RING, sell: 350, unique: true},
		{id: TASK_MANAGER, sell: 352, unique: true},
		{id: LASAGNA, sell: 328, unique: true},
		{id: DARK_EMERALD, sell: 426, unique: true},
		{id: BADGE, sell: 442, unique: true},
		{id: POPCORN, sell: 446, unique: true},
		{id: GLOW_STICK, sell: 354, unique: true},
		{id: REAL_LIKE, sell: 672, unique: true},
		{id: SPAGHETTI, sell: 386, unique: true},
		{id: CIRNO_9, sell: 188, unique: true},
		{id: MOON_DIAL, sell: 456, unique: true},
		{id: PET_ROCK, sell: 1788, unique: true},
		{id: LEEK, sell: 616, unique: true},
		{id: CATNIP, sell: 320, unique: true},
		{id: CAT_EARS, sell: 630, unique: true},
		{id: RETURN, sell: 884, unique: true},
		{id: WIND_KEY, sell: 470, unique: true},
		{id: ICE_FLOWER, sell: 650, unique: true},
		{id: LEMON, sell: 436, unique: true},
		{id: GREEN_TEA, sell: 50},
		{id: HOT_TEA, sell: 100},
		{id: PLASTER, sell: 50},
		{id: IRON_PLATE, sell: 100},
		{id: LUCKY_PENNY, sell: 41},
		{id: GOLD_COIN, sell: 83},
		{id: POCKET_WATCH, sell: 16},
		{id: ERASER, sell: 66},
		{id: ENERGY_DRINK, sell: 58},
		{id: SKIP_TICKET, sell: 250, onMap: true},
		{id: TWO_FACED_COIN, sell: 50},
		{id: SUPER_MUSHROOM, sell: 66},
		{id: FIRE_FLOWER, sell: 58},
		{id: CAPE_FEATHER, sell: 50},
		{id: STARMAN, sell: 83},
		{id: P_SWITCH, sell: 41},
		{id: NOTE_BLOCK, sell: 41},
		{id: YOSHI_EGG, sell: 50},
		{id: QUESTION_BLOCK, sell: 33, onMap: true},
		{id: RED_BERRY, sell: 20},
		{id: PINK_BERRY, sell: 20},
		{id: GREEN_BERRY, sell: 25},
		{id: SKULL, sell: 50},
		{id: GRAY_P_SWITCH, sell: 83},
		{id: P_BALLOON, sell: 50, onMap: true},
		{id: R_KEY, sell: 100},
		{id: DIPLOPIA, sell: 133, onMap: true},
		{id: PLAN_C, sell: 66},
		{id: STEAM_SALE, sell: 83, onMap: true},
		{id: OLD_TWITTER, sell: 41}
	];

	/** Todos, en su orden. El nombre y lo que hacen, en data/descriptions.json (Descriptions). */
	public static var ALL(get, never):Array<ItemInfo>;
	static var all:Array<ItemInfo> = null;

	static function get_ALL():Array<ItemInfo>
		return all ??= [for (row in TABLE) {id: row.id, name: Descriptions.name('items', row.id), text: Descriptions.text('items', row.id), sell: row.sell, unique: row.unique, onMap: row.onMap}];

	/**
	 * Lo que hay que saber antes de ponerse uno (25/12/2026): que no va a servir con la carta que se lleva, o cuanto dolera cada fallo con
	 * varios Skull. null: nada que avisar. No se prohibe.
	 */
	public static function warning(id:String):String
	{
		var worn:Array<String> = inUse();
		var card:String = Cards.equipped()[0];
		var free:Bool = worn.contains(BIBLE); // la carta no cobra nada
		if (id == SKULL)
		{
			var skulls:Int = worn.filter(other -> other == SKULL).length + 1;
			if (skulls < 2) return null;
			var times:Int = Std.int(Math.pow(SKULL_DAMAGE, skulls)) * (card == 'red' && !free ? 3 : 1);
			return GameLines.at('item_warning', 0, ['TIMES' => '$times']);
		}
		return switch (id)
		{
			case ENERGY_DRINK | LASAGNA | POPCORN if (card == 'purple' && !free): GameLines.at('item_warning', 1);
			case PARACETAMOL if (card == 'purple' && !free): GameLines.at('item_warning', 2);
			case TASK_MANAGER if (card == 'brown'): GameLines.at('item_warning', 3);
			case CIRNO_9 if (card == 'red'): GameLines.at('item_warning', 4);
			case ROSARY if (card == 'blue'): GameLines.at('item_warning', 5);
			default: null;
		}
	}

	/** Lo que puede salir de un ? Block: los genericos de Gaster de la lista del usuario (no la Star Shard). */
	public static final BLOCK_POOL:Array<String> = [GREEN_TEA, HOT_TEA, PLASTER, IRON_PLATE, LUCKY_PENNY, GOLD_COIN, POCKET_WATCH, ERASER,
		ENERGY_DRINK, SKIP_TICKET, TWO_FACED_COIN];

	/** Lo que hace cada generico: cuanto cura de mas cada nota, cuanto quitan de menos los fallos, cuanta EXP de mas. */
	public static inline final GREEN_TEA_GAIN:Float = 0.10;
	public static inline final HOT_TEA_GAIN:Float = 0.25;
	public static inline final PLASTER_CUT:Float = 0.10;
	public static inline final IRON_PLATE_CUT:Float = 0.25;
	public static inline final LUCKY_PENNY_EXP:Float = 0.10;
	public static inline final GOLD_COIN_EXP:Float = 0.25;
	/** Pocket Watch: los segundos que quedan cuando suena. Eraser: los fallos que borra cada uno. */
	public static inline final WATCH_SECONDS:Float = 20;
	public static inline final ERASER_MISSES:Int = 10;

	/** Los de SMW (maqueta 05e). Super Mushroom: la vida que para (un 25 % de la barra, que es 2). Fire Flower: cuanto cura un SICK!. */
	public static inline final MUSHROOM_SHIELD:Float = 0.5;
	public static inline final FLOWER_HEAL:Float = 2;
	/** Starman: con cuanta vida salta (un 15 %) y cuantos segundos dura. */
	public static inline final STAR_HEALTH:Float = 0.3;
	public static inline final STAR_SECONDS:Float = 8;
	/** P-Switch: los segundos tras el primer fallo y la EXP de cada nota. Gray P-Switch: los ultimos segundos y la EXP de cada SICK!. */
	public static inline final P_SWITCH_SECONDS:Float = 10;
	public static inline final P_SWITCH_EXP:Int = 3;
	public static inline final GRAY_SECONDS:Float = 30;
	public static inline final GRAY_EXP:Int = 5;
	/** Yoshi Egg: las canciones ganadas para que salga el 1-Up. */
	public static inline final EGG_WINS:Int = 3;
	/** Red Berry: cada cuantas notas seguidas y cuanto cura. Pink Berry: cada cuantas notas del mejor combo da 1 EXP. Green Berry: su EXP. */
	public static inline final RED_BERRY_COMBO:Int = 10;
	public static inline final RED_BERRY_HEAL:Float = 0.06;
	public static inline final PINK_BERRY_COMBO:Int = 20;
	public static inline final GREEN_BERRY_EXP:Int = 20;
	/** Skull: cuanto mas quitan los fallos y cuanta mas EXP. */
	public static inline final SKULL_DAMAGE:Float = 2;
	public static inline final SKULL_EXP:Float = 2;

	/** Plan C: los segundos sin poder perder. Old Twitter: cada cuantas notas (los 140 caracteres de un tuit) y la EXP que da. Steam Sale: lo que se paga. */
	public static inline final PLAN_SECONDS:Float = 30;
	public static inline final TWEET_NOTES:Int = 140;
	public static inline final TWEET_EXP:Int = 20;
	public static inline final SALE_PRICE:Float = 0.5;

	/** Butcher's Knife: cada cuantos fallos actua y hasta donde sube la vida (la mitad de la barra, que va de 0 a 2). */
	public static inline final KNIFE_MISSES:Int = 10;
	public static inline final KNIFE_HEALTH:Float = 1.0;
	/** Lo mas que salva en una cancion (decision del usuario, 25/12/2026). */
	public static inline final KNIFE_SAVES:Int = 3;

	/** Los especiales de W4 en adelante. La vida va de 0 a 2: un 1 % son 0,02. */
	public static inline final SANDWICH_HEAL:Float = 0.06;
	public static inline final ROSARY_FLOOR:Float = 0.8;
	public static inline final RING_NOTES:Int = 50;
	public static inline final MAX_RINGS:Int = 3;
	public static inline final TASKS:Int = 3;
	public static inline final LASAGNA_EXTRA:Float = 0.5;
	public static inline final EMERALD_COMBO:Int = 100;
	public static inline final EMERALD_SECONDS:Float = 10;
	public static inline final BADGE_SECONDS:Float = 20;
	public static inline final POPCORN_HEALTH:Float = 1.8;
	public static inline final POPCORN_EXP:Float = 1.5;
	public static inline final GLOW_GAIN:Float = 0.5;
	public static inline final GLOW_COMBO:Int = 200;
	public static inline final LIKE_HIT:Float = 0.4;
	public static inline final SPAGHETTI_HEAL:Float = 0.06;
	public static inline final CIRNO_NOTES:Int = 9;
	public static inline final DIAL_WINDOW:Float = 1.2;
	public static inline final LEEK_HEAL:Float = 2;
	public static inline final EARS_SECONDS:Float = 0.5;
	/** Return by Death Syringe: cuantos segundos vuelve atras la cancion. Wind-up Key: que parte de lo malo de un contador se come. Ice Flower: lo que cura. */
	public static inline final RETURN_SECONDS:Float = 15;
	public static inline final WIND_SHARE:Float = 0.25;
	public static inline final ICE_HEAL:Float = 0.5;

	/** Wind-up Key: lo que se come la llave de lo primero que suba un contador de 0 a 100 (calor, miedo, sueño, bateria...). */
	public static inline function windReserve():Float
		return count(WIND_KEY) > 0 ? WIND_SHARE * 100 : 0;

	/** Las canciones con un contador en el que la llave hace algo; en las demas, el menu previo avisa antes de gastarla (el, 26/12/2026). */
	static final WIND_SONGS:Array<String> = ['hito-mania', 'thermal-shock', 'shotgun-shell', 'toxic-gossip-train', 'ballistic', 'overhead', 'overhead-erect', 'ego-renegade-boy', 'so-sorry',
		'future-sound', 'fight-or-flight', 'launch-sequence', 'power-hour'];

	/** Uno en uso que en esa cancion no hace nada: la llave donde no hay contador y la R Key sin nada que recuperar. */
	public static function idle(id:String, song:String):Bool
	{
		return switch (id)
		{
			case WIND_KEY: !WIND_SONGS.contains(Paths.formatToSongPath(song));
			case R_KEY: !Lambda.exists(inUse(), other -> other != R_KEY && other != YOSHI_EGG); // el huevo no se gasta: cuenta la victoria
			default: false;
		}
	}

	/** Las cartas puestas no cobran nada, solo hacen su parte buena: con la Bible, o en Freeplay si se ha elegido sin pegas (Cards.free). */
	public static inline function freeCards():Bool
		return count(BIBLE) > 0 || Cards.free;

	/** Cuantos caben y cuantos pueden estar en uso a la vez. */
	public static inline final SIZE:Int = 8;
	public static inline final MAX_ON:Int = 3;

	/** Paracetamol: con cuanta vida salta (un 20 %) y hasta cuanta sube (un 60 %). */
	public static inline final PARA_HEALTH:Float = 0.4;
	public static inline final PARA_TO:Float = 1.2;

	/** Sunky's Cereal: lo que cura por segundo (la barra entera son 2). */
	public static inline final CEREAL_HEAL:Float = 0.04;
	/** Tarnished Oil: cuanto mas cura cada nota. */
	public static inline final OIL_GAIN:Float = 0.35;

	public static function info(id:String):ItemInfo
		return Lambda.find(ALL, item -> item.id == id);

	// ------------------------------------------------------------------ inventario
	/** Lo que se lleva, en orden. Es una copia: para cambiarlo, las funciones de abajo. */
	public static function bag():Array<BagItem>
	{
		var saved:Dynamic = Reflect.field(FlxG.save.data, 'items');
		if (saved == null || !Std.isOfType(saved, Array)) return [];
		var out:Array<BagItem> = [];
		var on:Int = 0;
		for (entry in (saved : Array<Dynamic>))
		{
			if (entry != null && entry.id == OLD_GOGGLES) entry.id = CUPCAKE; // el nombre de antes del 23/12/2026
			if (entry == null || info(entry.id) == null || out.length >= SIZE) continue; // una partida rota no rompe el menu
			var used:Bool = entry.on == true && on < MAX_ON;
			if (used) on++;
			var item:BagItem = {id: entry.id, on: used};
			if (entry.id == YOSHI_EGG && entry.wins != null) item.wins = Std.int(entry.wins);
			out.push(item);
		}
		return out;
	}

	static function save(list:Array<BagItem>)
	{
		Reflect.setField(FlxG.save.data, 'items', list);
		FlxG.save.flush();
	}

	public static inline function hasRoom():Bool
		return bag().length < SIZE;

	/** Mete uno en el inventario. false si no cabe. */
	public static function give(id:String):Bool
	{
		var list:Array<BagItem> = bag();
		if (info(id) == null || list.length >= SIZE) return false;
		list.push({id: id, on: false});
		save(list);
		return true;
	}

	/** Los que estan en uso, en orden. */
	public static function inUse():Array<String>
		return [for (item in bag()) if (item.on) item.id];

	/** Pone en uso el de ese hueco. false si ya lo estaba o si ya hay tres. */
	public static function use(index:Int):Bool
	{
		var list:Array<BagItem> = bag();
		if (index < 0 || index >= list.length || list[index].on || inUse().length >= MAX_ON) return false;
		list[index].on = true;
		save(list);
		return true;
	}

	/** ? Block: se abre en su hueco y deja alli un objeto de BLOCK_POOL al azar (no en uso). Devuelve cual. */
	public static function openBlock(index:Int):String
	{
		var list:Array<BagItem> = bag();
		if (index < 0 || index >= list.length || list[index].id != QUESTION_BLOCK) return null;
		var id:String = FlxG.random.getObject(blockPool());
		list[index] = {id: id, on: false};
		save(list);
		return id;
	}

	/** Lo de BLOCK_POOL que ya se podria comprar con el star power que se tiene (23/12/2026: que el bloque no regale antes de tiempo). */
	public static function blockPool():Array<String>
	{
		var need:Map<String, Int> = new Map<String, Int>();
		try
		{
			var data:Dynamic = haxe.Json.parse(Paths.getTextFromFile('data/gaster_shop/items.json'));
			for (item in (data.items : Array<Dynamic>))
				if (item.stars != null) need.set(item.id, item.stars);
		}
		catch (e:Dynamic) trace('items.json: $e');
		var power:Int = OverworldData.starPower();
		var pool:Array<String> = [for (id in BLOCK_POOL) if (!need.exists(id) || need.get(id) <= power) id];
		return pool.length > 0 ? pool : [GREEN_TEA];
	}

	/** Quita el primero que haya de ese objeto (el P-Balloon, al elegir adonde vuela). */
	public static function removeOne(id:String)
	{
		var list:Array<BagItem> = bag();
		for (i => item in list) if (item.id == id)
		{
			list.splice(i, 1);
			save(list);
			return;
		}
	}

	// ------------------------------------------------------------------ Diplopia y Steam Sale (29/12/2026): se usan en el mapa
	/** Diplopia: los huecos de la bolsa que puede copiar. Lo unico no, ni otra Diplopia (se quedaria igual). */
	public static function copyable():Array<Int>
	{
		var list:Array<BagItem> = bag();
		return [for (i in 0...list.length) if (info(list[i].id).unique != true && list[i].id != DIPLOPIA) i];
	}

	/** La Diplopia del hueco `from` pasa a ser otro objeto como el del hueco `slot`, sin poner en uso: siempre cabe. Devuelve cual, o null si no se puede. */
	public static function duplicate(from:Int, slot:Int):String
	{
		var list:Array<BagItem> = bag();
		if (from < 0 || from >= list.length || list[from].id != DIPLOPIA || !copyable().contains(slot)) return null;
		var id:String = list[slot].id;
		list[from] = {id: id, on: false};
		save(list);
		return id;
	}

	/** Steam Sale: hay una rebaja esperando a la proxima compra (`steamSale` de la partida). */
	public static inline function saleOn():Bool
		return FlxG.save.data.steamSale == true;

	/** Usa la Steam Sale de ese hueco. false si ya hay una rebaja en marcha: no se suman. */
	public static function startSale(index:Int):Bool
	{
		var list:Array<BagItem> = bag();
		if (saleOn() || index < 0 || index >= list.length || list[index].id != STEAM_SALE) return false;
		FlxG.save.data.steamSale = true;
		remove(index);
		return true;
	}

	/** Se ha comprado algo a mitad de precio: se acabo la rebaja. */
	public static function endSale()
	{
		if (!saleOn()) return;
		FlxG.save.data.steamSale = null;
		FlxG.save.flush();
	}

	/** Yoshi Egg: las canciones ganadas con el en uso (0 a EGG_WINS - 1). */
	public static function eggWins(item:BagItem):Int
		return item != null && item.wins != null ? item.wins : 0;

	/** Quita el de ese hueco (tirado o vendido), este en uso o no. Devuelve cual era. */
	public static function remove(index:Int):String
	{
		var list:Array<BagItem> = bag();
		if (index < 0 || index >= list.length) return null;
		var id:String = list[index].id;
		list.splice(index, 1);
		save(list);
		return id;
	}

	// ------------------------------------------------------------------ el objeto de un nodo
	static function given():Array<String>
	{
		var saved:Dynamic = Reflect.field(FlxG.save.data, 'itemsGiven');
		return saved != null && Std.isOfType(saved, Array) ? (saved : Array<String>) : [];
	}

	/** Si ese nodo ya dio su objeto (aunque despues se gastara, se tirara o se reiniciara el mundo). */
	public static inline function nodeGave(world:String, node:String):Bool
		return given().contains('$world::$node');

	/** Da el objeto de un nodo, una sola vez en la partida. false si ya lo dio o si no cabe (entonces espera en el nodo). */
	public static function giveFromNode(world:String, node:String, id:String):Bool
	{
		if (nodeGave(world, node) || !hasRoom()) return false;
		Reflect.setField(FlxG.save.data, 'itemsGiven', given().concat(['$world::$node']));
		return give(id);
	}

	/**
	 * Con la bolsa llena (21/12/2026): tira el objeto del hueco `drop` y da en su sitio el de un nodo, una sola vez, como giveFromNode.
	 * false (y no tira nada) si el nodo ya lo dio o el hueco no existe.
	 */
	public static function swapFromNode(world:String, node:String, drop:Int, id:String):Bool
	{
		if (nodeGave(world, node) || info(id) == null || drop < 0 || drop >= bag().length) return false;
		remove(drop);
		return giveFromNode(world, node, id);
	}

	/** Cuantos huecos libres quedan en la bolsa (las cartas y lo que se lleva puesto no cuentan: no son de la bolsa). */
	public static inline function freeSlots():Int
		return SIZE - bag().length;

	// ------------------------------------------------------------------ key items
	/**
	 * Los KEY ITEMS (23/12/2026, peticion del usuario): no ocupan sitio de la bolsa, no se ponen en uso, no se tiran ni se venden. Se
	 * ven en su pagina del inventario y los da un nodo con `keyItem` al tener todas sus estrellas, una vez por partida
	 * (`keyItems` de la partida). Su dibujo, como los demas: un fotograma de images/items/items con su id (art/items/<id>.png).
	 * El quinto, el Spell Bookmark, no lo da ningun nodo: lo vende Gaster (data/gaster_shop/items.json) y **no cuenta** para el secreto de los cuatro.
	 * Los tres ultimos son de la historia de Raymond (24/12/2026, docs/PLAN_RAYMOND.md): la nota con su codigo (Hellbent), el objeto glitcheado de
	 * Gaster y el TASK KILLER, que ocupa el sitio del glitcheado al conseguirlo (backend/TaskKiller).
	 */
	public static inline final NOTE_OF_CODE:String = 'shutdown_note';
	public static inline final GLITCHED:String = 'glitched_item';
	public static inline final TASK_KILLER:String = 'task_killer';
	/** Los cuatro del secreto: sin ellos, el codigo no puede con Raymond. */
	public static final SECRET_KEYS:Array<String> = ['heart_locket', 'garfields_plush', 'yin_yang_orb', 'love_letter'];
	public static inline final BOOKMARK:String = 'spell_bookmark'; // en el game over del danmaku, reintentar desde la jefa (DanmakuState)
	static final KEY_IDS:Array<String> = [
		'heart_locket',
		'garfields_plush',
		'yin_yang_orb',
		'love_letter',
		BOOKMARK,
		NOTE_OF_CODE,
		GLITCHED,
		TASK_KILLER
	];

	/** Los objetos clave, en su orden, con sus textos de data/descriptions.json. */
	public static var KEY_ITEMS(get, never):Array<{id:String, name:String, text:String}>;
	static var keyItems:Array<{id:String, name:String, text:String}> = null;

	static function get_KEY_ITEMS():Array<{id:String, name:String, text:String}>
		return keyItems ??= [for (id in KEY_IDS) {id: id, name: Descriptions.name('keys', id), text: Descriptions.text('keys', id)}];

	public static function keyInfo(id:String)
		return Lambda.find(KEY_ITEMS, item -> item.id == id);

	/** Los key items que se tienen. */
	public static function keys():Array<String>
	{
		var saved:Dynamic = Reflect.field(FlxG.save.data, 'keyItems');
		return saved != null && Std.isOfType(saved, Array) ? (saved : Array<String>) : [];
	}

	public static inline function hasKey(id:String):Bool
		return keys().contains(id);

	/** Da un key item. false si no existe o ya se tenia. */
	public static function giveKey(id:String):Bool
	{
		if (keyInfo(id) == null || hasKey(id)) return false;
		Reflect.setField(FlxG.save.data, 'keyItems', keys().concat([id]));
		FlxG.save.flush();
		return true;
	}

	// ------------------------------------------------------------------ en la cancion
	/** Los que valen en la cancion que se esta jugando: se apuntan al empezarla. */
	public static var active:Array<String> = [];
	/** Cuantos 1-Up han salvado ya en esta cancion. */
	public static var livesUsed:Int = 0;
	/** La EXP fija de esta cancion que dan los objetos (la apunta PlayState): las notas del P-Switch, los SICK! del final y el mejor combo. */
	public static var switchXP:Int = 0;
	public static var lateSicks:Int = 0;
	public static var bestCombo:Int = 0;
	/** Old Twitter: las notas acertadas de esta cancion. */
	public static var tweetNotes:Int = 0;
	/** La vida al acabar la cancion (la apunta PlayState al ganar): las palomitas dan mas EXP con el 90 % o mas. */
	public static var endHealth:Float = 0;
	/** Los Yoshi Egg que se acaban de abrir al ganar: el mapa lo dice al volver. */
	public static var hatched:Int = 0;

	/** PlayState, al empezar (tambien al reintentar): los que estan en uso, solo si la cancion se ha abierto desde el mapa. */
	public static function startSong(fromMap:Bool)
	{
		active = fromMap && !Curses.on('beggar') ? inUse() : []; // maldicion del mendigo: ni se usan ni se gastan
		livesUsed = 0;
		switchXP = lateSicks = bestCombo = tweetNotes = 0;
		endHealth = 0;
		#if debug
		// -item <objeto,objeto>: como si estuvieran en uso en esta cancion (para probarlos con -song; no toca la partida)
		var at:Int = Sys.args().indexOf('-item');
		if (at > -1 && at + 1 < Sys.args().length) active = Sys.args()[at + 1].split(',');
		#end
	}

	/** Cuantos iguales hay en uso en esta cancion. */
	public static function count(id:String):Int
		return Lambda.count(active, item -> item == id);

	/** Cuanto cura cada nota con los objetos en uso (1: lo normal). Se multiplica: dos tes verdes, 1,1 x 1,1. */
	public static function healMultiplier():Float
		return (1 + OIL_GAIN * count(OIL)) * Math.pow(1 + GREEN_TEA_GAIN, count(GREEN_TEA)) * Math.pow(1 + HOT_TEA_GAIN, count(HOT_TEA));

	/** Lo que dobla la calavera (1 sin ella; 2 con una). Va dentro de `damageMultiplier`; esta es para quitarla donde no toca. */
	public static inline function skullDamage():Float
		return Math.pow(SKULL_DAMAGE, count(SKULL));

	/** Las canciones sin barra de vida cuentan golpes (corazones, anillos): con la calavera, cada uno cuesta el doble (el, 26/12/2026). */
	public static inline function skullHits(count:Int):Int
		return Std.int(count * skullDamage());

	/** Cuanto quitan los fallos con los objetos en uso (1: lo normal). */
	public static function damageMultiplier():Float
		return Math.pow(1 - PLASTER_CUT, count(PLASTER)) * Math.pow(1 - IRON_PLATE_CUT, count(IRON_PLATE)) * Math.pow(SKULL_DAMAGE, count(SKULL));

	/** Los fallos que borran las gomas en uso en esta cancion. */
	public static inline function erasable():Int
		return ERASER_MISSES * count(ERASER);

	/**
	 * La EXP de una cancion del mapa ganada con los objetos en uso: las monedas suman, la calavera la dobla y la de dos caras la dobla
	 * o la deja en nada (cada una tira por su lado). `coinFlips` apunta lo que salio en cada tirada (true: doble), para el sonido.
	 * La EXP fija de los objetos (bonusXP) va aparte y no la tocan.
	 */
	public static var coinFlips:Array<Bool> = [];

	public static function expMultiplier():Float
	{
		var mult:Float = Math.pow(1 + LUCKY_PENNY_EXP, count(LUCKY_PENNY)) * Math.pow(1 + GOLD_COIN_EXP, count(GOLD_COIN)) * Math.pow(SKULL_EXP, count(SKULL));
		if (endHealth >= POPCORN_HEALTH) mult *= Math.pow(POPCORN_EXP, count(POPCORN));
		coinFlips = [for (i in 0...count(TWO_FACED_COIN)) FlxG.random.bool(50)];
		for (heads in coinFlips) mult *= heads ? 2 : 0;
		return mult;
	}

	/** La EXP fija que dan los objetos en la cancion ganada: P-Switch, Gray P-Switch, las bayas rosa y verde y Old Twitter. */
	public static function bonusXP():Int
		return switchXP + GRAY_EXP * count(GRAY_P_SWITCH) * lateSicks + count(PINK_BERRY) * Std.int(bestCombo / PINK_BERRY_COMBO)
			+ GREEN_BERRY_EXP * count(GREEN_BERRY) + TWEET_EXP * count(OLD_TWITTER) * Std.int(tweetNotes / TWEET_NOTES);

	/** Se gasta un 1-Up de los que quedan (solo en esta cancion: de la partida sale al ganar). false si no queda ninguno. */
	public static function spendLife():Bool
	{
		if (livesUsed >= count(ONE_UP)) return false;
		livesUsed++;
		return true;
	}

	/**
	 * Se ha ganado una cancion del mapa: se gastan los que estaban en uso, menos los 1-Up que no han hecho falta, que siguen
	 * en uso para la siguiente, y los Yoshi Egg, que cuentan la victoria y a la tercera se abren: en su hueco queda un 1-Up.
	 * Con la R Key en uso (29/12/2026) los gastados se quedan en la bolsa, sin poner en uso; ella (o ellas) se gasta siempre. Lo que da el nodo va aparte
	 * (`giveFromNode`): no se vuelve a dar.
	 */
	public static function songWon()
	{
		if (Curses.on('beggar')) return;
		var lives:Int = livesUsed;
		var back:Bool = count(R_KEY) > 0;
		var out:Array<BagItem> = [];
		for (item in bag())
		{
			if (!item.on) out.push(item);
			else if (item.id == ONE_UP)
			{
				if (lives-- <= 0) out.push(item);
				else if (back) out.push({id: ONE_UP, on: false});
			}
			else if (item.id == YOSHI_EGG)
			{
				var wins:Int = eggWins(item) + 1;
				if (wins < EGG_WINS) out.push({id: YOSHI_EGG, on: true, wins: wins});
				else
				{
					out.push({id: ONE_UP, on: false});
					hatched++;
				}
			}
			else if (back && item.id != R_KEY) out.push({id: item.id, on: false});
		}
		save(out);
		active = [];
		livesUsed = 0;
	}
}
