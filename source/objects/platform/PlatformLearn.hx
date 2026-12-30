package objects.platform;

import backend.platform.PlatformLevels;
import backend.platform.PlatformWorld;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxRect;
import objects.KeyCap;
import objects.UndertaleUI;
import states.PlatformState;

/** Una pieza que se ve: cual (lo que pide su cuadro), donde (en pixeles del mundo), su dibujo y, si es una pieza del nivel, su numero. */
typedef PlatformSeen =
{
	var kind:String;
	var x:Float;
	var y:Float;
	var art:Array<FlxSprite>;
	var index:Int;
}

/**
 * La primera vez que sale cada mecanica, un cuadro que la explica (el, 28/12/2026, maqueta 6B): su nombre, su dibujo, una frase y las teclas. Se decide por la pieza que
 * hay cerca, sin escribir nada en los niveles (asi vale tambien en los suyos). Sale al acercarse, se va al usarla bien (no solo al pasar al lado) y, si BF cae tres veces
 * en ella, vuelve. Va abajo, o arriba si ahi taparia a BF o lo que viene. Los textos, en data/game_lines.json (piece_*): se cambian en dialogos.bat.
 */
@:access(states.PlatformState)
class PlatformLearn extends FlxSpriteGroup
{
	static final KEYS:Map<String, Array<String>> = [
		'walljump' => ['pf_jump'], 'plank' => ['pf_down', 'pf_jump'], 'spring' => ['pf_jump'], 'wallspring' => ['pf_run'], 'crystal' => ['pf_jump'],
		'bubble' => ['pf_left', 'pf_up', 'pf_down', 'pf_right'], 'feather' => ['pf_left', 'pf_up', 'pf_down', 'pf_right'], 'zip' => ['pf_jump'], 'mover' => ['pf_up', 'pf_down'],
		'cloud' => ['pf_jump'], 'puff' => ['pf_jump'], 'beat' => ['pf_jump'], 'wind' => ['pf_down']
	];
	/** Las que se aprenden pisandolas y saliendo vivo. */
	static final STOOD:Array<String> = ['zip', 'mover', 'cloud', 'puff', 'crumble', 'creep', 'fall', 'log', 'beat', 'switch', 'plank'];
	/** Las que matan: se aprenden al dejarlas atras. */
	static final PASSED:Array<String> = ['skewer', 'press'];
	static inline final WIDE:Int = 780;
	static inline final HIGH:Int = 140;
	static inline final LEFT_X:Int = 250;
	/** Lo que aguanta un cuadro sin usar la pieza, lo minimo que se lee y lo que espera el siguiente; y lo cerca (en casillas) que tiene que estar para contar. */
	static inline final PATIENCE:Float = 9;
	static inline final READ:Float = 2.5;
	static inline final PAUSE:Float = 1;
	static inline final AHEAD:Float = 8;
	static inline final BEHIND:Float = 3;
	static inline final TILE:Int = PlatformWorld.TILE;

	/** Las piezas, en el orden de la lista de la pausa. */
	static final KINDS:Array<String> = ['walljump', 'plank', 'spring', 'wallspring', 'check', 'key', 'touch', 'crystal', 'bubble', 'feather', 'zip', 'mover', 'cloud', 'puff', 'crumble', 'creep', 'fall', 'log', 'skewer', 'press', 'beat', 'switch', 'wind'];

	final state:PlatformState;
	var current:String = null;
	var seen:PlatformSeen = null;
	var caps:Array<KeyCap> = [];
	var shown:Float = 0;
	/** Las que ya han salido sin usarse y hay que perder de vista antes de repetir; a la segunda se dan por leidas. */
	var tired:Array<String> = [];
	var times:Map<String, Int> = [];
	var used:Bool = false;
	var rest:Float = 1;
	/** Las veces que BF ha caido junto a cada una, y las que por eso vuelven. */
	var falls:Map<String, Int> = [];
	var again:Array<String> = [];
	/** La que esta pisando, para darla por aprendida al bajarse vivo. */
	var stood:String = null;
	var near:Array<PlatformSeen> = [];
	var looked:Float = 0;

	public function new(state:PlatformState)
	{
		super();
		this.state = state;
		scrollFactor.set();
	}

