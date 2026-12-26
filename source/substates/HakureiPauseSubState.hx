package substates;

import backend.MenuSfx;

/**
 * Menu de pausa de Hakurei II (data/scripts/pause.hx del mod): fondo negro al 65 %, tres opciones centradas en
 * Airnt.otf (Resume, Restart Song, Exit to Menu); la elegida en amarillo y algo mas grande, las demas
 * transparentes. Arriba/abajo, aceptar y atras (= seguir). Sin musica, como el mod.
 * Reiniciar y salir hacen lo mismo que la pausa de Psych (salir vuelve al mapa o a Freeplay).
 * Se pone con `PlayState.pauseMenuFactory` (HakureiStage). Los sonidos, los de siempre (backend/MenuSfx, 25/12/2026).
 */
class HakureiPauseSubState extends MusicBeatSubstate
{
	static final ITEMS:Array<String> = ['Resume', 'Restart Song', 'Exit to Menu'];
	static inline final ITEM_HEIGHT:Float = 75;

	var pauseCam:FlxCamera;
	var items:Array<FlxText> = [];
	var curSelected:Int = 0;
	var leaving:Bool = false;

	override function create()
	{
		super.create();
		pauseCam = new FlxCamera();
		pauseCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(pauseCam, false);

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		bg.alpha = 0.65;
		bg.scrollFactor.set();
		bg.cameras = [pauseCam];
		add(bg);

		var startY:Float = (FlxG.height - ITEMS.length * ITEM_HEIGHT) / 2;
		for (i => name in ITEMS)
		{
			var item:FlxText = new FlxText(0, startY + i * ITEM_HEIGHT, FlxG.width, name, 42);
			item.setFormat(Paths.font('Airnt.otf'), 42, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			item.borderSize = 3;
			item.antialiasing = ClientPrefs.data.antialiasing;
			item.scrollFactor.set();
			item.cameras = [pauseCam];
			add(item);
			items.push(item);
		}
		changeSelection(0, true);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (leaving || subState != null) return;

		if (controls.UI_UP_P) changeSelection(-1);
		if (controls.UI_DOWN_P) changeSelection(1);

		if (controls.BACK)
		{
			MenuSfx.back();
			close();
			return;
		}
		if (!controls.ACCEPT) return;

		if (ITEMS[curSelected] == 'Resume') MenuSfx.back();
		else MenuSfx.ok();
		switch (ITEMS[curSelected])
		{
			case 'Resume':
				close();
			case 'Restart Song':
				leaving = true;
				PauseSubState.restartSong();
			case 'Exit to Menu':
				leaving = true;
				PauseSubState.exitToMenu();
		}
	}

	function changeSelection(change:Int, silent:Bool = false)
	{
		curSelected = FlxMath.wrap(curSelected + change, 0, items.length - 1);
		for (i => item in items)
		{
			FlxTween.cancelTweensOf(item);
			FlxTween.cancelTweensOf(item.scale);
			var selected:Bool = i == curSelected;
			item.color = selected ? 0xFFFFCC00 : FlxColor.WHITE;
			FlxTween.tween(item, {alpha: selected ? 1.0 : 0.45}, 0.18, {ease: FlxEase.quadOut});
			FlxTween.tween(item.scale, {x: selected ? 1.15 : 1.0, y: selected ? 1.15 : 1.0}, 0.18, {ease: selected ? FlxEase.backOut : FlxEase.quadOut});
		}
		if (!silent) MenuSfx.move();
	}

	override function destroy()
	{
		// PlayState reactiva todos los tweens al cerrar la pausa: que no sigan los de estos textos
		for (item in items)
		{
			FlxTween.cancelTweensOf(item);
			FlxTween.cancelTweensOf(item.scale);
		}
		if (pauseCam != null) FlxG.cameras.remove(pauseCam);
		super.destroy();
	}
}
