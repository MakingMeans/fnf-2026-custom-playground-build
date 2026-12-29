package states.stages.objects;

#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

/**
 * Un video que va a la par de la musica de la cancion (los de fondo de VocaloidVideoStage, OeeaStage y GhostTrainStage).
 *
 * Se abre al crearse y se queda quieto en su primer fotograma (precargado); `start()` lo arranca cuando toca y desde
 * ahi sigue al Inst: se para con la pausa y vuelve con ella, empieza donde toque si la cancion empieza a mitad
 * (`-start`, editor de charts) y, si se va de verdad (un tiron largo del juego), se recoloca. Al acabar se queda en su
 * ultimo fotograma. El escenario lo anade donde quiera (`add(video.sprite)`), le llama `update` y le pasa
 * `openSubState`/`closeSubState`.
 */
class SyncedVideo
{
	/** Desfase video/musica (ms) a partir del cual se recoloca el video al arrancar o al volver de la pausa. */
	static inline var START_DRIFT:Float = 250;
	/** Desfase (ms) a partir del cual se recoloca a mitad de cancion: recolocar cuesta (VLC tarda unas decimas en
	 * buscar el fotograma) y por debajo de esto no se nota. */
	static inline var MAX_DRIFT:Float = 700;
	/** Cada cuanto (s) se mira el desfase. */
	static inline var SYNC_EVERY:Float = 2;
	/** ms que VLC lee por delante antes de pintar al arrancar o reanudar (300 por defecto). */
	static inline var FILE_CACHING:Int = 30;

	#if VIDEOS_ALLOWED
	public var sprite(default, null):FlxVideoSprite;
	#end
	/** Ya tiene imagen (VLC lo abrio). */
	public var ready(default, null):Bool = false;
	public var started(default, null):Bool = false;
	public var ended(default, null):Bool = false;
	/** Parado del todo (game over): ya no vuelve. */
	public var stopped(default, null):Bool = false;

	var name:String;
	/** ms de la cancion en que el video esta en su 0. */
	var songOffset:Float = 0;
	var needSync:Bool = false;
	var syncTimer:Float = 0;
	var lastVideoTime:Float = -1;
	var lastDrift:Float = 0;
	/** Lo que dura (ms): se guarda porque VLC puede dejar de decirlo al acabarse. */
	var fullLength:Float = 0;
	#if debug
	var maxDrift:Float = 0;
	var driftSum:Float = 0;
	var driftCount:Int = 0;
	var resyncs:Int = 0;
	#end

	/**
	 * @param key     el video, como Paths.video ('vocaloid/bad-apple')
	 * @param layout  se llama al saber el tamano del video (dentro de onFormatSetup de hxvlc: solo tamano y posicion)
	 */
	public function new(key:String, camera:FlxCamera, ?layout:FlxVideoSprite->Void)
	{
		name = key;
		#if VIDEOS_ALLOWED
		var v:FlxVideoSprite = new FlxVideoSprite();
		v.antialiasing = ClientPrefs.data.antialiasing;
		v.cameras = [camera];
		v.scrollFactor.set();
		v.bitmap.onFormatSetup.add(function()
		{
			if (sprite != v) return;
			if (v.bitmap.bitmapData != null && layout != null) layout(v);
			// OJO (ver CataclysmStage): nada de pausar ni mover el video dentro de onFormatSetup; al final del fotograma
			FlxG.signals.postUpdate.addOnce(function()
			{
				if (sprite != v || stopped) return;
				ready = true;
				measure();
				#if debug trace('video $key: pistas de audio ${v.bitmap.trackCount}, la que suena ${v.bitmap.track}'); #end // con no-audio: 0 pistas y -1 (visto en Miku, 21/12/2026)
				if (!started)
				{
					v.pause(); // precargado: quieto en su primer fotograma hasta que arranque
					v.bitmap.time = 0;
				}
				else needSync = true;
			});
		});
		v.bitmap.onEndReached.add(function() ended = true);
		// file-caching: con los 300 ms de VLC, cada arranque o reanudacion llegaba tarde. no-audio (21/12/2026): ni se decodifica
		// el sonido del video (ya iba a volumen 0). El audio de hxvlc 2.0.1 crea arrays de Haxe desde el hilo de VLC, y los seis
		// cierres del 15 al 20/12 con un video abierto (Miku, Machine Love...) saltaban luego en el hilo principal al crear un array
		if (!v.load(Paths.video(key), ['file-caching=' + FILE_CACHING, ':no-audio']))
		{
			trace('video: no se pudo cargar videos/$key');
			v.destroy();
			return;
		}
		sprite = v;
		v.volumeAdjust = 0; // sin audio: la musica es la del Inst
		v.play();
		#if debug if (Sys.args().contains('-slowvideo')) Sys.sleep(4); #end // pruebas: una carga lenta, para que los cortos se gasten en la precarga
		// hxvlc reanuda el video al volver el foco de la ventana aunque el juego este en pausa
		FlxG.signals.focusGained.add(onFocusGained);
		#end
	}

	/** Arranca el video: su 0 es el ms `at` de la cancion (por defecto, donde va ahora la musica). */
	public function start(?at:Null<Float>)
	{
		#if VIDEOS_ALLOWED
		if (sprite == null || started) return;
		started = true;
		songOffset = at != null ? at : (FlxG.sound.music != null ? FlxG.sound.music.time : 0);
		#if FLX_PITCH
		if (PlayState.instance != null && PlayState.instance.playbackRate != 1) sprite.bitmap.rate = PlayState.instance.playbackRate;
		#end
		if (ready) needSync = true;
		#end
	}

