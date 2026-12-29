package states.stages;

import flixel.tweens.FlxEase.EaseFunction;
import objects.Note;

/**
 * Pibby: Apocalypse, Suffering Siblings V3 (escenario `lab5`, tools/ports/pibby.py). Comparte con Suffering Siblings casi
 * todos sus Lua (los globales, Apocalypse shader, Jake, add2Icon, camMovement, couldown, healtbar y fonts son los mismos
 * o casi), que hace PibbyStage. Aqui va lo suyo:
 *  - stages/lab5.lua: el laboratorio con la luz, la oscuridad y la bombilla que parpadean y se balancean, y las luces
 *    de badapplelol.
 *  - events.lua y script.lua: aqui van en onUpdatePost, despues de camMovement, asi que mandan sobre la camara: "mid"
 *    (encuadre fijo en 1850,1150 con zoom 0,7), el "cmon" de Pibby y los cortes rapidos ("op"). Lo que tocan de
 *    blackOther, blackGame y las franjas cinematicBorder no existe en esta cancion: no hacia nada.
 *  - FLASHBACKS.lua: 19 recuerdos detras de Finn y BF entre los pasos 1600 y 1800, y el negro de los pasos 4632-4660.
 *  - effect.lua: el rojo y la cara de los pasos 4658-4770; test shoot.lua: los focos y sombras de las partes oscuras;
 *    scorefont.lua: el correo del principio y cuando se esconde el HUD.
 *  - eventos (con "Pibby " delante): chat (la letra), Flashing Camera, Bitto's zoom event, Set Cam Zoom, Better
 *    Cinematics (en el mod, sin StrumY, solo movia las franjas: el resto daba error), WhiteFlash, BlackFlash y
 *    badapplelol. Bopping_Beats no tenia script.
 */
@:access(states.PlayState)
class PibbyV3Stage extends PibbyStage
{
	var bg:FlxSprite;
	var dark:FlxSprite;
	var light:FlxSprite;
	var bulb:FlxSprite;
	var lights:FlxSprite;
	var flashbacks:Array<FlxSprite>;
	var flash132:FlxSprite;
	var blackFlash:FlxSprite;
	var whiteFlash:FlxSprite;
	var whiteBg:FlxSprite;
	var cineUpper:FlxSprite;
	var cineLower:FlxSprite;
	var hudFlash:FlxSprite;
	var chatText:FlxText;
	var chatTimer:FlxTimer;
	var mails:FlxSprite;
	var redEffect:FlxSprite;
	var head:FlxSprite;
	var blckc:FlxSprite;
	var flfl:FlxSprite;
	var lightDark:FlxSprite;
	var lightDarkOpp:FlxSprite;
	var lightDarkBf:FlxSprite;
	var blackkk:FlxSprite;
	var blackkkk:FlxSprite;
	var blackkkHit:FlxTween;
	var cmon:Bool;
	var op:Int;
	var zoomTweenV3:FlxTween;
	var lastStep:Int;

	override function create()
	{
		substates.GameOverSubstate.custom = new states.stages.objects.PibbyGameOver();
		initState();
		// BF, como en los videos de la V3 (con lo de camMovement.lua salia mas arriba y a la izquierda); el rival, lo del mod (initState)
		camBf.set(-243, -15);
		mid = true;
		cmon = false;
		op = 0;
		lastStep = -1;
		replaySteps = true;

		// stages/lab5.lua
		bg = labSprite('bg', 500, 400, 3);
		add(bg);
		dark = labSprite('dark', 500, -450, 6);
		light = labSprite('light', 500, -450, 6);
		bulb = labSprite('bulb', 500, -550, 6);
		lights = labSprite('lights', -500, -500, 6);
		lights.visible = false;
		for (spr in [bulb, lights, light])
			FlxTween.tween(spr, {alpha: FlxG.random.int(2, 8) / 10}, 0.25, {onComplete: function(_) flicker(spr, true)});
	}

