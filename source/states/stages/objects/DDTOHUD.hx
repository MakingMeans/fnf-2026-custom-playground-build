package states.stages.objects;

import flixel.util.FlxStringUtil;
import objects.HealthIcon;
import objects.Character;

/**
 * HUD de Doki Doki Takeover Plus (su PlayState.hx, MetadataDisplay.hx, PositionDisplay.hx y Ratings.hx), sobre el de Psych:
 *  - Barra de vida: su marco (images/ddto/healthBar, 600x20, relleno a 4 px del borde) donde la pone Psych (0,89 / 0,11).
 *  - Puntuacion: "Score: X | Breaks: X | Rating: AA (95.5%) - FC" (sus letras de Wife3 y su FC: SFC, GFC, FC, SDCB,
 *    Clear), Aller 20 (sin suavizado en las pixel) con borde 1,25, 48 px por debajo del marco.
 *  - Iconos de tres caras (normal, perdiendo, ganando) como el mod: BF gana por encima del 90 % y pierde por debajo
 *    del 20 %; el rival, al reves.
 *  - Rotulo de la cancion (MetadataDisplay): nombre en Riffic 36, el icono de la pluma y el artista en Aller 20, arriba
 *    a la derecha; entra al empezar la cuenta atras y sale 3 s despues de su final (data/<cancion>/ddto.json).
 *  - Barra de tiempo (PositionDisplay) si la de Psych esta activa: su marco timeBar, relleno en degradado del color de
 *    BF al del rival y "Nombre (m:ss)" en Aller 18. (En el mod venia apagada por defecto.)
 *  - BOTPLAY en Riffic 32, centrado 30 px por debajo de donde empiezan las flechas, como el mod.
 * La vida que dan las notas la lleva DDTOStage (como el mod: por calificacion).
 */
@:access(states.PlayState)
@:access(objects.Bar)
class DDTOHUD
{
	var play:PlayState;
	var pixel:Bool;
	var meta:Dynamic;

	var metaName:FlxText;
	var metaIcon:HealthIcon;
	var metaArtist:FlxText;
	var metaShown:Bool = false;

	var posBG:FlxSprite;
	var posBar:FlxSprite;
	var posText:FlxText;
	var posWidth:Int = 0;
	var posLength:Float = 0;

	// precision del mod (Ratings.noteAccuracy y updateAccuracy): Doki 1, Good 0,9, Ok 0,7, No 0,4 y -1 por fallo; la de Psych
	// (1 / 0,67 / 0,34 / 0) saldria mas baja con la misma partida. La suma DDTOStage en cada acierto y fallo.
	var accHit:Float = 0;
	var accPlayed:Int = 0;

