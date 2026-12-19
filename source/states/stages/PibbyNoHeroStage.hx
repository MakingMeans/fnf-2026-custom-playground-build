package states.stages;

import objects.Note;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Pibby: Apocalypse, No Hero Remix (escenario `lab-nh`, tools/ports/pibby.py). Lo comun con Suffering Siblings (los
 * scripts globales, camMovement.lua, Apocalypse shader.lua, la vida que quita el rival, el glitch de las flechas y de
 * los iconos) lo hace PibbyStage; aqui va lo de esta cancion:
 *  - stages/lab-nh.lua: el fondo, el laboratorio de antes entre los pasos 464 y 592, la escena del principio (encima de
 *    todo, se quita en el paso 32), el azul de los pasos 848-880, las caidas del HUD y el fundido del final. Pone
 *    skipCountdown en onCreatePost, cuando la cuenta atras ya ha empezado: no la quitaba, asi que se queda (couldown.lua
 *    de la cancion: la de Pibby sobre negro, sin animar a nadie).
 *  - healtbar.lua y scoreMove.lua de la cancion: la barra de vida animada (40 niveles, cambia con cada nota) tenida del
 *    color de BF (GreenReplacementShader), el icono del rival a su izquierda y la puntuacion a la izquierda. Hud.lua:
 *    fuente Gumball.
 *  - cameratilt.lua: la camara se desplaza 10 px hacia la flecha (1,1 s) y vuelve al reposo; su giro lo pisa el de la
 *    base (PibbyStage.tiltCamera).
 *  - notas Glitch (las del jugador no se tocan: tocarlas quita 0,7), GlitchAltSing (el rival canta -alt) y Sword
 *    (esquivar; fallarla quita 3 de vida).
 *  - eventos: Cam Boom Speed, badapplelol (fondo blanco y siluetas), Cinematics (UnderLap) (franjas en el HUD que bajan
 *    las flechas y apagan el HUD), Flash Camera, Cinematics (franjas en su propia camara), CamaraZoom y CamaraZoom1, todos
 *    con "Pibby " delante. Los que en el mod no tenian script los quita el importador.
 */
@:access(states.PlayState)
class PibbyNoHeroStage extends PibbyStage
{
	var place:FlxSprite;
	var placeOg:FlxSprite;
	var whiteBg:FlxSprite;
	var cutscene:FlxSprite;
	var healthAnim:FlxSprite;
	var greenShader:ErrorHandledRuntimeShader;
	var flashSpr:FlxSprite;
	var camBars:FlxCamera;
	var upperBar:FlxSprite;
	var lowerBar:FlxSprite;
	var cineState:Int;
	var cineSpeed:Float;
	var lapUpper:FlxSprite;
	var lapLower:FlxSprite;
	var lapStrumY:Float;
	var boomSpeed:Float;
	var boomAmount:Float;
	var shiftX:FlxTween;
	var shiftY:FlxTween;
	var hudTween:FlxTween;
	var zoomTweenNH:FlxTween;

	override function create()
	{
		initState();
		cineState = 0;
		cineSpeed = 1;
		boomSpeed = 4;
		boomAmount = 1;
		lapStrumY = Math.NaN;

		// stages/lab-nh.lua
		place = new FlxSprite(-600, -300).loadGraphic(Paths.image('pibby/lab-nh/bgnoherofull'));
		place.scale.set(2, 2);
		place.updateHitbox();
		place.antialiasing = ClientPrefs.data.antialiasing;
		add(place);
		placeOg = new FlxSprite(-600, -300).loadGraphic(Paths.image('pibby/lab-nh/place'));
		placeOg.scale.set(2.5, 2.5);
		placeOg.updateHitbox();
		placeOg.antialiasing = ClientPrefs.data.antialiasing;
		placeOg.visible = false;
		add(placeOg);

		// Cinematics.lua (onCreate): sus franjas van en una camara entre la del juego y la del HUD
		camBars = new FlxCamera();
		camBars.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.remove(camHUD, false);
		FlxG.cameras.remove(camOther, false);
		FlxG.cameras.add(camBars, false);
		FlxG.cameras.add(camHUD, false);
		FlxG.cameras.add(camOther, false);
		upperBar = new FlxSprite(0, -120).makeGraphic(640, 100, FlxColor.BLACK);
		lowerBar = new FlxSprite(0, 720).makeGraphic(640, 120, FlxColor.BLACK);
		for (bar in [upperBar, lowerBar])
		{
			bar.scale.x = 3;
			bar.cameras = [camBars];
			add(bar);
		}
	}

