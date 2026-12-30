package backend;

/** Una carta del inventario: la da el interruptor de su color. */
typedef CardInfo =
{
	var id:String;       // el color del interruptor (la animacion de su nodo en overworld/nodes/smw_switch)
	var name:String;
	var text:String;     // lo que hace, en ingles (lo lee el jugador)
	var color:FlxColor;  // para su nombre en los textos
}

/**
 * Las cartas de los interruptores (14/12/2026, peticion del usuario): pulsar el de cada color da su carta para siempre. En el
 * mapa se equipa una, siempre una (el segundo hueco que vendia Gaster se quito el 24/12/2026, decision del usuario), en un hueco que hay que
 * comprar en cualquiera de sus tiendas (POCKET, tambien del 24/12), y su efecto
 * vale en las canciones que se juegan desde el mapa; a media cancion no se puede cambiar. En Freeplay se llevan otras, aparte y sin limite (`freeplayCards`, tecla C). Lo que hace cada una esta repartido por donde actua: buscar `Cards.on(`.
 * Desde el 20/12/2026 (diseno del usuario) cada una anula un tipo de mecanica y cobra algo a cambio: lo bueno se mira con `on`; lo que cobra, con `pays`. Ver docs/specs/cards.md.
 */
class Cards
{
	static final TABLE:Array<{id:String, color:FlxColor}> = [
		{id: 'yellow', color: 0xFFFFE14A},
		{id: 'green', color: 0xFF6CF060},
		{id: 'red', color: 0xFFFF7878},
		{id: 'blue', color: 0xFF78B0FF},
		{id: 'orange', color: 0xFFFFA84A},
		{id: 'purple', color: 0xFFC78CFF},
		{id: 'brown', color: 0xFFD8A878},
		{id: 'black', color: 0xFFB0B0C8}
	];

	/** Todas, en su orden. El nombre y lo que hacen, en data/descriptions.json (Descriptions). */
	public static var ALL(get, never):Array<CardInfo>;
	static var all:Array<CardInfo> = null;

	static function get_ALL():Array<CardInfo>
		return all ??= [for (card in TABLE) {id: card.id, name: Descriptions.name('cards', card.id), text: Descriptions.text('cards', card.id), color: card.color}];

	/** Lo que vendia Gaster para llevar dos cartas, y lo que costaba: solo para devolverlo (`refundSlot`). */
	static inline final OLD_SLOT:String = 'card_slot';
	static inline final OLD_SLOT_PRICE:Int = 3000;

	/** El hueco para llevar una carta: empieza cerrado y se compra una vez. Otro id que OLD_SLOT, que se devuelve al abrir el juego. */
	public static inline final POCKET:String = 'card_pocket';

	/** Verde: lo que cura cada nota. Amarilla: en las vidas que se cuentan, cada golpe no cuesta nada o cuesta el doble. */
	public static inline final GREEN_HEAL:Float = 0.5;
	public static inline final YELLOW_FREE:Float = 50;
	public static inline final YELLOW_DOUBLE:Float = 5;

	public static function info(id:String):CardInfo
		return Lambda.find(ALL, card -> card.id == id);

	// ------------------------------------------------------------------ inventario
	/** Las que se tienen, en el orden de ALL. */
	public static function owned():Array<String>
	{
		var saved:Array<String> = list('cards');
		return [for (card in ALL) if (saved.contains(card.id)) card.id];
	}

	public static function has(id:String):Bool
		return list('cards').contains(id);

	/** Da una carta para siempre. false si ya se tenia (o no existe). */
	public static function give(id:String):Bool
	{
		if (info(id) == null || has(id)) return false;
		Reflect.setField(FlxG.save.data, 'cards', list('cards').concat([id]));
		FlxG.save.flush();
		return true;
	}

	/** Si ya se ha comprado el hueco. */
	public static inline function slotOpen():Bool
		return hasItem(POCKET);

	/** La que se lleva puesta: una como mucho (lista, para quien la recorre). Sin el hueco, o si Raymond la tiene bajo llave (Curses), ninguna. */
	public static function equipped():Array<String>
	{
		if (!slotOpen()) return [];
		var locked:String = Curses.lockedCard;
		return [for (id in list('cardsEquipped')) if (has(id) && id != locked) id].slice(0, 1);
	}

