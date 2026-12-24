package states.stages.objects;

import backend.NativeLoad;
import flixel.graphics.FlxGraphic;
import openfl.display.BitmapData;
#if target.threaded
import sys.thread.Deque;
import sys.thread.Thread;
#end

typedef DecodedImage =
{
	var key:String;
	var bitmap:BitmapData;
}

/**
 * Carga de imagenes a mitad de cancion sin parones (17/11/2026; la usa Cataclysm, que cambia de fase y de personajes):
 *  - `request(keys)`: un hilo aparte decodifica los PNG (lo que mas tarda: un atlas de 8192 son ~1-2 s) uno detras de
 *    otro. Es lo mismo que hace LoadingState antes de empezar la cancion (BitmapData.fromFile en hilos).
 *  - `update()` (cada fotograma, en el hilo principal): pasa a la grafica y a la cache de Paths una imagen ya
 *    decodificada por fotograma (`Paths.cacheBitmap`: subir una textura grande cuesta unos milisegundos).
 *  - `ensure(keys)`: las que aun falten, ya (sincrono, con paron): por si se llega antes de que esten (o se empieza la
 *    cancion a mitad desde el editor de charts).
 *  - `free(keys)`: libera imagenes que ya no se van a usar (textura de la grafica incluida). Antes hay que destruir todo
 *    lo que las use: un sprite que dibuje una imagen liberada revienta.
 * Las claves son las de `Paths.image` (sin images/ ni .png). Sin hilos (otras plataformas), `request` carga en el acto.
 */
@:access(openfl.display.BitmapData)
class BackgroundImageLoader
{
	#if target.threaded
	var done:Deque<DecodedImage>;
	#end
	/** Claves de Paths (images/...png) que esta decodificando un hilo. */
	var pending:Map<String, Bool>;
	/** Pedidas y liberadas antes de llegar: se tiran al llegar. */
	var dropped:Map<String, Bool>;

	public function new()
	{
		#if target.threaded
		done = new Deque<DecodedImage>();
		#end
		pending = new Map();
		dropped = new Map();
	}

	/** Clave de la cache de Paths (`Paths.currentTrackedAssets`) para una imagen. */
	public static inline function cacheKey(key:String):String
		return Language.getFileTranslation('images/$key') + '.png';

	public static inline function isLoaded(key:String):Bool
		return Paths.currentTrackedAssets.exists(cacheKey(key));

	/** true si todas estan ya en la cache (listas para usar sin paron). */
	public static function allLoaded(keys:Array<String>):Bool
	{
		for (key in keys)
			if (!isLoaded(key)) return false;
		return true;
	}

	/** Decodifica en otro hilo las que no esten ya cargadas ni pedidas. */
	public function request(keys:Array<String>)
	{
		var jobs:Array<{key:String, file:String}> = [];
		for (key in keys)
		{
			var cached:String = cacheKey(key);
			if (Paths.currentTrackedAssets.exists(cached) || pending.exists(cached)) continue;
			dropped.remove(cached);
			#if (target.threaded && sys)
			var file:String = Paths.getPath(cached, openfl.utils.AssetType.IMAGE);
			if (!FileSystem.exists(file)) continue; // dentro del ejecutable (no pasa en Windows): la cargara ensure()
			pending.set(cached, true);
			jobs.push({key: cached, file: file});
			#else
			Paths.image(key);
			#end
		}
		#if target.threaded
		if (jobs.length == 0) return;
		var queue:Deque<DecodedImage> = done;
		var premultiply:Bool = Paths.gpuCaching();
		Thread.create(function()
		{
			for (job in jobs)
			{
				var bitmap:BitmapData = null;
				try
				{
					bitmap = NativeLoad.bitmap(job.file);
					// lo que Paths.cacheBitmap haria antes de subirla a la grafica (pasada entera por los pixeles): aqui, fuera
					// del hilo principal
					if (premultiply && bitmap != null && bitmap.image != null) bitmap.image.premultiplied = true;
				}
				catch (e:Dynamic)
				{
					bitmap = null;
				}
				queue.add({key: job.key, bitmap: bitmap});
			}
		});
		#end
	}

	/** En el hilo principal, una vez por fotograma: sube a la grafica una imagen ya decodificada (como mucho una). */
	public function update()
	{
		#if target.threaded
		var item:DecodedImage = done.pop(false);
		if (item == null) return;
		pending.remove(item.key);
		if (item.bitmap == null) return; // no se pudo leer: ensure() lo intentara (y avisara) por el camino normal
		if (dropped.exists(item.key) || Paths.currentTrackedAssets.exists(item.key))
		{
			dropped.remove(item.key);
			item.bitmap.dispose(); // ya no hacia falta, o la cargo ensure() mientras tanto
			return;
		}
		Paths.cacheBitmap(item.key, null, item.bitmap);
		#end
	}

	/** Carga ya (sincrono) las que falten. */
	public function ensure(keys:Array<String>)
	{
		for (key in keys)
			if (!isLoaded(key)) Paths.image(key);
	}

	/** Libera estas imagenes (si estaban cargadas) y descarta las que aun se esten decodificando. */
	public function free(keys:Array<String>)
	{
		for (key in keys)
		{
			var cached:String = cacheKey(key);
			if (pending.exists(cached)) dropped.set(cached, true);
			var graphic:FlxGraphic = Paths.currentTrackedAssets.get(cached);
			if (graphic == null) continue;
			if (graphic.bitmap != null && graphic.bitmap.__texture != null) graphic.bitmap.__texture.dispose();
			FlxG.bitmap.remove(graphic);
			Paths.currentTrackedAssets.remove(cached);
			Paths.localTrackedAssets.remove(cached);
		}
	}

	/** Al salir de la cancion: lo que llegue despues se tira (la cache de Paths ya la limpia el cambio de estado). */
	public function destroy()
	{
		for (key in pending.keys()) dropped.set(key, true);
		#if target.threaded
		var item:DecodedImage = null;
		while ((item = done.pop(false)) != null)
			if (item.bitmap != null) item.bitmap.dispose();
		#end
	}
}
