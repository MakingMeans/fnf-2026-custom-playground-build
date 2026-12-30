package states.stages.extras;

import backend.ArrowMods;
import backend.Raymond;
import objects.Note;
import states.stages.objects.Covers;
import states.stages.objects.GlitchBar;
import states.stages.objects.RaymondTaunt;
import states.stages.objects.SongMeter;
import states.stages.objects.SpaceAttacks;
import states.stages.objects.TrapNotes;

/**
 * Toxic Gossip Train (W14): los rumores, en una barra como el miedo de Fight or Flight (el usuario, 30/12/2026; antes solo subia con los fallos, uno a uno).
 * Sube sola, baja un poco con cada acierto y mucho con cada fallo; llena, el tren descarrila y se pierde. Simulado con su chart: sin fallar no pasa del
 * 30 %, con siete fallos pasa del 67 (su mision) y con catorce descarrila. Cuantos mas hay, mas burbujas de chat tapan las notas (con la verde, ninguna).
 */
class GossipExtra extends SongExtra
{
	/** Por segundo, desde tu primera nota hasta la ultima. */
	static inline final RISE:Float = 1.5;
	static inline final HIT:Float = 0.3;
	static inline final MISS:Float = 5;
	/** Con tan pocos aun no hay burbujas: ahi se llega sin fallar. */
	static inline final QUIET:Float = 16;

	var meter:SongMeter;
	var covers:Covers;
	var wait:Float = 6;
	var from:Float = 0;
	var until:Float = 0;

	override function createPost()
	{
		for (i in 0...6) Paths.image('w14/chat$i');
		Paths.sound('mech/rumor');
		covers = new Covers(play);
		var mine:Array<Float> = [for (note in play.unspawnNotes) if (note.mustPress && !note.ignoreNote) note.strumTime];
		if (mine.length < 1) return;
		from = until = mine[0];
		for (time in mine)
		{
			from = Math.min(from, time);
			until = Math.max(until, time);
		}
		meter = new SongMeter(play, 'blue', 'train', true, true);
		meter.onFull = function() FlxG.sound.play(Paths.sound('mech/derail'), 0.9);
	}

	override function goodNoteHit(note:Note)
		if (meter != null && SongExtra.counts(note)) meter.improve(HIT);

	override function noteMiss(note:Note) if (!play.ignoredLong(note)) rumor(); // una larga sin tocar no es un fallo
	override function noteMissPress(direction:Int) rumor();

	function rumor()
		if (meter != null && !play.missSpared) meter.worsen(MISS);

	override function update(elapsed:Float)
	{
		if (meter == null) return;
		meter.update(elapsed);
		covers.update(elapsed);
		if (paused || !playing()) return;
		if (Conductor.songPosition >= from && Conductor.songPosition <= until) meter.climb(RISE * elapsed * play.playbackRate);
		wait -= elapsed;
		if (wait > 0 || meter.level < QUIET) return;
		// de una cada seis segundos con la barra baja a casi una por segundo con ella por las tres cuartas partes
		wait = Math.max(1.1, 6.4 - (meter.level - 10) * 0.09) * FlxG.random.float(0.8, 1.2);
		var i:Int = FlxG.random.int(0, 5);
		var x:Float = covers.laneX() + FlxG.random.float(-130, 130);
		var y:Float = covers.laneY(FlxG.random.float(190, 430));
		covers.spawn('w14/chat$i', x, y, x, y - 34, 2.6, {pop: true, fade: 0.22, scale: 0.92, angle: FlxG.random.float(-6, 6)});
		if (!play.distractionsHidden()) FlxG.sound.play(Paths.sound('mech/rumor'), 0.45);
	}
}

/**
 * Markov (W14): notas de Markov, malas: aqui no matan como en Your Demise, pero quitan casi media barra. Y sus ojos se abren delante de las notas que
 * llegan (con la verde, no): las mismas ventanas que saca la cancion por su cuenta (`BE Eye Popup`), de dos en dos.
 */
class MarkovExtra extends SongExtra
{
	static inline final DAMAGE:Float = 0.8;
	static inline final TYPE:String = 'Markov Note';
	/** Las ventanas del mod: se abren, miran y se cierran en 110 fotogramas. */
	static inline final EYES:String = 'badending/MarkovEyes';
	static inline final LOOK:Float = 4.55;

