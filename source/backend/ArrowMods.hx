package backend;

import objects.Note;
import objects.StrumNote;

/**
 * Modcharts de las flechas por pasos (22/12/2026, bloque 5 de PLAN_CORRECCIONES_W1_W3.md). Es nuestra version pequena del `modManager` de
 * Mew4Mew (docs/MODS_ORIGEN.md): una tabla de eventos `set` / `ease` (paso, modificador, valor) que el escenario escribe y esta clase
 * evalua cada fotograma sobre el paso de la cancion, de modo que saltar a mitad de cancion o repetir da lo mismo. Los modificadores
 * (todos 0 por defecto; lo que vale cada uno, en pixeles o en vueltas, esta en `apply`):
 *  - `x`, `y`: toda la fila.  `spread`: separacion entre carriles.  `swap`: la fila del jugador y la del rival cambian de sitio (0 a 1).
 *  - `drunk`: las flechas se balancean de lado y las notas llegan en onda.  `tipsy`: suben y bajan cada una a su ritmo.
 *  - `beat`: golpe de lado en cada pulso.  `bounce`: salto hacia el centro en cada pulso.
 *  - `hop`: salto de cada flecha hacia un lado y arriba, ladeandose (el baile de Sorry Missclick; `hopDir` = 1 o -1 el lado de los carriles pares,
 *    `hopSize` = lo grande que es, 1 si vale 0). Se escribe como dos eventos: sube a 1 y baja a 0.
 *  - `spiralX` / `spiralY`: las notas dibujan una espiral al acercarse a la flecha (`SpiralModifier.hx` de Mew4Mew: el desvio crece con la
 *    distancia a la receptora, `d * valor * 0.1 * cos(d * (periodo + 1) * 0.01 + desfase)`); `spiralXPeriod`, `spiralXOffset`, `spiralYPeriod`...
 *  - `split`: los dos carriles de la izquierda a un lado y los dos de la derecha al otro (1 = `SPLIT` px).  `mirror`: el orden de los carriles
 *    al reves (0 a 1).
 *  - `shake`: cada flecha tiembla por su cuenta (1 = 14 px; la risa de Laughing Fit, 24/12/2026).
 *  - `spin`: la flecha (solo el dibujo de la receptora) gira esos grados.
 *  - `circle`: la fila da vueltas en circulo (1 = `CIRCLE` px de radio); `circleTurn` = por donde va, en vueltas. Cada carril, 1/16 de vuelta detras.
 * Lo que mueve a las notas (la espiral y la onda del `drunk`) lo pide `Note.followStrumNote` por `ArrowMods.current`; el resto son
 * posiciones de las flechas, y las notas las siguen solas. La vista de la fila nunca se sale de la pantalla (`LIMIT`).
 *
 * Como los demas movimientos de flechas del repo: con la carta morada no se mueve nada, y con el bloque morado se hace a un lado
 * (PlayState las lleva a su sitio) y vuelve despacio al acabar (`strength`).
 */
@:access(states.PlayState)
class ArrowMods
{
	/** Quien la esta usando ahora (la lee `Note.followStrumNote`). Null si ninguna cancion la usa. */
	public static var current:ArrowMods = null;
	/** Lo que `warp` calcula para la nota (suma a su x e y). */
	public static var wx:Float = 0;
	public static var wy:Float = 0;

	/** Cuanto se pueden alejar de su sitio las flechas, en pixeles. */
	static inline final LIMIT:Float = 330;
	/** Lo que se aparta cada mitad con `split` a 1. */
	static inline final SPLIT:Float = 230;
	/** Radio del circulo con `circle` a 1. */
	static inline final CIRCLE:Float = 46;

	public var play:PlayState;
	/** 0 a 1: se apaga con el bloque o la carta morada y vuelve despacio. */
	public var strength:Float = 0;
	/** Si tambien se mueve la fila del rival (en espejo). */
	public var mirrorOpponent:Bool = true;
	/** Modificadores que ahora mismo valen 0 aunque la tabla diga otra cosa (la carta verde apaga los bailes que distraen). */
	public var disabled:Map<String, Bool> = new Map();

	var events:Map<String, Array<ModEvent>> = new Map();
	var vals:Map<String, Float> = new Map();
	var lines:Array<Array<StrumNote>> = [];
	var baseX:Array<Array<Float>> = [];
	var baseY:Array<Array<Float>> = [];
	var started:Bool = false;
	/** `start` se ha llamado antes de que hubiera flechas (Cataclysm: el video de entrada retrasa la cuenta atras). */
	var waiting:Bool = false;
	/** Lo que el escenario ha corrido cada fila hacia un lado (`slide`). */
	var shift:Array<Float> = [0, 0];
	var wasOff:Bool = true;

	public function new(play:PlayState)
	{
		this.play = play;
	}

