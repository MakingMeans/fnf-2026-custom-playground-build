package states;

import backend.Shops;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import objects.UndertaleUI;
import objects.shops.TetolingSkin;

typedef QuizQuestion =
{
	var ask:String;
	var answers:Array<String>; // la primera es la buena; salen barajadas
	@:optional var say:String; // lo que dice al hacerla
	@:optional var joke:Bool;
}

/**
 * El quiz de Tetoling (24/12/2026; docs/specs/shops.md): cinco preguntas al azar de data/gaster_shop/quiz.json, con tres respuestas cada una, y hay que acertar
 * cuatro. Son cosas que se saben jugando a las canciones de Vocaloid, y como mucho una de broma. En cada cuadro, otra Teto. Al ganarlo ensena lo que
 * guardaba y se vuelve a la tienda; al fallarlo tambien, y se repite cuando se quiera con otras cinco.
 */
class TetoQuizState extends MusicBeatState
{
	static inline final COUNT:Int = 5;
	static inline final NEEDED:Int = 4;
	static inline final LETTER_TIME:Float = 0.04;
	static inline final FONT:String = TetolingSkin.FONT;
	static final GOLD:FlxColor = 0xFFFFD65A;
	static final BROWN:FlxColor = 0xFF5C1818;

	var shopId:String;
	var remember:Bool;
	var questions:Array<QuizQuestion> = [];
	var lines:Dynamic = {};
	var at:Int = -1;
	var order:Array<Int> = [];
	var choice:Int = 0;
	var results:Array<Bool> = [];
	/** 'ask', eligiendo; 'told', ya contestada; 'end', el resultado. */
	var step:String = 'ask';

	var teto:FlxSprite;
	var shadow:FlxSprite;
	var bubble:FlxText;
	var page:FlxGroup;
	var full:String = '';
	var shown:Int = 0;
	var letterTimer:Float = 0;
	var leaving:Bool = false;

	public function new(shopId:String, remember:Bool)
	{
		super();
		this.shopId = shopId;
		this.remember = remember;
	}

	override function create()
	{
		FlxG.camera.bgColor = FlxColor.BLACK;
		var data:Dynamic = haxe.Json.parse(Paths.getTextFromFile('data/gaster_shop/quiz.json'));
		lines = data.lines;
		var all:Array<QuizQuestion> = data.questions;
		all = all.copy();
		FlxG.random.shuffle(all);
		var joked:Bool = false;
		for (question in all)
		{
			if (questions.length >= COUNT) break;
			if (question.joke == true && joked) continue;
			joked = joked || question.joke == true;
			questions.push(question);
		}

		art(this, 'quiz_back', 0, 0);
		shadow = new FlxSprite();
		teto = new FlxSprite();
		for (spr in [shadow, teto])
		{
			spr.scrollFactor.set();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			add(spr);
		}
		shadow.color = FlxColor.BLACK;
		shadow.alpha = 0.35;
		art(this, 'quiz_bubble', 32, 80);
		bubble = new FlxText(40, 0, 490, '', 26);
		bubble.setFormat(Paths.font(FONT), 26, TetolingSkin.INK, CENTER);
		bubble.antialiasing = ClientPrefs.data.antialiasing;
		bubble.scrollFactor.set();
		add(bubble);
		art(this, 'quiz_board', 558, 84);
		add(page = new FlxGroup());

		FlxG.sound.playMusic(Paths.music('shops/quiz'), 0);
		FlxG.sound.music.fadeIn(1, 0, 0.6);
		super.create();
		FlxG.camera.fade(FlxColor.BLACK, 0.6, true);
		next();
	}

