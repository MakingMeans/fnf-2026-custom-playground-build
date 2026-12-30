package substates;

import backend.Cards;
import backend.Highscore;
import backend.Items;
import backend.MapRoute;
import backend.OverworldData;
import backend.WeekData;
import objects.HealthIcon;
import objects.UndertaleUI;

/**
 * La lista de niveles del mundo (20/12/2026, peticion del usuario): como la "Course List" de Super Mario 3D World, con el
 * estilo de Undertale del inventario. Se abre en el mapa con 'ow_levels' (L por defecto, en Controles) y se maneja con las
 * teclas del mapa: arriba y abajo, los niveles; izquierda y derecha, los otros mundos ya visitados.
 *
 * Cada fila es un nodo con estrellas (los niveles con cancion y los interruptores, cuya estrella es pulsarlo): el icono de la
 * barra de vida del rival (el que usaba el Freeplay antes de las portadas; las del pack Vocaloid, el de Miku de Miku Funkin'
 * Project), el nombre, sus estrellas, el record, la precision y los menos fallos, y el premio de tenerlas todas, con su color
 * si ya se tiene y oscuro si no. Lo que aun no se ha abierto sale como ? ? ?. Abajo, las misiones de la fila elegida.
 * Con `onPick` (el P-Balloon, 20/12/2026) sirve para elegir un nivel abierto: aceptar lo elige y volver lo cierra sin elegir.
 * Sin `onPick`, aceptar sobre un nivel lo abre en el menu previo, solo para mirarlo (21/12/2026), y los interruptores van al final.
 * En W0 (la Warp Zone) la lista son sus tuberias abiertas, solo de consulta, cada una con su color.
 * Ver docs/specs/level-list.md.
 */
class LevelListSubState extends MusicBeatSubstate
{
	static inline final ROWS:Int = 12;
	static inline final ROW_H:Float = 35;
	static inline final LIST_Y:Float = 178;
	static inline final COL_NAME:Float = 140;
	static inline final COL_STARS:Float = 560;
	static inline final COL_BEST:Float = 700;
	static inline final COL_ACC:Float = 868;
	static inline final COL_MISS:Float = 1012;
	static inline final COL_REWARD:Float = 1150;
	/** La letra pequena (25/12/2026: a 16 costaba leerla en su portatil). */
	static inline final SMALL:Int = 24;
	static final LOCKED:FlxColor = 0xFF5A5A64;
	static final NONE:FlxColor = 0xFF6E6E78;
	/** Un premio que aun no se tiene: oscurecido. */
	static final DARK:FlxColor = 0xFF4A4A4A;
	/** Sin icono propio (o con uno vacio, o el de Finn en negro, que en la lista no se ve): el BF de Mario's Madness, perdiendo (el usuario, 29/12/2026). */
	static inline final LOSING_ICON:String = 'bf-mm';
	static final UNSEEN:Array<String> = ['face', 'bikini-nothing', 'pibby-finn-black'];
	/** Miku y Teto en la lista, con los iconos de «Happy Ending» (mod vocaloid-cover; el usuario, 27/12/2026). El de Miku es tambien el de las canciones de Vocaloid sin rival propio. */
	static inline final MIKU_ICON:String = 'ong-miku';
	static inline final TETO_ICON:String = 'ong-teto';

	/** cancion -> icono de la barra de vida, de las semanas (WeekData), como el Freeplay de antes. */
	static var songIcons:Map<String, String> = null;
	/** El ultimo mundo y fila: se vuelve a ellos al abrirla otra vez. */
	static var lastWorld:String = null;
	static var lastRow:Int = 0;

	var world:String;
	var file:OverworldFile;
	var worlds:Array<String>;
	var nodes:Array<OverworldNodeFile> = [];
	var cur:Int = 0;
	var top:Int = 0;
	var opening:Bool = true;
	var page:FlxTypedGroup<FlxSprite>;
	/** P-Balloon: a quien se le dice el nivel elegido (mundo y nodo); null = la lista de siempre. */
	var onPick:(String, OverworldNodeFile) -> Void;

	public function new(camera:FlxCamera, world:String, ?onPick:(String, OverworldNodeFile) -> Void)
	{
		super();
		cameras = [camera];
		this.world = world;
		this.onPick = onPick;
	}

