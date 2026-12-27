package objects.platform;

import backend.platform.PlatformWorld;
import flixel.group.FlxGroup.FlxTypedGroup;

/**
 * Las monedas de los niveles de plataformas (casilla `$`): no cuentan ni dan nada, dicen por donde se va (el, 26/12/2026). La moneda de Super Mario World girando y, al
 * cogerla, sus destellos y su sonido (tools/build_platform_coins.py). Al caerse vuelven las cogidas desde el ultimo punto de control. PlatformWorld no sabe que existen: no
 * cambian como se juega un nivel ni sus soluciones.
 */
class PlatformCoins extends FlxTypedGroup<FlxSprite>
{
	public static inline final CHAR:String = '$$';
	static inline final TILE:Int = PlatformWorld.TILE;
	/** Cada postura dura 8 fotogramas, como alli, y todas giran a la vez. */
	static final SPIN:Array<Int> = [0, 1, 2, 1];
	static inline final TURN:Float = 8 / 60;
	/** Los cuatro destellos de una moneda, uno detras de otro: donde sale cada uno y cuanto dura cada postura (de la estrella al punto). */
	static final SPOTS:Array<Array<Int>> = [[0, 0], [8, 4], [1, 9], [7, 11]];
	static inline final GAP:Float = 4 / 60;
	static inline final BEAT:Float = 4 / 60;

	final world:PlatformWorld;
	/** Las que se llevan, para el marcador. */
	public var count(default, null):Int = 0;
	var coins:Array<FlxSprite> = [];
	/** Las cogidas desde el ultimo punto de control. */
	var taken:Array<FlxSprite> = [];
	var glints:Array<{spr:FlxSprite, time:Float}> = [];
	var time:Float = 0;

	public function new(world:PlatformWorld)
	{
		super();
		this.world = world;
		for (y in 0...world.lines)
			for (x in 0...world.columns)
				if (world.at(x, y) == CHAR) coins.push(piece('coin', 3, x * TILE, y * TILE));
	}

	function piece(name:String, count:Int, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas('platform/coin');
		spr.animation.addByPrefix('all', name, 0, false);
		spr.animation.play('all');
		spr.antialiasing = false;
		spr.updateHitbox();
		add(spr);
		return spr;
	}

	/** Despues de cada paso de BF: las que toca. */
	public function touch()
	{
		var x:Float = world.state.x / 256, y:Float = world.state.y / 256;
		for (coin in coins)
		{
			if (!coin.visible || x + PlatformWorld.WIDTH <= coin.x + 3 || x >= coin.x + 13 || y + PlatformWorld.HEIGHT <= coin.y || y >= coin.y + 16) continue;
			coin.visible = false;
			taken.push(coin);
			count++;
			PlatformSounds.play('coin', 0.4);
			for (i => spot in SPOTS) shine(coin.x + spot[0], coin.y + spot[1], -i * GAP);
		}
	}

	function shine(x:Float, y:Float, time:Float)
	{
		var one = null;
		for (glint in glints) if (glint.time >= BEAT * 5) one = glint;
		if (one == null) glints.push(one = {spr: piece('glint', 5, 0, 0), time: 0.});
		one.spr.setPosition(x, y);
		one.spr.visible = false;
		one.time = time;
	}

	/** En un punto de control: las que lleva ya no se pierden. */
	public function save()
		taken = [];

	/** BF vuelve a un punto de control: otra vez las que cogio desde el, y el marcador, como estaba ahi. */
	public function back()
	{
		for (coin in taken) coin.visible = true;
		count -= taken.length;
		taken = [];
	}

	public function animate(elapsed:Float)
	{
		time += elapsed;
		var turn:Int = SPIN[Std.int(time / TURN) % SPIN.length];
		for (coin in coins) coin.animation.frameIndex = coin.animation.getByName('all').frames[turn];
		for (glint in glints)
		{
			glint.time += elapsed;
			var at:Int = Math.floor(glint.time / BEAT);
			glint.spr.visible = at >= 0 && at < 5;
			if (glint.spr.visible) glint.spr.animation.frameIndex = glint.spr.animation.getByName('all').frames[4 - at];
		}
	}
}
