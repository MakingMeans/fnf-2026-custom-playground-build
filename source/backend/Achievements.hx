package backend;

#if ACHIEVEMENTS_ALLOWED
import objects.AchievementPopup;
import haxe.Exception;
import haxe.Json;

#if LUA_ALLOWED
import psychlua.FunkinLua;
#end

typedef Achievement =
{
	var name:String;
	var description:String;
	@:optional var hidden:Bool;
	@:optional var maxScore:Float;
	@:optional var maxDecimals:Int;

	//handled automatically, ignore these two
	@:optional var mod:String;
	@:optional var ID:Int; 
}

enum abstract AchievementOp(String)
{
	var GET = 'get';
	var SET = 'set';
	var ADD = 'add';
}

class Achievements {
	public static function init()
	{
		// por grupos (20/12/2026): canciones, exploracion, cada mundo (con su danmaku) y muertes. Ver docs/specs/title-and-menu.md
		own('friday_night_play', true);
		own('ur_bad');
		own('ur_good');
		own('oversinging');
		own('hype');
		own('two_keys');
		// la primera cancion ganada con cada mecanica (PlayState.sawMechanic) y con cada dificultad de las altas (el usuario, 27/12/2026)
		own('first_5k');
		own('first_6k');
		own('first_drawing');
		own('first_soul');
		own('difficulty_7');
		own('difficulty_8');
		own('difficulty_9');
		own('difficulty_10');
		// la primera sesion con Raymond, acabada (24/12/2026): lo da el menu principal, la primera vez que se llega
		own('raymond_met', true);
		// sus cuatro finales (states/RaymondFinaleState), ocultos
		own('raymond_bad1', true);
		own('raymond_bad2', true);
		own('raymond_bad3', true);
		own('raymond_bad4', true);
		own('raymond_bad5', true);
		own('raymond_good', true);
		// exploracion (los da OverworldState.checkAchievements al entrar al mapa, si la partida ya los cumple)
		own('warp_zone');
		own('first_switch');
		own('first_item');
		own('first_secret');
		// cada mundo: world<N>_castle, _complete, _nohit y _spells (los dos ultimos, del danmaku de su castillo: sin que te den y todas sus cartas capturadas, en las partidas que hagan falta)
		own('world1_castle');
		own('world1_complete');
		own('world1_nohit');
		own('world1_spells');
		own('world2_castle');
		own('world2_complete');
		own('world2_nohit');
		own('world2_spells');
		own('world3_castle');
		own('world3_complete');
		own('world3_nohit');
		own('world3_spells');
		own('world4_castle');
		own('world4_complete');
		own('world4_nohit');
		own('world4_spells');
		own('world5_castle');
		own('world5_complete');
		own('world5_nohit');
		own('world5_spells');
		own('world6_castle');
		own('world6_complete');
		own('world6_nohit');
		own('world6_spells');
		own('world7_castle');
		own('world7_complete');
		own('world7_nohit');
		own('world7_spells');
		own('world8_castle');
		own('world8_complete');
		own('world8_nohit');
		own('world8_spells');
		own('world9_castle');
		own('world9_complete');
		own('world9_nohit');
		own('world9_spells');
		own('world10_castle');
		own('world10_complete');
		own('world10_nohit');
		own('world10_spells');
		own('world11_castle');
		own('world11_complete');
		own('world11_nohit');
		own('world11_spells');
		own('world12_castle');
		own('world12_complete');
		own('world12_nohit');
		own('world12_spells');
		own('world13_castle');
		own('world13_complete');
		own('world13_nohit');
		own('world13_spells');
		own('world14_castle');
		own('world14_complete');
		own('world14_nohit');
		own('world14_spells');
		own('world1x_complete');
		own('world2x_castle');
		own('world2x_complete');
		own('worldl_castle');
		own('worldl_complete');
		own('world3x_castle');
		own('world3x_complete');
		// star power (21/12/2026): se dan al volver al mapa, si la cuenta de OverworldData.starPower() ya llega (STAR_POWER_STEPS)
		own('star_power_1');
		own('star_power_8');
		own('star_power_30');
		own('star_power_50');
		own('star_power_67');
		own('star_power_70');
		own('star_power_120');
		own('star_power_200');
		own('star_power_350');
		own('star_power_432');
		// muertes en canciones (del mapa y de Freeplay; no las del danmaku): PlayState.countDeath
		own('death_1');
		own('death_10', false, 10);
		own('death_50', false, 50);
		own('death_67', false, 67);
		// los videos del game over de las canciones de Vocaloid (24/12/2026): todos los que haya en la carpeta. substates/VocaloidGameOver
		own('vocaloid_miku', false, videos('miku_'));
		own('vocaloid_teto', false, videos('teto_'));
		#if BASE_GAME_FILES
		own('debugger', true);
		#end
		#if (TITLE_SCREEN_EASTER_EGG || PSYCH_WATERMARKS)
		own('pessy_easter_egg', true);
		#end

		//dont delete this thing below
		_originalLength = _sortID + 1;
	}

