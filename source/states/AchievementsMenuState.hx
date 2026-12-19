package states;

import flixel.group.FlxGroup;
import flixel.math.FlxRect;
import flixel.text.FlxText.FlxTextAlign;
import flixel.util.FlxSort;
import objects.NightScene;
import objects.NightText;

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
 * Los logros, como el registro de cartas de un Touhou (14/12/2026): la lista numerada a la izquierda y, a la derecha, la carta del
 * elegido. Misma noche que el menu principal (NightScene), y se entra y se sale sin fundido. RESET borra el elegido.
 */
class AchievementsMenuState extends MusicBeatState
{
	static inline var LIST_X:Float = 62;
	static inline var LIST_Y:Float = 138;
	static inline var STEP:Float = 62;
	/** Lo ancho de la lista, y cuantas filas caben sin desplazarla. */
	static inline var WIDTH:Float = 560;
	static inline var ROWS:Int = 9;
	/** Centro de la carta. */
	static inline var CARD_X:Float = NightScene.MOON_X + NightScene.ASIDE;
	static inline var CARD_Y:Float = 336;

	public var curSelected:Int = 0;
	public var options:Array<Entry> = [];

	var streak:FlxSprite;
	var title:NightText;
	var count:NightText;
	var list:FlxGroup;
	var rows:Array<Array<FlxSprite>> = []; // numero, nombre, puntos y estado de cada fila
	var glow:Array<Float> = [];
	var card:FlxSprite;
	var picture:FlxSprite;
	var nameText:NightText;
	var descText:NightText;
	var barBack:FlxSprite;
	var barFill:FlxSprite;
	var progressText:NightText;

	var arrived:Float = 0;
	var leaving:Float = -1;
	var gone:Bool = false;
	var scroll:Float = 0;
	var turned:Float = 0; // la carta se da la vuelta al cambiar: 0 a 1

	override function create()
	{
		MainMenuState.ensureMenuMusic(true);
		if (!FlxTransitionableState.skipNextTransOut) NightScene.snapToMenu();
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

		add(new NightScene(true, true));
		add(title = new NightText(LIST_X, 44, 'Achievement Record', 46, NightText.BOLD_ITALIC, FlxColor.WHITE, 0xFF7A1E58));
		add(count = new NightText(LIST_X, 62, '', 28, NightText.BOLD_ITALIC, 0xFFFFD6E4, NightText.SHADE, 2, WIDTH, RIGHT));
		add(streak = sprite('streak'));
		add(list = new FlxGroup());
		for (i in 0...options.length)
		{
			rows.push(makeRow(i));
			glow.push(i == curSelected ? 1 : 0);
		}

		add(card = sprite('card'));
		add(picture = new FlxSprite());
		add(nameText = cardText(27, NightText.BOLD, 0xFF6A1440));
		add(descText = cardText(21, NightText.ITALIC, 0xFF7A3054));
		add(barBack = new FlxSprite().makeGraphic(230, 10, 0xFFE3B3C8));
		add(barFill = new FlxSprite().makeGraphic(230, 10, 0xFFB92560));
		add(progressText = cardText(20, NightText.BOLD, 0xFFB92560));

		refreshCount();
		refreshCard();
		scroll = targetScroll();
		streak.y = rowY(curSelected) - 15;
		place(0);
	}

