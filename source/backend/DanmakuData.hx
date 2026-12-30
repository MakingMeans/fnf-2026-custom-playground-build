package backend;

import haxe.Json;

/**
 * Niveles del minijuego danmaku de los castillos (states/DanmakuState.hx), sus dos jugables y lo que se guarda en la partida.
 * Desde el 19/12/2026 (decision del usuario) todo es de Touhou Tales of Danmaku (Nyux, MIT): Reimu y Marisa, enemigos, jefes y patrones.
 *
 * Cada nivel es un JSON en `data/danmaku/<id>.json` (ver docs/specs/danmaku.md). Lo que falte toma su valor por defecto (`num`/`str`/...).
 *   castle, place, intro (el rotulo de entrada), name y boss (el jefe), color, music y musicBoss (las dos pistas: nivel y jefa), musicTitle y bossTitle
 *   waves      oleadas: `at` (segundo), enemy, path, x e y (en el campo de ToD, 256x280), count, gap, hp, patterns
 *   bossAt     segundo en que entra el jefe
 *   dialogue   lo que se dicen antes de pelear, por jugable: who ('boss' o 'player'), face y text; `win`, igual, al ganarle (30/12/2026)
 *   phases     los ataques del jefe: bar (a que barra de la jefa pertenece), hp, time, drift, every, drops, patterns y, si es una carta de hechizo, name
 * Los patrones, por su nombre en ToD, salen de `data/danmaku/patterns.json` (tools/build_danmaku.py).
 *
 * Partida (`FlxG.save.data`):
 *   danmakuDone     castillos que ya no lo piden (ganado desde el mapa; en EXTRAS no se apunta). Se olvida con `resetProgress` de su mundo.
 *   danmakuPaid     castillos que no lo piden porque se pago a Raymond por saltarselo (30/12/2026); sale de aqui al ganarlo. danmakuLosses, las veces perdidas.
 *   danmakuStarsMigrated  ya se dio la estrella «Beat the danmaku» a los castillos ganados antes de que existiera (`OverworldData.migrateDanmakuStars`).
 *   danmakuCleared  niveles ganados alguna vez.
 *   danmakuSeen     niveles a los que se ha entrado (salen en Extras; los demas, como "???").
 *   danmakuHiScore  record por nivel.
 *   danmakuPlayer   la ultima eleccion: {who: 'reimu', reimu: 'default', marisa: 'default', reimuShot: 0, marisaShot: 1}.
 *   danmakuUses     cuantas veces se ha jugado con cada una: {reimu: 3, marisa: 1}. Contra Raymond sale la que mas (24/12/2026).
 * Los trajes comprados a Gaster van con sus demas ventas (Cards.hasItem, `outfit_<jugable>_<traje>`).
 */
class DanmakuData
{
	/** Orden de los castillos (y de la lista de Extras). */
	public static final LIST:Array<String> = ['castle1', 'castle2', 'castle3', 'castle4', 'castle5', 'castle6', 'castle7', 'castle8', 'castle9', 'castle10', 'castle11', 'castle12',
		'castle13', 'castle14'];

	public static final CHARACTERS:Array<String> = ['reimu', 'marisa'];
	public static final OUTFITS:Map<String, Array<String>> = [
		'reimu' => ['default', 'blue', 'green', 'black'], 'marisa' => ['default', 'blue', 'purple', 'green']
	];

	/**
	 * Lo que da cada traje de color (el usuario, 30/12/2026); el de siempre, nada. Cada una tiene los tres: `life`, una vida mas al empezar; `power`, sus golpes hacen un 20 %
	 * mas; `border`, el margen de Touhou 8: tras el golpe, mucho mas tiempo para salvarse con una bomba, pero gasta dos (con menos de dos, el de siempre).
	 */
	static final PERKS:Map<String, String> = [
		'reimu_blue' => 'life', 'reimu_green' => 'border', 'reimu_black' => 'power', 'marisa_blue' => 'power', 'marisa_purple' => 'border', 'marisa_green' => 'life'
	];
	public static final PERK_POWER:Float = 1.2;

