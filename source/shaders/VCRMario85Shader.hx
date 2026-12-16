package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * Efecto de televisor de Mario's Madness V2 (`source/VCRMario85.hx` del mod, de https://www.shadertoy.com/view/ldjGzV,
 * https://www.shadertoy.com/view/Ms23DR, https://www.shadertoy.com/view/MsXGD4 y https://www.shadertoy.com/view/Xtccz4):
 * la imagen tiembla de lado con ruido, los canales rojo y azul se corren un poco y hay lineas de barrido.
 * Demise lo pone en las camaras del juego, del HUD y de encima (camEst), por delante de VCRBorderShader.
 *
 * Copia del mod con un unico cambio: `texture2D` en vez de `texture` (GLSL 1.10, el que pide OpenFL en Windows; algunas
 * tarjetas no aceptan `texture` ahi).
 */
class VCRMario85Shader extends FlxShader
{
	@:glFragmentSource('
		#pragma header

		uniform float time;

		vec3 mod289(vec3 x) {
			return x - floor(x * (1.0 / 289.0)) * 289.0;
		}

		vec2 mod289(vec2 x) {
			return x - floor(x * (1.0 / 289.0)) * 289.0;
		}

		vec3 permute(vec3 x) {
			return mod289(((x * 34.0) + 1.0) * x);
		}

		float snoise(vec2 v)
		{
			const vec4 C = vec4(0.211324865405187, 0.366025403784439, -0.577350269189626, 0.024390243902439);
			vec2 i = floor(v + dot(v, C.yy));
			vec2 x0 = v - i + dot(i, C.xx);

			vec2 i1 = (x0.x > x0.y) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
			vec4 x12 = x0.xyxy + C.xxzz;
			x12.xy -= i1;

			i = mod289(i);
			vec3 p = permute(permute(i.y + vec3(0.0, i1.y, 1.0)) + i.x + vec3(0.0, i1.x, 1.0));

			vec3 m = max(0.5 - vec3(dot(x0, x0), dot(x12.xy, x12.xy), dot(x12.zw, x12.zw)), 0.0);
			m = m * m;
			m = m * m;

			vec3 x = 2.0 * fract(p * C.www) - 1.0;
			vec3 h = abs(x) - 0.5;
			vec3 ox = floor(x + 0.5);
			vec3 a0 = x - ox;

			m *= 1.79284291400159 - 0.85373472095314 * (a0 * a0 + h * h);

			vec3 g;
			g.x = a0.x * x0.x + h.x * x0.y;
			g.yz = a0.yz * x12.xz + h.yz * x12.yw;
			return 130.0 * dot(m, g);
		}

		void main()
		{
			float fuzzOffset = snoise(vec2(time * 15.0, openfl_TextureCoordv.y * 80.0)) * 0.0005;
			float largeFuzzOffset = snoise(vec2(time * 1.0, openfl_TextureCoordv.y * 25.0)) * 0.001;
			float xOffset = (fuzzOffset + largeFuzzOffset);

			float red = texture2D(bitmap, vec2(openfl_TextureCoordv.x + xOffset - 0.003, openfl_TextureCoordv.y)).r;
			float green = texture2D(bitmap, vec2(openfl_TextureCoordv.x + xOffset, openfl_TextureCoordv.y)).g;
			float blue = texture2D(bitmap, vec2(openfl_TextureCoordv.x + xOffset + 0.003, openfl_TextureCoordv.y)).b;
			float alpha = texture2D(bitmap, vec2(openfl_TextureCoordv.x + xOffset, openfl_TextureCoordv.y)).a;

			vec3 color = vec3(red, green, blue);
			float scanline = sin(openfl_TextureCoordv.y * 800.0) * 0.04;
			color -= scanline;
			gl_FragColor = vec4(color, alpha);
		}
	')
	public function new()
	{
		super();
		this.time.value = [0];
	}

	public function update(elapsed:Float)
	{
		this.time.value[0] += elapsed;
	}
}