	override function create()
	{
		super.create();

		var dim:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		dim.alpha = 0.75;
		dim.scrollFactor.set();
		add(dim);
		add(UndertaleUI.box(40, 20, 1200, 100));
		add(UndertaleUI.box(40, 134, 1200, 474));
		add(UndertaleUI.box(40, 620, 1200, 84));
		// con el P-Balloon, en la cabecera de la lista, a la izquierda de STARS
		if (onPick != null) add(UndertaleUI.text(100, 150, 440, 'PICK A LEVEL TO FLY TO', UndertaleUI.YELLOW, LEFT, SMALL));

		page = new FlxTypedGroup<FlxSprite>();
		add(page);

		worlds = [for (name in OverworldData.listWorlds()) if (name == world || (order(name) < 1000 && OverworldData.isWorldVisited(name))) name];
		worlds.sort((a, b) -> order(a) - order(b));
		if (lastWorld == world) cur = lastRow;
		load(world);
	}

	/** El orden de los mundos: W0, W1... W14, los X, Lost World y Star Road; lo que no es un mundo del juego (pruebas), fuera. */
	static function order(name:String):Int
	{
		if (name == 'worldl') return 200;
		if (name == 'worlds') return 201;
		if (!name.startsWith('world')) return 1000;
		var rest:String = name.substr(5);
		if (rest.endsWith('x'))
		{
			var n:Null<Int> = Std.parseInt(rest.substr(0, rest.length - 1));
			return n == null ? 1000 : 100 + n;
		}
		var n:Null<Int> = Std.parseInt(rest);
		return n == null ? 1000 : n;
	}

	/** "WORLD 1" y "W1" (Lost World: "LOST WORLD" y "LW"; Star Road, igual). */
	static function label(name:String, short:Bool):String
	{
		if (name == 'worldl') return short ? 'LW' : 'LOST WORLD';
		if (name == 'worlds') return short ? 'SR' : 'STAR ROAD';
		var n:String = name.startsWith('world') ? name.substr(5).toUpperCase() : name.toUpperCase();
		return short ? 'W' + n : 'WORLD ' + n;
	}

	function load(name:String)
	{
		world = name;
		file = OverworldData.loadCached(name);
		nodes = [];
		if (file != null && name == OverworldData.HUB_WORLD && onPick == null)
			nodes = [for (node in file.nodes) if (isPipe(node) && isOpen(node)) node]; // W0: una fila por tuberia abierta
		else if (file != null)
		{
			// los interruptores, siempre al final de la lista (21/12/2026)
			nodes = [for (node in file.nodes) if (OverworldData.stars(node).length > 0 && OverworldData.switchCard(node) == null) node];
			if (nodes.length < 1) nodes = [for (node in file.nodes) if (node.type == 'level') node]; // el Star Road, mientras sus niveles no tengan misiones
			for (node in file.nodes) if (OverworldData.stars(node).length > 0 && OverworldData.switchCard(node) != null) nodes.push(node);
		}
		cur = Std.int(FlxMath.bound(cur, 0, Math.max(0, nodes.length - 1)));
		top = Std.int(FlxMath.bound(cur - ROWS + 1, 0, Math.max(0, nodes.length - ROWS)));
		redraw();
	}

	// ------------------------------------------------------------------ dibujo
	function put(spr:FlxSprite):FlxSprite
	{
		spr.scrollFactor.set();
		page.add(spr);
		return spr;
	}

	inline function text(x:Float, y:Float, width:Float, content:String, color:FlxColor, size:Int = 32, align:flixel.text.FlxText.FlxTextAlign = LEFT,
			font:String = UndertaleUI.FONT):FlxText
		return cast put(UndertaleUI.text(x, y, width, content, color, align, size, font));

