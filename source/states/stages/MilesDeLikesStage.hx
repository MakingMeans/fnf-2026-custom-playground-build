package states.stages;

import flixel.util.FlxGradient;
import flixel.util.FlxStringUtil;

/**
 * Miles de Likes (Bikini Horrors), escenario "bite" (data/stages/bite.xml y bite.hx; songs/miles-de-likes/scripts/
 * events.hx), 18/12/2026.
 *
 * Jose Juan graba un video de FNAB: el despacho de seguridad con sus dos puertas. La camara no se mueve ("Camera
 * Position" fija al empezar). Bobby, Bobnie, Piss Bobby y Gary son cuatro strumlines con las flechas ocultas que entran
 * y salen por pasos; el jugador va solo, en el centro y con las flechas mas separadas (spacing 1.2). Nada de barra de
 * vida, iconos ni textos: en su lugar, la barra de YouTube (en su camara, por encima del HUD) con el tiempo de la
 * cancion. Rotulos del principio, "josejuanlike" en el HUD, el monitor de las camaras, el susto de Bobby ("bobscare")
 * en decenas de pasos sueltos, los de Piss Bobby y Gary, y el "win" del final.
 *
 * Los atlas de 8192 px van reducidos a lo que se ve a zoom 0.56 (tools/ports/bikini_horrors.py).
 */
@:access(states.PlayState)
class MilesDeLikesStage extends BikiniStage
{
	static inline final DIR:String = 'miles-de-likes/stage/';
	static inline final HUD:String = 'miles-de-likes/hud/';
	/** Lo que baja una puerta para cerrarse, en 4 pasos. */
	static inline final DOOR_TRAVEL:Float = 1500;
	static inline final BAR_WIDTH:Int = 1226;

	var doorR:FlxSprite;
	var doorL:FlxSprite;
	var bgR:FlxSprite;
	var bgL:FlxSprite;
	var camaraBg:FlxSprite;
	var monitor:FlxSprite;
	var black:FlxSprite;
	var helpWanted:FlxSprite;
	var fnabTitle:FlxSprite;
	var bobscare:FlxSprite;
	var win:FlxSprite;
	var pissScare:FlxSprite;
	var garyScare:FlxSprite;
	/** Puerta -> si esta cerrada (abajo); las que se estan moviendo, en doorsMoving. */
	var doorsDown:Map<FlxSprite, Bool>;
	var doorsMoving:Array<FlxSprite>;

	var blackOverlay:FlxSprite;
	var josejuanlike:FlxSprite;
	var barCam:FlxCamera;
	var youtubeBar:FlxSprite;
	var youtubeTime:FlxText;

	var bobbyX:Float;
	var juanX:Float;

	override function create()
	{
		super.create();
		doorsDown = new Map();
		doorsMoving = [];
		add(layer('bite_bg_behind', 0, -150, 1.2));
		add(layer('bite_bg', 0, -150, 1.2));
		add(doorR = layer('bite_door_r', 0, -1650, 1.2));
		add(doorL = layer('bite_door_l', 0, -1650, 1.2));
		add(bgR = layer('bite_bg_r', 0, -150, 1.2, 0));
		add(bgL = layer('bite_bg_l', 0, -150, 1.2, 0));
		doorR.visible = doorL.visible = false;
	}

	function layer(name:String, x:Float, y:Float, scale:Float, alpha:Float = 1, ?anims:Array<Array<Dynamic>>):FlxSprite
	{
		var spr:FlxSprite = stageSprite(DIR + name, x, y, scale, 1, 1, anims);
		spr.alpha = alpha;
		return spr;
	}

	/** Entre los rivales y Jose Juan, que en el XML va delante de casi todo. */
	function addBehindPlayer(spr:FlxSprite):FlxSprite
	{
		insert(members.indexOf(boyfriendGroup), spr);
		return spr;
	}

