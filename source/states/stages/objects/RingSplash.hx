package states.stages.objects;

/**
 * El destello de la nota del medio al acertarla (30/12/2026, el usuario: el de las flechas de Vs Sonic.exe, en dorado): SpaceNotes y Triple Trouble.
 * Dibujo de tools/build_ring_splash.py. Con la opacidad que tengan puesta los de las demas flechas (OPTIONS).
 */
class RingSplash extends FlxSprite
{
	var ring:FlxSprite;

	/** `ring`: el receptor; el destello lo sigue. */
	public function new(ring:FlxSprite)
	{
		super();
		this.ring = ring;
		frames = Paths.getSparrowAtlas('ring_splash');
		animation.addByPrefix('splash', 'splash', 22, false);
		animation.finishCallback = function(_) visible = false;
		updateHitbox();
		antialiasing = ClientPrefs.data.antialiasing;
		cameras = ring.cameras;
		visible = false;
	}

	public function splash()
	{
		alpha = ClientPrefs.data.splashAlpha;
		if (alpha <= 0) return;
		visible = true;
		animation.play('splash', true);
		follow();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (visible) follow();
	}

	/** Al centro del dibujo del receptor, no de su caja: el de Triple Trouble lleva los margenes puestos a mano. */
	function follow()
		setPosition(ring.x - ring.offset.x + ring.origin.x + (ring.frameWidth / 2 - ring.origin.x) * ring.scale.x - width / 2,
			ring.y - ring.offset.y + ring.origin.y + (ring.frameHeight / 2 - ring.origin.y) * ring.scale.y - height / 2);
}
