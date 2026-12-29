package states.stages;

import flixel.FlxBasic;
import flixel.effects.FlxFlicker;
import flixel.math.FlxRect;
import objects.Character;
import objects.Note;
import states.stages.objects.LazyCharacters;

/**
 * Crossed Out Nightmare (Indie Cross: Crossed Out, GameBanana 633697), escenario "crossed-out-nightmare". En el fork es
 * la misma cancion (chart y audio de Crossed Out) con songType 1: lo que cambia es todo lo que pasa en sus pasos. Sale de
 * descifrar el exe como la normal (ver `docs/SONG_PORTS.md`, Crossed Out Nightmare). Hereda de CrossedOutStage lo comun
 * (HUD, notas, carga a demanda, Cuphead, el pasillo de Sans, la tinta) y pone lo suyo:
 *  - Cuphead enfadado desde el principio; laseres (735-766) y Cuphead pesadilla con el fondo del diablo, balas laser,
 *    DeathBlast y el bumeran (roundabout, que vuelve).
 *  - Sans: pasillo, batalla con el alma roja (Gaster Blasters) y azul (huesos), pasillo pesadilla con huesos azules y
 *    naranjas, la cascada (fondo BG2) con Cuphead pesadilla al lado y la guitarra con el alma.
 *  - Bendy: el escenario sin Sammy y luego Bendy pesadilla, que salta de un lado a otro: Espacio para correr al otro
 *    lado (si cae encima, muerte).
 *  - El final con los tres gigantes (Cuphead hace de rival; Sans y Bendy, al lado).
 * Personajes y fondos a demanda, como la normal; el Sans pesadilla (222 MB) no se suelta entre 1537 y 1786.
 */
@:access(states.PlayState)
@:access(objects.Character)
class CrossedOutNightmareStage extends CrossedOutStage
{
	static inline final NM:String = 'crossedout/';
	/** Factores de las texturas reducidas (tools/ports/crossed_out.py). */
	static inline final F_BLASTER:Float = 0.45;
	static inline final F_DEATHBLAST:Float = 0.8;
	/** Rayo del Gaster Blaster dentro de su fotograma (textura reducida, 3082x225): de x 990 al final, y 45-164. */
	static inline final BEAM_X:Float = 990;
	static inline final BEAM_TOP:Float = 45;
	static inline final BEAM_BOTTOM:Float = 164;

	static final NM_CHANGES:Array<Array<Dynamic>> = [
		[766, '0', 'co-bfNMC'], [766, 'dad', 'co-cupheadNightmare'],
		[1024, '0', 'co-bfSans'], [1024, 'dad', 'co-sans'],
		[1278, '0', 'co-bfbattle'], [1278, 'dad', 'co-sansbattle'],
		[1537, '0', 'co-bfNMS'], [1537, 'dad', 'co-sansNightmare'],
		[1663, '0', 'co-bfbattle'], [1663, 'dad', 'co-sansNightmareUT'],
		[1786, '0', 'co-bfDuo'], [1786, 'dad', 'co-sansNightmare'],
		[2046, '0', 'co-bfGuitarNormal'],
		[2305, '0', 'co-bfwhoareyou'], [2305, 'dad', 'co-bendy'],
		[2561, '0', 'co-bfBendyNM'], [2561, 'dad', 'co-bendyNightmare'],
		// el fork deja a Bendy pesadilla escondido y pone a Cuphead gigante aparte: aqui Cuphead gigante es el rival
		[3075, '0', 'co-bfPov'], [3075, 'dad', 'co-nmCupFinal'],
		[3331, '0', 'co-BfPovNM']
	];

	static final NM_PEW:Array<Int> = [576, 704, 859, 981];
	static final HADOKEN_STEPS:Array<Int> = [516, 564, 612, 643, 675];
	static final HADOKEN_NM_STEPS:Array<Int> = [836, 965];
	static final ROUNDABOUT_STEPS:Array<Int> = [802, 913, 1936];
	static final SANS_DODGE_STEPS:Array<Int> = [512, 1031, 1073, 1121, 1175, 1255];
	static final COLOR_DODGE_STEPS:Array<Int> = [1541, 1567, 1632, 1864, 1890, 1918, 2003];
	/** El tercero, en el mod, en el 1710: 1,57 s despues del segundo, menos de lo que dura un salto (1,72). Retrasado 0,28 s, como los otros (el, 26/12/2026). */
	static final BONE_STEPS:Array<Int> = [1673, 1693, 1713, 2060, 2080, 2100];
	static final JUMP_STEPS:Array<Int> = [2631, 2760, 2883, 3015];

	static final BENDY_ALT_IMAGES:Array<String> = [
		'bendy/BACKBACKgROUND', 'bendy/BackgroundwhereDEEZNUTSfitINYOmOUTH', 'bendy/MidGrounUTS', 'UI/bars/bendyhealthbar',
		'bendy/Damage01', 'bendy/Damage02', 'bendy/Damage03', 'bendy/Damage04'
	];
	static final BENDY_NM_IMAGES:Array<String> = [
		'bendy/inkyDepths', 'bendy/DespairFire', 'bendy/nightmareBendy_foreground', 'bendy/arrowFlicker',
		'hidden/animations/NmBendyJump', 'UI/HudIconsRun'
	];
	static final FINAL_NM_IMAGES:Array<String> = ['finale/BGs/BGNM', 'finale/BGs/LightsNM', 'finale/BGs/StandNM', 'finale/BGs/ArrowColorsNM'];
	static final BATTLE_NM_IMAGES:Array<String> = ['sans/battleUI/battle', 'sans/Mechs/soulBasic', 'sans/Mechs/Gaster_blasterss'];

	/** Entre BF y el rival (los de mas de Bendy pesadilla, sus saltos, sus flechas y dos laseres). */
	var nmMid:FlxTypedGroup<FlxBasic>;
	/** El final: Sans y Bendy gigantes, luces y suelo (delante del rival, detras de BF). */
	var finalLayer:FlxTypedGroup<FlxBasic>;

	// Cuphead pesadilla
	var lasers:Array<FlxSprite> = [];
	var devilBG:FlxSprite;
	var deathBlast:FlxSprite;
	var roundabout:FlxSprite;
	var bullet:FlxSprite;
	var bulletType:String = '';
	var bulletTime:Float = 0;
	var bulletHsp:Float = 0;
	var bulletOn:Bool = false;

	// Sans pesadilla y el alma
	var alarmBone:FlxSprite;
	var soul:FlxSprite;
	/** 0 sin alma, 1 roja (cuatro direcciones), 2 azul (gravedad y salto). */
	var soulMode:Int = 0;
	var soulBox:FlxRect = FlxRect.get();
	/** Desde el pasillo pesadilla (1537). */
	var nmHall:Bool = false;
	var soulSafe:Float = 0;
	var blasterLayer:FlxTypedGroup<FlxSprite>;
	var boneLayer:FlxTypedGroup<FlxSprite>;
	var strumBase:Array<Array<Float>> = [];
	var finalBG2:FlxSprite;
	var wasBot:Bool = false;
	var forcedBot:Bool = false;
	var savedMisses:Int = 0;

	// Bendy pesadilla
	var bendyAltLayers:Array<FlxSprite> = [];
	var bendyNMLayers:Array<FlxSprite> = [];
	var nmBendyAlt:Character;
	var boyfriendAlt:Character;
	var jumpMechs:Array<FlxSprite> = [];
	var arrowRight:FlxSprite;
	var arrowLeft:FlxSprite;
	var runHUD:FlxSprite;
	var bendyActOn:Bool = false;
	var allowRunning:Bool = false;
	var bfIsLeft:Bool = false;
	var bendyOnRight:Bool = false;
	var inputSpacePressed:Bool = false;
	var bfFocus:Bool = false;
	/** El final: la camara de los dos turnos sale del punto fijo de BF. */
	var finalFocus:Bool = false;

	// final
	var nmSFinal:Character;
	var nmBFinal:Character;
	var finalBGs:Array<FlxSprite> = [];
	var endZoom:FlxTween;

	override function videoPlan():Array<{step:Int, name:String}>
		return [{step: 2510, name: 'bendyScream'}];

	override function gameOverPlan():Array<{step:Int, kind:String}>
		return [
			{step: 0, kind: 'cupheadMad'}, {step: 766, kind: 'black'}, {step: 1024, kind: 'hall'}, {step: 1278, kind: 'soul'},
			{step: 1537, kind: 'black'}, {step: 1663, kind: 'soulBlue'}, {step: 1786, kind: 'black'}, {step: 2305, kind: 'bendy'},
			{step: 3075, kind: 'black'}
		];

	override function create()
	{
		keepRain = true;
		needSteps = [766, 1024, 1278, 1537, 1663, 1786, 2046, 2305, 2561, 3075, 3331];
		super.create();
		// 1537 -> 1663 -> 1786: van y vuelven en menos de 12 s; asi no se sueltan entre medias (y nada se suelta antes de
		// que llegue, que se pide 12 s antes)
		LazyCharacters.KEEP_MS = 12500;
	}