	var covers:Covers;
	var times:Array<Float>;
	var next:Int = 0;

	override function createPost()
	{
		for (note in TrapNotes.add(play, TYPE, MARKOV_SKIN, SongExtras.notes('markov', 'traps'))) note.missHealth = DAMAGE;
		covers = new Covers(play);
		times = SongExtras.times('markov', 'eyes');
		Paths.getSparrowAtlas(EYES);
		Paths.sound('mech/markov');
	}

	/** Las de Your Demise (Doki Doki Takeover). */
	public static inline final MARKOV_SKIN:String = 'ddto/NOTE_assets-markov';

	override function noteMiss(note:Note)
		if (note.noteType == TYPE) FlxG.sound.play(Paths.sound('mech/markov'), 0.9);

	override function update(elapsed:Float)
	{
		if (covers == null) return;
		covers.update(elapsed);
		while (next < times.length && Conductor.songPosition >= times[next])
		{
			if (Conductor.songPosition < times[next] + 600)
				for (i in 0...2) // dos a la vez, una a cada lado de donde llegan las notas y a distinta altura
				{
					var x:Float = covers.laneX() + [-118, 118][i] + FlxG.random.float(-20, 20);
					var y:Float = covers.laneY([236, 420][(i + next) % 2]);
					covers.spawn(EYES, x, y, x, y, LOOK, {fade: 0.05, anim: 'MarkovWindow', fps: 24});
				}
			next++;
		}
	}
}

/**
 * Las bombas de Whitty (Ballistic, W14; Overhead y su Erect, W1X): avisan con la senal y el sonido de Last Course, vuelan hacia BF y se esquivan con su
 * animacion; si dan, un 65 % de la vida (el, 27/12/2026; Ballistic, igual desde el 30/12: antes se devolvian). En Ballistic, ademas, la mecha: los fallos
 * la acortan, las rachas la alargan y, al acabarse, explota. En Overhead, las barras negras de arriba y abajo.
 */
class WhittyBombsExtra extends SongExtra
{
	static inline final MISS:Float = 4;
	static inline final STREAK:Int = 15;
	static inline final LONGER:Float = 4;

	var ballistic:Bool;
	var bombs:SpaceAttacks;
	var fuse:SongMeter;
	var run:Int = 0;
	/** Las barras negras de Overhead: lo que miden y cuanto han entrado. */
	static inline final BAR:Int = 78;
	var bars:Array<FlxSprite> = [];
	var barZones:Array<Array<Float>> = [];
	var barsIn:Float = 0;

	public function new(ballistic:Bool)
	{
		this.ballistic = ballistic;
		super();
	}

	override function createPost()
	{
		Paths.sound('s3k/boom');
		if (!ballistic)
		{
			barZones = SongExtras.zones(songName, 'bars');
			for (i in 0...2) // las primeras del HUD: por debajo de las flechas y de la barra de vida
			{
				var bar:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
				bar.scale.set(FlxG.width + 400, BAR + 200);
				bar.updateHitbox();
				bar.x = -200;
				bar.scrollFactor.set();
				bar.cameras = [camHUD];
				bar.visible = false;
				play.insert(0, bar);
				bars.push(bar);
			}
		}
		bombs = new SpaceAttacks(play, 'w1x/bomb', SongExtras.times(songName, 'bombs'), 480, 2, 0, 'last-course');
		bombs.warns = 3;
		bombs.flight = 760;
		bombs.pose = 'dodge';
		bombs.peek = 420;
		bombs.damage = 1.3;
		bombs.arc = 190;
		bombs.spin = 520;
		bombs.onHit = function()
		{
			FlxG.sound.play(Paths.sound('s3k/boom'), 0.9);
			if (ClientPrefs.data.flashing) camGame.flash(0xCCFF8A20, 0.35, null, true);
		};
		if (!ballistic) return;
		fuse = new SongMeter(play, 'red', 'heart', true, true); // la rabia de Whitty, como en su mod; a la izquierda, que a la derecha va la mecha del mod
		fuse.onFull = function() FlxG.sound.play(Paths.sound('s3k/boom'), 1);
	}

	override function goodNoteHit(note:Note)
		if (fuse != null && SongExtra.counts(note) && ++run % STREAK == 0) fuse.improve(LONGER);

	override function noteMiss(note:Note) shorter();
	override function noteMissPress(direction:Int) shorter();

