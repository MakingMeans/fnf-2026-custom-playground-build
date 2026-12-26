package backend.platform;

/** Lo que la camara necesita saber de BF en cada paso, en pixeles del mundo. */
typedef PlatformEye =
{
	/** El centro y los pies, ya con las piezas en su sitio exacto (sin redondear). */
	var x:Float;
	var feet:Float;
	/** Pisa algo (suelo o pieza). */
	var ground:Bool;
	/** Lo que baja en este paso (negativo, sube), y si lleva el salto pulsado (cae la mitad de rapido). */
	var fall:Float;
	var held:Bool;
	/** Quieto y con arriba (-1) o abajo (1) pulsado: mira hacia alli. */
	var peek:Int;
}

/**
 * La camara de los niveles de plataformas (25/12/2026, peticion suya: menos erratica y mas comoda; docs/specs/platforming.md). Sin nada de flixel y a 60 pasos por
 * segundo, para medirla fuera del juego (tools/platform_check/camera.py).
 *  - De lado, una zona muerta: BF se mueve un poco sin que ella se mueva. Mira por delante hacia donde se va, y solo se da la vuelta si se anda un trecho hacia el otro
 *    lado; el giro va con un muelle sin rebote.
 *  - De arriba abajo solo cambia al pisar suelo a otra altura. En el aire se queda, salvo que BF se salga de la franja (un muelle que lanza alto) o caiga por debajo de
 *    donde salto: entonces baja con el y ensena lo que hay debajo.
 *  - Quieto, con arriba o abajo, mira.
 */
class PlatformCamera
{
	public static inline final VIEW_W:Float = 320;
	public static inline final VIEW_H:Float = 180;

	/** Media zona muerta (con los ultimos `SOFT` blandos: la camara arranca poco a poco), lo que mira por delante y lo que hay que andar al reves para que se vuelva. */
	static inline final DEAD:Float = 18;
	static inline final SOFT:Float = 12;
	static inline final AHEAD:Float = 46;
	static inline final COMMIT:Float = 26;
	/** El muelle del adelanto: lo rapido que gira. */
	static inline final TURN:Float = 0.055;

	/** Donde quedan los pies en pantalla (de 180) con BF en el suelo, y la franja de la que no se salen. */
	public static inline final FEET:Float = 124;
	static inline final HIGH:Float = 34;
	static inline final LOW:Float = 146;
	/** Cayendo por debajo de donde salto, los pies suben hasta aqui: se ve adonde se va. */
	static inline final DIVE:Float = 88;
	/** El muelle de arriba abajo. */
	static inline final SETTLE:Float = 0.105;
	/** Lo mas que cambia de velocidad en un paso: sin arrancones. */
	static inline final JOLT:Float = 0.34;
	/** Lo que frena en cada paso un salto que sube con el boton puesto (PlatformWorld.FLOAT), en pixeles. */
	static inline final GRAVITY:Float = 0.1875;
	/** Pasos quieto antes de mirar, y cuanto se mira hacia arriba y hacia abajo. */
	static inline final PATIENCE:Int = 22;
	static inline final PEEK_UP:Float = 48;
	static inline final PEEK_DOWN:Float = 58;

	/** Lo que se redondea al llegar al canto del nivel. */
	static inline final EDGE:Float = 18;

	/** La esquina de lo que se ve. */
	public var x:Float = 0;
	public var y:Float = 0;

	/** Lo que mide el nivel. */
	var width:Float;
	var height:Float;

	var anchor:Float = 0;
	var last:Float = 0;
	var ahead:Float = 0;
	var aheadSpeed:Float = 0;
	var side:Int = 1;
	var reach:Float = 0;
	var floor:Float = 0;
	var rise:Float = 0;
	var riseSpeed:Float = 0;
	var wanted:Float = 0;
	var peeking:Int = 0;

	public function new(width:Float, height:Float)
	{
		this.width = width;
		this.height = height;
	}

	/** En su sitio de golpe: al entrar y al reaparecer (con la pantalla en negro). */
	public function reset(eye:PlatformEye, facing:Bool)
	{
		side = facing ? 1 : -1;
		reach = anchor = last = eye.x;
		ahead = side * AHEAD;
		aheadSpeed = 0;
		floor = eye.feet;
		rise = wanted = inside(floor - FEET);
		riseSpeed = 0;
		peeking = 0;
		x = clampX(anchor + ahead - VIEW_W / 2);
		y = clampY(rise);
	}

	/** Con la vista puesta en otro sitio (una escena): `center`, lo que mira. El resto se queda como esta y, al soltarla, no hay salto. */
	public function hold(center:Float)
		x = clampX(center - VIEW_W / 2);

