package states;

import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.util.FlxSort;
import objects.HakureiBackground;
import objects.HakureiStyle;

#if ACHIEVEMENTS_ALLOWED
private typedef Entry =
{
	name:String,
	displayName:String,
	description:String,
	curProgress:Float,
	maxProgress:Float,
	decProgress:Int,
	unlocked:Bool,
	ID:Int,
	mod:String
}

/**
 * Los logros al estilo de Hakurei II (18/12/2026; antes, el registro de cartas de Touhou del 14/12): arriba la barra con cuantos hay,
 * una fila de iconos (se desplaza si hay mas de siete; los cerrados, con la interrogacion del Freeplay) y, debajo, la ficha del elegido.
 * Mismo fondo que el menu principal: se entra y se sale sin fundido. RESET borra el elegido. Spec: docs/specs/title-and-menu.md.
 */
class AchievementsMenuState extends MusicBeatState
{
	static inline var COLUMNS:Int = 7;
	static inline var GRID_X:Float = 60;
	static inline var GRID_W:Float = 1160;
	static inline var GRID_Y:Float = 112;
	static inline var ICON:Int = 144;
	static inline var STRIP_Y:Float = 404;
	static inline var STRIP_H:Int = 236;
	static inline var BIG:Int = 188;
	/** Donde empieza el texto de la ficha. */
	static inline var INFO_X:Float = 300;

	public var curSelected:Int = 0;
	public var options:Array<Entry> = [];

	var topBar:Array<FlxSprite> = [];
	var bottomBar:Array<FlxSprite> = [];
	var count:FlxText;
	var countLabel:FlxText;
	var countBack:FlxSprite;
	var countFill:FlxSprite;

	var frames:Array<FlxSprite> = []; // el borde de cada icono
	var backs:Array<FlxSprite> = []; // y su fondo: los iconos tienen margen transparente
	var icons:Array<FlxSprite> = [];
	var labels:Array<FlxText> = [];
	var iconGlow:FlxSprite;

	var strip:Array<FlxSprite> = []; // la ficha: fondo y raya
	var info:Array<FlxSprite> = []; // lo que cambia con el elegido
	var bigFrame:FlxSprite;
	var bigBack:FlxSprite;
	var bigIcon:FlxSprite;
	var nameText:FlxText;
	var descText:FlxText;
	var statusValue:FlxText;
	var numberValue:FlxText;
	var progressKey:FlxText;
	var progressValue:FlxText;
	var barBack:FlxSprite;
	var barFill:FlxSprite;

	var arrived:Float = 0;
	var leaving:Float = -1;
	var gone:Bool = false;
	var scroll:Float = 0;
	var changed:Float = 1; // la ficha se rehace al cambiar: 0 a 1
	var timeNotMoving:Float = 0;

