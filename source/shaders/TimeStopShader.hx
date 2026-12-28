package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * El tiempo parado de Sakuya (26/12/2026; la maqueta que eligio el usuario): una esfera alrededor de `uCenter` (0 a 1 en la pantalla). Fuera de ella, la imagen
 * de siempre o en gris azulado (`uOutside`, de 0 a 1); dentro, la de siempre o con los colores del reves (`uInside`). En el borde, la imagen se dobla y brilla.
 */
class TimeStopShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header

		uniform vec2 uCenter;
		uniform float uRadius; // en alturas de pantalla
		uniform float uEdge;   // lo que tarda en pasar de dentro a fuera
		uniform float uInside;
		uniform float uOutside;
		uniform float uBend;
		uniform float uRing;
		uniform float uAspect; // ancho entre alto de lo que se pinta

		void main()
		{
			vec2 uv = openfl_TextureCoordv;
			vec2 away = (uv - uCenter) * vec2(uAspect, 1.0);
			float d = length(away);
			float near = (d - uRadius) / 0.085;
			float band = exp(-near * near) * uBend;
			vec2 dir = away / max(d, 0.001);
			vec4 color = flixel_texture2D(bitmap, clamp(uv - dir * band * vec2(1.0 / uAspect, 1.0), 0.0, 1.0));

			float light = dot(color.rgb, vec3(0.30, 0.59, 0.11));
			vec3 grey = light * vec3(0.61, 0.68, 0.85);
			vec3 inverted = (color.a - color.rgb) * vec3(1.0, 0.9, 0.55) + vec3(0.05, 0.03, 0.0);

			float inside = 1.0 - smoothstep(uRadius - uEdge, uRadius, d);
			vec3 outer = mix(color.rgb, grey, uOutside);
			vec3 inner = mix(color.rgb, inverted, uInside);
			float ring = (d - uRadius) / 0.013;
			gl_FragColor = vec4(min(mix(outer, inner, inside) + exp(-ring * ring) * uRing, 1.0), color.a);
		}
	')
	public function new()
	{
		super();
		uCenter.value = [0.33, 0.6];
		uEdge.value = [0.006];
		uAspect.value = [16 / 9];
		set(0, 0, 0, 0, 0);
	}

	public function center(x:Float, y:Float)
		uCenter.value = [x, y];

	/** Fuera de la pantalla entera (el campo del danmaku). */
	public function aspect(value:Float)
		uAspect.value = [value];

	public function set(radius:Float, inside:Float, outside:Float, bend:Float, ring:Float, edge:Float = 0.006)
	{
		uRadius.value = [radius];
		uInside.value = [inside];
		uOutside.value = [outside];
		uBend.value = [bend];
		uRing.value = [ring];
		uEdge.value = [edge];
	}
}
