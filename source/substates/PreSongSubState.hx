package substates;

import backend.Cards;
import backend.Highscore;
import backend.Items;
import backend.OverworldData;
import backend.SongRewards;
import flixel.util.FlxStringUtil;
import objects.UndertaleUI;

/**
 * El menu previo a una cancion del mapa (19/12/2026, peticion del usuario), al estilo del inventario: su portada, los datos del
 * Freeplay, sus estrellas y como se sacan, lo que dan todas y, abajo, jugar o volver. Arriba y abajo cambian entre NORMAL y
 * REMIX (bloqueado hasta superar la normal); con los lados se pasa a BACK y la tecla de volver sale siempre. A la derecha van,
 * sin texto, los objetos en uso (de 0 a 3) y las cartas equipadas (de 0 a 2). Ver docs/specs/pre-song-menu.md.
 * Con `viewOnly` (21/12/2026, la lista de niveles con L): solo se mira, sin PLAY; el corazon se queda en BACK y arriba y abajo
 * siguen cambiando entre NORMAL y REMIX. No escribe nada.
 */
class PreSongSubState extends MusicBeatSubstate
{
	static final DIM:FlxColor = 0xFF686874;    // lo bloqueado
	static final WAITING:FlxColor = 0xFFCDCDD6; // una estrella que falta
	static inline final INFO_X:Float = 556;
	static inline final VALUE_X:Float = 740;
	static inline final ROW:Float = 34;
	static inline final BAR_Y:Float = 590;
	static inline final BACK_X:Float = 548;

	var world:String;
	var node:OverworldNodeFile;
	var onPlay:Bool->Void;
	/** Solo mirar: sin PLAY (la lista de niveles). */
	var viewOnly:Bool;
	var hasRemix:Bool;
	/** Su batalla espera (backend/RaymondFinale.waiting). */
	public var raymond(default, null):Bool = false;
	/** El alma a la que se puede llamar aqui (backend/Souls.at): SOUL va en el sitio del remix. */
	public var soul(default, null):backend.Souls.SoulNote = null;
	/** Su danmaku se pago a Raymond y falta su estrella (el usuario, 29/12/2026): una vuelta mas del selector, y `danmaku` es que esta puesta. */
	var choosing:Bool = false;
	public var danmaku(default, null):Bool = false;
	var remixOpen:Bool;
	var remix:Bool = false;
	/** En 4 teclas (el Heart Locket, backend/FourKeys): una vuelta mas del selector por cada version que se pueda, con su nombre. */
	var four(default, set):Bool = false;
	inline function set_four(on:Bool):Bool
		return four = backend.FourKeys.chosen = on;
	var onBack:Bool = false;
	var chosen:Bool = false;
	#if debug var testTime:Float = 0; #end
	var opening:Bool = true; // el fotograma en que se abre

	/** Lo que cambia al pasar de NORMAL a REMIX. */
	var page:FlxTypedGroup<FlxSprite>;
	var heart:FlxSprite;
	var playTxt:FlxText;
	var backTxt:FlxText;
	var arrows:Array<FlxSprite> = [];
	var lock:FlxSprite;
	var lockEdge:FlxSprite;
	var backX:Float = BACK_X;
	/** Los objetos puestos, de derecha a izquierda, y el aviso de los que en esta cancion no hacen nada (la Wind-up Key donde no hay contador). */
	var icons:Array<FlxSprite> = [];
	var idleTxt:FlxText;

	/** `onPlay`: se ha elegido jugar; true con el remix. Cerrarlo es cosa de quien lo abre. Con `viewOnly`, `onPlay` no se usa. */
	public function new(camera:FlxCamera, world:String, node:OverworldNodeFile, onPlay:Bool->Void, viewOnly:Bool = false)
	{
		super();
		cameras = [camera];
		this.world = world;
		this.node = node;
		this.onPlay = onPlay;
		this.viewOnly = viewOnly;
		if (viewOnly) onBack = true;
		hasRemix = node.remix != null && node.remix.length > 0;
		remixOpen = OverworldData.isCompleted(world, node.id);
		// se salio a medias de la batalla de Raymond que va detras de esta cancion: en el sitio del remix, volver con ella
		raymond = !viewOnly && !hasRemix && backend.RaymondFinale.waiting(node);
		if (raymond)
		{
			hasRemix = remixOpen = true;
			remix = backend.RaymondFinale.step != null; // algo a medias, delante; repetir el final ya visto, detras de NORMAL
		}
		soul = viewOnly || hasRemix ? null : backend.Souls.at(node);
		if (soul != null)
		{
			hasRemix = true;
			remixOpen = OverworldData.isCompleted(world, node.id) && Cards.equipped().contains('black');
		}
		four = false;
		choosing = !viewOnly && backend.DanmakuData.choosable(node, world);
	}

