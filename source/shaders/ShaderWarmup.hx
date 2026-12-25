package shaders;

import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.group.FlxSpriteGroup.FlxTypedSpriteGroup;
import openfl.display.Shader;
import openfl.filters.ShaderFilter;

/**
 * Compila los shaders durante la carga (25/12/2026). OpenFL no los compila al crearlos sino la primera vez que se dibujan: los de algo que aparece a mitad
 * de una cancion la dejaban parada hasta un segundo, con las notas llegando (Fantasy Girl, al pasar a Rolling Girl). Cada programa se guarda por su codigo
 * en el contexto, asi que compilarlo una vez vale para todos los que se creen despues con el mismo.
 */
class ShaderWarmup
{
	/** Lo de un escenario: los shaders de sus campos y los de todo lo que hay en `state`, se vea o no, y en las camaras. */
	public static function all(state:flixel.FlxState, owners:Array<Dynamic>)
	{
		if (FlxG.stage == null || FlxG.stage.context3D == null) return;
		for (cam in FlxG.cameras.list) if (cam.filters != null) for (filter in cam.filters) value(filter);
		for (basic in state.members) member(basic);
		for (owner in owners)
			if (owner != null)
				for (field in Type.getInstanceFields(Type.getClass(owner)))
				{
					var it:Dynamic = Reflect.field(owner, field);
					if (Std.isOfType(it, Array)) for (one in (it : Array<Dynamic>)) value(one);
					else value(it);
				}
	}

	public static function one(shader:Shader)
	{
		if (shader == null || FlxG.stage == null || FlxG.stage.context3D == null) return;
		@:privateAccess
		{
			if (shader.program != null) return;
			shader.__context = FlxG.stage.context3D;
			shader.__init();
		}
	}

	static function value(it:Dynamic)
	{
		if (it == null) return;
		if (Std.isOfType(it, Shader)) one(it);
		else if (Std.isOfType(it, ShaderFilter)) one((it : ShaderFilter).shader);
		else if (Std.isOfType(it, FlxSprite)) one((it : FlxSprite).shader);
	}

	static function member(basic:flixel.FlxBasic)
	{
		if (basic == null) return;
		if (Std.isOfType(basic, FlxTypedGroup)) for (inner in (cast basic : FlxTypedGroup<flixel.FlxBasic>).members) member(inner);
		else if (Std.isOfType(basic, FlxTypedSpriteGroup)) for (inner in (cast basic : FlxTypedSpriteGroup<FlxSprite>).members) member(inner);
		else value(basic);
	}
}
