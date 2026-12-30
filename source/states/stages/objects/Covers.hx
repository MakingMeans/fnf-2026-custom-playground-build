package states.stages.objects;

/**
 * Cosas que cruzan por encima de las notas que llegan y tapan una parte un rato (24/12/2026): las nubes de It's Complicated, los trozos de lasana de
 * Cataclysm, las burbujas de chat, los ojos de Markov, las interferencias de Unbeatable. Cada escenario dice que sale, cuando y por donde (`spawn`).
 * Con la carta o el bloque verde no sale ninguna, y las que haya se van (`PlayState.distractionsHidden`). No tapan nunca las receptoras del todo:
 * van por el tramo por donde llegan las notas (`laneX`, `laneY`).
 */
@:access(states.PlayState)
class Covers
{
	var play:PlayState;
	var list:Array<Cover> = [];
	var free:Array<FlxSprite> = [];

	public function new(play:PlayState)
		this.play = play;

	/** El centro de tus cuatro flechas. */
	public function laneX():Float
	{
		var strums = play.playerStrums.members;
		return (strums[0].x + strums[3].x + strums[3].width) / 2;
	}

	/** El punto por donde llegan las notas a `distance` px de la receptora (arriba o abajo segun el scroll). */
	public function laneY(distance:Float):Float
	{
		var strum = play.playerStrums.members[0];
		return strum.y + strum.height / 2 + (ClientPrefs.data.downScroll ? -distance : distance);
	}

	/**
	 * Saca una: el centro va de (x0, y0) a (x1, y1) en `life` segundos. `fade`: lo que tarda en aparecer y en irse; `pop`: aparece creciendo.
	 * Devuelve el sprite (o null si la verde no la deja salir).
	 */
	public function spawn(image:String, x0:Float, y0:Float, x1:Float, y1:Float, life:Float, ?opt:CoverOptions):FlxSprite
	{
		if (play.distractionsHidden() || play.isDead || play.endingSong) return null;
		if (opt == null) opt = {};
		var spr:FlxSprite = free.length > 0 ? free.pop() : new FlxSprite();
		if (opt.anim != null) // un atlas: se ve una vez, y se queda en el ultimo fotograma
		{
			spr.frames = Paths.getSparrowAtlas(image);
			spr.animation.addByPrefix('loop', opt.anim, opt.fps != null ? opt.fps : 24, false);
			spr.animation.play('loop', true);
		}
		else spr.loadGraphic(Paths.image(image));
		if (opt.frames != null && opt.frames > 1)
		{
			spr.loadGraphic(Paths.image(image), true, Std.int(spr.graphic.width / opt.frames), spr.graphic.height);
			spr.animation.add('loop', [for (i in 0...opt.frames) i], opt.fps != null ? opt.fps : 10, true);
			spr.animation.play('loop');
		}
		var scale:Float = opt.scale != null ? opt.scale : 1;
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		spr.angle = opt.angle != null ? opt.angle : 0;
		spr.flipX = opt.flip == true;
		spr.color = opt.color != null ? opt.color : FlxColor.WHITE;
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set();
		spr.cameras = [play.camOther];
		spr.alpha = 0.001;
		spr.visible = true;
		play.add(spr);
		list.push({
			spr: spr, x0: x0, y0: y0, x1: x1, y1: y1, life: life, time: 0, scale: scale, fade: opt.fade != null ? opt.fade : 0.4,
			alpha: opt.alpha != null ? opt.alpha : 1, pop: opt.pop == true, sway: opt.sway != null ? opt.sway : 0, spin: opt.spin != null ? opt.spin : 0
		});
		return spr;
	}

	public var count(get, never):Int;
	inline function get_count():Int return list.length;

	public function update(elapsed:Float)
	{
		if (play.paused) return;
		var off:Bool = play.distractionsHidden() || play.isDead || play.endingSong;
		var i:Int = list.length;
		while (i-- > 0)
		{
			var c:Cover = list[i];
			c.time += elapsed * play.playbackRate;
			if (off) c.life = Math.min(c.life, c.time + 0.15);
			if (c.time >= c.life)
			{
				list.splice(i, 1);
				play.remove(c.spr, true);
				c.spr.visible = false;
				free.push(c.spr);
				continue;
			}
			var k:Float = c.time / c.life;
			var show:Float = Math.min(1, Math.min(c.time / c.fade, (c.life - c.time) / c.fade));
			c.spr.alpha = Math.max(0.001, c.alpha * show);
			var size:Float = c.scale;
			if (c.pop) size *= c.time < c.fade ? FlxEase.backOut(c.time / c.fade) : 0.6 + 0.4 * Math.min(1, (c.life - c.time) / c.fade); // crece al salir y encoge al irse
			c.spr.scale.set(size, size);
			c.spr.angle += c.spin * elapsed;
			c.spr.setPosition(c.x0 + (c.x1 - c.x0) * k - c.spr.width / 2, c.y0 + (c.y1 - c.y0) * k + Math.sin(c.time * 2.1) * c.sway - c.spr.height / 2);
		}
	}

	/** Fuera todo ya. */
	public function clear()
		for (c in list) c.life = Math.min(c.life, c.time + 0.15);

	public function destroy()
	{
		for (spr in free) spr.destroy();
		free = [];
		list = [];
	}
}

typedef CoverOptions =
{
	?scale:Float,
	?angle:Float,
	?fade:Float,
	?alpha:Float,
	?pop:Bool,
	?sway:Float,
	?spin:Float,
	?flip:Bool,
	?frames:Int,
	?fps:Int,
	/** El prefijo de su animacion, si `image` es un atlas. */
	?anim:String,
	?color:FlxColor
}

private typedef Cover =
{
	var spr:FlxSprite;
	var x0:Float;
	var y0:Float;
	var x1:Float;
	var y1:Float;
	var life:Float;
	var time:Float;
	var scale:Float;
	var fade:Float;
	var alpha:Float;
	var pop:Bool;
	var sway:Float;
	var spin:Float;
}
