package states.stages;

import openfl.display.BlendMode;
import states.stages.DustinStage.DustinZoomSprite;

/**
 * Powerscaling (Bikini Horrors), escenario "bob_cave" (data/stages/bob_cave.xml y bob_cave.hx del mod), 15/12/2026.
 *
 * La cueva de Bob (cueva, esmeralda, suelo, Patricio y primer plano) y, desde el paso 1631, el espacio: capas de
 * estrellas, galaxias y brillos que bajan sin parar (cada par se repite, a 5000 px/s por su factor; "HScript Call"
 * setSpaceSpeed cambia la velocidad) y la luna. Fleetway Bob vuela desde el paso 64 (seno) y Bubbleman desde el 1314.
 * Las vinetas (intro, keep-up, laugh, bob-transform, bf-transform, tartar-sauce) van en una camara propia (panelCam)
 * entre el juego y el HUD, con su zoom y desplazamiento animados. La camara se inclina 10 grados a un lado y a otro en
 * dos tramos. Al principio la pantalla esta en negro (blackOverlay en camHUD) y el HUD oculto hasta el paso 56.
 *
 * Las posiciones del script van en coordenadas de Codename: las de los personajes sin el x/y de su XML (cnX/setCnPos).
 * Las imagenes estan recortadas y reducidas por tools/ports/bikini_horrors.py (ver BikiniStage.setFitScale): para
 * repetir las capas del espacio se usa la altura de la imagen original.
 *
 * Nuestro (30/12/2026, el; antes, punetazos que se esquivaban con ESPACIO): tres tramos de unos 15 s. En el primero **no se cura**, en el segundo **la vida
 * baja sola** y en el tercero, las dos cosas a la vez. Y Patricio se mueve (en el mod se queda en su primer fotograma).
 */
class PowerscalingStage extends BikiniStage
{
	static inline final DIR:String = 'powerscaling/bob_cave/';
	/** Los tramos, en pasos (185 pulsos por minuto) y a compas: 0:45 a 1:00, 1:08 a 1:23 y 2:40 a 2:55. */
	static final NO_HEALING:Array<Array<Int>> = [[560, 744], [1976, 2160]];
	static final DRAIN:Array<Array<Int>> = [[840, 1024], [1976, 2160]];
	var noHeal:states.stages.objects.NoHealZones;
	var drains:states.stages.objects.DrainZones;

	var cave:FlxSprite;
	var emerald:FlxSprite;
	var floor:FlxSprite;
	var patrisio:FlxSprite;
	var foreground:FlxSprite;
	var luno:FlxSprite;
	var spaceSprites:Array<FlxSprite>;
	var shines:Array<FlxSprite>;
	var darkLights:FlxSprite;
	var transition:FlxSprite;
	var blackOverlay:FlxSprite;

	var panelCam:FlxCamera;
	var white:FlxSprite;
	var introPanel:FlxSprite;
	var keepupPanel:FlxSprite;
	var laughPanel:FlxSprite;
	var bobTransform:FlxSprite;
	var bfTransform:FlxSprite;
	var tartarSauce:FlxSprite;

	/** Capas del espacio: [sprites, altura (de la imagen original por su escala), factor de velocidad]. */
	var spaceLayers:Array<{sprites:Array<FlxSprite>, height:Float, speed:Float}>;
	var spaceSpeed:Float;
	var spaceTween:FlxTween;

	var dadBaseX:Float;
	var dadBaseY:Float;
	var bfBaseX:Float;
	var bfBaseY:Float;
	var dadSineTime:Float;
	var dadSineAmount:Float;
	var dadSineSpeed:Float;
	var bobFly:Bool;
	var bfFly:Bool;
	/** Del paso 1888 al 2144 Bubbleman (el que sea) se queda en (0, 0). */
	var bfPinned:Bool;
	var camAngle:Float;
	var targetAngle:Float;
	var gfPrev:FlxPoint;
	var spaceZoomTween:FlxTween;

