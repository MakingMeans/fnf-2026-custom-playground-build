package states;

import backend.DanmakuData;
import backend.DanmakuKeys;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.transition.FlxTransitionableState;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxAxes;

/**
 * Menu de Extras (boton EXTRAS del menu principal): los niveles danmaku de los castillos (DanmakuData.LIST), para jugarlos cuando se
 * quiera. Un nivel sale en la lista en cuanto se ha entrado en su castillo; los demas, como "???". Al elegirlo se pasa por la pantalla
 * de Reimu y Marisa (DanmakuSelectState). Mismo marco que el minijuego: a la izquierda el jefe sobre su fondo, a la derecha la lista.
 * A esa pantalla se pasa, y se vuelve, sin fundido (19/12, peticion del usuario): la lista y el jefe se van por los lados, se cambia de
 * pantalla con solo el fondo y el marco a la vista (iguales en las dos) y alli se abre el marco y entran las fichas.
 * Los sonidos son los del menu principal (Touhou 11).
 */
class ExtrasState extends MusicBeatState
{
	/** Depuracion (Main -extras-all): todos los niveles disponibles aunque no se hayan visto. */
	public static var showAll:Bool = false;
	/** Solo pruebas (`-extras-records` con -mute): records inventados para la captura. */
	public static var demoRecords:Bool = false;
	/** Solo pruebas (`-extras-14`): la lista de los catorce castillos (los 4 a 14 aun no estan en `DanmakuData.LIST`), para probar el desplazamiento. Los no vistos salen como «???». */
	public static var testAllCastles:Bool = false;

	/** Filas que caben a la vez en la lista: con mas niveles, se desplaza (22/12/2026, bloque 3). */
	public static inline final VISIBLE:Int = 8;
	static inline final ROW_STEP:Int = 60;
	static inline final LIST_Y:Int = 134;

	/** Los niveles de la lista: los de Extras (`DanmakuData.LIST`) o, con `-extras-14`, los catorce castillos. */
	public static function levelList():Array<String>
	{
		#if debug
		if (testAllCastles) return [for (i in 1...15) 'castle$i'];
		#end
		return DanmakuData.LIST;
	}

	/** Volviendo de elegir personaje: por donde iba el fondo. La lista entra deslizandose. */
	public static var slideFrom:Null<Float> = null;
	public static inline final SLIDE:Float = 0.35;
	public static inline final SFX_MOVE:String = 'touhou/menu_select';
	public static inline final SFX_OK:String = 'touhou/menu_ok';
	public static inline final SFX_BACK:String = 'touhou/menu_cancel';
	public static inline final SFX_LOCKED:String = 'touhou/menu_invalid';

	var selected:Int = 0;
	/** La primera fila que se ve (de `levelList()`): la lista se desplaza de fila en fila. */
	var top:Int = 0;
	var rows:Array<FlxText> = [];
	/** La banda azul de lo elegido (22/12/2026, con el aire de los menus de Touhou 11: lo elegido en una banda, lo demas apagado). */
	var band:FlxSprite;
	var subRows:Array<FlxText> = [];
	var fieldBg:FlxBackdrop;
	var preview:FlxSprite;
	var nameText:FlxText;
	var infoText:FlxText;
	var musicText:FlxText;
	/** Records del nivel elegido: cartas capturadas, intentos y mejor tiempo (22/12/2026). */
	var recordText:FlxText;
	var frame:FlxSprite;
	var lastField:String = null;
	var leaving:Bool = false;
	/** «3 / 14» y las flechas de «hay mas» arriba y abajo (solo si no cabe todo). */
	var counter:FlxText;
	var moreUp:FlxSprite;
	var moreDown:FlxSprite;

	public function new(?select:String)
	{
		super();
		var i:Int = select == null ? -1 : levelList().indexOf(select);
		if (i > -1) selected = i;
		top = Std.int(Math.max(0, Math.min(selected - VISIBLE + 1, levelList().length - VISIBLE)));
		if (selected < VISIBLE) top = 0;
	}

