package backend;

/**
 * La partida en las pruebas y las capturas (Main.isTestRun): una copia en memoria, para que nada de lo que hagan llegue a la
 * del jugador (ni siquiera al cerrar el juego, que la reescribe solo). En debug, la copia se puede preparar al arrancar:
 * `-cards <all|carta,carta>`, `-equip <carta,carta>`, `-slots 2`, `-xp <n>`.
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
		var cards:String = arg('-cards');
		if (cards != null) copy.cards = cards == 'all' ? [for (card in Cards.ALL) card.id] : cards.split(',');
		var equip:String = arg('-equip');
		if (equip != null) copy.cardsEquipped = equip.split(',');
		if (arg('-slots') == '2') copy.gasterItems = {card_slot: true};
		var xp:String = arg('-xp');
		if (xp != null) copy.overworldXP = Std.parseInt(xp);
		#end
	}

	static function arg(name:String):String
	{
		var at:Int = Sys.args().indexOf(name);
		return at > -1 && at + 1 < Sys.args().length ? Sys.args()[at + 1] : null;
	}
}
