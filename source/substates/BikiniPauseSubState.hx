package substates;

import options.ControlsSubState;

/**
 * Menu de pausa de Bikini Horrors (data/states/pauseMenu.hx del mod, Codename Engine), 15/12/2026:
 *  - Camara propia con fondo negro al 76 % (0xC2000000).
 *  - La nota (pause_note, a 0.35) y la caja (pause_box, a 0.6) entran desde la izquierda en 0.6 s (cubeOut); en la caja,
 *    la descripcion de la cancion (data/config/pauseDesc.json del mod, en KrabbyPatty a 20, negra) sale palabra a
 *    palabra cuando la caja llega. El dibujo de Starved (a 0.7) entra desde la derecha.
 *  - Opciones en KrabbyPatty a 70 con borde negro, una cada 120 px desde y = 100, entrando desde la izquierda una detras
 *    de otra (0.06 s): la elegida opaca y amarilla (0xFCFF5E), las demas al 60 % y marrones (0x9A6E29), con un tween de
 *    0.1 s al cambiar.
 *  - Musica: el breakfast del mod (music/bikini/breakfast), que sube como en Codename (0,01 por segundo hasta 0,5).
 * Opciones: seguir, reiniciar, controles (los de Psych encima de la pausa), opciones y salir (al mapa o a Freeplay), con
 * lo mismo que la pausa de Psych. Arriba/abajo, aceptar; atras = seguir. Se pone con `PlayState.pauseMenuFactory`.
 */
class BikiniPauseSubState extends MusicBeatSubstate
{
	static final OPTIONS:Array<String> = ['Resume', 'Restart', 'Controls', 'Options', 'Exit'];
	static inline final FONT:String = 'bikini-krabbypatty.otf';

	var description:String;
	var pauseCam:FlxCamera;
	var labels:Array<FlxText> = [];
	var parts:Array<FlxSprite> = [];
	var descText:FlxText;
	var descTimer:FlxTimer;
	var curSelected:Int = 0;
	var introDone:Bool = false;
	var canSelect:Bool = true;
	var music:FlxSound;
	var controlsCam:FlxCamera;

	public function new(description:String)
	{
		super();
		this.description = description == null || description.length == 0 ? 'No song.' : description;
	}

	override function create()
	{
		super.create();
		pauseCam = new FlxCamera();
		pauseCam.bgColor = 0xC2000000;
		pauseCam.pixelPerfectRender = true;
		FlxG.cameras.add(pauseCam, false);

		music = new FlxSound().loadEmbedded(Paths.music('bikini/breakfast'), true, true);
		music.volume = 0;
		music.play(false, FlxG.random.int(0, Std.int(music.length / 2)));
		FlxG.sound.list.add(music);

		slideIn(image('pause_note', -240, -319, 0.35), -1500);
		slideIn(image('pause_box', -280, -435, 0.6), -1500);

		descText = new FlxText(470, 20, 585, '', 20);
		descText.setFormat(Paths.font(FONT), 20, FlxColor.BLACK, LEFT);
		var format = descText.textField.defaultTextFormat;
		format.leading = 17;
		descText.textField.defaultTextFormat = format;
		addPart(descText);
		var words:Array<String> = description.split(' ');
		descText.x = -1500;
		FlxTween.tween(descText, {x: 470}, 0.6, {ease: FlxEase.cubeOut, onComplete: function(_)
		{
			var shown:Int = 0;
			descTimer = new FlxTimer().start(0.01, function(tmr:FlxTimer)
			{
				shown++;
				if (shown >= words.length)
				{
					shown = words.length;
					tmr.cancel();
				}
				descText.text = words.slice(0, shown).join(' ');
			}, 0);
		}});

		slideIn(image('starved_pause', 500, 250, 0.7), 1500);

		for (i => name in OPTIONS)
		{
			var label:FlxText = new FlxText(30, 100 + i * 120, 0, name, 70);
			label.setFormat(Paths.font(FONT), 70, 0xFFFCFF5E, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			label.borderSize = 2;
			addPart(label);
			labels.push(label);
			var targetX:Float = label.x;
			label.x = -600;
			var last:Bool = i == OPTIONS.length - 1;
			FlxTween.tween(label, {x: targetX}, 0.6, {ease: FlxEase.cubeOut, startDelay: i * 0.06, onComplete: function(_)
			{
				if (last) introDone = true;
			}});
		}
		changeSelection(0);
	}

	/** Imagen del mod a esa escala sin updateHitbox (como el script: crece desde su centro). */
	function image(name:String, x:Float, y:Float, scale:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('bikini/pause/' + name));
		spr.scale.set(scale, scale);
		addPart(spr);
		return spr;
	}

	function slideIn(spr:FlxSprite, fromX:Float)
	{
		var targetX:Float = spr.x;
		spr.x = fromX;
		FlxTween.tween(spr, {x: targetX}, 0.6, {ease: FlxEase.cubeOut});
	}

	function addPart(spr:FlxSprite)
	{
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.cameras = [pauseCam];
		add(spr);
		parts.push(spr);
	}

	function changeSelection(change:Int)
	{
		curSelected = FlxMath.wrap(curSelected + change, 0, OPTIONS.length - 1);
		for (i => label in labels)
		{
			if (introDone) FlxTween.cancelTweensOf(label);
			var selected:Bool = i == curSelected;
			// FlxTween.color tambien pone el alfa del color: el alfa va dentro de los dos colores (si no, la
			// opcion no elegida acababa opaca en vez de al 0,6)
			var from:FlxColor = label.color;
			from.alphaFloat = label.alpha;
			var to:FlxColor = selected ? 0xFFFCFF5E : 0xFF9A6E29;
			to.alphaFloat = selected ? 1 : 0.6;
			FlxTween.color(label, 0.1, from, to, {ease: FlxEase.quadOut});
		}
	}

	override function update(elapsed:Float)
	{
		if (music != null && music.volume < 0.5) music.volume = Math.min(0.5, music.volume + 0.01 * elapsed);
		super.update(elapsed);
		if (!canSelect || subState != null) return;

		if (controls.UI_UP_P) changeSelection(-1);
		if (controls.UI_DOWN_P) changeSelection(1);
		if (controls.UI_UP_P || controls.UI_DOWN_P) sfx('scroll');
		if (controls.BACK)
		{
			sfx('cancel');
			close();
			return;
		}
		if (!controls.ACCEPT) return;

		sfx('confirm');
		switch (OPTIONS[curSelected])
		{
			case 'Resume':
				close();
			case 'Restart':
				canSelect = false;
				PauseSubState.restartSong();
			case 'Controls':
				openControls();
			case 'Options':
				canSelect = false;
				PauseSubState.openOptions();
			case 'Exit':
				canSelect = false;
				PauseSubState.exitToMenu();
		}
	}

	/** Los sonidos de menu de su mod (`sounds/menu/` de Bikini Horrors). */
	function sfx(name:String)
		FlxG.sound.play(Paths.sound('bikini/pause_$name'), 0.7);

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
		for (spr in parts) FlxTween.cancelTweensOf(spr);
		if (descTimer != null) descTimer.cancel();
		if (music != null) music.destroy();
		if (pauseCam != null) FlxG.cameras.remove(pauseCam);
		super.destroy();
	}
}
