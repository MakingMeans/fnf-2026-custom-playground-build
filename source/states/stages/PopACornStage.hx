package states.stages;

import objects.Character;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Pop-a-Corn (Bikini Horrors), escenario "circus" (data/stages/circus.xml y circus.hx; songs/pop-a-corn/scripts/
 * events.hx), 18/12/2026.
 *
 * Popbob contra Pomni en el circo digital, con un "chico que se parece mucho a Pomni" de GF de Psych (strumline 2),
 * Cainephanes colgado arriba (4: baja en el paso 664 y se queda flotando; sin notas, solo "Play Animation") y Cathy (3)
 * cantando medio transparente al final. Entre los pasos 800 y 1474 la escena es otra (las capas "luther": la de Banshi),
 * con Pomni y Banshi girando y encogiendo hasta nada para cambiar. Desde el 1888 el circo entero se corrompe (shader
 * glitching, con la fuerza al azar cada 0,1 s). Todo se ve por un televisor (shader crt en el juego y el HUD) y abajo a
 * la derecha va un reloj con la fecha y la hora de verdad del ordenador, como en el mod.
 */
@:access(states.PlayState)
class PopACornStage extends BikiniStage
{
	static inline final DIR:String = 'pop-a-corn/stage/';
	static final MONTHS:Array<String> = ['Jan.', 'Feb.', 'Mar.', 'Apr.', 'May', 'Jun.', 'Jul.', 'Aug.', 'Sep.', 'Oct.', 'Nov.', 'Dec.'];
	/** Fuerzas del shader glitching mientras el circo se corrompe. */
	static final GLITCHES:Array<Float> = [0.1, 0.15, 0.2, 0.01];

	/** Las ocho capas del circo (la ultima, `bloques`, delante de los personajes) y las siete de Luther. */
	var circus:Array<FlxSprite>;
	var luther:Array<FlxSprite>;
	var kevin:FlxSprite;
	var temubob:FlxSprite;
	var bobdoll:FlxSprite;
	var bashiro:FlxSprite;
	var caine:Character;
	var cathy:Character;
	var temubobX:Float;
	var bobdollX:Float;
	var bobdollY:Float;
	var bashiroX:Float;
	var kevinX:Float;
	var kevinY:Float;
	var caineX:Float;
	var caineY:Float;
	var floatTime:Float;

	var crt:ErrorHandledRuntimeShader;
	var glitch:ErrorHandledRuntimeShader;
	var glitching:Bool;
	var glitchTimer:Float;

	var blackOverlay:FlxSprite;
	var clock:FlxText;
	var clockTimer:Float;

	override function create()
	{
		super.create();
		floatTime = glitchTimer = clockTimer = 0;
		glitching = false;
		cameraTarget = 2;
		camGame.pixelPerfectRender = true; // circus.hx
		circus = [
			layer('suelo', -1126, -644),
			layer('escenario', -1129, -629),
			layer('cortina_detras', -1127, -713, 0.7, 0.9),
			layer('cortine_delante', -1131, -684),
			layer('flores', -1103, -644),
			layer('burbujas', -1135, -690, 0.8, 0.8),
			layer('coso', -1126, -643)
		];
		luther = [
			layer('luther_fondo', -1374, -423, 0.6, 0.6),
			layer('luther_plataforma4', -953, -472, 0.65, 0.8),
			layer('luther_montanas', -1451, -533, 0.65, 0.7),
			layer('luther_plataforma3', -1459, -551, 0.7, 0.85),
			layer('luther_plataforma2', -1298, -741, 0.8, 0.9),
			layer('luther_plataforma1', -1309, -536),
			layer('luther_ojos', -1230, -567, 0.75, 0.8)
		];
		for (spr in luther) spr.alpha = 0;
		kevin = layer('kevin', 100, -73);
		temubob = layer('temubob', -850, 150, 1, 1, [['idle', 'idle', 24, true], ['enter', 'walk', 24, true], ['look', 'look', 24, true]]);
		bobdoll = layer('bob_doll', 1000, 0, 1, 1, [['idle', 'idle', 24, true], ['look', 'look', 24, true]]);
		bashiro = layer('banshi', 1000, 160, 1, 1, [['idle', 'idle', 24, true], ['enter', 'walk', 24, true], ['look', 'look', 24, true]]);

		kevinX = kevin.x;
		kevinY = kevin.y;
		kevin.y -= 500;
		temubobX = temubob.x;
		temubob.x -= 900;
		bobdollX = bobdoll.x;
		bobdollY = bobdoll.y;
		bobdoll.x += 1200;
		bashiroX = bashiro.x;
		bashiro.x += 1200;
	}

