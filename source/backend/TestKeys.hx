package backend;

import states.PlayState;

/**
 * PROVISIONAL (el usuario, 27/12/2026): cinco teclas para que pruebe las canciones, tambien en la release. Al acabar el juego se quitan: este archivo y donde
 * PlayState, OverworldState y OverworldData nombran `TestKeys`.
 *  - Ctrl+R: game over al momento, aunque algo salve la vida o no se pueda morir.
 *  - Ctrl+T: el bot, encendido o apagado. La cancion cuenta como jugada por el (nodo, estrellas, EXP), para avanzar por el mapa; no guarda record ni da los
 *    logros de tocar bien, que no se podrian recuperar.
 *  - Ctrl+Y: mas rapido: x1,5, x2, x3 y otra vez normal.
 *  - Ctrl+U: gana la cancion al momento, sin estrellas (solo las de «superala»).
 *  - Ctrl+I: la gana con todas las estrellas del nodo, tambien las del danmaku, las plataformas y Raymond.
 *    Con dos canciones seguidas (Fate - Gotta Go) se gana la que suena; vale la ultima tecla pulsada para las dos.
 * Lo que hay puesto se lee abajo a la derecha.
 */
@:access(states.PlayState)
class TestKeys
{
	static final SPEEDS:Array<Float> = [1, 1.5, 2, 3];

	/** En esta cancion ha tocado el bot, aunque sea un rato: lo que acierta suma, pero no hay record. */
	public static var used(default, null):Bool = false;
	/** El game over de Ctrl+R, que no se para ante nada. */
	public static var killing(default, null):Bool = false;

	/** La cancion (o la primera de las dos del nodo) se ha ganado con Ctrl+U. */
	public static var plainWin(default, null):Bool = false;
	/** O con Ctrl+I: todas las estrellas. */
	public static var fullWin(default, null):Bool = false;

	static var label:FlxText;
	#if debug static var asked:Array<String>; #end

	public static function startSong()
	{
		used = killing = false;
		#if debug if (Sys.args().contains('-botcounts')) used = true; #end // -botcounts: lo del bot suma puntos y precision (docs/guides/testing.md)
		if (!states.OverworldState.onSecondSong()) plainWin = fullWin = false;
		label = null;
	}

	public static function update(play:PlayState)
	{
		if (play.endingSong || play.isDead) return;
		var bot:Bool = FlxG.keys.justPressed.T, fast:Bool = FlxG.keys.justPressed.Y, die:Bool = FlxG.keys.justPressed.R;
		var win:Bool = FlxG.keys.justPressed.U, full:Bool = FlxG.keys.justPressed.I;
		if (!FlxG.keys.pressed.CONTROL) bot = fast = die = win = full = false;
		#if debug
		// -testkeys <T@8,Y@10,R@14>: como si se pulsaran en ese segundo de la cancion, para probarlas sin teclado
		if (asked == null) asked = Sys.args().indexOf('-testkeys') < 0 ? [] : Sys.args()[Sys.args().indexOf('-testkeys') + 1].split(',');
		if (asked.length > 0 && !play.startingSong && Conductor.songPosition >= Std.parseFloat(asked[0].split('@')[1]) * 1000)
		{
			var key:String = asked.shift().charAt(0);
			bot = key == 'T';
			fast = key == 'Y';
			die = key == 'R';
			win = key == 'U';
			full = key == 'I';
		}
		#end
		if (bot)
		{
			play.cpuControlled = !play.cpuControlled;
			play.botplaySine = 0;
			used = used || play.cpuControlled;
			tell(play);
		}
		else if (fast && !play.startingSong)
		{
			var next:Null<Float> = Lambda.find(SPEEDS, speed -> speed > play.playbackRate + 0.01);
			play.playbackRate = next ?? 1;
			tell(play);
		}
		else if (die && !play.startingSong)
		{
			killing = true;
			play.health = 0;
			play.doDeathCheck();
			killing = false;
		}
		else if ((win || full) && !play.startingSong && FlxG.sound.music != null)
		{
			used = true; // sin record, como el bot
			plainWin = win;
			fullWin = full;
			play.KillNotes();
			FlxG.sound.music.onComplete = null; // sigue sonando a cero: que no la acabe otra vez
			play.finishSong(true);
		}
	}

	static function tell(play:PlayState)
	{
		if (label == null)
		{
			label = new FlxText(0, FlxG.height - 34, FlxG.width - 12, '', 22);
			label.setFormat(Paths.font('vcr.ttf'), 22, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			label.scrollFactor.set();
			label.cameras = [play.camOther];
			play.add(label);
		}
		var parts:Array<String> = [];
		if (play.playbackRate != 1) parts.push('x${play.playbackRate}');
		if (play.cpuControlled) parts.push('BOT');
		label.text = parts.join(' ');
	}
}
