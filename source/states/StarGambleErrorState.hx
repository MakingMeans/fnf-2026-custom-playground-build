package states;

import backend.OverworldData;
import flixel.graphics.FlxGraphic;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import objects.UndertaleUI;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;

/**
 * Se ha ganado Star Gamble (docs/specs/star-gamble.md, pedido por el usuario el 25/12/2026): sobre el ultimo fotograma de la cancion, un error de Windows dentro del
 * juego. Buggy ha petado con tanto star power, y el juego recarga lo que se llevo: vuelve todo menos los star shards, que se pierden de verdad. Despues, el menu
 * principal, como acababa antes la caida del puente. La ventana, dibujada, del estilo de las laminas de los finales (tools/build_raymond_endings.py).
 */
class StarGambleErrorState extends MusicBeatState
{
	static inline final X:Int = 290;
	static inline final Y:Int = 190;
	static inline final WIDTH:Int = 700;
	static inline final HEIGHT:Int = 330;
	static final GRAY:FlxColor = 0xFFC6C6CE;
	static final DARK:FlxColor = 0xFF60606C;
	static final LIGHT:FlxColor = 0xFFFAFAFF;
	static final BLUE:FlxColor = 0xFF36226E;
	static final VIOLET:FlxColor = 0xFF783CC8;
	static final BAD:FlxColor = 0xFFB41428;
	static inline final BLOCKS:Int = 27;

	var frozen:FlxSprite;
	var window:FlxTypedGroup<FlxSprite>;
	var words:FlxText;
	var detail:FlxText;
	var blocks:Array<FlxSprite> = [];
	var buttonParts:Array<FlxSprite> = [];
	/** Lo que se recarga y lo que se ha perdido. */
	var stars:Int;
	var shards:Int;
	var time:Float = 0;
	var ready:Bool = false;
	var leaving:Bool = false;

	override function create()
	{
		FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
		persistentUpdate = true;
		shards = OverworldData.starShards();
		stars = OverworldData.starPower() - shards;
		#if debug
		if (Main.isTestRun() && Sys.args().contains('-shards-lost')) shards = 3;
		#end
		finish();
		var last:BitmapData = shot;
		shot = null;
		super.create();
		FlxG.mouse.visible = false;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();

		frozen = new FlxSprite();
		if (last != null) frozen.loadGraphic(FlxGraphic.fromBitmapData(last, false, null, false));
		else frozen.makeGraphic(1, 1, FlxColor.BLACK);
		frozen.setGraphicSize(FlxG.width, FlxG.height);
		frozen.updateHitbox();
		frozen.color = 0xFF8C8C98;
		add(frozen);
		add(window = new FlxTypedGroup<FlxSprite>());
		new FlxTimer().start(0.7, _ -> showError());
	}

	/** El ultimo fotograma de la cancion. */
	static var shot:BitmapData = null;

	/**
	 * Coge el ultimo fotograma y abre el error. Se lee de la ventana justo despues de pintarla: volver a dibujarlo con `BitmapData.draw` cerraba el juego
	 * (25/12/2026), porque lo hace por software y ahi hay shaders y dibujos que solo estan en la tarjeta grafica.
	 */
	public static function open()
	{
		var window = lime.app.Application.current.window;
		function take(_)
		{
			try
			{
				shot = BitmapData.fromImage(window.readPixels());
			}
			catch (e:Dynamic) trace('Star Gamble, sin el ultimo fotograma: $e');
			FlxG.signals.preUpdate.addOnce(() -> MusicBeatState.switchState(new StarGambleErrorState()));
		}
		window.onRender.add(take, true, -1000); // una sola vez, y la ultima en pintar
	}

	/** Lo primero, apuntarlo: si se cierra el juego aqui, ya esta hecho. */
	function finish()
	{
		if (Main.isTestRun()) return;
		FlxG.save.data.starShards = 0;
		FlxG.save.data.raymondFall = RaymondFallState.DONE;
		FlxG.save.flush();
	}

