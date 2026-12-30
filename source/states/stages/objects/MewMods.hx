package states.stages.objects;

import backend.ArrowMods;
import backend.Cards;
import objects.Note;
import objects.StrumNote;

/**
 * El `modManager` de Mew4Mew (NightmareVision), lo que usan sus tres canciones: dos campos (0 = el del jugador, 1 = el del
 * rival) con sus modificadores escritos por pasos (`at` = queueSet, `to` = queueEase, `live` = setValue). Sobre ArrowMods
 * (de el hereda el enganche con las notas, la carta morada y el bloque: entonces las flechas no se mueven).
 *
 * Modificadores: opponentSwap, transformX/Y y transform<carril>X/Y (transformY vale por defecto lo que valia en el mod:
 * +-67), drunk, tipsy, beat, squish, miniX/Y, confusion y confusion<carril>, localrotateX/Y/Z (el campo gira en 3D sobre el
 * centro de la pantalla), reverse, sudden/suddenOffset, boost, spiralX/Y, alpha (la transparencia de cada campo) y cross
 * (los campos cambian de dueno: el jugador toca el que era del rival, como en Cutie).
 */
@:access(states.PlayState)
class MewMods extends ArrowMods
{
	static inline final PERSPECTIVE:Float = 1100;
	/** `sudden`: los px que tardan en encenderse, y los ms antes de su flecha en que ya tienen que verse del todo. */
	static inline final SUDDEN_FADE:Float = 120;
	static inline final SEEN:Float = 500;

	var tables:Array<Map<String, Array<ModEvent>>>;
	var cursors:Array<Map<String, Int>>;
	var direct:Array<Map<String, {value:Float, step:Float}>>;
	var now:Array<Map<String, Float>>;
	/** Sitio normal de cada campo (x, y) y de cada flecha del juego (las ocho de strumLineNotes). */
	var fieldX:Array<Array<Float>>;
	var fieldY:Array<Array<Float>>;
	var homeX:Array<Float>;
	var homeY:Array<Float>;
	var homeAlpha:Array<Float>;
	var homeScale:Array<Float>;
	var crossed:Bool = false;

	/**
	 * Sus escenarios ponen las flechas al fondo (transformZ -0.35): todo el campo, encogido hacia el centro de la
	 * pantalla.
	 */
	var depth:Float = 1;
	/** Ya se han dejado en su sitio desde que estan quietas. */
	var rested:Bool = false;

	inline function deepX(x:Float):Float
		return FlxG.width / 2 + (x + Note.swagWidth / 2 - FlxG.width / 2) * depth - Note.swagWidth / 2;

	inline function deepY(y:Float):Float
		return FlxG.height / 2 + (y + Note.swagWidth / 2 - FlxG.height / 2) * depth - Note.swagWidth / 2;

	/** Ya tiene los sitios de las flechas. */
	public var ready(get, never):Bool;
	inline function get_ready():Bool return started;

	public function new(play:PlayState)
	{
		super(play);
		tables = [new Map(), new Map()];
		cursors = [new Map(), new Map()];
		direct = [new Map(), new Map()];
		now = [new Map(), new Map()];
	}

	public static function scrollY():Float
		return ClientPrefs.data.downScroll ? 67 : -67;

	static function fallback(mod:String):Float
		return mod == 'alpha' ? 1 : (mod == 'transformY' ? scrollY() : 0);

	/** Con las flechas ya creadas (cuenta atras): apunta sus sitios. */
	public function begin()
	{
		var all = play.strumLineNotes.members;
		homeX = [for (s in all) s.x];
		homeY = [for (s in all) ClientPrefs.data.downScroll ? FlxG.height - 150 : 50];
		homeAlpha = [for (i in 0...all.length) i >= 4 ? 1.0 : (!ClientPrefs.data.opponentStrums ? 0.0 : (ClientPrefs.data.middleScroll ? 0.35 : 1.0))];
		homeScale = [for (s in all) s.scale.x];
		fieldX = [[for (s in play.playerStrums.members) s.x], [for (s in play.opponentStrums.members) s.x]];
		fieldY = [[for (i in 0...4) homeY[4 + i]], [for (i in 0...4) homeY[i]]];
		depth = 1 / 1.35; // tambien con la carta morada: es la disposicion (fuera de ella, el borde las tapa)
		var edge:Float = Note.swagWidth / 2 * (1 - depth);
		for (note in play.unspawnNotes)
		{
			note.copyAngle = false;
			note.scale.x *= depth;
			note.scale.y *= depth;
			note.updateHitbox();
			note.offsetX = note.offsetX * depth + edge;
			note.offsetY = note.offsetY * depth + edge;
		}
		started = true;
		ArrowMods.current = this;
	}