	/** La hoja del danmaku pagado: su jefa en vez de la portada, y lo que se lleva hecho en el. */
	function buildDanmaku()
	{
		var id:String = node.danmaku;
		var data:Dynamic = backend.DanmakuData.load(id);
		var back:FlxSprite = new FlxSprite(206, 46).loadGraphic(Paths.image('danmaku/fields/$id'));
		var zoom:Float = 300 / Math.min(back.frameWidth, back.frameHeight);
		var side:Float = 300 / zoom;
		back.clipRect = new flixel.math.FlxRect((back.frameWidth - side) / 2, (back.frameHeight - side) / 2, side, side);
		back.origin.set();
		back.scale.set(zoom, zoom);
		back.offset.set(back.clipRect.x * zoom, back.clipRect.y * zoom);
		back.color = 0xFF8C8C96;
		var her:FlxSprite = new FlxSprite().loadGraphic(Paths.image('danmaku/cutins/' + backend.DanmakuData.str(data, 'boss', '')));
		zoom = 292 / her.frameHeight;
		side = Math.min(her.frameWidth, 300 / zoom);
		her.clipRect = new flixel.math.FlxRect((her.frameWidth - side) / 2, 0, side, her.frameHeight);
		her.origin.set();
		her.scale.set(zoom, zoom);
		her.setPosition(206 + (300 - her.frameWidth * zoom) / 2, 54);
		for (spr in [back, her])
		{
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.scrollFactor.set();
			page.add(spr);
		}

		mine = []; // las maldiciones no llegan al danmaku
		page.add(UndertaleUI.text(INFO_X, 52, 0, backend.DanmakuData.str(data, 'name', '').toUpperCase(), FlxColor.WHITE, LEFT, 32, UndertaleUI.HUD_FONT));
		page.add(UndertaleUI.text(INFO_X, 86, 520, backend.DanmakuData.str(data, 'place', ''), UndertaleUI.GRAY));
		var hi:Float = backend.DanmakuData.hiScore(id);
		var values:Array<String> = [
			hi > 0 ? backend.DanmakuData.commas(hi) : backend.GameLines.at('danmaku_choice', 5),
			backend.DanmakuData.cardsCaptured(id) + ' / ' + backend.DanmakuData.cardNames(id).length,
			'' + backend.DanmakuData.tries(id)
		];
		for (i => value in values)
		{
			page.add(UndertaleUI.text(INFO_X, rowY(i), 184, backend.GameLines.at('danmaku_choice', 2 + i), UndertaleUI.GRAY));
			page.add(UndertaleUI.text(VALUE_X, rowY(i), 0, value));
		}
	}

	/** Esa version (la normal o el remix) se puede jugar en 4 teclas. */
	inline function offersFour(remix:Bool):Bool
		return !(remix && (raymond || soul != null)) && backend.FourKeys.offered(remix ? node.remix : node.song);

	/** Las vueltas del selector, en orden: [remix, 4 teclas]; con un tercero, el danmaku pagado. */
	function versions():Array<Array<Bool>>
	{
		var out:Array<Array<Bool>> = [[false, false]];
		if (choosing) out.push([false, false, true]);
		if (offersFour(false)) out.push([false, true]);
		if (hasRemix)
		{
			out.push([true, false]);
			if (offersFour(true)) out.push([true, true]);
		}
		return out;
	}

	/** Hay mas de una version: el selector lleva flechas. */
	var several:Bool = false;

