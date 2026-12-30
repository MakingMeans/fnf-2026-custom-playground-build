package states.stages;

import flixel.addons.display.FlxBackdrop;
import flixel.addons.effects.FlxTrail;
import objects.Note;
import openfl.display.BlendMode;

/**
 * Ochame Kinou (pack de Teto, Qsych; stage 'ochame-kinou'; tools/ports/ochame_kinou.py; el usuario, 30/12/2026, en el nodo que era de World Is Mine).
 * Port de stages/BG.lua, los Lua de la cancion (script, Fuck, black), los eventos y NoteMovement del mod:
 *  - El fondo rosa de panes corre hacia la izquierda, quieto respecto a la camara; delante de todo, el marco de tele 4:3, con las flechas 75 px mas
 *    adentro.
 *  - El HUD entra en el paso 50. En el 192 se va todo a negro cuatro pasos, vuelve el fondo solo y en el 219 aparecen los dos, mas cerca.
 *  - La camara se asoma 20 px hacia la nota de quien tiene la seccion; `cameraSetTarget` con 'true' la deja fija en el centro (GF es invisible).
 *  - Las barras negras y la estela blanca de BF de la ultima vuelta, y el negro del final (paso 2460).
 * Sus sombreadores no salen en el mod (les falta un archivo) y aqui tampoco. Sin mecanicas (el).
 */
@:access(states.PlayState)
class OchameKinouStage extends BaseStage
{
	static inline final PATH:String = 'ochame-kinou/';
	static inline final LEAN:Float = 20;
	static inline final END_STEP:Int = 2460;

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var bars:Array<FlxSprite>;
	var black:FlxSprite;
	var trail:FlxTrail;
	var trailTime:Float = 0;
	static inline final NEVER:Int = 0x3FFFFFFF;
	/** A quien mira la camara en cada seccion (cameraSetTarget con 'true'); null, como siempre. */
	var locked:String;

	override function create()
	{
		replaySteps = true;
		locked = null;
		var bg:FlxBackdrop = new FlxBackdrop(Paths.image(PATH + 'bg'), XY, 0, -130);
		bg.scale.set(2, 2);
		bg.scrollFactor.set();
		bg.velocity.x = -160;
		bg.antialiasing = ClientPrefs.data.antialiasing;
		add(bg);

		// "Cinematics (With HUD)": las dos franjas, fuera de la pantalla hasta que las pide; por detras de las flechas
		bars = [for (y in [-350, 720]) hudRect(-110, y, 1500, 350)];
		for (bar in bars) add(bar);
	}

	override function createPost()
	{
		var border:FlxSprite = new FlxSprite().loadGraphic(Paths.image(PATH + 'border'));
		border.cameras = [camOther];
		border.scrollFactor.set();
		border.antialiasing = ClientPrefs.data.antialiasing;
		add(border);

		black = hudRect(0, 0, FlxG.width, FlxG.height);
		black.visible = false;
		add(black);

		if (!ClientPrefs.data.middleScroll)
		{
			for (strum in play.playerStrums.members) strum.x -= 75;
			for (strum in play.opponentStrums.members) strum.x += 75;
		}
		show(false);
		camHUD.alpha = 0.0001;
	}

	function show(on:Bool)
		for (who in [dad, boyfriend]) if (who != null) who.alpha = on ? 1 : 0.01;

	override function update(elapsed:Float)
	{
		if (trail == null) return;
		trailTime += elapsed;
		trail.delay = trailTime >= 0.05 ? 0 : NEVER;
		if (trailTime >= 0.05) trailTime %= 0.05;
	}

	override function stepHit()
	{
		switch (curStep)
		{
			case 48: show(true);
			case 50: hud(1, 1, FlxEase.sineInOut);
			case 192:
				show(false);
				camGame.alpha = 0.01;
				hud(0, 0);
			case 196: camGame.alpha = 1;
			case 219:
				defaultCamZoom = 1;
				show(true);
			case 224: hud(1, 1);
			case 288: defaultCamZoom = 0.8;
			case END_STEP: black.visible = true;
		}
	}

	/** El HUD entero, a `alpha` en `time` segundos. */
	function hud(alpha:Float, time:Float, ?ease:EaseFunction)
	{
		FlxTween.cancelTweensOf(camHUD, ['alpha']);
		if (time <= 0) camHUD.alpha = alpha;
		else FlxTween.tween(camHUD, {alpha: alpha}, time / play.playbackRate, {ease: ease});
	}

	// ------------------------------------------------------------------ camara
	override function sectionHit()
		if (locked != null) look(locked);

	function look(target:String)
	{
		if (target == 'gf' && gf != null) play.moveCameraToGirlfriend();
		else play.moveCamera(target == 'dad');
	}

	override function goodNoteHit(note:Note) lean(note, true);

	override function opponentNoteHit(note:Note) lean(note, false);

	/** NoteMovement.lua: solo si la seccion es de quien canta, y se queda asomada hasta la siguiente nota. */
	function lean(note:Note, mine:Bool)
	{
		var section = PlayState.SONG.notes[curSection];
		if (locked != null || play.isCameraOnForcedPos || section == null || section.mustHitSection != mine) return;
		play.moveCamera(!mine);
		switch (note.noteData % 4)
		{
			case 0: play.camFollow.x -= LEAN;
			case 1: play.camFollow.y += LEAN;
			case 2: play.camFollow.y -= LEAN;
			case 3: play.camFollow.x += LEAN;
		}
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case '': // el suyo no tiene nombre
				if (value1 == 'set zoom' && flValue2 != null) camGame.zoom = flValue2;

			case 'cameraSetTarget':
				locked = value2 == 'true' ? value1 : null;
				look(value1);

			case 'Zoom Camera': // su Lua no lo anima nunca (el "or ''" es siempre cierto)
				if (flValue1 != null) defaultCamZoom = flValue1;

			case 'Hide Hud': hud(value1 == '1' ? 0 : 1, 0.5);

			case 'Flash':
				if (ClientPrefs.data.flashing) camOther.flash(FlxColor.WHITE, flValue1 == null ? 1 : flValue1, null, false);

			case 'Toggle_Trail':
				if (trail != null)
				{
					remove(trail);
					trail.destroy();
					trail = null;
				}
				if (flValue2 == null || flValue2 <= 0) return;
				// una copia cada 0,05 s, cinco como mucho; FlxTrail cuenta en fotogramas y aqui manda el reloj (update)
				trail = new FlxTrail(boyfriend, null, 4, NEVER, 0.6, 0.15);
				trailTime = 0;
				trail.blend = BlendMode.ADD;
				addBehindBF(trail);

			case 'Cinematics (With HUD)':
				if (flValue1 == null || flValue2 == null) return;
				for (i => bar in bars)
				{
					FlxTween.cancelTweensOf(bar, ['y']);
					FlxTween.tween(bar, {y: i == 0 ? -350 + flValue2 : 720 - flValue2}, Math.max(0.001, flValue1 / play.playbackRate),
						{ease: flValue2 > 0 ? FlxEase.quadOut : FlxEase.quadIn});
				}
		}
	}

	function hudRect(x:Float, y:Float, width:Int, height:Int):FlxSprite
	{
		var rect:FlxSprite = new FlxSprite(x, y).makeGraphic(1, 1, FlxColor.BLACK);
		rect.scale.set(width, height);
		rect.updateHitbox();
		rect.cameras = [camHUD];
		rect.scrollFactor.set();
		return rect;
	}
}
