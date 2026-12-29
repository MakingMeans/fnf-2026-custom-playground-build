package substates;

import backend.Items;
import flixel.addons.transition.FlxTransitionableState;
import flixel.util.FlxStringUtil;
import objects.UndertaleUI;

/** Como iba la partida en un momento de la cancion: lo que vuelve al rebobinar. */
typedef RewindSnap =
{
	var time:Float; // ms
	var health:Float;
	var score:Int;
	var hits:Int;
	var misses:Int;
	var forgiven:Int;
	var combo:Int;
	var played:Int;
	var notesHit:Float;
	var ratings:Array<Int>;
	var bestCombo:Int;
	var badHits:Int;
	var holdsLost:Int;
	var ghostTaps:Int;
	var attackHits:Int;
	var spaceMisses:Int;
	var lowest:Float;
	var gauge:Float;
	/** Lo que han ido sumando los objetos: P-Switch, Gray P-Switch, Pink Berry, Butcher's Knife, Eraser y Old Twitter. */
	var switchXP:Int;
	var lateSicks:Int;
	var itemCombo:Int;
	var knife:Int;
	var erased:Int;
	var tweet:Int;
	/** Curse of the Indebted: la EXP que se debia. */
	var debt:Int;
	/** Lo que lleve el contador propio de la cancion (`PlayState.saveCounter`), o null. */
	var counter:Dynamic;
}

/** Lo que ya se ha gastado al morir: 1-Up, los campos de PlayState y de SpecialItems, y los iconos en gris. */
typedef RewindGear =
{
	var lives:Int;
	var play:Array<Dynamic>;
	var special:Array<Dynamic>;
	var spent:Array<String>;
	/** Cuando caen el tajo y la vuelta de las flechas (s); el tajo que ya cayo, en el infinito. */
	var slashAt:Float;
	var turnAt:Float;
}

/**
 * Return by Death Syringe (24/12/2026, Termination): al morir, una vez por cancion y jeringa, la cancion vuelve 15 s atras con la vida, los puntos,
 * los fallos y el combo que habia entonces. Con un 1-Up en uso, primero se gasta el 1-Up.
 *
 * Rebobinar un escenario en marcha es imposible de hacer bien en las 166 canciones (videos, personajes, shaders), asi que se vuelve a crear la partida
 * empezando en ese segundo, que es algo que todas saben hacer (`PlayState.startOnTime`, «jugar desde aqui»), y se le devuelve lo que llevaba. PlayState
 * apunta como va cada cuarto de segundo (`sample`). Este subestado es lo que se ve mientras tanto: la cinta rebobinando.
 */
@:access(states.PlayState)
@:access(objects.CurseEffects)
class RewindSubState extends MusicBeatSubstate
{
	static inline final STEP:Float = 250;
	static inline final SHOW:Float = 1.5;
	/** Al volver, unos segundos sin poder perder vida: las notas llegan ya. */
	static inline final SHIELD:Float = 2.5;

	static var tape:Array<RewindSnap> = [];
	/** Lo que hay que devolver a la partida que se esta creando. */
	static var pending:RewindSnap = null;
	/** Las jeringas gastadas en esta cancion. */
	static var used:Int = 0;
	/** Lo gastado hasta morir: cada objeto se usa una vez por cancion y rebobinar no lo devuelve. */
	static var gear:RewindGear = null;
	/** Lo que llevaban las maldiciones, hasta que `CurseEffects` lo recoge (se crea despues de `restore`). */
	public static var curse:{slashAt:Float, turnAt:Float, debt:Int} = null;
	/** Se acaba de volver: al sonar la cancion, los segundos de gracia (`land`). */
	static var landing:Bool = false;
	static final PLAY_FIELDS:Array<String> = ['livesSpent', 'mushroomLeft', 'parasUsed', 'starsUsed', 'switchStarted', 'switchTime', 'knifeSaves',
		'plansUsed', 'planTime', 'planDoom'];
	static final SPECIAL_FIELDS:Array<String> = ['rings', 'ringNotes', 'emeralds', 'likes', 'badNotes', 'tasks'];

	/** Al crear una partida (antes que los escenarios): una cancion nueva empieza sin cinta. Dice si hay que grabar. */
	public static function begin():Bool
	{
		tape = [];
		curse = null;
		landing = pending != null;
		if (pending == null)
		{
			backend.Checkpoints.forget(); // empieza de cero
			used = 0;
			gear = null;
		}
		return Items.count(Items.RETURN) > used;
	}

