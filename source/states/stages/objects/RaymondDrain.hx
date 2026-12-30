package states.stages.objects;

import backend.Raymond;
import backend.RaymondFinale;
import objects.UndertaleUI;

/**
 * You Are contra Raymond sin bastante star power (24/12/2026): en la ultima parte la vida baja sin parar, se acierte lo que se acierte, como en el final de
 * Killbind. Tambien con bastante, si el BAD ENDING 2 no se ha visto nunca (RaymondFinale.mustSee). No es una muerte normal: al vaciarse se va la luz y sale el BAD ENDING 2. Antes de ese tramo se muere y se reintenta como siempre.
 */
@:access(states.PlayState)
class RaymondDrain extends BaseStage
{
	/** Cuando empieza (ms), lo que tarda en vaciar la barra y donde se da por acabada. */
	static inline final FROM:Float = 240000;
	static inline final LONG:Float = 19000;
	static inline final EMPTY:Float = 0.02;

	var play:PlayState;
	var start:Float = -1;
	var from:Float = 0;
	var line:FlxText;
	var over:Bool = false;

	override function createPost()
	{
		play = PlayState.instance;
		line = UndertaleUI.text(0, 440, FlxG.width, Raymond.fill(Raymond.lines(RaymondFinale.canWin() ? 'drain_cheat' : 'drain')[0].text), 0xFFFF6080, CENTER, 48);
		line.cameras = [camOther];
		line.visible = false;
		add(line);
	}

	override function updatePost(elapsed:Float)
	{
		if (over || play.isDead || play.startingSong) return;
		var now:Float = Conductor.songPosition;
		if (now < FROM) return;
		if (start < 0)
		{
			start = now;
			from = play.health;
			play.noDeath = true; // desde aqui no hay game over: solo su final
			line.visible = true;
			FlxG.sound.play(Paths.sound('raymond/laugh_short'), 0.9);
			camHUD.shake(0.006, 0.5);
		}
		line.alpha = FlxMath.bound(Math.min((now - start) / 220, (4500 - (now - start)) / 900), 0, 1);
		play.health = Math.min(play.health, from * (1 - (now - start) / LONG));
		if (play.health > EMPTY) return;
		over = true;
		var black:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		black.scale.set(FlxG.width, FlxG.height);
		black.updateHitbox();
		black.scrollFactor.set();
		black.cameras = [camOther];
		add(black);
		play.canPause = play.canResync = false;
		play.endingSong = true;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		play.vocals.stop();
		play.opponentVocals.stop();
		FlxG.sound.play(Paths.sound('raymond/snd_noise'), 1);
		new FlxTimer().start(1.4, _ -> RaymondFinale.songOver(false));
	}
}
