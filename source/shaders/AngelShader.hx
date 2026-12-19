package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * AngelShader de Mario's Madness V2 (Paranoia): pixela la imagen (pixelSize) y la descompone por canales con ruido
 * (strength). Con fuerza 0 y pixel 1 no cambia nada (ParanoiaStage solo lo pone entonces en la cámara).
 */
class AngelShader extends FlxShader
{
	public var strength(get, set):Float;
	public var pixelSize(get, set):Float;

	function get_strength():Float
		return stronk.value[0];

	function set_strength(v:Float):Float
	{
		stronk.value = [v];
		return v;
	}

	function get_pixelSize():Float
		return pixel.value[0];

	function set_pixelSize(v:Float):Float
	{
		pixel.value = [v, v];
		return v;
	}

	@:glFragmentSource('
	#pragma header

	uniform float stronk;
	uniform float iTime;
	uniform vec2 pixel;

	vec2 uvp(vec2 uv) {
		return clamp(uv, 0.0, 1.0);
	}

	float rand(vec2 co) {
		return fract(sin(dot(co.xy, vec2(12.9898, 78.233))) * 43758.5453);
	}

	void main() {
		vec3 col;
		float amp = stronk;

		for (int i = 0; i < 3; i++) {
			vec2 size = openfl_TextureSize.xy / pixel;
			vec2 uv = floor(openfl_TextureCoordv.xy * size) / size;
			uv += vec2(sin(float(i) * amp), cos(float(i) * amp)) * amp * 0.05;

			vec3 texOrig = texture2D(bitmap, uvp(uv)).rgb;

			uv.x += (rand(vec2(uv.y + float(i), iTime)) * 2.0 - 1.0) * amp * 0.8 * (texOrig[i] + 0.2);
			uv.y += (rand(vec2(uv.x, iTime + float(i))) * 2.0 - 1.0) * amp * 0.1 * (texOrig[i] + 0.2);

			vec3 tex = texture2D(bitmap, uvp(uv)).rgb;
			tex += abs(tex[i] - texOrig[i]);
			tex *= rand(uv) * amp + 1.0;

			col[i] = tex[i];
		}

		gl_FragColor = vec4(col, flixel_texture2D(bitmap, openfl_TextureCoordv).a);
	}
	')
	public function new()
	{
		super();
		iTime.value = [0.0];
		strength = 0;
		pixelSize = 1;
	}

	public function setTime(seconds:Float)
		iTime.value = [seconds];
}
