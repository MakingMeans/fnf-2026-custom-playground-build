package states;

import backend.Raymond;
import backend.RaymondCastles;
import backend.Souls;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.util.FlxTimer;
import lime.ui.KeyCode;
import lime.ui.KeyModifier;
import objects.RaymondDialogue;
import objects.RaymondFace;
import objects.UndertaleUI;
import openfl.display.BitmapData;
import openfl.display.BlendMode;

/** Que se puede hacer ahora mismo. */
private enum abstract RaymondMode(Int)
{
	var WAIT = 0; // nada: algo se mueve solo
	var TALK = 1; // habla: ENTER acaba la frase o pasa a la siguiente
	var NAME = 2; // escribiendo el nombre
	var OPTIONS = 3; // eligiendo entre dos
	var CARD = 4; // escribiendo la key card
}

/**
 * Las escenas de Raymond (24/12/2026): la primera sesion entera menos Killbind, y las visitas de antes de la intro. Sale en el fondo de la
 * tienda de Gaster, y sus frases son las de data/raymond/script.json. Escenas:
 *   'start'   la primera vez: a oscuras, se presenta, pregunta el nombre, pide la key card y propone la apuesta (TR-BK)
 *   'closed'  se cerro el juego a medias: lo dice y sigue donde iba (`Raymond.phase`)
 *   'won'     ganada la primera cancion: la felicita (con algo mas si no fallo ninguna), niega lo del tajo, hace como que cumple y propone un todo o nada
 *   'lost'    tras el final obligado de Killbind: se rie, el susto, y el juego se cierra y se abre con otro titulo e icono
 *   'after'   ya abierto otra vez: su voz sobre negro; despues, la intro de siempre
 *   'visit'   cada vez que se abre el juego, antes de la intro
 *   'castle'  al superar el castillo final de un mundo: la charla de ese mundo y el txt que deja; despues, el mapa
 *   'iron_blue'  corta a Gaster en el octavo candado: Iron Blue ya es suyo, y echa a BF a W0 (backend/TaskKiller)
 * Ninguna frase pasa sola: todas esperan a ENTER (el usuario, 24/12/2026). Los sonidos de los menus son los de Undertale.
 * No hay salida: solo se puede seguir. Lo que no se ve (partida, archivos, icono), en backend/Raymond. Spec: docs/specs/raymond.md.
 */
class RaymondState extends MusicBeatState
{
	static inline final BOX_X:Int = 90;
	static inline final BOX_Y:Int = 500;
	static inline final BOX_W:Int = 1100;
	static inline final BOX_H:Int = 196;
	/** La fila de abajo del cuadro: opciones y lo que se escribe. */
	static inline final ROW_Y:Int = BOX_Y + 132;
	/** El cuadro de la key card, encima del dialogo. */
	static inline final CARD_X:Int = 190;
	static inline final CARD_Y:Int = 344;
	static inline final CARD_W:Int = 900;

	static inline final HER_Y:Float = 8;
	static inline final VISIT_Y:Float = -4;
	static inline final RED:FlxColor = 0xFFFF4848;
	static inline final GREEN:FlxColor = 0xFF6EF082;

	/** La musica de cada momento y su velocidad (la eligio el usuario, 24/12/2026; tools/story_music.py). En lo demas, el tema de la tienda de Gaster. */
	static final MUSIC:Map<String, Float> = [
		'keycard' => 0.85, 'bet' => 1, 'curse' => 1, 'castle_mid' => 0.8, 'castle_late' => 0.8, 'after' => 1, 'seventh' => 1, 'code' => 0.8, 'before_song' => 1, 'good_end' => 1, 'fall' => 1,
		'after_reality' => 0.9, 'after_unbeatable' => 0.85
	];
	/** Desde que encuentro suena cada una en las charlas de los castillos. */
	static inline final MID_CHAT:Int = 5;
	static inline final LATE_CHAT:Int = 10;

	static inline final NAME_MAX:Int = 12;
	static inline final KEY_MAX:Int = 16;

	var scene:String;
	var mode:RaymondMode = WAIT;
	/** Un momento sin hacer caso al teclado al cambiar de cosa: la misma pulsacion no vale para dos. */
	var cool:Float = 0;
	var time:Float = 0;

	var bg:FlxSprite;
	var light:FlxSprite;
	var words:FlxTypedGroup<FlxText>;
	var her:FlxSprite;
	var dark:FlxSprite;
	var dialogue:RaymondDialogue;
	/** Sin cuadro, en medio de lo negro. */
	var voice:RaymondDialogue;
	/** Lo que hay encima de todo: el susto. */
	var top:FlxTypedGroup<FlxSprite>;

	var herX:Float = 640;
	var herY:Float = HER_Y;
	var laughing:Bool = false;
	var wordTimer:Float = 0;
	var laugh:FlxSound;

	public function new(scene:String)
	{
		super();
		this.scene = scene;
	}

	override function create()
	{
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		super.create();
		FlxG.camera.bgColor = FlxColor.BLACK;
		FlxG.mouse.visible = false;
		FlxG.autoPause = false; // se va al navegador y ella sigue aqui
		persistentUpdate = true;
		#if DISCORD_ALLOWED
		DiscordClient.changePresence('???', null);
		#end

		bg = new FlxSprite().loadGraphic(Paths.image('gaster_shop/background_gaster'));
		bg.screenCenter();
		add(bg);
		light = new FlxSprite(284, -100).loadGraphic(Paths.image('gaster_shop/light'));
		light.alpha = 0.75;
		light.blend = BlendMode.ADD;
		add(light);
		add(words = new FlxTypedGroup<FlxText>());
		add(her = new FlxSprite());
		her.antialiasing = ClientPrefs.data.antialiasing;
		for (face in RaymondFace.FACE_X.keys()) Paths.image('raymond/$face'); // todas cargadas: que no se pare al cambiar de cara
		setFace('neutral');
		her.visible = false;

		dark = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		dark.scale.set(FlxG.width, FlxG.height);
		dark.updateHitbox();
		add(dark);

		var box:Array<Int> = boxFrame();
		add(dialogue = new RaymondDialogue(BOX_X, box[0], BOX_W, box[1]));
		dialogue.visible = false;
		add(voice = new RaymondDialogue(90, 280, 1100, 160, false));
		voice.visible = false;
		add(top = new FlxTypedGroup<FlxSprite>());

		FlxG.stage.window.onTextInput.add(onTextInput);
		FlxG.stage.window.onKeyDown.add(onKeyDown);
		prevTextInput = FlxG.stage.window.textInputEnabled;
		FlxG.signals.focusLost.add(onLost);
		FlxG.signals.focusGained.add(onGained);

		start();
	}

	/** Donde va el cuadro y lo que mide de alto. */
	function boxFrame():Array<Int>
		return scene == 'visit' ? [440, 150] : [BOX_Y, BOX_H];

