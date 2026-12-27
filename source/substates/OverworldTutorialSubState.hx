package substates;

import backend.Cards;
import backend.InputFormatter;
import backend.Items;
import backend.OverworldData;
import objects.UndertaleUI;

/**
 * Los avisos del mapa, con el cuadro de bienvenida del mapa de Mario's Madness (WarpState: introBox y su tecla ENTER). Sale
 * cada uno una vez (se apunta en la partida) encima del mapa, que sigue moviendose. Desde el 20/12/2026 son cuatro, y los ya
 * vistos se vuelven a leer en el inventario (HELP):
 *  1. THE MAP: la primera vez que se entra al mapa (14/12/2026). Bienvenida, teclas, el mapa, explorar e inventario.
 *  2. SONGS AND STARS: al volver al mapa con la primera estrella (lo normal: tras Lo-Fight). Menu previo, estrellas, star power.
 *  3. CARDS AND BLOCKS: con la primera carta (tras el primer interruptor).
 *  4. ITEMS: con el primer objeto.
 * Y desde el 25/12/2026, seis mas de una hoja (los de antes, mas cortos): 5 CASTLES, al pararse en el primer castillo con danmaku; 6 CURSES, con la primera
 * maldicion; 7 SHOPS, tras entrar en la segunda tienda; 8 KEY ITEMS, con el primero; 9 LEVEL LIST, al llegar al segundo mundo; 10 REMIXES, al abrirse uno;
 * 11 WORLD MAP, la visita siguiente a la de LEVEL LIST (cuatro hojas: el usuario lo quiso bien explicado).
 * El de CURSES explica la ofrenda entera (el usuario, 26/12/2026). El resto dan pistas, no soluciones: ni quien quita una maldicion, ni los duelos, ni donde se escriben los codigos.
 * Una partida de antes ve los que le falten la primera vez que se cumple lo suyo (`due`).
 */
class OverworldTutorialSubState extends MusicBeatSubstate
{
	static inline final SCALE:Int = 3;
	static inline final MARGIN:Float = 30; // del borde del cuadro al texto
	static final TITLE_COLOR:FlxColor = 0xFFF8D870;

	/** Los nombres de todos, como salen en HELP. */
	public static final NAMES:Array<String> = ['The Map', 'Songs and Stars', 'Cards and Blocks', 'Items', 'Castles', 'Curses', 'Shops', 'Key Items', 'Level List', 'Remixes', 'World Map'];
	/** El de los castillos no espera a volver al mapa: sale al pararse en uno. */
	public static inline final CASTLES:Int = 5;
	/** Lo que dice HELP de cada uno. */
	public static final ABOUT:Array<String> = [
		'The controls and the roads\nof the map.',
		'The song menu, missions, stars\nand star power.',
		'What the switches give you\nand how blocks work.',
		'How to use the things\nyou carry.',
		'What waits inside before\nthe song.',
		'Something follows you around.\nAn offering can make it go.',
		'Every owner has their\nown taste.',
		'The things you can\'t use.',
		'Everything you have left\nbehind.',
		'The other version of\na song.',
		'Every place you know and\nhow to get there.'
	];
	/** Las hojas de cada uno (1 a 11) y su titulo (blanco y amarillo). */
	static final SETS:Array<Array<String>> = [
		[],
		['welcome', 'controls', 'map', 'explore'],
		['before', 'stars', 'power'],
		['cards', 'blocks'],
		['items'],
		['castles'],
		['curses'],
		['shops'],
		['keys'],
		['levels'],
		['remixes'],
		['atlas', 'atlas-keys', 'atlas-route', 'atlas-marks']
	];
	static final TITLES:Map<String, Array<String>> = [
		'welcome' => ['WELCOME TO THE', 'OVERWORLD'],
		'controls' => ['', 'CONTROLS'],
		'map' => ['', 'THE MAP'],
		'explore' => ['EXPLORE AND', 'INVENTORY'],
		'before' => ['BEFORE A', 'SONG'],
		'stars' => ['', 'STARS'],
		'power' => ['STAR', 'POWER'],
		'cards' => ['', 'CARDS'],
		'blocks' => ['', 'BLOCKS'],
		'items' => ['', 'ITEMS'],
		'castles' => ['', 'CASTLES'],
		'curses' => ['', 'CURSES'],
		'shops' => ['', 'SHOPS'],
		'keys' => ['KEY', 'ITEMS'],
		'levels' => ['LEVEL', 'LIST'],
		'remixes' => ['', 'REMIXES'],
		'atlas' => ['WORLD', 'MAP'],
		'atlas-keys' => ['MAP', 'CONTROLS'],
		'atlas-route' => ['FIND THE', 'WAY'],
		'atlas-marks' => ['MAP', 'MARKS']
	];

