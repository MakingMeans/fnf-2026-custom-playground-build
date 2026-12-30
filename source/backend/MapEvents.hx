package backend;

import backend.OverworldData;
import objects.events.*;
import states.OverworldState;

/** Un evento del mapa: en que camino salta y la clase que lo hace. `to` null: el primer paseo por ese mundo. */
typedef MapEventEntry =
{
	var id:String;
	var world:String;
	@:optional var from:String;
	@:optional var to:String;
	var make:Void->MapEvent;
}

/**
 * Los eventos cortos del mapa (25/12/2026, docs/specs/map-events.md): una sola vez cada uno, al andar por un camino normal, como la caida
 * del puente de W12. No abren, cierran ni cuestan nada. Lo visto se guarda en `mapEvents`, y lo que deja cada uno se vuelve a poner al
 * entrar en su mundo. El de W14 (`MariSurprise`) es el unico que corta el camino: salta cada vez, hasta ganarlo (backend/DrawingShow).
 */
class MapEvents
{
	/** Con esto en la lista, BF lleva los taladros de Tetoling: se quita al salir de W6. */
	public static inline final WIG:String = 'w6-wig';

	/** Lo de las almas, en la misma casa: con la carta negra (HouseLight). */
	public static inline final HOUSE_SOULS:String = 'w1-souls';

	public static final ALL:Array<MapEventEntry> = [
		{id: 'w1', world: 'world1', from: 'salida-sur', to: 'w1-2', make: () -> new HouseLight()},
		{id: HOUSE_SOULS, world: 'world1', from: 'salida-sur', to: 'w1-2', make: () -> new HouseLight(true)},
		{id: 'w7', world: 'world7', from: 'w7-6', to: 'w7-7', make: () -> new ForestEyes()},
		{id: 'w8', world: 'world8', from: 'w8-2', to: 'w8-3', make: () -> new CardboardSet()},
		{id: 'lw', world: 'worldl', from: 'wl-4', to: 'castillo', make: () -> new GoodLuckStars()},
		{id: 'w6', world: 'world6', from: 'w6-4', to: 'tienda', make: () -> new DressCode()},
		{id: 'w5', world: 'world5', from: 'w5-7', to: 'tienda', make: () -> new CherryHand()},
		{id: 'w11', world: 'world11', from: 'w11-4', to: 'w11-5', make: () -> new SnowSteps()},
		{id: 'w10', world: 'world10', from: 'w10-3', to: 'w10-4', make: () -> new SwampTremor()},
		{id: WorldFire.ID, world: 'world13', from: 'w13-4', to: 'w13-5', make: () -> new WorldFire()},
		{id: DrawingShow.EVENT, world: DrawingShow.WORLD, from: DrawingShow.FROM, to: DrawingShow.TO, make: () -> new MariSurprise()}
	];

	static function list():Array<String>
	{
		var data:Dynamic = FlxG.save.data;
		if (data.mapEvents == null) data.mapEvents = [];
		return data.mapEvents;
	}

	public static function has(id:String):Bool
		return FlxG.save.data.mapEvents != null && list().contains(id);

	/** Como `has`, pero al probar ese evento (`-event`) todavia no se ha visto, y `-events-seen` lo da por visto. */
	public static function seen(id:String):Bool
	{
		#if debug
		if (testEntry() != null && testEntry().id == id) return false;
		#end
		return has(id);
	}

	public static function add(id:String)
	{
		#if debug
		if (id != WIG) tested = true;
		#end
		if (list().contains(id)) return;
		list().push(id);
		FlxG.save.flush();
	}

	public static function remove(id:String)
	{
		if (has(id) && list().remove(id)) FlxG.save.flush();
	}

	/** Lo que dura solo hasta salir de su mundo: los taladros de BF (W6) y el rastro de la nieve (W11). */
	public static function entered(world:String)
	{
		if (world != 'world6') remove(WIG);
		if (world != 'world11') SnowSteps.trail = false;
	}