	/**
	 * Al abrir el juego: a quien compro el segundo hueco se le devuelve lo que costo y se queda con la primera carta que llevaba. Quien ya llevaba
	 * una carta de antes de que el hueco se comprara (24/12/2026) lo tiene abierto.
	 */
	public static function refundSlot()
	{
		if (!slotOpen() && list('cardsEquipped').length > 0) giveItem(POCKET);
		if (!hasItem(OLD_SLOT)) return;
		Reflect.deleteField(Reflect.field(FlxG.save.data, 'gasterItems'), OLD_SLOT);
		Reflect.setField(FlxG.save.data, 'cardsEquipped', equipped());
		OverworldData.addXP(OLD_SLOT_PRICE); // guarda la partida
	}

	/**
	 * Equipa una carta que se tiene, o la quita si ya lo estaba. Si habia otra puesta, sale: devuelve esa (null si no habia).
	 */
	public static function toggle(id:String):String
	{
		if (!has(id) || !slotOpen() || id == Curses.lockedCard) return null;
		var now:Array<String> = equipped();
		var out:String = null;
		if (!now.remove(id))
		{
			out = now.shift();
			now.push(id);
		}
		Reflect.setField(FlxG.save.data, 'cardsEquipped', now);
		FlxG.save.flush();
		return out;
	}

	/** Copia de una lista de la partida (vacia si no esta o si hay otra cosa guardada ahi). */
	static function list(field:String):Array<String>
	{
		var saved:Dynamic = Reflect.field(FlxG.save.data, field);
		if (saved == null || !Std.isOfType(saved, Array)) return [];
		return (saved : Array<String>).copy();
	}

	// ------------------------------------------------------------------ mejoras de Gaster
	public static function hasItem(id:String):Bool
	{
		var items:Dynamic = Reflect.field(FlxG.save.data, 'gasterItems');
		return items != null && Reflect.field(items, id) == true;
	}

	public static function giveItem(id:String)
	{
		var data:Dynamic = FlxG.save.data;
		if (Reflect.field(data, 'gasterItems') == null) Reflect.setField(data, 'gasterItems', {});
		Reflect.setField(Reflect.field(data, 'gasterItems'), id, true);
		FlxG.save.flush();
	}

	// ------------------------------------------------------------------ en la cancion
	/** Las que valen en la cancion que se esta jugando: se apuntan al empezarla. */
	public static var active:Array<String> = [];

	static var blackNotes:Bool = false;

	/** Lo bueno de esa carta vale en esta cancion: porque se lleva, o porque lo presta un objeto (`lent`). Lo que cobra a cambio se mira con `pays`. */
	public static inline function on(id:String):Bool
		return active.contains(id) || lent.contains(id);

	/** Los colores cuyo efecto bueno presta un objeto en uso, siempre sin pega (el usuario, 29/12/2026; el reparto, en Items.LENDS). */
	public static var lent:Array<String> = [];

	/** Esa carta se lleva de verdad y cobra lo suyo: ni la Bible ni el NO NERF de Freeplay la libran. */
	public static function pays(id:String):Bool
		return active.contains(id) && !free.contains(id) && Items.count(Items.BIBLE) < 1;

	/** Si la cancion se ha elegido en Freeplay (lo pone FreeplayState): ni Codes, ni los duelos, ni las de Raymond llevan carta. */
	public static var fromFreeplay:Bool = false;

	/**
	 * Las que se llevan en Freeplay, en su orden: todas las que se quiera (el usuario, 29/12/2026; hasta entonces, una). Van aparte de la del mapa: no hace
	 * falta el hueco, y poner o quitar una no toca la otra.
	 */
	public static function freeplayCards():Array<String>
	{
		moveFreeplay();
		var on:Array<String> = list('freeplayCards');
		return [for (card in ALL) if (on.contains(card.id) && canFreeplay(card.id)) card.id];
	}