	var box:FlxSprite;
	var key:FlxSprite;
	var pageItems:Array<FlxSprite> = [];
	var page:Int = -1;
	var canPress:Bool = false;
	var homeY:Float;
	var set:Int;
	var pages:Array<String>;

	/** `set`: cual de todos (1 a 11). */
	public function new(camera:FlxCamera, set:Int = 1)
	{
		super();
		cameras = [camera];
		this.set = Std.int(FlxMath.bound(set, 1, SETS.length - 1));
		pages = SETS[this.set];
	}

	// ------------------------------------------------------------------ cuales se han visto
	public static function seen(set:Int):Bool
	{
		if (set == 1) return FlxG.save.data.overworldTutorial == true;
		var list:Dynamic = FlxG.save.data.overworldTutorials;
		return list != null && Std.isOfType(list, Array) && (list : Array<Int>).contains(set);
	}

	static function markSeen(set:Int)
	{
		if (Main.isTestRun() && !backend.BetaTester.on) return; // las pruebas no tocan la partida
		if (set == 1) FlxG.save.data.overworldTutorial = true;
		else
		{
			var list:Dynamic = FlxG.save.data.overworldTutorials;
			var seenList:Array<Int> = list != null && Std.isOfType(list, Array) ? (list : Array<Int>) : [];
			if (!seenList.contains(set)) seenList.push(set);
			if (set == 6) FlxG.save.data.offeringTold = true;
			FlxG.save.data.overworldTutorials = seenList;
		}
		FlxG.save.flush();
	}

	/** El que toca ensenar ahora en el mapa (0: ninguno). Uno cada vez, en orden. */
	public static function due():Int
	{
		if (!seen(1)) return 1;
		if (!seen(2) && OverworldData.starPower() - OverworldData.starShards() > 0) return 2;
		if (!seen(3) && Cards.owned().length > 0) return 3;
		if (!seen(4) && Items.bag().length > 0) return 4;
		// tambien a quien ya lo vio antes de que hubiera ofrendas (26/12/2026)
		if ((!seen(6) || FlxG.save.data.offeringTold != true) && backend.Curses.mine().length > 0) return 6;
		if (!seen(7) && backend.Shops.met() > 1) return 7;
		if (!seen(8) && Items.keys().length > 0) return 8;
		if (!seen(9) && Lambda.count(OverworldData.listWorlds(), world -> !world.startsWith('zz_') && OverworldData.isWorldVisited(world)) > 2) return 9;
		if (!seen(10) && OverworldData.remixOpen()) return 10;
		if (!seen(11) && seen(9)) return 11;
		return 0;
	}

	override function create()
	{
		super.create();

		box = pixelSprite(0, 0).loadGraphic(Paths.image('overworld/tutorial/box'));
		fit(box);
		box.screenCenter();
		box.y = homeY = Std.int(box.y);
		add(box);

		key = pixelSprite(box.x + box.width - 98, box.y + box.height - 108);
		key.frames = Paths.getSparrowAtlas('overworld/tutorial/enter');
		key.animation.addByPrefix('appear', 'enter appear', 12, false);
		key.animation.addByPrefix('press', 'enter press', 12, false);
		fit(key);
		key.visible = false;

		// como en el mod: sale de la nada con un rebote y, un momento despues, la tecla
		box.scale.set(0.001, 0.001);
		new FlxTimer().start(0.4, function(_) FlxG.sound.play(Paths.sound('cards/message')));
		FlxTween.tween(box.scale, {x: SCALE, y: SCALE}, 0.5, {ease: FlxEase.backOut, startDelay: 0.4, onComplete: function(_) showPage(0)});

		#if debug
		// -tutorial <hoja>: para capturar una hoja sin pulsar nada (de los de -tutorial-set <1 a 11>)
		var at:Int = Sys.args().indexOf('-tutorial');
		if (at > -1 && at + 1 < Sys.args().length && Std.parseInt(Sys.args()[at + 1]) != null)
			new FlxTimer().start(1.2, function(_) showPage(Std.int(Math.min(Std.parseInt(Sys.args()[at + 1]), pages.length - 1))));
		#end
	}

