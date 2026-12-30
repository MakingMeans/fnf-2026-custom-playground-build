package states.stages.objects;

import backend.InputFormatter;
import objects.Character;
import openfl.display.BitmapData;
import openfl.display.BlendMode;

/**
 * Los rayos de Dust Man en Let There Be Light (19/12/2026, peticion del usuario: no son del mod). La mecanica es la de las
 * sierras de QT (TerminationStage), con su aviso y sus sonidos: dos avisos, a dos pulsos y a uno, y el rayo. Se esquiva con
 * la tecla de esquivar (ESPACIO): 0,222 s a salvo y 0,102 s de recarga; el golpe se mira a los 0,09 s del disparo. No
 * esquivar cuesta media barra de vida (los dos primeros, que enseñan la tecla, quitan lo mismo pero no matan). Los dobles son dos rayos a un pulso uno de otro (hay que esquivar dos veces).
 *
 * Los momentos (SHOTS) caen en pulsos en los que el jugador no tiene ninguna nota a menos de 0,18 s, casi todos con un golpe
 * de la musica, en once tandas con descanso entre medias. En botplay se esquivan solos (con -nododge, ninguno).
 * PlayState.attackHits lleva los golpes recibidos: la estrella 'dodge' de Let There Be Light pide 5 o menos (20/12/2026).
 */
@:access(states.PlayState)
class RayAttacks
{
	static inline final DODGE_TIME:Float = 0.222;
	static inline final DODGE_COOLDOWN:Float = 0.102;
	static inline final HIT_DELAY:Float = 0.09;
	/** Media barra (la entera es 2). */
	/** El 35 % de la barra (20/12/2026; antes, la mitad): de vida llena se aguantan dos seguidos. */
	static inline final DAMAGE:Float = 0.7;
	/** Lo que dejan de vida como poco los que enseñan. */
	static inline final TEACH_FLOOR:Float = 0.2;
	/** Lo que tarda BF en saltar o apartarse y volver. */
	static inline final MOVE_TIME:Float = 0.32;
	static inline final BEAM_TIME:Float = 0.34;

	/** Pasos de la cancion de cada rayo. */
	static final SHOTS:Array<Int> = [
		96, 112, // 115 BPM: los dos primeros, con la tecla escrita debajo del aviso
		232, 252, 268, 284, 296, // la cancion acelera
		456, 472, 488,
		712, 736, 752,
		// (la escena) y el desguace
		1464, 1484, 1500, 1516,
		1672, 1688, 1704, 1720,
		1872, 1888, 1904, 1920,
		2120, 2152, 2184, 2216, 2220, // en los huecos del bombo; el ultimo, doble
		2392, 2408, 2420, 2424, // doble
		2640, 2656, 2672, 2688, // 115 BPM otra vez
		2912 // y uno para el final
	];
	/** Cuantos rayos llevan escrita la tecla. */
	static inline final TEACH:Int = 2;

	var play:PlayState;
	var actions:Array<RayAction> = [];
	var next:Int = 0;

	var alert:FlxSprite;
	var help:FlxText;
	var glow:FlxSprite;
	var core:FlxSprite;
	var beamTime:Float = -1;
	var beamFull:Bool = false;

	var dodging:Bool = false;
	var canDodge:Bool = true;
	var moveTime:Float = -1;
	var moveSide:Int = 1;
	var shiftX:Float = 0;
	var shiftY:Float = 0;

	/** De donde sale el rayo y a donde va (puntos de camGame). Los pone el escenario segun la fase. */
	public var aim:Void->Array<Float>;
	/** Como se aparta BF: true = salta (el rayo va de lado), false = se echa a un lado (va hacia la camara). */
	public var jumps:Bool = true;
	/** Le da un rayo: el escenario pone el parpadeo. */
	public var onHit:Void->Void;

	static var noDodge:Bool = Sys.args().contains('-nododge');