	function labSprite(name:String, x:Float, y:Float, scale:Float, ?updateBox:Bool = true):FlxSprite
	{
		var spr = new FlxSprite(x, y).loadGraphic(Paths.image('pibby/v3/' + name));
		spr.scale.set(scale, scale);
		if (updateBox) spr.updateHitbox();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	function blackSprite(w:Int, h:Int, scale:Float, color:FlxColor):FlxSprite
	{
		var spr = new FlxSprite().makeGraphic(w, h, color);
		spr.scrollFactor.set();
		spr.scale.set(scale, scale);
		return spr;
	}

	/**
	 * stages/lab5.lua: cada tween de opacidad lanza el otro al acabar (su "Alpha2" y su "Alpha"): bombilla 1 y 0,4, luz
	 * 0,3 y 1, luces 1 y 0,4, medio segundo con bounceInOut; entre los pasos 4658 y 4900, la bombilla (0,6 y 0, 0,1 s) y
	 * la luz (0,3 y 0,7, 0,2 s) van mas deprisa.
	 */
	function flicker(spr:FlxSprite, second:Bool)
	{
		var fast:Bool = curStep > 4657 && curStep < 4901;
		var alpha:Float = 0;
		var time:Float = 0.5;
		if (spr == bulb)
		{
			alpha = fast ? (second ? 0.6 : 0) : (second ? 1 : 0.4);
			if (fast) time = 0.1;
		}
		else if (spr == light)
		{
			alpha = fast ? (second ? 0.3 : 0.7) : (second ? 0.3 : 1);
			if (fast) time = 0.2;
		}
		else alpha = second ? 1 : 0.4;
		FlxTween.tween(spr, {alpha: alpha}, time, {ease: FlxEase.bounceInOut, onComplete: function(_) flicker(spr, !second)});
	}

	override function createPost()
	{
		keepSwords();
		preloadIntro();
		play.addCharacterToList('pibby-bf-scared', 0);
		dad.cameraPosition = [dad.cameraPosition[0], dad.cameraPosition[1] - 65]; // el primer Finn: en los videos, la camara va algo mas alta

		// delante de los personajes: lab5.lua y test shoot.lua
		for (spr in [dark, light, bulb, lights]) add(spr);
		lightDark = labSprite('blacklightdark', 700, 400, 6);
		lightDarkOpp = labSprite('blacklightdarkopp', 900, 400, 6);
		lightDarkBf = labSprite('blacklightdarkbf', 600, 400, 6);
		blackkk = labSprite('blackkk', 500, 400, 6);
		blackkkk = labSprite('blackkk', 500, 400, 6);
		for (spr in [lightDark, lightDarkOpp, lightDarkBf, blackkk, blackkkk]) add(spr);
		lightDark.visible = blackkk.visible = blackkkk.visible = false;
		lightDarkOpp.visible = lightDarkBf.visible = false;
		lightDarkOpp.alpha = 0;
		FlxTween.tween(blackkk, {alpha: 0.9}, 1, {onComplete: blackkkLoop});
		FlxTween.tween(blackkkk, {alpha: FlxG.random.int(2, 8) / 10}, 0.25, {onComplete: function(_) blackkkkLoop(true)});

		// effect.lua y BlackFlash: el negro de encima del juego (visible en la cuenta atras)
		blackFlash = blackSprite(1280, 720, 2, FlxColor.BLACK);
		add(blackFlash);

		// FLASHBACKS.lua: detras de Finn y BF (setObjectOrder 2-21: justo despues de la GF), y su negro
		flashbacks = [];
		for (i in 1...20)
		{
			var x:Float = (i == 9 || i == 11 || i >= 13 && i <= 16) ? 1300 : 1400;
			var spr = labSprite('f' + i, x, 800, i == 9 ? 8 : 6.8, false);
			spr.visible = false;
			flashbacks.push(spr);
			insert(members.indexOf(dadGroup), spr);
		}
		flash132 = blackSprite(1280, 720, 7, FlxColor.BLACK);
		flash132.alpha = 0;
		insert(members.indexOf(dadGroup), flash132);

		// Jake.lua (V3): a la derecha de Finn
		makeJake('pibby-jake-v3', dad.x + 125, dad.y);

		// badapplelol.lua: el blanco, detras de todos los personajes
		whiteBg = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		whiteBg.scale.set(7680, 4320);
		whiteBg.updateHitbox();
		whiteBg.scrollFactor.set();
		whiteBg.screenCenter();
		whiteBg.alpha = 0;
		insert(lowestCharIndex(), whiteBg);

		// Better Cinematics.lua: franjas en el HUD, detras de lo demas
		cineUpper = new FlxSprite(-110, -350).makeGraphic(1500, 350, FlxColor.BLACK);
		cineLower = new FlxSprite(-110, 720).makeGraphic(1500, 350, FlxColor.BLACK);
		for (bar in [cineUpper, cineLower])
		{
			bar.cameras = [camHUD];
			insert(lowestCharIndex(), bar);
		}

		// en el orden en que se cargaban sus scripts: el logo (global), los iconos (add2Icon), la cuenta atras
		// (couldown), el rojo y la cara (effect), el correo (scorefont) y los negros (test shoot), que tapan el logo
		makeLogo();
		setupHud();
		makeCountdown();
		redEffect = labSprite('redeffect', 0, 0, 3);
		redEffect.cameras = [camHUD];
		redEffect.visible = false;
		add(redEffect);
		FlxTween.tween(redEffect, {alpha: FlxG.random.int(2, 8) / 10}, 0.25, {onComplete: function(_) redLoop(true)});
		// (su "dont miss" es una imagen vacia de 1x1: no se ve)
		head = labSprite('head', 150, 150, 2);
		head.cameras = [camHUD];
		head.alpha = 0;
		add(head);
		mails = labSprite('mails', 275, 100, 1.4);
		mails.cameras = [camHUD];
		mails.alpha = 0;
		add(mails);
		blckc = blackSprite(1280, 720, 2, FlxColor.BLACK);
		flfl = blackSprite(1280, 720, 2, FlxColor.BLACK);
		for (spr in [blckc, flfl])
		{
			spr.cameras = [camOther];
			spr.visible = false;
			add(spr);
		}
		// chat.lua: la letra (Finn: Thunderman), que el evento creaba encima de todo
		chatText = new FlxText(-350, 500, 1800, '', 60);
		chatText.setFormat(Paths.font('pibby-thunderman.ttf'), 60, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		chatText.cameras = [camOther];
		add(chatText);

		setupNotes();
		setupShaders();
		introCharacters();

		// script.lua: "mid" desde el principio
		play.isCameraOnForcedPos = true;
		camFollow.setPosition(1850, 1150);
	}

	function lowestCharIndex():Int
	{
		var low:Int = members.length;
		for (group in [gfGroup, dadGroup, boyfriendGroup])
		{
			var i:Int = members.indexOf(group);
			if (i >= 0 && i < low) low = i;
		}
		return low;
	}

	/**
	 * test shoot.lua: la sombra vuelve a 0,9 una y otra vez (0,5 s) y cada nota acertada la lleva a 0 en 0,2 s con otro
	 * tween que, mientras dura, puede con el primero (al acabar, la sombra vuelve de golpe).
	 */
	function blackkkLoop(_)
		FlxTween.tween(blackkk, {alpha: 0.9}, 0.5, {onComplete: blackkkLoop});

	/** test shoot.lua: la sombra parpadea entre 0 (0,1 s) y 0,6 (0,2 s); entre los pasos 4769 y 4803, cada 0,04 s. */
	function blackkkkLoop(second:Bool)
	{
		var fast:Bool = curStep > 4768 && curStep < 4804;
		FlxTween.tween(blackkkk, {alpha: second ? 0 : 0.6}, fast ? 0.04 : (second ? 0.1 : 0.2),
			{ease: FlxEase.bounceInOut, onComplete: function(_) blackkkkLoop(!second)});
	}

	/** effect.lua: el rojo entre 1 y 0,4. */
	function redLoop(second:Bool)
		FlxTween.tween(redEffect, {alpha: second ? 1 : 0.4}, 0.5, {ease: FlxEase.bounceInOut, onComplete: function(_) redLoop(!second)});

	override function startSong()
	{
		countdownEnd();
		songStartCommon();
		hudFade(0, 0.0001, 0.0001);
	}

	override function updateIcons()
	{
		super.updateIcons();
		// add2Icon.lua (V3): con poca vida tambien se esconde la Pibby normal
		if (play.health < 0.4) iconPibby.visible = false;
	}

	// ------------------------------------------------------------------ notas
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		// test shoot.lua: la sombra se va con cada nota y las balas dan un destello
		if (blackkkHit != null) blackkkHit.cancel();
		blackkkHit = FlxTween.tween(blackkk, {alpha: 0}, 0.2);
		if (note.noteType == 'Attack Note') whiteFlashEvent(0.05, 0.9);
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Pibby chat':
				chatText.alpha = 1;
				chatText.text = value2.toUpperCase();
				var color:Null<FlxColor> = FlxColor.fromString('#' + value1);
				if (color != null) chatText.color = color;
				if (chatTimer != null) chatTimer.cancel();
				chatTimer = new FlxTimer().start(1.2, function(_) chatText.alpha = 0);
			case 'Pibby Flashing Camera':
				var color:Null<FlxColor> = FlxColor.fromString('#' + value1);
				flashingCamera(color != null ? color : FlxColor.WHITE, flValue2 != null ? flValue2 : 1);
			case 'Pibby Bitto Zoom':
				if (value1 == 'regular')
				{
					if (flValue2 != null) defaultCamZoom = flValue2;
				}
				else if (value1 == 'custom')
				{
					var parts = value2.split(',');
					var zoom = Std.parseFloat(parts[0]);
					var time = Std.parseFloat(parts[1]);
					if (Math.isNaN(zoom) || Math.isNaN(time)) return;
					zoomTo(zoom, time, psychlua.LuaUtils.getTweenEaseByString(parts.length > 2 ? parts[2] : 'linear'));
				}
			case 'Pibby Set Cam Zoom':
				if (flValue1 == null) return; // su "Set Cam Zoom" vacio dejaba el zoom sin numero un instante
				if (value2 == null || value2 == '') defaultCamZoom = flValue1;
				else zoomTo(flValue1, flValue2 != null ? flValue2 : 0, FlxEase.sineInOut);
			case 'Pibby Better Cinematics':
				var speed:Float = flValue1 != null ? flValue1 : 0;
				var dist:Float = flValue2 != null ? flValue2 : 0;
				FlxTween.cancelTweensOf(cineUpper);
				FlxTween.cancelTweensOf(cineLower);
				FlxTween.tween(cineUpper, {y: -350 + Math.max(dist, 0)}, Math.max(speed, 0.0001), {ease: dist > 0 ? FlxEase.quadOut : FlxEase.quadIn});
				FlxTween.tween(cineLower, {y: 720 - Math.max(dist, 0)}, Math.max(speed, 0.0001), {ease: dist > 0 ? FlxEase.quadOut : FlxEase.quadIn});
			case 'Pibby WhiteFlash':
				var parts = value2.split(',');
				var from = Std.parseFloat(parts[0]);
				var to = parts.length > 1 ? Std.parseFloat(parts[1]) : 0; // sin segundo valor, el tween iba a 0
				whiteFlashEvent(flValue1 != null ? flValue1 : 1, Math.isNaN(from) ? 1 : from, Math.isNaN(to) ? 0 : to);
			case 'Pibby BlackFlash':
				FlxTween.cancelTweensOf(blackFlash);
				blackFlash.scale.set(4, 4);
				blackFlash.alpha = flValue2 != null ? flValue2 : 1;
				FlxTween.tween(blackFlash, {alpha: 0}, Math.max(flValue1 != null ? flValue1 : 0, 0.0001));
			case 'Pibby badapplelol':
				var time:Float = (flValue2 != null && !Math.isNaN(flValue2)) ? flValue2 : 0.001;
				var on:Bool = value1.toLowerCase() == 'a';
				if (!on && value1.toLowerCase() != 'b') return;
				FlxTween.cancelTweensOf(whiteBg);
				FlxTween.tween(whiteBg, {alpha: on ? 1 : 0}, Math.max(time, 0.0001));
				for (char in [boyfriend, dad, gf, jake]) tweenColor(char, on ? FlxColor.BLACK : FlxColor.WHITE, time);
				bulb.visible = dark.visible = light.visible = !on;
				lights.visible = on;
		}
	}