	public function update(elapsed:Float)
	{
		#if VIDEOS_ALLOWED
		if (sprite == null || !started || stopped || !ready) return;
		var music = FlxG.sound.music;
		var game:PlayState = PlayState.instance;
		// al acabar la cancion la musica vuelve a 0 un fotograma: ni medir ni recolocar
		if (music == null || !music.playing || game == null || game.paused || game.endingSong) return;
		var rate:Float = game.playbackRate;
		var target:Float = music.time - songOffset;
		measure();
		if (needSync)
		{
			// al arrancar y al volver de la pausa: si van juntos (lo normal), basta con reanudarlo
			needSync = false;
			syncTimer = 0;
			// uno corto puede gastarse entero durante la carga: acabado, pero con su parte por delante, se vuelve a abrir
			var spent:Bool = ended && target < fullLength - START_DRIFT;
			if (spent || Math.abs(videoTime() - target) > START_DRIFT * rate) syncTo(target);
			else if (!ended) sprite.resume();
			return;
		}
		if (ended) return;
		// VLC no da el tiempo del video en cada fotograma sino a saltos: el desfase se mide cuando cambia
		var time:Float = videoTime();
		// cerca del final del video no se toca (recolocarlo ahi lo reabriria)
		var length:Float = fullLength;
		if (target < 0 || (length > 0 && (target > length - 1000 || time > length - 1000))) return;
		if (time != lastVideoTime)
		{
			lastVideoTime = time;
			lastDrift = time - target;
			#if debug
			if (Math.abs(lastDrift) > Math.abs(maxDrift)) maxDrift = lastDrift;
			driftSum += lastDrift;
			driftCount++;
			#end
		}
		syncTimer += elapsed;
		if (syncTimer < SYNC_EVERY) return;
		syncTimer = 0;
		if (Math.abs(lastDrift) > MAX_DRIFT * rate)
		{
			#if debug
			resyncs++;
			trace('video $name: desfasado ${Std.int(lastDrift)} ms en ${Std.int(target)} ms: se recoloca');
			#end
			syncTo(target);
		}
		#end
	}

	/** Pausa del juego (cualquier subestado menos el game over). */
	public function pause()
	{
		#if VIDEOS_ALLOWED
		if (sprite != null && !stopped) sprite.pause();
		#end
	}

	/** Al cerrar la pausa: vuelve en `update`, a la par de la musica, cuando esta suene. */
	public function resumeLater()
	{
		if (started && !stopped) needSync = true;
	}

	/** Game over: PlayState no se dibuja y al reintentar se crea de nuevo. */
	public function stop()
	{
		#if VIDEOS_ALLOWED
		if (sprite == null || stopped) return;
		stopped = true;
		sprite.stop();
		#end
	}

	/** Para los escenarios: openSubState/closeSubState tal cual. */
	public function onSubState(open:Bool, ?subState:flixel.FlxSubState)
	{
		if (!open) resumeLater();
		else if (Std.isOfType(subState, substates.GameOverSubstate)) stop();
		else pause();
	}

	/** Al destruirse el escenario (el sprite lo destruye PlayState con los demas). */
	public function destroy()
	{
		#if VIDEOS_ALLOWED
		FlxG.signals.focusGained.remove(onFocusGained);
		#if debug
		if (sprite != null)
			trace('video $name: ${ready ? "abierto" : "SIN ABRIR"}${ended ? ", acabado" : ""}${stopped ? ", parado" : ""}'
				+ ', desfase maximo ${Std.int(maxDrift)} ms, medio ${driftCount > 0 ? Std.int(driftSum / driftCount) : 0} ms'
				+ ' ($driftCount medidas), $resyncs recolocaciones');
		#end
		sprite = null;
		#end
	}

	#if VIDEOS_ALLOWED
	inline function videoTime():Float
		return haxe.Int64.toInt(sprite.bitmap.time);

	inline function measure()
		fullLength = Math.max(fullLength, haxe.Int64.toInt(sprite.bitmap.length));

	function syncTo(time:Float)
	{
		syncTimer = 0;
		lastDrift = 0;
		var length:Float = fullLength;
		if (length > 0 && time >= length)
		{
			// la musica ya paso el final del video (empezando a mitad de cancion): su ultimo fotograma
			ended = true;
			sprite.bitmap.time = haxe.Int64.ofInt(Std.int(length) - 50);
			sprite.pause();
			return;
		}
		if (ended)
		{
			// acabado, VLC ya no busca ni hace caso de play(): hay que pararlo y abrirlo de nuevo (como en BikiniStage)
			ended = false;
			sprite.stop();
			sprite.play();
		}
		sprite.bitmap.time = haxe.Int64.ofInt(Std.int(Math.max(0, time)));
		sprite.resume();
	}

	function onFocusGained()
	{
		FlxG.signals.postUpdate.addOnce(function()
		{
			if (sprite == null) return;
			var game:PlayState = PlayState.instance;
			if (game == null || game.paused || stopped || !started) sprite.pause();
			else needSync = true;
		});
	}
	#end
}
