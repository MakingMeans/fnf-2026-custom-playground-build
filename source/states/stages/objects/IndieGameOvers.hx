package states.stages.objects;

import backend.Controls;
import backend.GameLines;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * El game over de Choma (Indie Cross: Crossed Out): la carta de Cuphead. Los tiempos y los sitios, de su exe y del codigo publico de Indie Cross; comparados
 * con el video de sus game over (`docs/SONG_PORTS.md`, «Crossed Out y Choma»). Los demas (Sans, el alma, Bendy y los pesadilla) salieron del juego con Crossed
 * Out y su Nightmare el 29/12/2026: estan en `art/crossed_out/source`.
 */
class IndieGameOver extends GameOverCustom
{
	static inline final IMG:String = 'crossedout/';

	var time:Float = 0;

	function new()
	{
		super();
		autoLoop = false;
		lateEnd = true; // cada uno corta su musica a su manera
		GameOverSubstate.deathSoundName = GameOverSubstate.loopSoundName = GameOverSubstate.endSoundName = '';
	}

	override function update(elapsed:Float) time += elapsed;

	function image(key:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(IMG + key));
		return show(spr);
	}

	function atlas(key:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		spr.frames = Paths.getSparrowAtlas(IMG + key);
		return show(spr);
	}

	function show(spr:FlxSprite):FlxSprite
	{
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set();
		sub.add(spr);
		return spr;
	}

	inline function sound(key:String) FlxG.sound.play(Paths.sound(IMG + key));
}

/**
 * La carta de Cuphead: la cancion se queda detras, oscura y mas lenta, el fantasma de BF sube y, tras «YOU DIED!», sale la carta con lo que se habia
 * avanzado. RETRY y EXIT TO MENU se eligen con arriba y abajo.
 */
class CupheadGameOver extends IndieGameOver
{
	static inline final TILT:Float = -10;

	var died:FlxSprite;
	var card:FlxSprite;
	var runner:FlxSprite;
	var quote:FlxText;
	var buttons:Array<FlxSprite> = [];
	var selected:Int = 0;
	var phase:Int = 0;
	var progress:Float = 0;

	public function new()
	{
		super();
		endFadeDelay = 0;
		endFadeTime = 0.3;
	}

	override function create()
	{
		var play:PlayState = PlayState.instance;
		play.persistentDraw = true;
		sub.boyfriend.visible = false;
		play.boyfriend.alpha = 0;
		var cam:FlxCamera = FlxG.camera;
		cam.target = null;
		cam.scroll.copyFrom(sub.songScroll);
		if (ClientPrefs.data.flashing) cam.shake(0.005);
		for (other in FlxG.cameras.list) if (other != cam && other != play.camOther) FlxTween.tween(other, {alpha: 0}, 1);

		// la cancion, cada vez mas baja y mas lenta
		var music = FlxG.sound.music;
		progress = music.length > 0 ? FlxMath.bound(sub.songTime / music.length, 0, 1) : 0;
		music.onComplete = null;
		music.volume = 1;
		music.play(true, Math.max(sub.songTime, 0));
		music.fadeOut(2, 0.4);
		#if FLX_PITCH FlxTween.tween(music, {pitch: 0.5}, 2); #end
		sound('cup/death');

		var ghost:FlxSprite = atlas('cup/BF_Ghost');
		ghost.animation.addByPrefix('idle', 'thrtr instance 1', 24, true);
		ghost.animation.play('idle');
		ghost.scrollFactor.set(1, 1);
		ghost.screenCenter();
		ghost.x += 550;
		ghost.y += 180;
		FlxTween.tween(ghost, {y: -1500}, 4.25);

		var dark:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		dark.scale.set(FlxG.width * 4, FlxG.height * 4);
		dark.updateHitbox();
		dark.screenCenter();
		dark.alpha = 0.6;
		show(dark);

		died = image('cup/death');
		died.screenCenter();

		card = image('cup/cuphead_death');
		card.scale.set(1.2, 1.2);
		card.updateHitbox();
		card.screenCenter();
		card.angle = -55;
		card.alpha = 0;

		runner = atlas('cup/NewCupheadrunAnim');
		runner.animation.addByPrefix('run', 'Run_cycle_gif', 24, true);
		runner.animation.play('run');
		runner.scale.set(0.7, 0.7);
		runner.updateHitbox();
		runner.setPosition(0, 145);
		runner.angle = TILT;
		runner.alpha = 0;

		for (i => name in ['retry', 'menu'])
		{
			var button:FlxSprite = atlas('cup/buttons');
			button.animation.addByPrefix('idle', '$name basic', 24, true);
			button.animation.addByPrefix('selected', '$name white', 24, true);
			button.setPosition(i == 0 ? 618 : 560, i == 0 ? 503 : 577);
			button.angle = TILT;
			button.alpha = 0;
			buttons.push(button);
		}
		select(0);

		quote = new FlxText(0, 0, 500, '"' + FlxG.random.getObject(GameLines.list('indie_cuphead')) + '"');
		quote.setFormat(Paths.font('indiecross-memphis.otf'), 20, FlxColor.fromRGB(63, 68, 77), CENTER);
		show(quote);
		quote.angle = TILT;
		quote.screenCenter();
		quote.y -= 25;
		quote.alpha = 0;
	}

	function select(index:Int)
	{
		selected = index;
		for (i => button in buttons)
		{
			button.animation.play(i == index ? 'selected' : 'idle');
			button.updateHitbox();
		}
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (phase == 0 && time >= 1)
		{
			phase = 1;
			FlxTween.tween(died, {alpha: 0}, 0.7);
		}
		else if (phase == 1 && time >= 1.7)
		{
			phase = 2;
			FlxTween.tween(card, {angle: TILT}, 0.7, {ease: FlxEase.cubeOut});
			FlxTween.tween(card, {alpha: 1}, 0.7); // aparte y sin suavizar, como en el exe
		}
		else if (phase == 2 && time >= 2.2)
		{
			phase = 3;
			for (spr in [buttons[0], buttons[1], quote]) FlxTween.tween(spr, {alpha: 1}, 0.7, {ease: FlxEase.cubeOut});
			FlxTween.tween(runner, {alpha: 1}, 0.2, {ease: FlxEase.cubeOut});
			var way:Float = progress * 1.07;
			FlxTween.tween(runner, {x: 370.8 * way, y: 145 - 65.4 * way}, 2, {ease: FlxEase.cubeOut});
		}
		if (phase < 2 || sub.isEnding) return;

		var controls:Controls = Controls.instance;
		if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			select(1 - selected);
			sound('cup/select');
		}
		else if (selected == 1 && controls.ACCEPT)
		{
			sound('cup/select');
			sub.exitToMenu();
		}
	}

	override function canConfirm():Bool return phase >= 2 && selected == 0;

	override function confirm()
	{
		sound('cup/select');
		FlxG.sound.music.fadeOut(0.3);
	}

	override function leave()
	{
		#if FLX_PITCH FlxG.sound.music.pitch = 1; #end
	}
}