	public function new(play:PlayState)
	{
		this.play = play;
		play.attackHits = 0; // esta cancion tiene ataques
		for (i => shot in SHOTS)
		{
			var second:Bool = i > 0 && shot - SHOTS[i - 1] == 4;
			var double:Bool = i + 1 < SHOTS.length && SHOTS[i + 1] - shot == 4;
			if (!second)
			{
				actions.push({step: shot - 8, fire: false, double: double, teach: i < TEACH, first: true});
				actions.push({step: shot - 4, fire: false, double: double, teach: i < TEACH, first: false});
			}
			actions.push({step: shot, fire: true, double: false, teach: i < TEACH, first: false});
		}

		for (sound in ['qt/alert', 'qt/alertDouble', 'qt/dodge01', 'mech/hit', 'crossedout/shared/laser']) Paths.sound(sound);

		var graphic = beamGraphic();
		glow = beamSprite(graphic, 0xFFFF9A20);
		core = beamSprite(graphic, 0xFFFFF6D0);

		alert = new FlxSprite();
		alert.frames = Paths.getSparrowAtlas('qt/alert');
		alert.animation.addByPrefix('alert', 'kb_attack_animation_alert-single', 24, false);
		alert.animation.addByPrefix('alertDOUBLE', 'kb_attack_animation_alert-double', 24, false);
		alert.antialiasing = ClientPrefs.data.antialiasing;
		alert.cameras = [play.camHUD];
		alert.visible = false;
		play.add(alert);

		help = new FlxText(0, 0, 0, backend.GameLines.at('song_prompts', 0, ['KEY' => InputFormatter.actionName('dodge').toUpperCase()]), 34);
		help.setFormat(Paths.font('vcr.ttf'), 34, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		help.borderSize = 3;
		help.cameras = [play.camHUD];
		help.visible = false;
		play.add(help);
	}

	/** Un haz de luz: estrecho donde nace (a la izquierda) y ancho al final, con los bordes difuminados. */
	static function beamGraphic():flixel.graphics.FlxGraphic
	{
		var w:Int = 256;
		var h:Int = 64;
		var bmp:BitmapData = new BitmapData(w, h, true, 0);
		for (x in 0...w)
		{
			var half:Float = 0.2 + 0.8 * x / w;
			for (y in 0...h)
			{
				var d:Float = Math.abs((y + 0.5) / h * 2 - 1) / half;
				if (d >= 1) continue;
				bmp.setPixel32(x, y, (Std.int(255 * (1 - d * d) * (1 - d * d)) << 24) | 0xFFFFFF);
			}
		}
		return flixel.graphics.FlxGraphic.fromBitmapData(bmp);
	}

	function beamSprite(graphic:flixel.graphics.FlxGraphic, color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(graphic);
		spr.color = color;
		spr.blend = BlendMode.ADD;
		spr.antialiasing = true;
		spr.origin.set(0, spr.frameHeight / 2);
		spr.visible = false;
		play.insert(play.members.indexOf(play.boyfriendGroup), spr); // detras de BF y delante del rival
		return spr;
	}

	public function update(elapsed:Float)
	{
		var step:Float = play.curDecStep;
		// Cat Ears: el primer aviso de cada rayo, medio segundo antes
		var early:Float = play.warnAhead() * 1000 / Conductor.stepCrochet;
		while (next < actions.length && step >= actions[next].step - (actions[next].first ? early : 0))
		{
			var action:RayAction = actions[next++];
			if (step - action.step > 2 || play.endingSong || play.isDead) continue; // saltados (empezar a mitad de cancion)
			if (action.fire) fire(action.teach);
			else warn(action);
		}

		if (!play.cpuControlled && play.startedCountdown && !play.inCutscene && !play.endingSong && !play.paused
			&& Controls.instance.justPressed('dodge') && !dodging && canDodge)
			dodge();

		if (beamTime >= 0)
		{
			beamTime += elapsed * play.playbackRate;
			drawBeam();
		}
		if (alert.visible && alert.animation.finished) alert.visible = helpOn = false;
		if (!play.paused) objects.SoftShow.fade(help, helpOn, elapsed, 0.14);
	}

	/** Despues de que el juego coloque a BF: lo desplaza sobre su sitio. */
	public function updatePost(elapsed:Float)
	{
		var x:Float = 0;
		var y:Float = 0;
		if (moveTime >= 0)
		{
			moveTime += elapsed * play.playbackRate;
			if (moveTime >= MOVE_TIME) moveTime = -1;
			else
			{
				var k:Float = Math.pow(Math.sin(moveTime / MOVE_TIME * Math.PI), 0.7);
				if (jumps) y = -250 * k;
				else x = 300 * k * moveSide;
			}
		}
		place(x, y);
	}

	function place(x:Float, y:Float)
	{
		var bf:Character = play.boyfriend;
		if (bf == null) return;
		bf.x += x - shiftX;
		bf.y += y - shiftY;
		shiftX = x;
		shiftY = y;
	}

	/** Lo que esta desplazado BF: la camara no le sigue en el salto. */
	public inline function bfShift():Array<Float>
		return [shiftX, shiftY];

	/** Deja a BF en su sitio y quita lo que haya a la vista (antes de recolocarlo: cambio de fase, muerte). */
	public function land()
	{
		moveTime = -1;
		place(0, 0);
		beamTime = -1;
		glow.visible = core.visible = alert.visible = helpOn = help.visible = false;
	}

	var helpOn:Bool = false;

	function warn(action:RayAction)
	{
		#if debug
		trace('RAYO: aviso a ${Math.round(Conductor.songPosition) / 1000}s (disparo en el paso ${action.first ? action.step + 8 : action.step + 4})');
		#end
		FlxG.sound.play(Paths.sound(action.double ? 'qt/alertDouble' : 'qt/alert'), 0.8);
		alert.visible = true;
		alert.animation.play(action.double ? 'alertDOUBLE' : 'alert', true);
		alert.updateHitbox();
		alert.screenCenter(X);
		alert.y = 232;
		helpOn = action.teach;
		help.screenCenter(X);
		help.y = alert.y + 236;
		beamTime = 0; // un hilo de luz por donde va a ir
		beamFull = false;
		drawBeam();
	}

	function fire(teach:Bool)
	{
		FlxG.sound.play(Paths.sound('crossedout/shared/laser'), 0.75);
		beamTime = 0;
		beamFull = true;
		drawBeam();
		play.camGame.shake(0.006, 0.18);
		play.camHUD.shake(0.002, 0.18);
		if (play.autoMechanics && !noDodge) dodge();
		else saved();
		// se pregunta otra vez al llegar: quien esquivo un poco pronto puede haber vuelto ya a su sitio
		new FlxTimer().start(HIT_DELAY / play.playbackRate, function(_) if (!saved()) hit(teach));
	}

	/** Si no le da: esta esquivando, o lo esquivan solos el bloque o la carta cafe (para la estrella 'dodge', limpio: el, 27/12/2026). */
	function saved():Bool
	{
		if (dodging) return true;
		if (play.isDead || play.endingSong || !play.autoDodge()) return false;
		dodge();
		return true;
	}

	function hit(teach:Bool)
	{
		if (play.isDead || play.endingSong) return;
		play.attackHits++;
		FlxG.sound.play(Paths.sound('mech/hit'));
		if (onHit != null) onHit();
		play.health = teach ? Math.max(Math.min(play.health, TEACH_FLOOR), play.health - DAMAGE) : play.health - DAMAGE;
	}

	function dodge()
	{
		dodging = true;
		canDodge = false;
		moveTime = 0;
		moveSide = -moveSide;
		FlxG.sound.play(Paths.sound('qt/dodge01'));
		var longer:Float = DODGE_TIME * (play.spaceMargin() - 1); // Cat Ears: se esquiva mas rato, y se puede volver a pulsar igual de pronto
		new FlxTimer().start(DODGE_TIME + longer, function(_)
		{
			dodging = false;
			new FlxTimer().start(Math.max(0.01, DODGE_COOLDOWN - longer), function(_) canDodge = true);
		});
	}

	function drawBeam()
	{
		var length:Float = beamFull ? BEAM_TIME : 0.3;
		var left:Float = 1 - beamTime / length;
		glow.visible = core.visible = left > 0;
		if (left <= 0)
		{
			beamTime = -1;
			return;
		}
		var line:Array<Float> = aim();
		var dx:Float = line[2] - line[0];
		var dy:Float = line[3] - line[1];
		var long:Float = Math.sqrt(dx * dx + dy * dy);
		var thick:Float = line[4] * (beamFull ? Math.pow(left, 0.6) : 0.07);
		for (spr in [glow, core])
		{
			spr.setPosition(line[0], line[1] - spr.frameHeight / 2);
			spr.angle = Math.atan2(dy, dx) * 180 / Math.PI;
			spr.scale.set(long / spr.frameWidth, thick * (spr == glow ? 1.5 : 0.7) / spr.frameHeight);
			spr.alpha = beamFull ? Math.min(1, left * 2) : left * 0.8;
		}
	}
}

typedef RayAction =
{
	var step:Int;
	/** El primer aviso del rayo: con las Cat Ears sale antes. */
	var first:Bool;
	var fire:Bool;
	var double:Bool;
	var teach:Bool;
}
