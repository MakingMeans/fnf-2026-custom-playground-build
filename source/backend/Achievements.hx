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
		createAchievement('friday_night_play',		{name: "Freaky on a Friday Night", description: "Play on a Friday... Night.", hidden: true});
		createAchievement('ur_bad',					{name: "What a Funkin' Disaster!", description: "Complete a Song with a rating lower than 30%."});
		createAchievement('ur_good',				{name: "Perfectionist", description: "Complete a Song with a rating of 95% or more."});
		createAchievement('oversinging', 			{name: "Oversinging Much...?", description: "Sing for 10 seconds without going back to Idle."});
		createAchievement('hype',					{name: "Hyperactive", description: "Finish a Song without going back to Idle."});
		createAchievement('two_keys',				{name: "Just the Two of Us", description: "Finish a Song pressing only two keys."});
		// la primera sesion con Raymond, acabada (24/12/2026): lo da el menu principal, la primera vez que se llega
		createAchievement('raymond_met',			{name: "Shady Download", description: "Meet Raymond. She already knew you.", hidden: true});
		// sus cuatro finales (states/RaymondFinaleState), ocultos
		createAchievement('raymond_bad1',			{name: "Desk Ornament", description: "See the first bad ending.", hidden: true});
		createAchievement('raymond_bad2',			{name: "Still Running", description: "See the second bad ending.", hidden: true});
		createAchievement('raymond_bad3',			{name: "Access Denied", description: "See the third bad ending.", hidden: true});
		createAchievement('raymond_bad4',			{name: "Last Drop", description: "Lose everything to Buggy.", hidden: true});
		createAchievement('raymond_bad5',			{name: "On a Short Leash", description: "Bring a curse to the wrong door.", hidden: true});
		createAchievement('raymond_good',			{name: "End Task", description: "See the good ending.", hidden: true});
		// exploracion (los da OverworldState.checkAchievements al entrar al mapa, si la partida ya los cumple)
		createAchievement('warp_zone',				{name: "Welcome to the Warp Zone", description: "Visit the Warp Zone."});
		createAchievement('first_switch',			{name: "Click!", description: "Press your first switch."});
		createAchievement('first_item',				{name: "Open the Box", description: "Use your first item."});
		createAchievement('first_secret',			{name: "Something's Off...", description: "Find your first secret exit."});
		// cada mundo: world<N>_castle, _complete, _nohit y _nobomb (los dos ultimos, del danmaku de su castillo)
		createAchievement('world1_castle',			{name: "Let There Be Victory", description: "Beat the castle of the Meadow of Harmony."});
		createAchievement('world1_complete',		{name: "Pure Harmony", description: "Get every star and both secret exits\nin the Meadow of Harmony."});
		createAchievement('world1_nohit',			{name: "Untouched Wings", description: "Beat the castle danmaku of the Meadow\nof Harmony without getting hit."});
		createAchievement('world1_nobomb',			{name: "No Fireworks", description: "Beat the castle danmaku of the Meadow\nof Harmony without using a bomb."});
		createAchievement('world2_castle',			{name: "Over the Edge", description: "Beat the castle of the Ripped Cliffs."});
		createAchievement('world2_complete',		{name: "Not a Stone Unturned", description: "Get every star and every secret exit\nin the Ripped Cliffs."});
		createAchievement('world2_nohit',			{name: "Light on the Rocks", description: "Beat the castle danmaku of the Ripped\nCliffs without getting hit."});
		createAchievement('world2_nobomb',			{name: "Bare Hands", description: "Beat the castle danmaku of the Ripped\nCliffs without using a bomb."});
		createAchievement('world3_castle',			{name: "Forged in Blue", description: "Beat the castle of Iron Blue."});
		createAchievement('world3_complete',		{name: "Iron to the Core", description: "Get every star and every secret exit\nin Iron Blue."});
		createAchievement('world3_nohit',			{name: "Blue Steel", description: "Beat the castle danmaku of Iron Blue\nwithout getting hit."});
		createAchievement('world3_nobomb',			{name: "No Sparks Flew", description: "Beat the castle danmaku of Iron Blue\nwithout using a bomb."});
		createAchievement('world4_castle',			{name: "Seeing Red", description: "Beat the last castle of Paths of Ruin."});
		createAchievement('world4_complete',		{name: "Nothing Left to Burn", description: "Get every star and every secret exit\nin Paths of Ruin."});
		createAchievement('world4_nohit',			{name: "Through the Fire", description: "Beat the castle danmaku of Paths of Ruin\nwithout getting hit."});
		createAchievement('world4_nobomb',			{name: "Lights Out", description: "Beat the castle danmaku of Paths of Ruin\nwithout using a bomb."});
		createAchievement('world5_castle',			{name: "Heart of Iron", description: "Beat the castle of Metallic Madness."});
		createAchievement('world5_complete',		{name: "Every Last Bolt", description: "Get every star and every secret exit\nin Metallic Madness."});
		createAchievement('world5_nohit',			{name: "Not a Scratch", description: "Beat the castle danmaku of Metallic Madness\nwithout getting hit."});
		createAchievement('world5_nobomb',			{name: "Sharper Than Knives", description: "Beat the castle danmaku of Metallic Madness\nwithout using a bomb."});
		createAchievement('world6_castle',			{name: "Bad Dream", description: "Beat the castle of the Mad Forest."});
		createAchievement('world6_complete',		{name: "Out of the Woods", description: "Get every star and every secret exit\nin the Mad Forest."});
		createAchievement('world6_nohit',			{name: "Not a Leaf Fell", description: "Beat the castle danmaku of the Mad Forest\nwithout getting hit."});
		createAchievement('world6_nobomb',			{name: "Silent Night", description: "Beat the castle danmaku of the Mad Forest\nwithout using a bomb."});
		createAchievement('world7_castle',			{name: "Broken Mirror", description: "Beat the castle of Lament of Innocence."});
		createAchievement('world7_complete',		{name: "No Innocence Left", description: "Get every star and every secret exit\nin Lament of Innocence."});
		createAchievement('world7_nohit',			{name: "Unseen in the Dark", description: "Beat the castle danmaku of Lament of\nInnocence without getting hit."});
		createAchievement('world7_nobomb',			{name: "By Moonlight Alone", description: "Beat the castle danmaku of Lament of\nInnocence without using a bomb."});
		createAchievement('world8_castle',			{name: "Black Belt", description: "Beat the castle of Tropic of LARPing."});
		createAchievement('world8_complete',		{name: "Method Actor", description: "Get every star and every secret exit\nin Tropic of LARPing."});
		createAchievement('world8_nohit',			{name: "Untouched by the Tide", description: "Beat the castle danmaku of Tropic of\nLARPing without getting hit."});
		createAchievement('world8_nobomb',			{name: "Empty Hand", description: "Beat the castle danmaku of Tropic of\nLARPing without using a bomb."});
		createAchievement('world9_castle',			{name: "Fire Alarm", description: "Beat the last castle of Niagara Falls."});
		createAchievement('world9_complete',		{name: "Over the Falls", description: "Get every star and every secret exit\nin Niagara Falls."});
		createAchievement('world9_nohit',			{name: "Not a Drop", description: "Beat the castle danmaku of Niagara Falls\nwithout getting hit."});
		createAchievement('world9_nobomb',			{name: "Against the Current", description: "Beat the castle danmaku of Niagara Falls\nwithout using a bomb."});
		createAchievement('world10_castle',		{name: "Free Download", description: "Beat the last castle of the Dwelling of\nDoom."});
		createAchievement('world10_complete',		{name: "Doom Sweet Doom", description: "Get every star and every secret exit in\nthe Dwelling of Doom."});
		createAchievement('world10_nohit',			{name: "Dry Feet", description: "Beat the castle danmaku of the Dwelling of\nDoom without getting hit."});
		createAchievement('world10_nobomb',		{name: "Hold Your Breath", description: "Beat the castle danmaku of the Dwelling of\nDoom without using a bomb."});
		createAchievement('world11_castle',		{name: "Skyfall", description: "Beat the last castle of the Sky Sanctuary."});
		createAchievement('world11_complete',		{name: "Cloud Nine", description: "Get every star and every secret exit in\nthe Sky Sanctuary."});
		createAchievement('world11_nohit',			{name: "Fresh Snow", description: "Beat the castle danmaku of the Sky\nSanctuary without getting hit."});
		createAchievement('world11_nobomb',		{name: "Snowball Fight", description: "Beat the castle danmaku of the Sky\nSanctuary without using a bomb."});
		createAchievement('world12_castle',		{name: "Trick or Treat", description: "Beat the castle of the Circle of the Moon."});
		createAchievement('world12_complete',		{name: "Full Moon", description: "Get every star and every secret exit in\nthe Circle of the Moon."});
		createAchievement('world12_nohit',			{name: "Moonwalk", description: "Beat the castle danmaku of the Circle of\nthe Moon without getting hit."});
		createAchievement('world12_nobomb',		{name: "One Small Step", description: "Beat the castle danmaku of the Circle of\nthe Moon without using a bomb."});
		createAchievement('world13_castle',		{name: "Let There Be Dark", description: "Beat the skull castle of the Valley of\nDespair."});
		createAchievement('world13_complete',		{name: "Despair No More", description: "Get every star and every secret exit in\nthe Valley of Despair."});
		createAchievement('world13_nohit',			{name: "Sunscreen", description: "Beat the castle danmaku of the Valley of\nDespair without getting hit."});
		createAchievement('world13_nobomb',		{name: "Nuclear Treaty", description: "Beat the castle danmaku of the Valley of\nDespair without using a bomb."});
		createAchievement('world14_castle',		{name: "Triple Victory", description: "Beat the dread castle of the Abyss of\nSorrow."});
		createAchievement('world14_complete',		{name: "Bottom of the Abyss", description: "Get every star and every secret exit in\nthe Abyss of Sorrow."});
		createAchievement('world14_nohit',			{name: "Bloodless", description: "Beat the castle danmaku of the Abyss of\nSorrow without getting hit."});
		createAchievement('world14_nobomb',		{name: "No Garlic Needed", description: "Beat the castle danmaku of the Abyss of\nSorrow without using a bomb."});
		createAchievement('world1x_complete',		{name: "Golden Hour", description: "Get every star and every secret exit in\nthe Twilight Pass."});
		createAchievement('world2x_castle',		{name: "No More Mondays", description: "Beat the castle of the Belmont Pass."});
		createAchievement('world2x_complete',		{name: "Family Tradition", description: "Get every star and every secret exit in\nthe Belmont Pass."});
		createAchievement('worldl_castle',			{name: "Shrine Visit", description: "Beat the castle of the Lost World."});
		createAchievement('worldl_complete',		{name: "Lost and Found", description: "Get every star and every secret exit in\nthe Lost World."});
		createAchievement('world3x_castle',		{name: "Last Dance", description: "Beat the castle of the Rondo of Return."});
		createAchievement('world3x_complete',		{name: "Full Circle", description: "Get every star and every secret exit in\nthe Rondo of Return."});
		// star power (21/12/2026): se dan al volver al mapa, si la cuenta de OverworldData.starPower() ya llega (STAR_POWER_STEPS)
		createAchievement('star_power_1',			{name: "A Star Is Born", description: "Reach 1 star power."});
		createAchievement('star_power_8',			{name: "Star Collector", description: "Reach 8 star power."});
		createAchievement('star_power_30',			{name: "Constellation", description: "Reach 30 star power."});
		createAchievement('star_power_50',			{name: "Halfway to the Sky", description: "Reach 50 star power."});
		createAchievement('star_power_67',			{name: "Six Seven Stars", description: "Reach 67 star power."});
		createAchievement('star_power_70',			{name: "Seventy Shining", description: "Reach 70 star power."});
		createAchievement('star_power_120',			{name: "Every Star in the Sky", description: "Reach 120 star power."});
		createAchievement('star_power_200',		{name: "Respect", description: "Reach 200 star power."});
		createAchievement('star_power_350',		{name: "Brighter Than Her", description: "Reach 350 star power."});
		createAchievement('star_power_420',		{name: "There Are No More Stars", description: "Reach 420 star power."});
		// muertes en canciones (del mapa y de Freeplay; no las del danmaku): PlayState.countDeath
		createAchievement('death_1',				{name: "First Blue Balls", description: "Die for the first time."});
		createAchievement('death_10',				{name: "Getting Used to It", description: "Die 10 times.", maxScore: 10, maxDecimals: 0});
		createAchievement('death_50',				{name: "Still Standing?", description: "Die 50 times.", maxScore: 50, maxDecimals: 0});
		createAchievement('death_67',				{name: "Six Seven", description: "Die 67 times.", maxScore: 67, maxDecimals: 0});
		// los videos del game over de las canciones de Vocaloid (24/12/2026): todos los que haya en la carpeta. substates/VocaloidGameOver
		createAchievement('vocaloid_miku',			{name: "Number One Princess", description: "See every Miku game over.", maxScore: videos('miku_'), maxDecimals: 0});
		createAchievement('vocaloid_teto',			{name: "Teto Territory", description: "See every Teto game over.", maxScore: videos('teto_'), maxDecimals: 0});
		#if BASE_GAME_FILES
		createAchievement('debugger',				{name: "Debugger", description: "Beat the \"Test\" Stage from the Chart Editor.", hidden: true});
		#end
		#if (TITLE_SCREEN_EASTER_EGG || PSYCH_WATERMARKS)
		createAchievement('pessy_easter_egg',		{name: "Engine Gal Pal", description: "Teehee, you found me~!", hidden: true});
		#end

		//dont delete this thing below
		_originalLength = _sortID + 1;
	}

	static function videos(who:String):Int
		return Std.int(Math.max(1, substates.VocaloidGameOver.list(who).length));

	/** Los escalones de star power con logro (`star_power_<n>`); los mira OverworldState.checkAchievements. */
	public static final STAR_POWER_STEPS:Array<Int> = [1, 8, 30, 50, 67, 70, 120, 200, 350, 420];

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