	override function createPost()
	{
		// badapplelol.lua: el blanco, detras de los personajes
		var low:Int = lowestCharIndex();
		whiteBg = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		whiteBg.scale.set(7680, 4320); // su 3840x2160 a x2
		whiteBg.updateHitbox();
		whiteBg.scrollFactor.set();
		whiteBg.screenCenter();
		whiteBg.alpha = 0;
		insert(low, whiteBg);

		// Cinematics (UnderLap).lua: franjas en el HUD, detras de todo lo demas del HUD
		lapUpper = new FlxSprite(-110, -350).makeGraphic(1500, 350, FlxColor.BLACK);
		lapLower = new FlxSprite(-110, 720).makeGraphic(1500, 350, FlxColor.BLACK);
		for (bar in [lapUpper, lapLower])
		{
			bar.cameras = [camHUD];
			insert(lowestCharIndex(), bar);
		}

		// stages/lab-nh.lua: la escena del principio, encima de todo
		cutscene = new FlxSprite(-200, -410);
		cutscene.frames = Paths.getSparrowAtlas('pibby/noherocutscenefirst');
		cutscene.animation.addByPrefix('play', 'play', 24, false);
		cutscene.scale.set(2.55, 2.55);
		cutscene.updateHitbox();
		cutscene.antialiasing = ClientPrefs.data.antialiasing;
		cutscene.cameras = [camOther];
		cutscene.alpha = 0.001;
		add(cutscene);

		// couldown.lua de la cancion
		countSprite = new FlxSprite(600, 300);
		countSprite.frames = Paths.getSparrowAtlas('pibby/countdown');
		for (name in ['1', '2', '3', 'Go']) countSprite.animation.addByPrefix(name, name, 24, true);
		countSprite.scale.set(4, 4);
		countSprite.updateHitbox();
		countSprite.antialiasing = ClientPrefs.data.antialiasing;
		countSprite.cameras = [camOther];
		countSprite.alpha = 0;
		add(countSprite);

		setupHud();
		setupNotes();
		setupShaders();

		// stages/lab-nh.lua (onCreatePost): sin juego ni HUD hasta que empieza la cancion
		camGame.alpha = 0;
		camHUD.alpha = 0;
		// healtbar.lua: la barra se pone en su sitio a los 2 s
		new FlxTimer().start(2, function(_) resetHealthBar());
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

	override function setupHud()
	{
		// healtbar.lua: sin la barra de Psych; la animada, a la izquierda
		play.healthBar.visible = false;
		healthAnim = new FlxSprite(50, play.healthBar.y - 20);
		healthAnim.frames = Paths.getSparrowAtlas('pibby/healthbarShader');
		for (t in 1...41) healthAnim.animation.addByPrefix('health' + t, 'healthbar' + t + '_', 18, true);
		healthAnim.scale.set(1.2, 1.2);
		healthAnim.updateHitbox();
		healthAnim.antialiasing = ClientPrefs.data.antialiasing;
		healthAnim.cameras = [camHUD];
		insert(members.indexOf(play.uiGroup), healthAnim);
		play.iconP1.y = ClientPrefs.data.downScroll ? 20 : 560;
		play.iconP2.y = ClientPrefs.data.downScroll ? 10 : 580;
		// scoreMove.lua de la cancion: la puntuacion, 350 px a la izquierda de la barra
		play.scoreTxt.x = healthAnim.x - 350;

		// Hud.lua y la base: Gumball y los colores de los personajes
		for (txt in [play.scoreTxt, play.botplayTxt, play.timeTxt]) txt.font = Paths.font('pibby-gumball.ttf');
		play.scoreTxt.color = iconColor(boyfriend);
		play.botplayTxt.color = iconColor(dad);
		play.timeBar.leftBar.color = play.healthBar.leftBar.color;
		// el logo de la esquina no se pone: con Finn falso (falsefinn) la base lo dejaba a 0
	}

	override function setupShaders()
	{
		super.setupShaders();
		if (!ClientPrefs.data.shaders) return;
		greenShader = play.createRuntimeShader('pibby-greenreplacement');
		greenShader.setFloat('arrayR', 0);
		greenShader.setFloat('arrayG', 0);
		greenShader.setFloat('arrayB', 0);
		healthAnim.shader = greenShader;
	}

	override function setupNotes()
	{
		super.setupNotes();
		for (note in unspawnNotes)
		{
			switch (note.noteType)
			{
				case 'Glitch':
					note.texture = 'pibby/GlitchNOTE_assets';
					if (note.mustPress) note.ignoreNote = true;
				case 'GlitchAltSing':
					note.texture = 'pibby/GlitchNOTE_assets';
				case 'Sword':
					note.texture = 'pibby/SwordNOTE_assets';
					note.ignoreNote = false;
			}
		}
	}

	override function countdownTick(count:Countdown, num:Int)
	{
		// couldown.lua de la cancion: como la de Suffering Siblings, sin animar a BF ni a Pibby ni tocar el zoom
		if (countSprite == null) return;
		var anim:String = switch (num) { case 0: '3'; case 1: '2'; case 2: '1'; case 3: 'go'; default: null; }
		if (anim == null)
		{
			remove(countSprite, true);
			countSprite.destroy();
			countSprite = null;
			return;
		}
		countSprite.alpha = 1;
		countSprite.offset.set(num == 0 ? 100 : (num == 3 ? 170 : 0), (num == 0 || num == 3) ? 50 : 0);
		countSprite.animation.play(anim == 'go' ? 'Go' : anim, true);
		FlxG.sound.play(Paths.sound('pibby/' + anim), 1);
	}

	override function startSong()
	{
		// stages/lab-nh.lua (onSongStart)
		cutscene.alpha = 1;
		camGame.alpha = 1;
		camHUD.alpha = 1;
		cutscene.animation.play('play', true);
		// scoreMove.lua (onSongStart): los colores de BF en la barra
		hudUpdate(false);

		strumBase = [for (strum in play.strumLineNotes.members) FlxPoint.get(strum.x, strum.y)];
		defaultOppX = [for (strum in play.opponentStrums.members) strum.x];
		for (strum in play.opponentStrums.members) FlxTween.tween(strum, {alpha: 1}, 0.0001);
		// Cinematics (UnderLap).lua: la altura de las flechas (la de la ultima)
		var last = play.strumLineNotes.members[play.strumLineNotes.length - 1];
		if (last != null) lapStrumY = last.y;

		// camMovement.lua
		new FlxTimer().start(0.4, function(_) startCam = true);
	}

	// ------------------------------------------------------------------ notas
	override function opponentNoteHit(note:Note)
	{
		super.opponentNoteHit(note);
		// GlitchAltSing.lua
		if (note.noteType == 'GlitchAltSing') playSpecial(dad, play.singAnimations[note.noteData] + '-alt');
		resetHealthBar();
		// cameratilt.lua
		if (!mustHit() && !note.isSustainNote) shiftCamera(note.noteData);
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		switch (note.noteType)
		{
			case 'Glitch':
				play.health -= 0.7;
				FlxG.sound.play(Paths.sound('pibby/glitchhit'), 1);
			case 'Sword':
				FlxG.sound.play(Paths.sound('pibby/slice'), 0.3);
				playSpecial(dad, 'attack');
				playSpecial(boyfriend, 'dodge');
				camGame.shake(0.01, 0.2);
		}
		// scoreMove.lua de la cancion
		if (!note.isSustainNote) hudUpdate(note.noteType == 'GF Sing');
		resetHealthBar();
		// cameratilt.lua
		if (mustHit() && !note.isSustainNote) shiftCamera(note.noteData);
	}

	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		// Sword.lua (dificultad normal o dificil): fallar la espada mata
		if (note.noteType == 'Sword')
		{
			play.health -= 3;
			FlxG.sound.play(Paths.sound('pibby/slice'), 1);
			if (dad.hasAnimation('attack')) dad.playAnim('attack', true);
			if (boyfriend.hasAnimation('hurt')) boyfriend.playAnim('hurt', true);
		}
	}

