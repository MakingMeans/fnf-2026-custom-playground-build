package objects.danmaku;

import backend.DanmakuData;

/**
 * Una de las dos que hablan en el dialogo de la jefa (23/12/2026): de pie y hasta el borde de abajo, la jugable a la izquierda y la jefa a la derecha y volteada; el texto
 * va encima, como en Touhou 11.
 * Quien habla va en claro y delante; la otra, oscura, algo mas fuera y mas abajo. Medidas de la maqueta aprobada por el usuario; todo en pixeles de
 * pantalla y dentro de `camTalk`, que recorta al campo.
 *
 * Los dibujos (tools/danmaku_portraits.py) se colocan por su **centro** y por **abajo**: cada cara tiene su ancho. Quien no tiene retratos de pie usa el
 * de Tales of Danmaku a x4, y si tampoco, su sprite de combate.
 */
class DmTalker extends FlxSprite
{
	static inline final SIZE:Float = 1.07;
	static inline final CENTER:Float = 164; // del borde de su lado del campo a su centro
	static inline final OUT:Float = 34; // lo que se aparta quien no habla
	static inline final DOWN:Float = 18;
	static inline final DIM:Float = 0.42;
	static inline final PIXEL_SIZE:Float = 4;
	static inline final TURN_TIME:Float = 0.16; // de oscura a clara
	static inline final ENTER_TIME:Float = 0.25;
	static inline final ENTER_FROM:Float = 70;

	public var talking:Bool = false;
	public var leaving:Bool = false;
	/** Ya se ha ido del todo (se puede soltar). */
	public var gone(get, never):Bool;

	var who:String;
	var outfit:String;
	var right:Bool;
	var fieldW:Float;
	var bottom:Float;
	var lit:Float = 0;
	var shown:Float = 0;
	var keys:Array<String> = [];

	/** `outfit`: el traje de la jugable (null, una jefa). `faces`: las caras que va a poner, para tenerlas ya cargadas. `bottom`: donde acaba el dibujo (pasado el pie del campo). */
	public function new(who:String, outfit:String, right:Bool, faces:Array<String>, fieldW:Float, bottom:Float)
	{
		super();
		this.who = who;
		this.outfit = outfit;
		this.right = right;
		this.fieldW = fieldW;
		this.bottom = bottom;
		flipX = right;
		moves = false;
		visible = false;
		for (face in faces)
		{
			var key:String = DanmakuData.portrait(who, face, right, outfit);
			if (key == null || keys.contains(key)) continue;
			keys.push(key);
			Paths.image(key);
		}
	}

	public function look(face:String)
	{
		var key:String = DanmakuData.portrait(who, face, right, outfit);
		var size:Float = PIXEL_SIZE;
		if (key != null)
		{
			var standing:Bool = DanmakuData.isStanding(key);
			loadGraphic(Paths.image(key));
			antialiasing = standing;
			if (standing) size = SIZE * DanmakuData.portraitScale(who);
			flipX = right && standing; // los de pixel miran de frente
		}
		else
		{
			frames = Paths.getSparrowAtlas(DanmakuData.art('sprites'));
			animation.frameName = 'boss_${who}_0';
			antialiasing = true;
			size = PIXEL_SIZE * DmSprite.UNIT;
			flipX = false;
		}
		scale.set(size, size);
		updateHitbox();
		place();
	}

	public function tick(dt:Float)
	{
		if (gone) return;
		lit = FlxMath.bound(lit + (talking ? dt : -dt) / TURN_TIME, 0, 1);
		shown = FlxMath.bound(shown + (leaving ? -dt : dt) / ENTER_TIME, 0, 1);
		place();
	}

	function place()
	{
		var on:Float = FlxEase.quadOut(lit);
		var out:Float = OUT * (1 - on) + ENTER_FROM * (1 - FlxEase.quadOut(shown));
		setPosition((right ? fieldW - CENTER + out : CENTER - out) - width / 2, bottom - height + DOWN * (1 - on));
		var bright:Float = DIM + (1 - DIM) * on;
		color = FlxColor.fromRGBFloat(bright, bright, bright);
		alpha = shown;
		visible = shown > 0;
	}

	function get_gone():Bool
		return leaving && shown <= 0;

	/** Fuera de la memoria: son las imagenes mas grandes del nivel y ya no vuelven a salir. */
	override function destroy()
	{
		super.destroy();
		for (key in keys) Paths.freeImage(key);
		keys = [];
	}
}

