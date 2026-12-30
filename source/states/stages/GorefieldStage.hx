package states.stages;

import flixel.FlxObject;
import objects.Character;
import objects.Note;
import objects.StrumNote;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.CodenameFeel;
import states.stages.objects.CodenameRatings;
import states.stages.objects.ExtraSingers;
import states.stages.objects.GorefieldHUD;
import states.stages.objects.GorefieldTrail;
import substates.GameOverCustom;
import substates.GameOverSubstate;
import substates.GorefieldPauseSubState;

/**
 * Base de las canciones de Gorefield (mod de Codename Engine 0.1.0, carpeta field), 17/11/2026. Hereda la camara y los
 * eventos de Codename de CodenameStage y anade lo que en el mod hacian sus scripts globales (songs/*.hx), sus estados
 * (data/states/) y sus eventos y tipos de nota (data/events/, data/notes/). La usan UltraFieldStage,
 * MondaylovaniaStage y CataclysmStage.
 *
 *  - Camara (stage_cammovement.hx): sigue a la strumline de "Camera Movement" y se asoma `camMoveOffset` (15) px hacia
 *    la flecha que canta su personaje (solo las animaciones sing* exactas: con -alt no se asoma). `camFollowChars =
 *    false` la deja donde este (los scripts mueven camFollow a mano). Desplazamientos por personaje (el cameraOffset
 *    que cambian los scripts del mod): `moveCamOffset(char, x, y)`.
 *  - Zoom (stage_camzooming.hx): cada fotograma el zoom de camGame se acerca (5 % a 60 FPS) al de la strumline
 *    enfocada (`lineZoom`: 0 = rival, 1 = jugador, 2 = GF; -1 = defaultCamZoom) y el de camHUD a `defaultHudZoom *
 *    camZoomMult`, si `lerpCam`. `zoomDisabled` solo para el de camGame. Los "bops": cada `bopBeats` pulsos (evento
 *    "Camera Bop" [pulsos, fuerza]) +0.015 x fuerza en camGame (si no pasa de `maxBopZoom`, 1.35) y +0.03 x fuerza en
 *    camHUD (`hudBeatGame`: 0.015; `canHudBeat = false`: nada). Psych no hace sus propios bops ni su zoom.
 *  - Pasos (stepHit/beatHit/measureHit de Codename): `stepEvent`, `beatEvent` y `measureEvent` se llaman una vez por
 *    cada paso, pulso y compas (tambien el 0 y los que se salten si va lento; Psych solo llama al ultimo).
 *  - HUD (ui_healthbar.hx): objects/GorefieldHUD (barra, iconos animados, textos de Codename). `hud.tweenAlpha` =
 *    tweenHealthBar del mod; `tweenHUD` = tweenHUD (flechas y barra).
 *  - Flechas (stage_noteSkins.hx): la piel del escenario va en el chart (arrowSkin, sin tinte RGB); los tipos de nota
 *    con imagen propia en `TYPE_SKINS`. "Change Strum Skin" cambia las flechas (no las notas) de todas las strumlines.
 *  - Notas Blue y Orange (data/notes/Blue Note.hx, Orange Note.hx; song_mechanic.hx):
 *      Blue: no hay que tocarla. Tocarla quita 0.25 y suena Arrow_Sansfield_Sound; no cuenta como acierto ni como
 *        fallo, no da combo, ni chispazo, ni brillo en la flecha (BF si canta). Dejarla pasar no hace nada. Ventana de
 *        despues x0.4. El bot no la toca. (Psych no la deja pulsar: `blockHit`; la pulsacion la mira esta clase.)
 *      Orange: hay que tocarla, con la mitad de ventana. Si pasa: -0.25 y el sonido, sin contar fallo (en el mod el
 *        fallo se cancelaba) y desaparece. Al tocarla no hay chispazo ni brillo en la flecha.
 *      Las flechas del jugador se tinen de naranja/azul 250 ms antes de que llegue una de esas notas.
 *      Los 0.25 van por `specialDamageMult` (1; Ultra Field lo pone a 2: revision del usuario, 16/12/2026).
 *  - Como se siente (29/12/2026): las ventanas, calificaciones, vida, notas largas, reloj y vuelta al reposo del motor del mod, en
 *    objects/CodenameFeel con los numeros de `RULES`. Los carteles de acierto (Lasagna, Pooky, Nermal, Jon) salen en el mundo, donde diga cada
 *    escenario (`addRatings`): objects/CodenameRatings. Las chispas, las del motor (gorefield/splashes/default) si el chart no pide otras.
 *  - Estelas (FlxTrail con beforeCache/afterCache): objects/GorefieldTrail. Color como FlxInterpolateColor:
 *    `GorefieldColor`. Shaders: `makeShader` / `setCameraShaders` (CodenameStage) y `setGameShaders` (sobre FlxG.game,
 *    como `FlxG.game.addShader` del mod; se quitan al salir).
 *  - Sprites con zoomFactor 0 (no se acercan con la camara): `keepScreenSize(spr)`.
 *  - Rotulo del principio (intro_title_cards.hx): data/<cancion>/intro-title-card.json (lo copia tools/ports/gorefield.py).
 *  - Game over (data/states/GameOverSubstate.hx + stage_gameovers.hx): GorefieldGameOver, abajo. Pausa:
 *    substates/GorefieldPauseSubState.
 *  - Eventos de Gorefield que no son de Codename (o que Codename tiene con otros parametros): "Camera Bop", "Camera
 *    Flash" [color, segundos, camara], "Change Stage Zoom", "Change Scroll Speed", "Change Strum Skin", "Change
 *    MaxCamZoom" y "Change Character" de una strumline extra. "Add Camera Zoom", "Play Animation", "Camera Movement" y
 *    "Alt Animation Toggle" los lleva CodenameStage.
 *
 * Nada de campos con valor inicial (create() se llama desde el constructor de BaseStage): todo se pone en create().
 */
