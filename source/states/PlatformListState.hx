package states;

import backend.platform.PlatformLevels;
import flixel.addons.transition.FlxTransitionableState;
import flixel.text.FlxText;
import objects.HakureiBackground;
import objects.HakureiStyle;

private typedef LevelRow =
{
	id:String,
	name:String,
	open:Bool
}

/**
 * PLATFORMING, debajo de DANMAKUS en el menu principal (el usuario, 27/12/2026): los niveles de plataformas ya pasados, para jugarlos sueltos cuando se
 * quiera. No dan nada: ni carta ni estrella. Los que faltan salen como «? ? ?». Con el estilo del Freeplay (HakureiStyle); a la derecha, una foto del nivel
 * (images/platform/previews, tools/build_platform_previews.py). Spec: docs/specs/platforming.md.
 */
class PlatformListState extends MusicBeatState
{
	/** Depuracion (Main -platform-list-all): todos, aunque no se hayan pasado. */
	public static var showAll:Bool = false;

	static inline final LIST_X:Float = 70;
	static inline final LIST_Y:Float = 108;
	static inline final STEP:Float = 44;
	static inline final PIC_X:Float = 700;
	static inline final PIC_Y:Float = 150;
	static inline final PIC_W:Int = 512;
	static inline final PIC_H:Int = 384;

	static var last:Int = 0;

	var rows:Array<LevelRow> = [];
	var dim:Array<FlxText> = [];
	var lit:Array<FlxText> = [];
	var glow:Array<Float> = [];
	var selected:Int = 0;
	var leaving:Bool = false;
	var pic:FlxSprite;
	var question:FlxText;
	var about:FlxText;
	var picAge:Float = 1;

	/** `select`: el nivel del que se vuelve. */
	public function new(?select:String)
	{
		super();
		for (id in PlatformLevels.all()) rows.push({id: id, name: PlatformLevels.nameOf(id), open: showAll || PlatformLevels.beaten(id)});
		selected = select == null ? last : Std.int(Math.max(0, Lambda.findIndex(rows, row -> row.id == select)));
	}

	override function create()
	{
		persistentUpdate = true;
		MainMenuState.ensureMenuMusic(true);
		super.create();
		#if DISCORD_ALLOWED DiscordClient.changePresence('In the Menus', null); #end

		add(new HakureiBackground(0.5));
		for (part in HakureiStyle.bar(0, 64, true)) add(part);
		add(HakureiStyle.text(LIST_X, 14, 0, 'Platforming', 32, FlxColor.WHITE));
		var count:FlxText = HakureiStyle.text(FlxG.width - 370, 20, 300, '${rows.filter(row -> row.open).length} / ${rows.length}', 24, HakureiStyle.PINK);
		count.alignment = RIGHT;
		add(count);

		for (i => row in rows)
		{
			var name:String = row.open ? row.name : '? ? ?';
			dim.push(HakureiStyle.text(LIST_X, LIST_Y + i * STEP, 0, name, 30, row.open ? FlxColor.WHITE : HakureiStyle.DIM));
			lit.push(HakureiStyle.text(LIST_X, LIST_Y + i * STEP, 0, name, 30, HakureiStyle.PINK));
			glow.push(i == selected ? 1 : 0);
			add(dim[i]);
			add(lit[i]);
		}

		var edge:FlxSprite = HakureiStyle.glow(PIC_W, PIC_H);
		edge.setPosition(PIC_X - 30, PIC_Y - 30);
		add(edge);
		add(new FlxSprite(PIC_X - 2, PIC_Y - 2).makeGraphic(PIC_W + 4, PIC_H + 4, HakureiStyle.PINK));
		add(new FlxSprite(PIC_X, PIC_Y).makeGraphic(PIC_W, PIC_H, HakureiStyle.BAR_DARK));
		add(pic = new FlxSprite(PIC_X, PIC_Y));
		add(question = HakureiStyle.text(PIC_X, PIC_Y + PIC_H / 2 - 40, PIC_W, '? ? ?', 60, HakureiStyle.DIM));
		question.alignment = CENTER;
		add(about = HakureiStyle.plain(PIC_X, PIC_Y + PIC_H + 22, PIC_W, ' ', 20, HakureiStyle.LIGHT));
		about.alignment = CENTER;

		for (part in HakureiStyle.bar(672, 48, false)) add(part);
		var keys:FlxText = HakureiStyle.text(LIST_X, 684, 0, '', 20, FlxColor.WHITE);
		HakureiStyle.setMarkup(keys, '#Up and down# choose     #Accept# play     #Back# main menu');
		add(keys);
		show();
		place(1);
	}

	function show()
	{
		last = selected;
		var row:LevelRow = rows[selected];
		var image = row.open && Paths.fileExists('images/platform/previews/${row.id}.png', IMAGE) ? Paths.image('platform/previews/${row.id}') : null;
		pic.visible = image != null;
		question.visible = !row.open;
		if (image != null)
		{
			pic.loadGraphic(image);
			pic.antialiasing = false;
			pic.setGraphicSize(PIC_W, PIC_H);
			pic.updateHitbox();
		}
		about.text = row.open ? 'Only for fun: it gives no cards or stars.' : 'Beat it on the map to play it here.';
		picAge = 0;
	}

	function place(elapsed:Float)
	{
		for (i in 0...rows.length)
		{
			glow[i] = FlxMath.lerp(i == selected ? 1 : 0, glow[i], Math.exp(-elapsed * 16));
			dim[i].x = lit[i].x = LIST_X + 22 * glow[i];
			dim[i].alpha = 0.75 * (1 - glow[i]);
			lit[i].alpha = glow[i];
		}
		pic.alpha = Math.min(1, picAge / 0.2);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		picAge += elapsed;
		place(elapsed);
		if (leaving) return;
		var move:Int = (controls.UI_DOWN_P ? 1 : 0) - (controls.UI_UP_P ? 1 : 0) - (FlxG.mouse.wheel > 0 ? 1 : FlxG.mouse.wheel < 0 ? -1 : 0);
		if (move != 0)
		{
			selected = FlxMath.wrap(selected + move, 0, rows.length - 1);
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_MOVE));
			show();
		}
		if (controls.BACK)
		{
			leaving = true;
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_BACK));
			MusicBeatState.switchState(new MainMenuState());
		}
		else if (controls.ACCEPT) play();
	}

	function play()
	{
		if (!rows[selected].open)
		{
			FlxG.sound.play(Paths.sound(ExtrasState.SFX_LOCKED));
			return;
		}
		leaving = true;
		FlxG.sound.play(Paths.sound(ExtrasState.SFX_OK));
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.5, 0);
		FlxG.camera.fade(FlxColor.BLACK, 0.5, false, function()
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(PlatformState.solo(rows[selected].id));
		});
	}
}
