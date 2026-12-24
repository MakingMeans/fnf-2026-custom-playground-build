package substates;

import backend.Raymond;
import lime.system.Clipboard;
import objects.UndertaleUI;

/**
 * La nota de Hellbent, abierta (24/12/2026, lamina 25b): el codigo de 32 caracteres para apagar a Raymond, una frase al margen y dos botones,
 * COPY y CLOSE. Se abre desde KEY ITEMS del inventario. El codigo es el de esta partida (`Raymond.code`).
 */
class ShutdownNoteSubState extends MusicBeatSubstate
{
	static final INK:FlxColor = 0xFF38241C;
	static inline final X:Float = 410;
	static inline final Y:Float = 82;

	var labels:Array<FlxText> = [];
	var heart:FlxSprite;
	var cur:Int = 0;
	var time:Float = 0;

	public function new(camera:FlxCamera)
	{
		super();
		cameras = [camera];
	}

	override function create()
	{
		super.create();
		var shade:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0x90000000);
		shade.scale.set(FlxG.width, FlxG.height);
		shade.updateHitbox();
		shade.scrollFactor.set();
		add(shade);
		var paper:FlxSprite = new FlxSprite(X, Y).loadGraphic(Paths.image('raymond/note_paper'));
		paper.scrollFactor.set();
		add(paper);

		add(UndertaleUI.text(X, Y + 40, 700, 'SHUTDOWN CODE', INK, CENTER, 64));
		var line:FlxSprite = new FlxSprite(X + 90, Y + 118).makeGraphic(520, 3, INK);
		line.scrollFactor.set();
		add(line);
		var code:String = Raymond.code();
		for (i in 0...8)
			add(UndertaleUI.text(X + 116 + (i % 4) * 156 - 80, Y + 132 + Std.int(i / 4) * 64, 160, code.substr(i * 4, 4), INK, CENTER, 64));

		for (i => name in ['COPY', 'CLOSE'])
		{
			var left:Float = X + (i == 0 ? 90 : 410);
			add(UndertaleUI.box(left, Y + 442, 210, 66));
			var label:FlxText = UndertaleUI.text(left + 40, Y + 448, 160, name, FlxColor.WHITE, CENTER, 48);
			labels.push(label);
			add(label);
		}
		heart = UndertaleUI.heart(2);
		add(heart);
		mark();
	}

	function mark()
	{
		for (i => label in labels) label.color = i == cur ? UndertaleUI.YELLOW : FlxColor.WHITE;
		heart.setPosition(X + (cur == 0 ? 90 : 410) + 18, Y + 459);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		if (time < 0.15) return; // la pulsacion que la abrio no la cierra
		if (controls.UI_LEFT_P || controls.UI_RIGHT_P)
		{
			cur = 1 - cur;
			mark();
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		}
		if (controls.BACK || (controls.ACCEPT && cur == 1))
		{
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
			close();
		}
		else if (controls.ACCEPT)
		{
			Clipboard.text = Raymond.code();
			labels[0].text = 'Copied!';
			FlxG.sound.play(Paths.sound('cards/equip'));
		}
	}
}
