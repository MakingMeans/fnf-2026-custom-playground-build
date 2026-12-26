package objects.events;

import flixel.system.FlxAssets.FlxShader;

/**
 * El calor que ondula (W13, objects/events/WorldFire): cada linea del mapa se corre un pixel o dos a un lado y a otro, como el desplazamiento por lineas de
 * Mega Drive. Va en la camara del mapa, cuya vista son 222 x 166 pixeles suyos: asi sale igual con cualquier tamano de ventana.
 */
class HeatShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header
		uniform float uTime;
		uniform float uPower;

		void main()
		{
			vec2 uv = openfl_TextureCoordv;
			float line = floor(uv.y * 166.0);
			uv.x += floor(sin(line * 0.32 - uTime * 9.0) * uPower + 0.5) / 222.0;
			gl_FragColor = flixel_texture2D(bitmap, uv);
		}
	')
	public function new()
	{
		super();
		set(0, 0);
	}

	/** `power`: cuantos pixeles del mapa se corre cada linea. */
	public function set(time:Float, power:Float)
	{
		uTime.value = [time];
		uPower.value = [power];
	}
}
