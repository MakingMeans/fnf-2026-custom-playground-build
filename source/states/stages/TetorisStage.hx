package states.stages;

import backend.CardLife;
import objects.Note;

/**
 * Tetoris (pack Vocaloid V10, W9; 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md): un **tablero que se llena**, a la izquierda de las flechas. Cada fallo mete
 * por debajo una fila gris (con un hueco), que empuja a las demas hacia arriba; 20 notas seguidas borran una; con 12 filas se pierde la cancion.
 * Los numeros son del usuario. La barra de vida sigue como siempre.
 *  - Carta amarilla: la mitad de los fallos no meten fila (`CardLife.roll`, como en las demas cuentas; uno de cada veinte mete dos). Cada bloque
 *    amarillo borra tres.
 *  - Un fallo que se come un objeto (Eraser, Old Ring) no mete fila. Un 1-Up deja el tablero en 6.
 *  - `gaugePeak` es la altura mayor (mision 'gauge') y `ownScore`, 1 si el tablero esta vacio (mision 'own').
 * Dibujos y sonidos: tools/build_w8_w9_art.py.
 */
@:access(states.PlayState)
class TetorisStage extends VocaloidVideoStage
{
	static inline final ROWS:Int = 12;
	static inline final COLUMNS:Int = 10;
	static inline final CLEAR_COMBO:Int = 20;
	static inline final BLOCK_ROWS:Int = 3;
	/** Desde esta altura, el marco parpadea en rojo. */
	static inline final DANGER:Int = 9;
	static inline final CELL:Int = 24;
	/** El hueco del tablero dentro del marco (w9/board). */
	static inline final INNER:Int = 8;

	var rows:Array<TetorisRow>;
	var streak:Int;
	var lastMisses:Int;
	var board:FlxSprite;
	var glow:FlxSprite;
	var bar:FlxSprite;
	var barBack:FlxSprite;
	var count:FlxText;
	var label:FlxText;
	var flash:FlxSprite;
	var shake:Float;
	var time:Float;
	var lost:Bool;

	override function createPost()
	{
		super.createPost();
		rows = [];
		streak = 0;
		lastMisses = play.songMisses;
		shake = time = 0;
		lost = false;
		play.gaugePeak = 0;
		play.ownScore = 1;
		play.blockCounter = function(n:Int) clearRows(n * BLOCK_ROWS);
		play.itemRevive = function()
		{
			lost = false;
			clearRows(rows.length - Std.int(ROWS / 2));
		};

		var x:Float = 44;
		var y:Float = 196;
		board = hudSprite(x - INNER, y - INNER, 'w9/board');
		glow = hudSprite(x - INNER, y - INNER, 'w9/board-danger');
		glow.alpha = 0;
		flash = new FlxSprite(x, y).makeGraphic(1, 1, FlxColor.WHITE);
		flash.cameras = [camHUD];
		flash.scale.set(CELL * COLUMNS, CELL);
		flash.updateHitbox();
		flash.alpha = 0;

		var under:Float = y + CELL * ROWS + INNER + 8;
		barBack = new FlxSprite(x, under).makeGraphic(CELL * COLUMNS, 10, 0xFF20232E);
		bar = new FlxSprite(x, under).makeGraphic(CELL * COLUMNS, 10, 0xFFFFD83C);
		bar.origin.set(0, 5);
		for (spr in [barBack, bar])
		{
			spr.cameras = [camHUD];
			add(spr);
		}
		label = text(x, under + 14, CELL * COLUMNS, 17, LEFT);
		count = text(x, y - INNER - 30, CELL * COLUMNS, 22, CENTER);
		add(flash);
		for (name in ['mech/row', 'mech/clear', 'mech/topout']) Paths.sound(name);
		refresh();
		for (spr in all()) spr.visible = !Curses.hudHidden();
	}

	function all():Array<FlxSprite>
		return [board, glow, barBack, bar, label, count];

