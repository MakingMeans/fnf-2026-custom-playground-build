package objects;

import flixel.addons.display.FlxPieDial;
import flixel.text.FlxText.FlxTextBorderStyle;

/**
 * "Mantener para saltar" (16/12/2026, revisión del usuario): mientras se mantiene Esquivar (ESPACIO por defecto, la tecla
 * que tenga puesta el jugador; con `alsoAccept`, también ENTER) un círculo se va rellenando en la esquina de abajo a la
 * derecha, junto al texto "Hold SPACE to skip". Al llenarse (HOLD_TIME s) se esconde y, al final de ese fotograma, llama
 * a `onSkip` una sola vez. Al soltar, el círculo se vacía poco a poco. Con el juego en pausa no avanza (no se actualiza).
 *
 * Solo para cinemáticas que NO forman parte de la canción (vídeos o escenas de entrada antes de que suene). Uso:
 *   skip = new HoldToSkip(function() { ...saltar... }, camOther);
 *   add(skip);            // se actualiza solo; al acabar la cinemática: skip.finish() (o destroy)
 * `VideoSprite` lo lleva dentro para todos sus vídeos saltables (PlayState.startVideo con canSkip).
 */
class HoldToSkip extends FlxSpriteGroup
{
	public static inline final HOLD_TIME:Float = 1;
	static inline final RADIUS:Int = 22;

	public var onSkip:Void->Void;
	public var holdTime:Float = 0;
	public var done(default, null):Bool = false;
	/** Las acciones que cuentan como "mantener" ('dodge' y, con alsoAccept, 'accept'). */
	public var actions:Array<String>;
	/** Friday Night Dustin' (28/12/2026): sin tocarlo, el aviso se va al segundo y vuelve al mantener, como en el mod. Lo pide cada cancion. */
	public var fades:Bool = false;

	var ring:FlxPieDial;
	var dial:FlxPieDial;
	var label:FlxText;
	var shownTime:Float = 0;
	var idleTime:Float = 0;

	/**
	 * `dialX` y `dialY` (opcionales, 22/12/2026): la esquina de arriba a la izquierda del circulo, para ponerlo en otro sitio que la esquina de la ventana
	 * (el dialogo del danmaku lo pone en el campo, encima de su cuadro, para no pisar el panel de la derecha). Sin ellos, abajo a la derecha como siempre.
	 */
	public function new(?onSkip:Void->Void, ?camera:FlxCamera, alsoAccept:Bool = false, ?dialX:Float, ?dialY:Float)
	{
		super();
		this.onSkip = onSkip;
		actions = alsoAccept ? ['dodge', 'accept'] : ['dodge'];
		scrollFactor.set();
		cameras = [camera ?? FlxG.cameras.list[FlxG.cameras.list.length - 1]];

		var x:Float = dialX != null ? dialX : FlxG.width - RADIUS * 2 - 36;
		var y:Float = dialY != null ? dialY : FlxG.height - RADIUS * 2 - 30;
		// aro de fondo (siempre lleno y tenue) y el relleno encima
		ring = new FlxPieDial(x, y, RADIUS, FlxColor.WHITE, 40, true, 14);
		ring.replaceColor(FlxColor.BLACK, FlxColor.TRANSPARENT);
		ring.amount = 1;
		ring.alpha = 0.25;
		add(ring);
		dial = new FlxPieDial(x, y, RADIUS, FlxColor.WHITE, 40, true, 14);
		dial.replaceColor(FlxColor.BLACK, FlxColor.TRANSPARENT);
		dial.amount = 0;
		add(dial);

		label = new FlxText(0, 0, 0, 'Hold ${keyName()} to skip', 20);
		label.setFormat(Paths.font('vcr.ttf'), 20, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		label.borderSize = 2;
		label.x = x - label.width - 12;
		label.y = y + RADIUS - label.height / 2;
		add(label);
		updateLook();
	}

	/** El nombre de la primera tecla de Esquivar (o el botón del mando si se juega con él), en mayúsculas. */
	public static function keyName():String
	{
		var name:String = backend.InputFormatter.actionName('dodge');
		return name == '---' ? 'SPACE' : name.toUpperCase();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (done) return;
		shownTime += elapsed;

		var holding:Bool = false;
		// las primeras décimas no cuentan: la tecla con la que se entró a la canción no salta nada
		if (shownTime > 0.1) for (action in actions) if (Controls.instance.pressed(action)) holding = true;
		idleTime = holding ? 0 : idleTime + elapsed;
		if (holding)
			holdTime = Math.min(HOLD_TIME, holdTime + elapsed);
		else if (holdTime > 0)
			holdTime = Math.max(0, holdTime - elapsed * 1.5);
		updateLook();

		if (holdTime >= HOLD_TIME)
		{
			finish();
			// al final del fotograma: en onSkip se puede destruir el grupo que lo lleva (y este) sin romper su update
			FlxG.signals.postUpdate.addOnce(function() if (exists && onSkip != null) onSkip());
		}
	}

	function updateLook()
	{
		var amount:Float = holdTime / HOLD_TIME;
		dial.amount = Math.min(1, amount * 1.025);
		dial.visible = amount > 0.01;
		// el aviso se ve siempre algo apagado y se enciende al mantener
		label.alpha = ring.alpha = FlxMath.lerp(0.55, 1, amount);
		ring.alpha *= 0.45;
		if (!fades) return;
		var left:Float = FlxMath.bound(1 - (idleTime - 1) / 0.5, 0, 1);
		label.alpha *= left;
		ring.alpha *= left;
		dial.alpha = left;
	}

	/** La cinemática ya acabó (o se saltó): deja de escuchar y se esconde. */
	public function finish()
	{
		done = true;
		visible = false;
		active = false;
	}
}
