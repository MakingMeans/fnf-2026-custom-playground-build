package shaders;

import flixel.system.FlxAssets.FlxShader;

/**
 * Los filtros del mapa (23/12/2026, maqueta .claude/maquetas-filtros/filtros.py): el atardecer de W1X (cambia la paleta color a color),
 * la niebla escarlata de W2X y el frio de la nieve de W3X. Va en camGame (objects/MapFilters.hx le pasa las fuerzas, de 0 a 1, y donde
 * mira la camara). Todo se calcula en pixeles del mapa, como el dibujo. Generado a partir de la maqueta: la tabla de colores es la suya.
 */
class MapFilterShader extends FlxShader
{
	@:glFragmentSource('
	#pragma header
	uniform float uSunset;
	uniform float uFog;
	uniform float uCold;
	uniform float uFrame;   // fotogramas de 80 ms, como la maqueta
	uniform vec2 uOrigin;   // arriba a la izquierda de la vista, en pixeles del mapa principal
	uniform vec2 uView;     // lo que se ve, en pixeles del mapa
	uniform vec2 uBF;       // donde esta BF, en pixeles del mapa principal
	uniform sampler2D uNoise;

	bool is(vec3 c, vec3 k) { return all(lessThan(abs(c - k), vec3(1.5))); }

	vec3 sunset(vec3 c)
	{
		vec3 r;
		if (is(c, vec3(13.0, 12.0, 13.0))) r = vec3(25.0, 9.0, 5.0);
		else if (is(c, vec3(14.0, 14.0, 15.0))) r = vec3(25.0, 9.0, 5.0);
		else if (is(c, vec3(16.0, 16.0, 16.0))) r = vec3(25.0, 9.0, 5.0);
		else if (is(c, vec3(240.0, 240.0, 240.0))) r = vec3(253.0, 252.0, 218.0);
		else if (is(c, vec3(240.0, 240.0, 239.0))) r = vec3(253.0, 252.0, 218.0);
		else if (is(c, vec3(248.0, 248.0, 248.0))) r = vec3(253.0, 252.0, 218.0);
		else if (is(c, vec3(240.0, 200.0, 168.0))) r = vec3(254.0, 228.0, 185.0);
		else if (is(c, vec3(240.0, 200.0, 167.0))) r = vec3(254.0, 228.0, 185.0);
		else if (is(c, vec3(192.0, 152.0, 120.0))) r = vec3(209.0, 137.0, 60.0);
		else if (is(c, vec3(192.0, 152.0, 119.0))) r = vec3(209.0, 137.0, 60.0);
		else if (is(c, vec3(120.0, 80.0, 48.0))) r = vec3(106.0, 33.0, 16.0);
		else if (is(c, vec3(120.0, 80.0, 49.0))) r = vec3(106.0, 33.0, 16.0);
		else if (is(c, vec3(200.0, 184.0, 152.0))) r = vec3(209.0, 137.0, 60.0);
		else if (is(c, vec3(184.0, 184.0, 200.0))) r = vec3(233.0, 165.0, 75.0);
		else if (is(c, vec3(152.0, 152.0, 160.0))) r = vec3(209.0, 137.0, 60.0);
		else if (is(c, vec3(104.0, 104.0, 112.0))) r = vec3(158.0, 72.0, 30.0);
		else if (is(c, vec3(48.0, 48.0, 56.0))) r = vec3(48.0, 37.0, 10.0);
		else if (is(c, vec3(184.0, 100.0, 100.0))) r = vec3(158.0, 60.0, 32.0);
		else if (is(c, vec3(148.0, 70.0, 72.0))) r = vec3(125.0, 47.0, 24.0);
		else if (is(c, vec3(112.0, 48.0, 52.0))) r = vec3(106.0, 33.0, 16.0);
		else if (is(c, vec3(56.0, 52.0, 56.0))) r = vec3(48.0, 37.0, 10.0);
		else if (is(c, vec3(232.0, 184.0, 128.0))) r = vec3(253.0, 187.0, 87.0);
		else if (is(c, vec3(148.0, 144.0, 56.0))) r = vec3(147.0, 109.0, 30.0);
		else if (is(c, vec3(124.0, 112.0, 32.0))) r = vec3(125.0, 91.0, 25.0);
		else if (is(c, vec3(96.0, 84.0, 24.0))) r = vec3(103.0, 68.0, 20.0);
		else if (is(c, vec3(148.0, 130.0, 42.0))) r = vec3(75.0, 53.0, 15.0);
		else if (is(c, vec3(184.0, 168.0, 104.0))) r = vec3(209.0, 137.0, 60.0);
		else if (is(c, vec3(200.0, 168.0, 96.0))) r = vec3(233.0, 165.0, 75.0);
		else if (is(c, vec3(152.0, 120.0, 56.0))) r = vec3(158.0, 72.0, 30.0);
		else if (is(c, vec3(96.0, 72.0, 24.0))) r = vec3(106.0, 33.0, 16.0);
		else if (is(c, vec3(232.0, 208.0, 144.0))) r = vec3(253.0, 187.0, 87.0);
		else if (is(c, vec3(136.0, 104.0, 192.0))) r = vec3(87.0, 33.0, 18.0);
		else if (is(c, vec3(112.0, 80.0, 168.0))) r = vec3(74.0, 26.0, 12.0);
		else if (is(c, vec3(168.0, 144.0, 208.0))) r = vec3(158.0, 72.0, 30.0);
		else if (is(c, vec3(72.0, 56.0, 112.0))) r = vec3(48.0, 37.0, 10.0);
		else if (is(c, vec3(72.0, 64.0, 104.0))) r = vec3(48.0, 37.0, 10.0);
		else if (is(c, vec3(208.0, 200.0, 240.0))) r = vec3(233.0, 165.0, 75.0);
		else if (is(c, vec3(136.0, 168.0, 208.0))) r = vec3(209.0, 137.0, 60.0);
		else if (is(c, vec3(80.0, 104.0, 152.0))) r = vec3(158.0, 72.0, 30.0);
		else if (is(c, vec3(48.0, 64.0, 104.0))) r = vec3(106.0, 33.0, 16.0);
		else if (is(c, vec3(208.0, 200.0, 208.0))) r = vec3(253.0, 187.0, 87.0);
		else if (is(c, vec3(224.0, 216.0, 232.0))) r = vec3(254.0, 228.0, 185.0);
		else if (is(c, vec3(236.0, 226.0, 232.0))) r = vec3(233.0, 165.0, 75.0);
		else if (is(c, vec3(184.0, 176.0, 232.0))) r = vec3(253.0, 187.0, 87.0);
		else if (is(c, vec3(176.0, 168.0, 224.0))) r = vec3(209.0, 137.0, 60.0);
		else if (is(c, vec3(200.0, 192.0, 240.0))) r = vec3(253.0, 187.0, 87.0);
		else if (is(c, vec3(216.0, 136.0, 104.0))) r = vec3(233.0, 142.0, 60.0);
		else if (is(c, vec3(184.0, 104.0, 72.0))) r = vec3(197.0, 122.0, 55.0);
		else if (is(c, vec3(152.0, 72.0, 40.0))) r = vec3(158.0, 72.0, 30.0);
		else if (is(c, vec3(120.0, 104.0, 72.0))) r = vec3(125.0, 47.0, 24.0);
		else if (is(c, vec3(248.0, 232.0, 176.0))) r = vec3(254.0, 228.0, 185.0);
		else if (is(c, vec3(64.0, 208.0, 32.0))) r = vec3(147.0, 109.0, 30.0);
		else if (is(c, vec3(64.0, 168.0, 32.0))) r = vec3(125.0, 91.0, 25.0);
		else if (is(c, vec3(64.0, 136.0, 32.0))) r = vec3(103.0, 68.0, 20.0);
		else if (is(c, vec3(216.0, 152.0, 96.0))) r = vec3(158.0, 72.0, 30.0);
		else if (is(c, vec3(0.0, 192.0, 112.0))) r = vec3(147.0, 109.0, 30.0);
		else if (is(c, vec3(0.0, 152.0, 88.0))) r = vec3(125.0, 91.0, 25.0);
		else if (is(c, vec3(0.0, 136.0, 80.0))) r = vec3(125.0, 91.0, 25.0);
		else if (is(c, vec3(0.0, 112.0, 64.0))) r = vec3(103.0, 68.0, 20.0);
		else if (is(c, vec3(0.0, 128.0, 80.0))) r = vec3(103.0, 68.0, 20.0);
		else if (is(c, vec3(0.0, 120.0, 72.0))) r = vec3(103.0, 68.0, 20.0);
		else if (is(c, vec3(0.0, 104.0, 64.0))) r = vec3(75.0, 53.0, 15.0);
		else if (is(c, vec3(0.0, 88.0, 56.0))) r = vec3(75.0, 53.0, 15.0);
		else if (is(c, vec3(0.0, 96.0, 56.0))) r = vec3(75.0, 53.0, 15.0);
		else if (is(c, vec3(0.0, 88.0, 48.0))) r = vec3(75.0, 53.0, 15.0);
		else if (is(c, vec3(0.0, 56.0, 40.0))) r = vec3(48.0, 37.0, 10.0);
		else if (is(c, vec3(0.0, 64.0, 40.0))) r = vec3(48.0, 37.0, 10.0);
		else if (is(c, vec3(0.0, 48.0, 32.0))) r = vec3(23.0, 17.0, 4.0);
		else if (is(c, vec3(16.0, 40.0, 32.0))) r = vec3(23.0, 17.0, 4.0);
		else if (is(c, vec3(16.0, 24.0, 32.0))) r = vec3(23.0, 17.0, 4.0);
		else if (is(c, vec3(8.0, 32.0, 24.0))) r = vec3(23.0, 17.0, 4.0);
		else if (is(c, vec3(232.0, 152.0, 96.0))) r = vec3(158.0, 72.0, 30.0);
		else if (is(c, vec3(168.0, 168.0, 128.0))) r = vec3(209.0, 137.0, 60.0);
		else if (is(c, vec3(240.0, 232.0, 200.0))) r = vec3(254.0, 228.0, 185.0);
		else if (is(c, vec3(168.0, 128.0, 112.0))) r = vec3(158.0, 72.0, 30.0);
		else if (is(c, vec3(248.0, 208.0, 184.0))) r = vec3(253.0, 187.0, 87.0);
		else if (is(c, vec3(216.0, 160.0, 144.0))) r = vec3(233.0, 165.0, 75.0);
		else if (is(c, vec3(248.0, 224.0, 208.0))) r = vec3(254.0, 228.0, 185.0);
		else if (is(c, vec3(232.0, 224.0, 184.0))) r = vec3(253.0, 187.0, 87.0);
		else if (is(c, vec3(40.0, 160.0, 40.0))) r = vec3(103.0, 68.0, 20.0);
		else if (is(c, vec3(88.0, 208.0, 88.0))) r = vec3(147.0, 109.0, 30.0);
		else if (is(c, vec3(136.0, 248.0, 136.0))) r = vec3(209.0, 137.0, 60.0);
		else if (is(c, vec3(64.0, 136.0, 247.0))) r = vec3(213.0, 98.0, 15.0);
		else if (is(c, vec3(216.0, 200.0, 168.0))) r = vec3(239.0, 158.0, 49.0);
		else if (is(c, vec3(64.0, 136.0, 248.0))) r = vec3(213.0, 98.0, 15.0);
		else if (c.r > 220.0 && c.b < 40.0) r = c; // los nodos amarillos y rojos no cambian
		else r = clamp(c * vec3(1.02, 0.80, 0.52) + vec3(22.0, 6.0, 0.0), 0.0, 255.0);
		return r;
	}

	float bayer2(vec2 a) { a = mod(floor(a), 2.0); return fract(a.x / 2.0 + a.y * a.y * 0.75); }

	float noise(vec2 p, float channel)
	{
		vec4 n = texture2D(uNoise, (mod(p, 256.0) + 0.5) / 256.0);
		return channel < 0.5 ? n.r : n.g;
	}

	vec3 scarlet(vec3 c, vec2 p)
	{
		float l = dot(c, vec3(0.3, 0.5, 0.2)) / 255.0;
		vec3 ramp;
		if (l < 0.2) ramp = mix(vec3(12.0, 2.0, 8.0), vec3(58.0, 4.0, 14.0), l / 0.2);
		else if (l < 0.5) ramp = mix(vec3(58.0, 4.0, 14.0), vec3(134.0, 14.0, 26.0), (l - 0.2) / 0.3);
		else if (l < 0.75) ramp = mix(vec3(134.0, 14.0, 26.0), vec3(226.0, 96.0, 70.0), (l - 0.5) / 0.25);
		else ramp = mix(vec3(226.0, 96.0, 70.0), vec3(255.0, 222.0, 190.0), (l - 0.75) / 0.25);
		bool node = c.r > 220.0 && c.b < 90.0 && c.g > 150.0;
		vec3 o = node ? c : c * 0.12 + ramp * 0.88;
		float k = noise(vec2(p.x + uFrame * 4.0, p.y * 2.0), 0.0) * 0.62 + noise(vec2(p.x - uFrame * 2.0, p.y * 2.0 + 40.0), 1.0) * 0.38;
		k = clamp((k - 0.44) / 0.26, 0.0, 1.0);
		vec2 d = p - uBF;
		k *= clamp((length(vec2(d.x, d.y * 1.2)) - 14.0) / 34.0, 0.15, 1.0); // un claro alrededor de BF
		float dither = bayer2(p) + bayer2(floor(p / 2.0)) / 4.0; // cuatro densidades, tramadas como en SNES
		k = floor(k * 4.0 + dither) / 4.0;
		float alpha = clamp(k, 0.0, 1.0) * 0.62;
		return o * (1.0 - alpha) + vec3(226.0, 58.0, 66.0) * alpha;
	}

	float steps(float t) { return floor(t * 10.0 + 0.5) / 10.0; }

	void main()
	{
		vec4 tex = flixel_texture2D(bitmap, openfl_TextureCoordv);
		vec3 c = floor(tex.rgb * 255.0 + 0.5);
		vec2 p = uOrigin + floor(openfl_TextureCoordv * uView);
		if (uSunset > 0.0) c = mix(c, sunset(c), steps(uSunset));
		if (uFog > 0.0) c = mix(c, scarlet(c, p), steps(uFog));
		if (uCold > 0.0) c = mix(c, clamp(c * vec3(0.76, 0.84, 0.92) + vec3(26.0, 30.0, 40.0), 0.0, 255.0), steps(uCold));
		gl_FragColor = vec4(floor(c) / 255.0, tex.a);
	}
	')
	public function new()
	{
		super();
		uSunset.value = [0];
		uFog.value = [0];
		uCold.value = [0];
		uFrame.value = [0];
		uOrigin.value = [0, 0];
		uView.value = [222, 166];
		uBF.value = [0, 0];
		uNoise.input = Paths.image('overworld/filter_noise').bitmap;
	}
}
