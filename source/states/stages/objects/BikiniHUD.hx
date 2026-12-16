package states.stages.objects;

import flixel.text.FlxText.FlxTextFormat;
import objects.Note;

/**
 * HUD de Bikini Horrors (songs/PlayScripts.hx del mod, "Thanks Nex", 15/12/2026). Es el HUD normal de Codename con:
 *  - Los tres textos (precision, fallos, puntuacion) en KrabbyPatty a 75 escalados a 0.2, blancos con borde negro de 7,
 *    en fila desde x = 390 (cada uno 10 px despues del anterior) a la altura de la barra de vida + 30. Codename voltea
 *    camHUD en downscroll: aqui se coloca ya volteado.
 *  - Sin barra de tiempo. La barra de vida y los iconos son los de Psych (los de Codename son iguales).
 *  - Calificaciones y numeros del combo (images/bikini/score, a 0.5) en camHUD, en el sitio del comboGroup del mod
 *    (FlxG.width / 2 - 57, 120): al salir se quedan quietos, encogen a un 70-90 % en 0.075-0.125 s y despues a un 40 %
 *    mientras se apagan en 0.355 s (circInOut los dos).
 * La precision va como en Codename: "Accuracy:93.12% - A", con la letra en su color.
 */
@:access(states.PlayState)
class BikiniHUD
{
	public static inline final FONT:String = 'bikini-krabbypatty.otf';
	static inline final RATING_SCALE:Float = 0.5;
	static inline final NUM_SCALE:Float = 0.5;
	static inline final POOL:Int = 40;
	/** Codename: [precision minima, letra, color]. */
	static final LETTERS:Array<Array<Dynamic>> = [
		[0, 'F', 0xFFFF4444], [0.5, 'E', 0xFFFF8844], [0.7, 'D', 0xFFFFAA44], [0.8, 'C', 0xFFFFFF44],
		[0.85, 'B', 0xFFAAFF44], [0.9, 'A', 0xFF88FF44], [0.95, 'S', 0xFF44FFFF], [1, 'S++', 0xFF44FFFF]
	];

	var play:PlayState;
	public var accuracyTxt:FlxText;
	public var missesTxt:FlxText;
	public var scoreTxt:FlxText;
	var pool:Array<FlxSprite> = [];
	var next:Int = 0;
	var lastAccuracy:String = null;
	var downscroll:Bool;
	/** Posicion del comboGroup del mod (en camHUD). */
	public var comboX:Float = FlxG.width / 2 - 57;
	public var comboY:Float = 120;
	public var ratingsEnabled:Bool = true;

