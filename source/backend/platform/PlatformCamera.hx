package backend.platform;

/** Lo que la camara necesita saber de BF en cada paso, en pixeles del mundo: su centro y sus pies, ya con las piezas en su sitio exacto (sin redondear). */
typedef PlatformEye =
{
	var x:Float;
	var feet:Float;
}

/**
 * La camara de los niveles de plataformas. **BF, siempre en el centro** (el, 26/12/2026: «innegociable»; docs/specs/platforming.md): de lado, clavado; de arriba abajo,
 * con un pelo de retraso (`FOLLOW`) para que un salto no arranque de golpe, y nunca a mas de `SLACK` pixeles. **Solo cerca de los bordes del nivel se para** (el, 28/12/2026:
 * media pantalla era tierra): con tres filas de suelo macizo abajo, dos columnas de pared a los lados y dos filas de techo (`fence`), y sin que se note el cambio.
 * Se ve casi lo mismo que en Super Mario World: 15 casillas de alto (alli, 14).
 * Sin nada de flixel y a 60 pasos por segundo, para medirla fuera del juego (tools/platform_check/camera.py).
 */
class PlatformCamera
{
	/** Cuantos pixeles de la pantalla es uno de SMW. Entero: con decimales, los pixeles salen desiguales. */
	public static inline final ZOOM:Int = 3;
	/** Las barras negras de los lados (el, 26/12/2026): la ventana queda en 4:3, como en las teles de Super Mario World. Las del mapa son mas anchas; con esas, en un salto
		largo no se veria donde se cae. */
	public static inline final BAR:Int = 160;
	public static inline final VIEW_W:Float = (1280 - BAR * 2) / ZOOM;
	public static inline final VIEW_H:Float = 720 / ZOOM;
	/** De los pies al centro de BF. */
	public static inline final CHEST:Float = 12;
	static inline final FOLLOW:Float = 0.4;
	static inline final SLACK:Float = 9;
	/** Cuanto cambia un tope por cada casilla que se anda: con esto, el paso de parado a centrado no se nota. */
	static inline final EASE:Float = 0.5;
	/** Las casillas que se miran para cada tope: las que caben en la vista, con un par de sobra. */
	static inline final HALF:Int = 12;
	static inline final ABOVE:Int = 12;
	static inline final BELOW:Int = 8;

	/** La esquina de lo que se ve. */
	public var x:Float = 0;
	public var y:Float = 0;

	var rise:Float = 0;
	/** Cuanto se suelta el tope de abajo (0, puesto; 1, BF en el centro). En las escenas: parada en el suelo, el cuadro de dialogo les tapaba a los dos (28/12/2026). */
	public var lift:Float = 0;
	/** Los topes de la vista, en casillas: por columna, hasta donde baja y hasta donde sube; por fila, hasta donde va a cada lado. Sin ellos, BF siempre en el centro. */
	var floors:Array<Float> = null;
	var roofs:Array<Float> = null;
	var lefts:Array<Float> = null;
	var rights:Array<Float> = null;

	public function new() {}

	/**
	 * Los topes del nivel, una vez: se cuenta lo que hay de verdad. Abajo, tres filas de suelo macizo (bajo un precipicio o un tunel no hay tope: hay que ver donde se cae);
	 * a los lados, dos columnas de pared, y arriba, dos filas de techo. Fuera del nivel, a los lados y por arriba, es tierra.
	 */
	public function fence(rows:Array<String>)
	{
		var high:Int = rows.length, wide:Int = rows[0].length;
		var floor:Array<Float> = [], roof:Array<Float> = [], left:Array<Float> = [], right:Array<Float> = [];
		for (c in 0...wide)
		{
			var from:Int = high;
			while (from > 0 && rows[from - 1].charAt(c) == '#') from--;
			floor.push(from == high ? high + 12 : from + 3);
			var to:Int = 0;
			while (to < high && rows[to].charAt(c) == '#') to++;
			roof.push(to - 2);
		}
		for (r in 0...high)
		{
			var a:Int = 0;
			while (a < wide && rows[r].charAt(a) == '#') a++;
			left.push(a - 2);
			var b:Int = 0;
			while (b < wide && rows[r].charAt(wide - 1 - b) == '#') b++;
			right.push(wide - b + 2);
		}
		floors = eased(floor, HALF, HALF, 1);
		roofs = eased(roof, HALF, HALF, -1);
		lefts = eased(left, ABOVE, BELOW, -1);
		rights = eased(right, ABOVE, BELOW, 1);
	}

