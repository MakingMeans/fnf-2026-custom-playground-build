package objects.platform;

import flixel.group.FlxSpriteGroup;
import states.OverworldState;

/**
 * El marcador de los niveles de plataformas, el de Petrifying Plumbers (el usuario, 27/12/2026; tools/build_platform_hud.py): BF con sus vidas, que no se acaban, y
 * a la derecha las monedas y sus puntos. Sin GF ni los corazones. A las cien monedas no pasa nada.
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

	/** Un dibujo, con la esquina de dentro de su borde ahi. */
	function piece(name:String, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x - PIXEL, y - PIXEL);
		spr.frames = Paths.getSparrowAtlas('platform/hud');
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
