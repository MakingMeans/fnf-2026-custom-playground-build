package states.stages.objects;

import backend.InputFormatter;
import flixel.input.gamepad.FlxGamepadInputID;
import flixel.math.FlxPoint;

/**
 * El raton de un escenario, tambien con mando (23/12/2026, W9): lo que se coge o se cierra con un clic (las ventanas de Fatality, las llaves
 * escondidas de Silly Billy y de Sorry Missclick). Con raton es el raton de siempre. Con mando, el stick izquierdo mueve un cursor propio por la
 * pantalla y el boton de esquivar hace clic (los mismos botones que pintan en DSWriting: los de Dodge que no sean de una nota). Manda lo ultimo que
 * se use: el cursor sale al mover el stick y se va al mover el raton.
 *
 * El escenario llama a `update` en su update, pregunta con `overlaps`, `justPressed`, `pressed` y `justReleased`, y dice con `enabled` cuando hay
 * algo que coger (con false no se ve ningun cursor). La posicion es la de la pantalla (1280x720); `overlaps` la pasa a cada camara como FlxG.mouse.
 */
@:access(flixel.FlxCamera)
@:access(states.stages.objects.DSWriting)
class PadCursor
{
	/** Pixeles por segundo con el stick a tope. */
	static inline final SPEED:Float = 900;

	public var enabled(default, set):Bool = false;
	public var justPressed(default, null):Bool = false;
	public var justReleased(default, null):Bool = false;
	public var pressed(default, null):Bool = false;

	/** Manda el mando. */
	public var on(default, null):Bool = false;
	var x:Float = 640;
	var y:Float = 360;
	var sprite:FlxSprite;
	var hint:FlxText;
	var hintTime:Float = 0;
	/** El raton se ve con `enabled`; false si lo lleva el escenario (Fatality, siempre a la vista). */
	var ownsMouse:Bool;
	var point:FlxPoint = FlxPoint.get();

	#if debug
	/** `-padclick` (solo debug): un stick inventado que va a `testTarget` y hace clic encima. */
	static var test:Bool = Sys.args().contains('-padclick');
	public var testTarget:FlxSprite;
	public var testCamera:FlxCamera;
	var testClick:Float = 0;
	#end

	var play:PlayState;

