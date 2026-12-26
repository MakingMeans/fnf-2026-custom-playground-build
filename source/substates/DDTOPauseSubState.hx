package substates;

/**
 * Menu de pausa de Doki Doki Takeover Plus (su PauseSubState.hx), para DDTOStage:
 *  - Fondo negro que sube al 60 % en 0,4 s; musica "disco" del mod que sube hasta 0,5.
 *  - El dibujo de la cancion (images/ddto/pause/<pause de su meta.json>) entra por la derecha (1,2 s, quartInOut).
 *  - A la izquierda, el panel del logo (Credits_LeftSide) y el logo de DDLC botando, que entran con rebote.
 *  - Arriba a la derecha (Aller 32, borde 1,25): el nombre de la cancion, "Blue balled: N" ("Pastad" si juega Senpai)
 *    y "Practice Mode" si esta puesto, apareciendo uno tras otro.
 *  - Opciones en Riffic 27, blancas con borde rosa (FF7CFF; la elegida, FFCFFF), entrando desde la izquierda con
 *    rebote: Resume, Restart Song, Practice Mode y Exit to Menu (las de Freeplay del mod).
 *  - Al seguir: sonido de confirmar y todo sale en 0,6 s antes de cerrar.
 * Fuera: los textos del desfase por cancion y la velocidad con CONTROL (el juego no tiene desfase por cancion).
 * Se pone con `PlayState.pauseMenuFactory`.
 */
class DDTOPauseSubState extends MusicBeatSubstate
{
	static final ITEMS:Array<String> = ['Resume', 'Restart Song', 'Practice Mode', 'Exit to Menu'];
	static inline final ITEM_COLOR:FlxColor = 0xFFFF7CFF;
	static inline final SELECTED_COLOR:FlxColor = 0xFFFFCFFF;

	var songName:String;
	var pauseImage:String;
	var pauseCam:FlxCamera;
	var music:FlxSound;
	var bg:FlxSprite;
	var pauseArt:FlxSprite;
	var logo:FlxSprite;
	var logoBl:FlxSprite;
	var labels:Array<FlxText> = [];
	var practiceText:FlxText;
	var items:Array<FlxText> = [];
	var curSelected:Int = 0;
	var canPress:Bool = true;

	public function new(songName:String, pauseImage:String)
	{
		super();
		this.songName = songName;
		this.pauseImage = pauseImage;
	}

