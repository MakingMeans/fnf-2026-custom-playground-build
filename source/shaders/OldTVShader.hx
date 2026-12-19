package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * Televisor viejo de Mario's Madness V2 (`source/OldTVShader.hx` del mod): una franja de 50 px que baja y tuerce la
 * imagen, desenfoque, bandas negras a la izquierda, estática y motas blancas. Abandoned lo pone en las tres cámaras.
 *
 * Copia del mod con dos cambios. El ruido: el del mod era un hash de enteros sin signo (`uvec3`, `>>`), que el GLSL
 * 1.10 que pide OpenFL en Windows no tiene; aquí es un hash de flotantes sin senos (Dave Hoskins) sobre las mismas
 * celdas, así que el aspecto es el mismo con otro ruido. Y el desenfoque usa constantes: los bucles del GLSL 1.10
 * piden pasos constantes y con variables el shader no compilaba (las cámaras salían negras). El tiempo empieza en 0,
 * no en la hora del reloj. Ojo: el GLSL no admite acentos (ni en los comentarios): con una "á" el shader no compila y
 * las cámaras salen negras.
 */
class OldTVShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		#define PI 3.141592653
		#define TAU 6.283185307

		uniform float iTime;

		float hash(vec3 p3)
		{
			p3 = fract(floor(p3) * 0.1031);
			p3 += dot(p3, p3.zyx + 31.32);
			return fract((p3.x + p3.y) * p3.z);
		}

		void main()
		{
			bool flag = false;
			bool flag2 = false;

			vec2 uv = openfl_TextureCoordv;

			// franja que baja y tuerce la imagen
			float time = 2.0;
			float timeMod = 2.5;
			float repeatTime = 1.25;
			float lineSize = 50.0;
			float offsetMul = 0.01;
			float updateRate2 = 50.0;
			float uvyMul = 100.0;

			float realSize = lineSize / openfl_TextureSize.y / 2.0;
			float position = mod(iTime, timeMod) / time;
			float position2 = 99.0;
			if (iTime > repeatTime)
				position2 = mod(iTime - repeatTime, timeMod) / time;
			if (!(uv.y - position > realSize || uv.y - position < -realSize))
			{
				uv.x -= hash(vec3(0.0, uv.y * uvyMul, iTime * updateRate2)) * offsetMul;
				flag = true;
			}
			else if (position2 != 99.0)
			{
				if (!(uv.y - position2 > realSize || uv.y - position2 < -realSize))
				{
					uv.x -= hash(vec3(0.0, uv.y * uvyMul, iTime * updateRate2)) * offsetMul;
					flag = true;
				}
			}

			vec4 col = flixel_texture2D(bitmap, uv);

			// desenfoque (https://www.shadertoy.com/view/Xltfzj)
			const float directions = 16.0;
			const float quality = 3.0;
			const float size = 4.0;

			vec2 radius = size / openfl_TextureSize;
			for (float d = 0.0; d < TAU; d += TAU / directions)
			{
				for (float i = 1.0 / quality; i <= 1.0; i += 1.0 / quality)
					col += flixel_texture2D(bitmap, uv + vec2(cos(d), sin(d)) * radius * i);
			}
			col /= quality * directions - 14.0;

			// el negro de la izquierda
			if (uv.x < 0.0)
			{
				col = vec4(0.0, 0.0, 0.0, 1.0);
				flag = false;
				flag2 = true;
			}

			// manchas negras al azar
			float updateRate4 = 100.0;
			float uvyMul3 = 100.0;
			float cutoff2 = 0.92;
			float valMul2 = 0.007;

			float val2 = hash(vec3(uv.y * uvyMul3, 0.0, iTime * updateRate4));
			if (val2 > cutoff2)
			{
				float adjVal2 = (val2 - cutoff2) * valMul2 * (1.0 / (1.0 - cutoff2));
				if (uv.x < adjVal2)
				{
					col = vec4(0.0, 0.0, 0.0, 1.0);
					flag2 = true;
				}
				else
					flag = true;
			}

			// estatica
			if (!flag2)
			{
				float updateRate = 100.0;
				float mixPercent = 0.05;
				col = mix(col, vec4(vec3(hash(vec3(uv * openfl_TextureSize, iTime * updateRate))), 1.0), mixPercent);
			}

			// motas blancas
			float updateRate3 = 75.0;
			float uvyMul2 = 400.0;
			float uvxMul = 20.0;
			float cutoff = 0.95;
			float valMul = 0.7;
			float falloffMul = 0.7;

			if (flag)
			{
				float val = hash(vec3(uv.x * uvxMul, uv.y * uvyMul2, iTime * updateRate3));
				if (val > cutoff)
				{
					float offset = hash(vec3(uv.y * uvyMul2, uv.x * uvxMul, iTime * updateRate3));
					float adjVal = (val - cutoff) * valMul * (1.0 / (1.0 - cutoff));
					adjVal -= abs((uv.x * uvxMul - (floor(uv.x * uvxMul) + offset)) * falloffMul);
					adjVal = clamp(adjVal, 0.0, 1.0);
					col = vec4(mix(col.rgb, vec3(1.0), adjVal), col.a);
				}
			}

			gl_FragColor = col;
		}
	')
	public function new()
	{
		super();
		iTime.value = [0.0];
	}

	public function update(elapsed:Float)
	{
		iTime.value[0] += elapsed;
	}
}