	static function videos(who:String):Int
		return Std.int(Math.max(1, substates.VocaloidGameOver.list(who).length));

	/** Los escalones de star power con logro (`star_power_<n>`); los mira OverworldState.checkAchievements. */
	public static final STAR_POWER_STEPS:Array<Int> = [1, 8, 30, 50, 67, 70, 120, 200, 350, 432];

	public static var achievements:Map<String, Achievement> = new Map<String, Achievement>();
	public static var variables:Map<String, Float> = [];
	public static var achievementsUnlocked:Array<String> = [];
	private static var _firstLoad:Bool = true;

	public static function get(name:String):Achievement
		return achievements.get(name);
	public static function exists(name:String):Bool
		return achievements.exists(name);

	public static function load():Void
	{
		if(!_firstLoad) return;

		if(_originalLength < 0) init();

		if(FlxG.save.data != null) {
			if(FlxG.save.data.achievementsUnlocked != null)
				achievementsUnlocked = FlxG.save.data.achievementsUnlocked;

			var savedMap:Map<String, Float> = cast FlxG.save.data.achievementsVariables;
			if(savedMap != null)
			{
				for (key => value in savedMap)
				{
					variables.set(key, value);
				}
			}
			_firstLoad = false;
		}
	}

	public static function save():Void
	{
		FlxG.save.data.achievementsUnlocked = achievementsUnlocked;
		FlxG.save.data.achievementsVariables = variables;
	}
	
	public static function getScore(name:String):Float
		return _scoreFunc(name, GET);

	public static function setScore(name:String, value:Float, saveIfNotUnlocked:Bool = true):Float
		return _scoreFunc(name, SET, value, saveIfNotUnlocked);

	public static function addScore(name:String, value:Float = 1, saveIfNotUnlocked:Bool = true):Float
		return _scoreFunc(name, ADD, value, saveIfNotUnlocked);

	static function _scoreFunc(name:String, mode:AchievementOp, addOrSet:Float = 1, saveIfNotUnlocked:Bool = true):Float
	{
		if(!variables.exists(name))
			variables.set(name, 0);

		if(achievements.exists(name))
		{
			var achievement:Achievement = achievements.get(name);
			if(achievement.maxScore < 1) throw new Exception('Achievement has score disabled or is incorrectly configured: $name');

			if(achievementsUnlocked.contains(name)) return achievement.maxScore;

			var val = addOrSet;
			switch(mode)
			{
				case GET: return variables.get(name); //get
				case ADD: val += variables.get(name); //add
				default:
			}

			if(val >= achievement.maxScore)
			{
				unlock(name);
				val = achievement.maxScore;
			}
			variables.set(name, val);

			Achievements.save();
			if(saveIfNotUnlocked || val >= achievement.maxScore) FlxG.save.flush();
			return val;
		}
		return -1;
	}