	// ------------------------------------------------------------------ la tabla
	function insert(field:Int, mod:String, e:ModEvent)
	{
		var list:Array<ModEvent> = tables[field].get(mod);
		if (list == null) tables[field].set(mod, list = []);
		var i:Int = list.length;
		while (i > 0 && list[i - 1].start > e.start) i--;
		list.insert(i, e);
	}

	/** queueSet: desde ese paso vale `value`. field -1 = los dos. */
	public function at(step:Float, mod:String, value:Float, field:Int = -1)
	{
		for (f in 0...2)
			if (field == -1 || field == f) insert(f, mod, {start: step, end: step, from: value, to: value, ease: FlxEase.linear});
	}

	/** queueEase: de lo que valiera a `value` entre dos pasos. */
	public function to(from:Float, until:Float, mod:String, value:Float, easeName:String = 'linear', field:Int = -1)
	{
		var found:Dynamic = Reflect.field(FlxEase, easeName);
		var curve:Float->Float = found == null ? FlxEase.linear : found;
		for (f in 0...2)
			if (field == -1 || field == f) insert(f, mod, {start: from, end: until, from: 0, to: value, ease: curve});
	}

	/** setValue: vale eso desde ya, hasta que empiece otro evento de la tabla. */
	public function live(mod:String, value:Float, field:Int = -1)
	{
		var step:Float = songStep();
		for (f in 0...2)
			if (field == -1 || field == f) direct[f].set(mod, {value: value, step: step});
	}

	public function read(field:Int, mod:String, step:Float):Float
	{
		var list:Array<ModEvent> = tables[field].get(mod);
		var set = direct[field].get(mod);
		if (set != null && set.step > step) set = null;
		if (list == null) return set != null ? set.value : fallback(mod);
		var i:Null<Int> = cursors[field].get(mod);
		var index:Int = i == null ? -1 : i;
		if (index >= list.length) index = list.length - 1;
		while (index >= 0 && list[index].start > step) index--;
		while (index + 1 < list.length && list[index + 1].start <= step) index++;
		cursors[field].set(mod, index);
		if (index < 0) return set != null ? set.value : fallback(mod);
		var e:ModEvent = list[index];
		if (set != null && set.step >= e.start) return set.value;
		if (step >= e.end) return e.to;
		var previous:Float = index > 0 ? list[index - 1].to : fallback(mod);
		if (set != null && (index == 0 || set.step >= list[index - 1].start)) previous = set.value;
		return FlxMath.lerp(previous, e.to, e.ease((step - e.start) / (e.end - e.start)));
	}

	inline function m(field:Int, mod:String):Float
	{
		var value:Null<Float> = now[field].get(mod);
		return value == null ? fallback(mod) : value;
	}

	// ------------------------------------------------------------------ cada fotograma
	override public function update(elapsed:Float)
	{
		if (!started || play.paused) return;
		var step:Float = songStep();
		for (field in 0...2)
		{
			for (mod in tables[field].keys()) now[field].set(mod, read(field, mod, step));
			for (mod in direct[field].keys()) now[field].set(mod, read(field, mod, step));
		}
		var off:Bool = blocked() || !play.startedCountdown;
		if (off)
		{
			// quietas: ni se mueven ni cambian de dueno (el jugador toca siempre en su lado)
			// (una sola vez: el bloque morado las aparta despues y no hay que pelearse con el)
			if (!rested)
				for (i => strum in play.strumLineNotes.members) rest(i, strum);
			rested = play.startedCountdown;
			strength = 0;
			crossed = false;
			wasOff = true;
			return;
		}
		wasOff = false;
		rested = false;
		strength = Math.min(1, strength + elapsed * 1.8);
		crossed = read(0, 'cross', step) > 0.5;
		apply(step);
	}

	function rest(i:Int, strum:StrumNote)
	{
		strum.x = deepX(homeX[i]);
		strum.y = deepY(homeY[i]);
		strum.angle = 0;
		strum.alpha = homeAlpha[i];
		strum.scale.set(homeScale[i] * depth, homeScale[i] * depth);
	}

	/** El campo (0 o 1) de una flecha del juego o de una nota, segun quien lo tenga ahora. */
	inline function fieldOf(player:Bool):Int
		return player != crossed ? 0 : 1;