	public function new(play:PlayState)
	{
		this.play = play;
		downscroll = ClientPrefs.data.downScroll;
		var x:Float = 390;
		var barY:Float = FlxG.height * 0.9; // healthBarBG de Codename
		for (i in 0...3)
		{
			var txt:FlxText = new FlxText(0, 0, (601 - 100) * 2, '', 75); // ancho del healthBarBG - 100, por 2
			txt.setFormat(Paths.font(FONT), 75, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			txt.borderSize = 7;
			txt.scale.set(0.2, 0.2);
			txt.antialiasing = ClientPrefs.data.antialiasing;
			txt.scrollFactor.set();
			txt.text = 'Score:0';
			txt.updateHitbox();
			txt.x = x;
			x += txt.width + 10;
			txt.y = downscroll ? FlxG.height - (barY + 30) - txt.height : barY + 30;
			txt.cameras = [play.camHUD];
			play.uiGroup.add(txt);
			switch (i)
			{
				case 0: accuracyTxt = txt;
				case 1: missesTxt = txt;
				default: scoreTxt = txt;
			}
		}
		for (i in 0...POOL)
		{
			var spr:FlxSprite = new FlxSprite();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.scrollFactor.set();
			spr.cameras = [play.camHUD];
			spr.kill();
			play.add(spr);
			pool.push(spr);
		}
		// lo de Psych que sustituye este HUD
		play.scoreTxt.visible = false;
		play.timeBar.visible = play.timeTxt.visible = false;
		play.showRating = play.showComboNum = play.showCombo = false;
		updateTexts();
		if (ClientPrefs.data.hideHud)
			for (txt in [accuracyTxt, missesTxt, scoreTxt]) txt.visible = false;
	}

	/** Lo que mueve "Change HUD Alpha" (sin las flechas): barra, iconos y textos. */
	public function hudElements():Array<FlxSprite>
		return [play.healthBar, play.iconP1, play.iconP2, scoreTxt, accuracyTxt, missesTxt];

	public function update(elapsed:Float)
	{
		updateTexts();
	}

	function updateTexts()
	{
		var score:String = 'Score:' + play.songScore;
		if (scoreTxt.text != score) scoreTxt.text = score;
		var misses:String = 'Misses:' + play.songMisses;
		if (missesTxt.text != misses) missesTxt.text = misses;

		var accuracy:String;
		var letter:String = '[N/A]';
		var letterColor:FlxColor = 0xFF888888;
		if (play.totalPlayed <= 0) accuracy = '-%';
		else
		{
			var percent:Float = play.ratingPercent;
			accuracy = (Math.round(percent * 10000) / 100) + '%';
			for (r in LETTERS)
				if (percent >= r[0])
				{
					letter = r[1];
					letterColor = r[2];
				}
		}
		var full:String = 'Accuracy:$accuracy - $letter';
		if (full == lastAccuracy) return;
		lastAccuracy = full;
		accuracyTxt.text = full;
		accuracyTxt.clearFormats();
		accuracyTxt.addFormat(new FlxTextFormat(letterColor), full.length - letter.length, full.length);
	}

	// ------------------------------------------------------------------ calificaciones (displayRating/displayCombo)
	inline function flipY(y:Float, height:Float):Float
		return downscroll ? FlxG.height - y - height : y;

	function spawn(image:String, x:Float, y:Float, scale:Float):FlxSprite
	{
		var spr:FlxSprite = pool[next];
		next = (next + 1) % pool.length;
		FlxTween.cancelTweensOf(spr);
		FlxTween.cancelTweensOf(spr.scale);
		spr.revive();
		spr.loadGraphic(Paths.image('bikini/score/' + image));
		spr.scale.set(scale, scale);
		spr.updateHitbox();
		spr.setPosition(x, flipY(y, spr.height));
		spr.alpha = 1;
		spr.angle = 0;
		// postUpdate del mod: quieto, encoge un poco y despues encoge y se apaga
		var s:Float = scale * FlxG.random.float(0.7, 0.9);
		FlxTween.tween(spr.scale, {x: s, y: s}, FlxG.random.float(0.075, 0.125), {ease: FlxEase.circInOut, onComplete: function(_)
		{
			FlxTween.tween(spr.scale, {x: s * 0.4, y: s * 0.4}, 0.355, {ease: FlxEase.circInOut});
			FlxTween.tween(spr, {alpha: 0}, 0.355, {ease: FlxEase.circInOut, onComplete: function(_) spr.kill()});
		}});
		return spr;
	}

	/** Al acertar una nota (no las largas): la calificacion y, desde 10 de combo, "combo" y sus cifras. */
	public function popRating(note:Note)
	{
		if (!ratingsEnabled || note == null || note.isSustainNote || ClientPrefs.data.hideHud) return;
		var rating:String = note.rating;
		if (rating == null || !['sick', 'good', 'bad', 'shit'].contains(rating)) rating = 'sick';
		spawn(rating, comboX - 40, comboY - 60, RATING_SCALE);
		var combo:Int = play.combo;
		if (combo < 10) return;
		spawn('combo', comboX, comboY, RATING_SCALE);
		var digits:String = Std.string(combo);
		for (i in 0...digits.length)
			spawn('num' + digits.charAt(i), comboX + 43 * i - 90, comboY + 80, NUM_SCALE);
	}

	public function destroy()
	{
		for (spr in pool)
		{
			FlxTween.cancelTweensOf(spr);
			FlxTween.cancelTweensOf(spr.scale);
		}
	}
}
