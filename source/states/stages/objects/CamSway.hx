package states.stages.objects;

import flixel.FlxObject;

/**
 * Desplazamiento extra del punto al que sigue la camara (`camFollow`), encima de lo que ponga cada escenario o evento (22/12/2026, efectos
 * de camara de Glitcher 2026, Mortal Dash, Space Girl y Bird Brain). `x` e `y` los escribe el escenario; `apply` va despues de que la
 * camara haya puesto su punto (cada fotograma): si nadie lo ha movido desde la vez anterior, parte de lo que dejo ella; si alguien lo
 * ha movido (un evento de camara), parte del punto nuevo. Asi no se acumula ni pelea con los eventos.
 */
class CamSway
{
	public var x:Float = 0;
	public var y:Float = 0;
	var baseX:Float = 0;
	var baseY:Float = 0;
	var lastX:Float = 0;
	var lastY:Float = 0;
	var started:Bool = false;
	/** Fraccion que se suma al zoom por defecto (la respiracion lenta del zoom): 0,01 = 1 %. */
	public var zoom:Float = 0;
	var baseZoom:Float = 1;
	var lastZoom:Float = 1;
	var zoomStarted:Bool = false;

	public function new() {}

	public function apply(follow:FlxObject)
	{
		if (!started || follow.x != lastX || follow.y != lastY)
		{
			baseX = follow.x;
			baseY = follow.y;
		}
		started = true;
		follow.x = lastX = baseX + x;
		follow.y = lastY = baseY + y;
	}

	/**
	 * El zoom que persigue Psych (`defaultCamZoom`) con `zoom` de mas, igual de robusto con los eventos que cambian el zoom por su cuenta. Solo
	 * para los escenarios donde Psych lleva el zoom (los de Codename): multiplicar `camGame.zoom` a mano se acumularia con cada fotograma.
	 */
	public function applyZoom(play:PlayState)
	{
		if (!zoomStarted || play.defaultCamZoom != lastZoom) baseZoom = play.defaultCamZoom;
		zoomStarted = true;
		play.defaultCamZoom = lastZoom = baseZoom * (1 + zoom);
	}
}
