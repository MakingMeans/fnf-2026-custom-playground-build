package objects.events;

import backend.OverworldData;
import flixel.FlxBasic;
import flixel.group.FlxGroup.FlxTypedGroup;
import states.OverworldState;

/** Un trozo de un evento: dura `seconds` (o hasta que `until` diga que si) y llama a `each` con su reloj en cada fotograma. */
typedef MapEventStep =
{
	var seconds:Float;
	var each:Float->Void;
	var start:Void->Void;
	var until:Void->Bool;
}

/** Vuelve a dibujar algo que ya esta en el mapa (BF, por encima de lo oscuro). */
class Again extends FlxBasic
{
	var target:FlxSprite;

	public function new(target:FlxSprite)
	{
		super();
		this.target = target;
	}

	override function draw()
	{
		if (target.exists && target.visible) target.draw();
	}
}

/**
 * Un evento corto del mapa (backend/MapEvents dice cuando salta; docs/specs/map-events.md). OverworldState para a BF a mitad de camino, llama a
 * `begin` y lo mueve con `step`; al acabar, a `resume` y BF sigue. El guion es una lista de trozos seguidos (`during`, `line`, `then`), con los
 * tiempos de los videos que aprobo el usuario. `remains` pone lo que deja, al acabar y cada vez que se vuelve a ese mundo, e `idle` lo mueve.
 */
@:access(states.OverworldState)
class MapEvent
{
	public var id:String;
	/** Pixeles del camino que lleva BF cuando salta. */
	public var at(default, null):Float = 0;
	public var over(default, null):Bool = false;
	public var shakeX(default, null):Int = 0;
	public var shakeY(default, null):Int = 0;
	/** Donde mira la camara mientras pasa; null, a BF. */
	public var focus(default, null):Array<Float> = null;
	/** Lo deprisa que sigue BF despues. */
	public var hurry(default, null):Float = 1;

	var map:OverworldState;
	/** Donde empieza su mundo, si no es el de BF (los de la misma region se ven unos desde otros). */
	var ox:Float = 0;
	var oy:Float = 0;
	/** Los pasos de BF, desde el nodo del que sale. */
	var way:Array<Array<Float>> = [];
	var length:Float = 0;
	/** Donde se para. */
	var hx:Float = 0;
	var hy:Float = 0;

	var steps:Array<MapEventStep> = [];
	var clock:Float = -1;
	/** Segundos desde que salto. */
	var time:Float = 0;
	var laters:Array<{at:Float, run:Void->Void}> = [];

	public function new() {}

	/** `world`: el suyo, visto desde el de BF. */
	public function place(map:OverworldState, x:Float = 0, y:Float = 0)
	{
		this.map = map;
		ox = x;
		oy = y;
	}

	/** El paseo en el que salta: `line`, sus puntos (con el de salida). */
	public function walk(line:Array<Array<Float>>)
	{
		way = line;
		length = 0;
		for (i in 1...way.length) length += distance(way[i - 1], way[i]);
		at = stopAt();
		var stop:Array<Float> = pointAt(at);
		hx = stop[0];
		hy = stop[1];
	}

	/** En que pixel del camino se para BF. */
	function stopAt():Float return length * 0.5;

	public static inline function distance(a:Array<Float>, b:Array<Float>):Float
		return Math.sqrt((b[0] - a[0]) * (b[0] - a[0]) + (b[1] - a[1]) * (b[1] - a[1]));

	function pointAt(far:Float):Array<Float>
	{
		for (i in 1...way.length)
		{
			var size:Float = distance(way[i - 1], way[i]);
			if (far > size && i < way.length - 1)
			{
				far -= size;
				continue;
			}
			var k:Float = size > 0 ? Math.max(0, Math.min(1, far / size)) : 1;
			return [way[i - 1][0] + (way[i][0] - way[i - 1][0]) * k, way[i - 1][1] + (way[i][1] - way[i - 1][1]) * k];
		}
		return way[0];
	}

	// ------------------------------------------------------------- lo que cambia cada evento
	/** BF viene andando hacia el sitio (`walked`, lo que lleva). */
	public function approach(walked:Float) {}

	/** El guion. */
	public function begin() {}

	/** En cada fotograma mientras pasa, haya el trozo que haya. */
	function always(elapsed:Float) {}

	/** Lo que se queda en su mundo. */
	public function remains() {}

	/** En cada fotograma, lo que se ha quedado. */
	public function idle(elapsed:Float) {}

	/** BF echa a andar otra vez. */
	public function resume()
	{
		map.walking = map.walkQueue.length > 0;
	}

	/** El mapa se cierra a medias. */
	public function abort() {}

	// ------------------------------------------------------------- el guion
	public function step(elapsed:Float)
	{
		time += elapsed;
		if (clock >= 0) clock += elapsed;
		var due = laters.filter(later -> later.at <= time);
		if (due.length > 0)
		{
			laters = laters.filter(later -> later.at > time);
			for (later in due) later.run();
		}
		always(elapsed);
		while (steps.length > 0)
		{
			var now:MapEventStep = steps[0];
			if (clock < 0)
			{
				clock = 0;
				if (now.start != null) now.start();
			}
			var done:Bool = now.until != null ? now.until() : clock >= now.seconds;
			if (now.each != null) now.each(now.until == null ? Math.min(clock, now.seconds) : clock);
			if (!done) return;
			steps.shift();
			clock = -1;
		}
		over = true;
	}