	function zoomTo(zoom:Float, time:Float, ease:EaseFunction)
	{
		if (zoomTweenV3 != null) zoomTweenV3.cancel();
		zoomTweenV3 = FlxTween.tween(camGame, {zoom: zoom}, Math.max(time, 0.0001), {ease: ease, onComplete: function(_) defaultCamZoom = camGame.zoom});
	}

	/** Flashing Camera.lua: a los 0,01 s, un color a 0,7 en el HUD (detras de lo demas) que se va en v2 - 0,1 s. */
	function flashingCamera(color:FlxColor, time:Float)
	{
		if (!ClientPrefs.data.flashing) return;
		if (hudFlash != null)
		{
			FlxTween.cancelTweensOf(hudFlash);
			remove(hudFlash, true);
			hudFlash.destroy();
		}
		var spr = new FlxSprite().makeGraphic(1350, 750, color);
		spr.cameras = [camHUD];
		spr.alpha = 0;
		insert(lowestCharIndex(), spr);
		hudFlash = spr;
		new FlxTimer().start(0.01, function(_)
		{
			if (hudFlash != spr) return;
			spr.alpha = 0.7;
			FlxTween.tween(spr, {alpha: 0}, Math.max(time - 0.1, 0.0001));
		});
	}

	/** WhiteFlash.lua: blanco a x3 encima del juego, de una opacidad a otra en v1 segundos. */
	function whiteFlashEvent(time:Float, from:Float, ?to:Float = 0)
	{
		if (!ClientPrefs.data.flashing) return;
		if (whiteFlash == null) whiteFlash = blackSprite(1280, 720, 3, FlxColor.WHITE);
		else remove(whiteFlash, true);
		add(whiteFlash);
		FlxTween.cancelTweensOf(whiteFlash);
		whiteFlash.alpha = from;
		FlxTween.tween(whiteFlash, {alpha: to}, Math.max(time, 0.0001));
	}

