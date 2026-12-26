package substates;

import backend.WeekData;
import backend.Highscore;
import backend.Song;

import flixel.graphics.frames.FlxAtlasFrames;
import flixel.util.FlxStringUtil;

import objects.HakureiStyle;
import states.StoryMenuState;
import states.FreeplayState;
import options.OptionsState;

/**
 * La pausa de siempre (la de Psych, para las canciones sin pausa propia) con el aspecto de la de Touhou 11 (20/12/2026, peticion
 * del usuario, sobre su captura del juego con el parche en ingles): el ovalo de hojas a la izquierda, "Pause Menu / Suspension"
 * arriba y cada opcion con una frase larga en blanco y debajo su nombre de verdad en amarillo; lo elegido, claro, y lo demas, oscuro;
 * los sonidos de Touhou 11. Las opciones son las de Psych; Restart Song y Exit to menu preguntan antes "Really?" (Yes / No), como
 * Touhou al reintentar o volver al titulo. Los dibujos (en alta, no a 640x480 como el juego): tools/build_pause_th11.py.
 * Ver docs/specs/pause-menu.md.
 */
class PauseSubState extends MusicBeatSubstate
{
	// donde va cada cosa: la captura de Touhou 11 del usuario llevada a 720 de alto
	static inline final OVAL_X:Float = 94;
	static inline final OVAL_Y:Float = 73;
	static inline final TITLE_X:Float = 53;
	static inline final TITLE_Y:Float = 134;
	static inline final TITLE_SUB_X:Float = 76;
	static inline final TITLE_SUB_Y:Float = 115;
	static inline final ITEM_X:Float = 131;
	static inline final ITEM_Y:Float = 281;
	static inline final ITEM_GAP:Float = 91;
	/** El nombre pequeno, debajo de la frase y un poco a la derecha de su centro. */
	static inline final SUB_Y:Float = 41;
	static inline final SUB_SHIFT:Float = 84;
	/** Lo que no esta elegido. */
	static inline final DIM:FlxColor = 0xFF5E5E5E;

	/** Opcion de Psych -> su dibujo en pause/th11 (frase y, con _sub, su nombre pequeno). */
	static final KEYS:Map<String, String> = [
		'Resume' => 'resume', 'Restart Song' => 'restart', 'Change Difficulty' => 'difficulty', 'Options' => 'options',
		'Exit to menu' => 'exit', 'Leave Charting Mode' => 'charting', 'Skip Time' => 'skip', 'End Song' => 'end',
		'Toggle Practice Mode' => 'practice', 'Toggle Botplay' => 'botplay', 'BACK' => 'back', 'Hard' => 'hard', 'Yes' => 'yes',
		'No' => 'no'
	];

	var menuItems:Array<String> = [];
	var menuItemsOG:Array<String> = ['Resume', 'Restart Song', 'Change Difficulty', 'Options', 'Exit to menu'];
	var difficultyChoices = [];
	var curSelected:Int = 0;

	var pauseMusic:FlxSound;
	var practiceText:FlxText;
	var skipTimeText:FlxText;
	var curTime:Float = Math.max(0, Conductor.songPosition);

	var missingTextBG:FlxSprite;
	var missingText:FlxText;

	var atlas:FlxAtlasFrames;
	/** Todo lo de la lista que se ve ahora (se rehace al cambiar de lista). */
	var rows:FlxTypedGroup<FlxSprite>;
	var lines:Array<FlxSprite> = [];
	var subs:Array<FlxSprite> = [];
	/** 'Restart Song' o 'Exit to menu' mientras se pregunta "Really?". */
	var confirming:String = null;

	public static var songName:String = null;

