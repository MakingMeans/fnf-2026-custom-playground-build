package states.stages;

import flixel.FlxBasic;
import objects.Character;
import objects.Note;
import states.stages.extras.ChomaMechanics;
import states.stages.extras.IndieHud;
import states.stages.objects.IndieGameOvers;
import substates.GameOverSubstate;
import states.stages.objects.BackgroundImageLoader;

/**
 * Choma (Indie Cross: Crossed Out, GameBanana 633697), escenario "choma", modo "Choma based" (chomaStageType 0): las
 * cuatro cajas (Sans arriba a la izquierda, Cuphead arriba a la derecha, BF abajo a la izquierda, Bendy abajo a la
 * derecha) en una camara propia (camChoma) entre camGame y camHUD. Sale de descifrar el exe del mod (no hay codigo
 * publicado); detalle en `docs/SONG_PORTS.md` (Crossed Out y Choma).
 *  - Cada caja tiene su fondo y un velo negro encima (bfOverlay, cupOverlay...) que se aclara o se aparta cuando canta
 *    su personaje; los textos ("Crossed Out", "Chomastered", "Guitar Solo") entran y salen por pasos.
 *  - Canta quien dice el tipo de nota: sin tipo Cuphead, nmSSing Sans, nmBSing Bendy, chomaDuet Cuphead y Sans; las
 *    del jugador, BF (y su version con guitarra, del paso 2048 al 2304).
 *  - Paso 3062: los tres en version pesadilla (NM) y fondos NM; paso 3328: los NM nuevos, mas grandes.
 *  - Los BF y rival de Psych (los del chart) estan escondidos, como en el fork: los de las cajas son del escenario.
 *  - Los personajes de cada fase se cargan en otro hilo (BackgroundImageLoader) antes de hacer falta y los que ya no
 *    salen se sueltan.
 *  - En el mapa lleva mecanicas nuestras hechas con cosas del mismo mod (ChomaMechanics, 29/12/2026); en Freeplay, como en el mod.
 * Fuera (ver la spec): el modo "Stage based" (chomaStageType 1), la version Nightmare y el aura (doTheAura).
 */
@:access(states.PlayState)
class ChomaStage extends BaseStage
{
	static inline final IMG:String = 'crossedout/hidden/Choma/';
	static inline final CHAR_IMG:String = 'characters/crossedout/';

	static final NM_CHARS:Array<String> = ['co-chomaCupheadNM', 'co-chomaSansNM', 'co-chomaBendyNM'];
	static final NM_NEW_CHARS:Array<String> = ['co-chomaCupheadNMNew', 'co-chomaSansNMNew', 'co-chomaBendyNMNew'];

	/** Cuando se piden (en otro hilo) las texturas de cada cambio: ~12-16 s antes. */
	var charPlan:Array<{step:Int, names:Array<String>}> = [
		{step: 1900, names: ['co-chomaBFGuitar']},
		{step: 2900, names: NM_CHARS},
		{step: 3200, names: NM_NEW_CHARS}
	];
	/** Pasos con un cambio de personajes: en los 1,5 s de antes se suben las texturas aunque haya notas. */
	var needSteps:Array<Int> = [2048, 3062, 3328];
	var nextPlan:Int = 0;

	var camChoma:FlxCamera;
	/** Todo lo de camChoma, en el orden del fork (los personajes que cambian se quedan en la capa del que habia). */
	var layer:FlxTypedGroup<FlxBasic>;

	var sansBGNM:FlxSprite;
	var cupBGNM:FlxSprite;
	var bendyBGNM:FlxSprite;
	var icons:FlxSprite;
	var blackBF:FlxSprite;
	var blackBendy:FlxSprite;
	var blackSans:FlxSprite;
	var blackCup:FlxSprite;
	var whiteOverlay:FlxSprite;
	var text1B:FlxSprite;
	var text1T:FlxSprite;
	var text2B:FlxSprite;
	var text2T:FlxSprite;
	var guitarText:FlxSprite;
	var finalWords:FlxSprite;
	var finalChoma:FlxSprite;
	var finalWordsPos:Float = 0;
	var finalChomaPos:Float = 0;

