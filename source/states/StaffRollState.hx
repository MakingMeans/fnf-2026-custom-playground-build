package states;

import backend.OverworldData;
import backend.Raymond;
import backend.RaymondFinale;
import backend.SongRewards;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.util.FlxDestroyUtil;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.geom.Point;

/** Un renglon del rodillo: `y` es su centro, contando desde arriba del todo. */
private typedef RollLine =
{
	var y:Float;
	var text:String;
	var size:Int;
	var color:FlxColor;
	var x:Float;
	var left:Bool;
	/** De la carta: no se apaga por abajo cuando ya se ha posado. */
	var letter:Bool;
	var spr:FlxText;
	var rule:FlxSprite;
}

private typedef RollCard =
{
	var y:Float;
	var song:String;
	var spr:FlxSprite;
}

/**
 * Los creditos largos (24/12/2026; docs/specs/credits.md), calcados de los de Vs Sonic.exe Unofficial: resplandor rojo que late con los graves, brasas, el
 * texto a la izquierda y, a la derecha, una captura de cada mundo que sube con el. Duran su cancion entera (3:20): en 2:33 la musica se calma y llega la
 * carta de Raymond, y acaban con «The End.». Salen al acabar cualquiera de los cuatro finales y desde CREDITS en el menu principal.
 * Lo que no se ha desbloqueado sale con «???»; su captura, igual. Piezas: tools/build_staff_roll.py; textos: data/staff_roll.json.
 */
class StaffRollState extends MusicBeatState
{
	static inline final FONT:String = 'staff-roll.ttf';
	static final RED:FlxColor = 0xFFD8404A;
	static final PAPER:FlxColor = 0xFFECE6E0;
	static final GRAY:FlxColor = 0xFF968E8C;
	static final RULE:FlxColor = 0xFF5C1218;
	static final HERS:FlxColor = 0xFFFF2828;
	static final BORDER:FlxColor = 0xFFB21422;
	/** Lo que el dibujo del resplandor lleva de mas (build_staff_roll.BRIGHT). */
	static inline final BRIGHT:Float = 2.2;

	/** Los tiempos, en segundos de la cancion: empieza a subir, se posa la carta, se apaga y sale «The End.». */
	static inline final START:Float = 2.6;
	static inline final LETTER:Float = 153.5;
	static inline final FADE:Float = 190;
	static inline final END:Float = 191.6;
	static inline final LAST:Float = 200.6;
	static inline final FAST:Float = 3;
	static inline final SLOW:Float = 0.4;

	static inline final TEXT_X:Float = 400;
	static inline final LETTER_X:Float = 162;
	static inline final LETTER_W:Float = 955;
	static inline final CARD_GAP:Float = 244;
	/** Lo que miden las capturas (tools/build_staff_roll.py) y el nombre de la que no se ensena. */
	static inline final CARD_W:Int = 519;
	static inline final CARD_H:Int = 295;
	static inline final UNSEEN:String = '?';
	/** El orden del viaje: W14, el ultimo; el Lost World, entre W2X y W3X, porque su tuberia lleva a W3X. */
	static final WORLDS:Array<String> = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12', '13', '1x', '2x', 's', 'l', '3x', '14'];
	static final NUMBERS:Array<String> = ['no', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve', 'thirteen', 'fourteen',
		'fifteen', 'sixteen', 'seventeen', 'eighteen', 'nineteen', 'twenty'];

	#if debug
	/** -credits <n> [-credits-at <s>] */
	public static var debugAt:Float = 0;
	#end

	/** 0 a 2, un final malo; 3, el bueno; 4 y 5, los malos secretos. */
	var ending:Int;
	var good:Bool;
	var fromMenu:Bool;

	var lines:Array<RollLine> = [];
	var cards:Array<RollCard> = [];
	var texts:FlxGroup;
	var pictures:FlxGroup;
	var glow:FlxSprite;
	var glowLetter:FlxSprite;
	var embers:Array<FlxSprite> = [];
	var emberSeeds:Array<Array<Float>> = [];
	var ends:Array<FlxText> = [];
	var leaveText:FlxText;
	var speedText:FlxText;

