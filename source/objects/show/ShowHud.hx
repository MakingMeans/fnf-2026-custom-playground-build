package objects.show;

import flixel.group.FlxGroup;
import flixel.text.FlxText;

/**
 * El marcador del encuentro de W14 (28/12/2026): las estrellas que quedan, con las cifras de Star Gamble; por que dibujo va, lo que quita cada nota (30/12/2026: por tramos) y
 * una casilla por dibujo, del color de lo que costo. Tambien la nota de cada hoja y lo que dice cada una mientras se dibuja.
 */
class ShowHud extends FlxGroup
{
	static inline final BAD:FlxColor = 0xFFFF5A5A;
	/** De no quitar nada a quitar lo que mas. */
	static final TIERS:Array<FlxColor> = [0xFF7CF08A, 0xFFE6F06E, 0xFFFFC04A, 0xFFFF8A48, BAD];
	static inline final GOLD:FlxColor = 0xFFFFE14D;
	static inline final GREY:FlxColor = 0xFFC8C8DC;
	static inline final DIGIT:Int = 5;
	static inline final COLUMNS:Int = 10;
	/** Donde acaba la hoja: las frases cortas, a su derecha. */
	static inline final SHEET_END:Float = 892;

	var total:Int;
	/** Los tramos: desde que nota y cuantas quita. */
	var tiers:Array<Array<Int>>;
	/** Las que mas quita una hoja. */
	var worst:Int = 0;
	var rows:Array<FlxText> = [];
	var star:FlxSprite;
	var digits:Array<FlxSprite> = [];
	var loss:FlxText;
	var number:FlxText;
	var cells:Array<FlxSprite> = [];
	var frame:FlxSprite;
	var got:FlxText;
	var remark:FlxText;
	var quip:FlxText;
	var gotTime:Float = 0;
	var quipTime:Float = 0;
	var lossTime:Float = 0;
	/** Las que se ven ahora mismo. */
	var shown:Int = -1;
	var red:Bool = false;
	var time:Float = 0;

	public function new(total:Int, tiers:Array<Array<Int>>)
	{
		super();
		this.total = total;
		this.tiers = tiers;
		for (tier in tiers) worst = Std.int(Math.max(worst, tier[1]));
		add(star = new FlxSprite(34, 52).loadGraphic(Paths.image('star-gamble/PowerStar')));
		star.setGraphicSize(84);
		star.updateHitbox();
		star.antialiasing = ClientPrefs.data.antialiasing;
		for (i in 0...3)
		{
			var digit:FlxSprite = new FlxSprite();
			digit.frames = Paths.getSparrowAtlas('star-gamble/sgfont');
			digit.scale.set(DIGIT, DIGIT);
			digit.antialiasing = false;
			digits.push(digit);
			add(digit);
		}
		label(160, 148, 'STAR POWER', 24, GOLD);
		loss = label(326, 128, '', 56, BAD, 5);
		loss.visible = false;
		label(1090, 52, 'DRAWING', 28, GREY);
		number = label(1090, 80, '', 68, FlxColor.WHITE, 5);
		label(1090, 160, backend.GameLines.at('drawing_tiers'), 24, GREY);
		for (i => tier in tiers) // de un vistazo, lo que cuesta cada nota
		{
			var from:String = i < tiers.length - 1 ? backend.GameLines.at('drawing_tiers', 1, ['N' => '${tier[0]}']) : backend.GameLines.at('drawing_tiers', 2, ['N' => '${tiers[i - 1][0]}']);
			var row:FlxText = label(1090, 188 + i * 20, StringTools.rpad(from, ' ', 11) + StringTools.lpad(tier[1] == 0 ? '0' : '-${tier[1]}', ' ', 3), 20, TIERS[i], 2);
			rows.push(row);
		}
		add(frame = new FlxSprite().makeGraphic(20, 21, GOLD));
		for (i in 0...total)
		{
			var cell:FlxSprite = new FlxSprite(990 + (i % COLUMNS) * 21, 294 + Std.int(i / COLUMNS) * 22).makeGraphic(16, 17, FlxColor.WHITE);
			cell.color = 0xFF3C3C4C;
			cells.push(cell);
			add(cell);
		}
		got = label(640, 288, '', 76, FlxColor.WHITE, 6);
		remark = label(640, 372, '', 34, FlxColor.WHITE, 5);
		add(quip = UndertaleUI.text(0, 384, 300, '', FlxColor.WHITE, CENTER, 32));
		quip.borderStyle = FlxTextBorderStyle.OUTLINE;
		quip.borderColor = FlxColor.BLACK;
		quip.borderSize = 3;
		got.visible = remark.visible = quip.visible = false;
	}

