package substates;

import backend.StarGamble;
import flixel.addons.display.FlxBackdrop;
import flixel.util.FlxAxes;
import openfl.filters.ShaderFilter;
import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

/**
 * La pantalla de fallo de Star Gamble (`onGameOver` de hallway.hx): BF se rompe en trozos donde este, 1 s; otra vez, solo sobre negro, 1 s; la pantalla
 * glitcheada, 1 s; y, tras otro, el ERROR con las cabezas de Buggy pasando y su musica. En Freeplay, ENTER la repite y con BACK se sale. En la historia
 * pregunta si se rinde (pedido por el usuario, 25/12/2026), empezando en NO: NO, desde el principio con todas las estrellas, las veces que haga falta;
 * YES, lo que toque despues de perder (`StarGamble.onEnd(false)`, con la pantalla en negro). Con BACK no se escapa de la pregunta.
 */
class StarGambleOver extends MusicBeatSubstate
{
	static inline final DIR:String = 'star-gamble';
	/** Donde se rompe en cada fase, en el escenario. */
	static final PLACES:Array<Array<Float>> = [[775, 400], [480, 650], [1000, 375]];

	var phase:Int;
	var crt:ErrorHandledRuntimeShader;
	var time:Float = 0;
	var step:Int = 0;
	var leaving:Bool = false;
	var bf:FlxSprite;
	var glitch:FlxSprite;
	var error:FlxSprite;
	var heads:Array<FlxBackdrop> = [];
	/** La pregunta de la historia: el rotulo, NO y YES. */
	var question:FlxText;
	var answers:Array<FlxText> = [];
	var pointer:FlxSprite;
	/** Lo elegido ahora en la historia: rendirse. */
	public var givingUp(default, null):Bool = false;

	public function new(phase:Int, crt:ErrorHandledRuntimeShader)
	{
		super();
		this.phase = phase;
		this.crt = crt;
	}

	override function create()
	{
		var play:PlayState = PlayState.instance;
		play.camHUD.visible = false;
		FlxG.sound.play(Paths.sound('$DIR/glitchstargamble'));

		var at:Array<Float> = PLACES[phase - 1];
		bf = new FlxSprite(at[0], at[1]);
		bf.frames = Paths.getSparrowAtlas('$DIR/bfglitch');
		bf.animation.addByPrefix('glitch', 'glitchgameover', 24, false);
		bf.animation.play('glitch');
		bf.antialiasing = ClientPrefs.data.antialiasing;
		bf.cameras = [play.camGame];
		add(bf);
		if (phase < 3) // la camara puede estar con Buggy: que se le vea romperse
		{
			play.camGame.follow(null);
			FlxTween.tween(play.camGame.scroll, {x: bf.x + (bf.width - FlxG.width) / 2, y: bf.y + (bf.height - FlxG.height) / 2}, 0.35, {ease: FlxEase.quadOut});
		}

		glitch = new FlxSprite().loadGraphic(Paths.image('$DIR/sgglitch'));
		glitch.antialiasing = false;
		glitch.scale.set(2, 2);
		glitch.updateHitbox();
		glitch.visible = false;
		glitch.cameras = [play.camOther];
		add(glitch);
		for (i in 0...2)
		{
			var head:FlxBackdrop = new FlxBackdrop(Paths.image('$DIR/GameOverHead'), FlxAxes.XY, -20, 270);
			head.antialiasing = ClientPrefs.data.antialiasing;
			head.y = i * 108;
			head.velocity.x = i == 0 ? -50 : 50;
			head.scale.set(0.4, 0.4);
			head.updateHitbox();
			head.alpha = 0;
			head.cameras = [play.camOther];
			heads.push(head);
			add(head);
		}
		error = new FlxSprite().loadGraphic(Paths.image('$DIR/error'));
		error.antialiasing = ClientPrefs.data.antialiasing;
		error.scale.set(1.3, 1.3);
		error.updateHitbox();
		error.screenCenter();
		error.alpha = 0;
		error.cameras = [play.camOther];
		add(error);
		if (StarGamble.story) buildQuestion();
		Paths.music('star-gamble-over');
		super.create();
	}

