package substates;

import backend.Raymond;
import flixel.text.FlxText;
import objects.HakureiStyle;
import objects.RaymondDialogue;

/**
 * Salir del juego desde el menu principal (el usuario, 25/12/2026; docs/specs/title-and-menu.md): pregunta si es seguro y, si Raymond ya se ha presentado,
 * se despide ella, sin dibujo ni nombre, solo su letra y su voz: lo estara esperando. Cerrar la ventana de otra manera no pregunta nada.
 */
class ExitSubState extends MusicBeatSubstate
{
	static inline final CENTER_Y:Float = 330;

	var dark:FlxSprite;
	var words:Array<FlxText> = [];
	/** SI y NO, cada uno en blanco y en rosa. */
	var dim:Array<FlxText> = [];
	var lit:Array<FlxText> = [];
	var picked:Int = 1;
	var cool:Float = 0.15;

	var talk:RaymondDialogue;
	var queue:Array<RaymondLine> = [];
	/** Ya ha dicho que si: la musica se calla (el menu, debajo, no la vuelve a subir). */
	public static var leaving(default, null):Bool = false;
	var closed:Void->Void;

	public function new(closed:Void->Void)
	{
		super();
		this.closed = closed;
		leaving = false;
	}

	override function create()
	{
		super.create();
		add(dark = new FlxSprite().makeGraphic(1, 1, 0xFF05000B));
		dark.scale.set(FlxG.width, FlxG.height);
		dark.updateHitbox();
		dark.alpha = 0;
		FlxTween.tween(dark, {alpha: 0.82}, 0.2);

		words.push(HakureiStyle.text(0, CENTER_Y - 90, FlxG.width, 'Leave the game?', 46, FlxColor.WHITE));
		words.push(HakureiStyle.text(0, CENTER_Y - 28, FlxG.width, 'Everything is saved', 20, HakureiStyle.LIGHT));
		for (text in words)
		{
			text.alignment = CENTER;
			add(text);
		}
		for (i => name in ['Yes', 'No'])
			for (list in [dim, lit])
			{
				var text:FlxText = HakureiStyle.text(0, CENTER_Y + 34, 0, name, 44, list == lit ? HakureiStyle.PINK : FlxColor.WHITE);
				text.x = 640 + (i == 0 ? -110 : 110) - text.width / 2;
				list.push(text);
				add(text);
			}
		light();
	}

	function light()
		for (i in 0...2)
		{
			lit[i].visible = i == picked;
			dim[i].visible = i != picked;
			dim[i].alpha = 0.6;
		}

	function pick(which:Int)
	{
		if (picked == which) return;
		picked = which;
		FlxG.sound.play(Paths.sound('touhou/menu_select'));
		light();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		cool -= elapsed;
		if (cool > 0) return;
		if (leaving)
		{
			if (talk == null || !controls.ACCEPT && !FlxG.mouse.justPressed) return;
			if (!talk.finished) talk.finish();
			else next();
			return;
		}

		if (controls.UI_LEFT_P || controls.UI_RIGHT_P) pick(1 - picked);
		var clicked:Bool = false;
		if (FlxG.mouse.visible)
			for (i in 0...2)
				if (FlxG.mouse.overlaps(dim[i]) || FlxG.mouse.overlaps(lit[i]))
				{
					if (FlxG.mouse.deltaScreenX != 0 || FlxG.mouse.deltaScreenY != 0) pick(i);
					clicked = clicked || FlxG.mouse.justPressed && picked == i;
				}

		if (controls.BACK || (controls.ACCEPT || clicked) && picked == 1)
		{
			FlxG.sound.play(Paths.sound('touhou/menu_cancel'));
			close();
			if (closed != null) closed();
		}
		else if (controls.ACCEPT || clicked) leave();
	}

	function leave()
	{
		leaving = true;
		cool = 0.3;
		FlxG.mouse.visible = false;
		FlxG.sound.play(Paths.sound('touhou/menu_ok'));
		for (text in words.concat(dim).concat(lit)) FlxTween.tween(text, {alpha: 0}, 0.25);
		FlxTween.tween(dark, {alpha: 1}, 0.4);
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.5, 0, _ -> FlxG.sound.music.pause());
		queue = goodbye();
		if (queue.length < 1)
		{
			new FlxTimer().start(0.5, function(_) quit());
			return;
		}
		new FlxTimer().start(0.6, function(_)
		{
			add(talk = new RaymondDialogue(160, 262, 960, 196));
			talk.hideName();
			next();
		});
	}

	/** La primera vez, una charla corta; despues, una frase distinta cada vez. */
	static function goodbye():Array<RaymondLine>
	{
		if (Raymond.phase < Raymond.DONE) return [];
		var times:Int = Raymond.counted('raymondExits');
		if (!Main.isTestRun())
		{
			FlxG.save.data.raymondExits = times + 1;
			FlxG.save.flush();
		}
		if (times < 1) return Raymond.lines('exit_first');
		var list:Array<RaymondLine> = Raymond.lines('exit');
		return [list[(times - 1) % list.length]];
	}

	function next()
	{
		cool = 0.15;
		if (queue.length < 1)
		{
			talk.visible = false;
			talk = null;
			new FlxTimer().start(0.35, function(_) quit());
			return;
		}
		var line:RaymondLine = queue.shift();
		talk.say(Raymond.fill(line.text), line.tone);
	}

	/** Como la X de la ventana: PlayerActs y el programa de Raymond se enteran igual. */
	static function quit()
		FlxG.stage.window.close();
}
