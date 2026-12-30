package objects.map;

import backend.MapRoute;
import backend.OverworldData;
import backend.OverworldRegions;
import backend.OverworldTerrain;
import flixel.graphics.frames.FlxFrame.FlxFrameAngle;
import flixel.group.FlxGroup.FlxTypedGroup;
import haxe.io.Bytes;
import objects.events.WorldFire;
import openfl.display.BitmapData;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import states.OverworldState;

/**
 * Un mundo pintado en una imagen para el mapa (25/12/2026, docs/specs/world-map.md): el mismo dibujo que en el juego, con los caminos abiertos y los
 * nodos a los que se llega. Ademas, donde hay tierra (`land`) y que se ha visto (`clear`): sobre la tierra sin ver van las nubes (MapFog).
 */
@:access(states.OverworldState)
class WorldPicture
{
	/** Lo que se ve alrededor de lo andado, en px de mapa. */
	static inline final SIGHT:Int = 30;
	/** Aire alrededor al pintar: hay decorados que asoman por fuera. */
	static inline final MARGIN:Int = 96;

	public final width:Int;
	public final height:Int;
	/** Los pixeles, ARGB, por filas. */
	public final pixels:openfl.Vector<UInt>;
	public final land:Bytes;
	public final clear:Bytes;

	public function new(world:String, route:MapRoute)
	{
		var file:OverworldFile = OverworldData.loadCached(world);
		var size:Array<Int> = sizeOf(file);
		width = size[0];
		height = size[1];

		var canvas:BitmapData = new BitmapData(width + MARGIN * 2, height + MARGIN * 2, true, 0);
		var lines:Array<Array<Array<Float>>> = paintWorld(canvas, world, file, route);
		pixels = canvas.getVector(new Rectangle(MARGIN, MARGIN, width, height));
		canvas.dispose();

		var solid:Bytes = Bytes.alloc(width * height);
		for (i in 0...width * height) if ((pixels[i] >>> 24) > 0) solid.set(i, 1);
		land = grow(solid, width, height, 3);
		clear = Bytes.alloc(width * height);
		if (!OverworldData.isWorldVisited(world)) return;
		if (route.complete(world))
		{
			clear.fill(0, clear.length, 1);
			return;
		}
		for (line in lines)
			for (i in 0...line.length) if (i % 4 == 0 || i == line.length - 1) look(line[i][0], line[i][1]);
		for (node in file.nodes) if (route.reached(world, node)) look(node.x, node.y);
	}

	/** Lo que decide como se pinta (caminos, nodos, decorados que salen o se van): mientras no cambie, vale el dibujo de antes. */
	public static function signature(world:String, route:MapRoute):String
	{
		var file:OverworldFile = OverworldData.loadCached(world);
		var out:StringBuf = new StringBuf();
		inline function bit(value:Bool) out.add(value ? '1' : '0');
		bit(OverworldData.isWorldVisited(world));
		bit(route.complete(world));
		bit(WorldFire.asleep(world));
		bit(backend.TaskKiller.moved()); // su tienda de Iron Blue, cerrada
		for (node in file.nodes)
		{
			bit(route.reached(world, node));
			bit(OverworldData.isCompleted(world, node.id));
			bit(OverworldData.isUnlocked(world, file, node));
			if (node.type == 'exit') bit(OverworldState.exitBackOpen(world, node));
		}
		for (pth in file.paths) bit(OverworldState.pathOpen(world, file, pth));
		for (spr in file.sprites) if (spr.closesWith != null && spr.closesWith.length > 0) bit(OverworldState.decorGone(world, spr));
		return out.toString();
	}

	/** Lo que ocupa: la pantalla fija del mundo o, si no, hasta el ultimo nodo o decorado. */
	public static function sizeOf(file:OverworldFile):Array<Int>
	{
		if (file.camera != null && file.camera.length > 3) return [Std.int(file.camera[2]), Std.int(file.camera[3])];
		var right:Float = 0;
		var bottom:Float = 0;
		for (node in file.nodes)
		{
			right = Math.max(right, node.x);
			bottom = Math.max(bottom, node.y);
		}
		for (spr in file.sprites)
		{
			right = Math.max(right, spr.x);
			bottom = Math.max(bottom, spr.y);
		}
		return [Std.int(right) + 16, Std.int(bottom) + 16];
	}

