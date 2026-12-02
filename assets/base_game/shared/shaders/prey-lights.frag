// LightsShader (minigames/preymini/map/Shader.hx) de Vs Sonic.exe: texto GLSL sacado del exe (tools/ports/prey.py)
#pragma header

uniform vec3 src0;
uniform vec3 src1;
uniform vec3 src2;
uniform vec3 src3;
uniform vec3 src4;
uniform vec3 src5;
uniform vec3 dst0;
uniform vec3 dst1;
uniform vec3 dst2;

const float CLOSE_SQ = 16.0;

void main()
{
	vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);
	vec3 c = color.rgb * 255.0;

	vec3 d0 = c - src0; vec3 d3 = c - src3;
	vec3 d1 = c - src1; vec3 d4 = c - src4;
	vec3 d2 = c - src2; vec3 d5 = c - src5;

	if (dot(d0, d0) < CLOSE_SQ || dot(d3, d3) < CLOSE_SQ) color.rgb = dst0 / 255.0;
	else if (dot(d1, d1) < CLOSE_SQ || dot(d4, d4) < CLOSE_SQ) color.rgb = dst1 / 255.0;
	else if (dot(d2, d2) < CLOSE_SQ || dot(d5, d5) < CLOSE_SQ) color.rgb = dst2 / 255.0;

	gl_FragColor = color;
}
