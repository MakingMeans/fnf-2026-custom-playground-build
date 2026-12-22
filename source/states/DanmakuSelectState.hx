package states;

import backend.DanmakuData;
import backend.DanmakuKeys;
import flixel.FlxCamera;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.transition.FlxTransitionableState;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxAxes;
import objects.UndertaleUI;
import objects.danmaku.DmPlayer;
import objects.danmaku.DmSprite.DmTarget;

/**
 * Elegir con quien se juega un danmaku (19/12/2026, decision del usuario): Reimu o Marisa, a izquierda y derecha, y su traje, arriba y
 * abajo. Cada ficha lleva sus datos y una ventana donde dispara de verdad (DmPlayer). Los trajes que no son el de siempre los vende
 * Gaster: sin comprar se ven en gris con un candado y no se puede empezar. Se acuerda de la ultima eleccion.
 * Sale al entrar en un castillo con danmaku pendiente (BACK vuelve a su menu previo) y desde Extras. Desde Extras se llega, y se vuelve,
 * sin fundido: el marco de alli se abre hasta salirse de la pantalla y las fichas entran por los lados (`open`). Suena como el menu principal.
 */
class DanmakuSelectState extends MusicBeatState
{
	public static inline final CARD_W:Int = 576;
	public static inline final CARD_H:Int = 500;
	public static inline final CARD_Y:Int = 128;
	static inline final GOLD:FlxColor = 0xFFFFD700;

	public static final OUTFIT_NAMES:Map<String, String> = [
		'reimu_default' => 'RED DRESS', 'reimu_blue' => 'BLUE DRESS', 'reimu_green' => 'GREEN DRESS',
		'marisa_default' => 'BLACK DRESS', 'marisa_green' => 'GREEN DRESS', 'marisa_purple' => 'PURPLE DRESS'
	];

	#if debug
	/** Main -dm-select <jugable>:<traje>: la pantalla ya con esa eleccion, para capturarla. */
	public static var debugPick:String = null;
	#end

	public var levelId(default, null):String;
	var fromMap:Bool;
	var data:Dynamic;
	var cards:Array<DmCard> = [];
	var pick:Int = 0;
	var goldFrame:FlxSprite;
	var fightTexts:Array<FlxText> = [];
	var leaving:Bool = false;

	/** Viniendo de Extras: por donde iba el fondo. */
	public static var slideFrom:Null<Float> = null;
	static inline final OPEN_TIME:Float = 0.55;
	/** El hueco del marco de Extras (640x704): su centro y cuanto hay que agrandarlo para que se salga por los cuatro lados. */
	static inline final HOLE_X:Float = 336;
	static inline final HOLE_Y:Float = 360;
	static inline final HOLE_SCALE:Float = 3;
	var bg:FlxBackdrop;
	var frame:FlxSprite;
	var frameScale:Float = 1;
	var topParts:Array<FlxSprite> = [];
	var bottomParts:Array<FlxSprite> = [];
	/** Cuanto les falta a los rotulos y a las fichas para estar en su sitio (1: fuera de la pantalla). */
	var awayNow:Float = 0;

	public function new(levelId:String, fromMap:Bool = false)
	{
		super();
		this.levelId = levelId;
		this.fromMap = fromMap;
	}

