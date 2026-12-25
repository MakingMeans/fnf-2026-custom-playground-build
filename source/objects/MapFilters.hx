package objects;

import backend.OverworldRegions;
import flixel.FlxBasic;
import flixel.math.FlxRandom;
import openfl.filters.ShaderFilter;
import shaders.MapFilterShader;

/** Un copo de la nieve de W3X: donde empieza (0 a 1), su fase y su tamano (0 a 2). */
typedef SnowFlake =
{
	var x:Float;
	var y:Float;
	var phase:Float;
	var size:Int;
}

/**
 * Los filtros del mapa (23/12/2026, aprobados en .claude/maquetas-filtros/): atardecer en W1X, niebla escarlata en W2X y nieve en W3X
 * (W8, sin filtro). Van segun el mundo en el que esta BF y, al explorar, segun el que se mira (24/12/2026, el usuario); al pasar de uno a otro
 * entran o salen en ~1 s. Solo tocan la ventana
 * del mapa (camGame), nunca el marco ni la cabecera. Con los shaders apagados en las opciones no hay filtro, como el mosaico.
 * En `over` (una camara encima de la del mapa, con su misma vista) van los copos y, con la niebla, BF otra vez, apenas tenido.
 */
class MapFilters extends FlxBasic
{
	static inline final FADE_TIME:Float = 1.1;
	static inline final SNOW_LOOP:Float = 4.8;

	/** Las fuerzas [atardecer, niebla, nieve] y el reloj: se quedan al cruzar de mundo, que rehace el mapa. */
	static var strength:Array<Float> = [0, 0, 0];
	static var clock:Float = 0;

	/** Al explorar: el centro de la ventana, en px del mapa. null: manda el mundo de BF. */
	public var look:Array<Float> = null;
	var world:String;
	/** Los nodos de cada mundo de la region, vistos desde este: el que se mira es el del nodo mas cercano. */
	var spots:Array<{world:String, x:Float, y:Float}> = [];
	var game:FlxCamera;
	var over:FlxCamera;
	var player:FlxSprite;
	var offset:Array<Float>;
	var shader:MapFilterShader;
	var filter:ShaderFilter;
	var ghost:FlxSprite;
	var flakes:Array<SnowFlake> = [];
	var flakeSprites:Array<FlxSprite> = [];
	var applied:Bool = false;
	/** El mapa esta usando los filtros de camGame para otra cosa (el mosaico de entrar): no se tocan. */
	public var locked:Bool = false;

	/** `walked`: se llega andando desde otro mundo de la region (la transicion se ve); si no, el filtro ya esta puesto. */
	public function new(world:String, game:FlxCamera, over:FlxCamera, player:FlxSprite, walked:Bool)
	{
		super();
		this.game = game;
		this.over = over;
		this.player = player;
		this.world = world;
		if (!walked) strength = targetOf(world);
		var region:OverworldRegion = OverworldRegions.of(world);
		offset = region == null ? [0, 0] : OverworldRegions.offsetOf(region, world);
		if (region != null)
		{
			addSpots(world, 0, 0);
			for (entry in OverworldRegions.neighbours(world)) addSpots(entry.world, entry.x, entry.y);
		}

		shader = new MapFilterShader();
		filter = new ShaderFilter(shader);
		ghost = new FlxSprite();
		ghost.cameras = [over];

		var random:FlxRandom = new FlxRandom(3);
		for (size => count in [130, 75, 30])
		{
			var sprite:FlxSprite = flakeSprite(size);
			flakeSprites.push(sprite);
			for (i in 0...count) flakes.push({x: random.float(), y: random.float(), phase: random.float(), size: size});
		}
		apply();
	}

	static function targetOf(world:String):Array<Float>
	{
		var name:String = world.startsWith('zz_') ? world.substr(3) : world;
		return [name == 'world1x' ? 1 : 0, name == 'world2x' ? 1 : 0, name == 'world3x' ? 1 : 0];
	}

	function addSpots(name:String, dx:Float, dy:Float)
	{
		var file:backend.OverworldData.OverworldFile = backend.OverworldData.loadCached(name);
		if (file != null) for (node in file.nodes) spots.push({world: name, x: node.x + dx, y: node.y + dy});
	}

	function lookedWorld():String
	{
		if (look == null || spots.length < 1) return world;
		var best:Float = Math.POSITIVE_INFINITY;
		var found:String = world;
		for (spot in spots)
		{
			var far:Float = (spot.x - look[0]) * (spot.x - look[0]) + (spot.y - look[1]) * (spot.y - look[1]);
			if (far >= best) continue;
			best = far;
			found = spot.world;
		}
		return found;
	}

