package states;

import backend.DanmakuData;
import flixel.addons.display.FlxBackdrop;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxAxes;

/**
 * Menu de Extras (boton EXTRAS del menu principal): los minijuegos danmaku de los castillos, para jugarlos cuando se
 * quiera. Un jefe sale en la lista en cuanto se ha visto en su castillo; los demas, como "???".
 * Mismo marco que el minijuego: a la izquierda el jefe elegido sobre su fondo, a la derecha la lista.
 */
class ExtrasState extends MusicBeatState
{
	/** Depuracion (Main -extras-all): todos los jefes disponibles aunque no se hayan visto. */
	public static var showAll:Bool = false;

	var selected:Int = 0;
	var rows:Array<FlxText> = [];
	var subRows:Array<FlxText> = [];
	var fieldBg:FlxBackdrop;
	var preview:FlxSprite;
	var nameText:FlxText;
	var infoText:FlxText;
	var musicText:FlxText;
	var lastField:String = null;
	var leaving:Bool = false;

	public function new(?select:String)
	{
		super();
		var i:Int = select == null ? -1 : DanmakuData.LIST.indexOf(select);
		if (i > -1) selected = i;
	}

	override function create()
	{
		persistentUpdate = true;
		MainMenuState.ensureMenuMusic(true);

		// el fondo del jefe elegido se repite en vertical; el marco va encima y solo deja verlo por el hueco del campo
		fieldBg = new FlxBackdrop(null, FlxAxes.Y);
		fieldBg.antialiasing = false;
		fieldBg.velocity.y = 40; // a x2: 20 px/s del campo, como en el minijuego
		add(fieldBg);
		var shade:FlxSprite = new FlxSprite(16, 8).makeGraphic(640, 704, 0x40000000);
		add(shade);
		var frame:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/frame'));
		frame.antialiasing = false;
		frame.setGraphicSize(FlxG.width, FlxG.height);
		frame.updateHitbox();
		add(frame);

		preview = new FlxSprite();
		preview.frames = Paths.getSparrowAtlas('danmaku/sprites');
		preview.antialiasing = false;
		add(preview);
		// letras de Touhou Tales of Danmaku, como el minijuego (DanmakuState)
		nameText = text(16, 466, 640, '', 48, 0xFFFFD700, FlxTextAlign.CENTER);
		infoText = text(56, 526, 560, '', 32, FlxColor.WHITE, FlxTextAlign.CENTER);
		musicText = text(56, 574, 560, '', 16, 0xFFC8C8DC, FlxTextAlign.CENTER);
		musicText.borderSize = 1;

		text(669, 26, 600, 'EXTRAS', 48, 0xFFFFD700, FlxTextAlign.CENTER);
		text(669, 82, 600, 'Castle danmaku', 32, 0xFFC8C8DC, FlxTextAlign.CENTER);
		for (i in 0...DanmakuData.LIST.length)
		{
			rows.push(text(694, 134 + i * 60, 560, '', 32, FlxColor.WHITE));
			subRows.push(text(730, 168 + i * 60, 520, '', 16, 0xFF8C8CAA, null, 'PressStart2P-Regular.ttf'));
		}
		text(694, 650, 560, 'ACCEPT  play     BACK  return', 32, 0xFF8C8CAA);

		refresh();
		super.create();
	}

	function text(x:Float, y:Float, w:Float, str:String, size:Int, color:FlxColor, ?align:FlxTextAlign, ?font:String):FlxText
	{
		var t:FlxText = new FlxText(x, y, w, str, size);
		t.setFormat(Paths.font(font == null ? 'sburbits.ttf' : font), size, color, align == null ? FlxTextAlign.LEFT : align,
			FlxTextBorderStyle.OUTLINE, 0xFF000000);
		t.borderSize = 2;
		t.antialiasing = false;
		add(t);
		return t;
	}

	inline function available(id:String):Bool
	{
		return showAll || DanmakuData.isSeen(id);
	}

	function refresh()
	{
		for (i => id in DanmakuData.LIST)
		{
			var data:Dynamic = DanmakuData.load(id);
			var castle:String = DanmakuData.str(data, 'castle', 'Castle');
			var mark:String = i == selected ? '> ' : '  ';
			if (available(id) && data != null)
			{
				rows[i].text = mark + castle.toUpperCase() + '  ' + DanmakuData.str(data, 'name', id);
				var hi:Float = DanmakuData.hiScore(id);
				subRows[i].text = (DanmakuData.isCleared(id) ? 'CLEARED' : 'NOT CLEARED') + (hi > 0 ? '   HI ' + Std.string(Std.int(hi)) : '');
			}
			else
			{
				rows[i].text = mark + castle.toUpperCase() + '  ???';
				subRows[i].text = 'Reach this castle to unlock it';
			}
			rows[i].color = i == selected ? 0xFFFFD700 : (available(id) ? FlxColor.WHITE : 0xFF6E6E8C);
		}

		var id:String = DanmakuData.LIST[selected];
		var data:Dynamic = DanmakuData.load(id);
		var open:Bool = available(id) && data != null;
		var field:String = DanmakuData.str(data, 'field', 'bowser');
		if (field != lastField)
		{
			lastField = field;
			fieldBg.loadGraphic(Paths.image('danmaku/fields/$field'));
			fieldBg.scale.set(2, 2);
			fieldBg.updateHitbox();
			fieldBg.x = 16;
		}
		preview.animation.destroyAnimations();
		preview.animation.addByPrefix('idle', 'boss_$id', 6, true);
		preview.animation.play('idle');
		preview.scale.set(5, 5); // los jefes miden 40x40 (estilo ToD)
		preview.updateHitbox();
		preview.setPosition(336 - preview.width / 2, 260 - preview.height / 2);
		preview.color = open ? FlxColor.WHITE : FlxColor.BLACK;
		nameText.text = open ? DanmakuData.str(data, 'name', id) : '???';
		infoText.text = open ? DanmakuData.str(data, 'place', '') : '';
		musicText.text = open ? 'Music: ' + DanmakuData.str(data, 'musicTitle', '') : '';
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (leaving) return;

		if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			selected = FlxMath.wrap(selected + (controls.UI_UP_P ? -1 : 1), 0, DanmakuData.LIST.length - 1);
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.5);
			refresh();
		}
		if (controls.BACK)
		{
			leaving = true;
			FlxG.sound.play(Paths.sound('cancelMenu'));
			MusicBeatState.switchState(new MainMenuState());
		}
		else if (controls.ACCEPT)
		{
			var id:String = DanmakuData.LIST[selected];
			if (!available(id) || DanmakuData.load(id) == null)
			{
				FlxG.sound.play(Paths.sound('cancelMenu'));
				return;
			}
			leaving = true;
			FlxG.sound.play(Paths.sound('confirmMenu'));
			if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.6, 0);
			new FlxTimer().start(0.6, function(_) MusicBeatState.switchState(new DanmakuState(id, false)));
		}
	}
}
