package states.stages.objects;

import substates.GameOverCustom;
import substates.GameOverSubstate;

/**
 * Game over de Unbeatable (`GameOverSubstate.hx` del mod, `curStage == 'nesbeat'`): sin BF. La carta de ajuste de una tele con el rotulo que se
 * estropea ("NO SIGNAL", "GAME OVER", "YOU CANNOT BEAT US"), `UBdeath` al morir y su musica a los 1,5 s. Al reintentar, la imagen se apaga como
 * una tele vieja (con "Flashing lights"; sin el, se queda la carta) y funde a negro. La carta se ve con el filtro de tele de la cancion, que en el
 * mod sigue puesto al morir.
 */
class NesBeatGameOver extends GameOverCustom
{
	static inline final IMAGES:String = 'unbeatable/';

	var black:FlxSprite;
	var tvOff:FlxSprite;
	var time:Float = 0;
	var music:Bool = false;
	/** coolStartDeath del mod: cada 2 s (floor(1 + 108 BPM / 60)) desde que entra la musica, un golpe de zoom. */
	static inline var KICK:Float = 2;
	var nextKick:Float = 0;

	/** Los filtros de tele del escenario (vacio sin sombreadores). */
	var filters:Void->Array<openfl.filters.BitmapFilter>;

	public function new(filters:Void->Array<openfl.filters.BitmapFilter>)
	{
		super();
		this.filters = filters;
		autoLoop = false;
		endFadeDelay = 0.7; // endFadeTime (2) * 0.35 y * 0.65
		endFadeTime = 1.3;
		GameOverSubstate.deathSoundName = 'unbeatable/UBdeath';
		GameOverSubstate.loopSoundName = 'unbeatable/UBgameover';
		GameOverSubstate.endSoundName = 'unbeatable/UBconfirm';
	}

	override function create()
	{
		sub.boyfriend.visible = false;
		var cam:FlxCamera = FlxG.camera;
		cam.target = null;
		cam.scroll.set();
		cam.angle = 0;
		cam.zoom = 1;
		cam.filters = filters();

		// El mod centra los dos con el tamaño del primer fotograma del atlas, que es la carta (1313x754), y corre el rotulo (-75, +330)
		var x:Float = (FlxG.width - 1313) / 2;
		var y:Float = (FlxG.height - 754) / 2;
		screen('YCBU_GameOver_Assets', 'color screen', true).setPosition(x, y);
		screen('YCBU_GameOver_Assets', 'text', true).setPosition(x - 75, y + 330);

		black = new FlxSprite(-FlxG.width, -FlxG.height).makeGraphic(1, 1, FlxColor.BLACK);
		black.scale.set(FlxG.width * 3, FlxG.height * 3);
		black.updateHitbox();
		black.visible = false;
		sub.add(black);
		tvOff = screen('tv_trans', 'transition', false);
		tvOff.visible = false;
	}

	function screen(image:String, prefix:String, loop:Bool):FlxSprite
	{
		var sprite:FlxSprite = new FlxSprite();
		sprite.frames = Paths.getSparrowAtlas(IMAGES + image);
		sprite.animation.addByPrefix('anim', prefix, 24, loop);
		sprite.animation.play('anim');
		sprite.antialiasing = ClientPrefs.data.antialiasing;
		sub.add(sprite);
		return sprite;
	}

	override function update(elapsed:Float)
	{
		time += elapsed;
		if (sub.isEnding || time < 1.5) return;
		if (!music)
		{
			music = true;
			sub.startDeathLoop();
			nextKick = time + KICK;
		}
		else if (time >= nextKick)
		{
			nextKick += KICK;
			FlxG.camera.zoom = 1.1;
			FlxTween.tween(FlxG.camera, {zoom: 1}, 0.4, {ease: FlxEase.quadOut});
		}
	}

	override function confirm()
	{
		if (!ClientPrefs.data.flashing) return;
		black.visible = tvOff.visible = true;
		tvOff.animation.play('anim', true);
	}
}