	function playSpecial(char:objects.Character, anim:String)
	{
		if (char == null || !char.hasAnimation(anim)) return;
		char.playAnim(anim, true);
		char.specialAnim = true;
	}

	/** healtbar.lua: el nivel de la barra (de 1 a 40) es la vida x 20, redondeada hacia arriba. */
	function resetHealthBar()
	{
		if (healthAnim == null) return;
		var name:String = 'health' + Math.ceil(play.health * 20);
		if (healthAnim.animation.exists(name)) healthAnim.animation.play(name, true);
	}

	/** scoreMove.lua de la cancion: la puntuacion y la barra con el color de quien canta (BF o la GF). */
	function hudUpdate(gfSing:Bool)
	{
		var char:objects.Character = (gfSing && gf != null) ? gf : boyfriend;
		play.scoreTxt.color = iconColor(char);
		if (greenShader != null)
		{
			greenShader.setFloat('arrayR', char.healthColorArray[0]);
			greenShader.setFloat('arrayG', char.healthColorArray[1]);
			greenShader.setFloat('arrayB', char.healthColorArray[2]);
		}
	}

	/** cameratilt.lua: 10 px hacia la flecha en 1,1 s (a la derecha, su Xval no existia: x vuelve a 0). */
	function shiftCamera(data:Int)
	{
		var tx:Float = 0;
		var ty:Float = 0;
		switch (data)
		{
			case 0:
				tx = 10;
				ty = 10;
			case 1:
				ty = -10;
			case 2:
				ty = 10;
			case 3:
				ty = -10;
		}
		if (shiftX != null) shiftX.cancel();
		if (shiftY != null) shiftY.cancel();
		shiftX = FlxTween.tween(camGame, {x: tx}, 1.1, {ease: FlxEase.quartOut});
		shiftY = FlxTween.tween(camGame, {y: ty}, 1.1, {ease: FlxEase.quartOut});
	}

