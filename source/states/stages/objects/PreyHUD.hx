package states.stages.objects;

/**
 * El HUD de Prey (port de data/prey/preyHUD.lua, custom_events/Cinematic Bars.lua y custom_events/Lyrics.lua del mod):
 *  - Marcador de Sonic en pixel art x3 abajo a la izquierda (arriba con downscroll): SCORE, TIME (m:ss;cc) y
 *    RINGS (parpadea en rojo con 0 anillos). Los numeros salen de prey/ui/numbers (14 fotogramas de 7x11:
 *    0-9, ":", ";", "-"). Mata la barra de vida, los iconos y la puntuacion de Psych (la vida son los anillos).
 *  - El rotulo de la cancion en el pulso 64 (cardBar baja y cardText entra por la derecha; se van 6 pulsos despues).
 *  - Las barras de cine (camOther) del evento "Cinematic Bars" y de preyCAM.lua.
 *  - Las letras del evento "Lyrics": v1 = la frase hasta la palabra que se canta, v2 = color. Cada frase nueva
 *    (v1 que no empieza por la anterior) es la siguiente de data/prey/lyrics.json (lyrics.prey.N, en ingles) y
 *    cada evento ensena una palabra mas. Van pegadas a la barra de abajo (fuera de pantalla sin barras, como el mod).
 */
@:access(states.PlayState)
class PreyHUD
{
	static inline final PIXEL:Float = 3;
	static inline final DIGIT_STEP:Float = 24;
	static inline final BARS_HEIGHT:Float = 100;

	var play:PlayState;
	var hide:Bool;
	var scoreLabel:FlxSprite;
	var timeLabel:FlxSprite;
	var ringsLabel:FlxSprite;
	var ringsAlt:FlxSprite;
	var scoreDigits:Array<FlxSprite> = [];
	var ringDigits:Array<FlxSprite> = [];
	var timeDigits:Array<FlxSprite> = [];
	var lastScore:Int = -1;
	var lastRings:Int = -1;
	var lastTime:String = '';
	var rings:Int = 0;

	var cardBar:FlxSprite;
	var cardText:FlxSprite;

	public var topBar(default, null):FlxSprite;
	public var botBar(default, null):FlxSprite;
	var topTween:FlxTween;
	var botTween:FlxTween;

	var lyricText:FlxText;
	var lyricTween:FlxTween;
	var lyricTimer:Float = -1;
	var phrases:Dynamic;
	var sentence:Int = 0;
	var words:Array<String> = [];
	var wordCount:Int = 0;
	var lastLine:String = null;

	public function new(play:PlayState)
	{
		this.play = play;
		hide = ClientPrefs.data.hideHud;

		// killMainHUD
		if (play.healthBar != null) play.healthBar.kill();
		if (play.iconP1 != null) play.iconP1.kill();
		if (play.iconP2 != null) play.iconP2.kill();
		if (play.scoreTxt != null) play.scoreTxt.kill();

		var h:Float = 11 * PIXEL;
		var y0:Float = 6 * PIXEL;
		var down:Bool = ClientPrefs.data.downScroll;
		scoreLabel = label('score', down ? y0 : FlxG.height - h - y0 - (h * 2 + y0));
		timeLabel = label('time', down ? y0 + (h + y0 / 2) : FlxG.height - h - y0 - (h + y0 / 2));
		ringsLabel = label('rings-normal', down ? y0 + (h * 2 + y0) : FlxG.height - h - y0);
		ringsAlt = label('rings-alt', ringsLabel.y);
		ringsAlt.visible = false;

		// el rotulo de la cancion (camOther), fuera de pantalla hasta el pulso 64
		cardBar = pixel('prey/ui/cardBar');
		cardBar.cameras = [play.camOther];
		cardBar.screenCenter(X);
		cardBar.y = -cardBar.height;
		cardText = pixel('prey/ui/cardText');
		cardText.cameras = [play.camOther];
		cardText.setPosition(FlxG.width, 72 * PIXEL);

		// barras de cine
		topBar = bar(-(BARS_HEIGHT + 50));
		botBar = bar(FlxG.height);

		// letras
		phrases = loadEnglish('data/${play.songName}/lyrics.json');
		lyricText = new FlxText(0, 0, 860, '', 28);
		lyricText.setFormat(Paths.font('sonichud.ttf'), 28, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		lyricText.borderSize = 2;
		lyricText.screenCenter(X);
		lyricText.cameras = [play.camOther];
		lyricText.scrollFactor.set();
		lyricText.antialiasing = false;
		play.add(lyricText);
	}

	/** Las frases en ingles de lyrics.json (lo que ve el jugador va en ingles). */
	static function loadEnglish(path:String):Dynamic
	{
		if (!Paths.fileExists(path, openfl.utils.AssetType.TEXT)) return null;
		var json:Dynamic = haxe.Json.parse(Paths.getTextFromFile(path));
		return Reflect.field(json, 'en-US');
	}

	function pixel(image:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(image));
		spr.scale.set(PIXEL, PIXEL);
		spr.updateHitbox();
		spr.antialiasing = false;
		spr.moves = false;
		spr.scrollFactor.set();
		play.add(spr);
		return spr;
	}

	function label(name:String, y:Float):FlxSprite
	{
		var spr:FlxSprite = pixel('prey/ui/' + name);
		spr.setPosition(20, y);
		spr.cameras = [play.camHUD];
		spr.visible = !hide;
		return spr;
	}

	function bar(y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(-50, y).makeGraphic(FlxG.width + 100, Std.int(BARS_HEIGHT + 50), FlxColor.BLACK);
		spr.cameras = [play.camOther];
		spr.scrollFactor.set();
		play.add(spr);
		return spr;
	}