	override function create()
	{
		MainMenuState.ensureMenuMusic(true);
		var seamless:Bool = FlxTransitionableState.skipNextTransOut; // super.create() lo borra
		super.create();
		persistentUpdate = persistentDraw = true;

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("Achievements Menu", null);
		#end

		for (achievement => data in Achievements.achievements)
		{
			var unlocked:Bool = Achievements.isUnlocked(achievement);
			if (data.hidden != true || unlocked) options.push(makeAchievement(achievement, data, unlocked, data.mod));
		}
		options.sort((a, b) -> FlxSort.byValues(FlxSort.ASCENDING, a.ID, b.ID));

		add(new HakureiBackground(0.55, seamless));

		// los iconos
		add(iconGlow = HakureiStyle.glow(ICON, ICON, 24));
		for (i in 0...options.length)
		{
			var frame:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
			frame.origin.set(0, 0);
			frames.push(frame);
			add(frame);
			backs.push(new FlxSprite().makeGraphic(ICON, ICON, HakureiStyle.BAR_DARK2));
			add(backs[i]);
			var icon:FlxSprite = new FlxSprite();
			icons.push(icon);
			add(icon);
			var label:FlxText = HakureiStyle.plain(0, 0, ICON, '', 14, FlxColor.WHITE);
			label.alignment = CENTER;
			labels.push(label);
			add(label);
			refreshIcon(i);
		}

		// la ficha del elegido
		var back:FlxSprite = new FlxSprite(GRID_X, STRIP_Y).makeGraphic(Std.int(GRID_W), STRIP_H, HakureiStyle.BAR_DARK);
		back.alpha = 0.85;
		strip.push(back);
		strip.push(new FlxSprite(GRID_X, STRIP_Y).makeGraphic(Std.int(GRID_W), 2, HakureiStyle.PINK));
		for (spr in strip) add(spr);
		bigFrame = new FlxSprite(GRID_X + 23, STRIP_Y + 23).makeGraphic(BIG + 2, BIG + 2, HakureiStyle.LINE);
		bigBack = new FlxSprite(GRID_X + 24, STRIP_Y + 24).makeGraphic(BIG, BIG, HakureiStyle.BAR_DARK2);
		bigIcon = new FlxSprite(GRID_X + 24, STRIP_Y + 24);
		nameText = HakureiStyle.text(INFO_X, STRIP_Y + 20, 0, '', 30, HakureiStyle.PINK);
		var divider:FlxSprite = new FlxSprite(INFO_X, STRIP_Y + 66).makeGraphic(Std.int(GRID_X + GRID_W - 24 - INFO_X), 1, HakureiStyle.LINE);
		descText = HakureiStyle.plain(INFO_X, STRIP_Y + 80, GRID_X + GRID_W - 40 - INFO_X, '', 19, FlxColor.WHITE);
		var fieldY:Float = STRIP_Y + STRIP_H - 70;
		var statusKey:FlxText = HakureiStyle.text(INFO_X, fieldY, 0, 'status', 15, HakureiStyle.LIGHT);
		statusValue = HakureiStyle.text(INFO_X, fieldY + 20, 0, '', 22, HakureiStyle.PINK);
		var numberKey:FlxText = HakureiStyle.text(INFO_X + 190, fieldY, 0, 'no.', 15, HakureiStyle.LIGHT);
		numberValue = HakureiStyle.text(INFO_X + 190, fieldY + 20, 0, '', 22, FlxColor.WHITE);
		progressKey = HakureiStyle.text(INFO_X + 380, fieldY, 0, 'progress', 15, HakureiStyle.LIGHT);
		progressValue = HakureiStyle.text(INFO_X + 380, fieldY + 20, 0, '', 22, FlxColor.WHITE);
		barBack = new FlxSprite(INFO_X + 380, fieldY + 52).makeGraphic(220, 6, HakureiStyle.LINE);
		barFill = new FlxSprite(INFO_X + 380, fieldY + 52).makeGraphic(220, 6, HakureiStyle.PINK);
		barFill.origin.set(0, 0);
		for (spr in [bigFrame, bigBack, divider, bigIcon, nameText, descText, statusKey, statusValue, numberKey, numberValue, progressKey, progressValue, barBack, barFill])
		{
			info.push(spr);
			add(spr);
		}

		// las barras de arriba y abajo
		for (spr in HakureiStyle.bar(0, 50, true)) topBar.push(spr);
		var star:FlxSprite = HakureiStyle.star(22);
		star.setPosition(26, 13);
		topBar.push(star);
		topBar.push(HakureiStyle.text(60, 9, 0, 'Achievements', 26, HakureiStyle.PINK));
		countBack = new FlxSprite(FlxG.width - 165, 22).makeGraphic(140, 6, HakureiStyle.LINE);
		countFill = new FlxSprite(countBack.x, 22).makeGraphic(140, 6, HakureiStyle.PINK);
		countFill.origin.set(0, 0);
		count = HakureiStyle.text(0, 10, 0, '', 24, FlxColor.WHITE);
		countLabel = HakureiStyle.text(0, 15, 0, 'unlocked', 18, HakureiStyle.LIGHT);
		for (spr in [countBack, countFill, count, countLabel]) topBar.push(spr);
		for (spr in HakureiStyle.bar(FlxG.height - 34, 34, false)) bottomBar.push(spr);
		var hints:FlxText = HakureiStyle.text(0, FlxG.height - 27, FlxG.width, '', 15, HakureiStyle.LIGHT);
		hints.alignment = CENTER;
		HakureiStyle.setMarkup(hints, '#arrows# move   #reset# clear it   #esc# back');
		bottomBar.push(hints);
		for (spr in topBar.concat(bottomBar)) add(spr);
		// cada cosa recuerda su altura (ID): entran y salen desde ahi
		for (spr in topBar.concat(bottomBar).concat(strip).concat(info)) spr.ID = Std.int(spr.y);

		refreshCount();
		refreshInfo();
		scroll = targetScroll();
		place(0);
	}