	override function create()
	{
		if(Difficulty.list.length < 2) menuItemsOG.remove('Change Difficulty'); //No need to change difficulty if there is only one!
		if(PlayState.chartingMode)
		{
			menuItemsOG.insert(2, 'Leave Charting Mode');
			var num:Int = 0;
			if(!PlayState.instance.startingSong)
			{
				num = 1;
				menuItemsOG.insert(3, 'Skip Time');
			}
			menuItemsOG.insert(3 + num, 'End Song');
			menuItemsOG.insert(4 + num, 'Toggle Practice Mode');
			menuItemsOG.insert(5 + num, 'Toggle Botplay');
		} else if(PlayState.instance.practiceMode && !PlayState.instance.startingSong)
			menuItemsOG.insert(3, 'Skip Time');
		// en la cancion de Raymond no se sale, ni se practica, ni se cambia la dificultad (backend/Raymond)
		if (backend.Raymond.playing) menuItemsOG = ['Resume', 'Restart Song', 'Options'];
		if (backend.StarGamble.story) menuItemsOG = ['Resume', 'Restart Song', 'Options', 'Exit to menu']; // la de Buggy: se repite las veces que haga falta, pero sin practica ni dificultades
		if (backend.RaymondFinale.canLeave()) menuItemsOG.push('Exit to menu'); // You Are: se puede dejar para otro dia
		menuItems = menuItemsOG;

		for (i in 0...Difficulty.list.length) {
			var diff:String = Difficulty.getString(i);
			difficultyChoices.push(diff);
		}
		difficultyChoices.push('BACK');

		pauseMusic = new FlxSound();
		try
		{
			var pauseSong:String = getPauseSong();
			if(pauseSong != null) pauseMusic.loadEmbedded(Paths.music(pauseSong), true, true);
		}
		catch(e:Dynamic) {}
		pauseMusic.volume = 0;
		pauseMusic.play(false, FlxG.random.int(0, Std.int(pauseMusic.length / 2)));

		FlxG.sound.list.add(pauseMusic);
		FlxG.sound.play(Paths.sound('touhou/pause'), 0.8);

		var bg:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		bg.scale.set(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.alpha = 0;
		bg.scrollFactor.set();
		add(bg);
		FlxTween.tween(bg, {alpha: 0.82}, 0.25, {ease: FlxEase.quartOut}); // Touhou 11 deja el juego casi a oscuras

		// Touhou 11: el ovalo y el titulo
		atlas = Paths.getSparrowAtlas('pause/th11');
		var oval:FlxSprite = piece('oval', OVAL_X, OVAL_Y);
		add(oval);
		slideIn(oval, 0, 0.3);
		var title:FlxSprite = piece('title', TITLE_X, TITLE_Y);
		add(title);
		slideIn(title, 0.04, 0.25);
		var titleSub:FlxSprite = piece('title_sub', TITLE_SUB_X, TITLE_SUB_Y);
		add(titleSub);
		slideIn(titleSub, 0.04, 0.25);

		// arriba a la derecha, como en Psych: la cancion, la dificultad y las muertes
		var levelInfo:FlxText = HakureiStyle.text(0, 15, 0, PlayState.SONG.song, 36, FlxColor.WHITE);
		var levelDifficulty:FlxText = HakureiStyle.plain(0, 15 + 44, 0, Difficulty.getString().toUpperCase(), 22, 0xFFCDCDD6);
		var blueballedTxt:FlxText = HakureiStyle.plain(0, 15 + 72, 0, Language.getPhrase("blueballed", "Blueballed: {1}", [PlayState.deathCounter]), 22, 0xFFF0DE28);
		for (text in [levelInfo, levelDifficulty, blueballedTxt])
		{
			text.setBorderStyle(SHADOW, FlxColor.BLACK, 2);
			text.x = FlxG.width - (text.width + 24);
			text.alpha = 0;
			add(text);
		}
		FlxTween.tween(levelInfo, {alpha: 1, y: 20}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.1});
		FlxTween.tween(levelDifficulty, {alpha: 1, y: levelDifficulty.y + 5}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.2});
		FlxTween.tween(blueballedTxt, {alpha: 1, y: blueballedTxt.y + 5}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.3});

		practiceText = HakureiStyle.plain(0, 15 + 110, 0, Language.getPhrase("Practice Mode").toUpperCase(), 22, 0xFFF0DE28);
		practiceText.setBorderStyle(SHADOW, FlxColor.BLACK, 2);
		practiceText.x = FlxG.width - (practiceText.width + 24);
		practiceText.visible = PlayState.instance.practiceMode;
		add(practiceText);

		var chartingText:FlxText = HakureiStyle.plain(0, 0, 0, Language.getPhrase("Charting Mode").toUpperCase(), 22, 0xFFF0DE28);
		chartingText.setBorderStyle(SHADOW, FlxColor.BLACK, 2);
		chartingText.x = FlxG.width - (chartingText.width + 24);
		chartingText.y = FlxG.height - (chartingText.height + 20);
		chartingText.visible = PlayState.chartingMode;
		add(chartingText);

		rows = new FlxTypedGroup<FlxSprite>();
		add(rows);

		missingTextBG = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		missingTextBG.scale.set(FlxG.width, FlxG.height);
		missingTextBG.updateHitbox();
		missingTextBG.alpha = 0.6;
		missingTextBG.visible = false;
		add(missingTextBG);

		missingText = new FlxText(50, 0, FlxG.width - 100, '', 24);
		missingText.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		missingText.scrollFactor.set();
		missingText.visible = false;
		add(missingText);

		regenMenu();
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];

		super.create();
	}

	function getPauseSong()
	{
		var formattedSongName:String = (songName != null ? Paths.formatToSongPath(songName) : '');
		var formattedPauseMusic:String = Paths.formatToSongPath(ClientPrefs.data.pauseMusic);
		if(formattedSongName == 'none' || (formattedSongName != 'none' && formattedPauseMusic == 'none')) return null;

		return (formattedSongName != '') ? formattedSongName : formattedPauseMusic;
	}

	var holdTime:Float = 0;
	var cantUnpause:Float = 0.1;
	override function update(elapsed:Float)
	{
		cantUnpause -= elapsed;
		if (pauseMusic.volume < 0.5)
			pauseMusic.volume += 0.01 * elapsed;

		super.update(elapsed);

		if(controls.BACK)
		{
			// en "Really?" o en las dificultades se vuelve a la lista; en la lista, se sigue jugando
			FlxG.sound.play(Paths.sound('touhou/menu_cancel'), 0.7);
			if (confirming != null || menuItems != menuItemsOG)
			{
				backToMain();
				return;
			}
			close();
			return;
		}

		if(FlxG.keys.justPressed.F5)
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			PlayState.nextReloadAll = true;
			MusicBeatState.resetState();
		}

		if (controls.UI_UP_P)
		{
			changeSelection(-1);
		}
		if (controls.UI_DOWN_P)
		{
			changeSelection(1);
		}

		var daSelected:String = menuItems[curSelected];
		switch (daSelected)
		{
			case 'Skip Time':
				if (controls.UI_LEFT_P)
				{
					FlxG.sound.play(Paths.sound('touhou/menu_select'), 0.4);
					curTime -= 1000;
					holdTime = 0;
				}
				if (controls.UI_RIGHT_P)
				{
					FlxG.sound.play(Paths.sound('touhou/menu_select'), 0.4);
					curTime += 1000;
					holdTime = 0;
				}

				if(controls.UI_LEFT || controls.UI_RIGHT)
				{
					holdTime += elapsed;
					if(holdTime > 0.5)
					{
						curTime += 45000 * elapsed * (controls.UI_LEFT ? -1 : 1);
					}

					if(curTime >= FlxG.sound.music.length) curTime -= FlxG.sound.music.length;
					else if(curTime < 0) curTime += FlxG.sound.music.length;
					updateSkipTimeText();
				}
		}

		if (controls.ACCEPT && (cantUnpause <= 0 || !controls.controllerMode))
		{
			if (confirming != null)
			{
				if (daSelected != 'Yes')
				{
					FlxG.sound.play(Paths.sound('touhou/menu_cancel'), 0.7);
					backToMain();
					return;
				}
				FlxG.sound.play(Paths.sound('touhou/menu_ok'), 0.7);
				if (confirming == 'Restart Song') restartSong();
				else exitToMenu();
				confirming = null;
				return;
			}

			if (menuItems == difficultyChoices)
			{
				var songLowercase:String = Paths.formatToSongPath(PlayState.SONG.song);
				var poop:String = Highscore.formatSong(songLowercase, curSelected);
				try
				{
					if(menuItems.length - 1 != curSelected && difficultyChoices.contains(daSelected))
					{
						FlxG.sound.play(Paths.sound('touhou/menu_ok'), 0.7);
						Song.loadFromJson(poop, songLowercase);
						PlayState.storyDifficulty = curSelected;
						MusicBeatState.resetState();
						FlxG.sound.music.volume = 0;
						PlayState.changedDifficulty = true;
						PlayState.chartingMode = false;
						return;
					}
				}
				catch(e:haxe.Exception)
				{
					trace('ERROR! ${e.message}');

					var errorStr:String = e.message;
					if(errorStr.startsWith('[lime.utils.Assets] ERROR:')) errorStr = 'Missing file: ' + errorStr.substring(errorStr.indexOf(songLowercase), errorStr.length-1); //Missing chart
					else errorStr += '\n\n' + e.stack;

					missingText.text = 'ERROR WHILE LOADING CHART:\n$errorStr';
					missingText.screenCenter(Y);
					missingText.visible = true;
					missingTextBG.visible = true;
					FlxG.sound.play(Paths.sound('touhou/menu_invalid'));

					super.update(elapsed);
					return;
				}

				FlxG.sound.play(Paths.sound('touhou/menu_cancel'), 0.7);
				backToMain();
				return;
			}

			FlxG.sound.play(Paths.sound(daSelected == 'Resume' ? 'touhou/menu_cancel' : 'touhou/menu_ok'), 0.7);
			switch (daSelected)
			{
				case "Resume":
					close();
				case 'Change Difficulty':
					menuItems = difficultyChoices;
					regenMenu();
				case 'Toggle Practice Mode':
					PlayState.instance.practiceMode = !PlayState.instance.practiceMode;
					PlayState.changedDifficulty = true;
					practiceText.visible = PlayState.instance.practiceMode;
				case "Restart Song" | "Exit to menu":
					askConfirm(daSelected);
				case "Leave Charting Mode":
					restartSong();
					PlayState.chartingMode = false;
				case 'Skip Time':
					if(curTime < Conductor.songPosition)
					{
						PlayState.startOnTime = curTime;
						restartSong(true);
					}
					else
					{
						if (curTime != Conductor.songPosition)
						{
							PlayState.instance.clearNotesBefore(curTime);
							PlayState.instance.setSongTime(curTime);
						}
						close();
					}
				case 'End Song':
					close();
					PlayState.instance.notes.clear();
					PlayState.instance.unspawnNotes = [];
					PlayState.instance.finishSong(true);
				case 'Toggle Botplay':
					PlayState.instance.cpuControlled = !PlayState.instance.cpuControlled;
					PlayState.changedDifficulty = true;
					PlayState.instance.botplayTxt.visible = PlayState.instance.cpuControlled;
					PlayState.instance.botplayTxt.alpha = 1;
					PlayState.instance.botplaySine = 0;
				case 'Options':
					openOptions();
					if(ClientPrefs.data.pauseMusic != 'None')
					{
						FlxG.sound.playMusic(Paths.music(Paths.formatToSongPath(ClientPrefs.data.pauseMusic)), pauseMusic.volume);
						FlxTween.tween(FlxG.sound.music, {volume: 1}, 0.8);
						FlxG.sound.music.time = pauseMusic.time;
					}
			}
		}
	}

	/** Como Touhou al reintentar o al volver al titulo: "Really?" (Yes / No). Publica para SongTester (-pauseconfirm). */
	public function askConfirm(item:String)
	{
		confirming = item;
		menuItems = ['Yes', 'No'];
		regenMenu();
	}

	/** De "Really?" o de las dificultades a la lista de siempre, con el cursor donde estaba. */
	function backToMain()
	{
		var from:String = confirming != null ? confirming : 'Change Difficulty';
		confirming = null;
		menuItems = menuItemsOG;
		regenMenu(Std.int(Math.max(0, menuItems.indexOf(from))));
	}

	/** Lo que hace "Options" (tambien lo usan las pausas propias de algunas canciones). */
	public static function openOptions()
	{
		PlayState.instance.paused = true; // For lua
		PlayState.instance.vocals.volume = 0;
		PlayState.instance.canResync = false;
		MusicBeatState.switchState(new OptionsState());
		OptionsState.onPlayState = true;
	}

	/** Lo que hace "Exit to menu": al mapa si se vino de el y si no a Story Mode / Freeplay. */
	public static function exitToMenu()
	{
		#if DISCORD_ALLOWED DiscordClient.resetClientID(); #end
		PlayState.deathCounter = 0;
		PlayState.seenCutscene = false;

		PlayState.instance.canResync = false;
		Mods.loadTopMod();
		if (backend.StarGamble.story) backend.StarGamble.quit();
		else if (backend.RaymondFinale.playing != null) backend.RaymondFinale.leave(true); // espera en el nodo de Unbeatable
		else if (backend.Shops.dueling != null) backend.Shops.duelOver(false);
		else if(states.OverworldState.fromOverworld)
			states.OverworldState.backToOverworld(); // el mapa pone su musica
		else
		{
			if(PlayState.isStoryMode)
				MusicBeatState.switchState(new StoryMenuState());
			else
				MusicBeatState.switchState(new FreeplayState());
			FlxG.sound.playMusic(Paths.music('freakyMenu'));
		}
		PlayState.changedDifficulty = false;
		PlayState.chartingMode = false;
		FlxG.camera.followLerp = 0;
	}

	public static function restartSong(noTrans:Bool = false)
	{
		PlayState.instance.paused = true; // For lua
		FlxG.sound.music.volume = 0;
		PlayState.instance.vocals.volume = 0;

		if(noTrans)
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
		}
		MusicBeatState.resetState();
	}

	override function destroy()
	{
		pauseMusic.destroy();
		super.destroy();
	}

	function changeSelection(change:Int = 0, silent:Bool = false):Void
	{
		curSelected = FlxMath.wrap(curSelected + change, 0, menuItems.length - 1);
		for (num => line in lines)
		{
			var color:FlxColor = num == curSelected ? FlxColor.WHITE : DIM;
			line.color = color;
			if (subs[num] != null) subs[num].color = color;
		}
		if (skipTimeText != null)
		{
			skipTimeText.visible = menuItems[curSelected] == 'Skip Time';
			if (skipTimeText.visible)
			{
				curTime = Math.max(0, Conductor.songPosition);
				updateSkipTimeText();
			}
		}
		missingText.visible = false;
		missingTextBG.visible = false;
		if (!silent) FlxG.sound.play(Paths.sound('touhou/menu_select'), 0.6);
	}

	/** Rehace la lista (la de siempre, las dificultades o "Really?") y la hace entrar desde la izquierda. */
	function regenMenu(selected:Int = 0):Void
	{
		for (spr in rows.members)
			if (spr != null)
			{
				FlxTween.cancelTweensOf(spr);
				spr.destroy();
			}
		rows.clear();
		lines = [];
		subs = [];
		skipTimeText = null;

		// con el modo charting hay hasta nueve: se juntan y se encogen para que quepan
		var count:Int = menuItems.length + (confirming != null ? 1 : 0);
		var gap:Float = count > 5 ? Math.min(ITEM_GAP, 400 / (count - 1)) : ITEM_GAP;
		var size:Float = gap / ITEM_GAP;
		var y:Float = ITEM_Y;
		var delay:Float = 0.06;
		if (confirming != null)
		{
			// la pregunta: siempre clara y no se elige
			var head:Array<FlxSprite> = row('confirm', 'Really?', y, size);
			for (spr in head) if (spr != null) slideIn(spr, delay, 0.2);
			y += gap;
			delay += 0.04;
		}
		for (str in menuItems)
		{
			var key:String = KEYS.get(str);
			var pair:Array<FlxSprite> = row(key, str, y, size);
			if (str == 'Exit to menu' && states.OverworldState.fromOverworld && pair[1] != null)
			{
				// desde el mapa se vuelve al mapa
				pair[1].animation.frameName = 'exit_map_sub0000';
				pair[1].updateHitbox();
				placeSub(pair[0], pair[1], size);
			}
			lines.push(pair[0]);
			subs.push(pair[1]);
			for (spr in pair) if (spr != null) slideIn(spr, delay, 0.2);
			if (str == 'Skip Time')
			{
				skipTimeText = HakureiStyle.plain(0, 0, 0, '', Std.int(32 * size), FlxColor.WHITE);
				skipTimeText.setBorderStyle(SHADOW, FlxColor.BLACK, 2);
				skipTimeText.setPosition(pair[0].x + pair[0].width + 40, pair[0].y + 6 * size);
				rows.add(skipTimeText);
				updateSkipTimeText();
			}
			y += gap;
			delay += 0.04;
		}
		curSelected = selected;
		changeSelection(0, true);
	}

	/** La frase y su nombre pequeno de una opcion; si no tiene dibujo (otra dificultad), en letra normal. */
	function row(key:String, label:String, y:Float, size:Float):Array<FlxSprite>
	{
		var line:FlxSprite;
		var sub:FlxSprite = null;
		if (key != null && atlas.getByName(key + '0000') != null)
		{
			line = piece(key, ITEM_X, y, size);
			if (atlas.getByName(key + '_sub0000') != null) sub = piece(key + '_sub', 0, 0, size);
		}
		else
		{
			var text:FlxText = HakureiStyle.text(ITEM_X, y, 0, label, Std.int(40 * size), FlxColor.WHITE);
			text.setBorderStyle(SHADOW, FlxColor.BLACK, 3);
			line = text;
		}
		rows.add(line);
		if (sub != null)
		{
			placeSub(line, sub, size);
			rows.add(sub);
		}
		return [line, sub];
	}

	function placeSub(line:FlxSprite, sub:FlxSprite, size:Float)
		sub.setPosition(Math.round(line.x + line.width / 2 + SUB_SHIFT * size - sub.width / 2), Math.round(line.y + SUB_Y * size));

	/** Un dibujo de pause/th11 en su sitio. */
	function piece(key:String, x:Float, y:Float, size:Float = 1):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = atlas;
		spr.animation.frameName = key + '0000';
		spr.scale.set(size, size);
		spr.updateHitbox();
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	/** Entra desde un poco a la izquierda, apareciendo. */
	function slideIn(spr:FlxSprite, delay:Float, time:Float)
	{
		var x:Float = spr.x;
		spr.x -= 36;
		spr.alpha = 0;
		FlxTween.tween(spr, {x: x, alpha: 1}, time, {ease: FlxEase.quartOut, startDelay: delay});
	}

	function updateSkipTimeText()
	{
		if (skipTimeText == null) return;
		skipTimeText.text = FlxStringUtil.formatTime(Math.max(0, Math.floor(curTime / 1000)), false) + ' / ' + FlxStringUtil.formatTime(Math.max(0, Math.floor(FlxG.sound.music.length / 1000)), false);
	}
}
