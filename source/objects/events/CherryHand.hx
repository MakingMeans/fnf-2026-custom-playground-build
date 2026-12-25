package objects.events;

import backend.OverworldData;
import backend.OverworldMusic;
import openfl.filters.ShaderFilter;
import shaders.SwayShader;
import states.OverworldState;

/**
 * W5, de Prey al bar de Femme: una cereza en su mundo. El mapa se tambalea, su mano baja, levanta a BF y lo deja donde estaba. De ella solo
 * salen la mano y su cuadro de texto (el usuario: sus dibujos desentonan con el pixel art). Se queda una moneda dando vueltas.
 */
@:access(states.OverworldState)
class CherryHand extends MapEvent
{
	static inline final DRUNK:Float = 5;
	/** Lo que mide la mano, y el punto de ella que agarra (desde su esquina). */
	static inline final HAND_W:Int = 226;
	static inline final HAND_H:Int = 334;
	static inline final GRIP_X:Float = 113;
	static inline final GRIP_Y:Float = 318;
	static inline final HELD_X:Float = 640;
	static inline final HELD_Y:Float = 300;

	var hand:FlxSprite;
	/** BF en la mano, en la pantalla y no en el mapa. */
	var held:FlxSprite;
	var grip:Array<Float> = [HELD_X, HELD_Y];
	var sway:SwayShader;
	var drunk:Float = 0;
	var coin:FlxSprite;
	var spin:Float = 0;

	function setDrunk(amount:Float)
	{
		drunk = amount;
		if (sway == null) return;
		sway.set(drunk, time);
		// solo mientras hace falta: el resto del tiempo el mapa va sin filtros
		map.camGame.filters = drunk > 0.05 ? [new ShaderFilter(sway)] : [];
	}

	function moveHand(x:Float, y:Float)
		hand.setPosition(x - GRIP_X, y - GRIP_Y);

	override function always(elapsed:Float)
	{
		if (sway != null) sway.set(drunk, time);
		if (held == null || !held.visible) return;
		moveHand(grip[0], grip[1]);
		held.angle = 12 * Math.sin(time * 7);
		held.setPosition(grip[0] - held.width / 2, grip[1] - held.height * 0.55);
	}

	override public function begin()
	{
		var from:OverworldNodeFile = OverworldData.findNode(map.worldFile, map.walkFrom);
		if (ClientPrefs.data.shaders && map.mosaic != null) sway = new SwayShader(map.camGame.zoom);

		held = new FlxSprite();
		held.frames = map.player.frames;
		held.animation.copyFrom(map.player.animation);
		held.animation.play('walk_down');
		held.animation.curAnim.frameRate = 15;
		held.antialiasing = false;
		held.scale.set(3, 3);
		held.updateHitbox();
		held.scrollFactor.set();
		held.visible = false;
		hand = new FlxSprite().loadGraphic(Paths.image('shops/femme/hand_right'));
		hand.setGraphicSize(HAND_W, HAND_H);
		hand.updateHitbox();
		hand.flipX = hand.flipY = true; // la suya, del reves: baja de arriba
		hand.antialiasing = ClientPrefs.data.antialiasing;
		hand.scrollFactor.set();
		hand.visible = false;
		var speech:EventSpeech = new EventSpeech('femme', map.camHUD);
		for (spr in [hand, held])
		{
			spr.cameras = [map.camHUD];
			map.eventsHud.add(spr);
		}
		map.eventsHud.add(speech);

		during(1.8, function(t:Float)
		{
			setDrunk(DRUNK * MapEvent.ease(t / 1.2));
			map.playerX = hx + 3 * Math.sin(t * 5);
			pose(Std.int(t * 2) % 2 == 1 ? 'walk_left' : 'walk_right');
		}, function()
		{
			OverworldMusic.duck(0.14, 0.6);
			sound('shops/femme/open', 0.8);
		});
		var target:Array<Float> = null;
		during(0.9, function(t:Float)
		{
			var k:Float = MapEvent.ease(t / 0.9);
			moveHand(target[0], GRIP_Y - HAND_H - 6 + (target[1] - GRIP_Y + HAND_H + 6) * k);
		}, function()
		{
			map.playerX = hx;
			pose('walk_down');
			target = toScreen(hx, hy - 6);
			moveHand(target[0], -20);
			hand.visible = true;
			sound('shops/femme/hand');
		});
		during(1.1, function(t:Float)
		{
			var k:Float = MapEvent.ease(t);
			grip = [target[0] + (HELD_X - target[0]) * k, target[1] + (HELD_Y - target[1]) * k];
		}, function()
		{
			sound('shops/femme/pick');
			grip = target;
			map.player.visible = false;
			held.visible = true;
		});
		inline function bob() grip = [HELD_X, HELD_Y + 6 * Math.sin(time * 2.2)];
		for (text in ["Mmh... there's a cherry in my world.", "*hic* ...Wait. Cherries don't have legs.", 'My mistake, sugar. Back you go.'])
			line(speech, text, t -> bob());
		var back:Array<Float> = null;
		during(1.1, function(t:Float)
		{
			var k:Float = MapEvent.ease(t);
			grip = [HELD_X + (back[0] - HELD_X) * k, HELD_Y + (back[1] - HELD_Y) * k];
		}, () -> back = toScreen(from.x, from.y - 6));
		during(1.5, function(t:Float)
		{
			setDrunk(DRUNK * (1 - MapEvent.ease(t / 1.4)));
			moveHand(back[0], back[1] - MapEvent.ease(t / 0.7) * (back[1] + 40));
		}, function()
		{
			held.visible = false;
			map.playerX = from.x;
			map.playerY = from.y;
			map.updatePlayerPosition();
			map.player.visible = true;
			remains();
			sound('shops/femme/coins', 0.9);
		});
		then(function()
		{
			setDrunk(0);
			hand.visible = false;
			OverworldMusic.duck(1, 0.8);
		});
	}

	/** Otra vez desde el nodo. */
	override public function resume()
		map.walkAlong(map.walkPath, OverworldData.findNode(map.worldFile, map.walkFrom));

	override public function abort()
		if (sway != null) map.camGame.filters = [];

	override public function remains()
	{
		if (coin != null) return;
		coin = piece('events/femme_coin');
		coin.setPosition(36 - coin.width / 2, 66);
		sorted(coin, 66 + coin.height);
	}

	override public function idle(elapsed:Float)
	{
		if (coin == null) return;
		spin += elapsed;
		coin.scale.x = Math.max(1, Math.round(11 * Math.abs(Math.sin(spin * 3.2)))) / 11;
	}
}
