package states.stages.extras;

import backend.ArrowMods;
import objects.Note;
import states.stages.objects.Covers;
import states.stages.objects.NoHealZones;
import states.stages.objects.SketchPages;
import states.stages.objects.SongCounter;
import states.stages.objects.SongMeter;
import states.stages.objects.SoulPhase;
import states.stages.objects.SpaceNotes;
import states.stages.objects.TrapNotes;

// ====================================================================== W1X

/**
 * Retry Now (W1X): en las escenas negras del video nada cura y las notas casi no se ven hasta que estan cerca (con la verde, si); en las de la Miku
 * magica, curan el doble.
 */
class RetryNowExtra extends SongExtra
{
	/** Los ms antes de tocarla a los que una nota empieza a verse, y a los que ya se ve entera: con tiempo de reaccionar (el, 27/12/2026: antes, casi encima de la flecha). */
	static inline final FAR:Float = 380;
	static inline final NEAR:Float = 260;
	static inline final GHOST:Float = 0.05;

	var zones:Array<Array<Float>>;
	var noHeal:NoHealZones;
	var dark:Float = 0;

	override function createPost()
	{
		zones = SongExtras.zones('retry-now', 'dark');
		var magic:Array<Array<Float>> = SongExtras.zones('retry-now', 'magic');
		noHeal = healZones(zones);
		for (note in unspawnNotes)
			if (note.mustPress && SongExtra.within(note.strumTime, magic)) note.hitHealth *= 2;
	}

	override function update(elapsed:Float)
	{
		if (noHeal == null) return;
		noHeal.update(elapsed);
		var want:Float = SongExtra.within(Conductor.songPosition, zones) && !play.distractionsHidden() ? 1 : 0;
		dark += FlxMath.bound(want - dark, -elapsed * 2.5, elapsed * 2.5);
		for (note in play.notes)
		{
			if (!note.mustPress || note.blockColor.length > 0) continue;
			var full:Float = note.isSustainNote ? 0.6 : 1;
			var away:Float = Math.abs(note.strumTime - Conductor.songPosition) / play.playbackRate;
			var seen:Float = FlxMath.bound((FAR - away) / (FAR - NEAR), GHOST, 1);
			note.multAlpha = full * FlxMath.lerp(1, seen, dark);
		}
	}
}

/** The Uprising (W1X): al ponerse el sol nada cura, y en dos huecos sin notas sale la caja del corazon. */
class UprisingExtra extends SongExtra
{
	var zones:NoHealZones;
	var soul:SoulPhase;

	override function createPost()
	{
		zones = healZones(SongExtras.zones('the-uprising', 'noHeal'));
		soul = SoulPhase.forSong(play, camOther, 'the-uprising');
	}

	override function update(elapsed:Float)
	{
		if (soul == null) return;
		zones.update(elapsed);
		soul.update(elapsed);
	}

	override function openSubState(state:flixel.FlxSubState) if (soul != null) soul.onSubState(state);
	override function closeSubState() if (soul != null) soul.onPause(false);
	override function destroy()
	{
		if (soul != null) soul.destroy();
		super.destroy();
	}
}

// ====================================================================== W2X

/** Ego Renegade Boy (W2X): el ego. Los fallos lo bajan, las rachas lo suben y a cero se pierde; por debajo de la mitad, la estatica de la tele tapa. */
class EgoExtra extends SongExtra
{
	static inline final MISS:Float = 6;
	static inline final STREAK:Int = 14;
	static inline final GAIN:Float = 5;

	var ego:SongMeter;
	var noise:FlxSprite;
	var run:Int = 0;
	var burst:Float = 0;
	var wait:Float = 2;

	override function createPost()
	{
		noise = new FlxSprite();
		noise.frames = Paths.getSparrowAtlas('too-slow/stage/screenstatic');
		noise.animation.addByPrefix('on', 'screenSTATIC', 24, true);
		noise.animation.play('on');
		noise.setGraphicSize(FlxG.width, FlxG.height);
		noise.updateHitbox();
		noise.scrollFactor.set();
		noise.cameras = [camOther];
		noise.alpha = 0;
		add(noise);
		Paths.sound('too-slow/staticBUZZ');
		ego = new SongMeter(play, 'orange', 'crown', true, false);
		ego.label = function() return Math.round(100 - ego.level) + '%';
	}

	override function goodNoteHit(note:Note)
		if (ego != null && SongExtra.counts(note) && ++run % STREAK == 0) ego.improve(GAIN);

	override function noteMiss(note:Note) hurt();
	override function noteMissPress(direction:Int) hurt();