@:access(states.PlayState)
@:access(backend.MusicBeatState)
@:access(flixel.FlxCamera)
class GorefieldStage extends CodenameStage
{
	public static final SING_DIRS:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];
	static final NOTE_KEYS:Array<String> = ['note_left', 'note_down', 'note_up', 'note_right'];
	/** Tipos de nota con imagen propia (images/game/notes/types/<tipo> del mod, ver tools/ports/gorefield.py). */
	public static var TYPE_SKINS:Map<String, String> = [
		'Blue Note' => 'gorefield/notes/types/blue-note',
		'Orange Note' => 'gorefield/notes/types/orange-note',
		'Guitar Note' => 'gorefield/notes/guitar-note'
	];
	static inline final SPECIAL_DAMAGE:Float = 0.25;
	static inline final SPECIAL_SOUND:String = 'gorefield/arrow_sansfield';
	static inline final BLUE_LATE_MULT:Float = 0.4;
	static inline final ORANGE_WINDOW_MULT:Float = 0.5;
	/** Un poco antes de que Psych la cuente como fallo (en el mismo fotograma, su cuenta iria primero). */
	static inline final ORANGE_MARGIN:Float = 20;
	/** Codename 0.1.0 (PlayState.goodNoteHit y noteMiss, StrumLine): el motor con el que se hizo Gorefield, sin tocar. */
	static final RULES:CodenameRules = {
		window: 250,
		ratings: ['sick' => [0.2, 1], 'good' => [0.75, 0.75], 'bad' => [0.9, 0.45], 'shit' => [0, 0.25]],
		heal: 0.023,
		hurt: 0.0475,
		early: 0.5,
		drop: 0,
		ratingHeal: null,
		shit: 0,
		beatRest: true
	};
	static inline final DEFAULT_SPLASH:String = 'gorefield/splashes/default';
	/** song_mechanic.hx (hitWindow 250 ms de Codename): de cuanto antes / despues se tine la flecha. */
	static inline final TINT_AHEAD:Float = 250;
	static inline final TINT_BEHIND_ORANGE:Float = 25;
	static inline final TINT_BEHIND_BLUE:Float = 20;
	static inline final TINT_ORANGE:FlxColor = 0xFFFF8400;
	static inline final TINT_BLUE:FlxColor = 0xFF00DDFF;

	// --- configuracion (las subclases la cambian despues de super.create())
	/** healthBarColor del escenario: gorefield/healthbar/healthbar_<color>. */
	var healthBarColor:String;
	/** song_mechanic.hx: tenir las flechas del jugador ante notas Blue/Orange. */
	var strumTint:Bool;
	/** Musica del game over (music/), sonido de reintentar (music/, como Psych) y BPM de esa musica (su .ini). */
	var gameOverMusic:String;
	var gameOverEnd:String;
	var gameOverBpm:Float;
	/** Cuanto castigan las notas Blue (tocada) y Orange (perdida): 1 = los 0,25 del mod; Ultra Field, 2. */
	var specialDamageMult:Float;

	// --- camara y zoom (stage_cammovement.hx, stage_camzooming.hx)
	var camFollowChars:Bool;
	var camMoveOffset:Float;
	var charCamOffsets:Map<Character, FlxPoint>;
	var strumLineDadZoom:Float;
	var strumLineBfZoom:Float;
	var strumLineGfZoom:Float;
	var strumLineDadMult:Float;
	var strumLineBfMult:Float;
	var strumLineGfMult:Float;
	var camZoomMult:Float;
	var defaultHudZoom:Float;
	var lerpCam:Bool;
	var zoomDisabled:Bool;
	var hudBeatGame:Bool;
	var canHudBeat:Bool;
	var forceDefaultCamZoom:Bool;
	var bopBeats:Int;
	var bopPower:Float;

	// --- pasos, HUD, cantantes extra, rotulo
	var lastStep:Int;
	var hud:GorefieldHUD;
	/** null con `-oldfeel` (pruebas: como antes del 29/12/2026). */
	var feel:CodenameFeel;
	var ratings:CodenameRatings;
	var singers:ExtraSingers;
	var extraNotes:Map<String, Array<ExtraSingerNote>>;
	var titleData:Dynamic;
	var titleCard:FlxSprite;
	var titleCam:FlxCamera;
	var titleY:Float;

	// --- notas especiales, botplay forzado, sprites fijos, shaders en FlxG.game
	var laneHit:Array<Bool>;
	var tintColors:Array<GorefieldColor>;
	var forcedBot:Bool;
	var fixedZoomSprites:Array<FlxSprite>;
	var gameShaders:Array<ErrorHandledRuntimeShader>;
	var speedTweenG:FlxTween;

	override function create()
	{
		super.create();
		playerLine = 1; // Codename: strumline 0 = rival, 1 = jugador, 2 = GF
		opponentLine = 0;
		cameraTarget = 0;
		singCamOffset = 0; // el asomarse lo hace updateCamera (solo sing* exactas)
		maxBopZoom = 1.35;

		healthBarColor = 'gray';
		strumTint = true;
		gameOverMusic = 'gameOver';
		gameOverEnd = 'gameOverEnd';
		specialDamageMult = 1;
		gameOverBpm = 100;

		camFollowChars = true;
		camMoveOffset = 15;
		charCamOffsets = new Map();
		strumLineDadZoom = strumLineBfZoom = strumLineGfZoom = -1;
		strumLineDadMult = strumLineBfMult = strumLineGfMult = 1;
		camZoomMult = defaultHudZoom = 1;
		lerpCam = canHudBeat = true;
		zoomDisabled = hudBeatGame = forceDefaultCamZoom = false;
		bopBeats = 4;
		bopPower = 1;

		lastStep = -1;
		replaySteps = true;
		laneHit = [false, false, false, false];
		tintColors = [for (i in 0...4) new GorefieldColor(FlxColor.WHITE)];
		forcedBot = false;
		fixedZoomSprites = [];
		gameShaders = [];

		// la chispa del escenario (splashSkin): "default" es la del motor, no la de Psych
		if (PlayState.SONG.splashSkin == null || PlayState.SONG.splashSkin.length < 1) PlayState.SONG.splashSkin = DEFAULT_SPLASH;
		play.songCard = false; // el rotulo es el del mod (intro_title_cards.hx)
		play.skipArrowStartTween = true; // Gorefield quitaba la entrada de las flechas (__doAnimation = false)
		play.pauseMenuFactory = function() return new GorefieldPauseSubState();
		GameOverSubstate.custom = new GorefieldGameOver();
	}

	/** El game over de Cat Patella, para las canciones que no traen el suyo y a las que se lo ha puesto el usuario (Mew4Mew Cutie y Atrocity, 27/12/2026). */
	public static function sansfieldGameOver()
	{
		GameOverSubstate.characterName = 'cat-patella-bf-black';
		GameOverSubstate.deathSoundName = '';
		GameOverSubstate.loopSoundName = 'gorefield/gameover_sansfield_loop';
		GameOverSubstate.endSoundName = 'gorefield/gameover_sansfield_end';
		var death:GorefieldGameOver = new GorefieldGameOver();
		death.musicBpm = 148;
		GameOverSubstate.custom = death;
	}

	override function createPost()
	{
		super.createPost();
		// game over: los personajes de Gorefield traen sus animaciones de muerte (gameOverChar = el mismo)
		if (boyfriend.hasAnimation('firstDeath')) GameOverSubstate.characterName = boyfriend.curCharacter;
		GameOverSubstate.deathSoundName = ''; // lo toca GorefieldGameOver (para saber cuando acaba)
		GameOverSubstate.loopSoundName = gameOverMusic;
		GameOverSubstate.endSoundName = gameOverEnd;
		var custom:GorefieldGameOver = cast GameOverSubstate.custom;
		if (custom != null) custom.musicBpm = gameOverBpm;

		setupNotes();
		if (!CodenameFeel.old)
		{
			feel = new CodenameFeel(play, RULES);
			ownClock();
		}
		hud = new GorefieldHUD(play, healthBarColor);
		extraNotes = ExtraSingers.load(songName);
		singers = new ExtraSingers();
		if (!CodenameFeel.old) singers.repeats = function(char:Character) return true;
		loadTitleCard();

		// stage_cammovement.hx: la camara empieza en el personaje de la strumline enfocada, 100 px mas arriba
		updateCamera();
		camFollow.y -= 100;
		camGame.snapToTarget();
	}

	/** Los carteles de acierto, por delante de lo que ya haya en el escenario; `x` e `y`, lo que su guion corre el comboGroup del motor. */
	function addRatings(x:Float = 0, y:Float = 0)
	{
		if (CodenameFeel.old) return;
		ratings = new CodenameRatings(play, 'gorefield/score/');
		ratings.x += x;
		ratings.y += y;
		add(ratings);
	}

	/** Un cantante extra (strumline oculta de Codename) en la strumline `line`, con las notas `name` de extra-singers.json. */
	function addLineSinger(line:Int, char:Character, name:String)
	{
		if (char == null) return;
		lineChars.set(line, char);
		singers.add(char, extraNotes.get(name), '', char != gf); // a la GF de Psych ya la hace bailar PlayState
	}

	// ------------------------------------------------------------------ notas
	function setupNotes()
	{
		var shift:Float = CodenameFeel.old || ClientPrefs.data.middleScroll ? 0 : CodenameFeel.STRUM_SHIFT;
		for (group in [play.playerStrums, play.opponentStrums])
			for (strum in group.members)
			{
				strum.useRGBShader = false; // la piel del mod ya trae sus colores
				strum.rgbShader.enabled = false;
				strum.x += shift;
			}
		var splashAlpha:Float = CodenameFeel.splashAlpha();
		for (note in play.unspawnNotes)
		{
			if (note.rgbShader != null) note.rgbShader.enabled = false;
			if (note.mustPress) note.noteSplashData.a = Math.min(note.noteSplashData.a, splashAlpha);
			if (note.noteType == null || note.noteType.length == 0) continue;
			var skin:String = TYPE_SKINS.get(note.noteType);
			switch (note.noteType)
			{
				case 'Blue Note' | 'Orange Note':
					note.extraData.set('gorefield', note.noteType == 'Blue Note' ? 'blue' : 'orange');
					if (!note.isSustainNote && skin != null) setTypeSkin(note, skin);
					if (note.noteType == 'Blue Note')
					{
						note.ignoreNote = true; // ni el bot ni el rival la tocan; dejarla pasar no es fallo
						if (note.mustPress)
						{
							note.blockHit = true; // la pulsacion la mira checkBluePresses
							if (!note.isSustainNote) note.lateHitMult = BLUE_LATE_MULT;
						}
					}
					else if (note.mustPress && !note.isSustainNote)
					{
						note.earlyHitMult *= ORANGE_WINDOW_MULT;
						note.lateHitMult *= ORANGE_WINDOW_MULT;
					}
					if (note.mustPress) note.noteSplashData.disabled = true;
				default:
					if (skin != null) note.texture = skin; // Guitar Note: piel entera (tambien las largas)
			}
		}
	}

	/** Punta de una nota con la imagen de su tipo, centrada en la flecha (las de Blue/Orange son algo mas grandes). */
	function setTypeSkin(note:Note, skin:String)
	{
		var w:Float = note.width;
		var h:Float = note.height;
		note.texture = skin;
		note.offsetX += (w - note.width) / 2;
		note.offsetY += (h - note.height) / 2;
	}

	inline function kindOf(note:Note):String
		return note.extraData.exists('gorefield') ? note.extraData.get('gorefield') : null;

	/** -0.25 (por specialDamageMult) y el sonido de Sansfield (Blue tocada u Orange perdida). */
	function specialDamage()
	{
		play.health -= SPECIAL_DAMAGE * specialDamageMult * play.healthLoss;
		FlxG.sound.play(Paths.sound(SPECIAL_SOUND));
	}

	/**
	 * Pulsaciones sobre notas Blue (Psych no las deja tocar): como en Codename, la pulsacion se la lleva la nota mas
	 * temprana del carril que se pueda tocar; si es una Blue, se toca. `laneHit`: Psych ya toco otra con esa pulsacion.
	 */
	function checkBluePresses()
	{
		if (play.cpuControlled || play.paused || !play.generatedMusic || play.endingSong || play.inCutscene || !play.startedCountdown) return;
		var controls:Controls = Controls.instance;
		for (lane in 0...4)
		{
			if (laneHit[lane] || !controls.justPressed(NOTE_KEYS[lane]) || play.strumsBlocked[lane] == true) continue;
			var first:Note = null;
			for (note in play.notes.members)
			{
				if (note == null || !note.alive || !note.mustPress || note.isSustainNote || note.noteData != lane) continue;
				if (!note.canBeHit || note.wasGoodHit || note.tooLate) continue;
				if (first == null || note.strumTime < first.strumTime) first = note;
			}
			if (first != null && kindOf(first) == 'blue') blueHit(first);
		}
	}

	function blueHit(note:Note)
	{
		note.wasGoodHit = true;
		if (!note.noAnimation && boyfriend != null)
		{
			boyfriend.playAnim(SING_DIRS[note.noteData % 4] + note.animSuffix, true);
			boyfriend.holdTimer = 0;
		}
		if (!play.badNoteTouched(note)) specialDamage(); // carta roja: no hace nada
		play.invalidateNote(note);
	}

	/** Orange que ya no se puede tocar: -0.25 y desaparece (antes de que Psych la cuente como fallo). */
	function checkOrangeMisses()
	{
		var missed:Array<Note> = null;
		for (note in play.notes.members)
		{
			if (note == null || !note.alive || !note.mustPress || note.isSustainNote || note.wasGoodHit || kindOf(note) != 'orange') continue;
			// en el mod se puede tocar hasta los 125 ms, pero no se da por perdida hasta los 250
			if (Conductor.songPosition - note.strumTime <= (feel != null ? Conductor.safeZoneOffset - ORANGE_MARGIN : Conductor.safeZoneOffset * note.lateHitMult)) continue;
			if (missed == null) missed = [];
			missed.push(note);
		}
		if (missed == null) return;
		for (note in missed)
		{
			var pieces:Array<Note> = note.tail.copy(); // la nota larga se va con ella (sin contar fallos)
			if (!play.spareMiss()) specialDamage();
			play.invalidateNote(note);
			for (piece in pieces)
			{
				if (piece == null || !piece.exists || piece.wasGoodHit) continue;
				if (play.notes.members.contains(piece)) play.invalidateNote(piece);
				else
				{
					piece.ignoreNote = true; // aun sin salir: que pase sin contar
					piece.visible = false;
				}
			}
		}
	}

	/** song_mechanic.hx: flechas del jugador naranjas/azules cuando se acerca una de esas notas. */
	function updateStrumTint(elapsed:Float)
	{
		if (!strumTint) return;
		var targets:Array<FlxColor> = [FlxColor.WHITE, FlxColor.WHITE, FlxColor.WHITE, FlxColor.WHITE];
		var pos:Float = Conductor.songPosition;
		for (note in play.notes.members)
		{
			if (note == null || !note.alive || !note.mustPress) continue;
			var kind:String = kindOf(note);
			if (kind == null || note.strumTime > pos + TINT_AHEAD) continue;
			if (note.strumTime < pos - (kind == 'orange' ? TINT_BEHIND_ORANGE : TINT_BEHIND_BLUE)) continue;
			var lane:Int = note.noteData % 4;
			if (targets[lane] == FlxColor.WHITE) targets[lane] = kind == 'orange' ? TINT_ORANGE : TINT_BLUE;
		}
		// FlxColor.interpolate(color, objetivo, 1/14) cada fotograma (a 60 FPS)
		var ratio:Float = 1 - Math.pow(1 - 1 / 14, elapsed * 60);
		for (i => strum in play.playerStrums.members)
		{
			if (strum == null || i > 3) continue;
			tintColors[i].lerpTo(targets[i], ratio);
			strum.color = tintColors[i].color;
		}
	}

	override function goodNoteHit(note:Note)
	{
		// sin super: en Gorefield las notas no activan el zoom de Psych (onNoteHit: enableCamZooming = false)
		if (!note.isSustainNote) laneHit[note.noteData % 4] = true;
		var kind:String = kindOf(note);
		if (ratings != null && kind != 'blue') ratings.pop(note);
		if (kind == null || note.isSustainNote) return;
		// sin brillo en la flecha (strumGlowCancelled)
		var strum:StrumNote = play.playerStrums.members[note.noteData % 4];
		if (strum != null)
		{
			strum.playAnim(play.cpuControlled ? 'static' : 'pressed', true);
			strum.resetAnim = 0;
		}
		// una Blue solo llega aqui si alguien llama a goodNoteHit a mano (el probador con -Hit "Blue Note")
		if (kind == 'blue') specialDamage();
	}

	override function opponentNoteHit(note:Note)
	{
		if (feel != null) feel.rivalGlow(note);
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (feel != null) feel.keepWindow();
		play.camZooming = false; // el zoom es de esta clase (stage_camzooming.hx)
		runSteps();
		updateZoom(elapsed);
		checkBluePresses();
		checkOrangeMisses();
		updateStrumTint(elapsed);
		if (singers != null)
		{
			// una animacion de "Play Animation" no impide cantar (en Codename las notas la cortan)
			var pos:Float = Conductor.songPosition;
			for (singer in singers.singers)
				if (singer.char != null && singer.next < singer.notes.length && singer.notes[singer.next].time <= pos)
				{
					singer.char.specialAnim = false;
					play.vocals.volume = 1; // unmuteVocals: la voz va en una sola pista, y tras un fallo del jugador seguia callada
				}
			singers.update();
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		play.camZooming = false;
		for (i in 0...4) laneHit[i] = false;
		for (spr in fixedZoomSprites)
			if (spr != null && spr.exists)
			{
				var zoom:Float = spr.camera != null ? spr.camera.zoom : camGame.zoom;
				spr.scale.set(1 / zoom, 1 / zoom);
			}
		if (hud != null) hud.update(elapsed);
	}

	override function beatHit()
	{
		if (singers != null) singers.beatHit(curBeat);
		if (feel == null) return;
		var chars:Array<Character> = [dad, boyfriend];
		if (gf != null) chars.push(gf);
		if (singers != null) for (singer in singers.singers) if (!chars.contains(singer.char)) chars.push(singer.char);
		feel.beat(chars);
	}

	override function updateBops() {} // los bops van en runSteps (beatHit de stage_camzooming.hx)

	/** Empezando a mitad, PlayState repasa los pasos saltados por aqui; tocando, van en update. */
	override function stepHit() if (play.replaying) runSteps();

	/** Cada paso, pulso y compas una vez (Codename: stepHit, beatHit, measureHit). */
	function runSteps()
	{
		if (!play.startedCountdown || play.waitingSong()) return;
		var step:Int = play.replaying ? curStep : play.curStep;
		while (lastStep < step)
		{
			lastStep++;
			if (lastStep < 0) continue;
			stepEvent(lastStep);
			if (lastStep % 4 != 0) continue;
			var beat:Int = Std.int(lastStep / 4);
			gorefieldBop(beat);
			beatEvent(beat);
			if (lastStep % 16 == 0) measureEvent(Std.int(lastStep / 16));
		}
	}

	function stepEvent(step:Int) {}
	function beatEvent(beat:Int) {}
	function measureEvent(measure:Int) {}

	/** beatHit de stage_camzooming.hx. */
	function gorefieldBop(beat:Int)
	{
		if (!ClientPrefs.data.camZooms || !lerpCam || camGame.zoom >= maxBopZoom || bopBeats <= 0 || beat % bopBeats != 0) return;
		camGame.zoom += 0.015 * bopPower;
		camHUD.zoom += (hudBeatGame ? 0.015 : (canHudBeat ? 0.03 : 0)) * bopPower;
	}

	/** lerp de Codename: proporcion por fotograma a 60 FPS, corregida por el tiempo real. */
	static inline function fpsLerp(from:Float, to:Float, ratio:Float, elapsed:Float):Float
		return from + (to - from) * Math.min(1, ratio * 60 * elapsed);

	function lineZoom(line:Int):Float
	{
		if (forceDefaultCamZoom) return defaultCamZoom;
		return switch (line)
		{
			case 0: strumLineDadZoom;
			case 1: strumLineBfZoom;
			case 2: strumLineGfZoom;
			default: defaultCamZoom;
		}
	}

	/** update de stage_camzooming.hx. */
	function updateZoom(elapsed:Float)
	{
		if (!lerpCam) return;
		camHUD.zoom = fpsLerp(camHUD.zoom, defaultHudZoom * camZoomMult, 0.05, elapsed);
		if (zoomDisabled) return;
		var target:Float = lineZoom(cameraTarget);
		camGame.zoom = fpsLerp(camGame.zoom, target == -1 ? defaultCamZoom : target, 0.05, elapsed);
	}

	// ------------------------------------------------------------------ camara
	/** cameraOffset de Codename que cambian los scripts (dad.cameraOffset.y += 90...). */
	function camOffsetOf(char:Character):FlxPoint
	{
		var point:FlxPoint = charCamOffsets.get(char);
		if (point == null)
		{
			point = FlxPoint.get();
			charCamOffsets.set(char, point);
		}
		return point;
	}

	function moveCamOffset(char:Character, x:Float, y:Float)
	{
		if (char != null) camOffsetOf(char).add(x, y);
	}

	/** onCameraMove de stage_cammovement.hx. */
	override function updateCamera()
	{
		if (!camFollowChars || cameraFrozen || cameraTarget < 0) return;
		var char:Character = charOfLine(cameraTarget);
		if (char == null) return;
		var pos:FlxPoint = codenameCamPos(char);
		var extra:FlxPoint = camOffsetOf(char);
		var x:Float = pos.x + extra.x + focusOffset.x;
		var y:Float = pos.y + extra.y + focusOffset.y;
		pos.put();
		switch (char.getAnimationName())
		{
			case 'singLEFT': x -= camMoveOffset;
			case 'singDOWN': y += camMoveOffset;
			case 'singUP': y -= camMoveOffset;
			case 'singRIGHT': x += camMoveOffset;
		}
		camFollow.setPosition(x, y);
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName.startsWith(eventPrefix))
		{
			var params:Array<Dynamic> = CodenameStage.parseParams(value1);
			if (params == null) params = [];
			if (gorefieldEvent(eventName.substr(eventPrefix.length), params, strumTime)) return;
		}
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName == 'Change Character') characterChanged();
	}

	/** Eventos de data/events/ del mod. true = ya hecho (no pasa a CodenameStage). */
	function gorefieldEvent(name:String, params:Array<Dynamic>, strumTime:Float):Bool
	{
		switch (name)
		{
			case 'Camera Bop': // [pulsos, fuerza]: camZoomingInterval / camZoomingStrength
				bopBeats = Std.int(CodenameStage.num(params[0], 4));
				bopPower = CodenameStage.num(params[1], 1);

			case 'Camera Flash': // [color, segundos, camara]
				if (ClientPrefs.data.flashing)
					cameraByName(params[2]).flash(colorOf(params[0]), CodenameStage.num(params[1], 1), null, true);

			case 'Change Stage Zoom': // [defecto?, jugador?, rival?, GF?, zoom]
				var zoom:Float = CodenameStage.num(params[4], 1);
				if (params[0] == true) play.defaultCamZoom = zoom;
				if (params[1] == true) strumLineBfZoom = zoom * strumLineBfMult;
				if (params[2] == true) strumLineDadZoom = zoom * strumLineDadMult;
				if (params[3] == true) strumLineGfZoom = zoom * strumLineGfMult;

			case 'Change Scroll Speed': // [tween?, velocidad, pasos, ease, tipo]
				changeScrollSpeed(params);

			case 'Change Strum Skin': // [piel, pixel?]
				changeStrumSkin(Std.string(params[0]), params[1] == true);

			case 'Change MaxCamZoom':
				maxBopZoom = CodenameStage.num(params[0], 1.35);

			case 'Change Character': // solo llegan los de strumlines extra (los de BF y el rival ya son el de Psych)
				changeLineCharacter(Std.int(CodenameStage.num(params[0])), Std.string(params[1]));

			default:
				return false;
		}
		return true;
	}

	function cameraByName(name:Dynamic):FlxCamera
	{
		return switch (Std.string(name))
		{
			case 'camHUD': camHUD;
			case 'camOther': camOther;
			default: camGame;
		}
	}

	static function colorOf(value:Dynamic):FlxColor
	{
		if (value == null) return FlxColor.WHITE;
		if (Std.isOfType(value, String))
		{
			var parsed:Null<FlxColor> = FlxColor.fromString(value);
			return parsed != null ? parsed : FlxColor.WHITE;
		}
		return Std.int(value);
	}

	/** "Change Scroll Speed" de Gorefield: velocidad absoluta (aqui por la de las opciones si es multiplicativa). */
	function changeScrollSpeed(params:Array<Dynamic>)
	{
		if (play.songSpeedType == 'constant') return;
		if (speedTweenG != null) speedTweenG.cancel();
		speedTweenG = null;
		var speed:Float = CodenameStage.num(params[1], 1) * ClientPrefs.getGameplaySetting('scrollspeed');
		if (params[0] == false) play.songSpeed = speed;
		else
			speedTweenG = FlxTween.num(play.songSpeed, speed, stepTime(params[2]), {ease: CodenameStage.easeOf(params[3], params[4])},
				function(v:Float) play.songSpeed = v);
	}

	/** Imagen de una piel de flechas del mod ("gorefield" = default; "Guitar Note" -> gorefield/notes/guitar-note). */
	static function strumSkinPath(name:String):String
	{
		if (name == 'gorefield') name = 'default';
		var slug:String = ~/[^a-z0-9]+/g.replace(name.toLowerCase(), '-');
		return 'gorefield/notes/' + slug;
	}

	/** "Change Strum Skin": las flechas de todas las strumlines (las notas siguen con la suya). */
	function changeStrumSkin(name:String, pixel:Bool)
	{
		if (pixel)
		{
			trace('Gorefield: piel pixel "$name" sin portar');
			return;
		}
		var path:String = strumSkinPath(name);
		if (!Paths.fileExists('images/$path.png', openfl.utils.AssetType.IMAGE))
		{
			trace('Gorefield: no existe la piel $path');
			return;
		}
		for (group in [play.playerStrums, play.opponentStrums])
			for (strum in group.members)
				if (strum != null) strum.texture = path;
	}

	/**
	 * "Change Character" de una strumline extra (Codename): personaje nuevo en el sitio del viejo (misma posicion de
	 * escenario), en su lugar de la lista y con sus notas. Para BF y el rival el conversor ya usa el de Psych.
	 */
	function changeLineCharacter(line:Int, name:String)
	{
		var old:Character = lineChars.get(line);
		if (old == null || old.curCharacter == name) return;
		var char:Character = new Character(old.x - old.positionArray[0], old.y - old.positionArray[1], name, old.isPlayer);
		char.x += char.positionArray[0];
		char.y += char.positionArray[1];
		char.scrollFactor.copyFrom(old.scrollFactor);
		char.visible = old.visible;
		char.alpha = old.alpha;
		var parent:FlxSpriteGroup = old == gf ? gfGroup : null;
		if (parent != null) parent.add(char);
		else
		{
			var index:Int = members.indexOf(old);
			if (index >= 0) insert(index, char);
			else add(char);
		}
		old.visible = false;
		lineChars.set(line, char);
		if (singers != null)
			for (singer in singers.singers)
				if (singer.char == old) singer.char = char;
	}

	/** Tras el "Change Character" de Psych: iconos y personaje del game over. */
	function characterChanged()
	{
		if (hud != null) hud.reloadIcons();
		if (boyfriend.hasAnimation('firstDeath')) GameOverSubstate.characterName = boyfriend.curCharacter;
	}

	// ------------------------------------------------------------------ util_shit.hx
	/** tweenHUD: flechas (y con ellas sus notas) y barra de vida a esa transparencia. */
	function tweenHUD(alpha:Float, time:Float)
	{
		tweenStrums(play.playerStrums, alpha, time);
		tweenStrums(play.opponentStrums, alpha, time);
		if (hud != null) hud.tweenAlpha(alpha, time);
	}

	function tweenStrums(group:FlxTypedGroup<StrumNote>, alpha:Float, time:Float)
	{
		for (strum in group.members)
			if (strum != null) FlxTween.tween(strum, {alpha: alpha}, time);
	}

	/** Botplay forzado un rato (Mondaylovania: player.cpu = true). Sin el rotulo BOTPLAY si el jugador no lo tenia. */
	function forceBotplay(on:Bool)
	{
		if (on)
		{
			if (play.cpuControlled) return; // ya estaba (botplay de las opciones o el probador)
			forcedBot = true;
			play.cpuControlled = true;
			if (play.botplayTxt != null) play.botplayTxt.kill();
		}
		else if (forcedBot)
		{
			forcedBot = false;
			play.cpuControlled = false;
			if (play.botplayTxt != null) play.botplayTxt.revive();
			for (strum in play.playerStrums.members)
				if (strum != null)
				{
					strum.playAnim('static');
					strum.resetAnim = 0;
				}
		}
	}

	// ------------------------------------------------------------------ sprites del escenario
	function stageSprite(image:String, x:Float, y:Float, scroll:Float = 1):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(image));
		spr.scrollFactor.set(scroll, scroll);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	/** <solid> de Codename: un pixel escalado al tamano. */
	function solid(x:Float, y:Float, width:Float, height:Float, color:FlxColor, scroll:Float = 1):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).makeGraphic(1, 1, color);
		spr.scale.set(width, height);
		spr.updateHitbox();
		spr.scrollFactor.set(scroll, scroll);
		return spr;
	}

	/**
	 * zoomFactor = 0 de Codename: el sprite (con scrollFactor 0 y del tamano de la pantalla) no se acerca ni se aleja con
	 * la camara. Se le pone la escala inversa al zoom en cada fotograma (escala desde su centro = el de la pantalla).
	 */
	function keepScreenSize(spr:FlxSprite)
	{
		if (!fixedZoomSprites.contains(spr)) fixedZoomSprites.push(spr);
	}

	/** FlxG.game.addShader del mod (Mondaylovania): filtros sobre todo el juego. Se quitan en destroy(). */
	function setGameShaders(shaders:Array<ErrorHandledRuntimeShader>)
	{
		gameShaders = shaders != null ? [for (s in shaders) if (s != null) s] : [];
		var filters:Array<BitmapFilter> = [for (s in gameShaders) new ShaderFilter(s)];
		FlxG.game.filters = filters.length > 0 ? filters : null;
	}

	// ------------------------------------------------------------------ rotulo (intro_title_cards.hx)
	function loadTitleCard()
	{
		var path:String = 'data/$songName/intro-title-card.json';
		if (!Paths.fileExists(path, openfl.utils.AssetType.TEXT)) return;
		titleData = try haxe.Json.parse(Paths.getTextFromFile(path)) catch (e:Dynamic) null;
		if (titleData == null || titleData.image == null) return;

		titleCam = new FlxCamera();
		titleCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(titleCam, false);

		titleCard = new FlxSprite().loadGraphic(Paths.image(titleData.image));
		titleCard.antialiasing = ClientPrefs.data.antialiasing;
		titleCard.cameras = [titleCam];
		titleCard.scrollFactor.set();
		titleCard.screenCenter();
		var offset:Array<Dynamic> = titleData.offset;
		if (offset != null)
		{
			titleCard.x += offset[0];
			titleCard.y += offset[1];
		}
		titleY = titleCard.y;
		titleCard.alpha = titleData.changeAlpha != false ? 0 : 1;
		if (titleData.slideUp == true) titleCard.y += 350;
		else if (titleData.slideDown == true) titleCard.y -= 600;
		add(titleCard);
	}

	/** onSongStart: entra en 1 s (0.5 sin deslizar) tras startDelay y se va a los 2.5 s (duration). */
	override function startSong()
	{
		if (titleCard == null) return;
		var slide:Bool = titleData.slideUp == true || titleData.slideDown == true;
		var delay:Float = titleData.startDelay != null ? titleData.startDelay : 0;
		var sixth:Float = (titleData.duration != null ? titleData.duration : 2.5) / 5;
		var changeAlpha:Bool = titleData.changeAlpha != false;
		FlxTween.tween(titleCard, {alpha: 1, y: titleY}, slide ? 1 : 0.5, {startDelay: delay, ease: FlxEase.cubeInOut});
		var endY:Float = titleY + (titleData.slideUp == true ? 400 : (titleData.slideDown == true ? -600 : 0));
		FlxTween.tween(titleCard, {alpha: changeAlpha ? 0 : 1, y: endY}, sixth * (slide ? 3 : 1), {
			startDelay: delay + 0.5 + sixth * 4,
			ease: FlxEase.cubeInOut,
			onComplete: function(_) removeTitleCard()
		});
	}

	function removeTitleCard()
	{
		if (titleCard != null)
		{
			remove(titleCard, true);
			titleCard.destroy();
			titleCard = null;
		}
		if (titleCam != null && FlxG.cameras.list.contains(titleCam)) FlxG.cameras.remove(titleCam);
		titleCam = null;
	}

	override function destroy()
	{
		if (gameShaders != null && gameShaders.length > 0) FlxG.game.filters = null;
		gameShaders = null;
		if (charCamOffsets != null) for (point in charCamOffsets) point.put();
		charCamOffsets = null;
		if (hud != null) hud.destroy();
		super.destroy();
	}
}

