package objects.events;

import backend.OverworldMusic;
import flixel.group.FlxGroup.FlxTypedGroup;
import lime.ui.Window;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.text.TextFormat;
import states.OverworldState;

/**
 * W13 (de Laughing Fit a la siguiente) o el primer paseo por W14, despues de la caida del puente: Raymond agarra la ventana del juego, la
 * sacude y la pone del reves; la devuelve ocho pixeles corrida. Se mueve la de verdad (y vuelve a su sitio): si el juego va a pantalla completa, pasa
 * antes a ventana (backend/ScreenGrip). Si no se puede (maximizada), se dibuja una dentro del juego, sobre un escritorio inventado. Lo del mapa va en `pivot`, que gira y encoge entero.
 */
@:access(states.OverworldState)
@:access(flixel.FlxGame)
class WindowGrab extends MapEvent
{
	/** Lo que encoge. */
	static inline final SMALL:Float = 820 / 1280;
	static inline final OFF:Int = 8;

	var window:Window;
	var real:Bool = false;
	/** Como estaba la ventana. */
	var home:Array<Int>;
	/** Como esta (centro y tamano, en pixeles del escritorio), para no repetirse. */
	var sent:Array<Int> = [];
	var resized:Float = 0;

	var pivot:Sprite;
	var held:Array<FlxCamera> = [];
	var desk:Bitmap;
	/** Donde esta la ventana dibujada: su centro en la pantalla, su escala y su giro. */
	var px:Float = 640;
	var py:Float = 360;
	var size:Float = 1;
	var turn:Float = 0;

	var cam:FlxCamera;
	var talk:RaymondDialogue;
	var faces:Map<String, FlxSprite> = [];
	var bars:FlxTypedGroup<FlxSprite>;

	override function stopAt():Float return length * 0.6;

	// ------------------------------------------------------------- la ventana
	/** Mueve y encoge la de verdad; `k`: 1, como estaba, y `x`, `y`, lo que se aparta de su centro. */
	function place_(k:Float, x:Float = 0, y:Float = 0, force:Bool = false)
	{
		if (!real)
		{
			size = k;
			px = 640 + x;
			py = 360 + y;
			return;
		}
		var width:Int = Math.round(home[2] * k);
		var height:Int = Math.round(home[3] * k);
		// cambiar el tamano rehace la pantalla: como mucho treinta veces por segundo
		if ((width != sent[2] || height != sent[3]) && (force || time - resized > 1 / 30))
		{
			resized = time;
			window.resize(width, height);
			sent[2] = width;
			sent[3] = height;
		}
		var left:Int = Math.round(home[0] + (home[2] - sent[2]) / 2 + x);
		var top:Int = Math.round(home[1] + (home[3] - sent[3]) / 2 + y);
		if (left == sent[0] && top == sent[1]) return;
		window.move(left, top);
		#if debug trace('Ventana en $left,$top ${sent[2]}x${sent[3]} (de verdad ${window.x},${window.y} ${window.width}x${window.height})'); #end
		sent[0] = left;
		sent[1] = top;
	}

	/** Hasta donde se puede sacudir sin salirse de la pantalla. */
	function room():Array<Float>
	{
		if (!real) return [230, 130];
		var bounds:lime.math.Rectangle = window.display != null ? window.display.bounds : null;
		if (bounds == null) return [120, 60];
		return [Math.max(20, Math.min(260, (bounds.width - home[2] * SMALL) / 2)), Math.max(10, Math.min(150, (bounds.height - home[3] * SMALL) / 2 - 20))];
	}

