package states.stages;

import objects.Note;
import states.stages.MarioStage.MarioGameOver;
import substates.GameOverSubstate;

/**
 * Dictator (Mario's Madness V2), escenario "secretbg". Port de su PlayState.hx:
 *  - Sin cuenta atrás ni HUD al principio: fundido desde negro, la cámara baja del cielo y Mario (de espaldas,
 *    secretmario-dialogue) habla con subtítulos ("Add Subtitle"). El HUD sale en el paso 124 y en el 128 Mario
 *    pasa a ser secretmario ("Change Character") y empieza la canción.
 *  - Balas Bill: pares de notas "Bullet Bill" + "Bullet2" en carriles vecinos, dibujadas una encima de otra
 *    (se ven como una sola bala). Hay que pulsar las dos: si se escapa alguna, BF muere (en el mod perdia media
 *    barra; revision del usuario, 16/12/2026), salvo la primera con la carta cafe; en modo practica, media barra y
 *    un parpadeo en su icono, como el mod. Con las dos, la bala estalla. BF no canta al pulsarlas.
 *  - Disparadores 5 y 6 (GFSINGBF / GFSINGDAD del mod): la cámara y su zoom van al punto de la GF; el 10 acerca
 *    ese zoom poco a poco.
 *  - Final: Mario pulsa el botón, la cámara sube, todo explota y fundido a negro (disparadores 7 a 9).
 *  - Game over (GameOverSubstate.hx del mod): BF cae, Mario le habla y BF cae otra vez antes de la música.
 */
@:access(states.PlayState)
class SecretStage extends MarioStage
{
	static inline var IMAGES:String = 'dictator/';

	var blackBar:FlxSprite;
	var explosion:BGSprite;
	var warning:BGSprite;
	var frontTrees:BGSprite;
	var bulletSplash:FlxSprite;

	// GF_CAM_X / GF_CAM_Y / GF_ZOOM / GF_CAM_EXTEND del mod y sus GFSINGBF / GFSINGDAD
	var gfCam:FlxPoint;
	var gfZoom:Float;
	var gfExtend:Float;
	var gfSingBf:Bool;
	var gfSingDad:Bool;

	/** Balas pulsadas del par que pasa ahora (bulletCounter del mod) y carril de la "Bullet Bill". */
	var bulletHits:Int;
	var bulletLane:Int;
	/** Tiempo del último par que se escapó: un par (o una sola bala de él) solo quita vida una vez. */
	var lastBulletMiss:Float;

	override function create()
	{
		// fondos de 3840x2160, Mario del diálogo en un atlas de 8192x8192 y el del game over en otro: solo en la gráfica
		Paths.forceGPUCaching = true;
		super.create();
		// stages/secretbg.json del mod: boyfriend [1070, 220, 950, 550, 0.9, 45], girlfriend [567, 247, 670, 450, 0.7, 60],
		// opponent [-50, 200, 220, 350, 0.9, 45]
		setCameraPoints([950, 550, 0.9, 45], [220, 350, 0.9, 45]);
		gfCam = FlxPoint.get(670, 450);
		gfZoom = 0.7;
		gfExtend = 60;
		gfSingBf = gfSingDad = false;
		bulletHits = 0;
		bulletLane = 0;
		lastBulletMiss = -1;
		songAuthor = 'Kenny L';
		play.skipCountdown = true; // la canción empieza sin cuenta atrás
		GameOverSubstate.custom = new SecretGameOver();

		addBack('SkyBox', 0.4);
		addBack('BackTrees', 0.8);
		addBack('WallAndFloor', 1);

		explosion = new BGSprite(IMAGES + 'SECRETEXPLOSION', 250, -290, 1, 1, ['1'], false);
		explosion.animation.addByPrefix('BOOM', '1', 35, false);
		explosion.alpha = 0;
		explosion.setGraphicSize(Std.int(explosion.width * 1.5));
		explosion.updateHitbox();

		frontTrees = new BGSprite(IMAGES + 'BushesForeground', -1300, -700, 1.4, 1.4);

		warning = new BGSprite(IMAGES + 'BulletBill_Warning', 0, 0, 1, 1, ['warning'], true);
		warning.animation.addByPrefix('loop', 'warning', 24, true);
		warning.animation.addByPrefix('bye', 'blow away', 24, false);
		warning.animation.play('loop');
		warning.cameras = [camHUD];
		warning.screenCenter();
		warning.x += 200;
		warning.visible = false;

		for (sound in ['SHbulletmiss', 'SHbullethit']) Paths.sound('dictator/' + sound);
	}