	function during(seconds:Float, ?each:Float->Void, ?start:Void->Void)
		steps.push({seconds: seconds, each: each, start: start, until: null});

	function then(run:Void->Void)
		during(0, null, run);

	/** Un cuadro de texto: se pasa con aceptar, como cualquier dialogo. */
	function line(speech:EventSpeech, text:String, ?each:Float->Void)
	{
		steps.push({
			seconds: 0,
			each: each,
			start: () -> speech.say(text),
			until: () -> passed(speech.finished, speech.finish, () -> speech.visible = false)
		});
	}

	/** Lo mismo con el cuadro de Raymond o el de MariSAD. */
	function tell(talk:RaymondDialogue, text:String, tone:String = '', ?each:Float->Void)
	{
		steps.push({
			seconds: 0,
			each: each,
			start: () -> talk.say(text, tone),
			until: () -> passed(talk.finished, talk.finish, () -> talk.visible = false)
		});
	}

	/** El cuadro de Raymond en el mapa: ni dibujo ni nombre, solo el color de su letra y su voz (como en «La luz de casa»). */
	function raymond():RaymondDialogue
	{
		var talk:RaymondDialogue = dialogue();
		talk.hideName();
		talk.visible = false;
		return talk;
	}

	function marisad():RaymondDialogue
	{
		var talk:RaymondDialogue = dialogue();
		talk.setName(objects.platform.PlatformRace.NAME, objects.platform.PlatformRace.COLOR);
		talk.samples = objects.platform.PlatformRace.VOICE;
		talk.visible = false;
		return talk;
	}

	function dialogue():RaymondDialogue
	{
		var talk:RaymondDialogue = new RaymondDialogue(160, 500, 960, 196);
		talk.cameras = [map.camHUD];
		map.eventsHud.add(talk);
		return talk;
	}

	var waited:Float = 0;

	/** Con la frase a medias, aceptar la acaba; entera, pasa a la siguiente. En las pruebas (`-event`) pasa sola. */
	function passed(finished:Bool, finish:Void->Void, next:Void->Void):Bool
	{
		var pressed:Bool = clock > 0.15 && (Controls.instance.justPressed('ow_accept') || Controls.instance.ACCEPT);
		if (!finished)
		{
			waited = 0;
			if (pressed) finish();
			return false;
		}
		waited += FlxG.elapsed;
		if (!pressed && !(Main.isTestRun() && waited > 1.1)) return false;
		waited = 0;
		next();
		return true;
	}

	function later(seconds:Float, run:Void->Void)
		laters.push({at: time + seconds, run: run});

	// ------------------------------------------------------------- piezas
	static inline function ease(k:Float):Float
	{
		var t:Float = Math.max(0, Math.min(1, k));
		return t * t * (3 - 2 * t);
	}

	function sound(name:String, volume:Float = 1, pitch:Float = 1):FlxSound
	{
		var made:FlxSound = FlxG.sound.play(Paths.sound(name), volume);
		if (made != null) made.pitch = pitch;
		return made;
	}

	/** BF, quieto o moviendo los pies, con esa animacion. */
	function pose(name:String, moving:Bool = false)
	{
		var player:FlxSprite = map.player;
		if (player.animation.getByName(name) == null) return;
		if (player.animation.curAnim == null || player.animation.curAnim.name != name) player.animation.play(name);
		if (moving) player.animation.resume();
		else
		{
			player.animation.curAnim.curFrame = 0;
			player.animation.pause();
		}
	}

	/** Una pieza pegada al mapa, a su tamano. */
	function piece(image:String, ?frame:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		if (frame != null)
		{
			spr.frames = Paths.getSparrowAtlas(image, null, false);
			spr.animation.frameName = frame;
		}
		else spr.loadGraphic(Paths.image(image, null, false));
		spr.antialiasing = false;
		spr.updateHitbox();
		return spr;
	}

	function blank(width:Int, height:Int):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(width, height, FlxColor.TRANSPARENT, true);
		spr.antialiasing = false;
		return spr;
	}

	static function paint(spr:FlxSprite, x:Int, y:Int, width:Int, height:Int, color:FlxColor)
	{
		spr.pixels.fillRect(new openfl.geom.Rectangle(x, y, width, height), color);
		spr.dirty = true;
	}

	/** Un color liso que tapa toda la vista del mapa, haga el acercamiento que haga la camara. */
	function cover(color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(OverworldState.VIEW_W, OverworldState.VIEW_H, color);
		spr.scrollFactor.set();
		spr.alpha = 0;
		return spr;
	}

	/** Pone un dibujo entre los que se ordenan por altura (`key`, su base); si el mundo no es el de BF, debajo de ellos. */
	function sorted(spr:FlxSprite, key:Float)
	{
		if (ox != 0 || oy != 0)
		{
			map.eventsLow.add(spr);
			return;
		}
		map.sortedDecor.push(spr);
		map.decorKeys.set(spr, key);
	}

	/** Un punto del mapa, en pixeles de la pantalla. */
	function toScreen(x:Float, y:Float):Array<Float>
		return [map.camGame.x + (x - map.camGame.viewLeft) * map.camGame.zoom, map.camGame.y + (y - map.camGame.viewTop) * map.camGame.zoom];

	/** Lo que hay en data/overworld_events.json (tools/build_map_events.py). */
	static function data():Dynamic
	{
		var path:String = Paths.getPath('data/overworld_events.json', TEXT);
		return haxe.Json.parse(sys.io.File.getContent(path));
	}
}
