package states.stages.objects;

import backend.Controls;
import backend.GameLines;
import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Los game over de Indie Cross: Crossed Out. El mod elige uno segun el acto en que se muere (`PlayState::doDeathCheck` de su exe): la carta de Cuphead
 * (`CupheadGameOver`), el BF de siempre en el pasillo de Sans (`HallGameOver`), el alma que se rompe en la batalla (`SoulGameOver`), «REANIMATE» con
 * Bendy (`BendyGameOver`) y la pantalla en negro con los pesadilla (`BlackGameOver`). Los tiempos y los sitios, de su exe y del codigo publico de
 * Indie Cross; comparados con el video de sus game over (`docs/SONG_PORTS.md`, «Crossed Out y Choma»).
 */
class IndieGameOver extends GameOverCustom
{
	static inline final IMG:String = 'crossedout/';

	var time:Float = 0;

	public static function make(kind:String):IndieGameOver
	{
		return switch (kind)
		{
			case 'cuphead': new CupheadGameOver(false);
			case 'cupheadMad': new CupheadGameOver(true);
			case 'soul': new SoulGameOver(false);
			case 'soulBlue': new SoulGameOver(true);
			case 'bendy': new BendyGameOver();
			case 'black': new BlackGameOver();
			default: new HallGameOver();
		}
	}

	function new()
	{
		super();
		autoLoop = false;
		lateEnd = true; // cada uno corta su musica a su manera
		GameOverSubstate.deathSoundName = GameOverSubstate.loopSoundName = GameOverSubstate.endSoundName = '';
	}

	override function update(elapsed:Float) time += elapsed;

	/** En negro, sin BF; la camara, derecha. `zoom` 0 = el que llevara la cancion. */
	function empty(zoom:Float = 0)
	{
		sub.boyfriend.visible = false;
		var cam:FlxCamera = FlxG.camera;
		cam.target = null;
		cam.scroll.set();
		cam.angle = 0;
		if (zoom > 0) cam.zoom = zoom;
	}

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

	var mad:Bool;
	var died:FlxSprite;
	var card:FlxSprite;
	var runner:FlxSprite;
	var quote:FlxText;
	var buttons:Array<FlxSprite> = [];
	var selected:Int = 0;
	var phase:Int = 0;
	var progress:Float = 0;

