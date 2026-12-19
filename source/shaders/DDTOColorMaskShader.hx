package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * Mascara de dos colores de Doki Doki Takeover Plus (su shaders/ColorMaskShader.hx; Apache 2.0): el canal rojo de la
 * imagen mezcla los dos colores y el verde es la opacidad. Lo usa el fondo de corazones que aparece en Epiphany.
 */
class DDTOColorMaskShader extends FlxShader
{
	@:glFragmentSource('
	#pragma header

	uniform vec3 color1;
	uniform vec3 color2;

	void main()
	{
		vec4 texture = flixel_texture2D(bitmap, openfl_TextureCoordv.xy) / openfl_Alphav;
		float alpha = texture.g * openfl_Alphav;
		gl_FragColor = vec4(mix(color1, color2, vec3(texture.r)) * alpha, alpha);
	}
	')
	public function new(color1:FlxColor, color2:FlxColor)
	{
		super();
		this.color1.value = [color1.redFloat, color1.greenFloat, color1.blueFloat];
		this.color2.value = [color2.redFloat, color2.greenFloat, color2.blueFloat];
	}
}
