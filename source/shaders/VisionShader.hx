package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * Las visiones del menu principal: la imagen ondula un poco, como vista a traves del agua. `wave` es la fuerza (sube al cambiar de
 * opcion y baja hasta quedarse en un temblor suave) y `time`, el reloj.
 */
class VisionShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header

		uniform float time;
		uniform float wave;

		void main()
		{
			vec2 uv = openfl_TextureCoordv;
			vec2 off = vec2(sin(uv.y * 13.0 + time * 1.6) * 0.0016 + sin(uv.y * 39.0 - time * 2.6) * 0.0007, cos(uv.x * 10.0 + time * 1.2) * 0.0018) * wave;
			vec2 split = vec2(0.0011, 0.0) * wave;

			vec4 mid = flixel_texture2D(bitmap, uv + off);
			float r = flixel_texture2D(bitmap, uv + off * 1.5 + split).r;
			float b = flixel_texture2D(bitmap, uv + off * 0.5 - split).b;
			gl_FragColor = vec4(min(r, mid.a), mid.g, min(b, mid.a), mid.a);
		}
	')
	public function new()
	{
		super();
		this.time.value = [0.0];
		this.wave.value = [1.0];
	}
}