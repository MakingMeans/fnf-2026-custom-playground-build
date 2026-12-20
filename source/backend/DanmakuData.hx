package backend;

import haxe.Json;

/**
 * Niveles del minijuego danmaku de los castillos (states/DanmakuState.hx), sus dos jugables y lo que se guarda en la partida.
 * Desde el 19/12/2026 (decision del usuario) todo es de Touhou Tales of Danmaku (Nyux, MIT): Reimu y Marisa, enemigos, jefes y patrones.
 *
 * Cada nivel es un JSON en `data/danmaku/<id>.json` (ver docs/specs/danmaku.md). Lo que falte toma su valor por defecto (`num`/`str`/...).
 *   castle, place, intro (el rotulo de entrada), name y boss (el jefe), color, music, musicTitle
 *   waves      oleadas: `at` (segundo), enemy, path, x e y (en el campo de ToD, 256x280), count, gap, hp, patterns
 *   bossAt     segundo en que entra el jefe
 *   dialogue   lo que se dicen antes de pelear, por jugable: who ('boss' o 'player'), face y text
 *   phases     los ataques del jefe: hp, time, drift, every, drops, patterns y, si es una carta de hechizo, name
 * Los patrones, por su nombre en ToD, salen de `data/danmaku/patterns.json` (tools/build_danmaku.py).
 *
 * Partida (`FlxG.save.data`):
 *   danmakuDone     castillos que ya no lo piden (ganado). R en el mapa lo olvida.
 *   danmakuCleared  niveles ganados alguna vez.
 *   danmakuSeen     niveles a los que se ha entrado (salen en Extras; los demas, como "???").
 *   danmakuHiScore  record por nivel.
 *   danmakuPlayer   la ultima eleccion: {who: 'reimu', reimu: 'default', marisa: 'default'}.
 * Los trajes comprados a Gaster van con sus demas ventas (Cards.hasItem, `outfit_<jugable>_<traje>`).
 */
class DanmakuData
{
	/** Orden de los castillos (y de la lista de Extras). */
	public static final LIST:Array<String> = ['castle1'];

	public static final CHARACTERS:Array<String> = ['reimu', 'marisa'];
	public static final OUTFITS:Map<String, Array<String>> = ['reimu' => ['default', 'blue', 'green'], 'marisa' => ['default', 'green', 'purple']];

	// ------------------------------------------------------------------ jugables
	public static function fullName(who:String):String
		return who == 'marisa' ? 'Marisa Kirisame' : 'Reimu Hakurei';

	public static function ownsOutfit(who:String, outfit:String):Bool
		return outfit == 'default' || Cards.hasItem('outfit_${who}_$outfit');

	static function savedChoice(field:String):String
	{
		var saved:Dynamic = FlxG.save.data.danmakuPlayer;
		return str(saved, field, '');
	}

	public static function lastCharacter():String
	{
		var who:String = savedChoice('who');
		return CHARACTERS.contains(who) ? who : CHARACTERS[0];
	}

	public static function lastOutfit(who:String):String
	{
		var outfit:String = savedChoice(who);
		return OUTFITS.get(who).contains(outfit) && ownsOutfit(who, outfit) ? outfit : 'default';
	}

	public static function saveChoice(who:String, outfit:String)
	{
		var saved:Dynamic = FlxG.save.data.danmakuPlayer;
		if (saved == null) saved = {};
		Reflect.setField(saved, 'who', who);
		Reflect.setField(saved, who, outfit);
		FlxG.save.data.danmakuPlayer = saved;
		FlxG.save.flush();
	}

	// ------------------------------------------------------------------ patrones
	static var patterns:Map<String, objects.danmaku.DmPattern> = [];

	public static function pattern(name:String):objects.danmaku.DmPattern
	{
		if (!patterns.exists(name))
		{
			var data:Dynamic = Reflect.field(load('patterns'), name);
			if (data == null) trace('DanmakuData: no hay patron "$name" en data/danmaku/patterns.json');
			patterns.set(name, data == null ? null : new objects.danmaku.DmPattern(data));
		}
		return patterns.get(name);
	}

	static var cache:Map<String, Dynamic> = [];

	public static function exists(id:String):Bool
	{
		return id != null && id.length > 0 && load(id) != null;
	}

