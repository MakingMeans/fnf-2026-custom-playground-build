// ParadeShader (minigames/preymini/map/SkyParade.hx) de Vs Sonic.exe: texto GLSL sacado del exe (tools/ports/prey.py)
#pragma header

uniform vec3 haze;
uniform vec3 rim;
uniform float rimAlpha;
uniform float flash;
uniform vec3 flashColor;

void main()
{
	vec4 tex = flixel_texture2D(bitmap, openfl_TextureCoordv);
	if (tex.a <= 0.0)
	{
		gl_FragColor = tex;
		return;
	}

	vec3 c = tex.rgb / tex.a;
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	vec3 result = c;
	if (hi - lo < 0.35 || hi < 0.55)
	{
		vec3 body = haze / 255.0 + vec3(dot(c, vec3(0.3, 0.59, 0.11)) * 0.1);
		vec2 texel = 1.0 / openfl_TextureSize;

		if (flixel_texture2D(bitmap, openfl_TextureCoordv - vec2(0.0, texel.y)).a < 0.1)
			body = mix(body, rim / 255.0, rimAlpha);
		else if (flixel_texture2D(bitmap, openfl_TextureCoordv - vec2(texel.x, 0.0)).a < 0.1)
			body = mix(body, rim / 255.0, rimAlpha * 0.45);

		vec3 lit = min(c * flashColor / 255.0 * 1.7, vec3(1.0));
		result = mix(body, lit, flash);
	}
	gl_FragColor = vec4(result * tex.a, tex.a);
}
