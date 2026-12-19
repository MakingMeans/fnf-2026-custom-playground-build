package states.stages;

/**
 * El concierto de Hatsune Miku: Project Funkin (stages/concert.lua, sin los cambios de escena de Fantasy Girl 01): fondo,
 * altavoces, suelo, publico y la luz del escenario. Lo usan FantasyGirlStage y VocaloidMikuStage (Laughing Fit e Ievan
 * Polkka BF Mix).
 */
class ConcertStage extends ProjectFunkinStage
{
	/** Donde queda el publico cuando ya ha salido. */
	static inline final CROWD_Y:Float = 986;

	var speakers:FlxSprite;
	var crowd:FlxSprite;
	var concert:Array<FlxSprite>;

	override function create()
	{
		super.create();
		concert = [
			sprite('back', -737, -479, 0.6, 1.2, 1.2),
			speakers = sprite('speakers', -104, -104, 0.8, 1, 1, 'backspeakers'),
			sprite('floorback', -515, 340, 0.85, 1.4, 1.4),
			sprite('floor', -594, 932, 1, 1.4, 1.4)
		];
		for (spr in concert) add(spr);
	}

	override function createPost()
	{
		crowd = sprite('crowd', -248, CROWD_Y, 1.1, 0.8, 0.7, 'Crowd', true);
		var gradient:FlxSprite = makeGradient();
		add(crowd);
		add(gradient);
		concert.push(crowd);
		concert.push(gradient);
	}

	override function beatHit()
	{
		speakers.animation.play('loop', true);
		if (curBeat % 2 == 0) crowd.animation.play('loop', true);
	}
}
