package backend;

/**
 * La partida en las pruebas y las capturas (Main.isTestRun): una copia en memoria, para que nada de lo que hagan llegue a la
 * del jugador (ni siquiera al cerrar el juego, que la reescribe solo). En debug, la copia se puede preparar al arrancar:
 * `-keys <id,id>` (key items), `-cards <all|carta,carta>`, `-equip <carta,carta>`, `-slots 2` (el hueco viejo, para probar que se devuelve), `-xp <n>`, `-items <objeto,objeto+>` (con +, en uso),
 * `-stars <clave,clave>` (superado, tal cual se guarda: `world1::w1-2`, `world1::w1-2#star-remix`...), `-gave <cancion,cancion>`
 * (ya dieron su EXP), `-notes <codigo,codigo>` (notas encontradas) y `-record <cancion=puntos:precision:fallos,...>`. `-fresh` borra antes el modo historia, como una partida nueva.
 */
class TestSave
{
	/** Justo despues de abrir FlxG.save: a partir de aqui FlxG.save.data es la copia y guardar no hace nada. */
	@:access(flixel.util.FlxSave)
	@:access(openfl.net.SharedObject)
	public static function isolate()
	{
		if (FlxG.save.data == null) return;
		var copy:Dynamic = haxe.Unserializer.run(haxe.Serializer.run(FlxG.save.data));
		FlxG.save._sharedObject.data = {}; // vacio no se escribe (FlxSharedObject.flush)
		FlxG.save.data = copy;

		#if debug
		if (Sys.args().contains('-fresh')) ProgressSetter.wipeStory(copy);
		var items:String = arg('-items');
		if (items != null) copy.items = [for (id in items.split(',')) {id: id.split('+')[0], on: id.indexOf('+') > -1}];
		if (Sys.args().contains('-sale')) copy.steamSale = true; // con una Steam Sale ya usada
		// -keys heart_locket,love_letter: esos key items (la pagina KEY ITEMS del inventario)
		var keys:String = arg('-keys');
		if (keys != null) copy.keyItems = keys.split(',');
		var stars:String = arg('-stars');
		if (stars != null)
		{
			if (copy.overworldProgress == null) copy.overworldProgress = new Map<String, Bool>();
			for (key in stars.split(',')) (copy.overworldProgress : Map<String, Bool>).set(key, true);
		}
		// -events-seen w8,w5: eventos del mapa ya vistos (para ver lo que dejan)
		var seen:String = arg('-events-seen');
		if (seen != null) copy.mapEvents = seen.split(',');
		// -hints all | stale-popcorn,yellow: pistas de los tenderos ya dadas (sus marcas en el mapa de la M)
		var hints:String = arg('-hints');
		if (hints != null) copy.mapHints = hints == 'all' ? [for (hint in MapHints.list()) hint.id] : hints.split(',');
		var notes:String = arg('-notes');
		if (notes != null) copy.codeNotes = notes.split(',');
		// -raymond-phase <n>: por donde va su historia (tambien fuera de sus escenas)
		var phase:String = arg('-raymond-phase');
		if (phase != null) copy.raymondPhase = Std.parseInt(phase);
		// -souls-heard all | patience,kindness: almas que ya han contestado (backend/Souls)
		var heard:String = arg('-souls-heard');
		if (heard != null) copy.soulsHeard = heard == 'all' ? [for (soul in Souls.ALL) soul.id] : heard.split(',');
		var gave:String = arg('-gave');
		if (gave != null) copy.overworldXPGiven = [for (song in gave.split(',')) 'song::$song'];
		var records:String = arg('-record');
		if (records != null)
		{
			if (copy.songScores == null) copy.songScores = new Map<String, Int>();
			if (copy.songRating == null) copy.songRating = new Map<String, Float>();
			if (copy.songMisses == null) copy.songMisses = new Map<String, Int>();
			for (entry in records.split(','))
			{
				var song:String = entry.split('=')[0];
				var bits:Array<String> = entry.split('=')[1].split(':');
				(copy.songScores : Map<String, Int>).set(song, Std.parseInt(bits[0]));
				(copy.songRating : Map<String, Float>).set(song, Std.parseFloat(bits[1]) / 100);
				(copy.songMisses : Map<String, Int>).set(song, Std.parseInt(bits[2]));
			}
		}
		var cards:String = arg('-cards');
		if (cards != null) copy.cards = cards == 'all' ? [for (card in Cards.ALL) card.id] : cards.split(',');
		var equip:String = arg('-equip');
		if (equip != null) copy.cardsEquipped = equip.split(',');
		if (arg('-slots') == '2') copy.gasterItems = {card_slot: true};
		// -bought outfit_reimu_blue,...: lo comprado a Gaster
		var bought:String = arg('-bought');
		if (bought != null)
		{
			if (copy.gasterItems == null) copy.gasterItems = {};
			for (id in bought.split(',')) Reflect.setField(copy.gasterItems, id, true);
		}
		// -dm-done castle1,castle2: esos danmakus ya ganados desde el mapa (`danmakuDone`), sin la marca de la migracion: al arrancar
		// se ve la migracion que da su estrella «Beat the danmaku» (con `-dm-done` solo, sin `-stars`, el castillo la recibe al cargar)
		var done:String = arg('-dm-done');
		if (done != null)
		{
			copy.danmakuDone = done.split(',');
			Reflect.deleteField(copy, 'danmakuStarsMigrated');
		}
		// -dm-paid castle1,castle2: esos danmakus, pagados a Raymond (`danmakuPaid`): el menu previo deja elegir entre el y la cancion
		var paid:String = arg('-dm-paid');
		if (paid != null) copy.danmakuPaid = paid.split(',');
		// -power <n>: ese star power de mas (como Star Shards), para ver las tiendas y lo que pide
		var power:String = arg('-power');
		if (power != null) copy.starShards = Std.parseInt(power);
		var xp:String = arg('-xp');
		if (xp != null) copy.overworldXP = Std.parseInt(xp);
		#end
	}

	/** Otra partida entera en memoria (la del beta tester). */
	@:access(flixel.util.FlxSave)
	public static function become(data:Dynamic)
		FlxG.save.data = data;

	static function arg(name:String):String
	{
		var at:Int = Sys.args().indexOf(name);
		return at > -1 && at + 1 < Sys.args().length ? Sys.args()[at + 1] : null;
	}
}
