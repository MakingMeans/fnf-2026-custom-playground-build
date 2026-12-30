package states.stages;

import backend.Cards;
import objects.Note;
import states.stages.objects.Drowsiness;

/**
 * Power Hour (FNF 2024 Copy-Paste; tools/ports/copy_paste_songs.py), el dormitorio. De sus scripts:
 *  - bedroom-power.lua: la habitacion por capas; la lampara va delante del rival y la mesilla, delante de BF.
 *  - Evento Kaboom (valores: angulo en que se queda y fuerza): en cada pulso, la pantalla y el HUD se ladean a un lado y a otro y
 *    el HUD da un bote; con fuerza 0 se endereza.
 *  - script.lua: un velo marron de los pulsos 190 a 254 y, del 432 en adelante, el HUD palpita.
 *  - healthMod.lua e iconboopy.lua: el marco rojo de la barra de vida, la letra de los puntos y los iconos que se ladean.
 *  - CameraArrow.lua: se asoma 15 px, y la camara va mas despacio cuando mira al rival.
 *  - Cam Boom Speed, el de esta parte del pack: si la camara ya esta muy cerca, golpea igual.
 * Sin el bote de las flechas de noteMoveOnPress.lua: en el mod, su duracion sale negativa y no se llega a ver.
 *
 * Nuestro: la pared sigue hacia arriba (`moreWall`), que en el mod asomaba el negro por encima del techo.
 * Y (W9, 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md): **quedarse dormido** (Drowsiness): cada 18 s, mas o menos, la pantalla y el audio se apagan
 * y se despierta machacando ESPACIO. Con la carta morada (o su bloque) el HUD, y con el las flechas, ni se ladea ni bota.
 */
@:access(states.PlayState)
class BedroomPowerStage extends CopyPasteStage
{
	/** Cuando entra cada sueno, en ms: al empezar un compas (180 pulsos por minuto) y nunca en lo mas cargado de notas. */
	static final SLEEPY:Array<Float> = [14667, 33333, 50667, 68000, 86667, 108000, 128000, 146667, 164000];
	var sleep:Drowsiness;

	var stars:FlxSprite;
	var veil:FlxSprite;
	var frame:FlxSprite;

	/** Kaboom: en marcha, hacia que lado toca, el angulo en que descansa y la fuerza del golpe. */
	var shaking:Bool;
	var side:Int;
	var restAngle:Float;
	var force:Float;

	override function create()
	{
		super.create();
		// su fnf_loss_sfx no es el del juego: el mod lo pisa en su carpeta (mods/Main/sounds)
		substates.GameOverSubstate.deathSoundName = 'copy-paste/loss-power-hour';
		lean = 15;
		replaySteps = true;
		boomEvery = 4;
		shaking = false;
		side = 1;
		restAngle = 0;
		force = 3;
		var room:FlxSprite = sprite('bedroom/room', -567, -152);
		add(room);
		add(moreWall(room));
		add(sprite('bedroom/bed', 27, 570));
		add(stars = animated('bedroom/stars', 'stars', 950, 250, 24, false));
		veil = hudBox(0, 0, FlxG.width, FlxG.height, 0xFFAB8E6C);
		veil.blend = ADD;
		veil.alpha = 0;
	}

	/** La pared, mas alta: con los golpes del Kaboom la camara sube hasta el techo del dibujo y por arriba asomaba el negro (el usuario, 30/12/2026).
		Son las mismas rayas: una fila de la habitacion, estirada. */
	function moreWall(room:FlxSprite):FlxSprite
	{
		var row:Int = 9; // la primera ya sin el borde
		var wall:FlxSprite = new FlxSprite();
		wall.frames = flixel.graphics.frames.FlxImageFrame.fromGraphic(room.graphic, flixel.math.FlxRect.get(0, row, room.frameWidth, 1));
		wall.scale.set(room.scale.x, WALL);
		wall.updateHitbox();
		wall.setPosition(room.x, room.y + row - WALL);
		wall.scrollFactor.copyFrom(room.scrollFactor);
		return wall;
	}

	static inline final WALL:Int = 420;

	override function createPost()
	{
		super.createPost();
		addBehindBF(sprite('bedroom/lamp', -106, -162, 1.1, 1.2));
		var table:FlxSprite = animated('bedroom/table', 'bedside table', 1120, 460, 24);
		table.scrollFactor.set(1.2, 1.1);
		insert(members.indexOf(boyfriendGroup) + 1, table);
		remove(gfGroup, true); // delante de todo
		insert(members.indexOf(table) + 1, gfGroup);

		useComboText();
		var down:Bool = ClientPrefs.data.downScroll;
		play.healthBar.setPosition(355, down ? 79 : 639);
		play.scoreTxt.y = down ? 22 : 676;
		play.scoreTxt.size = 28;
		hudFont('copypaste-andy.ttf', [play.scoreTxt]);
		frame = sprite('bedroom/healthbar', 310, down ? 73 : 633, 0);
		frame.alpha = play.healthBar.alpha;
		frame.visible = play.healthBar.visible;
		play.uiGroup.insert(play.uiGroup.members.indexOf(play.healthBar) + 1, frame);
		frame.cameras = [camHUD];

		sleep = new Drowsiness(play, SLEEPY);
		play.itemRevive = sleep.revive;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (sleep != null) sleep.update(elapsed);
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (sleep != null && Std.isOfType(SubState, substates.GameOverSubstate)) sleep.release();
	}