/**
 * FlxInterpolateColor de Codename (lo usa Gorefield para teñir poco a poco): componentes en coma flotante, para que el
 * color llegue de verdad al objetivo (con enteros se quedaba a un paso).
 */
class GorefieldColor
{
	public var color(get, never):FlxColor;
	var r:Float;
	var g:Float;
	var b:Float;
	var a:Float;

	public function new(start:FlxColor)
	{
		r = start.redFloat;
		g = start.greenFloat;
		b = start.blueFloat;
		a = start.alphaFloat;
	}

	function get_color():FlxColor
		return FlxColor.fromRGBFloat(r, g, b, a);

	public function lerpTo(target:FlxColor, ratio:Float)
	{
		r += (target.redFloat - r) * ratio;
		g += (target.greenFloat - g) * ratio;
		b += (target.blueFloat - b) * ratio;
		a += (target.alphaFloat - a) * ratio;
	}

	/** fpsLerpTo del mod: `ratio` por fotograma a 60 FPS. */
	public function fpsLerpTo(target:FlxColor, ratio:Float, elapsed:Float)
		lerpTo(target, Math.min(1, ratio * 60 * elapsed));
}

/**
 * Game over de Gorefield (data/states/GameOverSubstate.hx y songs/stage_gameovers.hx del mod), 17/11/2026:
 *  - Quita los filtros y efectos de todas las camaras (los de FlxG.game se quedan, como en el mod).
 *  - Camara fija por personaje (data/gorefield/gameover.json, de tools/ports/gorefield.py): x/y del personaje (sin el
 *    x/y de su JSON, como en Codename) + `camera`, y el zoom va hacia `zoom` (5 % a 60 FPS). Con `snap` salta alli.
 *  - Su sonido (`sound`, sounds/) al morir; la musica del escenario empieza cuando acaba el sonido o la animacion
 *    firstDeath, y deathLoop vuelve a empezar en cada pulso de esa musica (su .ini: `musicBpm`).
 *  - El minijuego que el mod abria tras tres muertes no esta (Psych: reintentar o salir, como siempre).
 */
