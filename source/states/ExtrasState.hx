package states;

import backend.DanmakuData;
import flixel.FlxCamera;
import flixel.addons.transition.FlxTransitionableState;
import flixel.group.FlxSpriteGroup;
import objects.danmaku.DmMenu;

/**
 * Menu de Extras (boton EXTRAS del menu principal): los niveles danmaku de los castillos (DanmakuData.LIST), para jugarlos cuando se quiera. Un nivel
 * sale en cuanto se ha entrado en su castillo; los demas, como «? ? ?». Al elegirlo se pasa por la pantalla de Reimu y Marisa (DanmakuSelectState).
 *
 * Desde el 23/12/2026 es el «Stage Select» de Touhou 11 (maqueta 01A, elegida por el usuario): la tela de sus menus del color del castillo, una tarjeta
 * blanca con flores por nivel (la elegida en color y mas grande, las demas en gris), una estrella por carta de hechizo (llena si se ha capturado), el
 * cartel «Clear'd!» y, a la derecha, la jefa con su apodo y los records. Caben cinco; con mas, la lista se desplaza.
 * A la pantalla de elegir jugable se pasa, y se vuelve, sin fundido: la lista se va por la izquierda y la jefa por la derecha, sobre la misma tela.
 */
class ExtrasState extends MusicBeatState
{
	/** Depuracion (Main -extras-all): todos los niveles disponibles aunque no se hayan visto. */
	public static var showAll:Bool = false;
	/** Solo pruebas (`-extras-records` con -mute): records inventados para la captura. */
	public static var demoRecords:Bool = false;
	/** Solo pruebas (`-extras-at <n>`): empieza en ese nivel. */
	public static var debugAt:Int = -1;

	/** Tarjetas que caben a la vez. */
	public static inline final VISIBLE:Int = 5;
	static inline final SLIDE:Float = 0.35;
	public static inline final SFX_MOVE:String = 'touhou/menu_select';
	public static inline final SFX_OK:String = 'touhou/menu_ok';
	public static inline final SFX_BACK:String = 'touhou/menu_cancel';
	public static inline final SFX_LOCKED:String = 'touhou/menu_invalid';

	/** Volviendo de elegir personaje: la lista entra deslizandose, sin fundido. */
	public static var fromSelect:Bool = false;

	/** El retrato de la jefa: su alto, su centro y donde empieza. */
	static inline final BOSS_H:Float = 640;
	static inline final BOSS_X:Float = 980;
	static inline final BOSS_Y:Float = 90;

	var selected:Int = 0;
	/** La primera tarjeta que se ve: la lista se desplaza de una en una. */
	var top:Int = 0;
	var leaving:Bool = false;

	var cloth:DmCloth;
	var camList:FlxCamera;
	var camSide:FlxCamera;
	var cards:Array<StageCard> = [];
	var boss:DmFigure;
	var bossIn:Float = 1;
	var info:FlxSpriteGroup;
	var nameplate:FlxSprite;
	var hiText:FlxText;
	var bestText:FlxText;
	var cardsText:FlxText;
	var triesText:FlxText;
	var musicText:FlxText;
	var counter:FlxText;
	/** Los niveles que se ven: los catorce castillos y, ya ganadas, las dos batallas de Raymond. */
	var ids:Array<String> = DanmakuData.menuList(showAll);
	var moreUp:FlxSprite;
	var moreDown:FlxSprite;

	public function new(?select:String)
	{
		super();
		var i:Int = select == null ? -1 : ids.indexOf(select);
		if (i > -1) selected = i;
		#if debug
		if (debugAt > -1) selected = Std.int(Math.min(debugAt, ids.length - 1));
		#end
	}

	override function create()
	{
		var slideIn:Bool = fromSelect;
		fromSelect = false;
		if (slideIn) FlxTransitionableState.skipNextTransOut = true;
		persistentUpdate = true;
		MainMenuState.ensureMenuMusic(true);
		if (demoRecords) DanmakuData.seedDemoRecords();
		if (Main.fpsVar != null) Main.fpsVar.visible = false; // taparia el titulo (vuelve en destroy)
		super.create(); // antes que las camaras: las reinicia

		cloth = new DmCloth();
		add(cloth);
		camSide = layer();
		camList = layer();

		boss = new DmFigure();
		boss.setPosition(BOSS_X, BOSS_Y);
		onCamera(boss, camSide);
		info = new FlxSpriteGroup();
		info.add(DmMenu.image('shade_info', 654, 426, 2));
		nameplate = new FlxSprite(704, 468);
		nameplate.antialiasing = true;
		info.add(nameplate);
		for (r in ([['HiScore', 720, 598], ['Best Time', 720, 630], ['Spell Cards', 1016, 598], ['Tries', 1016, 630]] : Array<Array<Dynamic>>))
			info.add(DmMenu.text(r[1], r[2], r[0], 26, DmMenu.LABEL));
		hiText = value(844, 598);
		bestText = value(844, 630);
		cardsText = value(1146, 598);
		triesText = value(1146, 630);
		musicText = DmMenu.text(720, 660, ' ', 21);
		info.add(musicText);
		onCamera(info, camSide);
		onCamera(new DmLegend(716, 706, 548, false, [['ud', 'Stage'], ['ok', 'Choose'], ['no', 'Back']]), camSide);

		for (i => id in ids)
		{
			var data:Dynamic = DanmakuData.load(id);
			var card:StageCard = new StageCard(id, i, data != null && (showAll || id.startsWith('raymond') || DanmakuData.isSeen(id)));
			cards.push(card);
			onCamera(card, camList);
		}
		onCamera(DmMenu.image('title_stage', 0, 0), camList);
		counter = DmMenu.text(600, 112, ' ', 26, DmMenu.LABEL, RIGHT);
		onCamera(counter, camList);
		moreUp = arrow(654, 146, false);
		moreDown = arrow(654, 688, true);

		refresh(true);
		if (!slideIn) return;
		leaving = true;
		slide(1);
		FlxTween.num(1, 0, SLIDE, {ease: FlxEase.quadOut, onComplete: function(_:FlxTween) leaving = false}, slide);
	}

