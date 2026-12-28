package objects.platform;

/**
 * El borde de color alrededor de BF mientras tiene un salto en el aire guardado, el del cristal (el, 27/12/2026): su propio cuadro, tenido de un solo color y
 * dibujado cuatro veces, un pixel suyo hacia cada lado, detras de el. Sigue su silueta en cualquier pose, sin dibujo nuevo. Antes BF se tenia de verde.
 */
class PlatformRim extends FlxSprite
{
	static final SIDES:Array<Array<Int>> = [[-1, 0], [1, 0], [0, -1], [0, 1]];
	/** Late entre estos dos verdes, los del cristal. */
	static inline final DEEP:FlxColor = 0xFF38E860;
	static inline final PALE:FlxColor = 0xFFC0FFC8;

	final of:FlxSprite;

	public function new(of:FlxSprite)
	{
		super();
		this.of = of;
		frames = of.frames;
		antialiasing = false;
		visible = false;
	}

	/** `time`: los segundos que lleva el nivel. */
	public function beat(time:Float)
	{
		var color:FlxColor = FlxColor.interpolate(DEEP, PALE, 0.5 + 0.5 * Math.sin(time * 9));
		setColorTransform(0, 0, 0, 1, color.red, color.green, color.blue, 0);
	}

	override function draw()
	{
		if (!of.visible || of.alpha < 1) return; // parpadeando tras un golpe, sin borde: si no, el golpe no se ve
		frame = of.frame;
		flipX = of.flipX;
		offset.copyFrom(of.offset);
		for (side in SIDES)
		{
			setPosition(of.x + side[0], of.y + side[1]);
			super.draw();
		}
	}
}
