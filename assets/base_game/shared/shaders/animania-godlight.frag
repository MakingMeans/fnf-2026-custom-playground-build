#pragma header

// Los rayos de luz de despues del solo de Dad Battle de ANIMANIA! (saygex.script del mod).
uniform float iTime;
uniform vec2 resolution;
uniform vec3 rayColor;

float rayStrength(vec2 raySource, vec2 rayRefDirection, vec2 coord, float seedA, float seedB, float speed)
{
	vec2 sourceToCoord = coord - raySource;
	float cosAngle = dot(normalize(sourceToCoord), rayRefDirection);
	return clamp((0.45 + 0.15 * sin(cosAngle * seedA + iTime * speed)) + (0.30 + 0.20 * cos(-cosAngle * seedB + iTime * speed)), 0.0, 1.0)
		* clamp((resolution.x - length(sourceToCoord)) / resolution.x, 0.5, 1.0);
}

void main()
{
	vec2 uv = openfl_TextureCoordv;
	vec2 coord = vec2(uv.x * resolution.x, (1.0 - uv.y) * resolution.y);
	vec4 rays1 = vec4(1.0) * rayStrength(vec2(resolution.x * 0.2, resolution.y * 1.5), normalize(vec2(1.0, -0.116)), coord, 36.2214, 21.11349, 1.5);
	vec4 rays2 = vec4(1.0) * rayStrength(vec2(resolution.x * 0.3, resolution.y * 1.6), normalize(vec2(1.0, 0.241)), coord, 22.39910, 18.0234, 1.1);
	vec4 rays = rays1 * 0.5 + rays2 * 0.4;
	rays.rgb *= rayColor;
	rays.rgb = clamp((rays.rgb - 0.5) * 2.0 + 0.5, 0.0, 1.0);
	float spriteAlpha = flixel_texture2D(bitmap, uv).a;
	gl_FragColor = vec4(rays.rgb * spriteAlpha, spriteAlpha);
}
