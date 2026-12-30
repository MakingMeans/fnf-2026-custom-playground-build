package states;

import backend.WeekData;
import backend.Highscore;
import backend.Song;

import objects.HakureiBackground;
import objects.HakureiStyle;
import objects.MusicPlayer;

import options.GameplayChangersSubstate;
import substates.ResetScoreSubState;

import flixel.addons.effects.FlxSkewedSprite;
import flixel.graphics.FlxGraphic;
import flixel.group.FlxGroup;
import flixel.input.keyboard.FlxKey;
import flixel.text.FlxText.FlxTextFormat;
import flixel.text.FlxText.FlxTextFormatMarkerPair;
import flixel.util.FlxDestroyUtil;
import flixel.util.FlxSpriteUtil;
import flixel.util.FlxStringUtil;

import openfl.events.KeyboardEvent;
import openfl.utils.Assets;


import haxe.Json;

/**
 * Freeplay (18/12/2026, peticion del usuario), al estilo del de Hakurei II: su fondo (shader `hakurei-menu` con un 55 % de
 * negro encima), su letra (Airnt) y sus colores. Dos pantallas:
 * - **Elegir mod**: carrusel de portadas oficiales (images/freeplay/covers/<grupo>.png); arriba, cuantas canciones hay
 *   desbloqueadas de cuantas. Un mod sin ninguna abierta sale como «? ? ?».
 * - **Canciones del mod**: tabla (nombre, duracion, dificultad del 1 al 10 en estrellas y record) con, a la izquierda, la
 *   portada de la cancion (images/freeplay/songs/<id>.png, o la del mod), su duracion, su record y sus mecanicas.
 *   Las canciones aun cerradas en el mapa (o por codigo) salen como «? ? ?».
 * Con F se busca una cancion abierta entre todos los mods.
 *
 * Los grupos, su orden y los datos de cada cancion (dificultad, duracion, mecanicas, mod de origen) estan en
 * data/freeplay.json; una cancion de las semanas que no este en ningun grupo va a Extras (salvo las de "hidden").
 * Sin ese archivo, un grupo por semana. Spec: docs/specs/freeplay.md.
 */
class FreeplayState extends MusicBeatState
{
	// los colores y las letras del Freeplay de Hakurei II (HakureiStyle, comunes con el menu principal y los logros)
	static inline final PINK:FlxColor = HakureiStyle.PINK;
	static inline final LIGHT:FlxColor = HakureiStyle.LIGHT;
	static inline final BAR_DARK:FlxColor = HakureiStyle.BAR_DARK;
	static inline final BAR_DARK2:FlxColor = HakureiStyle.BAR_DARK2;
	static inline final LINE:FlxColor = HakureiStyle.LINE;
	static inline final DIM:FlxColor = HakureiStyle.DIM;
	static inline final FONT:String = HakureiStyle.FONT;
	static inline final FONT_ALT:String = HakureiStyle.FONT_ALT;

	// los sonidos de los menus de Touhou 11 (tools/ports/touhou_menu_sfx.py) y la salida de Mario's Madness
	static inline final SFX_MOVE:String = 'touhou/menu_select';
	static inline final SFX_OK:String = 'touhou/menu_ok';
	static inline final SFX_BACK:String = 'touhou/menu_cancel';
	static inline final SFX_LOCKED:String = 'touhou/menu_invalid';
	static inline final SFX_START:String = 'freeplay/start';

	static inline final ROWS:Int = 10;
	static inline final ROW_TOP:Float = 98;
	static inline final ROW_STEP:Float = 55;
	static inline final COVER_BIG:Float = 330;
	static inline final COVER_SMALL:Float = 230;
	static inline final CAROUSEL_Y:Float = 290;

	/** Las canciones de la pantalla abierta (las del mod elegido o las de la busqueda): las usa MusicPlayer. */
	var songs:Array<SongMetadata> = [];
	var groups:Array<FreeplayGroup> = [];
	var totalSongs:Int = 0;
	var unlockedSongs:Int = 0;
	var codeLocked:Array<String> = [];
	var raymondLocked:Array<String> = [];
	/** Las dos canciones de los duelos de las tiendas: se abren al ganar a su dueno. */
	var duelLocked:Array<String> = [];

	private static var curSelected:Int = 0;
	static var curGroup:Int = 0;
	var curDifficulty:Int = -1;
	private static var lastDifficultyName:String = Difficulty.getDefault();
	/** Al volver de una cancion se vuelve a su lista: 'mods', 'songs' o 'search', la cancion y lo buscado. */
	static var lastScreen:String = 'mods';
	static var lastSongId:String = null;
	static var lastSearch:String = '';
	#if debug static var debugArgsDone:Bool = false; #end

	var screen:String = 'mods';
	var searchText:String = '';
	var searchFrom:String = 'mods';
	var cursorTime:Float = 0;

	// barras
	var topTitle:FlxText;
	var topNote:FlxText;
	var unlockedCount:FlxText;
	var unlockedLabel:FlxText;
	var unlockedBarBG:FlxSprite;
	var unlockedBar:FlxSprite;
	var bottomText:FlxText;

	// pantalla de mods
	var modUI:FlxGroup;
	var coverLayer:FlxTypedGroup<FlxSkewedSprite>;
	var covers:Array<FlxSkewedSprite> = [];
	var coverDist:Array<Float> = [];
	var carouselTarget:Int = 0;
	var carouselPos:Float = 0;
	var coverGlow:FlxSprite;
	var coverFrame:FlxSprite;
	var modName:FlxText;
	var modCount:FlxText;
	var modBarBG:FlxSprite;
	var modBar:FlxSprite;

	// pantalla de canciones
	var songUI:FlxGroup;
	var headers:Array<FlxText> = [];
	var rows:Array<SongRow> = [];
	var rowStart:Int = 0;
	var rowHighlight:FlxSprite;
	var rowMarker:FlxSprite;
	var emptyText:FlxText;
	var scrollBG:FlxSprite;
	var scrollThumb:FlxSprite;
	var detTitle:FlxText;
	var detFromLabel:FlxText;
	var detFrom:FlxText;
	var detCover:FlxSprite;
	var detCoverFrame:FlxSprite;
	var detLabels:Array<FlxText> = [];
	var detValues:Array<FlxText> = [];
	var chipBoxes:Array<FlxSprite> = [];
	var chipTexts:Array<FlxText> = [];
	var detNote:FlxText;

	var player:MusicPlayer;
	var holdTime:Float = 0;
	var cardIcons:Array<FlxSprite> = [];
	var cardName:FlxText;

	/** Al elegir cancion: destello, zoom y fundido a negro antes de cargarla (como Mario's Madness). */
	var starting:Bool = false;
	var blackOverlay:FlxSprite;