@:access(substates.GameOverSubstate)
class GorefieldGameOver extends GameOverCustom
{
	static var config:Map<String, Dynamic>;

	public var musicBpm:Float = 100;
	var zoom:Float = 1;
	var lossDone:Bool = false;
	var started:Bool = false;
	var lastBeat:Int = -1;

	static function loadConfig()
	{
		if (config != null) return;
		config = new Map();
		var path:String = 'data/gorefield/gameover.json';
		if (!Paths.fileExists(path, openfl.utils.AssetType.TEXT)) return;
		var json:Dynamic = haxe.Json.parse(Paths.getTextFromFile(path));
		for (key in Reflect.fields(json)) config.set(key, Reflect.field(json, key));
	}

	override function create()
	{
		autoLoop = false;
		for (cam in FlxG.cameras.list)
		{
			cam.filters = null;
			cam.stopFX();
		}
		loadConfig();
		var bf:Character = sub.boyfriend;
		bf.visible = true;
		bf.alpha = 1;
		var data:Dynamic = config.get(bf.curCharacter);
		var sound:String = null;
		if (data != null)
		{
			if (data.zoom != null) zoom = data.zoom;
			var cam:Array<Dynamic> = data.camera;
			if (cam != null)
			{
				sub.camFollow.setPosition(bf.x - bf.positionArray[0] + cam[0], bf.y - bf.positionArray[1] + cam[1]);
				if (data.snap == true) FlxG.camera.snapToTarget();
			}
			if (data.sound != null) sound = data.sound;
		}
		if (sound != null && sound.length > 0)
			FlxG.sound.play(Paths.sound(sound), 1, false, null, true, function() lossDone = true);
		else lossDone = true;
	}

	override function update(elapsed:Float)
	{
		FlxG.camera.zoom += (zoom - FlxG.camera.zoom) * Math.min(1, 0.05 * 60 * elapsed);
		if (sub.isEnding) return;
		var bf:Character = sub.boyfriend;
		if (!started && (lossDone || (bf.getAnimationName() == 'firstDeath' && bf.isAnimationFinished())))
		{
			started = true;
			sub.startDeathLoop(1);
			lastBeat = 0;
		}
		if (!started || FlxG.sound.music == null || !FlxG.sound.music.playing || musicBpm <= 0) return;
		var beat:Int = Math.floor(FlxG.sound.music.time / (60000 / musicBpm));
		if (beat != lastBeat)
		{
			lastBeat = beat;
			if (bf.hasAnimation('deathLoop')) bf.playAnim('deathLoop', true);
		}
	}
}