	/** Lo mas abierto de cada ventana (`way` 1, el mayor; -1, el menor), y despues en rampa: nunca mas cerrado que eso. */
	static function eased(list:Array<Float>, back:Int, ahead:Int, way:Int):Array<Float>
	{
		var out:Array<Float> = [];
		for (i in 0...list.length)
		{
			var best:Float = list[i];
			for (k in Std.int(Math.max(0, i - back))...Std.int(Math.min(list.length, i + ahead + 1)))
				if ((list[k] - best) * way > 0) best = list[k];
			out.push(best);
		}
		for (i in 1...out.length)
			if ((out[i - 1] - EASE * way - out[i]) * way > 0) out[i] = out[i - 1] - EASE * way;
		var i:Int = out.length - 2;
		while (i >= 0)
		{
			if ((out[i + 1] - EASE * way - out[i]) * way > 0) out[i] = out[i + 1] - EASE * way;
			i--;
		}
		return out;
	}

	/** El tope en ese punto (en pixeles del mundo), repartido entre las dos casillas de al lado. */
	static function between(list:Array<Float>, at:Float):Float
	{
		var i:Float = at / PlatformWorld.TILE - 0.5;
		if (i <= 0) return list[0] * PlatformWorld.TILE;
		if (i >= list.length - 1) return list[list.length - 1] * PlatformWorld.TILE;
		var a:Int = Std.int(i);
		return (list[a] + (list[a + 1] - list[a]) * (i - a)) * PlatformWorld.TILE;
	}

	/** La esquina izquierda, sin pasarse de las paredes del nivel. `feet`: los pies de BF. */
	public function sideways(left:Float, feet:Float):Float
	{
		if (lefts == null) return left;
		var from:Float = between(lefts, feet), to:Float = between(rights, feet) - VIEW_W;
		return from > to ? left : Math.max(from, Math.min(to, left));
	}

	/** La de arriba, sin pasarse del suelo ni del techo. `middle`: el centro de BF. */
	public function upright(top:Float, middle:Float):Float
	{
		if (floors == null) return top;
		var low:Float = between(floors, middle) - VIEW_H, high:Float = Math.min(between(roofs, middle), low);
		return Math.max(high, Math.min(low, top));
	}

	/** `upright`, con el tope de abajo suelto lo que diga `lift`. */
	function lifted(want:Float, middle:Float):Float
	{
		var at:Float = upright(want, middle);
		return want > at ? at + (want - at) * lift : at;
	}

	/** Parada de arriba abajo por un borde: entonces no baila con los medios pixeles de BF. */
	public inline function pinned():Bool
		return y != rise;

	static inline function under(feet:Float):Float
		return feet - CHEST - VIEW_H / 2;

	/** En su sitio de golpe: al entrar y al reaparecer (con la pantalla en negro). */
	public function reset(eye:PlatformEye)
	{
		x = sideways(eye.x - VIEW_W / 2, eye.feet);
		rise = under(eye.feet);
		y = lifted(rise, eye.x);
	}

	/** Solo en una escena sin mandar en BF, cuando lo que hay que ver no cabe en la vista: `center`, lo que mira. */
	public function hold(center:Float)
		x = center - VIEW_W / 2;

	/** Lo mismo de arriba abajo: `feet`, el suelo que se mira, y cuanto (0, a BF; 1, alli). */
	public function holdFeet(feet:Float, much:Float)
	{
		var base:Float = lifted(rise, x + VIEW_W / 2);
		y = base + (lifted(under(feet), x + VIEW_W / 2) - base) * much;
	}

	public function step(eye:PlatformEye)
	{
		x = sideways(eye.x - VIEW_W / 2, eye.feet);
		var want:Float = under(eye.feet);
		rise += (want - rise) * FOLLOW;
		rise = Math.max(want - SLACK, Math.min(want + SLACK, rise));
		y = lifted(rise, eye.x);
	}
}
