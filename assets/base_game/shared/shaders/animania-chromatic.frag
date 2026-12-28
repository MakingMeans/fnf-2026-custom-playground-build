#pragma header

// Aberracion cromatica de ANIMANIA! (chromaticAbberation.frag del mod): los tres colores se separan hacia los bordes.
uniform float strength;

vec2 pincushion(vec2 screenMult, float uvD, float amount)
{
	return 0.5 + screenMult * (1.0 - amount * uvD);
}

void main()
{
	vec2 uv = openfl_TextureCoordv;
	vec2 st = uv - 0.5;
	float uvA = atan(st.x, st.y);
	float uvD = dot(st, st);
	vec2 screenMult = vec2(sin(uvA), cos(uvA)) * sqrt(uvD);
	float r = texture2D(bitmap, pincushion(screenMult, uvD, strength * 0.5)).r;
	float g = texture2D(bitmap, pincushion(screenMult, uvD, strength * 0.25)).g;
	float b = texture2D(bitmap, pincushion(screenMult, uvD, strength * 0.125)).b;
	gl_FragColor = vec4(r, g, b, texture2D(bitmap, uv).a);
}