	function digit(x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('prey/ui/numbers'), true, 7, 11);
		spr.scale.set(PIXEL, PIXEL);
		spr.updateHitbox();
		spr.antialiasing = false;
		spr.moves = false;
		spr.scrollFactor.set();
		spr.cameras = [play.camHUD];
		spr.visible = !hide;
		play.add(spr);
		return spr;
	}

	static function frameOf(symbol:String):Int
	{
		return switch (symbol)
		{
			case ':': 10;
			case ';': 11;
			case '-': 12;
			default:
				var n:Null<Int> = Std.parseInt(symbol);
				n != null ? n : 0;
		}
	}

	/** Pone `text` con los numeros de `list`: de derecha a izquierda desde `x` (reversed) o de izquierda a derecha. */
	function setDigits(list:Array<FlxSprite>, text:String, x:Float, y:Float, reversed:Bool)
	{
		var chars:Array<String> = text.split('');
		if (reversed) chars.reverse();
		while (list.length < chars.length)
			list.push(digit(0, y));
		for (i => spr in list)
		{
			if (i >= chars.length)
			{
				spr.visible = false;
				continue;
			}
			spr.visible = !hide;
			spr.x = reversed ? x - i * DIGIT_STEP : x + i * DIGIT_STEP;
			spr.y = y;
			spr.animation.frameIndex = frameOf(chars[i]);
		}
	}

	public function setRings(value:Int)
	{
		rings = value;
		if (value != lastRings)
		{
			lastRings = value;
			setDigits(ringDigits, Std.string(value), 308, ringsLabel.y, true);
		}
		if (!hide)
		{
			ringsAlt.visible = value == 0;
			ringsLabel.visible = value != 0;
		}
	}

	public function update(elapsed:Float)
	{
		if (play.songScore != lastScore)
		{
			lastScore = play.songScore;
			setDigits(scoreDigits, Std.string(lastScore), 308, scoreLabel.y, true);
		}

		var time:Float = Math.max(0, Math.min(Conductor.songPosition - ClientPrefs.data.noteOffset, play.songLength));
		var text:String = formatTime(time);
		if (text != lastTime)
		{
			lastTime = text;
			setDigits(timeDigits, text, 164, timeLabel.y, false);
		}

		// Cinematic Bars.lua: las letras van pegadas a la barra de abajo
		lyricText.y = botBar.y + 50 - lyricText.textField.textHeight * lyricText.scale.y / 2;
		if (lyricTimer > 0)
		{
			lyricTimer -= elapsed;
			if (lyricTimer <= 0) lyricTween = FlxTween.tween(lyricText, {alpha: 0}, 1);
		}
	}

	static function formatTime(ms:Float):String
	{
		var s:Int = Math.floor(ms / 1000);
		var min:Int = Std.int((s / 60) % 60);
		var sec:Int = s % 60;
		var cent:Int = Math.floor(ms / 10) % 100;
		return min + ':' + (sec < 10 ? '0' : '') + sec + ';' + (cent < 10 ? '0' : '') + cent;
	}

	public function beatHit(beat:Int)
	{
		if (beat == 64) showCard();
		if (rings == 0 && !hide)
		{
			ringsAlt.visible = beat % 2 == 0;
			ringsLabel.visible = beat % 2 == 1;
		}
	}

	function beats(count:Float):Float
		return Conductor.crochet / 1000 * count / play.playbackRate;

	function showCard()
	{
		FlxTween.cancelTweensOf(cardBar);
		FlxTween.cancelTweensOf(cardText);
		FlxTween.tween(cardBar, {y: 0}, beats(1));
		FlxTween.tween(cardText, {x: cardBar.x + 8 * PIXEL}, beats(1.1));
		new FlxTimer().start(beats(6), function(_)
		{
			FlxTween.tween(cardBar, {y: -cardBar.height}, beats(0.5));
			FlxTween.tween(cardText, {x: FlxG.width}, beats(1.1) * 0.5);
		});
	}

	/** Barras de cine: on = las dos entran (ease cubeOut), off = salen (expoIn); como Cinematic Bars.lua. */
	public function bars(on:Bool, time:Float, ?customEase:Float->Float)
	{
		if (topTween != null) topTween.cancel();
		if (botTween != null) botTween.cancel();
		var ease:Float->Float = customEase != null ? customEase : (on ? FlxEase.cubeOut : FlxEase.expoIn);
		topTween = FlxTween.tween(topBar, {y: on ? -50 : -(BARS_HEIGHT + 50)}, time, {ease: ease});
		botTween = FlxTween.tween(botBar, {y: on ? FlxG.height - BARS_HEIGHT : FlxG.height}, time, {ease: ease});
	}

	/** Evento "Lyrics" (Lyrics.lua): una palabra mas de la frase en cada evento. */
	public function lyric(value1:String, value2:String)
	{
		var isNew:Bool = lastLine == null || !value1.startsWith(lastLine);
		if (isNew)
		{
			sentence++;
			var line:String = SonicLyrics.phrase(phrases, 'lyrics.prey.' + sentence);
			if (line == null) line = value1;
			words = [for (w in ~/\s+/g.split(line)) if (w.length > 0) w];
			wordCount = 0;
		}
		if (wordCount < words.length) wordCount++;
		lastLine = value1;

		lyricText.text = words.slice(0, wordCount).join(' ');
		lyricText.color = CoolUtil.colorFromString(value2);
		if (lyricTween != null) lyricTween.cancel();
		lyricText.alpha = 1;
		lyricTimer = 1;
	}

	public function hideLyrics()
	{
		lyricText.visible = false;
	}

	public function destroy() {}
}
