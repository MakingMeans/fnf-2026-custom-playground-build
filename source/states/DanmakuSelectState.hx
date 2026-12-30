package states;

import backend.DanmakuData;
import flixel.FlxCamera;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.transition.FlxTransitionableState;
import flixel.group.FlxSpriteGroup;
import flixel.util.FlxAxes;
import objects.UndertaleUI;
import objects.danmaku.DmMenu;
import objects.danmaku.DmPlayer;
import objects.danmaku.DmSprite.DmTarget;

/**
 * Elegir con quien se juega un danmaku. Desde el 23/12/2026, en dos pasos y al estilo de Touhou 11 (maqueta 02A, elegida por el usuario):
 *  1. «Player Select»: Reimu o Marisa, a izquierda y derecha, con su retrato grande y sus datos.
 *  2. «Outfit Select»: su traje, arriba y abajo, y su disparo (con su spell card), a izquierda y derecha. El retrato cambia de color con el, y en una ventana dispara de verdad (DmPlayer). Los que vende Gaster y
 *     no se tienen salen en gris con un candado y dicen en que mundo se compran: no se puede empezar con ellos.
 * Se acuerda de la ultima eleccion. BACK vuelve un paso atras. Sale al entrar en un castillo con danmaku pendiente (desde el primer paso, BACK vuelve a su
 * menu previo) y desde EXTRAS, de donde se llega, y a donde se vuelve, sin fundido y sobre la misma tela. Suena como el menu principal.
 */
class DanmakuSelectState extends MusicBeatState
{
	public static final OUTFIT_NAMES:Map<String, String> = [
		'reimu_default' => 'RED DRESS', 'reimu_blue' => 'BLUE DRESS', 'reimu_green' => 'GREEN DRESS', 'reimu_black' => 'BLACK DRESS',
		'marisa_default' => 'BLACK DRESS', 'marisa_blue' => 'BLUE DRESS', 'marisa_purple' => 'PURPLE DRESS', 'marisa_green' => 'GREEN DRESS'
	];
	/** Los dos disparos de cada una (26/12/2026). El segundo se elige con izquierda y derecha en el paso del traje. */
	static final SHOTS:Map<String, Array<String>> = ['reimu' => ['Homing Amulets', 'Persuasion Needles'], 'marisa' => ['Illusion Lasers', 'Magic Missiles']];
	static final SPEEDS:Map<String, Int> = ['reimu' => 3, 'marisa' => 4]; // de 5
	/** El retrato: su alto y donde empieza en cada paso. */
	static inline final FIGURE_H:Float = 746;
	static final FIGURE_X:Map<String, Array<Float>> = ['reimu' => [-10, -200], 'marisa' => [-20, -110]];
	static inline final ROW_Y:Float = 188; // cuatro trajes (29/12/2026)
	static inline final ROW_STEP:Float = 82;
	static inline final SLIDE:Float = 0.35;
	static inline final TURN:Float = 0.16; // media vuelta: se va un paso y entra el otro

	#if debug
	/** Main -dm-select -dm-player <jugable>[:<traje>]: la pantalla ya con esa eleccion (con traje, en el segundo paso), para capturarla. */
	public static var debugPick:String = null;
	#end
	/** `<jugable>:<traje>`: al cambiar de dibujos (tecla de FOCUS) la pantalla se rehace en el mismo sitio. */
	static var keep:String = null;
	/** Viniendo de EXTRAS: entra deslizandose, sin fundido. */
	public static var fromList:Bool = false;