	override function createPost()
	{
		super.createPost();
		addBehindPlayer(layer('bite_fg', 0, 0, 1.2));
		camaraBg = addBehindPlayer(layer('camara_bg', 0, 0, 1.2, 0));
		monitor = addBehindPlayer(layer('camera', -200, -100, 1.1, 0, [['cameraLoop', 'CameraLoop', 24, true], ['cameraFlip', 'CameraFlip', 24, false]]));
		monitor.animation.finishCallback = function(name:String) if (name == 'cameraFlip') monitor.animation.play('cameraLoop', true);
		black = addBehindPlayer(layer('black', 100, 95, 1.45));
		helpWanted = addBehindPlayer(layer('help_wanted', 100, 95, 1.45));
		fnabTitle = addBehindPlayer(layer('fnab_title', 100, 95, 1.45));
		bobscare = addBehindPlayer(layer('bobscare', 270, 0, 1.5, 0, [['Jumpscare', 'Jumpscare', 24, true]]));
		win = addBehindPlayer(layer('win', 100, 95, 1.45, 0));
		add(pissScare = layer('PissScare', 0, 0, 1.2, 0));
		add(garyScare = layer('GaryScare', 0, 0, 1.2, 0));

		hideStrums(play.opponentStrums);
		layoutStrums(play.playerStrums, true, 0.5, 1, 1.2);
		for (e in hud.hudElements()) e.alpha = 0;

		bobbyX = dad.x;
		juanX = boyfriend.x;
		dad.alpha = 0;
		for (line in [2, 3, 4]) lineChars.get(line).alpha = 0;

		blackOverlay = screenBlack();
		josejuanlike = stageSprite(HUD + 'josejuanlike', 0, 180, 0.8, 0, 0, [['josejuan', 'josejuan', 24, false]]);
		josejuanlike.cameras = [camHUD];
		josejuanlike.screenCenter(X);
		// camHUD.downscroll del mod da la vuelta al HUD entero: y -580 alli es esto aqui
		if (ClientPrefs.data.downScroll) josejuanlike.y = FlxG.height + 580 - josejuanlike.height;
		josejuanlike.alpha = 0;
		play.add(josejuanlike);
		setupYoutubeBar();
	}

	/** La barra de YouTube del mod, en su propia camara (por encima del HUD y sin sus golpes de zoom). */
	function setupYoutubeBar()
	{
		barCam = new FlxCamera();
		barCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.remove(camOther, false);
		FlxG.cameras.add(barCam, false);
		FlxG.cameras.add(camOther, false);

		var gradient:FlxSprite = FlxGradient.createGradientFlxSprite(FlxG.width, 100, [0x00000000, 0xA4000000], 1, 90);
		gradient.setPosition(0, 620);
		addBar(gradient);
		for (i in 0...2)
		{
			var bar:FlxSprite = solid();
			bar.color = i == 0 ? FlxColor.WHITE : 0xFFFF0000;
			bar.alpha = i == 0 ? 0x50 / 0xFF : 1;
			bar.origin.set(0, 0);
			bar.scale.set(BAR_WIDTH, 3);
			bar.setPosition((FlxG.width - BAR_WIDTH) / 2, 675);
			addBar(bar);
			youtubeBar = bar; // la roja, que es la ultima
		}
		for (i => name in ['pause', 'skip', 'volume'])
		{
			var button:FlxSprite = new FlxSprite(60 * i, 650).loadGraphic(Paths.image(HUD + name));
			button.scale.set(0.65, 0.65); // sin updateHitbox, como en el mod
			button.antialiasing = ClientPrefs.data.antialiasing;
			addBar(button);
		}
		youtubeTime = new FlxText(210, 687, 0, '', 20);
		youtubeTime.setFormat(Paths.font('bikini-roboto.ttf'), 20, FlxColor.WHITE);
		addBar(youtubeTime);
		updateYoutubeBar();
	}

	function addBar(spr:FlxSprite)
	{
		spr.scrollFactor.set();
		spr.cameras = [barCam];
		play.add(spr);
	}

	function updateYoutubeBar()
	{
		var length:Float = FlxG.sound.music != null && play.songLength > 0 ? play.songLength : CodenameStage.num(config.songLength);
		if (youtubeBar == null || length <= 0) return;
		var pos:Float = FlxMath.bound(Conductor.songPosition, 0, length);
		youtubeBar.scale.x = Math.round(pos / length * 1000) / 1000 * BAR_WIDTH;
		youtubeBar.visible = youtubeBar.scale.x > 0;
		var text:String = FlxStringUtil.formatTime(pos / 1000) + ' / ' + FlxStringUtil.formatTime(length / 1000);
		if (youtubeTime.text != text) youtubeTime.text = text;
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		updateYoutubeBar();
	}

	// ------------------------------------------------------------------ bite.hx
	/** opencloseDoor: baja o sube en 4 pasos; arriba del todo deja de verse. Mientras se mueve no hace caso. */
	function toggleDoor(door:FlxSprite)
	{
		if (doorsMoving.contains(door)) return;
		doorsMoving.push(door);
		door.visible = true;
		var down:Bool = doorsDown.get(door) == true;
		FlxTween.tween(door, {y: door.y + (down ? -DOOR_TRAVEL : DOOR_TRAVEL)}, stepTime(4), {onComplete: function(_)
		{
			doorsDown.set(door, !down);
			doorsMoving.remove(door);
			if (down) door.visible = false;
		}});
	}

