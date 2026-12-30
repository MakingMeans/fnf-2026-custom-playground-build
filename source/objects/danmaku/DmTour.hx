package objects.danmaku;

#if debug
import backend.DanmakuData;
import states.DanmakuState;

/** Lo que ha pasado en un trozo del nivel: el camino, la charla o un ataque. */
typedef DmTourPart =
{
	var name:String;
	var time:Float;
	var hits:Int;
	var deaths:Int;
	var bombs:Int;
	var bullets:Float;
	var peak:Int;
	var steps:Int;
	/** 'golpes', 'tiempo' (se le acabo el reloj) o '' (el camino). */
	var end:String;
}

/**
 * El recorrido de los danmakus (29/12/2026, solo debug): el jugador de prueba (`-dm-bot`) juega uno detras de otro los niveles que se le digan, sin charlas, y se
 * apunta cuanto le cuesta cada trozo. Con las vidas de siempre; al quedarse sin ellas se apunta donde y sigue con otras tres, para medir el nivel entero.
 *
 * `-danmaku castle1 -dm-bot -mute -dm-tour castle1,castle2 [-dm-seeds 3] [-dm-fast 10] [-dm-out archivo.txt] [-dm-data carpeta] [-dm-photos carpeta] [-dm-photos-at 3,9]`
 *  - `-dm-fast`: tantas veces mas deprisa, siempre con pasos de 1/60 (el resultado es el mismo que a su velocidad).
 *  - `-dm-seeds`: cuantas veces juega cada uno, con otra semilla cada vez (y una vez con cada disparo de Reimu y de Marisa, por turnos).
 *  - `-dm-data`: los JSON, de esa carpeta y no de los del juego (para comparar dos versiones).
 *  - `-dm-pure`: nunca bombardea ni muere (30/12/2026).
 *  - `-dm-photos`: fotos de cada trozo, a los segundos de `-dm-photos-at` de haber empezado (en el camino, a los 6, 16, 26...).
 */
class DmTour
{
	static final ARGS:Array<String> = Sys.args();
	public static final on:Bool = ARGS.contains('-dm-tour');
	/** `-dm-pure`: sin bombas y sin morir; cada golpe se cuenta y 1 s de respiro. Para saber que trozos se pueden pasar limpios y cuanto reloj sobra. */
	public static final pure:Bool = ARGS.contains('-dm-pure');
	/** Los JSON salen de aqui (null: los del juego). */
	public static final folder:String = arg('-dm-data', null);

	static final LEVELS:Array<String> = arg('-dm-tour', 'castle1').split(',');
	static final SEEDS:Int = Std.parseInt(arg('-dm-seeds', '1'));
	static final FAST:Int = Std.parseInt(arg('-dm-fast', '1'));
	static final OUT:String = arg('-dm-out', null);
	static final PHOTOS:String = arg('-dm-photos', null);
	static final PHOTOS_AT:Array<Float> = [for (s in arg('-dm-photos-at', '3,9').split(',')) Std.parseFloat(s)];
	static final PLAYERS:Array<Array<Dynamic>> = [['reimu', 0], ['marisa', 0], ['reimu', 1], ['marisa', 1]];

	static var round:Int = 0;
	static var parts:Array<DmTourPart> = [];
	static var part:DmTourPart = null;
	static var lost:Array<String> = [];
	static var shots:Array<Float> = [];
	static var pending:String = null;
	static var listening:Bool = false;

	static function arg(name:String, def:String):String
	{
		var at:Int = Sys.args().indexOf(name);
		return at > -1 && at + 1 < Sys.args().length ? Sys.args()[at + 1] : def;
	}

	static function player(i:Int):Array<Dynamic>
		return PLAYERS[Std.int(i / LEVELS.length) % PLAYERS.length];

