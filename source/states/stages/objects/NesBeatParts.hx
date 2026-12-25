package states.stages.objects;

import flixel.addons.display.FlxBackdrop;
import flixel.util.FlxAxes;

/**
 * Piezas sueltas del escenario de Unbeatable (nesbeat de Mario's Madness) que no necesitan el resto de la clase:
 * el trío de iconos del final, la barra de fuego y las dos columnas de cabezas con rayos del "hardstyle".
 * Nada de campos con valor inicial en los escenarios: aquí sí se puede (son clases normales).
 */
class NesBeatIcons
{
	/** Mr. SYS, el cazador y Bowser: sustituyen al icono del rival en el último nivel (iconLG / iconW4 / iconY0 del mod). */
	public var sys:FlxSprite;
	public var hunter:FlxSprite;
	public var bowser:FlxSprite;
	/** Sitio de cada uno respecto al icono del rival; el evento 33 los va rotando. */
	public var pos1:FlxPoint = FlxPoint.get(0, 0);
	public var pos2:FlxPoint = FlxPoint.get(-85, 50);
	public var pos3:FlxPoint = FlxPoint.get(-85, -50);

	public function new(camHUD:FlxCamera)
	{
		sys = load('icon-unbeatable-sys', camHUD);
		hunter = load('icon-unbeatable-hunter', camHUD);
		bowser = load('icon-unbeatable-koopa', camHUD);
	}

	static function load(name:String, cam:FlxCamera):FlxSprite
	{
		var graphic = Paths.image('icons/' + name);
		var icon:FlxSprite = new FlxSprite().loadGraphic(graphic);
		icon.loadGraphic(graphic, true, Math.floor(icon.width / 2), Math.floor(icon.height));
		icon.animation.add('win', [0], 10, true);
		icon.animation.add('lose', [1], 10, true);
		icon.cameras = [cam];
		icon.antialiasing = ClientPrefs.data.antialiasing;
		icon.visible = false;
		return icon;
	}

	/** Cada fotograma, igual que el mod: junto al icono del rival, con su tamaño y cara de ganar o perder según la vida. */
	public function update(rival:FlxSprite, health:Float)
	{
		sys.setPosition(rival.x + pos1.x, rival.y + pos1.y);
		hunter.setPosition(rival.x + pos2.x, rival.y + pos2.y);
		bowser.setPosition(rival.x + pos3.x, rival.y + pos3.y);
		var anim:String = health < 1.6 ? 'win' : 'lose';
		for (icon in [sys, hunter, bowser])
		{
			icon.scale.set(rival.scale.x, rival.scale.y);
			if (icon.animation.curAnim == null || icon.animation.curAnim.name != anim) icon.animation.play(anim);
		}
	}

	public function destroy()
	{
		for (point in [pos1, pos2, pos3]) point.put();
	}
}

/**
 * La barra de fuego del nivel 4 (firebar del mod): gira 90° cada vez que acaba su animación y, según el ángulo y el
 * fotograma, quita vida a BF mientras tenga más que el mínimo de esa posición (nunca lo mata).
 */
class NesBeatFireBar extends BGSprite
{
	/** [ángulo, fotograma desde, fotograma hasta, vida mínima] de las posiciones en que quema. */
	static final BURN:Array<Array<Float>> = [[270, 2, 7, 1.9], [0, 0, 2, 1.7], [0, 3, 4, 1.5], [0, 5, 7, 1], [90, 0, 3, 1.3]];

	var iconTween:FlxTween;

	public function new(camHUD:FlxCamera)
	{
		super('unbeatable/firebar', 80, 750, 1.1, 1.1, ['firebar loop'], false);
		setGraphicSize(Std.int(width * 6));
		updateHitbox();
		antialiasing = false;
		visible = false;
		animation.addByPrefix('loop', 'firebar loop', 10, false);
		animation.play('loop');
		cameras = [camHUD];
	}

	/** Un fotograma. Devuelve true si está quemando (para sacudir el icono de BF). */
	public function tick(play:PlayState, elapsed:Float):Bool
	{
		if (animation.curAnim != null && animation.curAnim.finished)
		{
			animation.play('loop');
			angle = angle >= 270 ? 0 : angle + 90;
		}
		if (!visible) return false;

		for (burn in BURN)
		{
			if (angle != burn[0] || animation.frameIndex < burn[1] || animation.frameIndex > burn[2]) continue;
			if (play.health <= burn[3]) return false;
			play.health -= elapsed * 2 * play.healthLoss; // la carta roja multiplica lo que se pierde
			var beat:Float = 1 / (Conductor.bpm / 60);
			if (iconTween != null) iconTween.cancel();
			iconTween = FlxTween.angle(play.iconP1, FlxG.random.float(-20, 20), 0, beat, {ease: FlxEase.backOut});
			FlxTween.color(play.iconP1, beat, 0xFF3B3B3B, FlxColor.WHITE, {ease: FlxEase.circOut});
			return true;
		}
		return false;
	}
}

/**
 * Las dos columnas de cabezas (y los rayos de al lado) del "hardstyle" y del último nivel (ycbuHeadL/R y
 * ycbuLightningL/R): bajan y suben sin parar por los lados de la pantalla, en la cámara de encima del juego.
 */
class NesBeatSides
{
	public var headL:FlxBackdrop;
	public var headR:FlxBackdrop;
	public var lightL:BGSprite;
	public var lightR:BGSprite;

	public function new(cam:FlxCamera)
	{
		lightL = light(cam, false);
		lightR = light(cam, true);
		headL = head(cam, true);
		headR = head(cam, false);
		headL.velocity.set(0, 600);
		headR.velocity.set(0, -600);
		placeHeads();
		placeLights();
	}

	function light(cam:FlxCamera, flip:Bool):BGSprite
	{
		var spr:BGSprite = new BGSprite('unbeatable/ycbu_lightning', 0, 0, 1, 1, ['lightning'], true);
		spr.animation.addByPrefix('idle', 'lightning', 15, true);
		spr.animation.play('idle', true);
		spr.flipY = flip;
		spr.screenCenter(XY);
		spr.visible = false;
		spr.cameras = [cam];
		return spr;
	}

	function head(cam:FlxCamera, flip:Bool):FlxBackdrop
	{
		var spr:FlxBackdrop = new objects.EvenBackdrop(null, FlxAxes.Y);
		spr.frames = Paths.getSparrowAtlas('unbeatable/YouCannotBeatUS_Fellas_Assets');
		spr.animation.addByPrefix('LOL', 'Rotat e', 24, true);
		spr.animation.addByPrefix('gyromite', 'Bird Up', 24, false);
		spr.animation.addByPrefix('lakitu', 'Lakitu', 24, false);
		spr.animation.play('LOL', true);
		spr.updateHitbox();
		spr.scale.set(0.6, 0.6);
		spr.flipX = flip;
		spr.visible = false;
		spr.cameras = [cam];
		return spr;
	}

	/** Cabezas en su lado (el create y el evento 28/7 del mod). */
	public function placeHeads()
	{
		headL.screenCenter(X);
		headL.x -= 450;
		headR.screenCenter(X);
		headR.x += 445;
	}

	/** Rayos en su lado (el create y el evento 28/1 del mod). */
	public function placeLights()
	{
		lightL.screenCenter(X);
		lightL.x -= 440;
		lightR.screenCenter(X);
		lightR.x += 455;
	}

	public function show(on:Bool)
	{
		lightL.visible = lightR.visible = headL.visible = headR.visible = on;
	}
}