	function shorter()
	{
		run = 0;
		if (fuse != null && !play.missSpared) fuse.worsen(MISS);
	}

	override function update(elapsed:Float)
	{
		if (bombs == null) return;
		bombs.update(elapsed);
		if (fuse != null) fuse.update(elapsed);
		if (bars.length < 2 || paused) return;
		var want:Float = playing() && SongExtra.within(Conductor.songPosition, barZones) ? 1 : 0;
		barsIn = FlxMath.bound(barsIn + (want > barsIn ? elapsed : -elapsed) / 0.55, 0, 1);
		var shown:Float = BAR * FlxEase.quadInOut(barsIn);
		bars[0].y = shown - bars[0].height;
		bars[1].y = FlxG.height - shown;
		bars[0].visible = bars[1].visible = barsIn > 0;
	}

	override function updatePost(elapsed:Float)
		if (bombs != null) bombs.updatePost(elapsed);
}

/**
 * Mesmerizer (W14). Hipnosis: en los estribillos tus flechas giran en espiral (con la morada, no). Y el Quiz Time del video (1:09 a 1:18, sin notas):
 * dos preguntas, con 4,5 s cada una (el usuario, 29/12/2026: no daba tiempo a leer; eran tres de 2,35 s); por tres de tus carriles bajan las respuestas A, B y C y hay que tocar la buena. Fallar una (o no contestar) quita el 90 % de la vida
 * que haya. Ninguna carta ayuda; el Lemon tacha una de las malas. Las preguntas son provisionales: las ajusta el usuario.
 */
