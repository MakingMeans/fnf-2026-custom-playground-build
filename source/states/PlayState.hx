package states;

import backend.Cards;
import backend.Highscore;
import backend.Items;
import backend.StageData;
import backend.WeekData;
import backend.Song;
import backend.Rating;

import flixel.FlxBasic;
import flixel.FlxObject;
import flixel.FlxSubState;
import flixel.util.FlxSort;
import flixel.util.FlxStringUtil;
import flixel.util.FlxSave;
import flixel.input.keyboard.FlxKey;
import flixel.animation.FlxAnimationController;
import lime.utils.Assets;
import openfl.utils.Assets as OpenFlAssets;
import openfl.events.KeyboardEvent;
import haxe.Json;

import cutscenes.DialogueBoxPsych;

import states.StoryMenuState;
import states.FreeplayState;
import states.editors.ChartingState;
import states.editors.CharacterEditorState;

import substates.PauseSubState;
import substates.GameOverSubstate;

#if !flash
import openfl.filters.ShaderFilter;
#end

import shaders.ErrorHandledShader;

import objects.VideoSprite;
import objects.Note.EventNote;
import objects.*;
import states.stages.*;
import states.stages.objects.*;

#if LUA_ALLOWED
import psychlua.*;
#else
import psychlua.LuaUtils;
import psychlua.HScript;
#end

#if HSCRIPT_ALLOWED
import psychlua.HScript.HScriptInfos;
import crowplexus.iris.Iris;
import crowplexus.hscript.Expr.Error as IrisError;
import crowplexus.hscript.Printer;
#end

/**
 * This is where all the Gameplay stuff happens and is managed
 *
 * here's some useful tips if you are making a mod in source:
 *
 * If you want to add your stage to the game, copy states/stages/Template.hx,
 * and put your stage code there, then, on PlayState, search for
 * "switch (curStage)", and add your stage to that list.
 *
 * If you want to code Events, you can either code it on a Stage file or on PlayState, if you're doing the latter, search for:
 *
 * "function eventPushed" - Only called *one time* when the game loads, use it for precaching events that use the same assets, no matter the values
 * "function eventPushedUnique" - Called one time per event, use it for precaching events that uses different assets based on its values
 * "function eventEarlyTrigger" - Used for making your event start a few MILLISECONDS earlier
 * "function triggerEvent" - Called when the song hits your event's timestamp, this is probably what you were looking for
**/
class PlayState extends MusicBeatState
{
	public static var STRUM_X = 42;
	public static var STRUM_X_MIDDLESCROLL = -278;

	public static var ratingStuff:Array<Dynamic> = [
		['You Suck!', 0.2], //From 0% to 19%
		['Shit', 0.4], //From 20% to 39%
		['Bad', 0.5], //From 40% to 49%
		['Bruh', 0.6], //From 50% to 59%
		['Meh', 0.69], //From 60% to 68%
		['Nice', 0.7], //69%
		['Good', 0.8], //From 70% to 79%
		['Great', 0.9], //From 80% to 89%
		['Sick!', 1], //From 90% to 99%
		['Perfect!!', 1] //The value on this one isn't used actually, since Perfect is always "1"
	];

	//event variables
	private var isCameraOnForcedPos:Bool = false;

	public var boyfriendMap:Map<String, Character> = new Map<String, Character>();
	public var dadMap:Map<String, Character> = new Map<String, Character>();
	public var gfMap:Map<String, Character> = new Map<String, Character>();

	#if HSCRIPT_ALLOWED
	public var hscriptArray:Array<HScript> = [];
	#end

	public var BF_X:Float = 770;
	public var BF_Y:Float = 100;
	public var DAD_X:Float = 100;
	public var DAD_Y:Float = 100;
	public var GF_X:Float = 400;
	public var GF_Y:Float = 130;

	public var songSpeedTween:FlxTween;
	public var songSpeed(default, set):Float = 1;
	public var songSpeedType:String = "multiplicative";
	public var noteKillOffset:Float = 350;

	public var playbackRate(default, set):Float = 1;

	public var boyfriendGroup:FlxSpriteGroup;
	public var dadGroup:FlxSpriteGroup;
	public var gfGroup:FlxSpriteGroup;
	public static var curStage:String = '';
	public static var stageUI(default, set):String = "normal";
	public static var uiPrefix:String = "";
	public static var uiPostfix:String = "";
	public static var isPixelStage(get, never):Bool;

	@:noCompletion
	static function set_stageUI(value:String):String
	{
		uiPrefix = uiPostfix = "";
		if (value != "normal")
		{
			uiPrefix = value.split("-pixel")[0].trim();
			if (value == "pixel" || value.endsWith("-pixel")) uiPostfix = "-pixel";
		}
		return stageUI = value;
	}

	@:noCompletion
	static function get_isPixelStage():Bool
		return stageUI == "pixel" || stageUI.endsWith("-pixel");

	public static var SONG:SwagSong = null;
	public static var isStoryMode:Bool = false;
	public static var storyWeek:Int = 0;
	public static var storyPlaylist:Array<String> = [];
	public static var storyDifficulty:Int = 0;

	public var spawnTime:Float = 2000;

	public var inst:FlxSound;
	public var vocals:FlxSound;
	public var opponentVocals:FlxSound;

	public var dad:Character = null;
	public var gf:Character = null;
	public var boyfriend:Character = null;

	public var notes:FlxTypedGroup<Note>;
	public var unspawnNotes:Array<Note> = [];
	public var eventNotes:Array<EventNote> = [];

	public var camFollow:FlxObject;
	private static var prevCamFollow:FlxObject;

	public var strumLineNotes:FlxTypedGroup<StrumNote> = new FlxTypedGroup<StrumNote>();
	public var opponentStrums:FlxTypedGroup<StrumNote> = new FlxTypedGroup<StrumNote>();
	public var playerStrums:FlxTypedGroup<StrumNote> = new FlxTypedGroup<StrumNote>();
	public var grpNoteSplashes:FlxTypedGroup<NoteSplash> = new FlxTypedGroup<NoteSplash>();

	public var camZooming:Bool = false;
	public var camZoomingMult:Float = 1;
	public var camZoomingDecay:Float = 1;
	private var curSong:String = "";

	public var gfSpeed:Int = 1;
	public var health(default, set):Float = 1;
	public var combo:Int = 0;

	public var healthBar:Bar;
	public var timeBar:Bar;
	var songPercent:Float = 0;

	public var ratingsData:Array<Rating> = Rating.loadDefault();

	private var generatedMusic:Bool = false;
	public var endingSong:Bool = false;
	public var startingSong:Bool = false;
	private var updateTime:Bool = true;
	public static var changedDifficulty:Bool = false;
	public static var chartingMode:Bool = false;

	//Gameplay settings
	public var healthGain:Float = 1;
	public var healthLoss:Float = 1;

	public var guitarHeroSustains:Bool = false;
	public var instakillOnMiss:Bool = false;
	public var cpuControlled:Bool = false;
	/** Las mecanicas con logro que han salido en esta cancion ('5k', '6k', 'drawing', 'soul'): se dan al ganarla. */
	var mechanics:Array<String> = [];
	public function sawMechanic(name:String)
		if (!mechanics.contains(name)) mechanics.push(name);

	/** Las mecanicas (esquivas, alma, ESPACIO...) las hace el bot: con botplay, o el beta tester (backend/BetaTester) cuando esta atento. */
	public var autoMechanics(get, never):Bool;
	inline function get_autoMechanics():Bool return cpuControlled #if debug || backend.BetaTester.reacts() #end;
	public var practiceMode:Bool = false;
	public var pressMissDamage:Float = 0.05;

	public var botplaySine:Float = 0;
	public var botplayTxt:FlxText;

	public var iconP1:HealthIcon;
	public var iconP2:HealthIcon;
	public var camHUD:FlxCamera;
	public var camGame:FlxCamera;
	public var camOther:FlxCamera;
	public var cameraSpeed:Float = 1;

	public var songScore:Int = 0;
	public var songHits:Int = 0;
	public var songMisses:Int = 0;
	/** Los fallos que se ha comido un objeto (la primera Eraser y los anillos del Old Ring): para las estrellas no cuentan (el, 27/12/2026). */
	public var forgivenMisses:Int = 0;
	/** Los fallos que miran las misiones del mapa. */
	public inline function starMisses():Int
		return Std.int(Math.max(0, songMisses - forgivenMisses));
	public var scoreTxt:FlxText;
	var timeTxt:FlxText;
	var scoreTxtTween:FlxTween;

	public static var campaignScore:Int = 0;
	public static var campaignMisses:Int = 0;
	public static var seenCutscene:Bool = false;
	public static var deathCounter:Int = 0;

	public var defaultCamZoom:Float = 1.05;

