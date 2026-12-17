package backend;

import backend.OverworldData;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxFrame.FlxFrameAngle;
import openfl.display.BitmapData;
import openfl.geom.Point;

/**
 * Lo que hay bajo cada pixel del mapa, segun el color del terreno (los tiles sueltos de la capa TILES):
 * suelo (hierba, arena...), acantilado (marron, el "color piel" de los riscos de SMW) o nada (agua o
 * aire: transparente o azul). El contorno negro es la raya entre dos cosas y cuenta como lo de al lado.
 *
 * Las carreteras lo usan para ponerse solas: franja beis sobre el suelo, escalera sobre el acantilado y,
 * sobre el agua, la lava o el aire, puntitos (a nado) o un puente de SMW (OverworldState.buildRoadPieces). Sobre un
 * puente de tablones pintado en el terreno (BRIDGE, mapas viejos) no ponen nada. BF anda, trepa o nada segun lo que
 * pisa (en los puentes, anda).
 */
class OverworldTerrain
{
	public static inline final NONE:Int = 0;
	public static inline final GROUND:Int = 1;
	public static inline final CLIFF:Int = 2;
	/** Contorno (negro) o espuma: no decide nada por si mismo. */
	public static inline final EDGE:Int = 3;
	/** Puente de tablones dibujado en el terreno: se anda por el como por el suelo, pero sin franja beis encima. */
	public static inline final BRIDGE:Int = 4;
	/** Algo por lo que se trepa ya dibujado en el terreno (la enredadera de W12): tampoco se pinta nada encima. */
	public static inline final VINE:Int = 5;

	/** Donde los caminos no necesitan puente ni escalera: el suelo y lo que ya viene dibujado para pasar. */
	public static inline function isPlain(kind:Int):Bool
		return kind == GROUND || kind == BRIDGE || kind == VINE;

	var bitmap:BitmapData;
	/** Los colores propios del mundo (OverworldFile.terrain), o null: entonces manda la regla general (classify). */
	var cliffs:Array<Int> = null;
	var edges:Array<Int> = null;
	var zones:Array<OverworldTerrainZone> = null;
	var left:Int = 0;
	var top:Int = 0;
	var width:Int = 0;
	var height:Int = 0;

	/**
	 * El suelo que sale del mar al abrirse un camino (decorados `opensWith` de `depth: 'ground'`): cuenta como terreno aunque
	 * todavia no se vea, porque hasta entonces los caminos que lo pisan estan cerrados.
	 */
	public var rising:OverworldTerrain = null;

	/** Guardado entre pantallas (OverworldState.paintedTerrain): quien lo use no lo destruye. */
	public var shared:Bool = false;
	var graphic:FlxGraphic = null;

	/** El terreno entero como un solo sprite, en su sitio. Solo para los `shared`: su imagen no se libera con el sprite. */
	public function toSprite():FlxSprite
	{
		if (graphic == null)
		{
			graphic = FlxGraphic.fromBitmapData(bitmap, false, null, false);
			graphic.persist = true;
		}
		var spr:FlxSprite = new FlxSprite(left, top);
		spr.loadGraphic(graphic);
		spr.antialiasing = false;
		return spr;
	}

	/** Pinta los sprites del terreno (en su orden de dibujo) en un solo mapa de pixeles. `colors`: los del mundo. */
	public function new(sprites:Array<FlxSprite>, ?colors:OverworldTerrainColors)
	{
		if (colors != null) zones = colors.zones;
		if (colors != null && colors.cliffs != null)
		{
			cliffs = [for (c in colors.cliffs) Std.parseInt('0x$c')];
			edges = colors.edges == null ? [] : [for (c in colors.edges) Std.parseInt('0x$c')];
		}
		var minX:Float = Math.POSITIVE_INFINITY;
		var minY:Float = Math.POSITIVE_INFINITY;
		var maxX:Float = Math.NEGATIVE_INFINITY;
		var maxY:Float = Math.NEGATIVE_INFINITY;
		var usable:Array<FlxSprite> = [];
		for (spr in sprites)
		{
			if (spr == null || spr.frame == null || spr.frame.angle != FlxFrameAngle.ANGLE_0) continue;
			if (spr.frame.parent == null || spr.frame.parent.bitmap == null || spr.frame.parent.bitmap.image == null) continue; // solo en la grafica: no se puede leer
			usable.push(spr);
			minX = Math.min(minX, Math.floor(spr.x));
			minY = Math.min(minY, Math.floor(spr.y));
			maxX = Math.max(maxX, spr.x + spr.frameWidth);
			maxY = Math.max(maxY, spr.y + spr.frameHeight);
		}
		if (usable.length < 1) return;

		left = Std.int(minX);
		top = Std.int(minY);
		width = Std.int(Math.ceil(maxX - minX));
		height = Std.int(Math.ceil(maxY - minY));
		bitmap = new BitmapData(width, height, true, 0);
		var point:Point = new Point();
		for (spr in usable)
		{
			point.setTo(Math.floor(spr.x) - left, Math.floor(spr.y) - top);
			if (spr.flipX || spr.flipY) spr.frame.paintRotatedAndFlipped(bitmap, point, FlxFrameAngle.ANGLE_0, spr.flipX, spr.flipY, true);
			else spr.frame.paint(bitmap, point, true);
		}
	}

