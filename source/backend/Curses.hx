package backend;

/** Una maldicion de Raymond: el nombre y lo que hace, como los lee el jugador. */
typedef CurseInfo =
{
	var id:String;
	var name:String;
	var text:String;
}

/**
 * Las maldiciones de Raymond (24/12/2026, pedidas por el usuario; docs/specs/curses.md). Desde el cuarto encuentro, cada charla deja una y se acumulan hasta que se
 * paga un rezo en la tienda de quien la sabe quitar (PRAY; el reparto, en Shops.OWNERS) o se ofrece un objeto corriente en el inventario, que falla a veces
 * (`offer`; el usuario, 26/12/2026: antes se iban solas al ganar tres canciones). Valen en las canciones que se juegan desde el mapa: ni en Freeplay, ni en los danmakus, ni en las canciones de
 * la historia de Raymond. Lo que hace cada una:
 *  - `blind`: sin HUD (`hudHidden`).  `robbed`: la carta mas usada, bajo llave (`lockedCard`).  `beggar`: los objetos no se usan ni hacen nada.
 *  - `hasty`: las notas bajan mas rapido (PlayState).  `deaf`: sin voces (PlayState) o, donde van dentro de la musica, la musica apagada (CurseEffects).
 *  - `sick` (veneno), `injured` (el tajo), `indebted` (EXP por fallo) y `wicked` (las flechas cambian de lado): objects/CurseEffects.
 */
class Curses
{
	static final IDS:Array<String> = ['blind', 'robbed', 'sick', 'hasty', 'beggar', 'injured', 'indebted', 'wicked', 'deaf'];

	/** Todas, en su orden. El nombre y lo que hacen, en data/descriptions.json (Descriptions). */
	public static var ALL(get, never):Array<CurseInfo>;
	static var all:Array<CurseInfo> = null;

	static function get_ALL():Array<CurseInfo>
		return all ??= [for (id in IDS) {id: id, name: Descriptions.name('curses', id), text: Descriptions.text('curses', id)}];

	/** Lo que cuesta quitarse una. */
	public static inline final PRAYER:Int = 400;
	/**
	 * Las ofrendas que salen bien, en %, segun el rango del objeto (comun, raro, epico y legendario; el usuario, 30/12/2026): lo legendario, siempre. Si falla,
	 * el objeto se pierde y la maldicion se queda. Hasta entonces, un 20 % de fallo en todos y ninguno en los unicos.
	 */
	public static final OFFER_WORKS:Array<Int> = [50, 70, 85, 100];
	/** `hasty`: cuanto mas rapido.  `sick`: barra por segundo y donde se para.  `indebted`: EXP por fallo. */
	public static inline final HASTE:Float = 1.15;
	public static inline final POISON:Float = 0.008;
	public static inline final POISON_FLOOR:Float = 0.1;
	public static inline final MISS_PRICE:Int = 10;

	public static function info(id:String):CurseInfo
		return Lambda.find(ALL, curse -> curse.id == id);

	// ------------------------------------------------------------------ la partida
	/** Las que se llevan encima, en el orden de ALL. */
	public static function mine():Array<String>
	{
		var saved:Dynamic = FlxG.save.data == null ? null : FlxG.save.data.curses;
		if (saved == null || !Std.isOfType(saved, Array)) return [];
		return [for (curse in ALL) if ((saved : Array<String>).contains(curse.id)) curse.id];
	}

	public static inline function has(id:String):Bool
		return mine().contains(id);

	/** Le cae una. La de `robbed` se lleva la carta mas usada (si no hay ninguna, no cae). */
	public static function give(id:String)
	{
		if (info(id) == null || has(id)) return;
		if (id == 'robbed')
		{
			var card:String = favorite();
			if (card == null) return;
			FlxG.save.data.cursedCard = card;
		}
		FlxG.save.data.curseLast = id;
		FlxG.save.data.curses = mine().concat([id]);
		FlxG.save.flush();
	}

