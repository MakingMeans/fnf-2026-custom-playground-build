package objects.events;

import backend.OverworldMusic;
import states.OverworldState;

/**
 * W8, de Larping the Rooms a la siguiente: era un decorado. Cinco palmeras y arboles se caen como carton, con los listones a la vista;
 * Spongephanes grita y todo se levanta de golpe. Una palmera se queda torcida. Las piezas las recorta tools/build_map_events.py.
 */
@:access(states.OverworldState)
class CardboardSet extends MapEvent
{
	static final FALL:Array<Float> = [74, -68, 82, -76, 66];
	static inline final EACH:Float = 0.28;
	static inline final CROOKED:Int = 3;
	static inline final CROOKED_ANGLE:Float = -13;

	/** Donde esta cada una en el mundo (x0, y0, x1, y1). */
	var rects:Array<Array<Float>>;
	var holes:Array<FlxSprite> = [];
	var stands:Array<FlxSprite> = [];
	var props:Array<FlxSprite> = [];

	/** Los tapa la hierba y se dibujan encima, para poder moverlos. */
	function build(only:Int = -1)
	{
		rects = MapEvent.data().props;
		for (i => rect in rects)
		{
			var hole:FlxSprite = piece('events/w8_props', 'hole$i');
			hole.setPosition(ox + rect[0], oy + rect[1]);
			// el puntal, que se queda de pie detras
			var stand:FlxSprite = blank(14, 12);
			MapEvent.paint(stand, 6, 0, 2, 12, 0xFF583818);
			for (k in 0...9) MapEvent.paint(stand, FALL[i] > 0 ? 6 - Math.round(k * 0.7) : 7 + Math.round(k * 0.7), 2 + k, 1, 1, 0xFF583818);
			stand.setPosition(ox + (rect[0] + rect[2]) / 2 - 7, oy + rect[3] - 14);
			var prop:FlxSprite = piece('events/w8_props', 'prop$i');
			for (spr in [hole, stand, prop]) map.eventsLow.add(spr);
			holes.push(hole);
			stands.push(stand);
			props.push(prop);
			lean(i, 0);
			if (only > -1 && i != only) hole.visible = stand.visible = prop.visible = false;
		}
	}

	/** Inclina una sobre su base; a partir de media caida se le ve el reverso. */
	function lean(i:Int, angle:Float)
	{
		var rect:Array<Float> = rects[i];
		var prop:FlxSprite = props[i];
		var width:Float = rect[2] - rect[0];
		var height:Float = rect[3] - rect[1];
		prop.animation.frameName = (Math.abs(angle) > 30 ? 'back' : 'prop') + i;
		stands[i].visible = Math.abs(angle) > 30;
		holes[i].visible = angle != 0;
		var turn:Float = angle * Math.PI / 180;
		var side:Float = -9 * Math.sin(turn) / 0.96;
		var tall:Float = Math.abs(width * Math.sin(turn)) + Math.abs(height * Math.cos(turn));
		prop.angle = -angle;
		prop.setPosition(ox + rect[0] + (Math.abs(angle) > 30 ? side : 0), oy + rect[3] - tall / 2 - height / 2);
	}

	override public function begin()
	{
		build();
		var speech:EventSpeech = new EventSpeech('phanes', map.camHUD);
		map.eventsHud.add(speech);

		during(2.4, function(t:Float)
		{
			for (i in 0...props.length)
			{
				var k:Float = Math.max(0, Math.min(1, (t - i * EACH) / 0.45));
				lean(i, FALL[i] * k * k);
			}
			pose(t < 0.8 ? 'walk_down' : 'walk_up');
			shakeX = t > 0.3 && t < 1.7 ? (Std.int(t * 30) % 2 == 0 ? 1 : -1) : 0;
		}, function()
		{
			pose('walk_down');
			OverworldMusic.duck(0, 0.1);
			for (i in 0...props.length) later(i * EACH + 0.32, () -> sound('w8/door', 0.8, 0.8 + 0.09 * i));
		});
		for (text in ['CUT! CUT!! Who leaned on the scenery?!', '...It was YOU. Marvelous. Very natural.', 'Places, everyone!']) line(speech, text);
		during(0.35, function(t:Float)
		{
			for (i in 0...props.length)
				lean(i, FALL[i] + ((i == CROOKED ? CROOKED_ANGLE : 0) - FALL[i]) * MapEvent.ease(t / (i == CROOKED ? 0.3 : 0.25)));
		}, function()
		{
			pose('walk_down');
			sound('w8/door', 1, 1.7);
		});
		during(0.6, null, () -> OverworldMusic.duck(1, 0.5));
	}

	override public function remains()
	{
		if (props.length < 1) build(CROOKED);
		lean(CROOKED, CROOKED_ANGLE);
	}
}