	/** Mete las camaras del mapa en `pivot`; `mapCameras` false las devuelve a su sitio. */
	function hold(on:Bool)
	{
		if (on)
		{
			pivot = new Sprite();
			var index:Int = FlxG.game.getChildIndex(map.camGame.flashSprite);
			FlxG.game.addChildAt(pivot, index);
			if (!real) FlxG.game.addChildAt(desk = new Bitmap(desktop(), null, true), index);
			if (!real) pivot.addChild(titleBar());
			held = [for (camera in FlxG.cameras.list) if (camera.flashSprite.parent == FlxG.game && FlxG.game.getChildIndex(camera.flashSprite) > index) camera];
			for (camera in held) pivot.addChild(camera.flashSprite);
			return;
		}
		if (pivot == null) return;
		var index:Int = FlxG.game.getChildIndex(pivot);
		for (i => camera in held) if (camera.flashSprite != null) FlxG.game.addChildAt(camera.flashSprite, index + i);
		FlxG.game.removeChild(pivot);
		if (desk != null) FlxG.game.removeChild(desk);
		held = [];
		pivot = null;
		desk = null;
	}

	/** Coloca `pivot`: gira y encoge sobre el centro de la pantalla. */
	function turnPivot()
	{
		if (pivot == null) return;
		var sx:Float = FlxG.scaleMode.scale.x;
		var sy:Float = FlxG.scaleMode.scale.y;
		var matrix:Matrix = new Matrix();
		matrix.translate(-FlxG.width / 2 * sx, -FlxG.height / 2 * sy);
		matrix.scale(size, size);
		matrix.rotate(turn * Math.PI / 180);
		matrix.translate(px * sx, py * sy);
		pivot.transform.matrix = matrix;
		if (desk != null)
		{
			desk.scaleX = sx;
			desk.scaleY = sy;
		}
		if (pivot.numChildren > 0 && !real)
		{
			pivot.getChildAt(0).scaleX = sx;
			pivot.getChildAt(0).scaleY = sy;
		}
	}

	/** Un escritorio inventado, no el del jugador: degradado, cuatro iconos y una barra. */
	static function desktop():BitmapData
	{
		var out:BitmapData = new BitmapData(1280, 720, false, 0);
		for (y in 0...720)
			out.fillRect(new Rectangle(0, y, 1280, 1), FlxColor.interpolate(0xFF143460, 0xFF081428, y / 720));
		for (i => color in [0xFFECC860, 0xFF82C88C, 0xFFC882B4, 0xFFA0AABE])
		{
			out.fillRect(new Rectangle(34, 30 + i * 96, 48, 48), color);
			out.fillRect(new Rectangle(30, 88 + i * 96, 56, 6), 0xFFDCE4F0);
		}
		out.fillRect(new Rectangle(0, 680, 1280, 40), 0xFF0E1018);
		for (i in 0...5) out.fillRect(new Rectangle(14 + i * 46, 688, 30, 24), 0xFF464E64);
		return out;
	}

	/** El marco de la ventana dibujada, con el titulo y el icono del juego. */
	function titleBar():Sprite
	{
		var bar:Sprite = new Sprite();
		bar.graphics.beginFill(0x5A6078);
		bar.graphics.drawRect(-3, -50, 1286, 773);
		bar.graphics.beginFill(0xEEF0F4);
		bar.graphics.drawRect(0, -47, 1280, 47);
		bar.graphics.endFill();
		var icon:Bitmap = new Bitmap(Paths.image('raymond/icon_after', null, false).bitmap, null, true);
		icon.width = icon.height = 34;
		icon.x = 10;
		icon.y = -41;
		bar.addChild(icon);
		for (part in ([[window.title, 56.0, 900.0], ['–', 1116.0, 60.0], ['□', 1172.0, 60.0], ['×', 1232.0, 60.0]] : Array<Array<Dynamic>>))
		{
			var label:TextField = new TextField();
			label.defaultTextFormat = new TextFormat('_sans', 26, 0x14141A);
			label.selectable = false;
			label.width = part[2];
			label.text = part[0];
			label.x = part[1];
			label.y = -43;
			bar.addChild(label);
		}
		return bar;
	}

