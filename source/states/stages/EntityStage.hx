package states.stages;

#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end
import backend.StageData;
import states.stages.objects.StrumFog;
import substates.GameOverSubstate;

/**
 * Promenade, Shotgun Shell, Parasite y Godrays (Entity, demo final; Psych 0.4.2 con la lógica dentro de Entity.exe,
 * sin código publicado; tools/ports/entity.py). Escenarios 'entity-hall' (Nikusa), 'entity-market' (Aldryx),
 * 'entity-void' (AGOTI) y 'entity-city' (Solazar).
 *
 * Las capas son las de stages/<escenario>.lua del mod; el script las deja en el campo "entity" del JSON del escenario,
 * ya recortadas y reducidas, con el sitio y el tamaño en el mundo de lo que se ve (dx, dy, w, h). Las marcadas "hq"
 * solo salen sin "Low Quality", como en el Lua.
 * - 'entity-void': la roca flota (onUpdate del Lua: y = -350 + sin(pos / 2000 * bpm / 60 * 1,5) * 22,5) y detrás de
 *   todo va el vídeo 'videoBackground' del exe (videos/agoti.mp4, 10 s en bucle y sin sonido). Dónde lo ponía el exe
 *   no se sabe: aquí tapa toda la pantalla, quieto con la cámara.
 * - 'entity-city': AGOTI y Aldryx de fondo, cada uno a su ritmo (onBeatHit del Lua: AGOTI cada pulso, empezando en el
 *   fotograma 15 en los impares; Aldryx en los pares).
 * - Promenade y Godrays (W2, 21/12/2026, mecanica de "cubrir"): una niebla oscura (objects/StrumFog) tapa a ratos las flechas del
 *   jugador y las notas que llegan. Sale en ciclos de 12 s desde el segundo 20 (0,8 s de entrada, unos 3,5 s al maximo y 1 s de
 *   salida); con la carta o el bloque verde no sale (`distractionsHidden`). Las otras dos canciones de Entity no la llevan.
 * Nada de campos con valor inicial: create() se llama desde el constructor de BaseStage.
 */
@:access(states.PlayState)
class EntityStage extends BaseStage
{
	var layers:Map<String, FlxSprite>;
	var rock:FlxSprite;
	var rockDy:Float;
	var beatAgoti:FlxSprite;
	var beatAldryx:FlxSprite;
	var fog:StrumFog;
	/** Cada cuanto vuelve la niebla y desde cuando (segundos de cancion). */
	static inline final FOG_PERIOD:Float = 12;
	static inline final FOG_START:Float = 20;
	#if VIDEOS_ALLOWED
	var video:FlxVideoSprite;
	#end

	override function create()
	{
		layers = new Map();
		var file:Dynamic = StageData.getStageFile(PlayState.curStage);
		var data:Dynamic = file != null ? Reflect.field(file, 'entity') : null;
		if (data == null) return;
		#if VIDEOS_ALLOWED
		if (data.video != null) addVideo(data.video);
		#end
		var list:Array<Dynamic> = data.layers;
		for (l in list) addLayer(l);
		rock = layers.get('agotirock');
		beatAgoti = layers.get('agoti');
		beatAldryx = layers.get('aldryx');
	}

	override function createPost()
	{
		var song:String = Paths.formatToSongPath(PlayState.SONG.song);
		if (song != 'promenade' && song != 'godrays') return;
		fog = new StrumFog(PlayState.instance);
		PlayState.instance.add(fog); // al final: por encima de las flechas y las notas
	}

	/** 0 a 1: la niebla de ahora mismo. Entra en 0,8 s, aguanta, y se va en 1 s. */
	function fogAt(seconds:Float):Float
	{
		if (seconds < FOG_START) return 0;
		var u:Float = (seconds - FOG_START) % FOG_PERIOD;
		if (u < 0.8) return u / 0.8;
		if (u < 4.3) return 1;
		if (u < 5.3) return 1 - (u - 4.3);
		return 0;
	}

	function addLayer(l:Dynamic)
	{
		if (l.hq == true && ClientPrefs.data.lowQuality) return;
		var spr:FlxSprite = new FlxSprite();
		if (l.anim != null)
		{
			// makeAnimatedLuaSprite + escala sin updateHitbox: escala desde el centro del primer fotograma
			spr.frames = Paths.getSparrowAtlas(l.image);
			spr.animation.addByPrefix('idle', l.anim, 24, false);
			spr.animation.play('idle', true); // addAnimationByPrefix de Psych 0.4.2 la pone si no hay otra
			spr.scale.set(l.scale, l.scale);
		}
		else
		{
			spr.loadGraphic(Paths.image(l.image));
			spr.setGraphicSize(Math.round(l.w), Math.round(l.h));
			spr.updateHitbox();
		}
		spr.setPosition(l.x + l.dx, l.y + l.dy);
		spr.scrollFactor.set(l.scroll, l.scroll);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		add(spr);
		layers.set(l.name, spr);
		if (l.name == 'agotirock') rockDy = l.dy;
	}

	#if VIDEOS_ALLOWED
	function addVideo(key:String)
	{
		video = new FlxVideoSprite();
		video.volumeAdjust = 0;
		video.scrollFactor.set();
		video.antialiasing = ClientPrefs.data.antialiasing;
		var zoom:Float = defaultCamZoom;
		video.bitmap.onFormatSetup.add(function()
		{
			if (video.bitmap.bitmapData == null) return;
			// lo que ve la cámara a su zoom normal (los golpes de cámara solo acercan)
			video.setGraphicSize(FlxG.width / zoom * 1.02, FlxG.height / zoom * 1.02);
			video.updateHitbox();
			video.screenCenter();
		});
		add(video);
		if (video.load(Paths.video(key), [':no-audio', 'input-repeat=65535']))
			new FlxTimer().start(0.001, function(_) if (video != null) video.play());
	}
	#end

	override function updatePost(elapsed:Float)
	{
		if (fog != null) fog.follow(elapsed, PlayState.instance.startedCountdown ? fogAt(Conductor.songPosition / 1000) : 0);
		if (rock != null)
			rock.y = -350 + Math.sin((Conductor.songPosition / 2000) * (Conductor.bpm / 60) * 1.5) * 22.5 + rockDy;
	}

	override function beatHit()
	{
		if (beatAgoti != null)
		{
			beatAgoti.animation.play('idle', true);
			// el % de Lua nunca es negativo (-1 % 2 = 1) y el de Haxe si: "!= 0" cuenta tambien los pulsos de antes de la cancion
			if (curBeat % 2 != 0) beatAgoti.animation.curAnim.curFrame = 15;
		}
		if (beatAldryx != null && curBeat % 2 == 0) beatAldryx.animation.play('idle', true);
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		#if VIDEOS_ALLOWED
		if (video != null && video.visible)
		{
			if (Std.isOfType(SubState, GameOverSubstate))
			{
				video.stop();
				video.visible = false;
			}
			else video.pause();
		}
		#end
	}

	override function closeSubState()
	{
		#if VIDEOS_ALLOWED
		if (video != null && video.visible) video.resume();
		#end
	}

	override function destroy()
	{
		fog = null;
		#if VIDEOS_ALLOWED
		video = null;
		#end
		super.destroy();
	}
}
