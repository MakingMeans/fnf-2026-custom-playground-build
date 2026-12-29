package states.stages.objects;

import objects.Character;

typedef ExtraSingerNote =
{
	var time:Float;
	var data:Int;
	var length:Float;
	var type:String;
}

typedef ExtraSinger =
{
	var char:Character;
	var notes:Array<ExtraSingerNote>;
	var next:Int;
	var holdUntil:Float;
	var suffix:String;
	var dance:Bool;
	/** Largas en marcha y cuando toca su siguiente trozo (`repeats`). */
	@:optional var holds:Array<{note:ExtraSingerNote, next:Float}>;
}

/**
 * Personajes que cantan las notas de una fila de flechas que no se ve (17/11/2026). En Codename una cancion puede
 * tener mas de dos "strumlines" (Undyne en Cornered, los angeles de Cataclysm, los fantasmas de Dustin'...); Psych
 * solo tiene dos, asi que el conversor (tools/ports/codename.py) saca esas notas a `data/<cancion>/extra-singers.json`
 * con la forma `{"<nombre>": [[ms, direccion 0-3, duracion ms, "tipo"], ...]}` y el escenario las reproduce aqui.
 *
 * Uso (en el escenario): `singers = new ExtraSingers(); singers.add(personaje, ExtraSingers.load(songName).get('undyne'));`
 * y llamar a `singers.update()` en update y a `singers.beatHit(curBeat)` en beatHit. El personaje tiene que ser
 * `isPlayer = false` (vuelve solo al idle al acabar la nota, como el rival). Si es la GF de PlayState, `dance = false`
 * (ya la mueve characterBopper).
 */
class ExtraSingers
{
	public static final SING_ANIMS:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];

	public var singers:Array<ExtraSinger> = [];
	/**
	 * Personajes cuya animacion especial no cortan las notas (LOCK de "Play Animation" de Codename). Sin ponerlo, ninguna
	 * nota corta una animacion especial; puesto, las que no son LOCK si se cortan, como en Codename (18/12/2026).
	 */
	public var isLocked:Character->Bool = null;
	/**
	 * Quien vuelve a empezar su animacion en cada trozo (un paso) de una nota larga, como hace Codename con todos los que cantan y Psych con BF y el
	 * rival. Sin ponerlo, nadie: el golpe de Mattpants (Rempalago) se quedaba en su ultimo dibujo, sin el rayo (29/12/2026).
	 */
	public var repeats:Character->Bool = null;

	public function new() {}

	/** Las notas de cada cantante extra de la cancion (vacio si no hay archivo). */
	public static function load(songPath:String):Map<String, Array<ExtraSingerNote>>
	{
		var out:Map<String, Array<ExtraSingerNote>> = new Map<String, Array<ExtraSingerNote>>();
		var path:String = 'data/$songPath/extra-singers.json';
		if (!Paths.fileExists(path, openfl.utils.AssetType.TEXT)) return out;
		var json:Dynamic = haxe.Json.parse(Paths.getTextFromFile(path));
		for (name in Reflect.fields(json))
		{
			var list:Array<ExtraSingerNote> = [];
			var raw:Array<Dynamic> = Reflect.field(json, name);
			for (note in raw)
			{
				var arr:Array<Dynamic> = note;
				list.push({time: arr[0], data: Std.int(arr[1]), length: arr.length > 2 && arr[2] != null ? arr[2] : 0,
					type: arr.length > 3 && arr[3] != null ? Std.string(arr[3]) : ''});
			}
			list.sort(function(a, b) return a.time < b.time ? -1 : (a.time > b.time ? 1 : 0));
			out.set(name, list);
		}
		return out;
	}

	public function add(char:Character, notes:Array<ExtraSingerNote>, suffix:String = '', dance:Bool = true):ExtraSinger
	{
		var singer:ExtraSinger = {char: char, notes: notes != null ? notes : [], next: 0, holdUntil: -1, suffix: suffix, dance: dance};
		// si se empieza a mitad de cancion (practica, reintento con salto), no cantar todo lo anterior de golpe
		while (singer.next < singer.notes.length && singer.notes[singer.next].time < Conductor.songPosition - 100)
			singer.next++;
		singers.push(singer);
		return singer;
	}

	public function update()
	{
		var pos:Float = Conductor.songPosition;
		for (singer in singers)
		{
			var char:Character = singer.char;
			if (char == null || !char.exists) continue;
			while (singer.next < singer.notes.length && singer.notes[singer.next].time <= pos)
			{
				var note:ExtraSingerNote = singer.notes[singer.next++];
				if (note.type == 'No Animation' || !sing(singer, note)) continue;
				singer.holdUntil = Math.max(singer.holdUntil, note.time + note.length);
				if (note.length <= Conductor.stepCrochet || repeats == null || !repeats(char)) continue;
				if (singer.holds == null) singer.holds = [];
				singer.holds.push({note: note, next: note.time + Conductor.stepCrochet});
			}
			if (singer.holds != null) repeatHolds(singer, pos);
			// durante una nota larga no vuelve al idle (como el rival: PlayState le pone holdTimer = 0 en cada trozo)
			if (pos < singer.holdUntil && char.getAnimationName().startsWith('sing')) char.holdTimer = 0;
		}
	}

	/** Su animacion de esa nota, desde el principio. False si no la tiene o si otra (LOCK) manda. */
	function sing(singer:ExtraSinger, note:ExtraSingerNote):Bool
	{
		var char:Character = singer.char;
		var base:String = SING_ANIMS[note.data % 4];
		var anim:String = base + singer.suffix + (note.type == 'Alt Animation' ? '-alt' : '');
		if (!char.hasAnimation(anim)) anim = base + singer.suffix;
		if (!char.hasAnimation(anim)) anim = base;
		if (!char.hasAnimation(anim) || (char.specialAnim && (isLocked == null || isLocked(char)))) return false;
		char.playAnim(anim, true);
		char.holdTimer = 0;
		return true;
	}

	/** Los trozos de las largas en marcha (en Codename, uno por paso mientras queden mas de 10 ms). */
	function repeatHolds(singer:ExtraSinger, pos:Float)
	{
		var i:Int = singer.holds.length;
		while (--i >= 0)
		{
			var hold = singer.holds[i];
			var end:Float = hold.note.time + hold.note.length - 10;
			var due:Bool = false;
			while (hold.next <= pos && hold.next < end)
			{
				due = true;
				hold.next += Conductor.stepCrochet;
			}
			if (due) sing(singer, hold.note);
			if (hold.next >= end) singer.holds.splice(i, 1);
		}
	}

	public function beatHit(beat:Int)
	{
		for (singer in singers)
		{
			var char:Character = singer.char;
			if (!singer.dance || char == null || !char.exists) continue;
			if (beat % char.danceEveryNumBeats == 0 && !char.getAnimationName().startsWith('sing') && !char.stunned)
				char.dance();
		}
	}
}
