#pragma header

// El degradado rojo que se le va poniendo a la barra de vida en Dad Battle de ANIMANIA! (saygex.script del mod).
uniform float cutoff;
uniform float fadeSize;
uniform float gradientAlpha;

void main()
{
	vec2 uv = openfl_TextureCoordv;
	vec4 tex = flixel_texture2D(bitmap, uv);
	if (tex.a <= 0.0 || uv.x < cutoff - 5.0)
	{
		gl_FragColor = vec4(0.0);
		return;
	}
	float a = tex.a * (1.0 - smoothstep(cutoff, cutoff + fadeSize, uv.x)) * gradientAlpha;
	gl_FragColor = vec4(a, 0.0, 0.0, a);
}
