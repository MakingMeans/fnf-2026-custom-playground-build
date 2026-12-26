package states.stages.extras;

import objects.Note;

/**
 * Lo del HUD de Indie Cross: Crossed Out que es igual en sus tres canciones: el SICK y el "NNN x COMBO" del fork (su letra y su
 * sitio, debajo de las flechas y en el centro) y la letra Bronx del marcador y del tiempo. Medidas leidas de su exe
 * (popUpScore, 0x5d7bb0; el sprite, 0x5c8b80).
 */
class IndieHud
{
	static inline final IMG:String = 'crossedout/UI/';
	static inline final FONT:String = 'indiecross-bronx.otf';
	/** Entre una cifra y la siguiente, y de la primera al rotulo COMBO. */
	static inline final DIGIT_GAP:Float = 35;
	static inline final DIGITS_LEFT:Float = 110;

	var play:PlayState;
	var shown:Array<FlxSprite> = [];

	public function new(play:PlayState)
	{
		this.play = play;
		// los de Psych, fuera: los crea igual, pero sin verse
		play.showRating = play.showComboNum = play.showCombo = false;
		for (key in ['ratings/sick', 'ratings/good', 'ratings/bad', 'ratings/shit', 'combos/comboSpr']) Paths.image(IMG + key);
		for (i in 0...10) Paths.image(IMG + 'combos/num$i');
		font();
	}

	/** Marcador a 15 y tiempo a 16, con borde negro, como en el fork. */
	function font()
	{
		@:privateAccess for (text in [play.scoreTxt, play.timeTxt])
		{
			if (text == null) continue;
			var time:Bool = text == play.timeTxt;
			var middle:Float = time ? play.timeBar.y + play.timeBar.height / 2 : text.y;
			text.setFormat(Paths.font(FONT), time ? 16 : 15, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			text.borderSize = 1;
			if (time) text.y = middle - text.height / 2;
		}
	}

	/** El acierto de una nota (no de las largas), con el combo que lleva. */
	public function hit(note:Note)
	{
		if (note.isSustainNote || note.rating == null || Curses.hudHidden()) return;
		// una nota detras de otra: las cifras de antes no se quedan debajo
		for (spr in shown) drop(spr);
		shown = [];

		var rating:FlxSprite = piece('ratings/' + note.rating, 1);
		FlxTween.tween(rating.scale, {x: 0.65, y: 0.65}, 0.15 / play.playbackRate, {ease: FlxEase.quadInOut});
		var word:FlxSprite = piece('combos/comboSpr', 0.65);
		word.x += 75;
		word.y += 55;
		var digits:String = Std.string(play.combo).lpad('0', 3);
		for (i in 0...digits.length)
		{
			var num:FlxSprite = piece('combos/num' + digits.charAt(i), 0.75);
			num.x = word.x + DIGIT_GAP * i - DIGITS_LEFT;
			num.y += 55;
		}
	}

	/** Una imagen en el centro y 100 px mas abajo; la escala, sin tocar la caja (el fork no llama a updateHitbox). */
	function piece(key:String, scale:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(IMG + key));
		spr.screenCenter();
		spr.x += ClientPrefs.data.comboOffset[0];
		spr.y += 100 - ClientPrefs.data.comboOffset[1];
		spr.scale.set(scale, scale);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		play.comboGroup.add(spr);
		shown.push(spr);
		FlxTween.tween(spr, {alpha: 0}, 0.2 / play.playbackRate, {
			startDelay: Conductor.crochet * 0.001 / play.playbackRate,
			onComplete: function(_)
			{
				shown.remove(spr);
				drop(spr);
			}
		});
		return spr;
	}

	function drop(spr:FlxSprite)
	{
		FlxTween.cancelTweensOf(spr);
		FlxTween.cancelTweensOf(spr.scale);
		if (play.comboGroup != null && play.comboGroup.members != null) play.comboGroup.remove(spr, true);
		spr.destroy();
	}
}