	public var levelId(default, null):String;
	var fromMap:Bool;
	var data:Dynamic;
	var who:String;
	var outfit:String;
	/** El disparo de la que se esta mirando: 0 o 1. No queda apuntado hasta empezar. */
	var shot:Int = 0;
	/** Las filas de disparo y bomba, para cambiarles el texto. */
	var kinds:Array<{id:String, shot:FlxText, bomb:FlxText, right:FlxText}> = [];
	/** 0: la jugable; 1: su traje. */
	var step:Int = 0;
	var leaving:Bool = false;
	/** Lo que tarda en levantarse el negro al llegar desde el mapa, y en caer al volver a el (27/12/2026: la pantalla aparecia de golpe). */
	static inline final MAP_IN:Float = 0.8;
	static inline final MAP_OUT:Float = 0.45;
	var perkLabel:FlxText;
	var perkText:FlxText;
	/** Una camara por encima de todas, solo para ese negro. */
	var curtain:FlxCamera;

	var camFigure:FlxCamera;
	var camSide:FlxCamera;
	var camTop:FlxCamera;
	var figure:DmFigure;
	var figureIn:Float = 1;
	var figureAt:Float = 0;
	/** Cuanto esta fuera lo de la derecha (0: en su sitio). */
	var away:Float = 0;
	var titles:Array<FlxSprite> = [];

	// el primer paso
	var playerPart:FlxSpriteGroup = new FlxSpriteGroup();
	var plates:Map<String, FlxSpriteGroup> = [];
	var tags:Map<String, Array<FlxSprite>> = [];
	// el segundo
	var outfitPart:FlxSpriteGroup = new FlxSpriteGroup();
	var lists:Map<String, OutfitList> = [];
	var stats:Map<String, FlxSpriteGroup> = [];
	var soldPart:FlxSpriteGroup = new FlxSpriteGroup();
	var soldText:FlxText;
	var viewText:FlxText;
	var legends:Array<DmLegend> = [];
	var views:Map<String, ShotView> = [];

	/** `<jugable>:<traje>` con que se estaba jugando una batalla de Raymond: Back vuelve a ella en vez de al mapa. */
	var backTo:String;
	var lockPart:FlxSpriteGroup = new FlxSpriteGroup();

	public function new(levelId:String, fromMap:Bool = false, ?backTo:String)
	{
		super();
		this.backTo = backTo;
		this.levelId = levelId;
		this.fromMap = fromMap;
	}