	/** No hay terreno pintado (un mapa sin tiles): quien lo use hace como antes. */
	public var empty(get, never):Bool;

	inline function get_empty():Bool
		return bitmap == null;

	/** El tipo de un color en este mundo. */
	function kindOf(argb:Int):Int
	{
		if (cliffs == null) return classify(argb);
		if (((argb >>> 24) & 0xFF) < 0x80) return NONE;
		var rgb:Int = argb & 0xFFFFFF;
		if (edges.contains(rgb)) return EDGE;
		return cliffs.contains(rgb) ? CLIFF : GROUND;
	}

	/** Lo que hay en ese pixel tal cual (NONE, GROUND, CLIFF, EDGE, BRIDGE o VINE). */
	public function rawAt(x:Float, y:Float):Int
	{
		var kind:Int = ownAt(x, y);
		return kind == NONE && rising != null ? rising.rawAt(x, y) : kind;
	}

	function ownAt(x:Float, y:Float):Int
	{
		if (bitmap == null) return NONE;
		var px:Int = Math.floor(x) - left;
		var py:Int = Math.floor(y) - top;
		if (px < 0 || py < 0 || px >= width || py >= height) return NONE;
		if (zones != null)
			for (zone in zones)
				if (x >= zone.x && y >= zone.y && x < zone.x + zone.w && y < zone.y + zone.h) return zone.kind == 'vine' ? VINE : BRIDGE;
		return kindOf(bitmap.getPixel32(px, py));
	}

	/** Como rawAt, pero un pixel de contorno toma lo que mas haya a su alrededor (hasta 2 px). */
	public function kindAt(x:Float, y:Float):Int
	{
		var kind:Int = rawAt(x, y);
		if (kind != EDGE) return kind;

		var counts:Array<Int> = [0, 0, 0, 0, 0, 0];
		for (radius in 1...3)
		{
			for (offset in [[radius, 0], [-radius, 0], [0, radius], [0, -radius]])
			{
				var other:Int = rawAt(x + offset[0], y + offset[1]);
				if (other != EDGE) counts[other]++;
			}
			if (counts[NONE] + counts[GROUND] + counts[CLIFF] + counts[BRIDGE] + counts[VINE] > 0) break;
		}
		if (counts[BRIDGE] > 0 && counts[BRIDGE] >= counts[GROUND] && counts[BRIDGE] >= counts[CLIFF] && counts[BRIDGE] >= counts[NONE])
			return BRIDGE;
		if (counts[VINE] > 0 && counts[VINE] >= counts[GROUND] && counts[VINE] >= counts[NONE]) return VINE;
		if (counts[CLIFF] > counts[GROUND] && counts[CLIFF] >= counts[NONE]) return CLIFF;
		if (counts[GROUND] >= counts[NONE] && counts[GROUND] > 0) return GROUND;
		return counts[NONE] > 0 ? NONE : GROUND;
	}

	/**
	 * El tipo de un color: transparente o azul = NONE; marron (rojo > verde > azul, bien separados) =
	 * CLIFF; casi negro, casi blanco (espuma) y la onda verde de la espuma de SMW = EDGE; lo demas, GROUND.
	 */
	/**
	 * Colores de las paletas de los mundos 3 a 7 (tools/world_kit.py, PALETTES) que la regla general clasificaria mal:
	 * suelos azulados o grises de la cueva y la fortaleza, la banda morada de la nieve (parecen agua) y los riscos
	 * morados, grises y de ceniza (no son marrones). Si se cambia una paleta alli, hay que cambiarla aqui.
	 */
	static final GROUND_COLORS:Array<Int> = [
		0x8078D0, // nieve: banda de la costa
		0x88B8C0, 0x31475F, 0x607890, 0x7088A8, // cueva: suelo, bandas y motitas
		0x60788F, 0x304860, 0x486078, 0x88A0B0, // fortaleza: suelo, bandas y motitas
		0xD88868, 0xB86848, 0x984828, // mundo principal (hub de Mario's Madness): suelo rojizo y sus marcas
	];
	/** La madera de los puentes de tablones que pintaba tools/world_kit.py (ya no lo usa ningun mundo; se queda por si
	 * un mapa viejo o uno pintado a mano la lleva). */
	static final BRIDGE_COLORS:Array<Int> = [0xE8A868, 0xD08848, 0xC47C40, 0xB06830, 0x784820];
	static final CLIFF_COLORS:Array<Int> = [
		0xA088C8, 0x8870B8, // nieve
		0x586880, 0x405068, // cueva
		0x505870, 0x384058, // fortaleza
		0x686070, 0x484050, // ceniza (lava)
		0x786848, // mundo principal: la pared de la meseta
	];

