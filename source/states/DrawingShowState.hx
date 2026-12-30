package states;

import backend.DrawingShow;
import backend.OverworldData;
import flixel.tweens.FlxTween.FlxTweenManager;
import flixel.util.FlxTimer.FlxTimerManager;
import objects.RaymondDialogue;
import objects.platform.PlatformRace;
import objects.show.ShowHud;
import objects.show.ShowStage;
import states.stages.objects.SketchSheet;

/** Lo que esta pasando en la sala. */
enum abstract ShowMode(Int)
{
	var WAIT = 0; // algo se mueve solo
	var TALK = 1; // hablan: ENTER acaba la frase o pasa a la siguiente
	var DRAW = 2; // hay hoja
}

/**
 * El encuentro de W14 (28/12/2026, pedido por el usuario; docs/PLAN_DIBUJO_MARISAD.md): BF despierta en una capsula, en un teatro, y tiene que acabar los 38 dibujos de la mecanica
 * sin quedarse sin estrellas. Con un 90 % o mas no se pierde ninguna; por debajo, cada diez puntos cuestan diez mas, hasta 40 (el usuario, 30/12/2026: ya no es 90 o nada). Son del
 * contador (backend/DrawingShow, que tambien dice a donde se va despues): salen de la capsula y Buggy se las bebe.
 *
 * Los dibujos van seguidos, en cuatro actos; entre acto y acto hablan ellas. La hoja y la nota son las de las canciones (`SketchSheet`), con su propio tiempo por hoja y sin vida.
 * Los relojes son suyos (`tweens`, `timers`): en la pausa se paran con todo lo demas.
 *
 * Pruebas: `-raymond show`, con `-show-stars <n>`, `-show-tries <n>`, `-show-from <hoja>` (sin presentacion), `-show-win` (como si ya estuvieran todos), `-show-auto` (se juega solo)
 * y, con el, `-show-fail <1,5:85,9|all>` (esas hojas, a medias o hasta esa parte) y `-show-fast` (dibuja en un segundo).
 */
class DrawingShowState extends MusicBeatState
{
	static inline final SHEET_X:Float = 417;
	static inline final SHEET_Y:Float = 60;
	static inline final DROP:Float = 0.55;
	/** Lo que sube la vista mientras hablan, en pixeles de la sala: que el cuadro no las tape. */
	static inline final LIFT:Float = 50;
	static inline final ZOOM:Float = 3;
	/** Las estrellas de cada trago de Buggy, y hasta cuantas se pierden sin que ellas digan nada (por poco no llega a 90). */
	static inline final SIP:Int = 5;
	static inline final LITTLE:Int = 10;
	static final ACT_LIGHTS:Array<String> = ['blue', 'purple', 'yellow', 'pink'];

	var stage:ShowStage;
	var hud:ShowHud;
	var sheet:SketchSheet;
	var talk:RaymondDialogue;
	var camHUD:FlxCamera;
	var white:FlxSprite;
	var black:FlxSprite;
	var tweens:FlxTweenManager;
	var timers:FlxTimerManager;

	var mode:ShowMode = WAIT;
	var canPause:Bool = false;
	/** Lo que sube la vista ahora. */
	var lift:Float = 0;

	/** Todas, seguidas: dibujo, segundos y acto. */
	var pages:Array<{name:String, seconds:Float, act:Int}> = [];
	/** Los tramos de la nota, de arriba abajo: desde que porcentaje y cuantas estrellas quita. */
	var tiers:Array<Array<Int>>;
	/** Lo que se alarga cada hoja con mando. */
	var padTime:Float = 1.5;
	var stars:Int;
	var firstStars:Int;
	/** Las que se ven: bajan de una en una mientras Buggy bebe. */
	var shownStars:Float;
	var current:Int = 0;
	var spent:Float = 0;
	/** Las frases cortas ya dichas. */
	var said:Array<String> = [];
	var quiet:Int = 0;
	/** Que vez es: 1, la primera. */
	var tries:Int;

	#if debug
	var auto:Bool = false;
	var fast:Bool = false;
	var fails:Array<String> = [];
	#end