	/** «GIVE UP?» en el sitio de su «Press [Enter] to continue», con la misma letra. */
	function buildQuestion()
	{
		error.clipRect = new flixel.math.FlxRect(0, 0, error.frameWidth, 400);
		question = label('GIVE UP?', 0, 430, 48);
		question.screenCenter(X);
		answers = [label('NO', 0, 530, 40), label('YES', 0, 530, 40)];
		for (i => answer in answers) answer.x = FlxG.width / 2 + (i == 0 ? -170 : 170) - answer.width / 2;
		pointer = new FlxSprite().loadGraphic(Paths.image('$DIR/PowerStar'));
		pointer.antialiasing = ClientPrefs.data.antialiasing;
		pointer.scale.set(0.3, 0.3);
		pointer.updateHitbox();
		pointer.alpha = 0;
		pointer.cameras = error.cameras;
		add(pointer);
		choose(false);
	}

	function label(text:String, x:Float, y:Float, size:Int):FlxText
	{
		var label:FlxText = new FlxText(x, y, 0, text);
		label.setFormat(Paths.font('star-gamble-smw.ttf'), size, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		label.borderSize = 6;
		label.borderQuality = 3;
		label.antialiasing = false;
		label.alpha = 0;
		label.cameras = error.cameras;
		add(label);
		return label;
	}

	function choose(giveUp:Bool)
	{
		givingUp = giveUp;
		var chosen:FlxText = answers[giveUp ? 1 : 0];
		for (answer in answers) answer.color = answer == chosen ? 0xFFFFE14D : 0xFF9A9AA8;
		pointer.setPosition(chosen.x - pointer.width - 14, chosen.y + (chosen.height - pointer.height) / 2);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (leaving) return;
		time += elapsed;
		var play:PlayState = PlayState.instance;
		if (step < 4 && time >= step + 1)
		{
			step++;
			switch (step)
			{
				case 1:
					play.camGame.visible = false;
					if (crt != null) play.camOther.filters = [new ShaderFilter(crt)];
					bf.cameras = [play.camOther];
					bf.setPosition(280, 144.5);
					bf.animation.play('glitch', true);
				case 2:
					bf.visible = false;
					glitch.visible = true;
				case 3:
					glitch.visible = false;
				case 4:
					FlxG.sound.playMusic(Paths.music('star-gamble-over'), 1, true);
			}
		}
		if (glitch.visible && ClientPrefs.data.flashing)
		{
			glitch.flipX = !glitch.flipX;
			glitch.flipY = !glitch.flipX;
		}
		if (step < 4) return;
		var shown:Float = FlxEase.quadOut(FlxMath.bound((time - 4) / 2, 0, 1));
		error.alpha = shown;
		for (head in heads) head.alpha = shown * (StarGamble.story ? 0.4 : 1);
		if (StarGamble.story)
		{
			for (piece in ([question, pointer] : Array<FlxSprite>).concat(cast answers)) piece.alpha = shown;
			if (controls.UI_LEFT_P || controls.UI_RIGHT_P || controls.UI_UP_P || controls.UI_DOWN_P)
			{
				choose(!givingUp);
				FlxG.sound.play(Paths.sound('scrollMenu'));
			}
			if (controls.ACCEPT && shown > 0.3)
			{
				FlxG.sound.play(Paths.sound('$DIR/' + (givingUp ? 'smw_wrong' : 'starget')));
				leave(givingUp);
			}
		}
		else if (controls.ACCEPT) leave(false);
		else if (controls.BACK) leave(true);
	}

	/** Se va: con `out`, al menu (en la historia, se rinde); si no, se repite desde el principio. */
	public function leave(out:Bool)
	{
		leaving = true;
		FlxG.sound.music.stop();
		for (piece in members) if (piece != null) piece.visible = false;
		if (!out)
		{
			MusicBeatState.resetState(); // en la historia, `StarGamble` sigue igual: las mismas estrellas
			return;
		}
		Mods.loadTopMod();
		if (StarGamble.story)
		{
			StarGamble.songOver(false);
			return;
		}
		PlayState.deathCounter = 0;
		PlayState.seenCutscene = false;
		PlayState.chartingMode = false;
		StarGamble.toFreeplay();
	}
}