	static inline function known(kind:String):Bool
		return PlatformPrompts.known('card_$kind');

	function learn(kind:String)
	{
		PlatformPrompts.learn('card_$kind');
		again.remove(kind);
		falls.remove(kind);
		if (current == kind) used = true; // se va cuando haya dado tiempo a leerlo
	}

	/** Lo que hay alrededor de BF, de lo mas cercano a lo mas lejano. */
	function around():Array<PlatformSeen>
	{
		var world:PlatformWorld = state.world;
		var x:Float = state.feetX(), feet:Float = state.feetY(), way:Int = state.facing ? 1 : -1;
		var out:Array<PlatformSeen> = [];
		inline function inside(px:Float, py:Float, wide:Float):Bool
		{
			var from:Float = way > 0 ? x - BEHIND * TILE : x - AHEAD * TILE, to:Float = way > 0 ? x + AHEAD * TILE : x + BEHIND * TILE;
			return px + wide >= from && px <= to && py >= feet - 7 * TILE && py <= feet + 5 * TILE;
		}
		for (i => thing in world.file.things)
		{
			var kind:String = switch (thing.kind)
			{
				case 'lock' | 'key': 'key';
				case 'touch' | 'gate': 'touch';
				case 'slide' | 'bridge' | 'board': null;
				default: thing.kind;
			}
			if (kind == null || state.placed[i] == null) continue;
			var px:Float = state.placed[i][0], py:Float = state.placed[i][1];
			if (inside(px, py, thing.w * TILE)) out.push({kind: kind, x: px, y: py, art: art(i), index: i});
		}
		for (one in state.springs)
			if (inside(one.x * TILE, one.y * TILE, TILE)) out.push({kind: 'spring', x: one.x * TILE, y: one.y * TILE, art: [one.spr], index: -1});
		for (one in state.walls)
			if (inside(one.x * TILE, one.y * TILE, TILE)) out.push({kind: 'wallspring', x: one.x * TILE, y: one.y * TILE, art: [one.spr], index: -1});
		for (one in state.planks)
			if (inside(one.x * TILE, one.y * TILE, one.wide * TILE)) out.push({kind: 'plank', x: one.x * TILE, y: one.y * TILE, art: [one.spr], index: -1});
		for (one in state.blocks)
			if (inside(one.x, one.y, TILE)) out.push({kind: 'switch', x: one.x, y: one.y, art: [one.spr], index: -1});
		for (i => at in world.checks)
			if (inside(at[0] * TILE, at[1] * TILE, TILE)) out.push({kind: 'check', x: at[0] * TILE, y: at[1] * TILE, art: [state.flags[i]], index: -1});
		var column:Int = Std.int(x / TILE), row:Int = Std.int((feet + 1) / TILE);
		for (k in -2...9)
		{
			var c:Int = column + k * way;
			// los compases
			for (y in row - 5...row + 3)
				if (world.at(c, y) == '1' || world.at(c, y) == '2') out.push({kind: 'beat', x: c * TILE, y: y * TILE, art: null, index: -1});
		}
		if (world.file.winds != null)
			for (wind in world.file.winds)
				if (inside(wind.x * TILE, Math.max(wind.y * TILE, feet - 4 * TILE), wind.w * TILE) && wind.y * TILE < feet && (wind.y + wind.h) * TILE > feet - 6 * TILE)
					out.push({kind: 'wind', x: wind.x * TILE, y: feet - TILE, art: null, index: -1});
		var tip:Array<Int> = world.file.tip;
		if (state.sliding || tip != null && x >= tip[0] * TILE && x < tip[1] * TILE) out.push({kind: 'walljump', x: x, y: feet - TILE, art: null, index: -1});
		out.sort((a, b) -> Math.abs(a.x - x) + Math.abs(a.y - feet) < Math.abs(b.x - x) + Math.abs(b.y - feet) ? -1 : 1);
		return out;
	}

	function art(i:Int):Array<FlxSprite>
	{
		var out:Array<FlxSprite> = [state.things[i]];
		var more:Array<FlxSprite> = state.extras.get(i);
		if (more != null && more.length > 0) out.push(more[0]);
		return out;
	}