	/** Despues de los `createPost` de los escenarios: devuelve a la partida lo que llevaba. */
	public static function restore(play:PlayState)
	{
		var snap:RewindSnap = pending;
		pending = null;
		if (snap == null) return;
		apply(play, snap);
		play.itemShield = SHIELD;
		if (gear == null) return;
		curse = {slashAt: gear.slashAt, turnAt: gear.turnAt, debt: snap.debt};
		Items.livesUsed = gear.lives;
		for (i => field in PLAY_FIELDS) Reflect.setField(play, field, gear.play[i]);
		if (play.special != null && gear.special != null) for (i => field in SPECIAL_FIELDS) Reflect.setField(play.special, field, gear.special[i]);
		if (play.cardHud != null) play.cardHud.markSpent(gear.spent);
	}

	/** Ya suena la cancion (y los escenarios han repasado sus pasos): empiezan los segundos de gracia. */
	public static function land(play:PlayState)
	{
		if (landing) play.itemShield = SHIELD;
		landing = false;
	}

	/** Deja la partida como en `snap`: puntos, fallos, vida y lo que miran las misiones. */
	public static function apply(play:PlayState, snap:RewindSnap)
	{
		play.songScore = snap.score;
		play.songHits = snap.hits;
		play.songMisses = snap.misses;
		play.forgivenMisses = snap.forgiven;
		play.combo = snap.combo;
		play.totalPlayed = snap.played;
		play.totalNotesHit = snap.notesHit;
		for (i => count in snap.ratings) if (i < play.ratingsData.length) play.ratingsData[i].hits = count;
		play.bestCombo = snap.bestCombo;
		play.badHits = snap.badHits;
		play.holdsLost = snap.holdsLost;
		play.ghostTaps = snap.ghostTaps;
		if (play.attackHits >= 0) play.attackHits = Std.int(Math.max(0, snap.attackHits));
		if (play.spaceMisses >= 0) play.spaceMisses = Std.int(Math.max(0, snap.spaceMisses));
		play.gaugePeak = Math.max(play.gaugePeak, snap.gauge);
		if (snap.counter != null && play.loadCounter != null) play.loadCounter(snap.counter);
		play.health = snap.health;
		play.lowestHealth = snap.lowest;
		Items.switchXP = snap.switchXP;
		Items.lateSicks = snap.lateSicks;
		Items.bestCombo = snap.itemCombo;
		play.knifeMisses = snap.knife;
		play.erasedMisses = snap.erased;
		Items.tweetNotes = snap.tweet;
		play.RecalculateRating();
	}

	/** Cada fotograma con la cancion en marcha. */
	public static function sample(play:PlayState)
	{
		var now:Float = Conductor.songPosition;
		if (play.startingSong || play.endingSong || play.isDead || play.paused || play.health <= 0) return;
		if (tape.length > 0 && now - tape[tape.length - 1].time < STEP) return;
		tape.push(snapshot(play, now));
		while (tape.length > 2 && now - tape[1].time > Items.RETURN_SECONDS * 1000) tape.shift();
	}

	/** Como va la partida ahora mismo. */
	public static function snapshot(play:PlayState, time:Float):RewindSnap
	{
		return {
			time: time, health: play.health, score: play.songScore, hits: play.songHits, misses: play.songMisses, forgiven: play.forgivenMisses, combo: play.combo, played: play.totalPlayed,
			notesHit: play.totalNotesHit, ratings: [for (rating in play.ratingsData) rating.hits], bestCombo: play.bestCombo, badHits: play.badHits,
			holdsLost: play.holdsLost, ghostTaps: play.ghostTaps, attackHits: play.attackHits, spaceMisses: play.spaceMisses, lowest: play.lowestHealth,
			gauge: play.gaugePeak, switchXP: Items.switchXP, lateSicks: Items.lateSicks, itemCombo: Items.bestCombo, knife: play.knifeMisses,
			erased: play.erasedMisses, tweet: Items.tweetNotes, debt: play.curses != null ? play.curses.debt : 0, counter: play.saveCounter != null ? play.saveCounter() : null
		};
	}

