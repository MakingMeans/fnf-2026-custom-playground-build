package states.stages;

import objects.Note;
import states.stages.objects.TrapNotes;

/**
 * Las canciones de video con **notas malas** entre las suyas (pack Vocaloid V10; W8 y W9, 23/12/2026; docs/PLAN_W4_EN_ADELANTE.md):
 *  - Larping the Rooms: **puertas falsas**, con algo mirando desde dentro.
 *  - Static: **notas sin senal**, flechas hechas de estatica de tele.
 *  - Looping the Rooms: **ecos**. Algunas notas dejan detras, en su mismo carril y un pulso despues, una copia palida de si mismas.
 *  - Konton Boogie, el video y la version de Project Sekai: **bolas con pinchos**, los del pelo de su protagonista.
 * Tocarlas es un fallo (TrapNotes). Los sitios salen del chart (.claude/lineas/mundos/trampas.py): encima de una nota suelta, con su carril libre a
 * +-240 ms, nunca dentro de una rafaga. Dibujos y sonidos: tools/build_w8_w9_art.py.
 */
@:access(states.PlayState)
class TrapVideoStage extends VocaloidVideoStage
{
	static final LARPING:Array<Array<Int>> = [
		[27844, 1], [30836, 0], [33156, 3], [34914, 0], [36992, 2], [39500, 0], [41523, 1], [45320, 2], [47305, 3], [49164, 3], [51078, 0], [53117, 1],
		[55352, 2], [69867, 1], [72758, 3], [75789, 2], [78797, 0], [81430, 3], [83531, 2], [85828, 3], [88062, 2], [90859, 3], [98586, 0], [100617, 1],
		[102437, 3], [104781, 3], [107406, 2], [109625, 3], [111641, 2], [114250, 0], [116445, 3], [118719, 2]
	];
	static final STATIC:Array<Array<Int>> = [
		[11211, 3], [15474, 2], [20553, 0], [25447, 3], [29132, 3], [33184, 2], [39500, 0], [44605, 3], [49632, 0], [53421, 3], [56947, 1], [61158, 1],
		[65868, 2], [70658, 3], [75658, 0], [82816, 3], [87842, 0], [92921, 2], [97947, 3], [102974, 2], [107737, 2], [112158, 2], [115947, 0],
		[121026, 3], [129447, 0], [134553, 3], [140211, 2], [144842, 1], [151342, 0], [157632, 1], [162105, 3], [166053, 2], [179132, 2], [186105, 0],
		[190316, 3], [201263, 0], [206316, 3], [211658, 0], [217316, 3], [221763, 1], [226053, 0], [231526, 3], [235683, 0]
	];
	/** ms de la nota que lo deja, ms del eco y carril. */
	static final ECHOES:Array<Array<Int>> = [
		[21574, 21944, 3], [24367, 24738, 1], [27145, 27515, 0], [30201, 30571, 1], [33009, 33380, 2], [35941, 36312, 3], [38920, 39290, 0],
		[42330, 42701, 2], [45231, 45509, 2], [49306, 49676, 1], [53765, 54228, 2], [56867, 57238, 3], [59707, 60170, 0], [62315, 62685, 2],
		[65957, 66327, 2], [68796, 69167, 1], [71929, 72299, 1], [74676, 74954, 2], [77870, 78241, 3], [80972, 81343, 0], [83410, 83781, 2],
		[86481, 86852, 0], [89707, 90077, 1], [92253, 92623, 0], [94676, 95046, 1], [98580, 98951, 3], [101373, 101744, 3], [104691, 105062, 1],
		[108765, 109136, 0], [121975, 122438, 2], [125062, 125432, 0], [128009, 128380, 2], [130818, 131281, 0]
	];
	static final KONTON:Array<Array<Int>> = [
		[6711, 0], [9408, 3], [12000, 2], [14303, 0], [17013, 2], [20039, 0], [31237, 3], [34066, 2], [36895, 0], [39316, 1], [42329, 3], [45263, 2],
		[48671, 0], [51500, 3], [54658, 2], [57500, 3], [61250, 1], [64789, 3], [67237, 0], [70487, 3], [73250, 3], [75671, 2], [78750, 1], [91921, 0],
		[94421, 2], [97224, 3], [100447, 0], [102961, 3], [106737, 2], [109237, 3], [112434, 1], [116461, 3], [118882, 1], [122211, 3], [125039, 1],
		[127579, 0], [130461, 1]
	];
	static final KONTON_SEKAI:Array<Array<Int>> = [
		[7079, 0], [9776, 3], [11921, 1], [14671, 0], [17079, 1], [20145, 3], [26526, 0], [29013, 1], [31579, 2], [34487, 3], [37132, 1], [39382, 0],
		[41829, 0], [44882, 3], [47829, 3], [50500, 1], [52908, 3], [55908, 0], [58605, 3], [60803, 0], [63158, 1], [65776, 3], [68211, 0], [70961, 2],
		[73711, 3], [76763, 1], [79276, 2], [82395, 3], [85316, 1], [87500, 3], [90474, 0], [93474, 1], [96079, 0], [98618, 3], [101566, 2], [104224, 0],
		[106789, 3]
	];
	static inline final ECHO:String = 'Echo';

	var traps:Array<Note>;
	var trapType:String;
	var trapSound:String;

	override function createPost()
	{
		super.createPost();
		var list:Array<Array<Int>>;
		var image:String;
		switch (Paths.formatToSongPath(PlayState.SONG.song))
		{
			case 'larping-the-rooms':
				list = LARPING;
				trapType = 'Door';
				image = 'w8/door';
				trapSound = 'w8/door';
			case 'static':
				list = STATIC;
				trapType = 'NoSignal';
				image = 'w8/nosignal';
				trapSound = 'w8/nosignal';
			case 'looping-the-rooms':
				list = [for (data in ECHOES) [data[1], data[2]]];
				trapType = ECHO;
				image = 'w9/echo';
				trapSound = 'w9/echo';
			case song:
				list = song == 'konton-boogie-sekai' ? KONTON_SEKAI : KONTON;
				trapType = 'Spike';
				image = 'w9/spike';
				trapSound = 'w9/spike';
		}
		Paths.sound(trapSound);
		traps = TrapNotes.add(play, trapType, image, list);
	}

	/** Tocar una es `noteMiss` (`hitCausesMiss`) y tambien `goodNoteHit`: aqui solo suena y tiembla. */
	override function goodNoteHit(note:Note)
	{
		super.goodNoteHit(note);
		if (note.noteType != trapType) return;
		FlxG.sound.play(Paths.sound(trapSound), 0.7);
		camHUD.shake(0.006, 0.18);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (trapType != ECHO || traps == null) return;
		// los ecos van y vienen, para que no se confundan con una nota de verdad
		var alpha:Float = 0.72 + 0.2 * Math.sin(Conductor.songPosition / 1000 * Math.PI * 2 * 1.35);
		for (note in traps) if (note.exists) note.multAlpha = alpha;
	}
}