	/** Despues de colocar las flechas (createPost): apunta su sitio y se pone en marcha. */
	public function start(?withOpponent:Bool = true)
	{
		mirrorOpponent = withOpponent;
		// las receptoras giran solas: las notas no deben heredar ese giro (las largas no se doblan)
		for (note in play.unspawnNotes) note.copyAngle = false;
		current = this;
		if (play.playerStrums.length > 0) place();
		else waiting = true;
	}

	/** Apunta donde estan las flechas. */
	function place()
	{
		waiting = false;
		lines = [play.playerStrums.members, mirrorOpponent ? play.opponentStrums.members : []];
		baseX = [for (line in lines) [for (s in line) s == null ? 0.0 : s.x]];
		baseY = [for (line in lines) [for (s in line) s == null ? 0.0 : s.y]];
		started = true;
	}

	/**
	 * El escenario corre una fila `amount` px hacia un lado. Con un baile en marcha no puede mover las flechas el (cada fotograma se vuelven a colocar),
	 * asi que se suma aqui. Devuelve false si aqui no se mueve nada (sin baile o con la carta morada) y tiene que hacerlo el escenario.
	 */
	public static function slide(player:Bool, amount:Float, time:Float, ?ease:Float->Float):Bool
	{
		var mods:ArrowMods = current;
		if (mods == null || !mods.started || Cards.on('purple') || (!player && !mods.mirrorOpponent)) return false;
		var line:Int = player ? 0 : 1;
		FlxTween.num(mods.shift[line], mods.shift[line] + amount, time, {ease: ease}, v -> mods.shift[line] = v);
		return true;
	}

	public function stop()
	{
		if (current == this) current = null;
	}

	// ------------------------------------------------------------------ la tabla (como modManager.queueSet / queueEase)
	function list(mod:String):Array<ModEvent>
	{
		var l:Array<ModEvent> = events.get(mod);
		if (l == null) events.set(mod, l = []);
		return l;
	}

	/** El valor del modificador en ese paso segun lo ya escrito (un evento que empieza antes pesa mas que el anterior). */
	public function valueAt(mod:String, step:Float):Float
	{
		var l:Array<ModEvent> = events.get(mod);
		var v:Float = 0;
		if (l == null) return v;
		for (e in l)
		{
			if (e.start > step) break;
			v = step >= e.end ? e.to : FlxMath.lerp(e.from, e.to, e.ease((step - e.start) / (e.end - e.start)));
		}
		return v;
	}

	/** queueSet: desde ese paso vale `value`. Los eventos se escriben en orden de paso. */
	public function set(step:Float, mod:String, value:Float)
		list(mod).push({start: step, end: step, from: value, to: value, ease: FlxEase.linear});

	/** queueEase: de `from` a `to` entre dos pasos (por defecto, desde el valor que tuviera). */
	public function ease(from:Float, to:Float, mod:String, value:Float, ?easeName:String = 'quartOut')
	{
		var f:Dynamic = Reflect.field(FlxEase, easeName);
		var start:Float = valueAt(mod, from);
		list(mod).push({start: from, end: to, from: start, to: value, ease: f == null ? FlxEase.quartOut : f});
	}

	/** Un golpe: sube a `peak` en el paso `at` y vuelve a 0 en `len` pasos (como un `queueSet` seguido de un `queueEase` de Mew4Mew). */
	public function pulse(at:Float, mod:String, peak:Float, len:Float, ?easeName:String = 'cubeOut')
	{
		set(at, mod, peak);
		ease(at, at + len, mod, 0, easeName);
	}

	inline function v(mod:String):Float
	{
		var x:Null<Float> = vals.get(mod);
		return x == null ? 0 : x;
	}

	// ------------------------------------------------------------------ cada fotograma
	function songStep():Float
		return Conductor.songPosition / (stepMs > 0 ? stepMs : Conductor.stepCrochet);

	/** Lo que dura un paso de la tabla, en ms, si la cancion cambia de BPM (Cataclysm, Unbeatable): fijo, el de cuando se escribio. */
	public var stepMs:Float = 0;

	/** La carta morada la deja quieta; el bloque morado la aparta (PlayState las lleva a su sitio). */
	function blocked():Bool
		return Cards.on('purple') || play.blockOn('purple');

	public function update(elapsed:Float)
	{
		if (waiting && play.startedCountdown && play.playerStrums.length > 0) place();
		if (!started || play.paused) return;
		var off:Bool = blocked() || Conductor.songPosition < 0 || !play.startedCountdown;
		if (off && Cards.on('purple'))
		{
			strength = 0;
			wasOff = true;
			return;
		}
		if (off)
		{
			strength = 0; // el bloque morado: lo hace PlayState; al acabar volvemos subiendo
			wasOff = true;
			return;
		}
		strength = Math.min(1, strength + elapsed * 1.8);
		var step:Float = songStep();
		for (mod in events.keys()) vals.set(mod, disabled.get(mod) == true ? 0 : valueAt(mod, step));
		apply(step);
		wasOff = false;
	}

