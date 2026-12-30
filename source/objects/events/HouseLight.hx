package objects.events;

import backend.OverworldMusic;
import states.OverworldState;

/**
 * W1, de vuelta de la cueva (W3X) a la casa azul: la luz de casa. Atardece de golpe, se enciende la ventana y habla Raymond: ni
 * dibujo ni nombre, solo el color de su letra y su voz (el usuario, 25/12/2026; antes hablaba GF). Ha vuelto al principio y esto se acaba: uno
 * de los dos acabara con el otro. Lo que dice, `house_light` en data/raymond/script.json. La ventana se queda encendida para siempre.
 * Con la carta negra cuenta ademas en que canciones hay un alma y flechas negras (`house_souls`; el usuario, 29/12/2026). Quien la consigue despues
 * de ver la luz lo oye al volver a pasar (`souls`, el evento `w1-souls`): atardece otra vez y dice solo eso.
 */
@:access(states.OverworldState)
class HouseLight extends MapEvent
{
	static inline final HOUSE_X:Int = 120;
	static inline final HOUSE_Y:Int = 232;
	static final DUSK:FlxColor = 0xFF966096;
	static final PANE:FlxColor = 0xFFFFE870;
	static final HALO:FlxColor = 0xFFFFD060;

	var dusk:FlxSprite;
	/** Los cristales y el resplandor. */
	var panes:FlxSprite;
	var halo:FlxSprite;
	/** Los de la noche, por encima de lo oscuro. */
	var bright:FlxSprite;
	var flicker:Float = 0;
	/** Solo lo de las almas: la luz ya se ha visto. */
	var souls:Bool;

	public function new(souls:Bool = false)
	{
		super();
		this.souls = souls;
	}

	override function stopAt():Float return length * 0.42;

	/** Tres discos sin suavizar, como los de la maqueta. */
	function buildHalo():FlxSprite
	{
		var spr:FlxSprite = blank(45, 45);
		for (y in 0...45)
			for (x in 0...45)
			{
				var far:Float = Math.sqrt((x - 22) * (x - 22) + (y - 22) * (y - 22));
				var light:Int = far <= 9.5 ? 110 : far <= 15.5 ? 62 : far <= 22.5 ? 28 : 0;
				if (light > 0) spr.pixels.setPixel32(x, y, HALO & 0xFFFFFF | light << 24);
			}
		spr.dirty = true;
		spr.setPosition(ox + HOUSE_X - 22, oy + HOUSE_Y - 29);
		return spr;
	}

	function buildPanes():FlxSprite
	{
		var spr:FlxSprite = blank(11, 4);
		for (x in [0, 8]) MapEvent.paint(spr, x, 0, 3, 4, PANE);
		spr.setPosition(ox + HOUSE_X - 5, oy + HOUSE_Y - 5);
		return spr;
	}

	function zoomTo(k:Float)
		map.camGame.zoom = map.worldFile.zoom * (1 + 0.6 * k);

	/** 0, de dia; 1, atardecer. */
	function dim(k:Float)
		dusk.color = FlxColor.interpolate(FlxColor.WHITE, DUSK, MapEvent.ease(k));

	override public function begin()
	{
		focus = [HOUSE_X, HOUSE_Y - 6];
		map.eventsHigh.add(dusk = cover(FlxColor.WHITE));
		dusk.alpha = 1;
		dusk.blend = MULTIPLY;
		map.eventsHigh.add(bright = buildPanes());
		var glow:FlxSprite = buildHalo();
		map.eventsHigh.add(glow);
		map.eventsHigh.add(new MapEvent.Again(map.player));
		bright.visible = glow.visible = false;

		var talk:RaymondDialogue = new RaymondDialogue(160, 500, 960, 196);
		talk.hideName();
		talk.visible = false;
		talk.cameras = [map.camHUD];
		map.eventsHud.add(talk);

		during(1.6, function(t:Float)
		{
			dim(t / 1.4);
			zoomTo(MapEvent.ease(t / 1.6));
		}, function()
		{
			pose('walk_up');
			OverworldMusic.duck(0.12, 1.2);
		});
		// la ventana: un parpadeo y se queda
		during(1.1, function(t:Float)
		{
			bright.visible = glow.visible = t < 0.07 || t > 0.2;
		}, () -> sound('events/tick', 0.8, 0.7));
		var lines = souls ? [] : backend.Raymond.lines('house_light');
		var tells:Bool = backend.Cards.has('black');
		if (tells) lines = lines.concat(backend.Raymond.lines('house_souls'));
		for (line in lines)
			steps.push({
				seconds: 0,
				each: t -> glow.alpha = 0.9 + 0.1 * Math.sin(time * 2.4),
				start: () -> talk.say(backend.Raymond.fill(line.text), line.tone),
				until: () -> passed(talk.finished, talk.finish, () -> talk.visible = false)
			});
		if (tells && !Main.isTestRun()) then(() -> backend.MapEvents.add(backend.MapEvents.HOUSE_SOULS)); // oido entero: si se cierra a mitad, otra vez
		during(1.4, function(t:Float)
		{
			dim(1 - t / 1.2);
			zoomTo(1 - MapEvent.ease(t / 1.4));
			glow.alpha = 1 - 0.6 * MapEvent.ease(t / 1.2);
		}, () -> OverworldMusic.duck(1, 1.2));
		then(function()
		{
			for (spr in [dusk, bright, glow]) spr.visible = false;
			zoomTo(0);
			focus = null;
		});
	}

	override public function abort()
		zoomTo(0);

	override public function remains()
	{
		if (panes != null || souls) return;
		var key:Float = HOUSE_Y + 1 + OverworldState.NODE_BIAS;
		halo = buildHalo();
		halo.alpha = 0.4;
		sorted(halo, key + 0.1);
		sorted(panes = buildPanes(), key + 0.2);
	}

	/** El resplandor respira un poco. */
	override public function idle(elapsed:Float)
	{
		if (halo == null) return;
		flicker += elapsed;
		halo.alpha = 0.38 + 0.06 * Math.sin(flicker * 1.7);
	}
}
