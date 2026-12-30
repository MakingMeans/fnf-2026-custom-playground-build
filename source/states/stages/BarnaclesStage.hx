package states.stages;

import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Barnacles (Bikini Horrors), escenario "a" del mod (data/stages/a.xml y a.hx; songs/barnacles/scripts/events.hx y
 * data/states/BarnaclesCutscenesState.hx), 18/12/2026.
 *
 * Barnacles contra Rainbow Dash, con Sans de GF de Psych (su strumline oculta canta con extra-singers.json). La cancion
 * empieza con un video de 24,5 s (evento VideoSprite) bajo el HUD oculto y una pantalla en negro que se funde en el
 * paso 8 (blackOverlay en camHUD). Hasta el paso 445 la escena es la habitacion gacha; desde ahi, la biblioteca (tres
 * capas: bg_barnacles1 detras de los personajes, bg_barnacles2 y fg_barnacles delante), que se vacia en los pasos
 * 1226-1769 (la capa de delante se esconde del todo) y vuelve en el 2277. Con shaders, desde el paso 3469 el fuego
 * (roaring_flame_cut.frag, ver `bikini-roaringFlame.frag`) cubre la parte de abajo en una caja del escenario. En el paso
 * 3820 el mod acaba la cancion con BarnaclesCutscenesState: uno de 14 videos al azar y de vuelta al menu (aqui, el
 * video con "mantener para saltar" y despues el final normal de Psych: puntuacion, EXP y salida).
 *
 * Las imagenes estan recortadas y reducidas por tools/ports/bikini_horrors.py (ver BikiniStage.setFitScale). Los sprites
 * del mod llevan antialiasing="false". Ni "Alt Animation Toggle", "Play Animation", "Lyrics" ni los "Change Character"
 * (sin precarga, LazyCharacters) necesitan nada propio.
 *
 * Nuestro: sin cura mientras arde (W8) y, desde el 30/12/2026 (el), los **ojos** de Monitoring, varios y del color de los tentaculos: seis veces, en tus descansos,
 * hay que esconderse con ESPACIO (`PeepingEyes`).
 */
@:access(states.PlayState)
class BarnaclesStage extends BikiniStage
{
	static inline final DIR:String = 'barnacles/stage/';
	/** Videos del final (BarnaclesCutscenesState: FlxG.random.int(1, 14)): assets/videos/barnacles/end/<n>.mp4. */
	static inline final END_VIDEOS:Int = 14;
	/** Paso en que el mod cambia al estado de los videos del final. */
	static inline final END_STEP:Int = 3820;
	static inline final FLAMES_STEP:Int = 3469;
	static inline final FLAMES_INTENSITY:Float = 6;
	/** Sin cura mientras arde (W8, 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md): del paso 3469 al final, en ms de cancion. */
	static final NO_HEALING:Array<Array<Float>> = [[277777, 304503]];
	/** Cuando se asoman los ojos (ms), algo mas de un segundo despues de tu ultima nota: 0:41, 1:46, 2:25, 2:48, 3:38 y 4:18 (medido en el chart). */
	static final EYES:Array<Float> = [42700, 107900, 147200, 169400, 219600, 259500];
	/** Los ojos: el centro (x, y), el tamano y el giro de cada uno. */
	static final EYE_PLACES:Array<Array<Float>> = [
		[190, 330, 1, -6], [1090, 330, 1, 6], [120, 130, 0.55, 14], [1165, 120, 0.6, -12], [330, 545, 0.5, 10], [960, 555, 0.55, -10], [400, 190, 0.42, -16],
		[890, 185, 0.4, 16]
	];

	var gacha:FlxSprite;
	var bg1:FlxSprite;
	var bg2:FlxSprite;
	var fg:FlxSprite;
	var flamesBox:FlxSprite;
	var flames:ErrorHandledRuntimeShader;
	var flamesTime:Float;
	var flamesOn:Bool;
	var blackOverlay:FlxSprite;
	var endStarted:Bool;
	var zones:states.stages.objects.NoHealZones;
	var eyes:states.stages.objects.PeepingEyes;

	override function create()
	{
		super.create();
		flamesOn = false;
		endStarted = false;
		// orden del XML: gacha, bg_barnacles1, los personajes, bg_barnacles2, fg_barnacles y la caja de las llamas
		gacha = layer('gacha', -250, -380, 1.4);
		bg1 = layer('bg_barnacles1', -3750, -1250, 1.2);
		bg1.visible = false;
	}