	function hurt()
	{
		run = 0;
		if (ego != null && !play.missSpared) ego.worsen(MISS);
	}

	override function update(elapsed:Float)
	{
		if (ego == null || paused) return;
		ego.update(elapsed);
		// de la mitad para abajo, rafagas cada vez mas largas y seguidas; entre una y otra, un poco de nieve
		var low:Float = FlxMath.bound((ego.level - 50) / 50, 0, 1);
		var want:Float = 0;
		if (low > 0 && playing() && !play.distractionsHidden())
		{
			wait -= elapsed;
			burst -= elapsed;
			if (wait <= 0)
			{
				burst = 0.5 + low * 1.1;
				wait = burst + 3.4 - low * 2;
				FlxG.sound.play(Paths.sound('too-slow/staticBUZZ'), 0.35);
			}
			want = burst > 0 ? 0.55 + low * 0.3 : 0.08 + low * 0.14;
		}
		noise.alpha += (want - noise.alpha) * Math.min(1, elapsed * 14);
		noise.visible = noise.alpha > 0.01;
	}
}

/** Ievan Polkka y su BF Mix (W2X): las notas del medio (ESPACIO), que suenan a puerro que gira, y, en los estribillos, las flechas dando vueltas. */
class IevanExtra extends SongExtra
{
	var leeks:SpaceNotes;
	var mods:ArrowMods;
	var pages:SketchPages; // solo en el remix de BF: dos hojas para calcar

	override function createPost()
	{
		leeks = new SpaceNotes(play, SongExtras.times(songName, 'leeks'), 'mech/leek'); // con el anillo, como todas las del medio (el usuario, 30/12/2026)
		mods = new ArrowMods(play);
		mods.start(false);
		SongExtras.circles(mods, SongExtras.zones(songName, 'choruses'), 4000, 0.9);
		var sheets:Array<Dynamic> = SongExtras.list(songName, 'sketch');
		if (sheets.length > 0) pages = new SketchPages(play, camOther, sheets);
	}

	override function openSubState(state:flixel.FlxSubState) if (pages != null) pages.onPause(true);
	override function closeSubState() if (pages != null) pages.onPause(false);

	override function update(elapsed:Float)
	{
		if (leeks == null) return;
		mods.update(elapsed);
		leeks.update(elapsed);
		if (pages != null) pages.update(elapsed);
	}

	override function destroy()
	{
		if (mods != null) mods.stop();
		if (leeks != null) leeks.destroy();
		if (pages != null) pages.destroy();
		super.destroy();
	}
}

/**
 * Cataclysm (W2X): una cosa por fase. Cielo, las flechas se mueven; castigo, los angeles te quitan vida sin matar; lasana, trozos que tapan y notas de
 * lasana mala; Undertale, la caja del corazon; rayo, las cuatro por turnos.
 */
class CataclysmExtra extends SongExtra
{
	static inline final DRAIN:Float = 0.016;
	static inline final FLOOR:Float = 0.42;
	static inline final TYPE:String = 'Bad Lasagna';

	var mods:ArrowMods;
	var covers:Covers;
	var soul:SoulPhase;
	var drains:Array<Array<Float>>;
	var chunks:Array<Array<Float>>;
	var wait:Float = 0;

	override function createPost()
	{
		TrapNotes.add(play, TYPE, 'w2x/lasagna-note', SongExtras.notes('cataclysm', 'traps'));
		drains = SongExtras.zones('cataclysm', 'drain');
		chunks = SongExtras.zones('cataclysm', 'chunks');
		covers = new Covers(play);
		Paths.image('w2x/lasagna');
		Paths.sound('mech/lasagna');
		mods = new ArrowMods(play);
		mods.start(false);
		var step:Float = Conductor.stepCrochet;
		mods.stepMs = step; // la cancion cambia tres veces de BPM
		var bpmStep = function(ms:Float) return ms / step;
		for (zone in SongExtras.zones('cataclysm', 'moves'))
		{
			for (mod => peak in ['drunk' => 0.5, 'tipsy' => 0.55])
			{
				mods.ease(bpmStep(zone[0]), bpmStep(zone[0] + 1600), mod, peak, 'sineInOut');
				mods.ease(bpmStep(zone[1] - 1200), bpmStep(zone[1]), mod, 0, 'sineInOut');
			}
		}
		soul = SoulPhase.forSong(play, camOther, 'cataclysm');
	}

	override function opponentNoteHit(note:Note)
		if (!note.isSustainNote && drains != null && SongExtra.within(note.strumTime, drains)) drain(DRAIN, FLOOR);

