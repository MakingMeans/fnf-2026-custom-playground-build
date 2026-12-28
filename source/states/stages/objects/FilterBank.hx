package states.stages.objects;

import flixel.FlxCamera;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

typedef BankedFilter =
{
	name:String,
	shader:ErrorHandledRuntimeShader,
	filter:ShaderFilter,
	uniform:String,
	neutral:Float,
	value:Float,
	cams:Array<FlxCamera>,
	apply:Float->Void,
	on:Bool
}

/**
 * Los filtros de pantalla de una cancion, puestos solo mientras hacen algo (el FilterPruner de Vs Sonic.exe): cada uno
 * tiene un valor y uno neutro, y con el neutro no esta en la camara, que asi no gasta una pasada de dibujo. El orden es el de `add`.
 * Lo usan FateStage y YourselfStage. Sin shaders (o en baja calidad) no se crea.
 */
class FilterBank
{
	var play:PlayState;
	var filters:Array<BankedFilter> = [];
	var tweens:Map<String, FlxTween> = [];

	public function new(play:PlayState) this.play = play;

	/**
	 * @param uniform  el valor que mueve `set`; null = no tiene (con 1 se pone y con 0 se quita)
	 * @param apply    en vez de escribir `uniform`, lo que haya que hacer con el valor
	 */
	public function add(name:String, file:String, uniform:String, neutral:Float, cams:Array<FlxCamera>, ?apply:Float->Void):ErrorHandledRuntimeShader
	{
		var shader = play.createRuntimeShader(file);
		if (uniform != null) shader.setFloat(uniform, neutral);
		filters.push({name: name, shader: shader, filter: new ShaderFilter(shader), uniform: uniform, neutral: neutral, value: neutral,
			cams: cams, apply: apply, on: false});
		return shader;
	}

	function find(name:String):BankedFilter
	{
		for (f in filters) if (f.name == name) return f;
		return null;
	}

	public function shader(name:String):ErrorHandledRuntimeShader
	{
		var f = find(name);
		return f != null ? f.shader : null;
	}

	public function get(name:String):Float
	{
		var f = find(name);
		return f != null ? f.value : 0;
	}

	public function set(name:String, value:Float)
	{
		var f = find(name);
		if (f == null || f.value == value) return;
		f.value = value;
		if (f.apply != null) f.apply(value);
		else if (f.uniform != null) f.shader.setFloat(f.uniform, value);
		var on:Bool = Math.abs(value - f.neutral) > 0.0005;
		if (on == f.on) return;
		f.on = on;
		refresh();
	}

	/** De `from` (null = donde este) a `to` en `time` segundos; el que hubiera en marcha se corta. */
	public function tween(name:String, from:Null<Float>, to:Float, time:Float, ?ease:Float->Float)
	{
		var old = tweens.get(name);
		if (old != null) old.cancel();
		if (find(name) == null) return;
		if (from == null) from = get(name);
		set(name, from);
		tweens.set(name, FlxTween.num(from, to, Math.max(0.001, time / play.playbackRate), {ease: ease}, function(v:Float) set(name, v)));
	}

	public function stop(name:String, value:Float)
	{
		var old = tweens.get(name);
		if (old != null) old.cancel();
		set(name, value);
	}

	function refresh()
	{
		var cams:Array<FlxCamera> = [];
		for (f in filters) for (cam in f.cams) if (!cams.contains(cam)) cams.push(cam);
		for (cam in cams) cam.filters = [for (f in filters) if (f.on && f.cams.contains(cam)) f.filter];
	}

	/** Todos fuera (game over). */
	public function clear()
	{
		for (t in tweens) t.cancel();
		for (f in filters) f.on = false;
		refresh();
	}
}
