package backend;

/** Un mundo dentro de una region: en que punto de ella (en pixeles) cae su (0, 0). */
typedef OverworldRegionWorld =
{
	var world:String;
	var x:Float;
	var y:Float;
}

/** Varios mundos que comparten el mismo mar: se ven juntos y la camara puede recorrerlos todos. */
typedef OverworldRegion =
{
	var name:String;
	var width:Float;
	var height:Float;
	var worlds:Array<OverworldRegionWorld>;
}

/**
 * Las regiones del mapa (13/12/2026): mundos que siguen siendo archivos aparte, cada uno con su progreso, pero que
 * estan en el mismo mar. El mapa principal son W1, W2, W6, W7, W8, W1X, W2X y W3X: desde cualquiera se ven los demas
 * (OverworldState los dibuja en su sitio) y con el modo explorar se recorren todos. Entre dos mundos de la misma
 * region unidos por una salida se pasa andando, sin transicion.
 * Se definen en assets/shared/data/overworld_regions.json.
 */
class OverworldRegions
{
	public static inline final FILE:String = 'data/overworld_regions.json';
	/** Prefijo de las copias de prueba de un mundo (tools/world_preview.py): ocupan el sitio del mundo de verdad. */
	static inline final COPY_PREFIX:String = 'zz_';

	static var regions:Array<OverworldRegion> = null;

	/** Olvida el archivo leido (OverworldData.clearWorldCache). */
	public static function clearCache()
		regions = null;

	static function all():Array<OverworldRegion>
	{
		if (regions != null) return regions;
		regions = [];
		var raw:String = Paths.fileExists(FILE, TEXT) ? Paths.getTextFromFile(FILE) : null;
		if (raw == null || raw.trim().length < 1) return regions;
		try
		{
			var data:Dynamic = tjson.TJSON.parse(raw);
			for (name in Reflect.fields(data))
			{
				var region:Dynamic = Reflect.field(data, name);
				var worlds:Array<Dynamic> = region.worlds;
				if (worlds == null || region.width == null || region.height == null) continue;
				regions.push({
					name: name,
					width: region.width,
					height: region.height,
					worlds: [for (entry in worlds) {world: entry.world, x: entry.x, y: entry.y}]
				});
			}
		}
		catch (e:Dynamic) trace('OverworldRegions: error en $FILE -> $e');
		return regions;
	}

	/** El nombre con el que un mundo sale en las regiones (el de verdad, si es una copia de prueba). */
	static function realName(world:String):String
		return world != null && world.startsWith(COPY_PREFIX) ? world.substr(COPY_PREFIX.length) : world;

	/** La region de un mundo, o null si va aparte. */
	public static function of(world:String):OverworldRegion
	{
		if (world == null) return null;
		var name:String = realName(world);
		return Lambda.find(all(), r -> Lambda.exists(r.worlds, w -> w.world == name));
	}

	/** Donde cae el (0, 0) de un mundo en su region: [x, y]. */
	public static function offsetOf(region:OverworldRegion, world:String):Array<Float>
	{
		var name:String = realName(world);
		var entry:OverworldRegionWorld = region == null ? null : Lambda.find(region.worlds, w -> w.world == name);
		return entry == null ? [0, 0] : [entry.x, entry.y];
	}

	/** Los demas mundos de la region de `world` que existen: nombre y sitio visto desde `world`. */
	public static function neighbours(world:String):Array<OverworldRegionWorld>
	{
		var region:OverworldRegion = of(world);
		if (region == null) return [];
		var here:Array<Float> = offsetOf(region, world);
		var copy:Bool = world != realName(world);
		var result:Array<OverworldRegionWorld> = [];
		for (entry in region.worlds)
		{
			if (entry.world == realName(world)) continue;
			// desde una copia de prueba se ven las copias de los demas, si las hay
			var name:String = copy && OverworldData.exists(COPY_PREFIX + entry.world) ? COPY_PREFIX + entry.world : entry.world;
			if (OverworldData.exists(name)) result.push({world: name, x: entry.x - here[0], y: entry.y - here[1]});
		}
		return result;
	}

	public static function same(a:String, b:String):Bool
	{
		var region:OverworldRegion = of(a);
		return region != null && a != b && region == of(b);
	}

	/** Toda la region vista desde un mundo suyo: [x, y, ancho, alto], o null si el mundo va aparte. */
	public static function area(world:String):Array<Float>
	{
		var region:OverworldRegion = of(world);
		if (region == null) return null;
		var here:Array<Float> = offsetOf(region, world);
		return [-here[0], -here[1], region.width, region.height];
	}
}