	function hudSprite(x:Float, y:Float, image:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y).loadGraphic(Paths.image(image));
		spr.cameras = [camHUD];
		add(spr);
		return spr;
	}

	function text(x:Float, y:Float, width:Float, size:Int, align:FlxTextAlign):FlxText
	{
		var spr:FlxText = new FlxText(x, y, width, '', size);
		spr.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, align, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		spr.borderSize = 2;
		spr.cameras = [camHUD];
		add(spr);
		return spr;
	}

	/** Donde va la fila `i` (0, la de abajo). */
	inline function rowY(i:Int):Float
		return board.y + INNER + CELL * (ROWS - 1 - i);

	/** Una fila nueva por debajo de todas. */
	function addRow()
	{
		if (lost) return;
		var hole:Int = FlxG.random.int(0, COLUMNS - 1, rows.length > 0 ? [rows[0].hole] : null);
		var spr:FlxSprite = new FlxSprite(board.x + INNER, rowY(-1)).loadGraphic(Paths.image('w9/row'), true, CELL * COLUMNS, CELL);
		spr.animation.add('row', [hole], 0);
		spr.animation.play('row');
		spr.cameras = [camHUD];
		spr.visible = board.visible;
		insert(members.indexOf(board) + 1, spr);
		rows.unshift({spr: spr, hole: hole});
		shake = 1;
		FlxG.sound.play(Paths.sound('mech/row'), 0.7);
		play.trackGauge(rows.length);
		if (rows.length >= ROWS) topOut();
		refresh();
	}

	/** Doce filas: se pierde. En practica, o si aguanta un objeto (Starman, Super Mushroom, los segundos de despues de un 1-Up), se va una fila. */
	function topOut()
	{
		if (!play.practiceMode) play.health = 0;
		if (play.health > 0 || play.practiceMode)
		{
			clearRows(1);
			return;
		}
		lost = true;
		FlxG.sound.play(Paths.sound('mech/topout'), 0.9);
	}

	function clearRows(n:Int)
	{
		n = Std.int(Math.min(n, rows.length));
		if (n <= 0) return;
		for (i in 0...n)
		{
			var row:TetorisRow = rows.shift(); // las de abajo
			remove(row.spr, true);
			row.spr.destroy();
		}
		flash.scale.y = CELL * n;
		flash.updateHitbox();
		flash.setPosition(board.x + INNER, rowY(n - 1));
		flash.alpha = 0.9;
		FlxG.sound.play(Paths.sound('mech/clear'), 0.6);
		refresh();
	}

	function refresh()
	{
		play.ownScore = rows.length < 1 ? 1 : 0;
		count.text = 'ROWS ${rows.length}/$ROWS';
		count.color = rows.length >= DANGER ? 0xFFFF5A5A : (rows.length > ROWS / 2 ? 0xFFFFC24A : FlxColor.WHITE);
		label.text = rows.length < 1 ? 'CLEAR!' : 'LINE CLEAR $streak/$CLEAR_COMBO';
	}

	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (note.isSustainNote || note.blockColor.length > 0 || note.hitCausesMiss) return;
		streak++;
		if (streak >= CLEAR_COMBO)
		{
			if (rows.length > 0)
			{
				streak = 0;
				clearRows(1);
			}
			else streak = CLEAR_COMBO;
		}
		refresh();
	}

	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		missed();
	}

	override function noteMissPress(direction:Int)
	{
		super.noteMissPress(direction);
		missed();
	}

	/** Solo lo que ha contado como fallo: los trozos de una nota larga ya fallada tambien llegan aqui. */
	function missed()
	{
		if (play.songMisses <= lastMisses || play.endingSong) return;
		lastMisses = play.songMisses;
		streak = 0;
		if (!play.missSpared) for (i in 0...CardLife.roll()) addRow();
		refresh();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (board == null || play.paused) return;
		time += elapsed;
		shake = Math.max(0, shake - elapsed * 5);
		var dx:Float = Math.sin(time * 70) * 4 * shake;
		for (i => row in rows)
		{
			var y:Float = rowY(i);
			row.spr.y = Math.abs(row.spr.y - y) < 1 ? y : FlxMath.lerp(y, row.spr.y, Math.exp(-elapsed * 22));
			row.spr.offset.x = dx;
		}
		flash.alpha = Math.max(0, flash.alpha - elapsed * 4);
		flash.visible = board.visible && flash.alpha > 0;
		var fill:Float = streak / CLEAR_COMBO;
		bar.scale.x = FlxMath.lerp(fill, bar.scale.x, Math.exp(-elapsed * 14));
		glow.alpha = rows.length >= DANGER ? 0.5 + 0.5 * Math.sin(time * 9) : 0;
	}
}

typedef TetorisRow =
{
	var spr:FlxSprite;
	var hole:Int;
}
