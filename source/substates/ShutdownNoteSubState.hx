package substates;

import backend.Raymond;
import lime.system.Clipboard;
import objects.UndertaleUI;

/**
 * La nota de Hellbent, abierta (24/12/2026, lamina 25b): el codigo de 32 caracteres para apagar a Raymond, una frase al margen y dos botones,
 * COPY y CLOSE. Se abre desde KEY ITEMS del inventario. El codigo es el de esta partida (`Raymond.code`). Los sonidos son los de los menus de
 * Undertale (moverse y elegir), y las etiquetas nunca se parten en dos renglones: si no caben, se achican.
 */
class ShutdownNoteSubState extends MusicBeatSubstate
{
	static final INK:FlxColor = 0xFF38241C;
	static inline final X:Float = 410;
	static inline final Y:Float = 82;
	static inline final BOX_W:Int = 240;
	/** El hueco de la etiqueta, a la derecha del corazon. */
	static inline final TEXT_W:Int = BOX_W - 56;
	static inline final TEXT_SIZE:Int = 48;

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
			add(UndertaleUI.box(boxLeft(i), Y + 442, BOX_W, 66));
			var label:FlxText = UndertaleUI.text(0, Y + 448, 0, name, FlxColor.WHITE, LEFT, TEXT_SIZE); // sin ancho: no salta de renglon
			labels.push(label);
			add(label);
			fit(i, name);
		}
		heart = UndertaleUI.heart(2);
		add(heart);
		mark();
	}

	inline function boxLeft(i:Int):Float
		return X + (i == 0 ? 75 : 385);

	/** Pone ese texto en el boton `i`, en un renglon y centrado junto al corazon; si no cabe, con la letra mas pequena (multiplos de 16). */
	function fit(i:Int, content:String)
	{
		var label:FlxText = labels[i];
		label.text = content;
		label.size = TEXT_SIZE;
		while (label.width > TEXT_W && label.size > 16) label.size -= 16;
		label.setPosition(Math.round(boxLeft(i) + 44 + (TEXT_W - label.width) / 2), Y + 448 + (TEXT_SIZE - label.size) / 2);
	}

	function mark()
	{
		for (i => label in labels) label.color = i == cur ? UndertaleUI.YELLOW : FlxColor.WHITE;
		heart.setPosition(boxLeft(cur) + 18, Y + 459);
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
			FlxG.sound.play(Paths.sound('raymond/snd_squeak'), 0.6);
		}
		if (controls.BACK)
		{
			FlxG.sound.play(Paths.sound('raymond/snd_squeak'), 0.6);
			close();
		}
		else if (controls.ACCEPT)
		{
			FlxG.sound.play(Paths.sound('raymond/snd_select'), 0.7);
			if (cur == 1) close();
			else
			{
				// las pruebas (-mute) no escriben en el portapapeles de verdad: tambien es el del escritorio oculto
				if (!Main.isTestRun()) Clipboard.text = Raymond.code();
				fit(0, 'Copied!');
			}
		}
	}
}