	// ------------------------------------------------------------------ piezas
	function art(group:FlxGroup, name:String, x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image('shops/tetoling/$name'));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set();
		group.add(spr);
		return spr;
	}

	function label(x:Float, y:Float, content:String, size:Int, color:FlxColor, outline:Float = 0, ?edge:FlxColor, most:Float = 0):FlxText
	{
		var txt:FlxText = new FlxText(0, 0, 0, content, size);
		while (true)
		{
			if (outline > 0) txt.setFormat(Paths.font(FONT), size, color, CENTER, FlxTextBorderStyle.OUTLINE, edge);
			else txt.setFormat(Paths.font(FONT), size, color, CENTER);
			txt.borderSize = outline;
			if (most <= 0 || txt.width <= most || size < 16) break;
			size--;
		}
		txt.antialiasing = ClientPrefs.data.antialiasing;
		txt.scrollFactor.set();
		txt.setPosition(Math.round(x - txt.width / 2), Math.round(y - txt.height / 2));
		page.add(txt);
		return txt;
	}

	/** Otro cuadro, otra Teto. */
	function say(text:String)
	{
		full = text;
		shown = 0;
		letterTimer = 0;
		bubble.text = '';
		bubble.y = 128 - 17 * text.split('\n').length;
		var look:String = TetolingSkin.another();
		TetolingSkin.wear(teto, look, 290, 640, 420);
		TetolingSkin.wear(shadow, look, 300, 648, 420);
	}

	function line(name:String):String
	{
		var all:Array<String> = Reflect.field(lines, name);
		return FlxG.random.getObject(all);
	}

	// ------------------------------------------------------------------ el quiz
	function next()
	{
		at++;
		if (at >= questions.length)
		{
			finish();
			return;
		}
		step = 'ask';
		choice = 0;
		order = [0, 1, 2];
		FlxG.random.shuffle(order);
		say(questions[at].say != null ? questions[at].say : line('ask'));
		drawQuestion();
	}

	function wipe()
	{
		page.forEach(piece -> piece.destroy());
		page.clear();
	}

	function rights():Int
		return results.filter(ok -> ok).length;

	function drawQuestion()
	{
		wipe();
		var question:QuizQuestion = questions[at];
		label(900, 126, 'QUESTION ${at + 1} OF $COUNT', 22, TetolingSkin.RED);
		label(900, 202, question.ask, 34, TetolingSkin.INK, 0, null, 620);
		for (i in 0...COUNT)
		{
			var x:Float = 600 + i * 46;
			var known:Bool = i < results.length;
			art(page, known && results[i] ? 'dot_right' : 'dot_empty', x, 312);
			if (known) label(x + 16, 328, results[i] ? 'O' : 'X', 18, results[i] ? TetolingSkin.CREAM : 0xFFFF6E6E);
		}
		var goal:FlxText = label(0, 328, '$NEEDED right to win', 22, TetolingSkin.CREAM, 3, TetolingSkin.INK);
		goal.x = 1238 - goal.width;

		for (i in 0...3)
		{
			var on:Bool = i == choice;
			var x:Float = 590 - (on ? 22 : 0);
			var y:Float = 362 + i * 86;
			var bread:FlxSprite = on ? art(page, 'answer_on', x - TetolingSkin.RING, y - TetolingSkin.RING) : art(page, 'answer', x, y);
			if (!on) bread.color = TetolingSkin.OFF;
			if (step == 'told') bread.color = order[i] == 0 ? 0xFFAAFF96 : on ? 0xFFFF8C82 : 0xFF8C8C8C;
			label(x + 48, y + 37, 'ABC'.charAt(i), 36, GOLD, 4, BROWN);
			label(x + 330, y + 37, question.answers[order[i]], 30, on || step == 'told' ? FlxColor.WHITE : TetolingSkin.OFF_TEXT, 4, on ? TetolingSkin.RED : BROWN, 480);
		}
	}

	function choose()
	{
		var right:Bool = order[choice] == 0;
		results.push(right);
		step = 'told';
		FlxG.sound.play(Paths.sound(right ? 'cards/equip' : 'overworld/wrong'));
		say(line(right ? 'right' : 'wrong'));
		drawQuestion();
	}

	function finish()
	{
		step = 'end';
		wipe();
		var won:Bool = rights() >= NEEDED;
		say(line(won ? 'won' : 'lost'));
		label(900, 126, '${rights()} OF $COUNT', 22, TetolingSkin.RED);
		label(900, 202, won ? 'THE CLOSET IS OPEN' : 'THE CLOSET STAYS SHUT', 34, TetolingSkin.INK, 0, null, 620);
		if (!won)
		{
			label(900, 480, 'Same quiz, other questions.\nWhenever you want.', 30, TetolingSkin.CREAM, 4, TetolingSkin.INK);
			return;
		}
		FlxG.sound.play(Paths.sound('touhou/extend'), 0.8);
		if (remember) Shops.win('tetoling');
		for (i => prize in [['eraser', 'Eraser'], ['curse:beggar', 'Prayers'], ['outfit_reimu_blue', 'Blue outfits']])
		{
			var x:Float = 596 + i * 216;
			art(page, 'prize', x, 384);
			var spr:FlxSprite = objects.shops.ShopSkin.pictureOf(prize[0], 96);
			spr.scrollFactor.set();
			spr.setPosition(x + 100 - spr.width / 2, 460 - spr.height / 2);
			page.add(spr);
			label(x + 100, 560, prize[1], 25, TetolingSkin.INK);
		}
	}

	function leave(how:String)
	{
		if (leaving) return;
		leaving = true;
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.6, 0);
		FlxG.camera.fade(FlxColor.BLACK, 0.6, false, () -> MusicBeatState.switchState(new ShopState(shopId, remember, how)));
	}

	override function update(elapsed:Float)
	{
		FlxG.camera.scroll.set();
		super.update(elapsed);
		if (shown < full.length)
		{
			letterTimer += elapsed;
			while (letterTimer >= LETTER_TIME && shown < full.length)
			{
				letterTimer -= LETTER_TIME;
				shown++;
				if (full.charAt(shown - 1) != ' ' && full.charAt(shown - 1) != '\n') FlxG.sound.play(Paths.sound('shops/tetoling/voice' + FlxG.random.int(0, 3)), 0.5);
			}
			bubble.text = full.substr(0, shown);
		}
		if (leaving) return;

		if (step == 'ask')
		{
			var by:Int = (controls.justPressed('ow_down') ? 1 : 0) - (controls.justPressed('ow_up') ? 1 : 0);
			if (by != 0)
			{
				choice = FlxMath.wrap(choice + by, 0, 2);
				FlxG.sound.play(Paths.sound('cards/move'), 0.7);
				drawQuestion();
			}
			else if (controls.justPressed('ow_accept')) choose();
			else if (controls.justPressed('ow_back')) leave('lost'); // dejarlo tampoco cuesta nada
		}
		else if (controls.justPressed('ow_accept'))
		{
			if (shown < full.length)
			{
				shown = full.length;
				bubble.text = full;
			}
			else if (step == 'told') next();
			else leave(rights() >= NEEDED ? 'won' : 'lost');
		}
	}
}