	/** Cada fotograma sin escenas ni menus. `hide`: hay algo encima. */
	public function watch(hide:Bool, elapsed:Float)
	{
		if (hide || state.world.state.dead || state.falling)
		{
			visible = false;
			return;
		}
		visible = true;
		if ((looked -= elapsed) <= 0)
		{
			looked = 0.15;
			near = around();
			for (kind in tired.copy())
				if (!Lambda.exists(near, one -> one.kind == kind)) tired.remove(kind);
		}
		rest -= elapsed;
		if (current == null)
		{
			if (rest <= 0) for (one in near)
				if ((!known(one.kind) || again.contains(one.kind)) && !tired.contains(one.kind) && KINDS.contains(one.kind))
				{
					show(one);
					break;
				}
		}
		else
		{
			shown += elapsed;
			for (one in near)
				if (one.kind == current) seen = one;
			if (PASSED.contains(current) && seen != null && Math.abs(state.feetX() - seen.x) > 4 * TILE) learn(current);
			if (used && shown > READ) drop();
			else if (!used && (shown > PATIENCE || shown > READ && !Lambda.exists(near, one -> one.kind == current)))
			{
				times[current] = (times[current] ?? 0) + 1;
				if (times[current] >= 2 || current == 'check') learn(current);
				tired.push(current);
				drop();
			}
		}
		if (current != null)
		{
			alpha = Math.min(1, shown * 5);
			for (cap in caps) cap.pushed = state.pushed.contains(cap.action);
		}
		stand();
	}

	/** Lo pisado: al bajarse vivo, se sabe usar. */
	function stand()
	{
		var s = state.world.state;
		var on:String = null;
		if (s.air == 0)
		{
			if (s.ride > -1) on = state.world.file.things[s.ride].kind;
			else
			{
				var under:String = state.world.at(Std.int(state.feetX() / TILE), Std.int((state.feetY() + 1) / TILE));
				if (under == '1' || under == '2') on = 'beat';
				else if (under == '=') on = 'plank';
				else if (PlatformWorld.colorOf(under) != null) on = 'switch';
			}
			if (stood != null && on != stood) learn(stood);
			stood = on != null && STOOD.contains(on) ? on : null;
		}
		if (s.air > 0 && current == 'wind' && state.pushed.contains('pf_down')) learn('wind');
	}

	/** Lo que ha pasado en este paso (PlatformWorld.heard). */
	public function heard(what:String)
	{
		var kind:String = switch (what)
		{
			case 'launch': 'bubble';
			case 'fly_go': 'feather';
			case 'air': 'crystal';
			case 'unlock': 'key';
			case 'open': 'touch';
			case 'wall': 'wallspring';
			case 'spring': 'spring';
			case 'drop': 'plank';
			case 'kickleft' | 'kickright': 'walljump';
			case 'check': 'check';
			default: null;
		}
		if (kind != null && (current == kind || again.contains(kind) || !known(kind))) learn(kind);
	}

	/** BF ha caido: a la tercera junto a la misma pieza, su cuadro vuelve. */
	public function fell()
	{
		for (kind in near.map(one -> one.kind).filter(k -> k != 'check' && k != 'switch'))
		{
			falls[kind] = (falls[kind] ?? 0) + 1;
			if (falls[kind] >= 3 && !again.contains(kind))
			{
				again.push(kind);
				falls.remove(kind);
			}
			break; // la mas cercana
		}
		drop();
	}

	function drop()
	{
		if (current != null) rest = PAUSE;
		current = null;
		seen = null;
		used = false;
		for (one in members.copy()) remove(one, true).destroy();
		caps = [];
	}