	override function create()
	{
		super.create();
		#if debug
		// -presong <remix|back>: como sale al abrirlo, para las capturas
		var at:Int = Sys.args().indexOf('-presong');
		var how:String = at > -1 && at + 1 < Sys.args().length ? Sys.args()[at + 1] : '';
		if (how == 'remix') remix = hasRemix;
		else if (how == 'back') onBack = true;
		else if (how == 'danmaku') danmaku = choosing;
		else if (how == '4k') four = offersFour(false);
		else if (how == '4kremix') remix = four = hasRemix && offersFour(true);
		#end
		several = versions().length > 1;

		var dim:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		dim.alpha = 0.6;
		dim.scrollFactor.set();
		add(dim);

		add(UndertaleUI.box(200, 40, 312, 312));
		add(UndertaleUI.box(528, 40, 552, 312));
		add(UndertaleUI.box(200, 368, 880, 206));
		add(UndertaleUI.box(200, BAR_Y, 880, 90));
		page = new FlxTypedGroup<FlxSprite>();
		add(page);

		// abajo: jugar (con su hueco fijo, del ancho de NORMAL), BACK y lo que se lleva puesto
		var slot:Float = raymond || choosing || (hasRemix && offersFour(true)) ? 176 : (several ? 144 : 300); // RAYMOND y 4K REMIX son mas largos que NORMAL
		// solo mirar y sin remix: BACK ocupa el sitio de PLAY (maqueta 04)
		backX = viewOnly && !several ? 276 : BACK_X;
		playTxt = UndertaleUI.text(several ? 266 : 276, BAR_Y + 30, slot, 'PLAY', UndertaleUI.YELLOW, several ? CENTER : LEFT, 32, UndertaleUI.HUD_FONT);
		backTxt = UndertaleUI.text(backX, BAR_Y + 30, 200, 'BACK', FlxColor.WHITE, LEFT, 32, UndertaleUI.HUD_FONT);
		if (!viewOnly || several) add(playTxt);
		add(backTxt);
		if (several)
		{
			for (i in 0...2)
			{
				var arrow:FlxSprite = UndertaleUI.picture(0, BAR_Y + (i == 0 ? 13 : 69), 'items/arrow', 2);
				arrow.x = Math.round(playTxt.x + slot / 2 - arrow.width / 2);
				arrow.flipY = i == 1;
				arrows.push(arrow);
				add(arrow);
			}
			lock = UndertaleUI.picture(0, BAR_Y + 31, 'items/lock', 3);
			lock.x = Math.round(playTxt.x + slot / 2 - lock.width / 2);
			lock.color = 0xFFC4C4CE;
			// un borde negro para que el candado se separe de las letras
			lockEdge = new FlxSprite(lock.x - 4, lock.y - 2).makeGraphic(Std.int(lock.width) + 8, Std.int(lock.height) + 4, FlxColor.BLACK);
			lockEdge.scrollFactor.set();
			add(lockEdge);
			add(lock);
		}
		heart = UndertaleUI.heart(2);
		heart.y = BAR_Y + 29;
		add(heart);

		// cada grupo tiene sus huecos (tres de objetos y dos de cartas) y se llena desde la derecha
		var items:Array<String> = Items.inUse();
		for (i in 0...items.length)
		{
			var icon:FlxSprite = UndertaleUI.item(902 - i * 62, BAR_Y + 22, items[items.length - 1 - i], 3);
			if (Curses.works('beggar')) icon.color = 0xFF50505C; // cosidos: en esta cancion no hacen nada
			add(icon);
			icons.push(icon);
		}
		var cards:Array<String> = Cards.equipped();
		for (i in 0...cards.length) add(UndertaleUI.card(1022 - i * 44, BAR_Y + 18, cards[cards.length - 1 - i], 1));

		add(idleTxt = UndertaleUI.text(0, BAR_Y + 3, 220, 'No effect here', 0xFFFF9C5C, CENTER, 22));
		refresh();
	}

	/** Las maldiciones de Raymond que van a esta cancion, en su fila (25/12/2026: antes, abajo, pegadas a BACK). */
	function buildCurses()
	{
		for (i => id in mine) page.add(objects.CurseEffects.icon(VALUE_X + i * 36, rowY(4) + 2, id, 2));
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// el mapa sigue vivo debajo (persistentUpdate): la pulsacion que lo abre llega aqui en el mismo fotograma
		if (opening)
		{
			opening = false;
			return;
		}
		if (chosen) return;
		#if debug
		// -enter: las pruebas sin teclas entran solas a la cancion
		testTime += elapsed;
		if (testTime > 0.7 && !viewOnly && Sys.args().contains('-enter'))
		{
			chosen = true;
			onPlay(remix);
			return;
		}
		#end

		if (controls.justPressed('ow_back')) leave();
		else if (controls.justPressed('ow_accept'))
		{
			if (onBack || viewOnly) leave();
			else if (remix && !remixOpen) FlxG.sound.play(Paths.sound('overworld/wrong'));
			else
			{
				chosen = true;
				onPlay(remix);
			}
		}
		else if (!viewOnly && (controls.justPressed('ow_left') || controls.justPressed('ow_right')))
		{
			onBack = !onBack;
			move();
		}
		else if ((controls.justPressed('ow_up') || controls.justPressed('ow_down')) && several && (!onBack || viewOnly))
		{
			var all:Array<Array<Bool>> = versions();
			var at:Int = Lambda.findIndex(all, one -> one[0] == remix && one[1] == four && one.length > 2 == danmaku);
			var next:Array<Bool> = all[FlxMath.wrap(at + (controls.justPressed('ow_down') ? 1 : -1), 0, all.length - 1)];
			remix = next[0];
			four = next[1];
			danmaku = next.length > 2;
			move();
		}
	}

