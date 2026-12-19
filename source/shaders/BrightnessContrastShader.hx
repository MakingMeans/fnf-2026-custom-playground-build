package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * BrightnessContrastShader de Mario's Madness V2 (`source/BrightnessContrastShader.hx` del mod): contraste alrededor
 * del gris medio y luego brillo. Con brillo 1 y contraste 1 no cambia nada. Abandoned lo pone en la cámara del juego
 * y lo mueve en sus disparadores 5 y 6 (WetWorldStage).
 */
class BrightnessContrastShader extends FlxShader
{
	public var brightness(get, set):Float;
	public var contrast(get, set):Float;

	inline function get_brightness():Float
		return brightnessValue.value[0];

	inline function set_brightness(v:Float):Float
	{
		brightnessValue.value = [v];
		return v;
	}

	inline function get_contrast():Float
		return contrastValue.value[0];

	inline function set_contrast(v:Float):Float
	{
		contrastValue.value = [v];
		return v;
	}

	@:glFragmentSource('
		#pragma header

		uniform float brightnessValue;
		uniform float contrastValue;

		void main()
		{
			vec2 uv = openfl_TextureCoordv.xy;
			gl_FragColor = flixel_texture2D(bitmap, uv);
			gl_FragColor.rgb = ((gl_FragColor.rgb - 0.5) * max(contrastValue, 0.0)) + 0.5;
			gl_FragColor.rgb *= max(brightnessValue, 0.0);
		}
	')
	public function new()
	{
		super();
		brightness = 1;
		contrast = 1;
	}
}
