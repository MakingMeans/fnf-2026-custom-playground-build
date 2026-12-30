package objects.events;

import backend.MapEvents;
import backend.OverworldData;
import backend.OverworldMusic;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import states.OverworldState;

/**
 * W13, de Laughing Fit a la siguiente (el usuario, 25/12/2026; sustituye al evento en que ella agarraba la ventana): habla Raymond, sin dibujo ni nombre. Va muy
 * bien, pero ya se esta hartando de que llegue tan lejos. Prende la hoguera de al lado y el mundo arde como Angel Island en Sonic 3 (el, 25/12/2026): la paleta
 * cambia de golpe, el calor ondula y el muro de fuego de Sonic 3 sube rugiendo y tapa la pantalla entera. Se queda ahi, corriendo en bucle, mientras ella dice lo
 * ultimo con su cuadro por encima (el, 26/12/2026); al acabar se va por arriba y W13 ya esta ardiendo. Es para siempre.
 *
 * Tambien salta entre la estrella y Fate - Gotta Go (el, 25/12/2026), que se puede pisar sin pasar por abajo y antes de la caida del puente: el que llegue primero, y ya no
 * se repite. El fuego sale de la hoguera mas cercana a BF.
 *
 * Antes, W13 es un volcan dormido: `dress` pone encima del suelo la lamina fria (overworld/world13_cold/ground, tools/build_world13_cold.py), apaga las hogueras y el
 * castillo y lo tine todo de azul. Mientras el muro lo tapa, se quita la lamina y debajo esta el W13 de siempre, que se queda con el crepitar de fondo.
 * El muro y los sonidos, `tools/build_world13_fire.py`.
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

	/** El otro camino en el que salta: de la estrella a Fate - Gotta Go, en los dos sentidos. */
	static final ISLE:Array<String> = ['estrella', 'castillo-isla'];

	/** La hoguera que prende primero: la mas cercana a donde se para BF (en el camino de abajo, la de al lado). */
	var fromX:Float = 152;
	var fromY:Float = 136;
	var hearth:FlxSprite;
	static inline final AMBIENCE:Float = 0.22;
	/** La musica de W13 dormido (music/loops.json lleva su bucle). Ardiendo suena la del archivo del mundo. */
	static inline final COLD_MUSIC:String = 'overworld/world13_cold';
	/** La paleta del fuego: cambia de golpe, antes de que llegue el muro. */
	static inline final PALETTE:FlxColor = 0xFFFF9458;
	/** El muro: en subir hasta taparlo todo, lo que tarda ella en hablar y en irse por arriba. */
	static inline final RISE:Float = 0.8;
	static inline final HOLD:Float = 0.6;
	static inline final LEAVE:Float = 1;

	// Se dibuja en pixeles de Mega Drive, sin suavizar y a x4: 320 x 180 llenan la pantalla. Va por columnas, que se voltean y suben o bajan cada una por
	// su lado (como dice la hoja del original), y la textura de en medio se repite hasta que se pida el final.
	static inline final SCALE:Int = 4;
	static inline final VIEW_H:Int = 180;
	static inline final COL:Int = 16;
	static inline final COLS:Int = 20;
	/** La hoja que sale de tools/build_world13_fire.py: borde de arriba (EDGE), bloque que se repite (TILE) y borde de abajo (EDGE); a la derecha, en espejo. */
	static inline final TILE:Int = 128;
	static inline final EDGE:Int = 64;
	/** Lo que puede subir o bajar una columna respecto a otra, y cada cuanto cambian. */
	static inline final LIFT:Int = 24;
	static inline final CHURN:Float = 0.08;
	/** Donde empieza el muro cuando ya lo tapa todo, y lo que corre hacia arriba mientras se queda. */
	static inline final COVER:Float = -96;
	static inline final RUN:Float = 150;

	// ------------------------------------------------------------------ dormido
	static var ground:FlxSprite;
	static var tint:FlxSprite;
	static var fires:Array<FlxSprite> = [];
	/** Las estatuas de Raymond (30/12/2026, el usuario): de piedra hasta que W13 arde, y entonces se les encienden los ojos. */
	static var statues:Array<FlxSprite> = [];
	static inline final STATUE:String = 'overworld/raymond_statue';

	/** Todavia no ha ardido. */
	public static function asleep(world:String):Bool
		return world == WORLD && !MapEvents.seen(ID);

	/** La musica que le toca ahora a un mundo: la suya (`own`), o la del volcan dormido en W13 antes del fuego, si el archivo ya esta. */
	public static function music(world:String, own:String):String
		return asleep(world) && sys.FileSystem.exists(Paths.getPath('music/$COLD_MUSIC.${Paths.SOUND_EXT}', SOUND)) ? COLD_MUSIC : own;

	/** Lo que tapa el suelo de siempre. */
	public static function coldGround():FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.loadGraphic(Paths.image('overworld/world13_cold/ground', null, false));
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

	public static function isStatue(spr:FlxSprite):Bool
		return spr != null && spr.frame != null && spr.frame.name != null && spr.frame.name.startsWith('raymond_');

	/** Una estatua de W13, con los ojos encendidos o de piedra. */
	public static function lightStatue(spr:FlxSprite, on:Bool)
	{
		var x:Float = spr.x, y:Float = spr.y;
		OverworldState.buildSprite(STATUE, on ? 'raymond_lit' : 'raymond_off', 0, true, spr);
		spr.setPosition(x, y);
	}

	/** W13 antes del incendio. */
	public static function dress(map:OverworldState)
	{
		map.eventsLow.add(ground = coldGround());
		statues = map.sortedDecor.filter(isStatue);
		for (statue in statues) lightStatue(statue, false);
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
	var glow:FlxSprite;
	var wall:FlxSprite;
	var tiles:BitmapData;
	var flips:Array<Bool> = [];
	var lifts:Array<Int> = [];
	/** La fila de pantalla en la que empieza el muro, y lo que mide (0: aun no tiene final). */
	var rows:Float = VIEW_H;
	var tail:Int = 0;
	var run:Float = 0;
	var churn:Float = 0;
	/** El crepitar entra poco a poco mientras el muro tapa. */
	var swelling:Bool = false;
	var heat:HeatShader;
	var heatPower:Float = 0;
	/** Los filtros que tenia la camara del mapa antes del calor. */
	var filtersBefore:Array<BitmapFilter>;
	var talk:RaymondDialogue;
	var ambience:FlxSound;
	var tremble:Int = 0;
	var from:Float = 0;
	static final cut:Rectangle = new Rectangle();
	static final spot:Point = new Point();

	override function stopAt():Float return length * 0.52;

	/** Va de la estrella a Fate - Gotta Go: BF ha entrado por el Star Road y ella cree que hace trampa (el usuario, 28/12/2026). */
	public var isle:Bool = false;

	public static function onIsle(from:String, to:String):Bool
		return from != to && ISLE.contains(from) && ISLE.contains(to);

	function pickFire()
	{
		var best:Float = 9999;
		for (fire in fires)
		{
			var gap:Float = MapEvent.distance([fire.x + 8, fire.y + 8], [hx, hy]);
			if (gap >= best) continue;
			best = gap;
			hearth = fire;
			fromX = fire.x + 8;
			fromY = fire.y + 8;
		}
	}

	/** Hacia donde esta esa hoguera. */
	function toFire():String
		return Math.abs(fromX - hx) > Math.abs(fromY - hy) ? (fromX < hx ? 'walk_left' : 'walk_right') : (fromY < hy ? 'walk_up' : 'walk_down');

	/** El resplandor y el muro, listos antes de empezar. */
	function prepare()
	{
		map.eventsHigh.add(glow = cover(0xFFFF6010));
		glow.blend = BlendMode.ADD;
		glow.alpha = 0;

		tiles = Paths.image('overworld/events/firewall', null, false).bitmap;
		for (i in 0...COLS)
		{
			flips.push(FlxG.random.bool());
			lifts.push(FlxG.random.int(0, Std.int(LIFT / 8)) * 8);
		}
		wall = new FlxSprite().makeGraphic(COLS * COL, VIEW_H, FlxColor.TRANSPARENT, true);
		wall.antialiasing = false;
		wall.scale.set(SCALE, SCALE);
		wall.updateHitbox();
		wall.scrollFactor.set();
		wall.cameras = [map.camHUD]; // cruza la pantalla entera, marco incluido
		wall.visible = false;
		map.eventsHud.insert(map.eventsHud.members.indexOf(talk), wall); // su cuadro, por encima del fuego
	}

	function drawWall()
	{
		var canvas:BitmapData = wall.pixels;
		canvas.fillRect(canvas.rect, FlxColor.TRANSPARENT);
		for (i in 0...COLS)
		{
			var sx:Int = (i * COL) % TILE; // con parentesis: en Haxe % ata mas que *
			if (flips[i]) sx = TILE * 2 - COL - sx;
			var top:Int = Math.floor(rows) + lifts[i];
			strip(canvas, i * COL, top, sx, 0, EDGE);
			// el bloque de en medio, desde donde asoma, hasta llenar la pantalla o hasta el borde de abajo
			var at:Int = Std.int(Math.max(EDGE, -top));
			var stop:Int = tail > 0 ? tail - EDGE : at + VIEW_H + TILE;
			while (at < stop && top + at < VIEW_H)
			{
				var high:Int = Std.int(Math.min(TILE - at % TILE, stop - at));
				strip(canvas, i * COL, top + at, sx, EDGE + at % TILE, high);
				at += high;
			}
			if (tail > 0) strip(canvas, i * COL, top + tail - EDGE, sx, EDGE + TILE, EDGE);
		}
		wall.dirty = true;
	}

	/** Un trozo de columna de la hoja (`sx`, `sy`, `high` de alto) en (`x`, `y`) del muro. */
	function strip(canvas:BitmapData, x:Int, y:Int, sx:Int, sy:Int, high:Int)
	{
		if (y >= VIEW_H || y + high <= 0) return;
		cut.setTo(sx, sy, COL, high);
		spot.setTo(x, y);
		canvas.copyPixels(tiles, cut, spot);
	}

	/** Cada pico, por su lado. */
	function stir()
		for (i in 0...COLS)
		{
			if (FlxG.random.bool(40)) flips[i] = !flips[i];
			if (FlxG.random.bool(40)) lifts[i] = Std.int(FlxMath.bound(lifts[i] + (FlxG.random.bool() ? 8 : -8), 0, LIFT));
		}

	/** Cuantas estatuas tienen ya los ojos encendidos. */
	var awake:Int = 0;

	/** Los ojos de las estatuas, uno a uno, de la mas cercana a la hoguera a la mas lejana: `t`, segundos desde que prende. */
	function wake(t:Float)
		while (awake < statues.length && t >= 0.25 + awake * 0.15) lightStatue(statues[awake++], true);

	/** El mundo de siempre, encendido: pasa de golpe mientras el muro lo tapa. */
	function burnAll()
	{
		wake(9);
		ground.visible = false;
		for (fire in fires) fire.visible = true;
		lightCastle(map.nodeSprites.get(CASTLE), OverworldData.findNode(map.worldFile, CASTLE), true);
		tint.color = FlxColor.WHITE;
	}

	/** El calor empieza a ondular (si el jugador no ha quitado los shaders). */
	function startHeat()
	{
		if (heat != null || !ClientPrefs.data.shaders) return;
		heat = new HeatShader();
		filtersBefore = map.camGame.filters;
		map.camGame.filters = (filtersBefore == null ? [] : filtersBefore.copy()).concat([new ShaderFilter(heat)]);
	}

	function stopHeat()
	{
		if (heat == null) return;
		map.camGame.filters = filtersBefore;
		heat = null;
	}

	override function always(elapsed:Float)
	{
		if (Std.int(time * 20) != Std.int((time - elapsed) * 20))
		{
			shakeX = FlxG.random.int(-tremble, tremble);
			shakeY = FlxG.random.int(-tremble, tremble);
		}
		if (heat != null) heat.set(time, heatPower);
		if (swelling) ambience.volume = Math.min(0.8, ambience.volume + elapsed * 0.6);
		if (wall == null || !wall.visible) return;
		rows -= run * elapsed;
		if (tail == 0 && rows < COVER - TILE) rows += TILE; // el mismo dibujo: no se va el numero por las nubes
		churn += elapsed;
		if (churn >= CHURN)
		{
			churn = 0;
			stir();
		}
		drawWall();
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
			OverworldMusic.duck(0, 0.9);
		});
		// sin musica hasta que se acabe (el, 26/12): solo su voz y el fuego
		then(function()
		{
			if (FlxG.sound.music != null) FlxG.sound.music.stop();
			OverworldMusic.forget();
		});
		say(isle ? 'world_fire_isle' : 'world_fire');
		// la hoguera de al lado prende sola
		during(1.1, null, function()
		{
			prepare();
			sound('events/fire_catch', 0.8);
			pose(toFire());
			if (hearth != null) hearth.visible = true;
			statues.sort((a, b) -> Reflect.compare(MapEvent.distance([a.x + 9, a.y + 9], [fromX, fromY]), MapEvent.distance([b.x + 9, b.y + 9], [fromX, fromY])));
		});
		during(0.7, function(t:Float)
		{
			zoomTo(1 - MapEvent.ease(t / 0.7));
			wake(t);
		}, () -> tremble = 1);
		// de golpe, la paleta; el calor ondula
		during(0.5, function(t:Float)
		{
			heatPower = 1 + t * 2;
			glow.alpha = 0.3 * t;
			wake(0.7 + t);
		}, function()
		{
			focus = [111, 83];
			tint.color = PALETTE;
			startHeat();
			if (ClientPrefs.data.flashing) FlxG.camera.flash(0x66FFA040, 0.3);
		});
		// el muro sube rugiendo, y llega arriba ya al paso al que se queda...
		var lift:Float = 2 * (VIEW_H - COVER) / RISE - RUN;
		during(RISE, t -> rows = VIEW_H - (lift * t + (RUN - lift) * t * t / (2 * RISE)), function()
		{
			tremble = 2;
			rows = VIEW_H;
			wall.visible = true;
			sound('events/fire_wall', 1);
		});
		// ...lo tapa todo, y por detras el mundo ya es otro...
		during(HOLD, null, function()
		{
			rows = COVER;
			run = RUN;
			tremble = 1;
			burnAll();
			startAmbience(0);
			swelling = true;
		});
		// ...y se queda ahi lo que ella tarde en decirlo (y el jugador en leerlo)
		say('world_fire_end');
		// al acabar, se va por arriba: el borde de abajo entra desde fuera de la pantalla
		var pull:Float = 0;
		during(LEAVE, t -> rows = from - (RUN * t + pull * t * t / 2), function()
		{
			swelling = false;
			ambience.volume = 0.8;
			run = 0;
			from = rows;
			tail = Math.ceil((VIEW_H - rows + EDGE + LIFT) / TILE) * TILE;
			pull = 2 * (from + tail + LIFT - RUN * LEAVE) / (LEAVE * LEAVE);
			tremble = 1;
			sound('events/fire_burst', 0.9);
		});
		during(1.4, function(t:Float)
		{
			heatPower = FlxMath.lerp(3, 1, t / 1.4);
			glow.alpha = 0.3 * (1 - t / 1.4);
			if (t > 0.5) tremble = 0;
		}, () -> wall.visible = false);
		during(0.9, function(t:Float)
		{
			ambience.volume = FlxMath.lerp(0.8, AMBIENCE, t / 0.9);
			heatPower = 1 - t / 0.9;
		});
		then(function()
		{
			zoomTo(0);
			focus = null;
			stopHeat();
			for (spr in [glow, ground, tint]) spr.visible = false;
			OverworldMusic.play(map.worldFile.music); // la de W13 ardiendo, desde el principio y en fundido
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
	{
		zoomTo(0);
		stopHeat();
	}

	/** El fuego se queda sonando. */
	override public function remains()
		if (ox == 0 && oy == 0) startAmbience(AMBIENCE);
}