	var cup:Character;
	var sans:Character;
	var bendy:Character;
	var bf:Character;
	var bfG:Character;

	var loader:BackgroundImageLoader;
	/** Huesos, tinta y almas: solo en el mapa. */
	var mechanics:ChomaMechanics;
	var stepMs:Float = 0;
	var lastStep:Int = 0;
	var bumpRate:Int = 8;
	var bumpForce:Float = 1;
	var noteTimes:Array<Float> = [];
	var noteIndex:Int = 0;

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	override function create()
	{
		stepMs = 60000 / PlayState.SONG.bpm / 4;
		replaySteps = true;
		GameOverSubstate.custom = new CupheadGameOver(); // en el mod, la carta de Cuphead sale aqui toda la cancion
		loader = new BackgroundImageLoader();

		// camaras del fork en Choma: camGame, camChoma (las cajas), camHUD, camOther
		camChoma = new FlxCamera();
		camChoma.bgColor.alpha = 0;
		FlxG.cameras.remove(camHUD, false);
		FlxG.cameras.remove(camOther, false);
		FlxG.cameras.add(camChoma, false);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camOther, false);

		layer = new FlxTypedGroup<FlxBasic>();
		add(layer);

		box('backgrounds');
		sansBGNM = box('backgroundsSansNM', 0);
		sans = makeChar('co-chomaSans', 142, 60);
		box('backgroundsCup');
		cupBGNM = box('backgroundsCupNM', 0);
		cup = makeChar('co-chomaCuphead', 746, 48);
		box('backgroundsBendo');
		bendyBGNM = box('backgroundsBendoNM', 0);
		bendy = makeChar('co-chomaBendy', 890, 388);
		box('backgroundsBoyfriend');
		bf = makeChar('co-chomaBF', 21, 410, true);
		box('Boxes');
		icons = box('iconShit');
		blackBF = box('bfOverlay', 0.6);
		blackBendy = box('bendyOverlay');
		blackSans = box('sansOverlay');
		blackCup = box('cupOverlay', 0.6);
		whiteOverlay = box('whiteOverlay', 0);
		text1B = box('texts/Text1B', 0);
		text1T = box('texts/Text1T', 0);
		text2B = box('texts/chomaONE', 0);
		text2T = box('texts/crossedOutTwo', 0);
		guitarText = box('texts/guitarText', 0);
		// las palabras del final esperan fuera de la pantalla (arriba y a la derecha) hasta el paso 2560
		finalWords = box('texts/crossedOutThreeLeft');
		finalChoma = box('texts/crossedOutThreeRight');
		finalWordsPos = finalWords.y;
		finalChomaPos = finalChoma.x;
		finalWords.y -= 1000;
		finalChoma.x += 1000;
	}

	override function createPost()
	{
		// el fork esconde al BF y al rival del chart: los que se ven son los de las cajas
		if (boyfriend != null) boyfriend.visible = false;
		if (dad != null) dad.visible = false;
		for (note in play.unspawnNotes)
		{
			note.noAnimation = true;
			note.noMissAnimation = true;
			if (note.mustPress && !note.ignoreNote) noteTimes.push(note.strumTime);
		}
		noteTimes.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		buildHud();
		if (ChomaMechanics.wanted()) mechanics = new ChomaMechanics(play, loader);

		// el golpe de camara es el de bumprates.json (setBumpRate), no el de cada seccion de Psych
		play.camZoomingMult = 0;
		play.camZooming = true;
	}

	var indieHud:IndieHud;

	/** Ni la barra de vida ni sus iconos se ven en Choma (los del dibujo son los de la imagen iconShit); la puntuacion, donde en Crossed Out. */
	function buildHud()
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var hb = play.healthBar;
		hb.barWidth = 612;
		hb.barHeight = 20;
		hb.setPosition(330, down ? 45 : 648);
		hb.regenerateClips();
		hb.visible = false;
		play.iconP1.visible = play.iconP2.visible = false;
		play.scoreTxt.y = hb.y + 44;
		play.timeBar.setColors(0xffab164a, 0xff808080);
		indieHud = new IndieHud(play);
	}

	/** Imagen de 1280x720 del fork, centrada en camChoma. */
	function box(key:String, alpha:Float = 1):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(IMG + key));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.screenCenter();
		spr.alpha = alpha;
		spr.cameras = [camChoma];
		layer.add(spr);
		return spr;
	}

	function makeChar(name:String, x:Float, y:Float, player:Bool = false, add:Bool = true):Character
	{
		var char:Character = new Character(x, y, name, player);
		char.cameras = [camChoma];
		if (add) layer.add(char);
		return char;
	}

	/** Cambia un personaje por otro en su misma capa: el add del fork cae en el hueco que deja su remove, asi que el marco lo recorta. */
	function swapChar(old:Character, name:String, x:Float, y:Float):Character
	{
		var at:Int = layer.members.indexOf(old);
		if (old != null)
		{
			layer.remove(old, true);
			old.destroy();
		}
		var char:Character = makeChar(name, x, y, false, at < 0);
		if (at >= 0) layer.insert(at, char);
		return char;
	}

	static inline function charImage(name:String):String
		return CHAR_IMG + name;

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (play == null || play.endingSong) return;

		var pos:Float = Conductor.songPosition;
		while (nextPlan < charPlan.length && charPlan[nextPlan].step * stepMs <= pos)
			loader.request(charPlan[nextPlan++].names.map(charImage));
		if (quiet(pos) || urgent(pos)) loader.update();
		if (mechanics != null) mechanics.update(elapsed);

		// BF vuelve al idle como el de Psych (playerDance): sin teclas pulsadas o con el bot
		if (play.generatedMusic && (play.cpuControlled || !keyHeld()))
		{
			playerDance(bf);
			playerDance(bfG);
		}
	}

	function keyHeld():Bool
	{
		for (key in play.keysArray)
			if (play.controls.pressed(key)) return true;
		return false;
	}

	function playerDance(char:Character)
	{
		if (char == null) return;
		var anim:String = char.getAnimationName();
		if (char.holdTimer > Conductor.stepCrochet * 0.0011 / play.playbackRate * char.singDuration && anim.startsWith('sing')
			&& !anim.endsWith('miss'))
			char.dance();
	}

	function quiet(pos:Float):Bool
	{
		while (noteIndex < noteTimes.length && noteTimes[noteIndex] < pos - 150) noteIndex++;
		return noteIndex >= noteTimes.length || noteTimes[noteIndex] > pos + 400;
	}

	function urgent(pos:Float):Bool
	{
		for (s in needSteps)
		{
			var t:Float = s * stepMs - pos;
			if (t > 0 && t < 1500) return true;
		}
		return false;
	}

	// ------------------------------------------------------------------ pasos
	override function stepHit()
	{
		// si un fotograma largo se salta pasos, se hacen todos en orden
		while (lastStep < curStep)
			doStep(++lastStep);
	}

	function doStep(s:Int)
	{
		switch (s)
		{
			case 1 | 128:
				// al principio la caja del que canta se aclara y la del otro se oscurece
				FlxTween.tween(blackCup, {alpha: 0}, 0.25);
				FlxTween.tween(blackBF, {alpha: 0.5}, 0.25);
			case 64 | 192:
				FlxTween.tween(blackCup, {alpha: 0.5}, 0.25);
				FlxTween.tween(blackBF, {alpha: 0}, 0.25);
			case 257:
				FlxTween.tween(blackCup, {alpha: 0}, 0.25);
				FlxTween.tween(blackBF, {alpha: 0}, 0.25);
				FlxTween.tween(text1B, {alpha: 1}, 0.25);
				FlxTween.tween(text1T, {alpha: 1}, 0.25);
			case 764 | 766:
				bf.playAnim('laugh', true);
				bf.specialAnim = true;
			case 1018:
				FlxTween.tween(blackCup, {alpha: 1}, 0.25);
			case 1020:
				FlxTween.tween(text1B, {y: text1B.y + 1000}, 0.4);
				FlxTween.tween(text1T, {alpha: 0}, 0.25);
			case 1024:
				// entra Sans
				FlxTween.tween(blackSans, {alpha: 0.65}, 0.25);
				play.timeBar.setColors(0xff254b78, 0xff7e7e7e);
			case 1274:
				FlxTween.tween(text2B, {alpha: 1}, 0.5);
			case 1276:
				FlxTween.tween(text2T, {alpha: 1}, 0.5);
			case 1280:
				FlxTween.tween(blackSans, {alpha: 0}, 0.25);
			case 1784:
				FlxTween.tween(text2B, {y: text2B.y + 1000}, 0.25);
			case 1790:
				FlxTween.tween(text2T, {y: text2T.y + 300}, 0.4);
			case 1792:
				// el fork mueve la x a "y + 1000" (se va por la derecha y deja ver a Cuphead): igual
				FlxTween.tween(blackCup, {x: blackCup.y + 1000}, 0.25);
			case 2048:
				// solo de guitarra: BF con guitarra
				blackCup.alpha = 0;
				blackCup.screenCenter();
				loader.ensure([charImage('co-chomaBFGuitar')]);
				bfG = makeChar('co-chomaBFGuitar', 21, 410, true, false);
				layer.insert(layer.members.indexOf(bf) + 1, bfG);
				bf.visible = false;
			case 2060:
				FlxTween.tween(blackCup, {alpha: 0.65}, 1);
				FlxTween.tween(blackSans, {alpha: 0.65}, 1);
			case 2080:
				FlxTween.tween(guitarText, {alpha: 1}, 0.25);
			case 2285:
				FlxTween.tween(blackCup, {alpha: 1}, 1);
				FlxTween.tween(blackSans, {alpha: 1}, 1);
			case 2300:
				FlxTween.tween(guitarText, {alpha: 0}, 0.25);
				FlxTween.tween(text2T, {y: text2T.y - 1000}, 0.4);
			case 2304:
				// entra Bendy y BF suelta la guitarra
				FlxTween.tween(blackBendy, {y: blackBendy.y + 1000}, 0.4);
				bf.visible = true;
				if (bfG != null)
				{
					layer.remove(bfG, true);
					bfG.destroy();
					bfG = null;
					loader.free([charImage('co-chomaBFGuitar')]);
				}
			case 2560:
				FlxTween.tween(finalChoma, {x: finalChomaPos}, 0.25);
				FlxTween.tween(finalWords, {y: finalWordsPos}, 0.25);
			case 3062:
				nightmare();
			case 3311:
				for (black in [blackBendy, blackCup, blackSans]) black.screenCenter();
			case 3328:
				nightmareNew();
			case 3580:
				for (black in [blackBendy, blackCup, blackSans])
					FlxTween.tween(black, {alpha: 1}, 0.5);
			case 3583:
				canPause = false;
			case 3590:
				FlxG.cameras.flash(FlxColor.BLACK, 1.5);
		}
	}

	/** Paso 3062 (dos funciones del fork seguidas): fondos y personajes de pesadilla, iconos NM. */
	function nightmare()
	{
		cupBGNM.alpha = 1;
		sansBGNM.alpha = 1;
		FlxTween.tween(finalChoma, {alpha: 0}, 0.5);
		FlxTween.tween(finalWords, {alpha: 0}, 0.5);
		icons.loadGraphic(Paths.image(IMG + 'iconShitNM'));
		icons.screenCenter();
		loader.ensure(NM_CHARS.map(charImage));
		cup = swapChar(cup, 'co-chomaCupheadNM', 746, 48);
		sans = swapChar(sans, 'co-chomaSansNM', 142, 60);

		blackBendy.screenCenter();
		blackBendy.alpha = 1;
		bendyBGNM.alpha = 1;
		bendy = swapChar(bendy, 'co-chomaBendyNM', 890, 388);
		for (black in [blackBendy, blackCup, blackSans])
			FlxTween.tween(black, {alpha: 0}, 0.35);
		// el Cuphead normal lo sigue usando el rival escondido del chart: ese no se suelta
		loader.free([charImage('co-chomaSans'), charImage('co-chomaBendy'), IMG + 'iconShit']);
	}

	/** Paso 3328: destello blanco y los NM nuevos, mas grandes (el marco los recorta). */
	function nightmareNew()
	{
		loader.ensure(NM_NEW_CHARS.map(charImage));
		cup = swapChar(cup, 'co-chomaCupheadNMNew', 780, -120);
		sans = swapChar(sans, 'co-chomaSansNMNew', 142, -180);
		bendy = swapChar(bendy, 'co-chomaBendyNMNew', 890, 388);
		if (ClientPrefs.data.flashing)
		{
			whiteOverlay.alpha = 1;
			FlxTween.tween(whiteOverlay, {alpha: 0}, 0.5);
		}
		loader.free(NM_CHARS.map(charImage));
	}

	// ------------------------------------------------------------------ notas
	override function opponentNoteHit(note:Note)
	{
		switch (note.noteType)
		{
			case 'nmSSing':
				sing(sans, note);
			case 'nmBSing':
				sing(bendy, note);
			case 'chomaDuet':
				sing(cup, note);
				sing(sans, note);
			default:
				sing(cup, note);
		}
	}

	override function goodNoteHit(note:Note)
	{
		sing(bf, note);
		sing(bfG, note);
		indieHud.hit(note);
	}

	override function noteMiss(note:Note)
	{
		missAnim(bf, note.noteData);
		missAnim(bfG, note.noteData);
		if (mechanics != null) mechanics.noteMiss(note);
	}

	override function noteMissPress(direction:Int)
	{
		missAnim(bf, direction);
		missAnim(bfG, direction);
	}

	/** Como Psych hace cantar al rival y a BF (forzada en cada nota, tambien en las largas). */
	function sing(char:Character, note:Note)
	{
		if (char == null) return;
		var anim:String = play.singAnimations[Std.int(Math.abs(Math.min(play.singAnimations.length - 1, note.noteData)))];
		if (!char.hasAnimation(anim)) return;
		char.playAnim(anim, true);
		char.holdTimer = 0;
	}

	function missAnim(char:Character, direction:Int)
	{
		if (char == null || !char.hasMissAnimations) return;
		var anim:String = play.singAnimations[Std.int(Math.abs(Math.min(play.singAnimations.length - 1, direction)))] + 'miss';
		if (!char.hasAnimation(anim)) return;
		char.playAnim(anim, true);
	}

	override function beatHit()
	{
		if (bumpRate > 0 && curBeat % bumpRate == 0 && ClientPrefs.data.camZooms && camGame.zoom < 1.35)
		{
			camGame.zoom += 0.015 * bumpForce;
			camHUD.zoom += 0.015 * bumpForce;
		}
		for (char in [cup, sans, bendy, bf, bfG])
			if (char != null && curBeat % char.danceEveryNumBeats == 0 && !char.getAnimationName().startsWith('sing') && !char.stunned)
				char.dance();
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if (eventName != 'setBumpRate') return;
		// v1 = cada cuantos beats ('82323' y parecidos: nunca); v2 = fuerza, si viene
		var rate:Null<Int> = Std.parseInt(value1);
		bumpRate = rate == null ? 0 : rate;
		if (flValue2 != null && !Math.isNaN(flValue2)) bumpForce = flValue2;
	}

	override function openSubState(state:flixel.FlxSubState) if (mechanics != null) mechanics.openSubState(state);
	override function closeSubState() if (mechanics != null) mechanics.closeSubState();

	override function destroy()
	{
		if (mechanics != null) mechanics.destroy();
		if (loader != null) loader.destroy();
		super.destroy();
	}
}