	static var _lastUnlock:Int = -999;
	/** Dados ya, pero sin sonido ni aviso: salen con `showHeld`. */
	static var held:Array<String> = [];

	/** Lo da ya, por si se cierra el juego, y guarda su aviso para despues (los finales, hasta los creditos). */
	public static function unlockQuiet(name:String)
	{
		if (!achievements.exists(name) || isUnlocked(name)) return;
		achievementsUnlocked.push(name);
		held.push(name);
		Achievements.save();
		FlxG.save.flush();
	}

	/** Los avisos guardados. */
	public static function showHeld()
	{
		if (held.length < 1) return;
		FlxG.sound.play(Paths.sound('touhou/extend'), 0.5);
		_lastUnlock = openfl.Lib.getTimer();
		for (name in held.splice(0, held.length)) startPopup(name);
	}

	public static function unlock(name:String, autoStartPopup:Bool = true):String {
		if(!achievements.exists(name))
		{
			FlxG.log.error('Achievement "$name" does not exists!');
			throw new Exception('Achievement "$name" does not exists!');
			return null;
		}

		if(Achievements.isUnlocked(name)) return null;

		trace('Completed achievement "$name"');
		achievementsUnlocked.push(name);

		// earrape prevention
		var time:Int = openfl.Lib.getTimer();
		if(!EventSave.settling && Math.abs(time - _lastUnlock) >= 100) //If last unlocked happened in less than 100 ms (0.1s) ago, then don't play sound
		{
			FlxG.sound.play(Paths.sound('touhou/extend'), 0.5); // el del 1-Up, como al ganar estrellas
			_lastUnlock = time;
		}

		Achievements.save();
		FlxG.save.flush();

		if(autoStartPopup && !EventSave.settling) startPopup(name);
		return name;
	}

	inline public static function isUnlocked(name:String)
		return achievementsUnlocked.contains(name);

	@:allow(objects.AchievementPopup)
	private static var _popups:Array<AchievementPopup> = [];

	public static var showingPopups(get, never):Bool;
	public static function get_showingPopups()
		return _popups.length > 0;

	public static function startPopup(achieve:String, endFunc:Void->Void = null) {
		for (popup in _popups)
		{
			if(popup == null) continue;
			popup.intendedY += 150;
		}

		var newPop:AchievementPopup = new AchievementPopup(achieve, endFunc);
		_popups.push(newPop);
		//trace('Giving achievement ' + achieve);
	}

	// Map sorting cuz haxe is physically incapable of doing that by itself
	static var _sortID = 0;
	static var _originalLength = -1;
	/** Uno del juego, con su nombre y su descripcion de data/descriptions.json (Descriptions). `top`: hasta cuanto cuenta, si va contando. */
	static function own(id:String, hidden:Bool = false, top:Float = 0)
	{
		var data:Achievement = {name: Descriptions.name('achievements', id), description: Descriptions.text('achievements', id)};
		if (hidden) data.hidden = true;
		if (top > 0)
		{
			data.maxScore = top;
			data.maxDecimals = 0;
		}
		createAchievement(id, data);
	}

	public static function createAchievement(name:String, data:Achievement, ?mod:String = null)
	{
		data.ID = _sortID;
		data.mod = mod;
		achievements.set(name, data);
		_sortID++;
	}

	#if MODS_ALLOWED
	public static function reloadList()
	{
		// remove modded achievements
		if((_sortID + 1) > _originalLength)
			for (key => value in achievements)
				if(value.mod != null)
					achievements.remove(key);

		_sortID = _originalLength-1;

		var modLoaded:String = Mods.currentModDirectory;
		Mods.currentModDirectory = null;
		loadAchievementJson(Paths.mods('data/achievements.json'));
		for (i => mod in Mods.parseList().enabled)
		{
			Mods.currentModDirectory = mod;
			loadAchievementJson(Paths.mods('$mod/data/achievements.json'));
		}
		Mods.currentModDirectory = modLoaded;
	}

