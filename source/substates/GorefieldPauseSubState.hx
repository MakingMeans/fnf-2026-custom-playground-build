package substates;

import flixel.tweens.FlxTween.FlxTweenType;
import options.ControlsSubState;

/**
 * Menu de pausa de Gorefield (data/states/PauseSubState.hx del mod, Codename Engine 0.1.0), 17/11/2026:
 *  - Fondo negro que sube al 60 % en 0.4 s.
 *  - Cinco botones de imagen uno debajo de otro (RESUME, RESTART, controls, OPTIONS, EXIT; 140 px entre ellos): el
 *    elegido opaco y en x = 5, los demas al 55 % y en x = -50. En el mod cada fotograma empezaba un tween de 0.25 s
 *    (cubeOut) hacia su sitio (se movian siempre, no solo al cambiar); aqui se calcula lo mismo sin tweens.
 *  - Garfield (GOREFIELD_PAUSE) baja desde arriba en 0.4 s y luego flota 3 px arriba y abajo.
 *  - Arriba a la derecha, en Harbinger_Caps.otf con borde verde oscuro: el nombre de la cancion y "Blue balled: N"
 *    (van apareciendo uno detras de otro).
 *  - Musica: el breakfast del mod (music/gorefield/breakfast), que sube poco a poco hasta 0.5.
 * Opciones: seguir, reiniciar, controles (los de Psych encima de la pausa), opciones y salir (al mapa o a Freeplay),
 * con lo mismo que la pausa de Psych. Arriba/abajo, aceptar; atras = seguir. Se pone con `PlayState.pauseMenuFactory`.
 */
class GorefieldPauseSubState extends MusicBeatSubstate
{
	static final BUTTONS:Array<String> = ['resume', 'restart', 'controls', 'options', 'exit'];
	static inline final BUTTON_STEP:Float = 140; // 4 * i * 35 en el mod
	static inline final SELECTED_X:Float = 5;
	static inline final OTHER_X:Float = -50;

	var pauseCam:FlxCamera;
	var buttons:Array<FlxSprite> = [];
	var garfield:FlxSprite;
	var bg:FlxSprite;
	var labels:Array<FlxText> = [];
	var curSelected:Int = 0;
	var canSelect:Bool = true;
	var music:FlxSound;
	var controlsCam:FlxCamera;

	override function create()
	{
		super.create();
		pauseCam = new FlxCamera();
		pauseCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(pauseCam, false);

		music = new FlxSound().loadEmbedded(Paths.music('gorefield/breakfast'), true, true);
		music.volume = 0;
		music.play(false, FlxG.random.int(0, Std.int(music.length / 2)));
		FlxG.sound.list.add(music);

		bg = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		bg.scale.set(FlxG.width + 100, FlxG.height + 100);
		bg.updateHitbox();
		bg.screenCenter();
		bg.alpha = 0;
		addToPause(bg);
		FlxTween.tween(bg, {alpha: 0.6}, 0.4, {ease: FlxEase.quartInOut});

		for (i => name in BUTTONS)
		{
			var button:FlxSprite = new FlxSprite(0, i * BUTTON_STEP).loadGraphic(Paths.image('gorefield/pause/' + name));
			addToPause(button);
			buttons.push(button);
		}

		garfield = new FlxSprite(780, -720).loadGraphic(Paths.image('gorefield/pause/garfield'));
		addToPause(garfield);
		FlxTween.tween(garfield, {y: -130}, 0.4, {ease: FlxEase.quartOut, onComplete: function(_)
		{
			FlxTween.tween(garfield, {y: -127}, 2, {ease: FlxEase.quartInOut, type: FlxTweenType.PINGPONG});
		}});

		var texts:Array<String> = [PlayState.SONG.song, 'Blue balled: ' + PlayState.deathCounter];
		for (k => content in texts)
		{
			var label:FlxText = new FlxText(20, 15, 0, content, 32);
			label.setFormat(Paths.font('Harbinger_Caps.otf'), 32, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.fromRGB(30, 56, 29));
			label.borderSize = 3;
			label.updateHitbox();
			label.alpha = 0;
			label.x = FlxG.width - 10 - (label.width + 20);
			label.y = 15 + 32 * k;
			addToPause(label);
			labels.push(label);
			FlxTween.tween(label, {alpha: 1, y: label.y + 5}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.3 * (k + 1)});
		}

		for (spr in members)
			if (Std.isOfType(spr, FlxSprite)) cast(spr, FlxSprite).antialiasing = ClientPrefs.data.antialiasing;
		updateButtons(0); // empiezan en x = 0 y se deslizan a su sitio, como en el mod
	}

	function addToPause(spr:FlxSprite)
	{
		spr.scrollFactor.set();
		spr.cameras = [pauseCam];
		add(spr);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (music != null && music.volume < 0.5) music.volume = Math.min(0.5, music.volume + 0.11 * elapsed); // 0.01 de Codename + 0.1 del mod
		updateButtons(elapsed);
		if (!canSelect || subState != null) return;

		if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			curSelected = FlxMath.wrap(curSelected + (controls.UI_UP_P ? -1 : 1), 0, buttons.length - 1);
			FlxG.sound.play(Paths.sound('gorefield/scrollMenu'));
		}
		if (controls.BACK)
		{
			close();
			return;
		}
		if (!controls.ACCEPT) return;

		switch (BUTTONS[curSelected])
		{
			case 'resume':
				close();
			case 'restart':
				canSelect = false;
				PauseSubState.restartSong();
			case 'controls':
				openControls();
			case 'options':
				canSelect = false;
				PauseSubState.openOptions();
			case 'exit':
				canSelect = false;
				PauseSubState.exitToMenu();
		}
	}

	/** Transparencia y deslizamiento de los botones (un cubeOut de 0.25 s que vuelve a empezar cada fotograma). */
	function updateButtons(elapsed:Float)
	{
		var t:Float = Math.min(1, elapsed / 0.25);
		var k:Float = 1 - Math.pow(1 - t, 3);
		for (i => button in buttons)
		{
			var selected:Bool = i == curSelected;
			button.alpha = selected ? 1 : 0.55;
			var target:Float = selected ? SELECTED_X : OTHER_X;
			button.x += (target - button.x) * k;
		}
	}

	/** Los controles de Psych, encima de la pausa (como "Change Controls" de Codename). */
	function openControls()
	{
		canSelect = false;
		controlsCam = new FlxCamera();
		controlsCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(controlsCam, false);
		var controlsMenu:ControlsSubState = new ControlsSubState();
		controlsMenu.cameras = [controlsCam];
		subStateClosed.addOnce(function(_)
		{
			FlxG.cameras.remove(controlsCam);
			controlsCam = null;
			canSelect = true;
		});
		openSubState(controlsMenu);
	}

	override function destroy()
	{
		// PlayState reactiva todos los tweens al cerrar la pausa: que no sigan los de este menu
		for (spr in [bg, garfield]) if (spr != null) FlxTween.cancelTweensOf(spr);
		for (label in labels) FlxTween.cancelTweensOf(label);
		if (music != null) music.destroy();
		if (pauseCam != null) FlxG.cameras.remove(pauseCam);
		super.destroy();
	}
}