	override function create()
	{
		var from:Null<Float> = slideFrom;
		slideFrom = null;
		if (from != null) FlxTransitionableState.skipNextTransOut = true;
		persistentUpdate = true;
		if (Main.fpsVar != null) Main.fpsVar.visible = false;
		data = DanmakuData.load(levelId);
		MainMenuState.ensureMenuMusic(true);
		super.create();

		bg = new FlxBackdrop(Paths.image('danmaku/fields/$levelId'), FlxAxes.XY);
		bg.antialiasing = false;
		bg.scale.set(2, 2);
		bg.updateHitbox();
		bg.color = 0xFF999999;
		bg.velocity.y = 16;
		bg.x = 16; // donde lo tiene Extras
		add(bg);
		if (!fromMap)
		{
			frame = new FlxSprite().loadGraphic(Paths.image('danmaku/frames/$levelId'));
			frame.antialiasing = false;
			frameScale = FlxG.width / frame.frameWidth;
			frame.visible = false;
			add(frame);
		}
		var mark:Int = members.length;
		text(0, 22, 1280, 'CHOOSE YOUR CHARACTER', 48, 0xFF58A8FF, CENTER).setBorderStyle(OUTLINE, FlxColor.WHITE, 2);
		text(0, 78, 1280, DanmakuData.str(data, 'castle', '') + ' - ' + DanmakuData.str(data, 'place', ''), 32, 0xFFB4B4D2, CENTER);

		topParts = cast members.slice(mark);

		goldFrame = new FlxSprite(0, CARD_Y - 5).makeGraphic(CARD_W + 10, CARD_H + 10, GOLD);
		add(goldFrame);
		for (i => who in DanmakuData.CHARACTERS) cards.push(new DmCard(this, who, 40 + i * 624, i));

		mark = members.length;
		legend(72, '<>', 'Character');
		legend(382, '^v', 'Outfit');
		// las teclas (o botones) que de verdad aceptan y vuelven, con el dispositivo que se use (`DanmakuKeys`)
		fightTexts = legend(650, DanmakuKeys.accept(), 'Fight');
		backTexts = legend(946, DanmakuKeys.back(), 'Back');
		legendPad = DanmakuKeys.pad();
		bottomParts = cast members.slice(mark);

		pick = DanmakuData.CHARACTERS.indexOf(DanmakuData.lastCharacter());
		#if debug
		if (debugPick != null)
		{
			var parts:Array<String> = debugPick.split(':');
			pick = Std.int(Math.max(0, DanmakuData.CHARACTERS.indexOf(parts[0])));
			if (parts.length > 1) cards[pick].wear(parts[1]);
			debugPick = null;
		}
		#end
		refresh();
		if (from == null) return;
		bg.y = from;
		leaving = true;
		slide(0);
		FlxTween.num(0, 1, OPEN_TIME, {onComplete: function(_:FlxTween) leaving = false}, slide);
	}

	/** Entre la pantalla de Extras (0: solo el fondo y su marco) y esta (1): el marco se abre y las fichas entran por los lados. */
	function slide(t:Float)
	{
		var zoom:Float = 1 + (HOLE_SCALE - 1) * FlxEase.quadIn(Math.min(1, t / 0.8));
		frame.visible = zoom < HOLE_SCALE;
		frame.scale.set(frameScale * zoom, frameScale * zoom);
		frame.updateHitbox();
		frame.setPosition(HOLE_X * (1 - zoom), HOLE_Y * (1 - zoom));
		var light:Float = 1 - 0.4 * t;
		bg.color = FlxColor.fromRGBFloat(light, light, light);
		bg.velocity.y = 40 - 24 * t;

		var away:Float = 1 - FlxEase.quadOut(Math.max(0, (t - 0.2) / 0.8));
		for (o in topParts) o.y += (awayNow - away) * 130;
		for (o in bottomParts) o.y -= (awayNow - away) * 90;
		awayNow = away;
		for (i => card in cards) card.slide((i * 2 - 1) * away * 660);
		goldFrame.x = cards[pick].x + cards[pick].shift - 5;
	}

	public function text(x:Float, y:Float, w:Float, str:String, size:Int, color:FlxColor, ?align:FlxTextAlign, ?font:String):FlxText
	{
		var t:FlxText = new FlxText(x, y, w, str, size);
		t.setFormat(Paths.font(font == null ? 'sburbits.ttf' : font), size, color, align == null ? FlxTextAlign.LEFT : align,
			FlxTextBorderStyle.OUTLINE, 0xFF000000);
		t.borderSize = size > 16 ? 2 : 1;
		t.antialiasing = false;
		add(t);
		return t;
	}

	var backTexts:Array<FlxText>;
	var legendPad:Bool = false;

	/** Si cambia el dispositivo (teclado o mando), las dos leyendas de abajo dicen las teclas o botones del nuevo. */
	function refreshKeys()
	{
		legendPad = DanmakuKeys.pad();
		setKey(fightTexts, DanmakuKeys.accept());
		setKey(backTexts, DanmakuKeys.back());
	}

	function setKey(texts:Array<FlxText>, key:String)
	{
		texts[0].text = key;
		texts[1].x = texts[0].x + texts[0].width + 10;
	}

