package states.stages;

import flixel.text.FlxText;
import objects.Note;

/**
 * Blackened (FNF 2024 Copy-Paste, que la trae de FNF: Non-Stop Debate; tools/ports/copy_paste_songs.py), el juicio de
 * Danganronpa V3. De sus scripts (trialgrounds.lua, script.lua, Change Subtitles.lua, customUI.lua y camNoteMovement.lua):
 *  - El tribunal con los demas alumnos y sus atriles; kaito, delante, se aparta un poco cuando la camara mira a Kokichi.
 *  - "Mass panic debate" (pasos 976-1232 y 1872-2128): todo en rojo, golpes de camara en cada pulso y las barras, a medias.
 *  - Paso 1240: los ojos de los dos cruzan la pantalla; en el 1248 se van todos por los lados y baja Monokuma; del 1312 en
 *    adelante, el duelo de cerca ("rebuttal showdown"); en el 2256 Monokuma se va y en el 2512, la imagen del final.
 *  - Subtitulos de los dos.
 *  - Una de cada cien veces, en vez de Kokichi sale Nagito.
 * El mod sacaba errores de Lua encima de la cancion (encendia luaDebugMode y sus scripts usaban un texto, un sprite y
 * funciones que no existian, y el del combo se rompia en cada nota): esto no pasa por Lua, asi que no los hay.
 */
@:access(states.PlayState)
class TrialgroundsStage extends CopyPasteStage
{
	static inline final BLACKBAR:Int = 104;
	static inline final FPS:Int = 14;

	var court:FlxSprite;
	var courtPanic:FlxSprite;
	var courtRebuttal:FlxSprite;
	var light:FlxSprite;
	var lightPanic:FlxSprite;
	var kaito:FlxSprite;
	var students:Array<FlxSprite>;
	/** Los que salen por la izquierda y por la derecha en el paso 1248. */
	var goLeft:Array<FlxSprite>;
	var goRight:Array<FlxSprite>;
	var eyesKokichi:FlxSprite;
	var eyesShuichi:FlxSprite;
	var endScreen:FlxSprite;
	var black:FlxSprite;
	public var subtitles:FlxText;
	var kaitoTween:FlxTween;
	var barTweens:Array<FlxTween>;
	var panic:Bool;
	var playerIsGF:Bool;

	override function create()
	{
		super.create();
		substates.GameOverSubstate.deathSoundName = 'copy-paste/horn'; // el bocinazo de su script.lua al morir
		lean = 12.5;
		replaySteps = true;
		panic = playerIsGF = false;
		barTweens = [];

		add(court = big('court', -510, 0.6, 0.8, 1.1));
		add(courtPanic = big('court-panic', -510, 0.8, 0.8, 1.1));
		add(courtRebuttal = big('court-rebuttal', -420, 0.8, 0.8, 1.1));
		courtPanic.visible = false;
		courtRebuttal.alpha = 0;

		var himiko:FlxSprite = student('himiko', 'himiko', -550, -75);
		var tenko:FlxSprite = student('tenko', 'tenki', 500, -350);
		var kiibo:FlxSprite = student('kiibo', 'kiibo', 1300, -300);
		kaito = student('kaito', 'kaito', -450, 0);
		students = [himiko, tenko, kiibo, kaito];
		var stands:Array<FlxSprite> = [for (at in [[-525, 425], [675, 350], [1275, 400]]) sprite('trialgrounds/stand', at[0], at[1])];
		stands[2].flipX = true;
		for (spr in [himiko, stands[0], tenko, stands[1], kiibo, stands[2]]) add(spr);
		goLeft = [himiko, stands[0], kaito];
		goRight = [tenko, stands[1], kiibo, stands[2]];

		// en el HUD, detras de las flechas
		add(endScreen = sprite('trialgrounds/end', 0, 0, 0));
		black = hudBox(0, 0, FlxG.width, FlxG.height);
		barTop = hudBox(0, 0, FlxG.width, BLACKBAR);
		barBottom = hudBox(0, FlxG.height - BLACKBAR, FlxG.width, BLACKBAR);
		add(eyesKokichi = sprite('trialgrounds/eyecatch-kokichi', -FlxG.width, BLACKBAR, 0));
		add(eyesShuichi = sprite('trialgrounds/eyecatch-shuichi', FlxG.width, BLACKBAR + eyesKokichi.height, 0));
		for (spr in [endScreen, eyesKokichi, eyesShuichi]) spr.cameras = [camHUD];
		endScreen.visible = false;
	}

