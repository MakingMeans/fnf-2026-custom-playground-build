package states.stages;

import objects.Note;
import states.stages.objects.SpaceAttacks;

/**
 * Atrocity (Atrocity Fan Sprites, mod de Psych 0.5.2+; tools/ports/skeletons.py). Escenario 'atrocity' (el 'jelly' del mod).
 *
 * stages/jelly.lua: fondo ourple.png en (-850, -770) y, delante de el, los esqueletos de fondo (skelliebros.png) en
 * (0, 460), que bailan en cada beat: 'idle' hasta el paso 1530, 'idle-alt' (los transformados) desde el 1535. El 1529
 * reproducen 'transform' y se mueven (-20, -15) hasta el 1536 (el Lua pone la animacion en el beat si no esta entre
 * los pasos 1531 y 1534). Una capa blanca invisible (white.png) del Lua no se usa nunca y no se porta.
 *
 * data/atrocity/script.lua: el HUD empieza invisible (alfa 0,001) y entra en 1 s en el paso 128, donde la camara pasa
 * de salto (velocidad 100 del escenario) a velocidad 1; flash blanco del HUD en el 1536 (si los destellos estan
 * activos); en el 1856 la camara vuelve a saltar y en el 1921 Jellybean desaparece (boyfriendGroup.alpha = false).
 *
 * custom_events/defaultCamZoom: cambia el zoom por defecto de la camara (valor 1).
 * Los demas eventos (Play Animation, Change Character, Alt Idle Animation y Camera Follow Pos, de events.json, dentro de
 * nuestro chart) son los de Psych. Game over: el de Cat Patella, como Mew4Mew Cutie (el usuario, 27/12/2026; el mod no trae ninguno).
 * De la casa (W4, 23/12/2026): los esqueletos tiran huesos que se esquivan con ESPACIO (SpaceAttacks). Caen en los turnos del rival,
 * en los huecos en que el jugador no tiene notas. Desde el 24/12 (correcciones suyas): Jellybean no salta, se echa hacia atras; el hueso es
 * uno de los de sus esqueletos y cambia con ellos, y vuela el doble de rapido (los avisos y el momento de pulsar, los mismos).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
class AtrocityStage extends BaseStage
{
	/** Los pulsos en que llega cada hueso (a 190 BPM; ninguno con una nota tuya a menos de 0,4 s). */
	static final BONES:Array<Int> = [74, 136, 196, 204, 212, 220, 260, 268, 276, 284, 326, 390, 398, 406, 410];
	static inline final BEAT:Float = 60000 / 190;

	var skellies:FlxSprite;
	var bones:SpaceAttacks;

	override function create()
	{
		camHUD.alpha = 0.001;
		replaySteps = true;

		var background:BGSprite = new BGSprite('atrocity/ourple', -850, -770, 1, 1);
		add(background);

		skellies = new FlxSprite(0, 460);
		skellies.frames = Paths.getSparrowAtlas('atrocity/skelliebros');
		skellies.animation.addByPrefix('idle', 'Skellies Dance', 24, false);
		skellies.animation.addByPrefix('idle-alt', 'SkelliesE Dance', 24, false);
		skellies.animation.addByPrefix('transform', 'Skellies Transform', 24, false);
		skellies.antialiasing = ClientPrefs.data.antialiasing;
		add(skellies);
	}

	override function createPost()
	{
		GorefieldStage.sansfieldGameOver();
		// con la senal y el sonido de Last Course, como Overhead (el, 27/12/2026): tres avisos, uno por pulso, y el golpe en el cuarto
		bones = new SpaceAttacks(PlayState.instance, 'atrocity/bone', [for (beat in BONES) beat * BEAT], BEAT, 2, 'TO DODGE!', 'last-course');
		bones.warns = 3;
		bones.flight = BEAT;
		bones.picture = function() return curStep < 1529 ? 'atrocity/bone' : 'atrocity/bone-e';
		bones.spin = 1300;
		bones.arc = 110;
		bones.lean = 0.3;
		bones.leanX = -40; // hacia el fondo, no hacia la derecha: con la camara en el rival se salia de la pantalla
		bones.leanY = 55;
		bones.from = function() return [dad.getMidpoint().x + 60, dad.getMidpoint().y - 60];
		bones.to = function() return [boyfriend.getMidpoint().x, boyfriend.getMidpoint().y + 40];
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (bones != null) bones.update(elapsed);
	}

	override function updatePost(elapsed:Float)
		if (bones != null) bones.updatePost(elapsed);

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		if(eventName == 'defaultCamZoom' && flValue1 != null) defaultCamZoom = flValue1;
	}

	override function stepHit()
	{
		switch(curStep)
		{
			case 128:
				FlxTween.tween(camHUD, {alpha: 1}, 1);
				game.cameraSpeed = 1;
			case 1529:
				skellies.animation.play('transform', true);
				skellies.x = -20;
				skellies.y = 445;
			case 1536:
				skellies.x = 0;
				skellies.y = 460;
				if(ClientPrefs.data.flashing) camHUD.flash(FlxColor.WHITE, 1);
			case 1584:
				game.cameraSpeed = 1;
			case 1856:
				game.cameraSpeed = 100;
			case 1921:
				boyfriendGroup.alpha = 0;
		}
	}

	override function beatHit()
	{
		if(curStep < 1531) skellies.animation.play('idle', true);
		if(curStep > 1534) skellies.animation.play('idle-alt', true);
	}
}
