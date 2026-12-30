package states.stages.objects;

/**
 * Monika borra una de tus flechas (Your Demise, W4; 23/12/2026): la flecha del receptor desaparece 8 segundos y las notas siguen llegando
 * por su carril. Sale una linea de consola con el archivo que borra. Con la carta o el bloque verde no pasa (y si ya habia una borrada,
 * vuelve). Los momentos y los carriles son siempre los mismos: al empezar un turno del jugador.
 */
@:access(states.PlayState)
class ArrowEraser
{
	static inline final LASTS:Float = 8;
	static final FILES:Array<String> = ['left', 'down', 'up', 'right'];

	var play:PlayState;
	/** [segundo, carril] */
	var list:Array<Array<Float>>;
	var line:FlxText;
	var lineTime:Float = 0;
	var gone:Int = -1;

	public function new(play:PlayState, list:Array<Array<Float>>)
	{
		this.play = play;
		this.list = list;
		line = new FlxText(0, 0, 0, '', 24);
		line.setFormat(Paths.font('vcr.ttf'), 24, 0xFF7CFF8A, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		line.borderSize = 2;
		line.cameras = [play.camHUD];
		line.visible = false;
		play.add(line);
	}

	public function update(elapsed:Float)
	{
		var strums = play.playerStrums.members;
		if (strums.length < 4 || play.paused) return;
		var pos:Float = Conductor.songPosition / 1000;
		var lane:Int = -1;
		if (!play.distractionsHidden() && !play.endingSong)
			for (item in list)
				if (pos >= item[0] && pos < item[0] + LASTS) lane = Std.int(item[1]);
		if (lane != gone)
		{
			if (gone >= 0) strums[gone].visible = true;
			gone = lane;
			lineTime = lane >= 0 ? 2.4 : 0;
			if (lane >= 0)
			{
				FlxG.sound.play(Paths.sound('badnoise1'), 0.4);
				line.text = code = 'os.remove("arrows/${FILES[lane]}.chr")';
				line.setPosition(Math.min(strums[lane].x - 40, FlxG.width - line.width - 16), ClientPrefs.data.downScroll ? strums[lane].y - 46 : strums[lane].y + strums[lane].height + 10);
			}
		}
		// al irse parpadea como un fallo de imagen; en el ultimo segundo empieza a volver
		if (gone >= 0)
		{
			var flicker:Bool = false;
			for (item in list)
			{
				var t:Float = pos - item[0];
				if (t >= 0 && t < LASTS) flicker = (t < 0.35 || t > LASTS - 0.5) && Math.floor(t * 24) % 2 == 0;
			}
			strums[gone].visible = flicker;
		}
		lineTime -= elapsed;
		line.visible = lineTime > 0 && Math.floor(lineTime * 10) != 21;
		if (!line.visible) return;
		// se teclea y se apaga
		var typed:String = code.substr(0, Std.int((2.4 - lineTime) * 60));
		if (line.text != typed) line.text = typed;
		line.alpha = Math.min(1, lineTime / 0.25);
	}

	var code:String = '';
}