class MesmerizerExtra extends SongExtra
{
	/** La respuesta buena (0 a 2) de cada pregunta. Las preguntas, en data/game_lines.json (`mesmerizer`): [pregunta, A, B, C]. De las tres primeras sale una al
	 *  azar mientras el video ensena el sombrero y la goma; de las otras tres, con el limon y la molecula: tienen que valer con los dos dibujos. */
	static final RIGHT:Array<Int> = [0, 1, 2, 2, 1, 0];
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
	/** La tarjeta entera entra por la izquierda y se va por ahi. */
	var shown:Float = 0;
	var pieces:Array<FlxSprite> = [];
	var homes:Array<Float> = [];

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
		for (sound in ['mech/quiz', 'mech/quiz_right', 'mech/quiz_wrong']) Paths.sound(sound);
		play.attackHits = 0;
		var hits:Array<Float> = SongExtras.times('mesmerizer', 'quiz');
		var questions:Array<Dynamic> = cast backend.GameLines.raw('mesmerizer');
		for (i => ms in hits)
		{
			var pick:Int = i * 3 + FlxG.random.int(0, 2);
			var data:Array<String> = cast questions[pick];
			var lanes:Array<Int> = [0, 1, 2, 3];
			lanes.splice(FlxG.random.int(0, 3), 1); // un carril se queda sin respuesta
			var round:QuizRound = {time: ms, question: data[0], answers: data.slice(1), right: RIGHT[pick], notes: [], lanes: lanes, answered: false};
			for (k in 0...3)
			{
				var note:Note = TrapNotes.add(play, TYPE, 'w14/quiz-' + 'abc'.charAt(k), [[Std.int(ms), lanes[k]]])[0];
				note.hitCausesMiss = false;
				note.ignoreNote = true;
				note.missHealth = 0;
				note.lateHitMult = note.earlyHitMult = 1;
				note.multSpeed = 0.35; // despacio, para ver con tiempo en que carril va cada letra
				note.extraData.set('quiz', i * 10 + k);

				round.notes.push(note);
			}
			asked.push(round);
		}
		card = new FlxSprite(0, 0).loadGraphic(Paths.image('w14/quiz'));
		card.antialiasing = ClientPrefs.data.antialiasing;
		card.scrollFactor.set();
		card.cameras = [camHUD]; // detras de las flechas y las notas: su canto llega al carril de la izquierda
		card.scale.set(0.78, 0.78);
		card.updateHitbox();
		card.setPosition(22, 250);
		card.visible = false;
		under(card);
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
			badge.cameras = [camHUD];
			badge.visible = false;
			under(badge);
			badges.push(badge);
		}
		verdict = line(card.x, card.y + card.height + 6, card.width, 40, FlxColor.WHITE, CENTER);
		verdict.setBorderStyle(FlxTextBorderStyle.OUTLINE, FlxColor.BLACK, 4);
		pieces = [card, question];
		for (piece in answers) pieces.push(piece);
		for (piece in badges) pieces.push(piece);
		homes = [for (piece in pieces) piece.x];
	}

	function line(x:Float, y:Float, w:Float, size:Int, color:FlxColor, align:FlxTextAlign):FlxText
	{
		var text:FlxText = new FlxText(x, y, w, '', size);
		text.setFormat(Paths.font('vcr.ttf'), size, color, align);
		text.antialiasing = ClientPrefs.data.antialiasing;
		text.scrollFactor.set();
		text.cameras = [camHUD];
		text.visible = false;
		under(text);
		return text;
	}

	/** Justo debajo de las flechas, y encima del resto del HUD. */
	function under(object:FlxSprite) play.insert(play.members.indexOf(play.noteGroup), object);

	/** Lo que se ve antes de cada pregunta (ms). */
	static inline final AHEAD:Float = 4500;

	override function update(elapsed:Float)
	{
		if (mods == null || paused) return;
		mods.update(elapsed);
		var pos:Float = Conductor.songPosition;
		for (i => round in asked)
		{
			if (current < i && pos >= round.time - AHEAD && pos < round.time) ask(i);
			if (!round.answered && current == i && pos > round.time + 190 && playing()) answer(i, play.autoMechanics ? round.right : -1);
		}
		verdictTime = Math.max(0, verdictTime - elapsed);
		verdict.visible = verdictTime > 0;
		var show:Bool = current >= 0 && playing() && (!asked[current].answered || verdictTime > 0);
		if (verdict.visible)
		{
			var size:Float = 1 + 0.6 * Math.max(0, (verdictTime - 0.6) / 0.15);
			verdict.scale.set(size, size);
			verdict.alpha = Math.min(1, verdictTime / 0.2);
		}
		shown = objects.SoftShow.step(shown, show, elapsed, 0.28);
		var out:Float = (1 - FlxEase.quadOut(shown)) * (card.width + 60);
		for (i => piece in pieces)
		{
			piece.visible = shown > 0;
			piece.x = homes[i] - out;
			piece.alpha = Math.min(1, shown * 2);
		}
	}

	function ask(i:Int)
	{
		current = i;
		var round:QuizRound = asked[i];
		question.text = round.question;
		question.size = Std.int(Math.min(27, question.fieldWidth / (round.question.length * 0.6))); // en una linea: la de abajo es la respuesta A
		for (k in 0...3)
		{
			answers[k].text = round.answers[k];

			answers[k].color = 0xFF14101C;
		}
		FlxG.sound.play(Paths.sound('mech/quiz'), 0.8);
	}

	/** `pick`: la que se ha tocado (-1, ninguna). */
	function answer(i:Int, pick:Int)
	{
		var round:QuizRound = asked[i];
		if (round.answered) return;
		round.answered = true;
		for (note in round.notes)
		{
			FlxTween.tween(note, {multAlpha: 0}, 0.2);
			note.canBeHit = false;
			note.blockHit = true;
		}
		var good:Bool = pick == round.right;
		answers[round.right].color = 0xFF10902C;
		verdict.text = good ? 'CORRECT!' : (pick < 0 ? 'TIME IS UP!' : 'WRONG!');
		verdict.color = good ? 0xFF5BF07A : 0xFFFF4A4A;
		verdictTime = 0.75;
		FlxG.sound.play(Paths.sound(good ? 'mech/quiz_right' : 'mech/quiz_wrong'), 0.9);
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

}

/**
 * Demise (W14): cuatro veces, en descansos tuyos, MX salta y al caer pisa tan fuerte que las flechas cambian de lado, de arriba abajo o de abajo arriba (el usuario,
 * 29/12/2026; antes habia que esquivar con ESPACIO al monstruo de Rumbeling). Cada pisoton quita ademas un 10 % de la barra, sin matar (la carta azul lo para).
 * Con la carta o el bloque morados, las flechas se quedan donde estan. El salto es el dibujo de MX de la cinematica del mod; los golpes, `stomps` en
 * data/song_extras.json: el momento en que cae.
 */
