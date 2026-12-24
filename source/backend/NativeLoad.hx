package backend;

import openfl.display.BitmapData;
import openfl.media.Sound;
#if cpp
import cpp.vm.Gc;
import sys.thread.Mutex;
#end

/**
 * Lee imagenes y sonidos desde un hilo sin que el juego se quede parado (23/12/2026).
 *
 * El fallo es de lime 8.1.2: sus funciones nativas guardan los datos bajo un candado propio (`Bytes`) y, con el cogido, reservan memoria de Haxe. Si en ese momento
 * toca limpiar memoria, ese hilo se para con el candado puesto; los demas lo esperan sin avisar al GC, y el GC los espera a ellos: todos los hilos quietos para
 * siempre. Le pasaba a la carga de una cancion (Kinemorto, 12 de 40; Godrays, 1 de unas 230). Se ve con `tools/crash_dump.py --colgado`.
 *
 * Aqui el GC no se dispara mientras haya algun hilo dentro de lime. Cada `CLEAN_EVERY` bytes leidos no entra nadie mas, y el ultimo en salir limpia.
 * Todo lo que un hilo que no sea el principal le pida a lime va por aqui.
 */
class NativeLoad
{
	static inline final CLEAN_EVERY:Float = 256 * 1024 * 1024;

	#if cpp
	static final gate:Mutex = new Mutex();
	static var inside:Int = 0;
	static var bytes:Float = 0;
	static var cleaning:Bool = false;
	#end

	public static function bitmap(file:String):BitmapData
		return guarded(() -> BitmapData.fromFile(file), b -> b.width * b.height * 4.0);

	public static function sound(file:String):Sound
		return guarded(() -> Sound.fromFile(file), s -> s.length * 176.4); // 44100 Hz, estereo, 16 bits

	/** Limpia la memoria ahora; si hay hilos leyendo, en cuanto salgan. En lugar de `System.gc()` y `Gc.run`. */
	public static function collect(compact:Bool = false)
	{
		#if cpp
		gate.acquire();
		if (inside > 0) cleaning = true;
		else
		{
			Gc.run(true);
			if (compact) Gc.compact();
		}
		gate.release();
		#end
	}

	static function guarded<T>(load:Void->T, size:T->Float):T
	{
		enter();
		var result:T = null;
		try
		{
			result = load();
		}
		catch (e:haxe.Exception)
		{
			leave(0);
			throw e;
		}
		leave(result == null ? 0 : size(result));
		return result;
	}

	static function enter()
	{
		#if cpp
		gate.acquire();
		while (cleaning)
		{
			gate.release();
			Sys.sleep(0.001);
			gate.acquire();
		}
		if (inside++ == 0) Gc.enable(false);
		gate.release();
		// si ya habia una limpieza en marcha, espera a que acabe
		Gc.enterGCFreeZone();
		Gc.exitGCFreeZone();
		#end
	}

	static function leave(read:Float)
	{
		#if cpp
		gate.acquire();
		bytes += read;
		if (bytes > CLEAN_EVERY) cleaning = true;
		if (--inside == 0)
		{
			if (cleaning) Gc.run(false); // los que esperan en `gate` no estorban al GC: Mutex.acquire lo avisa
			bytes = cleaning ? 0 : bytes;
			cleaning = false;
			Gc.enable(true);
		}
		gate.release();
		#end
	}
}