	public static function perk(who:String, outfit:String):String
		return PERKS.get('${who}_$outfit') ?? '';

	// ------------------------------------------------------------------ jugables
	public static function fullName(who:String):String
		return who == 'marisa' ? 'Marisa Kirisame' : 'Reimu Hakurei';

	/** El de siempre se tiene desde el principio; los de color los vende Gaster (data/gaster_shop/items.json, `outfit_<jugable>_<traje>`). */
	public static function ownsOutfit(who:String, outfit:String):Bool
		return outfit == 'default' || Cards.hasItem('outfit_${who}_$outfit');

	/** El mundo donde vende Gaster ese traje (`shop` de data/gaster_shop/items.json: `gaster_w3`), o 0 si no lo vende. */
	public static function outfitWorld(who:String, outfit:String):Int
	{
		var shop:Dynamic = null;
		try
		{
			for (item in list(Json.parse(Paths.getTextFromFile('data/gaster_shop/items.json')), 'items'))
				if (str(item, 'id', '') == 'outfit_${who}_$outfit') shop = item.shop;
		}
		catch (e:Dynamic) trace('DanmakuData.outfitWorld: $e');
		var name:String = Std.isOfType(shop, Array) ? Std.string(shop[0]) : Std.string(shop);
		var world:Null<Int> = name.startsWith('gaster_w') ? Std.parseInt(name.substr(8)) : null;
		return world == null ? 0 : world;
	}

	// ------------------------------------------------------------------ retratos (23/12/2026)
	/** Los de Touhou 13.5: su lienzo es mayor, y a 0,8 las cabezas casan con las de los demas. */
	static final BIG_PORTRAITS:Array<String> = ['reimu', 'marisa', 'koishi', 'nitori'];

	/**
	 * La imagen de `who` con esa cara, o null si no tiene ninguna: de pie (`portraits/<id>/<cara>.png`, con su `_r` si va a la derecha; una cara que no exista usa
	 * `neutral`) o, quien no los tiene (Rumia, Mystia y Daiyousei), la de Tales of Danmaku (`portraits/<id>_<cara>.png`). Los trajes de color de las jugables
	 * tienen los suyos (`portraits/<id>_<traje>/`).
	 */
	public static function portrait(who:String, face:String, right:Bool = false, ?outfit:String):String
	{
		var names:Array<String> = [];
		for (f in [face, 'neutral'])
		{
			if (outfit != null) names.push('${who}_$outfit/$f');
			if (right) names.push('$who/${f}_r');
			names.push('$who/$f');
		}
		names.push('${who}_$face');
		names.push(who);
		for (name in names)
			if (Paths.fileExists('images/danmaku/portraits/$name.png', IMAGE)) return 'danmaku/portraits/$name';
		return null;
	}

	/** ¿Es un retrato de pie (y no el recuadro de pixel de Tales of Danmaku)? */
	public static function isStanding(key:String):Bool
		return key.split('/').length > 3;

	public static function portraitScale(who:String):Float
		return BIG_PORTRAITS.contains(who) ? 0.8 : 1;


	/** La imagen de combate `name` (`sprites`, `masterspark`, `wave`, `effects/...`): los dibujos de Touhou 6 a 11, al doble del campo (tools/danmaku_touhou.py). Los de GPT se
		quitaron del juego el 26/12/2026 (el usuario: solo los de Touhou); estan guardados en art/danmaku_original/. */
	public static inline function art(name:String):String
		return 'danmaku/' + name;

	static var skins:Dynamic = null;