class DemiseExtra extends SongExtra
{
	/** Lo que esta en el aire (ms), y lo que sube (px del escenario). */
	static inline final AIR:Float = 1050;
	static inline final HIGH:Float = 2300;
	/** Lo que tardan las flechas en cruzar (ms). */
	static inline final TURN:Float = 350;
	static inline final DAMAGE:Float = 0.2;
	/** Nunca por debajo de esto. */
	static inline final FLOOR:Float = 0.1;
	/** Donde pisa MX, desde la esquina de su personaje, y lo que ocupa el dibujo del salto. */
	static inline final MX_X:Float = 700;
	static inline final MX_FEET:Float = 1650;

	var times:Array<Float> = [];
	var next:Int = 0;
	var jumping:Bool = false;
	var jumper:FlxSprite;
	/** Las flechas estan (o van a estar) del reves, desde este momento de la cancion. */
	var turned:Bool = false;
	var landed:Float = Math.NEGATIVE_INFINITY;

	override function createPost()
	{
		times = SongExtras.times('demise', 'stomps');
		jumper = new FlxSprite().loadGraphic(Paths.image('w14/mx-jump'));
		jumper.scale.set(2, 2);
		jumper.updateHitbox();
		jumper.antialiasing = ClientPrefs.data.antialiasing;
		jumper.visible = false;
		play.insert(play.members.indexOf(play.dadGroup) + 1, jumper);
		for (sound in ['mech/stomp', 'platform/smw_jump']) Paths.sound(sound);
		play.saveCounter = function():Dynamic return turned;
		play.loadCounter = function(v:Dynamic) turned = v == true;
	}

	override function updatePost(elapsed:Float)
	{
		if (jumper == null || paused) return;
		var pos:Float = Conductor.songPosition;
		var part:Float = FlxMath.bound((pos - landed) / TURN, 0, 1); // por la cancion y no por fotogramas: con un tiron, a su hora igual
		play.stageTurn = turned ? part : 1 - part;
		while (!jumping && next < times.length && pos > times[next] - AIR / 2) next++; // se ha empezado a mitad: los de antes, fuera
		if (next >= times.length) return;
		part = (pos - times[next] + AIR) / AIR;
		if (!jumping && part >= 0 && playing()) jump();
		if (!jumping) return;
		if (part >= 1 || play.isDead)
		{
			land();
			return;
		}
		// sube en un tercio del tiempo, se queda arriba, fuera de la vista, y cae de golpe
		var up:Float = part < 0.42 ? FlxEase.quadOut(part / 0.42) : part < 0.62 ? 1 : 1 - FlxEase.quadIn((part - 0.62) / 0.38);
		jumper.angle = part < 0.5 ? 8 : -10;
		jumper.color = play.dad.color;
		jumper.setPosition(play.dad.x + MX_X - jumper.width / 2, play.dad.y + MX_FEET - jumper.height - HIGH * up);
	}

	function jump()
	{
		jumping = true;
		jumper.visible = true;
		play.dad.alpha = 0; // sus piernas y su brazo se esconden con el (DemiseStage.updateMx)
		var sound:FlxSound = FlxG.sound.play(Paths.sound('platform/smw_jump'), 0.9);
		if (sound != null) sound.pitch = 0.5; // el salto de Mario, pero con lo que pesa este
		camGame.shake(0.008, 0.2); // y se nota al despegar, aunque la camara este en BF
	}

	function land()
	{
		jumping = false;
		next++;
		jumper.visible = false;
		play.dad.alpha = 1;
		if (play.isDead) return;
		FlxG.sound.play(Paths.sound('mech/stomp'), 1);
		camGame.shake(0.03, 0.45);
		camHUD.shake(0.012, 0.35);
		play.drainHealth(Math.max(0, Math.min(DAMAGE * play.healthLoss / backend.Items.skullDamage(), play.health - FLOOR)));
		if (backend.Cards.on('purple') || play.blockOn('purple')) return;
		turned = !turned;
		landed = Conductor.songPosition;
		#if debug trace('DEMISE pisoton a los ${Conductor.songPosition / 1000}: flechas ${turned ? 'del reves' : 'como siempre'}'); #end
	}
}

/**
 * Unbeatable (W14): los tres primeros niveles, como en el mod; en la mezcla final (8:24 en adelante), las cuatro cosas a la vez: interferencias que
 * tapan (verde), notas de pato malas (roja), el rival te quita vida sin matar (azul) y las flechas se mueven (morada). Hasta el solo, solo algunas
 * interferencias y patos; en el solo asoma Raymond y echa encima el resto (30/12/2026).
 */
