package substates;

import backend.DanmakuData;
import backend.GameLines;
import backend.OverworldData;
import backend.Raymond;
import flixel.text.FlxText;
import objects.HakureiStyle;

/**
 * Raymond ofrece saltarse el danmaku de un castillo (el usuario, 29/12/2026; docs/specs/danmaku.md, «Pagar por saltárselo»): sale sola al perderlo por quinta vez
 * y, desde entonces, en la opcion «Pay 800 EXP & Move On» del game over. Es la misma pieza con la que se mete en otras pantallas, con su pregunta detras.
 * A quien aun no la conoce le habla sin nombre ni cara. No cobra ni apunta nada: solo dice si se ha pagado (`answered`).
 */
class DanmakuOffer extends RaymondInterrupt
{
	static inline final KEY:String = 'danmaku_offer';
	// las frases de data/game_lines.json, por orden
	static inline final HELLO:Int = 0; // dos
	static inline final AGAIN:Int = 2;
	static inline final PAY:Int = 3;
	static inline final NO:Int = 4;
	static inline final PURSE:Int = 5;
	static inline final PAID:Int = 6;
	static inline final POOR:Int = 7;
	static inline final REFUSED:Int = 8;

	static inline final OPTION_X:Float = 118;
	static inline final OPTION_Y:Float = 330;

	var answered:Bool->Void;
	var holes:Map<String, String>;
	var asking:Bool = false;
	var asked:Bool = false;
	var paid:Bool = false;
	var picked:Int = 1;
	/** Las dos respuestas, cada una en blanco y en rosa, y la EXP que se tiene. */
	var dim:Array<FlxText> = [];
	var lit:Array<FlxText> = [];
	var purse:FlxText;
	#if debug var testTime:Float = 0; #end

	/** `losses`: las veces que se ha perdido. `first`: sale sola, con el discurso entero. */
	public function new(losses:Int, first:Bool, camera:FlxCamera, answered:Bool->Void)
	{
		holes = ['PRICE' => '${DanmakuData.SKIP_PRICE}', 'HAVE' => '${OverworldData.getXP()}', 'LOSSES' => '$losses'];
		super([for (i in (first ? [HELLO, HELLO + 1] : [AGAIN])) line(i, i == HELLO ? 'smug' : 'happy')], camera, () -> answered(paid));
		this.answered = answered;
	}

	function line(i:Int, face:String):RaymondLine
		return {face: face, text: GameLines.at(KEY, i, holes), tone: '', act: ''};

	override function create()
	{
		super.create();
		if (Raymond.phase < Raymond.DONE)
		{
			talk.hideName();
			her.visible = false;
		}
		add(purse = HakureiStyle.text(OPTION_X, OPTION_Y - 46, 0, GameLines.at(KEY, PURSE, holes), 26, HakureiStyle.LIGHT));
		purse.visible = false;
		for (i in 0...2)
			for (list in [dim, lit])
			{
				var text:FlxText = HakureiStyle.text(OPTION_X, OPTION_Y + i * 58, 0, GameLines.at(KEY, i == 0 ? PAY : NO, holes), 44, list == lit ? HakureiStyle.PINK : FlxColor.WHITE);
				text.visible = false;
				list.push(text);
				add(text);
			}
	}

	function light()
	{
		purse.visible = asking;
		for (i in 0...2)
		{
			lit[i].visible = asking && i == picked;
			dim[i].visible = asking && i != picked;
			dim[i].alpha = 0.6;
		}
	}

	override function update(elapsed:Float)
	{
		#if debug
		// -dm-offer <pay|no>: contesta sola, para verla entera sin teclas
		var at:Int = Sys.args().indexOf('-dm-offer');
		if (at > -1)
		{
			testTime += elapsed;
			if (testTime > 4 && talk.visible)
			{
				testTime = 0;
				if (asking) answer(Sys.args()[at + 1] == 'pay' ? 0 : 1);
				else if (!leaving) next();
			}
		}
		#end
		if (!asking)
		{
			super.update(elapsed);
			return;
		}
		// la pregunta: lo mismo que la clase madre, sin pasar de frase
		her.x = FlxMath.lerp(RaymondInterrupt.FACE_AT - faceX, her.x, Math.exp(-elapsed * 12));
		talk.update(elapsed);
		if (controls.UI_UP_P || controls.UI_DOWN_P || controls.UI_LEFT_P || controls.UI_RIGHT_P)
		{
			picked = 1 - picked;
			FlxG.sound.play(Paths.sound('touhou/menu_select'));
			light();
		}
		if (controls.BACK) answer(1);
		else if (controls.ACCEPT)
		{
			if (!talk.finished) talk.finish();
			else answer(picked);
		}
	}

	override function next()
	{
		if (lines.length > 0 || asked)
		{
			super.next();
			return;
		}
		asking = asked = true;
		FlxTween.tween(shade, {alpha: 0.92}, 0.2); // las letras del game over quedan justo detras de las respuestas
		talk.arrow = false;
		light();
	}

	function answer(which:Int)
	{
		asking = false;
		light();
		paid = which == 0 && OverworldData.getXP() >= DanmakuData.SKIP_PRICE;
		FlxG.sound.play(Paths.sound(paid ? 'shops/femme/coins' : 'touhou/menu_cancel'));
		talk.arrow = true;
		lines = [paid ? line(PAID, 'grin') : which == 0 ? line(POOR, 'innocent') : line(REFUSED, 'mocking')];
		super.next();
	}
}
