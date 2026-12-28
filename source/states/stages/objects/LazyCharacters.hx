package states.stages.objects;

import objects.Character;

typedef LazyChange =
{
	var time:Float;
	var target:String;
	var name:String;
}

/**
 * "Change Character" sin precargar (15/12/2026; Trick or Trouble y SteamUnlocked de Bikini Horrors, con 13 y 19
 * personajes). El de Psych crea al empezar la cancion todos los personajes de todos sus "Change Character" y no suelta
 * ninguno: con estas canciones pasaba de 2 GB. `tools/ports/bikini_horrors.py` (`lazy_chars`) los escribe como
 * "Bikini Change Character" (mismos valores), que Psych no precarga, y aqui:
 *  - `LEAD_MS` antes de cada cambio, las imagenes del personaje nuevo se decodifican en otro hilo y suben a la grafica
 *    de una en una (`BackgroundImageLoader`, como Cataclysm);
 *  - en el evento, el "Change Character" de Psych (que ya encuentra las imagenes en la cache) y fuera los personajes
 *    que no vuelven a salir: se destruyen y se liberan sus imagenes.
 * Lo usa BikiniStage si el chart trae el evento.
 */
@:access(states.PlayState)
class LazyCharacters
{
	public static inline final EVENT:String = 'Bikini Change Character';
	/** Cuanto antes de su cambio empieza a cargarse un personaje (en segundo plano). */
	public static var LEAD_MS:Float = 12000;
	/** Los que no vuelven en este rato se sueltan (y se vuelven a cargar `LEAD_MS` antes de volver). */
	public static var KEEP_MS:Float = 20000;

	var play:PlayState;
	var loader:BackgroundImageLoader;
	var schedule:Array<LazyChange> = [];
	var next:Int = 0;
	var imageCache:Map<String, Array<String>> = new Map();
	/** Notas del jugador (sus tiempos, en orden) y la primera que no ha pasado. */
	var noteTimes:Array<Float> = [];
	var noteIndex:Int = 0;
	/** Personajes creados (los del principio y los de cada cambio) que siguen vivos. */
	var known:Array<Character> = [];

	/** null si el chart no trae ningun "Bikini Change Character". */
	public static function create(play:PlayState):LazyCharacters
	{
		var list:Array<LazyChange> = [];
		for (section in PlayState.SONG.events)
		{
			var time:Float = section[0];
			var events:Array<Dynamic> = section[1];
			for (e in events)
				if (e[0] == EVENT) list.push({time: time, target: Std.string(e[1]), name: Std.string(e[2])});
		}
		if (list.length == 0) return null;
		list.sort(function(a, b) return a.time < b.time ? -1 : (a.time > b.time ? 1 : 0));
		return new LazyCharacters(play, list);
	}

	/** Con una lista hecha a mano (cambios que no vienen en el chart: CrossedOutStage los lanza en sus pasos). */
	public static function fromList(play:PlayState, list:Array<LazyChange>):LazyCharacters
	{
		list.sort(function(a, b) return a.time < b.time ? -1 : (a.time > b.time ? 1 : 0));
		return new LazyCharacters(play, list);
	}

	function new(play:PlayState, schedule:Array<LazyChange>)
	{
		this.play = play;
		this.schedule = schedule;
		loader = new BackgroundImageLoader();
		for (char in [play.boyfriend, play.dad, play.gf]) if (char != null) known.push(char);
		for (note in play.unspawnNotes) if (note.mustPress && !note.ignoreNote) noteTimes.push(note.strumTime);
		noteTimes.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
	}

	/** Imagenes (claves de Paths.image) del JSON del personaje. */
	public function imagesOf(name:String):Array<String>
	{
		var cached:Array<String> = imageCache.get(name);
		if (cached != null) return cached;
		var keys:Array<String> = [];
		var text:String = Paths.getTextFromFile('characters/$name.json');
		var json:Dynamic = text == null ? null : try haxe.Json.parse(text) catch (e:Dynamic) null;
		if (json != null && json.image != null)
			for (key in Std.string(json.image).split(','))
				if (key.trim().length > 0) keys.push(key.trim());
		imageCache.set(name, keys);
		return keys;
	}

