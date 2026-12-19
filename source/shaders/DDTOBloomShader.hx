package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * Bloom de Doki Doki Takeover Plus (su shaders/BloomShader.hx, "taken from BBPanzu anime mod"; Apache 2.0): suma a cada
 * pixel los vecinos de la diagonal y la horizontal que pasan del umbral. En la camara del juego del festival y de
 * Glitcher (DDTOStage), con los valores del mod: rango 0,1, paso 0,005, umbral 0,8 (1 en los tramos pixel), brillo 7.
 */
class DDTOBloomShader extends FlxShader
{
	@:glFragmentSource('
	#pragma header

	uniform float funrange;
	uniform float funsteps;
	uniform float funthreshhold;
	uniform float funbrightness;

	void main()
	{
		vec2 uv = openfl_TextureCoordv.xy;
		vec4 color = flixel_texture2D(bitmap, uv);
		for (float i = -funrange; i < funrange; i += funsteps)
		{
			float falloff = 1.0 - abs(i / funrange);
			vec4 blur = flixel_texture2D(bitmap, uv + i);
			if (blur.r + blur.g + blur.b > funthreshhold * 3.0)
				color += blur * falloff * funsteps * funbrightness;
			blur = flixel_texture2D(bitmap, uv + vec2(i, -i));
			if (blur.r + blur.g + blur.b > funthreshhold * 3.0)
				color += blur * falloff * funsteps * funbrightness;
		}
		gl_FragColor = color;
	}
	')
	public function new(range:Float = 0.1, steps:Float = 0.005, threshold:Float = 0.8, brightness:Float = 7.0)
	{
		super();
		funrange.value = [range];
		funsteps.value = [steps];
		funthreshhold.value = [threshold];
		funbrightness.value = [brightness];
	}

	public function setThreshold(value:Float)
		funthreshhold.value = [value];
}
