package states.stages.objects;

import backend.ArrowMods;
import backend.Cards;
import objects.Note;

/**
 * El movimiento de flechas de Unbeatable (Mario's Madness V2, `source/modchart/Modcharts.hx`, caso "unbeatable"; 24/12/2026): la tabla del mod, paso a
 * paso y con sus mismos valores, escrita con los modificadores por fila de ArrowMods. Fila 0, el jugador; 1, el rival; sin decir nada, las dos.
 */
class UnbeatableMods
{
	/** Desde aqui, las tuyas grandes y a media pantalla, y la de arriba llega del otro lado (las dos ultimas notas). */
	static inline final LAST:Float = 6228;

	public static function build(play:PlayState):ArrowMods
	{
		var m:ArrowMods = new ArrowMods(play);

		// el tramo sin fallos: las del rival se apagan y las tuyas van al centro
		m.easeLine(1344, 1352, 'alpha', 1, 'quadInOut', 1);
		m.easeLine(1360, 1376, 'center', 1, 'cubeInOut', 0);
		back(m, 1696);
		alone(m, 2896);
		back(m, 3152);
		m.easeLine(3968, 3984, 'alpha', 1, 'quadInOut', 1);
		m.easeLine(3976, 3992, 'center', 1, 'cubeInOut', 0);
		back(m, 4736);
		alone(m, 4815); // nivel 4

		// antes de la mezcla final: las tuyas ondulan y las del rival salen como fantasmas a los lados
		m.easeLine(5582, 5586, 'center', 1, 'bounceOut');
		m.easeLine(5712, 5840, 'wave', 1, 'quadInOut');
		m.easeLine(5712, 5840, 'flip', -1, 'quadInOut', 1);
		m.easeLine(5712, 5840, 'lane1X', -230, 'quadInOut', 1);
		m.easeLine(5712, 5840, 'lane2X', 230, 'quadInOut', 1);
		m.easeLine(5712, 5840, 'alpha', 0.5, 'quadInOut', 1);
		m.easeLine(5712, 5840, 'sudden', 1, 'quadInOut', 1);
		for (step in [5776, 5792, 5808, 5816, 5824, 5832, 5834, 5836, 5838])
		{
			m.setLine(step, 'punch', 0.125);
			m.easeLine(step, step + 8, 'punch', 0, 'quadOut');
		}

		// la mezcla final: botan con el ritmo y dan un tironcito cada cuatro pasos, la fila que esta en el centro
		m.easeLine(5840, 5844, 'wave', 0.25, 'quadInOut');
		m.easeLine(5840, 5844, 'kick', 0.5, 'quadInOut');
		var step:Int = 5840;
		while (step < 5964)
		{
			tug(m, step, 0);
			step += 4;
		}
		// se cambian los papeles: las tuyas a los lados y las del rival, en el centro
		m.easeLine(5964, 5968, 'lane1X', 0, 'bounceOut', 1);
		m.easeLine(5964, 5968, 'lane2X', 0, 'bounceOut', 1);
		m.easeLine(5964, 5968, 'lane1X', -230, 'bounceOut', 0);
		m.easeLine(5964, 5968, 'lane2X', 230, 'bounceOut', 0);
		m.easeLine(5964, 5968, 'flip', -1, 'bounceOut', 0);
		m.easeLine(5964, 5968, 'flip', 0, 'bounceOut', 1);
		step = 5968;
		while (step < 6096)
		{
			tug(m, step, 1);
			step += 4;
		}
		// solo el rival
		m.easeLine(6096, 6104, 'alpha', 1, 'quadOut', 0);
		m.easeLine(6096, 6104, 'alpha', 0, 'quadOut', 1);
		m.easeLine(6096, 6104, 'sudden', 0, 'quadOut', 1);
		m.easeLine(6096, 6104, 'kick', 0, 'quadOut');
		m.easeLine(6224, LAST, 'alpha', 1, 'quadOut', 1);

		// las dos ultimas notas: grandes, a media pantalla y solo izquierda y arriba
		m.setLine(LAST, 'grow', 0.625, 0);
		m.setLine(LAST, 'wave', 0);
		m.setLine(LAST, 'alpha', 0, 0);
		for (lane in 0...4) m.setLine(LAST, 'alpha$lane', 1, 0);
		for (mod in ['lane1X', 'lane2X', 'flip']) m.setLine(LAST, mod, 0, 0);
		for (mod in ['middleY', 'split']) m.setLine(LAST, mod, 1, 0);
		for (lane in [0, 2])
		{
			m.easeLine(6248, 6254, 'alpha$lane', 0, 'quadOut', 0);
			m.easeLine(6272, 6280, 'alpha$lane', 1, 'quadOut', 0);
		}
		m.start();
		if (!Cards.on('purple')) lastNotes(play);
		return m;
	}

	static function back(m:ArrowMods, step:Float)
	{
		m.setLine(step, 'center', 0);
		m.setLine(step, 'alpha', 0);
	}

	static function alone(m:ArrowMods, step:Float)
	{
		m.setLine(step, 'center', 1);
		m.setLine(step, 'alpha', 1, 1);
	}

	static function tug(m:ArrowMods, step:Float, who:Int)
	{
		m.setLine(step, 'flip', -0.125, who);
		m.easeLine(step, step + 4, 'flip', 0, 'quartOut', who);
	}

	/** Las dos ultimas notas, del tamano de sus flechas; la larga de arriba, del reves porque llega del otro lado. */
	static function lastNotes(play:PlayState)
	{
		for (note in play.unspawnNotes)
		{
			if (!note.mustPress || Conductor.getStep(note.strumTime) < LAST) continue;
			note.scale.x *= 1.625;
			if (!note.isSustainNote) note.scale.y *= 1.625;
			else if (note.noteData % 4 > 1)
			{
				note.flipY = !note.flipY;
				note.correctionOffset = ClientPrefs.data.downScroll ? note.parent.height / 2 : 0;
			}
		}
	}
}