	/** Lo que se ve de un susto: con la carta o el bloque verde, nada (no tapan la pantalla). */
	function scare():Float
		return PlayState.instance.distractionsHidden() ? 0 : 1;

	function jumpscare(show:Bool)
	{
		if (show && scare() <= 0) return;
		bobscare.alpha = black.alpha = show ? 1 : 0;
		if (show) bobscare.animation.play('Jumpscare', true);
		else bobscare.animation.stop();
	}

	/** Enciende un sprite y lo funde en 3 s (los rotulos del principio). */
	function flashAway(spr:FlxSprite)
	{
		spr.alpha = 1;
		FlxTween.tween(spr, {alpha: 0}, 3);
	}

	override function songStep(step:Int)
	{
		var bobnie = lineChars.get(2);
		var piss = lineChars.get(3);
		var gary = lineChars.get(4);
		switch (step)
		{
			case 1:
				fadeAway(blackOverlay, 0.5);
			case 30:
				josejuanlike.alpha = 1;
				josejuanlike.animation.play('josejuan', true);
			case 92: flashAway(fnabTitle);
			case 160: flashAway(helpWanted);
			case 192: flashAway(black);
			case 248:
				dad.alpha = 1;
			case 738:
				FlxTween.tween(dad, {x: bobbyX + 600}, 2, {ease: FlxEase.quadIn});
			case 747:
				juanX = boyfriend.x;
				FlxTween.tween(boyfriend, {x: juanX + 1660}, 2, {ease: FlxEase.quadInOut});
			case 760 | 3138:
				boyfriend.flipX = !boyfriend.flipX;
			case 764:
				bgR.alpha = 1;
				toggleDoor(doorR);
			case 768:
				dad.alpha = 0;
				bobnie.alpha = 1;
				bobnie.x -= 500;
			case 769:
				FlxTween.tween(bobnie, {x: bobnie.x + 500}, 1, {ease: FlxEase.quadOut});
			case 770:
				bgR.alpha = 0;
			case 1216:
				FlxTween.tween(bobnie, {x: bobnie.x - 1000}, 2, {ease: FlxEase.quadIn});
			case 1244:
				bgL.alpha = 1;
				toggleDoor(doorL);
			case 1250:
				bgL.alpha = 0;
			case 1272:
				monitor.alpha = 1;
				monitor.animation.play('cameraFlip', true);
			case 1276:
				camaraBg.alpha = 1;
			case 1280:
				bobnie.alpha = 0;
			case 1786:
				piss.alpha = 1;
				pissScare.alpha = scare();
				camaraBg.alpha = monitor.alpha = 0;
			case 1820 | 1920:
				pissScare.alpha = scare();
			case 1792 | 1824 | 1936:
				pissScare.alpha = 0;
			case 2300:
				toggleDoor(doorR);
				toggleDoor(doorL);
			case 2304:
				piss.alpha = 1;
				FlxTween.tween(piss, {alpha: 0}, 1);
			case 2336:
				gary.alpha = 1;
				gary.x -= 450;
				FlxTween.tween(gary, {x: gary.x + 450}, 10);
			case 2492: garyScare.alpha = scare();
			case 2496: garyScare.alpha = 0;
			case 3136:
				FlxTween.tween(boyfriend, {x: juanX}, 2, {ease: FlxEase.quadInOut});
			case 3165:
				gary.alpha = 0;
				dad.x = bobbyX;
				dad.alpha = 1;
			case 247 | 312 | 314 | 316 | 384 | 400 | 416 | 432 | 442 | 443 | 444 | 640 | 3164 | 3230 | 3231 | 3232 | 3234 | 3236 | 3238 | 3240
				| 3242 | 3244 | 3246 | 3752 | 3754 | 3756 | 3824 | 3840 | 3856 | 3872 | 3882 | 3883 | 3884 | 3944:
				jumpscare(true);
			case 256 | 320 | 386 | 402 | 418 | 434 | 448 | 650 | 3168 | 3252 | 3760 | 3826 | 3842 | 3858 | 3874 | 3888:
				jumpscare(false);
			case 3952:
				win.alpha = 1;
		}
	}
}