	/** Fondo del mod: setGraphicSize al 85 % sin updateHitbox (se encoge sobre su centro). */
	function addBack(image:String, scroll:Float)
	{
		var spr:BGSprite = new BGSprite(IMAGES + image, -1300, -600, scroll, scroll);
		spr.setGraphicSize(Std.int(spr.width * 0.85));
		add(spr);
	}

	override function createPost()
	{
		// delante de los personajes
		add(frontTrees);
		add(explosion);

		blackBar = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		blackBar.setGraphicSize(Std.int(blackBar.width * 10));
		blackBar.cameras = [camEst];
		add(blackBar);

		add(warning);

		camHUD.alpha = 0; // "Ocultar HUD" lo saca en el paso 124

		// Balas Bill (Note.hx del mod): atlas propio, sin cantar ni chispazo normal, y "Bullet2" desplazada un
		// carril a la izquierda para quedar justo encima de su "Bullet Bill"
		for (note in unspawnNotes)
		{
			if (!isBullet(note)) continue;
			note.texture = IMAGES + 'BulletBillMario_NOTE_assets';
			note.noAnimation = true;
			note.noteSplashData.disabled = true;
			note.offsetX -= note.noteType == 'Bullet Bill' ? 50 : 163;
			note.offsetY += 10;
			if (ClientPrefs.data.downScroll)
			{
				note.flipY = true;
				note.offsetY -= note.height - 50;
			}
		}

		// la explosión de la bala ("notesplash" del mismo atlas), debajo de las notas como los chispazos
		bulletSplash = new FlxSprite();
		bulletSplash.frames = Paths.getSparrowAtlas(IMAGES + 'BulletBillMario_NOTE_assets');
		bulletSplash.animation.addByPrefix('splash', 'notesplash', 24, false);
		bulletSplash.animation.finishCallback = function(_) { bulletSplash.visible = false; };
		bulletSplash.antialiasing = ClientPrefs.data.antialiasing;
		bulletSplash.flipY = ClientPrefs.data.downScroll;
		bulletSplash.offset.set(10, 10);
		bulletSplash.cameras = [camHUD];
		bulletSplash.visible = false;
		var notesAt:Int = play.noteGroup.members.indexOf(play.notes);
		if (notesAt >= 0) play.noteGroup.insert(notesAt, bulletSplash);
		else play.noteGroup.add(bulletSplash);

		super.createPost();
	}

	override function startSong()
	{
		eventTweens.push(FlxTween.tween(blackBar, {alpha: 0}, 0.5, {startDelay: 1, ease: FlxEase.quadInOut}));
	}

	static inline function isBullet(note:Note):Bool
		return note.noteType == 'Bullet Bill' || note.noteType == 'Bullet2';

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (!isBullet(note)) return;

