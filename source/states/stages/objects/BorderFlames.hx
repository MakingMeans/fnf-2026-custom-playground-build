package states.stages.objects;

/**
 * Las llamas de Gospel (W4; 23/12/2026): abajo y a los lados de la pantalla, mas altas cuanta menos vida. Solo es la imagen: no quitan nada.
 * Van entre el juego y las notas (en la camara del HUD, detras de todo). Con la carta o el bloque verde no salen.
 * Dibujo propio: images/w4/flames.png, 8 fotogramas que empalman por los lados y en bucle.
 */
@:access(states.PlayState)
class BorderFlames
{
	static inline final FPS:Int = 14;
	/** Lo que asoman (0 a 1 de su alto) con la vida llena y sin vida. */
	static inline final LOW:Float = 0.22;
	static inline final HIGH:Float = 1;

	var play:PlayState;
	var floor:FlxSprite;
	var sides:Array<FlxSprite>;
	var shown:Float = 0;

	public function new(play:PlayState)
	{
		this.play = play;
		floor = make(0);
		sides = [make(90), make(-90)];
	}

	function make(angle:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.loadGraphic(Paths.image('w4/flames'), true, 640, 150);
		spr.animation.add('burn', [for (i in 0...8) i], FPS, true);
		spr.animation.play('burn', true, false, angle == 0 ? 0 : (angle > 0 ? 3 : 5));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scale.set(2, 2);
		spr.updateHitbox();
		spr.angle = angle;
		spr.cameras = [play.camHUD];
		spr.scrollFactor.set();
		play.insert(0, spr);
		return spr;
	}

	public function update(elapsed:Float)
	{
		var target:Float = play.distractionsHidden() ? 0 : FlxMath.lerp(HIGH, LOW, FlxMath.bound(play.health / 2, 0, 1));
		shown += (target - shown) * Math.min(1, elapsed * 3);
		for (spr in [floor, sides[0], sides[1]]) spr.visible = shown > 0.01;
		var tall:Float = floor.height * shown;
		floor.setPosition(0, FlxG.height - tall + 2); // la ultima fila va vacia (tools/build_w4_w5_art.py)
		// giradas sobre su centro: 1280 de largo por 300 de alto, apoyadas en cada lado y menos altas que las de abajo
		var side:Float = tall * 0.6 - 2;
		for (i => spr in sides)
		{
			var x:Float = i == 0 ? side - spr.height / 2 : FlxG.width - side + spr.height / 2;
			spr.setPosition(x - spr.width / 2, FlxG.height / 2 - spr.height / 2);
		}
		for (spr in [floor, sides[0], sides[1]]) spr.alpha = 0.5 + 0.4 * shown;
	}
}