	/** Al crear cada nivel: la semilla, la velocidad y a cero lo apuntado. */
	public static function begin()
	{
		FlxG.random.initialSeed = 1000 + round;
		if (FAST > 1)
		{
			FlxG.fixedTimestep = true;
			FlxG.drawFramerate = 30;
			FlxG.updateFramerate = 60 * FAST;
			FlxG.timeScale = FAST;
		}
		parts = [];
		part = null;
		lost = [];
		if (PHOTOS != null && !listening)
		{
			listening = true;
			lime.app.Application.current.window.onRender.add(_ -> shoot(), false, -1000);
		}
	}

	/** Con quien se juega el nivel de ahora. */
	public static function who():String return player(round)[0];

	public static function kind():Int return player(round)[1];

	public static function open(name:String)
	{
		part = {name: name, time: 0, hits: 0, deaths: 0, bombs: 0, bullets: 0, peak: 0, steps: 0, end: ''};
		parts.push(part);
		shots = name.startsWith('camino') ? [6, 16, 26, 36, 46] : PHOTOS_AT.copy();
	}

	public static function close(end:String)
	{
		if (part != null) part.end = end;
		part = null;
	}

	public static function step(dt:Float, bullets:Int)
	{
		if (part == null) return;
		part.time += dt;
		part.steps++;
		part.bullets += bullets;
		if (bullets > part.peak) part.peak = bullets;
		if (PHOTOS != null && shots.length > 0 && part.time >= shots[0] && pending == null)
			pending = '${LEVELS[round % LEVELS.length]}_${parts.length < 10 ? '0' : ''}${parts.length}_${~/[^A-Za-z0-9]+/g.replace(part.name, '_').substr(0, 22)}_${Std.int(shots.shift())}';
	}

	public static function hit() if (part != null) part.hits++;

	public static function bomb() if (part != null) part.bombs++;

	/** Una muerte; `over`: era la ultima vida. */
	public static function death(over:Bool)
	{
		if (part != null) part.deaths++;
		if (over) lost.push(part == null ? '?' : part.name);
	}

	static function shoot()
	{
		if (pending == null) return;
		var name:String = pending;
		pending = null;
		try
		{
			var bytes:haxe.io.Bytes = lime.app.Application.current.window.readPixels().encode(PNG);
			if (bytes != null) sys.io.File.saveBytes('$PHOTOS/$name.png', bytes);
		}
		catch (e:Dynamic) trace('DmTour: $name: $e');
	}

	/** Cae la jefa: lo apuntado, al archivo, y el siguiente. */
	public static function finish(st:DanmakuState, total:Float, bombs:Int, power:Float)
	{
		var level:String = LEVELS[round % LEVELS.length];
		var hits:Int = 0;
		var deaths:Int = 0;
		for (p in parts)
		{
			hits += p.hits;
			deaths += p.deaths;
		}
		var lines:Array<String> = ['$level\t${who()}${kind()}\ttotal\t${one(total)}\t$hits\t$deaths\t$bombs\t\t\tpoder ${one(power)}, sin vidas en: ${lost.join(' / ')}'];
		for (p in parts)
			lines.push('$level\t${who()}${kind()}\t${p.name}\t${one(p.time)}\t${p.hits}\t${p.deaths}\t${p.bombs}\t${Std.int(p.bullets / Math.max(1, p.steps))}\t${p.peak}\t${p.end}');
		if (OUT != null)
		{
			var old:String = sys.FileSystem.exists(OUT) ? sys.io.File.getContent(OUT) : '';
			sys.io.File.saveContent(OUT, old + lines.join('\n') + '\n');
		}
		else for (l in lines) trace(l);
		round++;
		if (round >= LEVELS.length * SEEDS) Sys.exit(0);
		DanmakuData.pickShot(who(), kind());
		FlxG.switchState(() -> new DanmakuState(LEVELS[round % LEVELS.length], false, who(), 'default'));
	}

	static function one(v:Float):Float return Math.round(v * 10) / 10;
}
#end