	function leave()
	{
		FlxG.sound.play(Paths.sound('overworld/back'), 0.7);
		close();
	}

	function move()
	{
		FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		refresh();
	}

	function refresh()
	{
		var locked:Bool = remix && !remixOpen;
		playTxt.text = !several ? 'PLAY' : choosing && !remix && !four ? backend.GameLines.at('danmaku_choice', danmaku ? 0 : 1) : four ? backend.GameLines.at('four_keys', remix ? 1 : 0) : (remix ? (raymond ? 'RAYMOND' : soul != null ? 'SOUL' : 'REMIX') : 'NORMAL');
		playTxt.color = locked ? DIM : (onBack ? FlxColor.WHITE : UndertaleUI.YELLOW);
		backTxt.color = onBack ? UndertaleUI.YELLOW : FlxColor.WHITE;
		heart.x = onBack ? backX - 42 : 226;
		for (arrow in arrows) arrow.color = onBack && !viewOnly ? DIM : FlxColor.WHITE;
		if (lock != null) lock.visible = lockEdge.visible = locked;

		for (spr in page.members) if (spr != null) spr.destroy();
		page.clear();
		if (danmaku)
		{
			buildDanmaku();
			idleTxt.visible = false;
			buildStars();
			return;
		}
		var song:String = remix && !raymond && soul == null ? node.remix : node.song;
		buildCover(song, locked);
		buildInfo(song, locked);
		markIdle(song);
		if (remix && soul != null) buildSoul(locked);
		else if (!viewOnly && backend.RaymondFinale.cursedAt(node)) buildCursed();
		else buildStars();
	}

	/**
	 * En el castillo de Raymond (Broken Reality) con una maldicion encima (el usuario, 30/12/2026): en el sitio de las estrellas, que asi no se pueden ganar, el
	 * aviso de que se la quite, a menos que quiera ver otro final (backend/RaymondFinale.cursedAt).
	 */
	function buildCursed()
	{
		var several:Bool = mine.length > 1;
		var purple:FlxColor = 0xFFC78CFF;
		for (i => id in mine) if (i < 3) page.add(objects.CurseEffects.icon(232, 392 + i * 58, id, 3));
		page.add(UndertaleUI.text(306, 386, 760, backend.GameLines.at('cursed_castle', several ? 1 : 0, ['COUNT' => '${mine.length}']), purple, LEFT, 32, UndertaleUI.HUD_FONT));
		page.add(UndertaleUI.text(306, 430, 750, backend.GameLines.at('cursed_castle', several ? 3 : 2)));
		page.add(UndertaleUI.text(306, 526, 750, backend.GameLines.at('cursed_castle', 4), UndertaleUI.GRAY));
	}

	/** En gris, y con «No effect here» encima, lo que en `song` no hace nada: no se gasta por nada (el, 26/12/2026). */
	function markIdle(song:String)
	{
		idleTxt.visible = false;
		if (Curses.works('beggar')) return;
		var items:Array<String> = Items.inUse();
		for (i => icon in icons)
		{
			// lo que solo sirve en la segunda no se marca aunque aun no se sepa que la hay: no se gasta por nada
			var idle:Bool = Items.idle(items[items.length - 1 - i], song) && (song != node.song || node.nextSong == null || Items.idle(items[items.length - 1 - i], node.nextSong));
			icon.color = idle ? 0xFF70707C : FlxColor.WHITE;
			if (!idle) continue;
			idleTxt.visible = true;
			idleTxt.x = icon.x + icon.width / 2 - 110;
		}
	}

	function buildCover(song:String, locked:Bool)
	{
		var key:String = 'freeplay/songs/' + Paths.formatToSongPath(song);
		if (!Paths.fileExists('images/$key.png', IMAGE)) key = 'freeplay/ui/locked';
		var cover:FlxSprite = new FlxSprite(206, 46).loadGraphic(Paths.image(key));
		cover.setGraphicSize(300, 300);
		cover.updateHitbox();
		cover.antialiasing = ClientPrefs.data.antialiasing;
		cover.scrollFactor.set();
		if (locked)
		{
			var gray:shaders.ColorSwap = new shaders.ColorSwap();
			gray.saturation = -1;
			gray.brightness = -0.55;
			cover.shader = gray.shader;
		}
		page.add(cover);
	}

