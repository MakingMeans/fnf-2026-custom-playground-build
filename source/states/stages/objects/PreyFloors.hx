package states.stages.objects;

/**
 * Los suelos de Prey (Vs Sonic.exe): la altura de la pista en cada punto de cada variante
 * (images/prey/floor-variants/N/floor1). En el mod lo sabia la clase SongFloors, compilada en su exe y sin datos
 * legibles; aqui sale de data/prey/floors.json, que tools/ports/prey.py DEDUCE de los pixeles de cada imagen
 * (sigue la banda de la pista y aplana los adornos que lleva encima).
 * Todo va en pixeles de textura (en el mundo, x6). Nivel n = fila levelRow - levelStep * n (416 - 64 n).
 *  - surfaceRow: fila de la superficie en una x (perfil por puntos, interpolado: las rampas suben poco a poco).
 *  - levelAt: el nivel si la x esta en un tramo llano a mas de `margin` de sus bordes; si no, NaN (rampa o borde).
 *  - clear: tramos sin adornos encima donde caben pinchos.
 */
class PreyFloors
{
	public var count(default, null):Int = 0;
	public var levelRow(default, null):Float = 416;
	public var levelStep(default, null):Float = 64;
	var floors:Map<Int, PreyFloorData> = new Map<Int, PreyFloorData>();

	public function new(path:String)
	{
		if (!Paths.fileExists(path, openfl.utils.AssetType.TEXT))
		{
			trace('prey: falta $path (tools/ports/prey.py): la pista queda plana');
			return;
		}
		var json:Dynamic = haxe.Json.parse(Paths.getTextFromFile(path));
		if (json.levelRow != null) levelRow = json.levelRow;
		if (json.levelStep != null) levelStep = json.levelStep;
		var list:Array<Dynamic> = json.floors;
		for (entry in list)
		{
			var data:PreyFloorData = {width: 0, xs: [], rows: [], flats: [], clear: []};
			data.width = entry.width;
			var profile:Array<Dynamic> = entry.profile;
			for (point in profile)
			{
				var x:Float = point[0];
				var row:Float = point[1];
				data.xs.push(x);
				data.rows.push(row);
			}
			var flats:Array<Dynamic> = entry.flats;
			for (flat in flats)
			{
				var x0:Float = flat[0];
				var x1:Float = flat[1];
				var level:Float = flat[2];
				data.flats.push([x0, x1, level]);
			}
			var clear:Array<Dynamic> = entry.clear;
			for (span in clear)
			{
				var x0:Float = span[0];
				var x1:Float = span[1];
				data.clear.push([x0, x1]);
			}
			var id:Int = entry.id;
			floors.set(id, data);
			if (id > count) count = id;
		}
	}

	public function exists(id:Int):Bool
		return floors.exists(id);

	/** Fila de la superficie de la pista en la columna `tex` del suelo `id` (sin datos: el nivel 0). */
	public function surfaceRow(id:Int, tex:Float):Float
	{
		var data:PreyFloorData = floors.get(id);
		if (data == null || data.xs.length == 0) return levelRow;
		var xs:Array<Float> = data.xs;
		if (tex <= xs[0]) return data.rows[0];
		var last:Int = xs.length - 1;
		if (tex >= xs[last]) return data.rows[last];
		// busqueda binaria del tramo [xs[lo], xs[lo + 1]]
		var lo:Int = 0;
		var hi:Int = last;
		while (hi - lo > 1)
		{
			var mid:Int = (lo + hi) >> 1;
			if (xs[mid] <= tex) lo = mid;
			else hi = mid;
		}
		var span:Float = xs[hi] - xs[lo];
		if (span <= 0) return data.rows[hi];
		return data.rows[lo] + (data.rows[hi] - data.rows[lo]) * (tex - xs[lo]) / span;
	}

	/** El nivel del tramo llano que contiene `tex` con `margin` de sobra a cada lado; NaN si no hay. */
	public function levelAt(id:Int, tex:Float, margin:Float):Float
	{
		var data:PreyFloorData = floors.get(id);
		if (data == null) return 0;
		var index:Int = flatAt(id, tex, margin);
		return index >= 0 ? data.flats[index][2] : Math.NaN;
	}

	/** Indice del tramo llano que contiene `tex` con `margin` de sobra a cada lado; -1 si no hay (o sin datos). */
	public function flatAt(id:Int, tex:Float, margin:Float):Int
	{
		var data:PreyFloorData = floors.get(id);
		if (data == null) return -1;
		for (i => flat in data.flats)
		{
			// un tramo que toca el borde de la imagen sigue en el suelo de al lado (todos empiezan y acaban en el 0)
			var left:Float = flat[0] <= 0 ? flat[0] : flat[0] + margin;
			var right:Float = flat[1] >= data.width - 1 ? flat[1] + 1 : flat[1] - margin;
			if (tex >= left && tex <= right) return i;
		}
		return -1;
	}

	/** Fila de un nivel. */
	public inline function rowOfLevel(level:Float):Float
		return levelRow - levelStep * level;

	public function clear(id:Int):Array<Array<Float>>
	{
		var data:PreyFloorData = floors.get(id);
		return data != null ? data.clear : [];
	}
}

typedef PreyFloorData = {
	var width:Int;
	var xs:Array<Float>;
	var rows:Array<Float>;
	var flats:Array<Array<Float>>;
	var clear:Array<Array<Float>>;
}
