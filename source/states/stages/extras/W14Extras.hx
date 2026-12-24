package states.stages.extras;

import backend.ArrowMods;
import objects.Note;
import states.stages.objects.Covers;
import states.stages.objects.SongMeter;
import states.stages.objects.SpaceAttacks;
import states.stages.objects.TrapNotes;

/**
 * Toxic Gossip Train (W14): los rumores. Cada fallo suma uno y cada 20 notas seguidas quitan otro; con 30 el tren descarrila y se pierde. Cuantos mas
 * hay, mas burbujas de chat tapan las notas (con la verde, ninguna).
 */
class GossipExtra extends SongExtra
{
	static inline final MAX:Int = 30;
	static inline final STREAK:Int = 20;

	var meter:SongMeter;
	var covers:Covers;
	var run:Int = 0;
	var wait:Float = 6;

	override function createPost()
	{
		for (i in 0...6) Paths.image('w14/chat$i');
		Paths.sound('w14/message');
		covers = new Covers(play);
		meter = new SongMeter(play, 'w14/rumors', true, true, 0xFF4FB0FF, 0xFFFF2D46);
		meter.label = function() return Math.round(meter.level * MAX / 100) + '/$MAX';
		meter.onFull = function() FlxG.sound.play(Paths.sound('w14/derail'), 0.9);
	}

	override function goodNoteHit(note:Note)
		if (meter != null && SongExtra.counts(note) && ++run % STREAK == 0) meter.improve(100 / MAX);

	override function noteMiss(note:Note) rumor();
	override function noteMissPress(direction:Int) rumor();

	function rumor()
	{
		run = 0;
		if (meter != null) meter.worsen(100 / MAX);
	}

	override function update(elapsed:Float)
	{
		if (meter == null) return;
		meter.update(elapsed);
		covers.update(elapsed);
		if (paused || !playing()) return;
		wait -= elapsed;
		var rumors:Float = meter.level * MAX / 100;
		if (wait > 0 || rumors < 2) return;
		// de una cada seis segundos con dos rumores a casi una por segundo con veinte
		wait = Math.max(1.1, 6.4 - rumors * 0.28) * FlxG.random.float(0.8, 1.2);
		var i:Int = FlxG.random.int(0, 5);
		var x:Float = covers.laneX() + FlxG.random.float(-130, 130);
		var y:Float = covers.laneY(FlxG.random.float(190, 430));
		covers.spawn('w14/chat$i', x, y, x, y - 34, 2.6, {pop: true, fade: 0.22, scale: 0.92, angle: FlxG.random.float(-6, 6)});
		if (!play.distractionsHidden()) FlxG.sound.play(Paths.sound('w14/message'), 0.45);
	}
}

/**
 * Markov (W14): notas de Markov, malas: aqui no matan como en Your Demise, pero quitan casi media barra. Y sus ojos se abren delante de las notas que
 * llegan (con la verde, no).
 */
class MarkovExtra extends SongExtra
{
	static inline final DAMAGE:Float = 0.8;
	static inline final TYPE:String = 'Markov Note';

	var covers:Covers;
	var times:Array<Float>;
	var next:Int = 0;

	override function createPost()
	{
		for (note in TrapNotes.add(play, TYPE, MARKOV_SKIN, SongExtras.notes('markov', 'traps'))) note.missHealth = DAMAGE;
		covers = new Covers(play);
		times = SongExtras.times('markov', 'eyes');
		Paths.image('w14/eye');
		Paths.sound('w12/caught');
	}

	/** Las de Your Demise (Doki Doki Takeover). */
	public static inline final MARKOV_SKIN:String = 'ddto/NOTE_assets-markov';

	override function noteMiss(note:Note)
		if (note.noteType == TYPE) FlxG.sound.play(Paths.sound('w12/caught'), 0.9);

	override function update(elapsed:Float)
	{
		if (covers == null) return;
		covers.update(elapsed);
		while (next < times.length && Conductor.songPosition >= times[next])
		{
			if (Conductor.songPosition < times[next] + 600)
				for (i in 0...3) // tres a la vez, repartidos por donde llegan las notas
				{
					var x:Float = covers.laneX() + [-150, 20, 160][i] + FlxG.random.float(-24, 24);
					var y:Float = covers.laneY([230, 340, 450][(i + next) % 3]);
					covers.spawn('w14/eye', x, y, x, y, 3.2 + i * 0.3, {pop: true, fade: 0.3, scale: 0.8, angle: FlxG.random.float(-14, 14)});
				}
			next++;
		}
	}
}