	/** Las maldiciones que se llevan: con alguna hay una fila mas, y las filas van algo mas juntas. */
	var mine:Array<String> = [];

	inline function rowY(row:Int):Float
		return mine.length > 0 ? 120 + row * 31 : 128 + row * ROW;

	/** Lo mismo que ensena el Freeplay de la cancion, con la EXP. */
	function buildInfo(song:String, locked:Bool)
	{
		var white:FlxColor = locked ? DIM : FlxColor.WHITE;
		var gray:FlxColor = locked ? DIM : UndertaleUI.GRAY;
		var info:Dynamic = SongRewards.songInfo(song);
		var title:String = !remix && node.name != null && node.name.length > 0 ? backend.SecondSong.nameOf(node) : SongRewards.songName(song);
		var head:FlxText = UndertaleUI.text(INFO_X, 52, 0, title.toUpperCase(), white, LEFT, 32, UndertaleUI.HUD_FONT);
		if (head.width > 520) // en un solo renglon: partido, pisaba el nombre del mod
		{
			head.size = 24;
			head.y += 5;
			if (head.width > 520) head.scale.x = 520 / head.width;
			head.origin.x = 0;
		}
		page.add(head);
		if (info != null && info.mod != null) page.add(UndertaleUI.text(INFO_X, 86, 520, Std.string(info.mod), gray));

		mine = viewOnly ? [] : Curses.mine();
		var labels:Array<String> = ['Length', 'Difficulty', 'EXP', 'Best', 'Mechanics'];
		if (mine.length > 0) labels.insert(4, 'Curses');
		for (i => label in labels) page.add(UndertaleUI.text(INFO_X, rowY(i), 184, label, i == 4 && mine.length > 0 && !locked ? 0xFFC78CFF : gray));
		buildCurses();
		inline function value(row:Int, text:String, ?color:FlxColor):FlxText
		{
			var txt:FlxText = UndertaleUI.text(VALUE_X, rowY(row), 0, text, color == null ? white : color);
			page.add(txt);
			return txt;
		}
		// un nodo con dos canciones seguidas (Fate y Gotta Go, 27/12/2026): lo que dura y lo que da, sumado. Hasta llegar a la segunda, solo la primera (backend/SecondSong)
		var both:Array<String> = song == node.song ? backend.SecondSong.songs(node) : [song];
		var secs:Int = 0;
		for (name in both) secs += SongRewards.seconds(name);
		value(0, secs > 0 ? FlxStringUtil.formatTime(secs) : '?');

		// la barra de dificultad, de un solo color: verde con 1, amarillo a la mitad y rojo con 10
		var level:Int = song == node.song ? backend.SecondSong.difficulty(node) : SongRewards.difficulty(song);
		value(1, level > 0 ? '$level/10' : '?');
		for (square in UndertaleUI.difficultyBar(INFO_X + 290, rowY(1) + 10, Math.max(0, level), locked ? DIM : null)) page.add(square);

		// ya superada: lo que dio la primera vez, tachado, y al lado lo que da ahora
		if (OverworldData.gaveXP(song))
		{
			var first:FlxText = value(2, '+' + total(both, SongRewards.firstXP), gray);
			var line:FlxSprite = new FlxSprite(first.x - 2, rowY(2) + 17).makeGraphic(Std.int(first.width) + 2, 3, gray);
			line.scrollFactor.set();
			page.add(line);
			var now:FlxText = value(2, '+' + total(both, name -> OverworldData.gaveXP(name) ? SongRewards.repeatXP(name) : SongRewards.firstXP(name)));
			now.x = first.x + first.width + 16;
		}
		else value(2, '+' + total(both, SongRewards.firstXP));

		var key:String = Highscore.formatSong(song, 0);
		var score:Int = Highscore.songScores.exists(key) ? Highscore.songScores.get(key) : 0;
		value(3, score < 1 ? 'No record yet' : both.length > 1 ? [for (name in both) if (bestAccuracy(name) > 0) CoolUtil.floorDecimal(bestAccuracy(name), 2) + '%'].join('  +  ')
			: FlxStringUtil.formatMoney(score, false) + ' (' + CoolUtil.floorDecimal(bestAccuracy(song), 2) + '%)');
		var mechanics:Array<String> = [];
		for (name in both)
		{
			var own:Dynamic = SongRewards.songInfo(name);
			var list:Array<String> = own != null && own.mechanics != null ? own.mechanics : [];
			for (text in list) if (!mechanics.contains(text)) mechanics.push(text);
		}
		if (node.mechanics != null) for (text in node.mechanics) if (!mechanics.contains(text)) mechanics.push(text);
		if (four) mechanics = [for (text in mechanics) if (!isExtraKey(text)) text];
		mechanics = [for (text in mechanics) backend.InputFormatter.withDodge(text)];
		if (soul != null && remix) mechanics.push('Black arrows: ' + backend.BlackNotes.count(song));
		var list:FlxText = value(labels.length - 1, mechanics.length > 0 ? mechanics.join('\n') : 'None');
		if (mechanics.length > 2)
		{
			// una por renglon; con tres, la letra encoge lo justo para ocupar lo que dos
			list.text = mechanics[0];
			var room:Float = list.height * 2 - 2;
			list.text = mechanics.join('\n');
			while (list.height > room && list.size > 12) list.size -= 1;
			list.y += 1;
		}
	}

