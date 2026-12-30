package states.stages.objects;

import objects.HoldToSkip;
#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end

/**
 * La presentacion de las canciones de Bikini Horrors, como un episodio de Bob Esponja (data/states/StartCredits.hx del mod; el usuario, 27/12/2026): su
 * tarjeta con su musica, quien hizo que y las burbujas que dejan ver el escenario. Cada vez que se entra (no al reintentar ni a mitad); se salta manteniendo
 * ESPACIO o ENTER. Archivos y nombres: tools/ports/bikini_intros.py.
 */
@:access(states.PlayState)
class EpisodeIntro extends FlxSpriteGroup
{
	static inline final INK:Int = 0xFF4646FA;
	/** Los tiempos del mod: la tarjeta se ve de 0 a 2,6; desde ahi, un apartado cada 2,6 s, y las burbujas al final. */
	static inline final CARD_OUT:Float = 2.1;
	static inline final CREDITS_IN:Float = 2.6;
	static inline final EACH:Float = 2.6;
	static inline final BUBBLES:Float = 12.3;
	/** De las burbujas: cuando tapan mas (se quita la tarjeta) y cuando acaban. */
	static inline final COVERED:Float = 0.4;
	static inline final BUBBLE_TIME:Float = 1.15;

	/** Si toca (hay que preguntarlo en `create`: la cuenta atras marca `seenCutscene`). Prueba (-scene): tambien al lanzar una cancion suelta. */
	public static function wanted(play:PlayState, song:String):Bool
	{
		if (PlayState.startOnTime > 0 || PlayState.seenCutscene || PlayState.chartingMode || play.replaying) return false;
		if (Sys.args().contains('-song') && !Sys.args().contains('-scene')) return false;
		return Paths.fileExists('images/bikini/cards/$song.png', IMAGE);
	}

	/** La pone y, al acabar o saltarla, `then`. */
	public static function show(play:PlayState, song:String, then:Void->Void)
		play.add(new EpisodeIntro(play, song, then));

	/**
	 * La pone con la cuenta atras ya empezada, parada mientras dura: los escenarios colocan las flechas en `createPost`, asi que tienen que existir ya.
	 */
	public static function hold(play:PlayState, song:String)
	{
		play.startedCountdown = false;
		if (play.startTimer != null) play.startTimer.active = false;
		play.afterNotices(function()
		{
			if (play.startTimer != null) play.startTimer.active = false; // al cerrar los avisos se ponen en marcha todos
			show(play, song, function()
			{
				play.startedCountdown = true;
				if (play.startTimer != null) play.startTimer.active = true;
			});
		});
	}

	var play:PlayState;
	var then:Void->Void;
	var time:Float = 0;
	var cam:FlxCamera;
	var card:FlxSprite;
	var ground:FlxSprite;
	var water:shaders.ErrorHandledShader.ErrorHandledRuntimeShader;
	var sections:Array<Array<FlxText>> = [];
	var fade:FlxSprite;
	var skip:HoldToSkip;
	var music:FlxSound;
	var popped:Bool = false;
	var leaving:Float = -1;
	var over:Bool = false;
	#if VIDEOS_ALLOWED
	var bubbles:FlxVideoSprite;
	#end

	function new(play:PlayState, song:String, then:Void->Void)
	{
		super();
		this.play = play;
		this.then = then;
		play.inCutscene = true;
		play.canPause = false;
		cam = new FlxCamera();
		cam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(cam, false);
		cameras = [cam];
		scrollFactor.set();

		add(ground = new FlxSprite().loadGraphic(Paths.image('bikini/cards/water')));
		ground.antialiasing = ClientPrefs.data.antialiasing;
		ground.screenCenter();
		if (ClientPrefs.data.shaders)
		{
			water = play.createRuntimeShader('dustin-waterDistortion');
			water.setFloat('time', time);
			water.setFloat('strength', 0.5);
			ground.shader = water;
		}
		var people:Dynamic = Reflect.field(haxe.Json.parse(Paths.getTextFromFile('data/bikini_cards.json')), song);
		for (part in [['MUSIC', 'music'], ['ART', 'art'], ['CODING', 'coding'], ['CHART', 'chart']])
		{
			var names:Array<String> = people == null ? null : Reflect.field(people, part[1]);
			var title:FlxText = line(part[0], 45);
			// los que son muchos, mas pequenos: que quepan inclinados
			var list:FlxText = line(names == null ? '' : names.join('\n'), names != null && names.length > 4 ? Std.int(Math.max(44, 400 / names.length)) : 80);
			var top:Float = (FlxG.height - title.height - 20 - list.height) / 2;
			title.setPosition((FlxG.width - title.width) / 2 - 50, top);
			list.setPosition(title.x + title.width / 2 - list.width / 2 + 35, top + title.height + 20);
			sections.push([title, list]);
		}
		add(card = new FlxSprite().loadGraphic(Paths.image('bikini/cards/$song')));
		card.antialiasing = ClientPrefs.data.antialiasing;
		card.setGraphicSize(FlxG.width, FlxG.height);
		card.updateHitbox();
		add(fade = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK));
		fade.scale.set(FlxG.width, FlxG.height);
		fade.updateHitbox();