	function layer():FlxCamera
	{
		var cam:FlxCamera = new FlxCamera();
		cam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(cam, false);
		return cam;
	}

	function onCamera(spr:FlxSprite, cam:FlxCamera)
	{
		spr.cameras = [cam];
		add(spr);
	}

	function value(x:Float, y:Float):FlxText
	{
		var t:FlxText = DmMenu.text(x, y, '0', 24, FlxColor.WHITE, LEFT, DmMenu.DIGITS);
		info.add(t);
		return t;
	}

	/** El triangulo de «hay mas» (18x10): hacia abajo o hacia arriba. */
	function arrow(x:Float, y:Float, down:Bool):FlxSprite
	{
		var a:FlxSprite = new FlxSprite(x, y).makeGraphic(18, 10, FlxColor.TRANSPARENT, true, 'dm_more_$down');
		for (row in 0...5)
			a.pixels.fillRect(new openfl.geom.Rectangle(down ? row * 2 : (4 - row) * 2, row * 2, down ? 18 - row * 4 : row * 4 + 2, 2), 0xFFFFE060);
		a.antialiasing = false;
		onCamera(a, camList);
		return a;
	}

	/** 0: todo en su sitio; 1: la lista fuera por la izquierda y la jefa por la derecha. */
	function slide(away:Float)
	{
		camList.x = -700 * away;
		camSide.x = 700 * away;
	}

	function refresh(now:Bool = false)
	{
		if (selected < top) top = selected;
		else if (selected > top + VISIBLE - 1) top = selected - VISIBLE + 1;
		for (card in cards) card.aim(top, selected, now);
		counter.visible = ids.length > VISIBLE;
		counter.text = (selected + 1) + ' / ' + ids.length;
		DmMenu.put(counter, 600, 112, RIGHT);
		moreUp.visible = top > 0;
		moreDown.visible = top + VISIBLE < ids.length;

		var id:String = ids[selected];
		var data:Dynamic = DanmakuData.load(id);
		var open:Bool = cards[selected].open;
		var color:FlxColor = FlxColor.fromString(DanmakuData.str(data, 'color', '#808080'));
		cloth.tint(color, now);

		var who:String = DanmakuData.str(data, 'boss', '');
		boss.show(DanmakuData.portrait(who, DanmakuData.str(DmMenu.castle(id), 'face', 'neutral')), BOSS_H);
		// a quien no se ha visto, solo la silueta
		boss.pic.color = open ? FlxColor.WHITE : FlxColor.BLACK;
		bossIn = now ? 1 : 0;
		info.visible = open;
		if (!open) return;
		nameplate.loadGraphic(Paths.image('danmaku/menu/boss_$id'));
		var hi:Float = DanmakuData.hiScore(id);
		hiText.text = DanmakuData.commas(hi);
		var best:Float = DanmakuData.bestTime(id);
		bestText.text = best > 0 ? DanmakuData.clockText(best) : '--:--';
		cardsText.text = DanmakuData.cardsCaptured(id) + ' / ' + DanmakuData.cardNames(id).length;
		triesText.text = '' + DanmakuData.tries(id);
		// solo el titulo, sin el juego del que sale
		musicText.text = '\u266A ' + DanmakuData.str(data, 'bossTitle', DanmakuData.str(data, 'musicTitle', '')).split(' (')[0];
		musicText.color = FlxColor.interpolate(color, FlxColor.WHITE, 0.55);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// la jefa nueva entra un poco desde la derecha
		bossIn = Math.min(1, bossIn + elapsed / 0.18);
		var t:Float = FlxEase.quadOut(bossIn);
		boss.x = BOSS_X - boss.wide / 2 + 60 * (1 - t);
		boss.alpha = Math.max(t, 0.01); // con 0 justo, el grupo pierde la proporcion de su sombra
		if (leaving) return;

		if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			selected = FlxMath.wrap(selected + (controls.UI_UP_P ? -1 : 1), 0, ids.length - 1);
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
			var id:String = ids[selected];
			DanmakuState.storyDoomed = false; // aqui no hace falta star power
			if (!cards[selected].open)
			{
				FlxG.sound.play(Paths.sound(SFX_LOCKED));
				return;
			}
			leaving = true;
			FlxG.sound.play(Paths.sound(SFX_OK));
			FlxTween.num(0, 1, SLIDE, {ease: FlxEase.quadIn, onComplete: function(_:FlxTween)
			{
				DanmakuSelectState.fromList = true;
				FlxTransitionableState.skipNextTransIn = true;
				MusicBeatState.switchState(new DanmakuSelectState(id, false));
			}}, slide);
		}
	}

	override function destroy()
	{
		if (Main.fpsVar != null) Main.fpsVar.visible = ClientPrefs.data.showFPS;
		super.destroy();
	}
}