	/** Ganada una cancion del mapa o un duelo: la carta mas usada cuenta al ganar (ni los reintentos ni lo que rebobina la jeringa suman otra vez). */
	public static function songWon()
	{
		if (Cards.equipped().length > 0 && Cards.active.contains(Cards.equipped()[0])) countCard(Cards.equipped()[0]);
	}

	/** Los huecos de la bolsa que se pueden ofrecer: todos, tambien los objetos unicos (el usuario, 28/12/2026). */
	public static function offerings():Array<Int>
		return [for (i in 0...Items.bag().length) i];

	/** Lo que falla la ofrenda de ese objeto, en %. */
	public static inline function failOf(item:String):Int
		return 100 - OFFER_WORKS[Items.info(item).rank];

	/** Ofrece el objeto de ese hueco por esa maldicion: el objeto se pierde siempre. Devuelve si se ha ido la maldicion. */
	public static function offer(id:String, slot:Int):Bool
	{
		if (!has(id) || !offerings().contains(slot)) return false;
		var fail:Int = failOf(Items.bag()[slot].id);
		Items.remove(slot);
		var works:Bool = FlxG.random.int(1, 100) > fail;
		#if debug
		// -offer yes|no: como sale (para las capturas)
		var at:Int = Sys.args().indexOf('-offer');
		if (at > -1 && fail > 0) works = Sys.args()[at + 1] != 'no';
		#end
		if (works) lift(id);
		return works;
	}

	/** Rezada u ofrecida: fuera. */
	public static function lift(id:String)
	{
		FlxG.save.data.curses = mine().filter(curse -> curse != id);
		if (id == 'robbed') FlxG.save.data.cursedCard = null;
		FlxG.save.flush();
	}

	/** La carta que se quedo Raymond, o null. */
	public static var stolenCard(get, never):String;

	static function get_stolenCard():String
		return has('robbed') ? FlxG.save.data.cursedCard : null;

	/** La carta que no se puede llevar: la que se quedo Raymond, o ninguna con el Rosary en uso. */
	public static var lockedCard(get, never):String;

	static function get_lockedCard():String
		return quiet() ? null : stolenCard;

	/** Rosary: mientras este en uso, las maldiciones que se llevan encima no hacen nada (el usuario, 29/12/2026). Siguen ahi cuando se gasta. */
	public static inline function quiet():Bool
		return Items.inUse().contains(Items.ROSARY);

	/** Se lleva encima y hace algo: como `has`, pero no con el Rosary en uso. */
	public static inline function works(id:String):Bool
		return has(id) && !quiet();

	/** La carta que mas se ha llevado en las canciones. En una partida de antes de contarlas, la puesta; si no hay, la primera que se tenga. */
	public static function favorite():String
	{
		var uses:Dynamic = FlxG.save.data.cardUses;
		var best:String = null;
		var most:Int = 0;
		if (uses != null)
			for (id in Cards.owned())
			{
				var count:Null<Int> = Reflect.field(uses, id);
				if (count == null || count <= most) continue;
				most = count;
				best = id;
			}
		if (best != null) return best;
		return Cards.equipped().length > 0 ? Cards.equipped()[0] : Cards.owned()[0];
	}

	/** Al ganar una cancion del mapa o un duelo: una vez mas con esa carta. */
	public static function countCard(id:String)
	{
		if (FlxG.save.data.cardUses == null) FlxG.save.data.cardUses = {};
		var count:Null<Int> = Reflect.field(FlxG.save.data.cardUses, id);
		Reflect.setField(FlxG.save.data.cardUses, id, count == null ? 1 : count + 1);
	}

