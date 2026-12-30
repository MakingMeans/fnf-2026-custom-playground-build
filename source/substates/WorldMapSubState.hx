package substates;

import backend.Cards;
import backend.GameLines;
import backend.InputFormatter;
import backend.Items;
import backend.MapHints;
import backend.MapRoute;
import backend.OverworldData;
import backend.OverworldRegions;
import backend.Shops;
import flixel.group.FlxGroup.FlxTypedGroup;
import objects.map.MapFog;
import objects.map.MapMarks;
import objects.map.WorldPicture;
import objects.UndertaleUI;
import openfl.display.BitmapData;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import states.OverworldState;

/** data/overworld_chart.json: donde va cada mundo en la carta (px de pantalla, a la escala `scale`). */
typedef ChartFile =
{
	var scale:Float;
	var region:Array<Float>;     // la esquina de los mundos del mapa principal, que van en su sitio (OverworldRegions)
	var worlds:Dynamic;          // los demas, cada uno en su recuadro
	var labels:Dynamic;          // el rotulo de los del mapa principal, en px de su mundo
}

/**
 * El mapa (25/12/2026, docs/specs/world-map.md). Dos vistas: la carta, con todos los mundos que se conocen, y un mundo por dentro. Lo que se ha andado se ve
 * como en el juego y el resto de la tierra, bajo nubes. Marca castillos, tiendas, puertas, interruptores y caminos cerrados, lo que cuentan los tenderos
 * (MapHints) y una banderita del jugador, y ensena como se llega a cualquier sitio conocido (MapRoute). No mueve a BF.
 */
@:access(states.OverworldState)
class WorldMapSubState extends MusicBeatSubstate
{
	// el hueco del mapa, por dentro del cuadro
	static inline final X:Int = 30;
	static inline final Y:Int = 94;
	static inline final W:Int = 920;
	static inline final H:Int = 548;
	static final PALE:FlxColor = 0xFFD8DCF0;
	static final RED:FlxColor = 0xFFFF6060;
	static final PAPER:FlxColor = 0xFF0E1222;
	static final OWNERS:Map<String, FlxColor> = ['gaster' => 0xFFECECEC, 'femme' => 0xFFFF4696, 'tetoling' => 0xFFE84848, 'phanes' => 0xFFFFCC28];
	static final PIPES:Map<String, FlxColor> = ['pipegray' => 0xFFBEBEC8, 'smw_pipe_gold' => 0xFFF0C828, 'smw_pipe_ice' => 0xFF78C8FF,
		'smw_pipe_purple' => 0xFFAA5ADC, 'smw_pipe_orange' => 0xFFF08C28, 'smw_pipe_dark' => 0xFF1E8C50];
	static final PIPE:FlxColor = 0xFF3CDC50;
	static final STAR:FlxColor = 0xFFFFE028;

	final hereWorld:String;
	final hereNode:String;
	var chart:ChartFile;
	var route:MapRoute;
	final pictures:Map<String, WorldPicture> = [];
	/** Los mundos en los que se ha estado y aquellos de los que solo se ha visto una puerta. */
	var visited:Array<String> = [];
	var heard:Array<String> = [];

	/** Lo que se mira: el mundo elegido y, por dentro (`inside`), el nodo. */
	var world:String;
	var inside:Bool = false;
	var node:OverworldNodeFile = null;
	/** La ruta que se ensena y adonde lleva. */
	var steps:Array<RouteStep> = null;
	var goalWorld:String;
	var goal:OverworldNodeFile;

	// como cae el mapa en el hueco
	var zoom:Float = 0.5;
	var viewX:Float = 0;
	var viewY:Float = 0;

	var ground:FlxSprite;
	var clouds:FlxSprite;
	var marks:FlxSprite;
	var labels:FlxTypedGroup<FlxSprite>;
	var words:FlxTypedGroup<FlxSprite>;
	var head:BitmapData;
	var opening:Bool = true;

	public function new(camera:FlxCamera, world:String, node:String)
	{
		super();
		cameras = [camera];
		hereWorld = this.world = world;
		hereNode = node;
	}

	/** Si ese mundo sale en el mapa (los de prueba, no). */
	public static function has(world:String):Bool
		return OverworldRegions.of(world) != null && !world.startsWith('zz_') || Reflect.hasField(readChart().worlds, world);

	static function readChart():ChartFile
		return haxe.Json.parse(Paths.getTextFromFile('data/overworld_chart.json'));

