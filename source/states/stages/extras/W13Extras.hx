package states.stages.extras;

import backend.ArrowMods;
import objects.Note;
import states.stages.objects.MashPhase;
import states.stages.objects.NoHealZones;
import states.stages.objects.SongCounter;
import states.stages.objects.SongMeter;
import states.stages.objects.SoulPhase;
import states.stages.objects.SpaceAttacks;
import states.stages.objects.SpaceCues;
import states.stages.objects.TrapNotes;

/** YARARARA (W13): Teto te quita vida en los estribillos, sin matar. */
class YararaExtra extends SongExtra
{
	static inline final DRAIN:Float = 0.018;
	static inline final FLOOR:Float = 0.3;

	var zones:Array<Array<Float>>;

	override function createPost()
		zones = SongExtras.zones('yararara', 'drain');

	override function opponentNoteHit(note:Note)
		if (!note.isSustainNote && zones != null && SongExtra.within(note.strumTime, zones)) drain(DRAIN, FLOOR);
}

/** Lore (W13): cada cierto rato hay que dar cuerda al traje de resorte, pulsando ESPACIO varias veces; si no llegas, media barra (un cuarto hasta el 30/12). */
class LoreExtra extends SongExtra
{
	var winding:MashPhase;

	override function createPost()
	{
		for (sound in ['mech/spring', 'mech/wind_ok']) Paths.sound(sound);
		winding = new MashPhase(play, SongExtras.times('lore', 'wind'), 'w13/key', 'WIND IT UP!');
		winding.damage = 1;
		winding.onDone = function(good:Bool)
		{
			FlxG.sound.play(Paths.sound(good ? 'mech/wind_ok' : 'mech/spring'), good ? 0.6 : 1);
			if (!good && ClientPrefs.data.flashing) camGame.flash(0x99FF0000, 0.4, null, true);
		};
	}

	override function update(elapsed:Float)
		if (winding != null) winding.update(elapsed);
}

/**
 * Medicine (W13): las notas de siempre no curan. Curan unas pastillas (rojas y blancas, notas suyas), y bastante; otras, moradas y verdes, son malas.
 * Toda la cancion cuenta como un tramo sin cura: la carta naranja deja los fallos en la mitad. Los fallos quitan el doble (el, 30/12/2026).
 */
class MedicineExtra extends SongExtra
{
	static inline final HEAL:Float = 0.16;

	var pills:Array<Note> = [];

	override function createPost()
	{
		play.noHealing = true;
		play.pressMissDamage *= 2;
		var good:Array<Float> = SongExtras.times('medicine', 'pills');
		for (note in unspawnNotes)
		{
			if (!note.mustPress || note.blockColor.length > 0) continue;
			note.missHealth *= 2;
			note.hitHealth = 0;
			if (note.isSustainNote || !good.contains(Math.round(note.strumTime))) continue;
			note.texture = 'w13/pill';
			note.rgbShader.enabled = false;
			note.offsetX -= (note.width - Note.swagWidth) / 2;
			note.offsetY -= (note.height - Note.swagWidth) / 2;
			note.copyAngle = false;
			note.hitHealth = HEAL;
			pills.push(note);
		}
		TrapNotes.add(play, 'Bad Pill', 'w13/pill-bad', SongExtras.notes('medicine', 'traps'));
		for (sound in ['mech/pill', 'mech/pill_bad']) Paths.sound(sound);
		var hint:FlxText = new FlxText(24, 330, 430, backend.GameLines.at('song_prompts', 5), 26);
		hint.setFormat(Paths.font('vcr.ttf'), 26, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		hint.borderSize = 3;
		hint.scrollFactor.set();
		hint.cameras = [camOther];
		add(hint);
		FlxTween.tween(hint, {alpha: 0}, 0.8, {startDelay: 11, onComplete: function(_) remove(hint, true)});
	}

	override function goodNoteHit(note:Note)
		if (pills.contains(note)) FlxG.sound.play(Paths.sound('mech/pill'), 0.7);

	override function noteMiss(note:Note)
		if (note.noteType == 'Bad Pill') FlxG.sound.play(Paths.sound('mech/pill_bad'), 0.9);
}

/** Laughing Fit (W13): Miku se rie a ratos y las flechas tiemblan unos segundos. */
class LaughingFitExtra extends SongExtra
{
	var mods:ArrowMods;
	var laughs:Array<Array<Float>>;
	var next:Int = 0;
	var haha:Float = 0;
	var texts:Array<FlxSprite> = [];