	override function noteMiss(note:Note)
		if (note.noteType == TYPE) FlxG.sound.play(Paths.sound('mech/lasagna'), 0.8);

	override function update(elapsed:Float)
	{
		if (soul == null) return;
		mods.update(elapsed);
		covers.update(elapsed);
		soul.update(elapsed);
		if (paused || !playing() || !SongExtra.within(Conductor.songPosition, chunks)) return;
		wait -= elapsed;
		if (wait > 0) return;
		wait = FlxG.random.float(2.6, 4.2);
		// un trozo que resbala por la pantalla, delante de las notas que llegan
		var x:Float = covers.laneX() + FlxG.random.float(-110, 110);
		var y:Float = covers.laneY(FlxG.random.float(240, 320));
		covers.spawn('w2x/lasagna', x, y, x + FlxG.random.float(-20, 20), y + 110, 2.4, {pop: true, fade: 0.18, scale: 0.9, angle: FlxG.random.float(-25, 25)});
		if (!play.distractionsHidden()) FlxG.sound.play(Paths.sound('mech/lasagna'), 0.5);
	}

	override function openSubState(state:flixel.FlxSubState) if (soul != null) soul.onSubState(state);
	override function closeSubState() if (soul != null) soul.onPause(false);
	override function destroy()
	{
		if (mods != null) mods.stop();
		if (soul != null) soul.destroy();
		super.destroy();
	}
}

// ====================================================================== Lost World

/** Rabbit Hole y su Metal (Lost World): corazones rotos que no hay que tocar y, en los estribillos, las flechas dando vueltas despacio. */
class RabbitHoleExtra extends SongExtra
{
	static inline final TYPE:String = 'Broken Heart';
	/** Un 30 % de la barra, el doble que las demas notas malas (el usuario, 29/12/2026). */
	static inline final DAMAGE:Float = 0.6;

	var mods:ArrowMods;

	override function createPost()
	{
		TrapNotes.add(play, TYPE, 'wl/heart', SongExtras.notes(songName, 'traps'), DAMAGE);
		Paths.sound('mech/broken_heart');
		mods = new ArrowMods(play);
		mods.start(false);
		SongExtras.circles(mods, SongExtras.zones(songName, 'choruses'), 8000, 1);
	}

	override function noteMiss(note:Note)
		if (note.noteType == TYPE) FlxG.sound.play(Paths.sound('mech/broken_heart'), 0.8);

	override function update(elapsed:Float) if (mods != null) mods.update(elapsed);

	override function destroy()
	{
		if (mods != null) mods.stop();
		super.destroy();
	}
}

// ====================================================================== W3X

/** So Sorry (W3X): 12 HP en vez de barra. Cada fallo quita 1, cada 20 notas seguidas devuelven 1 y los corazones rotos quitan 3. */
class SoSorryExtra extends SongExtra
{
	static inline final TYPE:String = 'Broken Heart';
	static inline final HEART:Int = 3;

	var hp:SongCounter;

	override function createPost()
	{
		TrapNotes.add(play, TYPE, 'w3x/heart', SongExtras.notes('so-sorry', 'traps'));
		Paths.sound('mech/broken_heart');
		hp = new SongCounter(play, 'w3x/hp', 12, 26, 210, 44, 3);
		hp.streak = 20;
		hp.hideBar();
	}

	override function goodNoteHit(note:Note) if (hp != null && SongExtra.counts(note)) hp.hit();
	override function noteMissPress(direction:Int) if (hp != null && !play.missSpared) hp.lose();
	override function noteMiss(note:Note)
	{
		if (hp == null || play.ignoredLong(note) || play.missSpared) return;
		var heart:Bool = note.noteType == TYPE;
		if (heart) FlxG.sound.play(Paths.sound('mech/broken_heart'), 0.9);
		hp.lose(heart ? HEART : 1);
	}

	override function update(elapsed:Float)
		if (hp != null) hp.update(elapsed);
}

/**
 * World of Chaos (W3X): notas de Markov, malas, y el HUD que se rompe a ratos: los numeros salen con letras cambiadas, la barra tiembla y caen trozos
 * por delante de las notas (con la verde, no).
 */
class WorldOfChaosExtra extends SongExtra
{
	static inline final TYPE:String = 'Markov Note';
	static final JUNK:String = '#%&?!@$*/\\X0A7ZK';

	var covers:Covers;
	var times:Array<Float>;
	var next:Int = 0;
	var broken:Float = 0;
	var tick:Float = 0;
	var soul:SoulPhase;
	var clean:String = '';
	var junk:String = '';
	var barX:Float = 0;

