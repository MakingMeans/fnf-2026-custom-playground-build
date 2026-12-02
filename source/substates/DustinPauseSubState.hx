package substates;

import options.ControlsSubState;
import states.stages.DustinStage;
import states.stages.DustinStage.DustinPauseInfo;
import states.stages.objects.DustinHUD.DustinTypeText;

/**
 * Pausa de Friday Night Dustin' (data/states/UndertalePause.hx del mod): dos recuadros de Undertale con el borde del
 * color de la cancion que entran desde la izquierda. Arriba, RESUME / RESTART / CONTROLS / OPTIONS / EXIT en 8bit-jve
 * con el corazon (de monstruo si el game over lo es) junto a la opcion elegida; abajo, las estadisticas del rival
 * escritas letra a letra con sonido. A la derecha entra el dibujo del personaje (images/dustin/pause/, x4). Arriba /
 * abajo o la rueda del raton para elegir, aceptar o clic para entrar; atras = seguir. Sin musica, como el mod.
 * Lo que ensena lo dice DustinStage.pauseInfo (data/<cancion>/dustin.json y el evento "Update Pause Infos").
 * Se pone con `PlayState.pauseMenuFactory` (DustinStage).
 */
class DustinPauseSubState extends MusicBeatSubstate
{
	static final ITEMS:Array<String> = ['RESUME', 'RESTART', 'CONTROLS', 'OPTIONS', 'EXIT'];
	static inline final BORDER:Int = 5;

	var pauseCam:FlxCamera;
	var controlsCam:FlxCamera;
	var topOuter:FlxSprite;
	var topInner:FlxSprite;
	var bottomOuter:FlxSprite;
	var bottomInner:FlxSprite;
	var items:Array<FlxText> = [];
	var heart:FlxSprite;
	var character:FlxSprite;
	var stats:DustinTypeText;
	var curSelected:Int = 0;
	var leaving:Bool = false;
	var itemOffset:Float;
	var statsOffset:Float;
	var heartOffset:Float;
	var mouseWasVisible:Bool;

	override function create()
	{
		super.create();
		mouseWasVisible = FlxG.mouse.visible;
		var info:DustinPauseInfo = DustinStage.pauseInfo;
		if (info == null) info = {character: 'empty', x: 0, y: 0, stats: '', color: FlxColor.WHITE, isMonster: null};
		var color:FlxColor = info.color;

		pauseCam = new FlxCamera();
		pauseCam.pixelPerfectRender = true;
		pauseCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(pauseCam, false);

		var bg:FlxSprite = part(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK));
		bg.alpha = 0.45;

		// newDialogueBoxBG: recuadro de color con el interior negro (borde de 5)
		var topW:Int = Math.floor(FlxG.width / 4.74);
		var topH:Int = Math.floor(FlxG.height / 2.285);
		var topY:Float = Math.floor(FlxG.height * 0.084);
		topOuter = part(new FlxSprite(-Math.floor(FlxG.width / 4.06), topY).makeGraphic(topW, topH, FlxColor.WHITE));
		topInner = part(new FlxSprite().makeGraphic(topW - BORDER * 2, topH - BORDER * 2, FlxColor.BLACK));
		var bottomW:Int = Math.floor(FlxG.width / 1.765);
		var bottomH:Int = Math.floor(FlxG.height / 3.2);
		bottomOuter = part(new FlxSprite(topOuter.x, topY + topH + Math.floor(FlxG.height * 0.056)).makeGraphic(bottomW, bottomH, FlxColor.WHITE));
		bottomInner = part(new FlxSprite().makeGraphic(bottomW - BORDER * 2, bottomH - BORDER * 2, FlxColor.BLACK));
		topOuter.color = bottomOuter.color = color;

		itemOffset = Math.floor(topW * 0.2595);
		statsOffset = Math.floor(bottomW * 0.049);
		heartOffset = bottomW * 0.05863;

		stats = new DustinTypeText(bottomOuter.x + statsOffset, bottomOuter.y + Math.floor(FlxG.height * 0.043), bottomW - BORDER - 15, info.stats);
		stats.text.setFormat(Paths.font('8bit-jve.ttf'), Math.floor(bottomW / 19), color);
		DustinTypeText.setLetterSpacing(stats.text, Math.floor(bottomW * 0.0042), Math.floor(bottomW / 36));
		stats.defaultSound = FlxG.sound.load(Paths.sound('dustin/default_text'));
		stats.start();
		part(stats.text);

		for (i => name in ITEMS)
		{
			var y:Float = topY + Math.floor(topH * 0.09) + (Math.floor(topH * 0.851) / ITEMS.length) * i;
			var item:FlxText = new FlxText(topOuter.x + itemOffset, y, 0, name);
			item.setFormat(Paths.font('8bit-jve.ttf'), Math.floor(topW * 0.141), color);
			DustinTypeText.setLetterSpacing(item, Math.floor(topW * 0.02));
			item.textField.antiAliasType = openfl.text.AntiAliasType.ADVANCED;
			item.textField.sharpness = 400;
			item.antialiasing = false;
			part(item);
			items.push(item);
		}