/**
 * Las bombas de Whitty (Ballistic, W14; Overhead y su Erect, W1X): avisan, vuelan hacia BF y se devuelven con ESPACIO. En Ballistic, ademas, la mecha:
 * los fallos la acortan, las rachas la alargan y, al acabarse, explota; cada bomba que se escapa la acorta un buen trozo.
 */
class WhittyBombsExtra extends SongExtra
{
	static inline final MISS:Float = 4;
	static inline final BOMB:Float = 18;
	static inline final STREAK:Int = 15;
	static inline final LONGER:Float = 4;

	var ballistic:Bool;
	var bombs:SpaceAttacks;
	var fuse:SongMeter;
	var run:Int = 0;
	/** La farola de Overhead. */
	var night:FlxSprite;
	var flickers:Array<Array<Float>> = [];

	public function new(ballistic:Bool)
	{
		this.ballistic = ballistic;
		super();
	}

	override function createPost()
	{
		for (sound in ['w1x/return', 'w1x/boom']) Paths.sound(sound);
		if (!ballistic)
		{
			flickers = SongExtras.zones(songName, 'flickers');
			night = new FlxSprite().makeGraphic(1, 1, 0xFF04030A);
			night.scale.set(FlxG.width, FlxG.height);
			night.updateHitbox();
			night.scrollFactor.set();
			night.cameras = [camOther];
			night.alpha = 0;
			add(night);
		}
		bombs = new SpaceAttacks(play, 'w1x/bomb', SongExtras.times(songName, 'bombs'), ballistic ? 560 : 760, 2, 'TO SEND IT BACK!');
		bombs.returns = true;
		bombs.damage = ballistic ? 0.25 : 0.4;
		bombs.arc = 190;
		bombs.spin = 520;
		bombs.onSave = function() FlxG.sound.play(Paths.sound('w1x/return'), 0.9);
		bombs.onReturn = function()
		{
			FlxG.sound.play(Paths.sound('w1x/boom'), 0.45);
			camGame.shake(0.006, 0.15);
			if (dad != null) FlxTween.color(dad, 0.4, 0xFF303030, FlxColor.WHITE);
		};
		bombs.onHit = function()
		{
			FlxG.sound.play(Paths.sound('w1x/boom'), 0.9);
			if (ClientPrefs.data.flashing) camGame.flash(0xCCFF8A20, 0.35, null, true);
			if (fuse != null) fuse.worsen(BOMB);
		};
		if (!ballistic) return;
		fuse = new SongMeter(play, 'w14/fuse', false, false, 0xFFFFC23A, 0xFFFF3A1A);
		fuse.label = function() return Math.round(100 - fuse.level) + '%';
		fuse.onFull = function() FlxG.sound.play(Paths.sound('w1x/boom'), 1);
	}

	override function goodNoteHit(note:Note)
		if (fuse != null && SongExtra.counts(note) && ++run % STREAK == 0) fuse.improve(LONGER);

	override function noteMiss(note:Note) shorter();
	override function noteMissPress(direction:Int) shorter();

	function shorter()
	{
		run = 0;
		if (fuse != null) fuse.worsen(MISS);
	}

	override function update(elapsed:Float)
	{
		if (bombs == null) return;
		bombs.update(elapsed);
		if (fuse != null) fuse.update(elapsed);
		if (night == null || paused) return;
		// la farola: parpadea dos veces y se queda casi a oscuras
		var want:Float = 0;
		for (zone in flickers)
		{
			var at:Float = Conductor.songPosition - zone[0];
			if (at < 0 || Conductor.songPosition > zone[1]) continue;
			want = at < 700 ? (Std.int(at / 90) % 2 == 0 ? 0.7 : 0.15) : 0.8 + 0.08 * Math.sin(at / 60);
			if (zone[1] - Conductor.songPosition < 300) want = Std.int(at / 60) % 2 == 0 ? 0.5 : 0;
		}
		if (play.distractionsHidden() || !playing()) want = 0;
		night.alpha += (want - night.alpha) * Math.min(1, elapsed * (ClientPrefs.data.flashing ? 30 : 6));
	}

	override function updatePost(elapsed:Float)
		if (bombs != null) bombs.updatePost(elapsed);
}

