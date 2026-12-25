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
 *
 * 24/12/2026 (correcciones suyas): `flight`, para que vuele mas deprisa sin mover ni los avisos ni el golpe; `lean`, para esquivar echandose
 * atras (se aleja y se hace pequeno) en vez de saltar; y **avisos y sonidos propios de cada cancion** (`own`): se buscan en su carpeta y, si no
 * estan, valen los de siempre. Para ponerlos basta con dejar los archivos: `images/<carpeta>/alert.png` (o con su `.xml`, animada) y
 * `sounds/<carpeta>/warn.ogg`, `dodge.ogg` y `hit.ogg`.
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
	/** Lo que tarda en llegar, en ms: sale mas tarde que el segundo aviso y va mas rapido. Sin decirlo, sale con el. */
	public var flight:Float = 0;
	/** Esquivar echandose atras: lo que encoge (0,25 = se queda en el 75 %) y cuanto se aparta, en pixeles. Sin decirlo, salta. */
	public var lean:Float = 0;
	public var leanX:Float = 0;
	public var leanY:Float = 0;
	/** El dibujo, si cambia a mitad de cancion. */
	public var picture:Void->String;
	/** Lo que gira el dibujo por segundo, en grados, y cuanto se arquea su camino, en pixeles. */
	public var spin:Float = 0;
	public var arc:Float = 0;
	/** Fotogramas del dibujo, uno al lado del otro. */
	public var frames:Int = 1;
	/** Cuanto se agranda el dibujo. */
	public var size:Float = 1;
	/** No vuela: sale sobre BF y se cierra hasta el golpe (la mira de Shotgun Shell). */
	public var aim:Bool = false;
	/** Al dar, rebota hacia arriba girando y se desvanece (el caparazon de Mario's Madness), en vez de desaparecer. */
	public var bounces:Bool = false;
	/** Justo en el golpe, de o no de. */
	public var onStrike:Void->Void;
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
	var shiftX:Float = 0;
	/** Quien se esta echando atras y su tamano de siempre. */
	var leaning:Character;
	var leanScale:Array<Float>;
	var warnSound:String = 'qt/alert';
	var dodgeSound:String = 'qt/dodge01';
	var hitSound:String = 'qt/sawbladeHit';
	var ownAlert:Bool = false;
	var alertTime:Float = 0;

	/** Lo que el salto tiene levantado a BF ahora mismo: se lo suma a su sitio el escenario que lo coloca en absoluto en cada fotograma (Powerscaling). */
	public var lift(get, never):Float;
	inline function get_lift():Float return shiftY;

	static var noDodge:Bool = Sys.args().contains('-nododge');

	/** `times`: los golpes, en ms de cancion. `lead`: cuantos ms antes sale (y suena el segundo aviso); el primero, al doble. */
	public function new(play:PlayState, image:String, times:Array<Float>, lead:Float, teach:Int = 2, verb:String = 'TO DODGE!', ?own:String)
	{
		this.play = play;
		this.image = image;
		play.attackHits = 0; // esta cancion tiene ataques
		for (i => time in times)
			if (PlayState.startOnTime <= 0 || time > PlayState.startOnTime + 400) // empezando a mitad, los de antes no salen
			shots.push({time: time, lead: lead, teach: i < teach, stage: 0, spr: null, x: 0, y: 0});
		if (own != null)
		{
			inline function find(name:String, usual:String):String return there('sounds/$own/$name.${Paths.SOUND_EXT}', SOUND) ? '$own/$name' : usual;
			warnSound = find('warn', warnSound);
			dodgeSound = find('dodge', dodgeSound);
			hitSound = find('hit', hitSound);
			ownAlert = there('images/$own/alert.png', IMAGE);
		}
		for (sound in [warnSound, dodgeSound, hitSound]) Paths.sound(sound);
		Paths.image(image);

		alert = new FlxSprite();
		if (ownAlert && !there('images/$own/alert.xml', TEXT))
		{
			alert.loadGraphic(Paths.image('$own/alert'));
			if (alert.height > 230) alert.setGraphicSize(0, 230);
			alert.updateHitbox();
		}
		else
		{
			alert.frames = Paths.getSparrowAtlas(ownAlert ? '$own/alert' : 'qt/alert');
			alert.animation.addByPrefix('alert', ownAlert ? '' : 'kb_attack_animation_alert-single', 24, false);
		}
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
			}
			if (shot.stage == 2 && shot.spr == null && pos >= shot.time - flightOf(shot)) launch(shot);
			if (shot.stage == 2 && pos >= shot.time)
			{
				shot.stage = 3;
				strike(shot);
			}
			if (shot.spr != null) fly(shot, pos, elapsed);
		}
		if (!alert.visible) return;
		alertTime += elapsed;
		if (alert.animation.curAnim != null ? alert.animation.finished : alertTime > 0.42) alert.visible = help.visible = false;
	}

	/** Despues de que el juego coloque a BF: lo levanta sobre su sitio. */
	public function updatePost(elapsed:Float)
	{
		var bf:Character = play.boyfriend;
		if (bf == null) return;
		var up:Float = 0;
		if (jump >= 0)
		{
			jump += elapsed * play.playbackRate;
			if (jump >= JUMP_TIME) jump = -1;
			else up = Math.pow(Math.sin(jump / JUMP_TIME * Math.PI), 0.7);
		}
		var y:Float = lean > 0 ? -leanY * up : -jumpHeight * up;
		bf.y += y - shiftY;
		shiftY = y;
		if (lean <= 0) return;
		bf.x += leanX * up - shiftX;
		shiftX = leanX * up;
		if (leaning != null && (leaning != bf || up <= 0)) // ha acabado, o se ha cambiado de personaje a medias
		{
			if (leaning.exists) leaning.scale.set(leanScale[0], leanScale[1]);
			leaning = null;
		}
		if (up <= 0) return;
		if (leaning == null)
		{
			leaning = bf;
			leanScale = [bf.scale.x, bf.scale.y];
		}
		bf.scale.set(leanScale[0] * (1 - lean * up), leanScale[1] * (1 - lean * up));
	}

	/** Mirando el disco, no la lista de la compilacion: asi vale con dejar el archivo en la carpeta del juego. */
	static function there(key:String, type:openfl.utils.AssetType):Bool
		return sys.FileSystem.exists(Paths.getPath(key, type));

	inline function flightOf(shot:SpaceShot):Float
		return flight > 0 ? Math.min(flight, shot.lead) : shot.lead;

	function warn(shot:SpaceShot)
	{
		FlxG.sound.play(Paths.sound(warnSound), 0.7);
		alert.visible = true;
		alertTime = 0;
		if (alert.animation.exists('alert'))
		{
			alert.animation.play('alert', true);
			alert.updateHitbox();
		}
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
		var picked:flixel.graphics.FlxGraphic = Paths.image(picture != null ? picture() : image);
		shot.spr = new FlxSprite().loadGraphic(picked, frames > 1, Std.int(picked.width / frames), picked.height);
		if (frames > 1)
		{
			shot.spr.animation.add('loop', [for (i in 0...frames) i], 12, true);
			shot.spr.animation.play('loop');
		}
		shot.spr.antialiasing = ClientPrefs.data.antialiasing;
		shot.spr.scale.set(size, size);
		shot.spr.updateHitbox();
		play.insert(play.members.indexOf(play.boyfriendGroup) + 1, shot.spr);
		if (onThrow != null) onThrow();
		fly(shot, Conductor.songPosition, 0);
	}

	/** Va de donde salio a BF; si no le da, sigue de largo. */
	function fly(shot:SpaceShot, pos:Float, elapsed:Float)
	{
		var time:Float = flightOf(shot);
		var k:Float = (pos - (shot.time - time)) / time;
		var end:Array<Float> = to != null ? to() : middle(play.boyfriend);
		var spr:FlxSprite = shot.spr;
		if (aim)
		{
			var close:Float = 0.9 + 1.7 * Math.pow(Math.max(0, 1 - k), 1.4);
			spr.scale.set(close, close);
			spr.alpha = k < 1 ? Math.min(1, 0.25 + k * 1.5) : Math.max(0, 1 - (k - 1) * 5);
			spr.angle = 90 * Math.max(0, 1 - k);
			spr.setPosition(end[0] - spr.width / 2, end[1] - spr.height / 2);
			if (k > 1.2) finish(shot);
			return;
		}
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
		if (onStrike != null) onStrike();
		if (play.autoMechanics && !noDodge) dodge();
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
		if (bounces && shot.spr != null) bounce(shot.spr);
		else finish(shot);
		shot.stage = 4;
		shot.spr = null;
		FlxG.sound.play(Paths.sound(hitSound), 0.8);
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

	function bounce(spr:FlxSprite)
	{
		var rate:Float = play.playbackRate;
		FlxTween.tween(spr, {y: spr.y - 150}, 0.16 / rate, {ease: FlxEase.quadOut});
		FlxTween.tween(spr, {y: spr.y + 40}, 0.34 / rate, {ease: FlxEase.quadIn, startDelay: 0.16 / rate});
		FlxTween.tween(spr, {angle: spr.angle + 540, x: spr.x - 90}, 0.5 / rate);
		FlxTween.tween(spr, {alpha: 0}, 0.2 / rate, {startDelay: 0.3 / rate, onComplete: function(_)
		{
			play.remove(spr, true);
			spr.destroy();
		}});
	}

	function dodge()
	{
		dodging = true;
		canDodge = false;
		jump = 0;
		FlxG.sound.play(Paths.sound(dodgeSound), 0.8);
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