	/** Abajo: la tecla (o las flechas, dibujadas) y lo que hace. */
	function legend(x:Float, key:String, what:String):Array<FlxText>
	{
		var list:Array<FlxText> = [];
		var after:Float = x;
		switch (key)
		{
			case '<>':
				for (i in 0...2)
				{
					var a:FlxSprite = arrow(x + i * 18, 668, 2);
					a.angle = i == 0 ? -90 : 90;
				}
				after += 46;
			case '^v':
				arrow(x, 666, 2);
				arrow(x + 32, 668, 2).flipY = true;
				after += 62;
			default:
				var t:FlxText = text(x, 662, 0, key, 16, GOLD, null, 'PressStart2P-Regular.ttf');
				t.borderSize = 2;
				list.push(t);
				after += t.width + 10;
		}
		list.push(text(after, 652, 0, what, 32, FlxColor.WHITE));
		return list;
	}

	public function arrow(x:Float, y:Float, scale:Float):FlxSprite
	{
		var a:FlxSprite = UndertaleUI.picture(x, y, 'items/chevron', scale);
		a.color = GOLD;
		add(a);
		return a;
	}

	function refresh()
	{
		for (i => card in cards) card.select(i == pick);
		goldFrame.x = cards[pick].x - 5;
		var open:Bool = cards[pick].owned();
		for (i => t in fightTexts) t.color = !open ? 0xFF5A5A72 : (i == 0 ? GOLD : FlxColor.WHITE);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		for (card in cards) card.update(elapsed);
		if (leaving) return;
		if (DanmakuKeys.pad() != legendPad) refreshKeys();

		if (controls.UI_LEFT_P || controls.UI_RIGHT_P)
		{
			pick = FlxMath.wrap(pick + (controls.UI_LEFT_P ? -1 : 1), 0, cards.length - 1);
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_MOVE));
			refresh();
		}
		else if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			cards[pick].next(controls.UI_UP_P ? -1 : 1);
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_MOVE));
			refresh();
		}

		if (controls.BACK)
		{
			leaving = true;
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_BACK));
			if (fromMap)
			{
				OverworldState.reopenMenu = OverworldState.curNodeId;
				OverworldState.backFromShop();
			}
			else FlxTween.num(1, 0, OPEN_TIME, {onComplete: function(_:FlxTween)
			{
				ExtrasState.slideFrom = bg.y;
				FlxTransitionableState.skipNextTransIn = true;
				MusicBeatState.switchState(new ExtrasState(levelId));
			}}, slide);
		}
		else if (controls.ACCEPT)
		{
			var card:DmCard = cards[pick];
			if (!card.owned())
			{
				FlxG.sound.play(Paths.sound(ExtrasState.SFX_LOCKED));
				return;
			}
			leaving = true;
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_OK));
			if (!DanmakuState.noSave) DanmakuData.saveChoice(card.who, card.outfit);
			if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.5, 0);
			FlxG.camera.fade(FlxColor.BLACK, 0.5, false, function() MusicBeatState.switchState(new DanmakuState(levelId, fromMap, card.who, card.outfit)));
			for (c in cards) c.hide();
		}
	}

	override function destroy()
	{
		if (Main.fpsVar != null) Main.fpsVar.visible = ClientPrefs.data.showFPS;
		super.destroy();
	}
}

/** Una ficha: retrato y datos arriba; abajo, el traje y como dispara. */
private class DmCard
{
	static final TITLES:Map<String, String> = ['reimu' => 'Shrine Maiden of Paradise', 'marisa' => 'Ordinary Magician'];
	static final SHOTS:Map<String, String> = ['reimu' => 'Homing Amulets', 'marisa' => 'Straight Lasers'];
	static final BOMBS:Map<String, String> = ['reimu' => 'Fantasy Seal', 'marisa' => 'Master Spark'];
	static final FACES:Map<String, String> = ['reimu' => 'neutral', 'marisa' => 'tuff'];
	static final SPEEDS:Map<String, Int> = ['reimu' => 3, 'marisa' => 4]; // de 5

	public var who(default, null):String;
	public var outfit(default, null):String;
	public var x(default, null):Int;