	/** StageBG 'cuphead' con cupMAD = 1: los fondos de lluvia desde el principio. */
	override function cupKeys():Array<String>
		return ['cup/angry/CH-RN-00', 'cup/angry/CH-RN-01', 'cup/angry/CH-RN-02'];

	override function makeImagePlan():Array<{step:Int, keys:Array<String>}>
	{
		return [
			{step: 640, keys: ['cup/nightmarecupbg', 'cup/bull/NMcupheadBull', 'cup/bull/NMcupheadAttacks', 'cup/bull/Roundabout']},
			{step: 890, keys: CrossedOutStage.SANS_IMAGES},
			{step: 1150, keys: BATTLE_NM_IMAGES},
			{step: 1410, keys: ['sans/hallNM', 'sans/nmMechs/BoneAttacksNM']},
			{step: 1540, keys: ['sans/nmMechs/nmBone']},
			{step: 1660, keys: ['finale/BGs/BG2']},
			{step: 2180, keys: BENDY_ALT_IMAGES},
			{step: 2440, keys: BENDY_NM_IMAGES},
			{step: 2950, keys: FINAL_NM_IMAGES}
		];
	}

	override function charChanges():Array<Array<Dynamic>> return NM_CHANGES;

	override function extraChanges():Array<Array<Dynamic>>
		return [
			[1786, 'co-cupheadNightmare'], [2561, 'co-bfBendyNMFlip'], [2561, 'co-bendyNightmareFlip'], [3075, 'co-nmSansFinal'],
			[3075, 'co-bendyNMGiant']
		];

	override function createPost()
	{
		super.createPost();
		buildRain();
		nmMid = new FlxTypedGroup<FlxBasic>();
		insert(members.indexOf(dadGroup), nmMid);
		buildLasers();
		// la alarma de huesos se crea al empezar (el primer 'sans' es en el 512, con Cuphead)
		buildSansMechs();
		placeSansMechs();
		for (note in play.unspawnNotes)
			switch (note.noteType)
			{
				// las cantan Sans y Bendy gigantes (los de Cuphead, el rival)
				case 'finalBSing' | 'finalSSing' | 'BendyP' | 'SansP':
					note.noAnimation = true;
			}
	}