	function show(one:PlatformSeen)
	{
		drop();
		current = one.kind;
		seen = one;
		shown = 0;
		var words:Array<String> = backend.GameLines.list('piece_${one.kind}');
		// arriba si abajo taparia a BF o lo que viene
		var feet:Float = (state.feetY() - state.viewY) * backend.platform.PlatformCamera.ZOOM;
		var top:Bool = feet > 500 || one.y > state.feetY() + 2 * TILE;
		var y:Float = top ? 16 : FlxG.height - HIGH - 16;
		add(UndertaleUI.box(LEFT_X, y, WIDE, HIGH));
		picture(one, LEFT_X + 20, y + 22, 96);
		add(UndertaleUI.text(LEFT_X + 134, y + 14, 0, words[0], 0xFFFFFF40, LEFT, 32));
		var line:FlxText = UndertaleUI.text(LEFT_X + 134, y + 52, 0, words[1], FlxColor.WHITE, LEFT, 32);
		if (line.width > WIDE - 150)
		{
			line.destroy();
			line = UndertaleUI.text(LEFT_X + 134, y + 58, 0, words[1], FlxColor.WHITE, LEFT, 16);
		}
		add(line);
		var keys:Array<String> = KEYS.get(one.kind);
		if (keys != null) PlatformPrompts.line(this, caps, {keys: keys, words: words.length > 2 ? words[2] : ''}, LEFT_X + 134, y + 92, 32);
		for (member in members) member.cameras = [state.hud];
		alpha = 0;
	}

	/** El dibujo de la pieza, tal como se ve en el nivel, en un cuadro de `size`. Con copias de sus sprites: copiar pixeles sale vacio (el motor guarda las imagenes en la grafica). */
	function picture(one:PlatformSeen, x:Float, y:Float, size:Int)
	{
		var art:Array<FlxSprite> = one.art;
		add(new FlxSprite(x, y).makeGraphic(size, size, 0xFF242038));
		if (art == null) art = one.kind == 'walljump' ? [state.bf] : [];
		var wide:Float = 16, high:Float = 16;
		for (spr in art)
		{
			wide = Math.max(wide, spr.frameWidth);
			high = Math.max(high, spr.frameHeight);
		}
		var zoom:Int = Std.int(Math.max(1, Math.min(4, Math.min((size - 8) / wide, (size - 8) / high))));
		for (spr in art)
		{
			var copy:FlxSprite = new FlxSprite();
			copy.frames = spr.frames;
			copy.frame = spr.frame;
			copy.color = spr.color;
			copy.flipX = spr.flipX;
			copy.antialiasing = false;
			copy.origin.set(0, 0);
			copy.scale.set(zoom, zoom);
			// lo que no cabe (una cuerda, un tronco largo), recortado por el medio
			var most:Float = Math.floor(size / zoom), w:Float = Math.min(most, spr.frameWidth), h:Float = Math.min(most, spr.frameHeight);
			if (w < spr.frameWidth || h < spr.frameHeight) copy.clipRect = new flixel.math.FlxRect((spr.frameWidth - w) / 2, (spr.frameHeight - h) / 2, w, h);
			copy.setPosition(x + Math.round((size - spr.frameWidth * zoom) / 2), y + Math.round((size - spr.frameHeight * zoom) / 2));
			add(copy);
		}
		if (art.length == 0) // el compas y el viento no tienen un dibujo suelto
			for (i in 0...3)
				add(new FlxSprite(x + 18 + i * 8, y + 24 + i * 18).makeGraphic(one.kind == 'wind' ? 52 : 40, 10, one.kind == 'wind' ? 0xFFB8D8F8 : i % 2 == 0 ? 0xFF49AAF0 : 0xFFF049BE));
	}

	/** Para la pausa: todas, con su frase, en dos columnas. */
	public static function sheet():FlxSpriteGroup
	{
		var out:FlxSpriteGroup = new FlxSpriteGroup();
		out.scrollFactor.set();
		out.add(UndertaleUI.box(20, 16, 1240, 688));
		out.add(UndertaleUI.text(48, 36, 0, backend.GameLines.at('platform_labels'), 0xFFFFFF40, LEFT, 32));
		var rows:Int = Math.ceil(KINDS.length / 2);
		for (i => kind in KINDS)
		{
			var words:Array<String> = backend.GameLines.list('piece_$kind');
			var x:Float = 48 + Std.int(i / rows) * 610, y:Float = 96 + (i % rows) * 48;
			out.add(UndertaleUI.text(x, y, 0, words[0], 0xFFFFFF40, LEFT, 16));
			out.add(UndertaleUI.text(x, y + 20, 580, words[1], FlxColor.WHITE, LEFT, 16));
		}
		return out;
	}
}