	override function create()
	{
		// las canciones de Freeplay nunca son del overworld: si quedaba la marca de una cancion del
		// mapa (p. ej. tras pasar por el editor de charts), no debe completar ningun nodo
		OverworldState.fromOverworld = false;
		backend.Shops.dueling = null;
		backend.Cards.fromFreeplay = false;

		// al volver de una cancion se suelta todo lo suyo (16/12/2026: antes seguia en memoria hasta la siguiente)
		if (Paths.freeOnNextMenu) Paths.clearAllMemory();

		persistentUpdate = true;
		PlayState.isStoryMode = false;
		WeekData.reloadWeekFiles(false);

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("In the Menus", null);
		#end

		if (WeekData.weeksList.length < 1)
		{
			FlxTransitionableState.skipNextTransIn = true;
			persistentUpdate = false;
			MusicBeatState.switchState(new states.ErrorState("NO WEEKS ADDED FOR FREEPLAY\n\nPress ACCEPT to go to the Week Editor Menu.\nPress BACK to return to Main Menu.",
				function() MusicBeatState.switchState(new states.editors.WeekEditorState()),
				function() MusicBeatState.switchState(new states.MainMenuState())));
			return;
		}

		loadSongs();

		makeBackground();
		makeModScreen();
		makeSongScreen();
		makeBars();

		player = new MusicPlayer(this);
		add(player);

		blackOverlay = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		blackOverlay.scrollFactor.set();
		blackOverlay.alpha = 0;
		add(blackOverlay);

		if (curGroup >= groups.length) curGroup = 0;
		carouselTarget = curGroup;
		carouselPos = curGroup;
		curDifficulty = Math.round(Math.max(0, Difficulty.defaultList.indexOf(lastDifficultyName)));

		var startScreen:String = lastScreen;
		var startSong:String = lastSongId;
		var startSearch:String = lastSearch;
		#if debug
		// -freeplay (Main): apunta la lista en freeplay_songs.txt; -fp-group <grupo>, -fp-song <cancion> y -fp-search <texto>
		// abren esa pantalla directamente (para las capturas)
		if (!debugArgsDone && Sys.args().contains('-freeplay'))
		{
			debugArgsDone = true;
			var lines:Array<String> = [];
			for (group in groups)
				for (song in group.songs)
					lines.push('${group.id} | ${song.songName} | ${song.id} | ${song.locked ? 'locked' : 'open'} | dif ${song.difficulty} | ${song.length} s | ${song.modName}');
			sys.io.File.saveContent('freeplay_songs.txt', lines.join('\n'));
			var args:Array<String> = Sys.args();
			var at:Int = args.indexOf('-fp-group');
			if (at > -1 && at + 1 < args.length)
				for (i => group in groups)
					if (group.id == args[at + 1]) { curGroup = carouselTarget = i; carouselPos = i; startScreen = 'songs'; }
			at = args.indexOf('-fp-song');
			if (at > -1 && at + 1 < args.length) startSong = args[at + 1];
			at = args.indexOf('-fp-search');
			if (at > -1 && at + 1 < args.length) { startScreen = 'search'; startSearch = args[at + 1].replace('_', ' '); }
			// -fp-listen: con -fp-group, pone a sonar la cancion elegida (para capturar el panel del MusicPlayer)
			if (args.contains('-fp-listen')) new FlxTimer().start(1.5, _ -> if (screen == 'songs') listen());
			// -fp-cards: con -fp-group, abre las cartas; -fp-card <color>, con esa puesta (la partida de las pruebas es una copia)
			if (args.contains('-fp-cards')) new FlxTimer().start(1.5, _ -> if (screen == 'songs') { persistentUpdate = false; openSubState(new substates.FreeplayCardsSubState()); });
			// varias, con comas (`-fp-card red,green`); -fp-card-free <color,...>, esas con NO NERF
			for (arg in ['-fp-card', '-fp-card-free'])
			{
				at = args.indexOf(arg);
				if (at < 0 || at + 1 >= args.length) continue;
				for (id in args[at + 1].split(','))
				{
					backend.Cards.give(id);
					if (!backend.Cards.freeplayCards().contains(id)) backend.Cards.toggleFreeplay(id);
					if (arg == '-fp-card-free' && !backend.Cards.freeplayFree(id)) backend.Cards.toggleFreeplayFree(id);
				}
			}
		}
		#end

		FlxG.stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyDown);