	function layer(name:String, x:Float, y:Float, scrollX:Float = 1, scrollY:Float = 1, ?anims:Array<Array<Dynamic>>):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + name, x, y, 1, scrollX, scrollY, anims);
		add(spr);
		return spr;
	}

	override function buildStageShaders()
	{
		crt = makeShader('bikini-crt', ['curvature' => 0.05, 'scanlines' => 1.0, 'rgbShift' => 1.0, 'blur' => 0.15]);
		glitch = makeShader('bikini-glitching', ['AMT' => 0.0, 'SPEED' => 0.0, 'iTime' => 0.0]);
		if (crt != null) stageGameShaders = stageHudShaders = [crt];
	}

	override function createPost()
	{
		super.createPost();
		circus.push(layer('bloques', -1097, -616, 1.1, 1.1));
		cathy = lineChars.get(3);
		caine = lineChars.get(4);
		cathy.alpha = 0;
		caineX = caine.x;
		caineY = caine.y;
		caine.y -= 800;

		clock = new FlxText(0, 0, 0, '');
		clock.setFormat(Paths.font('bikini-camera.ttf'), 32, FlxColor.WHITE, RIGHT);
		clock.scrollFactor.set();
		clock.cameras = [camHUD];
		play.add(clock);
		blackOverlay = screenBlack();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (crt != null)
		{
			var ratio:Float = FlxG.stage.window != null ? FlxG.stage.window.scale : 1;
			crt.setFloatArray('iView', [camGame.width * FlxG.scaleMode.scale.x * ratio, camGame.height * FlxG.scaleMode.scale.y * ratio]);
		}
		if (glitching && glitch != null)
		{
			glitchTimer += elapsed;
			if (glitchTimer >= 0.1)
			{
				glitchTimer = 0;
				glitch.setFloat('AMT', FlxG.random.getObject(GLITCHES));
			}
		}
		floatTime += elapsed;
		bobdoll.y = bobdollY + Math.sin(floatTime * 2) * 20;

		clockTimer += elapsed;
		if (clockTimer >= 1)
		{
			clockTimer = 0;
			updateClock();
		}
	}

	/** El reloj de circus.hx: la hora y la fecha del ordenador, abajo a la derecha (en downscroll, arriba). */
	function updateClock()
	{
		var now:Date = Date.now();
		var hours:Int = now.getHours();
		var half:String = hours >= 12 ? 'P.M.' : 'A.M.';
		hours = hours % 12;
		if (hours == 0) hours = 12;
		clock.text = '$hours:${twoDigits(now.getMinutes())} $half\n${MONTHS[now.getMonth()]} ${twoDigits(now.getDate())} ${now.getFullYear()}';
		clock.x = FlxG.width - clock.width - 20;
		clock.y = ClientPrefs.data.downScroll ? 20 : FlxG.height - clock.height - 20;
	}

	static function twoDigits(n:Int):String
		return n < 10 ? '0$n' : '$n';

	// ------------------------------------------------------------------ circus.hx
	/** Gira y encoge hasta nada (`in` = false) o vuelve. `size` es su escala normal (la de la textura reducida). */
	function spin(spr:FlxSprite, size:Float, back:Bool, time:Float = 0.4, fade:Float = 0.6)
	{
		FlxTween.cancelTweensOf(spr, ['angle', 'alpha']);
		FlxTween.cancelTweensOf(spr.scale);
		spr.scale.set(back ? 0 : size, back ? 0 : size);
		spr.angle = back ? 180 : 0;
		if (back)
		{
			spr.alpha = 0;
			spr.visible = true;
		}
		FlxTween.tween(spr.scale, {x: back ? size : 0, y: back ? size : 0}, time, {ease: FlxEase.quadOut});
		FlxTween.tween(spr, {angle: back ? 0 : 180}, time, {ease: FlxEase.quadOut});
		FlxTween.tween(spr, {alpha: back ? 1 : 0}, fade, {ease: FlxEase.quadOut});
	}

	/** Baja con quadOut y se queda flotando (Cainephanes y Kevin). */
	function comeDown(spr:FlxSprite, x:Float, y:Float, time:Float)
	{
		FlxTween.tween(spr, {y: y}, time, {ease: FlxEase.quadOut, onComplete: function(_)
		{
			FlxTween.tween(spr, {y: y - 30}, 1.5, {ease: FlxEase.sineInOut, type: PINGPONG});
			FlxTween.tween(spr, {x: x + 25}, 2, {ease: FlxEase.sineInOut, type: PINGPONG});
		}});
	}

	function enter(spr:FlxSprite, x:Float, time:Float)
	{
		if (spr.animation.exists('enter')) spr.animation.play('enter', true);
		FlxTween.tween(spr, {x: x}, time, {onComplete: function(_) spr.animation.play('idle', true)});
	}

	function setAlpha(list:Array<FlxSprite>, alpha:Float)
		for (spr in list) if (spr != null) spr.alpha = alpha;

	function setGlitch(on:Bool)
	{
		if (glitch == null) return;
		glitching = on;
		glitch.setFloat('AMT', 0);
		for (spr in circus.concat([caine])) spr.shader = on ? glitch : null;
	}

	override function songStep(step:Int)
	{
		switch (step)
		{
			case 1: fadeAway(blackOverlay, 0.5);
			case 284: enter(temubob, temubobX, 2);
			case 300: enter(bobdoll, bobdollX, 4);
			case 340: enter(bashiro, bashiroX, 4);
			case 664:
				comeDown(caine, caineX, caineY, 3);
				comeDown(kevin, kevinX, kevinY, 1.2);
			case 792:
				spin(boyfriend, boyfriend.jsonScale, false);
				spin(bashiro, 1, false);
			case 800:
				setAlpha(circus.concat([caine, dad, gf, temubob, bobdoll, kevin, bashiro]), 0);
				setAlpha(luther, 1);
			case 801:
				dad.alpha = 0;
			case 806:
				spin(boyfriend, boyfriend.jsonScale, true, 0.4, 0.1);
				spin(dad, dad.jsonScale, true, 0.3, 0.5);
			case 944:
				caine.alpha = 1;
			case 1466:
				spin(boyfriend, boyfriend.jsonScale, false);
			case 1474:
				setAlpha(circus.concat([gf, temubob, bobdoll, kevin]), 1);
				setAlpha(luther, 0);
			case 1477:
				spin(boyfriend, boyfriend.jsonScale, true, 0.4, 0.1);
			case 1886:
				FlxTween.tween(cathy, {alpha: 0.7}, 1);
			case 1888:
				FlxTween.cancelTweensOf(caine);
				FlxTween.tween(caine, {y: caineY - 120}, 0.9, {ease: FlxEase.sineInOut, type: PINGPONG});
				FlxTween.tween(caine, {x: caineX + 120}, 1, {ease: FlxEase.sineInOut, type: PINGPONG});
				temubob.animation.play('look', true);
				bobdoll.animation.play('look', true);
				setGlitch(true);
			case 2319:
				caine.alpha = kevin.alpha = 0;
				setGlitch(false);
			case 2320:
				FlxTween.tween(cathy, {alpha: 0}, 1);
		}
	}

	override function destroy()
	{
		crt = glitch = null;
		super.destroy();
	}
}
