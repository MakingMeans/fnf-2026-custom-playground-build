package states.stages.objects;

import backend.InputFormatter;
import objects.Character;

/**
 * Ataques que se esquivan con ESPACIO y que llegan volando (23/12/2026, W4): los huesos de Atrocity y los caparazones de Paranoia. La
 * mecanica es la de los rayos de Let There Be Light (RayAttacks): dos avisos, el golpe y un salto con recarga. Se diferencian en que lo que
 * ataca se ve venir: sale del rival con el segundo aviso y llega justo en el golpe.
 *  - `PlayState.attackHits` lleva los golpes, para la mision 'dodge'. La carta cafe (o el Task Manager) esquiva sola pero cuenta como
 *    golpe; un bloque cafe, no.
 *  - El dano pasa por `healthLoss`: la Skull lo dobla y la tirita lo baja.
 *  - Cat Ears: los dos avisos salen medio segundo antes.
 * En botplay se esquivan solos (con -nododge, ninguno).
 *
 * 24/12/2026: con `returns`, ESPACIO no esquiva sino que **devuelve** lo que llega (las bombas de Whitty, W1X y W14): vuelve por donde vino y, al llegar,
 * `onReturn`. `onSave`: al librarse de uno.
 */
@:access(states.PlayState)
class SpaceAttacks
{
	static inline final DODGE_TIME:Float = 0.26;
	static inline final DODGE_COOLDOWN:Float = 0.1;
	static inline final HIT_DELAY:Float = 0.09;
	/** Lo que tarda el salto, y lo alto que es. */
	static inline final JUMP_TIME:Float = 0.4;

	/** Lo que quita un golpe (la barra entera es 2). */
	public var damage:Float = 0.4;
	public var jumpHeight:Float = 190;
	/** Lo que gira el dibujo por segundo, en grados, y cuanto se arquea su camino, en pixeles. */
	public var spin:Float = 0;
	public var arc:Float = 0;
	/** De donde sale y a donde llega (el centro del dibujo, en el mundo); sin decirlo, del rival a BF. */
	public var from:Void->Array<Float>;
	public var to:Void->Array<Float>;
	/** Al salir y al dar: sonidos y animaciones del escenario. */
	public var onThrow:Void->Void;
	public var onHit:Void->Void;
	public var onSave:Void->Void;
	/** El primer aviso. */
	public var onWarn:Void->Void;
	public var returns:Bool = false;
	public var onReturn:Void->Void;
	/** Lo que tarda en volver, en ms, y lo que dice la ayuda. */
	static inline final BACK_TIME:Float = 300;

	var play:PlayState;
	var image:String;
	var shots:Array<SpaceShot> = [];
	var alert:FlxSprite;
	var help:FlxText;
	var dodging:Bool = false;
	var canDodge:Bool = true;
	var jump:Float = -1;
	var shiftY:Float = 0;

	/** Lo que el salto tiene levantado a BF ahora mismo: se lo suma a su sitio el escenario que lo coloca en absoluto en cada fotograma (Powerscaling). */
	public var lift(get, never):Float;
	inline function get_lift():Float return shiftY;

	static var noDodge:Bool = Sys.args().contains('-nododge');