	/** Solo en las pruebas (partida en memoria): `-cursed <maldicion,...>`, las que se llevan; `-no-slot`, sin el hueco de la carta. */
	public static function fromArgs()
	{
		var args:Array<String> = Sys.args();
		if (args.contains('-no-slot') && FlxG.save.data.gasterItems != null) Reflect.deleteField(FlxG.save.data.gasterItems, Cards.POCKET);
		var at:Int = args.indexOf('-cursed');
		if (at < 0 || at + 1 >= args.length) return;
		FlxG.save.data.curses = [];
		for (id in args[at + 1].split(',')) give(id);
	}

	// ------------------------------------------------------------------ cual toca
	/** Si alguna vez ha caido una: desde entonces se puede rezar (el usuario, 24/12/2026). */
	public static inline function everCursed():Bool
		return FlxG.save.data.curses != null;

	/** Raymond ya se quedo alguna vez con una carta: al quitarse la maldicion, `cursedCard` se queda en la partida, en null. */
	public static inline function everRobbed():Bool
		return Reflect.hasField(FlxG.save.data, 'cursedCard');

	/**
	 * La que toca; null solo si ya se llevan todas. Siempre cae una, haya o no una tienda abierta que la quite: las ofrendas quitan cualquiera desde el
	 * inventario (el usuario, 29/12/2026; antes, solo las de los duenos con la tienda abierta). La primera es la del ciego. Despues, una al azar de las que no
	 * se llevan; la ultima que cayo no repite si puede caer otra. La de la carta se guarda para el septimo encuentro (RaymondState.seventh); despues
	 * (`withCard`) tambien puede caer, y va la primera si en el septimo no se llevo ninguna.
	 */
	public static function next(withCard:Bool):String
	{
		#if debug
		// -cast <maldicion>: la que cae en la charla (con -raymond castle)
		var at:Int = Sys.args().indexOf('-cast');
		if (at > -1 && at + 1 < Sys.args().length) return Sys.args()[at + 1];
		#end
		var card:Bool = withCard && favorite() != null;
		if (card && !everRobbed()) return 'robbed';
		if (!everCursed()) return ALL[0].id;
		var left:Array<String> = [for (curse in ALL) if (!has(curse.id) && (curse.id != 'robbed' || card)) curse.id];
		// no la misma dos veces seguidas (el, 26/12/2026), si hay otra que pueda caer
		var other:Array<String> = left.filter(id -> id != FlxG.save.data.curseLast);
		if (other.length > 0) left = other;
		return left.length < 1 ? null : FlxG.random.getObject(left);
	}

	/** Si hay alguna tienda abierta donde rezar (lo mira el jugador de prueba). */
	public static inline function canPray():Bool
		return Shops.healers().length > 0;

	// ------------------------------------------------------------------ en la cancion
	/** Las que valen en la cancion que se esta jugando. */
	public static var active:Array<String> = [];

	public static inline function on(id:String):Bool
		return active.contains(id);

	/** PlayState, al empezar (antes que las cartas y los objetos): solo desde el mapa y fuera de la historia de Raymond. */
	public static function startSong(fromMap:Bool)
	{
		active = fromMap && !Raymond.playing && RaymondFinale.playing == null && !quiet() ? mine() : [];
		#if debug
		// -curse <maldicion,maldicion>: como si se llevaran en esta cancion (para probarlas con -song; no toca la partida)
		var at:Int = Sys.args().indexOf('-curse');
		if (at > -1 && at + 1 < Sys.args().length) active = Sys.args()[at + 1].split(',');
		var item:Int = Sys.args().indexOf('-item'); // y con `-item rosary`, calladas, como en el mapa
		if (item > -1 && item + 1 < Sys.args().length && Sys.args()[item + 1].split(',').contains(Items.ROSARY)) active = [];
		#end
	}

	/** Si el HUD no se ve: la opcion «Hide HUD» o la maldicion del ciego. Lo miran PlayState y los HUD propios de cada cancion. */
	public static inline function hudHidden():Bool
		return ClientPrefs.data.hideHud || active.contains('blind');
}
