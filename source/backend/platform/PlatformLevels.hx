package backend.platform;

import backend.platform.PlatformWorld.PlatformFile;

/** Que nivel de plataformas toca en cada sitio y cuales se han pasado (25/12/2026, docs/specs/platforming.md). Los niveles: data/platform/, de tools/build_platform_levels.py. */
class PlatformLevels
{
	/** Color del interruptor -> nivel. */
	static final SWITCHES:Map<String, String> = ['yellow' => 'w1', 'green' => 'w2', 'red' => 'w4', 'blue' => 'w5', 'orange' => 'w8', 'purple' => 'w9', 'brown' => 'w10',
		'black' => 'wl'];
	/** Los castillos amarillos de los key items: hasta pasar su nivel no se llega a la cancion. */
	static final CASTLES:Array<{world:String, node:String, level:String}> = [
		{world: 'world1x', node: 'x1-4', level: 'uprising'},
		{world: 'world2x', node: 'castillo', level: 'cataclysm'},
		{world: 'world3x', node: 'castillo', level: 'chaos'},
		{world: 'worldl', node: 'castillo', level: 'hakurei'}
	];

	/** En las pruebas no se toca la partida. */
	static var testDone:Array<String> = [];
	static var testSeen:Array<String> = [];

	public static function ofSwitch(card:String):String
		return SWITCHES.get(card);

	/** El nivel que hay que pasar antes de ese castillo, o null si no tiene o ya esta pasado (o el castillo ya se habia ganado). */
	public static function pending(world:String, node:String):String
	{
		for (castle in CASTLES)
			if (castle.world == world && castle.node == node) return done(castle.level) || OverworldData.isCompleted(world, node) ? null : castle.level;
		return null;
	}

	/** Todos, en el orden de la pantalla PLATFORMING del menu principal: los de los interruptores, por mundos, y los de los castillos. */
	public static function all():Array<String>
		return ['w1', 'w2', 'w4', 'w5', 'w8', 'w9', 'w10', 'wl'].concat(castles());

	/** El color de su interruptor, o null si es el de un castillo. */
	public static function switchOf(level:String):String
	{
		for (color => id in SWITCHES) if (id == level) return color;
		return null;
	}

	/** Ya se ha pasado alguna vez: su interruptor esta pulsado, o el nivel del castillo (o el castillo mismo) esta hecho. */
	public static function beaten(level:String):Bool
	{
		var color:String = switchOf(level);
		if (color != null) return Cards.has(color);
		return Lambda.exists(CASTLES, castle -> castle.level == level && (done(level) || OverworldData.isCompleted(castle.world, castle.node)));
	}

	public static function nameOf(level:String):String
		return load(level).name;

	/** Si se ha pasado el nivel de ese castillo. */
	public static function passed(world:String, node:String):Bool
		return Lambda.exists(CASTLES, castle -> castle.world == world && castle.node == node && done(castle.level));

	public static function castles():Array<String>
		return [for (castle in CASTLES) castle.level];

	public static function done(level:String):Bool
	{
		var list:Array<String> = FlxG.save.data.platformsDone;
		return testDone.contains(level) || (list != null && list.contains(level));
	}

	public static function pass(level:String)
	{
		if (done(level)) return;
		if (Main.isTestRun() && !BetaTester.on)
		{
			testDone.push(level);
			return;
		}
		var list:Array<String> = FlxG.save.data.platformsDone;
		if (list == null) list = [];
		list.push(level);
		FlxG.save.data.platformsDone = list;
		FlxG.save.flush();
	}

	/** Lo que hace Raymond en ese nivel ya se ha visto: se queda hecho (objects/platform/PlatformEvent). */
	public static function seen(level:String):Bool
	{
		var list:Array<String> = FlxG.save.data.platformEvents;
		return testSeen.contains(level) || (list != null && list.contains(level) && !Main.isTestRun());
	}