	function big(name:String, x:Float, scrollX:Float, scrollY:Float, scale:Float):FlxSprite
	{
		var spr:FlxSprite = sprite('trialgrounds/$name', x, -400, scrollX, scrollY);
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		return spr;
	}

	inline function student(name:String, prefix:String, x:Float, y:Float):FlxSprite
		return animated('trialgrounds/$name', prefix, x, y, FPS);

	override function createPost()
	{
		super.createPost();
		// Monokuma baja por detras de Kokichi, y el atril de Kokichi va delante de el
		remove(dadGroup, true);
		addBehindGF(dadGroup);
		var standKokichi:FlxSprite = sprite('trialgrounds/stand', 75, 400);
		insert(members.indexOf(gfGroup) + 1, standKokichi);
		goLeft.push(standKokichi);

		add(kaito);
		add(light = big('light', -505, 1.1, 1.1, 1.2));
		add(lightPanic = big('light-panic', -505, 1.1, 1.1, 1.2));
		light.blend = lightPanic.blend = ADD;
		lightPanic.visible = false;

		subtitles = new FlxText(0, 500, FlxG.width, '', 28);
		subtitles.setFormat(Paths.font('vcr.ttf'), 28, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		subtitles.borderSize = 2;
		subtitles.scrollFactor.set();
		subtitles.cameras = [camOther];
		add(subtitles);

		hudFont('copypaste-despair.ttf', [play.scoreTxt, play.botplayTxt, play.timeTxt]);
		useComboText();
		rival('cp-kokichi', 0xFFCC3AF3);
		if (FlxG.random.bool(1))
		{
			play.triggerEvent('Change Character', 'gf', 'cp-nagito', 0);
			rival('cp-nagito', 0xFF42C458);
		}
	}

	/** El icono y el color del rival: el de Kokichi, que es la GF, no el de Monokuma. */
	function rival(icon:String, color:FlxColor)
	{
		play.iconP2.changeIcon(icon);
		play.healthBar.setColors(color, 0xFF386DEE);
	}

	override function focused()
	{
		super.focused();
		if (curStep > 1248) return;
		var bf:Bool = focus == CopyPasteStage.PLAYER;
		play.defaultCamZoom = bf ? 0.72 : 0.8;
		if (kaitoTween != null) kaitoTween.cancel();
		kaitoTween = FlxTween.tween(kaito, {alpha: bf ? 1 : 0.6}, 0.4, {ease: FlxEase.sineInOut});
	}

	override function beatHit()
	{
		super.beatHit();
		if (curBeat % 2 == 0)
			for (spr in students) if (spr.exists) spr.animation.play('idle', true);
		if (panic) bump(0.06, 0.04);
	}

	override function stepHit()
	{
		switch (curStep)
		{
			case 1:
				zoomTo(0.65, 6, FlxEase.quintOut);
				FlxTween.tween(black, {alpha: 0}, 3, {ease: FlxEase.sineInOut});
			case 256:
				zoomTo(1, 0.25, FlxEase.quadIn, true);
			case 976:
				panicDebate(true, false);
			case 1128 | 1192:
				zoomTo(1, 0.3, FlxEase.sineOut, true);
			case 1152 | 1216:
				zoomTo(1.05, 0.3, FlxEase.sineOut, true);
			case 1232:
				panicDebate(false, false);
			case 1240:
				for (spr in [eyesKokichi, eyesShuichi]) FlxTween.tween(spr, {x: 0}, 0.6, {ease: FlxEase.expoOut});
			case 1244:
				lean = 0;
				for (i => spr in [eyesKokichi, eyesShuichi])
				{
					FlxTween.cancelTweensOf(spr);
					FlxTween.tween(spr, {x: i == 0 ? FlxG.width : -FlxG.width}, 0.4, {ease: FlxEase.expoIn});
				}
			case 1248:
				startShowdown();
			case 1301:
				play.health = 1;
				play.iconP2.changeIcon('cp-monokuma');
				FlxTween.cancelTweensOf(camHUD, ['alpha']);
				FlxTween.tween(camHUD, {alpha: 1}, 1, {ease: FlxEase.sineInOut});
			case 1312:
				playerIsGF = true;
				FlxTween.tween(gfGroup, {x: 150}, 1, {ease: FlxEase.sineOut});
			case 1328:
				FlxTween.tween(boyfriendGroup, {x: 1000}, 1, {ease: FlxEase.sineOut});
			case 1356:
				lean = 12.5;
			case 1872:
				panicDebate(true, true);
			case 2112:
				playerIsGF = false;
			case 2128:
				panicDebate(false, true);
			case 2240:
				zoomTo(1.1, 1.6, FlxEase.sineInOut);
			case 2256:
				FlxTween.tween(dadGroup, {x: -1200}, 2, {ease: FlxEase.expoOut});
				play.iconP1.changeIcon('cp-shuichi');
				rival('cp-kokichi', 0xFFCC3AF3);
			case 2448:
				zoomTo(1.2, 6.6, FlxEase.sineInOut);
			case 2512:
				if (ClientPrefs.data.flashing) camHUD.flash(FlxColor.WHITE, 0.6, null, true);
				if (ClientPrefs.data.camZooms) camHUD.zoom += 3.5;
				endScreen.visible = true;
			case 2544:
				FlxTween.tween(black, {alpha: 1}, 6, {ease: FlxEase.sineInOut});
		}
	}

	/** El "rebuttal showdown": se van todos por los lados y baja Monokuma; BF y Kokichi vuelven de cerca. */
	function startShowdown()
	{
		for (spr in goLeft.concat([cast gfGroup])) FlxTween.tween(spr, {x: -1000}, 0.8, {ease: FlxEase.expoIn});
		for (spr in goRight.concat([cast boyfriendGroup])) FlxTween.tween(spr, {x: 1700}, 0.8, {ease: FlxEase.expoIn});
		new FlxTimer().start(0.85, function(_) for (spr in goLeft.concat(goRight)) spr.kill());
		FlxTween.tween(camHUD, {alpha: 0}, 1.8, {ease: FlxEase.sineInOut});
		FlxTween.tween(dadGroup, {y: -360}, 3, {ease: FlxEase.sineOut});
		FlxTween.tween(courtRebuttal, {alpha: 1}, 3, {ease: FlxEase.sineInOut});
		moveBars(-BLACKBAR, 1.5);
	}

	function moveBars(y:Float, time:Float)
	{
		for (tween in barTweens) tween.cancel();
		barTweens = [
			FlxTween.tween(barTop, {y: y}, time, {ease: FlxEase.expoOut}),
			FlxTween.tween(barBottom, {y: FlxG.height - BLACKBAR - y}, time, {ease: FlxEase.expoOut})
		];
	}

	function panicDebate(on:Bool, showdown:Bool)
	{
		if (ClientPrefs.data.flashing) camGame.flash(FlxColor.WHITE, 0.6, null, true);
		panic = on;
		courtPanic.visible = lightPanic.visible = on;
		(showdown ? courtRebuttal : court).visible = light.visible = !on;
		// en el duelo ya no hay barras: las dejo fuera
		if (!showdown) moveBars(on ? -52 : 0, 2);
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (focus == CopyPasteStage.GIRLFRIEND && playerIsGF) leanTo(note);
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		super.eventCalled(eventName, value1, value2, flValue1, flValue2, strumTime);
		if (eventName != 'Change Subtitles') return;
		subtitles.text = value1;
		subtitles.size = flValue2 == null ? 28 : Std.int(flValue2);
	}
}
