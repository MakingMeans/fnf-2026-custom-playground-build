package objects.danmaku;

/**
 * Una particula de los efectos de Touhou 11 (27/12/2026): las hojas de arce, el aro que se abre y el humo en que se deshace cada bala. Vuela frenandose,
 * gira, cambia de tamano y se apaga; con `wait` espera antes de empezar. Se reciclan en un grupo activo.
 */
class DmFx extends FlxSprite
{
	var age:Float = 0;
	var life:Float = 1;
	var wait:Float = 0;
	var from:Float = 1;
	var to:Float = 1;
	var peak:Float = 1;
	var brake:Float = 0;

	/** La pone en (cx, cy) con su velocidad y su giro. El tamano va de `from` a `to` veces el del dibujo, y la opacidad de `alpha` a nada. */
	public function launch(cx:Float, cy:Float, vx:Float, vy:Float, life:Float, from:Float, to:Float, alpha:Float = 1, spin:Float = 0, drag:Float = 0, wait:Float = 0)
	{
		this.life = life;
		this.wait = wait;
		this.from = from;
		this.to = to;
		peak = alpha;
		brake = drag;
		age = 0;
		angle = 0;
		angularVelocity = spin;
		velocity.set(vx, vy);
		antialiasing = true;
		centerOrigin();
		offset.set(0, 0);
		setPosition(cx - frameWidth / 2, cy - frameHeight / 2);
		apply(0);
		visible = wait <= 0;
	}

	function apply(t:Float)
	{
		var k:Float = from + (to - from) * (1 - (1 - t) * (1 - t));
		scale.set(k, k);
		alpha = peak * (1 - t * t);
	}

	override function update(elapsed:Float)
	{
		if (wait > 0)
		{
			wait -= elapsed;
			if (wait > 0) return;
			visible = true;
		}
		super.update(elapsed);
		if (brake > 0)
		{
			var keep:Float = Math.max(0, 1 - brake * elapsed);
			velocity.set(velocity.x * keep, velocity.y * keep);
		}
		age += elapsed;
		if (age >= life) kill();
		else apply(age / life);
	}
}
