package objects.events;

import backend.MapEvents;
import backend.OverworldData;
import backend.OverworldMusic;
import states.OverworldState;

/**
 * W6, de Bad Apple a la tienda de Tetoling: codigo de vestimenta. Arboles, matas, castillo y BF acaban con los taladros de Teto. BF los lleva
 * (y el bosque tambien) hasta que sale de W6; un arbol, para siempre.
 */
@:access(states.OverworldState)
class DressCode extends MapEvent
{
	static inline final EACH:Float = 0.045;

	/** Los dos taladros de cada cosa y la altura a la que se quedan. */
	var drills:Array<{left:FlxSprite, right:FlxSprite, y:Float}> = [];
	var wig:Array<FlxSprite> = [];
	var flash:FlxSprite;

	override function stopAt():Float return length * 0.34;

	function drill(flip:Bool, small:Bool):FlxSprite
	{
		var spr:FlxSprite = piece('events/teto_drill');
		spr.flipX = flip;
		if (small)
		{
			spr.setGraphicSize(5, 8);
			spr.updateHitbox();
		}
		return spr;
	}

	function pair(leftX:Float, rightX:Float, y:Float, key:Float, small:Bool)
	{
		var left:FlxSprite = drill(false, small);
		var right:FlxSprite = drill(true, small);
		left.setPosition(ox + leftX, oy + y);
		right.setPosition(ox + rightX, oy + y);
		sorted(left, key);
		sorted(right, key);
		drills.push({left: left, right: right, y: oy + y});
	}

	/** A que lleva taladros: lo mismo que se ve en el mapa, de la tienda hacia fuera. `count`: solo los primeros. */
	function build(count:Int = 0)
	{
		var file:OverworldFile = OverworldData.loadCached('world6');
		var shop:OverworldNodeFile = OverworldData.findNode(file, 'tienda');
		var spots:Array<{left:Float, right:Float, y:Float, key:Float, small:Bool}> = [];
		for (data in file.sprites)
		{
			if (data.image == null || data.image.indexOf('overworld/props/') != 0) continue;
			var tree:Bool = data.anim == 'tree_small' || data.anim == 'tree_round';
			if (!tree && data.anim != 'bush_tall') continue;
			// la misma altura que su arbol, un pelo por delante
			var key:Float = data.y + 20;
			for (spr in map.sortedDecor) if (spr.x == data.x && spr.y == data.y) key = map.decorKeys.get(spr);
			spots.push({left: data.x - 3, right: data.x + (tree ? 12 : 6), y: data.y + (tree ? 3 : 1), key: key + 0.1, small: !tree});
		}
		var castle:OverworldNodeFile = OverworldData.findNode(file, 'castillo');
		if (castle != null && count < 1) spots.push({left: castle.x - 13, right: castle.x + 6, y: castle.y - 16, key: castle.y + 40, small: false});
		inline function far(spot:{left:Float, y:Float}):Float return MapEvent.distance([spot.left, spot.y], [shop.x, shop.y]);
		haxe.ds.ArraySort.sort(spots, (a, b) -> far(a) < far(b) ? -1 : 1);
		if (count > 0) spots = spots.filter(spot -> !spot.small).slice(0, count);
		for (spot in spots) pair(spot.left, spot.right, spot.y, spot.key, spot.small);
	}

	function dress()
	{
		if (wig.length > 0) return;
		wig = [drill(false, false), drill(true, false)];
		map.playerExtras = wig;
		follow();
	}

	/** Los de BF van con su cabeza. */
	function follow()
	{
		if (wig.length < 1) return;
		var center:Float = map.player.x + OverworldState.bodyCenterX(map.player);
		for (i => spr in wig)
		{
			spr.setPosition(Math.floor(center) + (i == 0 ? -12 : 5), map.player.y + map.player.height - 21);
			spr.visible = map.player.visible;
			spr.alpha = map.player.alpha;
		}
	}

	override public function begin()
	{
		build();
		for (one in drills) one.left.visible = one.right.visible = false;
		flash = cover(0xFFFFECF0);
		flash.cameras = [map.camFx];
		map.eventsHud.add(flash);
		var speech:EventSpeech = new EventSpeech('teto', map.camHUD);
		map.eventsHud.add(speech);

		during(0.7, t -> flash.alpha = 0.9 * Math.max(0, 1 - t / 0.35), function()
		{
			pose('walk_down');
			OverworldMusic.duck(0.1, 0.15);
			sound('w9/clap');
		});
		during(drills.length * EACH + 0.7, function(t:Float)
		{
			for (i => one in drills)
			{
				var k:Float = Math.min(1, t / EACH - i);
				if (k <= 0) continue;
				if (!one.left.visible && i % 3 == 0) sound('events/pop', 0.35, 0.9 + i % 9 * 0.06);
				one.left.visible = one.right.visible = true;
				one.left.y = one.right.y = one.y - Math.round((1 - k) * 6);
			}
			pose(t > 0.5 && t < 1.2 ? 'walk_left' : t >= 1.2 && t < 1.9 ? 'walk_right' : 'walk_down');
		});
		then(() -> pose('walk_left'));
		line(speech, backend.GameLines.at('event_dress', 0));
		line(speech, backend.GameLines.at('event_dress', 1));
		during(0.9, function(t:Float)
		{
			flash.alpha = Math.max(0, 1 - t / 0.3);
			if (t > 0.08) dress();
		}, function()
		{
			pose('walk_down');
			sound('w9/clap', 1, 1.15);
		});
		// de la tercera en adelante, seguidas
		for (text in backend.GameLines.list('event_dress').slice(2)) line(speech, text);
		then(function()
		{
			MapEvents.add(MapEvents.WIG);
			OverworldMusic.duck(1, 0.8);
		});
	}

	override public function remains()
	{
		if (drills.length > 0) return;
		if (OverworldState.curWorld == 'world6' && MapEvents.has(MapEvents.WIG))
		{
			build();
			dress();
		}
		else build(1);
	}

	override function always(elapsed:Float)
		follow();

	override public function idle(elapsed:Float)
		follow();
}