	function redraw()
	{
		for (spr in page.members) if (spr != null) spr.destroy();
		page.clear();
		if (file == null) return;

		// cabecera: el mundo, sus estrellas y el star power de toda la partida; a los lados, los mundos de al lado
		var at:Int = worlds.indexOf(world);
		if (at > 0) text(56, 46, 200, '< ' + label(worlds[at - 1], true), UndertaleUI.GRAY, 32, LEFT, UndertaleUI.HUD_FONT);
		if (at > -1 && at < worlds.length - 1) text(1024, 46, 200, label(worlds[at + 1], true) + ' >', UndertaleUI.GRAY, 32, RIGHT, UndertaleUI.HUD_FONT);
		var hub:Bool = world == OverworldData.HUB_WORLD && onPick == null;
		text(340, 30, 600, label(world, false), UndertaleUI.YELLOW, 32, CENTER, UndertaleUI.HUD_FONT);
		// el nombre guardado lleva el prefijo del mundo ("W3 Iron Blue") y ya esta en "WORLD 3": sin el prefijo repetido (21/12/2026)
		var shown:String = file.displayName != null ? ~/^W(\d+X?|L|S)\s+/.replace(file.displayName, '').toUpperCase() : '';
		if (shown == label(world, false)) shown = '';
		text(340, 68, 600, shown, FlxColor.WHITE, 24, CENTER, UndertaleUI.HUD_FONT);
		var count:Array<Int> = OverworldData.worldStars(world, file);
		if (!hub) // la Warp Zone no tiene estrellas propias
		{
			put(UndertaleUI.star(220, 40, 'map_full', 3));
			text(260, 38, 160, '${count[0]}/${count[1]}', FlxColor.WHITE);
		}
		text(220, 78, 240, 'STAR POWER ${OverworldData.starPower()}', UndertaleUI.GRAY, SMALL);
		if (hub)
		{
			var open:Int = nodes.length;
			var all:Int = [for (node in file.nodes) if (isPipe(node)) node].length;
			text(800, 40, 230, 'WARPS $open/$all', FlxColor.WHITE, SMALL, RIGHT);
		}
		else
		{
			var cleared:Array<Int> = OverworldData.levelCount(world, file);
			var secrets:Array<Int> = OverworldData.secretCount(world, file);
			if (cleared[1] > 0) text(800, 40, 230, 'CLEARED ${cleared[0]}/${cleared[1]}', FlxColor.WHITE, SMALL, RIGHT);
			if (secrets[1] > 0) text(800, 70, 230, 'SECRETS ${secrets[0]}/${secrets[1]}', FlxColor.WHITE, SMALL, RIGHT);
		}

		var heads:Array<{name:String, x:Float}> = hub ? [{name: 'WARP', x: COL_NAME}, {name: 'STARS', x: COL_STARS}, {name: 'CLEARED', x: COL_BEST},
			{name: 'SECRETS', x: COL_ACC}] : [{name: 'STARS', x: COL_STARS}, {name: 'BEST', x: COL_BEST}, {name: 'ACCURACY', x: COL_ACC},
			{name: 'MISSES', x: COL_MISS}, {name: 'REWARD', x: COL_REWARD - 10}];
		for (head in heads) text(head.x, 146, 200, head.name, UndertaleUI.GRAY, SMALL);
		// la dificultad media de sus canciones, en el hueco de la izquierda (28/12/2026, el usuario); con el P-Balloon ahi va PICK A LEVEL
		var level:Float = hub || onPick != null ? 0 : OverworldData.worldDifficulty(file);
		if (level > 0)
		{
			text(86, 146, 200, 'DIFFICULTY', UndertaleUI.GRAY, SMALL);
			text(232, 146, 60, oneDecimal(level), FlxColor.WHITE, SMALL);
			for (square in UndertaleUI.difficultyBar(304, 153, level, null, 18, 13, 16)) put(square);
		}

		for (i in 0...Std.int(Math.min(ROWS, nodes.length - top)))
			if (hub) pipeRow(nodes[top + i], LIST_Y + i * ROW_H, top + i == cur);
			else row(nodes[top + i], LIST_Y + i * ROW_H, top + i == cur);
		if (top > 0) text(1196, 146, 30, '^', UndertaleUI.GRAY, SMALL);
		if (top + ROWS < nodes.length) text(1196, 582, 30, 'v', UndertaleUI.GRAY, SMALL);

		if (hub) text(70, 640, 900, nodes.length > 0 ? 'Only the warps you have opened are listed.' : 'No warp is open yet.', NONE, SMALL);
		else details(nodes[cur]);
	}