	override function create()
	{
		var slideIn:Bool = fromList;
		fromList = false;
		// desde el mapa (que ya acaba en negro) no vale el fundido de siempre: solo taparia la ultima camara, la de la muestra
		var mapIn:Bool = fromMap && !slideIn && backTo == null;
		if (slideIn || mapIn) FlxTransitionableState.skipNextTransOut = true;
		persistentUpdate = true;
		if (Main.fpsVar != null) Main.fpsVar.visible = false;
		data = DanmakuData.load(levelId);
		MainMenuState.ensureMenuMusic(true);
		super.create();

		var color:FlxColor = FlxColor.fromString(DanmakuData.str(data, 'color', '#808080'));
		var cloth:DmCloth = new DmCloth();
		cloth.tint(color, !slideIn);
		add(cloth);
		camFigure = layer();
		camSide = layer();
		camTop = layer();

		who = backTo != null ? backTo.split(':')[0] : DanmakuData.lastCharacter();
		outfit = backTo != null ? backTo.split(':')[1] : DanmakuData.lastOutfit(who);
		#if debug
		if (debugPick != null)
		{
			var parts:Array<String> = debugPick.split(':');
			if (DanmakuData.CHARACTERS.contains(parts[0])) who = parts[0];
			outfit = DanmakuData.lastOutfit(who);
			if (parts.length > 1 && DanmakuData.OUTFITS.get(who).contains(parts[1]))
			{
				outfit = parts[1];
				step = 1;
			}
			if (parts.length > 2) DanmakuData.pickShot(who, Std.parseInt(parts[2]));
			debugPick = null;
		}
		#end

		if (keep != null)
		{
			var kept:Array<String> = keep.split(':');
			who = kept[0];
			outfit = kept[1];
			step = 1;
			shot = Std.parseInt(kept[2]);
			keep = null;
		}
		else shot = DanmakuData.shotOf(who);

		figure = new DmFigure();
		figure.setPosition(0, -10);
		onCamera(figure, camFigure);
		buildPlayers(color);
		buildOutfits();
		for (name in ['title_player', 'title_outfit'])
		{
			var t:FlxSprite = DmMenu.image(name, 0, 0);
			titles.push(t);
			onCamera(t, camTop);
		}
		var back:Array<String> = ['no', 'Back'];
		legends = [new DmLegend(640, 708, 1200, true, [['lr', 'Heroine'], ['ok', 'Choose'], back]), new DmLegend(640, 706, 1200, true, fitKeys('Fight'))];
		for (l in legends) onCamera(l, camTop);

		figureAt = FIGURE_X.get(who)[step];
		refresh();
		figureIn = 1;
		curtain = layer();
		if (!slideIn && !mapIn) return;
		leaving = true;
		slide(1);
		if (mapIn) curtain.fade(FlxColor.BLACK, MAP_IN, true);
		FlxTween.num(1, 0, mapIn ? MAP_IN : SLIDE, {ease: FlxEase.quadOut, onComplete: function(_:FlxTween) leaving = false}, slide);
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

	function buildPlayers(color:FlxColor)
	{
		playerPart.add(DmMenu.image('shade_player', 622, 102, 2));
		for (i => id in DanmakuData.CHARACTERS)
		{
			var plate:FlxSpriteGroup = new FlxSpriteGroup();
			plate.add(DmMenu.image('plate_$id', 696, 182));
			addStats(plate, id, 736, 480, 30, 42, 96);
			plates.set(id, plate);
			playerPart.add(plate);
			var pair:Array<FlxSprite> = [for (on in ['on', 'off']) DmMenu.image('tag_${id}_$on', 0, 612)];
			for (tag in pair)
			{
				tag.x = i == 0 ? 920 - tag.width : 930; // a los lados del centro de la ficha
				playerPart.add(tag);
			}
			tags.set(id, pair);
		}
		// Reimu, hasta vencer el primer castillo
		lockPart.add(UndertaleUI.picture(738, 480, 'items/lock', 4));
		lockPart.add(DmMenu.text(812, 486, 'Locked', 32, DmMenu.GOLD));
		lockPart.add(DmMenu.text(812, 524, backend.GameLines.at('danmaku_select'), 26, FlxColor.WHITE));
		playerPart.add(lockPart);
		var soft:FlxColor = FlxColor.interpolate(color, FlxColor.WHITE, 0.5);
		playerPart.add(DmMenu.text(1250, 34, DanmakuData.str(data, 'castle', ''), 26, soft, RIGHT));
		playerPart.add(DmMenu.text(1250, 68, DanmakuData.str(data, 'place', ''), 32, FlxColor.WHITE, RIGHT));
		onCamera(playerPart, camSide);
	}

	/** Velocidad, disparo y bomba. */
	function addStats(group:FlxSpriteGroup, id:String, x:Float, y:Float, size:Int, step:Float, lab:Float, pick:Bool = false)
	{
		for (i => name in ['Speed', 'Shot', 'Bomb']) group.add(DmMenu.text(x, y + i * step, name, size, DmMenu.LABEL));
		DmMenu.stars(group, x + lab + 12, y - size * 0.33, SPEEDS.get(id));
		var shot:FlxText = DmMenu.text(x + lab + (pick ? 22 : 0), y + step, ' ', size);
		var bomb:FlxText = DmMenu.text(x + lab, y + 2 * step, ' ', size);
		var right:FlxText = null;
		if (pick) // donde se elige, entre dos flechas
		{
			group.add(DmMenu.text(x + lab, y + step, '<', size, DmMenu.GOLD));
			right = DmMenu.text(x + lab, y + step, '>', size, DmMenu.GOLD);
			group.add(right);
		}
		group.add(shot);
		group.add(bomb);
		kinds.push({id: id, shot: shot, bomb: bomb, right: right});
	}

	/** Los nombres del disparo elegido y de su spell card. */
	function writeKinds()
	{
		for (row in kinds)
		{
			var kind:Int = row.id == who ? shot : DanmakuData.shotOf(row.id);
			row.shot.text = SHOTS.get(row.id)[kind];
			row.bomb.text = DanmakuData.BOMBS.get(row.id)[kind][1];
			if (row.right != null) row.right.x = row.shot.x + row.shot.width + 6;
		}
	}

	function buildOutfits()
	{
		outfitPart.add(DmMenu.image('shade_outfit', 590, 64, 2));
		// el marco de la ventana de los disparos (lo de dentro va con su camara, encima)
		var edge:FlxSprite = new FlxSprite(ShotView.X - 2, ShotView.Y - 2).makeGraphic(ShotView.W * 2 + 4, ShotView.H * 2 + 4, 0xFFDCDCEB);
		outfitPart.add(edge);
		viewText = DmMenu.text(ShotView.X + ShotView.W, 460, 'Shot preview', 22, DmMenu.LABEL, CENTER);
		outfitPart.add(viewText);
		for (id in DanmakuData.CHARACTERS)
		{
			var list:OutfitList = new OutfitList(id, ROW_Y, ROW_STEP);
			lists.set(id, list);
			outfitPart.add(list);
			var s:FlxSpriteGroup = new FlxSpriteGroup();
			addStats(s, id, 690, 536, 28, 40, 90, true);
			stats.set(id, s);
			outfitPart.add(s);
		}
		soldText = DmMenu.text(690, 544, ' ', 32, DmMenu.GOLD);
		soldPart.add(soldText);
		soldPart.add(DmMenu.text(690, 582, backend.GameLines.at('danmaku_select', 4), 26, DmMenu.LABEL));
		outfitPart.add(soldPart);
		// lo que da el traje, se tenga o no (el usuario, 30/12/2026)
		perkLabel = DmMenu.text(690, 656, 'Perk', 28, DmMenu.LABEL);
		outfitPart.add(perkLabel);
		perkText = DmMenu.text(780, 656, ' ', 28, DmMenu.GOLD);
		outfitPart.add(perkText);
		onCamera(outfitPart, camSide);
		for (id in DanmakuData.CHARACTERS) views.set(id, new ShotView(this, id, levelId));
	}

	function fitKeys(verb:String):Array<Array<String>>
		return [['ud', 'Outfit'], ['lr', 'Shot'], ['ok', verb], ['no', 'Back']];

	inline function owned():Bool
		return DanmakuData.ownsOutfit(who, outfit);

	function refresh()
	{
		var open:Bool = owned();
		writeKinds();
		playerPart.visible = step == 0;
		outfitPart.visible = step == 1;
		for (i in 0...2) titles[i].visible = legends[i].visible = i == step;
		for (id in DanmakuData.CHARACTERS)
		{
			var mine:Bool = id == who;
			plates.get(id).visible = step == 0 && mine;
			if (mine) setPlate(plates.get(id), DanmakuData.unlocked(id));
			tags.get(id)[0].visible = step == 0 && mine;
			tags.get(id)[1].visible = step == 0 && !mine;
			lists.get(id).visible = step == 1 && mine;
			if (step == 1 && mine) lists.get(id).select(outfit);
			stats.get(id).visible = step == 1 && mine && open;
			views.get(id).show(step == 1 && mine, open);
		}
		var free:Bool = DanmakuData.unlocked(who);
		lockPart.visible = step == 0 && !free;
		var choose:String = free ? 'Choose' : 'Locked';
		if (legends[0].items[1][1] != choose) legends[0].items = [['lr', 'Heroine'], ['ok', choose], ['no', 'Back']];
		soldPart.visible = step == 1 && !open;
		if (step == 1)
		{
			var perk:Int = ['life', 'power', 'border'].indexOf(DanmakuData.perk(who, outfit));
			perkLabel.visible = perkText.visible = perk > -1;
			if (perk > -1) perkText.text = backend.GameLines.at('danmaku_select', 5 + perk);
			viewText.text = backend.GameLines.at('danmaku_select', open ? 1 : 2);
			DmMenu.put(viewText, ShotView.X + ShotView.W, 460, CENTER);
			views.get(who).player.wear(outfit);
			if (views.get(who).player.kind != shot) views.get(who).player.arm(shot);
			if (!open)
			{
				var world:Int = DanmakuData.outfitWorld(who, outfit);
				var where:String = world == 3 && backend.TaskKiller.moved() ? ' in the Warp Zone' : world > 0 ? ' in World $world' : ''; // Gaster se ha mudado
				soldText.text = backend.GameLines.at('danmaku_select', 3, ['WHO' => backend.Shops.ownerOf('gaster_w$world').name + where]);
			}
			var verb:String = open ? 'Fight' : 'Locked';
			if (legends[1].items[2][1] != verb) legends[1].items = fitKeys(verb);
		}

		// en el primer paso, con el ultimo traje que llevo
		var shownFit:String = step == 0 ? DanmakuData.lastOutfit(who) : outfit;
		var face:String = step == 0 ? (free ? 'confident' : 'neutral') : (open ? 'happy' : 'neutral');
		if (figure.show(DanmakuData.portrait(who, face, false, shownFit), FIGURE_H)) figureIn = 0;
		figure.locked(step == 0 ? !free : !open);
	}

	/** La ficha de una bloqueada: el nombre apagado y sin sus datos (van el candado y lo que falta). */
	function setPlate(plate:FlxSpriteGroup, free:Bool)
	{
		for (i => part in plate.members)
		{
			if (i == 0) part.color = free ? FlxColor.WHITE : 0xFF808080;
			else part.visible = plate.visible && free;
		}
	}

	/** 0: todo en su sitio; 1: la jugable fuera por la izquierda y lo demas por la derecha. */
	function slide(t:Float)
	{
		away = t;
		camFigure.x = -760 * t;
		camSide.x = 700 * t;
		camTop.y = -150 * t;
		camTop.alpha = 1 - t;
		for (v in views) v.shift(camSide.x);
	}

	/** De un paso al otro: lo de la derecha sale y entra lo del otro; el retrato se corre a su sitio. */
	function turn(to:Int)
	{
		leaving = true;
		var move:Float->Void = function(t:Float)
		{
			camSide.x = 700 * t;
			for (v in views) v.shift(camSide.x);
		};
		FlxTween.num(0, 1, TURN, {ease: FlxEase.quadIn, onComplete: function(_:FlxTween)
		{
			step = to;
			refresh();
			FlxTween.num(1, 0, TURN, {ease: FlxEase.quadOut, onComplete: function(_:FlxTween) leaving = false}, move);
		}}, move);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		figureIn = Math.min(1, figureIn + elapsed / 0.16);
		figureAt += (FIGURE_X.get(who)[step] - figureAt) * Math.min(1, elapsed * 14);
		figure.x = figureAt;
		figure.alpha = Math.max(0.35 + 0.65 * figureIn, 0.01);
		views.get(who).update(elapsed);
		if (leaving) return;

		if (step == 0 && (controls.UI_LEFT_P || controls.UI_RIGHT_P))
		{
			var list:Array<String> = DanmakuData.CHARACTERS;
			who = list[FlxMath.wrap(list.indexOf(who) + (controls.UI_LEFT_P ? -1 : 1), 0, list.length - 1)];
			outfit = DanmakuData.lastOutfit(who);
			shot = DanmakuData.shotOf(who);
			figureAt = FIGURE_X.get(who)[0] + (controls.UI_LEFT_P ? -60 : 60);
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_MOVE));
			refresh();
		}
		else if (step == 1 && (controls.UI_UP_P || controls.UI_DOWN_P))
		{
			var list:Array<String> = DanmakuData.OUTFITS.get(who);
			outfit = list[FlxMath.wrap(list.indexOf(outfit) + (controls.UI_UP_P ? -1 : 1), 0, list.length - 1)];
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_MOVE));
			refresh();
		}
		else if (step == 1 && owned() && (controls.UI_LEFT_P || controls.UI_RIGHT_P))
		{
			shot = 1 - shot;
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_MOVE));
			refresh();
		}

		if (controls.BACK)
		{
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_BACK));
			if (step == 1)
			{
				turn(0);
				return;
			}
			leaving = true;
			if (backTo != null)
			{
				var was:Array<String> = backTo.split(':');
				if (FlxG.sound.music != null) FlxG.sound.music.stop();
				MusicBeatState.switchState(new DanmakuState(levelId, fromMap, was[0], was[1]));
			}
			else if (fromMap)
			{
				// se va por donde vino, a negro, y el mapa sale de ese negro
				if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(MAP_OUT, 0);
				FlxTween.num(0, 1, MAP_OUT, {ease: FlxEase.quadIn}, slide);
				curtain.fade(FlxColor.BLACK, MAP_OUT, false, function()
				{
					OverworldState.reopenMenu = OverworldState.curNodeId;
					OverworldState.backFromShop();
				});
			}
			else FlxTween.num(0, 1, SLIDE, {ease: FlxEase.quadIn, onComplete: function(_:FlxTween)
			{
				ExtrasState.fromSelect = true;
				FlxTransitionableState.skipNextTransIn = true;
				MusicBeatState.switchState(new ExtrasState(levelId));
			}}, slide);
		}
		else if (controls.ACCEPT)
		{
			if (step == 0)
			{
				if (!DanmakuData.unlocked(who))
				{
					FlxG.sound.play(Paths.sound(ExtrasState.SFX_LOCKED));
					return;
				}
				FlxG.sound.play(Paths.sound(ExtrasState.SFX_OK));
				turn(1);
				return;
			}
			if (!owned())
			{
				FlxG.sound.play(Paths.sound(ExtrasState.SFX_LOCKED));
				return;
			}
			leaving = true;
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_OK));
			DanmakuData.pickShot(who, shot);
			if (!DanmakuState.noSave && backTo == null) DanmakuData.saveChoice(who, outfit);
			if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.5, 0);
			// el fundido va en la ultima camara, que tapa a las demas
			FlxG.cameras.list[FlxG.cameras.list.length - 1].fade(FlxColor.BLACK, 0.5, false,
				function() MusicBeatState.switchState(new DanmakuState(levelId, fromMap, who, outfit)));
			for (cam in FlxG.cameras.list) if (cam != FlxG.camera) FlxTween.tween(cam, {alpha: 0}, 0.4);
			FlxG.camera.fade(FlxColor.BLACK, 0.5);
		}
	}

	override function destroy()
	{
		if (Main.fpsVar != null) Main.fpsVar.visible = ClientPrefs.data.showFPS;
		super.destroy();
	}
}

