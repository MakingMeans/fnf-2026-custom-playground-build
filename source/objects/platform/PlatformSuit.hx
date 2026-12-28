package objects.platform;

import backend.Controls;
import backend.MenuSfx;
import backend.platform.PlatformLevels;
import flixel.group.FlxSpriteGroup;
import objects.UndertaleUI;

/**
 * El traje de MariSAD (el, 28/12/2026): en el primer encuentro, Raymond deja que lo elija el jugador, de cinco, con el corazon; pregunta si esta seguro (el corazon, en NO)
 * y con YES se queda para toda la partida (PlatformLevels.wear). Los dibujos, tools/build_platform_art.py. Ver docs/specs/platforming.md.
 */
class PlatformSuit extends FlxSpriteGroup
{
	static final NAMES:Array<String> = ['Black', 'White', 'Green', 'Purple', 'Dark blue'];
	static inline final LEFT_X:Float = 170;
	static inline final TOP:Float = 12; // por encima del cuadro de dialogo, que sale debajo
	static inline final GAP:Float = 180;

	/** El que esta mirando, o el que ya ha pedido. */
	public var picked(get, never):String;

	var at:Int = 0;
	/** En la pregunta: true, el corazon en YES. */
	var yes:Bool = false;
	var asking:Bool = false;
	var waiting:Bool = false;
	var girls:Array<FlxSprite> = [];
	var heart:FlxSprite;
	var answers:Array<FlxSprite> = [];
	final chosen:Void->Void;
	final done:Void->Void;

	/** `chosen`: ha senalado uno, y toca preguntarle (despues, `confirm`). `done`: seguro. */
	public function new(chosen:Void->Void, done:Void->Void)
	{
		super();
		this.chosen = chosen;
		this.done = done;
		add(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xB0000000));
		add(UndertaleUI.box(LEFT_X, TOP, 940, 440)); // con sitio dentro para el YES y el NO
		add(UndertaleUI.text(LEFT_X, TOP + 28, 940, backend.GameLines.at('platform_labels', 1), FlxColor.WHITE, CENTER, 48));
		for (i => name in NAMES)
		{
			var girl:FlxSprite = new FlxSprite();
			girl.frames = Paths.getSparrowAtlas(PlatformLevels.dressed('platform/marisad', PlatformLevels.SUITS[i]));
			girl.animation.addByPrefix('idle', 'idle0', 1, false);
			girl.animation.play('idle');
			girl.antialiasing = false;
			girl.scale.set(5, 5);
			girl.updateHitbox();
			girl.setPosition(LEFT_X + 110 + i * GAP - girl.width / 2, TOP + 40);
			girls.push(girl);
			add(girl);
			add(UndertaleUI.text(LEFT_X + 20 + i * GAP, TOP + 284, 180, name, FlxColor.WHITE, CENTER, 32));
		}
		for (i => word in ['YES', 'NO'])
		{
			var txt:FlxSprite = UndertaleUI.text(LEFT_X + 300 + i * 260, TOP + 366, 120, word, FlxColor.WHITE, CENTER, 48);
			answers.push(txt);
			add(txt);
			txt.visible = false;
		}
		add(heart = UndertaleUI.heart(2));
		place();
	}

	inline function get_picked():String
		return PlatformLevels.SUITS[at];

	/** Ya le han preguntado: YES o NO, con el corazon en NO. */
	public function confirm()
	{
		asking = true;
		waiting = yes = false;
		for (txt in answers) txt.visible = true;
		for (i => girl in girls) girl.alpha = i == at ? 1 : 0.25;
		place();
	}

	public function keys(controls:Controls)
	{
		if (waiting) return;
		var move:Int = (controls.justPressed('ow_right') ? 1 : 0) - (controls.justPressed('ow_left') ? 1 : 0);
		if (move != 0)
		{
			if (asking) yes = !yes;
			else at = FlxMath.wrap(at + move, 0, NAMES.length - 1);
			MenuSfx.move();
			place();
		}
		if (asking && controls.justPressed('ow_back')) yes = false;
		else if (!controls.justPressed('ow_accept')) return;
		press();
	}

	/** Lo que hace aceptar, sin teclas: para las pruebas tambien. */
	public function press()
	{
		if (waiting) return;
		MenuSfx.ok();
		if (!asking)
		{
			waiting = true;
			chosen();
		}
		else if (yes) done();
		else
		{
			asking = false;
			for (txt in answers) txt.visible = false;
			for (girl in girls) girl.alpha = 1;
			place();
		}
	}

	/** En las pruebas: el negro y que si. */
	public function auto()
	{
		if (asking) yes = true;
		press();
	}

	function place()
	{
		if (asking) heart.setPosition(x + LEFT_X + 300 + (yes ? 0 : 260) - 24, y + TOP + 380);
		else heart.setPosition(x + LEFT_X + 110 + at * GAP - heart.width / 2, y + TOP + 322);
	}
}
