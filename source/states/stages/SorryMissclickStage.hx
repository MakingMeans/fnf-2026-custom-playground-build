package states.stages;

import flixel.group.FlxSpriteGroup;
import objects.Note;
import objects.StrumNote;
import openfl.display.BlendMode;

/** Trozo del tripulante morado al romperse (spawnPurpleShards de missclick.hx). */
typedef MissclickShard =
{
	var spr:FlxSprite;
	var velX:Float;
	var velY:Float;
	var gravity:Float;
	var spin:Float;
	var life:Float;
}

/**
 * Sorry Missclick (Bikini Horrors), escenario "missclick" (data/stages/missclick.xml y missclick.hx; songs/
 * sorry-missclick/scripts: notechart.hx y events.hx; data/notes/InvisNote.hx), 18/12/2026.
 *
 * Among Bob contra Among Boy, con Among Girl (GF de Psych, strumline 2) en medio. Detras desfilan los tripulantes: el
 * verde, Cheezit, el amarillo (BF le tira la pistola en el paso 736), el capitan, el arbol y el morado (que lo aplasta y
 * se rompe en trozos), Kevin, la abuela y Freddy, el carnero con sus gafas y, segun una moneda al aire, Smallbob y
 * Holabob o Josuke y el demonio. Entre los pasos 976 y 1406 hay una reunion: otro decorado, sin barra de vida y con los
 * mensajes del chat del juego.
 *  - notechart.hx: las flechas del jugador van siempre en su sitio del mod (al 75 % del ancho, 116 px entre ellas);
 *    desde el paso 1406 las ocho botan cada 4 pasos (con un giro y un paso al lado al azar) y en los 1766-1774 las del
 *    rival se van y las del jugador pasan al centro. Con la carta morada ni botan ni se mueven.
 *  - Sabotaje: un fogonazo rojo cada 16 pasos hasta el 2038.
 * Nuestro (W9, 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md): mientras dura el sabotaje no se cura (NoHealZones), el bloque morado para los botes, y en los
 * pasillos del video de la persecucion se cae una llave escondida (mision 'key').
 */
@:access(states.PlayState)
class SorryMissclickStage extends BikiniStage
{
	static inline final DIR:String = 'sorry-missclick/stage/';
	static inline final HUD:String = 'sorry-missclick/hud/';
	static inline final NOTE_SPACING:Float = 116;
	/** Cada cuantos pasos botan las flechas, cuanto suben y cuanto se van al lado. */
	static inline final JUMP_STEPS:Int = 4;
	static inline final JUMP_HEIGHT:Float = 20;
	static inline final JUMP_SIDE:Float = 3;
	/** Fin de la reunion: las flechas empiezan a botar y el sabotaje a parpadear. */
	static inline final BOUNCE_STEP:Int = 1406;
	/** Sin cura mientras la pantalla parpadea en rojo: del paso 1406 al 2038, en ms de cancion. */
	static final NO_HEALING:Array<Array<Float>> = [[127203, 181686]];

	/** La llave escondida: solo da su estrella. En los pasillos de "amongusviralscene" (desde el segundo 158,2): se le cae a uno de los dos en el suelo
		de la izquierda y sigue ahi hasta que cambia el plano. */
	public static inline final KEY_ID:String = 'world9_key';
	static inline final KEY_FROM:Float = 171950;
	static inline final KEY_TO:Float = 180350;
	/** Los dos pasan por delante de la camara y la tapan. */
	static inline final KEY_COVERED_FROM:Float = 175250;
	static inline final KEY_COVERED_TO:Float = 176600;
	static inline final KEY_SCALE:Float = 0.42;

	/** Desplazamientos de las animaciones del XML (<anim x y>), por sprite. */
	var animOffsets:Map<FlxSprite, Map<String, Array<Float>>>;

	var sun:FlxSprite;
	var sky2:FlxSprite;
	var sandyBack:FlxSprite;
	var table:FlxSprite;
	var cup:FlxSprite;
	var yellow:FlxSprite;
	var cheezit:FlxSprite;
	var green:FlxSprite;
	var tree:FlxSprite;
	var purple:FlxSprite;
	var granny:FlxSprite;
	var freddy:FlxSprite;
	var smallbob:FlxSprite;
	var holabob:FlxSprite;
	var josuke:FlxSprite;
	var demon:FlxSprite;
	var captain:FlxSprite;
	var defeat:FlxSprite;
	var treeMeeting:FlxSprite;
	var bluezer:FlxSprite;
	var goat:FlxSprite;
	var nose:FlxSprite;
	var gun:FlxSprite;
	var kevin:FlxSprite;
	var black:FlxSprite;
	var ram:FlxSprite;
	var goggles:FlxSprite;
	var blackCover:FlxSprite;
	var report:FlxSprite;
	var sabotage:FlxSprite;
	var amongBird:FlxSprite;

	/** FlxG.random.bool() del principio: Josuke y el demonio (true) o Smallbob y Holabob. */
	var isDemon:Bool;
	var useCup:Bool;
	var sabotaging:Bool;
	var ramActive:Bool;
	var gogglesVel:Float;
	var gogglesBelow:Bool;
	var lastGoggles:Int;
	var shards:Array<MissclickShard>;
	var chat:FlxSpriteGroup;