	var beats:Array<Array<Float>> = [];
	var locked:Map<String, Bool>;
	/** Donde se posa la carta y lo deprisa que sube, en pixeles por segundo. */
	var letterY:Float = 0;
	var speed:Float = 0;
	var clock:Float = 0;
	/** Hasta que se acelera o se frena, el reloj es el de la musica. */
	var synced:Bool = true;
	var help:Float = 6;
	var leaving:Bool = false;
	/** La primera vez se ven enteros (el, 26/12/2026): ni salir, ni acelerar, ni frenar, y sin el aviso de las teclas. Cuentan como vistos en «The End.». */
	var whole:Bool = FlxG.save.data.creditsSeen != true;

	public function new(ending:Int, fromMenu:Bool = false)
	{
		super();
		this.ending = ending;
		this.fromMenu = fromMenu;
		good = ending == 3;
	}

	/** Los del ultimo final que se ha visto, para el menu; -1 si no hay ninguno. */
	public static function latest():Int
	{
		if (RaymondFinale.ended) return 3;
		for (i in 0...3) if (RaymondFinale.seen(3 - i) > 0) return 2 - i;
		return -1;
	}

	override function create()
	{
		FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
		super.create();
		FlxG.camera.bgColor = FlxColor.BLACK;
		FlxG.mouse.visible = false;
		persistentUpdate = true;
		#if DISCORD_ALLOWED DiscordClient.changePresence('Credits', null); #end

		var text:Dynamic = haxe.Json.parse(Paths.getTextFromFile('data/staff_roll.json'));
		var pieces:Dynamic = haxe.Json.parse(Paths.getTextFromFile('data/staff_roll_beats.json'));
		beats = pieces.beats;
		findLocked();

		add(glow = light('glow'));
		add(glowLetter = light('glow_letter'));
		buildEmbers();
		add(texts = new FlxGroup());
		add(pictures = new FlxGroup());
		buildRoll(text, pieces.cards);
		speed = letterY / (LETTER - START - 1);

		var last:Array<Array<Dynamic>> = [[text.end, 92, 330], [text.thanks, 30, 430], [good ? '' : text.soon, 22, 480]];
		for (i => part in last)
		{
			var t:FlxText = write(part[0], part[1], i == 0 ? FlxColor.WHITE : i == 1 ? PAPER : HERS);
			if (i == 0) t.setBorderStyle(OUTLINE, BORDER, 4);
			t.setPosition((FlxG.width - t.width) / 2, part[2] - t.height / 2);
			t.alpha = 0;
			ends.push(t);
			add(t);
		}
		add(leaveText = write('PRESS ENTER TO LEAVE', 18, 0xFF969696));
		leaveText.setPosition(26, 687 - leaveText.height / 2);
		add(speedText = write('', 18, 0xFF969696));
		speedText.y = leaveText.y;

		FlxG.sound.playMusic(Paths.music('staff-roll'), 0.85, false);
		#if debug
		if (debugAt > 0)
		{
			clock = debugAt;
			FlxG.sound.music.time = debugAt * 1000;
			help = 0;
		}
		#end
		place(0);
		#if ACHIEVEMENTS_ALLOWED if (!fromMenu) new flixel.util.FlxTimer().start(0.8, _ -> Achievements.showHeld()); #end // el logro del final (el, 28/12/2026)
	}

	/** Lo que Freeplay aun ensena cerrado. */
	function findLocked()
	{
		locked = [for (song => _ in OverworldData.lockedSongs()) song => true];
		for (list in [CodesState.lockedCodeSongs(), Raymond.lockedSongs(), backend.Shops.lockedSongs(), backend.StarGamble.lockedSongs()])
			for (song in list) locked.set(song, true);
	}

