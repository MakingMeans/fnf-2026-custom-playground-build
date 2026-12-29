package states.stages;

import backend.ArrowMods;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxRect;
import flixel.text.FlxText;
import objects.Note;
import objects.StrumNote;
import openfl.display.BlendMode;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
import states.stages.DustinStage.DustinZoomSprite;
import substates.GameOverSubstate;

/**
 * Swing's Hell Tequilla, el duelo de Femme (24/12/2026; docs/specs/shops.md). Mod de Codename Engine "Goddess Reflux Funkin" (demo), escenario `pandemonium`.
 * Sus guiones de camara, zoom y barras son los de Friday Night Dustin', asi que hereda de su base; el resto es suyo (tools/ports/goddess_femme.py):
 *  - Tres camaras: el bar (`barCam`), las flechas de ella (`noteCam`, enormes, detras de la barra) y el juego. Las dos primeras siguen a la del juego.
 *  - La mesa se inclina y se estira con la camara. Las luces laten y el ventanal da un fogonazo cada 16, 8 o 4 pasos.
 *  - Flechas: las suyas y las tuyas se mecen y frenan al llegar; desde el paso 832 las de ella vuelan por el bar (`ArrowMods`).
 *  - Pantalla de borracho y mas distorsion en el tramo final (paso 1104). Polvo en el aire. Todo eso, solo con los shaders puestos.
 *  - BF no sale: la camara mira a un punto. Cada nota de ella quita un 0,75 % de vida, sin bajar del 10 %; tus fallos quitan el doble.
 *  - Barra de vida y marcador del mod. Su cuenta atras no se pone (docs/history/DECISIONS.md).
 */
@:access(states.PlayState)
class TequillaStage extends DustinStage
{
	static inline final ART:String = 'goddess-femme/';
	static final PINK:FlxColor = 0xFFFF437B;
	static final BLUE:FlxColor = 0xFF31B0D1;
	/** Tramos de fogonazos: [desde ese paso, cada cuantos pasos]. */
	static final STROBES:Array<Array<Int>> = [[0, 16], [191, 8], [831, 4], [1087, 16], [1103, 4], [1231, 16]];
	/** Desde aqui hay marcador y flechas de ella; en el 1232 se va apagando todo. */
	static inline final START:Int = 192;
	static inline final FAREWELL:Int = 1232;

	var barCam:FlxCamera;
	var noteCam:FlxCamera;
	var flare:FlxSprite;
	var table:DustinZoomSprite;
	var mods:ArrowMods;

	var pulse:ErrorHandledRuntimeShader;
	var drunken:ErrorHandledRuntimeShader;
	var radial:ErrorHandledRuntimeShader;
	var warp:ErrorHandledRuntimeShader;
	var darken:ErrorHandledRuntimeShader;
	var dust:Array<ErrorHandledRuntimeShader>;
	var dustTime:Float;
	var dustSpeed:Float;
	var clock:Float;
	var gameList:Array<ErrorHandledRuntimeShader>;

	var frameBar:FlxSprite;
	var fills:Array<FlxSprite>;
	var texts:Array<FlxText>;
	var zoomOffset:Float;
	var hudShown:Float;

	override function create()
	{
		super.create();
		camMoveOffset = 60;
		camAngleOffset = 0.4;
		strumScale = 1;
		zoomOffset = 0;
		hudShown = 0;
		dustTime = FlxG.random.float(100, 1000);
		dustSpeed = 0.75;
		clock = 0;
		play.songCard = true; // la base lo quitaba por su propio rotulo
		GameOverSubstate.custom = null;
		GameOverSubstate.resetVariables();

		flare = new DustinZoomSprite(-25, -25).makeGraphic(1, 1, FlxColor.WHITE);
		cast(flare, DustinZoomSprite).zoomFactor = 0;
		flare.scale.set(FlxG.width + 50, FlxG.height + 50);
		flare.updateHitbox();
		flare.scrollFactor.set();
		flare.alpha = 0;
		add(flare);
		add(prop('bottlerack', -1270, -760, 0.75, 0.6, 0.6, 0.75));
		var light1:FlxSprite = prop('light01', -594.875, -760.375, 0.75, 0.6, 0.6, 0.75);
		var light2:FlxSprite = prop('light02', -771.375, -800, 0.75, 0.6, 0.6, 0.75);
		light1.blend = BlendMode.SCREEN;
		light2.blend = BlendMode.ADD;
		light1.alpha = light2.alpha = 0.5;
		add(light1);
		add(light2);
		breathe(light2, 0, 16);
		breathe(light1, 0, 32);
	}

