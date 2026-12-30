package states.stages;

import backend.Cards;
import flixel.FlxBasic;
import flixel.math.FlxRect;
import flixel.text.FlxText;
import flixel.tweens.FlxEase.EaseFunction;
import flixel.ui.FlxBar;
import flixel.ui.FlxBar.FlxBarFillDirection;
import objects.Note;
import objects.StrumNote;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.objects.NoHealZones;
import states.stages.objects.SyncedVideo;

/**
 * Silly Billy (Hit Single, semana YOURSELF; su motor deriva de Nightmare Vision), escenario "hit-single-billy". Port de
 * su stages/billy.hxs y songs/silly-billy/healthbar.hxs (tools/ports/hit_single.py, write_silly_billy):
 *  - Capas (zIndex de su script; en su motor los add de un escenario van a su grupo y se ordenan): el espejo, las
 *    flechas y notas del rival (en la camara del juego, dentro del espejo), el suelo, el marco, el rival, la letra
 *    animada, BF, la esquina y el negro. En el HUD: vineta, video, franjas, letra de texto, barra y flechas de BF.
 *  - Modchart del rival (su ModManager): transformX 730, transformY 400, transformZ 0,25 (perspectiva: todo x1,333
 *    desde el centro de la pantalla), flip -0,25, boost 1 (las notas salen de detras del suelo y aceleran al llegar),
 *    sudden 0,9 con suddenOffset 1 y alpha 0,5. Las cuentas son las de sus modificadores (ver modchartPos); el brillo
 *    blanco del sudden no se hace: le toca a notas a mas de 1,5 s, que estan fuera de la pantalla.
 *  - BF: opponentSwap (0,5 = centro) y alpha, con los tweens de los eventos.
 *  - Camara: zoom 0,625 en el rival y 0,5 en BF (onMoveCamera, cada fotograma salvo con el zoom bloqueado), mas
 *    defaultCamZoomAdd ("zoomin"); el "cameraOffset" de cada animacion; bote cada N pulsos ("Hit Single Bop").
 *  - Videos sin sonido: open.mp4 al empezar (camOther; al acabar se ve el juego) y SO_STAY_FINAL.mp4 en "vid" (HUD;
 *    al acabar, el filtro azul de blue.frag en el juego y el HUD).
 *  - Su barra de vida: marco, dos barras (BF de azul a blanco, Billy de rojo oscuro) y sus iconos (Billy con 5 caras,
 *    "icon switch"). El rival quita vida al cantar (la mitad de la de la nota, con 0,1 o mas) y "hurt" quita 0,05 con
 *    mas de 0,5 (los dos con play.drainHealth: la carta azul los quita).
 * Nuestro (castillo de W7, 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md):
 *  - **El final no cura** (`NoHealZones`): al acabar SO_STAY_FINAL.mp4 vuelven la barra de vida y la puntuacion (el mod las quitaba en "pre" y no
 *    volvian), la vida se llena y ya no hay forma de curarse; Billy solo la baja hasta el 40 %, lo demas son los fallos. Carta naranja.
 *  - **La llave escondida** (mision `key` de su nodo, `world7_key`; no abre nada): sale del espejo cuando se rompe y se queda en la base de la
 *    columna, entre los dos: ahi se ve en el plano de Billy y en el de BF. Se recoge con un clic, como la de Bad Day: antes del video o ya en el final.
 *  - Con la carta morada, las flechas de BF no se van al centro.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
@:access(objects.StrumNote)
class SillyBillyStage extends BaseStage
{
	static inline final IMG:String = 'hit-single/billy';
	/** Duraciones (ms) de open.mp4 y SO_STAY_FINAL.mp4: si un video no llega a acabar, lo de su final pasa igual. */
	static inline final OPEN_LENGTH:Float = 11133;
	/** Saltando open.mp4: la cancion va aqui (la primera nota del rival es a los 11098 ms). */
	static inline final OPEN_SKIP_TO:Float = 10700;
	static inline final STAY_LENGTH:Float = 34109;
	/** y de la barra de vida de su HUD (la de Psych 0.6: 0,89 de la pantalla + 4; arriba 0,11). */
	static inline final HB_UP:Float = 644.8;
	static inline final HB_DOWN:Float = 83.2;

	/** Cuando empieza "vid" (ms): el final sin cura va desde que acaba su video. */
	static inline final VID_AT:Float = 303035;
	/** Lo que quita cada nota de Billy en el final, y hasta donde. */
	static inline final LAST_DRAIN:Float = 0.01;
	static inline final LAST_FLOOR:Float = 0.8;
	/** La llave: la da su mision del mapa. Donde sale, donde cae (su centro, en el escenario) y lo que se amplia el dibujo de 16 x 16. */
	public static inline final KEY_ID:String = 'world7_key';
	static final KEY_FROM:Array<Float> = [1330, 760];
	static final KEY_SPOT:Array<Float> = [1610, 1267];
	static inline final KEY_SCALE:Float = 0.85;

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var mirror:FlxSprite;
	var blackScreen:FlxSprite;
	var lyric:FlxAnimate;
	var lyrics:FlxText;
	var openVid:SyncedVideo;
	/** Aviso para saltar open.mp4 (26/12/2026). */
	var openSkip:objects.HoldToSkip;
	var myWay:SyncedVideo;
	var openDone:Bool;
	var stayAt:Float;
	var stayDone:Bool;
	var blue:ErrorHandledRuntimeShader;

	// camara (su PlayState: defaultCamZoom, defaultCamZoomAdd, camZoomLock, beatsPerZoom)
	var camZoom:Float;
	var zoomAdd:Float;
	var zoomLock:Bool;
	var zoomTween:FlxTween;
	var bopEvery:Int;

	// modchart: [BF, rival]
	var swap:Array<Float>;
	var alphaMod:Array<Float>;
	var alphaTweens:Array<FlxTween>;
	var swapTween:FlxTween;

	// las flechas y notas del rival se dibujan en la camara del juego, entre el espejo y el suelo
	var hiddenCams:Array<FlxCamera>;
	var gameCams:Array<FlxCamera>;
	var clip:FlxRect;

	// barra de vida
	var bar:FlxSprite;
	var actualBar:FlxBar;
	var evilBar:FlxBar;
	var iconP:FlxSprite;
	var iconOpp:FlxSprite;

	var lastPart:NoHealZones;
	var key:FlxSprite;
	var keyReady:Bool;
	var keyTaken:Bool;
	var cursor:states.stages.objects.PadCursor;

	override function create()
	{
		openDone = stayDone = zoomLock = keyReady = keyTaken = false;
		stayAt = -1;
		camZoom = 0.725;
		zoomAdd = 0;
		bopEvery = 4;
		swap = [0, 0];
		alphaMod = [0, 0.5];
		alphaTweens = [null, null];
		var hidden:FlxCamera = new FlxCamera();
		hidden.visible = false;
		hiddenCams = [hidden];
		gameCams = [camGame];
		clip = FlxRect.get();

		// SpriteFromSheet en (0, 0): cada pieza de bgAssets va en su sitio de su fotograma
		mirror = image('silly_mirror', 0, 0);
		Paths.image('$IMG/broken_mirror');
		add(new BillyStrumDrawer(this));
		image('floor', 0, 989);
		image('front', 416, 0);
	}

	function image(key:String, x:Float, y:Float, ?doAdd:Bool = true):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('$IMG/$key'));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		if (doAdd) add(spr);
		return spr;
	}

	override function createPost()
	{
		// el rival quita vida por cada trozo de sus notas largas: las tuyas curan igual, como en el motor del mod
		play.sustainsHeal = true;
		play.camZooming = true;
		play.camZoomingMult = 0; // los botes van en beatHit, cada bopEvery pulsos
		play.showRating = play.showCombo = false;
		camGame.bgColor = 0x00000000;

		// la letra animada (atlas de Animate), entre el rival y BF
		lyric = new FlxAnimate(1600, 1130);
		Paths.loadAnimateAtlas(lyric, '$IMG/lyric');
		lyric.anim.addBySymbol('lyric', 'story_of_yourtalebilly', 24, false);
		lyric.antialiasing = ClientPrefs.data.antialiasing;
		lyric.visible = false;
		insert(members.indexOf(boyfriendGroup), lyric);

		var after:Int = members.indexOf(boyfriendGroup) + 1;
		var corner:FlxSprite = image('corner', 2482, 1679, false);
		insert(after, corner);
		blackScreen = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		blackScreen.scale.set(FlxG.width * 2, FlxG.height * 2);
		blackScreen.updateHitbox();
		blackScreen.scrollFactor.set();
		blackScreen.screenCenter();
		blackScreen.alpha = 0;
		insert(after + 1, blackScreen);

		// HUD, por debajo de la barra y las flechas de BF
		var hudAt:Int = members.indexOf(play.uiGroup);
		var vig:FlxSprite = image('vignette', 0, 0, false);
		vig.cameras = [camHUD];
		insert(hudAt++, vig);
		myWay = new SyncedVideo('$IMG/SO_STAY_FINAL', camHUD, function(v) v.screenCenter());
		#if VIDEOS_ALLOWED
		if (myWay.sprite != null)
		{
			myWay.sprite.visible = false;
			insert(hudAt++, myWay.sprite);
		}
		#end
		var bars:FlxSprite = image('bars', 0, 0, false);
		bars.cameras = [camHUD];
		insert(hudAt++, bars);
		lyrics = new FlxText();
		lyrics.setFormat(Paths.font('hit-single-times.ttf'), 48, 0xFFCFA92D, CENTER, OUTLINE, FlxColor.BLACK);
		lyrics.borderSize = 2;
		lyrics.text = 'IM HORNY!'; // su script mide el alto con esto
		lyrics.cameras = [camHUD];
		lyrics.screenCenter(X);
		lyrics.y = FlxG.height - lyrics.height;
		lyrics.text = '';
		insert(hudAt++, lyrics);

		openVid = new SyncedVideo('$IMG/open', camOther, function(v)
		{
			v.scale.set(1.5, 1.5);
			v.updateHitbox();
			v.screenCenter();
		});
		#if VIDEOS_ALLOWED
		if (openVid.sprite != null) add(openVid.sprite);
		#end

		blue = ClientPrefs.data.shaders ? play.createRuntimeShader('hit-single-blue') : null;
		if (blue != null)
		{
			blue.setFloat('hue', 1.3);
			blue.setFloat('pix', 0.00001);
			blue.setFloat('AMT', 0);
			blue.setFloat('SPEED', 0);
			blue.setFloat('iTime', 0);
		}

		for (strum in play.strumLineNotes.members)
		{
			FlxTween.cancelTweensOf(strum); // la entrada de las flechas: ni se ve (HUD y juego a 0) ni pinta aqui
			strum.alpha = 1;
		}
		for (strum in play.opponentStrums.members)
		{
			strum.scrollFactor.set(1, 1);
			strum.cameras = hiddenCams;
		}

		buildHealthBar(ClientPrefs.data.downScroll);
		// el corazon tachado, a la derecha de la barra
		lastPart = new NoHealZones(play, [[VID_AT + STAY_LENGTH, 1e9]], 60, 250, 795, bar.y + bar.height / 2);
		camHUD.alpha = 0;
		camGame.alpha = 0;
	}

	function buildHealthBar(down:Bool)
	{
		var hbY:Float = down ? HB_DOWN : HB_UP;
		var ui = play.uiGroup;
		var at:Int = ui.members.indexOf(play.scoreTxt); // su scoreTxt va encima de todo (zIndex 999)
		if (at < 0) at = ui.members.length;

		bar = new FlxSprite().loadGraphic(Paths.image('$IMG/ui/healthbar'));
		bar.scale.set(0.5, 0.5);
		bar.updateHitbox();
		bar.screenCenter();
		bar.x -= 250;
		bar.y = (hbY - bar.height / 2) - 15;
		bar.antialiasing = ClientPrefs.data.antialiasing;

		actualBar = new FlxBar(0, 0, LEFT_TO_RIGHT, 327, 28);
		actualBar.createGradientBar([0xFF000000, 0xFF000000], [0xFF1565C0, 0xFFFFFFFF], 1, 90);
		actualBar.setPosition(420, 615.8);
		evilBar = new FlxBar(0, 0, RIGHT_TO_LEFT, 330, 36);
		evilBar.createGradientBar([0xFF000000, 0xFF000000], [0xFF8A0101, 0xFF000000], 1, 90);
		evilBar.setPosition(405 - evilBar.width - 25, 623.8);

		iconP = new FlxSprite();
		iconP.loadGraphic(Paths.image('$IMG/ui/bficon'), true, 150, 150);
		iconP.animation.add('bf', [0, 1], 0, false, true);
		iconP.animation.play('bf');
		iconP.setPosition(400, bar.y + bar.height / 2 - iconP.height / 2);
		iconP.flipX = true;
		iconP.antialiasing = ClientPrefs.data.antialiasing;

		var faces = Paths.image('$IMG/ui/billyicon');
		iconOpp = new FlxSprite();
		iconOpp.loadGraphic(faces, true, Math.floor(faces.width / 5), faces.height);
		for (i in 0...5) iconOpp.animation.add('$i', [i], 0, false, false);
		iconOpp.animation.play('1');
		iconOpp.setPosition(405 - iconOpp.width, bar.y + bar.height / 2 - iconOpp.height / 2);
		iconOpp.antialiasing = ClientPrefs.data.antialiasing;

		if (down)
		{
			bar.y += 25;
			iconP.y += 25;
			iconOpp.y += 25;
			actualBar.y = hbY;
			evilBar.y = actualBar.y;
		}
		for (obj in ([actualBar, evilBar, bar, iconP, iconOpp] : Array<FlxSprite>))
			ui.insert(at++, obj);

		play.healthBar.visible = false;
		play.iconP1.visible = false;
		play.iconP2.visible = false;
		play.scoreTxt.y = hbY - 4 + 36 + 10; // su scoreTxt (barra de fondo + 36) y el +10 de su script
		updateHealthBar();
	}

	function updateHealthBar()
	{
		var percent:Float = FlxMath.bound(play.health / 2 * 100, 0, 100);
		actualBar.percent = percent;
		evilBar.percent = 100 - percent;
		play.scoreTxt.x = 213.75 - play.scoreTxt.width / 3;
		iconP.animation.curAnim.curFrame = percent < 20 ? 1 : 0;
	}

	override function startSong()
	{
		openVid.start(0);
		#if VIDEOS_ALLOWED
		if (openVid.sprite == null || play.startedMid) return;
		openSkip = new objects.HoldToSkip(skipOpen, play.camOther);
		add(openSkip);
		#end
	}

	/** open.mp4 (sin notas) se salta manteniendo Esquivar, como las demas entradas. */
	function skipOpen()
	{
		if (openDone || Conductor.songPosition >= OPEN_SKIP_TO) return;
		play.setSongTime(OPEN_SKIP_TO);
		play.clearNotesBefore(OPEN_SKIP_TO);
		openVid.resumeLater(); // en su update, el video se recoloca donde va la musica
	}

	/** El final de open.mp4: se ve el juego. */
	function openEnd()
	{
		openDone = true;
		if (openSkip != null) openSkip.finish();
		#if VIDEOS_ALLOWED
		if (openVid.sprite != null) openVid.sprite.visible = false;
		#end
		openVid.stop();
		camGame.alpha = 1;
		camGame.zoom = 1.125;
		camHUD.zoom = 1.25;
		FlxTween.tween(camHUD, {alpha: 1}, 0.5, {ease: FlxEase.quadOut});
		camGame.flash(FlxColor.BLACK, 0.25);
	}

	/** El final de SO_STAY_FINAL.mp4: filtro azul y BF vuelve a la derecha. */
	function stayEnd()
	{
		stayDone = true;
		#if VIDEOS_ALLOWED
		if (myWay.sprite != null) myWay.sprite.visible = false;
		#end
		myWay.stop();
		zoomLock = false;
		if (blue != null)
		{
			camGame.filters = [new ShaderFilter(blue)];
			camHUD.filters = [new ShaderFilter(blue)];
		}
		blackScreen.alpha = 0;
		camGame.flash(FlxColor.BLACK, 2);
		lyric.visible = false;
		dad.visible = true;
		camGame.zoom = 1.1;
		if (swapTween != null) swapTween.cancel();
		swapTween = FlxTween.num(0.5, 0, 2, {ease: FlxEase.quadOut}, function(v) swap[0] = v);
		// el final sin cura: la vida vuelve a verse, y llena
		for (obj in ([play.timeBar, play.scoreTxt, play.timeTxt, bar, actualBar, evilBar, iconP, iconOpp] : Array<FlxSprite>))
			FlxTween.tween(obj, {alpha: 1}, 1, {ease: FlxEase.quadOut});
		if (!play.isDead) play.health = 2;
	}

	/** La llave sale del espejo roto, da vueltas en el aire y cae en la base de la columna, detras de los personajes. */
	function spawnKey()
	{
		if (key != null) return;
		key = new FlxSprite().loadGraphic(Paths.image('gaster_shop/keys/mirror')); // la del espejo, de Friday Night Dustin' (30/12/2026)
		key.antialiasing = ClientPrefs.data.antialiasing;
		key.scale.set(KEY_SCALE, KEY_SCALE);
		key.updateHitbox();
		key.setPosition(KEY_FROM[0] - key.width / 2, KEY_FROM[1] - key.height / 2);
		var at:Int = members.length;
		for (group in [dadGroup, boyfriendGroup]) at = Std.int(Math.min(at, members.indexOf(group)));
		insert(at, key);
		var endY:Float = KEY_SPOT[1] - key.height / 2;
		FlxTween.tween(key, {x: KEY_SPOT[0] - key.width / 2, angle: 720 - 35}, 1.1);
		FlxTween.tween(key, {y: key.y - 150}, 0.35, {ease: FlxEase.quadOut, onComplete: function(_)
			FlxTween.tween(key, {y: endY}, 0.75, {ease: FlxEase.quadIn, onComplete: function(_) keyReady = true})});
	}

	function updateKey()
	{
		if (!keyReady || keyTaken) return;
		// solo con el escenario a la vista: ni con el negro ni con el video
		var seen:Bool = blackScreen.alpha < 0.5 && (stayAt < 0 || stayDone) && !play.endingSong && !play.isDead;
		if (cursor == null) cursor = new states.stages.objects.PadCursor(play, camOther, 2); // el raton o, con mando, el stick y el boton de esquivar
		cursor.enabled = seen;
		cursor.update(FlxG.elapsed);
		#if debug cursor.testTarget = key; cursor.testCamera = camGame; #end
		if (seen && Std.int(Conductor.songPosition / 1700) != Std.int((Conductor.songPosition - FlxG.elapsed * 1000) / 1700))
			key.setColorTransform(1, 1, 1, 1, 150, 150, 150, 0); // un brillo de vez en cuando
		else if (key.colorTransform.redOffset > 0)
		{
			var glow:Int = Std.int(Math.max(0, key.colorTransform.redOffset - FlxG.elapsed * 420));
			key.setColorTransform(1, 1, 1, 1, glow, glow, glow, 0);
		}
		var taken:Bool = cursor.justPressed && cursor.overlaps(key, camGame);
		#if debug if (Sys.args().contains('-takekey')) taken = true; #end // pruebas: se coge sola
		if (!seen || !taken) return;
		keyTaken = true;
		cursor.enabled = false;
		if (!states.OverworldState.songKeys.contains(KEY_ID)) states.OverworldState.songKeys.push(KEY_ID);
		FlxG.sound.play(Paths.sound('gaster_shop/key_get'), 1);
		FlxTween.tween(key.scale, {x: KEY_SCALE * 1.07, y: KEY_SCALE * 1.07}, 0.5, {ease: FlxEase.quadOut});
		FlxTween.tween(key, {alpha: 0, y: key.y - 80, angle: key.angle + 25}, 0.6, {ease: FlxEase.quadIn, onComplete: function(_) key.kill()});
	}

	function tweenAlpha(player:Int, from:Float, to:Float, time:Float, ease:EaseFunction)
	{
		if (alphaTweens[player] != null) alphaTweens[player].cancel();
		alphaTweens[player] = FlxTween.num(from, to, time, {ease: ease}, function(v) alphaMod[player] = v);
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Hit Single Bop':
				var beats:Float = Std.parseFloat(value1);
				bopEvery = (Math.isNaN(beats) || beats < 1 || beats > 1000) ? 0 : Std.int(beats);

			case 'Silly Billy': // los eventos sin nombre de su script
				switch (value1)
				{
					case 'zoomin':
						var add:Float = Std.parseFloat(value2);
						zoomAdd = Math.isNaN(add) ? 0 : add;
					case 'hurt':
						if (play.health > 0.5) play.drainHealth(0.05);
					case 'setZoom':
						zoomLock = true;
						play.triggerEvent('Add Camera Zoom', '', '', strumTime);
						var zoom:Float = Std.parseFloat(value2);
						if (!Math.isNaN(zoom))
						{
							camZoom = zoom;
							camGame.zoom = zoom;
						}
					case 'removeLock':
						zoomLock = false;
				}

			case 'Hit Single Set Zoom': // su "Set Zoom" (multiplica defaultCamZoom)
				if (zoomTween != null)
				{
					zoomTween.cancel();
					zoomTween = null;
				}
				var mult:Float = Std.parseFloat(value1);
				if (Math.isNaN(mult)) mult = 1;
				var target:Float = camZoom * mult;
				if (value2 != null && value2.length > 0)
				{
					var duration:Float = Std.parseFloat(StringTools.trim(value2.split(',')[0]));
					if (!Math.isNaN(duration) && duration > 0)
						zoomTween = FlxTween.tween(camGame, {zoom: target}, duration, {ease: FlxEase.circOut, onComplete: function(_) zoomTween = null});
					else
						camGame.zoom = target;
				}
				camZoom = target;

			case 'icon switch':
				if (iconOpp.animation.exists(value1)) iconOpp.animation.play(value1);

			case 'ill make':
				illMake(value1, value2, strumTime);
		}
	}

	function illMake(what:String, text:String, strumTime:Float)
	{
		switch (what)
		{
			case 'hud in':
				swap[0] = 0.5;
				if (swapTween != null) swapTween.cancel();
				FlxTween.tween(camHUD, {alpha: 1}, 1.5, {ease: FlxEase.quadOut});
				tweenAlpha(0, 1, 0, 1.5, FlxEase.quadOut);
			case 'vid':
				stayAt = strumTime;
				#if VIDEOS_ALLOWED
				if (myWay.sprite != null) myWay.sprite.visible = true;
				#end
				myWay.start(strumTime);
			case 'anim':
				lyric.visible = true;
				dad.visible = false;
				lyric.anim.play('lyric', true);
			case 'black':
				FlxTween.tween(blackScreen, {alpha: 1}, 1.125, {ease: FlxEase.quadOut});
				FlxTween.num(0.6, 1.125, 0.75, {ease: FlxEase.backIn}, function(v) camZoom = v);
			case 'pre':
				for (obj in ([play.timeBar, play.scoreTxt, play.timeTxt, bar, actualBar, evilBar, iconP, iconOpp] : Array<FlxSprite>))
					FlxTween.tween(obj, {alpha: 0}, 2, {ease: FlxEase.quadIn});
				// queueEase(curStep, curStep + 6, "alpha", 1): sin jugador, a los dos (las flechas del rival se van)
				var time:Float = Conductor.stepCrochet * 6 / 1000 / play.playbackRate;
				for (p in 0...2) tweenAlpha(p, alphaMod[p], 1, time, FlxEase.linear);
				zoomLock = true;
				camZoom = 0.5;
			case 'die':
				blackScreen.alpha = 1;
				tweenAlpha(0, 0, 1, 4, FlxEase.quadIn);
			case 'txt':
				lyrics.text = text;
				lyrics.screenCenter(X);
			case 'break mirror':
				mirror.loadGraphic(Paths.image('$IMG/broken_mirror'));
				FlxTween.num(255, 0, 1.75, {ease: FlxEase.quadOut}, function(v) mirror.setColorTransform(1, 1, 1, 1, Std.int(v), Std.int(v), Std.int(v), 0));
				camGame.shake(0.01, 0.25);
				FlxG.sound.play(Paths.sound('$IMG/mirror_break'));
				spawnKey();
		}
	}

	override function opponentNoteHit(note:Note)
	{
		if (lastPart != null && lastPart.inside)
		{
			if (!note.isSustainNote && (play.health - LAST_DRAIN >= LAST_FLOOR || play.blockOn('blue'))) play.drainHealth(LAST_DRAIN);
		}
		else if (play.health >= 0.1) play.drainHealth(note.hitHealth * 0.5);
	}

	override function beatHit()
	{
		// su beatHit: sin el tope de 1,35 (ese es solo del evento "Add Camera Zoom")
		if (bopEvery > 0 && curBeat % bopEvery == 0 && play.camZooming && ClientPrefs.data.camZooms)
		{
			FlxG.camera.zoom += 0.015;
			camHUD.zoom += 0.03;
		}
	}

	override function updatePost(elapsed:Float)
	{
		openVid.update(elapsed);
		myWay.update(elapsed);
		var time:Float = Conductor.songPosition;
		if (!openDone && play.startedCountdown && (openVid.ended || (time >= OPEN_LENGTH && !openVid.ready) || time >= OPEN_LENGTH + 1000))
			openEnd();
		if (!stayDone && stayAt >= 0 && (myWay.ended || (time >= stayAt + STAY_LENGTH && !myWay.ready) || time >= stayAt + STAY_LENGTH + 1000))
			stayEnd();

		// las notas nuevas del rival: fuera del HUD (las dibuja BillyStrumDrawer)
		for (note in play.notes.members)
			if (note != null && !note.mustPress && note.cameras != hiddenCams) note.cameras = hiddenCams;

		// BF: opponentSwap y alpha (las notas copian el alfa de su flecha)
		var down:Bool = ClientPrefs.data.downScroll;
		for (strum in play.playerStrums.members)
		{
			var d:Int = strum.noteData;
			strum.x = 734 + 112 * d + ((102 + 112 * d) - (734 + 112 * d)) * (Cards.on('purple') ? 0 : swap[0]);
			strum.y = down ? FlxG.height - 150 : 50;
			strum.alpha = 1 - alphaMod[0];
		}

		updateHealthBar();
		updateCamera();
		if (lastPart != null) lastPart.update(elapsed);
		updateKey();
	}

	/** Su moveCameraSection, cada fotograma: el punto del personaje mas el "cameraOffset" de su animacion, y su zoom. */
	function updateCamera()
	{
		if (!zoomLock && !play.isCameraOnForcedPos)
		{
			var section = PlayState.SONG.notes[play.curSection];
			if (section != null) camZoom = section.mustHitSection ? 0.5 : 0.625;
		}
		play.defaultCamZoom = camZoom + zoomAdd;

		if (play.isCameraOnForcedPos || camFollow == null) return;
		var section = PlayState.SONG.notes[play.curSection];
		if (section == null) return;
		var char:objects.Character;
		if (!section.mustHitSection)
		{
			char = dad;
			camFollow.setPosition(dad.getMidpoint().x + 150 + dad.cameraPosition[0] + play.opponentCameraOffset[0],
				dad.getMidpoint().y - 100 + dad.cameraPosition[1] + play.opponentCameraOffset[1]);
		}
		else
		{
			char = boyfriend;
			camFollow.setPosition(boyfriend.getMidpoint().x - 100 - boyfriend.cameraPosition[0] + play.boyfriendCameraOffset[0],
				boyfriend.getMidpoint().y - 100 + boyfriend.cameraPosition[1] + play.boyfriendCameraOffset[1]);
		}
		var offset:Array<Float> = animCameraOffset(char);
		if (offset != null)
		{
			camFollow.x += offset[0];
			camFollow.y += offset[1];
		}
	}

	function animCameraOffset(char:objects.Character):Array<Float>
	{
		var name:String = char.getAnimationName();
		if (name == null || char.animationsArray == null) return null;
		for (anim in char.animationsArray)
		{
			if (anim.anim != name) continue;
			var off:Dynamic = Reflect.field(anim, 'cameraOffset');
			if (off == null) return null;
			return [Std.parseFloat(Std.string(off[0])), Std.parseFloat(Std.string(off[1]))];
		}
		return null;
	}

	// ------------------------------------------------------------------ modchart del rival

	/**
	 * Posicion (esquina) de una flecha o nota del rival en el carril d, `diff` px por delante (0 = la flecha), como su
	 * ModManager.getPos: reverse, flip, boost, transform y la perspectiva. Deja en out [x, y, 1/z].
	 */
	function modchartPos(d:Int, diff:Float, ?note:Note, out:Array<Float>)
	{
		var rev:Float = ClientPrefs.data.downScroll ? 1 : 0;
		var mult:Float = 1 - 2 * rev;
		var x:Float = 102 + 112 * d;
		var y:Float = (50 + (FlxG.height - 200) * rev) + diff * mult;
		if (note != null && note.isSustainNote && rev > 0)
		{
			// ReverseModifier: el ajuste de las notas largas con abajo
			var bpm:Float = PlayState.SONG.bpm;
			var fakeCrochet:Float = 60 / bpm * 1000;
			var speed:Float = play.songSpeed * note.multSpeed;
			var daY:Float = y;
			var anim = note.animation.curAnim;
			if (anim != null && StringTools.endsWith(anim.name, 'end'))
			{
				daY += 10.5 * (fakeCrochet * 0.0025) * 1.5 * speed + (46 * (speed - 1));
				daY -= 46 * (1 - (fakeCrochet / 600)) * speed;
				daY -= 19;
			}
			daY += (Note.swagWidth * 0.5) - (60.5 * (speed - 1));
			daY += 27.5 * ((bpm * 0.01) - 1) * (speed - 1);
			y = FlxMath.lerp(y, daY, rev);
		}
		x += Note.swagWidth * 2 * (1.5 - d) * -0.25; // flip
		var off:Float = diff * 1.5 / ((diff + 500 / 1.2) / 500); // boost
		y += FlxMath.bound(off - diff, -400, 400) * mult;
		x += 730; // transform
		y += 400;
		var z:Float = 1 - 0.25; // perspectiva (transformZ 0,25): z' = 1 - z
		out[0] = (x - FlxG.width / 2) / z + FlxG.width / 2;
		out[1] = (y - FlxG.height / 2) / z + FlxG.height / 2;
		out[2] = 1 / z;
	}

	/** Su AlphaModifier (sudden 0,9, suddenOffset 1) para una nota: el alfa sin el brillo. */
	function suddenAlpha(note:Note):Float
	{
		var yPos:Float = 0.45 * (note.strumTime - Conductor.songPosition) + 50;
		var visible:Float = 1;
		if (yPos >= 0)
		{
			var start:Float = FlxG.height * 0.5 + FlxG.height * 0.5; // suddenStart con suddenOffset 1
			var end:Float = start + 120;
			var adjust:Float = FlxMath.bound(((yPos - start) / (end - start)) * -1, -1, 0);
			visible = FlxMath.bound(1 + 0.9 * adjust, 0, 1);
		}
		return FlxMath.bound(1 + (visible - 0.5) * (0 - 1) / (0 - 0.5), 0, 1); // getAlpha
	}

	/** Lo pinta BillyStrumDrawer: cada flecha y nota del rival en su sitio del modchart, en la camara del juego. */
	public function drawOpponent()
	{
		if (alphaMod[1] >= 1) return;
		var pos:Array<Float> = [0, 0, 1];
		for (strum in play.opponentStrums.members)
		{
			if (strum == null || !strum.exists || !strum.visible) continue;
			modchartPos(strum.noteData, 0, null, pos);
			var sx:Float = strum.x, sy:Float = strum.y, scx:Float = strum.scale.x, scy:Float = strum.scale.y;
			var ox:Float = strum.offset.x, oy:Float = strum.offset.y, a:Float = strum.alpha;
			strum.x = pos[0];
			strum.y = pos[1];
			strum.scale.set(scx * pos[2], scy * pos[2]);
			strum.centerOrigin();
			strum.centerOffsets();
			strum.alpha = a * (1 - alphaMod[1]);
			strum.cameras = gameCams;
			strum.draw();
			strum.cameras = hiddenCams;
			strum.setPosition(sx, sy);
			strum.scale.set(scx, scy);
			strum.offset.set(ox, oy);
			strum.centerOrigin();
			strum.alpha = a;
		}

		var down:Bool = ClientPrefs.data.downScroll;
		for (note in play.notes.members)
		{
			if (note == null || note.mustPress || !note.exists || !note.alive || !note.visible) continue;
			var strum:StrumNote = play.opponentStrums.members[note.noteData];
			if (strum == null) continue;
			var diff:Float = 0.45 * (note.strumTime - Conductor.songPosition) * play.songSpeed;
			modchartPos(note.noteData, diff, note, pos);
			var nx:Float = note.x, ny:Float = note.y, scx:Float = note.scale.x, scy:Float = note.scale.y;
			var w:Float = note.width, h:Float = note.height, ox:Float = note.offset.x, oy:Float = note.offset.y;
			var a:Float = note.alpha;
			var oldClip:FlxRect = note.clipRect;

			note.scale.set(scx * pos[2], scy * pos[2]);
			note.updateHitbox();
			note.centerOrigin();
			note.centerOffsets();
			note.x = pos[0] + note.offsetX;
			note.y = pos[1] + note.offsetY;
			note.alpha = (note.isSustainNote ? note.multAlpha : 1) * suddenAlpha(note) * (1 - alphaMod[1]);
			if (note.isSustainNote && strum.sustainReduce && !note.ignoreNote)
			{
				// ReverseModifier.updateNote: el recorte con la flecha del modchart y la escala de antes de la perspectiva
				var strumPos:Array<Float> = [0, 0, 1];
				modchartPos(note.noteData, 0, null, strumPos);
				var center:Float = strumPos[1] + Note.swagWidth * 0.5;
				var y:Float = note.y;
				var useClip:Bool = false;
				clip.set(0, 0, note.frameWidth, note.frameHeight);
				if (down)
				{
					if (y - note.offset.y * scy + note.height >= center)
					{
						clip.height = (center - y) / scy;
						clip.y = note.frameHeight - clip.height;
						useClip = true;
					}
				}
				else if (y + note.offset.y * scy <= center)
				{
					clip.y = (center - y) / scy;
					clip.height -= clip.y;
					useClip = true;
				}
				note.clipRect = useClip ? clip : null;
			}
			note.cameras = gameCams;
			note.scrollFactor.set(1, 1);
			note.draw();
			note.cameras = hiddenCams;

			note.clipRect = oldClip;
			note.scale.set(scx, scy);
			note.width = w;
			note.height = h;
			note.offset.set(ox, oy);
			note.centerOrigin();
			note.setPosition(nx, ny);
			note.alpha = a;
		}
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		openVid.onSubState(true, SubState);
		myWay.onSubState(true, SubState);
	}

	override function closeSubState()
	{
		openVid.onSubState(false);
		myWay.onSubState(false);
	}

	override function destroy()
	{
		if (cursor != null) cursor.destroy();
		FlxG.mouse.visible = false;
		if (openVid != null) openVid.destroy();
		if (myWay != null) myWay.destroy();
		if (clip != null) clip.put();
		super.destroy();
	}
}

/** Pinta las flechas y notas del rival en su capa del escenario (entre el espejo y el suelo). */
class BillyStrumDrawer extends FlxBasic
{
	var stage:SillyBillyStage;

	public function new(stage:SillyBillyStage)
	{
		super();
		this.stage = stage;
	}

	override function draw()
	{
		if (PlayState.instance != null && PlayState.instance.opponentStrums != null) stage.drawOpponent();
	}

	override function destroy()
	{
		stage = null;
		super.destroy();
	}
}