	override function create()
	{
		var from:Null<Float> = slideFrom;
		slideFrom = null;
		if (from != null) FlxTransitionableState.skipNextTransOut = true;
		persistentUpdate = true;
		MainMenuState.ensureMenuMusic(true);
		if (demoRecords) DanmakuData.seedDemoRecords();

		// el fondo del nivel elegido se repite en vertical; el marco va encima y solo deja verlo por el hueco del campo
		fieldBg = new FlxBackdrop(null, FlxAxes.Y);
		fieldBg.antialiasing = false;
		fieldBg.velocity.y = 40; // a x2: 20 px/s del campo, como en el minijuego
		add(fieldBg);
		frame = new FlxSprite();
		frame.antialiasing = false;
		add(frame);

		preview = new FlxSprite();
		preview.frames = Paths.getSparrowAtlas('danmaku/sprites');
		preview.antialiasing = false;
		add(preview);
		// letras de Touhou Tales of Danmaku, como el minijuego (DanmakuState)
		nameText = text(16, 466, 640, '', 48, 0xFFFFD700, FlxTextAlign.CENTER);
		infoText = text(56, 526, 560, '', 32, FlxColor.WHITE, FlxTextAlign.CENTER);
		musicText = text(56, 574, 560, '', 16, 0xFFB4B4D2, FlxTextAlign.CENTER);
		musicText.borderSize = 1;
		recordText = text(56, 618, 560, '', 16, 0xFFB4DCFF, FlxTextAlign.CENTER);
		recordText.borderSize = 1;

		var title:FlxText = text(669, 26, 600, 'EXTRAS', 48, 0xFF58A8FF, FlxTextAlign.CENTER);
		title.setBorderStyle(FlxTextBorderStyle.OUTLINE, FlxColor.WHITE, 2);
		text(669, 82, 600, 'Castle danmaku', 32, 0xFFB4B4D2, FlxTextAlign.CENTER);
		var count:Int = levelList().length;
		// el contador de la lista («3 / 14»), a la derecha del subtitulo, solo si la lista se desplaza
		counter = text(1052, 92, 200, '', 16, 0xFFB4B4D2, FlxTextAlign.RIGHT, 'PressStart2P-Regular.ttf');
		counter.visible = count > VISIBLE;
		// la banda de lo elegido: 64 de alto (antes 62) para que el contorno del texto de la 2.a linea no toque su borde inferior
		band = new FlxSprite(680, LIST_Y - 6).makeGraphic(576, 64, 0xFF9CC4FF);
		band.pixels.fillRect(new openfl.geom.Rectangle(2, 2, 572, 60), 0xE0102C70);
		band.dirty = true;
		add(band);
		for (i in 0...Std.int(Math.min(count, VISIBLE)))
		{
			rows.push(text(694, LIST_Y + i * ROW_STEP, 560, '', 32, FlxColor.WHITE));
			subRows.push(text(730, LIST_Y + 34 + i * ROW_STEP, 520, '', 16, 0xFF8C8CAA, null, 'PressStart2P-Regular.ttf'));
		}
		// las flechas de «hay mas»: a la derecha, sin pisar el titulo ni la leyenda
		moreUp = arrow(1238, 112, false);
		moreDown = arrow(1238, 622, true);
		// la leyenda de abajo, como en elegir jugable (tecla dorada y verbo blanco): las teclas o botones que de verdad aceptan y vuelven (`DanmakuKeys`), sobre una franja oscura
		var strip:FlxSprite = new FlxSprite(680, 644).makeGraphic(576, 52, 0xFF060A10);
		strip.alpha = 0.8;
		add(strip);
		for (i in 0...2)
		{
			legendKeys.push(text(694 + i * 300, 662, 0, '', 16, 0xFFFFD700, null, 'PressStart2P-Regular.ttf'));
			legendKeys[i].borderSize = 2;
			legendVerbs.push(text(694 + i * 300, 652, 0, i == 0 ? 'Play' : 'Back', 32, FlxColor.WHITE));
		}
		refreshKeys();

		refresh();
		super.create();
		if (from == null) return;
		fieldBg.y = from;
		leaving = true;
		slide(false, function() leaving = false);
	}

	var legendKeys:Array<FlxText> = [];
	var legendVerbs:Array<FlxText> = [];
	var legendPad:Bool = false;

	/** Las dos leyendas de abajo (aceptar y volver) con el dispositivo que se use ahora. */
	function refreshKeys()
	{
		legendPad = DanmakuKeys.pad();
		legendKeys[0].text = DanmakuKeys.accept();
		legendKeys[1].text = DanmakuKeys.back();
		for (i in 0...2) legendVerbs[i].x = legendKeys[i].x + legendKeys[i].width + 10;
	}

	/** El triangulo de «hay mas» (14x8, blanco): hacia abajo o, si no, hacia arriba. */
	function arrow(x:Float, y:Float, down:Bool):FlxSprite
	{
		var a:FlxSprite = new FlxSprite(x, y).makeGraphic(14, 8, FlxColor.TRANSPARENT, true);
		for (row in 0...4)
			a.pixels.fillRect(new openfl.geom.Rectangle(down ? row * 2 : (3 - row) * 2, row * 2, down ? 14 - row * 4 : row * 4 + 2, 2), FlxColor.WHITE);
		a.antialiasing = false;
		add(a);
		return a;
	}

