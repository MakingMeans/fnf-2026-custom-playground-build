package states.stages.objects;

import backend.Highscore;
import backend.Song;

/**
 * HUD de Hakurei II (postCreate/postUpdate de data/stages/Hakurei II.hx del mod): el marco "Touhou" que tapa
 * todo menos el hueco del campo de juego, las bandas negras de los lados y el panel de la derecha:
 *  - High Score / Score con ocho cifras, "Player" con 10 estrellas rojas (la vida: 2 de vida = 10 estrellas,
 *    se empieza con 5: HakureiStage.START_STARS) y "Bomb" con 3 verdes (las bombas que quedan; apagadas mientras no se puede tirar otra), Combo, Misses y Accuracy, en vcr.ttf.
 *  - El logo de Hakurei II, el nombre de la tarjeta de hechizo arriba a la derecha del hueco y la barra de
 *    tiempo de la fase 2 (se vacia hasta el final de la cancion).
 *  - El rotulo BOTPLAY de Psych pasa a ser el "SKILL ISSUE" del mod (songs/botplay.hx), sobre las flechas.
 * Sustituye a la barra de vida, iconos, puntuacion y barra de tiempo de Psych (y a las calificaciones).
 * Lo que va DEBAJO del marco (balas, dialogo, tarjetas...) lo pone el escenario antes de crear esto.
 */
@:access(states.PlayState)
class HakureiHUD
{
	static inline final PANEL_X:Float = 850;
	static inline final FONT_SIZE:Int = 18;
	static inline final STAR_SPACING:Float = 18;
	static inline final CARD_NAME_X:Float = 440;
	static inline final CARD_NAME_Y:Float = 40;
	public static inline final MAX_STARS:Int = 10;
	public static inline final MAX_BOMBS:Int = 3;

	var play:PlayState;
	var parts:Array<FlxSprite> = [];
	var timerBG:FlxSprite;
	var timerFill:FlxSprite;
	var phase2Start:Float = 0;
	var spellName:FlxText;
	/** El de la bomba de Reimu: en el mismo sitio, o debajo si Flandre tiene el suyo puesto. */
	var bombName:FlxText;
	var highScoreTxt:FlxText;
	var scoreTxt:FlxText;
	var comboTxt:FlxText;
	var missesTxt:FlxText;
	var accuracyTxt:FlxText;
	var playerStars:Array<FlxSprite> = [];
	var bombStars:Array<FlxSprite> = [];
	var highScore:Int;
	var blink:Float = 0;

	/** Bombas que quedan (las pone el escenario). */
	public var bombs:Int = MAX_BOMBS;
	/** La bomba esta protegiendo (los fallos no quitan vida): las estrellas de vida laten. */
	public var bombActive:Bool = false;
	/** Se puede tirar otra (hay una espera entre bomba y bomba). */
	public var bombReady:Bool = true;
	/** Acaba de perder una estrella (16/12/2026): parpadean deprisa, como el personaje en Touhou. */
	public var invulnerable:Bool = false;

	public function new(play:PlayState)
	{
		this.play = play;

		// barra de tiempo de la fase 2 (antes del marco, como en el mod)
		timerBG = add(new FlxSprite(220, 32).makeGraphic(560, 6, 0xFF220005));
		timerFill = add(new FlxSprite(220, 32).makeGraphic(560, 6, 0xFFFF2255));
		timerFill.origin.set(0, 0);
		timerBG.visible = timerFill.visible = false;

		// marco Touhou (UI.png a 960x720 desde x 160) y bandas negras a los lados
		var frame:FlxSprite = new FlxSprite(160, 0).loadGraphic(Paths.image('hakurei-ii/ui/frame'));
		frame.setGraphicSize(960, 720);
		frame.updateHitbox();
		add(frame);
		add(new FlxSprite(0, 0).makeGraphic(160, FlxG.height, FlxColor.BLACK));
		add(new FlxSprite(1120, 0).makeGraphic(FlxG.width - 1120, FlxG.height, FlxColor.BLACK));

		spellName = cardName(0xFFFFCC00);
		bombName = cardName(0xFFFF8FC0);

		var logo:FlxSprite = new FlxSprite(860, 450).loadGraphic(Paths.image('hakurei-ii/ui/logo'));
		logo.setGraphicSize(220, 220);
		logo.updateHitbox();
		add(logo);

		var y:Float = 60;
		highScoreTxt = text(PANEL_X, y, FONT_SIZE, FlxColor.WHITE);
		y += 30;
		scoreTxt = text(PANEL_X, y, FONT_SIZE, FlxColor.WHITE);
		y += 50;
		text(PANEL_X, y, FONT_SIZE, FlxColor.WHITE).text = 'Player';
		for (i in 0...MAX_STARS) playerStars.push(star('hakurei-ii/ui/star_red', PANEL_X + 85 + i * STAR_SPACING, y + 2));
		y += 35;
		text(PANEL_X, y, FONT_SIZE, FlxColor.WHITE).text = 'Bomb';
		for (i in 0...MAX_BOMBS) bombStars.push(star('hakurei-ii/ui/star_green', PANEL_X + 85 + i * STAR_SPACING, y + 2));
		y += 60;
		comboTxt = text(PANEL_X, y, FONT_SIZE, 0xFFFF4466);
		y += 30;
		missesTxt = text(PANEL_X, y, FONT_SIZE, 0xFF44FF88);
		y += 30;
		accuracyTxt = text(PANEL_X, y, FONT_SIZE, 0xFF66CCFF);

		// el mod empezaba el "High Score" en 0 (era el maximo de esta partida): aqui, el record guardado
		highScore = Highscore.getScore(Song.loadedSongName, PlayState.storyDifficulty);

		// fuera lo de Psych
		play.healthBar.visible = false;
		play.iconP1.visible = play.iconP2.visible = false;
		play.scoreTxt.visible = false;
		play.timeBar.visible = play.timeTxt.visible = false;
		play.showRating = play.showComboNum = play.showCombo = false;
		play.comboGroup.visible = false;
		placeBotplayText();
		update(0);
	}

