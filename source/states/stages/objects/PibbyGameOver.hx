package states.stages.objects;

import flixel.math.FlxRect;
import substates.GameOverCustom;

/**
 * Los game over de Pibby: Apocalypse como en su juego (28/12/2026, medidos sobre un video suyo; la carpeta del mod que se porto es de otra version y
 * no lo dice): la camara va siempre a 0,7, recta y quieta, con el dibujo en el mismo sitio de la pantalla se muera donde se muera.
 *
 * El de Suffering Siblings y su V3: la hoja verde de los creditos, entera desde el primer fotograma, y Pibby que se da la vuelta y se queda llorando
 * delante. Al reintentar se rompen las dos.
 */
class PibbyGameOver extends GameOverCustom
{
	public static inline final ZOOM:Float = 0.7;

	var sheet:FlxSprite;
	var pibby:FlxSprite;

	public function new()
	{
		super();
		autoLoop = false;
	}

	override function create()
	{
		sub.boyfriend.visible = false;
		stillCamera(1);
		sheet = sprite('characters/pibby/pibby-deathscreen', 2.5, -60, 0, 'deathscreen first', 'deathscreen confirm', 'deathscreen deathloop');
		pibby = sprite('characters/pibby/pibby-death', 2, 897, 395, 'death', 'confirm');
	}

	public static function stillCamera(zoom:Float)
	{
		FlxG.camera.target = null;
		FlxG.camera.scroll.set();
		FlxG.camera.angle = 0;
		FlxG.camera.zoom = zoom;
	}

	function sprite(image:String, scale:Float, x:Float, y:Float, first:String, confirm:String, ?loop:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas(image);
		spr.animation.addByPrefix('first', first, 24, false);
		if (loop != null) spr.animation.addByPrefix('loop', loop, 24, true);
		spr.animation.addByPrefix('confirm', confirm, 24, false);
		spr.animation.play('first');
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.origin.set();
		spr.offset.set();
		spr.scale.set(scale * ZOOM, scale * ZOOM);
		sub.add(spr);
		return spr;
	}

	override function update(elapsed:Float)
	{
		// acabados los creditos, el «Retry?» que se estropea, en bucle, y la musica; Pibby se queda en su ultimo fotograma
		if (sub.isEnding || sheet.animation.name != 'first' || !sheet.animation.finished) return;
		sheet.animation.play('loop');
		sub.startDeathLoop();
	}

	override function confirm()
	{
		sheet.animation.play('confirm', true);
		sheet.offset.set(164 * sheet.scale.x, 75.2 * sheet.scale.y);
		pibby.animation.play('confirm', true);
		pibby.offset.set(0, 35 * pibby.scale.y);
	}
}

/** El de No Hero Remix: BF sin cabeza ("get f... lmao"), en el sitio en que sale en su juego. */
class PibbyHeadlessGameOver extends GameOverCustom
{
	/** Donde queda el centro del dibujo en la vista, sin contar el zoom. */
	static inline final X:Float = 887;
	static inline final Y:Float = 385;

	override function create()
	{
		PibbyGameOver.stillCamera(PibbyGameOver.ZOOM);
		var drawn:FlxRect = sub.boyfriend.getScreenBounds(null, FlxG.camera);
		FlxG.camera.scroll.set(drawn.x + drawn.width / 2 - X, drawn.y + drawn.height / 2 - Y);
		drawn.put();
	}
}
