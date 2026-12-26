package states.stages;

import objects.Character;
import objects.Note;
import openfl.filters.ShaderFilter;
import shaders.AngelShader;
import shaders.VCRBorderShader;
import shaders.VCRMario85Shader;
import states.stages.objects.NesBeatParts;
import states.stages.objects.UnbeatableMods;
import flixel.tweens.FlxTween.TweenOptions;
import substates.GameOverSubstate;

/**
 * Unbeatable (Mario's Madness V2), escenario "nesbeat" (parte 1: capas, filtros, turnos y notas; los disparadores, en NesBeatStage) ("You Cannot Beat US"). Port de su PlayState.hx. Cuatro
 * niveles con rival distinto (Mr. SYS, el cazador de Duck Hunt, Bowser y otra vez Mr. SYS) y un fondo para cada uno:
 *  - Sin cuenta atrás; el HUD aparece a los 10,9 s (disparador 0). BF y su GF (un sprite suelto, starmanGF) solo se
 *    ven en los turnos de BF; el rival, en los suyos. Cada cambio de turno parpadea la estática (estatica).
 *  - "Triggers Unbeatable" (`unbeatable()`): los cambios de personaje (hunter, koopa, mrSYS, mrSYSwb), los fondos de
 *    cada nivel, patos, balas, podoboos, barra de fuego, coche de payaso, la cuenta de puntos y el "hardstyle" con las
 *    cabezas laterales. "ycbu text" pone las palabras de "you cannot beat us" a pantalla completa.
 *  - Notas: 'Yoshi Note' (invisible, solo canta el Bowser de fondo), 'AS Bud Note' (Bowser + GF + rival), 'GF Duet'
 *    (la GF canta con quien toca), 'GF Sing' (nativa). Del 142,7 al 173,6 s (disparadores 9/10) fallar una nota mata.
 *  - Filtros del mod: VCRMario85 + borde VCR en las tres cámaras y la descomposición de AngelShader (cámara del juego
 *    y camEst) que se enciende con los golpes y se apaga sola.
 * Diferencias a propósito: el mod cargaba a la vez a los siete personajes y a los de fondo (aquí también: no hay carga
 * durante la canción, así que no hay tirones); el evento 8 (el final falso con YCBUEndingShader) no está en el chart y
 * no se porta; la ventana del juego no cambia de título; los fogonazos blancos solo con "Flashing lights" activado.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class NesBeatBase extends MarioStage
{
	// Nombres de los personajes en este port (en el mod: mrSYS, mrSYSwb, hunter, koopa)
	static inline var SYS:String = 'unbeatable-sys';
	static inline var SYS_WB:String = 'unbeatable-sys-wb';
	static inline var HUNTER:String = 'unbeatable-hunter';
	static inline var KOOPA:String = 'unbeatable-koopa';

	// Fondos de los niveles
	var duckbg:FlxSprite;
	var ducktree:BGSprite;
	var duckleafs:BGSprite;
	var duckfloor:BGSprite;
	var bowbg:BGSprite;
	var bowbg2:BGSprite;
	var bowplat:BGSprite;
	var bowlava:BGSprite;
	var blackinfrontobowser:FlxSprite;
	var cutbg:BGSprite;
	var cutskyline:BGSprite;
	var cutstatic:BGSprite;
	var screencolor:FlxSprite;
	var blackBarThingie:FlxSprite;
	var bars:FlxSprite;

	// Texto grande, estática, personajes de fondo
	var beatText:FlxText;
	var otherBeatText:FlxText;
	var ycbuWhite:FlxSprite;
	var estatica:FlxSprite;
	var ycbuGyromite:BGSprite;
	var ycbuLakitu:BGSprite;
	var clownCar:BGSprite;
	var funnylayer0:BGSprite;
	var starmanGF:BGSprite;
	var ycbuCrosshair:FlxSprite;
	var sides:NesBeatSides;
	var icons:NesBeatIcons;
	/** El movimiento de flechas del mod. */
	var arrows:backend.ArrowMods;
	var fireBar:NesBeatFireBar;

	// Filtros
	var vcr:VCRMario85Shader;
	var angel:AngelShader;
	var vcrFilter:ShaderFilter;
	var borderFilter:ShaderFilter;
	var angelFilter:ShaderFilter;
	var angelOn:Bool;
	/** Cada cuántos pulsos (0 = nunca) y con qué fuerza se descompone la imagen (evento 18). */
	var dupeTimer:Int;
	var shit:Float;

	// Estado
	var nomiss:Bool;
	var alreadychange:Bool;
	var alreadychange2:Bool;
	var funnyTimer:FlxTimer;
	var hadGPUCaching:Bool;
	var lofiTimer:FlxTimer;
	var lofiTweens:Array<FlxTween>;

	override function create()
	{
		super.create();
		hadGPUCaching = Paths.forceGPUCaching;
		Paths.forceGPUCaching = true; // los atlas enormes de los personajes, solo en la gráfica
		// stages/nesbeat.json del mod: los tres [x, y, 620, 450, 0.9, 30]
		setCameraPoints([620, 450, 0.9, 30], [620, 450, 0.9, 30]);
		songAuthor = 'RedTV53\n ft. theWAHbox and scrumbo_';
		play.skipCountdown = true; // noCount del mod: sin sonidos ni dibujos de cuenta atrás
		GameOverSubstate.deathSoundName = 'unbeatable/UBdeath'; // el del mod para este escenario (su GameOverSubstate), no el normal
		GameOverSubstate.endSoundName = 'unbeatable/gameOverEndUB';
		GameOverSubstate.loopSoundName = 'unbeatable/gameOverUB';
		nomiss = false;
		alreadychange = false;
		alreadychange2 = true;
		dupeTimer = 0;
		shit = 0;
		angelOn = false;
		lofiTweens = [];

		bars = new FlxSprite().loadGraphic(Paths.image('unbeatable/bars'));
		bars.scale.set(3, 3);
		bars.screenCenter();
		bars.scrollFactor.set(0, 0);
		add(bars);

		duckbg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE);
		duckbg.setGraphicSize(Std.int(duckbg.width * 10));
		duckbg.alpha = 0;
		duckbg.color = 0xFF5595DA;
		add(duckbg);

		ducktree = pixelSprite('tree', -600, -100, 0.6, 6.5);
		ducktree.visible = false;
		duckleafs = pixelSprite('arbust', 1600, 400, 0.8, 6.5);
		duckleafs.visible = false;
		duckfloor = pixelSprite('grass', 0, 550, 1, 6.5);
		duckfloor.screenCenter(X);
		duckfloor.alpha = 0;
		bowbg = pixelSprite('castle', -700, -200, 0.4, 5);
		bowbg.visible = false;
		bowbg2 = pixelSprite('castle2', -700, -200, 0.4, 5);
		bowbg2.visible = false;
		bowplat = pixelSprite('platnes', 800, 300, 0.5, 5);
		bowplat.visible = false;

		bowlava = new BGSprite('unbeatable/neslava', -300, 900, 0.85, 0.85, ['lava hot ow ow its too hot aaa'], false);
		bowlava.scale.set(5, 5);
		bowlava.updateHitbox();
		bowlava.animation.addByPrefix('idle', 'lava hot ow ow its too hot aaa', 5, true);
		bowlava.animation.play('idle');
		bowlava.visible = false;
		bowlava.antialiasing = false;
		add(bowlava);

		blackinfrontobowser = blackSquare(1);
		add(blackinfrontobowser);

		cutbg = staticBg(0.2);
		cutskyline = staticBg(0.2);

		cutstatic = new BGSprite('unbeatable/static', 800, 300, 0.2, 0.2, ['static idle'], true);
		cutstatic.scale.set(1.3, 1.3);
		cutstatic.updateHitbox();
		cutstatic.visible = false;
		cutstatic.screenCenter(XY);
		add(cutstatic);

		screencolor = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.RED);
		screencolor.setGraphicSize(Std.int(screencolor.width * 10));
		screencolor.alpha = 0;
		screencolor.scrollFactor.set(0, 0);
		add(screencolor);

		blackBarThingie = blackSquare(0);
		blackBarThingie.scrollFactor.set(0, 0);
		add(blackBarThingie);

		beatText = bigText(FlxColor.WHITE);
		add(beatText);

		sides = new NesBeatSides(camEst);
		add(sides.lightL);
		add(sides.lightR);
		add(sides.headL);
		add(sides.headR);

		ycbuCrosshair = new FlxSprite().loadGraphic(Paths.image('unbeatable/duckCrosshair'));
		ycbuCrosshair.scale.set(28, 28);
		ycbuCrosshair.screenCenter(XY);
		ycbuCrosshair.cameras = [camEst];
		ycbuCrosshair.visible = false;
		add(ycbuCrosshair);

		estatica = new FlxSprite();
		if (ClientPrefs.data.lowQuality)
		{
			estatica.frames = Paths.getSparrowAtlas('unbeatable/static_low');
			estatica.setGraphicSize(Std.int(estatica.width * 10));
		}
		else
			estatica.frames = Paths.getSparrowAtlas('unbeatable/Mario_static');
		estatica.animation.addByPrefix('idle', 'static play', 15);
		estatica.animation.play('idle');
		estatica.antialiasing = false;
		estatica.cameras = [camEst];
		estatica.alpha = 0.05;
		estatica.updateHitbox();
		estatica.screenCenter();
		add(estatica);

		ycbuWhite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE);
		ycbuWhite.setGraphicSize(Std.int(ycbuWhite.width * 10));
		ycbuWhite.alpha = 0;
		otherBeatText = bigText(FlxColor.BLACK);

		ycbuGyromite = fellas('Bird Up', 800);
		ycbuLakitu = fellas('Lakitu', 0);
		add(ycbuGyromite);
		add(ycbuLakitu);

		clownCar = new BGSprite('unbeatable/Clown_Car', 0, 0, 1, 1, ['clown car anim'], true);
		clownCar.scale.set(55, 55);
		clownCar.antialiasing = false;
		clownCar.visible = false;
		add(clownCar);

		// El Bowser de fondo (funnylayer0): no es un personaje, canta con las notas 'Yoshi Note' y 'AS Bud Note'. Solo
		// entra en el escenario cuando se le necesita (insert en el nivel 3), igual que en el mod.
		funnylayer0 = new BGSprite('characters/unbeatable/YouCannotBeatUS_Bowser_Asset', 600, 100, 1, 1, ['Left']);
		funnylayer0.animation.addByPrefix('idle', 'Idle', 24, false);
		funnylayer0.animation.addByPrefix('singUP', 'Up', 24, false);
		funnylayer0.animation.addByPrefix('singDOWN', 'Down', 24, false);
		funnylayer0.animation.addByPrefix('singLEFT', 'Left', 24, false);
		funnylayer0.animation.addByPrefix('singRIGHT', 'Right', 24, false);
		funnylayer0.animation.play('idle');

		starmanGF = new BGSprite('unbeatable/YouCannotBeatUS_GF_Assets', 400, 250, 1, 1, ['GF Dancing Beat'], false);
		starmanGF.animation.addByIndices('danceRight', 'GF Dancing Beat', [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], '', 24, false);
		starmanGF.animation.addByIndices('danceLeft', 'GF Dancing Beat', [15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 28, 29], '', 24, false);
		starmanGF.animation.addByPrefix('hey', 'GF Cheer', 24, false);
		add(starmanGF);

		lofiTweensToBeCreepyTo(bars);
		lofiTimer = new FlxTimer().start(21.5, function(_) lofiTweensToBeCreepyTo(bars), 0);
	}

	/** Sprite de píxeles: escala entera, sin suavizado, a la medida (updateHitbox). */
	function pixelSprite(image:String, x:Float, y:Float, scroll:Float, scale:Float):BGSprite
	{
		var spr:BGSprite = new BGSprite('unbeatable/' + image, x, y, scroll, scroll);
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		spr.antialiasing = false;
		add(spr);
		return spr;
	}

	function blackSquare(alpha:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		spr.setGraphicSize(Std.int(spr.width * 10));
		spr.alpha = alpha;
		return spr;
	}

	/** Los dos fondos con estática (cutbg y cutskyline): atlas staticbg con 'duck' y 'bowser'. */
	function staticBg(scroll:Float):BGSprite
	{
		var spr:BGSprite = new BGSprite('unbeatable/staticbg', 800, 300, scroll, scroll, ['staticbg duck'], true);
		spr.scale.set(2.61, 2.61);
		spr.updateHitbox();
		spr.animation.addByPrefix('duck', 'staticbg duck', 15, true);
		spr.animation.addByPrefix('bowser', 'staticbg castle', 15, true);
		spr.visible = false;
		spr.screenCenter(XY);
		add(spr);
		return spr;
	}

	function bigText(color:FlxColor):FlxText
	{
		var text:FlxText = new FlxText(-230, 150, 1818, '', 24);
		text.setFormat(Paths.font('mariones.ttf'), 130, color, CENTER);
		text.scrollFactor.set(0, 0);
		text.scale.set(1, 1.5);
		text.updateHitbox();
		text.screenCenter();
		return text;
	}

	/** Gyromite y Lakitu de fondo (ycbuGyromite / ycbuLakitu): una animación del atlas de los "fellas". */
	function fellas(prefix:String, x:Float):BGSprite
	{
		var spr:BGSprite = new BGSprite('unbeatable/YouCannotBeatUS_Fellas_Assets', x, 1000, 1.1, 1.1, [prefix], false);
		spr.animation.addByPrefix('idle', prefix, 24, false);
		spr.animation.play('idle', true);
		spr.visible = false;
		return spr;
	}

	/** La cadena de tweens del fondo de barras (lofiTweensToBeCreepyTo del mod): 21,5 s y vuelta a empezar. */
	function lofiTweensToBeCreepyTo(sprite:FlxSprite)
	{
		var x:Float = sprite.x;
		var steps:Array<Array<Dynamic>> = [
			[{x: x + 420, angle: -35}, 4.0], [{angle: 20}, 2.0], [{x: x + 400, angle: 30}, 2.0], [{x: x + 420, angle: 0}, 2.0],
			[{x: x + 520, angle: -15}, 3.0], [{angle: 10}, 1.5], [{x: x - 50, angle: -40}, 5.5], [{x: x, angle: 0}, 1.5]
		];
		var next:Int = 0;
		var run:Void->Void = null;
		run = function()
		{
			if (next >= steps.length) return;
			var step = steps[next++];
			lofiTweens.push(FlxTween.tween(sprite, step[0], step[1], {onComplete: function(_) run()}));
		};
		run();
	}

	override function createPost()
	{
		super.createPost();
		var allowShaders:Bool = ClientPrefs.data.shaders;

		// Rótulo en la cámara de encima de todo (en el mod pasaba en el primer "Show Song")
		for (spr in [titleText, autorText, line1, line2]) spr.cameras = [camOther];

		// Capas de delante de los personajes
		add(ycbuWhite);
		add(otherBeatText);

		icons = new NesBeatIcons(camHUD);
		fireBar = new NesBeatFireBar(camHUD);
		add(fireBar);

		// Los personajes de los otros niveles, ya cargados (el mod los precargaba igual)
		play.addCharacterToList(HUNTER, 1);
		play.addCharacterToList(KOOPA, 1);
		play.addCharacterToList(SYS_WB, 1);

		camHUD.alpha = 0; // noHUD del mod: sale con el disparador 0
		dad.alpha = 0;
		boyfriend.alpha = 0.000001;
		starmanGF.alpha = 0.000001;
		gf.alpha = 0.000001;

		arrows = UnbeatableMods.build(play);
		play.useModHealth(); // el pato, los podoboos y la barra de fuego quitan vida contando con la cura del mod

		// Las notas de los tipos del mod
		for (note in play.unspawnNotes)
		{
			switch (note.noteType)
			{
				case 'Yoshi Note':
					note.noAnimation = true; // solo canta el Bowser de fondo
					note.texture = 'unbeatable/invisibleMario_NOTE_assets';
				case 'AS Bud Note': // el rival canta por defecto; la GF y Bowser, en opponentNoteHit
			}
		}

		if (allowShaders)
		{
			vcr = new VCRMario85Shader();
			angel = new AngelShader();
			vcrFilter = new ShaderFilter(vcr);
			borderFilter = new ShaderFilter(new VCRBorderShader());
			angelFilter = new ShaderFilter(angel);
			for (cam in [camGame, camEst, camHUD])
			{
				MarioStage.setCameraFilter(cam, vcrFilter, true);
				MarioStage.setCameraFilter(cam, borderFilter, true);
			}
		}
	}

	override function startSong()
	{
		super.startSong();
		turnChange();
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		arrows.update(elapsed);
		if (vcr != null) vcr.update(elapsed);
		updateAngel(elapsed);
		icons.update(play.iconP2, play.health);
		fireBar.tick(play, elapsed);
	}

	/** Lo que hacía el update del mod: la descomposición se apaga sola (×4 o ×8) y el pixelado vuelve a 1. */
	function updateAngel(elapsed:Float)
	{
		if (angel == null) return;
		angel.strength = FlxMath.lerp(angel.strength, 0, FlxMath.bound(elapsed * (ClientPrefs.data.flashing ? 4 : 8), 0, 1));
		angel.pixelSize = FlxMath.lerp(angel.pixelSize, 1, FlxMath.bound(elapsed * 4, 0, 1));
		angel.setTime(Conductor.songPosition / 1000);

		// Solo se pone el filtro mientras se nota: reasignarlo hace que OpenFL rehaga sus texturas
		var on:Bool = angel.strength > 0.001 || Math.abs(angel.pixelSize - 1) > 0.01;
		if (on == angelOn) return;
		angelOn = on;
		MarioStage.setCameraFilter(camGame, angelFilter, on);
		MarioStage.setCameraFilter(camEst, angelFilter, on);
	}

	function flashAngel(strength:Float)
	{
		if (angel != null && ClientPrefs.data.flashing) angel.strength = strength;
	}

	// ---------------------------------------------------------------- turnos y compás

	override function sectionHit() turnChange();

	/** El mod lo hacía en cada compás: BF y su GF en el turno de BF, el rival en el suyo, y la estática parpadea. */
	function turnChange()
	{
		var section = currentSection();
		if (section == null) return;
		if (section.mustHitSection)
		{
			dad.visible = false;
			boyfriend.alpha = 1;
			boyfriend.visible = true;
			starmanGF.visible = true;
			starmanGF.alpha = 1;
			blackBarThingie.alpha = 0.3;
			if (ycbuGyromite.visible && ycbuLakitu.visible) ycbuGyromite.visible = ycbuLakitu.visible = false;
			alreadychange = true;
		}
		else
		{
			dad.visible = true;
			boyfriend.visible = false;
			starmanGF.visible = false;
			blackBarThingie.alpha = 0;
			alreadychange = false;
		}
		if ((alreadychange && alreadychange2) || (!alreadychange && !alreadychange2))
		{
			estatica.alpha = 0.6;
			eventTweens.push(FlxTween.tween(estatica, {alpha: 0.05}, 0.5, {ease: FlxEase.quadInOut}));
			alreadychange2 = !alreadychange2;
		}
	}

	override function beatHit()
	{
		super.beatHit();
		if (dupeTimer != 0 && angel != null && ClientPrefs.data.flashing)
		{
			angel.pixelSize = 0.5;
			angel.strength = shit;
		}
		if (curBeat % 2 == 0)
		{
			if (starmanGF.animation.curAnim == null || starmanGF.animation.curAnim.name != 'hey' || starmanGF.animation.curAnim.finished)
				starmanGF.animation.play('danceRight', true);
		}
		else
			starmanGF.animation.play('danceLeft', true);
	}

	// ---------------------------------------------------------------- notas

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		var anim:String = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'][note.noteData % 4];
		switch (note.noteType)
		{
			case 'GF Duet':
				singOn(gf, anim);
			case 'AS Bud Note':
				singOn(gf, anim);
				bowserSings(note.noteData % 4, anim);
			case 'Yoshi Note':
				bowserSings(note.noteData % 4, anim);
		}
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		switch (note.noteType)
		{
			case 'GF Duet':
				singOn(gf, ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'][note.noteData % 4]);
			case 'Hey!':
				starmanGF.animation.play('hey', true);
		}
	}

	function singOn(char:Character, anim:String)
	{
		if (char == null) return;
		char.playAnim(anim, true);
		char.holdTimer = 0;
	}

	function bowserSings(direction:Int, anim:String)
	{
		funnylayer0.offset.x = [-10, -20, -14, -68][direction];
		funnylayer0.animation.play(anim, true);
		if (funnyTimer != null) funnyTimer.cancel();
		funnyTimer = new FlxTimer().start(0.5, function(_)
		{
			funnylayer0.animation.play('idle');
			funnylayer0.offset.x = 0;
			funnylayer0.offset.y = 0;
		});
	}

	override function noteMiss(note:Note) missKills();

	override function noteMissPress(direction:Int) missKills();

	/** Entre el 142,7 y el 173,6 s (disparadores 9 y 10) cualquier fallo mata. La carta cafe salva el primero. */
	function missKills()
	{
		if (!nomiss || play.cpuControlled || play.missSpared || play.cardSavesLife()) return; // Eraser: ese fallo no cuenta
		play.health = 0;
	}

	override function destroy()
	{
		if (lofiTimer != null) lofiTimer.cancel();
		for (tween in lofiTweens) tween.cancel();
		if (funnyTimer != null) funnyTimer.cancel();
		if (icons != null) icons.destroy();
		if (arrows != null) arrows.stop();
		Paths.forceGPUCaching = hadGPUCaching;
		super.destroy();
	}
}