	/** Cada escena, desde su principio. Las que no estan en la lista de arriba son atajos para las pruebas (-raymond). */
	function start()
	{
		switch (scene)
		{
			case 'visit': visit();
			case 'after': after(2.6);
			case 'lost': lost();
			case 'won': lightsOn(won);
			case 'closed': lightsOn(comeBack);
			case 'castle': lightsOn(castle);
			case 'iron_blue': lightsOn(ironBlue);
			#if debug
			case 'name': lightsOn(askName);
			case 'pc': lightsOn(knowsPC);
			case 'shop': lightsOn(needKeyCard);
			case 'menu': lightsOn(menu.bind('menu'));
			case 'card': lightsOn(enterCard);
			case 'laugh': lightsOn(laughAtYou);
			case 'bet': lightsOn(bet);
			case 'choice': lightsOn(choice.bind('accept', 'no_choice'));
			case 'leave': lightsOn(leaveToSong);
			case 'scroll': lightsOn(askScroll.bind('scroll'));
			case 'map': // como si se acabara de ganar el castillo final de -raymond-world: la charla y, despues, el mapa
				OverworldState.curWorld = RaymondCastles.pending;
				var file:backend.OverworldData.OverworldFile = backend.OverworldData.loadCached(OverworldState.curWorld);
				OverworldState.lastLevelNode = Lambda.find(file.nodes, node -> backend.OverworldData.danmakuStar(node) != null).id;
				OverworldState.fromOverworld = true;
				OverworldState.completeCurrentNode(3, 0.9);
				RaymondCastles.backToMap();
			case 'scare': scare();
			case 'end': // el final de su cancion: TR-BK con -raymond-phase 4; si no, Killbind, justo antes del final obligado
				if (Raymond.phase != Raymond.SONG) Raymond.phase = Raymond.LAST_SONG;
				prepareSong();
				PlayState.startOnTime = Raymond.phase == Raymond.SONG ? 118000 : 94000;
				playSong();
			#end
			default:
				after4();
		}
	}

	// ------------------------------------------------------------------ el dialogo

	var queue:Array<RaymondLine> = [];
	var then:Void->Void;
	/** Al acabar de escribirse la ultima frase se sigue solo, sin ENTER (salen las opciones o el cuadro donde escribir). */
	var hold:Bool = false;
	/** El cuadro o la voz sobre negro. */
	var speaker:RaymondDialogue;

	function play(lines:Array<RaymondLine>, then:Void->Void, hold:Bool = false, ?speaker:RaymondDialogue)
	{
		queue = lines.copy();
		this.then = then;
		this.hold = hold;
		this.speaker = speaker != null ? speaker : dialogue;
		next();
	}

	function say(name:String, then:Void->Void, hold:Bool = false)
		play(Raymond.lines(name), then, hold);

	function next()
	{
		if (queue.length < 1)
		{
			var go:Void->Void = then;
			then = null;
			mode = WAIT;
			if (go != null) go();
			return;
		}
		var line:RaymondLine = queue.shift();
		setFace(line.face);
		speaker.arrow = !(hold && queue.length < 1);
		speaker.say(Raymond.fill(line.text), line.tone);
		act(line.act);
		mode = TALK;
	}

	/** Lo que pasa al empezar una frase (el cuarto dato de script.json). */
	function act(name:String)
	{
		switch (name)
		{
			case 'known':
				dialogue.setName('Raymond');
				sound('bell');
			case 'folder': Raymond.leaveCard();
			case 'laugh_on': setLaughing(true);
			case 'laugh_off': setLaughing(false);
			case 'stakes': openStakes('THE STAKES');
			case 'stake_card': addStake('card', '1x CREDIT CARD', 'yours, obviously');
			case 'stake_ram': addStake('ram', 'ALL ${Raymond.ram().toUpperCase()}${Raymond.ram() == 'your' ? '' : ' GB OF'} RAM', 'to mine crypto');
			case 'stake_soul': addStake('soul', '1x SOUL', 'almost forgot');
			case 'double':
				openStakes('DOUBLE OR NOTHING');
				theme('bet'); // ya no es tan amable
			case 'stake_win': addStake('door', 'I LEAVE YOUR PC', 'forever. I promise.');
			case 'stake_lose': addStake('soul', 'I KEEP IT ALL', 'card, RAM and soul');
			case 'stakes_off': closeStakes();
			case 'open_shop': Raymond.openShop();
			case 'desktop': backend.Mischief.fillDesktop();
			case 'close_box': // cierra ella la ventana de los candados
				backend.OfferingBox.close();
				sound('impact');
			case 'soul_red': showSoul();
			case 'soul_six': showSix();
			case 'souls_off': hideSouls();
			case 'note': // la charla de un castillo: el txt que deja en su carpeta
				RaymondCastles.leaveNote();
				sound('bell');
			case 'cast': RaymondCastles.casting = true;
			case 'curse': showCurse(RaymondCastles.curse);
			case 'curse_off': closeStakes();
			case 'snatch': // el septimo encuentro: alarga la mano y se queda con la carta
				sound('impact');
				FlxTween.num(herX, 640, 0.15, value -> herX = value);
				if (ClientPrefs.data.flashing) FlxG.camera.shake(0.012, 0.35);
			default:
		}
	}

	function setFace(face:String)
	{
		if (face == null || face == '') return;
		her.loadGraphic(Paths.image('raymond/$face'));
		faceX = RaymondFace.faceX(face);
		var low:Array<Float> = scene == 'visit' ? null : RaymondFace.LOW.get(face);
		faceSize = low != null ? low[0] : 1;
		faceY = low != null ? low[1] : 0;
		faceY += RaymondFace.drop(face, (scene == 'visit' ? VISIT_Y : HER_Y) + faceY, faceSize, boxFrame()[0]); // el cuadro le tapa el corte
	}

	var faceX:Float = 0;
	var faceY:Float = 0;
	var faceSize:Float = 1;
	/** Lo que crece al reirse. */
	var swell:Float = 1;

	// ------------------------------------------------------------------ lo que se mueve

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		time += elapsed;
		cool -= elapsed;

		// respira; riendose, rebota
		var bounce:Float = laughing ? Math.abs(Math.sin(time * 11)) * 16 : Math.sin(time * 1.6) * 2;
		her.setPosition(herX - faceX, herY + faceY - bounce);
		swell = FlxMath.lerp(swell, laughing ? 1.12 : 1, Math.min(1, elapsed * 9));
		her.origin.set(faceX, 0);
		her.scale.set(swell * faceSize, swell * faceSize);
		updateWords(elapsed);
		updateChips(elapsed);
		updateSouls();
		for (i => part in heartParts)
		{
			part.velocity.y += 900 * elapsed;
			part.angle += (i == 0 ? -170 : 170) * elapsed;
		}

