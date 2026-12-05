package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * Mosaico (bloques de N x N pixeles de pantalla), como el SMWPixelBlurShader de Mario's Madness al entrar a un nivel
 * desde el mapa (fuerza 1 = sin efecto). El de MM usaba openfl.MosaicShader, que no tenemos.
 */
class MosaicShader extends FlxShader
{
	@:glFragmentSource('
	#pragma header
	uniform vec2 uBlocksize;

	void main()
	{
		vec2 blocks = openfl_TextureSize / uBlocksize;
		gl_FragColor = flixel_texture2D(bitmap, floor(openfl_TextureCoordv * blocks) / blocks);
	}
	')
	public function new()
	{
		super();
		setStrength(1, 1);
	}

	public function setStrength(x:Float, y:Float)
	{
		uBlocksize.value = [Math.max(1, x), Math.max(1, y)];
	}
}