/** Los trajes de una jugable, uno por fila: su dibujo de la partida y su nombre; el elegido, sobre una banda roja; los que no se tienen, apagados y con candado. */
private class OutfitList extends FlxSpriteGroup
{
	var who:String;
	var band:FlxSprite;
	var rowY:Float;
	var stepY:Float;
	var ons:Array<FlxSprite> = [];
	var offs:Array<FlxSprite> = [];

	public function new(who:String, rowY:Float, stepY:Float)
	{
		super();
		this.who = who;
		this.rowY = rowY;
		this.stepY = stepY;
		band = DmMenu.image('row', 644, rowY - 58, 2);
		add(band);
		for (i => fit in DanmakuData.OUTFITS.get(who))
		{
			var y:Float = rowY + i * stepY;
			var open:Bool = DanmakuData.ownsOutfit(who, fit);
			var dress:FlxSprite = new FlxSprite();
			dress.frames = Paths.getSparrowAtlas(DanmakuData.art('sprites'));
			dress.animation.addByPrefix('idle', '${who}_${fit}_', 10, true);
			dress.animation.play('idle');
			dress.antialiasing = true;
			var k:Float = 0.75;
			dress.scale.set(k, k);
			dress.updateHitbox();
			dress.setPosition(696 - dress.width / 2, y - 10 - dress.height / 2);
			add(dress);
			for (on in [true, false])
			{
				var name:FlxSprite = DmMenu.image('outfit_${who}_${fit}_' + (on ? 'on' : 'off'), 720, y - 48);
				add(name);
				(on ? ons : offs).push(name);
				if (!open && !on) name.color = 0xFF9890A4;
			}
			if (open) continue;
			var swap:shaders.ColorSwap = new shaders.ColorSwap();
			swap.saturation = -1;
			swap.brightness = -0.6;
			dress.shader = swap.shader;
			var lock:FlxSprite = UndertaleUI.picture(964, y - 30, 'items/lock', 2);
			add(lock);
		}
	}

