package backend;

import flixel.input.gamepad.FlxGamepadInputID;
import flixel.input.keyboard.FlxKey;

/**
 * Las leyendas de teclas del danmaku (22/12/2026, bloque 1 de la auditoria de UX, `docs/AUDITORIA_UX_DANMAKU.md`): lo que dicen el panel de la derecha y los
 * menus (elegir jugable, EXTRAS) son **las teclas que funcionan** en ese momento, leidas de lo que tiene puesto el jugador, y cambian a los botones del mando
 * si lo ultimo que se uso fue un mando (`Controls.controllerMode`). Los nombres de los botones son los de Psych (`InputFormatter.getGamepadName`: LB/RB en
 * un mando de Xbox, L1/R1 en uno de PlayStation...); los nombres de un grupo de cuatro (flechas, cruceta) son de aqui.
 */
class DanmakuKeys
{
	#if debug
	/** `-dm-pad` (solo debug): como si lo ultimo usado fuera un mando, para capturar las leyendas sin tener uno. */
	public static var forcePad:Bool = false;
	#end

	/** Lo ultimo que se uso fue un mando. */
	public static function pad():Bool
	{
		#if debug
		if (forcePad) return true;
		#end
		return Controls.instance != null && Controls.instance.controllerMode;
	}

	static function keyList(action:String):Array<FlxKey>
	{
		var out:Array<FlxKey> = [];
		var binds:Array<FlxKey> = ClientPrefs.keyBinds.get(action);
		if (binds != null) for (k in binds) if (k != FlxKey.NONE) out.push(k);
		return out;
	}

	static function buttonList(action:String):Array<FlxGamepadInputID>
	{
		var out:Array<FlxGamepadInputID> = [];
		var binds:Array<FlxGamepadInputID> = ClientPrefs.gamepadBinds.get(action);
		if (binds != null) for (b in binds) if (b != FlxGamepadInputID.NONE) out.push(b);
		return out;
	}

	static inline function keyName(k:FlxKey):String
		return InputFormatter.getKeyName(k).toUpperCase();

	static inline function buttonName(b:FlxGamepadInputID):String
		return InputFormatter.getGamepadName(b).toUpperCase();

	static function join(names:Array<String>):String
		return names.length > 0 ? names.join(' / ') : '---';

	/** Las teclas (o botones) de una accion, p. ej. `Z / J` o `A / RT`. */
	public static function names(action:String):String
		return pad() ? join([for (b in buttonList(action)) buttonName(b)]) : join([for (k in keyList(action)) keyName(k)]);

	/** Solo la primera tecla (o boton) de una accion, p. ej. `SHIFT`: para las frases de ayuda («Hold SHIFT: ...»). */
	public static function one(action:String):String
	{
		var all:Array<String> = pad() ? [for (b in buttonList(action)) buttonName(b)] : [for (k in keyList(action)) keyName(k)];
		return all.length > 0 ? all[0] : '---';
	}

	/** Las cuatro direcciones por juego de teclas (o de botones): `ARROWS`, `WASD`, `D-PAD`, `L STICK` o las cuatro sueltas. `who`: 'dm' o 'soul'. */
	public static function move(who:String = 'dm'):String
	{
		var dirs:Array<String> = [for (way in ['up', 'left', 'down', 'right']) '${who}_$way'];
		var sets:Array<String> = [];
		for (slot in 0...2)
		{
			if (pad())
			{
				var buttons:Array<FlxGamepadInputID> = [];
				for (d in dirs)
				{
					var binds:Array<FlxGamepadInputID> = ClientPrefs.gamepadBinds.get(d);
					buttons.push(binds != null && binds.length > slot ? binds[slot] : FlxGamepadInputID.NONE);
				}
				if (buttons.contains(FlxGamepadInputID.NONE)) continue;
				if (buttons[0] == FlxGamepadInputID.DPAD_UP && buttons[1] == FlxGamepadInputID.DPAD_LEFT && buttons[2] == FlxGamepadInputID.DPAD_DOWN
					&& buttons[3] == FlxGamepadInputID.DPAD_RIGHT) sets.push('D-PAD');
				else if (buttons[0] == FlxGamepadInputID.LEFT_STICK_DIGITAL_UP && buttons[1] == FlxGamepadInputID.LEFT_STICK_DIGITAL_LEFT
					&& buttons[2] == FlxGamepadInputID.LEFT_STICK_DIGITAL_DOWN && buttons[3] == FlxGamepadInputID.LEFT_STICK_DIGITAL_RIGHT) sets.push('L STICK');
				else sets.push([for (b in buttons) buttonName(b)].join(' '));
				continue;
			}
			var keys:Array<FlxKey> = [];
			for (d in dirs)
			{
				var binds:Array<FlxKey> = ClientPrefs.keyBinds.get(d);
				keys.push(binds != null && binds.length > slot ? binds[slot] : FlxKey.NONE);
			}
			if (keys.contains(FlxKey.NONE)) continue;
			if (keys[0] == FlxKey.UP && keys[1] == FlxKey.LEFT && keys[2] == FlxKey.DOWN && keys[3] == FlxKey.RIGHT) sets.push('ARROWS');
			else if (keys[0] == FlxKey.W && keys[1] == FlxKey.A && keys[2] == FlxKey.S && keys[3] == FlxKey.D) sets.push('WASD');
			else sets.push([for (k in keys) keyName(k)].join(' '));
		}
		return sets.length > 0 ? sets.join(' / ') : '---';
	}

	/**
	 * Como se pausa. Con teclado: las teclas de pausa; **en el dialogo, solo las que no aceptan** (ENTER pasa la linea, ESC pausa). Con mando: START; en el
	 * dialogo, START pasa la linea, asi que se pausa con SELECT o manteniendo START (`DanmakuState.pauseRequested`).
	 */
	public static function pause(talk:Bool):String
	{
		if (pad())
		{
			var start:String = join([for (b in buttonList('pause')) buttonName(b)]);
			return talk ? buttonName(FlxGamepadInputID.BACK) + ' / HOLD ' + start : start;
		}
		var accept:Array<FlxKey> = keyList('accept');
		return join([for (k in keyList('pause')) if (!talk || !accept.contains(k)) keyName(k)]);
	}

	/** Lo que pasa la linea del dialogo: ENTER (o la tecla de aceptar que haya, menos la de Esquivar) y la primera de disparar; con mando, los botones de aceptar. */
	public static function nextLine():String
	{
		if (pad()) return join([for (b in buttonList('accept')) buttonName(b)]);
		var dodge:Array<FlxKey> = keyList('dodge');
		var out:Array<String> = [for (k in keyList('accept')) if (!dodge.contains(k)) keyName(k)];
		var shoot:Array<FlxKey> = keyList('dm_shoot');
		if (shoot.length > 0 && !out.contains(keyName(shoot[0]))) out.push(keyName(shoot[0]));
		return join(out);
	}

	/** La tecla (o boton) que acepta en los menus: ENTER si lo tiene puesto, si no la primera; con mando, la primera. */
	public static function accept():String
		return first('accept', FlxKey.ENTER);

	/** La que vuelve atras en los menus: ESC si lo tiene puesto, si no la primera. */
	public static function back():String
		return first('back', FlxKey.ESCAPE);

	static function first(action:String, preferred:FlxKey):String
	{
		if (pad())
		{
			var b:Array<FlxGamepadInputID> = buttonList(action);
			return b.length > 0 ? buttonName(b[0]) : '---';
		}
		var k:Array<FlxKey> = keyList(action);
		if (k.contains(preferred)) return keyName(preferred);
		return k.length > 0 ? keyName(k[0]) : '---';
	}
}
