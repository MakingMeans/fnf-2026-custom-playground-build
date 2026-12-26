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
 * paga un rezo en la tienda de quien la sabe quitar (PRAY; el reparto, en Shops.OWNERS) o se ganan tres canciones con ella encima (WINS). Valen en las canciones que se juegan desde el mapa: ni en Freeplay, ni en los danmakus, ni en las canciones de
 * la historia de Raymond. Lo que hace cada una:
 *  - `blind`: sin HUD (`hudHidden`).  `robbed`: la carta mas usada, bajo llave (`lockedCard`).  `beggar`: los objetos no se usan ni hacen nada.
 *  - `hasty`: las notas bajan mas rapido (PlayState).  `deaf`: sin voces (PlayState) o, donde van dentro de la musica, la musica apagada (CurseEffects).
 *  - `sick` (veneno), `injured` (el tajo), `indebted` (EXP por fallo) y `wicked` (las flechas cambian de lado): objects/CurseEffects.
 */
class Curses
{
	public static final ALL:Array<CurseInfo> = [
		{id: 'blind', name: 'Curse of the Blind', text: 'No HUD. Only the arrows.'},
		{id: 'robbed', name: 'Curse of the Robbed', text: 'Your most used card is locked.'},
		{id: 'sick', name: 'Curse of the Sick', text: 'Poison, all song long.'},
		{id: 'hasty', name: 'Curse of the Hasty', text: 'The notes come 15% faster.'},
		{id: 'beggar', name: 'Curse of the Beggar', text: 'Your items are sewn shut.'},
		{id: 'injured', name: 'Curse of the Injured', text: 'She cuts you once per song.'},
		{id: 'indebted', name: 'Curse of the Indebted', text: 'Every miss costs you 5 EXP.'},
		{id: 'wicked', name: 'Curse of the Wicked', text: 'Halfway, the arrows flip.'},
		{id: 'deaf', name: 'Curse of the Deaf', text: 'No voices, or music behind a wall.'}
	];

