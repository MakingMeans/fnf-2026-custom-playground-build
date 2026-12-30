package objects.events;

import backend.OverworldMusic;
import states.OverworldState;

/**
 * W11, de Perfect Math a la siguiente: BF no anda solo. Unas huellas descalzas salen de la colina y le siguen; cuando se para, dan un paso
 * mas; se gira y no hay nadie; y siguen de largo, delante de el. La colina parpadea. Sin texto. El rastro se queda hasta salir del mundo.
 */
@:access(states.OverworldState)
class SnowSteps extends MapEvent
{
	static inline final STRIDE:Float = 7;
	static final MINE:FlxColor = 0xFF7C68AC;
	static final THEIRS:FlxColor = 0xFF302054;
	static final FOOT:Array<String> = ['X....', '..XXX', 'X.XXX', '..XX.', 'X....'];
	/** Por donde bajan de la colina al camino. */
	static final HILL:Array<Array<Float>> = [[160, 108], [158, 102], [152, 97], [147, 94], [143, 90]];
	/** El camino va recto por aqui: las huellas, encima de el y debajo de BF. */
	static inline final KEY:Float = 90;
	static inline final NODE_ROOM:Float = 9;

	/** El rastro sigue puesto al volver de una cancion. */
	public static var trail:Bool = false;

	var stamped:Int = 0;
	var followed:Int = 0;
	/** Todas las ajenas que van detras, y las que le adelantan. */
	var behind:Array<Array<Float>> = [];
	var ahead:Array<Array<Float>> = [];
	var passed_:Int = 0;
	var blink:FlxSprite;
	var walkingOn:Bool = false;
	var arrived:Float = -1;

	override function stopAt():Float return length * 0.56;

	override public function walk(line:Array<Array<Float>>)
	{
		super.walk(line);
		behind = HILL.copy();
		for (i in 0...Std.int(at / STRIDE) - 1) behind.push(beside(i * STRIDE, i, 2));
		ahead = [for (n => k in [-9.0, -1, 8, 16, 24, 32]) beside(at + k, n, 3)];
	}

	/** Un pie a cada lado del camino. */
	function beside(far:Float, i:Int, side:Float):Array<Float>
	{
		var point:Array<Float> = pointAt(far);
		return [point[0], point[1] + (i % 2 == 1 ? side : -side)];
	}

	/** Las de BF, hasta donde haya andado; no encima de los nodos. */
	function stamp(walked:Float, heard:Bool = true)
	{
		while (stamped < Std.int(walked / STRIDE))
		{
			var far:Float = stamped * STRIDE;
			if (far > NODE_ROOM && far < length - NODE_ROOM)
			{
				var spot:Array<Float> = beside(far, stamped, 2);
				var spr:FlxSprite = blank(3, 2);
				MapEvent.paint(spr, 0, 0, 3, 2, MINE);
				spr.setPosition(Std.int(spot[0]) - 1, Std.int(spot[1]));
				sorted(spr, KEY);
				if (heard) sound('events/snow_step', 0.5, FlxG.random.float(0.94, 1.06));
			}
			stamped++;
		}
	}

	function foot(spot:Array<Float>)
	{
		var spr:FlxSprite = blank(5, 5);
		for (y => row in FOOT)
			for (x in 0...5) if (row.charAt(x) == 'X') MapEvent.paint(spr, x, y, 1, 1, THEIRS);
		spr.setPosition(Std.int(spot[0]) - 2, Std.int(spot[1]) - 2);
		sorted(spr, KEY + 0.1);
	}

	function follow(count:Int, volume:Float)
	{
		while (followed < Math.min(count, behind.length))
		{
			foot(behind[followed++]);
			if (volume > 0) sound('events/snow_step', volume, 0.6);
		}
	}

	override public function approach(walked:Float)
	{
		stamp(walked);
		// salen un poco despues que el, y llegan casi a la vez
		var pace:Float = map.worldFile.walkSpeed * OverworldState.WALK_BOOST;
		var t:Float = walked / pace;
		var total:Float = at / pace;
		follow(Std.int(Math.max(0, Math.min(1, (t - 0.55) / Math.max(0.1, total - 0.45))) * (behind.length - 1)), 0.34);
	}

	function zoomTo(k:Float)
		map.camGame.zoom = map.worldFile.zoom * (1 + 1.2 * k);

	function buildBlink()
	{
		// los dos ojos de la colina, cerrados
		blink = blank(4, 3);
		for (x in [0, 3])
		{
			MapEvent.paint(blink, x, 0, 1, 2, 0xFFB8C8E8);
			MapEvent.paint(blink, x, 2, 1, 1, 0xFF484068);
		}
		blink.setPosition(158, 92);
		blink.visible = false;
		map.eventsLow.add(blink);
	}

	override public function begin()
	{
		buildBlink();
		during(0.45, null, function()
		{
			pose('walk_left');
			OverworldMusic.duck(0, 0.2);
			stamp(at);
			follow(behind.length - 1, 0);
		});
		// BF ya se ha parado; las otras dan un paso mas
		during(1.1, null, () -> follow(behind.length, 0.75));
		during(1.7, t -> zoomTo(MapEvent.ease(t / 0.8)), function()
		{
			focus = [hx + 6, hy];
			pose('walk_right');
		});
		during(ahead.length * 0.45 + 0.5, function(t:Float)
		{
			while (passed_ < ahead.length && t >= passed_ * 0.45)
			{
				foot(ahead[passed_++]);
				sound('events/snow_step', 0.55, 0.6);
			}
			pose(t < 0.7 ? 'walk_right' : t < 1 ? 'walk_down' : 'walk_left');
		});
		during(1.4, function(t:Float)
		{
			zoomTo(1 - MapEvent.ease(t / 0.5));
			blink.visible = t > 0.7 && t < 0.95;
		}, () -> focus = null);
		// quien anduvo por ahi antes: lo cuenta Gaster, con su cuadro (el usuario, 29/12/2026)
		then(function()
		{
			zoomTo(0);
			blink.visible = false;
		});
		var speech:EventSpeech = new EventSpeech('gaster', map.camHUD);
		map.eventsHud.add(speech);
		for (text in backend.GameLines.list('event_snow')) line(speech, text);
		then(function()
		{
			OverworldMusic.duck(1, 1.2);
			trail = walkingOn = true;
		});
	}

	override public function abort()
		zoomTo(0);

	override public function remains()
	{
		if (blink != null || !trail) return;
		// otra vez en el mundo, sin haber salido de el: el rastro entero
		walk([[136, 88], [56, 88]]);
		buildBlink();
		stamp(length, false);
		follow(behind.length, 0);
		for (spot in ahead) foot(spot);
	}

	override public function idle(elapsed:Float)
	{
		if (blink == null) return;
		if (walkingOn)
		{
			stamp(map.walking ? map.walked : length);
			if (!map.walking)
			{
				walkingOn = false;
				arrived = 0;
			}
		}
		if (arrived < 0) return;
		arrived += elapsed;
		blink.visible = arrived > 1 && arrived < 1.2 || arrived > 1.4 && arrived < 1.6;
		if (arrived > 2) arrived = -1;
	}
}
