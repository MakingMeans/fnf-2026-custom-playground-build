package states.stages.objects;

import backend.CardLife;
import backend.ItemLife;
import backend.Items;

/**
 * Una vida propia en unidades (24/12/2026): los 12 HP de So Sorry y los 6 cartuchos de Shotgun Shell. Cada fallo gasta una y las rachas la devuelven;
 * sin ninguna se pierde. Dejar pasar una larga entera no gasta nada, como en el resto del juego (`PlayState.ignoredLong`, lo mira quien llama). La barra de vida de siempre se queda llena y no se ve.
 *  - Lo que se pierde pasa por la carta amarilla (`CardLife.lose`), y lo que se gana, por la verde. Un bloque amarillo devuelve `blockGives`.
 *  - Wind-up Key: un 25 % de unidades de mas al empezar (doradas), que no se recuperan.
 *  - `PlayState.ownScore` lleva las que quedan (mision 'own').
 */
@:access(states.PlayState)
class SongCounter
{
	public var left(default, null):Int;
	public var max:Int;
	/** Notas seguidas que devuelven una. */
	public var streak:Int = 0;
	public var blockGives:Int = 2;
	public var onLose:Int->Void;

	var play:PlayState;
	var icons:Array<FlxSprite> = [];
	var life:CardLife = new CardLife();
	/** Sunky's Cereal y Tarnished Oil: a la larga, lo mismo que en Ursed (una unidad cada 240 s o 660 aciertos repartidos entre las que hay). */
	var healing:ItemLife;
	var extra:Int = 0;
	var run:Int = 0;
	var shake:Float = 0;
	var homes:Array<Array<Float>> = [];
	var perRow:Int;
	/** Unidades que lleva cada dibujo (el cargador de Shotgun Shell, tres balas). */
	var perIcon:Int;
	/** Los dibujos de las unidades de siempre; los de detras son los dorados. */
	var normal:Int;

	/** `image`: dos dibujos al lado, lleno y vacio, de `size` x `high` px (o, con `perIcon` unidades en cada uno, de lleno a vacio). (x, y): la esquina. */
	public function new(play:PlayState, image:String, max:Int, x:Float, y:Float, size:Int, perRow:Int, ?high:Int, perIcon:Int = 1)
	{
		if (high == null) high = size;
		this.play = play;
		this.max = max;
		this.perRow = perRow;
		this.perIcon = perIcon;
		if (Items.count(Items.WIND_KEY) > 0) extra = Math.ceil(max * Items.WIND_SHARE);
		left = max + extra;
		healing = new ItemLife(240 / max, 660 / max);
		play.ownScore = left;
		play.ownLife = true;
		play.blockCounter = function(n:Int) gain(n * blockGives, true);
		play.saveCounter = function():Dynamic return left;
		play.loadCounter = function(v:Dynamic) play.ownScore = left = v;
		play.cutCounter = function()
		{
			play.ownScore = left = Math.ceil(left / 2);
			extra = Std.int(Math.max(0, Math.min(extra, left - max)));
			shake = 0.35;
		};
		play.itemRevive = function() play.ownScore = left = Math.ceil(max / 2);
		normal = Math.ceil(max / perIcon);
		for (i in 0...normal + Math.ceil(extra / perIcon))
		{
			var icon:FlxSprite = new FlxSprite().loadGraphic(Paths.image(image), true, size, high);
			icon.antialiasing = ClientPrefs.data.antialiasing;
			icon.cameras = [play.camHUD];
			icon.scrollFactor.set();
			icon.visible = !Curses.hudHidden();
			if (i >= normal) icon.color = 0xFFFFD24A;
			homes.push([x + (i % perRow) * (size + 4), y + Std.int(i / perRow) * (high + 4)]);
			icons.push(icon);
			play.add(icon);
		}
	}

	/** Fuera la barra de vida y los iconos: aqui no cuentan. */
	public function hideBar()
	{
		play.healthBar.visible = play.iconP1.visible = play.iconP2.visible = false;
		for (stage in play.stages)
			if (Std.isOfType(stage, states.stages.VocaloidVideoStage)) (cast stage : states.stages.VocaloidVideoStage).hud.hideBar();
	}

	/** Un fallo (o una nota mala, de `count`). */
	public function lose(count:Int = 1)
	{
		run = 0;
		var paid:Int = life.lose(count);
		while (paid > 0 && play.mushroomTakes(2 / max)) paid--; // Super Mushroom: un 25 % de las unidades
		if (paid <= 0) return;
		left = Std.int(Math.max(0, left - paid));
		extra = Std.int(Math.max(0, Math.min(extra, left - max)));
		play.ownScore = left;
		shake = 0.35;
		if (onLose != null) onLose(paid);
		checkEmpty();
	}

	/** Sin unidades se pierde. Tambien se mira en cada fotograma: si el Starman lo para, se pierde al acabarse; si lo para otro objeto, queda una. */
	function checkEmpty()
	{
		if (left > 0 || play.isDead || play.endingSong || play.practiceMode) return;
		play.health = 0;
		if (play.health > 0 && play.itemShield <= 0) play.ownScore = left = 1;
	}

	public function gain(count:Int = 1, free:Bool = false)
	{
		if (left >= max) return;
		left = Std.int(Math.min(max, left + (free ? count : life.gain(count))));
		play.ownScore = left;
		FlxG.sound.play(Paths.sound('mech/point_back'), 0.5);
	}

	/** Una nota buena: cuenta para la racha. */
	public function hit()
	{
		run++;
		if (healing.hit(left >= max) > 0) gain(1, true);
		if (streak < 1 || run % streak != 0) return;
		gain();
	}

	public function update(elapsed:Float)
	{
		if (play.paused) return;
		play.healthLoss = 0; // los fallos no tocan la barra escondida: se comian alli el Super Mushroom
		if (left > 0 && !play.isDead) play.health = 2; // la de siempre no cuenta: la vida son las unidades
		else checkEmpty();
		if (healing.update(elapsed, left >= max) > 0) gain(1, true);
		shake = Math.max(0, shake - elapsed);
		for (i => icon in icons)
		{
			var full:Int = Std.int(FlxMath.bound(i < normal ? Math.min(left, max) - i * perIcon : left - max - (i - normal) * perIcon, 0, perIcon));
			icon.animation.frameIndex = perIcon - full;
			if (i >= normal) icon.visible = full > 0 && !Curses.hudHidden();
			var low:Bool = left <= Math.max(1, Std.int(max / 4)) && full > 0;
			icon.setPosition(homes[i][0] + (shake > 0 ? FlxG.random.float(-4, 4) : 0), homes[i][1] + (low ? Math.sin(Conductor.songPosition / 70 + i) * 3 : 0));
		}
	}
}