	/** Una bala de los dibujos de GPT (data/danmaku/bullets.json, lo genera tools/danmaku_gpt.py): anim, rate, face y size. `optional`: puede no tener ficha y no es un fallo. */
	public static function skin(name:String, optional:Bool = false):Dynamic
	{
		if (skins == null)
		{
			skins = load('bullets');
			// las de Raymond van aparte (tools/danmaku_raymond.py)
			var more:Dynamic = load('bullets_raymond');
			if (skins != null && more != null) for (key in Reflect.fields(more)) Reflect.setField(skins, key, Reflect.field(more, key));
		}
		var info:Dynamic = skins == null ? null : Reflect.field(skins, name);
		if (info == null && !optional) trace('DanmakuData: no hay dibujo "$name" en data/danmaku/bullets.json');
		return info;
	}

	static function savedChoice(field:String):String
	{
		var saved:Dynamic = FlxG.save.data.danmakuPlayer;
		return str(saved, field, '');
	}

	public static function lastCharacter():String
	{
		var who:String = savedChoice('who');
		if (!CHARACTERS.contains(who)) who = CHARACTERS[0];
		return unlocked(who) ? who : 'marisa';
	}

	/** La spell card de cada disparo: su signo y su nombre. */
	public static final BOMBS:Map<String, Array<Array<String>>> = [
		'reimu' => [['Spirit Sign', 'Fantasy Seal'], ['Dream Sign', 'Evil-Sealing Circle']],
		'marisa' => [['Love Sign', 'Master Spark'], ['Magic Sign', 'Stardust Reverie']]
	];

	public static function bombName(who:String, kind:Int):String
	{
		var name:Array<String> = BOMBS.get(who)[kind];
		return '${name[0]} "${name[1]}"';
	}

	/** El disparo elegido en esta sesion (`pickShot`); si no, el de la partida. */
	static var shots:Map<String, Int> = [];

	/** El disparo de cada una (26/12/2026): 0, el de siempre (amuletos que persiguen, laseres); 1, el segundo (agujas, misiles). Cada uno con su spell card. */
	public static function shotOf(who:String):Int
	{
		if (shots.exists(who)) return shots.get(who);
		var saved:Dynamic = FlxG.save.data.danmakuPlayer;
		var kind:Null<Int> = saved == null ? null : Reflect.field(saved, who + 'Shot');
		return kind == 1 ? 1 : 0;
	}

	public static function pickShot(who:String, kind:Int)
		shots.set(who, kind == 1 ? 1 : 0);

	/** Reimu no se puede elegir hasta vencer el primer castillo, tampoco en DANMAKUS ni en una partida empezada (decision del usuario, 24/12/2026). */
	public static function unlocked(who:String):Bool
		return who != 'reimu' || savedList('danmakuCleared').length > 0 || savedList('danmakuDone').length > 0;

	public static function recordUse(who:String)
	{
		var uses:Dynamic = FlxG.save.data.danmakuUses;
		if (uses == null) uses = {};
		Reflect.setField(uses, who, num(uses, who, 0) + 1);
		FlxG.save.data.danmakuUses = uses;
	}

