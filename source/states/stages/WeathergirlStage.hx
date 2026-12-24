package states.stages;

import backend.Cards;

/**
 * Weathergirl (pack Vocaloid V10, W1; 23/12/2026, mecanica elegida por el usuario: docs/PLAN_W4_EN_ADELANTE.md, seccion 16; el mod no tiene
 * nada de esto). El escenario de las canciones de video con **lluvia** por delante de todo (tambien de las notas) y **viento** que empuja las
 * flechas a un lado, los dos mas fuertes en los estribillos (`CHORUS`, medidos en su musica) y flojos en la parte tranquila (`CALM`).
 *  - Carta verde o bloque verde (`distractionsHidden`): sin lluvia.
 *  - Carta morada o bloque morado: sin viento (las flechas en su sitio).
 *
 * 169 BPM, paso = 88,76 ms. Ojo: nada de campos con valor inicial (create() se llama desde el constructor de BaseStage).
 */
@:access(states.PlayState)
class WeathergirlStage extends VocaloidVideoStage
{
	/** [desde, hasta] en segundos. */
	static final CHORUS:Array<Array<Float>> = [[51.1, 69.6], [116.5, 134.9], [207.3, 245]];
	static final CALM:Array<Array<Float>> = [[183, 207.3], [245, 260]];
	static inline final DROPS:Int = 170;
	/** Cuanto empuja el viento (px) en el verso y en el estribillo. */
	static inline final WIND_VERSE:Float = 28;
	static inline final WIND_CHORUS:Float = 85;

	var drops:Array<FlxSprite>;
	var speeds:Array<Float>;
	var homeX:Array<Array<Float>>;
	/** El viento de ahora, en px (con signo: hacia donde empuja), y la fuerza de la lluvia (0 a 1). */
	var wind:Float;
	var heavy:Float;

	override function createPost()
	{
		super.createPost();
		wind = 0;
		heavy = 0;
		homeX = [for (line in [play.playerStrums.members, play.opponentStrums.members]) [for (s in line) s == null ? 0.0 : s.x]];
		drops = [];
		speeds = [];
		var count:Int = ClientPrefs.data.lowQuality ? Std.int(DROPS / 2) : DROPS;
		for (i in 0...count)
		{
			var drop:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
			var near:Bool = i % 5 == 0;
			drop.scale.set(near ? 3 : 2, near ? FlxG.random.float(38, 54) : FlxG.random.float(18, 32));
			drop.updateHitbox();
			drop.color = near ? 0xFFEAF4FF : 0xFFB8D4F0;
			drop.alpha = near ? 0.55 : 0.4;
			drop.scrollFactor.set();
			drop.cameras = [camHUD];
			drop.visible = false;
			drop.setPosition(FlxG.random.float(-200, FlxG.width + 200), FlxG.random.float(-FlxG.height, FlxG.height));
			play.add(drop); // encima de las flechas y las notas: la lluvia cae por delante
			drops.push(drop);
			speeds.push((near ? 1500 : 1000) * FlxG.random.float(0.85, 1.15));
		}
	}

	static function inside(ranges:Array<Array<Float>>, t:Float):Bool
	{
		for (r in ranges) if (t >= r[0] && t < r[1]) return true;
		return false;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (drops == null || play.paused) return;
		var t:Float = Conductor.songPosition / 1000;
		var chorus:Bool = inside(CHORUS, t);
		var calm:Bool = inside(CALM, t);
		var started:Bool = play.startedCountdown && t >= 0 && !play.endingSong;
		var target:Float = !started ? 0 : chorus ? 1 : calm ? 0.3 : 0.55;
		heavy += (target - heavy) * Math.min(1, elapsed * 1.5);

		// el viento cambia de lado cada ocho compases y va a rachas
		var side:Float = Std.int(Math.max(0, t) / 11.36) % 2 == 0 ? 1 : -1;
		var push:Float = !started || calm ? 0 : side * (chorus ? WIND_CHORUS : WIND_VERSE) * (0.75 + 0.25 * Math.sin(t * 2.3) * Math.sin(t * 0.9 + 1));
		wind += (push - wind) * Math.min(1, elapsed * 1.8);
		var still:Bool = Cards.on('purple') || play.blockOn('purple');
		if (still) wind = 0;
		// el bloque morado las lleva a su sitio (PlayState) y la carta morada no las mueve: no se tocan
		if (!still && play.startedCountdown)
			for (li => line in [play.playerStrums.members, play.opponentStrums.members])
				for (i => strum in line)
					if (strum != null && i < homeX[li].length) strum.x = homeX[li][i] + wind;

		var show:Bool = !play.distractionsHidden();
		var visible:Int = Std.int(drops.length * heavy);
		// la lluvia se inclina hacia donde sopla (con la morada no hay viento en las flechas, pero el dibujo de la lluvia sigue su racha)
		var slant:Float = (still ? push : wind) * 5.5;
		for (i => drop in drops)
		{
			drop.visible = show && i < visible;
			drop.x += slant * elapsed * (speeds[i] / 1000);
			drop.y += speeds[i] * elapsed;
			drop.angle = -Math.atan2(slant, 1000) * 180 / Math.PI;
			if (drop.y > FlxG.height) drop.setPosition(FlxG.random.float(-200, FlxG.width + 200), -drop.height - FlxG.random.float(0, 200));
			else if (drop.x > FlxG.width + 220) drop.x -= FlxG.width + 400;
			else if (drop.x < -220) drop.x += FlxG.width + 400;
		}
	}
}
