package states.stages.objects;

import flixel.group.FlxSpriteGroup;

/**
 * Tramos de una cancion en los que no se cura (W7, 23/12/2026: los estribillos de Rolling Girl y el final de Silly Billy). Las notas de esos
 * tramos no dan vida y, mientras duran, `play.noHealing` esta puesto: la carta naranja deja los fallos en la mitad y su bloque hace que curen.
 * Al empezar (un poco antes) y al acabar sale un aviso a la izquierda y, mientras dura, un corazon tachado junto a la barra de vida.
 * Dibujo y sonidos propios (tools/build_w6_w7_art.py).
 */
@:access(states.PlayState)
class NoHealZones
{
	/** Cuanto antes sale el aviso (ms) y lo que se queda (s). */
	static inline final AHEAD:Float = 900;
	static inline final STAY:Float = 2.4;

	/** En este momento no se cura. */
	public var inside(default, null):Bool = false;

	var play:PlayState;
	/** [desde, hasta] en ms de cancion. */
	var zones:Array<Array<Float>>;
	var banner:FlxSpriteGroup;
	var icon:FlxSprite;
	var title:FlxText;
	var body:FlxText;
	var heart:FlxSprite;
	var homeX:Float;
	var time:Float = -1;
	var warned:Int = -1;

	/** `x`, `y`: donde va el aviso (su borde izquierdo). `heartX`, `heartY`: el centro del corazon tachado. */
	public function new(play:PlayState, zones:Array<Array<Float>>, x:Float, y:Float, heartX:Float, heartY:Float)
	{
		this.play = play;
		this.zones = zones;
		homeX = x;
		for (note in play.unspawnNotes)
			if (note.mustPress && zoneAt(note.strumTime) >= 0) note.hitHealth = 0;
		for (sound in ['mech/no_heal', 'mech/heal_again']) Paths.sound(sound);
		Paths.image('w7/heal');

		banner = new FlxSpriteGroup(x, y);
		icon = new FlxSprite(0, 0).loadGraphic(Paths.image('w7/no-heal'));
		icon.antialiasing = ClientPrefs.data.antialiasing;
		banner.add(icon);
		title = line(100, 20, 26, FlxColor.WHITE);
		body = line(100, 52, 18, 0xFFFFD646);
		banner.add(title);
		banner.add(body);
		banner.scrollFactor.set();
		banner.cameras = [play.camOther];
		banner.visible = false;
		play.add(banner);

		heart = new FlxSprite().loadGraphic(Paths.image('w7/no-heal'));
		heart.antialiasing = ClientPrefs.data.antialiasing;
		heart.scale.set(0.6, 0.6);
		heart.updateHitbox();
		heart.setPosition(heartX - heart.width / 2, heartY - heart.height / 2);
		heart.scrollFactor.set();
		heart.cameras = [play.camHUD];
		heart.alpha = 0;
		heart.visible = !Curses.hudHidden();
		play.add(heart);
	}

	function line(x:Float, y:Float, size:Int, color:FlxColor):FlxText
	{
		var text:FlxText = new FlxText(x, y, 0, '', size);
		text.setFormat(Paths.font('vcr.ttf'), size, color, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		text.borderSize = 3;
		return text;
	}

	/** El tramo en el que cae ese ms, o -1. */
	function zoneAt(ms:Float):Int
	{
		for (i => zone in zones)
			if (ms >= zone[0] && ms < zone[1]) return i;
		return -1;
	}

	function show(top:String, under:String, sound:String)
	{
		title.text = top;
		body.text = under;
		icon.loadGraphic(Paths.image(sound == 'mech/heal_again' ? 'w7/heal' : 'w7/no-heal')); // el corazon, entero o tachado
		time = 0;
		FlxG.sound.play(Paths.sound(sound), 0.8);
	}

	public function update(elapsed:Float)
	{
		if (play.startingSong || play.isDead) return;
		var pos:Float = Conductor.songPosition;
		for (i => zone in zones)
			if (warned < i && pos >= zone[0] - AHEAD)
			{
				warned = i;
				if (pos < zone[1]) show('NO HEALING!', 'Misses stay for good', 'mech/no_heal');
			}
		var now:Bool = zoneAt(pos) >= 0;
		if (now != inside)
		{
			inside = now;
			play.noHealing = now;
			if (!now && !play.endingSong) show('YOU CAN HEAL AGAIN', 'Hit your notes!', 'mech/heal_again');
		}
		if (play.endingSong) time = -1;

		heart.alpha += ((inside ? 0.85 + 0.15 * Math.sin(pos / 130) : 0) - heart.alpha) * Math.min(1, elapsed * 10);
		banner.visible = time >= 0;
		if (time < 0) return;
		time += elapsed;
		var slide:Float = time < 0.35 ? FlxEase.backOut(time / 0.35) : (time > STAY ? 1 - FlxEase.quadIn(Math.min(1, (time - STAY) / 0.3)) : 1);
		banner.x = FlxMath.lerp(-560, homeX, slide);
		if (time > STAY + 0.3) time = -1;
	}
}
