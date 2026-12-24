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
 * Una partida de antes ve los que le falten la primera vez que se cumple lo suyo (`due`).
 */
class OverworldTutorialSubState extends MusicBeatSubstate
{
	static inline final SCALE:Int = 3;
	static inline final MARGIN:Float = 30; // del borde del cuadro al texto
	static final TITLE_COLOR:FlxColor = 0xFFF8D870;

	/** Los nombres de los cuatro, como salen en HELP. */
	public static final NAMES:Array<String> = ['The Map', 'Songs and Stars', 'Cards and Blocks', 'Items'];
	/** Lo que dice HELP de cada uno. */
	public static final ABOUT:Array<String> = [
		'The controls and the roads\nof the map.',
		'The song menu, missions, stars\nand star power.',
		'What the switches give you\nand how blocks work.',
		'How to use the things\nyou carry.'
	];
	/** Las hojas de cada uno (1 a 4) y su titulo (blanco y amarillo). */
	static final SETS:Array<Array<String>> = [
		[],
		['welcome', 'controls', 'map', 'explore'],
		['before', 'stars', 'power'],
		['cards', 'blocks'],
		['items']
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
		'items' => ['', 'ITEMS']
	];

	var box:FlxSprite;
	var key:FlxSprite;
	var pageItems:Array<FlxSprite> = [];
	var page:Int = -1;
	var canPress:Bool = false;
	var homeY:Float;
	var set:Int;
	var pages:Array<String>;