	/** Los ya vistos de ese mundo, para poner lo que dejaron (en las pruebas, solo con `-events-seen <id,id>`). */
	public static function leftIn(world:String):Array<MapEvent>
	{
		var out:Array<MapEvent> = [];
		for (entry in ALL)
		{
			if (entry.world != world || !has(entry.id)) continue;
			var event:MapEvent = entry.make();
			event.id = entry.id;
			out.push(event);
		}
		return out;
	}

	/** El de este paseo, si toca: ni visto, ni probando desde el editor, ni en las pruebas (salvo con `-event <id>`). */
	public static function dueFor(world:String, from:String, to:OverworldNodeFile):MapEvent
	{
		if (to == null || to.type == 'exit' || OverworldState.returnToEditor) return null;
		for (entry in ALL)
		{
			if (entry.world != world || (Main.isTestRun() && !BetaTester.on ? testEntry() != entry : has(entry.id))) continue;
			// el incendio de W13: en su camino (o en cualquiera si BF ya lo habia pasado) tras la caida del puente, y siempre entre la estrella y Fate - Gotta Go
			var isle:Bool = entry.id == WorldFire.ID && WorldFire.onIsle(from, to.id);
			if (entry.id == WorldFire.ID && !isle && (!Main.isTestRun() || BetaTester.on) && !raymondDue()) continue;
			if (entry.id == HOUSE_SOULS && !Cards.has('black')) continue;
			var here:Bool = isle || entry.from == null || (entry.from == from && entry.to == to.id)
				|| (entry.id == WorldFire.ID && OverworldData.isCompleted(world, entry.to));
			if (!here) continue;
			var event:MapEvent = entry.make();
			event.id = entry.id;
			if (isle) cast(event, WorldFire).isle = true;
			return event;
		}
		return null;
	}

	/** Despues de la caida del puente de W12. */
	static function raymondDue():Bool
	{
		var fall:Null<Int> = FlxG.save.data.raymondFall;
		return fall != null && fall == states.RaymondFallState.DONE;
	}

	#if debug
	static var tested:Bool = false;
	static var prepared:Bool = false;

	/** `-event <id>`: ese evento, aunque ya se haya visto; una vez por ejecucion. */
	public static function testEntry():MapEventEntry
	{
		var at:Int = Sys.args().indexOf('-event');
		if (tested || at < 0 || at + 1 >= Sys.args().length) return null;
		return Lambda.find(ALL, entry -> entry.id == Sys.args()[at + 1]);
	}

	/** Su mundo entero abierto (solo en esta ejecucion) y BF en el nodo del que sale. */
	public static function prepareTest()
	{
		var entry:MapEventEntry = testEntry();
		if (entry == null || prepared || !Main.isTestRun()) return;
		prepared = true;
		OverworldState.curWorld = entry.world;
		OverworldState.curNodeId = entry.from;
		if (Sys.args().contains('-event-isle')) OverworldState.curNodeId = 'estrella'; // el incendio de W13, por el camino de Fate - Gotta Go
		// `-event-from <mundo>::<nodo>`: llegando de otro mundo por su salida (La luz de casa)
		var at:Int = Sys.args().indexOf('-event-from');
		if (at >= 0)
		{
			var place:Array<String> = Sys.args()[at + 1].split('::');
			OverworldState.curWorld = place[0];
			OverworldState.curNodeId = place[1];
			OverworldData.testVisited.push(place[0]);
			for (node in OverworldData.loadCached(place[0]).nodes) OverworldData.testCompleted.push('${place[0]}::${node.id}');
		}
		OverworldData.testVisited.push(entry.world);
		for (node in OverworldData.loadCached(entry.world).nodes) OverworldData.testCompleted.push('${entry.world}::${node.id}');
	}
	#else
	static inline function testEntry():MapEventEntry return null;
	#end
}
