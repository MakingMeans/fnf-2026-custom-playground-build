package states.stages;

import objects.Character;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Thermal Shock (Friday Night Dustin'), escenario "core" (data/stages/core.xml + core.hx del mod; 17/11/2026).
 * Papeles cambiados: la jugadora es la strumline 1 del chart (Papyrus, flechas a la IZQUIERDA, strumLinePos 0.25) y
 * el rival la 0 (Chara, a la derecha); la barra de vida va volteada (el jugador a la izquierda). La strumline 3 esta
 * oculta y canta sola (ExtraSingers): una copia de Papyrus (pasos 1419-1533) y, tras el video, Phantom Sans (final).
 * La GF de Codename es invisible y solo sirve de punto de camara ("Camera Movement" 2, zoom 0.3: plano general).
 *
 * Pasos (140 BPM hasta 185,04 s, luego 160):
 *  - Hasta el 160: shader "impact frames" (blanco y negro) encendido; se apaga y enciende a golpes (688-896).
 *  - 175: rotulo Undertale.
 *  - 950-1224 (101,8-131,1 s): fase homicida: fondo "bg" con chispas, sin el Core, ruido de cinta y calor, rival
 *    invisible hasta el 1196 (0.7), cada uno en otro sitio y con otro punto de camara.
 *  - 1224-1247: aviso "rotate" en el HUD (normal y, 1245, el de miedo).
 *  - 1248-1718: el jugador (ya Phantom Sans) da vueltas medio transparente alrededor de la copia de Papyrus.
 *  - 174,9 s: video (el juego se oculta mientras dura). 1718: plataforma con fondo "tense" 1600 px mas abajo, que
 *    sube en 7 s (1792) con la camara temblando para siempre; Phantom Sans flota a 0.2 (1856), y al final (2400-2408)
 *    todo baja 300 px y sube 1200 de golpe. 2416: imagen de impacto. Tapa negra al final (evento).
 */
class ThermalShockStage extends DustinStage
{
	static final CORE_LAYERS:Array<String> = ['back', 'core', 'lights', 'tube', 'floor'];
	static final IMPACT_OFF:Array<Int> = [160, 704, 736, 768, 832, 864, 896];
	static final IMPACT_ON:Array<Int> = [688, 720, 752, 816, 848, 880];
	static inline final PATH:String = 'thermal-shock/core/';

	var layers:Map<String, FlxSprite>;
	var bgHomicide:FlxSprite;
	var bgSpark:FlxSprite;
	var fondo:FlxSprite;
	var pilares:FlxSprite;
	var platform:FlxSprite;
	var light:FlxSprite;
	var impactSprite:FlxSprite;
	var rotateSign:FlxSprite;

	var warp:ErrorHandledRuntimeShader;
	var heat:ErrorHandledRuntimeShader;
	var impact:ErrorHandledRuntimeShader;
	var tape:ErrorHandledRuntimeShader;

	var lastStep:Int;
	var totalTime:Float;
	var shakeTimer:Float;
	var foreverShake:Bool;
	var floatAngle:Float;
	var floating:Bool;
	var floating2:Bool;
	var floatOrigin:FlxPoint;

	/**
	 * La llave escondida (30/12/2026, el usuario; mision `key` de su nodo): la de la ira, de Friday Night Dustin'. Se suelta del nucleo al acabar la fase
	 * homicida (paso 1248), se queda colgando del cable mas largo y sigue ahi hasta el video (174,9 s). Se coge con un clic, como las otras tres.
	 */
	public static inline final KEY_ID:String = 'world13_key';
	static inline final KEY_SCALE:Float = 1.1;
	/** El fondo del bucle de ese cable, en pixeles de `core.png` (guardada reducida: su sitio sale en `dropKey`): de ahi cuelga, por el hueco del mango. */
	static final KEY_CABLE:Array<Float> = [1806, 850];
	/** Ese mismo punto, en el escenario. */
	var keyHook:Array<Float> = [0, 0];
	/** Segundos que tarda en caer. */
	static inline final KEY_FALL:Float = 0.55;
	var key:FlxSprite;
	var keyTime:Float = -1;
	var keyTaken:Bool = false;
	var keyCursor:states.stages.objects.PadCursor;

	override function create()
	{
		super.create();
		key = null;
		keyTime = -1;
		keyTaken = false;
		playerLine = 1; // Papyrus
		opponentLine = 0; // Chara
		cameraTarget = 0;
		lastStep = -1;
		replaySteps = true;
		totalTime = 0;
		shakeTimer = 0;
		foreverShake = floating = floating2 = false;
		floatAngle = 0;
		floatOrigin = FlxPoint.get();

		layers = new Map();
		for (i => name in CORE_LAYERS)
		{
			var x:Float = switch (name) { case 'back' | 'core': -300; case 'tube': -500; default: 0; }
			var scroll:Float = switch (name) { case 'tube': 0.9; case 'floor': 1; default: 0.8; }
			var spr:FlxSprite = stageSprite(PATH + name, x, 0, 1, scroll, 1);
			layers.set(name, spr);
			add(spr);
		}
		bgHomicide = stageSprite(PATH + 'bg', 0, 0);
		bgHomicide.alpha = 0;
		add(bgHomicide);
		// sin <anim> en el XML: Codename le pone una "idle" con todos sus fotogramas en bucle a 24 fps
		// (XMLUtil.loadSpriteFromXML; antes del 18/12 se quedaba en el primero)
		bgSpark = stageSprite(PATH + 'bg_spark', 0, 0, 1, 1, 1, [['idle', 'light_spark_animation', 24, true]]);
		bgSpark.alpha = 0;
		add(bgSpark);
		fondo = stageSprite(PATH + 'fondo', 1200, 700, 2.3, 0.8, 1, [['idle', 'first_layer', 24, true]]);
		pilares = stageSprite(PATH + 'pilares', 1200, 700, 2.3, 0.9, 1, [['idle', 'second_layer', 24, true]]);
		for (spr in [fondo, pilares])
		{
			spr.visible = false;
			add(spr);
		}
	}

	override function buildStageShaders()
	{
		// core.hx: warp (siempre), calor en juego y HUD, "impact frames" y ruido de cinta
		warp = makeShader('dustin-warp', ['distortion' => 0.5]);
		heat = makeShader('dustin-heatwave', ['time' => 0.0, 'speed' => 0.7, 'strength' => 0.0]);
		if (heat != null) heat.setBool('even', true);
		impact = makeShader('dustin-impact_frames', ['threshold' => 0.3]);
		tape = makeShader('dustin-tapenoise', ['time' => 0.0, 'strength' => 0.0]);
		if (tape != null) tape.setFloatArray('res', [FlxG.width, FlxG.height]);
		stageGameShaders = [warp, heat, impact, tape];
		stageHudShaders = [heat];
	}

	override function createPost()
	{
		super.createPost();
		autoTitleCard = false; // sale en el paso 175
		hud.setReverse(true);

		// delante de la GF (invisible) y detras del rival: la plataforma; delante de todos: luz e impacto
		platform = stageSprite(PATH + 'platform', 1400, 700, 2.3);
		platform.visible = false;
		insert(members.indexOf(dadGroup), platform);
		light = stageSprite(PATH + 'light', 1400, 700, 2.3, 1.1, 1);
		light.visible = false;
		add(light);
		impactSprite = stageSprite(PATH + 'impact', 1400, 700, 2.3);
		impactSprite.visible = false;
		add(impactSprite);

		// aviso "rotate" en el HUD
		rotateSign = new FlxSprite();
		rotateSign.frames = Paths.getSparrowAtlas(PATH + 'rotate');
		rotateSign.animation.addByPrefix('idle', 'idle', 24, true);
		rotateSign.animation.addByPrefix('scary', 'scary', 24, true);
		rotateSign.animation.play('idle');
		var s:Float = scaleFor(PATH + 'rotate', 0.7);
		rotateSign.scale.set(s, s);
		rotateSign.updateHitbox();
		rotateSign.screenCenter();
		rotateSign.y += ClientPrefs.data.downScroll ? -70 : 70;
		rotateSign.antialiasing = ClientPrefs.data.antialiasing;
		rotateSign.cameras = [camHUD];
		rotateSign.visible = false;
		add(rotateSign);

		var copy:Character = lineChars.get(3);
		if (copy != null) copy.visible = false;

		// postCreate de core.hx: todo tapado de negro hasta el primer evento
		screenCoverer([false, FlxColor.BLACK, 1, 4, 'linear', 'In', 'camHUD', 'front']);
	}

	// ------------------------------------------------------------------ pasos
	/** Psych solo avisa del ultimo paso si en un fotograma pasan varios: se recorren de uno en uno. */
	override function stepHit()
	{
		while (lastStep < curStep)
		{
			lastStep++;
			runStep(lastStep);
		}
	}

	function slotX(char:Character):Float
		return char.x - char.positionArray[0];

	function slotY(char:Character):Float
		return char.y - char.positionArray[1];

	/** Posicion "de Codename" (la del hueco, sin el x/y del personaje). */
	function setSlot(char:Character, x:Float, y:Float)
	{
		if (char == null) return;
		char.setPosition(x + char.positionArray[0], y + char.positionArray[1]);
	}

	function setImpact(threshold:Float)
	{
		if (impact != null) impact.setFloat('threshold', threshold);
	}

	function runStep(step:Int)
	{
		if (IMPACT_OFF.contains(step))
		{
			setImpact(-1);
			camGame.shake(0.01, 0.2);
		}
		if (IMPACT_ON.contains(step)) setImpact(0.4);
		var copy:Character = lineChars.get(3);
		switch (step)
		{
			case 175:
				hud.showTitleCard();
			case 950:
				homicidePhase(true);
			case 1196:
				dad.alpha = 0.7;
			case 1224:
				homicidePhase(false);
				rotateSign.visible = true;
				rotateSign.animation.play('idle', true);
				if (copy != null) copy.visible = true;
			case 1244 | 1247:
				rotateSign.visible = false;
			case 1245:
				rotateSign.visible = true;
				rotateSign.animation.play('scary', true);
			case 1248:
				camGame.shake(0.01, 0.2);
				boyfriend.alpha = 0;
				floatOrigin.set(slotX(boyfriend), slotY(boyfriend));
				floatAngle = 0;
				floating = true;
				FlxTween.tween(boyfriend, {alpha: 0.7}, 1, {ease: FlxEase.quadOut});
				dropKey();
			case 1718:
				loseKey();
				floating = false;
				setSlot(boyfriend, floatOrigin.x, floatOrigin.y);
				boyfriend.alpha = 1;
				if (copy != null) copy.alpha = 0;
				for (spr in [fondo, pilares, platform, light]) spr.visible = true;
				platform.y += 1600;
				dad.y += 1600;
				boyfriend.y += 1600;
			case 1792:
				var list:Array<FlxSprite> = [dad, boyfriend, platform];
				for (obj in list)
					FlxTween.tween(obj, {y: obj.y - 1600}, 7, {ease: FlxEase.cubeInOut});
				shakeTimer = 6;
				foreverShake = false;
			case 1856:
				if (copy != null)
				{
					floatOrigin.set(slotX(copy), slotY(copy));
					floatAngle = 0;
					floating2 = true;
					FlxTween.tween(copy, {alpha: 0.2}, 1, {ease: FlxEase.quadOut});
				}
			case 2400:
				floating2 = false;
				var list:Array<FlxSprite> = [dad, boyfriend, platform];
				for (obj in list)
					FlxTween.tween(obj, {y: obj.y + 300}, 0.7, {ease: FlxEase.cubeInOut});
				if (copy != null)
				{
					FlxTween.tween(copy, {alpha: 0.5}, 0.5, {ease: FlxEase.quadOut});
					FlxTween.tween(copy, {y: copy.y + 300}, 0.7, {ease: FlxEase.cubeInOut});
				}
			case 2408:
				var list:Array<FlxSprite> = [dad, boyfriend, platform];
				if (copy != null) list.push(copy);
				for (obj in list)
				{
					FlxTween.cancelTweensOf(obj, ['y']);
					FlxTween.tween(obj, {y: obj.y - 1200}, 1, {ease: FlxEase.quartIn});
				}
			case 2416:
				impactSprite.visible = true;
				camGame.shake(0.04, 0.3);
		}
	}

	/**
	 * Pasos 950 (entra) y 1224 (sale) de core.hx: fondo homicida, ruido y calor, el Core oculto, el rival invisible y
	 * volteado, cada uno en otro sitio y con su punto de camara (cameraOffset del mod).
	 */
	function homicidePhase(on:Bool)
	{
		if (tape != null) tape.setFloat('strength', on ? 1 : 0);
		if (heat != null) heat.setFloat('strength', on ? 0.2 : 0);
		for (spr in layers) spr.visible = !on;
		bgHomicide.alpha = bgSpark.alpha = on ? 1 : 0;
		hud.iconP2.visible = !on;
		if (on)
		{
			dad.alpha = 0;
			// el mod pone flipX = false: aqui se voltea el dibujo (sus desplazamientos siguen los de antes)
			dad.flipX = false;
			setSlot(dad, 1130, 830);
			setCameraOffset(dad, 100, -50);
			setSlot(boyfriend, 350, 700);
			setCameraOffset(boyfriend, 450, -100);
		}
		else
		{
			dad.alpha = 1;
			setSlot(dad, 3000, 1070);
			setCameraOffset(dad, 0, 0);
			setSlot(boyfriend, 1400, 500);
			setCameraOffset(boyfriend, 0, 0);
		}
	}

	// ------------------------------------------------------------------ la llave
	function dropKey()
	{
		if (key != null || keyTaken) return;
		key = new FlxSprite().loadGraphic(Paths.image('gaster_shop/keys/wrath'));
		key.antialiasing = ClientPrefs.data.antialiasing;
		key.scale.set(KEY_SCALE, KEY_SCALE);
		key.updateHitbox();
		var core:FlxSprite = layers.get('core');
		var grown:Float = scaleFor(PATH + 'core', 1);
		keyHook = [core.x + KEY_CABLE[0] * grown, core.y + KEY_CABLE[1] * grown];
		key.scrollFactor.copyFrom(core.scrollFactor); // el del cable, o se separan al subir o bajar la camara
		insert(members.indexOf(core) + 1, key);
		if (keyCursor == null) keyCursor = new states.stages.objects.PadCursor(play, camOther, 2);
		keyTime = 0;
		FlxG.sound.play(Paths.sound('gaster_shop/key_get'), 0.35);
	}

	/** Cae del nucleo, se engancha en el cable y se queda meciendose; cada poco brilla. */
	function updateKey(elapsed:Float)
	{
		if (key == null || keyTaken) return;
		keyTime += elapsed;
		var seen:Bool = !play.endingSong && !play.isDead;
		keyCursor.enabled = seen;
		keyCursor.update(elapsed);
		var fall:Float = Math.min(1, keyTime / KEY_FALL);
		var swing:Float = fall < 1 ? 0 : 5 * Math.sin(keyTime * 2.1) + 26 * Math.exp(-(keyTime - KEY_FALL) * 1.3) * Math.sin((keyTime - KEY_FALL) * 5.2);
		// el dibujo va en diagonal, con el mango arriba a la derecha: girado 45 grados a la izquierda cuelga recto
		var tilt:Float = swing - 45;
		var down:Float = 78 * KEY_SCALE, rad:Float = swing * Math.PI / 180;
		var hang:Float = keyHook[1] - 900 * (1 - fall * fall);
		key.angle = tilt - 200 * (1 - fall);
		key.setPosition(keyHook[0] - Math.sin(rad) * down - key.width / 2, hang + Math.cos(rad) * down - key.height / 2);
		var beat:Float = keyTime % 1.7;
		var glow:Int = beat < 0.36 ? Std.int(150 * (1 - beat / 0.36)) : 0;
		key.setColorTransform(1, 1, 1, 1, glow, glow, glow, 0);
		#if debug
		keyCursor.testTarget = key;
		keyCursor.testCamera = camGame;
		#end
		var taken:Bool = seen && keyCursor.justPressed && keyCursor.overlaps(key, camGame);
		#if debug if (seen && fall >= 1 && Sys.args().contains('-takekey')) taken = true; #end // pruebas: se coge sola
		if (!taken) return;
		keyTaken = true;
		keyCursor.enabled = false;
		if (!states.OverworldState.songKeys.contains(KEY_ID)) states.OverworldState.songKeys.push(KEY_ID);
		FlxG.sound.play(Paths.sound('gaster_shop/key_get'), 1);
		var taking:FlxSprite = key;
		FlxTween.tween(taking.scale, {x: KEY_SCALE * 1.07, y: KEY_SCALE * 1.07}, 0.5, {ease: FlxEase.quadOut});
		FlxTween.tween(taking, {alpha: 0, y: taking.y - 80, angle: taking.angle + 25}, 0.6, {ease: FlxEase.quadIn, onComplete: function(_) taking.kill()});
	}

	/** Con el video se va el nucleo entero, y con el, la llave. */
	function loseKey()
	{
		if (keyCursor != null) keyCursor.enabled = false;
		if (key != null && !keyTaken) key.kill();
		keyTaken = true;
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		totalTime += elapsed;
		updateKey(elapsed);
		if (heat != null) heat.setFloat('time', totalTime);
		if (tape != null) tape.setFloat('time', totalTime);

		if (shakeTimer > 0)
		{
			shakeTimer -= elapsed;
			camGame.shake(0.02, 0.05);
			if (shakeTimer <= 0) foreverShake = true;
		}
		if (foreverShake) camGame.shake(0.01, 0.05);

		if (floating || floating2)
		{
			floatAngle += elapsed * 2;
			var char:Character = floating ? boyfriend : lineChars.get(3);
			if (char != null) setSlot(char, floatOrigin.x + Math.cos(floatAngle) * 80, floatOrigin.y + Math.sin(floatAngle) * 20);
		}
	}

	override function destroy()
	{
		if (floatOrigin != null) floatOrigin.put();
		if (keyCursor != null) keyCursor.destroy();
		super.destroy();
	}
}