/**
 * Mesmerizer (W14). Hipnosis: en los estribillos tus flechas giran en espiral (con la morada, no). Y el Quiz Time del video (1:09 a 1:18, sin notas):
 * tres preguntas; por tres de tus carriles bajan las respuestas A, B y C y hay que tocar la buena. Fallar una (o no contestar) quita el 90 % de la vida
 * que haya. Ninguna carta ayuda; el Lemon tacha una de las malas. Las preguntas son provisionales: las ajusta el usuario.
 */
class MesmerizerExtra extends SongExtra
{
	/** Por cada dibujo del video (la goma, el limon y la molecula), tres preguntas: sale una al azar. Pregunta, tres respuestas y la buena (0 a 2). */
	static final QUESTIONS:Array<Array<Array<Dynamic>>> = [
		[
			['What is this called?', ['A hypnotist', 'An eraser', 'A sandwich'], 1],
			['What does this one do?', ['It erases', 'It sings', 'It bites'], 0],
			['What was before this one?', ['A lemon', 'A cat', 'A hat'], 2]
		],
		[
			['What does it taste like?', ['Sweet', 'Salty', 'Sour'], 2],
			['What color is it?', ['Purple', 'Yellow', 'Pink'], 1],
			['What was before this one?', ['An eraser', 'A hat', 'A lemon'], 0]
		],
		[
			['How many letters is that?', ['Two', 'Ten', 'Way too many'], 2],
			['How are you feeling?', ['Fine', 'Mesmerized', 'Focused'], 1],
			['Who is singing with Miku?', ['Kasane Teto', 'Reimu', 'Nobody'], 0]
		]
	];
	static inline final TYPE:String = 'Quiz Note';
	static inline final LOSS:Float = 0.9;

	var mods:ArrowMods;
	var asked:Array<QuizRound> = [];
	var current:Int = -1;
	var card:FlxSprite;
	var question:FlxText;
	var answers:Array<FlxText> = [];
	var badges:Array<FlxSprite> = [];
	var verdict:FlxText;
	var verdictTime:Float = 0;

	override function createPost()
	{
		var step:Float = Conductor.stepCrochet;
		mods = new ArrowMods(play);
		mods.start(false);
		for (zone in SongExtras.zones('mesmerizer', 'spirals'))
		{
			var turns:Int = Math.round((zone[1] - zone[0]) / 8000);
			mods.set(zone[0] / step, 'circleTurn', 0);
			mods.ease(zone[0] / step, zone[1] / step, 'circleTurn', Math.max(1, turns), 'linear');
			mods.ease(zone[0] / step, zone[0] / step + 16, 'circle', 0.8, 'sineInOut');
			mods.ease(zone[1] / step - 16, zone[1] / step, 'circle', 0, 'sineInOut');
			mods.ease(zone[0] / step, zone[0] / step + 16, 'spiralX', 0.4, 'sineInOut'); // y las notas bajan en espiral
			mods.ease(zone[1] / step - 16, zone[1] / step, 'spiralX', 0, 'sineInOut');
		}
		for (sound in ['w14/quiz', 'w14/right', 'w14/wrong']) Paths.sound(sound);
		play.attackHits = 0;
		var hits:Array<Float> = SongExtras.times('mesmerizer', 'quiz');
		for (i => ms in hits)
		{
			var data:Array<Dynamic> = FlxG.random.getObject(QUESTIONS[i]);
			var lanes:Array<Int> = [0, 1, 2, 3];
			lanes.splice(FlxG.random.int(0, 3), 1); // un carril se queda sin respuesta
			var round:QuizRound = {time: ms, question: data[0], answers: data[1], right: data[2], notes: [], lanes: lanes, answered: false, cut: -1};
			if (backend.Items.count(backend.Items.LEMON) > 0) round.cut = FlxG.random.int(0, 2, [round.right]);
			for (k in 0...3)
			{
				var note:Note = TrapNotes.add(play, TYPE, 'w14/quiz-' + 'abc'.charAt(k), [[Std.int(ms), lanes[k]]])[0];
				note.hitCausesMiss = false;
				note.ignoreNote = true;
				note.missHealth = 0;
				note.lateHitMult = note.earlyHitMult = 1;
				note.multSpeed = 0.55; // despacio, para leerlas
				note.extraData.set('quiz', i * 10 + k);
				if (k == round.cut) note.multAlpha = 0.18;
				round.notes.push(note);
			}
			asked.push(round);
		}
		card = new FlxSprite(0, 0).loadGraphic(Paths.image('w14/quiz'));
		card.antialiasing = ClientPrefs.data.antialiasing;
		card.scrollFactor.set();
		card.cameras = [camOther];
		card.scale.set(0.78, 0.78);
		card.updateHitbox();
		card.setPosition(22, 250);
		card.visible = false;
		add(card);
		question = line(card.x + 14, card.y + 64, card.width - 28, 27, 0xFF14101C, CENTER);
		for (k in 0...3)
		{
			answers.push(line(card.x + 74, card.y + 98 + k * 30, card.width - 90, 25, 0xFF14101C, LEFT));
			var badge:FlxSprite = new FlxSprite();
			badge.frames = Paths.getSparrowAtlas('w14/quiz-' + 'abc'.charAt(k));
			badge.antialiasing = ClientPrefs.data.antialiasing;
			badge.scale.set(0.2, 0.2);
			badge.updateHitbox();
			badge.setPosition(card.x + 36, card.y + 97 + k * 30);
			badge.scrollFactor.set();
			badge.cameras = [camOther];
			badge.visible = false;
			add(badge);
			badges.push(badge);
		}
		verdict = line(card.x, card.y + card.height + 6, card.width, 40, FlxColor.WHITE, CENTER);
		verdict.setBorderStyle(FlxTextBorderStyle.OUTLINE, FlxColor.BLACK, 4);
	}