	/** scorefont.lua: el HUD (flechas, iconos y puntuacion) aparece o se va. */
	function hudFade(alpha:Float, time:Float, strumTime:Float)
	{
		for (strum in play.strumLineNotes.members) fade(strum, alpha, strumTime);
		for (obj in hudObjects()) fade(obj, alpha, time);
	}

	/** Lo que scorefont.lua esconde ademas de las flechas: iconos, puntuacion y la barra de iconos (healthBarScript). */
	inline function hudObjects():Array<FlxSprite>
		return [play.iconP1, play.iconP2, iconPibby, iconPibbyLose, iconJake, iconJakeLose, play.scoreTxt, iconBar];

	function fade(obj:FlxSprite, alpha:Float, time:Float)
	{
		if (obj == null) return;
		FlxTween.cancelTweensOf(obj, ['alpha']);
		if (time <= 0.0001) obj.alpha = alpha;
		else FlxTween.tween(obj, {alpha: alpha}, time);
	}

	function setLab(on:Bool)
		for (spr in [bg, dark, light, bulb]) spr.visible = on;

	function setAlphaNow(obj:FlxSprite, alpha:Float)
	{
		if (obj == null) return;
		FlxTween.cancelTweensOf(obj, ['alpha']);
		obj.alpha = alpha;
	}

