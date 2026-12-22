package states.stages;

import backend.ArrowMods;
import states.stages.objects.CamSway;
import states.stages.objects.PulseVignette;
import states.stages.objects.ScreenFx;

/**
 * Base de los efectos "al nivel de Red Terror" de las canciones de Funky Murder Night que no son Red Terror (Mortal Dash y Space Girl; 22/12/2026,
 * punto 12 y 14 de PLAN_CORRECCIONES_W1_W3.md, respuesta P7). Hereda de FunkyMurderStage todo lo del mod (camara de Codename, eventos,
 * `noHeal`, notas largas que congelan) y, con una tabla de partes por pasos que rellena cada cancion (`parts`, `hits`, `buildMods`):
 *  - Camara: golpe de zoom cada `pulse` pasos, inclinacion que cambia de lado en cada pulso, balanceo del punto de vista (`CamSway`), respiracion lenta
 *    del zoom, aberracion cromatica y cortes de imagen (`ScreenFx`) en los compases fuertes y en los golpes del chart (`hits`).
 *  - Una viñeta de color que late con el bombo y, en las partes con `scan`, una barra de luz que baja por la pantalla ("escaner de dron"); y rayas de
 *    "velocidad de la luz" (`streak`, 0 a 1) que salen del centro. Todo en una camara entre el juego y el HUD: no tapa las flechas ni las notas.
 *  - Flechas: la tabla de `buildMods` (espirales, ondas, cambios de sitio, giros), con `ArrowMods`: el estilo del `modManager` de Mew4Mew. Con la carta
 *    morada, quietas.
 * La tabla `parts` es de cada cancion (en pasos de la cancion) y `parts[0].from` es 0. Ojo: nada de campos con valor inicial (create() se llama
 * desde el constructor de BaseStage).
 */
@:access(states.PlayState)
class DroneFxStage extends FunkyMurderStage
{
	var parts:Array<FxPart>;
	/** Pasos de los golpes de camara del chart que llevan ademas un corte de imagen y un pulso de la viñeta. */
	var hits:Array<Int>;
	var vignetteCold:FlxColor;
	var vignetteHot:FlxColor;
	var scanColor:FlxColor;
	var streakColor:FlxColor;

	var part:FxPart;
	var fx:ScreenFx;
	var sway:CamSway;
	var mods:ArrowMods;
	var vignette:PulseVignette;
	var scanLine:FlxSprite;
	var scanT:Float;
	var streaks:Array<FlxSprite>;
	var streakR:Array<Float>;
	var streakA:Array<Float>;
	var streakAmount:Float;
	var tilt:Float;
	var tiltTarget:Float;
	var swayAmount:Float;
	var breath:Float;

	override function create()
	{
		super.create();
		parts = [];
		hits = [];
		vignetteCold = 0xFF180600;
		vignetteHot = 0xFFFF5A10;
		scanColor = 0xFFFFB070;
		streakColor = 0xFFFFFFFF;
		tilt = tiltTarget = swayAmount = breath = streakAmount = 0;
		scanT = -1;
		streaks = [];
		streakR = [];
		streakA = [];
	}

	override function createPost()
	{
		super.createPost();
		part = parts[0];
		fx = new ScreenFx(play, [camGame]);
		sway = new CamSway();
		if (cinematicCam == null) createBars();
		vignette = new PulseVignette(cinematicCam);
		vignette.cold = vignetteCold;
		vignette.hot = vignetteHot;
		add(vignette);
		scanLine = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		scanLine.scale.set(FlxG.width, 3);
		scanLine.updateHitbox();
		scanLine.color = scanColor;
		scanLine.alpha = 0;
		scanLine.scrollFactor.set();
		scanLine.cameras = [cinematicCam];
		add(scanLine);
		if (!ClientPrefs.data.lowQuality)
			for (i in 0...28)
			{
				var streak:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
				streak.color = streakColor;
				streak.scrollFactor.set();
				streak.cameras = [cinematicCam];
				streak.alpha = 0;
				add(streak);
				streaks.push(streak);
				streakR.push(FlxG.random.float(30, 700));
				streakA.push(FlxG.random.float(0, Math.PI * 2));
			}
		mods = new ArrowMods(play);
		mods.start(true);
		buildMods();
	}

	/** La tabla de pasos de las flechas de la cancion (`mods.set`, `mods.ease`, `mods.pulse`). */
	function buildMods() {}