	/** Con la que mas se ha jugado; si van iguales (o no hay cuentas, en una partida de antes), la ultima que eligio. */
	public static function mostUsed():String
	{
		var uses:Dynamic = FlxG.save.data.danmakuUses;
		var best:String = lastCharacter();
		for (who in CHARACTERS) if (unlocked(who) && num(uses, who, 0) > num(uses, best, 0)) best = who;
		return best;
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
		Reflect.setField(saved, who + 'Shot', shotOf(who));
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
			#if debug
			var other:String = objects.danmaku.DmTour.folder == null ? null : '${objects.danmaku.DmTour.folder}/$id.json';
			if (other != null && sys.FileSystem.exists(other)) raw = sys.io.File.getContent(other);
			#end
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
	/** Las dos batallas de Raymond, al final del menu DANMAKUS (el usuario, 25/12/2026): solo salen ya ganadas en la historia, que son un secreto. */
	public static final RAYMOND:Array<String> = ['raymond1', 'raymond2'];

	/** Los niveles que se ven en el menu DANMAKUS. */
	public static function menuList(all:Bool = false):Array<String>
		return LIST.concat(RAYMOND.filter(id -> all || raymondBeaten(id)));

	static function raymondBeaten(id:String):Bool
	{
		if (isCleared(id)) return true;
		// partidas de antes del 25/12/2026, cuando no se apuntaban: la primera da la mision de Broken Reality; la segunda lleva a You Are
		return id == 'raymond1' ? RaymondFinale.hasSurvived() : FlxG.save.data.raymondYouAre == true || FlxG.save.data.raymondGood == true;
	}

	public static function isSeen(id:String):Bool return savedList('danmakuSeen').contains(id);

	public static function markDone(id:String) addTo('danmakuDone', id);
	public static function markCleared(id:String) addTo('danmakuCleared', id);
	public static function markSeen(id:String) addTo('danmakuSeen', id);

	// ------------------------------------------------------------------------------------------- pagar por saltarselo (el usuario, 29/12/2026)
	/** Lo que pide Raymond, siempre. */
	public static inline final SKIP_PRICE:Int = 800;
	/** A la quinta vez que se pierde el de un castillo, desde el mapa, lo ofrece ella. */
	public static inline final SKIP_AFTER:Int = 5;

	/**
	 * Los pagados van en su propia lista, `danmakuPaid`, y no en `danmakuDone`: el castillo deja de pedirlo, pero ni da su estrella (tampoco por
	 * `OverworldData.migrateDanmakuStars`), ni sale como vencido en DANMAKUS, ni abre a Reimu. Al ganarlo de verdad sale de aqui.
	 */
	public static function isPaid(id:String):Bool return savedList('danmakuPaid').contains(id);
	public static function markPaid(id:String) addTo('danmakuPaid', id);

	public static function forgetPaid(id:String)
	{
		var arr:Array<String> = savedList('danmakuPaid');
		if (arr.remove(id)) Reflect.setField(FlxG.save.data, 'danmakuPaid', arr);
	}

	/** Las veces que se ha perdido desde el mapa sin haberlo ganado (`danmakuLosses`: {castle1: 3}). */
	public static function losses(id:String):Int
	{
		var all:Dynamic = Reflect.field(box(), 'danmakuLosses');
		var n:Dynamic = all == null ? null : Reflect.field(all, id);
		return n == null ? 0 : Std.int(n);
	}

	public static function setLosses(id:String, n:Int)
	{
		var all:Dynamic = Reflect.field(box(), 'danmakuLosses');
		if (all == null) Reflect.setField(box(), 'danmakuLosses', all = {});
		Reflect.setField(all, id, n);
		commit();
	}

	/** Pagado y aun sin su estrella: en el menu previo de ese castillo se elige entre el danmaku y la cancion (el usuario, 29/12/2026). */
	public static function choosable(node:backend.OverworldData.OverworldNodeFile, world:String):Bool
	{
		if (node == null || node.danmaku == null || !isPaid(node.danmaku) || !exists(node.danmaku)) return false;
		var star:backend.OverworldData.OverworldMission = backend.OverworldData.danmakuStar(node);
		return star != null && !backend.OverworldData.hasStar(world, node, star);
	}

	/** El castillo vuelve a pedirlo (R en el mapa reinicia el mundo). Vistos, vencidos y records se quedan. */
	public static function forgetDone(id:String, flush:Bool = true)
	{
		forgetPaid(id);
		if (losses(id) > 0) setLosses(id, 0);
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

	// ------------------------------------------------------------------ records de cartas y de niveles (22/12/2026)
	/**
	 * Donde se escriben los records: la partida (`FlxG.save.data`) o, en las pruebas directas (`-danmaku`, `DanmakuState.noSave`), un objeto suelto que
	 * no se guarda nunca: asi la prueba ensena «History» y los records del nivel sin tocar la partida.
	 */
	static var scratch:Dynamic = {};

	static inline function box():Dynamic
		return states.DanmakuState.noSave ? scratch : FlxG.save.data;

	static inline function commit()
	{
		if (!states.DanmakuState.noSave) FlxG.save.flush();
	}

	/** `danmakuCards[nivel][carta] = [capturas, intentos]`. */
	static function cardList(level:String, create:Bool):Dynamic
	{
		var all:Dynamic = Reflect.field(box(), 'danmakuCards');
		if (all == null)
		{
			if (!create) return null;
			all = {};
			Reflect.setField(box(), 'danmakuCards', all);
		}
		var cards:Dynamic = Reflect.field(all, level);
		if (cards == null && create)
		{
			cards = {};
			Reflect.setField(all, level, cards);
		}
		return cards;
	}

	/** La carta: [veces capturada, veces declarada] («History n / m» bajo el bono). */
	public static function cardHistory(level:String, card:String):Array<Int>
	{
		var cards:Dynamic = cardList(level, false);
		var rec:Dynamic = cards == null ? null : Reflect.field(cards, card);
		return Std.isOfType(rec, Array) && rec.length >= 2 ? [Std.int(rec[0]), Std.int(rec[1])] : [0, 0];
	}

	/** Una carta declarada: un intento. */
	public static function recordCardTry(level:String, card:String)
	{
		var rec:Array<Int> = cardHistory(level, card);
		rec[1]++;
		Reflect.setField(cardList(level, true), card, rec);
		commit();
	}

	/** Una carta capturada (sin morir ni bombear hasta derribarla). */
	public static function recordCardCapture(level:String, card:String)
	{
		var rec:Array<Int> = cardHistory(level, card);
		rec[0]++;
		if (rec[1] < rec[0]) rec[1] = rec[0];
		Reflect.setField(cardList(level, true), card, rec);
		commit();
	}

	/** Cuantas cartas del nivel se han capturado alguna vez y cuantas tiene. */
	public static function cardsCaptured(level:String):Int
	{
		var n:Int = 0;
		for (name in cardNames(level)) if (cardHistory(level, name)[0] > 0) n++;
		return n;
	}

	/** Los nombres de las cartas del nivel. */
	public static function cardNames(level:String):Array<String>
	{
		var out:Array<String> = [];
		var data:Dynamic = load(level);
		if (data == null) return out;
		for (p in list(data, 'phases'))
		{
			var name:String = str(p, 'name', '');
			if (name != '' && !out.contains(name)) out.push(name);
		}
		return out;
	}

	static function statsFor(level:String, create:Bool):Dynamic
	{
		var all:Dynamic = Reflect.field(box(), 'danmakuStats');
		if (all == null)
		{
			if (!create) return null;
			all = {};
			Reflect.setField(box(), 'danmakuStats', all);
		}
		var rec:Dynamic = Reflect.field(all, level);
		if (rec == null && create)
		{
			rec = {tries: 0, best: 0};
			Reflect.setField(all, level, rec);
		}
		return rec;
	}

	/** Intentos del nivel (cada vez que se empieza, tambien tras un game over o un RESTART). */
	public static function tries(level:String):Int
		return Std.int(num(statsFor(level, false), 'tries', 0));

	/** Mejor tiempo de victoria, en segundos (0 = nunca ganado). */
	public static function bestTime(level:String):Float
		return num(statsFor(level, false), 'best', 0);

	public static function recordTry(level:String)
	{
		var rec:Dynamic = statsFor(level, true);
		Reflect.setField(rec, 'tries', Std.int(num(rec, 'tries', 0)) + 1);
		commit();
	}

	/** Apunta el tiempo de una victoria; dice si es el mejor. */
	public static function recordTime(level:String, seconds:Float):Bool
	{
		var rec:Dynamic = statsFor(level, true);
		var old:Float = num(rec, 'best', 0);
		var better:Bool = old <= 0 || seconds < old;
		if (better)
		{
			Reflect.setField(rec, 'best', seconds);
			commit();
		}
		return better;
	}

	/** Solo para capturas de prueba (`-extras-records` con -mute: la partida es una copia en memoria): records inventados. */
	public static function seedDemoRecords()
	{
		if (!Main.isTestRun()) return;
		var demo:Array<Array<Dynamic>> = [['castle1', 3, 3, 5, 112.0], ['castle2', 1, 2, 3, 168.0], ['castle3', 0, 1, 1, 0.0]];
		for (d in demo)
		{
			var level:String = d[0];
			var names:Array<String> = cardNames(level);
			for (i in 0...names.length)
			{
				Reflect.setField(cardList(level, true), names[i], i < d[1] ? [i + 1, i + 3] : [0, 1]);
			}
			var rec:Dynamic = statsFor(level, true);
			Reflect.setField(rec, 'tries', d[3]);
			Reflect.setField(rec, 'best', d[4]);
		}
	}

	// ------------------------------------------------------------------ ayudas de la primera vez (22/12/2026, bloque 2 de la auditoria de UX)
	/**
	 * Las ayudas que ya se han visto (`danmakuHelp`: `entry` = la linea de la tarjeta de entrada, `hit` = la pista del primer golpe). Salen **una sola vez** en toda la
	 * partida; en las pruebas directas (`noSave`) se guardan en el objeto suelto y no se escriben nunca.
	 */
	public static function helpSeen(key:String):Bool
	{
		var v:Dynamic = Reflect.field(box(), 'danmakuHelp');
		return Std.isOfType(v, Array) && (cast v : Array<String>).contains(key);
	}

	public static function markHelp(key:String)
	{
		var v:Dynamic = Reflect.field(box(), 'danmakuHelp');
		var arr:Array<String> = Std.isOfType(v, Array) ? cast v : [];
		if (arr.contains(key)) return;
		arr.push(key);
		Reflect.setField(box(), 'danmakuHelp', arr);
		commit();
	}

	/** `3,046,110`: una cifra con comas (como el HUD y el STAGE CLEAR; tambien en EXTRAS). */
	public static function commas(v:Float):String
	{
		var s:String = Std.string(Std.int(Math.min(v, 999999999)));
		var out:String = '';
		var n:Int = 0;
		var i:Int = s.length - 1;
		while (i >= 0)
		{
			out = s.charAt(i) + out;
			if (++n % 3 == 0 && i > 0) out = ',' + out;
			i--;
		}
		return out;
	}

	/** `01:52` */
	public static function clockText(seconds:Float):String
	{
		var secs:Int = Std.int(seconds);
		return StringTools.lpad(Std.string(Std.int(secs / 60)), '0', 2) + ':' + StringTools.lpad(Std.string(secs % 60), '0', 2);
	}

	/** Borra todo lo del minijuego de la partida (depuracion: Main -dm-forget). */
	public static function resetSave()
	{
		for (field in ['danmakuPaid', 'danmakuLosses', 'danmakuDone', 'danmakuCleared', 'danmakuSeen', 'danmakuHiScore', 'danmakuPlayer', 'danmakuUses', 'danmakuCards', 'danmakuStats', 'danmakuHelp'])
			Reflect.deleteField(FlxG.save.data, field);
		FlxG.save.flush();
	}

	/**
	 * El castillo de este nodo tiene que pasar antes por el minijuego (hasta ganarlo desde el mapa). Con `world`, tampoco si el nodo
	 * ya tiene la estrella «Beat the danmaku» (una partida con las estrellas puestas, como la de `partida.bat`). Ganarlo en EXTRAS
	 * no lo da por hecho (22/12/2026): solo `markDone`, que se apunta al ganar desde el mapa, o la estrella lo apagan.
	 */
	public static function pendingFor(node:backend.OverworldData.OverworldNodeFile, ?world:String):Bool
	{
		if (node == null || node.danmaku == null || node.danmaku.length < 1) return false;
		if (isDone(node.danmaku) || isPaid(node.danmaku) || !exists(node.danmaku)) return false;
		var star:backend.OverworldData.OverworldMission = backend.OverworldData.danmakuStar(node);
		return !(world != null && star != null && backend.OverworldData.hasStar(world, node, star));
	}
}
