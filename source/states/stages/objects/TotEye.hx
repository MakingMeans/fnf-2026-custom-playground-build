package states.stages.objects;

/**
 * Un ojo de Trick or Trouble (Bikini Horrors; `eyes.hx` del mod): el atlas `trick-or-trouble/hud/dumped_eye` o `horror_eye` con las animaciones
 * `idle` (cerrado), `open` (abre y pasa solo a `look`), `look` (mira, en bucle) y `close`. Sacado de TrickOrTroubleStage el 22/12/2026 para
 * que lo use tambien Bird Brain (punto 16 de PLAN_CORRECCIONES_W1_W3.md): se ve exactamente igual en las dos.
 */
class TotEye extends FlxSprite
{
	public function new(key:String, x:Float, y:Float, scale:Float, cam:FlxCamera)
	{
		super(x, y);
		frames = Paths.getSparrowAtlas(key);
		animation.addByPrefix('idle', 'idle', 24, true);
		animation.addByPrefix('open', 'open', 24, false);
		animation.addByPrefix('look', 'look', 24, true);
		animation.addByPrefix('close', 'close', 24, false);
		animation.finishCallback = function(name:String) if (name == 'open') animation.play('look', true);
		this.scale.set(scale, scale);
		updateHitbox();
		animation.play('idle');
		antialiasing = ClientPrefs.data.antialiasing;
		cameras = [cam];
	}
}
