package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * CamDupeShader de Mario's Madness V2 (Paranoia): repite la imagen mult x mult veces en la pantalla y, con mirror,
 * la da la vuelta en horizontal. Con mult 1 y sin espejo no cambia nada.
 */
class CamDupeShader extends FlxShader
{
	public var mult(get, set):Float;
	public var mirror(get, set):Bool;

	function get_mult():Float
		return multi.value[0];

	function set_mult(v:Float):Float
	{
		multi.value = [v];
		return v;
	}

	function get_mirror():Bool
		return mirrorS.value[0];

	function set_mirror(v:Bool):Bool
	{
		mirrorS.value = [v];
		return v;
	}

	@:glFragmentSource('
	#pragma header

	uniform float multi;
	uniform bool mirrorS;

	void main()
	{
		vec2 uv = fract(openfl_TextureCoordv * multi);
		if (mirrorS)
			uv.x = 1.0 - uv.x;
		vec4 color = flixel_texture2D(bitmap, uv);
		gl_FragColor = vec4(color.rgb, color.a);
	}
	')
	public function new()
	{
		super();
		mult = 1;
		mirror = false;
	}
}
