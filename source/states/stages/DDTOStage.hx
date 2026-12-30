package states.stages;

import states.stages.objects.HitPopup;
import flixel.addons.display.FlxBackdrop;
import openfl.filters.ShaderFilter;
import shaders.DDTOBloomShader;
import shaders.DDTOPixelShader;
import shaders.DDTOColorMaskShader;
import substates.GameOverSubstate;
import states.stages.objects.ArrowEraser;
import states.stages.objects.DDTOHUD;
import states.stages.objects.GhostNotes;
import states.stages.objects.Gloom;
import objects.Note;
import backend.ArrowMods;

/**
 * Doki Doki Takeover Plus (motor propio derivado de Kade; su PlayState.hx en https://github.com/Team-TBD-Studio/Doki-Doki-Takeover).
 * Escenarios (tools/ports/ddto.py):
 *  - "ddto-school" (school): High School Conflict, Your Reality y Poems n' Thorns (con las chicas de fondo).
 *  - "ddto-school-evil" (schoolEvilEX): Your Demise, con sus dos versiones del escenario (evilswap) por paso.
 *  - "ddto-festival" (dokifestival): Beathoven, It's Complicated y Crucify. El festival de noche: personajes oscurecidos
 *    (0x828282), las Dokis que no cantan bailando al fondo, mesas y luces delante, y el bloom del mod en la camara.
 *  - "ddto-glitcher" (dokiglitcher): Glitcher (Monika Mix). El festival que pasa al colegio pixel (gopixel) y vuelve
 *    (becomefumo) por paso, con el pixelado del mod antes de cada cambio: fondo, flechas (las de las secciones
 *    "noteSwap" ya vienen pixel), calificaciones, fuentes del HUD y zoom; los personajes, por "Change Character".
 *  - "ddto-epiphany" (clubroomevil): Epiphany y Epiphany (Lyrics). Monika grande en la sala del vacio: el fondo en la
 *    camara del juego (con bloom) y Monika, la mesa, las luces y el popup de "borrar" en una segunda camara encima
 *    (camGame2 del mod); zooms, corazones, popup y final por pulso; la letra en pantalla en la version con letra; su
 *    game over (muere Monika, donde esta) con el susto del 5 % al tocar una markov.
 * Comun a todas:
 *  - Camara del mod (moveCameraSection + moveCamera): en cada paso mira a quien canta la seccion, con los puntos
 *    propios de cada personaje y escenario, o al centro si la seccion lleva "centeredcamera". Golpe de zoom extra en
 *    cada pulso de las secciones "milfZoom".
 *  - Vida como el mod: Sick +0,1, Good +0,04, Bad -0,06, Shit -0,1 (las notas largas no dan), fallo -0,04.
 *  - Notas markov ("DDTO Markov"): tocarlas mata; el bot no las toca, dejarlas pasar no cuenta como fallo y su
 *    ventana es mas estrecha (lateHitMult 0,3, earlyHitMult 0,2), como Note.hx del mod.
 *  - HUD del mod (DDTOHUD): barra, puntuacion, iconos de tres caras, rotulo de la cancion y barra de tiempo.
 *  - Su pausa (DDTOPauseSubState): dibujo de la cancion, logo, musica disco y opciones en Riffic.
 * De la casa (W4, 23/12/2026): en Your Demise, Monika borra una de tus flechas 8 s (ArrowEraser); en Crucify, una de cada tres notas se
 * vuelve transparente a mitad de camino (GhostNotes) y pulsar sin nota quita vida (`ghostTap`). Desde el 24/12, Crucify tiene ademas cuatro
 * tramos en penumbra (Gloom): se va la luz y desaparecen las chicas del fondo.
 * Diferencias a proposito: sin dialogos (solo de historia), sin cuenta atras (el juego no la tiene), sin el huevo de
 * pascua de O+P (fondo viejo) ni los disfraces.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class DDTOStage extends BaseStage
{
	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var stageName:String;
	var songId:String;
	var meta:Dynamic;
	var hud:DDTOHUD;
	var pixel:Bool;
	var lastStep:Int;
	var metaOutTimer:FlxTimer;
	/** Las flechas de Glitcher (Monika Mix); null en las demas canciones de DDTO. */
	var glitcherMods:ArrowMods;
	/** Your Demise: [segundo, carril] de las flechas que borra Monika, cada una al empezar un turno del jugador. */
	static final ERASED:Array<Array<Float>> = [[32.2, 1], [50.9, 3], [74.9, 0], [96.2, 2], [107.2, 1], [128.2, 3], [149.9, 0]];
	var eraser:ArrowEraser;
	/** Crucify: lo que quita pulsar sin nota (la barra entera es 2). */
	static inline final EMPTY_PRESS:Float = 0.05;
	var ghosts:GhostNotes;
	var gloom:Gloom;
	/** Los tramos en penumbra de Crucify, en segundos: frases enteras (200 BPM, un compas son 1,2 s). */
	static final GLOOM:Array<Array<Float>> = [[28.8, 38.4], [57.6, 67.2], [105.6, 115.2], [153.6, 163.2]];

	// school
	var bgGirls:FlxSprite;
	var girlsDanceDir:Bool;
	// schoolEvilEX
	var stageVER:Int;
	var space:FlxBackdrop;
	var evilBG:BGSprite;
	var finaleBG:BGSprite;
	var stageFront:BGSprite;
	var treeLeaves:BGSprite;
	var redStatic:FlxSprite;
	var blackScreen:FlxSprite;
	// festival / glitcher
	var festival:Bool;
	var pixelMode:Bool;
	var festivalSprites:Array<FlxSprite>;
	var schoolSprites:Array<FlxSprite>;
	var bgDokis:FlxSpriteGroup;
	var deskFront:BGSprite;
	var lightsFront:BGSprite;
	var bloom:DDTOBloomShader;
	var glitchy:DDTOPixelShader;
	var metaSteps:Array<Int>;
	// epiphany (clubroomevil)
	var epiphany:Bool;
	var lyricsVersion:Bool;
	var camGame2:FlxCamera;
	var fancyClouds:FlxBackdrop;
	var windowLight:BGSprite;
	var lightsTop:BGSprite;
	var dokiBackdrop:FlxBackdrop;
	var popup:FlxSprite;
	var floatA:Float;
	var floatB:Float;
	var lyricsText:FlxText;
	var lyricData:Array<Array<Dynamic>>;
	public var crashDeath:Bool;
	var deathSound:String;

	override function create()
	{
		stageName = PlayState.curStage;
		songId = Paths.formatToSongPath(PlayState.SONG.song);
		pixel = PlayState.isPixelStage;
		lastStep = -1;
		replaySteps = true;
		stageVER = 0;
		girlsDanceDir = false;
		festival = pixelMode = epiphany = lyricsVersion = crashDeath = false;
		meta = {name: PlayState.SONG.song, artist: '', icon: 'ddto-pen'};
		var path:String = 'data/$songId/ddto.json';
		if (Paths.fileExists(path, TEXT)) meta = haxe.Json.parse(Paths.getTextFromFile(path));
		metaSteps = meta.metaSteps;

		switch (stageName)
		{
			case 'ddto-school': buildSchool();
			case 'ddto-school-evil': buildSchoolEvil();
			case 'ddto-festival': buildFestival(false);
			case 'ddto-glitcher': buildFestival(true);
			case 'ddto-epiphany': buildEpiphany();
		}
	}

	// ------------------------------------------------------------------ escenarios
	/** case 'school' de PlayState.hx: todo pixel a x6 (311 px de ancho). */
	function buildSchool()
	{
		var bgSky = pixelSprite('ddto/weeb/weebSky', 0, 0, 0.1, 0.1);
		var widShit:Int = Std.int(bgSky.width * 6);
		var reposition:Float = -200;
		var bgSchool = pixelSprite('ddto/weeb/weebSchool', reposition, 0, 0.6, 0.9);
		var bgStreet = pixelSprite('ddto/weeb/weebStreet', reposition, 0, 0.95, 0.95);
		var fgTrees = pixelSprite('ddto/weeb/weebTreesBack', reposition + 170, 130, 0.9, 0.9);

		var bgTrees = new FlxSprite(reposition - 380, -800);
		bgTrees.frames = Paths.getPackerAtlas('ddto/weeb/weebTrees');
		bgTrees.animation.add('treeLoop', [for (i in 0...19) i], 12);
		bgTrees.animation.play('treeLoop');
		bgTrees.scrollFactor.set(0.85, 0.85);
		bgTrees.antialiasing = false;

		var leaves = new BGSprite('ddto/weeb/petals', reposition, -40, 0.85, 0.85, ['PETALS ALL'], true);
		leaves.antialiasing = false;

		for (spr in [bgSky, bgSchool, bgStreet, fgTrees, bgTrees, leaves])
			add(spr);
		bgSky.setGraphicSize(widShit);
		bgSchool.setGraphicSize(widShit);
		bgStreet.setGraphicSize(widShit);
		bgTrees.setGraphicSize(Std.int(widShit * 1.4));
		fgTrees.setGraphicSize(Std.int(widShit * 0.8));
		leaves.setGraphicSize(widShit);
		for (spr in [bgSky, bgSchool, bgStreet, fgTrees, bgTrees, leaves])
			spr.updateHitbox();

		if (songId == 'poems-n-thorns')
		{
			// BackgroundGirls.hx: las chicas asustadas ("BG fangirls dissuaded"), bailando a cada pulso
			bgGirls = new FlxSprite(-600, 190);
			bgGirls.frames = Paths.getSparrowAtlas('ddto/weeb/bgFreaks');
			bgGirls.animation.addByIndices('danceLeft', 'BG fangirls dissuaded', [for (i in 0...14) i], '', 24, false);
			bgGirls.animation.addByIndices('danceRight', 'BG fangirls dissuaded', [for (i in 15...30) i], '', 24, false);
			bgGirls.animation.play('danceLeft');
			bgGirls.scrollFactor.set(0.9, 0.9);
			bgGirls.antialiasing = false;
			bgGirls.setGraphicSize(Std.int(bgGirls.width * PlayState.daPixelZoom));
			bgGirls.updateHitbox();
			add(bgGirls);
		}
	}

	/** case 'schoolEvilEX' de PlayState.hx. Empieza en su version 0 (el colegio rojo animado). */
	function buildSchoolEvil()
	{
		space = new FlxBackdrop(Paths.image('ddto/weeb/FinaleBG_1'));
		space.scrollFactor.set(0.1, 0.1);
		space.velocity.set(-10, 0);
		space.scale.set(1.65, 1.65);
		space.antialiasing = ClientPrefs.data.antialiasing;
		add(space);

		finaleBG = new BGSprite('ddto/weeb/FinaleBG_2', 100, 200, 0.4, 0.6);
		finaleBG.scale.set(2.3, 2.3);
		add(finaleBG);

		stageFront = new BGSprite('ddto/weeb/FinaleFG', 50, 200, 1, 1);
		stageFront.antialiasing = false;
		stageFront.scale.set(1.5, 1.5);
		add(stageFront);

		treeLeaves = new BGSprite('ddto/weeb/petals', 700, 325, 0.85, 0.85, ['PETALS ALL'], true);
		treeLeaves.scale.set(6, 6);
		treeLeaves.antialiasing = false;
		add(treeLeaves);

		evilBG = new BGSprite('ddto/weeb/animatedEvilSchool', 400, 200, 0.8, 0.9, ['background 2'], true);
		evilBG.scale.set(6, 6);
		evilBG.antialiasing = false;
		add(evilBG);

		space.visible = finaleBG.visible = stageFront.visible = treeLeaves.visible = false;

		// el ruido rojo de los cambios, en el HUD (debajo de las flechas)
		redStatic = new FlxSprite();
		redStatic.frames = Paths.getSparrowAtlas('ddto/HomeStatic');
		redStatic.animation.addByPrefix('static', 'HomeStatic', 24, true);
		redStatic.animation.play('static');
		redStatic.setGraphicSize(FlxG.width, FlxG.height);
		redStatic.updateHitbox();
		redStatic.screenCenter();
		redStatic.scrollFactor.set();
		redStatic.cameras = [camHUD];
		redStatic.alpha = 0.0001;
		redStatic.antialiasing = ClientPrefs.data.antialiasing;
		add(redStatic);
	}

	/** case 'dokifestival' / 'dokiglitcher' de PlayState.hx: todo a x1,6; en Glitcher, ademas, el colegio a x7. */
	function buildFestival(glitcher:Bool)
	{
		festival = true;
		var closet = festivalPiece('FarBack', 0.9, 0.9);
		var clubroom = festivalPiece('MainBG', 1, 0.9);
		var lightsBack = new BGSprite('ddto/festival/lights_back', 390, 179, 1, 0.9, ['lights back'], true);
		lightsBack.setGraphicSize(Std.int(lightsBack.width * 1.6)); // sin updateHitbox, como el mod
		var banner = festivalPiece('FestivalBanner', 1, 0.9);
		createBgDokis();
		add(closet);
		add(clubroom);
		add(lightsBack);
		if (glitcher)
		{
			add(bgDokis);
			add(banner);
		}
		else
		{
			add(banner);
			add(bgDokis);
		}
		// delante de los personajes (createPost)
		deskFront = festivalPiece('DesksFestival', 1.3, 0.9);
		lightsFront = new BGSprite('ddto/festival/lights_front', -605, 565, 1.1, 0.9, ['Lights front'], true);
		lightsFront.setGraphicSize(Std.int(lightsFront.width * 1.6));
		festivalSprites = [closet, clubroom, lightsBack, banner, deskFront, lightsFront];

		schoolSprites = [];
		if (!glitcher) return;
		var rx:Float = -428, ry:Float = -155;
		var bgSky = pixelSprite('ddto/weeb/weebSky', rx, ry, 0.1, 0.1);
		var bgSchool = pixelSprite('ddto/weeb/weebSchool', rx, ry, 0.6, 0.9);
		var bgStreet = pixelSprite('ddto/weeb/weebStreet', rx, ry, 0.95, 0.95);
		var fgTrees = pixelSprite('ddto/weeb/weebTreesBack', rx + 170, ry + 130, 0.9, 0.9);
		var bgTrees = new FlxSprite(rx - 380, ry - 800);
		bgTrees.frames = Paths.getPackerAtlas('ddto/weeb/weebTrees');
		bgTrees.animation.add('treeLoop', [for (i in 0...19) i], 12);
		bgTrees.animation.play('treeLoop');
		bgTrees.scrollFactor.set(0.85, 0.85);
		bgTrees.antialiasing = false;
		var leaves = new BGSprite('ddto/weeb/petals', -200, -40, 0.85, 0.85, ['PETALS ALL'], true);
		leaves.antialiasing = false;
		var widShit:Int = Std.int(bgSky.width * 7);
		bgSky.setGraphicSize(widShit);
		bgSchool.setGraphicSize(widShit);
		bgStreet.setGraphicSize(widShit);
		bgTrees.setGraphicSize(Std.int(widShit * 1.4));
		fgTrees.setGraphicSize(Std.int(widShit * 0.8));
		leaves.setGraphicSize(widShit);
		schoolSprites = [bgSky, bgSchool, bgStreet, fgTrees, bgTrees, leaves];
		for (spr in schoolSprites)
		{
			spr.updateHitbox();
			spr.visible = false;
			add(spr);
		}
	}

	/** case 'clubroomevil' de PlayState.hx: el cielo y las nubes que se deslizan, la sala, la luz de la ventana; en la
	 *  segunda camara, los corazones (ocultos), la mesa (FG) y, en createPost, las luces (SCREEN) y el popup. */
	function buildEpiphany()
	{
		epiphany = true;
		lyricsVersion = songId == 'epiphany-(lyrics)';
		floatA = 0;
		floatB = 0.1;
		camGame2 = new FlxCamera();
		camGame2.bgColor = 0;
		insertCamera(camGame2, camGame);

		add(epiphanyBackdrop('Sky', -7));
		if (!ClientPrefs.data.lowQuality)
		{
			add(epiphanyBackdrop('Clouds', -13));
			fancyClouds = epiphanyBackdrop('mask', -13);
			add(fancyClouds);
		}
		add(new BGSprite('ddto/bigmonika/BG', -250, -167, 0.4, 0.6));
		if (!ClientPrefs.data.lowQuality)
		{
			windowLight = new BGSprite('ddto/bigmonika/WindowLight', -250, -167, 0.4, 0.6);
			add(windowLight);
			lightsTop = new BGSprite('ddto/bigmonika/lights', -250, -167, 0.4, 0.6);
			lightsTop.cameras = [camGame2];
			lightsTop.blend = SCREEN;
			dokiBackdrop = new FlxBackdrop(Paths.image('ddto/scrollingBG'));
			dokiBackdrop.velocity.set(-40, -40);
			dokiBackdrop.antialiasing = ClientPrefs.data.antialiasing;
			dokiBackdrop.alpha = 0.001;
			if (ClientPrefs.data.shaders) dokiBackdrop.shader = new DDTOColorMaskShader(0xFFFDFFFF, 0xFFFDDBF1);
			dokiBackdrop.cameras = [camGame2];
			add(dokiBackdrop);
		}
		var fg = new BGSprite('ddto/bigmonika/FG', -328, -115);
		fg.cameras = [camGame2];
		add(fg);
		popup = new FlxSprite(312, 432);
		popup.frames = Paths.getSparrowAtlas('ddto/bigmonika/bigika_delete');
		popup.animation.addByPrefix('idle', 'PopUpAnim', 24, false);
		popup.animation.play('idle', true);
		popup.antialiasing = ClientPrefs.data.antialiasing;
		popup.cameras = [camGame2];
		popup.alpha = 0.001;
	}

	function epiphanyBackdrop(name:String, speed:Float):FlxBackdrop
	{
		var sky = new FlxBackdrop(Paths.image('ddto/bigmonika/' + name));
		sky.scrollFactor.set(0.1, 0.1);
		sky.velocity.set(speed, 0);
		sky.antialiasing = ClientPrefs.data.antialiasing;
		sky.scale.set(0.7, 0.7);
		return sky;
	}

	/** Pone una camara justo despues de `after` en la lista y en la pantalla (como VSliceStage.insertCamera). */
	function insertCamera(cam:FlxCamera, after:FlxCamera)
	{
		FlxG.cameras.add(cam, false);
		FlxG.cameras.list.remove(cam);
		FlxG.cameras.list.insert(FlxG.cameras.list.indexOf(after) + 1, cam);
		FlxG.game.setChildIndex(cam.flashSprite, FlxG.game.getChildIndex(after.flashSprite) + 1);
	}

	function festivalPiece(name:String, sx:Float, sy:Float):BGSprite
	{
		var spr = new BGSprite('ddto/festival/' + name, -700, -520, sx, sy);
		spr.setGraphicSize(Std.int(spr.width * 1.6));
		spr.updateHitbox();
		return spr;
	}

	/** Las Dokis del fondo (PlayState.hx del mod): todas menos la que canta, oscurecidas, donde las pone segun el rival.
	 *  Las imagenes ya vienen a 0,7 (el mod las reducia al cargarlas). Van en un FlxSpriteGroup, como en el mod. */
	function createBgDokis()
	{
		var spots:Map<String, Array<Float>> = [
			'monika' => [320, 173], 'sayori' => [-49, 247], 'natsuki' => [1247, 303], 'protag' => [150, 152], 'yuri' => [1044, 178]
		];
		switch (PlayState.SONG.player2)
		{
			case 'ddto-natsuki':
				spots.set('protag', [379, 152]);
				spots.set('monika', [1207, 173]);
			case 'ddto-yuri':
				spots.set('natsuki', [1044, 290]);
				spots.set('protag', [379, 152]);
				spots.set('monika', [1207, 173]);
			case 'ddto-sayori':
				spots.set('yuri', [-74, 176]);
				spots.set('natsuki', [1044, 290]);
				spots.set('protag', [379, 152]);
				spots.set('monika', [1207, 173]);
		}
		var prefixes:Map<String, String> = [
			'monika' => 'Moni BG', 'sayori' => 'Sayori BG', 'natsuki' => 'Natsu BG', 'protag' => 'Protag-kun BG', 'yuri' => 'Yuri BG'
		];
		bgDokis = new FlxSpriteGroup();
		for (name in ['monika', 'sayori', 'natsuki', 'protag', 'yuri'])
		{
			if (PlayState.SONG.player1.contains(name) || PlayState.SONG.player2.contains(name)) continue;
			var spot = spots.get(name);
			var doki = new BGSprite('ddto/bgdoki/' + name, spot[0], spot[1], 1, 0.9, [prefixes.get(name)]);
			doki.color = 0x828282;
			bgDokis.add(doki);
		}
	}

	function pixelSprite(image:String, x:Float, y:Float, sx:Float, sy:Float):FlxSprite
	{
		var spr = new FlxSprite(x, y).loadGraphic(Paths.image(image));
		spr.scrollFactor.set(sx, sy);
		spr.antialiasing = false;
		return spr;
	}

	override function createPost()
	{
		play.songCard = false; // el rotulo es el del mod (DDTOHUD)
		if (PlayState.SONG.player1 == 'ddto-senpai') GameOverSubstate.custom = new SenpaiGameOver();
		if (!epiphany) GameOverSubstate.centeredZoom = 0.9; // en el centro desde el principio (el usuario, 27/12/2026); en Epiphany, Monika se coloca sola
		play.isCameraOnForcedPos = true; // la camara la lleva updateCamera
		play.pressMissDamage = 0.04;
		var pauseArt:String = meta.pause != null ? Std.string(meta.pause) : 'monika';
		play.pauseMenuFactory = function() return new substates.DDTOPauseSubState(Std.string(meta.name), pauseArt);
		hud = new DDTOHUD(play, meta, pixel);

		if (festival)
		{
			add(deskFront);
			add(lightsFront);
			gfGroup.scrollFactor.set(1, 1); // GF sin parallax en el festival (tambien las que entren con Change Character)
			if (ClientPrefs.data.shaders)
			{
				bloom = new DDTOBloomShader(0.1, 0.005, 0.8, 7.0);
				if (stageName == 'ddto-glitcher')
				{
					glitchy = new DDTOPixelShader();
					camGame.filters = [new ShaderFilter(glitchy), new ShaderFilter(bloom)];
				}
				else camGame.filters = [new ShaderFilter(bloom)];
			}
			if (stageName == 'ddto-glitcher') convertSwapNotes();
		}

		if (epiphany)
		{
			setupEpiphany();
			drainFrom = Math.POSITIVE_INFINITY;
			for (note in play.unspawnNotes) if (note.mustPress && !note.ignoreNote && note.noteType != 'DDTO Markov') drainFrom = Math.min(drainFrom, note.strumTime);
		}

		for (note in play.unspawnNotes)
		{
			note.hitHealth = 0; // la da goodNoteHit segun la calificacion
			note.missHealth = 0.04;
			if (pixel) note.noteSplashData.antialiasing = false;
			if (note.noteType == 'DDTO Markov') setupMarkov(note);
		}

		if (songId == 'beathoven-(natsuki-mix)') addCupcakes();

		if (stageName == 'ddto-school-evil')
		{
			// la pantalla negra de Your Demise: encima del juego, debajo del HUD
			blackScreen = new FlxSprite(-FlxG.width, -FlxG.height).makeGraphic(1, 1, FlxColor.BLACK);
			blackScreen.setGraphicSize(FlxG.width * 3, FlxG.height * 3);
			blackScreen.updateHitbox();
			blackScreen.scrollFactor.set();
			blackScreen.alpha = 0.0001;
			add(blackScreen);
		}
		// create del mod: moveCamera('centered') y la camara ya puesta ahi; no sigue a nadie hasta el primer paso de la cancion
		centerCamera();
		camGame.snapToTarget();
		if (songId == 'glitcher-(monika-mix)') buildGlitcherMods();
		if (songId == 'your-demise') eraser = new ArrowEraser(play, ERASED);
		if (songId == 'crucify-(yuri-mix)')
		{
			ghosts = new GhostNotes(play, 3, note -> note.badNote);
			gloom = new Gloom(play, GLOOM, cam -> insertCamera(cam, camGame));
		}
	}

	// ------------------------------------------------------------------ las flechas de Glitcher (Monika Mix)
	/**
	 * Modchart propio al estilo de Mew4Mew (23/12/2026, correccion suya; el mod no mueve las flechas), mas suave que el de Glitcher 2026: vaiven y
	 * golpes de lado con el ritmo y, en los dos trozos de pixel (576-832 y 1088-1343), cambio de sitio con Monika y una espiral ligera. 175 BPM,
	 * paso = 85,7 ms. Con la carta morada, quietas (`ArrowMods`). Se monta al final de createPost, con las notas pixel ya recargadas.
	 */
	function buildGlitcherMods()
	{
		var m:ArrowMods = glitcherMods = new ArrowMods(play);
		m.start(true);
		m.ease(128, 160, 'drunk', 0.22, 'sineInOut');
		m.ease(128, 160, 'tipsy', 0.18, 'sineInOut');
		var s:Int = 128;
		while (s < 1744)
		{
			// en los trozos de pixel manda la espiral: sin golpes
			if (!(s >= 560 && s < 848 || s >= 1072 && s < 1360)) m.pulse(s, 'beat', s % 32 == 0 ? 0.55 : 0.35, 6);
			s += 16;
		}
		for (part in [[576, 832], [1088, 1343]])
		{
			var from:Int = part[0];
			var to:Int = part[1];
			m.ease(from - 8, from + 8, 'swap', 1, 'quartInOut');
			m.set(from - 8, 'spiralXOffset', 0);
			m.ease(from - 8, from + 8, 'spiralX', 0.45, 'quartInOut');
			m.ease(from, to, 'spiralXOffset', (to - from) / 16 * 0.8, 'linear');
			m.ease(to - 8, to + 8, 'spiralX', 0, 'quartInOut');
			m.ease(to - 8, to + 8, 'swap', 0, 'quartInOut');
		}
		m.ease(1744, 1808, 'drunk', 0, 'sineInOut');
		m.ease(1744, 1808, 'tipsy', 0, 'sineInOut');
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (glitcherMods != null) glitcherMods.update(elapsed);
		if (eraser != null) eraser.update(elapsed);
		if (ghosts != null) ghosts.update(elapsed);
		if (gloom == null) return;
		gloom.update(elapsed);
		bgDokis.alpha = 1 - gloom.level;
	}

	override function ghostTap(direction:Int)
	{
		if (ghosts == null || play.cpuControlled || !ClientPrefs.data.ghostTapping) return; // sin ghost tapping ya lo cobra el juego
		play.health -= EMPTY_PRESS * play.healthLoss;
		FlxG.sound.play(Paths.soundRandom('missnote', 1, 3), 0.25);
	}

	function setupEpiphany()
	{
		dadGroup.cameras = [camGame2];
		boyfriendGroup.visible = false; // el mod quita a BF y a GF del escenario
		if (lightsTop != null) add(lightsTop);
		add(popup);
		if (ClientPrefs.data.shaders)
		{
			bloom = new DDTOBloomShader(0.1, 0.005, 0.95, 8.0);
			camGame.filters = [new ShaderFilter(bloom)];
		}
		GameOverSubstate.custom = new EpiphanyGameOver(this);

		if (lyricsVersion)
		{
			// lyrics.txt: "paso::frase"; cada frase sale en su paso y se queda hasta la siguiente
			lyricData = [];
			var path:String = 'data/$songId/lyrics.txt';
			if (Paths.fileExists(path, TEXT))
				for (line in Paths.getTextFromFile(path).split('\n'))
				{
					var parts = line.split('::');
					if (parts.length < 2) continue;
					lyricData.push([Std.parseInt(parts[0]), StringTools.trim(parts[1])]);
				}
			lyricsText = new FlxText(0, FlxG.height * 0.72, FlxG.width, '');
			lyricsText.setFormat(Paths.font('ddto-grotesk.otf'), 32, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
			lyricsText.borderSize = 1.25;
			lyricsText.antialiasing = ClientPrefs.data.antialiasing;
			lyricsText.cameras = [camHUD];
			add(lyricsText);
		}
	}

	/**
	 * Beathoven (Natsuki Mix) (W6, 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md): los **cupcakes quemados** de Natsuki, notas malas que caen entre las tuyas
	 * en un carril libre (a mas de 230 ms de cualquier nota suya) y nunca en una rafaga: sacados del chart, en el pulso o el contratiempo. [ms, carril].
	 * Tocar uno es un fallo que quita un 30 % de la vida (el doble desde el 29/12/2026, pedido por el); dejarlos pasar no es nada. Con la carta o el bloque rojo no hacen nada.
	 */
	static final CUPCAKES:Array<Array<Int>> = [[28214, 3], [30000, 1], [31786, 3], [34107, 0], [35893, 3], [37679, 2], [45893, 0], [47679, 3], [49464, 2],
		[54464, 0], [56964, 1], [60179, 2], [62679, 3], [70179, 0], [73571, 3], [86786, 3], [88571, 2], [90357, 1], [92679, 0], [95179, 3], [96964, 0],
		[98750, 3], [100893, 3], [102679, 0]];
	static inline final CUPCAKE:String = 'Cupcake';

	function addCupcakes()
	{
		Paths.sound('mech/burnt');
		for (data in CUPCAKES)
		{
			var note:Note = new Note(data[0], data[1], null);
			note.mustPress = true;
			note.scrollFactor.set();
			note.x += FlxG.width / 2;
			note.noteType = CUPCAKE;
			note.texture = 'w6/cupcake';
			note.offsetX -= (note.width - Note.swagWidth) / 2; // un poco mas grande que una flecha: centrado en su carril
			note.offsetY -= (note.height - Note.swagWidth) / 2;
			note.hitCausesMiss = true; // carta roja: no hace nada
			note.ignoreNote = true; // el bot no los toca y dejarlos pasar no es fallo
			note.hitHealth = 0;
			note.missHealth = 0.6;
			note.lateHitMult = 0.5; // hay que darles bien para quemarse
			note.earlyHitMult = 0.5;
			note.copyAngle = false;
			note.noteSplashData.disabled = true;
			play.unspawnNotes.push(note);
		}
		play.unspawnNotes.sort(PlayState.sortByTime);
	}

	function setupMarkov(note:Note)
	{
		note.texture = 'ddto/NOTE_assets-markov'; // pixel: pixelUI/ddto/; normal: images/ddto/ (fotogramas "markov")
		if (!note.mustPress)
		{
			// las del rival: el opponentNoteHit del mod no hace cantar a nadie con el tipo 2 ("case 2": solo Obsession);
			// brilla la flecha y suenan las voces, pero Monika no mueve ni un fotograma (solo cuentan en el modo espejo)
			note.noAnimation = true;
			return;
		}
		note.badNote = true; // carta roja: no mata
		note.ignoreNote = true; // el bot no la toca y dejarla pasar no es fallo
		note.lateHitMult = 0.3;
		note.earlyHitMult = 0.2;
		note.noteSplashData.disabled = true;
	}

	// ------------------------------------------------------------------ vida
	/**
	 * Poems n' Thorns (24/12/2026, peticion del usuario; el mod no lo tiene): cada nota del rival quita vida, sin bajar de un 10 % de la barra. Es la
	 * facil de W1: quita menos que Vamp y siempre bastante menos de lo que cura una nota buena (0,1). Las dos Epiphany, igual desde el 30/12/2026 (el), pero
	 * a partir de tu primera nota: antes hay 18 del rival seguidas, y ya se bajaba del 25 % de su mision sin haber tocado nada.
	 */
	static inline final DRAIN:Float = 0.028;
	static inline final DRAIN_FLOOR:Float = 0.2;
	var drainFrom:Float = 0;

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (songId != 'poems-n-thorns' && !epiphany || note.isSustainNote || play.health <= DRAIN_FLOOR || note.strumTime < drainFrom) return;
		// por drainHealth: la carta azul lo quita y su bloque lo da la vuelta. El Plaster y la Iron Plate lo bajan (healthLoss); la Skull no lo dobla
		play.drainHealth(Math.min(DRAIN * play.healthLoss / backend.Items.skullDamage(), play.health - DRAIN_FLOOR));
	}

	override function goodNoteHit(note:Note)
	{
		randomizeSplashes();
		if (note.noteType == CUPCAKE)
		{
			FlxG.sound.play(Paths.sound('mech/burnt'), 0.7);
			camHUD.shake(0.006, 0.18);
			return;
		}
		if (note.noteType == 'DDTO Markov')
		{
			// Epiphany: el 5 % de las veces, el susto (GameOverSubstate.crashdeath del mod)
			if (epiphany && !play.practiceMode && FlxG.random.bool(5))
			{
				crashDeath = true;
				deathSound = GameOverSubstate.deathSoundName;
				GameOverSubstate.deathSoundName = '';
			}
			play.health -= 100; // popUpScore del mod: case 2 -> health -= 100
			if (play.health > 0 && crashDeath) // lo ha parado un objeto: la proxima muerte, normal
			{
				crashDeath = false;
				GameOverSubstate.deathSoundName = deathSound;
			}
			return;
		}
		if (note.isSustainNote) return;
		placePopup();
		// precision del mod (noteAccuracy): Doki 1, Good 0,9, Ok 0,7, No 0,4
		hud.addAccuracy(switch (note.rating)
		{
			case 'sick': 1.0;
			case 'good': 0.9;
			case 'bad': 0.7;
			default: 0.4;
		});
		var gain:Float = switch (note.rating)
		{
			case 'sick': 0.1;
			case 'good': 0.04;
			case 'bad': -0.06;
			case 'shit': -0.1;
			default: 0;
		}
		play.health += gain * (gain > 0 ? play.healthGain * play.noteHeal(note) : play.healthLoss);
	}

	/** popUpScore del mod: la calificacion, abajo en el centro (569, 540); los numeros, 100 px mas abajo y solo desde 2 seguidas. */
	function placePopup()
	{
		var popup:Array<FlxSprite> = HitPopup.take(play);
		if (popup.length == 0) return;
		var offsets:Array<Int> = ClientPrefs.data.comboOffset;
		var rate:Float = play.playbackRate;
		var rating:FlxSprite = popup.shift();
		if (PlayState.isPixelStage) // Psych las deja a 0,85
		{
			rating.setGraphicSize(Std.int(rating.frameWidth * PlayState.daPixelZoom * 0.7));
			rating.updateHitbox();
		}
		rating.setPosition(569 + offsets[0], 540 - offsets[1]);
		FlxTween.cancelTweensOf(rating); // se va a la vez que los numeros
		FlxTween.tween(rating, {alpha: 0}, 0.2 / rate, {startDelay: Conductor.crochet * 0.002 / rate});
		for (i => num in popup)
		{
			num.setPosition(569 + 45 * i - 50 + offsets[2], 640 - offsets[3]);
			if (play.combo < 2) num.visible = false;
		}
	}

	/** noteMiss / noteMissPress del mod: totalNotesHit -= 1 y una jugada mas. */
	override function noteMiss(note:Note)
		if (hud != null) hud.addAccuracy(-1);

	override function noteMissPress(direction:Int)
		if (hud != null) hud.addAccuracy(-1);

	/** NoteSplash.hx del mod: volteo al azar y, las normales, giro de 0 a 45 grados. */
	@:access(objects.NoteSplash)
	function randomizeSplashes()
	{
		for (splash in play.grpNoteSplashes.members)
		{
			if (splash == null || !splash.alive || splash.aliveTime > 0) continue;
			splash.flipX = FlxG.random.bool(50);
			splash.angle = PlayState.isPixelStage ? 0 : FlxG.random.float(0, 45);
		}
	}

	// ------------------------------------------------------------------ rotulo y barra de tiempo
	override function countdownTick(count:Countdown, num:Int)
	{
		if (metaSteps != null) return; // las del festival lo sacan en su paso
		switch (num)
		{
			case 0: hud.metadataIn();
			case 4: scheduleMetaOut();
		}
	}

	override function startSong()
	{
		// el mod salta el principio en silencio ("empty start that only exists for camera syncing"): media seccion
		if (songId == 'poems-n-thorns' && Conductor.songPosition < Conductor.crochet * 2) play.setSongTime(Conductor.crochet * 2);
		if (metaSteps != null) return;
		hud.metadataIn();
		if (metaOutTimer == null) scheduleMetaOut();
		hud.songStarted();
	}

	function scheduleMetaOut()
	{
		if (metaOutTimer != null) return;
		metaOutTimer = new FlxTimer().start(3, function(_) hud.metadataOut());
	}

	// ------------------------------------------------------------------ pasos
	override function stepHit()
	{
		// todos los pasos, aunque un tiron se salte alguno
		if (lastStep < 0) lastStep = curStep - 1;
		while (lastStep < curStep)
		{
			lastStep++;
			onStep(lastStep);
		}
		updateCamera();
	}

	function onStep(step:Int)
	{
		if (metaSteps != null)
		{
			if (step == metaSteps[0])
			{
				hud.metadataIn();
				hud.songStarted();
			}
			else if (step == metaSteps[1]) hud.metadataOut();
		}
		if (epiphany)
		{
			if (lyricsText != null)
				for (lyric in lyricData)
					if (lyric[0] == step) lyricsText.text = lyric[1];
			if (step % 4 == 0) epiphanyBeat(Std.int(step / 4));
		}
		switch (songId)
		{
			case 'glitcher-(monika-mix)':
				switch (step)
				{
					case 566 | 816 | 1072 | 1328: // empieza el pixelado
						glitchTween(0, 2.7, sectionLength(1));
					case 576 | 1088:
						goPixel();
						glitchTween(2.7, 0, sectionLength(0.7));
					case 832 | 1343:
						becomeFumo();
						glitchTween(2.7, 0, sectionLength(0.7));
					case 1360 | 1392 | 1424 | 1456:
						goPixel();
					case 1376 | 1408 | 1440 | 1472:
						becomeFumo();
				}
			case 'your-demise':
				switch (step)
				{
					case 1:
						FlxTween.tween(blackScreen, {alpha: 0.001}, sectionLength(0.1), {ease: FlxEase.sineOut});
					case 264:
						blackScreen.alpha = 1;
					case 328:
						blackScreen.alpha = 0.001;
						evilSwap(1);
					case 585:
						defaultCamZoom = 1.3;
						evilSwap(2);
					case 616 | 680 | 744 | 808:
						defaultCamZoom = 1;
					case 648 | 712 | 776 | 1608:
						defaultCamZoom = 1.3;
					case 840:
						evilSwap(0);
					case 1640:
						defaultCamZoom = 1;
						evilSwap(1);
					case 1864:
						FlxTween.tween(blackScreen, {alpha: 1}, sectionLength(1.5), {ease: FlxEase.sineOut});
				}
		}
	}

	/** beatHit del mod para Epiphany (por paso, para no saltarse ninguno). */
	function epiphanyBeat(beat:Int)
	{
		// la borran con la ultima nota y su animacion acaba vacia: sin esto volvia a su idle un momento, durante el fundido (el usuario, 30/12/2026)
		if (!lyricsVersion) dad.skipDance = beat >= 780;
		switch (beat)
		{
			case 1:
				play.camZooming = true;
			case 4:
				zoomTo(0.94, sectionLength(1), 0.9);
			case 72:
				zoomTo(0.8, sectionLength(1), 0.8);
			case 580:
				zoomTo(1, sectionLength(1), 1.1);
			case 585:
				if (dokiBackdrop != null) FlxTween.tween(dokiBackdrop, {alpha: 1}, sectionLength(1), {ease: FlxEase.sineIn});
			case 648:
				zoomTo(0.9, sectionLength(1), 0.9);
				if (dokiBackdrop != null) FlxTween.tween(dokiBackdrop, {alpha: 0.001}, sectionLength(0.5), {ease: FlxEase.sineOut});
				popup.alpha = 1;
				popup.animation.play('idle', true);
			case 776:
				dad.playAnim('lastNOTE_start', true);
				dad.specialAnim = true;
			case 780:
				// la primera vez, "First"; el mod ponia el encogimiento de hombros si ya la habias ganado
				if (!lyricsVersion) dad.playAnim('lastNOTE_end', true);
				dad.specialAnim = true;
			case 783:
				if (lyricsVersion)
				{
					dad.playAnim('lastNOTE_end', true);
					dad.specialAnim = true;
				}
			case 785:
				hud.iconsFrozen = true;
			case 788:
				FlxTween.tween(play.iconP2, {alpha: 0}, sectionLength(0.25), {ease: FlxEase.sineOut});
				for (strum in play.opponentStrums)
					FlxTween.tween(strum, {alpha: 0}, sectionLength(0.25), {ease: FlxEase.sineOut});
			case 790:
				camGame2.fade(FlxColor.BLACK, 0.7 / play.playbackRate, false);
		}
	}

	function zoomTo(zoom:Float, time:Float, after:Float)
	{
		FlxTween.cancelTweensOf(camGame, ['zoom']);
		FlxTween.tween(camGame, {zoom: zoom}, time, {ease: FlxEase.sineOut, onComplete: function(_) defaultCamZoom = after});
	}

	function glitchTween(from:Float, to:Float, time:Float)
	{
		if (glitchy == null) return;
		FlxTween.cancelTweensOf(glitchy);
		glitchy.upFloat = from;
		FlxTween.tween(glitchy, {upFloat: to}, time, {ease: FlxEase.quadOut});
	}

	/** gopixel() del mod: el colegio pixel, flechas y calificaciones pixel, fuentes VCR, zoom 1,05. */
	function goPixel()
	{
		if (pixelMode) return;
		pixelMode = true;
		setPixelUI(true);
		if (bloom != null) bloom.setThreshold(1.0);
		defaultCamZoom = 1.05;
		bgDokis.visible = false;
		for (spr in festivalSprites) spr.visible = false;
		for (spr in schoolSprites) spr.visible = true;
	}

	/** becomefumo() del mod: vuelta al festival. */
	function becomeFumo()
	{
		if (!pixelMode) return;
		pixelMode = false;
		setPixelUI(false);
		if (bloom != null) bloom.setThreshold(0.8);
		defaultCamZoom = 0.75;
		bgDokis.visible = true;
		for (spr in festivalSprites) spr.visible = true;
		for (spr in schoolSprites) spr.visible = false;
	}

	/** stageUI decide en Psych las calificaciones pixel y como se cargan las flechas: se cambia y se recargan. */
	function setPixelUI(on:Bool)
	{
		PlayState.stageUI = on ? 'ddto-pixel' : 'ddto';
		for (strum in play.strumLineNotes)
		{
			strum.reloadNote();
			strum.playAnim('static', true);
		}
		hud.setPixel(on);
	}

	/** Las notas de las secciones "noteSwap" son pixel (generateSong del mod): se recargan como las haria Psych en un
	 *  escenario pixel (Note.new + reloadNote), con la escala de sus notas largas. */
	function convertSwapNotes()
	{
		var ranges:Array<Array<Float>> = [];
		var time:Float = 0;
		var bpm:Float = PlayState.SONG.bpm;
		for (sec in PlayState.SONG.notes)
		{
			if (sec.changeBPM == true && sec.bpm != null && sec.bpm > 0) bpm = sec.bpm;
			var length:Float = sec.sectionBeats * 60000 / bpm;
			if (Reflect.field(sec, 'noteSwap') == true) ranges.push([time - 1, time + length - 1]);
			time += length;
		}
		if (ranges.length == 0) return;
		var crochet:Float = 60000 / PlayState.SONG.bpm / 4;
		PlayState.stageUI = 'ddto-pixel';
		for (note in play.unspawnNotes)
		{
			var head:Note = note.isSustainNote && note.parent != null ? note.parent : note;
			var swap:Bool = false;
			for (r in ranges) if (head.strumTime >= r[0] && head.strumTime < r[1]) { swap = true; break; }
			if (!swap) continue;
			var wasHold:Bool = note.isSustainNote && note.animation.curAnim != null && !note.animation.curAnim.name.endsWith('end');
			note.reloadNote();
			if (note.isSustainNote)
			{
				note.scale.y = PlayState.daPixelZoom;
				if (wasHold) note.scale.y *= crochet / 100 * 1.05 * play.songSpeed * 1.19;
				note.updateHitbox();
				note.offsetX = 30;
			}
			note.noteSplashData.texture = 'ddto/pixel_Splash';
			note.noteSplashData.antialiasing = false;
		}
		PlayState.stageUI = 'ddto';
	}

	/** CoolUtil.calcSectionLength del mod. */
	inline function sectionLength(mult:Float = 1):Float
		return Conductor.stepCrochet / (64 / mult) / play.playbackRate;

	/** evilswap del mod: 0 el colegio rojo con Monika pixel, 1 el espacio con Monika mayor, 2 los petalos.
	 *  El cambio de Monika va en el chart (evento "Change Character"); aqui el fondo, el zoom y BF (en la version 1
	 *  el mod lo pone 40 px mas abajo). */
	function evilSwap(ver:Int)
	{
		switch (ver)
		{
			case 0 | 1:
				FlxTween.cancelTweensOf(redStatic);
				redStatic.alpha = 1;
				FlxTween.tween(redStatic, {alpha: 0.0001}, 0.2);
				if (ver != stageVER) boyfriendGroup.y += (ver == 1 ? 40 : -40);
				stageVER = ver;
				defaultCamZoom = (ver == 0 ? 1.05 : 0.9);
				evilBG.visible = (ver == 0);
				treeLeaves.visible = false;
				stageFront.visible = finaleBG.visible = space.visible = (ver == 1);
			case 2:
				treeLeaves.visible = true;
		}
	}

	// ------------------------------------------------------------------ pulsos
	override function beatHit()
	{
		if (bgDokis != null && curBeat % 2 == 0)
			for (doki in bgDokis.members) cast(doki, BGSprite).dance(true);
		if (bgGirls != null)
		{
			girlsDanceDir = !girlsDanceDir;
			bgGirls.animation.play(girlsDanceDir ? 'danceRight' : 'danceLeft', true);
		}
		// milfZoom: golpe de zoom en cada pulso de la seccion (el de cada 4 pulsos ya lo da el juego)
		var sec = PlayState.SONG.notes[Std.int(curStep / 16)];
		if (sec != null && Reflect.field(sec, 'milfZoom') == true && play.camZooming && camGame.zoom < 1.35
			&& ClientPrefs.data.camZooms && curBeat % 4 != 0)
		{
			camGame.zoom += 0.015;
			camHUD.zoom += 0.03;
		}
	}

	// ------------------------------------------------------------------ camara
	/** moveCameraSection + moveCamera del mod, con sus puntos por personaje y escenario. */
	function updateCamera()
	{
		if (epiphany)
		{
			camFollow.setPosition(600, 300); // clubroomevil: siempre al mismo sitio
			return;
		}
		var sec = PlayState.SONG.notes[Std.int(Math.max(curStep, 0) / 16)];
		if (sec == null || dad == null || boyfriend == null) return;
		var follow = camFollow;
		if (Reflect.field(sec, 'centeredcamera') == true)
		{
			centerCamera();
			return;
		}
		if (!sec.mustHitSection)
		{
			var mid = dad.getMidpoint();
			follow.setPosition(mid.x + 150, mid.y - 100);
			switch (dad.curCharacter)
			{
				case 'ddto-monika-pixel':
					follow.setPosition(mid.x - 25, mid.y - 430);
				case 'ddto-senpai':
					follow.setPosition(mid.x - 100, mid.y - 430);
				case 'ddto-duet':
					follow.setPosition(mid.x, mid.y - 400);
				case 'ddto-monika-angry':
					follow.setPosition(mid.x - 250, mid.y - 300);
				case 'ddto-monika-pixel-glitcher': // "glitcher (monika mix)"
					follow.setPosition(mid.x - 100, mid.y - 390);
				case 'ddto-monika':
					follow.y += 50;
			}
			mid.put();
			follow.x += dad.cameraPosition[0] + play.opponentCameraOffset[0];
			follow.y += dad.cameraPosition[1] + play.opponentCameraOffset[1];
		}
		else
		{
			var mid = boyfriend.getMidpoint();
			follow.setPosition(mid.x - 100, mid.y - 100);
			if (PlayState.SONG.player1 == 'ddto-senpai')
				follow.setPosition(mid.x - 500, mid.y - 430);
			else
			{
				switch (stageName)
				{
					case 'ddto-school':
						follow.setPosition(mid.x - 400, mid.y - 300);
					case 'ddto-school-evil':
						if (stageVER == 1) follow.setPosition(814, 664) else follow.setPosition(765, 592);
					case 'ddto-festival':
						follow.y = mid.y - 200;
					case 'ddto-glitcher':
						if (boyfriend.curCharacter.startsWith('ddto-bf-pixel')) follow.setPosition(mid.x - 400, mid.y - 300);
						else follow.y = mid.y - 200;
				}
			}
			mid.put();
			follow.x += boyfriend.cameraPosition[0] + play.boyfriendCameraOffset[0];
			follow.y += boyfriend.cameraPosition[1] + play.boyfriendCameraOffset[1];
		}
	}

	/** moveCamera("centered") del mod. */
	function centerCamera()
	{
		switch (stageName)
		{
			case 'ddto-epiphany':
				camFollow.setPosition(600, 300);
			case 'ddto-school-evil':
				if (stageVER == 1) camFollow.setPosition(714, 604) else camFollow.setPosition(645, 542);
			case 'ddto-school':
				camFollow.setPosition(642, 571);
			case 'ddto-festival' | 'ddto-glitcher':
				var zoom:Float = defaultCamZoom;
				if (zoom == 1) camFollow.setPosition(584, 434);
				else if (zoom >= 1.05 && zoom <= 1.2) camFollow.setPosition(664, 434);
				else camFollow.setPosition(664, 454);
			default:
				camFollow.setPosition(640, 360);
		}
	}

	override function updatePost(elapsed:Float)
	{
		if (hud != null) hud.update();
		if (epiphany)
		{
			// la segunda camara va con la del juego (el mod: misma camFollow; zoom = defecto + 0,95 x el de la del juego)
			camGame2.scroll.copyFrom(camGame.scroll);
			camGame2.zoom = defaultCamZoom + 0.95 * (camGame.zoom - defaultCamZoom);
			if (fancyClouds != null)
			{
				// floatshit del mod (por fotograma a 60 FPS): nubes, ventana y luces que se encienden y apagan
				floatA += 0.42 * elapsed;
				floatB += 0.42 * elapsed;
				fancyClouds.alpha += Math.sin(floatA) * 12 * elapsed;
				windowLight.alpha += Math.sin(floatB) * 12 * elapsed;
				lightsTop.alpha += Math.sin(floatB) * 12 * elapsed;
			}
		}
		if (festival)
		{
			// Character.playAnim del mod: en el festival (no en los tramos pixel) los personajes van oscurecidos
			var tint:FlxColor = pixelMode ? FlxColor.WHITE : 0xFF828282;
			for (char in [dad, boyfriend, gf]) if (char != null) char.color = tint;
		}
	}

	override function destroy()
	{
		if (metaOutTimer != null) metaOutTimer.cancel();
		if (glitcherMods != null) glitcherMods.stop();
		if (gloom != null) gloom.destroy();
		if (festival || epiphany) camGame.filters = null;
		if (camGame2 != null && FlxG.cameras.list.contains(camGame2)) FlxG.cameras.remove(camGame2); // al cambiar de estado ya la ha quitado flixel
		super.destroy();
	}
}

