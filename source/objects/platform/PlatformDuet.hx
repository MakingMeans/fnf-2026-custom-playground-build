package objects.platform;

import backend.Raymond;
import states.PlatformState;

/** Una frase de una conversacion entre Raymond y MariSAD; `who`, 'raymond' o 'marisad'. */
typedef DuetLine =
{
	var who:String;
	var line:RaymondLine;
}

/**
 * Lo que se dicen Raymond y MariSAD en los niveles de plataformas (el, 28/12/2026: «mas interacciones entre Raymond y MariSAD»; docs/specs/platforming.md).
 * Los textos, en `data/raymond/duet.json`, y se cambian en `dialogos.bat`: cada frase, `[quien, cara, texto, tono, postura]`. Las de la pelea tienen varias versiones y salen por turnos.
 */
@:access(states.PlatformState)
class PlatformDuet
{
	static inline final HERS:String = 'marisad';

	/** La version que toca de cada una. */
	static var turns:Map<String, Int> = [];

	public static function read(key:String):Array<DuetLine>
	{
		var all:Array<Dynamic> = Reflect.field(haxe.Json.parse(Paths.getTextFromFile('data/raymond/duet.json')), key);
		if (all == null || all.length < 1) return [];
		var first:Array<Dynamic> = all[0];
		if (Std.isOfType(first[0], Array))
		{
			var turn:Int = turns.exists(key) ? turns.get(key) : FlxG.random.int(0, all.length - 1);
			turns.set(key, turn + 1);
			all = all[turn % all.length];
		}
		return [for (one in all) {who: one[0], line: Raymond.read([(one : Array<Dynamic>).slice(1)])[0]}];
	}

	public static inline function isHers(line:DuetLine):Bool
		return line.who == HERS;

	/** La conversacion entera, en el cuadro de dialogo: cada una con su nombre, su voz y sus posturas. `alone`: pasa sola, tantos segundos por frase. */
	public static function play(state:PlatformState, key:String, raymond:FlxSprite, marisad:FlxSprite, then:Void->Void, alone:Float = 0)
	{
		var left:Array<DuetLine> = read(key);
		function next()
		{
			if (left.length < 1)
			{
				if (alone > 0) state.speakAlone = 0;
				then();
				return;
			}
			var hers:Bool = isHers(left[0]), said:Array<RaymondLine> = [];
			while (left.length > 0 && isHers(left[0]) == hers) said.push(left.shift().line);
			state.speakAlone = alone;
			state.speak(said, next, hers ? marisad : raymond);
			if (!hers) return;
			state.talk.setName(PlatformRace.NAME, PlatformRace.COLOR);
			state.talk.samples = PlatformRace.VOICE;
		}
		next();
	}
}
