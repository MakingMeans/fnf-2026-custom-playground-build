package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * Pixelado de Glitcher (Monika Mix), de Doki Doki Takeover Plus (su shaders/PixelShader.hx, de
 * https://www.shadertoy.com/view/4l2fDz; Apache 2.0): con fuerza 0 no cambia nada; hacia 2,7 los pixeles crecen hasta
 * bloques enormes. El mod lo sube antes de cada cambio a pixel y lo baja despues (DDTOStage).
 */
class DDTOPixelShader extends FlxShader
{
	public var upFloat(default, set):Float = 0;

	@:glFragmentSource('
	#pragma header

	uniform float strength;

	void main()
	{
		vec2 iResolution = openfl_TextureSize;
		vec2 fragCoord = openfl_TextureCoordv * iResolution;
		vec2 pixel_count = max(floor(iResolution.xy * vec2((cos(strength) + 1.0) / 2.0)), 1.0);
		vec2 pixel_size = iResolution.xy / pixel_count;
		vec2 pixel = (pixel_size * floor(fragCoord / pixel_size)) + (pixel_size / 1.0);
		vec2 uv = pixel.xy / iResolution.xy;
		gl_FragColor = vec4(flixel_texture2D(bitmap, uv).xyz, 1.0);
	}
	')
	public function new()
	{
		super();
		strength.value = [0.0];
	}

	function set_upFloat(value:Float):Float
	{
		upFloat = value;
		strength.value = [value];
		return value;
	}
}
