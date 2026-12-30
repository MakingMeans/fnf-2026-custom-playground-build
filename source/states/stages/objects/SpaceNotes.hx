package states.stages.objects;

import flixel.math.FlxPoint;
import objects.Note;

/**
 * Notas de ESPACIO en medio de tus cuatro flechas (23/12/2026, W4): las palmas de Execution Clap. Es la mecanica de VS Vamp (VampStage),
 * sin su sangre. Tu fila se abre 52 px a cada lado para dejarle sitio al receptor. Desde el 25/12/2026 son los anillos de Triple Trouble (el los prefiere a las manos
 * que dibuje yo, images/w4/clap*.png, w9/clap*.png y w3x/hands*.png), solo el dibujo: ni cuentan anillos ni perdonan fallos. Suenan todos a `RING`, una
 * palmada fuerte que eligio el entre ocho (25/12: «un sonido, que no sea el del ring»; tools/build_ring_note_sound.py).
 *    Tambien Ievan Polkka (30/12/2026, el usuario): antes, un puerro. `picture` queda para un dibujo propio; ninguna cancion lo usa.
 *  - `PlayState.spaceMisses` lleva las falladas (mision 'space'); una fallada cuenta ademas como fallo.
 *  - Al acertar un anillo, su destello (`RingSplash`; 30/12/2026).
 *  - Pulsar ESPACIO sin nota quita un poco de vida.
 *  - Carta o bloque cafe: se tocan solas. Para la mision, tocadas.
 */
@:access(states.PlayState)
class SpaceNotes
{
	static inline final X_SHIFT:Float = 52;
	static inline final HIT_WINDOW:Float = 160;
	/** Un 12 % de la barra (30/12/2026, el usuario: el doble que antes). */
	static inline final MISS:Float = 0.24;
	static inline final GHOST:Float = 0.05;
	static inline final RING:String = 'ring_note';
	/** Cat Ears: suena un aviso medio segundo antes de una nota si la anterior queda a mas de esto (ms): el primero de cada tanda. */
	public static inline final EARS_GAP:Float = 1100;

	/** Al dar una y al fallarla: lo que quiera el escenario. */
	public var onHit:Void->Void;
	public var onMiss:Void->Void;

	var play:PlayState;
	var times:Array<Float>;
	var notes:Array<FlxSprite> = [];
	var done:Array<Bool> = [];
	/** Las falladas: siguen de largo mientras se apagan. */
	var lost:Array<FlxSprite> = [];
	var next:Int = 0;
	var earsAt:Int = -1;
	var strum:FlxSprite;
	var center:FlxPoint;
	var scoreNote:Note;
	var press:Float = 0;
	var missTest:Bool = Sys.args().contains('-spacemiss');

	/** Ya se ha abierto el hueco entre las cuatro flechas. */
	var opened:Bool;

	/** Se crea en createPost. Con un video de entrada (Fantasy Girl 01) las flechas todavia no existen: el hueco se abre en cuanto salen. `times`, en ms de cancion y en orden. */
	public function new(play:PlayState, times:Array<Float>, ?sound:String, ?picture:String)
	{
		if (sound == null) sound = RING;
		this.picture = picture;
		this.play = play;
		this.times = times;
		hitSound = sound;
		Paths.sound(sound);
		if (backend.FourKeys.on) // son flechas del chart: de aqui solo queda el sonido y lo que haga el escenario
		{
			fourKeys = true;
			play.centerHit = function()
			{
				clapSound();
				if (onHit != null) onHit();
			};
			return;
		}
		play.spaceMisses = 0; // esta cancion tiene notas de ESPACIO
		if (times.length > 0) play.sawMechanic('5k');
		center = FlxPoint.get();
		strum = make('-strum');
		if (picture == null)
		{
			strum.animation.addByPrefix('static', 'arrowRING', 24, false);
			strum.animation.addByPrefix('pressed', 'note circle', 24, false);
			strum.animation.addByPrefix('confirm', 'ring confirm', 18, false);
		}
		show('static');
		strum.visible = false;
		opened = false;
		follow();
		for (time in times)
		{
			var note:FlxSprite = make('');
			if (picture == null)
			{
				note.animation.addByPrefix('ring', 'blue0', 24, false);
				note.animation.play('ring');
				note.updateHitbox();
			}
			note.visible = false;
			note.x = center.x - note.width / 2;
			notes.push(note);
			done.push(time < PlayState.startOnTime); // empezando a mitad, las de antes ya no estan
		}
		// para el SICK!! y la precision de Psych
		scoreNote = new Note(0, 0, null, false, true);
		scoreNote.noteSplashData.disabled = true;
		if (picture == null)
		{
			splash = new RingSplash(strum);
			play.add(splash);
			play.mirrored.push(splash);
		}
	}

	/** El destello al acertar un anillo; los puerros no lo llevan. */
	var splash:RingSplash;

	var hitSound:String;
	var picture:String;
	/** En 4 teclas (backend/FourKeys) no hay tecla del medio. */
	var fourKeys:Bool = false;

	function clapSound()
		FlxG.sound.play(Paths.sound(hitSound), hitSound == RING ? 1 : 0.7);