	override function create()
	{
		FlxTransitionableState.skipNextTransIn = FlxTransitionableState.skipNextTransOut = true;
		super.create();
		FlxG.cameras.reset(new FlxCamera());
		FlxG.camera.bgColor = FlxColor.BLACK;
		FlxG.camera.zoom = ZOOM;
		camHUD = new FlxCamera();
		camHUD.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(camHUD, false);
		aim();
		FlxG.mouse.visible = false;
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		#if DISCORD_ALLOWED
		DiscordClient.changePresence('???', null);
		#end

		for (key in [BEFORE, PLAY, ENDING]) Paths.music(key); // aqui, a oscuras: cargarla al caer la hoja pararia el juego
		add(tweens = new FlxTweenManager());
		add(timers = new FlxTimerManager());
		read();
		tries = DrawingShow.tries() + 1;
		add(stage = new ShowStage());
		sheet = new SketchSheet(camHUD, spr -> add(spr));
		add(hud = new ShowHud(pages.length, tiers)); // la nota sale encima de la hoja
		hud.cameras = [camHUD];
		hud.visible = false;
		hud.stars(stars);
		add(talk = new RaymondDialogue(200, 500, 880, 196));
		talk.cameras = [camHUD];
		talk.visible = false;
		add(white = cover(FlxColor.WHITE));
		add(black = cover(FlxColor.BLACK));
		for (sound in ['raymond/show/clap', 'raymond/show/gulp', 'star-gamble/laugh', 'platform/appear', 'platform/smw_boom', 'platform/smw_break_block', 'raymond/snd_impact', 'raymond/snd_noise'])
			Paths.sound(sound);
		start();
	}

