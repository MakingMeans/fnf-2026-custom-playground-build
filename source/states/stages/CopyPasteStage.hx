package states.stages;

import backend.Cards;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import objects.Note;

/**
 * Lo que comparten las canciones de FNF 2024 Copy-Paste (Psych 0.7.2h; tools/ports/copy_paste.py y copy_paste_songs.py): los
 * scripts que el pack repetia en varias. Cada escenario enciende lo que usa su cancion:
 *  - Set Cam Zoom (cambio de zoom, o un tween si trae tiempo) y Set Cam ZoomEx (solo el tween).
 *  - Cam Boom Speed: golpes de zoom cada N pulsos (`boomEvery`, `boomPower`).
 *  - Cinematics (`useCinematics`): dos barras negras, las flechas hacia dentro y fuera el resto del HUD.
 *  - combo_counter_v110.lua (`useComboText`): el combo, en un texto arriba y en el centro en vez de en numeros.
 *  - camNoteMovement.lua y CameraArrow.lua (`lean`): la camara se asoma hacia la flecha que se canta.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class CopyPasteStage extends BaseStage
{
	static inline final KEY:String = 'copy-paste';

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	override function create()
	{
		cinema = 0;
		cinemaSpeed = 0.5;
		boomEvery = 0;
		boomPower = 1;
		lean = 0;
		leaning = false;
		focus = OPPONENT;
		focusPoint = FlxPoint.get();
		leanPoint = FlxPoint.get();
	}

	override function createPost() play.useModHealth(); // lo que quitan los rivales cuenta con la cura de Psych 0.7

	/** Un dibujo del escenario en el mundo (con animacion si su atlas trae `anim`). */
	function sprite(image:String, x:Float, y:Float, scrollX:Float = 1, ?scrollY:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('$KEY/$image'));
		spr.scrollFactor.set(scrollX, scrollY == null ? scrollX : scrollY);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function animated(image:String, prefix:String, x:Float, y:Float, fps:Int, loop:Bool = true):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas('$KEY/$image');
		spr.animation.addByPrefix('idle', prefix, fps, loop);
		spr.animation.play('idle');
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	/** Un rectangulo de color en el HUD, detras de las flechas si se pone en create(). */
	function hudBox(x:Float, y:Float, width:Float, height:Float, color:FlxColor = FlxColor.BLACK):FlxSprite
	{
		var box:FlxSprite = new FlxSprite(x, y).makeGraphic(1, 1, color);
		box.scale.set(width, height);
		box.updateHitbox();
		box.scrollFactor.set();
		box.cameras = [camHUD];
		add(box);
		return box;
	}

	override function updatePost(elapsed:Float)
	{
		if (play.paused) return;
		if (cinema != 0) updateCinematics(elapsed);
		if (leaning) camFollow.setPosition(leanPoint.x, leanPoint.y);
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Set Cam Zoom':
				if (flValue1 == null) return;
				if (flValue2 == null) play.defaultCamZoom = flValue1;
				else zoomTo(flValue1, flValue2, FlxEase.sineInOut, true);
			case 'Set Cam ZoomEx':
				if (flValue1 != null && flValue2 != null) zoomTo(flValue1, flValue2);
			case 'Cam Boom Speed':
				boomEvery = flValue1 == null ? 0 : Std.int(flValue1);
				boomPower = flValue2 == null ? 1 : flValue2;
			case 'Cinematics':
				cinema = flValue1 == null ? 0 : Std.int(flValue1);
				cinemaSpeed = flValue2 == null ? 0.5 : flValue2;
			case 'Camera Follow Pos':
				focused(); // forzada: se asoma desde ahi
		}
	}

	// ------------------------------------------------------------------ zoom
	var zoomTween:FlxTween;
	var boomEvery:Int;
	var boomPower:Float;

	/** El tween de zoom de camGame de los scripts; con `keep`, ademas, ese pasa a ser el de la cancion. */
	function zoomTo(zoom:Float, time:Float, ?ease:Float->Float, keep:Bool = false)
	{
		if (zoomTween != null) zoomTween.cancel();
		zoomTween = FlxTween.tween(camGame, {zoom: zoom}, time, {ease: ease, onComplete: function(_) if (keep) play.defaultCamZoom = zoom});
	}

	function bump(game:Float, hud:Float)
	{
		if (!ClientPrefs.data.camZooms || camGame.zoom >= 1.35) return;
		camGame.zoom += game;
		camHUD.zoom += hud;
	}

	override function beatHit()
	{
		if (boomEvery > 0 && curBeat % boomEvery == 0) bump(0.015 * boomPower, 0.03 * boomPower);
	}

	// ------------------------------------------------------------------ camara que se asoma
	static inline final OPPONENT:Int = 0;
	static inline final PLAYER:Int = 1;
	static inline final GIRLFRIEND:Int = 2;

	/** Cuantos pixeles se asoma (0 = no) y a quien mira. */
	var lean:Float;
	var leaning:Bool;
	var focus:Int;
	var focusPoint:FlxPoint;
	var leanPoint:FlxPoint;

	override function startSong() focused();

	override function sectionHit() if (!play.isCameraOnForcedPos) focused();

	/** onMoveCamera: la camara acaba de irse a un personaje. */
	function focused()
	{
		var section = PlayState.SONG.notes[Std.int(Math.max(0, play.curSection))];
		if (section != null) focus = section.gfSection ? GIRLFRIEND : section.mustHitSection ? PLAYER : OPPONENT;
		focusPoint.set(camFollow.x, camFollow.y);
		leaning = false;
	}

	function leanTo(note:Note)
	{
		if (lean == 0) return;
		leaning = true;
		leanPoint.set(focusPoint.x, focusPoint.y);
		switch (note.noteData)
		{
			case 0: leanPoint.x -= lean;
			case 1: leanPoint.y += lean;
			case 2: leanPoint.y -= lean;
			case 3: leanPoint.x += lean;
		}
	}

	override function goodNoteHit(note:Note)
	{
		if (focus == PLAYER) leanTo(note);
		if (comboTxt != null && !note.isSustainNote) showCombo();
	}

	override function opponentNoteHit(note:Note)
	{
		if (focus != PLAYER) leanTo(note);
	}

	// ------------------------------------------------------------------ combo
	var comboTxt:FlxText;
	var comboTween:FlxTween;
	var comboScale:FlxTween;

	/** En createPost. Va donde iba el aviso de BOTPLAY de Psych 0.7 (con downscroll, bajo los puntos). */
	function useComboText()
	{
		play.showComboNum = false;
		var y:Float = ClientPrefs.data.downScroll ? play.scoreTxt.y + (play.cpuControlled ? 460 : 50) : play.timeBar.y + (play.cpuControlled ? 115 : 55);
		comboTxt = new FlxText(0, y, 400, '', 42);
		comboTxt.setFormat(Paths.font('vcr.ttf'), 42, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		comboTxt.borderSize = 3;
		comboTxt.scrollFactor.set();
		comboTxt.screenCenter(X);
		comboTxt.cameras = [camHUD];
		comboTxt.visible = !ClientPrefs.data.hideHud;
		add(comboTxt);
	}

	function showCombo()
	{
		if (comboTween != null) comboTween.cancel();
		if (comboScale != null) comboScale.cancel();
		comboTxt.text = 'COMBO\n${play.combo}';
		comboTxt.alpha = 1;
		comboTxt.scale.set(1.6, 1.6);
		comboScale = FlxTween.tween(comboTxt.scale, {x: 1, y: 1}, 0.7, {ease: FlxEase.expoOut});
		comboTween = FlxTween.tween(comboTxt, {alpha: 0}, 0.5);
	}

	// ------------------------------------------------------------------ Cinematics
	static inline final BAR:Int = 120;
	var barTop:FlxSprite;
	var barBottom:FlxSprite;
	/** 0 nada, 1 dentro y 2 fuera, y su velocidad. */
	var cinema:Int;
	var cinemaSpeed:Float;

	/** En create(): las barras, detras de las flechas y del resto del HUD. */
	function useCinematics()
	{
		barTop = hudBox(0, -BAR, FlxG.width, BAR);
		barBottom = hudBox(0, FlxG.height, FlxG.width, BAR);
	}

	/** El mod vuelve a lanzar sus tweens en cada fotograma desde donde estan: se acercan a su sitio cada vez mas despacio. */
	function updateCinematics(elapsed:Float)
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var inside:Bool = cinema == 1;
		var move:Float = 1 - Math.exp(-elapsed * play.playbackRate / cinemaSpeed);
		var fade:Float = 1 - Math.exp(-elapsed * play.playbackRate / 0.1);
		barTop.y = FlxMath.lerp(barTop.y, inside ? 0 : -BAR, move);
		barBottom.y = FlxMath.lerp(barBottom.y, inside ? FlxG.height - BAR : FlxG.height, move);

		var strumY:Float = down ? (inside ? 480 : 570) : (inside ? 130 : 50);
		if (!Cards.on('purple'))
			for (strum in play.strumLineNotes) strum.y = FlxMath.lerp(strum.y, strumY, move);

		var health:Float = inside ? 0 : ClientPrefs.data.healthBarAlpha;
		var rest:Float = inside ? 0 : 1;
		play.healthBar.alpha = FlxMath.lerp(play.healthBar.alpha, health, fade);
		play.iconP1.alpha = FlxMath.lerp(play.iconP1.alpha, health, fade);
		play.iconP2.alpha = FlxMath.lerp(play.iconP2.alpha, health, fade);
		play.scoreTxt.alpha = FlxMath.lerp(play.scoreTxt.alpha, rest, fade);
		play.timeBar.alpha = FlxMath.lerp(play.timeBar.alpha, rest, fade);
		play.timeTxt.alpha = FlxMath.lerp(play.timeTxt.alpha, rest, fade);
	}

	/** customUI.lua y healthMod.lua: la letra del HUD. */
	function hudFont(font:String, texts:Array<FlxText>)
		for (txt in texts) txt.font = Paths.font(font);

	override function destroy()
	{
		focusPoint = flixel.util.FlxDestroyUtil.put(focusPoint);
		leanPoint = flixel.util.FlxDestroyUtil.put(leanPoint);
		super.destroy();
	}
}
