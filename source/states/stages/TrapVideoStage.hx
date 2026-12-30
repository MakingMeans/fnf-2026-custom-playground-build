package states.stages;

import objects.Note;
import states.stages.objects.InkSplats;
import states.stages.objects.TrapNotes;
import states.stages.extras.SongExtras;

/**
 * Las canciones de video con **notas malas** entre las suyas (pack Vocaloid V10; W8 y W9, 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md):
 *  - Larping y Looping the Rooms: **notas de tinta** de Bendy (30/12/2026, el; antes, puertas falsas y ecos). No quitan vida: manchan la pantalla, y cinco seguidas matan
 *    (`InkSplats`).
 *  - Static: **notas sin senal**, flechas hechas de estatica de tele.
 *  - Konton Boogie, el video y la version de Project Sekai: las **azules y naranjas** de Mondaylovania (30/12/2026, el; antes, bolas con pinchos). Las
 *    azules no se tocan y las naranjas, que son notas de BF, no se fallan. Todos los fallos quitan el doble.
 * Tocarlas es un fallo (TrapNotes). Los sitios salen del chart (.claude/lineas/mundos/trampas.py): encima de una nota suelta, con su carril libre a
 * +-240 ms, nunca dentro de una rafaga; los de la tinta, con `traps` de tools/song_extras.py. Dibujos y sonidos: tools/build_w8_w9_art.py.
 */
@:access(states.PlayState)
class TrapVideoStage extends VocaloidVideoStage
{
	/** Notas de tinta: ms y carril. */
	static final LARPING:Array<Array<Int>> = [
		[27844, 1], [30836, 0], [31922, 2], [33156, 3], [34008, 1], [34914, 2], [35914, 3], [36648, 3], [37578, 1], [38438, 2], [39500, 0], [40516, 0],
		[41422, 3], [42500, 3], [43297, 3], [45320, 2], [46172, 2], [46930, 2], [47844, 0], [48773, 2], [49484, 3], [50422, 2], [51391, 0], [52203, 3],
		[53117, 1], [53883, 1], [54812, 3], [55578, 2], [69867, 1], [70617, 3], [72758, 1], [73578, 2], [75789, 3], [78797, 0], [79875, 3], [81039, 1],
		[82188, 3], [82977, 3], [83883, 0], [84734, 2], [85828, 3], [86906, 0], [87867, 0], [88828, 2], [89891, 0], [90859, 3], [98586, 0], [99508, 3],
		[100617, 1], [101726, 2], [102844, 1], [103555, 3], [104523, 0], [105516, 2], [106656, 3], [107766, 1], [108890, 3], [111094, 2], [112219, 3],
		[113031, 3], [114062, 0], [115359, 1], [116445, 3], [117328, 2], [118320, 0]
	];
	static final STATIC:Array<Array<Int>> = [
		[11211, 3], [15474, 2], [20553, 0], [25447, 3], [29132, 3], [33184, 2], [39500, 0], [44605, 3], [49632, 0], [53421, 3], [56947, 1], [61158, 1],
		[65868, 2], [70658, 3], [75658, 0], [82816, 3], [87842, 0], [92921, 2], [97947, 3], [102974, 2], [107737, 2], [112158, 2], [115947, 0],
		[121026, 3], [129447, 0], [134553, 3], [140211, 2], [144842, 1], [151342, 0], [157632, 1], [162105, 3], [166053, 2], [179132, 2], [186105, 0],
		[190316, 3], [201263, 0], [206316, 3], [211658, 0], [217316, 3], [221763, 1], [226053, 0], [231526, 3], [235683, 0]
	];
	static final LOOPING:Array<Array<Int>> = [
		[21574, 0], [24506, 3], [25988, 0], [27145, 1], [28426, 3], [29537, 1], [30772, 2], [32176, 1], [33441, 2], [34691, 1], [35941, 0], [38781, 3],
		[39861, 1], [41204, 0], [42500, 0], [44074, 2], [45231, 1], [46543, 1], [48164, 0], [49306, 0], [50463, 3], [51883, 1], [52963, 3], [53951, 1],
		[56389, 0], [57793, 1], [59275, 0], [60432, 3], [62886, 2], [65957, 3], [68951, 3], [71929, 0], [73040, 2], [74491, 3], [75417, 1], [76574, 0],
		[77685, 0], [78966, 0], [80247, 2], [81512, 0], [83256, 3], [86219, 0], [87423, 3], [88765, 0], [89877, 3], [91142, 3], [92253, 3], [93364, 3],
		[94676, 0], [95772, 2], [96867, 0], [98580, 2], [100046, 1], [101528, 0], [102608, 3], [104136, 2], [105231, 1], [108426, 3], [121975, 1],
		[123040, 2], [124491, 3], [125972, 0], [127500, 1], [128904, 3], [130417, 1]
	];
	/** Konton Boogie: lo que quita tocar una azul o fallar una naranja (los 0,25 de Mondaylovania, al doble, como los demas fallos; la barra entera es 2). */
	static inline final KONTON_DAMAGE:Float = 0.5;

	/** Solo en las dos Rooms. */
	var ink:InkSplats;
	static inline final ORANGE:String = 'Orange Bone';
	var trapType:String;
	var trapSound:String;

	override function createPost()
	{
		super.createPost();
		var song:String = Paths.formatToSongPath(PlayState.SONG.song);
		if (song == 'larping-the-rooms' || song == 'looping-the-rooms')
		{
			ink = new InkSplats(play, song == 'larping-the-rooms' ? LARPING : LOOPING);
			return;
		}
		if (song == 'static')
		{
			trapType = 'NoSignal';
			trapSound = 'mech/no_signal';
			TrapNotes.add(play, trapType, 'w8/nosignal', STATIC, 0.6); // el doble que las demas malas (el usuario, 30/12/2026)
		}
		else
		{
			trapType = 'Blue Bone';
			trapSound = 'gorefield/arrow_sansfield';
			TrapNotes.harder(play, 2);
			TrapNotes.turn(play, ORANGE, 'gorefield/notes/types/orange-note', SongExtras.notes(song, 'orange'), KONTON_DAMAGE);
			TrapNotes.add(play, trapType, 'gorefield/notes/types/blue-note', SongExtras.notes(song, 'blue'), KONTON_DAMAGE);
		}
		Paths.sound(trapSound);
	}

	/** Tocar una es `noteMiss` (`hitCausesMiss`) y tambien `goodNoteHit`: aqui solo suena y tiembla. */
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (trapType == null || note.noteType != trapType) return;
		FlxG.sound.play(Paths.sound(trapSound), 0.7);
		camHUD.shake(0.006, 0.18);
	}

	override function noteMiss(note:Note)
	{
		super.noteMiss(note);
		if (ink != null) ink.noteMiss(note);
		if (note != null && note.noteType == ORANGE) FlxG.sound.play(Paths.sound(trapSound), 0.7);
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		super.openSubState(SubState);
		if (ink != null) ink.pause(true);
	}

	override function closeSubState()
	{
		super.closeSubState();
		if (ink != null) ink.pause(false);
	}

	override function destroy()
	{
		if (ink != null) ink.destroy();
		super.destroy();
	}
}