	override function create()
	{
		super.create();
		pauseCam = new FlxCamera();
		pauseCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(pauseCam, false);

		music = new FlxSound().loadEmbedded(Paths.music('ddto/disco'), true, true);
		music.volume = 0;
		music.play();
		FlxG.sound.list.add(music);

		bg = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		bg.scale.set(FlxG.width + 100, FlxG.height + 100);
		bg.updateHitbox();
		bg.screenCenter();
		bg.alpha = 0;
		addToPause(bg);
		FlxTween.tween(bg, {alpha: 0.6}, 0.4, {ease: FlxEase.quartInOut});

		pauseArt = new FlxSprite(FlxG.width, 0).loadGraphic(Paths.image('ddto/pause/' + pauseImage));
		addToPause(pauseArt);
		FlxTween.tween(pauseArt, {x: FlxG.width - pauseArt.width}, 1.2, {ease: FlxEase.quartInOut, startDelay: 0.2});

		var font:String = Paths.font('ddto-aller.ttf');
		var player:String = PlayState.SONG.player1;
		var deaths:String = (player.contains('senpai') ? 'Pastad' : 'Blue balled') + ': ' + PlayState.deathCounter;
		var delays:Array<Float> = [0.3, 0.7, 0.9];
		for (k => content in [songName, deaths, 'Practice Mode'])
		{
			var label:FlxText = new FlxText(20, 15 + 32 * k, 0, content, 32);
			label.setFormat(font, 32, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			label.borderSize = 1.25;
			label.updateHitbox();
			label.x = FlxG.width - (label.width + 20);
			label.alpha = 0;
			addToPause(label);
			labels.push(label);
			var targetY:Float = k == 0 ? 20 : label.y + 5;
			FlxTween.tween(label, {alpha: 1, y: targetY}, 0.4, {ease: FlxEase.quartInOut, startDelay: delays[k]});
		}
		practiceText = labels[2];
		practiceText.visible = PlayState.instance.practiceMode;

		logo = new FlxSprite(-260, 0).loadGraphic(Paths.image('ddto/pause/Credits_LeftSide'));
		addToPause(logo);
		FlxTween.tween(logo, {x: -60}, 1.2, {ease: FlxEase.elasticOut});

		logoBl = new FlxSprite(-160, -40);
		logoBl.frames = Paths.getSparrowAtlas('ddto/pause/DDLCStart_Screen_Assets'); // a la mitad: el mod lo ponia a 0,5
		logoBl.animation.addByPrefix('bump', 'logo bumpin', 24, true);
		logoBl.animation.play('bump');
		logoBl.updateHitbox();
		addToPause(logoBl);
		FlxTween.tween(logoBl, {x: 40}, 1.2, {ease: FlxEase.elasticOut});

		var riffic:String = Paths.font('ddto-riffic.ttf');
		for (i => name in ITEMS)
		{
			var item:FlxText = new FlxText(-350, 370 + i * 50, 0, name, 27);
			item.setFormat(riffic, 27, FlxColor.WHITE, LEFT);
			item.setBorderStyle(OUTLINE, ITEM_COLOR, 2);
			addToPause(item);
			items.push(item);
			FlxTween.tween(item, {x: 50}, 1.2 + i * 0.2, {ease: FlxEase.elasticOut});
		}

		for (spr in members)
			if (Std.isOfType(spr, FlxSprite)) cast(spr, FlxSprite).antialiasing = ClientPrefs.data.antialiasing;
		changeSelection(0);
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
		if (music != null && music.volume < 0.5) music.volume = Math.min(0.5, music.volume + 0.01 * elapsed);
		if (!canPress) return;

		if (controls.UI_UP_P) changeSelection(-1);
		else if (controls.UI_DOWN_P) changeSelection(1);
		if (controls.BACK)
		{
			closeMenu();
			return;
		}
		if (!controls.ACCEPT) return;

		switch (ITEMS[curSelected])
		{
			case 'Resume':
				closeMenu();
			case 'Restart Song':
				canPress = false;
				PauseSubState.restartSong();
			case 'Practice Mode':
				PlayState.instance.practiceMode = !PlayState.instance.practiceMode;
				PlayState.changedDifficulty = true;
				practiceText.visible = PlayState.instance.practiceMode;
			case 'Exit to Menu':
				canPress = false;
				PauseSubState.exitToMenu();
		}
	}

	function changeSelection(change:Int)
	{
		FlxG.sound.play(Paths.sound('ddto/pause_scroll'), 0.7); // los de su mod
		curSelected = FlxMath.wrap(curSelected + change, 0, items.length - 1);
		for (i => item in items)
			item.setBorderStyle(OUTLINE, i == curSelected ? SELECTED_COLOR : ITEM_COLOR, 2);
	}

	/** closeMenu del mod: todo sale en 0,6 s y luego se cierra. */
	function closeMenu()
	{
		FlxG.sound.play(Paths.sound('ddto/pause_confirm'));
		canPress = false;
		cancelTweens();
		for (item in items) FlxTween.tween(item, {x: -350}, 0.5, {ease: FlxEase.quartInOut});
		FlxTween.tween(pauseArt, {x: FlxG.width}, 0.7, {ease: FlxEase.quartInOut});
		FlxTween.tween(logo, {x: -500}, 0.7, {ease: FlxEase.quartInOut});
		FlxTween.tween(logoBl, {x: -500}, 0.7, {ease: FlxEase.quartInOut});
		FlxTween.tween(bg, {alpha: 0}, 0.6, {ease: FlxEase.quartInOut});
		for (label in labels) FlxTween.tween(label, {alpha: 0}, 0.6, {ease: FlxEase.quartInOut});
		new FlxTimer().start(0.6, function(_) close());
	}

	function cancelTweens()
	{
		for (spr in [bg, pauseArt, logo, logoBl]) if (spr != null) FlxTween.cancelTweensOf(spr);
		for (label in labels) FlxTween.cancelTweensOf(label);
		for (item in items) FlxTween.cancelTweensOf(item);
	}

	override function destroy()
	{
		// PlayState reactiva todos los tweens al cerrar la pausa: que no sigan los de este menu
		cancelTweens();
		if (music != null) music.destroy();
		if (pauseCam != null) FlxG.cameras.remove(pauseCam);
		super.destroy();
	}
}
