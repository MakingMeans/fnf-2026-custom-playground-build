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
			antialiasing = !DanmakuData.originalArt;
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
 * El arte de carta con las medidas y los tiempos de ZUN (23/12/2026, pedido del usuario; sacados de los guiones de animacion de Touhou 8 y 11, ver
 * `docs/specs/danmaku.md`). Va en `camField`, por encima del fondo y **por debajo** de las balas.
 *
 * - **La jefa, al declarar una carta** (la misma en los Touhou 11, 14 y 16): entra en negro por arriba a la derecha y coge su color en medio segundo; cruza
 *   muy despacio el centro del campo y sale por abajo a la izquierda volviendo al negro. 2,5 s, sin transparencia y a velocidad fija.
 * - **La jugable, al usar una bomba** (la de Touhou 8; desde el 10 ya no sale nadie): a la izquierda, a media transparencia y subiendo poco a poco.
 *
 * Los dibujos (tools/danmaku_portraits.py) ya vienen a su tamano de pantalla: ocupan un quinto del campo, como los suyos.
 */
class DmCutIn extends FlxSprite
{
	static inline final SIZE:Float = 0.5; // el campo va a x2: asi cada pixel del dibujo es uno de la pantalla
	static inline final TIME:Float = 2.5;
	static inline final IN:Float = 0.5;
	/** El camino de la jefa: segundo y centro del dibujo, en tantos por uno del campo. */
	static final PATH:Array<Array<Float>> = [[0, 1.54, 0.16], [IN, 0.54, 0.48], [TIME - IN, 0.46, 0.52], [TIME, -0.54, 0.88]];
	static inline final BOMB_X:Float = 0.375;
	static inline final BOMB_FROM:Float = 0.86;
	static inline final BOMB_TO:Float = 0.38;
	static inline final BOMB_ALPHA:Float = 0.5;
	static inline final BOMB_FADE:Float = 1; // lo que tarda en irse

	var isBoss:Bool;
	var fieldW:Float;
	var fieldH:Float;
	var time:Float = -1;

	public function new(isBoss:Bool, fieldW:Float, fieldH:Float)
	{
		super();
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
		scale.set(SIZE, SIZE);
		updateHitbox();
		time = 0;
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
		var cx:Float = BOMB_X;
		var cy:Float = FlxMath.lerp(BOMB_FROM, BOMB_TO, time / TIME);
		if (isBoss)
		{
			var i:Int = 0;
			while (time > PATH[i + 1][0]) i++;
			var k:Float = (time - PATH[i][0]) / (PATH[i + 1][0] - PATH[i][0]);
			cx = FlxMath.lerp(PATH[i][1], PATH[i + 1][1], k);
			cy = FlxMath.lerp(PATH[i][2], PATH[i + 1][2], k);
			var lit:Float = Math.min(1, Math.min(time, TIME - time) / IN);
			color = FlxColor.fromRGBFloat(lit, lit, lit);
		}
		else alpha = BOMB_ALPHA * Math.min(1, Math.min(time / IN, (TIME - time) / BOMB_FADE));
		setPosition(cx * fieldW - width / 2, cy * fieldH - height / 2);
	}
}
