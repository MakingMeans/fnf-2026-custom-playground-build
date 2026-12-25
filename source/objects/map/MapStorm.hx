package objects.map;

import flixel.FlxBasic;
import openfl.display.BlendMode;

/**
 * La tormenta de un mundo del mapa (W14, pedida por el usuario el 25/12/2026): cada 9 a 16 segundos cae un rayo por el cielo, detras del terreno y
 * del castillo, el mapa se ilumina dos veces y el trueno llega un poco despues. Una de cada tres veces es lejano: solo un resplandor y el retumbo.
 * Con «Flashing Lights» apagado no hay destellos, solo un resplandor suave. No cae ninguno mientras `quiet` diga que si (una pantalla encima, un
 * evento...). El trueno suena fuerte y la musica no se toca (el usuario, 25/12/2026). Los sonidos, en tools/build_storm.py.
 *
 * `bolt` va entre el fondo y el terreno; esto, encima de todo lo del mapa.
 */
class MapStorm extends FlxBasic
{
	/** Donde cabe un rayo en el cielo de cada mundo: x y lo que baja, en pixeles del mapa. */
	static final SKIES:Map<String, Array<Array<Int>>> = [
		'world14' => [[60, 20], [88, 26], [112, 36], [136, 36], [158, 36], [204, 50]]
	];
	static final FIRST:Array<Float> = [3, 6];
	static final GAP:Array<Float> = [9, 16];
	static inline final FAR_ODDS:Float = 33;
	static final CORE:FlxColor = 0xFFF8F8FF;
	static final EDGE:FlxColor = 0xFF98B0F8;
	static final LIGHT:FlxColor = 0xFF8098E8;
	/** El dibujo del rayo: ancho y alto, con la caida a la mitad. */
	static inline final WIDTH:Int = 44;
	static inline final HEIGHT:Int = 56;

	public var bolt(default, null):FlxSprite;
	var glow:FlxSprite;
	var sky:Array<Array<Int>>;
	var quiet:Void->Bool;
	var next:Float;
	/** El rayo que esta cayendo: su reloj, si es lejano y lo que tarda el trueno (-1: ya ha sonado). */
	var time:Float = -1;
	var far:Bool = false;
	var thunder:Float = -1;
	var last:Int = -1;
	/** -storm <s> (solo en pruebas): un rayo parado en ese segundo suyo. */
	var frozen:Float = -1;

	public static function over(world:String):Bool
		return SKIES.exists(plain(world));

	static function plain(world:String):String
		return world.startsWith('zz_') ? world.substr(3) : world;

	public function new(world:String, quiet:Void->Bool)
	{
		super();
		sky = SKIES.get(plain(world));
		this.quiet = quiet;
		next = FlxG.random.float(FIRST[0], FIRST[1]);
		bolt = new FlxSprite().makeGraphic(WIDTH, HEIGHT, FlxColor.TRANSPARENT, true);
		bolt.antialiasing = false;
		bolt.visible = false;
		glow = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		glow.scrollFactor.set();
		glow.blend = BlendMode.ADD;
		glow.color = LIGHT;
		for (sound in ['near1', 'near2', 'near3', 'far']) Paths.sound('overworld/thunder_$sound');

		#if debug
		var at:Int = Sys.args().indexOf('-storm');
		if (at > -1 && Main.isTestRun())
		{
			frozen = Std.parseFloat(Sys.args()[at + 1]);
			strike(false);
		}
		#end
	}

	function strike(distant:Bool)
	{
		time = 0;
		far = distant;
		thunder = far ? FlxG.random.float(0.9, 1.6) : FlxG.random.float(0.25, 0.6);
		if (!far) drawBolt();
		#if debug trace('Storm: ' + (far ? 'lejano' : 'rayo en ${sky[last][0]}')); #end
	}