	/** Las mecanicas que en 4 teclas no estan: las 6 teclas y las notas de la tecla del medio. */
	static function isExtraKey(text:String):Bool
		return text.startsWith('6 keys') || text == 'Middle notes';

	static function total(songs:Array<String>, amount:String->Int):Int
	{
		var sum:Int = 0;
		for (song in songs) sum += amount(song);
		return sum;
	}

	function bestAccuracy(song:String):Float
	{
		var key:String = Highscore.formatSong(song, 0);
		return Highscore.songRating.exists(key) ? Highscore.songRating.get(key) * 100 : 0;
	}

	/** SOUL: con quien se habla y lo que pide. Ni estrellas ni premio. */
	function buildSoul(locked:Bool)
	{
		var color:FlxColor = backend.Souls.color(soul.soul);
		var name:String = soul.soul.charAt(0).toUpperCase() + soul.soul.substr(1);
		var heard:Bool = backend.Souls.heard(soul.soul);
		var icon:FlxSprite = backend.Souls.heart(color, 3);
		icon.setPosition(226, 402);
		if (locked) icon.alpha = 0.45;
		page.add(icon);
		page.add(UndertaleUI.text(296, 398, 760, backend.GameLines.at('soul_menu', 0, ['SOUL' => name]), locked ? DIM : FlxColor.WHITE));
		page.add(UndertaleUI.text(296, 446, 760, backend.GameLines.at('soul_menu', 1, ['LIMIT' => '${backend.BlackNotes.LIMIT}']), locked ? DIM : FlxColor.WHITE));
		var low:String = backend.GameLines.at('soul_menu', locked ? 2 : heard ? 3 : 4);
		page.add(UndertaleUI.text(296, 506, 760, low, locked ? 0xFFC78CFF : UndertaleUI.GRAY));
	}

