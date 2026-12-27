package backend.platform;

/** Lo que la camara necesita saber de BF en cada paso, en pixeles del mundo: su centro y sus pies, ya con las piezas en su sitio exacto (sin redondear). */
typedef PlatformEye =
{
	var x:Float;
	var feet:Float;
}

/**
 * La camara de los niveles de plataformas. **BF, siempre en el centro** (el, 26/12/2026: «innegociable»; docs/specs/platforming.md): de lado, clavado; de arriba abajo,
 * con un pelo de retraso (`FOLLOW`) para que un salto no arranque de golpe, y nunca a mas de `SLACK` pixeles. Los bordes del nivel no la paran: el terreno sigue mas alla
 * (PlatformState.paint). Se ve casi lo mismo que en Super Mario World: 15 casillas de alto (alli, 14).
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

	/** La esquina de lo que se ve. */
	public var x:Float = 0;
	public var y:Float = 0;

	var rise:Float = 0;

	public function new() {}

	static inline function under(feet:Float):Float
		return feet - CHEST - VIEW_H / 2;

	/** En su sitio de golpe: al entrar y al reaparecer (con la pantalla en negro). */
	public function reset(eye:PlatformEye)
	{
		x = eye.x - VIEW_W / 2;
		y = rise = under(eye.feet);
	}

	/** Solo en una escena sin mandar en BF, cuando lo que hay que ver no cabe en la vista: `center`, lo que mira. */
	public function hold(center:Float)
		x = center - VIEW_W / 2;

	/** Lo mismo de arriba abajo: `feet`, el suelo que se mira, y cuanto (0, a BF; 1, alli). */
	public function holdFeet(feet:Float, much:Float)
		y = rise + (under(feet) - rise) * much;

	public function step(eye:PlatformEye)
	{
		x = eye.x - VIEW_W / 2;
		var want:Float = under(eye.feet);
		rise += (want - rise) * FOLLOW;
		y = rise = Math.max(want - SLACK, Math.min(want + SLACK, rise));
	}
}