	/** La lista sale por la derecha, los rotulos del nivel por abajo y el jefe por arriba (o entran, si `out` es false). */
	function slide(out:Bool, done:Void->Void)
	{
		for (obj in members)
		{
			var spr:FlxSprite = Std.downcast(obj, FlxSprite);
			if (spr == null || spr == frame || spr == fieldBg) continue;
			var way:Dynamic = spr == preview ? {y: spr.y - 520} : (spr.x > 656 ? {x: spr.x + 640} : {y: spr.y + 270});
			if (out) FlxTween.tween(spr, way, SLIDE, {ease: FlxEase.quadIn});
			else FlxTween.tween(spr, way, SLIDE, {ease: FlxEase.quadIn, type: BACKWARD});
		}
		new FlxTimer().start(SLIDE, function(_:FlxTimer) done());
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
		var ids:Array<String> = levelList();
		// la ventana de 8 filas sigue a lo elegido (se desplaza de fila en fila)
		if (selected < top) top = selected;
		else if (selected > top + VISIBLE - 1) top = selected - VISIBLE + 1;
		for (slot in 0...rows.length)
		{
			var i:Int = top + slot;
			var id:String = ids[i];
			var data:Dynamic = DanmakuData.load(id);
			var castle:String = DanmakuData.str(data, 'castle', 'Castle ' + (i + 1));
			var open:Bool = available(id) && data != null;
			if (open)
			{
				rows[slot].text = castle.toUpperCase() + '  ' + DanmakuData.str(data, 'place', id);
				var hi:Float = DanmakuData.hiScore(id);
				subRows[slot].text = (DanmakuData.isCleared(id) ? 'CLEARED' : 'NOT CLEARED') + (hi > 0 ? '   HI ' + DanmakuData.commas(hi) : '');
			}
			else
			{
				rows[slot].text = castle.toUpperCase() + '  ???';
				subRows[slot].text = 'Reach this castle to unlock it';
			}
			// colores de la guia de estilo: elegida en blanco; abiertas B4B4D2; cerradas 7A7A98; subtitulos 8C8CAA (B4B4D2 sobre la banda)
			var sel:Bool = i == selected;
			rows[slot].color = sel ? FlxColor.WHITE : (open ? 0xFFB4B4D2 : 0xFF7A7A98);
			rows[slot].setBorderStyle(sel ? FlxTextBorderStyle.OUTLINE : FlxTextBorderStyle.NONE, 0xFF000000, 2);
			subRows[slot].color = sel ? 0xFFB4B4D2 : (open ? 0xFF8C8CAA : 0xFF7A7A98);
		}
		band.y = LIST_Y - 6 + (selected - top) * ROW_STEP;
		counter.text = (selected + 1) + ' / ' + ids.length;
		moreUp.visible = top > 0;
		moreDown.visible = top + VISIBLE < ids.length;

		var id:String = ids[selected];
		var data:Dynamic = DanmakuData.load(id);
		var open:Bool = available(id) && data != null;
		if (id != lastField)
		{
			lastField = id;
			frame.loadGraphic(Paths.image('danmaku/frames/$id'));
			frame.setGraphicSize(FlxG.width, FlxG.height);
			frame.updateHitbox();
			fieldBg.loadGraphic(Paths.image('danmaku/fields/$id'));
			fieldBg.scale.set(2, 2);
			fieldBg.updateHitbox();
			fieldBg.x = 16;
		}
		preview.animation.destroyAnimations();
		preview.animation.addByPrefix('idle', 'boss_' + DanmakuData.str(data, 'boss', id) + '_', 8, true);
		preview.animation.play('idle');
		preview.scale.set(7, 7); // los jefes de ToD miden 32x32
		preview.updateHitbox();
		preview.setPosition(336 - preview.width / 2, 260 - preview.height / 2);
		preview.color = open ? FlxColor.WHITE : FlxColor.BLACK;
		nameText.text = open ? DanmakuData.str(data, 'name', id) : '???';
		infoText.text = open ? DanmakuData.str(data, 'place', '') : '';
		recordText.text = open ? 'CAPTURED ' + DanmakuData.cardsCaptured(id) + ' / ' + DanmakuData.cardNames(id).length + '    TRIES ' + DanmakuData.tries(id) + '    BEST ' + (DanmakuData.bestTime(id) > 0 ? DanmakuData.clockText(DanmakuData.bestTime(id)) : '--:--') : '';
		musicText.text = open ? 'Music: ' + DanmakuData.str(data, 'bossTitle', DanmakuData.str(data, 'musicTitle', '')) : '';
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (leaving) return;
		if (DanmakuKeys.pad() != legendPad) refreshKeys();

		if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			selected = FlxMath.wrap(selected + (controls.UI_UP_P ? -1 : 1), 0, levelList().length - 1);
			FlxG.sound.play(Paths.sound(SFX_MOVE));
			refresh();
		}
		if (controls.BACK)
		{
			leaving = true;
			FlxG.sound.play(Paths.sound(SFX_BACK));
			MusicBeatState.switchState(new MainMenuState());
		}
		else if (controls.ACCEPT)
		{
			var id:String = levelList()[selected];
			if (!available(id) || DanmakuData.load(id) == null)
			{
				FlxG.sound.play(Paths.sound(SFX_LOCKED));
				return;
			}
			leaving = true;
			FlxG.sound.play(Paths.sound(SFX_OK));
			slide(true, function()
			{
				DanmakuSelectState.slideFrom = fieldBg.y;
				FlxTransitionableState.skipNextTransIn = true;
				MusicBeatState.switchState(new DanmakuSelectState(id, false));
			});
		}
	}
}