	/** Las misiones, con su estrella de vineta, y lo que dan todas. Con una sola y sin premio, en el centro. */
	function buildStars()
	{
		var stars:Array<OverworldMission> = OverworldData.stars(node);
		var path:Bool = OverworldData.hasSecret(OverworldData.loadCached(world), node);
		var key:String = node.keyItem != null && Items.keyInfo(node.keyItem) != null ? node.keyItem : null;
		var item:String = key != null ? key : (node.item != null && Items.info(node.item) != null ? node.item : null);
		var paper:Bool = item == null && node.note != null && node.note.length > 0; // una nota con un codigo
		var prize:Bool = path || item != null || paper;

		if (stars.length < 1 && !prize)
		{
			page.add(UndertaleUI.text(0, 455, 1280, 'No stars on this level', UndertaleUI.GRAY, CENTER));
			return;
		}
		if (stars.length == 1 && !prize)
		{
			var done:Bool = OverworldData.hasStar(world, node, stars[0]);
			var txt:FlxText = UndertaleUI.text(0, 455, 0, backend.SecondSong.missionText(node, stars[0]), done ? FlxColor.WHITE : WAITING);
			txt.x = Math.round(640 - (50 + txt.width) / 2) + 50;
			page.add(UndertaleUI.star(txt.x - 50, 454, done ? 'menu_full' : 'menu_empty', 3));
			page.add(txt);
			return;
		}

		// el cuadro mide 206 por dentro: con cinco (Silly Billy), mas juntas
		var step:Float = stars.length < 3 ? 66 : (stars.length < 4 ? 60 : (stars.length < 5 ? 46 : 38));
		var y:Float = stars.length < 3 ? 412 : (stars.length < 4 ? 386 : (stars.length < 5 ? 380 : 376));
		if (stars.length == 1) y = 454;
		for (star in stars)
		{
			var done:Bool = OverworldData.hasStar(world, node, star);
			page.add(UndertaleUI.star(230, y, done ? 'menu_full' : 'menu_empty', 3));
			var txt:FlxText = UndertaleUI.text(280, y + 1, 0, backend.SecondSong.missionText(node, star), done ? FlxColor.WHITE : WAITING);
			while (txt.width > (prize ? 520 : 780) && txt.size > 16) txt.size -= 1; // en un renglon: partida, la ultima se salia del cuadro
			txt.y += Math.round((32 - txt.size) / 2);
			page.add(txt);
			var extra:String = done ? '' : note(star);
			if (extra.length > 0) page.add(UndertaleUI.text(280, y + 32, 520, extra, UndertaleUI.GRAY, LEFT, 16));
			y += step;
		}
		if (!prize) return;

		var line:FlxSprite = new FlxSprite(806, 374).makeGraphic(4, 194, 0xFF464650);
		line.scrollFactor.set();
		page.add(line);
		if (path && (item != null || paper))
		{
			buildBothPrizes(item == null ? 'A strange\nnote' : twoLines(key != null ? Items.keyInfo(key).name : Items.info(item).name), item);
			return;
		}
		var all:Bool = OverworldData.allStars(world, node);
		if (paper) all = OverworldData.isCompleted(world, node.id); // la nota de un alma sale al superar la cancion
		page.add(UndertaleUI.text(812, 384, 260, paper ? 'BEAT IT' : 'ALL STARS', all ? UndertaleUI.YELLOW : UndertaleUI.GRAY, CENTER, 24, UndertaleUI.HUD_FONT));
		var icon:FlxSprite = path ? UndertaleUI.picture(0, 418, 'items/secret_path', 4) : UndertaleUI.item(0, 420, paper ? 'note' : item, 4);
		icon.x = Math.round(942 - icon.width / 2);
		page.add(icon);
		var text:String = path ? 'Opens a\nsecret path' : paper ? 'A strange\nnote'
			: twoLines(key != null ? Items.keyInfo(key).name : Items.info(item).name);
		if (key == null && OverworldData.waitingItem(world, node) != null) text = 'Make room\nfor it!';
		// dos renglones, mas juntos que los de un FlxText
		for (i => part in text.split('\n')) page.add(UndertaleUI.text(812, 496 + i * 28, 260, part, FlxColor.WHITE, CENTER));
	}

	/**
	 * Un nivel que da algo y ademas abre un camino (Crucify, Scarlet, The Uprising): las dos cosas, una encima de la otra (el usuario, 27/12/2026: solo se
	 * veia el camino). La nota de un alma (`item` null) sale al superarlo; lo demas, con todas las estrellas.
	 */
	function buildBothPrizes(name:String, item:String)
	{
		var all:Bool = OverworldData.allStars(world, node);
		function head(y:Float, label:String, done:Bool)
			page.add(UndertaleUI.text(812, y, 260, label, done ? UndertaleUI.YELLOW : UndertaleUI.GRAY, CENTER, 24, UndertaleUI.HUD_FONT));
		function row(y:Float, icon:FlxSprite, content:String)
		{
			icon.setPosition(Math.round(858 - icon.width / 2), Math.round(y + 27 - icon.height / 2));
			page.add(icon);
			var parts:Array<String> = content.split('\n');
			for (i => part in parts) page.add(UndertaleUI.text(898, y + (parts.length < 2 ? 14 : 2) + i * 25, 176, part, FlxColor.WHITE, LEFT, 24));
		}

		if (item != null && node.keyItem != item && OverworldData.waitingItem(world, node) != null) name = 'Make room\nfor it!';
		head(382, item == null ? 'BEAT IT' : 'ALL STARS', item == null ? OverworldData.isCompleted(world, node.id) : all);
		row(item == null ? 408 : 422, UndertaleUI.item(0, 0, item == null ? 'note' : item, 3), name);
		if (item == null) head(478, 'ALL STARS', all);
		row(item == null ? 504 : 496, UndertaleUI.picture(0, 0, 'items/secret_path', 3), 'Opens a\nsecret path');
	}