	function showError()
	{
		FlxG.sound.play(Paths.sound('w12/error'), 0.9);
		window.add(panel(X, Y, WIDTH, HEIGHT));
		window.add(rect(X + 6, Y + 6, WIDTH - 14, 38, BLUE));
		window.add(UndertaleUI.text(X + 16, Y + 7, 560, FlxG.stage.application.meta.get('file') + '.exe', LIGHT));
		window.add(panel(X + WIDTH - 44, Y + 11, 32, 28));
		window.add(UndertaleUI.text(X + WIDTH - 35, Y + 7, 30, 'X', FlxColor.BLACK));
		var icon:FlxSprite = new FlxSprite(X + 34, Y + 70).makeGraphic(64, 64, FlxColor.TRANSPARENT, true);
		for (y in 0...16)
			for (x in 0...16)
			{
				var far:Float = Math.sqrt((x - 7.5) * (x - 7.5) + (y - 7.5) * (y - 7.5));
				if (far > 8) continue;
				var cross:Bool = far < 5.6 && (Math.abs(x - y) <= 1 || Math.abs(x + y - 15) <= 1);
				icon.pixels.fillRect(new Rectangle(x * 4, y * 4, 4, 4), cross ? LIGHT : far > 7 ? 0xFF5A000A : 0xFFD62832);
			}
		icon.dirty = true;
		window.add(icon);
		words = UndertaleUI.text(X + 124, Y + 60, 550, backend.GameLines.at('buggy_error'), FlxColor.BLACK);
		detail = UndertaleUI.text(X + 34, Y + 168, WIDTH - 60, backend.GameLines.at('buggy_error', 1), DARK);
		window.add(words);
		window.add(detail);
		new FlxTimer().start(2.4, _ -> reload());
	}

	function reload()
	{
		window.add(rect(X + 32, Y + 212, WIDTH - 64, 40, DARK));
		window.add(rect(X + 35, Y + 215, WIDTH - 70, 34, LIGHT));
		for (i in 0...BLOCKS)
		{
			var block:FlxSprite = rect(X + 40 + i * 23, Y + 220, 18, 24, VIOLET);
			block.visible = false;
			blocks.push(block);
			window.add(block);
		}
		// las estrellas vuelven; los fragmentos, no
		var fails:Bool = shards > 0;
		var full:Int = fails ? BLOCKS - 4 : BLOCKS;
		FlxTween.num(0, 1, 3, {onComplete: _ -> new FlxTimer().start(0.6, function(_) fails ? lose(full) : done(backend.GameLines.at('buggy_error', 3, ['N' => '$stars'])))}, function(k:Float)
		{
			var now:Int = Std.int(k * full);
			for (i in 0...now) if (!blocks[i].visible)
			{
				blocks[i].visible = true;
				if (i % 3 == 0) FlxG.sound.play(Paths.sound('raymond/snd_squeak'), 0.25);
			}
			detail.text = backend.GameLines.at('buggy_error', 2, ['N' => '${Std.int(stars * k)}', 'ALL' => '$stars']);
		});
	}

	function lose(from:Int)
	{
		FlxG.sound.play(Paths.sound('w12/error'), 0.7);
		for (i in from...BLOCKS)
		{
			blocks[i].color = 0xFFDC283C;
			blocks[i].visible = true;
		}
		detail.color = BAD;
		detail.text = backend.GameLines.at('buggy_error', shards == 1 ? 4 : 5, ['N' => '$shards']);
		new FlxTimer().start(2.6, _ -> done(backend.GameLines.at('buggy_error', 6, ['N' => '$stars'])));
	}

	function done(text:String)
	{
		detail.color = FlxColor.BLACK;
		detail.text = text;
		var x:Int = X + WIDTH - 162;
		buttonParts = [panel(x, Y + 268, 130, 44), UndertaleUI.text(x, Y + 271, 128, backend.GameLines.at('buggy_error', 7), FlxColor.BLACK, CENTER)];
		for (part in buttonParts) window.add(part);
		ready = true;
		#if debug
		if (Main.isTestRun()) new FlxTimer().start(2, _ -> leave());
		#end
	}

	/** Un cuadro gris con relieve. */
	function panel(x:Int, y:Int, width:Int, height:Int):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(width, height, DARK, true);
		spr.pixels.fillRect(new Rectangle(0, 0, width - 3, height - 3), LIGHT);
		spr.pixels.fillRect(new Rectangle(3, 3, width - 6, height - 6), GRAY);
		spr.dirty = true;
		return spr;
	}

	function rect(x:Int, y:Int, width:Int, height:Int, color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(1, 1, FlxColor.WHITE);
		spr.scale.set(width, height);
		spr.updateHitbox();
		spr.color = color;
		return spr;
	}

	function leave()
	{
		if (leaving) return;
		leaving = true;
		FlxG.sound.play(Paths.sound('raymond/snd_select'), 0.6);
		window.visible = frozen.visible = false;
		new FlxTimer().start(1.1, function(_)
		{
			FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new MainMenuState());
		});
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		if (!ready) return;
		if (controls.ACCEPT || controls.BACK || FlxG.mouse.justPressed) leave();
	}
}