	public static function load(id:String):Dynamic
	{
		if (id == null || id.length < 1) return null;
		if (cache.exists(id)) return cache.get(id);
		var data:Dynamic = null;
		try
		{
			var raw:String = Paths.getTextFromFile('data/danmaku/$id.json');
			if (raw != null && raw.trim().length > 0) data = Json.parse(raw);
		}
		catch (e:Dynamic)
		{
			trace('DanmakuData: no se pudo leer "$id": $e');
		}
		cache.set(id, data);
		return data;
	}

	// ------------------------------------------------------------------ lectura de campos opcionales
	public static function num(o:Dynamic, field:String, def:Float):Float
	{
		if (o == null) return def;
		var v:Dynamic = Reflect.field(o, field);
		if (v == null) return def;
		var f:Float = Std.parseFloat(Std.string(v));
		return Math.isNaN(f) ? def : f;
	}

	public static function str(o:Dynamic, field:String, def:String):String
	{
		if (o == null) return def;
		var v:Dynamic = Reflect.field(o, field);
		return v == null ? def : Std.string(v);
	}

	public static function flag(o:Dynamic, field:String, def:Bool):Bool
	{
		if (o == null) return def;
		var v:Dynamic = Reflect.field(o, field);
		if (v == null) return def;
		return v == true || Std.string(v) == 'true';
	}

	public static function list(o:Dynamic, field:String):Array<Dynamic>
	{
		if (o == null) return [];
		var v:Dynamic = Reflect.field(o, field);
		return Std.isOfType(v, Array) ? cast v : [];
	}

	// ------------------------------------------------------------------ partida
	static function savedList(field:String):Array<String>
	{
		var v:Dynamic = Reflect.field(FlxG.save.data, field);
		return Std.isOfType(v, Array) ? cast v : [];
	}

	static function addTo(field:String, id:String)
	{
		var arr:Array<String> = savedList(field);
		if (!arr.contains(id)) arr.push(id);
		Reflect.setField(FlxG.save.data, field, arr);
		FlxG.save.flush();
	}

	public static function isDone(id:String):Bool return savedList('danmakuDone').contains(id);
	public static function isCleared(id:String):Bool return savedList('danmakuCleared').contains(id);
	public static function isSeen(id:String):Bool return savedList('danmakuSeen').contains(id);

	public static function markDone(id:String) addTo('danmakuDone', id);
	public static function markCleared(id:String) addTo('danmakuCleared', id);
	public static function markSeen(id:String) addTo('danmakuSeen', id);

	/** El castillo vuelve a pedirlo (R en el mapa reinicia el mundo). Vistos, vencidos y records se quedan. */
	public static function forgetDone(id:String, flush:Bool = true)
	{
		var arr:Array<String> = savedList('danmakuDone');
		if (!arr.remove(id)) return;
		Reflect.setField(FlxG.save.data, 'danmakuDone', arr);
		if (flush) FlxG.save.flush();
	}

	public static function hiScore(id:String):Float
	{
		var scores:Dynamic = FlxG.save.data.danmakuHiScore;
		return scores == null ? 0 : num(scores, id, 0);
	}

	public static function setHiScore(id:String, score:Float)
	{
		if (score <= hiScore(id)) return;
		var scores:Dynamic = FlxG.save.data.danmakuHiScore;
		if (scores == null) scores = {};
		Reflect.setField(scores, id, score);
		FlxG.save.data.danmakuHiScore = scores;
		FlxG.save.flush();
	}

	/** Borra todo lo del minijuego de la partida (depuracion: Main -dm-forget). */
	public static function resetSave()
	{
		for (field in ['danmakuDone', 'danmakuCleared', 'danmakuSeen', 'danmakuHiScore', 'danmakuPlayer'])
			Reflect.deleteField(FlxG.save.data, field);
		FlxG.save.flush();
	}

	/** El castillo de este nodo tiene que pasar antes por el minijuego (solo la primera vez). */
	public static function pendingFor(node:backend.OverworldData.OverworldNodeFile):Bool
	{
		if (node == null || node.danmaku == null || node.danmaku.length < 1) return false;
		return !isDone(node.danmaku) && exists(node.danmaku);
	}
}