	/** Los cuatro laseres de Cuphead (biblioteca escondida, scale 1,25 x 1,4): dos delante del rival y dos detras. */
	function buildLasers()
	{
		var pos:Array<Array<Float>> = [[-308, 118], [85, 156], [188, 80], [-100, 145]];
		for (i in 0...4)
		{
			var laser:FlxSprite = new FlxSprite(pos[i][0], pos[i][1]);
			laser.frames = Paths.getSparrowAtlas(NM + 'hidden/animations/strikes');
			laser.animation.addByPrefix('strike', 'strikeFirst', 24, false);
			laser.animation.addByPrefix('loop', 'strikeLoop', 24, true);
			laser.animation.play('strike');
			laser.scale.set(1.25, 1.4);
			laser.antialiasing = ClientPrefs.data.antialiasing;
			laser.alpha = 0.0001;
			laser.animation.finishCallback = function(name:String) if (name == 'strike') laser.animation.play('loop');
			(i < 2 ? fgLayer : nmMid).add(laser);
			lasers.push(laser);
		}
	}

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		// huesos azules: Espacio hace dano en el acto (hay que quedarse quieto)
		if (dodgeEvent && dodgeType == 'blue' && canPressSpace && play != null && !play.cpuControlled
			&& Controls.instance.justPressed('dodge'))
		{
			canPressSpace = false;
			pressedSpace = true;
			useHudIcon(dodgeIcon);
			healthTween(-1.0);
			if (boyfriend.hasAnimation('singUPmiss')) boyfriend.playAnim('singUPmiss', true);
			FlxG.sound.play(Paths.sound(NM + 'sans/sansattack'), 0.45);
		}
		super.update(elapsed);
		if (play == null || play.endingSong) return;
		updateBullet(elapsed);
		updateSoul(elapsed);
		if (bendyActOn && !play.cpuControlled && !inputSpacePressed && Controls.instance.justPressed('dodge')) bfMechDodge();
	}

	/** Movimiento de las balas de Cuphead (CupBullet de Indie Cross, en ticks de 1/120 s). */
	function updateBullet(elapsed:Float)
	{
		if (bullet == null || !bulletOn) return;
		var ti:Float = elapsed * 120;
		bulletTime += ti;
		if (bulletType == 'roundabout')
		{
			// sale a 16, a los 90 ticks frena y vuelve (bumeran); sube y baja con un seno
			if (bulletTime < 10) bulletHsp = 16;
			else if (bulletTime > 90 && bulletTime < 190) bulletHsp -= ti * 0.3;
			bullet.y += Math.sin(FlxG.game.ticks / 90) * -5 * elapsed * 60;
		}
		bullet.x += bulletHsp * ti;
		// estado 'shoot' de CupBullet: la animacion se repite mientras vuela
		if (bullet.animation.finished) bullet.animation.play('fire', true);
	}

	// ------------------------------------------------------------------ pasos
	override function doStep(s:Int)
	{
		if (NM_PEW.contains(s)) startCupheadShoot();
		dodgeAt(s, HADOKEN_STEPS, function(lead) nmDodge('hadoken', lead));
		dodgeAt(s, HADOKEN_NM_STEPS, function(lead) nmDodge('hadokenNM', lead));
		dodgeAt(s, ROUNDABOUT_STEPS, function(lead) nmDodge('roundabout', lead));
		dodgeAt(s, SANS_DODGE_STEPS, function(lead) nmDodge('sans', lead));
		dodgeAt(s, COLOR_DODGE_STEPS, function(lead) nmDodge(FlxG.random.bool(50) ? 'orange' : 'blue', lead));
		if (BONE_STEPS.contains(s)) spawnBones();
		if (JUMP_STEPS.contains(s)) bendyJump();
		// Gaster Blasters: 1285-1335, 1413-1463 y 2112-2152, cada 10 pasos
		if ((s >= 1285 && s <= 1335 && s % 10 == 5) || (s >= 1413 && s <= 1463 && s % 10 == 3) || (s >= 2112 && s <= 2152 && s % 10 == 2))
			spawnBlaster();
		switch (s)
		{
			case 501:
				playVideo('doubleDownMad');
				subtitle('I Double Down!', 0.75);
			case 735:
				faceOpponent = true;
				tweenZoom(0.61 + 0.125, 0.15);
				for (i in 0...cupBG.length) FlxTween.tween(cupBG[i], {alpha: i == 2 ? 0.3 : 0}, 0.25);
			case 741 | 746 | 751 | 756:
				var laser:FlxSprite = lasers[Std.int((s - 741) / 5)];
				laser.alpha = 1;
				laser.animation.play('strike', true);
				if (s == 741) nightmareChrom = true;
				if (s == 746) FlxTween.tween(laser, {y: laser.y + 300}, 0.4);
				if (s == 756) tweenZoom(0.61 + 0.15, 0.1);
				FlxG.sound.play(Paths.sound(NM + 'shared/laser'));
				camGame.shake(0.01, 0.1);
				camHUD.shake(0.01, 0.1);
			case 766:
				devilAct();
			case 1023:
				setCams(false);
				FlxG.sound.play(Paths.sound(NM + 'sans/countdown'), 0.75);
				defaultCamZoom = 0.9;
			case 1024:
				sansActNM();
			case 1025:
				snapCamera(true);
				setCams(true);
				FlxG.sound.play(Paths.sound(NM + 'sans/countdown'), 0.75);
				dodgeIcon.alpha = 1;
			case 1269:
				if (dad.hasAnimation('snap')) dad.playAnim('snap', true);
				dad.specialAnim = true;
			case 1273:
				if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.1);
			case 1277:
				camGame.visible = false;
				camHUD.visible = false;
				FlxG.sound.play(Paths.sound(NM + 'sans/countdown'), 0.75);
				if (hall != null) FlxTween.tween(hall, {y: hall.y + 1000}, 0.25);
			case 1278:
				battleAct();
				setIcons(0);
				// el pasillo se ha ido hacia abajo; en la batalla no se ve (vuelve en el 1537 como pasillo pesadilla)
				if (hall != null) hall.visible = false;
			case 1281:
				FlxG.sound.play(Paths.sound(NM + 'sans/countdown'), 0.75);
				snapCamera(true);
				setCams(true);
			case 1283 | 1411:
				startSoul(false);
			case 1341 | 1472 | 1726:
				endSoul();
			case 1537:
				hallNMAct();
			case 1661:
				camGame.visible = false;
				FlxG.sound.play(Paths.sound(NM + 'sans/countdown'), 0.75);
			case 1663:
				battleNMAct();
			case 1665:
				camGame.visible = true;
				FlxG.sound.play(Paths.sound(NM + 'sans/countdown'), 0.75);
				snapCamera(false);
			case 1666:
				startSoul(true);
				snapCamera(false);
			case 1786:
				waterfallNMAct();
			case 1918 | 1950:
				play.opponentCameraOffset[0] = -1700;
			case 1935 | 1966:
				play.opponentCameraOffset[0] = -200;
			case 2044:
				camGame.visible = false;
				// el fork pone el bot en la guitarra (las notas se tocan solas mientras se mueve el alma)
				wasBot = play.cpuControlled;
				forcedBot = true;
				savedMisses = play.songMisses;
				play.cpuControlled = true;
				if (!wasBot) play.botplayTxt.kill();
				setIcons(0);
			case 2046:
				guitarNMAct();
			case 2050:
				camGame.visible = true;
			case 2054:
				FlxTween.tween(camHUD, {alpha: 0.2}, 0.25);
				startSoul(true);
			case 2110:
				FlxG.sound.play(Paths.sound(NM + 'sans/ping'), 0.6);
				setSoulBlue(false);
			case 2170:
				FlxTween.tween(camHUD, {alpha: 1}, 0.25);
				endSoul();
			case 2174:
				forcedBot = false;
				play.cpuControlled = wasBot;
				if (!wasBot) play.botplayTxt.revive();
				play.songMisses = savedMisses;
				play.boyfriendCameraOffset[1] -= 650;
			case 2305:
				bendyAltAct();
			case 2306:
				snapCamera(true);
			case 2510:
				if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.15);
				playVideo('bendyScream');
			case 2561:
				bendyNMAct();
			case 3075:
				finalNMAct();
			case 3331:
				if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.25);
				changeChars(3331);
				boyfriend.setPosition(434, 965);
				play.healthBar.setColors(0xff212121, 0xffffc90a);
			case 3523:
				endZoom = FlxTween.tween(play, {defaultCamZoom: defaultCamZoom + 0.6}, 15);
			case 3587:
				canPause = false;
				if (endZoom != null) endZoom.cancel();
				tweenZoom(0.45, 1.0);
				FlxTween.tween(camHUD, {alpha: 0}, 1.5);
		}
	}

	// ------------------------------------------------------------------ actos
	/** 766: Cuphead pesadilla (fondo del diablo x4, sin lluvia). */
	function devilAct()
	{
		loader.ensure(img(['cup/nightmarecupbg']));
		defaultCamZoom = 0.65;
		defaultBrightVal = -0.08;
		brightSpeed = 0.5;
		brightMagnitude = 0.05;
		faceOpponent = false;
		nightmareShake = true;
		FlxG.sound.play(Paths.sound(NM + 'shared/jumpscare'), 0.6);
		if (ClientPrefs.data.flashing) camAura.flash(FlxColor.WHITE, 0.25);
		for (laser in lasers) destroySprite(laser);
		lasers = [];
		for (spr in cupBG) destroySprite(spr);
		cupBG = [];
		for (rain in cupRain) rain.visible = false;
		loader.free(img(['hidden/animations/strikes', 'cup/angry/CH-RN-00', 'cup/angry/CH-RN-01', 'cup/angry/CH-RN-02']));

		devilBG = makeSprite('cup/nightmarecupbg');
		devilBG.setGraphicSize(Std.int(devilBG.width * 4));
		devilBG.updateHitbox();
		devilBG.screenCenter();
		devilBG.x -= 100;
		devilBG.y += 225;
		bgLayer.add(devilBG);

		changeChars(766);
		boyfriend.setPosition(816, 933);
		dad.setPosition(-60, 627);
		snapCamera(true);
	}

	/** 1024: el pasillo de Sans como en la normal, sin lo de Cuphead pesadilla. */
	function sansActNM()
	{
		sansAct();
		nightmareChrom = nightmareShake = false;
		defaultBrightVal = brightSpeed = brightMagnitude = 0;
		destroySprite(devilBG);
		destroySprite(deathBlast);
		devilBG = deathBlast = null;
		loader.free(img(['cup/nightmarecupbg', 'cup/bull/NMcupheadBull', 'cup/bull/NMcupheadAttacks']));
		dad.setPosition(-310.6, 245);
		boyfriend.setPosition(616.3, 375.1);
		placeSansMechs();
	}

	/** 1537: el pasillo pesadilla (hallNM) con Sans pesadilla; huesos azules y naranjas. */
	function hallNMAct()
	{
		if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.25);
		loader.ensure(img(['sans/hallNM', 'sans/nmMechs/BoneAttacksNM']));
		if (hall != null)
		{
			FlxTween.cancelTweensOf(hall);
			hall.visible = true;
			hall.alpha = 1;
			hall.loadGraphic(Paths.image(NM + 'sans/hallNM'));
			hall.setGraphicSize(Std.int(hall.frameWidth * 1.5));
			hall.updateHitbox();
			hall.screenCenter();
			hall.x -= 300;
			loader.free(img(['sans/hall']));
		}
		nmHall = true;
		dodgeIcon.alpha = 1;
		defaultCamZoom = 0.9;
		nightmareChrom = nightmareShake = true;
		defaultBrightVal = -0.08;
		brightSpeed = 0.5;
		brightMagnitude = 0.05;
		if (battle != null) battle.alpha = 0;
		battleMode = false;
		FlxG.sound.play(Paths.sound(NM + 'sans/ping'), 0.6);
		changeChars(1537);
		dad.setPosition(-336, -160);
		boyfriend.setPosition(616.3, 375.1);
		snapCamera();

		alarmBone = new FlxSprite();
		alarmBone.frames = Paths.getSparrowAtlas(NM + 'sans/nmMechs/BoneAttacksNM');
		alarmBone.animation.addByPrefix('alarm', 'Alarm instance 1', 24, false);
		alarmBone.animation.addByPrefix('bones', 'Bones boi instance 1', 24, false);
		alarmBone.setGraphicSize(Std.int(alarmBone.width * 2));
		alarmBone.updateHitbox();
		alarmBone.antialiasing = ClientPrefs.data.antialiasing;
		alarmBone.alpha = 0.0001;
		fgLayer.add(alarmBone);
		alarmBone.setPosition(boyfriend.x - 100, boyfriend.y - 45);
	}

	/** 1663: la batalla otra vez, con el Sans pesadilla de Undertale y el alma azul. */
	function battleNMAct()
	{
		destroySprite(hall);
		hall = null;
		loader.free(img(['sans/hallNM']));
		defaultCamZoom = 0.35;
		changeChars(1663);
		boyfriend.x = 158.3;
		dad.setPosition(169, 21);
		battleMode = true;
		if (battle != null) battle.alpha = 1;
	}

	/** 1786: la cascada pesadilla (el fondo BG2 del final, x3,5) con Cuphead pesadilla a la izquierda y lluvia. */
	function waterfallNMAct()
	{
		if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.75);
		for (rain in cupRain) rain.visible = true;
		defaultCamZoom = 0.55;
		battleMode = false;
		if (battle != null) battle.alpha = 0;
		loader.ensure(img(['finale/BGs/BG2']));
		finalBG2 = makeSprite('finale/BGs/BG2');
		finalBG2.setGraphicSize(Std.int(finalBG2.width * 3.5));
		finalBG2.updateHitbox();
		finalBG2.screenCenter();
		bgLayer.add(finalBG2);
		dodgeIcon.alpha = 1;
		changeChars(1786);
		boyfriend.setPosition(209, 735);
		dad.flipX = true;
		dad.setPosition(1097, 280);
		cupheadWF = makeExtra('co-cupheadNightmare');
		cupheadWF.setPosition(-510, 458);
		if (alarmBone != null) alarmBone.setPosition(boyfriend.x - 130, boyfriend.y - 45);
		play.opponentCameraOffset[0] = -200;
		snapCamera(false);
	}

	/** 2046: la guitarra en la caja de la batalla (el bot toca; el jugador mueve el alma). */
	function guitarNMAct()
	{
		destroySprite(finalBG2);
		finalBG2 = null;
		if (cupheadWF != null)
		{
			midLayer.remove(cupheadWF, true);
			cupheadWF.destroy();
			cupheadWF = null;
		}
		if (bullet == roundabout) bullet = null;
		destroySprite(roundabout);
		roundabout = null;
		loader.free(img(['finale/BGs/BG2', 'cup/bull/Roundabout']).concat(lazyChars.imagesOf('co-cupheadNightmare')));
		dad.alpha = 0;
		// la lluvia era de la cascada: ni la guitarra, ni Bendy, ni el final la tienen
		for (rain in cupRain) destroySprite(rain);
		cupRain = [];
		changeChars(2046);
		boyfriend.setPosition(155.1, 436.5);
		play.boyfriendCameraOffset[1] += 650;
		if (battle != null) battle.alpha = 1;
		defaultCamZoom = 0.35;
		snapCamera();
	}

	/** 2305: Bendy (StageBG 'bendyAlt': el de la normal sin Sammy, sin primer plano ni carniceros). */
	function bendyAltAct()
	{
		if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.35);
		nightmareChrom = nightmareShake = false;
		defaultBrightVal = -0.08;
		brightSpeed = 0.5;
		brightMagnitude = 0.05;
		endSoul();
		// fuera Sans: batalla, alma, blasters, huesos, alarmas y su barra
		for (group in [blasterLayer, boneLayer])
			if (group != null)
			{
				for (spr in group.members) if (spr != null) FlxTween.cancelTweensOf(spr);
				fgLayer.remove(group, true);
				group.destroy();
			}
		blasterLayer = boneLayer = null;
		for (spr in [battle, soul, alarm, alarmBone, bfDodge]) destroySprite(spr);
		battle = soul = alarm = alarmBone = bfDodge = null;
		boyfriend.alpha = 1; // si se corta esquivando, nadie mas lo devuelve
		destroySansBar();
		loader.free(img(BATTLE_NM_IMAGES.concat(['sans/nmMechs/nmBone', 'sans/nmMechs/BoneAttacksNM', 'sans/Mechs/BoneAttacks',
			'sans/Mechs/DodgeAnims', 'UI/bars/sanshealthbar'])));

		loader.ensure(img(BENDY_ALT_IMAGES));
		defaultCamZoom = 0.56;
		var back:FlxSprite = makeSprite('bendy/BACKBACKgROUND');
		back.setGraphicSize(Std.int(back.width * 2));
		back.updateHitbox();
		back.screenCenter();
		back.x -= 200;
		back.y -= 160;
		back.scrollFactor.set(0.8, 0.8);
		var bg:FlxSprite = makeSprite('bendy/BackgroundwhereDEEZNUTSfitINYOmOUTH');
		bg.setGraphicSize(Std.int(bg.width * 2));
		bg.updateHitbox();
		bg.screenCenter();
		bg.scrollFactor.set(0.91, 0.91);
		var mid:FlxSprite = makeSprite('bendy/MidGrounUTS');
		mid.setGraphicSize(Std.int(mid.width * 2));
		mid.updateHitbox();
		mid.screenCenter();
		mid.scrollFactor.set(0.95, 0.95);
		for (spr in [back, bg, mid])
		{
			bgLayer.add(spr);
			bendyAltLayers.push(spr);
		}

		play.timeBar.setColors(0xff1e1e1e, 0xff7e7e7e);
		changeChars(2305);
		dad.alpha = 1;
		boyfriend.setPosition(700, 710);
		dad.setPosition(-340, 170);

		var hb = play.healthBar;
		hb.visible = !Curses.hudHidden();
		play.iconP1.visible = play.iconP2.visible = !Curses.hudHidden();
		bendyBarOverlay = makeSprite('UI/bars/bendyhealthbar');
		bendyBarOverlay.screenCenter(X);
		bendyBarOverlay.y = ClientPrefs.data.downScroll ? -35 : FlxG.height * 0.8565 - 49;
		bendyBarOverlay.visible = !Curses.hudHidden();
		play.uiGroup.insert(play.uiGroup.members.indexOf(hb) + 1, bendyBarOverlay);

		inkObj = new FlxSprite();
		inkObj.scrollFactor.set();
		inkObj.alpha = 0;
		inkObj.cameras = [camHUD];
		add(inkObj);
		snapCamera();
	}

	/** 2561: Bendy pesadilla (StageBG 'bendyNM'), que salta de un lado a otro; Espacio para cambiar de lado. */
	function bendyNMAct()
	{
		#if VIDEOS_ALLOWED
		if (video != null && video.sprite != null) video.sprite.visible = false;
		#end
		loader.ensure(img(BENDY_NM_IMAGES));
		bfFocus = true;
		canPause = true;
		nightmareChrom = nightmareShake = true;
		defaultCamZoom = 0.36;
		if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.25);
		FlxG.sound.play(Paths.sound(NM + 'bendy/flash'), 0.45);

		for (spr in bendyAltLayers) destroySprite(spr);
		bendyAltLayers = [];
		loader.free(img(BENDY_ALT_IMAGES.slice(0, 3)));
		var depths:FlxSprite = makeSprite('bendy/inkyDepths');
		depths.setGraphicSize(Std.int(depths.width * 2));
		depths.updateHitbox();
		depths.screenCenter();
		depths.x -= 220;
		depths.y += 200;
		depths.scrollFactor.set(0.6, 0.6);
		var fire:FlxSprite = makeAtlas('bendy/DespairFire', 'fire', 'Penis instance 1', 24, true);
		fire.animation.play('fire');
		fire.setGraphicSize(Std.int(fire.width * 2.3));
		fire.updateHitbox();
		fire.screenCenter();
		fire.y = 50 - 90;
		fire.scrollFactor.set(0.8, 0.8);
		var fore:FlxSprite = makeSprite('bendy/nightmareBendy_foreground');
		fore.setGraphicSize(Std.int(fore.width * 2.5));
		fore.updateHitbox();
		fore.screenCenter();
		fore.y += 450;
		fore.scrollFactor.set(0.91, 0.91);
		for (spr in [depths, fire, fore])
		{
			bgLayer.add(spr);
			bendyNMLayers.push(spr);
		}

		changeChars(2561);
		boyfriend.setPosition(1136, 821);
		dad.setPosition(-555, 14);
		dad.alpha = 1;
		play.healthBar.setColors(0xff212121, 0xffffc90a);

		// el otro BF (a la izquierda) y el otro Bendy (a la derecha), sus saltos y las flechas que avisan del lado
		boyfriendAlt = extraIn(nmMid, 'co-bfBendyNMFlip');
		boyfriendAlt.visible = false;
		nmBendyAlt = extraIn(nmMid, 'co-bendyNightmareFlip');
		nmBendyAlt.flipX = true;
		nmBendyAlt.alpha = 0;
		for (i in 0...2)
		{
			var mech:FlxSprite = new FlxSprite();
			mech.frames = Paths.getSparrowAtlas(NM + 'hidden/animations/NmBendyJump');
			mech.animation.addByPrefix('jump', 'Anim', 24, false);
			mech.animation.play('jump');
			mech.setGraphicSize(Std.int(mech.width * 3));
			mech.updateHitbox();
			mech.flipX = i == 1;
			mech.antialiasing = ClientPrefs.data.antialiasing;
			mech.visible = false;
			mech.animation.finishCallback = function(_) mech.visible = false;
			nmMid.add(mech);
			jumpMechs.push(mech);
		}
		arrowRight = makeArrow(nmBendyAlt.x, nmBendyAlt.y);
		arrowLeft = makeArrow(dad.x, dad.y);

		buildRunHud();
		runHUD.visible = !Curses.hudHidden();
		if (dad.hasAnimation('fall')) dad.playAnim('fall', true);
		dad.specialAnim = true;
		FlxG.sound.play(Paths.sound(NM + 'bendy/nmbendy_land'), 0.6);
		play.boyfriendCameraOffset[0] -= 300;
		bendyActOn = true;
		bfIsLeft = false;
		bendyOnRight = false;
		inputSpacePressed = false;
		snapCamera(false);
	}

	function makeArrow(x:Float, y:Float):FlxSprite
	{
		var arrow:FlxSprite = makeAtlas('bendy/arrowFlicker', 'idle', 'flicker', 24, false);
		arrow.setGraphicSize(Std.int(arrow.width * 2));
		arrow.updateHitbox();
		arrow.setPosition(x, y);
		arrow.alpha = 0;
		arrow.animation.finishCallback = function(_) arrow.alpha = 0;
		nmMid.add(arrow);
		return arrow;
	}

	/** HudIcon 'run' (UI/HudIconsRun): "listo" mientras se puede correr. */
	function buildRunHud()
	{
		runHUD = new FlxSprite(6, 235);
		runHUD.frames = Paths.getSparrowAtlas(NM + 'UI/HudIconsRun');
		runHUD.animation.addByPrefix('idle', 'notReady instance 1', 24, false);
		runHUD.animation.addByPrefix('run', 'ready instance 1', 24, false);
		runHUD.animation.play('idle');
		runHUD.scale.set(0.5, 0.5);
		runHUD.antialiasing = ClientPrefs.data.antialiasing;
		runHUD.scrollFactor.set();
		runHUD.cameras = [camHUD];
		add(runHUD);
	}

	function runHudAnim(name:String)
	{
		if (runHUD == null) return;
		runHUD.animation.play(name, true);
		if (name == 'run') runHUD.offset.set(27 * 0.5, 29 * 0.5);
		else runHUD.offset.set(0, 0);
	}

	/** 3075: el final con los tres gigantes. */
	function finalNMAct()
	{
		loader.ensure(img(FINAL_NM_IMAGES));
		bendyActOn = false;
		allowRunning = false;
		bfFocus = false;
		if (runHUD != null) runHUD.visible = false;
		if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.25);
		defaultCamZoom = 0.45;

		// fuera Bendy pesadilla (los de mas comparten imagen con BF y Bendy: antes del cambio, que la suelta)
		boyfriend.visible = true;
		for (char in [boyfriendAlt, nmBendyAlt])
			if (char != null)
			{
				FlxTween.cancelTweensOf(char);
				nmMid.remove(char, true);
				char.destroy();
			}
		boyfriendAlt = nmBendyAlt = null;
		for (spr in jumpMechs.concat([arrowRight, arrowLeft]).concat(bendyNMLayers)) destroySprite(spr);
		jumpMechs = [];
		bendyNMLayers = [];
		arrowRight = arrowLeft = null;
		destroySprite(runHUD);
		runHUD = null;
		if (inkObj != null)
		{
			FlxTween.cancelTweensOf(inkObj);
			remove(inkObj, true);
			inkObj.destroy();
			inkObj = null;
		}
		if (bendyBarOverlay != null)
		{
			play.uiGroup.remove(bendyBarOverlay, true);
			bendyBarOverlay.destroy();
			bendyBarOverlay = null;
		}
		loader.free(img(BENDY_NM_IMAGES.concat(BENDY_ALT_IMAGES.slice(3))));
		hideHealthBar();
		startFog();

		// fondo (x2,5; los colores giran) detras del rival
		var bgnm:FlxSprite = finalBG('finale/BGs/BGNM');
		var colors:FlxSprite = finalBG('finale/BGs/ArrowColorsNM');
		FlxTween.angle(colors, 0, 360, 8, {type: LOOPING});
		bgLayer.add(bgnm);
		bgLayer.add(colors);

		finalFocus = true;
		changeChars(3075);
		boyfriend.setPosition(398, 1017);
		dad.setPosition(1358, 492);
		dad.alpha = 1;
		dad.visible = true;
		play.healthBar.setColors(0xff212121, 0xffffc90a);

		// Cuphead gigante (el rival), Sans y Bendy gigantes, luces y suelo: en ese orden, delante del fondo y detras de BF
		remove(dadGroup, true);
		insert(members.indexOf(bgLayer) + 1, dadGroup);
		finalLayer = new FlxTypedGroup<FlxBasic>();
		insert(members.indexOf(dadGroup) + 1, finalLayer);
		nmSFinal = extraIn(finalLayer, 'co-nmSansFinal');
		nmBFinal = extraIn(finalLayer, 'co-bendyNMGiant');
		finalLayer.add(finalBG('finale/BGs/LightsNM'));
		finalLayer.add(finalBG('finale/BGs/StandNM'));
		snapCamera();
	}

	function finalBG(key:String):FlxSprite
	{
		var spr:FlxSprite = makeSprite(key);
		spr.setGraphicSize(Std.int(spr.width * 2.5));
		spr.updateHitbox();
		spr.screenCenter();
		finalBGs.push(spr);
		return spr;
	}

	/** Uno de los personajes de mas en una capa (como makeExtra). */
	function extraIn(group:FlxTypedGroup<FlxBasic>, name:String):Character
	{
		loader.ensure(lazyChars.imagesOf(name));
		var char:Character = new Character(0, 0, name);
		char.x += char.positionArray[0];
		char.y += char.positionArray[1];
		group.add(char);
		return char;
	}

	// ------------------------------------------------------------------ Cuphead pesadilla
	/** Con Cuphead pesadilla, laseres (NMcupheadBull, scale 1,65 x 1,25) en vez de guisantes. */
	override function shootOnce()
	{
		if (dad == null || dad.curCharacter != 'co-cupheadNightmare')
		{
			super.shootOnce();
			return;
		}
		var mid:FlxPoint = dad.getMidpoint();
		var flash:FlxSprite = makeAtlas('cup/bull/Cupheadshoot', 'fire', 'BulletFlashFX instance 1');
		flash.scale.set(1 / CrossedOutStage.F_CUP, 1 / CrossedOutStage.F_CUP);
		flash.offset.set(flash.frameWidth / 2, flash.frameHeight / 2);
		flash.setPosition(mid.x + 324 - 5, mid.y - 27);
		flash.animation.play('fire');
		flash.animation.finishCallback = function(_) killBullet(flash);
		fgLayer.add(flash);
		liveBullets.push(flash);

		var shot:FlxSprite = makeAtlas('cup/bull/NMcupheadBull', 'fire', 'Shot0' + FlxG.random.int(1, 5) + ' instance 1');
		shot.animation.play('fire');
		shot.scale.set(1.65, 1.25);
		shot.offset.set(shot.frameWidth / 2, shot.frameHeight / 2);
		shot.setPosition(mid.x + 700 - 85 + 15, mid.y + 270 - 55 + 5);
		mid.put();
		var hit:Bool = false;
		shot.animation.callback = function(name:String, frame:Int, index:Int)
		{
			if (frame == 6 && !hit)
			{
				hit = true;
				if (!play.cpuControlled)
				{
					healthTween(-0.0475 * pewScale);
					if (pewHits >= 10) pewScale += 0.15;
					pewHits++;
				}
			}
		};
		shot.animation.finishCallback = function(_) killBullet(shot);
		fgLayer.add(shot);
		liveBullets.push(shot);
		FlxG.sound.play(Paths.sound(NM + 'cup/attacks/pea' + FlxG.random.int(0, 5)), 0.4);
	}

	// ------------------------------------------------------------------ esquivas
	/**
	 * dodgeAttackEvent del fork: 'sans' (alarma de huesos), 'blue'/'orange' (la alarma pesadilla teñida: con azul no se
	 * pulsa, con naranja si), 'hadoken', 'hadokenNM' (DeathBlast) y 'roundabout' (bumeran; a los 0,9 s vuelve: 'rb_back').
	 * `lead`: segundos que sale antes el aviso (Cat Ears, ver dodgeAt); los huesos y las balas llegan cuando siempre.
	 */
	function nmDodge(type:String, lead:Float = 0)
	{
		if (dodgeEvent && type != 'rb_back') return;
		dodgeEvent = true;
		dodgeType = type;
		pressedSpace = false;
		canPressSpace = true;
		canPause = false;
		var dieTime:Float = Conductor.crochet / 500;
		switch (type)
		{
			case 'sans':
				if (alarm != null)
				{
					alarm.alpha = 0.9;
					alarm.animation.play('play', true);
				}
				FlxG.sound.play(Paths.sound(NM + 'sans/notice'), 0.45);
			case 'blue' | 'orange':
				if (alarmBone != null)
				{
					alarmBone.color = type == 'blue' ? 0xff1cc2ff : 0xffff9900;
					alarmBone.alpha = type == 'blue' ? 1 : 0.9;
					alarmBone.animation.play('alarm', true);
				}
				FlxG.sound.play(Paths.sound(NM + 'sans/notice'), 0.45);
			case 'rb_back':
				// de vuelta, por delante de BF
				dieTime = 0.9;
				if (bullet != null && bullet == roundabout)
				{
					midLayer.remove(roundabout, true);
					fgLayer.add(roundabout);
				}
			default:
				dieTime = type == 'roundabout' ? 0.9 : 0.7;
				if (lead > 0) play.earsCue();
				var shooter:Character = dad;
				if (type == 'roundabout' && cupheadWF != null && dad.curCharacter != 'co-cupheadNightmare') shooter = cupheadWF;
				later(lead, function()
				{
					if (type == 'hadokenNM') FlxG.sound.play(Paths.sound(NM + 'cup/pre_shoot'), 0.45);
					if (shooter == null || !shooter.exists || !shooter.hasAnimation('attack2')) return;
					shooter.playAnim('attack2', true);
					shooter.specialAnim = true;
				});
				new FlxTimer().start(0.3 + lead, function(_) fireBullet(type, shooter));
		}
		new FlxTimer().start(dieTime + lead, function(_) nmEndDodge());
	}

	function fireBullet(type:String, shooter:Character)
	{
		if (shooter == null || !shooter.exists) return;
		var spr:FlxSprite = null;
		switch (type)
		{
			case 'hadokenNM':
				if (deathBlast == null)
				{
					deathBlast = makeAtlas('cup/bull/NMcupheadAttacks', 'fire', 'DeathBlast instance 1', 24, true);
					deathBlast.scale.set(1 / F_DEATHBLAST, 1 / F_DEATHBLAST);
					fgLayer.add(deathBlast);
				}
				spr = deathBlast;
			case 'roundabout':
				if (roundabout == null)
				{
					roundabout = makeAtlas('cup/bull/Roundabout', 'fire', 'Roundabout instance 1', 24, true);
					roundabout.scale.set(1.5, 1.5);
				}
				// a la ida, detras de BF
				fgLayer.remove(roundabout, true);
				midLayer.remove(roundabout, true);
				midLayer.add(roundabout);
				spr = roundabout;
			default:
				spr = hadoken;
				hadokenHsp = 0;
		}
		if (spr == null) return;
		var mid:FlxPoint = shooter.getMidpoint();
		if (shooter == cupheadWF) spr.setPosition(mid.x - 200, mid.y + 250);
		else spr.setPosition(mid.x, mid.y - 25);
		mid.put();
		spr.offset.set(spr.frameWidth / 2, spr.frameHeight / 2);
		spr.alpha = 1;
		spr.animation.play('fire', true);
		bullet = spr;
		bulletType = type;
		bulletTime = 0;
		bulletHsp = type == 'roundabout' ? 16 : 12;
		bulletOn = true;
		chromPulse(0.01, 0.001, 0.3);
		FlxG.sound.play(Paths.sound(NM + 'cup/shoot'), 0.45);
	}

	function nmEndDodge()
	{
		var type:String = dodgeType;
		canPressSpace = false;
		var bones:Bool = type == 'sans' || type == 'blue' || type == 'orange';
		if (bones)
		{
			var spr:FlxSprite = type == 'sans' ? alarm : alarmBone;
			if (spr != null)
			{
				spr.alpha = 1;
				spr.animation.play(type == 'sans' ? 'DIE' : 'bones', true);
				spr.animation.finishCallback = function(_) spr.alpha = 0.0001;
			}
			FlxG.sound.play(Paths.sound(NM + 'sans/sansattack'), 0.45);
		}
		if (type == 'blue')
		{
			// quieto: solo un temblor (pulsar ya hizo dano en el acto)
			if (!pressedSpace) camGame.shake(0.005);
		}
		else if (dodgesIt())
		{
			FlxG.sound.play(Paths.sound(NM + (bones ? 'sans/dodge' : 'cup/dodge')));
			chromPulse(0.002, 0, 0.3);
			// el BF naranja que esquiva es el del pasillo normal; en los pesadilla, su propia animacion (si la tiene)
			if (bones && bfDodge != null && !nmHall)
			{
				bfDodge.setPosition(boyfriend.x, boyfriend.y);
				bfDodge.alpha = 1;
				bfDodge.animation.play('Dodge', true);
				boyfriend.alpha = 0.0001;
				bfDodge.animation.finishCallback = function(_)
				{
					bfDodge.alpha = 0.0001;
					boyfriend.alpha = 1;
				};
			}
			else if (boyfriend.hasAnimation('dodge'))
			{
				boyfriend.playAnim('dodge', true);
				boyfriend.specialAnim = true;
			}
		}
		else
		{
			switch (type)
			{
				case 'hadoken' | 'hadokenNM':
					healthTween(-1.0);
					bfHurt();
					FlxG.sound.play(Paths.sound(NM + 'cup/hurtBF'));
				case 'roundabout' | 'rb_back':
					healthTween(-0.6);
					bfHurt();
				default:
					healthTween(-1.0);
					if (boyfriend.hasAnimation('singUPmiss')) boyfriend.playAnim('singUPmiss', true);
			}
			camGame.shake(0.005);
		}
		if (type == 'roundabout')
		{
			nmDodge('rb_back');
			return;
		}
		new FlxTimer().start(0.6, function(_)
		{
			dodgeEvent = false;
			canPause = true;
			if (!bones && bullet != null)
			{
				bullet.alpha = 0.0001;
				bulletOn = false;
				bullet = null;
			}
		});
	}

	function bfHurt()
	{
		if (boyfriend.hasAnimation('hurt'))
		{
			boyfriend.playAnim('hurt', true);
			boyfriend.specialAnim = true;
		}
	}

	// ------------------------------------------------------------------ el alma (batalla)
	/** utmode: el alma en la caja (battleBoundaries del fork: battle + (220, 1239), 1516 x 750); BF a 0,5. */
	function startSoul(blue:Bool)
	{
		if (battle == null) return;
		if (soul == null)
		{
			loader.ensure(img(BATTLE_NM_IMAGES));
			blasterLayer = new FlxTypedGroup<FlxSprite>();
			fgLayer.add(blasterLayer);
			soul = makeSprite('sans/Mechs/soulBasic');
			fgLayer.add(soul);
			boneLayer = new FlxTypedGroup<FlxSprite>();
			fgLayer.add(boneLayer);
		}
		soulBox.set(battle.x + 220, battle.y + 1239, 1516, 750);
		FlxTween.cancelTweensOf(soul);
		FlxFlicker.stopFlickering(soul);
		soul.visible = true;
		soul.setPosition(battle.x + 940, battle.y + 1560);
		soul.velocity.set();
		soul.acceleration.set();
		soul.alpha = 0;
		FlxTween.tween(soul, {alpha: 1}, 0.25);
		FlxTween.cancelTweensOf(boyfriend, ['alpha']);
		FlxTween.tween(boyfriend, {alpha: 0.5}, 0.25);
		setSoulBlue(blue);
		soulSafe = 0;
		strumBase = [];
		// las flechas no se tocan mientras se mueve el alma (sin fallos por pulsar)
		boyfriend.stunned = true;
		// utmode de Indie Cross: con el alma, la camara es la de BF en todos los turnos (la caja se ve entera)
		play.isCameraOnForcedPos = true;
		aimSection();
	}

	function setSoulBlue(blue:Bool)
	{
		if (soul == null) return;
		soulMode = blue ? 2 : 1;
		soul.color = blue ? 0xff003cff : 0xffff0005;
		soul.acceleration.y = blue ? 900 : 0;
		soul.maxVelocity.set(0, blue ? 800 : 0);
		soul.velocity.set();
	}

	function endSoul()
	{
		if (soul == null || soulMode == 0) return;
		soulMode = 0;
		soul.velocity.set();
		soul.acceleration.set();
		FlxFlicker.stopFlickering(soul);
		soul.visible = true;
		FlxTween.cancelTweensOf(soul);
		FlxTween.tween(soul, {alpha: 0}, 0.25);
		FlxTween.cancelTweensOf(boyfriend, ['alpha']);
		boyfriend.alpha = 1;
		boyfriend.stunned = false;
		play.isCameraOnForcedPos = false;
	}

	/** El que juega (con el bot de la guitarra puesto por la cancion, el de antes). */
	function playerIsBot():Bool
		return forcedBot ? wasBot : play.cpuControlled;

	function updateSoul(elapsed:Float)
	{
		if (soul == null || soulMode == 0) return;
		if (soulSafe > 0) soulSafe -= elapsed;
		var bot:Bool = playerIsBot();
		var c:Controls = Controls.instance;
		var left:Bool = !bot && c.pressed('soul_left');
		var right:Bool = !bot && c.pressed('soul_right');
		var up:Bool = !bot && c.pressed('soul_up');
		var down:Bool = !bot && c.pressed('soul_down');
		var box:FlxRect = soulBox;
		#if debug
		if (backend.BetaTester.on)
		{
			var go:Array<Int> = backend.BetaTester.reacts() ? testSoul() : [0, 0];
			left = go[0] < 0;
			right = go[0] > 0;
			up = go[1] < 0;
			down = go[1] > 0;
		}
		#end
		if (soulMode == 1)
		{
			// roja: cuatro direcciones a 650 px/s; lo que se salga de la caja no se mueve
			var sp:Float = 650 * elapsed;
			var ox:Float = soul.x;
			var oy:Float = soul.y;
			if (left) soul.x -= sp;
			if (right) soul.x += sp;
			if (up) soul.y -= sp;
			if (down) soul.y += sp;
			if (soul.x < box.x || soul.x + soul.width > box.right) soul.x = ox;
			if (soul.y < box.y || soul.y + soul.height > box.bottom) soul.y = oy;
		}
		else
		{
			// azul: gravedad 900, caida maxima 800, 400 px/s a los lados y salto de 775 desde el suelo
			var floor:Float = box.bottom - soul.height;
			soul.velocity.x = left ? -400 : (right ? 400 : 0);
			if (up && soul.y >= floor - 0.5) soul.velocity.y = -775;
			if (soul.x < box.x) soul.x = box.x;
			if (soul.x + soul.width > box.right) soul.x = box.right - soul.width;
			if (soul.y > floor)
			{
				soul.y = floor;
				if (soul.velocity.y > 0) soul.velocity.y = 0;
			}
			if (soul.y < box.y)
			{
				soul.y = box.y;
				if (soul.velocity.y < 0) soul.velocity.y = 0;
			}
		}
		if (bot || soulSafe > 0) return;
		for (b in blasterLayer.members)
		{
			if (b == null || !b.alive || b.alpha < 1 || b.animation.curAnim == null || b.animation.curAnim.curFrame < 28) continue;
			var r:FlxRect = trimmed(b);
			if (soulTouches(b, Math.max(r.x, BEAM_X), Math.max(r.y, BEAM_TOP), r.right, Math.min(r.bottom, BEAM_BOTTOM))) soulHit();
			r.put();
		}
		for (bone in boneLayer.members)
		{
			if (bone == null || !bone.alive || bone.animation.curAnim == null || bone.animation.curAnim.name != 'bone') continue;
			var r:FlxRect = trimmed(bone);
			if (soulTouches(bone, r.x, r.y, r.right, r.bottom)) soulHit();
			r.put();
		}
	}

	/** Lo que se ve del fotograma actual (Sparrow recorta lo transparente), en coordenadas del fotograma. */
	function trimmed(spr:FlxSprite):FlxRect
	{
		var frame = spr.frame;
		if (frame == null) return FlxRect.get();
		return FlxRect.get(frame.offset.x, frame.offset.y, frame.frame.width, frame.frame.height);
	}

	/** El centro del alma (con un radio) dentro de ese rectangulo del fotograma de spr: deshace posicion, giro y escala. */
	function soulTouches(spr:FlxSprite, x0:Float, y0:Float, x1:Float, y1:Float):Bool
	{
		if (x1 <= x0 || y1 <= y0 || soulSafe > 0) return false;
		var radius:Float = soul.width * 0.3;
		var dx:Float = soul.x + soul.width / 2 - (spr.x - spr.offset.x + spr.origin.x);
		var dy:Float = soul.y + soul.height / 2 - (spr.y - spr.offset.y + spr.origin.y);
		if (spr.angle != 0)
		{
			var a:Float = spr.angle * Math.PI / 180;
			var cos:Float = Math.cos(a);
			var sin:Float = Math.sin(a);
			var rx:Float = dx * cos + dy * sin;
			dy = -dx * sin + dy * cos;
			dx = rx;
		}
		var sx:Float = Math.abs(spr.scale.x);
		var sy:Float = Math.abs(spr.scale.y);
		var lx:Float = dx / sx + spr.origin.x;
		var ly:Float = dy / sy + spr.origin.y;
		if (spr.flipX) lx = spr.frameWidth - lx;
		var rx:Float = radius / sx;
		var ry:Float = radius / sy;
		return lx + rx > x0 && lx - rx < x1 && ly + ry > y0 && ly - ry < y1;
	}

	#if debug
	/** Cuando salen los huesos del suelo (segundos de cancion); el beta tester ve la alarma y los cuenta. */
	var testBones:Array<Float> = [];

	/**
	 * El alma del beta tester (26/12/2026). Roja: espera quieta y se aparta en el ultimo momento, para que el rayo siguiente no le apunte ya arrinconada (los rayos vienen
	 * casi en horizontal: solo sube y baja). Azul: salta 0,62 s antes de los huesos: suben de golpe
	 * (hay que saltar al menos 0,3 s antes, y la alarma sale 0,74 s antes).
	 */
	function testSoul():Array<Int>
	{
		var speed:Float = play.playbackRate;
		var floor:Float = soulBox.bottom - soul.height;
		if (soulMode == 2)
		{
			var now:Float = Conductor.songPosition / 1000;
			return [0, Lambda.exists(testBones, at -> at - now > 0 && at - now < 0.62 * speed) && soul.y >= floor - 0.5 ? -1 : 0];
		}
		// de donde a donde no puede estar el alma cada 0,02 s
		var danger:Array<Array<Float>> = [for (_ in 0...85) []];
		for (b in blasterLayer.members)
		{
			if (b == null || !b.alive || b.animation.curAnim == null) continue;
			var a:Float = b.angle * Math.PI / 180;
			var dx:Float = soul.x + soul.width / 2 - (b.x - b.offset.x + b.origin.x);
			var middle:Float = b.y - b.offset.y + b.origin.y - soul.height / 2 + dx * Math.tan(a);
			for (i in 0...85)
			{
				var frame:Float = b.animation.curAnim.curFrame + (@:privateAccess b.animation.curAnim._frameTimer + i * 0.02 * speed) * 27;
				for (slip in [-0.3, 0.3])
				{
					var at:Int = Std.int(frame + slip);
					if (at < 28 || at >= b.animation.curAnim.numFrames) continue;
					var next = b.frames.frames[b.animation.curAnim.frames[at]];
					var radius:Float = soul.width * 0.3 + 4;
					danger[i].push(middle + (Math.max(next.offset.y, BEAM_TOP) - b.origin.y) * b.scale.y - radius);
					danger[i].push(middle + (Math.min(next.offset.y + next.frame.height, BEAM_BOTTOM) - b.origin.y) * b.scale.y + radius);
				}
			}
		}
		// golpes si espera `wait` pasos, se mueve `len` y se queda
		function hits(wait:Int, len:Int, dir:Int):Int
		{
			var y:Float = soul.y;
			var n:Int = 0;
			for (i in 0...85)
			{
				if (i > wait && i <= wait + len) y = FlxMath.bound(y + dir * 13, soulBox.y, floor);
				var k:Int = 0;
				while (k < danger[i].length)
				{
					if (y > danger[i][k] && y < danger[i][k + 1]) n++;
					k += 2;
				}
			}
			return n;
		}
		var best:Int = hits(0, 0, 0);
		var go:Int = 0;
		var wait:Int = 64;
		while (best > 0 && wait >= 0)
		{
			for (len in 1...36) for (dir in [-1, 1])
			{
				var n:Int = hits(wait, len, dir);
				if (n >= best) continue;
				best = n;
				go = wait <= 4 ? dir : 0; // con un par de fotogramas de adelanto
			}
			wait -= 2;
		}
		return [0, go];
	}
	#end

	/** getHurt: 1 de vida y 1,5 s sin dano (el alma parpadea). */
	function soulHit()
	{
		#if debug if (backend.BetaTester.on) trace('GOLPE ${Math.round(Conductor.songPosition / 100) / 10} alma ${soulMode == 2 ? 'azul' : 'roja'} en ${Math.round(soul.x - soulBox.x)},${Math.round(soul.y - soulBox.y)}, rayos ${blasterLayer.countLiving()}, huesos ${boneLayer.countLiving()}'); #end
		soulSafe = 1.5;
		healthTween(-1.0);
		FlxG.sound.play(Paths.sound(NM + 'sans/hurt'));
		FlxFlicker.flicker(soul, 1.5, 0.1, true);
	}

	/** Gaster Blaster (5b52f0): sale a la izquierda de la caja apuntando al alma; a partir del fotograma 28 dispara. */
	function spawnBlaster()
	{
		if (soul == null || battle == null || soulMode == 0) return;
		FlxG.sound.play(Paths.sound(NM + 'sans/readygas'), 0.45);
		var b:FlxSprite = new FlxSprite(battle.x - 2450, soul.y - 150);
		b.frames = Paths.getSparrowAtlas(NM + 'sans/Mechs/Gaster_blasterss');
		b.animation.addByPrefix('boom', 'fefe instance 1', 27, false);
		b.animation.play('boom');
		b.antialiasing = ClientPrefs.data.antialiasing;
		b.flipX = FlxG.random.bool(50);
		fitNoHitbox(b, F_BLASTER);
		b.height *= 0.8;
		b.alpha = 0.999999;
		var ang:Float = Math.atan((soul.y - b.y) / (soul.x - b.x)) * 180 / Math.PI;
		b.angle = ang;
		b.y += ang * 2;
		b.animation.callback = function(name:String, frame:Int, index:Int)
		{
			if (frame >= 28 && b.alpha < 1) blasterFire(b);
		};
		b.animation.finishCallback = function(_) b.kill();
		blasterLayer.add(b);
	}

	function blasterFire(b:FlxSprite)
	{
		b.alpha = 1;
		FlxG.sound.play(Paths.sound(NM + 'sans/shootgas'), 0.45);
		camGame.shake(0.015, 0.1);
		camHUD.shake(0.005, 0.1);
		FlxTween.cancelTweensOf(this, ['chromVal']);
		chromVal = 0.01;
		FlxTween.tween(this, {chromVal: 0}, FlxG.random.float(0.05, 0.12));
		if (backend.Cards.on('purple') || play.blockOn('purple')) return; // carta o bloque morado: las flechas no se mueven
		// las flechas del jugador se sacuden y vuelven a su sitio en 0,4 s
		var i:Int = 0;
		for (strum in play.playerStrums)
		{
			if (strumBase.length <= i) strumBase.push([strum.x, strum.y, strum.angle]);
			var base:Array<Float> = strumBase[i++];
			FlxTween.cancelTweensOf(strum, ['x', 'y', 'angle']);
			strum.x = base[0] + FlxG.random.float(15, 30) * (FlxG.random.bool(50) ? 1 : -1);
			strum.y = base[1] + FlxG.random.float(15, 30) * (FlxG.random.bool(50) ? 1 : -1);
			strum.angle = base[2] + FlxG.random.float(15, 45) * (FlxG.random.bool(50) ? 1 : -1);
			FlxTween.tween(strum, {x: base[0], y: base[1], angle: base[2]}, 0.4, {ease: FlxEase.cubeOut});
		}
	}

	/** createBones('bottom') (5c80b0): alarma en el suelo de la caja y, a los dos pulsos, los huesos (hay que saltar). */
	function spawnBones()
	{
		if (soul == null || soulMode == 0) return;
		loader.ensure(img(['sans/nmMechs/nmBone']));
		FlxG.sound.play(Paths.sound(NM + 'sans/notice'), 0.45);
		var bone:FlxSprite = new FlxSprite(soulBox.x - 1, soulBox.y + 485);
		bone.frames = Paths.getSparrowAtlas(NM + 'sans/nmMechs/nmBone');
		bone.animation.addByPrefix('alarm', 'alarm', 24, true);
		bone.animation.addByPrefix('bone', 'bones', 27, false);
		bone.animation.play('alarm');
		bone.antialiasing = ClientPrefs.data.antialiasing;
		bone.setGraphicSize(Std.int(bone.width * 2));
		bone.updateHitbox();
		bone.scale.y -= 0.2;
		boneLayer.add(bone);
		#if debug testBones = [for (at in testBones) if (at > Conductor.songPosition / 1000 - 1) at].concat([(Conductor.songPosition + Conductor.crochet * 2) / 1000]); #end
		new FlxTimer().start(Conductor.crochet / 500, function(_)
		{
			if (!bone.exists || !bone.alive) return;
			FlxG.sound.play(Paths.sound(NM + 'sans/sansattack'), 0.45);
			bone.animation.play('bone', true);
			bone.x -= 23;
			bone.y -= 23;
			bone.animation.finishCallback = function(_) bone.kill();
		});
	}

	// ------------------------------------------------------------------ Bendy pesadilla
	/** bendyJumpAttack (5b4530): salta, al segundo avisa del lado con la flecha, a los 1,95 s cae ahi. Con las Cat Ears, la flecha sale al
		medio segundo (todo lo demas, igual). */
	function bendyJump()
	{
		if (!bendyActOn || nmBendyAlt == null) return;
		var right:Bool = FlxG.random.bool(50);
		runHudAnim('run');
		allowRunning = true;
		FlxG.sound.play(Paths.sound(NM + 'bendy/nmbendy_jump'), 0.6);
		new FlxTimer().start(0.3, function(_)
		{
			camGame.shake(0.01, 0.13);
			camHUD.shake(0.01, 0.13);
		});
		nmBendyAlt.alpha = 0;
		dad.alpha = 0;
		for (mech in jumpMechs)
		{
			mech.visible = true;
			mech.animation.play('jump', true);
		}
		new FlxTimer().start(1.0 - play.warnAhead(), function(_)
		{
			var arrow:FlxSprite = right ? arrowRight : arrowLeft;
			if (!bendyActOn || arrow == null) return;
			arrow.alpha = 1;
			arrow.animation.play('idle', true);
			play.earsCue();
		});
		new FlxTimer().start(1.0, function(_)
		{
			if (!bendyActOn) return;
			new FlxTimer().start(0.6, function(_)
			{
				runHudAnim('idle');
				allowRunning = false;
			});
			new FlxTimer().start(0.95, function(_) bendyLand(right));
			// el bot se aparta
			if (play.autoMechanics && !CrossedOutStage.noDodge && bfIsLeft != right) new FlxTimer().start(0.1, function(_) if (allowRunning) bfMechDodge());
			// carta o bloque cafe: si nadie lo ha hecho ya, tambien (correr tarda 0,5 s y Bendy cae a los 0,95)
			if (!play.cpuControlled || CrossedOutStage.noDodge) new FlxTimer().start(0.25, function(_)
				if (allowRunning && !inputSpacePressed && bendyActOn && bfIsLeft != right && play.autoDodge()) bfMechDodge());
		});
		new FlxTimer().start(2.0, function(_) if (bendyActOn) FlxG.sound.play(Paths.sound(NM + 'bendy/nmbendy_land'), 0.6));
	}

	function bendyLand(right:Bool)
	{
		if (!bendyActOn || nmBendyAlt == null) return;
		bendyOnRight = right;
		var lander:Character = right ? nmBendyAlt : dad;
		dad.alpha = right ? 0 : 1;
		nmBendyAlt.alpha = right ? 1 : 0;
		lander.playAnim('fall', true);
		lander.specialAnim = true;
		// si cae donde esta BF, muerte
		new FlxTimer().start(0.1, function(_)
		{
			if (!bendyActOn || bfIsLeft == bendyOnRight || (play.cpuControlled && !CrossedOutStage.noDodge)) return;
			if (healthTweenObj != null) healthTweenObj.cancel();
			play.health -= 999;
		});
	}

	/** bfMechDodge: Espacio. Mientras Bendy esta en el aire, BF corre al otro lado; si no, esquiva. */
	function bfMechDodge()
	{
		useHudIcon(dodgeIcon);
		inputSpacePressed = true;
		var from:Character = bfIsLeft ? boyfriendAlt : boyfriend;
		if (allowRunning && boyfriendAlt != null)
		{
			allowRunning = false;
			runHudAnim('idle');
			if (from.hasAnimation('running'))
			{
				from.playAnim('running', true);
				from.specialAnim = true;
			}
			new FlxTimer().start(0.5, function(_)
			{
				inputSpacePressed = false;
				if (!bendyActOn || boyfriendAlt == null) return;
				bfIsLeft = !bfIsLeft;
				boyfriend.visible = !bfIsLeft;
				boyfriendAlt.visible = bfIsLeft;
				for (char in [boyfriend, boyfriendAlt])
				{
					char.specialAnim = false;
					char.dance();
				}
			});
		}
		else
		{
			if (from != null && from.hasAnimation('dodge'))
			{
				from.playAnim('dodge', true);
				from.specialAnim = true;
			}
			new FlxTimer().start(0.85, function(_) inputSpacePressed = false);
		}
	}

	// ------------------------------------------------------------------ notas y camara
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		// con BF a la izquierda canta el otro
		if (boyfriendAlt != null && boyfriendAlt.visible && !note.noAnimation && !boyfriendAlt.specialAnim) singExtra(boyfriendAlt, note);
	}

	override function opponentNoteHit(note:Note)
	{
		var sustain:Bool = note.isSustainNote;
		// un rival sin "-alt" (el Sans de la batalla pesadilla) canta la normal: Psych no la pone si no existe
		if (note.animSuffix != '' && !note.noAnimation && !note.gfNote && dad != null)
		{
			var sing:String = play.singAnimations[Std.int(Math.abs(Math.min(play.singAnimations.length - 1, note.noteData)))];
			if (!dad.hasAnimation(sing + note.animSuffix) && dad.hasAnimation(sing) && !(sustain && dad.getAnimationName() == sing))
			{
				dad.playAnim(sing, true);
				dad.holdTimer = 0;
			}
		}
		switch (note.noteType)
		{
			case 'pewpewMothaFucka':
				if (!sustain && cupheadAssets) chaser(dad, 35, 0.7);
			case 'cupSing':
				singExtra(cupheadWF, note);
				if (!sustain) chaser(cupheadWF, 25, 0.5);
			case 'finalBSing' | 'BendyP' | 'nmBSing':
				singExtra(nmBFinal, note);
			case 'finalSSing' | 'SansP' | 'nmSSing':
				singExtra(nmSFinal, note);
		}
		// songType 1: el otro Bendy canta lo mismo (se ve cuando esta a la derecha)
		if (nmBendyAlt != null && !nmBendyAlt.specialAnim && !note.noAnimation) singExtra(nmBendyAlt, note);
		if (nightmareShake)
		{
			camGame.shake(0.015, 0.1);
			camHUD.shake(0.005, 0.1);
		}
		if (!focusOnBF() && !dodgeEvent) nudgeCamera(note.noteData);
	}

	override function focusOnBF():Bool
	{
		if (bfFocus) return true;
		return super.focusOnBF();
	}

	override function aimSection()
	{
		if (!bfFocus)
		{
			super.aimSection();
			return;
		}
		aimCamera(false);
		baseFollow.set(camFollow.x, camFollow.y);
	}

	/** En el final, los dos turnos miran al mismo punto: el del rival, 100 px mas arriba; el de BF, 150 mas abajo. */
	override function aimCamera(isDad:Bool)
	{
		super.aimCamera(isDad);
		if (!finalFocus) return;
		var point:Array<Float> = bfCamera();
		if (point != null) camFollow.setPosition(point[0], point[1] + (isDad ? -100 : 150));
	}

	/** La guitarra, en la batalla pesadilla, lleva la formula de siempre (el punto fijo es el de la normal). */
	override function bfCamera():Array<Float>
	{
		if (boyfriend != null && boyfriend.curCharacter == 'co-bfGuitarNormal') return null;
		return super.bfCamera();
	}

	/** Con el alma fuera, la camara no se mueve con las notas. */
	override function nudgeCamera(data:Int)
	{
		if (soulMode == 0) super.nudgeCamera(data);
	}

	override function beatHit()
	{
		super.beatHit();
		for (char in [nmSFinal, nmBFinal, nmBendyAlt, boyfriendAlt])
			if (char != null && curBeat % char.danceEveryNumBeats == 0 && !char.getAnimationName().startsWith('sing') && !char.specialAnim)
				char.dance();
		// con el alma, BF (aturdido para que no se pulsen flechas) sigue bailando
		if (soulMode > 0 && boyfriend != null && curBeat % boyfriend.danceEveryNumBeats == 0 && !boyfriend.specialAnim)
			boyfriend.dance();
	}

	override function destroy()
	{
		soulBox.put();
		super.destroy();
	}
}