		if (startScreen == 'search')
			openSearch(startSearch, 'mods');
		else if (startScreen == 'songs' && groups.length > 0 && groups[curGroup].unlocked > 0)
			openGroup(curGroup, startSong);
		else
			showMods();
		placeCovers(0, true);
		super.create();
	}

	// ---------------------------------------------------------------- datos

	function loadSongs()
	{
		// las canciones de los niveles del overworld solo se abren cuando su nivel ya esta abierto en el mapa
		var locked:Map<String, Bool> = backend.OverworldData.lockedSongs();
		codeLocked = CodesState.lockedCodeSongs(); // canciones de codigos aun sin desbloquear
		for (song in codeLocked) locked.set(song, true);
		raymondLocked = backend.Raymond.lockedSongs().concat(backend.StarGamble.lockedSongs()); // las dos de su apuesta, hasta jugarlas con ella, y la de Buggy
		for (song in raymondLocked) locked.set(song, true);
		duelLocked = backend.Shops.lockedSongs();
		for (song in duelLocked) locked.set(song, true);

		var byId:Map<String, SongMetadata> = new Map<String, SongMetadata>();
		var order:Array<SongMetadata> = [];
		var weekGroups:Array<FreeplayGroup> = [];
		for (i in 0...WeekData.weeksList.length)
		{
			if (weekIsLocked(WeekData.weeksList[i])) continue;
			var leWeek:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			WeekData.setDirectoryFromWeek(leWeek);
			var weekGroup:FreeplayGroup = new FreeplayGroup(WeekData.weeksList[i], leWeek.storyName != null && leWeek.storyName.length > 0 ? leWeek.storyName : WeekData.weeksList[i]);
			for (song in leWeek.songs)
			{
				var id:String = Paths.formatToSongPath(song[0]);
				if (byId.exists(id)) continue; // la misma cancion en dos semanas: vale la primera
				var colors:Array<Int> = song[2];
				if (colors == null || colors.length < 3) colors = [146, 113, 253];
				var meta:SongMetadata = new SongMetadata(song[0], i, song[1], FlxColor.fromRGB(colors[0], colors[1], colors[2]));
				meta.id = id;
				meta.locked = locked.exists(id);
				meta.modName = weekGroup.name;
				byId.set(id, meta);
				order.push(meta);
				weekGroup.songs.push(meta);
			}
			if (weekGroup.songs.length > 0) weekGroups.push(weekGroup);
		}
		WeekData.setDirectoryFromWeek();
		Mods.loadTopMod();

		var data:Dynamic = null;
		try { data = Json.parse(Paths.getTextFromFile('data/freeplay.json')); }
		catch (e:Dynamic) { trace('freeplay.json: $e'); }

		if (data != null && data.groups != null)
		{
			var used:Map<String, Bool> = new Map<String, Bool>();
			var hidden:Array<String> = data.hidden != null ? data.hidden : [];
			var extras:FreeplayGroup = null;
			var list:Array<Dynamic> = data.groups;
			for (entry in list)
			{
				var group:FreeplayGroup = new FreeplayGroup(Std.string(entry.id), Std.string(entry.name));
				var ids:Array<String> = entry.songs != null ? entry.songs : [];
				for (id in ids)
				{
					var key:String = Paths.formatToSongPath(id);
					if (!byId.exists(key) || used.exists(key)) continue;
					used.set(key, true);
					group.songs.push(byId.get(key));
				}
				if (group.id == 'extras') extras = group;
				if (group.songs.length > 0 || group.id == 'extras') groups.push(group);
			}
			// lo que no este en ningun grupo (una cancion nueva que aun no se ha colocado) va a Extras
			for (meta in order)
			{
				if (used.exists(meta.id) || hidden.contains(meta.id)) continue;
				if (extras == null)
				{
					extras = new FreeplayGroup('extras', 'Extras');
					groups.push(extras);
				}
				extras.songs.push(meta);
			}
			if (extras != null && extras.songs.length < 1) groups.remove(extras);

			var info:Dynamic = data.songs;
			for (meta in order)
			{
				var entry:Dynamic = info != null ? Reflect.field(info, meta.id) : null;
				if (entry == null) continue;
				if (entry.difficulty != null) meta.difficulty = Std.int(entry.difficulty);
				if (entry.length != null) meta.length = Std.int(entry.length);
				if (entry.mechanics != null) meta.mechanics = entry.mechanics;
				if (entry.mod != null) meta.modName = Std.string(entry.mod);
			}
		}
		else groups = weekGroups;

		#if debug
		// -fp-lockdemo: para ver lo cerrado sin tocar la partida (los grupos impares, enteros; en los demas, una de cada tres)
		if (Sys.args().contains('-fp-lockdemo'))
			for (g => group in groups)
				for (i => song in group.songs)
					if (g % 2 == 1 || i % 3 == 2) song.locked = true;
		#end

		for (group in groups)
		{
			for (song in group.songs)
			{
				totalSongs++;
				if (!song.locked)
				{
					group.unlocked++;
					unlockedSongs++;
				}
			}
		}
	}

	function weekIsLocked(name:String):Bool
	{
		var leWeek:WeekData = WeekData.weeksLoaded.get(name);
		return (!leWeek.startUnlocked && leWeek.weekBefore.length > 0 && (!StoryMenuState.weekCompleted.exists(leWeek.weekBefore) || !StoryMenuState.weekCompleted.get(leWeek.weekBefore)));
	}

	// ---------------------------------------------------------------- construccion

	function makeBackground()
		add(new HakureiBackground(0.55));

	function makeBars()
	{
		var top:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, 50, BAR_DARK);
		top.alpha = 0.95;
		add(top);
		add(new FlxSprite(0, 48).makeGraphic(FlxG.width, 2, PINK));

		topNote = makeText(25, 9, 0, '♪', 26, PINK);
		topNote.font = Paths.font(FONT_ALT);
		add(topNote);
		topTitle = makeText(63, 9, 0, 'FREEPLAY', 26, PINK);
		add(topTitle);

		unlockedBarBG = new FlxSprite(FlxG.width - 165, 22).makeGraphic(140, 6, LINE);
		unlockedBarBG.alpha = 0.55;
		add(unlockedBarBG);
		unlockedBar = new FlxSprite(unlockedBarBG.x, 22).makeGraphic(140, 6, PINK);
		unlockedBar.origin.set(0, 0);
		unlockedBar.scale.x = totalSongs > 0 ? unlockedSongs / totalSongs : 0;
		add(unlockedBar);
		unlockedCount = makeText(0, 10, 0, '', 24, FlxColor.WHITE);
		unlockedCount.applyMarkup('$unlockedSongs #/ $totalSongs#', [new FlxTextFormatMarkerPair(new FlxTextFormat(PINK), '#')]);
		unlockedCount.x = unlockedBarBG.x - 15 - unlockedCount.width;
		add(unlockedCount);
		unlockedLabel = makeText(0, 15, 0, 'songs unlocked', 18, LIGHT);
		unlockedLabel.x = unlockedCount.x - 12 - unlockedLabel.width;
		add(unlockedLabel);

		for (i in 0...backend.Cards.ALL.length)
		{
			var icon:FlxSprite = objects.UndertaleUI.card(0, 7, 'back', 0.65);
			icon.antialiasing = ClientPrefs.data.antialiasing;
			icon.visible = false;
			cardIcons.push(icon);
			add(icon);
		}
		cardName = makeText(0, 14, 0, '', 18, FlxColor.WHITE);
		add(cardName);
		showCard();

		var bottom:FlxSprite = new FlxSprite(0, FlxG.height - 34).makeGraphic(FlxG.width, 34, BAR_DARK);
		bottom.alpha = 0.95;
		add(bottom);
		add(new FlxSprite(0, FlxG.height - 34).makeGraphic(FlxG.width, 1, LINE));
		bottomText = makeText(0, FlxG.height - 27, FlxG.width, '', 15, LIGHT);
		bottomText.alignment = CENTER;
		add(bottomText);
	}

	/** Las cartas que se llevan en Freeplay (tecla C), arriba en medio: para no jugar con ellas puestas sin saberlo. Con una sola, tambien su nombre. */
	function showCard()
	{
		var ids:Array<String> = backend.Cards.freeplayCards();
		cardName.visible = ids.length == 1;
		// pegadas a las canciones abiertas; con un titulo largo, solo el dibujo
		var end:Float = unlockedLabel.x - 26;
		if (cardName.visible)
		{
			setText(cardName, backend.Cards.info(ids[0]).name + '  ' + backend.GameLines.at('freeplay_cards', backend.Cards.freeplayFree(ids[0]) ? 2 : 1));
			cardName.color = backend.Cards.info(ids[0]).color;
			cardName.x = end - cardName.width;
			if (cardName.x - 10 - cardIcons[0].width < topTitle.x + topTitle.width + 16) cardName.visible = false;
			else end = cardName.x - 10;
		}
		var step:Float = cardIcons[0].width + 6;
		// muchas y un titulo largo: se montan unas sobre otras
		if (ids.length > 1) step = Math.min(step, Math.max(8, (end - cardIcons[0].width - topTitle.x - topTitle.width - 16) / (ids.length - 1)));
		for (i => icon in cardIcons)
		{
			icon.visible = i < ids.length;
			if (!icon.visible) continue;
			objects.UndertaleUI.setCard(icon, ids[i]);
			icon.x = end - icon.width - (ids.length - 1 - i) * step;
		}
	}

	function makeModScreen()
	{
		modUI = new FlxGroup();
		add(modUI);

		coverGlow = new FlxSprite().makeGraphic(Std.int(COVER_BIG) + 60, Std.int(COVER_BIG) + 60, FlxColor.TRANSPARENT, true);
		for (i in 0...15) // brillo rosa alrededor de la portada elegida
			FlxSpriteUtil.drawRect(coverGlow, i * 2, i * 2, coverGlow.width - i * 4, coverGlow.height - i * 4, FlxColor.TRANSPARENT,
				{thickness: 2, color: FlxColor.fromRGBFloat(1, 0.13, 0.7, 0.012 + i * i * 0.0011)});
		coverGlow.setPosition(FlxG.width / 2 - coverGlow.width / 2, CAROUSEL_Y - coverGlow.height / 2);
		modUI.add(coverGlow);

		coverLayer = new FlxTypedGroup<FlxSkewedSprite>();
		modUI.add(coverLayer);
		for (i => group in groups)
		{
			var cover:FlxSkewedSprite = new FlxSkewedSprite();
			cover.ID = i;
			if (group.unlocked < 1) cover.loadGraphic(lockedCover());
			else
			{
				var graphic:FlxGraphic = groupCover(group);
				if (graphic != null) cover.loadGraphic(graphic);
				else nameCover(cover, group.name);
			}
			cover.antialiasing = ClientPrefs.data.antialiasing;
			covers.push(cover);
			coverDist.push(0);
			coverLayer.add(cover);
		}

		coverFrame = new FlxSprite().makeGraphic(Std.int(COVER_BIG) + 4, Std.int(COVER_BIG) + 4, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRect(coverFrame, 1, 1, coverFrame.width - 2, coverFrame.height - 2, FlxColor.TRANSPARENT, {thickness: 2, color: PINK});
		coverFrame.setPosition(FlxG.width / 2 - coverFrame.width / 2, CAROUSEL_Y - coverFrame.height / 2);
		modUI.add(coverFrame);

		modName = makeText(0, 486, FlxG.width, '', 34, PINK);
		modName.alignment = CENTER;
		modUI.add(modName);
		modCount = makeText(0, 535, 0, '', 18, LIGHT);
		modUI.add(modCount);
		modBarBG = new FlxSprite(0, 543).makeGraphic(140, 6, LINE);
		modBarBG.alpha = 0.55;
		modUI.add(modBarBG);
		modBar = new FlxSprite(0, 543).makeGraphic(140, 6, PINK);
		modBar.origin.set(0, 0);
		modUI.add(modBar);
	}

	function makeSongScreen()
	{
		songUI = new FlxGroup();
		add(songUI);

		var sub:FlxSprite = new FlxSprite(0, 50).makeGraphic(FlxG.width, 42, BAR_DARK2);
		sub.alpha = 0.95;
		songUI.add(sub);
		songUI.add(new FlxSprite(0, 91).makeGraphic(FlxG.width, 1, LINE));
		var sep:FlxSprite = new FlxSprite(270, 50).makeGraphic(1, FlxG.height - 84, LINE);
		sep.alpha = 0.6;
		songUI.add(sep);
		for (header in ([['track details', 35], ['track', 310], ['length', 680], ['difficulty', 830], ['best', 1110]] : Array<Array<Dynamic>>))
		{
			var text:FlxText = makeText(header[1], 61, 0, header[0], 18, LIGHT);
			headers.push(text);
			songUI.add(text);
		}

		rowHighlight = new FlxSprite(271, 0).makeGraphic(FlxG.width - 271, 45, PINK);
		rowHighlight.alpha = 0.15;
		songUI.add(rowHighlight);
		rowMarker = new FlxSprite().makeGraphic(9, 9, PINK);
		rowMarker.angle = 45;
		songUI.add(rowMarker);

		var star:FlxGraphic = Paths.image('hakurei-ii/ui/star_red');
		for (i in 0...ROWS)
		{
			var y:Float = ROW_TOP + i * ROW_STEP + 10;
			var row:SongRow = new SongRow();
			row.name = makeText(310, y, 0, '', 20, FlxColor.WHITE);
			row.length = HakureiStyle.plain(680, y + 1, 0, '', 18, LIGHT); // los numeros, en Eurostile: los de Airnt se leen peor
			row.best = HakureiStyle.plain(1110, y + 1, 0, '', 18, LIGHT);
			songUI.add(row.name);
			songUI.add(row.length);
			songUI.add(row.best);
			for (s in 0...10)
			{
				var spr:FlxSprite = new FlxSprite(830 + s * 19, y + 3);
				if (star != null) spr.loadGraphic(star);
				else spr.makeGraphic(16, 16, 0xFFE0113A);
				spr.setGraphicSize(17, 17);
				spr.updateHitbox();
				spr.antialiasing = ClientPrefs.data.antialiasing;
				row.stars.push(spr);
				songUI.add(spr);
			}
			rows.push(row);
		}
		emptyText = makeText(271, 300, FlxG.width - 271, '', 22, DIM);
		emptyText.alignment = CENTER;
		songUI.add(emptyText);

		scrollBG = new FlxSprite(FlxG.width - 6, ROW_TOP).makeGraphic(3, Std.int(ROWS * ROW_STEP), LINE);
		scrollBG.alpha = 0.5;
		songUI.add(scrollBG);
		scrollThumb = new FlxSprite(FlxG.width - 6, ROW_TOP).makeGraphic(3, 10, PINK);
		scrollThumb.origin.set(0, 0);
		songUI.add(scrollThumb);

		// el panel de la izquierda
		detTitle = makeText(20, 106, 230, '', 24, PINK);
		detTitle.alignment = CENTER;
		songUI.add(detTitle);
		detFromLabel = makeText(20, 0, 230, 'from', 16, LIGHT);
		detFromLabel.alignment = CENTER;
		songUI.add(detFromLabel);
		detFrom = makeText(20, 0, 230, '', 20, FlxColor.WHITE);
		detFrom.alignment = CENTER;
		songUI.add(detFrom);
		detCover = new FlxSprite(45, 0);
		detCover.antialiasing = ClientPrefs.data.antialiasing;
		songUI.add(detCover);
		detCoverFrame = new FlxSprite().makeGraphic(182, 182, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRect(detCoverFrame, 0.5, 0.5, 181, 181, FlxColor.TRANSPARENT, {thickness: 1, color: LINE});
		songUI.add(detCoverFrame);
		for (i in 0...4) // duracion, record, dificultad (si tiene mas de una) y mecanicas
		{
			var label:FlxText = makeText(20, 0, 230, '', 16, LIGHT);
			label.alignment = CENTER;
			detLabels.push(label);
			songUI.add(label);
			var value:FlxText = i < 2 ? HakureiStyle.plain(20, 0, 230, '', 20, FlxColor.WHITE) : makeText(20, 0, 230, '', 20, FlxColor.WHITE);
			value.alignment = CENTER;
			detValues.push(value);
			songUI.add(value);
		}
		for (i in 0...8)
		{
			var box:FlxSprite = new FlxSprite();
			chipBoxes.push(box);
			songUI.add(box);
			var text:FlxText = makeText(0, 0, 0, '', 13, FlxColor.WHITE);
			chipTexts.push(text);
			songUI.add(text);
		}
		detNote = makeText(30, 0, 210, '', 16, DIM);
		detNote.alignment = CENTER;
		songUI.add(detNote);
	}

	inline function makeText(x:Float, y:Float, width:Float, text:String, size:Int, color:FlxColor):FlxText
		return HakureiStyle.text(x, y, width, text, size, color);

	static inline function setText(t:FlxText, text:String)
		HakureiStyle.setText(t, text);

	function groupCover(group:FreeplayGroup):FlxGraphic
	{
		var key:String = 'freeplay/covers/${group.id}';
		return Paths.fileExists('images/$key.png', IMAGE) ? Paths.image(key) : null;
	}

	function songCover(song:SongMetadata, group:FreeplayGroup):FlxGraphic
	{
		if (song.locked) return lockedCover();
		var key:String = 'freeplay/songs/${song.id}';
		if (Paths.fileExists('images/$key.png', IMAGE)) return Paths.image(key);
		return group != null ? groupCover(group) : null;
	}

	inline function lockedCover():FlxGraphic
		return Paths.image('freeplay/ui/locked');

	/** Un mod sin portada: su nombre sobre un cuadro oscuro. */
	function nameCover(sprite:FlxSprite, name:String)
	{
		sprite.makeGraphic(400, 400, BAR_DARK2, true);
		FlxSpriteUtil.drawRect(sprite, 1, 1, 398, 398, FlxColor.TRANSPARENT, {thickness: 2, color: LINE});
		var text:FlxText = new FlxText(0, 0, 360, '', 40);
		text.setFormat(Paths.font(FONT), 40, FlxColor.WHITE, CENTER);
		setText(text, name.toUpperCase());
		sprite.stamp(text, 20, Std.int(200 - text.height / 2));
		text.destroy();
	}

	// ---------------------------------------------------------------- pantallas

	function showMods()
	{
		screen = 'mods';
		modUI.visible = modUI.active = true;
		songUI.visible = songUI.active = false;
		setText(topTitle, 'FREEPLAY');
		showCard();
		setBottom('#arrows# move   #enter# open   #f# search song   #esc# back');
		updateModTexts();
	}

	function openGroup(index:Int, ?songId:String)
	{
		curGroup = index;
		var group:FreeplayGroup = groups[index];
		songs = group.songs.copy();
		screen = 'songs';
		setText(topTitle, group.name.toUpperCase());
		showCard();
		modUI.visible = modUI.active = false;
		songUI.visible = songUI.active = true;
		setText(headers[0], 'track details');
		emptyText.visible = false;
		curSelected = 0;
		for (i => song in songs)
			if (song.id == songId) curSelected = i;
		if (songId == null) // la primera abierta
			for (i => song in songs)
				if (!song.locked) { curSelected = i; break; }
		rowStart = 0;
		setBottom('#arrows# move   #enter# play   #ctrl# gameplay changers   ' + (backend.Cards.owned().length > 0 ? '#c# cards   ' : '') + '#space# listen   #esc# back');
		changeSelection(0, false);
	}

	function openSearch(text:String, from:String)
	{
		searchFrom = from;
		searchText = text;
		screen = 'search';
		ClientPrefs.toggleVolumeKeys(false); // las teclas de volumen escriben
		modUI.visible = modUI.active = false;
		songUI.visible = songUI.active = true;
		setBottom('#type# to search   #arrows# move   #enter# play   #esc# back');
		refreshSearch();
	}

	function closeSearch()
	{
		ClientPrefs.toggleVolumeKeys(true);
		if (searchFrom == 'songs' && groups.length > 0) openGroup(curGroup, songs.length > 0 ? songs[curSelected].id : null);
		else showMods();
	}

	function refreshSearch()
	{
		var query:String = searchText.toLowerCase().trim();
		songs = [];
		for (group in groups)
			for (song in group.songs)
				if (!song.locked && (query.length < 1 || song.songName.toLowerCase().indexOf(query) > -1 || song.modName.toLowerCase().indexOf(query) > -1))
					songs.push(song);
		curSelected = 0;
		rowStart = 0;
		cursorTime = 0;
		updateSearchTitle();
		emptyText.visible = songs.length < 1;
		setText(emptyText, 'no songs found');
		changeSelection(0, false);
	}

	function updateSearchTitle()
	{
		var cursor:String = (cursorTime % 1) < 0.5 ? '_' : '';
		setText(topTitle, 'SEARCH  ' + searchText.toUpperCase() + cursor);
		showCard();
		setText(headers[0], songs.length + (songs.length == 1 ? ' song' : ' songs'));
	}

	function setBottom(markup:String)
	{
		HakureiStyle.setMarkup(bottomText, markup);
	}

	function updateModTexts()
	{
		if (groups.length < 1) return;
		var group:FreeplayGroup = groups[curGroup];
		setText(modName, group.unlocked > 0 ? group.name.toUpperCase() : '? ? ?');
		modName.color = group.unlocked > 0 ? PINK : DIM;
		setText(modCount, '${group.unlocked} / ${group.songs.length}  songs unlocked');
		var width:Float = modCount.width + 20 + 140;
		modCount.x = FlxG.width / 2 - width / 2;
		modBarBG.x = modBar.x = modCount.x + modCount.width + 20;
		modBar.scale.x = group.songs.length > 0 ? group.unlocked / group.songs.length : 0;
	}

	/** Coloca las portadas del carrusel: la elegida grande en el centro y las demas, mas pequenas y giradas, a los lados. */
	function placeCovers(elapsed:Float, snap:Bool = false)
	{
		var n:Int = covers.length;
		if (n < 1) return;
		carouselPos = snap ? carouselTarget : FlxMath.lerp(carouselTarget, carouselPos, Math.exp(-elapsed * 12));
		if (Math.abs(carouselPos - carouselTarget) < 0.001) carouselPos = carouselTarget;
		for (i in 0...n)
		{
			var d:Float = i - carouselPos;
			d = ((d % n) + n + n / 2) % n - n / 2; // la distancia mas corta, dando la vuelta
			var ad:Float = Math.abs(d);
			coverDist[i] = ad;
			var cover:FlxSkewedSprite = covers[i];
			cover.visible = ad < 3.6;
			if (!cover.visible) continue;
			var t:Float = Math.min(1, ad);
			var size:Float = FlxMath.lerp(COVER_BIG, COVER_SMALL, t);
			cover.scale.set(size / cover.frameWidth, size / cover.frameHeight);
			cover.scale.x *= FlxMath.lerp(1, 0.8, t);
			cover.updateHitbox();
			cover.skew.y = (d > 0 ? 1 : -1) * FlxMath.lerp(0, 6, t);
			var x:Float = FlxG.width / 2 + d * 250 + (d > 0 ? 70 : -70) * t;
			cover.setPosition(x - cover.width / 2, CAROUSEL_Y - cover.height / 2);
			var alpha:Float = ad <= 1 ? FlxMath.lerp(1, 0.8, ad) : Math.max(0.3, 0.8 - (ad - 1) * 0.25);
			if (ad > 3) alpha *= Math.max(0, (3.6 - ad) / 0.6);
			cover.alpha = alpha;
			var shade:Int = Std.int(FlxMath.lerp(255, 175, t));
			cover.color = groups[i].unlocked > 0 ? FlxColor.fromRGB(shade, shade, shade) : 0xFF606060;
		}
		coverLayer.members.sort(function(a, b) return coverDist[b.ID] > coverDist[a.ID] ? 1 : (coverDist[b.ID] < coverDist[a.ID] ? -1 : 0));
		var settle:Float = 1 - Math.min(1, Math.abs(carouselPos - carouselTarget) * 2);
		coverFrame.alpha = settle;
		coverGlow.alpha = settle;
	}

	// ---------------------------------------------------------------- bucle

	var instPlaying:Int = -1;
	public static var vocals:FlxSound = null;
	public static var opponentVocals:FlxSound = null;
	var stopMusicPlay:Bool = false;

	override function update(elapsed:Float)
	{
		if (WeekData.weeksList.length < 1) return;

		if (starting) // eligiendo cancion: solo se ve el efecto de salida
		{
			super.update(elapsed);
			return;
		}

		if (FlxG.sound.music != null && FlxG.sound.music.volume < 0.7)
			FlxG.sound.music.volume += 0.5 * elapsed;

		placeCovers(elapsed);
		switch (screen)
		{
			case 'mods': updateMods(elapsed);
			case 'songs': updateSongs(elapsed);
			case 'search': updateSearch(elapsed);
		}
		super.update(elapsed);
	}

	function updateMods(elapsed:Float)
	{
		if (groups.length > 1)
		{
			if (controls.UI_LEFT_P) { changeGroup(-1); holdTime = 0; }
			if (controls.UI_RIGHT_P) { changeGroup(1); holdTime = 0; }
			if (controls.UI_LEFT || controls.UI_RIGHT)
			{
				var last:Int = Math.floor((holdTime - 0.5) * 6);
				holdTime += elapsed;
				var now:Int = Math.floor((holdTime - 0.5) * 6);
				if (holdTime > 0.5 && now - last > 0) changeGroup((now - last) * (controls.UI_LEFT ? -1 : 1));
			}
			if (FlxG.mouse.wheel != 0) changeGroup(-FlxG.mouse.wheel);
		}

		if (FlxG.keys.justPressed.F)
		{
			FlxG.sound.play(Paths.sound(SFX_OK));
			openSearch('', 'mods');
		}
		else if (controls.ACCEPT && groups.length > 0)
		{
			if (groups[curGroup].unlocked > 0)
			{
				FlxG.sound.play(Paths.sound(SFX_OK));
				openGroup(curGroup);
			}
			else FlxG.sound.play(Paths.sound(SFX_LOCKED));
		}
		else if (controls.BACK)
		{
			persistentUpdate = false;
			lastScreen = 'mods';
			FlxG.sound.play(Paths.sound(SFX_BACK));
			MusicBeatState.switchState(new MainMenuState());
		}
	}

	function changeGroup(change:Int)
	{
		if (groups.length < 1) return;
		carouselTarget += change;
		// el carrusel no tiene fin: se lleva la posicion a la misma vuelta para que no gire de mas
		if (carouselTarget < 0 || carouselTarget >= groups.length)
		{
			var shift:Int = carouselTarget < 0 ? groups.length : -groups.length;
			carouselTarget += shift;
			carouselPos += shift;
		}
		curGroup = carouselTarget;
		FlxG.sound.play(Paths.sound(SFX_MOVE), 0.6);
		updateModTexts();
	}

	function updateSongs(elapsed:Float)
	{
		if (!player.playingMusic)
		{
			moveInput(elapsed, true);
			if (controls.UI_LEFT_P) changeDiff(-1);
			else if (controls.UI_RIGHT_P) changeDiff(1);
		}

		if (controls.BACK)
		{
			if (player.playingMusic) stopListening();
			else
			{
				FlxG.sound.play(Paths.sound(SFX_BACK));
				showMods();
			}
			return;
		}

		if (player.playingMusic)
		{
			if (FlxG.keys.justPressed.SPACE && instPlaying == curSelected) player.pauseOrResume(!player.playing);
			return;
		}

		var song:SongMetadata = songs.length > 0 ? songs[curSelected] : null;
		if (FlxG.keys.justPressed.F)
		{
			FlxG.sound.play(Paths.sound(SFX_OK));
			openSearch('', 'songs');
		}
		else if (FlxG.keys.justPressed.CONTROL)
		{
			persistentUpdate = false;
			openSubState(new GameplayChangersSubstate());
		}
		else if (FlxG.keys.justPressed.C && (backend.Cards.owned().length > 0 || Lambda.exists(backend.Items.FREEPLAY_KEYS, backend.Items.keyWorks)))
		{
			persistentUpdate = false;
			FlxG.sound.play(Paths.sound(SFX_OK));
			openSubState(new substates.FreeplayCardsSubState());
		}
		else if (FlxG.keys.justPressed.SPACE)
		{
			if (song != null && !song.locked) listen();
			else FlxG.sound.play(Paths.sound(SFX_LOCKED));
		}
		else if (controls.ACCEPT) playSong();
		else if (controls.RESET && song != null && !song.locked)
		{
			persistentUpdate = false;
			openSubState(new ResetScoreSubState(song.songName, curDifficulty, song.songCharacter));
			FlxG.sound.play(Paths.sound(SFX_MOVE));
		}
	}

	function updateSearch(elapsed:Float)
	{
		cursorTime += elapsed;
		updateSearchTitle();
		// aqui las letras escriben: solo las flechas, ENTER y ESC (onKeyDown recoge lo escrito)
		if (FlxG.keys.justPressed.ESCAPE)
		{
			FlxG.sound.play(Paths.sound(SFX_BACK));
			closeSearch();
			return;
		}
		if (songs.length > 0)
		{
			var shift:Int = FlxG.keys.pressed.SHIFT ? 3 : 1;
			if (FlxG.keys.justPressed.UP) { changeSelection(-shift); holdTime = 0; }
			if (FlxG.keys.justPressed.DOWN) { changeSelection(shift); holdTime = 0; }
			if (FlxG.keys.pressed.UP || FlxG.keys.pressed.DOWN)
			{
				var last:Int = Math.floor((holdTime - 0.5) * 10);
				holdTime += elapsed;
				var now:Int = Math.floor((holdTime - 0.5) * 10);
				if (holdTime > 0.5 && now - last > 0) changeSelection((now - last) * (FlxG.keys.pressed.UP ? -shift : shift));
			}
			if (FlxG.mouse.wheel != 0) changeSelection(-FlxG.mouse.wheel, false);
			if (FlxG.keys.justPressed.ENTER) playSong();
		}
	}

	/** Lo escrito en el buscador (las letras, los numeros y los signos; BORRAR quita la ultima). */
	function onKeyDown(event:KeyboardEvent)
	{
		if (screen != 'search' || starting || subState != null) return;
		if (event.keyCode == FlxKey.BACKSPACE)
		{
			if (searchText.length > 0)
			{
				searchText = searchText.substr(0, searchText.length - 1);
				refreshSearch();
			}
			return;
		}
		if (event.ctrlKey || event.altKey) return;
		var code:Int = event.charCode;
		if (code < 32 || code > 126 || searchText.length >= 24) return;
		searchText += String.fromCharCode(code);
		refreshSearch();
	}

	function moveInput(elapsed:Float, allowHome:Bool)
	{
		if (songs.length < 2) return;
		var shift:Int = FlxG.keys.pressed.SHIFT ? 3 : 1;
		if (allowHome && FlxG.keys.justPressed.HOME) { curSelected = 0; changeSelection(); holdTime = 0; }
		else if (allowHome && FlxG.keys.justPressed.END) { curSelected = songs.length - 1; changeSelection(); holdTime = 0; }
		if (controls.UI_UP_P) { changeSelection(-shift); holdTime = 0; }
		if (controls.UI_DOWN_P) { changeSelection(shift); holdTime = 0; }
		if (controls.UI_DOWN || controls.UI_UP)
		{
			var last:Int = Math.floor((holdTime - 0.5) * 10);
			holdTime += elapsed;
			var now:Int = Math.floor((holdTime - 0.5) * 10);
			if (holdTime > 0.5 && now - last > 0) changeSelection((now - last) * (controls.UI_UP ? -shift : shift));
		}
		if (FlxG.mouse.wheel != 0) changeSelection(-shift * FlxG.mouse.wheel, false);
	}

	// ---------------------------------------------------------------- seleccion

	function changeSelection(change:Int = 0, playSound:Bool = true)
	{
		if (player != null && player.playingMusic) return;
		if (songs.length > 0)
		{
			curSelected = FlxMath.wrap(curSelected + change, 0, songs.length - 1);
			if (change != 0 && playSound) FlxG.sound.play(Paths.sound(SFX_MOVE), 0.5);
			var song:SongMetadata = songs[curSelected];
			Mods.currentModDirectory = song.folder;
			PlayState.storyWeek = song.week;
			Difficulty.loadFromWeek();
			var savedDiff:String = song.lastDifficulty;
			var lastDiff:Int = Difficulty.list.indexOf(lastDifficultyName);
			if (savedDiff != null && Difficulty.list.contains(savedDiff))
				curDifficulty = Math.round(Math.max(0, Difficulty.list.indexOf(savedDiff)));
			else if (lastDiff > -1)
				curDifficulty = lastDiff;
			else if (Difficulty.list.contains(Difficulty.getDefault()))
				curDifficulty = Math.round(Math.max(0, Difficulty.defaultList.indexOf(Difficulty.getDefault())));
			else
				curDifficulty = 0;
			if (curDifficulty >= Difficulty.list.length) curDifficulty = 0;
			song.lastDifficulty = Difficulty.getString(curDifficulty, false);
		}
		if (curSelected < rowStart) rowStart = curSelected;
		else if (curSelected >= rowStart + ROWS) rowStart = curSelected - ROWS + 1;
		rowStart = Std.int(Math.max(0, Math.min(rowStart, songs.length - ROWS)));
		updateRows();
		updateDetails();
	}

	function changeDiff(change:Int)
	{
		if (songs.length < 1 || Difficulty.list.length < 2) return;
		curDifficulty = FlxMath.wrap(curDifficulty + change, 0, Difficulty.list.length - 1);
		lastDifficultyName = Difficulty.getString(curDifficulty, false);
		songs[curSelected].lastDifficulty = lastDifficultyName;
		FlxG.sound.play(Paths.sound(SFX_MOVE), 0.5);
		updateRows();
		updateDetails();
	}

	function updateRows()
	{
		for (i => row in rows)
		{
			var index:Int = rowStart + i;
			var song:SongMetadata = index < songs.length ? songs[index] : null;
			var shown:Bool = song != null;
			row.name.visible = row.length.visible = row.best.visible = shown;
			for (star in row.stars) star.visible = shown && !song.locked && song.difficulty > 0;
			if (!shown) continue;
			if (song.locked)
			{
				fitRow(row, i, '? ? ?');
				row.name.color = DIM;
				row.length.visible = row.best.visible = false;
				continue;
			}
			fitRow(row, i, song.songName.toUpperCase());
			row.name.color = index == curSelected ? PINK : FlxColor.WHITE;
			row.length.text = formatLength(song.length);
			row.best.text = bestText(song, index == curSelected ? curDifficulty : -1);
			for (s => star in row.stars)
			{
				var on:Bool = s < song.difficulty;
				star.color = on ? FlxColor.WHITE : 0xFF7A5A70;
				star.alpha = on ? 1 : 0.45;
			}
		}
		var visibleRow:Int = curSelected - rowStart;
		rowHighlight.visible = rowMarker.visible = songs.length > 0;
		rowHighlight.y = ROW_TOP + visibleRow * ROW_STEP;
		rowMarker.setPosition(286, rowHighlight.y + 18);

		scrollBG.visible = scrollThumb.visible = songs.length > ROWS;
		if (songs.length > ROWS)
		{
			var size:Float = ROWS * ROW_STEP;
			scrollThumb.scale.y = Math.max(20, size * ROWS / songs.length) / 10;
			scrollThumb.y = ROW_TOP + (size - scrollThumb.scale.y * 10) * rowStart / (songs.length - ROWS);
		}
	}

	/** El panel de la izquierda: nombre, mod de origen, portada, duracion, record, dificultad y mecanicas. */
	function updateDetails()
	{
		var song:SongMetadata = songs.length > 0 ? songs[curSelected] : null;
		var group:FreeplayGroup = groupOf(song);
		for (t in detLabels) t.visible = false;
		for (t in detValues) t.visible = false;
		for (box in chipBoxes) box.visible = false;
		for (t in chipTexts) t.visible = false;
		detNote.visible = false;
		var shown:Bool = song != null;
		detTitle.visible = detFromLabel.visible = detFrom.visible = detCover.visible = detCoverFrame.visible = shown;
		if (!shown) return;

		// huecos fijos, de dos lineas para el titulo y el mod: la portada y lo demas estan siempre en el mismo sitio
		detTitle.color = song.locked ? DIM : PINK;
		HakureiStyle.fitBox(detTitle, song.locked ? '? ? ?' : song.songName.toUpperCase(), 24, 100, 58);
		detFromLabel.y = 162;
		HakureiStyle.fitBox(detFrom, song.modName, 20, 182, 46);
		var y:Float = 236;

		var cover:FlxGraphic = songCover(song, group);
		if (cover != null) detCover.loadGraphic(cover);
		else nameCover(detCover, song.modName);
		detCover.setGraphicSize(180, 180);
		detCover.updateHitbox();
		detCover.setPosition(45, y);
		detCoverFrame.setPosition(44, y - 1);
		y += 190;

		if (song.locked)
		{
			setText(detNote, codeLocked.contains(song.id) ? 'enter its code to unlock it' : raymondLocked.contains(song.id) ? 'only Raymond can unlock it' : duelLocked.contains(song.id) ? 'beat a shopkeeper to unlock it' : 'unlock it on the map');
			detNote.y = y + 6;
			detNote.visible = true;
			return;
		}

		var slot:Int = 0;
		function line(label:String, value:String)
		{
			var l:FlxText = detLabels[slot];
			var v:FlxText = detValues[slot];
			setText(l, label);
			if (slot < 2) v.text = value;
			else setText(v, value);
			l.y = y;
			v.y = y + 18;
			l.visible = v.visible = true;
			y += 46;
			slot++;
		}
		line('length', formatLength(song.length));
		line('best', bestText(song, curDifficulty));
		if (Difficulty.list.length > 1) line('difficulty', '< ' + Difficulty.getString(curDifficulty).toUpperCase() + ' >');

		if (song.mechanics != null && song.mechanics.length > 0)
		{
			var label:FlxText = detLabels[slot];
			setText(label, 'mechanics');
			label.y = y;
			label.visible = true;
			y += 21;
			// las mecanicas en cajitas, repartidas en lineas centradas
			var lineItems:Array<Int> = [];
			var lineWidth:Float = 0;
			function flush()
			{
				var x:Float = 135 - lineWidth / 2;
				for (c in lineItems)
				{
					chipBoxes[c].setPosition(x, y);
					chipTexts[c].setPosition(x + 6, y + 2);
					x += chipBoxes[c].width + 4;
				}
				lineItems = [];
				lineWidth = 0;
				y += 22;
			}
			for (c in 0...Std.int(Math.min(song.mechanics.length, chipTexts.length)))
			{
				var text:FlxText = chipTexts[c];
				text.size = 13;
				setText(text, backend.InputFormatter.withDodge(Std.string(song.mechanics[c])));
				while (text.width + 12 > 226 && text.size > 9) text.size--;
				var w:Int = Std.int(text.width + 12);
				var box:FlxSprite = chipBoxes[c];
				box.makeGraphic(w, 20, 0xCC12021F, true);
				FlxSpriteUtil.drawRect(box, 0.5, 0.5, w - 1, 19, FlxColor.TRANSPARENT, {thickness: 1, color: LINE});
				box.visible = text.visible = true;
				if (lineItems.length > 0 && lineWidth + 4 + w > 226) flush();
				lineWidth += (lineItems.length > 0 ? 4 : 0) + w;
				lineItems.push(c);
			}
			if (lineItems.length > 0) flush();
		}
	}

	function groupOf(song:SongMetadata):FreeplayGroup
	{
		if (song == null) return null;
		if (screen == 'songs' && curGroup < groups.length) return groups[curGroup];
		for (group in groups) if (group.songs.contains(song)) return group;
		return null;
	}

	static function formatLength(seconds:Int):String
		return seconds > 0 ? FlxStringUtil.formatTime(seconds, false) : '-';

	/** El record: el acierto y su letra ("96.40% S"); "-" si no se ha jugado. */
	static function bestText(song:SongMetadata, diff:Int):String
	{
		if (diff < 0) diff = Difficulty.list.indexOf(song.lastDifficulty != null ? song.lastDifficulty : lastDifficultyName);
		if (diff < 0) diff = 0;
		if (Highscore.getScore(song.songName, diff) <= 0) return '-';
		var rating:Float = Highscore.getRating(song.songName, diff) * 100;
		var letter:String = rating >= 95 ? 'S' : (rating >= 90 ? 'A' : (rating >= 80 ? 'B' : (rating >= 70 ? 'C' : 'D')));
		return CoolUtil.floorDecimal(rating, 2) + '%  ' + letter;
	}

	/** El nombre en su fila, centrado en alto; si no cabe, encoge la letra en vez de cortarse. */
	static function fitRow(row:SongRow, index:Int, name:String)
	{
		var t:FlxText = row.name;
		if (t.size != 20) t.size = 20;
		setText(t, name);
		while (t.width > 355 && t.size > 11) t.size--;
		t.y = ROW_TOP + index * ROW_STEP + 10 + (20 - t.size) / 2;
	}

	// ---------------------------------------------------------------- escuchar y jugar

	function listen()
	{
		if (instPlaying == curSelected && player.playingMusic) return;
		destroyFreeplayVocals();
		FlxG.sound.music.volume = 0;
		var song:SongMetadata = songs[curSelected];
		Mods.currentModDirectory = song.folder;
		var poop:String = Highscore.formatSong(song.songName.toLowerCase(), curDifficulty);
		try
		{
			Song.loadFromJson(poop, song.songName.toLowerCase());
		}
		catch (e:Dynamic)
		{
			FlxG.sound.play(Paths.sound(SFX_LOCKED));
			return;
		}
		if (PlayState.SONG.needsVoices)
		{
			vocals = loadVocals(PlayState.SONG.player1, 'Player', true);
			opponentVocals = loadVocals(PlayState.SONG.player2, 'Opponent', false);
		}
		FlxG.sound.playMusic(Paths.inst(PlayState.SONG.song), 0.8);
		FlxG.sound.music.pause();
		instPlaying = curSelected;

		player.playingMusic = true;
		player.curTime = 0;
		player.switchPlayMusic();
		player.pauseOrResume(true);
	}

	function loadVocals(character:String, fallback:String, useDefault:Bool):FlxSound
	{
		var sound:FlxSound = new FlxSound();
		try
		{
			var file:String = getVocalFromCharacter(character);
			var loaded = Paths.voices(PlayState.SONG.song, (file != null && file.length > 0) ? file : fallback);
			if (loaded == null && useDefault) loaded = Paths.voices(PlayState.SONG.song);
			if (loaded != null && loaded.length > 0)
			{
				sound.loadEmbedded(loaded);
				FlxG.sound.list.add(sound);
				sound.persist = sound.looped = true;
				sound.volume = 0.8;
				sound.play();
				sound.pause();
				return sound;
			}
		}
		catch (e:Dynamic) {}
		return FlxDestroyUtil.destroy(sound);
	}

	function stopListening()
	{
		FlxG.sound.music.stop();
		destroyFreeplayVocals();
		FlxG.sound.music.volume = 0;
		instPlaying = -1;
		player.playingMusic = false;
		player.switchPlayMusic();
		FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
		FlxTween.tween(FlxG.sound.music, {volume: 1}, 1);
	}

	/** MusicPlayer avisa al empezar y al dejar de escuchar: la barra de abajo cambia de ayuda. */
	public function onMusicPlayer(playing:Bool)
	{
		if (playing) setBottom('#space# pause   #left/right# seek   #up/down# speed   #esc# stop');
		else setBottom('#arrows# move   #enter# play   #ctrl# gameplay changers   ' + (backend.Cards.owned().length > 0 ? '#c# cards   ' : '') + '#space# listen   #esc# back');
	}

	function playSong()
	{
		if (songs.length < 1) return;
		var song:SongMetadata = songs[curSelected];
		if (song.locked)
		{
			FlxG.sound.play(Paths.sound(SFX_LOCKED));
			return;
		}
		persistentUpdate = false;
		var songLowercase:String = Paths.formatToSongPath(song.songName);
		var poop:String = Highscore.formatSong(songLowercase, curDifficulty);
		try
		{
			Mods.currentModDirectory = song.folder;
			PlayState.storyWeek = song.week;
			Song.loadFromJson(poop, songLowercase);
			PlayState.isStoryMode = false;
			PlayState.storyDifficulty = curDifficulty;
		}
		catch (e:haxe.Exception)
		{
			trace('ERROR! ${e.message}');
			setText(detNote, 'error while loading the chart');
			detNote.visible = true;
			FlxG.sound.play(Paths.sound(SFX_LOCKED));
			return;
		}

		backend.Cards.fromFreeplay = true;
		lastScreen = screen;
		lastSongId = song.id;
		lastSearch = searchText;
		if (screen == 'search')
		{
			ClientPrefs.toggleVolumeKeys(true);
			for (i => group in groups) if (group.songs.contains(song)) curGroup = i;
		}
		playStartEffect(function()
		{
			@:privateAccess
			if (PlayState._lastLoadedModDirectory != Mods.currentModDirectory)
			{
				trace('CHANGED MOD DIRECTORY, RELOADING STUFF');
				Paths.freeGraphicsFromMemory();
			}
			LoadingState.prepareToSong();
			LoadingState.loadAndSwitchState(new PlayState());
			#if !SHOW_LOADING_SCREEN FlxG.sound.music.stop(); #end
			stopMusicPlay = true;

			destroyFreeplayVocals();
			#if (MODS_ALLOWED && DISCORD_ALLOWED)
			DiscordClient.loadModRPC();
			#end
		});
	}

	/**
	 * Salida al elegir cancion, la del Freeplay de Mario's Madness: destello blanco y su sonido, se para la musica, solo se
	 * quedan la fila elegida y su panel, la camara se acerca y todo se funde a negro; a los 3 s, `then`.
	 */
	function playStartEffect(then:Void->Void)
	{
		starting = true;
		FlxG.camera.flash(FlxColor.WHITE, 0.3);
		FlxG.sound.play(Paths.sound(SFX_START));
		if (FlxG.sound.music != null)
		{
			FlxG.sound.music.stop();
			FlxG.sound.music.volume = 0;
		}
		FlxTween.tween(FlxG.camera, {zoom: 1.1}, 2.6);
		for (i => row in rows)
		{
			if (rowStart + i == curSelected) continue;
			for (item in ([row.name, row.length, row.best] : Array<FlxSprite>).concat(row.stars))
				FlxTween.tween(item, {alpha: 0}, 0.25);
		}
		new FlxTimer().start(0.4, function(_) FlxTween.tween(blackOverlay, {alpha: 1}, 2.6));
		new FlxTimer().start(3, function(_) then());
	}

	function getVocalFromCharacter(char:String)
	{
		try
		{
			var path:String = Paths.getPath('characters/$char.json', TEXT);
			#if MODS_ALLOWED
			var character:Dynamic = Json.parse(File.getContent(path));
			#else
			var character:Dynamic = Json.parse(Assets.getText(path));
			#end
			return character.vocals_file;
		}
		catch (e:Dynamic) {}
		return null;
	}

	public static function destroyFreeplayVocals()
	{
		if (vocals != null) vocals.stop();
		vocals = FlxDestroyUtil.destroy(vocals);

		if (opponentVocals != null) opponentVocals.stop();
		opponentVocals = FlxDestroyUtil.destroy(opponentVocals);
	}

	override function closeSubState()
	{
		showCard();
		changeSelection(0, false);
		persistentUpdate = true;
		super.closeSubState();
	}

	override function destroy():Void
	{
		FlxG.stage.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyDown);
		ClientPrefs.toggleVolumeKeys(true);
		super.destroy();

		FlxG.autoPause = ClientPrefs.data.autoPause;
		if (!FlxG.sound.music.playing && !stopMusicPlay)
			FlxG.sound.playMusic(Paths.music('freakyMenu'));
	}
}