	function make(part:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite();
		if (picture != null) spr.loadGraphic(Paths.image(picture + part));
		else
		{
			spr.frames = Paths.getSparrowAtlas('triple-trouble/ring');
			spr.scale.set(0.7, 0.7);
		}
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.cameras = [play.camHUD];
		play.add(spr);
		play.mirrored.push(spr); // con Curse of the Wicked, en espejo con las flechas
		return spr;
	}

	public function update(elapsed:Float)
	{
		if (fourKeys || play.paused || play.endingSong || play.isDead) return;
		follow();
		if (press > 0 && (press -= elapsed) <= 0) show('static');

		var pos:Float = Conductor.songPosition;
		var speed:Float = 0.45 * play.songSpeed * (ClientPrefs.data.downScroll ? -1 : 1);
		var bot:Bool = play.autoMechanics && !missTest;
		var window:Float = HIT_WINDOW * play.spaceMargin();
		var pressed:Bool = !bot && play.startedCountdown && Controls.instance.justPressed('dodge') && !play.lockAte;
		var hit:Int = -1;
		for (note in lost.copy())
		{
			note.y -= elapsed * play.playbackRate * 1000 * speed;
			note.alpha -= elapsed / 0.25;
			if (note.alpha > 0) continue;
			note.visible = false;
			lost.remove(note);
		}
		for (i in next...notes.length)
		{
			if (done[i]) continue;
			var time:Float = times[i];
			var note:FlxSprite = notes[i];
			if (i > earsAt && pos >= time - play.warnAhead() * 1000)
			{
				earsAt = i;
				if (pos < time && (i == 0 || time - times[i - 1] > EARS_GAP)) play.earsCue();
			}
			note.x = center.x - note.width / 2;
			note.y = center.y + (time - pos) * speed - note.height / 2;
			note.visible = note.y < FlxG.height + 50 && note.y > -note.height - 50;
			if (!note.visible && time > pos) break; // las siguientes, aun mas lejos
			if (bot && pos >= time) hit = i;
			else if (!bot && pos >= time && backend.Cards.on('brown') && play.autoDodge()) hit = i;
			else if (!bot && pos - time > window && pos - time < window + 1000 && play.autoDodge()) hit = i; // el bloque y el Task Manager, solo si ya se iba a fallar
			else if (pos - time > window)
			{
				done[i] = true;
				if (note.visible)
				{
					note.alpha = 0.6;
					lost.push(note);
				}
				// al empezar a mitad de cancion, las de antes no cuentan
				if (pos - time < window + 1000) miss();
			}
			else if (pressed && Math.abs(pos - time) <= window) hit = i;
			if (hit >= 0) break;
		}
		while (next < done.length && done[next]) next++;

		if (hit >= 0) strike(hit);
		else if (pressed)
		{
			show('pressed');
			play.health -= GHOST * play.healthLoss;
			FlxG.sound.play(Paths.soundRandom('missnote', 1, 3), 0.3);
		}
	}

	/** El hueco sigue a las flechas: Future Sound las lleva al centro despues de crear esto. */
	function follow()
	{
		var strums = play.playerStrums.members;
		if (strums.length < 4) return;
		if (!opened)
		{
			opened = strum.visible = true;
			for (i in 0...4) strums[i].x += i < 2 ? -X_SHIFT : X_SHIFT;
		}
		center.set((strums[0].x + strums[3].x + strums[3].width) / 2, strums[0].y + strums[0].height / 2);
		strum.setPosition(center.x - strum.width / 2, center.y - strum.height / 2);
	}

	/** El receptor, como las flechas: quieto, pulsado o acertado. Cada postura va centrada en el hueco. */
	function show(name:String)
	{
		press = name == 'static' ? 0 : 0.18;
		if (picture == null) strum.animation.play(name, true);
		else strum.scale.set(name == 'static' ? 1 : name == 'confirm' ? 1.18 : 0.88, name == 'static' ? 1 : name == 'confirm' ? 1.18 : 0.88);
		strum.updateHitbox();
		strum.setPosition(center.x - strum.width / 2, center.y - strum.height / 2);
	}

	function strike(i:Int)
	{
		done[i] = true;
		notes[i].visible = false;
		show('confirm');
		if (splash != null) splash.splash();
		clapSound();
		play.combo++;
		if (play.combo > play.bestCombo) play.bestCombo = play.combo;
		scoreNote.strumTime = Conductor.songPosition - times[i] > HIT_WINDOW * play.spaceMargin() ? Conductor.songPosition : times[i];
		play.popUpScore(scoreNote);
		play.stageNoteHit(scoreNote);
		switch (scoreNote.rating)
		{
			case 'sick': play.health += 0.03 * play.healthGain * play.noteHeal(scoreNote);
			case 'good': play.health += 0.015 * play.healthGain * play.noteHeal(scoreNote);
			default:
		}
		if (onHit != null) onHit();
	}

	function miss()
	{
		play.stageMiss(MISS * play.healthLoss, 20);
		play.spaceMisses++;
		FlxG.sound.play(Paths.soundRandom('missnote', 1, 3), 0.4);
		if (onMiss != null && !play.missSpared) onMiss();
	}

	public function destroy()
		center = flixel.util.FlxDestroyUtil.put(center);
}
