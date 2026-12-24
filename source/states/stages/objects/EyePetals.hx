package states.stages.objects;

import flixel.math.FlxRandom;

/**
 * Los petalos con ojos de Bake no Hana (W6, 23/12/2026): cruzan la pantalla de lado a lado por encima de las notas que llegan, van mas despacio
 * por el centro y ahi abren el ojo. Nunca tapan tus flechas ni la puntuacion. Siempre los mismos y a la misma hora (azar con semilla): uno cada
 * 2,3 s en las estrofas y cada 1,15 s en los estribillos. Con la carta o el bloque verde no salen (`PlayState.distractionsHidden`); los que
 * ya estaban se deshacen. Dibujo propio: images/w6/petal.png (tools/build_w6_w7_art.py), tres fotogramas: cerrado, a medias y abierto.
 */
@:access(states.PlayState)
class EyePetals
{
	static inline final POOL:Int = 7;
	/** Lo que tarda uno en cruzar, en segundos, y cuanto frena por el centro (0 nada, 1 se para). */
	static inline final CROSS:Float = 4.4;
	static inline final SLOW:Float = 0.55;

	var play:PlayState;
	var petals:Array<PetalPath> = [];
	var pool:Array<FlxSprite> = [];
	var shown:Float = 1;

	/** `parts`: [desde, hasta, cada cuanto], en segundos de cancion. */
	public function new(play:PlayState, parts:Array<Array<Float>>)
	{
		this.play = play;
		var random:FlxRandom = new FlxRandom(1212);
		var low:Bool = false;
		for (part in parts)
		{
			var time:Float = part[0];
			while (time < part[1])
			{
				low = !low; // uno por arriba y otro por abajo, para que no se amontonen
				petals.push({
					time: time,
					side: random.bool(50) ? 1 : -1,
					y: low ? random.float(440, 530) : random.float(290, 390),
					wave: random.float(0, 6.28),
					size: random.float(0.88, 1.12),
					angle: random.float(-35, 35)
				});
				time += part[2] * random.float(0.85, 1.15);
			}
		}
		for (i in 0...POOL)
		{
			var spr:FlxSprite = new FlxSprite();
			spr.loadGraphic(Paths.image('w6/petal'), true, 170, 230);
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.scrollFactor.set();
			spr.cameras = [play.camOther];
			spr.visible = false;
			play.add(spr);
			pool.push(spr);
		}
	}

	public function update(elapsed:Float)
	{
		var pos:Float = Conductor.songPosition / 1000;
		shown = FlxMath.bound(shown + (play.distractionsHidden() ? -elapsed : elapsed) * 4, 0, 1);
		var used:Int = 0;
		if (!play.startingSong && !play.isDead)
			for (petal in petals)
			{
				if (petal.time > pos) break;
				var u:Float = (pos - petal.time) / CROSS;
				if (u >= 1 || used >= pool.length || shown <= 0) continue;
				place(pool[used++], petal, u);
			}
		for (i in used...pool.length) pool[i].visible = false;
	}

	function place(spr:FlxSprite, petal:PetalPath, u:Float)
	{
		var way:Float = u + SLOW * Math.sin(u * Math.PI * 2) / (Math.PI * 2);
		var x:Float = FlxMath.lerp(-190, FlxG.width + 190, petal.side > 0 ? way : 1 - way);
		var y:Float = petal.y + Math.sin(u * 7 + petal.wave) * 34;
		if (ClientPrefs.data.downScroll) y = FlxG.height - y;
		// el ojo se abre al llegar al centro, parpadea una vez y se cierra al irse
		var blink:Float = Math.abs(u - 0.55);
		var eye:Int = u < 0.27 || u > 0.74 || blink < 0.012 ? 0 : (u < 0.3 || u > 0.71 || blink < 0.024 ? 1 : 2);
		spr.animation.frameIndex = eye;
		spr.visible = true;
		spr.alpha = shown;
		spr.scale.set(petal.size * (1 + (1 - shown) * 0.4), petal.size * (1 + (1 - shown) * 0.4));
		spr.angle = petal.angle + Math.sin(u * 5.5 + petal.wave) * 24 * petal.side;
		spr.setPosition(x - spr.frameWidth / 2, y - spr.frameHeight / 2);
	}
}

private typedef PetalPath =
{
	var time:Float;
	var side:Int;
	var y:Float;
	var wave:Float;
	var size:Float;
	var angle:Float;
}
