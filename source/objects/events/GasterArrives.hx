package objects.events;

import backend.MapEvents;
import backend.OverworldData;
import backend.OverworldMusic;
import backend.TaskKiller;
import states.OverworldState;

/**
 * Gaster se ha mudado (docs/specs/task-killer.md, 25/12/2026). Raymond echa al jugador y BF se queda en Iron Blue, donde el agujero de la tienda queda
 * cerrado. La mudanza se ve la primera vez que vuelve a W0, venga por donde venga: hasta entonces su peninsula esta vacia (`pending`), y entonces la camara
 * va alli, se abre el agujero y crece su camino. El terreno esta siempre: es parte de la isla. Lo dispara OverworldState con BF parado.
 * Mientras tanto, el hueco esta lleno de rocas (el usuario, 28/12/2026): decorados con `closesWith` en la tienda, que en esta escena se van.
 */
@:access(states.OverworldState)
class GasterArrives extends MapEvent
{
	/** Lo que se apunta en `mapEvents` al haberlo visto. */
	public static inline final ID:String = 'w0-gaster';
	public static inline final WORLD:String = 'world0';
	public static inline final NODE:String = 'tienda';
	static inline final PIECE_TIME:Float = 0.07;
	static inline final ROCK_TIME:Float = 0.06;

	/** Ya se ha mudado y el jugador aun no lo ha visto (quien ya le ha oido alli la otra mitad, lo ha visto). */
	public static function pending(world:String):Bool
		return world == WORLD && TaskKiller.moved() && TaskKiller.step < TaskKiller.TOLD && !MapEvents.has(ID);

	/** Las rocas que ocupan su sitio en el mapa que esta puesto (OverworldState.buildDecor), para quitarlas al llegar. */
	public static var rocks:Array<FlxSprite> = [];

	/** Una roca de su sitio, con el ya mudado y sin que el jugador lo haya visto. */
	public static function blocked(world:String, data:OverworldSpriteFile):Bool
		return data.closesWith == NODE && pending(world);

	/** Un camino que aun no se ve: el de la tienda, antes de la escena. */
	public static function hides(world:String, pth:OverworldPathFile):Bool
		return (pth.a == NODE || pth.b == NODE) && pending(world);

	override public function begin()
	{
		var hole:FlxSprite = map.nodeSprites.get(NODE);
		var node:OverworldNodeFile = OverworldData.findNode(map.worldFile, NODE);
		var path:OverworldPathFile = Lambda.find(map.worldFile.paths, p -> p.a == NODE || p.b == NODE);
		if (hole == null || node == null || path == null) return;
		if (hole.animation.getByName('unlock') == null) hole.animation.addByPrefix('unlock', 'unlock', 12, false);
		var opening:Float = hole.animation.getByName('unlock') == null ? 0 : hole.animation.getByName('unlock').numFrames / 12;

		// el camino, escondido, del lado de la isla a la tienda
		var road:Array<FlxSprite> = map.buildPathDots(path, true);
		if (path.a == NODE) road.reverse();
		var shown:Int = 0;

		focus = [node.x, node.y];
		during(1.2, null, function()
		{
			pose('walk_left');
			OverworldMusic.duck(0.2, 0.6);
		});
		// las rocas se van de una en una, desde su lado hacia el camino
		var blocks:Array<FlxSprite> = rocks.filter(rock -> rock.exists);
		blocks.sort((a, b) -> Std.int(a.x - b.x));
		var gone:Int = 0;
		during(blocks.length * ROCK_TIME, function(t:Float)
		{
			while (gone < blocks.length && gone * ROCK_TIME <= t)
			{
				if (gone % 3 == 0) sound('gaster_shop/vanish', 0.35);
				blocks[gone++].visible = false;
			}
		});
		then(function() for (rock in blocks) rock.visible = false);
		then(function()
		{
			hole.visible = true;
			sound('gaster_shop/vanish', 0.6);
			if (opening > 0) hole.animation.play('unlock', true);
		});
		during(opening + 0.3);
		then(function()
		{
			if (hole.animation.getByName('open') != null) hole.animation.play('open', true);
			sound(OverworldState.SFX_SHOP, 0.9); // como las demas tiendas (el, 29/12/2026)
		});
		during(road.length * PIECE_TIME, function(t:Float)
		{
			while (shown < road.length && shown * PIECE_TIME <= t) map.popDot(road[shown++]);
			map.revealFocus = null; // popDot se llevaria la camara a cada trozo (es lo del revelado): aqui mira la tienda
		});
		then(function()
		{
			while (shown < road.length) map.popDot(road[shown++]);
			map.revealFocus = null;
		});
		during(0.5);
		// y se le oye: sin texto no se sabia de quien era el agujero (el usuario, 29/12/2026)
		var speech:EventSpeech = new EventSpeech('gaster', map.camHUD);
		map.eventsHud.add(speech);
		for (text in backend.GameLines.list('event_gaster')) line(speech, text);
		during(0.3);
		then(function()
		{
			focus = null;
			OverworldMusic.duck(1, 1);
		});
		during(0.6);
	}
}