	/** `set`: cual de los cuatro (1 a 4). */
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
		if (Main.isTestRun()) return; // las pruebas no tocan la partida
		if (set == 1) FlxG.save.data.overworldTutorial = true;
		else
		{
			var list:Dynamic = FlxG.save.data.overworldTutorials;
			var seenList:Array<Int> = list != null && Std.isOfType(list, Array) ? (list : Array<Int>) : [];
			if (!seenList.contains(set)) seenList.push(set);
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
		// -tutorial <hoja>: para capturar una hoja sin pulsar nada (de los de -tutorial-set <1 a 4>)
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
				addText(0, 350, 'It seems like you’ve wandered\ninto a brand new world!\nEvery road ahead is closed.\nBeat the songs waiting on the\nmap and they will open.\nGood luck!');

			case 'controls':
				var rows:Array<Array<String>> = [
					['Walk', [for (action in ['ow_up', 'ow_left', 'ow_down', 'ow_right']) keyName(action)].join(' ')],
					['Enter a level', keyName('ow_accept')],
					['Go to the menu', keyName('ow_back')],
					['Explore the map', keyName('ow_explore')],
					['Open the inventory', keyName('ow_inventory')],
					['See the level list', keyName('ow_levels')]
				];
				for (i => row in rows)
				{
					addText(0, 104 + i * 54, row[0]);
					addText(0, 102 + i * 54, row[1], 'mario2.ttf', TITLE_COLOR, RIGHT);
				}
				addText(0, 440, 'Read these pages again in your\ninventory under HELP.');

			case 'map':
				var rows:Array<Array<String>> = [
					['overworld/level_dot', 'yellow', 'Yellow levels have one exit.\nBeat them to go on.'],
					['overworld/level_dot', 'red', 'Red levels have two exits.\nOne opens a secret road!'],
					['overworld/nodes/smw_switch', 'yellow', 'Press the big switches!\nEach one gives you a card.'],
					['overworld/nodes/smw_castle', 'plain', 'A castle waits at the end\nof every world.']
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
				addText(0, 133, 'the map without moving.');
				addKeyLine(202, keyName('ow_inventory'), 'to open your');
				addText(0, 229, 'inventory and equip a card.\nIts power works in every song\nyou play from here. You can’t\nchange it during a song!');
				addText(0, 394, 'Songs also give you EXP.\nThe first time is the best one.\nSomeone out there would love\nto trade with you...');

			// los tres de 20/12/2026 (maqueta 04-tutoriales)
			case 'before':
				addText(0, 106, 'Step on a level and press ${keyName('ow_accept')}.\nA menu tells you how long and\nhow hard the song is and how\nmuch EXP it gives.');
				addText(0, 280, 'Read its MECHANICS before you\nplay! Many songs have tricks\nof their own.', 'smwWORLDS.ttf', TITLE_COLOR);

			case 'stars':
				addRows([
					[UndertaleUI.star(0, 0, 'map_full', 4), 'Every level has stars.\nBeating its song gives one.'],
					[UndertaleUI.star(0, 0, 'menu_empty', 4), 'The rest are missions.\nBeat the remix or miss\nless...'],
					[UndertaleUI.picture(0, 0, 'items/secret_path', 3), 'Get them all and the level\ngives you a secret road\nor an item.']
				], 120);

			case 'power':
				var white:FlxSprite = UndertaleUI.star(0, 0, 'map_empty', 4);
				white.setColorTransform(0, 0, 0, 1, 255, 255, 255, 0); // blanca, con su forma
				// quien ya conoce a Raymond ve, sin decirlo del todo, que el star power sirve contra ella (el usuario, 24/12/2026)
				var known:Bool = backend.Raymond.phase == backend.Raymond.DONE;
				var small:FlxSprite = new FlxSprite().loadGraphic(Paths.image('raymond/girls'), true, 48, 48);
				small.antialiasing = false;
				addRows([
					[UndertaleUI.star(0, 0, 'map_full', 4), known ? 'Every star adds to your\nSTAR POWER. See it in\nyour inventory.' : 'Every star you get adds\nto your STAR POWER.'],
					[states.OverworldState.buildSprite('overworld/gaster_door', 'idle', 0, false), 'Some roads and some of\nGaster’s goods stay\nclosed until you have\nenough.'],
					known ? [small, 'She says it’s just a\nnumber. So why does she\nkeep counting yours?'] : [white, 'See it in your inventory\nand in the level list.']
				], 124, [4, 3, known ? 1 : 4]);

			case 'cards':
				addRows([
					[UndertaleUI.card(0, 0, 'yellow', 2), 'Each switch gives you a\ncard. Equip it in your\ninventory.'],
					[UndertaleUI.card(0, 0, 'red', 2), 'A card cancels one kind\nof mechanic for a whole\nsong...'],
					[UndertaleUI.card(0, 0, 'brown', 2), '...but every card has a\nprice! Read it before\nyou equip it.']
				], 130);

			case 'blocks':
				addRows([
					[block('yellow_left'), 'A switch also fills its\nblocks. In some songs\nthey fall with the notes.'],
					[block('purple_down'), 'Hit one for a short help\nagainst the song’s\nmechanic.'],
					[block('empty_green_up'), 'Dotted ones belong to a\nswitch you haven’t\npressed yet.'],
					[block('black_right'), 'Letting a block go by\nis never a miss.']
				], 110);

			case 'items':
				addRows([
					[UndertaleUI.item(0, 0, Items.ONE_UP, 4), 'You got an item! Open\nyour inventory and USE\nit before a song.'],
					[UndertaleUI.item(0, 0, Items.GREEN_TEA, 4), 'Up to three can be in\nuse. They work until\nyou win.'],
					[states.OverworldState.buildSprite('overworld/gaster_door', 'idle', 0, false), 'Gaster buys and sells\nitems too.']
				], 124, [4, 4, 3]);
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
	function addRows(rows:Array<Array<Dynamic>>, step:Float, ?scales:Array<Int>)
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
			icon.setPosition(Math.round(box.x + 62 - icon.width / 2), Math.round(homeY + 136 + i * step - icon.height / 2));
			addItem(icon);
			addText(84, 106 + i * step, row[1]);
		}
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
	function addKeyLine(y:Float, name:String, text:String)
	{
		var x:Float = addText(0, y, 'Press').textField.textWidth + 20;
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