	// ------------------------------------------------------------- ella
	/** Asoma por la derecha: `k`, cuanto. */
	function peek(name:String, tall:Float, k:Float)
	{
		for (key => spr in faces) spr.visible = key == name;
		var face:FlxSprite = faces[name];
		if (face == null) return;
		face.setGraphicSize(tall, tall);
		face.updateHitbox();
		face.setPosition(1280 - face.width * 0.86 * k, 120);
	}

	function hide()
		for (spr in faces) spr.visible = false;

	function say(text:String, tone:String = '')
	{
		steps.push({
			seconds: 0,
			each: null,
			start: () -> talk.say(text, tone),
			until: () -> passed(talk.finished, talk.finish, () -> talk.visible = false)
		});
	}

	/** El ruido del principio: rayas que cambian treinta veces por segundo. */
	function noise()
	{
		for (bar in bars.members)
		{
			bar.visible = FlxG.random.bool(70);
			bar.setPosition(FlxG.random.int(-200, 700), FlxG.random.int(0, 700));
			bar.scale.set(FlxG.random.int(300, 1280), FlxG.random.int(3, 20));
			bar.updateHitbox();
			bar.color = FlxG.random.getObject([0xFF000000, 0xFFFFFFFF, 0xFF6A2AA0, 0xFF200030]);
			bar.alpha = FlxG.random.float(0.3, 0.9);
		}
		shakeX = FlxG.random.int(-8, 8);
	}

	/** BF, dando tumbos dentro. */
	function tumble(x:Float, y:Float)
	{
		map.playerX = hx + x;
		map.playerY = hy + y;
		map.updatePlayerPosition();
	}

	override function always(elapsed:Float)
		turnPivot();

	/** Ya en ventana: como esta la de verdad. */
	function look()
	{
		window = FlxG.stage.window;
		real = window != null && !window.fullscreen && !window.maximized && !window.borderless;
		#if debug
		// -ray-drawn (solo en pruebas): como a pantalla completa, con el juego en ventana
		if (Main.isTestRun() && Sys.args().contains('-ray-drawn')) real = false;
		trace('Raymond agarra la ventana: ' + (real ? 'la de verdad' : 'dibujada'));
		#end
		home = real ? [window.x, window.y, window.width, window.height] : [0, 0, 1280, 720];
		sent = home.copy();
	}

