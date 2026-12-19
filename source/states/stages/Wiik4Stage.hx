package states.stages;

import flixel.text.FlxText;
import objects.Note;

/**
 * Night of Nights (Classic) (FNF 2024 Copy-Paste, Psych 0.7.2h; tools/ports/copy_paste.py), escenario "wiik4": Sakuya sobre
 * unas rocas que flotan en el mar de noche. Las capas van en stages/wiik4.json; aqui, lo que hacian sus scripts:
 *  - wiik4.lua y aaa.lua: las dos rocas sueltas suben y bajan 100 px, y cada nota de Sakuya quita vida (0,009 si queda mas
 *    de 0,1 y otros 0,003 si queda mas de 0,4).
 *  - INTRO.lua: el rotulo "A classic - Night Of Nights" entra por la derecha al empezar la musica y se va a los 5 s.
 *  - combo_counter_v110.lua: el combo, en un texto arriba y en el centro en vez de en numeros.
 *  - Evento Set Cam Zoom (el zoom de la camara), badapplelol (fondo blanco y todos en negro) y Cinematics (dos barras
 *    negras, las flechas hacia dentro y fuera el resto del HUD).
 * Cambio respecto al mod: al volver de badapplelol, la barra de vida recupera sus dos colores (en el mod se quedaba blanca
 * entera hasta el final, porque tenia de blanco las dos mitades).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class Wiik4Stage extends BaseStage
{
	static inline final KEY:String = 'copy-paste';
	static inline final BAR:Int = 120;

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	var rocks:Array<FlxSprite>;
	var rocksY:Array<Float>;
	var white:FlxSprite;
	var barTop:FlxSprite;
	var barBottom:FlxSprite;
	/** Cinematics: 0 nada, 1 dentro y 2 fuera, y su velocidad. */
	var cinema:Int;
	var cinemaSpeed:Float;
	var banner:FlxSprite;
	var bannerText:FlxText;
	var comboTxt:FlxText;
	var comboTween:FlxTween;
	var comboScale:FlxTween;
	var tints:Array<FlxTween>;

	override function create()
	{
		cinema = 0;
		cinemaSpeed = 0.5;
		tints = [];
		play.songCard = false; // el rotulo es el del mod

		// las barras, detras de las flechas y del resto del HUD
		barTop = addBar(-BAR);
		barBottom = addBar(FlxG.height);
	}

	function addBar(y:Float):FlxSprite
	{
		var bar:FlxSprite = new FlxSprite(0, y).makeGraphic(1, 1, FlxColor.BLACK);
		bar.scale.set(FlxG.width, BAR);
		bar.updateHitbox();
		bar.scrollFactor.set();
		bar.cameras = [camHUD];
		add(bar);
		return bar;
	}

	override function createPost()
	{
		rocks = [for (name in ['rightrock', 'leftrock']) play.variables.get(name)];
		// en el JSON van recortadas: lo que suman a la y del mod (600)
		rocksY = [for (rock in rocks) rock.y - 600];
		moveRocks();

		white = new FlxSprite(-100, -100).makeGraphic(1, 1, FlxColor.WHITE);
		white.scale.set(5000, 5000);
		white.updateHitbox();
		white.scrollFactor.set();
		white.alpha = 0;
		insert(members.indexOf(gfGroup), white);

		banner = new FlxSprite(1400, 450).loadGraphic(Paths.image('$KEY/musicBar'));
		bannerText = new FlxText(1400, 450, 0, 'A classic - Night Of Nights', 40);
		bannerText.setFormat(Paths.font('copypaste-comic.ttf'), 40, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		bannerText.borderSize = 2;
		for (spr in [banner, bannerText])
		{
			spr.alpha = 0.7;
			spr.scrollFactor.set();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.cameras = [camOther];
			add(spr);
		}

		play.useModHealth(); // lo que quita Sakuya cuenta con la cura de Psych 0.7
		play.showComboNum = false;
		// donde iba el aviso de BOTPLAY de Psych 0.7 (con downscroll, bajo los puntos)
		var y:Float = ClientPrefs.data.downScroll ? play.scoreTxt.y + (play.cpuControlled ? 460 : 50) : play.timeBar.y + (play.cpuControlled ? 115 : 55);
		comboTxt = new FlxText(0, y, 400, '', 42);
		comboTxt.setFormat(Paths.font('vcr.ttf'), 42, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		comboTxt.borderSize = 3;
		comboTxt.scrollFactor.set();
		comboTxt.screenCenter(X);
		comboTxt.cameras = [camHUD];
		comboTxt.visible = !ClientPrefs.data.hideHud;
		add(comboTxt);
	}

	override function startSong()
	{
		slideBanner(550, 1);
		new FlxTimer().start(5, function(_) slideBanner(1300, 1.5));
	}

	function slideBanner(x:Float, time:Float)
	{
		FlxTween.tween(banner, {x: x}, time, {ease: FlxEase.circInOut});
		FlxTween.tween(bannerText, {x: x + 80}, time, {ease: FlxEase.circInOut});
	}

	override function updatePost(elapsed:Float)
	{
		if (play.paused) return;
		moveRocks();
		if (cinema != 0) updateCinematics(elapsed);
	}

	function moveRocks()
	{
		var beat:Float = Conductor.songPosition / 5000 * (Conductor.bpm / 60);
		for (i => rock in rocks) rock.y = rocksY[i] + 200 + 100 * Math.sin(beat * Math.PI);
	}

	/** El mod vuelve a lanzar sus tweens en cada fotograma desde donde estan: se acercan a su sitio cada vez mas despacio. */
	function updateCinematics(elapsed:Float)
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var inside:Bool = cinema == 1;
		var move:Float = 1 - Math.exp(-elapsed * play.playbackRate / cinemaSpeed);
		var fade:Float = 1 - Math.exp(-elapsed * play.playbackRate / 0.1);
		barTop.y = FlxMath.lerp(barTop.y, inside ? 0 : -BAR, move);
		barBottom.y = FlxMath.lerp(barBottom.y, inside ? FlxG.height - BAR : FlxG.height, move);

		var strumY:Float = down ? (inside ? 480 : 570) : (inside ? 130 : 50);
		for (strum in play.strumLineNotes) strum.y = FlxMath.lerp(strum.y, strumY, move);

		var health:Float = inside ? 0 : ClientPrefs.data.healthBarAlpha;
		var rest:Float = inside ? 0 : 1;
		play.healthBar.alpha = FlxMath.lerp(play.healthBar.alpha, health, fade);
		play.iconP1.alpha = FlxMath.lerp(play.iconP1.alpha, health, fade);
		play.iconP2.alpha = FlxMath.lerp(play.iconP2.alpha, health, fade);
		play.scoreTxt.alpha = FlxMath.lerp(play.scoreTxt.alpha, rest, fade);
		play.timeBar.alpha = FlxMath.lerp(play.timeBar.alpha, rest, fade);
		play.timeTxt.alpha = FlxMath.lerp(play.timeTxt.alpha, rest, fade);
	}

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Set Cam Zoom':
				if (flValue1 != null) play.defaultCamZoom = flValue1;
			case 'badapplelol':
				silhouettes(value1 == 'a', flValue2 == null ? 0.5 : flValue2);
			case 'Cinematics':
				cinema = flValue1 == null ? 0 : Std.int(flValue1);
				cinemaSpeed = flValue2 == null ? 0.5 : flValue2;
		}
	}

	function silhouettes(on:Bool, time:Float)
	{
		for (tween in tints) tween.cancel();
		tints = [FlxTween.tween(white, {alpha: on ? 1 : 0}, time)];
		for (spr in ([boyfriend, dad, gf, play.iconP1, play.iconP2] : Array<FlxSprite>))
			if (spr != null) tint(spr, on ? FlxColor.BLACK : FlxColor.WHITE, time);
		// la barra lleva los colores de los dos en sus mitades
		tint(play.healthBar.leftBar, on ? FlxColor.BLACK : barColor(dad), time);
		tint(play.healthBar.rightBar, on ? FlxColor.BLACK : barColor(boyfriend), time);
	}

	function tint(spr:FlxSprite, to:FlxColor, time:Float)
		tints.push(FlxTween.color(spr, time, spr.color, to));

	static inline function barColor(char:objects.Character):FlxColor
		return FlxColor.fromRGB(char.healthColorArray[0], char.healthColorArray[1], char.healthColorArray[2]);

	override function goodNoteHit(note:Note)
	{
		if (note.isSustainNote) return;
		if (comboTween != null) comboTween.cancel();
		if (comboScale != null) comboScale.cancel();
		comboTxt.text = 'COMBO\n${play.combo}';
		comboTxt.alpha = 1;
		comboTxt.scale.set(1.6, 1.6);
		comboScale = FlxTween.tween(comboTxt.scale, {x: 1, y: 1}, 0.7, {ease: FlxEase.expoOut});
		comboTween = FlxTween.tween(comboTxt, {alpha: 0}, 0.5);
	}

	override function opponentNoteHit(note:Note)
	{
		if (play.health > 0.4) play.drainHealth(0.003);
		if (play.health > 0.1) play.drainHealth(0.009);
	}
}