	function makeAchievement(achievement:String, data:Achievement, unlocked:Bool, mod:String = null):Entry
	{
		return {
			name: achievement,
			displayName: unlocked ? Language.getPhrase('achievement_$achievement', data.name) : '???',
			description: Language.getPhrase('description_$achievement', data.description),
			curProgress: data.maxScore > 0 ? Achievements.getScore(achievement) : 0,
			maxProgress: data.maxScore > 0 ? data.maxScore : 0,
			decProgress: data.maxScore > 0 ? data.maxDecimals : 0,
			unlocked: unlocked,
			ID: data.ID,
			mod: mod
		};
	}

	/** El icono de un logro: el suyo si esta conseguido y, si no, la interrogacion de lo cerrado del Freeplay. */
	function refreshIcon(i:Int)
	{
		var option:Entry = options[i];
		loadIcon(icons[i], option, ICON);
		labels[i].text = option.unlocked ? option.displayName : '? ? ?';
		labels[i].color = i == curSelected ? HakureiStyle.PINK : option.unlocked ? FlxColor.WHITE : HakureiStyle.DIM;
	}

	function loadIcon(spr:FlxSprite, option:Entry, size:Int)
	{
		var graphic = null;
		var smooth:Bool = ClientPrefs.data.antialiasing;
		if (option.unlocked)
		{
			#if MODS_ALLOWED Mods.currentModDirectory = option.mod; #end
			var image:String = 'achievements/${option.name}';
			if (Paths.fileExists('images/$image-pixel.png', IMAGE))
			{
				graphic = Paths.image('$image-pixel');
				smooth = false;
			}
			else graphic = Paths.image(image);
			if (graphic == null) graphic = Paths.image('unknownMod');
			#if MODS_ALLOWED Mods.loadTopMod(); #end
		}
		else graphic = Paths.image('freeplay/ui/locked');
		spr.loadGraphic(graphic);
		spr.antialiasing = smooth;
		spr.setGraphicSize(size, size);
		spr.updateHitbox();
	}

	/** Con mas logros de los que caben, la fila se desplaza para tener el elegido en medio. */
	function targetScroll():Float
		return FlxMath.bound(curSelected - Std.int(COLUMNS / 2), 0, Math.max(0, options.length - COLUMNS));

	function refreshCount()
	{
		var got:Int = options.filter(o -> o.unlocked).length;
		HakureiStyle.setMarkup(count, '$got #/ ${options.length}#');
		count.x = countBack.x - 15 - count.width;
		countLabel.x = count.x - 12 - countLabel.width;
		countFill.scale.x = options.length > 0 ? got / options.length : 0;
	}

	function refreshInfo()
	{
		changed = 0;
		if (options.length < 1)
		{
			for (spr in info) spr.visible = false;
			return;
		}
		var option:Entry = options[curSelected];
		loadIcon(bigIcon, option, BIG);
		HakureiStyle.setText(nameText, option.unlocked ? option.displayName.toUpperCase() : '? ? ?');
		descText.text = option.description;
		HakureiStyle.setText(statusValue, option.unlocked ? 'OBTAINED' : 'LOCKED');
		statusValue.color = option.unlocked ? HakureiStyle.PINK : HakureiStyle.LIGHT;
		HakureiStyle.setText(numberValue, StringTools.lpad('${curSelected + 1}', '0', 2) + ' / ' + StringTools.lpad('${options.length}', '0', 2));
		var progress:Bool = option.maxProgress > 0;
		progressKey.visible = progressValue.visible = barBack.visible = barFill.visible = progress;
		if (progress)
		{
			HakureiStyle.setText(progressValue,
				CoolUtil.floorDecimal(option.curProgress, option.decProgress) + ' / ' + CoolUtil.floorDecimal(option.maxProgress, option.decProgress));
			barFill.scale.x = FlxMath.bound(option.curProgress / option.maxProgress, 0, 1);
		}
	}

