package shaders;

import flixel.system.FlxAssets.FlxShader;

/** El mapa borracho (W5, objects/events/CherryHand): cada fila de pixeles del mapa se va un poco a un lado. */
class SwayShader extends FlxShader
{
	@:glFragmentSource('
	#pragma header
	uniform float uAmount; // pixeles del mapa
	uniform float uClock;
	uniform float uZoom;

	void main()
	{
		vec2 size = openfl_TextureSize / uZoom;
		float row = floor(openfl_TextureCoordv.y * size.y);
		float shift = floor(uAmount * sin(row / 17.0 + uClock * 3.3) + 0.5);
		vec2 uv = openfl_TextureCoordv;
		uv.x = fract(uv.x - shift / size.x);
		gl_FragColor = flixel_texture2D(bitmap, uv);
	}
	')
	public function new(zoom:Float)
	{
		super();
		uZoom.value = [zoom];
		set(0, 0);
	}

	public function set(amount:Float, clock:Float)
	{
		uAmount.value = [amount];
		uClock.value = [clock];
	}
}