	/** Descubre un circulo alrededor de ese punto. */
	function look(x:Float, y:Float)
	{
		var cx:Int = Math.round(x);
		var cy:Int = Math.round(y);
		for (dy in -SIGHT...SIGHT + 1)
		{
			var py:Int = cy + dy;
			if (py < 0 || py >= height) continue;
			var half:Int = Std.int(Math.sqrt(SIGHT * SIGHT - dy * dy));
			var from:Int = Std.int(Math.max(0, cx - half));
			var to:Int = Std.int(Math.min(width - 1, cx + half));
			if (to >= from) clear.fill(py * width + from, to - from + 1, 1);
		}
	}

	/** El rectangulo de su tierra, sin el mar de alrededor. */
	public function shore():Rectangle
	{
		var left:Int = width, top:Int = height, right:Int = 0, bottom:Int = 0;
		for (y in 0...height)
			for (x in 0...width)
			{
				if (land.get(y * width + x) < 1) continue;
				if (x < left) left = x;
				if (x >= right) right = x + 1;
				if (y < top) top = y;
				if (y >= bottom) bottom = y + 1;
			}
		return right > left ? new Rectangle(left, top, right - left, bottom - top) : new Rectangle(0, 0, width, height);
	}

	/** Agranda una mascara `r` px por cada lado. */
	static function grow(mask:Bytes, w:Int, h:Int, r:Int):Bytes
	{
		var wide:Bytes = Bytes.alloc(w * h);
		for (y in 0...h)
			for (x in 0...w)
				if (mask.get(y * w + x) > 0)
					for (px in Std.int(Math.max(0, x - r))...Std.int(Math.min(w, x + r + 1))) wide.set(y * w + px, 1);
		var out:Bytes = Bytes.alloc(w * h);
		for (y in 0...h)
			for (x in 0...w)
				if (wide.get(y * w + x) > 0)
					for (py in Std.int(Math.max(0, y - r))...Std.int(Math.min(h, y + r + 1))) out.set(py * w + x, 1);
		return out;
	}

