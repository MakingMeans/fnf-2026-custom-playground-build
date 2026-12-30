package states.stages.objects;

/**
 * La barra de rabia de Whitty (Overhead Pico Mix, V.S. Whitty X-PANSION), que pidio el usuario para todos los contadores verticales (24/12/2026): se
 * llena con la forma de la barra, un corazon late en la bola y encima va un icono, apagado o encendido. Solo pinta: la cuenta la llevan `SongMeter` y
 * el calor de Launch Sequence. Dibujos en `images/meters/`, de tools/build_mechanics_art.py.
 */
@:access(states.PlayState)
class RageBar
{
	static inline final SCALE:Float = 0.85;
	static inline final TOP:Float = 198;
	static inline final LEFT:Float = 27;
	static inline final RIGHT:Float = 107;
	/** El centro de la bola y el del icono, en pixeles del dibujo. */
	static inline final BALL_X:Float = 31.5;
	static inline final BALL_Y:Float = 429.5;
	static inline final ICON_X:Float = 58;
	static inline final ICON_Y:Float = -19;
	/** Lo que ocupa el relleno dentro del dibujo, de arriba abajo. */
	static inline final FILL_TOP:Float = 9;
	static inline final FILL_BOTTOM:Float = 460;

	var play:PlayState;
	var homeX:Float;
	var bar:FlxSprite;
	var fill:FlxSprite;
	var extra:FlxSprite;
	var heart:FlxSprite;
	var icon:FlxSprite;
	var text:FlxText;
	var part:Float = -1;
	var beat:Int = -1;
	var iconPulse:Float = 0;
	/** El corazon grande de Ballistic trae su propio latido; los demas iconos laten creciendo un poco. */
	var iconBeats:Bool;

	/** `fill`: red, green, blue, orange o teal. `icon`: heart, fire, shock, battery, train, crown o hands. */
	public function new(play:PlayState, color:String, iconName:String, left:Bool)
	{
		this.play = play;
		homeX = left ? LEFT : FlxG.width - RIGHT;
		var tone:String = color == 'red' ? '' : '-$color'; // la barra vacia y el corazon, de su color (el usuario, 30/12/2026)
		bar = sprite('bar$tone');
		fill = sprite('fill-$color');
		extra = new FlxSprite().makeGraphic(1, 1, 0xFFFFD24A);
		heart = new FlxSprite().loadGraphic(Paths.image('meters/heart$tone'), true, 90, 90);
		heart.animation.add('beat', [1, 2, 3, 3, 4, 4, 5], 24, false);
		heart.animation.play('beat');
		scaled(heart);
		icon = new FlxSprite().loadGraphic(Paths.image('meters/icon-$iconName'), true, 120, 150);
		icon.animation.add('off', [0], 0, false);
		icon.animation.add('on', [1], 0, false);
		iconBeats = icon.animation.numFrames > 2;
		if (iconBeats) icon.animation.add('beat', [2, 3, 4, 4, 5, 6, 1], 24, false);
		icon.animation.play('off');
		scaled(icon);
		text = new FlxText(homeX + BALL_X * SCALE - 70, TOP + bar.height + 2, 140, '', 24);
		text.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		text.borderSize = 2;
		for (spr in [bar, fill, extra, heart, icon, text])
		{
			spr.cameras = [play.camHUD];
			spr.scrollFactor.set();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.visible = !Curses.hudHidden();
			play.insert(play.members.indexOf(play.uiGroup), spr);
			play.stays.push(spr);
		}
	}

	static function sprite(name:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('meters/$name'));
		scaled(spr);
		return spr;
	}

	static function scaled(spr:FlxSprite)
	{
		spr.scale.set(SCALE, SCALE);
		spr.updateHitbox();
	}

	/**
	 * `share`: lo llena que esta (0 a 1). `lit`: el icono, encendido. `danger`: a punto de perder; tiembla y el corazon late sin parar.
	 * `reserve`: la Wind-up Key, de 0 a 1, en dorado al lado. `hurt`: el destello de un fallo.
	 */
	public function paint(share:Float, label:String, lit:Bool, danger:Bool, reserve:Float = 0, hurt:Bool = false)
	{
		var x:Float = homeX + (danger ? FlxG.random.float(-2, 2) : 0);
		share = FlxMath.bound(share, 0, 1);
		if (Math.abs(share - part) > 0.0015 || part < 0)
		{
			part = share;
			var from:Float = FILL_BOTTOM - (FILL_BOTTOM - FILL_TOP) * share;
			fill.clipRect = new flixel.math.FlxRect(0, from, fill.frameWidth, fill.frameHeight - from);
		}
		var white:Int = hurt ? 130 : 0;
		if (fill.colorTransform.redOffset != white) fill.setColorTransform(1, 1, 1, 1, white, white, white, 0);
		bar.setPosition(x, TOP);
		fill.setPosition(x, TOP);

		var now:Int = Math.floor(Conductor.songPosition / Conductor.crochet);
		var pulse:Bool = now != beat && !play.paused;
		beat = now;
		if (heart.animation.finished && (pulse || danger)) heart.animation.play('beat', true);
		heart.setPosition(x + BALL_X * SCALE - heart.width / 2, TOP + BALL_Y * SCALE - heart.height / 2);

		if (!lit) icon.animation.play('off');
		else if (iconBeats)
		{
			if (icon.animation.name != 'beat' || icon.animation.finished) icon.animation.play('beat', true);
		}
		else icon.animation.play('on');
		if (pulse && lit) iconPulse = 1;
		iconPulse = Math.max(0, iconPulse - FlxG.elapsed * 5);
		var size:Float = SCALE * (1 + (iconBeats ? 0 : 0.16 * iconPulse));
		icon.scale.set(size, size);
		icon.setPosition(x + ICON_X * SCALE - icon.width / 2, TOP + ICON_Y * SCALE - icon.height / 2);

		extra.visible = reserve > 0 && bar.visible;
		if (extra.visible)
		{
			extra.scale.set(5, (FILL_BOTTOM - FILL_TOP) * SCALE * reserve);
			extra.updateHitbox();
			extra.setPosition(homeX > FlxG.width / 2 ? x - 6 : x + bar.width + 1, TOP + FILL_BOTTOM * SCALE - extra.height);
		}
		text.text = label;
	}
}
