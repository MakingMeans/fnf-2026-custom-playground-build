package states.stages.objects;

import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Las luces de la pista de Prey (MapLights del mod, compilada en su exe). Su sombreador (LightsShader) estaba como
 * texto GLSL en el exe y tools/ports/prey.py lo saca a shaders/prey-lights.frag: cambia 6 colores "fuente" de la
 * textura por 3 de destino. Los colores son los de las tablas BARS y CYCLE de MapLights (dobles leidos del exe):
 *  - BARS: las tiras de luz cian de la pista (119,255,255 / 85,221,221 / 51,187,187) y otras tres verdes que los
 *    suelos de Prey no usan (las del minijuego).
 *  - CYCLE: tres fases de rojos que van rotando (claro, medio, oscuro), como las luces de Stardust Speedway.
 * En MapLights.update hay una division por 1/12: una fase cada 1/12 s de su reloj (prey.hx le pasa elapsed * 2/3,
 * asi que son 8 fases por segundo de verdad). Sin sombreadores no hay luces (la pista se ve cian, como en el mod).
 */
class PreyLights
{
	static final BARS:Array<Array<Float>> = [
		[119, 255, 255], [85, 221, 221], [51, 187, 187],
		[150, 217, 250], [63, 245, 172], [4, 179, 108]
	];
	static final CYCLE:Array<Array<Array<Float>>> = [
		[[206, 138, 140], [197, 56, 57], [76, 0, 0]],
		[[76, 0, 0], [206, 138, 140], [195, 54, 0]],
		[[197, 56, 57], [76, 0, 0], [206, 138, 140]]
	];
	static inline final STEP:Float = 1 / 12;

	public var shader(default, null):ErrorHandledRuntimeShader;
	var time:Float = 0;
	var phase:Int = -1;

	public function new(play:PlayState)
	{
		shader = play.createRuntimeShader('prey-lights');
		for (i => color in BARS) shader.setFloatArray('src' + i, color);
		setPhase(0);
	}

	function setPhase(value:Int)
	{
		if (value == phase) return;
		phase = value;
		for (i => color in CYCLE[value]) shader.setFloatArray('dst' + i, color);
	}

	public function update(elapsed:Float)
	{
		time += elapsed;
		setPhase(Std.int(Math.floor(time / STEP)) % CYCLE.length);
	}
}