		watchBox();
		switch (mode)
		{
			case TALK: updateTalk(elapsed);
			case OPTIONS: updateOptions(elapsed);
			case NAME | CARD: updateField(elapsed);
			default:
		}
	}

	function updateTalk(elapsed:Float)
	{
		if (hold && queue.length < 1)
		{
			if (controls.ACCEPT && cool <= 0) speaker.finish();
			if (!speaker.finished) return;
			cool = 0.15;
			next();
			return;
		}
		if (!controls.ACCEPT || cool > 0) return;
		if (!speaker.finished) speaker.finish();
		else next();
	}

	/** Se enciende el fondo de Gaster con su luz y, despues, sale ella. */
	function lightsOn(then:Void->Void)
	{
		sound('noise');
		openMusic();
		FlxTween.tween(dark, {alpha: 0}, 1.4, {onComplete: function(_)
		{
			dark.visible = false;
			her.visible = true;
			her.alpha = 0;
			herY = HER_Y + 40;
			FlxTween.tween(her, {alpha: 1}, 0.7);
			FlxTween.num(HER_Y + 40, HER_Y, 0.7, {ease: FlxEase.quadOut, onComplete: function(_)
			{
				dialogue.visible = true;
				then();
			}}, value -> herY = value);
		}});
	}

	/** Con lo que se enciende la luz: en las charlas de los castillos, cada vez mas seria. */
	function openMusic()
	{
		if (scene == 'castle' && RaymondCastles.number() >= LATE_CHAT) theme('castle_late');
		else if (scene == 'castle' && RaymondCastles.number() >= MID_CHAT) theme('castle_mid');
		else playMusic(0.9);
	}

	/** Uno de los temas de MUSIC. */
	function theme(name:String)
		playMusic(MUSIC.get(name), 'raymond/$name');

	/** La musica de la tienda de Gaster, algo mas lenta, u otra. */
	function playMusic(pitch:Float, key:String = 'gaster_shop')
	{
		FlxG.sound.playMusic(Paths.music(key), 0);
		FlxG.sound.music.pitch = pitch;
		FlxG.sound.music.fadeIn(1.5, 0, 0.4);
	}

	function stopMusic(fade:Float)
	{
		var music:FlxSound = FlxG.sound.music;
		if (music != null && music.playing) music.fadeOut(fade, 0, _ -> music.stop());
	}

	/**
	 * Siempre que se va: primero ella, que se borra en un momento, y casi detras su cuadro (el usuario, 27 y 28/12/2026: ella no de golpe, y el cuadro
	 * enseguida). `fade`: lo que tarda en borrarse ella.
	 */
	function vanish(?then:Void->Void, fade:Float = HER_FADE)
	{
		FlxTween.cancelTweensOf(her, ['alpha']);
		FlxTween.tween(her, {alpha: 0}, fade, {onComplete: function(_)
		{
			her.visible = false;
			her.alpha = 1;
		}});
		dialogue.arrow = false;
		delay(fade + BOX_STAYS - HER_FADE, function()
		{
			dialogue.visible = voice.visible = false;
			dialogue.arrow = true;
			if (then != null) then();
		});
	}
	static inline final HER_FADE:Float = 0.25;
	/** Desde que empieza a irse hasta que se quita el cuadro. */
	static inline final BOX_STAYS:Float = 0.35;

	/** Se apaga la luz a la vez que ella se borra: de golpe, no se la veia irse. */
	function lightsOff()
	{
		if (!dark.visible) dark.alpha = 0;
		dark.visible = true;
		FlxTween.cancelTweensOf(dark, ['alpha']);
		FlxTween.tween(dark, {alpha: 1}, HER_FADE);
	}

	inline function delay(seconds:Float, then:Void->Void)
		new FlxTimer().start(seconds, _ -> then());

	/** Los de los menus de Undertale: `squeak` al moverse, `select` al elegir, `noise` (un interruptor) para la luz y lo que no vale... */
	inline function sound(name:String)
		FlxG.sound.play(Paths.sound('raymond/snd_$name'), 0.75);

	// ------------------------------------------------------------------ 0 y 1: la primera vez

	/** Negro y silencio; a los cuatro segundos, una sola linea. */
	function after4()
	{
		stopMusic(0.1);
		delay(4, function()
		{
			play(Raymond.lines('start'), function()
			{
				voice.empty();
				Raymond.phase = Raymond.MET;
				dialogue.setName('???');
				var before:Bool = backend.PlayerActs.metBefore(); // una partida nueva, y su carpeta sigue ahi
				var hello:Array<RaymondLine> = before ? backend.PlayerActs.lines('intro_before').concat(Raymond.lines('intro').slice(5)) : Raymond.lines('intro');
				delay(0.8, lightsOn.bind(play.bind(hello, askName)));
			}, false, voice);
		});
	}

	/** Se cerro el juego a medias: lo dice y sigue por donde iba. */
	function comeBack()
	{
		var banned:String = FlxG.save.data.raymondBanned;
		if (Raymond.phase <= Raymond.MET && banned != null)
		{
			FlxG.save.data.raymondBanned = null;
			FlxG.save.flush();
			play(Raymond.lines('banned_$banned').concat(Raymond.lines('banned_again')), typeName, true);
			return;
		}
		play(backend.PlayerActs.closedLines('closed'), switch (Raymond.phase)
		{
			case Raymond.SHOP: function()
				{
					theme('keycard');
					Raymond.leaveCard();
					menu('menu');
				}
			case Raymond.BET: bet;
			case Raymond.WON: won;
			case Raymond.SONG | Raymond.LAST_SONG: leaveToSong;
			// quiza no llego a presentarse
			default: () -> play(Raymond.lines('intro').filter(line -> line.act == 'known'), askName);
		});
	}

	// ------------------------------------------------------------------ 2 y 3: el nombre

	function askName()
		say('ask', typeName, true);

	/** Lo que se puede escribir en un nombre: letras (tambien con acento), numeros, espacio y ._'- */
	static function isNameChar(char:String):Bool
	{
		var code:Int = char.charCodeAt(0);
		return code >= 0xC0 && code <= 0xFF || ~/[A-Za-z0-9 ._'\-]/.match(char);
	}

	function typeName()
	{
		Raymond.phase = Raymond.MET;
		openField(BOX_X + 290, ROW_Y - 6, 470, 8, 'YOUR NAME', BOX_X + 72);
		mode = NAME;
	}

	function submitName()
	{
		var name:String = value.trim();
		if (name == '')
		{
			sound('noise');
			shake = 0.35;
			return;
		}
		if (name == name.toLowerCase()) name = name.charAt(0).toUpperCase() + name.substr(1);

		var banned:String = Raymond.banned(name);
		if (banned != null)
		{
			// se cierra en el acto, sin guardar el nombre
			FlxG.save.data.raymondBanned = banned;
			FlxG.save.flush();
			backend.PlayerActs.leaving();
			if (!Main.isTestRun()) Sys.exit(0);
			trace('RAYMOND: aqui se cierra el juego ($banned)');
			closeField();
			comeBack();
			return;
		}

		sound('select');
		Raymond.player = name;
		closeField();
		say('sure', () -> showOptions(['Yes', 'No'], [BOX_X + 320, BOX_X + 660], function(pick:Int)
		{
			if (pick == 0)
			{
				sound('select');
				knowsPC();
			}
			else
			{
				sound('squeak');
				say('liar', typeName, true);
			}
		}), true);
	}

	// ------------------------------------------------------------------ 4: el nombre del ordenador

	function knowsPC()
	{
		if (Raymond.pcName() == '' ) needKeyCard(); // una cuenta sin nombre: no hay nada que decir
		else say(Raymond.isPCName(Raymond.player) ? 'same_name' : 'other_name', needKeyCard);
	}

	// ------------------------------------------------------------------ 5 a 8: la key card

	/** Segundos sin hacer nada en el menu, frases ya dichas por eso y veces que ha abierto la tienda. */
	var idle:Float = 0;
	var nagged:Int = 0;
	var shopOpened:Int = 0;

	function needKeyCard()
	{
		Raymond.phase = Raymond.SHOP;
		theme('keycard');
		say('keycard', menu.bind('menu'));
	}

	/** Solo dos cosas: meter la key card o abrir la tienda. `line` es lo que dice mientras. */
	function menu(line:String, row:Int = 0)
	{
		idle = 0;
		say(line, function()
		{
			showOptions(['ENTER KEY CARD', 'OPEN THE SHOP'], [BOX_X + 150, BOX_X + 640], function(pick:Int)
			{
				sound('select');
				if (pick == 0) enterCard();
				else
				{
					Raymond.leaveCard(); // por si ha borrado la carpeta
					Raymond.openShop();
					menu(++shopOpened == 3 ? 'shop_again' : 'menu', 1);
				}
			}, row);
		}, true);
	}

	/** Lo que suelta por no hacer nada, a los 20 y a los 45 segundos. */
	function nag()
	{
		var lines:Array<RaymondLine> = Raymond.lines('menu_wait');
		if (nagged >= lines.length || idle < (nagged == 0 ? 20 : 45)) return;
		remark(lines[nagged++]);
	}

	/** Dice algo sin dejar de hacer lo que se estaba haciendo. */
	function remark(line:RaymondLine)
	{
		setFace(line.face);
		dialogue.arrow = false;
		dialogue.say(Raymond.fill(line.text), line.tone);
	}

	var cardBox:FlxSprite;
	var status:FlxText;
	/** La que se acaba de rechazar sigue a la vista, en rojo, hasta que se escribe otra cosa. */
	var rejected:Bool = false;

	function enterCard()
	{
		if (dialogue.finished == false || mode == WAIT) dialogue.arrow = false;
		add(cardBox = UndertaleUI.box(CARD_X, CARD_Y, CARD_W, 92));
		openField(CARD_X + 200, CARD_Y + 20, 500, 3, 'KEY CARD', CARD_X + 28);
		add(status = UndertaleUI.text(CARD_X, CARD_Y + 28, CARD_W - 28, '', RED, RIGHT));
		rejected = false;
		mode = CARD;
	}

	function leaveCard()
	{
		closeField();
		for (spr in [cardBox, status]) if (spr != null) remove(spr, true).destroy();
		cardBox = null;
		status = null;
	}

	function submitCard()
	{
		if (rejected || value == '')
		{
			if (value == '') sound('noise');
			return;
		}
		if (!Raymond.isKeyCard(value))
		{
			var wrong:Int = Raymond.count('raymondWrong');
			var lines:Array<RaymondLine> = Raymond.lines('wrong');
			FlxG.sound.play(Paths.sound('dustin/undertale/snd_hurt1'), 0.8);
			status.text = 'INVALID';
			fieldText.color = RED;
			shake = 0.35;
			rejected = true;
			remark(lines[(wrong - 1) % lines.length]);
			return;
		}
		Raymond.phase = Raymond.BET;
		backend.OfferingBox.close(); // la key card buena: su programa ya no hace falta (el usuario, 26/12/2026)
		sound('power');
		status.text = 'VALID';
		status.color = fieldText.color = GREEN;
		caret.visible = false;
		mode = WAIT;
		say('valid', nothing);
	}

	// ------------------------------------------------------------------ 9 y 10: no hay nada, y se rie

	/** La musica se para y no pasa nada durante cuatro segundos. */
	function nothing()
	{
		stopMusic(0.6);
		dialogue.empty();
		delay(4, () -> say('nothing', function()
		{
			leaveCard();
			laughAtYou();
		}));
	}

	function laughAtYou()
	{
		stopMusic(0.1);
		say('laugh', bet);
	}

	function setLaughing(on:Bool)
	{
		laughing = on;
		wordTimer = 0;
	}

	/** Las risas que salen escritas alrededor. A oscuras, por toda la pantalla y de mas colores. */
	function updateWords(elapsed:Float)
	{
		words.forEachAlive(function(word:FlxText)
		{
			word.alpha = Math.max(0.01, word.alpha - elapsed * (dark.visible ? 0.45 : 0.65));
			word.y -= elapsed * 26;
			if (word.alpha <= 0.02) word.kill();
		});
		if (!laughing) return;
		wordTimer -= elapsed;
		if (wordTimer > 0) return;
		wordTimer = FlxG.random.float(0.14, 0.3);

		var word:FlxText = words.recycle(FlxText, () -> UndertaleUI.text(0, 0, 0, '', FlxColor.WHITE, LEFT, 32));
		word.size = FlxG.random.getObject([32, 48, 64]);
		word.text = FlxG.random.getObject(dark.visible ? ['AHAHA', 'HAHAHA', 'HA', 'AHAHAHA', 'PFFT', 'BAKA~'] : ['AHAHA', 'HA', 'HAHA', 'PFFT']);
		word.color = word.text == 'BAKA~' ? 0xFFFF7890 : FlxG.random.bool(70) ? RaymondDialogue.NAME_COLOR : 0xFFEFE6FF;
		word.alpha = FlxG.random.float(0.55, 0.95);
		word.angle = FlxG.random.float(-16, 16);
		if (dark.visible) word.setPosition(FlxG.random.float(80, 1200 - word.width), FlxG.random.float(70, 400));
		else word.setPosition(FlxG.random.bool() ? FlxG.random.float(20, 330 - word.width * 0.6) : FlxG.random.float(900, 1250 - word.width), FlxG.random.float(60, 400));
	}

	// ------------------------------------------------------------------ 11: la apuesta

	static inline final STAKES_X:Int = 700;
	static inline final STAKES_Y:Int = 56;
	var stakes:Array<FlxSprite> = [];
	var stakeCount:Int = 0;

	function bet()
	{
		theme('bet');
		say('bet', choice.bind('accept', 'no_choice'));
	}

	/**
	 * Ganada la primera: si no fallo ninguna lo lleva peor, hace como que no sabe nada del tajo del final (KillbindStage) hasta que lo admite, y
	 * se pone toda amable para otra apuesta en la que tampoco se elige.
	 */
	function won()
		play(Raymond.lines(Raymond.perfect ? 'won_perfect' : 'won').concat(Raymond.lines('won_slash')).concat(Raymond.lines('won_deal')),
			choice.bind('accept_again', 'no_choice_again'));

	/** Antes de TR-BK: si las flechas suben o bajan. Lo pregunta otra vez hasta que se esta seguro, y se queda en las opciones. */
	function askScroll(line:String)
	{
		say(line, () -> showOptions(['UPSCROLL', 'DOWNSCROLL'], [BOX_X + 190, BOX_X + 620], function(pick:Int)
		{
			sound('select');
			Raymond.scroll = pick == 1 ? 'Downscroll' : 'Upscroll';
			say('scroll_sure', () -> showOptions(['Yes', 'No'], [BOX_X + 320, BOX_X + 660], function(sure:Int)
			{
				sound(sure == 0 ? 'select' : 'squeak');
				if (sure != 0)
				{
					askScroll('scroll_again');
					return;
				}
				ClientPrefs.data.downScroll = pick == 1;
				ClientPrefs.saveSettings();
				say('scroll_done', leaveToSong);
			}), true);
		}, ClientPrefs.data.downScroll ? 1 : 0), true);
	}

	function openStakes(name:String)
	{
		FlxTween.num(herX, 400, 0.5, {ease: FlxEase.quadInOut}, value -> herX = value);
		stakeCount = 0;
		var title:FlxText = UndertaleUI.text(STAKES_X, STAKES_Y + (name.length > 12 ? 30 : 22), 500, name, UndertaleUI.YELLOW, CENTER, name.length > 12 ? 48 : 64);
		var line:FlxSprite = new FlxSprite(STAKES_X + 30, STAKES_Y + 94).makeGraphic(440, 4, FlxColor.WHITE);
		for (spr in [UndertaleUI.box(STAKES_X, STAKES_Y, 500, 380), title, line]) addStakePart(spr);
	}

	function addStake(kind:String, name:String, note:String)
	{
		var y:Float = STAKES_Y + 118 + 82 * stakeCount++;
		addStakePart(UndertaleUI.picture(STAKES_X + 36, y, 'raymond/stake_$kind', 2));
		addStakePart(UndertaleUI.text(STAKES_X + 140, y - 4, 0, name, FlxColor.WHITE, LEFT, 48));
		addStakePart(UndertaleUI.text(STAKES_X + 140, y + 38, 0, note, UndertaleUI.GRAY, LEFT, 32));
		sound('impact');
	}

	function addStakePart(spr:FlxSprite)
	{
		stakes.push(spr);
		insert(members.indexOf(dialogue), spr);
	}

	function closeStakes()
	{
		FlxTween.num(herX, 640, 0.5, {ease: FlxEase.quadInOut}, value -> herX = value);
		for (spr in stakes) remove(spr, true).destroy();
		stakes = [];
	}

	// ------------------------------------------------------------------ 12: YES / NO

	var chips:Array<{spr:FlxSprite, wait:Float}> = [];
	var chipLayer:FlxTypedGroup<FlxSprite>;
	var heartParts:Array<FlxSprite> = [];

	/** Salen YES y NO y, antes de poder moverse, se deshacen. `ask` es la pregunta y `answer`, lo que dice despues. */
	function choice(ask:String, answer:String)
	{
		say(ask, function()
		{
			var yes:FlxText = UndertaleUI.text(BOX_X + 310, BOX_Y + 100, 0, 'YES', UndertaleUI.YELLOW, LEFT, 64);
			var no:FlxText = UndertaleUI.text(BOX_X + 660, BOX_Y + 100, 0, 'NO', FlxColor.WHITE, LEFT, 64);
			var mark:FlxSprite = UndertaleUI.heart(2);
			mark.setPosition(yes.x - 48, yes.y + 20);
			for (spr in [yes, no, mark]) add(spr);
			delay(0.9, function()
			{
				top.add(UndertaleUI.slash(mark.x + 16, mark.y + 16)); // el tajo del cuchillo, sobre el alma
			});
			delay(1.15, function() // el tajo ya la ha cruzado
			{
				FlxG.sound.play(Paths.sound('dustin/undertale/snd_hurt1'), 0.8); // el alma recibe el golpe
				sound('vaporized'); // y las letras se desvanecen como un enemigo de Undertale
				add(chipLayer = new FlxTypedGroup<FlxSprite>());
				dissolve(yes);
				dissolve(no);
				for (i in 0...2)
				{
					var half:FlxSprite = new FlxSprite(mark.x + i * 16, mark.y).loadGraphic(Paths.image('cards/heart'), true, 8, 16);
					half.antialiasing = false;
					half.animation.frameIndex = i;
					half.scale.set(2, 2);
					half.updateHitbox();
					half.velocity.set(i == 0 ? -70 : 70, -160);
					heartParts.push(half);
					add(half);
				}
				remove(mark, true).destroy();
				delay(1.9, function()
				{
					remove(chipLayer, true).destroy();
					chips = [];
					for (half in heartParts) remove(half, true).destroy();
					heartParts = [];
					// la primera vez, ademas, le pregunta como juega
					say(answer, Raymond.phase < Raymond.SONG ? askScroll.bind('scroll') : leaveToSong);
				});
			});
		}, true);
	}

	/** Parte la palabra en trocitos que se van volando, de derecha a izquierda. */
	function dissolve(text:FlxText)
	{
		text.drawFrame(true);
		var pixels:BitmapData = text.pixels;
		for (row in 0...Std.int(pixels.height / 5))
			for (column in 0...Std.int(pixels.width / 5))
			{
				if (pixels.getPixel32(column * 5 + 2, row * 5 + 2) >>> 24 < 128) continue;
				var chip:FlxSprite = new FlxSprite(text.x + column * 5, text.y + row * 5).makeGraphic(5, 5, FlxColor.WHITE);
				chip.color = text.color;
				chips.push({spr: chip, wait: (1 - column * 5 / pixels.width) * 0.7 + FlxG.random.float(0, 0.12)});
				chipLayer.add(chip);
			}
		remove(text, true).destroy();
	}

	function updateChips(elapsed:Float)
	{
		for (chip in chips)
		{
			chip.wait -= elapsed;
			if (chip.wait > 0) continue;
			if (chip.spr.velocity.x == 0) chip.spr.velocity.set(FlxG.random.float(60, 190), FlxG.random.float(-120, -10));
			chip.spr.alpha = Math.max(0, chip.spr.alpha - elapsed * 1.3);
		}
	}

	/** Desaparece sin mas (el usuario, 24/12/2026); a oscuras suena su risa y empieza la cancion que toca. */
	function leaveToSong()
	{
		var last:Bool = Raymond.phase == Raymond.WON || Raymond.phase == Raymond.LAST_SONG;
		Raymond.phase = last ? Raymond.LAST_SONG : Raymond.SONG;
		vanish();
		stopMusic(0.5);
		delay(0.9 + BOX_STAYS, function()
		{
			sound('noise');
			dark.visible = true;
			dark.alpha = 1;
			playLaugh(last ? 'medium' : 'short', playSong);
			delay(0.3, prepareSong); // la cancion se va cargando mientras se rie
		});
	}

	var songReady:Bool = false;

	function prepareSong()
	{
		songReady = Raymond.prepareSong();
		if (!songReady) trace('No se pudo cargar su cancion');
	}

	function playSong()
	{
		if (!songReady)
		{
			// sin la cancion no hay apuesta: que no se quede aqui para siempre
			lost();
			return;
		}
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		LoadingState.loadAndSwitchState(new PlayState());
	}

	/** Su risa: solo suena cuando no se la ve. El pitido de su voz sigue sonando con ella. */
	function playLaugh(length:String, then:Void->Void)
	{
		var ended:Bool = false;
		function end()
		{
			if (ended) return;
			ended = true;
			laugh = null;
			if (then != null) then();
		}
		laugh = FlxG.sound.play(Paths.sound('raymond/laugh_$length'), 1, false, null, true, end);
		if (laugh == null || !laugh.playing) delay(1.5, end); // sin dispositivo de sonido no se acabaria nunca
	}

	// ------------------------------------------------------------------ 14 a 16: ha ganado ella

	/** Se rie hasta que se acaban sus frases, por mucho que se tarde en leerlas. */
	function keepLaughing(length:String)
		playLaugh(length, () -> if (laughing) keepLaughing('medium'));

	function lost()
	{
		Raymond.phase = Raymond.LOST;
		stopMusic(0.1);
		dark.visible = true;
		dark.alpha = 1;
		her.visible = false;
		// las risas escritas van detras: aqui, por encima de lo negro
		remove(words, true);
		insert(members.indexOf(dialogue), words);
		delay(0.5, function()
		{
			setLaughing(true);
			keepLaughing('long');
			dialogue.visible = true;
			play(Raymond.lines('lost_laughing'), function()
			{
				// se cansa de reirse
				setLaughing(false);
				if (laugh != null)
				{
					var end:FlxSound = laugh;
					laugh = null;
					end.fadeOut(0.5, 0, _ -> end.stop());
				}
				dialogue.empty();
				delay(0.9, () -> play(Raymond.lines('lost_calm'), function()
				{
					dialogue.visible = false;
					delay(1, scare);
				}));
			});
		});
	}

	/** Su cara rota a pantalla completa y un golpe; despues, negro, y el juego se cierra y se abre solo. */
	function scare()
	{
		// lo primero, apuntarlo: si se cierra aqui, ya paso
		Raymond.phase = Raymond.SCARED;
		Raymond.mood = 'neutral';
		dark.visible = true;
		dark.alpha = 1;
		var face:FlxSprite = new FlxSprite().loadGraphic(Paths.image('raymond/scare'));
		top.add(face);
		FlxG.sound.play(Paths.sound('raymond/scare'), 1);
		FlxTween.tween(face.scale, {x: 1.16, y: 1.16}, 0.8, {ease: FlxEase.quadOut});
		if (ClientPrefs.data.flashing)
		{
			FlxG.camera.flash(FlxColor.WHITE, 0.12);
			FlxG.camera.shake(0.018, 0.8);
		}
		delay(0.8, function()
		{
			top.clear();
			delay(1.2, function()
			{
				Raymond.redecorate(); // si puede, el juego se cierra aqui
				after(3);
			});
		});
	}

	// ------------------------------------------------------------------ 17: su voz sobre negro

	function after(wait:Float)
	{
		stopMusic(0.1);
		delay(wait, function()
		{
			theme('after');
			play(Raymond.lines('after'), function()
			{
				voice.empty();
				stopMusic(1);
				Raymond.phase = Raymond.DONE;
				delay(1.2, toTitle);
			}, false, voice);
		});
	}

	/** El alma del jugador, encima de las palabras: late, aunque ya sea de ella (el usuario, 25/12/2026). */
	var souls:Array<FlxSprite> = [];

	function showSoul()
	{
		addSoul(Souls.PLAYER_COLOR, FlxG.width / 2, 200, 4);
		sound('bell');
	}

	/** Las seis que ya tenia, de una en una, en fila sobre la roja. */
	function showSix()
	{
		for (i => soul in Souls.ALL)
			delay(0.3 + i * 0.28, function()
			{
				if (souls.length < 1) return; // ya se ha pasado de aqui
				addSoul(soul.color, FlxG.width / 2 + (i - 2.5) * 120, 104, 3);
				sound('impact');
			});
	}

	function addSoul(color:FlxColor, x:Float, y:Float, scale:Float)
	{
		var spr:FlxSprite = Souls.heart(color, scale);
		spr.setPosition(Math.round(x - spr.width / 2), Math.round(y - spr.height / 2));
		souls.push(spr);
		insert(members.indexOf(voice), spr);
	}

	/** La roja late; las otras, quietas: ya no deciden nada. */
	function updateSouls()
	{
		if (souls.length < 1) return;
		var beat:Float = 4 * (1 + 0.12 * Math.max(0, Math.sin(time * 5)));
		souls[0].scale.set(beat, beat);
	}

	function hideSouls()
	{
		for (spr in souls) FlxTween.tween(spr, {alpha: 0}, 0.5, {onComplete: _ -> remove(spr, true).destroy()});
		souls = [];
	}

	/** La intro de siempre. */
	function toTitle()
	{
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		MusicBeatState.switchState(new TitleState());
	}

	// ------------------------------------------------------------------ 18: las visitas

	function visit()
	{
		var floor:FlxSprite = new FlxSprite(0, 590).makeGraphic(1, 1, FlxColor.BLACK);
		floor.scale.set(FlxG.width, 130);
		floor.updateHitbox();
		var glow:FlxSprite = new FlxSprite(1091, 575).loadGraphic(Paths.image('raymond/girls_glow'));
		// el yin-yang de Reimu de Touhou 11, dando vueltas, como en sus pantallas de carga (el usuario, 27/12/2026; antes, ella en pequeno)
		var small:FlxSprite = new FlxSprite(1146, 620).loadGraphic(Paths.image('raymond/orb'));
		small.antialiasing = false;
		small.scale.set(3, 3);
		small.updateHitbox();
		small.angularVelocity = 150;
		var girls:FlxText = UndertaleUI.text(400, 640, 716, 'Girls are now playing...', 0xFFF0ECFF, RIGHT, 48);
		var parts:Array<FlxSprite> = [floor, glow, small, girls];
		for (spr in parts) insert(members.indexOf(dark), spr);

		herX = 520;
		herY = VISIT_Y;
		her.visible = true;
		var lines:Array<RaymondLine> = Raymond.visitLines();
		setFace(lines[0].face);
		FlxTween.tween(dark, {alpha: 0}, 0.8, {onComplete: function(_)
		{
			dialogue.visible = true;
			play(lines, function()
			{
				dialogue.arrow = false;
				vanish(function()
				{
					dark.visible = true;
					FlxTween.tween(dark, {alpha: 1}, 0.7, {onComplete: _ -> toTitle()});
				}, 0.35);
			});
		}});
		playMusic(0.9);
	}

	// ------------------------------------------------------------------ 19: superado el castillo final de un mundo

	/** Una charla corta sobre como va, y un txt en su carpeta. Si se cerro el juego a medias, sale al abrirlo y sigue la intro. */
	function castle()
	{
		var angry:Bool = RaymondCastles.number() == RaymondCastles.SEVENTH;
		play(RaymondCastles.lines(), angry ? seventh : leaveCastle);
	}

	/** No sabe lo que hacian ni le importa: el sitio es suyo. */
	function ironBlue()
	{
		say('iron_blue', function()
		{
			vanish();
			sound('impact');
			lightsOff();
			stopMusic(0.4);
			delay(1.4, OverworldState.thrownOut);
		});
	}

	/** Se apaga la luz y se vuelve al mapa (o sigue la intro, si salio al abrir el juego). */
	function leaveCastle()
	{
		var fromMap:Bool = RaymondCastles.fromMap;
		RaymondCastles.done();
		backend.Mischief.deskDone();
		vanish();
		sound('noise');
		lightsOff();
		stopMusic(0.6);
		delay(0.8 + BOX_STAYS, fromMap ? OverworldState.backToOverworld : toTitle);
	}

	/** La maldicion que cae: su dibujo, su nombre y lo que hace, en el cuadro de las apuestas. */
	function showCurse(id:String)
	{
		if (id == null) return;
		RaymondCastles.giveCurse(id);
		FlxTween.num(herX, 400, 0.5, {ease: FlxEase.quadInOut}, value -> herX = value);
		theme('curse');
		sound('power');
		if (ClientPrefs.data.flashing)
		{
			FlxG.camera.flash(0xFF5A2090, 0.5);
			FlxG.camera.shake(0.008, 0.4);
		}
		var info = Curses.info(id);
		addStakePart(UndertaleUI.box(STAKES_X, STAKES_Y, 500, 380));
		// como se quita, a la vista desde que cae (el usuario, 26/12/2026)
		addStakePart(UndertaleUI.text(STAKES_X + 20, STAKES_Y + 332, 460, backend.GameLines.at('curse_hint'), UndertaleUI.GRAY, CENTER, 24, UndertaleUI.HUD_FONT));
		var icon:FlxSprite = objects.CurseEffects.icon(0, STAKES_Y + 30, id, 9);
		icon.x = STAKES_X + (500 - icon.width) / 2;
		addStakePart(icon);
		addStakePart(UndertaleUI.text(STAKES_X, STAKES_Y + 188, 500, info.name, 0xFFC78CFF, CENTER, 48));
		addStakePart(UndertaleUI.text(STAKES_X + 24, STAKES_Y + 250, 452, info.text, FlxColor.WHITE, CENTER, 32));
	}

	/**
	 * El septimo encuentro (24/12/2026, pedido por el usuario): medio juego ganado y se le acaba la paciencia. Fuera la luz y la musica, se queda con la
	 * carta que mas usa el jugador, un susto y, sobre negro, solo su voz. Siempre (el, 29/12/2026: antes, solo con la tienda de Infemme abierta).
	 */
	function seventh()
	{
		dialogue.empty();
		stopMusic(0.1);
		sound('noise');
		light.visible = words.visible = false;
		bg.color = 0xFF2A2433;
		her.color = 0xFFB8AEC8;
		setFace('shadow');
		delay(1.4, () -> theme('seventh'));
		delay(1.4, () -> play(Raymond.lines('seventh'), function()
		{
			stopMusic(0.05);
			if (!Curses.has('robbed') && Curses.favorite() != null) RaymondCastles.giveCurse('robbed');
			var card:Bool = Curses.has('robbed'); // tambien si ya la tenia: se cerro el juego en mitad de esta misma escena
			dialogue.visible = her.visible = false;
			dark.visible = true;
			dark.alpha = 1;
			var face:FlxSprite = new FlxSprite().loadGraphic(Paths.image('raymond/scare'));
			top.add(face);
			FlxG.sound.play(Paths.sound('raymond/scare'), 1);
			FlxTween.tween(face.scale, {x: 1.16, y: 1.16}, 0.8, {ease: FlxEase.quadOut});
			if (ClientPrefs.data.flashing)
			{
				FlxG.camera.flash(FlxColor.WHITE, 0.12);
				FlxG.camera.shake(0.018, 0.8);
			}
			delay(0.8, function()
			{
				top.clear();
				delay(1.8, function()
				{
					play(Raymond.lines(card ? 'seventh_card' : 'seventh_none'), RaymondCastles.cursedHere() ? leaveCastle : seventhGift, false, voice);
				});
			});
		}));
	}

	/** Sin ninguna carta que llevarse, el septimo castillo tampoco se va sin maldicion: vuelve la luz y le cae otra. */
	function seventhGift()
	{
		voice.empty();
		sound('noise');
		dark.visible = false;
		light.visible = words.visible = her.visible = dialogue.visible = true;
		bg.color = her.color = FlxColor.WHITE;
		play(RaymondCastles.castLines(), leaveCastle);
	}

	// ------------------------------------------------------------------ elegir

	var options:Array<FlxText> = [];
	var optionHeart:FlxSprite;
	var row:Int = 0;
	var pick:Int->Void;

	function showOptions(labels:Array<String>, xs:Array<Float>, pick:Int->Void, row:Int = 0)
	{
		this.pick = pick;
		this.row = row;
		options = [for (i => label in labels) UndertaleUI.text(xs[i], ROW_Y, 0, label, FlxColor.WHITE, LEFT, 48)];
		for (text in options) add(text);
		add(optionHeart = UndertaleUI.heart(2));
		cool = 0.15;
		mode = OPTIONS;
		moveOption(0);
	}

	function moveOption(by:Int)
	{
		row = FlxMath.wrap(row + by, 0, options.length - 1);
		for (i => text in options) text.color = i == row ? UndertaleUI.YELLOW : FlxColor.WHITE;
		optionHeart.setPosition(options[row].x - 46, ROW_Y + 12);
		if (by != 0) sound('squeak');
	}

	function updateOptions(elapsed:Float)
	{
		if (options.length > 0 && options[0].text == 'ENTER KEY CARD')
		{
			idle += elapsed;
			nag();
		}
		if (cool > 0) return;
		if (controls.UI_LEFT_P) moveOption(-1);
		else if (controls.UI_RIGHT_P) moveOption(1);
		if (!controls.ACCEPT) return;
		var go:Int->Void = pick;
		var chosen:Int = row;
		for (text in options) remove(text, true).destroy();
		options = [];
		remove(optionHeart, true).destroy();
		mode = WAIT;
		cool = 0.15;
		go(chosen);
	}

	// ------------------------------------------------------------------ escribir

	var prevTextInput:Bool = false;
	var value:String = '';
	var fieldX:Float = 0;
	var fieldLabel:FlxText;
	var fieldText:FlxText;
	var caret:FlxSprite;
	var underline:FlxSprite;
	var shake:Float = 0;
	var fieldTime:Float = 0;
	var waited:Int = 0;
	/** Lo que borro del todo antes de escribir otra cosa. */
	var erased:String = '';
	var longest:String = '';
	var caught:Bool = false;

	function openField(x:Float, y:Float, width:Int, spacing:Int, label:String, labelX:Float)
	{
		value = '';
		fieldX = x;
		fieldTime = shake = 0;
		waited = 0;
		erased = longest = '';
		add(fieldLabel = UndertaleUI.text(labelX, y + 10, 0, label, UndertaleUI.GRAY));
		add(fieldText = UndertaleUI.text(x, y, width + 60, '', UndertaleUI.YELLOW, LEFT, 48));
		UndertaleUI.spaceLetters(fieldText, spacing);
		fieldText.wordWrap = false;
		add(underline = new FlxSprite(x, y + 54).makeGraphic(width, 4, FlxColor.WHITE));
		add(caret = new FlxSprite(x, y + 8).makeGraphic(18, 38, UndertaleUI.YELLOW));
		FlxG.stage.window.textInputEnabled = true;
		ClientPrefs.toggleVolumeKeys(false); // escribiendo, 0, + y - no tocan el volumen
		cool = 0.15;
		#if debug
		if (Raymond.debugType != null)
		{
			var text:String = Raymond.debugType;
			Raymond.debugType = null;
			delay(1, () -> type(text == 'KEY' ? Raymond.debugKeyCard() : text));
		}
		#end
	}

	function closeField()
	{
		for (spr in [fieldLabel, fieldText, underline, caret]) if (spr != null) remove(spr, true).destroy();
		fieldLabel = fieldText = null;
		underline = caret = null;
		ClientPrefs.toggleVolumeKeys(true);
		mode = WAIT;
		cool = 0.15;
	}

	function updateField(elapsed:Float)
	{
		fieldTime += elapsed;
		shake = Math.max(0, shake - elapsed);
		var offset:Float = Math.sin(shake * 70) * shake * 26;
		fieldText.x = fieldX + offset;
		underline.x = fieldX + offset;
		caret.visible = !rejected && fieldTime % 1 < 0.55;
		caret.x = fieldX + offset + (value == '' ? 0 : fieldText.textField.textWidth + 6);

		// en el nombre, si tarda
		if (mode == NAME && value == '')
		{
			var lines:Array<RaymondLine> = Raymond.lines('name_wait');
			if (waited < lines.length && fieldTime > (waited == 0 ? 10 : 25)) remark(lines[waited++]);
		}

		if (cool > 0) return;
		var test:Bool = #if debug Controls.testPresses.contains('accept') #else false #end;
		if (FlxG.keys.justPressed.ENTER || test || controls.controllerMode && controls.ACCEPT)
		{
			if (mode == NAME) submitName();
			else submitCard();
		}
		else if (mode == CARD && (FlxG.keys.justPressed.ESCAPE || controls.controllerMode && controls.BACK))
		{
			sound('squeak');
			leaveCard();
			menu('menu');
		}
	}

	function onTextInput(text:String)
		type(text);

	function onKeyDown(key:KeyCode, modifier:KeyModifier)
	{
		if (mode != NAME && mode != CARD) return;
		switch (key)
		{
			case BACKSPACE:
				if (rejected) setValue('');
				else setValue(modifier.ctrlKey ? '' : value.substr(0, value.length - 1));
			case V if (modifier.ctrlKey || modifier.metaKey):
				var pasted:String = lime.system.Clipboard.text;
				if (pasted != null) type(pasted);
			default:
		}
	}

	/** Lo escrito o pegado: en el nombre, letras y numeros; en la key card, solo sus letras, en grupos de cuatro. */
	function type(text:String)
	{
		if (mode != NAME && mode != CARD || text == null) return;
		var start:String = rejected ? '' : value;
		if (mode == NAME)
		{
			for (i in 0...text.length)
				if (start.length < NAME_MAX && isNameChar(text.charAt(i))) start += text.charAt(i);
			setValue(start);
			return;
		}
		var letters:String = start.replace('-', '');
		for (i in 0...text.length)
		{
			var char:String = text.charAt(i).toUpperCase();
			if (letters.length < KEY_MAX && ~/[A-Z0-9]/.match(char)) letters += char;
		}
		setValue([for (i in 0...Math.ceil(letters.length / 4)) letters.substr(i * 4, 4)].join('-'));
	}

	function setValue(text:String)
	{
		if (rejected)
		{
			rejected = false;
			status.text = '';
			fieldText.color = UndertaleUI.YELLOW;
		}
		if (text == value) return;
		value = text;
		fieldText.text = text;
		if (mode != NAME) return;

		// si borra lo que puso y escribe otra cosa, lo dice
		if (text.length > longest.length) longest = text;
		if (text == '')
		{
			if (longest.length > 2) erased = longest;
			longest = '';
		}
		else if (!caught && erased != '' && text.length > 1 && !erased.toLowerCase().startsWith(text.toLowerCase()))
		{
			caught = true;
			remark(Raymond.lines('name_changed')[0]);
		}
	}

	// ------------------------------------------------------------------ «You looked away»

	var lostAt:Float = 0;
	var lastNotice:Float = -1000;

	function onLost()
		lostAt = Sys.time();

	/** Su programa estaba abierto. */
	var boxWasUp:Bool = false;

	/** El jugador ha cerrado su programa mientras ella espera algo de el. */
	function watchBox()
	{
		var up:Bool = backend.OfferingBox.up;
		if (boxWasUp && !up) boxClosed();
		boxWasUp = up;
	}

	function boxClosed()
	{
		if ((mode == OPTIONS || mode == CARD) && Raymond.phase == Raymond.SHOP && !rejected) remark(backend.PlayerActs.lines('box_closed_shop')[0]);
	}

	/** Al volver de otra ventana, esperando la key card: lo dice, pero no cada vez. */
	function onGained()
	{
		if (mode != OPTIONS && mode != CARD || Raymond.phase != Raymond.SHOP || rejected) return;
		if (lostAt <= 0 || Sys.time() - lostAt < 3 || Sys.time() - lastNotice < 90) return;
		lastNotice = Sys.time();
		remark(Raymond.lines('looked_away')[0]);
	}

	override function destroy()
	{
		if (FlxG.sound.music != null) FlxG.sound.music.pitch = 1; // si no, la musica del mapa o de la portada saldria igual de lenta
		FlxG.stage.window.onTextInput.remove(onTextInput);
		FlxG.stage.window.onKeyDown.remove(onKeyDown);
		FlxG.stage.window.textInputEnabled = prevTextInput;
		FlxG.signals.focusLost.remove(onLost);
		FlxG.signals.focusGained.remove(onGained);
		ClientPrefs.toggleVolumeKeys(true);
		FlxG.autoPause = ClientPrefs.data.autoPause && !Main.isTestRun(); // en las pruebas, sin foco se pararia la cancion
		super.destroy();
	}
}