		heart = part(new FlxSprite());
		if (info.isMonster != null) heart.loadGraphic(Paths.image(info.isMonster ? 'dustin/gameover/monster_heart' : 'dustin/gameover/heart'));
		else heart.makeGraphic(16, 16, FlxColor.TRANSPARENT);
		heart.setGraphicSize(FlxG.width == 640 ? 16 : 24);
		heart.updateHitbox();
		heart.antialiasing = false;

		var charKey:String = 'dustin/pause/' + info.character.toLowerCase();
		if (!Paths.fileExists('images/$charKey.png', IMAGE)) charKey = 'dustin/pause/empty';
		character = part(new FlxSprite(FlxG.width, FlxG.height * 0.4515 + info.y).loadGraphic(Paths.image(charKey)));
		// el mod: floor(ancho * 0.0032) = 4, pero como el dibujo empieza fuera de la pantalla siempre acaba en
		// (ancho - ancho del dibujo) * 0.0032 (unos 3.9). Sin updateHitbox: crece desde su centro.
		var scale:Float = Math.floor(FlxG.width * 0.0032);
		if ((character.x + character.width) * scale > FlxG.width) scale = (character.x - character.width) * 0.0032;
		character.scale.set(scale, scale);
		character.antialiasing = false;

		changeSelection(0, true);
		FlxTween.tween(topOuter, {x: topY}, 0.5, {ease: FlxEase.backOut});
		FlxTween.tween(bottomOuter, {x: topY}, 0.6, {ease: FlxEase.backOut});
		var charX:Float = (info.character.toLowerCase() == 'homiecide' ? 900 : Math.floor(FlxG.width / 1.312)) + info.x;
		FlxTween.tween(character, {x: charX}, 0.6, {ease: FlxEase.backOut, startDelay: 0.1});
		layout();
	}

	function part<T:FlxSprite>(spr:T):T
	{
		spr.scrollFactor.set();
		spr.cameras = [pauseCam];
		add(spr);
		return spr;
	}

	/** Lo que sigue a los recuadros mientras entran (update del mod). */
	function layout()
	{
		topInner.setPosition(topOuter.x + BORDER, topOuter.y + BORDER);
		bottomInner.setPosition(bottomOuter.x + BORDER, bottomOuter.y + BORDER);
		for (item in items) item.x = topOuter.x + itemOffset;
		stats.text.x = bottomOuter.x + statsOffset;
		if (items[curSelected] != null) heart.x = items[curSelected].x - heartOffset;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		stats.update(elapsed);
		layout();
		if (leaving || subState != null) return;

		var change:Int = (controls.UI_UP_P ? -1 : 0) + (controls.UI_DOWN_P ? 1 : 0) - FlxG.mouse.wheel;
		if (change != 0) changeSelection(change);
		if (controls.BACK)
		{
			close();
			return;
		}
		if (controls.ACCEPT || FlxG.mouse.justPressed) selectOption();
	}

	function changeSelection(change:Int, silent:Bool = false)
	{
		curSelected = FlxMath.wrap(curSelected + change, 0, items.length - 1);
		var item:FlxText = items[curSelected];
		FlxTween.cancelTweensOf(heart);
		if (silent) heart.y = item.y + (item.height - heart.height) / 2;
		else
		{
			FlxTween.tween(heart, {y: item.y + (item.height - heart.height) / 2}, 0.25, {ease: FlxEase.backOut});
			FlxG.sound.play(Paths.sound('dustin/menu_scroll'));
		}
		for (i => it in items) it.alpha = i == curSelected ? 1 : 0.6;
	}

	function selectOption()
	{
		FlxG.sound.play(Paths.sound('dustin/menu_select'));
		switch (ITEMS[curSelected])
		{
			case 'RESUME':
				close();
			case 'RESTART':
				leaving = true;
				PauseSubState.restartSong();
			case 'CONTROLS':
				openControls();
			case 'OPTIONS':
				leaving = true;
				PauseSubState.openOptions();
			case 'EXIT':
				leaving = true;
				PauseSubState.exitToMenu();
		}
	}

	/** Los controles de Psych, encima de la pausa. */
	function openControls()
	{
		controlsCam = new FlxCamera();
		controlsCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(controlsCam, false);
		var menu:ControlsSubState = new ControlsSubState();
		menu.cameras = [controlsCam];
		subStateClosed.addOnce(function(_)
		{
			FlxG.cameras.remove(controlsCam);
			controlsCam = null;
		});
		openSubState(menu);
	}

	override function destroy()
	{
		// PlayState reactiva todos los tweens al cerrar la pausa: que no sigan los de aqui
		for (spr in [topOuter, bottomOuter, character, heart]) if (spr != null) FlxTween.cancelTweensOf(spr);
		FlxG.mouse.visible = mouseWasVisible;
		if (pauseCam != null) FlxG.cameras.remove(pauseCam);
		super.destroy();
	}
}