	var state:DanmakuSelectState;
	var face:FlxSprite;
	var dress:FlxSprite;
	var lock:FlxSprite;
	var nameText:FlxText;
	var countText:FlxText;
	var arrows:Array<FlxSprite> = [];
	var shade:FlxSprite;
	var cam:FlxCamera;
	var player:DmPlayer;
	var enemy:DmTarget;
	var gray:shaders.ColorSwap = new shaders.ColorSwap();
	var time:Float = 0;
	/** Lo de la ficha que esta en la pantalla (lo de dentro de la ventana de los disparos va con su camara). */
	var parts:Array<FlxSprite> = [];
	public var shift(default, null):Float = 0;

	/** La ventana de los disparos: 160x84 del campo, a x2. Cada ficha mira a su trozo del mismo campo. */
	static inline final VIEW_W:Int = 160;
	static inline final VIEW_H:Int = 84;
	static inline final VIEW_PLAYER_Y:Float = 300; // el fondo acaba en 328

	public function new(state:DanmakuSelectState, who:String, x:Int, index:Int)
	{
		this.state = state;
		this.who = who;
		this.x = x;
		outfit = DanmakuData.lastOutfit(who);
		var mark:Int = state.members.length;
		var y:Int = DanmakuSelectState.CARD_Y;
		var w:Int = DanmakuSelectState.CARD_W;
		var h:Int = DanmakuSelectState.CARD_H;
		var color:FlxColor = DmPlayer.STYLES.get(who).color;
		rect(0, 0, w, h, FlxColor.WHITE);
		rect(3, 3, w - 6, h - 6, 0xFF060A08);

		rect(20, 20, 204, 204, 0xFFAAAAAA);
		rect(23, 23, 198, 198, 0xFF0E0E14);
		face = new FlxSprite(x + 23, y + 23);
		state.add(face);
		state.text(x + 244, y + 18, 330, DanmakuData.fullName(who), 32, color);
		state.text(x + 244, y + 54, 330, TITLES.get(who), 16, 0xFFB4B4D2);
		for (i => row in [['Speed', null], ['Shot', SHOTS.get(who)], ['Bomb', BOMBS.get(who)]])
		{
			var ry:Int = 92 + i * 44;
			state.text(x + 244, y + ry, 90, row[0], 32, 0xFF8C8CAA);
			if (row[1] != null) state.text(x + 332, y + ry, 242, row[1], 32, FlxColor.WHITE);
			else
				for (q in 0...5)
				{
					// la velocidad en estrellas (las gemas de ToD), encendidas o apagadas
					var star:FlxSprite = new FlxSprite(x + 336 + q * 32, y + ry + 4).loadGraphic(Paths.image('danmaku/gems/bomb'));
					star.antialiasing = false;
					star.scale.set(2, 2);
					star.updateHitbox();
					if (q >= SPEEDS.get(who)) star.color = 0xFF2C3430;
					state.add(star);
				}
		}
		rect(20, 242, w - 40, 2, 0xFF3C4842);

		// el traje, a x5
		dress = new FlxSprite();
		dress.frames = Paths.getSparrowAtlas('danmaku/sprites');
		dress.antialiasing = false;
		dress.shader = gray.shader;
		state.add(dress);
		lock = UndertaleUI.picture(x + 108, y + 350, 'items/lock', 4);
		lock.color = 0xFFA8A8B4;
		state.add(lock);
		arrows = [state.arrow(x + 110, y + 260, 3), state.arrow(x + 110, y + 464, 3)];
		arrows[1].flipY = true;
		nameText = state.text(x + 234, y + 434, 320, '', 32, FlxColor.WHITE, CENTER);
		countText = state.text(x + 234, y + 470, 320, '', 16, FlxColor.WHITE, CENTER);

		// la ventana de los disparos
		rect(231, 259, 326, 174, 0xFF6E7872);
		cam = new FlxCamera(x + 234, y + 262, VIEW_W, VIEW_H, 2);
		cam.bgColor = FlxColor.BLACK;
		cam.pixelPerfectRender = true;
		FlxG.cameras.add(cam, false);
		var field:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/fields/' + state.levelId));
		field.antialiasing = false;
		onCamera(field);
		player = new DmPlayer(Paths.getSparrowAtlas('danmaku/sprites'), who, outfit);
		player.silent = true;
		player.power = DmPlayer.MAX_POWER;
		player.x = VIEW_W * (index + 0.5);
		player.y = VIEW_PLAYER_Y;
		cam.scroll.set(VIEW_W * index, VIEW_PLAYER_Y + 23 - VIEW_H);
		player.shots.cameras = [cam];
		state.add(player.shots);
		enemy = new DmTarget(Paths.getSparrowAtlas('danmaku/sprites'));
		enemy.animation.addByPrefix('fly', 'fairy_blue_', 8, true);
		enemy.animation.play('fly');
		enemy.updateHitbox();
		onCamera(enemy);
		for (orb in player.options) onCamera(orb);
		onCamera(player.body);

		shade = rect(0, 0, w, h, FlxColor.BLACK);
		shade.alpha = 0.62;
		wear(outfit);
		for (obj in state.members.slice(mark))
		{
			var spr:FlxSprite = Std.downcast(obj, FlxSprite);
			if (spr != null && !spr.cameras.contains(cam)) parts.push(spr);
		}
	}

