package states;

import backend.Raymond;
import flixel.group.FlxGroup.FlxTypedGroup;
import objects.RaymondDialogue;

/**
 * La charla de la caida del puente de W12 (24/12/2026, pedida por el usuario; docs/specs/raymond.md). BF cae por un vacio de estrellas mientras Raymond le habla
 * al jugador: primero sin dibujo, despues como una sombra y al final entera, sin nada detras. Habla ella: ni preguntas ni opciones. Al acabar se apaga, se rie sobre
 * negro y se vuelve al menu principal; en el mapa, BF esta en el primer nodo de W12 (lo apunta OverworldState al caer). Pasa una sola vez (`raymondFall`: 1, cayendo;
 * 2, hecha); si se cierra el juego a medias, al abrirlo sigue aqui.
 */
class RaymondFallState extends RaymondState
{
	public static inline final FALLING:Int = 1;
	public static inline final DONE:Int = 2;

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
		play(Raymond.lines('fall').concat(backend.Mischief.wallpaperLines()), vanish);
	}

	/** Se apaga y, cuando ya no se la ve, se rie. */
	function vanish()
	{
		dialogue.visible = false;
		stopMusic(0.7);
		FlxTween.tween(her, {alpha: 0}, 0.8);
		FlxTween.num(1, 0, 0.8, {onComplete: function(_)
		{
			her.visible = false;
			FlxG.save.data.raymondFall = DONE;
			FlxG.save.flush();
			delay(0.9, () -> playLaugh('short', () -> delay(1.2, function()
			{
				FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
				MusicBeatState.switchState(new MainMenuState());
			})));
		}}, value -> starAlpha = value);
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