	function pixelSprite(x:Float, y:Float):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		spr.antialiasing = false;
		spr.scrollFactor.set();
		return spr;
	}

	function fit(spr:FlxSprite)
	{
		spr.scale.set(SCALE, SCALE);
		spr.updateHitbox();
	}

	// ------------------------------------------------------------------ hojas
	function showPage(index:Int)
	{
		page = index;
		for (item in pageItems)
		{
			remove(item, true);
			item.destroy();
		}
		pageItems = [];

		var name:String = pages[index];
		addTitle(TITLES.get(name)[0], TITLES.get(name)[1]);
		switch (name)
		{
			case 'welcome':
				var picture:FlxSprite = pixelSprite(box.x + 9 * SCALE, homeY + 30 * SCALE).loadGraphic(Paths.image('overworld/tutorial/meadow'));
				fit(picture);
				addItem(picture);
				addText(0, 350, 'A brand new world!\nEvery road ahead is closed.\nBeat a song and the next\none opens. Good luck!');

			case 'controls':
				var rows:Array<Array<String>> = [
					['Walk', [for (action in ['ow_up', 'ow_left', 'ow_down', 'ow_right']) keyName(action)].join(' ')],
					['Enter a level', keyName('ow_accept')],
					['Go to the menu', keyName('ow_back')],
					['Explore the map', keyName('ow_explore')],
					['Open the inventory', keyName('ow_inventory')],
					['See the level list', keyName('ow_levels')],
					['See the world map', keyName('ow_map')]
				];
				for (i => row in rows)
				{
					addText(0, 104 + i * 47, row[0]);
					addText(0, 102 + i * 47, row[1], 'mario2.ttf', TITLE_COLOR, RIGHT);
				}
				addText(0, 440, 'Read these pages again in\nyour inventory under HELP.');

			case 'map':
				var rows:Array<Array<String>> = [
					['overworld/level_dot', 'yellow', 'Yellow levels have\none exit.'],
					['overworld/level_dot', 'red', 'Red levels have two.\nSome hide a secret road!'],
					['overworld/nodes/smw_switch', 'yellow', 'Jump your way to the big\nswitches. Each gives a card.'],
					['overworld/nodes/smw_castle', 'plain', 'A castle waits at the\nend of every world.']
				];
				for (i => row in rows)
				{
					var icon:FlxSprite = states.OverworldState.buildSprite(row[0], row[1], 8);
					icon.antialiasing = false;
					icon.scrollFactor.set();
					fit(icon);
					icon.setPosition(Math.round(box.x + 62 - icon.width / 2), Math.round(homeY + 136 + i * 104 - icon.height / 2));
					addItem(icon);
					addText(84, 106 + i * 104, row[2]);
				}

			case 'explore':
				addKeyLine(106, keyName('ow_explore'), 'to look around');
				addText(0, 133, 'the map.');
				addKeyLine(212, keyName('ow_inventory'), 'to open');
				addText(0, 239, 'your inventory.');
				addText(0, 332, 'Songs give you EXP.\nSomeone will want it...');

			// los tres de 20/12/2026 (maqueta 04-tutoriales)
			case 'before':
				addText(0, 106, 'Press ${keyName('ow_accept')} on a level to\nsee how long and how hard\nit is.');
				addText(0, 254, 'Read its MECHANICS! Many\nsongs have tricks.', 'smwWORLDS.ttf', TITLE_COLOR);

			case 'stars':
				addRows([
					[UndertaleUI.star(0, 0, 'map_full', 4), 'Beating a song gives\nyou a star.'],
					[UndertaleUI.star(0, 0, 'menu_empty', 4), 'The rest are missions.'],
					[UndertaleUI.picture(0, 0, 'items/secret_path', 3), 'Get them all for a\nsecret road or an item.']
				], 120);

			case 'power':
				var white:FlxSprite = UndertaleUI.star(0, 0, 'map_empty', 4);
				white.setColorTransform(0, 0, 0, 1, 255, 255, 255, 0); // blanca, con su forma
				// quien ya conoce a Raymond ve, sin decirlo del todo, que el star power sirve contra ella (el usuario, 24/12/2026)
				var known:Bool = backend.Raymond.phase == backend.Raymond.DONE;
				var small:FlxSprite = new FlxSprite(); // su sprite de SMW, mirando de frente (el usuario, 26/12/2026)
				small.frames = Paths.getSparrowAtlas('platform/raymond');
				small.animation.addByPrefix('front', 'front', 1);
				small.animation.play('front');
				small.updateHitbox();
				small.antialiasing = false;
				addRows([
					[UndertaleUI.star(0, 0, 'map_full', 4), 'Every star is\nSTAR POWER.'],
					[states.OverworldState.buildSprite('overworld/gaster_door', 'idle', 0, false), 'Some roads and some\ngoods need it.'],
					known ? [small, 'She says it’s just a\nnumber. So why does she\nkeep counting yours?'] : [white, 'See it in your\ninventory.']
				], 124, [4, 3, known ? 3 : 4]);

			case 'cards':
				addRows([
					[UndertaleUI.card(0, 0, 'yellow', 2), 'Big switches give you\ncards. Buy the CARD SLOT\nin a shop to use one.'],
					[UndertaleUI.card(0, 0, 'red', 2), 'A card cancels one\nmechanic...'],
					[UndertaleUI.card(0, 0, 'brown', 2), '...but it has a price!']
				], 130);

			case 'blocks':
				addRows([
					[block('yellow_left'), 'Switches also fill the\nblocks of their color.'],
					[block('purple_down'), 'Hit one in a song for\na short help.'],
					[block('empty_green_up'), 'Dotted ones need\ntheir switch.'],
					[block('black_right'), 'Missing one is never\na miss.']
				], 110);

			case 'items':
				addRows([
					[UndertaleUI.item(0, 0, Items.ONE_UP, 4), 'USE items before a\nsong. Up to three\nat once.'],
					[UndertaleUI.item(0, 0, Items.GREEN_TEA, 4), 'They work until\nyou win.'],
					[states.OverworldState.buildSprite('overworld/gaster_door', 'idle', 0, false), 'You can carry eight.\nShops buy and sell them.']
				], 124, [4, 4, 3]);

			// los seis del 25/12/2026
			case 'castles':
				addRows([
					[states.OverworldState.buildSprite('overworld/nodes/smw_castle', 'plain', 8), 'Someone guards every\ncastle. Get past her\nbefore the song.'],
					[UndertaleUI.star(0, 0, 'map_full', 4), 'Beating her is the first\nstar. It counts as\nSTAR POWER...'],
					[UndertaleUI.picture(0, 0, 'items/secret_path', 3), '...but only the song\nopens the road.']
				], 130, [3, 0, 0]);

			case 'curses':
				addRows([
					[objects.CurseEffects.icon(0, 0, backend.Curses.mine().length > 0 ? backend.Curses.mine()[0] : 'blind', 2), 'Something followed you\nout. It will bother you\nin every song.'],
					[UndertaleUI.item(0, 0, Items.GREEN_TEA, 4), 'OFFER it an item in your\ninventory and it goes.\n${backend.Curses.OFFER_FAIL} in 100 offerings fail.' /* esta letra no tiene % */],
					[states.OverworldState.buildSprite('overworld/gaster_door', 'idle', 0, false), 'Or find someone who\nknows a prayer.']
				], 124, [0, 4, 3]);

			case 'shops':
				addRows([
					[states.OverworldState.buildSprite('overworld/gaster_door', 'idle', 0, false), 'Every owner has a\ntaste. And a price.'],
					[UndertaleUI.item(0, 0, Items.GREEN_TEA, 4), 'What one pays little\nfor another may love.'],
					[UndertaleUI.item(0, 0, Items.ONE_UP, 4), 'Talk to them. They\nhear things.']
				], 124, [3, 4, 4]);

			case 'keys':
				addRows([
					[UndertaleUI.picture(0, 0, 'items/key', 3), 'Key items don’t fill\nyour bag and can’t\nbe sold.'],
					[UndertaleUI.item(0, 0, Items.NOTE_OF_CODE, 3), 'Read them in your\ninventory.'],
					[UndertaleUI.picture(0, 0, 'items/lock', 3), 'Some words want to\nbe typed.']
				], 124);

			case 'levels':
				addKeyLine(106, keyName('ow_levels'), 'to see');
				addText(0, 133, 'the level list.');
				addRows([
					[UndertaleUI.star(0, 0, 'map_empty', 4), 'It shows the stars you\nare missing...'],
					[UndertaleUI.picture(0, 0, 'items/secret_path', 3), '...in every world you\nhave been to.']
				], 110, null, 108);

			case 'remixes':
				addRows([
					[states.OverworldState.buildSprite('overworld/level_dot', 'yellow', 8), 'This song has a remix!\nIt waits inside the\nsame level.'],
					[UndertaleUI.star(0, 0, 'map_full', 4), 'It gives you a star\nof its own.']
				], 130, [3, 0]);

			case 'atlas':
				addKeyLine(106, keyName('ow_map'), 'to see');
				addText(0, 133, 'every place you know.');
				addRows([
					[new FlxSprite().loadGraphic(objects.map.MapFog.cloud()), 'Clouds hide the land\nyou have not walked.'],
					[dashes(0xFF9CC8FF), 'Dotted lines join the\ndoors between worlds.']
				], 110, [2, 0], 108);

			// explicado entero (el usuario, 25/12/2026): todas sus teclas, la ruta y lo que es cada marca
			case 'atlas-keys':
				var rows:Array<Array<String>> = [
					['Pick a world', [for (action in ['ow_up', 'ow_left', 'ow_down', 'ow_right']) keyName(action)].join(' ')],
					['Go inside it', keyName('ow_accept')],
					['Back to all worlds', keyName('ow_back')],
					['See its stars', keyName('ow_levels')],
					['Leave a flag', keyName('ow_explore')],
					['Close the map', keyName('ow_map')]
				];
				for (i => row in rows)
				{
					addText(0, 110 + i * 50, row[0]);
					addText(0, 108 + i * 50, row[1], 'mario2.ttf', TITLE_COLOR, RIGHT);
				}
				addText(0, 425, 'Inside a world you move\nfrom level to level.');

			case 'atlas-route':
				addText(0, 104, 'Pick a level inside a');
				addKeyLine(131, keyName('ow_accept'), 'there.', 'world and press');
				addRows([
					[dashes(0xFFFFD83C), 'Yellow is the way you\ncan already walk.'],
					[dashes(0xFFFF5048), 'Red is still closed. The\nside tells you which\nsongs open it.']
				], 116, null, 96);
				addText(0, 425, 'Press it again to hide\nthe way.');

			case 'atlas-marks':
				var marks:Array<Array<Dynamic>> = [
					['castle', 0xFFC4C6D6, 'A castle'],
					['shop', 0xFFFF9CC8, 'A shop'],
					['lock', 0xFFC8C8D2, 'A closed road'],
					['star', 0xFFFFD83C, 'It needs every star'],
					['pin', 0xFF8CE05A, 'A rumor from a shop.\nTalk to the owners!'],
					['flag', 0xFFFF5A3C, 'Your flag. You have one.\nPut it where you like.']
				];
				var y:Float = 128;
				for (i => row in marks)
				{
					var icon:FlxSprite = mark(row[0], row[1]);
					var two:Bool = i > 3;
					icon.setPosition(Math.round(box.x + 62 - icon.width / 2), Math.round(homeY + y + (two ? 6 : 0) - icon.height / 2));
					addItem(icon);
					addText(84, y - (two ? 24 : 14), row[2]);
					y += i < 3 ? 56 : i == 3 ? 74 : 86;
				}
		}

		canPress = false;
		remove(key, true);
		add(key); // siempre encima de lo de la hoja
		new FlxTimer().start(index == 0 ? 1 : 0.5, function(_)
		{
			FlxG.sound.play(Paths.sound('cards/key_show'));
			key.animation.play('appear', true);
			key.visible = true;
			canPress = true;
		});
	}

	/** Filas de dibujo y texto: el dibujo centrado a la izquierda y el texto a su lado. `scales`: para los que no vienen ya ampliados. */
	function addRows(rows:Array<Array<Dynamic>>, step:Float, ?scales:Array<Int>, top:Float = 0)
	{
		for (i => row in rows)
		{
			var icon:FlxSprite = row[0];
			if (scales != null && scales[i] > 0 && icon.scale.x == 1)
			{
				icon.antialiasing = false;
				icon.scrollFactor.set();
				icon.scale.set(scales[i], scales[i]);
				icon.updateHitbox();
			}
			icon.setPosition(Math.round(box.x + 62 - icon.width / 2), Math.round(homeY + top + 136 + i * step - icon.height / 2));
			addItem(icon);
			addText(84, top + 106 + i * step, row[1]);
		}
	}

	/** Un trozo de linea a trazos del mapa. */
	function dashes(color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = pixelSprite(0, 0).makeGraphic(60, 15, FlxColor.TRANSPARENT, true);
		for (i in 0...3)
		{
			spr.pixels.fillRect(new openfl.geom.Rectangle(i * 21, 0, 18, 15), FlxColor.BLACK);
			spr.pixels.fillRect(new openfl.geom.Rectangle(i * 21 + 3, 3, 12, 9), color);
		}
		return spr;
	}

	/** Una marca del mapa, como sale en el. */
	function mark(name:String, color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = pixelSprite(0, 0).makeGraphic(44, 48, FlxColor.TRANSPARENT, true);
		objects.map.MapMarks.put(spr.pixels, name, color, 4, 22, 24);
		return spr;
	}

	/** Una flecha de bloque, la pixel (images/cards/block_arrows_pixel): <color>_<dirección>, o empty_<color>_<dirección> (la de trazos). */
	function block(name:String):FlxSprite
	{
		var spr:FlxSprite = pixelSprite(0, 0);
		spr.frames = Paths.getSparrowAtlas('cards/block_arrows_pixel');
		spr.animation.addByPrefix('idle', name + '0', 1, false);
		spr.animation.play('idle');
		spr.scale.set(4, 4);
		spr.updateHitbox();
		return spr;
	}

	inline function keyName(action:String):String
		return InputFormatter.actionName(action).toUpperCase();

	/** El titulo, con la segunda parte en amarillo, como el "OVERWORLD" del mod. */
	function addTitle(white:String, yellow:String)
	{
		var x:Float = 0;
		if (white.length > 0) x = addText(0, 38, white, 'mario2.ttf').textField.textWidth + 24;
		addText(x, 38, yellow, 'mario2.ttf', TITLE_COLOR);
	}

	/** "Press X ...", con la tecla en amarillo. */
	function addKeyLine(y:Float, name:String, text:String, start:String = 'Press')
	{
		var x:Float = addText(0, y, start).textField.textWidth + 20;
		x += addText(x, y - 2, name, 'mario2.ttf', TITLE_COLOR).textField.textWidth + 20;
		addText(x, y, text);
	}

	/** Un texto con contorno negro a (x, y) de la esquina del cuadro. La letra del mod (smwWORLDS) no tiene coma, dos puntos ni apostrofo recto (si el ’). */
	function addText(x:Float, y:Float, text:String, font:String = 'smwWORLDS.ttf', color:FlxColor = FlxColor.WHITE, align:flixel.text.FlxText.FlxTextAlign = LEFT):FlxText
	{
		var txt:FlxText = new FlxText(box.x + MARGIN + x, homeY + y, box.width - MARGIN * 2 - x, text, 24);
		txt.setFormat(Paths.font(font), 24, color, align, OUTLINE, FlxColor.BLACK);
		txt.borderSize = SCALE;
		txt.antialiasing = false;
		txt.scrollFactor.set();
		addItem(txt);
		return txt;
	}

	function addItem(item:FlxSprite)
	{
		pageItems.push(item);
		add(item);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// ENTER vale siempre: es la tecla que se ve
		if (!canPress || !(controls.justPressed('ow_accept') || FlxG.keys.justPressed.ENTER)) return;

		canPress = false;
		key.animation.play('press', true);
		FlxG.sound.play(Paths.sound('cards/key_press'));
		new FlxTimer().start(0.4, function(_)
		{
			key.visible = false;
			if (page + 1 < pages.length) showPage(page + 1);
			else leave();
		});
	}

	/** El cuadro se cae por abajo y se empieza a jugar. */
	function leave()
	{
		markSeen(set);
		for (item in pageItems) FlxTween.tween(item, {y: item.y + FlxG.height}, 0.8, {ease: FlxEase.backIn});
		FlxTween.tween(box, {y: box.y + FlxG.height}, 0.8, {ease: FlxEase.backIn, onComplete: function(_) close()});
	}
}
