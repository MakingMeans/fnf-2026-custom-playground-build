package objects;

import flixel.group.FlxGroup;
import shaders.VisionShader;

/**
 * Las vistas previas del menu principal, a la derecha, sobre la luna: capturas del juego con los bordes desvanecidos
 * (images/nightmenu/visions, hechas con tools/build_menu_art.py --visions) que ondulan y flotan como una vision. Cada opcion tiene
 * una o varias, y las que tienen varias se van turnando solas.
 */
class Visions extends FlxGroup
{
	/** Lo que dura cada una antes de pasar a la siguiente. */
	static inline var HOLD:Float = 4.2;
	static inline var OPACITY:Float = 0.94;
	public static inline var WIDTH:Int = 680;
	public static inline var HEIGHT:Int = 425;

	/** Visibilidad del conjunto (al entrar y al salir del menu). */
	public var presence:Float = 1;

	var centerX:Float;
	var centerY:Float;
	var names:Array<String> = [];
	var index:Int = 0;
	var now:FlxSprite;
	var before:FlxSprite;
	var beforeAlpha:Float = 0;
	var age:Float = 0; // segundos con la imagen de ahora
	var clock:Float = 0;
	var entering:Float = -1;
	var ripple:VisionShader;

	public function new(centerX:Float, centerY:Float)
	{
		super();
		this.centerX = centerX;
		this.centerY = centerY;
		if (ClientPrefs.data.shaders) ripple = new VisionShader();
		add(before = blank());
		add(now = blank());
	}

	function blank():FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set();
		spr.moves = false;
		spr.visible = false;
		spr.shader = ripple;
		return spr;
	}

	/** Las de otra opcion. */
	public function show(names:Array<String>)
	{
		this.names = names;
		index = 0;
		change();
	}

	/** Pasa a la siguiente (1) o a la anterior (-1) de la misma opcion. */
	public function turn(step:Int)
	{
		if (names.length < 2 || entering >= 0) return;
		index = FlxMath.wrap(index + step, 0, names.length - 1);
		change();
	}

	/** Se elige la opcion: la vision se acerca hasta envolver la pantalla. */
	public function enter()
		entering = 0;

	function change()
	{
		var last:FlxSprite = now;
		now = before;
		before = last;
		beforeAlpha = before.visible ? before.alpha : 0;
		age = 0;

		var image = names.length < 1 ? null : Paths.image('nightmenu/visions/${names[index]}');
		now.visible = image != null;
		if (image != null) now.loadGraphic(image);
		remove(now, true); // la nueva, siempre encima
		add(now);
		place();
	}

	override function update(elapsed:Float)
	{
		age += elapsed;
		clock += elapsed;
		if (entering >= 0) entering += elapsed;
		else if (age > HOLD) turn(1);
		place();
		super.update(elapsed);
	}

	function place()
	{
		var zoom:Float = entering < 0 ? 0 : FlxEase.quadIn(Math.min(1, entering / 1.1));
		now.alpha = presence * FlxMath.lerp(OPACITY, 1, zoom) * FlxEase.sineInOut(Math.min(1, age / 0.6));
		before.alpha = presence * beforeAlpha * (1 - FlxEase.sineInOut(Math.min(1, age / 0.5)));
		if (before.alpha <= 0.004) before.visible = false;

		var y:Float = centerY + Math.sin(clock * 0.9) * 5;
		put(now, 0.97 + 0.03 * FlxEase.quartOut(Math.min(1, age / 0.9)) + 0.0065 * age + zoom * 0.55, y);
		put(before, 1 + 0.0065 * HOLD + age * 0.05, y);
		if (ripple != null)
		{
			ripple.time.value[0] = clock;
			ripple.wave.value[0] = 0.9 + 11 * Math.exp(-age * 4.5) + zoom * 9;
		}
	}

	function put(spr:FlxSprite, scale:Float, y:Float)
	{
		if (!spr.visible) return;
		spr.setPosition(centerX - spr.frameWidth / 2, y - spr.frameHeight / 2);
		spr.scale.set(scale, scale);
	}
}