	override function destroy()
	{
		if (sleep != null) sleep.release();
		super.destroy();
	}

	/** Carta o bloque morado: el HUD entero (las flechas van dentro) se queda quieto. */
	function stillHud():Bool
	{
		if (!Cards.on('purple') && !play.blockOn('purple')) return false;
		FlxTween.cancelTweensOf(camHUD, ['angle', 'x', 'y']);
		camHUD.angle = camHUD.x = camHUD.y = 0;
		return true;
	}

	override function focused()
	{
		super.focused();
		if (focus == CopyPasteStage.OPPONENT) play.cameraSpeed = 0.5;
	}

	override function leanTo(note:Note)
	{
		super.leanTo(note);
		play.cameraSpeed = 1;
	}

	override function bump(game:Float, hud:Float)
	{
		if (!ClientPrefs.data.camZooms) return;
		if (camGame.zoom >= 1.35)
		{
			game = 0.025 * boomPower;
			hud = 0.03 * boomPower;
		}
		camGame.zoom += game;
		camHUD.zoom += hud;
	}

	override function beatHit()
	{
		super.beatHit();
		stars.animation.play('idle', true);
		tilt();

		var turn:Float = curBeat % 2 == 0 ? -20 : 20;
		for (icon in [play.iconP1, play.iconP2])
		{
			FlxTween.cancelTweensOf(icon, ['angle']);
			icon.angle = icon == play.iconP1 ? turn : -turn;
			FlxTween.tween(icon, {angle: 0}, Conductor.crochet / 1000, {ease: FlxEase.circOut});
		}

		switch (curBeat)
		{
			case 190: FlxTween.tween(veil, {alpha: 0.25}, 2);
			case 254: FlxTween.tween(veil, {alpha: 0}, 1.6);
			case 432: FlxTween.tween(camHUD, {alpha: 0.8}, 1.3, {ease: FlxEase.sineInOut, type: PINGPONG});
		}
	}

	// ------------------------------------------------------------------ Kaboom
	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName != 'Kaboom') return;
		restAngle = flValue1 == null ? 0 : flValue1;
		force = flValue2 == null ? 0 : flValue2;
		shaking = force != 0;
		if (shaking) return;
		for (cam in [camGame, camHUD])
		{
			FlxTween.cancelTweensOf(cam, ['angle', 'x', 'y']);
			FlxTween.tween(cam, {angle: 0, x: 0, y: 0}, 1, {ease: FlxEase.sineInOut});
		}
	}

	function tilt()
	{
		if (!shaking) return;
		side = curBeat % 2 == 0 ? 1 : -1;
		for (cam in (stillHud() ? [camGame] : [camHUD, camGame]))
		{
			FlxTween.cancelTweensOf(cam, ['angle', 'x']);
			cam.angle = side * force;
			FlxTween.tween(cam, {angle: side * restAngle}, Conductor.stepCrochet * 0.002, {ease: FlxEase.circOut});
			FlxTween.tween(cam, {x: -side * restAngle}, Conductor.crochet * 0.001);
		}
	}

	override function stepHit()
	{
		if (!shaking || curStep % 2 != 0) return;
		var up:Bool = curStep % 4 == 0;
		var time:Float = Conductor.stepCrochet * 0.002;
		if (!stillHud())
		{
			FlxTween.cancelTweensOf(camHUD, ['y']);
			FlxTween.tween(camHUD, {y: up ? -6 * force : 0}, time, {ease: up ? FlxEase.circOut : FlxEase.sineIn});
		}
		// la altura de la camara la llevan estos tweens, como en el mod: sube hasta el techo mientras dura
		FlxTween.cancelTweensOf(camGame.scroll);
		FlxTween.tween(camGame.scroll, {y: up ? 12 : 0}, time, {ease: FlxEase.sineIn});
	}

	override function updatePost(elapsed:Float)
	{
		super.updatePost(elapsed);
		frame.alpha = play.healthBar.alpha;
		// ladeada, la camara no llega a las esquinas: se agranda lo justo
		var angle:Float = Math.abs(camGame.angle) * Math.PI / 180;
		var cover:Float = Math.cos(angle) + Math.sin(angle) * FlxG.width / FlxG.height + Math.abs(camGame.x) * 2 / FlxG.width;
		camGame.flashSprite.scaleX = camGame.flashSprite.scaleY = cover;
	}
}
