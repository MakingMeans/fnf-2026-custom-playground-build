package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * Pantalla de televisor curvada de Mario's Madness V2 (`source/VCRBorder.hx` del mod, basado en
 * https://www.shadertoy.com/view/Ms23DR y https://www.shadertoy.com/view/MsXGD4): curva la imagen como un
 * tubo de rayos catódicos, deja en negro lo que queda fuera de la curva y oscurece los bordes (viñeta).
 * Golden Land lo pone en la cámara del juego detrás de la estática de TV (states/stages/LandStage.hx).
 *
 * Copia del mod con un único cambio: `abs()` dentro de la viñeta. Fuera de la pantalla curvada el coseno
 * sale negativo y `pow()` de una base negativa no está definido en GLSL (algunas tarjetas dan NaN); ahí el
 * color ya es negro, así que dentro de la pantalla el resultado es idéntico.
 */
class VCRBorderShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header

		vec2 curve(vec2 uv)
		{
			uv = (uv - 0.5) * 2.0;
			uv *= 1.1;
			uv.x *= 1.0 + pow((abs(uv.y) / 5.0), 2.0);
			uv.y *= 1.0 + pow((abs(uv.x) / 4.0), 2.0);
			uv = (uv / 2.0) + 0.5;
			uv = uv * 0.92 + 0.04;
			return uv;
		}

		float vignette(vec2 uv)
		{
			uv = (uv - 0.5) * 0.98;
			return clamp(pow(abs(cos(uv.x * 3.1415)), 2.5) * pow(abs(cos(uv.y * 3.1415)), 2.5) * 100.0, 0.0, 1.0);
		}

		void main()
		{
			vec2 uv = curve(openfl_TextureCoordv);
			vec4 tex = flixel_texture2D(bitmap, uv);
			vec3 color = tex.rgb;
			if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0)
				color = vec3(0.0, 0.0, 0.0);
			gl_FragColor = vec4(color * vignette(uv), tex.a);
		}
	')
	public function new()
	{
		super();
	}
}
