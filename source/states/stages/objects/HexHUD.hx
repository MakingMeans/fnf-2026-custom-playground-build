package states.stages.objects;

import flixel.util.FlxStringUtil;

/**
 * HUD de Hex V3 (scripts/modules/HEX-HUD.hxc y cppia-src/kade/hex/modules/KE_QOL.hx del mod) sobre el de Psych
 * (HexStage, 18/12/2026):
 *  - Franjas negras arriba y abajo (67 px) y un circulo en cada esquina de abajo (el de la derecha a 1,5 y volteado), en
 *    una camara entre la del juego y camHUD (las flechas van por encima).
 *  - Barra de vida: su marco (hex/healthBar, a 1,14 x 1,02, con el relleno a 4 px del borde y el marco encima) al 0,9
 *    de la pantalla (al 0,1 con downscroll) y centrada. Los colores de KE_QOL (Hex en Glitcher, rojo; BF, azul) los
 *    llevan los JSON de los personajes. Los iconos, centrados en la barra.
 *  - Puntuacion de Kade Engine: "Score: X • Accuracy: Y%" (sick y good menos fallos, entre las notas jugadas; 100 %
 *    antes de la primera), AristaLight 26 con borde, centrada 40 px por debajo de la barra (por encima con downscroll).
 *  - El tiempo que queda (m:ss) en Arista 42, arriba en el centro (abajo con downscroll), en vez de la barra de tiempo
 *    de Psych; aparece poco a poco al empezar la cancion. Si la barra de tiempo esta apagada en las opciones, no sale.
 * Lo que no se porta: su menu de pausa, sus transiciones y la cuenta atras (este juego empieza con el rotulo).
 */
@:access(states.PlayState)
@:access(objects.Bar)
class HexHUD
{
	var play:PlayState;
	var timer:FlxText;

	public function new(play:PlayState, barsCam:FlxCamera)
	{
		this.play = play;
		var low:Bool = !ClientPrefs.data.downScroll;

		// franjas y circulos (barsCam, debajo de camHUD)
		var top = new FlxSprite(-4, -4).makeGraphic(1, 1, FlxColor.WHITE);
		var bottom = new FlxSprite(-4, FlxG.height - 67).makeGraphic(1, 1, FlxColor.WHITE);
		for (bar in [top, bottom])
		{
			bar.color = FlxColor.BLACK;
			bar.scale.set(FlxG.width + 8, 67 + 4);
			bar.updateHitbox();
		}
		var left = new FlxSprite().loadGraphic(Paths.image('hex/circle'));
		left.setPosition(-2, FlxG.height - left.height);
		var right = new FlxSprite().loadGraphic(Paths.image('hex/circle'));
		right.scale.set(1.5, 1.5);
		right.flipX = true;
		right.origin.set(0, 0);
		right.setPosition(FlxG.width - right.width * 1.5, FlxG.height - right.height);
		for (spr in [top, bottom, left, right])
		{
			spr.scrollFactor.set();
			spr.antialiasing = ClientPrefs.data.antialiasing;
			spr.cameras = [barsCam];
			play.add(spr);
		}

		// barra de vida
		var bar = play.healthBar;
		bar.bg.loadGraphic(Paths.image('hex/healthBar'));
		bar.bg.scale.set(1.14, 1.02);
		bar.bg.updateHitbox();
		bar.barOffset.set(4, 4);
		bar.barWidth = Std.int(bar.bg.width - 8);
		bar.barHeight = Std.int(bar.bg.height - 8);
		// el relleno, del tamano del marco ya escalado (si no, el recorte de Psych sale estirado)
		bar.leftBar.makeGraphic(Std.int(bar.bg.width), Std.int(bar.bg.height), FlxColor.WHITE);
		bar.rightBar.makeGraphic(Std.int(bar.bg.width), Std.int(bar.bg.height), FlxColor.WHITE);
		bar.y = low ? FlxG.height * 0.9 : FlxG.height * 0.1;
		bar.screenCenter(X);
		bar.regenerateClips();
		// V-Slice centra los iconos en su barra (4 px por debajo del marco)
		play.iconP1.y = play.iconP2.y = bar.y + 4 - 75;

		// puntuacion
		var score = play.scoreTxt;
		score.setFormat(Paths.font('hex-arista-light.ttf'), 26, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		score.borderSize = 1;
		score.y = bar.y + (low ? 40 : -40);
		play.updateScoreText = updateScore;
		updateScore();

		// tiempo
		play.timeBar.visible = play.timeTxt.visible = false;
		if (ClientPrefs.data.timeBarType != 'Disabled')
		{
			timer = new FlxText(0, low ? 10 : FlxG.height - 57, 0, '', 20);
			timer.setFormat(Paths.font('hex-arista.ttf'), 42, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			timer.antialiasing = ClientPrefs.data.antialiasing;
			timer.scrollFactor.set();
			timer.alpha = 0;
			play.uiGroup.add(timer);
		}
	}

	/** KE_QOL.applyScoreText. */
	function updateScore()
	{
		var sicks:Int = play.ratingsData[0].hits;
		var goods:Int = play.ratingsData[1].hits;
		var total:Int = play.songMisses;
		for (r in play.ratingsData) total += r.hits;
		var acc:Float = total == 0 ? 1 : FlxMath.bound((sicks + goods - play.songMisses) / total, -1, 1);
		var text:String = 'Score: ' + FlxStringUtil.formatMoney(Math.max(play.songScore, 0), false, true);
		if (acc < 0) text += ' • Accuracy: 0% (' + Std.int(acc * 100) + '%)';
		else text += ' • Accuracy: ' + Std.int(acc * 100) + '%';
		play.scoreTxt.text = text;
	}

	/** HEX-HUD.onUpdate: el tiempo que queda. */
	public function update(elapsed:Float)
	{
		if (timer == null || play.startingSong || play.songLength <= 0) return;
		if (timer.alpha < 1) timer.alpha = Math.min(1, timer.alpha + 0.02 * elapsed * 60);
		var left:Float = Math.max(0, (play.songLength - Conductor.songPosition) / 1000);
		var seconds:Float = left % 60;
		timer.text = Std.int(left / 60) + ':' + (seconds < 10 ? '0' : '') + Std.int(seconds);
		timer.screenCenter(X);
	}
}