class UnbeatableExtra extends SongExtra
{
	static final FINAL:Array<Float> = [504000, 624000];
	/** El solo de BF: Raymond asoma y anade una mecanica por frase (el usuario, 30/12/2026). Cuando dice cada una, y cuando se va. */
	static final TALK:Array<Float> = [569400, 574000, 579000, 584200];
	static inline final TALK_END:Float = 590200;
	static inline final TYPE:String = 'Duck';
	static inline final DRAIN:Float = 0.012;
	static inline final FLOOR:Float = 0.3;
	static inline final BAR_TIME:Float = 1.45;

	var here:PlayState; // al destruirse, `play` ya puede ser otro
	var covers:Covers; // solo para saber por donde llegan las notas
	var bars:Array<GlitchBar> = [];
	var wait:Float = 0;
	var taunt:RaymondTaunt;
	/** Lo que ha encendido ya: `static` (mas interferencias), `ducks` (mas patos: ya estan puestos en el chart) y `drain` (cada nota del rival quita vida). */
	var on:Array<String> = [];
	var spoke:Bool = false;
	var ended:Bool = false;

	override function createPost()
	{
		here = play;
		TrapNotes.add(play, TYPE, 'w14/duck', SongExtras.notes('unbeatable', 'traps').concat(SongExtras.notes('unbeatable', 'more')));
		covers = new Covers(play);
		for (i in 0...3)
		{
			var bar:GlitchBar = new GlitchBar(3);
			bar.cameras = [play.camOther];
			bars.push(bar);
			add(bar);
		}
		Paths.sound('mech/bad_note');
		Paths.sound('raymond/snd_power');
		if (Raymond.phase >= Raymond.DONE #if debug || Main.isTestRun() #end) // si aun no se la conoce (en Freeplay), las mecanicas entran igual, sin ella
			add(taunt = new RaymondTaunt(play, RaymondTaunt.pick(), TALK, TALK_END, turnOn));
	}

	function turnOn(what:String)
	{
		if (on.contains(what)) return;
		on.push(what);
		wait = 0;
		if (taunt == null) return;
		if (!spoke)
		{
			spoke = true;
			RaymondTaunt.remember('left');
		}
		var name:Int = ['static', 'ducks', 'drain'].indexOf(what);
		if (name > -1) taunt.announce(backend.GameLines.at('taunt_tags', name), covers.laneX(), covers.laneY(250) - 30);
		play.camHUD.shake(0.004, 0.2);
	}

	override function opponentNoteHit(note:Note)
		if (!note.isSustainNote && inFinal() && on.contains('drain')) drain(DRAIN, FLOOR);

	inline function inFinal():Bool
		return Conductor.songPosition >= FINAL[0] && Conductor.songPosition < FINAL[1];

	override function noteMiss(note:Note)
		if (note.noteType == TYPE) FlxG.sound.play(Paths.sound('mech/bad_note'), 0.8);

	override function update(elapsed:Float)
	{
		if (covers == null || paused) return;
		var hidden:Bool = play.distractionsHidden() || play.isDead || play.endingSong;
		for (bar in bars)
		{
			if (hidden) bar.leave();
			bar.run(elapsed * play.playbackRate);
		}
		if (spoke && !ended && play.endingSong)
		{
			ended = true;
			RaymondTaunt.remember('won');
		}
		if (!inFinal() || !playing()) return;
		// sin ella, o si una frase suya no lo dice: que a su hora esten todas
		for (i => what in ['static', 'ducks', 'drain'])
			if (Conductor.songPosition >= TALK[i + 1] + 300) turnOn(what);
		wait -= elapsed * play.playbackRate;
		if (wait > 0 || hidden) return;
		var more:Bool = on.contains('static');
		wait = more ? FlxG.random.float(1.6, 2.7) : FlxG.random.float(2.4, 4);
		var bar:GlitchBar = Lambda.find(bars, bar -> !bar.exists);
		if (bar != null) bar.start(covers.laneX() + FlxG.random.float(-30, 30), covers.laneY(FlxG.random.float(210, 440)), BAR_TIME);
	}

	override function destroy()
	{
		if (spoke && !ended && here != null && here.isDead) RaymondTaunt.remember('lost');
		super.destroy();
	}
}