	override function create()
	{
		super.create();
		spaceSpeed = 5000;
		dadSineTime = 2;
		dadSineAmount = 60;
		dadSineSpeed = 4;
		bobFly = bfFly = bfPinned = false;
		camAngle = targetAngle = 0;
		gfPrev = FlxPoint.get();

		cave = addSprite('cave', -2824, -3320, 0.7);
		emerald = addSprite('emerald', -2733, -3343, 0.7, 1.05, 1);
		floor = addSprite('no_se_xd', -2826, -3321, 0.7, 1.1, 1);
		// su atlas trae el reposo entero, pero el XML del mod no lo pone (sin <anim>) y se quedaba tieso (el, 29/12/2026)
		patrisio = stageSprite(DIR + 'patrisio', 1114, -36, 0.7, 1, 1, [['idle', 'idle', 24, true]]);
		add(patrisio);

		// el espacio (invisible hasta el paso 1631)
		var spaceBg1:FlxSprite = addSprite('space/0', 0, -3300, 3, 0, 0.9);
		var spaceBg2:FlxSprite = addSprite('space/0', 0, -3300, 3, 0, 0.9);
		var stars:Array<FlxSprite> = [];
		for (i in 0...12) stars.push(null);
		// orden del XML: stars1-3, stars7-9, galaxy1-2, stars4-6, stars10-12, galaxy3-4
		var galaxies:Array<FlxSprite> = [null, null, null, null];
		for (half in 0...2)
		{
			for (j in 0...3) stars[half * 3 + j] = addSprite('space/' + (j + 1), -1000, -5320, 1.25, 0.9, 0.9);
			for (j in 0...3) stars[6 + half * 3 + j] = addSprite('space/' + (j + 1), 600, -5320, 1.25, 0.9, 0.9);
			for (j in 0...2) galaxies[half * 2 + j] = addSprite('space/' + (j + 4), -300, -5320, 1.5, 0.9, 0.9);
		}
		// stars[0..2] = stars1-3, [3..5] = stars4-6, [6..8] = stars7-9, [9..11] = stars10-12
		// galaxies[0..1] = galaxy1-2, [2..3] = galaxy3-4
		luno = addSprite('space/7', 0, -5320, 1.25, 0.9, 0.9);
		spaceSprites = [spaceBg1, spaceBg2].concat(stars).concat(galaxies);
		for (spr in spaceSprites) spr.alpha = 0;
		luno.alpha = 0;

		spaceLayers = [
			layer([spaceBg1, spaceBg2], 3, 0.5),
			layer([stars[0], stars[3]], 1.25, 0.1),
			layer([stars[6], stars[9]], 1.25, 0.1),
			layer([stars[1], stars[4]], 1.25, 0.15),
			layer([stars[7], stars[10]], 1.25, 0.15),
			layer([stars[2], stars[5]], 1.25, 0.2),
			layer([stars[8], stars[11]], 1.25, 0.2),
			layer([galaxies[0], galaxies[2]], 1.5, 0.25),
			layer([galaxies[1], galaxies[3]], 1.5, 0.3)
		];
	}

