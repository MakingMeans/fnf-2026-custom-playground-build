package objects.platform;

import backend.platform.PlatformBoss;
import flixel.group.FlxSpriteGroup;
import states.OverworldState;

/**
 * El marcador de los niveles de plataformas, el de Petrifying Plumbers (el usuario, 27/12/2026; tools/build_platform_hud.py): BF con sus vidas, que no se acaban, y
 * a la derecha las monedas y sus puntos. Sin GF. A las cien monedas no pasa nada. Sus corazones, en el centro, solo en la pelea contra MariSAD, y las cabezas de ella
 * debajo de los puntos (el, 27/12/2026): por lo demas, BF cae de un golpe.
 */
class PlatformHud extends FlxSpriteGroup
{
	/** Un pixel de los suyos, en pantalla. */
	static inline final PIXEL:Int = 3;
	static inline final MARGIN:Int = 30;
	static inline final DIGIT:Int = 21;
	/** Lo que da cada una, como en sus videos. */
	static inline final POINTS:Int = 10;

	final right:Float;
	var coin:FlxSprite;
	var times:FlxSprite;
	var coins:FlxText;
	var points:FlxText;
	var hearts:Array<FlxSprite> = [];
	var heads:Array<FlxSprite> = [];
	/** Lo que hay entre corazon y corazon, y entre cabeza y cabeza. */
	static inline final STEP:Int = 16 * PIXEL;

	/** `bar`: lo que ocupa la banda negra de cada lado. */
	public function new(bar:Float)
	{
		super();
		var left:Float = bar + MARGIN;
		right = FlxG.width - bar - MARGIN;
		piece('bf', left, MARGIN);
		piece('x', left + 15, MARGIN + 27);
		word('mario2.ttf', left + 51, MARGIN + 15).text = String.fromCharCode(0x221E);
		coin = piece('coin', right - 93, MARGIN);
		times = piece('x', right - 69, MARGIN + 3);
		coins = number(MARGIN + 3);
		points = number(MARGIN + 27);
		count(0);
	}

	/** Empieza o acaba la pelea. */
	public function fight(on:Bool, life:Int = 0, hers:Int = 0)
	{
		if (hearts.length < 1)
		{
			if (!on) return;
			for (i in 0...PlatformBoss.HEARTS)
			{
				var heart:FlxSprite = piece('heart', FlxG.width / 2 + (i - (PlatformBoss.HEARTS - 1) / 2) * STEP - 5.5 * PIXEL + PIXEL, MARGIN);
				heart.animation.addByPrefix('empty', 'empty0', 0, false);
				hearts.push(heart);
			}
			for (i in 0...PlatformBoss.LIFE)
			{
				var head:FlxSprite = piece('head_marisa', right - (i % 5 + 1) * STEP + PIXEL, MARGIN + 60 + Std.int(i / 5) * STEP, backend.platform.PlatformLevels.dressed('platform/marisa')); // diez: dos filas
				heads.push(head);
			}
		}
		for (spr in hearts.concat(heads)) spr.visible = on;
		keep(life, hers);
	}

	/** Sus cabezas, con el traje que le acaban de elegir. */
	public function dress()
		for (head in heads) states.PlatformState.swap(head, backend.platform.PlatformLevels.dressed('platform/marisa'));

	/** Los golpes que le quedan a BF y los pisotones que le quedan a ella: se apagan por la derecha y por la izquierda. */
	public function keep(life:Int, hers:Int)
	{
		for (i => heart in hearts) if (heart.animation.name != (i < life ? 'all' : 'empty')) heart.animation.play(i < life ? 'all' : 'empty');
		for (i => head in heads) head.color = i < hers ? FlxColor.WHITE : 0xFF303040;
	}

	/** Un dibujo, con la esquina de dentro de su borde ahi. */
	function piece(name:String, x:Float, y:Float, sheet:String = 'platform/hud'):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x - PIXEL, y - PIXEL);
		spr.frames = Paths.getSparrowAtlas(sheet);
		spr.animation.addByPrefix('all', name + '0', 0, false);
		spr.animation.play('all');
		spr.antialiasing = false;
		spr.scale.set(PIXEL, PIXEL);
		spr.updateHitbox();
		add(spr);
		return spr;
	}

	function word(font:String, x:Float, y:Float, width:Float = 0):FlxText
	{
		var txt:FlxText = new FlxText(x, y, width, '', PIXEL * 8);
		txt.setFormat(Paths.font(font), PIXEL * 8, FlxColor.WHITE, width > 0 ? RIGHT : LEFT, OUTLINE, FlxColor.BLACK);
		txt.borderSize = PIXEL;
		txt.antialiasing = false;
		add(txt);
		return txt;
	}

	/** Un numero que acaba siempre en el mismo sitio. */
	inline function number(y:Float):FlxText
		return word(OverworldState.MAP_FONT, right - 200 + 5, y - 8, 200);

	public function count(taken:Int)
	{
		if (coins.text == '$taken') return;
		coins.text = '$taken';
		points.text = '${taken * POINTS}';
		var wide:Float = Math.max(0, coins.text.length - 2) * DIGIT; // con tres cifras, la moneda se aparta
		coin.x = right - 93 - wide - PIXEL;
		times.x = right - 69 - wide - PIXEL;
	}
}