	override public function begin()
	{
		backend.ScreenGrip.release('window'); // Windows tarda un momento: se mira al acabar el ruido
		cam = new FlxCamera();
		cam.bgColor.alpha = 0;
		FlxG.cameras.add(cam, false);
		for (name in ['smug', 'grab', 'innocent'])
		{
			var face:FlxSprite = new FlxSprite().loadGraphic(Paths.image('raymond/$name'));
			face.antialiasing = ClientPrefs.data.antialiasing;
			face.visible = false;
			face.scrollFactor.set();
			face.cameras = [cam];
			faces.set(name, face);
			map.eventsHud.add(face);
		}
		talk = new RaymondDialogue(240, 508, 800, 176);
		talk.visible = false;
		talk.cameras = [cam];
		map.eventsHud.add(talk);
		bars = new FlxTypedGroup<FlxSprite>();
		for (i in 0...16)
		{
			var bar:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
			bar.scrollFactor.set();
			bars.add(bar);
		}
		bars.cameras = [cam];
		map.eventsHud.add(bars);
		var dark:FlxSprite = cover(0xFF14001E);
		map.eventsHigh.add(dark);

		var tick:Int = -1;
		during(0.45, function(t:Float)
		{
			if (Std.int(t * 30) == tick) return;
			tick = Std.int(t * 30);
			noise();
		}, function()
		{
			pose('walk_down');
			OverworldMusic.duck(0, 0.05);
			later(0.45, sound('raymond/snd_noise', 0.6).stop);
		});
		during(1.2, function(t:Float)
		{
			place_(1 - (1 - SMALL) * MapEvent.ease(t / 0.7), 0, 0, t >= 0.7);
			dark.alpha = 60 / 255 * MapEvent.ease(t / 0.7);
		}, function()
		{
			bars.visible = false;
			shakeX = 0;
			look();
			// lo de ella se queda en su camara, fuera de lo que gira
			FlxG.cameras.remove(cam, false);
			hold(true);
			FlxG.cameras.add(cam, false);
			sound('raymond/snd_impact', 0.6, 1.3);
		});
		during(0.9, function(t:Float)
		{
			peek('smug', 470, MapEvent.ease(t / 0.8));
			pose(t > 0.45 ? 'walk_right' : 'walk_down');
		}, () -> sound('raymond/snd_bell', 0.7));
		say('There you are.');
		say('Not him. YOU. On your side of the glass.', 'creepy');
		during(0.8, function(t:Float)
		{
			var k:Float = MapEvent.ease(t / 0.55);
			peek('grab', 560 * (0.7 + 0.55 * k), 1);
			faces['grab'].setPosition(1280 - faces['grab'].width * (0.45 + 0.5 * k), 40 - 40 * k);
			pose('walk_up');
		}, () -> later(0.9, sound('raymond/snd_power', 0.8).stop));

		var limits:Array<Float> = null;
		var jolt:Int = -1;
		during(3.4, function(t:Float)
		{
			if (Std.int(t * 11) != jolt)
			{
				jolt = Std.int(t * 11);
				tumble(FlxG.random.int(-34, 34), FlxG.random.int(-40, 14));
				pose(FlxG.random.getObject(['walk_down', 'walk_up', 'walk_left', 'walk_right']));
			}
			place_(SMALL, limits[0] * Math.sin(t * 8.6) + FlxG.random.int(-14, 14), limits[1] * Math.sin(t * 12.3 + 1) + FlxG.random.int(-14, 14));
			if (real) return;
			turn = 9 * Math.sin(t * 10);
			peek('grab', 700, 1);
			faces['grab'].setPosition(px + 120, py - 380);
		}, function()
		{
			limits = room();
			// con la ventana de verdad ella esta fuera: no se la ve
			if (real)
			{
				hide();
				later(0.3, () -> sound('raymond/laugh_medium', 0.8));
			}
			for (i in 0...9) later(0.05 + i * 0.36, () -> sound('raymond/snd_impact', 0.55, 0.85 + i % 3 * 0.18));
		});
		during(1.9, function(t:Float)
		{
			turn = 180 * MapEvent.ease(t / 0.5);
			place_(SMALL);
		}, function()
		{
			hide();
			tumble(0, 0);
			pose('walk_down');
			sound('raymond/snd_squeak', 0.7);
			if (!real) sound('raymond/laugh_medium', 0.8); // su risa, solo cuando no se la ve
		});
		during(1, function(t:Float)
		{
			turn = 180 * (1 - MapEvent.ease(t / 0.5));
			peek('innocent', 470, MapEvent.ease((t - 0.3) / 0.5));
		});
		say('...Relax. I put it back.');
		during(1.3, function(t:Float)
		{
			var k:Float = MapEvent.ease(t / 0.6);
			place_(SMALL + (1 - SMALL) * k, OFF * k, 0, t >= 0.6);
			dark.alpha = 60 / 255 * (1 - k);
		}, hide);
		say('Almost.');
		during(0.9, null, () -> sound('raymond/laugh_short', 0.7));
		during(0.7, null, function()
		{
			sound('raymond/snd_select', 0.6);
			restore();
		});
		then(() -> OverworldMusic.duck(1, 0.8));
	}

	/** Todo como estaba. */
	function restore()
	{
		if (real && window != null)
		{
			place_(1, 0, 0, true);
			real = false;
		}
		size = 1;
		turn = 0;
		px = 640;
		py = 360;
		hold(false);
		backend.ScreenGrip.take('window');
	}

	override public function abort()
		restore();
}