	public function select(outfit:String)
	{
		var at:Int = DanmakuData.OUTFITS.get(who).indexOf(outfit);
		for (i in 0...ons.length)
		{
			ons[i].visible = i == at;
			offs[i].visible = i != at;
		}
		band.y = y + rowY - 58 + at * stepY;
	}
}

/** La ventana donde la jugable dispara de verdad: un trozo de 110x146 del campo, a x2, con su propia camara. */
private class ShotView
{
	public static inline final X:Int = 1022;
	public static inline final Y:Int = 142;
	public static inline final W:Int = 110;
	public static inline final H:Int = 146;
	static inline final PLAYER_Y:Float = 270;

	public var player(default, null):DmPlayer;
	var cam:FlxCamera;
	var enemy:DmTarget;
	var time:Float = 0;
	var on:Bool = false;

	public function new(state:DanmakuSelectState, who:String, levelId:String)
	{
		cam = new FlxCamera(X, Y, W, H, 2);
		cam.bgColor = FlxColor.BLACK;
		cam.pixelPerfectRender = true;
		FlxG.cameras.add(cam, false);
		var put:FlxSprite->Void = function(spr:FlxSprite)
		{
			spr.cameras = [cam];
			state.add(spr);
		};
		var field:FlxBackdrop = new FlxBackdrop(Paths.image('danmaku/fields/$levelId'), FlxAxes.XY);
		field.antialiasing = false;
		field.velocity.y = 20; // como en el minijuego
		put(field);
		player = new DmPlayer(Paths.getSparrowAtlas(DanmakuData.art('sprites')), who, 'default');
		player.power = DmPlayer.MAX_POWER;
		player.x = W / 2;
		player.y = PLAYER_Y;
		cam.scroll.set(0, PLAYER_Y + 28 - H);
		player.beams.cameras = player.shots.cameras = [cam];
		state.add(player.beams);
		state.add(player.shots);
		enemy = new DmTarget(Paths.getSparrowAtlas(DanmakuData.art('sprites')));
		enemy.animation.addByPrefix('fly', 'fairy_blue_', 8, true);
		enemy.animation.play('fly');
		enemy.updateHitbox();
		put(enemy);
		for (orb in player.options) put(orb);
		put(player.body);
		cam.visible = false;
	}

	public function show(on:Bool, open:Bool)
	{
		this.on = on;
		cam.visible = on;
		cam.color = open ? FlxColor.WHITE : 0xFF606060;
	}

	public function shift(x:Float)
		cam.x = X + x;

	public function update(elapsed:Float)
	{
		if (!on) return;
		time += elapsed;
		// el blanco se pasea: asi se ve que los amuletos lo persiguen y que los laseres hay que apuntarlos
		enemy.cx = player.x + Math.sin(time * 0.9) * 38;
		enemy.cy = player.y - 92;
		enemy.place();
		enemy.blink(elapsed);
		player.place(elapsed);
		player.step(Math.min(elapsed, 1 / 30), true, [enemy], function(t:DmTarget, _) @:privateAccess t.flash = 0.05);
	}
}