	function prop(name:String, x:Float, y:Float, scale:Float, scrollX:Float, scrollY:Float, zoom:Float = 1):DustinZoomSprite
	{
		var spr:DustinZoomSprite = new DustinZoomSprite(x, y);
		spr.zoomFactor = zoom;
		spr.loadGraphic(Paths.image(ART + name));
		var small:Null<Float> = textures.get(ART + name);
		if (small == null) small = 1;
		spr.offset.set((small - 1) * spr.frameWidth / small * 0.5, (small - 1) * spr.frameHeight / small * 0.5);
		spr.scale.set(scale / small, scale / small);
		spr.scrollFactor.set(scrollX, scrollY);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	/** Late: de como esta a `alpha` y vuelta, en ese numero de pasos. */
	function breathe(spr:FlxSprite, alpha:Float, steps:Float)
		FlxTween.tween(spr, {alpha: alpha}, stepTime(steps), {type: PINGPONG, ease: FlxEase.smoothStepInOut});

	/** El bar y las flechas de ella, debajo de la camara del juego. */
	override function createCameras()
	{
		barCam = new FlxCamera();
		noteCam = new FlxCamera();
		noteCam.bgColor = FlxColor.TRANSPARENT;
		noteCam.alpha = 0.6;
		camGame.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.remove(camGame, false);
		FlxG.cameras.add(barCam, false);
		FlxG.cameras.add(noteCam, false);
		FlxG.cameras.add(camGame, true);
		super.createCameras();
	}

	override function createPost()
	{
		// el rival quita vida por cada trozo de sus notas largas: las tuyas curan igual, como en el motor del mod
		play.sustainsHeal = true;
		boyfriend.visible = false;
		super.createPost();
		for (spr in members) if (Std.isOfType(spr, DustinZoomSprite)) cast(spr, DustinZoomSprite).cameras = [barCam]; // lo de detras de ella

		var glow:DustinZoomSprite = prop('overlay', -148, 222, 1, 1.15, 1.15, 1.015);
		glow.scale.x = 3;
		glow.blend = BlendMode.ADD;
		add(glow);
		breathe(glow, 0.25, 16);
		add(table = prop('table', -1250, 642, 1.2, 1.1, 1.1, 1.025));
		table.origin.set(1919, 44);
		add(prop('lowertable', -1250, 516.2, 1.2, 1.1, 1.6, 1.025));
		add(prop('objects3', 1571.3, 587, 1.2, 1.25, 1.28, 1.025));
		add(prop('objects1', -1118.7, 97.3, 1.2, 1.25, 1.47, 1.025));
		add(prop('objects2', 1684.8, 341.6, 1.2, 1.25, 1.41, 1.025));
		var shadow:DustinZoomSprite = prop('shadow', -1280, -720, 0.34, 0, 0);
		shadow.cameras = [camHUD];
		play.insert(0, shadow);
		breathe(shadow, 0.5, 32);

		cinematicBars([false, 1.1, 4, 'linear', 'In', 'camHUD']); // empieza cerrado
		play.iconP1.changeIcon('tequilla-bf');
		setupArrows();
	}

	/** No es de Friday Night Dustin': se juega como el resto. */
	override function modFeel():Bool
		return false;

	/** things.hx: fallar quita el doble. Las notas ya traen su color. */
	override function setupNotes()
	{
		for (group in [play.playerStrums, play.opponentStrums])
			for (strum in group.members)
			{
				strum.useRGBShader = false;
				if (strum.rgbShader != null) strum.rgbShader.enabled = false;
			}
		for (note in play.unspawnNotes)
		{
			if (note.rgbShader != null) note.rgbShader.enabled = false;
			note.noteSplashData.r = PINK;
			note.noteSplashData.g = FlxColor.WHITE;
			note.noteSplashData.b = 0xFF7A1F5E;
			if (note.mustPress) note.missHealth *= 2;
		}
	}

	// ------------------------------------------------------------------ flechas
	function setupArrows()
	{
		// las de ella, en el centro de su camara (que las ve al triple); con la flecha en medio tambien
		layoutStrums(play.opponentStrums, false, 0.5, 1, 1, 50);
		for (strum in play.opponentStrums.members)
		{
			strum.cameras = [noteCam];
			strum.scrollFactor.set(0.8, 0.8);
		}
		for (note in play.unspawnNotes)
		{
			if (note.mustPress) continue;
			note.cameras = [noteCam];
			note.scrollFactor.set(0.8, 0.8);
		}

		mods = new ArrowMods(play);
		for (line in 0...2)
		{
			mods.setLine(0, 'alpha', 1, line);
			mods.setLine(0, 'sway', 0.3, line);
			mods.setLine(0, 'brake', 2, line);
		}
		// tu fila asoma un momento antes de empezar
		mods.easeLine(120, 136, 'alpha', 0, 'cubeOut', 0);
		mods.easeLine(184, 187, 'alpha', 1, 'quintIn', 0);
		mods.setLine(START, 'alpha', 0);
		mods.easeLine(832, 848, 'brake', 0.2, 'sineInOut');
		mods.easeLine(832, 848, 'ripple', -0.74, 'sineInOut', 1);
		mods.easeLine(832, 848, 'boost', -5.5, 'sineInOut', 1);
		mods.easeLine(832, 848, 'ripple', -1, 'sineInOut', 0);
		mods.easeLine(832, 848, 'boost', 0.5, 'sineInOut', 0);
		mods.easeLine(FAREWELL, FAREWELL + 30, 'alpha', 1, 'quintOut');
		mods.start();
	}

	// ------------------------------------------------------------------ shaders
	override function buildStageShaders()
	{
		radial = makeShader('dustin-radial', ['blur' => 0.015]);
		if (radial != null) radial.setFloatArray('center', [0.5, 0.5]);
		warp = makeShader('dustin-warp', ['distortion' => 0.75]);
		drunken = makeShader('dustin-heatwave', ['time' => 0.0, 'speed' => 2.0, 'strength' => 0.0]);
		if (drunken != null) drunken.setBool('even', true);
		pulse = makeShader('dustin-bloom', ['size' => 0.0, 'brightness' => 1.0, 'directions' => 8.0]);
		if (pulse != null) pulse.setInt('quality', 4);
		darken = makeShader('dustin-darkenbutlights', ['threshold' => 0.105, 'gradientY' => 0.5, 'gradientHeight' => 0.125, 'strength' => 0.6]);
		if (darken != null) darken.setFloatArray('tint', [0.042, 0.032, 0.15, 0.9]);
		dust = [];
		if (ClientPrefs.data.lowQuality || !ClientPrefs.data.shaders) return;
		for (i in 0...2)
		{
			var snow:ErrorHandledRuntimeShader = makeShader('dustin-snow', ['time' => 0.0, 'DEPTH' => i == 0 ? 1.2 : 1.5, 'WIDTH' => 0.13, 'SPEED' => i == 0 ? 0.6 : 0.3, 'BRIGHT' => i == 0 ? 1.1 : 1.5]);
			if (snow == null) continue;
			snow.setFloatArray('res', [FlxG.width, FlxG.height]);
			snow.setFloatArray('snowMeltRect', [-700, 800, 1500, 100]);
			snow.setBool('snowMelts', true);
			snow.setBool('pixely', false);
			snow.setBool('flipY', false);
			snow.setInt('STARTING_LAYERS', 1);
			snow.setInt('LAYERS', 4);
			dust.push(snow);
		}
	}

	/** Cada camara con lo suyo y, sobre todo el juego, el brillo de los fogonazos, la borrachera y la saturacion. */
	override function applyActiveFilters()
	{
		if (barCam == null) return;
		setFiltersIfChanged(barCam, [radial, darken]);
		setFiltersIfChanged(noteCam, [warp, radial, darken]);
		setFiltersIfChanged(camGame, [warp, radial].concat(dust).concat([darken]));
		var list:Array<ErrorHandledRuntimeShader> = [];
		if (pulse != null && val('glow') > 0.01) list.push(pulse);
		if (drunken != null && val('drunk') > 0) list.push(drunken);
		if (saturation != null && Math.abs(fxValues.get('saturation') - 1) > 0.0005) list.push(saturation);
		if (gameList != null && gameList.length == list.length && ![for (i => s in list) gameList[i] == s].contains(false)) return;
		gameList = list;
		var filters:Array<BitmapFilter> = [for (s in list) new ShaderFilter(s)];
		FlxG.game.filters = filters.length > 0 ? filters : null;
	}

	/** Las otras dos camaras, donde la del juego (draw() del guion). Va justo antes de dibujar. */
	override function applyTilt()
	{
		if (barCam != null)
		{
			barCam.scroll.copyFrom(camGame.scroll);
			barCam.zoom = camGame.zoom;
			barCam.angle = camGame.angle;
			noteCam.scroll.set(camGame.scroll.x / 3, camGame.scroll.y / 3);
			noteCam.zoom = camGame.zoom * 3;
			noteCam.angle = camGame.angle;
		}
		super.applyTilt();
	}

	// ------------------------------------------------------------------ HUD (healthbar.hx y things.hx)
	override function buildHud()
	{
		play.healthBar.visible = false;
		play.showRating = play.showComboNum = play.showCombo = false; // things.hx: «i hate these!!»
		frameBar = new FlxSprite().loadGraphic(Paths.image(ART + 'bar'));
		frameBar.screenCenter(X);
		frameBar.y = ClientPrefs.data.downScroll ? 46 : 615;
		fills = [];
		for (color in [PINK, BLUE])
		{
			var fill:FlxSprite = new FlxSprite(frameBar.x, frameBar.y).loadGraphic(Paths.image(ART + 'bar-fill'));
			fill.color = color;
			fill.clipRect = new FlxRect(0, 0, fill.frameWidth, fill.frameHeight);
			fills.push(fill);
		}
		var at:Int = play.uiGroup.members.indexOf(play.healthBar);
		for (piece in fills.concat([frameBar]))
		{
			piece.antialiasing = ClientPrefs.data.antialiasing;
			piece.scrollFactor.set();
			piece.alpha = 0;
			play.uiGroup.insert(++at, piece);
		}
		texts = [];
		for (align in [flixel.text.FlxText.FlxTextAlign.RIGHT, LEFT, CENTER])
		{
			var txt:FlxText = new FlxText(FlxG.width / 2 - 250, frameBar.y + 63, 500, '', 21);
			txt.setFormat(Paths.font('femme-condensed.ttf'), 21, FlxColor.WHITE, align, SHADOW, FlxColor.BLACK);
			txt.borderSize = 2;
			txt.antialiasing = ClientPrefs.data.antialiasing;
			txt.scrollFactor.set();
			txt.alpha = 0;
			play.uiGroup.add(txt);
			texts.push(txt);
		}
	}

	function updateHud()
	{
		var step:Float = curDecStep;
		hudShown = step < START ? 0 : step < FAREWELL ? 1 : 1 - FlxEase.quintOut(Math.min(1, (step - FAREWELL) / 30));
		var percent:Float = FlxMath.bound(play.healthBar.percent / 100, 0, 1);
		var split:Float = 676 - Math.round(658 * percent);
		fills[0].clipRect.set(0, 0, split, fills[0].frameHeight);
		fills[1].clipRect.set(split, 0, fills[1].frameWidth - split, fills[1].frameHeight);
		for (fill in fills) fill.clipRect = fill.clipRect;
		play.iconP1.x = frameBar.x + split - 26 + 15;
		play.iconP2.x = frameBar.x + split - play.iconP2.width + 26 - 15;
		var shown:Float = hudShown * ClientPrefs.data.healthBarAlpha;
		for (piece in fills.concat([frameBar])) piece.alpha = shown;
		play.iconP1.alpha = play.iconP2.alpha = shown;
		play.scoreTxt.visible = false;
		var rate:String = play.totalPlayed > 0 ? CoolUtil.floorDecimal(play.ratingPercent * 100, 2) + '%' : '-%';
		for (i => content in ['Score: ${play.songScore}', 'Misses: ${play.songMisses}', 'Accuracy: $rate'])
		{
			if (texts[i].text != content) texts[i].text = content;
			texts[i].alpha = hudShown;
			texts[i].visible = !ClientPrefs.data.hideHud;
		}
	}

	// ------------------------------------------------------------------ bucle
	override function targetZoom():Float
		return super.targetZoom() + zoomOffset;

	/** Su "Camera Movement" trae ademas cuanto acerca la vista (y, sin deslizarse, de golpe). */
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName != 'CNE Camera Movement') return;
		var params:Array<Dynamic> = CodenameStage.parseParams(value1);
		zoomOffset = CodenameStage.num(params[7]);
		if (params[1] == false) camGame.zoom = targetZoom();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		clock += elapsed;
		dustTime += elapsed * dustSpeed;
		for (snow in dust)
		{
			snow.setFloat('time', dustTime * 3);
			snow.setFloat('cameraZoom', camGame.zoom);
			snow.setFloatArray('cameraPosition', [camGame.scroll.x * 0.4, camGame.scroll.y * 0.4]);
		}
		if (drunken != null) drunken.setFloat('time', clock);
		if (pulse != null)
		{
			pulse.setFloat('size', 1 + val('glow') * 7 / 2);
			pulse.setFloat('brightness', 1 + val('glow'));
		}
	}

	override function updatePost(elapsed:Float)
	{
		if (Conductor.songPosition < 0) for (strum in play.strumLineNotes.members) strum.alpha = 0;
		mods.update(elapsed);
		super.updatePost(elapsed);
		table.skewX = -(camGame.scroll.x / 16) + 10;
		table.scale.y = 0.4 - camGame.scroll.y / 440;
		updateHud();
	}

	override function stepHit()
	{
		super.stepHit();
		var every:Int = 16;
		for (strobe in STROBES) if (curStep >= strobe[0]) every = strobe[1];
		if (curStep >= 0 && curStep % every == 0)
		{
			var soft:Float = ClientPrefs.data.flashing ? 1 : 0.25;
			FlxTween.cancelTweensOf(flare);
			flare.alpha = soft;
			FlxTween.tween(flare, {alpha: 0}, stepTime(every - 1), {ease: FlxEase.cubeOut});
			if (pulse != null) tweenVal('glow', (every == 4 ? 2 : 1) * soft, 0, every - 1, FlxEase.quartOut);
		}
		switch (curStep)
		{
			case 832:
				dustSpeed = 2;
				FlxTween.tween(play.iconP2, {angle: 36000}, stepTime(1000), {type: PINGPONG, ease: FlxEase.smoothStepInOut});
			case 1104:
				setVal('drunk', 0.125);
				if (drunken != null) drunken.setFloat('strength', 0.125);
				if (warp != null) warp.setFloat('distortion', 2);
		}
	}

	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		if (play.health > 0.2) play.health -= 0.015;
	}

	override function destroy()
	{
		if (mods != null) mods.stop();
		if (gameList != null && gameList.length > 0) FlxG.game.filters = null;
		super.destroy();
	}
}