	public function new(play:PlayState, meta:Dynamic, pixel:Bool)
	{
		this.play = play;
		this.meta = meta;
		this.pixel = pixel;
		var font:String = Paths.font('ddto-aller.ttf');
		var riffic:String = Paths.font('ddto-riffic.ttf');

		// barra de vida: el marco del mod (el relleno de Psych ya va a 3 px; el del mod, a 4)
		var bar = play.healthBar;
		bar.bg.loadGraphic(Paths.image('ddto/healthBar'));
		bar.barOffset.set(4, 4);
		bar.barWidth = Std.int(bar.bg.width - 8);
		bar.barHeight = Std.int(bar.bg.height - 8);
		bar.screenCenter(X);
		bar.regenerateClips();
		// el marco del mod es opaco: va debajo del relleno (en el mod, la FlxBar encima de healthBarBG)
		bar.remove(bar.bg, true);
		bar.insert(0, bar.bg);

		var score = play.scoreTxt;
		score.setFormat(font, 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		score.borderSize = 1.25;
		score.antialiasing = ClientPrefs.data.antialiasing && !pixel;
		score.y = bar.y - 4 + 48;
		play.updateScoreText = updateScore;
		updateScore();

		var bot = play.botplayTxt;
		bot.setFormat(riffic, 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		bot.borderSize = 1.25;
		bot.antialiasing = ClientPrefs.data.antialiasing && !pixel;
		bot.fieldWidth = 0;
		bot.updateHitbox();
		bot.screenCenter(X);
		bot.y = (ClientPrefs.data.downScroll ? FlxG.height - 150 : 50) + 30; // strumLine.y + 30 del mod

		createMetadata();
		createPosition();
	}

	// ------------------------------------------------------------- puntuacion
	function updateScore()
	{
		var score = play.scoreTxt;
		var acc:Float = accPlayed > 0 ? Math.max(0, accHit / accPlayed * 100) : 0;
		var rank:String = '?';
		if (accPlayed != 0 && acc > 0)
		{
			rank = letterRank(acc) + ' (' + FlxMath.roundDecimal(acc, 2) + '%) - ' + fcRank();
		}
		score.text = 'Score: ${play.songScore} | Breaks: ${breaks()} | Rating: $rank';
		score.screenCenter(X);
	}

	/** popUpScore (noteAccuracy) / noteMiss del mod. */
	public function addAccuracy(weight:Float)
	{
		accHit += weight;
		accPlayed++;
		updateScore();
	}

	inline function breaks():Int
		return play.songMisses + play.ratingsData[3].hits;

	function fcRank():String
	{
		var goods = play.ratingsData[1].hits, bads = play.ratingsData[2].hits, shits = play.ratingsData[3].hits;
		var b = breaks();
		if (b == 0 && play.songMisses == 0 && bads == 0 && shits == 0 && goods == 0) return 'SFC';
		if (b == 0 && play.songMisses == 0 && bads == 0 && shits == 0) return 'GFC';
		if (b == 0 && play.songMisses == 0) return 'FC';
		if (b < 10) return 'SDCB';
		return 'Clear';
	}

	static final RANKS:Array<Array<Dynamic>> = [
		[99.9935, 'AAAAA'], [99.980, 'AAAA:'], [99.970, 'AAAA.'], [99.955, 'AAAA'], [99.90, 'AAA:'], [99.80, 'AAA.'],
		[99.70, 'AAA'], [99, 'AA:'], [96.50, 'AA.'], [93, 'AA'], [90, 'A:'], [85, 'A.'], [80, 'A'], [70, 'B'], [60, 'C']
	];

	static function letterRank(acc:Float):String
	{
		for (r in RANKS)
			if (acc >= r[0]) return r[1];
		return 'D';
	}

	// ------------------------------------------------------------- rotulo
	function createMetadata()
	{
		var cam = [play.camOther];
		metaName = new FlxText(20, 15, 0, Std.string(meta.name), 36);
		metaName.setFormat(Paths.font(pixel ? 'vcr.ttf' : 'ddto-riffic.ttf'), 36, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		metaName.antialiasing = ClientPrefs.data.antialiasing && !pixel;
		metaName.updateHitbox();
		metaName.x = FlxG.width - (metaName.width + 20);
		metaName.alpha = 0;

		metaIcon = new HealthIcon(Std.string(meta.icon), false, false);
		metaIcon.scale.set(0.35, 0.35);
		metaIcon.setPosition(FlxG.width - metaName.width - 120, 15 - (metaIcon.height / 2) + 16);
		metaIcon.alpha = 0;

		metaArtist = new FlxText(38, 38, 0, Std.string(meta.artist), 20);
		metaArtist.setFormat(Paths.font(pixel ? 'vcr.ttf' : 'ddto-aller.ttf'), 20, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		metaArtist.antialiasing = ClientPrefs.data.antialiasing && !pixel;
		metaArtist.updateHitbox();
		metaArtist.x = FlxG.width - (metaArtist.width + 20);
		metaArtist.alpha = 0;

		for (obj in [metaName, metaIcon, metaArtist])
		{
			obj.scrollFactor.set();
			obj.cameras = cam;
			play.add(obj);
		}
	}

	/** MetadataDisplay.tweenIn. */
	public function metadataIn()
	{
		if (metaShown) return;
		metaShown = true;
		FlxTween.tween(metaName, {alpha: 1, y: 20}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.3});
		FlxTween.tween(metaIcon, {alpha: 1, y: 20 - (metaIcon.height / 2) + 16}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.3});
		FlxTween.tween(metaArtist, {alpha: 1, y: 58}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.4});
	}

	/** MetadataDisplay.tweenOut. */
	public function metadataOut()
	{
		FlxTween.tween(metaName, {alpha: 0, y: 0}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.3});
		FlxTween.tween(metaIcon, {alpha: 0, y: 0 - (metaIcon.height / 2) + 16}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.3});
		FlxTween.tween(metaArtist, {alpha: 0, y: 38}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.3});
	}

	// ------------------------------------------------------------- barra de tiempo
	function createPosition()
	{
		var show:Bool = ClientPrefs.data.timeBarType != 'Disabled';
		play.timeBar.visible = play.timeTxt.visible = false;
		play.timeBar.alpha = play.timeTxt.alpha = 0;
		if (!show) return;

		posBG = new FlxSprite(0, 10).loadGraphic(Paths.image('ddto/timeBar'));
		if (ClientPrefs.data.downScroll) posBG.y = FlxG.height * 0.9 + 40;
		posBG.screenCenter(X);
		posWidth = Std.int(posBG.width - 8);
		// degradado del color de BF al del rival (createGradientBar de FlxBar), recortado con el tiempo
		posBar = new FlxSprite(posBG.x + 4, posBG.y + 4);
		posBar.pixels = flixel.util.FlxGradient.createGradientBitmapData(posWidth, Std.int(posBG.height - 8),
			[charColor(play.boyfriend), charColor(play.dad)], 1, 0);
		posBar.clipRect = new flixel.math.FlxRect(0, 0, 0, posBar.frameHeight);

		var name:String = Std.string(meta.name);
		posText = new FlxText(0, posBG.y, 400, name, 18);
		posText.setFormat(Paths.font(pixel ? 'vcr.ttf' : 'ddto-aller.ttf'), 18, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		posText.antialiasing = ClientPrefs.data.antialiasing && !pixel;
		posText.text = name + ' (' + FlxStringUtil.formatTime(play.songLength / 1000) + ')';
		posText.screenCenter(X);

		var index:Int = play.uiGroup.members.indexOf(play.healthBar);
		for (obj in [posText, posBar, posBG])
		{
			obj.scrollFactor.set();
			obj.alpha = 0;
			play.uiGroup.insert(index, obj);
		}
	}

	static function charColor(char:Character):FlxColor
	{
		if (char == null) return FlxColor.WHITE;
		var c = char.healthColorArray;
		return FlxColor.fromRGB(c[0], c[1], c[2]);
	}

	/** PositionDisplay.tweenIn, al empezar la cancion. */
	public function songStarted()
	{
		if (posBG == null) return;
		posText.text = Std.string(meta.name) + ' (' + FlxStringUtil.formatTime(play.songLength / 1000) + ')';
		posText.screenCenter(X);
		for (obj in [posBG, posBar, posText])
			FlxTween.tween(obj, {alpha: 1}, 0.5, {ease: FlxEase.circOut});
	}

	/** gopixel/becomefumo del mod (Glitcher): la puntuacion, BOTPLAY y el texto del tiempo pasan a VCR y vuelven. */
	public function setPixel(on:Bool)
	{
		pixel = on;
		var aa:Bool = ClientPrefs.data.antialiasing && !on;
		var aller:String = Paths.font(on ? 'vcr.ttf' : 'ddto-aller.ttf');
		play.scoreTxt.font = aller;
		play.scoreTxt.antialiasing = aa;
		play.botplayTxt.font = Paths.font(on ? 'vcr.ttf' : 'ddto-riffic.ttf');
		play.botplayTxt.antialiasing = aa;
		if (posText != null)
		{
			posText.font = aller;
			posText.antialiasing = aa;
		}
	}

	// ------------------------------------------------------------- cada fotograma
	public function update()
	{
		updateIcons();
		if (posBar != null)
		{
			if (posLength != play.songLength && play.songLength > 0)
			{
				posLength = play.songLength;
				posText.text = Std.string(meta.name) + ' (' + FlxStringUtil.formatTime(posLength / 1000) + ')';
				posText.screenCenter(X);
			}
			var w:Float = posWidth * FlxMath.bound(play.songPercent, 0, 1);
			posBar.clipRect.set(0, 0, w, posBar.frameHeight);
			posBar.clipRect = posBar.clipRect;
		}
	}

	/** Las tres caras de los iconos (normal, perdiendo, ganando), como el PlayState del mod. */
	/** Epiphany, desde su pulso 785 (epipEnding del mod): las dos caras quietas en la normal. */
	public var iconsFrozen:Bool = false;

	function updateIcons()
	{
		var p1 = play.iconP1, p2 = play.iconP2;
		if (p1.animation.curAnim == null || p2.animation.curAnim == null) return;
		var percent:Float = play.healthBar.percent;
		if (iconsFrozen)
		{
			// epipEnding del mod: BF solo gana (>90) o pierde (<20) y Monika pierde (la cara de la primera vez que se gana)
			p1.animation.curAnim.curFrame = Std.int(Math.min(percent > 90 ? 2 : (percent < 20 ? 1 : 0), p1.animation.curAnim.numFrames - 1));
			p2.animation.curAnim.curFrame = Std.int(Math.min(1, p2.animation.curAnim.numFrames - 1));
			return;
		}
		var f1:Int = 0, f2:Int = 0;
		if (percent < 10) { f1 = 1; f2 = 2; }
		else if (percent < 20) { f1 = 1; f2 = 0; }
		else if (percent > 90) { f1 = 2; f2 = 1; }
		else if (percent > 80) { f1 = 0; f2 = 1; }
		p1.animation.curAnim.curFrame = Std.int(Math.min(f1, p1.animation.curAnim.numFrames - 1));
		p2.animation.curAnim.curFrame = Std.int(Math.min(f2, p2.animation.curAnim.numFrames - 1));
	}
}