	/** Un nombre en dos renglones, lo mas igualados que se pueda (Return by / Death Syringe). */
	static function twoLines(name:String):String
	{
		var words:Array<String> = name.split(' ');
		var best:String = name;
		var width:Int = name.length;
		for (i in 1...words.length)
		{
			var top:String = words.slice(0, i).join(' ');
			var low:String = words.slice(i).join(' ');
			var wide:Int = Std.int(Math.max(top.length, low.length));
			if (wide >= width) continue;
			width = wide;
			best = top + '\n' + low;
		}
		return best;
	}

	public static function describe(star:OverworldMission):String
	{
		if (star.text != null && star.text.length > 0) return star.text;
		return switch (star.type)
		{
			case 'normal': 'Beat the song normally';
			case 'remix': 'Beat the remix';
			case 'accuracy': 'Finish with more than ${star.value}% accuracy';
			case 'misses': star.value <= 1 ? "Don't miss a single note" : 'Finish with fewer than ${Std.int(star.value)} misses';
			case 'key': 'Find the secret key';
			// 'dodge' solo lo usa Let There Be Light (RayAttacks): sus ataques son rayos (21/12/2026)
			case 'dodge': OverworldData.dodgeLimit(star) > 0 ? 'Take ${OverworldData.dodgeLimit(star)} lightning hits or less' : 'Dodge every lightning bolt';
			// las de la tecla del medio se llaman «middle notes» en todas las canciones, sean palmas, puerros o anillos (30/12/2026, el)
			case 'space': OverworldData.dodgeLimit(star) > 0 ? 'Miss ${OverworldData.dodgeLimit(star)} middle ${OverworldData.dodgeLimit(star) == 1 ? 'note' : 'notes'} or fewer' : "Don't miss a single middle note";
			case 'fc': 'Get a full combo';
			case 'hearts': star.value <= 0.5 ? 'Win with only half a heart left' : 'Win with ${trimNumber(star.value)} hearts or less';
			case 'sloppy': 'Bads, Shits and misses: ${Std.int(star.value)} or less in total';
			case 'nogear': 'Win without items or cards';
			case 'health': 'Finish with more than ${trimNumber(star.value)}% health';
			case 'nohit': "Don't miss a note or get hit by the soul's attacks";
			case 'danmaku': 'Beat the danmaku';
			case 'raymond': 'Survive Raymond';
			case 'platform': 'Beat the platform level';
			case 'combo': 'Reach a ${Std.int(star.value)} combo';
			case 'bad': star.value < 1 ? "Don't hit a single bad note" : 'Hit ${Std.int(star.value)} bad notes or fewer';
			case 'steady': 'Never drop below ${trimNumber(star.value)}% health';
			case 'gauge': 'Never let the gauge go over ${trimNumber(star.value)}%';
			case 'own': 'Finish with ${trimNumber(star.value)} or more';
			case 'secret': 'Find the secret of the song';
			case 'with': backend.Cards.info(star.key) != null ? 'Win with the ${star.key.charAt(0).toUpperCase()}${star.key.substr(1)} Card on'
				: 'Win with the ${Items.info(star.key) != null ? Items.info(star.key).name : '???'} in use';
			case 'holds': star.value < 1 ? "Don't let go of any long note early" : 'Let go of ${Std.int(star.value)} long notes or fewer';
			case 'ghost': star.value < 1 ? 'Press nothing but notes' : 'Press nothing but notes: ${Std.int(star.value)} empty presses or fewer';
			case 'revive': 'Win after a 1-Up saves you';
			default: '???';
		}
	}

	/** 0.5 -> "0.5", 2.0 -> "2". */
	static function trimNumber(value:Float):String
		return value == Math.floor(value) ? Std.string(Std.int(value)) : Std.string(value);

	/** El renglon pequeno de una estrella que falta: lo que se lleva hecho o lo que hace falta antes. */
	function note(star:OverworldMission):String
	{
		if (star.type == 'remix' && remix && !remixOpen) return 'Beat the song normally first';
		if (star.type == 'accuracy' && bestAccuracy(node.song) > 0) return 'Your best: ${CoolUtil.floorDecimal(bestAccuracy(node.song), 2)}%';
		if (star.type == 'space' && four) return backend.GameLines.at('four_keys', 2);
		if (star.type == 'steady' && Curses.works('injured')) return "Curse of the Injured: the slash leaves you at 5%";
		// su rival baja la vida al 20 % aunque no se falle ni una (25/12/2026)
		if (star.type == 'steady' && node.song == 'gospel') return 'Needs the Blue Card or the Rosary';
		if (star.type == 'misses' && node.nextSong == null && Highscore.getMisses(node.song) > -1) return 'Your best: ${Highscore.getMisses(node.song)} misses';
		return '';
	}
}