	function flashCam(cam:FlxCamera, time:Float)
		if (ClientPrefs.data.flashing) cam.flash(FlxColor.WHITE, time, null, true);

	// ------------------------------------------------------------------ pasos y pulsos
	override function scriptStep()
	{
		var s:Int = curStep;
		if (s == lastStep) return;
		lastStep = s;
		v3Script(s);
		v3Events(s);
		v3Flashbacks(s);
		v3Shoot(s);
		v3Effect(s);
		v3Score(s);
	}

	/** script.lua: "mid" y los golpes de zoom por paso. */
	function v3Script(s:Int)
	{
		if (s == 128) mid = false;
		if (s == 2431) mid = false;
		if (s > 2080 && s < 2336) mid = true;
		if (s == 3294) mid = true;
		else if (s == 5375) mid = false;
		if (s % 4 == 0 && ((s > 128 && s < 381) || (s > 1839 && s < 2089))) bump();
		if (s % 2 == 0 && ((s > 700 && s < 720) || (s > 1776 && s < 1794))) addZoom(0.03, 0.06);
		if ((s > 720 && s < 748) || (s > 1794 && s < 1821)) addZoom(0.03, 0.06);
		if (s == 128) defaultCamZoom = 1;
	}

	/** events.lua. */
	function v3Events(s:Int)
	{
		if (s < 3) defaultCamZoom = 0.6;
		if (s == 1728) flashCam(camOther, 1);
		if (s == 1612 || s == 2367) camHUD.alpha = 0;
		if (s == 1854 || s == 2431)
		{
			flashCam(camGame, 0.5);
			camHUD.alpha = 1;
		}
		if (s == 1830) FlxTween.tween(dad, {alpha: 1}, 1);
		if (s == 2374)
		{
			play.triggerEvent('Change Character', 'gf', 'pibby-pibby-angy', Conductor.songPosition);
			if (gf != null && gf.hasAnimation('cmon'))
			{
				gf.playAnim('cmon', true);
				gf.specialAnim = true;
			}
			cmon = true;
			new FlxTimer().start(3, function(_) cmon = false);
		}
		if (s == 1390 || s == 1396 || s == 1519 || s == 1525) op = 1;
		else if (s == 1393 || s == 1400 || s == 1522 || s == 1529) op = 2;
		else if (s == 1407 || s == 1535) op = 3;
		if (s == 3264)
		{
			for (obj in [dad, boyfriend, jake, gf]) setAlphaNow(obj, 0);
			setLab(false);
		}
		if (s == 3303)
		{
			setAlphaNow(dad, 0);
			setAlphaNow(boyfriend, 0);
			FlxTween.tween(dad, {alpha: 1}, 8);
			FlxTween.tween(jake, {alpha: 1}, 8);
			flashCam(camGame, 1);
		}
		if (s == 3479)
		{
			FlxTween.tween(boyfriend, {alpha: 1}, 4);
			if (gf != null) FlxTween.tween(gf, {alpha: 1}, 4);
		}
		if (s == 3623)
		{
			setAlphaNow(jake, 1);
			setAlphaNow(gf, 1);
			setLab(true);
			flashCam(camGame, 1);
		}
		if (s == 4652)
		{
			setAlphaNow(jake, 0);
			setAlphaNow(gf, 0);
			setLab(false);
		}
		if (s == 5312)
		{
			setAlphaNow(jake, 1);
			setAlphaNow(gf, 1);
			setLab(true);
			flashCam(camOther, 3);
		}
		if (s >= 5795)
		{
			camGame.alpha = 0;
			setAlphaNow(jake, 0);
			setAlphaNow(gf, 0);
			setLab(false);
		}
	}

