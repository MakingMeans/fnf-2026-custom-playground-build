#pragma header

// Capa de un prop de V-Slice con blend "overlay", "hue" o "color", como filtro de la camara: OpenFL no tiene esas
// mezclas en GPU (V-Slice las hace con sus shaders de mezcla). La imagen esta en el mundo (rect en pixeles del mundo);
// la camara la pasa a pantalla igual que flixel: pantalla = (mundo - scroll * scrollFactor - centro) * zoom + centro.
// blendMode: 0 overlay, 1 hue, 2 color (formulas de W3C "Compositing and Blending"). VSliceStage, 18/12/2026.

uniform sampler2D overlayTex;
uniform vec2 camSize;
uniform vec2 camScroll;
uniform float camZoom;
uniform vec4 imgRect;
uniform float overlayAlpha;
uniform float blendMode;

float lum(vec3 c)
{
	return dot(c, vec3(0.3, 0.59, 0.11));
}

vec3 clipColor(vec3 c)
{
	float l = lum(c);
	float n = min(min(c.r, c.g), c.b);
	float x = max(max(c.r, c.g), c.b);
	if (n < 0.0) c = l + (c - l) * l / max(l - n, 0.00001);
	if (x > 1.0) c = l + (c - l) * (1.0 - l) / max(x - l, 0.00001);
	return c;
}

vec3 setLum(vec3 c, float l)
{
	return clipColor(c + (l - lum(c)));
}

float sat(vec3 c)
{
	return max(max(c.r, c.g), c.b) - min(min(c.r, c.g), c.b);
}

vec3 setSat(vec3 c, float s)
{
	float mx = max(max(c.r, c.g), c.b);
	float mn = min(min(c.r, c.g), c.b);
	return mx > mn ? (c - mn) * s / (mx - mn) : vec3(0.0);
}

void main()
{
	vec4 base = flixel_texture2D(bitmap, openfl_TextureCoordv);
	vec2 sp = openfl_TextureCoordv * camSize;
	vec2 world = (sp - camSize * 0.5) / camZoom + camSize * 0.5 + camScroll;
	vec2 uv = (world - imgRect.xy) / imgRect.zw;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0 || base.a <= 0.0)
	{
		gl_FragColor = base;
		return;
	}
	vec4 ov = texture2D(overlayTex, uv);
	vec3 b = base.rgb / base.a;
	vec3 o = ov.a > 0.0 ? ov.rgb / ov.a : ov.rgb;
	vec3 r;
	if (blendMode > 1.5) r = setLum(o, lum(b));
	else if (blendMode > 0.5) r = setLum(setSat(o, sat(b)), lum(b));
	else r = mix(2.0 * b * o, 1.0 - 2.0 * (1.0 - b) * (1.0 - o), step(0.5, b));
	gl_FragColor = vec4(mix(b, r, ov.a * overlayAlpha) * base.a, base.a);
}