	inline static function loadAchievementJson(path:String, addMods:Bool = true)
	{
		var retVal:Array<Dynamic> = null;
		if(FileSystem.exists(path)) {
			try {
				var rawJson:String = File.getContent(path).trim();
				if(rawJson != null && rawJson.length > 0) retVal = tjson.TJSON.parse(rawJson); //Json.parse('{"achievements": $rawJson}').achievements;
				
				if(addMods && retVal != null)
				{
					for (i in 0...retVal.length)
					{
						var achieve:Dynamic = retVal[i];
						if(achieve == null)
						{
							var errorTitle = 'Mod name: ' + Mods.currentModDirectory != null ? Mods.currentModDirectory : "None";
							var errorMsg = 'Achievement #${i+1} is invalid.';
							#if windows
							lime.app.Application.current.window.alert(errorMsg, errorTitle);
							#end
							trace('$errorTitle - $errorMsg');
							continue;
						}

						var key:String = achieve.save;
						if(key == null || key.trim().length < 1)
						{
							var errorTitle = 'Error on Achievement: ' + (achieve.name != null ? achieve.name : achieve.save);
							var errorMsg = 'Missing valid "save" value.';
							#if windows
							lime.app.Application.current.window.alert(errorMsg, errorTitle);
							#end
							trace('$errorTitle - $errorMsg');
							continue;
						}
						key = key.trim();
						if(achievements.exists(key)) continue;

						createAchievement(key, achieve, Mods.currentModDirectory);
					}
				}
			} catch(e:Dynamic) {
				var errorTitle = 'Mod name: ' + Mods.currentModDirectory != null ? Mods.currentModDirectory : "None";
				var errorMsg = 'Error loading achievements.json: $e';
				#if windows
				lime.app.Application.current.window.alert(errorMsg, errorTitle);
				#end
				trace('$errorTitle - $errorMsg');
			}
		}
		return retVal;
	}
	#end

	#if LUA_ALLOWED
	public static function addLuaCallbacks(lua:State)
	{
		Lua_helper.add_callback(lua, "getAchievementScore", function(name:String):Float
		{
			if(!achievements.exists(name))
			{
				FunkinLua.luaTrace('getAchievementScore: Couldnt find achievement: $name', false, false, FlxColor.RED);
				return -1;
			}
			return getScore(name);
		});
		Lua_helper.add_callback(lua, "setAchievementScore", function(name:String, ?value:Float = 0, ?saveIfNotUnlocked:Bool = true):Float
		{
			if(!achievements.exists(name))
			{
				FunkinLua.luaTrace('setAchievementScore: Couldnt find achievement: $name', false, false, FlxColor.RED);
				return -1;
			}
			return setScore(name, value, saveIfNotUnlocked);
		});
		Lua_helper.add_callback(lua, "addAchievementScore", function(name:String, ?value:Float = 1, ?saveIfNotUnlocked:Bool = true):Float
		{
			if(!achievements.exists(name))
			{
				FunkinLua.luaTrace('addAchievementScore: Couldnt find achievement: $name', false, false, FlxColor.RED);
				return -1;
			}
			return addScore(name, value, saveIfNotUnlocked);
		});
		Lua_helper.add_callback(lua, "unlockAchievement", function(name:String):Dynamic
		{
			if(!achievements.exists(name))
			{
				FunkinLua.luaTrace('unlockAchievement: Couldnt find achievement: $name', false, false, FlxColor.RED);
				return null;
			}
			return unlock(name);
		});
		Lua_helper.add_callback(lua, "isAchievementUnlocked", function(name:String):Dynamic
		{
			if(!achievements.exists(name))
			{
				FunkinLua.luaTrace('isAchievementUnlocked: Couldnt find achievement: $name', false, false, FlxColor.RED);
				return null;
			}
			return isUnlocked(name);
		});
		Lua_helper.add_callback(lua, "achievementExists", function(name:String) return achievements.exists(name));
	}
	#end
}
#end