	override function createPost()
	{
		laughs = SongExtras.zones('laughing-fit', 'laughs');
		mods = new ArrowMods(play);
		mods.start(false);
		var step:Float = Conductor.stepCrochet;
		for (laugh in laughs)
		{
			mods.ease(laugh[0] / step, laugh[0] / step + 2, 'shake', 1, 'linear');
			mods.ease(laugh[1] / step - 3, laugh[1] / step, 'shake', 0, 'linear');
		}
		for (image in ['w13/laugh', 'w13/laugh2']) Paths.image(image);
		Paths.sound('w13/laugh');
	}

	override function update(elapsed:Float)
	{
		if (mods == null || paused) return;
		mods.update(elapsed);
		var pos:Float = Conductor.songPosition;
		while (next < laughs.length && pos >= laughs[next][0])
		{
			if (pos < laughs[next][0] + 500) FlxG.sound.play(Paths.sound('w13/laugh'), 0.8);
			next++;
		}
		haha -= elapsed;
		if (!playing() || haha > 0 || !SongExtra.within(pos, laughs)) return;
		haha = 0.32;
		// los JA, a los lados: no tapan las flechas
		var spr:FlxSprite = new FlxSprite().loadGraphic(Paths.image(FlxG.random.bool() ? 'w13/laugh' : 'w13/laugh2'));
		var left:Bool = texts.length % 2 == 0;
		spr.setPosition(left ? FlxG.random.float(10, 330 - spr.width) : FlxG.random.float(950, 1270 - spr.width), FlxG.random.float(150, 520));
		spr.angle = FlxG.random.float(-18, 18);
		spr.scale.set(0.6, 0.6);
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set();
		spr.cameras = [camHUD];
		insert(0, spr);
		texts.push(spr);
		FlxTween.tween(spr.scale, {x: 1, y: 1}, 0.25, {ease: FlxEase.backOut});
		FlxTween.tween(spr, {y: spr.y - 60, alpha: 0}, 0.9, {startDelay: 0.25, ease: FlxEase.quadIn, onComplete: function(_)
		{
			remove(spr, true);
			spr.destroy();
		}});
	}

	override function destroy()
	{
		if (mods != null) mods.stop();
		super.destroy();
	}
}

/**
 * Thermal Shock (W13): el termometro, como el miedo de Fight or Flight (el, 30/12/2026): sube solo con cada nota del rival y con los fallos, y baja al
 * acertar; al maximo se pierde. Tocandolo todo no pasa del 34 %; con once fallos llega al 70, y con diecinueve se pierde la mitad de las veces. En la fase
 * homicida nada cura, y en dos huecos sin notas sale el corazon.
 */
class ThermalShockExtra extends SongExtra
{
	static inline final RIVAL:Float = 0.18;
	static inline final HIT:Float = 0.16;
	static inline final MISS:Float = 4;

	var meter:SongMeter;
	var zones:NoHealZones;
	var soul:SoulPhase;

	override function createPost()
	{
		zones = healZones(SongExtras.zones('thermal-shock', 'noHeal'));
		soul = SoulPhase.forSong(play, camOther, 'thermal-shock');
		meter = new SongMeter(play, 'red', 'shock', false, true);
		meter.onFull = function() FlxG.sound.play(Paths.sound('s3k/boom'), 0.8);
	}

	override function opponentNoteHit(note:Note) if (meter != null && !note.isSustainNote) meter.climb(RIVAL);
	override function goodNoteHit(note:Note) if (meter != null && SongExtra.counts(note)) meter.improve(HIT);
	// las largas de Dustin' avisan trozo a trozo: solo sube lo que cuenta como fallo (la que se deja pasar entera no lo es, el, 24/12/2026)
	override function noteMiss(note:Note) if (meter != null && !play.ignoredLong(note) && !play.missSpared) meter.worsen(MISS);
	override function noteMissPress(direction:Int) if (meter != null && !play.missSpared) meter.worsen(MISS);

