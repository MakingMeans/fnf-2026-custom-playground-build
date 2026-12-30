package states.stages.extras;

import flixel.addons.display.FlxBackdrop;
import objects.Note;
import states.stages.objects.Covers;
import states.stages.objects.NoHealZones;
import states.stages.objects.TrapNotes;

/** Parasite (W11): el parasito te chupa vida con cada nota que canta, sin matar. */
class ParasiteExtra extends SongExtra
{
	static inline final DRAIN:Float = 0.015; // con 0,02, lo mismo que cura una nota tuya, jugando perfecto se acababa al 57 % y la mision pide el 60
	static inline final FLOOR:Float = 0.24;

	override function opponentNoteHit(note:Note)
		if (!note.isSustainNote) drain(DRAIN, FLOOR);
}

/**
 * Baumkuchen End Credits (W11): en las partes grises del video llueve y nada cura; en las de color, los titulos de credito suben por encima de tus
 * notas (con la verde, no). Los textos son nuestros.
 */
class BaumkuchenExtra extends SongExtra
{
	static final CREDITS:Array<Array<String>> = [['LEAD VOCALS', 'Kasane Teto'], ['ARROWS', 'You'], ['MISSES', 'Also you'], ['CAKE', 'Sliced on set'],
		['RAIN', 'The gray parts'], ['STUNT DOUBLE', 'Boyfriend'], ['CATERING', 'Baumkuchen, mostly'], ['HEALTH BAR', 'Hanging in there'],
		['COVERING YOUR NOTES', 'These credits'], ['LAWYER', 'Phoenix something'], ['NO ARROWS', 'were harmed'], ['SPECIAL THANKS', "Reimu's donation box"],
		['DIRECTED BY', 'Somebody else'], ['SEQUEL', 'Probably not']];
	/** Los tramos en los que pasan, en ms; cada cuanto sale uno (s) y a que velocidad suben (px/s). */
	static final ROLLS:Array<Array<Float>> = [[23000, 43000], [89000, 113000], [122500, 135000]];
	static inline final EVERY:Float = 1.75;
	static inline final SPEED:Float = 105;

	var zones:NoHealZones;
	var rain:FlxBackdrop;
	var lines:Array<FlxText> = [];
	var wait:Float = 0;
	var next:Int = 0;
	var lane:Float = 0;

	override function createPost()
	{
		TrapNotes.harder(play, 2); // los fallos, el doble (el usuario, 30/12/2026)
		var strums = play.playerStrums.members;
		lane = (strums[0].x + strums[3].x + strums[3].width) / 2;
		rain = new FlxBackdrop(Paths.image('w11/rain'));
		rain.scale.set(1.6, 1.6);
		rain.updateHitbox();
		rain.velocity.set(-240, 1080);
		rain.scrollFactor.set();
		rain.cameras = [camHUD];
		rain.alpha = 0;
		insert(0, rain); // detras de las flechas
		zones = healZones(SongExtras.zones('baumkuchen-end-credits', 'noHeal'), 420);
	}

	override function update(elapsed:Float)
	{
		if (zones == null) return;
		zones.update(elapsed);
		rain.alpha += ((zones.inside && !ClientPrefs.data.lowQuality ? 0.75 : 0) - rain.alpha) * Math.min(1, elapsed * 3);
		if (paused) return;
		var hide:Bool = play.distractionsHidden() || !playing();
		wait -= elapsed;
		if (!hide && wait <= 0 && SongExtra.within(Conductor.songPosition, ROLLS))
		{
			wait = EVERY;
			addLine();
		}
		var i:Int = lines.length;
		while (i-- > 0)
		{
			var line:FlxText = lines[i];
			line.y -= SPEED * elapsed;
			line.alpha = hide ? line.alpha - elapsed * 6 : 1;
			if (line.y > -line.height && line.alpha > 0) continue;
			lines.splice(i, 1);
			remove(line, true);
			line.destroy();
		}
	}

	function addLine()
	{
		var credit:Array<String> = CREDITS[next++ % CREDITS.length];
		var line:FlxText = new FlxText(lane - 300, FlxG.height + 4, 600, credit[0] + '\n' + credit[1], 34);
		line.setFormat(Paths.font('vcr.ttf'), 34, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		line.borderSize = 4;
		line.addFormat(new flixel.text.FlxTextFormat(0xFF7FE8FF), 0, credit[0].length);
		line.scrollFactor.set();
		line.cameras = [camOther];
		line.antialiasing = ClientPrefs.data.antialiasing;
		add(line);
		lines.push(line);
	}
}

/** It's Complicated (Sayori Mix) (W11): nubes de lluvia que cruzan por delante de las notas que llegan (con la verde, no). */
class ComplicatedExtra extends SongExtra
{
	var covers:Covers;
	var times:Array<Float>;
	var next:Int = 0;

	override function createPost()
	{
		covers = new Covers(play);
		times = SongExtras.times('its-complicated-(sayori-mix)', 'clouds');
		for (image in ['w11/cloud', 'w11/cloud2']) Paths.image(image);
	}

	override function update(elapsed:Float)
	{
		if (covers == null) return;
		covers.update(elapsed);
		while (next < times.length && Conductor.songPosition >= times[next])
		{
			if (Conductor.songPosition < times[next] + 800)
			{
				var side:Float = next % 2 == 0 ? 1 : -1;
				var y:Float = covers.laneY(330);
				covers.spawn(next % 3 == 2 ? 'w11/cloud2' : 'w11/cloud', covers.laneX() + side * 430, y, covers.laneX() - side * 430, y, 6.4,
					{sway: 16, scale: 0.86, fade: 0.8, flip: side < 0});
			}
			next++;
		}
	}
}

/** Notas malas y nada mas: Young Girl A (tachadas), Override y su Sekai (con error), Rabbit Hole (corazones, en WLExtras)... */
class TrapExtra extends SongExtra
{
	var type:String;
	var image:String;
	var sound:String;
	var damage:Null<Float>;

	/** `damage`: lo que quita tocar una (la barra entera es 2); sin el, lo de TrapNotes. */
	public function new(type:String, image:String, sound:String, ?damage:Float)
	{
		this.damage = damage;
		this.type = type;
		this.image = image;
		this.sound = sound;
		super();
	}

	override function createPost()
	{
		Paths.sound(sound);
		var notes = SongExtras.notes(songName, 'traps');
		if (damage == null) TrapNotes.add(play, type, image, notes);
		else TrapNotes.add(play, type, image, notes, damage);
	}

	override function noteMiss(note:Note)
		if (note.noteType == type) FlxG.sound.play(Paths.sound(sound), 0.6);
}
