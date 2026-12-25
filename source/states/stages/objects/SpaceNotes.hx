package states.stages.objects;

import flixel.math.FlxPoint;
import objects.Note;

/**
 * Notas de ESPACIO en medio de tus cuatro flechas (23/12/2026, W4): las palmas de Execution Clap. Es la mecanica de VS Vamp (VampStage),
 * sin su sangre y con dibujos propios (images/w4/clap*.png). Tu fila se abre 52 px a cada lado para dejarle sitio al receptor.
 *  - `PlayState.spaceMisses` lleva las falladas (mision 'space'); una fallada cuenta ademas como fallo.
 *  - Pulsar ESPACIO sin nota quita un poco de vida.
 *  - Carta o bloque cafe: se tocan solas. Con la carta, la mision las cuenta como falladas; con el bloque, no.
 */
@:access(states.PlayState)
class SpaceNotes
{
	static inline final X_SHIFT:Float = 52;
	static inline final HIT_WINDOW:Float = 160;
	static inline final MISS:Float = 0.12;
	static inline final GHOST:Float = 0.05;
	/** Cat Ears: suena un aviso medio segundo antes de una nota si la anterior queda a mas de esto (ms): el primero de cada tanda. */
	public static inline final EARS_GAP:Float = 1100;

	/** Al dar una y al fallarla: lo que quiera el escenario. */
	public var onHit:Void->Void;
	public var onMiss:Void->Void;

	var play:PlayState;
	var times:Array<Float>;
	var notes:Array<FlxSprite> = [];
	var done:Array<Bool> = [];
	var next:Int = 0;
	var earsAt:Int = -1;
	var strum:FlxSprite;
	var burst:FlxSprite;
	var center:FlxPoint;
	var scoreNote:Note;
	var press:Float = 0;
	var burstTime:Float = 1;
	var missTest:Bool = Sys.args().contains('-spacemiss');

	/** Ya se ha abierto el hueco entre las cuatro flechas. */
	var opened:Bool;

	/** Se crea en createPost. Con un video de entrada (Fantasy Girl 01) las flechas todavia no existen: el hueco se abre en cuanto salen. `times`, en ms de cancion y en orden. */
	public function new(play:PlayState, times:Array<Float>, image:String, sound:String)
	{
		this.play = play;
		this.times = times;
		hitSound = sound;
		Paths.sound(sound);
		play.spaceMisses = 0; // esta cancion tiene notas de ESPACIO
		center = FlxPoint.get();
		strum = make(image + '-strum');
		strum.visible = false;
		burst = make(image + '-burst');
		burst.visible = false;
		opened = false;
		follow();
		for (time in times)
		{
			var note:FlxSprite = make(image);
			note.visible = false;
			note.x = center.x - note.width / 2;
			notes.push(note);
			done.push(time < PlayState.startOnTime); // empezando a mitad, las de antes ya no estan
		}
		// para el SICK!! y la precision de Psych
		scoreNote = new Note(0, 0, null, false, true);
		scoreNote.noteSplashData.disabled = true;
	}

	var hitSound:String;

	function make(image:String):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(image));
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.cameras = [play.camHUD];
		play.add(spr);
		play.mirrored.push(spr); // con Curse of the Wicked, en espejo con las flechas
		return spr;
	}

	public function update(elapsed:Float)
	{
		if (play.paused || play.endingSong || play.isDead) return;
		follow();
		press = Math.max(0, press - elapsed * 6);
		strum.scale.set(1 - press * 0.14, 1 - press * 0.14);
		if (burst.visible)
		{
			burstTime += elapsed * 4;
			var size:Float = 1 + burstTime * 0.45;
			burst.scale.set(size, size);
			burst.alpha = 1 - burstTime;
			if (burstTime >= 1) burst.visible = false;
		}

		var pos:Float = Conductor.songPosition;
		var speed:Float = 0.45 * play.songSpeed * (ClientPrefs.data.downScroll ? -1 : 1);
		var bot:Bool = play.autoMechanics && !missTest;
		var pressed:Bool = !bot && play.startedCountdown && Controls.instance.justPressed('dodge') && !play.lockAte;
		var hit:Int = -1;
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
			else if (!bot && pos >= time && play.autoDodge())
			{
				hit = i;
				if (play.cardDodgedLast) play.spaceMisses++;
			}
			else if (pos - time > HIT_WINDOW)
			{
				done[i] = true;
				note.visible = false;
				// al empezar a mitad de cancion, las de antes no cuentan
				if (pos - time < HIT_WINDOW + 1000) miss();
			}
			else if (pressed && Math.abs(pos - time) <= HIT_WINDOW) hit = i;
			if (hit >= 0) break;
		}
		while (next < done.length && done[next]) next++;

		if (hit >= 0) strike(hit);
		else if (pressed)
		{
			press = 1;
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
		burst.setPosition(center.x - burst.width / 2, center.y - burst.height / 2);
	}

	function strike(i:Int)
	{
		done[i] = true;
		notes[i].visible = false;
		press = 1;
		burst.visible = true;
		burstTime = 0;
		FlxG.sound.play(Paths.sound(hitSound), 0.7);
		play.combo++;
		if (play.combo > play.bestCombo) play.bestCombo = play.combo;
		scoreNote.strumTime = times[i];
		play.popUpScore(scoreNote);
		switch (scoreNote.rating)
		{
			case 'sick': play.health += 0.03 * play.healthGain;
			case 'good': play.health += 0.015 * play.healthGain;
			default:
		}
		if (onHit != null) onHit();
	}

	function miss()
	{
		play.stageMiss(MISS * play.healthLoss, 20);
		play.spaceMisses++;
		FlxG.sound.play(Paths.soundRandom('missnote', 1, 3), 0.4);
		if (onMiss != null) onMiss();
	}

	public function destroy()
		center = flixel.util.FlxDestroyUtil.put(center);
}
