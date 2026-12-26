package states.stages.extras;

import flixel.system.FlxAssets.FlxShader;

/** La niebla del final de Crossed Out: el shader del fork, con sus valores de siempre. Va delante de todo lo de camGame. */
class FogShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header

		uniform float fogSpeed;
		uniform float fogDensity;
		uniform vec3 fogColor;
		uniform float time;
		uniform float noiseScale;
		uniform float softness;

		float hash(vec2 p)
		{
			p = fract(p * vec2(443.897, 441.423));
			p += dot(p, p.yx + 19.19);
			return fract(p.x * p.y);
		}

		float noise(vec2 x)
		{
			vec2 i = floor(x);
			vec2 f = fract(x);
			vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
			float a = hash(i + vec2(0.0, 0.0));
			float b = hash(i + vec2(1.0, 0.0));
			float c = hash(i + vec2(0.0, 1.0));
			float d = hash(i + vec2(1.0, 1.0));
			return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
		}

		float fbm(vec2 p)
		{
			float value = 0.0;
			float amplitude = 0.5;
			float frequency = 1.0;
			for (int i = 0; i < 5; i++)
			{
				value += amplitude * noise(p * frequency);
				frequency *= 2.0;
				amplitude *= 0.5;
			}
			return value;
		}

		void main()
		{
			vec2 uv = openfl_TextureCoordv;
			vec4 sceneColor = texture2D(bitmap, uv);
			vec2 fogUV = uv * noiseScale;
			fogUV.x -= time * fogSpeed;
			float fog1 = fbm(fogUV);
			float fog2 = fbm(fogUV * 1.5 + vec2(100.0, 50.0) - time * fogSpeed * 0.7);
			float fog3 = fbm(fogUV * 0.8 + vec2(-50.0, 100.0) - time * fogSpeed * 1.3);
			float fogPattern = fog1 * 0.5 + fog2 * 0.3 + fog3 * 0.2;
			fogPattern = pow(fogPattern, softness);
			float fogAmount = smoothstep(0.0, 1.0, clamp(fogPattern * fogDensity, 0.0, 1.0));
			gl_FragColor = vec4(mix(sceneColor.rgb, fogColor, fogAmount), sceneColor.a);
		}')
	public function new()
	{
		super();
		fogSpeed.value = [0.05];
		fogDensity.value = [0.6];
		fogColor.value = [0.75, 0.78, 0.82];
		time.value = [0.0];
		noiseScale.value = [2.0];
		softness.value = [0.8];
	}

	public function advance(elapsed:Float) time.value = [time.value[0] + elapsed];
}
