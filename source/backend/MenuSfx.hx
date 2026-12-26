package backend;

/**
 * Los sonidos de los menus (25/12/2026, él: «estandarizar los sound effects de selección de menú»): moverse, aceptar, volver y «no se puede», los
 * mismos del menu principal y del Freeplay (Touhou 11, `tools/ports/touhou_menu_sfx.py`). Cualquier menu o pausa nuevo los usa.
 * Se quedan con los suyos los menus de estilo Undertale (cajas de Raymond, tiendas, mapa) y las pausas de un mod con sonidos propios.
 */
class MenuSfx
{
	public static inline final MOVE:String = 'touhou/menu_select';
	public static inline final OK:String = 'touhou/menu_ok';
	public static inline final BACK:String = 'touhou/menu_cancel';
	public static inline final WRONG:String = 'touhou/menu_invalid';

	public static inline function move(volume:Float = 0.6)
		FlxG.sound.play(Paths.sound(MOVE), volume);

	public static inline function ok(volume:Float = 0.8)
		FlxG.sound.play(Paths.sound(OK), volume);

	public static inline function back(volume:Float = 0.8)
		FlxG.sound.play(Paths.sound(BACK), volume);

	public static inline function wrong(volume:Float = 0.8)
		FlxG.sound.play(Paths.sound(WRONG), volume);
}
