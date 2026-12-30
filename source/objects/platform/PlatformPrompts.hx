package objects.platform;

import flixel.group.FlxSpriteGroup;
import objects.KeyCap;
import objects.UndertaleUI;

/** Lo que pide un aviso: sus teclas y lo que hacen. */
typedef PlatformPrompt =
{
	var keys:Array<String>;
	@:optional var text:Int; // su frase en `platform_keys` (game_lines.json)
	@:optional var words:String; // o la que se le de (la ficha de cada pieza, PlatformLearn)
}

/**
 * Los controles de los niveles de plataformas (el, 26/12/2026: antes eran un renglon arriba con todos a la vez). Cada tecla sale sobre la cabeza de BF cuando hace
 * falta, se hunde al pulsarla y se va en cuanto se ha hecho lo que dice; una vez hecho, no vuelve a salir en ningun nivel (`platformKeys` en la partida). La lista
 * entera esta en el menu de pausa.
 */
class PlatformPrompts extends FlxSpriteGroup
{
	static final ALL:Map<String, PlatformPrompt> = [
		'move' => {keys: ['pf_left', 'pf_right'], text: 0},
		'jump' => {keys: ['pf_jump'], text: 1},
		'run' => {keys: ['pf_run'], text: 2},
		'wall' => {keys: ['pf_jump'], text: 3},
		'aim' => {keys: ['pf_left', 'pf_up', 'pf_down', 'pf_right'], text: 4},
		'fly' => {keys: ['pf_left', 'pf_up', 'pf_down', 'pf_right'], text: 5},
		'steer' => {keys: ['pf_up', 'pf_down'], text: 6},
		'wind' => {keys: ['pf_down'], text: 7},
		'door' => {keys: ['pf_up'], text: 8},
		'drop' => {keys: ['pf_down', 'pf_jump'], text: 9}
	];
	/** En la pausa, todas. */
	public static final LIST:Array<PlatformPrompt> = [ALL['move'], {keys: ['pf_jump'], text: 10}, {keys: ['pf_run'], text: 11}, {keys: ['pf_down'], text: 12}, ALL['door'], ALL['drop']];
	/** Lo que hay que hacer, en pasos de un sesentavo, para darlo por aprendido. */
	static final ENOUGH:Map<String, Int> = ['move' => 25, 'run' => 30, 'fly' => 90, 'steer' => 25, 'wind' => 15];
	/** Encima de la cabeza de BF, que esta siempre en el centro. */
	static inline final MIDDLE:Float = 640;
	static inline final TOP:Float = 238;
	static inline final GAP:Float = 9;
	/** Lo que espera entre uno y otro, y lo que aguanta el de correr si no se le hace caso (en este nivel no insiste). */
	static inline final PAUSE:Float = 0.5;
	static inline final PATIENCE:Float = 12;

	/** Las pruebas no escriben en la partida. */
	static var testKnown:Array<String> = [];

	var current:String = null;
	var caps:Array<KeyCap> = [];
	var done:Map<String, Int> = [];
	var tired:Array<String> = [];
	var rest:Float = 1;
	var shown:Float = 0;

	public function new()
	{
		super();
		scrollFactor.set();
	}

	public static function known(what:String):Bool
	{
		var list:Array<String> = FlxG.save.data.platformKeys;
		return testKnown.contains(what) || (list != null && list.contains(what));
	}

	public static function learn(what:String)
	{
		if (known(what)) return;
		if (Main.isTestRun())
		{
			testKnown.push(what);
			return;
		}
		var list:Array<String> = FlxG.save.data.platformKeys;
		if (list == null) list = [];
		list.push(what);
		FlxG.save.data.platformKeys = list; // se escribe con la partida, al acabar el nivel o al salir
	}

	/** Este paso BF ha hecho eso. Correr, andar o volar, durante un poco. */
	public function did(what:String)
	{
		if (known(what)) return;
		done[what] = (done[what] ?? 0) + 1;
		if (done[what] >= (ENOUGH[what] ?? 1)) learn(what);
	}

	/** `now`: lo que hace falta justo aqui (la pared, la puerta, la pluma...), o null; `pushed`: las teclas que estan pulsadas; `hide`: hay algo encima (el menu, una escena). */
	public function show(now:String, pushed:Array<String>, hide:Bool, elapsed:Float)
	{
		var want:String = now != null && !known(now) ? now : null;
		if (want == null) for (what in ['move', 'jump', 'run']) if (!known(what))
		{
			if (!tired.contains(what)) want = what;
			break;
		}
		if (hide) want = null;
		rest -= elapsed;
		if (want != current && (current == null ? rest <= 0 || want == now : true))
		{
			if (current != null) rest = PAUSE;
			current = want == now || current == null ? want : null;
			build();
		}
		if (current == null) return;
		shown += elapsed;
		if (current == 'run' && shown > PATIENCE) tired.push('run');
		alpha = Math.min(1, shown * 6);
		for (cap in caps) cap.pushed = pushed.contains(cap.action);
	}

	function build()
	{
		for (one in members.copy()) remove(one, true).destroy();
		caps = [];
		shown = 0;
		setPosition(0, 0);
		if (current == null) return;
		var wide:Float = line(this, caps, ALL[current], 0, 0, 32);
		setPosition(Math.round(MIDDLE - wide / 2), TOP);
		alpha = 0;
	}

	/** Las teclas en fila y, detras, lo que hacen. Devuelve lo que ocupa. */
	public static function line(into:FlxSpriteGroup, caps:Array<KeyCap>, prompt:PlatformPrompt, x:Float, y:Float, size:Int):Float
	{
		var at:Float = x;
		for (action in prompt.keys)
		{
			var cap:KeyCap = new KeyCap(at, y, action);
			into.add(cap);
			caps.push(cap);
			at += cap.wide + GAP;
		}
		var said:String = prompt.words != null ? prompt.words : backend.GameLines.at('platform_keys', prompt.text);
		var text:FlxText = UndertaleUI.text(at + 6, y + 5, 0, said, FlxColor.WHITE, LEFT, size);
		text.setBorderStyle(OUTLINE, FlxColor.BLACK, 3);
		into.add(text);
		return at + 6 + text.width - x;
	}
}