	/** FLASHBACKS.lua: cada recuerdo sale y se va en 1 s (cubeOut); de 1764 a 1800 vuelven en otro orden. */
	function v3Flashbacks(s:Int)
	{
		var first = [1600 => 1, 1728 => 2, 1730 => 3, 1732 => 4, 1734 => 5, 1736 => 6, 1738 => 7, 1740 => 8, 1742 => 9,
			1744 => 10, 1746 => 11, 1748 => 12, 1750 => 13, 1752 => 14, 1754 => 15, 1756 => 16, 1758 => 17, 1760 => 18, 1762 => 19];
		var again = [1764 => 11, 1766 => 5, 1768 => 2, 1770 => 12, 1772 => 17, 1774 => 9, 1776 => 6, 1778 => 4, 1780 => 18,
			1782 => 16, 1784 => 10, 1786 => 2, 1788 => 8, 1790 => 19, 1792 => 13, 1794 => 3, 1796 => 4, 1798 => 1, 1800 => 7];
		var n:Null<Int> = first.get(s);
		if (n == null) n = again.get(s);
		if (n != null)
		{
			var spr = flashbacks[n - 1];
			spr.visible = true;
			FlxTween.cancelTweensOf(spr);
			spr.alpha = 1;
			// en el mod el tween se relanzaba cada fotograma del paso: empieza a irse al acabar el paso
			FlxTween.tween(spr, {alpha: 0}, 1, {ease: FlxEase.cubeOut, startDelay: Conductor.stepCrochet / 1000});
		}
		if (s == 4632)
		{
			FlxTween.tween(flash132, {alpha: 1}, 0.1);
			FlxTween.tween(boyfriend, {alpha: 1}, 0.1);
			if (gf != null) FlxTween.tween(gf, {alpha: 0}, 0.1);
			FlxTween.tween(jake, {alpha: 0}, 0.1);
		}
		if (s == 4660)
		{
			FlxTween.tween(flash132, {alpha: 0}, 0.1);
			FlxTween.tween(boyfriend, {alpha: 1}, 0.1);
		}
	}