	/** La ficha entera a `to` pixeles de su sitio. */
	public function slide(to:Float)
	{
		for (spr in parts) spr.x += to - shift;
		cam.x += to - shift;
		shift = to;
	}

	function onCamera(spr:FlxSprite)
	{
		spr.cameras = [cam];
		state.add(spr);
	}

	function rect(rx:Float, ry:Float, w:Int, h:Int, color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x + rx, DanmakuSelectState.CARD_Y + ry).makeGraphic(w, h, color);
		state.add(spr);
		return spr;
	}

	public function owned():Bool
		return DanmakuData.ownsOutfit(who, outfit);

	public function next(by:Int)
	{
		var list:Array<String> = DanmakuData.OUTFITS.get(who);
		wear(list[FlxMath.wrap(list.indexOf(outfit) + by, 0, list.length - 1)]);
	}

	public function wear(outfit:String)
	{
		var list:Array<String> = DanmakuData.OUTFITS.get(who);
		if (!list.contains(outfit)) outfit = list[0];
		this.outfit = outfit;
		var open:Bool = owned();
		var y:Int = DanmakuSelectState.CARD_Y;
		face.loadGraphic(Paths.image('danmaku/portraits/${who}_${outfit}_' + FACES.get(who)));
		face.antialiasing = false;
		face.setGraphicSize(198, 198);
		face.updateHitbox();
		dress.animation.destroyAnimations();
		dress.animation.addByPrefix('idle', '${who}_${outfit}_', Math.round(1 / DmPlayer.STYLES.get(who).frameTime), true);
		dress.animation.play('idle');
		dress.scale.set(5, 5);
		dress.updateHitbox();
		dress.setPosition(x + 44, y + 290);
		gray.saturation = open ? 0 : -1;
		gray.brightness = open ? 0 : -0.45;
		lock.visible = !open;
		nameText.text = DanmakuSelectState.OUTFIT_NAMES.get('${who}_$outfit');
		nameText.color = open ? FlxColor.WHITE : 0xFF8A8A8A;
		countText.text = open ? (list.indexOf(outfit) + 1) + ' / ' + list.length : 'Sold by Gaster';
		countText.color = open ? 0xFF8C8CAA : 0xFFFFD700;
		player.wear(outfit);
	}

	public function select(on:Bool)
	{
		shade.visible = !on;
		cam.alpha = on ? 1 : 0.38;
		for (a in arrows) a.visible = on;
	}

	/** Al empezar la partida la pantalla se funde a negro, y esta camara va por encima del fundido. */
	public function hide()
		FlxTween.tween(cam, {alpha: 0}, 0.4);

	public function update(elapsed:Float)
	{
		time += elapsed;
		// el blanco se pasea: asi se ve que los amuletos lo persiguen y que los laseres hay que apuntarlos
		enemy.cx = player.x + Math.sin(time * 0.9) * 56;
		enemy.cy = player.y - 40;
		enemy.place();
		enemy.blink(elapsed);
		player.place(elapsed);
		player.step(Math.min(elapsed, 1 / 30), true, [enemy], function(t:DmTarget, _) @:privateAccess t.flash = 0.05);
	}
}
