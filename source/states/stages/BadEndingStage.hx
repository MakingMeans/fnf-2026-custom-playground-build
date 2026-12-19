package states.stages;

import flixel.addons.display.FlxBackdrop;
import openfl.filters.ShaderFilter;
import shaders.BadEndingStaticShader;
import objects.StrumNote;

/**
 * Doki Doki Takeover BAD ENDING (Psych Engine 0.5.1 modificado; su PlayState.hx del build de disco, 01/07/2022, commit
 * 15c19da de https://github.com/Team-TBD-Studio/Doki-Doki-Takeover-BAD-ENDING). Escenario "be-markov" (su `markov`):
 * Markov (tools/ports/ddto_bad_ending.py).
 *  - Fondos (case 'markov'): el cielo que se desliza (Sky de Monika grande), la sala del vacio a x1,3, el boceto animado
 *    encima (aparece poco a poco), el papel del poema y el armario de cerca. "BE Change Stagnant Stage" cambia entre
 *    ellos con su zoom (armario 1, sala 0,8, poema 0,9).
 *  - Sus eventos (el tercer valor del mod viene detras de una coma en el segundo): visibilidad de personajes y flechas,
 *    oscuridad sobre el juego, pantalla negra del principio, vineta, zoom con tween lineal, ojos de Markov (ventanas
 *    que se abren en el HUD) y el "Glitch Effect": su estatica (BadEndingStaticShader) en la camara del juego.
 *  - La estatica, como en su build: la primera vez sale entera y se desvanece en 0,5 s; despues queda transparente
 *    (staticAlpha no vuelve a 0) y los siguientes "Glitch Effect" no se ven. iTime nunca cambia.
 * Lo demas (camara, HUD, flechas) es el Psych de siempre, como en el mod.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class BadEndingStage extends BaseStage
{
	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var stageZoom:Float;
	var evilSpace:FlxBackdrop;
	var evilClubBG:BGSprite;
	var evilClubBGScribbly:BGSprite;
	var evilPoem:BGSprite;
	var closetCloseUp:BGSprite;
	var vignette:FlxSprite;
	var darkScreen:FlxSprite;
	var darkOverlay:FlxSprite;
	var staticShader:BadEndingStaticShader;
	var staticAlpha:Float;
	var zoomTween:FlxTween;

	override function create()
	{
		stageZoom = defaultCamZoom;
		staticAlpha = 0;
		if (!ClientPrefs.data.lowQuality)
		{
			evilSpace = new FlxBackdrop(Paths.image('badending/bigmonika/Sky'));
			evilSpace.scrollFactor.set(0.1, 0.1);
			evilSpace.velocity.set(-10, 0);
			evilSpace.antialiasing = ClientPrefs.data.antialiasing;
			add(evilSpace);
		}
		evilClubBG = new BGSprite('badending/bigmonika/BG', -220, -110, 1, 1);
		evilClubBG.setGraphicSize(Std.int(evilClubBG.width * 1.3));
		add(evilClubBG);
		evilClubBGScribbly = new BGSprite('badending/BGsketch', -220, -110, 1, 1, ['BGSketch'], true);
		evilClubBGScribbly.setGraphicSize(Std.int(evilClubBGScribbly.width * 1.3));
		evilClubBGScribbly.visible = false;
		evilClubBGScribbly.alpha = 0;
		add(evilClubBGScribbly);
		evilPoem = new BGSprite('badending/PaperBG', -220, -110, 1, 1, ['PaperBG'], true);
		evilPoem.setGraphicSize(Std.int(evilPoem.width * 1.3));
		evilPoem.visible = false;
		add(evilPoem);
		closetCloseUp = new BGSprite('badending/ClosetBG', -250, 0, 1, 1);
		closetCloseUp.setGraphicSize(Std.int(closetCloseUp.width * 0.85));
		closetCloseUp.updateHitbox();
		closetCloseUp.visible = false;
		add(closetCloseUp);

		// su estatica, en la camara del juego y apagada hasta el primer "Glitch Effect"
		if (!ClientPrefs.data.lowQuality && ClientPrefs.data.shaders)
		{
			staticShader = new BadEndingStaticShader();
			camGame.filters = [new ShaderFilter(staticShader)];
			camGame.filtersEnabled = false;
		}
	}

	override function createPost()
	{
		// la oscuridad sobre el juego (encima de los personajes), la vineta debajo del HUD y la pantalla negra encima
		darkOverlay = new FlxSprite(-FlxG.width * camGame.zoom, -FlxG.height * camGame.zoom).makeGraphic(FlxG.width * 3, FlxG.height * 3, FlxColor.BLACK);
		darkOverlay.alpha = 0.0001;
		darkOverlay.scrollFactor.set();
		add(darkOverlay);

		vignette = new FlxSprite().loadGraphic(Paths.image('badending/vignette'));
		vignette.scrollFactor.set();
		vignette.cameras = [camHUD];
		vignette.alpha = 0.00001;
		insert(members.indexOf(play.comboGroup), vignette);

		darkScreen = new FlxSprite().makeGraphic(FlxG.width * 2, FlxG.height * 2, FlxColor.BLACK);
		darkScreen.cameras = [camHUD];
		add(darkScreen);
	}

	override function updatePost(elapsed:Float)
	{
		if (staticShader != null) staticShader.alpha.value = [staticAlpha];
	}

	override function eventPushed(event:objects.Note.EventNote)
	{
		if (event.event == 'BE Eye Popup') Paths.getSparrowAtlas('badending/MarkovEyes');
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		// el tercer valor del mod va detras de la coma
		var parts:Array<String> = value2 == null ? [''] : value2.split(',');
		var v2:String = StringTools.trim(parts[0]);
		var v3:String = parts.length > 1 ? StringTools.trim(parts[1]) : '';
		switch (eventName)
		{
			case 'BE remove darkScreen':
				var time:Float = Std.parseFloat(value1);
				var alpha:Float = Std.parseFloat(v2);
				if (Math.isNaN(time) || time == 0) time = 0.0001;
				if (Math.isNaN(alpha) || alpha == 0) alpha = 0.0001;
				FlxTween.tween(darkScreen, {alpha: alpha}, time, {ease: FlxEase.linear});

			case 'BE Screen in Darkness':
				var alpha:Float = Std.parseFloat(value1);
				var time:Float = Std.parseFloat(v2);
				if (Math.isNaN(alpha) || alpha == 0) alpha = 0.0001;
				if (Math.isNaN(time) || time == 0) time = 0.0001;
				if (alpha >= 1) alpha = 1;
				FlxTween.cancelTweensOf(darkOverlay);
				FlxTween.tween(darkOverlay, {alpha: alpha}, time, {ease: FlxEase.linear});

			case 'BE Change Stagnant Stage':
				changeStage(value1, Std.parseFloat(v2));

			case 'BE Glitch Effect':
				var time:Float = Std.parseFloat(value1);
				if (Math.isNaN(time)) time = 0.5;
				if (!ClientPrefs.data.lowQuality) glitch(time, v2);

			case 'BE Character Visibility':
				var alpha:Float = Std.parseFloat(v2);
				var time:Float = Std.parseFloat(v3);
				if (Math.isNaN(alpha)) alpha = 1;
				else if (alpha == 0) alpha = 0.0001;
				if (Math.isNaN(time) || time == 0) time = 0.0001;
				if (v2 == 'true') alpha = 1;
				else if (v2 == 'false') alpha = 0.0001;
				var char:FlxSprite = switch (value1)
				{
					case 'gf' | 'girlfriend': gf;
					case 'dad' | 'opponent': dad;
					default: Std.parseInt(value1) == 1 ? dad : (Std.parseInt(value1) == 2 ? gf : boyfriend);
				}
				if (char != null)
				{
					FlxTween.cancelTweensOf(char);
					FlxTween.tween(char, {alpha: alpha}, time, {ease: FlxEase.circOut});
				}

			case 'BE Strumline Visibility':
				var alpha:Float = Std.parseFloat(v2);
				var time:Float = Std.parseFloat(v3);
				if (Math.isNaN(alpha)) alpha = 1;
				else if (alpha == 0) alpha = 0.0001;
				if (Math.isNaN(time) || time <= 0) time = 0.01;
				var strums:FlxTypedGroup<StrumNote> = play.playerStrums;
				if (value1 == 'dad' || value1 == 'opponent')
				{
					strums = play.opponentStrums;
					if (ClientPrefs.data.middleScroll) alpha *= 0.35;
				}
				for (strum in strums.members)
				{
					FlxTween.cancelTweensOf(strum);
					FlxTween.tween(strum, {alpha: alpha}, time, {ease: FlxEase.circOut});
				}

			case 'BE Change Camera Zoom':
				var zoom:Float = Std.parseFloat(value1);
				var time:Float = Std.parseFloat(v2);
				if (Math.isNaN(zoom)) zoom = stageZoom;
				if (Math.isNaN(time))
				{
					defaultCamZoom = zoom;
					if (v2 == 'true') camGame.zoom = zoom;
				}
				else
				{
					// Actuate lineal del mod: al acabar, ese es el zoom de reposo
					if (zoomTween != null) zoomTween.cancel();
					zoomTween = FlxTween.tween(camGame, {zoom: zoom}, Math.max(time, 0.0001), {
						ease: FlxEase.linear,
						onComplete: function(_) defaultCamZoom = zoom
					});
				}

			case 'BE Add/Remove Vignette':
				var alpha:Float = Std.parseFloat(value1);
				var time:Float = Std.parseFloat(v2);
				FlxTween.cancelTweensOf(vignette);
				if (Math.isNaN(alpha)) alpha = 0;
				if (Math.isNaN(time) || time == 0) time = 0.0001;
				FlxTween.tween(vignette, {alpha: alpha}, time, {ease: FlxEase.linear});

			case 'BE Eye Popup':
				var eye = new FlxSprite(Std.parseFloat(value1), Std.parseFloat(v2));
				eye.frames = Paths.getSparrowAtlas('badending/MarkovEyes');
				eye.animation.addByPrefix('idle', 'MarkovWindow', 24, false);
				eye.animation.play('idle');
				eye.antialiasing = ClientPrefs.data.antialiasing;
				eye.scrollFactor.set();
				eye.cameras = [camHUD];
				add(eye);
				new FlxTimer().start(4.61, function(_)
				{
					FlxG.state.remove(eye, true);
					eye.destroy();
				});
		}
	}

	/** "Change Stagnant Stage" de su PlayState (solo los fondos que tiene el escenario markov). */
	function changeStage(which:String, scribbleTime:Float)
	{
		defaultCamZoom = stageZoom;
		camGame.zoom = stageZoom;
		evilClubBG.visible = false;
		evilClubBGScribbly.visible = false;
		evilPoem.visible = false;
		play.isCameraOnForcedPos = false;
		closetCloseUp.visible = false;
		evilClubBGScribbly.alpha = 0.0001;
		switch (which)
		{
			case 'evil':
				setZoom(0.8);
				if (evilSpace != null) evilSpace.visible = true;
				evilClubBG.visible = true;
				evilClubBGScribbly.visible = true;
			case 'poem':
				setZoom(0.9);
				evilPoem.visible = true;
			case 'closet':
				setZoom(1.0);
				closetCloseUp.visible = true;
			case 'void' | 'redstatic':
				setZoom(0.9);
		}
		if (!Math.isNaN(scribbleTime) && scribbleTime > 0)
			FlxTween.tween(evilClubBGScribbly, {alpha: 1}, scribbleTime, {ease: FlxEase.sineIn});
	}

	function setZoom(zoom:Float)
	{
		defaultCamZoom = zoom;
		camGame.zoom = zoom;
	}

	/** funnyGlitch de su PlayState: la estatica encendida `time` segundos, su alpha hacia 1 en 0,5 s y un sonido. */
	function glitch(time:Float, sound:String)
	{
		if (time <= 0) return;
		if (staticShader != null)
		{
			camGame.filtersEnabled = true;
			FlxTween.num(staticAlpha, 1, 0.5, {ease: FlxEase.circOut}, function(v:Float) staticAlpha = v);
			new FlxTimer().start(time, function(_) camGame.filtersEnabled = false);
		}
		if (sound != null && sound.length > 0) FlxG.sound.play(Paths.sound(sound));
	}

	override function destroy()
	{
		if (zoomTween != null) zoomTween.cancel();
		camGame.filters = null;
		camGame.filtersEnabled = true;
		super.destroy();
	}
}
