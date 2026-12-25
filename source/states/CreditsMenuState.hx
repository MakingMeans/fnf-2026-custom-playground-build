package states;

import backend.MenuBeat;
import flixel.effects.FlxFlicker;
import flixel.text.FlxText;
import objects.HakureiBackground;
import objects.HakureiStyle;
import objects.Visions;

private typedef CreditsOption =
{
	name:String,
	about:String,
	visions:Array<String>,
	open:Void->flixel.FlxState
}

/**
 * CREDITS del menu principal (24/12/2026; docs/specs/credits.md): elegir que creditos se ven. Sale en el menu cuando ya se ha visto algun final. Hoy hay
 * dos estilos, y para otro mas basta una linea en `options`. El mismo aspecto que el menu principal: la lista a la izquierda y la vision en el anillo.
 */
class CreditsMenuState extends MusicBeatState
{
	static inline final LIST_X:Float = 55;
	static inline final LIST_Y:Float = 262;
	static inline final STEP_Y:Float = 74;
	static inline final RING_X:Float = 870;
	static inline final RING_Y:Float = 330;

	static var selected:Int = 0;

	var options:Array<CreditsOption>;
	var ring:FlxSprite;
	var visions:Visions;
	var about:FlxText;
	var title:FlxText;
	var dim:Array<FlxText> = [];
	var lit:Array<FlxText> = [];
	var glow:Array<Float> = [];
	var clock:Float = 0;
	var chosenTime:Float = -1;
	var mouseIdle:Float = 0;

	/** Se ensena con cualquiera de los cuatro finales visto. */
	public static function unlocked():Bool
		return StaffRollState.latest() > -1;

	override function create()
	{
		MainMenuState.ensureMenuMusic(true);
		super.create();
		persistentUpdate = true;
		#if DISCORD_ALLOWED DiscordClient.changePresence('In the Menus', null); #end
		var ending:Int = Std.int(Math.max(0, StaffRollState.latest()));
		options = [
			{name: 'Staff Roll', about: 'Every world, every song and a letter', visions: ['credits1', 'credits3'], open: () -> new StaffRollState(ending, true)},
			{name: "Raymond's Credits", about: 'The short ones, on a black screen', visions: ['credits2'], open: () -> new RaymondCreditsState(ending == 3, true)}
		];
		selected = FlxMath.wrap(selected, 0, options.length - 1);

		add(new HakureiBackground(0.2, false));
		add(ring = new FlxSprite().loadGraphic(Paths.image('nightmenu/ring')));
		ring.antialiasing = ClientPrefs.data.antialiasing;
		ring.color = 0xFFFFD4F2;
		ring.setPosition(RING_X - ring.frameWidth / 2, RING_Y - ring.frameHeight / 2);
		add(visions = new Visions(RING_X, RING_Y));

		add(title = HakureiStyle.text(LIST_X, 60, 0, 'Credits', 56, FlxColor.WHITE));
		for (i => option in options)
		{
			dim.push(HakureiStyle.text(LIST_X, LIST_Y + i * STEP_Y, 0, option.name, 34, FlxColor.WHITE));
			lit.push(HakureiStyle.text(LIST_X, LIST_Y + i * STEP_Y, 0, option.name, 34, HakureiStyle.PINK));
			glow.push(i == selected ? 1 : 0);
			add(dim[i]);
			add(lit[i]);
		}
		add(about = HakureiStyle.text(RING_X - 340, 636, 680, options[selected].about, 20, HakureiStyle.LIGHT));
		about.alignment = CENTER;
		visions.show(options[selected].visions);
		place(0);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		clock += elapsed;
		if (chosenTime >= 0) chosenTime += elapsed;
		else
		{
			if (controls.UI_UP_P) change(-1);
			if (controls.UI_DOWN_P) change(1);
			if (controls.UI_LEFT_P) visions.turn(-1);
			if (controls.UI_RIGHT_P) visions.turn(1);
			var clicked:Bool = false;
			if (FlxG.mouse.deltaScreenX != 0 || FlxG.mouse.deltaScreenY != 0 || FlxG.mouse.justPressed)
			{
				FlxG.mouse.visible = true;
				mouseIdle = 0;
				for (i => item in lit)
					if (FlxG.mouse.overlaps(item))
					{
						if (i != selected) change(i - selected);
						clicked = FlxG.mouse.justPressed;
					}
			}
			else if ((mouseIdle += elapsed) > 2) FlxG.mouse.visible = false;
			if (controls.BACK)
			{
				chosenTime = 0;
				FlxG.mouse.visible = false;
				FlxG.sound.play(Paths.sound('touhou/menu_cancel'));
				MusicBeatState.switchState(new MainMenuState());
			}
			else if (controls.ACCEPT || clicked)
			{
				chosenTime = 0;
				FlxG.mouse.visible = false;
				FlxG.sound.play(Paths.sound('touhou/menu_ok'));
				if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.9, 0);
				FlxFlicker.flicker(lit[selected], 1, 0.06, false, false, _ -> FlxG.camera.fade(FlxColor.BLACK, 0.5, false, function()
				{
					FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
					MusicBeatState.switchState(options[selected].open());
				}));
			}
		}
		place(elapsed);
	}

	function change(by:Int)
	{
		selected = FlxMath.wrap(selected + by, 0, options.length - 1);
		FlxG.sound.play(Paths.sound('touhou/menu_select'));
		visions.show(options[selected].visions);
		HakureiStyle.setText(about, options[selected].about);
	}

	function place(elapsed:Float)
	{
		var others:Float = chosenTime < 0 ? 1 : Math.max(0, 1 - chosenTime / 0.4);
		for (i in 0...options.length)
		{
			glow[i] = FlxMath.lerp(i == selected ? 1 : 0, glow[i], Math.exp(-elapsed * 16));
			dim[i].x = lit[i].x = LIST_X + 25 * glow[i];
			dim[i].alpha = 0.6 * (1 - glow[i]) * others;
			lit[i].alpha = glow[i] * (i == selected ? 1 : others);
		}
		var beat:Float = MenuBeat.pulse();
		ring.angle = clock * 7;
		ring.scale.set(1 + beat * 0.008, 1 + beat * 0.008);
		ring.alpha = 0.95 * others * (0.85 + 0.15 * beat);
		visions.presence = about.alpha = title.alpha = others;
	}
}
