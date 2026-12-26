package objects.events;

import backend.MapEvents;
import backend.OverworldData;
import backend.OverworldMusic;
import openfl.display.BlendMode;
import openfl.geom.Rectangle;
import states.OverworldState;

/**
 * W13, de Laughing Fit a la siguiente (el usuario, 25/12/2026; sustituye al evento en que ella agarraba la ventana): habla Raymond, sin dibujo ni nombre. Va muy
 * bien, pero ya se esta hartando de que llegue tan lejos. Prende la hoguera de al lado y, desde ella, el fuego se come el mundo entero. Es para siempre.
 *
 * Tambien salta entre la estrella de W9 y Hellbent (el, 25/12/2026), que se puede pisar sin pasar por abajo y antes de la caida del puente: el que llegue primero, y ya no
 * se repite. El fuego sale de la hoguera mas cercana a BF.
 *
 * Antes, W13 es un volcan dormido: `dress` pone encima del suelo la lamina fria (overworld/world13_cold/ground, tools/build_world13_cold.py), apaga las hogueras y el
 * castillo y lo tine todo de azul. El fuego va borrando esa lamina a trozos y debajo esta el W13 de siempre, que se queda con el crepitar de fondo.
 * Lo que dice, `world_fire` y `world_fire_end` en data/raymond/script.json.
 */
@:access(states.OverworldState)
class WorldFire extends MapEvent
{
	/** Se guarda con el nombre del evento al que sustituye: quien ya lo habia visto tiene W13 ardiendo. */
	public static inline final ID:String = 'ray';
	public static inline final WORLD:String = 'world13';
	static inline final CASTLE:String = 'castillo-bowser';
	static inline final TINT:FlxColor = 0xFFDCE6FF;

	/** El otro camino en el que salta: de la estrella a Hellbent, en los dos sentidos. */
	static final ISLE:Array<String> = ['estrella', 'castillo-isla'];

	/** La hoguera de la que sale todo: la mas cercana a donde se para BF (en el camino de abajo, la de al lado). */
	var fromX:Float = 152;
	var fromY:Float = 136;
	/** Lo que tarda en llegar a la otra punta, y lo lejos que esta. */
	static inline final SPREAD:Float = 3.4;
	var far:Float = 215;
	static inline final CELL:Int = 4;
	static inline final FLAMES:Int = 80;
	static inline final AMBIENCE:Float = 0.22;

	// ------------------------------------------------------------------ dormido
	static var ground:FlxSprite;
	static var tint:FlxSprite;
	static var fires:Array<FlxSprite> = [];

	/** Todavia no ha ardido. */
	public static function asleep(world:String):Bool
		return world == WORLD && !MapEvents.seen(ID);

