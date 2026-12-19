package states.stages.objects;

/**
 * La pantalla de inicio "slide" de Vs Sonic.exe (scripts/StartScreen.lua): fondo negro, el circulo entra por la derecha
 * y el titulo por la izquierda (1 s, quintOut), se quedan 0,5 s y se funden en 1 s. Va en camOther, encima de todo.
 * MajinStage tiene la suya (igual); la usan YouCantRunStage y FightOrFlightStage. `bounce` es la de las canciones de Sunky.
 */
class SonicStartScreen
{
	/** @param path  carpeta con circle.png y text.png (1280x720) */
	public static function slide(play:PlayState, path:String)
	{
		var black:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		var circle:FlxSprite = new FlxSprite(FlxG.width, 0).loadGraphic(Paths.image('$path/circle'));
		var title:FlxSprite = new FlxSprite(-FlxG.width, 0).loadGraphic(Paths.image('$path/text'));
		var parts:Array<FlxSprite> = [black, circle, title];
		for (part in parts)
		{
			part.antialiasing = ClientPrefs.data.antialiasing;
			part.cameras = [play.camOther];
			play.add(part);
		}
		FlxTween.tween(title, {x: 0}, 1, {ease: FlxEase.quintOut});
		FlxTween.tween(circle, {x: 0}, 1, {ease: FlxEase.quintOut, onComplete: function(_)
		{
			new FlxTimer().start(0.5, function(_)
			{
				for (part in parts)
					FlxTween.tween(part, {alpha: 0}, 1, {onComplete: function(_)
					{
						play.remove(part, true);
						part.destroy();
					}});
			});
		}});
	}

	/**
	 * La pantalla "bounce" (StartScreen.lua, config SUNKY): fondo negro y el rotulo del nivel, que entra encogido y rebota hasta su
	 * tamano (0,3 s, bounceOut); a los 0,5 s sale hacia arriba (backIn) y el negro se funde en 1 s.
	 * @param image  rotulo de 1280x720 con transparencia
	 * @param width  ancho de la ventana de juego (el rotulo se centra en ella, saliendose por los lados)
	 */
	public static function bounce(play:PlayState, image:String, width:Float, height:Float)
	{
		var black:FlxSprite = new FlxSprite().makeGraphic(Std.int(width), Std.int(height), FlxColor.BLACK);
		var text:FlxSprite = new FlxSprite().loadGraphic(Paths.image(image));
		text.scale.set(0.6, 1.05); // scaleObject(..., false): la caja no cambia, crece desde el centro
		text.x = (width - text.width) / 2;
		for (part in [black, text])
		{
			part.antialiasing = ClientPrefs.data.antialiasing;
			part.cameras = [play.camOther];
			play.add(part);
		}
		FlxTween.tween(text.scale, {x: 1, y: 1}, 0.3, {ease: FlxEase.bounceOut, onComplete: function(_)
		{
			new FlxTimer().start(0.5, function(_)
			{
				FlxTween.tween(text, {y: -1000}, 0.3, {ease: FlxEase.backIn});
				FlxTween.tween(text.scale, {x: 0.5, y: 1.3}, 0.2, {ease: FlxEase.backIn});
				FlxTween.tween(black, {alpha: 0}, 1);
				new FlxTimer().start(1, function(_)
				{
					for (part in [black, text])
					{
						play.remove(part, true);
						part.destroy();
					}
				});
			});
		}});
	}

	/** Precarga las dos imagenes (para que no se trabe al empezar). */
	public static function precache(path:String)
	{
		Paths.image('$path/circle');
		Paths.image('$path/text');
	}
}
