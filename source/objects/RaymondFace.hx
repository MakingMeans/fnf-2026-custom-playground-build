package objects;

/**
 * Como se colocan los dibujos de Raymond (604x604, los de siempre a 1,18). Todos se desvanecen por abajo: el cuadro de texto tiene que tapar esa parte, este
 * donde este y con la cara que sea (el usuario, 27/12/2026). Lo usan RaymondState, RaymondInterrupt y FileActor.
 */
class RaymondFace
{
	/** Donde tiene la cara cada dibujo (los png van a 1,18), para que no salte de sitio al cambiar. */
	public static final FACE_X:Map<String, Float> = [
		'neutral' => 247, 'confident' => 247, 'happy' => 250, 'surprised' => 250, 'confused' => 250, 'worried' => 250, 'angry' => 246,
		'determined' => 252, 'defeated' => 252,
		// los de GPT, ademas de los nueve de siempre (24/12/2026; .claude/raymond-gpt-24-12/herramientas/al_juego.py da estos numeros)
		'crazed' => 271, 'shadow_eyes' => 271, 'shadow' => 271, 'stare' => 271, 'shocked' => 271, 'fumo' => 271, 'smug' => 269, 'mocking' => 262,
		'furious' => 283, 'sinister' => 267, 'grab' => 300, 'innocent' => 259, 'gasp' => 288, 'puzzled' => 232, 'grin' => 257, 'fedup' => 259
	];
	/** Los que acaban antes que los demas: un poco mas grandes y mas abajo (el usuario, 25/12/2026): [escala, y]. */
	public static final LOW:Map<String, Array<Float>> = ['innocent' => [1.14, 44], 'grin' => [1.14, 38]];
	/** La ultima fila en la que cada dibujo esta entero: desde ahi se va desvaneciendo (el resto, `FULL`). */
	static final SOLID:Map<String, Float> = [
		'innocent' => 418, 'grin' => 422, 'grab' => 466, 'puzzled' => 481, 'gasp' => 492, 'mocking' => 497, 'sinister' => 497, 'shadow' => 501, 'crazed' => 502,
		'shadow_eyes' => 502, 'shocked' => 502, 'stare' => 502, 'fumo' => 503, 'smug' => 506
	];
	static inline final FULL:Float = 516;
	/** Lo que tiene que meterse detras del cuadro, contando con que respira. */
	static inline final HIDDEN:Float = 8;
	static inline final SCALE:Float = 1.18;

	/** A cuanto queda su cara del borde izquierdo del dibujo. */
	public static function faceX(face:String):Float
		return (FACE_X.exists(face) ? FACE_X.get(face) : 250) * SCALE;

	/** Cuanto hay que bajar ese dibujo, que empieza en `y` y va a `scale`, para que lo que empieza en `edge` le tape el corte. */
	public static function drop(face:String, y:Float, scale:Float, edge:Float):Float
		return Math.max(0, edge + HIDDEN - y - (SOLID.exists(face) ? SOLID.get(face) : FULL) * scale);
}