	/** Sprite del escenario sin suavizado (antialiasing="false" del XML). */
	function layer(name:String, x:Float, y:Float, scale:Float):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + name, x, y, scale);
		spr.antialiasing = false;
		add(spr);
		return spr;
	}

	override function createPost()
	{
		super.createPost();
		bg2 = layer('bg_barnacles2', -3750, -1250, 1.2);
		fg = layer('fg_barnacles', -3750, -1250, 1.2);
		bg2.visible = fg.visible = false;

		// la caja de las llamas (x -3500, y 300, 5520 x 1700): el shader dibuja el fuego solo, sin mirar su textura
		flamesBox = stageBox(FlxColor.BLACK, 5520, 1700);
		flamesBox.setPosition(-3500, 300);
		flamesBox.visible = false;
		flames = makeShader('bikini-roaringFlame', ['time' => 0.0, 'intensitiy' => 0.0, 'zoom' => 1.0]);
		if (flames != null) flamesBox.shader = flames;
		add(flamesBox);
		flamesTime = FlxG.random.float(1000, 5000);

		blackOverlay = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		blackOverlay.scale.set(FlxG.width, FlxG.height);
		blackOverlay.updateHitbox();
		blackOverlay.scrollFactor.set();
		blackOverlay.cameras = [camHUD];
		play.add(blackOverlay);

		setEndCallback(endCutscene);
		zones = new states.stages.objects.NoHealZones(play, NO_HEALING, 24, 300, play.healthBar.x + play.healthBar.width + 44,
			play.healthBar.y + play.healthBar.height / 2);
		eyes = new states.stages.objects.PeepingEyes(play, EYES, 'w8/eye-tentacle', EYE_PLACES, 430);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (zones != null) zones.update(elapsed);
		if (eyes != null) eyes.update(elapsed);
		if (flames != null && flamesOn)
		{
			flamesTime += elapsed;
			flames.setFloat('time', flamesTime);
			// zoom = 1 / (ancho de la ventana / ancho del juego): el shader cuenta en pixeles de la ventana
			flames.setFloat('zoom', 1 / (lime.app.Application.current.window.width / FlxG.width));
		}
	}

	// ------------------------------------------------------------------ pasos (stepHit de a.hx)
	override function songStep(step:Int)
	{
		switch (step)
		{
			case 8:
				FlxTween.tween(blackOverlay, {alpha: 0}, 1.5, {onComplete: function(_)
				{
					play.remove(blackOverlay, true);
					blackOverlay.destroy();
					blackOverlay = null;
				}});
			case 445:
				gacha.visible = false;
				bg1.visible = bg2.visible = fg.visible = true;
			case 1226:
				// la biblioteca se vacia; Sans (la GF) se va hasta su cambio de blanco y negro (el evento lo vuelve a mostrar)
				bg1.visible = bg2.visible = false;
				if (gf != null) gf.visible = false;
			case 1230:
				fg.alpha = 0;
			case 1769:
				fg.alpha = 1;
				fg.visible = false;
			case 2277:
				bg1.visible = bg2.visible = fg.visible = true;
			case FLAMES_STEP:
				if (flames != null)
				{
					flames.setFloat('intensitiy', FLAMES_INTENSITY);
					flamesBox.visible = flamesOn = true;
				}
			case END_STEP:
				if (!endStarted) play.finishSong(true);
		}
	}

	// ------------------------------------------------------------------ el final (BarnaclesCutscenesState)
	/** Fin de la cancion (el paso 3820 o la musica, lo que llegue antes): un video de los 14 al azar y luego endSong(). */
	function endCutscene()
	{
		if (endStarted) return;
		endStarted = true;
		#if VIDEOS_ALLOWED
		play.endingSong = true; // al acabar (o saltar) el video, startAndEnd() termina la cancion
		if (play.startVideo('barnacles/end/' + FlxG.random.int(1, END_VIDEOS)) != null)
		{
			camGame.visible = camHUD.visible = false;
			return;
		}
		#end
		endSong();
	}

	override function destroy()
	{
		flames = null;
		super.destroy();
	}
}
