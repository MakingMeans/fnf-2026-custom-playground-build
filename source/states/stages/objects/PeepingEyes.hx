package states.stages.objects;

/**
 * Los ojos que se asoman: hay que esconderse con ESPACIO antes de que acaben de abrirse. Es la mecanica de Monitoring (`MonitoringExtra`), con los ojos que ponga cada
 * escenario; la estreno Barnacles (30/12/2026): varios y del color de los tentaculos de su biblioteca. Si te ven, media barra y un golpe para la mision 'dodge'.
 */
@:access(states.PlayState)
class PeepingEyes
{
	/** Lo que mide cada fotograma de la hoja (de cerrado a abierto, y el ultimo, el de «te ha visto»). */
	static inline final WIDTH:Int = 300;
	static inline final HEIGHT:Int = 190;

	var play:PlayState;
	var cues:SpaceCues;
	var eyes:Array<FlxSprite> = [];
	var homes:Array<Float> = [];
	var sizes:Array<Float> = [];
	var dark:FlxSprite;
	var red:FlxSprite;
	/** Lo que llevan abiertos (s); -1, cerrados. `after`: lo que queda de la mirada de pillado o de cerrarse. */
	var open:Float = -1;
	var after:Float = 0;
	var caught:Bool = false;

	/** `places`: [x y y del centro, tamano, giro] de cada ojo. `helpY`: donde se dice la tecla las dos primeras veces. */
	public function new(play:PlayState, times:Array<Float>, image:String, places:Array<Array<Float>>, helpY:Float)
	{
		this.play = play;
		dark = cover(FlxColor.BLACK);
		red = cover(0xFFFF1030);
		for (place in places)
		{
			var eye:FlxSprite = new FlxSprite().loadGraphic(Paths.image(image), true, WIDTH, HEIGHT);
			for (f in 0...6) eye.animation.add('$f', [f], 0, false);
			eye.antialiasing = ClientPrefs.data.antialiasing;
			eye.scrollFactor.set();
			eye.cameras = [play.camOther];
			eye.setPosition(place[0] - WIDTH / 2, place[1] - HEIGHT / 2);
			eye.angle = place[3];
			eye.flipX = place[0] > FlxG.width / 2;
			eye.visible = false;
			play.add(eye);
			eyes.push(eye);
			homes.push(eye.x);
			sizes.push(place[2]);
		}
		for (sound in ['mech/peep_open', 'mech/peep_hide', 'mech/peep_caught']) Paths.sound(sound);
		cues = new SpaceCues(play, times, 2, helpY);
		cues.window = 1.35;
		cues.damage = 1; // la mitad de la barra
		cues.onShow = function(_)
		{
			open = 0;
			after = 0;
			caught = false;
			FlxG.sound.play(Paths.sound('mech/peep_open'), 0.8);
		};
		cues.onSafe = function(_)
		{
			after = 0.45;
			dark.alpha = 0.6;
			FlxG.sound.play(Paths.sound('mech/peep_hide'), 0.9);
		};
		cues.onFail = function(_)
		{
			after = 0.75;
			caught = true;
			red.alpha = ClientPrefs.data.flashing ? 0.45 : 0.2;
			FlxG.sound.play(Paths.sound('mech/peep_caught'), 0.9);
		};
	}

	function cover(color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		spr.color = color;
		spr.scale.set(FlxG.width, FlxG.height);
		spr.updateHitbox();
		spr.scrollFactor.set();
		spr.cameras = [play.camOther];
		spr.alpha = 0;
		play.add(spr);
		return spr;
	}

	public function update(elapsed:Float)
	{
		if (play.paused) return;
		cues.update(elapsed);
		dark.alpha = Math.max(0, dark.alpha - elapsed * 1.5);
		red.alpha = Math.max(0, red.alpha - elapsed * 0.7);
		if (open >= 0) open += elapsed;
		if (after > 0 && (after -= elapsed) <= 0 || play.isDead || play.endingSong) open = -1;
		for (i => eye in eyes)
		{
			var mine:Float = open - i * 0.05; // no se abren todos a la vez
			eye.visible = open >= 0 && mine >= 0;
			if (!eye.visible) continue;
			var frame:Int = 0;
			if (cues.current >= 0) frame = Std.int(Math.min(4, mine * 9));
			else if (caught) frame = 5;
			else frame = Std.int(Math.max(0, after * 9)); // se cierran
			eye.animation.play('$frame');
			var shut:Float = caught && cues.current < 0 ? FlxMath.bound(after / 0.18, 0, 1) : 1; // tambien se cierran si te han visto
			eye.scale.set(sizes[i], sizes[i] * FlxEase.backOut(Math.min(1, mine * 6)) * shut);
			eye.x = homes[i] + (caught && cues.current < 0 ? FlxG.random.float(-5, 5) : 0);
		}
	}
}
