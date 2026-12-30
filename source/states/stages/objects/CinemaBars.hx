package states.stages.objects;

import openfl.filters.BitmapFilter;
import openfl.filters.ColorMatrixFilter;

/**
 * Barras negras arriba y abajo y colores apagados en los momentos clave (29/12/2026, pedido por el para Worship, Zavodila y Gospel): lo de la parte
 * de Plankton en Trick or Trouble ("Cinematic Bars" 0,2 y "Saturation Effect"). Las barras van en una camara entre la del juego y el HUD y el gris,
 * solo en la del juego: no tapan ni destinen las flechas ni la barra de vida.
 * Todo sale de la posicion de la cancion (en pulsos): entra justo en el pulso, y da igual empezar a mitad o cambiar la velocidad. El gris necesita los
 * sombreadores; las barras, no.
 */
@:access(states.PlayState)
class CinemaBars
{
	/** Alto de cada barra en pixeles (el 0,2 de alli) y el color que queda. */
	static inline final HEIGHT:Float = 74;
	static inline final COLOR:Float = 0.3;
	/** Pulsos que tardan en entrar y en irse. */
	static inline final IN:Float = 2;
	static inline final OUT:Float = 2;

	/** De 0 (nada) a 1 (puestas). */
	public var level(default, null):Float = 0;

	var play:PlayState;
	/** En pulsos: cuando entran y cuando empiezan a irse. */
	var parts:Array<Array<Float>>;
	var cam:FlxCamera;
	var top:FlxSprite;
	var bottom:FlxSprite;
	var gray:ColorMatrixFilter;
	var filters:Array<BitmapFilter>;
	var usual:Array<BitmapFilter>;
	var on:Bool = false;

	/** `put`: coloca la camara nueva entre la del juego y el HUD (`insertCamera` del escenario); sin el, justo encima de la del juego. */
	public function new(play:PlayState, parts:Array<Array<Float>>, ?put:FlxCamera->Void)
	{
		this.play = play;
		this.parts = parts;
		cam = new FlxCamera();
		cam.bgColor = FlxColor.TRANSPARENT;
		if (put != null) put(cam);
		else
		{
			var game:FlxCamera = play.camGame;
			FlxG.cameras.add(cam, false);
			FlxG.cameras.list.remove(cam);
			FlxG.cameras.list.insert(FlxG.cameras.list.indexOf(game) + 1, cam);
			FlxG.game.setChildIndex(cam.flashSprite, FlxG.game.getChildIndex(game.flashSprite) + 1);
		}
		top = bar();
		bottom = bar();
		if (ClientPrefs.data.shaders) gray = new ColorMatrixFilter(matrix(0));
	}

	function bar():FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		spr.scale.set(FlxG.width, HEIGHT);
		spr.updateHitbox();
		spr.scrollFactor.set();
		spr.cameras = [cam];
		spr.visible = false;
		play.add(spr);
		return spr;
	}

	public function update()
	{
		if (play.paused) return;
		var beat:Float = play.startingSong || play.isDead ? -1 : Conductor.songPosition / Conductor.crochet;
		level = 0;
		for (part in parts)
			if (beat >= part[0] && beat < part[1] + OUT)
			{
				var enter:Float = FlxEase.cubeOut(Math.min(1, (beat - part[0]) / IN));
				var leave:Float = FlxEase.sineInOut(FlxMath.bound((beat - part[1]) / OUT, 0, 1));
				level = enter * (1 - leave);
			}
		top.visible = bottom.visible = level > 0.005;
		top.y = -HEIGHT * (1 - level);
		bottom.y = FlxG.height - HEIGHT * level;
		colors();
	}

	function colors()
	{
		if (gray == null) return;
		if ((level > 0.005) != on)
		{
			on = !on;
			var game:FlxCamera = play.camGame;
			if (on)
			{
				usual = game.filters;
				filters = usual == null ? [gray] : usual.concat([gray]);
			}
			if (on || game.filters == filters) game.filters = on ? filters : usual;
			else if (game.filters != null) game.filters = game.filters.filter(one -> one != gray); // otro ha puesto o quitado el suyo mientras (el tiempo parado de Sakuya)
		}
		if (on) gray.matrix = matrix(level * (1 - COLOR));
	}

	/** Quita color: `off`, de 0 (el de siempre) a 1 (blanco y negro). Los mismos pesos que el sombreador de alli. */
	static function matrix(off:Float):Array<Float>
	{
		var r:Float = 0.3086 * off;
		var g:Float = 0.6094 * off;
		var b:Float = 0.0820 * off;
		var own:Float = 1 - off;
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