	function select(i:Int)
	{
		if (i == curSelected || options.length < 2) return;
		var last:Int = curSelected;
		curSelected = FlxMath.wrap(i, 0, options.length - 1);
		FlxG.sound.play(Paths.sound('touhou/menu_select'));
		refreshIcon(last);
		refreshIcon(curSelected);
		refreshInfo();
	}

	override function update(elapsed:Float)
	{
		if (leaving < 0 && subState == null)
		{
			var add:Int = (controls.UI_RIGHT_P || controls.UI_DOWN_P ? 1 : 0) - (controls.UI_LEFT_P || controls.UI_UP_P ? 1 : 0);
			if (FlxG.mouse.wheel != 0) add = FlxG.mouse.wheel > 0 ? -1 : 1;
			if (add != 0 && options.length > 1) select(FlxMath.wrap(curSelected + add, 0, options.length - 1));
			updateMouse(elapsed);
			if (options.length > 0 && controls.RESET && (options[curSelected].unlocked || options[curSelected].curProgress > 0))
				openSubState(new ResetAchievementSubstate(this));
			else if (controls.BACK)
			{
				FlxG.sound.play(Paths.sound('touhou/menu_cancel'));
				leaving = 0;
			}
		}

		arrived = Math.min(1, arrived + elapsed * 1.6);
		changed = Math.min(1, changed + elapsed * 6);
		scroll = FlxMath.lerp(targetScroll(), scroll, Math.exp(-elapsed * 14));
		if (leaving >= 0)
		{
			leaving += elapsed;
			if (leaving > 0.4 && !gone)
			{
				// mismo fondo: vuelta al menu sin fundido
				gone = true;
				FlxTransitionableState.skipNextTransIn = true;
				FlxTransitionableState.skipNextTransOut = true;
				MusicBeatState.switchState(new MainMenuState());
			}
		}
		place(elapsed);
		super.update(elapsed);
	}

	/** El raton elige el icono que tiene debajo. */
	function updateMouse(elapsed:Float)
	{
		if (FlxG.mouse.deltaScreenX == 0 && FlxG.mouse.deltaScreenY == 0)
		{
			timeNotMoving += elapsed;
			if (timeNotMoving > 2) FlxG.mouse.visible = false;
			return;
		}
		FlxG.mouse.visible = true;
		timeNotMoving = 0;
		for (i => icon in icons)
			if (icon.alpha > 0.5 && FlxG.mouse.overlaps(icon)) select(i);
	}

	/** Entran las barras, los iconos uno a uno y la ficha desde abajo; al salir, todo se va por donde vino. */
	function place(elapsed:Float)
	{
		var out:Float = leaving < 0 ? 0 : FlxEase.cubeIn(Math.min(1, leaving / 0.36));
		var here:Float = FlxEase.quartOut(arrived) * (1 - out);
		for (spr in topBar)
		{
			spr.y = spr.ID - 50 * (1 - here);
			spr.alpha = here * (spr == countBack ? 0.55 : spr == topBar[0] ? 0.95 : 1);
		}
		for (spr in bottomBar)
		{
			spr.y = spr.ID + 34 * (1 - here);
			spr.alpha = here * (spr == bottomBar[0] ? 0.95 : 1);
		}

		var step:Float = (GRID_W - ICON) / (COLUMNS - 1);
		for (i in 0...options.length)
		{
			var slot:Float = i - scroll;
			var late:Float = FlxEase.quartOut(FlxMath.bound(arrived * 1.8 - FlxMath.bound(slot, 0, COLUMNS) * 0.08, 0, 1)) * (1 - out);
			// los que se salen de la fila se desvanecen
			var alpha:Float = late * FlxMath.bound(slot + 1, 0, 1) * FlxMath.bound(COLUMNS - slot, 0, 1);
			var x:Float = GRID_X + slot * step, y:Float = GRID_Y + 30 * (1 - late);
			icons[i].setPosition(x, y);
			backs[i].setPosition(x, y);
			var on:Bool = i == curSelected, border:Int = on ? 2 : 1;
			frames[i].setPosition(x - border, y - border);
			frames[i].scale.set(ICON + border * 2, ICON + border * 2);
			frames[i].color = on ? HakureiStyle.PINK : HakureiStyle.LINE;
			labels[i].setPosition(x, y + ICON + 8);
			icons[i].alpha = backs[i].alpha = frames[i].alpha = labels[i].alpha = alpha;
			icons[i].visible = backs[i].visible = frames[i].visible = labels[i].visible = alpha > 0.01;
			if (on)
			{
				iconGlow.setPosition(x + ICON / 2 - iconGlow.width / 2, y + ICON / 2 - iconGlow.height / 2);
				iconGlow.alpha = alpha;
			}
		}
		iconGlow.visible = options.length > 0;

		var low:Float = FlxEase.quartOut(FlxMath.bound(arrived * 1.4 - 0.25, 0, 1)) * (1 - out);
		for (spr in strip)
		{
			spr.y = spr.ID + 60 * (1 - low);
			spr.alpha = low * (spr == strip[0] ? 0.85 : 1);
		}
		var fresh:Float = FlxEase.quartOut(changed);
		for (spr in info)
		{
			spr.y = spr.ID + 60 * (1 - low);
			spr.alpha = low * (info.indexOf(spr) < 3 ? 1 : fresh);
		}
		nameText.x = INFO_X + 14 * (1 - fresh);
		descText.x = INFO_X + 8 * (1 - fresh);
	}