	function addSprite(name:String, x:Float, y:Float, scale:Float, scrollX:Float = 1, scrollY:Float = 1):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + name, x, y, scale, scrollX, scrollY);
		add(spr);
		return spr;
	}

	/** Una capa del espacio: los sprites uno debajo de otro (getHeight del mod: frameHeight * scale de la original). */
	function layer(sprites:Array<FlxSprite>, scale:Float, speed:Float)
	{
		var h:Float = sprites[0].height * scale;
		for (i => spr in sprites) spr.y = sprites[0].y + h * i;
		return {sprites: sprites, height: h, speed: speed};
	}

	override function extraGameCameras():Array<FlxCamera>
	{
		panelCam = new FlxCamera();
		panelCam.bgColor = FlxColor.TRANSPARENT;
		panelCam.zoom = 0.9;
		return [panelCam];
	}

	override function createPost()
	{
		super.createPost();
		dadBaseX = cnX(dad);
		dadBaseY = cnY(dad);
		bfBaseX = cnX(boyfriend);
		bfBaseY = cnY(boyfriend) - 240;

		foreground = stageSprite(DIR + 'foreground', -3004, -3388, 0.7, 1.4, 1.4, null, 0.9);
		add(foreground);

		// vinetas (panelCam)
		white = stageBox(FlxColor.WHITE, 1280, 720, 0, 0);
		white.alpha = 0;
		white.screenCenter();
		introPanel = panel('intro', 1, 1);
		keepupPanel = panel('keep-up', 1, 0);
		laughPanel = panel('laugh', 1, 0);
		bobTransform = panel('bob-transform', 1, 0);
		bfTransform = panel('bf-transform', 0.5, 0);
		tartarSauce = panel('tartar-sauce', 0.5, 0);
		white.cameras = [panelCam];
		play.insert(play.members.indexOf(introPanel), white);

		shines = [];
		for (i in 0...2)
		{
			var shine:FlxSprite = stageSprite(DIR + 'space/6', 0, -3320, 1.5, 0.9, 0.9);
			shine.blend = BlendMode.ADD;
			shine.alpha = 0;
			add(shine);
			shines.push(shine);
		}
		spaceLayers.push(layer(shines, 1.5, 0.4));

		darkLights = stageBox(0xFFA1A300, 1280, 720, 0, 0);
		darkLights.blend = BlendMode.SUBTRACT;
		darkLights.alpha = 0;
		add(darkLights);

		transition = stageSprite(DIR + 'trans', 0, 0, 1.5, 0, 0, null, 0);
		transition.antialiasing = ClientPrefs.data.antialiasing;
		transition.alpha = 0;
		add(transition);

		blackOverlay = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		blackOverlay.scale.set(FlxG.width, FlxG.height);
		blackOverlay.updateHitbox();
		blackOverlay.scrollFactor.set();
		blackOverlay.cameras = [camHUD];
		play.add(blackOverlay);

		var heartX:Float = play.healthBar.x + play.healthBar.width + 44;
		var heartY:Float = play.healthBar.y + play.healthBar.height / 2;
		noHeal = new states.stages.objects.NoHealZones(play, inMs(NO_HEALING), 24, 300, heartX, heartY);
		drains = new states.stages.objects.DrainZones(play, inMs(DRAIN), 24, 410, heartX + 62, heartY);
	}

	static function inMs(zones:Array<Array<Int>>):Array<Array<Float>>
		return [for (zone in zones) [for (step in zone) step * Conductor.stepCrochet]];

	function panel(name:String, scale:Float, alpha:Float):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + 'renders/' + name, 0, 0, scale);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.alpha = alpha;
		spr.cameras = [panelCam];
		play.add(spr);
		return spr;
	}

	// ------------------------------------------------------------------ bucle
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (bobFly)
		{
			dadSineTime += elapsed * dadSineSpeed;
			setCnPos(dad, dadBaseX + Math.cos(dadSineTime / 2) * 1.5 * dadSineAmount, dadBaseY + Math.sin(dadSineTime) * dadSineAmount);
			dad.angle = Math.cos(dadSineTime / 2) * dadSineAmount / 50;
		}
		if (bfFly)
		{
			var t:Float = dadSineTime / 1.2 + Math.PI / 2;
			setCnPos(boyfriend, bfBaseX + Math.cos(t / 2) * (dadSineAmount / 1.2), bfBaseY + Math.sin(t) * (dadSineAmount / 1.2));
			boyfriend.angle = Math.cos(t / 2) * dadSineAmount / (50 * 1.2);
		}
		else if (bfPinned) setCnPos(boyfriend, 0, 0);
		if (noHeal != null)
		{
			noHeal.update(elapsed);
			drains.update(elapsed, Conductor.songPosition > DRAIN[1][0] * Conductor.stepCrochet - 2000); // en el tercero suena solo el otro
		}

		// el giro de la escena y, encima, el de PlayScripts (BikiniStage.updateCameraTilt)
		camAngle = FlxMath.lerp(camAngle, targetAngle, BikiniStage.fpsRatio(0.05, elapsed));
		angleBase = camAngle;

		for (l in spaceLayers) moveLayer(l, elapsed);
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);

		darkLights.angle = -camGame.angle;
	}

	override function updateZoom(elapsed:Float)
	{
		if (spaceZoomTween != null)
		{
			play.camZooming = false;
			camHUD.zoom = FlxMath.lerp(camHUD.zoom, hudZoom, BikiniStage.fpsRatio(0.05, elapsed));
			return;
		}
		super.updateZoom(elapsed);
	}

	/** moveLayerVertical del mod: bajan y, al pasar de la pantalla, el de abajo sube encima del otro. */
	function moveLayer(l:{sprites:Array<FlxSprite>, height:Float, speed:Float}, elapsed:Float)
	{
		var h:Float = l.height;
		var n:Int = l.sprites.length;
		var speed:Float = spaceSpeed * l.speed;
		for (spr in l.sprites)
		{
			spr.y += speed * elapsed;
			if (speed < 0)
			{
				if (spr.y + h < -h + 2000) spr.y += h * n;
			}
			else if (spr.y > FlxG.height + h - 2000) spr.y -= h * n;
		}
	}

	override function scriptCall(func:String, args:String)
	{
		if (func != 'setSpaceSpeed') return;
		var parts:Array<String> = args.split(',');
		var value:Float = CodenameStage.num(parts[0], spaceSpeed);
		var time:Float = CodenameStage.num(parts[1], 1);
		if (spaceTween != null) spaceTween.cancel();
		// el mod pone "ease: FlxTween.quadOut", que no existe (null): lineal
		spaceTween = FlxTween.num(spaceSpeed, value, time, null, function(v:Float) spaceSpeed = v);
	}

	// ------------------------------------------------------------------ pasos (stepHit de bob_cave.hx)
	override function songStep(step:Int)
	{
		switch (step)
		{
			case 1:
				camHUD.alpha = 1;
				setHudVisible(false);
				FlxTween.tween(blackOverlay, {alpha: 0}, 0.4);
				introPanel.screenCenter();
				FlxTween.tween(panelCam, {zoom: 0.8}, 0.7, {ease: FlxEase.quadOut});
				panelCam.scroll.y = -200;
				FlxTween.tween(panelCam.scroll, {y: -420}, 0.7, {ease: FlxEase.quadOut});
			case 20:
				FlxTween.tween(panelCam, {zoom: 0.75}, 0.5, {ease: FlxEase.quadInOut});
				FlxTween.tween(panelCam.scroll, {y: 300}, 1, {ease: FlxEase.expoInOut});
				FlxTween.tween(panelCam.scroll, {x: 0}, 1, {ease: FlxEase.quadInOut});
			case 34:
				FlxTween.tween(panelCam, {zoom: 0.9}, 1, {ease: FlxEase.expoInOut});
				FlxTween.tween(panelCam.scroll, {y: 450}, 1, {ease: FlxEase.expoInOut});
				FlxTween.tween(panelCam.scroll, {x: 160}, 1, {ease: FlxEase.expoInOut});
			case 54:
				FlxTween.tween(introPanel, {alpha: 0}, 0.5);
				FlxTween.tween(panelCam.scroll, {y: 600}, 0.5, {ease: FlxEase.quadIn});
			case 56:
				camHUD.alpha = 0;
				setHudVisible(true);
				FlxTween.tween(camHUD, {alpha: 1}, 0.5);
			case 64:
				bobFly = true;
			case 312:
				panelCam.zoom = 0.7;
				FlxTween.tween(camHUD, {alpha: 0}, 0.2);
				FlxTween.tween(keepupPanel, {alpha: 1}, 0.3);
				keepupPanel.screenCenter();
				FlxTween.tween(panelCam, {zoom: 0.6}, 1, {ease: FlxEase.expoOut});
				panelCam.scroll.set(-600, -700);
				FlxTween.tween(panelCam.scroll, {y: -120}, 1, {ease: FlxEase.expoOut});
			case 328:
				FlxTween.tween(panelCam.scroll, {x: 300}, 1, {ease: FlxEase.expoInOut});
				FlxTween.tween(panelCam.scroll, {y: 200}, 1, {ease: FlxEase.expoInOut});
				FlxTween.tween(panelCam, {zoom: 0.5}, 1, {ease: FlxEase.expoInOut});
			case 344:
				FlxTween.tween(camHUD, {alpha: 1}, 0.3);
				FlxTween.tween(keepupPanel, {alpha: 0}, 0.3);
			case 686:
				white.alpha = 1;
				panelCam.alpha = 0;
				panelCam.zoom = 0.6;
				FlxTween.tween(panelCam, {alpha: 1}, 0.3);
				laughPanel.alpha = 1;
				laughPanel.screenCenter();
				FlxTween.tween(panelCam, {zoom: 0.3}, 1, {ease: FlxEase.expoOut});
				panelCam.scroll.set(-65, -400);
				FlxTween.tween(panelCam.scroll, {y: 0}, 1, {ease: FlxEase.expoOut});
			case 703:
				white.alpha = 1;
				laughPanel.alpha = 1;
				FlxTween.tween(panelCam, {alpha: 0}, 0.3);
				FlxTween.tween(panelCam.scroll, {y: 500}, 0.5, {ease: FlxEase.quadIn});
			case 720:
				panelCam.bgColor = FlxColor.TRANSPARENT;
				white.alpha = 0;
				panelCam.alpha = 1;
				laughPanel.alpha = 0;
			case 992:
				targetAngle = 10;
			case 1056:
				targetAngle = -10;
			case 1088:
				targetAngle = 0;
			case 1156:
				panelCam.zoom = 0.8;
				FlxTween.tween(bobTransform, {alpha: 1}, 0.3);
				bobTransform.screenCenter();
				FlxTween.tween(panelCam, {zoom: 0.9}, 0.5, {ease: FlxEase.expoOut});
				panelCam.scroll.set(-310, 0);
				FlxTween.tween(panelCam.scroll, {y: -115}, 1, {ease: FlxEase.expoOut});
				dadBaseX -= 200;
			case 1170:
				FlxTween.tween(panelCam.scroll, {x: 290}, 1, {ease: FlxEase.expoInOut});
			case 1178:
				panelCam.bgColor = FlxColor.WHITE;
				panelCam.shake(0.02, 0.3);
				FlxTween.tween(panelCam, {zoom: 0.8}, 0.5, {ease: FlxEase.backOut});
			case 1184:
				FlxTween.tween(panelCam, {alpha: 0}, 0.3);
				FlxTween.tween(panelCam.scroll, {y: 500}, 0.5, {ease: FlxEase.quadIn});
			case 1192:
				bobTransform.alpha = 0;
				panelCam.bgColor = FlxColor.TRANSPARENT;
				panelCam.alpha = 1;
			case 1296:
				white.alpha = 1;
				panelCam.alpha = 0;
				panelCam.bgColor = FlxColor.WHITE;
				bfTransform.alpha = 1;
				panelCam.zoom = 0.9;
				FlxTween.tween(panelCam, {alpha: 1}, 0.2);
				bfTransform.screenCenter();
				FlxTween.tween(panelCam, {zoom: 0.8}, 0.5, {ease: FlxEase.expoOut});
				panelCam.scroll.set(-350, 200);
				FlxTween.tween(panelCam.scroll, {y: 30}, 1, {ease: FlxEase.expoOut});
			case 1300:
				if (gf != null) gf.y -= 200;
				FlxTween.tween(panelCam.scroll, {x: 100}, 0.6, {ease: FlxEase.expoInOut});
				FlxTween.tween(panelCam, {zoom: 0.9}, 0.6, {ease: FlxEase.expoInOut});
			case 1308:
				panelCam.shake(0.01, 0.7);
			case 1314:
				bfFly = true;
				FlxTween.tween(panelCam, {alpha: 0}, 0.3);
				FlxTween.tween(panelCam.scroll, {y: 500}, 0.5, {ease: FlxEase.quadIn});
			case 1320:
				panelCam.bgColor = FlxColor.TRANSPARENT;
				bfTransform.alpha = 0;
				panelCam.alpha = 1;
				white.alpha = 0;
			case 1349:
				white.alpha = 1;
				panelCam.alpha = 0;
				panelCam.bgColor = FlxColor.WHITE;
				tartarSauce.alpha = 1;
				panelCam.zoom = 0.9;
				FlxTween.tween(panelCam, {alpha: 1}, 0.2);
				tartarSauce.screenCenter();
				FlxTween.tween(panelCam, {zoom: 0.85}, 1, {ease: FlxEase.expoOut});
				panelCam.scroll.set(0, 300);
				FlxTween.tween(panelCam.scroll, {y: -50}, 1, {ease: FlxEase.expoOut});
			case 1368:
				FlxTween.tween(panelCam, {alpha: 0}, 0.3);
				FlxTween.tween(panelCam.scroll, {y: 500}, 0.5, {ease: FlxEase.quadIn});
			case 1378:
				panelCam.bgColor = FlxColor.TRANSPARENT;
				tartarSauce.alpha = 0;
				panelCam.alpha = 1;
				white.alpha = 0;
			case 1384:
				dadSineSpeed = 6;
				dadSineAmount = 150;
			case 1622:
				transition.alpha = 1;
				transition.y = -2000;
				FlxTween.tween(transition, {y: 1000}, 1.5, {ease: FlxEase.quadInOut});
				FlxTween.num(dadBaseY, -1200, 0.7, {ease: FlxEase.backIn}, function(v:Float) dadBaseY = v);
				FlxTween.num(bfBaseY, -900, 0.7, {ease: FlxEase.backIn}, function(v:Float) bfBaseY = v);
			case 1631:
				for (spr in spaceSprites) spr.alpha = 1;
				for (shine in shines) shine.alpha = 0.25;
				darkLights.alpha = 0.3;
				foreground.alpha = 0;
				luno.alpha = 1;
				if (gf != null) setCnPos(gf, cnX(gf) - 200, -1350);
			case 1857:
				FlxTween.tween(luno, {y: 1000}, 2);
			case 1878:
				if (gf != null) gf.x += 200;
				spaceZoomTween = FlxTween.tween(camGame, {zoom: 2.5}, 0.8, {ease: FlxEase.expoIn, onComplete: function(_)
				{
					spaceZoomTween = FlxTween.tween(camGame, {zoom: 0.6}, 0.7, {ease: FlxEase.expoOut, onComplete: function(_) spaceZoomTween = null});
				}});
			case 1888:
				targetAngle = 0;
				bfFly = false;
				bfPinned = true;
				dad.visible = false;
				if (gf != null)
				{
					gfPrev.set(gf.x, gf.y);
					setCnPos(gf, -350, -160);
				}
			case 2144:
				bfPinned = false;
				bfFly = true;
				dad.visible = true;
				if (gf != null) gf.setPosition(gfPrev.x, gfPrev.y);
			case 2272:
				targetAngle = 10;
			case 2336:
				targetAngle = -10;
			case 2368:
				targetAngle = 0;
			case 2400:
				dadSineSpeed = 5;
				dadSineAmount = 50;
			case 2712:
				bobFly = false;
				for (spr in [emerald, cave, floor, patrisio, foreground, boyfriend, luno]) spr.alpha = 0;
				for (spr in spaceSprites) spr.alpha = 0;
				for (shine in shines) shine.alpha = 0;
		}
	}

	override function destroy()
	{
		if (spaceTween != null) spaceTween.cancel();
		if (gfPrev != null) gfPrev.put();
		super.destroy();
	}
}