	/** Pone cada flecha en su sitio mas lo que toque. */
	function apply(step:Float)
	{
		var s:Float = strength;
		var beat:Float = step / 4;
		var time:Float = Conductor.songPosition / 1000;
		var kick:Float = Math.pow(1 - (beat - Math.floor(beat)), 3); // 1 justo en el pulso, baja hasta 0
		var side:Float = Math.floor(beat) % 2 == 0 ? 1 : -1;
		var middle:Bool = ClientPrefs.data.middleScroll;
		var swap:Float = middle ? 0 : v('swap');
		var down:Float = ClientPrefs.data.downScroll ? -1 : 1;
		for (li in 0...lines.length)
		{
			var mirror:Float = li == 0 ? 1 : -1;
			var line:Array<StrumNote> = lines[li];
			for (i => strum in line)
			{
				if (strum == null) continue;
				var lane:Int = i % 4;
				var bx:Float = baseX[li][i];
				var by:Float = baseY[li][i];
				if (swap != 0 && baseX[1 - li] != null && i < baseX[1 - li].length) bx = FlxMath.lerp(bx, baseX[1 - li][i], swap);
				var slot:Float = FlxMath.lerp(lane, 3 - lane, v('mirror'));
				if (v('mirror') != 0 && line.length == 4) bx = FlxMath.lerp(bx, baseX[li][3 - i], v('mirror'));
				var dx:Float = v('x') * mirror + (slot - 1.5) * v('spread') * Note.swagWidth * 0.5;
				dx += FlxMath.bound((slot - 1.5) * 2, -1, 1) * v('split') * SPLIT;
				var dy:Float = v('y');
				dx += v('drunk') * 52 * Math.sin(time * 2.2 + lane * 1.1);
				dy += v('tipsy') * 34 * Math.cos(time * 1.9 + lane * 1.7);
				dx += v('beat') * 30 * kick * side * (lane % 2 == 0 ? 1 : -1) * mirror;
				dy += v('bounce') * 46 * kick * -down;
				var circle:Float = v('circle');
				if (circle != 0)
				{
					var turn:Float = (v('circleTurn') + lane / 16) * Math.PI * 2;
					dx += circle * CIRCLE * Math.cos(turn);
					dy += circle * (CIRCLE * Math.sin(turn) + 8 * down);
				}
				var shake:Float = v('shake');
				if (shake != 0)
				{
					dx += FlxG.random.float(-14, 14) * shake;
					dy += FlxG.random.float(-14, 14) * shake;
				}
				var tilt:Float = 0;
				var hop:Float = v('hop');
				if (hop != 0)
				{
					var size:Float = v('hopSize') == 0 ? 1 : v('hopSize');
					var hs:Float = (lane % 2 == 0 ? 1 : -1) * (v('hopDir') == 0 ? 1 : v('hopDir'));
					dx += hop * size * 40 * hs * mirror;
					dy -= hop * size * 30 * down;
					tilt = hop * size * 7 * hs * mirror;
				}
				dx = FlxMath.bound(dx, -LIMIT, LIMIT);
				dy = FlxMath.bound(dy, -LIMIT, LIMIT);
				strum.x = bx + shift[li] + dx * s;
				strum.y = by + dy * s;
				strum.angle = (v('spin') * (li == 0 ? 1 : -1) + tilt) * s;
			}
		}
	}

	/**
	 * Lo que se suma a la posicion de una nota segun lo lejos que esta de su flecha (`distance`, en pixeles, con signo: Note.followStrumNote).
	 * En la flecha vale 0, asi que al llegar siempre queda sobre la receptora. Pone el resultado en `wx` y `wy`.
	 */
	public function warp(note:Note, distance:Float)
	{
		wx = wy = 0;
		if (!started || strength <= 0) return;
		var d:Float = Math.abs(distance);
		var lane:Int = note.noteData % 4;
		var mirror:Float = note.mustPress ? 1 : -1;
		if (!note.mustPress && !mirrorOpponent) return;
		var time:Float = Conductor.songPosition / 1000;
		var sx:Float = v('spiralX');
		if (sx != 0)
		{
			var freq:Float = (v('spiralXPeriod') + 1) * 0.01;
			wx += d * sx * 0.1 * Math.cos(d * freq + v('spiralXOffset'));
		}
		var sy:Float = v('spiralY');
		if (sy != 0)
		{
			var freq:Float = (v('spiralYPeriod') + 1) * 0.01;
			wy += d * sy * 0.1 * Math.sin(d * freq + v('spiralYOffset')) * (ClientPrefs.data.downScroll ? -1 : 1);
		}
		var dr:Float = v('drunk');
		if (dr != 0) wx += dr * 52 * (Math.sin(time * 2.2 + lane * 1.1 + d * 0.0085) - Math.sin(time * 2.2 + lane * 1.1));
		wx *= mirror * strength;
		wy *= strength;
	}
}

typedef ModEvent =
{
	var start:Float;
	var end:Float;
	var from:Float;
	var to:Float;
	var ease:Float->Float;
}