	/** Un rotulo centrado en `x`. */
	function label(x:Float, y:Float, text:String, size:Int, color:FlxColor, border:Float = 3):FlxText
	{
		var out:FlxText = new FlxText(x - 300, y, 600, text, size);
		out.setFormat(Paths.font('vcr.ttf'), size, color, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		out.borderSize = border;
		out.antialiasing = ClientPrefs.data.antialiasing;
		add(out);
		return out;
	}

	public function stars(count:Int)
	{
		if (shown == count) return;
		shown = count;
		var text:String = '$count';
		var x:Float = 128;
		for (i => digit in digits)
		{
			digit.visible = i < text.length;
			if (!digit.visible) continue;
			digit.animation.frameName = text.charAt(i) + '0000';
			digit.updateHitbox();
			digit.setPosition(x, star.y + (star.height - digit.height) / 2);
			x += digit.width + 6;
		}
	}

	/** Va por ese dibujo (desde 0). */
	public function page(i:Int)
	{
		number.text = '${i + 1}/$total';
		frame.setPosition(cells[i].x - 2, cells[i].y - 2);
		for (row in rows) row.alpha = 1;
	}

	/** La nota de esa hoja, el tramo en que cae y lo que se dice de ella. */
	public function grade(i:Int, score:Float, tier:Int, said:String)
	{
		cells[i].color = got.color = TIERS[tier];
		got.text = '$score%';
		remark.text = said;
		for (k => row in rows) row.alpha = k == tier ? 1 : 0.35;
		got.visible = remark.visible = true;
		got.alpha = remark.alpha = 1;
		got.scale.set(1.5, 1.5);
		gotTime = 1.3; // que no se junte con la hoja siguiente
	}

	/** Las que quitan, junto al contador, que se pone en rojo mientras baja. */
	public function lose(count:Int)
	{
		loss.text = '-$count';
		lossTime = 1.4;
		loss.visible = true;
	}

	/** Una frase corta encima de quien la dice. */
	public function say(text:String, x:Float, color:FlxColor)
	{
		quip.text = text;
		quip.color = color;
		quip.setPosition(FlxMath.bound(x - 150, SHEET_END, FlxG.width - 306), 424 - quip.height);
		quip.visible = true;
		quip.alpha = 1;
		quipTime = 2.4 + text.length * 0.02;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		var size:Float = FlxMath.lerp(got.scale.x, 1, Math.min(1, elapsed * 14));
		got.scale.set(size, size);
		gotTime -= elapsed;
		if (gotTime < 0.3) got.alpha = remark.alpha = Math.max(0, gotTime / 0.3);
		quipTime -= elapsed;
		if (quipTime < 0.3) quip.alpha = Math.max(0, quipTime / 0.3);
		lossTime -= elapsed;
		loss.visible = lossTime > 0;
		loss.y = 128 - 16 * Math.min(1, 1.4 - Math.max(0, lossTime));
		var hot:Bool = lossTime > 0 || shown <= worst && Std.int(time * 3) % 2 == 0; // si una hoja mala ya acaba con todo, parpadea
		if (hot == red) return;
		red = hot;
		for (digit in digits) digit.color = red ? 0xFFFF5050 : FlxColor.WHITE;
	}
}