		bulletHits++;
		if (note.noteType == 'Bullet Bill') bulletLane = note.noteData;
		if (bulletHits >= 2)
		{
			bulletHits = 0;
			spawnBulletSplash(bulletLane);
			FlxG.sound.play(Paths.sound('dictator/SHbullethit'), 0.6);
		}
		eventTimers.push(new FlxTimer().start(0.15, function(_) { bulletHits = 0; }));
	}

	/** NoteSplash.hx del mod para la textura de la bala: 370 px a la izquierda y 340 por encima de la flecha. */
	function spawnBulletSplash(lane:Int)
	{
		if (ClientPrefs.data.splashAlpha <= 0) return;
		var strum = play.playerStrums.members[lane];
		if (strum == null) return;
		bulletSplash.setPosition(strum.x - 370, strum.y - (ClientPrefs.data.downScroll ? 620 : 340));
		bulletSplash.visible = true;
		bulletSplash.animation.play('splash', true);
		bulletSplash.animation.curAnim.frameRate = 24 + FlxG.random.int(-2, 2);
	}

	override function noteMiss(note:Note)
	{
		if (!isBullet(note) || note.strumTime == lastBulletMiss) return;
		lastBulletMiss = note.strumTime;
		if (!play.missSpared) bulletHit(); // Eraser: la bala no hace nada
	}

	/**
	 * La bala alcanza a BF. En el mod (bulletTimer) quitaba 1 de vida en 0,2 s; revision del usuario (16/12/2026): mata de
	 * un golpe. La carta cafe salva la primera de la cancion (y la bala no hace nada).
	 */
	function bulletHit()
	{
		FlxG.sound.play(Paths.sound('dictator/SHbulletmiss'), 0.5);
		if (play.cardSavesLife()) return;
		// carta roja (24/12/2026): la bala que se escapa no mata, es un fallo normal; un bloque rojo la gasta (una de sus cinco)
		if (backend.Cards.on('red'))
		{
			if (play.cardHud != null) play.cardHud.use('red');
			return;
		}
		if (play.redBlocks > 0)
		{
			play.redBlocks--;
			return;
		}
		if (!play.practiceMode)
		{
			play.health = 0;
			return;
		}

		// modo practica (no se muere): el golpe del mod, para que se note
		eventTweens.push(FlxTween.tween(play, {health: play.health - 1}, 0.2, {ease: FlxEase.quadOut}));

		var icon = play.iconP1;
		var square:FlxSprite = new FlxSprite().makeGraphic(Std.int(icon.width / 2), Std.int(icon.height / 2), FlxColor.WHITE);
		square.cameras = [camHUD];
		square.setPosition(icon.x + 60, icon.y + 30);
		square.visible = ClientPrefs.data.flashing;
		add(square);
		eventTimers.push(new FlxTimer().start(0.05, function(_)
		{
			remove(square, true);
			square.destroy();
			icon.color = FlxColor.BLACK;
			eventTimers.push(new FlxTimer().start(0.05, function(_) { icon.color = FlxColor.WHITE; }));
		}));
	}

	/** El update de cámara de MarioStage con la GF (GFSINGBF / GFSINGDAD del mod). */
	override function updateCamera(elapsed:Float)
	{
		if (!play.inCutscene)
		{
			var section = currentSection();
			if (play.generatedMusic && section != null && !play.endingSong)
			{
				var onGf:Bool = section.mustHitSection ? gfSingBf : gfSingDad;
				if (zoomChars) play.defaultCamZoom = onGf ? gfZoom : (section.mustHitSection ? bfZoom : dadZoom);
				if (followChars) camTarget.copyFrom(onGf ? gfCam : (section.mustHitSection ? bfCam : dadCam));
			}
			if (followChars)
			{
				var lerpVal:Float = FlxMath.bound(elapsed * 2.4 * play.cameraSpeed, 0, 1);
				camPos.set(FlxMath.lerp(camPos.x, camTarget.x + camDisplaceX, lerpVal), FlxMath.lerp(camPos.y, camTarget.y + camDisplaceY, lerpVal));
			}
		}
		play.camFollow.setPosition(camPos.x, camPos.y);
		if (FlxG.camera.target != null) FlxG.camera.snapToTarget();
	}

	/** strumCameraRoll() del mod: con la GF en cámara, el empujón es el suyo (60). */
	override function cameraRoll(noteData:Int, singer:Bool)
	{
		var section = currentSection();
		if (section == null || section.mustHitSection != singer) return;

		var onGf:Bool = singer ? gfSingBf : gfSingDad;
		var extend:Float = onGf ? gfExtend : (singer ? bfExtend : dadExtend);
		camDisplaceX = camDisplaceY = 0;
		switch (noteData % 4)
		{
			case 0: camDisplaceX = -extend;
			case 1: camDisplaceY = extend;
			case 2: camDisplaceY = -extend;
			case 3: camDisplaceX = extend;
		}
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		switch (eventName)
		{
			case 'Set Cam Zoom':
				// en el mod, sin personaje (o con 'gf') también cambiaba GF_ZOOM
				switch (value2)
				{
					case 'bf' | 'boyfriend' | 'dad' | 'opponent':
					default:
						var zoom:Float = Std.parseFloat(value1);
						if (!Math.isNaN(zoom)) gfZoom = zoom;
				}

		}
	}

	/** "Triggers Dictator" del mod. */
	override function triggers(value:Int, value2:Int)
	{
		var beat:Float = Conductor.crochet / 1000;
		switch (value)
		{
			case 0: // paso 0: la cámara mira al cielo
				snapCamPos(220, -390);
				followChars = false;
			case 1: // paso 16: baja hasta Mario y se acerca
				dadCam.set(220, 430);
				eventTweens.push(FlxTween.tween(camPos, {y: 380}, 4, {ease: FlxEase.quadInOut}));
				eventTweens.push(FlxTween.tween(camGame, {zoom: 1.2}, 22.5 * beat, {ease: FlxEase.quadInOut}));
			case 2: // paso 108
				eventTweens.push(FlxTween.tween(camGame, {zoom: 1.3}, 1, {startDelay: 0.5 * beat, ease: FlxEase.backOut}));
			case 3: // paso 120
				eventTweens.push(FlxTween.tween(camGame, {zoom: 0.8}, 2 * beat, {ease: FlxEase.quadIn}));
			case 4: // paso 128
				followChars = true;
			case 5: // pasos 512 y 896: la cámara a la GF
				gfSingBf = gfSingDad = true;
				play.defaultCamZoom = 0.7;
			case 6: // pasos 576 y 976
				gfSingBf = gfSingDad = false;
			case 7: // paso 1232: Mario ha pulsado el botón
				followChars = false;
				extraTween.push(FlxTween.tween(camPos, {x: 1020, y: 550}, 2 * beat, {ease: FlxEase.quadIn}));
				eventTweens.push(FlxTween.tween(camGame, {zoom: 1}, 0.3, {ease: FlxEase.quadOut}));
				play.defaultCamZoom = 1;
			case 8: // paso 1240: la explosión
				for (tween in extraTween) tween.cancel();
				extraTween.push(FlxTween.tween(camPos, {y: 50}, beat, {ease: FlxEase.quadOut}));
				followChars = false;
				explosion.alpha = 1;
				explosion.animation.play('BOOM');
			case 9: // paso 1244
				blackBar.alpha = 1;
			case 10:
				gfZoom += 0.03;
			case 11: // paso 176: el aviso se va
				warning.animation.play('bye', true);
				warning.x -= 470;
			case 12: // paso 148: el aviso de las balas cae desde arriba
				warning.visible = true;
				warning.y -= 800;
				eventTweens.push(FlxTween.tween(warning, {y: warning.y + 800}, 1.5, {ease: FlxEase.quadOut}));
		}
	}

	override function destroy()
	{
		Paths.forceGPUCaching = false;
		if (gfCam != null) gfCam.put();
		super.destroy();
	}
}

