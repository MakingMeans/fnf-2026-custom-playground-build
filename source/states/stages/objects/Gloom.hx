package states.stages.objects;

import openfl.filters.BitmapFilter;
import openfl.filters.ColorMatrixFilter;

/**
 * Tramos en penumbra (24/12/2026, pedido por el para Crucify): la luz parpadea y se va, se apagan los colores y los bordes se cierran al pulso.
 * Va todo en la camara del juego y en otra entre esa y el HUD, asi que nunca tapa las flechas ni las notas.
 *  - `level`: de 0 (normal) a 1 (a oscuras), para lo que quiera mover el escenario.
 *  - Con la carta o el bloque verde no sale (`PlayState.distractionsHidden`), y sin destellos no parpadea.
 */
@:access(states.PlayState)
class Gloom
{
	static inline final IN:Float = 0.7;
	static inline final OUT:Float = 1.1;
	/** El color que queda y la luz que queda. */
	static inline final COLOR:Float = 0.18;
	static inline final LIGHT:Float = 0.62;

	public var level(default, null):Float = 0;

	var play:PlayState;
	/** En segundos: desde, hasta. */
	var parts:Array<Array<Float>>;
	var cam:FlxCamera;
	var edges:PulseVignette;
	var gray:ColorMatrixFilter;
	var filters:Array<BitmapFilter>;
	var usual:Array<BitmapFilter>;
	var on:Bool = false;
	var beat:Int = -1;
	var flicker:Float = 1;

	/** `put`: coloca la camara nueva entre la del juego y el HUD (`insertCamera` del escenario). */
	public function new(play:PlayState, parts:Array<Array<Float>>, put:FlxCamera->Void)
	{
		this.play = play;
		this.parts = parts;
		cam = new FlxCamera();
		cam.bgColor = FlxColor.TRANSPARENT;
		put(cam);
		edges = new PulseVignette(cam);
		edges.cold = 0xFF000000;
		edges.hot = 0xFF2A0008;
		play.add(edges);
		if (ClientPrefs.data.shaders) gray = new ColorMatrixFilter(matrix(0, 1));
	}

	public function update(elapsed:Float)
	{
		if (play.paused) return;
		var pos:Float = Conductor.songPosition / 1000;
		var goal:Float = 0;
		if (!play.isDead && !play.distractionsHidden())
			for (part in parts)
				if (pos >= part[0] && pos < part[1])
				{
					goal = Math.min(1, (pos - part[0]) / IN);
					flicker = goal < 1 && ClientPrefs.data.flashing && Std.int(pos * 14) % 3 == 0 ? 0.35 : 1; // la bombilla que se funde
				}
		level = goal > 0 ? goal * flicker : Math.max(0, level - elapsed / OUT);
		edges.restAlpha = level * 0.85;
		if (level > 0 && play.curBeat != beat)
		{
			beat = play.curBeat;
			if (beat % 2 == 0) edges.pulse(level * 0.9);
		}
		edges.tick(elapsed);
		colors();
	}

	function colors()
	{
		if (gray == null) return;
		if ((level > 0.01) != on)
		{
			on = !on;
			var game:FlxCamera = play.camGame;
			if (on)
			{
				usual = game.filters;
				filters = usual == null ? [gray] : usual.concat([gray]);
			}
			if (on || game.filters == filters) game.filters = on ? filters : usual;
		}
		if (on) gray.matrix = matrix(level * (1 - COLOR), 1 - level * (1 - LIGHT));
	}

	/** Quita color (`off`, de 0 a 1) y deja la luz en `light`. */
	static function matrix(off:Float, light:Float):Array<Float>
	{
		var r:Float = 0.3 * off * light;
		var g:Float = 0.59 * off * light;
		var b:Float = 0.11 * off * light;
		var own:Float = (1 - off) * light;
		return [
			r + own, g, b, 0, 0,
			r, g + own, b, 0, 0,
			r, g, b + own, 0, 0,
			0, 0, 0, 1, 0
		];
	}

	public function destroy()
	{
		if (on && play.camGame != null && play.camGame.filters == filters) play.camGame.filters = usual;
		if (cam != null && FlxG.cameras.list.contains(cam)) FlxG.cameras.remove(cam);
		cam = null;
	}
}