	// --- notechart.hx (0 = jugador, 1 = rival)
	var bouncing:Bool;
	var beatDirection:Int;
	var jumpTime:Float;
	var jumpTimers:Array<Array<Float>>;
	var jumpX:Array<Array<Float>>;
	var jumpAngle:Array<Array<Float>>;
	var playerRatio:Float;
	var opponentX:Array<Float>;
	var strumY:Float;
	var stillArrows:Bool;

	var zones:states.stages.objects.NoHealZones;
	var key:FlxSprite;
	var keyTaken:Bool;
	var cursor:states.stages.objects.PadCursor;

	override function create()
	{
		super.create();
		animOffsets = new Map();
		shards = [];
		keyTaken = false;
		useCup = sabotaging = ramActive = gogglesBelow = bouncing = false;
		gogglesVel = 0;
		lastGoggles = 0;
		beatDirection = 1;
		jumpTime = 1;
		jumpTimers = [for (i in 0...2) [for (j in 0...4) 0.0]];
		jumpX = [for (i in 0...2) [for (j in 0...4) 0.0]];
		jumpAngle = [for (i in 0...2) [for (j in 0...4) 0.0]];
		playerRatio = 0.75;
		isDemon = FlxG.random.bool();
		#if debug
		var force:Int = Sys.args().indexOf('-missclick'); // pruebas: "-missclick demon" o "-missclick hola"
		if (force > -1 && force + 1 < Sys.args().length) isDemon = Sys.args()[force + 1] == 'demon';
		#end

		// orden del XML, hasta los personajes
		layer('sky', -1318, -2232, 1.1, 0.9, 0.9);
		sun = layer('sun', -197, -1960);
		layer('suelo', -1337, -321);
		layer('wheel', -745, -282);
		layer('volcan', 500, -580);
		layer('tree', -829, -1682);
		sky2 = layer('sky', -1222, -1632, 0.5, 0.9, 1, 0);
		sandyBack = layer('sandy_back', -1253, -695, 1, 0.95, 1, 0);
		table = layer('sandy_mesa', -872, 199, 1, 1, 1, 0);
		cup = crew('cup', -1601, -180, [['spin', 'spin', 7, true]], 0);
		yellow = crew('crew/yellow', -1601, -180, [['idle', 'idle', 7, true], ['walk', 'walk', 7, true], ['run', 'run', 7, true],
			['wave', 'wave', 7, true], ['fall', 'fall', 7, false], ['die', 'die', 7, true]]);
		cheezit = crew('crew/cheezit', -1801, -180, [['walk_one', 'walk_one', 12, true], ['walk_two', 'walk_two', 12, true],
			['down', 'down', 16, false], ['finger', 'finger', 16, false], ['spin_finger', 'spin_finger', 16, false], ['clip', 'clip', 16, false],
			['go_in', 'go_in', 16, false], ['hand_back', 'hand_back', 16, false], ['last_push', 'last_push', 16, false], ['open', 'open', 16, false]]);
		green = crew('crew/green', 1601, -210, [['walk', 'walk', 7, true]]);
		tree = crew('crew/tree', -1816, -242, [['walk', 'walk', 10, true], ['blow', 'blow', 24, false, 208, 82], ['wag', 'wag', 15, true, 141, 41],
			['die', 'die', 15, false, 179, 100]]);
		purple = crew('crew/purple', -400, -342, [['idle', 'idle', 4, true], ['run', 'run', 4, true, -26, -46], ['freak', 'freak', 4, true]], 0);
		granny = crew('crew/granny', 1816, -342, [['drive', 'drive', 4, true]]);
		freddy = crew('crew/freddy', 1642, -351, [['dash', 'dash', 16, true], ['dust', 'ash', 16, false], ['die', 'die', 16, true]]);
		smallbob = crew('crew/smallbob', -1801, 30, [['walk', 'walk', 16, true], ['nose', 'nose', 7, false], ['what', 'what', 7, false],
			['sad', 'sad', 7, false]]);
		holabob = crew('crew/holabob', -293, -344, [['run', 'run', 12, true], ['trip', 'trip', 12, false], ['fall', 'fall', 12, false]], 0);
		josuke = crew('crew/josuke', -2020, -523, [['run', 'run', 16, true], ['idle', 'idle', 7, false, -70, -100], ['look', 'look', 16, true, -39, -59]]);
		demon = crew('crew/demon', 2064, -332, [['fly', 'fly', 16, true]]);
		captain = crew('crew/captain', 2076, -416, [['run', 'run', 10, true], ['read', 'read', 10, true], ['left_read', 'left_read', 10, true],
			['halt', 'halt', 10, false], ['nod', 'nod', 10, true], ['stop', 'stop', 10, false]]);
		defeat = layer('defeat', -738, -522, 2.3, 1, 1, 0);
	}