	function cover(color:FlxColor):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite().makeGraphic(1, 1, color);
		spr.scale.set(FlxG.width, FlxG.height);
		spr.updateHitbox();
		spr.cameras = [camHUD];
		spr.alpha = 0;
		return spr;
	}

	/** data/drawing_show.json. */
	function read()
	{
		var data:Dynamic = haxe.Json.parse(Paths.getTextFromFile('data/drawing_show.json'));
		tiers = data.tiers;
		padTime = data.pad;
		for (act => list in (data.acts : Array<Array<Array<Dynamic>>>))
			for (page in list) pages.push({name: page[0], seconds: page[1], act: act});
		firstStars = stars = DrawingShow.stars();
		shownStars = stars;
	}

	/** La vista: la esquina de la sala, arriba a la izquierda, mas lo que suba y lo que tiemble. */
	function aim()
	{
		var shake:Float = stage == null || stage.shake <= 0 ? 0 : FlxG.random.float(-stage.shake, stage.shake);
		FlxG.camera.scroll.set((FlxG.width / ZOOM - FlxG.width) / 2 + shake, (FlxG.height / ZOOM - FlxG.height) / 2 + lift + shake / 2);
	}

	// ------------------------------------------------------------------ la presentacion

	function start()
	{
		var from:Int = 0;
		#if debug
		var args:Array<String> = Sys.args();
		auto = args.contains('-show-auto') || backend.BetaTester.on;
		fast = args.contains('-show-fast');
		if (args.contains('-show-fail')) fails = args[args.indexOf('-show-fail') + 1].split(',');
		if (args.contains('-show-from')) from = Std.parseInt(args[args.indexOf('-show-from') + 1]);
		if (auto) FlxG.autoPause = false;
		#end
		DrawingShow.count();
		stage.tie('dark');
		stage.light('yellow', []);
		stage.raymond.visible = false;
		#if debug
		if (args.contains('-show-win'))
		{
			everyone();
			stage.dark.alpha = 0;
			lift = LIFT;
			win();
			return;
		}
		if (from > 0)
		{
			everyone();
			stage.dark.alpha = 0;
			challenge(from - 1);
			return;
		}
		#end
		if (tries < 2) intro();
		else again();
	}

	// dos musicas (el, 28/12/2026): BEFORE hasta que cae la primera hoja y PLAY desde ahi hasta el final; entre acto y acto, PLAY sigue, mas baja.
	// Y el final de la cancion, aparte (el, 29/12): ENDING, que entra en compas al acabar los dibujos (tools/story_music.py)
	static inline final BEFORE:String = 'raymond/show_before';
	static inline final PLAY:String = 'raymond/show';
	static inline final ENDING:String = 'raymond/show_end';
	static inline final BAR:Float = 240 / 151; // un compas de PLAY; el archivo empieza en uno
	static inline final HUSH:Float = 3.66; // segundos de ENDING: la musica se para
	static inline final HIT:Float = 5.17; // y el golpe del remate, que dura dos segundos
	static inline final LOUD:Float = 0.75;
	static inline final QUIET:Float = 0.35;

	var playing:String = '';

	function playMusic(key:String, fade:Float)
	{
		playing = key;
		FlxG.sound.playMusic(Paths.music(key), fade > 0 ? 0 : LOUD);
		if (fade > 0) FlxG.sound.music.fadeIn(fade, 0, LOUD);
	}

	var finale:FlxSound;
	var clock:Float = -1; // por donde va ENDING; -1: aun no suena
	var cues:Array<{at:Float, go:Void->Void}> = [];

	/** Al acabar el compas que suena, se pasa al final de la cancion, desde su compas `from`. Desde aqui ya no se puede pausar. */
	function endMusic(from:Int)
	{
		canPause = false;
		var music:FlxSound = FlxG.sound.music;
		var on:Bool = playing == PLAY && music != null && music.playing;
		playing = ENDING;
		delay(on ? BAR - (music.time / 1000) % BAR : 0.01, function()
		{
			var late:Float = on ? (music.time / 1000) % BAR : 0; // lo que se haya pasado del compas; si no ha llegado, nada
			if (late > BAR / 2) late = 0;
			clock = from * BAR + late;
			finale = FlxG.sound.load(Paths.music(ENDING), LOUD);
			finale.play(true, clock * 1000);
			if (on) music.fadeOut(0.05, 0, _ -> music.stop());
		});
	}

	/** Cuando ENDING llegue a `at`; si ya ha pasado, ahora. */
	function cue(at:Float, go:Void->Void)
		cues.push({at: at, go: go});

	function updateCues(elapsed:Float)
	{
		if (clock < 0) return;
		clock = finale != null && finale.playing ? finale.time / 1000 : clock + elapsed;
		while (cues.length > 0 && clock >= cues[0].at) cues.shift().go();
	}

	/** La del desafio: la primera vez entra de golpe, que su redoble acaba cuando la hoja llega a su sitio; en los demas actos, solo sube. */
	function playShow()
	{
		if (playing != PLAY) playMusic(PLAY, 0);
		else if (FlxG.sound.music != null) FlxG.sound.music.fadeIn(0.5, FlxG.sound.music.volume, LOUD);
	}

	/** Las dos en su tarima y Buggy a la vista. */
	function everyone()
	{
		stage.her.cx = ShowStage.HER_X;
		stage.her.feet = 176;
		stage.raymond.visible = true;
		stage.buggy.visible = true;
		stage.pose('s1');
		stage.light('blue', ['left', 'right']);
	}

	/** La primera vez: se encienden los focos y MariSAD presenta la funcion. */
	function intro()
	{
		stage.her.cx = 220;
		stage.her.feet = ShowStage.FLOOR;
		stage.her.look('lift');
		lift = LIFT;
		delay(0.9, function()
		{
			sound('raymond/snd_noise');
			stage.light('yellow', ['centre']);
			playMusic(BEFORE, 1);
			tween(stage.dark, {alpha: 0}, 0.5);
			delay(0.9, function()
			{
				sound('raymond/snd_noise');
				stage.light('yellow', ['centre', 'left']);
				stage.crowd.cheer(1.6);
				sound('raymond/show/clap', 0.6);
			});
			delay(2.4, () -> say(['open'], raymondIn));
		});
	}

	/** Raymond, de golpe; MariSAD sube con ella. */
	function raymondIn()
	{
		canPause = true;
		sound('platform/appear');
		stage.raymond.visible = true;
		stage.light('purple', ['centre', 'left', 'right']);
		stage.bf.look('bf_oh');
		delay(0.5, () -> say(['raymond_in'], function()
		{
			stage.her.look('fall');
			stage.her.flipX = false;
			stage.her.hop(26);
			sound('platform/smw_jump', 0.6);
			tweens.num(ShowStage.FLOOR, 176, 0.32, null, value -> stage.her.feet = value);
			tween(stage.her, {cx: ShowStage.HER_X}, 0.42, {onComplete: function(_)
			{
				stage.her.flipX = true;
				stage.her.look('front');
				stage.light('purple', ['left', 'right']);
				delay(0.4, buggyIn);
			}});
		}));
	}

	/** Se ilumina el otro extremo de la cuerda. */
	function buggyIn()
	{
		sound('raymond/snd_noise');
		sound('star-gamble/laugh', 0.8);
		stage.buggy.visible = true;
		stage.buggy.color = FlxColor.BLACK;
		stage.pose('s1');
		FlxG.camera.flash(ClientPrefs.data.flashing ? 0x88B048FF : 0x22B048FF, 0.5);
		tweens.num(0, 1, 0.9, null, value -> stage.buggy.color = FlxColor.interpolate(FlxColor.BLACK, FlxColor.WHITE, value));
		var known:Bool = FlxG.save.data.starGambleSeen == true;
		var both:Bool = backend.platform.PlatformLevels.beaten('uprising');
		delay(1.1, () -> say([known ? 'buggy_known' : 'buggy_new', 'cup', 'why', both ? 'race_both' : 'race_one', 'why_after', 'rules'], () -> challenge(0)));
	}

	/** Las demas veces: ya estan todos, y al grano. */
	function again()
	{
		everyone();
		lift = LIFT;
		delay(0.8, function()
		{
			sound('raymond/snd_noise');
			playMusic(BEFORE, 1);
			tween(stage.dark, {alpha: 0}, 0.4);
			stage.crowd.cheer(1.2);
			sound('raymond/show/clap', 0.5);
			canPause = true;
			delay(1.4, () -> say([tries < 3 ? 'second' : 'again', 'rules_again'], () -> challenge(0)));
		});
	}

	// ------------------------------------------------------------------ lo que dicen

	var queue:Array<ShowLine> = [];
	var then:Void->Void;
	var cool:Float = 0;
	var waited:Float = 0;

	function say(keys:Array<String>, then:Void->Void)
	{
		queue = [];
		for (key in keys) queue = queue.concat(DrawingShow.lines(key));
		this.then = then;
		next();
	}

	function next()
	{
		if (queue.length < 1)
		{
			mode = WAIT;
			talk.visible = false;
			var go:Void->Void = then;
			then = null;
			if (go != null) go();
			return;
		}
		var line:ShowLine = queue.shift();
		var hers:Bool = line.who == 'marisad';
		talk.setName(hers ? PlatformRace.NAME : 'Raymond', hers ? PlatformRace.COLOR : RaymondDialogue.NAME_COLOR);
		talk.samples = hers ? PlatformRace.VOICE : null;
		talk.say(line.text, line.tone);
		if (line.pose != '')
		{
			if (hers)
			{
				stage.her.look(line.pose);
				if (['wave', 'lift'].contains(line.pose)) stage.her.hop(7);
			}
			else stage.raymond.look('raymond_${line.pose}');
		}
		cool = 0.12;
		waited = 0;
		mode = TALK;
	}

	function updateTalk(elapsed:Float)
	{
		cool -= elapsed;
		#if debug
		if (auto && talk.finished) waited += elapsed;
		if (waited > (fast ? 0.15 : 1.1))
		{
			next();
			return;
		}
		#end
		if (!controls.ACCEPT || cool > 0) return;
		if (!talk.finished) talk.finish();
		else next();
	}

	// ------------------------------------------------------------------ los dibujos

	/** La vista baja, entra el marcador y cae la hoja `i`. */
	function challenge(i:Int)
	{
		canPause = true;
		playShow();
		stage.her.look('front');
		stage.raymond.look('raymond_front');
		tweens.num(lift, 0, 0.45, {ease: FlxEase.quadInOut}, value -> lift = value);
		hud.visible = true;
		hud.page(i);
		stage.crowd.dim(0.8);
		stage.crowd.calm = true;
		tween(stage.dark, {alpha: 0.24}, 0.4);
		delay(0.5, () -> drop(i));
	}

	function drop(i:Int)
	{
		current = i;
		stage.light(ACT_LIGHTS[pages[i].act], ['left', 'right']);
		stage.pose('s1');
		stage.bf.look('bf_hiiya');
		stage.her.look('point');
		stage.raymond.look('raymond_idle');
		hud.page(i);
		sheet.load(pages[i].name);
		sheet.title.text = 'TRACE THE RED LINES';
		if (i + 1 < pages.length) sheet.preload(pages[i + 1].name);
		var paper:FlxSprite = sheet.paper;
		paper.setPosition(SHEET_X, -paper.height - 40);
		paper.angle = -9;
		sheet.place();
		tween(paper, {y: SHEET_Y, angle: 0}, DROP + 0.15, {ease: FlxEase.bounceOut});
		sound('sketch/page', 0.7);
		sheet.takeMouse();
		spent = -DROP; // el tiempo cuenta con la hoja ya en su sitio
		mode = DRAW;
	}

	function updateSheet(elapsed:Float)
	{
		spent += elapsed;
		sheet.place();
		var whole:Float = pages[current].seconds * (sheet.padMode || controls.controllerMode ? padTime : 1);
		var left:Float = whole - Math.max(0, spent);
		sheet.time(left, whole);
		var bot:Bool = #if debug auto #else false #end;
		if (!bot) sheet.draw(elapsed);
		#if debug
		var part:Float = fails.contains('all') || fails.contains('${current + 1}') ? 55 : 100;
		for (one in fails) if (one.startsWith('${current + 1}:')) part = Std.parseFloat(one.split(':')[1]);
		var end:Float = sheet.botTotal * part / 100;
		if (bot && spent > 0.2) sheet.follow(elapsed, sheet.botTotal / (fast ? 1 : whole * 0.75), end);
		#end
		sheet.after(elapsed, bot);
		if (left <= 0 || !bot && sheet.handed() #if debug || bot && sheet.botAt >= end #end) submit();
	}

	function submit()
	{
		mode = WAIT;
		sheet.finish();
		var got:Float = Math.round(sheet.score() * 100) / 100;
		var tier:Int = 0;
		while (tier < tiers.length - 1 && got < tiers[tier][0]) tier++;
		var loss:Int = tiers[tier][1];
		#if debug trace('TEATRO ${current + 1} ${pages[current].name}: $got%, quita $loss, ${Math.round(Math.max(0, spent) * 10) / 10} de ${pages[current].seconds} s, estrellas ${stars - loss}'); #end
		hud.grade(current, got, tier, sheet.remark(got));
		tween(sheet.paper, {y: FlxG.height + 60, angle: 14}, 0.7, {ease: FlxEase.quadIn, startDelay: 0.45, onUpdate: _ -> sheet.place(), onComplete: _ -> sheet.hide()});
		if (loss > 0 && stars <= loss) endMusic(2); // sin estrellas: la musica se para mientras Buggy bebe, y el remate es su risa
		else if (current + 1 >= pages.length) endMusic(0);
		if (loss < 1) passed();
		else failed(loss);
	}

	function passed()
	{
		sound('sketch/great', 0.7);
		stage.light('green');
		stage.crowd.cheer(1.1);
		sound('raymond/show/clap', 0.35);
		stage.bf.look('bf_victory');
		stage.bf.hop(4, 2);
		stage.her.look('fall');
		stage.raymond.look('raymond_back');
		if (FlxG.random.bool(30)) quip('quip_good');
		delay(1.25, advance);
	}

	/** Le quita `loss` estrellas: Buggy se bebe una por cada cinco. */
	function failed(loss:Int)
	{
		sound(loss <= LITTLE ? 'sketch/good' : 'sketch/bad', 0.7);
		stage.light('pink');
		stage.crowd.cheer(0.9);
		stage.bf.look('bf_oh');
		stage.her.look('gasp');
		if (loss > LITTLE) stage.her.hop(6, 2);
		stage.raymond.look('raymond_front');
		hud.lose(loss);
		var before:Int = stars;
		stars = Std.int(Math.max(0, stars - loss));
		var all:Int = Std.int(Math.max(1, loss / SIP)), sips:Int = 0;
		stage.drain(all, function()
		{
			sips++;
			shownStars = Math.max(stars, before - (before - stars) * sips / all);
			hud.stars(Math.ceil(shownStars));
			sound('raymond/show/gulp', 0.5, 0.9 + sips * 0.04);
		}, function()
		{
			hud.stars(stars);
			if (stars > 0)
			{
				laugh();
				delay(1.1, advance);
				return;
			}
			cue(HIT, function()
			{
				laugh();
				delay(1.6, lose);
			});
		});
		if (stars < 1) return;
		var worst:Int = tiers[tiers.length - 1][1];
		if (stars <= worst && before > worst) quip('quip_last'); // la hoja siguiente ya puede ser la ultima
		else if (loss > LITTLE && FlxG.random.bool(60)) quip('quip_bad');
	}

	/** Buggy se rie cada vez que se bebe algo: la risa de Star Gamble. */
	function laugh()
	{
		sound('star-gamble/laugh', 0.8);
		tweens.num(0, 1, 0.9, {onComplete: _ -> stage.buggyX = 0}, _ -> stage.buggyX = FlxG.random.int(-1, 1));
	}

	/** Una de esas, encima de quien la dice; no se repite ninguna hasta gastarlas. */
	function quip(key:String)
	{
		var all:Array<ShowLine> = DrawingShow.lines(key);
		var left:Array<ShowLine> = all.filter(line -> !said.contains(line.text));
		if (left.length < 1)
		{
			for (line in all) said.remove(line.text);
			left = all;
		}
		if (left.length < 1) return;
		var line:ShowLine = FlxG.random.getObject(left);
		said.push(line.text);
		var hers:Bool = line.who == 'marisad';
		hud.say(line.text, hers ? stage.her.cx * ZOOM : stage.raymond.cx * ZOOM, hers ? PlatformRace.COLOR : RaymondDialogue.NAME_COLOR);
	}

	/** La siguiente hoja, el acto siguiente o el final. */
	function advance()
	{
		var to:Int = current + 1;
		if (to >= pages.length)
		{
			hud.visible = false;
			raise(win);
			return;
		}
		if (pages[to].act == pages[current].act)
		{
			drop(to);
			return;
		}
		hud.visible = false;
		stage.light(ACT_LIGHTS[pages[to].act]);
		stage.pose('s1');
		stage.bf.look('bf_oh');
		stage.crowd.cheer(1);
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.5, QUIET);
		raise(() -> say(['act_${pages[to].act + 1}'], () -> challenge(to)));
	}

	/** La vista sube para hablar. */
	function raise(then:Void->Void)
	{
		stage.crowd.calm = false;
		tween(stage.dark, {alpha: 0}, 0.4);
		tweens.num(lift, LIFT, 0.45, {ease: FlxEase.quadInOut}, value -> lift = value);
		delay(0.55, then);
	}

	// ------------------------------------------------------------------ perder

	/** Ni una estrella: Buggy se come lo que queda y sale el mismo final que al perder Star Gamble. */
	function lose()
	{
		canPause = false;
		hud.visible = false;
		raise(() -> say(['empty'], function()
		{
			sound('raymond/snd_noise');
			stage.light('pink', []);
			stage.crowd.dim(0.25);
			stage.dark.alpha = 0.45;
			stage.pose('p0', false);
			stage.tie('loose');
			tweens.num(lift, 0, 0.6, {ease: FlxEase.quadInOut}, value -> lift = value); // se le tiene que ver entero
			delay(0.8, function()
			{
				sound('star-gamble/laugh');
				tweens.num(0, 1, 0.9, null, _ -> stage.buggyX = FlxG.random.int(-1, 1));
			});
			delay(2, attack);
		}));
	}

	function attack()
	{
		stage.pose('p2', false);
		stage.tie('');
		sound('raymond/snd_impact');
		if (ClientPrefs.data.flashing) FlxG.camera.flash(0x66FF2020, 0.2);
		tween(stage, {buggyX: 50, buggyY: -5}, 0.16, {ease: FlxEase.quadIn, onComplete: function(_)
		{
			sound('platform/smw_break_block');
			stage.shake = 4;
			tweens.num(0, 1, 0.7, {ease: FlxEase.quadOut}, value -> stage.knock(value));
			tween(stage, {buggyX: 78}, 0.7, {ease: FlxEase.quadOut});
			delay(0.62, function()
			{
				black.alpha = 1;
				stage.shake = 0;
				delay(1.1, function()
				{
					DrawingShow.back();
					backend.RaymondFinale.fromMap = true;
					backend.RaymondFinale.open('ending4');
				});
			});
		}});
	}

	// ------------------------------------------------------------------ ganar

	var trembling:Bool = false;

	/** Demasiado Star Power para Buggy: tiembla hasta que la musica se para, se atraganta y, con el golpe del remate, lo suelta todo y la capsula revienta. */
	function win()
	{
		if (playing != ENDING) endMusic(0);
		stage.light('pink');
		stage.pose('s1');
		stage.shake = 1;
		trembling = true;
		sound('events/rumble', 0.8);
		cue(HUSH, function()
		{
			trembling = false;
			stage.buggyX = 3;
			stage.buggyY = -3;
			stage.pose('s2', false);
			stage.overflow(3);
			stage.shake = 2.5;
			sound('star-gamble/laugh', 0.6, 1.5);
			cue(HIT, function()
			{
				if (ClientPrefs.data.flashing) flash(0.9);
				sound('platform/smw_boom');
				sound('platform/smw_break_block');
				stage.burst();
				stage.light('yellow', ['left', 'right']);
				stage.her.look('burnt');
				stage.raymond.look('raymond_burnt');
				stage.crowd.dim(0.6); // el publico, mas apagado: si no, las dos quemadas se pierden entre tanto color
				stage.crowd.cheer(3.5);
				sound('raymond/show/clap', 0.8);
				tweens.num(2.5, 0, 0.8, null, value -> stage.shake = value);
			});
			cue(HIT + 2.4, () -> say(['win_full', 'win_fridge'], raymondOut));
		});
	}

	function flash(alpha:Float)
	{
		white.alpha = alpha;
		tween(white, {alpha: 0}, 0.6);
	}

	/** Primero se va su dibujo y despues el cuadro. */
	function raymondOut()
	{
		talk.visible = true;
		talk.arrow = false;
		tween(stage.raymond, {alpha: 0}, 0.25);
		delay(0.4, function()
		{
			talk.visible = false;
			talk.arrow = true;
			stage.her.flipX = false;
			delay(0.7, function()
			{
				stage.her.flipX = true;
				say(['win_bye'], herOut);
			});
		});
	}

	/** MariSAD se va corriendo por la derecha y BF, al mapa. */
	function herOut()
	{
		stage.her.flipX = false;
		sound('platform/smw_spinjump', 0.6);
		tweens.num(0, 1, 0.8, {onComplete: function(_)
		{
			stage.her.visible = false;
			tween(black, {alpha: 1}, 0.6, {startDelay: 0.5, onComplete: function(_)
			{
				DrawingShow.won();
				OverworldState.backToOverworld();
			}});
		}}, function(value:Float)
		{
			stage.her.look('run${Std.int(value * 16) % 3}');
			stage.her.cx = ShowStage.HER_X + 130 * value;
		});
	}

	// ------------------------------------------------------------------ lo demas

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		updateCues(elapsed);
		if (trembling) stage.buggyX = FlxG.random.int(-1, 1);
		aim();
		stage.level = 0.9 * shownStars / firstStars;
		var pause:Bool = mode == DRAW ? controls.PAUSE && !(sheet.padMode && controls.ACCEPT) : controls.BACK;
		if (canPause && pause)
		{
			openPause();
			return;
		}
		switch (mode)
		{
			case TALK: updateTalk(elapsed);
			case DRAW: updateSheet(elapsed);
			default:
		}
	}

	function openPause()
	{
		persistentUpdate = false;
		persistentDraw = true;
		sheet.pause(true);
		if (FlxG.sound.music != null) FlxG.sound.music.pause();
		openSubState(new substates.ShowPauseSubState(function()
		{
			sheet.pause(false);
			if (FlxG.sound.music != null) FlxG.sound.music.resume();
		}, function()
		{
			DrawingShow.back();
			OverworldState.backToOverworld();
		}));
	}

	function delay(seconds:Float, then:Void->Void)
		new FlxTimer(timers).start(seconds, _ -> then());

	inline function tween(target:Dynamic, values:Dynamic, seconds:Float, ?options:flixel.tweens.TweenOptions)
		tweens.tween(target, values, seconds, options);

	function sound(name:String, volume:Float = 1, pitch:Float = 1)
	{
		var made:FlxSound = FlxG.sound.play(Paths.sound(name), volume);
		if (made != null) made.pitch = pitch;
	}

	override function destroy()
	{
		sheet.destroy();
		super.destroy();
	}
}
