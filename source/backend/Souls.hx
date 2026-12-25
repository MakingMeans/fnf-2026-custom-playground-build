package backend;

import objects.UndertaleUI;
import states.CodesState;

/**
 * Las seis almas humanas que Raymond ya tenia (el usuario, 25/12/2026, docs/HISTORIA.md): seis personas que abrieron el juego antes que el jugador, cada una
 * con el color de una de las almas de Undertale. Aguantaron y acabaron cediendo; la roja, la del jugador, no. Ella las ensena al volver tras Killbind
 * (states/RaymondState, 'after') y cada una dejo una nota donde cedio: son las seis notas con codigo del mapa (data/codes.json, `soul` y `text`), que se
 * abren al ganarlas y se releen en KEY ITEMS (substates/SoulNoteSubState).
 *
 * Con la carta JOKER se vuelve a ellas (docs/specs/souls.md): SOUL en el menu previo de su nodo es la misma cancion con flechas negras (BlackNotes) y, si
 * se fallan pocas, el alma contesta que hacer. No se libera: sigue siendo de Raymond. Partida: `soulsHeard`, los ids de las que han contestado.
 */
class Souls
{
	public static inline final PLAYER_COLOR:FlxColor = 0xFFFF0000;

	/** Por orden: cada una llego mas lejos que la anterior. */
	public static final ALL:Array<{id:String, color:FlxColor}> = [
		{id: 'patience', color: 0xFF42FCFF},
		{id: 'kindness', color: 0xFF00C000},
		{id: 'integrity', color: 0xFF003CFF},
		{id: 'perseverance', color: 0xFFD535D9},
		{id: 'bravery', color: 0xFFFCA600},
		{id: 'justice', color: 0xFFFFFF00}
	];

	public static function color(id:String):FlxColor
	{
		var soul = Lambda.find(ALL, soul -> soul.id == id);
		return soul == null ? PLAYER_COLOR : soul.color;
	}

	/** El alma de ese color (el corazon de los cuadros, tenido entero). */
	public static function heart(color:FlxColor, scale:Float):FlxSprite
	{
		var spr:FlxSprite = UndertaleUI.heart(scale);
		spr.setColorTransform(0, 0, 0, 1, color.red, color.green, color.blue);
		return spr;
	}

	/** La nota que lleva ese codigo, o null si no es de un alma. */
	public static function note(code:String):SoulNote
	{
		for (entry in CodesState.loadCodes()) if (entry.soul != null && entry.code == CodesState.normalize(code)) return {code: entry.code, soul: entry.soul, text: entry.text, says: entry.says};
		return null;
	}

	/** Las que se tienen, en el orden de ALL. */
	public static function found():Array<SoulNote>
	{
		var mine:Array<SoulNote> = [for (code in CodesState.notes()) note(code)].filter(note -> note != null);
		return [for (soul in ALL) for (note in mine) if (note.soul == soul.id) note];
	}

	// ------------------------------------------------------------------ SOUL
	/** La nota del alma a la que se puede llamar en ese nodo: con su nota encontrada y el interruptor negro pulsado. */
	public static function at(node:backend.OverworldData.OverworldNodeFile):SoulNote
	{
		if (node == null || node.note == null || node.note.length < 1 || !Cards.has('black') || !CodesState.notes().contains(CodesState.normalize(node.note))) return null;
		return note(node.note);
	}

	static function heardList():Array<String>
	{
		var saved:Dynamic = FlxG.save.data.soulsHeard;
		return saved != null && Std.isOfType(saved, Array) ? (saved : Array<String>) : [];
	}

	/** Si ese alma ya ha contestado. */
	public static inline function heard(id:String):Bool
		return heardList().contains(id);

	/** Si han contestado las seis: Raymond se entera en la ultima charla. */
	public static function heardAll():Bool
		return !Lambda.exists(ALL, soul -> !heard(soul.id));

	/** El alma con la que se acaba de jugar: al volver al mapa contesta, o no (substates/SoulTalkSubState). */
	public static var calling:String = null;

	/** Se ha superado la cancion jugando SOUL. */
	public static function songWon(id:String)
	{
		calling = id;
		if (!BlackNotes.connected() || heard(id)) return;
		FlxG.save.data.soulsHeard = heardList().concat([id]);
		FlxG.save.flush();
	}
}

typedef SoulNote =
{
	var code:String;
	var soul:String;
	var text:String;
	/** Lo que contesta al hablar con ella, una frase por renglon. */
	var says:String;
}
