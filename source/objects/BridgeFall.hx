package objects;

import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxRect;

/**
 * La caida del puente de W12 (24/12/2026, pedida por el usuario; docs/specs/raymond.md): la primera vez que se anda de Godspeed a la estrella, a mitad de camino
 * tiembla el mapa, los tablones caen de uno en uno, del borde hacia BF, y el se va detras. OverworldState la crea, la mueve con `step` y lee `shakeX` y `shakeY`;
 * al acabar (todo a negro) se llama a `onDone`, que abre la charla (states/RaymondFallState).
 */
class BridgeFall extends FlxTypedGroup<FlxSprite>
{
	static inline final PLANK:Int = 8; // lo que mide de ancho un tablon del puente de SMW
	static inline final SHAKE_AT:Float = 0.25;
	/** Cuando cae el primero, cada cuanto cae otro y lo que tiembla cada uno antes de soltarse. */
	static inline final BREAK_AT:Float = 1.9;
	static inline final EACH:Float = 0.5;
	static inline final LOOSE:Float = 0.4;
	/** Lo que tarda BF en darse cuenta de que ya no pisa nada. */
	static inline final HANG:Float = 0.3;
	static inline final BLACK_AFTER:Float = 1;
	static inline final BLACK_TIME:Float = 0.35;
	/** Pixeles del mapa por segundo al cuadrado. */
	static inline final GRAVITY:Float = 280;

	public var shakeX(default, null):Int = 0;
	public var shakeY(default, null):Int = 0;

	var time:Float = 0;
	var shakeStep:Float = 0;
	var planks:Array<FlxSprite> = [];
	var top:Float;
	var player:FlxSprite;
	var playerY:Float;
	var rumble:FlxSound;
	var onDone:Void->Void;
	/** Cuando se cae BF: al soltarse el ultimo tablon de los que pisa. */
	var fallAt:Float;
	var blackAt:Float;

	/** `x`, `y`: la esquina del primer tablon; `road`: los trozos del camino pintado, de los que se quita lo que tapan los tablones sueltos. */
	public function new(x:Float, y:Float, count:Int, image:String, road:Array<FlxSprite>, player:FlxSprite, onDone:Void->Void)
	{
		super();
		top = y;
		this.player = player;
		this.onDone = onDone;
		for (i in 0...count)
		{
			var plank:FlxSprite = new FlxSprite(x + i * PLANK, y).loadGraphic(Paths.image(image, null, false));
			plank.antialiasing = false;
			planks.push(plank);
			add(plank);
		}
		fallAt = BREAK_AT + (count - 1) * EACH + HANG;
		blackAt = fallAt + BLACK_AFTER;
		var end:Float = x + count * PLANK;
		for (piece in road)
		{
			var right:Float = piece.x + piece.width;
			if (right <= x || piece.x >= end) continue;
			if (piece.x < x) piece.clipRect = FlxRect.get(0, 0, x - piece.x, piece.height);
			else if (right > end) piece.clipRect = FlxRect.get(end - piece.x, 0, right - end, piece.height);
			else piece.visible = false;
		}
	}

	public function step(elapsed:Float)
	{
		var before:Float = time;
		time += elapsed;
		if (before < SHAKE_AT && time >= SHAKE_AT) rumble = FlxG.sound.play(Paths.sound('overworld/quake'), 0.9);

		shakeStep -= elapsed;
		if (shakeStep <= 0)
		{
			shakeStep = 0.05;
			var range:Int = time < SHAKE_AT ? 0 : time < SHAKE_AT + 0.9 ? 1 : time < fallAt ? 2 : 1;
			shakeX = FlxG.random.int(-range, range);
			shakeY = FlxG.random.int(-range, range);
		}

		for (i => plank in planks)
		{
			var at:Float = BREAK_AT + (planks.length - 1 - i) * EACH;
			var fall:Float = time - at;
			if (fall <= 0)
			{
				// a punto de soltarse: se mueve el solo
				if (fall > -LOOSE && time > SHAKE_AT) plank.offset.set(Std.int(time * 24) % 2 == 0 ? 1 : 0, Std.int(time * 15) % 2 == 0 ? -1 : 0);
				continue;
			}
			if (before <= at) FlxG.sound.play(Paths.sound('overworld/plank'), 0.8);
			plank.offset.set();
			plank.y = top + GRAVITY * 0.5 * fall * fall; // sin apagarse: se va por debajo del mapa
			plank.angle = (i % 2 == 0 ? 95 : -95) * fall;
			if (plank.y > top + 260) plank.visible = false;
		}

		if (time >= fallAt)
		{
			var fall:Float = time - fallAt;
			if (before < fallAt)
			{
				playerY = player.y;
				if (player.animation.getByName('warp') != null) player.animation.play('warp');
				if (player.animation.curAnim != null) player.animation.curAnim.frameRate = 12;
				player.animation.resume();
			}
			// lo ultimo que se ve es el, girando y cada vez mas pequeno
			var size:Float = Math.max(0.1, 1 - fall * 0.75);
			player.scale.set(size, size);
			player.angle = -330 * fall;
			player.y = playerY + 87 * fall * fall;
			player.alpha = Math.max(0, 1 - Math.max(0, fall - 0.6) / 0.35);
		}

		if (before < blackAt && time >= blackAt)
		{
			FlxG.cameras.list[FlxG.cameras.list.length - 1].fade(FlxColor.BLACK, BLACK_TIME);
			if (rumble != null) rumble.fadeOut(BLACK_TIME + 0.05, 0);
		}
		if (before < blackAt + BLACK_TIME + 0.1 && time >= blackAt + BLACK_TIME + 0.1) onDone();
	}
}
