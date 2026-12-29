package objects.platform;

import backend.Controls;
import backend.MenuSfx;
import backend.platform.PlatformLevels;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxRect;
import flixel.text.FlxText;
import objects.UndertaleUI;

/**
 * El traje de MariSAD (el, 28/12/2026): en el primer encuentro, Raymond deja que lo elija el jugador, de cinco, con el corazon; pregunta si esta seguro (el corazon, en NO)
 * y con YES se queda para toda la partida (PlatformLevels.wear). Los dibujos, tools/build_platform_art.py. Ver docs/specs/platforming.md.
 */
class PlatformSuit extends FlxSpriteGroup
{
	// Su maqueta A, «el escaparate» (el, 29/12/2026; .claude/maquetas-trajes): ella en grande con el que se mira, y los cinco en casillas.
	static inline final LEFT_X:Float = 170;
	static inline final TOP:Float = 12; // por encima de la etiqueta de Raymond (y 454), que sale debajo
	static inline final WIDTH:Int = 940;
	static inline final HEIGHT:Int = 436;
	static inline final SHOW_W:Int = 304; // el escaparate
	static inline final SHOW_H:Int = 400;
	static inline final FLOOR:Float = TOP + HEIGHT - 52;
	static inline final CENTER_X:Float = 796; // de lo de la derecha
	static inline final SIDE:Int = 100; // la casilla
	static inline final STEP:Int = 114; // de una a la siguiente
	static inline final CELLS:Float = TOP + 212;
	static inline final ZOOM:Int = 10;
	static inline final WAIST:Int = 42; // al respirar baja lo de encima, un punto del dibujo
	/** De cada traje: el color de su nombre y los dos de su fondo, el borde y la luz. Claros, que el negro se vea entero. */
	static final NAMED:Array<FlxColor> = [0xFFD6D6E8, 0xFFFFFFFF, 0xFF60DC86, 0xFFBE86FF, 0xFF6E96FF];
	static final DEEP:Array<FlxColor> = [0xFF464662, 0xFF787EA0, 0xFF1A603A, 0xFF522C86, 0xFF1C3280];
	static final LIGHT:Array<FlxColor> = [0xFF9696B8, 0xFFCED4EE, 0xFF60BE80, 0xFFA476E0, 0xFF5C7CDC];

	/** El que esta mirando, o el que ya ha pedido. */
	public var picked(get, never):String;

