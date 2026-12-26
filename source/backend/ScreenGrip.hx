package backend;

import lime.ui.KeyCode;
import lime.ui.KeyModifier;

/**
 * La pantalla es de Raymond (el usuario, 25/12/2026, docs/specs/raymond.md): desde que se presenta, el juego va siempre a pantalla completa. Ni la opcion
 * de Opciones ni Alt+Enter lo cambian; Alt+Tab, Alt+F4 y la tecla Windows no se tocan nunca. Pasa solo a ventana mientras alguien lo pide (`release`):
 * cuando ella agarra la ventana, cuando toca el PC y con su programa abierto. Antes de que aparezca, elige el jugador, y esa eleccion se guarda.
 * Las pruebas (Main.isTestRun) no se fuerzan, salvo con -grip.
 * Quien la pide en ventana la tiene en ventana aunque aun no sea de ella, y al devolverla vuelve a como estaba (25/12/2026).
 */
class ScreenGrip
{
	/** Quien necesita ahora el juego en ventana. */
	static var windowed:Array<String> = [];
	/** Estaba a pantalla completa cuando la pidieron sin ser aun de ella: al devolverla, vuelve. */
	static var wasFull:Bool = false;
	/** Veces que se ha intentado quitar en esta sesion: ella contesta a cada una. */
	static var tries:Int = 0;

	public static function owned():Bool
	{
		if ((Main.isTestRun() || EventSave.quiet) && !Sys.args().contains('-grip')) return false;
		return FlxG.save.data != null && Raymond.phase > Raymond.NONE;
	}

	/** Main, al arrancar. */
	public static function boot()
	{
		FlxG.signals.preUpdate.add(update);
		FlxG.stage.window.onKeyDown.add(function(key:KeyCode, modifier:KeyModifier)
		{
			if (modifier.altKey && (key == KeyCode.RETURN || key == KeyCode.NUMPAD_ENTER) && owned()) FlxG.stage.window.onKeyDown.cancel();
		});
	}

	static function update()
	{
		if (!owned()) return;
		var full:Bool = windowed.length < 1;
		if (FlxG.fullscreen != full) FlxG.fullscreen = full;
	}

	/** Pasa a ventana hasta que ese mismo la devuelva. */
	public static function release(who:String)
	{
		if (!windowed.contains(who)) windowed.push(who);
		if (!owned() && FlxG.fullscreen)
		{
			wasFull = true;
			FlxG.fullscreen = false;
		}
		update();
	}

	public static function take(who:String)
	{
		if (!windowed.remove(who)) return;
		if (windowed.length < 1 && wasFull)
		{
			wasFull = false;
			if (!owned()) FlxG.fullscreen = true;
		}
		update();
	}

	/** Ya esta de verdad en ventana (con su barra de titulo), no solo pedido. */
	public static function inWindow():Bool
		return !FlxG.fullscreen && Native.hasCaption();

	/** Lo que eligio el jugador se sigue guardando solo mientras la pantalla es suya. */
	public static function remember()
	{
		if (FlxG.save.data != null && !owned() && windowed.length < 1) FlxG.save.data.fullscreen = FlxG.fullscreen;
	}

	/** Lo que dice al intentar quitarla en Opciones: la primera vez, una; despues, otras, y al final, amenazas. */
	public static function refusal():Array<Raymond.RaymondLine>
	{
		tries++;
		if (tries == 1) return Raymond.lines('screen_first');
		var list:Array<Raymond.RaymondLine> = Raymond.lines(tries < 4 ? 'screen_again' : 'threats');
		return [list[(tries < 4 ? tries - 2 : tries - 4) % list.length]];
	}
}