	/** 7 -> "7.0", 3.24 -> "3.2". */
	public static function oneDecimal(value:Float):String
	{
		var tenths:Int = Math.round(value * 10);
		return '${Std.int(tenths / 10)}.${tenths % 10}';
	}

	/** Una tuberia de la Warp Zone que lleva a otro mundo. */
	static inline function isPipe(node:OverworldNodeFile):Bool
		return node.type == 'warp' && node.world != null && node.world.length > 0;

	/** El color de la tuberia de cada mundo (21/12/2026, decidido por mi): el de su tema, con las cinco que hay dibujadas. */
	static final PIPE_COLORS:Map<String, String> = [
		'world1' => 'smw_pipe', 'world2' => 'smw_pipe_gold', 'world3' => 'smw_pipe_ice', 'world4' => 'smw_pipe_dark', 'world5' => 'smw_pipe_purple',
		'world6' => 'smw_pipe', 'world7' => 'smw_pipe_dark', 'world8' => 'smw_pipe_gold', 'world9' => 'smw_pipe_ice', 'world10' => 'smw_pipe_dark',
		'world11' => 'smw_pipe_ice', 'world12' => 'smw_pipe_purple', 'world13' => 'smw_pipe_gold', 'world14' => 'smw_pipe_purple'
	];

	/** W0: el icono de la tuberia, el mundo al que lleva, sus estrellas, lo superado y las salidas secretas. Solo consulta. */
	function pipeRow(node:OverworldNodeFile, y:Float, selected:Bool)
	{
		if (selected) put(UndertaleUI.heart(1)).setPosition(58, y + 9);
		var image:String = PIPE_COLORS.exists(node.world) ? PIPE_COLORS.get(node.world) : 'smw_pipe';
		var icon:FlxSprite = UndertaleUI.picture(0, 0, 'overworld/nodes/$image', 1.5); // todas a la misma escala (23/12/2026)
		icon.setPosition(Math.round(104 - icon.width / 2), Math.round(y + 17 - icon.height / 2));
		put(icon);

		var target:OverworldFile = OverworldData.loadCached(node.world);
		var title:String = target != null && target.displayName != null ? target.displayName : node.name;
		// "W1 Meadow of Harmony" -> "World 1  Meadow of Harmony"
		title = ~/^W(\d+X?|L)\s+/.replace(title, "World $1  ");
		text(COL_NAME, y, 600, title, selected ? UndertaleUI.YELLOW : FlxColor.WHITE); // los nombres largos no se parten
		if (target == null) return;
		var stars:Array<Int> = OverworldData.worldStars(node.world, target);
		var cleared:Array<Int> = OverworldData.levelCount(node.world, target);
		var secrets:Array<Int> = OverworldData.secretCount(node.world, target);
		put(UndertaleUI.star(COL_STARS, y + 5, 'menu_full', 2));
		text(COL_STARS + 34, y, 110, '${stars[0]}/${stars[1]}', FlxColor.WHITE);
		text(COL_BEST, y, 150, cleared[1] > 0 ? '${cleared[0]}/${cleared[1]}' : '---', cleared[1] > 0 ? FlxColor.WHITE : NONE);
		text(COL_ACC, y, 150, secrets[1] > 0 ? '${secrets[0]}/${secrets[1]}' : '---', secrets[1] > 0 ? FlxColor.WHITE : NONE);
	}