	/** Lo que ya se ha gastado en esta partida. */
	public static function gearOf(play:PlayState):RewindGear
	{
		return {
			lives: Items.livesUsed,
			play: [for (field in PLAY_FIELDS) Reflect.field(play, field)],
			special: play.special == null ? null : [for (field in SPECIAL_FIELDS) Reflect.field(play.special, field)],
			spent: play.cardHud == null ? [] : play.cardHud.spentItems(),
			slashAt: play.curses == null ? Math.POSITIVE_INFINITY : play.curses.slashAt,
			turnAt: play.curses == null ? Math.POSITIVE_INFINITY : play.curses.turnAt
		};
	}

	/** BF va a perder: si queda una jeringa, se rebobina. Devuelve true si ha salvado. */
	public static function save(play:PlayState):Bool
	{
		if (Items.count(Items.RETURN) <= used || tape.length < 1) return false;
		used++;
		pending = tape[0];
		tape = [];
		play.health = Math.max(play.health, 0.05); // que nadie mas lo mate en este fotograma
		play.itemShield = 60;
		if (play.cardHud != null) play.cardHud.useItem(Items.RETURN);
		gear = gearOf(play);
		if (play.curses != null) play.curses.debt = 0; // lo que se debia vuelve con la cinta: los fallos rebobinados no se cobran
		play.persistentUpdate = false;
		play.persistentDraw = true;
		play.paused = true;
		play.canPause = play.canResync = false;
		if (FlxG.sound.music != null) FlxG.sound.music.pause();
		play.vocals.pause();
		play.opponentVocals.pause();
		play.openSubState(new RewindSubState(Conductor.songPosition));
		return true;
	}

	var from:Float;
	var time:Float = 0;
	var clock:FlxText;
	var lines:Array<FlxSprite> = [];
	var left:Bool = false;

	public function new(from:Float)
	{
		this.from = from;
		super();
	}

	override function create()
	{
		cameras = [PlayState.instance.camOther];
		var dim:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0xFF1A0630);
		dim.scale.set(FlxG.width, FlxG.height);
		dim.updateHitbox();
		dim.scrollFactor.set();
		dim.alpha = 0.62;
		add(dim);
		for (i in 0...9) // las rayas de la cinta
		{
			var line:FlxSprite = new FlxSprite().makeGraphic(1, 1, i % 3 == 0 ? 0xFFB48CFF : FlxColor.WHITE);
			line.scale.set(FlxG.width, FlxG.random.int(3, 16));
			line.updateHitbox();
			line.scrollFactor.set();
			line.alpha = FlxG.random.float(0.12, 0.4);
			line.y = FlxG.random.float(0, FlxG.height);
			add(line);
			lines.push(line);
		}
		var title:FlxText = text(286, 'RETURN BY DEATH', 58, 0xFFE3D2FF);
		var icon:FlxSprite = UndertaleUI.item(0, 0, Items.RETURN, 5);
		icon.scrollFactor.set();
		icon.setPosition((FlxG.width - icon.width) / 2, title.y - icon.height - 14);
		add(icon);
		clock = text(title.y + 72, '', 40, FlxColor.WHITE);
		FlxG.sound.play(Paths.sound('items/rewind'), 0.9);
		super.create();
	}

	function text(y:Float, content:String, size:Int, color:FlxColor):FlxText
	{
		var out:FlxText = new FlxText(0, y, FlxG.width, content, size);
		out.setFormat(Paths.font('vcr.ttf'), size, color, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		out.borderSize = 3;
		out.scrollFactor.set();
		add(out);
		return out;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		var k:Float = Math.min(1, time / (SHOW - 0.25));
		var at:Float = FlxMath.lerp(from, pending != null ? pending.time : from, FlxEase.quadInOut(k));
		clock.text = '<<  ' + FlxStringUtil.formatTime(Math.max(0, at) / 1000, false);
		for (i => line in lines)
		{
			line.y -= elapsed * (500 + i * 190);
			if (line.y < -20) line.y = FlxG.height + FlxG.random.float(0, 90);
		}
		if (time < SHOW || left) return;
		left = true;
		PlayState.startOnTime = pending != null ? Math.max(1, pending.time) : 0;
		PlayState.seenCutscene = true;
		FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
		MusicBeatState.resetState();
	}
}