/** La tarjeta de un nivel: elegida (600x122, en color y con el borde amarillo) o no (540x96, en gris). Va sola a su sitio. */
private class StageCard extends FlxSpriteGroup
{
	static inline final LIST_Y:Float = 138;
	static inline final GAP:Float = 11;
	static inline final ON_H:Float = 122;
	static inline final OFF_H:Float = 96;
	static inline final ON_X:Float = 44;
	static inline final OFF_X:Float = 60;

	public var open(default, null):Bool;
	var on:Bool = false;
	var index:Int;
	var onPart:FlxSpriteGroup = new FlxSpriteGroup();
	var offPart:FlxSpriteGroup = new FlxSpriteGroup();
	var toX:Float = 0;
	var toY:Float = 0;
	var toAlpha:Float = 1;
	var shown:Float = 1;

	public function new(id:String, index:Int, open:Bool)
	{
		super();
		this.index = index;
		this.open = open;
		build(offPart, id, false);
		build(onPart, id, true);
		add(offPart);
		add(onPart);
	}

	function build(part:FlxSpriteGroup, id:String, on:Bool)
	{
		var w:Int = on ? 600 : 540;
		var h:Int = on ? 122 : 96;
		var shade:FlxSprite = new FlxSprite(6, 7).makeGraphic(1, 1, FlxColor.BLACK);
		shade.setGraphicSize(w, h);
		shade.updateHitbox();
		shade.alpha = 0.55;
		part.add(shade);
		if (on)
		{
			var edge:FlxSprite = new FlxSprite(-3, -3).makeGraphic(1, 1, 0xFFFFEC78);
			edge.setGraphicSize(w + 6, h + 6);
			edge.updateHitbox();
			part.add(edge);
		}
		var tag:String = on ? 'on' : 'off';
		part.add(DmMenu.image(open ? 'card_${tag}_$id' : 'card_${tag}_locked' + id.substr(6), 0, 0));
		if (!open) return;

		// una estrella por carta de hechizo, llena si se ha capturado alguna vez: detras del nombre o, si no caben, detras del lema
		var info:Dynamic = DmMenu.castle(id);
		var total:Int = DanmakuData.cardNames(id).length;
		var got:Int = DanmakuData.cardsCaptured(id);
		var x:Float = 16 + DanmakuData.num(info, tag, 300) + 30;
		var y:Float = on ? 38 : 30;
		if (x + (total - 1) * 28 > w - 100)
		{
			x = 18 + DanmakuData.num(info, 'sub_$tag', 200) + 30;
			y = h - (on ? 21 : 17);
		}
		for (i in 0...total)
		{
			var star:FlxSprite = DmMenu.image(i < got ? 'star_on' : 'star_off', 0, 0);
			star.setPosition(x + i * 28 - star.width / 2, y - star.height / 2);
			part.add(star);
		}
		if (DanmakuData.isCleared(id))
		{
			var sign:FlxSprite = DmMenu.image('cleard', 0, 0, on ? 1 : 0.77);
			sign.setPosition(w - sign.width + (on ? 16 : 8), -16);
			part.add(sign);
		}
	}

	/** Donde le toca con la lista empezando en `top` y `selected` elegida. */
	public function aim(top:Int, selected:Int, now:Bool)
	{
		on = index == selected;
		toX = on ? ON_X : OFF_X;
		toY = LIST_Y + (index - top) * (OFF_H + GAP) + (index > selected ? ON_H - OFF_H : 0);
		toAlpha = index >= top && index < top + ExtrasState.VISIBLE ? 1 : 0;
		if (now)
		{
			setPosition(toX, toY);
			shown = toAlpha;
		}
		apply();
	}

	/** El grupo no llega nunca a 0 de alfa (perderia la proporcion de la sombra): lo que no se ve, se esconde. */
	function apply()
	{
		alpha = Math.max(shown, 0.01);
		onPart.visible = on && shown > 0;
		offPart.visible = !on && shown > 0;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		var t:Float = Math.min(1, elapsed * 16);
		x += (toX - x) * t;
		y += (toY - y) * t;
		if (Math.abs(toY - y) < 0.4) y = toY;
		if (Math.abs(toX - x) < 0.4) x = toX;
		if (shown == toAlpha) return;
		shown = FlxMath.bound(shown + (toAlpha > shown ? 1 : -1) * elapsed * 8, 0, 1);
		apply();
	}
}
