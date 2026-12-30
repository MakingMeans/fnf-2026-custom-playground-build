package substates;

import backend.Souls;
import objects.UndertaleUI;

/**
 * La nota de un alma, abierta (el usuario, 25/12/2026): quien era por su color, sus ultimos momentos y, al dorso, el codigo. Sale al ganarla en el mapa y
 * se relee desde KEY ITEMS del inventario; alli, con varias (`all`), izquierda y derecha pasan de una a otra. Detras de la de un alma que ya ha
 * contestado (SOUL) va otra hoja con lo que dijo.
 */
class SoulNoteSubState extends MusicBeatSubstate
{
	static final INK:FlxColor = 0xFF38241C;
	static final FADED:FlxColor = 0xFF7A5A44;
	static final CODE:FlxColor = 0xFFA01820;
	static inline final X:Float = 290;
	static inline final Y:Float = 82;
	static inline final W:Int = 700;

	/** Las hojas: la nota de cada una y, si ha contestado, lo que dijo. */
	var notes:Array<{note:SoulNote, answer:Bool}>;
	var cur:Int = 0;
	var page:FlxTypedGroup<FlxSprite>;
	var arrow:FlxSprite;
	var time:Float = 0;

	public function new(camera:FlxCamera, notes:Array<SoulNote>)
	{
		super();
		cameras = [camera];
		this.notes = [];
		for (note in notes)
		{
			this.notes.push({note: note, answer: false});
			if (notes.length > 1 && Souls.heard(note.soul)) this.notes.push({note: note, answer: true}); // solo al releerlas
		}
	}

	override function create()
	{
		super.create();
		var shade:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0xB0000000);
		shade.scale.set(FlxG.width, FlxG.height);
		shade.updateHitbox();
		shade.scrollFactor.set();
		add(shade);
		var paper:FlxSprite = new FlxSprite(X, Y).loadGraphic(Paths.image('raymond/soul_paper'));
		paper.scrollFactor.set();
		add(paper);
		add(page = new FlxTypedGroup<FlxSprite>());
		add(arrow = UndertaleUI.arrow(X + W - 60, Y + 492));
		arrow.color = INK;
		write();
		FlxG.sound.play(Paths.sound(notes.length > 1 ? 'cards/equip' : 'gaster_shop/levelup'));
	}

	function write()
	{
		for (spr in page.members) if (spr != null) spr.destroy();
		page.clear();
		var note:SoulNote = notes[cur].note;
		var answer:Bool = notes[cur].answer;
		var title:FlxText = UndertaleUI.text(X, Y + 32, W, note.soul.toUpperCase(), INK, CENTER, 48);
		page.add(title);
		for (side in [-1, 1]) // con borde: el amarillo sobre el papel no se veria
		{
			var x:Float = X + W / 2 + side * 200 - 20;
			for (border in [[-3, 0], [3, 0], [0, -3], [0, 3]]) page.add(soul(x + border[0], Y + 42 + border[1], INK));
			page.add(soul(x, Y + 42, Souls.color(note.soul)));
		}
		var line:FlxSprite = new FlxSprite(X + 70, Y + 100).makeGraphic(W - 140, 3, FADED);
		line.scrollFactor.set();
		page.add(line);
		if (answer)
		{
			page.add(UndertaleUI.text(X, Y + 126, W, backend.GameLines.at('soul_paper'), FADED, CENTER));
			for (i => text in note.says.split('\n')) page.add(UndertaleUI.text(X + 60, Y + 186 + i * 76, W - 120, text, INK, CENTER));
		}
		else
		{
			for (i => text in note.text.split('\n')) page.add(UndertaleUI.text(X + 56, Y + 116 + i * 38, W - 80, text, INK));
			page.add(UndertaleUI.text(X, Y + 398, W, backend.GameLines.at('soul_paper', 1), FADED, CENTER));
			page.add(UndertaleUI.text(X, Y + 432, W, note.code, CODE, CENTER, 48));
		}
		if (notes.length > 1) page.add(UndertaleUI.text(X, Y + 488, W, '<  ${cur + 1} / ${notes.length}  >', FADED, CENTER));
	}

	function soul(x:Float, y:Float, color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = Souls.heart(color, 2.5);
		spr.setPosition(x, y);
		return spr;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		arrow.visible = notes.length < 2 && UndertaleUI.blink(time);
		if (time < 0.15) return; // la pulsacion que la abrio no la cierra
		if (notes.length > 1 && (controls.UI_LEFT_P || controls.UI_RIGHT_P))
		{
			cur = FlxMath.wrap(cur + (controls.UI_RIGHT_P ? 1 : -1), 0, notes.length - 1);
			write();
			FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		}
		else if (controls.justPressed('ow_accept') || controls.justPressed('ow_back') || controls.ACCEPT || controls.BACK)
		{
			FlxG.sound.play(Paths.sound('overworld/back'), 0.7);
			close();
		}
	}
}
