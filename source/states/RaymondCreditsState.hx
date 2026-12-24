package states;

import backend.Raymond;
import backend.RaymondFinale;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import objects.RaymondDialogue;
import objects.UndertaleUI;

/**
 * Los creditos de los finales de Raymond (24/12/2026, provisionales: el usuario definira que se ve). Suben solos sobre negro, con la musica de la tienda
 * muy despacio en los finales malos y la de la portada en el bueno. ENTER, mantenido, los acelera; ESC, mantenido un momento, los salta. En los malos,
 * ella se cuela entre los nombres (`ella` en data/raymond/credits.json, que hace tools/build_raymond_credits.py); en el bueno ya no esta.
 */
class RaymondCreditsState extends MusicBeatState
{
	static inline final SPEED:Float = 62;
	static inline final SKIP:Float = 0.8;

	var good:Bool;
	var lines:FlxTypedGroup<FlxText>;
	var last:FlxText;
	var hint:FlxText;
	var held:Float = 0;
	var time:Float = 0;
	var leaving:Bool = false;

	public function new(good:Bool)
	{
		super();
		this.good = good;
	}

	override function create()
	{
		FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
		super.create();
		FlxG.camera.bgColor = FlxColor.BLACK;
		FlxG.mouse.visible = false;
		persistentUpdate = true;
		#if DISCORD_ALLOWED DiscordClient.changePresence('Credits', null); #end
		FlxG.sound.playMusic(Paths.music(good ? 'tea-time' : 'gaster_shop'), 0);
		FlxG.sound.music.pitch = good ? 0.9 : 0.6;
		FlxG.sound.music.fadeIn(2, 0, 0.6);

		add(lines = new FlxTypedGroup<FlxText>());
		var y:Float = FlxG.height + 40;
		var data:{lines:Array<Array<String>>} = haxe.Json.parse(Paths.getTextFromFile('data/raymond/credits.json'));
		y = line(Raymond.renamed && !good ? 'Raymonds Revenge 2027' : 'FNF 2026 Custom Playground', y, 64, UndertaleUI.YELLOW) + 70;
		for (entry in data.lines)
			switch (entry[0])
			{
				case 'title': y = line(entry[1], y + 64, 32, 0xFFFF7890) + 14;
				case 'name': y = line(entry[1], y + 6, 48, FlxColor.WHITE);
				case 'note': y = line(entry[1], y - 4, 32, UndertaleUI.GRAY);
				case 'ella': if (!good) y = line(entry[1], y + 46, 48, RaymondDialogue.NAME_COLOR);
				default:
					y += 330;
					last = null;
					y = line(Raymond.fill(good ? 'Thank you for playing, {PLAYER}.' : 'Thank you for losing, {PLAYER}.'), y, 48, FlxColor.WHITE);
			}
		hint = UndertaleUI.text(0, 672, FlxG.width - 40, '[ENTER] Faster   [ESC] Skip', UndertaleUI.GRAY, RIGHT, 32);
		add(hint);
	}

	/** Un renglon en el centro. Devuelve donde acaba. */
	function line(content:String, y:Float, size:Int, color:FlxColor):Float
	{
		last = UndertaleUI.text(0, y, FlxG.width, content, color, CENTER, size);
		last.scrollFactor.set();
		lines.add(last);
		return y + size + 6;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (leaving) return;
		time += elapsed;
		hint.alpha = Math.max(0, Math.min(1, 6 - time));
		// se queda la ultima frase en medio y, un poco despues, se va solo
		var rest:Float = last.y - 330;
		if (rest > 0) for (text in lines.members) text.y -= Math.min(rest, SPEED * (controls.pressed('accept') ? 7 : 1) * elapsed);
		else if ((held += elapsed) > 4) leave();
		if (rest > 0)
		{
			held = controls.pressed('back') ? held + elapsed : 0;
			if (held > SKIP) leave();
		}
		else if (controls.ACCEPT) leave();
	}

	override function destroy()
	{
		if (FlxG.sound.music != null) FlxG.sound.music.pitch = 1; // el tono se queda en el sonido de una pantalla a otra
		super.destroy();
	}

	function leave()
	{
		leaving = true;
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(1.2, 0);
		FlxG.camera.fade(FlxColor.BLACK, 1.2, false, () -> RaymondFinale.leave());
	}
}
