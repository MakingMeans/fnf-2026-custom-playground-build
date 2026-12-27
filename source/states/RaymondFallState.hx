package states;

import backend.OverworldData;
import backend.Raymond;
import backend.StarGamble;
import flixel.group.FlxGroup.FlxTypedGroup;
import objects.RaymondDialogue;

/**
 * La charla de la caida del puente de W12 (24/12/2026, pedida por el usuario; docs/specs/raymond.md). BF cae por un vacio de estrellas mientras Raymond le habla
 * al jugador: primero sin dibujo, despues como una sombra y al final entera, sin nada detras. Habla ella: ni preguntas ni opciones.
 *
 * Desde el 25/12/2026 no lo deja ir (pedido por el usuario; docs/specs/star-gamble.md): le quiere quitar el star power, que es lo unico que tiene contra ella, y como
 * ella no puede, todo se queda a oscuras y llama a Buggy, la IA pequena que ha hecho para eso. Empieza Star Gamble (backend/StarGamble), con las estrellas del jugador
 * a la vista. Si gana, un error de Windows recarga el juego, se pierden los star shards y se vuelve al menu principal (StarGambleErrorState); en el mapa, BF esta en el
 * primer nodo de W12 (lo apunta OverworldState al caer). Antes de la cancion aparece Buggy: la primera vez, un trozo de video del mod; las demas, su risa a oscuras. Si pierde, final secreto (`ending4`) y vuelta al nodo de Godspeed, antes del puente. `raymondFall`: 1, cayendo;
 * 3, con Buggy; 2, hecha. Si se cierra el juego a medias, al abrirlo sigue por ahi.
 */
class RaymondFallState extends RaymondState
{
	public static inline final FALLING:Int = 1;
	public static inline final DONE:Int = 2;
	/** Buggy ya va a por el: a partir de aqui no se repite la charla. */
	public static inline final GAMBLE:Int = 3;

	/** Se cerro el juego en medio de la caida o de Star Gamble. */
	public static var unfinished(get, never):Bool;

	static function get_unfinished():Bool
		return FlxG.save.data.raymondFall == FALLING || FlxG.save.data.raymondFall == GAMBLE;

	/** Lo que suben las estrellas por segundo, las mas pequenas. */
	static inline final RISE:Float = 62;
	static inline final STARS:Int = 30;

	var stars:FlxTypedGroup<FlxSprite>;
	var starAlpha:Float = 0;
	var boy:FlxSprite;
	var boyAlpha:Float = 0;
	/** Su voz sin dibujo, por debajo de BF. */
	var under:RaymondDialogue;

	/** Se ha abierto el juego en mitad de la caida: lo primero, reganarle. */
	var again:Bool;

	public function new(again:Bool = false)
	{
		super('fall');
		this.again = again;
	}

	override function start()
	{
		bg.visible = light.visible = dark.visible = false;
		stars = new FlxTypedGroup<FlxSprite>();
		insert(members.indexOf(her), stars);
		for (i in 0...STARS)
		{
			var size:Int = FlxG.random.getObject([1, 1, 1, 2, 2, 3]);
			var star:FlxSprite = new FlxSprite(FlxG.random.float(-20, 1270), FlxG.random.float(-60, 740)).loadGraphic(Paths.image('raymond/fall_star_${FlxG.random.bool(72) ? 'small' : 'big'}'));
			star.antialiasing = false;
			star.origin.set(0, 0);
			star.scale.set(size * 0.5, size * 0.5);
			star.velocity.y = -RISE * size;
			star.health = Math.min(1, 0.35 + 0.22 * size);
			star.alpha = 0;
			stars.add(star);
		}
		boy = new FlxSprite();
		boy.frames = Paths.getSparrowAtlas('overworld/overworld_bf');
		boy.animation.addByPrefix('warp', 'overworld bf warp', 8); // gira sobre si mismo, como en una estrella
		boy.animation.play('warp');
		boy.antialiasing = false;
		boy.scale.set(4, 4);
		boy.updateHitbox();
		boy.alpha = 0;
		insert(members.indexOf(her), boy);
		add(under = new RaymondDialogue(90, 500, 1100, 110, false));
		under.visible = false;

		stopMusic(0.1);
		theme('after'); // solo el viento
		FlxTween.num(0, 1, 0.9, {startDelay: 0.3}, value -> starAlpha = value);
		FlxTween.num(0, 1, 0.8, {startDelay: 0.5}, value -> boyAlpha = value);
		#if debug
		if (Sys.args().contains('-fall-gamble')) // con -raymond fall: derecho a Star Gamble, con sus finales de verdad
		{
			delay(0.5, gamble);
			return;
		}
		if (Sys.args().contains('-fall-again')) // con -raymond fall: como si ya se hubiera oido la charla (la risa de Buggy a oscuras)
		{
			delay(0.5, callBuggy.bind('fall_again'));
			return;
		}
		#end
		if (FlxG.save.data.raymondFall == GAMBLE) // se cerro o se salio en medio de Star Gamble
		{
			delay(1.6, callBuggy.bind('fall_buggy_back'));
			return;
		}
		if (!again && FlxG.save.data.starGambleSeen == true) // ya la ha oido (se salio o se rindio): sin repetir la charla
		{
			delay(2, callBuggy.bind('fall_again'));
			return;
		}
		delay(2.6, function()
		{
			under.visible = true;
			play((again ? Raymond.lines('fall_closed') : []).concat(Raymond.lines('fall_dark')), function()
			{
				under.visible = false;
				appear();
			}, false, under);
		});
	}

