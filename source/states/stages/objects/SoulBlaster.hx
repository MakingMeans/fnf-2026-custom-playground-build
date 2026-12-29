package states.stages.objects;

/**
 * Un Gaster Blaster de las secciones de alma, animado como el de Undertale (29/12/2026, lo pidio el usuario para Mondaylovania): los pasos y numeros de
 * su `obj_gasterblaster`, sacados del repositorio que paso el (Giaxeri/Determination-Battle-Simulator, src/sans_bullets.js), a sus 30 fotogramas por
 * segundo y en sus pixeles (por 1,5: el alma de 16 mide aqui 24).
 *
 *  1. Entra desde fuera de la pantalla: cada fotograma, un tercio de lo que le falta, girando hasta apuntar.
 *  2. Espera, y en los cuatro fotogramas de antes de disparar abre la boca.
 *  3. Dispara: el rayo cruza la pantalla entera, crece en cuatro fotogramas y late; la boca alterna sus dos ultimos dibujos y la cabeza sale
 *     despedida hacia atras, cada vez mas deprisa.
 *  4. El rayo se afina (x 0,8 por fotograma) y se apaga.
 *
 * Solo el dibujo: cuando y donde hace dano lo lleva `SoulPhase.blaster`.
 */
class SoulBlaster extends FlxSprite
{
	/** Pixeles de Undertale (640x480) a los de aqui. */
	public static inline final ZOOM:Float = 1.5;
	static inline final FPS:Int = 30;
	/** Fotogramas con el rayo entero, tras los cinco en que crece (`terminal`). */
	static inline final HOLD:Int = 3;
	/** Lo que dura desde que dispara: crece, aguanta y diez para apagarse. */
	public static inline final SHOT:Float = (5 + HOLD + 10) / FPS;
	/** De donde a donde llega el rayo desde el centro de la cabeza, y las dos puntas mas finas de la boca. */
	static inline final REACH:Float = 1000;

	/** Ancho del rayo ahora mismo, sin el latido (px en pantalla). */
	public var beam(get, never):Float;
	inline function get_beam():Float return power * ZOOM;
	/** Al disparar: el sonido y la sacudida. */
	public var onFire:Void->Void;

	var bar:FlxSprite;
	/** Escala de Undertale (`image_xscale`): manda en el ancho del rayo. */
	var size:Float;
	/** Hacia donde dispara. */
	var dirX:Int;
	var dirY:Int;
	/** Varios a la vez cubren la caja entera: su latido solo ensancha, para que no se abran rendijas. */
	var joined:Bool;
	// lo de `obj_gasterblaster`
	var posX:Float;
	var posY:Float;
	var idealX:Float;
	var idealY:Float;
	var turn:Float = 0; // en su sentido: contra el reloj
	var idealTurn:Float;
	var speed:Float = 0;
	var power:Float = 0; // bt
	var pulse:Float = 0; // bb
	var fade:Float = 1;
	var shot:Int = 0; // btimer
	var jitterX:Float = 0;
	var jitterY:Float = 0;
	var ticks:Int = 0;
	var fireAt:Int;

	/** `aimX` y `aimY`: donde se queda (el centro de la cabeza); `fromX` y `fromY`, de donde sale; `charge`, los segundos que tarda en disparar. */
	public function new(aimX:Float, aimY:Float, fromX:Float, fromY:Float, dirX:Int, dirY:Int, size:Float, charge:Float, joined:Bool = false)
	{
		super();
		loadGraphic(Paths.image('soul/blaster'), true, 43, 57);
		animation.frameIndex = 0;
		this.dirX = dirX;
		this.dirY = dirY;
		this.size = size;
		this.joined = joined;
		idealX = Math.round(aimX / ZOOM);
		idealY = Math.round(aimY / ZOOM);
		posX = Math.round(fromX / ZOOM);
		posY = Math.round(fromY / ZOOM);
		idealTurn = dirX > 0 ? 90 : dirX < 0 ? -90 : dirY < 0 ? 180 : 0; // con 0 mira hacia abajo
		fireAt = Math.round(charge * FPS);
		scale.set(size * ZOOM, 2 * ZOOM); // los estrechos de Sans son mas finos, no mas cortos
		bar = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		bar.antialiasing = false;
		bar.scrollFactor.set();
		pose();
	}

	/** Lo pone al dia: `age`, los segundos desde que salio. */
	public function advance(age:Float)
	{
		var now:Int = Std.int(age * FPS);
		if (now <= ticks) return;
		while (ticks < now) tick();
		pose();
	}

	function tick()
	{
		ticks++;
		posX -= speed * dirX;
		posY -= speed * dirY;
		if (ticks < fireAt)
		{
			posX = near(posX, idealX);
			posY = near(posY, idealY);
			turn = near(turn, idealTurn);
			animation.frameIndex = Std.int(Math.max(0, ticks - (fireAt - 5)));
			return;
		}
		if (shot == 0)
		{
			posX = idealX;
			posY = idealY;
			turn = idealTurn;
			if (onFire != null) onFire();
		}
		animation.frameIndex = animation.frameIndex == 4 ? 5 : 4;
		shot++;
		if (shot < 5)
		{
			speed += 1;
			power += Math.floor(35 * size / 4);
		}
		else speed += 4;
		if (shot > 5 + HOLD)
		{
			power *= 0.8;
			fade -= 0.1;
		}
		pulse = Math.sin(shot / 1.5) * power / 4;
		if (joined) pulse = Math.abs(pulse);
		jitterX = FlxG.random.float(0, 2) - FlxG.random.float(0, 2);
		jitterY = FlxG.random.float(0, 2) - FlxG.random.float(0, 2);
	}

	/** Un tercio de lo que falta, redondeado hacia abajo, y uno mas; a menos de tres, ya esta. */
	static function near(at:Float, to:Float):Float
	{
		at += Math.floor((to - at) / 3);
		if (at < to) at++;
		if (at > to) at--;
		return Math.abs(at - to) < 3 ? to : at;
	}

	function pose()
	{
		x = posX * ZOOM - frameWidth / 2;
		y = posY * ZOOM - frameHeight / 2;
		centerOrigin();
		angle = -turn;
	}

	override function draw()
	{
		super.draw();
		if (shot < 1 || fade <= 0) return;
		var start:Float = 70 * size / 2;
		line(start, REACH, power + pulse);
		line(50 * size / 2, start, power / 2 + pulse);
		line(60 * size / 2, start, power / 1.25 + pulse);
	}

	/** Un tramo del rayo, de `from` a `to` desde el centro de la cabeza. */
	function line(from:Float, to:Float, thick:Float)
	{
		if (thick <= 0) return;
		var cx:Float = (posX + jitterX) * ZOOM, cy:Float = (posY + jitterY) * ZOOM;
		var long:Float = (to - from) * ZOOM, wide:Float = thick * ZOOM;
		bar.scale.set(dirX != 0 ? long : wide, dirX != 0 ? wide : long);
		bar.updateHitbox();
		var middle:Float = (from + to) / 2 * ZOOM;
		bar.setPosition(cx + dirX * middle - bar.width / 2, cy + dirY * middle - bar.height / 2);
		bar.color = color;
		bar.alpha = alpha * fade;
		bar.cameras = cameras;
		bar.draw();
	}

	override function destroy()
	{
		bar = flixel.util.FlxDestroyUtil.destroy(bar);
		onFire = null;
		super.destroy();
	}
}