	override function update(elapsed:Float)
	{
		if (meter == null) return;
		zones.update(elapsed);
		soul.update(elapsed);
		meter.update(elapsed);
	}

	override function openSubState(state:flixel.FlxSubState) if (soul != null) soul.onSubState(state);
	override function closeSubState() if (soul != null) soul.onPause(false);
	override function destroy()
	{
		if (soul != null) soul.destroy();
		super.destroy();
	}
}

/**
 * Blackened (W13): en los dos debates en rojo salen mentiras y hay que pulsar ESPACIO a tiempo (OBJECTION!); si no, quitan vida. Entre medias, tres
 * huecos con la caja del corazon. Las mentiras son nuestras.
 */
class BlackenedExtra extends SongExtra
{
	var cues:SpaceCues;
	var soul:SoulPhase;
	var soulZones:Array<Array<Float>>;
	var subtitles:FlxText;
	var plate:FlxSprite;
	var quote:FlxText;
	var bar:FlxSprite;
	var stamp:FlxSprite;
	var slide:Float = 0;

	override function createPost()
	{
		plate = hud(new FlxSprite().loadGraphic(Paths.image('w13/lie')));
		plate.y = 250;
		bar = hud(new FlxSprite().makeGraphic(1, 1, 0xFFFF3050));
		quote = new FlxText(0, plate.y + 40, 540, '', 34);
		quote.setFormat(Paths.font('copypaste-despair.ttf'), 34, FlxColor.WHITE, CENTER);
		quote.antialiasing = ClientPrefs.data.antialiasing;
		quote.scrollFactor.set();
		quote.cameras = [camOther];
		quote.visible = false;
		add(quote);
		stamp = hud(new FlxSprite().loadGraphic(Paths.image('w13/objection')));
		stamp.screenCenter();
		for (sound in ['mech/lie', 'mech/objection', 'mech/lie_passed']) Paths.sound(sound);

		cues = new SpaceCues(play, SongExtras.times('blackened', 'lies'), 1, 392, true);
		cues.window = 1.4;
		cues.damage = 0.8; // el, 30/12/2026: un 40 % de la barra; antes, un 20
		var lies:Array<String> = backend.GameLines.list('blackened_lies');
		cues.onShow = function(i:Int)
		{
			slide = 0;
			quote.text = '"' + lies[i % lies.length] + '"';
			FlxG.sound.play(Paths.sound('mech/lie'), 0.8);
		};
		cues.onSafe = function(_)
		{
			FlxG.sound.play(Paths.sound('mech/objection'), 0.9);
			stamp.visible = true;
			stamp.alpha = 1;
			FlxTween.cancelTweensOf(stamp);
			FlxTween.cancelTweensOf(stamp.scale);
			stamp.scale.set(1.5, 1.5);
			FlxTween.tween(stamp.scale, {x: 1, y: 1}, 0.12, {ease: FlxEase.quadIn, onComplete: function(_) camOther.shake(0.006, 0.12)});
			FlxTween.tween(stamp, {alpha: 0}, 0.25, {startDelay: 0.55, onComplete: function(_) stamp.visible = false});
		};
		cues.onFail = function(_)
		{
			FlxG.sound.play(Paths.sound('mech/lie_passed'), 0.8);
			if (ClientPrefs.data.flashing) camGame.flash(0x99FF0020, 0.4, null, true);
		};
		soul = SoulPhase.forSong(play, camOther, 'blackened');
		soulZones = SongExtras.zones('blackened', 'soul');
	}

	function hud(spr:FlxSprite):FlxSprite
	{
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.scrollFactor.set();
		spr.cameras = [camOther];
		spr.visible = false;
		add(spr);
		return spr;
	}

