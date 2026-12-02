package states.stages.objects;

import flixel.graphics.frames.FlxFrame;

typedef GorefieldTrailRecord =
{
	var x:Float;
	var y:Float;
	var frame:FlxFrame;
	var flipX:Bool;
	var flipY:Bool;
	var angle:Float;
	var originX:Float;
	var originY:Float;
	var scaleX:Float;
	var scaleY:Float;
}

/**
 * Estela de un personaje (17/11/2026): el FlxTrail que usa Gorefield (Mondaylovania; tambien Cataclysm). Solo para
 * personajes Sparrow (un atlas de Animate no tiene `frames` que copiar). El del mod es
 * el de flixel-addons con `beforeCache`/`afterCache`, que nuestro flixel-addons 3.2.2 no tiene: aqui va uno pequeno
 * que hace lo mismo que se ve.
 *
 * Como FlxTrail: cada `delay` fotogramas (a 60 FPS; aqui por tiempo, para que no corra mas a 144 FPS) apunta donde
 * esta el personaje, su fotograma, volteo, angulo y escala, y los `length` sprites de la estela muestran las ultimas
 * posiciones (el 0, la mas reciente). El sprite i empieza con transparencia `alpha - i * diff` (si sale <= 0 no se ve).
 * El escenario puede cambiar despues `members[i].alpha`, `.color` y `.scale` (Mondaylovania los colorea segun la
 * animacion y les hace latir la escala): la escala solo la pone la estela al apuntar una posicion nueva.
 *
 * `beforeCache`/`afterCache` del mod (Character.beforeTrailCache) volteaban dos veces a los personajes con offsets de
 * jugador del lado contrario: aqui no hace falta, se copia lo que se dibuja (x - offset, fotograma, volteo, origen).
 */
class GorefieldTrail extends FlxTypedGroup<FlxSprite>
{
	public var target:FlxSprite;
	/** Fotogramas (a 60 FPS) entre una posicion apuntada y la siguiente. */
	public var delay:Float;
	/** Tras apuntar una posicion nueva (el afterCache de FlxTrail: Cataclysm hace temblar la mas reciente). */
	public var onRecord:GorefieldTrail->Void = null;

	var timer:Float = 0;
	var records:Array<GorefieldTrailRecord> = [];

	public function new(target:FlxSprite, length:Int = 6, delay:Float = 16, alpha:Float = 0.3, diff:Float = 0.069)
	{
		super();
		this.target = target;
		this.delay = delay;
		var transparency:Float = alpha;
		for (i in 0...length)
		{
			var spr:FlxSprite = new FlxSprite();
			spr.frames = target.frames;
			spr.antialiasing = target.antialiasing;
			spr.scrollFactor.copyFrom(target.scrollFactor);
			spr.alpha = transparency; // flixel la deja entre 0 y 1: las de alpha <= 0 no se ven (FlxTrail las mataba)
			transparency -= diff;
			spr.exists = false; // hasta que haya una posicion apuntada
			add(spr);
		}
	}

	override function update(elapsed:Float)
	{
		timer += elapsed;
		var period:Float = delay / 60;
		if (timer >= period && target != null && target.frame != null)
		{
			timer = period > 0 ? timer % period : 0;
			record();
		}
		super.update(elapsed);
	}

	function record()
	{
		var rec:GorefieldTrailRecord = null;
		if (records.length >= members.length) rec = records.pop();
		else rec = {x: 0.0, y: 0.0, frame: null, flipX: false, flipY: false, angle: 0.0, originX: 0.0, originY: 0.0, scaleX: 1.0, scaleY: 1.0};
		rec.x = target.x - target.offset.x;
		rec.y = target.y - target.offset.y;
		rec.frame = target.frame;
		rec.flipX = target.flipX;
		rec.flipY = target.flipY;
		rec.angle = target.angle;
		rec.originX = target.origin.x;
		rec.originY = target.origin.y;
		rec.scaleX = target.scale.x;
		rec.scaleY = target.scale.y;
		records.unshift(rec);

		for (i => rec in records)
		{
			var spr:FlxSprite = members[i];
			if (spr == null) continue;
			if (spr.frames != target.frames) spr.frames = target.frames; // cambio de personaje o de atlas
			spr.frame = rec.frame;
			spr.offset.set(0, 0);
			spr.setPosition(rec.x, rec.y);
			spr.flipX = rec.flipX;
			spr.flipY = rec.flipY;
			spr.angle = rec.angle;
			spr.origin.set(rec.originX, rec.originY);
			spr.scale.set(rec.scaleX, rec.scaleY);
			spr.exists = true;
		}
		if (onRecord != null) onRecord(this);
	}

	/** Borra las posiciones apuntadas (la estela vuelve a crecer desde el personaje). */
	public function resetTrail()
	{
		records = [];
		timer = 0;
		for (spr in members) if (spr != null) spr.exists = false;
	}

	override function destroy()
	{
		target = null;
		onRecord = null;
		records = null;
		super.destroy();
	}
}