	/** Un copo: un punto, un cuadrado de 2 o un rombo de 4. */
	function flakeSprite(size:Int):FlxSprite
	{
		var rows:Array<String> = [['#'], ['##', '##'], [' ## ', '####', '####', ' ## ']][size];
		var color:FlxColor = [0xFFD6E2F8, 0xFFEEF4FF, 0xFFFFFFFF][size];
		var sprite:FlxSprite = new FlxSprite().makeGraphic(rows[0].length, rows.length, FlxColor.TRANSPARENT, true);
		for (y => row in rows)
			for (x in 0...row.length)
				if (row.charAt(x) == '#') sprite.pixels.setPixel32(x, y, color);
		sprite.dirty = true;
		sprite.cameras = [over];
		return sprite;
	}

	public function mapFilter():ShaderFilter
		return strength[0] > 0 || strength[1] > 0 || strength[2] > 0 ? filter : null;

	function apply()
	{
		var on:Bool = mapFilter() != null;
		if (locked || on == applied) return;
		applied = on;
		game.filters = on ? [filter] : [];
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		clock += elapsed;
		var target:Array<Float> = targetOf(lookedWorld());
		for (i in 0...3)
		{
			var step:Float = elapsed / FADE_TIME;
			strength[i] = strength[i] < target[i] ? Math.min(target[i], strength[i] + step) : Math.max(target[i], strength[i] - step);
		}
		apply();
	}

	// se dibuja despues de que la camara del mapa haya seguido a BF: aqui ya se sabe donde mira
	override function draw()
	{
		over.zoom = game.zoom;
		over.scroll.copyFrom(game.scroll);
		if (mapFilter() == null || locked) return;

		shader.uSunset.value = [strength[0]];
		shader.uFog.value = [strength[1]];
		shader.uCold.value = [strength[2]];
		shader.uFrame.value = [Math.floor(clock / 0.08) % 3200];
		var viewW:Float = game.width / game.zoom;
		var viewH:Float = game.height / game.zoom;
		var left:Float = game.scroll.x + (game.width - viewW) / 2;
		var top:Float = game.scroll.y + (game.height - viewH) / 2;
		shader.uOrigin.value = [Math.round(left + offset[0]), Math.round(top + offset[1])];
		shader.uView.value = [viewW, viewH];
		shader.uBF.value = [Math.round(player.x + player.width / 2 + offset[0]), Math.round(player.y + player.height - 6 + offset[1])];

		if (strength[1] > 0 && player.visible) drawGhost(strength[1]);
		if (strength[2] > 0) drawSnow(left, top, viewW, viewH, strength[2]);
	}

	/** Con la niebla, BF va por encima de ella y apenas tenido, para no perderlo. */
	function drawGhost(t:Float)
	{
		ghost.frames = player.frames;
		ghost.clipRect = player.clipRect; // lo que el agua o una tuberia le tapan. Antes que el fotograma: en flixel, poner clipRect lo devuelve al 0
		ghost.frame = player.frame;
		ghost.antialiasing = player.antialiasing;
		ghost.setPosition(player.x, player.y);
		ghost.offset.copyFrom(player.offset);
		ghost.origin.copyFrom(player.origin);
		ghost.scale.copyFrom(player.scale);
		ghost.scrollFactor.copyFrom(player.scrollFactor);
		ghost.flipX = player.flipX;
		ghost.flipY = player.flipY;
		ghost.angle = player.angle;
		ghost.alpha = player.alpha * t;
		ghost.setColorTransform(0.88, 0.66, 0.66, ghost.alpha, 28, 4, 8);
		ghost.draw();
	}

	function drawSnow(left:Float, top:Float, viewW:Float, viewH:Float, t:Float)
	{
		var q:Float = (clock % SNOW_LOOP) / SNOW_LOOP;
		var tall:Float = viewH + 6;
		for (flake in flakes)
		{
			// vueltas en vertical y en horizontal de cada tamano, como en la maqueta
			var falls:Int = flake.size + 1;
			var drifts:Int = flake.size == 2 ? 2 : 1;
			var x:Float = flake.x * viewW - drifts * viewW * q + 4 * Math.sin(2 * Math.PI * (falls * q + flake.phase));
			var y:Float = (flake.y * tall + falls * tall * q) % tall - 3;
			x = ((x % viewW) + viewW) % viewW;
			var sprite:FlxSprite = flakeSprites[flake.size];
			sprite.setPosition(Math.floor(left + x), Math.floor(top + y));
			sprite.alpha = t;
			sprite.draw();
		}
	}

	override function destroy()
	{
		for (sprite in flakeSprites) sprite.destroy();
		ghost.destroy();
		super.destroy();
	}
}