	/** Una partida de antes del 30/12/2026 guardaba una sola carta y si iba o no sin pegas. */
	static function moveFreeplay()
	{
		var data:Dynamic = FlxG.save.data;
		if (Reflect.field(data, 'freeplayCards') != null) return;
		var old:String = Reflect.field(data, 'freeplayCard');
		Reflect.setField(data, 'freeplayCards', old != null ? [old] : []);
		Reflect.setField(data, 'freeplayCardsFree', Reflect.field(data, 'freeplayCardFree') == true ? [for (card in TABLE) card.id] : []);
		Reflect.deleteField(data, 'freeplayCard');
		Reflect.deleteField(data, 'freeplayCardFree');
	}

	/** Las que se pueden llevar en Freeplay: las que se tienen, menos la negra, que alli vale sin equiparla. */
	public static inline function canFreeplay(id:String):Bool
		return id != 'black' && has(id);

	/** La pone, o la quita si ya lo estaba. false si no se puede. */
	public static function toggleFreeplay(id:String):Bool
	{
		if (!canFreeplay(id)) return false;
		moveFreeplay();
		flip('freeplayCards', id);
		return true;
	}

	/** En Freeplay, si esa carta va sin sus pegas (NO NERF) o entera (FULL), carta por carta (el usuario, 29/12/2026). Se recuerda; de serie, FULL. */
	public static function freeplayFree(id:String):Bool
	{
		moveFreeplay();
		return list('freeplayCardsFree').contains(id);
	}

	public static function toggleFreeplayFree(id:String)
	{
		moveFreeplay();
		flip('freeplayCardsFree', id);
	}

	/** Mete o saca `id` de una lista de la partida. */
	static function flip(field:String, id:String)
	{
		var now:Array<String> = list(field);
		if (!now.remove(id)) now.push(id);
		Reflect.setField(FlxG.save.data, field, now);
		FlxG.save.flush();
	}

	/** Las cartas de esta cancion que no cobran nada (NO NERF). Solo en Freeplay: en el mapa, siempre con sus pegas, salvo con la Bible. */
	public static var free:Array<String> = [];

	/** PlayState, al empezar: las equipadas si la cancion se ha abierto desde el mapa, o las de Freeplay. */
	public static function startSong(fromMap:Bool)
	{
		var loose:Bool = fromFreeplay && !fromMap;
		active = fromMap ? equipped() : loose ? freeplayCards() : [];
		free = loose ? active.filter(freeplayFree) : [];
		lent = []; // las pone Items.startSong, que va detras
		#if debug
		// -card <carta,carta>: como si se llevaran en esta cancion (para probarlas con -song; no toca la partida)
		var at:Int = Sys.args().indexOf('-card');
		if (at > -1 && at + 1 < Sys.args().length) active = Sys.args()[at + 1].split(',');
		if (at > -1 && Sys.args().contains('-card-free')) free = active.copy(); // como en Freeplay sin pegas
		#end
		// en Freeplay las flechas negras se pueden pulsar con solo tener la carta
		blackNotes = on('black') || (!fromMap && has('black'));
	}

	/** Si se pueden pulsar las flechas negras en esta cancion. */
	public static function canHitBlackNotes():Bool
		return blackNotes;

	static final STRUM_MOVES:Array<String> = ['x', 'y', 'angle', 'direction', 'scale.x', 'scale.y', 'downScroll'];

	/**
	 * Carta morada: un script va a mover una flecha de arriba (o su `scale`) con un tween. Se le da otro objeto para que el
	 * tween corra igual (el script espera a que acabe) sin mover la flecha; lo demas que cambie el tween (alpha...) se queda.
	 */
	public static function tweenTarget(target:Dynamic, values:Dynamic):Dynamic
	{
		if (!on('purple') || PlayState.instance == null || target == null || values == null) return target;
		var arrow:Bool = false;
		for (strum in PlayState.instance.strumLineNotes.members)
			if (strum != null && (strum == target || strum.scale == target)) arrow = true;
		if (!arrow) return target;

		var moves:Array<String> = [for (field in Reflect.fields(values)) if (STRUM_MOVES.contains(field)) field];
		if (moves.length < 1) return target;
		if (moves.length < Reflect.fields(values).length)
		{
			for (field in moves) Reflect.deleteField(values, field);
			return target;
		}
		var stand:Dynamic = {};
		for (field in moves)
		{
			if (field.indexOf('.') > -1) Reflect.deleteField(values, field);
			else Reflect.setField(stand, field, 0.0);
		}
		return stand;
	}
}