	// ------------------------------------------------------------------ la camara (por pasos)
	override function stepHit()
	{
		super.stepHit();
		if (fx == null) return;
		while (partIndex() + 1 < parts.length && curStep >= parts[partIndex() + 1].from) part = parts[partIndex() + 1];
		if (hits.contains(curStep))
		{
			fx.glitch(0.1, 0.14);
			fx.chromatic(0.5);
			vignette.pulse(1);
		}
		if (part.cut > 0 && curStep % part.cut == 0) fx.glitch(part.chrom > 0.2 ? 0.1 : 0.05, 0.14);
		if (part.pulse > 0 && curStep % part.pulse == 0)
		{
			var strong:Bool = curStep % (part.pulse * 2) == 0;
			punch(strong ? part.punch : part.punch * 0.6);
			vignette.pulse(strong ? 0.6 : 0.3);
			if (curStep % 16 == 0) fx.chromatic(0.3 + part.chrom);
		}
		if (part.scan == true && curStep % 32 == 0) scanT = 0;
	}

	inline function partIndex():Int
		return parts.indexOf(part);

	function punch(amount:Float)
	{
		if (!ClientPrefs.data.camZooms || camGame.zoom >= maxBopZoom) return;
		camGame.zoom += amount;
		camHUD.zoom += amount * 0.8;
	}

	override function beatHit()
	{
		super.beatHit();
		if (part == null) return;
		tiltTarget = part.tilt == 0 || !ClientPrefs.data.camZooms ? 0 : (curBeat % 2 == 0 ? 1 : -1) * part.tilt;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (mods != null) mods.update(elapsed);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		if (fx == null || play.paused) return;
		var t:Float = Conductor.songPosition / 1000;
		tilt += (tiltTarget - tilt) * Math.min(1, elapsed * 7);
		camGame.angle = Math.abs(tilt) < 0.01 ? 0 : tilt;
		swayAmount += (part.sway - swayAmount) * Math.min(1, elapsed * 2.5);
		sway.x = swayAmount * Math.sin(t * 1.1);
		sway.y = swayAmount * 0.6 * Math.cos(t * 1.7);
		breath += (part.breath - breath) * Math.min(1, elapsed * 1.5);
		sway.zoom = breath * Math.sin(t * 0.9);
		sway.applyZoom(play);
		sway.apply(camFollow);
		if (part.chrom > 0) fx.chromatic(part.chrom);
		fx.update(elapsed);
		vignette.restAlpha = part.vig;
		vignette.tick(elapsed);
		updateScan(elapsed);
		updateStreaks(elapsed);
	}

	/** La barra de luz baja por la pantalla en dos compases. */
	function updateScan(elapsed:Float)
	{
		if (scanT < 0)
		{
			scanLine.alpha = 0;
			return;
		}
		scanT += elapsed / (Conductor.stepCrochet * 32 / 1000);
		if (scanT >= 1)
		{
			scanT = -1;
			return;
		}
		scanLine.y = -3 + scanT * (FlxG.height + 6);
		scanLine.alpha = 0.18 * Math.sin(scanT * Math.PI);
	}

	/** Rayas que salen del centro y crecen al alejarse (velocidad de la luz); la cantidad visible la marca `streak` de la parte. */
	function updateStreaks(elapsed:Float)
	{
		var want:Float = part.streak == null ? 0 : part.streak;
		streakAmount += (want - streakAmount) * Math.min(1, elapsed * 2);
		var cx:Float = FlxG.width / 2;
		var cy:Float = FlxG.height / 2;
		for (i => spr in streaks)
		{
			if (streakAmount < 0.02)
			{
				spr.visible = false;
				continue;
			}
			var r:Float = streakR[i] * (1 + elapsed * (1.5 + streakAmount * 2.5)) + elapsed * 160 * streakAmount;
			if (r > 780)
			{
				r = FlxG.random.float(30, 90);
				streakA[i] = FlxG.random.float(0, Math.PI * 2);
			}
			streakR[i] = r;
			var len:Float = 6 + r * 0.22;
			spr.visible = i < Std.int(streaks.length * streakAmount);
			spr.scale.set(len, 2);
			spr.updateHitbox();
			spr.angle = streakA[i] * 180 / Math.PI;
			spr.x = cx + Math.cos(streakA[i]) * r - len / 2;
			spr.y = cy + Math.sin(streakA[i]) * r - 1;
			spr.alpha = 0.5 * Math.min(1, r / 260) * (1 - Math.max(0, r - 600) / 180);
		}
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (Std.isOfType(SubState, substates.GameOverSubstate) && fx != null) fx.clear();
	}

	override function destroy()
	{
		if (mods != null) mods.stop();
		super.destroy();
	}
}

typedef FxPart =
{
	var from:Int;
	var pulse:Int;
	var punch:Float;
	var tilt:Float;
	var sway:Float;
	var breath:Float;
	var chrom:Float;
	var cut:Int;
	var vig:Float;
	@:optional var scan:Bool;
	@:optional var streak:Float;
}