	public static function classify(argb:Int):Int
	{
		var a:Int = (argb >>> 24) & 0xFF;
		if (a < 0x80) return NONE;
		var rgb:Int = argb & 0xFFFFFF;
		if (BRIDGE_COLORS.contains(rgb)) return BRIDGE;
		if (CLIFF_COLORS.contains(rgb)) return CLIFF;
		if (GROUND_COLORS.contains(rgb)) return GROUND;
		var r:Int = (argb >> 16) & 0xFF;
		var g:Int = (argb >> 8) & 0xFF;
		var b:Int = argb & 0xFF;
		if (r < 48 && g < 48 && b < 48) return EDGE;
		if (r > 224 && g > 224 && b > 224) return EDGE;
		if (r == 64 && g == 208 && b == 33) return EDGE; // la onda de la espuma (un verde casi como la hierba)
		if (b > r + 30 && b > g) return NONE; // agua
		if (r > g && g > b && r - g >= 40 && g - b >= 30) return CLIFF;
		return GROUND;
	}

	/**
	 * Lo que hay bajo cada punto de una lista (a 1 px uno de otro), sin contornos: un contorno toma lo de
	 * antes (o lo de despues, al principio), y los tramos de 1-2 puntos entre dos iguales se igualan
	 * (rayitas sueltas del dibujo).
	 */
	public function kindsAlong(samples:Array<Array<Float>>):Array<Int>
	{
		var kinds:Array<Int> = [for (s in samples) kindAt(s[0], s[1])];
		var last:Int = -1;
		for (i in 0...kinds.length)
		{
			if (kinds[i] == EDGE) kinds[i] = last;
			else last = kinds[i];
		}
		var next:Int = GROUND;
		var i:Int = kinds.length - 1;
		while (i >= 0)
		{
			if (kinds[i] < 0) kinds[i] = next;
			else next = kinds[i];
			i--;
		}

		var start:Int = 0;
		while (start < kinds.length)
		{
			var end:Int = start;
			while (end + 1 < kinds.length && kinds[end + 1] == kinds[start]) end++;
			var length:Int = end - start + 1;
			if (length <= 2 && start > 0 && end < kinds.length - 1 && kinds[start - 1] == kinds[end + 1])
				for (k in start...end + 1) kinds[k] = kinds[start - 1];
			start = end + 1;
		}
		return kinds;
	}

	/**
	 * La pared que cruzan estos puntos es de piedra gris (o fria: cueva, fortaleza, ceniza, nieve) y no marron (tierra,
	 * desierto, bosque): se mira el color de lo que es acantilado bajo ellos (y a 4 px a cada lado). En la de piedra la
	 * escalera son agarres; en la marron, largueros y peldanos (07/12/2026).
	 */
	public function isStoneCliff(points:Array<Array<Float>>):Bool
	{
		if (bitmap == null) return false;
		var warm:Int = 0;
		var cold:Int = 0;
		for (p in points)
			for (dx in [-4, 0, 4])
			{
				var px:Int = Math.floor(p[0] + dx) - left;
				var py:Int = Math.floor(p[1]) - top;
				if (px < 0 || py < 0 || px >= width || py >= height) continue;
				var argb:Int = bitmap.getPixel32(px, py);
				if (kindOf(argb) != CLIFF) continue;
				var r:Int = (argb >> 16) & 0xFF;
				var b:Int = argb & 0xFF;
				if (r - b >= 24) warm++;
				else cold++;
			}
		return cold > warm;
	}

	public function destroy()
	{
		if (rising != null) rising.destroy();
		rising = null;
		if (graphic != null) graphic.destroy();
		graphic = null;
		if (bitmap != null) bitmap.dispose();
		bitmap = null;
	}
}