	function line(x:Float, y:Float, w:Float, size:Int, color:FlxColor, align:FlxTextAlign):FlxText
	{
		var text:FlxText = new FlxText(x, y, w, '', size);
		text.setFormat(Paths.font('vcr.ttf'), size, color, align);
		text.antialiasing = ClientPrefs.data.antialiasing;
		text.scrollFactor.set();
		text.cameras = [camOther];
		text.visible = false;
		add(text);
		return text;
	}

	/** Lo que se ve antes de cada pregunta (ms). */
	static inline final AHEAD:Float = 2350;

	override function update(elapsed:Float)
	{
		if (mods == null || paused) return;
		mods.update(elapsed);
		var pos:Float = Conductor.songPosition;
		for (i => round in asked)
		{
			if (current < i && pos >= round.time - AHEAD && pos < round.time) ask(i);
			if (!round.answered && current == i && pos > round.time + 190 && playing()) answer(i, play.cpuControlled ? round.right : -1);
		}
		verdictTime = Math.max(0, verdictTime - elapsed);
		verdict.visible = verdictTime > 0;
		var show:Bool = current >= 0 && playing() && (!asked[current].answered || verdictTime > 0);
		card.visible = question.visible = show;
		for (k in 0...3) answers[k].visible = badges[k].visible = show;
	}

	function ask(i:Int)
	{
		current = i;
		var round:QuizRound = asked[i];
		question.text = round.question;
		for (k in 0...3)
		{
			answers[k].text = round.answers[k];
			answers[k].alpha = badges[k].alpha = k == round.cut ? 0.25 : 1;
			answers[k].color = 0xFF14101C;
		}
		FlxG.sound.play(Paths.sound('w14/quiz'), 0.8);
	}

	/** `pick`: la que se ha tocado (-1, ninguna). */
	function answer(i:Int, pick:Int)
	{
		var round:QuizRound = asked[i];
		if (round.answered) return;
		round.answered = true;
		for (note in round.notes)
		{
			note.multAlpha = 0;
			note.canBeHit = false;
			note.blockHit = true;
		}
		var good:Bool = pick == round.right;
		answers[round.right].color = 0xFF10902C;
		verdict.text = good ? 'CORRECT!' : (pick < 0 ? 'TIME IS UP!' : 'WRONG!');
		verdict.color = good ? 0xFF5BF07A : 0xFFFF4A4A;
		verdictTime = 0.75;
		FlxG.sound.play(Paths.sound(good ? 'w14/right' : 'w14/wrong'), 0.9);
		if (good) return;
		play.attackHits++;
		play.health *= 1 - LOSS;
		if (ClientPrefs.data.flashing) camGame.flash(0xAAFF0020, 0.4, null, true);
		camHUD.shake(0.008, 0.25);
	}

	override function goodNoteHit(note:Note)
	{
		var id:Null<Int> = note.extraData.get('quiz');
		if (note.noteType == TYPE && id != null) answer(Std.int(id / 10), id % 10);
	}