	/** Uno nuevo cada vez: baja a trompicones, con una o dos ramas. */
	function drawBolt()
	{
		last = FlxG.random.int(0, sky.length - 1, last < 0 ? null : [last]);
		var spot:Array<Int> = sky[last];
		bolt.pixels.fillRect(bolt.pixels.rect, FlxColor.TRANSPARENT);
		var trunk:Array<Array<Int>> = crawl(Std.int(WIDTH / 2), 0, spot[1], 0);
		for (i in 0...FlxG.random.int(1, 2))
		{
			var from:Array<Int> = trunk[FlxG.random.int(Std.int(trunk.length * 0.25), Std.int(trunk.length * 0.7))];
			crawl(from[0], from[1], Std.int(Math.min(spot[1], from[1] + FlxG.random.int(6, 14))), FlxG.random.bool() ? 1 : -1);
		}
		bolt.dirty = true;
		bolt.setPosition(spot[0] - Std.int(WIDTH / 2), 0);
		bolt.flipX = false;
	}

	/** Pinta un trozo desde (x, y) hasta `bottom`; `lean`: hacia donde se va una rama. Devuelve por donde ha pasado. */
	function crawl(x:Int, y:Int, bottom:Int, lean:Int):Array<Array<Int>>
	{
		var path:Array<Array<Int>> = [];
		var side:Int = lean != 0 ? lean : FlxG.random.bool() ? 1 : -1;
		while (y < bottom)
		{
			// un tramo casi recto y un quiebro hacia el otro lado
			for (i in 0...FlxG.random.int(3, 6))
			{
				if (y >= bottom) break;
				if (FlxG.random.bool(lean != 0 ? 80 : 60)) x += side;
				x = Std.int(FlxMath.bound(x, 2, WIDTH - 3));
				dot(x, y, CORE);
				if (lean == 0) dot(x + 1, y, CORE);
				dot(x - 1, y, EDGE);
				dot(x + (lean == 0 ? 2 : 1), y, EDGE);
				path.push([x, y]);
				y++;
			}
			side = lean != 0 && FlxG.random.bool(70) ? lean : -side;
			for (i in 0...2) // el escalon
			{
				x = Std.int(FlxMath.bound(x + side, 2, WIDTH - 3));
				dot(x, y - 1, CORE);
			}
		}
		return path;
	}

	/** Un pixel; el borde no pisa el centro. */
	function dot(x:Int, y:Int, color:FlxColor)
	{
		if (color == EDGE && bolt.pixels.getPixel32(x, y) == CORE) return;
		bolt.pixels.setPixel32(x, y, color);
	}

	/** Lo que alumbra a los `t` segundos (0 a 1). Son dos destellos en 0,2 s y se apaga. */
	function light(t:Float):Float
	{
		if (!ClientPrefs.data.flashing) return 0.3 * Math.min(1, t / 0.25) * Math.exp(-Math.max(0, t - 0.25) * 4);
		if (far) return 0.4 * Math.min(1, t / 0.1) * Math.exp(-Math.max(0, t - 0.1) * 5);
		return t < 0.07 ? 0.9 : t < 0.13 ? 0.2 : 0.75 * Math.exp(-Math.max(0, t - 0.2) * 6);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (time < 0)
		{
			if (quiet()) return;
			next -= elapsed;
			if (next <= 0) strike(FlxG.random.bool(FAR_ODDS));
			return;
		}

		time = frozen >= 0 ? frozen : time + elapsed;
		bolt.visible = !far && (time < 0.07 || time >= 0.13) && time < 0.4;
		bolt.alpha = time < 0.24 ? 1 : 1 - (time - 0.24) / 0.16;
		if (thunder >= 0 && time >= thunder)
		{
			thunder = -1;
			FlxG.sound.play(Paths.sound('overworld/thunder_' + (far ? 'far' : 'near' + FlxG.random.int(1, 3))));
		}
		if (time < 1.8 || frozen >= 0) return;
		time = -1;
		next = FlxG.random.float(GAP[0], GAP[1]);
	}

	override function draw()
	{
		if (time < 0) return;
		glow.alpha = light(time);
		if (glow.alpha < 0.01) return;
		glow.setGraphicSize(FlxG.width, FlxG.height);
		glow.updateHitbox();
		glow.draw();
	}

	override function destroy()
	{
		glow.destroy();
		super.destroy();
	}
}