	function light(name:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image('staffroll/$name'));
		spr.scrollFactor.set();
		spr.blend = BlendMode.ADD;
		return spr;
	}

	static function write(content:String, size:Int, color:FlxColor):FlxText
	{
		var t:FlxText = new FlxText(0, 0, 0, content, size);
		t.setFormat(Paths.font(FONT), size, color, LEFT);
		t.scrollFactor.set();
		t.antialiasing = ClientPrefs.data.antialiasing;
		return t;
	}

	function buildEmbers()
	{
		var dot:FlxSprite = new FlxSprite().makeGraphic(8, 8, FlxColor.TRANSPARENT, true, 'staffroll-ember');
		flixel.util.FlxSpriteUtil.drawCircle(dot, 4, 4, 3.4, FlxColor.WHITE);
		var random:flixel.math.FlxRandom = new flixel.math.FlxRandom(4);
		for (i in 0...46)
		{
			var size:Float = random.getObject([1, 1, 1, 1.6, 2.2]);
			var spr:FlxSprite = new FlxSprite().loadGraphic(dot.graphic);
			spr.scale.set(size / 3.4, size / 3.4);
			spr.color = random.getObject([0xFFFFF0E1, 0xFFFFBE96, 0xFFFF785A]);
			spr.scrollFactor.set();
			embers.push(spr);
			emberSeeds.push([random.float(0, FlxG.width), random.float(0, FlxG.height), random.float(12, 38), random.float(0, 6.3)]);
			add(spr);
		}
		dot.destroy();
	}

	// ------------------------------------------------------------------ el rodillo

	function push(y:Float, text:String, size:Int, color:FlxColor, x:Float = TEXT_X, left:Bool = false, letter:Bool = false)
		lines.push({y: y, text: text, size: size, color: color, x: x, left: left, letter: letter, spr: null, rule: null});

	/** Escribe unos renglones desde `y` (ver data/staff_roll.json). Devuelve donde acaba. */
	function put(list:Array<String>, y:Float):Float
	{
		for (entry in list)
		{
			if (entry == null || entry == '')
			{
				y += 48;
				continue;
			}
			var mark:String = entry.charAt(0);
			var rest:String = Raymond.fill(entry.substr(1));
			switch (mark)
			{
				case '=':
					push(y, rest, 28, RED);
					y += 40;
				case '*':
					if (rest != '') push(y - 5, rest, 17, GRAY);
					y += 38;
				case '!':
					if (good) continue; // en el bueno ya no esta
					y += 34;
					push(y, rest, 24, HERS);
					y += 48;
				default:
					push(y, Raymond.fill(entry), 22, PAPER);
					y += 31;
			}
		}
		return y;
	}

	/** El nombre de una cancion y su mod; «???» los dos si aun no se ha abierto. */
	function song(id:String, name:String):Array<String>
	{
		id = Paths.formatToSongPath(id);
		if (locked.exists(id)) return ['???', '*???'];
		var info:Dynamic = SongRewards.songInfo(id);
		return [name, '*' + (info != null && info.mod != null ? info.mod : '')];
	}

	function group(part:Dynamic):Array<String>
	{
		var out:Array<String> = ['=' + part.title];
		var songs:Array<Array<String>> = part.songs;
		for (entry in songs) out = out.concat(song(entry[0], entry[1]));
		out.push('');
		return out;
	}

	function buildRoll(text:Dynamic, pictureNames:Dynamic)
	{
		var logo:Array<FlxText> = objects.HakureiStyle.logo();
		push(360, logo[0].text, 76, FlxColor.WHITE, FlxG.width / 2);
		push(430, Raymond.renamed && !good ? 'Raymonds Revenge 2027' : 'Playground 2026', 40, 0xFFFF78AA, FlxG.width / 2);
		for (t in logo) t.destroy();
		push(770, 'STAFF ROLL', 36, FlxColor.WHITE, FlxG.width / 2);

		var y:Float = put(text.intro, 935);
		var zones:Array<{names:Array<String>, from:Float, to:Float}> = [];
		for (world in WORLDS)
		{
			var file:OverworldFile = OverworldData.loadCached('world$world');
			if (file == null) continue;
			var from:Float = y;
			var name:String = file.displayName != null ? file.displayName : 'world$world';
			var been:Bool = OverworldData.isWorldVisited('world$world');
			var list:Array<String> = ['=' + (been ? name.substr(name.indexOf(' ') + 1) : '???')];
			for (node in file.nodes)
				if (node.type == 'level' && node.song != null && node.song != '' && !node.song.startsWith('tutorial')) list = list.concat(been ? song(node.song, backend.SecondSong.nameOf(node)) : ['???', '*???']);
			list.push('');
			y = put(list, y);
			var names:Array<String> = Reflect.field(pictureNames, world);
			zones.push({names: names.map(name -> been && !locked.exists(name) ? name : UNSEEN), from: from, to: y}); // la que va con «???» tampoco se ensena
		}
		zones[0].from = 1100; // las de W1 empiezan con el rodillo
		y = put(group(text.offMap), y);
		zones[zones.length - 1].to = y;
		var hers:Float = y;
		y = put(text.tail, put(group(text.raymond), y));
		var pictures:Array<String> = pictureNames.raymond;
		zones.push({names: good ? pictures : [pictures[0]], from: hers, to: y + 60}); // You Are y Daisuki, solo en el bueno

		for (zone in zones)
			for (i => name in zone.names)
				cards.push({y: zone.from + (zone.to - zone.from) * i / zone.names.length + [0, 14, -10][cards.length % 3], song: name, spr: null});
		// que se pisen solo un poco, como en el original, y que no se salgan por abajo
		for (i in 1...cards.length) cards[i].y = Math.max(cards[i].y, cards[i - 1].y + CARD_GAP);
		cards[cards.length - 1].y = Math.min(cards[cards.length - 1].y, y);
		var i:Int = cards.length - 1;
		while (--i >= 0) cards[i].y = Math.min(cards[i].y, cards[i + 1].y - CARD_GAP);

		letterY = y + 370;
		buildLetter(text);
	}

	function buildLetter(text:Dynamic)
	{
		var y:Float = letterY + 109;
		push(y, Raymond.fill(FlxG.save.data.raymondName != null ? text.greeting : text.greetingNoName), 28, RED, LETTER_X, true, true);
		y += 39;
		var parts:Array<String> = good ? text.good : text.bad;
		var each:Array<String> = text.each;
		var ruler:FlxText = write('', 22, PAPER);
		for (part in parts)
		{
			if (part != null && part.indexOf('{DIED}') > -1 && Raymond.counted('raymondTries') < 2) part = text.once;
			part = fill(part == null ? each[Std.int(Math.max(0, ending > 3 ? ending - 1 : ending))] : part);
			var sign:Bool = part.charAt(0) == '\u2014';
			var line:String = '';
			for (word in part.split(' '))
			{
				var next:String = line == '' ? word : '$line $word';
				ruler.text = next;
				if (line != '' && ruler.width > LETTER_W)
				{
					push(y, line, 22, PAPER, LETTER_X, true, true);
					y += 27;
					line = word;
				}
				else line = next;
			}
			push(y, line, 22, sign ? RED : PAPER, LETTER_X, true, true);
			y += 45;
		}
		ruler.destroy();
	}

	static function fill(text:String):String
	{
		if (text.indexOf('{WORLDS}') > -1)
		{
			var been:Int = Lambda.count(['0'].concat(WORLDS), world -> OverworldData.isWorldVisited('world$world'));
			text = text.replace('{WORLDS}', NUMBERS[Std.int(FlxMath.bound(been, 1, NUMBERS.length - 1))]);
		}
		if (text.indexOf('{DIED}') > -1) text = text.replace('{DIED}', '${Raymond.counted('raymondTries')}');
		return Raymond.fill(text);
	}

	// ------------------------------------------------------------------ en marcha

	/** Lo que ha subido el rodillo: a la misma velocidad y, los dos ultimos segundos, frenando para que la carta se pose. */
	function risen(t:Float):Float
	{
		var u:Float = t - START, all:Float = LETTER - START;
		if (u <= 0) return 0;
		if (u < all - 2) return speed * u;
		if (u >= all) return letterY;
		var last:Float = u - all + 2;
		return speed * (all - 2) + speed * (last - last * last / 4);
	}

	/** El golpe de graves de ahora mismo, de 0 a 1. */
	function pulse():Float
	{
		if (!ClientPrefs.data.flashing || FlxG.sound.music == null || !FlxG.sound.music.playing) return 0;
		var now:Float = FlxG.sound.music.time;
		var best:Float = 0;
		var from:Int = 0, to:Int = beats.length;
		while (from < to) // el primero que aun no ha sonado
		{
			var mid:Int = (from + to) >> 1;
			if (beats[mid][0] <= now) from = mid + 1;
			else to = mid;
		}
		for (i in Std.int(Math.max(0, from - 4))...from) best = Math.max(best, beats[i][1] * Math.exp(-(now - beats[i][0]) / 280));
		return best;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (leaving) return;
		var rate:Float = 1;
		if (whole) {}
		else if (controls.pressed('ui_down') || controls.pressed('ui_right')) rate = FAST;
		else if (controls.pressed('ui_up') || controls.pressed('ui_left')) rate = SLOW;
		if (rate != 1 && clock < END) synced = false;
		speedText.text = clock >= END || rate == 1 ? '' : rate > 1 ? '>> x3' : '<< x0.4';
		speedText.x = FlxG.width - 26 - speedText.width;

		if (synced && FlxG.sound.music != null && FlxG.sound.music.playing) clock = Math.max(clock, FlxG.sound.music.time / 1000);
		else clock += elapsed * rate;
		if (whole && clock >= END)
		{
			whole = false;
			FlxG.save.data.creditsSeen = true;
			FlxG.save.flush();
		}
		help -= elapsed;
		place(elapsed);

		if (whole) return;
		if (controls.ACCEPT || controls.BACK)
		{
			// la primera pulsacion a mitad solo ensena como se sale: la de cerrar un cuadro de antes no se come la carta
			if (leaveText.alpha > 0.5) leave();
			else help = 3;
		}
		else if (clock > LAST + 6) leave();
	}

	function place(elapsed:Float)
	{
		var beat:Float = 1 + 0.45 * pulse();
		var up:Float = risen(clock);
		var letter:Float = FlxMath.bound((up - letterY + 900) / 900, 0, 1); // lo cerca que esta la carta
		var gone:Float = FlxMath.bound((clock - FADE) / (END - FADE), 0, 1);
		var ended:Float = clock - END;

		var red:Float = beat * (1 + 0.4 * letter);
		var close:Float = letter;
		if (good && clock > LETTER) red *= 1 - 0.75 * FlxMath.bound((clock - LETTER) / (FADE - LETTER), 0, 1); // se apaga mientras se lee
		if (ended >= 0)
		{
			red = beat * (good ? 0.3 : 1.3);
			close = 0;
		}
		red *= Math.min(1, clock / 1.4) / BRIGHT;
		glow.alpha = red * (1 - close);
		glowLetter.alpha = red * close;

		var warm:Float = good && ended >= 0 ? 0.35 : good && clock > LETTER ? 0.6 : 1;
		for (i => spr in embers)
		{
			var seed:Array<Float> = emberSeeds[i];
			spr.setPosition(seed[0] + 14 * Math.sin(clock * 0.7 + seed[3]) - 4, FlxMath.wrap(Std.int(seed[1] - seed[2] * clock), -10, 730) - 4);
			spr.y += seed[1] - seed[2] * clock - Std.int(seed[1] - seed[2] * clock); // la parte que se come el entero
			spr.alpha = warm * (0.25 + 0.45 * (0.5 + 0.5 * Math.sin(clock * 2.1 + seed[3] * 3)));
		}

		var landed:Float = FlxMath.bound((up - letterY + 60) / 60, 0, 1);
		for (line in lines)
		{
			var y:Float = line.y - up;
			if (y < -60 || y > FlxG.height + 60 || gone >= 1)
			{
				if (line.spr != null)
				{
					texts.remove(line.spr, true);
					line.spr = FlxDestroyUtil.destroy(line.spr);
					if (line.rule != null) texts.remove(line.rule, true);
					line.rule = FlxDestroyUtil.destroy(line.rule);
				}
				continue;
			}
			if (line.spr == null) build(line);
			var show:Float = FlxMath.bound(Math.min(y / 130, (719 - y) / 110) * (line.letter ? 1 + 1.6 * landed : 1), 0, 1) * (1 - gone) * Math.min(1, clock / 1.4);
			line.spr.y = y - line.spr.height / 2;
			line.spr.alpha = show;
			if (line.rule != null)
			{
				line.rule.y = y + 20;
				line.rule.alpha = show;
			}
		}

		for (i => card in cards)
		{
			var y:Float = card.y - up;
			if (y < -340 || y > FlxG.height + 10)
			{
				if (card.spr != null)
				{
					pictures.remove(card.spr, true);
					card.spr = FlxDestroyUtil.destroy(card.spr);
				}
				continue;
			}
			if (card.spr == null) card.spr = picture(card.song, i);
			card.spr.y = y + 13;
			card.spr.alpha = Math.min(1, clock / 1.4);
		}

		for (i => t in ends) t.alpha = ended < 0 ? 0 : FlxMath.bound(i == 0 ? ended / 0.6 : (ended - 1.1) / 0.6, 0, 1);
		var tip:Float = ended >= 0 ? FlxMath.bound((ended - 1.1) / 0.6, 0, 1) : whole ? 0 : FlxMath.bound(Math.min(help, clock - 0.8), 0, 1);
		leaveText.alpha = tip;
	}

	function build(line:RollLine)
	{
		var big:Bool = line.size >= 40 || line.text == 'STAFF ROLL';
		line.spr = write(line.text, line.size, line.color);
		if (line.size >= 40) line.spr.font = Paths.font(objects.HakureiStyle.FONT);
		else if (big) line.spr.setBorderStyle(OUTLINE, BORDER, 2);
		line.spr.x = line.left ? line.x : line.x - line.spr.width / 2;
		texts.add(line.spr);
		if (line.size != 28) return;
		// los titulos llevan una raya debajo
		line.rule = new FlxSprite(line.left ? line.x : line.spr.x - 35, 0).makeGraphic(1, 1, FlxColor.WHITE);
		line.rule.color = RULE;
		line.rule.scale.set(line.spr.width + (line.left ? 66 : 70), 2);
		line.rule.updateHitbox();
		line.rule.scrollFactor.set();
		texts.add(line.rule);
	}

	/** Una captura, con un borde transparente para que al inclinarla no salgan dientes. */
	function picture(name:String, i:Int):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		if (name == UNSEEN)
		{
			spr.loadGraphic(unseen());
			return pinned(spr, i);
		}
		var path:String = Paths.getPath('images/staffroll/cards/$name.jpg', IMAGE);
		var card:BitmapData = sys.FileSystem.exists(path) ? BitmapData.fromFile(path) : null;
		if (card != null)
		{
			var framed:BitmapData = new BitmapData(card.width + 4, card.height + 4, true, 0);
			framed.copyPixels(card, card.rect, new Point(2, 2));
			card.dispose();
			spr.loadGraphic(flixel.graphics.FlxGraphic.fromBitmapData(framed, true));
			spr.graphic.destroyOnNoUse = true;
		}
		return pinned(spr, i);
	}

	/** La captura de un mundo al que no se ha llegado (el, 28/12/2026): el mismo hueco, a oscuras y con un interrogante. */
	function unseen():BitmapData
	{
		var card:BitmapData = new BitmapData(CARD_W + 4, CARD_H + 4, true, 0);
		card.fillRect(new openfl.geom.Rectangle(2, 2, CARD_W, CARD_H), RULE);
		card.fillRect(new openfl.geom.Rectangle(5, 5, CARD_W - 6, CARD_H - 6), 0xFF0C0608);
		var mark:FlxText = write('?', 150, RULE);
		mark.drawFrame(true);
		card.copyPixels(mark.pixels, mark.pixels.rect, new Point((card.width - mark.pixels.width) / 2, (card.height - mark.pixels.height) / 2), null, null, true);
		mark.destroy();
		return card;
	}

	function pinned(spr:FlxSprite, i:Int):FlxSprite
	{
		spr.scrollFactor.set();
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.angle = i % 2 == 0 ? 3 : -3;
		spr.x = (i % 2 == 0 ? 969 : 899) - spr.width / 2;
		pictures.add(spr);
		return spr;
	}

	function leave()
	{
		leaving = true;
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(1.2, 0);
		FlxG.camera.fade(FlxColor.BLACK, 1.2, false, function()
		{
			if (fromMenu) MusicBeatState.switchState(new CreditsMenuState());
			else if (good) // y que fue de MariSAD y de Buggy
			{
				FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
				MusicBeatState.switchState(new RaymondFinaleState('friends'));
			}
			else RaymondFinale.afterCredits();
		});
	}
}