	/**
	 * Cada fotograma: pide las del proximo cambio cuando toca y sube a la grafica lo ya decodificado, pero solo en un
	 * hueco sin notas del jugador (subir una imagen grande para el juego un fotograma), salvo que el cambio este encima.
	 */
	public function update()
	{
		var pos:Float = Conductor.songPosition;
		while (next < schedule.length && schedule[next].time - LEAD_MS <= pos)
		{
			var change:LazyChange = schedule[next++];
			if (change.time >= pos - 500) loader.request(imagesOf(change.name)); // empezando a mitad: lo pasado no
		}
		if (quiet(pos) || urgent(pos)) loader.update();
	}

	/** Ninguna nota del jugador entre 150 ms antes y 400 ms despues. */
	function quiet(pos:Float):Bool
	{
		while (noteIndex < noteTimes.length && noteTimes[noteIndex] < pos - 150) noteIndex++;
		return noteIndex >= noteTimes.length || noteTimes[noteIndex] > pos + 400;
	}

	/** Algun cambio ya pedido queda a menos de 1,5 s. */
	function urgent(pos:Float):Bool
	{
		for (i in 0...next)
			if (schedule[i].time > pos && schedule[i].time - pos < 1500) return true;
		return false;
	}

	/** Empezando a mitad: las imagenes de los cambios de esos segundos (ms), ya, antes de que suene la cancion. */
	public function preload(from:Float, to:Float)
	{
		for (change in schedule) if (change.time >= from && change.time <= to) loader.ensure(imagesOf(change.name));
	}

	/** El evento: imagenes ya (con paron si no llegaron a tiempo), el "Change Character" de Psych y limpieza. */
	public function change(target:String, name:String, strumTime:Float)
	{
		if (play.replaying) // empezando a mitad: si otro cambio lo quita antes de llegar, no hace falta ni cargarlo
			for (later in schedule)
				if (later.target == target && later.time > strumTime + 1 && later.time <= strumTime + play.replayAge) return;
		loader.ensure(imagesOf(name));
		play.triggerEvent('Change Character', target, name, strumTime);
		release(strumTime);
	}

	/** Destruye los personajes que no estan ni vuelven en `KEEP_MS` y libera sus imagenes. */
	function release(now:Float)
	{
		var current:Array<Character> = [play.boyfriend, play.dad, play.gf];
		for (char in current) if (char != null && !known.contains(char)) known.push(char);
		var needed:Map<String, Bool> = new Map();
		for (change in schedule)
			// Tambien los de este mismo instante: si BF y el rival cambian a la vez, al cambiar BF el nuevo rival aun no esta puesto y se
			// soltaba para volver a leerlo en el acto (Crossed Out Nightmare, paso 1786: 1,3 s parado; 28/12/2026).
			if (change.time > now - 500 && change.time <= now + KEEP_MS) needed.set(change.name, true);
		var keep:Map<String, Bool> = new Map();
		for (char in current)
			if (char != null) for (key in imagesOf(char.curCharacter)) keep.set(key, true);
		for (name in needed.keys())
			for (key in imagesOf(name)) keep.set(key, true);

		var freed:Array<String> = [];
		for (char in known.copy())
		{
			if (current.contains(char) || needed.exists(char.curCharacter)) continue;
			known.remove(char);
			for (map in [play.boyfriendMap, play.dadMap, play.gfMap])
				if (map.get(char.curCharacter) == char) map.remove(char.curCharacter);
			for (key in imagesOf(char.curCharacter)) if (!keep.exists(key) && !freed.contains(key)) freed.push(key);
			for (group in [play.boyfriendGroup, play.dadGroup, play.gfGroup])
				if (group.members.contains(char)) group.remove(char, true);
			FlxTween.cancelTweensOf(char);
			char.destroy();
		}
		if (freed.length > 0) loader.free(freed);
	}
	public function destroy()
	{
		if (loader != null) loader.destroy();
		loader = null;
	}
}