	/** De que lado son los sitios de un campo. En middlescroll, al cambiar de campos nadie cambia de sitio: los del rival estan partidos a los
		lados y las flechas del jugador acabarian ahi, dos y dos. */
	inline function side(field:Int):Int
		return crossed && ClientPrefs.data.middleScroll ? 1 - field : field;

	/** Donde queda un punto del campo (esquina de flecha) tras los giros en 3D; devuelve tambien la perspectiva. */
	function rotate(field:Int, x:Float, y:Float):{x:Float, y:Float, scale:Float}
	{
		var rx:Float = m(field, 'localrotateX');
		var ry:Float = m(field, 'localrotateY');
		var rz:Float = m(field, 'localrotateZ');
		if (rx == 0 && ry == 0 && rz == 0) return {x: x, y: y, scale: 1};
		var half:Float = Note.swagWidth / 2;
		var cx:Float = (fieldX[side(field)][0] + fieldX[side(field)][3]) / 2 + half;
		var cy:Float = FlxG.height / 2;
		var px:Float = x + half - cx;
		var py:Float = y + half - cy;
		var qx:Float = px * Math.cos(rz) - py * Math.sin(rz);
		var qy:Float = px * Math.sin(rz) + py * Math.cos(rz);
		var z:Float = qy * Math.sin(rx);
		qy *= Math.cos(rx);
		var depth:Float = -qx * Math.sin(ry) + z * Math.cos(ry);
		qx = qx * Math.cos(ry) + z * Math.sin(ry);
		var scale:Float = PERSPECTIVE / Math.max(300, PERSPECTIVE + depth);
		return {x: cx + qx * scale - half, y: cy + qy * scale - half, scale: scale};
	}

	/** El sitio de un carril de un campo antes de los giros. */
	function lanePoint(field:Int, lane:Int):{x:Float, y:Float}
	{
		var time:Float = Conductor.songPosition / 1000;
		var beat:Float = Conductor.songPosition / Conductor.crochet;
		var x:Float = fieldX[side(field)][lane];
		var y:Float = fieldY[side(field)][lane];
		var swap:Float = ClientPrefs.data.middleScroll ? 0 : m(field, 'opponentSwap');
		if (swap != 0) x = FlxMath.lerp(x, fieldX[1 - field][lane], swap);
		x += m(field, 'transformX') + m(field, 'transform${lane}X');
		y += m(field, 'transformY') - scrollY() + m(field, 'transform${lane}Y');
		x += m(field, 'drunk') * 52 * Math.sin(time * 2.2 + lane * 1.1);
		y += m(field, 'tipsy') * 40 * Math.cos(time * 1.9 + lane * 1.7);
		var kick:Float = Math.pow(1 - (beat - Math.floor(beat)), 3);
		x += m(field, 'beat') * 36 * kick * (Math.floor(beat) % 2 == 0 ? 1 : -1);
		var reverse:Float = m(field, 'reverse');
		if (reverse != 0) y = FlxMath.lerp(y, FlxG.height - y - Note.swagWidth, reverse);
		return {x: x, y: y};
	}

	override function apply(step:Float)
	{
		var all = play.strumLineNotes.members;
		for (i => strum in all)
		{
			if (strum == null || i >= 8) continue;
			var field:Int = fieldOf(i >= 4);
			var lane:Int = i % 4;
			var point = lanePoint(field, lane);
			var turned = rotate(field, point.x, point.y);
			strum.x = FlxMath.lerp(deepX(homeX[i]), deepX(turned.x), strength);
			strum.y = FlxMath.lerp(deepY(homeY[i]), deepY(turned.y), strength);
			strum.angle = (m(field, 'confusion') + m(field, 'confusion$lane')) * strength;
			var squish:Float = m(field, 'squish') * strength;
			var scale:Float = homeScale[i] * depth * FlxMath.lerp(1, turned.scale, strength);
			strum.scale.set(scale * (1 - m(field, 'miniX') * 0.5 * strength) * (1 + squish * 0.5),
				scale * (1 - m(field, 'miniY') * 0.5 * strength) * (1 - squish * 0.5));
			// los campos que se ven los manda el escenario; la de "no verlas" (rival) se respeta
			var alpha:Float = m(field, 'alpha');
			strum.alpha = (i < 4 && homeAlpha[i] < 1) ? Math.min(alpha, homeAlpha[i]) : alpha;
		}
	}