	function row(node:OverworldNodeFile, y:Float, selected:Bool)
	{
		if (selected) put(UndertaleUI.heart(1)).setPosition(58, y + 9);
		if (!isOpen(node))
		{
			text(COL_NAME, y, 400, '? ? ?', LOCKED);
			return;
		}

		var card:String = OverworldData.switchCard(node);
		var icon:FlxSprite;
		if (card != null)
		{
			icon = states.OverworldState.buildSprite(node.image, node.anim, 0, false);
			icon.scale.set(2, 2);
			icon.updateHitbox();
		}
		else
		{
			var health:HealthIcon = new HealthIcon(iconFor(node.song));
			health.autoAdjustOffset = false;
			if (health.getCharacter() == LOSING_ICON) health.animation.curAnim.curFrame = 1;
			health.scale.set(0.27, 0.27);
			health.updateHitbox();
			icon = health;
		}
		icon.setPosition(Math.round(104 - icon.width / 2), Math.round(y + 17 - icon.height / 2));
		put(icon);

		var name:String = MapRoute.nameOf(node);
		if (onPick != null && isHere(node)) name += ' (HERE)'; // P-Balloon: alli ya esta BF
		var written:FlxText = text(COL_NAME, y, 410, name, selected ? UndertaleUI.YELLOW : FlxColor.WHITE);
		if (written.textField.numLines > 1) // un nombre que no cabe se partia y pisaba la fila de abajo: con la letra pequena
		{
			written.size = SMALL;
			written.y += 4;
		}

		var x:Float = COL_STARS;
		var stars:Array<OverworldMission> = OverworldData.stars(node);
		var step:Float = stars.length > 4 ? 26 : 34; // con cinco (Silly Billy), mas juntas: la ultima pisaba BEST
		for (star in stars)
		{
			put(UndertaleUI.star(x, y + 5, OverworldData.hasStar(world, node, star) ? 'menu_full' : 'menu_empty', 2));
			x += step;
		}

		if (card != null)
		{
			var pressed:Bool = OverworldData.isCompleted(world, node.id);
			text(COL_BEST, y, 300, pressed ? 'PRESSED' : '---', pressed ? FlxColor.WHITE : NONE);
		}
		else
		{
			var best:Array<String> = record(node.song);
			var played:Bool = best != null;
			text(COL_BEST, y, 168, played ? best[0] : '---', played ? FlxColor.WHITE : NONE);
			text(COL_ACC, y, 144, played ? best[1] : '---', played ? FlxColor.WHITE : NONE);
			text(COL_MISS, y, 128, played ? best[2] : '---', played ? FlxColor.WHITE : NONE);
		}

		var prizes = rewards(node);
		for (i => prize in prizes)
		{
			var middle:Float = COL_REWARD + 18 + (i - (prizes.length - 1) / 2) * 42;
			prize.icon.setPosition(Math.round(middle - prize.icon.width / 2), Math.round(y + 17 - prize.icon.height / 2));
			if (!prize.taken) prize.icon.color = DARK;
			put(prize.icon);
		}
	}

	/** P-Balloon: BF ya esta en ese nodo. */
	function isHere(node:OverworldNodeFile):Bool
		return world == states.OverworldState.curWorld && node.id == states.OverworldState.curNodeId;

	/** Hasta donde se puede llegar andando: los nodos que el JSON trae abiertos lo estan desde que se pisa su mundo, aunque no haya camino. */
	var route:backend.MapRoute = new backend.MapRoute(states.OverworldState.curWorld, states.OverworldState.curNodeId);

	/** Si la fila se ensena: superado, o abierto y con camino hasta alli. */
	function isOpen(node:OverworldNodeFile):Bool
		return OverworldData.isCompleted(world, node.id) || (OverworldData.isUnlocked(world, file, node) && route.reached(world, node));

	/** [record, precision, fallos] de una cancion, o null si no se ha acabado nunca. */
	static function record(song:String):Array<String>
	{
		var key:String = Highscore.formatSong(song, 0);
		var score:Int = Highscore.songScores.exists(key) ? Highscore.songScores.get(key) : 0;
		if (score <= 0) return null;
		var rating:Float = Highscore.songRating.exists(key) ? Highscore.songRating.get(key) * 100 : 0;
		var misses:Int = Highscore.getMisses(song);
		return [flixel.util.FlxStringUtil.formatMoney(score, false), '${CoolUtil.floorDecimal(rating, 2)}%', misses > -1 ? '$misses' : '-'];
	}

	/** Lo que da un nivel, con su dibujo: la carta, el objeto, el key item o la nota, y ademas el camino secreto si lo abre (las dos cosas, 27/12/2026). */
	function rewards(node:OverworldNodeFile):Array<{icon:FlxSprite, taken:Bool}>
	{
		var card:String = OverworldData.switchCard(node);
		if (card != null) return [{icon: UndertaleUI.card(0, 0, card, 0.7), taken: Cards.has(card)}];
		var list:Array<{icon:FlxSprite, taken:Bool}> = [];
		if (hasKeyItem(node)) list.push({icon: UndertaleUI.item(0, 0, node.keyItem, 2), taken: Items.hasKey(node.keyItem)});
		else if (node.item != null && Items.info(node.item) != null) list.push({icon: UndertaleUI.item(0, 0, node.item, 2), taken: Items.nodeGave(world, node.id)});
		else if (node.note != null && node.note.length > 0) list.push({icon: UndertaleUI.item(0, 0, 'note', 2), taken: states.CodesState.notes().contains(node.note)});
		if (OverworldData.hasSecret(file, node)) // el dibujo del menu previo
			list.push({icon: UndertaleUI.picture(0, 0, 'items/secret_path', 2), taken: OverworldData.isSecretCompleted(world, node.id)});
		return list;
	}