/** Your Reality: al morir Senpai, la camara se aleja 0,15 y se va 50 px mas abajo (GameOverSubstate del mod, case 'playablesenpai'). */
@:access(substates.GameOverSubstate)
private class SenpaiGameOver extends substates.GameOverCustom
{
	override function create()
	{
		sub.camFollow.y += 50;
		FlxTween.tween(FlxG.camera, {zoom: FlxG.camera.zoom - 0.15}, 0.35, {ease: FlxEase.quadOut});
	}
}

/**
 * Game over de Epiphany (GameOverSubstate del mod): muere Monika grande (la de su game over o, en la de la letra, ella
 * misma con vestido) en el sitio de la pantalla donde estaba, sin voltear y sin que la camara se mueva; el bloom fuera.
 * El susto (5 % al tocar una markov): su animacion y su sonido, y despues el mod cerraba el juego; aqui vuelve al menu.
 */
@:access(states.stages.DDTOStage)
private class EpiphanyGameOver extends substates.GameOverCustom
{
	var stage:DDTOStage;
	var crashTimer:Float = -1;

	public function new(stage:DDTOStage)
	{
		super();
		this.stage = stage;
	}

	override function create()
	{
		var monika = sub.boyfriend;
		var dad = PlayState.instance.dad;
		monika.flipX = false;
		if (stage.lyricsVersion)
		{
			var pos = dad.getScreenPosition();
			monika.setPosition(pos.x, pos.y);
			pos.put();
		}
		else monika.setPosition(190, -135); // el mod la pone en el sitio de BF en esa sala, que es justo encima de la viva
		FlxG.camera.target = null;
		FlxG.camera.scroll.set();
		FlxG.camera.filters = null;
		if (stage.crashDeath)
		{
			autoLoop = false;
			monika.playAnim('crashDeath', true);
			FlxG.sound.play(Paths.sound('ddto/JarringMonikaSound'));
		}
	}

	override function update(elapsed:Float)
	{
		FlxG.camera.target = null; // GameOverSubstate vuelve a seguir a su punto en el fotograma 12 de firstDeath
		FlxG.camera.scroll.set();
		if (stage.crashDeath && crashTimer < 0 && sub.boyfriend.isAnimationFinished())
			crashTimer = 0;
		if (crashTimer >= 0)
		{
			crashTimer += elapsed;
			if (crashTimer >= 0.5)
			{
				crashTimer = -100;
				sub.exitToMenu();
			}
		}
	}

	override function canConfirm():Bool
		return !stage.crashDeath;
}