	override public function warp(note:Note, distance:Float)
	{
		ArrowMods.wx = ArrowMods.wy = 0;
		if (!started) return;
		ArrowMods.wy = distance * (depth - 1); // las notas, tan juntas como pide la profundidad
		var drawn:Float = note.frameHeight * note.scale.y; // con la que Note ha calculado su altura (la del fotograma anterior)
		if (note.isSustainNote) straighten(note);
		if (strength <= 0) return;
		var field:Int = fieldOf(note.mustPress);
		if (note.isSustainNote) lay(note, field, distance, drawn);
		else
		{
			var at = away(note, field, distance);
			ArrowMods.wx = at.x;
			ArrowMods.wy = at.y - distance;
		}
		var sudden:Float = m(field, 'sudden') * strength;
		if (sudden > 0)
		{
			// la cuenta del mod (AlphaModifier): se encienden entre 480 y 360 px de su flecha, mas 360 por cada `suddenOffset`, y a medio camino ya se ven del
			// todo. Hasta el 30/12/2026 aqui iba al reves (420 - 100 * offset): se veian 60 a 190 ms antes de tener que darles.
			// SEEN: y nunca mas tarde que eso, para que dé tiempo a leerlas (el usuario; solo se nota en Meaner Mix)
			var near:Float = 360 + 360 * m(field, 'suddenOffset');
			near = Math.max(near, SEEN * 0.45 * play.songSpeed * note.multSpeed - SUDDEN_FADE / 2);
			var shown:Float = 1 - sudden * FlxMath.bound((Math.abs(distance) - near) / SUDDEN_FADE, 0, 1);
			note.alpha *= Math.min(1, shown * 2);
		}
	}

	function straighten(note:Note)
	{
		note.laidPast = -1;
		note.angle = 0;
		if (note.frameHeight > 0) note.scale.y = note.height / note.frameHeight;
	}

	/**
	 * Una nota larga va de donde esta su principio a donde esta su final: si el campo se da la vuelta, gira o se tumba, cada trozo con el
	 * (antes se dibujaban siempre derechos y la nota se partia; el usuario, 27/12/2026).
	 */
	function lay(note:Note, field:Int, distance:Float, drawn:Float)
	{
		var down:Bool = ClientPrefs.data.downScroll;
		var length:Float = note.height / depth;
		if (length <= 0) return;
		var way:Float = down ? -1 : 1;
		var from = away(note, field, distance);
		var until = away(note, field, distance + way * length);
		var dx:Float = until.x - from.x;
		var dy:Float = until.y - from.y;
		// el principio del trozo sin baile: el borde de arriba, o el de abajo en downscroll
		var startY:Float = note.y - distance + (down ? drawn : 0);
		ArrowMods.wx = (from.x + until.x) / 2;
		ArrowMods.wy = startY + (from.y + until.y) / 2 - note.height / 2 - note.y;
		note.scale.y = Math.max(0.001, Math.sqrt(dx * dx + dy * dy) / note.frameHeight);
		note.angle = Math.atan2(dy * way, dx * way) * flixel.math.FlxAngle.TO_DEG - 90;
		note.laidPast = FlxMath.bound(-way * distance / length, 0, 1);
	}

	/** Donde cae, respecto a su flecha, lo que esta a `distance` de ella. */
	function away(note:Note, field:Int, distance:Float):{x:Float, y:Float}
	{
		var lane:Int = note.noteData % 4;
		var d:Float = distance;
		var far:Float = Math.abs(distance);
		var boost:Float = m(field, 'boost');
		if (boost != 0)
		{
			var faster:Float = far * 1.5 / ((far + FlxG.height / 1.2) / FlxG.height) - far;
			d += boost * FlxMath.bound(faster, -600, 600) * (d < 0 ? -1 : 1);
		}
		d *= 1 - 2 * m(field, 'reverse');
		var point = lanePoint(field, lane);
		var head = rotate(field, point.x, point.y);
		var tail = rotate(field, point.x, point.y + d);
		var x:Float = tail.x - head.x;
		var y:Float = tail.y - head.y - distance;
		var time:Float = Conductor.songPosition / 1000;
		var drunk:Float = m(field, 'drunk');
		if (drunk != 0) x += drunk * 52 * (Math.sin(time * 2.2 + lane * 1.1 + far * 0.0085) - Math.sin(time * 2.2 + lane * 1.1));
		var spiral:Float = m(field, 'spiralX');
		if (spiral != 0) x += far * spiral * 0.1 * Math.cos(far * (m(field, 'spiralXPeriod') + 1) * 0.01);
		spiral = m(field, 'spiralY');
		if (spiral != 0) y += far * spiral * 0.1 * Math.sin(far * (m(field, 'spiralYPeriod') + 1) * 0.01) * (ClientPrefs.data.downScroll ? -1 : 1);
		return {x: x * depth * strength, y: distance * depth + y * depth * strength};
	}
}