	function sprite(name:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('nightmenu/$name'));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.moves = false;
		return spr;
	}

	/** Letra sobre la carta: oscura y sin resplandor. */
	function cardText(size:Int, style:String, color:FlxColor):NightText
		return new NightText(0, 0, '', size, style, color, FlxColor.WHITE, 0, 286, CENTER);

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

	function makeRow(i:Int):Array<FlxSprite>
	{
		var option:Entry = options[i];
		var number:NightText = new NightText(0, 0, 'No.' + StringTools.lpad('${i + 1}', '0', 2), 22, NightText.ITALIC, 0xFFCDB9E2);
		var name:NightText = new NightText(0, 0, option.displayName, 28, NightText.BOLD, option.unlocked ? FlxColor.WHITE : 0xFFCDB9E2);
		var state:NightText = new NightText(0, 0, option.unlocked ? 'Obtained' : '-   -   -', 22, NightText.ITALIC, option.unlocked ? 0xFFFFA9C8 : 0xFFB09ACB);
		var dots:FlxSprite = sprite('dots'); // los puntos rellenan el hueco entre el nombre y el estado
		dots.clipRect = new FlxRect(0, 0, Math.max(0, Math.floor((WIDTH - 78 - name.width - state.width - 26) / 5) * 5), 4);
		var row:Array<FlxSprite> = [number, name, dots, state];
		for (spr in row) list.add(spr);
		return row;
	}

	inline function rowY(i:Int):Float
		return LIST_Y + (i - scroll) * STEP;

	/** Con mas logros de los que caben, la lista se desplaza para dejar a la vista el siguiente al elegido. */
	function targetScroll():Float
		return FlxMath.bound(curSelected - (ROWS - 2), 0, Math.max(0, options.length - ROWS));

	function refreshCount()
		count.text = '${options.filter(o -> o.unlocked).length} / ${options.length}';

	function refreshCard()
	{
		var option:Entry = options[curSelected];
		turned = 0;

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
		else graphic = Paths.image('achievements/lockedachievement');
		picture.loadGraphic(graphic);
		picture.antialiasing = smooth;

		nameText.text = option.displayName;
		descText.text = option.description;
		var progress:Bool = option.maxProgress > 0;
		barBack.visible = barFill.visible = progressText.visible = progress;
		if (progress) progressText.text = CoolUtil.floorDecimal(option.curProgress, option.decProgress) + ' / ' + CoolUtil.floorDecimal(option.maxProgress, option.decProgress);
	}

	override function update(elapsed:Float)
	{
		if (leaving < 0 && subState == null)
		{
			var add:Int = (controls.UI_DOWN_P ? 1 : 0) - (controls.UI_UP_P ? 1 : 0);
			if (FlxG.mouse.wheel != 0) add = FlxG.mouse.wheel > 0 ? -1 : 1;
			if (add != 0 && options.length > 1)
			{
				curSelected = FlxMath.wrap(curSelected + add, 0, options.length - 1);
				FlxG.sound.play(Paths.sound('touhou/menu_select'));
				refreshCard();
			}
			if (controls.RESET && (options[curSelected].unlocked || options[curSelected].curProgress > 0)) openSubState(new ResetAchievementSubstate(this));
			else if (controls.BACK)
			{
				FlxG.sound.play(Paths.sound('touhou/menu_cancel'));
				NightScene.gust = 0.5;
				leaving = 0;
			}
		}

		arrived = Math.min(1, arrived + elapsed * 1.5);
		turned = Math.min(1, turned + elapsed * 4.5);
		scroll = FlxMath.lerp(targetScroll(), scroll, Math.exp(-elapsed * 14));
		if (leaving >= 0)
		{
			leaving += elapsed;
			if (leaving > 0.4 && !gone)
			{
				gone = true;
				FlxTransitionableState.skipNextTransIn = true;
				FlxTransitionableState.skipNextTransOut = true;
				MusicBeatState.switchState(new MainMenuState());
			}
		}
		place(elapsed);
		super.update(elapsed);
	}

	/** La lista entra y sale por la izquierda y la carta por la derecha. */
	function place(elapsed:Float)
	{
		var out:Float = leaving < 0 ? 0 : FlxEase.cubeIn(Math.min(1, leaving / 0.36));
		var here:Float = FlxEase.quartOut(arrived) * (1 - out);
		title.x = LIST_X - 120 * (1 - here);
		count.x = LIST_X - 120 * (1 - here);
		title.alpha = count.alpha = here;

		for (i => row in rows)
		{
			glow[i] = FlxMath.lerp(i == curSelected ? 1 : 0, glow[i], Math.exp(-elapsed * 16));
			var y:Float = rowY(i), place:Float = i - scroll;
			var late:Float = FlxEase.quartOut(FlxMath.bound(arrived * 1.6 - FlxMath.bound(place, 0, ROWS) * 0.06, 0, 1)) * (1 - out);
			// las que se salen de la ventana se desvanecen
			var alpha:Float = late * FlxMath.bound(1 + place, 0, 1) * FlxMath.bound(ROWS - place, 0, 1) * (0.78 + 0.22 * glow[i]);
			var x:Float = LIST_X - 120 * (1 - late) + glow[i] * 10;
			row[0].setPosition(x, y + 6);
			row[1].setPosition(x + 78, y);
			row[2].setPosition(x + 78 + row[1].width + 12, y + 24);
			row[3].setPosition(x + WIDTH - row[3].width, y + 6);
			for (spr in row)
			{
				spr.visible = alpha > 0.01;
				spr.alpha = alpha;
			}
			row[2].alpha = alpha * 0.4;
		}
		streak.setPosition(LIST_X - 46 - 200 * (1 - here), FlxMath.lerp(rowY(curSelected) - 15, streak.y, Math.exp(-elapsed * 18)));
		streak.alpha = here * 0.9;

		// la carta gira sobre si misma: todo lo suyo va centrado, asi que basta con estrechar cada cosa
		var turn:Float = Math.max(0.04, FlxEase.quartOut(turned));
		var x:Float = CARD_X + 260 * (1 - here), y:Float = CARD_Y + Math.sin(FlxG.game.ticks / 1100) * 4;
		center(card, x, y, turn);
		center(picture, x, y - 106, turn * 0.88);
		picture.scale.y = 0.88;
		nameText.setPosition(x - nameText.width / 2, y + 18);
		descText.setPosition(x - descText.width / 2, y + 26 + nameText.height);
		center(barBack, x, y + 192, turn);
		center(barFill, x, y + 192, turn);
		progressText.setPosition(x - progressText.width / 2, y + 158);
		nameText.scale.x = descText.scale.x = progressText.scale.x = turn;
		for (spr in [card, picture, nameText, descText, progressText, barBack, barFill]) spr.alpha = here;

		var option:Entry = options[curSelected];
		var done:Float = option.maxProgress > 0 ? FlxMath.bound(option.curProgress / option.maxProgress, 0, 1) : 0;
		barFill.scale.x = turn * done;
		barFill.x = barBack.x - barBack.width * turn * (1 - done) / 2;
	}

	function center(spr:FlxSprite, x:Float, y:Float, turn:Float)
	{
		spr.setPosition(x - spr.frameWidth / 2, y - spr.frameHeight / 2);
		spr.scale.x = turn;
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

		for (spr in rows[curSelected])
		{
			list.remove(spr, true);
			spr.destroy();
		}
		rows[curSelected] = makeRow(curSelected);
		refreshCount();
		refreshCard();
		place(0);
	}
}