	/** test shoot.lua. */
	function v3Shoot(s:Int)
	{
		// (su onStepHit los escondia de 4988 a 4992, pero su onUpdate los volvia a poner en el fotograma siguiente)
		lightDark.visible = blackkk.visible = s > 4927 && s < 5297;
		if (s > 4927 && s < 5297 && blackFlash.alpha > 0)
		{
			FlxTween.cancelTweensOf(blackFlash);
			FlxTween.tween(blackFlash, {alpha: 0}, 0.1);
		}
		if (s == 3264) blckc.visible = true;
		if (s == 3296)
		{
			lightDarkOpp.visible = true;
			FlxTween.tween(lightDarkOpp, {alpha: 1}, 0.5, {ease: FlxEase.cubeInOut});
			FlxTween.tween(blckc, {alpha: 0}, 1, {ease: FlxEase.cubeInOut});
		}
		if (s == 3480)
		{
			FlxTween.tween(lightDarkOpp, {alpha: 0}, 0.5, {ease: FlxEase.cubeInOut});
			lightDarkBf.visible = true;
			lightDarkBf.alpha = 0;
			FlxTween.tween(lightDarkBf, {alpha: 1}, 0.5, {ease: FlxEase.cubeInOut});
		}
		if (s == 3610) FlxTween.tween(lightDarkBf, {alpha: 0}, 0.5, {ease: FlxEase.cubeOut});
		if (s == 4901) FlxTween.tween(blackFlash, {alpha: 1}, 2);
		blackkkk.visible = s >= 4658 && s != 4900; // su onStepHit la vuelve a poner despues del 4900
		if (s == 5312) flfl.visible = true;
		if (s == 5440) flfl.visible = false;
		if (s == 5712)
		{
			flfl.visible = true;
			flfl.alpha = 0;
			FlxTween.tween(flfl, {alpha: 1}, 1, {ease: FlxEase.cubeIn});
		}
	}

	/** effect.lua: el rojo y la cara, y la velocidad de la camara. */
	function v3Effect(s:Int)
	{
		if (s == 4658)
		{
			redEffect.visible = true;
			FlxTween.tween(head, {alpha: 1}, 2.5);
		}
		if (s == 4770)
		{
			redEffect.visible = false;
			FlxTween.tween(head, {alpha: 0}, 2);
		}
		if (s == 4988) play.cameraSpeed = 7;
		if (s > 4991 && s < 5297) play.cameraSpeed = 2;
	}