	// how big to stretch the pixel art assets
	public static var daPixelZoom:Float = 6;
	private var singAnimations:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];

	public var inCutscene:Bool = false;
	public var skipCountdown:Bool = false;
	var songLength:Float = 0;

	public var boyfriendCameraOffset:Array<Float> = null;
	public var opponentCameraOffset:Array<Float> = null;
	public var girlfriendCameraOffset:Array<Float> = null;

	#if DISCORD_ALLOWED
	// Discord RPC variables
	var storyDifficultyText:String = "";
	var detailsText:String = "";
	var detailsPausedText:String = "";
	#end

	//Achievement shit
	var keysPressed:Array<Int> = [];
	var boyfriendIdleTime:Float = 0.0;
	var boyfriendIdled:Bool = false;

	// Lua shit
	public static var instance:PlayState;
	#if LUA_ALLOWED public var luaArray:Array<FunkinLua> = []; #end

	#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
	private var luaDebugGroup:FlxTypedGroup<psychlua.DebugLuaText>;
	#end
	public var introSoundsSuffix:String = '';

	// Less laggy controls
	private var keysArray:Array<String>;
	public var songName:String;

	// Callbacks for stages
	public var startCallback:Void->Void = null;
	/** La cancion la empieza su escenario (BaseStage.setStartCallback): lleva algo antes. */
	public var customStart:Bool = false;
	public var endCallback:Void->Void = null;

	private static var _lastLoadedModDirectory:String = '';
	public static var nextReloadAll:Bool = false;
	override public function create()
	{
		//trace('Playback Rate: ' + playbackRate);
		_lastLoadedModDirectory = Mods.currentModDirectory;
		Paths.clearStoredMemory();
		if(nextReloadAll)
		{
			Paths.clearUnusedMemory();
			Language.reloadPhrases();
		}
		nextReloadAll = false;

		startCallback = startCountdown;
		endCallback = endSong;

		// for lua
		instance = this;

		PauseSubState.songName = null; //Reset to default
		playbackRate = ClientPrefs.getGameplaySetting('songspeed');

		keysArray = [
			'note_left',
			'note_down',
			'note_up',
			'note_right'
		];

		if(FlxG.sound.music != null)
			FlxG.sound.music.stop();

		// Gameplay settings
		healthGain = ClientPrefs.getGameplaySetting('healthgain');
		healthLoss = ClientPrefs.getGameplaySetting('healthloss');
		instakillOnMiss = ClientPrefs.getGameplaySetting('instakill');
		practiceMode = ClientPrefs.getGameplaySetting('practice');
		cpuControlled = ClientPrefs.getGameplaySetting('botplay');
		guitarHeroSustains = ClientPrefs.data.guitarHeroSustains;

		backend.TestKeys.startSong();
		// las maldiciones de Raymond (docs/specs/curses.md): antes que las cartas y los objetos, que miran las suyas
		Curses.startSong(states.OverworldState.fromOverworld);
		// las cartas del inventario: las equipadas, si la cancion se ha abierto desde el mapa, o las de Freeplay (docs/specs/cards.md)
		Cards.startSong(states.OverworldState.fromOverworld);
		// y los objetos en uso (docs/specs/items.md): el aceite y los tes hacen que cada nota cure mas; la tirita y la placa, que
		// los fallos quiten menos
		Items.startSong(states.OverworldState.fromOverworld);
		backend.FourKeys.startSong(Song.loadedSongName, states.OverworldState.fromOverworld); // el Heart Locket: en 4 teclas
		gearStart = Cards.active.concat(Items.active); // un bloque morado mete su carta a media cancion: esa no cuenta
		// las cartas reformadas (20/12/2026): la verde hace que cada nota cure la mitad; lo demas, donde actua (buscar `Cards.on(`).
		// Lo que cobran (la media cura, el tope, el reloj, el bloqueo...), con `Cards.pays`: ni con la Bible, ni con NO NERF, ni si lo presta un objeto
		if (Cards.pays('green')) healthGain *= Cards.GREEN_HEAL;
		purpleCap = Cards.pays('purple');
		orangeClock = Cards.pays('orange');
		brownLock = Cards.pays('brown');
		healthGain *= Items.healMultiplier();
		if (Items.hitWindow() > 1) for (rating in ratingsData) rating.hitWindow *= Items.hitWindow(); // Moon Dial y Tarnished Oil: ventanas mas anchas
		healthLoss *= Items.damageMultiplier(); // tambien la calavera
		tapeOn = substates.RewindSubState.begin();
		mushroomLeft = Items.MUSHROOM_SHIELD * Items.count(Items.SUPER_MUSHROOM);

		// var gameCam:FlxCamera = FlxG.camera;
		camGame = initPsychCamera();
		camHUD = new FlxCamera();
		camOther = new FlxCamera();
		camHUD.bgColor.alpha = 0;
		camOther.bgColor.alpha = 0;

		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camOther, false);

		persistentUpdate = true;
		persistentDraw = true;

		Conductor.mapBPMChanges(SONG);
		Conductor.bpm = SONG.bpm;

		#if DISCORD_ALLOWED
		// String that contains the mode defined here so it isn't necessary to call changePresence for each mode
		storyDifficultyText = Difficulty.getString();

		if (isStoryMode)
			detailsText = "Story Mode: " + WeekData.getCurrentWeek().weekName;
		else
			detailsText = "Freeplay";

		// String for when the game is paused
		detailsPausedText = "Paused - " + detailsText;
		#end

		GameOverSubstate.resetVariables();
		states.OverworldState.songSecret = false; // salida secreta que decide la cancion (la pone su escenario)
		states.OverworldState.songKeys = []; // llaves recogidas en la cancion: solo cuentan si se acaba
		songName = Paths.formatToSongPath(SONG.song);
		if(SONG.stage == null || SONG.stage.length < 1)
			SONG.stage = StageData.vanillaSongStage(Paths.formatToSongPath(Song.loadedSongName));

		curStage = SONG.stage;

		var stageData:StageFile = StageData.getStageFile(curStage);
		defaultCamZoom = stageData.defaultZoom;

		stageUI = "normal";
		if (stageData.stageUI != null && stageData.stageUI.trim().length > 0)
			stageUI = stageData.stageUI;
		else if (stageData.isPixelStage == true) //Backward compatibility
			stageUI = "pixel";

		BF_X = stageData.boyfriend[0];
		BF_Y = stageData.boyfriend[1];
		GF_X = stageData.girlfriend[0];
		GF_Y = stageData.girlfriend[1];
		DAD_X = stageData.opponent[0];
		DAD_Y = stageData.opponent[1];

		if(stageData.camera_speed != null)
			cameraSpeed = stageData.camera_speed;

		boyfriendCameraOffset = stageData.camera_boyfriend;
		if(boyfriendCameraOffset == null) //Fucks sake should have done it since the start :rolling_eyes:
			boyfriendCameraOffset = [0, 0];

		opponentCameraOffset = stageData.camera_opponent;
		if(opponentCameraOffset == null)
			opponentCameraOffset = [0, 0];

		girlfriendCameraOffset = stageData.camera_girlfriend;
		if(girlfriendCameraOffset == null)
			girlfriendCameraOffset = [0, 0];

		boyfriendGroup = new FlxSpriteGroup(BF_X, BF_Y);
		dadGroup = new FlxSpriteGroup(DAD_X, DAD_Y);
		gfGroup = new FlxSpriteGroup(GF_X, GF_Y);

		switch (curStage)
		{
			case 'stage': new StageWeek1(); //Tutorial / stage por defecto
			case 'turmoilsweep': new TurmoilSweep(); //Last Course (Mario's Madness)
			case 'superbad': new SuperBad(); //Bad Day (Mario's Madness)
			case 'fleetw': new FleetwayStage(); //chaos (Vs Sonic.exe)
			case 'majin': new MajinStage(); //endless-us (Vs Sonic.exe)
			case 'mazin': new MazinStage(); //endless-jp (Vs Sonic.exe)
			case 'landstage': new LandStage(); //Golden Land (Mario's Madness)
			case 'piracy': new PiracyStage(); //No Party (Mario's Madness)
			case 'hakurei-ii': new HakureiStage(); //Hakurei II (Codename Engine)
			case 'gorefield-ultrasansfield': new UltraFieldStage(); //Ultra Field (Gorefield, Codename Engine)
			case 'gorefield-sans': new MondaylovaniaStage(); //Mondaylovania (Gorefield, Codename Engine)
			case 'gorefield-god': new CataclysmStage(); //Cataclysm (Gorefield, Codename Engine)
			case 'gorefield-patella': new CatPatellaStage(); //Cat Patella (Gorefield, Codename Engine)
			case 'secretbg': new SecretStage(); //Dictator (Mario's Madness)
			case 'demiseport': new DemiseStage(); //Demise (Mario's Madness)
			case 'choma': new ChomaStage(); //Choma (Indie Cross: Crossed Out)
			case 'pf-concert': new FantasyGirlStage(); //Fantasy Girl 01 (Hatsune Miku: Project Funkin)
			case 'pf-concert2': new FutureSoundStage(); //Future Sound (Hatsune Miku: Project Funkin)
			case 'bk-garage': new LaunchSequenceStage(); //Launch Sequence (Evil B01-K1LL3R)
			case 'killbind-garage': new KillbindStage(); //Killbind (Evil B01-K1LL3R)
			case 'star-gamble': new StarGambleStage(); //Star Gamble (Petrifying Plumbers), la de Buggy
			case 'bikini-pool-parti': new PoolPartiStage(); //Pool-Parti (Bikini Horrors, Codename Engine)
			case 'pandemonium': new TequillaStage(); //Swing's Hell Tequilla (Goddess Reflux Funkin, Codename Engine)
			case 'wiik4': new Wiik4Stage(); //Night of Nights (Classic) (FNF 2024 Copy-Paste)
			case 'cp-vecindad': new VecindadStage(); //Su Vecindad (FNF 2024 Copy-Paste)
			case 'cp-trialgrounds': new TrialgroundsStage(); //Blackened (FNF 2024 Copy-Paste)
			case 'cp-sakura': new SakuraStage(); //Daisuki (FNF 2024 Copy-Paste)
			case 'cp-bedroom': new BedroomPowerStage(); //Power Hour (FNF 2024 Copy-Paste)
			case 'pmath': new PerfectMathStage(); //Perfect Math (Cirno's Funky Rappin')
			case 'virtual': new ParanoiaStage(); //Paranoia (Mario's Madness)
			case 'somari': new SomariStage(); //MARIO SING AND GAME RYTHM 9 (Mario's Madness)
			case 'wetworld': new WetWorldStage(); //Abandoned (Mario's Madness)
			case 'nesbeat': new NesBeatStage(); //Unbeatable (Mario's Madness)
			case 'triple-trouble': new TripleTroubleStage(); //Triple Trouble (Sonic.exe)
			case 'hotland': new HeatwaveStage(); //Heatwave (Friday Night Dustin')
			case 'ncd': new NCDStage(); //Found You (Vs Sonic.exe)
			case 'prey': new PreyStage(); //Prey (Vs Sonic.exe)
			case 'tooslow': new TooSlowStage(); //Too Slow (Vs Sonic.exe)
			case 'hellbent': new HellbentStage(); //Hellbent (Vs Sonic.exe)
			case 'gottago': new GottaGoStage(); //Gotta Go (Vs Sonic.exe)
			case 'fate': new FateStage(); //Fate (Vs Sonic.exe)
			case 'yourself': new YourselfStage(); //Yourself (Vs Sonic.exe)
			case 'mewCutie': new MewCutieStage(); //Cutie Mew Mew Magic (Mew4Mew)
			case 'mewSchool': new Mew4MewStage(); //Mew 4 Mew (Mew4Mew)
			case 'mewNight': new MewMeanerStage(); //Mew 4 Mew (Meaner Mix) (Mew4Mew)
			case 'you-cant-run': new YouCantRunStage(); //You Can't Run (Vs Sonic.exe)
			case 'starved': new FightOrFlightStage(); //Fight or Flight (Vs Sonic.exe)
			case 'fatal': new FatalityStage(); //Fatality (Vs Sonic.exe)
			case 'god': new GodspeedStage(); //Godspeed (Vs Sonic.exe)
			case 'sunky': new VanillaMilkStage(); //Vanilla Milk (Vs Sonic.exe)
			case 'sunkeh': new ChocolateMilkStage(); //Chocolate Milk (Vs Sonic.exe)
			case 'core': new ThermalShockStage(); //Thermal Shock (Friday Night Dustin', Codename Engine)
			case 'waterfall': new CorneredStage(); //Cornered (Friday Night Dustin', Codename Engine)
			case 'ruins_exit': new PerseveranceStage(); //Perseverance (Friday Night Dustin', Codename Engine)
			case 'hall': new BrokenRealityStage(); //Broken Reality (Friday Night Dustin', Codename Engine)
			case 'bone_stage': new BonetravaganzaStage(); //Bonetravaganza (Friday Night Dustin', Codename Engine)
			case 'snowdin_river': new KinemortoStage(); //Kinemorto (Friday Night Dustin', Codename Engine)
			case 'lab': new AvulsionStage(); //Avulsion (Friday Night Dustin', Codename Engine)
			case 'youare': new YouAreStage(); //You Are (Friday Night Dustin', Codename Engine)
			case 'surface': new UprisingStage(); //The Uprising (Friday Night Dustin', Codename Engine)
			case 'club': new ClubStage(); //World of Chaos (ClubP Literature, Codename Engine)
			case 'ourple-lore' | 'ourple-jrs' | 'ourple-dismantle' | 'ourple-terminated' | 'ourple-bite': new OurpleStage(); //Vs Ourple Guy
			case 'bikini-bob-cave': new PowerscalingStage(); //Powerscaling (Bikini Horrors, Codename Engine)
			case 'bikini-paracetamol': new ParacetamolStage(); //Paracetamol (Bikini Horrors, Codename Engine)
			case 'bikini-karate': new RempalagoStage(); //Rempalago (Bikini Horrors, Codename Engine, 6 teclas)
			case 'bikini-tot': new TrickOrTroubleStage(); //Trick or Trouble (Bikini Horrors, Codename Engine)
			case 'bikini-basement': new SteamUnlockedStage(); //SteamUnlocked (Bikini Horrors, Codename Engine)
			case 'bikini-gacha': new BarnaclesStage(); //Barnacles (Bikini Horrors, Codename Engine)
			case 'bikini-bite': new MilesDeLikesStage(); //Miles de Likes (Bikini Horrors, Codename Engine)
			case 'bikini-circus': new PopACornStage(); //Pop-a-Corn (Bikini Horrors, Codename Engine)
			case 'bikini-missclick': new SorryMissclickStage(); //Sorry Missclick (Bikini Horrors, Codename Engine)
			case 'bikini-flintstone': new FlintstoneStage(); //Flintstone (Bikini Horrors, Codename Engine)
			case 'animania-alley': new AnimaniaDadStage(); //Dad Battle (ANIMANIA!, V-Slice)
			case 'animania-mall': new AnimaniaWinterStage(); //Winter Horrorland (ANIMANIA!)
			case 'vocaloid-video': //Pack Vocaloid V10: las 43 canciones de video
				switch (Paths.formatToSongPath(SONG.song))
				{
					case 'butcher-vanity': new ButcherVanityStage(); //las flechas se van al centro (21/12/2026)
					case 'birdbrain': new BirdBrainStage(); //distracciones: ojos, pajaros y flechas que bailan (22/12/2026)
					case 'weathergirl': new WeathergirlStage(); //lluvia y viento (23/12/2026)
					case 'world-is-mine': new WorldIsMineStage(); //notas con corona (23/12/2026)
					case 'machine-love': new MachineLoveStage(); //captcha (23/12/2026)
					case 'execution-clap': new ExecutionClapStage(); //palmas con ESPACIO (W4, 23/12/2026)
					case 'teto-the-31st': new Teto31Stage(); //solo curan las largas (W4, 23/12/2026)
					case 'rot-for-clout': new RotForCloutStage(); //seguidores y avisos del movil (W4, 23/12/2026)
					case 'kyu-kurarin' | 'kyu-kurarin-sekai': new KyuKurarinStage(); //el latido (W5, 23/12/2026)
					case 'split-dance': new SplitDanceStage(); //pantalla partida y espejo (W5, 23/12/2026)
					case 'bake-no-hana' | 'bake-no-hana-sekai': new BakeNoHanaStage(); //petalos con ojos (W6, 23/12/2026)
					case 'bad-apple' | 'bad-apple-sekai': new BadAppleStage(); //notas en silueta (W6, 23/12/2026)
					case 'im-talking-to-you': new TalkingStage(); //si callas, la vida baja (W7, 23/12/2026)
					case 'rolling-girl': new RollingGirlStage(); //estribillos sin cura y flechas que ruedan (W7, 23/12/2026)
					case 'larping-the-rooms' | 'static' | 'looping-the-rooms' | 'konton-boogie' | 'konton-boogie-sekai': new TrapVideoStage(); //notas malas (W8 y W9, 23/12/2026)
					case 'tetoris': new TetorisStage(); //el tablero que se llena (W9, 23/12/2026)
					default: new VocaloidVideoStage();
				}
			case 'oeea': new OeeaStage(); //Vs OEEA Cat: video que tapa todo y eventos de flechas del mod
			case 'ghost-train': new GhostTrainStage(); //Ghost Train (V-Slice): video, notas de Miku y Teto y modchart del HUD
			case 'atrocity': new AtrocityStage(); //Atrocity (Atrocity Fan Sprites, Psych 0.5.2+)
			case 'fmn-murder-drones': new SpaceGirlStage(); //Space Girl (Funky Murder Night, Codename, con efectos y modchart de flechas: 22/12/2026)
			case 'fmn-vground': new MortalDashStage(); //Mortal Dash (Funky Murder Night, Codename, con efectos y modchart de flechas: 22/12/2026)
			case 'fmn-doll-house': new RedTerrorStage(); //Red Terror (Funky Murder Night, con camara, oscuridad, drenaje y flechas nuestras)
			case 'touhou-mansion': new TouhouStage(); //Lunadial, Flowering Night, Night of Nights y Scarlet (Touhou Funkin', Psych 0.5.2h)
			case 'hit-single-isaac': new UrsedStage(); //Ursed (Hit Single, V-Slice)
			case 'vocaloid-miku': new VocaloidMikuStage(); //Laughing Fit e Ievan Polkka BF Mix (pack Vocaloid V10, Miku de Project Funkin)
			case 'happy-ending': new HappyEndingStage(); //Happy Ending (mod vocaloid-cover: Teto y Miku)
			case 'ochame-kinou': new OchameKinouStage(); //Ochame Kinou (pack de Teto, 30/12/2026)
			case 'ddto-school' | 'ddto-school-evil' | 'ddto-festival' | 'ddto-glitcher' | 'ddto-epiphany': new DDTOStage(); //Doki Doki Takeover Plus (colegio pixel, festival y Epiphany)
			case 'be-markov': new BadEndingStage(); //Doki Doki Takeover BAD ENDING (Markov)
			case 'pibby-lab': new PibbyStage(); //Pibby: Apocalypse (Suffering Siblings)
			case 'pibby-lab-nh': new PibbyNoHeroStage(); //Pibby: Apocalypse (No Hero Remix)
			case 'pibby-lab5': new PibbyV3Stage(); //Pibby: Apocalypse (Suffering Siblings V3)
			case 'whitty-alley' | 'whitty-alley-erect' | 'whitty-alley-ballistic': new WhittyStage(); //Lo-Fight, Overhead, Ballistic y sus Erect (V.S. Whitty X-PANSION, V-Slice)
			case 'vamp-castle' | 'vamp-castle-evil': new VampStage(); //Vamp, Violent y Vivacious (VS VAMP, V-Slice)
			case 'hex-glitcher': new HexStage(); //Glitcher (Hex V3, V-Slice)
			case 'hex-glitcher-2026': new Glitcher2026Stage(); //Glitcher 2026 Ver. (Hex V3, V-Slice, con efectos y modchart de flechas: 22/12/2026)
			case 'mfm-void' | 'mfm-church' | 'mfm-church-rainy' | 'mfm-church-stormy' | 'mfm-church-death': new MFMStage(); //Mid-Fight Masses: Repented (V-Slice)
			case 'entity-hall' | 'entity-market' | 'entity-void' | 'entity-city': new EntityStage(); //Entity (demo final, Psych 0.4.2)
			case 'akage-blanco': new AkageStage(); //AKAGE: Reimagined (V-Slice 0.8)
			case 'hit-single-ltbl': new LetThereBeLightStage(); //Let There Be Light (Hit Single)
			case 'hit-single-billy': new SillyBillyStage(); //Silly Billy (Hit Single)
			case 'qt-street-termination': new TerminationStage(); //Termination (QT Psyched Up)
		}
		states.stages.extras.SongExtras.make(songName); // la mecanica propia que lleva encima, si tiene (24/12/2026)
		if (backend.RaymondFinale.playing != null) backend.RaymondFinale.setUp(this); // You Are o Daisuki, en el final de Raymond
		if(isPixelStage) introSoundsSuffix = '-pixel';

		#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
		luaDebugGroup = new FlxTypedGroup<psychlua.DebugLuaText>();
		luaDebugGroup.cameras = [camOther];
		add(luaDebugGroup);
		#end

		if (!stageData.hide_girlfriend)
		{
			if(SONG.gfVersion == null || SONG.gfVersion.length < 1) SONG.gfVersion = 'gf'; //Fix for the Chart Editor
			gf = new Character(0, 0, SONG.gfVersion);
			startCharacterPos(gf);
			gfGroup.scrollFactor.set(0.95, 0.95);
			gfGroup.add(gf);
		}

		dad = new Character(0, 0, SONG.player2);
		startCharacterPos(dad, true);
		dadGroup.add(dad);

		boyfriend = new Character(0, 0, SONG.player1, true);
		startCharacterPos(boyfriend);
		boyfriendGroup.add(boyfriend);
		
		if(stageData.objects != null && stageData.objects.length > 0)
		{
			var list:Map<String, FlxSprite> = StageData.addObjectsToState(stageData.objects, !stageData.hide_girlfriend ? gfGroup : null, dadGroup, boyfriendGroup, this);
			for (key => spr in list)
				if(!StageData.reservedNames.contains(key))
					variables.set(key, spr);
		}
		else
		{
			add(gfGroup);
			add(dadGroup);
			add(boyfriendGroup);
		}
		
		#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
		// "SCRIPTS FOLDER" SCRIPTS
		for (folder in Mods.directoriesWithFile(Paths.getSharedPath(), 'scripts/'))
			for (file in FileSystem.readDirectory(folder))
			{
				#if LUA_ALLOWED
				if(file.toLowerCase().endsWith('.lua'))
					new FunkinLua(folder + file);
				#end

				#if HSCRIPT_ALLOWED
				if(file.toLowerCase().endsWith('.hx'))
					initHScript(folder + file);
				#end
			}
		#end
			
		var camPos:FlxPoint = FlxPoint.get(girlfriendCameraOffset[0], girlfriendCameraOffset[1]);
		if(gf != null)
		{
			camPos.x += gf.getGraphicMidpoint().x + gf.cameraPosition[0];
			camPos.y += gf.getGraphicMidpoint().y + gf.cameraPosition[1];
		}

		if(dad.curCharacter.startsWith('gf')) {
			dad.setPosition(GF_X, GF_Y);
			if(gf != null)
				gf.visible = false;
		}
		
		#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
		// STAGE SCRIPTS
		#if LUA_ALLOWED startLuasNamed('stages/' + curStage + '.lua'); #end
		#if HSCRIPT_ALLOWED startHScriptsNamed('stages/' + curStage + '.hx'); #end

		// CHARACTER SCRIPTS
		if(gf != null) startCharacterScripts(gf.curCharacter);
		startCharacterScripts(dad.curCharacter);
		startCharacterScripts(boyfriend.curCharacter);
		#end

		uiGroup = new FlxSpriteGroup();
		comboGroup = new FlxSpriteGroup();
		noteGroup = new FlxTypedGroup<FlxBasic>();
		add(comboGroup);
		add(uiGroup);
		add(noteGroup);

		Conductor.songPosition = -Conductor.crochet * 5 + Conductor.offset;
		var showTime:Bool = (ClientPrefs.data.timeBarType != 'Disabled');
		timeTxt = new FlxText(STRUM_X + (FlxG.width / 2) - 248, 19, 400, "", 32);
		timeTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		timeTxt.scrollFactor.set();
		timeTxt.alpha = 0;
		timeTxt.borderSize = 2;
		timeTxt.visible = updateTime = showTime;
		if(ClientPrefs.data.downScroll) timeTxt.y = FlxG.height - 44;
		if(ClientPrefs.data.timeBarType == 'Song Name') timeTxt.text = SONG.song;

		timeBar = new Bar(0, timeTxt.y + (timeTxt.height / 4), 'timeBar', function() return songPercent, 0, 1);
		timeBar.scrollFactor.set();
		timeBar.screenCenter(X);
		timeBar.alpha = 0;
		timeBar.visible = showTime;
		uiGroup.add(timeBar);
		uiGroup.add(timeTxt);

		noteGroup.add(strumLineNotes);

		if(ClientPrefs.data.timeBarType == 'Song Name')
		{
			timeTxt.size = 24;
			timeTxt.y += 3;
		}

		generateSong();

		noteGroup.add(grpNoteSplashes);

		camFollow = new FlxObject();
		camFollow.setPosition(camPos.x, camPos.y);
		camPos.put();

		if (prevCamFollow != null)
		{
			camFollow = prevCamFollow;
			prevCamFollow = null;
		}
		add(camFollow);

		FlxG.camera.follow(camFollow, LOCKON, 0);
		FlxG.camera.zoom = defaultCamZoom;
		FlxG.camera.snapToTarget();

		FlxG.worldBounds.set(0, 0, FlxG.width, FlxG.height);
		moveCameraSection();

		healthBar = new Bar(0, FlxG.height * (!ClientPrefs.data.downScroll ? 0.89 : 0.11), 'healthBar', function() return health, 0, 2);
		healthBar.screenCenter(X);
		healthBar.leftToRight = false;
		healthBar.scrollFactor.set();
		healthBar.visible = !Curses.hudHidden();
		healthBar.alpha = ClientPrefs.data.healthBarAlpha;
		reloadHealthBarColors();
		uiGroup.add(healthBar);
		// Super Mushroom: lo que queda de su escudo, en gris encima del trozo de barra que protege
		if (mushroomLeft > 0)
		{
			mushroomBar = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
			mushroomBar.color = 0xFFB4B4C4;
			mushroomBar.origin.set(0, 0);
			mushroomBar.scrollFactor.set();
			uiGroup.add(mushroomBar);
		}

		iconP1 = new HealthIcon(boyfriend.healthIcon, true);
		iconP1.y = healthBar.y - 75;
		iconP1.visible = !Curses.hudHidden();
		iconP1.alpha = ClientPrefs.data.healthBarAlpha;
		uiGroup.add(iconP1);

		iconP2 = new HealthIcon(dad.healthIcon, false);
		iconP2.y = healthBar.y - 75;
		iconP2.visible = !Curses.hudHidden();
		iconP2.alpha = ClientPrefs.data.healthBarAlpha;
		uiGroup.add(iconP2);

		scoreTxt = new FlxText(0, healthBar.y + 40, FlxG.width, "", 20);
		scoreTxt.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		scoreTxt.scrollFactor.set();
		scoreTxt.borderSize = 1.25;
		scoreTxt.visible = !Curses.hudHidden();
		uiGroup.add(scoreTxt);

		botplayTxt = new FlxText(400, healthBar.y - 90, FlxG.width - 800, Language.getPhrase("Botplay").toUpperCase(), 32);
		botplayTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		botplayTxt.scrollFactor.set();
		botplayTxt.borderSize = 1.25;
		botplayTxt.visible = cpuControlled;
		uiGroup.add(botplayTxt);
		if(ClientPrefs.data.downScroll)
			botplayTxt.y = healthBar.y + 70;

		uiGroup.cameras = [camHUD];
		noteGroup.cameras = [camHUD];
		comboGroup.cameras = [camHUD];

		if (Cards.active.length > 0 || Items.active.length > 0)
		{
			cardHud = new objects.CardHud();
			cardHud.cameras = [camOther];
			add(cardHud);
		}
		if (states.OverworldState.fromOverworld && states.OverworldState.playingSoul != null)
		{
			var soulHud:objects.SoulHud = new objects.SoulHud(states.OverworldState.playingSoul);
			soulHud.cameras = [camOther];
			add(soulHud);
		}
		if (objects.SpecialItems.needed())
		{
			special = new objects.SpecialItems(this);
			special.cameras = [camHUD];
			add(special);
		}

		startingSong = true;

		#if LUA_ALLOWED
		for (notetype in noteTypes)
			startLuasNamed('custom_notetypes/' + notetype + '.lua');
		for (event in eventsPushed)
			startLuasNamed('custom_events/' + event + '.lua');
		#end

		#if HSCRIPT_ALLOWED
		for (notetype in noteTypes)
			startHScriptsNamed('custom_notetypes/' + notetype + '.hx');
		for (event in eventsPushed)
			startHScriptsNamed('custom_events/' + event + '.hx');
		#end
		noteTypes = null;
		eventsPushed = null;

		// SONG SPECIFIC SCRIPTS
		#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
		// Un chart que reutiliza el audio de otra cancion ("song": "Tutorial" en data/tutorial1..5) carga tambien los
		// scripts de su propia carpeta (p. ej. quick-end.lua, que termina esos niveles de prueba a los 3 s).
		var scriptFolders:Array<String> = ['data/$songName/'];
		var chartFolder:String = Song.loadedSongName != null ? Paths.formatToSongPath(Song.loadedSongName) : songName;
		if (chartFolder != songName) scriptFolders.push('data/$chartFolder/');
		for (dataFolder in scriptFolders)
		for (folder in Mods.directoriesWithFile(Paths.getSharedPath(), dataFolder))
			for (file in FileSystem.readDirectory(folder))
			{
				#if LUA_ALLOWED
				if(file.toLowerCase().endsWith('.lua'))
					new FunkinLua(folder + file);
				#end

				#if HSCRIPT_ALLOWED
				if(file.toLowerCase().endsWith('.hx'))
					initHScript(folder + file);
				#end
			}
		#end

		if(eventNotes.length > 0)
		{
			for (event in eventNotes) event.strumTime -= eventEarlyTrigger(event);
			eventNotes.sort(sortByTime);
		}

		if (customStart) afterNotices(startCallback); // un video de entrada, despues de los avisos
		else startCallback();
		RecalculateRating(false, false);

		FlxG.stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyPress);
		FlxG.stage.addEventListener(KeyboardEvent.KEY_UP, onKeyRelease);

		//PRECACHING THINGS THAT GET USED FREQUENTLY TO AVOID LAGSPIKES
		if(ClientPrefs.data.hitsoundVolume > 0) Paths.sound('hitsound');
		if(!ClientPrefs.data.ghostTapping) for (i in 1...4) Paths.sound('missnote$i');
		Paths.image('alphabet');

		if (PauseSubState.songName != null)
			Paths.music(PauseSubState.songName);
		else if(Paths.formatToSongPath(ClientPrefs.data.pauseMusic) != 'none')
			Paths.music(Paths.formatToSongPath(ClientPrefs.data.pauseMusic));

		resetRPC();

		stagesFunc(function(stage:BaseStage) stage.createPost());
		#if debug if (backend.BetaTester.on) backend.BetaTester.newSong(this); #end
		substates.RewindSubState.restore(this); // Return by Death: lo que se llevaba 15 s antes de morir
		callOnScripts('onCreatePost');
		addSongBlocks();
		if (Curses.active.length > 0)
		{
			if (Curses.on('hasty')) for (note in unspawnNotes) note.multSpeed *= Curses.HASTE; // maldicion del apurado
			curses = new objects.CurseEffects(this);
			curses.cameras = [camOther];
			add(curses);
		}
		
		var splash:NoteSplash = new NoteSplash();
		grpNoteSplashes.add(splash);
		splash.alpha = 0.000001; //cant make it invisible or it won't allow precaching

		#if debug objects.platform.PlatformRecorder.start(() -> Std.string(Math.fround(Conductor.songPosition))); #end // -platform-record <carpeta> <segundos>: tambien una cancion
		shaders.ShaderWarmup.all(this, cast stages); // los que saldran a mitad de la cancion, compilados ya

		super.create();
		Paths.clearUnusedMemory();

		cacheCountdown();
		cachePopUpScore();

		if(eventNotes.length < 1) checkEventNote();
	}

	function set_songSpeed(value:Float):Float
	{
		if(generatedMusic)
		{
			var ratio:Float = value / songSpeed; //funny word huh
			if(ratio != 1)
			{
				for (note in notes.members) note.resizeByRatio(ratio);
				for (note in unspawnNotes) note.resizeByRatio(ratio);
			}
		}
		songSpeed = value;
		noteKillOffset = Math.max(Conductor.stepCrochet, 350 / songSpeed * playbackRate);
		return value;
	}

	function set_playbackRate(value:Float):Float
	{
		#if FLX_PITCH
		if(generatedMusic)
		{
			vocals.pitch = value;
			opponentVocals.pitch = value;
			FlxG.sound.music.pitch = value;

			var ratio:Float = playbackRate / value; //funny word huh
			if(ratio != 1)
			{
				for (note in notes.members) note.resizeByRatio(ratio);
				for (note in unspawnNotes) note.resizeByRatio(ratio);
			}
		}
		playbackRate = value;
		FlxG.animationTimeScale = value;
		Conductor.offset = Reflect.hasField(PlayState.SONG, 'offset') ? (PlayState.SONG.offset / value) : 0;
		Conductor.safeZoneOffset = (ClientPrefs.data.safeFrames / 60) * 1000 * value;
		#if VIDEOS_ALLOWED
		if(videoCutscene != null && videoCutscene.videoSprite != null) videoCutscene.videoSprite.bitmap.rate = value;
		#end
		setOnScripts('playbackRate', playbackRate);
		#else
		playbackRate = 1.0; // ensuring -Crow
		#end
		return playbackRate;
	}

	#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
	public function addTextToDebug(text:String, color:FlxColor) {
		var newText:psychlua.DebugLuaText = luaDebugGroup.recycle(psychlua.DebugLuaText);
		newText.text = text;
		newText.color = color;
		newText.disableTime = 6;
		newText.alpha = 1;
		newText.setPosition(10, 8 - newText.height);

		luaDebugGroup.forEachAlive(function(spr:psychlua.DebugLuaText) {
			spr.y += newText.height + 2;
		});
		luaDebugGroup.add(newText);

		Sys.println(text);
	}
	#end

	public function reloadHealthBarColors() {
		healthBar.setColors(FlxColor.fromRGB(dad.healthColorArray[0], dad.healthColorArray[1], dad.healthColorArray[2]),
			FlxColor.fromRGB(boyfriend.healthColorArray[0], boyfriend.healthColorArray[1], boyfriend.healthColorArray[2]));
	}

	public function addCharacterToList(newCharacter:String, type:Int) {
		switch(type) {
			case 0:
				if(!boyfriendMap.exists(newCharacter)) {
					var newBoyfriend:Character = new Character(0, 0, newCharacter, true);
					boyfriendMap.set(newCharacter, newBoyfriend);
					boyfriendGroup.add(newBoyfriend);
					startCharacterPos(newBoyfriend);
					newBoyfriend.alpha = 0.00001;
					startCharacterScripts(newBoyfriend.curCharacter);
				}

			case 1:
				if(!dadMap.exists(newCharacter)) {
					var newDad:Character = new Character(0, 0, newCharacter);
					dadMap.set(newCharacter, newDad);
					dadGroup.add(newDad);
					startCharacterPos(newDad, true);
					newDad.alpha = 0.00001;
					startCharacterScripts(newDad.curCharacter);
				}

			case 2:
				if(gf != null && !gfMap.exists(newCharacter)) {
					var newGf:Character = new Character(0, 0, newCharacter);
					newGf.scrollFactor.set(0.95, 0.95);
					gfMap.set(newCharacter, newGf);
					gfGroup.add(newGf);
					startCharacterPos(newGf);
					newGf.alpha = 0.00001;
					startCharacterScripts(newGf.curCharacter);
				}
		}
	}

	function startCharacterScripts(name:String)
	{
		// Lua
		#if LUA_ALLOWED
		var doPush:Bool = false;
		var luaFile:String = 'characters/$name.lua';
		#if MODS_ALLOWED
		var replacePath:String = Paths.modFolders(luaFile);
		if(FileSystem.exists(replacePath))
		{
			luaFile = replacePath;
			doPush = true;
		}
		else
		{
			luaFile = Paths.getSharedPath(luaFile);
			if(FileSystem.exists(luaFile))
				doPush = true;
		}
		#else
		luaFile = Paths.getSharedPath(luaFile);
		if(Assets.exists(luaFile)) doPush = true;
		#end

		if(doPush)
		{
			for (script in luaArray)
			{
				if(script.scriptName == luaFile)
				{
					doPush = false;
					break;
				}
			}
			if(doPush) new FunkinLua(luaFile);
		}
		#end

		// HScript
		#if HSCRIPT_ALLOWED
		var doPush:Bool = false;
		var scriptFile:String = 'characters/' + name + '.hx';
		#if MODS_ALLOWED
		var replacePath:String = Paths.modFolders(scriptFile);
		if(FileSystem.exists(replacePath))
		{
			scriptFile = replacePath;
			doPush = true;
		}
		else
		#end
		{
			scriptFile = Paths.getSharedPath(scriptFile);
			if(FileSystem.exists(scriptFile))
				doPush = true;
		}

		if(doPush)
		{
			if(Iris.instances.exists(scriptFile))
				doPush = false;

			if(doPush) initHScript(scriptFile);
		}
		#end
	}

	public function getLuaObject(tag:String):Dynamic
		return variables.get(tag);

	function startCharacterPos(char:Character, ?gfCheck:Bool = false) {
		if(gfCheck && char.curCharacter.startsWith('gf')) { //IF DAD IS GIRLFRIEND, HE GOES TO HER POSITION
			char.setPosition(GF_X, GF_Y);
			char.scrollFactor.set(0.95, 0.95);
			char.danceEveryNumBeats = 2;
		}
		char.x += char.positionArray[0];
		char.y += char.positionArray[1];
	}

	public var videoCutscene:VideoSprite = null;
	public function startVideo(name:String, forMidSong:Bool = false, canSkip:Bool = true, loop:Bool = false, playOnLoad:Bool = true)
	{
		if (replaying) return null; // al empezar a mitad: ese video ya paso
		#if VIDEOS_ALLOWED
		inCutscene = !forMidSong;
		canPause = forMidSong;

		var foundFile:Bool = false;
		var fileName:String = Paths.video(name);

		#if sys
		if (FileSystem.exists(fileName))
		#else
		if (OpenFlAssets.exists(fileName))
		#end
		foundFile = true;

		if (foundFile)
		{
			videoCutscene = new VideoSprite(fileName, forMidSong, canSkip, loop);
			if(forMidSong) videoCutscene.videoSprite.bitmap.rate = playbackRate;

			// Finish callback
			if (!forMidSong)
			{
				function onVideoEnd()
				{
					if (!isDead && generatedMusic && PlayState.SONG.notes[Std.int(curStep / 16)] != null && !endingSong && !isCameraOnForcedPos)
					{
						moveCameraSection();
						FlxG.camera.snapToTarget();
					}
					videoCutscene = null;
					canPause = true;
					inCutscene = false;
					startAndEnd();
				}
				videoCutscene.finishCallback = onVideoEnd;
				videoCutscene.onSkip = onVideoEnd;
			}
			if (GameOverSubstate.instance != null && isDead) GameOverSubstate.instance.add(videoCutscene);
			else add(videoCutscene);

			if (playOnLoad)
				videoCutscene.play();
			return videoCutscene;
		}
		#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
		else addTextToDebug("Video not found: " + fileName, FlxColor.RED);
		#else
		else FlxG.log.error("Video not found: " + fileName);
		#end
		#else
		FlxG.log.warn('Platform not supported!');
		startAndEnd();
		#end
		return null;
	}

	function startAndEnd()
	{
		if(endingSong)
			endSong();
		else
			startCountdown();
	}

	var dialogueCount:Int = 0;
	public var psychDialogue:DialogueBoxPsych;
	//You don't have to add a song, just saying. You can just do "startDialogue(DialogueBoxPsych.parseDialogue(Paths.json(songName + '/dialogue')))" and it should load dialogue.json
	public function startDialogue(dialogueFile:DialogueFile, ?song:String = null):Void
	{
		// TO DO: Make this more flexible, maybe?
		if(psychDialogue != null) return;

		if(dialogueFile.dialogue.length > 0) {
			inCutscene = true;
			psychDialogue = new DialogueBoxPsych(dialogueFile, song);
			psychDialogue.scrollFactor.set();
			if(endingSong) {
				psychDialogue.finishThing = function() {
					psychDialogue = null;
					endSong();
				}
			} else {
				psychDialogue.finishThing = function() {
					psychDialogue = null;
					startCountdown();
				}
			}
			psychDialogue.nextDialogueThing = startNextDialogue;
			psychDialogue.skipDialogueThing = skipDialogue;
			psychDialogue.cameras = [camHUD];
			add(psychDialogue);
		} else {
			FlxG.log.warn('Your dialogue file is badly formatted!');
			startAndEnd();
		}
	}

	var startTimer:FlxTimer;
	var finishTimer:FlxTimer = null;

	/** Las mecanicas de esta cancion que toca explicar: la cuenta atras espera a que se lea su aviso (backend/MechanicsGuide, 30/12/2026). */
	var notices:Array<backend.MechanicsGuide.Mechanic> = [];
	/** El cuadro propio de una cancion para esos avisos (Hakurei II); sin el, el de siempre. */
	public var noticeFactory:(Array<backend.MechanicsGuide.Mechanic>, String)->substates.MechanicsNotice;

	/** Lo que espera a que se lean los avisos: el video o la presentacion de la cancion (el usuario, 30/12/2026: primero el aviso y, al quitarlo, el video). */
	var noticeThen:Void->Void;
	/** Mientras tanto, negro: lo primero que se vea del escenario tiene que ser su video. */
	var noticeCover:FlxSprite;

	/** `then`, cuando se hayan leido los avisos de esta cancion; sin ninguno, ya. */
	public function afterNotices(then:Void->Void)
	{
		if (notices.length < 1 && !chartingMode && startOnTime <= 0) notices = backend.MechanicsGuide.due(this);
		if (notices.length < 1)
		{
			then();
			return;
		}
		noticeThen = then;
		paused = true;
		noticeCover = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		noticeCover.scale.set(FlxG.width, FlxG.height);
		noticeCover.updateHitbox();
		noticeCover.scrollFactor.set();
		noticeCover.cameras = [camOther];
		add(noticeCover);
	}

	function endNotices()
	{
		var then:Void->Void = noticeThen;
		noticeThen = null;
		remove(noticeCover, true);
		noticeCover.destroy();
		noticeCover = null;
		then();
	}

	function openNotices()
	{
		var list:Array<backend.MechanicsGuide.Mechanic> = notices;
		notices = [];
		persistentUpdate = false;
		paused = true;
		openSubState(noticeFactory != null ? noticeFactory(list, songName) : new substates.MechanicsNotice(list, songName));
	}

	// For being able to mess with the sprites on Lua
	public var countdownReady:FlxSprite;
	public var countdownSet:FlxSprite;
	public var countdownGo:FlxSprite;
	public static var startOnTime:Float = 0;

	/**
	 * La cuenta atras (3, 2, 1, go) ya no se ve ni suena en ninguna cancion: se conserva su tiempo (los
	 * 5 pulsos de entrada y los avisos onCountdownTick a escenarios y scripts) y en su lugar sale el
	 * rotulo de la cancion (SongCard). Por eso aqui ya no hay nada que precargar.
	 */
	function cacheCountdown() {}

	public function startCountdown()
	{
		if(startedCountdown) {
			callOnScripts('onStartCountdown');
			return false;
		}

		seenCutscene = true;
		inCutscene = false;
		var ret:Dynamic = callOnScripts('onStartCountdown', null, true);
		if(ret != LuaUtils.Function_Stop) {
			if (skipCountdown || startOnTime > 0) skipArrowStartTween = true;

			canPause = true;
			generateStaticArrows(0);
			generateStaticArrows(1);
			for (i in 0...playerStrums.length) {
				setOnScripts('defaultPlayerStrumX' + i, playerStrums.members[i].x);
				setOnScripts('defaultPlayerStrumY' + i, playerStrums.members[i].y);
			}
			for (i in 0...opponentStrums.length) {
				setOnScripts('defaultOpponentStrumX' + i, opponentStrums.members[i].x);
				setOnScripts('defaultOpponentStrumY' + i, opponentStrums.members[i].y);
				//if(ClientPrefs.data.middleScroll) opponentStrums.members[i].visible = false;
			}

			startedCountdown = true;
			// Energy Drink y Love Letter: la cancion empieza con la vida llena (no en las de vida propia: anillos, corazones...)
			if (startOnTime <= 0 && (Items.fullStart || Items.count(Items.ENERGY_DRINK) > 0) && itemHealRate > 0 && health < 2)
			{
				health = 2;
				if (cardHud != null) cardHud.useItem(Items.ENERGY_DRINK);
			}
			Conductor.songPosition = -Conductor.crochet * 5 + Conductor.offset;
			setOnScripts('startedCountdown', true);
			callOnScripts('onCountdownStarted');
			if (songCard && startOnTime <= 0) showSongCard();
			if (!chartingMode && startOnTime <= 0)
			{
				notices = backend.MechanicsGuide.due(this);
				paused = paused || notices.length > 0; // todo quieto desde ya, que por detras acaba el fundido de entrada
				if (notices.length > 0) holdVideo(true);
			}

			var swagCounter:Int = 0;
			if (startOnTime > 0) {
				clearNotesBefore(startOnTime);
				setSongTime(startOnTime - 350);
				return true;
			}
			else if (skipCountdown)
			{
				setSongTime(0);
				return true;
			}
			moveCameraSection();

			startTimer = new FlxTimer().start(Conductor.crochet / 1000 / playbackRate, function(tmr:FlxTimer)
			{
				characterBopper(tmr.loopsLeft);

				var tick:Countdown = switch (swagCounter)
				{
					case 0: THREE;
					case 1: TWO;
					case 2: ONE;
					case 3: GO;
					default: START;
				}

				if(!skipArrowStartTween)
				{
					notes.forEachAlive(function(note:Note) {
						if(ClientPrefs.data.opponentStrums || note.mustPress)
						{
							note.copyAlpha = false;
							note.alpha = note.multAlpha;
							if(ClientPrefs.data.middleScroll && !note.mustPress)
								note.alpha *= 0.35;
						}
					});
				}

				stagesFunc(function(stage:BaseStage) stage.countdownTick(tick, swagCounter));
				callOnLuas('onCountdownTick', [swagCounter]);
				callOnHScript('onCountdownTick', [tick, swagCounter]);

				swagCounter += 1;
			}, 5);
		}
		return true;
	}

	public function addBehindGF(obj:FlxBasic)
	{
		insert(members.indexOf(gfGroup), obj);
	}
	public function addBehindBF(obj:FlxBasic)
	{
		insert(members.indexOf(boyfriendGroup), obj);
	}
	public function addBehindDad(obj:FlxBasic)
	{
		insert(members.indexOf(dadGroup), obj);
	}

	/** Empezando a mitad: fuera las notas de antes. De una larga ya empezada se va tambien lo que queda de cola: sin su cabeza, cada trozo era un fallo (25/12/2026). */
	public function clearNotesBefore(time:Float)
	{
		inline function past(note:Note):Bool
			return note.strumTime - 350 < time || (note.mustPress && note.isSustainNote && note.parent != null && note.parent.strumTime - 350 < time);

		var i:Int = unspawnNotes.length - 1;
		while (i >= 0) {
			var daNote:Note = unspawnNotes[i];
			if(past(daNote))
			{
				daNote.active = false;
				daNote.visible = false;
				daNote.ignoreNote = true;

				daNote.kill();
				unspawnNotes.remove(daNote);
				daNote.destroy();
			}
			--i;
		}

		i = notes.length - 1;
		while (i >= 0) {
			var daNote:Note = notes.members[i];
			if(past(daNote))
			{
				daNote.active = false;
				daNote.visible = false;
				daNote.ignoreNote = true;
				invalidateNote(daNote);
			}
			--i;
		}
	}

	// fun fact: Dynamic Functions can be overriden by just doing this
	// `updateScore = function(miss:Bool = false) { ... }
	// its like if it was a variable but its just a function!
	// cool right? -Crow
	public dynamic function updateScore(miss:Bool = false, scoreBop:Bool = true)
	{
		var ret:Dynamic = callOnScripts('preUpdateScore', [miss], true);
		if (ret == LuaUtils.Function_Stop)
			return;

		updateScoreText();
		if (!miss && !cpuControlled && scoreBop)
			doScoreBop();

		callOnScripts('onUpdateScore', [miss]);
	}

	public dynamic function updateScoreText()
	{
		var str:String = Language.getPhrase('rating_$ratingName', ratingName);
		if(totalPlayed != 0)
		{
			var percent:Float = CoolUtil.floorDecimal(ratingPercent * 100, 2);
			str += ' (${percent}%) - ' + Language.getPhrase(ratingFC);
		}

		var tempScore:String;
		if(!instakillOnMiss) tempScore = Language.getPhrase('score_text', 'Score: {1} | Misses: {2} | Rating: {3}', [songScore, songMisses, str]);
		else tempScore = Language.getPhrase('score_text_instakill', 'Score: {1} | Rating: {2}', [songScore, str]);
		scoreTxt.text = tempScore;
	}

	public dynamic function fullComboFunction()
	{
		var sicks:Int = ratingsData[0].hits;
		var goods:Int = ratingsData[1].hits;
		var bads:Int = ratingsData[2].hits;
		var shits:Int = ratingsData[3].hits;

		ratingFC = "";
		if(songMisses == 0)
		{
			if (bads > 0 || shits > 0) ratingFC = 'FC';
			else if (goods > 0) ratingFC = 'GFC';
			else if (sicks > 0) ratingFC = 'SFC';
		}
		else {
			if (songMisses < 10) ratingFC = 'SDCB';
			else ratingFC = 'Clear';
		}
	}

	public function doScoreBop():Void {
		if(!ClientPrefs.data.scoreZoom)
			return;

		if(scoreTxtTween != null)
			scoreTxtTween.cancel();

		scoreTxt.scale.x = 1.075;
		scoreTxt.scale.y = 1.075;
		scoreTxtTween = FlxTween.tween(scoreTxt.scale, {x: 1, y: 1}, 0.2, {
			onComplete: function(twn:FlxTween) {
				scoreTxtTween = null;
			}
		});
	}

	public function setSongTime(time:Float)
	{
		FlxG.sound.music.pause();
		vocals.pause();
		opponentVocals.pause();

		FlxG.sound.music.time = time - Conductor.offset;
		#if FLX_PITCH FlxG.sound.music.pitch = playbackRate; #end
		FlxG.sound.music.play();

		if (Conductor.songPosition < vocals.length)
		{
			vocals.time = time - Conductor.offset;
			#if FLX_PITCH vocals.pitch = playbackRate; #end
			vocals.play();
		}
		else vocals.pause();

		if (Conductor.songPosition < opponentVocals.length)
		{
			opponentVocals.time = time - Conductor.offset;
			#if FLX_PITCH opponentVocals.pitch = playbackRate; #end
			opponentVocals.play();
		}
		else opponentVocals.pause();
		Conductor.songPosition = time;
	}

	public function startNextDialogue() {
		dialogueCount++;
		callOnScripts('onNextDialogue', [dialogueCount]);
	}

	public function skipDialogue() {
		callOnScripts('onSkipDialogue', [dialogueCount]);
	}

	override function waitingSong():Bool return startingSong && startOnTime > 0;

	/** Los golpes de zoom de cada pulso se deshacen solos con el tiempo: repasando cientos seguidos, se amontonarian. */
	function unbump(zooms:Array<Float>)
		for (i => cam in [camGame, camHUD])
			if (Math.abs(cam.zoom - zooms[i]) < 0.12) cam.zoom = zooms[i];

	/** Se estan repasando pasos (`replaySteps`): los ataques de por medio ya pasaron. */
	public var replaying(default, null):Bool = false;
	/** Repasando: los ms que hace de este paso cuando suene la cancion (por donde iria un video que arranque en el); si no, 0. */
	public var replayAge(default, null):Float = 0;
	#if VIDEOS_ALLOWED
	/** Por donde tiene que ir (ms) un video que arranca ahora: 0, o lo que ya llevaria si se esta repasando; -1 si ya habria acabado. */
	public function videoAt(video:hxvlc.flixel.FlxVideoSprite):Int
		return replayAge > 0 && replayAge > haxe.Int64.toInt(video.bitmap.length) - 300 ? -1 : Std.int(replayAge);
	#end
	/** La cancion ha empezado a mitad (la jeringa, «jugar desde aqui», `-start`). */
	public var startedMid(default, null):Bool = false;
	/** Hasta que paso se repasan: lo que ya habria acabado para entonces no hace falta cargarlo. */
	public var replayLast(default, null):Int = 0;

	/**
	 * Empezando a mitad, los escenarios que lo piden (`BaseStage.replaySteps`) y los guiones Lua y HScript reciben los pasos que se han saltado, con los
	 * eventos del chart en su sitio y los tweens y temporizadores avanzando lo que dura cada paso, para que la escena quede como estaria. El reloj de la cancion ya esta en su sitio, y lo que suene por el camino se corta.
	 */
	function replaySteps(until:Float)
	{
		var list:Array<BaseStage> = stages.filter(stage -> stage.replaySteps);
		var now:Array<Float> = [curStep, curBeat, curDecStep, curDecBeat];
		var sounds:Array<FlxSound> = FlxG.sound.list.members.filter(sound -> sound != null && sound.playing);
		var last:Int = replayLast = Math.floor(Conductor.getStep(until));
		// lo que esos pasos hacen a la vida y a las misiones (un ataque, una cura) ya paso: se queda como estaba
		var before = substates.RewindSubState.snapshot(this, until);
		var shield:Float = itemShield;
		itemShield = 1;
		replaying = true;
		for (step in 0...last)
		{
			var beat:Int = Math.floor(step / 4);
			var change = Conductor.getBPMFromStep(step);
			if (!Conductor.bpmChangeMap.contains(change)) change.stepCrochet = Conductor.calculateCrochet(SONG.bpm) / 4; // antes del primer cambio, el BPM de ahora no vale
			curStep = step;
			curDecStep = step;
			curBeat = beat;
			curDecBeat = step / 4;
			for (stage in stages)
			{
				stage.curStep = step;
				stage.curDecStep = step;
				stage.curBeat = beat;
				stage.curDecBeat = step / 4;
			}
			var at:Float = change.songTime + (step - change.stepTime) * change.stepCrochet;
			replayAge = until - at;
			var zooms:Array<Float> = [camGame.zoom, camHUD.zoom];
			fireEvents(at); // los eventos de por medio, en su sitio
			unbump(zooms);
			zooms = [camGame.zoom, camHUD.zoom];
			setOnScripts('curStep', step);
			callOnScripts('onStepHit');
			if (step % 4 == 0)
			{
				setOnScripts('curBeat', beat);
				callOnScripts('onBeatHit');
			}
			unbump(zooms);
			for (stage in list)
			{
				zooms = [camGame.zoom, camHUD.zoom];
				stage.stepHit();
				if (step % 4 != 0)
				{
					unbump(zooms);
					continue;
				}
				stage.beatHit();
				unbump(zooms);
			}
			var time:Float = change.stepCrochet / 1000;
			FlxTween.globalManager.update(time);
			FlxTimer.globalManager.update(time);
		}
		curStep = Std.int(now[0]);
		curBeat = Std.int(now[1]);
		curDecStep = now[2];
		curDecBeat = now[3];
		itemShield = 0;
		substates.RewindSubState.apply(this, before);
		replaying = false;
		replayAge = 0;
		itemShield = shield;
		for (sound in FlxG.sound.list.members) if (sound != null && sound.playing && !sounds.contains(sound)) sound.stop();
	}

	function startSong():Void
	{
		startingSong = false;
		#if ACHIEVEMENTS_ALLOWED
		if (Items.active.length > 0 && states.OverworldState.fromOverworld && !cpuControlled) Achievements.unlock('first_item');
		#end

		@:privateAccess
		FlxG.sound.playMusic(inst._sound, 1, false);
		#if FLX_PITCH FlxG.sound.music.pitch = playbackRate; #end
		FlxG.sound.music.onComplete = songDone = finishSong.bind();
		vocals.play();
		opponentVocals.play();

		var from:Float = Math.max(0, startOnTime - 500);
		setSongTime(from + Conductor.offset);
		startOnTime = 0;
		startedMid = from > 0;
		if (startedMid) // en su orden: el escenario empieza la cancion y luego pasan los pasos (con los fundidos y rotulos del principio ya acabados)
		{
			stagesFunc(function(stage:BaseStage) stage.startSong());
			replaySteps(from);
		}
		substates.RewindSubState.land(this);

		if(paused) {
			//trace('Oopsie doopsie! Paused sound');
			FlxG.sound.music.pause();
			vocals.pause();
			opponentVocals.pause();
		}

		if (!startedMid) stagesFunc(function(stage:BaseStage) stage.startSong());

		// Song duration in a float, useful for the time left feature
		songLength = FlxG.sound.music.length;
		backend.SongRewards.lengths.set(Paths.formatToSongPath(SONG.song), songLength); // la EXP de la cancion son sus segundos
		FlxTween.tween(timeBar, {alpha: 1}, 0.5, {ease: FlxEase.circOut});
		FlxTween.tween(timeTxt, {alpha: 1}, 0.5, {ease: FlxEase.circOut});

		#if DISCORD_ALLOWED
		// Updating Discord Rich Presence (with Time Left)
		if(autoUpdateRPC) DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter(), true, songLength);
		#end
		setOnScripts('songLength', songLength);
		callOnScripts('onSongStart');
	}

	private var noteTypes:Array<String> = [];
	private var eventsPushed:Array<String> = [];
	private var totalColumns: Int = 4;

	private function generateSong():Void
	{
		// FlxG.log.add(ChartParser.parse());
		songSpeed = PlayState.SONG.speed;
		songSpeedType = ClientPrefs.getGameplaySetting('scrolltype');
		switch(songSpeedType)
		{
			case "multiplicative":
				songSpeed = SONG.speed * ClientPrefs.getGameplaySetting('scrollspeed');
			case "constant":
				songSpeed = ClientPrefs.getGameplaySetting('scrollspeed');
		}

		var songData = SONG;
		Conductor.bpm = songData.bpm;

		curSong = songData.song;

		vocals = new FlxSound();
		opponentVocals = new FlxSound();
		try
		{
			if (songData.needsVoices && !Curses.on('deaf')) // maldicion del sordo: sin voces
			{
				var playerVocals = Paths.voices(songData.song, (boyfriend.vocalsFile == null || boyfriend.vocalsFile.length < 1) ? 'Player' : boyfriend.vocalsFile);
				vocals.loadEmbedded(playerVocals != null ? playerVocals : Paths.voices(songData.song));
				
				var oppVocals = Paths.voices(songData.song, (dad.vocalsFile == null || dad.vocalsFile.length < 1) ? 'Opponent' : dad.vocalsFile);
				if(oppVocals != null && oppVocals.length > 0) opponentVocals.loadEmbedded(oppVocals);
			}
		}
		catch (e:Dynamic) {}

		#if FLX_PITCH
		vocals.pitch = playbackRate;
		opponentVocals.pitch = playbackRate;
		#end
		FlxG.sound.list.add(vocals);
		FlxG.sound.list.add(opponentVocals);

		inst = new FlxSound();
		try
		{
			inst.loadEmbedded(Paths.inst(songData.song));
		}
		catch (e:Dynamic) {}
		FlxG.sound.list.add(inst);

		notes = new FlxTypedGroup<Note>();
		noteGroup.add(notes);

		try
		{
			var eventsChart:SwagSong = Song.getChart('events', songName);
			if(eventsChart != null)
				for (event in eventsChart.events) //Event Notes
					for (i in 0...event[1].length)
						makeEvent(event, i);
		}
		catch(e:Dynamic) {}

		var oldNote:Note = null;
		var sectionsData:Array<SwagSection> = PlayState.SONG.notes;
		// las flechas negras de W3X y de SOUL (backend/BlackNotes): una seccion mas, solo aqui; el chart no cambia
		var black:Array<Dynamic> = backend.BlackNotes.forSong(Song.loadedSongName);
		if (black.length > 0) sectionsData = sectionsData.concat([cast {sectionNotes: black, sectionBeats: 4, mustHitSection: true}]);
		// en 4 teclas (backend/FourKeys), las notas de la tecla del medio son una flecha mas
		var middle:Array<Dynamic> = backend.FourKeys.extras(Song.loadedSongName);
		if (middle.length > 0) sectionsData = sectionsData.concat([cast {sectionNotes: middle, sectionBeats: 4, mustHitSection: true}]);
		var ghostNotesCaught:Int = 0;
		var daBpm:Float = Conductor.bpm;
	
		for (section in sectionsData)
		{
			if (section.changeBPM != null && section.changeBPM && section.bpm != null && daBpm != section.bpm)
				daBpm = section.bpm;

			for (i in 0...section.sectionNotes.length)
			{
				final songNotes: Array<Dynamic> = backend.FourKeys.swap(Song.loadedSongName, section.sectionNotes[i]);
				if (songNotes == null) continue;
				var spawnTime: Float = songNotes[0];
				var noteColumn: Int = Std.int(songNotes[1] % totalColumns);
				var holdLength: Float = songNotes[2];
				var noteType: String = !Std.isOfType(songNotes[3], String) ? Note.defaultNoteTypes[songNotes[3]] : songNotes[3];
				if (Math.isNaN(holdLength))
					holdLength = 0.0;

				var gottaHitNote:Bool = (songNotes[1] < totalColumns);

				if (i != 0) {
					// CLEAR ANY POSSIBLE GHOST NOTES
					for (evilNote in unspawnNotes) {
						var matches: Bool = (noteColumn == evilNote.noteData && gottaHitNote == evilNote.mustPress && evilNote.noteType == noteType);
						if (matches && Math.abs(spawnTime - evilNote.strumTime) < flixel.math.FlxMath.EPSILON) {
							if (evilNote.tail.length > 0)
								for (tail in evilNote.tail)
								{
									tail.destroy();
									unspawnNotes.remove(tail);
								}
							evilNote.destroy();
							unspawnNotes.remove(evilNote);
							ghostNotesCaught++;
							//continue;
						}
					}
				}

				var swagNote:Note = new Note(spawnTime, noteColumn, oldNote);
				var isAlt: Bool = section.altAnim && !gottaHitNote;
				swagNote.gfNote = (section.gfSection && gottaHitNote == section.mustHitSection);
				swagNote.animSuffix = isAlt ? "-alt" : "";
				swagNote.mustPress = gottaHitNote;
				swagNote.sustainLength = holdLength;
				swagNote.noteType = noteType;
	
				swagNote.scrollFactor.set();
				unspawnNotes.push(swagNote);

				var curStepCrochet:Float = 60 / daBpm * 1000 / 4.0;
				final roundSus:Int = Math.round(swagNote.sustainLength / curStepCrochet);
				if(roundSus > 0)
				{
					for (susNote in 0...roundSus)
					{
						oldNote = unspawnNotes[Std.int(unspawnNotes.length - 1)];

						var sustainNote:Note = new Note(spawnTime + (curStepCrochet * susNote), noteColumn, oldNote, true);
						sustainNote.animSuffix = swagNote.animSuffix;
						sustainNote.mustPress = swagNote.mustPress;
						sustainNote.gfNote = swagNote.gfNote;
						sustainNote.noteType = swagNote.noteType;
						sustainNote.scrollFactor.set();
						sustainNote.parent = swagNote;
						unspawnNotes.push(sustainNote);
						swagNote.tail.push(sustainNote);

						sustainNote.correctionOffset = swagNote.height / 2;
						if(!PlayState.isPixelStage)
						{
							if(oldNote.isSustainNote)
							{
								oldNote.scale.y *= Note.SUSTAIN_SIZE / oldNote.frameHeight;
								oldNote.scale.y /= playbackRate;
								oldNote.resizeByRatio(curStepCrochet / Conductor.stepCrochet);
							}

							if(ClientPrefs.data.downScroll)
								sustainNote.correctionOffset = 0;
						}
						else if(oldNote.isSustainNote)
						{
							oldNote.scale.y /= playbackRate;
							oldNote.resizeByRatio(curStepCrochet / Conductor.stepCrochet);
						}

						if (sustainNote.mustPress) sustainNote.x += FlxG.width / 2; // general offset
						else if(ClientPrefs.data.middleScroll)
						{
							sustainNote.x += 310;
							if(noteColumn > 1) //Up and Right
								sustainNote.x += FlxG.width / 2 + 25;
						}
					}
				}

				if (swagNote.mustPress)
				{
					swagNote.x += FlxG.width / 2; // general offset
				}
				else if(ClientPrefs.data.middleScroll)
				{
					swagNote.x += 310;
					if(noteColumn > 1) //Up and Right
					{
						swagNote.x += FlxG.width / 2 + 25;
					}
				}
				if(!noteTypes.contains(swagNote.noteType))
					noteTypes.push(swagNote.noteType);

				oldNote = swagNote;
			}
		}
		trace('["${SONG.song.toUpperCase()}" CHART INFO]: Ghost Notes Cleared: $ghostNotesCaught');
		for (event in songData.events) //Event Notes
			for (i in 0...event[1].length)
				makeEvent(event, i);

		unspawnNotes.sort(sortByTime);
		backend.FourKeys.tag(unspawnNotes);
		backend.AltPhrases.mark(songData.song, unspawnNotes);
		generatedMusic = true;
	}

	// called only once per different event (Used for precaching)
	function eventPushed(event:EventNote) {
		eventPushedUnique(event);
		if(eventsPushed.contains(event.event)) {
			return;
		}

		stagesFunc(function(stage:BaseStage) stage.eventPushed(event));
		eventsPushed.push(event.event);
	}

	// called by every event with the same name
	function eventPushedUnique(event:EventNote) {
		switch(event.event) {
			case "Change Character":
				var charType:Int = 0;
				switch(event.value1.toLowerCase()) {
					case 'gf' | 'girlfriend':
						charType = 2;
					case 'dad' | 'opponent':
						charType = 1;
					default:
						var val1:Int = Std.parseInt(event.value1);
						if(Math.isNaN(val1)) val1 = 0;
						charType = val1;
				}

				var newCharacter:String = event.value2;
				addCharacterToList(newCharacter, charType);

			case 'Play Sound':
				Paths.sound(event.value1); //Precache sound
		}
		stagesFunc(function(stage:BaseStage) stage.eventPushedUnique(event));
	}

	function eventEarlyTrigger(event:EventNote):Float {
		var returnedValue:Null<Float> = callOnScripts('eventEarlyTrigger', [event.event, event.value1, event.value2, event.strumTime], true);
		if(returnedValue != null && returnedValue != 0) {
			return returnedValue;
		}

		switch(event.event) {
			case 'Kill Henchmen': //Better timing so that the kill sound matches the beat intended
				return 280; //Plays 280ms before the actual position
		}
		return 0;
	}

	public static function sortByTime(Obj1:Dynamic, Obj2:Dynamic):Int
		return FlxSort.byValues(FlxSort.ASCENDING, Obj1.strumTime, Obj2.strumTime);

	function makeEvent(event:Array<Dynamic>, i:Int)
	{
		var subEvent:EventNote = {
			strumTime: event[0] + ClientPrefs.data.noteOffset,
			event: event[1][i][0],
			value1: event[1][i][1],
			value2: event[1][i][2]
		};
		eventNotes.push(subEvent);
		eventPushed(subEvent);
		callOnScripts('onEventPushed', [subEvent.event, subEvent.value1 != null ? subEvent.value1 : '', subEvent.value2 != null ? subEvent.value2 : '', subEvent.strumTime]);
	}

	public var skipArrowStartTween:Bool = false; //for lua
	private function generateStaticArrows(player:Int):Void
	{
		var strumLineX:Float = ClientPrefs.data.middleScroll ? STRUM_X_MIDDLESCROLL : STRUM_X;
		var strumLineY:Float = ClientPrefs.data.downScroll ? (FlxG.height - 150) : 50;
		for (i in 0...4)
		{
			// FlxG.log.add(i);
			var targetAlpha:Float = 1;
			if (player < 1)
			{
				if(!ClientPrefs.data.opponentStrums) targetAlpha = 0;
				else if(ClientPrefs.data.middleScroll) targetAlpha = 0.35;
			}

			var babyArrow:StrumNote = new StrumNote(strumLineX, strumLineY, i, player);
			babyArrow.downScroll = ClientPrefs.data.downScroll;
			if (!isStoryMode && !skipArrowStartTween)
			{
				//babyArrow.y -= 10;
				babyArrow.alpha = 0;
				FlxTween.tween(babyArrow, {/*y: babyArrow.y + 10,*/ alpha: targetAlpha}, 1, {ease: FlxEase.circOut, startDelay: 0.5 + (0.2 * i)});
			}
			else babyArrow.alpha = targetAlpha;

			if (player == 1)
				playerStrums.add(babyArrow);
			else
			{
				if(ClientPrefs.data.middleScroll)
				{
					babyArrow.x += 310;
					if(i > 1) { //Up and Right
						babyArrow.x += FlxG.width / 2 + 25;
					}
				}
				opponentStrums.add(babyArrow);
			}

			strumLineNotes.add(babyArrow);
			babyArrow.playerPosition();
		}
	}

	/** El video que va con la cancion (`startVideo`; la entrada de YARARARA), parado con ella: seguia corriendo detras del aviso o de la pausa. */
	function holdVideo(on:Bool)
	{
		#if VIDEOS_ALLOWED
		if (videoCutscene == null || !videoCutscene.exists) return;
		if (on) videoCutscene.pause();
		else videoCutscene.resume();
		#end
	}

	override function openSubState(SubState:FlxSubState)
	{
		stagesFunc(function(stage:BaseStage) stage.openSubState(SubState));
		if (paused)
		{
			holdVideo(true);
			if (FlxG.sound.music != null)
			{
				FlxG.sound.music.pause();
				vocals.pause();
				opponentVocals.pause();
			}
			FlxTimer.globalManager.forEach(function(tmr:FlxTimer) if(!tmr.finished) tmr.active = false);
			FlxTween.globalManager.forEach(function(twn:FlxTween) if(!twn.finished) twn.active = false);
		}

		super.openSubState(SubState);
	}

	public var canResync:Bool = true;
	override function closeSubState()
	{
		super.closeSubState();
		
		stagesFunc(function(stage:BaseStage) stage.closeSubState());
		if (paused)
		{
			holdVideo(false);
			if (FlxG.sound.music != null && !startingSong && canResync)
			{
				resyncVocals();
			}
			FlxTimer.globalManager.forEach(function(tmr:FlxTimer) if(!tmr.finished) tmr.active = true);
			FlxTween.globalManager.forEach(function(twn:FlxTween) if(!twn.finished) twn.active = true);

			paused = false;
			callOnScripts('onResume');
			resetRPC(startTimer != null && startTimer.finished);
		}
	}

	#if DISCORD_ALLOWED
	override public function onFocus():Void
	{
		super.onFocus();
		if (!paused && health > 0)
		{
			resetRPC(Conductor.songPosition > 0.0);
		}
	}

	override public function onFocusLost():Void
	{
		super.onFocusLost();
		if (!paused && health > 0 && autoUpdateRPC)
		{
			DiscordClient.changePresence(detailsPausedText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
		}
	}
	#end

	// Updating Discord Rich Presence.
	public var autoUpdateRPC:Bool = true; //performance setting for custom RPC things
	function resetRPC(?showTime:Bool = false)
	{
		#if DISCORD_ALLOWED
		if(!autoUpdateRPC) return;

		if (showTime)
			DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter(), true, songLength - Conductor.songPosition - ClientPrefs.data.noteOffset);
		else
			DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
		#end
	}

	function resyncVocals():Void
	{
		if(finishTimer != null) return;

		trace('resynced vocals at ' + Math.floor(Conductor.songPosition));

		FlxG.sound.music.play();
		#if FLX_PITCH FlxG.sound.music.pitch = playbackRate; #end
		Conductor.songPosition = FlxG.sound.music.time + Conductor.offset;

		var checkVocals = [vocals, opponentVocals];
		for (voc in checkVocals)
		{
			if (FlxG.sound.music.time < vocals.length)
			{
				voc.time = FlxG.sound.music.time;
				#if FLX_PITCH voc.pitch = playbackRate; #end
				voc.play();
			}
			else voc.pause();
		}
	}

	public var paused:Bool = false;
	public var canReset:Bool = true;
	var startedCountdown:Bool = false;
	var canPause:Bool = true;
	var freezeCamera:Bool = false;
	var allowDebugKeys:Bool = true;

	/** Logros de muertes (20/12/2026): cada muerte en una cancion, sin botplay ni el editor de charts. */
	function countDeath()
	{
		#if ACHIEVEMENTS_ALLOWED
		if (cpuControlled || chartingMode || backend.Raymond.playing || backend.StarGamble.story) return; // con Raymond no se cuentan (el usuario, 24/12/2026)
		Achievements.unlock('death_1');
		for (name in ['death_10', 'death_50', 'death_67']) Achievements.addScore(name);
		#end
	}

	// ------------------------------------------------------------------ cartas del inventario
	public var cardHud:objects.CardHud;

	/** Ataques del rival que han dado a BF en esta cancion (los cuenta su escenario). -1: la cancion no tiene. */
	public var attackHits(default, set):Int = -1;
	/** Cuando se conto el ultimo golpe y la ultima nota mala, y cuando paro uno el Real Like (ms): lo que para un objeto no cuenta para las estrellas. */
	var hitAt:Float = Math.NEGATIVE_INFINITY;
	var badAt:Float = Math.NEGATIVE_INFINITY;
	var stoppedAt:Float = Math.NEGATIVE_INFINITY;

	function set_attackHits(value:Int):Int
	{
		if (value > attackHits && attackHits >= 0)
		{
			if (stoppedAt == Conductor.songPosition) // el golpe que acaba de parar el Real Like
			{
				stoppedAt = Math.NEGATIVE_INFINITY;
				return attackHits;
			}
			hitAt = Conductor.songPosition;
		}
		return attackHits = value;
	}

	/** El Real Like ha parado un golpe: ni ese ataque ni esa nota mala cuentan, los haya apuntado ya su escenario o los apunte ahora. */
	public function hitStopped()
	{
		var now:Float = Conductor.songPosition;
		if (badAt == now && badHits > 0) badHits--;
		if (hitAt == now && attackHits > 0) attackHits--;
		else stoppedAt = now;
		badAt = hitAt = Math.NEGATIVE_INFINITY;
	}
	/** Lo que pasa entre esta cancion y la que va detras en su nodo del mapa (`nextSong`): lo pone el escenario y llama a lo que le dan para seguir. */
	public var betweenSongs:(Void->Void)->Void = null;
	/** Notas de ESPACIO falladas (VS VAMP; las cuenta VampStage), para la estrella 'space'. -1: la cancion no tiene. */
	public var spaceMisses:Int = -1;
	/** En 4 teclas (backend/FourKeys): lo que pasa en el escenario al tocar o fallar una de las notas que eran de la tecla del medio. */
	public var centerHit:Void->Void = null;
	public var centerMiss:Void->Void = null;
	/** Corazones que le quedan a BF (Ursed, de 0,5 a 3; lo lleva UrsedStage), para la mision 'hearts'. -1: la cancion no tiene. */
	public var heartsLeft:Float = -1;

	// ------------------------------------------------------------------ lo que miran las misiones nuevas (23/12/2026)
	/** El mejor combo ('combo'), las notas malas tocadas ('bad'; las que anula algo, no), las notas largas
		soltadas antes de tiempo ('holds') y las teclas pulsadas sin nota ('ghost'). */
	public var bestCombo:Int = 0;
	public var badHits:Int = 0;
	public var holdsLost:Int = 0;
	public var ghostTaps:Int = 0;
	/** Los 1-Up que le han salvado en esta partida ('revive': ganar despues de que uno te salve). */
	public var livesSpent:Int = 0;
	/** La vida mas baja de la cancion, de 0 a 2 ('steady'). */
	public var lowestHealth:Float = 2;
	/** Lo mas alto que ha llegado el contador de la cancion ('gauge': miedo, calor, ventanas...). Lo apunta su escenario. -1: no tiene. */
	public var gaugePeak:Float = -1;
	/** La marca propia de la cancion al acabar ('own': anillos, seguidores, toques a la nariz...). La lleva su escenario. -1: no tiene. */
	public var ownScore:Float = -1;
	/** Las cartas y los objetos con los que se empezo la cancion ('with' y 'nogear'). */
	var gearStart:Array<String> = [];

	/** El escenario apunta como va su contador (0 a 100, o lo que cuente). */
	public function trackGauge(value:Float)
		gaugePeak = Math.max(gaugePeak, value);
	/** Lo que se sabe de la partida acabada para las misiones del mapa (OverworldData.takeStars, 21/12/2026). */
	public function songStats():backend.OverworldData.SongStats
	{
		var bads:Int = ratingsData != null && ratingsData.length > 3 ? ratingsData[2].hits + ratingsData[3].hits : 0;
		return {
			misses: starMisses(),
			accuracy: ratingPercent,
			hits: attackHits,
			space: spaceMisses,
			sloppy: starMisses() + bads,
			health: health / 2,
			hearts: heartsLeft,
			gearUsed: gearStart.length > 0,
			combo: bestCombo,
			bad: badHits,
			lowest: lowestHealth / 2,
			gauge: gaugePeak,
			own: ownScore,
			secret: states.OverworldState.songSecret,
			gear: gearStart,
			holds: holdsLost,
			ghost: ghostTaps,
			revived: livesSpent > 0
		};
	}

	/**
	 * Lo llamaban los escenarios con un secreto para el susurro de Gaster de la carta amarilla de antes. Desde el 20/12/2026 la
	 * amarilla hace otra cosa y no suena nada; se queda para no tocar a quien la llama.
	 */
	public function secretHint() {}

	/** Los trozos de nota larga tambien curan (`useModHealth`). */
	var sustainsHeal:Bool = false;
	/**
	 * Una nota larga que se ha dejado pasar entera: en Psych, con las largas de Guitar Hero, no es un fallo ni quita vida (decision suya del
	 * 24/12/2026: igual en todas las canciones). El escenario recibe `noteMiss` igual: el que cobre algo propio, que lo pregunte antes.
	 */
	public function ignoredLong(note:Note):Bool
		return looseHolds ? note != null && note.extraData.get('free') == true : note != null && guitarHeroSustains && note.parent == null && note.tail.length > 0 && note.missed && note.noteType != Note.BLACK_NOTE;

	/**
	 * Notas largas de Codename (Friday Night Dustin', 28/12/2026; apagado en las demas canciones; lo pone el escenario, sin las de Guitar Hero): cada trozo
	 * va por su cuenta. Se puede volver a coger la larga tras soltarla, o cogerla sin haber tocado su cabeza; cada trozo cogido cura y cada trozo soltado quita
	 * vida. Cada vez que se suelta cuenta un solo fallo (en el mod, uno por trozo) y la que se deja pasar entera sigue sin contar (suyo, 24/12/2026).
	 */
	public var looseHolds:Bool = false;
	/**
	 * La posicion de la cancion sigue al reloj de verdad y no a la suma de pasos fijos de flixel (Friday Night Dustin', 28/12/2026; apagado en las demas).
	 * Con el paso fijo, por debajo de los FPS puestos el juego va a camara lenta y las notas llegaban tarde; en Codename siguen siempre a la musica.
	 */
	public var musicClock:Bool = false;
	var clockAt:Float = 0;

	/** Segundos de verdad desde el fotograma anterior. Tras una pausa o un paron, la cancion salta a donde va la musica. */
	function musicTick(elapsed:Float):Float
	{
		var now:Float = haxe.Timer.stamp();
		var passed:Float = now - clockAt;
		clockAt = now;
		if (passed >= 0 && passed <= 0.25) return passed;
		if (!startingSong && FlxG.sound.music != null && FlxG.sound.music.playing) Conductor.songPosition = FlxG.sound.music.time + Conductor.offset;
		return elapsed;
	}

	/**
	 * La vida por nota de Psych 0.4 a 0.7: 0.023 por acierto, 0.0475 por fallo, y cada trozo de nota larga tambien cura (en
	 * Psych 1.0, no). Para las canciones de esos motores que quitan vida solas y cuentan con ello: en Abandoned, sin esto, la
	 * inundacion mata aunque se acierte todo. La llama el escenario en createPost.
	 */
	public function useModHealth()
	{
		sustainsHeal = true;
		for (note in unspawnNotes)
		{
			note.hitHealth = 0.023;
			note.missHealth = 0.0475;
		}
	}

	/** Vida que quita el rival al cantar: con la carta azul no quita nada. */
	public function drainHealth(amount:Float)
	{
		if (Cards.on('blue')) return;
		// bloque azul: 10 s en los que el drenaje cura
		health = blockOn('blue') ? health + amount : rosaryStops(health, health - amount);
	}

	/** Un trozo de la cancion en el que las notas no curan (Crossed Out, mientras dispara Cuphead); se pone junto con `noHealing`. */
	public var healsOff:Bool = false;

	/** Rosary: el rival no baja la vida del 40 % (los fallos si). Devuelve hasta donde baja de verdad. */
	public inline function rosaryStops(from:Float, to:Float):Float
		return Items.count(Items.ROSARY) > 0 && itemHealRate > 0 ? Math.max(to, Math.min(from, Items.ROSARY_FLOOR)) : to;

	/**
	 * Un ataque que mata de un golpe va a dar a BF: true si algo lo para, y entonces no hace nada. Lo salvaba la carta cafe de antes; desde el 30/12/2026, el
	 * Real Like (el primero de la cancion). Un escenario que mata con `health = 0` usa `killHit`.
	 */
	public function cardSavesLife():Bool
		return !practiceMode && !replaying && !gaveUp && !isDead && !endingSong && special != null && special.stopsKill();

	/** Lo que baja ahora la vida es un ataque mortal, quite lo que quite. */
	public var killing:Bool = false;

	/** Un ataque que mata de un golpe, sin mirar la vida que quede. Devuelve si ha dado: el Real Like para el primero. */
	public function killHit():Bool
	{
		killing = true;
		health = 0;
		killing = false;
		return health <= 0;
	}

	/**
	 * Carta cafe (20/12/2026): un ataque que se esquiva con ESPACIO se esquiva solo. Lo llaman los escenarios al llegar el ataque:
	 * true, y cuentan que ha esquivado. Los de la estrella de Let There Be Light (los golpes que te dan) cuentan como golpes.
	 */
	public function cardDodges():Bool
	{
		if (replaying) return true; // ya paso: ni gasta nada ni cuenta
		if (practiceMode || isDead || endingSong) return false;
		if (!Cards.on('brown')) return special != null && special.endTask(); // Task Manager: los cinco primeros
		if (cardHud != null) cardHud.use('brown');
		return true;
	}

	/** Lo que cobra la carta morada (24/12/2026; antes, la cafe): la vida no pasa de la mitad de la barra. Solo la carta, no su bloque. */
	static inline final PURPLE_CAP:Float = 1;
	var purpleCap:Bool = false;

	/**
	 * Carta roja (20/12/2026): una nota mala (de las que cuentan como fallo al tocarlas) no hace nada. Devuelve true si la ha
	 * quitado de en medio; quien llama no sigue.
	 */
	function cardIgnoresBadNote(note:Note):Bool
	{
		if ((!note.hitCausesMiss && !note.badNote) || !note.mustPress || note.noteType == Note.BLACK_NOTE) return false;
		if (!badNoteTouched(note)) return false;
		note.wasGoodHit = true;
		if (!note.isSustainNote) invalidateNote(note);
		return true;
	}

	/**
	 * Se ha tocado una nota mala: la cuenta para la mision 'bad' y dice si algo la anula (la carta roja, un bloque rojo o Cirno's 9).
	 * Lo que se anula no cuenta (con la carta, desde el 27/12/2026: lo pidio el). La llama cardIgnoresBadNote; un escenario que mira el las pulsaciones (Gorefield) la llama el.
	 */
	public function badNoteTouched(note:Note):Bool
	{
		if (note.isSustainNote) // los trozos de una larga hacen lo que hizo su cabeza
			return Cards.on('red') || (note.parent != null && note.parent.extraData.get('badIgnored') == true);
		if (!Cards.on('red'))
		{
			var stopped:Bool = redBlocks > 0;
			if (stopped) redBlocks--; // bloque rojo: las tres siguientes
			else stopped = special != null && special.badNote();
			if (stopped) note.extraData.set('badIgnored', true);
			else
			{
				badHits++;
				badAt = Conductor.songPosition;
			}
			return stopped;
		}
		if (cardHud != null) cardHud.use('red');
		if (special != null) special.badNote(); // Cirno las cuenta igual: su precision es aparte de lo que hace la roja
		return true;
	}

	/** Los objetos especiales de W4 en adelante, si hay alguno en uso. */
	public var special:objects.SpecialItems;
	/** Cold Lasagna: cuanta vida cabe por encima de la barra (0 a 2). */
	public var healthExtra:Float = 0;

	/** Hasta donde llega la vida ahora mismo: el tope de la barra (y la reserva de la Cold Lasagna). Sin tope, infinito. */
	public var maxHealth(get, never):Float;
	inline function get_maxHealth():Float
		return healthBar == null || healthBar.bounds == null || healthBar.bounds.max == null ? Math.POSITIVE_INFINITY
			: healthBar.bounds.max + (itemHealRate > 0 ? healthExtra : 0);

	/** Cat Ears: cuantos segundos antes salen los avisos de los ataques de ESPACIO. Lo miran los escenarios que tienen. */
	public function warnAhead():Float
		return Items.count(Items.CAT_EARS) > 0 ? Items.EARS_SECONDS : 0;

	/** Cat Ears: por cuanto se multiplica el rato en que vale pulsar ESPACIO para esquivar o dar una de sus notas (el usuario, 29/12/2026). */
	public function spaceMargin():Float
		return Items.count(Items.CAT_EARS) > 0 ? Items.EARS_MARGIN : 1;

	/** Cat Ears donde antes del ataque no suena nada (el aviso es la propia nota que baja): un aviso bajito y las orejas saltan a la
		vista. Lo llaman los escenarios `warnAhead()` segundos antes; sin el objeto no hace nada (23/12/2026). */
	public function earsCue()
	{
		if (warnAhead() <= 0) return;
		#if debug
		trace('CAT EARS: aviso a ${Math.round(Conductor.songPosition) / 1000}s');
		#end
		FlxG.sound.play(Paths.sound('qt/alert'), 0.45);
		if (cardHud != null) cardHud.pingItem(Items.CAT_EARS);
	}

	/** La vida de esta cancion se ve como un contador (los corazones de SteamUnlocked): la carta amarilla tira su dado en cada fallo. */
	public var rollMisses:Bool = false;

	/** Carta azul: lo que cura cada nota baja un 10 % por cada cinco fallos; con 50, nada. */
	inline function blueHeal():Float
		return Cards.pays('blue') ? Math.max(0, 1 - 0.1 * Math.floor(songMisses / 5)) : 1;

	/**
	 * Carta naranja (20/12/2026): en las canciones donde no se puede curar (las marca su escenario con `noHealing`), los fallos
	 * quitan la mitad. A cambio, el reloj de abajo (`updateHealthClock`).
	 */
	public var noHealing:Bool = false;
	/** Se cura, pero poco (Teto the 31st: solo las largas): la carta naranja vale igual, y nada mas cambia (el, 26/12/2026). */
	public var scarceHealing:Bool = false;

	/**
	 * Lo que cobra la carta naranja (24/12/2026): con un 20 % de vida o menos suena sin parar el aviso de tiempo de Touhou 11.
	 */
	var orangeClock:Bool = false;
	var clockTick:Float = 0;
	/** La vida (la barra va de 0 a 2) por debajo de la cual suena: 0,4 = el 20 % de la barra (21/12/2026; antes 0,2, el 10 %). */
	static inline final CLOCK_HEALTH:Float = 0.4;

	function updateHealthClock(elapsed:Float)
	{
		if (health > CLOCK_HEALTH || startingSong || endingSong || paused || isDead) return;
		clockTick -= elapsed;
		if (clockTick > 0) return;
		clockTick = 0.5;
		FlxG.sound.play(Paths.sound('danmaku/timeout'), 0.7);
	}

	/**
	 * Lo que cobra la carta cafe (24/12/2026; antes, la naranja): al acabar el turno del jugador, sus teclas se bloquean hasta pulsar ESPACIO N veces (se
	 * puede hacer durante todo el turno del rival). Un candado sobre cada flecha y un cuadrito por pulsacion (desaparece al
	 * pulsar; 21/12/2026, opcion B de su respuesta: antes, una barra morada que pisaba el reloj).
	 * N depende del hueco hasta la siguiente nota del jugador: floor(segundos x LOCK_PER_SEC), entre LOCK_MIN y LOCK_MAX.
	 * El turno se acaba con la ultima nota del jugador antes de un hueco de LOCK_GAP o mas (21/12/2026): antes se miraba el
	 * mustHitSection del chart, y en canciones como Let There Be Light, donde el jugador canta en secciones del rival, el bloqueo
	 * caia con notas encima y no daba tiempo a quitarlo.
	 */
	static inline final LOCK_MIN:Int = 6;
	static inline final LOCK_MAX:Int = 24;
	static inline final LOCK_PER_SEC:Float = 3;
	/** Hueco minimo (ms reales) hasta la siguiente nota del jugador para que haya bloqueo: tiempo de sobra para LOCK_MIN pulsaciones. */
	static inline final LOCK_GAP:Float = 2000;
	var brownLock:Bool = false;
	/** Pulsaciones que faltan (0 = sin bloqueo) y las de este bloqueo. */
	var keyLock:Int = 0;
	var lockTotal:Int = LOCK_MIN;
	/** El HUD del bloqueo: panel tras las flechas, un candado por flecha, un cuadrito por pulsacion y el rotulo. */
	var lockPanel:FlxSprite;
	/** Cuanto se ve del bloqueo: entra y sale con una transicion (30/12/2026). */
	var lockShown:Float = 0;
	var lockSprites:Array<FlxSprite> = [];
	var lockBoxes:Array<FlxSprite> = [];
	var lockLabel:FlxText;
	/** Vibracion de los candados al pulsar (1 -> 0). */
	var lockShake:Float = 0;
	/** La camara de tus flechas si no es la del HUD (Rempalago, 30/12/2026): los candados van en ella. La pone el escenario. */
	public var lockCams:Array<FlxCamera> = null;
	/** ms de cancion en que empieza el bloqueo (al acabar la ultima nota del turno, con su nota larga); -1, ninguno. */
	var lockAt:Float = -1;
	/** En este fotograma el bloqueo se ha comido un ESPACIO: los escenarios donde ESPACIO es una nota (VS VAMP) no lo cuentan
		como pulsar sin nota (21/12/2026: con el bloqueo, quitar el bloqueo en Violent quitaba vida). */
	public var lockAte(default, null):Bool = false;
	#if debug
	/** `-lockbot`: el bot respeta el bloqueo (no toca mientras dura; las que se le pasan cuentan como fallo) y lo quita
	 * pulsando ESPACIO cada 0,12 s. Con 0 fallos, ningun bloqueo cayo con notas encima. */
	static var lockBot:Bool = Sys.args().contains('-lockbot');
	static var rateBad:Bool = Sys.args().contains('-ratebad');
	var lockBotTime:Float = 0;
	/** Lo que la prueba apunta en song_test.txt (SongTester lo lee al acabar). */
	public static var testLog:Array<String> = [];
	#end

	/** Notas que cuentan como turno del jugador: ni malas, ni bloques, ni las que no se tocan. */
	inline function isTurnNote(n:Note):Bool
		return n != null && n.mustPress && !n.isSustainNote && !n.ignoreNote && !n.hitCausesMiss && n.blockColor.length < 1;

	/** La siguiente nota del jugador sin tocar ni fallar a partir de `from` (ms), quitando `skip`; -1 si no queda ninguna. */
	function nextTurnNote(from:Float, skip:Note):Float
	{
		var best:Float = -1;
		for (n in notes.members)
			if (n != skip && n != null && n.alive && isTurnNote(n) && !n.wasGoodHit && !n.tooLate && n.strumTime >= from
				&& (best < 0 || n.strumTime < best))
				best = n.strumTime;
		for (n in unspawnNotes) // ordenadas por tiempo: la primera que valga es la mas cercana
		{
			if (best >= 0 && n.strumTime >= best) break;
			if (n != skip && isTurnNote(n) && n.strumTime >= from)
			{
				best = n.strumTime;
				break;
			}
		}
		return best;
	}

	/** Al tocar o fallar una nota del jugador: si es la ultima antes de un hueco largo, el bloqueo empieza al acabar ella. */
	function lockNoteDone(note:Note)
	{
		if (!isTurnNote(note) || keyLock > 0) return;
		var end:Float = note.strumTime + note.sustainLength;
		var next:Float = nextTurnNote(note.strumTime, note);
		if (next < 0) return; // la ultima de la cancion
		if ((next - end) / playbackRate >= LOCK_GAP) lockAt = end;
		else if (lockAt >= 0 && next < lockAt) lockAt = -1;
	}

	function startKeyLock()
	{
		lockAt = -1;
		var next:Float = nextTurnNote(Conductor.songPosition, null);
		var gap:Float = next < 0 ? LOCK_GAP / 1000 : (next - Conductor.songPosition) / 1000 / playbackRate;
		lockTotal = Std.int(Math.max(LOCK_MIN, Math.min(LOCK_MAX, Math.floor(gap * LOCK_PER_SEC))));
		keyLock = lockTotal;
		lockShake = 0;
		lockBuildBoxes();
		FlxG.sound.play(Paths.sound('cards/move'), 0.8);
		if (cardHud != null) cardHud.use('brown');
		#if debug
		testLog.push('LOCK ${Math.round(Conductor.songPosition / 100) / 10}s, siguiente nota ${next < 0 ? 'ninguna' : Std.string(Math.round(next / 100) / 10) + 's'}, pulsaciones $lockTotal');
		#end
	}

	/** El mismo bloqueo pedido por un escenario (el captcha de Machine Love, 23/12/2026), lleve o no la carta cafe. */
	public function forceKeyLock(presses:Int)
	{
		keyLock = Std.int(Math.max(keyLock, presses));
		lockTotal = Std.int(Math.max(1, keyLock));
		lockShake = 0;
		lockBuildBoxes();
		FlxG.sound.play(Paths.sound('cards/move'), 0.8);
	}

	public function keysLocked():Bool
		return keyLock > 0;

	/** Una pulsacion del bloqueo con otra tecla que ESPACIO. */
	public function pressKeyLock()
		if (keyLock > 0) keyLock--;

	/** Los cuadritos del bloqueo (uno por pulsacion): se rehacen en cada bloqueo porque N cambia. */
	function lockBuildBoxes()
	{
		for (b in lockBoxes)
		{
			remove(b, true);
			b.destroy();
		}
		lockBoxes = [];
		for (i in 0...lockTotal)
		{
			var b:FlxSprite = new FlxSprite().makeGraphic(8, 8, 0xFFD8A878);
			b.cameras = [camHUD];
			add(b);
			lockBoxes.push(b);
		}
	}

	/** Crea (una vez) los candados, el panel y el rotulo del bloqueo. Hay uno por flecha del jugador. */
	function lockBuildHud()
	{
		lockPanel = new FlxSprite().makeGraphic(8, 8, 0xFF3A1E08);
		lockPanel.alpha = 0.55;
		lockPanel.cameras = [camHUD];
		add(lockPanel);
		for (i in 0...playerStrums.length)
		{
			var lk:FlxSprite = new FlxSprite().loadGraphic(Paths.image('cards/lock')); // el candado del usuario (27/12/2026; art/cards/lock_source.png)
			lk.antialiasing = ClientPrefs.data.antialiasing;
			lk.cameras = [camHUD];
			add(lk);
			lockSprites.push(lk);
		}
		lockLabel = new FlxText(0, 0, 400, '', 22);
		lockLabel.setFormat(Paths.font('vcr.ttf'), 22, 0xFFFFE2C0, CENTER, FlxTextBorderStyle.OUTLINE, 0xFF3A1E08);
		lockLabel.borderSize = 2;
		lockLabel.cameras = [camHUD];
		add(lockLabel);
	}

	function updateKeyLock(elapsed:Float)
	{
		if (lockSprites.length < 1)
		{
			if (playerStrums.members[0] == null) return;
			lockBuildHud();
		}
		if (lockAt >= 0 && keyLock <= 0 && Conductor.songPosition >= lockAt && !endingSong) startKeyLock();
		var on:Bool = keyLock > 0;
		lockShown = objects.SoftShow.step(lockShown, on, elapsed);
		lockPanel.visible = lockLabel.visible = lockShown > 0;
		for (lk in lockSprites) lk.visible = lockShown > 0;
		if (!on)
		{
			lockShake = 0;
			if (lockShown > 0) lockLayout();
			else for (b in lockBoxes) b.visible = false;
			return;
		}
		var press:Bool = FlxG.keys.justPressed.SPACE || controls.justPressed('dodge'); // la que dice el rotulo, o el boton del mando
		#if debug
		if ((lockBot && cpuControlled || backend.BetaTester.reacts()) && !paused && (lockBotTime += FlxG.elapsed) >= 0.12)
		{
			lockBotTime = 0;
			press = true;
		}
		#end
		if (press && !paused)
		{
			lockAte = true;
			keyLock--;
			lockShake = 1;
			FlxG.sound.play(Paths.sound(keyLock > 0 ? 'mech/unlock_press' : 'mech/unlocked'), 0.6);
		}
		lockShake = Math.max(0, lockShake - elapsed * 5);
		lockLayout();
	}

	/** Si esa flecha se ve: las dos de mas de Rempalago estan escondidas, encima de otras, hasta sus 6 teclas. */
	function lockable(strum:StrumNote):Bool
		return strum.ID < 4 || (strum.visible && strum.alpha > 0.1);

	/** Coloca todo siguiendo a las flechas (que a veces se mueven): candados encima, cuadritos y rotulo al otro lado del reloj. */
	function lockLayout()
	{
		var first:StrumNote = playerStrums.members[0];
		if (first == null) return;
		var down:Bool = ClientPrefs.data.downScroll;
		var left:Float = first.x;
		var right:Float = first.x + first.width;
		for (st in playerStrums.members)
			if (st != null && lockable(st))
			{
				left = Math.min(left, st.x);
				right = Math.max(right, st.x + st.width);
			}
		var width:Float = right - left;
		if (lockCams != null) for (spr in [lockPanel, lockLabel].concat(lockSprites).concat(lockBoxes)) spr.cameras = lockCams;
		var top:Float = first.y;
		var h:Float = first.height;
		var open:Float = objects.SoftShow.pop(lockShown);
		lockPanel.alpha = 0.55 * lockShown;
		lockLabel.alpha = lockShown;
		lockPanel.setPosition(left, top);
		lockPanel.setGraphicSize(Std.int(width), Std.int(h));
		lockPanel.updateHitbox();
		lockPanel.setPosition(left, top);
		for (i in 0...lockSprites.length)
		{
			var st:StrumNote = playerStrums.members[i];
			var lk:FlxSprite = lockSprites[i];
			if (st == null) continue;
			lk.visible = lockable(st);
			lk.alpha = lockShown;
			lk.setGraphicSize(Std.int(Math.max(1, Math.min(st.width, st.height) * 0.96 * open))); // tapa la flecha entera, como una reja
			lk.updateHitbox();
			var sh:Float = lockShake * 5;
			lk.setPosition(st.x + (st.width - lk.width) / 2 + FlxG.random.float(-sh, sh), st.y + (st.height - lk.height) / 2 + FlxG.random.float(-sh, sh));
		}
		// cuadritos: una fila al lado de las flechas del lado contrario al reloj (debajo si el scroll va arriba, encima si va abajo)
		var n:Int = lockBoxes.length;
		var gapPx:Float = 3;
		var size:Float = Math.max(5, Math.min(18, Math.floor((width - gapPx * (n - 1)) / n)));
		var rowW:Float = size * n + gapPx * (n - 1);
		var rowY:Float = down ? top - size - 8 : top + h + 8;
		for (i in 0...n)
		{
			var b:FlxSprite = lockBoxes[i];
			// el gastado se encoge en su hueco
			b.alpha = i < keyLock ? lockShown : objects.SoftShow.step(b.alpha, false, FlxG.elapsed, 0.12);
			b.visible = b.alpha > 0;
			var box:Float = Math.max(1, size * (i < keyLock ? 1 : b.alpha));
			b.setGraphicSize(Std.int(box), Std.int(box));
			b.updateHitbox();
			b.setPosition(left + (width - rowW) / 2 + i * (size + gapPx) + (size - box) / 2, rowY + (size - box) / 2);
		}
		lockLabel.text = '${objects.HoldToSkip.keyName()} x$keyLock';
		lockLabel.fieldWidth = width;
		lockLabel.setPosition(left, down ? rowY - lockLabel.height - 2 : rowY + size + 4);
	}

	/**
	 * Lado del SICK!! y el combo (20/12/2026): 0, donde siempre; 1, justo a la derecha de las flechas del jugador; -1, justo a
	 * la izquierda. A la misma altura y del mismo tamano: solo se corre lo justo para no tapar las notas que suben. Lo ponen
	 * los escenarios de video del Vocaloid Pack (-1) y Let There Be Light (1). Sigue a las flechas si se mueven.
	 */
	public var comboSide:Int = 0;

	function comboPlacement():Float
	{
		var placement:Float = FlxG.width * 0.35;
		if (comboSide == 0 || playerStrums == null || playerStrums.length < 1) return placement;
		var left:Float = FlxG.width;
		var right:Float = 0;
		for (strum in playerStrums.members)
			if (strum != null)
			{
				left = Math.min(left, strum.x);
				right = Math.max(right, strum.x + strum.width);
			}
		// el SICK!! va de placement - 90 (los numeros) a placement + 242 (el letrero, a 0.7)
		return comboSide > 0 ? right + 120 : left - 272;
	}

	// ------------------------------------------------------------------ bloques «!» (docs/specs/cards.md, "Bloques")
	/** Segundos que dura un bloque verde, azul, naranja o morado (otro del mismo color vuelve a empezar la cuenta). */
	public static inline final BLOCK_TIME:Float = 10;
	/** Hay bloques en la cancion (o los habia): updateBlocks corre. */
	var blockNotes:Bool = false;
	var blockTimers:Map<String, Float> = [];
	/** Bloque rojo: notas malas que aun no hacen nada. Bloque cafe: ataques que se esquivan solos. Se suman. */
	var redBlocks:Int = 0;
	var brownBlocks:Int = 0;
	/** Bloque amarillo: lo pone el escenario con una vida que se cuenta (suma `n` sin pasar del maximo). */
	public var blockCounter:Int->Void = null;
	var blockHud:FlxSpriteGroup;
	/** Una fila por color: cada una entra por la izquierda, se va por ahi y baja a su sitio cuando se va otra. */
	var blockRows:Map<String, {icon:FlxSprite, label:FlxText, bar:FlxSprite, shown:Float, y:Float}> = [];
	var glitchTime:Float = 0;
	var glitchBars:Array<FlxSprite> = [];
	/** Bloque morado: donde estaban las flechas al empezar la cancion, y si la carta morada la ha puesto el bloque. */
	var strumHome:Array<Array<Float>>;
	var purpleFromBlock:Bool = false;
	var purpleOut:Float = 0;
	var purpleScripted:Array<Array<Float>>;

	public inline function blockOn(color:String):Bool
		return blockTimers.exists(color) && blockTimers.get(color) > 0;

	/** Carta verde o bloque verde: los dibujos que tapan la pantalla o las notas no salen (los mira cada escenario). */
	public function distractionsHidden():Bool
		return Cards.on('green') || blockOn('green');

	/** Los bloques solo salen en los niveles del mapa, no en el Freeplay ni en Codes (20/12/2026, peticion del usuario). En las
		pruebas de la debug, tambien con `-card` (la cancion como si se abriera desde el mapa) o `-blocks`. */
	static function blocksAllowed():Bool
	{
		if (states.OverworldState.fromOverworld) return true;
		#if debug
		var args:Array<String> = Sys.args();
		return args.contains('-card') || args.contains('-blocks');
		#else
		return false;
		#end
	}

	/** data/song_blocks.json: los bloques de cada cancion (ms, carril del jugador 0-3, color). */
	function addSongBlocks()
	{
		if (!blocksAllowed())
		{
			// los del chart (tipos `Yellow Block`...) tampoco
			for (note in unspawnNotes.filter(n -> n.blockColor.length > 0))
			{
				unspawnNotes.remove(note);
				note.destroy();
			}
			return;
		}
		var list:Array<Dynamic> = null;
		try
		{
			var raw:String = Paths.getTextFromFile('data/song_blocks.json');
			if (raw != null) list = Reflect.field(haxe.Json.parse(raw), Paths.formatToSongPath(SONG.song));
		}
		catch (e:Dynamic) trace('song_blocks.json: $e');
		if (list != null)
			for (data in list)
			{
				var color:String = Std.string(data.color).toLowerCase();
				if (!Note.BLOCK_COLORS.contains(color)) continue;
				var lane:Int = Std.int(data.lane) % 4;
				var block:Note = new Note(data.time, lane, null);
				block.mustPress = true;
				block.noteType = color.charAt(0).toUpperCase() + color.substr(1) + Note.BLOCK_SUFFIX;
				block.scrollFactor.set();
				block.x += FlxG.width / 2;
				unspawnNotes.push(block);
			}
		for (note in unspawnNotes)
			if (note.blockColor.length > 0)
			{
				note.makeBlock();
				blockNotes = true;
			}
		if (!blockNotes) return;
		unspawnNotes.sort(sortByTime);
		for (color in Note.BLOCK_COLORS) Paths.sound(blockSound(color));
		blockHud = new FlxSpriteGroup();
		blockHud.cameras = [camOther];
		add(blockHud);
	}

	inline function blockSound(color:String):String
		return color == 'black' ? 'badnoise1' : 'danmaku/item';

	/** Se ha tocado un bloque: su efecto. Con la carta de su mismo color no anade nada (ya se tiene). */
	function hitBlock(note:Note)
	{
		note.wasGoodHit = true;
		var spr = playerStrums.members[note.noteData];
		if (spr != null) spr.playAnim('confirm', true);
		if (!note.isSustainNote) invalidateNote(note);
		var color:String = note.blockColor;
		FlxG.sound.play(Paths.sound(blockSound(color)), 0.8);
		if (Cards.on(color)) return;
		switch (color)
		{
			case 'yellow':
				if (blockCounter != null) blockCounter(1);
			case 'red':
				redBlocks += 3;
			case 'brown':
				brownBlocks += 1;
			case 'black':
				glitchTime = 1;
			case 'purple':
				blockTimers.set(color, BLOCK_TIME);
				if (!Cards.active.contains('purple'))
				{
					Cards.active.push('purple'); // los escenarios y los scripts dejan de mover las flechas
					purpleFromBlock = true;
				}
			default:
				blockTimers.set(color, BLOCK_TIME);
		}
	}

	/** Bloque cafe: el siguiente ataque con ESPACIO se esquiva solo (y no cuenta como golpe). */
	public function blockDodges():Bool
	{
		if (brownBlocks <= 0 || isDead || endingSong) return false;
		brownBlocks--;
		return true;
	}

	/** Carta, bloque cafe o Task Manager: los escenarios con ataques que se esquivan con ESPACIO lo preguntan al llegar uno. Primero
		gasta el bloque, como RayAttacks (21/12/2026). Lo que esquivan **es limpio para las estrellas** (el, 27/12/2026; antes, con la
		carta y el Task Manager, la mision lo contaba como golpe). */
	public function autoDodge():Bool
		return blockDodges() || cardDodges();

	function updateBlocks(elapsed:Float)
	{
		if (strumHome == null && startedCountdown && !startingSong && strumLineNotes != null)
			strumHome = [for (strum in strumLineNotes.members) [strum.x, strum.y, strum.angle, strum.direction, strum.scale.x, strum.scale.y]];
		if (!paused)
			for (color in blockTimers.keys())
			{
				var left:Float = blockTimers.get(color) - elapsed;
				blockTimers.set(color, Math.max(0, left));
				if (color == 'purple' && left <= 0 && purpleFromBlock)
				{
					Cards.active.remove('purple');
					purpleFromBlock = false;
					purpleOut = 0.6;
				}
			}
		updateGlitch(elapsed);
		updateBlockHud(elapsed);
	}

	/** Bloque morado: las flechas van poco a poco a su sitio, y al acabar vuelven poco a poco a lo que hace la cancion. */
	function updatePurpleBlock(elapsed:Float)
	{
		if (strumHome == null || paused) return;
		var members = strumLineNotes.members;
		if (blockOn('purple'))
		{
			var t:Float = Math.min(1, elapsed * 6);
			for (i in 0...members.length)
			{
				var strum = members[i];
				var home = strumHome[i];
				if (strum == null || home == null) continue;
				strum.x += (home[0] - strum.x) * t;
				strum.y += (home[1] - strum.y) * t;
				strum.angle += (home[2] - strum.angle) * t;
				strum.direction += (home[3] - strum.direction) * t;
				strum.scale.set(strum.scale.x + (home[4] - strum.scale.x) * t, strum.scale.y + (home[5] - strum.scale.y) * t);
			}
			purpleScripted = null;
		}
		else if (purpleOut > 0)
		{
			purpleOut -= elapsed;
			var k:Float = Math.max(0, purpleOut / 0.6); // 1 = en su sitio, 0 = donde las pone la cancion
			for (i in 0...members.length)
			{
				var strum = members[i];
				var home = strumHome[i];
				if (strum == null || home == null) continue;
				strum.x += (home[0] - strum.x) * k;
				strum.y += (home[1] - strum.y) * k;
				strum.angle += (home[2] - strum.angle) * k;
				strum.direction += (home[3] - strum.direction) * k;
			}
		}
	}

	/** Bloque negro: un segundo con la pantalla llena de glitch. */
	function updateGlitch(elapsed:Float)
	{
		if (glitchTime <= 0)
		{
			for (bar in glitchBars) bar.visible = false;
			return;
		}
		glitchTime -= elapsed;
		if (glitchBars.length < 1)
			for (i in 0...18)
			{
				var bar = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
				bar.cameras = [camOther];
				bar.origin.set(0, 0);
				glitchBars.push(bar);
				add(bar);
			}
		final COLORS:Array<FlxColor> = [0xFF000000, 0xFFFFFFFF, 0xFFFF0044, 0xFF00FFEE, 0xFF7A00FF, 0xFF101018];
		for (bar in glitchBars)
		{
			// empieza con unas pocas y se va igual, no todas de golpe
			bar.visible = glitchTime > 0 && FlxG.random.bool(80 * Math.min(1, Math.min((1 - glitchTime) / 0.15, glitchTime / 0.3)));
			bar.scale.set(FlxG.random.int(120, FlxG.width), FlxG.random.int(8, 90));
			bar.setPosition(FlxG.random.int(-100, FlxG.width - 40), FlxG.random.int(0, FlxG.height));
			bar.color = FlxG.random.getObject(COLORS);
			bar.alpha = FlxG.random.float(0.5, 1);
		}
	}

	/** Abajo a la izquierda: lo que dura cada bloque (10 s con su barra) o lo que queda (x5). */
	function updateBlockHud(elapsed:Float)
	{
		var place:Int = 0;
		for (color in ['green', 'blue', 'orange', 'purple', 'red', 'brown'])
		{
			var left:Int = color == 'red' ? redBlocks : color == 'brown' ? brownBlocks : -1; // los que van por veces, no por tiempo
			var on:Bool = left >= 0 ? left > 0 : blockOn(color);
			var row = blockRows.get(color);
			if (row == null)
			{
				if (!on) continue;
				blockRows.set(color, row = blockRow(color));
			}
			var y:Float = FlxG.height - 64 - place * 44;
			if (row.shown <= 0) row.y = y;
			row.shown = objects.SoftShow.step(row.shown, on, elapsed, 0.22);
			var seen:Bool = row.shown > 0;
			row.icon.visible = row.label.visible = seen;
			row.bar.visible = seen && left < 0;
			if (!seen) continue;
			if (on)
			{
				place++;
				row.y = FlxMath.lerp(y, row.y, Math.exp(-elapsed * 12));
				row.label.text = left >= 0 ? 'x$left' : Math.ceil(blockTimers.get(color)) + 's';
				if (left < 0) row.bar.scale.x = blockTimers.get(color) / BLOCK_TIME;
			}
			else if (left < 0) row.bar.scale.x = 0;
			var x:Float = -110 * (1 - FlxEase.quadOut(row.shown));
			row.icon.setPosition(20 + x, row.y);
			row.label.setPosition(58 + x, row.y + 2);
			row.bar.setPosition(20 + x, row.y + 36);
			row.icon.alpha = row.label.alpha = row.bar.alpha = row.shown;
		}
	}

	function blockRow(color:String)
	{
		var icon = new FlxSprite();
		icon.frames = Paths.getSparrowAtlas('cards/blocks');
		icon.animation.addByPrefix('block', color, 1, false);
		icon.animation.play('block');
		icon.scale.set(2, 2);
		icon.updateHitbox();
		icon.antialiasing = false;
		blockHud.add(icon);
		var label = new FlxText(0, 0, 120, '', 22);
		label.setFormat(Paths.font('vcr.ttf'), 22, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		label.borderSize = 2;
		blockHud.add(label);
		var bar = new FlxSprite().makeGraphic(32, 4, FlxColor.WHITE);
		bar.origin.set(0, 0);
		blockHud.add(bar);
		return {icon: icon, label: label, bar: bar, shown: 0.0, y: 0.0};
	}

	// ------------------------------------------------------------------ objetos del inventario (docs/specs/items.md)
	/** Segundos sin poder perder vida despues de que salve un 1-Up. */
	static inline final ITEM_SHIELD:Float = 2;
	var itemShield:Float = 0;
	/** Ahora mismo nada quita vida (el respiro de un 1-Up, el Starman): un contador que ha llegado a su tope se mira otra vez cuando acabe. */
	public inline function shielded():Bool
		return itemShield > 0;
	/** Se ha pulsado RESET: es rendirse, y el 1-Up no actua. */
	var gaveUp:Bool = false;

	/** Lo que cura por segundo cada Sunky's Cereal en `health` (0 a 2). Un escenario con vida propia lo cambia o lo quita. */
	public var itemHealRate:Float = Items.CEREAL_HEAL;
	/** Como queda la vida al salvar un 1-Up, si no es la mitad de la barra: sus corazones, anillos... */
	public var itemRevive:Void->Void = null;

	/** Si los objetos que curan con el tiempo estan curando: la cancion suena y BF sigue vivo. */
	public function itemsWorking():Bool
		return !startingSong && !endingSong && !paused && !isDead && !inCutscene && health > 0;

	/** Lo que suman los objetos a la precision (0 a 1), que ya se ve asi durante la cancion y cuenta para las estrellas: Pink Berry, Dark Emerald y Cirno's 9. */
	public function itemAccuracy():Float
		return Items.PINK_BERRY_ACCURACY * Items.count(Items.PINK_BERRY) + (special != null ? special.accuracy() : 0);

	/** Green Berry: los BAD y los SHIT que ya ha convertido en SICK!. */
	var berrySicks:Int = 0;

	/** Green Berry: true si este BAD o SHIT pasa a SICK! (los primeros de la cancion, de punta a punta: puntos, cura y precision). */
	function berryTurns():Bool
	{
		var all:Int = Items.GREEN_BERRY_NOTES * Items.count(Items.GREEN_BERRY);
		if (berrySicks >= all) return false;
		berrySicks++;
		if (cardHud != null)
		{
			if (berrySicks >= all) cardHud.useItem(Items.GREEN_BERRY);
			else cardHud.pingItem(Items.GREEN_BERRY);
		}
		return true;
	}

	/** Super Mushroom: la vida que aun para (0 a 2) y su barra gris. Solo donde la vida es la barra (`itemHealRate` > 0). */
	var mushroomLeft:Float = 0;
	var mushroomBar:FlxSprite;
	/** Paracetamol: los que ya han saltado. */
	var parasUsed:Int = 0;
	/** Starman: los que ya han saltado y lo que le queda al que esta en marcha. */
	var starsUsed:Int = 0;
	var starTime:Float = 0;
	/** P-Switch: si ya ha empezado (con el primer fallo) y lo que le queda. */
	var switchStarted:Bool = false;
	var switchTime:Float = 0;

	/** Los objetos de SMW que cambian la vida, antes de que cambie (set_health). Devuelve la vida que queda de verdad. */
	function itemsHealth(value:Float):Float
	{
		if (itemsPaid) return value;
		if (value >= health || itemHealRate <= 0 || gaveUp || replaying || !itemsWorking()) return value;
		if (special != null && special.protects(health, value)) return health;
		if (mushroomLeft > 0)
		{
			var taken:Float = Math.min(mushroomLeft, health - value);
			mushroomLeft -= taken;
			value += taken;
			if (mushroomLeft <= 0.00001)
			{
				mushroomLeft = 0;
				FlxG.sound.play(Paths.sound('mech/mushroom_gone'), 0.7);
				if (cardHud != null) cardHud.useItem(Items.SUPER_MUSHROOM);
			}
		}
		if (value < health && value > lifeFloor && value <= lifeFloor + Items.PARA_HEALTH && parasUsed < Items.count(Items.PARACETAMOL))
		{
			parasUsed++;
			value = Math.max(value, Items.PARA_TO);
			FlxG.sound.play(Paths.sound('touhou/extend'), 0.8);
			if (ClientPrefs.data.flashing) camOther.flash(0x80F8F8F8, 0.4);
			if (cardHud != null) cardHud.useItem(Items.PARACETAMOL);
		}
		if (value < health && value > lifeFloor && value <= lifeFloor + Items.STAR_HEALTH && starsUsed < Items.count(Items.STARMAN))
		{
			starsUsed++;
			starTime = Items.STAR_SECONDS;
			itemShield = Math.max(itemShield, Items.STAR_SECONDS);
			FlxG.sound.play(Paths.sound('s3k/super'));
			if (cardHud != null) cardHud.flickerItem(Items.STARMAN, Items.STAR_SECONDS);
		}
		return value;
	}

	/** Los objetos ya han dicho lo suyo de este golpe: el resto de la bajada no vuelve a preguntar. */
	var itemsPaid:Bool = false;

	/**
	 * Un golpe que baja la vida poco a poco (26/12/2026). Con un tween hacia una vida fija, lo que paraba un objeto en un fotograma se lo llevaba el siguiente: el
	 * Super Mushroom, el Real Like y el Paracetamol se gastaban para nada. Aqui los objetos contestan una vez, al golpe entero, y baja lo que quede. Null si no baja.
	 */
	public function smoothHealth(change:Float, time:Float, ?ease:Float->Float):FlxTween
	{
		if (change < 0)
		{
			if (itemShield > 0 && !gaveUp) return null;
			var before:Float = health;
			var to:Float = Items.active.length > 0 ? itemsHealth(before + change) : before + change;
			if (to >= before)
			{
				if (to > before) health = to;
				return null;
			}
			change = to - before;
		}
		var done:Float = 0;
		return FlxTween.num(0, 1, time, {ease: ease}, function(v:Float)
		{
			var step:Float = change * (v - done);
			done = v;
			itemsPaid = true;
			health += step;
			itemsPaid = false;
		});
	}

	/** Baja la vida hasta el tope de una cancion que no deja curar: no es un golpe, los objetos no lo paran. */
	public function capHealth(to:Float)
	{
		if (health <= to) return;
		itemsPaid = true;
		health = to;
		itemsPaid = false;
	}

	/** Se pierde ya, sin que lo pare nada: la cancion ya esta parada (Fatality). */
	public function loseNow()
	{
		gaveUp = true;
		health = 0;
	}

	/** Super Mushroom en una vida contada en unidades: si le queda para una de `amount` (0 a 2), la paga el. */
	public function mushroomTakes(amount:Float):Bool
	{
		if (mushroomLeft < amount - 0.001) return false;
		mushroomLeft -= amount;
		if (mushroomLeft < amount - 0.001)
		{
			mushroomLeft = 0;
			FlxG.sound.play(Paths.sound('mech/mushroom_gone'), 0.7);
			if (cardHud != null) cardHud.useItem(Items.SUPER_MUSHROOM);
		}
		return true;
	}

	/** Lo que multiplican los objetos lo que cura una nota (Fire Flower, Glow Stick, Leek). */
	public function noteHeal(note:Note):Float
		return flowerHeal(note) * (special != null ? special.healMultiplier(note) : 1)
			* (ratingHeal != null && note.extraData.get('judged') == true && ratingHeal.exists(note.rating) ? ratingHeal.get(note.rating) : 1);

	/** Canciones en las que cada calificacion cura distinto (Bikini Horrors: objects/CodenameFeel): por cuanto se multiplica. null: todas igual. */
	public var ratingHeal:Map<String, Float> = null;

	/** Una nota que lleva el escenario (las de ESPACIO): cuenta para los objetos como las demas. `note.rating` ya esta puesto. */
	public function stageNoteHit(note:Note)
	{
		if (Items.active.length > 0) itemsNoteHit(note);
		if (special != null) special.noteHit(note);
	}

	/** Una nota (no un trozo de larga) bien tocada: lo que hacen con ella los objetos de SMW. `note.rating` ya esta puesto. */
	function itemsNoteHit(note:Note)
	{
		var berries:Int = Items.count(Items.RED_BERRY);
		if (berries > 0 && combo % Items.RED_BERRY_COMBO == 0 && itemHealRate > 0 && health < 2)
		{
			health += Items.RED_BERRY_HEAL * berries;
			FlxG.sound.play(Paths.sound('danmaku/item'), 0.4);
			if (cardHud != null) cardHud.pingItem(Items.RED_BERRY);
		}
		if (switchTime > 0) Items.switchXP += Items.P_SWITCH_EXP * Items.count(Items.P_SWITCH);
		if (note.rating == 'sick' && songLength - Conductor.songPosition <= Items.GRAY_SECONDS * 1000) Items.lateSicks++;
		if (++Items.tweetNotes % Items.TWEET_NOTES == 0 && Items.count(Items.OLD_TWITTER) > 0) // Old Twitter: otro tuit, 20 EXP al ganar
		{
			FlxG.sound.play(Paths.sound('danmaku/item'), 0.5);
			if (cardHud != null) cardHud.pingItem(Items.OLD_TWITTER);
		}
	}

	/**
	 * Plan C (29/12/2026): los que ya han saltado, los segundos sin poder perder que quedan y, cuando acaban, la condena: el siguiente fallo que no se
	 * coma otro objeto (goma, anillo) mata. Los fallos se miran en el contador, que asi valen tambien los que apunta cada escenario por su cuenta.
	 */
	var plansUsed:Int = 0;
	var planTime:Float = 0;
	var planDoom:Bool = false;
	/** Al acabar los 30 s, medio segundo mas: un contador que ya estaba en su tope mataria en ese instante, sin fallo ninguno. */
	var planGrace:Float = 0;
	/** Los fallos que habia al empezar la condena (-1: se apuntan ahora) y los que se ha comido un objeto. */
	var planMisses:Int = -1;
	var eatenMisses:Int = 0;

	/** Sin 1-Up ni jeringa: salta un Plan C si queda alguno. */
	function planSaves():Bool
	{
		if (plansUsed >= Items.count(Items.PLAN_C)) return false;
		plansUsed++;
		planTime = Items.PLAN_SECONDS;
		planDoom = false;
		health = 1;
		if (itemRevive != null) itemRevive();
		itemShield = Math.max(itemShield, planTime);
		FlxG.sound.play(Paths.sound('touhou/extend'));
		if (ClientPrefs.data.flashing) camOther.flash(0x80E84848, 0.5);
		if (cardHud != null) cardHud.flickerItem(Items.PLAN_C, planTime);
		return true;
	}

	function updatePlan(elapsed:Float)
	{
		if (planTime > 0)
		{
			if (!itemsWorking()) return;
			var before:Int = Math.ceil(planTime);
			planTime -= elapsed;
			if (planTime > 0) // los cinco ultimos segundos hacen tic
			{
				if (Math.ceil(planTime) < before && planTime <= 5) FlxG.sound.play(Paths.sound('danmaku/timeout'), 0.5);
				return;
			}
			planDoom = true;
			planGrace = 0.5;
			planMisses = -1;
			FlxG.sound.play(Paths.sound('danmaku/timeout2'), 0.8);
			if (ClientPrefs.data.flashing) camOther.flash(0x60E02020, 0.4);
		}
		if (planGrace > 0) planGrace -= elapsed;
		if (!planDoom || endingSong || isDead) return;
		if (cardHud != null) cardHud.alarm(Items.PLAN_C);
		iconP1.color = FlxColor.interpolate(0xFFFFA0A0, 0xFFFF3030, 0.5 + 0.5 * Math.sin(Conductor.songPosition / Conductor.crochet * Math.PI));
		var now:Int = songMisses - eatenMisses;
		if (planMisses < 0 || now < planMisses || itemShield > 0) planMisses = now; // con el Starman, un fallo tampoco mata
		if (now <= planMisses || practiceMode || noDeath) return;
		planDoom = false;
		iconP1.color = FlxColor.WHITE;
		if (!planSaves()) loseNow();
	}

	/** Fire Flower: cuanto mas cura esta nota (un SICK!, el doble por cada flor). */
	inline function flowerHeal(note:Note):Float
		return !note.isSustainNote && note.rating == 'sick' ? Math.pow(Items.FLOWER_HEAL, Items.count(Items.FIRE_FLOWER)) : 1;

	/** El primer fallo de la cancion: empieza el P-Switch. */
	function itemsFirstMiss()
	{
		if (switchStarted || Items.count(Items.P_SWITCH) < 1) return;
		switchStarted = true;
		switchTime = Items.P_SWITCH_SECONDS;
		FlxG.sound.play(Paths.sound('mech/p_switch'));
		if (cardHud != null) cardHud.flickerItem(Items.P_SWITCH, Items.P_SWITCH_SECONDS);
	}

	/** La barra gris del Super Mushroom: encima del trozo de la de BF que se perderia primero. */
	function placeMushroomBar()
	{
		var width:Float = healthBar.barWidth * mushroomLeft / 2;
		var left:Float = healthBar.leftToRight ? Math.max(healthBar.barCenter - width, healthBar.x + healthBar.barOffset.x) : healthBar.barCenter;
		var right:Float = healthBar.leftToRight ? healthBar.barCenter : Math.min(healthBar.barCenter + width, healthBar.x + healthBar.barOffset.x + healthBar.barWidth);
		mushroomBar.visible = healthBar.visible && mushroomLeft > 0 && right - left >= 1;
		mushroomBar.alpha = healthBar.alpha * 0.9;
		mushroomBar.setPosition(left, healthBar.y + healthBar.barOffset.y);
		mushroomBar.scale.set(right - left, healthBar.barHeight);
	}

	function updateItems(elapsed:Float)
	{
		if (itemShield > 0) itemShield -= elapsed;
		if (mushroomBar != null) placeMushroomBar();
		if (switchTime > 0 && itemsWorking()) switchTime -= elapsed;
		// Starman: el icono de BF cambia de color mientras dura, como Mario con la estrella
		if (starTime > 0)
		{
			starTime -= elapsed;
			iconP1.color = starTime > 0 ? FlxColor.fromHSB((starTime * 720) % 360, 0.55, 1) : Curses.on('sick') ? objects.CurseEffects.SICK_COLOR : FlxColor.WHITE;
		}
		if (planTime > 0 || planDoom) updatePlan(elapsed);
		var cereals:Int = Items.count(Items.CEREAL);
		if (cereals > 0 && itemHealRate > 0 && itemsWorking() && health < 2) health = Math.min(2, health + itemHealRate * cereals * elapsed);

		// Pocket Watch: con 20 s de cancion por delante hace tic una vez por segundo, bajito, hasta el final
		if (Items.count(Items.POCKET_WATCH) > 0 && songLength > 0 && itemsWorking())
		{
			var left:Int = Math.ceil((songLength - Conductor.songPosition) / 1000);
			if (left <= Items.WATCH_SECONDS && left > 0 && left != watchTick)
			{
				if (watchTick < 0 && cardHud != null) cardHud.useItem(Items.POCKET_WATCH);
				watchTick = left;
				FlxG.sound.play(Paths.sound('danmaku/timeout'), 0.4);
			}
		}
	}

	/** Return by Death Syringe: se graba como va la partida para poder volver 15 s atras (substates/RewindSubState). */
	var tapeOn:Bool = false;
	/** Una cancion con contador propio (SongMeter, SongCounter) lo da y lo recibe aqui al rebobinar. */
	public var saveCounter:Void->Dynamic;
	public var loadCounter:Dynamic->Void;

	/** El ultimo segundo en que ha hecho tic el Pocket Watch (-1: aun no). */
	var watchTick:Int = -1;
	/** Los fallos que ya han borrado las gomas (Eraser) en esta cancion. */
	var erasedMisses:Int = 0;

	/**
	 * BF va a perder: con un 1-Up en uso se queda con media vida y unos segundos sin poder perderla. Devuelve true si ha
	 * salvado. Lo llama doDeathCheck; un escenario que empieza su propia muerte antes de poner `health` a 0 lo llama el. La carta
	 * cafe actua antes (cardSavesLife), y entonces el 1-Up se guarda.
	 */
	public function itemSavesLife():Bool
	{
		if (gaveUp || practiceMode || isDead || endingSong) return false;
		if (planTime > 0 || planGrace > 0) // en los 30 s del Plan C no se muere de ninguna manera: las canciones que cuentan golpes (Ursed) no miran itemShield
		{
			if (health <= 0) health = 1;
			if (itemRevive != null) itemRevive();
			return true;
		}
		if (!Items.spendLife()) return tapeOn && substates.RewindSubState.save(this) || planSaves(); // sin 1-Up, la jeringa de Return by Death y, lo ultimo, el Plan C
		livesSpent++;
		health = 1;
		if (itemRevive != null) itemRevive();
		itemShield = ITEM_SHIELD;
		FlxG.sound.play(Paths.sound('touhou/extend'));
		if (ClientPrefs.data.flashing) camOther.flash(0x8060E878, 0.5);
		if (cardHud != null) cardHud.useItem(Items.ONE_UP);
		return true;
	}

	/** Carta morada: como estan las flechas antes de que corra un script, para dejarlas igual despues (releaseStrums). */
	function holdStrums():Array<Array<Dynamic>>
	{
		if (!Cards.on('purple') || strumLineNotes == null) return null;
		return [for (strum in strumLineNotes.members) if (strum != null)
			[strum, strum.x, strum.y, strum.angle, strum.direction, strum.scale.x, strum.scale.y, strum.downScroll]];
	}

	function releaseStrums(held:Array<Array<Dynamic>>)
	{
		if (held == null) return;
		for (data in held)
		{
			var strum:StrumNote = data[0];
			if (!strum.exists) continue;
			strum.setPosition(data[1], data[2]);
			strum.angle = data[3];
			strum.direction = data[4];
			strum.scale.set(data[5], data[6]);
			strum.downScroll = data[7];
		}
	}

	#if debug
	/** `-win <s>`: una cancion abierta desde el mapa se gana sola en ese segundo, sin fallos (para ver la vuelta al mapa). */
	static var testWinAt:Float = -1;
	#end
	override public function update(elapsed:Float)
	{
		lockAte = false;
		// ya cerrado del todo: antes, el video se quedaba con la camara del aviso, que desaparece con el (Pool-Parti, sin imagen)
		if (noticeThen != null && notices.length < 1 && subState == null) endNotices();
		if (notices.length > 0 && subState == null)
		{
			openNotices();
			if (noticeThen != null) return; // que el escenario no empiece lo suyo en este fotograma
		}
		if (!paused) backend.TestKeys.update(this);
		if (Items.active.length > 0) updateItems(elapsed);
		else if (itemShield > 0) itemShield -= elapsed; // el respiro del tajo, sin objetos
		if (tapeOn) substates.RewindSubState.sample(this);
		if (orangeClock) updateHealthClock(elapsed);
		// el bloqueo de teclas: con la carta cafe o si un escenario lo ha pedido, lleve o no cartas (lockSprites: para esconderlo al acabar)
		if ((brownLock || keyLock > 0 || lockSprites.length > 0) && playerStrums != null && playerStrums.length > 0) updateKeyLock(elapsed);
		if (blockNotes) updateBlocks(elapsed);
		#if debug
		if (testWinAt < 0) testWinAt = Sys.args().indexOf('-win') < 0 || !Sys.args().contains('-mute') ? Math.POSITIVE_INFINITY : Std.parseFloat(Sys.args()[Sys.args().indexOf('-win') + 1]);
		if (states.OverworldState.fromOverworld && !startingSong && !endingSong && Conductor.songPosition > testWinAt * 1000)
		{
			KillNotes();
			finishSong(true);
		}
		#end
		if(!inCutscene && !paused && !freezeCamera) {
			FlxG.camera.followLerp = 0.04 * cameraSpeed * playbackRate;
			var idleAnim:Bool = (boyfriend.getAnimationName().startsWith('idle') || boyfriend.getAnimationName().startsWith('danceLeft') || boyfriend.getAnimationName().startsWith('danceRight'));
			if(!startingSong && !endingSong && idleAnim) {
				boyfriendIdleTime += elapsed;
				if(boyfriendIdleTime >= 0.15) { // Kind of a mercy thing for making the achievement easier to get as it's apparently frustrating to some playerss
					boyfriendIdled = true;
				}
			} else {
				boyfriendIdleTime = 0;
			}
		}
		else FlxG.camera.followLerp = 0;
		callOnScripts('onUpdate', [elapsed]);

		super.update(elapsed);

		setOnScripts('curDecStep', curDecStep);
		setOnScripts('curDecBeat', curDecBeat);

		// el rotulo de botplay sigue siempre al botplay de verdad (algun script de cancion lo ocultaba para siempre;
		// para esconderlo un rato, ocultar uiGroup, que lo contiene)
		if(botplayTxt != null && botplayTxt.alive && botplayTxt.visible != cpuControlled)
			botplayTxt.visible = cpuControlled;

		if(botplayTxt != null && botplayTxt.visible) {
			botplaySine += 180 * elapsed;
			botplayTxt.alpha = 1 - Math.sin((Math.PI * botplaySine) / 180);
		}

		if (controls.PAUSE && startedCountdown && canPause && !paused) // `paused`: se acaba de pedir el aviso de las mecanicas, y la pausa se lo comia
		{
			var ret:Dynamic = callOnScripts('onPause', null, true);
			if(ret != LuaUtils.Function_Stop) {
				openPauseMenu();
			}
		}

		if(!endingSong && !inCutscene && allowDebugKeys && !backend.Raymond.playing && !backend.StarGamble.story)
		{
			if (controls.justPressed('debug_1'))
				openChartEditor();
			else if (controls.justPressed('debug_2'))
				openCharacterEditor();
		}

		if (health > maxHealth) health = maxHealth;

		updateIconsScale(elapsed);
		updateIconsPosition();

		if (startedCountdown && !paused)
		{
			var tick:Float = musicClock ? musicTick(elapsed) : elapsed;
			Conductor.songPosition += tick * 1000 * playbackRate;
			if (Conductor.songPosition >= Conductor.offset)
			{
				Conductor.songPosition = FlxMath.lerp(FlxG.sound.music.time + Conductor.offset, Conductor.songPosition, Math.exp(-tick * 5));
				var timeDiff:Float = Math.abs((FlxG.sound.music.time + Conductor.offset) - Conductor.songPosition);
				if (timeDiff > 1000 * playbackRate)
					Conductor.songPosition = Conductor.songPosition + 1000 * FlxMath.signOf(timeDiff);
			}
		}

		if (startingSong)
		{
			if (startedCountdown && Conductor.songPosition >= Conductor.offset)
				startSong();
			else if(!startedCountdown)
				Conductor.songPosition = -Conductor.crochet * 5 + Conductor.offset;
		}
		else if (!paused && updateTime)
		{
			var curTime:Float = Math.max(0, Conductor.songPosition - ClientPrefs.data.noteOffset);
			songPercent = (curTime / songLength);

			var songCalc:Float = (songLength - curTime);
			if(ClientPrefs.data.timeBarType == 'Time Elapsed') songCalc = curTime;

			var secondsTotal:Int = Math.floor(songCalc / 1000);
			if(secondsTotal < 0) secondsTotal = 0;

			if(ClientPrefs.data.timeBarType != 'Song Name')
				timeTxt.text = FlxStringUtil.formatTime(secondsTotal, false);
		}

		if (camZooming)
		{
			FlxG.camera.zoom = FlxMath.lerp(defaultCamZoom, FlxG.camera.zoom, Math.exp(-elapsed * 3.125 * camZoomingDecay * playbackRate));
			camHUD.zoom = FlxMath.lerp(1, camHUD.zoom, Math.exp(-elapsed * 3.125 * camZoomingDecay * playbackRate));
		}

		FlxG.watch.addQuick("secShit", curSection);
		FlxG.watch.addQuick("beatShit", curBeat);
		FlxG.watch.addQuick("stepShit", curStep);

		// RESET = Quick Game Over Screen
		if (!ClientPrefs.data.noReset && controls.RESET && canReset && !inCutscene && startedCountdown && !endingSong)
		{
			gaveUp = true;
			health = 0;
			trace("RESET = True");
		}
		doDeathCheck();

		if (unspawnNotes[0] != null)
		{
			var time:Float = spawnTime * playbackRate;
			if(songSpeed < 1) time /= songSpeed;
			if(unspawnNotes[0].multSpeed < 1) time /= unspawnNotes[0].multSpeed;

			while (unspawnNotes.length > 0 && unspawnNotes[0].strumTime - Conductor.songPosition < time)
			{
				var dunceNote:Note = unspawnNotes[0];
				notes.insert(0, dunceNote);
				dunceNote.spawned = true;

				callOnLuas('onSpawnNote', [notes.members.indexOf(dunceNote), dunceNote.noteData, dunceNote.noteType, dunceNote.isSustainNote, dunceNote.strumTime]);
				callOnHScript('onSpawnNote', [dunceNote]);

				var index:Int = unspawnNotes.indexOf(dunceNote);
				unspawnNotes.splice(index, 1);
			}
		}

		if (generatedMusic)
		{
			if(!inCutscene)
			{
				if(!cpuControlled)
					keysCheck();
				else
					playerDance();

				if(notes.length > 0)
				{
					if(startedCountdown)
					{
						var fakeCrochet:Float = (60 / SONG.bpm) * 1000;
						var i:Int = 0;
						while(i < notes.length)
						{
							var daNote:Note = notes.members[i];
							if(daNote == null) continue;

							var strumGroup:FlxTypedGroup<StrumNote> = playerStrums;
							if(!daNote.mustPress) strumGroup = opponentStrums;

							var strum:StrumNote = strumGroup.members[daNote.noteData];
							daNote.followStrumNote(strum, fakeCrochet, songSpeed / playbackRate);

							if(daNote.mustPress)
							{
								if(cpuControlled && !daNote.blockHit && daNote.canBeHit && (daNote.isSustainNote || daNote.strumTime <= Conductor.songPosition))
								{
									#if debug
									var head:Note = daNote.isSustainNote ? daNote.parent : daNote;
									if (lockBot && head != null && head.blockColor.length < 1 && (head.extraData.exists('testMiss') || (keyLock > 0 && !daNote.isSustainNote)))
									{
										if (!head.extraData.exists('testMiss'))
										{
											head.extraData.set('testMiss', true);
											testLog.push('LOCK nota bloqueada en ${Math.round(head.strumTime / 100) / 10}s');
										}
									}
									else
									#end
									goodNoteHit(daNote);
								}
							}
							else if (daNote.wasGoodHit && !daNote.hitByOpponent && !daNote.ignoreNote)
								opponentNoteHit(daNote);

							if(daNote.isSustainNote && strum.sustainReduce) daNote.clipToStrumNote(strum);

							// Kill extremely late notes and cause misses
							if (Conductor.songPosition - daNote.strumTime > noteKillOffset)
							{
								// `testMiss`: el bot del probador la ha dejado pasar a proposito (-missevery, -letgo): cuenta como fallo
								if (daNote.mustPress && (!cpuControlled || daNote.extraData.exists('testMiss')) && !daNote.ignoreNote && !endingSong
									&& (daNote.tooLate || !daNote.wasGoodHit))
									noteMiss(daNote);

								daNote.active = daNote.visible = false;
								invalidateNote(daNote);
							}
							if(daNote.exists) i++;
						}
					}
					else
					{
						notes.forEachAlive(function(daNote:Note)
						{
							daNote.canBeHit = false;
							daNote.wasGoodHit = false;
						});
					}
				}
			}
			checkEventNote();
		}

		#if debug
		if(!endingSong && !startingSong) {
			if (FlxG.keys.justPressed.ONE) {
				KillNotes();
				FlxG.sound.music.onComplete();
			}
			if(FlxG.keys.justPressed.TWO) { //Go 10 seconds into the future :O
				setSongTime(Conductor.songPosition + 10000);
				clearNotesBefore(Conductor.songPosition);
			}
		}
		#end

		setOnScripts('botPlay', cpuControlled);
		stagesFunc(function(stage:BaseStage) stage.updatePost(elapsed));
		callOnScripts('onUpdatePost', [elapsed]);
		if (blockNotes && strumLineNotes != null) updatePurpleBlock(elapsed);
	}

	// Health icon updaters
	public dynamic function updateIconsScale(elapsed:Float)
	{
		var mult:Float = FlxMath.lerp(1, iconP1.scale.x, Math.exp(-elapsed * 9 * playbackRate));
		iconP1.scale.set(mult, mult);
		iconP1.updateHitbox();

		var mult:Float = FlxMath.lerp(1, iconP2.scale.x, Math.exp(-elapsed * 9 * playbackRate));
		iconP2.scale.set(mult, mult);
		iconP2.updateHitbox();
	}

	public dynamic function updateIconsPosition()
	{
		var iconOffset:Int = 26;
		iconP1.x = healthBar.barCenter + (150 * iconP1.scale.x - 150) / 2 - iconOffset;
		iconP2.x = healthBar.barCenter - (150 * iconP2.scale.x) / 2 - iconOffset * 2;
	}

	var iconsAnimations:Bool = true;
	function set_health(value:Float):Float // You can alter how icon animations work here
	{
		value = FlxMath.roundDecimal(value, 5); //Fix Float imprecision
		// mas de una barra entera de golpe (el laser de Chaos): un ataque mortal, que la carta cafe puede parar
		if (itemShield > 0 && value < health && !gaveUp) return health; // recien salvado por un 1-Up, o con el Starman
		if (Items.active.length > 0) value = itemsHealth(value); // Super Mushroom y Starman
		if (value <= 0 && health - value > 2 && cardSavesLife()) return health;
		if (purpleCap && value > PURPLE_CAP) value = PURPLE_CAP; // carta morada: nunca mas de media barra
		if (value < lowestHealth && generatedMusic && !startingSong && !endingSong) lowestHealth = value; // mision 'steady'
		if(!iconsAnimations || healthBar == null || !healthBar.enabled || healthBar.valueFunction == null)
		{
			health = value;
			return health;
		}

		// update health bar
		health = value;
		var newPercent:Null<Float> = FlxMath.remapToRange(FlxMath.bound(healthBar.valueFunction(), healthBar.bounds.min, healthBar.bounds.max), healthBar.bounds.min, healthBar.bounds.max, 0, 100);
		healthBar.percent = (newPercent != null ? newPercent : 0);

		iconP1.animation.curAnim.curFrame = (healthBar.percent < 20) ? 1 : 0; //If health is under 20%, change player icon to frame 1 (losing icon), otherwise, frame 0 (normal)
		iconP2.animation.curAnim.curFrame = (healthBar.percent > 80) ? 1 : 0; //If health is over 80%, change opponent icon to frame 1 (losing icon), otherwise, frame 0 (normal)
		return health;
	}

	/** Menu de pausa propio de un escenario (p. ej. World of Chaos); null = el de Psych. */
	public var pauseMenuFactory:Void->FlxSubState = null;

	/**
	 * Al empezar sale el rotulo de la cancion (objects.SongCard, estilo en data/<cancion>/songcard.json)
	 * en lugar de la cuenta atras. Los escenarios de canciones con rotulo propio lo ponen a false.
	 */
	public var songCard:Bool = true;

	function showSongCard()
	{
		var card:objects.SongCard = null;
		card = new objects.SongCard(songName, SONG.song, function()
		{
			remove(card, true);
			card.destroy();
		});
		add(card);
	}

	function openPauseMenu()
	{
		FlxG.camera.followLerp = 0;
		persistentUpdate = false;
		persistentDraw = true;
		paused = true;

		if(FlxG.sound.music != null) {
			FlxG.sound.music.pause();
			vocals.pause();
			opponentVocals.pause();
		}
		if(!cpuControlled)
		{
			for (note in playerStrums)
				if(note.animation.curAnim != null && note.animation.curAnim.name != 'static')
				{
					note.playAnim('static');
					note.resetAnim = 0;
				}
		}
		openSubState(pauseMenuFactory != null ? pauseMenuFactory() : new PauseSubState());

		#if DISCORD_ALLOWED
		if(autoUpdateRPC) DiscordClient.changePresence(detailsPausedText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
		#end
	}

	function openChartEditor()
	{
		canResync = false;
		FlxG.camera.followLerp = 0;
		persistentUpdate = false;
		chartingMode = true;
		paused = true;

		if(FlxG.sound.music != null)
			FlxG.sound.music.stop();
		if(vocals != null)
			vocals.pause();
		if(opponentVocals != null)
			opponentVocals.pause();

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("Chart Editor", null, null, true);
		DiscordClient.resetClientID();
		#end

		MusicBeatState.switchState(new ChartingState());
	}

	function openCharacterEditor()
	{
		canResync = false;
		FlxG.camera.followLerp = 0;
		persistentUpdate = false;
		paused = true;

		if(FlxG.sound.music != null)
			FlxG.sound.music.stop();
		if(vocals != null)
			vocals.pause();
		if(opponentVocals != null)
			opponentVocals.pause();

		#if DISCORD_ALLOWED DiscordClient.resetClientID(); #end
		MusicBeatState.switchState(new CharacterEditorState(SONG.player2));
	}

	public var isDead:Bool = false; //Don't mess with this on Lua!!!
	public var gameOverTimer:FlxTimer;
	/** El escenario lo pone cuando ya no se puede morir (el final obligado de Killbind). */
	public var noDeath:Bool = false;
	function doDeathCheck(?skipHealthCheck:Bool = false) {
		if (((skipHealthCheck && instakillOnMiss) || health <= 0) && (backend.TestKeys.killing || !practiceMode && !noDeath) && !isDead && gameOverTimer == null)
		{
			if (skipHealthCheck && itemShield > 0) return false;
			if (!backend.TestKeys.killing && itemSavesLife()) return false;
			if (backend.StarGamble.stage != null) return backend.StarGamble.stage.fail(); // su propia pantalla de fallo
			var ret:Dynamic = callOnScripts('onGameOver', null, true);
			if(ret != LuaUtils.Function_Stop)
			{
				FlxG.animationTimeScale = 1;
				boyfriend.stunned = true;
				deathCounter++;

				paused = true;
				canResync = false;
				canPause = false;
				#if VIDEOS_ALLOWED
				if(videoCutscene != null)
				{
					videoCutscene.destroy();
					videoCutscene = null;
				}
				#end

				persistentUpdate = false;
				persistentDraw = false;
				FlxTimer.globalManager.clear();
				FlxTween.globalManager.clear();
				FlxG.camera.setFilters([]);
				FlxG.camera.color = FlxColor.WHITE; // el tiempo parado de Sakuya sin shaders (SakuyaNotes)

				if(GameOverSubstate.deathDelay > 0)
				{
					gameOverTimer = new FlxTimer().start(GameOverSubstate.deathDelay, function(_)
					{
						vocals.stop();
						opponentVocals.stop();
						FlxG.sound.music.stop();
						openSubState(new GameOverSubstate(boyfriend));
						gameOverTimer = null;
					});
				}
				else
				{
					vocals.stop();
					opponentVocals.stop();
					FlxG.sound.music.stop();
					openSubState(new GameOverSubstate(boyfriend));
				}

				// MusicBeatState.switchState(new GameOverState(boyfriend.getScreenPosition().x, boyfriend.getScreenPosition().y));

				#if DISCORD_ALLOWED
				// Game Over doesn't get his its variable because it's only used here
				if(autoUpdateRPC) DiscordClient.changePresence("Game Over - " + detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
				#end
				isDead = true;
				countDeath();
				return true;
			}
		}
		return false;
	}

	public function checkEventNote() fireEvents(Conductor.songPosition);

	/** Los eventos hasta ese momento de la cancion. */
	function fireEvents(until:Float) {
		while(eventNotes.length > 0) {
			var leStrumTime:Float = eventNotes[0].strumTime;
			if(until < leStrumTime) {
				return;
			}

			var value1:String = '';
			if(eventNotes[0].value1 != null)
				value1 = eventNotes[0].value1;

			var value2:String = '';
			if(eventNotes[0].value2 != null)
				value2 = eventNotes[0].value2;

			#if debug var clock:Float = Sys.time(); #end
			triggerEvent(eventNotes[0].event, value1, value2, leStrumTime);
			#if debug if (backend.BetaTester.on) backend.BetaTester.took(eventNotes[0].event, Sys.time() - clock); #end
			eventNotes.shift();
		}
	}

	public function triggerEvent(eventName:String, value1:String, value2:String, strumTime:Float) {
		var flValue1:Null<Float> = Std.parseFloat(value1);
		var flValue2:Null<Float> = Std.parseFloat(value2);
		if(Math.isNaN(flValue1)) flValue1 = null;
		if(Math.isNaN(flValue2)) flValue2 = null;

		switch(eventName) {
			case 'Hey!':
				var value:Int = 2;
				switch(value1.toLowerCase().trim()) {
					case 'bf' | 'boyfriend' | '0':
						value = 0;
					case 'gf' | 'girlfriend' | '1':
						value = 1;
				}

				if(flValue2 == null || flValue2 <= 0) flValue2 = 0.6;

				if(value != 0) {
					if(dad.curCharacter.startsWith('gf')) { //Tutorial GF is actually Dad! The GF is an imposter!! ding ding ding ding ding ding ding, dindinding, end my suffering
						dad.playAnim('cheer', true);
						dad.specialAnim = true;
						dad.heyTimer = flValue2;
					} else if (gf != null) {
						gf.playAnim('cheer', true);
						gf.specialAnim = true;
						gf.heyTimer = flValue2;
					}
				}
				if(value != 1) {
					boyfriend.playAnim('hey', true);
					boyfriend.specialAnim = true;
					boyfriend.heyTimer = flValue2;
				}

			case 'Set GF Speed':
				if(flValue1 == null || flValue1 < 1) flValue1 = 1;
				gfSpeed = Math.round(flValue1);

			case 'Add Camera Zoom':
				if(ClientPrefs.data.camZooms && FlxG.camera.zoom < 1.35) {
					if(flValue1 == null) flValue1 = 0.015;
					if(flValue2 == null) flValue2 = 0.03;

					FlxG.camera.zoom += flValue1;
					camHUD.zoom += flValue2;
				}

			case 'Play Animation':
				//trace('Anim to play: ' + value1);
				var char:Character = dad;
				switch(value2.toLowerCase().trim()) {
					case 'bf' | 'boyfriend':
						char = boyfriend;
					case 'gf' | 'girlfriend':
						char = gf;
					default:
						if(flValue2 == null) flValue2 = 0;
						switch(Math.round(flValue2)) {
							case 1: char = boyfriend;
							case 2: char = gf;
						}
				}

				if (char != null)
				{
					char.playAnim(value1, true);
					char.specialAnim = true;
				}

			case 'Camera Follow Pos':
				if(camFollow != null)
				{
					isCameraOnForcedPos = false;
					if(flValue1 != null || flValue2 != null)
					{
						isCameraOnForcedPos = true;
						if(flValue1 == null) flValue1 = 0;
						if(flValue2 == null) flValue2 = 0;
						camFollow.x = flValue1;
						camFollow.y = flValue2;
					}
				}

			case 'Alt Idle Animation':
				var char:Character = dad;
				switch(value1.toLowerCase().trim()) {
					case 'gf' | 'girlfriend':
						char = gf;
					case 'boyfriend' | 'bf':
						char = boyfriend;
					default:
						var val:Int = Std.parseInt(value1);
						if(Math.isNaN(val)) val = 0;

						switch(val) {
							case 1: char = boyfriend;
							case 2: char = gf;
						}
				}

				if (char != null)
				{
					char.idleSuffix = value2;
					char.recalculateDanceIdle();
				}

			case 'Screen Shake':
				var valuesArray:Array<String> = [value1, value2];
				var targetsArray:Array<FlxCamera> = [camGame, camHUD];
				for (i in 0...targetsArray.length) {
					var split:Array<String> = valuesArray[i].split(',');
					var duration:Float = 0;
					var intensity:Float = 0;
					if(split[0] != null) duration = Std.parseFloat(split[0].trim());
					if(split[1] != null) intensity = Std.parseFloat(split[1].trim());
					if(Math.isNaN(duration)) duration = 0;
					if(Math.isNaN(intensity)) intensity = 0;

					if(duration > 0 && intensity != 0) {
						targetsArray[i].shake(intensity, duration);
					}
				}


			case 'Change Character':
				var charType:Int = 0;
				switch(value1.toLowerCase().trim()) {
					case 'gf' | 'girlfriend':
						charType = 2;
					case 'dad' | 'opponent':
						charType = 1;
					default:
						charType = Std.parseInt(value1);
						if(Math.isNaN(charType)) charType = 0;
				}

				switch(charType) {
					case 0:
						if(boyfriend.curCharacter != value2) {
							if(!boyfriendMap.exists(value2)) {
								addCharacterToList(value2, charType);
							}

							var lastAlpha:Float = boyfriend.alpha;
							boyfriend.alpha = 0.00001;
							boyfriend = boyfriendMap.get(value2);
							boyfriend.alpha = lastAlpha;
							iconP1.changeIcon(boyfriend.healthIcon);
						}
						setOnScripts('boyfriendName', boyfriend.curCharacter);

					case 1:
						if(dad.curCharacter != value2) {
							if(!dadMap.exists(value2)) {
								addCharacterToList(value2, charType);
							}

							var wasGf:Bool = dad.curCharacter.startsWith('gf-') || dad.curCharacter == 'gf';
							var lastAlpha:Float = dad.alpha;
							dad.alpha = 0.00001;
							dad = dadMap.get(value2);
							if(!dad.curCharacter.startsWith('gf-') && dad.curCharacter != 'gf') {
								if(wasGf && gf != null) {
									gf.visible = true;
								}
							} else if(gf != null) {
								gf.visible = false;
							}
							dad.alpha = lastAlpha;
							iconP2.changeIcon(dad.healthIcon);
						}
						setOnScripts('dadName', dad.curCharacter);

					case 2:
						if(gf != null)
						{
							if(gf.curCharacter != value2)
							{
								if(!gfMap.exists(value2)) {
									addCharacterToList(value2, charType);
								}

								var lastAlpha:Float = gf.alpha;
								gf.alpha = 0.00001;
								gf = gfMap.get(value2);
								gf.alpha = lastAlpha;
							}
							setOnScripts('gfName', gf.curCharacter);
						}
				}
				reloadHealthBarColors();

			case 'Change Scroll Speed':
				if (songSpeedType != "constant")
				{
					if(flValue1 == null) flValue1 = 1;
					if(flValue2 == null) flValue2 = 0;

					var newValue:Float = SONG.speed * ClientPrefs.getGameplaySetting('scrollspeed') * flValue1;
					if(flValue2 <= 0)
						songSpeed = newValue;
					else
						songSpeedTween = FlxTween.tween(this, {songSpeed: newValue}, flValue2 / playbackRate, {ease: FlxEase.linear, onComplete:
							function (twn:FlxTween)
							{
								songSpeedTween = null;
							}
						});
				}

			case 'Set Property':
				try
				{
					var trueValue:Dynamic = value2.trim();
					if (trueValue == 'true' || trueValue == 'false') trueValue = trueValue == 'true';
					else if (flValue2 != null) trueValue = flValue2;
					else trueValue = value2;

					var split:Array<String> = value1.split('.');
					if(split.length > 1) {
						LuaUtils.setVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1], trueValue);
					} else {
						LuaUtils.setVarInArray(this, value1, trueValue);
					}
				}
				catch(e:Dynamic)
				{
					var len:Int = e.message.indexOf('\n') + 1;
					if(len <= 0) len = e.message.length;
					#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
					addTextToDebug('ERROR ("Set Property" Event) - ' + e.message.substr(0, len), FlxColor.RED);
					#else
					FlxG.log.warn('ERROR ("Set Property" Event) - ' + e.message.substr(0, len));
					#end
				}

			case 'Play Sound':
				if(flValue2 == null) flValue2 = 1;
				FlxG.sound.play(Paths.sound(value1), flValue2);
		}

		stagesFunc(function(stage:BaseStage) stage.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime));
		callOnScripts('onEvent', [eventName, value1, value2, strumTime]);
	}

	public function moveCameraSection(?sec:Null<Int>):Void {
		if(sec == null) sec = curSection;
		if(sec < 0) sec = 0;

		if(SONG.notes[sec] == null) return;

		if (gf != null && SONG.notes[sec].gfSection)
		{
			moveCameraToGirlfriend();
			callOnScripts('onMoveCamera', ['gf']);
			return;
		}

		var isDad:Bool = (SONG.notes[sec].mustHitSection != true);
		moveCamera(isDad);
		if (isDad)
			callOnScripts('onMoveCamera', ['dad']);
		else
			callOnScripts('onMoveCamera', ['boyfriend']);
	}
	
	public function moveCameraToGirlfriend()
	{
		camFollow.setPosition(gf.getMidpoint().x, gf.getMidpoint().y);
		camFollow.x += gf.cameraPosition[0] + girlfriendCameraOffset[0];
		camFollow.y += gf.cameraPosition[1] + girlfriendCameraOffset[1];
		tweenCamIn();
	}

	var cameraTwn:FlxTween;
	public function moveCamera(isDad:Bool)
	{
		if(isDad)
		{
			if(dad == null) return;
			camFollow.setPosition(dad.getMidpoint().x + 150, dad.getMidpoint().y - 100);
			camFollow.x += dad.cameraPosition[0] + opponentCameraOffset[0];
			camFollow.y += dad.cameraPosition[1] + opponentCameraOffset[1];
			tweenCamIn();
		}
		else
		{
			if(boyfriend == null) return;
			camFollow.setPosition(boyfriend.getMidpoint().x - 100, boyfriend.getMidpoint().y - 100);
			camFollow.x -= boyfriend.cameraPosition[0] - boyfriendCameraOffset[0];
			camFollow.y += boyfriend.cameraPosition[1] + boyfriendCameraOffset[1];

			if (songName == 'tutorial' && cameraTwn == null && FlxG.camera.zoom != 1)
			{
				cameraTwn = FlxTween.tween(FlxG.camera, {zoom: 1}, (Conductor.stepCrochet * 4 / 1000), {ease: FlxEase.elasticInOut, onComplete:
					function (twn:FlxTween)
					{
						cameraTwn = null;
					}
				});
			}
		}
	}

	public function tweenCamIn() {
		if (songName == 'tutorial' && cameraTwn == null && FlxG.camera.zoom != 1.3) {
			cameraTwn = FlxTween.tween(FlxG.camera, {zoom: 1.3}, (Conductor.stepCrochet * 4 / 1000), {ease: FlxEase.elasticInOut, onComplete:
				function (twn:FlxTween) {
					cameraTwn = null;
				}
			});
		}
	}

	/** Lo que hace la musica al acabarse. */
	var songDone:Void->Void = null;

	public function finishSong(?ignoreNoteOffset:Bool = false):Void
	{
		if (FlxG.state != this || FlxG.sound.music == null) return; // la musica de una cancion que ya se ha dejado: su aviso puede llegar tarde y cerraba el juego
		updateTime = false;
		FlxG.sound.music.volume = 0;

		vocals.volume = 0;
		vocals.pause();
		opponentVocals.volume = 0;
		opponentVocals.pause();

		if(ClientPrefs.data.noteOffset <= 0 || ignoreNoteOffset) {
			endCallback();
		} else {
			finishTimer = new FlxTimer().start(ClientPrefs.data.noteOffset / 1000, function(tmr:FlxTimer) {
				endCallback();
			});
		}
	}


	public var transitioning = false;
	/** Si ganar cuenta: sin el practice ni el bot de Freeplay. El de las teclas de prueba si cuenta (el usuario, 27/12/2026). */
	function counts():Bool
	{
		#if debug if (Sys.args().contains('-counts')) return true; #end // el bot de las pruebas, como si jugara el (docs/guides/testing.md)
		return !ClientPrefs.getGameplaySetting('practice') && !ClientPrefs.getGameplaySetting('botplay');
	}

	/** Guarda la puntuacion y los fallos de esta vez, si son mejores que los de antes. */
	function saveBest()
	{
		#if !switch
		if (backend.TestKeys.used) return; // sus records de verdad no se pisan con los del bot
		Highscore.saveScore(Song.loadedSongName, songScore, storyDifficulty, Math.isNaN(ratingPercent) ? 0 : ratingPercent);
		if (!practiceMode && !cpuControlled) Highscore.saveMisses(Song.loadedSongName, songMisses, storyDifficulty);
		#end
	}

	public function endSong()
	{
		//Should kill you if you tried to cheat
		if(!startingSong)
		{
			notes.forEachAlive(function(daNote:Note)
			{
				if(daNote.strumTime < songLength - Conductor.safeZoneOffset)
					health -= 0.05 * healthLoss;
			});
			for (daNote in unspawnNotes)
			{
				if(daNote != null && daNote.strumTime < songLength - Conductor.safeZoneOffset)
					health -= 0.05 * healthLoss;
			}

			if(doDeathCheck()) {
				return false;
			}
		}

		timeBar.visible = false;
		timeTxt.visible = false;
		canPause = false;
		endingSong = true;
		camZooming = false;
		inCutscene = false;
		updateTime = false;

		deathCounter = 0;
		seenCutscene = false;

		#if ACHIEVEMENTS_ALLOWED
		var weekNoMiss:String = WeekData.getWeekFileName() + '_nomiss';
		checkForAchievement([weekNoMiss, 'ur_bad', 'ur_good', 'hype', 'two_keys', 'first_5k', 'first_6k', 'first_drawing', 'first_soul',
			'difficulty_' + backend.SongRewards.difficulty(Song.loadedSongName) #if BASE_GAME_FILES, 'debugger' #end]);
		#end

		var ret:Dynamic = callOnScripts('onEndSong', null, true);
		// las de Raymond: se guarda el record y los fallos, pero no dan logros (checkForAchievement), y se vuelve con ella (backend/Raymond)
		if (backend.Raymond.playing && !transitioning)
		{
			saveBest();
			playbackRate = 1;
			canResync = false;
			transitioning = true;
			Mods.loadTopMod();
			backend.Raymond.songOver(songMisses < 1);
			return true;
		}
		// la de Buggy en la historia: ni record ni logros, y se queda el ultimo fotograma para lo que venga encima (backend/StarGamble)
		if (backend.StarGamble.story && !transitioning)
		{
			canResync = false;
			transitioning = true;
			if (backend.StarGamble.stage != null) backend.StarGamble.stage.frozen = true;
			Mods.loadTopMod();
			backend.StarGamble.songOver(true);
			return true;
		}
		if(ret != LuaUtils.Function_Stop && !transitioning)
		{
			// las llaves recogidas en la cancion (la de Bad Day) se guardan al acabarla (no con el editor de charts)
			if (!chartingMode && counts()) // ni en practice ni con el bot
				for (key in states.OverworldState.songKeys) backend.OverworldData.giveKey(key);
			states.OverworldState.songKeys = [];
			if (!chartingMode && counts()) backend.CharacterFiles.songWon();

			if (!states.OverworldState.fromOverworld || states.OverworldState.playingSoul == null) saveBest(); // SOUL no es la misma cancion: sin record
			playbackRate = 1;

			if (chartingMode)
			{
				openChartEditor();
				return false;
			}

			if (isStoryMode)
			{
				campaignScore += songScore;
				campaignMisses += songMisses;

				storyPlaylist.remove(storyPlaylist[0]);

				if (storyPlaylist.length <= 0)
				{
					Mods.loadTopMod();
					FlxG.sound.playMusic(Paths.music('freakyMenu'));
					#if DISCORD_ALLOWED DiscordClient.resetClientID(); #end

					canResync = false;
					MusicBeatState.switchState(new StoryMenuState());

					// if ()
					if(counts()) {
						StoryMenuState.weekCompleted.set(WeekData.weeksList[storyWeek], true);
						Highscore.saveWeekScore(WeekData.getWeekFileName(), campaignScore, storyDifficulty);

						FlxG.save.data.weekCompleted = StoryMenuState.weekCompleted;
						FlxG.save.flush();
					}
					changedDifficulty = false;
				}
				else
				{
					var difficulty:String = Difficulty.getFilePath();

					trace('LOADING NEXT SONG');
					trace(Paths.formatToSongPath(PlayState.storyPlaylist[0]) + difficulty);

					FlxTransitionableState.skipNextTransIn = true;
					FlxTransitionableState.skipNextTransOut = true;
					prevCamFollow = camFollow;

					Song.loadFromJson(PlayState.storyPlaylist[0] + difficulty, PlayState.storyPlaylist[0]);
					FlxG.sound.music.stop();

					canResync = false;
					LoadingState.prepareToSong();
					LoadingState.loadAndSwitchState(new PlayState(), false, false);
				}
			}
			else if (backend.Shops.dueling != null)
			{
				// el duelo de una tienda (backend/Shops): su EXP, la primera vez entera, y de vuelta con su dueno
				Mods.loadTopMod();
				#if DISCORD_ALLOWED DiscordClient.resetClientID(); #end
				canResync = false;
				changedDifficulty = false;
				var fair:Bool = counts();
				#if debug if (Sys.args().contains('-duel-test')) fair = true; #end
				var xp:Int = 0;
				if (fair)
				{
					Items.endHealth = health; // Stale Popcorn: antes de preguntar cuanto se gana
					var multiplier:Float = Items.expMultiplier();
					if (Items.coinFlips.length > 0) FlxG.sound.play(Paths.sound(multiplier > 0 ? 'touhou/extend' : 'overworld/wrong')); // la moneda, como en el mapa
					xp = backend.OverworldData.awardLevelXP(songName, multiplier, Items.bonusXP(songName));
					Items.songWon();
				}
				if (fair) Curses.songWon();
				if (xp > 0) showExpGain(xp, backend.Shops.duelOver.bind(fair));
				else backend.Shops.duelOver(fair);
			}
			else if (states.OverworldState.followUp() != null)
			{
				// un nodo con dos canciones: la segunda, sin volver al mapa (el escenario puede contar algo entre medias)
				canResync = false;
				states.OverworldState.firstPartDone(states.OverworldState.followUp(), songStats(), totalPlayed, counts());
				if (betweenSongs != null) betweenSongs(states.OverworldState.playFollowUp);
				else states.OverworldState.playFollowUp();
			}
			else if (states.OverworldState.fromOverworld)
			{
				trace('WENT BACK TO THE OVERWORLD');
				Mods.loadTopMod();
				#if DISCORD_ALLOWED DiscordClient.resetClientID(); #end

				canResync = false;
				var xp:Int = 0;
				if(counts() && states.OverworldState.firstPartFair())
				{
					Items.endHealth = health; // Stale Popcorn
					var stats = states.OverworldState.wholeStats(songStats(), totalPlayed);
					xp = states.OverworldState.completeCurrentNode(stats.misses, stats.accuracy, stats.hits, stats.space, stats); // fallos y precision: salida secreta
					Curses.songWon();
				}

				changedDifficulty = false;
				// pantalla de EXP ganada y luego al mapa
				if (xp > 0)
					showExpGain(xp, backend.RaymondCastles.backToMap);
				else
					backend.RaymondCastles.backToMap(); // el mapa pone su musica
			}
			else
			{
				trace('WENT BACK TO FREEPLAY??');
				Mods.loadTopMod();
				#if DISCORD_ALLOWED DiscordClient.resetClientID(); #end

				canResync = false;
				MusicBeatState.switchState(new FreeplayState());
				FlxG.sound.playMusic(Paths.music('freakyMenu'));
				changedDifficulty = false;
			}
			transitioning = true;
		}
		return true;
	}

	/**
	 * Pantalla de EXP ganada de Friday Night Dustin' (su songs/misc_getrichquick.hx): todo se va a negro,
	 * "+ N EXP" cuenta desde 0 en 0,7 s con su sonido de subir de nivel y a los 2,6 s se sigue (onDone).
	 * Sale siempre que se supera un nivel del mapa (OverworldState.completeCurrentNode).
	 */
	function showExpGain(amount:Int, onDone:Void->Void)
	{
		for (camera in FlxG.cameras.list)
		{
			camera.alpha = 0;
			camera.visible = false;
		}
		var expCam:FlxCamera = new FlxCamera();
		expCam.bgColor = FlxColor.BLACK;
		FlxG.cameras.add(expCam, false);

		var expText:FlxText = new FlxText(0, 0, 0, '+ 0 EXP');
		expText.setFormat(Paths.font('DTM-Mono.ttf'), 48, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		expText.borderSize = 2;
		expText.textField.antiAliasType = openfl.text.AntiAliasType.ADVANCED; // letra nitida, como su textCrispy()
		expText.textField.sharpness = 400;
		expText.antialiasing = false;
		expText.alpha = 0;
		expText.cameras = [expCam];
		expText.screenCenter();
		add(expText);
		new FlxTimer().start(2.6, function(_) onDone()); // la camara negra se queda hasta cambiar de estado
		FlxTween.tween(expText, {alpha: 1}, 0.2);
		FlxTween.num(0, amount, 0.7, {ease: FlxEase.sineOut}, function(value:Float)
		{
			expText.text = '+ ' + Math.floor(value) + ' EXP';
			expText.screenCenter();
		});
		FlxG.sound.play(Paths.sound('gaster_shop/levelup'), 1);
	}

	public function KillNotes() {
		while(notes.length > 0) {
			var daNote:Note = notes.members[0];
			daNote.active = false;
			daNote.visible = false;
			invalidateNote(daNote);
		}
		unspawnNotes = [];
		eventNotes = [];
	}

	public var totalPlayed:Int = 0;
	public var totalNotesHit:Float = 0.0;

	public var showCombo:Bool = false;
	public var showComboNum:Bool = true;
	public var showRating:Bool = true;

	// Stores Ratings and Combo Sprites in a group
	public var comboGroup:FlxSpriteGroup;
	// Stores HUD Objects in a Group
	public var uiGroup:FlxSpriteGroup;
	// Stores Note Objects in a Group
	public var noteGroup:FlxTypedGroup<FlxBasic>;

	private function cachePopUpScore()
	{
		var uiFolder:String = "";
		if (stageUI != "normal")
			uiFolder = uiPrefix + "UI/";

		for (rating in ratingsData)
			Paths.image(uiFolder + rating.image + uiPostfix);
		for (i in 0...10)
			Paths.image(uiFolder + 'num' + i + uiPostfix);
	}

	/** Quita de verdad un sprite del combo: Psych solo lo destruia, y el grupo (que se recorre cada fotograma) crecia con cada nota. */
	function removeCombo(spr:FlxSprite)
	{
		if (comboGroup != null && comboGroup.members != null && comboGroup.members.contains(spr)) comboGroup.remove(spr, true);
		spr.destroy();
	}

	private function popUpScore(note:Note = null):Void
	{
		var noteDiff:Float = Math.abs(note.strumTime - Conductor.songPosition + ClientPrefs.data.ratingOffset);
		vocals.volume = 1;

		if (!ClientPrefs.data.comboStacking && comboGroup.members.length > 0)
		{
			for (spr in comboGroup)
			{
				if(spr == null) continue;

				comboGroup.remove(spr);
				spr.destroy();
			}
		}

		var placement:Float = comboPlacement();
		var rating:FlxSprite = new FlxSprite();
		var score:Int = 350;

		//tryna do MS based judgment due to popular demand
		var daRating:Rating = Conductor.judgeNote(ratingsData, noteDiff / playbackRate);
		// una nota puede fijar su calificacion (Kinemorto: las STOLEN del mod siempre son "bad")
		var forcedRating:Dynamic = note.extraData.get('overrideRating');
		#if debug if (forcedRating == null && rateBad) forcedRating = 'bad'; #end // -ratebad: todos los aciertos, BAD (pruebas)
		if (forcedRating != null) for (r in ratingsData) if (r.name == forcedRating) daRating = r;
		// Green Berry: los primeros, SICK!. Tsundere Cupcake (las Safety Goggles de antes): los BAD y los SHIT cuentan como GOOD
		if (daRating.name == 'bad' || daRating.name == 'shit')
		{
			var better:String = berryTurns() ? 'sick' : Items.count(Items.CUPCAKE) > 0 ? 'good' : daRating.name;
			for (r in ratingsData) if (r.name == better) daRating = r;
		}

		totalNotesHit += daRating.ratingMod;
		note.ratingMod = daRating.ratingMod;
		if(!note.ratingDisabled) daRating.hits++;
		note.rating = daRating.name;
		score = daRating.score;

		if(daRating.noteSplash && !note.noteSplashData.disabled)
			spawnNoteSplashOnNote(note);

		if(!cpuControlled || backend.TestKeys.used) {
			songScore += score;
			if(!note.ratingDisabled)
			{
				songHits++;
				totalPlayed++;
				RecalculateRating(false);
			}
		}

		var uiFolder:String = "";
		var antialias:Bool = ClientPrefs.data.antialiasing;
		if (stageUI != "normal")
		{
			uiFolder = uiPrefix + "UI/";
			antialias = !isPixelStage;
		}

		rating.loadGraphic(Paths.image(uiFolder + daRating.image + uiPostfix));
		rating.screenCenter();
		rating.x = placement - 40;
		rating.y -= 60;
		rating.acceleration.y = 550 * playbackRate * playbackRate;
		rating.velocity.y -= FlxG.random.int(140, 175) * playbackRate;
		rating.velocity.x -= FlxG.random.int(0, 10) * playbackRate;
		rating.visible = (!Curses.hudHidden() && showRating);
		rating.x += ClientPrefs.data.comboOffset[0];
		rating.y -= ClientPrefs.data.comboOffset[1];
		rating.antialiasing = antialias;

		var comboSpr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(uiFolder + 'combo' + uiPostfix));
		comboSpr.screenCenter();
		comboSpr.x = placement;
		comboSpr.acceleration.y = FlxG.random.int(200, 300) * playbackRate * playbackRate;
		comboSpr.velocity.y -= FlxG.random.int(140, 160) * playbackRate;
		comboSpr.visible = (!Curses.hudHidden() && showCombo);
		comboSpr.x += ClientPrefs.data.comboOffset[0];
		comboSpr.y -= ClientPrefs.data.comboOffset[1];
		comboSpr.antialiasing = antialias;
		comboSpr.y += 60;
		comboSpr.velocity.x += FlxG.random.int(1, 10) * playbackRate;
		comboGroup.add(rating);

		if (!PlayState.isPixelStage)
		{
			rating.setGraphicSize(Std.int(rating.width * 0.7));
			comboSpr.setGraphicSize(Std.int(comboSpr.width * 0.7));
		}
		else
		{
			rating.setGraphicSize(Std.int(rating.width * daPixelZoom * 0.85));
			comboSpr.setGraphicSize(Std.int(comboSpr.width * daPixelZoom * 0.85));
		}

		comboSpr.updateHitbox();
		rating.updateHitbox();

		var daLoop:Int = 0;
		var xThing:Float = 0;
		if (showCombo)
			comboGroup.add(comboSpr);

		var separatedScore:String = Std.string(combo).lpad('0', 3);
		for (i in 0...separatedScore.length)
		{
			var numScore:FlxSprite = new FlxSprite().loadGraphic(Paths.image(uiFolder + 'num' + Std.parseInt(separatedScore.charAt(i)) + uiPostfix));
			numScore.screenCenter();
			numScore.x = placement + (43 * daLoop) - 90 + ClientPrefs.data.comboOffset[2];
			numScore.y += 80 - ClientPrefs.data.comboOffset[3];

			if (!PlayState.isPixelStage) numScore.setGraphicSize(Std.int(numScore.width * 0.5));
			else numScore.setGraphicSize(Std.int(numScore.width * daPixelZoom));
			numScore.updateHitbox();

			numScore.acceleration.y = FlxG.random.int(200, 300) * playbackRate * playbackRate;
			numScore.velocity.y -= FlxG.random.int(140, 160) * playbackRate;
			numScore.velocity.x = FlxG.random.float(-5, 5) * playbackRate;
			numScore.visible = !Curses.hudHidden();
			numScore.antialiasing = antialias;

			//if (combo >= 10 || combo == 0)
			if(showComboNum)
				comboGroup.add(numScore);

			FlxTween.tween(numScore, {alpha: 0}, 0.2 / playbackRate, {
				onComplete: function(tween:FlxTween) removeCombo(numScore),
				startDelay: Conductor.crochet * 0.002 / playbackRate
			});

			daLoop++;
			if(numScore.x > xThing) xThing = numScore.x;
		}
		comboSpr.x = xThing + 50;
		FlxTween.tween(rating, {alpha: 0}, 0.2 / playbackRate, {
			startDelay: Conductor.crochet * 0.001 / playbackRate
		});

		FlxTween.tween(comboSpr, {alpha: 0}, 0.2 / playbackRate, {
			onComplete: function(tween:FlxTween)
			{
				removeCombo(comboSpr);
				removeCombo(rating);
			},
			startDelay: Conductor.crochet * 0.002 / playbackRate
		});
	}

	public var strumsBlocked:Array<Bool> = [];
	private function onKeyPress(event:KeyboardEvent):Void
	{

		var eventKey:FlxKey = event.keyCode;
		var key:Int = getKeyFromEvent(keysArray, eventKey);

		if (!controls.controllerMode)
		{
			#if debug
			//Prevents crash specifically on debug without needing to try catch shit
			@:privateAccess if (!FlxG.keys._keyListMap.exists(eventKey)) return;
			#end

			if(FlxG.keys.checkStatus(eventKey, JUST_PRESSED)) keyPressed(key);
		}
	}

	private function keyPressed(key:Int)
	{
		if(cpuControlled || paused || inCutscene || key < 0 || key >= playerStrums.length || !generatedMusic || endingSong || boyfriend.stunned) return;
		if (keyLock > 0) // carta cafe: las teclas, bloqueadas hasta machacar ESPACIO
		{
			// menos para los bloques «!» (21/12/2026: en Red Terror el bloqueo se comia el bloque morado de 84 s)
			for (n in notes.members)
				if (n != null && n.alive && n.mustPress && n.noteData == key && n.blockColor.length > 0 && n.canBeHit && !n.wasGoodHit
					&& !n.tooLate && Cards.has(n.blockColor))
				{
					goodNoteHit(n);
					break;
				}
			return;
		}

		var ret:Dynamic = callOnScripts('onKeyPressPre', [key]);
		if(ret == LuaUtils.Function_Stop) return;

		// more accurate hit time for the ratings?
		var lastTime:Float = Conductor.songPosition;
		if(Conductor.songPosition >= 0) Conductor.songPosition = FlxG.sound.music.time + Conductor.offset;
		#if debug if (backend.BetaTester.hitTime != null) Conductor.songPosition = backend.BetaTester.hitTime; #end

		// obtain notes that the player can hit
		var plrInputNotes:Array<Note> = notes.members.filter(function(n:Note):Bool {
			var canHit:Bool = n != null && !strumsBlocked[n.noteData] && n.canBeHit && n.mustPress && !n.tooLate && !n.wasGoodHit && !n.blockHit;
			return canHit && !n.isSustainNote && n.noteData == key;
		});
		plrInputNotes.sort(sortHitNotes);

		if (plrInputNotes.length != 0) { // slightly faster than doing `> 0` lol
			var funnyNote:Note = plrInputNotes[0]; // front note

			if (plrInputNotes.length > 1) {
				var doubleNote:Note = plrInputNotes[1];

				if (doubleNote.noteData == funnyNote.noteData) {
					// if the note has a 0ms distance (is on top of the current note), kill it
					if (Math.abs(doubleNote.strumTime - funnyNote.strumTime) < 1.0)
						invalidateNote(doubleNote);
					else if (doubleNote.strumTime < funnyNote.strumTime)
					{
						// replace the note if its ahead of time (or at least ensure "doubleNote" is ahead)
						funnyNote = doubleNote;
					}
				}
			}
			goodNoteHit(nearestGood(funnyNote, plrInputNotes));
		}
		else
		{
			if (!startingSong)
			{
				ghostTaps++;
				stagesFunc(function(stage:BaseStage) stage.ghostTap(key));
			}
			if (ClientPrefs.data.ghostTapping)
				callOnScripts('onGhostTap', [key]);
			else
				noteMissPress(key);
		}

		// Needed for the  "Just the Two of Us" achievement.
		//									- Shadow Mario
		if(!keysPressed.contains(key)) keysPressed.push(key);

		//more accurate hit time for the ratings? part 2 (Now that the calculations are done, go back to the time it was before for not causing a note stutter)
		Conductor.songPosition = lastTime;

		var spr:StrumNote = playerStrums.members[key];
		if(strumsBlocked[key] != true && spr != null && spr.animation.curAnim.name != 'confirm')
		{
			spr.playAnim('pressed');
			spr.resetAnim = 0;
		}
		callOnScripts('onKeyPress', [key]);
	}

	/**
	 * Una mala que ya se ha dejado pasar (o un bloque «!») no se queda con la pulsacion de la buena que viene detras por el mismo carril: gana la que este mas
	 * cerca. Psych le daba la pulsacion a la mala siempre que siguiera a tiro (25/12/2026: en Termination, 38 golpes imposibles de evitar tocando perfecto).
	 */
	public static function nearestGood(picked:Note, near:Array<Note>):Note
	{
		inline function bad(note:Note):Bool return note.lowPriority || note.hitCausesMiss;
		inline function away(note:Note):Float return Math.abs(note.strumTime - Conductor.songPosition);

		if (!bad(picked)) return picked;
		for (note in near) if (note.alive && !bad(note) && away(note) < away(picked)) return note;
		return picked;
	}

	public static function sortHitNotes(a:Note, b:Note):Int
	{
		if (a.lowPriority && !b.lowPriority)
			return 1;
		else if (!a.lowPriority && b.lowPriority)
			return -1;

		return FlxSort.byValues(FlxSort.ASCENDING, a.strumTime, b.strumTime);
	}

	private function onKeyRelease(event:KeyboardEvent):Void
	{
		var eventKey:FlxKey = event.keyCode;
		var key:Int = getKeyFromEvent(keysArray, eventKey);
		if(!controls.controllerMode && key > -1) keyReleased(key);
	}

	private function keyReleased(key:Int)
	{
		if(cpuControlled || !startedCountdown || paused || key < 0 || key >= playerStrums.length) return;

		var ret:Dynamic = callOnScripts('onKeyReleasePre', [key]);
		if(ret == LuaUtils.Function_Stop) return;

		var spr:StrumNote = playerStrums.members[key];
		if(spr != null)
		{
			spr.playAnim('static');
			spr.resetAnim = 0;
		}
		callOnScripts('onKeyRelease', [key]);
	}

	public static function getKeyFromEvent(arr:Array<String>, key:FlxKey):Int
	{
		if(key != NONE)
		{
			for (i in 0...arr.length)
			{
				var note:Array<FlxKey> = Controls.instance.keyboardBinds[arr[i]];
				for (noteKey in note)
					if(key == noteKey)
						return i;
			}
		}
		return -1;
	}

	// Hold notes
	private function keysCheck():Void
	{
		#if debug if (backend.BetaTester.on) backend.BetaTester.frame(this); #end
		// HOLDING
		var holdArray:Array<Bool> = [];
		var pressArray:Array<Bool> = [];
		var releaseArray:Array<Bool> = [];
		for (key in keysArray)
		{
			holdArray.push(controls.pressed(key) #if debug || backend.BetaTester.holding(holdArray.length) #end);
			pressArray.push(controls.justPressed(key));
			releaseArray.push(controls.justReleased(key));
		}

		// TO DO: Find a better way to handle controller inputs, this should work for now
		if(controls.controllerMode && pressArray.contains(true))
			for (i in 0...pressArray.length)
				if(pressArray[i] && strumsBlocked[i] != true)
					keyPressed(i);

		if (startedCountdown && !inCutscene && !boyfriend.stunned && generatedMusic)
		{
			if (notes.length > 0) {
				for (n in notes) { // I can't do a filter here, that's kinda awesome
					var canHit:Bool = (n != null && !strumsBlocked[n.noteData] && n.canBeHit
						&& n.mustPress && !n.tooLate && !n.wasGoodHit && !n.blockHit);

					if (guitarHeroSustains)
						canHit = canHit && n.parent != null && n.parent.wasGoodHit;

					if (canHit && n.isSustainNote) {
						var released:Bool = !holdArray[n.noteData];

						if (!released)
							goodNoteHit(n);
					}
				}
			}

			if (!holdArray.contains(true) || endingSong)
				playerDance();

			#if ACHIEVEMENTS_ALLOWED
			else checkForAchievement(['oversinging']);
			#end
		}

		// TO DO: Find a better way to handle controller inputs, this should work for now
		if((controls.controllerMode || strumsBlocked.contains(true)) && releaseArray.contains(true))
			for (i in 0...releaseArray.length)
				if(releaseArray[i] || strumsBlocked[i] == true)
					keyReleased(i);
	}

	function noteMiss(daNote:Note):Void { //You didn't hit the key and let it go offscreen, also used by Hurt Notes
		if (brownLock && !daNote.isSustainNote) lockNoteDone(daNote);
		// mision 'holds': una larga con su cabeza tocada que se suelta antes de tiempo (una vez por nota, tambien con la pluma)
		if (daNote.isSustainNote && !daNote.missed && daNote.parent != null && daNote.parent.wasGoodHit && !daNote.hitCausesMiss
			&& daNote.parent.extraData.get('dropped') != true)
		{
			daNote.parent.extraData.set('dropped', true);
			holdsLost++;
		}
		// Cape Feather: soltar antes una nota larga (con su cabeza tocada) no es fallo, y el trozo cura como si se tuviera pulsada
		if (daNote.isSustainNote && daNote.parent != null && daNote.parent.wasGoodHit && !daNote.hitCausesMiss
			&& Items.count(Items.CAPE_FEATHER) > 0)
		{
			if (!guitarHeroSustains || sustainsHeal) health += daNote.hitHealth * healthGain * blueHeal();
			return;
		}
		//Dupe note remove
		notes.forEachAlive(function(note:Note) {
			if (daNote != note && daNote.mustPress && daNote.noteData == note.noteData && daNote.isSustainNote == note.isSustainNote && Math.abs(daNote.strumTime - note.strumTime) < 1)
				invalidateNote(note);
		});

		noteMissCommon(daNote.noteData, daNote);
		if (centerMiss != null && !missSpared && daNote.extraData.get('center') == true) centerMiss();
		stagesFunc(function(stage:BaseStage) stage.noteMiss(daNote));
		var result:Dynamic = callOnLuas('noteMiss', [notes.members.indexOf(daNote), daNote.noteData, daNote.noteType, daNote.isSustainNote]);
		if(result != LuaUtils.Function_Stop && result != LuaUtils.Function_StopHScript && result != LuaUtils.Function_StopAll) callOnHScript('noteMiss', [daNote]);
	}

	function noteMissPress(direction:Int = 1):Void //You pressed a key when there was no notes to press for this key
	{
		if(ClientPrefs.data.ghostTapping) return; //fuck it

		noteMissCommon(direction);
		FlxG.sound.play(Paths.soundRandom('missnote', 1, 3), FlxG.random.float(0.1, 0.2));
		stagesFunc(function(stage:BaseStage) stage.noteMissPress(direction));
		callOnScripts('noteMissPress', [direction]);
	}

	/** Si el ultimo fallo se lo ha comido un objeto (Eraser, Old Ring): el escenario que cobre algo mas por el, que no lo cobre. */
	public var missSpared(default, null):Bool = false;

	/**
	 * Un fallo que lleva el escenario y no es de una nota normal (las de ESPACIO: SpaceNotes, VampStage), con los mismos objetos que los
	 * demas: P-Switch, Eraser, Note Block y Old Ring. `damage`: la vida que quita, ya con healthLoss.
	 */
	public function stageMiss(damage:Float, score:Int = 10)
	{
		missSpared = false;
		if (Items.active.length > 0) itemsFirstMiss();
		if (!endingSong) songMisses++;
		if (eraseMiss())
		{
			missSpared = true;
			eatenMisses++;
			if (!endingSong && erasedMisses <= Items.ERASER_MISSES) forgivenMisses++;
			return;
		}
		if (Items.count(Items.NOTE_BLOCK) < 1) combo = 0;
		if (special != null && damage > 0 && special.takeMiss())
		{
			damage = 0;
			missSpared = true;
			eatenMisses++;
			if (!endingSong) forgivenMisses++;
		}
		else if (curses != null && !endingSong) curses.missed();
		health -= damage;
		songScore -= score;
		totalPlayed++;
		RecalculateRating(true);
	}

	/** Un golpe por dejar pasar una nota que no cuenta como fallo (las naranjas de Gorefield): lo borra una goma o se lo queda un anillo. */
	public function spareMiss():Bool
		return eraseMiss() || special != null && special.takeMiss();

	/** Eraser: los primeros fallos no quitan vida, ni puntos, ni el combo, ni precision; se siguen viendo en el contador de fallos. */
	function eraseMiss():Bool
	{
		if (erasedMisses >= Items.erasable() || instakillOnMiss) return false;
		erasedMisses++;
		if (erasedMisses == 1 && cardHud != null) cardHud.useItem(Items.ERASER);
		RecalculateRating(true);
		return true;
	}

	function noteMissCommon(direction:Int, note:Note = null)
	{
		missSpared = false;
		// una flecha negra larga sin pulsar cuenta un solo fallo: el de su cabeza
		if (note != null && note.noteType == Note.BLACK_NOTE && note.isSustainNote && note.parent != null && !note.parent.wasGoodHit) return;
		var sameDrop:Bool = looseHolds && note != null && looseMiss(note);
		if (sameDrop && (note.noteType == Note.BLACK_NOTE || !heldBefore(note))) return;

		// score and data
		var subtract:Float = pressMissDamage;
		if(note != null) subtract = note.missHealth;

		// GUITAR HERO SUSTAIN CHECK LOL!!!!
		if (note != null && guitarHeroSustains && note.parent == null) {
			if(note.tail.length > 0) {
				note.alpha = 0.35;
				for(childNote in note.tail) {
					childNote.alpha = note.alpha;
					childNote.missed = true;
					childNote.canBeHit = false;
					childNote.ignoreNote = true;
					childNote.tooLate = true;
				}
				note.missed = true;
				note.canBeHit = false;

				//subtract += 0.385; // you take more damage if playing with this gameplay changer enabled.
				// i mean its fair :p -Crow
				subtract *= note.tail.length + 1;
				// i think it would be fair if damage multiplied based on how long the sustain is -[REDACTED]
			}

			if (note.missed && note.noteType != Note.BLACK_NOTE) // una flecha negra larga tambien quita vida
				return;
		}
		if (note != null && guitarHeroSustains && note.parent != null && note.isSustainNote) {
			if (note.missed)
				return;

			var parentNote:Note = note.parent;
			if (parentNote.wasGoodHit && parentNote.tail.length > 0) {
				for (child in parentNote.tail) if (child != note) {
					child.missed = true;
					child.canBeHit = false;
					child.ignoreNote = true;
					child.tooLate = true;
				}
			}
		}

		if (note != null && note.noteType == Note.BLACK_NOTE) subtract = note.missHealth; // siempre un 5%, tambien si es larga
		// carta roja (20/12/2026): las notas normales quitan el triple, contando la nota entera (larga o corta) y no cada trozo
		if (note != null && Cards.on('red') && note.noteType != Note.BLACK_NOTE)
		{
			if (note.isSustainNote && !guitarHeroSustains) subtract = 0; // los trozos ya no quitan: lo hace la cabeza
			else subtract = note.missHealth * (Cards.pays('red') ? 3 : 1);
		}
		// carta naranja: donde no se puede curar, los fallos quitan la mitad
		if ((noHealing || scarceHealing) && Cards.on('orange')) subtract *= 0.5;
		// carta amarilla: donde la vida es un contador en pantalla, un fallo no cuesta nada o cuesta el doble
		if (rollMisses && subtract > 0) subtract *= backend.CardLife.roll();
		if (sameDrop) // sigue soltada: quita vida, pero el fallo ya esta contado (y si se lo comio un objeto, ni eso)
		{
			if (note.parent.extraData.get('spared') != true) health -= subtract * healthLoss;
			missAnimation(direction, note, 0);
			vocals.volume = 0;
			return;
		}

		if(instakillOnMiss)
		{
			vocals.volume = 0;
			opponentVocals.volume = 0;
			doDeathCheck(true);
		}

		var lastCombo:Int = combo;
		if (Items.active.length > 0) itemsFirstMiss(); // P-Switch
		if(!endingSong) songMisses++;
		if (note != null && note.noteType == Note.BLACK_NOTE) backend.BlackNotes.missed++; // de una larga, solo la cabeza llega aqui
		if (eraseMiss())
		{
			missSpared = true;
			eatenMisses++;
			if (!endingSong && erasedMisses <= Items.ERASER_MISSES) forgivenMisses++; // con varias gomas, solo la primera
			if (looseHolds && note != null && note.parent != null) note.parent.extraData.set('spared', true);
			vocals.volume = 0;
			return;
		}
		if (Items.count(Items.NOTE_BLOCK) < 1) combo = 0; // Note Block: el combo sigue
		if (special != null && subtract > 0 && special.takeMiss()) // Old Ring: un anillo se come el fallo
		{
			subtract = 0;
			missSpared = true;
			eatenMisses++;
			if (!endingSong) forgivenMisses++;
		}
		else if (curses != null && !endingSong) curses.missed(); // maldicion del endeudado: cada fallo, su EXP
		if (looseHolds && note != null && note.parent != null) note.parent.extraData.set('spared', missSpared);

		health -= subtract * healthLoss;
		songScore -= 10;
		totalPlayed++;
		RecalculateRating(true);

		missAnimation(direction, note, lastCombo);
		vocals.volume = 0;
	}

	/**
	 * Un trozo de larga (o su cabeza) que se ha dejado pasar con `looseHolds`. true: no cuenta como un fallo mas, porque la larga no se ha tocado en
	 * absoluto (`heldBefore`) o porque es la misma vez que ya se solto.
	 */
	function looseMiss(note:Note):Bool
	{
		var head:Note = note.isSustainNote ? note.parent : note;
		if (head == null || head.tail.length < 1 || note.hitCausesMiss || (note == head && note.noteType == Note.BLACK_NOTE)) return false;
		var at:Int = head.tail.indexOf(note);
		var free:Bool = !heldBefore(note) || (at >= 0 && (at > 0 ? head.tail[at - 1] : head).missed);
		note.missed = true;
		if (free) note.extraData.set('free', true);
		return free;
	}

	/** Si esa nota larga se ha llegado a tocar: su cabeza o algun trozo. */
	function heldBefore(note:Note):Bool
	{
		var head:Note = note.isSustainNote ? note.parent : note;
		if (head.wasGoodHit) return true;
		for (piece in head.tail) if (piece.wasGoodHit) return true;
		return false;
	}

	function missAnimation(direction:Int, note:Note, lastCombo:Int)
	{
		// play character anims
		var char:Character = boyfriend;
		if((note != null && note.gfNote) || (SONG.notes[curSection] != null && SONG.notes[curSection].gfSection)) char = gf;

		if(char != null && (note == null || !note.noMissAnimation) && char.hasMissAnimations)
		{
			var postfix:String = '';
			if(note != null) postfix = note.animSuffix;

			var animToPlay:String = singAnimations[Std.int(Math.abs(Math.min(singAnimations.length-1, direction)))] + 'miss' + postfix;
			char.playAnim(animToPlay, true);
			if(char.holdMiss) char.holdTimer = 0;

			if(char != gf && lastCombo > 5 && gf != null && gf.hasAnimation('sad'))
			{
				gf.playAnim('sad');
				gf.specialAnim = true;
			}
		}
	}

	function opponentNoteHit(note:Note):Void
	{
		var healthBefore:Float = health;
		var result:Dynamic = callOnLuas('opponentNoteHitPre', [notes.members.indexOf(note), Math.abs(note.noteData), note.noteType, note.isSustainNote]);
		if(result != LuaUtils.Function_Stop && result != LuaUtils.Function_StopHScript && result != LuaUtils.Function_StopAll) result = callOnHScript('opponentNoteHitPre', [note]);

		if(result == LuaUtils.Function_Stop) return;

		if (songName != 'tutorial')
			camZooming = true;

		if(note.noteType == 'Hey!' && dad.hasAnimation('hey'))
		{
			dad.playAnim('hey', true);
			dad.specialAnim = true;
			dad.heyTimer = 0.6;
		}
		else if(!note.noAnimation)
		{
			var char:Character = dad;
			var animToPlay:String = singAnimations[Std.int(Math.abs(Math.min(singAnimations.length-1, note.noteData)))] + note.animSuffix;
			if(note.gfNote) char = gf;

			if(char != null)
			{
				var canPlay:Bool = true;
				if(note.isSustainNote)
				{
					var holdAnim:String = animToPlay + '-hold';
					if(char.animation.exists(holdAnim)) animToPlay = holdAnim;
					if(char.getAnimationName() == holdAnim || char.getAnimationName() == holdAnim + '-loop') canPlay = false;
				}

				if(canPlay) char.playAnim(animToPlay, true);
				char.holdTimer = 0;
			}
		}

		if(opponentVocals.length <= 0) vocals.volume = 1;
		strumPlayAnim(true, Std.int(Math.abs(note.noteData)), Conductor.stepCrochet * 1.25 / 1000 / playbackRate);
		note.hitByOpponent = true;
		

		stagesFunc(function(stage:BaseStage) stage.opponentNoteHit(note));
		var result:Dynamic = callOnLuas('opponentNoteHit', [notes.members.indexOf(note), Math.abs(note.noteData), note.noteType, note.isSustainNote]);
		if(result != LuaUtils.Function_Stop && result != LuaUtils.Function_StopHScript && result != LuaUtils.Function_StopAll) callOnHScript('opponentNoteHit', [note]);

		// carta azul: lo que haya quitado un script porque el rival canta, vuelve
		if (health < healthBefore && Cards.on('blue')) health = healthBefore;
		else if (health < healthBefore && blockOn('blue')) health = healthBefore + (healthBefore - health); // bloque azul: al reves
		else if (health < healthBefore) health = rosaryStops(healthBefore, health);

		if (!note.isSustainNote) invalidateNote(note);
	}

	public function goodNoteHit(note:Note):Void
	{
		if(note.wasGoodHit) return;
		if(cpuControlled && note.ignoreNote && note.blockColor.length < 1) return; // el bot tambien toca los bloques

		var isSus:Bool = note.isSustainNote; //GET OUT OF MY HEAD, GET OUT OF MY HEAD, GET OUT OF MY HEAD
		var leData:Int = Math.round(Math.abs(note.noteData));
		var leType:String = note.noteType;
		if (brownLock && !isSus) lockNoteDone(note);

		var result:Dynamic = callOnLuas('goodNoteHitPre', [notes.members.indexOf(note), leData, leType, isSus]);
		if(result != LuaUtils.Function_Stop && result != LuaUtils.Function_StopHScript && result != LuaUtils.Function_StopAll) result = callOnHScript('goodNoteHitPre', [note]);

		if(result == LuaUtils.Function_Stop) return;
		if (note.blockColor.length > 0)
		{
			hitBlock(note);
			return;
		}
		if (cardIgnoresBadNote(note)) return; // carta roja

		note.wasGoodHit = true;

		if (note.hitsoundVolume > 0 && !note.hitsoundDisabled)
			FlxG.sound.play(Paths.sound(note.hitsound), note.hitsoundVolume);

		if(!note.hitCausesMiss) //Common notes
		{
			if(!note.noAnimation)
			{
				var animToPlay:String = singAnimations[Std.int(Math.abs(Math.min(singAnimations.length-1, note.noteData)))] + note.animSuffix;

				var char:Character = boyfriend;
				var animCheck:String = 'hey';
				if(note.gfNote)
				{
					char = gf;
					animCheck = 'cheer';
				}

				if(char != null)
				{
					if (note.altPhrase && note.animSuffix.length < 1 && char.hasAnimation(animToPlay + '-alt')) animToPlay += '-alt';
					var canPlay:Bool = true;
					if(note.isSustainNote)
					{
						var holdAnim:String = animToPlay + '-hold';
						if(char.animation.exists(holdAnim)) animToPlay = holdAnim;
						if(char.getAnimationName() == holdAnim || char.getAnimationName() == holdAnim + '-loop') canPlay = false;
					}
	
					if(canPlay) char.playAnim(animToPlay, true);
					char.holdTimer = 0;

					if(note.noteType == 'Hey!')
					{
						if(char.hasAnimation(animCheck))
						{
							char.playAnim(animCheck, true);
							char.specialAnim = true;
							char.heyTimer = 0.6;
						}
					}
				}
			}

			if(!cpuControlled)
			{
				var spr = playerStrums.members[note.noteData];
				if(spr != null) spr.playAnim('confirm', true);
			}
			else strumPlayAnim(false, Std.int(Math.abs(note.noteData)), Conductor.stepCrochet * 1.25 / 1000 / playbackRate);
			vocals.volume = 1;

			if (!note.isSustainNote)
			{
				combo++;
				if(combo > 9999) combo = 9999;
				if (combo > bestCombo) bestCombo = combo;
				popUpScore(note);
			}
			var gainHealth:Bool = true; // prevent health gain, *if* sustains are treated as a singular note
			if (guitarHeroSustains && note.isSustainNote && !sustainsHeal) gainHealth = false;
			// una nota trampa quita vida (hitHealth < 0): lo que cura mas no puede hacer que quite mas (Trick or Trouble)
			if (gainHealth && !healsOff) health += note.hitHealth < 0 ? note.hitHealth : note.hitHealth * healthGain * blueHeal() * noteHeal(note);
			if (!note.isSustainNote && Items.active.length > 0) itemsNoteHit(note);
			if (!note.isSustainNote && special != null) special.noteHit(note);
			if (centerHit != null && note.extraData.get('center') == true) centerHit();
			if (noHealing && blockOn('orange') && !note.isSustainNote) health += 0.023; // bloque naranja: aqui si se cura
			else if (noHealing && itemHealRate > 0 && !note.isSustainNote && Items.coldHeal() > 0) // Ice Flower y Leek: una parte de lo normal
				health += 0.023 * Items.healMultiplier() * Items.coldHeal();

		}
		else //Notes that count as a miss if you hit them (Hurt notes for example)
		{
			if(!note.noMissAnimation)
			{
				switch(note.noteType)
				{
					case 'Hurt Note':
						if(boyfriend.hasAnimation('hurt'))
						{
							boyfriend.playAnim('hurt', true);
							boyfriend.specialAnim = true;
						}
				}
			}

			noteMiss(note);
			if(!note.noteSplashData.disabled && !note.isSustainNote) spawnNoteSplashOnNote(note);
		}

		stagesFunc(function(stage:BaseStage) stage.goodNoteHit(note));
		var result:Dynamic = callOnLuas('goodNoteHit', [notes.members.indexOf(note), leData, leType, isSus]);
		if(result != LuaUtils.Function_Stop && result != LuaUtils.Function_StopHScript && result != LuaUtils.Function_StopAll) callOnHScript('goodNoteHit', [note]);
		if(!note.isSustainNote) invalidateNote(note);
	}

	public function invalidateNote(note:Note):Void {
		note.kill();
		notes.remove(note, true);
		note.destroy();
	}

	public function spawnNoteSplashOnNote(note:Note) {
		if(note != null) {
			var strum:StrumNote = playerStrums.members[note.noteData];
			if(strum != null)
				spawnNoteSplash(strum.x, strum.y, note.noteData, note, strum);
		}
	}

	public function spawnNoteSplash(x:Float = 0, y:Float = 0, ?data:Int = 0, ?note:Note, ?strum:StrumNote) {
		var splash:NoteSplash = grpNoteSplashes.recycle(NoteSplash);
		splash.babyArrow = strum;
		splash.spawnSplashNote(x, y, data, note);
		grpNoteSplashes.add(splash);
	}

	/** Las maldiciones que hacen algo en la cancion; null si no hay ninguna activa. */
	public var curses:objects.CurseEffects;
	/** Lo del HUD que no cambia de lado con Curse of the Wicked: va por piezas y a un lado, y se desmontaria (RageBar). */
	public var stays:Array<FlxBasic> = [];
	/** Lo que les da la vuelta a las flechas el escenario (los pisotones de Demise), de 0 a 1. */
	public var stageTurn:Float = 0;
	/** Lo vueltas que estan de verdad: con Curse of the Wicked a la vez, una cosa deshace la otra. */
	public var arrowTurn(get, never):Float;
	function get_arrowTurn():Float
	{
		var cursed:Float = curses == null ? 0 : curses.turnShare;
		return cursed * (1 - stageTurn) + stageTurn * (1 - cursed);
	}
	var turner:objects.ArrowTurn;
	/** Y lo que se mueve igual que las flechas aunque no sea de su grupo: las notas de ESPACIO. */
	public var mirrored:Array<FlxBasic> = [];
	/** La vida de esta cancion es un contador propio (anillos, corazones, estrellas): el veneno no la toca. */
	public var ownLife:Bool = false;
	/** Lo que le hace el tajo de Curse of the Injured a ese contador: la mitad, sin dejarlo a cero (el usuario, 30/12/2026: antes no hacia nada). */
	public var cutCounter:Void->Void;
	/** Por debajo de esta vida se pierde (Termination la sube): el veneno y el tajo se quedan siempre por encima. */
	public var lifeFloor:Float = 0;
	/** Hay una fase que no es de notas (un alma en su cuadro, un dibujo): el tajo y la vuelta de las flechas esperan a que acabe. */
	public var phase:Bool = false;

	/** Un respiro: `seconds` sin poder perder vida (tras el tajo de la maldicion del herido). */
	public function rest(seconds:Float)
		itemShield = Math.max(itemShield, seconds);

	override function draw()
	{
		var share:Float = arrowTurn;
		if (share <= 0)
		{
			super.draw();
			return;
		}
		if (turner == null) turner = new objects.ArrowTurn(this);
		turner.turn(share); // las flechas, del otro lado (solo donde se dibujan)
		super.draw();
		turner.back();
	}

	override function destroy() {
		if (curses != null) curses.pay();
		if (psychlua.CustomSubstate.instance != null)
		{
			closeSubState();
			resetSubState();
		}

		#if LUA_ALLOWED
		for (lua in luaArray)
		{
			lua.call('onDestroy', []);
			lua.stop();
		}
		luaArray = null;
		FunkinLua.customFunctions.clear();
		#end

		#if HSCRIPT_ALLOWED
		for (script in hscriptArray)
			if(script != null)
			{
				if(script.exists('onDestroy')) script.call('onDestroy');
				script.destroy();
			}

		hscriptArray = null;
		#end
		stagesFunc(function(stage:BaseStage) stage.destroy());

		#if VIDEOS_ALLOWED
		if(videoCutscene != null)
		{
			videoCutscene.destroy();
			videoCutscene = null;
		}
		#end

		FlxG.stage.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyPress);
		FlxG.stage.removeEventListener(KeyboardEvent.KEY_UP, onKeyRelease);

		FlxG.camera.setFilters([]);

		if (FlxG.sound.music != null)
		{
			if (songDone != null && FlxG.sound.music.onComplete == songDone) FlxG.sound.music.onComplete = null;
			#if FLX_PITCH FlxG.sound.music.pitch = 1; #end
		}
		FlxG.animationTimeScale = 1;

		Note.globalRgbShaders = [];
		backend.NoteTypesConfig.clearNoteTypesData();
		Paths.freeOnNextMenu = true; // Freeplay, el mapa o el menu sueltan todo lo de la cancion (16/12/2026)

		NoteSplash.configs.clear();
		instance = null;
		super.destroy();
	}

	var lastStepHit:Int = -1;
	override function stepHit()
	{
		super.stepHit();

		if(curStep == lastStepHit) {
			return;
		}

		lastStepHit = curStep;
		setOnScripts('curStep', curStep);
		callOnScripts('onStepHit');
	}

	var lastBeatHit:Int = -1;

	override function beatHit()
	{
		if(lastBeatHit >= curBeat) {
			//trace('BEAT HIT: ' + curBeat + ', LAST HIT: ' + lastBeatHit);
			return;
		}

		if (generatedMusic)
			notes.sort(FlxSort.byY, ClientPrefs.data.downScroll ? FlxSort.ASCENDING : FlxSort.DESCENDING);

		iconP1.scale.set(1.2, 1.2);
		iconP2.scale.set(1.2, 1.2);

		iconP1.updateHitbox();
		iconP2.updateHitbox();

		characterBopper(curBeat);

		super.beatHit();
		lastBeatHit = curBeat;

		setOnScripts('curBeat', curBeat);
		callOnScripts('onBeatHit');
	}

	public function characterBopper(beat:Int):Void
	{
		if (gf != null && beat % Math.round(gfSpeed * gf.danceEveryNumBeats) == 0 && !gf.getAnimationName().startsWith('sing') && !gf.stunned)
			gf.dance();
		if (boyfriend != null && beat % boyfriend.danceEveryNumBeats == 0 && !boyfriend.getAnimationName().startsWith('sing') && !boyfriend.stunned)
			boyfriend.dance();
		if (dad != null && beat % dad.danceEveryNumBeats == 0 && !dad.getAnimationName().startsWith('sing') && !dad.stunned)
			dad.dance();
	}

	public function playerDance():Void
	{
		var anim:String = boyfriend.getAnimationName();
		if(boyfriend.holdTimer > Conductor.stepCrochet * (0.0011 #if FLX_PITCH / FlxG.sound.music.pitch #end) * boyfriend.singDuration && anim.startsWith('sing') && (boyfriend.holdMiss || !anim.endsWith('miss')))
			boyfriend.dance();
	}

	override function sectionHit()
	{
		if (SONG.notes[curSection] != null)
		{
			if (generatedMusic && !endingSong && !isCameraOnForcedPos)
				moveCameraSection();

			if (camZooming && FlxG.camera.zoom < 1.35 && ClientPrefs.data.camZooms)
			{
				FlxG.camera.zoom += 0.015 * camZoomingMult;
				camHUD.zoom += 0.03 * camZoomingMult;
			}

			if (SONG.notes[curSection].changeBPM)
			{
				Conductor.bpm = SONG.notes[curSection].bpm;
				setOnScripts('curBpm', Conductor.bpm);
				setOnScripts('crochet', Conductor.crochet);
				setOnScripts('stepCrochet', Conductor.stepCrochet);
			}
			setOnScripts('mustHitSection', SONG.notes[curSection].mustHitSection);
			setOnScripts('altAnim', SONG.notes[curSection].altAnim);
			setOnScripts('gfSection', SONG.notes[curSection].gfSection);
		}
		super.sectionHit();

		setOnScripts('curSection', curSection);
		callOnScripts('onSectionHit');
	}

	#if LUA_ALLOWED
	public function startLuasNamed(luaFile:String)
	{
		#if MODS_ALLOWED
		var luaToLoad:String = Paths.modFolders(luaFile);
		if(!FileSystem.exists(luaToLoad))
			luaToLoad = Paths.getSharedPath(luaFile);

		if(FileSystem.exists(luaToLoad))
		#elseif sys
		var luaToLoad:String = Paths.getSharedPath(luaFile);
		if(OpenFlAssets.exists(luaToLoad))
		#end
		{
			for (script in luaArray)
				if(script.scriptName == luaToLoad) return false;

			new FunkinLua(luaToLoad);
			return true;
		}
		return false;
	}
	#end

	#if HSCRIPT_ALLOWED
	public function startHScriptsNamed(scriptFile:String)
	{
		#if MODS_ALLOWED
		var scriptToLoad:String = Paths.modFolders(scriptFile);
		if(!FileSystem.exists(scriptToLoad))
			scriptToLoad = Paths.getSharedPath(scriptFile);
		#else
		var scriptToLoad:String = Paths.getSharedPath(scriptFile);
		#end

		if(FileSystem.exists(scriptToLoad))
		{
			if (Iris.instances.exists(scriptToLoad)) return false;

			initHScript(scriptToLoad);
			return true;
		}
		return false;
	}

	public function initHScript(file:String)
	{
		var newScript:HScript = null;
		try
		{
			newScript = new HScript(null, file);
			if (newScript.exists('onCreate')) newScript.call('onCreate');
			trace('initialized hscript interp successfully: $file');
			hscriptArray.push(newScript);
		}
		catch(e:IrisError)
		{
			var pos:HScriptInfos = cast {fileName: file, showLine: false};
			Iris.error(Printer.errorToString(e, false), pos);
			var newScript:HScript = cast (Iris.instances.get(file), HScript);
			if(newScript != null)
				newScript.destroy();
		}
	}
	#end

	public function callOnScripts(funcToCall:String, args:Array<Dynamic> = null, ignoreStops = false, exclusions:Array<String> = null, excludeValues:Array<Dynamic> = null):Dynamic {
		var returnVal:Dynamic = LuaUtils.Function_Continue;
		if(args == null) args = [];
		if(exclusions == null) exclusions = [];
		if(excludeValues == null) excludeValues = [LuaUtils.Function_Continue];

		var result:Dynamic = callOnLuas(funcToCall, args, ignoreStops, exclusions, excludeValues);
		if(result == null || excludeValues.contains(result)) result = callOnHScript(funcToCall, args, ignoreStops, exclusions, excludeValues);
		return result;
	}

	public function callOnLuas(funcToCall:String, args:Array<Dynamic> = null, ignoreStops = false, exclusions:Array<String> = null, excludeValues:Array<Dynamic> = null):Dynamic {
		var returnVal:Dynamic = LuaUtils.Function_Continue;
		#if LUA_ALLOWED
		if(args == null) args = [];
		if(exclusions == null) exclusions = [];
		if(excludeValues == null) excludeValues = [LuaUtils.Function_Continue];

		var held:Array<Array<Dynamic>> = holdStrums();
		var arr:Array<FunkinLua> = [];
		for (script in luaArray)
		{
			if(script.closed)
			{
				arr.push(script);
				continue;
			}

			if(exclusions.contains(script.scriptName))
				continue;

			var myValue:Dynamic = script.call(funcToCall, args);
			if((myValue == LuaUtils.Function_StopLua || myValue == LuaUtils.Function_StopAll) && !excludeValues.contains(myValue) && !ignoreStops)
			{
				returnVal = myValue;
				break;
			}

			if(myValue != null && !excludeValues.contains(myValue))
				returnVal = myValue;

			if(script.closed) arr.push(script);
		}

		if(arr.length > 0)
			for (script in arr)
				luaArray.remove(script);
		releaseStrums(held);
		#end
		return returnVal;
	}

	public function callOnHScript(funcToCall:String, args:Array<Dynamic> = null, ?ignoreStops:Bool = false, exclusions:Array<String> = null, excludeValues:Array<Dynamic> = null):Dynamic {
		var returnVal:Dynamic = LuaUtils.Function_Continue;

		#if HSCRIPT_ALLOWED
		if(exclusions == null) exclusions = new Array();
		if(excludeValues == null) excludeValues = new Array();
		excludeValues.push(LuaUtils.Function_Continue);

		var len:Int = hscriptArray.length;
		if (len < 1)
			return returnVal;

		var held:Array<Array<Dynamic>> = holdStrums();
		for(script in hscriptArray)
		{
			@:privateAccess
			if(script == null || !script.exists(funcToCall) || exclusions.contains(script.origin))
				continue;

			var callValue = script.call(funcToCall, args);
			if(callValue != null)
			{
				var myValue:Dynamic = callValue.returnValue;

				if((myValue == LuaUtils.Function_StopHScript || myValue == LuaUtils.Function_StopAll) && !excludeValues.contains(myValue) && !ignoreStops)
				{
					returnVal = myValue;
					break;
				}

				if(myValue != null && !excludeValues.contains(myValue))
					returnVal = myValue;
			}
		}
		releaseStrums(held);
		#end

		return returnVal;
	}

	public function setOnScripts(variable:String, arg:Dynamic, exclusions:Array<String> = null) {
		if(exclusions == null) exclusions = [];
		setOnLuas(variable, arg, exclusions);
		setOnHScript(variable, arg, exclusions);
	}

	public function setOnLuas(variable:String, arg:Dynamic, exclusions:Array<String> = null) {
		#if LUA_ALLOWED
		if(exclusions == null) exclusions = [];
		for (script in luaArray) {
			if(exclusions.contains(script.scriptName))
				continue;

			script.set(variable, arg);
		}
		#end
	}

	public function setOnHScript(variable:String, arg:Dynamic, exclusions:Array<String> = null) {
		#if HSCRIPT_ALLOWED
		if(exclusions == null) exclusions = [];
		for (script in hscriptArray) {
			if(exclusions.contains(script.origin))
				continue;

			script.set(variable, arg);
		}
		#end
	}

	function strumPlayAnim(isDad:Bool, id:Int, time:Float) {
		var spr:StrumNote = null;
		if(isDad) {
			spr = opponentStrums.members[id];
		} else {
			spr = playerStrums.members[id];
		}

		if(spr != null) {
			spr.playAnim('confirm', true);
			spr.resetAnim = time;
		}
	}

	public var ratingName:String = '?';
	public var ratingPercent:Float;
	public var ratingFC:String;
	public function RecalculateRating(badHit:Bool = false, scoreBop:Bool = true) {
		setOnScripts('score', songScore);
		setOnScripts('misses', songMisses);
		setOnScripts('hits', songHits);
		setOnScripts('combo', combo);

		var ret:Dynamic = callOnScripts('onRecalculateRating', null, true);
		if(ret != LuaUtils.Function_Stop)
		{
			ratingName = '?';
			if(totalPlayed != 0) //Prevent divide by 0
			{
				// Rating Percent
				ratingPercent = Math.min(1, Math.max(0, totalNotesHit / totalPlayed) + itemAccuracy());
				//trace((totalNotesHit / totalPlayed) + ', Total: ' + totalPlayed + ', notes hit: ' + totalNotesHit);

				// Rating Name
				ratingName = ratingStuff[ratingStuff.length-1][0]; //Uses last string
				if(ratingPercent < 1)
					for (i in 0...ratingStuff.length-1)
						if(ratingPercent < ratingStuff[i][1])
						{
							ratingName = ratingStuff[i][0];
							break;
						}
			}
			fullComboFunction();
		}
		setOnScripts('rating', ratingPercent);
		setOnScripts('ratingName', ratingName);
		setOnScripts('ratingFC', ratingFC);
		setOnScripts('totalPlayed', totalPlayed);
		setOnScripts('totalNotesHit', totalNotesHit);
		updateScore(badHit, scoreBop); // score will only update after rating is calculated, if it's a badHit, it shouldn't bounce
	}

	#if ACHIEVEMENTS_ALLOWED
	private function checkForAchievement(achievesToCheck:Array<String> = null)
	{
		if(chartingMode || backend.Raymond.playing || backend.StarGamble.story) return; // con Raymond, la primera vez, ni se cuentan ni salen (el usuario, 24/12/2026)

		var usedPractice:Bool = !counts() || backend.TestKeys.used;
		if(cpuControlled) return;

		for (name in achievesToCheck) {
			if(!Achievements.exists(name)) continue;

			var unlock:Bool = false;
			if (name != WeekData.getWeekFileName() + '_nomiss') // common achievements
			{
				switch(name)
				{
					case 'ur_bad': // 20/12/2026: del 20 % al 30 %
						unlock = (ratingPercent < 0.3 && !practiceMode && !backend.TestKeys.used);

					case 'ur_good': // 26/12/2026, el: del 95 % al 99 %
						unlock = (ratingPercent >= 0.99 && !usedPractice);

					case 'oversinging':
						unlock = (boyfriend.holdTimer >= 10 && !usedPractice);

					case 'hype':
						unlock = (!boyfriendIdled && !usedPractice);

					case 'two_keys':
						unlock = (!usedPractice && keysPressed.length <= 2);

					case 'first_5k' | 'first_6k' | 'first_drawing' | 'first_soul':
						unlock = (!usedPractice && mechanics.contains(name.substr(6)));

					case 'difficulty_7' | 'difficulty_8' | 'difficulty_9' | 'difficulty_10':
						unlock = !usedPractice;

					#if BASE_GAME_FILES
					case 'debugger':
						unlock = (songName == 'test' && !usedPractice);
					#end
				}
			}
			else // any FC achievements, name should be "weekFileName_nomiss", e.g: "week3_nomiss";
			{
				if(isStoryMode && campaignMisses + songMisses < 1 && Difficulty.getString().toUpperCase() == 'HARD'
					&& storyPlaylist.length <= 1 && !changedDifficulty && !usedPractice)
					unlock = true;
			}

			if(unlock) Achievements.unlock(name);
		}
	}
	#end

	#if (!flash && sys)
	public var runtimeShaders:Map<String, Array<String>> = new Map<String, Array<String>>();
	#end
	public function createRuntimeShader(shaderName:String):ErrorHandledRuntimeShader
	{
		#if (!flash && sys)
		if(!ClientPrefs.data.shaders) return new ErrorHandledRuntimeShader(shaderName);

		if(!runtimeShaders.exists(shaderName) && !initLuaShader(shaderName))
		{
			FlxG.log.warn('Shader $shaderName is missing!');
			return new ErrorHandledRuntimeShader(shaderName);
		}

		var arr:Array<String> = runtimeShaders.get(shaderName);
		return new ErrorHandledRuntimeShader(shaderName, arr[0], arr[1]);
		#else
		FlxG.log.warn("Platform unsupported for Runtime Shaders!");
		return null;
		#end
	}

	public function initLuaShader(name:String, ?glslVersion:Int = 120)
	{
		if(!ClientPrefs.data.shaders) return false;

		#if (!flash && sys)
		if(runtimeShaders.exists(name))
		{
			FlxG.log.warn('Shader $name was already initialized!');
			return true;
		}

		for (folder in Mods.directoriesWithFile(Paths.getSharedPath(), 'shaders/'))
		{
			var frag:String = folder + name + '.frag';
			var vert:String = folder + name + '.vert';
			var found:Bool = false;
			if(FileSystem.exists(frag))
			{
				frag = File.getContent(frag);
				found = true;
			}
			else frag = null;

			if(FileSystem.exists(vert))
			{
				vert = File.getContent(vert);
				found = true;
			}
			else vert = null;

			if(found)
			{
				runtimeShaders.set(name, [frag, vert]);
				//trace('Found shader $name!');
				return true;
			}
		}
			#if (LUA_ALLOWED || HSCRIPT_ALLOWED)
			addTextToDebug('Missing shader $name .frag AND .vert files!', FlxColor.RED);
			#else
			FlxG.log.warn('Missing shader $name .frag AND .vert files!');
			#end
		#else
		FlxG.log.warn('This platform doesn\'t support Runtime Shaders!');
		#end
		return false;
	}
}
