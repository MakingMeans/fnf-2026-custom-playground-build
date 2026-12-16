package states.stages.objects;

/**
 * La pantalla de inicio "slide" de Vs Sonic.exe (scripts/StartScreen.lua): fondo negro, el circulo entra por la derecha
 * y el titulo por la izquierda (1 s, quintOut), se quedan 0,5 s y se funden en 1 s. Va en camOther, encima de todo.
 * MajinStage tiene la suya (igual); la usan YouCantRunStage y FightOrFlightStage.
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

	/** Precarga las dos imagenes (para que no se trabe al empezar). */
	public static function precache(path:String)
	{
		Paths.image('$path/circle');
		Paths.image('$path/text');
	}
}
