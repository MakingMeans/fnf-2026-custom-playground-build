package backend;

import haxe.Json;

/**
 * Jefes del minijuego danmaku de los castillos (states/DanmakuState.hx) y lo que se guarda en la partida.
 *
 * Cada jefe es un JSON en `data/danmaku/<id>.json` (diseno propio; ver docs/OVERWORLD.md, "Minijuego danmaku"):
 *   name, castle, place, music, musicTitle, field ('forest', 'snow'... = images/danmaku/fields/<field>.png), color,
 *   enemyTint, waves (enemigos antes del jefe), bossAt (segundo en que entra el jefe), attacks (ataques del jefe; los
 *   que tienen `name` son cartas de hechizo). Los emisores de balas se leen con `num`/`str`/`flag`: cualquier campo
 *   que falte toma su valor por defecto.
 *
 * Partida (`FlxG.save.data`):
 *   danmakuDone     castillos que ya no lo piden (superado u omitido tras varias derrotas). R en el mapa lo olvida.
 *   danmakuCleared  jefes vencidos alguna vez (estrella en Extras).
 *   danmakuSeen     jefes vistos (salen en Extras; los demas, como "???").
 *   danmakuHiScore  record por jefe.
 */
class DanmakuData
{
	/** Orden de los castillos (y de la lista de Extras). */
	public static final LIST:Array<String> = ['conch', 'turntable', 'crystal', 'drum', 'amp', 'sentinel', 'maestro', 'metronome']; // en el orden de los mundos (W1-W6, W11, W12)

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
		for (field in ['danmakuDone', 'danmakuCleared', 'danmakuSeen', 'danmakuHiScore'])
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