	/** Borra el logro elegido (ResetAchievementSubstate). */
	public function resetSelected()
	{
		var option:Entry = options[curSelected];
		Achievements.variables.remove(option.name);
		Achievements.achievementsUnlocked.remove(option.name);
		option.unlocked = false;
		option.curProgress = 0;
		option.displayName = '???';
		Achievements.save();
		FlxG.save.flush();

		refreshIcon(curSelected);
		refreshCount();
		refreshInfo();
		place(0);
	}
}

/** "Erase this record?" sobre la pantalla de logros. */
class ResetAchievementSubstate extends MusicBeatSubstate
{
	var onYes:Bool = false;
	var answers:Array<FlxText> = [];
	var parent:AchievementsMenuState;

	public function new(parent:AchievementsMenuState)
	{
		super();
		this.parent = parent;

		var shade:FlxSprite = new FlxSprite().makeGraphic(1, 1, HakureiStyle.BAR_DARK);
		shade.scale.set(FlxG.width, FlxG.height);
		shade.updateHitbox();
		shade.alpha = 0;
		add(shade);
		FlxTween.tween(shade, {alpha: 0.93}, 0.3, {ease: FlxEase.quartOut});

		var title:FlxText = HakureiStyle.text(0, 236, FlxG.width, Language.getPhrase('reset_achievement', 'Erase this record?'), 40, FlxColor.WHITE);
		var name:FlxText = HakureiStyle.text(0, 304, FlxG.width, parent.options[parent.curSelected].displayName, 26, HakureiStyle.PINK);
		for (text in [title, name])
		{
			text.alignment = CENTER;
			add(text);
		}
		for (i => answer in ['Yes', 'No'])
		{
			var text:FlxText = HakureiStyle.text(0, 400, 0, Language.getPhrase(answer), 40, FlxColor.WHITE);
			text.x = FlxG.width / 2 + (i == 0 ? -120 : 120) - text.width / 2;
			answers.push(text);
			add(text);
		}
		refresh();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (controls.BACK)
		{
			FlxG.sound.play(Paths.sound('touhou/menu_cancel'));
			close();
		}
		else if (controls.UI_LEFT_P || controls.UI_RIGHT_P)
		{
			onYes = !onYes;
			FlxG.sound.play(Paths.sound('touhou/menu_select'));
			refresh();
		}
		else if (controls.ACCEPT)
		{
			if (onYes) parent.resetSelected();
			FlxG.sound.play(Paths.sound('touhou/menu_cancel'));
			close();
		}
	}

	function refresh()
	{
		for (i => text in answers)
		{
			var on:Bool = (i == 0) == onYes;
			text.color = on ? HakureiStyle.PINK : FlxColor.WHITE;
			text.alpha = on ? 1 : 0.45;
		}
	}
}
#end