	// ------------------------------------------------------------------ eventos
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Pibby Cam Boom Speed':
				boomSpeed = Std.parseFloat(value1);
				boomAmount = Std.parseFloat(value2);
			case 'Pibby badapplelol':
				var time:Float = (flValue2 != null && !Math.isNaN(flValue2)) ? flValue2 : 0.001;
				switch (value1.toLowerCase())
				{
					case 'a':
						tweenAlpha(whiteBg, 1, time);
						for (char in [boyfriend, dad, gf]) tweenColor(char, FlxColor.BLACK, time);
					case 'b':
						tweenAlpha(whiteBg, 0, time);
						for (char in [boyfriend, dad, gf]) tweenColor(char, FlxColor.WHITE, time);
				}
			case 'Pibby UnderLap':
				underLap(flValue1 != null ? flValue1 : 0, flValue2 != null ? flValue2 : 0);
			case 'Pibby Flash Camera':
				flashCamera(flValue1 != null ? flValue1 : 1);
			case 'Pibby Cinematics':
				cineState = Std.parseInt(value1);
				cineSpeed = (flValue2 != null && flValue2 > 0) ? flValue2 : 0.0001;
			case 'Pibby CamaraZoom':
				if (flValue1 == null) return;
				if (value2 == null || value2 == '') defaultCamZoom = flValue1;
				else
				{
					if (zoomTweenNH != null) zoomTweenNH.cancel();
					zoomTweenNH = FlxTween.tween(camGame, {zoom: flValue1}, Math.max(flValue2, 0.0001), {ease: FlxEase.sineInOut,
						onComplete: function(_) defaultCamZoom = camGame.zoom});
				}
			case 'Pibby CamaraZoom1':
				// su "if not value1 == ''" nunca se cumplia: solo cambia el zoom de reposo
				if (flValue1 != null) defaultCamZoom = flValue1;
		}
	}

	function tweenAlpha(obj:FlxSprite, alpha:Float, time:Float)
	{
		if (obj == null) return;
		FlxTween.cancelTweensOf(obj, ['alpha']);
		FlxTween.tween(obj, {alpha: alpha}, Math.max(time, 0.0001));
	}

	function tweenColor(obj:FlxSprite, color:FlxColor, time:Float)
	{
		if (obj == null) return;
		FlxTween.cancelTweensOf(obj, ['color']);
		FlxTween.color(obj, Math.max(time, 0.0001), obj.color, color);
	}

	/** Cinematics (UnderLap).lua: franjas del HUD que entran y bajan las flechas; el HUD se apaga mientras. */
	function underLap(speed:Float, distance:Float)
	{
		var hudAssets:Array<FlxSprite> = [play.healthBar, play.scoreTxt, play.iconP1, play.iconP2, play.timeTxt];
		var down:Bool = ClientPrefs.data.downScroll;
		if (distance > 0)
		{
			FlxTween.cancelTweensOf(lapUpper);
			FlxTween.cancelTweensOf(lapLower);
			FlxTween.tween(lapUpper, {y: -350 + distance}, speed, {ease: FlxEase.quadOut});
			FlxTween.tween(lapLower, {y: 720 - distance}, speed, {ease: FlxEase.quadOut});
			if (!Math.isNaN(lapStrumY))
				for (strum in play.strumLineNotes.members)
				{
					FlxTween.cancelTweensOf(strum, ['y']);
					FlxTween.tween(strum, {y: down ? lapStrumY - distance + 35 : lapStrumY + distance - 35}, speed, {ease: FlxEase.quadOut});
				}
			for (obj in hudAssets) tweenAlpha(obj, 0, speed - 0.1);
		}
		else
		{
			FlxTween.cancelTweensOf(lapUpper);
			FlxTween.cancelTweensOf(lapLower);
			FlxTween.tween(lapUpper, {y: -350}, speed, {ease: FlxEase.quadIn});
			FlxTween.tween(lapLower, {y: 720}, speed, {ease: FlxEase.quadIn});
			if (!Math.isNaN(lapStrumY))
				for (strum in play.strumLineNotes.members)
				{
					FlxTween.cancelTweensOf(strum, ['y']);
					FlxTween.tween(strum, {y: lapStrumY}, speed, {ease: FlxEase.quadIn});
				}
			for (obj in hudAssets) tweenAlpha(obj, 1, speed + 0.1);
		}
	}

	/** Flash Camera.lua: un blanco de 1280x720 a x2 encima del juego que se va en v1 segundos. */
	function flashCamera(time:Float)
	{
		if (!ClientPrefs.data.flashing) return;
		if (flashSpr == null)
		{
			flashSpr = new FlxSprite().makeGraphic(1280, 720, FlxColor.WHITE);
			flashSpr.scrollFactor.set();
			flashSpr.scale.set(2, 2);
		}
		else remove(flashSpr, true);
		add(flashSpr); // addLuaSprite(..., true): encima de todo lo del juego
		FlxTween.cancelTweensOf(flashSpr);
		flashSpr.alpha = 1;
		FlxTween.tween(flashSpr, {alpha: 0}, Math.max(time, 0.0001));
	}

	// ------------------------------------------------------------------ pasos y pulsos
	override function stepHit()
	{
		glitchStep();
		// stages/lab-nh.lua
		switch (curStep)
		{
			case 32:
				cutscene.visible = false;
			case 448:
				hudAlpha(0, 1);
			case 464:
				hudAlpha(1, 1);
				place.visible = false;
				placeOg.visible = true;
			case 592:
				placeOg.visible = false;
				place.visible = true;
			case 848:
				hudAlpha(0, 0.7);
				tweenAlpha(place, 0, 0.7);
				tweenColor(dad, 0xFF31B7FF, 0.7);
				tweenColor(boyfriend, 0xFF31B7FF, 0.7);
			case 869:
				hudAlpha(1, 0.7);
			case 880:
				FlxTween.cancelTweensOf(place, ['alpha']);
				place.alpha = 1;
				tweenColor(dad, FlxColor.WHITE, 0.5);
				tweenColor(boyfriend, FlxColor.WHITE, 0.5);
			case 1264:
				hudAlpha(0, 0.5);
				FlxTween.tween(camGame, {alpha: 0}, 0.5);
		}
	}

	function hudAlpha(alpha:Float, time:Float)
	{
		if (hudTween != null) hudTween.cancel();
		hudTween = FlxTween.tween(camHUD, {alpha: alpha}, time);
	}

	override function beatHit()
	{
		// Cam Boom Speed.lua (un "% 0" o un valor vacio no daban golpe)
		if (!Math.isNaN(boomSpeed) && !Math.isNaN(boomAmount) && boomSpeed != 0 && curBeat % boomSpeed == 0 && !play.endingSong)
		{
			addZoom(0.015 * boomAmount, 0.03 * boomAmount);
			if (camGame.zoom >= 1.35)
			{
				camGame.zoom += 0.025 * boomAmount;
				camHUD.zoom += 0.03 * boomAmount;
			}
		}
	}

	// ------------------------------------------------------------------ cada fotograma
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// cameratilt.lua: en reposo, vuelta al centro (su tween de 1,1 s relanzado cada fotograma)
		var idle:Bool = mustHit() ? curAnim(boyfriend) == 'idle' : curAnim(dad) == 'idle';
		if (idle)
		{
			if (shiftX != null) shiftX.cancel();
			if (shiftY != null) shiftY.cancel();
			var f:Float = 1 - Math.pow(1 - Math.min(1, elapsed / 1.1), 4);
			camGame.x -= camGame.x * f;
			camGame.y -= camGame.y * f;
		}
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		// Cinematics.lua: su tween lineal relanzado cada fotograma (se acerca un poco mas cada vez)
		if (cineState == 1 || cineState == 2)
		{
			var f:Float = Math.min(1, elapsed / cineSpeed);
			var topY:Float = cineState == 1 ? 0 : -120;
			var bottomY:Float = cineState == 1 ? 630 : 720;
			upperBar.y += (topY - upperBar.y) * f;
			lowerBar.y += (bottomY - lowerBar.y) * f;
		}
	}

	override function placeIcons()
	{
		// iconMiddle.lua (global) y healtbar.lua de la cancion, que corria despues
		play.iconP1.x = 620;
		play.iconP2.x = healthAnim.x - 10;
	}
}