	/** Lo que cuesta quitarse una. */
	public static inline final PRAYER:Int = 400;
	/** Las canciones que hay que ganar con ella encima para que se vaya sola. Valen repetidas (el usuario, 25/12/2026). */
	public static inline final WINS:Int = 3;
	/** `hasty`: cuanto mas rapido.  `sick`: barra por segundo y donde se para.  `indebted`: EXP por fallo. */
	public static inline final HASTE:Float = 1.15;
	public static inline final POISON:Float = 0.008;
	public static inline final POISON_FLOOR:Float = 0.1;
	public static inline final MISS_PRICE:Int = 5;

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
		setWins(id, 0);
		FlxG.save.data.curseLast = id;
		FlxG.save.data.curses = mine().concat([id]);
		FlxG.save.flush();
	}

	/** Las que lleva ganadas con esa encima. */
	public static function wins(id:String):Int
	{
		var count:Null<Int> = FlxG.save.data.curseWins == null ? null : Reflect.field(FlxG.save.data.curseWins, id);
		return count == null ? 0 : count;
	}

	static function setWins(id:String, count:Int)
	{
		if (FlxG.save.data.curseWins == null) FlxG.save.data.curseWins = {};
		Reflect.setField(FlxG.save.data.curseWins, id, count);
	}

	/**
	 * Ganada una cancion del mapa o un duelo: cuenta para cada maldicion que ha valido en ella, y a la tercera esa se va. Devuelve como queda cada una
	 * (con WINS, la que se acaba de ir).
	 */
	public static function songWon():Array<{id:String, wins:Int}>
	{
		// la carta mas usada: cuenta al ganar (ni los reintentos ni lo que rebobina la jeringa suman otra vez)
		if (Cards.equipped().length > 0 && Cards.on(Cards.equipped()[0])) countCard(Cards.equipped()[0]);
		var news:Array<{id:String, wins:Int}> = [];
		for (id in active)
		{
			if (!has(id)) continue;
			var count:Int = wins(id) + 1;
			setWins(id, count);
			if (count >= WINS) lift(id);
			news.push({id: id, wins: count});
		}
		if (news.length > 0) FlxG.save.flush();
		return news;
	}

	/** Rezada o ganada: fuera. */
	public static function lift(id:String)
	{
		setWins(id, 0);
		FlxG.save.data.curses = mine().filter(curse -> curse != id);
		if (id == 'robbed') FlxG.save.data.cursedCard = null;
		FlxG.save.flush();
	}

	/** La carta que tiene Raymond bajo llave, o null. */
	public static var lockedCard(get, never):String;

	static function get_lockedCard():String
		return has('robbed') ? FlxG.save.data.cursedCard : null;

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
		// -cursed-wins <n>: esas, con n canciones ya ganadas
		var won:Int = args.indexOf('-cursed-wins');
		if (won > -1 && won + 1 < args.length) for (id in mine()) setWins(id, Std.parseInt(args[won + 1]));
	}

	// ------------------------------------------------------------------ cual toca
	/** Si alguna vez ha caido una: desde entonces se puede rezar (el usuario, 24/12/2026). */
	public static inline function everCursed():Bool
		return FlxG.save.data.curses != null;

	/**
	 * La que toca. La primera es siempre la del ciego, que es la que quita Gaster. Despues, una al azar de las que no se llevan y ya se pueden quitar: solo las de
	 * los duenos con la tienda abierta (Shops.healers), para que nadie se quede atrapado. null si no queda ninguna. La de la carta se guarda para el septimo
	 * encuentro (RaymondCastles); despues, tambien puede caer. La ultima que cayo no repite si puede caer otra.
	 */
	public static function next(withCard:Bool):String
	{
		#if debug
		// -cast <maldicion>: la que cae en la charla (con -raymond castle)
		var at:Int = Sys.args().indexOf('-cast');
		if (at > -1 && at + 1 < Sys.args().length) return Sys.args()[at + 1];
		#end
		if (!everCursed()) return ALL[0].id;
		var left:Array<String> = [for (curse in ALL) if (!has(curse.id) && canLift(curse.id) && (curse.id != 'robbed' || (withCard && favorite() != null))) curse.id];
		// no la misma dos veces seguidas (el, 26/12/2026), si hay otra que pueda caer
		var other:Array<String> = left.filter(id -> id != FlxG.save.data.curseLast);
		if (other.length > 0) left = other;
		return left.length < 1 ? null : FlxG.random.getObject(left);
	}

	/** Si el que quita esa maldicion ya tiene la tienda abierta. */
	public static function canLift(id:String):Bool
	{
		#if debug if (Sys.args().contains('-raymond')) return true; #end // las escenas de prueba, con la partida que sea
		return Shops.healers().contains(Shops.healer(id).id);
	}

	/** Si hay alguna tienda abierta donde rezar: sin ella, no cae ninguna. La primera la quita Gaster. */
	public static function canPray():Bool
	{
		#if debug if (Sys.args().contains('-raymond')) return true; #end
		return everCursed() ? Shops.healers().length > 0 : canLift(ALL[0].id);
	}

	// ------------------------------------------------------------------ en la cancion
	/** Las que valen en la cancion que se esta jugando. */
	public static var active:Array<String> = [];

	public static inline function on(id:String):Bool
		return active.contains(id);

	/** PlayState, al empezar (antes que las cartas y los objetos): solo desde el mapa y fuera de la historia de Raymond. */
	public static function startSong(fromMap:Bool)
	{
		active = fromMap && !Raymond.playing && RaymondFinale.playing == null ? mine() : [];
		#if debug
		// -curse <maldicion,maldicion>: como si se llevaran en esta cancion (para probarlas con -song; no toca la partida)
		var at:Int = Sys.args().indexOf('-curse');
		if (at > -1 && at + 1 < Sys.args().length) active = Sys.args()[at + 1].split(',');
		#end
	}

	/** Si el HUD no se ve: la opcion «Hide HUD» o la maldicion del ciego. Lo miran PlayState y los HUD propios de cada cancion. */
	public static inline function hudHidden():Bool
		return ClientPrefs.data.hideHud || active.contains('blind');
}