		Paths.sound('bikini/bubbles');
		loadBubbles();
		play.add(skip = new HoldToSkip(leave, cam, true));
		music = FlxG.sound.play(Paths.music('bikini/intros/$song'), 1);
	}

	function line(content:String, size:Int):FlxText
	{
		var txt:FlxText = new FlxText(0, 0, 0, content, size);
		txt.setFormat(Paths.font('bikini-krabbypatty.otf'), size, INK, CENTER);
		txt.antialiasing = ClientPrefs.data.antialiasing;
		txt.angle = -10;
		txt.alpha = 0;
		add(txt);
		return txt;
	}

	function loadBubbles()
	{
		#if VIDEOS_ALLOWED
		if (!sys.FileSystem.exists(Paths.video('bikini/bubbles'))) return;
		bubbles = new FlxVideoSprite();
		bubbles.antialiasing = ClientPrefs.data.antialiasing;
		bubbles.scrollFactor.set();
		bubbles.cameras = [cam];
		bubbles.visible = false;
		bubbles.shader = play.createRuntimeShader('bikini-greenscreen');
		var video:FlxVideoSprite = bubbles;
		video.bitmap.onFormatSetup.add(function()
		{
			if (video.bitmap == null || video.bitmap.bitmapData == null) return;
			video.setGraphicSize(FlxG.width, FlxG.height);
			video.updateHitbox();
			video.setPosition(0, 0);
		});
		play.add(bubbles);
		bubbles.load(Paths.video('bikini/bubbles'));
		#end
	}

	/** Las burbujas, al acabar o al saltarla. */
	function leave()
	{
		if (leaving >= 0) return;
		leaving = 0;
		skip.finish();
		if (!popped) FlxG.sound.play(Paths.sound('bikini/bubbles'));
		popped = true;
		if (music != null && music.playing) music.fadeOut(0.7, 0);
		#if VIDEOS_ALLOWED
		if (bubbles != null) bubbles.play();
		#end
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (time == 0) // la primera carga da un salto; y el escenario ha podido poner camaras por encima en `createPost`
		{
			FlxG.cameras.remove(cam, false);
			FlxG.cameras.add(cam, false);
			elapsed = Math.min(elapsed, 1 / 30);
		}
		time += elapsed;
		if (water != null) water.setFloat('time', time);
		if (leaving >= 0)
		{
			leaving += elapsed;
			#if VIDEOS_ALLOWED
			// el primer fotograma del video sale en negro
			if (bubbles != null) bubbles.visible = leaving > 0.06 && leaving < BUBBLE_TIME;
			#end
			var gone:Float = FlxMath.bound((leaving - COVERED) / 0.25, 0, 1);
			for (spr in members) if (spr != fade) spr.alpha = Math.min(spr.alpha, 1 - gone);
			fade.alpha = Math.min(fade.alpha, 1 - gone);
			if (leaving > BUBBLE_TIME && !over)
			{
				over = true;
				FlxG.signals.postUpdate.addOnce(finish); // fuera de la vuelta: quita cosas del escenario
			}
			return;
		}
		card.visible = time < CREDITS_IN;
		if (time < 0.6) fade.alpha = 1 - time / 0.6;
		else if (time < CARD_OUT) fade.alpha = 0;
		else if (time < CREDITS_IN) fade.alpha = (time - CARD_OUT) / 0.5;
		else fade.alpha = Math.max(0, 1 - (time - CREDITS_IN) / 0.4);
		for (i => part in sections)
		{
			var at:Float = time - CREDITS_IN - i * EACH;
			var shown:Float = i < 1 && at >= 0 && at < 2 ? 1 : FlxMath.bound(at / 0.4, 0, 1);
			if (i < sections.length - 1) shown = Math.min(shown, FlxMath.bound((EACH - at) / 0.4, 0, 1));
			for (txt in part) txt.alpha = shown;
		}
		if (!popped && time > BUBBLES - 1.5)
		{
			popped = true;
			FlxG.sound.play(Paths.sound('bikini/bubbles'));
		}
		if (time > BUBBLES) leave();
	}

	function finish()
	{
		play.remove(this, true);
		play.remove(skip, true);
		skip.destroy();
		#if VIDEOS_ALLOWED
		if (bubbles != null)
		{
			bubbles.stop();
			play.remove(bubbles, true);
			bubbles.destroy();
			bubbles = null;
		}
		#end
		if (music != null) music.stop();
		FlxG.cameras.remove(cam);
		play.inCutscene = false;
		play.canPause = true;
		var after:Void->Void = then;
		destroy();
		after();
	}
}