	function add(spr:FlxSprite):FlxSprite
	{
		spr.cameras = [play.camHUD];
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		play.add(spr);
		parts.push(spr);
		return spr;
	}

	function text(x:Float, y:Float, size:Int, color:FlxColor, ?align:FlxTextAlign, width:Float = 0):FlxText
	{
		if (align == null) align = FlxTextAlign.LEFT;
		var txt:FlxText = new FlxText(x, y, width, '', size);
		txt.setFormat(Paths.font('vcr.ttf'), size, color, align);
		add(txt);
		return txt;
	}

	/** El nombre de una tarjeta de hechizo, arriba a la derecha del hueco. */
	function cardName(color:FlxColor):FlxText
	{
		var txt:FlxText = text(CARD_NAME_X, CARD_NAME_Y, 20, color, FlxTextAlign.RIGHT, 340);
		txt.borderStyle = FlxTextBorderStyle.OUTLINE;
		txt.borderColor = FlxColor.BLACK;
		txt.borderSize = 2;
		txt.visible = false;
		txt.alpha = 0;
		return txt;
	}

	function star(image:String, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(image));
		spr.setGraphicSize(20, 20);
		spr.updateHitbox();
		return add(spr);
	}

	/** songs/botplay.hx: "SKILL ISSUE" en el centro de las flechas del jugador, a su escala x 1.43. */
	function placeBotplayText()
	{
		var txt:FlxText = play.botplayTxt;
		if (txt == null) return;
		txt.text = 'SKILL ISSUE';
		var x:Float = 0, y:Float = 0, scale:Float = 0, count:Int = 0;
		for (strum in play.playerStrums.members)
		{
			x += strum.x + strum.width / 2;
			y += strum.y + strum.height / 2;
			scale += strum.scale.x;
			count++;
		}
		if (count == 0) return;
		txt.scale.set(scale / count * 1.43, scale / count * 1.43);
		txt.x = x / count - txt.width / 2;
		txt.y = y / count - txt.height / 2;
	}

	/** Barra de tiempo de la fase 2: aparece (desde ese momento de la cancion) o se va. */
	public function showTimer(show:Bool)
	{
		timerBG.visible = timerFill.visible = show;
		if (show) phase2Start = Conductor.songPosition;
	}

	public function showSpellName(name:String)
	{
		FlxTween.cancelTweensOf(spellName);
		spellName.text = name;
		spellName.visible = true;
		spellName.alpha = 0;
		FlxTween.tween(spellName, {alpha: 1}, 0.4);
	}

	/** El de la bomba de Reimu, mientras dura. */
	public function showBombName(name:String, time:Float)
	{
		FlxTween.cancelTweensOf(bombName);
		bombName.text = name;
		bombName.y = spellName.visible ? CARD_NAME_Y + spellName.height + 4 : CARD_NAME_Y;
		bombName.visible = true;
		bombName.alpha = 0;
		FlxTween.tween(bombName, {alpha: 1}, 0.4);
		FlxTween.tween(bombName, {alpha: 0}, 0.5, {startDelay: time, onComplete: function(_) bombName.visible = false});
	}

	public function hideSpellName(time:Float = 0.5)
	{
		FlxTween.cancelTweensOf(spellName);
		FlxTween.tween(spellName, {alpha: 0}, time, {onComplete: function(_) spellName.visible = false});
	}

	public function update(elapsed:Float)
	{
		var score:Int = play.songScore;
		scoreTxt.text = 'Score        ' + pad(score);
		if (score > highScore) highScore = score;
		highScoreTxt.text = 'High Score  ' + pad(highScore);

		if (timerFill.visible)
		{
			var length:Float = FlxG.sound.music != null ? FlxG.sound.music.length : 1;
			var total:Float = length - phase2Start;
			if (total > 0) timerFill.scale.x = FlxMath.bound(1 - (Conductor.songPosition - phase2Start) / total, 0, 1);
		}

		var lives:Int = Std.int(FlxMath.bound(Math.round(play.health / 2 * MAX_STARS), 0, MAX_STARS));
		blink = (bombActive || invulnerable) ? blink + elapsed : 0;
		var alpha:Float = invulnerable ? (Math.floor(blink * 15) % 2 == 0 ? 0.2 : 1) : (bombActive ? 0.6 + 0.4 * Math.cos(blink * Math.PI * 4) : 1);
		for (i => spr in playerStars)
		{
			spr.visible = i < lives;
			spr.alpha = alpha;
		}
		for (i => spr in bombStars)
		{
			spr.visible = i < bombs;
			spr.alpha = bombReady ? 1 : 0.35;
		}

		comboTxt.text = 'Combo        ' + play.combo;
		missesTxt.text = 'Misses       ' + play.songMisses;
		// el mod ponia "100%" tambien con todo fallado (precision 0): aqui solo antes de la primera nota
		var accuracy:String = play.totalPlayed <= 0 ? '100' : Std.string(Math.floor(play.ratingPercent * 10000) / 100);
		accuracyTxt.text = 'Accuracy    ' + accuracy + '%';
	}

	static function pad(value:Int):String
		return StringTools.lpad(Std.string(Std.int(Math.max(0, value))), '0', 8);

	public function destroy()
	{
		for (spr in parts) FlxTween.cancelTweensOf(spr);
		parts = [];
	}
}
