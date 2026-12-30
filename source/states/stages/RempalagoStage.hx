package states.stages;

import backend.Highscore;
import backend.InputFormatter;
import flixel.FlxCamera;
import flixel.input.keyboard.FlxKey;
import flixel.math.FlxPoint;
import flixel.tweens.FlxEase.EaseFunction;
import openfl.display.BlendMode;
import objects.Character;
import objects.Note;
import objects.StrumNote;
import states.stages.objects.CodenameFeel;
import states.stages.objects.ExtraSingers;
import states.stages.objects.ExtraSingers.ExtraSinger;
import states.stages.objects.ExtraSingers.ExtraSingerNote;

/**
 * Rempalago (Bikini Horrors), escenario "karate" (data/stages/karate.xml y .hx del mod; songs/rempalago/scripts/notes.hx,
 * health_bar.hx y events.hx), 15/12/2026.
 *
 * Shaggy Bob (rival) y Mattpants (la GF de Psych) contra Zarrior, que en la strumline del jugador va con Zarrior de noche
 * y El Espiritu (cantan sus mismas notas; la camara va a la media de los visibles, como en Codename). Desde el paso 1841
 * el jugador pasa a 6 teclas: flechas con la piel `bikini/notes/rempalago`, controles `note6k_*` (Opciones > Controles,
 * S D F J K L por defecto) y el aviso de teclas del mod. Las notas de los carriles 4 y 5 llegan en el 0 y el 1 con el
 * tipo "Extra Lane" (tools/ports/bikini_horrors.py) y aqui pasan a su carril; las flechas 4 y 5 son StrumNote nuevas.
 *
 * Las filas del rival van en su camara (como camStrumOpp/camStrumPly del mod, sin el zoom del HUD). Mattpants tiene su
 * propia fila en el mod y se turna con la de Shaggy (pasos 443-737, 890-1057 y 1585-1841): aqui es la misma fila con las
 * notas de quien toca (el conversor pasa las de Mattpants a "GF Sing" y las de Shaggy a cantante extra en esos ratos) y
 * el cambio se hace saliendo y entrando. El icono y el color del rival cambian como en health_bar.hx. Desde el 1825 cada
 * nota del rival (tambien las de los cantantes extra) tiembla la camara y quita vida sin bajar de 0,32 (drainHealth); por debajo, la sube a 0,32.
 *
 * Carta morada: las flechas del jugador ya estan en su sitio de 6 teclas y nada se desliza.
 *
 * Nuestro (30/12/2026, el; antes, golpes de karate que se esquivaban con ESPACIO): seis veces, al acabar tu turno, un **candado** en tus flechas que hay que romper
 * machacando ESPACIO antes de que vuelva a tocarte. Es el de la carta cafe (`PlayState.forceKeyLock`); llevarla quita estos, pero no los suyos.
 */
@:access(states.PlayState)
class RempalagoStage extends BikiniStage
{
	static inline final DIR:String = 'rempalago/stage/';
	/** Piel de las flechas del jugador (bikini_horrors.py le quita el " head" a las cabezas para Psych). */
	static inline final SKIN:String = 'bikini/notes/rempalago';
	/** Tipo de las notas de los carriles 4 y 5 en el chart (van en el 0 y el 1). */
	public static inline final EXTRA_LANE:String = 'Extra Lane';
	/** Controles de las 6 teclas por carril: 0-3 como siempre, 4 y 5 los del centro. */
	public static final KEYS_6K:Array<String> = ['note6k_left', 'note6k_down', 'note6k_up', 'note6k_right', 'note6k_midleft', 'note6k_midright'];
	static final SING_6K:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT', 'singEXTRA1', 'singEXTRA2'];
	static final STRUM_ANIMS:Array<String> = ['left', 'down', 'up', 'right', 'plusleft', 'plusright'];
	static final NOTE_COLORS:Array<String> = ['purple', 'blue', 'green', 'red', 'yellow', 'pink'];
	/** x de las flechas del jugador en el mod (en su camara): con 4 teclas (camara +200) y con 6 (camara -110). */
	static final X_4K:Array<Float> = [535, 649, 759, 873, 647, 759];
	static final X_6K:Array<Float> = [425, 539, 869, 983, 647, 759];
	static inline final CAM_4K:Float = 200;
	static inline final CAM_6K:Float = -110;
	/** Carta morada: las flechas del rival a los lados de las 6 del jugador (como el middlescroll de Psych). */
	static final OPP_PURPLE_X:Array<Float> = [82, 194, 1000, 1112];
	/** Orden en que se ven las 6 flechas (el de los rotulos de las teclas). */
	static final ORDER_6K:Array<Int> = [0, 1, 4, 5, 2, 3];
	static inline final HEALTH_FLOOR:Float = 0.32;
	/** Los candados: el descanso mas cercano a cada segundo (1:26, 1:46, 2:08, 2:18, 3:44 y 4:06) y las pulsaciones de cada uno. */
	static final LOCKS:Array<Float> = [86, 106.4, 128.8, 138.7, 224.4, 246.4];
	static inline final LOCK_PRESSES:Int = 9;
	/** Lo que tarda en caer desde tu ultima nota (ms): una tocada tarde no se queda dentro. */
	static inline final LOCK_WAIT:Float = 180;
	/** Cuando cae cada uno y cuando vuelve a tocarte (ms). */
	var locks:Array<{at:Float, until:Float}>;
	var lockNext:Int;
	/** El que esta puesto: hasta cuando se rompe a tiempo; -1, ninguno. */
	var lockUntil:Float;
	var lockBot:Float;
	/** Lo que se veian las flechas en el fotograma de antes: si van a menos, el candado espera. */
	var lockSeen:Float;
	static inline final FONT:String = 'bikini-krabbypatty.otf';

