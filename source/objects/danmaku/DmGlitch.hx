package objects.danmaku;

import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import openfl.geom.Rectangle;

/**
 * La build rota de la ultima batalla de Raymond (`raymond2`, 24/12/2026): tiras corridas, ceros y unos y ventanas de error **sobre el fondo**, por debajo de
 * las balas y de todo lo que hay que ver. Va a mas con `level` (0 a 1: lo que lleva de sus ataques). Sin «Flashing Lights» nada parpadea: solo se mueve.
 */
class DmGlitch extends FlxTypedGroup<FlxSprite>
{
	static final COLORS:Array<FlxColor> = [0xFF5A0A30, 0xFF3A0A6A, 0xFF101018, 0xFF7A1A8A];
	static final ERRORS:Array<String> = ['is not responding', 'CANNOT DELETE', 'Access denied', 'RAM: 99%', 'All or nothing?', 'mine mine mine', 'Out of memory', 'Do you even win?'];
	static inline final WIN_W:Int = 88;
	static inline final WIN_H:Int = 38;

	public var level:Float = 0;

	var fieldW:Float;
	var fieldH:Float;
	var strips:Array<FlxSprite> = [];
	var bits:Array<FlxText> = [];
	var windows:Array<FlxSprite> = [];
	var stripClock:Float = 0;
	var windowClock:Float = 2;
	var nextWindow:Int = 0;

	public function new(fieldW:Float, fieldH:Float)
	{
		super();
		this.fieldW = fieldW;
		this.fieldH = fieldH;
		for (i in 0...10)
		{
			var s:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
			s.origin.set(0, 0);
			s.visible = false;
			strips.push(s);
			add(s);
		}
		for (i in 0...12)
		{
			var t:FlxText = new FlxText(FlxG.random.float(0, fieldW - 8), FlxG.random.float(-fieldH, fieldH), 10, '', 8);
			t.setFormat(Paths.font('vcr.ttf'), 8, 0xFF9A50C0);
			t.text = [for (n in 0...8) FlxG.random.bool() ? '1' : '0'].join('\n');
			t.alpha = 0.55;
			t.visible = false;
			bits.push(t);
			add(t);
		}
		for (i in 0...3)
		{
			var w:FlxSprite = window(ERRORS[i]);
			w.visible = false;
			windows.push(w);
			add(w);
		}
	}

	/** Una ventanita de error, dibujada una vez. */
	function window(text:String):FlxSprite
	{
		var w:FlxSprite = new FlxSprite().makeGraphic(WIN_W, WIN_H, 0xFFC8C4D0, true);
		w.pixels.fillRect(new Rectangle(1, 1, WIN_W - 2, 11), 0xFF5A1478);
		w.pixels.fillRect(new Rectangle(WIN_W - 11, 3, 8, 7), 0xFFD03050);
		w.pixels.fillRect(new Rectangle(WIN_W / 2 - 18, WIN_H - 12, 36, 9), 0xFF8A8496);
		function print(x:Float, y:Float, width:Float, value:String, color:FlxColor)
		{
			var t:FlxText = new FlxText(0, 0, width, value, 8);
			t.setFormat(Paths.font('vcr.ttf'), 8, color, CENTER);
			w.stamp(t, Std.int(x), Std.int(y));
			t.destroy();
		}
		print(0, 1, WIN_W - 12, 'Raymond.exe', FlxColor.WHITE);
		print(0, 16, WIN_W, text, 0xFF14101C);
		print(0, WIN_H - 13, WIN_W, 'OK', 0xFF14101C);
		w.dirty = true;
		w.alpha = 0.38;
		return w;
	}

	public function tick(dt:Float)
	{
		var flashing:Bool = ClientPrefs.data.flashing;
		stripClock -= dt;
		if (stripClock <= 0)
		{
			stripClock = flashing ? FlxG.random.float(0.08, 0.3) : FlxG.random.float(0.8, 1.6);
			var shown:Int = Std.int(2 + level * (strips.length - 2));
			for (i => s in strips)
			{
				s.visible = i < shown && FlxG.random.bool(flashing ? 75 : 100);
				if (!s.visible) continue;
				s.setPosition(FlxG.random.float(-60, fieldW - 20), FlxG.random.float(0, fieldH));
				s.scale.set(FlxG.random.float(30, 140 + 160 * level), FlxG.random.float(1, 4 + 10 * level));
				s.color = FlxG.random.getObject(COLORS);
				s.alpha = 0.55;
			}
		}
		var rows:Int = Std.int(4 + level * (bits.length - 4));
		for (i => t in bits)
		{
			t.visible = i < rows;
			t.y += (24 + 6 * (i % 4)) * (1 + level) * dt;
			if (t.y > fieldH) t.setPosition(FlxG.random.float(0, fieldW - 8), -90);
		}
		windowClock -= dt;
		if (windowClock <= 0)
		{
			windowClock = 4.5 - 3 * level;
			var i:Int = nextWindow++ % windows.length;
			var old:FlxSprite = windows[i];
			var w:FlxSprite = window(FlxG.random.getObject(ERRORS));
			// a los lados, por turnos y a alturas distintas: en medio tapaban a la jefa y se amontonaban
			var x:Float = i % 2 == 0 ? FlxG.random.float(4, 30) : fieldW - WIN_W - FlxG.random.float(4, 30);
			w.setPosition(x, 40 + i * 80 + FlxG.random.float(0, 40));
			w.cameras = old.cameras;
			replace(old, w);
			old.destroy();
			windows[i] = w;
		}
	}
}