	/** Sigue mirando donde esta (despues de una escena que la movio). */
	public function free()
		x = clampX(anchor + ahead - VIEW_W / 2);

	public function step(eye:PlatformEye)
	{
		// ------------------------------------------------ de lado
		if (side > 0)
		{
			if (eye.x > reach) reach = eye.x;
			else if (reach - eye.x > COMMIT)
			{
				side = -1;
				reach = eye.x;
			}
		}
		else if (eye.x < reach) reach = eye.x;
		else if (eye.x - reach > COMMIT)
		{
			side = 1;
			reach = eye.x;
		}
		var moved:Float = eye.x - last, off:Float = eye.x - anchor;
		last = eye.x;
		if (moved * off > 0) anchor += moved * Math.max(0, Math.min(1, (Math.abs(off) - (DEAD - SOFT)) / SOFT));
		if (eye.x > anchor + DEAD) anchor = eye.x - DEAD;
		else if (eye.x < anchor - DEAD) anchor = eye.x + DEAD;
		var want:Float = side * AHEAD;
		aheadSpeed += (want - ahead) * TURN * TURN - aheadSpeed * 2 * TURN;
		ahead += aheadSpeed;
		if (Math.abs(want - ahead) < 0.4 && Math.abs(aheadSpeed) < 0.05)
		{
			ahead = want;
			aheadSpeed = 0;
		}
		x = clampX(anchor + ahead - VIEW_W / 2);

		// ------------------------------------------------ de arriba abajo
		if (eye.ground) floor = eye.feet;
		// en el aire se queda donde iba: no vuelve al suelo de antes mientras BF cae hacia uno mas alto
		var to:Float = eye.ground ? floor - FEET : wanted;
		if (!eye.ground)
		{
			// cayendo por debajo de donde salto: cada vez mas abajo, hasta ver donde se cae
			var deep:Float = Math.max(0, Math.min(1, (eye.feet - floor - 8) / 56));
			if (deep > 0 && eye.fall > 0) to = eye.feet - (LOW + (DIVE - LOW) * deep);
			// hacia arriba, lo alto que va a llegar (se sabe al salir): la camara empieza a subir ya, en vez de arrancar cuando se le va
			var apex:Float = eye.fall < 0 ? eye.feet - eye.fall * eye.fall / (2 * (eye.held ? GRAVITY : GRAVITY * 2)) : eye.feet;
			if (apex - to < HIGH) to = apex - HIGH;
			if (eye.feet - to > LOW) to = eye.feet - LOW;
		}
		peeking = eye.peek == 0 || !eye.ground ? 0 : peeking + 1;
		if (peeking > PATIENCE) to += eye.peek < 0 ? -PEEK_UP : PEEK_DOWN;
		to = inside(to);

		// lo que se mueve el sitio al que va: si es un poco, se acompana (una plataforma, una caida); si es un salto (otro suelo), se llega con el muelle
		var drift:Float = to - wanted;
		if (Math.abs(drift) > 8) drift = 0;
		wanted = to;
		var push:Float = (to - rise) * SETTLE * SETTLE + (drift - riseSpeed) * 2 * SETTLE;
		riseSpeed += Math.max(-JOLT, Math.min(JOLT, push));
		rise += riseSpeed;
		if (Math.abs(to - rise) < 0.3 && Math.abs(riseSpeed - drift) < 0.08 && Math.abs(push) < JOLT)
		{
			rise = to;
			riseSpeed = drift;
		}
		// pase lo que pase, BF no se sale de la pantalla
		if (eye.feet - rise < 22) rise = eye.feet - 22;
		else if (eye.feet - rise > VIEW_H - 8) rise = eye.feet - (VIEW_H - 8);
		rise = inside(rise);
		y = clampY(rise);
	}

	inline function clampX(at:Float):Float
		return within(at, width - VIEW_W);

	inline function clampY(at:Float):Float
		return within(at, height - VIEW_H);

	/** Sin redondear, para las cuentas: el redondeo de `within` es solo de lo que se ve. */
	inline function inside(at:Float):Float
		return Math.max(0, Math.min(height - VIEW_H, at));

	/** Dentro de [0, most], pero llegando a los bordes poco a poco: contra el canto del nivel no frena en seco. */
	static function within(at:Float, most:Float):Float
	{
		var round:Float = Math.min(EDGE, most / 2);
		if (round <= 0) return 0;
		if (at < round) return at <= -round ? 0 : (at + round) * (at + round) / (4 * round);
		var far:Float = most - at;
		if (far < round) return far <= -round ? most : most - (far + round) * (far + round) / (4 * round);
		return at;
	}
}