	var sol:FlxSprite;
	var ibg:FlxSprite;
	var torre:FlxSprite;
	var montes:FlxSprite;
	var montes2:FlxSprite;
	var imontes:FlxSprite;
	var suelo2:FlxSprite;
	var isand:FlxSprite;
	var suelo:FlxSprite;
	var ifloor:FlxSprite;
	var round2:FlxSprite;
	var jeepeta:FlxSprite;
	var blackOverlay:FlxSprite;

	/** Las dos filas del rival del mod: Shaggy (camStrumOpp) y Mattpants (camStrumMtt). Las flechas son las mismas en las dos camaras; cada nota va en la de quien la canta. */
	var oppCam:FlxCamera;
	var mttCam:FlxCamera;
	var plyCam:FlxCamera;
	var oppCams:Array<FlxCamera>;
	var mttCams:Array<FlxCamera>;
	var plyCams:Array<FlxCamera>;
	var alphaTweens:Map<FlxCamera, FlxTween>;
	var xTweens:Map<FlxCamera, FlxTween>;

	var zarriorNight:Character;
	var espiritu:Character;
	var mattSinger:ExtraSinger;
	var shaggySinger:ExtraSinger;
	var mattFirstX:Float;

	var purple:Bool;
	var canShake:Bool;
	var verySHAKE:Bool;
	var drainTimes:Array<Float>;
	var drainNext:Int;

	var activeEnemy:Int;
	var iconMult:Float;
	var iconScale:FlxPoint;
	var iconTween:FlxTween;
	var colorTween:FlxTween;

	override function create()
	{
		super.create();
		purple = backend.Cards.on('purple') && !backend.FourKeys.on; // en 4 teclas no hay nada que dejar quieto
		canShake = verySHAKE = false;
		drainTimes = [];
		drainNext = 0;
		activeEnemy = 0;
		iconMult = 1;
		alphaTweens = new Map();
		xTweens = new Map();

		sol = addSprite('sol', -732, -629, 0.2);
		ibg = addSprite('indiefondo', -706, -384, 0.2);
		torre = addSprite('torre', 645, -255, 0.3);
		montes = addSprite('montes', 163, -108, 0.5);
		montes2 = addSprite('montes2', -399, -355, 0.6);
		imontes = addSprite('indiepiedras', -597, -355, 0.5);
		suelo2 = addSprite('suelo2', -243, 243, 0.8);
		isand = addSprite('indietierradetras', 22, 221, 1);
		suelo = addSprite('suelo', -87, 415, 1);
		ifloor = addSprite('indietierra', -87, 415, 1);
		// el escenario "indie" (paso 3025) empieza oculto
		for (spr in [ibg, imontes, isand, ifloor]) spr.alpha = 0;
	}

