package states.stages.objects;

import flixel.group.FlxSpriteGroup;

/**
 * Tramos de una cancion en los que la vida baja sola (30/12/2026, Powerscaling, en lugar de sus punetazos): la pareja de `NoHealZones`, con su mismo aviso a la
 * izquierda y su icono junto a la barra. Baja `RATE` por segundo hasta `FLOOR`: por si solo no mata. La carta y el bloque azules lo paran (`PlayState.drainHealth`).
 * Los textos, en data/game_lines.json («health_drain»). El dibujo, de tools/build_bikini_art.py.
 */
@:access(states.PlayState)
class DrainZones
{
	/** Un 1,5 % de la barra por segundo, y sin bajar del 10 % (la barra entera es 2). */
	static inline final RATE:Float = 0.03;
	static inline final FLOOR:Float = 0.2;
	/** Cuanto antes sale el aviso (ms) y lo que se queda (s). */
	static inline final AHEAD:Float = 900;
	static inline final STAY:Float = 2.4;

	var play:PlayState;
	/** [desde, hasta] en ms de cancion. */
	var zones:Array<Array<Float>>;
	var banner:FlxSpriteGroup;
	var title:FlxText;
	var body:FlxText;
	var heart:FlxSprite;
	var homeX:Float;
	var time:Float = -1;
	var warned:Int = -1;
	var inside:Bool = false;

	/** `x`, `y`: donde va el aviso (su borde izquierdo). `heartX`, `heartY`: el centro del corazon. */
	public function new(play:PlayState, zones:Array<Array<Float>>, x:Float, y:Float, heartX:Float, heartY:Float)
	{
		this.play = play;
		this.zones = zones;
		homeX = x;
		for (sound in ['mech/no_heal', 'mech/heal_again']) Paths.sound(sound);

		banner = new FlxSpriteGroup(x, y);
		banner.add(picture());
		title = line(20, 26, FlxColor.WHITE);
		body = line(52, 18, 0xFFFFD646);
		banner.scrollFactor.set();
		banner.cameras = [play.camOther];
		banner.visible = false;
		play.add(banner);

		heart = picture();
		heart.scale.set(0.6, 0.6);
		heart.updateHitbox();
		heart.setPosition(heartX - heart.width / 2, heartY - heart.height / 2);
		heart.scrollFactor.set();
		heart.cameras = [play.camHUD];
		heart.alpha = 0;
		heart.visible = !backend.Curses.hudHidden();
		play.add(heart);
	}

	function picture():FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('w8/drain'));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function line(y:Float, size:Int, color:FlxColor):FlxText
	{
		var text:FlxText = new FlxText(100, y, 0, '', size);
		text.setFormat(Paths.font('vcr.ttf'), size, color, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		text.borderSize = 3;
		banner.add(text);
		return text;
	}

	/** `at`: la primera de sus dos frases en data/game_lines.json. */
	function show(at:Int, sound:String)
	{
		title.text = backend.GameLines.at('health_drain', at);
		body.text = backend.GameLines.at('health_drain', at + 1);
		time = 0;
		if (sound != null) FlxG.sound.play(Paths.sound(sound), 0.8);
	}

	/** `quiet`: el otro aviso (`NoHealZones`) sale a la vez y ya suena el. */
	public function update(elapsed:Float, quiet:Bool = false)
	{
		if (play.startingSong || play.isDead || play.paused) return;
		var pos:Float = Conductor.songPosition;
		var now:Bool = false;
		for (i => zone in zones)
		{
			if (warned < i && pos >= zone[0] - AHEAD)
			{
				warned = i;
				if (pos < zone[1]) show(0, quiet ? null : 'mech/no_heal');
			}
			if (pos >= zone[0] && pos < zone[1]) now = true;
		}
		if (inside && !now && !play.endingSong) show(2, quiet ? null : 'mech/heal_again');
		inside = now && !play.endingSong;
		var less:Float = RATE * elapsed * play.playbackRate; // por segundo de cancion
		if (inside && play.health > FLOOR) play.drainHealth(play.blockOn('blue') ? less : Math.min(less, play.health - FLOOR));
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