	static inline function hasKeyItem(node:OverworldNodeFile):Bool
		return node.keyItem != null && Items.keyInfo(node.keyItem) != null;

	/** Abajo: las estrellas de la fila elegida, lo que da tenerlas todas y, si tiene remix, su record. */
	function details(node:OverworldNodeFile)
	{
		if (node == null) return;
		if (!isOpen(node))
		{
			text(70, 636, 900, 'Not open yet.', NONE, SMALL);
			return;
		}

		var card:String = OverworldData.switchCard(node);
		var x:Float = 70;
		var icons:Array<FlxSprite> = [];
		var lines:Array<FlxText> = [];
		var room:Float = 1140; // lo que queda para los huecos entre estrella y estrella
		for (star in OverworldData.stars(node))
		{
			var has:Bool = OverworldData.hasStar(world, node, star);
			icons.push(put(UndertaleUI.star(x, 640, has ? 'menu_full' : 'menu_empty', 2)));
			lines.push(text(x + 30, 636, 900, card != null ? 'Press the switch' : backend.SecondSong.missionText(node, star), has ? FlxColor.WHITE : 0xFFCDCDD6, SMALL));
		}
		// a 24 si caben todas en el renglon; si no, a 16
		function taken():Float
		{
			var sum:Float = 0;
			for (line in lines) sum += 30 + line.textField.textWidth;
			return sum;
		}
		if (taken() + 16 * (lines.length - 1) > room)
			for (line in lines)
			{
				line.size = 16;
				line.y = 640;
			}
		room -= taken();
		var gap:Float = lines.length > 1 ? Math.max(8, Math.min(34, room / (lines.length - 1))) : 0;
		for (i => line in lines)
		{
			icons[i].x = x;
			line.x = x + 30;
			x += 30 + line.textField.textWidth + gap;
		}

		var prize:String = null;
		if (card != null) prize = 'Gives the ${Cards.info(card).name} and 1 star power';
		else
		{
			var all:Array<String> = [];
			if (hasKeyItem(node)) all.push(Items.keyInfo(node.keyItem).name);
			else if (node.item != null && Items.info(node.item) != null) all.push(Items.info(node.item).name);
			if (OverworldData.hasSecret(file, node)) all.push('a secret path');
			var parts:Array<String> = [];
			if (node.note != null && node.note.length > 0) parts.push('Beat it: a note with a code'); // sale al superarlo, no con las estrellas
			if (all.length > 0) parts.push((node.missions != null && node.missions.length > 0 ? 'All stars: ' : 'Secret exit: ') + all.join(' and '));
			if (parts.length > 0) prize = parts.join('   ');
		}
		if (prize != null) text(70, 666, 700, prize, UndertaleUI.GRAY, SMALL);

		if (card == null && node.remix != null && node.remix.length > 0)
		{
			var best:Array<String> = record(node.remix);
			var remixName:String = remixTitle(node.remix);
			var line:FlxText = text(500, 666, 540, 'Remix: $remixName' + (best != null ? '   BEST ${best[0]}   ${best[1]}' : ''), FlxColor.WHITE, SMALL, RIGHT);
			if (line.textField.numLines > 1)
			{
				line.size = 16;
				line.y = 670;
			}
		}
	}

	static function remixTitle(song:String):String
	{
		var words:Array<String> = song.split('-');
		return [for (word in words) word.length > 0 ? word.charAt(0).toUpperCase() + word.substr(1) : word].join(' ');
	}