/** Un grupo del Freeplay: un mod (o Extras) con sus canciones. */
class FreeplayGroup
{
	public var id:String;
	public var name:String;
	public var songs:Array<SongMetadata> = [];
	public var unlocked:Int = 0;

	public function new(id:String, name:String)
	{
		this.id = id;
		this.name = name;
	}
}

/** Una fila de la tabla de canciones. */
class SongRow
{
	public var name:FlxText;
	public var length:FlxText;
	public var best:FlxText;
	public var stars:Array<FlxSprite> = [];

	public function new() {}
}

class SongMetadata
{
	public var songName:String = "";
	public var week:Int = 0;
	public var songCharacter:String = "";
	public var color:Int = -7179779;
	public var folder:String = "";
	public var lastDifficulty:String = null;

	// Freeplay nuevo (18/12/2026)
	public var id:String = "";
	public var locked:Bool = false;
	/** Dificultad del 1 al 10 (data/freeplay.json); 0 = sin poner. */
	public var difficulty:Int = 0;
	/** Duracion en segundos (data/freeplay.json); -1 = no se sabe. */
	public var length:Int = -1;
	public var mechanics:Array<String> = [];
	/** El mod del que viene (en Extras, el de cada una). */
	public var modName:String = "";

	public function new(song:String, week:Int, songCharacter:String, color:Int)
	{
		this.songName = song;
		this.week = week;
		this.songCharacter = songCharacter;
		this.color = color;
		this.folder = Mods.currentModDirectory;
		if (this.folder == null) this.folder = '';
	}
}