	public function new(play:PlayState, camera:FlxCamera, scale:Float = 1, ?graphic:flixel.system.FlxAssets.FlxGraphicAsset, ownsMouse:Bool = true)
	{
		this.play = play;
		this.ownsMouse = ownsMouse;
		sprite = new FlxSprite().loadGraphic(graphic != null ? graphic : Paths.image('w9/cursor'));
		sprite.antialiasing = false;
		sprite.scale.set(scale, scale);
		sprite.updateHitbox();
		sprite.cameras = [camera];
		sprite.scrollFactor.set();
		sprite.visible = false;
		play.add(sprite);

		hint = new FlxText(0, 0, 0, '', 20);
		hint.setFormat(Paths.font('vcr.ttf'), 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		hint.borderSize = 2;
		hint.cameras = [camera];
		hint.scrollFactor.set();
		hint.visible = false;
		play.add(hint);
	}

	function set_enabled(value:Bool):Bool
	{
		if (enabled == value) return value;
		enabled = value;
		if (!value) pressed = justPressed = justReleased = false;
		show();
		return value;
	}

	function show()
	{
		sprite.visible = enabled && on;
		FlxG.mouse.visible = !on && (enabled || !ownsMouse || objects.SpecialItems.needsMouse);
		if (!sprite.visible) hint.visible = false;
	}

	/** Encima de lo que se haya anadido despues a su camara (las ventanas de Fatality). */
	public function toFront()
	{
		for (spr in [sprite, hint])
		{
			play.remove(spr, true);
			play.add(spr);
		}
	}

	public function update(elapsed:Float)
	{
		justPressed = justReleased = false;
		if (!enabled) return;
		var sx:Float = 0;
		var sy:Float = 0;
		var click:Bool = false;
		var buttons:Array<FlxGamepadInputID> = null;
		for (pad in FlxG.gamepads.getActiveGamepads())
		{
			if (pad == null) continue;
			var px:Float = pad.getXAxis(FlxGamepadInputID.LEFT_ANALOG_STICK);
			var py:Float = pad.getYAxis(FlxGamepadInputID.LEFT_ANALOG_STICK);
			if (px * px + py * py > sx * sx + sy * sy)
			{
				sx = px;
				sy = py;
			}
			if (buttons == null) buttons = DSWriting.drawButtons();
			for (button in buttons) if (pad.checkStatus(button, flixel.input.FlxInput.FlxInputState.PRESSED)) click = true;
		}
		#if debug
		if (test && testTarget != null && testTarget.exists && testTarget.scale != null)
		{
			var cam:FlxCamera = testCamera;
			var at:FlxPoint = testTarget.getScreenPosition(cam);
			var dx:Float = (at.x + testTarget.width / 2) * cam.zoom + cam.x - 0.5 * cam.width * (cam.zoom - cam.initialZoom) - x;
			var dy:Float = (at.y + testTarget.height / 2) * cam.zoom + cam.y - 0.5 * cam.height * (cam.zoom - cam.initialZoom) - y;
			at.put();
			var far:Float = Math.sqrt(dx * dx + dy * dy);
			if (far > 14)
			{
				sx = dx / far;
				sy = dy / far;
			}
			else testClick += elapsed;
			click = far <= 14 && testClick % 0.3 > 0.15;
		}
		#end
		var tilt:Float = Math.min(1, Math.sqrt(sx * sx + sy * sy));
		var moving:Bool = tilt > DSWriting.PAD_DEAD;
		if (on && (FlxG.mouse.pressed || (FlxG.mouse.justMoved && !moving && !click)))
		{
			#if debug if (!test) #end
			{
				on = false;
				show();
			}
		}
		else if (!on && (moving || click)) // la primera vez solo saca el cursor: el boton tambien es el de esquivar
		{
			on = true;
			hintTime = 4;
			hint.text = 'L STICK: MOVE   ${[for (b in DSWriting.drawButtons()) InputFormatter.getGamepadName(b).toUpperCase()][0]}: CLICK';
			show();
		}
		if (!on)
		{
			pressed = FlxG.mouse.pressed;
			justPressed = FlxG.mouse.justPressed;
			justReleased = FlxG.mouse.justReleased;
			return;
		}
		if (moving)
		{
			var length:Float = Math.sqrt(sx * sx + sy * sy);
			var step:Float = SPEED * Math.pow((tilt - DSWriting.PAD_DEAD) / (1 - DSWriting.PAD_DEAD), DSWriting.PAD_CURVE) * elapsed;
			x = FlxMath.bound(x + sx / length * step, 0, FlxG.width - 1);
			y = FlxMath.bound(y + sy / length * step, 0, FlxG.height - 1);
		}
		justPressed = click && !pressed;
		justReleased = !click && pressed;
		pressed = click;
		sprite.setPosition(x, y);
		hintTime -= elapsed;
		hint.visible = hintTime > 0;
		hint.setPosition(FlxMath.bound(x - hint.width / 2, 4, FlxG.width - hint.width - 4), y > FlxG.height - 90 ? y - 40 : y + 46);
	}

	/** Como FlxG.mouse.overlaps, con lo que mande ahora. */
	public function overlaps(spr:FlxSprite, cam:FlxCamera):Bool
	{
		if (!on) return FlxG.mouse.overlaps(spr, cam);
		point.x = (x - cam.x + 0.5 * cam.width * (cam.zoom - cam.initialZoom)) / cam.zoom + cam.scroll.x;
		point.y = (y - cam.y + 0.5 * cam.height * (cam.zoom - cam.initialZoom)) / cam.zoom + cam.scroll.y;
		return spr.overlapsPoint(point, true, cam);
	}

	public function destroy()
	{
		if (ownsMouse) FlxG.mouse.visible = objects.SpecialItems.needsMouse; // el Lemon se toca con el
		point.put();
	}
}