	public function new(mad:Bool)
	{
		super();
		this.mad = mad;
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

		card = image(mad ? 'cup/cuphead_death2' : 'cup/cuphead_death');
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

		quote = new FlxText(0, 0, 500, '"' + FlxG.random.getObject(GameLines.list(mad ? 'indie_cuphead_mad' : 'indie_cuphead')) + '"');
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

/** El pasillo de Sans, la cascada y la guitarra: el BF de siempre, con la musica del mod. */
class HallGameOver extends IndieGameOver
{
	public function new()
	{
		super();
		autoLoop = true;
		lateEnd = false;
		endFadeDelay = 1;
		GameOverSubstate.deathSoundName = 'fnf_loss_sfx';
		GameOverSubstate.loopSoundName = 'crossedout/gameOverNormal';
		GameOverSubstate.endSoundName = 'crossedout/gameOverEnd';
	}

	override function create()
	{
		var bf:objects.Character = sub.boyfriend;
		if (bf.hasAnimation('deathLoop')) bf.playAnim('deathLoop', true);
		var cam:FlxCamera = FlxG.camera;
		cam.target = null;
		cam.angle = 0;
		cam.zoom = 1;
		cam.scroll.set();
		var drawn:flixel.math.FlxRect = bf.getScreenBounds(null, cam);
		// en el mod no queda centrado del todo: su camara va al medio del dibujo de morir, no al de la calavera
		cam.scroll.set(drawn.x + drawn.width / 2 - FlxG.width / 2 + 40, drawn.y + drawn.height / 2 - FlxG.height / 2 + 6);
		drawn.put();
		// entra de golpe: de 0,5 a 1 en 0,15 s
		cam.zoom = 0.5;
		FlxTween.num(0.5, 1, 0.15, {ease: FlxEase.elasticOut}, function(v:Float) cam.zoom = v);
		if (bf.hasAnimation('firstDeath')) bf.playAnim('firstDeath', true);
	}
}

/** La batalla de Undertale: el alma se parte, «GAME OVER» y una frase de Sans, letra a letra. Azul con el Sans pesadilla. */
class SoulGameOver extends IndieGameOver
{
	/** Fotogramas del alma partida antes de romperse en trozos. */
	static inline final SPLIT:Int = 15;
	static inline final CHARS:Float = 20;

	var blue:Bool;
	var soul:FlxSprite;
	var title:FlxSprite;
	var text:FlxText;
	var line:String;
	var shown:Int = 0;
	var phase:Int = 0;

	public function new(blue:Bool)
	{
		super();
		this.blue = blue;
		endFadeDelay = 0;
		endFadeTime = 2;
		GameOverSubstate.loopSoundName = 'crossedout/GameOverSans';
	}

	override function create()
	{
		empty(1);
		sound('sans/utDie');
		soul = atlas(blue ? 'sans/Soul_dedBlue' : 'sans/Soul_ded');
		soul.antialiasing = false;
		soul.animation.addByIndices('split', 'UTdeath', [for (i in 0...SPLIT) i], '', 30, false);
		soul.animation.addByIndices('break', 'UTdeath', [for (i in SPLIT...68) i], '', 30, false);
		soul.animation.play('split');
		soul.screenCenter(X);
		soul.y = 120;

		title = image('sans/gameover');
		title.scale.set(1.5, 1.5);
		title.updateHitbox();
		title.screenCenter();
		title.y -= 150;
		title.alpha = 0;

		line = FlxG.random.getObject(GameLines.list(blue ? 'indie_sans_nightmare' : 'indie_sans'));
		text = new FlxText(200, 400, FlxG.width, '');
		text.setFormat(Paths.font('indiecross-sans.ttf'), 35, FlxColor.WHITE, LEFT);
		show(text);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (phase == 0 && time >= 1.3)
		{
			phase = 1;
			soul.animation.play('break');
		}
		else if (phase == 1 && time >= 2.7)
		{
			phase = 2;
			FlxTween.tween(title, {alpha: 1}, 1);
			if (!sub.isEnding) sub.startDeathLoop();
		}
		if (time < 3.6 || shown >= line.length) return;
		var until:Int = Std.int(Math.min((time - 3.6) * CHARS, line.length));
		if (until <= shown) return;
		var letter:String = line.charAt(until - 1);
		shown = until;
		text.text = line.substr(0, shown);
		if (letter != ' ' && letter != '\n') sound(blue ? 'sans/snd_txtsansNM' : 'sans/snd_txtsans');
	}

	override function canConfirm():Bool return phase >= 2;
	override function confirm() FlxG.sound.music.fadeOut(2);
}

/** Bendy: el susto en negro y, a los 2 s, «REANIMATE» con el latido. Al reintentar, el video del portal antes de la cancion (`portal`). */
class BendyGameOver extends IndieGameOver
{
	/** La proxima vez que empiece la cancion, antes va el video del portal. */
	public static var portal:Bool = false;

	var words:FlxSprite;

	public function new()
	{
		super();
		GameOverSubstate.loopSoundName = 'crossedout/heartbeat';
	}

	override function create()
	{
		empty();
		sound('bendy/jumpscare');
		words = atlas('bendy/restart');
		words.animation.addByPrefix('loop', 'Reset', 24, false);
		words.animation.play('loop');
		words.screenCenter();
		words.alpha = 0;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (words.alpha > 0 || time < 2 || sub.isEnding) return;
		words.alpha = 1;
		words.animation.play('loop');
		sub.startDeathLoop();
	}

	override function confirm()
	{
		FlxG.sound.music.stop();
		words.alpha = 1;
		// en el mod «enter» junta las dos animaciones («Res» tambien es el principio de «Reset») y el destello cae cuando ya esta en negro
		words.animation.play('loop', true);
		sound('bendy/click');
		portal = true;
	}
}

/** Los pesadilla y el final: solo el susto y la pantalla en negro. */
class BlackGameOver extends IndieGameOver
{
	public function new() super();

	override function create()
	{
		empty();
		sound('shared/jumpscare');
	}

	override function confirm() sound('bendy/click');
}
