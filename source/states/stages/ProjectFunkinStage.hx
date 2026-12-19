package states.stages;

import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * Lo comun de Hatsune Miku: Project Funkin (mod de Psych 0.7.2; tools/ports/project_funkin.py): imagenes reducidas, el
 * filtro de color del mod (test.frag) en el juego y en el HUD, las dos franjas negras, el degradado (blend.frag) y el
 * negro del final. Cada cancion, en su clase: FutureSoundStage y FantasyGirlStage (esta, sobre el ConcertStage que tambien
 * usan las dos del pack Vocaloid con Miku).
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class ProjectFunkinStage extends BaseStage
{
	static inline final KEY:String = 'project-funkin';

	var play(get, never):PlayState;
	inline function get_play():PlayState return PlayState.instance;

	/** nombre -> cuanto se redujo su textura (data/project-funkin/textures.json). */
	var factors:Dynamic;
	var endBlack:FlxSprite;

	override function create()
	{
		factors = {};
		var path:String = Paths.json('$KEY/textures');
		var raw:String = #if sys sys.FileSystem.exists(path) ? sys.io.File.getContent(path) : #end openfl.utils.Assets.exists(path) ? openfl.utils.Assets.getText(path) : null;
		if (raw != null) factors = haxe.Json.parse(raw);

		setGameShader(true);
		setShader(camHUD, true);
	}

	// ------------------------------------------------------------------ sprites
	/** Imagen (o atlas, con el prefijo de su animacion "loop") como la pondria el Lua: escala y luego updateHitbox. */
	function sprite(name:String, x:Float, y:Float, scroll:Float = 1, scaleX:Float = 1, scaleY:Float = 1, ?prefix:String,
		loop:Bool = false):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		if (prefix == null) spr.loadGraphic(Paths.image('$KEY/$name'));
		else
		{
			spr.frames = Paths.getSparrowAtlas('$KEY/$name');
			spr.animation.addByPrefix('loop', prefix, 24, loop);
			spr.animation.play('loop');
		}
		var factor:Null<Float> = Reflect.field(factors, name);
		if (factor == null) factor = 1;
		spr.scale.set(scaleX / factor, scaleY / factor);
		spr.updateHitbox();
		spr.scrollFactor.set(scroll, scroll);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}

	/** Rectangulo liso de dos pantallas, centrado y quieto (los FLASH, startBlack y endBlack del Lua). */
	function cover(color:FlxColor, alpha:Float, camera:FlxCamera):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, color);
		spr.scale.set(FlxG.width * 2, FlxG.height * 2);
		spr.updateHitbox();
		spr.screenCenter();
		spr.scrollFactor.set();
		spr.alpha = alpha;
		spr.cameras = [camera];
		return spr;
	}

	/** Las dos franjas negras del HUD, por detras de las flechas. */
	function addBars()
	{
		for (y in [-10, 630])
		{
			var bar:FlxSprite = new FlxSprite(-360, y).makeGraphic(1, 1, FlxColor.BLACK);
			bar.scale.set(2000, 100);
			bar.updateHitbox();
			bar.scrollFactor.set();
			bar.cameras = [camHUD];
			add(bar);
		}
	}

	/** El degradado de luz del concierto, por delante de todo. */
	function makeGradient():FlxSprite
	{
		var gradient:FlxSprite = sprite('grad', -283.5, -185, 0.6, 1.2, 1.26); // centrado antes de escalarlo, como el Lua
		gradient.alpha = 0.75;
		blend(gradient, 'blend');
		return gradient;
	}

	function blend(spr:FlxSprite, name:String)
		if (ClientPrefs.data.shaders) spr.shader = play.createRuntimeShader('$KEY-$name');

	// ------------------------------------------------------------------ camaras
	function setGameShader(on:Bool) setShader(camGame, on);

	function setShader(camera:FlxCamera, on:Bool)
	{
		if (!on || !ClientPrefs.data.shaders)
		{
			camera.filters = null;
			return;
		}
		var shader:ErrorHandledRuntimeShader = play.createRuntimeShader('$KEY-color');
		camera.filters = [new ShaderFilter(shader)];
	}

	function flash(camera:FlxCamera, duration:Float)
		if (ClientPrefs.data.flashing) camera.flash(FlxColor.WHITE, duration, null, true);

	override function eventCalled(eventName:String, value1:String, value2:String, flValue1:Null<Float>, flValue2:Null<Float>, strumTime:Float)
	{
		switch (eventName)
		{
			case 'Flash': flash(camGame, flValue1 == null ? 1 : flValue1);
			case 'ending': FlxTween.tween(endBlack, {alpha: 1}, 0.8, {ease: FlxEase.quadInOut});
		}
	}
}