	override function createPost()
	{
		TrapNotes.add(play, TYPE, W14Extras.MarkovExtra.MARKOV_SKIN, SongExtras.notes('world-of-chaos', 'traps'));
		covers = new Covers(play);
		times = SongExtras.times('world-of-chaos', 'breaks');
		for (i in 0...4) Paths.image('w3x/hud$i');
		for (sound in ['mech/bad_note', 'mech/hud_broken']) Paths.sound(sound);
		barX = play.healthBar.x;
		soul = SoulPhase.forSong(play, camOther, 'world-of-chaos');
	}

	override function openSubState(state:flixel.FlxSubState) if (soul != null) soul.onSubState(state);
	override function closeSubState() if (soul != null) soul.onPause(false);
	override function destroy()
	{
		if (soul != null) soul.destroy();
		super.destroy();
	}

	override function noteMiss(note:Note)
		if (note.noteType == TYPE) FlxG.sound.play(Paths.sound('mech/bad_note'), 0.8);

	override function update(elapsed:Float)
	{
		if (covers == null || paused) return;
		covers.update(elapsed);
		soul.update(elapsed);
		while (next < times.length && Conductor.songPosition >= times[next])
		{
			if (Conductor.songPosition < times[next] + 600 && !play.distractionsHidden() && !soul.isOpen)
			{
				broken = 3.4;
				FlxG.sound.play(Paths.sound('mech/hud_broken'), 0.5);
				for (i in 0...3)
				{
					var x:Float = covers.laneX() + [-120, 30, 140][i] + FlxG.random.float(-20, 20);
					var y:Float = covers.laneY([260, 390, 480][i]);
					covers.spawn('w3x/hud' + ((next + i) % 4), x, y, x + FlxG.random.float(-30, 30), y + 60, 3.2, {pop: true, fade: 0.22, angle: FlxG.random.float(-12, 12)});
				}
			}
			next++;
		}
	}

	override function updatePost(elapsed:Float)
	{
		if (covers == null) return;
		if (play.distractionsHidden()) broken = Math.min(broken, 0);
		if (broken <= 0)
		{
			if (clean.length > 0) // todo como estaba
			{
				play.scoreTxt.text = clean;
				clean = '';
				play.healthBar.x = barX;
				play.updateScore(false);
			}
			return;
		}
		broken -= elapsed;
		if (play.scoreTxt.text != junk) clean = play.scoreTxt.text; // PlayState ha puesto el de verdad
		tick -= elapsed;
		if (tick <= 0)
		{
			tick = 0.09;
			var out:StringBuf = new StringBuf();
			for (i in 0...clean.length)
				out.add(clean.charAt(i) != ' ' && FlxG.random.bool(45) ? JUNK.charAt(FlxG.random.int(0, JUNK.length - 1)) : clean.charAt(i));
			junk = out.toString();
			play.healthBar.x = barX + FlxG.random.float(-7, 7);
		}
		play.scoreTxt.text = junk;
	}
}

/** Future Sound (W3X): los aplausos. Los fallos los bajan, las rachas los suben y a cero se acaba el concierto; en los estribillos, palmas con ESPACIO. */
class FutureSoundExtra extends SongExtra
{
	static inline final MISS:Float = 6;
	static inline final STREAK:Int = 15;
	static inline final GAIN:Float = 4;
	static inline final CLAP:Float = 3;

	var applause:SongMeter;
	var claps:SpaceNotes;
	var run:Int = 0;

	override function createPost()
	{
		claps = new SpaceNotes(play, SongExtras.times('future-sound', 'claps'));
		applause = new SongMeter(play, 'teal', 'hands', true, false, 25);
		applause.label = function() return Math.round(100 - applause.level) + '%';
		claps.onHit = function() applause.improve(CLAP);
		claps.onMiss = function() applause.worsen(CLAP);
	}

	override function goodNoteHit(note:Note)
		if (applause != null && SongExtra.counts(note) && ++run % STREAK == 0) applause.improve(GAIN);

	override function noteMiss(note:Note) boo();
	override function noteMissPress(direction:Int) boo();

	function boo()
	{
		run = 0;
		if (applause != null && !play.missSpared) applause.worsen(MISS);
	}

	override function update(elapsed:Float)
	{
		if (applause == null) return;
		claps.update(elapsed);
		applause.update(elapsed);
	}

	override function destroy()
	{
		if (claps != null) claps.destroy();
		super.destroy();
	}
}