	// ------------------------------------------------------------------ pintarlo
	/** Pinta el mundo como lo monta OverworldState y devuelve las lineas de los caminos andados. */
	static function paintWorld(canvas:BitmapData, world:String, file:OverworldFile, route:MapRoute):Array<Array<Array<Float>>>
	{
		var ground:FlxTypedGroup<FlxSprite> = new FlxTypedGroup<FlxSprite>();
		var front:FlxTypedGroup<FlxSprite> = new FlxTypedGroup<FlxSprite>();
		var items:Array<FlxSprite> = [];
		var keys:Map<FlxSprite, Float> = new Map<FlxSprite, Float>();
		var land:OverworldTerrain = OverworldState.buildLand(world, file, ground, front, items, keys);
		var lines:Array<Array<Array<Float>>> = [];
		var cold:Bool = WorldFire.asleep(world);

		for (pth in file.paths)
		{
			var a:OverworldNodeFile = OverworldData.findNode(file, pth.a);
			var b:OverworldNodeFile = OverworldData.findNode(file, pth.b);
			if (a == null || b == null || !OverworldState.pathOpen(world, file, pth) || (!route.reached(world, a) && !route.reached(world, b))) continue;
			if (objects.events.GasterArrives.hides(world, pth)) continue;
			var exit:OverworldNodeFile = a.type == 'exit' ? a : (b.type == 'exit' ? b : null);
			if (exit != null && OverworldRegions.same(world, exit.world) && !OverworldState.exitBackOpen(world, exit)) continue;
			lines.push(OverworldState.sampleLine(OverworldState.buildLine(pth, a, b)));
			if (pth.road)
			{
				var ends:Array<Bool> = [OverworldState.nodeOnBridgeH(file, a, land), OverworldState.nodeOnBridgeH(file, b, land)];
				for (piece in OverworldState.buildRoadPieces(pth, a, b, null, land, ends, null, file.roads))
				{
					items.push(piece);
					keys.set(piece, OverworldState.roadKey(piece));
				}
			}
			else if (pth.dots != null && pth.dots.length > 0)
				for (point in OverworldState.getDotPositions(pth, a, b))
				{
					var dot:FlxSprite = OverworldState.buildSprite(pth.dots, pth.dotAnim, 6);
					dot.setPosition(point[0] - dot.width * 0.5, point[1] - dot.height * 0.5);
					items.push(dot);
					keys.set(dot, -1);
				}
		}

		var rocks = OverworldState.findPathRocks(world, file, land, null);
		for (node in file.nodes)
		{
			if (node.image == null || node.image.length < 1 || !route.reached(world, node)) continue;
			var done:Bool = node.animDone != null && node.animDone.length > 0
				&& (OverworldState.showsWhenOpen(node) ? OverworldState.keyedOpen(world, file, node, null) : OverworldData.isCompleted(world, node.id))
				&& !backend.TaskKiller.left(node.shop);
			var spr:FlxSprite = OverworldState.buildSprite(node.image, done ? node.animDone : node.anim, node.fps);
			OverworldState.placeNodeSprite(spr, node);
			if (cold && WorldFire.isCastle(world, node)) WorldFire.lightCastle(spr, node, false);
			items.push(spr);
			keys.set(spr, OverworldData.isOverlayNodeImage(node.image) ? OverworldState.OVERLAY_KEY : spr.y + spr.height + OverworldState.NODE_BIAS);
			for (rock in rocks) if (rock.node == node) rock.nodeKey = keys.get(spr);
		}
		for (rock in rocks)
		{
			var spr:FlxSprite = OverworldState.rockSprite(file, rock);
			items.push(spr);
			keys.set(spr, OverworldState.rockKey(rock, spr));
		}
		if (!land.shared) land.destroy();
		if (cold) // W13, antes del incendio
		{
			ground.add(WorldFire.coldGround());
			items = items.filter(spr -> !WorldFire.isFire(spr));
			for (spr in items) if (WorldFire.isStatue(spr)) WorldFire.lightStatue(spr, false);
		}

		haxe.ds.ArraySort.sort(items, (a, b) -> keys.get(a) < keys.get(b) ? -1 : (keys.get(a) > keys.get(b) ? 1 : 0));
		for (list in [ground.members, items, front.members])
			for (spr in list)
			{
				if (spr == null) continue;
				paint(canvas, spr);
				spr.destroy();
			}
		return lines;
	}

	static function paint(canvas:BitmapData, spr:FlxSprite)
	{
		if (spr.frame == null || spr.alpha <= 0) return;
		var at:Point = new Point(Math.round(spr.x) + MARGIN, Math.round(spr.y) + MARGIN);
		var plain:Bool = spr.scale.x == 1 && spr.scale.y == 1 && spr.alpha == 1;
		var target:BitmapData = plain ? canvas : new BitmapData(spr.frameWidth, spr.frameHeight, true, 0);
		var where:Point = plain ? at : new Point();
		if (plain && (at.x < 0 || at.y < 0 || at.x >= canvas.width || at.y >= canvas.height)) return;
		if (spr.flipX || spr.flipY) spr.frame.paintRotatedAndFlipped(target, where, FlxFrameAngle.ANGLE_0, spr.flipX, spr.flipY, true);
		else spr.frame.paint(target, where, true);
		if (plain) return;
		var matrix:Matrix = new Matrix(spr.scale.x, 0, 0, spr.scale.y, at.x, at.y);
		canvas.draw(target, matrix, new openfl.geom.ColorTransform(1, 1, 1, spr.alpha));
		target.dispose();
	}
}