	function addSprite(name:String, x:Float, y:Float, scroll:Float):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + name, x, y, 1, scroll, scroll);
		add(spr);
		return spr;
	}

	override function createPost()
	{
		super.createPost();
		hud.fitGap = false; // sus 6 flechas son del mod, y el letrero va donde dice su guion
		play.singAnimations = SING_6K.copy();

		// los otros dos personajes de la strumline del jugador (bikini.json "extraLines" 11 y 12)
		zarriorNight = lineChars.get(11);
		espiritu = lineChars.get(12);
		if (zarriorNight != null)
		{
			zarriorNight.visible = false;
			singers.add(zarriorNight, [], '', true); // solo para que baile: canta en goodNoteHit
		}
		if (espiritu != null)
		{
			espiritu.blend = BlendMode.ADD;
			espiritu.alpha = 0;
			singers.add(espiritu, [], '', true);
		}

		// Mattpants entra desde la izquierda en el paso 438
		mattFirstX = gf.x;
		gf.x -= 2000;
		mattSinger = singerOf(gf);
		// Shaggy canta aparte mientras su fila es la de Mattpants (strumline 3 de bikini_horrors.py)
		var lists:Map<String, Array<ExtraSingerNote>> = ExtraSingers.load(songName);
		var shaggy:Array<ExtraSingerNote> = lists.get('line3');
		if (shaggy != null) shaggySinger = singers.add(dad, shaggy, '', false);
		// el temblor y el drenaje del mod son por cada nota del rival que se toca: tambien las de los cantantes extra
		// (cabeza y trozos de las largas, como las notas de Psych)
		for (key in ['line2', 'line3'])
		{
			var list:Array<ExtraSingerNote> = lists.get(key);
			if (list == null) continue;
			for (n in list)
			{
				drainTimes.push(n.time);
				// como PlayState.generateSong: floor(largo / paso) + 1 trozos, el primero a la vez que la cabeza
				var pieces:Int = Math.floor(n.length / Conductor.stepCrochet);
				if (pieces > 0) for (k in 0...pieces + 1) drainTimes.push(n.time + Conductor.stepCrochet * k);
			}
		}
		drainTimes.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));

		setupStrumCameras();
		setupPlayerStrums();
		setupPlayerNotes();

		blackOverlay = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		blackOverlay.scale.set(FlxG.width, FlxG.height);
		blackOverlay.updateHitbox();
		blackOverlay.scrollFactor.set();
		blackOverlay.cameras = [camHUD];
		play.add(blackOverlay);

		// el HUD aparece en el paso 117
		for (spr in hud.hudElements()) spr.alpha = 0;
		round2 = hudSprite('round2', 100, 250, 0.5);
		jeepeta = hudSprite('jeepeta', 290, 41, 1);

		findLocks();
	}

	// ------------------------------------------------------------------ candados
	/** El descanso tuyo mas cercano a cada `LOCKS`: del final de tu ultima nota (con su larga) a la siguiente. */
	function findLocks()
	{
		locks = [];
		lockNext = 0;
		lockUntil = -1;
		lockBot = 0;
		lockSeen = 0;
		if (play.attackHits < 0) play.attackHits = 0;
		var rests:Array<{at:Float, until:Float}> = [];
		var end:Float = -1;
		for (note in play.unspawnNotes)
		{
			if (!play.isTurnNote(note)) continue;
			if (end >= 0 && note.strumTime - end >= PlayState.LOCK_GAP) rests.push({at: end + LOCK_WAIT, until: note.strumTime});
			end = Math.max(end, note.strumTime + note.sustainLength);
		}
		for (want in LOCKS)
		{
			var best:{at:Float, until:Float} = null;
			for (rest in rests) if (Math.abs(rest.at - want * 1000) < (best != null ? Math.abs(best.at - want * 1000) : 1500)) best = rest;
			if (best != null && best.at > PlayState.startOnTime) locks.push(best);
		}
	}

	function updateLocks(elapsed:Float)
	{
		if (play.startingSong || play.endingSong || play.isDead || play.paused) return;
		var pos:Float = Conductor.songPosition;
		// a 1:46 y a 3:44 el mod apaga las flechas un rato: el candado espera a que vuelvan, que a oscuras no se ve
		var seen:Bool = plyCam.alpha > 0.15 && plyCam.alpha >= lockSeen;
		lockSeen = plyCam.alpha;
		if (seen && lockNext < locks.length && pos >= locks[lockNext].at)
		{
			var rest = locks[lockNext++];
			// ya ha pasado (rebobinar, saltar): no se pone encima de tus notas
			if (pos < rest.until - 1500 && !play.autoDodge())
			{
				play.forceKeyLock(LOCK_PRESSES);
				lockUntil = rest.until;
				lockBot = 0;
			}
		}
		if (lockUntil < 0) return;
		var byHand:Bool = #if debug PlayState.lockBot #else false #end; // `-lockbot` los rompe pulsando ESPACIO, como un jugador
		if (play.cpuControlled && !byHand && (lockBot += elapsed) > 0.16) // el bot no pulsa teclas
		{
			lockBot = 0;
			play.pressKeyLock();
			play.lockShake = 1;
			FlxG.sound.play(Paths.sound(play.keysLocked() ? 'mech/unlock_press' : 'mech/unlocked'), 0.6);
		}
		if (!play.keysLocked()) lockUntil = -1;
		else if (pos >= lockUntil) // vuelve a tocarte y sigue puesto: ni a tiempo ni de regalo
		{
			lockUntil = -1;
			play.attackHits++;
		}
	}

	/** round2 y la jeepeta: sprites del XML con zoomfactor 0 que el mod pasa al HUD. */
	function hudSprite(name:String, x:Float, y:Float, scale:Float):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + name, x, y, scale, 0, 0);
		spr.alpha = 0;
		spr.cameras = [camHUD];
		play.add(spr);
		return spr;
	}

	/** camStrumOpp y camStrumPly del mod: encima del HUD, sin su zoom; el jugador empieza 200 px a la derecha. */
	function setupStrumCameras()
	{
		oppCam = new FlxCamera();
		oppCam.bgColor = FlxColor.TRANSPARENT;
		oppCam.alpha = 0;
		mttCam = new FlxCamera();
		mttCam.bgColor = FlxColor.TRANSPARENT;
		mttCam.alpha = 0;
		if (!purple) mttCam.x = -200;
		plyCam = new FlxCamera();
		plyCam.bgColor = FlxColor.TRANSPARENT;
		plyCam.alpha = 0;
		plyCam.x = purple ? CAM_6K : CAM_4K;
		FlxG.cameras.remove(camOther, false);
		FlxG.cameras.add(oppCam, false);
		FlxG.cameras.add(mttCam, false);
		FlxG.cameras.add(plyCam, false);
		FlxG.cameras.add(camOther, false);
		oppCams = [oppCam];
		mttCams = [mttCam];
		plyCams = [plyCam];
		play.lockCams = plyCams;
		for (strum in play.opponentStrums.members) strum.cameras = [oppCam, mttCam];
		// con la morada las 6 del jugador estan en el centro desde el principio: las del rival, a los lados para no
		// pisarlas (se colocan al empezar y no se mueven)
		if (purple)
			for (i in 0...play.opponentStrums.length) play.opponentStrums.members[i].x = OPP_PURPLE_X[i];
	}

	/** Las 6 flechas del jugador con la piel de Rempalago; la 4 y la 5 ocultas hasta el paso 1841 (con la morada, no). */
	function setupPlayerStrums()
	{
		var y:Float = play.playerStrums.members[0].y;
		for (lane in 4...6)
		{
			// con noteData 4 o 5 StrumNote no tiene colores (se rompe): se crea con el 0 o el 1 y se le cambia todo
			var strum:StrumNote = new StrumNote(0, y, lane - 4, 1);
			strum.downScroll = ClientPrefs.data.downScroll;
			strum.ID = lane;
			play.playerStrums.add(strum);
			play.strumLineNotes.add(strum);
		}
		for (lane in 0...6)
		{
			var strum:StrumNote = play.playerStrums.members[lane];
			strum.texture = SKIN;
			var name:String = STRUM_ANIMS[lane];
			strum.animation.addByPrefix('static', 'arrow' + name.toUpperCase());
			strum.animation.addByPrefix('pressed', name + ' press', 24, false);
			strum.animation.addByPrefix('confirm', name + ' confirm', 24, false);
			strum.useRGBShader = false;
			if (strum.rgbShader != null) strum.rgbShader.enabled = false;
			strum.playAnim('static', true);
			strum.cameras = plyCams;
			strum.x = purple ? X_6K[lane] : X_4K[lane];
			if (lane >= 4) strum.alpha = purple ? 1 : 0;
			if (lane >= 4 && backend.FourKeys.on) strum.visible = false;
		}
	}

	/** Piel de Rempalago (sin chispazos, como notes.hx) y las notas "Extra Lane" a los carriles 4 y 5. */
	function setupPlayerNotes()
	{
		for (note in play.unspawnNotes)
		{
			if (!note.mustPress || note.blockColor.length > 0) continue; // los bloques «!» llevan su dibujo
			var oldHeight:Int = note.frameHeight;
			var end:Bool = note.isSustainNote && note.animation.curAnim != null && note.animation.curAnim.name.endsWith('end');
			note.texture = SKIN;
			note.noteSplashData.disabled = true;
			// el largo de los trozos de las notas largas va por la altura de su imagen (PlayState.generateSong)
			if (note.isSustainNote && !end && note.frameHeight > 0 && note.frameHeight != oldHeight)
			{
				note.scale.y *= oldHeight / note.frameHeight;
				note.updateHitbox();
			}
			if (note.noteType != EXTRA_LANE) continue;
			var lane:Int = 4 + note.noteData;
			note.noteData = lane;
			var color:String = NOTE_COLORS[lane];
			if (note.isSustainNote)
			{
				var pieceHeight:Int = note.frameHeight;
				note.animation.addByPrefix(color + 'holdend', color + ' hold end', 24, true);
				note.animation.addByPrefix(color + 'hold', color + ' hold piece', 24, true);
				note.animation.play(color + (end ? 'holdend' : 'hold'), true);
				// el trozo amarillo de la piel mide 5 px de alto (los otros, 58): sin esto la larga eran rayitas sueltas
				if (!end && note.frameHeight > 0 && note.frameHeight != pieceHeight)
				{
					note.scale.y *= pieceHeight / note.frameHeight;
					note.updateHitbox();
				}
			}
			else
			{
				note.animation.addByPrefix(color + 'Scroll', color + '0');
				note.animation.play(color + 'Scroll', true);
			}
		}
	}

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		// la escala del icono sin el encogimiento del cambio de rival (PlayState la lleva de vuelta a 1 desde la que tiene)
		if (iconScale != null)
		{
			play.iconP2.scale.copyFrom(iconScale);
			iconScale.put();
			iconScale = null;
		}
		super.update(elapsed);
		if (mattSinger != null) mattSinger.suffix = altAnims.get(2) == true ? '-alt' : '';
		if (shaggySinger != null) shaggySinger.suffix = altAnims.get(0) == true ? '-alt' : '';
		// los coros son de jugador: Character no los devuelve solos al idle; vuelven cuando vuelve Zarrior (keysCheck)
		var bfSinging:Bool = boyfriend.getAnimationName().startsWith('sing');
		for (c in [zarriorNight, espiritu])
			if (c != null && !bfSinging && c.getAnimationName().startsWith('sing') && !c.specialAnim) c.dance();
		while (drainNext < drainTimes.length && drainTimes[drainNext] <= Conductor.songPosition)
		{
			drainNext++;
			drain();
		}
		if (locks != null) updateLocks(elapsed);
		noteCameras();
	}

	/** Cada nota en la camara de su fila (tambien en updatePost: las que acaban de salir). */
	function noteCameras()
	{
		for (note in play.notes.members)
			if (note != null) note.cameras = note.mustPress ? plyCams : note.gfNote || note.noteType == 'No Animation' ? mttCams : oppCams;
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);

		noteCameras();
		if (iconMult < 1)
		{
			iconScale = FlxPoint.get(play.iconP2.scale.x, play.iconP2.scale.y);
			play.iconP2.scale.set(iconScale.x * iconMult, iconScale.y * iconMult);
		}
	}

	/** Media de los personajes visibles de la strumline del jugador (Codename: getCharactersCamPos). */
	override function lineCamPos(line:Int, char:Character):FlxPoint
	{
		if (line != playerLine) return super.lineCamPos(line, char);
		var sum:FlxPoint = null;
		var count:Int = 0;
		for (c in [boyfriend, zarriorNight, espiritu])
		{
			if (c == null || !c.visible) continue;
			var p:FlxPoint = codenameCamPos(c);
			if (sum == null) sum = FlxPoint.get();
			sum.add(p.x, p.y);
			p.put();
			count++;
		}
		if (sum != null) sum.scale(1 / count);
		return sum;
	}

	// ------------------------------------------------------------------ notas
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (note.noAnimation) return;
		// Zarrior de noche y El Espiritu cantan con Zarrior (El Espiritu no tiene las dos de mas: las de 4 teclas)
		for (c in [zarriorNight, espiritu])
		{
			if (c == null) continue;
			var anim:String = SING_6K[note.noteData];
			if (!c.hasAnimation(anim)) anim = SING_6K[note.noteData % 4];
			if (!c.hasAnimation(anim)) continue;
			// cada trozo de una larga la repite, como a Zarrior
			if (!CodenameFeel.old || !note.isSustainNote || c.getAnimationName() != anim) c.playAnim(anim, true);
			c.holdTimer = 0;
		}
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		drain();
	}

	/** onNoteHit del mod para el rival: tiembla la camara y quita vida sin bajar de 0,32 (desde el paso 1825 al 3546). */
	function drain()
	{
		if (!canShake) return;
		camGame.shake(verySHAKE ? 0.0045 : 0.0015, 0.1);
		var amount:Float = Math.min(verySHAKE ? 0.02 : 0.01, play.health - HEALTH_FLOOR);
		if (play.blockOn('blue')) amount = verySHAKE ? 0.02 : 0.01; // con el bloque azul cura, tambien desde abajo del todo
		if (amount > 0) play.drainHealth(amount);
		// el mod pone la vida en max(0,32, vida - golpe): por debajo del suelo, cada nota suya la sube hasta el (29/12/2026)
		else if (amount < 0 && !CodenameFeel.old && play.health > 0) play.health = HEALTH_FLOOR;
	}

	// ------------------------------------------------------------------ pasos (karate.hx y health_bar.hx)
	override function songStep(step:Int)
	{
		switch (step)
		{
			case 64:
				blackOverlay.alpha = 0;
			case 117:
				for (spr in hud.hudElements()) spr.alpha = 1;
				camAlpha(oppCam, 1, 0.75, FlxEase.linear);
				camAlpha(plyCam, 1, 0.75, FlxEase.linear);
			case 438:
				FlxTween.tween(gf, {x: mattFirstX}, 1, {ease: FlxEase.expoOut});
			case 443, 890, 1585:
				swapOpponentStrums(oppCam, mttCam);
				switchEnemy(2);
			case 737, 1057:
				swapOpponentStrums(mttCam, oppCam);
				switchEnemy(0);
			case 705:
				FlxTween.tween(gf, {x: gf.x + 200}, 0.1, {ease: FlxEase.quadOut});
			case 711:
				FlxTween.tween(gf, {x: gf.x - 150}, 0.5, {ease: FlxEase.quadOut});
			case 717:
				FlxTween.tween(gf, {y: gf.y - 100}, 0.33, {ease: FlxEase.expoOut, onComplete: function(_)
					FlxTween.tween(gf, {y: gf.y + 100}, 0.2, {ease: FlxEase.expoOut})});
			case 721:
				FlxTween.tween(gf, {x: gf.x + 200}, 0.2, {ease: FlxEase.quadOut});
			case 725:
				FlxTween.tween(gf, {y: gf.y - 150}, 0.33, {ease: FlxEase.expoOut});
			case 729:
				FlxTween.tween(gf, {y: gf.y + 150}, 0.25, {ease: FlxEase.quadOut});
			case 733:
				FlxTween.tween(gf, {x: gf.x - 250}, 0.4, {ease: FlxEase.quadOut, onComplete: function(_) setCnPos(gf, 400, 130)});
			case 1313:
				camAlpha(camHUD, 0, 0, null);
				camAlpha(oppCam, 0, 0, null);
				camAlpha(plyCam, 0, 0, null);
			case 1342:
				camAlpha(camHUD, 1, 4, FlxEase.quadOut);
				camAlpha(oppCam, 1, 4, FlxEase.quadOut);
				camAlpha(plyCam, 1, 4, FlxEase.quadOut);
			case 1825:
				canShake = true;
			case 1841:
				toSixKeys();
				switchEnemy(0);
			case 1880:
				oppCam.visible = mttCam.visible = false; // las filas del rival ya no vuelven
			case 2401, 2913, 3201:
				switchEnemy(2);
			case 2529, 3041, 3297:
				switchEnemy(0);
			case 2766:
				camAlpha(camHUD, 0, 0.66, FlxEase.quadOut);
				camAlpha(plyCam, 0, 0.66, FlxEase.quadOut);
			case 2785:
				camAlpha(camHUD, 1, 0.33, FlxEase.quadOut);
				camAlpha(plyCam, 1, 0.33, FlxEase.quadOut);
			case 3025:
				indieStage();
			case 3035:
				FlxTween.tween(round2, {alpha: 0}, 0.5, {ease: FlxEase.quadOut});
			case 3421:
				if (espiritu != null) FlxTween.tween(espiritu, {alpha: 1}, 0.5, {ease: FlxEase.quadOut});
			case 3546:
				canShake = false;
				camAlpha(camHUD, 0, 1, FlxEase.quadOut);
				camAlpha(plyCam, 0, 1, FlxEase.quadOut);
			case 3554:
				if (espiritu != null) FlxTween.tween(espiritu, {alpha: 0}, 0.5, {ease: FlxEase.quadOut});
			case 3721:
				camAlpha(camHUD, 1, 1, FlxEase.quadOut);
				jeepeta.alpha = 1;
				for (spr in hud.hudElements()) spr.alpha = 0;
		}
	}

	function camAlpha(cam:FlxCamera, alpha:Float, time:Float, ease:EaseFunction)
	{
		var old:FlxTween = alphaTweens.get(cam);
		if (old != null) old.cancel();
		alphaTweens.remove(cam);
		if (time <= 0) cam.alpha = alpha;
		else alphaTweens.set(cam, FlxTween.tween(cam, {alpha: alpha}, time, {ease: ease}));
	}

	function camX(cam:FlxCamera, x:Float, time:Float, ease:EaseFunction)
	{
		if (purple) return; // la carta morada: nada se desliza
		var old:FlxTween = xTweens.get(cam);
		if (old != null) old.cancel();
		xTweens.set(cam, FlxTween.tween(cam, {x: x}, time, {ease: ease}));
	}

	/** Cambio de fila del rival: una sale (0,25 s) mientras entra la otra con sus notas (0,5 s), como en el mod. */
	function swapOpponentStrums(out:FlxCamera, enter:FlxCamera)
	{
		camAlpha(out, 0, 0.25, FlxEase.expoOut);
		camX(out, -200, 0.25, FlxEase.expoOut);
		camAlpha(enter, 1, 0.5, FlxEase.expoOut);
		camX(enter, 0, 0.5, FlxEase.expoOut);
	}

	/** Paso 1841: 6 teclas. La fila de Mattpants se va (y la de Shaggy no vuelve), las flechas del jugador se abren. */
	function toSixKeys()
	{
		camAlpha(mttCam, 0, 0.45, FlxEase.linear);
		camX(mttCam, -200, 0.45, FlxEase.linear);
		if (backend.FourKeys.on) return; // en 4 teclas, tus flechas se quedan como estan
		play.sawMechanic('6k');
		play.keysArray = KEYS_6K.copy();
		FlxTween.tween(hud, {comboX: 115}, 0.55, {ease: FlxEase.expoOut});
		if (!purple)
		{
			camX(plyCam, CAM_6K, 0.5, FlxEase.expoOut);
			for (lane in 0...6)
			{
				var strum:StrumNote = play.playerStrums.members[lane];
				FlxTween.tween(strum, {x: X_6K[lane]}, 0.5, {ease: FlxEase.expoOut});
				if (lane >= 4) FlxTween.tween(strum, {alpha: 1}, 0.5, {ease: FlxEase.expoOut});
			}
		}
		new FlxTimer().start(0.52, function(_) showKeybinds());
	}

	/** show6KKeybinds del mod: la tecla de cada flecha debajo (encima con downscroll) y "SET YOUR KEYBINDS" si no se ha pasado. */
	function showKeybinds()
	{
		for (i in 0...ORDER_6K.length)
		{
			var lane:Int = ORDER_6K[i];
			new FlxTimer().start(i * 0.12, function(_) keyLabel(lane));
		}
		if (Highscore.getScore(songName, PlayState.storyDifficulty) != 0) return;
		new FlxTimer().start(1.05, function(_)
		{
			var warning:FlxText = makeLabel('SET YOUR KEYBINDS', 618, 48);
			var strumY:Float = 50;
			warning.x = (FlxG.width - 618) / 2 + 105;
			var targetY:Float = flipY(strumY + 175, warning.height);
			warning.y = flipY(strumY, warning.height);
			warning.angle = 12;
			warning.alpha = 0;
			FlxTween.tween(warning, {y: targetY, angle: 0, alpha: 1}, 0.65, {ease: FlxEase.expoOut, onComplete: function(_)
				new FlxTimer().start(1.8, function(_)
					FlxTween.tween(warning, {y: targetY + (downscroll() ? -25 : 25), alpha: 0}, 0.65, {ease: FlxEase.quadIn,
						onComplete: function(_) killLabel(warning)}))});
		});
	}

	function keyLabel(lane:Int)
	{
		var keys:Array<FlxKey> = ClientPrefs.keyBinds.get(KEYS_6K[lane]);
		var first:String = '?';
		var second:String = '';
		if (keys != null && keys.length > 0 && keys[0] != FlxKey.NONE) first = InputFormatter.getKeyName(keys[0]);
		if (keys != null && keys.length > 1 && keys[1] != FlxKey.NONE)
		{
			var name:String = InputFormatter.getKeyName(keys[1]);
			if (name != first) second = name;
		}
		var x:Float = X_6K[lane] + (112 - 180) / 2;
		var baseY:Float = 50 + 120;
		var sign:Float = downscroll() ? -1 : 1;

		var label1:FlxText = makeLabel(first, 180, 30);
		label1.x = x;
		var y1:Float = flipY(baseY, label1.height);
		label1.y = y1 - 25 * sign;
		label1.angle = 180;
		label1.alpha = 0;
		FlxTween.tween(label1, {y: y1, angle: 0, alpha: 1}, 0.38, {ease: FlxEase.expoOut});
		new FlxTimer().start(3, function(_)
			FlxTween.tween(label1, {alpha: 0, y: y1 + 30 * sign}, 0.55, {ease: FlxEase.quadIn, onComplete: function(_) killLabel(label1)}));
		if (second == '') return;

		var label2:FlxText = makeLabel(second, 180, 20);
		label2.x = x;
		var y2:Float = flipY(baseY + 30, label2.height);
		label2.y = flipY(baseY + 5, label2.height);
		label2.angle = 180;
		label2.alpha = 0;
		FlxTween.tween(label2, {y: y2, angle: 0, alpha: 1}, 0.38, {ease: FlxEase.expoOut});
		new FlxTimer().start(3, function(_)
			FlxTween.tween(label2, {alpha: 0, y: y2 + 30 * sign}, 0.55, {ease: FlxEase.quadIn, onComplete: function(_) killLabel(label2)}));
	}

	function makeLabel(text:String, width:Float, size:Int):FlxText
	{
		var label:FlxText = new FlxText(0, 0, width, text, size);
		label.setFormat(Paths.font(FONT), size, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		label.borderSize = 2;
		label.antialiasing = ClientPrefs.data.antialiasing;
		label.scrollFactor.set();
		label.cameras = plyCams;
		play.add(label);
		return label;
	}

	function killLabel(label:FlxText)
	{
		play.remove(label, true);
		label.destroy();
	}

	inline function downscroll():Bool
		return ClientPrefs.data.downScroll;

	/** y del mod (de arriba) a la de la pantalla: con downscroll Codename volteaba la camara de las flechas. */
	function flipY(y:Float, height:Float):Float
		return downscroll() ? FlxG.height - y - height : y;

	/** health_bar.hx: el icono del rival se encoge, cambia y vuelve (0,2 + 0,2 s) y la barra pasa a su color (0,4 s). */
	function switchEnemy(line:Int)
	{
		if (activeEnemy == line) return;
		activeEnemy = line;
		var char:Character = line == 2 ? gf : dad;
		if (char == null) return;
		var icon:String = char.healthIcon;
		if (iconTween != null) iconTween.cancel();
		iconTween = FlxTween.num(iconMult, 0, 0.2, {ease: FlxEase.sineInOut, onComplete: function(_)
		{
			play.iconP2.changeIcon(icon);
			iconTween = FlxTween.num(0, 1, 0.2, {ease: FlxEase.sineInOut}, function(v:Float) iconMult = v);
		}}, function(v:Float) iconMult = v);
		var from:FlxColor = play.healthBar.leftBar.color;
		var to:FlxColor = FlxColor.fromRGB(char.healthColorArray[0], char.healthColorArray[1], char.healthColorArray[2]);
		if (colorTween != null) colorTween.cancel();
		colorTween = FlxTween.num(0, 1, 0.4, {ease: FlxEase.sineInOut}, function(t:Float)
			play.healthBar.setColors(FlxColor.interpolate(from, to, t), null));
	}

	/** Paso 3025: el escenario "indie", Zarrior de noche en vez de Zarrior, Mattpants a la izquierda y el cartel de ronda 2. */
	function indieStage()
	{
		for (spr in [sol, torre, montes, montes2, suelo, suelo2]) spr.alpha = 0;
		for (spr in [ibg, imontes, isand, ifloor]) spr.alpha = 1;
		verySHAKE = true;
		gf.x -= 390;
		gf.y -= 30;
		if (zarriorNight != null) zarriorNight.visible = true;
		boyfriend.visible = false;
		FlxTween.tween(round2, {alpha: 1}, 0.2, {ease: FlxEase.quadOut});
		FlxTween.tween(round2, {y: round2.y - 125}, 1, {ease: FlxEase.quadOut});
	}

	override function destroy()
	{
		if (iconScale != null) iconScale.put();
		iconScale = null;
		super.destroy();
	}
}