	/** scorefont.lua: el correo y el HUD escondido. */
	function v3Score(s:Int)
	{
		if (s <= 9) hudFade(0, 0.0001, 0.0001);
		if (s == 3) FlxTween.tween(mails, {alpha: 1}, 2);
		if (s == 99) FlxTween.tween(mails, {alpha: 0}, 2);
		if (s == 128) hudFade(1, 0.1, 0.4);
		if (s == 1536) hudFade(0, 0.0001, 0.0001);
		// strumLineNotes: 0-3 son las del rival y 4-7 las del jugador. En el mod, en el 1848 vuelven solo las del jugador, en
		// el 1856 las del rival (con los iconos y la puntuacion), en el 4924 otra vez solo las del jugador (y los iconos) y
		// las del rival no vuelven hasta el 5312
		if (s == 1848) fadeStrums(4, 8, 1, 0.4);
		if (s == 1856)
		{
			fadeStrums(0, 4, 1, 0.0001);
			for (obj in hudObjects()) fade(obj, 1, 0.0001);
		}
		if (s == 4651) hudFade(0, 1, 1);
		if (s == 4924)
		{
			fadeStrums(4, 8, 1, 1);
			for (obj in hudObjects()) fade(obj, 1, 1);
		}
		if (s == 5312) fadeStrums(0, 4, 1, 1);
	}

	/** Las flechas de la `from` a la `to` (sin incluirla) de strumLineNotes. */
	function fadeStrums(from:Int, to:Int, alpha:Float, time:Float)
	{
		for (i in from...to)
		{
			var strum = play.strumLineNotes.members[i];
			if (strum != null) fade(strum, alpha, time);
		}
	}

	override function beatHit()
	{
		var b:Int = curBeat;
		// Jake.lua
		if (jakeHold < 0 && jake != null) jake.dance();
		// mechanicFinnHard.lua
		if (b % 2 == 0) onMissSword();
		// script.lua
		if ((b > 252 && b % 2 == 0 && b < 312) || (b > 523 && b % 2 == 0 && b < 585) || (b > 916 && b < 1172) || (b > 1248 && b < 1276)
			|| (b > 1280 && b < 1344))
			bump();
		if ((b > 126 && b < 175) || (b > 316 && b < 344) || (b > 428 && b < 444) || (b > 584 && b < 613) || (b > 192 && b < 256)
			|| (b > 352 && b < 384) || (b > 624 && b % 2 == 0 && b < 658))
			addZoom(0.03, 0.06);
		if ((b > 254 && b % 2 == 0 && b < 273) || (b > 96 && b % 2 == 0 && b < 128)) addZoom(0.04, 0.08);
	}

	// ------------------------------------------------------------------ cada fotograma
	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		// stages/lab5.lua: la luz se balancea
		light.angle = Math.sin((Conductor.songPosition / 500) * ((Conductor.bpm / 30) * 0.2)) * 5;
		dark.angle = bulb.angle = light.angle;
	}

	override function updateZoom()
	{
		// script.lua (onUpdate y onUpdatePost)
		if (mid) defaultCamZoom = 0.7;
	}

	/**
	 * La camara: camMovement.lua desde que empieza a seguir; despues, en el orden de sus onUpdatePost, events.lua (el
	 * "cmon" de Pibby y los cortes rapidos de "op") y script.lua ("mid"), que mandan sobre el.
	 */
	override function updateCamera()
	{
		if (startCam) camMovement();
		if (cmon) force(2000, 1100);
		switch (op)
		{
			case 1:
				play.cameraSpeed = 50;
				force(1650, 1020);
			case 2:
				play.cameraSpeed = 50;
				force(2150, 1200);
			case 3:
				play.cameraSpeed = 2;
		}
		if (mid) force(1850, 1150);
	}

	inline function force(x:Float, y:Float)
	{
		play.isCameraOnForcedPos = true;
		camFollow.setPosition(x, y);
	}
}
