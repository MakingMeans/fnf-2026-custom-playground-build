package states.stages.objects;

import backend.InputFormatter;

/**
 * Dar cuerda (Lore, W13; 24/12/2026): cada cierto rato hay que pulsar ESPACIO unas cuantas veces antes de que se acabe el tiempo. Si no se llega, quita
 * vida. La llave gira con cada pulsacion y el circulo de alrededor es lo que queda.
 *  - Las que no se llegan van a `PlayState.attackHits` (mision 'dodge'). Carta y bloque cafe y Task Manager: se da sola, y
 *    no cuenta como fallada. Cat Ears: medio segundo mas.
 */
@:access(states.PlayState)
class MashPhase
{
	public var presses:Int = 7;
	public var seconds:Float = 2.6;
	public var damage:Float = 0.5;
	public var onDone:Bool->Void;
	/** El sonido de cada pulsacion. */
	public var clickSound:String = 'mech/wind';

	var play:PlayState;
	var times:Array<Float>;
	var next:Int = 0;
	var active:Bool = false;
	/** Cuanto se ve: crece al salir y se encoge al irse (30/12/2026). */
	var shown:Float = 0;
	var time:Float = 0;
	var hits:Int = 0;
	var key:FlxSprite;
	var help:FlxText;
	var bar:FlxSprite;
	var back:FlxSprite;
	var bot:Float = 0;
	var spin:Float = 0;
	var word:String;
	static var noDodge:Bool = Sys.args().contains('-nododge');

	public function new(play:PlayState, times:Array<Float>, image:String, word:String)
	{
		this.play = play;
		this.times = times;
		this.word = word;
		if (PlayState.startOnTime > 0) while (next < times.length && times[next] < PlayState.startOnTime + 400) next++; // empezando a mitad, los de antes no salen
		play.attackHits = Std.int(Math.max(0, play.attackHits));
		Paths.sound(clickSound);
		key = sprite(new FlxSprite().loadGraphic(Paths.image(image)));
		key.screenCenter(X);
		key.y = 236;
		back = sprite(new FlxSprite().makeGraphic(1, 1, 0xCC101018));
		back.scale.set(328, 26);
		back.updateHitbox();
		back.screenCenter(X);
		back.y = key.y + key.height + 12;
		bar = sprite(new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE));
		help = new FlxText(0, back.y + 34, FlxG.width, '', 34);
		help.setFormat(Paths.font('vcr.ttf'), 34, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		help.borderSize = 3;
		help.cameras = [play.camOther];
		help.scrollFactor.set();
		help.visible = false;
		play.add(help);
	}

	function sprite(spr:FlxSprite):FlxSprite
	{
		spr.cameras = [play.camOther];
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.visible = false;
		play.add(spr);
		return spr;
	}

	public function update(elapsed:Float)
	{
		if (play.paused) return;
		appear(elapsed);
		if (play.isDead || play.endingSong)
		{
			show(false);
			return;
		}
		var pos:Float = Conductor.songPosition;
		if (!active)
		{
			while (next < times.length && pos > times[next] + 900) next++;
			if (next >= times.length || !play.startedCountdown || pos < times[next] - play.warnAhead() * 1000) return;
			next++;
			hits = 0;
			time = bot = spin = 0;
			show(true);
			FlxG.sound.play(Paths.sound('qt/alert'), 0.6);
		}
		time += elapsed * play.playbackRate;
		var all:Float = seconds + play.warnAhead();
		var pressed:Bool = false;
		if (play.autoMechanics)
		{
			bot += elapsed * 5;
			if (bot >= 1 && !noDodge)
			{
				bot = 0;
				pressed = true;
			}
		}
		else pressed = Controls.instance.justPressed('dodge') && !play.lockAte;
		if (pressed)
		{
			hits++;
			spin += 60;
			FlxG.sound.play(Paths.sound(clickSound), 0.7);
		}
		key.angle += (spin - key.angle) * Math.min(1, elapsed * 16);
		bar.scale.set(Math.max(1, 320 * (1 - time / all)), 18);
		bar.updateHitbox();
		bar.setPosition(back.x + 4, back.y + 4);
		bar.color = FlxColor.interpolate(0xFFFF4040, 0xFFFFD24A, 1 - time / all);
		help.text = '$word  [${InputFormatter.actionName("dodge").toUpperCase()}] x ${Std.int(Math.max(0, presses - hits))}';
		if (hits >= presses) finish(true);
		else if (time > 0.4 && play.autoDodge()) finish(true);
		else if (time >= all) finish(false);
	}

	function show(on:Bool)
	{
		active = on;
		if (on) key.angle = 0;
	}

	function appear(elapsed:Float)
	{
		shown = objects.SoftShow.step(shown, active, elapsed, 0.2);
		for (spr in [key, back, bar, help])
		{
			spr.visible = shown > 0;
			spr.alpha = shown;
		}
		var size:Float = objects.SoftShow.pop(shown);
		key.scale.set(size, size);
	}

	function finish(good:Bool)
	{
		show(false);
		if (!good)
		{
			play.attackHits++;
			var after:Float = play.health - damage * play.healthLoss;
			play.health = next <= 1 ? Math.max(Math.min(play.health, 0.2), after) : after; // la primera ensena: no mata
			play.camGame.shake(0.01, 0.25);
		}
		if (onDone != null) onDone(good);
	}
}