	// ------------------------------------------------------------------ iconos
	/** El icono de la barra de vida de una cancion, de su semana; con el generico del pack Vocaloid, el de Miku, y sin ninguno, el de BF perdiendo. Las que canta Teto traen el suyo en fp_vocaloid.json. */
	static function iconFor(song:String):String
	{
		if (songIcons == null)
		{
			songIcons = new Map<String, String>();
			WeekData.reloadWeekFiles(false);
			for (name in WeekData.weeksList)
			{
				var week:WeekData = WeekData.weeksLoaded.get(name);
				if (week == null || week.songs == null) continue;
				for (entry in week.songs)
				{
					var id:String = Paths.formatToSongPath(entry[0]);
					if (!songIcons.exists(id)) songIcons.set(id, entry[1]);
				}
			}
		}
		var icon:String = songIcons.get(Paths.formatToSongPath(song));
		if (icon == 'vocaloid' || icon == 'pf-miku') return MIKU_ICON;
		if (icon == null || UNSEEN.contains(icon) || !iconExists(icon)) return LOSING_ICON;
		if (icon == 'akage-teto') return TETO_ICON;
		return icon;
	}

	static function iconExists(name:String):Bool
		return Paths.fileExists('images/icons/$name.png', IMAGE) || Paths.fileExists('images/icons/icon-$name.png', IMAGE);

	// ------------------------------------------------------------------ ver un nivel
	function view(node:OverworldNodeFile)
	{
		FlxG.sound.play(Paths.sound('cards/move'), 0.7);
		lastWorld = world;
		lastRow = cur;
		var pre:PreSongSubState = new PreSongSubState(cameras[0], world, node, null, true);
		persistentDraw = false; // el menu previo trae su propio fondo: la lista no se ve detras
		pre.closeCallback = function() persistentDraw = true;
		openSubState(pre);
	}

	// ------------------------------------------------------------------ teclas
	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// el mapa sigue vivo debajo: la pulsacion que la abre llegaria tambien aqui y la cerraria
		if (opening)
		{
			opening = false;
			return;
		}

		if (onPick != null && controls.justPressed('ow_accept'))
		{
			// P-Balloon: solo a un nodo abierto (donde BF puede estar) que no sea en el que ya esta
			var node:OverworldNodeFile = nodes[cur];
			if (node == null || !OverworldData.isUnlocked(world, file, node) || !isOpen(node) || isHere(node))
			{
				FlxG.sound.play(Paths.sound('overworld/wrong'));
				return;
			}
			FlxG.sound.play(Paths.sound('cards/equip'));
			lastWorld = world;
			lastRow = cur;
			close();
			onPick(world, node);
			return;
		}
		if (onPick == null && controls.justPressed('ow_accept'))
		{
			// ENTER sobre un nivel abierto: el menu previo, solo para mirarlo. Interruptores, tuberias y cerrados no se miran.
			var node:OverworldNodeFile = nodes[cur];
			if (node == null || (world != OverworldData.HUB_WORLD && !isOpen(node))) FlxG.sound.play(Paths.sound('overworld/wrong'));
			else if (world != OverworldData.HUB_WORLD && OverworldData.switchCard(node) == null) view(node);
			return;
		}
		if (controls.justPressed('ow_back') || controls.justPressed('ow_levels'))
		{
			FlxG.sound.play(Paths.sound('overworld/back'));
			lastWorld = world;
			lastRow = cur;
			close();
			return;
		}

		var vertical:Int = (controls.justPressed('ow_down') ? 1 : 0) - (controls.justPressed('ow_up') ? 1 : 0);
		var sideways:Int = (controls.justPressed('ow_right') ? 1 : 0) - (controls.justPressed('ow_left') ? 1 : 0);
		if (vertical != 0 && nodes.length > 1)
		{
			cur = (cur + vertical + nodes.length) % nodes.length;
			if (cur < top) top = cur;
			if (cur >= top + ROWS) top = cur - ROWS + 1;
			FlxG.sound.play(Paths.sound('cards/move'), 0.7);
			redraw();
		}
		else if (sideways != 0)
		{
			var at:Int = worlds.indexOf(world) + sideways;
			if (at < 0 || at >= worlds.length)
			{
				FlxG.sound.play(Paths.sound('overworld/wrong'));
				return;
			}
			FlxG.sound.play(Paths.sound('cards/move'), 0.7);
			cur = 0;
			load(worlds[at]);
		}
	}
}
