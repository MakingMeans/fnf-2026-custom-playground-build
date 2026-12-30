package states.stages.objects;

import backend.InputFormatter;

/**
 * Avisos a los que hay que contestar con ESPACIO antes de que se acabe el tiempo (24/12/2026): esconderse del ojo de Monitoring y rebatir las
 * mentiras de Blackened. A diferencia de los ataques que llegan volando (SpaceAttacks), aqui vale pulsar en cualquier momento mientras dura.
 *  - Lo que se ve lo pone el escenario: `onShow`, `onSafe`, `onFail` (con el numero del aviso) y `left`, lo que queda, de 1 a 0.
 *  - No contestar quita `damage` y cuenta en `PlayState.attackHits` (mision 'dodge') o en `spaceMisses` (mision 'space'), segun `asSpace`.
 *  - Carta cafe y Task Manager: contestan solos, pero la mision los cuenta como fallados. El bloque cafe, no. Cat Ears: medio segundo mas.
 * El bot contesta solo (con -nododge, no).
 */
@:access(states.PlayState)
class SpaceCues
{
	/** Lo que hay para contestar, en segundos. */
	public var window:Float = 1.3;
	public var damage:Float = 0.4;
	public var onShow:Int->Void;
	public var onSafe:Int->Void;
	public var onFail:Int->Void;
	/** Los primeros dicen la tecla. */
	public var teach:Int = 2;
	public var current(default, null):Int = -1;
	public var left(default, null):Float = 0;

	var play:PlayState;
	var times:Array<Float>;
	var asSpace:Bool;
	var next:Int = 0;
	var time:Float = 0;
	var help:FlxText;
	var helpOn:Bool = false;
	var helpShown:Float = 0;
	static var noDodge:Bool = Sys.args().contains('-nododge');

	/** `times`: cuando sale cada aviso, en ms de cancion. `prompt`: lo que dice la ayuda, en `song_prompts` (PRESS [SPACE] TO ...). */
	public function new(play:PlayState, times:Array<Float>, prompt:Int, helpY:Float, asSpace:Bool = false)
	{
		this.play = play;
		this.times = times;
		this.asSpace = asSpace;
		if (PlayState.startOnTime > 0) while (next < times.length && times[next] < PlayState.startOnTime + 400) next++; // empezando a mitad, los de antes no salen
		if (asSpace) play.spaceMisses = 0;
		else play.attackHits = Std.int(Math.max(0, play.attackHits));
		Paths.sound('qt/alert');
		help = new FlxText(0, helpY, FlxG.width, backend.GameLines.at('song_prompts', prompt, ['KEY' => InputFormatter.actionName('dodge').toUpperCase()]), 34);
		help.setFormat(Paths.font('vcr.ttf'), 34, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		help.borderSize = 3;
		help.cameras = [play.camOther];
		help.scrollFactor.set();
		help.visible = false;
		play.add(help);
	}

	public function update(elapsed:Float)
	{
		if (play.paused) return;
		helpShown = objects.SoftShow.step(helpShown, helpOn, elapsed, 0.15);
		help.visible = helpShown > 0;
		help.alpha = helpShown * (0.7 + 0.3 * Math.sin(time * 14));
		if (play.isDead || play.endingSong)
		{
			helpOn = false;
			current = -1;
			return;
		}
		var pos:Float = Conductor.songPosition;
		if (current < 0)
		{
			while (next < times.length && pos > times[next] + 900) next++; // empezar a mitad
			if (next >= times.length || !play.startedCountdown || pos < times[next] - play.warnAhead() * 1000) return;
			current = next++;
			time = 0;
			left = 1;
			helpOn = current < teach;
			FlxG.sound.play(Paths.sound('qt/alert'), 0.7);
			if (onShow != null) onShow(current);
			return;
		}
		time += elapsed * play.playbackRate;
		var all:Float = window + play.warnAhead();
		left = Math.max(0, 1 - time / all);
		var pressed:Bool = play.autoMechanics ? (!noDodge && time > 0.35) : (Controls.instance.justPressed('dodge') && !play.lockAte);
		if (pressed) finish(true);
		else if (time > 0.25 && play.autoDodge()) finish(true);
		else if (time >= all) finish(false);
	}

	function count()
	{
		if (asSpace) play.spaceMisses++;
		else play.attackHits++;
	}

	function finish(safe:Bool)
	{
		var i:Int = current;
		current = -1;
		helpOn = false;
		if (safe)
		{
			if (onSafe != null) onSafe(i);
			return;
		}
		count();
		var after:Float = play.health - damage * play.healthLoss;
		play.health = i < teach ? Math.max(Math.min(play.health, 0.2), after) : after; // los que ensenan la tecla no matan
		play.camGame.shake(0.008, 0.2);
		if (onFail != null) onFail(i);
	}
}