	override function update(elapsed:Float)
	{
		if (cues == null || paused) return;
		cues.update(elapsed);
		soul.update(elapsed);
		// los subtitulos, por debajo de la caja del alma mientras este abierta
		if (subtitles == null)
			for (stage in play.stages)
				if (stage is states.stages.TrialgroundsStage) subtitles = (cast stage : states.stages.TrialgroundsStage).subtitles;
		if (subtitles != null) subtitles.y = SongExtra.within(Conductor.songPosition, soulZones) ? 536 : 500;
		var on:Bool = cues.current >= 0;
		// entra por la derecha y se va por la izquierda
		slide = objects.SoftShow.step(slide, on, elapsed, 0.2);
		plate.visible = quote.visible = bar.visible = slide > 0;
		if (slide <= 0) return;
		plate.x = FlxMath.lerp(on ? FlxG.width : -plate.width - 20, (FlxG.width - plate.width) / 2, FlxEase.quadOut(slide));
		quote.x = plate.x + 10;
		if (on) bar.scale.set(Math.max(1, 500 * cues.left), 6);
		bar.updateHitbox();
		bar.setPosition(plate.x + 30, plate.y + plate.height + 2);
	}

	override function openSubState(state:flixel.FlxSubState) if (soul != null) soul.onSubState(state);
	override function closeSubState() if (soul != null) soul.onPause(false);
	override function destroy()
	{
		if (soul != null) soul.destroy();
		super.destroy();
	}
}

/**
 * Shotgun Shell (W13): en vez de barra, seis cartuchos. Cada fallo gasta uno, 25 notas seguidas devuelven otro y sin ninguno se pierde. A ratos, un
 * escopetazo: avisa con la senal y el sonido de Last Course y se esquiva con ESPACIO, con la animacion de BF, sin saltar (el, 30/12/2026); si da, gasta
 * un cartucho. El disparo se oye siempre, de o no de.
 */
class ShotgunShellExtra extends SongExtra
{
	var shells:SongCounter;
	var shots:SpaceAttacks;

	override function createPost()
	{
		shells = new SongCounter(play, 'w13/shells', 6, 14, 226, 96, 1, 132, 3);
		shells.streak = 25;
		shells.hideBar();
		shells.onLose = function(_) FlxG.sound.play(Paths.sound('mech/pump'), 0.6);
		shots = new SpaceAttacks(play, 'w13/shot', SongExtras.times('shotgun-shell', 'shots'), 480, 2, 0, 'last-course');
		shots.warns = 3;
		shots.flight = 760;
		shots.pose = 'dodge';
		shots.damage = 0;
		shots.aim = true;
		shots.onStrike = function()
		{
			for (i in 0...2) FlxG.sound.play(Paths.sound('mech/shot'), 0.85); // dos a la vez: con una, la cancion se lo comia
			camGame.shake(0.012, 0.2);
		};
		shots.onHit = function() shells.lose();
		Paths.sound('mech/shot');
	}

	override function goodNoteHit(note:Note) if (shells != null && SongExtra.counts(note)) shells.hit();
	override function noteMiss(note:Note) if (shells != null && !play.ignoredLong(note) && !play.missSpared) shells.lose();
	override function noteMissPress(direction:Int) if (shells != null && !play.missSpared) shells.lose();

	override function update(elapsed:Float)
	{
		if (shells == null) return;
		shells.update(elapsed);
		shots.update(elapsed);
	}

	override function updatePost(elapsed:Float)
		if (shots != null) shots.updatePost(elapsed);
}

/** Hellbent (W13): Lord X te quita vida toda la cancion, sin matar, y en el infierno nada cura. */
class HellbentExtra extends SongExtra
{
	static inline final DRAIN:Float = 0.012; // en vez de los 0,007 del mod, que bajaban hasta casi cero
	static inline final FLOOR:Float = 0.3;

	var zones:NoHealZones;

	override function createPost()
	{
		@:privateAccess for (stage in play.stages) if (Std.isOfType(stage, HellbentStage)) cast(stage, HellbentStage).healthDamage = 0;
		zones = healZones(SongExtras.zones('hellbent', 'noHeal'), 430); // debajo del combo
	}

	override function opponentNoteHit(note:Note)
		if (!note.isSustainNote) drain(DRAIN, FLOOR);

	override function update(elapsed:Float)
		if (zones != null) zones.update(elapsed);
}