	override function create()
	{
		super.create();
		#if debug clockAt = haxe.Timer.stamp(); #end
		chart = readChart();
		route = new MapRoute(hereWorld, hereNode);
		for (name in OverworldData.listWorlds()) if (has(name) && OverworldData.isWorldVisited(name)) visited.push(name);
		if (!visited.contains(hereWorld)) visited.push(hereWorld);
		for (name in visited)
			for (door in OverworldData.loadCached(name).nodes)
				if ((door.type == 'warp' || door.type == 'exit') && door.world != null && route.reached(name, door) && door.world != OverworldData.HUB_WORLD
					&& !visited.contains(door.world) && !heard.contains(door.world) && has(door.world)) heard.push(door.world);
		// los mundos pintados se guardan, y solo se vuelven a pintar los que han cambiado (25/12/2026: antes, todos en cuanto se ganaba algo)
		for (name in visited.concat(heard))
		{
			var state:String = WorldPicture.signature(name, route);
			var old = painted.get(name);
			if (old != null && old.state == state) pictures.set(name, old.picture);
			else waiting.push({name: name, state: state});
		}
		clock('pistas y firmas');
		head = bfHead();

		var dark:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0xFF06070E);
		dark.scale.set(FlxG.width, FlxG.height);
		dark.updateHitbox();
		dark.scrollFactor.set();
		add(dark);
		add(UndertaleUI.box(24, 12, 1232, 68));
		add(UndertaleUI.box(24, 88, 932, 560));
		add(UndertaleUI.box(968, 88, 288, 560));
		add(UndertaleUI.box(24, 656, 1232, 52));
		var paper:FlxSprite = layer(true);
		paper.pixels.fillRect(paper.pixels.rect, PAPER);
		for (x in 0...Std.int(W / 32) + 1) paper.pixels.fillRect(new Rectangle(x * 32, 0, 1, H), 0xFF161C32);
		for (y in 0...Std.int(H / 32) + 1) paper.pixels.fillRect(new Rectangle(0, y * 32, W, 1), 0xFF161C32);
		ground = layer();
		clouds = new FlxSprite(X, Y);
		clouds.scrollFactor.set();
		clouds.antialiasing = false;
		add(clouds);
		labels = new FlxTypedGroup<FlxSprite>();
		marks = layer();
		add(labels);
		words = new FlxTypedGroup<FlxSprite>();
		add(words);
		FlxG.sound.play(Paths.sound('cards/equip'));
		clock('ventana');
		if (waiting.length < 1)
		{
			ready();
			return;
		}
		// primero sale el mapa vacio con su aviso y luego se van pintando los mundos, sin parar el juego
		waiting.sort((a, b) -> (a.name == hereWorld ? 0 : 1) - (b.name == hereWorld ? 0 : 1));
		total = waiting.length;
		add(notice = UndertaleUI.text(X, Y + H / 2 - 20, W, 'Drawing the map...', FlxColor.WHITE, CENTER, 32));
		add(noticeBar = new FlxSprite(X + W / 2 - 160, Y + H / 2 + 34).makeGraphic(1, 1, UndertaleUI.YELLOW));
		noticeBar.origin.set();
		noticeBar.scale.set(1, 8);
		noticeBar.scrollFactor.set();
	}

	/** Los mundos que faltan por pintar, cuantos eran y el aviso mientras tanto. */
	var waiting:Array<{name:String, state:String}> = [];
	var total:Int = 0;
	var notice:FlxText = null;
	var noticeBar:FlxSprite = null;

	/** Pinta mundos hasta gastar la parte del fotograma que se puede gastar. */
	function paintSome()
	{
		var before:Float = haxe.Timer.stamp();
		while (waiting.length > 0 && haxe.Timer.stamp() - before < 0.01)
		{
			var next = waiting.shift();
			var picture:WorldPicture = new WorldPicture(next.name, route);
			painted.set(next.name, {state: next.state, picture: picture});
			pictures.set(next.name, picture);
			clock('  ' + next.name);
		}
		noticeBar.scale.x = 320 * (total - waiting.length) / total;
		if (waiting.length > 0) return;
		notice.visible = noticeBar.visible = false;
		ready();
	}

	#if debug static var clockAt:Float = 0; #end
	/** Pruebas: lo que ha tardado cada cosa, al registro de `-selfshots`. */
	static inline function clock(what:String)
	{
		#if debug
		var now:Float = haxe.Timer.stamp();
		backend.SelfShots.note('mapa: $what, ${Math.round((now - clockAt) * 1000)} ms');
		clockAt = now;
		#end
	}

	/** Ya estan todos pintados. */
	function ready()
	{
		#if debug
		// -map-in <mundo> [nodo]: ese mundo por dentro, con la ruta a ese nodo. Para las capturas
		var args:Array<String> = Sys.args();
		var at:Int = args.indexOf('-map-in');
		if (at > -1 && at + 1 < args.length && visited.contains(args[at + 1]))
		{
			world = args[at + 1];
			enter();
			var target:OverworldNodeFile = at + 2 < args.length ? OverworldData.findNode(OverworldData.loadCached(world), args[at + 2]) : null;
			if (target != null)
			{
				node = target;
				if (args.contains('-map-look')) refresh(); // solo el nivel y su ficha, sin ruta
				else ask();
			}
			if (args.contains('-map-out')) inside = false;
		}
		#end
		if (steps == null) herRoad();
		look();
		clock('dibujar la carta');
	}

	/** La ruta es la que ha marcado Raymond, y si se corta en una puerta a un mundo en el que no se ha estado. */
	var hers:Bool = false;
	var beyond:Bool = false;

	/**
	 * El camino al castillo de Raymond, que marca ella cuando el jugador cae en la pagina de su tienda (el usuario, 30/12/2026): sale puesto cada vez que se
	 * abre el mapa hasta llegar o quitarlo. Lo que pasa por mundos en los que no se ha estado no se ensena: se corta en su puerta.
	 */
	function herRoad()
	{
		var mark = backend.RaymondFinale.road();
		if (mark == null) return;
		var way:Array<RouteStep> = MapRoute.find(hereWorld, hereNode, mark.world, mark.node.id, true);
		if (way == null) return;
		if (way.length < 1)
		{
			backend.RaymondFinale.dropRoad(); // ya ha llegado
			return;
		}
		var known:Int = 0;
		while (known < way.length && visited.contains(way[known].world)) known++;
		beyond = known < way.length || !visited.contains(mark.world);
		steps = way.slice(0, known);
		goalWorld = mark.world;
		goal = mark.node;
		hers = true;
	}

	static final painted:Map<String, {state:String, picture:WorldPicture}> = [];

	/** El editor: los mundos pueden cambiar. */
	public static function forget()
		painted.clear();

	function layer(?solid:Bool = false):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(X, Y);
		spr.loadGraphic(flixel.graphics.FlxGraphic.fromBitmapData(new BitmapData(W, H, !solid, 0), false, null, false));
		spr.antialiasing = false;
		spr.scrollFactor.set();
		add(spr);
		return spr;
	}

	override function destroy()
	{
		if (head != null) head.dispose();
		MapMarks.clear();
		super.destroy();
	}

	/** La cabeza de BF, de su dibujo del mapa. */
	static function bfHead():BitmapData
	{
		var frames = Paths.getSparrowAtlas('overworld/overworld_bf');
		var frame = Lambda.find(frames.frames, one -> one.name.startsWith('overworld bf walk down'));
		var full:BitmapData = new BitmapData(Std.int(frame.sourceSize.x), Std.int(frame.sourceSize.y), true, 0);
		frame.paint(full, new Point(), true);
		var body:Rectangle = full.getColorBoundsRect(0xFF000000, 0, false);
		var made:BitmapData = new BitmapData(Std.int(body.width), Std.int(Math.min(12, body.height)), true, 0);
		made.copyPixels(full, new Rectangle(body.x, body.y, made.width, made.height), new Point());
		full.dispose();
		return made;
	}

	// ------------------------------------------------------------------ donde cae cada cosa
	/** Un punto de un mundo en la carta entera, en px de mapa. */
	function basePoint(name:String, x:Float, y:Float):Array<Float>
	{
		var region:OverworldRegion = OverworldRegions.of(name);
		if (region != null)
		{
			var from:Array<Float> = OverworldRegions.offsetOf(region, name);
			return [from[0] + x, from[1] + y];
		}
		var spot:Array<Float> = Reflect.field(chart.worlds, name);
		return [(spot[0] - chart.region[0]) / chart.scale + x, (spot[1] - chart.region[1]) / chart.scale + y];
	}

	/** Un punto de un mundo en el hueco del mapa, en la vista que haya. */
	function spot(name:String, x:Float, y:Float):Array<Float>
	{
		var at:Array<Float> = inside ? [x, y] : basePoint(name, x, y);
		return [viewX + at[0] * zoom, viewY + at[1] * zoom];
	}

	/** El sitio de un nodo, sin salirse del hueco (las salidas van fuera del mundo). */
	function nodeSpot(name:String, of:OverworldNodeFile):Array<Float>
	{
		var at:Array<Float> = spot(name, of.x, of.y);
		return [FlxMath.bound(at[0], 14, W - 14), FlxMath.bound(at[1], 18, H - 14)];
	}

	/** Coloca la vista: un mundo, al aumento que quepa; la carta, acercada si aun se conoce poco. */
	function fit()
	{
		if (inside)
		{
			var picture:WorldPicture = pictures.get(world);
			for (value in [3, 2, 1.5, 1])
			{
				zoom = value;
				if (picture.width * value <= W - 12 && picture.height * value <= H - 12) break;
			}
			viewX = Math.round((W - picture.width * zoom) / 2);
			viewY = Math.round((H - picture.height * zoom) / 2);
			return;
		}
		var left:Float = Math.POSITIVE_INFINITY;
		var top:Float = Math.POSITIVE_INFINITY;
		var right:Float = Math.NEGATIVE_INFINITY;
		var bottom:Float = Math.NEGATIVE_INFINITY;
		for (name => picture in pictures)
		{
			var at:Array<Float> = basePoint(name, 0, 0);
			left = Math.min(left, at[0]);
			top = Math.min(top, at[1]);
			right = Math.max(right, at[0] + picture.width);
			bottom = Math.max(bottom, at[1] + picture.height);
		}
		for (value in [1.5, 1, 0.75])
			if ((right - left) * value <= W - 48 && (bottom - top) * value <= H - 28)
			{
				zoom = value;
				viewX = Math.round(W / 2 - (left + right) / 2 * value);
				viewY = Math.round(H / 2 - (top + bottom) / 2 * value);
				return;
			}
		zoom = chart.scale;
		viewX = chart.region[0] - X;
		viewY = chart.region[1] - Y;
	}

	// ------------------------------------------------------------------ dibujar
	/** Cambia de vista: el dibujo de fondo y sus nubes. */
	function look()
	{
		fit();
		var canvas:BitmapData = ground.pixels;
		canvas.lock();
		canvas.fillRect(canvas.rect, 0);
		var fog:MapFog = new MapFog(W, H);
		var shown:Array<String> = inside ? [world] : visited.concat(heard);
		if (!inside)
		{
			links(canvas, null);
			for (name in shown) if (OverworldRegions.of(name) == null) frame(canvas, name, 0xFF404C78, true);
		}
		for (name in shown)
		{
			var picture:WorldPicture = pictures.get(name);
			var at:Array<Float> = spot(name, 0, 0);
			if (visited.contains(name)) blit(canvas, picture, Math.round(at[0]), Math.round(at[1]));
			fog.add(picture, Math.round(at[0]), Math.round(at[1]), zoom);
		}
		canvas.unlock();
		ground.dirty = true;
		clouds.loadGraphic(flixel.graphics.FlxGraphic.fromBitmapData(fog.draw(), false, null, false));
		clouds.scale.set(MapFog.SCALE, MapFog.SCALE);
		clouds.updateHitbox();
		refresh();
	}

	/** El recuadro de un mundo: entero si va aparte y, si comparte el mapa principal, el de su tierra (su dibujo pisa el de los vecinos). */
	function frame(canvas:BitmapData, name:String, color:FlxColor, fill:Bool)
	{
		var picture:WorldPicture = pictures.get(name);
		var part:Rectangle = OverworldRegions.of(name) == null ? new Rectangle(0, 0, picture.width, picture.height) : picture.shore();
		var at:Array<Float> = spot(name, part.x, part.y);
		var area:Rectangle = new Rectangle(Math.round(at[0]) - 4, Math.round(at[1]) - 4, Std.int(part.width * zoom) + 8, Std.int(part.height * zoom) + 8);
		if (fill) canvas.fillRect(area, 0xFF0A0C18);
		for (side in [new Rectangle(area.x, area.y, area.width, 2), new Rectangle(area.x, area.bottom - 2, area.width, 2), new Rectangle(area.x, area.y, 2, area.height),
			new Rectangle(area.right - 2, area.y, 2, area.height)]) canvas.fillRect(side, color);
	}

	/** Un mundo, al aumento de la vista. Los que no son enteros, con la media de cuatro puntos por pixel. */
	function blit(canvas:BitmapData, picture:WorldPicture, x:Int, y:Int)
	{
		var w:Int = Std.int(picture.width * zoom);
		var h:Int = Std.int(picture.height * zoom);
		var out:openfl.Vector<UInt> = new openfl.Vector<UInt>(w * h, true);
		var whole:Bool = zoom == Math.floor(zoom);
		for (py in 0...h)
			for (px in 0...w)
			{
				if (whole)
				{
					out[py * w + px] = picture.pixels[Std.int(py / zoom) * picture.width + Std.int(px / zoom)];
					continue;
				}
				var a:Int = 0;
				var r:Int = 0;
				var g:Int = 0;
				var b:Int = 0;
				for (sub in 0...4)
				{
					var sx:Int = Std.int((px + (sub % 2 == 0 ? 0.25 : 0.75)) / zoom);
					var sy:Int = Std.int((py + (sub < 2 ? 0.25 : 0.75)) / zoom);
					if (sx >= picture.width || sy >= picture.height) continue;
					var color:Int = picture.pixels[sy * picture.width + sx];
					var alpha:Int = color >>> 24;
					a += alpha;
					r += ((color >> 16) & 0xFF) * alpha;
					g += ((color >> 8) & 0xFF) * alpha;
					b += (color & 0xFF) * alpha;
				}
				if (a > 0) out[py * w + px] = (Std.int(a / 4) << 24) | (Std.int(r / a) << 16) | (Std.int(g / a) << 8) | Std.int(b / a);
			}
		var piece:BitmapData = new BitmapData(w, h, true, 0);
		piece.setVector(piece.rect, out);
		var from:Rectangle = new Rectangle(Math.max(0, -x), Math.max(0, -y), w, h);
		from.width -= from.x;
		from.height -= from.y;
		canvas.copyPixels(piece, from, new Point(Math.max(0, x), Math.max(0, y)), null, null, true);
		piece.dispose();
	}

	/** Las uniones entre mundos que no se tocan: tenues, y las de `bright`, en su color. */
	function links(canvas:BitmapData, bright:String)
	{
		for (name in visited)
		{
			if (name == OverworldData.HUB_WORLD) continue;
			for (door in OverworldData.loadCached(name).nodes)
			{
				if (!route.reached(name, door) || door.world == OverworldData.HUB_WORLD || !pictures.exists(door.world)) continue;
				var other:OverworldNodeFile = OverworldData.partnerOf(name, door);
				if (other == null || OverworldRegions.same(name, door.world) || (bright != null && bright != name && bright != door.world)) continue;
				var color:FlxColor = door.image != null && door.image.indexOf('star') > -1 ? STAR : pipeColor(door);
				if (bright == null) color = FlxColor.interpolate(color, PAPER, 0.66);
				MapMarks.dash(canvas, [spot(name, door.x, door.y), spot(door.world, other.x, other.y)], color, 4, 5, bright == null ? 1 : 2);
			}
		}
	}

	static function pipeColor(door:OverworldNodeFile):FlxColor
	{
		if (door.image == null || door.image.length < 1) return 0xFFAABEE6;
		var name:String = door.image.split('/').pop();
		return PIPES.exists(name) ? PIPES.get(name) : PIPE;
	}

	static inline function isCastle(of:OverworldNodeFile):Bool
		return of.type == 'level' && of.image != null && of.image.toLowerCase().indexOf('castle') > -1;

	/** Los globos de las marcas («?» y «!»): se dibujan los ultimos, para que el aro del nivel elegido no los parta. */
	var bubbles:Array<Void->Void> = [];

	/** Un globo en el borde de su aro. Por dentro, fuera tambien del aro de elegir, que es mayor. `side`: 1, a la derecha; -1, a la izquierda. */
	function bubble(canvas:BitmapData, shape:String, color:FlxColor, x:Float, y:Float, radius:Float, side:Int = 1)
	{
		var out:Float = inside ? Math.max(radius, 11 * Math.max(2, zoom)) : radius;
		bubbles.push(() -> MapMarks.put(canvas, shape, color, inside ? 3 : 1, x + side * (inside ? 0.85 : 0.75) * out, y - (inside ? 0.9 : 0.8) * out));
	}

	/** Las marcas, los rotulos y el texto: todo lo que cambia con el cursor. */
	function refresh()
	{
		var canvas:BitmapData = marks.pixels;
		bubbles = [];
		canvas.lock();
		canvas.fillRect(canvas.rect, 0);
		for (group in [labels, words])
		{
			for (spr in group.members) if (spr != null) spr.destroy();
			group.clear();
		}
		if (!inside)
		{
			links(canvas, world);
			frame(canvas, world, UndertaleUI.YELLOW, false); // tambien los del mapa principal (el, 28/12/2026)
			for (name in visited.concat(heard)) nameWorld(name);
		}
		for (name in (inside ? [world] : visited)) places(canvas, name);
		if (steps != null) drawRoute(canvas);
		for (hint in MapHints.pins()) if (!inside || hint.world == world) drawPin(canvas, hint);
		drawKeyShops(canvas);
		drawFlag(canvas);
		if (!inside || hereWorld == world) drawHere(canvas);
		if (inside && node != null)
		{
			var at:Array<Float> = nodeSpot(world, node);
			MapMarks.ring(canvas, at[0], at[1] - 3 * zoom, 11 * Math.max(2, zoom), route.reached(world, node) ? UndertaleUI.YELLOW : RED, 4);
		}
		for (one in bubbles) one();
		canvas.unlock();
		marks.dirty = true;
		writeAll();
	}

	/** El rotulo de un mundo en la carta. */
	function nameWorld(name:String)
	{
		var known:Bool = visited.contains(name);
		var text:FlxText = UndertaleUI.text(0, 0, 0, known ? short(name) : '???', name == world ? UndertaleUI.YELLOW : (known ? PALE : 0xFF7886B0), LEFT, 24);
		var region:Bool = OverworldRegions.of(name) != null;
		var corner:Array<Float> = Reflect.field(chart.labels, name);
		var picture:WorldPicture = pictures.get(name);
		var at:Array<Float> = !known ? spot(name, picture.width / 2, picture.height / 2) : (region && corner != null ? spot(name, corner[0], corner[1]) : spot(name, 0, 0));
		var wide:Float = text.textField.textWidth;
		if (region || !known)
		{
			at[0] -= wide / 2;
			at[1] -= 12;
		}
		text.setPosition(Math.round(X + at[0]), Math.round(Y + at[1] - 3));
		var back:FlxSprite = new FlxSprite(text.x - 4, text.y + 2).makeGraphic(1, 1, FlxColor.BLACK);
		back.scale.set(wide + 10, 23);
		back.updateHitbox();
		back.scrollFactor.set();
		if (known) labels.add(back);
		labels.add(text);
	}

	static function short(name:String):String
		return name == 'worldl' ? 'LW' : (name == 'worlds' ? 'SR' : 'W' + name.substr(5).toUpperCase());

	/** Castillos, tiendas, interruptores, puertas y caminos cerrados de un mundo. */
	function places(canvas:BitmapData, name:String)
	{
		var file:OverworldFile = OverworldData.loadCached(name);
		// por dentro, el dibujo del juego ya los ensena: solo se marca lo que tapan las nubes
		for (one in file.nodes)
		{
			var at:Array<Float> = nodeSpot(name, one);
			if (inside)
			{
				if (one.type == 'empty' || route.reached(name, one) || !route.known(name, one)) continue;
				if (isCastle(one)) MapMarks.put(canvas, 'castle', 0xFFC4C6D6, 4, at[0], at[1] - 4);
				else MapMarks.put(canvas, 'lock', 0xFFC8C8D2, 3, at[0], at[1]);
				continue;
			}
			if (!route.reached(name, one)) continue;
			var card:String = OverworldData.switchCard(one);
			if (one.type == 'shop')
			{
				if (!backend.TaskKiller.left(one.shop)) MapMarks.put(canvas, 'shop', OWNERS.get(Shops.ownerOf(one.shop).id), 2, at[0], at[1]); // Gaster ya no esta en W3
			}
			else if (card != null) MapMarks.put(canvas, 'switch', Cards.info(card).color, 2, at[0], at[1] - 3);
			else if (isCastle(one)) MapMarks.put(canvas, 'castle', 0xFFC4C6D6, 2, at[0], at[1] - 3);
			else if ((one.type == 'warp' || one.type == 'exit') && one.image != null)
			{
				if (one.image.indexOf('star') > -1) MapMarks.put(canvas, 'star', STAR, 2, at[0], at[1]);
				else if (one.image.indexOf('pipe') > -1) MapMarks.put(canvas, 'pipe', pipeColor(one), 2, at[0], at[1]);
			}
		}
		if (name == OverworldData.HUB_WORLD) return;
		// los caminos que aun no se ven, a unos pasos del nodo del que salen
		for (pth in file.paths)
			for (ends in [[pth.a, pth.b], [pth.b, pth.a]])
			{
				var from:OverworldNodeFile = OverworldData.findNode(file, ends[0]);
				var to:OverworldNodeFile = OverworldData.findNode(file, ends[1]);
				if (from == null || to == null || !route.reached(name, from) || route.reached(name, to)) continue;
				var back:Bool = pth.b == from.id;
				var line:Array<Array<Float>> = OverworldState.sampleLine(OverworldState.buildLine(pth, back ? to : from, back ? from : to));
				if (back) line.reverse();
				var sample:Array<Float> = line[Std.int(Math.min(line.length - 1, inside ? 12 : 7))];
				var at:Array<Float> = spot(name, sample[0], sample[1]);
				if (MapRoute.secretRoad(name, file, pth, from, to)) MapMarks.put(canvas, 'star', STAR, inside ? 3 : 1, at[0], at[1]);
				else MapMarks.put(canvas, 'lock', 0xFFC8C8D2, inside ? 3 : 1, at[0], at[1]);
			}
	}

	/** BF: su cabeza en un aro amarillo. */
	function drawHere(canvas:BitmapData)
	{
		var at:Array<Float> = nodeSpot(hereWorld, OverworldData.findNode(OverworldData.loadCached(hereWorld), hereNode));
		var scale:Int = inside ? 3 : 2;
		var big:BitmapData = MapMarks.enlarge(head, scale);
		if (!inside) MapMarks.ring(canvas, at[0], at[1] - 7, 17, UndertaleUI.YELLOW, 3);
		MapMarks.stamp(canvas, big, at[0], at[1] - (inside ? 7 * zoom : 8));
		big.dispose();
	}

	/** La marca de un tendero en el nivel que dice: un aro de su color y un «?» (maqueta del usuario, 29/12/2026); si es un camino secreto, tambien a que lleva. */
	function drawPin(canvas:BitmapData, hint:MapHint)
	{
		var file:OverworldFile = OverworldData.loadCached(hint.world);
		var from:Array<Float> = nodeSpot(hint.world, OverworldData.findNode(file, hint.node));
		var color:FlxColor = OWNERS.get(hint.owner);
		if (hint.to != null)
		{
			var to:OverworldNodeFile = OverworldData.findNode(file, hint.to);
			var target:Array<Float> = nodeSpot(hint.world, to);
			if (inside) MapMarks.road(canvas, [from, target], color, 10, 6, 4, 2);
			else MapMarks.dash(canvas, [from, target], color, 3, 4, 2);
			var card:String = OverworldData.switchCard(to);
			if (card != null) MapMarks.put(canvas, 'switch', Cards.info(card).color, inside ? 4 : 2, target[0], target[1]);
			else MapMarks.put(canvas, 'star', STAR, inside ? 4 : 2, target[0], target[1]);
		}
		// dos marcas en el mismo nivel: la segunda, por fuera y con el «?» al otro lado
		var before:Int = 0;
		for (one in MapHints.pins())
		{
			if (one == hint) break;
			if (one.world == hint.world && one.node == hint.node) before++;
		}
		var radius:Float = inside ? 9 * zoom + 7 * before : 9 + 3 * before;
		var y:Float = from[1] - (inside ? 3 * zoom : 0);
		if (inside) MapMarks.ring(canvas, from[0], y, radius, FlxColor.BLACK, 8);
		MapMarks.ring(canvas, from[0], y, radius, color, inside ? 4 : 2);
		bubble(canvas, color.lightness > 0.8 ? 'ask_dark' : 'ask', color, from[0], y, radius, before % 2 == 0 ? 1 : -1);
	}

	/** La tienda de quien aun no ha visto el key item suyo que se lleva: un aro dorado y un «!» (el usuario, 29/12/2026). */
	function drawKeyShops(canvas:BitmapData)
	{
		for (name in (inside ? [world] : visited))
			for (one in OverworldData.loadCached(name).nodes)
			{
				if (keyFor(name, one) == null) continue;
				var at:Array<Float> = nodeSpot(name, one);
				var radius:Float = inside ? 9 * zoom : 10;
				var y:Float = at[1] - (inside ? 3 * zoom : 0);
				if (inside) MapMarks.ring(canvas, at[0], y, radius, FlxColor.BLACK, 8);
				MapMarks.ring(canvas, at[0], y, radius, KEY_COLOR, inside ? 4 : 2);
				bubble(canvas, 'call', KEY_COLOR, at[0], y, radius);
			}
	}

	static inline final KEY_COLOR:FlxColor = 0xFFFFC832;

	/** El key item que hay que llevar a esa tienda (ya abierta y conocida), o null. */
	function keyFor(name:String, one:OverworldNodeFile):String
	{
		if (one.type != 'shop' || one.shop == null || backend.TaskKiller.left(one.shop) || !route.reached(name, one)) return null;
		var who = Shops.ownerOf(one.shop);
		return Shops.visited(who.id) && Shops.recognises(who) ? who.keepsake : null;
	}

	/** Donde esta la banderita: {world, node}, o null. */
	static function flag():{world:String, node:String}
		return FlxG.save.data.mapFlag;

	function drawFlag(canvas:BitmapData)
	{
		var put = flag();
		if (put == null || !pictures.exists(put.world) || (inside && put.world != world)) return;
		var of:OverworldNodeFile = OverworldData.findNode(OverworldData.loadCached(put.world), put.node);
		if (of == null) return;
		var at:Array<Float> = nodeSpot(put.world, of);
		var scale:Int = inside ? 3 : 2;
		MapMarks.put(canvas, 'flag', 0xFFFF5A3C, scale, at[0] + 3 * scale, at[1] - 5 * scale);
	}

	/** La ruta: en amarillo lo abierto, en rojo lo cerrado. Un salto por una puerta, en arco. */
	function drawRoute(canvas:BitmapData)
	{
		var line:Array<Array<Float>> = [];
		var shut:Bool = false;
		function flush()
		{
			if (line.length > 1)
			{
				if (shut) MapMarks.road(canvas, line, RED, inside ? 10 : 5, inside ? 9 : 6, inside ? 4 : 2, inside ? 3 : 2);
				else MapMarks.road(canvas, line, UndertaleUI.YELLOW, inside ? 14 : 9, inside ? 8 : 4, inside ? 5 : 3, inside ? 3 : 2);
			}
			line = [];
		}
		for (step in steps)
		{
			if (inside && step.world != world)
			{
				flush();
				continue;
			}
			var closed:Bool = step.lock != null;
			if (closed != shut)
			{
				var last:Array<Float> = line[line.length - 1];
				flush();
				if (last != null) line.push(last);
				shut = closed;
			}
			var file:OverworldFile = OverworldData.loadCached(step.world);
			var from:OverworldNodeFile = OverworldData.findNode(file, step.from);
			if (step.next == null)
			{
				var back:Bool = step.path.b == step.from;
				var to:OverworldNodeFile = OverworldData.findNode(file, step.to);
				var points:Array<Array<Float>> = OverworldState.buildLine(step.path, back ? to : from, back ? from : to);
				if (back) points.reverse();
				for (point in points) line.push(spot(step.world, point[0], point[1]));
				continue;
			}
			if (inside || !pictures.exists(step.next))
			{
				flush();
				continue;
			}
			var door:OverworldNodeFile = OverworldData.findNode(OverworldData.loadCached(step.next), step.to);
			var a:Array<Float> = spot(step.world, from.x, from.y);
			var b:Array<Float> = spot(step.next, door.x, door.y);
			var far:Float = Math.sqrt((a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1]));
			var midX:Float = (a[0] + b[0]) / 2;
			var midY:Float = Math.min(H - 10, (a[1] + b[1]) / 2 + far * 0.42);
			if (far > 60)
				for (i in 0...25)
				{
					var t:Float = i / 24;
					line.push([(1 - t) * (1 - t) * a[0] + 2 * (1 - t) * t * midX + t * t * b[0], (1 - t) * (1 - t) * a[1] + 2 * (1 - t) * t * midY + t * t * b[1]]);
				}
			else line.push(b);
		}
		flush();
	}

	// ------------------------------------------------------------------ el texto
	var writeY:Float = 0;

	/** Una raya en la columna de la derecha. */
	function rule(gap:Int)
	{
		var line:FlxSprite = new FlxSprite(986, writeY).makeGraphic(250, 3, 0xFF5A5A64);
		line.scrollFactor.set();
		words.add(line);
		writeY += 3 + gap;
	}

	/** Un trozo de texto en la columna de la derecha, con su hueco de despues. */
	function write(content:String, size:Int = 24, gap:Int = 6, color:FlxColor = FlxColor.WHITE)
	{
		var txt:FlxText = UndertaleUI.text(986, writeY - 2, 256, content, color, LEFT, size);
		words.add(txt);
		writeY += Math.ceil(txt.textField.textHeight) + gap;
	}

	function writeAll()
	{
		words.add(UndertaleUI.text(52, 28, 200, 'MAP', UndertaleUI.YELLOW));
		words.add(UndertaleUI.text(1000, 28, 230, 'FOUND ${visited.length}/${countWorlds()}', UndertaleUI.GRAY, RIGHT));
		words.add(UndertaleUI.text(240, 28, 800, (steps != null ? 'Route to ${titleOf(goalWorld, goal)}' : fullName(world)).toUpperCase(), FlxColor.WHITE, CENTER));

		writeY = 102;
		if (steps != null && (!inside || node == goal)) writeRoute();
		else if (inside && node != null) writeNode();
		else writeWorld();

		var keys:Array<Array<String>> = [[controls.controllerMode ? 'D-PAD' : 'ARROWS', 'Move']];
		if (inside) keys.push([key('ow_accept'), steps != null && node == goal ? 'Hide route' : 'Route']);
		else keys.push([key('ow_accept'), 'Look closer']);
		if (inside) keys.push([key('ow_explore'), 'Flag']);
		keys.push([key('ow_levels'), 'Level list']);
		if (inside) keys.push([key('ow_back'), 'Whole map']);
		else if (steps != null) keys.push([key('ow_back'), 'Cancel route']);
		keys.push([key('ow_map'), 'Close']);
		var x:Float = 52;
		for (pair in keys)
		{
			var name:FlxText = UndertaleUI.text(x, 668, 0, '[${pair[0]}]', UndertaleUI.YELLOW, LEFT, 24);
			var what:FlxText = UndertaleUI.text(x + name.textField.textWidth + 10, 668, 0, pair[1], PALE, LEFT, 24);
			words.add(name);
			words.add(what);
			x = what.x + what.textField.textWidth + 34;
		}
	}

	static inline function key(action:String):String
		return InputFormatter.actionName(action).toUpperCase();

	function countWorlds():Int
		return Reflect.fields(chart.worlds).length + OverworldRegions.of(OverworldData.DEFAULT_WORLD).worlds.length;

	/** "World 7 · Lament of Innocence"; "???" si solo se sabe que existe. */
	function fullName(name:String):String
		return visited.contains(name) ? MapRoute.worldName(name) + (ownName(name) == '' ? '' : ' · ${ownName(name)}') : '???';

	/** El nombre del mundo sin su numero; vacio en el Star Road, que solo tiene el nombre. */
	static function ownName(name:String):String
	{
		var own:String = ~/^W(\d+X?|L|S)\s+/.replace(OverworldData.loadCached(name).displayName, '');
		return own == MapRoute.worldName(name) ? '' : own;
	}

	/** Un nombre de nodo que no cuenta de mas: las puertas dicen adonde van solo si ya se ha estado, y las tiendas, si se ha llegado. */
	function titleOf(name:String, of:OverworldNodeFile):String
	{
		if (of.type == 'warp' || of.type == 'exit')
		{
			var what:String = of.type == 'exit' ? 'Road' : (OverworldData.isStarWarp(of) ? 'Star' : 'Pipe');
			return '$what to ${visited.contains(of.world) ? MapRoute.worldName(of.world) : '???'}';
		}
		if (of.type == 'shop' && !route.reached(name, of)) return '???';
		return MapRoute.nameOf(of);
	}

	function kindOf(of:OverworldNodeFile):String
	{
		if (of.type == 'shop') return 'shop';
		if (OverworldData.switchCard(of) != null) return 'switch';
		if (isCastle(of)) return 'castle';
		return of.type == 'level' ? 'song' : 'way out';
	}

	function writeWorld()
	{
		if (!visited.contains(world))
		{
			write('???', 32, 12, UndertaleUI.YELLOW);
			rule(12);
			write('You have seen a way in, but you have never been there.', 24, 12);
			return;
		}
		write(MapRoute.worldName(world), 32, 2, UndertaleUI.YELLOW);
		if (ownName(world) != '') write(ownName(world), 24, 12, UndertaleUI.GRAY);
		rule(12);
		if (world == hereWorld) write('YOU ARE HERE', 32, 10, PALE);
		var file:OverworldFile = OverworldData.loadCached(world);
		var castles:Int = Lambda.count(file.nodes, one -> isCastle(one) && route.reached(world, one));
		var doors:Int = Lambda.count(file.nodes, one -> (one.type == 'warp' || one.type == 'exit') && route.reached(world, one));
		var shut:Int = world == OverworldData.HUB_WORLD ? 0 : Lambda.count(file.nodes, one -> !route.reached(world, one) && route.known(world, one));
		if (castles > 0) write('CASTLES  $castles', 24, 4);
		if (doors > 0) write('DOORS  $doors', 24, 4);
		if (shut > 0) write('CLOSED  $shut', 24, 4, RED);
		var level:Float = OverworldData.worldDifficulty(file); // la media de sus canciones, como en la lista de niveles
		if (level > 0)
		{
			write('DIFFICULTY ${LevelListSubState.oneDecimal(level)}', 24, 6);
			for (square in UndertaleUI.difficultyBar(986, writeY + 2, level, null, 25, 19, 14)) words.add(square);
			writeY += 24;
		}
		writeY += 8;
		rule(12);
		if (route.complete(world)) write('You have been everywhere in here.', 24, 14);
		else write('Clouds hide the land you have not walked yet.', 24, 14, PALE);
		for (owner in Shops.OWNERS)
		{
			var marked:Int = Lambda.count(MapHints.pins(), hint -> hint.world == world && hint.owner == owner.id);
			if (marked > 0) write('$marked marked by ${owner.name}', 24, 6, OWNERS.get(owner.id));
		}
		rule(12);
		var pressed:Int = Cards.owned().length;
		write('SWITCHES $pressed/${Cards.ALL.length}', 32, 6, PALE);
	}

	function writeNode()
	{
		var there:Bool = route.reached(world, node);
		write(titleOf(world, node), 32, 2, UndertaleUI.YELLOW);
		write('${MapRoute.worldName(world)} · ${kindOf(node)}', 24, 12, UndertaleUI.GRAY);
		rule(12);
		if (world == hereWorld && node.id == hereNode) write('YOU ARE HERE', 32, 8, PALE);
		if (!there)
		{
			write('ROAD CLOSED', 32, 8, RED);
			write(whyClosed(), 24, 12);
		}
		else if (node.type == 'level')
		{
			var done:Bool = OverworldData.isCompleted(world, node.id);
			var card:Bool = OverworldData.switchCard(node) != null;
			write(done ? (card ? 'PRESSED' : (OverworldData.isSkipped(world, node.id) ? 'SKIPPED' : 'BEATEN')) : 'OPEN', 32, 8, done ? 0xFF78E68C : PALE);
			var marked:Bool = Lambda.exists(MapHints.pins(), hint -> hint.world == world && hint.node == node.id);
			if (!card && !marked && OverworldData.hasSecret(OverworldData.loadCached(world), node) && !OverworldData.isSecretCompleted(world, node.id))
				write(OverworldData.secretOpenAlready(world, node) ? 'You have only used its secret road from the other side. All its stars open it here.' : 'All its stars open a secret road.', 24, 12);
		}
		var wanted:String = keyFor(world, node);
		if (wanted != null)
		{
			rule(12);
			var icon:FlxSprite = UndertaleUI.item(986, writeY, wanted, 3);
			words.add(icon);
			writeY += Std.int(icon.height) + 10;
			write(GameLines.at('key_shop', 0, ['ITEM' => Items.keyInfo(wanted).name]), 24, 10, KEY_COLOR);
		}
		var here:Array<MapHint> = MapHints.pins().filter(hint -> hint.world == world && hint.node == node.id);
		var put = flag();
		var flagged:Bool = put != null && put.world == world && put.node == node.id;
		// si no cabe en la columna, primero sin los rotulos; si aun asi no, sin sus frases, de la ultima a la primera: queda lo que hay y lo que pide
		var had:Int = words.members.length;
		var top:Float = writeY;
		var quoted:Int = here.length;
		var tight:Bool = here.length > 1;
		writeHints(here, quoted, tight);
		while (quoted > 0 && writeY > (flagged ? 580 : 634))
		{
			while (words.members.length > had)
			{
				var spr:FlxSprite = cast words.members[words.members.length - 1];
				words.remove(spr, true);
				spr.destroy();
			}
			writeY = top;
			if (tight) quoted--;
			tight = true;
			writeHints(here, quoted, tight);
		}
		if (flagged)
		{
			rule(12);
			write('YOUR FLAG', 32, 6, 0xFFFF5A3C);
		}
	}

	/** Las pistas del nodo elegido; de las `quoted` primeras, tambien lo que dijo el tendero. `tight`: sin rotulos, lo que hay y lo que pide seguidos. */
	function writeHints(here:Array<MapHint>, quoted:Int, tight:Bool)
	{
		for (i => hint in here)
		{
			var owner:String = Shops.owner(hint.owner).name.toUpperCase();
			var file:OverworldFile = OverworldData.loadCached(world);
			var stars:Bool = hint.item != null && node.keyItem == hint.item;
			var opens:String = '';
			if (hint.to != null)
			{
				var to:OverworldNodeFile = OverworldData.findNode(file, hint.to);
				var card:String = OverworldData.switchCard(to);
				var pth:OverworldPathFile = Lambda.find(file.paths, one -> (one.a == node.id && one.b == to.id) || (one.b == node.id && one.a == to.id));
				stars = pth == null || MapRoute.lockOf(world, file, pth, node, to).kind == 'stars';
				opens = card != null ? '${card.charAt(0).toUpperCase()}${card.substr(1)} Switch road' : 'A secret road';
			}
			rule(12);
			write(GameLines.at('map_hint', 0, ['OWNER' => owner]), 24, 8, OWNERS.get(hint.owner));
			if (i < quoted) write('"' + hint.lines.join(' ').split('\n').join(' ') + '"', 24, 10);
			if (hint.item != null)
			{
				var icon:FlxSprite = UndertaleUI.item(986, writeY, hint.item, 2);
				words.add(icon);
				var name:String = node.keyItem == hint.item ? Items.keyInfo(hint.item).name : Items.info(hint.item).name;
				var label:FlxText = UndertaleUI.text(994 + icon.width, writeY + 4, 248 - icon.width, name, PALE, LEFT, 24);
				words.add(label);
				writeY += Std.int(Math.max(icon.height, label.textField.textHeight + 4)) + 10;
			}
			else if (tight) write(opens, 24, 6, PALE);
			else
			{
				write('OPENS', 24, 6, PALE);
				write(opens, 24, 10);
			}
			if (!tight) write('NEEDS', 24, 6, PALE);
			write((stars ? 'All the stars of ' : 'Beat ') + MapRoute.nameOf(node), 24, 6);
			if (stars && !tight) write('${key('ow_levels')}: see its stars', 24, 12, UndertaleUI.GRAY);
		}
	}

	/** Lo que falta para llegar al nodo elegido. */
	function whyClosed():String
	{
		if (node.id == 'lost-world') return 'The road behind the big castle is not open yet.';
		var way:Array<RouteStep> = MapRoute.find(hereWorld, hereNode, world, node.id);
		var last:RouteStep = way != null ? way[way.length - 1] : null;
		return MapRoute.lockText(last != null && last.lock != null ? last.lock : {kind: 'other'}) + '.';
	}

	function writeRoute()
	{
		write(titleOf(goalWorld, goal), 32, 2, UndertaleUI.YELLOW);
		write('${MapRoute.worldName(goalWorld)} · ${kindOf(goal)}', 24, 12, UndertaleUI.GRAY);
		rule(12);
		if (steps.length < 1)
		{
			write('YOU ARE HERE', 32, 6, PALE);
			return;
		}
		if (goal.id == 'lost-world' && Lambda.exists(steps, step -> step.lock != null))
		{
			write('The road behind the big castle is not open yet.', 24); // lo de Raymond no se cuenta aqui
			return;
		}
		write('HOW TO GET THERE', 24, 8, PALE);
		var said:Array<String> = MapRoute.describe(steps, titleOf(goalWorld, goal));
		if (beyond)
		{
			// de donde no se ha estado no se dice ni el nombre
			var next:String = steps[steps.length - 1].next;
			said.pop();
			if (next != null && said.length > 0) said[said.length - 1] = said[said.length - 1].replace('to ${MapRoute.worldName(next)}', 'to ???');
		}
		for (i => text in said) write('${i + 1}. $text', 24, 6);
		if (beyond) write(backend.GameLines.at('map_road'), 24, 6, PALE);
		if (!Lambda.exists(steps, step -> step.lock != null)) return;
		writeY += 6;
		rule(12);
		write('ROAD CLOSED', 32, 8, RED);
		var songs:Array<String> = MapRoute.songsToBeat(steps);
		if (songs.length < 1)
		{
			write(MapRoute.lockText(Lambda.find(steps, step -> step.lock != null).lock) + '.', 24);
			return;
		}
		write(songs.length == 1 ? '1 song to open it:' : '${songs.length} songs to open it:', 24, 6, PALE);
		var most:Int = songs.length > 7 ? 6 : songs.length;
		for (i in 0...most) write(songs[i], 24, 0);
		if (songs.length > most) write('and ${songs.length - most} more', 24, 0, UndertaleUI.GRAY);
	}

	// ------------------------------------------------------------------ las teclas
	/** Por dentro del mundo elegido, con el cursor en BF o en el primer nodo al que se llega. */
	function enter()
	{
		inside = true;
		var all:Array<OverworldNodeFile> = nodes();
		node = null;
		if (steps != null && goalWorld == world) node = goal;
		else if (world == hereWorld) node = Lambda.find(all, one -> one.id == hereNode);
		if (node == null) node = Lambda.find(all, one -> one.type == 'level' && route.reached(world, one));
		if (node == null) node = all[0];
	}

	function nodes():Array<OverworldNodeFile>
		return OverworldData.loadCached(world).nodes.filter(one -> one.type != 'empty' && route.known(world, one));

	/** ENTER sobre un nodo: como se llega. */
	function ask()
	{
		steps = MapRoute.find(hereWorld, hereNode, world, node.id);
		goalWorld = world;
		goal = node;
		hers = beyond = false;
	}

	/** Lo mas cercano en esa direccion, mejor cuanto mas de frente. */
	static function nearest<T>(all:Array<T>, from:Array<Float>, dx:Int, dy:Int, place:T->Array<Float>):T
	{
		var best:T = null;
		var bestScore:Float = Math.POSITIVE_INFINITY;
		for (one in all)
		{
			var at:Array<Float> = place(one);
			var ahead:Float = (at[0] - from[0]) * dx + (at[1] - from[1]) * dy;
			var aside:Float = Math.abs((at[0] - from[0]) * dy) + Math.abs((at[1] - from[1]) * dx);
			if (ahead < 2 || ahead * 3 < aside) continue;
			var score:Float = ahead + aside * 2;
			if (score >= bestScore) continue;
			bestScore = score;
			best = one;
		}
		return best;
	}

	function move(dx:Int, dy:Int)
	{
		if (inside)
		{
			var next:OverworldNodeFile = nearest(nodes(), nodeSpot(world, node), dx, dy, one -> nodeSpot(world, one));
			if (next == null) return;
			node = next;
		}
		else
		{
			function middle(name:String):Array<Float>
				return spot(name, pictures.get(name).width / 2, pictures.get(name).height / 2);
			var next:String = nearest(visited.concat(heard).filter(name -> name != world), middle(world), dx, dy, middle);
			if (next == null) return;
			world = next;
		}
		FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		refresh();
	}

	inline function wrong()
		FlxG.sound.play(Paths.sound('overworld/wrong'));

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// la pulsacion que lo abre llega tambien aqui, y lo cerraria
		if (opening)
		{
			opening = false;
			return;
		}
		if (waiting.length > 0)
		{
			if (controls.justPressed('ow_map') || controls.justPressed('ow_back')) leave();
			else paintSome();
			return;
		}
		if (controls.justPressed('ow_map')) leave();
		else if (controls.justPressed('ow_back')) back();
		else if (controls.justPressed('ow_accept')) accept();
		else if (controls.justPressed('ow_levels')) openList();
		else if (inside && controls.justPressed('ow_explore')) toggleFlag();
		else
		{
			var dx:Int = (controls.justPressed('ow_right') ? 1 : 0) - (controls.justPressed('ow_left') ? 1 : 0);
			var dy:Int = (controls.justPressed('ow_down') ? 1 : 0) - (controls.justPressed('ow_up') ? 1 : 0);
			if (dx != 0) move(dx, 0);
			else if (dy != 0) move(0, dy);
		}
	}

	function accept()
	{
		if (!inside)
		{
			if (!visited.contains(world) || nodes().length < 1)
			{
				wrong();
				return;
			}
			enter();
			FlxG.sound.play(Paths.sound('cards/equip'));
			look();
			return;
		}
		if (steps != null && node == goal) dropRoute();
		else
		{
			ask();
			if (steps == null)
			{
				wrong();
				return;
			}
		}
		FlxG.sound.play(Paths.sound('cards/equip'));
		refresh();
	}

	function back()
	{
		if (!inside && steps == null)
		{
			leave();
			return;
		}
		FlxG.sound.play(Paths.sound('overworld/back'));
		if (inside)
		{
			inside = false;
			look();
			return;
		}
		dropRoute();
		refresh();
	}

	/** Se quita la ruta; la de Raymond, para siempre. */
	function dropRoute()
	{
		steps = null;
		if (hers) backend.RaymondFinale.dropRoad();
		hers = beyond = false;
	}

	function leave()
	{
		FlxG.sound.play(Paths.sound('overworld/back'));
		close();
	}

	/** La lista de niveles de ese mundo; al cerrarla se vuelve aqui. */
	function openList()
	{
		if (!visited.contains(world))
		{
			wrong();
			return;
		}
		FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		var list:LevelListSubState = new LevelListSubState(cameras[0], world);
		persistentDraw = false;
		list.closeCallback = function()
		{
			persistentDraw = true;
			opening = true; // la tecla que la cierra no cierra tambien el mapa
		}
		openSubState(list);
	}

	/** Pone la banderita en el nodo elegido o, si ya esta ahi, la quita. */
	function toggleFlag()
	{
		var put = flag();
		FlxG.save.data.mapFlag = put != null && put.world == world && put.node == node.id ? null : {world: world, node: node.id};
		FlxG.save.flush();
		FlxG.sound.play(Paths.sound('cards/equip'));
		refresh();
	}
}