	override function destroy()
	{
		if (mods != null) mods.stop();
		super.destroy();
	}
}

private typedef QuizRound =
{
	var time:Float;
	var question:String;
	var answers:Array<String>;
	var right:Int;
	var notes:Array<Note>;
	var lanes:Array<Int>;
	var answered:Bool;
	/** La que tacha el Lemon. */
	var cut:Int;
}

/** Demise (W14): los pisotones de MX: avisan y se esquivan con ESPACIO; si no, quitan vida. */
class DemiseExtra extends SongExtra
{
	var stomps:SpaceAttacks;

	override function createPost()
	{
		stomps = new SpaceAttacks(play, 'w14/stomp', SongExtras.times('demise', 'stomps'), 480);
		stomps.damage = 0.5;
		stomps.arc = 0;
		// cae del cielo, recto encima de BF
		stomps.from = function() return [boyfriend.x + boyfriend.width / 2, boyfriend.y - 900];
		stomps.to = function() return [boyfriend.x + boyfriend.width / 2, boyfriend.y + boyfriend.height - 60];
		stomps.onHit = function() ground(0.02);
		stomps.onSave = function() ground(0.012);
		Paths.sound('w14/stomp');
	}

	function ground(force:Float)
	{
		FlxG.sound.play(Paths.sound('w14/stomp'), 0.9);
		camGame.shake(force, 0.25);
	}

	override function update(elapsed:Float) if (stomps != null) stomps.update(elapsed);
	override function updatePost(elapsed:Float) if (stomps != null) stomps.updatePost(elapsed);
}

/**
 * Unbeatable (W14): los tres primeros niveles, como en el mod; en la mezcla final (8:24 en adelante), las cuatro cosas a la vez: interferencias que
 * tapan (verde), notas de pato malas (roja), Bowser te quita vida sin matar (azul) y las flechas se mueven (morada).
 */
class UnbeatableExtra extends SongExtra
{
	static final FINAL:Array<Float> = [504000, 624000];
	static inline final TYPE:String = 'Duck';
	static inline final DRAIN:Float = 0.012;
	static inline final FLOOR:Float = 0.3;

	var covers:Covers;
	var mods:ArrowMods;
	var modsOn:Bool = false;
	var wait:Float = 0;

	override function createPost()
	{
		TrapNotes.add(play, TYPE, 'w14/duck', SongExtras.notes('unbeatable', 'traps'));
		covers = new Covers(play);
		for (i in 0...3) Paths.image('w14/glitch$i');
		Paths.sound('w12/error');
		mods = new ArrowMods(play);
	}

	override function opponentNoteHit(note:Note)
		if (!note.isSustainNote && inFinal()) drain(DRAIN, FLOOR);

	inline function inFinal():Bool
		return Conductor.songPosition >= FINAL[0] && Conductor.songPosition < FINAL[1];

	override function noteMiss(note:Note)
		if (note.noteType == TYPE) FlxG.sound.play(Paths.sound('w12/error'), 0.8);

	override function update(elapsed:Float)
	{
		if (covers == null || paused) return;
		covers.update(elapsed);
		if (inFinal() && !modsOn && playing())
		{
			modsOn = true;
			mods.start(false);
			mods.stepMs = Conductor.stepCrochet; // cambia de BPM por el camino
			var now:Float = Conductor.songPosition / mods.stepMs;
			var end:Float = FINAL[1] / mods.stepMs;
			mods.ease(now, now + 32, 'drunk', 0.35, 'sineInOut');
			mods.ease(now, now + 32, 'tipsy', 0.4, 'sineInOut');
			mods.ease(end - 16, end, 'drunk', 0, 'sineInOut');
			mods.ease(end - 16, end, 'tipsy', 0, 'sineInOut');
		}
		if (modsOn) mods.update(elapsed);
		if (!inFinal() || !playing()) return;
		wait -= elapsed;
		if (wait > 0) return;
		wait = FlxG.random.float(2.4, 4);
		var y:Float = covers.laneY(FlxG.random.float(210, 440));
		covers.spawn('w14/glitch' + FlxG.random.int(0, 2), covers.laneX() + FlxG.random.float(-40, 40), y, covers.laneX(), y + 20, 1.3, {fade: 0.06, scale: 1.05});
	}

	override function destroy()
	{
		if (modsOn) mods.stop();
		super.destroy();
	}
}
