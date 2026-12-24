package states.stages.objects;

import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Dos efectos de pantalla por golpes para los escenarios con efectos "de Red Terror" (Glitcher 2026, Mortal Dash y Space Girl; 22/12/2026):
 *  - aberracion cromatica (`shaders/endless-us-chromabber.frag`, el mismo de Red Terror): `chromatic(cantidad)` la sube de golpe y baja sola.
 *  - cortes de imagen que se desplazan de lado (`dustin-glitching.frag`): `glitch(cantidad, segundos)`.
 * Los filtros solo estan puestos en la camara mientras hay algo que ver (cada filtro de camara cuesta memoria, y la RAM va justa).
 * Sin shaders en las opciones, no hace nada. `update()` va en el update del escenario, despues de lo suyo.
 */
class ScreenFx
{
	var cams:Array<FlxCamera>;
	var chrom:ErrorHandledRuntimeShader;
	var glitchShader:ErrorHandledRuntimeShader;
	var chromAmount:Float = 0;
	var glitchAmount:Float = 0;
	var glitchTime:Float = 0;
	var clock:Float = 0;
	var chromOn:Bool = false;
	var glitchOn:Bool = false;
	/** Los dos filtros de esta clase en cada camara: al rehacer la lista solo se quitan y ponen estos; los que ponga el escenario (el
		blanco y negro de Space Girl) se respetan, aunque los ponga despues de crear esto. */
	var mine:Array<Array<BitmapFilter>>;
	/** Nunca mas que esto de cromatica (con mucha se lee mal). */
	public var maxChrom:Float = 0.8;

	public function new(play:PlayState, cams:Array<FlxCamera>)
	{
		this.cams = cams;
		mine = [for (cam in cams) []];
		if (!ClientPrefs.data.shaders) return;
		chrom = play.createRuntimeShader('endless-us-chromabber');
		chrom.setFloat('amount', 0);
		glitchShader = play.createRuntimeShader('dustin-glitching');
		glitchShader.setFloat('AMT', 0);
		glitchShader.setFloat('SPEED', 1);
		glitchShader.setFloat('iTime', 0);
	}

	public function chromatic(amount:Float)
		chromAmount = Math.max(chromAmount, Math.min(amount, maxChrom));

	/** Cortes de imagen: `amount` (0 a 0,3; mas es muy bestia) durante `seconds`. */
	public function glitch(amount:Float, seconds:Float)
	{
		glitchAmount = Math.max(glitchAmount, amount);
		glitchTime = Math.max(glitchTime, seconds);
	}

	public function update(elapsed:Float)
	{
		if (chrom == null) return;
		clock += elapsed;
		chromAmount = chromAmount * Math.exp(-elapsed * 5);
		var cOn:Bool = chromAmount > 0.01;
		if (cOn) chrom.setFloat('amount', chromAmount);
		glitchTime -= elapsed;
		var gOn:Bool = glitchTime > 0 && glitchAmount > 0.001;
		if (gOn)
		{
			glitchShader.setFloat('AMT', glitchAmount);
			glitchShader.setFloat('iTime', clock);
		}
		else glitchAmount = 0;
		var changed:Bool = cOn != chromOn || gOn != glitchOn;
		chromOn = cOn;
		glitchOn = gOn;
		if (cOn)
			for (i => cam in cams) // otro puede haber rehecho los filtros de la camara y quitado los nuestros
				if (mine[i].length > 0 && (cam.filters == null || cam.filters.indexOf(mine[i][0]) < 0)) changed = true;
		if (changed) rebuild();
	}

	/** Los filtros de la camara que no son nuestros y, detras, los nuestros que tocan. */
	function rebuild()
	{
		for (i => cam in cams)
		{
			var list:Array<BitmapFilter> = cam.filters == null ? [] : cam.filters.filter(function(f:BitmapFilter) return mine[i].indexOf(f) < 0);
			mine[i] = [];
			if (chromOn) mine[i].push(new ShaderFilter(chrom));
			if (glitchOn) mine[i].push(new ShaderFilter(glitchShader));
			for (f in mine[i]) list.push(f);
			cam.filters = list.length > 0 ? list : null;
		}
	}

	/** Al cerrar la escena (o al abrir el game over): los filtros como estaban. */
	public function clear()
	{
		chromOn = glitchOn = false;
		chromAmount = glitchAmount = glitchTime = 0;
		rebuild();
	}
}