/** "Erase this record?" sobre la pantalla de logros. */
class ResetAchievementSubstate extends MusicBeatSubstate
{
	var onYes:Bool = false;
	var answers:Array<NightText> = [];
	var parent:AchievementsMenuState;

	public function new(parent:AchievementsMenuState)
	{
		super();
		this.parent = parent;

		var shade:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0xFF0E0626);
		shade.scale.set(FlxG.width, FlxG.height);
		shade.updateHitbox();
		shade.alpha = 0;
		add(shade);
		FlxTween.tween(shade, {alpha: 0.82}, 0.3, {ease: FlxEase.quartOut});

		add(new NightText(0, 226, Language.getPhrase('reset_achievement', 'Erase this record?'), 46, NightText.BOLD_ITALIC, FlxColor.WHITE, 0xFF7A1E58, 2, FlxG.width, CENTER));
		add(new NightText(0, 304, parent.options[parent.curSelected].displayName, 30, NightText.BOLD, 0xFFFFD6E4, NightText.SHADE, 2, FlxG.width, CENTER));
		for (i => answer in ['Yes', 'No'])
		{
			var text:NightText = new NightText(0, 400, Language.getPhrase(answer), 44, NightText.BOLD, FlxColor.WHITE, 0xFFFF5F98);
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
			text.alpha = on ? 1 : 0.45;
			text.scale.set(on ? 1 : 0.82, on ? 1 : 0.82);
		}
	}
}
#end