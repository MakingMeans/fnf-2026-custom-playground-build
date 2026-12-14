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
 * mapa se equipa una (dos con la mejora de Gaster) y su efecto vale en las canciones que se juegan desde el mapa; a media
 * cancion no se puede cambiar. Lo que hace cada una esta repartido por donde actua: buscar `Cards.on(`.
 * Ver docs/specs/cards.md.
 */
class Cards
{
	public static final ALL:Array<CardInfo> = [
		{id: 'yellow', name: 'YELLOW CARD', text: 'A familiar whisper tells you when\na song is hiding a secret.', color: 0xFFFFE14A},
		{id: 'green', name: 'GREEN CARD', text: 'Health gain +5%.', color: 0xFF6CF060},
		{id: 'red', name: 'RED CARD', text: 'Health loss -5%.', color: 0xFFFF7878},
		{id: 'blue', name: 'BLUE CARD', text: 'Poison cannot hurt you, and neither\ncan the enemy by singing.', color: 0xFF78B0FF},
		{id: 'orange', name: 'ORANGE CARD', text: 'You get 20% more EXP after a song.', color: 0xFFFFA84A},
		{id: 'purple', name: 'PURPLE CARD', text: 'The arrows stay still, no matter\nwhat the song does to them.', color: 0xFFC78CFF},
		{id: 'brown', name: 'BROWN CARD', text: 'Survive the first attack of a song\nthat would kill you in one hit.', color: 0xFFD8A878},
		{id: 'black', name: 'BLACK CARD', text: 'You can hit the glitched black\narrows.', color: 0xFFB0B0C8}
	];

	/** Lo que vende Gaster para llevar dos cartas (data/gaster_shop/items.json). */
	public static inline final SLOT_ITEM:String = 'card_slot';

	public static inline final HEALTH_GAIN:Float = 1.05;
	public static inline final HEALTH_LOSS:Float = 0.95;
	public static inline final EXP_GAIN:Float = 1.2;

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

	/** Cuantas se pueden equipar a la vez. */
	public static function slots():Int
		return hasItem(SLOT_ITEM) ? 2 : 1;

	public static function equipped():Array<String>
		return [for (id in list('cardsEquipped')) if (has(id)) id].slice(0, slots());

	/**
	 * Equipa una carta que se tiene, o la quita si ya lo estaba. Sin sitio, sale la que llevaba mas tiempo puesta: devuelve
	 * esa (null si no ha tenido que salir ninguna).
	 */
	public static function toggle(id:String):String
	{
		if (!has(id)) return null;
		var now:Array<String> = equipped();
		var out:String = null;
		if (!now.remove(id))
		{
			if (now.length >= slots()) out = now.shift();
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

	public static inline function on(id:String):Bool
		return active.contains(id);

	/** PlayState, al empezar: las equipadas, solo si la cancion se ha abierto desde el mapa. */
	public static function startSong(fromMap:Bool)
	{
		active = fromMap ? equipped() : [];
		#if debug
		// -card <carta,carta>: como si se llevaran en esta cancion (para probarlas con -song; no toca la partida)
		var at:Int = Sys.args().indexOf('-card');
		if (at > -1 && at + 1 < Sys.args().length) active = Sys.args()[at + 1].split(',');
		#end
		// en Freeplay no hay cartas equipadas: ahi las flechas negras se pueden pulsar si se tiene la carta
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