	function layer(name:String, x:Float, y:Float, scale:Float = 1, scrollX:Float = 1, scrollY:Float = 1, alpha:Float = 1):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + name, x, y, scale, scrollX, scrollY);
		spr.alpha = alpha;
		add(spr);
		return spr;
	}

	/** Sprite animado; `anims` = [[nombre, prefijo, fps, bucle, desplazamiento x, y]]. */
	function crew(name:String, x:Float, y:Float, anims:Array<Array<Dynamic>>, alpha:Float = 1):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + name, x, y, 1, 1, 1, anims);
		var offsets:Map<String, Array<Float>> = new Map();
		for (a in anims) if (a.length > 4) offsets.set(a[0], [a[4], a[5]]);
		animOffsets.set(spr, offsets);
		spr.alpha = alpha;
		add(spr);
		return spr;
	}

	/** playAnim de los sprites de Codename: con el desplazamiento del XML, que crece (y se da la vuelta) con la escala. */
	function act(spr:FlxSprite, anim:String, force:Bool = false)
	{
		spr.animation.play(anim, force);
		syncOffset(spr);
	}

	function syncOffset(spr:FlxSprite)
	{
		if (spr.animation.curAnim == null) return;
		var off:Array<Float> = animOffsets.get(spr).get(spr.animation.curAnim.name);
		if (off == null) spr.offset.set();
		else spr.offset.set(off[0] * spr.scale.x, off[1] * spr.scale.y);
	}

	override function createPost()
	{
		super.createPost();
		treeMeeting = crew('crew/tree_meeting', -979, -81, [['point', 'point', 10, true], ['idle', 'idle', 10, true], ['poke', 'poke', 10, true],
			['reset_idle', 'reset_idle', 10, false], ['sad', 'sad', 10, false], ['sad_point', 'spoint', 10, true], ['sad_poke', 'apoke', 10, true]], 0);
		bluezer = crew('crew/bluezer_meeting', 299, -107, [['idle', 'idle', 5, true], ['huh', 'huh', 5, false], ['left_huh', 'left_huh', 5, false],
			['die', 'die', 5, false], ['reset_idle', 'reset_idle', 5, false], ['what', 'what', 5, false], ['whatever', 'ever', 5, false]], 0);
		goat = crew('crew/goat', -392, -329, [['hide', 'hide', 12, false], ['parry', 'parry', 16, false], ['wave', 'wave', 16, false]], 0);
		nose = crew('crew/nose', -1801, 30, [['dep', 'dep', 16, true]], 0);
		gun = layer('gun', 0, 0, 1, 1, 1, 0);
		kevin = crew('crew/kevin', -2022, 0, [['run', 'run', 13, true], ['die', 'die', 10, false, 0, -150]]);
		black = crew('crew/black', -3105, -200, [['run', 'run', 10, true], ['walk', 'walk', 5, true]]);
		ram = crew('crew/ram', 1577, 70, [['run', 'run', 10, true]]);
		ram.scale.x = -1;
		goggles = crew('crew/goggles', 1491, -418, [['1die', '1die', 16, true], ['2die', '2die', 16, true], ['3die', '3die', 16, true],
			['4die', '4die', 16, true]]);
		blackCover = stageBox(FlxColor.BLACK, 3000, 5000);
		blackCover.setPosition(-1659, -2831);
		add(blackCover);
		report = stageSprite(HUD + 'report', -818, -304, 0.5, 0, 0, null, 0);
		report.alpha = 0;
		add(report);
		sabotage = stageBox(0xFFFF0000, 2718, 1648);
		sabotage.setPosition(-1395, -1090);
		sabotage.blend = BlendMode.MULTIPLY;
		sabotage.alpha = 0;
		add(sabotage);
		amongBird = layer('among_bird', -1952, -2015, 0.5);

		camHUD.alpha = 0;
		stillArrows = backend.Cards.on('purple');
		layoutStrums(play.opponentStrums, false, 0.25);
		layoutStrums(play.playerStrums, true, 0.75);
		opponentX = [for (strum in play.opponentStrums.members) strum.x];
		strumY = play.playerStrums.members[0].y;
		for (note in play.unspawnNotes)
		{
			note.multAlpha = 1; // notechart.hx: todas las notas, tambien las largas, con el alfa de su flecha
			if (note.noteType == 'InvisNote') note.visible = false;
		}
		moveStrums(0);
		zones = new states.stages.objects.NoHealZones(play, NO_HEALING, 24, 300, play.healthBar.x + play.healthBar.width + 44,
			play.healthBar.y + play.healthBar.height / 2);

		key = new FlxSprite().loadGraphic(Paths.image('gaster_shop/keys/virus')); // la del virus, de Friday Night Dustin' (30/12/2026)
		key.antialiasing = ClientPrefs.data.antialiasing;
		key.scale.set(KEY_SCALE, KEY_SCALE);
		key.updateHitbox();
		key.scrollFactor.set();
		key.cameras = [videoCam]; // encima de los videos y debajo de las flechas
		key.visible = false;
		add(key);
		cursor = new states.stages.objects.PadCursor(play, camOther, 2);
	}

	/** La llave: cae dando un bote, brilla de vez en cuando y se coge con un clic (o con el stick y el boton de esquivar). */
	function updateKey(elapsed:Float)
	{
		if (key == null || keyTaken) return;
		var pos:Float = Conductor.songPosition;
		var seen:Bool = pos >= KEY_FROM && pos < KEY_TO && !(pos >= KEY_COVERED_FROM && pos < KEY_COVERED_TO) && videoPlaying
			&& !play.endingSong && !play.isDead;
		key.visible = seen;
		cursor.enabled = seen;
		cursor.update(elapsed);
		if (!seen) return;
		var fall:Float = Math.min(1, (pos - KEY_FROM) / 550);
		key.setPosition(300 - key.width / 2 + 170 * (1 - fall), 598 - key.height / 2 - Math.abs(Math.cos(fall * Math.PI * 1.5)) * 150 * (1 - fall));
		key.angle = -35 - 300 * (1 - fall);
		var beat:Float = (pos - KEY_FROM) % 1700;
		var glow:Int = fall >= 1 && beat < 360 ? Std.int(150 * (1 - beat / 360)) : 0;
		key.setColorTransform(1, 1, 1, 1, glow, glow, glow, 0);
		#if debug if (cursor.testTarget == null) { cursor.testTarget = key; cursor.testCamera = videoCam; } #end
		var taken:Bool = cursor.justPressed && cursor.overlaps(key, videoCam);
		#if debug if (Sys.args().contains('-takekey') && fall >= 1) taken = true; #end // pruebas: se coge sola
		if (!taken) return;
		keyTaken = true;
		cursor.enabled = false;
		if (!states.OverworldState.songKeys.contains(KEY_ID)) states.OverworldState.songKeys.push(KEY_ID);
		FlxG.sound.play(Paths.sound('gaster_shop/key_get'), 1);
		FlxTween.tween(key, {alpha: 0, y: key.y - 90, angle: key.angle + 25}, 0.6, {ease: FlxEase.quadIn, onComplete: function(_) key.kill()});
	}

	// ------------------------------------------------------------------ notechart.hx
	function moveStrums(elapsed:Float)
	{
		var left:Float = FlxG.width * playerRatio - (112 * 4 + 4 * 3) / 2;
		var up:Float = ClientPrefs.data.downScroll ? 1 : -1;
		for (row => strums in [play.playerStrums, play.opponentStrums])
			for (i => strum in strums.members)
			{
				if (i > 3) continue;
				var baseX:Float = row == 0 ? left + i * NOTE_SPACING : opponentX[i];
				if (!bouncing || backend.Cards.on('purple')) // el bloque morado las deja quietas mientras dura
				{
					strum.setPosition(baseX, strumY);
					strum.angle = 0;
					continue;
				}
				var progress:Float = Math.min(1, jumpTimers[row][i] + elapsed / jumpTime);
				jumpTimers[row][i] = progress;
				strum.x = baseX + jumpX[row][i] * Math.sin(progress * Math.PI);
				strum.y = strumY + up * JUMP_HEIGHT * 4 * progress * (1 - progress);
				strum.angle = jumpAngle[row][i] * (1 - progress);
			}
	}

	/** applyStepLogic: cada 4 pasos, otro bote de las ocho flechas (hacia el lado contrario que el anterior). */
	function jumpStrums()
	{
		beatDirection = -beatDirection;
		for (row in 0...2)
			for (i in 0...4)
			{
				var dir:Int = (i % 2 == 0 ? 1 : -1) * beatDirection;
				jumpTimers[row][i] = 0;
				jumpX[row][i] = JUMP_SIDE * dir * FlxG.random.float(0.8, 1.25);
				jumpAngle[row][i] = 7 * dir * FlxG.random.float(0.6, 1.2);
			}
	}

	function fadeStrums(strums:FlxTypedGroup<StrumNote>, alpha:Float)
		for (strum in strums.members) FlxTween.tween(strum, {alpha: alpha}, 0.25, {ease: FlxEase.quartOut});

	function slidePlayer(ratio:Float)
	{
		if (stillArrows) return;
		FlxTween.num(playerRatio, ratio, 0.25, {ease: FlxEase.quartOut}, function(v:Float) playerRatio = v);
	}

	function setTexts(alpha:Float)
		for (txt in [hud.accuracyTxt, hud.missesTxt, hud.scoreTxt]) txt.alpha = alpha;

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (zones != null) zones.update(elapsed);
		updateKey(elapsed);
		if (ramActive) updateGoggles(elapsed);
		if (purple.scale.x != 1) syncOffset(purple); // se da la vuelta poco a poco
		var i:Int = shards.length;
		while (i-- > 0)
		{
			var s:MissclickShard = shards[i];
			s.life -= elapsed;
			s.velY += s.gravity * elapsed;
			s.spr.x += s.velX * elapsed;
			s.spr.y += s.velY * elapsed;
			s.spr.angle += s.spin * elapsed;
			if (s.life > 0) continue;
			shards.splice(i, 1);
			play.remove(s.spr, true);
			s.spr.destroy();
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		moveStrums(elapsed);
	}

	/** Las gafas rebotan sobre el carnero: suben de golpe al tocarlo y cada vez se rompen de otra forma. */
	function updateGoggles(elapsed:Float)
	{
		var below:Bool = goggles.y > ram.y - 50;
		if (below)
		{
			gogglesVel = -1000;
			if (!gogglesBelow)
			{
				var n:Int = FlxG.random.int(1, 4, [lastGoggles]);
				lastGoggles = n;
				act(goggles, '${n}die', true);
				sound('gogglehit$n', 0.55);
			}
		}
		else gogglesVel += 2500 * elapsed;
		gogglesBelow = below;
		goggles.x = ram.x - ram.width / 2.5;
		goggles.y += gogglesVel * elapsed;
	}

	function sound(name:String, volume:Float = 1)
		FlxG.sound.play(Paths.sound('bikini/$name'), volume);

	function after(time:Float, func:Void->Void)
		new FlxTimer().start(time, function(_) func());

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (note.isSustainNote || !useCup) return;
		// en la reunion, Bob levanta el vaso con cada nota a la izquierda
		FlxTween.cancelTweensOf(cup);
		cup.alpha = note.noteData == 0 ? 1 : 0;
		if (note.noteData != 0) return;
		cup.setPosition(cnX(dad) + 350, cnY(dad) + 250);
		FlxTween.tween(cup, {y: cup.y - 200}, 0.25, {ease: FlxEase.expoOut, onComplete: function(_)
		{
			FlxTween.tween(cup, {y: cup.y + 200}, 0.25, {ease: FlxEase.quartIn, onComplete: function(_) cup.alpha = 0});
		}});
	}

	// ------------------------------------------------------------------ pasos (stepHit de missclick.hx y de notechart.hx)
	override function songStep(step:Int)
	{
		switch (step)
		{
			case 0:
				FlxTween.tween(blackCover, {alpha: 0}, 0.5);
			case 16:
				FlxTween.tween(sun, {angle: 359}, 1.5, {ease: FlxEase.backInOut});
			case 20:
				amongBird.scale.set(amongBird.scale.x / 2, amongBird.scale.y / 2); // 0.5 -> 0.25
				FlxTween.tween(amongBird, {x: -amongBird.x}, 1.5);
			case 118:
				FlxTween.tween(camHUD, {alpha: 1}, 0.5);
			case 256:
				act(green, 'walk');
				FlxTween.tween(green, {x: -green.x}, 15);
			case 400:
				cheezitWalk();
			case 640:
				act(yellow, 'walk');
				FlxTween.tween(yellow, {x: -520}, 4, {onComplete: function(_) act(yellow, 'idle')});
			case 698:
				act(yellow, 'wave');
			case 736:
				throwGun();
				FlxTween.tween(boyfriend, {y: boyfriend.y - 200}, 0.3, {ease: FlxEase.quartOut, onComplete: function(_)
				{
					FlxTween.tween(boyfriend, {y: boyfriend.y + 200}, 0.2, {ease: FlxEase.quartIn});
				}});
			case 744:
				act(yellow, 'run');
				FlxTween.tween(yellow, {x: -470}, 0.25, {ease: FlxEase.backIn, onComplete: function(_)
				{
					act(yellow, 'fall');
					after(0.06, function() act(yellow, 'die'));
				}});
			case 1252:
				FlxTween.tween(camGame, {angle: 360}, 0.6, {ease: FlxEase.expoIn, onComplete: function(_)
				{
					camGame.angle = 0;
					useCup = false;
					cup.alpha = 0;
				}});
			case 1268:
				fadeStrums(play.opponentStrums, 0);
				fadeStrums(play.playerStrums, 0);
				FlxTween.tween(play.healthBar, {alpha: 0}, 0.25);
				setTexts(0);
			case BOUNCE_STEP:
				backFromMeeting();
			case 1445:
				kevinAndBlack();
			case 1600:
				if (isDemon)
				{
					act(josuke, 'run', true);
					FlxTween.tween(josuke, {x: holabob.x}, 6, {onComplete: function(_) act(josuke, 'idle')});
				}
				else
				{
					act(smallbob, 'walk');
					FlxTween.tween(smallbob, {x: -400}, 7, {onComplete: function(_) act(smallbob, 'nose')});
				}
			case 1614:
				grannyAndFreddy();
			case 1640:
				ramActive = true;
				act(ram, 'run', true);
				FlxTween.tween(ram, {x: -ram.x * 1.5}, 10, {onComplete: function(_) ramActive = false});
			case 1650:
				goat.alpha = 1;
				act(goat, 'parry');
				goat.animation.finishCallback = function(name:String) switch (name)
				{
					case 'parry': act(goat, 'wave');
					case 'wave': act(goat, 'hide');
					case 'hide': goat.alpha = 0;
				};
			case 1660:
				FlxTween.tween(gf, {alpha: 0}, 2);
			case 1686:
				if (isDemon) demonHit();
				else holabobRun();
			case 1766:
				fadeStrums(play.opponentStrums, 0.666);
				slidePlayer(0.75 - 0.0833);
			case 1770:
				fadeStrums(play.opponentStrums, 0.333);
				slidePlayer(0.75 - 0.0833 * 2);
			case 1774:
				fadeStrums(play.opponentStrums, 0);
				fadeStrums(play.playerStrums, 0.9);
				slidePlayer(0.5);
			case 2038:
				sabotaging = false;
				defeat.alpha = 1;
			case 2116:
				for (e in hudAlphaElements())
				{
					FlxTween.cancelTweensOf(e, ['alpha']);
					e.alpha = 0;
				}
			case 2214:
				blackCover.alpha = 1;
				FlxTween.tween(camHUD, {alpha: 0}, 0.5, {ease: FlxEase.expoIn});
		}
		if (step >= 976 && step < 1252) meetingStep(step);
		if (sabotaging && (step - BOUNCE_STEP) % 16 == 0)
		{
			FlxTween.cancelTweensOf(sabotage);
			sabotage.alpha = 0.5;
			FlxTween.tween(sabotage, {alpha: 0}, 1.5, {ease: FlxEase.quartOut});
		}
		if (bouncing && (step - BOUNCE_STEP) % JUMP_STEPS == 0) jumpStrums();
	}

	/** Pasos 976-1228: alguien da el aviso y empieza la reunion. Los mensajes del chat son los del mod. */
	function meetingStep(step:Int)
	{
		switch (step)
		{
			case 976:
				FlxTween.tween(report, {alpha: 1}, 0.33, {ease: FlxEase.expoIn});
				blackCover.alpha = 1;
				FlxTween.cancelTweensOf(camHUD, ['alpha']);
				camHUD.alpha = 0;
			case 980:
				yellow.alpha = 0;
				for (spr in [sky2, sandyBack, table, treeMeeting, bluezer]) spr.alpha = 1;
			case 1004:
				for (e in hud.hudElements()) e.alpha = 0;
				FlxTween.cancelTweensOf(report);
				report.alpha = blackCover.alpha = 0;
				camHUD.alpha = 1;
				gf.alpha = 0;
				useCup = true;
				say('red', 'Sorry, missclick', 2);
				act(treeMeeting, 'idle', true);
				act(bluezer, 'idle', true);
			case 1020:
				act(treeMeeting, 'point', true);
				say('tree', 'anyone wanna blow bubbles w me', 2);
			case 1036: say('bf', "IGNORE EVERYTHING RED SAYS\nI DIDN'T DO ANYTHING", 2);
			case 1054:
				say('bluezer', 'what', 0.66);
				act(bluezer, 'what', true);
			case 1060 | 1100: act(treeMeeting, 'reset_idle', true);
			case 1064: say('cabrona', 'GUYS THIS IS SERIOUS.', 1);
			case 1068: act(treeMeeting, 'poke', true);
			case 1072: say('mahyo', 'I saw Teal Kill Teal in Lobby', 2);
			case 1076 | 1140: act(bluezer, 'reset_idle', true);
			case 1078 | 1142: act(bluezer, 'idle', true);
			case 1092: say('mahyo', 'Holabob licked my dog\nand i dont know hwo to feel.', 1);
			case 1106:
				say('bluezer', '????????', 1);
				act(bluezer, 'huh', true);
			case 1110: say('leegee', 'Can we just vote maroon', 1.15);
			case 1112: act(bluezer, 'left_huh', true);
			case 1116 | 1120: act(bluezer, 'huh', true);
			case 1118:
				say('leegee', 'wait no pink.', 2);
				act(bluezer, 'left_huh', true);
			case 1122: say('leegee', 'what color even is that', 1);
			case 1124: act(bluezer, 'whatever', true);
			case 1136:
				say('tree', 'Anyone. please.', 0.66);
				act(treeMeeting, 'sad', true);
			case 1144: act(treeMeeting, 'sad_point', true);
			case 1146: say('holabob', 'Uh guys.', 2);
			case 1152: say('purp', 'sorry was afk', 2);
			case 1170: say('holabob', 'I got stuck in the textbox', 2);
			case 1180: act(treeMeeting, 'sad_poke', true);
			case 1184:
				say('mahyo', 'need help? if youd like,\ni can cover the basics of how to make\na joke, general comedy, and\neven the best medicine.', 2);
			case 1192: say('cheezit', 'you guys heard of top 10 among us pranks', 2);
			case 1208: say('purp', 'What I miss', 2);
			case 1216:
				say('bluezer', 'we all gon die', 2);
				act(bluezer, 'die', true);
				act(treeMeeting, 'sad', true);
			case 1224: say('cheezit', 'purple nothing happened', 2);
			case 1228: say('cabrona', 'GUYS. WE NEED TO VOTE.', 2);
		}
	}

	/** createChatMessage: el globo del chat de la reunion, que sube desde abajo (en downscroll, baja desde arriba). */
	function say(icon:String, message:String, duration:Float)
	{
		removeChat(chat);
		var down:Bool = ClientPrefs.data.downScroll;
		var group:FlxSpriteGroup = new FlxSpriteGroup();
		chat = group;
		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image(HUD + 'diag'));
		bg.setGraphicSize(775, 118);
		bg.updateHitbox();
		group.add(bg);
		var face:FlxSprite = new FlxSprite().loadGraphic(Paths.image(HUD + icon));
		var s:Float = Math.min(92 / face.width, 92 / face.height);
		face.scale.set(s, s);
		face.updateHitbox();
		face.setPosition(21, (118 - face.height) / 2);
		group.add(face);
		var txt:FlxText = new FlxText(0, 0, 775 - (21 + 92 + 21 + 25), message, 30);
		txt.setFormat(Paths.font('bikini-krabbypatty.otf'), 30, FlxColor.BLACK);
		txt.setPosition(21 + 92 + 21, (118 - txt.height) / 2);
		group.add(txt);
		for (spr in group.members) spr.antialiasing = ClientPrefs.data.antialiasing;
		group.scrollFactor.set();
		group.cameras = [camHUD];

		var restY:Float = down ? 20 : FlxG.height - 118 - 20;
		group.setPosition((FlxG.width - 775) / 2, down ? -118 : FlxG.height);
		group.alpha = 0;
		FlxTween.tween(group, {alpha: 1}, 0.1);
		FlxTween.tween(group, {y: restY + (down ? 12 : -12)}, 0.15, {ease: FlxEase.cubeOut, onComplete: function(_)
		{
			FlxTween.tween(group, {y: restY}, 0.1, {ease: FlxEase.elasticOut});
		}});
		FlxTween.tween(group, {alpha: 0}, 0.2, {startDelay: duration, ease: FlxEase.cubeIn, onComplete: function(_) removeChat(group)});
		play.add(group);
	}

	function removeChat(group:FlxSpriteGroup)
	{
		if (group == null) return;
		FlxTween.cancelTweensOf(group);
		play.remove(group, true);
		group.destroy();
		if (chat == group) chat = null;
	}

	/** Paso 1406: se acaba la reunion, vuelve el HUD y las flechas empiezan a botar. */
	function backFromMeeting()
	{
		FlxTween.tween(camHUD, {alpha: 1}, 0.25, {ease: FlxEase.expoIn});
		for (spr in [sky2, sandyBack, table, treeMeeting, bluezer]) spr.alpha = 0;
		gf.alpha = purple.alpha = 1;
		fadeStrums(play.opponentStrums, 1);
		fadeStrums(play.playerStrums, 1);
		var bar:Array<FlxSprite> = [play.healthBar, play.iconP1, play.iconP2];
		for (spr in bar) FlxTween.tween(spr, {alpha: 1}, 0.25);
		setTexts(1);
		sabotaging = true;
		if (!stillArrows)
		{
			bouncing = true;
			jumpTime = Conductor.stepCrochet / 1000 * 3.6;
		}
		treeAndPurple();
		captainRun();
	}

	// ------------------------------------------------------------------ los tripulantes
	function cheezitWalk()
	{
		act(cheezit, 'walk_one');
		var chain:Array<String> = ['open', 'go_in', 'clip', 'last_push', 'hand_back', 'finger', 'spin_finger', 'down'];
		FlxTween.tween(cheezit, {x: -1000}, 6, {onComplete: function(_)
		{
			act(cheezit, 'open');
			cheezit.animation.finishCallback = function(name:String)
			{
				var i:Int = chain.indexOf(name);
				if (i < 0) return;
				if (i < chain.length - 1)
				{
					act(cheezit, chain[i + 1]);
					return;
				}
				act(cheezit, 'walk_two');
				cheezit.scale.x = -1;
				FlxTween.tween(cheezit, {x: -1801}, 6);
			};
		}});
	}

	/** Among Boy le tira la pistola al amarillo en parabola. */
	function throwGun()
	{
		var x:Float = cnX(boyfriend) + 30;
		var y:Float = cnY(boyfriend);
		var endX:Float = yellow.x;
		var endY:Float = yellow.y;
		gun.alpha = 1;
		gun.setPosition(x, y);
		FlxTween.num(0, 1, 1, {onComplete: function(_) gun.alpha = 0}, function(t:Float)
		{
			gun.setPosition(x + (endX - x) * t, y + (endY - y) * t - 300 * 4 * t * (1 - t));
		});
		FlxTween.tween(gun, {angle: 359}, 1);
	}

	/** El capitan corre, se pasa de largo, vuelve, frena, lee y se va (el mod define handleCaptain dos veces: vale la segunda). */
	function captainRun()
	{
		var pos:Float = 200;
		act(captain, 'run');
		captain.scale.x = -1;
		FlxTween.tween(captain, {x: pos - 300}, 3, {onComplete: function(_)
		{
			captain.scale.x = 1;
			FlxTween.tween(captain, {x: pos + 300}, 1, {onComplete: function(_)
			{
				captain.scale.x = -1;
				FlxTween.tween(captain, {x: pos + 100}, 0.4, {onComplete: function(_)
				{
					act(captain, 'halt');
					FlxTween.tween(captain, {x: pos}, 0.5, {ease: FlxEase.quartOut, onComplete: function(_) captainRead(pos)});
				}});
			}});
		}});
	}

	function captainRead(pos:Float)
	{
		act(captain, 'stop', true);
		captain.animation.finishCallback = function(name:String)
		{
			if (name != 'stop') return;
			act(captain, 'read', true);
			after(1, function() act(captain, 'left_read', true));
			after(2, function() act(captain, 'read', true));
			after(3, function() act(captain, 'nod', true));
			after(5, function()
			{
				act(captain, 'run', true);
				captain.scale.x = -1;
				FlxTween.tween(captain, {x: pos - 500}, 0.7, {onComplete: function(_)
				{
					captain.scale.x = 1;
					FlxTween.tween(captain, {x: 2000}, 4);
				}});
			});
		};
	}

	function kevinAndBlack()
	{
		var kevinEnd:Float = -kevin.x;
		act(kevin, 'run', true);
		act(black, 'run');
		FlxTween.tween(kevin, {x: kevinEnd}, 5.5);
		FlxTween.tween(black, {x: kevinEnd - Math.abs(black.x - kevin.x)}, 5.5, {onComplete: function(_)
		{
			FlxTween.tween(black, {x: -2000}, 7);
			act(black, 'walk', true);
			act(kevin, 'die', true);
			sound('kevindie');
			FlxTween.tween(kevin, {x: -300}, 2, {ease: FlxEase.quartOut, onComplete: function(_) FlxTween.tween(kevin, {alpha: 0}, 1)});
		}});
	}

	function grannyAndFreddy()
	{
		var speed:Float = Math.abs(2 * granny.x) / 10;
		act(granny, 'drive', true);
		FlxTween.tween(granny, {x: -granny.x}, 10);
		after(7, function()
		{
			act(freddy, 'dash', true);
			sound('fazrun');
			FlxTween.tween(freddy, {x: granny.x - speed}, 1, {onComplete: function(_)
			{
				act(freddy, 'die', true);
				sound('fazstop');
				FlxTween.tween(freddy, {x: freddy.x + 100}, 0.75, {ease: FlxEase.quartOut});
				after(1, function() act(freddy, 'dust', true));
			}});
		});
	}

	function demonHit()
	{
		act(josuke, 'look', true);
		demon.scale.x = -1;
		FlxTween.tween(demon, {x: holabob.x}, 2, {ease: FlxEase.quartIn, onComplete: function(_)
		{
			josuke.alpha = 0;
			sound('justhit');
			FlxTween.tween(demon, {x: -2000}, 2, {ease: FlxEase.backIn});
		}});
	}

	/** Holabob viene corriendo desde el fondo, tropieza con Smallbob (le salta la nariz) y cae resbalando hacia la camara. */
	function holabobRun()
	{
		act(holabob, 'run');
		holabob.scale.set(0.5, 0.5);
		holabob.alpha = 0;
		FlxTween.tween(holabob, {alpha: 1}, 1);
		FlxTween.tween(holabob, {y: holabob.y + 140}, 3);
		FlxTween.tween(holabob.scale, {x: 1, y: 1}, 3, {onComplete: function(_)
		{
			act(holabob, 'trip');
			act(smallbob, 'what');
			nose.setPosition(smallbob.x + 200, smallbob.y);
			nose.alpha = 1;
			FlxTween.tween(nose, {x: nose.x + 1000}, 2);
			FlxTween.tween(nose, {y: nose.y - 1000}, 1.5, {ease: FlxEase.expoIn});
			var startY:Float = holabob.y;
			FlxTween.num(0, 1, 1, {onComplete: function(_) holabobSlide()}, function(t:Float)
			{
				holabob.y = startY + 180 * t - 150 * 4 * t * (1 - t);
			});
		}});
	}

	function holabobSlide()
	{
		act(holabob, 'fall');
		act(smallbob, 'sad');
		sound('holabobtrip', 1.25);
		FlxTween.tween(holabob, {y: holabob.y + 500}, 2, {ease: FlxEase.quadOut});
		FlxTween.tween(holabob.scale, {x: 1.5, y: 1.5}, 2, {ease: FlxEase.quadOut, onComplete: function(_)
		{
			FlxTween.tween(holabob, {alpha: 0}, 0.5);
		}});
	}

	/** El arbol se acerca al morado a soplarle una burbuja; el morado se asusta, salta y lo aplasta al salir corriendo. */
	function treeAndPurple()
	{
		act(purple, 'idle', true);
		var treeY:Float = tree.y;
		FlxTween.tween(tree, {x: purple.x - 350}, 5, {onComplete: function(_)
		{
			act(tree, 'wag', true);
			after(1.5, function()
			{
				act(tree, 'blow', true);
				FlxTween.tween(tree, {y: tree.y - 50}, 0.5, {onComplete: function(_)
				{
					tree.y = treeY;
					purpleRuns();
				}});
				tree.animation.finishCallback = function(name:String) if (name == 'blow') tree.y = treeY;
			});
		}});
	}

	function purpleRuns()
	{
		act(purple, 'freak', true);
		sound('popbubble', 0.75);
		after(0.5, function()
		{
			var groundY:Float = purple.y;
			act(purple, 'run', true);
			sound('purplejump', 0.75);
			FlxTween.tween(purple, {y: groundY - (30 + purple.width / 2)}, 0.25, {ease: FlxEase.quartOut, onComplete: function(_)
			{
				FlxTween.tween(purple, {y: groundY}, 0.25, {ease: FlxEase.quartIn, onComplete: function(_) purpleCrush()});
			}});
		});
	}

	override function destroy()
	{
		if (cursor != null) cursor.destroy();
		super.destroy();
	}

	function purpleCrush()
	{
		FlxTween.tween(purple.scale, {x: -1}, 0.25);
		FlxTween.tween(purple, {x: tree.x}, 0.6, {ease: FlxEase.backIn, onComplete: function(_)
		{
			act(tree, 'die', true);
			sound('treesplat', 0.75);
			FlxTween.tween(purple, {x: -2000}, 0.3, {onComplete: function(_)
			{
				sound('shardpurple', 0.75);
				spawnShards(purple.x + 200, purple.y);
			}});
		}});
	}

	function spawnShards(x:Float, y:Float)
	{
		for (i in 0...14)
		{
			var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(DIR + 'shard' + FlxG.random.int(1, 6)));
			spr.x -= spr.width / 2;
			spr.y -= spr.height / 2;
			spr.antialiasing = ClientPrefs.data.antialiasing;
			play.add(spr);
			shards.push({spr: spr, velX: FlxG.random.float(550, 1650), velY: FlxG.random.float(-800, 150), gravity: FlxG.random.float(700, 2100),
				spin: FlxG.random.float(-600, 600), life: FlxG.random.float(1.2, 2)});
		}
	}
}