	public static function see(level:String)
	{
		if (seen(level)) return;
		if (Main.isTestRun() || level.startsWith('test_')) // los de prueba, cada vez que se abren
		{
			testSeen.push(level);
			return;
		}
		var list:Array<String> = FlxG.save.data.platformEvents;
		if (list == null) list = [];
		list.push(level);
		FlxG.save.data.platformEvents = list;
		FlxG.save.flush();
	}

	/** Lo que sabe de BF MariSAD en ese nivel (27/12/2026, docs/PLAN_MARISAD.md): 0, no lo ha visto en ningun otro; 1, ya se han visto; 2, ya la ha vencido. Va por
		encuentros porque a Hakurei II se puede llegar sin pasar por The Uprising. */
	public static function marisad(level:String):Int
	{
		#if debug
		var at:Int = Sys.args().indexOf('-marisad'); // -marisad <0 | 1 | 2>
		if (at > -1) return Std.parseInt(Sys.args()[at + 1]);
		#end
		if (level != 'wl' && beaten('wl')) return 2;
		return Lambda.exists(['uprising', 'hakurei', 'wl'], one -> one != level && seen('marisad_$one')) ? 1 : 0;
	}

	/** Cuentas de MariSAD (carreras de cada uno y veces que BF cae en su pelea), guardadas con lo visto: se van con RESET. */
	public static function count(key:String):Int
	{
		var list:Array<String> = FlxG.save.data.platformEvents;
		if (Main.isTestRun() || list == null) list = testSeen;
		return Lambda.count(list, one -> one.startsWith('$key#'));
	}

	public static function bump(key:String)
		see('$key#${count(key) + 1}');

	/** Los trajes de MariSAD (el, 28/12/2026): '' es el negro, el de siempre. */
	public static final SUITS:Array<String> = ['', 'white', 'green', 'purple', 'blue'];

	/** El que le eligio el jugador; null si aun no ha elegido. Se guarda con lo visto en los niveles: se va con RESET. */
	public static function suit():Null<String>
	{
		#if debug
		var at:Int = Sys.args().indexOf('-suit'); // -suit <black | white | green | purple | blue>
		if (at > -1) return Sys.args()[at + 1] == 'black' ? '' : Sys.args()[at + 1];
		#end
		for (colour in SUITS)
			if (seen('suit_' + (colour == '' ? 'black' : colour))) return colour;
		return null;
	}

	/** Elegido: ya no se le pregunta mas. */
	public static function wear(colour:String)
		see('suit_' + (colour == '' ? 'black' : colour));

	/** Una hoja suya con un traje: la que lleva puesto si no se dice cual. */
	public static function dressed(image:String, ?colour:String):String
	{
		colour = colour ?? suit();
		return colour == null || colour == '' ? image : '${image}_$colour';
	}

	/** Ya ha entrado por alguna puerta: la tecla no se explica mas. */
	public static function doorKnown():Bool
	{
		for (castle in CASTLES) if (done(castle.level)) return true;
		return false;
	}

	public static function load(level:String):PlatformFile
	{
		#if debug
		var at:Int = Sys.args().indexOf('-platform-file'); // -platform-file <ruta>: un nivel de pruebas, de fuera de assets
		if (at > -1 && at + 1 < Sys.args().length) return cast haxe.Json.parse(sys.io.File.getContent(Sys.args()[at + 1]));
		#end
		return cast haxe.Json.parse(Paths.getTextFromFile('data/platform/$level.json'));
	}

	/** Los interruptores pulsados: sus bloques son de verdad. Con la prueba `-platform-solid <colores|all>`, los que diga. */
	public static function solid():Array<String>
	{
		#if debug
		var at:Int = Sys.args().indexOf('-platform-solid');
		if (at > -1 && at + 1 < Sys.args().length)
			return Sys.args()[at + 1] == 'all' ? [for (color in SWITCHES.keys()) color] : Sys.args()[at + 1].split(',');
		#end
		return [for (color in SWITCHES.keys()) if (Cards.has(color)) color];
	}
}