	var at:Int = 0;
	/** En la pregunta: true, el corazon en YES. */
	var yes:Bool = false;
	/** Le han preguntado si esta seguro, y aun no ha contestado. */
	public var asking(default, null):Bool = false;
	var waiting:Bool = false;
	var time:Float = 0;
	/** Lo que lleva de la vuelta que da al ponerse otro; -1, quieta. */
	var turn:Float = -1;
	final names:Array<String> = backend.GameLines.list('suit_names');
	var title:FlxText;
	var backs:Array<FlxSprite> = [];
	var floor:FlxSprite;
	var shade:FlxSprite;
	/** Ella, cortada por la cintura: `[piernas, cuerpo]` por traje. */
	var girls:Array<Array<FlxSprite>> = [];
	/** Las casillas: `[borde, fondo, fondo encendido, cara]`. */
	var cells:Array<Array<FlxSprite>> = [];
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
		add(UndertaleUI.box(LEFT_X, TOP, WIDTH, HEIGHT));
		for (i in 0...PlatformLevels.SUITS.length) backs.push(put(light(SHOW_W, SHOW_H, 8, DEEP[i], LIGHT[i], 0.5, 7), LEFT_X + 18, TOP + 18));
		floor = put(plain(SHOW_W, Std.int(TOP + 18 + SHOW_H - FLOOR)), LEFT_X + 18, FLOOR);
		var middle:Float = LEFT_X + 18 + SHOW_W / 2;
		shade = put(plain(144, 8), middle - 72, FLOOR + 4);
		for (suit in PlatformLevels.SUITS)
		{
			var halves:Array<FlxSprite> = [];
			for (legs in [true, false])
			{
				var girl:FlxSprite = dressed(suit, ZOOM);
				girl.clipRect = legs ? FlxRect.get(0, WAIST, 44, 48 - WAIST) : FlxRect.get(0, 0, 44, WAIST);
				halves.push(put(girl, middle - 23 * ZOOM, FLOOR + 8 - 48 * ZOOM));
			}
			girls.push(halves);
		}
		for (spot in [[54, 60, 2], [270, 104, 2], [62, 250, 1]])
		{
			var star:FlxSprite = new FlxSprite();
			star.frames = Paths.getSparrowAtlas('platform/marisad');
			star.animation.addByPrefix('star', 'star', 6);
			star.animation.play('star', true, false, spot[1] % 4);
			star.scale.set(spot[2], spot[2]);
			star.updateHitbox();
			star.antialiasing = false;
			put(star, LEFT_X + spot[0], TOP + spot[1]);
		}
		add(UndertaleUI.text(CENTER_X - 300, TOP + 38, 600, backend.GameLines.at('platform_labels', 1), FlxColor.WHITE, CENTER, 48));
		add(title = UndertaleUI.text(CENTER_X - 300, TOP + 104, 600, '', FlxColor.WHITE, CENTER, 80));
		for (i => suit in PlatformLevels.SUITS)
		{
			var left:Float = cell(i);
			var face:FlxSprite = dressed(suit, 5);
			face.animation.play('idle');
			face.clipRect = FlxRect.get(15, 18, 16, 15);
			cells.push([
				put(plain(SIDE, SIDE), left, CELLS),
				put(light(SIDE - 10, SIDE - 10, 5, DEEP[i], FlxColor.interpolate(DEEP[i], LIGHT[i], 0.45), 0.55, 4), left + 5, CELLS + 5),
				put(light(SIDE - 10, SIDE - 10, 5, DEEP[i], LIGHT[i], 0.55, 4), left + 5, CELLS + 5),
				put(face, left + 5 + (SIDE - 10 - 80) / 2 - 15 * 5, CELLS + SIDE - 5 - 75 - 18 * 5)
			]);
		}
		for (i => word in ['YES', 'NO'])
		{
			var txt:FlxSprite = UndertaleUI.text(CENTER_X - 150 + i * 220, TOP + 352, 120, word, FlxColor.WHITE, CENTER, 48);
			answers.push(txt);
			add(txt);
			txt.visible = false;
		}
		add(heart = UndertaleUI.heart(2));
		place();
	}

	function put(spr:FlxSprite, x:Float, y:Float):FlxSprite
	{
		spr.setPosition(x, y);
		add(spr);
		return spr;
	}

	/** Donde empieza la casilla `i`. */
	static inline function cell(i:Int):Float
		return CENTER_X - (4 * STEP + SIDE) / 2 + i * STEP;

	static function plain(width:Int, height:Int):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		spr.setGraphicSize(width, height);
		spr.updateHitbox();
		return spr;
	}

	/** Un fondo con la luz en medio, en `steps` escalones y a cuadros de `grain` puntos. */
	static function light(width:Int, height:Int, grain:Int, deep:FlxColor, bright:FlxColor, middle:Float, steps:Int):FlxSprite
	{
		var pixels = new openfl.display.BitmapData(Std.int(width / grain), Std.int(height / grain), false, deep);
		for (y in 0...pixels.height)
			for (x in 0...pixels.width)
			{
				var dx:Float = (x / pixels.width - 0.5) / 0.62;
				var dy:Float = (y / pixels.height - middle) / 0.62;
				pixels.setPixel(x, y, FlxColor.interpolate(bright, deep, Math.round(Math.min(1, Math.sqrt(dx * dx + dy * dy)) * steps) / steps).rgb);
			}
		var spr:FlxSprite = new FlxSprite().loadGraphic(pixels, false, 0, 0, true);
		spr.antialiasing = false;
		spr.scale.set(grain, grain);
		spr.updateHitbox();
		return spr;
	}

	static function dressed(suit:String, zoom:Int):FlxSprite
	{
		var girl:FlxSprite = new FlxSprite();
		girl.frames = Paths.getSparrowAtlas(PlatformLevels.dressed('platform/marisad', suit));
		for (pose in ['front', 'idle', 'back']) girl.animation.addByPrefix(pose, pose + '0', 1, false);
		girl.animation.play('front');
		girl.antialiasing = false;
		girl.scale.set(zoom, zoom);
		girl.updateHitbox();
		return girl;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		if (turn >= 0 && (turn += elapsed) > 0.28) turn = -1;
		pose();
	}

	/** Ella respira y, al ponerse otro, da una vuelta para que se vea entero. */
	function pose()
	{
		var step:Int = turn < 0 ? 3 : Std.int(turn / 0.07);
		var low:Bool = turn < 0 && time % 1.1 > 0.6;
		for (half => girl in girls[at])
		{
			girl.animation.play(['idle', 'back', 'idle', 'front'][Std.int(Math.min(step, 3))]);
			girl.flipX = step == 2;
			girl.y = y + FLOOR + 8 - 48 * ZOOM + (half == 1 && low ? ZOOM : 0);
		}
	}

	inline function get_picked():String
		return PlatformLevels.SUITS[at];

	/** Ya le han preguntado: YES o NO, con el corazon en NO. */
	public function confirm()
	{
		asking = true;
		waiting = yes = false;
		for (txt in answers) txt.visible = true;
		place();
	}

	public function keys(controls:Controls)
	{
		if (waiting) return;
		var move:Int = (controls.justPressed('ow_right') ? 1 : 0) - (controls.justPressed('ow_left') ? 1 : 0);
		if (move != 0) step(move);
		if (asking && controls.justPressed('ow_back')) yes = false;
		else if (!controls.justPressed('ow_accept')) return;
		press();
	}

	/** Al de al lado, o de NO a YES. */
	function step(move:Int)
	{
		if (asking) yes = !yes;
		else
		{
			at = FlxMath.wrap(at + move, 0, PlatformLevels.SUITS.length - 1);
			turn = 0;
		}
		MenuSfx.move();
		place();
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
			place();
		}
	}

	var toured:Int = 0;

	/** En las pruebas: el negro y que si. Con -suit-tour, antes pasa por los cinco. */
	public function auto()
	{
		if (!asking && Sys.args().contains('-suit-tour') && toured++ < PlatformLevels.SUITS.length) step(1);
		else
		{
			if (asking) yes = true;
			press();
		}
	}

	function place()
	{
		for (i => back in backs) back.visible = i == at;
		for (i => halves in girls) for (girl in halves) girl.visible = i == at;
		floor.color = FlxColor.interpolate(DEEP[at], FlxColor.BLACK, 0.35);
		shade.color = FlxColor.interpolate(floor.color, FlxColor.BLACK, 0.5);
		title.text = names[at] ?? '';
		title.color = NAMED[at];
		for (i => parts in cells)
		{
			parts[0].color = i == at ? FlxColor.WHITE : 0xFF606078;
			parts[1].visible = i != at;
			parts[2].visible = i == at;
			parts[3].color = i == at ? FlxColor.WHITE : 0xFF9E9E9E;
		}
		if (asking) heart.setPosition(x + CENTER_X + (yes ? -90 : 130) - 58 - heart.width / 2, y + TOP + 364);
		else heart.setPosition(x + cell(at) + SIDE / 2 - heart.width / 2, y + CELLS + SIDE + 18);
		pose();
	}
}
