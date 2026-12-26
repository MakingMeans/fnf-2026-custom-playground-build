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