/**
 * Game over de Dictator: tras la primera caída, Mario habla (SHtalk, 4.1 s), BF cae otra vez (SHdeath) y a los
 * 3 s empieza la música. Se puede reintentar en cualquier momento, como en el mod.
 */
@:access(substates.GameOverSubstate)
class SecretGameOver extends MarioGameOver
{
	var started:Bool = false;
	var timers:Array<FlxTimer> = [];

	public function new()
	{
		super(1); // el mod ponía 50 BPM: deathLoop cada floor(1 + 50/60) = 1 s
		autoLoop = false;
		followLerp = 1 / 60; // en este escenario, más deprisa que en los demás
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// en este escenario el mod acercaba la cámara a 1.1
		if (following) FlxG.camera.zoom = FlxMath.lerp(FlxG.camera.zoom, 1.1, FlxMath.bound(elapsed, 0, 1));

		var bf = sub.boyfriend;
		if (!started && bf.getAnimationName() == 'firstDeath' && bf.isAnimationFinished())
		{
			started = true;
			timers.push(new FlxTimer().start(1, function(_)
			{
				FlxG.sound.play(Paths.sound('dictator/SHtalk'));
				timers.push(new FlxTimer().start(4.1, function(_)
				{
					bf.playAnim('secondDeath', true);
					FlxG.sound.play(Paths.sound('dictator/SHdeath'));
					timers.push(new FlxTimer().start(3, function(_) startLoop()));
				}));
			}));
		}
	}

	override function confirm() stopTimers();
	override function leave() stopTimers();

	function stopTimers()
	{
		for (timer in timers) timer.cancel();
		timers = [];
	}
}