/**
 * El arte de carta con las medidas y los tiempos de Touhou 11 (24/12/2026, maquetas 1 y 2 aprobadas por el usuario; sacados de sus guiones de animacion,
 * ver `docs/specs/danmaku.md`). Va en `camField`, por encima del fondo y **por debajo** de las balas.
 *
 * - **La jefa, al declarar una carta**: entra en negro por arriba a la derecha y a 0,5 s esta en el centro y a color; casi quieta hasta los 2 s; a los 2,5 s se
 *   ha ido por la izquierda, otra vez en negro. Sin transparencia.
 * - **La jugable, al usar una bomba** (en Touhou 11 no sale nadie; aqui, el lenguaje de la jefa en espejo): de abajo a la izquierda a arriba a la derecha y
 *   algo transparente. Marisa va por delante de su rayo.
 *
 * Los dibujos (tools/danmaku_portraits.py) ya vienen a su tamano de pantalla: el 95 % del alto del campo.
 */
class DmCutIn extends FlxSprite
{
	static inline final SIZE:Float = 0.5; // el campo va a x2: asi cada pixel del dibujo es uno de la pantalla
	static inline final TIME:Float = 2.5;
	static inline final IN:Float = 0.5;
	/** Los caminos: segundo, centro y borde de arriba del dibujo, en tantos por uno del campo. */
	static final PATH:Array<Array<Float>> = [[0, 1.5, -0.186], [IN, 0.5, 0.028], [TIME - IN, 0.417, 0.064], [TIME, -0.583, 0.278]];
	static final BOMB_PATH:Array<Array<Float>> = [[0, -0.5, 0.448], [IN, 0.47, 0.078], [TIME - IN, 0.55, 0.043], [TIME, 1.55, -0.172]];
	static inline final BOMB_ALPHA:Float = 0.72;
	static inline final BOMB_ALPHA_MARISA:Float = 0.85;

	/** La esquina del sitio por el que cruza: en los niveles de plataformas, la de la vista. */
	public var left:Float = 0;
	public var top:Float = 0;

	var isBoss:Bool;
	var fieldW:Float;
	var fieldH:Float;
	var size:Float;
	var time:Float = -1;

	public function new(isBoss:Bool, fieldW:Float, fieldH:Float, size:Float = SIZE)
	{
		super();
		this.size = size;
		this.isBoss = isBoss;
		this.fieldW = fieldW;
		this.fieldH = fieldH;
		flipX = isBoss;
		moves = false;
		visible = false;
		antialiasing = true;
		pixelPerfectRender = false; // el campo va a x2: sin esto se moveria a saltos de dos pixeles
	}

	/** El de su traje, el de siempre o null. */
	static function key(who:String, outfit:String):String
	{
		for (name in ['${who}_$outfit', who])
			if (Paths.fileExists('images/danmaku/cutins/$name.png', IMAGE)) return 'danmaku/cutins/$name';
		return null;
	}

	/** Lo deja cargado, para que la carta no de un tiron al declararse. */
	public static function preload(who:String, ?outfit:String)
	{
		var name:String = key(who, outfit);
		if (name != null) Paths.image(name);
	}

	/** Entra `who`; quien no tiene dibujo, nada. */
	public function play(who:String, ?outfit:String)
	{
		var name:String = key(who, outfit);
		stop();
		if (name == null) return;
		loadGraphic(Paths.image(name));
		scale.set(size, size);
		updateHitbox();
		time = 0;
		if (!isBoss) alpha = who == 'marisa' ? BOMB_ALPHA_MARISA : BOMB_ALPHA;
		place();
		visible = true;
	}

	public function stop()
	{
		time = -1;
		visible = false;
	}

	public function tick(dt:Float)
	{
		if (time < 0) return;
		time += dt;
		if (time >= TIME) stop();
		else place();
	}

	function place()
	{
		var path:Array<Array<Float>> = isBoss ? PATH : BOMB_PATH;
		var i:Int = 0;
		while (i < path.length - 2 && time > path[i + 1][0]) i++;
		var k:Float = (time - path[i][0]) / (path[i + 1][0] - path[i][0]);
		var lit:Float = FlxMath.bound(Math.min(time, TIME - time) / IN, 0, 1);
		color = FlxColor.fromRGBFloat(lit, lit, lit);
		setPosition(left + FlxMath.lerp(path[i][1], path[i + 1][1], k) * fieldW - width / 2, top + FlxMath.lerp(path[i][2], path[i + 1][2], k) * fieldH);
	}
}