	function appear()
	{
		theme('fall');
		FlxTween.num(boyAlpha, 0, 0.8, null, value -> boyAlpha = value);
		her.visible = true;
		her.alpha = 0;
		FlxTween.tween(her, {alpha: 1}, 0.9);
		FlxTween.num(RaymondState.HER_Y + 34, RaymondState.HER_Y, 0.9, {ease: FlxEase.quadOut}, value -> herY = value);
		dialogue.visible = true;
		play(Raymond.lines('fall').concat(backend.Mischief.wallpaperLines()).concat(Raymond.lines('fall_plan')), lightsOut);
	}

	/** Se apaga todo: ella y, despues, su cuadro. */
	function lightsOut()
	{
		dialogue.arrow = false;
		stopMusic(0.7);
		FlxTween.tween(her, {alpha: 0}, 0.8);
		FlxTween.num(1, 0, 0.8, {onComplete: function(_)
		{
			vanish(() -> delay(0.8, callBuggy.bind('fall_buggy')));
		}}, value -> starAlpha = value);
	}

	/** A oscuras, solo su voz: que Buggy acabe rapido. */
	function callBuggy(name:String)
	{
		if (!Main.isTestRun())
		{
			FlxG.save.data.raymondFall = GAMBLE;
			FlxG.save.flush();
		}
		FlxTween.num(starAlpha, 0, 0.6, null, value -> starAlpha = value);
		FlxTween.num(boyAlpha, 0, 0.6, null, value -> boyAlpha = value);
		stopMusic(0.6);
		delay(0.8, function()
		{
			under.visible = true;
			play(Raymond.lines(name), function()
			{
				under.visible = false;
				delay(0.7, name == 'fall_buggy' ? buggyComes : buggyLaughs);
			}, false, under);
		});
	}

	/** Buggy, la primera vez: «You haven't seen ANYTHING yet!», su risa y la tele que se apaga (tools/ports/star_gamble_intro.py). Se salta manteniendo ESPACIO. */
	function buggyComes()
	{
		#if VIDEOS_ALLOWED
		var path:String = Paths.video('star-gamble/intro');
		if (sys.FileSystem.exists(path))
		{
			var video:objects.VideoSprite = new objects.VideoSprite(path, false, true, false);
			video.finishCallback = video.onSkip = delay.bind(0.4, gamble);
			add(video);
			video.play();
			return;
		}
		#end
		buggyLaughs();
	}

	/** Las demas veces, sin hacer esperar: solo su risa, con todo en negro. */
	function buggyLaughs()
	{
		FlxG.sound.play(Paths.sound('star-gamble/laugh'), 0.9);
		delay(3.7, gamble);
	}

	static function gamble()
	{
		StarGamble.onEnd = gambleOver;
		StarGamble.onQuit = quitGamble;
		StarGamble.begin(OverworldData.starPower());
	}

	/** Se acabo Star Gamble. */
	static function gambleOver(won:Bool)
	{
		FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
		if (won)
		{
			StarGambleErrorState.open();
		}
		else
		{
			beforeBridge();
			backend.RaymondFinale.fromMap = true;
			backend.RaymondFinale.open('ending4');
		}
	}

	/** Se salio desde la pausa: como si no hubiera cruzado el puente. */
	static function quitGamble()
	{
		beforeBridge();
		OverworldState.backToOverworld();
	}

	/** BF, en el nodo de Godspeed, con el puente entero y la caida por pasar. */
	static function beforeBridge()
	{
		OverworldState.putBeforeFall();
		if (Main.isTestRun()) return;
		FlxG.save.data.raymondFall = 0;
		FlxG.save.flush();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (stars == null) return;
		for (star in stars.members)
		{
			if (star.y < -60)
			{
				star.y += 800;
				star.x = FlxG.random.float(-20, 1270);
			}
			star.alpha = star.health * starAlpha;
		}
		boy.alpha = boyAlpha;
		boy.angle += 70 * elapsed;
		boy.setPosition(640 - boy.width / 2, 300 + Math.sin(time * 2) * 10 - boy.height / 2);
	}
}
