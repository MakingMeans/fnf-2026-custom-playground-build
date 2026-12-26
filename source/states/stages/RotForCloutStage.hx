package states.stages;

import backend.CardLife;
import flixel.group.FlxSpriteGroup;
import objects.Note;
import states.stages.objects.PhoneNotices;

/**
 * Rot for Clout (pack Vocaloid V10, W4; 23/12/2026). El escenario de las canciones de video con dos cosas:
 *  - Seguidores: un contador en una esquina que sube con cada nota (mas cuanto mas combo) y baja con cada fallo. Es la marca de la cancion
 *    (mision 'own': 10.000). La carta amarilla decide si un fallo no los quita o quita el doble; cada bloque amarillo da 500.
 *  - Avisos del movil que caen sobre las flechas y tapan un rato las notas que llegan (PhoneNotices). Con la carta o el bloque verde, no salen.
 */
@:access(states.PlayState)
class RotForCloutStage extends VocaloidVideoStage
{
	static inline final BASE:Float = 10;
	static inline final LOST:Int = 250;
	static inline final BLOCK:Int = 500;

	var followers:Float;
	var shown:Float;
	var panel:FlxSprite;
	var count:FlxText;
	var notices:PhoneNotices;
	var flashTime:Float;

	override function createPost()
	{
		super.createPost();
		followers = shown = flashTime = 0;
		play.ownScore = 0;
		play.blockCounter = function(n:Int) addFollowers(n * BLOCK);
		play.saveCounter = function():Dynamic return followers;
		play.loadCounter = function(v:Dynamic) addFollowers(v - followers);

		panel = new FlxSprite(24, ClientPrefs.data.downScroll ? 150 : 520).loadGraphic(Paths.image('w4/followers'));
		panel.cameras = [camHUD];
		panel.antialiasing = ClientPrefs.data.antialiasing;
		add(panel);
		count = new FlxText(panel.x + 66, panel.y + 12, 190, '0', 30);
		count.setFormat(Paths.font('vcr.ttf'), 30, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		count.borderSize = 2;
		count.cameras = [camHUD];
		add(count);
		panel.visible = count.visible = !Curses.hudHidden();
		notices = new PhoneNotices(play);
	}

	function addFollowers(amount:Float)
	{
		followers = Math.max(0, followers + amount);
		play.ownScore = Math.floor(followers);
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (note.isSustainNote || note.blockColor.length > 0) return;
		var gain:Float = BASE + Math.min(play.combo, 100) / 10;
		addFollowers(switch (note.rating)
		{
			case 'sick': gain;
			case 'good': gain * 0.8;
			default: gain * 0.4;
		});
	}

	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		if (!note.isSustainNote && !play.missSpared) lose();
	}

	override function noteMissPress(direction:Int)
		if (!play.missSpared) lose();

	function lose()
	{
		addFollowers(-LOST * CardLife.roll());
		flashTime = 0.35;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (count == null || play.paused) return;
		shown += (followers - shown) * Math.min(1, elapsed * 10);
		if (Math.abs(followers - shown) < 1) shown = followers;
		count.text = flixel.util.FlxStringUtil.formatMoney(Math.floor(shown), false);
		flashTime = Math.max(0, flashTime - elapsed);
		count.color = flashTime > 0 ? 0xFFFF6070 : (followers >= 10000 ? 0xFFFFE066 : FlxColor.WHITE);
		notices.update(elapsed);
	}
}