	/** Lo que tapa el suelo de siempre. */
	public static function coldGround():FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.loadGraphic(Paths.image('overworld/world13_cold/ground', null, false), false, 0, 0, true); // suya: el fuego la borra
		spr.antialiasing = false;
		return spr;
	}

	/** El castillo de Bowser, con la luz encendida o apagada. */
	public static function lightCastle(spr:FlxSprite, node:OverworldNodeFile, on:Bool)
	{
		var x:Float = spr.x, y:Float = spr.y;
		var anim:String = node.animDone != null && node.animDone.length > 0 && OverworldData.isCompleted(WORLD, node.id) ? node.animDone : node.anim;
		OverworldState.buildSprite(on ? node.image : 'overworld/world13_cold/smw_bowser_castle', anim, node.fps, true, spr);
		spr.setPosition(x, y);
	}

	public static inline function isCastle(world:String, node:OverworldNodeFile):Bool
		return world == WORLD && node.id == CASTLE;

	public static function isFire(spr:FlxSprite):Bool
		return spr != null && spr.frame != null && spr.frame.name != null && spr.frame.name.startsWith('burn');

	/** W13 antes del incendio. */
	public static function dress(map:OverworldState)
	{
		map.eventsLow.add(ground = coldGround());
		fires = map.sortedDecor.filter(isFire);
		for (fire in fires) fire.visible = false; // sus lenos estan en la lamina
		lightCastle(map.nodeSprites.get(CASTLE), OverworldData.findNode(map.worldFile, CASTLE), false);
		tint = new FlxSprite().makeGraphic(OverworldState.VIEW_W, OverworldState.VIEW_H, FlxColor.WHITE);
		tint.scrollFactor.set();
		tint.color = TINT;
		tint.blend = BlendMode.MULTIPLY;
		map.eventsHigh.add(tint);
	}

	// ------------------------------------------------------------------ el incendio
	var flames:Array<FlxSprite> = [];
	/** Cuando llega el fuego a cada una; -1, aun no. */
	var flameAt:Array<Float> = [];
	/** Los trozos de la lamina que quedan, del mas cercano al mas lejano. */
	var cells:Array<{x:Int, y:Int, far:Float}> = [];
	var castleLit:Bool = false;
	var glow:FlxSprite;
	var talk:RaymondDialogue;
	var ambience:FlxSound;
	var reach:Float = 0;
	var tremble:Int = 0;

	override function stopAt():Float return length * 0.52;

	public static function onIsle(from:String, to:String):Bool
		return from != to && ISLE.contains(from) && ISLE.contains(to);

	function away(x:Float, y:Float):Float
		return Math.sqrt((x - fromX) * (x - fromX) + (y - fromY) * (y - fromY));

	function pickFire()
	{
		var best:Float = 9999;
		for (fire in fires)
		{
			var gap:Float = MapEvent.distance([fire.x + 8, fire.y + 8], [hx, hy]);
			if (gap >= best) continue;
			best = gap;
			fromX = fire.x + 8;
			fromY = fire.y + 8;
		}
		far = 8 + Math.max(Math.max(away(0, 0), away(ground.width, 0)), Math.max(away(0, ground.height), away(ground.width, ground.height)));
	}

	/** Hacia donde esta esa hoguera. */
	function toFire():String
		return Math.abs(fromX - hx) > Math.abs(fromY - hy) ? (fromX < hx ? 'walk_left' : 'walk_right') : (fromY < hy ? 'walk_up' : 'walk_down');

	/** El fuego ha llegado a `radius`: lo de debajo, a la vista. */
	function burn(radius:Float)
	{
		reach = radius;
		var pixels = ground.pixels;
		var changed:Bool = false;
		while (cells.length > 0 && cells[0].far <= radius)
		{
			var cell = cells.shift();
			pixels.fillRect(new Rectangle(cell.x, cell.y, CELL, CELL), 0);
			changed = true;
		}
		if (changed) ground.dirty = true;
		for (fire in fires) if (!fire.visible && away(fire.x + 8, fire.y + 8) <= radius) fire.visible = true;
		if (castleLit) return;
		var node:OverworldNodeFile = OverworldData.findNode(map.worldFile, CASTLE);
		if (away(node.x, node.y) > radius) return;
		castleLit = true;
		lightCastle(map.nodeSprites.get(CASTLE), node, true);
	}

	/** Lo que se va a quemar y las llamas, apuntado antes de empezar. */
	function prepare()
	{
		for (y in 0...Math.ceil(ground.height / CELL))
			for (x in 0...Math.ceil(ground.width / CELL)) // el borde, irregular
				cells.push({x: x * CELL, y: y * CELL, far: away((x + 0.5) * CELL, (y + 0.5) * CELL) + FlxG.random.float(-7, 7)});
		haxe.ds.ArraySort.sort(cells, (a, b) -> a.far < b.far ? -1 : a.far > b.far ? 1 : 0);
		for (i in 0...FLAMES) flames.push(flame());
		flames.sort((a, b) -> a.y + a.height < b.y + b.height ? -1 : 1);
		for (spr in flames)
		{
			flameAt.push(-1);
			map.eventsHigh.add(spr);
		}
		map.eventsHigh.add(glow = cover(0xFFFF6010));
		glow.blend = BlendMode.ADD;
	}

	function flame():FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas('overworld/events/flames', null, false);
		spr.animation.addByPrefix('burn', FlxG.random.getObject(['small', 'mid', 'mid', 'big', 'big']), 9);
		spr.animation.play('burn', true, false, -1);
		spr.antialiasing = false;
		spr.updateHitbox();
		spr.visible = false;
		spr.setPosition(FlxG.random.int(0, 210), FlxG.random.int(8, 164) - spr.height);
		spr.origin.set(8, spr.height);
		return spr;
	}

	/** Las llamas crecen de golpe al llegar el fuego, arden y se consumen. */
	override function always(elapsed:Float)
	{
		if (Std.int(time * 20) != Std.int((time - elapsed) * 20))
		{
			shakeX = FlxG.random.int(-tremble, tremble);
			shakeY = FlxG.random.int(-tremble, tremble);
		}
		for (i => spr in flames)
		{
			if (flameAt[i] < 0 && reach > 20 && away(spr.x + 8, spr.y + spr.height) <= reach) flameAt[i] = time;
			if (flameAt[i] < 0) continue;
			var life:Float = 1.7 + i % 7 * 0.22;
			var k:Float = time - flameAt[i];
			spr.visible = k < life;
			var size:Float = k < 0.18 ? k / 0.18 : k > life - 0.5 ? (life - k) / 0.5 : 1;
			spr.scale.set(0.6 + 0.4 * size, Math.max(0.12, size));
		}
	}

	override public function begin()
	{
		if (ground == null || !map.eventsLow.members.contains(ground)) dress(map); // en las pruebas, por si no se habia puesto
		pickFire();
		var beside:Bool = MapEvent.distance([fromX, fromY], [hx, hy]) < 30;
		focus = beside ? [fromX - 4, fromY] : [(fromX + hx) / 2, (fromY + hy) / 2];
		// arriba: abajo estan BF y la hoguera de la que sale todo
		map.eventsHud.add(talk = new RaymondDialogue(160, 40, 960, 176));
		talk.hideName();
		talk.visible = false;
		talk.cameras = [map.camHUD];

		during(1.1, t -> zoomTo(MapEvent.ease(t / 1.1)), function()
		{
			pose(beside ? 'walk_left' : 'walk_down');
			OverworldMusic.duck(0.12, 0.8);
		});
		say('world_fire');
		// la hoguera de al lado prende sola
		during(1.1, null, function()
		{
			prepare();
			sound('events/fire_catch', 0.8);
			pose(toFire());
			burn(12);
		});
		during(0.7, t -> zoomTo(1 - MapEvent.ease(t / 0.7)), function()
		{
			tremble = 1;
			sound('events/rumble', 0.9);
		});
		// y, detras, el mundo entero
		during(SPREAD, function(t:Float)
		{
			var k:Float = t / SPREAD;
			burn(12 + (far - 12) * k * k * (1.6 - 0.6 * k));
			if (k > 0.75) tremble = 1;
			tint.color = FlxColor.interpolate(TINT, FlxColor.WHITE, MapEvent.ease(k * 1.2));
			glow.alpha = 0.34 * Math.sin(Math.PI * Math.min(1, k)) + 0.08;
		}, function()
		{
			tremble = 2;
			focus = [111, 83];
			sound('events/fire_burst', 1);
			later(0.9, () -> sound('events/fire_burst', 0.8, 0.8));
			later(1.9, () -> sound('events/fire_burst', 0.7, 1.15));
			startAmbience(0.8);
			if (ClientPrefs.data.flashing) FlxG.camera.flash(0x66FFA040, 0.4);
		});
		during(1.6, function(t:Float)
		{
			if (t > 0.5) tremble = 0;
			glow.alpha = 0.08 * (1 - t / 1.6);
		}, () -> burn(999));
		say('world_fire_end');
		during(0.8, t -> ambience.volume = FlxMath.lerp(0.8, AMBIENCE, t / 0.8), () -> OverworldMusic.duck(1, 1));
		then(function()
		{
			zoomTo(0);
			focus = null;
			for (spr in flames.concat([glow, ground, tint])) spr.visible = false;
		});
	}

	function say(name:String)
		for (line in backend.Raymond.lines(name))
			steps.push({
				seconds: 0,
				each: null,
				start: () -> talk.say(backend.Raymond.fill(line.text), line.tone),
				until: () -> passed(talk.finished, talk.finish, () -> talk.visible = false)
			});

	function zoomTo(k:Float)
		map.camGame.zoom = map.worldFile.zoom * (1 + 0.45 * k);

	function startAmbience(volume:Float)
	{
		if (ambience != null) return;
		ambience = FlxG.sound.load(Paths.sound('events/fire_loop'), volume, true);
		ambience.play();
	}

	override public function abort()
		zoomTo(0);

	/** El fuego se queda sonando. */
	override public function remains()
		if (ox == 0 && oy == 0) startAmbience(AMBIENCE);
}