	/** `times`: los golpes, en ms de cancion. `lead`: cuantos ms antes sale (y suena el segundo aviso); el primero, al doble. */
	public function new(play:PlayState, image:String, times:Array<Float>, lead:Float, teach:Int = 2, verb:String = 'TO DODGE!')
	{
		this.play = play;
		this.image = image;
		play.attackHits = 0; // esta cancion tiene ataques
		for (i => time in times)
			if (PlayState.startOnTime <= 0 || time > PlayState.startOnTime + 400) // empezando a mitad, los de antes no salen
			shots.push({time: time, lead: lead, teach: i < teach, stage: 0, spr: null, x: 0, y: 0});
		for (sound in ['qt/alert', 'qt/dodge01', 'qt/sawbladeHit']) Paths.sound(sound);
		Paths.image(image);

		alert = new FlxSprite();
		alert.frames = Paths.getSparrowAtlas('qt/alert');
		alert.animation.addByPrefix('alert', 'kb_attack_animation_alert-single', 24, false);
		alert.antialiasing = ClientPrefs.data.antialiasing;
		alert.cameras = [play.camOther]; // por encima de lo que tapa la pantalla (la oscuridad de Paranoia)
		alert.visible = false;
		play.add(alert);

		help = new FlxText(0, 0, 0, 'PRESS [${InputFormatter.actionName("dodge").toUpperCase()}] $verb', 34);
		help.setFormat(Paths.font('vcr.ttf'), 34, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		help.borderSize = 3;
		help.cameras = [play.camOther];
		help.visible = false;
		play.add(help);
	}

	public function update(elapsed:Float)
	{
		var pos:Float = Conductor.songPosition;
		var early:Float = play.warnAhead() * 1000;
		if (!play.cpuControlled && play.startedCountdown && !play.inCutscene && !play.endingSong && !play.paused
			&& Controls.instance.justPressed('dodge') && !play.lockAte && !dodging && canDodge)
			dodge();
		for (shot in shots)
		{
			if (shot.stage == 5)
			{
				flyBack(shot, pos, elapsed);
				continue;
			}
			if (shot.stage > 3) continue;
			if (pos > shot.time + 1500 || play.isDead || play.endingSong) // saltados (empezar a mitad de cancion)
			{
				finish(shot);
				continue;
			}
			if (shot.stage == 0 && pos >= shot.time - shot.lead * 2 - early)
			{
				shot.stage = 1;
				warn(shot);
				if (onWarn != null) onWarn();
			}
			if (shot.stage == 1 && pos >= shot.time - shot.lead)
			{
				shot.stage = 2;
				warn(shot);
				launch(shot);
			}
			if (shot.stage == 2 && pos >= shot.time)
			{
				shot.stage = 3;
				strike(shot);
			}
			if (shot.spr != null) fly(shot, pos, elapsed);
		}
		if (alert.visible && alert.animation.finished) alert.visible = help.visible = false;
	}

	/** Despues de que el juego coloque a BF: lo levanta sobre su sitio. */
	public function updatePost(elapsed:Float)
	{
		var bf:Character = play.boyfriend;
		if (bf == null) return;
		var y:Float = 0;
		if (jump >= 0)
		{
			jump += elapsed * play.playbackRate;
			if (jump >= JUMP_TIME) jump = -1;
			else y = -jumpHeight * Math.pow(Math.sin(jump / JUMP_TIME * Math.PI), 0.7);
		}
		bf.y += y - shiftY;
		shiftY = y;
	}

	function warn(shot:SpaceShot)
	{
		FlxG.sound.play(Paths.sound('qt/alert'), 0.7);
		alert.visible = true;
		alert.animation.play('alert', true);
		alert.updateHitbox();
		alert.screenCenter(X);
		alert.y = 232;
		help.visible = shot.teach;
		help.screenCenter(X);
		help.y = alert.y + 236;
	}

	function launch(shot:SpaceShot)
	{
		var start:Array<Float> = from != null ? from() : middle(play.dad);
		shot.x = start[0];
		shot.y = start[1];
		shot.spr = new FlxSprite().loadGraphic(Paths.image(image));
		shot.spr.antialiasing = ClientPrefs.data.antialiasing;
		play.insert(play.members.indexOf(play.boyfriendGroup) + 1, shot.spr);
		if (onThrow != null) onThrow();
		fly(shot, Conductor.songPosition, 0);
	}

	/** Va de donde salio a BF; si no le da, sigue de largo. */
	function fly(shot:SpaceShot, pos:Float, elapsed:Float)
	{
		var k:Float = (pos - (shot.time - shot.lead)) / shot.lead;
		var end:Array<Float> = to != null ? to() : middle(play.boyfriend);
		var spr:FlxSprite = shot.spr;
		spr.setPosition(shot.x + (end[0] - shot.x) * k - spr.width / 2, shot.y + (end[1] - shot.y) * k - Math.sin(Math.min(k, 1.6) * Math.PI) * arc - spr.height / 2);
		spr.angle += spin * elapsed;
		if (k > 1.9) finish(shot);
	}

	static function middle(char:Character):Array<Float>
		return [char.x + char.width / 2, char.y + char.height / 2];

	function finish(shot:SpaceShot)
	{
		shot.stage = 4;
		if (shot.spr == null) return;
		play.remove(shot.spr, true);
		shot.spr.destroy();
		shot.spr = null;
	}

	function strike(shot:SpaceShot)
	{
		if (play.cpuControlled && !noDodge) dodge();
		else saved();
		// se pregunta otra vez al llegar: quien esquivo un poco pronto puede haber caido ya
		new FlxTimer().start(HIT_DELAY / play.playbackRate, function(_)
		{
			if (play.isDead || play.endingSong) return;
			if (!saved())
			{
				hit(shot);
				return;
			}
			if (onSave != null) onSave();
			if (!returns || shot.spr == null) return;
			shot.stage = 5;
			shot.time = Conductor.songPosition;
			shot.x = shot.spr.x + shot.spr.width / 2;
			shot.y = shot.spr.y + shot.spr.height / 2;
		});
	}

	/** Vuelve a quien la tiro. */
	function flyBack(shot:SpaceShot, pos:Float, elapsed:Float)
	{
		var k:Float = Math.min(1, (pos - shot.time) / BACK_TIME);
		var end:Array<Float> = from != null ? from() : middle(play.dad);
		var spr:FlxSprite = shot.spr;
		spr.setPosition(shot.x + (end[0] - shot.x) * k - spr.width / 2, shot.y + (end[1] - shot.y) * k - Math.sin(k * Math.PI) * arc * 0.5 - spr.height / 2);
		spr.angle -= (spin + 360) * elapsed;
		if (k < 1 && !play.isDead) return;
		finish(shot);
		if (onReturn != null) onReturn();
	}

	/** Si no le da: esta esquivando, o lo esquivan solos el bloque, la carta cafe o el Task Manager. */
	function saved():Bool
	{
		if (dodging) return true;
		if (!play.autoDodge()) return false;
		dodge();
		if (play.cardDodgedLast) play.attackHits++; // carta cafe: esquiva sola, pero la mision lo cuenta como golpe
		return true;
	}

	function hit(shot:SpaceShot)
	{
		play.attackHits++;
		finish(shot);
		FlxG.sound.play(Paths.sound('qt/sawbladeHit'), 0.8);
		play.camGame.shake(0.008, 0.2);
		var bf:Character = play.boyfriend;
		if (bf != null)
		{
			bf.color = 0xFFFF6060;
			new FlxTimer().start(0.25, function(_) if (bf.exists) bf.color = FlxColor.WHITE);
			if (bf.hasAnimation('hurt')) bf.playAnim('hurt', true);
			else if (bf.hasAnimation('singDOWNmiss')) bf.playAnim('singDOWNmiss', true);
		}
		if (onHit != null) onHit();
		// los que ensenan la tecla no matan
		var left:Float = play.health - damage * play.healthLoss;
		play.health = shot.teach ? Math.max(Math.min(play.health, 0.2), left) : left;
	}

	function dodge()
	{
		dodging = true;
		canDodge = false;
		jump = 0;
		FlxG.sound.play(Paths.sound('qt/dodge01'), 0.8);
		new FlxTimer().start(DODGE_TIME, function(_)
		{
			dodging = false;
			new FlxTimer().start(DODGE_COOLDOWN, function(_) canDodge = true);
		});
	}
}

typedef SpaceShot =
{
	var time:Float;
	var lead:Float;
	var teach:Bool;
	var stage:Int; // 0 espera, 1 primer aviso, 2 volando, 3 ha llegado, 4 acabado, 5 de vuelta a quien la tiro
	var spr:FlxSprite;
	var x:Float;
	var y:Float;
}
